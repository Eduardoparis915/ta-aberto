# Ta Aberto?

Responde uma pergunta so: **o que esta aberto agora na minha cidade.**
Mostra tambem o horario da semana e as avaliacoes.

Flutter, sem servidor e sem conta. Tudo mora no aparelho.

## Como rodar

| Tarefa | Comando |
|---|---|
| Rodar no Chrome | `flutter run -d chrome` |
| Testes | `flutter test` |
| Analise estatica | `flutter analyze` |
| Build web | `flutter build web --release` |
| Retratos de tela | `./tool/gerar_retratos.sh` |
| Ver num iPhone | `./tool/servir.sh --build` |

O Flutter nao esta no PATH por padrao:
`export PATH="$HOME/development/flutter/bin:$PATH"`

## A versao do Flutter e fixa, e nao por capricho

**Flutter 3.38.10 / Dart 3.10.9.** Esta maquina roda macOS 12.7.6 e a VM do
Dart exige macOS 14 a partir do Dart 3.11. Versoes mais novas baixam e
descompactam sem reclamar, e so entao **todo** comando morre com
`VM initialization failed: Current Mac OS X version 12.0 is lower than
minimum supported version 14.0`.

Para testar se uma versao roda aqui, **execute um programa** (`dart hello.dart`).
`dart --version` imprime a versao sem inicializar a VM, entao passa mesmo
quando a VM nao funciona — foi assim que uma busca binaria apontou a versao
errada e custou um download de 2GB a toa. Sonde com o SDK do Dart isolado
(~230MB) antes de baixar um Flutter (~2GB).

iOS esta bloqueado nesta maquina: o Xcode que o Flutter atual pede exige
macOS 13+. Android precisa do SDK instalado (~10GB). Web via Chrome funciona.

## Ver num iPhone, dentro do Orca

`./tool/servir.sh --build` compila, serve e abre o app dentro de um quadro de
iPhone 14 (390×844 reais) **como aba do próprio Orca**, ao lado do terminal —
não numa janela do Chrome.

- A aba é criada por `orca tab create --url ...`. O Orca é o terminal desta
  máquina (`TERM_PROGRAM=Orca`) e traz um navegador embutido com uma CLI para
  agentes: `orca agent-context --json` lista os 242 comandos, e
  `orca screenshot` devolve um PNG da aba — é assim que dá para conferir o
  resultado sem pedir para alguém olhar a tela.
- **O quadro se recarrega sozinho.** `servir.sh` grava `build/web/carimbo.txt`
  a cada build e a página consulta esse arquivo a cada 2s. Rode o script uma
  vez por sessão; depois basta `flutter build web` para a tela atualizar.
- Troca de aparelho (14, 14 Pro, Pro Max, SE) e força claro/escuro. O tema vem
  por `?tema=claro|escuro`, lido em `themeModeFromUrl()`; sem o parâmetro vale
  a preferência do sistema.
- O servidor sobe com `nohup ... & disown`. Sem isso fica preso como processo
  filho e quem chamou o script nunca vê o script terminar.

### Duas armadilhas que custaram caro

- **O Flutter busca o CanvasKit em `gstatic.com`, não na pasta do build.** Os
  ~20MB de `build/web/canvaskit/` ficam lá sem nunca serem usados. Funciona
  enquanto houver internet e o domínio não for bloqueado — e falha com tela
  branca onde for. `servir.sh` reescreve a chamada do loader para
  `canvasKitBaseUrl:"canvaskit/"`, que também deixa o preview funcionar
  offline. Para descobrir isso, sirva com log (`python3 -m http.server`
  registra cada pedido) e veja o que o app realmente busca.
- **`el.hidden` não esconde quem tem `display` declarado na classe.** A regra
  do user-agent para `[hidden]` perde para `.carregando { display: grid }`, e
  a tarja de "carregando" fica por cima do app para sempre — parece que o app
  não subiu, quando ele está renderizando atrás. `tool/preview.html` declara
  `[hidden] { display: none !important }`.

## Ver a tela, em vez de imaginar

`test/golden_test.dart` renderiza a lista (claro, escuro, celular, desktop) e
o detalhe em PNG, dentro de `test/goldens/`. É o jeito de olhar o resultado
sem abrir navegador — e de descobrir, por exemplo, que o app inteiro estava
sem acento.

- **`SeedData.load()` só pode ser chamado uma vez por arquivo de teste.**
  Ela lê `assets/places.json` pelo `rootBundle`, e a segunda chamada no mesmo
  arquivo **nunca retorna** — o teste trava até o timeout, sem mensagem. Era
  isto que fazia o segundo retrato de tela pendurar a suíte; duas hipóteses
  antes desta (conflito entre `setSurfaceSize` e `devicePixelRatio`, e depois
  só `view.physicalSize`) estavam erradas. Guarde o resultado numa variável e
  reuse: `seedCache ??= await SeedData.load()`. Com isso os cinco retratos
  saem numa chamada só, em ~6s.
- **`find.byType` compara o tipo exato, e `FilledButton.icon` devolve uma
  subclasse.** `find.byType(FilledButton)` acha zero widgets quando o botão
  foi criado pelo construtor `.icon`, porque o tipo em árvore é
  `_FilledButtonWithIcon`. Use
  `find.byWidgetPredicate((w) => w is FilledButton)`.
- **Um teste que muda o tamanho da janela usa `setUpAll` para fixá-la no
  maior tamanho** e recorta cada caso com `SizedBox` + `MediaQuery`
  (`test/layout_site_test.dart`). Mexer em `view.physicalSize` dentro de cada
  teste espalha as coordenadas medidas.
- **Eles comparam pixel a pixel**, então dependem da máquina. Ficam sob a tag
  `golden` e o gate do dia a dia roda `flutter test --exclude-tags golden`.
- **Um retrato que nunca falha não serve.** Troque uma cor em `theme.dart`,
  rode sem `--update-goldens` e veja ficar vermelho antes de confiar nele.

## Os endereços do site

`/palmas-pr` é a cidade, `/palmas-pr/bar-do-tatu` é um lugar,
`/palmas-pr/bar-do-tatu/editar` abre ele para corrigir. Com isso o botão
voltar do navegador funciona, um lugar pode ser mandado por mensagem e
recarregar a página cai onde a pessoa estava.

- **A URL manda na cidade escolhida.** Entrar num endereço de outra cidade
  troca a cidade do app, nunca o contrário. Duas fontes de verdade para a
  mesma escolha discordariam na primeira vez que alguém colasse um link.
- **A mesma função monta o link e lê o link.** `segmentoDoLugar` e
  `lugarPorSegmento` vivem em `domain/rotas.dart`, puras, e há um teste de
  ida e volta sobre todos os nomes difíceis: todo link que o site escreve é
  um link que o site sabe abrir.
- **O nome vira endereço, mas nem sempre dá.** Cai no id quando dois lugares
  da cidade têm o mesmo nome (abrir "um deles" seria escolher no escuro),
  quando o nome vira um segmento reservado (`Novo` roubaria `/cidade/novo`,
  a tela de cadastro) ou quando não sobra letra nenhuma. `segmentosReservados`
  fecha um lado e a ordem das rotas no `GoRouter` fecha o outro.
- **O id continua abrindo depois de um rename.** A resolução tenta o id
  primeiro: um link guardado por alguém não morre porque o dono corrigiu o
  nome do bar.
- **`usePathUrlStrategy()` exige o servidor devolvendo a página.** Sem isso a
  URL fica bonita e quebrada: funciona ao navegar e dá 404 ao recarregar ou
  ao colar. `tool/servidor.py` devolve `index.html` para qualquer caminho sem
  extensão que não seja um arquivo.
- **O `GoRouter` é criado uma vez, no `initState`.** Recriá-lo a cada build
  joga a pessoa de volta para a primeira página a cada mudança de estado.

## Decisoes de registro

- **O dominio nao conhece tela, arquivo nem rede.** `lib/domain/` e Dart puro.
  A seta aponta para um lado so: `ui/` e `data/` importam `domain/`, nunca o
  contrario.
- **O instante chega por parametro.** Nenhuma conta de horario chama
  `DateTime.now()` por dentro. E o que permite testar a meia-noite de um
  sabado sem esperar o sabado.
- **O fim de um turno e guardado esticado.** Um bar que abre 18:00 e fecha
  02:00 tem `end = 1560`, nao `120`. Assim `start <= agora < end` continua
  valendo depois da meia-noite, em vez de exigir um caso especial em cada
  lugar que le um horario. Ver `TimeRange.parse`.
- **A madrugada pertence ao turno de ontem.** `_closingTimeAt` olha o dia
  anterior depois de olhar hoje. Sem isso, 1h de domingo le o domingo — quase
  sempre vazio — e o bar aberto desde sabado as 18h aparece fechado. Ha dois
  testes so para esse caso; desligue a linha `if (!shift.crossesMidnight)` e
  veja os dois ficarem vermelhos antes de confiar neles.
- **A media e `SUM / COUNT`, nunca um campo.** Um total gravado e uma segunda
  versao da verdade, que pode passar a discordar das avaliacoes que o
  produziram. Ver `RatingSummary.of`.
- **O app nao traz nota de fabrica.** Nenhuma avaliacao vem pronta. Inventar
  nota de um estabelecimento real prejudica gente de verdade, e um numero
  falso responde pior que "ainda sem avaliacoes".
- **Os lugares de exemplo sao inventados e dizem isso.** Vem com
  `exemplo: true`, levam o selo EXEMPLO na tela e podem ser apagados de uma
  vez pelo menu. Editar um pelo formulario tira a marca: passou por uma
  pessoa, virou dado conferido.
- **Toda leitura do armazenamento esta num try/catch.** `LocalStore` devolve
  vazio no erro, nunca excecao. Este codigo le o que uma versao anterior do
  app gravou e roda em navegador com dados de site bloqueados — se estourar,
  o app nao abre e a pessoa perde ate os exemplos.
- **Um registro em que nao da para confiar vira `null`, nao um objeto meio
  montado.** `Place.fromJson` e `Review.fromJson` descartam; `OpeningHours`
  descarta o turno torto e **mantem** o resto do dia. Perder a padaria inteira
  porque uma linha saiu errada e pior do que perder a linha.
- **O relogio mora no `ClockTicker`, nao no `AppState`.** Um timer so faz
  sentido enquanto existe tela para avisar. Como efeito util, um estado
  montado em teste nao sai disparando timer — foi o que fez os 8 primeiros
  testes de widget falharem com "A Timer is still pending".

## Gotchas

- **Todo `TextStyle` criado do zero precisa de `fontFamily: 'Roboto'`.** Sem
  ele o texto cai na fonte padrão da plataforma, que nos retratos de tela é a
  fonte de teste — e o título da AppBar e o rótulo dos botões saem como
  retângulos pretos. Vale para `titleTextStyle`, `chipTheme.labelStyle` e o
  `textStyle` dos botões.
- **O Material 3 tinta toda superfície com a cor semente.** Com um verde, a
  tela inteira ficava esverdeada e o cartão sumia no fundo. `AppTheme` fixa um
  fundo neutro e deixa a cor para o que precisa ser visto: o estado de aberto
  e o tipo do lugar.
- **Toda página usa `BarraDoSite`, e nenhuma começa pela tela estreita.**
  A lista, a página de um lugar e o cadastro têm o mesmo cabeçalho (voltar e
  nome do site) e passam a duas colunas a partir de 920px. Uma página interna
  sem cabeçalho tira a pessoa do site: chega com dois ícones soltos num canto
  e nada dizendo onde ela está.
- **Um botão de ponta a ponta num monitor lê como rodapé.** O "Cadastrar
  lugar" ficava numa faixa da largura da janela. Em coluna única ele continua
  fixo embaixo, ao alcance do polegar; na tela larga acompanha o formulário.
- **A lista vem em dois grupos, "ABERTOS AGORA" e "FECHADOS".** Quinze
  cartões iguais em fila obrigam a ler o selo de cada um para responder a
  pergunta que dá nome ao app. O contador vive no título do grupo, onde
  responde alguma coisa, e não solto no topo.
- **O título fica dentro da coluna centralizada, não numa `AppBar`.** Numa
  janela larga a AppBar prende o título na borda esquerda enquanto a lista
  está no meio, e os dois parecem de telas diferentes.
- **Um lugar de 24 horas não pode dizer "aberto até às 00:00".** É verdade no
  relógio e mentira na prática — lê-se como "vai fechar" justamente no lugar
  que não fecha. `OpenStatus.allDay` existe só para isso.

- **`library;` vem antes dos imports.** Um comentario de documentacao de
  arquivo seguido de `library;` depois de um `import` e erro de compilacao:
  *The library directive must appear before all other directives.*
- **A lista e limitada a 720px de largura.** O alvo e navegador, e uma lista
  esticada por um monitor inteiro fica ilegivel.
- **Cor nunca vai sozinha.** O selo de aberto/fechado traz icone e palavra;
  quem nao distingue verde de vermelho le o texto.
- **Texto em português leva acento.** O app nasceu inteiro sem — "Ta Aberto?",
  "So abertos agora", "Ainda sem avaliacoes" — e lia como software quebrado
  antes de qualquer discussão de layout. Os testes de widget comparam o texto
  exato, então acentuar é mexer em `lib/` e em `test/` junto.
- **Construido e nunca chamado e o erro barato de achar.** Antes de dizer que
  algo esta pronto, procure cada funcao publica de repositorio que nenhum
  codigo de `lib/` invoca. Nesta primeira leva havia quatro
  (`visibleExampleCount`, `summaryFor`, `Place.copyWith`, `weekdayShort`) e os
  testes estavam todos verdes.

## O que falta

- Cadastrar **cidade** nova pelo app (hoje sao tres fixas no JSON).
- Os lugares reais de Palmas-PR. O OpenStreetMap tem **4** estabelecimentos de
  comida no municipio inteiro e **nenhum** com horario — nao ha base aberta
  para puxar, tem que ser cadastrado a mao.
- Exportar/importar os lugares cadastrados, para nao viverem so num navegador.
