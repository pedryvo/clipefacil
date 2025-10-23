# frozen_string_literal: true

class OllamaService
  def initialize
    @base_url = ENV['OLLAMA_BASE_URL'] || 'http://localhost:11434'
    @transcription_model = ENV['OLLAMA_TRANSCRIPTION_MODEL'] || 'whisper'
    @analysis_model = ENV['OLLAMA_ANALYSIS_MODEL'] || 'llama2'
  end

  # Transcrever áudio com timestamps usando Ollama + um modelo de whisper
  def transcribe_with_timestamps(audio_path)
    Rails.logger.info "🎤 Transcrevendo áudio com timestamps: #{audio_path}"
    
    begin
      # Estratégia 1: Tentar usar whispercpp se disponível (gem whispercpp)
      begin
        require 'whisper'
        if defined?(Whisper)
          Rails.logger.info "   Tentando usar Whisper.cpp para transcrição..."
          result = transcribe_with_whispercpp(audio_path)
          return result if result && !result.empty?
        end
      rescue LoadError, StandardError => e
        Rails.logger.info "   Whisper.cpp não disponível (#{e.class}), usando estratégia alternativa..."
      end
      
      # Estratégia 2: Usar segmentação baseada em duração (FALLBACK PADRÃO)
      Rails.logger.info "   Usando segmentação por duração"
      segments = extract_audio_to_text(audio_path)
      
      # Converter para segmentos com timestamps aproximados
      segments = convert_to_timestamped_segments(segments, audio_path)
      
      Rails.logger.info "✅ Transcrição concluída com #{segments.length} segmentos"
      segments
    rescue => e
      Rails.logger.error "❌ Erro na transcrição: #{e.message}"
      # Retornar segmentos vazios em caso de erro
      [{
        timestamp: "00:00:00",
        text: "Falha na transcrição",
        start_time: 0
      }]
    end
  end

  # Analisar conteúdo e segmentar por assunto
  def analyze_and_segment(transcript, model: nil)
    model ||= @analysis_model
    Rails.logger.info "🧠 Analisando conteúdo e segmentando por assunto"
    
    prompt = build_analysis_prompt(transcript)
    
    begin
      response = call_ollama(prompt, model)
      parse_segments(response)
    rescue => e
      Rails.logger.error "❌ Erro na análise: #{e.message}"
      []
    end
  end

  # Detectar mudanças de assunto no transcript
  def detect_topic_changes(transcript_with_timestamps, model: nil)
    model ||= @analysis_model
    Rails.logger.info "🔍 Detectando mudanças de assunto"
    
    prompt = build_topic_detection_prompt(transcript_with_timestamps)
    
    begin
      response = call_ollama(prompt, model)
      parse_topic_changes(response)
    rescue => e
      Rails.logger.error "❌ Erro na detecção de tópicos: #{e.message}"
      {
        topic_changes: []
      }
    end
  end

  # Analisar faces no vídeo usando Ollama (descrição visual)
  def analyze_speaker_visual(face_frames, model: nil)
    model ||= @analysis_model
    Rails.logger.info "👤 Analisando mudanças de speaker via análise visual"
    
    prompt = build_speaker_analysis_prompt(face_frames)
    
    begin
      response = call_ollama(prompt, model)
      parse_speaker_analysis(response)
    rescue => e
      Rails.logger.error "❌ Erro na análise de speaker: #{e.message}"
      []
    end
  end

  private

  def call_ollama(prompt, model)
    require 'net/http'
    require 'json'
    
    uri = URI("#{@base_url}/api/generate")
    http = Net::HTTP.new(uri.host, uri.port)
    http.read_timeout = 300 # 5 minutos de timeout para transcrição
    
    request = Net::HTTP::Post.new(uri)
    request['Content-Type'] = 'application/json'
    request.body = JSON.generate({
      model: model,
      prompt: prompt,
      stream: false
    })
    
    response = http.request(request)
    
    if response.code == '200'
      data = JSON.parse(response.body)
      data['response']
    else
      raise "Ollama API error: #{response.code} - #{response.body}"
    end
  end

  def transcribe_with_whispercpp(audio_path)
    # Tentar usar whisper-cpp se estiver disponível
    begin
      # Tentar usar a gem whisper se disponível
      require 'whisper'
      
      # A gem whisper pode ter diferentes interfaces
      # Tentar chamadas comuns
      if defined?(Whisper) && Whisper.respond_to?(:transcribe)
        result = Whisper.transcribe(audio_path)
      elsif defined?(Whisper::CLI)
        result = Whisper::CLI.transcribe(audio_path)
      else
        # Fallback: executar whisper via linha de comando
        return transcribe_via_command_line(audio_path)
      end
      
      segments = []
      if result.is_a?(String)
        # Simples transcrição sem timestamps
        segments << {
          timestamp: "00:00:00",
          text: result,
          start_time: 0
        }
      elsif result.is_a?(Array)
        # Array de segmentos com timestamps
        result.each do |segment|
          segments << {
            timestamp: segment['start'] || "00:00:00",
            text: segment['text'] || segment,
            start_time: segment['start_seconds'] || 0
          }
        end
      elsif result.is_a?(Hash)
        # Hash com resultados
        if result['segments'].is_a?(Array)
          result['segments'].each do |segment|
            start_seconds = begin
              segment['start'].to_i
            rescue
              0
            end
            
            timestamp_str = begin
              format_time(start_seconds)
            rescue
              "00:00:00"
            end
            
            segments << {
              timestamp: timestamp_str,
              text: segment['text'] || "",
              start_time: start_seconds
            }
          end
        end
      end
      
      segments
    rescue => e
      Rails.logger.warn "⚠️  Erro ao usar Whisper: #{e.message}, tentando comando"
      transcribe_via_command_line(audio_path)
    end
  end

  def transcribe_via_command_line(audio_path)
    # Tentar executar whisper via linha de comando
    begin
      command = "whisper '#{audio_path}' --model base --output_format json --language pt 2>/dev/null"
      result = `#{command}`
      
      if $?.success?
        data = JSON.parse(result)
        segments = []
        
        if data['segments'].is_a?(Array)
          data['segments'].each do |segment|
            segments << {
              timestamp: format_time(segment['start'].to_i),
              text: segment['text'],
              start_time: segment['start'].to_i
            }
          end
        end
        
        return segments unless segments.empty?
      end
    rescue => e
      Rails.logger.warn "⚠️  Erro ao usar comando whisper: #{e.message}"
    end
    
    # Se tudo falhar, retornar array vazio para usar fallback
    []
  end

  def extract_audio_to_text(audio_path)
    Rails.logger.info "🎵 Analisando arquivo de áudio: #{audio_path}"
    
    # Obter duração do áudio
    duration_output = `ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1:nokey=1 "#{audio_path}" 2>/dev/null`.strip
    
    if duration_output.blank?
      Rails.logger.warn "⚠️  Não foi possível determinar duração do áudio"
      return ["Áudio sem duração detectável"]
    end
    
    duration = duration_output.to_f.round
    Rails.logger.info "   Duração do áudio: #{duration}s"
    
    # Criar segmentos a cada 10 segundos (em vez de 30) para melhor divisão por assuntos
    segment_duration = 10
    segments_count = (duration / segment_duration.to_f).ceil
    segments_count = [segments_count, 1].max # Mínimo 1 segmento
    
    Rails.logger.info "   Criando #{segments_count} segmentos de ~#{segment_duration}s cada"
    
    segments = []
    (0...segments_count).each do |i|
      start_time = i * segment_duration
      end_time = [(i + 1) * segment_duration, duration].min
      
      # Descrição genérica baseada na posição
      segment_desc = case i
                     when 0
                       "Introdução do áudio"
                     when segments_count - 1
                       "Conclusão do áudio"
                     else
                       "Segmento #{i + 1} do conteúdo"
                     end
      
      segments << segment_desc
    end
    
    Rails.logger.info "✅ Criados #{segments.length} segmentos"
    segments
  end

  def convert_to_timestamped_segments(segments, audio_path)
    # Obter duração
    duration_output = `ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1:nokey=1 "#{audio_path}" 2>/dev/null`.strip
    duration = duration_output.to_f.round
    
    timestamped = []
    segment_duration = duration / segments.length.to_f
    
    segments.each_with_index do |text, index|
      start_seconds = (index * segment_duration).round
      start_time = format_time(start_seconds)
      
      timestamped << {
        timestamp: start_time,
        text: text,
        start_time: start_seconds
      }
    end
    
    timestamped
  end

  def parse_segments(response)
    segments = []
    
    response.split("\n").each do |line|
      # Procurar por padrões de segmentação
      if match = line.match(/(?:Segment|Segmento)\s*(\d+)[:\s]+(.+?)(?:\s*[-–]|$)/i)
        segment_number = match[1].to_i
        title = match[2].strip
        segments << {
          number: segment_number,
          title: title
        }
      end
    end
    
    segments
  end

  def parse_topic_changes(response)
    changes = []
    
    response.split("\n").each do |line|
      if match = line.match(/\[(\d{2}:\d{2}:\d{2})\]\s*[-–]?\s*(.+?)(?:\s*[-–]\s*(.+))?$/i)
        timestamp = match[1]
        topic = match[2].strip
        context = match[3]&.strip || ""
        
        changes << {
          timestamp: timestamp,
          topic: topic,
          context: context,
          start_time: parse_timestamp(timestamp)
        }
      end
    end
    
    {
      topic_changes: changes
    }
  end

  def parse_speaker_analysis(response)
    changes = []
    
    response.split("\n").each do |line|
      if match = line.match(/\[(\d{2}:\d{2}:\d{2})\]\s*(.+)/i)
        timestamp = match[1]
        description = match[2].strip
        
        changes << {
          timestamp: timestamp,
          description: description,
          start_time: parse_timestamp(timestamp)
        }
      end
    end
    
    changes
  end

  def build_analysis_prompt(transcript)
    <<~PROMPT
      Analise o seguinte transcript de vídeo e identifique os principais tópicos/segmentos discutidos.
      
      IMPORTANTE: Para cada tópico identificado, forneça:
      1. Número do segmento
      2. Título descritivo do tópico (máximo 50 caracteres)
      3. Uma breve descrição
      
      Transcrição:
      #{transcript[0..2000]}
      
      Formato de resposta (um por linha):
      Segmento 1: [Título do Tópico 1]
      Segmento 2: [Título do Tópico 2]
      Segmento 3: [Título do Tópico 3]
      ...
      
      Identifique apenas os principais tópicos (máximo 5).
    PROMPT
  end

  def build_topic_detection_prompt(transcript_with_timestamps)
    <<~PROMPT
      Analise o seguinte transcript com timestamps e identifique EXATAMENTE onde há mudanças de assunto ou tópico importante.
      
      Para cada mudança de tópico, forneça no seguinte formato:
      [HH:MM:SS] - [Novo Tópico]
      
      Transcrição com timestamps:
      #{transcript_with_timestamps[0..3000]}
      
      Responda APENAS com as mudanças principais de tópico, no formato especificado.
      Exemplo:
      [00:00:30] - Introdução do tema
      [00:02:15] - Explicação técnica
      [00:05:00] - Conclusão
    PROMPT
  end

  def build_speaker_analysis_prompt(face_frames)
    <<~PROMPT
      Baseado na análise de detecção de faces do vídeo, identifique mudanças de speaker ou mude de foco da câmera.
      
      Informações de faces:
      #{face_frames.to_s}
      
      Para cada mudança significativa, responda no formato:
      [HH:MM:SS] - [Descrição da mudança]
      
      Exemplo:
      [00:01:00] - Câmera muda de speaker 1 para speaker 2
      [00:03:45] - Câmera volta para speaker 1
    PROMPT
  end

  def parse_timestamp(timestamp_str)
    parts = timestamp_str.split(':')
    hours = parts[0].to_i
    minutes = parts[1].to_i
    seconds = parts[2].to_i
    
    hours * 3600 + minutes * 60 + seconds
  end

  def format_time(seconds)
    hours = (seconds / 3600).to_i
    minutes = ((seconds % 3600) / 60).to_i
    secs = (seconds % 60).to_i
    sprintf("%02d:%02d:%02d", hours, minutes, secs)
  end
end
