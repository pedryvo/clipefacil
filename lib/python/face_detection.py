#!/usr/bin/env python3
"""
Script para detecção de faces em vídeos e frames usando OpenCV
"""

import cv2
import sys
import json
import os
import argparse
from pathlib import Path

def detect_faces_in_frame(frame_path):
    """
    Detecta faces em um frame específico
    """
    print(f"👤 Analisando frame: {frame_path}")
    
    # Carregar classificador de faces
    cascade_path = os.path.join(os.path.dirname(__file__), "haarcascade_frontalface_default.xml")
    if not os.path.exists(cascade_path):
        result = {
            "success": False,
            "error": f"Classificador não encontrado: {cascade_path}"
        }
        print(json.dumps(result))
        return result
    
    face_cascade = cv2.CascadeClassifier(cascade_path)
    
    # Ler frame
    frame = cv2.imread(frame_path)
    if frame is None:
        result = {
            "success": False,
            "error": f"Erro ao ler frame: {frame_path}"
        }
        print(json.dumps(result))
        return result
    
    # Detectar faces
    gray = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
    faces = face_cascade.detectMultiScale(
        gray,
        scaleFactor=1.1,
        minNeighbors=5,
        minSize=(30, 30)
    )
    
    # Se houver faces, retornar a maior (principal)
    if len(faces) > 0:
        # Ordenar por tamanho (maior primeiro)
        faces = sorted(faces, key=lambda f: f[2] * f[3], reverse=True)
        x, y, w, h = faces[0]
        
        result = {
            "success": True,
            "x": int(x),
            "y": int(y),
            "w": int(w),
            "h": int(h),
            "width": int(w),
            "height": int(h),
            "faces_detected": len(faces),
            "primary_face": True
        }
    else:
        # Nenhuma face detectada, usar dimensões padrão
        result = {
            "success": True,
            "x": 0,
            "y": 0,
            "w": 100,
            "h": 100,
            "width": 100,
            "height": 100,
            "faces_detected": 0,
            "primary_face": False
        }
    
    print(json.dumps(result))
    return result

def detect_faces_in_video(video_path, output_dir="tmp/frames", interval_seconds=2):
    """
    Detecta faces em um vídeo e extrai frames com análise facial
    """
    print(f"🎬 Analisando vídeo: {video_path}")
    
    # Criar diretório de saída
    os.makedirs(output_dir, exist_ok=True)
    
    # Carregar classificador de faces
    cascade_path = os.path.join(os.path.dirname(__file__), "haarcascade_frontalface_default.xml")
    if not os.path.exists(cascade_path):
        print(f"❌ Arquivo de classificador não encontrado: {cascade_path}")
        return []
    
    face_cascade = cv2.CascadeClassifier(cascade_path)
    
    # Abrir vídeo
    cap = cv2.VideoCapture(video_path)
    if not cap.isOpened():
        print(f"❌ Erro ao abrir vídeo: {video_path}")
        return []
    
    fps = cap.get(cv2.CAP_PROP_FPS)
    total_frames = int(cap.get(cv2.CAP_PROP_FRAME_COUNT))
    duration = total_frames / fps if fps > 0 else 0
    
    print(f"📊 Vídeo: {duration:.1f}s, {fps:.1f} FPS, {total_frames} frames")
    
    frame_interval = int(fps * interval_seconds)
    frame_count = 0
    analysis_results = []
    
    while True:
        ret, frame = cap.read()
        if not ret:
            break
        
        # Processar apenas frames em intervalos específicos
        if frame_count % max(frame_interval, 1) == 0:
            timestamp = frame_count / fps if fps > 0 else 0
            
            # Detectar faces
            gray = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
            faces = face_cascade.detectMultiScale(
                gray,
                scaleFactor=1.1,
                minNeighbors=5,
                minSize=(30, 30)
            )
            
            # Analisar faces
            face_data = []
            for (x, y, w, h) in faces:
                face_data.append({
                    "x": int(x),
                    "y": int(y),
                    "width": int(w),
                    "height": int(h),
                    "confidence": 0.9  # OpenCV não retorna confidence específico
                })
            
            # Se houver faces, salvar frame
            if len(faces) > 0:
                frame_filename = f"frame_{frame_count:06d}.jpg"
                frame_path = os.path.join(output_dir, frame_filename)
                cv2.imwrite(frame_path, frame)
                
                analysis_results.append({
                    "timestamp": timestamp,
                    "time_formatted": format_time(timestamp),
                    "frame_number": frame_count,
                    "faces_detected": len(faces),
                    "faces": face_data,
                    "frame_path": frame_path
                })
                
                print(f"👤 Frame {frame_count}: {len(faces)} faces em {format_time(timestamp)}")
        
        frame_count += 1
    
    cap.release()
    
    print(f"✅ Análise concluída: {len(analysis_results)} frames com faces")
    return analysis_results

def analyze_speaker_changes(analysis_results):
    """
    Analisa mudanças de speaker baseado na detecção de faces
    """
    if len(analysis_results) < 2:
        return []
    
    speaker_changes = []
    previous_faces = 0
    
    for i, result in enumerate(analysis_results):
        current_faces = result["faces_detected"]
        
        # Detectar mudança significativa no número de faces
        if abs(current_faces - previous_faces) > 0:
            speaker_changes.append({
                "timestamp": result["timestamp"],
                "time_formatted": result["time_formatted"],
                "faces_before": previous_faces,
                "faces_after": current_faces,
                "change_type": "speaker_change",
                "confidence": min(current_faces, previous_faces) / max(current_faces, previous_faces, 1) if max(current_faces, previous_faces) > 0 else 1.0
            })
            print(f"🔄 Mudança de speaker em {result['time_formatted']}: {previous_faces} → {current_faces} faces")
        
        previous_faces = current_faces
    
    return speaker_changes

def format_time(seconds):
    """Formata tempo em HH:MM:SS"""
    hours = int(seconds // 3600)
    minutes = int((seconds % 3600) // 60)
    secs = int(seconds % 60)
    return f"{hours:02d}:{minutes:02d}:{secs:02d}"

def main():
    parser = argparse.ArgumentParser(description="Detecta faces em vídeo ou frame")
    parser.add_argument("input_path", nargs="?", help="Caminho para o vídeo ou frame")
    parser.add_argument("--output-dir", default="tmp/frames", help="Diretório de saída")
    parser.add_argument("--interval", type=int, default=2, help="Intervalo entre frames (segundos)")
    parser.add_argument("--analyze-speakers", action="store_true", help="Analisar mudanças de speaker")
    
    args = parser.parse_args()
    
    # Se nenhum argumento, modo análise de frame stdin
    if not args.input_path:
        print("❌ Nenhum caminho de entrada fornecido")
        sys.exit(1)
    
    # Detectar se é vídeo ou frame
    is_video = args.input_path.lower().endswith(('.mp4', '.avi', '.mov', '.mkv', '.webm', '.flv'))
    
    if is_video:
        # Detectar faces em vídeo
        results = detect_faces_in_video(args.input_path, args.output_dir, args.interval)
        
        if args.analyze_speakers:
            # Analisar mudanças de speaker
            speaker_changes = analyze_speaker_changes(results)
            
            # Salvar resultados
            output_data = {
                "video_path": args.input_path,
                "analysis_results": results,
                "speaker_changes": speaker_changes,
                "total_frames_analyzed": len(results),
                "total_speaker_changes": len(speaker_changes)
            }
            
            output_file = os.path.join(args.output_dir, "face_analysis.json")
            with open(output_file, "w") as f:
                json.dump(output_data, f, indent=2)
            
            print(f"📄 Resultados salvos em: {output_file}")
            print(f"🎭 {len(speaker_changes)} mudanças de speaker detectadas")
    else:
        # Detectar faces em um frame específico
        detect_faces_in_frame(args.input_path)

if __name__ == "__main__":
    main()