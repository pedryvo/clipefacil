#!/usr/bin/env ruby
# frozen_string_literal: true

# Load Rails environment
require_relative 'config/environment'

# Cores para output
class Colors
  RESET = "\e[0m"
  BOLD = "\e[1m"
  CYAN = "\e[36m"
  GREEN = "\e[32m"
  YELLOW = "\e[33m"
  RED = "\e[31m"
end

def section(title)
  puts "\n#{Colors::BOLD}#{Colors::CYAN}═════════════════════════════════════════════════════════════#{Colors::RESET}"
  puts "#{Colors::BOLD}#{Colors::CYAN}#{title}#{Colors::RESET}"
  puts "#{Colors::BOLD}#{Colors::CYAN}═════════════════════════════════════════════════════════════#{Colors::RESET}\n"
end

def success(msg)
  puts "#{Colors::GREEN}✅ #{msg}#{Colors::RESET}"
end

def error(msg)
  puts "#{Colors::RED}❌ #{msg}#{Colors::RESET}"
end

def info(msg)
  puts "#{Colors::CYAN}ℹ️  #{msg}#{Colors::RESET}"
end

def warning(msg)
  puts "#{Colors::YELLOW}⚠️  #{msg}#{Colors::RESET}"
end

section "🎬 TESTE DIRETO DO SMARTCLIPPROCESSOR"

# URL do vídeo
url = "https://www.youtube.com/watch?v=yIYM_Cdz438"

info "URL: #{url}"
info "Descrição: Trecho da entrevista com Carla Madeira"

begin
  # 1. Criar clip no banco de dados
  section "1️⃣  CRIANDO CLIP NO BANCO"
  
  clip = Clip.create!(
    original_url: url,
    status: "pending",
    title: "Teste SmartProcessor - #{Time.current.strftime('%Y-%m-%d %H:%M:%S')}"
  )
  
  success "Clip criado com ID: #{clip.id}"
  info "Status: #{clip.status}"
  info "URL: #{clip.original_url}"
  
  # 2. Inicializar o processador
  section "2️⃣  INICIALIZANDO SMARTCLIPPROCESSOR"
  
  processor = SmartClipProcessor.new(clip)
  success "Processador inicializado"
  info "Classe: #{processor.class}"
  
  # 3. Executar o processamento
  section "3️⃣  EXECUTANDO PIPELINE COMPLETO"
  
  info "🚀 Iniciando processamento..."
  info "Etapas:"
  info "  1. Download do vídeo"
  info "  2. Extração de áudio"
  info "  3. Transcrição com timestamps"
  info "  4. Análise de conteúdo"
  info "  5. Análise de faces"
  info "  6. Criação de sub-clips com cropping 9:16"
  
  start_time = Time.current
  processor.process
  end_time = Time.current
  duration = (end_time - start_time).round(2)
  
  success "Pipeline concluído em #{duration}s"
  
  # 4. Verificar resultados
  section "4️⃣  VERIFICANDO RESULTADOS"
  
  clip.reload
  
  info "Status do clip principal:"
  puts "  ID: #{clip.id}"
  puts "  Status: #{Colors::GREEN}#{clip.status}#{Colors::RESET}"
  puts "  Título: #{clip.title}"
  puts "  URL: #{clip.original_url}"
  puts "  Vídeo baixado: #{clip.downloaded_video_path}"
  puts "  Criado: #{clip.created_at}"
  
  # 5. Listar sub-clips criados
  section "5️⃣  SUB-CLIPS CRIADOS"
  
  sub_clips = clip.sub_clips
  
  if sub_clips.any?
    success "#{sub_clips.count} sub-clips criados"
    puts ""
    
    sub_clips.each_with_index do |sub, index|
      puts "#{Colors::BOLD}Sub-clip #{index + 1}#{Colors::RESET}"
      puts "  ID: #{sub.id}"
      puts "  Título: #{sub.title}"
      puts "  Status: #{Colors::GREEN}#{sub.status}#{Colors::RESET}"
      puts "  Tempo: #{sub.start_time} → #{sub.end_time}"
      puts "  Vídeo processado: #{sub.downloaded_video_path}"
      puts ""
    end
  else
    warning "Nenhum sub-clip foi criado"
  end
  
  # 6. Verificar arquivos gerados
  section "6️⃣  ARQUIVOS GERADOS"
  
  download_dir = "tmp/downloads"
  if File.directory?(download_dir)
    files = Dir.glob("#{download_dir}/*").select { |f| File.file?(f) }
    
    if files.any?
      success "#{files.count} arquivos no diretório de downloads"
      puts ""
      
      files.each do |file|
        size_mb = (File.size(file) / (1024.0 * 1024.0)).round(2)
        puts "  📄 #{File.basename(file)} (#{size_mb} MB)"
      end
    else
      warning "Nenhum arquivo encontrado em #{download_dir}"
    end
  end
  
  # 7. Resumo final
  section "7️⃣  RESUMO FINAL"
  
  success "Teste concluído com sucesso!"
  puts "\n#{Colors::BOLD}Informações:#{Colors::RESET}"
  puts "  Clip Principal ID: #{clip.id}"
  puts "  Status: #{Colors::GREEN}#{clip.status}#{Colors::RESET}"
  puts "  Sub-clips criados: #{sub_clips.count}"
  puts "  Tempo total: #{duration}s"
  puts "  Timestamp: #{Time.current.strftime('%Y-%m-%d %H:%M:%S')}"
  
  puts "\n#{Colors::BOLD}Próximos passos:#{Colors::RESET}"
  puts "  1. Visualizar clips: http://localhost:3000/clips"
  puts "  2. Ver detalhes: http://localhost:3000/clips/#{clip.id}"
  puts "  3. Acessar arquivos: ls -la tmp/downloads/"
  
rescue => e
  error "Erro durante o processamento: #{e.message}"
  error "Backtrace:"
  puts e.backtrace.first(15).join("\n")
  
  # Atualizar status do clip
  clip.update(status: "failed") if clip
  
  exit 1
end

puts "\n#{Colors::BOLD}#{Colors::GREEN}════════════════════════════════════════════════════════════#{Colors::RESET}"
puts "#{Colors::GREEN}✅ TESTE FINALIZADO COM SUCESSO#{Colors::RESET}"
puts "#{Colors::BOLD}#{Colors::GREEN}════════════════════════════════════════════════════════════#{Colors::RESET}\n"
