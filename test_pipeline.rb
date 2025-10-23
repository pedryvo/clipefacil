#!/usr/bin/env ruby
# Test script for the Clipefacil pipeline

require_relative 'config/environment'

puts "=" * 80
puts "🎬 CLIPEFACIL - TESTE DE PIPELINE COMPLETO"
puts "=" * 80
puts

# URL do vídeo de teste
test_url = "https://www.youtube.com/watch?v=yIYM_Cdz438"

puts "📹 URL de Teste:"
puts "   #{test_url}"
puts

# 1. Criar clip
puts "1️⃣  Criando clip no banco..."
begin
  clip = Clip.create!(
    original_url: test_url,
    status: "pending"
  )
  puts "   ✅ Clip criado com ID: #{clip.id}"
  puts "   Status: #{clip.status}"
rescue => e
  puts "   ❌ Erro ao criar clip: #{e.message}"
  exit 1
end

puts

# 2. Enfileirar job
puts "2️⃣  Enfileirando ProcessClipJob..."
begin
  ProcessClipJob.perform_later(clip)
  puts "   ✅ Job enfileirado com sucesso"
rescue => e
  puts "   ❌ Erro ao enfileirar: #{e.message}"
  exit 1
end

puts

# 3. Verificar configuração
puts "3️⃣  Verificando Configuração..."
puts "   OLLAMA_BASE_URL: #{ENV['OLLAMA_BASE_URL']}"
puts "   OLLAMA_TRANSCRIPTION_MODEL: #{ENV['OLLAMA_TRANSCRIPTION_MODEL']}"
puts "   OLLAMA_ANALYSIS_MODEL: #{ENV['OLLAMA_ANALYSIS_MODEL']}"

puts

# 4. Verificar dependências
puts "4️⃣  Verificando Dependências..."

# FFmpeg
begin
  ffmpeg_version = `ffmpeg -version 2>&1 | head -1`.strip
  puts "   ✅ FFmpeg: OK (#{ffmpeg_version})"
rescue
  puts "   ❌ FFmpeg não encontrado"
end

# Python
begin
  python_version = `python3 --version 2>&1`.strip
  puts "   ✅ Python: #{python_version}"
rescue
  puts "   ⚠️  Python não encontrado"
end

# OpenCV via Python
begin
  result = `python3 -c "import cv2; print(f'OpenCV {cv2.__version__}')" 2>&1`.strip
  if $?.success?
    puts "   ✅ OpenCV: #{result}"
  else
    puts "   ⚠️  OpenCV: Pode precisar de instalação"
  end
rescue
  puts "   ⚠️  OpenCV: Verificação falhou"
end

# Ollama
begin
  require 'net/http'
  uri = URI('http://localhost:11434/api/tags')
  http = Net::HTTP.new(uri.host, uri.port)
  http.read_timeout = 5
  request = Net::HTTP::Get.new(uri)
  response = http.request(request)
  
  if response.code == '200'
    data = JSON.parse(response.body)
    models = data['models']&.map { |m| m['name'] } || []
    if models.any?
      puts "   ✅ Ollama: Conectado"
      puts "      Modelos: #{models.join(', ')}"
    else
      puts "   ⚠️  Ollama: Conectado mas sem modelos"
      puts "      → Instale: ollama pull whisper llama2"
    end
  else
    puts "   ⚠️  Ollama: Conectado mas sem resposta"
  end
rescue Errno::ECONNREFUSED
  puts "   ❌ Ollama: Não está rodando"
  puts "      → Inicie com: ollama serve"
rescue => e
  puts "   ⚠️  Ollama: #{e.message}"
end

puts

# 5. Informações do clip
puts "5️⃣  Informações do Clip:"
clip.reload
puts "   ID: #{clip.id}"
puts "   URL: #{clip.original_url}"
puts "   Status: #{clip.status}"
puts "   Criado em: #{clip.created_at}"
puts

# 6. Status da fila
puts "6️⃣  Status da Fila SolidQueue:"
begin
  job_count = SolidQueue::Job.count
  puts "   Total de jobs: #{job_count}"
  puts "   Jobs pendentes: #{SolidQueue::Job.where(finished_at: nil).count}"
  puts "   Jobs completos: #{SolidQueue::Job.where.not(finished_at: nil).count}"
rescue => e
  puts "   ⚠️  Não foi possível contar jobs: #{e.message}"
end

puts

# 7. Próximos passos
puts "7️⃣  Próximos Passos:"
puts "   ✓ Clip foi enfileirado com sucesso!"
puts
puts "   Para processar o clip, execute em outro terminal:"
puts "   $ bin/jobs"
puts
puts "   Para monitorar o processamento:"
puts "   $ rails server  # (em outro terminal)"
puts "   → http://localhost:3000/solid_queue"
puts
puts "   Para ver logs em tempo real:"
puts "   $ tail -f log/development.log | grep -E '🚀|✅|❌|👤|🎬'"
puts

puts "=" * 80
puts "✅ Teste completado! Clip está na fila para processamento."
puts "=" * 80
