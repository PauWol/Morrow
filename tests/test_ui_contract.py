import tomllib
from pathlib import Path

import morrow


ROOT = Path(__file__).resolve().parents[1]
QML = (ROOT / "src/morrow/ui/Main.qml").read_text()
MAIN = (ROOT / "src/morrow/main.py").read_text()
DESKTOP = (ROOT / "packaging/org.morrow.morrow.desktop").read_text()


def test_active_session_has_a_main_window_return_path():
    assert 'visible: app.timerState !== "idle"' in QML
    assert 'text: "Return to current session"' in QML
    assert 'onClicked: window.openCurrentSession()' in QML
    assert 'text: app.timerRunning ? "Pause" : "Resume"' in QML
    assert 'window.currentSessionSummary()' in QML


def test_start_button_is_only_visible_when_no_session_is_active():
    assert 'visible: app.timerState === "idle" && app.openTasks.length > 0' in QML


def test_sidebar_does_not_repeat_the_window_icon_or_tagline():
    assert 'text: "morrow"' in QML
    assert 'STUDY, THEN UNWIND' not in QML
    assert 'text: "m"' not in QML


def test_qt_wayland_identity_matches_installed_desktop_entry():
    assert 'app.setDesktopFileName("org.morrow.morrow")' in MAIN
    assert 'StartupWMClass=org.morrow.morrow' in DESKTOP
    assert 'Icon=org.morrow.morrow' in DESKTOP
    assert (ROOT / "assets/morrow.svg").is_file()
    for size in (16, 24, 32, 48, 64, 96, 128, 256, 512):
        assert (ROOT / f"assets/icons/{size}x{size}.png").is_file()


def test_dialog_placeholders_have_explicit_readable_colors():
    assert QML.count('placeholderTextColor: "#76685D"') >= 6
    assert "control.primary || control.danger ? \"#FFFCF7\"" in (ROOT / "src/morrow/ui/PopupActionButton.qml").read_text()


def test_dialog_footers_reserve_inset_action_space():
    assert QML.count("footer: Item {\n            implicitHeight: 52") == 6
    assert QML.count("anchors.leftMargin: 22") >= 5
    assert QML.count("anchors.rightMargin: 22") >= 5
    assert QML.count("anchors.bottomMargin: 8") == 6


def test_sidebar_wordmark_has_a_separate_paper_surface():
    assert 'text: "morrow"' in QML
    assert 'color: "#F7F1E8"' in QML
    assert 'Layout.preferredHeight: 56' in QML


def test_reward_activity_button_text_is_centred():
    reward_button = QML.split('text: "Add reward activity"', 1)[1].split("Repeater {", 1)[0]
    assert "horizontalAlignment: Text.AlignHCenter" in reward_button
    assert "verticalAlignment: Text.AlignVCenter" in reward_button


def test_installer_uses_the_same_wayland_desktop_entry_id():
    installer = (ROOT / "packaging/install-desktop-entry.sh").read_text()
    assert 'APP_ID="org.morrow.morrow"' in installer
    assert '"$ROOT/packaging/${APP_ID}.desktop"' in installer
    assert '"$APP_DIR/${APP_ID}.desktop"' in installer
    assert 'rm -f -- "$APP_DIR/morrow.desktop"' in installer


def test_version_metadata_is_consistent():
    project = tomllib.loads((ROOT / "pyproject.toml").read_text())
    assert project["project"]["version"] == "0.1.12"
    assert morrow.__version__ == project["project"]["version"]


def test_popup_actions_have_hover_and_pressed_feedback():
    component = (ROOT / "src/morrow/ui/PopupActionButton.qml").read_text()
    assert "hoverEnabled: true" in component
    assert "control.hovered ? control.accentHoverColor" in component
    assert "control.down" in component
    assert "Behavior on color" in component
    assert "Behavior on border.color" in component
    assert QML.count("PopupActionButton {") >= 15


def test_dashboard_buttons_do_not_use_popup_action_component():
    dashboard = QML.split('id: focusDialog', 1)[0]
    assert "PopupActionButton {" not in dashboard


def test_focus_completion_has_a_short_nonblocking_acknowledgement():
    assert 'id: focusCompletionToast' in QML
    assert 'text: "Focus block complete"' in QML
    assert 'window.previousTimerState === "focus" && app.timerState === "break"' in QML
    assert 'interval: 2800' in QML
    assert 'duration: 170' in QML


def test_kde_installer_registers_indexed_hicolor_icon_theme():
    installer = (ROOT / "packaging/install-desktop-entry.sh").read_text()
    desktop = (ROOT / "packaging/org.morrow.morrow.desktop").read_text()
    theme = (ROOT / "packaging/hicolor-index.theme").read_text()
    assert 'APP_ID="org.morrow.morrow"' in installer
    assert 'Icon=org.morrow.morrow' in desktop
    assert 'install -m 0644 "$ROOT/packaging/hicolor-index.theme"' in installer
    assert 'apps/${APP_ID}.png' in installer
    assert 'apps/morrow.png' in installer
    assert 'gtk-update-icon-cache -f -t "$ICON_ROOT"' in installer
    assert 'kbuildsycoca6 --noincremental' in installer
    assert 'Directories=' in theme and '[scalable/apps]' in theme


def test_popup_button_component_is_included_in_wheel():
    project = (ROOT / "pyproject.toml").read_text()
    assert '"src/morrow/ui/PopupActionButton.qml" = "morrow/ui/PopupActionButton.qml"' in project


def test_task_completion_toggle_is_clickable_and_reversible():
    task_block = QML.split('id: taskCompletionToggle', 1)[1].split('ColumnLayout {', 1)[0]
    assert 'onClicked: app.setTaskCompleted(modelData.id, !modelData.completed)' in task_block
    assert 'hoverEnabled: true' not in task_block
    assert 'Layout.alignment: Qt.AlignVCenter' in task_block
    assert 'anchors.centerIn: parent' in task_block
    assert 'text: modelData.completed ? "Reopen" : "Complete"' in QML
    assert 'def setTaskCompleted(self, task_id: int, completed: bool)' in (ROOT / 'src/morrow/controller.py').read_text()


def test_installer_registers_standalone_uninstaller_and_paths():
    installer = (ROOT / 'install.sh').read_text()
    assert 'install -m 0755 "$ROOT/uninstall.sh" "$BIN_DIR/morrow-uninstall"' in installer
    assert '"$APP_CONFIG_DIR/install-root"' in installer
    assert '"$APP_CONFIG_DIR/data-dir"' in installer
    assert (ROOT / 'uninstall.sh').is_file()


def test_settings_provides_self_uninstall_with_explicit_confirmation():
    assert 'text: "Uninstall Morrow…"' in QML
    assert 'id: uninstallDialog' in QML
    assert 'text: "Type UNINSTALL to confirm."' in QML
    assert 'onClicked: app.requestUninstall(uninstallDeleteData.checked)' in QML
    assert 'checked: true' in QML
    assert 'text: "Command line: ~/.local/bin/morrow-uninstall --delete-data"' in QML


def test_version_metadata_is_0112():
    project = tomllib.loads((ROOT / 'pyproject.toml').read_text())
    assert project['project']['version'] == '0.1.12'
    assert morrow.__version__ == '0.1.12'


def test_popup_actions_keep_hover_feedback():
    popup_button = (ROOT / 'src/morrow/ui/PopupActionButton.qml').read_text()
    assert 'control.hovered' in popup_button
    assert 'control.down' in popup_button
    assert 'Behavior on color' in popup_button


def test_uninstall_dialog_requires_typed_confirmation():
    assert 'id: uninstallDialog' in QML
    assert 'enabled: uninstallConfirmField.text.trim().toUpperCase() === "UNINSTALL"' in QML
    assert 'onClicked: app.requestUninstall(uninstallDeleteData.checked)' in QML
    assert 'Standalone uninstaller: ~/.local/bin/morrow-uninstall' in QML


def test_main_surface_uses_quiet_static_button_states():
    main_surface = QML.split('// FOCUS WINDOW', 1)[0]
    assert 'hoverEnabled: true' not in main_surface
    assert 'parent.hovered' not in main_surface
    assert 'window.currentPage === modelData.page ? "#E3D8C9" : "transparent"' in main_surface
    nav = main_surface.split('id: sidebarNavigation', 1)[1].split('Item { Layout.fillHeight: true }', 1)[0]
    assert 'border.color: window.currentPage === modelData.page' in nav
    assert 'Behavior on color' not in nav
    assert 'Behavior on border.color' not in nav


def test_selected_task_is_status_text_not_a_disabled_button():
    before_selected = QML.split('text: "Selected"', 1)[0]
    selected_block = before_selected.rsplit('Text {', 1)[-1]
    assert 'visible: !modelData.completed && modelData.id === app.selectedTaskId' in selected_block
    focus_block = QML.split('text: "Focus"', 1)[0].rsplit('Button {', 1)[-1]
    assert 'visible: !modelData.completed && modelData.id !== app.selectedTaskId' in focus_block


def test_action_buttons_use_tab_focus_to_avoid_mouse_focus_flash():
    lines = QML.splitlines()
    button_lines = [i for i, line in enumerate(lines) if line.strip() in ("Button {", "delegate: Button {")]
    assert len(button_lines) >= 20
    for i in button_lines:
        following = [line.strip() for line in lines[i + 1:i + 7]]
        assert "focusPolicy: Qt.TabFocus" in following
    assert 'function navigateToPage(page)' in QML
    assert 'navigationItem.forceActiveFocus(Qt.MouseFocusReason)' in QML
    assert 'onClicked: window.navigateToPage(modelData.page)' in QML


def test_task_checkmark_is_centred_in_a_fixed_toggle():
    task = QML.split("id: taskCompletionToggle", 1)[1].split("ColumnLayout {", 1)[0]
    assert "Layout.alignment: Qt.AlignVCenter" in task
    assert "Layout.minimumWidth: 24" in task
    assert "anchors.centerIn: parent" in task
    assert "rotation: 45" in task and "rotation: -48" in task
    assert 'Accessible.name: modelData.completed ? "Reopen task" : "Complete task"' in task
    assert 'onClicked: app.setTaskCompleted(modelData.id, !modelData.completed)' in task


def test_uninstall_checkbox_has_separate_indicator_and_label_spacing():
    checkbox = QML.split("id: uninstallDeleteData", 1)[1].split('Text { text: "Type UNINSTALL', 1)[0]
    assert "checkable: true" in checkbox
    assert "Layout.preferredWidth: 18" in checkbox
    assert "Layout.alignment: Qt.AlignVCenter" in checkbox
    assert 'text: "Also permanently delete my goals, tasks, session history and reward balance."' in checkbox
    assert "Layout.fillWidth: true" in checkbox
    assert "visible: uninstallDeleteData.checked" in checkbox
    assert "TapHandler { onTapped: uninstallDeleteData.checked = !uninstallDeleteData.checked }" in checkbox
    assert "leftPadding: 28" not in checkbox


def test_launcher_uses_user_local_wrapper_and_theme_icon_name():
    desktop = (ROOT / "packaging/org.morrow.morrow.desktop").read_text()
    installer = (ROOT / "packaging/install-desktop-entry.sh").read_text()
    wrapper = (ROOT / "packaging/morrow-launch.sh").read_text()
    assert "Icon=org.morrow.morrow" in desktop
    assert 'LAUNCHER="$HOME/.local/bin/morrow-launch"' in installer
    assert 'Icon=${APP_ID}' in installer
    assert 'unset QT_PLUGIN_PATH QT_QPA_PLATFORM_PLUGIN_PATH QT_QPA_PLATFORMTHEME' in wrapper
    assert 'StartupNotify=true' in desktop


def test_startup_logs_qt_qml_load_failures():
    assert "qInstallMessageHandler(_qt_message_handler)" in MAIN
    assert "QML engine raised while loading" in MAIN
    assert "QML engine created no root window" in MAIN
    launcher = (ROOT / "src/morrow/launcher.py").read_text()
    assert "Morrow failed during startup or execution" in launcher
    project = (ROOT / "pyproject.toml").read_text()
    assert 'morrow = "morrow.launcher:main"' in project


def test_view_plan_background_has_no_navigation_transition_flash():
    view_plan = QML.split('text: "View plan"', 1)[1].split("\n                            }", 1)[0]
    assert "Behavior on color" not in view_plan
    assert "Behavior on border.color" not in view_plan


def test_all_page_changes_use_the_single_navigation_path():
    assignments = [line.strip() for line in QML.splitlines() if "window.currentPage = " in line]
    assert assignments == ["window.currentPage = nextPage"]
    for page in range(5):
        assert f'onActivated: window.navigateToPage({page})' in QML


def test_audio_reminders_are_persistently_configurable_in_settings():
    assert 'def audioRemindersEnabled(self) -> bool:' in (ROOT / "src/morrow/controller.py").read_text()
    assert '"audio/remindersEnabled", True, type=bool' in (ROOT / "src/morrow/controller.py").read_text()
    assert 'self._settings.setValue("audio/remindersEnabled", enabled)' in (ROOT / "src/morrow/controller.py").read_text()
    assert 'objectName: "audioRemindersSwitch"' in QML
    assert 'onToggled: app.setAudioRemindersEnabled(checked)' in QML
    assert "5-minute heads-up" in QML


def test_audio_reminders_are_connected_to_timer_state_transitions():
    controller = (ROOT / "src/morrow/controller.py").read_text()
    audio = (ROOT / "src/morrow/audio.py").read_text()
    assert "due_timer_cues(" in controller
    assert 'self._play_audio_cue("focus_complete")' in controller
    assert 'self._play_audio_cue("break_complete")' in controller
    assert "QSoundEffect" in audio
    assert "statusChanged.connect" in audio
