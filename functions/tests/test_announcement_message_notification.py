from notifications import announcement_message_push_data


def test_announcement_message_payload_opens_the_channel():
    payload = announcement_message_push_data(
        workspace_id="ws-1",
        message_id="m-9",
    )
    assert payload["type"] == "announcement"
    assert payload["workspaceId"] == "ws-1"
    assert payload["messageId"] == "m-9"
