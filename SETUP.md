# 🚀 Guia de Setup - ClipeÉfácil

Este guia detalha como configurar o ClipeÉfácil em sua máquina após clonar o repositório.

## 📋 Índice

1. [Verificar Pré-requisitos](#-verificar-pré-requisitos)
2. [Instalar Dependências do Sistema](#-instalar-dependências-do-sistema)
3. [Instalar Dependências Ruby](#-instalar-dependências-ruby)
4. [Instalar Dependências Python](#-instalar-dependências-python)
5. [Baixar Modelos ML](#-baixar-modelos-ml)
6. [Configurar Banco de Dados](#-configurar-banco-de-dados)
7. [Configurar Variáveis de Ambiente](#-configurar-variáveis-de-ambiente)
8. [Iniciar Ollama](#-iniciar-ollama)
9. [Testar a Instalação](#-testar-a-instalação)

## ✅ Verificar Pré-requisitos

```bash
# Verificar versões instaladas
ruby --version          # Deve ser >= 3.4
python3 --version       # Deve ser >= 3.13
ffmpeg -version         # Deve estar disponível
sqlite3 --version       # Deve estar disponível
git --version           # Deve estar disponível
```

**Resultado esperado:**
```
ruby 3.4.0
Python 3.13.9
ffmpeg version X.X
SQLite version 3.X.X
git version 2.X.X
```

## 🔧 Instalar Dependências do Sistema

### Arch Linux
```bash
sudo pacman -S ruby python ffmpeg sqlite git base-devel
sudo pacman -S ollama  # Opcional, se não estiver no AUR
```

### Ubuntu/Debian
```bash
sudo apt-get update
sudo apt-get install -y \
  ruby-dev \
  ruby-bundler \
  python3 \
  python3-pip \
  python3-dev \
  ffmpeg \
  sqlite3 \
  build-essential \
  git
```

### macOS (Homebrew)
```bash
brew install ruby python ffmpeg sqlite git
```

## 💎 Instalar Dependências Ruby

```bash
# Clonar repositório
git clone <repo-url>
cd clipefacil

# Instalar gems
bundle install

# Verificar
bundle exec rails --version
```

## 🐍 Instalar Dependências Python

```bash
# Criar ambiente virtual (recomendado)
python3 -m venv venv
source venv/bin/activate  # No Windows: venv\Scripts\activate

# Instalar dependências
pip install --upgrade pip
pip install openai-whisper opencv-python yt-dlp

# Verificar
whisper --version
python3 -c "import cv2; print(cv2.__version__)"
yt-dlp --version
```

## 📥 Baixar Modelos ML

### Whisper (Transcrição)
```bash
# Download automático na primeira execução
whisper --model base --language pt samples/sample.mp3

# Ou manual
whisper --model base --language pt --help

# Modelos disponíveis: tiny, base, small, medium, large
# Recomendado: 'base' para bom balance entre qualidade e velocidade
```

**Tamanhos:**
- `tiny`: 39 MB
- `base`: 140 MB (recomendado)
- `small`: 466 MB
- `medium`: 1.5 GB
- `large`: 2.9 GB

### OpenCV
```bash
# Já instalado via pip, verifica:
python3 -c "import cv2; print('OpenCV OK')"
```

## 🎯 Configurar Banco de Dados

```bash
# Criar banco de dados
rails db:create

# Executar migrations
rails db:migrate

# Verificar se criou corretamente
ls -lah storage/development.sqlite3
```

## 🔑 Configurar Variáveis de Ambiente

```bash
# Criar arquivo .env na raiz do projeto
cat > .env << 'EOF'
# Database
DATABASE_URL=sqlite3:storage/development.sqlite3

# Python
PYTHON_EXECUTABLE=python3

# Ollama
OLLAMA_BASE_URL=http://localhost:11434
OLLAMA_TRANSCRIPTION_MODEL=llama2
OLLAMA_ANALYSIS_MODEL=llama2

# Rails
RAILS_ENV=development
RAILS_LOG_TO_STDOUT=true
EOF

# Verificar
cat .env
```

**⚠️ IMPORTANTE:** `.env` está no `.gitignore` e não deve ser commitado!

## 🧠 Iniciar Ollama

### Terminal 1: Iniciar Servidor Ollama
```bash
ollama serve
# Saída esperada: "Ollama is running"
```

### Terminal 2: Puxar Modelos
```bash
# Puxar modelo padrão
ollama pull llama2

# Opcional: outros modelos
ollama pull mistral
ollama pull neural-chat

# Verificar modelos instalados
ollama list

# Testar conexão
curl http://localhost:11434/api/tags | python3 -m json.tool
```

**Tamanhos:**
- `llama2`: 3.8 GB
- `mistral`: 4.1 GB
- `neural-chat`: 4.1 GB

## 🧪 Testar a Instalação

### Teste 1: Verificar Conexões
```bash
# Terminal 1: Verificar Ollama
curl http://localhost:11434/api/tags

# Terminal 2: Testar Whisper
whisper --model base samples/sample.mp3

# Terminal 3: Testar OpenCV
python3 -c "import cv2; import yt_dlp; print('✅ Tudo OK')"
```

### Teste 2: Iniciar Rails
```bash
# Terminal 3: Iniciar servidor Rails
bin/dev

# Resultado esperado:
# 20:00:00 web.1  | Rails 8.0.0 running on localhost:3000
# 20:00:00 jobs.1 | SolidQueue started
```

### Teste 3: Acessar Interface Web
```bash
# Abrir navegador
open http://localhost:3000/clips
# ou
firefox http://localhost:3000/clips
```

Você deve ver:
- ✅ Listagem de clipes vazia
- ✅ Botão "New Clip"
- ✅ Formulário para adicionar YouTube URL

### Teste 4: Processar um Vídeo
```bash
# Via Rails console
rails console

# Criar um clip
clip = Clip.create!(
  original_url: "https://www.youtube.com/watch?v=...",
  status: "pending"
)

# Verificar processamento nos logs
# Acompanhar em: http://localhost:3000/clips/#{clip.id}
```

## 📊 Estrutura de Pastas Após Setup

```
clipefacil/
├── .git/                    # Git repository
├── app/                     # 📝 Código (no Git)
├── lib/
│   └── python/              # 📝 Scripts (no Git)
├── config/                  # 📝 Config (no Git)
├── db/
│   └── migrate/             # 📝 Migrations (no Git)
├── tmp/
│   ├── downloads/           # 📥 Vídeos processados (NÃO no Git)
│   └── frames/              # 📥 Frames extraídos (NÃO no Git)
├── storage/
│   └── development.sqlite3  # 📥 Banco de dados (NÃO no Git)
├── vendor/
│   ├── models/              # 📥 Modelos ML (NÃO no Git)
│   └── bin/                 # 📥 Binários (NÃO no Git)
├── venv/                    # 📥 Ambiente Python (NÃO no Git)
├── .env                     # ⚠️ Config local (NÃO no Git)
├── Gemfile                  # 📝 Ruby deps (no Git)
├── README.md                # 📝 Docs (no Git)
└── Dockerfile               # 📝 Container (no Git)
```

## 🆘 Troubleshooting

### Erro: "Database does not exist"
```bash
rails db:create db:migrate
```

### Erro: "Ollama connection refused"
```bash
# Verificar se Ollama está rodando
curl http://localhost:11434/api/tags

# Se não, iniciar:
ollama serve
```

### Erro: "whisper: command not found"
```bash
pip install openai-whisper
# Ou ativar venv
source venv/bin/activate
```

### Erro: "Python: No module named cv2"
```bash
pip install opencv-python
```

### Erro: "yt-dlp: command not found"
```bash
pip install yt-dlp
```

### Erro: Gems não instaladas
```bash
bundle install
bundle exec rails server
```

## 📝 Próximos Passos

1. ✅ Todas as dependências instaladas
2. ✅ Banco de dados criado
3. ✅ Ollama rodando
4. ✅ Interface web acessível
5. ➡️ **Criar seu primeiro clip** em http://localhost:3000/clips

## 🔗 Links Úteis

- [README.md](README.md) - Visão geral do projeto
- [Ollama Documentation](https://ollama.com)
- [Whisper Documentation](https://github.com/openai/whisper)
- [Rails Guides](https://guides.rubyonrails.org)
- [Python Documentation](https://docs.python.org/3/)
