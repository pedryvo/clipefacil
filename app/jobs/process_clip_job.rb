class ProcessClipJob < ApplicationJob
  queue_as :default

  def perform(clip)
    Rails.logger.info "🎬 Iniciando processamento do clip #{clip.id}"
    
    begin
      # Atualizar status para indicar que está começando
      clip.update(status: "downloading")
      
      # Baixar vídeo
      Rails.logger.info "📥 Baixando vídeo..."
      python_script = Rails.root.join("lib", "python", "yt_dlp_downloader.py")
      result = `python3 '#{python_script}' '#{clip.original_url}' #{clip.id} 2>&1`
      
      unless $?.success?
        Rails.logger.error "❌ Erro ao baixar vídeo: #{result}"
        clip.update(status: "failed")
        return
      end
      
      # Procurar o vídeo baixado
      video_files = Dir.glob("tmp/downloads/video_#{clip.id}.mp4")
      unless video_files.any?
        Rails.logger.error "❌ Vídeo não encontrado após download"
        clip.update(status: "failed")
        return
      end
      
      clip.update(downloaded_video_path: video_files.first, status: "downloaded")
      Rails.logger.info "✅ Vídeo baixado: #{video_files.first}"
      
      # Processar com VideoProcessingService
      Rails.logger.info "🎬 Iniciando processamento inteligente..."
      processor = VideoProcessingService.new(clip)
      processor.process
      
      Rails.logger.info "✅ Processamento concluído para clip #{clip.id}"
      
    rescue => e
      Rails.logger.error "❌ Erro no processamento: #{e.message}"
      Rails.logger.error e.backtrace.first(10).join("\n")
      clip.update(status: "failed")
    end
  end
end
