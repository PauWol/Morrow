# Morrow design system

## Visual thesis

A calm study desk in the morning: warm paper, espresso ink, a muted botanical accent, and enough whitespace to make the next action obvious. The product should feel encouraging without resembling an arcade, dashboard template, or social leaderboard.

## Color tokens

| Token | Hex | Role |
|---|---|---|
| Canvas | `#F8F5EF` | Main window background |
| Sidebar | `#F0E8DC` | Navigation surface |
| Paper | `#FFFCF7` | One primary mission surface and modal surfaces |
| Ink | `#342D28` | Primary text |
| Muted | `#6D6259` | Supporting text |
| Faint | `#71665C` | Quiet labels and metadata |
| Line | `#E6DDD1` | Separators and subtle borders |
| Cocoa | `#765744` | Primary action and brand accent |
| Cocoa dark | `#5C4133` | Pressed primary action |
| Sage | `#5D6A53` | Learning progress and completed states |

Do not add gradients, glow, glass, neon colors, or decorative shadows. Use color to communicate action, progress, and selection only.

## Typography

- Headings: a platform serif face (`Noto Serif`, with system fallback), used sparingly for an editorial, unhurried tone.
- Interface text: platform sans-serif, 11–13 px for controls and supporting information.
- Timer: serif numerals, large and centered, with no competing decoration.
- Avoid all-caps except for short metadata labels; keep letter spacing subtle.

## Layout and spacing

- 4 px base spacing rhythm.
- Main sidebar: approximately 220 px, with one active navigation treatment.
- Main content: generous horizontal margins and clear vertical section separation.
- Use proximity and dividers before introducing containers.
- Reserve bordered paper surfaces for the current mission and dialogs; task lists remain rows rather than a stack of cards.

## Brand treatment

- The sidebar wordmark sits on a subtle lighter-paper plate with a thin warm outline, separating the brand from navigation without repeating the launcher icon.
- Keep the plate quiet: no shadow, gradient, decorative icon, or extra tagline.

## Shape and material

- Small controls: 6–8 px radius.
- Main mission and dialog surfaces: 12–15 px radius.
- Borders: 1 px warm neutral line.
- Shadows: none in the primary interface.
- No stock imagery or ornamental illustration in the learning flow.

## Motion and interaction

- Focus mode stays visually still. The only continuous movement is the timer/progress indicator, which communicates remaining time.
- Break mode uses the same calm surface and a changed label/accent; no distracting ambient animation.
- Modal action buttons alone receive a subtle 125 ms color transition on hover and press. Dashboard actions keep their quieter, largely static treatment.
- A completed focus block may show one small, non-modal completion notice with a brief fade/scale entrance and a 2.8-second lifetime; no confetti, sound, or looping animation.
- Use clear pressed and disabled states. Navigation selection is indicated by a muted surface and stronger text, not a bright badge.
- Dialog headers, fields, buttons, and popup menus use the same warm paper/sidebar/cocoa palette; do not allow the Basic style's default black popup or dialog surfaces to show through.
- Dialog action rows sit inside the same horizontal content inset as their fields and retain visible space below the buttons; footer controls must never touch or clip at the dialog edge.
- Button labels are optically centred in both axes unless the control intentionally uses a leading icon-and-label composition.
- Closing the focus dialog dismisses only the overlay; it does not stop or reset a session. The tray is the return path when the main window is hidden.
- Keyboard shortcuts are available for all five sections.

## Content hierarchy

1. Current task and the action to begin focus.
2. Today's useful progress: focus time, streak, completed tasks.
3. Weekly rhythm and broader goals.
4. Reward balance and historical detail on their own pages.

## Empty and success states

- Empty learning plan: explain the next action and provide one path to create a goal.
- Empty reward list: prompt the user to define an activity they want to earn time for.
- Successful task actions: use one understated status strip. Completed focus blocks may use the short completion notice described above; do not throw confetti or interrupt the workflow.
- Destructive reset: place it in a clearly separated Danger Zone and require an explicit typed confirmation.

## Accessibility notes

- Preserve text labels alongside navigation glyphs.
- Keep primary text dark on light surfaces and use muted text only for secondary information.
- Keep controls reachable with keyboard navigation and do not rely on color alone for selected or completed state.
- Prefer stillness over animation; this is a focus tool.

## Audio reminders

Audio cues are brief, original WAV chimes rather than spoken messages. They are intentionally limited to useful transitions: five minutes remaining, one minute remaining, focus-block completion and break completion. The user can disable them in Settings. No tick sounds or repeated prompts are used.
