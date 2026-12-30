"""User-initiated model discovery and chat. No ambient auth, proxies or redirects.

Only the CLI entry point accepts a new credential, via stdin. It never returns
provider bodies, exception messages or credentials to the calling UI.
"""
import contextlib
import hashlib
import http.client
import json
import re
import secrets
import shutil
import socket
import ssl
import subprocess
import sys
import time
from urllib.parse import quote, urlencode, urlsplit

# name, URL prefix, wire protocol, model-list support
SERVICES = {
    "openai": ("OpenAI", "https://api.openai.com/v1", "openai"),
    "anthropic": ("Anthropic", "https://api.anthropic.com/v1", "anthropic"),
    "gemini": ("Google Gemini", "https://generativelanguage.googleapis.com/v1beta", "gemini"),
    "openrouter": ("OpenRouter", "https://openrouter.ai/api/v1", "openai"),
    "deepseek": ("DeepSeek", "https://api.deepseek.com", "openai"),
    "mistral": ("Mistral", "https://api.mistral.ai/v1", "openai"),
    "groq": ("Groq", "https://api.groq.com/openai/v1", "openai"),
    "xai": ("xAI", "https://api.x.ai/v1", "openai"),
    "together": ("Together AI", "https://api.together.ai/v1", "openai"),
    "fireworks": ("Fireworks AI", "https://api.fireworks.ai/inference/v1", "openai"),
    "cerebras": ("Cerebras", "https://api.cerebras.ai/v1", "openai"),
    "nvidia": ("NVIDIA", "https://integrate.api.nvidia.com/v1", "openai"),
    "perplexity": ("Perplexity · Sonar", "https://api.perplexity.ai", "openai"),
    "samba": ("SambaNova", "https://api.sambanova.ai/v1", "openai"),
    "zai": ("Z.ai", "https://api.z.ai/api/paas/v4", "openai"),
    "llamacpp": ("llama.cpp", "http://127.0.0.1:8080/v1", "openai"),
    "lmstudio": ("LM Studio", "http://127.0.0.1:1234/v1", "openai"),
    "ollama": ("Ollama", "http://127.0.0.1:11434", "ollama"),
    "vllm": ("vLLM", "http://127.0.0.1:8000/v1", "openai"),
    "custom": ("OpenAI compatible", "", "openai"),
    "messages": ("Anthropic compatible", "", "anthropic"),
    "generate": ("Gemini compatible", "", "gemini"),
    "native": ("Ollama compatible", "", "ollama"),
}
IDENT = re.compile(r"api_[a-f0-9]{32}")
MODEL = re.compile(r"[A-Za-z0-9][A-Za-z0-9_.:+/@#-]{0,127}")
LOCAL = ("localhost", "127.0.0.1", "::1")
MAX_RESPONSE = 8 * 1024 * 1024


class Failure(Exception):
    """Only fixed public error codes may cross the process boundary."""


def templates():
    return [dict(id=k, name=v[0], base=v[1], protocol=v[2]) for k, v in SERVICES.items()]


def endpoint(raw):
    if not isinstance(raw, str) or len(raw) > 400 or not re.fullmatch(r"[A-Za-z0-9.\[\]:/_~-]+", raw):
        raise Failure("apiEndpoint")
    try:
        u = urlsplit(raw)
        port = u.port
    except ValueError:
        raise Failure("apiEndpoint") from None
    if (not u.hostname or u.username or u.password or port == 0 or u.netloc.endswith(":")
            or any(s in (".", "..") for s in u.path.split("/"))
            or (u.scheme != "https" and not (u.scheme == "http" and u.hostname in LOCAL))):
        raise Failure("apiEndpoint")
    return u


def connection(item, create=False):
    service = item.get("service")
    if service not in SERVICES:
        raise Failure("invalid")
    label, preset, protocol = SERVICES[service]
    raw = preset or item.get("base", "")
    url = endpoint(raw)
    uid = "api_" + secrets.token_hex(16) if create else item.get("id", "")
    if not IDENT.fullmatch(uid):
        raise Failure("invalid")
    if not preset:
        label = url.netloc
    return dict(id=uid, service=service, name=label, base=raw.rstrip("/"), protocol=protocol,
                keyed=item.get("keyed") is True, local=url.hostname in LOCAL)


def vault(op, item, key=""):
    tool = shutil.which("secret-tool")
    if not tool:
        raise Failure("keyError")
    # The exact scheme, host, port, path and protocol are part of the lookup.
    # Editing a URL cannot transfer a stored credential to a different host.
    scope = json.dumps([item[k] for k in ("service", "base", "protocol")]).encode()
    args = [tool, op]
    if op == "store":
        args += ["--label=Dynamic Island · " + item["name"]]
    args += ["application", "hamza-abdelmoumene.dynamic-island-drop", "connection", item["id"],
             "destination", hashlib.sha256(scope).hexdigest()]
    try:
        result = subprocess.run(args, input=key.encode(), stdout=subprocess.PIPE,
                                stderr=subprocess.DEVNULL, timeout=30, check=True)
        return result.stdout.decode().rstrip("\r\n") if op == "lookup" else ""
    except (OSError, ValueError, subprocess.SubprocessError):
        raise Failure("keyError") from None


def valid_secret(value):
    if not isinstance(value, str) or not re.fullmatch(r"[!-~]{1,4096}", value):
        raise Failure("keyError")
    return value


class Client:
    def __init__(self, item):
        self.item = connection(item)
        self.url = endpoint(self.item["base"])
        self.protocol = self.item["protocol"]
        self.secret = valid_secret(vault("lookup", self.item)) if self.item["keyed"] else ""
        if not self.secret and SERVICES[self.item["service"]][1] and not self.item["local"]:
            raise Failure("keyError")

    @contextlib.contextmanager
    def request(self, path, body=None):
        headers = {"Accept": "application/json"}
        if self.protocol == "anthropic":
            headers["anthropic-version"] = "2023-06-01"
        if self.secret:
            if self.protocol == "anthropic":
                headers["x-api-key"] = self.secret
            elif self.protocol == "gemini":
                headers["x-goog-api-key"] = self.secret
            else:
                headers["Authorization"] = "Bearer " + self.secret
        payload = None
        if body is not None:
            headers["Content-Type"] = "application/json"
            if self.protocol != "ollama":
                headers["Accept"] = "text/event-stream, application/json"
            payload = json.dumps(body, ensure_ascii=False).encode()
        url = self.url
        host = "127.0.0.1" if url.hostname == "localhost" and url.scheme == "http" else url.hostname
        timeout = 15 if body is None else 90
        if url.scheme == "https":
            conn = http.client.HTTPSConnection(host, url.port, timeout=timeout, context=ssl.create_default_context())
        else:
            conn = http.client.HTTPConnection(host, url.port, timeout=timeout)
        try:
            conn.request("GET" if payload is None else "POST", url.path + path, payload, headers)
            with conn.getresponse() as reply:
                if reply.status != 200:
                    raise Failure(response_error(reply, listing=body is None))
                yield reply
        finally:
            conn.close()

    def models(self):
        path = "/api/tags" if self.protocol == "ollama" else "/models"
        if self.item["service"] in ("perplexity", "zai"):
            raise Failure("apiStatus")
        rows = {}
        seen = set()
        while path and path not in seen and len(seen) < 8:
            seen.add(path)
            with self.request(path) as r:
                page = read_json(r)
            if key_rejected(page):
                raise Failure("apiAuth")
            items = page if isinstance(page,list) else page.get("models",page.get("data",[]))
            for rec in items:
                if not isinstance(rec,dict):
                    continue
                name = rec.get("id") or rec.get("name")
                if not isinstance(name,str):
                    continue
                if self.protocol == "gemini":
                    if "generateContent" not in rec.get("supportedGenerationMethods",[]):
                        continue
                    name = name.removeprefix("models/")
                if self.protocol == "ollama" and (rec.get("remote_host") or rec.get("remote_model")
                        or name.lower().endswith(("-cloud",":cloud"))):
                    continue
                if self.item["service"] == "openai" and re.search(
                        r"embedding|moderation|whisper|^tts-|dall-e|gpt-image|realtime|transcribe|^sora-|^babbage|^davinci|audio-preview", name):
                    continue
                if rec.get("type") in ("embedding","image","audio","rerank") or (isinstance(rec.get("capabilities"),dict)
                        and rec["capabilities"].get("completion_chat") is False):
                    continue
                if not MODEL.fullmatch(name) or (self.secret and self.secret in name):
                    continue
                label = rec.get("display_name") or rec.get("displayName") or name
                if not isinstance(label,str) or not label.isprintable() or len(label)>140 or self.secret and self.secret in label:
                    label = name
                rows[name] = {"id":name,"label":label}
                if len(rows) >= 4096:
                    return list(rows.values())
            path = None
            if isinstance(page,dict):
                if self.protocol == "gemini" and page.get("nextPageToken"):
                    path = "/models?" + urlencode({"pageToken":page["nextPageToken"]})
                elif self.protocol == "anthropic" and page.get("has_more") and page.get("last_id"):
                    path = "/models?" + urlencode({"after_id":page["last_id"]})
        if not rows:
            raise Failure("apiStatus")
        return list(rows.values())

    def chat(self, model, history, prompt, send):
        if not MODEL.fullmatch(model) or model in (".",".."):
            raise Failure("model")
        messages = [{"role":t["role"],"content":t["text"]} for t in history]
        messages.append({"role":"user","content":prompt})
        body = dict(model=model, messages=messages, stream=True)
        path = "/chat/completions"
        if self.protocol == "anthropic":
            path = "/messages"
            body["max_tokens"] = 4096
        elif self.protocol == "gemini":
            path = "/models/"+quote(model,safe="")+":streamGenerateContent?alt=sse"
            body = {"contents":[{"role":"model" if m["role"]=="assistant" else "user",
                                 "parts":[{"text":m["content"]}]} for m in messages]}
        elif self.protocol == "ollama":
            if self.item["local"] and model not in {m["id"] for m in self.models()}:
                raise Failure("model")
            if self.item["local"] and self.item["service"]=="ollama":
                tagged = model if ":" in model.rsplit("/",1)[-1] else model+":latest"
                body["model"] = tagged + ":local"
            path = "/api/chat"
        # Never expose an echoed credential, even across stream boundaries.
        pending = ""
        count = 0
        with self.request(path,body) as r:
            for chunk in text_chunks(r,self.protocol):
                if not isinstance(chunk,str):
                    continue
                pending += chunk
                count += len(chunk)
                if count > 64000:
                    raise Failure("longAnswer")
                if self.secret:
                    if self.secret in pending:
                        raise Failure("failed")
                    hold = min(len(self.secret)-1,len(pending))
                    while hold and not pending.endswith(self.secret[:hold]):
                        hold -= 1
                else:
                    hold = 0
                if len(pending)>hold:
                    send(pending[:len(pending)-hold])
                    pending = pending[len(pending)-hold:]
        if pending:
            if len(pending) >= 8:
                raise Failure("failed")
            send(pending)
        if not count:
            raise Failure("empty")


def read_json(reply):
    raw = reply.read(MAX_RESPONSE+1)
    if len(raw)>MAX_RESPONSE:
        raise Failure("failed")
    return json.loads(raw)


def response_error(reply, *, listing):
    if reply.status in (401, 403):
        return "apiAuth"
    if reply.status == 400:
        # Some providers return an invalid key as a bad request. Inspect
        # only structured identifiers, never forward server text to the UI.
        try:
            details = json.loads(reply.read(65536))
        except (ValueError, RecursionError):
            details = None
        if key_rejected(details):
            return "apiAuth"
    if reply.status == 429:
        return "quota"
    if listing and reply.status in (404, 405, 501):
        return "apiStatus"
    return "model" if reply.status in (400, 404, 422) else "network"


def key_rejected(data):
    error = data.get("error") if isinstance(data, dict) else None
    if not isinstance(error, dict):
        return False
    codes = ("invalid_api_key", "authentication_error", "api_key_invalid", "unauthenticated", "401", "403")
    if any(str(error.get(k, "")).lower() in codes for k in ("code", "type", "status")):
        return True
    details = error.get("details")
    return isinstance(details, list) and any(
        isinstance(d, dict) and d.get("reason") == "API_KEY_INVALID" for d in details
    )


def extract(data,protocol):
    if key_rejected(data):
        raise Failure("apiAuth")
    if not isinstance(data,dict) or "error" in data or data.get("type")=="error":
        raise Failure("failed")
    if protocol=="gemini":
        for candidate in data.get("candidates",[])[:1]:
            for p in candidate.get("content",{}).get("parts",[]):
                if not p.get("thought"):
                    yield p.get("text")
    elif protocol=="anthropic":
        for block in data.get("content",[]):
            if block.get("type")=="text":
                yield block.get("text")
        if data.get("type")=="content_block_delta" and data.get("delta",{}).get("type")=="text_delta":
            yield data["delta"].get("text")
    elif protocol=="ollama":
        yield data.get("message",{}).get("content")
    else:
        for choice in data.get("choices",[])[:1]:
            yield choice.get("delta",choice.get("message",{})).get("content")


def text_chunks(reply,protocol):
    mime = reply.getheader("Content-Type","").lower()
    if "application/json" in mime and "ndjson" not in mime:
        yield from extract(read_json(reply),protocol)
        return
    total = 0
    complete = False
    deadline = time.monotonic()+240
    while True:
        line = reply.readline(1024*1024+1)
        total += len(line)
        if total>MAX_RESPONSE or time.monotonic()>deadline:
            raise Failure("timeout")
        if not line:
            break
        if protocol!="ollama":
            if not line.startswith(b"data:"):
                continue
            line = line[5:].strip()
            if line==b"[DONE]":
                complete = True
                break
        if not line.strip():
            continue
        data = json.loads(line)
        yield from extract(data,protocol)
        if (data.get("type")=="message_stop" or data.get("done") is True
                or any(x.get("finishReason") for x in data.get("candidates",[]))
                or any(x.get("finish_reason") for x in data.get("choices",[]))):
            complete = True
    if not complete:
        raise Failure("failed")


def manage(req):
    op = req["op"]
    cfg = connection(req["connection"],op=="save")
    if op in ("save","rotate"):
        secret = req.get("key","")
        if secret:
            valid_secret(secret)
            if secret in cfg["base"]:
                raise Failure("apiEndpoint")
            vault("store",cfg,secret)
            cfg["keyed"] = True
        elif op=="rotate" or (not cfg["local"] and SERVICES[cfg["service"]][1]):
            raise Failure("keyError")
        else:
            cfg["keyed"] = False
        return {"connection":cfg}
    if op=="delete":
        if cfg["keyed"]:
            vault("clear",cfg)
        return {"removed":cfg["id"]}
    if op=="models":
        return {"models":Client(cfg).models()}
    raise Failure("invalid")


def error_code(err):
    if isinstance(err,Failure):
        return str(err)
    if isinstance(err,(TimeoutError,socket.timeout)):
        return "timeout"
    return "network" if isinstance(err,(OSError,http.client.HTTPException)) else "failed"


if __name__ == "__main__":
    try:
        line = sys.stdin.buffer.readline(16385)
        if len(line)>16384:
            raise Failure("invalid")
        result = manage(json.loads(line))
    except Exception as exc:
        result = {"error":error_code(exc)}
    print(json.dumps(result,ensure_ascii=False),flush=True)
