class ClipsController < ApplicationController
  before_action :set_clip, only: %i[ show edit update destroy ]

  # GET /clips or /clips.json
  def index
    @clips = Clip.main_clips.includes(:sub_clips)
  end

  # GET /clips/1 or /clips/1.json
  def show
  end

  # GET /clips/new
  def new
    @clip = Clip.new
  end

  # GET /clips/1/edit
  def edit
  end

  # POST /clips or /clips.json
  def create
    @clip = Clip.new(clip_params)
    @clip.status = "pending"

    respond_to do |format|
      if @clip.save
        ProcessClipJob.perform_later(@clip)
        format.html { redirect_to clips_path, notice: "Clipe foi criado e está na fila para processamento." }
        format.json { render :show, status: :created, location: @clip }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @clip.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /clips/1 or /clips/1.json
  def update
    respond_to do |format|
      if @clip.update(clip_params)
        format.html { redirect_to @clip, notice: "Clip was successfully updated.", status: :see_other }
        format.json { render :show, status: :ok, location: @clip }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @clip.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /clips/1 or /clips/1.json
  def destroy
    begin
      # Excluir sub-clips primeiro (se houver)
      if @clip.sub_clips.any?
        @clip.sub_clips.destroy_all
        Rails.logger.info "Excluídos #{@clip.sub_clips.count} sub-clips do clip #{@clip.id}"
      end
      
      # Excluir o clip principal
      @clip.destroy!
      
      respond_to do |format|
        format.html { redirect_to clips_path, notice: "Clipe e seus sub-clips foram excluídos com sucesso.", status: :see_other }
        format.json { head :no_content }
      end
    rescue => e
      Rails.logger.error "Erro ao excluir clip #{@clip.id}: #{e.message}"
      
      respond_to do |format|
        format.html { redirect_to clips_path, alert: "Erro ao excluir clipe: #{e.message}", status: :see_other }
        format.json { render json: { error: e.message }, status: :unprocessable_entity }
      end
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_clip
      @clip = Clip.find(params.expect(:id))
    end

    # Only allow a list of trusted parameters through.
    def clip_params
      params.require(:clip).permit(:original_url, :start_time, :end_time)
    end
end
