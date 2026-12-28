---
name: mac-key-input
description: Send explicitly requested printable text, individual navigation keys, single mouse clicks or vertical scrolling to a focused macOS app with native events, especially UU remote desktops where normal keyboard or mouse input does not reach the remote session. Use only when this input method is authorized and supported; not for password entry, keylogging, bypassing permissions, or arbitrary shortcuts.
---

# mac-key-input

Use native macOS keyboard or mouse events only when the user specifically requests this input method and the normal input route does not reach the target. Run from the skill directory.

## Keyboard

1. Verify the user's intended app and actual focused field with the available authorized UI observation or the user's confirmation. Obtain its bundle ID; do not guess. On remote desktops, verify the field *inside* that remote session too.
2. Run `scripts/mac-key-input --check`. If false, ask the user to grant the helper Accessibility access using the README instructions. Never circumvent a permission denial or switch to an unauthorized input channel.
3. Ensure ABC or US input source. If the user permits temporary switching, `--auto-abc` may precede `--type` or `--key` to select an already-enabled English input source, verify the switch, and attempt safe restoration. Never change the input-source list. Otherwise ask the user to switch. Dry-run the exact single-line string:
   `scripts/mac-key-input --dry-run com.example.app 'literal text'`
4. Only if authorized, send it with `--type` using exactly the same bundle ID and text. Quote the input literally; no shell interpolation. The helper checks the foreground app before every key. It cannot distinguish fields within that app; do not type if focus is uncertain.
5. Observe the resulting text instead of treating an exit code as proof. Never append Return automatically. For remote terminal commands, verify the full command and obtain authorization to execute before sending `--key … RETURN` separately.

`--key` accepts only RETURN, BACKSPACE, UP, DOWN, LEFT, RIGHT, SHIFT, ESCAPE. No arbitrary combinations. If a remote IME is not in English, try a known single Shift toggle once with the target focused, then verify the remote indicator. Prefer the user’s previously verified switch method for that specific environment; only ask the user if safe, supported options fail. Do not persist secrets or machine details in public skill files. UU accepts Shift flags; ToDesk was observed to ignore them. For ToDesk, prefer `--physical-shift` (explicit press/release, verified with a real mixed-case URL download command); retest if the environment changes. Keep the user’s verified remote-app keyboard method in available local context, separate from the macOS input source. **UU remote IME preflight:** Before typing, first inspect the remote Windows taskbar IME indicator (英 vs 中), including after focus returns. macOS ABC/US does not establish the remote IME state. If Chinese, use the verified single SHIFT toggle and inspect again. If the indicator is unclear or a candidate popup appears, stop, clear only unsubmitted text, and confirm remote English input before continuing. Always visually verify the actual command before Return. Never execute malformed input. ESCAPE may clear your own unsubmitted PowerShell input when that behavior is confirmed. Text supports the 95 printable ASCII characters, not Chinese/Unicode or embedded newlines. Do not send secrets; avoid putting them into command arguments. Stop if focus changes, text differs, permission is absent or user asks to stop.

## Mouse

For explicitly authorized pointer actions, use `scripts/mac-key-input --mouse-info` to inspect the foreground bundle identifier, global display/window bounds and pointer position; it does not send events. Verify the intended visible target via fresh UI observation, convert screenshot coordinates into global macOS **points** (including Retina scale, window origin and any screenshot crop), and verify the target is inside the foreground window. Do not guess coordinates or click through overlapping windows. Mouse actions do not require an ABC/US input source.

```bash
scripts/mac-key-input --dry-run --click com.example.app 100 200
scripts/mac-key-input --click com.example.app 100 200
scripts/mac-key-input --dry-run --scroll com.example.app 100 200 -400
scripts/mac-key-input --scroll com.example.app 100 200 -400
```

Click is a single left click. Scroll is in signed vertical pixels: positive up, negative down, absolute value at most 1200. Dry-run validates arguments and sends no events. Live commands require event-posting permission, the exact app foreground and the point in its unobscured normal window; they stop if these checks fail. Always verify actual target and result visually. Do not reinterpret a permission denial as a reason to use this fallback. No drag, modifiers, zoom, arbitrary shortcuts, or permission bypass are supported.

The executable lives in a stable local build directory; no network calls or keyboard capture. Run `scripts/mac-key-input --self-test` to validate character mapping without typing. See README for system access and manual tests.
