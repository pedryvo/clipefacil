# 🚀 CLIPEFACIL - SCRIPT DE IMPLANTAÇÃO

## ⚡ Quick Start (TL;DR)

```bash
./deploy.sh
```

Pronto! Tudo será instalado e configurado automaticamente.

---

## 📋 O que o Script Faz

Automatiza a instalação e configuração completa do Clipefacil:

1. ✅ Verifica pré-requisitos (Arch Linux)
2. ✅ Instala FFmpeg + FFprobe
3. ✅ Instala Python 3 + pip
4. ✅ Verifica Ruby
5. ✅ Instala Ollama
6. ✅ Instala dependências Python (OpenCV, yt-dlp, **Whisper**)
   7. ✅ Instala gems Ruby
8. ✅ Configura banco de dados
9. ✅ Cria `.env`
10. ✅ Inicia Ollama e baixa modelos
11. ✅ Executa testes
12. ✅ Cria `start.sh` para inicialização futura

---

## 🎯 Uso

### Primeira Vez (Implantação Completa)

```bash
cd /home/pedryvo/Documents/projs/clipefacil
./deploy.sh
```

**Tempo estimado:** 20-30 minutos (downloads podem ser grandes)

O script pedirá interação em alguns pontos:
- Confirmar instalação de pacotes (alguns solicitam `sudo`)
- Escolher modelos adicionais (phi/mistral) - opcional

### Próximas Vezes (Iniciar Sistema)

```bash
./start.sh
```

Ou manualmente:

```bash
# Terminal 1
ollama serve

# Terminal 2
bin/dev

# Terminal 3
rails console
```

---

## 📊 Melhorias Implementadas

| Melhoria | Status | Descrição |
|----------|--------|-----------|
| Whisper.cpp | ✅ | Transcrição local de alta qualidade |
| Ollama | ✅ | IA local com múltiplos modelos |
| Banco de Dados | ✅ | Migrations automáticas |
| .env | ✅ | Configuração automática |
| Start Script | ✅ | Inicialização simplificada |
| Testes | ✅ | Validação automática |
| Logging | ✅ | Histórico em deploy.log |

---

## 📖 Após o Deploy

Você terá:

- ✅ Sistema 100% configurado
- ✅ Banco de dados pronto
- ✅ Modelos Ollama baixados
- ✅ Script `start.sh` para usar depois
- ✅ Arquivo `DEPLOYMENT_COMPLETE.md` com instruções

---

## 🐛 Troubleshooting

### "Permission denied" no inicio

```bash
chmod +x deploy.sh
./deploy.sh
```

### Precisa de `sudo`

O script pede `sudo` quando necessário. Certifique-se de estar no sudoers.

### Ollama não conecta

O script tenta iniciar Ollama automaticamente. Se falhar:

```bash
ollama serve
```

Em outro terminal, execute novamente.

### Modelos muito grandes

Se não tiver espaço:
- llama2: 3.8GB (recomendado)
- phi: 2.6GB (menor, mais rápido)
- mistral: 4.1GB (mais poderoso)

---

## 📝 Logs

Todos os eventos ficam em `deploy.log`:

```bash
tail -f deploy.log
```

---

## ✨ Resultado Final

Após `./deploy.sh`:

```
✅ Instalado:
   • FFmpeg, Python, Ruby, Ollama
   • OpenCV, yt-dlp, Whisper
   • 29 Ruby gems

✅ Configurado:
   • Banco de dados SQLite
   • SolidQueue (9 tabelas)
   • Arquivo .env

✅ Testado:
   • Pipeline funcionando
   • Ollama conectado
   • Sistema pronto
```

---

## 🎬 Começar a Usar

```bash
# Iniciar
./start.sh

# Criar clip
rails console
clip = Clip.create!(original_url: "https://www.youtube.com/watch?v=...", status: "pending")
ProcessClipJob.perform_later(clip)

# Acompanhar
http://localhost:3000/solid_queue
```

---

**Status:** ✅ **PRONTO PARA USAR**

Tempo até funcionar: ~20-30 min (primeira vez) ou ~1 min (próximas)

