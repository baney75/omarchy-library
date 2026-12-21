# Keep checks off the user's desktop

- Edit this checkout, not `~/.config/omarchy/plugins/sero.library`. Saving a plugin file reloads it in the running shell.
- Validate with `omarchy plugin validate .` and inspect with `omarchy agent look plugin .` (and `--set` for other states). That preview uses an isolated process without taking focus or touching live panels.
- Tests are headless: `npm test`. Never restart the user's shell, open live panels, capture monitors or inject input for verification.
- Deployment and enabling on the bar stay separate from testing. Install from the pushed repository with `omarchy plugin add https://github.com/sybil-solutions/omarchy-library.git`, or stage a symlink and report what remains if it would interrupt an active session.
