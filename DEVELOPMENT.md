# Desenvolvimento - Clipefacil

## 🎯 Visão Geral do Sistema

Clipefacil é um sistema de processamento inteligente de vídeos do YouTube que automaticamente:

1. ✅ **Download de vídeo completo** - Baixa o vídeo do YouTube em qualidade otimizada
2. 🎤 **Transcrição com timestamps** - Transcreve o áudio usando Ollama com timestamps precisos
3. 📊 **Divisão por assunto** - Analisa o conteúdo e identifica mudanças de tópicos
4. 👤 **Detecção de rostos** - Mapeia faces e mudanças de speaker usando OpenCV
5. 🎬 **Recorte 9:16** - Cria clips no formato vertical (9:16) focando no rosto do speaker

## 📋 Pré-requisitos

### Dependências do Sistema
```bash
# FFmpeg (conversão de vídeos)
sudo apt-get install ffmpeg ffprobe

# Python3 com OpenCV
pip install opencv-python yt-dlp

# Ollama (para IA local)
# Baixar em https://ollama.ai
# Modelos necessários:
# - ollama pull whisper   (para transcrição)
# - ollama pull llama2    (para análise de conteúdo)
# - ollama pull neural-chat (alternativa para transcrição)
```

### Ruby Gems (já instaladas)
- `yt_dlp` - Download de vídeos
- `whispercpp` - Transcrição (alternativa)
- `rllama` - IA local (alternativa)
- `solid_queue` - Fila de jobs
- `solid_queue_monitor` - Monitor de fila

## 🚀 Como Executar

### Opção 1: Com Foreman (Recomendado)
```bash
bin/dev
```

### Opção 2: Terminais separados
```bash
# Terminal 1 - Rails Server
rails server

# Terminal 2 - SolidQueue Worker
bin/jobs

# Terminal 3 (opcional) - Ollama
ollama serve
```

### Opção 3: Com Foreman diretamente
```bash
bundle exec foreman start
```

## 🔗 URLs Importantes

- **Aplicação**: http://localhost:3000
- **SolidQueue Monitor**: http://localhost:3000/solid_queue
- **Health Check**: http://localhost:3000/up
- **Ollama API**: http://localhost:11434 (deve estar rodando)

## 🔧 Pipeline de Processamento Detalhado

### 1️⃣ Download do Vídeo
```
YouTube URL
    ↓
[yt_dlp_downloader.py]
    ↓
tmp/downloads/video-title.mp4
```
**Arquivo**: `lib/python/yt_dlp_downloader.py`

### 2️⃣ Extração de Áudio
```
Video MP4
    ↓
[FFmpeg: -vn -ar 16000 -ac 1]
    ↓
tmp/downloads/audio-{clip_id}.wav
```

### 3️⃣ Transcrição com Timestamps
```
Audio WAV
    ↓
[Ollama - Whisper Model]
    ↓
[00:00:30] Primeiro segmento de áudio
[00:01:15] Segundo segmento
[00:02:45] Terceiro segmento
    ↓
tmp/downloads/transcript-{clip_id}.txt
```
**Modelo**: Ollama Whisper (configurável em ENV)

### 4️⃣ Análise de Conteúdo (Divisão por Assunto)
```
Transcrição com timestamps
    ↓
[Ollama - LLM Analysis]
    ↓
Mudanças de Tópico:
- [00:00:30] Introdução
- [00:02:15] Tópico 1
- [00:05:00] Tópico 2
- [00:10:30] Conclusão
    ↓
Array de mudanças de assunto
```
**Modelo**: Ollama LLama2 (configurável em ENV)

### 5️⃣ Detecção de Rostos (Speaker Changes)
```
Vídeo MP4
    ↓
[OpenCV - Haar Cascade]
    ↓
Extrair frames: a cada 2 segundos
Detectar faces em cada frame
    ↓
Análise: mudanças no número de faces
    ↓
tmp/frames/{video_name}/
├── frame_000001.jpg (com face)
├── face_analysis.json
```
**Arquivo**: `lib/python/face_detection.py`

### 6️⃣ Criação de Sub-clips com Cropping 9:16

Para cada segmento identificado:

```
1. Trim do vídeo original
   tmp/downloads/trimmed-{clip_id}.mp4

2. Análise de face no frame central
   Detectar posição do rosto

3. Cálculo de crop 9:16
   Proporção: 9 (largura) x 16 (altura)
   Foco: centralizado no rosto do speaker
   
4. Aplicação de crop
   tmp/downloads/cropped-{clip_id}.mp4

5. Atualização do banco
   Sub-clip.status = "completed"
   Sub-clip.downloaded_video_path = path do vídeo final
```

## 🧠 Configuração do Ollama

### Modelos Recomendados

```bash
# Transcrição de áudio
ollama pull whisper    # ~1.4GB - Modelo whisper completo
# OU se tiver pouco espaço:
ollama pull neural-chat  # Menor, multi-propósito

# Análise de conteúdo
ollama pull llama2     # ~3.8GB - Análise robusta
# OU
ollama pull neural-chat  # Menor, mais rápido
```

### Configuração de Ambiente

```bash
# .env (adicionar ao projeto)
OLLAMA_BASE_URL=http://localhost:11434
OLLAMA_TRANSCRIPTION_MODEL=whisper
OLLAMA_ANALYSIS_MODEL=llama2
```

## 📊 Estrutura de Dados

### Modelo Clip
```ruby
Clip
├── original_url          # URL do YouTube
├── title                 # Título do vídeo
├── downloaded_video_path # Caminho do arquivo processado
├── start_time           # Tempo início (para sub-clips)
├── end_time             # Tempo fim (para sub-clips)
├── status               # pending → downloaded → transcribed → completed/failed
├── parent_clip_id       # Referência ao clip pai
└── sub_clips            # Array de clips filhos
```

### Status do Clip
- `pending` - Aguardando processamento
- `downloading` - Baixando vídeo
- `downloaded` - Vídeo baixado, pronto para análise
- `transcribed` - Áudio transcrito
- `completed` - Processamento finalizado
- `failed` - Erro durante processamento

## 📝 Logs e Debugging

### Ver logs em tempo real
```bash
tail -f log/development.log | grep "🚀\|✅\|❌"
```

### Processos rodando
```bash
ps aux | grep -E "(rails|solid-queue|ollama|python|ffmpeg)"
```

### Parar tudo
```bash
pkill -f "rails server"
pkill -f "solid-queue"
pkill -f "foreman"
pkill -f "ollama"
```

## 🐛 Troubleshooting

### Erro: "Ollama API error"
```
❌ Solução: Certificar que ollama serve está rodando
ollama serve
```

### Erro: "FFmpeg command not found"
```
❌ Solução: Instalar ffmpeg
sudo apt-get install ffmpeg ffprobe
```

### Erro: "Python not found"
```
❌ Solução: Configurar PYTHON_EXECUTABLE
export PYTHON_EXECUTABLE=/usr/bin/python3
```

### Erro: "Face detection failed"
```
❌ Solução: OpenCV e Haar Cascade podem ter problemas
- Verificar: lib/python/haarcascade_frontalface_default.xml existe
- Reinstalar OpenCV: pip install --upgrade opencv-python
```

### Job está lento / preso
```
❌ Solução: Verificar fila do SolidQueue
- http://localhost:3000/solid_queue
- Processos podem estar presos
- Reiniciar: pkill -f solid-queue; bin/jobs
```

## 📈 Performance

### Otimizações Implementadas
- ✅ Extração de vídeo apenas (sem re-encoding)
- ✅ Frames extraídos a cada 2 segundos (não todos)
- ✅ Crop direto (sem conversão desnecessária)
- ✅ Jobs assincronos com retry automático

### Tempos Esperados
- Download: 10-60 segundos (depende do tamanho)
- Transcrição: 30-120 segundos
- Análise de conteúdo: 10-30 segundos
- Detecção de faces: 20-60 segundos
- Cropping: 10-20 segundos por clip

**Total**: ~1-4 minutos para um vídeo de 10 minutos

## 📚 Serviços Principais

### SmartClipProcessor
Orquestrador principal do pipeline

**Métodos**:
- `process` - Executa pipeline completo
- `download_video` - Baixa de YouTube
- `extract_audio` - Extrai áudio
- `transcribe_with_timestamps` - Transcreve
- `analyze_content` - Detecta mudanças de assunto
- `analyze_speaker_changes` - Detecta mudanças de speaker
- `create_smart_sub_clips` - Cria segmentos com cropping

### OllamaService
Interface com o Ollama

**Métodos**:
- `transcribe_with_timestamps` - Transcrição
- `analyze_and_segment` - Análise de segmentos
- `detect_topic_changes` - Detecção de tópicos

### FaceRecognitionService
Análise facial com Python/OpenCV

**Métodos**:
- `analyze_speaker_changes` - Rastreia faces
- `extract_frames` - Extrai frames do vídeo
- `get_primary_face` - Identifica rosto principal

## 🎬 Exemplo de Uso

```ruby
# 1. Criar um novo clip
clip = Clip.create!(
  original_url: "https://www.youtube.com/watch?v=...",
  status: "pending"
)

# 2. Enfileirar para processamento
ProcessClipJob.perform_later(clip)

# 3. Monitorar via dashboard
# http://localhost:3000/solid_queue

# 4. Verificar resultado
clip.reload
clip.status # => "completed"
clip.sub_clips # => Array de clips criados
```

## 🚀 Deploy

```bash
# Build Docker image
docker build -t clipefacil .

# Run container
docker run -p 3000:3000 \
  -e OLLAMA_BASE_URL=http://ollama-host:11434 \
  -v /path/to/videos:/app/tmp/downloads \
  clipefacil
```
