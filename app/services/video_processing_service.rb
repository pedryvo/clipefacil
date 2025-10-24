class VideoProcessingService
  def initialize(clip)
    @clip = clip
    @base_path = Rails.root.join("tmp", "downloads")
  end

  def process
    Rails.logger.info "🎬 Iniciando processamento do clip #{@clip.id}"
    
    begin
      # 1. Extrair áudio
      Rails.logger.info "🎵 1. Extraindo áudio..."
      audio_path = extract_audio
      raise "Falha ao extrair áudio" unless File.exist?(audio_path)
      
      # 2. Transcrever com Whisper
      Rails.logger.info "🎤 2. Transcrevendo com Whisper..."
      transcript = transcribe_audio(audio_path)
      raise "Falha na transcrição" if transcript.empty?
      
      # 3. Analisar com Ollama e gerar segmentos
      Rails.logger.info "🧠 3. Analisando com Ollama..."
      segments = analyze_segments(transcript)
      raise "Falha na análise" if segments.empty?
      
      # 4. Crop 16:9 do vídeo completo
      Rails.logger.info "🎬 4. Cortando vídeo para 16:9..."
      cropped_video = crop_video_16_9
      raise "Falha no crop 16:9" unless File.exist?(cropped_video)
      
      # 5. Cortar trechos baseado no JSON
      Rails.logger.info "✂️ 5. Cortando trechos..."
      create_sub_clips_from_segments(segments, cropped_video)
      
      # 6. Limpeza e finalização
      cleanup_temp_files(audio_path)
      
      @clip.update(status: "completed")
      Rails.logger.info "✅ Processamento concluído para clip #{@clip.id}"
      
    rescue => e
      Rails.logger.error "❌ Erro no processamento: #{e.message}"
      Rails.logger.error e.backtrace.first(5).join("\n")
      @clip.update(status: "failed")
    end
  end

  private

  def extract_audio
    audio_path = "#{@base_path}/audio-#{@clip.id}.wav"
    command = "ffmpeg -i '#{@clip.downloaded_video_path}' -vn -acodec pcm_s16le -ar 16000 -ac 1 '#{audio_path}' -y 2>&1"
    
    Rails.logger.info "   Executando: #{command}"
    result = `#{command}`
    
    unless $?.success?
      Rails.logger.error "   Erro: #{result}"
    end
    
    audio_path
  end

  def transcribe_audio(audio_path)
    json_path = "#{@base_path}/transcript-#{@clip.id}.json"
    command = "whisper '#{audio_path}' --model base --output_format json --language pt --output_dir '#{@base_path}' 2>&1"
    
    Rails.logger.info "   Executando Whisper..."
    result = `#{command}`
    
    unless $?.success?
      Rails.logger.error "   Erro no Whisper: #{result}"
      return []
    end
    
    # Renomear arquivo JSON
    base_name = File.basename(audio_path, '.*')
    original_json = "#{@base_path}/#{base_name}.json"
    
    if File.exist?(original_json)
      FileUtils.mv(original_json, json_path)
    end
    
    # Ler e parsear JSON
    if File.exist?(json_path)
      data = JSON.parse(File.read(json_path))
      
      segments = []
      if data['segments'].is_a?(Array)
        data['segments'].each do |segment|
          segments << {
            start_time: segment['start'].to_i,
            end_time: segment['end'].to_i,
            text: segment['text'].strip
          }
        end
      end
      
      Rails.logger.info "   ✅ Transcrição: #{segments.length} segmentos"
      return segments
    end
    
    []
  end

  def analyze_segments(transcript)
    ollama_service = OllamaService.new
    
    # Criar texto para análise
    transcript_text = transcript.map { |s| "[#{format_time(s[:start_time])}] #{s[:text]}" }.join("\n")
    
    # Analisar com Ollama
    Rails.logger.info "   Chamando Ollama para análise..."
    analysis = ollama_service.analyze_and_segment(transcript_text)
    
    # Análise pode retornar um array diretamente ou um hash com :segments
    segments = if analysis.is_a?(Array) && analysis.any?
                 analysis
               elsif analysis.is_a?(Hash) && analysis[:segments].is_a?(Array) && !analysis[:segments].empty?
                 analysis[:segments]
               else
                 []
               end
    
    if segments.any?
      Rails.logger.info "   ✅ Análise: #{segments.length} segmentos"
      return segments
    end
    
    # Fallback: dividir em 3 partes
    Rails.logger.warn "   ⚠️ Usando fallback: 3 segmentos"
    return create_default_segments(transcript)
  end

  def create_default_segments(transcript)
    if transcript.empty?
      return []
    end
    
    total_duration = transcript.last[:end_time]
    segment_duration = total_duration / 3.0
    
    segments = []
    (0...3).each do |i|
      start_time = (i * segment_duration).round
      end_time = [((i + 1) * segment_duration).round, total_duration].min
      
      segments << {
        start_time: start_time,
        end_time: end_time,
        title: "Parte #{i + 1}",
        topic: "Tópico #{i + 1}"
      }
    end
    
    segments
  end

  def crop_video_16_9
    output_path = "#{@base_path}/cropped-#{@clip.id}.mp4"
    
    # Usar Python com OpenCV para detectar rostos e guiar o crop
    Rails.logger.info "   Detectando rostos para guiar crop 16:9..."
    
    python_script = Rails.root.join("lib", "python", "crop_16_9_with_faces.py")
    command = "python3 '#{python_script}' '#{@clip.downloaded_video_path}' '#{output_path}' 2>&1"
    
    Rails.logger.info "   Executando: #{command}"
    result = `#{command}`
    
    Rails.logger.info "   Resultado: #{result}"
    
    unless $?.success?
      Rails.logger.error "   Erro no crop: #{result}"
      raise "Falha no crop 16:9"
    end
    
    output_path
  end

  def create_sub_clips_from_segments(segments, cropped_video)
    max_duration = 180  # Limite de 3 minutos
    
    segments.each_with_index do |segment, index|
      begin
        # Criar sub-clip no banco
        start_seconds = segment[:start_time] || segment['start_time'] || 0
        end_seconds = segment[:end_time] || segment['end_time'] || start_seconds + 60
        
        title = segment[:title] || segment['title'] || segment[:topic] || "Parte #{index + 1}"
        
        # Limitar a 3 minutos (180 segundos)
        if (end_seconds - start_seconds) > max_duration
          Rails.logger.warn "⚠️ Segmento #{index + 1} excede 3 minutos (#{end_seconds - start_seconds}s), limitando"
          end_seconds = start_seconds + max_duration
        end
        
        sub_clip = @clip.sub_clips.create!(
          title: "#{@clip.title} - #{title}",
          original_url: @clip.original_url,
          start_time: format_time(start_seconds),
          end_time: format_time(end_seconds),
          status: "processing"
        )
        
        # Nomear arquivo com o assunto (slug)
        subject_slug = title.downcase
                          .gsub(/[àáâãäå]/i, 'a')
                          .gsub(/[èéêë]/i, 'e')
                          .gsub(/[ìíîï]/i, 'i')
                          .gsub(/[òóôõö]/i, 'o')
                          .gsub(/[ùúûü]/i, 'u')
                          .gsub(/[ç]/i, 'c')
                          .gsub(/[^a-z0-9]+/i, '-')
                          .gsub(/^-+|-+$/, '')
                          .truncate(50, omission: '')
        
        output_path = "#{@base_path}/#{subject_slug}-#{sub_clip.id}.mp4"
        
        command = "ffmpeg -i '#{cropped_video}' -ss #{format_time(start_seconds)} -to #{format_time(end_seconds)} -c copy '#{output_path}' -y 2>&1"
        
        Rails.logger.info "   ✂️ Cortando sub-clip #{index + 1}: #{format_time(start_seconds)} - #{format_time(end_seconds)}"
        Rails.logger.info "      Título: #{title}"
        result = `#{command}`
        
        if $?.success? && File.exist?(output_path)
          size_mb = File.size(output_path) / 1024.0 / 1024.0
          Rails.logger.info "      ✅ Sub-clip criado: #{File.basename(output_path)} (#{size_mb.round(2)} MB)"
          
          sub_clip.update(
            status: "completed",
            downloaded_video_path: output_path
          )
        else
          Rails.logger.error "      ❌ Erro ao cortar: #{result}"
          sub_clip.update(status: "failed")
        end
        
      rescue => e
        Rails.logger.error "   ❌ Erro ao criar sub-clip #{index}: #{e.message}"
      end
    end
  end

  def cleanup_temp_files(audio_path)
    Rails.logger.info "🧹 Limpando arquivos temporários..."
    
    files_to_remove = [
      audio_path,
      "#{@base_path}/transcript-#{@clip.id}.json",
      "#{@base_path}/audio-#{@clip.id}.json"
    ]
    
    files_to_remove.each do |file|
      if File.exist?(file)
        File.delete(file)
        Rails.logger.info "   Removido: #{File.basename(file)}"
      end
    end
    
    Rails.logger.info "✅ Limpeza concluída"
  end

  def format_time(seconds)
    hours = (seconds / 3600).to_i
    minutes = ((seconds % 3600) / 60).to_i
    secs = (seconds % 60).to_i
    sprintf("%02d:%02d:%02d", hours, minutes, secs)
  end
end
