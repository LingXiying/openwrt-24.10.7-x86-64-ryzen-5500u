#!/usr/bin/env python3
"""Audit public repository structure and common sensitive-data patterns."""

from __future__ import annotations

import re
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
TEXT_SUFFIXES = {".md", ".py", ".sh", ".yml", ".yaml", ".json", ".txt"}
PAIRS = [
    ("README.md", "README.en.md"),
    ("docs/BUILD.zh-CN.md", "docs/BUILD.en.md"),
    ("docs/DEPLOYMENT.zh-CN.md", "docs/DEPLOYMENT.en.md"),
    ("docs/HARDWARE.zh-CN.md", "docs/HARDWARE.en.md"),
    ("docs/INSTALL.zh-CN.md", "docs/INSTALL.en.md"),
    ("docs/RELEASE-NOTES.zh-CN.md", "docs/RELEASE-NOTES.en.md"),
    ("docs/TROUBLESHOOTING.zh-CN.md", "docs/TROUBLESHOOTING.en.md"),
]

SENSITIVE_PATTERNS = [
    ("private key", re.compile(r"BEGIN (?:OPENSSH|RSA|EC|DSA) PRIVATE KEY")),
    ("GitHub token", re.compile(r"(?:github_pat_|gh[opurs]_)[A-Za-z0-9_]+")),
    ("MAC address", re.compile(r"(?i)(?:[0-9a-f]{2}[:-]){5}[0-9a-f]{2}")),
    ("Windows user path", re.compile(r"(?i)[A-Z]:\\Users\\[^\\\s]+")),
    ("Unix user path", re.compile(r"/home/[^/\s]+")),
    (
        "credential-bearing URL",
        re.compile(r"(?i)https?://\S*(?:token|secret|auth|api[_-]?key|subscription|clash)=\S+"),
    ),
    (
        "literal SSH port",
        re.compile(r"(?i)\bssh\b[^\n]*\s-p\s+(?!22\b)[0-9]{2,5}\b"),
    ),
]

ALLOWED_PRIVATE_IPS = {"172.16.1.2"}  # Public firmware default in release notes.
PRIVATE_IP = re.compile(
    r"(?<![0-9])(?:10(?:\.[0-9]{1,3}){3}|192\.168(?:\.[0-9]{1,3}){2}|"
    r"172\.(?:1[6-9]|2[0-9]|3[01])(?:\.[0-9]{1,3}){2})(?![0-9])"
)
MARKDOWN_LINK = re.compile(r"\[[^\]]+\]\(([^)]+)\)")


def iter_text_files() -> list[Path]:
    files: list[Path] = []
    for path in ROOT.rglob("*"):
        if not path.is_file() or ".git" in path.parts or path.suffix.lower() not in TEXT_SUFFIXES:
            continue
        files.append(path)
    return sorted(files)


def check_pairs(errors: list[str]) -> None:
    for left_name, right_name in PAIRS:
        left = ROOT / left_name
        right = ROOT / right_name
        if not left.is_file() or not right.is_file():
            errors.append(f"missing bilingual pair: {left_name} / {right_name}")
            continue
        left_headings = sum(1 for line in left.read_text(encoding="utf-8").splitlines() if line.startswith("##"))
        right_headings = sum(1 for line in right.read_text(encoding="utf-8").splitlines() if line.startswith("##"))
        if left_headings != right_headings:
            errors.append(
                f"heading count differs: {left_name}={left_headings}, {right_name}={right_headings}"
            )


def check_links(path: Path, text: str, errors: list[str]) -> None:
    for target in MARKDOWN_LINK.findall(text):
        clean = target.split("#", 1)[0].strip()
        if not clean or clean.startswith(("http://", "https://", "mailto:")):
            continue
        resolved = (path.parent / clean).resolve()
        if not resolved.exists():
            errors.append(f"broken local link: {path.relative_to(ROOT)} -> {target}")


def check_sensitive(path: Path, text: str, errors: list[str]) -> None:
    relative = path.relative_to(ROOT)
    if relative.as_posix() == "scripts/audit-public-repo.py":
        return
    for label, pattern in SENSITIVE_PATTERNS:
        for match in pattern.finditer(text):
            line = text.count("\n", 0, match.start()) + 1
            errors.append(f"{label}: {relative}:{line}")
    for match in PRIVATE_IP.finditer(text):
        value = match.group(0)
        if value in ALLOWED_PRIVATE_IPS and relative.as_posix().startswith("docs/RELEASE-NOTES."):
            continue
        line = text.count("\n", 0, match.start()) + 1
        errors.append(f"private IPv4 literal {value}: {relative}:{line}")


def main() -> int:
    errors: list[str] = []
    check_pairs(errors)
    for path in iter_text_files():
        text = path.read_text(encoding="utf-8", errors="replace")
        check_links(path, text, errors)
        check_sensitive(path, text, errors)
    if errors:
        print("Repository audit failed:", file=sys.stderr)
        for error in errors:
            print(f"- {error}", file=sys.stderr)
        return 1
    print("Repository audit passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
