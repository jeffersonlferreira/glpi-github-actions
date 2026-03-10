#!/bin/bash
# =============================================================================
# glpi-comment.sh
# Adiciona um followup (comentário) no chamado GLPI referenciado no commit.
#
# Padrão esperado na mensagem do commit: (#1234)
# Exemplo: "fix (#1234): corrige bug de login"
# =============================================================================

set -euo pipefail

# --- Variáveis obrigatórias (definidas via GitHub Secrets/Env) ---
: "${GLPI_URL:?Variável GLPI_URL não definida}"
: "${GLPI_APP_TOKEN:?Variável GLPI_APP_TOKEN não definida}"
: "${GLPI_USER_TOKEN:?Variável GLPI_USER_TOKEN não definida}"
: "${COMMIT_MSG:?Variável COMMIT_MSG não definida}"

# --- Extrai o número do chamado da mensagem do commit ---
TICKET_ID=$(echo "$COMMIT_MSG" | grep -oE '\(#[0-9]+\)' | head -1 | grep -oE '[0-9]+' || true)

if [ -z "$TICKET_ID" ]; then
  echo "Nenhum chamado GLPI encontrado na mensagem do commit. Nada a fazer."
  exit 0
fi

echo "Chamado encontrado: #${TICKET_ID}"

# --- Autenticação: obtém session_token ---
echo "Autenticando na API do GLPI..."

AUTH_RESPONSE=$(curl -sf -X GET "${GLPI_URL}/apirest.php/initSession" \
  -H "Content-Type: application/json" \
  -H "Authorization: user_token ${GLPI_USER_TOKEN}" \
  -H "App-Token: ${GLPI_APP_TOKEN}")

SESSION=$(echo "$AUTH_RESPONSE" | jq -r '.session_token')

if [ -z "$SESSION" ] || [ "$SESSION" = "null" ]; then
  echo "Falha na autenticação com o GLPI. Verifique os tokens."
  echo "Resposta: $AUTH_RESPONSE"
  exit 1
fi

echo "Autenticado com sucesso."

# --- Busca arquivos alterados no commit ---
FILES_RAW=$(git diff --name-only HEAD~1 HEAD 2>/dev/null || true)
FILES_COUNT=$(echo "$FILES_RAW" | grep -c '' 2>/dev/null || echo 0)

if [ -n "$FILES_RAW" ] && [ "$FILES_COUNT" -gt 0 ]; then
  FILES_HTML=""
  while IFS= read -r file; do
    FILES_HTML="${FILES_HTML}<li><code>${file}</code></li>"
  done <<< "$FILES_RAW"
  FILES_SECTION="<ul style=\"margin-left: 20px;\">${FILES_HTML}</ul>"
else
  FILES_SECTION="<p><em>Não foi possível obter os arquivos alterados.</em></p>"
fi

# --- Monta o comentário em HTML ---
SHORT_HASH="${COMMIT_HASH:0:7}"
COMMIT_LINK="<a href=\"${COMMIT_URL:-#}\">${SHORT_HASH}</a>"

# Converte quebras de linha da mensagem do commit em <br>
COMMIT_MSG_HTML=$(echo "$COMMIT_MSG" | sed 's/$/<br>/')

COMMENT="<p>🤖 <strong>Atualização automática</strong> — <strong>${AUTHOR:-N/A}</strong> realizou um commit em <strong>${BRANCH:-N/A}</strong></p>

<hr>

<p>📌 <strong>Mensagem do commit:</strong><br>${COMMIT_MSG_HTML}</p>

<hr>

<table>
  <tr><td>🔖 <strong>Commit: </strong></td><td>${COMMIT_LINK}</td></tr>
  <tr><td>📦 <strong>Repositório: </strong></td><td>${REPO:-N/A}</td></tr>
  <tr><td>🌿 <strong>Branch: </strong></td><td>${BRANCH:-N/A}</td></tr>
</table>

<hr>

<p>📂 <strong>Arquivos alterados:</strong></p>
${FILES_SECTION}"

# Escapa aspas duplas e quebras de linha para JSON
COMMENT_JSON=$(echo "$COMMENT" | jq -Rs '.')

# --- Define visibilidade do comentário ---
if [ "${GLPI_PRIVATE:-false}" = "true" ]; then
  IS_PRIVATE=1
  echo "Adicionando comentário privado no chamado #${TICKET_ID}..."
else
  IS_PRIVATE=0
  echo "Adicionando comentário público no chamado #${TICKET_ID}..."
fi

# --- Adiciona o followup no chamado ---
echo "Adicionando comentário no chamado #${TICKET_ID}..."

FOLLOWUP_RESPONSE=$(curl -sf -X POST "${GLPI_URL}/apirest.php/Ticket/${TICKET_ID}/ITILFollowup" \
  -H "Content-Type: application/json" \
  -H "Session-Token: ${SESSION}" \
  -H "App-Token: ${GLPI_APP_TOKEN}" \
  -d "{\"input\": {\"items_id\": ${TICKET_ID}, \"itemtype\": \"Ticket\", \"content\": ${COMMENT_JSON}, \"is_private\": ${IS_PRIVATE}}}")

FOLLOWUP_ID=$(echo "$FOLLOWUP_RESPONSE" | jq -r '.id')

if [ -z "$FOLLOWUP_ID" ] || [ "$FOLLOWUP_ID" = "null" ]; then
  echo "Falha ao adicionar comentário."
  echo "Resposta: $FOLLOWUP_RESPONSE"

  # Encerra a sessão antes de sair
  curl -sf -X GET "${GLPI_URL}/apirest.php/killSession" \
    -H "Session-Token: ${SESSION}" \
    -H "App-Token: ${GLPI_APP_TOKEN}" > /dev/null
  exit 1
fi

echo "Comentário adicionado com sucesso! (followup ID: ${FOLLOWUP_ID})"

# --- Encerra a sessão ---
curl -sf -X GET "${GLPI_URL}/apirest.php/killSession" \
  -H "Session-Token: ${SESSION}" \
  -H "App-Token: ${GLPI_APP_TOKEN}" > /dev/null

echo "Sessão encerrada."
echo "Pronto! Chamado #${TICKET_ID} atualizado."
