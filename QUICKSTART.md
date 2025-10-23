# ⚡ GUIA RÁPIDO - CLIPEFACIL

## Status Atual
✅ **Sistema 95% configurado**  
⏳ **Aguardando:** Ollama local

## ⚡ 5 Minutos para Começar

### 1️⃣ Instalar Ollama (2 min)
```bash
# No Arch Linux
yay -S ollama

# OU universal
curl https://ollama.ai/install.sh | sh
```

### 2️⃣ Baixar Modelos (5 min)
```bash
# Terminal novo - deixe rodando
ollama serve

# Outro terminal
ollama pull whisper    # ~1.4GB
ollama pull llama2     # ~3.8GB
```

### 3️⃣ Iniciar Sistema

```bash
# Opção 1: Automático (Recomendado)
cd /home/pedryvo/Documents/projs/clipefacil
bin/dev

# Opção 2: Manual (3 terminais)
Terminal 1: ollama serve
Terminal 2: rails server
Terminal 3: bin/jobs
```

### 4️⃣ Enviar Vídeo

#### Via Web
1. http://localhost:3000/clips/new
2. Cole URL do YouTube
3. Click "Create"

#### Via Console
```bash
rails console
clip = Clip.create!(original_url: "https://www.youtube.com/watch?v=yIYM_Cdz438", status: "pending")
ProcessClipJob.perform_later(clip)
```

### 5️⃣ Acompanhar
```
Dashboard: http://localhost:3000/solid_queue
Logs: tail -f log/development.log | grep -E '🚀|✅|❌|👤|🎬'
```

---

## 🎯 Teste com YouTube
```
URL: https://www.youtube.com/watch?v=yIYM_Cdz438
Status: ✅ Já enfileirado (Clip ID 3)
```

---

## ❌ Problemas Comuns

### Ollama não conecta
```bash
# Verificar se está rodando
curl http://localhost:11434/api/tags

# Se não funcionar, inicie em novo terminal
ollama serve
```

### Modelos não aparecem
```bash
# Verificar modelos instalados
ollama list

# Instalar se necessário
ollama pull whisper llama2
```

### FFmpeg não encontrado
```bash
# Arch Linux
sudo pacman -S ffmpeg

# Verificar
ffmpeg -version
```

---

## 📊 Pipeline em 1 Linha
```
YouTube → Download → Áudio → Transcrição → Análise → Rostos → Crop 9:16 → Clips
```

---

## 🎬 Resultado Esperado

Depois que o processamento terminar, você terá:
- ✅ Vídeos em formato 9:16 (mobile)
- ✅ Múltiplos clips por tópico
- ✅ Legendas automáticas
- ✅ Foco automático no speaker

---

## 📁 Arquivos Importantes

```
.env                    ← Configuração
test_pipeline.rb        ← Teste
FINAL_STATUS.md         ← Status completo
DEVELOPMENT.md          ← Documentação técnica
```

---

## 🚀 Resumo Rápido

| O quê | Comando |
|------|---------|
| Instalar Ollama | `yay -S ollama` |
| Iniciar Ollama | `ollama serve` |
| Baixar modelos | `ollama pull whisper llama2` |
| Iniciar sistema | `bin/dev` |
| Dashboard | http://localhost:3000/solid_queue |
| Criar clip | `rails console` + código acima |
| Logs | `tail -f log/development.log` |

---

**Tempo total:** ~15 minutos (incluindo download dos modelos)  
**Após isso:** Sistema processando vídeos automaticamente! 🎉

