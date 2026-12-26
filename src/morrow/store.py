from __future__ import annotations

import os
import sqlite3
from datetime import date, datetime, timedelta
from pathlib import Path
from typing import Any


def local_now() -> datetime:
    return datetime.now().astimezone()


def local_iso(value: datetime | None = None) -> str:
    return (value or local_now()).isoformat(timespec="seconds")


class Store:
    """Small SQLite repository. All timestamps are stored as local, offset-aware ISO strings."""

    def __init__(self, path: str | Path | None = None) -> None:
        if path is None:
            data_dir = Path(
                os.environ.get("XDG_DATA_HOME", Path.home() / ".local" / "share")
            ) / "morrow"
            data_dir.mkdir(parents=True, exist_ok=True)
            path = data_dir / "morrow.sqlite3"
        else:
            path = Path(path)
            path.parent.mkdir(parents=True, exist_ok=True)
        self.path = Path(path)
        self.connection = sqlite3.connect(self.path)
        self.connection.row_factory = sqlite3.Row
        self.connection.execute("PRAGMA foreign_keys = ON")
        self.connection.execute("PRAGMA journal_mode = WAL")
        self._create_schema()

    def close(self) -> None:
        self.connection.close()

    def _create_schema(self) -> None:
        self.connection.executescript(
            """
            CREATE TABLE IF NOT EXISTS goals (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                title TEXT NOT NULL,
                description TEXT NOT NULL DEFAULT '',
                created_at TEXT NOT NULL,
                archived INTEGER NOT NULL DEFAULT 0
            );

            CREATE TABLE IF NOT EXISTS tasks (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                goal_id INTEGER NOT NULL REFERENCES goals(id) ON DELETE CASCADE,
                title TEXT NOT NULL,
                description TEXT NOT NULL DEFAULT '',
                estimated_minutes INTEGER NOT NULL DEFAULT 25,
                completed INTEGER NOT NULL DEFAULT 0,
                created_at TEXT NOT NULL,
                completed_at TEXT
            );

            CREATE TABLE IF NOT EXISTS focus_sessions (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                task_id INTEGER REFERENCES tasks(id) ON DELETE SET NULL,
                duration_seconds INTEGER NOT NULL,
                started_at TEXT NOT NULL,
                ended_at TEXT NOT NULL,
                completed_block INTEGER NOT NULL DEFAULT 0,
                interrupted INTEGER NOT NULL DEFAULT 0
            );

            CREATE TABLE IF NOT EXISTS reward_categories (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL UNIQUE,
                created_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS reward_ledger (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                category_id INTEGER REFERENCES reward_categories(id) ON DELETE SET NULL,
                delta_seconds INTEGER NOT NULL,
                reason TEXT NOT NULL,
                created_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS streak_awards (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                streak_start TEXT NOT NULL,
                milestone_days INTEGER NOT NULL,
                created_at TEXT NOT NULL,
                UNIQUE(streak_start, milestone_days)
            );

            CREATE INDEX IF NOT EXISTS idx_sessions_ended_at
                ON focus_sessions(ended_at);
            CREATE INDEX IF NOT EXISTS idx_tasks_goal_id
                ON tasks(goal_id);
            CREATE INDEX IF NOT EXISTS idx_ledger_created_at
                ON reward_ledger(created_at);
            """
        )
        self.connection.commit()

    # Goals and tasks -----------------------------------------------------
    def create_goal(self, title: str, description: str = "") -> int:
        cursor = self.connection.execute(
            "INSERT INTO goals(title, description, created_at) VALUES (?, ?, ?)",
            (title.strip(), description.strip(), local_iso()),
        )
        self.connection.commit()
        return int(cursor.lastrowid)

    def delete_goal(self, goal_id: int) -> None:
        self.connection.execute("DELETE FROM goals WHERE id = ?", (goal_id,))
        self.connection.commit()

    def create_task(
        self,
        goal_id: int,
        title: str,
        description: str = "",
        estimated_minutes: int = 25,
    ) -> int:
        cursor = self.connection.execute(
            """INSERT INTO tasks(
                goal_id, title, description, estimated_minutes, created_at
            ) VALUES (?, ?, ?, ?, ?)""",
            (goal_id, title.strip(), description.strip(), max(1, estimated_minutes), local_iso()),
        )
        self.connection.commit()
        return int(cursor.lastrowid)

    def set_task_completed(self, task_id: int, completed: bool) -> tuple[bool, int]:
        """Set task completion and add or reverse its 2-minute reward bonus.

        Returns (changed, reward_delta_seconds). Reopening a task reverses the
        original bonus in the ledger. If that bonus was already spent, the
        ledger can temporarily become negative; subsequent earnings pay it back.
        """
        timestamp = local_iso()
        completed = bool(completed)
        with self.connection:
            row = self.connection.execute(
                "SELECT completed FROM tasks WHERE id = ?", (task_id,)
            ).fetchone()
            if row is None or bool(row["completed"]) == completed:
                return False, 0

            reward_delta = 120 if completed else -120
            self.connection.execute(
                "UPDATE tasks SET completed = ?, completed_at = ? WHERE id = ?",
                (1 if completed else 0, timestamp if completed else None, task_id),
            )
            reason = (
                f"Task completed bonus (task_id={task_id})"
                if completed
                else f"Task completion bonus reversed (task_id={task_id})"
            )
            self.connection.execute(
                """INSERT INTO reward_ledger(category_id, delta_seconds, reason, created_at)
                   VALUES (NULL, ?, ?, ?)""",
                (reward_delta, reason, timestamp),
            )
        return True, reward_delta

    def complete_task(self, task_id: int) -> bool:
        """Backward-compatible helper for completing a task."""
        changed, _ = self.set_task_completed(task_id, True)
        return changed

    def delete_task(self, task_id: int) -> None:
        self.connection.execute("DELETE FROM tasks WHERE id = ?", (task_id,))
        self.connection.commit()

    def list_goals(self) -> list[dict[str, Any]]:
        rows = self.connection.execute(
            """SELECT g.id, g.title, g.description, g.created_at,
                      COUNT(t.id) AS task_count,
                      SUM(CASE WHEN t.completed = 1 THEN 1 ELSE 0 END) AS completed_count
               FROM goals g LEFT JOIN tasks t ON t.goal_id = g.id
               WHERE g.archived = 0
               GROUP BY g.id ORDER BY g.created_at DESC"""
        ).fetchall()
        return [
            {
                "id": row["id"],
                "title": row["title"],
                "description": row["description"],
                "taskCount": row["task_count"] or 0,
                "completedCount": row["completed_count"] or 0,
            }
            for row in rows
        ]

    def list_tasks(self, include_completed: bool = False) -> list[dict[str, Any]]:
        where = "" if include_completed else "WHERE t.completed = 0"
        rows = self.connection.execute(
            f"""SELECT t.id, t.goal_id, t.title, t.description, t.estimated_minutes,
                       t.completed, g.title AS goal_title
                FROM tasks t JOIN goals g ON g.id = t.goal_id
                {where}
                ORDER BY t.completed ASC, t.created_at ASC, t.id ASC"""
        ).fetchall()
        return [
            {
                "id": row["id"],
                "goalId": row["goal_id"],
                "title": row["title"],
                "description": row["description"],
                "estimatedMinutes": row["estimated_minutes"],
                "completed": bool(row["completed"]),
                "goalTitle": row["goal_title"],
            }
            for row in rows
        ]

    # Rewards -------------------------------------------------------------
    def create_reward_category(self, name: str) -> int:
        cursor = self.connection.execute(
            "INSERT INTO reward_categories(name, created_at) VALUES (?, ?)",
            (name.strip(), local_iso()),
        )
        self.connection.commit()
        return int(cursor.lastrowid)

    def list_reward_categories(self) -> list[dict[str, Any]]:
        rows = self.connection.execute(
            """SELECT c.id, c.name,
                      MAX(0, -COALESCE(SUM(l.delta_seconds), 0)) AS spent_seconds
               FROM reward_categories c
               LEFT JOIN reward_ledger l ON l.category_id = c.id
               GROUP BY c.id ORDER BY c.created_at ASC"""
        ).fetchall()
        return [
            {"id": row["id"], "name": row["name"], "spentSeconds": row["spent_seconds"]}
            for row in rows
        ]

    def reward_balance_seconds(self) -> int:
        row = self.connection.execute(
            "SELECT COALESCE(SUM(delta_seconds), 0) AS balance FROM reward_ledger"
        ).fetchone()
        return max(0, int(row["balance"]))

    def redeem_reward(self, category_id: int, minutes: int) -> tuple[bool, str]:
        seconds = max(0, minutes) * 60
        if seconds == 0:
            return False, "Choose a duration greater than zero."
        with self.connection:
            balance = self.reward_balance_seconds()
            category = self.connection.execute(
                "SELECT name FROM reward_categories WHERE id = ?", (category_id,)
            ).fetchone()
            if category is None:
                return False, "That reward could not be found."
            if seconds > balance:
                return False, "There is not enough time in your reward bank yet."
            self.connection.execute(
                """INSERT INTO reward_ledger(category_id, delta_seconds, reason, created_at)
                   VALUES (?, ?, ?, ?)""",
                (category_id, -seconds, f"Spent on {category['name']}", local_iso()),
            )
        return True, f"{minutes} minutes redeemed for {category['name']}."

    def refund_reward(self, category_id: int, seconds: int) -> None:
        seconds = max(0, int(seconds))
        if seconds == 0:
            return
        category = self.connection.execute(
            "SELECT name FROM reward_categories WHERE id = ?", (category_id,)
        ).fetchone()
        if category is None:
            return
        with self.connection:
            self.connection.execute(
                """INSERT INTO reward_ledger(category_id, delta_seconds, reason, created_at)
                   VALUES (?, ?, ?, ?)""",
                (category_id, seconds, f"Unused time returned from {category['name']}", local_iso()),
            )

    # Focus sessions and streaks -----------------------------------------
    def record_focus_session(
        self,
        task_id: int | None,
        duration_seconds: int,
        started_at: str,
        ended_at: str,
        completed_block: bool,
        reward_ratio: int = 3,
    ) -> dict[str, int]:
        duration_seconds = max(0, int(duration_seconds))
        earned_seconds = duration_seconds // max(1, reward_ratio) if duration_seconds >= 300 else 0
        with self.connection:
            self.connection.execute(
                """INSERT INTO focus_sessions(
                    task_id, duration_seconds, started_at, ended_at, completed_block
                ) VALUES (?, ?, ?, ?, ?)""",
                (task_id, duration_seconds, started_at, ended_at, int(completed_block)),
            )
            if earned_seconds:
                self.connection.execute(
                    """INSERT INTO reward_ledger(category_id, delta_seconds, reason, created_at)
                       VALUES (NULL, ?, ?, ?)""",
                    (earned_seconds, "Focused study", ended_at),
                )

        bonuses = self._award_streak_bonuses(ended_at)
        earned_total = earned_seconds + bonuses
        return {"earnedSeconds": earned_seconds, "streakBonusSeconds": bonuses, "totalEarned": earned_total}

    def _active_days(self) -> list[date]:
        rows = self.connection.execute(
            """SELECT substr(ended_at, 1, 10) AS local_day,
                      SUM(duration_seconds) AS total_seconds
               FROM focus_sessions GROUP BY local_day
               HAVING total_seconds >= 900
               ORDER BY local_day DESC"""
        ).fetchall()
        days: list[date] = []
        for row in rows:
            try:
                days.append(date.fromisoformat(row["local_day"]))
            except ValueError:
                continue
        return days

    def streak_details(self, today: date | None = None) -> tuple[int, str | None]:
        today = today or local_now().date()
        active = set(self._active_days())
        cursor = today if today in active else today - timedelta(days=1)
        if cursor not in active:
            return 0, None
        streak_start = cursor
        length = 0
        while cursor in active:
            length += 1
            streak_start = cursor
            cursor -= timedelta(days=1)
        return length, streak_start.isoformat()

    def _award_streak_bonuses(self, timestamp: str) -> int:
        # Bonuses are awarded once per streak, not once per session on a milestone day.
        try:
            today = date.fromisoformat(timestamp[:10])
        except ValueError:
            today = local_now().date()
        length, start = self.streak_details(today)
        if not start:
            return 0
        milestones = {3: 15 * 60, 7: 35 * 60}
        awarded = 0
        with self.connection:
            for days, seconds in milestones.items():
                if length < days:
                    continue
                exists = self.connection.execute(
                    "SELECT 1 FROM streak_awards WHERE streak_start = ? AND milestone_days = ?",
                    (start, days),
                ).fetchone()
                if exists:
                    continue
                self.connection.execute(
                    "INSERT INTO streak_awards(streak_start, milestone_days, created_at) VALUES (?, ?, ?)",
                    (start, days, timestamp),
                )
                self.connection.execute(
                    """INSERT INTO reward_ledger(category_id, delta_seconds, reason, created_at)
                       VALUES (NULL, ?, ?, ?)""",
                    (seconds, f"{days}-day learning streak", timestamp),
                )
                awarded += seconds
        return awarded

    # Statistics ----------------------------------------------------------
    def statistics(self) -> dict[str, Any]:
        today = local_now().date()
        today_key = today.isoformat()
        week_start = today - timedelta(days=6)
        rows = self.connection.execute(
            """SELECT substr(ended_at, 1, 10) AS local_day,
                      SUM(duration_seconds) AS seconds,
                      COUNT(*) AS sessions
               FROM focus_sessions
               WHERE substr(ended_at, 1, 10) >= ?
               GROUP BY local_day""",
            (week_start.isoformat(),),
        ).fetchall()
        day_map = {row["local_day"]: row for row in rows}
        week = []
        week_seconds = 0
        for offset in range(7):
            current = week_start + timedelta(days=offset)
            row = day_map.get(current.isoformat())
            seconds = int(row["seconds"] or 0) if row else 0
            week_seconds += seconds
            week.append(
                {
                    "date": current.isoformat(),
                    "label": current.strftime("%a"),
                    "minutes": seconds // 60,
                }
            )
        totals = self.connection.execute(
            """SELECT COALESCE(SUM(duration_seconds), 0) AS total_seconds,
                      COUNT(*) AS session_count
               FROM focus_sessions"""
        ).fetchone()
        completed_tasks = self.connection.execute(
            "SELECT COUNT(*) AS total FROM tasks WHERE completed = 1"
        ).fetchone()["total"]
        today_row = day_map.get(today_key)
        today_seconds = int(today_row["seconds"] or 0) if today_row else 0
        streak, streak_start = self.streak_details(today)
        return {
            "todayMinutes": today_seconds // 60,
            "weekMinutes": week_seconds // 60,
            "totalMinutes": int(totals["total_seconds"] or 0) // 60,
            "sessionCount": int(totals["session_count"] or 0),
            "completedTasks": int(completed_tasks or 0),
            "streakDays": streak,
            "streakStart": streak_start or "",
            "week": week,
            "rewardMinutes": self.reward_balance_seconds() // 60,
        }

    def recent_sessions(self, limit: int = 8) -> list[dict[str, Any]]:
        rows = self.connection.execute(
            """SELECT s.id, s.duration_seconds, s.ended_at, t.title AS task_title,
                      g.title AS goal_title
               FROM focus_sessions s
               LEFT JOIN tasks t ON t.id = s.task_id
               LEFT JOIN goals g ON g.id = t.goal_id
               ORDER BY s.ended_at DESC LIMIT ?""",
            (limit,),
        ).fetchall()
        result = []
        for row in rows:
            try:
                ended = datetime.fromisoformat(row["ended_at"])
                when = ended.strftime("%d %b · %H:%M")
            except ValueError:
                when = row["ended_at"]
            result.append(
                {
                    "id": row["id"],
                    "minutes": int(row["duration_seconds"]) // 60,
                    "taskTitle": row["task_title"] or "Independent study",
                    "goalTitle": row["goal_title"] or "",
                    "when": when,
                }
            )
        return result

    def clear_all(self) -> None:
        with self.connection:
            for table in (
                "streak_awards",
                "reward_ledger",
                "focus_sessions",
                "tasks",
                "goals",
                "reward_categories",
            ):
                self.connection.execute(f"DELETE FROM {table}")
            self.connection.execute("DELETE FROM sqlite_sequence")
