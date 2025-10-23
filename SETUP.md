# 🚀 Setup Clipefacil

## Pré-requisitos

Antes de começar, certifique-se de ter instalado:

- **Ruby** 3.0+
- **Node.js** 16+
- **FFmpeg** e **FFprobe**
- **Python 3.8+** com pip
- **Ollama**

## 1️⃣ Instalação de Dependências do Sistema

### Ubuntu/Debian
```bash
# Atualizar pacotes
sudo apt update && sudo apt upgrade -y

# FFmpeg
sudo apt install ffmpeg ffprobe -y

# Python e dependências
sudo apt install python3 python3-pip python3-dev -y

# OpenCV
pip install opencv-python yt-dlp

# Ollama (download manual)
# Acesse: https://ollama.ai
# Ou via script:
curl https://ollama.ai/install.sh | sh
```

### macOS
```bash
# Homebrew
brew install ffmpeg python3

# Ollama
brew install ollama
```

## 2️⃣ Configurar Ollama

```bash
# Iniciar Ollama (em outro terminal)
ollama serve

# Em outro terminal, baixar modelos
ollama pull whisper    # Para transcrição (~1.4GB)
ollama pull llama2     # Para análise (~3.8GB)

# Verificar modelos instalados
ollama list
```

**Modelos alternativos** (menores):
```bash
ollama pull neural-chat    # Multi-propósito, ~4GB
ollama pull mistral        # Rápido, ~4.1GB
```

## 3️⃣ Configurar Projeto Rails

```bash
# Entrar no diretório
cd /home/pedryvo/Documents/projs/clipefacil

# Instalar gems
bundle install

# Criar banco de dados
rails db:create
rails db:migrate

# Compilar assets
rails assets:precompile

# Verificar instalação
rails -v
ruby -v
python3 --version
```

## 4️⃣ Configurar Variáveis de Ambiente

Crie um arquivo `.env` na raiz do projeto:

```bash
cat > .env << EOF
# Ollama
OLLAMA_BASE_URL=http://localhost:11434
OLLAMA_TRANSCRIPTION_MODEL=whisper
OLLAMA_ANALYSIS_MODEL=llama2

# Python
PYTHON_EXECUTABLE=/usr/bin/python3

# Rails
RAILS_ENV=development
RAILS_LOG_TO_STDOUT=true
EOF
```

## 5️⃣ Verificar Instalação

```bash
# Python executável
which python3

# FFmpeg
which ffmpeg
ffmpeg -version

# Ollama API
curl http://localhost:11434/api/tags

# Gems Rails
bundle check

# Banco de dados
rails db:version
```

## 🚀 Iniciar o Sistema

### Opção 1: Foreman (Recomendado)
```bash
# Terminal único
bin/dev

# Abre automaticamente:
# - Rails Server na porta 3000
# - SolidQueue Worker
```

### Opção 2: Terminais Separados
```bash
# Terminal 1: Ollama
ollama serve

# Terminal 2: Rails
rails server

# Terminal 3: SolidQueue Worker
bin/jobs
```

## ✅ Testes de Funcionamento

### 1. Testar Rails
```bash
curl http://localhost:3000/up
# Esperado: {"status":"ok"}
```

### 2. Testar Ollama
```bash
curl -X POST http://localhost:11434/api/generate \
  -H "Content-Type: application/json" \
  -d '{"model": "llama2", "prompt": "test", "stream": false}'
# Esperado: JSON com resposta
```

### 3. Testar SolidQueue Monitor
```bash
curl http://localhost:3000/solid_queue
# Esperado: Dashboard de jobs
```

### 4. Testar Detecção de Faces
```bash
python3 lib/python/face_detection.py lib/python/haarcascade_frontalface_default.xml
```

## 📝 Criar Primeiro Clip

### Via Rails Console
```ruby
rails console

# Criar clip
clip = Clip.create!(
  original_url: "https://www.youtube.com/watch?v=...",
  status: "pending"
)

# Enfileirar processamento
ProcessClipJob.perform_later(clip)

# Monitorar
clip.reload
puts clip.status
```

### Via Web Interface
1. Acesse http://localhost:3000/clips/new
2. Cole URL do YouTube
3. Clique "Create"
4. Acompanhe em http://localhost:3000/solid_queue

## 🐛 Troubleshooting de Setup

### "Ollama connection refused"
```bash
# Verificar se Ollama está rodando
ollama serve

# Se ainda não funcionar, ajustar URL
# Editar: OLLAMA_BASE_URL em .env
```

### "Python module not found"
```bash
pip install opencv-python yt-dlp
```

### "FFmpeg not found"
```bash
# Ubuntu
sudo apt install ffmpeg ffprobe

# macOS
brew install ffmpeg
```

### "Database error"
```bash
# Recriar banco
rails db:drop db:create db:migrate
```

### "Gems conflict"
```bash
# Remover lock e reinstalar
rm Gemfile.lock
bundle install
```

## 📊 Monitoramento

### Dashboard SolidQueue
- **URL**: http://localhost:3000/solid_queue
- **Mostra**: Jobs pendentes, em processamento, falhos

### Logs em Tempo Real
```bash
tail -f log/development.log | grep -E "🚀|✅|❌|👤|🎬"
```

### Processos Ativos
```bash
ps aux | grep -E "(rails|solid|ollama|python|ffmpeg)"
```

## 🎯 Próximos Passos

1. **Testar com vídeo pequeno** (< 5 minutos)
2. **Acompanhar logs** durante processamento
3. **Verificar SolidQueue Monitor** para ver progresso
4. **Inspecionar** clips criados em `tmp/downloads/`

## 📚 Documentação Adicional

- [DEVELOPMENT.md](DEVELOPMENT.md) - Pipeline detalhado
- [README.md](README.md) - Overview geral
- Ollama: https://ollama.ai
- FFmpeg: https://ffmpeg.org/
- Rails: https://guides.rubyonrails.org/

## 🆘 Suporte

Se encontrar problemas:

1. Verificar logs: `log/development.log`
2. Consultar [DEVELOPMENT.md#troubleshooting](DEVELOPMENT.md#troubleshooting)
3. Verificar se todos serviços estão rodando (Rails, Ollama, SolidQueue)
4. Limpar cache: `rails tmp:clear`
