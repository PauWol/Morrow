# Changelog

## 0.1.12

### Added
- Optional gentle audio reminders for focus and reward timers: five-minute heads-up, one-minute warning, and completion chimes.
- A distinct break-complete chime so users know when to return without watching the timer.
- Persistent **Settings → Audio reminders** toggle; audio reminders are enabled by default and can be disabled at any time.
- Original, locally packaged WAV cues; playback works while Morrow is hidden in the system tray and fails silently if audio output is unavailable.

### Changed
- Timer reminders trigger only when a running timer crosses a threshold; pausing, resuming, or waking after a long system suspend does not replay a stack of missed warnings.
- Bumped application version to 0.1.12.

## 0.1.11

- Fixed sidebar page-selection flicker by making the active-page border derive from `currentPage`, not the previously focused navigation button.
- Removed colour and border transition animations from page navigation so the old selection clears and the new selection appears in one stable update.
- Centralized page changes through `navigateToPage()`, which transfers focus to the new navigation item and prevents stale visual-focus outlines after using View plan or another in-page route.
- Kept a subtle border on the active page and a separate quiet keyboard-focus outline for other navigation items.
- Removed animated focus-border transitions from the Today page's View plan action; timer and break behavior are unchanged.


## 0.1.10

- Removed visual hover fills and hover borders from the main application surface; popup action buttons retain their deliberately subtle hover/pressed feedback.
- Restored the calmer static navigation and outlined-action appearance while keeping pressed states and keyboard focus.
- Replaced the duplicated NEXT/Selected action treatment with a plain Selected status label; only unselected tasks expose the Focus action.
- Kept the completion circle as the reversible completion toggle and optically centred its checkmark inside a fixed 24 px control.
- Gave task title/description a stable minimum width and elision to prevent action controls crowding task text.


## 0.1.9

- Fixed the QML parser error in `Main.qml` at the Today page's View plan button. Two attached `Behavior` object members had been separated by a semicolon that QML rejected; they are now separate multiline object members.
- Added a regression test for this exact startup-breaking syntax pattern.

## 0.1.8

- Added a stable KDE launch wrapper that clears conflicting inherited Qt plugin, QML import and foreign Python paths before starting the PySide6 app.
- Captured launcher output, Qt/QML diagnostics, relevant environment variables and exit status in `~/.local/state/morrow/morrow.log`; failed launches produce a KDE error dialog with the log path.
- Added a standard-library bootstrap so missing/broken Qt imports are reported instead of silently ending the desktop launch.
- Switched the desktop entry to the canonical `org.morrow.morrow` icon name and added a valid user-local hicolor `index.theme` when none exists.
- Updated uninstall cleanup for the standalone launcher and the hicolor index created by Morrow.

## 0.1.7

- Replaced the uninstall-data CheckBox's implicit text/indicator layout with a fixed-width toggle and separate label, preventing the checkmark from overlapping the text.
- Softened the sidebar keyboard-focus edge and added an explicit low-contrast focus treatment to the dashboard's View plan button.
- Registered the Applications-menu icon using a direct absolute pixmap path, while retaining both short and reverse-DNS hicolor aliases for other launchers.

## 0.1.6

- Replaced the task completion glyph with a centred vector checkmark and fixed its row alignment.
- Improved the uninstall confirmation checkbox spacing and vertical alignment.
- Changed action-button mouse focus to tab-only, preventing pointer-triggered focus frames while retaining keyboard Tab navigation.
- Softened sidebar and outlined-button hover surfaces and border transitions.
- Restored the canonical `Icon=org.morrow.morrow` desktop-entry value, updated the user hicolor cache, and refreshed KDE Plasma 5/6 menu caches.
- Added a user-local pixmaps fallback copy.


## 0.1.5

- Added `~/.local/bin/morrow-uninstall` as an independent helper, install-root and data-location records, and self-uninstall from Settings.
- Added typed `UNINSTALL` confirmation and an explicit choice to keep or delete local learning data.
- Task completion can now be toggled from the check circle or Complete/Reopen action; reward bonuses reverse in the ledger when a task is reopened.
- Added restrained hover/pressed feedback to interactive navigation, task, focus and reward controls.

## 0.1.4

- Added subtle hover/pressed feedback for buttons inside popups only.
- Added a brief animated focus-completion acknowledgement when a focus block transitions into its break.
- Installed the app icon under the reverse-DNS application ID and wrote its absolute path into the generated desktop entry to fix KDE launcher/task-manager icon lookup.
- Packaged the reusable popup button QML component.

## 0.1.3

- Added a subtle paper-toned brand plate around the Morrow wordmark to separate it from navigation without repeating the app icon.
- Reserved explicit vertical space in all form/destructive dialog footers so actions have breathing room below and are not clipped against the dialog edge.
- Vertically and horizontally centred the Add reward activity label and aligned its hover treatment with the rest of the cappuccino controls.
- Switched the KDE Wayland desktop identity to `org.morrow.morrow`, using a matching reverse-DNS `.desktop` filename and StartupWMClass values.
- Updated the installer to remove the old `morrow.desktop` entry, refresh the desktop database and KDE service cache, and explain the one-time re-pin step.


## 0.1.2

- Show a persistent active-session summary in the global header and Today mission area.
- Replace the idle “Begin a focus session” action with “Return to current session” and Pause/Resume controls while a timer is active.
- Keep the selected timer available from every page after dismissing the focus dialog.
- Clarify that closing the timer overlay leaves the session on the Today page; the system tray is only needed when hiding the main window.
- Remove the redundant sidebar monogram and “STUDY, THEN UNWIND” tagline; retain a simple wordmark.
- Improve dialog readability with darker placeholder text, a clearer paper field surface, and more legible disabled actions.
- Match Qt's desktop-file identity to the `morrow.desktop` entry using the correct `morrow` basename for Wayland taskbar association.
- Refresh the KDE service cache after installing the desktop entry and icons.


## 0.1.1

- Replaced default black dialog headers, buttons, text fields and combo-box popups with a consistent cappuccino treatment.
- Made the focus dialog Close action dismiss the overlay without stopping an active timer.
- Added a KDE system tray menu with show, open-session, pause/resume, finish/skip and quit actions.
- Closing the main window during an active session now hides it to the tray when available.
- Added a Settings page and typed-confirmation Danger Zone reset.
- Added a new Morrow app icon in SVG and PNG sizes for the application, window, launcher and tray.
- Removed the vertical separators between the Today summary metrics.
- Preserved paused focus sessions when quitting the application.
- Added a data-reset regression test.
- Matched each focus preset with its own short-break duration (25/5, 50/10, 40/8).

