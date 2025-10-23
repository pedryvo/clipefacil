# Python Configuration
# Set up Python executable path

PYTHON_EXECUTABLE = ENV.fetch('PYTHON_EXECUTABLE', `which python3`.strip)

unless PYTHON_EXECUTABLE.present?
  raise "Python 3 not found. Please ensure Python 3 is installed and in your PATH, or set PYTHON_EXECUTABLE env var."
end

Rails.logger.info "🐍 Python executable: #{PYTHON_EXECUTABLE}"

# Ollama Configuration
ENV['OLLAMA_BASE_URL'] ||= 'http://localhost:11434'
ENV['OLLAMA_TRANSCRIPTION_MODEL'] ||= 'whisper'  # ou 'neural-chat' se não tiver whisper
ENV['OLLAMA_ANALYSIS_MODEL'] ||= 'llama2'  # Para análise de tópicos e conteúdo

Rails.logger.info "🤖 Ollama configured at: #{ENV['OLLAMA_BASE_URL']}"
Rails.logger.info "🎤 Transcription model: #{ENV['OLLAMA_TRANSCRIPTION_MODEL']}"
Rails.logger.info "🧠 Analysis model: #{ENV['OLLAMA_ANALYSIS_MODEL']}"
