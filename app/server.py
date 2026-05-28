from http.server import BaseHTTPRequestHandler, HTTPServer
import os, json

__build_marker__ = "2025-09-29"

class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        body = {
            "ok": True,
            "path": self.path,
            "app_message": os.getenv("APP_MESSAGE", ""),
        }
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(json.dumps(body).encode())

if __name__ == "__main__":
    port = int(os.getenv("PORT", "8080"))
    HTTPServer(("0.0.0.0", port), Handler).serve_forever()
