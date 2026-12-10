#include-once
#include <WindowsSysColorConstants.au3>
global const $keybind_timers_version = "1.13"

; Columns of one $countdowns row. Row zero holds the live dialog count.
global const $COUNTDOWN_GUI = 0
global const $COUNTDOWN_END = 1
global const $COUNTDOWN_TOTAL = 2
global const $COUNTDOWN_RUNNING = 3
global const $COUNTDOWN_FLASH = 4
global const $COUNTDOWN_LABEL = 5
global const $COUNTDOWN_COMBO_H = 6
global const $COUNTDOWN_COMBO_M = 7
global const $COUNTDOWN_COMBO_S = 8
global const $COUNTDOWN_FLASH_ON = 9
global const $COUNTDOWN_FLASH_TIMER = 10
global const $COUNTDOWN_PRESET = 11
global const $COUNTDOWN_RESETZERO = 12
global const $COUNTDOWN_HIDDEN = 13
global const $COUNTDOWN_TRAYITEM = 14
global const $COUNTDOWN_MINIMAL = 15
global const $COUNTDOWN_ALPHA = 16
global const $COUNTDOWN_FADE_TIMER = 17
global const $COUNTDOWN_STEADY = 18
global const $COUNTDOWN_MINIGUI = 19
global const $COUNTDOWN_MINILABEL = 20
global const $COUNTDOWN_MINIZERO = 21
global const $COUNTDOWN_PREF = 22
global const $COUNTDOWN_TASKITEM = 23
global const $COUNTDOWN_MINITASKITEM = 24
global const $COUNTDOWN_TASK = 25
global const $COUNTDOWN_SNAPSHOT_SECTION = 26
global const $COUNTDOWN_HIIT = 27
global const $COUNTDOWN_COLUMNS = 28
global const $HIIT_FINISH_SECONDS = 5
global const $HIIT_TOTAL_MINUTES_MAX = 40
global const $HIIT_PERIOD_SECONDS_MAX = 120
global const $HIIT_REST_SECONDS_MAX = 60
global const $HIIT_GET_READY_SECONDS_MAX = 30
global $hiit_default_speech_get_ready, $hiit_default_speech_work, $hiit_default_speech_rest
global $hiit_default_pip_note
global $hiit_default_total_time, $hiit_default_work_time, $hiit_default_rest_time, $hiit_default_get_ready_time, $hiit_finish_pips, $hiit_default_pips, $hiit_default_task
global const $COUNTDOWN_PREF_PREFIX = "countdown"
global const $COUNTDOWN_FULL_HEIGHT = 82
global const $COUNTDOWN_MINI_HEIGHT = 46
global const $COUNTDOWN_READOUT_Y = 34
global const $COUNTDOWN_MINI_READOUT_Y = 4
global const $COUNTDOWN_TRANSPARENCY_DEFAULT = 33
global const $COUNTDOWN_TRANSPARENCY_MAX = 95
global const $COUNTDOWN_FADE_MS = 125
global const $COUNTDOWN_ALPHA_FULL = 255
global const $COUNTDOWN_COLOR_NORMAL = 0x000000
global const $DEFAULT_WARNING_COLOR = $COLOR_RED
global const $COUNTDOWN_FLASH_MS = 500
global const $COUNTDOWN_HOVER_MARGIN = 8
global const $COUNTDOWN_SETTLE_MS = 200
global const $COUNTDOWN_SNAPSHOT_PENDING = "[Reload]" & @LF & "pending=1" & @LF
global $countdown_reload_pending = false
global $countdown_restore_loading = false
global $countdowns[1][$COUNTDOWN_COLUMNS] = [[0]]
global const $COUNTDOWN_TIP_START = "Click to start." & @CRLF & "Right-click to reset." & @CRLF & "Double-click title to minimize."
global const $COUNTDOWN_TIP_PAUSE = "Click to pause." & @CRLF & "Right-click to reset." & @CRLF & "Double-click title to minimize."
global $countdown_msg_registered = false
global $countdown_close_gui = 0
global $countdown_press_down = false
global $countdown_input[1][2] = [[0]]
global $countdown_dragging = false
global $countdown_press_label = 0
global $countdown_press_x = 0
global $countdown_press_y = 0
global $countdown_move_gui = 0
global $countdown_title_click_gui = 0
global $countdown_title_click_timer = 0
global $keep_countdown, $countdown_corner_radius, $countdown_text_color, $countdown_background_color, $warning_color, $countdown_transparency



; Opens a countdown with a duration-specific position and optional own task.
; Reads the command and countdown globals. The first pipe separates duration
; from completion text; all later pipes and command chains belong to that task.
; Duration tokens expand at opening; task tokens expand when completion runs.
; No pipe uses the configured completion; an explicit empty task suppresses it.
; Position keys use only the trimmed lowercase duration through CleanPrefName().
; Positive seconds start immediately; other durations open a stopped timer.
; Returns OpenCountdownDialog()'s full GUI handle.
func CountDown($command)
	TrimCommandLine($command, true)
	local $completion = default
	local $separator = StringInStr($command, "|")
	if $separator then
		$completion = StringStripWS(StringMid($command, $separator+1), $STR_STRIP_ENDS)
		$command = StringLeft($command, $separator-1)
	endif
	$command = DeTokenizeString($command)
	local $parameters = StringLower(StringStripWS($command, $STR_STRIP_ENDS))
	local $pref_prefix = $COUNTDOWN_PREF_PREFIX
	if $parameters <> "" then $pref_prefix &= "_" & CleanPrefName($parameters)
	local $seconds = Int(ParseDuration($command))
	if $seconds > 0 then return OpenCountdownDialog($seconds, true, $pref_prefix, $completion)
	return OpenCountdownDialog(0, false, $pref_prefix, $completion)
endfunc


; Starts alternating exercise and rest periods in the shared countdown GUI.
; Takes HIIT() or HIIT(total|work|rest), expanding duration tokens only. Reads
; the HIIT default globals, including the global Get Ready! period; explicit
; calls require three positive durations. A Get Ready! period above zero adds
; extra seconds before the first Work period. Returns the full countdown
; window handle, or false with @error 1 for invalid durations or a failed
; window. Each row has its own workout timing map; defaults are not changed
; by running a workout. Task dispatch calls once.
func HIIT($command)
	TrimCommandLine($command, true)
	local $hiit_times[3] = [$hiit_default_total_time*60, $hiit_default_work_time, $hiit_default_rest_time]
	if StringStripWS($command, $STR_STRIP_ENDS) <> "" then
		$hiit_times = StringSplit(DeTokenizeString($command), "|", $STR_NOCOUNT)
		if UBound($hiit_times) <> 3 then return SetError(1, 0, false)
	endif
	for $hiit_part = 0 to 2
		$hiit_times[$hiit_part] = Int(ParseDuration($hiit_times[$hiit_part]))
		if $hiit_times[$hiit_part] <= 0 then return SetError(1, 0, false)
	next
	local $hiit_state[]
	$hiit_state["total"] = $hiit_times[0]
	$hiit_state["work"] = $hiit_times[1]
	$hiit_state["rest"] = $hiit_times[2]
	$hiit_state["ready"] = $hiit_default_get_ready_time
	$hiit_state["remaining"] = $hiit_times[0]
	$hiit_state["end"] = _DateAdd("s", $hiit_times[0]+$hiit_state["ready"], _NowCalc())
	$hiit_state["phase"] = ""
	$hiit_state["second"] = -1
	local $hiit_first = $hiit_times[0] < $hiit_times[1] ? $hiit_times[0] : $hiit_times[1]
	if $hiit_state["ready"] > 0 then $hiit_first = $hiit_state["ready"]
	local $hiit_gui = OpenCountdownDialog($hiit_first, true, "hiit_default", $hiit_default_task)
	if not $hiit_gui then return SetError(1, 0, false)
	local $hiit_index = CountDownGuiIndex($hiit_gui)
	$countdowns[$hiit_index][$COUNTDOWN_HIIT] = $hiit_state
	HIITConfigureWindow($hiit_index)
	HIITTick($hiit_index)
	return $hiit_gui
endfunc


; Loads the defaults used by HIIT() without modifying the preference file.
; Reads ini_path and my_name. Updates the HIIT preference globals; total,
; work and rest default to integer 4 minutes, 40 seconds and 20 seconds.
; Get Ready! defaults to 10 seconds; values outside 0..30 use 10 seconds.
; Invalid integers or values outside 1..40 minutes, 1..120 Work seconds or
; 1..60 Rest seconds use these defaults. Finish pips default to ON, Work
; pips to OFF and completion to empty text. Returns true. GetPrefs() and Options call it;
; running workouts retain their durations and read both pip switches at
; each tick. Also prepares hiit_default_pip_note for shared SystemBeep playback.
func ReadHIITPreferences()
	local $hiit_defaults[3][3] = [["hiit_default_total_time", 4, $HIIT_TOTAL_MINUTES_MAX], _
		["hiit_default_work_time", 40, $HIIT_PERIOD_SECONDS_MAX], ["hiit_default_rest_time", 20, $HIIT_REST_SECONDS_MAX]]
	local $hiit_values[3]
	for $hiit_part = 0 to 2
		local $hiit_value = KeyBindIniRead($ini_path, $my_name, $hiit_defaults[$hiit_part][0], $hiit_defaults[$hiit_part][1])
		if not StringIsInt($hiit_value) or Number($hiit_value) < 1 or Number($hiit_value) > $hiit_defaults[$hiit_part][2] then $hiit_value = $hiit_defaults[$hiit_part][1]
		$hiit_values[$hiit_part] = Int($hiit_value)
	next
	$hiit_default_total_time = $hiit_values[0]
	$hiit_default_work_time = $hiit_values[1]
	$hiit_default_rest_time = $hiit_values[2]
	local $hiit_ready_default = KeyBindIniRead($ini_path, $my_name, "hiit_default_get_ready_time", 10)
	if not StringIsInt($hiit_ready_default) or Number($hiit_ready_default) < 0 then $hiit_ready_default = 10
	if Number($hiit_ready_default) > $HIIT_GET_READY_SECONDS_MAX then $hiit_ready_default = 10
	$hiit_default_get_ready_time = Int($hiit_ready_default)
	$hiit_finish_pips = IniReadCheckBoxValue($ini_path, $my_name, "hiit_default_finish_pips", $ON)
	$hiit_default_pips = IniReadCheckBoxValue($ini_path, $my_name, "hiit_default_pips", $OFF)
	$hiit_default_task = KeyBindIniRead($ini_path, $my_name, "hiit_default_task", "")
	$hiit_default_pip_note = ParseToneNote(ReadNotificationSound("hiit_default_pip"), "HIIT pip", true)
	$hiit_default_speech_get_ready = ReadNotificationSound("hiit_default_speech_get_ready")
	$hiit_default_speech_work = ReadNotificationSound("hiit_default_speech_work")
	$hiit_default_speech_rest = ReadNotificationSound("hiit_default_speech_rest")
	return true
endfunc


; Prevents period selector edits from changing a workout's fixed durations.
; Takes a countdown row containing a HIIT map, disables its three selectors
; and labels both completion menu items for the HIIT default Task. Returns
; true. HIIT() and countdown snapshot restoration call once per window.
func HIITConfigureWindow($index)
	for $hiit_column = $COUNTDOWN_COMBO_H to $COUNTDOWN_COMBO_S
		GUICtrlSetState($countdowns[$index][$hiit_column], $GUI_DISABLE)
	next
	GUICtrlSetState($countdowns[$index][$COUNTDOWN_TASKITEM], BitOr($GUI_ENABLE, $GUI_CHECKED))
	GUICtrlSetState($countdowns[$index][$COUNTDOWN_MINITASKITEM], BitOr($GUI_ENABLE, $GUI_CHECKED))
	GUICtrlSetData($countdowns[$index][$COUNTDOWN_TASKITEM], "Run HIIT Task on completion")
	GUICtrlSetData($countdowns[$index][$COUNTDOWN_MINITASKITEM], "Run HIIT Task on completion")
	return true
endfunc


; Determines the current exercise period from the workout's absolute end.
; Reads the row's HIIT map and live pip switches, and updates the shared
; countdown end, selectors, readouts and title. Returns remaining period
; seconds, or zero when the total expires. Delayed ticks select the current
; period directly, without replaying missed alerts or accumulating drift.
; Preference loading and successful pip saves prepare the shared note.
; Ticks read hiit_default_pip_note without file reads or parsing. SystemBeep() runs
; immediately after the readout update in the same second check. Playback
; waits for its duration. Configured Work speech suppresses its first pip;
; blank spoken text disables that alert. A configured Get Ready! period runs
; before the first Work period with its own speech and a pip each second.
; CountDownTick() calls while running; HIIT() calls for the initial period.
func HIITTick($index)
	local $hiit_state = $countdowns[$index][$COUNTDOWN_HIIT]
	local $hiit_left = _DateDiff("s", _NowCalc(), $hiit_state["end"])
	if $hiit_left <= 0 then
		$countdowns[$index][$COUNTDOWN_END] = _NowCalc()
		return 0
	endif
	if $hiit_state["ready"] > 0 and $hiit_left > $hiit_state["total"] then
		local $hiit_ready_left = $hiit_left-$hiit_state["total"]
		local $hiit_quiet_start = false
		if $hiit_state["phase"] <> "Get Ready!" then
			$hiit_state["phase"] = "Get Ready!"
			local $hiit_ready_words = SpeechParameterParts($hiit_default_speech_get_ready)
			$hiit_quiet_start = StringStripWS($hiit_ready_words[0], $STR_STRIP_ENDS) <> ""
			PlaySpeechParameters($hiit_default_speech_get_ready)
		endif
		if $hiit_state["second"] <> $hiit_left then
			$hiit_state["second"] = $hiit_left
			CountDownSetReadout($index, $hiit_ready_left, $countdown_text_color)
			if not $hiit_quiet_start then SystemBeep($hiit_default_pip_note, true)
			CountDownSetSelectors($index, $hiit_ready_left)
			WinSetTitle($countdowns[$index][$COUNTDOWN_GUI], "", "HIIT Get Ready! " & FormatCountdownHMS($hiit_left))
		endif
		$countdowns[$index][$COUNTDOWN_END] = _DateAdd("s", $hiit_ready_left, _NowCalc())
		$countdowns[$index][$COUNTDOWN_HIIT] = $hiit_state
		return $hiit_ready_left
	endif
	local $hiit_position = Mod($hiit_state["total"]-$hiit_left, $hiit_state["work"]+$hiit_state["rest"])
	local $hiit_work = $hiit_position < $hiit_state["work"]
	local $hiit_phase = $hiit_work ? "Work!" : "Rest!"
	local $hiit_period_left = $hiit_state["work"]-$hiit_position
	if not $hiit_work then $hiit_period_left = $hiit_state["work"]+$hiit_state["rest"]-$hiit_position
	if $hiit_period_left > $hiit_left then $hiit_period_left = $hiit_left
	local $hiit_skip_first_pip = false
	if $hiit_state["phase"] <> $hiit_phase then
		$hiit_state["phase"] = $hiit_phase
		local $hiit_speech = $hiit_work ? $hiit_default_speech_work : $hiit_default_speech_rest
		local $hiit_speech_parts = SpeechParameterParts($hiit_speech)
		$hiit_skip_first_pip = $hiit_work and StringStripWS($hiit_speech_parts[0], $STR_STRIP_ENDS) <> ""
		PlaySpeechParameters($hiit_speech)
	endif
	if $hiit_state["second"] <> $hiit_left then
		$hiit_state["second"] = $hiit_left
		local $hiit_color = $countdown_text_color
		if Mod($hiit_left, 2) then $hiit_color = $warning_color
		CountDownSetReadout($index, $hiit_period_left, $hiit_color)
		if $hiit_work and not $hiit_skip_first_pip and ($hiit_default_pips = $ON or ($hiit_finish_pips = $ON and $hiit_period_left <= $HIIT_FINISH_SECONDS)) then
			SystemBeep($hiit_default_pip_note, true)
		endif
		CountDownSetSelectors($index, $hiit_period_left)
		WinSetTitle($countdowns[$index][$COUNTDOWN_GUI], "", "HIIT " & $hiit_phase & " " & FormatCountdownHMS($hiit_left))
	endif
	$countdowns[$index][$COUNTDOWN_END] = _DateAdd("s", $hiit_period_left, _NowCalc())
	$countdowns[$index][$COUNTDOWN_HIIT] = $hiit_state
	return $hiit_period_left
endfunc


; Locates transient countdown state without adding a user preference.
; Takes no input; uses KeyBindTempDir(). Returns the full snapshot INI path.
; Reload and startup use the same file; ordinary exits do not save timers.
func CountdownSnapshotPath()
	return KeyBindTempDir() & "\Countdowns.ini"
endfunc


; Writes countdown state completely before replacing the previous snapshot.
; Takes snapshot text; reads CountdownSnapshotPath(). Writes UTF-8 without
; BOM and LF separators to a temporary file, then replaces the INI. Returns
; true on success, false on open/write/rename failure. Save and consume both
; use this; a failed write leaves the previous complete snapshot intact.
func WriteCountdownSnapshot($text)
	local $path = CountdownSnapshotPath()
	local $writing = $path & ".writing"
	local $file = FileOpen($writing, BitOr($FO_OVERWRITE, $FO_UTF8_NOBOM))
	if $file = -1 then return false
	local $written = FileWrite($file, $text)
	FileClose($file)
	if not $written then return false
	return FileMove($writing, $path, $FC_OVERWRITE)
endfunc


; Preserves independent countdown instances across a deliberate reload.
; Reads $countdowns, selector/menu state and each full window's position.
; Writes one duration-named section per timer, retaining paused seconds, running
; deadlines, reset durations, completion choice and display state. Returns
; true after an atomic snapshot write, false on write failure. DoReload()
; calls before launching its replacement; no per-second writes occur.
func SaveCountdownSnapshot()
	local $text = $COUNTDOWN_SNAPSHOT_PENDING & "count=" & $countdowns[0][0] & @LF
	local $names[]
	for $index = 1 to $countdowns[0][0]
		if $countdowns[$index][$COUNTDOWN_MINIMAL] then CountDownFollowFull($index)
		local $spot = WinGetPos($countdowns[$index][$COUNTDOWN_GUI])
		if not IsArray($spot) then return false
		local $task = $countdowns[$index][$COUNTDOWN_TASK]
		local $task_default = ($task = default)
		if $task_default then $task = ""
		$task = IniLineValue($task, StringLen($task)*2)
		local $total = $countdowns[$index][$COUNTDOWN_TOTAL]
		if not $countdowns[$index][$COUNTDOWN_RUNNING] then $total = CountDownGetSelectors($index)
		local $name = $countdowns[$index][$COUNTDOWN_PREF]
		local $suffix = 1
		while MapExists($names, $name)
			$suffix += 1
			$name = $countdowns[$index][$COUNTDOWN_PREF] & "#" & $suffix
		wend
		$names[$name] = true
		$text &= @LF & "[" & $name & "]" & @LF & "preset=" & $countdowns[$index][$COUNTDOWN_PRESET] & @LF & "total=" & $total & @LF
		$text &= "end=" & $countdowns[$index][$COUNTDOWN_END] & @LF & "running=" & Int($countdowns[$index][$COUNTDOWN_RUNNING]) & @LF
		$text &= "hidden=" & Int($countdowns[$index][$COUNTDOWN_HIDDEN]) & @LF & "minimal=" & Int($countdowns[$index][$COUNTDOWN_MINIMAL]) & @LF
		$text &= "flash=" & Int($countdowns[$index][$COUNTDOWN_FLASH]) & @LF & "task_default=" & Int($task_default) & @LF
		$text &= "task_enabled=" & Int(BitAND(GUICtrlRead($countdowns[$index][$COUNTDOWN_TASKITEM]), $GUI_CHECKED) <> 0) & @LF
		$text &= 'task="' & $task & '"' & @LF
		local $hiit_state = $countdowns[$index][$COUNTDOWN_HIIT]
		if IsMap($hiit_state) then
			for $hiit_field in StringSplit("total|work|rest|ready|remaining|end", "|", $STR_NOCOUNT)
				$text &= "hiit_" & $hiit_field & "=" & $hiit_state[$hiit_field] & @LF
			next
		endif
		$text &= "x=" & $spot[0] & @LF & "y=" & $spot[1] & @LF
	next
	return WriteCountdownSnapshot($text)
endfunc


; Removes a completed timer's saved record without affecting other timers.
; Reads the indexed row's snapshot section and the consumed snapshot file.
; Rewrites the remaining sections and count through WriteCountdownSnapshot().
; Returns true if no entry exists or removal succeeds, false on read/write
; failure or pending reload state. Success clears the row's section name;
; failure preserves it and the file. CountDownFinished() calls before its
; completion task can remove rows or reload KeyBind. No tick writes occur.
func RemoveCountdownSnapshotEntry($index)
	local $name = $countdowns[$index][$COUNTDOWN_SNAPSHOT_SECTION]
	if not $name then return true
	local $path = CountdownSnapshotPath()
	if not FileExists($path) then
		$countdowns[$index][$COUNTDOWN_SNAPSHOT_SECTION] = ""
		return true
	endif
	local $text = FileRead($path)
	if @error then return false
	if StringLeft($text, StringLen($COUNTDOWN_SNAPSHOT_PENDING)) = $COUNTDOWN_SNAPSHOT_PENDING then return false
	local $start = StringInStr($text, @LF & "[" & $name & "]" & @LF, 1)
	if not $start then
		$countdowns[$index][$COUNTDOWN_SNAPSHOT_SECTION] = ""
		return true
	endif
	local $sections = KeyBindIniReadSectionNames($path)
	if not IsArray($sections) then return false
	local $finish = StringInStr($text, @LF & "[", 1, 1, $start+1)
	local $remaining = StringLeft($text, $start)
	if $finish then $remaining &= StringMid($text, $finish+1)
	$remaining = StringRegExpReplace($remaining, "(?m)^count=\d+$", "count=" & $sections[0]-2, 1)
	if not WriteCountdownSnapshot($remaining) then return false
	$countdowns[$index][$COUNTDOWN_SNAPSHOT_SECTION] = ""
	return true
endfunc


; Restores saved countdowns without executing tasks during initialization.
; Reads the pending snapshot and live $countdowns; runs after startup tasks,
; tray creation and input setup. Returns the restored count, zero without
; pending state, or false with @error 1 for invalid state or creation/write
; failure. Builds both views hidden, consumes the snapshot before showing
; them, and leaves expired running deadlines for the first normal tick.
; Paused and already flashing timers never regain a running state.
func RestoreCountdownSnapshot()
	local $path = CountdownSnapshotPath()
	if not FileExists($path) then return 0
	local $text = FileRead($path)
	if @error then return SetError(1, 0, false)
	if StringLeft($text, StringLen($COUNTDOWN_SNAPSHOT_PENDING)) <> $COUNTDOWN_SNAPSHOT_PENDING then return 0
	local $count = KeyBindIniRead($path, "Reload", "count", "")
	local $sections = KeyBindIniReadSectionNames($path)
	if not StringIsDigit($count) or not IsArray($sections) then return SetError(1, 0, false)
	$count = Int($count)
	if $count <> $sections[0]-1 then return SetError(1, 0, false)
	local $records[$count+1]
	local $index = 0
	for $section_index = 1 to $sections[0]
		if $sections[$section_index] = "Reload" then continueloop
		$index += 1
		local $name = $sections[$section_index]
		local $section = KeyBindIniReadSection($path, $name)
		if not IsArray($section) then return SetError(1, 0, false)
		local $record[]
		for $field = 1 to $section[0][0]
			$record[StringLower($section[$field][0])] = $section[$field][1]
		next
		local $fields = StringSplit("preset|total|end|running|hidden|minimal|flash|task_default|task_enabled|task|x|y", "|", $STR_NOCOUNT)
		for $field in $fields
			if not MapExists($record, $field) then return SetError(1, 0, false)
		next
		for $field in StringSplit("preset|total", "|", $STR_NOCOUNT)
			if not StringIsDigit($record[$field]) then return SetError(1, 0, false)
			$record[$field] = Int($record[$field])
		next
		for $field in StringSplit("running|hidden|minimal|flash|task_default|task_enabled", "|", $STR_NOCOUNT)
			if $record[$field] <> "0" and $record[$field] <> "1" then return SetError(1, 0, false)
			$record[$field] = ($record[$field] = "1")
		next
		if $record["running"] and (not _DateIsValid($record["end"]) or $record["flash"]) then return SetError(1, 0, false)
		$record["section"] = $name
		$record["pref"] = StringRegExpReplace($name, "#\d+$", "")
		if not StringIsInt($record["x"]) or not StringIsInt($record["y"]) or $record["pref"] = "" then return SetError(1, 0, false)
		$record["task"] = IniLineDecoded(KeyBindIniRead($path, $name, "task", ""))
		if MapExists($record, "hiit_total") then
			for $hiit_field in StringSplit("total|work|rest|remaining", "|", $STR_NOCOUNT)
				if not MapExists($record, "hiit_" & $hiit_field) then return SetError(1, 0, false)
				if not StringIsDigit($record["hiit_" & $hiit_field]) then return SetError(1, 0, false)
				if Number($record["hiit_" & $hiit_field]) <= 0 and $hiit_field <> "remaining" then return SetError(1, 0, false)
			next
			if MapExists($record, "hiit_ready") and not StringIsDigit($record["hiit_ready"]) then return SetError(1, 0, false)
			if not MapExists($record, "hiit_end") then return SetError(1, 0, false)
			if not _DateIsValid($record["hiit_end"]) then return SetError(1, 0, false)
		endif
		$records[$index] = $record
	next
	local $initial_count = $countdowns[0][0]
	$countdown_restore_loading = true
	local $failed = false
	for $index = 1 to $count
		$record = $records[$index]
		local $task = $record["task"]
		if $record["task_default"] then $task = default
		local $gui = OpenCountdownDialog($record["preset"], false, $record["pref"], $task, false)
		if not $gui then
			$failed = true
			exitloop
		endif
		local $row = CountDownGuiIndex($gui)
		if MapExists($record, "hiit_total") then
			local $hiit_state[]
			for $hiit_field in StringSplit("total|work|rest|remaining", "|", $STR_NOCOUNT)
				$hiit_state[$hiit_field] = Number($record["hiit_" & $hiit_field])
			next
			$hiit_state["ready"] = MapExists($record, "hiit_ready") ? Number($record["hiit_ready"]) : 0
			$hiit_state["end"] = $record["hiit_end"]
			$hiit_state["phase"] = ""
			$hiit_state["second"] = -1
			$countdowns[$row][$COUNTDOWN_HIIT] = $hiit_state
			HIITConfigureWindow($row)
		endif
		$countdowns[$row][$COUNTDOWN_SNAPSHOT_SECTION] = $record["section"]
		$countdowns[$row][$COUNTDOWN_TOTAL] = $record["total"]
		$countdowns[$row][$COUNTDOWN_END] = $record["end"]
		$countdowns[$row][$COUNTDOWN_RUNNING] = $record["running"]
		$countdowns[$row][$COUNTDOWN_HIDDEN] = $record["hidden"]
		$countdowns[$row][$COUNTDOWN_MINIMAL] = $record["minimal"]
		CountDownSetSelectors($row, $record["total"])
		WinMove($gui, "", Int($record["x"]), Int($record["y"]))
		if $record["minimal"] and not CountDownShowMinimal($row, false) then
			$failed = true
			exitloop
		endif
		local $state = $GUI_UNCHECKED
		if not MapExists($record, "hiit_total") and not $record["task_default"] and $record["task"] = "" then
			$state = BitOr($GUI_UNCHECKED, $GUI_DISABLE)
		elseif $record["task_enabled"] then
			$state = $GUI_CHECKED
		endif
		GUICtrlSetState($countdowns[$row][$COUNTDOWN_TASKITEM], $state)
		GUICtrlSetState($countdowns[$row][$COUNTDOWN_MINITASKITEM], $state)
		local $remaining = $record["total"]
		local $tip = $COUNTDOWN_TIP_START
		if $record["running"] then
			$remaining = _DateDiff("s", _NowCalc(), $record["end"])
			if $remaining < 0 then $remaining = 0
			$tip = $COUNTDOWN_TIP_PAUSE
		endif
		CountDownSetReadout($row, $remaining, $countdown_text_color, $tip)
		if $record["flash"] then CountDownFlashOpen($row)
	next
	if not $failed then $failed = not WriteCountdownSnapshot(StringReplace($text, $COUNTDOWN_SNAPSHOT_PENDING, "[Reload]" & @LF & "pending=0" & @LF, 1))
	if $failed then
		for $row = $countdowns[0][0] to $initial_count+1 step -1
			CountDownRemove($row)
		next
		$countdown_restore_loading = false
		return SetError(1, 0, false)
	endif
	for $row = $initial_count+1 to $countdowns[0][0]
		if not $countdowns[$row][$COUNTDOWN_HIDDEN] then GUISetState(@SW_SHOWNOACTIVATE, CountDownActiveGui($row))
	next
	if $count then RefreshTrayFor("countdowns")
	$countdown_restore_loading = false
	return $count
endfunc


; Converts space-separated duration parts into one total for task delays
; and countdowns. Reads duration text and the requested output unit (ms, s,
; m, h or d); reads no globals. Bare integers use that unit; other parts use
; UserTimeToUnitTime(). Returns the numeric sum, or zero for empty text,
; without rounding. CountDown() requests seconds and truncates the total;
; DoPause() requests milliseconds and applies its minimum delay.
func ParseDuration($text, $time_unit="s")
	local $total = 0
	local $parts = StringSplit(StringStripWS(StringLower($text), $STR_STRIP_ENDS), " ", $STR_ENTIRESPLIT)
	if not IsArray($parts) then return 0
	for $i = 1 to $parts[0]
		if StringStripWS($parts[$i], $STR_STRIPALL) = "" then continueloop
		if StringIsDigit($parts[$i]) then
			$total += Number($parts[$i])
		else
			$total += Number(UserTimeToUnitTime($parts[$i], $time_unit))
		endif
	next
	return $total
endfunc


; Formats seconds as HH:MM:SS for the countdown readout. Returns the string.
;
func FormatCountdownHMS($seconds)
	return StringFormat("%02i:%02i:%02i", Int($seconds/3600), Int(Mod($seconds, 3600)/60), Mod($seconds, 60))
endfunc



; Builds one modeless countdown dialog with hour, minute and second
; selectors and a large live readout that also starts, pauses and drags
; the dialog. Reads the preset seconds and whether it starts running.
; Position uses pref_prefix_x/y, falling back to generic countdown_x/y and
; monitor work-area defaults. The prefix remains fixed for this timer.
; Completion Default uses the configured action; a string overrides it, and
; an empty string finishes silently. The checkbox applies to either action.
; show=false creates both windows without displaying either one for reload.
; Reads countdown appearance preferences and appends a $countdowns row.
; Returns the full dialog handle, or false with @error=1 if creation fails.
;
func OpenCountdownDialog($seconds, $running, $pref_prefix=$COUNTDOWN_PREF_PREFIX, $completion=default, $show=true)
	local $spot = CountDownRecallPos($pref_prefix)
	local $spot_default = ($spot[0] = -1 and $spot[1] = -1)
	local $width = 200
	local $height = $COUNTDOWN_FULL_HEIGHT
	local $gui = GUICreate("CountDown", $width, $height, $spot[0], $spot[1], BitOr($WS_CAPTION, $WS_SYSMENU, $WS_MINIMIZEBOX), $WS_EX_TOOLWINDOW)
	if not $gui then return SetError(1, 0, false)
	GUISwitch($gui)
	local $coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $combo_style = BitOr($WS_TABSTOP, $CBS_DROPDOWNLIST, $CBS_AUTOHSCROLL, $WS_VSCROLL)
	GUICtrlCreateLabel("H:", 14, 12, 14, 15)
	local $combo_h = GUICtrlCreateCombo("", 28, 8, 38, 100, $combo_style)
	for $i = 0 to 99
		GUICtrlSetData($combo_h, $i)
	next
	GUICtrlCreateLabel("M:", 74, 12, 14, 15)
	local $combo_m = GUICtrlCreateCombo("", 88, 8, 38, 100, $combo_style)
	GUICtrlCreateLabel("S:", 134, 12, 14, 15)
	local $combo_s = GUICtrlCreateCombo("", 148, 8, 38, 100, $combo_style)
	for $i = 0 to 59
		GUICtrlSetData($combo_m, $i)
		GUICtrlSetData($combo_s, $i)
	next
	local $tip = $COUNTDOWN_TIP_START
	if $running then $tip = $COUNTDOWN_TIP_PAUSE
	local $label = GUICtrlCreateLabel(FormatCountdownHMS($seconds), 10, $COUNTDOWN_READOUT_Y, $width-20, 38, BitOr($SS_CENTER, $SS_NOTIFY))
	GUICtrlSetFont($label, 28, 400, 0, "Courier New Bold")
	GUICtrlSetTip($label, $tip)
	AutoItSetOption("GUICoordMode", $coord_mode)
	GUICtrlSetOnEvent($combo_h, "CountDownComboChanged")
	GUICtrlSetOnEvent($combo_m, "CountDownComboChanged")
	GUICtrlSetOnEvent($combo_s, "CountDownComboChanged")
	GUISetOnEvent($GUI_EVENT_CLOSE, "CountDownMenuClose", $gui)
	GUISetOnEvent($GUI_EVENT_MINIMIZE, "CountDownMinimize", $gui)
	GUISetOnEvent($GUI_EVENT_RESTORE, "CountDownRestore", $gui)
	local $task_item = 0
	local $reset_zero = CreateCountDownMenu($label, $seconds, $task_item, $completion, $pref_prefix = "hiit_default")
	if not $countdown_msg_registered then
		$countdown_msg_registered = true
		GUIRegisterMsg($WM_EXITSIZEMOVE, "CountDownMoved")
		GUIRegisterMsg($WM_NCLBUTTONDOWN, "CountDownTitleDispatch")
		GUIRegisterMsg($WM_NCLBUTTONDBLCLK, "CountDownTitleDouble")
		local $mouse_messages[6] = [$WM_PARENTNOTIFY, $WM_LBUTTONDOWN, $WM_LBUTTONUP, $WM_MOUSEMOVE, $WM_CAPTURECHANGED, $WM_LBUTTONDBLCLK]
		for $mouse_message in $mouse_messages
			GUIRegisterMsg($mouse_message, "CountDownMouseMessage")
		next
	endif
	local $count = $countdowns[0][0]+1
	ReDim $countdowns[$count+1][$COUNTDOWN_COLUMNS]
	$countdowns[0][0] = $count
	local $mini = GUICreate("", $width, $COUNTDOWN_MINI_HEIGHT, -1, -1, $WS_POPUP, BitOR($WS_EX_TOOLWINDOW, $WS_EX_LAYERED, $WS_EX_TOPMOST))
	if not $mini then
		GUIDelete($gui)
		$countdowns[0][0] = $count-1
		redim $countdowns[$count][$COUNTDOWN_COLUMNS]
		return SetError(1, 0, false)
	endif

	GUISwitch($mini)
	local $mini_coord = AutoItSetOption("GUICoordMode", 1)
	local $mini_label = GUICtrlCreateLabel(FormatCountdownHMS($seconds), 10, $COUNTDOWN_MINI_READOUT_Y, $width-20, 38, BitOr($SS_CENTER, $SS_NOTIFY))
	GUICtrlSetFont($mini_label, 28, 400, 0, "Courier New Bold")
	GUICtrlSetTip($mini_label, $tip)
	local $mini_task_item = 0
	local $mini_zero = CreateCountDownMenu($mini_label, $seconds, $mini_task_item, $completion, $pref_prefix = "hiit_default")
	AutoItSetOption("GUICoordMode", $mini_coord)
	GUISwitch($gui)
	$countdowns[$count][$COUNTDOWN_MINIGUI] = $mini
	$countdowns[$count][$COUNTDOWN_MINILABEL] = $mini_label
	$countdowns[$count][$COUNTDOWN_MINIZERO] = $mini_zero
	$countdowns[$count][$COUNTDOWN_GUI] = $gui
	$countdowns[$count][$COUNTDOWN_PREF] = $pref_prefix
	$countdowns[$count][$COUNTDOWN_TASK] = $completion
	$countdowns[$count][$COUNTDOWN_TASKITEM] = $task_item
	$countdowns[$count][$COUNTDOWN_MINITASKITEM] = $mini_task_item
	$countdowns[$count][$COUNTDOWN_LABEL] = $label
	$countdowns[$count][$COUNTDOWN_COMBO_H] = $combo_h
	$countdowns[$count][$COUNTDOWN_COMBO_M] = $combo_m
	$countdowns[$count][$COUNTDOWN_COMBO_S] = $combo_s
	CountDownSetSelectors($count, $seconds)
	$countdowns[$count][$COUNTDOWN_TOTAL] = $seconds
	$countdowns[$count][$COUNTDOWN_PRESET] = $seconds
	$countdowns[$count][$COUNTDOWN_RESETZERO] = $reset_zero
	$countdowns[$count][$COUNTDOWN_HIDDEN] = false
	$countdowns[$count][$COUNTDOWN_TRAYITEM] = 0
	$countdowns[$count][$COUNTDOWN_MINIMAL] = false
	$countdowns[$count][$COUNTDOWN_ALPHA] = $COUNTDOWN_ALPHA_FULL
	$countdowns[$count][$COUNTDOWN_STEADY] = 0
	$countdowns[$count][$COUNTDOWN_RUNNING] = false
	$countdowns[$count][$COUNTDOWN_FLASH] = false
	if $running then
		$countdowns[$count][$COUNTDOWN_END] = _DateAdd("s", $seconds, _NowCalc())
		$countdowns[$count][$COUNTDOWN_RUNNING] = true
	endif
	RefreshCountDownAppearance($count)
	if $spot_default then CountDownDefaultSpot($gui)
	if $show then GUISetState(@SW_SHOW, $gui)
	debug("CountDown opened", @ScriptLineNumber, 1)
	return $gui
endfunc


; Gives both countdown views the same reset, completion, minimize and close
; choices. Reads the label ID and opening seconds, creates the current GUI's
; menu and writes its completion item ID through task_item. Completion
; Default creates a checked default-task item; a nonempty string creates a
; checked supplied-task item; an empty string creates an unchecked, disabled
; "No Task on completion" item. Returns the reset-to-zero item ID, or 0 when
; the opening seconds are zero.
; HIIT selects a whole-workout reset and omits reset-to-zero.
; OpenCountdownDialog() calls this once for each window.
func CreateCountDownMenu($label, $seconds, byref $task_item, $completion=default, $hiit=false)
	local $menu = GUICtrlCreateContextMenu($label)
	GUICtrlSetOnEvent(GUICtrlCreateMenuitem($hiit ? "Reset workout" : "Reset to " & FormatCountdownHMS($seconds), $menu), "CountDownReset")
	local $reset_zero = 0
	if $seconds > 0 and not $hiit then
		GUICtrlCreateMenuitem("", $menu)
		$reset_zero = GUICtrlCreateMenuitem("Reset to " & FormatCountdownHMS(0), $menu)
		GUICtrlSetOnEvent($reset_zero, "CountDownReset")
	endif
	GUICtrlCreateMenuitem("", $menu)
	local $task_label = "Run default Task on completion"
	if $completion <> default then $task_label = "Run supplied Task on completion"
	if $completion <> default and $completion = "" then $task_label = "No Task on completion"
	$task_item = GUICtrlCreateMenuitem($task_label, $menu)
	if $completion <> default and $completion = "" then
		GUICtrlSetState($task_item, BitOr($GUI_UNCHECKED, $GUI_DISABLE))
	else
		GUICtrlSetState($task_item, $GUI_CHECKED)
	endif
	GUICtrlSetOnEvent($task_item, "CountDownToggleTask")
	GUICtrlCreateMenuitem("", $menu)
	GUICtrlSetOnEvent(GUICtrlCreateMenuitem("Minimize", $menu), "CountDownMinimize")
	GUICtrlCreateMenuitem("", $menu)
	GUICtrlSetOnEvent(GUICtrlCreateMenuitem("Close", $menu), "CountDownMenuClose")
	return $reset_zero
endfunc


; Enables or disables one timer's supplied or default completion sound/task.
; Reads @GUI_WinHandle, @GUI_CtrlID and the menu IDs in $countdowns; inverts
; the clicked item's checked state and writes it to both views. Returns false
; for an unrelated window or explicitly empty task, or true after
; synchronizing the check marks. The
; setting applies to later completions and is preserved by reload snapshots.
func CountDownToggleTask()
	local $index = CountDownGuiIndex(@GUI_WinHandle)
	if not $index then return false
	if not IsMap($countdowns[$index][$COUNTDOWN_HIIT]) and $countdowns[$index][$COUNTDOWN_TASK] <> default and $countdowns[$index][$COUNTDOWN_TASK] = "" then return false
	local $state = $GUI_CHECKED
	if BitAND(GUICtrlRead(@GUI_CtrlID), $GUI_CHECKED) then $state = $GUI_UNCHECKED
	GUICtrlSetState($countdowns[$index][$COUNTDOWN_TASKITEM], $state)
	GUICtrlSetState($countdowns[$index][$COUNTDOWN_MINITASKITEM], $state)
	return true
endfunc


; Identifies a countdown independently of its current full or minimal view.
; Reads the window handle and $countdowns; returns its row, or 0 when absent.
; Event callbacks use this before accessing the timer's controls or state.
func CountDownGuiIndex($gui)
	for $i = 1 to $countdowns[0][0]
		if $countdowns[$i][$COUNTDOWN_GUI] = $gui or $countdowns[$i][$COUNTDOWN_MINIGUI] = $gui then return $i
	next
	return 0
endfunc


; Selects the full or minimal window used for a countdown's current view.
; Reads a valid row and its window handles and MINIMAL flag in $countdowns;
; returns the selected GUI handle even when the timer is hidden in the tray.
; Click, drag, hover and position-saving code use it without changing state.
func CountDownActiveGui($index)
	if $countdowns[$index][$COUNTDOWN_MINIMAL] then return $countdowns[$index][$COUNTDOWN_MINIGUI]
	return $countdowns[$index][$COUNTDOWN_GUI]
endfunc


; Keeps the paused duration selectors consistent with a timer's seconds.
; Reads a valid row, seconds and the control IDs in $countdowns; writes all
; three selectors and returns true. Reset, pause and rejected edits call it.
func CountDownSetSelectors($index, $seconds)
	local $values[3] = [Int($seconds/3600), Int(Mod($seconds, 3600)/60), Mod($seconds, 60)]
	for $column = $COUNTDOWN_COMBO_H to $COUNTDOWN_COMBO_S
		local $value = $values[$column-$COUNTDOWN_COMBO_H]
		GUICtrlSetData($countdowns[$index][$column], $value, $value)
	next
	return true
endfunc


; Reads the duration selected for a countdown without changing its state.
; Reads a valid row and the three selector IDs in $countdowns; returns their
; integer hours, minutes and seconds converted to total seconds. It does not
; clamp the result. CountDownComboChanged() clamps negative totals to zero;
; CountDownStartStop() rejects totals less than or equal to zero.
func CountDownGetSelectors($index)
	return Int(GUICtrlRead($countdowns[$index][$COUNTDOWN_COMBO_H]))*3600+ _
		Int(GUICtrlRead($countdowns[$index][$COUNTDOWN_COMBO_M]))*60+Int(GUICtrlRead($countdowns[$index][$COUNTDOWN_COMBO_S]))
endfunc


; Keeps the two countdown readouts consistent without copying from a control.
; Reads a valid row and label IDs in $countdowns. Seconds -1 preserves text,
; color -1 preserves color, and an empty tip preserves tooltips. Other values
; update both labels; identical text is not rewritten. Both window and label
; backgrounds change only when color is supplied, preserving the background
; during text-only ticks. Completion alternates warning-colored text on the
; normal background with normal text on the warning background. The full
; window uses the system background; the mini uses countdown_background_color.
; Returns true.
; Timer ticks,
; start, pause, reset, finish and appearance preference changes call this.
func CountDownSetReadout($index, $seconds=-1, $color=-1, $tip="")
	local $text = ""
	if $seconds >= 0 then $text = FormatCountdownHMS($seconds)
	local $labels[2] = [$countdowns[$index][$COUNTDOWN_LABEL], $countdowns[$index][$COUNTDOWN_MINILABEL]]
	for $label in $labels
		if $seconds >= 0 and GUICtrlRead($label) <> $text then GUICtrlSetData($label, $text)
		if $color >= 0 then GUICtrlSetColor($label, $color)
		if $tip <> "" then GUICtrlSetTip($label, $tip)
	next
	if $color >= 0 then
		local $backgrounds[2] = [_WinAPI_GetSysColor($COLOR_3DFACE), $countdown_background_color]
		local $windows[2] = [$countdowns[$index][$COUNTDOWN_GUI], $countdowns[$index][$COUNTDOWN_MINIGUI]]
		for $view = 0 to UBound($labels)-1
			local $background = $backgrounds[$view]
			if $countdowns[$index][$COUNTDOWN_FLASH] and not $countdowns[$index][$COUNTDOWN_FLASH_ON] then $background = $warning_color
			GUISetBkColor($background, $windows[$view])
			GUICtrlSetBkColor($labels[$view], $background)
		next
	endif
	return true
endfunc


; Applies appearance preferences to open CountDown timers immediately.
; Reads countdown_corner_radius, countdown_text_color, warning_color,
; countdown_transparency, countdown_background_color and countdowns. An index
; of zero updates all timers;
; a positive index updates that timer only. Sets mini window corner regions,
; readout colors, backgrounds and whole-window alpha. Returns true. Timer
; creation supplies its index; appearance options omit it. Flashing timers
; retain their current warning-text or warning-background phase.
func RefreshCountDownAppearance($index=0)
	local $first = 1, $last = $countdowns[0][0]
	if $index > 0 then
		$first = $index
		$last = $index
	endif
	for $i = $first to $last
		local $mini_size = WinGetClientSize($countdowns[$i][$COUNTDOWN_MINIGUI])
		if $countdown_corner_radius > 0 then
			local $corner_diameter = 2*$countdown_corner_radius
			if $corner_diameter > $COUNTDOWN_MINI_HEIGHT then $corner_diameter = $COUNTDOWN_MINI_HEIGHT
			local $corner_region = _WinAPI_CreateRoundRectRgn(0, 0, $mini_size[0]+1, $COUNTDOWN_MINI_HEIGHT+1, $corner_diameter, $corner_diameter)
			if $corner_region then
				if not _WinAPI_SetWindowRgn($countdowns[$i][$COUNTDOWN_MINIGUI], $corner_region, true) then _WinAPI_DeleteObject($corner_region)
			endif
		else
			_WinAPI_SetWindowRgn($countdowns[$i][$COUNTDOWN_MINIGUI], 0, true)
		endif
		local $color = $countdown_text_color
		if $countdowns[$i][$COUNTDOWN_FLASH] and $countdowns[$i][$COUNTDOWN_FLASH_ON] then $color = $warning_color
		CountDownSetReadout($i, -1, $color)
		$countdowns[$i][$COUNTDOWN_ALPHA] = Round($COUNTDOWN_ALPHA_FULL*(100-$countdown_transparency)/100)
		_WinAPI_SetLayeredWindowAttributes($countdowns[$i][$COUNTDOWN_MINIGUI], 0, $countdowns[$i][$COUNTDOWN_ALPHA], $LWA_ALPHA)
	next
	return true
endfunc


; Recalls a timer group's position without correcting user coordinates.
; Reads pref_prefix_x/y and generic countdown_x/y from $ini_path under
; $my_name. Each missing or empty group coordinate falls back to its generic
; coordinate, then to 208 pixels from the active window monitor's usable right
; edge or 105 from its usable bottom. Returns integer [x, y]; saved screen
; expressions resolve through WindowPositionCoord(), then Execute() evaluates
; other macros and arithmetic. Off-screen positions remain exact. New timers
; call this.
func CountDownRecallPos($pref_prefix=$COUNTDOWN_PREF_PREFIX)
	local $area = UserDialogWorkArea(WinGetHandle("[ACTIVE]"))
	local $pos[2] = [$area[2]-208, $area[3]-105]
	local $axes[2] = ["_x", "_y"]
	for $i = 0 to 1
		local $value = KeyBindIniRead($ini_path, $my_name, $COUNTDOWN_PREF_PREFIX & $axes[$i], $pos[$i])
		if $pref_prefix <> $COUNTDOWN_PREF_PREFIX then
			local $specific = KeyBindIniRead($ini_path, $my_name, $pref_prefix & $axes[$i], "")
			if $specific <> "" then $value = $specific
		endif
		if $value <> "" then $pos[$i] = Int(Execute(WindowPositionCoord($value, ($i = 0 ? "x" : "y"))))
	next
	return $pos
endfunc


; Saves a timer group's full-window coordinates to its own preferences.
; Reads a WinGetPos() array, pref_prefix, $ini_path and $my_name. Returns false
; and writes nothing for a non-array position; otherwise writes prefix_x/y
; and returns true. Drag completion and timer removal pass the row's opening
; parameter prefix. Generic countdown_x/y are used only for generic timers.
func CountDownSavePos($pos, $pref_prefix=$COUNTDOWN_PREF_PREFIX)
	if not IsArray($pos) then return false
	IniWrite($ini_path, $my_name, $pref_prefix & "_x", WindowPositionCoord($pos[0], "x", true, $pos))
	IniWrite($ini_path, $my_name, $pref_prefix & "_y", WindowPositionCoord($pos[1], "y", true, $pos))
	return true
endfunc


; Parks one countdown dialog bottom-right of its own monitor work area.
; Runs for timers with no usable saved spot, so first opens land where
; the author keeps his on any desktop. Reads the dialog. Returns true.
func CountDownDefaultSpot($gui)
	local $area = UserDialogWorkArea($gui)
	local $frame = WinGetPos($gui)
	if not IsArray($frame) then return false
	WinMove($gui, "", $area[2]-$frame[2], $area[3]-$frame[3])
	return true
endfunc


; Finds a countdown row by its readout label id. Returns the row, or zero
; when no dialog owns that label.
;
func CountDownIndex($label)
	for $i = 1 to $countdowns[0][0]
		if $countdowns[$i][$COUNTDOWN_LABEL] = $label or $countdowns[$i][$COUNTDOWN_MINILABEL] = $label then return $i
	next
	return 0
endfunc


; Finds a countdown row by one of its time selector ids. Returns the
; row, or zero when no dialog owns that selector.
func CountDownComboIndex($combo)
	for $i = 1 to $countdowns[0][0]
		if $countdowns[$i][$COUNTDOWN_COMBO_H] = $combo or $countdowns[$i][$COUNTDOWN_COMBO_M] = $combo or $countdowns[$i][$COUNTDOWN_COMBO_S] = $combo then return $i
	next
	return 0
endfunc


; Applies a time selector change at once. A paused timer shows the newly
; selected time in the readout and keeps it for the next start; a
; running timer snaps the selectors back to the started time, which
; stays in force until pause. Reads the selector. Returns true.
func CountDownComboChanged()
	local $index = CountDownComboIndex(@GUI_CtrlID)
	if not $index then return false
	if IsMap($countdowns[$index][$COUNTDOWN_HIIT]) then return false
	if $countdowns[$index][$COUNTDOWN_RUNNING] then
		local $preset = $countdowns[$index][$COUNTDOWN_TOTAL]
		CountDownSetSelectors($index, $preset)
		return true
	endif
	local $total = CountDownGetSelectors($index)
	if $total < 0 then $total = 0
	$countdowns[$index][$COUNTDOWN_TOTAL] = $total
	$countdowns[$index][$COUNTDOWN_FLASH] = false
	CountDownSetReadout($index, $total, $countdown_text_color, $COUNTDOWN_TIP_START)
	RefreshCountDownTrayText($index)
	return true
endfunc


; Resets one countdown from its readout context menu. The readout and
; selectors take the chosen item: the opening time, or zeros from the
; second item preset launches offer after a separator; a running or
; flashing timer stops. Reads the dialog owning the menu and the item.
; Returns true.
func CountDownReset()
	local $index = CountDownGuiIndex(@GUI_WinHandle)
	if not $index then return false
	local $target = $countdowns[$index][$COUNTDOWN_PRESET]
	if $countdowns[$index][$COUNTDOWN_RESETZERO] and @GUI_CtrlID = $countdowns[$index][$COUNTDOWN_RESETZERO] then $target = 0
	if $countdowns[$index][$COUNTDOWN_MINIZERO] and @GUI_CtrlID = $countdowns[$index][$COUNTDOWN_MINIZERO] then $target = 0
	local $hiit_state = $countdowns[$index][$COUNTDOWN_HIIT]
	if IsMap($hiit_state) then
		$hiit_state["remaining"] = $hiit_state["total"]
		$hiit_state["phase"] = ""
		$hiit_state["second"] = -1
		$countdowns[$index][$COUNTDOWN_HIIT] = $hiit_state
		$target = $hiit_state["total"] < $hiit_state["work"] ? $hiit_state["total"] : $hiit_state["work"]
		if $hiit_state["ready"] > 0 then $target = $hiit_state["ready"]
		WinSetTitle($countdowns[$index][$COUNTDOWN_GUI], "", "HIIT")
	endif
	$countdowns[$index][$COUNTDOWN_RUNNING] = false
	$countdowns[$index][$COUNTDOWN_FLASH] = false
	$countdowns[$index][$COUNTDOWN_TOTAL] = $target
	CountDownSetSelectors($index, $target)
	CountDownSetReadout($index, $target, $countdown_text_color, $COUNTDOWN_TIP_START)
	RefreshCountDownTrayText($index)
	return true
endfunc


; Toggles one countdown between running and paused from its readout.
; Pausing writes the remainder back into the selectors, so starting
; always resumes from what the selectors show. Takes the row, decided
; by the release verdict in the tick. Returns true.
func CountDownStartStop($index)
	local $hiit_state = $countdowns[$index][$COUNTDOWN_HIIT]
	if IsMap($hiit_state) then
		if $countdowns[$index][$COUNTDOWN_RUNNING] then
			HIITTick($index)
			$hiit_state = $countdowns[$index][$COUNTDOWN_HIIT]
			$hiit_state["remaining"] = _DateDiff("s", _NowCalc(), $hiit_state["end"])
			if $hiit_state["remaining"] < 0 then $hiit_state["remaining"] = 0
		else
			if $hiit_state["remaining"] <= 0 then
				$hiit_state["remaining"] = $hiit_state["total"]+$hiit_state["ready"]
				$hiit_state["phase"] = ""
				CountDownSetSelectors($index, $hiit_state["ready"] > 0 ? $hiit_state["ready"] : $hiit_state["work"])
			endif
			$hiit_state["end"] = _DateAdd("s", $hiit_state["remaining"], _NowCalc())
			$hiit_state["second"] = -1
		endif
		$countdowns[$index][$COUNTDOWN_HIIT] = $hiit_state
	endif
	if $countdowns[$index][$COUNTDOWN_RUNNING] then
		local $left = _DateDiff("s", _NowCalc(), $countdowns[$index][$COUNTDOWN_END])
		if $left < 0 then $left = 0
		$countdowns[$index][$COUNTDOWN_RUNNING] = false
		$countdowns[$index][$COUNTDOWN_TOTAL] = $left
		CountDownSetSelectors($index, $left)
		CountDownSetReadout($index, $left, $countdown_text_color, $COUNTDOWN_TIP_START)
		RefreshCountDownTrayText($index)
		if not IsMap($hiit_state) then PlayNotificationSound("countdown_stop")
		return true
	endif
	local $total = CountDownGetSelectors($index)
	if $total <= 0 then return false
	$countdowns[$index][$COUNTDOWN_END] = _DateAdd("s", $total, _NowCalc())
	$countdowns[$index][$COUNTDOWN_TOTAL] = $total
	$countdowns[$index][$COUNTDOWN_RUNNING] = true
	$countdowns[$index][$COUNTDOWN_FLASH] = false
	CountDownSetReadout($index, $total, $countdown_text_color, $COUNTDOWN_TIP_PAUSE)
	RefreshCountDownTrayText($index)
	if not IsMap($hiit_state) then PlayNotificationSound("countdown_start")
	if IsMap($hiit_state) then HIITTick($index)
	return true
endfunc


; Minimizes one countdown dialog from its caption button. Windows behavior
; is suppressed process-wide, so the click only notifies and this performs
; it. Returns true.
;
; Minimizes one countdown dialog from its readout menu. The tool
; window frame has no taskbar entry, so the dialog hides to the tray
; instead, with a restore line under About. Reads the dialog. Returns
; true.
;
func CountDownMinimize()
	local $index = CountDownGuiIndex(@GUI_WinHandle)
	return CountDownHideRow($index)
endfunc


; Hides one countdown row to the tray with the admin notice. Takes the
; row, zero hides nothing. An already hidden row stays put with no
; second notice. Returns true.
func CountDownHideRow($index)
	if not $index then return false
	if $countdowns[$index][$COUNTDOWN_HIDDEN] then return true
	if CountDownIndex($countdown_press_label) = $index then CountDownEndPress()
	debug("CountDown hide row " & $index, @ScriptLineNumber, 1)
	GUISetState(@SW_HIDE, $countdowns[$index][$COUNTDOWN_GUI])
	GUISetState(@SW_HIDE, $countdowns[$index][$COUNTDOWN_MINIGUI])
	$countdowns[$index][$COUNTDOWN_HIDDEN] = true
	RefreshTrayFor("countdowns")
	DisplayTooltipMessage("CountDown minimized." & @CRLF & "Restore from KeyBind's Tray menu.")
	return true
endfunc


; Restores one hidden countdown dialog from its tray line. Shows the
; dialog and rebuilds the tray, which drops the line and its section
; separator when no hidden row remains. Reads the tray item. Returns
; true.
;
func CountDownTrayRestore()
	local $index = 0
	for $i = 1 to $countdowns[0][0]
		if $countdowns[$i][$COUNTDOWN_TRAYITEM] = @TRAY_ID then $index = $i
	next
	return CountDownRestoreRow($index)
endfunc


; Makes a hidden countdown visible and removes its tray restore entry.
; Reads and updates the indexed $countdowns row; preserves full or minimal
; view and rebuilds the tray. activate=false displays without taking focus;
; true preserves tray-click activation of the full window. Returns false for
; index zero, or true after displaying the timer. Called by tray restoration
; and completion when a timer remains open flashing.
func CountDownRestoreRow($index, $activate=true)
	if not $index then return false
	debug("CountDown restore row " & $index, @ScriptLineNumber, 1)
	local $show = @SW_SHOWNOACTIVATE
	if $activate then $show = @SW_SHOW
	GUISetState($show, CountDownActiveGui($index))
	if $activate and not $countdowns[$index][$COUNTDOWN_MINIMAL] then WinActivate($countdowns[$index][$COUNTDOWN_GUI])
	$countdowns[$index][$COUNTDOWN_HIDDEN] = false
	$countdowns[$index][$COUNTDOWN_TRAYITEM] = 0
	RefreshTrayFor("countdowns")
	return true
endfunc


; Records countdown mouse gestures without relying on tick sampling.
; Reads native message coordinates, $countdowns and countdown press globals.
; Label presses capture the mouse; moves apply the drag threshold; releases
; queue [window, dragged] in $countdown_input. The tick toggles or saves the
; timer after the callback. Capture loss cancels without queuing an action.
; Returns $GUI_RUNDEFMSG so normal Windows message processing continues.
func CountDownMouseMessage($gui, $message, $param, $position)
	local $index = CountDownGuiIndex($gui)
	if not $index then return $GUI_RUNDEFMSG
	if $message = $WM_PARENTNOTIFY then
		if _WinAPI_LoWord($param) <> $WM_LBUTTONDOWN then return $GUI_RUNDEFMSG
		$message = $WM_LBUTTONDOWN
	elseif $message = $WM_LBUTTONDBLCLK then
		$message = $WM_LBUTTONDOWN
	elseif $message = $WM_CAPTURECHANGED then
		if CountDownIndex($countdown_press_label) = $index then CountDownEndPress()
		return $GUI_RUNDEFMSG
	endif
	local $client_x = _WinAPI_WordToShort(_WinAPI_LoWord($position)), $client_y = _WinAPI_WordToShort(_WinAPI_HiWord($position))
	if $message = $WM_LBUTTONDOWN then
		if $countdown_press_label then return $GUI_RUNDEFMSG
		local $label = $countdowns[$index][$COUNTDOWN_LABEL]
		if $gui = $countdowns[$index][$COUNTDOWN_MINIGUI] then $label = $countdowns[$index][$COUNTDOWN_MINILABEL]
		local $rect = ControlGetPos($gui, "", $label)
		if not IsArray($rect) then return $GUI_RUNDEFMSG
		if $client_x < $rect[0] or $client_x >= $rect[0]+$rect[2] or $client_y < $rect[1] or $client_y >= $rect[1]+$rect[3] then return $GUI_RUNDEFMSG
		$countdown_press_label = $label
		$countdown_press_down = true
		$countdown_dragging = false
		$countdowns[$index][$COUNTDOWN_STEADY] = 0
	elseif CountDownIndex($countdown_press_label) <> $index then
		return $GUI_RUNDEFMSG
	endif
	local $point = DllStructCreate($tagPOINT)
	DllStructSetData($point, "X", $client_x)
	DllStructSetData($point, "Y", $client_y)
	if not IsDllStruct(_WinAPI_ClientToScreen($gui, $point)) then
		CountDownEndPress()
		return $GUI_RUNDEFMSG
	endif
	local $mouse_x = DllStructGetData($point, "X"), $mouse_y = DllStructGetData($point, "Y")
	switch $message
		case $WM_LBUTTONDOWN
			$countdown_press_x = $mouse_x
			$countdown_press_y = $mouse_y
			_WinAPI_SetCapture($gui)
		case $WM_MOUSEMOVE
			CountDownDrag($mouse_x, $mouse_y)
		case $WM_LBUTTONUP
			CountDownDrag($mouse_x, $mouse_y)
			if $countdown_dragging or CountDownReleaseClick($gui, $client_x, $client_y) then
				local $count = $countdown_input[0][0]+1
				redim $countdown_input[$count+1][2]
				$countdown_input[0][0] = $count
				$countdown_input[$count][0] = $gui
				$countdown_input[$count][1] = $countdown_dragging
			endif
			CountDownEndPress()
	endswitch
	return $GUI_RUNDEFMSG
endfunc


; Ends a readout gesture without releasing another window's mouse capture.
; Reads the pressed label, $countdowns and Windows' capture handle; clears
; press and drag globals, then releases capture only if its owner is the
; pressed timer. Returns true. Release, capture loss, hide and removal call it.
func CountDownEndPress()
	local $index = CountDownIndex($countdown_press_label)
	local $capture = _WinAPI_GetCapture(), $owned = false
	if $index then $owned = $capture = $countdowns[$index][$COUNTDOWN_GUI] or $capture = $countdowns[$index][$COUNTDOWN_MINIGUI]
	$countdown_press_label = 0
	$countdown_press_down = false
	$countdown_dragging = false
	if $owned then _WinAPI_ReleaseCapture()
	return true
endfunc


; Moves a pressed readout's window only after Windows' drag threshold is met.
; Reads screen coordinates, $countdowns and the press globals. Returns false
; for a missing timer or position, otherwise true; movement beyond the system
; threshold sets dragging and updates the window and last press coordinates.
; Native move and release messages call it, including drags between ticks.
func CountDownDrag($mouse_x, $mouse_y)
	local $index = CountDownIndex($countdown_press_label)
	if not $index then return false
	if not $countdown_dragging and (Abs($mouse_x-$countdown_press_x) >= _WinAPI_GetSystemMetrics($SM_CXDRAG) or _
			Abs($mouse_y-$countdown_press_y) >= _WinAPI_GetSystemMetrics($SM_CYDRAG)) then $countdown_dragging = true
	if not $countdown_dragging then return true
	local $gui = CountDownActiveGui($index)
	local $spot = WinGetPos($gui)
	if not IsArray($spot) then return false
	WinMove($gui, "", $spot[0]+$mouse_x-$countdown_press_x, $spot[1]+$mouse_y-$countdown_press_y)
	$countdown_press_x = $mouse_x
	$countdown_press_y = $mouse_y
	return true
endfunc


; Accepts a click only when release is inside the pressed readout.
; Reads the owning GUI, native client coordinates and $countdown_press_label.
; Returns false for an unavailable control rectangle or release outside it,
; true for an inside release. The native release callback queues the toggle;
; this function neither changes timer state nor reads the live mouse position.
func CountDownReleaseClick($gui, $client_x, $client_y)
	local $rect = ControlGetPos($gui, "", $countdown_press_label)
	if not IsArray($rect) then return false
	return $client_x >= $rect[0] and $client_x < $rect[0]+$rect[2] and $client_y >= $rect[1] and $client_y < $rect[1]+$rect[3]
endfunc


; Saves a countdown position after Windows finishes a caption drag.
; Reads the message's window handle and $countdowns; queues that handle for
; CountDownTick(), which performs the INI write outside the message callback.
; Unrelated windows are ignored. Returns $GUI_RUNDEFMSG for Windows processing.
func CountDownMoved($gui, $message, $param, $position)
	#forceref $message, $param, $position
	if CountDownGuiIndex($gui) then $countdown_move_gui = $gui
	return $GUI_RUNDEFMSG
endfunc


; Hides a countdown when two caption presses arrive without a double-click.
; Reads the message's window and hit-test value, $countdowns and the preceding
; caption press globals. Uses Windows' double-click time to pair presses on
; the same countdown. Returns $GUI_RUNDEFMSG for Windows processing, whether
; it hides a countdown or records the first press. CountDownTitleDouble()
; handles frames that deliver the separate double-click message.
func CountDownTitleDispatch($gui, $message, $hit, $position)
	#forceref $message, $position
	if $hit <> $HTCAPTION then return $GUI_RUNDEFMSG
	local $index = CountDownGuiIndex($gui)
	if not $index then return $GUI_RUNDEFMSG
	local $double_time = DllCall("user32.dll", "uint", "GetDoubleClickTime")
	if @error or not IsArray($double_time) then return $GUI_RUNDEFMSG
	if $countdown_title_click_gui = $gui and TimerDiff($countdown_title_click_timer) < $double_time[0] then
		$countdown_title_click_gui = 0
		CountDownHideRow($index)
	else
		$countdown_title_click_gui = $gui
		$countdown_title_click_timer = TimerInit()
	endif
	return $GUI_RUNDEFMSG
endfunc


; Hides a countdown to the tray when its caption is double-clicked.
; Reads the message's window handle and hit-test value, plus $countdowns.
; Returns 0 for a countdown caption, suppressing Windows' default action;
; other windows and hit-test values return $GUI_RUNDEFMSG. Windows determines
; the double-click timing and distance for this message.
func CountDownTitleDouble($gui, $message, $hit, $position)
	#forceref $message, $position
	local $index = CountDownGuiIndex($gui)
	if $hit <> $HTCAPTION or not $index then return $GUI_RUNDEFMSG
	CountDownHideRow($index)
	return 0
endfunc


; Restores one minimized countdown dialog. Same suppression as minimize.
; Returns true.
func CountDownRestore()
	GUISetState(@SW_RESTORE, @GUI_WinHandle)
	return true
endfunc


; Defers countdown deletion until its window or menu callback has returned.
; Reads @GUI_WinHandle and $countdowns. Returns false for an unrelated window,
; or true after storing the owner handle in $countdown_close_gui. The tick
; deletes the matching timer outside the window or menu callback.
func CountDownMenuClose()
	if not CountDownGuiIndex(@GUI_WinHandle) then return false
	$countdown_close_gui = @GUI_WinHandle
	return true
endfunc


; Deletes the countdown whose context menu requested a close.
; Reads and clears $countdown_close_gui, then looks up its current row in
; $countdowns. Returns false if the window is absent, or CountDownRemove()'s
; result for its row. CountDownTick() calls this before processing timers.
func ServiceCountdownClose()
	local $index = CountDownGuiIndex($countdown_close_gui)
	$countdown_close_gui = 0
	if not $index then return false
	return CountDownRemove($index)
endfunc


; Aligns a countdown's full window with its minimal window after a drag.
; Reads a valid row and both window handles in $countdowns. Returns false if
; either position cannot be read, or true after moving the full window so
; both digit labels occupy the same screen position. Saving and expanding a
; minimal countdown call this function; neither window's visibility changes.
func CountDownFollowFull($index)
	local $full = $countdowns[$index][$COUNTDOWN_GUI]
	local $spot = WinGetPos($countdowns[$index][$COUNTDOWN_MINIGUI])
	local $offset = CountDownMiniOffset($full)
	if not IsArray($spot) or not IsArray($offset) then return false
	WinMove($full, "", $spot[0]-$offset[0], $spot[1]-$offset[1])
	return true
endfunc


; Determines the displacement that makes both countdown digit labels overlap.
; Reads the full window handle and readout layout constants. Returns [x, y]
; from the full window's top-left to the minimal window's top-left, or false
; if Windows cannot provide the positions. Both view transitions use this.
func CountDownMiniOffset($full)
	local $frame = WinGetPos($full)
	local $origin = DllStructCreate($tagPOINT)
	if not IsArray($frame) or not IsDllStruct($origin) then return false
	if not IsDllStruct(_WinAPI_ClientToScreen($full, $origin)) then return false
	local $offset[2] = [DllStructGetData($origin, "X")-$frame[0], _
		DllStructGetData($origin, "Y")-$frame[1]+$COUNTDOWN_READOUT_Y-$COUNTDOWN_MINI_READOUT_Y]
	return $offset
endfunc


; Preserves a dragged countdown position, recovering an invisible mini view
; only after a titlebar drag. Reads a valid row, $countdowns, $ini_path and
; $my_name. When check_minimal is true, a completely off-desktop prospective
; mini rectangle shifts the full window once; partial visibility is preserved.
; Mini drags align the full window without correction. Returns false if a
; required position is unavailable, or CountDownSavePos()'s result. The tick
; passes true for caption drag completion and false for readout drag release.
func CountDownSaveSpot($index, $check_minimal=false)
	local $full = $countdowns[$index][$COUNTDOWN_GUI]
	if $countdowns[$index][$COUNTDOWN_MINIMAL] then CountDownFollowFull($index)
	local $frame = WinGetPos($full)
	if not IsArray($frame) then return false
	if $check_minimal then
		local $offset = CountDownMiniOffset($full)
		local $mini_frame = WinGetPos($countdowns[$index][$COUNTDOWN_MINIGUI])
		if not IsArray($offset) or not IsArray($mini_frame) then return false
		local $mini_x = $frame[0]+$offset[0], $mini_y = $frame[1]+$offset[1]
		local $snapped = CountDownSnapSpot($mini_x, $mini_y, $mini_frame[2], $mini_frame[3])
		if $snapped[0] <> $mini_x or $snapped[1] <> $mini_y then WinMove($full, "", $snapped[0]-$offset[0], $snapped[1]-$offset[1])
	endif
	return CountDownSavePos(WinGetPos($full), $countdowns[$index][$COUNTDOWN_PREF])
endfunc


; Deletes the countdown whose window close event was delivered.
; Deletes one countdown dialog and drops its row, last row first to keep
; the table packed. A hidden timer rebuilds the tray, which drops its
; line and its section separator when no hidden row remains. Saves the
; dialog spot first and removes its consumed countdown snapshot entry.
; Restoration rollback leaves pending snapshot records intact. Reads the row.
; Cleanup failure is logged without preventing closure. Returns true.
;
func CountDownRemove($index)
	debug("CountDown remove row " & $index & " of " & $countdowns[0][0], @ScriptLineNumber, 1)
	if $index < 1 or $index > $countdowns[0][0] then return false
	if not $countdown_restore_loading and not RemoveCountdownSnapshotEntry($index) then debug("CountDown snapshot cleanup failed.", @ScriptLineNumber, 1)
	if CountDownIndex($countdown_press_label) = $index then CountDownEndPress()
	debug("CountDown remove hidden " & $countdowns[$index][$COUNTDOWN_HIDDEN] & " minimal " & $countdowns[$index][$COUNTDOWN_MINIMAL], @ScriptLineNumber, 1)
	local $was_hidden = $countdowns[$index][$COUNTDOWN_HIDDEN]
	if $countdowns[$index][$COUNTDOWN_TRAYITEM] then TrayItemDelete($countdowns[$index][$COUNTDOWN_TRAYITEM])
	if $countdowns[$index][$COUNTDOWN_MINIMAL] then CountDownFollowFull($index)
	CountDownSavePos(WinGetPos($countdowns[$index][$COUNTDOWN_GUI]), $countdowns[$index][$COUNTDOWN_PREF])
	GUIDelete($countdowns[$index][$COUNTDOWN_MINIGUI])
	GUIDelete($countdowns[$index][$COUNTDOWN_GUI])
	local $last = $countdowns[0][0]
	for $column = 0 to $COUNTDOWN_COLUMNS-1
		$countdowns[$index][$column] = $countdowns[$last][$column]
	next
	ReDim $countdowns[$last][$COUNTDOWN_COLUMNS]
	$countdowns[0][0] = $last-1
	if $was_hidden then RefreshTrayFor("countdowns")
	return true
endfunc


; Text for one hidden timer's tray line, from its live readout. Reads
; the row. Returns the line text.
func CountDownTrayText($index)
	return (IsMap($countdowns[$index][$COUNTDOWN_HIIT]) ? "HIIT " : "Countdown ") & GUICtrlRead($countdowns[$index][$COUNTDOWN_LABEL])
endfunc


; Rewrites one hidden timer's tray line from its live readout. Visible
; timers and rows with no line need nothing. Reads the row. Returns
; true when a line was rewritten.
func RefreshCountDownTrayText($index)
	if not $countdowns[$index][$COUNTDOWN_HIDDEN] then return false
	if not $countdowns[$index][$COUNTDOWN_TRAYITEM] then return false
	TrayItemSetText($countdowns[$index][$COUNTDOWN_TRAYITEM], CountDownTrayText($index))
	return true
endfunc


; Recovers a completely off-desktop mini rectangle after a titlebar drag.
; Reads its proposed position and size plus Windows' virtual desktop bounds;
; returns [x, y], moving an entirely invisible axis to the desktop's far edge.
; Any overlap on an axis preserves that coordinate. CountDownSaveSpot() calls
; this only for titlebar placement; view switches and mini drags do not.
func CountDownSnapSpot($want_x, $want_y, $win_w, $win_h)
	local $spot[2] = [$want_x, $want_y]
	local $desk_x = _WinAPI_GetSystemMetrics($SM_XVIRTUALSCREEN)
	local $desk_y = _WinAPI_GetSystemMetrics($SM_YVIRTUALSCREEN)
	local $desk_w = _WinAPI_GetSystemMetrics($SM_CXVIRTUALSCREEN)
	local $desk_h = _WinAPI_GetSystemMetrics($SM_CYVIRTUALSCREEN)
	if $want_x+$win_w <= $desk_x or $want_x >= $desk_x+$desk_w then $spot[0] = $desk_x+$desk_w-$win_w
	if $want_y+$win_h <= $desk_y or $want_y >= $desk_y+$desk_h then $spot[1] = $desk_y+$desk_h-$win_h
	return $spot
endfunc


; Prepares a timer's digits-only window for display or hidden restoration.
; Reads and updates the indexed $countdowns row, positions the minimal window
; over the full window's digits, sets full opacity and restarts its fade timer.
; The full window is hidden; show=false leaves the minimal window hidden.
; Returns true on success, or false if either window position is unavailable.
func CountDownShowMinimal($index, $show=true)
	local $full = $countdowns[$index][$COUNTDOWN_GUI]
	local $mini = $countdowns[$index][$COUNTDOWN_MINIGUI]
	local $frame = WinGetPos($full)
	local $offset = CountDownMiniOffset($full)
	if not IsArray($frame) or not IsArray($offset) then return false
	local $mini_x = $frame[0]+$offset[0]
	local $mini_y = $frame[1]+$offset[1]
	WinMove($mini, "", $mini_x, $mini_y)
	$countdowns[$index][$COUNTDOWN_ALPHA] = $COUNTDOWN_ALPHA_FULL
	$countdowns[$index][$COUNTDOWN_FADE_TIMER] = TimerInit()
	_WinAPI_SetLayeredWindowAttributes($mini, 0, $COUNTDOWN_ALPHA_FULL, $LWA_ALPHA)
	GUISetState(@SW_HIDE, $full)
	if $show then GUISetState(@SW_SHOW, $mini)
	debug("CountDown show minimal row " & $index, @ScriptLineNumber, 1)
	$countdowns[$index][$COUNTDOWN_MINIMAL] = true
	return true
endfunc


; Shows one timer's full dialog, hiding the digits-only one. The full
; dialog follows minimal drags by their offset. Reads the row. Returns
; true.
func CountDownShowFull($index)
	local $full = $countdowns[$index][$COUNTDOWN_GUI]
	local $mini = $countdowns[$index][$COUNTDOWN_MINIGUI]
	CountDownFollowFull($index)
	GUISetState(@SW_HIDE, $mini)
	GUISetState(@SW_SHOW, $full)
	WinActivate($full)
	debug("CountDown show full row " & $index, @ScriptLineNumber, 1)
	$countdowns[$index][$COUNTDOWN_MINIMAL] = false
	$countdowns[$index][$COUNTDOWN_ALPHA] = $COUNTDOWN_ALPHA_FULL
	return true
endfunc


; Updates all countdown readouts before running expired timers' tasks.
; Reads and updates $countdowns and the countdown mouse and position globals.
; Collects expired window handles in reverse row order, then looks up each
; surviving, running timer before finishing it. Completion tasks can remove
; rows or call this function again; completed or removed timers are skipped.
; Open selector dropdowns keep the full view visible and reset hover dwell.
; Returns no value. CheckStuff() calls it while countdown windows exist.
func CountDownTick()
	if $countdown_reload_pending or $countdown_restore_loading then return
	if $countdown_close_gui then ServiceCountdownClose()
	if $countdown_input[0][0] then
		local $input = $countdown_input
		redim $countdown_input[1][2]
		$countdown_input[0][0] = 0
		for $input_index = 1 to $input[0][0]
			local $input_row = CountDownGuiIndex($input[$input_index][0])
			if not $input_row then continueloop
			if $input[$input_index][1] then
				CountDownSaveSpot($input_row)
			else
				CountDownStartStop($input_row)
			endif
		next
	endif
	if $countdown_move_gui then
		local $moved_index = CountDownGuiIndex($countdown_move_gui)
		$countdown_move_gui = 0
		if $moved_index then CountDownSaveSpot($moved_index, true)
	endif
	if not $countdowns[0][0] then return
	local $finished_guis[$countdowns[0][0]], $finished_count = 0
	for $i = $countdowns[0][0] to 1 step -1
		if $countdowns[$i][$COUNTDOWN_RUNNING] then
			local $left = _DateDiff("s", _NowCalc(), $countdowns[$i][$COUNTDOWN_END])
			if IsMap($countdowns[$i][$COUNTDOWN_HIIT]) then $left = HIITTick($i)
			if $left <= 0 then
				$finished_guis[$finished_count] = $countdowns[$i][$COUNTDOWN_GUI]
				$finished_count += 1
			else
				CountDownSetReadout($i, $left)
				RefreshCountDownTrayText($i)
			endif
		elseif $countdowns[$i][$COUNTDOWN_FLASH] then
			if TimerDiff($countdowns[$i][$COUNTDOWN_FLASH_TIMER]) >= $COUNTDOWN_FLASH_MS then
				$countdowns[$i][$COUNTDOWN_FLASH_TIMER] = TimerInit()
				$countdowns[$i][$COUNTDOWN_FLASH_ON] = not $countdowns[$i][$COUNTDOWN_FLASH_ON]
				local $color = $countdown_text_color
				if $countdowns[$i][$COUNTDOWN_FLASH_ON] then $color = $warning_color
				CountDownSetReadout($i, -1, $color)
			endif
		endif
	next
	for $finished = 0 to $finished_count-1
		local $index = CountDownGuiIndex($finished_guis[$finished])
		if not $index then continueloop
		if not $countdowns[$index][$COUNTDOWN_RUNNING] then continueloop
		if _DateDiff("s", _NowCalc(), $countdowns[$index][$COUNTDOWN_END]) <= 0 then CountDownFinished($index)
	next
	local $mouse_down = $countdown_press_down or _IsPressed("01")
	local $mouse = MouseGetPos()
	for $mode_index = $countdowns[0][0] to 1 step -1
		if $countdowns[$mode_index][$COUNTDOWN_HIDDEN] then continueloop
		if not $countdowns[$mode_index][$COUNTDOWN_MINIMAL] then
			local $selector_open = false
			for $column = $COUNTDOWN_COMBO_H to $COUNTDOWN_COMBO_S
				if GUICtrlSendMsg($countdowns[$mode_index][$column], $CB_GETDROPPEDSTATE, 0, 0) then $selector_open = true
			next
			if $selector_open then
				$countdowns[$mode_index][$COUNTDOWN_STEADY] = 0
				continueloop
			endif
		endif
		if not $mouse_down then
			local $active_gui = CountDownActiveGui($mode_index)
			local $frame = WinGetPos($active_gui)
			if IsArray($frame) then
				local $pad = 0
				if $countdowns[$mode_index][$COUNTDOWN_MINIMAL] then $pad = $COUNTDOWN_HOVER_MARGIN
				local $over = $mouse[0] >= $frame[0]-$pad and $mouse[0] <= $frame[0]+$frame[2]+$pad and _
					$mouse[1] >= $frame[1]-$pad and $mouse[1] <= $frame[1]+$frame[3]+$pad
				if $over = $countdowns[$mode_index][$COUNTDOWN_MINIMAL] then
					if not $countdowns[$mode_index][$COUNTDOWN_STEADY] then $countdowns[$mode_index][$COUNTDOWN_STEADY] = TimerInit()
					if TimerDiff($countdowns[$mode_index][$COUNTDOWN_STEADY]) >= $COUNTDOWN_SETTLE_MS then
						$countdowns[$mode_index][$COUNTDOWN_STEADY] = 0
						if $over then
							CountDownShowFull($mode_index)
						else
							CountDownShowMinimal($mode_index)
						endif
					endif
				else
					$countdowns[$mode_index][$COUNTDOWN_STEADY] = 0
				endif
			endif
		endif
		if $countdowns[$mode_index][$COUNTDOWN_MINIMAL] then
			local $target_alpha = Round($COUNTDOWN_ALPHA_FULL*(100-$countdown_transparency)/100)
			if $countdowns[$mode_index][$COUNTDOWN_ALPHA] > $target_alpha then
				local $fade_fraction = TimerDiff($countdowns[$mode_index][$COUNTDOWN_FADE_TIMER])/$COUNTDOWN_FADE_MS
				if $fade_fraction > 1 then $fade_fraction = 1
				local $alpha = Int($COUNTDOWN_ALPHA_FULL-($COUNTDOWN_ALPHA_FULL-$target_alpha)*$fade_fraction)
				if $alpha <> $countdowns[$mode_index][$COUNTDOWN_ALPHA] then
					$countdowns[$mode_index][$COUNTDOWN_ALPHA] = $alpha
					_WinAPI_SetLayeredWindowAttributes($countdowns[$mode_index][$COUNTDOWN_MINIGUI], 0, $alpha, $LWA_ALPHA)
				endif
			endif
		endif
	next
endfunc


; Leaves one finished countdown open flashing its warning color. Reads the row.
; Returns true.
;
func CountDownFlashOpen($index)
	$countdowns[$index][$COUNTDOWN_RUNNING] = false
	$countdowns[$index][$COUNTDOWN_FLASH] = true
	$countdowns[$index][$COUNTDOWN_FLASH_ON] = true
	$countdowns[$index][$COUNTDOWN_FLASH_TIMER] = TimerInit()
	CountDownSetReadout($index, 0, $warning_color, $COUNTDOWN_TIP_START)
	RefreshCountDownTrayText($index)
	return true
endfunc


; Finishes one countdown. A completion value fires and, unless keeping,
; closes the dialog first; a bare file path plays, anything else runs as
; a task. A disabled completion item, empty value or kept dialog stays open
; flashing in warning_color. Reads the completion override and menu check
; state; HIIT reads hiit_default_task at use time.
; Other timers with Default read countdown_complete at use time. HIIT marks
; the workout expired so a subsequent start begins again. A hidden timer that
; remains flashing is restored without taking focus. Returns true.
;
func CountDownFinished($index)
	debug("CountDown finished row " & $index & " of " & $countdowns[0][0], @ScriptLineNumber, 1)
	if not RemoveCountdownSnapshotEntry($index) then debug("CountDown snapshot cleanup failed.", @ScriptLineNumber, 1)
	local $hiit_state = $countdowns[$index][$COUNTDOWN_HIIT]
	if IsMap($hiit_state) then
		$hiit_state["remaining"] = 0
		$countdowns[$index][$COUNTDOWN_HIIT] = $hiit_state
		WinSetTitle($countdowns[$index][$COUNTDOWN_GUI], "", "HIIT complete")
	endif
	local $completion = ""
	if BitAND(GUICtrlRead($countdowns[$index][$COUNTDOWN_TASKITEM]), $GUI_CHECKED) then
		if IsMap($countdowns[$index][$COUNTDOWN_HIIT]) then
			$completion = $hiit_default_task
		elseif $countdowns[$index][$COUNTDOWN_TASK] = default then
			$completion = ReadNotificationSound("countdown_complete")
		else
			$completion = $countdowns[$index][$COUNTDOWN_TASK]
		endif
	endif
	if ($completion = "" or $keep_countdown = $ON) and $countdowns[$index][$COUNTDOWN_HIDDEN] then CountDownRestoreRow($index, false)
	if $completion = "" then
		CountDownFlashOpen($index)
		return true
	endif
	local $trigger = "countdown_" & $countdowns[$index][$COUNTDOWN_GUI]
	local $file = DeTokenizeString(FixPathSlashes($completion))
	local $is_file = FileExists($file)
	if $keep_countdown = $ON then
		CountDownFlashOpen($index)
	else
		CountDownRemove($index)
	endif
	if $is_file then
		SoundPlay($file, 0)
	else
		$current_trigger = $trigger
		KeyBindAction($completion)
	endif
	return true
endfunc

; Loads CountDown preferences before timer dialogs use their appearance.
; Reads ini_path, my_name and the CountDown default constants. Updates
; keep_countdown, countdown_corner_radius, countdown_text_color,
; countdown_background_color, warning_color and countdown_transparency.
; Clamps negative corners to zero and transparency to 0..95. Returns true;
; GetPrefs() calls this when loading application preferences.
func ReadCountDownPreferences()
	$keep_countdown = IniReadCheckBoxValue($ini_path, $my_name, "keep_countdown", $OFF)
	$countdown_corner_radius = Int(KeyBindIniRead($ini_path, $my_name, "countdown_corner_radius", 6))
	if $countdown_corner_radius < 0 then $countdown_corner_radius = 0
	$countdown_text_color = ParseColorValue(KeyBindIniRead($ini_path, $my_name, "countdown_text_color", $COUNTDOWN_COLOR_NORMAL))
	$countdown_background_color = ParseColorValue(KeyBindIniRead($ini_path, $my_name, "countdown_background_color", _WinAPI_GetSysColor($COLOR_3DFACE)))
	$warning_color = ParseColorValue(KeyBindIniRead($ini_path, $my_name, "warning_color", $DEFAULT_WARNING_COLOR))
	$countdown_transparency = Int(KeyBindIniRead($ini_path, $my_name, "countdown_transparency", $COUNTDOWN_TRANSPARENCY_DEFAULT))
	if $countdown_transparency < 0 then $countdown_transparency = 0
	if $countdown_transparency > $COUNTDOWN_TRANSPARENCY_MAX then $countdown_transparency = $COUNTDOWN_TRANSPARENCY_MAX
	return true
endfunc

; Restores tray entries for hidden timers when the application tray rebuilds.
; Reads and updates countdowns: hidden rows get a restore item and callback;
; visible rows get a zero tray-item ID. Returns true after creating entries.
; MakeTray() calls this beneath About, before creating the Tools menu.
func CreateCountDownTrayItems()
	; Hidden countdown timers, one restore line each in their own section
	; under About. Rebuilt with the tray, so ids stay current.
	local $hidden_section = false
	for $hidden_index = 1 to $countdowns[0][0]
		if $countdowns[$hidden_index][$COUNTDOWN_HIDDEN] then
			if not $hidden_section then
				$hidden_section = true
				TrayCreateItem("")
			endif
			$countdowns[$hidden_index][$COUNTDOWN_TRAYITEM] = TrayCreateItem(CountDownTrayText($hidden_index))
			TrayItemSetOnEvent(-1, "CountDownTrayRestore")
		else
			$countdowns[$hidden_index][$COUNTDOWN_TRAYITEM] = 0
		endif
	next
	return true
endfunc

; Opens a waiting countdown dialog from the tray.
;
func TrayCountDown()
	CountDown("")
	return true
endfunc
