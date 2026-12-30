# Guia de desenvolvimento do App-Flutter

Este template Flutter para Android e iOS evolui por entregas incrementais. Cada fork
controla sua identidade, backend, documentação, credenciais e processo de entrega.
Converse em português. Mantenha o README, exemplos públicos, identificadores,
nomes de branches e mensagens de commit em inglês.

## 1. Retomada e fontes de verdade

Comece em modo de leitura. Confira `git status -sb`, `git log -1`,
`git remote get-url origin`, upstream, HEAD e diferenças locais. Confira também
arquivos novos e alterações em staging. Preserve o trabalho preexistente.

Consulte obrigatoriamente a Wiki oficial na origem autorizada, pelo clone Git
separado e sincronizado ou pela API REST autorizada. Confirme a revisão publicada
antes de usar uma cópia local. Se precisar sincronizá-la, faça apenas avanço direto
em árvore limpa e com permissão. Na API, consulte `/api/v1/repos/{owner}/{repo}/wiki/pages`
e `/api/v1/repos/{owner}/{repo}/wiki/page/{pageName}`, conforme o contrato da instância.
Leia Home, Roadmap, o checkpoint da fase no Histórico de Implementação, Base de
Conhecimento e Metodologia de Desenvolvimento. Para documentação, leia também o
Guia Geral de Wikis. Consulte Infraestrutura e Publicação quando aplicável.

Leia este guia, o [README](README.md), o código, a configuração e os testes
relevantes. A Wiki registra decisões e procedimentos. Confira o escopo na issue,
o estado no Kaneo, o comportamento no código e os resultados na execução real da CI.
Registre divergências antes de depender de uma premissa incerta. Se faltar acesso
à Wiki, informe a lacuna e solicite a referência autorizada antes da implementação.
Não copie a Wiki operacional para o repositório público. Em forks, use as fontes
e os controles equivalentes do próprio projeto.

## 2. Planejamento e autorização

- Leia pela API do Gitea a issue inteira e todos os comentários. Verifique paginação,
  IDs únicos e total quando disponível. Confirme a chave Kaneo pelo vínculo real. Use `AFT-N` no
  projeto original. `APP-N` é histórico apenas para tarefas existentes antes da
  mudança de prefixo. O número da issue não determina a chave.
- Relacione cada critério de aceite a evidências, dependências, riscos e validações.
  Separe capacidades homologadas, propostas antigas e trabalho futuro. Discuta
  mudanças de contratos, arquitetura, SDK ou dependências antes de implementá-las.
- Respeite o escopo autorizado para editar arquivos, alterar issues, criar e publicar
  branches, fazer commits, enviar alterações, abrir PRs e publicar documentação.
  Acesso técnico e planejamento não concedem essas permissões. Aproveite autorizações
  já dadas dentro do escopo. Não antecipe a próxima fase.
- Em edições autorizadas de issues, preserve marcadores, vínculos e critérios
  concluídos. Confira o resultado por releitura. Nunca force labels para simular
  transições nem repita uma escrita de resultado incerto sem verificar o estado.

## 3. Branch e trabalho local

Gitea é a origem de escrita do projeto. GitHub é o espelho público. Confira a
identidade de autor e committer separadamente da autenticação Git.

1. Procure a branch local e remota da tarefa. Retome a existente após verificar
   HEAD, base e upstream. Preserve arquivos locais, backups e stashes. Não faça
   reset, limpeza, restauração, troca destrutiva ou exclusão sem autorização.
2. Para trabalho novo autorizado, parta da `main` limpa e sincronizada por
   `git pull --ff-only origin main`. Use `aft-N-description-in-english`, por
   exemplo `aft-3-generated-code-drift`. Evite branches artificiais para a Wiki.
3. Quando autorizada, publique a branch inicialmente no SHA da base com
   `git push --set-upstream origin <branch>`. Confira rastreamento, SHA remoto,
   label e estado no Kaneo. A publicação inicial não autoriza pushes seguintes.

Confira as labels da issue pela API (`labels[].name`) e o Kaneo quando necessário.

| Evento | Estado esperado / evidência |
|---|---|
| Publicação da branch com chave | In Progress; `status:in-progress` |
| Abertura de PR | In Review; `status:in-review` |
| Novo push com PR aberta ou aprovação | Verificar o comportamento real do projeto |
| Merge | Done; confirmar merge e CI separadamente |
| Fechamento da issue | Done; não comprova merge |
| Início administrativo ou documental | In Progress manual, sem branch artificial |

Não presuma que transições dos projetos irmãos já foram homologadas no Flutter.
Investigue atrasos ou divergências; não force labels para simular a integração.
Uma tarefa em *Done* por si só não comprova merge nem conclusão integral da fase.

## 4. Arquitetura Flutter

Organize por feature e aplique MVVM. Crie camadas quando houver comportamento real.
Use a API pública de cada feature e mantenha
`shared` independente das features. A composição global pertence a `app`.

- **Presentation** contém Views, ViewModels e estado de UI. Views renderizam o
  estado e encaminham ações. ViewModels consomem contratos de Domain.
- **Domain** contém modelos, regras, erros e contratos de repositórios em Dart
  puro, independentes de Flutter, MobX, clientes HTTP e persistência.
- **Data** implementa contratos de Domain e converte DTOs, entidades e falhas
  externas em modelos e erros do domínio. Evite expor detalhes de Data na UI.

O [checker](tool/architecture/architecture_checker.dart) analisa sintaxe, imports
e exports diretos, inclusive condicionais, em fontes Dart de `lib`. Ele exclui
`*.g.dart`, `*.config.dart` e `*.freezed.dart`. Revise também dependências
transitivas, pureza de Domain e comportamento em execução.

| Regra | Restrição |
|---|---|
| `ARCH000` | Sintaxe Dart inválida falha nos arquivos analisados. |
| `ARCH001` | Features não dependem de `app`. |
| `ARCH002` | `shared` não depende de `app` nem de features. |
| `ARCH003` | Features e `shared` não importam nem exportam GetIt. |
| `ARCH004` | Imports e exports relativos de features e `shared` ficam em `lib`. |
| `ARCH005` | Entre features, use apenas `features/<name>/<name>.dart` da feature de destino. |
| `ARCH006` | Domain não depende de Data ou Presentation da mesma feature. |
| `ARCH007` | Data não depende de Presentation da mesma feature. |
| `ARCH008` | MobX fica em Presentation de features ou `shared`, `app/theme` e `app/app.dart`. |
| `ARCH009` | Importe GetIt somente em `app/bootstrap` e `app/di`. Nunca o reexporte. |

## 5. Dependências e estado reativo

Use GetIt e Injectable na raiz de composição. Injete dependências de negócio por
construtor. Passe valores e callbacks explicitamente às Views. Não esconda buscas
no container em helpers ou variáveis globais. Respeite o ciclo de vida de cada
registro e isole o container nos testes.

Use MobX para estado de apresentação. Limite cada `Observer` à UI que consome o
estado. Separe efeitos pontuais (navegação, diálogos e notificações de UI) do estado
observável durável. Não passe `BuildContext` a ViewModels; use `UiEffect` ou contrato
equivalente quando necessário, sem criar abstrações antecipadamente. Descarte
reações, assinaturas e recursos ao encerrar seu ciclo de vida.

Prefira ViewModels de tela com escopo factory e lifecycle explícito. Compartilhe
dados por contratos de repositórios, quando aplicável, não por ViewModels globais
sem necessidade. O tema global é mantido em memória e tem ciclo de vida próprio.

Preserve os gerados versionados de MobX e Injectable. Regenere com
`dart run build_runner build` quando mudanças nas entradas dos geradores (fontes,
annotations, configuração ou versões autorizadas) exigirem. Revise o diff gerado;
não edite a saída manualmente para esconder drift.

## 6. Identidade e ambientes

Use [ci/artifacts.env](ci/artifacts.env) para a identidade pública. Reserve
`dart run tool/configure_app.dart --apply` para mudanças deliberadas. Confira
o diff nativo, os imports Dart, os schemes e ambas as instalações após renomear
um fork. Na rotina, use apenas `--check` para detectar divergências.

Preserve `lib/main.dart` como entrada única, `production` como padrão e `staging`
com identidade e scheme próprios. `AppEnvironment` deve rejeitar flavors ausentes
ou desconhecidos em execução. Mantenha endpoints separados da identidade nativa.

## 7. Integração com a API Quarkus

A API Quarkus é o backend de referência. Antes de alterar uma integração,
confira a Wiki autorizada da API e o contrato
HTTP/OpenAPI vigente. Não presuma endpoints, DTOs, ambientes disponíveis ou
políticas de autenticação. Mantenha a configuração pública por fork e ambiente.

Isole o transporte em Data e exponha contratos de Domain, como `AuthRepository`.
O servidor decide autorização e revogação. Ao implementar autenticação, teste
expiração, renovação, revogação, detecção de reuso conforme o contrato e falhas. Reserve o armazenamento seguro da
plataforma para tokens. Limite a persistência offline no ObjectBox a dados não sensíveis.

Sempre que aplicável a dados não sensíveis de exibição ou catálogo (como perfil,
avatar, menu, resumos da Home, tema, preferências locais e notas), adote o
ObjectBox como fonte única de verdade (SSOT, fluxo `API → ObjectBox → UI`):
as requisições atualizam primeiro o banco interno (isolado por `environment`,
`baseUrl`, `userId` e, quando traduzido pela API, `language`) e as telas/ViewModels
consomem do banco interno, garantindo abertura e navegação offline. Exceções
estritamente online (como sessões ativas e escritas) mantêm consulta direta à API
com feedback amigável offline sem encerrar a sessão. Limpe caches e preferências da conta no
ObjectBox em `logout` (mesmo offline), troca de conta e `401 SESSION_REVOKED`.
Preserve as notas autorais locais da AFT-26, isoladas por conta e inacessíveis
fora da sessão correspondente. Ao trocar o idioma, mantenha as traduções já
sincronizadas. Invalide permissões em todas as traduções afetadas na camada Data.

Restaure localmente apenas registros elegíveis do armazenamento seguro e respeite
o bloqueio biométrico. Compartilhe a renovação entre chamadas concorrentes.
Restaure o refresh de uso único somente com evidência de falha anterior ao envio.
Repita no máximo uma leitura GET com o acesso sucessor. Escritas exigem ação
explícita do usuário. Persista apenas os campos de exibição permitidos pelo
modelo, incluindo uma lista por recurso e versão para os resumos da Home.

## 8. Qualidade e testes

A referência homologada é Flutter **3.47.6** e Dart **3.13.5**. Confira o SDK
antes de resolver dependências. Preserve `pubspec.lock`. Se o SDK divergir,
evite comandos que possam reescrever o lockfile e relate a limitação. Trate
atualizações de toolchain em atividade própria.

Para alterações de código, execute os testes do escopo e as regressões aplicáveis
no SDK aprovado. O [script de qualidade](scripts/quality_flutter.sh) executa
os comandos abaixo após conferir as versões.

```bash
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test tool
dart run tool/configure_app.dart --check
dart run tool/check_architecture.dart
bash scripts/check_generated_code.sh
flutter analyze
rm -f -- coverage/lcov.info
flutter test --coverage
dart run tool/check_coverage.dart
```

Na validação, exija o lockfile versionado desde a primeira resolução. Se houver
divergência, investigue a causa. Reserve a resolução sem `--enforce-lockfile`
para atualizações intencionais e autorizadas, com revisão do diff de dependências.

O mesmo script de geração atende macOS, Linux e Windows com Git Bash.
A AFT-3 homologou a geração no macOS, Windows e Woodpecker. Em diretório temporário, o script executa
`flutter pub get --offline --enforce-lockfile` e realiza uma geração limpa de
código. Compara os arquivos de `lib` e `test` com os do checkout local.
Arquivos ausentes, extras ou com conteúdo diferente fazem o gate falhar.

O script compartilhado remove o LCOV anterior e roda a suíte uma vez. O
[verificador](tool/check_coverage.dart) exige um relatório de linhas válido e
ao menos uma linha atingida em cada arquivo de `behavior` (ambiente e tema).
O percentual autoral considera só as linhas informadas de `lib`, excluindo
`*.g.dart`, `*.config.dart` e `*.freezed.dart`. Confira também a lista de
arquivos sem dados. Mesmo 100% no relatório não comprova cobertura integral.
Revise `behavior` e os testes ao adicionar regras de Domain, repositórios,
mapeadores ou ViewModels. A cobertura de ramificações é experimental.
Reserve limites percentuais obrigatórios para uma base representativa de negócio.

Os 44 testes são a referência histórica. Preserve a cobertura de comportamento.
Inclua testes de unidade, widgets, integração e plataformas conforme o risco.
Para novos gates, meça, entenda os findings, corrija problemas reais e defina a
baseline antes de torná-los bloqueantes. Para alterar um gate, demonstre
PASS → FAIL controlado → PASS, remova a falha sintética e preserve a evidência.
Não reduza escopo, thresholds ou amplie suppressions apenas para obter sucesso.

Em entregas documentais, confira fatos, links, privacidade, Markdown e diff.
A CI obrigatória da PR continua aplicável. Distinga resultados locais, evidência
histórica e CI atual.
O workflow de teste inclui o [Gitleaks 8.30.1](scripts/check_secrets.sh)
antes do gate Flutter. Execute `sh scripts/check_secrets.sh` em clone completo.
O gate verifica a árvore e os ancestrais de HEAD, sem diff externo ou textconv.
Exige Git sem erros nem saída em stderr no preflight, diagnósticos informativos,
resumo limpo e contagem positiva no histórico. Commits sem adições podem ficar
fora da contagem. Preserve a confidencialidade da saída temporária e revise
as regras e o formato dos logs ao atualizar o scanner. O workflow também
inclui o [Opengrep 2.1.0](scripts/check_sast.sh) antes do gate Flutter.
Execute `OPENGREP_BIN=<binário> sh scripts/check_sast.sh` com o binário
oficial verificado; a CI baixa o v2.1.0 Linux x86 e confere o SHA-256. O
gate verifica as cinco regras com 11 achados esperados e exemplos seguros.
O [validador Dart](scripts/validate_sast.dart) compara o JSON com os arquivos
Dart versionados em `lib`, `test` e `tool`, excluindo apenas `*.g.dart`,
`*.config.dart` e `*.freezed.dart`. Divergências de escopo, achados, erros
e regras ignoradas bloqueiam a análise. Supressões inline ficam desativadas.
Execute `sh scripts/test_sast.sh` com o mesmo binário para testar falhas e
recuperação. Investigue em privado e não publique relatórios brutos.

A AFT-6 foi homologada no Woodpecker. O workflow também inclui o
[Trivy 0.77.0](scripts/check_trivy.sh) para todo o `pubspec.lock`. Exporte
`TRIVY_BIN` com o caminho do binário oficial verificado e execute
`sh scripts/test_trivy.sh` e `sh scripts/check_trivy.sh`. A CI confere o
SHA-256 do arquivo Linux x86-64. Mantenha a configuração e as exclusões do
scanner isoladas dos filtros locais.

O [validador](scripts/validate_trivy.dart) compara nomes e versões com o
lockfile. HIGH e CRITICAL exigem correspondência exata de identificador,
pacote, versão e severidade na [baseline](security/trivy-baseline.json).
Documente justificativa e data de revisão de cada exceção upstream.
Entradas duplicadas ou obsoletas bloqueiam o gate. MEDIUM, LOW e UNKNOWN
são diagnósticos. Preserve os relatórios em privado.

O gate Trivy da AFT-7 foi homologado no Woodpecker. A execução #26 passou,
a #27 bloqueou dois achados HIGH na contraprova e a #28 passou após a
restauração do lockfile. A avaliação da imagem de CI foi concluída. A AFT-19
trata da atualização e do hardening da imagem. Mantenha os achados da imagem
fora da baseline Dart.

A AFT-8 mantém jscpd e Android Lint como diagnósticos locais, fora da CI.
Use Python 3 para validar os relatórios. Execute `bash scripts/check_duplication.sh`
e `bash scripts/check_android_lint.sh` e as regressões `bash scripts/test_duplication.sh`
e `bash scripts/test_android_lint.sh`. O jscpd mede apenas Dart autoral em
`lib`, `test` e `tool`. O Lint cobre `productionDebug`. PASS confirma a medição
mesmo com achados. SKIP indica ausência de medição. Falhas do Gradle e relatórios
inválidos devem falhar. Para promover regras a bloqueantes, revise a baseline,
a classificação dos achados e a justificativa. E2E e releases seguem planejados.

## 9. Segurança e credenciais

Use a identidade técnica delegada de menor privilégio, sem administração. Antes
de escritas via REST, confirme a origem HTTPS com TLS verificado, `/user` (login
esperado e `is_admin` falso), repositório exato e permissões necessárias, sem
privilégio administrativo no repositório. Use PAT de escopo mínimo em armazenamento
seguro do sistema conforme a Wiki; não encaminhe credenciais a outros destinos.

Para SSH, use chaves independentes por dispositivo, confira a host key e a conta
autenticada, preserve `IdentitiesOnly yes` e `ForwardAgent no`. Não copie chaves
entre dispositivos nem desabilite a verificação de host. Se faltar acesso,
interrompa a operação autenticada sem recorrer à conta pessoal administrativa.
Acesso a executores exige autorização específica, supervisão e autenticação
interativa protegida quando aplicável.

Não exponha segredos em argumentos, URLs, logs, mensagens, arquivos versionados,
configuração Git, assets, defines ou telemetria. Isole as credenciais de assinatura
e publicação dos jobs de PR. Mantenha detalhes operacionais privados, topologia, caminhos
locais e identificadores de credenciais fora da documentação pública. Não copie
segredos para a Wiki. Preserve configurações de infraestrutura já homologadas;
mudanças nesses arquivos exigem escopo próprio e autorização.

## 10. Commits, pushes e PRs

- Confira `git status --short`, `git diff` e `git diff --check`. Revise por inteiro
  os arquivos novos. Para commit autorizado, selecione caminhos explicitamente
  e confira `git diff --cached` e `git diff --cached --check`.
- Separe commits por intenção e inclua a chave real, por exemplo
  `docs(AFT-17): document Flutter development governance`. Preserve o histórico.
  Não faça push direto na `main`, force push ou bypass de proteções.
- Após push autorizado, compare o SHA local e remoto. Procure PR existente.
  Confirme base `main`, branch e SHA de origem. Inclua a chave AFT, vínculo da
  issue, objetivo, critérios, evidências e limitações. Não use `Closes` ou
  `Fixes` apenas para provocar uma transição no Kaneo.

## 11. Revisão independente e homologação

Antes do merge, confira o SHA final, a base atualizada, todos os checks exigidos
e o check obrigatório
`ci/woodpecker/pr/test` no Gitea e na execução real do Woodpecker para o mesmo
SHA, evento e tentativa. Não contorne falhas ou revisões rejeitadas.

A revisão preliminar pode avaliar arquivos locais expressamente autorizados;
não a confunda com a auditoria independente formal da PR. Para essa auditoria,
exporte apenas a revisão commitada e autorizada, identificada pelo SHA completo.
Identifique base, head, PR, diff integral, manifesto, issue, comentários e checks. Quando autorizado a exportar, use `git archive`, diff
binário com índice completo e hashes SHA-256. Inspecione e saneie o material
antes de compartilhá-lo. Preserve alterações locais fora da entrega.

Mesmo com CI verde, confronte requisitos, segurança e regressões. Classifique os
achados e registre contraprovas reproduzíveis antes e depois da correção ou
explique o limite da reprodução. Vincule cada correção ao teste correspondente.
Após novo push, revise o novo SHA e revalide os checks e a aprovação.

Mantenha as proteções também para administradores, bloqueie PRs desatualizadas
e descarte aprovações obsoletas. Reserve as tags `v*` ao responsável.
A aprovação humana obrigatória (uma aprovação do responsável, de PR de outro
autor) e o merge cabem exclusivamente ao responsável. Confirme a revisão
independente e a aprovação humana válidas para o SHA final. Nunca aprove a própria PR. Alterações de proteção, tags, releases e implantação
dependem de decisão humana e autorização específica.

## 12. Pós-merge e encerramento documental

Confirme o merge, o SHA da `main`, a integração da revisão aprovada, a CI de push,
a issue e o Kaneo separadamente. Sincronize a cópia local limpa por avanço direto
quando autorizado. Informe o que mudou, verificações executadas e pendências.

Atualize a Wiki somente com autorização. Preserve no Histórico decisões, falhas,
contraprovas, correções e limitações. Mantenha Home na última fase concluída,
Roadmap em ordem de execução e Base e Metodologia coerentes com a entrega.
Registre os tempos observados de desenvolvimento, revisão, contabilizado, pausa,
estado final intermediário e Cycle Time nos campos da Wiki. Consulte as métricas
por canal de leitura autorizado, quando disponíveis. Não estime horas humanas,
converta ausência de dados em zero, administre o Time Tracker ou manipule estados
para fabricar métricas. As métricas não são gate de merge. Distinga encerramento
da tarefa, conclusão da fase e pendências documentais.

Revise inventário, links, diff e preservação do conteúdo. Verifique SHA, árvore,
bytes publicados e renderização antes de sincronizar cópias de continuidade.
Mantenha a Wiki separada do repositório público.
