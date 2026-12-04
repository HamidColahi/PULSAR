import pytest

from ai_avatar.context_contract import ContextContractError, _selected_record


def test_selected_record_accepts_underscore_prefixed_field_names():
    result = _selected_record({
        "_pulsar_identity": "3",
        "c_project_id": 3,
    })

    assert result == {
        "_pulsar_identity": "3",
        "c_project_id": 3,
    }


def test_selected_record_still_filters_sensitive_field_names():
    result = _selected_record({
        "_pulsar_identity": "3",
        "c_access_token": "must-not-be-forwarded",
    })

    assert result == {"_pulsar_identity": "3"}


def test_selected_record_rejects_field_names_outside_contract():
    with pytest.raises(ContextContractError, match="invalid field name"):
        _selected_record({"invalid field name": "value"})
