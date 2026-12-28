"""Stable Agora RTC uid derivation from Firebase Auth uid (matches Flutter)."""

from __future__ import annotations


def agora_uid_from_firebase_auth(firebase_uid: str) -> int:
    """FNV-1a over UTF-8 bytes, masked to positive 31-bit; never returns 0."""
    trimmed = (firebase_uid or "").strip()
    if not trimmed:
        raise ValueError("firebase_uid must be non-empty")

    h = 0x811C9DC5
    for b in trimmed.encode("utf-8"):
        h ^= b
        h = (h * 0x01000193) & 0xFFFFFFFF

    uid = h & 0x7FFFFFFF
    return uid if uid != 0 else 1
