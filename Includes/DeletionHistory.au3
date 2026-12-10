#include-once
global const $deletion_history_version = "0.0.10"
global const $DELETION_HISTORY_SECTION = "deletion_history"
global const $DELETION_HISTORY_DEFAULT_LIMIT = 100
global const $DELETION_HISTORY_IO = 1
global const $DELETION_HISTORY_CONFLICT = 2
global const $DELETION_HISTORY_INVALID = 3
global $deletion_history_limit = $DELETION_HISTORY_DEFAULT_LIMIT
; Live-size handler state: the open dialog, its list and font ratio.
global $deletion_history_dialog = 0, $deletion_history_list = 0, $deletion_history_ratio = 1

; Locates persistent deletion records beside the active configuration files.
; Reads data_dir, takes no parameters, and returns the full INI path. No file
; is created until the first deletion or a history setting is saved.
func DeletionHistoryFile()
	return $data_dir & "\Deleted.ini"
endfunc

; Decodes a deletion record without executing or interpreting its task text.
; Takes its typed key and stored value, reads no globals, and returns a map
; with id/type/time/scope/key/data/title or false for malformed input. Hex UTF-8
; fields preserve pipes, quotes, literal backslash-n and physical section lines.
func DeletionHistoryRecord($id, $value)
	local $id_parts = StringRegExp($id, "^([a-z]+)_(\d+)$", $STR_REGEXPARRAYMATCH)
	local $fields = StringSplit($value, "|", $STR_ENTIRESPLIT)
	if not IsArray($id_parts) or $fields[0] <> 5 then return false
	local $record[]
	$record["id"] = $id
	$record["type"] = $id_parts[0]
	$record["time"] = $fields[1]
	local $names[4] = ["scope", "key", "data", "title"]
	for $i = 0 to 3
		if $fields[$i+2] <> "" and not StringRegExp($fields[$i+2], "^0x(?:[0-9A-Fa-f]{2})*$") then return false
		$record[$names[$i]] = $fields[$i+2] = "" ? "" : BinaryToString(Binary($fields[$i+2]), $SB_UTF8)
	next
	return $record
endfunc

; Reads deletion records in insertion order for listing, Undo and pruning.
; Reads DeletionHistoryFile(); returns a counted two-column INI array, with
; count zero for a missing/empty history. Existing unrelated sections are not
; interpreted. A malformed typed record remains visible to callers as raw data.
func DeletionHistoryRows()
	local $rows = KeyBindIniReadSection(DeletionHistoryFile(), $DELETION_HISTORY_SECTION)
	if IsArray($rows) then return $rows
	local $empty[1][2] = [[0, ""]]
	return $empty
endfunc

; Builds one history update using the shared atomic INI staging mechanism.
; Takes change/removal maps and reads DeletionHistoryFile(). Returns a stage
; map or false for read/parse failure. A missing file starts as UTF-8 without
; BOM. No history or source file is written by this function.
func DeletionHistoryStage($changes, $remove=default)
	local $path = DeletionHistoryFile()
	if FileExists($path) then return StageIniSectionChanges($DELETION_HISTORY_SECTION, $changes, $remove, default, $path)
	local $result = "[" & $DELETION_HISTORY_SECTION & "]" & @LF & "; Right-click on an empty space in your lists or Config Editor Tray menu, select 'Deletion history' to see what these entries in plain text" & @LF
	for $key in MapKeys($changes)
		$result &= $key & "=" & $changes[$key] & @LF
	next
	local $stage[]
	$stage["path"] = $path
	$stage["original"] = ""
	$stage["result"] = $result
	$stage["encoding"] = $FO_UTF8_NOBOM
	return $stage
endfunc

; Stages removal or restoration of one complete App/schedule section.
; Takes path, section name and removal flag; data receives the exact removed
; body or supplies the body to restore. Reads that file and returns a stage
; map, or false for missing removal targets, existing restore targets, duplicate
; sections or I/O failure. Other sections, comments and encoding are preserved.
func DeletionSectionStage($path, $scope, $remove, byref $data)
	local $original = FileRead($path)
	if @error then return false
	local $encoding = FileGetEncoding($path)
	if @error then return false
	local $lines = StringSplit($original, @LF, $STR_ENTIRESPLIT)
	local $start = 0, $finish = $lines[0]+1, $inside = false
	for $i = 1 to $lines[0]
		local $name = ""
		if not IniSectionHeader($lines[$i], $name) then continueloop
		if $inside then
			$finish = $i
			$inside = false
		endif
		if $name <> $scope then continueloop
		if $start then return false
		$start = $i
		$inside = true
	next
	if ($remove and not $start) or (not $remove and $start) then return false
	local $result = ""
	if $remove then
		$data = ""
		for $i = 1 to $lines[0]
			if $i > $start and $i < $finish then $data &= $lines[$i] & ($i < $lines[0] ? @LF : "")
			if $i >= $start and $i < $finish then continueloop
			$result &= $lines[$i] & ($i < $lines[0] ? @LF : "")
		next
	else
		$result = $original
		if $result <> "" and StringRight($result, 1) <> @LF then $result &= @LF
		$result &= @LF & "[" & $scope & "]" & @LF & $data
		if StringRight($result, 1) <> @LF then $result &= @LF
	endif
	local $stage[]
	$stage["path"] = $path
	$stage["original"] = $original
	$stage["result"] = $result
	$stage["encoding"] = $encoding
	return $stage
endfunc

; Saves the source deletion and its history record as one verified operation.
; Takes hotkey/app/trigger/schedule, original section and optional exact key;
; reads ini_path, ini_schedules, strings_ini and deletion_history_limit. Returns
; true after CommitIniStages(), false if the target or backup cannot be saved.
; App groups include their friendly mapping. Oldest records beyond the shared
; limit are removed in the same commit, so a failed deletion retains history.
; Runtime refresh remains the existing deletion caller's responsibility.
func DeleteWithHistory($kind, $scope, $key="")
	if $kind <> $DELETION_HISTORY_HOTKEY and $kind <> $DELETION_HISTORY_APP and $kind <> $DELETION_HISTORY_TRIGGER and $kind <> $DELETION_HISTORY_SCHEDULE then return false
	local $path = $kind = $DELETION_HISTORY_SCHEDULE ? $ini_schedules : $ini_path
	local $data = "", $title = "", $source, $extra = false
	if $kind = $DELETION_HISTORY_APP or $kind = $DELETION_HISTORY_SCHEDULE then
		$source = DeletionSectionStage($path, $scope, true, $data)
	else
		local $rows = KeyBindIniReadSection($path, $scope), $hits = 0
		if not IsArray($rows) then return false
		for $i = 1 to $rows[0][0]
			if $rows[$i][0] <> $key then continueloop
			$data = $rows[$i][1]
			$hits += 1
		next
		if $hits <> 1 then return false
		local $changes[], $remove[]
		$remove[$key] = true
		$source = StageIniSectionChanges($scope, $changes, $remove, default, $path)
	endif
	if not IsMap($source) then return false
	if $kind = $DELETION_HISTORY_APP then
		$title = Map($scope, true)
		if KeyBindIniRead($strings_ini, $TITLE_MAPPINGS_SECTION, $title, "") <> $scope then $title = ""
		if $title <> "" then
			local $mapping_changes[], $mapping_remove[]
			$mapping_remove[$title] = true
			$extra = StageIniSectionChanges($TITLE_MAPPINGS_SECTION, $mapping_changes, $mapping_remove, default, $strings_ini)
			if not IsMap($extra) then return false
		endif
	endif
	local $history = DeletionHistoryRows(), $sequence = 0
	for $i = 1 to $history[0][0]
		local $suffix = StringRegExpReplace($history[$i][0], "^[a-z]+_", "")
		if StringIsDigit($suffix) and Number($suffix) > $sequence then $sequence = Number($suffix)
	next
	local $id = $kind & "_" & StringFormat("%012i", $sequence+1)
	local $history_changes[], $history_remove[]
	$history_changes[$id] = _NowCalc() & "|" & StringToBinary($scope, $SB_UTF8) & "|" & StringToBinary($key, $SB_UTF8) & "|" & _
		StringToBinary($data, $SB_UTF8) & "|" & StringToBinary($title, $SB_UTF8)
	for $i = 1 to $history[0][0]+1-$deletion_history_limit
		$history_remove[$history[$i][0]] = true
	next
	local $history_stage = DeletionHistoryStage($history_changes, $history_remove)
	if not IsMap($history_stage) then return false
	local $stages[3] = [2, $history_stage, $source]
	if IsMap($extra) then ArrayAdd($stages, $extra)
	return CommitIniStages($stages)
endfunc

; Finds the newest retained record accepted by an Undo control.
; Takes an optional type, reads the history file, and returns its typed key
; or an empty string when none matches. An empty type accepts every record.
; The key prefix, rather than the selected App/tab, determines eligibility.
func LatestDeletion($kind="")
	local $rows = DeletionHistoryRows()
	for $i = $rows[0][0] to 1 step -1
		if $kind = "" or StringLeft($rows[$i][0], StringLen($kind)+1) = $kind & "_" then return $rows[$i][0]
	next
	return ""
endfunc

; Restores one retained deletion to its recorded source and removes its record.
; Takes the typed record key and optional runtime-refresh flag. Reads the three
; configuration files and history. Returns true after a verified shared commit;
; false with @error 1 for I/O, 2 for an existing binding/App/name conflict, or 3
; for an unsupported/malformed record. The source and history removal are staged
; together. Enabled/disabled HotKey equivalents conflict; nothing is replaced.
; refresh=false supports background validation without rebinding user keys.
func RestoreDeletion($id, $refresh=true)
	local $value = KeyBindIniRead(DeletionHistoryFile(), $DELETION_HISTORY_SECTION, $id, "")
	local $record = DeletionHistoryRecord($id, $value)
	if not IsMap($record) then return SetError($DELETION_HISTORY_INVALID, 0, false)
	local $kind = $record["type"], $scope = $record["scope"], $key = $record["key"], $data = $record["data"]
	if $scope = "" or StringRegExp($scope, "[\r\n]") then return SetError($DELETION_HISTORY_INVALID, 0, false)
	local $path = $kind = $DELETION_HISTORY_SCHEDULE ? $ini_schedules : $ini_path
	local $source, $extra = false
	if $kind = $DELETION_HISTORY_APP or $kind = $DELETION_HISTORY_SCHEDULE then
		local $section_names = KeyBindIniReadSectionNames($path)
		if IsArray($section_names) then
			if InArray($section_names, $scope) then return SetError($DELETION_HISTORY_CONFLICT, 0, false)
		endif
		$source = DeletionSectionStage($path, $scope, false, $data)
	elseif $kind = $DELETION_HISTORY_HOTKEY or $kind = $DELETION_HISTORY_TRIGGER then
		local $rows = KeyBindIniReadSection($path, $scope)
		if IsArray($rows) then
			for $i = 1 to $rows[0][0]
				if $kind = $DELETION_HISTORY_HOTKEY then
					if HotKeyConflictForm($rows[$i][0]) = HotKeyConflictForm($key) then return SetError($DELETION_HISTORY_CONFLICT, 0, false)
				elseif StripDisabledMarker($rows[$i][0]) = StripDisabledMarker($key) then
					return SetError($DELETION_HISTORY_CONFLICT, 0, false)
				endif
			next
		endif
		local $changes[]
		$changes[$key] = $data
		$source = StageIniSectionChanges($scope, $changes, default, default, $path)
	else
		return SetError($DELETION_HISTORY_INVALID, 0, false)
	endif
	if not IsMap($source) then return SetError($DELETION_HISTORY_IO, 0, false)
	if $kind = $DELETION_HISTORY_APP and $record["title"] <> "" then
		local $existing = KeyBindIniRead($strings_ini, $TITLE_MAPPINGS_SECTION, $record["title"], "")
		if $existing <> "" and $existing <> $scope then return SetError($DELETION_HISTORY_CONFLICT, 0, false)
		local $mapping_changes[]
		$mapping_changes[$record["title"]] = $scope
		$extra = StageIniSectionChanges($TITLE_MAPPINGS_SECTION, $mapping_changes, default, default, $strings_ini)
		if not IsMap($extra) then return SetError($DELETION_HISTORY_IO, 0, false)
	endif
	local $history_changes[], $history_remove[]
	$history_remove[$id] = true
	local $history_stage = DeletionHistoryStage($history_changes, $history_remove)
	if not IsMap($history_stage) then return SetError($DELETION_HISTORY_IO, 0, false)
	local $stages[2] = [1, $source]
	if IsMap($extra) then ArrayAdd($stages, $extra)
	ArrayAdd($stages, $history_stage)
	if not CommitIniStages($stages) then return SetError($DELETION_HISTORY_IO, 0, false)
	if $refresh then
		switch $kind
			case $DELETION_HISTORY_HOTKEY
				ApplyHotKeyBindingChange($scope, "", $key)
			case $DELETION_HISTORY_APP
				local $restored_rows = KeyBindIniReadSection($ini_path, $scope)
				if IsArray($restored_rows) then
					for $i = 1 to $restored_rows[0][0]
						if $restored_rows[$i][0] = "suspended" then continueloop
						ApplyHotKeyBindingChange($scope, "", $restored_rows[$i][0])
					next
				endif
				GetAppsList()
				if $GUI_configeditor then RefreshHotKeys()
			case $DELETION_HISTORY_TRIGGER
				local $trigger_kind = "window"
				if $scope = $EVENTTRIGGERS_SECTION then $trigger_kind = "system"
				if $scope = $CLIPBOARDTRIGGERS_SECTION then $trigger_kind = "clipboard"
				ReloadTriggerControlState($trigger_kind, "", $key)
			case $DELETION_HISTORY_SCHEDULE
				$current_preset = $scope
				ReloadScheduleControlState()
		endswitch
	endif
	return SetError(0, 0, true)
endfunc

; Applies a retention limit without discarding records after a failed save.
; Takes a positive integer, reads both history and ini_path, and returns true
; after atomically saving the setting and pruning oldest excess operations.
; Returns false for invalid input or I/O failure; updates the in-memory limit
; only after success. Whole App records count as one retained operation.
func SetDeletionHistoryLimit($value)
	if not StringIsDigit($value) or Number($value) < 1 then return false
	local $rows = DeletionHistoryRows(), $changes[], $remove[], $settings[]
	for $i = 1 to $rows[0][0]-Number($value)
		$remove[$rows[$i][0]] = true
	next
	$settings["deletion_history_limit"] = Number($value)
	local $history_stage = DeletionHistoryStage($changes, $remove)
	local $setting_stage = StageIniSectionChanges($my_name, $settings)
	if not IsMap($history_stage) or not IsMap($setting_stage) then return false
	local $stages[3] = [2, $history_stage, $setting_stage]
	if not CommitIniStages($stages) then return false
	$deletion_history_limit = Number($value)
	return true
endfunc


; The Dialog..

; Restores the newest deletion accepted by an existing Undo control.
; Takes a type or explicit record key, reads persistent deletion history, and
; returns true after RestoreDeletion(), false for no record, conflict or I/O
; failure. Failures display a notice without overwriting the current item.
; Success shows the restored type, key and section, falling back to the
; record key for malformed records.
; The original recorded section is always used, never the selected App.
func UndoDeletion($kind="", $id="")
	if $id = "" then $id = LatestDeletion($kind)
	if $id = "" then return false
	local $record = DeletionHistoryRecord($id, KeyBindIniRead(DeletionHistoryFile(), $DELETION_HISTORY_SECTION, $id, ""))
	local $restored = RestoreDeletion($id), $error = @error
	if not $restored then
		local $message = "The deletion could not be restored. Its history record was retained."
		if $error = $DELETION_HISTORY_CONFLICT then $message = "Restore refused: the original HotKey, trigger, App, schedule or friendly name already exists. Nothing was replaced."
		UserDialog("Restore deletion", $message, $USER_DIALOG_OK)
		return false
	endif
	MessageON($TIP_TITLE, "Restored deletion " & DeletionRecordLabel($record, $id) & ".", 2000)
	return true
endfunc

; Lists retained operations newest first without running their tasks.
; Takes a list control and an output counted ID array; reads the history file.
; Returns the displayed count. Invalid records are labelled and retained so
; inspection cannot silently discard them. Literal pipes remain cell text.
func FillDeletionHistoryList($list, byref $ids)
	_GUICtrlListView_DeleteAllItems($list)
	redim $ids[1]
	$ids[0] = 0
	local $rows = DeletionHistoryRows()
	for $i = $rows[0][0] to 1 step -1
		local $record = DeletionHistoryRecord($rows[$i][0], $rows[$i][1])
		local $row = _GUICtrlListView_AddItem($list, IsMap($record) ? $record["time"] : "Invalid record")
		ArrayAdd($ids, $rows[$i][0])
		if not IsMap($record) then continueloop
		_GUICtrlListView_AddSubItem($list, $row, $record["type"], 1)
		_GUICtrlListView_AddSubItem($list, $row, $record["scope"], 2)
		_GUICtrlListView_AddSubItem($list, $row, $record["key"] <> "" ? $record["key"] : $record["scope"], 3)
	next
	if $ids[0] then _GUICtrlListView_SetItemSelected($list, 0, true, true)
	return $ids[0]
endfunc


; Pins the first three history columns and fills the last through the
; shared FitListColumnsToWidth(): autosize, widen into spare width only,
; keep the scrollbar for wider content. Takes the dialog, the list and
; the dialog font ratio. Returns FitListColumnsToWidth().
func SetDeletionHistoryColumns($dialog, $list, $ratio)
	_GUICtrlListView_SetColumnWidth($list, 0, Int(150*$ratio))
	_GUICtrlListView_SetColumnWidth($list, 1, Int(80*$ratio))
	_GUICtrlListView_SetColumnWidth($list, 2, Int(230*$ratio))
	return FitListColumnsToWidth($list, 3, $dialog)
endfunc


; Follows the list edge during a native drag. WM_SIZE arrives on the GUI
; thread while the modal sizing loop holds the polling loop, so the
; polling $GUI_EVENT_RESIZED handler cannot run until release. Docking
; owns every position; only the fill column is remeasured here, exactly
; as measured after release. Minimum size is enforced by the registered
; min-max limits, not here.
func DeletionHistorySized($hWnd, $msg, $wParam, $lParam)
	#forceref $msg, $wParam, $lParam
	if $hWnd <> $deletion_history_dialog then return $GUI_RUNDEFMSG
	SetDeletionHistoryColumns($hWnd, $deletion_history_list, $deletion_history_ratio)
	return $GUI_RUNDEFMSG
endfunc


; Names one deletion record for notices. Takes the record map and its key;
; returns type plus key and section, or the key for malformed records.
func DeletionRecordLabel($record, $id)
	if not IsMap($record) then return $id
	if $record["key"] = "" then return $record["type"] & " " & $record["scope"]
	return $record["type"] & " " & $record["key"] & " in " & $record["scope"]
endfunc


; Presents shared deletion history, individual restore and its retention limit.
; Takes no parameters; reads all typed records and the configured limit. Returns
; 0 on close. Restore handles every selected row; Clear requires confirmation
; naming the history file and removes only records. Apply saves a positive
; integer limit and prunes excess oldest operations. Dialog polling suspends
; input hooks and restores the previous GUI modes/hooks on close. No stored
; task is executed.
; The dialog is resizable through control docking; every element follows
; the drag, and the fill column follows through the registered live-size
; handler. Minimum size is enforced by registered min-max limits, and
; position plus size persist under the dialog title. Closing refreshes
; the editor HotKeys Undo state and unregisters both dispatches.
func ShowDeletionHistory()
	local $old_events = AutoItSetOption("GUIOnEventMode", 0)
	local $old_coords = AutoItSetOption("GUICoordMode", 1)
	local $face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT), $ratio = $face[1]/10
	local $spot = DialogRecallPos("Deletion history", $ini_path, $my_name)
	local $width = Int(880*$ratio), $height = Int(480*$ratio)
	if $spot[2] > 0 and $spot[3] > 0 then
		$width = $spot[2]
		$height = $spot[3]
	endif
	if $width < Int(600*$ratio) then $width = Int(880*$ratio)
	if $height < Int(360*$ratio) then $height = Int(480*$ratio)
	local $margin = Int(10*$ratio), $gap = Int(8*$ratio)
	local $list_h = $height-$margin-Int(125*$ratio)-$gap-Int(27*$ratio)-$margin-$gap
	if $list_h < Int(60*$ratio) then $list_h = Int(60*$ratio)
	local $list_w = $width-$margin*2
	local $details_y = $margin+$list_h+$gap
	local $row_y = $details_y+Int(125*$ratio)+$gap
	local $dialog = GUICreate("Deletion history", $width, $height, $spot[0], $spot[1], BitOR($WS_CAPTION, $WS_SYSMENU, $WS_SIZEBOX), $WS_EX_DLGMODALFRAME, $GUI_configeditor)
	GUISetFont($face[1], $face[2], $face[3], $face[0], $dialog)
	local $list = GUICtrlCreateListView("Deleted" & Chr(30) & "Type" & Chr(30) & "Original App / section" & Chr(30) & "HotKey / name", Int(10*$ratio), Int(10*$ratio), $list_w, $list_h, _
		BitOR($LVS_REPORT, $LVS_SHOWSELALWAYS))
	GUICtrlSetResizing(-1, BitOR($GUI_DOCKLEFT, $GUI_DOCKTOP, $GUI_DOCKRIGHT, $GUI_DOCKBOTTOM))
	_GUICtrlListView_SetExtendedListViewStyle($list, BitOR($LVS_EX_FULLROWSELECT, $LVS_EX_DOUBLEBUFFER))
	local $details = GUICtrlCreateEdit("", $margin, $details_y, $list_w, Int(125*$ratio), BitOR($ES_READONLY, $ES_MULTILINE, $WS_VSCROLL))
	GUICtrlSetResizing(-1, BitOR($GUI_DOCKLEFT, $GUI_DOCKRIGHT, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
	local $restore = GUICtrlCreateButton("Restore selected", $margin, $row_y, Int(120*$ratio), Int(26*$ratio))
	GUICtrlSetResizing(-1, BitOR($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	GUICtrlSetTip(-1, "Restore the selected deletion(s) to their original destinations without running their Tasks.")
	local $clear = GUICtrlCreateButton("Clear history", $margin+Int(130*$ratio), $row_y, Int(120*$ratio), Int(26*$ratio))
	GUICtrlSetResizing(-1, BitOR($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	GUICtrlSetTip(-1, "Permanently remove every deletion record. Active definitions are unaffected.")
	local $retain_tip = "How many deletion operations to keep. Older ones beyond this are discarded."
	GUICtrlCreateLabel("Retain:", $margin+Int(282*$ratio), $row_y+Int(3*$ratio), Int(60*$ratio), Int(22*$ratio))
	GUICtrlSetTip(-1, $retain_tip)
	GUICtrlSetResizing(-1, BitOR($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	local $limit = GUICtrlCreateInput($deletion_history_limit, $margin+Int(330*$ratio), $row_y, Int(50*$ratio), Int(25*$ratio), $ES_NUMBER)
	GUICtrlSetTip(-1, $retain_tip)
	GUICtrlSetResizing(-1, BitOR($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	local $apply = GUICtrlCreateButton("Apply", $margin+Int(390*$ratio), $row_y, Int(50*$ratio), Int(27*$ratio))
	GUICtrlSetResizing(-1, BitOR($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	GUICtrlSetTip(-1, "Save the retain-operations limit and discard excess oldest records.")
	local $close = GUICtrlCreateButton("Close", $width-$margin-Int(80*$ratio), $row_y, Int(80*$ratio), Int(27*$ratio))
	GUICtrlSetResizing(-1, BitOR($GUI_DOCKRIGHT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	GUICtrlSetTip(-1, "Close this window.")
	$deletion_history_dialog = $dialog
	$deletion_history_list = $list
	$deletion_history_ratio = $ratio
	local $frame = WinGetPos($dialog)
	local $area = WinGetClientSize($dialog)
	if IsArray($frame) and IsArray($area) then RegisterMinMax($dialog, Int(600*$ratio)+$frame[2]-$area[0], Int(360*$ratio)+$frame[3]-$area[1])
	RegisterSized($dialog, "DeletionHistorySized")
	local $ids[1] = [0], $last_selection = -2
	FillDeletionHistoryList($list, $ids)
	SetDeletionHistoryColumns($dialog, $list, $ratio)
	local $restart_hooks = DialogHooksSuspend()
	GUISetState(@SW_SHOW, $dialog)
	while true
		local $selection = _GUICtrlListView_GetNextItem($list)
		if $selection <> $last_selection then
			GUICtrlSetData($details, "")
			if $selection >= 0 and $selection < $ids[0] then
				local $record = DeletionHistoryRecord($ids[$selection+1], KeyBindIniRead(DeletionHistoryFile(), $DELETION_HISTORY_SECTION, $ids[$selection+1], ""))
				if IsMap($record) then GUICtrlSetData($details, $record["data"])
			endif
			$last_selection = $selection
		endif
		switch GUIGetMsg()
			case $GUI_EVENT_CLOSE, $close
				exitloop
			case $GUI_EVENT_RESIZED
				local $resized = WinGetClientSize($dialog)
				if IsArray($resized) then SetDeletionHistoryColumns($dialog, $list, $ratio)
			case $restore
				local $chosen = _GUICtrlListView_GetSelectedIndices($list, True)
				if IsArray($chosen) and $chosen[0] > 0 then
					local $restored = 0, $refused = ""
					for $picked = 1 to $chosen[0]
						if $chosen[$picked] < 0 or $chosen[$picked] >= $ids[0] then continueloop
						local $picked_id = $ids[$chosen[$picked]+1]
						if RestoreDeletion($picked_id) then
							$restored += 1
						else
							$refused &= ($refused = "" ? "" : @LF) & DeletionRecordLabel(DeletionHistoryRecord($picked_id, KeyBindIniRead(DeletionHistoryFile(), $DELETION_HISTORY_SECTION, $picked_id, "")), $picked_id)
						endif
					next
					if $refused <> "" then UserDialog("Restore deletion", "These could not be restored. Their records were retained:" & $MSG_LF & $refused, $USER_DIALOG_OK)
					if $restored then MessageON($TIP_TITLE, "Restored " & $restored & " deletion" & ($restored = 1 ? "" : "s") & ".", 2000)
				endif
				FillDeletionHistoryList($list, $ids)
				SetDeletionHistoryColumns($dialog, $list, $ratio)
				$last_selection = -2
			case $apply
				if not SetDeletionHistoryLimit(GUICtrlRead($limit)) then
					UserDialog("Deletion history limit", "Enter a positive whole number. The limit and history must both be writable.", $USER_DIALOG_OK)
				endif
				FillDeletionHistoryList($list, $ids)
				SetDeletionHistoryColumns($dialog, $list, $ratio)
				$last_selection = -2
			case $clear
				if UserDialog("Clear deletion history?", "Permanently remove every deletion record from:" & $MSG_LF & DeletionHistoryFile() & $MSG_LF & _
					"Those records will no longer be available for Undo. Your active definitions are unaffected.", $USER_DIALOG_YES_NO) = 1 then
					local $rows = DeletionHistoryRows(), $changes[], $remove[]
					for $i = 1 to $rows[0][0]
						$remove[$rows[$i][0]] = true
					next
					if not SaveIniSectionChanges($DELETION_HISTORY_SECTION, $changes, $remove, default, DeletionHistoryFile()) then _
						UserDialog("Deletion history", "The history file could not be updated.", $USER_DIALOG_OK)
					FillDeletionHistoryList($list, $ids)
					SetDeletionHistoryColumns($dialog, $list, $ratio)
					$last_selection = -2
				endif
		endswitch
		Sleep(10)
	wend
	if $configeditor_open and $menu_undo_hotkeys then CheckDeletionHistoryStatus($DELETION_HISTORY_HOTKEY, $menu_undo_hotkeys)
	local $close_frame = WinGetPos($dialog)
	local $close_area = WinGetClientSize($dialog)
	if IsArray($close_frame) and IsArray($close_area) then
		local $spot_save[4] = [$close_frame[0], $close_frame[1], $close_area[0], $close_area[1]]
		DialogSavePos("Deletion history", $spot_save, $ini_path, $my_name)
	endif
	UnregisterSized($dialog)
	UnregisterMinMax($dialog)
	$deletion_history_dialog = 0
	$deletion_history_list = 0
	$deletion_history_ratio = 1
	GUIDelete($dialog)
	if $GUI_configeditor then WinActivate($GUI_configeditor)
	AutoItSetOption("GUIOnEventMode", $old_events)
	AutoItSetOption("GUICoordMode", $old_coords)
	DialogHooksResume($restart_hooks)
endfunc
