"""Parse issue references from GitHub PR title/body."""

from __future__ import annotations

import re

_CLOSING_RE = re.compile(
    r"(?i)\b(?:close[sd]?|fix(?:e[sd])?|resolve[sd]?)\s+#(\d+)\b"
)


def parse_closing_issue_numbers(title: str, body: str) -> list[int]:
    text = f"{title or ''}\n{body or ''}"
    nums = [int(m) for m in _CLOSING_RE.findall(text)]
    seen: set[int] = set()
    out: list[int] = []
    for n in nums:
        if n not in seen:
            seen.add(n)
            out.append(n)
    return out