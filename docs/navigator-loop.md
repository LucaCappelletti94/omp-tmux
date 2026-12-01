# Navigator event loop

The first local snapshot starts a full draw. A visible spinner is a `Working` signal with a cell inside the rendered viewport, including while the work pane has focus. A filtered row, a clipped signal and an empty body have no spinner. Both deadlines use monotonic time.

| Event or job | No visible spinner | Visible spinner |
| --- | --- | --- |
| Metadata due, every two seconds | Read one snapshot | Read one snapshot even if animation is due |
| The `alert-bell` hook wakes this renderer with `F12` | Read a snapshot immediately, even under a modal | Same |
| Animation due | No deadline | Draw the current 100 ms frame of the ten-frame cycle. Skip missed frames |
| Wait for input | Until metadata is due | Until the earlier deadline |
| Search starts, changes or clears | Redraw the filtered view | Same |
| Arrow, page key or view toggle | Apply navigation and redraw | Same |
| `Enter` with a selection, or `Esc` with an empty query | Attempt the pane action, keep any error for display and sample metadata immediately | Same |
| `Enter` without a selection, key release or unrelated event | Ignore | Ignore |
| Resize | Redraw at the terminal size | Same |
| Dock loses its work pane | Exit | Exit |
| `Shift+Tab` | Move the keyboard between the dock and the current work pane. From fullscreen, restore the split and focus the dock | Same |
| `Alt+z` | Toggle fullscreen for the current work pane. Keep any open dock and its selection | Same |
| Snapshot or terminal I/O fails | Return the error and restore the terminal if initialized | Same |

The roster and its pane actions read the same `tmux` working-title predicate as the grid and paired view. It accepts each [OMP title spinner style](https://github.com/can1357/oh-my-pi/blob/v19.3.0/packages/coding-agent/src/utils/title-generator.ts#L864-L883) and the static `:` separator. A frame change keeps the same window and pane IDs.

| Pane title at sampling or activation | Roster refresh | Open, pair or move to a group |
| --- | --- | --- |
| `π > label` or `π ! label` | Show the idle or waiting agent with its current status | Check the original target |
| `π` followed by a working separator and a label | Show the working agent on every frame, even in a background split | Check the same target independently of the frame |
| Ordinary shell title or unknown separator | Exclude it unless the pane has an explicit crash state | Ordinary shells cannot stand in for the selected agent |

### Pointer input and work focus

The dock requests button reports from its own terminal. The plugin leaves the `tmux` mouse option unchanged. With the default `tmux` mouse bindings and mouse mode on, a work pane can have focus when the user clicks a session. With mouse mode off, `Shift+Tab` can give the dock focus first.

| Event or job | Roster, including search, focus filters and triage | Group picker or help | Work pane, dock hidden or fullscreen |
| --- | --- | --- | --- |
| Plain left press on an agent title, visible description or live message | Open the agent drawn there using the same validated work pane as `Enter`. Leave its prompt focused and the dock open | Ignore the press. No activation through the overlay | A visible dock handles a press delivered to it. Other panes retain their mouse behavior |
| Plain left press anywhere on a visible group heading | Select the heading and toggle its members as `Enter` does. Keep the keyboard in the dock and the current work window unchanged | Ignore | A visible dock handles a press delivered to it |
| Plain left press on the scrollbar track | Select the row at the proportional position and show its page. Keep the current work window and query | Ignore | A visible dock handles a press delivered to it |
| Unmodified wheel over the list or track | When the scrollbar is visible, move the highlight one roster row per step and stop at either end. Keep the current work window and query | Ignore | A visible dock handles a wheel event delivered to it. Wheel events in work panes keep native behavior |
| Press on a field, frame, footer, empty space or an error | Ignore | Ignore | Same |
| Release, drag, motion, wheel outside a scrollable list, modified press or another button | Ignore | Ignore | Same |
| First draw, resize, query, fold, modal, viewport, bell or metadata change | Every full draw replaces the visible roster hit areas and scrollbar extent. Show the bar on the right frame edge if any roster row is offscreen and the track has at least two cells. Folded members have no target | Clear the roster targets and scrollbar | Keep ordinary input outside the dock |
| Spinner deadline or unchanged snapshot | Keep the hit areas and scrollbar from the displayed frame | No roster targets | No change |
| `Shift+Tab` | Return to the current work pane at its prompt without opening the highlighted agent | Return to work, retaining the modal | Open or focus the dock. Leave the paired view at its focused source. Pass the key through outside an OMP session |
| `Alt+z` | Zoom the last work pane in this window and give it the keyboard | Zoom the work pane, keeping the modal | Toggle the current work pane’s zoom. Restore the prior split and retain work focus on exit. A paired view zooms its focused side. Pass the key through outside OMP |

The scrollbar thumb shows how many roster rows fit and where they sit in the current projection. Group headings count as rows and collapsed members do not. A clipped description still has its heading in view. `Page Up` and `Page Down` keep scrolling the selected description, and arrow keys keep wrapping at the list ends. Jumping or scrolling the highlight resets the detail offset and redraws the viewport. The scrollbar keeps no independent scroll position and needs no mouse motion tracking.

### Opening a work window

The layout helper owns dock reservations. A click and `Enter` validate the same window and work pane. When the destination has an available reservation and the layout lock is idle, `tmux` focuses the work pane, moves the dock and selects the window in one command queue. The first visible frame of that destination contains both the dock and the live prompt.

| Event or job | Situation | Result |
| --- | --- | --- |
| Activate a work pane | Same window | Cancel copy mode on that pane and give it focus. Keep the dock in place |
| Activate a work pane | Another prepared, unshared window with an available reservation and no layout operation in flight | Focus the work pane, move the dock and select the window in the same queue |
| Activate a work pane | Dock closed, reservation absent or in use, window shared or zoomed, or layout lock held | Focus and select the original work pane. Leave layout repair or closure to the ordinary window hook |
| Activate a work pane | Target vanished | Stop before the dock swap. Report the selection error |
| Native number selection, resize, link change, pane exit, dock toggle, fullscreen or pair | Any | Keep native selection and the existing layout reconciliation. Activation does not move the dock while the helper holds its lock |
| Snapshot or spinner | Any | Keep the renderer and the pending deadlines. After activation, sample the selection and update the dock in its new window |

An activation changes the selected `tmux` window and work pane. It does not recreate the renderer, work panes or session, and it does not discard their history.

The first interior row of the roster shows the search field. An empty field hints at keyword or session ID search. The remaining rows hold results and controls as space permits. The dock receives typing only when focused. A focus change retains the query and editing state. The hardware cursor appears only while editing in the focused dock.

| Input | Idle field | Editing an empty field | Editing a nonempty field |
| --- | --- | --- | --- |
| `/` | Start editing | Append `/` | Append `/` |
| `?` | Open shortcut help | Append `?` | Append `?` |
| Other printable character without `Alt` or `Ctrl` | Start editing and append | Append | Append |
| `Backspace` | Ignore | Keep editing | Remove the last character |
| `Esc` | Return to work | Return to work | Clear the query and leave editing |
| Arrows, page keys, `Enter`, `Tab`, `Shift+Tab`, resize and timer jobs | Use the event table above | Same | Same |
| `Ctrl+b` then a window digit, or `Ctrl+b` then `'` | `tmux` handles window selection | Same | Same |

Matches are literal case-insensitive substrings of the group name, window number, title, description, directory, OMP session ID, notification tag or badge code. Typing an exact window number selects its entry among the matches. The session ID comes from [OMP’s terminal breadcrumb](https://github.com/can1357/oh-my-pi/blob/v19.1.1/docs/session.md#on-disk-layout) for the work pane. Looking up that ID’s optional notification record requires no scan of other sessions.

## Shortcut help

Help occupies the existing dock. It opens at the first shortcut and keeps the underlying selection, search text, group destination and description scroll position.

| Event or job | Roster | Editing search or a group destination | Help |
| --- | --- | --- | --- |
| `F1` | Open help | Open help | Return to the underlying view |
| `?` | Open help | Enter a literal question mark | Return to the underlying view |
| `Esc` | Use the current view’s binding | Use the field’s binding | Return without forwarding the key |
| `↑` / `↓`, `Page Up` / `Page Down`, `Home` / `End` | Use the roster bindings | Use the field’s bindings | Scroll one line, one screen or to either end. Stop at the first and last page |
| Other typing, `Enter` and dock commands | Use the roster bindings | Use the field’s bindings | Ignore. No command reaches the underlying view or a work pane |
| Resize or focus change | Recompute the viewport | Recompute the viewport and cursor | Wrap to the available width and clamp the scroll position. Hide the editing cursor |
| Metadata or bell update | Refresh the roster | Refresh and revalidate a pending move | Update the underlying view by the same rules. Keep help open at its scroll position |
| Animation | Paint visible working glyphs | Paint only visible working glyphs | Suspend spinner painting |
| `Shift+Tab`, prefix keys or dock removal | Use the native bindings and dock lifecycle | Same | Same. Closing the dock discards the open guide |

## Group navigation

Each identified OMP session belongs to at most one named group. Unassigned agents appear under **Ungrouped**. With no grouped local agents, the dock shows the ordinary flat list. Otherwise it shows nonempty named headings alphabetically, then **Ungrouped** if needed. Members keep their `tmux` window numbers and order. A heading takes one row in either view. The header counts matching agents, including those under folded headings.

| Event or job | Browse with an empty query | Search results | Move to group |
| --- | --- | --- | --- |
| `↑` or `↓` | Cycle through visible headings and agents | Cycle through matching agents | Cycle through available destinations |
| `←` or `→` | Collapse or expand the selected group. Collapsing a member selects its heading | Ignore | Ignore |
| `Enter` | Toggle a heading or open the selected agent | Open the selected agent | Recheck the original window, pane and OMP ID. Save membership, expand its destination and keep the moved agent selected if visible |
| `Ctrl+g` | On an identified agent, open its destination list. A missing ID explains why the agent cannot be moved. Ignore a heading | Same | Ignore |
| Printable text, `/`, `Backspace` | Use the search field | Search all members, including collapsed groups, in a flat list. A matching group name includes every local member | Edit the destination field. Offer matching saved names and creation of a valid new name |
| `Esc` | Return to the work pane | Clear the query, retain collapse choices | Cancel the move without changing membership, query or focus |
| `Tab`, page keys | Toggle view or scroll the selected agent’s description | Same | Ignore |
| Metadata refresh or external window switch | Keep the selection by window ID or heading name. Follow a newly active agent or its collapsed heading | Follow the existing search selection rules | Keep the original target. Cancel if it disappears, changes identity or the active window switches |
| `Ctrl+t` | Toggle the saved triage order and select the first agent when entering triage | Apply that order to the matches | Ignore |
| `Ctrl+s` | Toggle live working messages for this `tmux` session. Refresh immediately | Same | Ignore |
| Focus change, resize or animation deadline | Redraw the visible view as needed. Animate only visible working agents | Same | Redraw the picker at the new size. Show no agent spinners |
| `Shift+Tab`, native `tmux` prefix keys, removal of the dock | Follow the dock lifecycle | Same | Same. Closing the dock discards any unconfirmed edit |
| Storage or validation failure | Keep navigation available and display the error | Same | Keep the picker open on a write failure. Never report an unconfirmed move |

`↑` on the first item selects the last and `↓` on the last selects the first. An empty list has no selection. A one-item list keeps its selection.

| Event or job | Grouped roster | Search, triage or focus filters | Dock closed |
| --- | --- | --- | --- |
| Open or reopen | Load the session’s folded names before choosing the initial row. If the active agent is hidden, select its heading | Load the same names without applying them to the flat list | Keep folds until the `tmux` session ends |
| Click, `Enter`, `←` or `→` changes a fold | Save the changed set before drawing. Leave other groups alone. An unchanged fold does no write | Use the flat list’s bindings without changing folds | No action |
| Confirm a move into a folded destination | Expand and save the destination, including **Ungrouped**. Keep other folds | Remember the same expansion for the return to grouped browsing | No action |
| A group disappears or returns, membership changes elsewhere, or a window is renumbered | Retain folds by exact group name even when no local member is visible. A new name starts expanded | Keep folds while filtering | Restore by name on the next open |
| Resize, focus, metadata tick, bell, spinner, help or cancelled move | Keep folds in memory without writing | Same | No action |
| Fold write fails | Report the error and restore the saved folds when readable. Leave any confirmed membership move in place | Same | Reopen with the last saved folds |

The session option `@omp_dock_folded_groups` holds a `JSON` array of exact group names. The empty name represents **Ungrouped**. A missing option starts all groups expanded. An unreadable option shows an error and leaves the roster usable.

Membership lives under `$XDG_STATE_HOME/omp-tmux/groups`, with `~/.local/state/omp-tmux/groups` as the default. One file per OMP UUID lets different docks update unrelated sessions independently. Assignment replaces that UUID’s file atomically. Choosing **Ungrouped** removes it. No window or pane is moved, renamed or resized. A group is available while at least one saved membership uses its name, including sessions currently closed. The destination list reads those names when opened. Agent refreshes look up only the local roster. Group names are trimmed, case-sensitive text of up to 64 characters, excluding control characters and the reserved name **Ungrouped**.

Triage has two groups. Sessions requiring attention come first. An unread bell, a request for input or a reply, an urgent or crashed state, or manual priority all qualify. Within that group the most recent request or unread ping comes first, regardless of its kind. Other sessions follow from newest to oldest. Search applies the same order to its matches, including members of collapsed groups. Leaving triage restores the group headings and collapse choices.

The bell hook records each unread ping with a timestamp and a serial so repeated bells in one second stay ordered. When a request is already pending and its time is unknown, use session creation as its earliest possible time. For creation, prefer the OMP session timestamp, then the recorded `tmux` window creation time. Within each group, undated entries follow dated entries in descending numeric `tmux` window ID order. Renumbering a window does not change its age.

| Event or job | Grouped or ordinary roster | Triage, including filtered results | Group picker or help | Dock closed |
| --- | --- | --- | --- | --- |
| An inactive window rings, including another bell from an already flagged window | Record the bell and refresh the local roster | Move the matching session to the top immediately. Keep keyboard selection and work focus | Update the underlying roster without dismissing the view | Retain bell order in `tmux` for the next open |
| A session enters an attention state without a bell | Refresh the visible state on the metadata update | Rank the request with the other attention signals by recency | Update the underlying roster | Open using the available session and signal metadata |
| A bell is acknowledged or the attention state clears | Update the flags | Remove the cleared signal. Keep the session in the first group only if another signal still needs attention | Same for the underlying roster | Use the live flags on the next open |
| Typing, ordinary pane output, animation or a window renumber | Use normal roster order | Keep the attention order and session ages | Keep the current interaction | Do not invent a new signal |
| A session opens, disappears or the active window changes | Use the group navigation rules | Rebuild the two groups. Preserve an existing selection unless the user has switched windows | Revalidate a pending move | No renderer to wake |
| A bell belongs to a different session or a non-agent window | Exclude it from this roster | No unrelated entry is promoted | No change to the interaction | Do not open or focus a dock |

## Remembered view and focus

The `tmux` session owns the group folds, ordering and both focus filters. `Ctrl+t` chooses the ordering, `Ctrl+f` limits the list to one exact group, and `Ctrl+a` limits it to sessions requiring attention. Group focus includes **Ungrouped** as a choice. An unfocused dock means the work pane has the keyboard. This is independent of which sessions its filters display.

| Event or job | All sessions | Group focus | Attention focus | Both filters |
| --- | --- | --- | --- | --- |
| Open or reopen the dock | Restore this session’s order and filters before the first draw. Unset preferences select the ordinary roster | Show only group members | Show only attention signals | Show only group members with attention signals |
| `Ctrl+f` on a heading or agent | Focus its group, including a collapsed heading | Clear group focus | Focus the selected agent’s group and retain attention focus | Clear group focus and retain attention focus |
| `Ctrl+f` with no selection | Ignore | Clear group focus | Ignore | Clear group focus |
| `Ctrl+a` | Enable attention focus | Add attention focus | Clear attention focus | Clear attention focus and retain the group |
| `Ctrl+t` | Toggle triage | Sort the group | Sort the attention list | Sort the intersection |
| Membership change, move, new or closed session | Update the roster | Admit or remove the exact member, even if that leaves an empty group | Retain only attention signals | Apply both conditions |
| Request, bell, acknowledgement or return to routine work | Update the state and triage order | Same within the group | Add or remove the session as its last qualifying signal changes | Same within the group |
| Search, keyboard navigation, open or pair | Use the existing roster controls | Search and act only on visible members | Search and act only on visible signals | Search and act only on the intersection |
| Group folding | Use existing headings when browsing | Flat list independent of folds | Flat list independent of folds | Flat list independent of folds |
| Work focus, resize, live status, spinner or page key | Keep preferences | Same | Same | Same |
| Group picker or help | Keep the roster current underneath. Ignore the three preference shortcuts in the modal | Same | Same | Same |
| `Shift+Tab`, pair suspension or closing the renderer | Keep confirmed folds, ordering and filters in this `tmux` session. Search and open modals remain local to the renderer | Same | Same | Same |
| Preference write fails | Restore the saved view and show the error. Do not activate a work pane | Same | Same | Same |

`@omp_dock_triage` and `@omp_dock_attention_only` are `on` or `off`. `@omp_dock_focus_group` holds the group name, `Ungrouped` for unassigned sessions, or an empty value for all groups. Each shortcut writes only its own session option. The metadata snapshot reads these options along with the roster. A focus change resets detail scrolling, keeps a highlighted session when it still qualifies and otherwise selects the first result. Entering triage starts at the highest-ranked result. Status updates retain the selected session when present and never steal work focus. An empty scope stays active and continues to watch the full roster.

## Live working messages

Live messages are off by default. The per-session `@omp_dock_status_text` option keeps the choice when the navigator closes. `set -g @omp_dock_status_text on` enables it by default. In full and compact views, an available message appears immediately under its agent and wraps within the detail column. A group heading never has a status message.

| Event or job | Messages off | Messages on |
| --- | --- | --- |
| Metadata deadline | Do not capture any work panes | Sample the displayed viewport of local working OMP panes that pass the group and attention filters in one `tmux` batch. Recognize OMP’s working row next to its running footer |
| Input, focus or spinner frame | No status lookup | Reuse the last sample |
| Work begins, finishes or the working text changes | Render no status | Rebuild affected rows on the metadata refresh. Omit the line if the pane stops working or the working row is unavailable |
| Search, collapse, triage, resize or compact toggle | Lay out the current projection | Wrap the working text only on displayed agents and keep the selection, paging and spinner coordinates aligned |
| `Ctrl+f` or `Ctrl+a` | Rebuild the visible roster | Rebuild and sample the working messages for the chosen scope |
| `Ctrl+s` from the roster | Enable and sample | Disable and drop the displayed messages |

The [OMP working row](https://github.com/can1357/oh-my-pi/blob/v19.1.1/packages/coding-agent/src/modes/interactive-mode.ts#L9246-L9264) carries the current tool or working message. The dock uses the rendered working row and never falls back to a line from the conversation or a prior Telegram summary.

| Viewport event | Compact | Full, selected detail fits | Full, selected detail overflows |
| --- | --- | --- | --- |
| Draw or resize | Show one heading per agent and its available working message when enabled | Measure the selected entry and as many preceding entries as fit. Fill the remainder below with headings and wrapped detail lines | Keep the selected heading at the top and fill the rest with detail starting at the clamped offset |
| `PageUp` or `PageDown` | Page through an overlong working message when shown | Keep the offset at zero | Move one wrapped line in the requested direction, stopping when the first or last line is visible |
| Selection changes | Follow the heading | Show the new selection from its first line | Same |
| Switch view, filter, metadata change or action error | Apply the invalidations below and lay out again | Same | Same |
| Search, focus, activation, resize and timer jobs | Use the event tables above | Same | Same |

Descriptions and directory fallbacks wrap at the text column on grapheme boundaries, preferring word breaks. Each entry costs a heading plus its wrapped lines. A viewport with room for only a heading keeps the selected heading visible. Spinner updates reuse the coordinates from the full draw.

| Change | Invalidation |
| --- | --- |
| Entry metadata changes | Rebuild matches for the retained query and retain the selected window ID if present. Follow an external current-window change when visible. Reset detail scroll if selection changes |
| Focus changes | Redraw the focus hint and query cursor. Keep selection and scroll |
| Query changes | Rebuild matches, prefer the selected window and reset detail scroll |
| Cursor moves | Reset detail scroll for the new selection |
| Size, detail scroll, view, search mode or action error changes | Recompute the visible headings and clamp detail scroll during the draw |
| Any full draw | Replace the list of visible spinner cells and the search cursor position. Arm animation only if a working glyph fits. Pane actions, group assignments and the live-status toggle bring the metadata deadline forward |
| Animation advances | Paint only the cached working cells and restore the search cursor. Keep the query, selection and snapshot |
| Snapshot unchanged | Keep the existing display and animation schedule |
