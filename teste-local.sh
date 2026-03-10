#!/bin/bash
# =============================================================================
# test-local.sh
# Simula o ambiente do GitHub Actions localmente para testar a integração.
#
# Uso:
#   1. Copie .env.example para .env e preencha com suas credenciais
#   2. Execute: bash test-local.sh
# =============================================================================

set -euo pipefail

# Carrega variáveis do .env se existir
if [ -f .env ]; then
  while IFS='=' read -r key value; do
    [[ -z "$key" || "$key" == \#* ]] && continue
    value=$(echo "$value" | sed 's/^"\(.*\)"$/\1/' | sed "s/^'\(.*\)'$/\1/")
    export "$key=$value"
  done < .env
  echo "Variáveis carregadas do arquivo .env"
else
  echo "Arquivo .env não encontrado."
  echo "Copie o .env.example: cp .env.example .env"
  echo "Preencha com suas credenciais e rode novamente."
  exit 1
fi

echo ""
echo "Iniciando teste local da integração GLPI + GitHub Actions"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

bash .github/scripts/glpi-comment.sh