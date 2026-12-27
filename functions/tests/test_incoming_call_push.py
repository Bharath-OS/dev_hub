from notifications import build_incoming_call_push_data


def test_incoming_call_push_data_shape():
    data = build_incoming_call_push_data(
        workspace_id="ws1",
        team_id="9",
        call_id="call-42",
    )
    assert data == {
        "type": "incoming_call",
        "workspaceId": "ws1",
        "teamId": "9",
        "callId": "call-42",
    }
