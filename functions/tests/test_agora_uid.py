from agora_uid import agora_uid_from_firebase_auth
import pytest


def test_agora_uid_stable_and_positive():
    uid = "226caQMEW4eqmDxlWHY72eUStw83"
    assert agora_uid_from_firebase_auth(uid) == agora_uid_from_firebase_auth(uid)
    value = agora_uid_from_firebase_auth(uid)
    assert 0 < value <= 0x7FFFFFFF


def test_agora_uid_never_zero_for_short_ids():
    for i in range(200):
        assert agora_uid_from_firebase_auth(f"u{i}") != 0


def test_agora_uid_rejects_empty():
    with pytest.raises(ValueError):
        agora_uid_from_firebase_auth("")
    with pytest.raises(ValueError):
        agora_uid_from_firebase_auth("   ")


def test_agora_uid_matches_shared_utf8_vectors():
    # Keep in sync with test/agora_uid_test.dart
    assert agora_uid_from_firebase_auth("user-1") == 1968404852
    assert agora_uid_from_firebase_auth("226caQMEW4eqmDxlWHY72eUStw83") == 44420464
    assert agora_uid_from_firebase_auth("p9GapXyZoAfWMVXjgcCprgXKkRV2") == 702496977
    assert agora_uid_from_firebase_auth("café") == 673927241
