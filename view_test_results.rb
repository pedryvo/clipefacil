#!/usr/bin/env ruby
# frozen_string_literal: true

require_relative 'config/environment'

puts "\n" + "="*80
puts "🎬 VISUALIZADOR DE CLIPS - TESTE DO SMARTCLIPPROCESSOR"
puts "="*80 + "\n"

# Buscar o clip de teste
clip = Clip.find_by(id: 2)

if clip.nil?
  puts "❌ Clip de teste não encontrado (ID: 2)"
  exit 1
end

# Informações do clip principal
puts "\n📹 CLIP PRINCIPAL"
puts "-" * 80
puts "ID: #{clip.id}"
puts "Título: #{clip.title}"
puts "URL: #{clip.original_url}"
puts "Status: #{clip.status}"
puts "Criado: #{clip.created_at}"
puts "Vídeo: #{clip.downloaded_video_path}"

# Informações dos sub-clips
sub_clips = clip.sub_clips
puts "\n\n🎞️  SUB-CLIPS CRIADOS"
puts "-" * 80
puts "Total: #{sub_clips.count}"

completed = sub_clips.where(status: 'completed').count
failed = sub_clips.where(status: 'failed').count
pending = sub_clips.where(status: 'pending').count

puts "✅ Completados: #{completed} (#{(completed.to_f / sub_clips.count * 100).round(1)}%)"
puts "❌ Falhados: #{failed} (#{(failed.to_f / sub_clips.count * 100).round(1)}%)"
puts "⏳ Pendentes: #{pending}" if pending > 0

# Estatísticas
puts "\n\n📊 ESTATÍSTICAS"
puts "-" * 80

# Tempo total de processamento
if clip.created_at && clip.updated_at
  duration = (clip.updated_at - clip.created_at).round(2)
  puts "Tempo de processamento: #{duration}s"
  puts "Clips por segundo: #{(sub_clips.count / duration).round(2)}"
end

# Tamanho total dos arquivos
files = Dir.glob("tmp/downloads/cropped-*.mp4")
total_size = files.sum { |f| File.size(f) }
total_size_mb = (total_size / (1024.0 * 1024.0)).round(2)

puts "Vídeos com cropping: #{files.count}"
puts "Tamanho total dos cropped videos: #{total_size_mb} MB"

# Exemplos de clips
puts "\n\n📋 EXEMPLOS DE CLIPS (Primeiros 5)"
puts "-" * 80

sub_clips.limit(5).each_with_index do |sub, index|
  status_icon = sub.status == 'completed' ? '✅' : '❌'
  puts "#{index + 1}. #{status_icon} [#{sub.id}] #{sub.title}"
  puts "   Tempo: #{sub.start_time} → #{sub.end_time}"
  puts "   Arquivo: #{File.basename(sub.downloaded_video_path) if sub.downloaded_video_path}"
end

puts "\n\n🎓 COMANDOS ÚTEIS"
puts "-" * 80
puts "Ver todos os clips:"
puts "  rails console"
puts "  Clip.find(2).sub_clips.each { |c| puts c.title }"
puts ""
puts "Reproduzir um clip:"
puts "  ffplay tmp/downloads/cropped-1.mp4"
puts ""
puts "Listar arquivos gerados:"
puts "  ls -lah tmp/downloads/ | grep cropped | head -20"
puts ""
puts "Ver detalhes no navegador:"
puts "  bin/dev"
puts "  http://localhost:3000/clips/2"

puts "\n" + "="*80 + "\n"
