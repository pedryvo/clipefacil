#!/usr/bin/env python3
import yt_dlp
import sys
import json
import os
import logging
from contextlib import redirect_stdout, redirect_stderr

def download_video(url, clip_id, output_dir="tmp/downloads"):
    """Download video using yt-dlp via Python"""
    
    # Ensure output directory exists
    os.makedirs(output_dir, exist_ok=True)
    
    # Use clip_id for a unique filename
    output_template = os.path.join(output_dir, f'video_{clip_id}.%(ext)s')
    
    ydl_opts = {
        'outtmpl': output_template,
        'format': 'best[height<=720]',
        'noplaylist': True,
        'quiet': True,
        'no_warnings': True,
    }
    
    try:
        with open(os.devnull, 'w') as devnull:
            with redirect_stdout(devnull), redirect_stderr(devnull):
                with yt_dlp.YoutubeDL(ydl_opts) as ydl:
                    info = ydl.extract_info(url, download=True)
                    title = info.get('title', 'Unknown')
                    # The actual filename is in the info dict
                    downloaded_file_path = ydl.prepare_filename(info)

        if os.path.exists(downloaded_file_path):
            return {
                'success': True,
                'file_path': downloaded_file_path,
                'title': title
            }
        else:
            return {
                'success': False,
                'error': f'File not found after download: {downloaded_file_path}'
            }
            
    except Exception as e:
        return {
            'success': False,
            'error': str(e)
        }

if __name__ == '__main__':
    if len(sys.argv) != 3:
        print(json.dumps({'success': False, 'error': 'Usage: python yt_dlp_downloader.py <url> <clip_id>'}))
        sys.exit(1)
    
    url = sys.argv[1]
    clip_id = sys.argv[2]
    result = download_video(url, clip_id)
    print(json.dumps(result))
