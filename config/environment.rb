# Load the Rails application.
require_relative "application"

# Initialize the Rails application.

require "yt_dlp"
require "terrapin"
require "whisper"  # gem whispercpp se carrega como 'whisper'
require "rllama"
require "open3"
require "json"

Rails.application.initialize!
