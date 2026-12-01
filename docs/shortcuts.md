# Session navigator shortcuts

With the dock visible, click an agent’s title, description or working message to jump straight to its live prompt. From the keyboard, press `Shift+Tab`, type part of a title or a window number, then press `Enter`. The dock lists OMP windows from the current `tmux` session.

Keys in the dock work directly. A footer hint such as `^G` means `Ctrl+g`. For a shortcut written as `Ctrl+b` **then** another key, press and release `Ctrl+b` first. Substitute your own `tmux` prefix if you changed it.

Press `?` in the dock to open the shortcut menu. `F1` also opens it while typing a search or group name. Use `↑` / `↓` to scroll one line, `Page Up` / `Page Down` to scroll a screen, and `Home` / `End` to jump. Press `Esc`, `?` or `F1` to return to the same selection and text. To search for a literal `?`, start the search with `/`.

## Find an agent and return to work

| Key | What it does |
| --- | --- |
| Left click | Click anywhere on a group heading to collapse or expand it and keep the keyboard in the dock. Click a session to jump to its prompt. |
| Scrollbar track | When the list overflows, click the right edge to jump to that part of the list without opening a session. |
| Mouse wheel | Scroll an overflowing list one row at a time. `Enter` opens the highlighted session. |
| `Shift+Tab` | Switch between the dock and the current work pane without resizing them or clearing the search. From fullscreen, restore the split and focus the dock. From a hidden dock, open it. |
| `Alt+z` | Give the current work pane the whole window, even if the dock has focus. Press again to restore the split and keep typing in the same pane. |
| Type, or press `/` and type | Search titles, descriptions, group names, directories, window numbers and OMP session IDs. Notification tags and badge codes also match when available. An exact window number takes priority. |
| `Backspace` | Remove one character from the search. |
| `↑` / `↓` | Move through the list. Up from the first item wraps to the last, and down from the last wraps to the first. |
| `Enter` | Open the highlighted agent. On a group heading, collapse or expand it. |
| `Esc` | Clear a nonempty search. With an empty search, return to work and leave the dock visible. |
| `Tab` | Switch between full, wrapped descriptions and compact headings. |
| `Page Up` / `Page Down` | Scroll an overlong description or live message one wrapped line at a time. |

With `tmux` mouse mode on and its default click binding, you can click the dock while typing in a work pane. With mouse mode off, press `Shift+Tab` to focus the dock before clicking. The plugin leaves your mouse setting alone.

## Group sessions and find the ones needing attention

| Key | What it does |
| --- | --- |
| `Ctrl+g` | Move the highlighted agent. Pick a saved group with `↑` / `↓`, type a new name and choose **Create**, or choose **Ungrouped** to remove it. `Enter` confirms and `Esc` cancels. |
| `←` / `→` | Collapse or expand a group in the unfiltered list. Search still finds members of folded groups. |
| `Ctrl+t` | Toggle triage ordering. Sessions needing attention come first, newest request or unread ping first. Other sessions follow from newest to oldest. |
| `Ctrl+f` | Focus the highlighted group or the highlighted agent’s group. Press again to show all groups. **Ungrouped** works too. |
| `Ctrl+a` | Show only sessions needing attention. Press again to include routine work. |
| `Ctrl+s` | Show or hide each running agent’s current working message beneath its title. This works in either view. The option starts off and is remembered for this `tmux` session. |

The dock remembers folded groups, including **Ungrouped**, when you close and reopen it in the same `tmux` session. A click, `Enter` and the arrow keys all save the same choice. Other `tmux` sessions keep their own folds.

Triage and both focus filters are remembered when you hide and reopen the dock in the same `tmux` session. The filters work together. To watch **Spectra** for requests, highlight its heading or a member, press `Ctrl+f`, then `Ctrl+a`. A running member appears automatically when it asks for input or rings an unread bell. Search stays inside the chosen focus. An empty list keeps watching without taking the keyboard.

An unread bell, a request for input or a reply, an urgent or crashed state, or manual priority counts as needing attention. A fresh ping can bring an older session to the top without moving the keyboard selection or switching work panes. Opening the window acknowledges its bell. Any remaining request keeps it in the attention group.

When the dock opens on several requests that were already pending and have no recorded time, it orders those by session age. A known OMP creation time follows the session when it resumes. For agents without one, the dock uses the window’s creation order.

For example, put windows `10` and `18` in **Spectra** by assigning each agent with `Ctrl+g`. Both window numbers stay the same. Membership follows the OMP session ID if an agent resumes in a different window. An agent needs a known OMP session ID to join a group.

## Use two live prompts

From the first agent, focus the dock with `Shift+Tab` and highlight a **different** agent. Press `Ctrl+p` to open the pair side by side. Both prompts accept input, and their original windows keep their numbers.

| Key in the paired view | What it does |
| --- | --- |
| `Ctrl+b` then `o` | Move keyboard focus to the other prompt. |
| `Ctrl+b` then `Space` | Switch between side-by-side and stacked layouts with the default `tmux` binding. |
| `Alt+z` | Give the focused prompt the whole window. Press again to see both prompts. |
| `Shift+Tab` | Close the pair and return to the source window for the focused prompt. Selecting a different numbered window also closes the pair. |

## Jump by number or open the agent menu

These default `tmux` shortcuts work with the dock visible or hidden.

| Keys | What they do |
| --- | --- |
| `Ctrl+b` then `3` | Jump straight to window `3`. Use any single window digit. |
| `Ctrl+b` then `'`, type `18`, press `Enter` | Jump to a multi-digit window without searching. |
| `Ctrl+b` then `Shift+a` | Open the agent menu. Choose `f` to focus the dock or `l` to open or close it. |

In the agent menu, `u` lists urgent windows, `w` waiting windows, `d` unseen bells, `p` manual priority and `x` completed windows. Use `h` to mark the current window as a priority or `c` to clear it. `/` searches window labels and directories on `tmux` 3.3 or later. To use the bottom grid, hide the dock and select **Show the bar** (`s`). Use `r` to lay out the grid again.
