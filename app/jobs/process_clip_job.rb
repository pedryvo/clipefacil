class ProcessClipJob < ApplicationJob
  queue_as :default

  def perform(clip)
    clip.update(status: "processing")

    # Download video using Python script
    result = `python3 lib/python/yt_dlp_downloader.py "#{clip.original_url}"`
    download_result = JSON.parse(result)
    
    if download_result['success']
      downloaded_file_path = download_result['file_path']
      title = download_result['title']
      clip.update(title: title, status: "downloaded", downloaded_video_path: downloaded_file_path)
    else
      raise "Download failed: #{download_result['error']}"
    end

    # Extract audio
    audio_path = "tmp/downloads/audio-#{clip.id}.wav"
    ffmpeg_audio = Terrapin::CommandLine.new("ffmpeg", "-i :input_path -vn -ar 16000 -ac 1 -c:a pcm_s16le :output_path")
    ffmpeg_audio.run(input_path: downloaded_file_path, output_path: audio_path)

    # Transcribe audio
    model_path = "vendor/models/ggml-base.bin"
    whisper = Whisper::Context.new(model_path)
    params = Whisper::Params.new
    params.language = 'pt'
    params.print_timestamps = true
    whisper.transcribe(audio_path, params)
    result = whisper.full_get_segment_text(0).force_encoding('UTF-8')

    # Save transcript
    transcript_path = "tmp/downloads/transcript-#{clip.id}.txt"
    File.open(transcript_path, "w") do |file|
      file.puts result
    end

    clip.update(status: "transcribed")

    # Analyze transcript with LLM
    transcript = File.read(transcript_path)
    prompt = "A seguir está a transcrição de um vídeo. Identifique as 3 partes mais interessantes e que fariam bons clipes para redes sociais. Para cada parte, forneça o tempo de início e fim no formato [HH:MM:SS.MS --> HH:MM:SS.MS].\n\n#{transcript}"

    llm_model_path = "vendor/models/phi-2.Q2_K.gguf"
    llm = Rllama::Llama.new(llm_model_path)
    llm_result = llm.completion(prompt)

    Rails.logger.info "LLM result for clip #{clip.id}: #{llm_result}"

    # Parse LLM output and create sub-clips
    llm_result.scan(/\[(\d{2}:\d{2}:\d{2}\.\d{3}) --> (\d{2}:\d{2}:\d{2}\.\d{3})\]/).each do |start_time, end_time|
      sub_clip = Clip.create!(
        parent_clip_id: clip.id,
        original_url: clip.original_url,
        start_time: start_time,
        end_time: end_time,
        status: "pending"
      )
      CreateClipJob.perform_later(sub_clip)
    end

    clip.update(status: "analyzed")
  rescue => e
    clip.update(status: "failed")
    Rails.logger.error "Failed to process clip #{clip.id}: #{e.message}"
  end
end
