# Como mexer neste site

Estas não são preferências de estilo. Cada regra abaixo está aqui porque
quebrá-la custou alguma coisa, e o custo está escrito junto. Uma mudança que
quebra uma delas é recusada por melhor que seja o resto.

## As regras

**1. O domínio não conhece tela, arquivo nem rede.**
`lib/domain/` é Dart puro. A seta aponta para um lado só: `ui/` e `data/`
importam `domain/`, nunca o contrário. É o que mantém a conta de "está
aberto" testável sem abrir tela nenhuma.

**2. O instante chega por parâmetro.**
Nenhuma conta de horário chama `DateTime.now()` por dentro. Sem isso não dá
para testar a meia-noite de um sábado sem esperar o sábado — e é justamente
a meia-noite que quebra esse tipo de app.

**3. Verde não é prova.**
`✓ All tests passed` diz que o teste passou, não que o site funciona. Antes
de abrir PR, **olhe a tela**: `./tool/servir.sh --build`. Um teste que só
passa porque procura o texto errado é pior que um teste ausente.

**4. Antes de confiar num teste novo, quebre o código e veja o teste ficar
vermelho.**
Dois testes deste repo já passaram contra código quebrado. A sabotagem leva
um minuto e é a única coisa que separa um teste de um enfeite.

**5. Um comentário registra a cicatriz, não a intenção.**
`// soma os minutos` não ajuda ninguém. `// o fim fica esticado porque a
comparação precisa valer depois da meia-noite` evita que a próxima pessoa
"simplifique" de volta para o bug. Escreva o que quebrou antes.

**6. Construído e sem quem chame é dívida, não progresso.**
Antes de dizer que algo está pronto, procure quem usa cada função pública
que você criou. Um botão que nada aciona passa em todos os testes.

**7. Nada de nota, nome ou endereço inventado de estabelecimento real.**
Os lugares de exemplo são fictícios e levam o selo EXEMPLO. Inventar uma
avaliação de um comércio que existe prejudica gente de verdade.

**8. Toda decisão de layout começa pela tela larga.**
O produto é um site. O quadro de iPhone em `tool/servir.sh` é instrumento de
teste, não o alvo — tratá-lo como alvo rendeu uma coluna de 680px perdida no
meio de um monitor, e três dias de retrabalho.

## Antes de abrir o PR

```bash
export PATH="$HOME/development/flutter/bin:$PATH"
flutter analyze
flutter test
./tool/servir.sh --build     # e olhe a tela
```

Se mexeu em layout, regere os retratos: `./tool/gerar_retratos.sh`.
Se mexeu no que o README afirma, `test/readme_test.dart` avisa.

O PR deve ser **pequeno** — até ~300 linhas. Terminar pequeno vence começar
grande, e um PR que ninguém consegue revisar não é revisado, é aprovado.

No review você vai ser perguntado **contra qual das 8 regras você conferiu**.
