"""Servidor do preview, sem cache.

O `http.server` padrão responde 304 para o que o navegador já tem, e o
Flutter ainda instala um service worker que serve tudo do cache. Juntos,
eles fazem o quadro mostrar o build anterior para sempre — que é o
contrário do que um preview existe para fazer.
"""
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

    def log_message(self, *args):
        pass


if __name__ == '__main__':
    porta = int(sys.argv[1]) if len(sys.argv) > 1 else 842
    ThreadingHTTPServer(('127.0.0.1', porta), SemCache).serve_forever()
