#!/usr/bin/env bats

load helpers

complete_target_frames() {
	# Read both synchronized-output delimiters from the attached terminal's stream.
	awk '
		BEGIN { RS = sprintf("%c", 27) }
		/^(P=1s$|\[\?2026h)/ { frame = 1; prompt = 0; navigator = 0 }
		/^(P=2s$|\[\?2026l)/ {
			if (frame && prompt) {
				target_frames++
				if (!navigator) incomplete++
			}
			frame = 0
		}
		frame && /TARGET PROMPT>/ { prompt = 1 }
		frame && /NAVIGATOR/ { navigator = 1 }
		END {
			if (!target_frames) print "No complete terminal frame reached the target prompt"
			if (incomplete) print incomplete " target frame(s) painted an empty dock"
			exit (!target_frames || incomplete)
		}
	' "$1"
}

@test "one click on a wrapped description opens its live prompt directly from work" {
	start_session 0 3
	inner set -t proof mouse on
	inner set -as terminal-features ',*:sync'
	title 0 'π > HOME: Source prompt'
	title 3 'π > TARGET: Long measurement description for a second line marker'
	work=$(inner display-message -p -t proof:0 '#{pane_id}')
	target=$(inner display-message -p -t proof:3 '#{pane_id}')
	terminal=$(inner display-message -p -t "$target" '#{pane_tty}')
	for line in {1..75}; do printf 'Old scan %03d\r\n' "$line"; done >"$terminal"
	printf 'TARGET PROMPT> ' >"$terminal"
	inner copy-mode -t "$target" \; send-keys -t "$target" -X history-top
	attach a 110 22
	outer send-keys -t a BTab
	eventually shows a 'Shift+Tab work'
	eventually shows a 'second line marker'
	dock=$(inner display-message -p -t proof '#{pane_id}')
	line=$(dock_line "$dock" 'second line marker')
	[ "$line" -gt "$(dock_line "$dock" 'Long measurement')" ]
	outer send-keys -t a Escape
	eventually is "$work" inner display-message -p -t proof '#{pane_id}'
	trace="$BATS_TEST_TMPDIR/click-terminal"
	outer pipe-pane -O -t a "exec cat > '$trace'"
	left_click a 12 "$line"
	eventually is "$target" inner display-message -p -t proof '#{pane_id}'
	eventually shows a 'TARGET PROMPT>'
	is 0 inner display-message -p -t "$target" '#{pane_in_mode}'
	eventually shows a 'NAVIGATOR'
	is "$dock" inner show-options -qv -t proof @omp_dock_pane
	complete_target_frames "$trace"
}

@test "a focused dock accepts compact clicks with tmux mouse off and ignores clicks through help" {
	new_session proof 0 3 8
	inner set-option -g mouse off
	inner source-file "$BATS_TEST_DIRNAME/../omp-tmux.conf"
	title 0 'π > CONTROL: Source agent'
	title 3 'π > FIRST: A matching sample'
	title 8 'π > SECOND: Another matching sample'
	target=$(inner display-message -p -t proof:8 '#{pane_id}')
	attach a 110 22
	outer send-keys -t a BTab
	eventually shows a 'Source agent'
	eventually shows a 'Shift+Tab work'
	dock=$(inner display-message -p -t proof '#{pane_id}')
	outer send-keys -t a Tab
	outer send-keys -l -t a 'matching'
	eventually hides a 'CONTROL'
	line=$(dock_line "$dock" SECOND)
	[ -n "$line" ]
	outer send-keys -t a F1
	eventually shows a 'Keyboard shortcuts'
	left_click a 9 "$line"
	outer send-keys -t a F1
	eventually shows a 'SECOND'
	left_click a 1 "$line"
	outer send-keys -t a F1
	eventually shows a 'Keyboard shortcuts'
	is "$dock" inner display-message -p -t proof '#{pane_id}'
	outer send-keys -t a F1
	eventually shows a 'SECOND'
	left_click a 9 "$line"
	eventually is "$target" inner display-message -p -t proof '#{pane_id}'
	is off inner show-options -gv mouse
}

scrollbar_end() {
	inner capture-pane -p -t "$1" | awk '/▐$/ { last = NR } END { if (last) print last }'
}

@test "an overflowing dock scrollbar jumps through the list without opening a session" {
	start_session {0..12}
	inner set -t proof mouse on
	for window in {0..12}; do title "$window" "π > JOB$window: Run details"; done
	title 0 'π > FIRST: First sample'
	title 12 'π > LAST: Last sample'
	attach a 110 14
	outer send-keys -t a BTab
	eventually shows a 'Shift+Tab work'
	eventually shows a 'First sample'
	dock=$(inner show-options -qv -t proof @omp_dock_pane)
	track_column=$(inner display-message -p -t "$dock" '#{pane_width}')
	track_top=$(($(dock_line "$dock" 'Keyword or session ID') + 1))
	track_bottom=$(($(dock_line "$dock" '^G group') - 1))
	eventually is "$track_top" dock_line "$dock" '▐'
	hides a 'Last sample'

	left_click a "$track_column" "$track_bottom"
	eventually shows a 'Last sample'
	eventually is "$track_bottom" scrollbar_end "$dock"
	hides a 'First sample'
	is 0 inner display-message -p -t proof '#{window_index}'
	outer send-keys -t a Down
	eventually shows a 'First sample'
	eventually is "$track_top" dock_line "$dock" '▐'

	left_click a "$track_column" "$track_bottom"
	eventually shows a 'Last sample'
	wheel_events=$(printf '\033[<%d;8;%dM' 65 "$track_top" 64 "$track_top" 64 "$track_top" 65 "$track_top")
	outer send-keys -l -t a "$wheel_events"
	is 0 inner display-message -p -t proof '#{window_index}'
	outer send-keys -t a Enter
	eventually is 11 inner display-message -p -t proof '#{window_index}'

	outer send-keys -t a BTab
	eventually shows a 'Shift+Tab work'
	outer send-keys -l -t a 'first sample'
	eventually shows a 'First sample'
	eventually hides a '▐'
	outer send-keys -t a Escape
	eventually shows a '▐'
}
