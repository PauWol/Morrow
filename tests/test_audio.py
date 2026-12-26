from __future__ import annotations

import wave
from pathlib import Path

from morrow.audio import AUDIO_FILES, due_timer_cues

ROOT = Path(__file__).resolve().parents[1]
SOUND_DIR = ROOT / "src/morrow/assets/sounds"


def test_focus_timer_plays_five_minute_and_one_minute_warnings_once_per_crossing():
    assert due_timer_cues("focus", 301, 300) == ("heads_up",)
    assert due_timer_cues("focus", 300, 299) == ()
    assert due_timer_cues("focus", 61, 60) == ("one_minute",)
    assert due_timer_cues("focus", 60, 59) == ()


def test_short_focus_sessions_skip_the_five_minute_warning():
    assert due_timer_cues("focus", 240, 239) == ()
    assert due_timer_cues("focus", 61, 60) == ("one_minute",)


def test_break_and_reward_timers_only_get_the_one_minute_warning():
    assert due_timer_cues("break", 61, 60) == ("one_minute",)
    assert due_timer_cues("reward", 61, 60) == ("one_minute",)
    assert due_timer_cues("break", 301, 300) == ()


def test_missed_thresholds_after_suspend_do_not_stack_audio_warnings():
    assert due_timer_cues("focus", 6 * 60, 0) == ()
    assert due_timer_cues("focus", 90, 0) == ()
    assert due_timer_cues("break", 5 * 60, 0) == ()


def test_audio_cue_assets_are_valid_short_mono_wav_files():
    assert set(AUDIO_FILES) == {
        "heads_up",
        "one_minute",
        "focus_complete",
        "break_complete",
    }
    for filename in AUDIO_FILES.values():
        path = SOUND_DIR / filename
        assert path.is_file()
        with wave.open(str(path), "rb") as sound:
            assert sound.getnchannels() == 1
            assert sound.getsampwidth() == 2
            assert sound.getframerate() == 44100
            duration = sound.getnframes() / sound.getframerate()
            assert 0.1 <= duration <= 1.0


def test_audio_cues_are_included_in_the_wheel_package():
    project = (ROOT / "pyproject.toml").read_text()
    for filename in AUDIO_FILES.values():
        assert f'"src/morrow/assets/sounds/{filename}"' in project
