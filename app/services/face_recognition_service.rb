# frozen_string_literal: true

class FaceRecognitionService
  def initialize
    @python_script = "lib/python/face_detection.py"
  end

  # Analisar e rastrear mudanças de speaker usando detecção facial
  def analyze_speaker_changes(video_path, transcript_segments = [])
    Rails.logger.info "👤 Analisando mudanças de speaker no vídeo: #{video_path}"
    
    begin
      # Executar script Python para análise facial completa
      output_dir = "tmp/frames/#{File.basename(video_path, '.*')}"
      command = "python3 #{@python_script} '#{video_path}' --output-dir '#{output_dir}' --interval 2 --analyze-speakers"
      
      Rails.logger.info "🐍 Executando: #{command}"
      result = `#{command}`
      
      if $?.success?
        # Carregar resultados do JSON
        analysis_file = File.join(output_dir, "face_analysis.json")
        if File.exist?(analysis_file)
          analysis_data = JSON.parse(File.read(analysis_file))
          
          Rails.logger.info "✅ Análise facial concluída: #{analysis_data['total_frames_analyzed']} frames, #{analysis_data['total_speaker_changes']} mudanças"
          
          # Converter para formato Ruby com informações adicionais
          speaker_changes = analysis_data['analysis_results'].map do |frame|
            {
              timestamp: frame['timestamp'],
              time_formatted: frame['time_formatted'],
              frame_number: frame['frame_number'],
              faces_detected: frame['faces_detected'],
              faces: frame['faces'],
              frame_path: frame['frame_path'],
              change_type: "speaker_change"
            }
          end
          
          speaker_changes
        else
          Rails.logger.error "❌ Arquivo de análise não encontrado: #{analysis_file}"
          []
        end
      else
        Rails.logger.error "❌ Erro na execução do script Python: #{result}"
        []
      end
    rescue => e
      Rails.logger.error "❌ Erro na análise facial: #{e.message}"
      []
    end
  end

  # Obter informações de face para um frame específico (para cropping)
  def get_face_info_for_frame(frame_path)
    Rails.logger.info "👤 Obtendo informações de face para cropping: #{frame_path}"
    
    begin
      command = "python3 #{@python_script} analyze-frame '#{frame_path}'"
      result = `#{command}`
      
      if $?.success?
        JSON.parse(result)
      else
        Rails.logger.error "❌ Erro ao analisar frame: #{result}"
        nil
      end
    rescue => e
      Rails.logger.error "❌ Erro ao obter face info: #{e.message}"
      nil
    end
  end

  # Extrair frames do vídeo em intervalos regulares para análise
  def extract_frames(video_path, interval_seconds: 2)
    Rails.logger.info "🎬 Extraindo frames do vídeo: #{video_path}"
    
    begin
      output_dir = "tmp/frames/#{File.basename(video_path, '.*')}"
      FileUtils.mkdir_p(output_dir)
      
      # Usar ffmpeg para extrair frames
      command = "ffmpeg -i '#{video_path}' -vf fps=1/#{interval_seconds} '#{output_dir}/frame_%06d.jpg' -y"
      system(command)
      
      # Listar frames extraídos
      frame_files = Dir.glob("#{output_dir}/frame_*.jpg").sort
      
      frames = frame_files.each_with_index.map do |frame_path, index|
        timestamp = index * interval_seconds
        {
          path: frame_path,
          timestamp: timestamp,
          time_formatted: format_time(timestamp)
        }
      end
      
      Rails.logger.info "✅ Extraídos #{frames.size} frames"
      frames
    rescue => e
      Rails.logger.error "❌ Erro na extração de frames: #{e.message}"
      []
    end
  end

  # Identificar momentos de mudança de speaker (já integrado em analyze_speaker_changes)
  def identify_speaker_changes(speaker_analysis)
    speaker_analysis
  end

  # Obter o rosto principal (maior/mais central) em um frame
  def get_primary_face(faces)
    return nil if faces.empty?
    
    # Retornar o maior rosto detectado (assumindo que é o speaker principal)
    faces.max_by { |face| face['width'] * face['height'] }
  end

  private

  def format_time(seconds)
    hours = (seconds / 3600).to_i
    minutes = ((seconds % 3600) / 60).to_i
    secs = (seconds % 60).to_i
    sprintf("%02d:%02d:%02d", hours, minutes, secs)
  end
end
