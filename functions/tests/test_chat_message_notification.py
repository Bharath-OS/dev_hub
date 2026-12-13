from __future__ import annotations

from notifications import (
    _chat_notification_body,
    _muted_team_chat_keys,
    _push_enabled,
)


def test_chat_notification_body_prefers_text():
    assert _chat_notification_body({"type": "text", "text": "Hello team"}) == "Hello team"


def test_push_enabled_defaults_true():
    assert _push_enabled(None) is True
    assert _push_enabled({"pushNotificationsEnabled": False}) is False


def test_muted_team_keys():
    keys = _muted_team_chat_keys({"mutedTeamChatKeys": ["ws|1", "ws|2"]})
    assert keys == {"ws|1", "ws|2"}