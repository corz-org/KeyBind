#include-once
global const $RECORDER_VERSION = "1.4.6"

; KeyBind Macro Recorder
;
; Records the user's actions (typing, clicks, drags, wheel, window switches,
; mid-record HotKey jobs) and saves everything to an editable .kc script.
;
; All state and logic lives here. KeyBind.au3 only hooks up:
;	#include, $record_hotkey pref, toggle HotKeySet, two DoAction cases,
;	BeginForeign/EndForeign around DoAction() in KeyBindAction(),
;	one tray item, RecorderCancel() in OnExit().
;
; Capture and emission are deliberately separate. Hooks append tiny raw events
; to $recorder_events; RecorderBuildScript() coalesces them once, at
; StopRecording(). Nothing in the hooks touches the disk, GUI, MsgBox or
; any window API (hook-context calls prove unreliable): mouse events carry
; bare coords plus the active handle, and RecorderResolveWindows() turns
; them window-relative later, from the poller and at stop. Buffer-full is
; handled by pausing capture, never by popping UI from hook context.
;
;	This was mostly written by AI.

#include <GUIConstantsEx.au3>
#include <WindowsConstants.au3>
#include <GuiListBox.au3>
#include <Process.au3>


; Private hook/input constants (REC_ prefixed, to avoid collision with AutoIt).
global const $REC_HC_ACTION = 0
global const $REC_WH_KEYBOARD = 13
global const $REC_WH_MOUSE = 14
global const $REC_WM_KEYDOWN = 0x0100
global const $REC_WM_KEYUP = 0x0101
global const $REC_WM_SYSKEYDOWN = 0x0104
global const $REC_WM_SYSKEYUP = 0x0105
global const $REC_LLKHF_INJECTED = 0x10
global const $REC_M_MOVE = 0x0200
global const $REC_M_LDOWN = 0x0201
global const $REC_M_LUP = 0x0202
global const $REC_M_RDOWN = 0x0204
global const $REC_M_RUP = 0x0205
global const $REC_M_MDOWN = 0x0207
global const $REC_M_MUP = 0x0208
global const $REC_M_WHEEL = 0x020A
global const $REC_M_XDOWN = 0x020B
global const $REC_M_XUP = 0x020C
global const $REC_VK_BACK = 0x08
global const $REC_VK_TAB = 0x09
global const $REC_VK_RETURN = 0x0D
global const $REC_VK_SHIFT = 0x10
global const $REC_VK_CONTROL = 0x11
global const $REC_VK_MENU = 0x12
global const $REC_VK_PAUSE = 0x13
global const $REC_VK_CAPITAL = 0x14
global const $REC_VK_ESCAPE = 0x1B
global const $REC_VK_SPACE = 0x20
global const $REC_VK_PRIOR = 0x21
global const $REC_VK_NEXT = 0x22
global const $REC_VK_END = 0x23
global const $REC_VK_HOME = 0x24
global const $REC_VK_LEFT = 0x25
global const $REC_VK_UP = 0x26
global const $REC_VK_RIGHT = 0x27
global const $REC_VK_DOWN = 0x28
global const $REC_VK_PRINT = 0x2C
global const $REC_VK_INSERT = 0x2D
global const $REC_VK_DELETE = 0x2E
global const $REC_VK_LWIN = 0x5B
global const $REC_VK_RWIN = 0x5C
global const $REC_VK_F1 = 0x70
global const $REC_VK_NUMLOCK = 0x90
global const $REC_VK_SCROLL = 0x91
global const $REC_VK_LSHIFT = 0xA0
global const $REC_VK_RSHIFT = 0xA1
global const $REC_VK_LCONTROL = 0xA2
global const $REC_VK_RCONTROL = 0xA3
global const $REC_VK_LMENU = 0xA4
global const $REC_VK_RMENU = 0xA5
global const $REC_VK_OEM_1 = 0xBA
global const $REC_VK_OEM_PLUS = 0xBB
global const $REC_VK_OEM_COMMA = 0xBC
global const $REC_VK_OEM_MINUS = 0xBD
global const $REC_VK_OEM_PERIOD = 0xBE
global const $REC_VK_OEM_2 = 0xBF
global const $REC_VK_OEM_3 = 0xC0
global const $REC_VK_OEM_4 = 0xDB
global const $REC_VK_OEM_5 = 0xDC
global const $REC_VK_OEM_6 = 0xDD
global const $REC_VK_OEM_7 = 0xDE
global const $REC_GWL_STYLE = -16
global const $REC_ES_PASSWORD = 0x20
global const $REC_WIN_MAXIMIZED = 32
global const $REC_SCAN_SPACE = 0x39
global const $REC_GA_ROOT = 2

; Session state.
global $recorder_active = false
global $recorder_paused = false
global $recorder_foreign = 0
global $recorder_overflow = false
global $recording_editor_open = false
global $recorder_events[513] = [0]
global $recorder_start = 0
global $recorder_saved_path = ""
global $recorder_dest_hint = ""
global $recorder_append_hint = false
global $recorder_was_suspended = $OFF
global $recorder_confirm_open = false
global $recording_editor_geom[4] = [700, 210, 0, 0]

; Live input tracking (hooks only).
global $recorder_shift = false
global $recorder_ctrl = false
global $recorder_alt = false
global $recorder_win = false
global $recorder_shift_l = false
global $recorder_shift_r = false
global $recorder_ctrl_l = false
global $recorder_ctrl_r = false
global $recorder_alt_l = false
global $recorder_alt_r = false
global $recorder_win_l = false
global $recorder_win_r = false
global $recorder_caps = false
global $recorder_pw_skip = false
global $recorder_pw_noted = false
global $recorder_last_handle = ""
global $recorder_last_clip = ""
global $recorder_mouse_x = 0
global $recorder_mouse_y = 0
global $recorder_down_x = 0
global $recorder_down_y = 0
global $recorder_down_t = 0
global $recorder_down_button = ""
global $recorder_down_h0 = ""
global $recorder_resolve_from = 1
global $recorder_has_down = false
global $recorder_wheel_rem = 0
global $recorder_toggle_vk = 0
global $recorder_kb_proc = 0
global $recorder_kb_hook = 0
global $recorder_m_proc = 0
global $recorder_m_hook = 0
global $recorder_tip_count = -1

; Options (loaded from ini at Start, tweaked live via SetOption).
global $recorder_opt_settle = 350
global $recorder_opt_min_pause = 750
global $recorder_opt_click_ms = 450
global $recorder_opt_jitter = 6
global $recorder_opt_drag = 8
global $recorder_opt_hotkeys = "embed"
global $recorder_opt_skip_pw = $ON
global $recorder_opt_max_events = 5000
global $recorder_opt_edit = $ON
global $recorder_opt_stoplag = 800
global $recorder_opt_coords = "absolute"

; Last flushed send chunk (for Copy()/Cut() synthesis on CLIP events).
global $recorder_emit_send_idx = 0
global $recorder_emit_send_text = ""
global $recorder_emit_send_ms = 0



; Read recorder prefs from the KeyBind ini (set sane defaults if absent).
;
func RecorderLoadPrefs()
	debug("RecorderLoadPrefs() ------------------------------------------>", @ScriptLineNumber, 3)
	$record_hotkey = KeyBindIniRead($ini_path, $my_name, "record_hotkey", "^!#{F9}")
	$recorder_opt_settle = Int(KeyBindIniRead($ini_path, $my_name, "record_settle_ms", 350))
	$recorder_opt_min_pause = Int(KeyBindIniRead($ini_path, $my_name, "record_min_pause_ms", 750))
	$recorder_opt_click_ms = Int(KeyBindIniRead($ini_path, $my_name, "record_click_ms", 450))
	$recorder_opt_jitter = Int(KeyBindIniRead($ini_path, $my_name, "record_jitter_px", 6))
	$recorder_opt_drag = Int(KeyBindIniRead($ini_path, $my_name, "record_drag_px", 8))
	$recorder_opt_hotkeys = StringLower(KeyBindIniRead($ini_path, $my_name, "record_hotkeys", "embed"))
	if $recorder_opt_hotkeys <> "raw" then $recorder_opt_hotkeys = "embed"
	$recorder_opt_skip_pw = IniReadCheckBoxValue($ini_path, $my_name, "record_skip_passwords", $ON)
	$recorder_opt_max_events = Int(KeyBindIniRead($ini_path, $my_name, "record_max_events", 5000))
	if $recorder_opt_max_events < 100 then $recorder_opt_max_events = 100
	$recorder_opt_edit = IniReadCheckBoxValue($ini_path, $my_name, "recorder_edit", $ON)
	$recorder_opt_stoplag = Int(KeyBindIniRead($ini_path, $my_name, "record_stoplag_ms", 800))
	$recorder_opt_coords = StringLower(KeyBindIniRead($ini_path, $my_name, "record_coords", "absolute"))
	if $recorder_opt_coords <> "window" then $recorder_opt_coords = "absolute"
endfunc



; Changes one recorder option immediately without saving preferences. Takes
; option name and value; updates the corresponding recorder_opt_* global and
; returns true, or returns false for unknown names and skip_passwords. Numeric
; options use Int(); unknown hotkeys/coords values select embed/absolute. Values
; last until reload. RecorderControl() and internal callers use this setter.
func SetRecorderOption($name, $value)
	debug("SetRecorderOption() ------------------------------------------>", @ScriptLineNumber, 3)
	switch StringLower($name)
		case "settle_ms"
			$recorder_opt_settle = Int($value)
		case "min_pause_ms"
			$recorder_opt_min_pause = Int($value)
		case "click_ms"
			$recorder_opt_click_ms = Int($value)
		case "jitter_px"
			$recorder_opt_jitter = Int($value)
		case "drag_px"
			$recorder_opt_drag = Int($value)
		case "hotkeys"
			$recorder_opt_hotkeys = StringLower($value)
			if $recorder_opt_hotkeys <> "raw" then $recorder_opt_hotkeys = "embed"
		case "skip_passwords"
			return false
		case "max_events"
			$recorder_opt_max_events = Int($value)
		case "edit"
			$recorder_opt_edit = $value
		case "stoplag_ms"
			$recorder_opt_stoplag = Int($value)
		case "coords"
			$recorder_opt_coords = StringLower($value)
			if $recorder_opt_coords <> "window" then $recorder_opt_coords = "absolute"
		case else
			return false
	endswitch
	return true
endfunc


; Exposes live recorder options to tasks without persisting them. Takes
; RecorderControl(option|value), reads no globals directly and delegates to
; SetRecorderOption(). Returns its Boolean success value, or false when exactly
; two parameters and a nonempty option are not supplied. RecorderAddTaskLines()
; excludes these commands from replay; skip_passwords is refused by the setter.
func RecorderControl($command)
	TrimCommandLine($command)
	local $parameters = StringSplit($command, "|", $STR_ENTIRESPLIT)
	if $parameters[0] <> 2 or not $parameters[1] then return false
	return SetRecorderOption($parameters[1], $parameters[2])
endfunc


; Are we capturing right now?
;
func RecorderIsActive()
	return $recorder_active
endfunc


; HotKey + tray entry point. Toggles record/stop (never while editing).
;
func RecorderToggle()
	if $recording_editor_open then return
	if $recorder_active then
		RecorderStop(true)
	else
		RecorderStart("")
	endif
endfunc


; Splits a Record() destination into path and append flag. Takes the raw
; inner text; reads nothing, writes nothing. Returns [path, append]:
; blank or "-" means choose at save time; a present flag parses as a
; boolean defaulting to overwrite. Sets @error 1 for an invalid flag.
func RecorderSplitDest($dest)
	local $split[2] = ["", false]
	local $bar = StringInStr($dest, "|")
	local $file = $dest, $flag = ""
	if $bar > 0 then
		$file = StringLeft($dest, $bar-1)
		$flag = StringMid($dest, $bar+1)
	endif
	$file = StringStripWS($file, $STR_STRIP_ENDS)
	if $file <> "" and $file <> "-" then $split[0] = DeTokenizeString(FixPathSlashes($file))
	if $flag = "" then return $split
	local $state = ParseCommandBool(StringStripWS($flag, $STR_STRIP_ENDS))
	if $state = $STATE_INVALID then return SetError(1, 0, $split)
	$split[1] = $state = $ON
	return $split
endfunc


; DoAction() entry point. Handles Record([path[|append]]) and StopRecording().
;
func RecorderCommand($command)
	debug("RecorderCommand() -------------------------------------------->", @ScriptLineNumber, 3)
	if StringLeft($command, 7) = "Record(" then
		local $dest = StringMid($command, 8)
		$dest = StringMid($dest, 1, StringInStr($dest, ")", 0, -1) - 1)
		local $split = RecorderSplitDest($dest)
		if @error then return false
		return RecorderStart($split[0], $split[1])
	endif
	if $command = "StopRecording()" then
		RecorderStop(true)
		return @Error = 0
	endif
	return false
endfunc


; Begin a capture session. Suspends triggers/sentinels, keeps HotKeys live.
;
func RecorderStart($dest_path = "", $append = false)
	debug("RecorderStart() ---------------------------------------------->", @ScriptLineNumber, 3)
	if $recorder_active or $recording_editor_open then return false
	RecorderLoadPrefs()
	if InArray($known_keys, $record_hotkey) then
		debug("record_hotkey is also a user HotKey - recorder wins while recording.", @ScriptLineNumber, 1)
	endif
	$recorder_was_suspended = $suspended
	redim $recorder_events[513]
	$recorder_events[0] = 0
	$recorder_foreign = 0
	$recorder_overflow = false
	$recorder_paused = false
	$recorder_shift = false
	$recorder_ctrl = false
	$recorder_alt = false
	$recorder_win = false
	$recorder_shift_l = false
	$recorder_shift_r = false
	$recorder_ctrl_l = false
	$recorder_ctrl_r = false
	$recorder_alt_l = false
	$recorder_alt_r = false
	$recorder_win_l = false
	$recorder_win_r = false
	$recorder_caps = _IsPressed("14")
	$recorder_pw_skip = false
	$recorder_pw_noted = false
	$recorder_last_handle = ""
	$recorder_last_clip = ClipGet()
	$recorder_has_down = false
	$recorder_down_h0 = ""
	$recorder_resolve_from = 1
	$recorder_wheel_rem = 0
	$recorder_dest_hint = $dest_path
	$recorder_append_hint = $append
	$recorder_saved_path = ""
	$recorder_toggle_vk = RecorderMainKeyVK($record_hotkey)
	$recorder_tip_count = -1
	$recorder_kb_proc = DllCallbackRegister("RecorderKeyboardHook", "long", "int;wparam;lparam")
	$recorder_kb_hook = _WinAPI_SetWindowsHookEx($REC_WH_KEYBOARD, DllCallbackGetPtr($recorder_kb_proc), _WinAPI_GetModuleHandle(0))
	$recorder_m_proc = DllCallbackRegister("RecorderMouseHook", "long", "int;wparam;lparam")
	$recorder_m_hook = _WinAPI_SetWindowsHookEx($REC_WH_MOUSE, DllCallbackGetPtr($recorder_m_proc), _WinAPI_GetModuleHandle(0))
	if not $recorder_kb_hook or not $recorder_m_hook then
		RecorderReleaseHooks()
		debug("RecorderStart() FAILED to install hooks.", @ScriptLineNumber, 1)
		return false
	endif
	AdlibRegister("RecorderPoll", 250)
	$recorder_start = TimerInit()
	$recorder_active = true
	SetSuspended($ON, false)
	SetHotKeys()
	if $record_hotkey then HotKeySet($record_hotkey, "RecorderToggle")
	RecorderTip("REC buffering")
	RecorderSyncTrayText()
	DisplayTooltipMessage("RECORDING! Press " & HotKeyToUserString($record_hotkey, false) & " to stop.", 2500, "KeyBind Recorder")
	return true
endfunc


; Finish recording and deliver the script through the editor or a file.
; Reads recorder state and options; restores suspension and builds the script.
; Returns "" when inactive, otherwise the script (including editor changes).
; With $with_edit true, $recorder_opt_edit selects the editor or file saving;
; false returns the script without either. Direct saving uses
; $recorder_dest_hint, or asks for a path when empty. @extended is 1 for a
; saved file, 2 for an editor copy, or 0 otherwise; @error is 1 on direct save
; failure, 0 otherwise. Cancelling the Save dialog leaves the events in memory.
; Called by the recording hotkey, tray action, and StopRecording() task.
;
func RecorderStop($with_edit = true)
	debug("RecorderStop() ----------------------------------------------->", @ScriptLineNumber, 3)
	if not $recorder_active then return ""
	RecorderTrimToggleEcho()
	$recorder_active = false
	$recorder_foreign = 0
	RecorderReleaseHooks()
	AdlibUnRegister("RecorderPoll")
	if $recorder_was_suspended = $OFF then
		SetSuspended($OFF, false)
	else
		UnSetHotKeys()
	endif
	RecorderTip("")
	RecorderSyncTrayText()
	RecorderResolveWindows()
	local $script = RecorderBuildScript()
	local $code = 0
	local $save_error = 0
	if $with_edit then
		if $recorder_opt_edit = $ON then
			$script = RecordingEditor($script, $recorder_dest_hint, $recorder_append_hint)
			$code = @Extended
		else
			local $saved = RecorderSaveScript($script, $recorder_dest_hint, false, $recorder_append_hint)
			$save_error = @Error
			if $saved then $code = 1
		endif
	endif
	return SetError($save_error, $code, $script)
endfunc


; Abandon the session silently (used by OnExit and Abort paths).
;
func RecorderCancel($restore_suspend = true)
	if $recording_editor_open then return false
	if not $recorder_active then return true
	$recorder_active = false
	$recorder_foreign = 0
	RecorderReleaseHooks()
	AdlibUnRegister("RecorderPoll")
	if $restore_suspend then
		if $recorder_was_suspended = $OFF then
			SetSuspended($OFF, false)
		else
			UnSetHotKeys()
		endif
		RecorderTip("")
		RecorderSyncTrayText()
	endif
	redim $recorder_events[513]
	$recorder_events[0] = 0
	return true
endfunc


; Pause capture without stopping (so coffee breaks don't become Pause(900000)).
;
func RecorderPauseToggle()
	debug("RecorderPauseToggle() ---------------------------------------->", @ScriptLineNumber, 3)
	if not $recorder_active then return false
	$recorder_paused = not $recorder_paused
	if $recorder_paused then
		RecorderTip("REC paused")
	else
		RecorderTip("REC buffering..")
	endif
	return $recorder_paused
endfunc


; Re-emit the script from the buffered events with current options.
;
func RecorderGetScript()
	debug("RecorderGetScript() ------------------------------------------>", @ScriptLineNumber, 3)
	if not $recorder_events[0] then return ""
	RecorderResolveWindows()
	return RecorderBuildScript()
endfunc


; Called around DoAction() in KeyBindAction(). Marks foreign (KeyBind-fired)
; tasks so their injected keys are skipped, and logs the task for embedding.
;
func RecorderBeginForeign($trigger, $task, $is_override)
	if not $recorder_active or $recorder_paused then return
	$recorder_foreign += 1
	if $is_override then
		RecorderPush("EXT", $trigger, $task)
	else
		RecorderPush("HOT", $trigger, $task)
	endif
endfunc


func RecorderEndForeign()
	if $recorder_foreign > 0 then $recorder_foreign -= 1
endfunc


; Append one raw event. Columns: ms @TAB type @TAB d1 @TAB d2.
;
func RecorderPush($type, $d1, $d2 = "")
	if not $recorder_active then return false
	if $recorder_events[0] >= $recorder_opt_max_events then
		if not $recorder_overflow then
			$recorder_overflow = true
			$recorder_paused = true
		RecorderTip("REC BUFFER FULL - stop to edit")
		endif
		return false
	endif
	$d1 = StringReplace(StringReplace($d1, @TAB, " "), @CR, "")
	$d2 = StringReplace(StringReplace($d2, @TAB, " "), @CR, "")
	local $count = $recorder_events[0] + 1
	if $count >= UBound($recorder_events) then redim $recorder_events[UBound($recorder_events) + 512]
	$recorder_events[$count] = Int(TimerDiff($recorder_start)) & @TAB & $type & @TAB & $d1 & @TAB & $d2
	$recorder_events[0] = $count
	return true
endfunc


; Drop the record-toggle's own key echo at the tail (its keydowns land in
; the hooks just before the HotKeySet message stops the session).
;
func RecorderTrimToggleEcho()
	debug("RecorderTrimToggleEcho() ------------------------------------->", @ScriptLineNumber, 3)
	if not $recorder_events[0] or not $recorder_toggle_vk then return
	local $token = RecorderTokenForVK($recorder_toggle_vk)
	if not $token then return
	local $stop_ms = Int(TimerDiff($recorder_start))
	local $count = $recorder_events[0]
	while $count > 0
		local $parts = StringSplit($recorder_events[$count], @TAB, $STR_ENTIRESPLIT)
		if not IsArray($parts) or $parts[0] < 3 then exitloop
		if $parts[2] <> "K" or $parts[3] <> $token then exitloop
		if ($stop_ms - Int($parts[1])) > $recorder_opt_stoplag then exitloop
		$count -= 1
	wend
	$recorder_events[0] = $count
endfunc


; Map the toggle HotKey's main key to a VK (for echo suppression).
;
func RecorderMainKeyVK($hotkey)
	debug("RecorderMainKeyVK() ------------------------------------------>", @ScriptLineNumber, 3)
	local $key = $hotkey
	while StringLeft($key, 1) = "^" or StringLeft($key, 1) = "!" or StringLeft($key, 1) = "+" or StringLeft($key, 1) = "#"
		$key = StringMid($key, 2)
	wend
	$key = StringStripWS($key, $STR_STRIP_ENDS)
	if StringLeft($key, 1) = "{" and StringRight($key, 1) = "}" then
		local $inner = StringUpper(StringMid($key, 2, StringLen($key) - 2))
		if StringLeft($inner, 1) = "F" and StringIsDigit(StringMid($inner, 2)) then
			local $num = Int(StringMid($inner, 2))
			if $num >= 1 and $num <= 24 then return $REC_VK_F1 + $num - 1
		endif
		switch $inner
			case "ENTER"
				return $REC_VK_RETURN
			case "TAB"
				return $REC_VK_TAB
			case "ESC"
				return $REC_VK_ESCAPE
			case "SPACE"
				return $REC_VK_SPACE
			case "PAUSE"
				return $REC_VK_PAUSE
		endswitch
		return 0
	endif
	if StringLen($key) = 1 then return Asc(StringUpper($key))
	return 0
endfunc


; Canonical Send token for a VK (used for echo trimming).
;
func RecorderTokenForVK($vk)
	switch $vk
		case $REC_VK_RETURN
			return "{ENTER}"
		case $REC_VK_TAB
			return "{TAB}"
		case $REC_VK_ESCAPE
			return "{ESC}"
		case $REC_VK_PRIOR
			return "{PGUP}"
		case $REC_VK_NEXT
			return "{PGDN}"
		case $REC_VK_END
			return "{END}"
		case $REC_VK_HOME
			return "{HOME}"
		case $REC_VK_LEFT
			return "{LEFT}"
		case $REC_VK_UP
			return "{UP}"
		case $REC_VK_RIGHT
			return "{RIGHT}"
		case $REC_VK_DOWN
			return "{DOWN}"
		case $REC_VK_INSERT
			return "{INS}"
		case $REC_VK_DELETE
			return "{DEL}"
		case $REC_VK_NUMLOCK
			return "{NUMLOCK}"
		case $REC_VK_SCROLL
			return "{SCROLLLOCK}"
		case $REC_VK_CAPITAL
			return "{CAPSLOCK}"
		case $REC_VK_PRINT
			return "{PRINTSCREEN}"
		case $REC_VK_PAUSE
			return "{PAUSE}"
	endswitch
	if $vk >= $REC_VK_F1 and $vk <= $REC_VK_F1 + 23 then return "{F" & ($vk - $REC_VK_F1 + 1) & "}"
	return ""
endfunc


; Low-level keyboard hook. Passive: logs fast, always passes through.
; NOTE: no debug()/disk/GUI in here - hook context must stay tiny.
;
func RecorderKeyboardHook($code, $w_param, $l_param)
	if $recorder_kb_hook = 0 then return 1
	if $code < 0 then return _WinAPI_CallNextHookEx($recorder_kb_hook, $code, $w_param, $l_param)
	if $recorder_active and not $recorder_paused and $recorder_foreign = 0 and not $recorder_overflow then
		local $info = DllStructCreate("dword vk;dword scan;dword flags;dword time;ptr extra", $l_param)
		local $vk = DllStructGetData($info, "vk")
		local $scan = DllStructGetData($info, "scan")
		local $flags = DllStructGetData($info, "flags")
		if not BitAND($flags, $REC_LLKHF_INJECTED) then
			local $down = ($w_param = $REC_WM_KEYDOWN or $w_param = $REC_WM_SYSKEYDOWN)
			if $vk = $REC_VK_SHIFT or $vk = $REC_VK_LSHIFT or $vk = $REC_VK_RSHIFT then
				if $vk = $REC_VK_LSHIFT then
					$recorder_shift_l = $down
				elseif $vk = $REC_VK_RSHIFT then
					$recorder_shift_r = $down
				else
					$recorder_shift_l = $down
					$recorder_shift_r = $down
				endif
				$recorder_shift = $recorder_shift_l or $recorder_shift_r
			elseif $vk = $REC_VK_CONTROL or $vk = $REC_VK_LCONTROL or $vk = $REC_VK_RCONTROL then
				if $vk = $REC_VK_LCONTROL then
					$recorder_ctrl_l = $down
				elseif $vk = $REC_VK_RCONTROL then
					$recorder_ctrl_r = $down
				else
					$recorder_ctrl_l = $down
					$recorder_ctrl_r = $down
				endif
				$recorder_ctrl = $recorder_ctrl_l or $recorder_ctrl_r
			elseif $vk = $REC_VK_MENU or $vk = $REC_VK_LMENU or $vk = $REC_VK_RMENU then
				if $vk = $REC_VK_LMENU then
					$recorder_alt_l = $down
				elseif $vk = $REC_VK_RMENU then
					$recorder_alt_r = $down
				else
					$recorder_alt_l = $down
					$recorder_alt_r = $down
				endif
				$recorder_alt = $recorder_alt_l or $recorder_alt_r
			elseif $vk = $REC_VK_LWIN or $vk = $REC_VK_RWIN then
				if $vk = $REC_VK_LWIN then
					$recorder_win_l = $down
				else
					$recorder_win_r = $down
				endif
				$recorder_win = $recorder_win_l or $recorder_win_r
			elseif $vk = $REC_VK_CAPITAL and $down then
				$recorder_caps = not $recorder_caps
			elseif TimerDiff($recorder_start) >= $recorder_opt_settle and $vk <> $recorder_toggle_vk then
				if $down then RecorderNoteKey($vk, $scan)
			endif
		endif
	endif
	return _WinAPI_CallNextHookEx($recorder_kb_hook, $code, $w_param, $l_param)
endfunc


; Active keyboard layout of the foreground window, for ToUnicodeEx.
; Hook context: DllCalls only, no disk, GUI or MsgBox.
;
func RecorderKeyboardLayout()
	local $fg = DllCall("user32.dll", "hwnd", "GetForegroundWindow")
	if @error or not IsArray($fg) or not $fg[0] then return 0
	local $tid = DllCall("user32.dll", "dword", "GetWindowThreadProcessId", "hwnd", $fg[0], "ptr", 0)
	if @error or not IsArray($tid) or not $tid[0] then return 0
	local $hkl = DllCall("user32.dll", "handle", "GetKeyboardLayout", "dword", $tid[0])
	if @error or not IsArray($hkl) or not $hkl[0] then return 0
	return $hkl[0]
endfunc



; Printable char for a physical key in the active layout, or "".
; Callers keep their US tables for the "" case (dead keys, non-printables),
; so this never records anything worse than before.
;
func RecorderLayoutChar($vk, $scan)
	local $hkl = RecorderKeyboardLayout()
	if not $hkl then return ""
	local $state = DllStructCreate("byte[256]")
	if $recorder_shift then
		DllStructSetData($state, 1, 0x80, $REC_VK_SHIFT)
		DllStructSetData($state, 1, 0x80, $REC_VK_LSHIFT)
		DllStructSetData($state, 1, 0x80, $REC_VK_RSHIFT)
	endif
	if $recorder_caps then DllStructSetData($state, 1, 1, $REC_VK_CAPITAL)
	local $buff = DllStructCreate("wchar[8]")
	local $ret = DllCall("user32.dll", "int", "ToUnicodeEx", "uint", $vk, "uint", $scan, _
		"ptr", DllStructGetPtr($state), "ptr", DllStructGetPtr($buff), "int", 8, "uint", 0, "handle", $hkl)
	if @error or not IsArray($ret) then return ""
	if $ret[0] = 1 then return DllStructGetData($buff, 1)
	if $ret[0] < 0 then
		; Dead key: flush our own query state with a discarded space.
		DllCall("user32.dll", "int", "ToUnicodeEx", "uint", $REC_VK_SPACE, "uint", $REC_SCAN_SPACE, _
			"ptr", DllStructGetPtr($state), "ptr", DllStructGetPtr($buff), "int", 8, "uint", 0, "handle", $hkl)
	endif
	return ""
endfunc



; True when the foreground window's focused control masks its input.
; Reads $recorder_opt_skip_pw, returns false when skipping is off or
; when focus or style lookup fails, true when the $ES_PASSWORD style
; bit is present. Live check for hook and poller contexts; browser
; password fields need a separate mechanism.
;
func RecorderFocusedIsPassword()
	if $recorder_opt_skip_pw <> $ON then return false
	local $info = _WinAPI_GetGUIThreadInfo(0)
	if @error or not IsArray($info) then return false
	local $focus = $info[2]
	if not $focus then return false
	local $style = _WinAPI_GetWindowLong($focus, $REC_GWL_STYLE)
	if @error then return false
	return BitAND($style, $REC_ES_PASSWORD) <> 0
endfunc


; Classify one physical keydown into a raw event (hook context: keep fast).
;
func RecorderNoteKey($vk, $scan)
	local $in_pw = RecorderFocusedIsPassword()
	if $in_pw <> $recorder_pw_skip then
		$recorder_pw_skip = $in_pw
		$recorder_pw_noted = false
	endif
	if $recorder_pw_skip then
		if not $recorder_pw_noted then
			$recorder_pw_noted = true
			RecorderPush("NOTE", "password entry skipped here")
		endif
		return
	endif
	local $combo = ""
	if $recorder_ctrl then $combo &= "^"
	if $recorder_alt then $combo &= "!"
	if $recorder_win then $combo &= "#"
	local $mod = $combo
	if $recorder_shift then $mod &= "+"
	local $kind = ""
	local $out = ""
	if $vk >= 0x41 and $vk <= 0x5A then
		local $char = Chr($vk)
		if $combo then
			$kind = "K"
			$out = $mod & StringLower($char)
		else
			local $uni_letter = RecorderLayoutChar($vk, $scan)
			if $uni_letter <> "" then
				$kind = "C"
				$out = $uni_letter
			elseif $recorder_caps <> $recorder_shift then
				$kind = "C"
				$out = $char
			else
				$kind = "C"
				$out = StringLower($char)
			endif
		endif
	elseif $vk >= 0x30 and $vk <= 0x39 then
		local $digits = "0123456789"
		local $shifted = ")!@#$%^&*("
		local $idx = $vk - 0x30
		if $combo then
			$kind = "K"
			$out = $mod & StringMid($digits, $idx + 1, 1)
		else
			local $uni_digit = RecorderLayoutChar($vk, $scan)
			if $uni_digit <> "" then
				$kind = "C"
				$out = $uni_digit
			elseif $recorder_shift then
				$kind = "C"
				$out = StringMid($shifted, $idx + 1, 1)
			else
				$kind = "C"
				$out = StringMid($digits, $idx + 1, 1)
			endif
		endif
	elseif $vk >= 0x60 and $vk <= 0x69 then
		if $combo then
			$kind = "K"
			$out = $mod & Chr($vk - 0x30)
		else
			$kind = "C"
			$out = Chr($vk - 0x30)
		endif
	else
		if not $combo then
			local $uni_key = RecorderLayoutChar($vk, $scan)
			if $uni_key <> "" then
				RecorderPush("C", $uni_key)
				return
			endif
		endif
		local $key_plain = RecorderPlainKey($vk)
		if not IsArray($key_plain) then
			RecorderPush("NOTE", "unmapped key VK" & Hex($vk, 2) & " skipped")
			return
		endif
		if $combo then
			$kind = "K"
			if $key_plain[0] = "BS" then
				$out = $mod & "{BS}"
			elseif StringLeft($key_plain[1], 1) = "{" then
				$out = $mod & $key_plain[1]
			else
				$out = $mod & $key_plain[1]
			endif
		elseif $recorder_shift and $key_plain[0] = "BS" then
			$kind = "K"
			$out = "+{BS}"
		elseif $recorder_shift and $key_plain[0] = "K" then
			$kind = "K"
			$out = "+" & $key_plain[1]
		else
			$kind = $key_plain[0]
			$out = $key_plain[1]
		endif
	endif
	RecorderPush($kind, $out)
endfunc


; Map one VK to plain (unmodified) output. Returns [kind, payload] or "".
; US tables are the fallback when layout lookup yields nothing.
;
func RecorderPlainKey($vk)
	local $plain[2] = ["", ""]
	switch $vk
		case $REC_VK_SPACE
			$plain[0] = "C"
			$plain[1] = " "
		case $REC_VK_RETURN
			$plain[0] = "C"
			$plain[1] = @LF
		case $REC_VK_TAB
			$plain[0] = "K"
			$plain[1] = "{TAB}"
		case $REC_VK_ESCAPE
			$plain[0] = "K"
			$plain[1] = "{ESC}"
		case $REC_VK_BACK
			$plain[0] = "BS"
			$plain[1] = ""
		case $REC_VK_OEM_1
			$plain[0] = "C"
			$plain[1] = ($recorder_shift ? ":" : ";")
		case $REC_VK_OEM_PLUS
			$plain[0] = "C"
			$plain[1] = ($recorder_shift ? "+" : "=")
		case $REC_VK_OEM_COMMA
			$plain[0] = "C"
			$plain[1] = ($recorder_shift ? "<" : ",")
		case $REC_VK_OEM_MINUS
			$plain[0] = "C"
			$plain[1] = ($recorder_shift ? "_" : "-")
		case $REC_VK_OEM_PERIOD
			$plain[0] = "C"
			$plain[1] = ($recorder_shift ? ">" : ".")
		case $REC_VK_OEM_2
			$plain[0] = "C"
			$plain[1] = ($recorder_shift ? "?" : "/")
		case $REC_VK_OEM_3
			$plain[0] = "C"
			$plain[1] = ($recorder_shift ? "~" : "`")
		case $REC_VK_OEM_4
			$plain[0] = "C"
			$plain[1] = ($recorder_shift ? "{" : "[")
		case $REC_VK_OEM_5
			$plain[0] = "C"
			$plain[1] = ($recorder_shift ? "|" : "\")
		case $REC_VK_OEM_6
			$plain[0] = "C"
			$plain[1] = ($recorder_shift ? "}" : "]")
		case $REC_VK_OEM_7
			$plain[0] = "C"
			$plain[1] = ($recorder_shift ? '"' : "'")
		case 0x6A
			$plain[0] = "C"
			$plain[1] = "*"
		case 0x6B
			$plain[0] = "C"
			$plain[1] = "+"
		case 0x6D
			$plain[0] = "C"
			$plain[1] = "-"
		case 0x6E
			$plain[0] = "C"
			$plain[1] = "."
		case 0x6F
			$plain[0] = "C"
			$plain[1] = "/"
		case else
			local $token = RecorderTokenForVK($vk)
			if $token then
				$plain[0] = "K"
				$plain[1] = $token
			endif
	endswitch
	if not $plain[0] then return ""
	return $plain
endfunc


; Low-level mouse hook. Passive: logs fast, always passes through.
; NOTE: no debug()/disk/GUI in here - hook context must stay tiny.
;
func RecorderMouseHook($code, $w_param, $l_param)
	if $recorder_m_hook = 0 then return 1
	if $code < 0 then return _WinAPI_CallNextHookEx($recorder_m_hook, $code, $w_param, $l_param)
	if $recorder_active and not $recorder_paused and $recorder_foreign = 0 and not $recorder_overflow then
		local $info = DllStructCreate("long X;long Y;dword mouseData;dword flags;dword time;ptr extra", $l_param)
		local $x = DllStructGetData($info, "X")
		local $y = DllStructGetData($info, "Y")
		$recorder_mouse_x = $x
		$recorder_mouse_y = $y
		if TimerDiff($recorder_start) >= $recorder_opt_settle then
			switch $w_param
				case $REC_M_LDOWN
					RecorderMouseDown($x, $y, "left")
				case $REC_M_LUP
					RecorderMouseUp($x, $y, "left")
				case $REC_M_RDOWN
					RecorderMouseDown($x, $y, "right")
				case $REC_M_RUP
					RecorderMouseUp($x, $y, "right")
				case $REC_M_MDOWN
					RecorderMouseDown($x, $y, "middle")
				case $REC_M_MUP
					RecorderMouseUp($x, $y, "middle")
			case $REC_M_WHEEL
				local $wheel_delta = BitShift(DllStructGetData($info, "mouseData"), 16)
				if $wheel_delta >= 0x8000 then $wheel_delta -= 0x10000
				$recorder_wheel_rem += $wheel_delta
				while Abs($recorder_wheel_rem) >= 120
					if $recorder_wheel_rem > 0 then
						RecorderPush("WHEEL", "up")
						$recorder_wheel_rem -= 120
					else
						RecorderPush("WHEEL", "down")
						$recorder_wheel_rem += 120
					endif
				wend
				case $REC_M_XDOWN, $REC_M_XUP
					if $w_param = $REC_M_XDOWN then RecorderPush("NOTE", "mouse X button (not replayable)")
			endswitch
		endif
	endif
	return _WinAPI_CallNextHookEx($recorder_m_hook, $code, $w_param, $l_param)
endfunc


; Window under a screen point, safe contexts only (poller, stop, script
; build). Never call this from a hook: DllCalls there are unreliable, so
; hooks store bare coords plus the active handle and this resolves the
; window later, within one poll tick. Returns [origin_x, origin_y, class]
; or "" when unknown. $h0 is the active handle stamped at event time: when
; the point now hits another window but $h0 is gone, the click closed its
; window, so absolute fallback wins over a wrong attribution.
;
func RecorderResolveOne($x, $y, $h0, byref $wox, byref $woy, byref $win_class)
	$wox = ""
	$woy = ""
	$win_class = ""
	local $point = DllStructCreate("int X;int Y")
	DllStructSetData($point, "X", $x)
	DllStructSetData($point, "Y", $y)
	local $child = DllCall("user32.dll", "hwnd", "WindowFromPoint", "struct", $point)
	if @error or not IsArray($child) or not $child[0] then return false
	local $root = DllCall("user32.dll", "hwnd", "GetAncestor", "hwnd", $child[0], "uint", $REC_GA_ROOT)
	if @error or not IsArray($root) or not $root[0] then return false
	if $h0 <> "" and Int($root[0]) <> Int($h0) then
		local $alive = DllCall("user32.dll", "bool", "IsWindow", "hwnd", Int($h0))
		if @error or not IsArray($alive) or not $alive[0] then return false
	endif
	local $rect = DllStructCreate("long Left;long Top;long Right;long Bottom")
	local $got = DllCall("user32.dll", "bool", "GetWindowRect", "hwnd", $root[0], "ptr", DllStructGetPtr($rect))
	if @error or not IsArray($got) or not $got[0] then return false
	local $buf = DllStructCreate("wchar[256]")
	local $len = DllCall("user32.dll", "int", "GetClassNameW", "hwnd", $root[0], "ptr", DllStructGetPtr($buf), "int", 256)
	if @error or not IsArray($len) or not $len[0] then return false
	$wox = DllStructGetData($rect, "Left")
	$woy = DllStructGetData($rect, "Top")
	$win_class = StringReplace(StringReplace(DllStructGetData($buf, 1), "|", ""), @TAB, "")
	return true
endfunc


; Resolve pending mouse events to their windows. Walks only events pushed
; since the last pass, rewriting bare positions into window-relative form.
; Anything unresolvable keeps bare coords and builds absolute output.
;
func RecorderResolveWindows()
	if $recorder_opt_coords <> "window" then return
	local $count = $recorder_events[0]
	local $i, $parts
	for $i = $recorder_resolve_from to $count
		$parts = StringSplit($recorder_events[$i], @TAB, $STR_ENTIRESPLIT)
		if not IsArray($parts) or $parts[0] < 3 then continueloop
		switch $parts[2]
			case "CLICK", "DOWN"
				local $pos = StringSplit($parts[3], "|")
				if IsArray($pos) and $pos[0] = 3 then
					local $wox = ""
					local $woy = ""
					local $win_class = ""
					if RecorderResolveOne(Int($pos[1]), Int($pos[2]), $pos[3], $wox, $woy, $win_class) then
						$recorder_events[$i] = $parts[1] & @TAB & $parts[2] & @TAB & $pos[1] & "|" & $pos[2] & "|" & $wox & "|" & $woy & "|" & $win_class & @TAB & $parts[4]
					endif
				endif
			case "DRAG"
				local $from = StringSplit($parts[3], "|")
				if IsArray($from) and $from[0] = 3 then
					local $swox = ""
					local $swoy = ""
					local $sclass = ""
					if RecorderResolveOne(Int($from[1]), Int($from[2]), $from[3], $swox, $swoy, $sclass) then
						$recorder_events[$i] = $parts[1] & @TAB & $parts[2] & @TAB & $from[1] & "|" & $from[2] & "|" & $swox & "|" & $swoy & "|" & $sclass & @TAB & $parts[4]
						$parts = StringSplit($recorder_events[$i], @TAB, $STR_ENTIRESPLIT)
					endif
				endif
				local $to = StringSplit($parts[4], "|")
				if IsArray($to) and $to[0] = 4 then
					local $ewox = ""
					local $ewoy = ""
					local $eclass = ""
					if RecorderResolveOne(Int($to[1]), Int($to[2]), $to[4], $ewox, $ewoy, $eclass) then
						$recorder_events[$i] = $parts[1] & @TAB & $parts[2] & @TAB & $parts[3] & @TAB & $to[1] & "|" & $to[2] & "|" & $to[3] & "|" & $to[4] & "|" & $ewox & "|" & $ewoy & "|" & $eclass
					endif
				endif
		endswitch
	next
	$recorder_resolve_from = $count + 1
endfunc


; Remember a button press for click/hold/drag classification on release.
; Hooks stay dumb: bare coords plus the active handle stamp. Resolution
; happens later in RecorderResolveWindows().
;
func RecorderMouseDown($x, $y, $button)
	$recorder_down_x = $x
	$recorder_down_y = $y
	$recorder_down_t = Int(TimerDiff($recorder_start))
	$recorder_down_button = $button
	$recorder_has_down = true
	$recorder_down_h0 = ""
	if $recorder_opt_coords = "window" then $recorder_down_h0 = "" & $recorder_last_handle
endfunc


; Classify the release: click, hold (Down/Pause/Up) or drag.
;
func RecorderMouseUp($x, $y, $button)
	if not $recorder_has_down or $recorder_down_button <> $button then return
	$recorder_has_down = false
	local $h0 = ""
	if $recorder_opt_coords = "window" then $h0 = "" & $recorder_last_handle
	local $now = Int(TimerDiff($recorder_start))
	local $dist = Abs($x - $recorder_down_x)
	if Abs($y - $recorder_down_y) > $dist then $dist = Abs($y - $recorder_down_y)
	if $dist <= $recorder_opt_jitter then
		if ($now - $recorder_down_t) <= $recorder_opt_click_ms then
			RecorderPush("CLICK", RecorderStampPos($x, $y, $h0), $button)
		else
			RecorderPush("DOWN", RecorderStampPos($recorder_down_x, $recorder_down_y, $recorder_down_h0), $button)
			RecorderPush("UP", RecorderStampPos($x, $y, $h0), $button)
		endif
	elseif $dist >= $recorder_opt_drag then
		RecorderPush("DRAG", RecorderStampPos($recorder_down_x, $recorder_down_y, $recorder_down_h0), RecorderStampEnd($x, $y, $button, $h0))
	else
		RecorderPush("CLICK", RecorderStampPos($x, $y, $h0), $button)
	endif
endfunc


; Stamp a screen point with the active handle for later window resolution.
; Bare "x|y" in absolute mode, "x|y|h0" in window mode.
;
func RecorderStampPos($x, $y, $h0)
	if $recorder_opt_coords <> "window" or $h0 = "" then return $x & "|" & $y
	return $x & "|" & $y & "|" & $h0
endfunc


; Stamp a drag end point: "x|y|button" or "x|y|button|h0" in window mode.
;
func RecorderStampEnd($x, $y, $button, $h0)
	if $recorder_opt_coords <> "window" or $h0 = "" then return $x & "|" & $y & "|" & $button
	return $x & "|" & $y & "|" & $button & "|" & $h0
endfunc


; 250ms poller: foreground-window switches, clipboard changes, tip updates.
; NOTE: no MsgBox/GUI here - Adlib context. TraySetToolTip is safe.
;
func RecorderPoll()
	if not $recorder_active or $recorder_paused or $recorder_foreign > 0 or $recorder_overflow then return
	local $handle = WinGetHandle("[ACTIVE]")
	if $handle <> $recorder_last_handle then
		$recorder_last_handle = $handle
		local $title = StringReplace(WinGetTitle($handle), "|", " ")
		local $classes = StringReplace(WinGetClassList($handle), @CRLF, @LF)
		local $split = StringSplit($classes, @LF, $STR_ENTIRESPLIT)
		local $old_class = ""
		if IsArray($split) and $split[0] then $old_class = $split[1]
		local $class = _WinAPI_GetClassName($handle)
		if @error then $class = ""
		local $pos = WinGetPos($handle)
		local $pos_x = 0
		local $pos_y = 0
		local $pos_w = 0
		local $pos_h = 0
		if IsArray($pos) then
			$pos_x = $pos[0]
			$pos_y = $pos[1]
			$pos_w = $pos[2]
			$pos_h = $pos[3]
		endif
		local $inst = 0
		if $class <> "" then
			local $list = WinList("[CLASS:" & $class & "]")
			if IsArray($list) and $list[0][0] > 1 then
				for $w = 1 to $list[0][0]
					if $list[$w][1] = $handle then
						$inst = $w
						exitloop
					endif
				next
			endif
		endif
		local $exe = "-"
		local $pid = WinGetProcess($handle)
		if $pid > 0 then
			local $exe_name = _ProcessGetName($pid)
			if not @error and $exe_name <> "" then $exe = StringReplace($exe_name, "|", " ")
		endif
		RecorderPush("WIN", $class, $pos_x & "|" & $pos_y & "|" & $pos_w & "|" & $pos_h & "|" & $inst & "|" & $exe & "|" & $old_class & "|" & $title)
	endif
	; Password check runs every poll so tabbing into a hidden box in the same window counts at once. Clipboard tracks the latest content but only emits outside hidden boxes.
	local $was_skip = $recorder_pw_skip
	$recorder_pw_skip = RecorderFocusedIsPassword()
	if $recorder_pw_skip <> $was_skip then $recorder_pw_noted = false
	local $clip = ClipGet()
	if not @Error and $clip <> $recorder_last_clip then
		$recorder_last_clip = $clip
		if not $recorder_pw_skip then RecorderPush("CLIP", "")
	endif
	RecorderResolveWindows()
	if $recorder_events[0] <> $recorder_tip_count then
		$recorder_tip_count = $recorder_events[0]
		RecorderTip("REC " & $recorder_events[0] & " events..")
	endif
endfunc


; Release both hooks (safe to call when not installed).
;
func RecorderReleaseHooks()
	if $recorder_kb_hook then
		_WinAPI_UnhookWindowsHookEx($recorder_kb_hook)
		$recorder_kb_hook = 0
	endif
	if $recorder_kb_proc then
		DllCallbackFree($recorder_kb_proc)
		$recorder_kb_proc = 0
	endif
	if $recorder_m_hook then
		_WinAPI_UnhookWindowsHookEx($recorder_m_hook)
		$recorder_m_hook = 0
	endif
	if $recorder_m_proc then
		DllCallbackFree($recorder_m_proc)
		$recorder_m_proc = 0
	endif
endfunc


; Tray tip helper (blank restores nothing - caller owns restore policy).
;
func RecorderTip($text)
	if $text then
		TraySetToolTip("KeyBind " & $text)
	else
		TraySetToolTip($my_name & @LF & "Left-click to suspend/resume KeyBind's operation" & @LF & "Right-click to bring up the tray menu.")
	endif
endfunc


; Sync the tray menu label with recording state, keeping the HotKey suffix.
;
func RecorderSyncTrayText()
	if not $tray_record_toggle then return
	local $hotkey_string = HotKeyToTrayString($record_hotkey)
	if $recorder_active then
		TrayItemSetText($tray_record_toggle, "Stop Recording" & $hotkey_string)
	else
		TrayItemSetText($tray_record_toggle, "Record .kc Script" & $hotkey_string)
	endif
endfunc


; Escape typed text for a Text() line. ** must die (file lines join on it).
;
func RecorderEscapeText($text)
	$text = StringReplace($text, @CR, "")
	$text = StringReplace($text, "**", "{*}{*}")
	$text = StringReplace($text, @LF, "\n")
	return $text
endfunc


; Make any single-line payload file-safe (lines join on ** when read back).
;
func RecorderSafeLine($text)
	$text = StringReplace($text, @CR, " ")
	$text = StringReplace($text, @LF, " ")
	$text = StringReplace($text, "**", "* *")
	return StringStripWS($text, $STR_STRIP_ENDS)
endfunc


; True when a class name is safe inside a [CLASS:] catcher. Titles are
; never used for identity, so a bad class means absolute fallback, never
; a guess.
;
func RecorderUsableClass($class)
	if $class = "" then return false
	if StringInStr($class, "]") or StringInStr($class, ";") or StringInStr($class, "|") then return false
	return true
endfunc


; One Activate() line for a window class, with INSTANCE when several live
; windows shared the class at record time. Title-free by design.
;
func RecorderWinLine($class, $inst)
	if Int($inst) > 0 then return "Activate([CLASS:" & $class & "; INSTANCE:" & Int($inst) & "])"
	return "Activate([CLASS:" & $class & "])"
endfunc


; Split a packed mouse position into window-relative coords plus its class.
; Returns true when window replay is possible, else the caller emits the
; absolute form. Screen-only events ("x|y") always return false.
;
func RecorderRelPos($packed, byref $rel_x, byref $rel_y, byref $evt_class)
	$rel_x = ""
	$rel_y = ""
	$evt_class = ""
	local $fields = StringSplit($packed, "|")
	if not IsArray($fields) or $fields[0] < 5 then return false
	if not RecorderUsableClass($fields[5]) then return false
	$rel_x = Int($fields[1]) - Int($fields[3])
	$rel_y = Int($fields[2]) - Int($fields[4])
	$evt_class = $fields[5]
	return true
endfunc


; Emit Activate([CLASS:...]) when the event class differs from the last
; activated one. Catches window switches the 250ms poller never saw.
;
func RecorderActivateFor(byref $body, $evt_class, byref $last_win_class)
	if $evt_class = $last_win_class then return
	RecorderAddLine($body, RecorderWinLine($evt_class, 0))
	$last_win_class = $evt_class
endfunc


; Click/drag line builder. Absolute coords, explicit scheme when the master
; pref is relative (relative replay of absolute captures would be garbage).
; In window mode $x/$y are already window-relative and the line carries
; the window scheme, replayed against the activated window's origin.
;
func RecorderClickLine($x, $y, $button, $clicks, $win_mode = false)
	debug("RecorderClickLine() ------------------------------------------>", @ScriptLineNumber, 3)
	if $win_mode then
		local $win_line = "MouseClick(" & $x & "|" & $y & "|window"
		if $clicks > 1 or $button <> "left" then
			if $button = "left" then
				$win_line &= "|||" & $clicks
			else
				$win_line &= "||" & $button
				if $clicks > 1 then $win_line &= "|" & $clicks
			endif
		endif
		return $win_line & ")"
	endif
	local $scheme = ""
	if StringLower($mouse_pos_scheme) = "relative" or $mouse_pos_scheme = "r" then $scheme = "absolute"
	local $line = "MouseClick(" & $x & "|" & $y
	if $clicks > 1 or $button <> "left" or $scheme then
		if $button = "left" then
			$line &= "|" & $scheme & "|||" & $clicks
		else
			$line &= "|" & $scheme & "||" & $button
			if $clicks > 1 then $line &= "|" & $clicks
		endif
	endif
	return $line & ")"
endfunc


; Coalesce the raw event log into a playable .kc script.
;
func RecorderBuildScript()
	debug("RecorderBuildScript() ---------------------------------------->", @ScriptLineNumber, 3)
	local $body[257] = [0]
	local $pending_text = ""
	local $pending_send = ""
	local $last_ms = 0
	$recorder_emit_send_idx = 0
	$recorder_emit_send_text = ""
	$recorder_emit_send_ms = 0
	local $last_click_ms = 0
	local $last_click_x = -100000
	local $last_click_y = -100000
	local $last_click_button = ""
	local $last_click_n = 0
	local $last_click_idx = 0
	local $last_click_class = ""
	local $last_win_class = ""
	local $win_mode = ($recorder_opt_coords = "window")
	local $last_wheel_dir = ""
	local $last_wheel_n = 0
	local $last_wheel_ms = 0
	local $last_wheel_idx = 0
	local $i, $parts, $ms, $gap
	for $i = 1 to $recorder_events[0]
		$parts = StringSplit($recorder_events[$i], @TAB, $STR_ENTIRESPLIT)
		if not IsArray($parts) or $parts[0] < 3 then continueloop
		$ms = Int($parts[1])
		$gap = $ms - $last_ms
		$last_ms = $ms
		if $gap >= $recorder_opt_min_pause then
			RecorderFlushRuns($body, $pending_text, $pending_send, $ms)
			RecorderAddLine($body, "Pause(" & Int($gap / 100) * 100 & ")")
			$last_click_button = ""
			$last_wheel_dir = ""
		endif
		if $parts[2] <> "CLICK" then $last_click_button = ""
		if $parts[2] <> "WHEEL" then $last_wheel_dir = ""
		switch $parts[2]
			case "C"
				if $pending_send then
					RecorderAddLine($body, $pending_send)
					$pending_send = ""
				endif
				$pending_text &= $parts[3]
			case "K"
				if $pending_text then
					RecorderAddLine($body, "Text(" & RecorderEscapeText($pending_text) & ")")
					$pending_text = ""
				endif
				$pending_send &= $parts[3]
			case "BS"
				if $pending_text then
					$pending_text = StringMid($pending_text, 1, StringLen($pending_text) - 1)
				elseif $pending_send = "{BS}" then
					$pending_send &= "{BS}"
				else
					RecorderFlushRuns($body, $pending_text, $pending_send, $ms)
					$pending_send = "{BS}"
				endif
			case "CLICK"
				RecorderFlushRuns($body, $pending_text, $pending_send, $ms)
				local $xy = StringSplit($parts[3], "|")
				if IsArray($xy) and $xy[0] > 1 then
					local $rel_x = ""
					local $rel_y = ""
					local $evt_class = ""
					local $evt_win = false
					if $win_mode then $evt_win = RecorderRelPos($parts[3], $rel_x, $rel_y, $evt_class)
					if $evt_win then RecorderActivateFor($body, $evt_class, $last_win_class)
					if $evt_win and $parts[4] = $last_click_button and $evt_class = $last_click_class and ($ms - $last_click_ms) < 600 and _
							Abs($rel_x - $last_click_x) <= $recorder_opt_jitter and Abs($rel_y - $last_click_y) <= $recorder_opt_jitter then
						$last_click_n += 1
						$body[$last_click_idx] = RecorderClickLine($last_click_x, $last_click_y, $last_click_button, $last_click_n, true)
					elseif not $evt_win and not $win_mode and $parts[4] = $last_click_button and ($ms - $last_click_ms) < 600 and _
							Abs(Int($xy[1]) - $last_click_x) <= $recorder_opt_jitter and Abs(Int($xy[2]) - $last_click_y) <= $recorder_opt_jitter then
						$last_click_n += 1
						$body[$last_click_idx] = RecorderClickLine($last_click_x, $last_click_y, $last_click_button, $last_click_n)
					else
						$last_click_ms = $ms
						$last_click_button = $parts[4]
						$last_click_n = 1
						$last_click_class = $evt_class
						if $evt_win then
							$last_click_x = $rel_x
							$last_click_y = $rel_y
							RecorderAddLine($body, RecorderClickLine($rel_x, $rel_y, $parts[4], 1, true))
						else
							$last_click_x = Int($xy[1])
							$last_click_y = Int($xy[2])
							RecorderAddLine($body, RecorderClickLine($last_click_x, $last_click_y, $parts[4], 1))
						endif
						$last_click_idx = $body[0]
					endif
				endif
			case "DOWN"
				RecorderFlushRuns($body, $pending_text, $pending_send, $ms)
				local $down_rel_x = ""
				local $down_rel_y = ""
				local $down_class = ""
				if $win_mode and RecorderRelPos($parts[3], $down_rel_x, $down_rel_y, $down_class) then
					RecorderActivateFor($body, $down_class, $last_win_class)
					RecorderAddLine($body, "MouseMove(" & $down_rel_x & "|" & $down_rel_y & "|window)")
				endif
				RecorderAddLine($body, "MouseDown(" & $parts[4] & ")")
			case "UP"
				RecorderFlushRuns($body, $pending_text, $pending_send, $ms)
				RecorderAddLine($body, "MouseUp(" & $parts[4] & ")")
		case "DRAG"
			RecorderFlushRuns($body, $pending_text, $pending_send, $ms)
			local $from = StringSplit($parts[3], "|")
			local $to = StringSplit($parts[4], "|")
			if IsArray($from) and $from[0] > 1 and IsArray($to) and $to[0] > 2 then
				local $drag_rel_x1 = ""
				local $drag_rel_y1 = ""
				local $drag_class = ""
				local $drag_rel_x2 = ""
				local $drag_rel_y2 = ""
				local $drag_end_class = ""
				local $drag_win = false
				local $drag_start_ok = false
				if $win_mode then $drag_start_ok = RecorderRelPos($parts[3], $drag_rel_x1, $drag_rel_y1, $drag_class)
				if $win_mode and $drag_start_ok and $to[0] >= 7 then
					local $drag_end_packed = $to[1] & "|" & $to[2] & "|" & $to[5] & "|" & $to[6] & "|" & $to[7]
					if RecorderRelPos($drag_end_packed, $drag_rel_x2, $drag_rel_y2, $drag_end_class) and $drag_class = $drag_end_class then
						$drag_win = true
					endif
				endif
				if $drag_win then
					RecorderActivateFor($body, $drag_class, $last_win_class)
					local $drag_line = "ClickDrag(" & $drag_rel_x1 & "|" & $drag_rel_y1 & "|" & $drag_rel_x2 & "|" & $drag_rel_y2
					if $to[3] <> "left" then
						$drag_line &= "|" & $to[3] & "||window"
					else
						$drag_line &= "|||window"
					endif
					RecorderAddLine($body, $drag_line & ")")
				else
					if $drag_start_ok then RecorderActivateFor($body, $drag_class, $last_win_class)
					if $win_mode then RecorderAddLine($body, "; drag kept absolute (window unknown or spans windows)")
					local $line = "ClickDrag(" & $from[1] & "|" & $from[2] & "|" & $to[1] & "|" & $to[2]
					if $to[0] > 2 and $to[3] <> "left" then $line &= "|" & $to[3]
					RecorderAddLine($body, $line & ")")
				endif
			endif
		case "WHEEL"
			RecorderFlushRuns($body, $pending_text, $pending_send, $ms)
			if $parts[3] = $last_wheel_dir and ($ms - $last_wheel_ms) < 1000 then
				$last_wheel_n += 1
				$body[$last_wheel_idx] = "MouseWheel(" & $last_wheel_dir & "|" & $last_wheel_n & ")"
			else
				$last_wheel_dir = $parts[3]
				$last_wheel_n = 1
				$last_wheel_ms = $ms
				RecorderAddLine($body, "MouseWheel(" & $last_wheel_dir & "|1)")
				$last_wheel_idx = $body[0]
			endif
			case "WIN"
				RecorderFlushRuns($body, $pending_text, $pending_send, $ms)
				local $win_fields = StringSplit($parts[4], "|")
				local $win_inst = 0
				local $win_exe = "-"
				local $win_old_class = ""
				local $win_old_title = ""
				if IsArray($win_fields) and $win_fields[0] >= 7 then
					$win_inst = Int($win_fields[5])
					$win_exe = $win_fields[6]
					$win_old_class = $win_fields[7]
					for $w = 8 to $win_fields[0]
						if $w > 8 then $win_old_title &= "|"
						$win_old_title &= $win_fields[$w]
					next
				endif
				if $win_mode then
					if RecorderUsableClass($parts[3]) then
						local $win_note = "; window: " & RecorderSafeLine($win_old_title)
						if $win_note = "; window: " then $win_note = "; window"
						RecorderAddLine($body, $win_note & " (" & RecorderSafeLine($win_exe) & ")")
						RecorderAddLine($body, RecorderWinLine($parts[3], $win_inst))
						$last_win_class = $parts[3]
					else
						RecorderAddLine($body, "; window switch skipped (no usable class)")
					endif
				else
					local $title = RecorderSafeLine($win_old_title)
					if $title then
						if $win_old_class then RecorderAddLine($body, "; CLASS: " & RecorderSafeLine($win_old_class))
						RecorderAddLine($body, "Activate(" & $title & ")")
					endif
				endif
			case "CLIP"
				local $suffix = ""
				if StringRight($pending_send, 2) = "^c" or StringRight($pending_send, 2) = "^x" then
					$suffix = StringRight($pending_send, 2)
					$pending_send = StringTrimRight($pending_send, 2)
				endif
				RecorderFlushRuns($body, $pending_text, $pending_send, $ms)
				if $suffix then
					if $suffix = "^c" then
						RecorderAddLine($body, "Copy()")
					else
						RecorderAddLine($body, "Cut()")
					endif
					$recorder_emit_send_idx = 0
					$recorder_emit_send_text = ""
				elseif ($recorder_emit_send_text = "^c" or $recorder_emit_send_text = "^x") and ($ms - $recorder_emit_send_ms) < 1200 and $recorder_emit_send_idx then
					if $recorder_emit_send_text = "^c" then
						$body[$recorder_emit_send_idx] = "Copy()"
					else
						$body[$recorder_emit_send_idx] = "Cut()"
					endif
					$recorder_emit_send_idx = 0
				else
					RecorderAddLine($body, "; clipboard changed (menu or app - no command for this)")
				endif
			case "HOT"
				RecorderFlushRuns($body, $pending_text, $pending_send, $ms)
				if $recorder_opt_hotkeys = "raw" then
					RecorderAddLine($body, RecorderSafeLine($parts[3]))
				else
					RecorderAddLine($body, "; >>> HOTKEY " & RecorderSafeLine($parts[3]) & " fired during recording >>>")
					RecorderAddTaskLines($body, $parts[4])
					RecorderAddLine($body, "; <<< end HOTKEY " & RecorderSafeLine($parts[3]))
				endif
			case "EXT"
				RecorderFlushRuns($body, $pending_text, $pending_send, $ms)
				RecorderAddLine($body, "; >>> EXTERNAL TASK [" & RecorderSafeLine($parts[3]) & "] fired during recording >>>")
				RecorderAddTaskLines($body, $parts[4])
				RecorderAddLine($body, "; <<< end EXTERNAL TASK [" & RecorderSafeLine($parts[3]) & "]")
			case "NOTE"
				RecorderAddLine($body, "; " & RecorderSafeLine($parts[3]))
		endswitch
	next
	RecorderFlushRuns($body, $pending_text, $pending_send, $last_ms)
	local $script = "; Recorded by KeyBind " & $VERSION & @LF & "; " & _NowCalcDate() & " " & _NowTime & @LF
	for $i = 1 to $body[0]
		$script &= @LF & $body[$i]
	next
	return $script
endfunc


; Append one body line, growing the array as needed.
;
func RecorderAddLine(byref $body, $line)
	$body[0] += 1
	if $body[0] >= UBound($body) then redim $body[UBound($body) + 256]
	$body[$body[0]] = $line
endfunc


; Flush pending runs. Text() first (typed earlier), then the send chunk.
; Remembers the flushed send line for Copy()/Cut() synthesis.
;
func RecorderFlushRuns(byref $body, byref $pending_text, byref $pending_send, $ms)
	if $pending_text then RecorderAddLine($body, "Text(" & RecorderEscapeText($pending_text) & ")")
	if $pending_send then
		RecorderAddLine($body, $pending_send)
		$recorder_emit_send_idx = $body[0]
		$recorder_emit_send_text = $pending_send
		$recorder_emit_send_ms = $ms
	endif
	$pending_text = ""
	$pending_send = ""
endfunc


; Embed a foreign task's commands as replayable lines. Recorder option tweaks
; apply live and are never replayed, so they land as marker comments.
;
func RecorderAddTaskLines(byref $body, $task)
	debug("RecorderAddTaskLines() --------------------------------------->", @ScriptLineNumber, 3)
	if not $task then
		RecorderAddLine($body, "; (empty task)")
		return
	endif
	if StringInStr($task, "**") then
		local $split = StringSplit($task, "**", $STR_ENTIRESPLIT)
		if IsArray($split) then
			for $i = 1 to $split[0]
				if IsRecorderOptionLine($split[$i]) then
					RecorderAddLine($body, "; (recorder option change applied live - not replayed)")
				elseif StringStripWS($split[$i], $STR_STRIP_ENDS) then
					RecorderAddLine($body, RecorderSafeLine($split[$i]))
				endif
			next
			return
		endif
	endif
	if IsRecorderOptionLine($task) then
		RecorderAddLine($body, "; (recorder option change applied live - not replayed)")
		return
	endif
	RecorderAddLine($body, RecorderSafeLine($task))
endfunc


; Keeps live RecorderControl changes out of recorded task playback. Takes one
; task line, reads no globals and returns true when its trimmed prefix is
; RecorderControl(, otherwise false. RecorderAddTaskLines() uses this for
; standalone commands and split command chains.
func IsRecorderOptionLine($line)
	local const $PREFIX = "RecorderControl("
	$line = StringStripWS($line, $STR_STRIP_ENDS)
	return StringLeft($line, StringLen($PREFIX)) = $PREFIX
endfunc


; Saves one recording to a .kc file, asking for a filename when none
; is set. Reads $scripts_dir for the dialog's default folder and
; $my_name for write errors. Takes the script, an optional path, a
; save-dialog flag forcing a dialog even with a destination, and an
; append flag; appends .kc when absent. New files are UTF-8 without
; a BOM; appending follows the existing file encoding (UTF-16 stays
; UTF-16) and only adds the separator plus script. The dialog prompts before overwriting
; unless appending; appending to a nonempty file starts after a
; blank separator line (tail bytes are sought with BOM-aware binary
; reads, the file is never fully read) and a missing file is
; created. Returns true after writing and closing; false on
; cancellation or with @error 1 when the file cannot be written.
; On success, records the saved path. Called at stop with editing
; disabled and by the Recording Editor Save button.
func RecorderSaveScript($script, $path = "", $choose_path = false, $append = false)
	if $choose_path or not $path then
		local $start_dir = $scripts_dir
		local $start_name = "recording.kc"
		if $path then
			local $parent = GetParent($path)
			if $parent then $start_dir = $parent
			$start_name = BaseName($path)
		endif
		local $dialog_flags = $FD_PATHMUSTEXIST+$FD_PROMPTOVERWRITE
		if $append then $dialog_flags = $FD_PATHMUSTEXIST
		$path = FileSaveDialog("Save recording as .kc", $start_dir, "KeyBind scripts (*.kc)", $dialog_flags, $start_name)
		if @Error or not $path then return false
	endif
	if StringLower(StringRight($path, 3)) <> ".kc" then $path &= ".kc"
	local $mode = $FO_OVERWRITE + $FO_UTF8_NOBOM
	if $append then $mode = $FO_APPEND + $FO_UTF8_NOBOM
	local $prefix = ""
	if $append then
		local $size = FileGetSize($path)
		if $size > 0 then
			$prefix = @LF & @LF
			local $tail = FileOpen($path, $FO_BINARY)
			if $tail <> -1 then
				local $utf16 = FileRead($tail, 2) = Binary("0xFFFE")
				local $take = 2
				if $size = 1 then $take = 1
				FileSetPos($tail, $size-$take, $FILE_BEGIN)
				local $ends = FileRead($tail, $take)
				FileClose($tail)
				local $terminated = BinaryMid($ends, BinaryLen($ends), 1) = Binary("0x0A")
				if $utf16 then $terminated = $ends = Binary("0x0A00")
				if $terminated then $prefix = @LF
			endif
		endif
	endif
	local $handle = FileOpen($path, $mode)
	local $written = false
	local $closed = false
	if $handle <> -1 then
		$written = FileWrite($handle, $prefix & $script)
		$closed = FileClose($handle)
	endif
	if not $written or not $closed then
		UserDialog($my_name, "Could not write:" & @LF & $path, $USER_DIALOG_OK)
		return SetError(1, 0, false)
	endif
	$recorder_saved_path = $path
	return true
endfunc


; Edit dialog. Returns the (possibly edited) script.
; @extended: 1 = saved to file, 2 = copied to clipboard (then closed
; without saving), 0 = closed without saving or copying.
;
func RecordingEditor($script, $suggest_path = "", $append = false)
	debug("RecordingEditor() --------------------------------------------->", @ScriptLineNumber, 3)
	$recording_editor_open = true
	if $tray_record_toggle then TrayItemSetState($tray_record_toggle, $GUI_DISABLE)
	if $record_hotkey then HotKeySet($record_hotkey)
	local $split = StringSplit($script, @LF, $STR_ENTIRESPLIT)
	local $lines[257] = [0]
	if IsArray($split) then
		for $i = 1 to $split[0]
			$lines[0] += 1
			if $lines[0] >= UBound($lines) then redim $lines[UBound($lines) + 256]
			$lines[$lines[0]] = $split[$i]
		next
	endif
	local $old_gui_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $old_coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $old_event_mode = AutoItSetOption("GUIEventOptions", 0)
	; Stored geometry, like other dialogs. Zero size = never stored, auto-fit.
	local $recorder_x = Int(WindowPositionCoord(KeyBindIniRead($ini_path, $my_name, "recorder_x", -1), "x"))
	local $recorder_y = Int(WindowPositionCoord(KeyBindIniRead($ini_path, $my_name, "recorder_y", -1), "y"))
	local $recorder_width = Int(KeyBindIniRead($ini_path, $my_name, "recorder_width", 0))
	local $recorder_height = Int(KeyBindIniRead($ini_path, $my_name, "recorder_height", 0))
	if $recorder_width < 700 then $recorder_width = 700
	local $recorder_list_w = $recorder_width - 20
	local $gui = GUICreate("KeyBind Recording Editor", $recorder_width, 336, $recorder_x, $recorder_y, _
							BitOR($WS_CAPTION, $WS_SYSMENU, $WS_MINIMIZEBOX, $WS_MAXIMIZEBOX, $WS_SIZEBOX), $WS_EX_DLGMODALFRAME)
	local $list = GUICtrlCreateList("", 10, 10, $recorder_list_w, 190, BitOR($LBS_NOTIFY, $WS_BORDER, $WS_VSCROLL, $WS_TABSTOP))
	GUICtrlSetResizing(-1, BitOR($GUI_DOCKLEFT, $GUI_DOCKTOP, $GUI_DOCKRIGHT, $GUI_DOCKBOTTOM))
	GUICtrlSetTip(-1, "Recorded steps, one per line. Click a line to load it into the field below.")
	local $input = GUICtrlCreateInput("", 10, 208, $recorder_list_w, 22)
	GUICtrlSetResizing(-1, BitOR($GUI_DOCKLEFT, $GUI_DOCKRIGHT, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
	GUICtrlSetTip(-1, "Edit the selected line here, then press Update.")
	local $butt_update = GUICtrlCreateButton("Update", 10, 236, 90, 26)
	GUICtrlSetResizing(-1, BitOR($GUI_DOCKLEFT, $GUI_DOCKWIDTH, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
	GUICtrlSetTip(-1, "Write the field above back into the selected line.")
	local $butt_delete = GUICtrlCreateButton("Delete", 104, 236, 90, 26)
	GUICtrlSetResizing(-1, BitOR($GUI_DOCKLEFT, $GUI_DOCKWIDTH, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
	GUICtrlSetTip(-1, "Delete the selected line.")
	local $butt_up = GUICtrlCreateButton("Up", 198, 236, 80, 26)
	GUICtrlSetResizing(-1, BitOR($GUI_DOCKLEFT, $GUI_DOCKWIDTH, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
	GUICtrlSetTip(-1, "Move the selected line up.")
	local $butt_down = GUICtrlCreateButton("Down", 282, 236, 80, 26)
	GUICtrlSetResizing(-1, BitOR($GUI_DOCKLEFT, $GUI_DOCKWIDTH, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
	GUICtrlSetTip(-1, "Move the selected line down.")
	local $butt_pause = GUICtrlCreateButton("Add Pause", 366, 236, 90, 26)
	GUICtrlSetResizing(-1, BitOR($GUI_DOCKLEFT, $GUI_DOCKWIDTH, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
	GUICtrlSetTip(-1, "Insert a Pause() line after the selected line.")
	local $butt_text = GUICtrlCreateButton("Add Text", 460, 236, 90, 26)
	GUICtrlSetResizing(-1, BitOR($GUI_DOCKLEFT, $GUI_DOCKWIDTH, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
	GUICtrlSetTip(-1, "Insert a Text() line after the selected line.")
	local $butt_test = GUICtrlCreateButton("Test Line", 10, 268, 110, 26)
	GUICtrlSetResizing(-1, BitOR($GUI_DOCKLEFT, $GUI_DOCKWIDTH, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
	GUICtrlSetTip(-1, "Run just the selected line right now (asks first).")
	local $butt_save = GUICtrlCreateButton("Save .kc", 124, 268, 110, 26)
	GUICtrlSetResizing(-1, BitOR($GUI_DOCKLEFT, $GUI_DOCKWIDTH, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
	GUICtrlSetTip(-1, "Save these lines as a .kc script file and close.")
	local $butt_clip = GUICtrlCreateButton("Clipboard", 238, 268, 110, 26)
	GUICtrlSetResizing(-1, BitOR($GUI_DOCKLEFT, $GUI_DOCKWIDTH, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
	GUICtrlSetTip(-1, "Copy these lines to the clipboard and keep editing.")
	local $butt_close = GUICtrlCreateButton("Close", 352, 268, 110, 26)
	GUICtrlSetResizing(-1, BitOR($GUI_DOCKLEFT, $GUI_DOCKWIDTH, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
	GUICtrlSetTip(-1, "Close without saving.")
	local $status = GUICtrlCreateButton("Select a line, edit it, Update.", 10, 302, $recorder_list_w, 24)
	GUICtrlSetState(-1, $GUI_DISABLE)
	GUICtrlSetResizing(-1, BitOR($GUI_DOCKLEFT, $GUI_DOCKRIGHT, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
	RecorderEditRefresh($list, $lines)
	local $item_h = _GUICtrlListBox_GetItemHeight($list)
	if $item_h < 8 then $item_h = 16
	$recording_editor_geom[0] = 700
	$recording_editor_geom[1] = 10 + 4 * $item_h + 8 + 22 + 6 + 26 + 6 + 26 + 8 + 24 + 10
	local $outer = WinGetPos($gui)
	local $client = WinGetClientSize($gui)
	$recording_editor_geom[2] = 0
	$recording_editor_geom[3] = 0
	if IsArray($outer) and IsArray($client) then
		$recording_editor_geom[2] = $outer[2] - $client[0]
		$recording_editor_geom[3] = $outer[3] - $client[1]
	endif
	; Stored height wins (min-clamped); otherwise grow once, pre-show, to
	; fit every line plus three blank, capped at 720px on launch.
	if IsArray($outer) then
		local $min_outer_h = $recording_editor_geom[1] + $recording_editor_geom[3]
		if $recorder_height > 0 then
			local $open_h = $recorder_height
			if $open_h < $min_outer_h then $open_h = $min_outer_h
			if $open_h <> $outer[3] then WinMove($gui, "", default, default, $recorder_width, $open_h)
		else
			local $grow = ($lines[0] + 3) * $item_h + 6 - 190
			if $grow > 0 then
				if $outer[3] + $grow > 720 then $grow = 720 - $outer[3]
				if $grow > 0 then WinMove($gui, "", default, default, $recorder_width, $outer[3] + $grow)
			endif
		endif
	endif
	; Hidden dialogs do not apply docked-control resizing after WinMove().
	; Lay out once from the actual opening client size before showing it.
	local $open_client = WinGetClientSize($gui)
	if IsArray($open_client) then
		local $open_list_w = $open_client[0] - 20
		local $open_grow = $open_client[1] - 336
		GUICtrlSetPos($list, 10, 10, $open_list_w, 190 + $open_grow)
		GUICtrlSetPos($input, 10, 208 + $open_grow, $open_list_w, 22)
		GUICtrlSetPos($butt_update, 10, 236 + $open_grow, 90, 26)
		GUICtrlSetPos($butt_delete, 104, 236 + $open_grow, 90, 26)
		GUICtrlSetPos($butt_up, 198, 236 + $open_grow, 80, 26)
		GUICtrlSetPos($butt_down, 282, 236 + $open_grow, 80, 26)
		GUICtrlSetPos($butt_pause, 366, 236 + $open_grow, 90, 26)
		GUICtrlSetPos($butt_text, 460, 236 + $open_grow, 90, 26)
		GUICtrlSetPos($butt_test, 10, 268 + $open_grow, 110, 26)
		GUICtrlSetPos($butt_save, 124, 268 + $open_grow, 110, 26)
		GUICtrlSetPos($butt_clip, 238, 268 + $open_grow, 110, 26)
		GUICtrlSetPos($butt_close, 352, 268 + $open_grow, 110, 26)
		GUICtrlSetPos($status, 10, 302 + $open_grow, $open_list_w, 24)
	endif
	GUISetState(@SW_SHOW, $gui)
	PadDialogInputs($gui)
	local $result = ""
	local $code = 0
	while 1
		local $msg = GUIGetMsg()
		if $msg = $GUI_EVENT_CLOSE or $msg = $butt_close then exitloop
		if $msg = $GUI_EVENT_RESIZED or $msg = $GUI_EVENT_MAXIMIZE or $msg = $GUI_EVENT_RESTORE then
			SnapRecorderEditGUI($gui)
		elseif $msg = $list then
			local $sel = _GUICtrlListBox_GetCurSel($list)
			if $sel >= 0 then GUICtrlSetData($input, _GUICtrlListBox_GetText($list, $sel))
		elseif $msg = $butt_update then
			local $idx = _GUICtrlListBox_GetCurSel($list)
			if $idx >= 0 then
				$lines[$idx + 1] = GUICtrlRead($input)
				_GUICtrlListBox_ReplaceString($list, $idx, GUICtrlRead($input))
				GUICtrlSetData($status, "Updated line " & ($idx + 1) & ".")
			else
				GUICtrlSetData($status, "Select a line first.")
			endif
		elseif $msg = $butt_delete then
			local $del = _GUICtrlListBox_GetCurSel($list)
			if $del >= 0 then
				for $i = $del + 1 to $lines[0] - 1
					$lines[$i] = $lines[$i + 1]
				next
				$lines[0] -= 1
				RecorderEditRefresh($list, $lines)
				GUICtrlSetData($status, "Deleted.")
			else
				GUICtrlSetData($status, "Select a line first.")
			endif
		elseif $msg = $butt_up or $msg = $butt_down then
			local $mv = _GUICtrlListBox_GetCurSel($list)
			local $to = $mv + 1
			if $msg = $butt_up then $to = $mv - 1
			if $mv >= 0 and $to >= 0 and $to < $lines[0] then
				local $tmp = $lines[$mv + 1]
				$lines[$mv + 1] = $lines[$to + 1]
				$lines[$to + 1] = $tmp
				RecorderEditRefresh($list, $lines)
				_GUICtrlListBox_SetCurSel($list, $to)
				GUICtrlSetData($status, "Moved.")
			else
				GUICtrlSetData($status, "Select a line first.")
			endif
		elseif $msg = $butt_pause then
			local $ms = CorzFancyInputBox("Add Pause", "Pause length in milliseconds:", "500", "")
			if not @Error and Int($ms) > 0 then
				RecorderEditInsert($list, $lines, "Pause(" & Int($ms) & ")")
				GUICtrlSetData($status, "Inserted Pause(" & Int($ms) & ").")
			endif
		elseif $msg = $butt_text then
			local $text = CorzFancyInputBox("Add Text", "Text to type:", "", "")
			if not @Error and $text <> "" then
				RecorderEditInsert($list, $lines, "Text(" & RecorderEscapeText($text) & ")")
				GUICtrlSetData($status, "Inserted text.")
			endif
		elseif $msg = $butt_test then
			local $tst = _GUICtrlListBox_GetCurSel($list)
			if $tst >= 0 then
				local $run = $lines[$tst + 1]
				if StringLeft($run, 1) = ";" then
					GUICtrlSetData($status, "Line " & ($tst + 1) & " is a comment - nothing to run.")
				elseif $recorder_confirm_open then
					GUICtrlSetData($status, "Answer the open question first.")
				else
					$recorder_confirm_open = true
					GUISetState(@SW_DISABLE, $gui)
					local $run_buttons[3] = [2, "Yes", "No"]
					local $run_answer = UserDialog($my_name, "Run line " & ($tst + 1) & " now?" & @LF & @LF & $run, $run_buttons)
					GUISetState(@SW_ENABLE, $gui)
					$recorder_confirm_open = false
					if $run_answer = 1 then
						DoAction($run)
						GUICtrlSetData($status, "Ran line " & ($tst + 1) & ".")
					else
						GUICtrlSetData($status, "Skipped line " & ($tst + 1) & ".")
					endif
				endif
			else
				GUICtrlSetData($status, "Select a line first.")
			endif
		elseif $msg = $butt_save then
			local $final = RecorderJoinLines($lines)
			if RecorderSaveScript($final, $suggest_path, true, $append) then
				$result = $final
				$code = 1
				exitloop
			endif
		elseif $msg = $butt_clip then
			ClipPut(RecorderJoinLines($lines))
			$code = 2
			GUICtrlSetData($status, "Copied " & $lines[0] & " lines to Clipboard.")
		endif
	wend
	local $save_pos = WinGetPos($gui)
	if IsArray($save_pos) then
		IniWrite($ini_path, $my_name, "recorder_x", WindowPositionCoord($save_pos[0], "x", true, $save_pos))
		IniWrite($ini_path, $my_name, "recorder_y", WindowPositionCoord($save_pos[1], "y", true, $save_pos))
		IniWrite($ini_path, $my_name, "recorder_width", $save_pos[2])
		IniWrite($ini_path, $my_name, "recorder_height", $save_pos[3])
	endif
	GUIDelete($gui)
	AutoItSetOption("GUIOnEventMode", $old_gui_mode)
	AutoItSetOption("GUICoordMode", $old_coord_mode)
	AutoItSetOption("GUIEventOptions", $old_event_mode)
	$recording_editor_open = false
	if $tray_record_toggle then TrayItemSetState($tray_record_toggle, $GUI_ENABLE)
	if $record_hotkey then HotKeySet($record_hotkey, "RecorderToggle")
	return SetError(0, $code, $result)
endfunc


; Snap the edit dialog back to its minimum size (never fight maximize).
;
func SnapRecorderEditGUI($gui)
	if BitAND(WinGetState($gui), $REC_WIN_MAXIMIZED) then return
	local $client = WinGetClientSize($gui)
	if not IsArray($client) then return
	if $client[0] >= $recording_editor_geom[0] and $client[1] >= $recording_editor_geom[1] then return
	local $pos = WinGetPos($gui)
	if not IsArray($pos) then return
	local $w = $pos[2]
	local $h = $pos[3]
	if $client[0] < $recording_editor_geom[0] then $w = $recording_editor_geom[0] + $recording_editor_geom[2]
	if $client[1] < $recording_editor_geom[1] then $h = $recording_editor_geom[1] + $recording_editor_geom[3]
	WinMove($gui, "", $pos[0], $pos[1], $w, $h)
endfunc


; Refill the edit listbox from the lines array.
;
func RecorderEditRefresh($list, byref $lines)
	_GUICtrlListBox_ResetContent($list)
	for $i = 1 to $lines[0]
		_GUICtrlListBox_AddString($list, $lines[$i])
	next
endfunc


; Insert a line after the selection (or at the end).
;
func RecorderEditInsert($list, byref $lines, $line)
	local $sel = _GUICtrlListBox_GetCurSel($list)
	local $at = $lines[0] + 1
	if $sel >= 0 then $at = $sel + 2
	if $at < 1 or $at > $lines[0] + 1 then $at = $lines[0] + 1
	if $lines[0] + 1 >= UBound($lines) then redim $lines[UBound($lines) + 256]
	for $i = $lines[0] to $at step -1
		$lines[$i + 1] = $lines[$i]
	next
	$lines[$at] = $line
	$lines[0] += 1
	RecorderEditRefresh($list, $lines)
	_GUICtrlListBox_SetCurSel($list, $at - 1)
endfunc


; Join the lines array back into LF-only script text.
;
func RecorderJoinLines(byref $lines)
	local $text = ""
	for $i = 1 to $lines[0]
		if $i > 1 then $text &= @LF
		$text &= $lines[$i]
	next
	return $text
endfunc
