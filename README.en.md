# mac-key-input

[中文 README](README.md)

**Help ordinary AI agents that cannot type commands inside a UU remote desktop.** The goal is to close the gap with Skydive specifically in remote keyboard input, not to reproduce all of its computer-use capabilities or speed. When an agent can see the remote Windows desktop and move the mouse, yet cannot type into its terminal, clipboard-based input and ordinary text injection may fail. This small macOS Swift CLI and agent skill supplies authorized native keyboard events as a fallback. It maps printable ASCII to ANSI virtual key codes and posts key-down/key-up events with CoreGraphics. No clipboard access, keylogging, or network calls.

## Setup

Install the Xcode Command Line Tools, then run:

```bash
scripts/mac-key-input --self-test
scripts/mac-key-input --binary-path
scripts/mac-key-input --request-access
```

In System Settings → Privacy & Security → Accessibility, add the executable returned by `--binary-path` using the + button and Cmd+Shift+G. Enable it yourself only if you trust your locally built helper. Run `--check` to verify posting access. Moving or rebuilding may require reauthorization. Never bypass a denied permission. You can revoke access in the same settings panel.

## Usage

Choose ABC/US input source, focus an authorized target field and verify the app bundle identifier. Other IMEs may intercept key events, so the CLI refuses text input by default. With explicit user permission, add `--auto-abc` before `--type` or `--key` to temporarily select an already-enabled ABC/US input source; it verifies the source before sending and attempts restoration only if the target remains foreground and the source has not changed. If switching fails, stop. It never enables or installs new input sources. For manual Terminal use, allow a short delay to switch focus.

```bash
scripts/mac-key-input --dry-run com.netease.uuremote 'Dot-test 123'
sleep 5; scripts/mac-key-input --type com.netease.uuremote 'Dot-test 123'
```

Text supports printable ASCII (95 characters). Separate `--key APP RETURN|BACKSPACE|UP|DOWN|LEFT|RIGHT|SHIFT|ESCAPE` actions are available; there are no arbitrary shortcut combinations. An explicit SHIFT tap can be used for a known remote IME toggle; try the previously verified method first, observe the result, and ask the user only if safe attempts fail. If a remote app ignores Shift flags, try `--physical-shift` with harmless mixed-case and punctuation first. Return is never appended to text. The foreground-app guard is not a field guard: verify the exact destination, the result, and explicit execution authorization before sending Return to a terminal. Do not pass credentials on the command line.

See [SKILL.md](SKILL.md) for agent usage. Tested with real text, punctuation and Return in UU remote Windows Notepad. In ToDesk Windows PowerShell, explicit Shift events successfully entered a roughly 530-character download command with mixed case and URL punctuation after ordinary Shift flags failed. Other applications may differ. `scripts/smoke-test.sh` performs non-interacting tests.

MIT License.
