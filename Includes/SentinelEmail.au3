#include-once
global const $sentinel_email_version = "0.1.5"
global const $SENTINEL_EMAIL_DEFAULT_SCAN = "1MiB"
global const $SENTINEL_EMAIL_CHUNK_BYTES = 65536
global const $SENTINEL_EMAIL_HEADER_BYTES = 65536
global const $SENTINEL_EMAIL_ID_CHARS = 998
global const $SENTINEL_EMAIL_UNIT_SCALE = 1e15
global const $SENTINEL_EMAIL_DIALOG_TITLE = "Email scanning"
global const $SENTINEL_EMAIL_DIALOG_WIDTH = 560
global const $SENTINEL_EMAIL_DIALOG_MARGIN = 8
global const $SENTINEL_EMAIL_DIALOG_GAP = 4
global const $SENTINEL_EMAIL_DIALOG_ROW_HEIGHT = 24
global const $SENTINEL_EMAIL_DIALOG_BUTTON_WIDTH = 72
global const $SENTINEL_EMAIL_DIALOG_SCAN_WIDTH = 100
global const $SENTINEL_EMAIL_BUTTON_WIDTH = 120

; Validates an initial email search depth using the shared byte-unit converter.
; Takes a positive decimal and optional B, K/M/G/T or KB/KiB-style suffix;
; reads no runtime globals. Returns whole bytes, or zero for invalid input.
; Bare numbers mean bytes; single letters use their decimal SI unit. Control
; commands, preference loading and setup dialogs use this conversion.
func SentinelEmailScanBytes($value)
	local $parts = StringRegExp(StringStripWS($value, $STR_STRIP_ENDS), "(?i)^(\d+(?:\.\d+)?|\.\d+)\s*((?:[KMGT](?:i?B)?|B|bytes?)?)$", $STR_REGEXPARRAYMATCH)
	if not IsArray($parts) then return 0
	local $unit = StringUpper($parts[1])
	if $unit = "" then $unit = "B"
	if StringRegExp($unit, "^[KMGT]$") then $unit &= "B"
	local $bytes = Int(Number($parts[0]) * $SENTINEL_EMAIL_UNIT_SCALE / BytesToByteUnit($SENTINEL_EMAIL_UNIT_SCALE, $unit, 15))
	return $bytes > 0 ? $bytes : 0
endfunc

; Enables email scanning only after the user supplies valid search settings.
; Takes [on/off, initial depth, PCRE phrase] and a parent; reads ini_path and
; my_name for position and dialog_font/inputbox_font preferences. Returns an
; edited array with on after OK, or the original depth/phrase with off and
; @error 1 after Cancel or closing. No Sentinel settings are saved here.
; DialogSavePos receives the full window rectangle on either exit; X/Y and
; width are restored. Height is fixed to the two rows. Setup and the Sentinels
; tab call this dialog.
func SentinelEmailDialog($values, $parent)
	local $event_mode = AutoItSetOption("GUIOnEventMode", 0), $coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $dialog_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $input_face = ReadFontPrefs("inputbox_font", $INPUTBOX_FONT_DEFAULT)
	local $email_ratio = $dialog_face[1]/8.5
	if $input_face[1] > $dialog_face[1] then $email_ratio = $input_face[1]/8.5
	local $dialog_width = Int($SENTINEL_EMAIL_DIALOG_WIDTH*$email_ratio)
	local $row_height = Int($SENTINEL_EMAIL_DIALOG_ROW_HEIGHT*$email_ratio)
	local $button_width = Int($SENTINEL_EMAIL_DIALOG_BUTTON_WIDTH*$email_ratio)
	local $scan_input_width = Int($SENTINEL_EMAIL_DIALOG_SCAN_WIDTH*$email_ratio)
	local $label_offset = Int(4*$email_ratio)
	local $second_row = $SENTINEL_EMAIL_DIALOG_MARGIN+$row_height+$SENTINEL_EMAIL_DIALOG_GAP
	local $dialog_height = $second_row+$row_height+$SENTINEL_EMAIL_DIALOG_MARGIN
	local $position = DialogRecallPos($SENTINEL_EMAIL_DIALOG_TITLE, $ini_path, $my_name)
	local $dialog = GUICreate($SENTINEL_EMAIL_DIALOG_TITLE, $dialog_width, $dialog_height, _
		$position[0], $position[1], BitOR($WS_CAPTION, $WS_SYSMENU, $WS_POPUP, $WS_SIZEBOX), default, $parent)
	GUISetFont($dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0], $dialog)
	local $phrase_label = GUICtrlCreateLabel("Matching phrase:", $SENTINEL_EMAIL_DIALOG_MARGIN, $SENTINEL_EMAIL_DIALOG_MARGIN+$label_offset)
	local $phrase_width = FitLabelWidth($phrase_label, "Matching phrase:", $dialog_width)
	GUICtrlSetPos($phrase_label, $SENTINEL_EMAIL_DIALOG_MARGIN, $SENTINEL_EMAIL_DIALOG_MARGIN+$label_offset, $phrase_width, $row_height)
	local $phrase_left = $SENTINEL_EMAIL_DIALOG_MARGIN+$phrase_width+$SENTINEL_EMAIL_DIALOG_GAP
	local $pattern = GUICtrlCreateInput($values[2], $phrase_left, $SENTINEL_EMAIL_DIALOG_MARGIN, _
		$dialog_width-$phrase_left-$SENTINEL_EMAIL_DIALOG_MARGIN, $row_height)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetTip(-1, "PCRE regular expression to find in each new email's stored headers and body. A matching phrase is required.")
	local $scan_label = GUICtrlCreateLabel("Initial scan:", $SENTINEL_EMAIL_DIALOG_MARGIN, $second_row+$label_offset)
	local $scan_width = FitLabelWidth($scan_label, "Initial scan:", $dialog_width)
	GUICtrlSetPos($scan_label, $SENTINEL_EMAIL_DIALOG_MARGIN, $second_row+$label_offset, $scan_width, $row_height)
	local $depth = GUICtrlCreateInput($values[1], $SENTINEL_EMAIL_DIALOG_MARGIN+$scan_width+$SENTINEL_EMAIL_DIALOG_GAP, _
		$second_row, $scan_input_width, $row_height)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetTip(-1, "How far back to search initially. Enter a positive size, for example 1MiB or 0.5M.")
	local $ok_left = $dialog_width-$SENTINEL_EMAIL_DIALOG_MARGIN-$button_width
	local $cancel = GUICtrlCreateButton("Cancel", $ok_left-$button_width-$SENTINEL_EMAIL_DIALOG_GAP, _
		$second_row, $button_width, $row_height)
	local $ok = GUICtrlCreateButton("OK", $ok_left, $second_row, $button_width, $row_height, $BS_DEFPUSHBUTTON)
	GUICtrlSetState($ok, $GUI_DISABLE)
	local $fixed_left = BitOR($GUI_DOCKLEFT, $GUI_DOCKTOP, $GUI_DOCKWIDTH, $GUI_DOCKHEIGHT)
	GUICtrlSetResizing($phrase_label, $fixed_left)
	GUICtrlSetResizing($scan_label, $fixed_left)
	GUICtrlSetResizing($depth, $fixed_left)
	GUICtrlSetResizing($pattern, $fixed_left)
	GUICtrlSetResizing($cancel, $fixed_left)
	GUICtrlSetResizing($ok, $fixed_left)
	local $window_position = WinGetPos($dialog), $client_size = WinGetClientSize($dialog)
	if IsArray($window_position) and IsArray($client_size) then
		local $minimum_width = $SENTINEL_EMAIL_DIALOG_MARGIN*2+$scan_width+$scan_input_width+$button_width*2+$SENTINEL_EMAIL_DIALOG_GAP*3
		$minimum_width += $window_position[2]-$client_size[0]
		RegisterMinMax($dialog, $minimum_width, $window_position[3], $window_position[3])
		if $position[2] > 0 then
			local $restore_width = $position[2] < $minimum_width ? $minimum_width : $position[2]
			WinMove($dialog, "", $window_position[0], $window_position[1], $restore_width, $window_position[3])
		endif
	endif
	LayoutSentinelEmailDialog($dialog, $pattern, $cancel, $ok)
	if $parent then GUISetState(@SW_DISABLE, $parent)
	GUISetState(@SW_SHOW, $dialog)
	local $result = $values, $cancelled = true, $previous_valid = false
	$result[0] = "off"
	while true
		local $scan = GUICtrlRead($depth), $match = GUICtrlRead($pattern)
		StringRegExp("", $match)
		local $valid = @error <> 2 and $match <> "" and SentinelEmailScanBytes($scan) > 0
		if $valid <> $previous_valid then
			GUICtrlSetState($ok, $valid ? $GUI_ENABLE : $GUI_DISABLE)
			$previous_valid = $valid
		endif
		switch GUIGetMsg()
			case $GUI_EVENT_RESIZED
				LayoutSentinelEmailDialog($dialog, $pattern, $cancel, $ok)
			case $GUI_EVENT_CLOSE, $cancel
				exitloop
			case $ok
				if not $valid then continueloop
				$result[0] = "on"
				$result[1] = $scan
				$result[2] = $match
				$cancelled = false
				exitloop
		endswitch
	wend
	$position = WinGetPos($dialog)
	if IsArray($position) then DialogSavePos($SENTINEL_EMAIL_DIALOG_TITLE, $position, $ini_path, $my_name)
	UnregisterMinMax($dialog)
	GUIDelete($dialog)
	if $parent then GUISetState(@SW_ENABLE, $parent)
	if $parent then WinActivate($parent)
	AutoItSetOption("GUICoordMode", $coord_mode)
	AutoItSetOption("GUIOnEventMode", $event_mode)
	return SetError($cancelled ? 1 : 0, 0, $result)
endfunc

; Keeps the matching phrase and both buttons inside the current dialog width.
; Takes the window and three control IDs; reads the margin/gap constants and
; current control rectangles. Preserves input left/top/height and button sizes,
; stretches the input and places Cancel/OK against the right margin. Returns
; true after positioning, or false if any rectangle is unavailable. The dialog
; calls this after restoring width and whenever a resize event is received.
func LayoutSentinelEmailDialog($dialog, $pattern, $cancel, $ok)
	local $client = WinGetClientSize($dialog), $input_position = ControlGetPos($dialog, "", $pattern)
	local $cancel_position = ControlGetPos($dialog, "", $cancel), $ok_position = ControlGetPos($dialog, "", $ok)
	if not IsArray($client) or not IsArray($input_position) or not IsArray($cancel_position) or not IsArray($ok_position) then return false
	local $ok_left = $client[0]-$SENTINEL_EMAIL_DIALOG_MARGIN-$ok_position[2]
	local $cancel_left = $ok_left-$SENTINEL_EMAIL_DIALOG_GAP-$cancel_position[2]
	GUICtrlSetPos($pattern, $input_position[0], $input_position[1], $client[0]-$input_position[0]-$SENTINEL_EMAIL_DIALOG_MARGIN, $input_position[3])
	GUICtrlSetPos($cancel, $cancel_left, $cancel_position[1], $cancel_position[2], $cancel_position[3])
	GUICtrlSetPos($ok, $ok_left, $ok_position[1], $ok_position[2], $ok_position[3])
	return true
endfunc

; Identifies a real mbox record without accepting Message-ID text in its body.
; Takes a record beginning with its From separator; reads only the bounded
; header block. Returns its single angle-bracketed Message-ID, or an empty
; string for malformed, incomplete, missing or multiple identifiers. Reads no
; runtime globals. The reverse reader calls this for each candidate record.
func SentinelEmailRecordId($record)
	local $headers = StringLeft($record, $SENTINEL_EMAIL_HEADER_BYTES)
	local $end = StringRegExp($headers, "\r?\n\r?\n", $STR_REGEXPARRAYMATCH, 1)
	if not IsArray($end) then return ""
	local $stop = StringInStr($headers, $end[0], 1)
	$headers = StringLeft($headers, $stop-1)
	if not StringRegExp($headers, "\AFrom [^\r\n]+\r?\n") then return ""
	$headers = StringRegExpReplace($headers, "\r?\n[\t ]+", " ")
	if not StringRegExp($headers, "(?im)^(?:From|Date):[\t ]*\S") then return ""
	local $ids = StringRegExp($headers, "(?im)^Message-ID:[\t ]*(<[^<>\s]+>)[\t ]*\r?$", $STR_REGEXPARRAYGLOBALMATCH)
	if not IsArray($ids) or UBound($ids) <> 1 then return ""
	if StringLen($ids[0]) > $SENTINEL_EMAIL_ID_CHARS then return ""
	return $ids[0]
endfunc

; Starts a bounded-work reverse scan for new mbox records in any filename.
; Takes a path, initial byte depth, saved Message-ID and regex; reads no
; runtime globals. Returns a scan map, or false/error 1 when the file is
; unavailable. The map captures the file size and is advanced by Step below.
; Text is kept as byte-preserving ANSI until a whole record is available.
func StartSentinelEmailScan($path, $initial_bytes, $marker, $pattern)
	local $size = FileGetSize($path)
	if @error then return SetError(1, 0, false)
	local $scan[]
	$scan["path"] = $path
	$scan["position"] = $size
	$scan["initial_start"] = $size > $initial_bytes ? $size-$initial_bytes : 0
	$scan["marker"] = $marker
	$scan["pattern"] = $pattern
	$scan["buffer"] = ""
	$scan["line_start"] = false
	$scan["newest"] = ""
	$scan["matched"] = false
	$scan["detected"] = false
	$scan["initial_matched"] = false
	$scan["initial_done"] = false
	return $scan
endfunc

; Advances email detection without blocking KeyBind on a large mailbox.
; Takes and updates a scan map from Start; reads one chunk per call and no
; runtime globals. Returns -1 for more work, zero for no identifiable email,
; one when the cutoff or file start is reached, or false/error 1 for I/O or
; regex failure. On one, newest is the next cutoff and matched is the result.
; A missing cutoff uses only initial-depth matches; it may repeat old Tasks.
; Matching uses complete raw messages, including their headers and MIME text.
func StepSentinelEmailScan(byref $scan)
	local $position = $scan["position"]
	if $position > 0 then
		local $start = $position > $SENTINEL_EMAIL_CHUNK_BYTES ? $position-$SENTINEL_EMAIL_CHUNK_BYTES : 0
		if not $scan["initial_done"] and $start < $scan["initial_start"] then $start = $scan["initial_start"]
		local $handle = FileOpen($scan["path"], $FO_READ + $FO_BINARY)
		if $handle = -1 then return SetError(1, 0, false)
		local $read_start = $start > 0 ? $start-1 : $start
		if not FileSetPos($handle, $read_start, $FILE_BEGIN) then
			FileClose($handle)
			return SetError(1, 0, false)
		endif
		local $data = FileRead($handle, $position-$read_start), $read_error = @error
		FileClose($handle)
		if $read_error or BinaryLen($data) <> $position-$read_start then return SetError(1, 0, false)
		$scan["line_start"] = $start = 0 or BinaryMid($data, 1, 1) = StringToBinary(@LF, $SB_ANSI)
		if $start > 0 then $data = BinaryMid($data, 2)
		$scan["buffer"] = BinaryToString($data, $SB_ANSI) & $scan["buffer"]
		$scan["position"] = $start
	endif
	local $buffer = $scan["buffer"], $starts = StringRegExp($buffer, "(?m)^From [^\r\n]+\r?\n", $STR_REGEXPARRAYGLOBALMATCH)
	local $last = StringLen($buffer)+1, $search = 1
	local $offsets[1] = [0]
	if IsArray($starts) then
		for $separator in $starts
			local $at = StringInStr($buffer, $separator, 1, 1, $search)
			$search = $at+StringLen($separator)
			; One preceding byte verifies the line boundary without including
			; an older record in the configured initial search range.
			if $at = 1 and not $scan["line_start"] then continueloop
			ArrayAdd($offsets, $at, true)
		next
	endif
	for $i = $offsets[0] to 1 step -1
		$at = $offsets[$i]
		local $record = StringMid($buffer, $at, $last-$at)
		local $id = SentinelEmailRecordId($record)
		if $id = "" then continueloop
		$scan["detected"] = true
		if $scan["newest"] = "" then $scan["newest"] = $id
		if $id == $scan["marker"] then return 1
		; Match each message independently so a regex cannot join two emails.
		local $text = BinaryToString(StringToBinary($record, $SB_ANSI), $SB_UTF8)
		if @error then $text = $record
		local $matched = StringRegExp($text, $scan["pattern"]), $match_error = @error
		if $match_error then return SetError(1, 0, false)
		if $matched then
			$scan["matched"] = true
			if not $scan["initial_done"] then $scan["initial_matched"] = true
		endif
		$last = $at
	next
	$scan["buffer"] = StringLeft($buffer, $last-1)
	if not $scan["initial_done"] and $scan["position"] <= $scan["initial_start"] then
		$scan["initial_done"] = true
		if not $scan["detected"] then return 0
		if $scan["marker"] = "" then return 1
	endif
	if $scan["position"] = 0 then
		$scan["matched"] = $scan["initial_matched"]
		return $scan["detected"] ? 1 : 0
	endif
	return -1
endfunc
