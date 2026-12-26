from datetime import datetime, timedelta, timezone

from morrow.store import Store


def stamp(day_offset: int = 0, hour: int = 12) -> str:
    day = datetime.now().astimezone().date() + timedelta(days=day_offset)
    zone = datetime.now().astimezone().tzinfo or timezone.utc
    return datetime(day.year, day.month, day.day, hour, 0, tzinfo=zone).isoformat(timespec="seconds")


def test_goal_task_and_completion(tmp_path):
    store = Store(tmp_path / "test.sqlite3")
    goal_id = store.create_goal("Physics", "Mechanics")
    task_id = store.create_task(goal_id, "Solve three problems", estimated_minutes=25)

    assert store.list_goals()[0]["taskCount"] == 1
    assert store.list_tasks()[0]["id"] == task_id
    assert store.complete_task(task_id) is True
    assert store.reward_balance_seconds() == 120
    assert store.complete_task(task_id) is False
    assert store.reward_balance_seconds() == 120
    assert store.list_tasks() == []
    assert store.list_tasks(include_completed=True)[0]["completed"] is True
    store.close()


def test_focus_time_earns_one_third_after_five_minutes(tmp_path):
    store = Store(tmp_path / "test.sqlite3")
    goal_id = store.create_goal("Physics")
    task_id = store.create_task(goal_id, "Recall Newton's laws")

    result = store.record_focus_session(task_id, 25 * 60, stamp(), stamp(), True)
    assert result["earnedSeconds"] == 500
    assert store.reward_balance_seconds() == 500

    short = store.record_focus_session(task_id, 4 * 60, stamp(), stamp(), False)
    assert short["earnedSeconds"] == 0
    assert store.statistics()["totalMinutes"] == 29
    store.close()


def test_reward_redemption_cannot_overdraw_bank(tmp_path):
    store = Store(tmp_path / "test.sqlite3")
    category_id = store.create_reward_category("Gaming")
    start = stamp()
    store.record_focus_session(None, 45 * 60, start, stamp(), True)

    ok, _ = store.redeem_reward(category_id, 10)
    assert ok is True
    assert store.reward_balance_seconds() == 300

    ok, message = store.redeem_reward(category_id, 6)
    assert ok is False
    assert "not enough" in message.lower()
    store.close()


def test_streak_milestone_is_awarded_once(tmp_path):
    store = Store(tmp_path / "test.sqlite3")
    goal_id = store.create_goal("Physics")
    task_id = store.create_task(goal_id, "Daily practice")

    for day_offset in (-2, -1, 0):
        start = stamp(day_offset, 9)
        end = stamp(day_offset, 9)
        store.record_focus_session(task_id, 15 * 60, start, end, True)

    assert store.statistics()["streakDays"] == 3
    # Third-day milestone is 15 minutes, plus the 3 x 5 minutes earned from study.
    assert store.reward_balance_seconds() == (3 * 300) + 900

    store.record_focus_session(task_id, 15 * 60, stamp(0, 15), stamp(0, 15), True)
    assert store.reward_balance_seconds() == (4 * 300) + 900
    store.close()


def test_unused_reward_time_is_returned_and_net_spend_is_correct(tmp_path):
    store = Store(tmp_path / "test.sqlite3")
    category_id = store.create_reward_category("Reading")
    timestamp = stamp()
    store.record_focus_session(None, 60 * 60, timestamp, timestamp, True)

    ok, _ = store.redeem_reward(category_id, 15)
    assert ok is True
    assert store.reward_balance_seconds() == 5 * 60

    store.refund_reward(category_id, 9 * 60)
    assert store.reward_balance_seconds() == 14 * 60
    category = store.list_reward_categories()[0]
    assert category["spentSeconds"] == 6 * 60
    store.close()


def test_clear_all_removes_all_data_and_resets_ids(tmp_path):
    store = Store(tmp_path / "test.sqlite3")
    goal_id = store.create_goal("Physics")
    task_id = store.create_task(goal_id, "Review momentum")
    category_id = store.create_reward_category("Gaming")
    timestamp = stamp()
    store.record_focus_session(task_id, 25 * 60, timestamp, timestamp, True)
    assert store.reward_balance_seconds() > 0

    store.clear_all()

    assert store.list_goals() == []
    assert store.list_tasks(include_completed=True) == []
    assert store.list_reward_categories() == []
    assert store.recent_sessions() == []
    assert store.statistics()["totalMinutes"] == 0
    assert store.statistics()["rewardMinutes"] == 0
    assert store.create_goal("Fresh start") == 1
    store.close()


def test_task_completion_can_be_reversed_and_bonus_is_reversed(tmp_path):
    store = Store(tmp_path / "test.sqlite3")
    goal_id = store.create_goal("Physics")
    task_id = store.create_task(goal_id, "Solve three energy problems")

    changed, delta = store.set_task_completed(task_id, True)
    assert changed is True
    assert delta == 120
    assert store.reward_balance_seconds() == 120
    assert store.list_tasks(include_completed=True)[0]["completed"] is True

    changed, delta = store.set_task_completed(task_id, False)
    assert changed is True
    assert delta == -120
    assert store.reward_balance_seconds() == 0
    assert store.list_tasks(include_completed=True)[0]["completed"] is False

    # Repeating the same state is idempotent and cannot farm reward minutes.
    changed, delta = store.set_task_completed(task_id, False)
    assert changed is False
    assert delta == 0
    assert store.reward_balance_seconds() == 0
    store.close()


def test_reopening_task_after_spending_bonus_offsets_future_earnings(tmp_path):
    store = Store(tmp_path / "test.sqlite3")
    goal_id = store.create_goal("Physics")
    task_id = store.create_task(goal_id, "Explain induction")
    category_id = store.create_reward_category("Gaming")

    assert store.set_task_completed(task_id, True) == (True, 120)
    assert store.redeem_reward(category_id, 2)[0] is True
    assert store.reward_balance_seconds() == 0

    assert store.set_task_completed(task_id, False) == (True, -120)
    # The reversal is a small ledger debt. New earnings first cover it.
    stamp_value = stamp()
    store.record_focus_session(None, 6 * 60, stamp_value, stamp_value, True)
    assert store.reward_balance_seconds() == 0

    stamp_value = stamp()
    store.record_focus_session(None, 6 * 60, stamp_value, stamp_value, True)
    assert store.reward_balance_seconds() == 120
    store.close()
