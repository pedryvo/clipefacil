# frozen_string_literal: true

class OllamaService
  def initialize
    @transcription_model = ENV['OLLAMA_TRANSCRIPTION_MODEL'] || 'whisper'
    @analysis_model = ENV['OLLAMA_ANALYSIS_MODEL'] || 'llama2'
  end

  # Transcrever áudio com timestamps usando Whisper
  def transcribe_with_timestamps(audio_path)
    Rails.logger.info "🎤 Transcrevendo áudio com Whisper: #{audio_path}"
    
    begin
      # Usar Whisper via linha de comando
      Rails.logger.info "🎯 Usando Whisper para transcrição precisa..."
      result = transcribe_with_whisper(audio_path)
      
      if result && !result.empty?
        Rails.logger.info "✅ Whisper concluído com #{result.length} segmentos"
        Rails.logger.info "📝 Transcript completo:"
        result.each_with_index do |segment, i|
          Rails.logger.info "   #{i+1}. [#{segment[:timestamp]}] #{segment[:text]}"
        end
        return result
      else
        Rails.logger.error "❌ Whisper falhou - nenhum segmento retornado"
        raise "Whisper falhou na transcrição"
      end
    rescue => e
      Rails.logger.error "❌ Erro na transcrição com Whisper: #{e.message}"
      # Retornar segmentos vazios em caso de erro
      [{
        timestamp: "00:00:00",
        text: "Falha na transcrição com Whisper",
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
      { topic_changes: [] }
    end
  end

  # Analisar speaker visual
  def analyze_speaker_visual(face_frames, model: nil)
    model ||= @analysis_model
    Rails.logger.info "👤 Analisando speaker visual"
    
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

  def transcribe_with_whisper(audio_path)
    # Usar Whisper via linha de comando
    begin
      # Criar arquivo de saída JSON
      output_file = "#{audio_path}.json"
      command = "whisper '#{audio_path}' --model base --output_format json --language pt --output_dir '#{File.dirname(audio_path)}'"
      Rails.logger.info "🎯 Executando Whisper: #{command}"
      result = `#{command} 2>&1`
      
      Rails.logger.info "📊 Resultado do Whisper: #{result}"
      
      if $?.success?
        Rails.logger.info "✅ Whisper executado com sucesso"
        
        # Procurar arquivo JSON gerado
        json_file = "#{File.basename(audio_path, '.*')}.json"
        json_path = File.join(File.dirname(audio_path), json_file)
        
        if File.exist?(json_path)
          Rails.logger.info "📄 Arquivo JSON encontrado: #{json_path}"
          
          # Parse do resultado JSON
          begin
            data = JSON.parse(File.read(json_path))
            segments = []
            
            if data['segments'].is_a?(Array)
              data['segments'].each do |segment|
                segments << {
                  timestamp: format_time(segment['start'].to_i),
                  text: segment['text'].strip,
                  start_time: segment['start'].to_i,
                  end_time: segment['end'].to_i
                }
              end
            end
            
            Rails.logger.info "📊 Whisper retornou #{segments.length} segmentos"
            return segments
          rescue JSON::ParserError => e
            Rails.logger.warn "⚠️ Erro ao parsear resultado do Whisper: #{e.message}"
            Rails.logger.debug "Resultado: #{result}"
          end
        else
          Rails.logger.warn "⚠️ Arquivo JSON não encontrado: #{json_path}"
        end
      else
        Rails.logger.warn "⚠️ Whisper falhou: #{result}"
      end
    rescue => e
      Rails.logger.warn "⚠️ Erro ao executar Whisper: #{e.message}"
    end
    
    # Se falhar, retornar array vazio
    []
  end

  def call_ollama(prompt, model)
    Rails.logger.info "🤖 Chamando Ollama com modelo: #{model}"
    
    uri = URI("#{ENV['OLLAMA_BASE_URL'] || 'http://localhost:11434'}/api/generate")
    http = Net::HTTP.new(uri.host, uri.port)
    http.read_timeout = 300 # 5 minutos
    
    request = Net::HTTP::Post.new(uri)
    request['Content-Type'] = 'application/json'
    request.body = {
      model: model,
      prompt: prompt,
      stream: false
    }.to_json
    
    response = http.request(request)
    
    if response.code == '200'
      data = JSON.parse(response.body)
      data['response']
    else
      raise "Erro na API Ollama: #{response.code} - #{response.body}"
    end
  end

  def build_analysis_prompt(transcript)
    <<~PROMPT
      Você é um especialista em análise de conteúdo de vídeo. Analise o transcript abaixo e divida em EXATAMENTE 3 principais tópicos/seções com seus tempos de início e fim.
      
      INSTRUÇÕES CRÍTICAS:
      - Divida o conteúdo em EXATAMENTE 3 partes
      - Cada parte deve ser um tópico distinto e importante
      - Identifique o tempo (HH:MM:SS) de INÍCIO e FIM de cada tópico
      - Use os timestamps do transcript para determinar os horários
      - Os tempos devem cobrir todo o vídeo de forma contínua
      
      TRANSCRIPT COM TIMESTAMPS:
      #{transcript[0..5000]}
      
      FORMATO DE RESPOSTA (OBRIGATÓRIO - respeite exatamente):
      1|[HH:MM:SS]|[HH:MM:SS]|Título do Primeiro Tópico
      2|[HH:MM:SS]|[HH:MM:SS]|Título do Segundo Tópico
      3|[HH:MM:SS]|[HH:MM:SS]|Título do Terceiro Tópico
      
      Exemplo de resposta correta:
      1|00:00:00|00:05:30|Introdução e Apresentação
      2|00:05:30|00:10:00|Discussão sobre Tecnologia
      3|00:10:00|00:15:00|Conclusão e Próximos Passos
    PROMPT
  end

  def build_topic_detection_prompt(transcript_with_timestamps)
    <<~PROMPT
      Você é um especialista em análise de conteúdo. Analise o transcript com timestamps e identifique EXATAMENTE onde há mudanças significativas de assunto.
      
      INSTRUÇÕES:
      - Identifique apenas mudanças IMPORTANTES de tópico
      - Use os timestamps fornecidos
      - Máximo 3 mudanças principais
      
      TRANSCRIPT COM TIMESTAMPS:
      #{transcript_with_timestamps[0..3000]}
      
      FORMATO DE RESPOSTA (obrigatório):
      [HH:MM:SS] - [Nome do Novo Tópico]
      [HH:MM:SS] - [Nome do Segundo Tópico]
      
      Exemplo:
      [00:02:30] - Discussão sobre Carreira
      [00:08:15] - Análise de Mercado
    PROMPT
  end

  def build_speaker_analysis_prompt(face_frames)
    <<~PROMPT
      Baseado na análise de detecção de faces do vídeo, identifique mudanças de speaker ou mude de foco da câmera.
      
      DADOS DE FACE:
      #{face_frames}
      
      FORMATO DE RESPOSTA:
      [HH:MM:SS] - [Descrição da mudança]
      
      Exemplo:
      [00:01:30] - Mudança de speaker detectada
      [00:03:45] - Foco da câmera alterado
    PROMPT
  end

  def parse_segments(response)
    segments = []
    
    response.split("\n").each do |line|
      line = line.strip
      next if line.empty?
      
      # Novo formato: 1|[HH:MM:SS]|[HH:MM:SS]|Título
      if match = line.match(/^(\d+)\s*\|\s*\[?(\d{2}:\d{2}:\d{2})\]?\s*\|\s*\[?(\d{2}:\d{2}:\d{2})\]?\s*\|\s*(.+)$/i)
        number = match[1].to_i
        start_time_str = match[2]
        end_time_str = match[3]
        title = match[4].strip
        
        start_time = parse_timestamp(start_time_str)
        end_time = parse_timestamp(end_time_str)
        
        segments << {
          number: number,
          title: title,
          start_time: start_time,
          end_time: end_time,
          start_time_str: start_time_str,
          end_time_str: end_time_str
        }
        Rails.logger.info "✅ Segmento #{number}: #{title} (#{start_time_str} - #{end_time_str})"
      
      # Padrão alternativo antigo: Segmento 1: Título
      elsif match = line.match(/(?:Segment|Segmento)\s*(\d+)[:\s]+(.+?)(?:\s*[-–]|$)/i)
        segment_number = match[1].to_i
        title = match[2].strip
        segments << {
          number: segment_number,
          title: title
        }
        Rails.logger.info "✅ Segmento #{segment_number}: #{title}"
      end
    end
    
    Rails.logger.info "📊 Total de segmentos encontrados: #{segments.length}"
    segments
  end

  def parse_topic_changes(response)
    changes = []
    
    Rails.logger.info "🔍 Analisando mudanças de tópico: #{response}"
    
    response.split("\n").each do |line|
      line = line.strip
      next if line.empty?
      
      # Padrão principal: [HH:MM:SS] - Tópico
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
        Rails.logger.info "✅ Mudança de tópico em #{timestamp}: #{topic}"
      # Padrão alternativo: HH:MM:SS - Tópico
      elsif match = line.match(/^(\d{2}:\d{2}:\d{2})\s*[-–]?\s*(.+)$/i)
        timestamp = match[1]
        topic = match[2].strip
        
        changes << {
          timestamp: timestamp,
          topic: topic,
          context: "",
          start_time: parse_timestamp(timestamp)
        }
        Rails.logger.info "✅ Mudança de tópico (alt) em #{timestamp}: #{topic}"
      end
    end
    
    Rails.logger.info "📊 Total de mudanças de tópico: #{changes.length}"
    {
      topic_changes: changes
    }
  end

  def parse_speaker_analysis(response)
    changes = []
    
    response.split("\n").each do |line|
      if match = line.match(/\[(\d{2}:\d{2}:\d{2})\]\s*[-–]?\s*(.+)$/i)
        changes << {
          timestamp: match[1],
          description: match[2].strip,
          time_formatted: match[1]
        }
      end
    end
    
    changes
  end

  def parse_timestamp(time_str)
    parts = time_str.split(':').map(&:to_i)
    if parts.length == 3
      parts[0] * 3600 + parts[1] * 60 + parts[2]
    else
      0
    end
  end

  def format_time(seconds)
    hours = seconds / 3600
    minutes = (seconds % 3600) / 60
    secs = seconds % 60
    format("%02d:%02d:%02d", hours, minutes, secs)
  end
end
