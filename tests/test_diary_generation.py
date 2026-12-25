"""Lesson generation must not alter lessons that already exist."""

import copy

import pytest
import yaml

from lingodiary import diary as diary_module
from lingodiary.diary_json import (
    QA,
    VARIANTS,
    DiaryDay,
    DiaryJson,
    ReviewingState,
    Sentence,
    SentenceBlock,
    VariantSet,
    load_diary_json,
    save_diary_json,
)

GENERATED = ("enhanced", "present", "future")


def _entry(index, original):
    lessons = VariantSet(reviewing=ReviewingState())
    for name in VARIANTS:
        text = original if name == "original" else f"old {name}: {original}"
        lessons.set_variant(
            name,
            SentenceBlock(
                sentence=text,
                sentence_input=f"input {index}",
                qa=[QA(question="q", answer="a")],
            ),
        )
    return Sentence(
        index=index,
        input_language_sentence=f"input {index}",
        output_language_translation=original,
        lessons=lessons,
    )


@pytest.fixture
def user(tmp_path, monkeypatch):
    """A diary with two finished days, and OpenAI replaced by local stubs."""
    config_path = tmp_path / "config.yaml"
    config_path.write_text(
        yaml.safe_dump(
            {
                "output_dir": str(tmp_path / "out"),
                "openai": {"key": "unused", "model": "unused"},
                "languages": {
                    "primary_language": "english",
                    "study_language": "norwegian",
                },
                "gender": "male",
                "tts": {"model": "piper"},
            }
        )
    )
    json_path = tmp_path / "out" / "diary.json"
    save_diary_json(
        DiaryJson(
            diaries=[
                DiaryDay(
                    date="2026/01/02", title="B", entries=[_entry(1, "Jeg gikk.")]
                ),
                DiaryDay(
                    date="2026/01/01", title="A", entries=[_entry(1, "Jeg spiste.")]
                ),
            ]
        ),
        json_path,
    )

    qa = {"1": {"question": "new q", "answer": "new a"}}
    monkeypatch.setattr(
        diary_module.TprsCreation,
        "openai_tprs",
        lambda self, sentence, all_day_sentences=None: copy.deepcopy(qa),
    )
    for name in GENERATED:
        monkeypatch.setattr(
            diary_module.TprsCreation,
            f"openai_tprs_{name}",
            lambda self, sentence, _qa, name=name: {
                f"new {name}: {sentence}": copy.deepcopy(qa)
            },
        )
    return config_path, json_path


def test_adding_a_sentence_keeps_existing_variant_sentences(user):
    config_path, json_path = user
    diary = load_diary_json(json_path)
    before = {
        day.date: copy.deepcopy(day.entries[0].lessons.to_dict())
        for day in diary.diaries
    }
    diary.diaries[0].entries.append(
        Sentence(
            index=2,
            input_language_sentence="I slept.",
            output_language_translation="Jeg sov.",
        )
    )
    save_diary_json(diary, json_path)

    diary_module.main(config_path)

    result = load_diary_json(json_path)
    for day in result.diaries:
        assert day.entries[0].lessons.to_dict() == before[day.date]

    added = result.diaries[0].entries[1].lessons
    assert added.original.sentence == "Jeg sov."
    for name in GENERATED:
        block = added.get_variant(name)
        assert block.sentence == f"new {name}: Jeg sov."
        assert [q.question for q in block.qa] == ["new q"]
