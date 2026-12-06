#!/usr/bin/env bats
# The status grid as drawn on real attached clients.
# shellcheck disable=SC2154 # root, helper, socket and session_id come from helpers.bash

load helpers

@test "a fleet wider than the terminal wraps into rows above a summary" {
	start_session 0 1 2 3 4
	attach a 80 24
	refresh
	eventually is 3 height
	eventually row_contains a 3 1 '4:'
	first=$(row a 3 0)
	[ "${first:3:2}" = '0:' ]
	[ "${first:23:2}" = '1:' ]
	[ "${first:43:2}" = '2:' ]
	[ "${first:63:2}" = '3:' ]
	summary=$(row a 3 2)
	case $summary in *'!0 ?0 +0 ^0 ✓0 5 windows A u/w/d/p/x ['*'] '*) ;; *) false ;; esac
	[[ $summary =~ [0-9][0-9]:[0-9][0-9]$ ]]
}

@test "cells show agent state, priority and unseen bell independently" {
	start_session 0 1 2 3 4
	title 0 'π ! Pick a name'
	title 1 'π ⠋ compute π value'
	title 2 'π > Resting'
	title 4 'π ! Choose'
	inner set-option -w -t proof:4 @omp_priority high
	attach a 80 24
	ring 4
	refresh
	eventually row_contains a 3 2 '?2 +1 ^1'
	eventually is '?  0:Pick a name    ' cell a 3 0 0 20
	[ "$(cell a 3 0 1 20)" = '⠋  1:compute π val… ' ]
	[ "$(cell a 3 0 2 20)" = '·  2:Resting        ' ]
	[ "$(cell a 3 0 3 20)" = '   3:w3             ' ]
	[ "$(cell a 3 1 0 20)" = '?^+4:Choose         ' ]
}

@test "a waiting agent in an inactive pane marks its window and the count" {
	start_session 0 1 2 3 4
	inner split-window -d -t proof:2 'sleep 600'
	title 2.0 'π > Resting'
	title 2.1 'π ! Approve the plan'
	attach a 80 24
	refresh
	# The native row also shows the counts, so only the cell itself proves the layout drew.
	eventually is '?  2:Resting        ' cell a 3 0 2 20
	row_contains a 3 2 '?1 '
}

@test "the current cell alone is bold and underlined" {
	start_session 0 1 2 3 4
	inner select-window -t proof:2
	attach a 80 24
	refresh
	eventually row_contains a 3 1 '4:'
	styled=$(styled_row a 3 0)
	before=${styled%%2:*}
	after=${styled#*2:}
	case ${before#*1:} in *$'\e[1;4m'*) ;; *) false ;; esac
	case ${before%%1:*} in *'1;4m'* | *$'\e[1m'* | *$'\e[4m'*) false ;; esac
	case ${after#*$'\e[0m'} in *'1;4m'* | *$'\e[1m'* | *$'\e[4m'*) false ;; esac
}

@test "style options set before sourcing colour the cells without leaking attributes" {
	new_session proof 0 1 2 3 4
	inner set -g @omp_style_waiting 'fg=red,bold'
	inner source-file "$root/omp-tmux.conf"
	inner select-window -t proof:1
	title 0 'π ! Pick'
	attach a 80 24
	eventually is '?  0:Pick           ' cell a 3 0 0 20
	styled=$(styled_row a 3 0)
	before=${styled%%\?*}
	case ${before##*$'\e[0m'} in *'31m'*) ;; *) false ;; esac
	after=${styled#*\?}
	case ${after%%0:*} in *$'\e[0m'* | *$'\e[22m'*) ;; *) false ;; esac
}

@test "titles and window names are literal data that never restyle or shift neighbouring cells" {
	start_session 0 1 2 3 4
	title 0 'π ! #H #[fg=red]%H'
	inner rename-window -t proof:2 'w#[fg=red]x'
	attach a 80 24
	refresh
	eventually row_contains a 3 1 '4:'
	[ "$(cell a 3 0 0 20)" = '?  0:#H #[fg=red]%H ' ]
	[ "$(cell a 3 0 1 20 | cut -c4-5)" = '1:' ]
	[ "$(cell a 3 0 2 20)" = '   2:w#[fg=red]x    ' ]
	case $(styled_row a 3 0) in *$'\e[31m'*) false ;; esac
}

@test "the session name is literal data, whole or cut" {
	start_session 0 1 2 3 4
	attach a 80 24
	refresh
	eventually is 3 height
	inner rename-session -t "$session_id" 'x#[fg=red]y'
	eventually row_contains a 3 2 ' [x#[fg=red]y] '
	case $(styled_row a 3 2) in *$'\e[31m'*) false ;; esac
	inner rename-session -t "$session_id" 'a#[fg=red]b-long-session'
	eventually row_contains a 3 2 ' [a#[fg=red]b…] '
	case $(styled_row a 3 2) in *$'\e[31m'*) false ;; esac
}

@test "labels longer than the budget end in an ellipsis inside the cell" {
	start_session 0 1 2 3 4
	title 0 'π > abcdefghijklmn'
	title 1 'π > abcdefghijklmno'
	title 2 'π > 日本語の解析です'
	title 3 'π > 日本語の解析で'
	attach a 80 24
	refresh
	eventually row_contains a 3 1 '4:'
	[ "$(cell a 3 0 0 20)" = '·  0:abcdefghijklmn ' ]
	[ "$(cell a 3 0 1 20)" = '·  1:abcdefghijklm… ' ]
	first=$(row a 3 0)
	third=${first:40}
	[ "${third:0:12}" = '·  2:日本語の解析…' ]
	[ "${third:12:2}" = '  ' ]
	[ "${third:14:12}" = '·  3:日本語の解析で' ]
}

@test "drawing cut labels, the session name and the hints never grows the server's memory" {
	# A fixed glibc mmap threshold keeps each probe's large expansions off the heap, whose growth would
	# otherwise read as a leak. Other C libraries ignore it.
	export MALLOC_MMAP_THRESHOLD_=131072
	start_session 0 1 2 3 4
	for i in 0 1 2 4; do title "$i" 'π > abcdefghijklmnopqrstuvwxyz'; done
	# Window 3 has no omp title, so its cells cut the window name.
	inner rename-window -t proof:3 abcdefghijklmnopqrstuvwxyz
	inner rename-session -t proof a-very-long-session
	attach a 80 24 a-very-long-session
	refresh
	eventually is 3 height a-very-long-session
	# Every probe must really cut, or a version that leaks would pass without being exercised.
	grid_row=$(inner display-message -p '#{E:status-format[0]}')
	summary_row=$(inner display-message -p '#{E:status-format[2]}')
	native_row=$(inner display-message -p '#{W:#{E:window-status-format}}')
	printf 'grid %s\nsummary %s\nnative %s\n' "$grid_row" "$summary_row" "$native_row"
	case $grid_row in *'0:abcdefghijklm…'*'3:abcdefghijklm…'*) ;; *) false ;; esac
	case $summary_row in *' [a-very-long…] '*) ;; *) false ;; esac
	case $native_row in *'0:abcdefghijklmnopqrs…'*'3:abcdefghijklmnopqrs…'*'4:abcdefghijklmnopqrs…'*) ;; *) false ;; esac
	# On tmux before 3.7 the summary's single cut leaks about 0.9 MB per 20000 expansions, and a
	# row of cut cells about 7 MB. Pages freed by a larger probe would absorb a smaller probe's
	# leak, so the smallest runs first.
	hints=$(growth 100 '#{E:@omp_sum_hints}')
	summary=$(growth 100 '#{E:@omp_sum_session}')
	native=$(growth 40 '#{W:#{E:window-status-format}}')
	grid=$(growth 40 '#{E:status-format[0]}')
	echo "growth in kB: hints $hints, summary $summary, native $native, grid $grid"
	[ "$hints" -lt 500 ]
	[ "$summary" -lt 500 ]
	[ "$native" -lt 500 ]
	[ "$grid" -lt 500 ]
}

@test "state, priority, bell and label changes never move cells or resize the bar" {
	start_session 0 1 2 3 4
	attach a 80 24
	refresh
	eventually row_contains a 3 1 '4:'
	title 0 'π ⠋ a much longer working label than fits'
	title 1 'π ! x'
	inner set-option -w -t proof:2 @omp_priority high
	ring 3
	eventually row_contains a 3 2 '?1 +1 ^1'
	eventually row_contains a 3 0 '0:'
	first=$(row a 3 0)
	[ "${first:3:2}" = '0:' ]
	[ "${first:23:2}" = '1:' ]
	[ "${first:43:2}" = '2:' ]
	[ "${first:63:2}" = '3:' ]
	[ "$(height)" = 3 ]
}

@test "each client width pages independently and follows the selected window" {
	start_session 0 9 $(seq 101 132)
	inner select-window -t proof:132
	title 0 'π ! Waiting far away'
	attach a 244 76
	attach b 80 24
	refresh
	eventually is 4 height
	eventually row_contains b 4 3 'page 4/4'
	eventually row_contains a 4 3 'page 2/2'
	row_contains b 4 3 '?1 '
	row_contains b 4 0 '126:'
	row_contains b 4 2 '132:'
	inner select-window -t proof:101
	eventually row_contains b 4 3 'page 1/4'
	row_contains b 4 0 '101:'
	eventually row_contains a 4 3 'page 1/2'
}

@test "prefix A r applies changed layout settings" {
	start_session 0 1 2 3 4
	attach a 80 24
	refresh
	eventually is 3 height
	inner set -g @omp_max_rows 2
	pick a r
	eventually is 2 height
	eventually row_contains a 2 1 'page 1/2'
}

@test "sourcing the configuration lays out clients already attached" {
	start_session 0 1 2 3 4
	attach a 80 24
	inner source-file "$root/omp-tmux.conf"
	eventually is 3 height
	eventually row_contains a 3 1 '4:'
}

@test "a short terminal keeps one row and pages beside the counts" {
	start_session $(seq 0 9)
	inner select-window -t proof:9
	attach a 80 9
	refresh
	eventually row_contains a 1 0 'page 5/5'
	only=$(row a 1 0)
	[ "${only:3:2}" = '8:' ]
	[ "${only:23:2}" = '9:' ]
	case $only in *' !0  ?0  +0  ^0  ✓0  page 5/5 10 windows') ;; *) false ;; esac
}

@test "a terminal too narrow for a cell shows only the current window" {
	start_session $(seq 0 19)
	inner select-window -t proof:7
	attach a 30 9
	refresh
	# The native row also contains " 7:w7", so only the compact cell's exact start proves the layout drew.
	eventually starts a 1 0 '    7:w7'
	only=$(row a 1 0)
	case $only in *' 6:'* | *' 8:'*) false ;; esac
	case $only in *' !0  ?0  +0  ^0  ✓0 ') ;; *) false ;; esac
}

@test "an invalid option keeps the last layout and says why" {
	start_session 0 1 2 3 4
	attach a 80 24
	refresh
	eventually is 3 height
	inner set -g @omp_max_rows x
	refresh || true
	eventually is 1 messages_with 'omp-tmux: @omp_max_rows must be a positive integer'
	[ "$(height)" = 3 ]
}

@test "a superseded request never publishes" {
	start_session 0 1 2 3 4
	attach a 80 24
	refresh
	eventually is 3 height
	inner set -g @omp_max_rows 2
	inner set-option -t proof @omp_layout_request newer
	"$helper" publish "$socket" "$session_id" older
	[ "$(height)" = 3 ]
}

@test "a refresh exceeding two seconds is stopped and leaves the layout" {
	start_session 0 1 2 3 4
	attach a 80 24
	refresh
	eventually is 3 height
	inner set -g @omp_max_rows 2
	real_tmux=$(command -v tmux)
	mkdir "$BATS_TEST_TMPDIR/shim"
	cat >"$BATS_TEST_TMPDIR/shim/tmux" <<-EOF
		#!/bin/sh
		for argument; do
			[ "\$argument" != source-file ] || exec sleep 47
		done
		exec "$real_tmux" "\$@"
	EOF
	chmod +x "$BATS_TEST_TMPDIR/shim/tmux"
	start=$(date +%s)
	PATH="$BATS_TEST_TMPDIR/shim:$PATH" "$helper" refresh "$socket" "$session_id" || true
	[ $(($(date +%s) - start)) -le 4 ]
	[ "$(height)" = 3 ]
	eventually is 1 messages_with 'omp-tmux: layout refresh exceeded 2 seconds'
	eventually no_process 'sleep 47'
}

# The @omp_state pane option, written by omp-telegram, colours idle cells by window state.
@test "state values colour idle cells with their own glyphs" {
	start_session 0 1 2 3 4 5
	inner set-option -p -t proof:0.0 @omp_state urgent
	inner set-option -p -t proof:1.0 @omp_state reply
	inner set-option -p -t proof:2.0 @omp_state sleeping
	inner set-option -p -t proof:3.0 @omp_state 'done'
	inner set-option -p -t proof:4.0 @omp_state upstream
	title 0 'π > Burning'
	title 1 'π > Decide'
	title 2 'π > On a job'
	title 3 'π > Mapped'
	title 4 'π > On a PR'
	attach a 80 24
	refresh
	eventually row_contains a 3 2 '!1 ?1 +0 ^0 ✓1'
	[ "$(cell a 3 0 0 20)" = '!  0:Burning        ' ]
	[ "$(cell a 3 0 1 20)" = '?  1:Decide         ' ]
	[ "$(cell a 3 0 2 20)" = '⏲  2:On a job       ' ]
	[ "$(cell a 3 0 3 20)" = '✓  3:Mapped         ' ]
	[ "$(cell a 3 1 0 20)" = '↑  4:On a PR        ' ]
	[ "$(cell a 3 1 1 20)" = '   5:w5             ' ]
}

@test "a window takes the first state any of its panes holds, in precedence order" {
	start_session 0 1 2 3 4 5 6 7
	inner split-window -d -t proof:0 'sleep 600'
	inner split-window -d -t proof:1 'sleep 600'
	inner split-window -d -t proof:2 'sleep 600'
	inner split-window -d -t proof:3 'sleep 600'
	inner split-window -d -t proof:4 'sleep 600'
	inner split-window -d -t proof:5 'sleep 600'
	inner split-window -d -t proof:6 'sleep 600'
	title 0.0 'π ! Choose'
	title 0.1 'π > Burning'
	inner set-option -p -t proof:0.1 @omp_state urgent
	title 1.0 'π ⠋ compute π value'
	title 1.1 'crashed away'
	inner set-option -p -t proof:1.1 @omp_state crashed
	title 2.0 'π > Decide'
	inner set-option -p -t proof:2.0 @omp_state reply
	title 2.1 'π ⠙ think'
	title 3.0 'π > On a job'
	inner set-option -p -t proof:3.0 @omp_state sleeping
	title 3.1 'π ⠦ grind'
	title 4.0 'π > On a PR'
	inner set-option -p -t proof:4.0 @omp_state upstream
	title 4.1 'π > On a job'
	inner set-option -p -t proof:4.1 @omp_state sleeping
	title 5.0 'π > Mapped'
	inner set-option -p -t proof:5.0 @omp_state 'done'
	title 5.1 'π > On a PR'
	inner set-option -p -t proof:5.1 @omp_state upstream
	title 6.0 'π > Mapped'
	inner set-option -p -t proof:6.0 @omp_state 'done'
	title 6.1 'π > Resting'
	title 7.0 'π > Resting'
	attach a 80 24
	refresh
	eventually row_contains a 3 1 '7:'
	[ "$(cell a 3 0 0 20)" = '!  0:Choose         ' ]
	[ "$(cell a 3 0 1 20)" = '✗  1:compute π val… ' ]
	[ "$(cell a 3 0 2 20)" = '?  2:Decide         ' ]
	[ "$(cell a 3 0 3 20)" = '⠦  3:On a job       ' ]
	[ "$(cell a 3 1 0 20)" = '⏲  4:On a PR        ' ]
	[ "$(cell a 3 1 1 20)" = '↑  5:Mapped         ' ]
	[ "$(cell a 3 1 2 20)" = '✓  6:Mapped         ' ]
	[ "$(cell a 3 1 3 20)" = '·  7:Resting        ' ]
}

@test "state values hide once the pane title is no longer omp's, crashed shows the reverse way" {
	start_session 0 1 2 3 4 5
	inner set-option -p -t proof:0.0 @omp_state urgent
	inner set-option -p -t proof:1.0 @omp_state crashed
	inner set-option -p -t proof:2.0 @omp_state 'done'
	inner set-option -p -t proof:3.0 @omp_state reply
	inner set-option -p -t proof:4.0 @omp_state sleeping
	inner set-option -p -t proof:5.0 @omp_state upstream
	attach a 80 24
	refresh
	eventually row_contains a 3 2 '!0 ?0 +0 ^0 ✓0'
	[ "$(cell a 3 0 0 20)" = '   0:w0             ' ]
	[ "$(cell a 3 0 1 20)" = '✗  1:w1             ' ]
	[ "$(cell a 3 0 2 20)" = '   2:w2             ' ]
	[ "$(cell a 3 0 3 20)" = '   3:w3             ' ]
	[ "$(cell a 3 1 0 20)" = '   4:w4             ' ]
	[ "$(cell a 3 1 1 20)" = '   5:w5             ' ]
	title 0 'π > Back'
	title 1 'π > Restored'
	title 2 'π > Mapped'
	title 3 'π > Decide'
	title 4 'π > On a job'
	title 5 'π > On a PR'
	refresh
	eventually row_contains a 3 2 '!1 ?1 +0 ^0 ✓1'
	[ "$(cell a 3 0 0 20)" = '!  0:Back           ' ]
	[ "$(cell a 3 0 1 20)" = '·  1:Restored       ' ]
	[ "$(cell a 3 0 2 20)" = '✓  2:Mapped         ' ]
	[ "$(cell a 3 0 3 20)" = '?  3:Decide         ' ]
	[ "$(cell a 3 1 0 20)" = '⏲  4:On a job       ' ]
	[ "$(cell a 3 1 1 20)" = '↑  5:On a PR        ' ]
}

@test "the summary counts urgent and done windows, and reply counts as waiting" {
	start_session 0 1 2 3 4
	inner set-option -p -t proof:0.0 @omp_state urgent
	inner set-option -p -t proof:1.0 @omp_state reply
	inner set-option -p -t proof:2.0 @omp_state 'done'
	inner set-option -p -t proof:3.0 @omp_state 'done'
	title 0 'π > Burning'
	title 1 'π > Decide'
	title 2 'π > Mapped'
	title 3 'π > Done again'
	attach a 80 24
	refresh
	eventually row_contains a 3 2 '!1 ?1 +0 ^0 ✓2 5 windows'
}

@test "state glyphs carry their default styles, cleared before the label" {
	start_session 0 1 2 3 4
	inner set-option -p -t proof:0.0 @omp_state urgent
	inner set-option -p -t proof:1.0 @omp_state sleeping
	inner set-option -p -t proof:2.0 @omp_state 'done'
	inner set-option -p -t proof:3.0 @omp_state crashed
	inner set-option -p -t proof:4.0 @omp_state upstream
	title 0 'π > Burning'
	title 1 'π > On a job'
	title 2 'π > Mapped'
	title 4 'π > On a PR'
	attach a 80 24
	refresh
	eventually is '↑  4:On a PR        ' cell a 3 1 0 20
	styled=$(styled_row a 3 0)
	glyph_styled "$styled" '!' '' '41m'
	glyph_styled "$styled" ⏲ '0:Burning' '46m'
	glyph_styled "$styled" ✓ '1:On a job' '44m'
	glyph_styled "$styled" ✗ '2:Mapped' '48;5;88m'
	glyph_styled "$(styled_row a 3 1)" ↑ '' '36m'
}

@test "the state styles take effect when set before sourcing and never leak past their glyph" {
	new_session proof 0 1 2 3 4
	inner set -g @omp_style_urgent 'fg=green,bold'
	inner set -g @omp_style_sleeping 'fg=magenta'
	inner set -g @omp_style_done 'fg=cyan'
	inner set -g @omp_style_crashed 'fg=red,bold'
	inner set -g @omp_style_upstream 'fg=yellow'
	inner source-file "$root/omp-tmux.conf"
	inner select-window -t proof:0
	inner set-option -p -t proof:0.0 @omp_state urgent
	inner set-option -p -t proof:1.0 @omp_state sleeping
	inner set-option -p -t proof:2.0 @omp_state 'done'
	inner set-option -p -t proof:3.0 @omp_state crashed
	inner set-option -p -t proof:4.0 @omp_state upstream
	title 0 'π > Burning'
	title 1 'π > On a job'
	title 2 'π > Mapped'
	title 4 'π > On a PR'
	attach a 80 24
	refresh
	eventually is '↑  4:On a PR        ' cell a 3 1 0 20
	styled=$(styled_row a 3 0)
	glyph_styled "$styled" '!' '' '32m'
	glyph_styled "$styled" ⏲ '0:Burning' '35m'
	glyph_styled "$styled" ✓ '1:On a job' '36m'
	glyph_styled "$styled" ✗ '2:Mapped' '31m'
	glyph_styled "$(styled_row a 3 1)" ↑ '' '33m'
}
