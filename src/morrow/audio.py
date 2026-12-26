"""Gentle, optional audio cues for focus, break and reward timers."""

from __future__ import annotations

from pathlib import Path
from typing import Final

AUDIO_FILES: Final[dict[str, str]] = {
    "heads_up": "heads_up.wav",
    "one_minute": "one_minute.wav",
    "focus_complete": "focus_complete.wav",
    "break_complete": "break_complete.wav",
}


def due_timer_cues(state: str, previous_seconds: int, remaining_seconds: int) -> tuple[str, ...]:
    """Return warning cues crossed by one timer tick.

    This is deliberately pure so threshold behavior can be tested without a Qt
    audio device. Completion cues are played by the controller when a timer
    actually reaches zero.
    """
    previous = max(0, int(previous_seconds))
    remaining = max(0, int(remaining_seconds))
    if remaining <= 0 or state not in {"focus", "break", "reward"}:
        return ()

    cues: list[str] = []
    if state == "focus" and previous > 5 * 60 >= remaining and remaining > 60:
        cues.append("heads_up")
    if previous > 60 >= remaining:
        cues.append("one_minute")
    return tuple(cues)


class AudioCuePlayer:
    """Small QSoundEffect wrapper that fails quietly when audio is unavailable."""

    def __init__(self, parent=None) -> None:
        self._effects: dict[str, object] = {}
        self._pending: set[str] = set()
        try:
            from PySide6.QtCore import QUrl
            from PySide6.QtMultimedia import QSoundEffect
        except ImportError:
            return

        sound_dir = Path(__file__).parent / "assets" / "sounds"
        for cue_name, filename in AUDIO_FILES.items():
            sound_path = sound_dir / filename
            if not sound_path.is_file():
                continue
            try:
                effect = QSoundEffect(parent)
                effect.setLoopCount(1)
                effect.setVolume(0.38)
                effect.setSource(QUrl.fromLocalFile(str(sound_path)))
                effect.statusChanged.connect(
                    lambda cue=cue_name, sound=effect: self._status_changed(cue, sound)
                )
                self._effects[cue_name] = effect
            except (RuntimeError, OSError):
                # Audio is an enhancement; it must never prevent the timer UI
                # or system tray from starting on desktops without audio output.
                continue

    @staticmethod
    def _status_name(effect: object) -> str:
        status = effect.status()
        return getattr(status, "name", str(status).rsplit(".", 1)[-1])

    def _status_changed(self, cue_name: str, effect: object) -> None:
        status = self._status_name(effect)
        if status == "Ready" and cue_name in self._pending:
            self._pending.discard(cue_name)
            effect.play()
        elif status == "Error":
            self._pending.discard(cue_name)

    def cancel_pending(self) -> None:
        """Discard cues that were waiting for their WAV file to finish loading."""
        self._pending.clear()

    def play(self, cue_name: str) -> None:
        effect = self._effects.get(cue_name)
        if effect is None:
            return
        status = self._status_name(effect)
        if status == "Ready":
            effect.stop()
            effect.play()
        elif status == "Loading":
            self._pending.add(cue_name)
