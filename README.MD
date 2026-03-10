# GLPI + GitHub Actions Integration

Automação que adiciona comentários automaticamente em chamados do GLPI sempre que um commit referencia um chamado no repositório.

---

## Como funciona

```
git commit -m "feat (#1234): melhoria no sistema de login"
```

O GitHub Actions detecta o padrão `(#numero)`, autentica na API REST do GLPI e adiciona um followup no chamado com as informações do commit.

---

## Exemplo de comentário gerado no GLPI

> 🤖 **Atualização automática** — **jefferson.ferreira** realizou um commit em **main**
>
> ---
>
> 📌 **Mensagem do commit:**
> feat: melhoria no sistema de login (#1234)
>
> ---
>
> |                    |                                   |
> |--------------------|-----------------------------------|
> | 🔖 **Commit**      | [a3f9c12](https://github.com/...) |
> | 📦 **Repositório** | empresa/repositorio               |
> | 🌿 **Branch**      | main                              |
>
> ---
> 
> 📂 **Arquivos alterados:**
> - `src/auth/login.php`
> - `src/auth/session.php`

---

## Estrutura do repositório

```
.github/
├── workflows/
│   └── glpi-comment.yml   # Workflow do GitHub Actions
└── scripts/
    └── glpi-comment.sh    # Script que consome a API do GLPI
```

---

## Configuração

### 1. Clone o repositório ou copie os arquivos

Copie os arquivos para o seu repositório mantendo a estrutura de pastas:

```
.github/workflows/glpi-comment.yml
.github/scripts/glpi-comment.sh
```

### 2. Configure os Secrets no GitHub

Acesse **Settings → Secrets and variables → Actions → New repository secret** e adicione:

| Secret            | Descrição                            |
|-------------------|--------------------------------------|
| `GLPI_URL`        | URL do seu GLPI (sem barra no final) |
| `GLPI_APP_TOKEN`  | Token do cliente API                 |
| `GLPI_USER_TOKEN` | Token do usuário da API              |

#### Onde obter os tokens no GLPI

**App Token:**
> GLPI → `Configuração` → `Geral` → aba `API` → clique no cliente API → copie o **Token da aplicação**

**User Token:**
> GLPI → clique no avatar (canto superior direito) → `Minhas configurações` → aba `Principal` → campo **API token**

### 3. Pronto!

A partir do próximo commit com `(#numero)` na mensagem, o chamado será atualizado automaticamente.

---

## Uso

### Padrão da mensagem de commit

O número do chamado deve estar entre parênteses com `#`:

```bash
# ✅ Correto — vai comentar no chamado #1234
git commit -m "fix (#1234): corrige bug no relatório"

# ✅ Também funciona com descrição em múltiplas linhas
git commit -m "feat (#1234): novo módulo de exportação

- Adiciona exportação em PDF
- Adiciona exportação em CSV"

# ❌ Incorreto — não vai detectar o chamado
git commit -m "fix: corrige bug no relatório #1234"
git commit -m "fix: corrige bug no relatório ref #1234"
```

### Commits sem chamado

Se o commit não referenciar nenhum chamado, o workflow finaliza com sucesso sem fazer nada:

```
Nenhum chamado GLPI encontrado na mensagem do commit. Nada a fazer.
```

---

## Testando localmente

```bash
export GLPI_URL="https://seu-glpi.empresa.com"
export GLPI_APP_TOKEN="seu_app_token"
export GLPI_USER_TOKEN="seu_user_token"
export COMMIT_MSG="fix: teste de integração (#1234)"
export AUTHOR="seu-usuario"
export REPO="empresa/repositorio"
export BRANCH="main"
export COMMIT_HASH="abc123def456"
export COMMIT_URL="https://github.com/empresa/repositorio/commit/abc123"

bash .github/scripts/glpi-comment.sh
```

---

## Requisitos

- GLPI com API REST habilitada (`Configuração → Geral → API`)
- Repositório no GitHub (Actions disponível em todos os planos)
- `jq` — instalado automaticamente pelo workflow no runner do GitHub Actions

---

## Licença

MIT — sinta-se livre para usar e adaptar.