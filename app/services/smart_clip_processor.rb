# frozen_string_literal: true

class SmartClipProcessor
  def initialize(clip)
    @clip = clip
    @ollama_service = OllamaService.new
    @face_service = FaceRecognitionService.new
  end

  def process
    Rails.logger.info "🚀 Iniciando processamento inteligente do clip #{@clip.id}"
    
    begin
      # 1. Download do vídeo completo
      download_video
      
      # 2. Extrair áudio e transcrever com timestamps
      audio_path = extract_audio
      transcript_segments = transcribe_with_timestamps(audio_path)
      
      # 3. Análise de conteúdo para divisão por assunto
      topic_changes = analyze_content(transcript_segments)
      
      # 4. Análise de mudanças de speaker (detecção facial)
      speaker_changes = analyze_speaker_changes
      
      # 5. Combinar análises e criar sub-clips inteligentes
      create_smart_sub_clips(transcript_segments, topic_changes, speaker_changes)
      
      @clip.update(status: "completed")
      Rails.logger.info "🎉 Processamento inteligente concluído para clip #{@clip.id}"
      
    rescue => e
      Rails.logger.error "❌ Erro no processamento inteligente: #{e.message}"
      Rails.logger.error e.backtrace.first(10).join("\n")
      @clip.update(status: "failed")
      raise e
    end
  end

  private

  def download_video
    Rails.logger.info "📥 Baixando vídeo para clip #{@clip.id}"
    
    result = `python3 lib/python/yt_dlp_downloader.py "#{@clip.original_url}"`
    download_result = JSON.parse(result)
    
    if download_result['success']
      downloaded_file_path = download_result['file_path']
      title = download_result['title']
      @clip.update(title: title, status: "downloaded", downloaded_video_path: downloaded_file_path)
      Rails.logger.info "✅ Download concluído: #{title}"
    else
      raise "Download failed: #{download_result['error']}"
    end
  end

  def extract_audio
    Rails.logger.info "🎵 Extraindo áudio para clip #{@clip.id}"
    
    audio_path = "tmp/downloads/audio-#{@clip.id}.wav"
    ffmpeg_audio = Terrapin::CommandLine.new("ffmpeg", "-i :input_path -vn -ar 16000 -ac 1 -c:a pcm_s16le :output_path -y")
    ffmpeg_audio.run(input_path: @clip.downloaded_video_path, output_path: audio_path)
    
    Rails.logger.info "✅ Áudio extraído: #{audio_path}"
    audio_path
  end

  def transcribe_with_timestamps(audio_path)
    Rails.logger.info "🎤 Transcrevendo áudio com timestamps"
    
    # Usar Ollama para transcrição com timestamps
    segments = @ollama_service.transcribe_with_timestamps(audio_path)
    
    # Salvar transcript com timestamps
    transcript_path = "tmp/downloads/transcript-#{@clip.id}.txt"
    File.open(transcript_path, "w") do |file|
      segments.each do |segment|
        file.puts "[#{segment[:timestamp]}] #{segment[:text]}"
      end
    end
    
    @clip.update(status: "transcribed")
    Rails.logger.info "✅ Transcrição com timestamps concluída: #{segments.length} segmentos"
    
    segments
  end

  def analyze_content(transcript_segments)
    Rails.logger.info "🧠 Analisando conteúdo e detectando mudanças de assunto"
    
    # Converter segments para texto
    transcript_text = transcript_segments.map { |s| s[:text] }.join(" ")
    
    # Analisar e segmentar por assunto
    segments = @ollama_service.analyze_and_segment(transcript_text)
    
    # Detectar mudanças de tópico
    transcript_with_timestamps = transcript_segments.map { |s| "[#{s[:timestamp]}] #{s[:text]}" }.join("\n")
    topic_changes_result = @ollama_service.detect_topic_changes(transcript_with_timestamps)
    topic_changes = topic_changes_result[:topic_changes] || []
    
    Rails.logger.info "✅ Análise de conteúdo concluída: #{segments.size} segmentos, #{topic_changes.size} mudanças de tópico"
    
    {
      segments: segments,
      topic_changes: topic_changes
    }
  end

  def analyze_speaker_changes
    Rails.logger.info "👤 Analisando mudanças de speaker via detecção facial"
    
    # Analisar mudanças de speaker usando reconhecimento facial
    speaker_analysis = @face_service.analyze_speaker_changes(@clip.downloaded_video_path)
    
    Rails.logger.info "✅ Análise de speaker concluída: #{speaker_analysis.size} frames com faces"
    
    speaker_analysis
  end

  def create_smart_sub_clips(transcript_segments, topic_changes, speaker_changes)
    Rails.logger.info "🎯 Criando sub-clips inteligentes com cropping 9:16"
    
    # Combinar análises para criar segmentos inteligentes
    smart_segments = combine_analyses(transcript_segments, topic_changes, speaker_changes)
    
    # Criar sub-clips baseados nos segmentos inteligentes
    smart_segments.each_with_index do |segment, index|
      sub_clip = Clip.create!(
        parent_clip_id: @clip.id,
        original_url: @clip.original_url,
        start_time: segment[:start_time],
        end_time: segment[:end_time],
        title: segment[:title],
        status: "pending"
      )
      
      # Processar o sub-clip com cropping 9:16 focando no rosto
      process_sub_clip_with_cropping(sub_clip, segment)
      
      Rails.logger.info "✅ Sub-clip criado e processado: #{sub_clip.title}"
    end
    
    Rails.logger.info "🎉 #{smart_segments.size} sub-clips inteligentes criados"
  end

  def process_sub_clip_with_cropping(sub_clip, segment)
    Rails.logger.info "🎬 Processando sub-clip com cropping 9:16: #{sub_clip.id}"
    
    begin
      # 1. Trim do vídeo original
      extension = File.extname(@clip.downloaded_video_path)
      trimmed_output_path = "tmp/downloads/trimmed-#{sub_clip.id}#{extension}"
      
      ffmpeg_trim = Terrapin::CommandLine.new("ffmpeg", "-i :input_path -ss :start_time -to :end_time -c copy :output_path -y")
      ffmpeg_trim.run(
        input_path: @clip.downloaded_video_path,
        start_time: segment[:start_time],
        end_time: segment[:end_time],
        output_path: trimmed_output_path
      )
      
      Rails.logger.info "✅ Vídeo trimado: #{trimmed_output_path}"
      
      # 2. Obter informações do vídeo
      video_info_cmd = "ffprobe -v error -select_streams v:0 -show_entries stream=width,height,duration -of csv=s=x:p=0 '#{trimmed_output_path}'"
      video_info_output = `#{video_info_cmd}`.strip
      video_width, video_height, _ = video_info_output.split('x')
      video_width = video_width.to_i
      video_height = video_height.to_i
      
      # 3. Analisar faces no vídeo trimado e encontrar o rosto para focagem
      face_data = detect_and_focus_face(trimmed_output_path, sub_clip.id)
      
      # 4. Calcular área de crop 9:16 focada no rosto
      crop_params = calculate_crop_9_16(video_width, video_height, face_data)
      
      # 5. Aplicar crop com ffmpeg
      cropped_output_path = "tmp/downloads/cropped-#{sub_clip.id}#{extension}"
      
      ffmpeg_crop = Terrapin::CommandLine.new(
        "ffmpeg",
        "-i :input_path -vf crop=:w::h::x::y :output_path -y"
      )
      ffmpeg_crop.run(
        input_path: trimmed_output_path,
        w: crop_params[:width],
        h: crop_params[:height],
        x: crop_params[:x],
        y: crop_params[:y],
        output_path: cropped_output_path
      )
      
      Rails.logger.info "✅ Vídeo com crop 9:16 finalizado: #{cropped_output_path}"
      
      # 6. Atualizar clip com path final
      sub_clip.update(
        status: "completed",
        downloaded_video_path: cropped_output_path
      )
      
    rescue => e
      Rails.logger.error "❌ Erro ao processar sub-clip #{sub_clip.id}: #{e.message}"
      sub_clip.update(status: "failed")
    end
  end

  def detect_and_focus_face(video_path, clip_id)
    Rails.logger.info "👤 Detectando rosto para focagem: #{video_path}"
    
    # Verificar duração do vídeo primeiro
    begin
      duration_output = `ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1:nokey=1 "#{video_path}" 2>/dev/null`.strip
      duration = duration_output.to_f
      
      if duration < 0.5
        Rails.logger.warn "⚠️  Vídeo muito curto (#{duration}s), usando coordenadas padrão"
        return { x: 0, y: 0, w: 100, h: 100 }
      end
    rescue
      Rails.logger.warn "Erro ao obter duração, continuando..."
    end
    
    # Extrair um frame do meio do vídeo para detectar o rosto
    frame_path = "tmp/frames/face-detect-#{clip_id}.jpg"
    
    begin
      # Usar ffmpeg com stderr redirecionado para evitar outputs confusos
      # Extrair frame de 0.5s (mais seguro para vídeos curtos)
      ffmpeg_frame = Terrapin::CommandLine.new(
        "ffmpeg",
        "-v error -i :input_path -ss 0.5 -vframes 1 :output_path -y 2>/dev/null"
      )
      ffmpeg_frame.run(input_path: video_path, output_path: frame_path)
      
      # Verificar se o frame foi criado
      unless File.exist?(frame_path)
        Rails.logger.warn "Frame não foi criado, usando padrão"
        return { x: 0, y: 0, w: 100, h: 100 }
      end
      
      # Usar Python para detectar o rosto neste frame
      script_path = "lib/python/face_detection.py"
      command = "python3 '#{script_path}' '#{frame_path}' 2>/dev/null"
      result = `#{command}`.strip
      
      if $?.success? && !result.empty?
        begin
          face_data = JSON.parse(result)
          return face_data
        rescue JSON::ParserError => e
          Rails.logger.warn "Não foi possível parsear detecção de face: #{e.message}"
          return { x: 0, y: 0, w: 100, h: 100 }
        end
      else
        Rails.logger.warn "Falha na detecção de rosto (resultado vazio ou erro), usando padrão"
        { x: 0, y: 0, w: 100, h: 100 }
      end
    rescue => e
      Rails.logger.warn "Erro ao detectar face: #{e.message}, usando padrão"
      { x: 0, y: 0, w: 100, h: 100 }
    end
  end

  def calculate_crop_9_16(video_width, video_height, face_data)
    Rails.logger.info "📏 Calculando crop 9:16 com foco no rosto"
    
    # Proporção 9:16 (vertical)
    target_aspect_ratio = 9.0 / 16.0
    
    # Se a altura do vídeo é maior que a largura, usar a altura como base
    if video_height > video_width
      crop_width = (video_height * target_aspect_ratio).to_i
      crop_height = video_height
    else
      crop_width = video_width
      crop_height = (video_width / target_aspect_ratio).to_i
    end
    
    # Garantir que o crop não exceda o tamanho do vídeo
    crop_width = [crop_width, video_width].min
    crop_height = [crop_height, video_height].min
    
    # Calcular posição de crop focando no rosto
    face_x = face_data['x'].to_i || 0
    face_y = face_data['y'].to_i || 0
    face_w = face_data['w'].to_i || face_data['width'].to_i || 100
    face_h = face_data['h'].to_i || face_data['height'].to_i || 100
    
    # Centro do rosto
    face_center_x = face_x + (face_w / 2)
    
    # Calcular posição de crop para centralizar o rosto horizontalmente
    crop_x = face_center_x - (crop_width / 2)
    crop_y = 0
    
    # Garantir que o crop fica dentro dos limites do vídeo
    crop_x = [0, [crop_x, video_width - crop_width].min].max
    crop_y = [0, [crop_y, video_height - crop_height].min].max
    
    Rails.logger.info "✅ Crop calculado: #{crop_width}x#{crop_height}+#{crop_x}+#{crop_y}"
    
    {
      width: crop_width,
      height: crop_height,
      x: crop_x,
      y: crop_y
    }
  end

  def combine_analyses(transcript_segments, topic_changes, speaker_changes)
    segments = []
    
    if transcript_segments.empty?
      Rails.logger.warn "⚠️ Sem segmentos de transcrição"
      return segments
    end
    
    # Extrair timestamps únicos de todas as mudanças
    all_changes = []
    
    # Adicionar mudanças de tópico
    (topic_changes[:topic_changes] || []).each do |change|
      all_changes << {
        timestamp: change[:start_time] || parse_timestamp(change[:timestamp]),
        type: "topic",
        topic: change[:topic],
        context: change[:context]
      }
    end
    
    # Adicionar mudanças de speaker
    speaker_changes.each do |change|
      all_changes << {
        timestamp: change[:timestamp] || parse_timestamp(change[:time_formatted]),
        type: "speaker",
        faces_detected: change[:faces_detected]
      }
    end
    
    # Ordenar por timestamp
    all_changes = all_changes.sort_by { |c| c[:timestamp] }
    
    # Agrupar mudanças em segmentos
    current_start = 0
    current_topic = "Introdução"
    
    all_changes.each_with_index do |change, index|
      if change[:timestamp] && change[:timestamp] > current_start
        end_time = change[:timestamp]
        
        segments << {
          start_time: format_time(current_start),
          end_time: format_time(end_time),
          title: "#{@clip.title} - #{current_topic}",
          topic: current_topic,
          start_seconds: current_start,
          end_seconds: end_time
        }
        
        current_start = end_time
        current_topic = change[:topic] || "Nova Seção"
      end
    end
    
    # Adicionar segmento final
    if transcript_segments.any?
      last_segment_time = transcript_segments.last[:start_time]
      if current_start < last_segment_time
        segments << {
          start_time: format_time(current_start),
          end_time: format_time(last_segment_time + 2),
          title: "#{@clip.title} - #{current_topic}",
          topic: current_topic,
          start_seconds: current_start,
          end_seconds: last_segment_time + 2
        }
      end
    end
    
    # Se não houver segmentos, criar um padrão
    if segments.empty?
      video_duration = get_video_duration(@clip.downloaded_video_path)
      segments << {
        start_time: "00:00:00",
        end_time: format_time(video_duration),
        title: @clip.title,
        topic: "Vídeo Completo",
        start_seconds: 0,
        end_seconds: video_duration
      }
    end
    
    Rails.logger.info "✅ Combinadas análises em #{segments.size} segmentos"
    segments
  end

  def get_video_duration(video_path)
    output = `ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1:nokey=1 "#{video_path}"`.strip
    output.to_f.round.to_i
  end

  def format_time(seconds)
    hours = (seconds / 3600).to_i
    minutes = ((seconds % 3600) / 60).to_i
    secs = (seconds % 60).to_i
    sprintf("%02d:%02d:%02d", hours, minutes, secs)
  end

  def parse_timestamp(timestamp_str)
    return 0 if timestamp_str.blank?
    
    parts = timestamp_str.split(':')
    hours = parts[0].to_i
    minutes = parts[1].to_i
    seconds = parts[2].to_i
    
    hours * 3600 + minutes * 60 + seconds
  end
end
