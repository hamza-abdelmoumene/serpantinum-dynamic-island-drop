"""Personal context: off by default, only from the user's folder, only for Claude."""
import json
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import assistant
import context


@patch.object(assistant, "locate", return_value="/example/client")
class PersonalContext(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name)

    def options(self, **more):
        request = {"provider": "claude", "prompt": "question", "contextFolder": str(self.home), **more}
        _, args, _, data = assistant.options(request, str(self.home))
        return args, data

    def write(self, name, text, mode=0o600):
        path = self.home / name
        path.write_text(text, encoding="utf-8")
        path.chmod(mode)

    def program(self, value):
        self.write("context.py", "print(%r)" % json.dumps(value))

    def test_nothing_is_read_unless_asked(self, _):
        self.write("context.md", "SECRET")
        _, data = self.options(contextFolder="")
        self.assertNotIn("SECRET", data)
        self.assertTrue(data.startswith(assistant.GUIDE))

    def test_notes_reach_claude_only(self, _):
        self.write("context.md", "<!-- help -->\nSECRET")
        args, data = self.options()
        self.assertIn("SECRET", data)
        self.assertNotIn("help", data)
        self.assertNotIn("SECRET", " ".join(args))
        self.assertIn("--strict-mcp-config", args)
        self.assertNotIn("--allowedTools", args)
        for other in ("codex", "gemini", "opencode"):
            self.assertNotIn("SECRET", self.options(provider=other)[1])

    def test_tools_only_in_chat(self, _):
        self.program({"text": "SECRET", "tools": ["mcp__calendar__list"]})
        args, _ = self.options()
        self.assertEqual(args[args.index("--allowedTools") + 1], "mcp__calendar__list")
        self.assertNotIn("--strict-mcp-config", args)
        args, data = self.options(access="auto")
        self.assertIn("SECRET", data)
        self.assertNotIn("--allowedTools", args)
        self.assertIn("--strict-mcp-config", args)

    def test_only_connector_tools(self, _):
        for bad in (["Bash"], ["mcp__a,Bash"], "mcp__a", [1]):
            self.program({"text": "SECRET", "tools": bad})
            self.assertEqual(context.read(str(self.home)), ("", []))

    def test_broken_or_foreign_files_are_ignored(self, _):
        self.write("context.py", "raise SystemExit(3)")
        self.assertEqual(context.read(str(self.home)), ("", []))
        os.unlink(self.home / "context.py")
        self.write("context.md", "SECRET", 0o666)
        self.assertEqual(context.read(str(self.home)), ("", []))
        self.assertEqual(context.read("relative"), ("", []))

    def test_prepare_never_overwrites(self, _):
        first = context.prepare(str(self.home))
        self.assertTrue(first["fresh"])
        self.assertEqual(os.stat(first["file"]).st_mode & 0o777, 0o600)
        # Untouched, it tells the chat nothing.
        self.assertEqual(context.read(str(self.home)), ("", []))
        Path(first["file"]).write_text("mine")
        self.assertFalse(context.prepare(str(self.home))["fresh"])
        self.assertEqual(Path(first["file"]).read_text(), "mine")
