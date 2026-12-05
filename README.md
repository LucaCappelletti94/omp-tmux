# omp-tmux

[![CI](https://github.com/LucaCappelletti94/omp-tmux/actions/workflows/ci.yml/badge.svg)](https://github.com/LucaCappelletti94/omp-tmux/actions/workflows/ci.yml) [![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

Live tmux status grid for [Oh My Pi](https://github.com/can1357/oh-my-pi) agents.

Oh My Pi keeps each pane title updated as `π <sep> <label>`, with `>` idle, `!` waiting for input and a braille spinner while working. Every window becomes a fixed-width cell showing that state, waiting as soon as any of its panes waits, a purple `^` for manual priority, a green `+` for a bell you have not seen yet, its index and its live label. Titles travel through the pty, so no agent can ever relabel another's window.

[omp-telegram](https://github.com/LucaCappelletti94/omp-telegram) writes each turn's outcome into the pane option `@omp_state` (`urgent`, `reply`, `sleeping`, `upstream`, `done` or `crashed`) and clears it while the agent works. A window shows the first state any of its panes holds, in the order urgent red `!`, crashed dark red `✗`, waiting or reply yellow `?`, the working spinner, sleeping cyan `⏲`, upstream cyan `↑`, done blue `✓` and idle muted `·`. A state counts only while the pane title is omp's, and `crashed` only once it is not, so a dead pane stands out and a pane resumed by hand does not.

Cells wrap onto extra status rows, up to five and never more than a fifth of the terminal height, above a summary row counting urgent, waiting (a `reply` state counts as waiting), unseen bells, priority and done windows across the whole session. When the fleet still does not fit, the bar shows the page holding the current window. The layout follows resizes, attaching terminals and new, closed or moved windows by itself.

Source it from `~/.tmux.conf`, or install it with [TPM](https://github.com/tmux-plugins/tpm) as `set -g @plugin 'LucaCappelletti94/omp-tmux'`:

```
source-file ~/github/omp-tmux/omp-tmux.conf
```

Keep the Oh My Pi settings `completion.notify`, `ask.notify`, and `tui.titleState` at their defaults. `prefix A` opens a menu that marks priority (`h` set, `c` clear), opens pickers showing each window's signals and full label (`u` urgent, `w` waiting, `d` unseen bell, `p` priority, `x` done), searches windows by label or working directory (`/`, from tmux 3.3), hides or shows the bar (`s`) and lays it out again (`r`).

`@omp_max_rows` (`5`), `@omp_label_width` (`20`), `@omp_key` (`A`) and the styles `@omp_style_waiting`, `@omp_style_bell`, `@omp_style_priority`, `@omp_style_working`, `@omp_style_muted`, `@omp_style_urgent`, `@omp_style_sleeping`, `@omp_style_upstream`, `@omp_style_done`, `@omp_style_crashed` and `@omp_style_current` take effect when set before sourcing. omp-tmux owns the whole status bar, so `status-left` and `status-right` do not show. It leaves the mouse alone, best kept off for native selection and link clicking.

The layout helper in `scripts/` needs `sh`, `awk` and `pkill`. CI runs the tests on tmux 3.2a through 3.8 on Linux, on Alpine with BusyBox, and on Homebrew's tmux on macOS.
