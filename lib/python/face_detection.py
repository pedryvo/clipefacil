import cv2
import sys
import json

def detect_faces(video_path):
    face_cascade = cv2.CascadeClassifier('/home/pedryvo/Documents/projs/clipefacil/lib/python/haarcascade_frontalface_default.xml')
    video_capture = cv2.VideoCapture(video_path)

    if not video_capture.isOpened():
        print(json.dumps({"error": "Could not open video file"}))
        return

    faces_data = []
    frame_count = 0

    while True:
        ret, frame = video_capture.read()
        if not ret:
            break

        gray = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
        faces = face_cascade.detectMultiScale(gray, 1.1, 4)

        for (x, y, w, h) in faces:
            faces_data.append({
                'frame': frame_count,
                'x': x,
                'y': y,
                'w': w,
                'h': h
            })

        frame_count += 1

    video_capture.release()

    if not faces_data:
        print(json.dumps({"error": "No faces detected"}))
        return

    # Calculate the average face position
    avg_x = sum(face['x'] for face in faces_data) / len(faces_data)
    avg_y = sum(face['y'] for face in faces_data) / len(faces_data)
    avg_w = sum(face['w'] for face in faces_data) / len(faces_data)
    avg_h = sum(face['h'] for face in faces_data) / len(faces_data)

    avg_face_position = {
        'x': avg_x,
        'y': avg_y,
        'w': avg_w,
        'h': avg_h
    }

    print(json.dumps(avg_face_position))

if __name__ == '__main__':
    if len(sys.argv) != 2:
        print(json.dumps({"error": "Usage: python face_detection.py <video_path>"}))
    else:
        detect_faces(sys.argv[1])
