"""Optional notes about the user for the chat. Off until they switch it on.

Everything comes from one folder that belongs to the user, the plugin's data
folder. It is never part of the plugin or of its settings:
  context.md   what the chat should know, as text
  context.py   or a program that prints {"text": "...", "tools": ["mcp__..."]},
               for notes that change, such as the tasks of today
"""

import json
import os
from pathlib import Path
import re
import subprocess
import sys

TOOL = re.compile(r"mcp__[A-Za-z0-9_-]{1,120}")
BAD_TEXT = re.compile(r"[\x00\ud800-\udfff]")
COMMENT = re.compile(r"<!--.*?-->", re.S)
LIMIT = 12000
START = """<!--
What should the chat know about you? Write below, for example what you study,
how you like answers, and what you are working on. Only Claude gets this text,
with each question. Text inside this comment is not sent.
Do not put passwords here.
-->
"""


def private(path):
    """The user's own file, which nobody else can change."""
    try:
        info = path.stat()
    except OSError:
        return False
    return path.is_file() and info.st_uid == os.getuid() and not info.st_mode & 0o022


def folder(value):
    if not isinstance(value, str) or not value or len(value) > 4096 or BAD_TEXT.search(value):
        return None
    path = Path(value)
    return path if path.is_absolute() and path.is_dir() else None


def read(value):
    """Return the text and the tools the chat may use, or nothing at all."""
    home = folder(value)
    if not home:
        return "", []
    program, notes = home / "context.py", home / "context.md"
    try:
        if private(program):
            done = subprocess.run([sys.executable, "-I", "-B", str(program)], capture_output=True, timeout=6,
                                  stdin=subprocess.DEVNULL, check=True)
            found = json.loads(done.stdout)
            text, tools = found["text"], found.get("tools", [])
            if not isinstance(tools, list) or not all(isinstance(t, str) and TOOL.fullmatch(t) for t in tools):
                return "", []
        elif private(notes):
            text, tools = COMMENT.sub("", notes.read_text(encoding="utf-8")), []
        else:
            return "", []
        text = BAD_TEXT.sub("", text).strip()[:LIMIT]
        return (text, tools) if text else ("", [])
    except (OSError, ValueError, KeyError, TypeError, subprocess.SubprocessError):
        return "", []


def prepare(value):
    """Create the notes the first time. Says whether they are new."""
    home = folder(value)
    if not home:
        return {"error": "failed"}
    if (home / "context.py").exists():
        return {"file": str(home / "context.py"), "fresh": False}
    notes = home / "context.md"
    try:
        with open(os.open(notes, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "w", encoding="utf-8") as out:
            out.write(START)
        return {"file": str(notes), "fresh": True}
    except FileExistsError:
        return {"file": str(notes), "fresh": False}
    except OSError:
        return {"error": "failed"}


if __name__ == "__main__":
    print(json.dumps(prepare(sys.argv[1] if len(sys.argv) == 2 else "")))
