"""One local Town Sandbox registration. Only this process handles OAuth tokens."""
import base64
import fcntl
import hashlib
import json
import os
from pathlib import Path
import re
import secrets
import tempfile
import time
from urllib.error import URLError
import uuid
import webbrowser
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import parse_qs, urlencode, urlsplit
from urllib.request import build_opener, HTTPRedirectHandler, Request
from urllib.error import HTTPError

import jwt

HOME = Path.home() / ".config" / "language-life-sim-town"
AUTH = "https://auth.openai.com"
API = "https://api.openai.com/v1"
PLAN = {"chatgpt.tokens.use.direct", "resource.invoke"}
SCOPES = "openid profile email offline_access resource.invoke chatgpt.tokens.use.direct"
TERMINAL = {"invalid_grant", "invalid_refresh_token", "token_expired", "refresh_token_expired",
            "refresh_token_invalidated", "refresh_token_reused"}


class Problem(Exception):
    pass


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, *args):
        return None


def request(url, data=None, token=None, timeout=20):
    headers = {}
    if token:
        headers["Authorization"] = "Bearer " + token
    if isinstance(data, dict):
        headers["Content-Type"] = "application/json"
        data = json.dumps(data).encode()
    try:
        return build_opener(NoRedirect()).open(Request(url, data, headers), timeout=timeout)
    except HTTPError as exc:
        with exc:
            try:
                payload = json.loads(exc.read(16384))
            except ValueError:
                payload = {}
            err = payload.get("error", {}) if isinstance(payload, dict) else {}
            code = err.get("code") if isinstance(err, dict) else err
            safe = code if re.fullmatch(r"[a-z0-9_]{1,80}", str(code)) else "unknown"
            problem = Problem(f"HTTP {exc.code} {safe}")
            problem.status, problem.code = exc.code, safe
            raise problem from None


def store(name, value):
    with tempfile.NamedTemporaryFile(dir=HOME, mode="w", delete=False) as out:
        json.dump(value, out)
        out.flush()
        os.fsync(out.fileno())
    os.replace(out.name, HOME / name)
    folder = os.open(HOME, os.O_DIRECTORY)
    try:
        os.fsync(folder)
    finally:
        os.close(folder)


class Account:
    def __init__(self):
        HOME.mkdir(mode=0o700, parents=True, exist_ok=True)
        if HOME.is_symlink() or HOME.stat().st_uid != os.getuid() or HOME.stat().st_mode & 0o077:
            raise Problem("unsafe profile directory")
        self.lock = (HOME / "owner.lock").open("a")
        try:
            fcntl.flock(self.lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            self.lock.close()
            raise Problem("Town bridge already running") from None
        self.data = {}
        if (HOME / "account.json").exists():
            self.data = json.loads((HOME / "account.json").read_text())
        else:
            self.save(host="urn:uuid:" + str(uuid.uuid4()), used=0)

    def save(self, **fields):
        merged = self.data | fields
        merged.pop("cap", None)
        store("account.json", merged)
        self.data = merged

    def enabled(self):
        return bool(self.data.get("access") and PLAN <= set(self.data.get("scopes", [])))

    def exchange(self, **fields):
        form = urlencode(dict(fields, client_id=self.data["client"], resource=API)).encode()
        with request(AUTH + "/api/accounts/oauth/token", form) as response:
            result = json.load(response)
        if result["token_type"].lower() != "bearer" or not result["access_token"] or int(result["expires_in"]) <= 0:
            raise Problem("invalid token response")
        return result

    def accept(self, result, **extra):
        scopes = result.get("scope", " ".join(self.data.get("scopes", []))).split()
        self.save(access=result["access_token"], refresh=result.get("refresh_token"),
                  scopes=scopes, expires=time.time() + int(result["expires_in"]),
                  earliest=result.get("earliest_refresh_at"), pending=False, **extra)

    def access(self, renew=False):
        if not self.enabled():
            raise Problem("ChatGPT plan permission required")
        d = self.data
        if d.get("pending"):
            raise Problem("refresh outcome uncertain; reconnect explicitly")
        earliest = float(d.get("earliest") or 0)
        if renew or time.time() >= max(d["expires"] - 300, earliest):
            if not d.get("refresh"):
                raise Problem("offline access required")
            if time.time() < earliest:
                raise Problem("refresh not yet permitted")
            self.save(pending=True)
            try:
                result = self.exchange(grant_type="refresh_token", refresh_token=d["refresh"])
            except Problem as exc:
                if getattr(exc, "code", "") in TERMINAL:
                    self.clear()
                elif getattr(exc, "status", 0) in (400, 429, 503):
                    self.save(pending=False)
                raise
            if not result.get("refresh_token") or result["refresh_token"] == d["refresh"]:
                raise Problem("replacement refresh token missing")
            self.accept(result, rotations=d.get("rotations", 0)+1)
            if not self.enabled() or not self.data.get("refresh"):
                raise Problem("renewal grant incomplete")
        return self.data["access"]

    def clear(self):
        self.save(access=None, refresh=None, identity=None, scopes=[], pending=False)

    def disconnect(self):
        try:
            if self.data.get("refresh"):
                form = urlencode(dict(token=self.data["refresh"], token_type_hint="refresh_token",
                                      client_id=self.data["client"])).encode()
                with request(AUTH + "/api/accounts/oauth/revoke", form) as response:
                    if response.status != 200:
                        raise Problem("remote revocation unconfirmed")
        finally:
            self.clear()

    def catalog(self):
        token = self.access()
        for attempt in range(2):
            try:
                with request(API + "/models", token=token) as response:
                    return {m["slug"]: m["display_name"] for m in json.load(response)["models"]
                            if m.get("visibility") == "list"}
            except (TimeoutError, URLError, Problem) as exc:
                if attempt or getattr(exc, "status", 503) not in (502, 503, 504):
                    raise
                time.sleep(1)

    def login(self):
        state, nonce, verifier = [secrets.token_urlsafe(48) for _ in range(3)]
        callback = {}
        class Callback(BaseHTTPRequestHandler):
            timeout = 5

            def log_message(self, *args):
                pass

            def do_GET(handler):
                uri = urlsplit(handler.path)
                query = parse_qs(uri.query)
                if (handler.headers.get("Host") != host or uri.path != "/auth/callback"
                        or query.get("state") != [state] or any(len(v)!=1 for v in query.values())):
                    handler.send_error(400)
                    return
                callback.update({k:v[0] for k,v in query.items()})
                handler.send_response(200)
                handler.send_header("Content-Type","text/plain; charset=utf-8")
                handler.send_header("Cache-Control","no-store")
                handler.send_header("Referrer-Policy","no-referrer")
                handler.end_headers()
                handler.wfile.write(b"Town Sandbox received the callback. You can close this tab and check the terminal.")

        with HTTPServer(("127.0.0.1", 0), Callback) as server:
            host = "127.0.0.1:" + str(server.server_port)
            redirect = "http://" + host + "/auth/callback"
            digest = hashlib.sha256(verifier.encode()).digest()
            params = dict(response_type="code", scope=SCOPES, resource=API, redirect_uri=redirect,
                          state=state, nonce=nonce, ext_agent_host_id=self.data["host"],
                          client_id=self.data.get("client","dynamic_agent_client"),
                          code_challenge_method="S256",
                          code_challenge=base64.urlsafe_b64encode(digest).decode().rstrip("="))
            if "client" not in self.data:
                params["agent_name_hint"] = "Language Life Sim Town Sandbox"
            elif not self.enabled():
                params["prompt"] = "consent"
            url = AUTH + "/api/accounts/authorize?" + urlencode(params)
            server.timeout = 1
            print("Continue with ChatGPT in your browser. Waiting for consent (10 min).", flush=True)
            if not webbrowser.open(url):
                print(url, flush=True)
            deadline = time.monotonic()+600
            while not callback and time.monotonic() < deadline:
                server.handle_request()
        if "error" in callback or not callback.get("code"):
            raise Problem("login declined or timed out")
        client = callback.get("client_id", self.data.get("client", ""))
        if not re.fullmatch("oaiapp_[A-Za-z0-9_-]+",client) or client != self.data.get("client",client):
            raise Problem("unexpected client")
        self.save(client=client)
        result = self.exchange(grant_type="authorization_code", code=callback["code"],
                               redirect_uri=redirect, code_verifier=verifier)
        raw = result["id_token"]
        jwks = jwt.PyJWKClient(AUTH + "/.well-known/jwks.json", timeout=15)
        key = jwks.get_signing_key_from_jwt(raw).key
        claims = jwt.decode(raw, key, algorithms=["RS256"], issuer=AUTH, audience=client,
                            options={"require":["sub","exp","nonce"]})
        if claims["nonce"] != nonce or claims["sub"] != self.data.get("sub",claims["sub"]):
            raise Problem("identity mismatch")
        if "scope" not in result:
            raise Problem("no granted scopes returned")
        self.accept(result, identity=raw, sub=claims["sub"], paused=False)
        print("Plan permission:", self.enabled(), "renewable:", bool(self.data.get("refresh")), flush=True)


if __name__ == "__main__":
    try:
        os.umask(0o077)
        account = Account()
        account.login()
        print(account.catalog())
    except Problem as e:
        raise SystemExit(str(e))
    except Exception as e:
        raise SystemExit("Login or catalog failed: " + type(e).__name__)
