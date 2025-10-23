# 🔧 Solução: Erro "Database URL cannot be empty"

## ❌ Problema Encontrado

Ao tentar iniciar o servidor com `bin/dev`, o erro aparecia:

```
Database URL cannot be empty (RuntimeError)
```

Isso acontecia tanto no Rails Server quanto no SolidQueue Worker.

## 🔍 Causa

O arquivo `.env` não estava criado no diretório do projeto, deixando a variável `DATABASE_URL` vazia. O Rails/SolidQueue então tentava criar a conexão com um URL vazio, causando o erro.

## ✅ Solução Implementada

### 1. Criar Arquivo `.env`

```bash
cat > .env << 'EOL'
# Configuração da Aplicação
RAILS_ENV=development
SECRET_KEY_BASE=development_secret_key_change_in_production

# Banco de Dados
DATABASE_URL=sqlite3:storage/development.sqlite3

# Ollama Configuration
OLLAMA_BASE_URL=http://localhost:11434
OLLAMA_TRANSCRIPTION_MODEL=llama2
OLLAMA_ANALYSIS_MODEL=llama2

# Python
PYTHON_EXECUTABLE=python3

# SolidQueue
SOLID_QUEUE_DATABASE_URL=sqlite3:storage/development.sqlite3
EOL
```

### 2. Verificar/Criar Banco de Dados

```bash
bundle exec rails db:create db:migrate
```

### 3. Iniciar o Servidor

```bash
bin/dev
```

## 📝 Variáveis Necessárias

| Variável | Valor | Descrição |
|----------|-------|-----------|
| `RAILS_ENV` | development | Ambiente Rails |
| `SECRET_KEY_BASE` | (qualquer string) | Chave para encriptação |
| `DATABASE_URL` | sqlite3:storage/development.sqlite3 | Banco de dados principal |
| `OLLAMA_BASE_URL` | http://localhost:11434 | URL do Ollama |
| `OLLAMA_TRANSCRIPTION_MODEL` | llama2 | Modelo para transcrição |
| `OLLAMA_ANALYSIS_MODEL` | llama2 | Modelo para análise |
| `PYTHON_EXECUTABLE` | python3 | Executável Python |
| `SOLID_QUEUE_DATABASE_URL` | sqlite3:storage/development.sqlite3 | BD de jobs |

## 🛠️ Como Configurar Manualmente

Se o `.env` foi deletado ou corrompido:

```bash
# 1. Recriar o arquivo
touch .env

# 2. Adicionar as variáveis (ver acima)

# 3. Recriar banco de dados
bundle exec rails db:drop db:create db:migrate

# 4. Testar
bin/dev
```

## 📝 Notas Importantes

- O arquivo `.env` está no `.gitignore` (não deve ser commitado)
- Cada desenvolvedor precisa criar seu próprio `.env`
- Em produção, use variáveis de ambiente do sistema
- NUNCA commite `.env` com dados sensíveis

## ✨ Resultado

Após aplicar a solução:

```
✅ Rails Server iniciou com sucesso
✅ SolidQueue Worker iniciou com sucesso
✅ Dashboard acessível em http://localhost:3000
✅ Sistema pronto para processar vídeos
```

---

**Problema Resolvido! ✅**
