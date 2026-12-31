"""Server de probă pentru descărcare: fișiere adevărate, dar cu internet care se poartă rău.

server_date.py <folder> <port> [--rata octeți/s] [--pica procent] [--strica bucata]
  --pica 50     după 50% din octeții bucăților închide toate conexiunile, la mijlocul fișierului
  --strica 003  trimite bucata „.003” cu octeți schimbați
Fiecare cerere se scrie pe ieșire: ce s-a cerut, câți octeți au plecat. Așa se vede și că aplicația nu trimite altceva.
"""
import argparse, http.server, os, threading, time
a = argparse.ArgumentParser(); a.add_argument("folder"); a.add_argument("port", type=int); a.add_argument("--rata", type=float, default=0); a.add_argument("--pica", type=float); a.add_argument("--strica"); a = a.parse_args()
bucati = [f for f in os.listdir(a.folder) if f.rsplit(".", 1)[-1].isdigit()]; total = sum(os.path.getsize(os.path.join(a.folder, f)) for f in bucati)
trimis = 0; lacat = threading.Lock()
class S(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    def do_GET(self):
        global trimis
        n = os.path.basename(self.path.split("?")[0]); f = os.path.join(a.folder, n)
        if not os.path.isfile(f): self.send_response(404); self.send_header("Content-Length", "0"); self.end_headers(); return print("404", self.path, flush=True)
        d = open(f, "rb").read(); de = 0; r = self.headers.get("Range")
        if a.strica and n.endswith("." + a.strica): d = bytes([d[0] ^ 255]) + d[1:]
        if r and r.startswith("bytes="): de = int(r[6:].split("-")[0]); self.send_response(206); self.send_header("Content-Range", f"bytes {de}-{len(d)-1}/{len(d)}")
        else: self.send_response(200)
        self.send_header("Content-Length", str(len(d) - de)); self.send_header("Accept-Ranges", "bytes"); self.send_header("ETag", f'"{n}-{len(d)}"'); self.end_headers()
        plecat = 0; bucata = n in bucati
        for i in range(de, len(d), 65536):
            x = d[i:i + 65536]
            with lacat:
                if bucata and a.pica is not None and trimis + len(x) > total * a.pica / 100:
                    print("PICĂ la", trimis, "din", total, n, flush=True); self.close_connection = True; self.connection.shutdown(2); return
                if bucata: trimis += len(x)
            try: self.wfile.write(x)
            except OSError: return print("întrerupt de aplicație", n, plecat, flush=True)
            plecat += len(x)
            if a.rata and bucata: time.sleep(len(x) / a.rata)
        print("GET", n, plecat, "antete:", ",".join(sorted(k.lower() for k in self.headers)), flush=True)
    def log_message(self, *x): pass
http.server.ThreadingHTTPServer(("0.0.0.0", a.port), S).serve_forever()
