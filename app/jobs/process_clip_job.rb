class ProcessClipJob < ApplicationJob
  queue_as :default
  
  # Retry em caso de falha com estratégia mais robusta
  retry_on StandardError, wait: 30.seconds, attempts: 3
  retry_on SolidQueue::Processes::ProcessPrunedError, wait: 30.seconds, attempts: 3

  def perform(clip)
    Rails.logger.info "🚀 Iniciando processamento inteligente do clip #{clip.id}"
    clip.update(status: "processing")

    begin
      # Usar o novo processador inteligente
      processor = SmartClipProcessor.new(clip)
      processor.process
      
    rescue => e
      Rails.logger.error "❌ Erro no processamento inteligente do clip #{clip.id}: #{e.message}"
      Rails.logger.error e.backtrace.first(10).join("\n")
      
      # Determinar em que etapa falhou
      failed_step = determine_failed_step(e.message)
      Rails.logger.error "📍 Clip #{clip.id} falhou na etapa: #{failed_step}"
      
      # Atualizar status baseado na etapa que falhou
      case failed_step
      when "Download do vídeo"
        clip.update(status: "failed")
      when "Extração de áudio"
        clip.update(status: "downloaded") # Manter como downloaded para retry
      when "Transcrição de áudio"
        clip.update(status: "downloaded") # Manter como downloaded para retry
      when "Análise com LLM", "Criação de sub-clips"
        clip.update(status: "transcribed") # Manter como transcribed para retry
      else
        clip.update(status: "failed")
      end
      
      # Re-raise para que o retry funcione
      raise e
    end
  end

  private

  def determine_failed_step(error_message)
    case error_message
    when /download/i, /yt_dlp/i
      "Download do vídeo"
    when /ffmpeg/i, /audio/i
      "Extração de áudio"
    when /whisper/i, /transcribe/i
      "Transcrição de áudio"
    when /llm/i, /rllama/i
      "Análise com LLM"
    when /sub_clip/i, /create/i
      "Criação de sub-clips"
    else
      "Processo desconhecido"
    end
  end
end
