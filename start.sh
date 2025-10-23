#!/bin/bash

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

echo "🎬 Iniciando Clipefacil..."
echo ""
echo "Terminal 1: Ollama (executar em novo terminal)"
echo "  $ ollama serve"
echo ""
echo "Terminal 2: Rails + Worker"
echo "  $ bin/dev"
echo ""
echo "Terminal 3: Criar clips"
echo "  $ rails console"
echo "  > clip = Clip.create!(original_url: '...', status: 'pending')"
echo "  > ProcessClipJob.perform_later(clip)"
echo ""
echo "Dashboard: http://localhost:3000/solid_queue"
echo ""

ollama serve > /tmp/ollama.log 2>&1 &
echo "✅ Ollama iniciado em background"

sleep 2

echo "🚀 Iniciando Rails e Worker..."
bin/dev
