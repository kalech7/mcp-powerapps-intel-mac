from http.server import BaseHTTPRequestHandler, HTTPServer
import subprocess
import time


CONTAINER_NAME = "canvas-authoring-mcp-active"


class Handler(BaseHTTPRequestHandler):
    def _read_request(self):
        body_length = int(self.headers.get("content-length", "0") or "0")
        body = self.rfile.read(body_length) if body_length else b""

        request_line = f"{self.command} {self.path} {self.request_version}\r\n".encode()
        headers = b"".join(
            f"{key}: {value}\r\n".encode()
            for key, value in self.headers.items()
            if key.lower() != "host"
        )
        return request_line + b"Host: localhost:1234\r\n" + headers + b"\r\n" + body

    def _relay(self):
        request = self._read_request()
        last_error = b""

        targets = ("TCP6:[::1]:1234", "TCP:127.0.0.1:1234")
        for _ in range(90):
            for target in targets:
                proc = subprocess.Popen(
                    [
                        "docker",
                        "exec",
                        "-i",
                        CONTAINER_NAME,
                        "socat",
                        "-",
                        target,
                    ],
                    stdin=subprocess.PIPE,
                    stdout=subprocess.PIPE,
                    stderr=subprocess.PIPE,
                )
                response, error = proc.communicate(request, timeout=10)
                if proc.returncode == 0 and response:
                    self.connection.sendall(response)
                    return

                last_error = error
            time.sleep(1)

        self.send_response(502)
        self.end_headers()
        self.wfile.write(b"Canvas MCP callback bridge could not reach the container listener.\n")
        if last_error:
            self.wfile.write(last_error)

    def do_GET(self):
        if self.path == "/health":
            self.send_response(204)
            self.end_headers()
            return
        self._relay()

    def do_POST(self):
        self._relay()

    def log_message(self, format, *args):
        return


HTTPServer(("127.0.0.1", 1234), Handler).serve_forever()
