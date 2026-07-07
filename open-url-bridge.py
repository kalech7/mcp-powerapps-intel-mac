from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import parse_qs, urlparse
import subprocess


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if urlparse(self.path).path == "/health":
            self.send_response(204)
            self.end_headers()
            return

        url = parse_qs(urlparse(self.path).query).get("url", [""])[0]
        if not url:
            self.send_response(400)
            self.end_headers()
            return

        subprocess.Popen(["/usr/bin/open", url])
        self.send_response(204)
        self.end_headers()

    def log_message(self, format, *args):
        return


HTTPServer(("0.0.0.0", 8765), Handler).serve_forever()
