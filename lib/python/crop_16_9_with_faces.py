#!/usr/bin/env python3
"""
Crop vídeo para formato 9:16 (vertical/portrait) com foco nos rostos detectados
Detecta rostos em frames do vídeo e ajusta o crop para centralizar nos rostos
"""

import cv2
import numpy as np
import json
import sys
import os

def detect_faces_and_get_crop_bounds(video_path, num_frames_to_check=10):
    """
    Detecta rostos em varios frames do vídeo e retorna as coordenadas ideais para crop 9:16
    """
    try:
        face_cascade = cv2.CascadeClassifier(
            cv2.data.haarcascades + 'haarcascade_frontalface_default.xml'
        )
        
        cap = cv2.VideoCapture(video_path)
        if not cap.isOpened():
            return None
        
        # Obter informações do vídeo
        total_frames = int(cap.get(cv2.CAP_PROP_FRAME_COUNT))
        width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))
        height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
        fps = cap.get(cv2.CAP_PROP_FPS)
        
        print(f"Vídeo: {width}x{height} @ {fps} fps, {total_frames} frames")
        
        # Coletar coordenadas de rostos de vários frames
        face_centers = []
        frame_indices = np.linspace(0, total_frames - 1, num_frames_to_check, dtype=int)
        
        for frame_idx in frame_indices:
            cap.set(cv2.CAP_PROP_POS_FRAMES, frame_idx)
            ret, frame = cap.read()
            
            if not ret:
                continue
            
            # Detectar rostos
            gray = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
            faces = face_cascade.detectMultiScale(gray, 1.1, 4)
            
            for (x, y, w, h) in faces:
                # Calcular centro do rosto
                center_x = x + w // 2
                center_y = y + h // 2
                face_centers.append((center_x, center_y))
        
        cap.release()
        
        if not face_centers:
            print("Nenhum rosto detectado, usando centro da tela")
            # Fallback: crop 9:16 centralizado
            crop_height = height
            crop_width = int(crop_height * 9 / 16)
            crop_x = (width - crop_width) // 2
            crop_y = 0
            
            return {
                'crop_x': crop_x,
                'crop_y': crop_y,
                'crop_w': crop_width,
                'crop_h': crop_height,
                'video_width': width,
                'video_height': height,
                'face_center_x': width // 2,
                'face_center_y': height // 2
            }
        
        # Calcular média dos centros de rostos
        avg_face_x = int(np.mean([c[0] for c in face_centers]))
        avg_face_y = int(np.mean([c[1] for c in face_centers]))
        
        print(f"Rosto detectado em média em: ({avg_face_x}, {avg_face_y})")
        
        # Calcular crop 9:16 (vertical)
        # 9:16 = altura / largura, então largura = altura * 9/16
        crop_height = height  # Usar altura total
        crop_width = int(crop_height * 9 / 16)  # Calcular largura proporcional
        
        # Centralizar horizontalmente no rosto
        crop_x = max(0, min(avg_face_x - crop_width // 2, width - crop_width))
        crop_y = 0  # Sempre do topo
        
        print(f"Crop 9:16: {crop_width}x{crop_height} em posição ({crop_x}, {crop_y})")
        
        return {
            'crop_x': crop_x,
            'crop_y': crop_y,
            'crop_w': crop_width,
            'crop_h': crop_height,
            'video_width': width,
            'video_height': height,
            'face_center_x': avg_face_x,
            'face_center_y': avg_face_y
        }
        
    except Exception as e:
        print(f"Erro na detecção de rostos: {e}", file=sys.stderr)
        return None

def crop_video(input_path, output_path, crop_bounds):
    """
    Aplica o crop ao vídeo usando FFmpeg
    """
    try:
        import subprocess
        
        crop_x = crop_bounds['crop_x']
        crop_y = crop_bounds['crop_y']
        crop_w = crop_bounds['crop_w']
        crop_h = crop_bounds['crop_h']
        
        # Comando FFmpeg para crop
        cmd = [
            'ffmpeg', '-i', input_path,
            '-vf', f'crop={crop_w}:{crop_h}:{crop_x}:{crop_y}',
            '-c:a', 'copy',
            '-y',
            output_path
        ]
        
        print(f"Executando FFmpeg: crop={crop_w}:{crop_h}:{crop_x}:{crop_y}")
        result = subprocess.run(cmd, capture_output=True, text=True)
        
        if result.returncode == 0:
            print(f"✅ Vídeo cropado com sucesso")
            return True
        else:
            print(f"❌ Erro no FFmpeg: {result.stderr}")
            return False
        
    except Exception as e:
        print(f"Erro no cropping: {e}", file=sys.stderr)
        return False

def main():
    if len(sys.argv) < 3:
        print("Uso: python crop_16_9_with_faces.py <input_video> <output_video>", file=sys.stderr)
        sys.exit(1)
    
    input_path = sys.argv[1]
    output_path = sys.argv[2]
    
    # Detectar rostos e obter crop bounds
    print("🔍 Detectando rostos no vídeo...")
    crop_bounds = detect_faces_and_get_crop_bounds(input_path)
    
    if not crop_bounds:
        print("❌ Erro ao detectar rostos", file=sys.stderr)
        sys.exit(1)
    
    # Aplicar crop
    print(f"🎬 Aplicando crop 9:16 com foco nos rostos...")
    success = crop_video(input_path, output_path, crop_bounds)
    
    if success:
        result = {
            'success': True,
            'crop_bounds': {
                'x': crop_bounds['crop_x'],
                'y': crop_bounds['crop_y'],
                'width': crop_bounds['crop_w'],
                'height': crop_bounds['crop_h']
            },
            'face_center': {
                'x': crop_bounds['face_center_x'],
                'y': crop_bounds['face_center_y']
            }
        }
        print(json.dumps(result))
    else:
        print(json.dumps({'success': False, 'error': 'Erro no cropping'}))

if __name__ == "__main__":
    main()
