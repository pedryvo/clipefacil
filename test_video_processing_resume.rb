#!/usr/bin/env ruby

require_relative 'config/environment'

# Configurar qual passo começar (para desenvolvimento)
RESUME_FROM_STEP = ENV['STEP'] ? ENV['STEP'].to_i : 1

# Steps:
# 1 = Download vídeo
# 2 = Extrair áudio
# 3 = Transcrever com Whisper
# 4 = Analisar com Ollama
# 5 = Crop 16:9
# 6 = Criar sub-clips
# 7 = Limpeza

puts "🎬 Testando VideoProcessingService"
puts "📍 Começando no passo: #{RESUME_FROM_STEP}"
puts

# Usar clip 1 ou criar novo
clip = Clip.first || Clip.create!(
  title: "Teste Video Processing",
  original_url: "https://www.youtube.com/watch?v=mTNXJIK0fiA&pp=ugUHEgVwdC1CUg%3D%3D",
  status: "processing"
)

puts "📌 Clip ID: #{clip.id}"
base_path = Rails.root.join("tmp", "downloads")

# PASSO 1: Download vídeo
if RESUME_FROM_STEP <= 1
  puts "\n1️⃣ PASSO 1: Download vídeo"
  puts "📥 Baixando vídeo..."
  system("python3 lib/python/yt_dlp_downloader.py '#{clip.original_url}' #{clip.id}")
  
  video_files = Dir.glob("tmp/downloads/video_#{clip.id}.mp4")
  if video_files.any?
    clip.update(downloaded_video_path: video_files.first, status: "downloaded")
    puts "✅ Vídeo baixado: #{video_files.first}"
  else
    puts "❌ Falha no download do vídeo"
    exit 1
  end
end

# PASSO 2: Extrair áudio
if RESUME_FROM_STEP <= 2
  puts "\n2️⃣ PASSO 2: Extrair áudio"
  audio_path = "#{base_path}/audio-#{clip.id}.wav"
  
  unless File.exist?(audio_path)
    puts "🎵 Extraindo áudio..."
    command = "ffmpeg -i '#{clip.downloaded_video_path}' -vn -acodec pcm_s16le -ar 16000 -ac 1 '#{audio_path}' -y 2>&1"
    result = `#{command}`
    
    if $?.success?
      puts "✅ Áudio extraído: #{File.basename(audio_path)}"
    else
      puts "❌ Erro ao extrair áudio: #{result}"
      exit 1
    end
  else
    puts "⏭️ Áudio já existe"
  end
end

# PASSO 3: Transcrever com Whisper
if RESUME_FROM_STEP <= 3
  puts "\n3️⃣ PASSO 3: Transcrever com Whisper"
  audio_path = "#{base_path}/audio-#{clip.id}.wav"
  json_path = "#{base_path}/transcript-#{clip.id}.json"
  
  unless File.exist?(json_path)
    puts "🎤 Transcrevendo áudio..."
    command = "whisper '#{audio_path}' --model base --output_format json --language pt --output_dir '#{base_path}' 2>&1"
    result = `#{command}`
    
    if $?.success?
      # Renomear arquivo JSON
      base_name = File.basename(audio_path, '.*')
      original_json = "#{base_path}/#{base_name}.json"
      
      if File.exist?(original_json)
        FileUtils.mv(original_json, json_path)
      end
      
      if File.exist?(json_path)
        data = JSON.parse(File.read(json_path))
        segment_count = data['segments'].is_a?(Array) ? data['segments'].length : 0
        puts "✅ Transcrição concluída: #{segment_count} segmentos"
      end
    else
      puts "❌ Erro na transcrição: #{result}"
      exit 1
    end
  else
    puts "⏭️ Transcrição já existe"
  end
end

# PASSO 4: Analisar com Ollama
if RESUME_FROM_STEP <= 4
  puts "\n4️⃣ PASSO 4: Analisar com Ollama"
  json_path = "#{base_path}/transcript-#{clip.id}.json"
  
  if File.exist?(json_path)
    data = JSON.parse(File.read(json_path))
    
    if data['segments'].is_a?(Array) && data['segments'].any?
      transcript_text = data['segments'].map do |seg|
        start_time = seg['start'].to_i
        hours = start_time / 3600
        minutes = (start_time % 3600) / 60
        secs = start_time % 60
        time_str = sprintf("%02d:%02d:%02d", hours, minutes, secs)
        "[#{time_str}] #{seg['text']}"
      end.join("\n")
      
      puts "🧠 Analisando com Ollama..."
      ollama_service = OllamaService.new
      analysis = ollama_service.analyze_and_segment(transcript_text)
      
      segments = if analysis.is_a?(Array) && analysis.any?
                   analysis
                 elsif analysis.is_a?(Hash) && analysis[:segments].is_a?(Array) && !analysis[:segments].empty?
                   analysis[:segments]
                 else
                   []
                 end
      
      if segments.any?
        puts "✅ Análise concluída: #{segments.length} segmentos"
        segments.each_with_index do |seg, i|
          start_time = seg[:start_time] || seg['start_time'] || 0
          end_time = seg[:end_time] || seg['end_time'] || 0
          title = seg[:title] || seg['title'] || seg[:topic] || "Parte #{i + 1}"
          
          hours_s = start_time / 3600
          mins_s = (start_time % 3600) / 60
          secs_s = start_time % 60
          
          hours_e = end_time / 3600
          mins_e = (end_time % 3600) / 60
          secs_e = end_time % 60
          
          puts "   #{i+1}. #{title}: #{sprintf('%02d:%02d:%02d', hours_s, mins_s, secs_s)} - #{sprintf('%02d:%02d:%02d', hours_e, mins_e, secs_e)}"
        end
      else
        puts "⚠️ Usando fallback: 3 segmentos"
      end
    end
  end
end

# PASSO 5: Crop 16:9
if RESUME_FROM_STEP <= 5
  puts "\n5️⃣ PASSO 5: Crop 16:9"
  cropped_path = "#{base_path}/cropped-#{clip.id}.mp4"
  
  unless File.exist?(cropped_path)
    puts "🎬 Cortando vídeo para 16:9..."
    command = "ffmpeg -i '#{clip.downloaded_video_path}' -vf 'scale=1280:720:force_original_aspect_ratio=decrease,pad=1280:720:(ow-iw)/2:(oh-ih)/2' -c:a copy '#{cropped_path}' -y 2>&1"
    result = `#{command}`
    
    if $?.success? && File.exist?(cropped_path)
      size_mb = File.size(cropped_path) / 1024.0 / 1024.0
      puts "✅ Vídeo cropado: #{File.basename(cropped_path)} (#{size_mb.round(2)} MB)"
    else
      puts "❌ Erro no crop: #{result}"
      exit 1
    end
  else
    puts "⏭️ Vídeo cropado já existe"
  end
end

# PASSO 6: Criar sub-clips
if RESUME_FROM_STEP <= 6
  puts "\n6️⃣ PASSO 6: Criar sub-clips"
  
  if clip.sub_clips.count == 0
    puts "✂️ Criando sub-clips..."
    
    # Usar Ollama para análise
    json_path = "#{base_path}/transcript-#{clip.id}.json"
    data = JSON.parse(File.read(json_path))
    transcript_text = data['segments'].map do |seg|
      start_time = seg['start'].to_i
      hours = start_time / 3600
      minutes = (start_time % 3600) / 60
      secs = start_time % 60
      time_str = sprintf("%02d:%02d:%02d", hours, minutes, secs)
      "[#{time_str}] #{seg['text']}"
    end.join("\n")
    
    ollama_service = OllamaService.new
    analysis = ollama_service.analyze_and_segment(transcript_text)
    
    segments = if analysis.is_a?(Array) && analysis.any?
                 analysis
               elsif analysis.is_a?(Hash) && analysis[:segments].is_a?(Array) && !analysis[:segments].empty?
                 analysis[:segments]
               else
                 # Fallback
                 total_duration = data['segments'].last['end'].to_i
                 segment_duration = total_duration / 3.0
                 
                 [
                   { start_time: 0, end_time: segment_duration.round, title: "Parte 1" },
                   { start_time: segment_duration.round, end_time: (2 * segment_duration).round, title: "Parte 2" },
                   { start_time: (2 * segment_duration).round, end_time: total_duration, title: "Parte 3" }
                 ]
               end
    
    cropped_path = "#{base_path}/cropped-#{clip.id}.mp4"
    
    segments.each_with_index do |segment, index|
      begin
        start_seconds = segment[:start_time] || segment['start_time'] || 0
        end_seconds = segment[:end_time] || segment['end_time'] || start_seconds + 60
        title = segment[:title] || segment['title'] || segment[:topic] || "Parte #{index + 1}"
        
        # Limitar a 3 minutos (180 segundos)
        MAX_DURATION = 180
        if (end_seconds - start_seconds) > MAX_DURATION
          puts "   ⚠️ Segmento #{index + 1} excede 3 minutos, limitando"
          end_seconds = start_seconds + MAX_DURATION
        end
        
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
         
        sub_clip = clip.sub_clips.create!(
          title: "#{clip.title} - #{title}",
          original_url: clip.original_url,
          start_time: sprintf("%02d:%02d:%02d", start_seconds / 3600, (start_seconds % 3600) / 60, start_seconds % 60),
          end_time: sprintf("%02d:%02d:%02d", end_seconds / 3600, (end_seconds % 3600) / 60, end_seconds % 60),
          status: "processing"
        )
        
        output_path = "#{base_path}/sub-clip-#{sub_clip.id}.mp4"
        
        start_time_str = sprintf("%02d:%02d:%02d", start_seconds / 3600, (start_seconds % 3600) / 60, start_seconds % 60)
        end_time_str = sprintf("%02d:%02d:%02d", end_seconds / 3600, (end_seconds % 3600) / 60, end_seconds % 60)
        
        command = "ffmpeg -i '#{cropped_path}' -ss #{start_time_str} -to #{end_time_str} -c copy '#{output_path}' -y 2>&1"
        
        puts "   ✂️ Cortando sub-clip #{index + 1}: #{start_time_str} - #{end_time_str}"
        result = `#{command}`
        
        if $?.success? && File.exist?(output_path)
          size_mb = File.size(output_path) / 1024.0 / 1024.0
          puts "      ✅ #{File.basename(output_path)} (#{size_mb.round(2)} MB)"
          
          sub_clip.update(
            status: "completed",
            downloaded_video_path: output_path
          )
        else
          puts "      ❌ Erro: #{result}"
          sub_clip.update(status: "failed")
        end
        
      rescue => e
        puts "   ❌ Erro ao criar sub-clip: #{e.message}"
      end
    end
  else
    puts "⏭️ Sub-clips já existem (#{clip.sub_clips.count})"
  end
end

# Resumo final
puts "\n✅ Teste concluído!"
puts "\n=== RESUMO ==="
clip.reload
puts "Clip: #{clip.title}"
puts "Status: #{clip.status}"
puts "Sub-clips: #{clip.sub_clips.count}"
puts "  - Completados: #{clip.sub_clips.where(status: 'completed').count}"
puts "  - Falhados: #{clip.sub_clips.where(status: 'failed').count}"

puts "\n=== ARQUIVOS GERADOS ===" 
Dir.glob('tmp/downloads/*.mp4').each do |file|
  size_mb = File.size(file)/1024/1024.0
  puts "#{File.basename(file)}: #{size_mb.round(2)} MB"
end
