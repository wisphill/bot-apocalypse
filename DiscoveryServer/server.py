#!/usr/bin/env python3
"""Ephemeral IPv4 peer directory for PeerPal. Python 3, standard library."""
import argparse
import json
import random
import re
import threading
import time
import uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

CHARACTERS = ("Fern", "Ember", "Indigo", "Sunny", "Popcat")
peers = {}
lock = threading.Lock()


class Directory(BaseHTTPRequestHandler):
    def do_POST(self):
        if self.path != "/v2/peers":
            return self.send_error(404)
        try:
            self.connection.settimeout(5)
            length = int(self.headers["Content-Length"])
            if not 0 < length <= 1024:
                raise ValueError()
            data = json.loads(self.rfile.read(length))
            room, port = data["room"], data["port"]
            token = str(uuid.UUID(data["token"]))
            choice = data.get("character")
            if not (re.fullmatch("[0-9a-f]{64}", room) and type(port) is int
                    and 0 < port < 65536 and (choice is None or choice in CHARACTERS)):
                raise ValueError()
        except (KeyError, ValueError, TypeError, AttributeError, OSError):
            return self.send_error(400)
        now = time.monotonic()
        with lock:
            for key in [k for k, (_, expiry) in peers.items() if expiry <= now]:
                del peers[key]
            key = (room, token)
            if key in peers:
                member = peers[key][0]
                if choice and data.get("member") == member["id"]:
                    member["character"] = choice
            else:
                used = {p["character"] for (r, _), (p, _) in peers.items() if r == room}
                available = [c for c in CHARACTERS if c not in used]
                member = {"id": str(uuid.uuid4()).upper(),
                          "character": random.choice(available or CHARACTERS)}
            member.update(host=self.client_address[0], port=port)
            peers[key] = (member, now + 35)
            result = {"member": member.copy(),
                      "peers": [p.copy() for k, (p, _) in peers.items() if k[0] == room and k != key]}
        payload = json.dumps(result).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    def log_message(self, *_):
        pass


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--host", default="0.0.0.0")
    parser.add_argument("--port", type=int, default=8731)
    args = parser.parse_args()
    server = ThreadingHTTPServer((args.host, args.port), Directory)
    print(f"PeerPal directory listening on {args.host}:{server.server_port}", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()
