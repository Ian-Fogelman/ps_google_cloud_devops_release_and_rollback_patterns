"""Globomantics Checkout API for the Module 1 demo. Standard library only.

The version comes from the APP_VERSION environment variable, which the
Dockerfile sets at build time, so v1 and v2 are separate images.
"""
import os
from http.server import BaseHTTPRequestHandler, HTTPServer

VERSION = os.environ.get("APP_VERSION", "v1")


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        body = f"Globomantics Checkout API {VERSION}"
        self.send_response(200)
        self.send_header("Content-Type", "text/plain")
        self.end_headers()
        self.wfile.write(body.encode())

    def log_message(self, *args):
        pass  # Keep the request loop from flooding the logs.


HTTPServer(("", int(os.environ.get("PORT", "8080"))), Handler).serve_forever()
