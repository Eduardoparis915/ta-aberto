# Tá Aberto?

Em Palmas-PR, o OpenStreetMap tem **quatro** estabelecimentos de comida no
município inteiro, e **nenhum** com horário de funcionamento. O Google sabe
onde eles ficam e quase nunca sabe que horas fecham. Então às 22h de um
sábado a pergunta "o que ainda está aberto?" não tem onde ser respondida —
e é a única pergunta que este site responde.

Escolha a cidade e veja o que está aberto **agora**, quanto falta para
fechar, o horário dos sete dias e as avaliações.

## Para quem é

Quem mora numa cidade pequena, onde a cobertura dos mapas acaba. O dado aqui
é cadastrado por quem mora lá — o site não finge ter cobertura nacional.

## A decisão que sustenta tudo

**O fim de um turno é guardado esticado.** Um bar que abre 18:00 e fecha
02:00 tem `end = 1560` minutos, não `120`.

```dart
TimeRange.parse('18:00-02:00')   // start: 1080, end: 1560
```

Assim a comparação `start <= agora < end` continua valendo depois da
meia-noite, em vez de exigir um caso especial em cada lugar que lê um
horário. E a madrugada de hoje também consulta o turno de ontem: sem isso,
1h de domingo lê o domingo — quase sempre vazio — e o bar aberto desde
sábado às 18h aparece fechado.

Os casos que quebram a implementação ingênua estão em
`test/opening_hours_test.dart`, cada um com o nome do erro que ele evita.

## Como rodar

O Flutter **não** está no PATH por padrão:

```bash
export PATH="$HOME/development/flutter/bin:$PATH"
```

| Tarefa | Comando |
|---|---|
| Rodar no Chrome | `flutter run -d chrome` |
| Testes | `flutter test` |
| Análise estática | `flutter analyze` |
| Build do site | `flutter build web --release --pwa-strategy=none` |
| Ver num iPhone | `./tool/servir.sh --build` |
| Retratos de tela | `./tool/gerar_retratos.sh` |

**A versão do Flutter é 3.38.10, e é exata de propósito.** A VM do Dart
exige macOS 14 a partir do Dart 3.11; nesta máquina (macOS 12) versões mais
novas baixam, descompactam e então falham em todo comando. Para medir se uma
versão roda, **execute um programa** — `dart --version` imprime a versão sem
inicializar a VM e passa mesmo quando a VM não funciona.

## Os endereços

```
/palmas-pr                      a cidade
/palmas-pr/bar-do-tatu          um lugar
/palmas-pr/bar-do-tatu/editar   corrigir esse lugar
/palmas-pr/novo                 cadastrar
/meus-dados                     cópia de segurança
```

A mesma função monta o link e lê o link (`lib/domain/rotas.dart`), e um teste
de ida e volta cobre os nomes difíceis: todo link que o site escreve é um
link que o site sabe abrir.

**Publicar exige devolver `index.html` para qualquer caminho.** Sem essa
regra no servidor, a URL fica bonita e quebrada: navega bem e dá 404 ao
recarregar ou ao colar o link. `tool/servidor.py` faz isso no
desenvolvimento; numa hospedagem procure por "SPA fallback".

## Por dentro

```
lib/domain/   Dart puro: horários, lugares, avaliações, endereços
lib/data/     o que fica guardado no navegador
lib/ui/       as telas
tool/         servir, e gerar os retratos de tela
```

A seta aponta para um lado só: `ui/` e `data/` importam `domain/`, nunca o
contrário. Nenhuma conta de horário chama `DateTime.now()` por dentro — o
instante chega por parâmetro, que é o que permite testar a meia-noite de um
sábado sem esperar o sábado.

## O que ele não faz

- **Não tem cobertura nenhuma fora do que foi cadastrado.** Não existe base
  pronta para puxar; foi essa ausência que originou o site.
- **Não traz nota de fábrica.** Nenhuma avaliação vem pronta: inventar nota
  de estabelecimento real prejudica gente de verdade. Um lugar sem avaliação
  diz "ainda sem avaliações".
- **Os 27 lugares de exemplo são inventados** e levam o selo EXEMPLO na tela.
  Há um item de menu para apagar todos de uma vez.
- **Não tem servidor nem conta.** Tudo mora no navegador de quem usa — e some
  se os dados do site forem limpos. Por isso existe "Meus dados", que copia
  tudo para a área de transferência e restaura de um texto colado.
- **Não valida horário contra a realidade.** Se o cadastro disser que a
  padaria abre às 6h, o site acredita.
- **Não tem busca por proximidade.** Não guarda coordenadas; "ver no mapa"
  manda o endereço escrito para o mapa do aparelho.
- **iOS não compila nesta máquina.** O Xcode que o Flutter atual exige pede
  macOS 13+. Android precisa do SDK instalado; web funciona.
- **Os retratos de tela comparam pixel a pixel** e dependem da máquina que
  renderiza. Ficam fora da CI, sob a tag `golden`.

## Licença

MIT — ver [LICENSE](LICENSE).
