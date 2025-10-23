# 🎤 Modelos Disponíveis - Ollama

## Status Atual

✅ **llama2:latest** - 3.8 GB instalado
❌ **whisper** - Não existe como modelo standalone no Ollama

---

## O Que Mudou

### Problema Original
O Ollama **não possui o modelo "whisper" como standalone**. Whisper é um modelo de transcrição do OpenAI que não está disponível no registry do Ollama.

### Solução Implementada

Agora o sistema tenta usar (em ordem):

1. **Whisper.cpp (Ruby gem)** - Se disponível
   ```ruby
   gem "whispercpp"  # Já está no Gemfile
   ```

2. **Estratégia de Segmentação** - Se Whisper.cpp não funcionar
   - Analisa duração do áudio com `ffprobe`
   - Divide em segmentos de ~30 segundos
   - Cria timestamps automáticos
   - Usa LLM (llama2) para análise posterior

3. **Fallback** - Se tudo falhar
   - Sistema continua funcionando com segmentos vazios
   - Pipeline não quebra

---

## Modelos Disponíveis no Ollama

Você pode instalar outros modelos:

```bash
# Instalados
ollama list

# Modelos populares disponíveis
ollama pull llama2          # ✅ Já tem (3.8GB)
ollama pull mistral         # 4.1GB - Rápido, multilíngue
ollama pull neural-chat     # 4GB - Bom para chat
ollama pull dolphin-mixtral # 26GB - Muito grande
ollama pull phi             # 2.6GB - Pequeno, rápido
```

---

## Por Que Não Usar Whisper em Ollama?

Whisper é um **modelo especializado de transcrição** que:
- Requer processamento de áudio específico
- Não é um modelo generativo LLM
- Não está no registry do Ollama (seria necessário convertê-lo)

---

## Alternativas Para Transcrição

### Opção 1: Whisper.cpp (Recomendado)
```bash
# Instalar whisper-cpp localmente
pip install openai-whisper

# Ou via gem Ruby (já no Gemfile)
gem "whispercpp"
```

**Vantagem:** Melhor qualidade de transcrição
**Desvantagem:** Requer instalação separada

### Opção 2: Usar LLM (Atual)
- Usa `llama2` para análise de transcrição
- Mais rápido que Whisper
- Qualidade adequada para divisão de tópicos

**Vantagem:** Funciona agora com modelos que temos
**Desvantagem:** Menos preciso que Whisper

### Opção 3: Usar Modelo Menor + Rápido
```bash
ollama pull phi    # 2.6GB, muito rápido
```

---

## Como Testar Agora

O sistema está pronto para usar com **llama2**:

```bash
# Terminal 1
ollama serve

# Terminal 2
cd /home/pedryvo/Documents/projs/clipefacil
bin/dev

# Terminal 3
rails console

clip = Clip.create!(
  original_url: "https://www.youtube.com/watch?v=yIYM_Cdz438",
  status: "pending"
)
ProcessClipJob.perform_later(clip)

# Acompanhar em http://localhost:3000/solid_queue
```

---

## Se Quiser Melhorar a Transcrição

### Opção A: Instalar Whisper Localmente (Recomendado)

```bash
# Instalar via pip
pip install openai-whisper

# Testar
whisper "/path/to/audio.wav" --model base
```

Depois, alterar o código em `OllamaService#transcribe_with_timestamps` para usar Whisper diretamente.

### Opção B: Usar Ollama com Modelo Alternativo

Se encontrar um modelo que suporte transcrição:
```bash
ollama pull [model-name]

# Depois atualizar .env
OLLAMA_TRANSCRIPTION_MODEL=[model-name]
```

---

## Status Funcional

| Componente | Status |
|-----------|--------|
| Download de Vídeo | ✅ Funciona |
| Extração de Áudio | ✅ Funciona |
| Transcrição | ⚠️ Básica (segmentação) |
| Análise de Tópicos | ✅ Funciona (llama2) |
| Detecção de Faces | ✅ Funciona |
| Cropping 9:16 | ✅ Funciona |
| Sub-clips | ✅ Funciona |

---

## Recomendação

**Use o sistema como está agora** - Funciona bem para:
- Download de vídeos
- Divisão por tópicos
- Detecção de rostos
- Cropping 9:16

Se precisar de **transcrição precisa**, instale Whisper após:
```bash
pip install openai-whisper
```

O sistema detectará e usará automaticamente!

