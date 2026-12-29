#!/bin/bash
# init-projeto.sh — inicializa um novo projeto com o kit de documentação
# Uso (na raiz do projeto novo):
#   ./init-projeto.sh --nome MeuApp [--descricao "..." ] [--repo https://... ] [--versao v0.1.0]
#   ./init-projeto.sh --nome MeuApp --destino ./subpasta   # subpasta nova
#   ./init-projeto.sh --nome MeuApp --forcar               # sobrescreve docs existentes
#
# Detecta automaticamente o cenário:
#   - Raiz vazia (do zero): cria os 4 docs + .githooks e roda git init se preciso.
#   - Raiz com código (aperfeiçoar): adiciona só o que faltar, sem apagar nada.

set -uo pipefail

# ----- Resolve o diretório do próprio script -----
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KIT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
TEMPLATES_DIR="$KIT_DIR/templates"

# ----- Help -----
usage() {
  cat <<EOF
init-projeto.sh — inicializa um novo projeto com o kit de documentação

Uso (dentro da raiz do projeto):
  ./init-projeto.sh --nome MeuApp [opções]

Opções:
  --nome <nome>        Nome do projeto (padrão: nome da pasta atual)
  --descricao <txt>    Descrição curta do projeto (usa \$NOME se omitido)
  --repo <url>         URL do repositório git (ex: https://github.com/usuario/app)
  --destino <pasta>    Subpasta NOVA (se omitido, usa o diretório atual)
  --versao <vX.Y.Z>    Versão inicial (padrão: v0.1.0)
  --harness            Copia a especificação opcional de homologação
  --preferencias <texto>  Ajustes da entrevista em uma linha
  --perfil <perfil>    generalista (padrão) ou tecnico
  --entrevista         Adiciona protocolo ao AGENTS.md existente
  --forcar             Sobrescreve docs existentes
  -h, --help           Mostra esta ajuda
EOF
}

# ----- Parse de argumentos -----
NOME=""
DESCRICAO=""
REPO=""
DESTINO=""
VERSAO="v0.1.0"
FORCAR=""
HARNESS=""
PREFERENCIAS="usar padrões do perfil"
PERFIL=generalista
ENTREVISTA=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --nome) NOME="$2"; shift 2 ;;
    --descricao) DESCRICAO="$2"; shift 2 ;;
    --repo) REPO="$2"; shift 2 ;;
    --destino) DESTINO="$2"; shift 2 ;;
    --versao) VERSAO="$2"; shift 2 ;;
    --entrevista) ENTREVISTA=1; shift ;;
    --harness) HARNESS=1; shift ;;
    --preferencias)
      if [[ -z "${2:-}" || "$2" == --* || "$2" == *$'\n'* || "$2" == *$'\r'* ]]; then
        echo "Informe as preferências em uma linha." >&2; exit 1
      fi
      PREFERENCIAS="$2"; shift 2 ;;
    --perfil)
      case "${2:-}" in
        generalista|tecnico) PERFIL="$2"; shift 2 ;;
        *) echo "Perfil esperado: generalista ou tecnico" >&2; exit 1 ;;
      esac ;;
    --forcar) FORCAR="1"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Opção desconhecida: $1"; usage; exit 1 ;;
  esac
done

# ----- Modo raiz (sem --destino) usa o diretório atual -----
MODORAIZ=""
if [[ -z "$DESTINO" ]]; then
  MODORAIZ="1"
  DESTINO="$PWD"
  [[ -z "$NOME" ]] && NOME="$(basename "$DESTINO")"
else
  [[ -z "$NOME" ]] && NOME="$(basename "$DESTINO")"
  if [[ -e "$DESTINO" ]]; then
    echo "ERRO: destino '$DESTINO' já existe. Use o modo raiz (sem --destino) para aplicar num projeto existente."
    exit 1
  fi
  mkdir -p "$DESTINO"
fi

DESCRICAO="${DESCRICAO:-$NOME}"
DATA_INICIAL="$(date +%d/%m/%Y)"
VERSAO_INICIAL="$VERSAO"

# ----- Validações -----
if [[ ! -d "$TEMPLATES_DIR" ]]; then
  echo "ERRO: pasta templates não encontrada em $TEMPLATES_DIR"
  exit 1
fi

# ----- Detecta se a raiz já tem conteúdo -----
ITENS_COUNT=$(find "$DESTINO" -mindepth 1 -maxdepth 1 ! -name ".git" 2>/dev/null | wc -l | tr -d ' ')
if [[ "$ITENS_COUNT" -gt 0 ]]; then
  echo ""
  echo "Projeto existente detectado em '$DESTINO' ($ITENS_COUNT itens)."
  echo "Modo 'aperfeiçoar': adicionando apenas o que faltar, sem apagar nada."
else
  echo ""
  echo "Raiz vazia detectada — projeto do zero."
fi

# ----- Monta mapa de placeholders (ordem importa: especificos primeiro) -----
REPO="${REPO:-Não informado}"
declare -a PLACEHOLDERS
PLACEHOLDERS+=("{{VERSAO_INICIAL}}|$VERSAO_INICIAL")
PLACEHOLDERS+=("{{DATA_INICIAL}}|$DATA_INICIAL")
PLACEHOLDERS+=("{{DESCRICAO}}|$DESCRICAO")
PLACEHOLDERS+=("{{REPO}}|$REPO")
PLACEHOLDERS+=("{{NOME}}|$NOME")

substitui() {
  local arquivo="$1"
  local from to
  for ph in "${PLACEHOLDERS[@]}"; do
    from="${ph%%|*}"
    to="${ph#*|}"
    to_escaped="${to//&/\\&}"
    sed -i "s|${from}|${to_escaped}|g" "$arquivo"
  done
}

# ----- Garante a pasta .githooks -----
mkdir -p "$DESTINO/.githooks"

TEMPLATES=(
  "AGENTS.md.template"
  "CHANGELOG.md.template"
  "DEVELOPMENT.md.template"
  "README.md.template"
)

echo ""
echo "Arquivos criados/pulados:"
if [[ ! -e "$DESTINO/AGENTS.md" || -n "$FORCAR" ]]; then ENTREVISTA=1; fi
for tmpl in "${TEMPLATES[@]}"; do
  final="${tmpl%.template}"
  if [[ -e "$DESTINO/$final" && -z "$FORCAR" ]]; then
    echo "  [skip] $final (já existe)"
    continue
  fi
  cp "$TEMPLATES_DIR/$tmpl" "$DESTINO/$final"
  substitui "$DESTINO/$final"
  echo "  [criado] $final"
done

spec=ACCOUNT-ACCESS-HARNESS-SPEC.md
if [[ -n "$HARNESS" && ! -e "$DESTINO/$spec" ]]; then
  cp "$TEMPLATES_DIR/$spec" "$DESTINO/$spec" || exit 1
  echo "  [criado] $spec"
fi

skills="$DESTINO/.opencode/skills"
mkdir -p "$skills" || exit 1
for skill in prd-interview update-docs; do
  if [[ -e "$skills/$skill" ]]; then
    echo "  [skip] skill $skill (já existe)"
    continue
  fi
  cp -R "$TEMPLATES_DIR/.opencode/skills/$skill" "$skills/" || exit 1
  echo "  [criado] skill $skill"
done
if ! grep -Fq '<!-- prd-interview:' "$DESTINO/AGENTS.md"; then
  if [[ -n "$ENTREVISTA" ]]; then
    printf '\n\n' >> "$DESTINO/AGENTS.md" || exit 1
    bloco=$(sed "s/{{PERFIL}}/$PERFIL/g" "$TEMPLATES_DIR/entrevista.md.template") || exit 1
    printf '%s%s%s\n' "${bloco%%'{{PREFERENCIAS}}'*}" "$PREFERENCIAS" "${bloco#*'{{PREFERENCIAS}}'}" >> "$DESTINO/AGENTS.md" || exit 1
    echo "  [ativado] entrevista de produto ($PERFIL)"
  else
    echo "  AGENTS.md preservado. Use --entrevista para acrescentar o protocolo."
  fi
fi

if [[ -e "$DESTINO/.githooks/post-commit" && -z "$FORCAR" ]]; then
  echo "  [skip] .githooks/post-commit (já existe)"
else
  cp "$TEMPLATES_DIR/.githooks/post-commit" "$DESTINO/.githooks/post-commit"
  echo "  [criado] .githooks/post-commit"
fi

# ----- Configura git -----
if git -C "$DESTINO" rev-parse --is-inside-work-tree &>/dev/null; then
  if [[ ! -e "$DESTINO/.git" || -e "$DESTINO/.git/hooks/post-commit" ]] || git -C "$DESTINO" config --get core.hooksPath >/dev/null; then
    echo "Configuração Git existente preservada."
  else
    git -C "$DESTINO" config core.hooksPath .githooks
  fi
elif [[ "$ITENS_COUNT" -eq 0 ]]; then
  git -C "$DESTINO" init &>/dev/null
  git -C "$DESTINO" config core.hooksPath .githooks
  echo ""
  echo "git init + hooksPath configurado."
else
  echo ""
  echo "AVISO: '$DESTINO' não é repositório git ainda. Rode:"
  echo "  git init && git config core.hooksPath .githooks"
fi

echo ""
echo "Pronto! Revise o README e confira os hooks antes do primeiro commit."
