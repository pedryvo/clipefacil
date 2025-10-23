#!/usr/bin/env ruby
# frozen_string_literal: true

require_relative 'config/environment'

puts "\n" + "="*100
puts "📊 ANÁLISE DETALHADA DE SUB-CLIPS - CLIP MAIS RECENTE"
puts "="*100 + "\n"

# Buscar o clip mais recente
clip = Clip.where('parent_clip_id IS NULL').order(id: :desc).first

if clip.nil?
  puts "❌ Nenhum clip encontrado"
  exit 1
end

# Informações do clip principal
puts "🎬 CLIP PRINCIPAL"
puts "-" * 100
puts "ID: #{clip.id}"
puts "Título: #{clip.title}"
puts "Status: #{clip.status}"
puts "URL Original: #{clip.original_url}"
puts "Vídeo: #{clip.downloaded_video_path}"

# Analisar sub-clips
sub_clips = clip.sub_clips.order(:id)

if sub_clips.empty?
  puts "\n❌ Nenhum sub-clip encontrado"
  exit 1
end

puts "\n📋 INFORMAÇÕES DOS SUB-CLIPS"
puts "-" * 100
puts "Total de sub-clips: #{sub_clips.count}\n"

# Tabela com detalhes
header = sprintf('%-5s %-40s %-10s %-10s %-10s %-12s %-12s', 'ID', 'Título', 'Início', 'Fim', 'Duração(s)', 'Tamanho(MB)', 'Status')
puts header
puts "-" * 100

sizes_by_status = {}
total_size = 0
durations = []
duration_ranges = {}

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
  
  # Agrupar por faixa de duração
  range_key = case duration
              when 0..5
                "0-5s"
              when 6..10
                "6-10s"
              when 11..20
                "11-20s"
              else
                "20s+"
              end
  duration_ranges[range_key] ||= []
  duration_ranges[range_key] << size_mb
  
  # Imprimir linha
  title_truncated = sub.title.truncate(38, omission: '...')
  status_icon = sub.status == 'completed' ? '✅' : '❌'
  puts "#{sprintf('%-5d %-40s %-10s %-10s %-10d %-12.2f %-12s', sub.id, title_truncated, sub.start_time, sub.end_time, duration, size_mb, status_icon)}"
end

# Estatísticas
puts "\n📊 ESTATÍSTICAS GERAIS"
puts "-" * 100

puts "\n⏱️  DURAÇÃO DOS SUB-CLIPS:"
puts "  Mínima:  #{durations.min}s"
puts "  Máxima:  #{durations.max}s"
puts "  Média:   #{(durations.sum.to_f / durations.length).round(2)}s"
puts "  Total:   #{durations.sum}s (#{(durations.sum.to_f / 60).round(2)} minutos)"

puts "\n💾 TAMANHO DOS ARQUIVOS:"
puts "  Tamanho Total:  #{total_size.round(2)} MB"
puts "  Tamanho Médio:  #{(total_size.to_f / sub_clips.count).round(2)} MB"
puts "  Tamanho Mín:    #{sizes_by_status.values.flatten.min.round(2)} MB"
puts "  Tamanho Máx:    #{sizes_by_status.values.flatten.max.round(2)} MB"

completed = sub_clips.where(status: 'completed').count
failed = sub_clips.where(status: 'failed').count
pending = sub_clips.where(status: 'pending').count

puts "\n📌 STATUS DOS SUB-CLIPS:"
puts "  ✅ Completados: #{completed} (#{(completed.to_f / sub_clips.count * 100).round(1)}%)"
puts "  ❌ Falhados:    #{failed} (#{(failed.to_f / sub_clips.count * 100).round(1)}%)"
puts "  ⏳ Pendentes:   #{pending}" if pending > 0

puts "\n📏 VARIAÇÃO POR FAIXA DE DURAÇÃO"
puts "-" * 100

duration_ranges.sort.each do |range, sizes|
  next if sizes.empty?
  puts "\n#{range}:"
  puts "  Quantidade:     #{sizes.length}"
  puts "  Tamanho Mínimo: #{sizes.min.round(2)} MB"
  puts "  Tamanho Máximo: #{sizes.max.round(2)} MB"
  puts "  Tamanho Médio:  #{(sizes.sum.to_f / sizes.length).round(2)} MB"
  puts "  Tamanho Total:  #{sizes.sum.round(2)} MB"
end

puts "\n✨ ANÁLISE DE DIVISÃO POR ASSUNTOS"
puts "-" * 100

if durations.max > durations.min * 3
  puts "✅ Excelente! Os sub-clips VARIAM muito em duração (até #{(durations.max.to_f / durations.min).round(1)}x)"
  puts "   Isso indica ótima divisão por assuntos diferentes!"
elsif durations.max > durations.min * 2
  puts "⚠️  Bom! Os sub-clips VARIAM em duração (até #{(durations.max.to_f / durations.min).round(1)}x)"
  puts "   A divisão por assuntos parece estar funcionando bem"
else
  puts "⚠️  Os sub-clips têm durações similares (até #{(durations.max.to_f / durations.min).round(1)}x)"
  puts "   A divisão pode não estar otimizada para assuntos diferentes"
end

puts "\n" + "="*100 + "\n"
