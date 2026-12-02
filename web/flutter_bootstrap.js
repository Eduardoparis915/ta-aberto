// Como o site carrega o motor gráfico.
//
// Por padrão o Flutter busca o CanvasKit em `gstatic.com`, e os ~6MB que ele
// coloca em `build/web/canvaskit/` ficam lá sem nunca serem usados. Isso
// amarra o site a um domínio de terceiro: onde ele estiver bloqueado — uma
// rede corporativa, um visualizador com CSP fechada — a página abre branca,
// sem erro visível.
//
// Aqui o motor vem do próprio site. Era um remendo aplicado depois do build
// por tool/servir.sh; sendo parte do build, vale também para o CI e para o
// que for publicado.
{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load({
  config: {
    canvasKitBaseUrl: 'canvaskit/',
    canvasKitVariant: 'full',
  },
});
