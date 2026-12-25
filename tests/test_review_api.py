"""Review statistics, diary overview and translation attempts, on real files."""

from datetime import datetime, timedelta, timezone

import pytest

from lingodiary.diary_json import (
    REVIEW_LOG_NAME,
    DiaryDay,
    DiaryJson,
    ReviewingState,
    Sentence,
    VariantSet,
    append_review,
    compute_review_stats,
    load_diary_json,
    preview_intervals,
    save_diary_json,
)

# test_webapp prepares the environment that webapp needs, so it comes first.
from tests.test_webapp import _mint_token, client, tmp_user_dir  # noqa: F401
from lingodiary import webapp  # noqa: E402

NOW = datetime(2026, 5, 10, 12, 0, tzinfo=timezone.utc)
AUTH = {"Authorization": f"Bearer {_mint_token()}"}


def _sentence(index, text, **state):
    return Sentence(
        index=index,
        input_language_sentence=text,
        lessons=VariantSet(reviewing=ReviewingState(**state)),
    )


@pytest.fixture
def diary_path(tmp_user_dir):  # noqa: F811
    path = tmp_user_dir / "diary.json"
    save_diary_json(
        DiaryJson(
            diaries=[
                DiaryDay(date="2026/05/01", title="Old", entries=[_sentence(1, "A.")]),
                DiaryDay(
                    date="2026/05/02",
                    title="New",
                    entries=[_sentence(1, "B."), _sentence(2, "C.")],
                    lesson_audio_paths={"original": "TPRS/x.mp3"},
                ),
            ]
        ),
        path,
    )
    return path


def test_preview_intervals_does_not_change_the_state():
    state = ReviewingState()
    assert preview_intervals(state) == {"0": 1, "2": 1, "3": 3, "5": 7}
    assert state == ReviewingState()


def test_streak_counts_back_from_yesterday(tmp_path):
    path = tmp_path / "diary.json"
    for days_ago in (1, 2, 4):
        append_review(path, "2026/05/01", 1, 3, NOW - timedelta(days=days_ago))
    stats = compute_review_stats(DiaryJson(), path, now=NOW)
    assert stats == {"total": 3, "today": 0, "streak": 2, "distribution": {"3": 3}}


def test_days_follow_the_callers_time_zone(tmp_path):
    path = tmp_path / "diary.json"
    append_review(
        path, "2026/05/01", 1, 5, datetime(2026, 5, 9, 23, tzinfo=timezone.utc)
    )
    assert compute_review_stats(DiaryJson(), path, now=NOW)["today"] == 0
    assert compute_review_stats(DiaryJson(), path, 120, now=NOW)["today"] == 1


def test_reviews_older_than_the_log_still_count(tmp_path):
    path = tmp_path / "diary.json"
    before = (NOW - timedelta(days=1)).isoformat()
    diary = DiaryJson(
        diaries=[
            DiaryDay(
                date="2026/05/01",
                entries=[
                    _sentence(
                        1, "A.", last_reviewed=before, review_count=4, mastery_score=2
                    )
                ],
            )
        ]
    )
    append_review(path, "2026/05/01", 2, 3, NOW)
    stats = compute_review_stats(diary, path, now=NOW)
    assert stats["streak"] == 2
    assert stats["total"] == 4
    assert stats["distribution"] == {"3": 1, "2": 1}


def test_scoring_is_logged_and_reported(client, diary_path):  # noqa: F811
    body = {"date": "2026-05-02", "entry_index": 1, "score": 3}
    assert client.post("/api/lessons/score", json=body, headers=AUTH).status_code == 200
    assert (diary_path.parent / REVIEW_LOG_NAME).exists()
    stats = client.get("/api/stats", headers=AUTH).get_json()
    assert (stats["total"], stats["today"], stats["streak"]) == (1, 1, 1)


def test_due_sentences_include_next_intervals(client, diary_path):  # noqa: F811
    due = client.get("/api/sentences/due", headers=AUTH).get_json()["sentences"]
    assert due[0]["next_intervals"] == {"0": 1, "2": 1, "3": 3, "5": 7}


def test_diary_days_are_newest_first(client, diary_path):  # noqa: F811
    days = client.get("/api/diary/days", headers=AUTH).get_json()["days"]
    assert days[0] == {
        "date": "2026-05-02",
        "title": "New",
        "entry_count": 2,
        "has_lesson": True,
    }
    assert [d["date"] for d in days] == ["2026-05-02", "2026-05-01"]


def test_trials_are_matched_by_sentence(client, diary_path):  # noqa: F811
    r = client.post(
        "/api/diary/2026-05-02/trials",
        json={"trials": ["my C"], "sentences": ["C."]},
        headers=AUTH,
    )
    assert r.status_code == 200
    entries = load_diary_json(diary_path).diaries[1].entries
    assert [e.user_trial_translation for e in entries] == ["", "my C"]


def test_trials_reject_mismatched_sentences(client, diary_path):  # noqa: F811
    r = client.post(
        "/api/diary/2026-05-02/trials",
        json={"trials": ["x"], "sentences": []},
        headers=AUTH,
    )
    assert r.status_code == 400


def test_generation_status_ignores_the_previous_runs_marker(
    client, diary_path, monkeypatch  # noqa: F811
):
    jobs = []
    monkeypatch.setattr(webapp._job_queue, "put_nowait", jobs.append)
    monkeypatch.setattr(webapp, "main_diary_tprs", lambda **_: None)
    log = diary_path.parent / "output.log"
    log.write_text("=== Generation finished ===\n")

    def running():
        status = client.get("/api/generate/status", headers=AUTH).get_json()
        return status["running"]

    assert running() is False
    assert client.post("/api/generate", headers=AUTH).status_code == 200
    assert running() is True
    jobs.pop()()
    assert running() is False
    assert log.read_text().endswith("=== Generation finished ===\n")
