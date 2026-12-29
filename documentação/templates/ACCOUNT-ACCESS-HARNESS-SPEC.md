# Especificação — Harness reutilizável de contas, acessos, cloud e PWA

**Status:** especificação pronta; pacote ainda não implementado  
**Objetivo:** servir de documento de produto, arquitetura, guia de instalação e README inicial para um pacote Playwright independente, reutilizável em projetos diferentes.

## 1. Objetivo

Definir um pacote independente chamado provisoriamente `account-access-harness`. O pacote padroniza homologações autenticadas de aplicações web com modalidades de conta, permissões, dados em cloud entre contextos/dispositivos e instalação PWA.

O pacote fornece a execução, as proteções e os relatórios comuns. Cada aplicação integra um adaptador pequeno que descreve seu fluxo de autenticação, seus elementos de interface e as operações próprias do produto. O harness não tenta inferir permissões ou fluxos apenas examinando o site.

## 2. Escopo e limites

### Incluído

- Captura manual de sessões de teste em navegador para autenticação por OTP, OAuth ou fluxo equivalente, sem guardar senhas ou códigos no pacote.
- Perfis configuráveis, por exemplo visitante, gratuita, plano ativo e plano expirado.
- Testes de visibilidade e autorização de ações conforme o perfil.
- Testes de cloud: criar, salvar, abrir em outro contexto, modificar, sincronizar revisão, exportar, excluir e verificar isolamento entre contas.
- Testes PWA de manifesto, ícones, escopo, modo de exibição, elegibilidade, controle de instalação e abertura standalone quando suportada.
- Proteções de escrita, identificação de artefatos de teste, limpeza confirmada e relatório de falhas/itens restantes.
- Relatórios legíveis em terminal e artefatos Playwright fora da pasta do projeto.

### Fora do alcance automático

- Criar contas, conceder planos, alterar benefícios, aplicar migrações ou operar provedores de pagamento.
- Ler caixas de e-mail, extrair OTPs, guardar senhas ou administrar credenciais privilegiadas.
- Considerar contextos Playwright como prova de dispositivos físicos distintos. Eles simulam sessões e viewports independentes.
- Declarar a instalação no sistema operacional concluída apenas por manifesto válido ou botão visível. O prompt e a instalação real variam por navegador e plataforma; exigem driver específico ou confirmação manual.

## 3. Princípios de segurança

1. **Leitura como padrão.** Testes de manifesto, UI e permissões que não alteram dados não precisam da autorização de escrita.
2. **Gravações opt-in.** Fluxos cloud de escrita e exclusão exigem confirmação explícita em execução e contam com contas de teste dedicadas.
3. **Proteção de produção.** Escritas na origem de produção ficam bloqueadas por padrão. Para permiti-las, o projeto precisa declarar a origem exata e habilitar uma opção explícita; ambientes de staging são preferidos.
4. **Allowlist.** Escritas usam somente identificadores de contas descartáveis declaradas na configuração local, sem imprimir identificadores ou tokens no relatório.
5. **Sessões fora do repositório.** Arquivos `storageState`, resultados, screenshots e traces ficam em diretório temporário do sistema, com acesso local restrito. Nunca devem ser anexados, publicados ou versionados.
6. **Sem privilégios do backend no browser.** Chaves service-role, administrativas ou equivalentes não entram no harness, nas variáveis entregues ao browser nem nos traces.
7. **Limpeza verificável.** Todo recurso criado recebe um identificador único; `finally` tenta removê-lo. Se a limpeza falhar, o relatório mostra nome/ID de teste e instrução manual para remoção.
8. **Sem alterações silenciosas de benefício.** A preparação de Plus, expiração ou outras permissões é feita pelo operador em ambiente próprio, ou por um provisionador opcional isolado que exija uma autorização independente.
9. **Relatórios minimizados.** Não registrar tokens, cookies, OTPs, e-mails, conteúdo privado dos projetos ou respostas completas de endpoints autenticados.

## 4. Modelo de arquitetura

O pacote separa quatro responsabilidades:

- **Runner:** Playwright Test, seleção de suíte, timeouts, dispositivos emulados e relatórios.
- **Sessões:** captura interativa e armazenamento local dos estados autenticados por papel de conta.
- **Suites comuns:** verificações genéricas de acesso, cloud e PWA.
- **Adaptador do projeto:** descrição do app e das ações específicas. Este é o único componente que precisa mudar entre aplicações.

Layout proposto:

```text
account-access-harness/
  package.json
  README.md
  config.example.mjs
  src/
    cli.mjs
    config.mjs
    sessions/
    safety/
    reports/
    fixtures/
  suites/
    access.spec.mjs
    cloud.spec.mjs
    pwa.spec.mjs
  adapters/
    adapter.example.mjs
  tests/
    unit/
    fixtures/
```

O pacote começa privado ou distribuído por caminho Git/registry interno. Publicação pública só ocorre após revisar dependências, política de suporte, licença e compatibilidade de versões.

## 5. Configuração por aplicação

Cada projeto fornece um `account-access.config.mjs` local. Ele contém valores não secretos e funções do adaptador. Sessões e aprovações permanecem em variáveis de ambiente ou no fluxo interativo.

Exemplo ilustrativo:

```js
export default {
  project: {
    id: "exemplo-app",
    baseURL: "https://staging.example.test",
    allowedOrigins: ["https://staging.example.test"],
    appPath: "/app"
  },

  accounts: {
    guest: { mode: "anonymous" },
    free: { stateKey: "free", disposable: true },
    paid: { stateKey: "paid", disposable: true },
    expired: { stateKey: "expired", disposable: true, optional: true }
  },

  adapter: {
    authenticatedAs: async (page, role) => { /* verificar papel sem expor identidade */ },
    openAccountManager: async page => { /* navegar para o painel cloud */ },
    cloud: {
      capabilities: ["create", "save", "open", "sync", "download", "delete"],
      createTemporary: async (page, uniqueName) => { /* criar registro descartável */ },
      listTemporary: async page => { /* localizar somente prefixo reservado ao harness */ },
      openTemporary: async (page, name) => { /* abrir pelo nome reservado */ },
      editTemporary: async page => { /* alteração determinística e verificável */ },
      saveTemporary: async page => { /* salvar e aguardar confirmação */ },
      downloadTemporary: async (page, name) => { /* retornar evento/nome do download */ },
      deleteTemporary: async (page, name) => { /* excluir e confirmar ausência */ }
    },
    pwa: {
      manifestPath: "/manifest.webmanifest",
      installControl: "[data-testid=install-app]",
      standaloneCheck: async page => { /* verificar display-mode standalone */ }
    }
  }
};
```

O exemplo é um contrato, não código a copiar sem adaptação. O harness valida configuração obrigatória antes de abrir o browser e informa quais capacidades/suites não podem ser executadas.

### Regras do adaptador

- Preferir `data-testid` estáveis ou rótulos acessíveis; evitar dependência de classes CSS de apresentação.
- Cada operação deve esperar um resultado observável: revisão alterada, confirmação de salvamento, download concluído ou registro ausente após exclusão.
- `createTemporary` deve criar dados com prefixo exclusivo `E2E <project-id> <timestamp> <nonce>` ou equivalente.
- O adaptador não recebe chaves administrativas nem executa SQL de produção.
- Capacidades não implementadas são marcadas como `unsupported`, nunca como aprovadas.

## 6. Papéis de conta e sessões

Papéis mínimos:

| Papel | Estado esperado | Casos principais |
|---|---|---|
| `guest` | sem sessão | navegação pública e ações acessíveis sem login |
| `free` | conta autenticada, plano gratuito | ações gratuitas disponíveis; ações pagas bloqueadas; isolamento cloud |
| `paid` | benefício pago ativo | ações Plus, instalação elegível e cloud habilitada |
| `expired` | sessão autenticada, benefício expirado | não criar/abrir/atualizar quando proibido; exportar ou excluir dados existentes quando permitido |

Projetos podem mapear seus papéis para outros nomes, por exemplo `basic`, `pro`, `trial`, `team` ou `admin`. A semântica é declarada no adaptador.

Captura inicial:

```text
account-access auth capture --role paid
account-access auth capture --role free
```

O navegador abre o login oficial; o operador conclui OTP/OAuth manualmente e confirma a captura. Estados são salvos em diretório temporário, por exemplo `%TEMP%/account-access-harness/auth/`, nunca no diretório do app. A captura pode ser repetida para renovar sessão. O provisionamento do papel pago/expirado é pré-requisito externo.

## 7. Matriz comum de testes

### Acesso e isolamento

- Visitante e conta gratuita não veem controles pagos nem conseguem chamar ações protegidas pela UI.
- Conta paga ativa recebe os controles esperados.
- Conta expirada deixa de receber operações de escrita/criação que dependem do plano.
- Uma conta não lista nem abre dados de outra.
- Uma troca de sessão entre a listagem e a ação é rejeitada.

### Cloud

Para papel pago ativo:

1. Criar um projeto temporário com nome/ID únicos.
2. Salvar e confirmar persistência.
3. Abrir uma segunda sessão isolada, autenticar a mesma conta e confirmar que o projeto aparece.
4. Abrir, fazer alteração determinística e salvar nova revisão.
5. Retornar à primeira sessão, atualizar a lista e confirmar a nova revisão/conteúdo.
6. Baixar JSON e validar nome, extensão e estrutura mínima, sem guardar conteúdo privado no relatório.
7. Excluir e confirmar zero correspondências.
8. Em sessão gratuita, confirmar que o recurso temporário não aparece.

Para papel expirado, usar um projeto pré-existente criado durante um benefício ativo. Verificar permissões segundo o contrato do produto, incluindo download/exclusão se forem permitidos. Não alterar benefícios automaticamente por padrão.

### Limites e concorrência

São extensões opcionais do adaptador: máximo de projetos, tamanho máximo, revisão concorrente, duplicidade de salvamento e comportamento de retry. Os valores esperados vêm da configuração do projeto; não são embutidos no núcleo.

### PWA

- Buscar manifesto e validar `name`, `id`, `start_url`, `scope` e `display`.
- Buscar cada ícone declarado e conferir status HTTP, MIME e dimensões compatíveis.
- Verificar controle de instalação visível para papéis elegíveis e oculto quando já standalone/não elegível.
- Quando disponível, conferir o evento/prompt de instalação sem confundir presença do prompt com instalação concluída.
- Registrar instalação real como `manual-required` quando não houver driver suportado para a plataforma. A matriz de dispositivos físicos permanece separada.

## 8. Modos de execução e CLI propostos

O comando precisa exigir uma configuração e permitir testes por etapas:

```text
account-access doctor
account-access auth capture --role paid
account-access auth capture --role free
account-access test --suite access --read-only
account-access test --suite pwa --read-only
account-access test --suite cloud --allow-writes
account-access test --suite expired --allow-writes
account-access cleanup --dry-run
account-access cleanup --confirm
```

Regras do CLI:

- `doctor` valida versão Node, navegador, configuração, papéis/sessões presentes, origens permitidas, disponibilidade de rede e limpeza anterior; não autentica nem grava.
- `--read-only` é o modo padrão. `--allow-writes` habilita suites que criam/alteram/excluem dados e exige configuração explícita de contas descartáveis.
- Origem de produção exige uma segunda confirmação específica, por exemplo `ACCOUNT_TEST_ALLOW_PRODUCTION=1`, além de `--allow-writes`.
- `cleanup --dry-run` lista apenas artefatos do prefixo do harness. A execução real de limpeza exige `--confirm`.
- Seletores de role e suite desconhecidos falham antes de abrir o navegador.

## 9. Requisitos do relatório

Relatório final deve mostrar:

- pacote, versão, aplicação, ambiente e suites executadas;
- papel lógico usado em cada suite, sem e-mail ou UUID;
- resultado `passed`, `failed`, `blocked`, `skipped` ou `manual-required`;
- comportamento conferido e evidência resumida;
- nome/ID de artefato descartável apenas quando necessário para limpeza;
- confirmação de limpeza ou instrução de recuperação;
- artefatos Playwright e retenção/remoção;
- bloqueadores externos (contas, papel de benefício, dispositivo, rede ou navegador).

Não incluir estado Playwright, cookies, tokens, OTPs, cabeçalhos de autorização, conteúdo dos documentos ou logs completos de autenticação.

## 10. Instalação e uso — conteúdo previsto para README

1. Adicionar o pacote como dependência de desenvolvimento no projeto consumidor.
2. Criar `account-access.config.mjs` a partir do exemplo e implementar só os hooks necessários.
3. Preparar contas de teste descartáveis e benefícios no ambiente controlado.
4. Executar `doctor` e resolver erros antes dos E2Es.
5. Capturar sessões manualmente, se a autenticação exigir OTP/OAuth.
6. Rodar primeiro `access` e `pwa` em leitura.
7. Habilitar escrita apenas para cloud com contas allowlisted, observar limpeza e guardar o relatório sem sessão.
8. Confirmar manualmente qualquer etapa marcada `manual-required`.
9. Apagar sessões temporárias e traces quando a homologação terminar.

## 11. Critérios de aceitação do pacote

- Um consumidor consegue configurar uma aplicação nova sem alterar o núcleo das suites.
- Configuração incompleta falha com mensagem que indica campo/capacidade ausente.
- Testes de leitura podem ser executados sem credenciais privilegiadas.
- Escritas não rodam por acidente em origem desconhecida ou produção.
- Testes cloud usam contextos independentes e confirmam estado servidor após atualização/reabertura.
- Limpeza é tentada em `finally`, verificada e relatada, inclusive em falhas do teste.
- Armazenamento de sessões e resultados fica fora do repositório por padrão.
- Testes unitários do próprio pacote cobrem validação de config, guards de ambiente, classificação de suites, criação de nomes únicos e política de limpeza.
- Uma aplicação de exemplo local valida a portabilidade sem usar contas, banco ou serviços reais.
- PWA diferencia elegibilidade, prompt oferecido, prompt aceito e instalação efetivamente confirmada.

## 12. Fases de implementação

1. **Extrair núcleo e CLI:** configuração, `doctor`, captura de sessão, paths temporários, flags e relatório básico.
2. **Criar contrato de adaptador e app de exemplo:** provar que o núcleo é agnóstico sem acessar produção.
3. **Implementar suites genéricas:** access, cloud cross-context e PWA com `manual-required` explícito.
4. **Adicionar o primeiro adaptador:** migrar testes existentes, se houver, sem alterar o comportamento do produto; conservar guards e limpeza já usados.
5. **Validar adaptação externa:** conectar uma segunda aplicação de teste ou fixture independente, executar a matriz e revisar documentação.
6. **Versionar/distribuir:** decidir nome final, licença, política de suporte e registry; manter atualização independente dos projetos consumidores.

## 13. Decisões ainda necessárias na implementação

- Registry e escopo do pacote (privado/interno no primeiro ciclo ou publicação pública).
- Versões de Node e Playwright suportadas.
- Formato final da configuração (ESM JavaScript recomendado para aceitar hooks sem inventar uma DSL complexa).
- Estratégia de dispositivo físico e instalações OS além de browser automation.
- Política de retenção e comando de remoção de sessões/artefatos.

## 14. Integração com o kit de documentação

Use esta especificação apenas quando a homologação fizer parte do escopo. Os comandos e a configuração são propostas. Verifique as ferramentas existentes antes de planejar uma execução.

1. Consulte AGENTS.md, o PRD e os testes existentes. Para cada cenário aplicável, identifique perfil, ação, resultado esperado, ambiente e evidência necessária. Marque recursos ausentes como não aplicáveis.
2. Reutilize permissões já definidas. Para uma regra de produto indefinida, use `prd-interview`. Por exemplo, “Quando o plano vencer, a pessoa ainda poderá consultar os arquivos salvos?” Ofereça alternativas compatíveis com o PRD e explique o impacto de cada uma.
3. Use `update-docs` para preservar a resposta. Aprovar a regra não autoriza gravações, exclusões, acesso a produção ou publicação. Aplique as proteções da seção 3 em cada execução.
4. Com escrita autorizada, resuma na sessão de AGENTS.md o ambiente, os cenários verificados, falhas, verificações manuais e limpeza pendente. Mantenha dados de conta e artefatos fora do repositório. Documente em DEVELOPMENT.md apenas comandos já disponíveis e verificados.
