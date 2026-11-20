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

- **`library;` vem antes dos imports.** Um comentario de documentacao de
  arquivo seguido de `library;` depois de um `import` e erro de compilacao:
  *The library directive must appear before all other directives.*
- **A lista e limitada a 720px de largura.** O alvo e navegador, e uma lista
  esticada por um monitor inteiro fica ilegivel.
- **Cor nunca vai sozinha.** O selo de aberto/fechado traz icone e palavra;
  quem nao distingue verde de vermelho le o texto.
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
