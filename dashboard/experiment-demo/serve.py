"""Local web server for the experiment. Reachable from this computer only."""
import http.server, os, sys, webbrowser

class Handler(http.server.SimpleHTTPRequestHandler):
    # Windows sometimes reports .js as plain text, which stops browsers from running it
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map,
                      ".js": "text/javascript", ".mjs": "text/javascript", ".css": "text/css"}
    def log_message(self, *args): pass

os.chdir(os.path.dirname(os.path.abspath(__file__)))
first = int(sys.argv[1]) if len(sys.argv) > 1 else 3850
for port in range(first, first + 20):
    try:
        server = http.server.ThreadingHTTPServer(("127.0.0.1", port), Handler)
        break
    except OSError:
        continue
else:
    sys.exit("No free port found.")
url = f"http://127.0.0.1:{port}/"
print(f"Choose one task: {url}tasks.html\nFull study: {url}\nResearcher menu: {url}?dev=1\nKeep this window open. Close it to stop.", flush=True)
if "--no-browser" not in sys.argv:
    webbrowser.open(url + "tasks.html")
try:
    server.serve_forever()
except KeyboardInterrupt:
    pass
