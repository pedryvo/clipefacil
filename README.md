# 🎬 ClipeÉfácil

Sistema inteligente para dividir vídeos do YouTube em sub-clips por assunto, com análise de conteúdo, detecção de rostos e formatação automática para vertical video (9:16).

## ✨ Recursos Principais

### 📥 Download Inteligente
- Download automático de vídeos do YouTube via `yt-dlp`
- Suporte a URLs de vídeos públicos
- Armazenamento organizado em `tmp/downloads/`

### 🎤 Transcrição Precisa
- Transcrição de áudio com **Whisper** (timestamps em cada palavra)
- Suporte multilíngue (português, inglês, etc)
- Segmentação automática por palavra com timestamps precisos

### 🧠 Análise Inteligente com IA
- Análise de conteúdo com **Ollama** (LLM local)
- Detecção automática de mudanças de assuntos
- Geração de JSON com tempos de início e fim de cada tópico
- Divisão inteligente em 3-4 tópicos principais

### 👤 Detecção de Rostos (Face Detection)
- Detecção automática de rostos com **OpenCV**
- Análise de múltiplos frames do vídeo
- Cálculo do centro médio dos rostos para foco inteligente

### ✂️ Cropping Vertical Inteligente
- Formato **9:16** (vertical/portrait) para TikTok, Reels, Shorts
- Foco automático centralizado nos rostos detectados
- Preservação de áudio original
- Limitação automática de **3 minutos** por sub-clip

### 📝 Nomeação Automática
- Arquivos nomeados com o **assunto/tópico** da discussão
- Exemplo: `introducao-e-apresentacao-2.mp4`
- IDs únicos para rastreamento no banco de dados

### 🎯 Pipeline Unificado
```
YouTube URL
    ↓
[📥 Download com yt-dlp]
    ↓
[🎤 Transcrição com Whisper]
    ↓
[🧠 Análise com Ollama]
    ↓
[👤 Detecção de Rostos]
    ↓
[✂️ Cropping 9:16 + Nomeação]
    ↓
[✅ Sub-clips Prontos]
```

## 🚀 Quick Start

### Pré-requisitos
- Ruby 3.4+
- Python 3.13+
- FFmpeg
- SQLite3
- Ollama (para análise de conteúdo)

### Instalação

```bash
# Clonar o repositório
git clone <repo-url>
cd clipefacil

# Instalar dependências Ruby
bundle install

# Instalar dependências Python
pip install -r requirements.txt

# Configurar banco de dados
rails db:create db:migrate

# Iniciar o servidor
bin/dev
```

### Criar um Clip

```bash
# Via Rails console
clip = Clip.create!(
  title: "Título do Clipe",
  original_url: "https://www.youtube.com/watch?v=...",
  status: "pending"
)

# O ProcessClipJob irá processar automaticamente via SolidQueue
```

### Acessar no Navegador

```
http://localhost:3000/clips
```

## 📋 Estrutura do Projeto

```
clipefacil/
├── app/
│   ├── controllers/clips_controller.rb      # API REST para clips
│   ├── jobs/process_clip_job.rb             # Job de processamento
│   ├── models/clip.rb                       # Model do banco
│   ├── services/
│   │   ├── video_processing_service.rb      # Orquestrador principal
│   │   └── ollama_service.rb                # Integração com Ollama
│   └── views/clips/                         # Interface web
├── lib/python/
│   ├── crop_16_9_with_faces.py             # Cropping com faces
│   ├── face_detection.py                    # Detecção de rostos
│   ├── yt_dlp_downloader.py                # Download de vídeos
│   └── haarcascade_frontalface_default.xml  # Modelo de detecção
├── config/
│   └── initializers/python.rb               # Config do Python
└── test_video_processing_resume.rb          # Script de teste

```

## ⚙️ Configuração

### Variáveis de Ambiente (`.env`)

```bash
# Ollama
OLLAMA_BASE_URL=http://localhost:11434
OLLAMA_TRANSCRIPTION_MODEL=llama2
OLLAMA_ANALYSIS_MODEL=llama2

# Python
PYTHON_EXECUTABLE=python3

# Banco de dados
DATABASE_URL=sqlite3:storage/development.sqlite3
```

### Modelos Ollama Recomendados

```bash
ollama pull llama2        # Análise e processamento de linguagem
ollama pull mistral       # Alternativa mais rápida
ollama pull neural-chat   # Alternativa leve
```

## 🛠️ Instalação de Dependências

### 1. Ruby (3.4+)

**Arch Linux:**
```bash
sudo pacman -S ruby
ruby --version
```

**Ubuntu/Debian:**
```bash
sudo apt-get update
sudo apt-get install ruby-dev ruby bundler
ruby --version
```

**macOS (Homebrew):**
```bash
brew install ruby
ruby --version
```

### 2. Python (3.13+)

**Arch Linux:**
```bash
sudo pacman -S python python-pip
python3 --version
```

**Ubuntu/Debian:**
```bash
sudo apt-get update
sudo apt-get install python3 python3-pip python3-dev
python3 --version
```

**macOS (Homebrew):**
```bash
brew install python
python3 --version
```

**Alternativa com mise (multi-version manager):**
```bash
# Instalar mise
curl https://mise.jdx.dev | sh

# Instalar Python 3.13
mise install python@3.13
mise use python@3.13

# Verificar
python3 --version
```

### 3. FFmpeg

**Arch Linux:**
```bash
sudo pacman -S ffmpeg
ffmpeg -version
```

**Ubuntu/Debian:**
```bash
sudo apt-get update
sudo apt-get install ffmpeg
ffmpeg -version
```

**macOS (Homebrew):**
```bash
brew install ffmpeg
ffmpeg -version
```

### 4. Ollama (LLM Local)

**Arch Linux:**
```bash
sudo pacman -S ollama
ollama serve  # em um terminal separado
```

**Ubuntu/Debian/macOS:**
```bash
# Visitar https://ollama.com/download e fazer download

# Depois, puxar modelos:
ollama pull llama2
ollama pull mistral
```

**Verificar Conexão:**
```bash
curl http://localhost:11434/api/tags
```

### 5. Whisper (Transcrição de Áudio)

**Instalar via pip:**
```bash
pip install openai-whisper
whisper --version
```

**Verificar se funciona:**
```bash
whisper --model base --language pt audio.mp3 --output_format json
```

### 6. OpenCV (Detecção de Rostos)

**Instalar via pip:**
```bash
pip install opencv-python
python3 -c "import cv2; print(cv2.__version__)"
```

### 7. yt-dlp (Download de Vídeos)

**Instalar via pip:**
```bash
pip install yt-dlp
yt-dlp --version
```

**Verificar Download:**
```bash
yt-dlp "https://www.youtube.com/watch?v=..." -o "test.mp4"
```

### 8. SQLite3

**Arch Linux:**
```bash
sudo pacman -S sqlite
sqlite3 --version
```

**Ubuntu/Debian:**
```bash
sudo apt-get update
sudo apt-get install sqlite3
sqlite3 --version
```

**macOS (já incluído):**
```bash
sqlite3 --version
```

## 📦 Dependências Ruby

**Instalar tudo de uma vez:**
```bash
bundle install
```

**Principais gems incluídas:**
- `rails 8.0+` - Framework web
- `puma` - Application server
- `solid_queue` - Background jobs
- `sqlite3` - Database
- `prop_check` - Property testing
- `rubocop` - Linter

## 🚀 Setup Completo (Passo a Passo)

```bash
# 1. Clonar o repositório
git clone <repo-url>
cd clipefacil

# 2. Verificar que todas as ferramentas estão instaladas
ruby --version          # >= 3.4
python3 --version       # >= 3.13
ffmpeg -version
sqlite3 --version
ollama --version
whisper --version
pip show opencv-python
pip show yt-dlp

# 3. Instalar dependências Ruby
bundle install

# 4. Instalar dependências Python
pip install openai-whisper opencv-python yt-dlp

# 5. Configurar banco de dados
rails db:create db:migrate

# 6. Iniciar Ollama em um terminal separado
ollama serve

# 7. Puxar modelo Ollama (outro terminal)
ollama pull llama2

# 8. Iniciar o servidor
bin/dev

# 9. Acessar no navegador
# http://localhost:3000/clips
```

## 🔄 Como Funciona o Pipeline

### 1. Download
- `yt-dlp` baixa o vídeo completo do YouTube
- Armazenado em `tmp/downloads/video_{clip_id}.mp4`

### 2. Transcrição
- **Whisper** transcreve o áudio em português
- Gera JSON com ~395 palavras/segmentos
- Cada segmento tem `start_time` e `end_time` precisos

### 3. Análise com IA
- **Ollama** analisa o transcript
- Identifica mudanças de assunto
- Retorna JSON estruturado com:
  ```json
  [
    {
      "start_time": 0,
      "end_time": 180,
      "title": "Introdução e Apresentação"
    },
    {
      "start_time": 330,
      "end_time": 510,
      "title": "Discussão sobre Tecnologia"
    }
  ]
  ```

### 4. Detecção de Rostos
- Analisa múltiplos frames do vídeo
- Detecta coordenadas dos rostos com **OpenCV**
- Calcula centro médio para foco inteligente

### 5. Cropping e Nomeação
- Cria crop **9:16** (vertical) centralizado nos rostos
- Limita duração a **3 minutos**
- Nomeia com assunto: `discussao-sobre-tecnologia-3.mp4`

### 6. Armazenamento
- Sub-clips salvos em `tmp/downloads/`
- Metadados salvos no banco SQLite
- Pronto para exibição no frontend Rails

## 🎥 Exemplo de Resultado

**Entrada:**
- YouTube URL: Vídeo de 14 minutos sobre tecnologia

**Saída:**
```
✅ introducao-e-apresentacao-2.mp4 (8.58 MB)
   Duração: 3 min | Formato: 9:16 | Rosto centralizado

✅ discussao-sobre-tecnologia-3.mp4 (6.22 MB)
   Duração: 3 min | Formato: 9:16 | Rosto centralizado

✅ conclusao-e-proximos-passos-4.mp4 (5.35 MB)
   Duração: 3 min | Formato: 9:16 | Rosto centralizado

✅ cropped-1.mp4 (44.24 MB)
   Versão 9:16 do vídeo completo (não cortado)
```

## 🧪 Teste Rápido

```bash
# Via script de teste
STEP=1 bundle exec ruby test_video_processing_resume.rb

# STEP=1 : Download do YouTube
# STEP=2 : Extração de áudio
# STEP=3 : Transcrição com Whisper
# STEP=4 : Análise com Ollama
# STEP=5 : Cropping 9:16
# STEP=6 : Criação de sub-clips
```

## 📊 Status do Projeto

- ✅ Download de vídeos
- ✅ Transcrição inteligente
- ✅ Análise com IA
- ✅ Detecção de rostos
- ✅ Cropping automático 9:16
- ✅ Nomeação automática
- ✅ Interface web (Rails)
- ✅ Jobs em background (SolidQueue)

## 🛠️ Troubleshooting

### Whisper não encontrado
```bash
pip install openai-whisper
```

### FFmpeg não encontrado
```bash
# Arch Linux
sudo pacman -S ffmpeg

# Ubuntu/Debian
sudo apt-get install ffmpeg
```

### Ollama não conectando
```bash
# Verificar se está rodando
ollama serve

# Em outro terminal
ollama pull llama2
```

## 📝 Licença

MIT

## 👨‍💻 Autor

Desenvolvido como um projeto de processamento de vídeos inteligente com IA local.
