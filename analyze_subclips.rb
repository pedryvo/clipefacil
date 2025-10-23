#!/usr/bin/env ruby
# frozen_string_literal: true

require_relative 'config/environment'

puts "\n" + "="*100
puts "📊 ANÁLISE DETALHADA DE SUB-CLIPS"
puts "="*100 + "\n"

# Buscar o clip de teste
clip = Clip.find_by(id: 2)

if clip.nil?
  puts "❌ Clip de teste não encontrado (ID: 2)"
  exit 1
end

# Informações do clip principal
puts "🎬 CLIP PRINCIPAL"
puts "-" * 100
puts "ID: #{clip.id}"
puts "Título: #{clip.title}"
puts "Status: #{clip.status}"
puts "URL Original: #{clip.original_url}"

# Analisar sub-clips
sub_clips = clip.sub_clips.order(:id)

puts "\n📋 INFORMAÇÕES DOS SUB-CLIPS"
puts "-" * 100
puts "Total de sub-clips: #{sub_clips.count}"

# Tabela com detalhes
puts "\n#{sprintf('%-5s %-50s %-10s %-10s %-12s %-15s %-15s', 'ID', 'Título', 'Início', 'Fim', 'Duração(s)', 'Tamanho(MB)', 'Status')}"
puts "-" * 100

sizes_by_status = {}
total_size = 0
durations = []

sub_clips.each do |sub|
  # Calcular duração em segundos
  start_parts = sub.start_time.split(':')
  end_parts = sub.end_time.split(':')
  
  start_seconds = start_parts[0].to_i * 3600 + start_parts[1].to_i * 60 + start_parts[2].to_i
  end_seconds = end_parts[0].to_i * 3600 + end_parts[1].to_i * 60 + end_parts[2].to_i
  
  duration = end_seconds - start_seconds
  durations << duration

  # Obter tamanho do arquivo
  file_path = sub.downloaded_video_path
  size_mb = 0
  
  if file_path && File.exist?(file_path)
    size_bytes = File.size(file_path)
    size_mb = (size_bytes / (1024.0 * 1024.0)).round(2)
  end
  
  total_size += size_mb
  
  # Agrupar por status
  sizes_by_status[sub.status] ||= []
  sizes_by_status[sub.status] << size_mb
  
  # Imprimir linha
  title_truncated = sub.title.truncate(48, omission: '...')
  puts "#{sprintf('%-5d %-50s %-10s %-10s %-12d %-15.2f %-15s', sub.id, title_truncated, sub.start_time, sub.end_time, duration, size_mb, sub.status)}"
end

# Estatísticas
puts "\n📊 ESTATÍSTICAS GERAIS"
puts "-" * 100

puts "\nDuração dos Sub-clips:"
puts "  Mínima: #{durations.min}s"
puts "  Máxima: #{durations.max}s"
puts "  Média: #{(durations.sum.to_f / durations.length).round(2)}s"
puts "  Total: #{durations.sum}s"

puts "\nTamanho dos Arquivos:"
puts "  Tamanho Total: #{total_size.round(2)} MB"
puts "  Tamanho Médio: #{(total_size.to_f / sub_clips.count).round(2)} MB"

completed = sub_clips.where(status: 'completed').count
failed = sub_clips.where(status: 'failed').count
pending = sub_clips.where(status: 'pending').count

puts "\nStatus dos Sub-clips:"
puts "  ✅ Completados: #{completed} (#{(completed.to_f / sub_clips.count * 100).round(1)}%)"
puts "  ❌ Falhados: #{failed} (#{(failed.to_f / sub_clips.count * 100).round(1)}%)"
puts "  ⏳ Pendentes: #{pending}" if pending > 0

puts "\n📏 VARIAÇÃO DE TAMANHOS"
puts "-" * 100

sizes_by_status.each do |status, sizes|
  puts "\n#{status.upcase}:"
  puts "  Quantidade: #{sizes.length}"
  puts "  Tamanho Mínimo: #{sizes.min.round(2)} MB"
  puts "  Tamanho Máximo: #{sizes.max.round(2)} MB"
  puts "  Tamanho Médio: #{(sizes.sum.to_f / sizes.length).round(2)} MB"
  puts "  Tamanho Total: #{sizes.sum.round(2)} MB"
end

puts "\n✨ CONCLUSÃO"
puts "-" * 100

if durations.max > durations.min * 2
  puts "✅ Os sub-clips VARIAM significativamente em tamanho"
  puts "   Isso indica que o sistema está dividindo corretamente por assuntos!"
else
  puts "⚠️  Os sub-clips têm tamanhos similares"
  puts "   A divisão pode não estar otimizada para assuntos diferentes"
end

puts "\n" + "="*100 + "\n"
