#!/usr/bin/env python3
"""git clean filter for codex/config.toml  (stdin -> stdout).

~/.codex/config.toml is symlinked to this repo, and Codex rewrites it constantly
with state that is machine-local or owned by the Codex/ChatGPT desktop app. This
filter strips that state when the file is *committed*; the live file on disk is
never touched. Result: the repo keeps only portable preferences, and `git diff`
stays quiet when Codex records a new trusted project or bumps an app version.

Wired up by home-manager (nix/modules/home/files.nix):  .gitattributes -> filter=codexcfg

Stripped tables (prefix match on the dotted table name):
  projects.*                 per-directory trust, one entry per folder ever opened
  tui.*                      UI nag counters
  marketplaces.*             local plugin-marketplace paths inside ~/.codex/.tmp
  shell_environment_policy.* pinned hashes written by the desktop app
  mcp_servers.node_repl.*    ChatGPT.app bundle paths + pinned app version
  mcp_servers.computer-use   ChatGPT.app bundle path
  desktop.open-in-target-preferences.perPath   per-directory prefs
and the root key `notify` (an absolute path into the ChatGPT.app bundle).
"""
import re
import sys

DROP_TABLES = (
    "projects",
    "tui",
    "marketplaces",
    "shell_environment_policy",
    "mcp_servers.node_repl",
    "mcp_servers.computer-use",
    "desktop.open-in-target-preferences.perPath",
)
DROP_ROOT_KEYS = ("notify",)

HEADER = re.compile(r"^\s*\[\[?\s*(.+?)\s*\]\]?\s*(#.*)?$")


def dropped(name: str) -> bool:
    return any(name == t or name.startswith(t + ".") for t in DROP_TABLES)


def clean(text: str) -> str:
    out, drop, in_root = [], False, True
    for line in text.splitlines():
        m = HEADER.match(line)
        if m and line.lstrip().startswith("["):
            in_root, drop = False, dropped(m.group(1))
        if drop:
            continue
        if in_root and any(re.match(rf"\s*{k}\s*=", line) for k in DROP_ROOT_KEYS):
            continue
        out.append(line)
    cleaned = re.sub(r"\n{3,}", "\n\n", "\n".join(out)).strip("\n")
    return cleaned + "\n"


if __name__ == "__main__":
    sys.stdout.write(clean(sys.stdin.read()))
