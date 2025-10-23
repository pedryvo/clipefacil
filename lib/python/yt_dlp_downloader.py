#!/usr/bin/env python3
import yt_dlp
import sys
import json
import os
import logging
from contextlib import redirect_stdout, redirect_stderr

def download_video(url, output_dir="tmp/downloads"):
    """Download video using yt-dlp via Python"""
    
    # Ensure output directory exists
    os.makedirs(output_dir, exist_ok=True)
    
    ydl_opts = {
        'outtmpl': os.path.join(output_dir, '%(title)s.%(ext)s'),
        'format': 'best[height<=720]',  # Limit to 720p to avoid large files
        'noplaylist': True,
        'extract_flat': False,
        'writethumbnail': False,
        'writeinfojson': False,
        'writesubtitles': False,
        'writeautomaticsub': False,
        'quiet': True,  # Suppress output
        'no_warnings': True,  # Suppress warnings
    }
    
    try:
        # Redirect all output to suppress yt-dlp output
        with open(os.devnull, 'w') as devnull:
            with redirect_stdout(devnull), redirect_stderr(devnull):
                with yt_dlp.YoutubeDL(ydl_opts) as ydl:
                    # Get video info first
                    info = ydl.extract_info(url, download=False)
                    title = info.get('title', 'Unknown')
                    
                    # Download the video
                    ydl.download([url])
        
        # Find the downloaded file
        for file in os.listdir(output_dir):
            if file.endswith(('.mp4', '.webm', '.mkv', '.m4a')):
                file_path = os.path.join(output_dir, file)
                return {
                    'success': True,
                    'file_path': file_path,
                    'title': title
                }
        
        return {
            'success': False,
            'error': 'No video file found after download'
        }
            
    except Exception as e:
        return {
            'success': False,
            'error': str(e)
        }

if __name__ == '__main__':
    if len(sys.argv) != 2:
        print(json.dumps({'success': False, 'error': 'Usage: python yt_dlp_downloader.py <url>'}))
        sys.exit(1)
    
    url = sys.argv[1]
    result = download_video(url)
    print(json.dumps(result))
