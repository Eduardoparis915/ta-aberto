"""Servidor do preview: sem cache, e com volta para a página.

Duas coisas que o `http.server` padrão não faz e o site precisa:

1. **Sem cache.** Ele responde 304 para o que o navegador já tem, e o
   Flutter ainda instala um service worker que serve tudo do cache. Juntos,
   fazem o quadro mostrar o build anterior para sempre.
2. **Volta para a página.** Com endereços de verdade (`/palmas-pr`), um
   recarregar pede esse caminho ao servidor, que não tem arquivo nenhum
   ali. Sem devolver o `index.html`, a URL fica bonita e quebrada —
   funciona ao navegar e dá 404 ao recarregar ou ao colar o link.
"""
import os
import sys
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer


class SemCache(SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header('Cache-Control', 'no-store, no-cache, must-revalidate')
        self.send_header('Pragma', 'no-cache')
        self.send_header('Expires', '0')
        super().end_headers()

    def send_header(self, keyword, value):
        # O 304 vem do If-Modified-Since; sem Last-Modified ele não acontece.
        if keyword == 'Last-Modified':
            return
        super().send_header(keyword, value)

    def send_head(self):
        # Um caminho sem extensão e sem arquivo é uma rota do site, não um
        # arquivo perdido: devolve a página e deixa o roteador decidir.
        caminho = self.translate_path(self.path)
        if not os.path.exists(caminho) and not os.path.splitext(self.path)[1]:
            self.path = '/index.html'
        return super().send_head()

    def log_message(self, *args):
        pass


if __name__ == '__main__':
    porta = int(sys.argv[1]) if len(sys.argv) > 1 else 842
    ThreadingHTTPServer(('127.0.0.1', porta), SemCache).serve_forever()
