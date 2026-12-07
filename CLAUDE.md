# Desktop Navigator — notes for working on the code

See README.md for what the app does, setup and layout. Build with `scripts/build-app.sh`
(`swift build` alone is fine for compile checks). There are no tests.

Gotchas learned the hard way:

- **Permission check goes stale.** `CGPreflightPostEventAccess()` keeps returning false for the life
  of the process if the app was launched before access was granted. `DesktopSwitcher.hasPermission`
  therefore also checks `AXIsProcessTrusted()`, which is re-evaluated each call. Don't remove it.
- **Don't test permissions from the terminal.** Running the binary directly checks the terminal's
  TCC permissions. Use `open -n -W <app> --stdout <file> --args --diagnose` (a file path;
  `--stdout /dev/stdout` makes `open` fail with -10810).
- **Keep stable code signing.** Ad-hoc signatures change every build and macOS then forgets the
  Accessibility grant. `build-app.sh` signs with the Apple Development identity.
- **Shortcut settings** live in `com.apple.symbolichotkeys` › `AppleSymbolicHotKeys`, IDs 118–133 =
  "Switch to Desktop 1–16"; `value.parameters` is `[ascii, keyCode, modifierFlags]` and the modifier
  bits equal `CGEventFlags`. An absent entry means disabled (the default). Reading it via
  CFPreferences after `CFPreferencesAppSynchronize` picks up changes made while the app runs.
- **Numbering is global across displays** (Mission Control order, full-screen spaces skipped),
  matching macOS's "Switch to Desktop N" numbering. A second display's desktop counts as one more.
- **Posting the shortcut is delayed ~0.12 s** so the closing menu doesn't swallow the keystroke.
