# Kit de Documentação Replicável

Kit independente para projetos novos ou existentes, sem exigir linguagem, framework, banco, provedor ou organização de pastas. As skills locais complementam o uso com OpenCode.

## O que o kit entrega

| Item | Descrição |
|------|-----------|
| `templates/AGENTS.md.template` | Memória permanente do projeto (histórico de sessões, regras de ouro, contexto crítico). O opencode lê este arquivo automaticamente. |
| `templates/CHANGELOG.md.template` | Histórico de versões (Keep a Changelog + SemVer). |
| `templates/DEVELOPMENT.md.template` | Convenções: SemVer, Conventional Commits, rotina de registros, commits/push automáticos. |
| `templates/README.md.template` | Uso, configuração, verificação e distribuição. |
| `templates/.githooks/post-commit` | Hook que cria a tag SemVer automaticamente a cada commit. |
| `scripts/init-projeto.sh` / `.ps1` | Inicializa um projeto novo: copia templates, preenche placeholders, configura o hook. |
| `scripts/nova-sessao.sh` / `.ps1` | Anexa uma sessão formatada ao `AGENTS.md` ao fim de cada sessão de trabalho. |

## Opções de instalação

Para definir as preferências na primeira ativação, use uma frase em uma linha. Exemplos equivalentes em destinos novos:

```powershell
.\scripts\init-projeto.ps1 -Destino .\Loja -Harness -Preferencias "Conhecimento básico, usar exemplos de vendas e mostrar prévias quando útil"
```

```bash
bash scripts/init-projeto.sh --destino ./Loja --harness --preferencias "Conhecimento básico, usar exemplos de vendas e mostrar prévias quando útil"
```

Sem argumentos adicionais, o setup continua sem perguntas. O perfil generalista usa português simples, conhecimento básico, uma pergunta por vez, três a cinco alternativas quando úteis, recomendação justificada, consequências e exemplos visuais quando aplicáveis. A autonomia técnica é alta para detalhes internos delegados e a de produto é baixa. Nunca há aprovação implícita. Para mudar preferências depois, edite o bloco em AGENTS.md.

A opção `-Harness` ou `--harness` copia [a especificação](templates/ACCOUNT-ACCESS-HARNESS-SPEC.md) na raiz sem substituir uma cópia existente, mesmo com força. Não instala Playwright nem executa testes.

## Entrevista de produto no OpenCode

O fluxo depende da leitura de AGENTS.md pelo agente. Não há processo em segundo plano. Ao iniciar o Plan ou retomar o projeto, o agente verifica decisões anteriores, resolve detalhes delegados e chama `prd-interview` para escolhas pendentes. A `update-docs` preserva respostas autorizadas sem exigir novos documentos de arquitetura. Projetos com protocolo anterior mantêm sua versão. Para migrar, revise o bloco delimitado por comentários prd-interview e as pastas das duas skills contra os templates, preservando personalizações.

Os dois inicializadores instalam `.opencode/skills/prd-interview` e `.opencode/skills/update-docs` a partir de `templates/.opencode/skills`. Ambas acompanham o kit.

Em projetos novos, o instalador inclui `templates/entrevista.md.template` no AGENTS.md. O padrão é `generalista`, em português simples, com uma pergunta por vez. Para usar termos técnicos, passe `-Perfil tecnico` no PowerShell ou `--perfil tecnico` no Bash. Para ajustar idioma, autonomia ou exemplos, edite as preferências junto a “Perfil da entrevista” no AGENTS.md.

### Ativar em projeto que já tem AGENTS.md

Na raiz do projeto, execute uma das opções com o caminho do kit ajustado. O inicializador também copia os documentos ausentes e configura o hook Git do kit.

```powershell
& "C:\caminho\documentação\scripts\init-projeto.ps1" -Entrevista
```

```bash
bash "/caminho/documentação/scripts/init-projeto.sh" --entrevista
```

Sem essa opção, o AGENTS.md existente é preservado. O protocolo é acrescentado apenas uma vez. Pastas de skills existentes são preservadas, inclusive com a opção de força. Evite usar força para ativar a entrevista, pois ela substitui documentos e o hook.

### Conferir no Plan

Abra uma nova sessão na raiz do projeto. Use `opencode debug skill` para conferir a descoberta das duas skills. Para um teste em projeto descartável, inclua no PRD.md “Aguardando autorização para preparar o mapa de telas” e peça “Retome a próxima etapa do PRD”. O agente deve perguntar se pode preparar o esboço e aguardar. Se a ferramenta question estiver indisponível, a pergunta deve aparecer no chat. O Plan deve resumir a resposta sem gravar arquivos. Uma autorização para desenhar não aprova a implementação.

## Como usar

### 1. Inicializar um novo projeto

O script detecta automaticamente o cenário:

- **Raiz vazia** (projeto do zero) → cria os 4 docs + `.githooks`, roda `git init` + `core.hooksPath`.
- **Raiz com código** (aperfeiçoar projeto existente) → adiciona apenas o que **faltar**, **sem apagar ou sobrescrever nada** (ex: um `README.md` existente é preservado).

#### Projeto do zero — rodando na raiz:

```bash
cd /caminho/para/o/projeto/novo
bash /caminho/para/documentação/scripts/init-projeto.sh \
  --nome MeuApp \
  --descricao "Sistema de gestão X" \
  --repo "https://github.com/usuario/meuapp"
```

> No Windows com PowerShell, use o equivalente `.ps1`:
> ```powershell
> & "C:\caminho\para\documentação\scripts\init-projeto.ps1" -Nome MeuApp -Descricao "..." -Repo "..."
> ```

#### Aperfeiçoar um projeto já existente:

```bash
cd /caminho/para/o/projeto/existente
bash /caminho/para/documentação/scripts/init-projeto.sh --nome MeuApp
```

Isso cria (na raiz do diretório atual):
- `AGENTS.md`, `CHANGELOG.md`, `DEVELOPMENT.md`, `README.md` (placeholders preenchidos)
- `.githooks/post-commit` e configuração de hooks na raiz Git quando não houver caminho personalizado ou hook post-commit local

Depois:
1. `git add -A && git commit -m "docs: scaffolding documentação"` (confira a tag efetivamente gerada)
2. Preencha o README com instruções verificadas e remova seções inaplicáveis.
3. Crie `ARCHITECTURE.md` e `PRD.md` conforme a necessidade do projeto

### Opções do init-projeto

| Opção | Descrição |
|---|---|
| `--nome` / `-Nome` | Nome do projeto (padrão: nome da pasta atual) |
| `--descricao` / `-Descricao` | Descrição curta do projeto |
| `--repo` / `-Repo` | URL do repositório git |
| `--destino` / `-Destino` | Subpasta **nova** (sem isso, usa o diretório atual) |
| `--versao` / `-Versao` | Versão inicial (padrão: `v0.1.0`) |
| `--forcar` / `-Forcar` | Sobrescreve os docs existentes (uso em migração) |

### 2. Registrar uma sessão no AGENTS.md (ao fim de cada trabalho)

```bash
bash /caminho/para/documentação/scripts/nova-sessao.sh --titulo "Implementa login"
```

```powershell
& "C:\caminho\para\documentação\scripts\nova-sessao.ps1" -Titulo "Implementa login"
```

O script anexa no formato padrão:

```markdown
---

## Sessão: DD/MM/YYYY — Título

### O que foi feito
- ...

### Decisões
- ...

### Arquivos
- `...`

### Verificações
- Não executadas. Registre o comando e o resultado real.
```

## Placeholders

| Placeholder | Preenchido por | Onde usar |
|---|---|---|
| `{{NOME}}` | init-projeto | AGENTS, README, CHANGELOG |
| `{{DESCRICAO}}` | init-projeto | AGENTS, README |
| `{{REPO}}` | init-projeto | AGENTS, README |
| `{{VERSAO_INICIAL}}` | init-projeto (padrão `v0.1.0`) | AGENTS, README, CHANGELOG |
| `{{DATA_INICIAL}}` | init-projeto (data atual) | AGENTS, CHANGELOG |


## Regras que o kit incentiva

- **AGENTS.md é o único histórico** — toda sessão é registrada lá.

- **SemVer automático** via hook `post-commit` (feat → MINOR, fix → PATCH, `!` → MAJOR).
- **Commit + push automáticos** após aprovação ("done").
- **opencode lê `AGENTS.md` automaticamente** — manter atualizado é o que dá continuidade ao trabalho.

