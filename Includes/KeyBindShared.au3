#include-once
global const $keybind_shared_version = "1.11.33"

; Verifies what a definition marker captures before that marker is chosen.
; Takes HTML and markers; optional one-based selection bounds must fit inside
; the capture when sel_from is nonzero. Returns [from, stop] as one-based
; positions with stop exclusive, or an empty string for a failed capture or
; an out-of-range selection. Only DefineSpan() failures propagate @error and
; @extended. Reads no globals, writes nothing; marker derivation calls this.
func LocateDefineSpan($html, $start_marker, $end_marker="", $sel_from=0, $sel_to=0)
	local $span = DefineSpan($html, $start_marker, $end_marker)
	if @error then return SetError(@error, @extended, "")
	if $sel_from and ($sel_from < $span[0] or $sel_to > $span[1]) then return ""
	return $span
endfunc



; Counts a marker's occurrences in the raw page.
; Used to prove a derived marker is unique before anything is saved.
;
func CountMarker($html, $marker)
	local $count = 0
	local $at = 1
	while true
		$at = StringInStr($html, $marker, 0, 1, $at)
		if not $at then exitloop
		$count += 1
		if $count > 1 then exitloop
		$at += 1
	wend
	return $count
endfunc



; Chooses definition markers whose actual capture contains the selection.
; Takes HTML and one-based selection bounds, with the end exclusive; ignores
; selected leading/trailing whitespace. Tries preceding unique IDs, then
; classes, then the nearest literal opening tag. Candidates whose capture
; excludes either selection edge are skipped. Repeated class/tag markers are
; accepted only when their first capture contains the selected text. Returns
; true with start/finish filled, or false with a reason in why. An empty finish
; means the selection reaches the capture's natural text end. Reads no globals
; and writes no settings; desktop and browser selectors share this calculation
; and the runtime DefineSpan() extraction rules.
;
func DeriveDefineMarkers($html, $sel_from, $sel_to, byref $start, byref $finish, byref $why)
	$start = ""
	$finish = ""
	local $selected_source = StringMid($html, $sel_from, $sel_to-$sel_from)
	local $selected_text = StringStripWS($selected_source, $STR_STRIPLEADING)
	$sel_from += StringLen($selected_source)-StringLen($selected_text)
	$sel_to = $sel_from+StringLen(StringStripWS($selected_text, $STR_STRIPTRAILING))
	if $sel_from >= $sel_to then
		$why = "Select the definition text first."
		return false
	endif
	local $probe = $sel_from
	local $occ, $found, $at, $val_from, $val_to, $value, $class, $space_at, $tag_open, $tag_end, $literal, $tail, $tail_end, $candidate_span
	while true
		$occ = 1
		$found = 0
		while true
			$at = StringInStr($html, 'id="', 0, $occ, 1)
			if not $at or $at >= $probe then exitloop
			$found = $at
			$occ += 1
		wend
		if not $found then exitloop
		$probe = $found
		$val_from = $found+4
		$val_to = StringInStr($html, '"', 0, 1, $val_from)
		if not $val_to then exitloop
		$value = StringMid($html, $val_from, $val_to-$val_from)
		if $value = "" or StringRegExp($value, '[\r\n]') then continueloop
		if CountMarker($html, 'id="' & $value & '"') = 1 or CountMarker($html, "id='" & $value & "'") = 1 then
			$candidate_span = LocateDefineSpan($html, $value, "", $sel_from, $sel_to)
			if IsArray($candidate_span) then
				$start = $value
				exitloop
			endif
		endif
	wend
	if not $start then
		$probe = $sel_from
		while true
			$occ = 1
			$found = 0
			while true
				$at = StringInStr($html, 'class="', 0, $occ, 1)
				if not $at or $at >= $probe then exitloop
				$found = $at
				$occ += 1
			wend
			if not $found then exitloop
			$probe = $found
			$val_from = $found+7
			$val_to = StringInStr($html, '"', 0, 1, $val_from)
			if not $val_to then exitloop
			$class = StringMid($html, $val_from, $val_to-$val_from)
			$class = StringStripWS($class, $STR_STRIP_ENDS)
			$space_at = StringInStr($class, " ")
			if $space_at then $class = StringLeft($class, $space_at-1)
			if $class = "" or StringRegExp($class, '[\r\n]') then continueloop
			$candidate_span = LocateDefineSpan($html, $class, "", $sel_from, $sel_to)
			if IsArray($candidate_span) then
				$start = $class
				exitloop
			endif
		wend
	endif
	if not $start then
		$occ = 1
		$tag_open = 0
		while true
			$at = StringInStr($html, "<", 0, $occ, 1)
			if not $at or $at >= $sel_from then exitloop
			$tag_open = $at
			$occ += 1
		wend
		if $tag_open then
			$tag_end = StringInStr($html, ">", 0, 1, $tag_open)
			if $tag_end and $tag_end-$tag_open < 120 then
				$literal = StringReplace(StringReplace(StringMid($html, $tag_open, $tag_end-$tag_open+1), @CRLF, ""), @LF, "")
				$candidate_span = LocateDefineSpan($html, $literal, "", $sel_from, $sel_to)
				if IsArray($candidate_span) then $start = $literal
			endif
		endif
	endif
	if not $start then
		$why = "No available start marker captures this selection. Select text within a single definition."
		return false
	endif
	local $own_span = LocateDefineSpan($html, $start)
	if @error or not IsArray($own_span) or $sel_from < $own_span[0] or $sel_to > $own_span[1] then
		$why = "The selection end matches nothing inside the capture. Move the end onto definition text."
		return false
	endif
	local $own_from = $own_span[0]
	local $own_stop = $own_span[1]
	if $sel_to >= $own_stop then return true
	local $remain_text = StringMid($html, $sel_to, $own_stop-$sel_to)
	; Only tags or whitespace left in the capture means the selection runs to the natural end.
	if not StringStripWS(StringRegExpReplace($remain_text, "</?[^>]*?>", ""), $STR_STRIP_ENDS) then return true
	$tail = $remain_text
	if StringLen($tail) > 80 then $tail = StringLeft($tail, 80)
	$tail = StringStripWS($tail, $STR_STRIP_ENDS)
	if StringLeft($tail, 1) = "<" then
		$tail_end = StringInStr($tail, ">")
		if $tail_end then $tail = StringLeft($tail, $tail_end)
	endif
	if not $tail then
		$why = "Nothing readable sits at your selection end. Move the end onto definition text."
		return false
	endif
	if not StringInStr(StringMid($html, $own_from, $own_stop-$own_from), $tail) then
		$why = "The selection end matches nothing inside the capture. Move the end onto definition text."
		return false
	endif
	$finish = $tail
	return true
endfunc





; Converts a color preference or chooser result to numeric RGB for drawing.
; Native numbers are returned unchanged. Six-digit text, optionally
; prefixed with #, is HTML RGB hex, including digit-only values and leading
; zeroes. Other text uses Number(),
; accepting AutoIt 0x-prefixed RGB and decimal integer strings. Reads no
; globals, writes nothing and returns zero for text Number() cannot convert.
; Preference loading and Config Editor color selection call this.
func ParseColorValue($value)
	if IsNumber($value) then return $value
	$value = StringStripWS($value, $STR_STRIP_ENDS)
	if StringRegExp($value, "(?i)^#?[0-9a-f]{6}$") then return Dec(StringRight($value, 6))
	return Number($value)
endfunc


; KeyBind's temp folder, created on demand.
; All KeyBind's transient files go inside here, not loose in @TempDir.
;
func KeyBindTempDir()
	local $temp_dir = @TempDir & "\KeyBind"
	if not FileExists($temp_dir) then DirCreate($temp_dir)
	return $temp_dir
endfunc


; Return one INI value without a section-size limit. The file, section, key and
; fallback match IniRead(); the first matching value is returned, with one pair
; of outer quotes removed. Missing keys return the fallback. Reads serve from
; a per-change cache, so edits made outside KeyBind are still visible.
func KeyBindIniRead($file, $section, $key, $default)
	return KeyBindIniReadCore($file, $section, $key, $default, "value")
endfunc



; Return every key and value in the first matching section, including repeated
; keys. The file and section match IniReadSection(); the result has the same
; two-column array shape, or 0 with @error set for an empty or missing section.
func KeyBindIniReadSection($file, $section)
	return KeyBindIniReadCore($file, $section, "", 0, "section")
endfunc



; Return section names in file order, including repeats. The file path matches
; IniReadSectionNames(); the result has the same one-column array shape, or 0
; with @error set when no section exists.
func KeyBindIniReadSectionNames($file)
	return KeyBindIniReadCore($file, "", "", 0, "names")
endfunc



; Parse one INI file for the three KeyBind readers. The mode selects a value,
; a section or section names; the other inputs match that reader's arguments.
; Physical lines without key=value are ignored, and literal backslash-n text
; stays intact. Results and missing-section errors match the selected reader.
;
; Lookup cache for those reads. One row per file plus section and mode: the
; path, the mode plus section, and the parsed rows. Active only while the
; config dialog builds ($ini_cache_active): hits skip the file read and the
; full parse, so the hundreds of build reads parse once instead of once per
; call. Nothing writes the ini mid-build and the flag clears when the window
; shows, so every later read parses fresh and outside edits stay visible
; exactly as before. Full cache resets instead of growing. The flag itself
; is declared in cel.au3, first in every include order; the array itself
; sits with the host globals in KeyBind.au3, ahead of both includes, so
; the editor build can reset its count.
global const $INI_CACHE_MAX = 12
func KeyBindIniReadCore($file, $section, $key, $default, $mode)
	local $cache_key = $mode & ":" & $section
	local $rows
	if $ini_cache_active then
		local $slot = IniCacheFind($file, $cache_key)
		if $slot then $rows = $ini_cache[$slot][2]
	endif
	if not IsArray($rows) then
		$rows = IniParseSection($file, $section, $mode)
		if @error then
			if $mode = "value" then return SetError(1, 0, $default)
			return SetError(1, 0, 0)
		endif
		if $ini_cache_active then IniCacheStore($file, $cache_key, $rows)
	endif
	if $mode = "names" then return $rows
	if $mode = "section" then return $rows
	for $i = 1 to $rows[0][0]
		if $rows[$i][0] = $key then
			return IniUnquoteValue($rows[$i][1])
		endif
	next
	return $default
endfunc



; Finds cached rows for one file plus section and mode. The key goes in, and
; the cache slot comes back, or 0 on any miss. Only called while the cache
; is active.
func IniCacheFind($file, $cache_key)
	for $i = 1 to $ini_cache[0][0]
		if $ini_cache[$i][0] = $file and $ini_cache[$i][1] = $cache_key then return $i
	next
	return 0
endfunc



; Stores one parsed section under its file plus section and mode. Resets the
; whole cache when full instead of growing without bound.
func IniCacheStore($file, $cache_key, $rows)
	if $ini_cache[0][0] >= $INI_CACHE_MAX then $ini_cache[0][0] = 0
	$ini_cache[0][0] += 1
	if UBound($ini_cache, 1) <= $ini_cache[0][0] then redim $ini_cache[$ini_cache[0][0]+1][3]
	$ini_cache[$ini_cache[0][0]][0] = $file
	$ini_cache[$ini_cache[0][0]][1] = $cache_key
	$ini_cache[$ini_cache[0][0]][2] = $rows
endfunc



; True when a stripped ini line opens a section, with the name in $name.
; Bracketed lines containing "=" are values, never sections. Used by both
; ini parsers so section recognition lives in one place.
;
func IniSectionHeader($line, byref $name)
	$name = ""
	if StringLeft($line, 1) <> "[" or StringRight($line, 1) <> "]" or StringInStr($line, "=") then return false
	$name = StringMid($line, 2, StringLen($line)-2)
	return true
endfunc


; Split a stripped ini line at its first "=". The key and value go out
; stripped, true comes back; lines without "=" or with it first are no
; pairs and return false. Used by both ini parsers so key/value parsing
; lives in one place.
;
func IniSplitKeyValue($line, byref $key, byref $value)
	$key = ""
	$value = ""
	local $separator = StringInStr($line, "=")
	if $separator < 2 then return false
	$key = StringStripWS(StringLeft($line, $separator-1), $STR_STRIP_ENDS)
	$value = StringStripWS(StringMid($line, $separator+1), $STR_STRIP_ENDS)
	return true
endfunc


; Matches INI value reads by removing one pair of surrounding double quotes.
; Takes stored text and returns its inner text when both ends are quoted,
; otherwise returns the original text. Reads no globals and writes nothing.
; The single-value reader, snapshot reader and Options change tracker share
; this conversion so direct snapshot rows retain the same quote semantics.
func IniUnquoteValue($value)
	if StringLen($value) >= 2 and StringLeft($value, 1) = '"' and StringRight($value, 1) = '"' then return StringMid($value, 2, StringLen($value)-2)
	return $value
endfunc


; Parses one ini section (or the section-names list) in a single file pass.
; Powers the lookup cache: the file, section and mode go in, and rows in
; IniReadSection shape (or names in IniReadSectionNames shape) come back.
; Only the first of repeated sections counts. @error set when the file
; cannot be read or nothing was found.
func IniParseSection($file, $section, $mode)
	local $content = FileRead($file)
	if @error then return SetError(1, 0, 0)
	$content = StringReplace(StringReplace($content, @CRLF, @LF), @CR, @LF)
	local $lines = StringSplit($content, @LF, $STR_ENTIRESPLIT)
	local $names[64]
	local $rows[64][2]
	local $count = 0
	local $found = false
	for $i = 1 to $lines[0]
		local $line = StringStripWS($lines[$i], $STR_STRIP_ENDS)
		if $line = "" or StringLeft($line, 1) = ";" then continueloop
		local $name = ""
		if IniSectionHeader($line, $name) then
			if $mode = "names" then
				$count += 1
				if $count >= UBound($names) then redim $names[UBound($names)*2]
				$names[$count] = $name
			elseif $found then
				exitloop
			elseif $name = $section then
				$found = true
			endif
			continueloop
		endif
		if not $found or $mode = "names" then continueloop
		local $entry_key = ""
		local $entry_value = ""
		if not IniSplitKeyValue($line, $entry_key, $entry_value) then continueloop
		$count += 1
		if $count >= UBound($rows) then redim $rows[UBound($rows)*2][2]
		$rows[$count][0] = $entry_key
		$rows[$count][1] = $entry_value
	next
	if $count = 0 then return SetError(2, 0, 0)
	if $mode = "names" then
		$names[0] = $count
		redim $names[$count+1]
		return $names
	endif
	$rows[0][0] = $count
	redim $rows[$count+1][2]
	return $rows
endfunc



; Read several INI sections in one file pass, for dialogs that only need
; a few sections. The file path and a counted list of section names go
; in; a lookup cache comes back with one entry per wanted section found,
; each entry carrying that section's rows in IniReadSection shape.
; Sections the file lacks stay out of the cache, and only the first of
; any repeated sections counts. Name matches ignore case, values keep
; any outer quotes, and only ";" starts a comment. A failed file read
; returns an empty section array with @error 1; other results use @error 0.
func KeyBindIniReadWantedSections($file, byref $wanted)
	local $cache[64][2]
	$cache[0][0] = 0
	if not IsArray($wanted) or $wanted[0] < 1 then
		redim $cache[1][2]
		return $cache
	endif
	local $content = FileRead($file)
	if @error then
		redim $cache[1][2]
		return SetError(1, 0, $cache)
	endif
	$content = StringReplace(StringReplace($content, @CRLF, @LF), @CR, @LF)
	local $lines = StringSplit($content, @LF, $STR_ENTIRESPLIT)
	local $slot = 0
	local $work[64][2]
	local $work_count = 0
	for $i = 1 to $lines[0]
		local $line = StringStripWS($lines[$i], $STR_STRIP_ENDS)
		if $line = "" or StringLeft($line, 1) = ";" then continueloop
		local $current = ""
		if IniSectionHeader($line, $current) then
			if $slot and $work_count then
				$work[0][0] = $work_count
				redim $work[$work_count+1][2]
				$cache[$slot][1] = $work
				redim $work[64][2]
				$work_count = 0
			endif
			$slot = 0
			for $wanted_index = 1 to $wanted[0]
				if $current = $wanted[$wanted_index] then
					local $already = false
					for $cache_index = 1 to $cache[0][0]
						if $cache[$cache_index][0] = $current then
							$already = true
							exitloop
						endif
					next
					if not $already then
						$cache[0][0] += 1
						if $cache[0][0]+1 >= UBound($cache) then redim $cache[UBound($cache)*2][2]
						$cache[$cache[0][0]][0] = $current
						$slot = $cache[0][0]
					endif
					exitloop
				endif
			next
			continueloop
		endif
		if not $slot then continueloop
		local $pair_key = ""
		local $pair_value = ""
		if not IniSplitKeyValue($line, $pair_key, $pair_value) then continueloop
		$work_count += 1
		if $work_count+1 >= UBound($work) then redim $work[UBound($work)*2][2]
		$work[$work_count][0] = $pair_key
		$work[$work_count][1] = $pair_value
	next
	if $slot and $work_count then
		$work[0][0] = $work_count
		redim $work[$work_count+1][2]
		$cache[$slot][1] = $work
	endif
	redim $cache[$cache[0][0]+1][2]
	return $cache
endfunc



; Takes an ini section array, and an (empty) array to fill with a simple list of
; commands. These lists will be used (sometimes combined) to create command
; drop-downs. When a user selects an item from the drop-down, the item, *and*
; a helpful example string are placed into the task input.
;
func CreateCommandsGroup(byref $ini_array, byref $command_array)

	debug("", @ScriptLineNumber, 3)
	debug("CreateCommandsGroup()", @ScriptLineNumber, 3)

	if not IsArray($ini_array) then
		MsgBox($MB_ICONWARNING, "KeyBind Error!", "Your Strings.ini is corrupted. This is a fatal error." & _
								"Please delete the Strings.ini from your data directory.", 30)
		debug("@Error: Strings.ini is corrupted.", @ScriptLineNumber, 1);debug
		exit(42)
	endif

	for $i = 1 to $ini_array[0][0]
		ArrayAdd($command_array, $ini_array[$i][0], true)
	next

	InsertionSort($command_array)
	debugPrintArray($command_array, "$command_array:", @ScriptLineNumber, 4);debug
endfunc



; Collapse an IniReadSection array to first-wins rows, dropping subsequent 
; matching keys. Used wherever displaying one row per HotKey is required.
func DedupeIniSection($section_data)
	local $deduped[1][2] = [[0]]
	if not IsArray($section_data) then return $deduped
	for $i = 1 to $section_data[0][0]
		local $found = false
		for $j = 1 to $deduped[0][0]
			if $deduped[$j][0] = $section_data[$i][0] then
				$found = true
				exitloop
			endif
		next
		if $found then continueloop
		$deduped[0][0] += 1
		redim $deduped[$deduped[0][0]+1][2]
		$deduped[$deduped[0][0]][0] = $section_data[$i][0]
		$deduped[$deduped[0][0]][1] = $section_data[$i][1]
	next
	return $deduped
endfunc



; Collect some key's duplicate. Returns a counted array, empty when the key is
; unique. Used to flag duplicate HotKeys and the cleanup menu item's name.
func GetDuplicateHotKeyTasks($section_data, $trigger)
	local $shadows[1] = [0]
	if not IsArray($section_data) then return $shadows
	local $seen = false
	for $i = 1 to $section_data[0][0]
		if $section_data[$i][0] <> $trigger then continueloop
		if not $seen then
			$seen = true
			continueloop
		endif
		$shadows[0] += 1
		redim $shadows[$shadows[0]+1]
		$shadows[$shadows[0]] = $section_data[$i][1]
	next
	return $shadows
endfunc




; Rename any stored HotKeys into canonical (^!+#) modifier order, so a Win
; (#) modifier never leads the hotkey unless it is the /only/ modifier. Runs on
; every HotKey refresh; conflicting targets are left alone. Returns the number
; of HotKeys renamed.
func RepairUnnormalisedHotKeys($target_ini)

	local $renamed = 0
	local $sections = KeyBindIniReadSectionNames($target_ini)
	if not IsArray($sections) then return 0

	for $section_index = 1 to $sections[0]
		if InArray($ignore_sections, $sections[$section_index]) then continueloop
		local $section_data = KeyBindIniReadSection($target_ini, $sections[$section_index])
		if not IsArray($section_data) then continueloop

		for $key_index = 1 to $section_data[0][0]
			if TriggerDisabled($section_data[$key_index][0]) then continueloop
			local $canonical = NormaliseHotKeyModifiers($section_data[$key_index][0])
			if $canonical <> $section_data[$key_index][0] and _
				KeyBindIniRead($target_ini, $sections[$section_index], $canonical, "@@kb-missing@@") = "@@kb-missing@@" then
				IniDelete($target_ini, $sections[$section_index], $section_data[$key_index][0])
				IniWrite($target_ini, $sections[$section_index], $canonical, $section_data[$key_index][1])
				$renamed += 1
			endif
		next
	next

	return $renamed
endfunc





; Enables a HotKey only when its key is available, or disables a live entry.
; Reads ini_path, my_name and GUI_configeditor; takes a section and raw key.
; Returns the new key after an in-place rewrite and binding refresh, or ""
; after a conflict or write failure. Checks enabled HotKeys and reserved
; Windows keys only when enabling a HotKey. Trigger sections retain their
; own duplicate check. The task and its position under comments are kept.
; The Config Editor and ShowHotKeys context menus call this.
;
func ToggleTriggerEnabled($ini_section, $raw_key)
	local $new_key = StripDisabledMarker($raw_key)
	local $disable = false
	if $new_key = $raw_key then
		$new_key = AddDisabledMarker($raw_key)
		$disable = true
	endif
	if not $disable and $ini_section <> $WINTRIGGERS_SECTION and $ini_section <> $EVENTTRIGGERS_SECTION and $ini_section <> $CLIPBOARDTRIGGERS_SECTION then
		local $conflict = GetHotKeyConflict($new_key, $ini_section, $raw_key)
		if IsArray($conflict) then
			UserDialog($my_name, "Cannot enable this HotKey: it conflicts with " & $conflict[0] & ":" & @LF & $conflict[1], $USER_DIALOG_OK)
			return ""
		endif
		local $reserved_warning = GetWindowsReservedWarning($new_key)
		if $reserved_warning <> "" then
			UserDialog($my_name, "Cannot enable this HotKey: it conflicts with Windows built-in: " & $reserved_warning, $USER_DIALOG_OK)
			return ""
		endif
	endif
	if KeyBindIniRead($ini_path, $ini_section, $new_key, "@@kb-missing@@") <> "@@kb-missing@@" then
		UserDialog($my_name, "The twin entry already exists." & @LF & "Rename or delete it first.", $USER_DIALOG_OK)
		return ""
	endif
	if not SetHotKeyDisabledInPlace($ini_section, $raw_key, $disable, true) then return ""
	if $ini_section = $WINTRIGGERS_SECTION then
		ReloadWindowTriggers()
	elseif $ini_section = $EVENTTRIGGERS_SECTION or $ini_section = $CLIPBOARDTRIGGERS_SECTION then
		InvalidateSystemTriggerUsage()
	else
		ApplyHotKeyBindingChange($ini_section, $raw_key, $new_key)
	endif
	return $new_key
endfunc




; Strip the leading marker switches off a Window Trigger, returning all three
; as forced trigger, Exact Match and timings; the markers come off the string
; itself, which arrives byref.
;
func StripWinTrigger(byref $wintrigger_string)

	local $return_array[3]
	; 0 = Forced Trigger
	; 1 = Exact Match
	; 2 = Timings
	
	; Either switch order parses identically, so hand edits keep working.
	while StringLeft($wintrigger_string, 1) = "*" or StringLeft($wintrigger_string, 1) = "|"
		if StringLeft($wintrigger_string, 1) = "*" then
			CLT($wintrigger_string, "*")
			$return_array[0] = true
		endif

		if StringLeft($wintrigger_string, 1) = "|" then
			CLT($wintrigger_string, "|")
			$return_array[1] = true
		endif
	wend

	$return_array[2] = GetWindowTimings($wintrigger_string)

	return $return_array
endfunc




; Map()
;
; Translate user's friendly names into raw catcher strings, and back. e.g.
;
;	ini:
;
; 		Explorer=<CLASS:CabinetWClass>
; 		Media Player Classic=<Class:MediaPlayerClassicW>
; 		Thunderbird=<CLASS:MozillaWindowClass>
;
;	Function Normal:
;
;		Explorer					=>	<CLASS:CabinetWClass>
;		FullScreenLaptop			=>	<X:-6;Y:-6;W:1378;H:780>
;
;	Function Reverse:
;
;		<CLASS:CabinetWClass> 		=>	Explorer
;		<X:-6;Y:-6;W:1378;H:780>	=>	FullScreenLaptop
;
func Map($name, $reverse=false, $wintrigger=false)

	debug("", @ScriptLineNumber, 4);debug
	debug("Map(" & $name & "," & $reverse  & "," & $wintrigger & ")", @ScriptLineNumber, 3)

	local $flag = 0
	local $alt_flag = 1

	if $reverse then
		$flag = 1
		$alt_flag = 0
	endif

	local $original_name = $name
	local $add_force = false
	local $exact_match = false
	local $timing = ""

	if $name = $ALL_APPS_PRETTY then return $ALL_APPS
	if $reverse and $name = $ALL_APPS then return $ALL_APPS_PRETTY

	if $wintrigger then
		; Either switch order parses identically, so hand edits keep working.
		while StringLeft($name, 1) = "*" or StringLeft($name, 1) = "|"
			if StringLeft($name, 1) = "*" then
				CLT($name, "*")
				$add_force = true
			endif

			if StringLeft($name, 1) = "|" then
				CLT($name, "|")
				$exact_match = true
			endif
		wend

		$timing = GetWindowTimings($name)
	endif

	if not IsArray($app_mappings) then return SetError(1, 0, $original_name)
	debug("$name: =>" & $name & "<=", @ScriptLineNumber, 2);debug

	for $i = 1 to $app_mappings[0][0]
		if $app_mappings[$i][$flag] = $name then
			local $pre = ""

			if $wintrigger then
				if $add_force then $pre = "*"
				if $exact_match then $pre &= "|"
				if $timing then $timing = "|" & $timing
			endif

			debug("Returning: =>" & $app_mappings[$i][$alt_flag] & "<=", @ScriptLineNumber, 3);debug
			return $pre & $app_mappings[$i][$alt_flag] & $timing
		endif
	next

	debug("Returning (original): =>" & $name & "<=", @ScriptLineNumber, 3);debug
	return $original_name
endfunc




; Reloads the window-title mappings from Strings.ini into the global map.
; Used before scope matching so edits apply.
;
func UpdateMappings()
	debug("", @ScriptLineNumber, 3)
	debug("UpdateMappings()", @ScriptLineNumber, 3)
	$app_mappings = KeyBindIniReadSection($strings_ini, $TITLE_MAPPINGS_SECTION)
	debugPrintArray($app_mappings, "$app_mappings:", @ScriptLineNumber, 3);debug
endfunc




; Separates a trailing Window trigger grace duration from its catcher. Takes the
; catcher by reference and reads no globals. Removes only a final pipe followed
; by integer s/m/h/d duration and returns that duration, or returns an empty
; string without changing the catcher. Used by trigger parsing, mappings and the
; catcher chooser; duration length is unrestricted.
func GetWindowTimings(byref $window_title)
	local $timing = StringRegExp($window_title, "(?i)\|([0-9]+[smhd])$", $STR_REGEXPARRAYMATCH)
	if not IsArray($timing) then return ""
	$window_title = StringTrimRight($window_title, StringLen($timing[0])+1)
	return $timing[0]
endfunc




; Fix [CLASS:*] property container braces.
; So you can access classes.
; Needs to be transformed for WinActive() to work correctly.
;
func SwitchClassBraces(byref $class_props, $reverse=false)
	; I wonder if switches are faster than if/then/else/endif.
	; They are certainly more readable.
	switch $reverse
		case false
			if StringLeft($class_props, 1) == "<" then
				$class_props = StringReplace($class_props, "<", "[", 1, 2)
				$class_props = StringReplace($class_props, ">", "]", 1, 2)
			endif

		case true
			if StringLeft($class_props, 1) == "[" then
				$class_props = StringReplace($class_props, "[", "<", 1, 2)
				$class_props = StringReplace($class_props, "]", ">", 1, 2)
			endif
	endswitch
endfunc






func ______________________________S_SENTINELS()
endfunc


; Sentinel name and key helpers. One key set per Sentinel lives in the
; [Sentinels] section; a Sentinel called X exists if any sentinel_X_ key
; exists. $SENTINELS_SECTION et al are declared in KeyBind.au3.
;


; Make a string safe to use as a Sentinel name (letters, numbers, _ and -).
;
func CleanSentinelName($string)
	$string = StringReplace($string, " ", "_")
	$string = StringRegExpReplace($string, "[^A-Za-z0-9_-]", "_")
	$string = StringRegExpReplace($string, "_+", "_")
	$string = StringStripWS($string, $STR_STRIP_ENDS)
	while StringLeft($string, 1) = "_" or StringLeft($string, 1) = "-"
		$string = StringTrimLeft($string, 1)
	wend
	while StringRight($string, 1) = "_" or StringRight($string, 1) = "-"
		$string = StringTrimRight($string, 1)
	wend
	return $string
endfunc


; Build one Sentinel's settings key.
;
func SentinelKey($name, $field)
	return "sentinel_" & $name & "_" & $field
endfunc


; Return a File Sentinel's shared Task when its link is set, or its own Task
; when the link is empty. The individual Task is never overwritten by a linked
; task, which is stored in case it later gets un-linked.
;
func EffectiveSentinelFileTask($name)
	local $link = $sentinel_linked_tasks[$name]
	if $link <> "" then return $linked_sentinel_tasks[$link]
	return $sentinel_file_tasks[$name]
endfunc


func SentinelEnabledKey($name)
	return $SENTINEL_KEY_PREFIX & $name & $SENTINEL_ENABLED_SUFFIX
endfunc


; One folder, one Sentinel: compare folders case-insensitively with
; tokens resolved (no trailing slash).
;
func SentinelFolderKey($folder)
	local $key = StringLower(DeTokenizeString(FixPathSlashes($folder)))
	while StringRight($key, 1) = "\"
		$key = StringTrimRight($key, 1)
	wend
	return $key
endfunc


; Name of the Sentinel already watching this folder, or blank.
; Pass a name to ignore it. Pass true to count only enabled Sentinels,
; so disabled ones can share a folder as alternate setups.
;
func SentinelFolderOwner($folder, $ignore_name="", $only_active=false)
	local $wanted = SentinelFolderKey($folder)
	if $wanted = "" then return ""
	for $i = 1 to $sentinel_names[0]
		local $candidate = $sentinel_names[$i]
		if $candidate = $ignore_name then continueloop
		if MapExists($sentinel_kinds, $candidate) and $sentinel_kinds[$candidate] = $SENTINEL_KIND_FILE then continueloop
		if not MapExists($sentinel_folders, $candidate) then continueloop
		if SentinelFolderKey($sentinel_folders[$candidate]) <> $wanted then continueloop
		if $only_active and not SentinelIsActive($candidate) then continueloop
		return $candidate
	next
	return ""
endfunc


; Check that a Sentinel target exists and matches its selected kind.
; Returns false for an empty path or a target of the other kind.
;
func SentinelPathValid($path, $kind)
	$path = DeTokenizeString(FixPathSlashes($path))
	if $path = "" or not FileExists($path) then return false
	return IsDir($path) = ($kind = $SENTINEL_KIND_FOLDER)
endfunc



; Split a file Sentinel value into individual paths. Takes the raw stored
; or typed list; pipes separate entries because pipes are illegal in
; Windows file names. Returns a [0]-counted array of stripped, non-empty
; entries with case-insensitive duplicates removed. Reads nothing and
; never detokenizes, so tokenized entries survive the round trip.
func SentinelFileList($joined)
	local $files[1] = [0]
	if $joined = "" then return $files
	local $parts = StringSplit($joined, "|")
	for $i = 1 to $parts[0]
		local $entry = StringStripWS($parts[$i], $STR_STRIP_ENDS)
		if $entry = "" then continueloop
		local $known = false
		for $j = 1 to $files[0]
			if StringLower($files[$j]) = StringLower($entry) then
				$known = true
				exitloop
			endif
		next
		if $known then continueloop
		$files[0] += 1
		if $files[0] >= UBound($files) then redim $files[$files[0] + 8]
		$files[$files[0]] = $entry
	next
	return $files
endfunc


; Join file list entries into one pipe-separated value. Takes a
; [0]-counted array as returned by SentinelFileList() or StringSplit().
; Returns the joined string, or blank when nothing usable is in it.
func SentinelJoinFileList($files)
	local $joined = ""
	if not IsArray($files) then return ""
	for $i = 1 to $files[0]
		if $files[$i] = "" then continueloop
		if $joined <> "" then $joined &= "|"
		$joined &= $files[$i]
	next
	return $joined
endfunc


; Append one file to a pipe-separated list. Takes the existing list in
; any tokenized state plus one raw path; compares canonical forms, so
; tokenized, drive-letter and UNC spellings of the same file match.
; Returns the detokenized joined list unchanged when the path is blank
; or already listed, otherwise with the stripped path appended. Callers
; tokenize for display when their input shows tokens.
func SentinelAppendFile($joined, $path)
	local $entry = StringStripWS($path, $STR_STRIP_ENDS)
	if $entry = "" then return $joined
	local $files = SentinelFileList(DeTokenizeString($joined))
	local $entry_key = SentinelCanonicalPath($entry)
	for $i = 1 to $files[0]
		if SentinelCanonicalPath($files[$i]) = $entry_key then return $joined
	next
	if $files[0] = 0 then return $entry
	return SentinelJoinFileList($files) & "|" & $entry
endfunc


; Append dropped paths to a File Sentinel list. Takes the current list
; plus a [0]-counted array of dropped paths; each valid new file joins
; once and listed files count as dupes. Returns the joined list.
; Sets added when any file joined, dupes to the repeat count and
; bad_drop to the first rejected path. Reads the disk for existence
; checks; reads no ini and writes nothing.
func SentinelAppendDropList($baseline, $drops, byref $added, byref $dupes, byref $bad_drop)
	local $appended = $baseline
	$added = false
	$dupes = 0
	$bad_drop = ""
	if not IsArray($drops) then return $appended
	for $drop_i = 1 to $drops[0]
		if not SentinelPathValid($drops[$drop_i], $SENTINEL_KIND_FILE) then
			if $bad_drop = "" then $bad_drop = $drops[$drop_i]
			continueloop
		endif
		local $before_append = $appended
		$appended = SentinelAppendFile($appended, $drops[$drop_i])
		if $appended <> $before_append then
			$added = true
		else
			$dupes += 1
		endif
	next
	return $appended
endfunc


; Canonical form of one file path for comparison. Takes any path text;
; detokenizes, expands mapped drives, unifies slashes and resolves 8.3
; short names when the file exists. Returns the lowercase result, or the
; lowered input when nothing resolves. Reads no ini.
func SentinelCanonicalPath($path)
	if StringInStr($path, "://") then return StringLower($path)
	local $clean = StringReplace($path, "/", "\")
	$clean = DeTokenizeString(FixPathSlashes($clean))
	local $long = FileGetLongName($clean)
	if not @error and $long <> "" then $clean = $long
	return StringLower($clean)
endfunc


; Check every file in a Sentinel list. Takes the raw stored or typed
; list; each non-empty entry must pass SentinelPathValid() for the file
; kind. Returns true with at least one valid entry, false for a blank
; list or any invalid entry. Reads no ini.
func SentinelFileListValid($joined)
	local $files = SentinelFileList($joined)
	if $files[0] = 0 then return false
	for $i = 1 to $files[0]
		if not SentinelPathValid($files[$i], $SENTINEL_KIND_FILE) then return false
	next
	return true
endfunc


; Display-safe form of a stored file list. Takes a detokenized list;
; returns blank only when an entry exists on disk with the wrong kind,
; otherwise the list unchanged. Missing files are waiting Sentinels
; and always display. Reads no ini.
func SentinelDisplayFileList($joined)
	if $joined = "" or SentinelFileListValid($joined) then return $joined
	local $files = SentinelFileList($joined)
	for $i = 1 to $files[0]
		if FileExists(DeTokenizeString($files[$i])) and not SentinelPathValid($files[$i], $SENTINEL_KIND_FILE) then return ""
	next
	return $joined
endfunc


; Read one Sentinel's per-file email markers. Markers share the file
; list positions as a pipe-joined ini value. Returns a [0]-counted array
; that may be shorter than the file list; missing positions count as
; blank. Reads the ini once.
func SentinelFileMarkers($name)
	local $raw = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "email_marker"), "")
	if $raw = "" then
		local $empty[1] = [0]
		return $empty
	endif
	return StringSplit($raw, "|")
endfunc


; Save one Sentinel file's email marker. Takes the Sentinel name, the
; 1-based file position and the new marker; shorter marker lists are
; extended with blanks. Returns the atomic writer's Boolean result.
func SentinelSaveFileMarker($name, $index, $marker)
	if $index < 1 then return false
	local $markers = SentinelFileMarkers($name)
	while $markers[0] < $index
		$markers[0] += 1
		if $markers[0] >= UBound($markers) then redim $markers[$markers[0] + 4]
		$markers[$markers[0]] = ""
	wend
	$markers[$index] = $marker
	local $changes[]
	$changes[SentinelKey($name, "email_marker")] = _ArrayToString($markers, "|", 1, $markers[0])
	return SaveIniSectionChanges($SENTINELS_SECTION, $changes)
endfunc


; Ensure per-file Sentinel state maps exist. Takes the Sentinel name;
; each map holds one entry per watched file path, so no sizing is ever
; needed and entries stay aligned across list edits. Stale maps are
; dropped wholesale on target change by StopSentinelFileWatcher().
; Called on every poll pass. Reads the runtime maps only.
func SentinelInitFileStates($name)
	if not MapExists($sentinel_file_states, $name) then
		local $empty_states[]
		$sentinel_file_states[$name] = $empty_states
	endif
	if not MapExists($sentinel_file_candidates, $name) then
		local $empty_candidates[]
		$sentinel_file_candidates[$name] = $empty_candidates
	endif
	if not MapExists($sentinel_file_candidate_timers, $name) then
		local $empty_timers[]
		$sentinel_file_candidate_timers[$name] = $empty_timers
	endif
endfunc


; Whether this Sentinel is enabled, from memory with an ini fallback.
;
func SentinelIsActive($name)
	if MapExists($sentinel_enabled, $name) then return $sentinel_enabled[$name] = $ON
	return IniReadCheckBoxValue($ini_path, $SENTINELS_SECTION, SentinelEnabledKey($name), $OFF) = $ON
endfunc


; Each Sentinel has its own set of keys like so: sentinel_NAME_field.
; Returns the NAME, or blank when the key is not a valid Sentinel key.
;
func SentinelNameFromKey($key, $all_keys)
	local $key_lower = StringLower($key)
	if StringLeft($key_lower, $SENTINEL_KEY_PREFIX_LEN) <> $SENTINEL_KEY_PREFIX then return ""
	local $rest = StringTrimLeft($key, $SENTINEL_KEY_PREFIX_LEN)
	local $rest_lower = StringLower($rest)
	local $mid = ""
	local $fixed[16] = ["_linked_task", "_file_task", "_email_marker", "_email", "_scan", "_match", "_enabled", "_folder", "_mask", _
		"_rate", "_ignore", "_types", "_current_type", "_kind", "_file", "_task"]

	for $f = 0 to UBound($fixed)-1
		if StringLen($rest_lower) > StringLen($fixed[$f]) and _
				StringRight($rest_lower, StringLen($fixed[$f])) = $fixed[$f] then
			$mid = StringTrimRight($rest, StringLen($fixed[$f]))
			exitloop
		endif
	next

	if not $mid then
		local $pos = StringInStr($rest_lower, "_task_", 0, -1)
		if $pos > 1 then $mid = StringLeft($rest, $pos-1)
	endif

	if not $mid then return ""
	$mid = CleanSentinelName($mid)
	if not $mid then return ""
	if not StringInStr($all_keys, @LF & StringLower($SENTINEL_KEY_PREFIX & $mid & $SENTINEL_ENABLED_SUFFIX) & @LF) then return ""
	return $mid
endfunc


; One-time load repair for "twin" Sentinels created by outside edits, in other
; words, two Sentinels share the same name. To prevent KeyBind reading them as 
; one single Sentinel and using only the *latest* values. Second and subsequent
; Sentinels are renamed to _X (numeric) and loading continues as normal.
;
func DedupeSentinelNames()

	local $file_data = FileRead($ini_path)
	if @error then return false
	local $encoding = FileGetEncoding($ini_path)
	if @error then $encoding = $FO_UTF8_NOBOM
	local $lines = StringSplit($file_data, @LF, $STR_ENTIRESPLIT)
	local $in_section = false
	local $known[]
	local $remapped[]
	local $renamed = false
	local $prefix_len = StringLen($SENTINEL_KEY_PREFIX)
	local $fixed[16] = ["_linked_task", "_file_task", "_email_marker", "_email", "_scan", "_match", "_enabled", "_folder", "_mask", _
		"_rate", "_ignore", "_types", "_current_type", "_kind", "_file", "_task"]

	for $line_index = 1 to $lines[0]
		local $line = StringStripWS($lines[$line_index], $STR_STRIP_ENDS)

		if StringLeft($line, 1) = "[" then
			$in_section = StringLower($line) = "[sentinels]"
			continueloop
		endif

		if not $in_section then continueloop
		if $line = "" or StringLeft($line, 1) = ";" then continueloop
		local $equals_pos = StringInStr($lines[$line_index], "=")
		if $equals_pos <= 1 then continueloop
		local $key_part = StringStripWS(StringLeft($lines[$line_index], $equals_pos-1), $STR_STRIP_ENDS)
		local $key_lower = StringLower($key_part)
		if StringLeft($key_lower, $prefix_len) <> StringLower($SENTINEL_KEY_PREFIX) then continueloop

		local $rest = StringMid($key_part, $prefix_len+1)
		local $rest_lower = StringLower($rest)
		local $raw_name = ""
		for $f = 0 to UBound($fixed)-1
			if StringLen($rest_lower) > StringLen($fixed[$f]) and _
					StringRight($rest_lower, StringLen($fixed[$f])) = $fixed[$f] then
				$raw_name = StringLeft($rest, StringLen($rest)-StringLen($fixed[$f]))
				exitloop
			endif
		next
		if not $raw_name then
			local $task_pos = StringInStr($rest_lower, "_task_", 0, -1)
			if $task_pos > 1 then $raw_name = StringLeft($rest, $task_pos-1)
		endif
		if not $raw_name then continueloop

		local $lowered = StringLower($raw_name)
		if not MapExists($known, $lowered) then
			$known[$lowered] = $raw_name
			continueloop
		endif
		if $known[$lowered] == $raw_name then continueloop

		if not MapExists($remapped, $lowered) then
			local $base = $known[$lowered]
			local $next = 2
			while MapExists($known, StringLower($base & "_" & $next))
				$next += 1
			wend
			$remapped[$lowered] = $base & "_" & $next
			$known[StringLower($base & "_" & $next)] = $base & "_" & $next
		endif

		local $final = $remapped[$lowered]
		$lines[$line_index] = StringLeft($key_part, $prefix_len) & $final & _
			StringMid($key_part, $prefix_len+StringLen($raw_name)+1) & StringMid($lines[$line_index], $equals_pos)
		$renamed = true
	next

	if not $renamed then return false

	$file_data = $lines[1]

	for $line_index = 2 to $lines[0]
		$file_data &= @LF & $lines[$line_index]
	next

	local $file_handle = FileOpen($ini_path, BitOr($FO_OVERWRITE, $encoding))
	if $file_handle = -1 then return false
	local $written = FileWrite($file_handle, $file_data)
	FileClose($file_handle)
	return $written <> 0
endfunc





; Discover Sentinels by listing the [Sentinels] section.
; Any sentinel_X_ key means a Sentinel called X exists. "default" sorts first.
;
func GetSentinelNames()

	debug("", @ScriptLineNumber, 3)
	debug("GetSentinelNames()", @ScriptLineNumber, 3)

	redim $sentinel_names[1]
	$sentinel_names[0] = 0
	local $has_default = false
	local $others[1] = [0]

	local $section = KeyBindIniReadSection($ini_path, $SENTINELS_SECTION)

	if IsArray($section) then
		local $all_keys = ""
		for $i = 1 to $section[0][0]
			$all_keys &= @LF & StringLower($section[$i][0]) & @LF
		next

		for $i = 1 to $section[0][0]
			local $found = SentinelNameFromKey($section[$i][0], $all_keys)
			if not $found then continueLoop
			if $found = $DEFAULT_SENTINEL then
				$has_default = true
			elseif not InArray($others, $found) then
				ArrayAdd($others, $found, true)
			endif
		next
	endif

	if $others[0] > 1 then InsertionSort($others)

	if $has_default then ArrayAdd($sentinel_names, $DEFAULT_SENTINEL, true)

	for $i = 1 to $others[0]
		ArrayAdd($sentinel_names, $others[$i], true)
	next

	debugPrintArray($sentinel_names, "$sentinel_names:", @ScriptLineNumber, 3);debug
endfunc


; Commits one KeyBind INI replacement while preserving the existing caller
; interface. Takes original/replacement text and encoding; reads ini_path and
; delegates validation, atomic replacement and cache invalidation to
; CommitIniStages(). Returns true on success or false/error 1 on failure, with
; @extended counting failed rollback files.
func CommitKeyBindIni($original, $result, $encoding)
	local $stage[]
	$stage["path"] = $ini_path
	$stage["original"] = $original
	$stage["result"] = $result
	$stage["encoding"] = $encoding
	local $stages[2] = [1, $stage]
	local $saved = CommitIniStages($stages)
	return SetError(@error, @extended, $saved)
endfunc

; Saves related settings as one verified INI replacement. Takes a section,
; change/removal/rename maps and optional file path; an empty path uses ini_path.
; Uses StageIniSectionChanges() followed by CommitIniStages(). Returns true on
; success, false on malformed input or file failure. Preserves key order,
; indentation, comments and encoding; empty values reset settings without
; deleting ordered keys.
func SaveIniSectionChanges($section, $changes, $remove=default, $rename=default, $file_path="")
	local $stage = StageIniSectionChanges($section, $changes, $remove, $rename, $file_path)
	if not IsMap($stage) then return false
	local $stages[2] = [1, $stage]
	local $saved = CommitIniStages($stages)
	return SetError(@error, @extended, $saved)
endfunc

; Provides a disabled Folder Sentinel definition for creation without writing
; intermediate settings. Takes its cleaned name; reads sentinel_default_mask and
; existing Sentinel defaults. Returns a key/value map with the same defaults
; used by the editor. Callers overlay supplied values and commit the complete
; definition.
func SentinelDefaultValues($name)
	local $changes[]
	$changes[SentinelEnabledKey($name)] = "false"
	$changes[SentinelKey($name, "folder")] = ""
	$changes[SentinelKey($name, "kind")] = $SENTINEL_KIND_FOLDER
	$changes[SentinelKey($name, "task")] = "Ignore()"
	$changes[SentinelKey($name, "linked_task")] = ""
	$changes[SentinelKey($name, "email")] = "off"
	$changes[SentinelKey($name, "scan")] = $SENTINEL_EMAIL_DEFAULT_SCAN
	$changes[SentinelKey($name, "match")] = ""
	$changes[SentinelKey($name, "email_marker")] = ""
	$changes[SentinelKey($name, "mask")] = $sentinel_default_mask
	$changes[SentinelKey($name, "rate")] = $SENTINEL_DEFAULT_RATE & "s"
	$changes[SentinelKey($name, "ignore")] = $SENTINEL_DEFAULT_IGNORE
	$changes[SentinelKey($name, "types")] = $DEFAULT_SENTINEL_TYPE
	$changes[SentinelKey($name, $DEFAULT_SENTINEL_TYPE)] = $sentinel_default_mask
	$changes[SentinelKey($name, "task_" & $DEFAULT_SENTINEL_TYPE)] = ""
	$changes[SentinelKey($name, "current_type")] = $DEFAULT_SENTINEL_TYPE
	return $changes
endfunc

; Selects one Sentinel definition without consuming another name that begins
; with the same prefix. Takes its canonical name; reads ini_path and
; sentinel_names. Returns a key/value map for keys whose longest matching
; Sentinel-name prefix belongs to that name. Rename and deletion include custom
; groups, backups and pause settings.
func SentinelOwnedKeys($name)
	local $owned[], $section = KeyBindIniReadSection($ini_path, $SENTINELS_SECTION)
	if not IsArray($section) then return $owned
	local $prefix = StringLower(SentinelKey($name, ""))
	for $i = 1 to $section[0][0]
		local $key = StringLower($section[$i][0])
		if StringLeft($key, StringLen($prefix)) <> $prefix then continueloop
		local $owner = $name
		for $j = 1 to $sentinel_names[0]
			local $other = $sentinel_names[$j]
			if StringLen($other) <= StringLen($owner) then continueloop
			local $other_prefix = StringLower(SentinelKey($other, ""))
			if StringLeft($key, StringLen($other_prefix)) = $other_prefix then $owner = $other
		next
		if $owner = $name then $owned[$section[$i][0]] = $section[$i][1]
	next
	return $owned
endfunc

; Stages task changes together with the existing previous-task backup and pause
; resets. Takes a Sentinel name, task field, new task and output changes map;
; reads ini_path and sentinel_linked_tasks. A linked file_task updates its
; shared task while preserving the individual task. Folder task fields clear
; their saved pauses through empty values. Returns no value and writes no file
; or runtime maps.
func SentinelTaskChanges($name, $field, $task, byref $changes)
	local $key = SentinelKey($name, $field)
	if $field = "file_task" and $sentinel_linked_tasks[$name] <> "" then $key = $sentinel_linked_tasks[$name]
	local $saved = KeyBindIniRead($ini_path, $SENTINELS_SECTION, $key, "")
	if not ($saved == $task) then
		$changes[$key & "_backup"] = $saved
		$changes[$key] = $task
	endif
	if $field = "file_task" then return
	local $group = ""
	if StringLeft($field, 5) = "task_" then $group = StringTrimLeft($field, 5)
	local $owned = SentinelOwnedKeys($name)
	local $prefix = StringLower(SentinelKey($name, "pause_"))
	for $key in MapKeys($owned)
		if StringLeft(StringLower($key), StringLen($prefix)) <> $prefix then continueloop
		local $tail = StringTrimLeft($key, StringLen($prefix))
		if $group <> "" and not StringRegExp($tail, "(?i)^(?:(?:reason|detail|file|target)_)?" & $group & "$") then continueloop
		$changes[$key] = ""
	next
endfunc

; Stages removal of an unused shared task after membership changes. Takes a
; shared task key, a pending changes map and an optional deleted Sentinel name;
; reads sentinel_names and sentinel_linked_tasks. Counts projected members,
; clears a final member link and the shared task/backup when fewer than two
; remain. Returns no value and writes only to the pending map.
func CleanLinkedSentinelChanges($link, byref $changes, $removed="")
	if $link = "" then return
	local $count = 0, $last = ""
	for $i = 1 to $sentinel_names[0]
		local $name = $sentinel_names[$i]
		if $name = $removed then continueloop
		local $key = SentinelKey($name, "linked_task"), $value = $sentinel_linked_tasks[$name]
		if MapExists($changes, $key) then $value = $changes[$key]
		if $value <> $link then continueloop
		$count += 1
		$last = $name
	next
	if $count > 1 then return
	if $count = 1 then $changes[SentinelKey($last, "linked_task")] = ""
	$changes[$link] = ""
	$changes[$link & "_backup"] = ""
endfunc


; Provides complete programmatic Sentinel configuration without dialogs or a
; KeyBind restart. Takes an action, cleaned Sentinel name and settings; task=
; consumes the remaining text. Reads existing Sentinel preferences and runtime
; maps. Mutations return true; get returns the requested value; report returns
; its HTML path. Report starts Server and opens the browser; either
; startup or launch failure returns false with @error 5.
; Failure returns
; false with @error 1 for invalid or incomplete input, 2 for missing or occupied
; targets, 3 for conflicts or required groups, and 4 for failed persistence.
; Invalid input also records its field name in $sentinel_rejected_field for
; the KeyBind server's messages; other failures leave it empty. Validates and
; stages complete changes before one atomic write; runtime state updates only
; after success.
func SentinelControl($command)
	local $parts
	$sentinel_rejected_field = ""
	if IsArray($command) then
		$parts = $command
	else
		TrimCommandLine($command, true)
		$parts = SplitTriggerControlParameters($command)
		if not IsArray($parts) then return SetError($SENTINEL_CONTROL_INVALID, 0, false)
	endif
	local $action = StringLower(StringStripWS($parts[1], $STR_STRIP_ENDS))
	if $action = "report" then
		if $parts[0] > 2 then return SetError($SENTINEL_CONTROL_INVALID, 0, false)
		local $report_name = ""
		if $parts[0] = 2 then
			$report_name = CleanSentinelName($parts[2])
			if $report_name = "" or StringRegExp($parts[2], "[\r\n]") then return SetError($SENTINEL_CONTROL_INVALID, 0, false)
		endif
		local $report_path = ReportSentinels($report_name)
		return SetError(@error, @extended, $report_path)
	endif
	if $parts[0] < 2 then return SetError($SENTINEL_CONTROL_INVALID, 0, false)
	if not StringRegExp($action, "^(new|edit|enable|disable|toggle|delete|get|newgroup|editgroup|deletegroup|link|unlink)$") then return SetError($SENTINEL_CONTROL_INVALID, 0, false)
	local $name = CleanSentinelName($parts[2])
	if $name = "" or StringRegExp($parts[2], "[\r\n]") then return SetError($SENTINEL_CONTROL_INVALID, 0, false)
	local $fields[]
	for $i = 3 to $parts[0]
		local $equals = StringInStr($parts[$i], "=")
		if $equals < 2 then return SetError($SENTINEL_CONTROL_INVALID, 0, false)
		local $key = StringLower(StringStripWS(StringLeft($parts[$i], $equals-1), $STR_STRIP_ENDS))
		if not StringRegExp($key, "^(kind|file|folder|rate|ignore|mask|enabled|name|email|scan|match|task|group|extensions|field|with)$") or MapExists($fields, $key) then _
			return SetError($SENTINEL_CONTROL_INVALID, 0, false)
		$fields[$key] = StringMid($parts[$i], $equals+1)
		if $key = "task" then
			for $j = $i+1 to $parts[0]
				$fields[$key] &= "|" & $parts[$j]
			next
			exitloop
		endif
	next
	local $allowed = ""
	switch $action
		case "new", "edit"
			$allowed = "kind|file|folder|rate|ignore|mask|enabled|name|email|scan|match|task"
		case "get"
			$allowed = "field|group"
		case "newgroup", "editgroup"
			$allowed = "group|name|extensions|task"
		case "deletegroup"
			$allowed = "group"
		case "link"
			$allowed = "with"
	endswitch
	for $field in MapKeys($fields)
		if not StringRegExp($field, "^(" & $allowed & ")$") or StringRegExp($fields[$field], "[\r\n]") then return SetError($SENTINEL_CONTROL_INVALID, 0, false)
	next
	GetSentinelNames()
	local $index = InArray($sentinel_names, $name), $exists = $index > 0
	if $exists then $name = $sentinel_names[$index]
	if $action = "get" then
		local $value = GetSentinelControlValue($name, $exists, $fields)
		return SetError(@error, @extended, $value)
	endif
	if $action = "new" and $exists then return SetError($SENTINEL_CONTROL_TARGET, 0, false)
	if $action = "new" and MapExists($fields, "name") then return SetError($SENTINEL_CONTROL_INVALID, 0, false)
	if not $exists and $action <> "new" and $action <> "edit" then return SetError($SENTINEL_CONTROL_TARGET, 0, false)
	if $exists then LoadSentinel($name)
	local $changes[], $remove[], $rename[], $new_name = $name, $restart = false
	if $action = "newgroup" or $action = "editgroup" or $action = "deletegroup" then
		if not SentinelGroupChanges($action, $name, $fields, $changes, $remove, $rename) then return SetError(@error, 0, false)
	elseif $action = "link" or $action = "unlink" then
		if $sentinel_kinds[$name] <> $SENTINEL_KIND_FILE then return SetError($SENTINEL_CONTROL_INVALID, 0, false)
		local $selected[], $task = EffectiveSentinelFileTask($name), $join_link = ""
		if $action = "link" then
			if not MapExists($fields, "with") then return SetError($SENTINEL_CONTROL_INVALID, 0, false)
			local $other = CleanSentinelName($fields["with"]), $other_index = InArray($sentinel_names, $other)
			if not $other_index or $other = $name then return SetError($SENTINEL_CONTROL_TARGET, 0, false)
			$other = $sentinel_names[$other_index]
			LoadSentinel($other)
			if $sentinel_kinds[$other] <> $SENTINEL_KIND_FILE then return SetError($SENTINEL_CONTROL_INVALID, 0, false)
			local $source_link = $sentinel_linked_tasks[$name], $other_link = $sentinel_linked_tasks[$other]
			if $source_link <> "" and $other_link <> "" and $source_link <> $other_link then return SetError($SENTINEL_CONTROL_CONFLICT, 0, false)
			if $source_link <> "" then $selected = LinkedSentinelTaskMembers($name, $source_link)
			if $source_link = "" and $other_link <> "" then
				$join_link = $other_link
				$selected = LinkedSentinelTaskMembers($name, $other_link)
				$task = EffectiveSentinelFileTask($other)
			endif
			$selected[$other] = true
		elseif $sentinel_linked_tasks[$name] = "" then
			return SetError(0, 0, true)
		endif
		$changes = LinkedSentinelTaskChanges($name, $selected, $task, $join_link, true)
		if not IsMap($changes) then return SetError($SENTINEL_CONTROL_CONFLICT, 0, false)
	elseif $action = "delete" then
		local $owned = SentinelOwnedKeys($name)
		for $key in MapKeys($owned)
			$remove[$key] = true
		next
		CleanLinkedSentinelChanges($sentinel_linked_tasks[$name], $changes, $name)
		if $current_sentinel = $name then
			$changes[$SENTINEL_CURRENT_KEY] = ""
			for $i = 1 to $sentinel_names[0]
				if $sentinel_names[$i] <> $name then
					$changes[$SENTINEL_CURRENT_KEY] = $sentinel_names[$i]
					exitloop
				endif
			next
		endif
		if $sentinel_names[0] = 1 then $changes[$SENTINEL_MASTER_KEY] = "false"
		$restart = true
	else
		local $kind = $SENTINEL_KIND_FOLDER
		if $exists then $kind = $sentinel_kinds[$name]
		if MapExists($fields, "kind") then
			if $fields["kind"] <> $SENTINEL_KIND_FOLDER and $fields["kind"] <> $SENTINEL_KIND_FILE then
				$sentinel_rejected_field = "kind"
				return SetError($SENTINEL_CONTROL_INVALID, 0, false)
			endif
			$kind = $fields["kind"] = $SENTINEL_KIND_FILE ? $SENTINEL_KIND_FILE : $SENTINEL_KIND_FOLDER
		endif
		local $email = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "email"), "off")
		local $email_scan = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "scan"), $SENTINEL_EMAIL_DEFAULT_SCAN)
		local $email_match = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "match"), "")
		if MapExists($fields, "email") then
			local $email_state = ParseCommandBool($fields["email"])
			if $email_state = $STATE_INVALID or $fields["email"] = "" then
				$sentinel_rejected_field = "email"
				return SetError($SENTINEL_CONTROL_INVALID, 0, false)
			endif
			$email = $email_state = $ON ? "on" : "off"
		endif
		if MapExists($fields, "scan") then $email_scan = $fields["scan"]
		if MapExists($fields, "match") then $email_match = $fields["match"]
		if not SentinelEmailScanBytes($email_scan) then
			$sentinel_rejected_field = "scan"
			return SetError($SENTINEL_CONTROL_INVALID, 0, false)
		endif
		if $email_match <> "" then
			StringRegExp("", $email_match)
			if @error = 2 then
				$sentinel_rejected_field = "match"
				return SetError($SENTINEL_CONTROL_INVALID, 0, false)
			endif
		endif
		if $email_match = "" or $kind <> $SENTINEL_KIND_FILE then $email = "off"
		local $path_field = $kind = $SENTINEL_KIND_FILE ? "file" : "folder"
		local $task_field = $kind = $SENTINEL_KIND_FILE ? "file_task" : "task"
		local $path = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, $path_field), "")
		if MapExists($fields, $path_field) then $path = StringStripWS($fields[$path_field], $STR_STRIP_ENDS)
		if not $exists then
			if not MapExists($fields, $path_field) or $path = "" or not MapExists($fields, "task") or StringStripWS($fields["task"], $STR_STRIP_ENDS) = "" then return SetError($SENTINEL_CONTROL_INVALID, 0, false)
			$changes = SentinelDefaultValues($name)
		endif
		local $enabled = $exists ? SentinelIsActive($name) : ($kind = $SENTINEL_KIND_FILE ? SentinelFileListValid($path) : SentinelPathValid($path, $kind))
		if MapExists($fields, "enabled") then
			local $state = ParseCommandBool($fields["enabled"])
			if $fields["enabled"] = "" or $state = $STATE_INVALID then
				$sentinel_rejected_field = "enabled"
				return SetError($SENTINEL_CONTROL_INVALID, 0, false)
			endif
			$enabled = $state = $ON
		endif
		if $action = "enable" then $enabled = true
		if $action = "disable" then $enabled = false
		if $action = "toggle" then $enabled = not $enabled
		if MapExists($fields, "name") then
			$new_name = CleanSentinelName($fields["name"])
			if $new_name = "" then
				$sentinel_rejected_field = "name"
				return SetError($SENTINEL_CONTROL_INVALID, 0, false)
			endif
			if $new_name <> $name and InArray($sentinel_names, $new_name) then return SetError($SENTINEL_CONTROL_TARGET, 0, false)
		endif
		for $field in MapKeys($fields)
			switch $field
				case "file", "folder"
					local $target_kind = $field = "file" ? $SENTINEL_KIND_FILE : $SENTINEL_KIND_FOLDER
					local $target = StringStripWS($fields[$field], $STR_STRIP_ENDS)
					if $field = "file" then
						if not SentinelFileListValid($target) then
							$sentinel_rejected_field = $field
							return SetError($SENTINEL_CONTROL_INVALID, 0, false)
						endif
						$target = SentinelJoinFileList(SentinelFileList($target))
					elseif not SentinelPathValid($target, $target_kind) then
						$sentinel_rejected_field = $field
						return SetError($SENTINEL_CONTROL_INVALID, 0, false)
					endif
					$changes[SentinelKey($name, $field)] = TokenizeString($target)
				case "rate"
					if not StringRegExp($fields[$field], "(?i)^\d+(?:\.\d+)?(?:ms|s|m|h|d)?$") then
						$sentinel_rejected_field = $field
						return SetError($SENTINEL_CONTROL_INVALID, 0, false)
					endif
					local $rate = Number($fields[$field])
					if StringRegExp($fields[$field], "(?i)[a-z]$") then $rate = UserTimeToUnitTime($fields[$field], "s")
					if $rate < $SENTINEL_MIN_RATE then
						$sentinel_rejected_field = $field
						return SetError($SENTINEL_CONTROL_INVALID, 0, false)
					endif
					$changes[SentinelKey($name, "rate")] = $rate & "s"
				case "ignore", "mask"
					if $field = "mask" and StringStripWS($fields[$field], $STR_STRIP_ENDS) = "" then
						$sentinel_rejected_field = $field
						return SetError($SENTINEL_CONTROL_INVALID, 0, false)
					endif
					$changes[SentinelKey($name, $field)] = $fields[$field]
				case "task"
					if $exists then
						SentinelTaskChanges($name, $task_field, $fields[$field], $changes)
					else
						$changes[SentinelKey($name, $task_field)] = $fields[$field]
					endif
			endswitch
		next
		if $exists and $kind <> $sentinel_kinds[$name] then
			local $switch_task = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, $task_field), "")
			if $kind = $SENTINEL_KIND_FILE then $switch_task = EffectiveSentinelFileTask($name)
			if MapExists($fields, "task") then $switch_task = $fields["task"]
			if $path = "" or StringStripWS($switch_task, $STR_STRIP_ENDS) = "" then return SetError($SENTINEL_CONTROL_INVALID, 0, false)
		endif
		if $path = "" and $enabled then return SetError($SENTINEL_CONTROL_INVALID, 0, false)
		if $kind = $SENTINEL_KIND_FILE and $path <> "" and not SentinelFileListValid($path) and SentinelDisplayFileList($path) = "" then return SetError($SENTINEL_CONTROL_INVALID, 0, false)
		if $kind <> $SENTINEL_KIND_FILE and $path <> "" and FileExists(DeTokenizeString($path)) and not SentinelPathValid($path, $kind) then return SetError($SENTINEL_CONTROL_INVALID, 0, false)
		if $enabled and $kind = $SENTINEL_KIND_FOLDER and SentinelFolderOwner($path, $name, true) <> "" then return SetError($SENTINEL_CONTROL_CONFLICT, 0, false)
		if $exists and $kind <> $sentinel_kinds[$name] and $kind = $SENTINEL_KIND_FOLDER then
			$changes[SentinelKey($name, "linked_task")] = ""
			CleanLinkedSentinelChanges($sentinel_linked_tasks[$name], $changes)
		endif
		$changes[SentinelKey($name, "email")] = $email
		$changes[SentinelKey($name, "scan")] = $email_scan
		$changes[SentinelKey($name, "match")] = '"' & $email_match & '"'
		if (MapExists($fields, $path_field) and $path <> KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, $path_field), "")) or _
			(not ($email_match == KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "match"), ""))) then $changes[SentinelKey($name, "email_marker")] = ""
		$changes[SentinelKey($name, "kind")] = $kind
		$changes[SentinelEnabledKey($name)] = $enabled ? "true" : "false"
		if not $exists then $changes[SentinelKey($name, "rate")] = MapExists($fields, "rate") ? $changes[SentinelKey($name, "rate")] : $SENTINEL_DEFAULT_RATE & "s"
		if $enabled and ($action = "enable" or $action = "toggle" or MapExists($fields, "enabled")) then $changes[$SENTINEL_MASTER_KEY] = "true"
		if $new_name <> $name then
			local $old_values = SentinelOwnedKeys($name), $prefix = SentinelKey($name, "")
			for $key in MapKeys($old_values)
				$rename[$key] = SentinelKey($new_name, StringTrimLeft($key, StringLen($prefix)))
			next
			local $renamed[]
			for $key in MapKeys($changes)
				local $new_key = $key
				if StringLeft($key, StringLen($prefix)) = $prefix then $new_key = SentinelKey($new_name, StringTrimLeft($key, StringLen($prefix)))
				$renamed[$new_key] = $changes[$key]
			next
			$changes = $renamed
			if $current_sentinel = $name then $changes[$SENTINEL_CURRENT_KEY] = $new_name
		endif
		$restart = not $exists or $new_name <> $name or $kind <> $sentinel_kinds[$name] or not $enabled
		if MapExists($fields, $path_field) or MapExists($fields, "email") or MapExists($fields, "scan") or MapExists($fields, "match") then $restart = true
	endif
	if not SaveIniSectionChanges($SENTINELS_SECTION, $changes, $remove, $rename) then return SetError($SENTINEL_CONTROL_WRITE, 0, false)
	ReloadSentinelControlState($name, $new_name, $restart, $action = "delete", $changes)
	NotifySentinelChanged($action, $new_name)
	return SetError(0, 0, true)
endfunc

; Returns a Sentinel setting so tasks can inspect definitions without the
; editor. Takes the canonical name, existence Boolean and parsed settings map;
; reads Sentinel preferences and loads that definition. Returns the selected
; text or Boolean with @error zero, including false for a missing exists query.
; Invalid fields return false/error 1; absent targets or groups return
; false/error 2. task returns the effective shared File task; individual_task
; returns its saved private task.
func GetSentinelControlValue($name, $exists, $fields)
	local $field = "task"
	if MapExists($fields, "field") then $field = StringLower($fields["field"])
	if not StringRegExp($field, "^(exists|enabled|name|kind|file|folder|rate|ignore|mask|email|scan|match|task|individual_task|groups|extensions|linked_task)$") then _
		return SetError($SENTINEL_CONTROL_INVALID, 0, false)
	if $field = "exists" and not MapExists($fields, "group") then return SetError(0, 0, $exists)
	if not $exists then return SetError($SENTINEL_CONTROL_TARGET, 0, false)
	LoadSentinel($name)
	if MapExists($fields, "group") then
		if $sentinel_kinds[$name] <> $SENTINEL_KIND_FOLDER then return SetError($SENTINEL_CONTROL_INVALID, 0, false)
		local $types = $sentinel_type_lists[$name], $index = InArray($types, $fields["group"])
		if not StringRegExp($field, "^(exists|name|task|extensions)$") then return SetError($SENTINEL_CONTROL_INVALID, 0, false)
		if $field = "exists" then return SetError(0, 0, $index > 0)
		if not $index then return SetError($SENTINEL_CONTROL_TARGET, 0, false)
		local $group = $types[$index]
		if $field = "name" then return SetError(0, 0, $group)
		local $key = $field = "task" ? "task_" & $group : $group
		return SetError(0, 0, KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, $key), ""))
	endif
	switch $field
		case "name"
			return SetError(0, 0, $name)
		case "enabled"
			return SetError(0, 0, $sentinel_enabled[$name] = $ON)
		case "task"
			return SetError(0, 0, $sentinel_kinds[$name] = $SENTINEL_KIND_FILE ? EffectiveSentinelFileTask($name) : $sentinel_tasks[$name])
		case "individual_task"
			return SetError(0, 0, $sentinel_file_tasks[$name])
		case "scan"
			return SetError(0, 0, KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "scan"), $SENTINEL_EMAIL_DEFAULT_SCAN))
		case "email"
			return SetError(0, 0, $sentinel_email_enabled[$name] ? "on" : "off")
		case "groups"
			$field = "types"
		case "extensions"
			return SetError($SENTINEL_CONTROL_INVALID, 0, false)
	endswitch
	return SetError(0, 0, KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, $field), ""))
endfunc

; Stages one Folder Sentinel group change without saving a partial group. Takes
; an action, canonical Sentinel name, parsed settings and output
; change/removal/rename maps; reads loaded types, selection and ini_path.
; Returns true after validation, false/error 1 for invalid settings, 2 for
; missing or occupied group names, or 3 when deletion would remove the final
; group. Updates the types list and stages extensions, task backups and
; selection changes.
func SentinelGroupChanges($action, $name, $fields, byref $changes, byref $remove, byref $rename)
	if $sentinel_kinds[$name] <> $SENTINEL_KIND_FOLDER or not MapExists($fields, "group") then
		$sentinel_rejected_field = "group"
		return SetError($SENTINEL_CONTROL_INVALID, 0, false)
	endif
	local $types = $sentinel_type_lists[$name], $group = StringStripWS($fields["group"], $STR_STRIP_ENDS), $index = InArray($types, $group)
	if not StringRegExp($group, "^[A-Za-z0-9_ -]+$") then
		$sentinel_rejected_field = "group"
		return SetError($SENTINEL_CONTROL_INVALID, 0, false)
	endif
	if $action = "newgroup" then
		$group = CleanPrefName($group)
		$index = InArray($types, $group)
	endif
	if $index then $group = $types[$index]
	if ($action = "newgroup" and $index) or ($action <> "newgroup" and not $index) then return SetError($SENTINEL_CONTROL_TARGET, 0, false)
	if $action = "newgroup" and MapExists($fields, "name") then return SetError($SENTINEL_CONTROL_INVALID, 0, false)
	local $new_group = $action = "newgroup" ? CleanPrefName($group) : $group
	if MapExists($fields, "name") then $new_group = CleanPrefName($fields["name"])
	if $new_group = "" or _
		StringRegExp($new_group, "(?i)^(?:kind|file|folder|rate|ignore|mask|enabled|types|current_type|linked_task|file_task|email|scan|match|email_marker|task(?:_.*)?|pause_.*|.*_backup)$") then
		$sentinel_rejected_field = MapExists($fields, "name") ? "name" : "group"
		return SetError($SENTINEL_CONTROL_INVALID, 0, false)
	endif
	if $new_group <> $group and InArray($types, $new_group) then return SetError($SENTINEL_CONTROL_TARGET, 0, false)
	if $action = "newgroup" and not MapExists($fields, "extensions") then
		$sentinel_rejected_field = "extensions"
		return SetError($SENTINEL_CONTROL_INVALID, 0, false)
	endif
	if MapExists($fields, "extensions") then
		local $extensions = StringRegExpReplace($fields["extensions"], "\s*,\s*", ",")
		$extensions = StringStripWS($extensions, $STR_STRIP_ENDS)
		if $extensions = "" or StringRegExp($extensions, "[|=\r\n]") then
		$sentinel_rejected_field = "extensions"
		return SetError($SENTINEL_CONTROL_INVALID, 0, false)
	endif
		$changes[SentinelKey($name, $new_group)] = $extensions
	endif
	if $action = "deletegroup" and $types[0] < 2 then return SetError($SENTINEL_CONTROL_CONFLICT, 0, false)
	local $list = ""
	for $i = 1 to $types[0]
		local $entry = $types[$i]
		if $entry = $group then
			if $action = "deletegroup" then continueloop
			$entry = $new_group
		endif
		if $list <> "" then $list &= ","
		$list &= $entry
	next
	if $action = "newgroup" then $list &= ($list = "" ? "" : ",") & $new_group
	$changes[SentinelKey($name, "types")] = $list
	if $action = "deletegroup" or $new_group <> $group then
		local $pause_fields[5] = ["pause_", "pause_reason_", "pause_detail_", "pause_file_", "pause_target_"]
		for $pause_field in $pause_fields
			$changes[SentinelKey($name, $pause_field & $group)] = ""
		next
		local $keys[3] = [$group, "task_" & $group, "task_" & $group & "_backup"]
		for $key in $keys
			local $old_key = SentinelKey($name, $key)
			if $action = "deletegroup" then
				$remove[$old_key] = true
			else
				$rename[$old_key] = SentinelKey($name, StringReplace($key, $group, $new_group, 1))
			endif
		next
		local $remaining = StringSplit($list, ",")
		if $sentinel_current_types[$name] = $group then $changes[SentinelKey($name, "current_type")] = $action = "deletegroup" ? $remaining[1] : $new_group
	endif
	if MapExists($fields, "task") then SentinelTaskChanges($name, "task_" & $group, $fields["task"], $changes)
	if $new_group <> $group and MapExists($fields, "task") then
		local $suffixes[2] = ["", "_backup"]
		for $suffix in $suffixes
			local $old_task_key = SentinelKey($name, "task_" & $group & $suffix)
			if not MapExists($changes, $old_task_key) then continueloop
			$changes[SentinelKey($name, "task_" & $new_group & $suffix)] = $changes[$old_task_key]
			MapRemove($changes, $old_task_key)
		next
	endif
	if $action = "newgroup" and not MapExists($fields, "task") then $changes[SentinelKey($name, "task_" & $new_group)] = ""
	return SetError(0, 0, true)
endfunc

; Applies a committed Sentinel definition to runtime maps and editor controls.
; Takes old/new names, restart/deletion flags and the saved change map; reads
; ini_path, existing runtime state and server_reports. Retargets single-Sentinel
; report arguments after renames. Restarts only affected watchers, reloads
; affected or linked definitions, records their in-memory revisions and
; refreshes the Sentinel tab, keeping orphaned task edits in memory and Task
; History. Unrelated watcher registrations and timers remain intact. Returns no value
; and does not run any Sentinel task.
func ReloadSentinelControlState($name, $new_name, $restart, $deleted, $changes)
	local $edited_name = $current_sentinel
	local $had_unsaved = SentinelTabHasUnsavedEdits()
	if $restart then
		StopSentinelWatcher($name)
		StopSentinelFileWatcher($name)
	endif
	if $name <> $new_name or $deleted then RetargetSentinelRuntime($name, $deleted ? "" : $new_name)
	if $name <> $new_name and not $deleted then
		for $report_path in MapKeys($server_reports)
			local $sentinel_report = $server_reports[$report_path]
			if $sentinel_report[0] = "ReportSentinels" and $sentinel_report[1] = $name then ServerRegisterReport($report_path, "ReportSentinels", $new_name)
		next
	endif
	GetSentinelNames()
	for $key in MapKeys($changes)
		if not StringRegExp($key, "^linked_task_\d+$") then continueloop
		if $changes[$key] = "" then
			MapRemove($linked_sentinel_tasks, $key)
		else
			$linked_sentinel_tasks[$key] = $changes[$key]
		endif
	next
	for $i = 1 to $sentinel_names[0]
		local $affected = $sentinel_names[$i]
		local $changed = $affected = $new_name
		for $key in MapKeys($changes)
			if StringLeft($key, StringLen(SentinelKey($affected, ""))) = SentinelKey($affected, "") then
				local $owner = $affected
				for $j = 1 to $sentinel_names[0]
					local $candidate = $sentinel_names[$j]
					if StringLen($candidate) <= StringLen($owner) then continueloop
					if StringLeft($key, StringLen(SentinelKey($candidate, ""))) = SentinelKey($candidate, "") then $owner = $candidate
				next
				if $owner = $affected then $changed = true
			endif
			if MapExists($sentinel_linked_tasks, $affected) and $sentinel_linked_tasks[$affected] <> "" and $key = $sentinel_linked_tasks[$affected] then $changed = true
		next
		if not $changed then continueloop
		LoadSentinel($affected)
		GetSentinelTasks($affected)
		$sentinel_change_serial += 1
		$sentinel_revisions[$affected] = $sentinel_change_serial
		for $key in MapKeys($changes)
			local $prefix = SentinelKey($affected, "task")
			if $key = $prefix then
				ClearSentinelRuntimeFailures($affected)
			elseif StringLeft($key, StringLen($prefix)+1) = $prefix & "_" and StringRight($key, 7) <> "_backup" then
				ClearSentinelRuntimeFailures($affected, StringTrimLeft($key, StringLen($prefix)+1))
			endif
			local $pause_prefix = SentinelKey($affected, "pause_")
			if StringLeft($key, StringLen($pause_prefix)) = $pause_prefix and $changes[$key] = "" then
				local $group = StringTrimLeft($key, StringLen($pause_prefix))
				if not StringRegExp($group, "^(reason|detail|file|target)_") then ClearSentinelRuntimeFailures($affected, $group)
			endif
		next
	next
	if MapExists($changes, $SENTINEL_MASTER_KEY) then $do_sentinel = IniReadCheckBoxValue($ini_path, $SENTINELS_SECTION, $SENTINEL_MASTER_KEY, $OFF)
	$current_sentinel = KeyBindIniRead($ini_path, $SENTINELS_SECTION, $SENTINEL_CURRENT_KEY, "")
	if $current_sentinel = "" and $sentinel_names[0] then $current_sentinel = $sentinel_names[1]
	if $tray_toggle_do_sentinel then TrayItemSetState($tray_toggle_do_sentinel, $do_sentinel)
	if $configeditor_open then
		local $keep_edits = $had_unsaved and $current_sentinel = $edited_name and InArray($sentinel_names, $edited_name)
		if $had_unsaved and not $keep_edits then
			$sentinel_orphan_task = GUICtrlRead($input_sentinel_task)
			$sentinel_orphan_type_task = GUICtrlRead($input_sentinel_types_task)
			RecordTaskHistory($sentinel_orphan_task)
			RecordTaskHistory($sentinel_orphan_type_task)
			LoadSentinelTabValues()
		endif
		$tab_refresh_required[$SENTINELS_TAB] = true
		$tab_data_stale[$SENTINELS_TAB] = true
		if $current_tab = $SENTINELS_TAB then
			BuildSentinelsCombo($current_sentinel)
			if InArray($sentinel_names, $current_sentinel) then _
				GUICtrlSetData($butt_sentinel_email, $SENTINEL_EMAIL_DIALOG_TITLE)
			if not $keep_edits then LoadSentinelTabValues()
		endif
	endif
endfunc

; Preserves or removes named Sentinel state after an atomic rename or deletion.
; Takes a runtime map by reference, old/new names and whether keys include a
; group suffix. Empty new names remove matching entries; nonempty names transfer
; values with their suffixes. Reads no globals, writes only the supplied map and
; returns no value.
func RetargetSentinelMap(byref $values, $old_name, $new_name, $grouped=false)
	for $key in MapKeys($values)
		local $suffix = ""
		if $grouped then
			if StringLeft($key, StringLen($old_name)+1) <> $old_name & "|" then continueloop
			$suffix = StringTrimLeft($key, StringLen($old_name))
		elseif $key <> $old_name then
			continueloop
		endif
		if $new_name <> "" then $values[$new_name & $suffix] = $values[$key]
		MapRemove($values, $key)
	next
endfunc

; Transfers all per-Sentinel runtime state after its saved name changes, or
; removes it after deletion. Takes old/new names and updates the existing
; Sentinel maps, including failure groups and watcher state. Watchers must be
; stopped before this call. Empty destination removes state; returns no value.
; Other Sentinel map entries are unchanged.
func RetargetSentinelRuntime($old_name, $new_name="")
	RetargetSentinelMap($sentinel_enabled, $old_name, $new_name)
	RetargetSentinelMap($sentinel_folders, $old_name, $new_name)
	RetargetSentinelMap($sentinel_tasks, $old_name, $new_name)
	RetargetSentinelMap($sentinel_kinds, $old_name, $new_name)
	RetargetSentinelMap($sentinel_files, $old_name, $new_name)
	RetargetSentinelMap($sentinel_file_tasks, $old_name, $new_name)
	RetargetSentinelMap($sentinel_email_enabled, $old_name, $new_name)
	RetargetSentinelMap($sentinel_email_scans, $old_name, $new_name)
	RetargetSentinelMap($sentinel_linked_tasks, $old_name, $new_name)
	RetargetSentinelMap($sentinel_masks, $old_name, $new_name)
	RetargetSentinelMap($sentinel_rates, $old_name, $new_name)
	RetargetSentinelMap($sentinel_ignores, $old_name, $new_name)
	RetargetSentinelMap($sentinel_type_lists, $old_name, $new_name)
	RetargetSentinelMap($sentinel_type_tasks, $old_name, $new_name)
	RetargetSentinelMap($sentinel_ext_groups, $old_name, $new_name)
	RetargetSentinelMap($sentinel_current_types, $old_name, $new_name)
	RetargetSentinelMap($sentinel_fail_retry, $old_name, $new_name)
	RetargetSentinelMap($sentinel_rescan, $old_name, $new_name)
	RetargetSentinelMap($sentinel_revisions, $old_name, $new_name)
	RetargetSentinelMap($sentinel_handles, $old_name, $new_name)
	RetargetSentinelMap($sentinel_watched, $old_name, $new_name)
	RetargetSentinelMap($sentinel_retry, $old_name, $new_name)
	RetargetSentinelMap($sentinel_file_watch_ids, $old_name, $new_name)
	RetargetSentinelMap($sentinel_file_watch_paths, $old_name, $new_name)
	RetargetSentinelMap($sentinel_file_watch_retry, $old_name, $new_name)
	RetargetSentinelMap($sentinel_file_targets, $old_name, $new_name)
	RetargetSentinelMap($sentinel_file_states, $old_name, $new_name)
	RetargetSentinelMap($sentinel_file_candidates, $old_name, $new_name)
	RetargetSentinelMap($sentinel_file_candidate_timers, $old_name, $new_name)
	RetargetSentinelMap($sentinel_file_poll_timers, $old_name, $new_name)
	RetargetSentinelMap($sentinel_fail_counts, $old_name, $new_name, true)
	RetargetSentinelMap($sentinel_fail_targets, $old_name, $new_name, true)
	RetargetSentinelMap($sentinel_disabled_groups, $old_name, $new_name, true)
endfunc

; Allows repaired Sentinel tasks to retry with fresh failure counts. Takes a
; canonical name and optional group; reads and updates failure counts, paused-
; group maps and rescan flags. Empty group resets that Sentinel's groups;
; otherwise only that group is reset. Returns no value and writes no INI
; settings; pause keys were cleared in the committed change map.
func ClearSentinelRuntimeFailures($name, $group="")
	local $prefix = $name & "|"
	if $group <> "" then $prefix &= $group & "|"
	for $key in MapKeys($sentinel_fail_counts)
		if StringLeft($key, StringLen($prefix)) = $prefix then MapRemove($sentinel_fail_counts, $key)
	next
	for $key in MapKeys($sentinel_disabled_groups)
		if ($group = "" and StringLeft($key, StringLen($name)+1) = $name & "|") or $key = $name & "|" & $group then
			MapRemove($sentinel_disabled_groups, $key)
			MapRemove($sentinel_fail_targets, $key)
		endif
	next
	for $key in MapKeys($sentinel_fail_targets)
		if ($group = "" and StringLeft($key, StringLen($name)+1) = $name & "|") or $key = $name & "|" & $group then MapRemove($sentinel_fail_targets, $key)
	next
	$sentinel_fail_retry[$name] = 0
	$sentinel_rescan[$name] = true
endfunc


; Creates the editor's disabled Sentinel defaults in one atomic update. Takes
; the cleaned name, reads Sentinel defaults and ini_path, and returns true when
; the shared writer commits the definition or false for a file failure. Existing
; callers may then configure the disabled definition.
func WriteSentinelDefaults($name)
	return SaveIniSectionChanges($SENTINELS_SECTION, SentinelDefaultValues($name))
endfunc




; The standard extension lists, as a group => extensions map.
;
func StandardSentinelGroups()

	local $groups[]
	$groups["Archives"] = "7z,ace,bz2,gz,rar,sit,tar,tgz,z,zip"
	$groups["Documents"] = "txt,pdf,doc,ppt,pcx,pbm,ppm,webp"
	$groups["Images"] = "jpg,jpeg,jp2,bmp,png,mng,jng,jpm,gif,nef,ps,eps,emf,ecw,raw,webm,tiff,webp,xmp,psd,psb,cr2,crw,dng"
	$groups["Music"] = "aac,aif,ape,fla,flac,m4a,mp2,mp3,mpc,ogg,shn,tta,wav,wma"
	$groups["Videos"] = "3gp,asf,avi,m4v,mkv,mov,mp4,mpe,mpeg,mpg,nsv,ogm,rm,rmvb,wmv,flv"
	$groups["WebDev"] = "ini,php,htm,html,js,css,conf,style,config"
	return $groups
endfunc


; Adds the standard Folder Sentinel groups together, without partial group
; creation. Takes the canonical name; reads existing group defaults. Returns
; true after the atomic settings writer succeeds, otherwise false. Tasks start
; blank and inherit the default task.
func CloneStandardTypeGroups($name)
	return SaveIniSectionChanges($SENTINELS_SECTION, StandardSentinelGroupValues($name))
endfunc


; Creates a Sentinel through one atomic definition write for the existing
; wizard. Takes name, target path, rate, ignore, standard-group choice, task and
; optional per-group maps. The optional final kind defaults to Folder,
; preserving existing callers; File callers use the path/task as the watched
; file and individual task. Reads names and defaults. Returns the cleaned name,
; or false/error 1 for invalid name/kind, 2 for an occupied name, 3 for folder
; ownership conflict, or 4 for incompatible targets/write failure. Missing
; targets create disabled definitions. Optional email, scan and match configure
; File email detection; empty match disables it. Invalid scan or regex returns
; false/error 1 before saving.
func CreateNewSentinel($name, $folder, $rate, $ignore, $with_groups, $task, $type_tasks="", $type_exts="", $kind=$SENTINEL_KIND_FOLDER, _
		$email="off", $scan=$SENTINEL_EMAIL_DEFAULT_SCAN, $match="")

	debug("", @ScriptLineNumber, 2)
	debug("CreateNewSentinel(" & $name & ")", @ScriptLineNumber, 3)

	$name = CleanSentinelName($name)
	if not $name then return SetError(1, 0, false)
	if $kind = $SENTINEL_KIND_FILE and $folder <> "" then $folder = SentinelJoinFileList(SentinelFileList($folder))

	GetSentinelNames()
	if InArray($sentinel_names, $name) then return SetError(2, 0, false)
	if $kind = $SENTINEL_KIND_FILE and $folder <> "" and not SentinelFileListValid($folder) and SentinelDisplayFileList($folder) = "" then return SetError(4, 0, false)
	if $kind <> $SENTINEL_KIND_FILE and $folder <> "" and FileExists(DeTokenizeString($folder)) and not SentinelPathValid($folder, $kind) then return SetError(4, 0, false)
	if $kind = $SENTINEL_KIND_FOLDER and $folder <> "" and SentinelFolderOwner($folder, "", true) <> "" then return SetError(3, 0, false)

	if $kind <> $SENTINEL_KIND_FOLDER and $kind <> $SENTINEL_KIND_FILE then return SetError(1, 0, false)
	if not SentinelEmailScanBytes($scan) then return SetError(1, 0, false)
	if $match <> "" then
		StringRegExp("", $match)
		if @error = 2 then return SetError(1, 0, false)
	endif
	local $changes = SentinelDefaultValues($name)
	$changes[SentinelKey($name, "email")] = $kind = $SENTINEL_KIND_FILE and ParseCommandBool($email) = $ON and $match <> "" ? "on" : "off"
	$changes[SentinelKey($name, "scan")] = $scan
	$changes[SentinelKey($name, "match")] = '"' & $match & '"'
	$changes[SentinelKey($name, "kind")] = $kind
	if $folder then $changes[SentinelKey($name, $kind = $SENTINEL_KIND_FILE ? "file" : "folder")] = TokenizeString($folder)
	if $task or $kind = $SENTINEL_KIND_FILE then $changes[SentinelKey($name, $kind = $SENTINEL_KIND_FILE ? "file_task" : "task")] = $task
	if $rate then $changes[SentinelKey($name, "rate")] = StringRegExp($rate, "^\d+(?:\.\d+)?$") ? $rate & "s" : $rate
	if $ignore then $changes[SentinelKey($name, "ignore")] = $ignore
	if $with_groups then
		local $standard = StandardSentinelGroupValues($name)
		for $key in MapKeys($standard)
			$changes[$key] = $standard[$key]
		next
	endif
	local $group_changes = SaveSentinelDialogGroups($name, $with_groups, $type_tasks, $type_exts, true)
	for $key in MapKeys($group_changes)
		$changes[$key] = $group_changes[$key]
	next
	$changes[SentinelEnabledKey($name)] = ($kind = $SENTINEL_KIND_FILE ? SentinelFileListValid($folder) : SentinelPathValid($folder, $kind)) ? "true" : "false"
	if not SaveIniSectionChanges($SENTINELS_SECTION, $changes) then return SetError($SENTINEL_CONTROL_WRITE, 0, false)

	; Everything is written: pick the new name up so the tab list and the
	; folder watcher see it straight away, with no reload.
	GetSentinelNames()
	LoadSentinel($name)
	GetSentinelTasks($name)
	return $name
endfunc


; Saves or stages group extensions and tasks chosen in the existing setup
; dialog. Takes the Sentinel name, standard-groups choice and optional
; task/extension maps. Reads the existing allowed group defaults; ignores map
; entries outside that selection. stage=true returns the key/value map without
; writing; otherwise returns the atomic writer's Boolean result. Creation uses
; staging to commit the whole definition once.
func SaveSentinelDialogGroups($name, $with_groups, $type_tasks, $type_exts, $stage=false)
	local $changes[]
	local $allowed_names = $DEFAULT_SENTINEL_TYPE
	if $with_groups then $allowed_names &= "," & $STANDARD_SENTINEL_TYPES
	local $allowed = StringSplit($allowed_names, ",")
	if IsMap($type_exts) then
		local $ext_keys = MapKeys($type_exts)
		for $ext_key in $ext_keys
			if InArray($allowed, $ext_key) then $changes[SentinelKey($name, $ext_key)] = $type_exts[$ext_key]
		next
	endif
	if IsMap($type_tasks) then
		local $task_keys = MapKeys($type_tasks)
		for $task_key in $task_keys
			if InArray($allowed, $task_key) then $changes[SentinelKey($name, "task_" & $task_key)] = $type_tasks[$task_key]
		next
	endif
	if $stage then return $changes
	return SaveIniSectionChanges($SENTINELS_SECTION, $changes)
endfunc


; Loads the Sentinel master switch, current Sentinel and every Sentinel's prefs
; from the ini into globals. Used at startup and after Sentinel edits.
;
func GetSentinelPrefs()

	debug("", @ScriptLineNumber, 3)
	debug("GetSentinelPrefs()", @ScriptLineNumber, 3)

	GetSentinelNames()

	; Master switch for all Sentinels.
	$do_sentinel = IniReadCheckBoxValue($ini_path, $SENTINELS_SECTION, $SENTINEL_MASTER_KEY, $OFF)

	; Which Sentinel the config editor shows. Blank with none defined.
	$current_sentinel = KeyBindIniRead($ini_path, $SENTINELS_SECTION, $SENTINEL_CURRENT_KEY, $DEFAULT_SENTINEL)

	if $sentinel_names[0] = 0 then
		$current_sentinel = ""
		IniWrite($ini_path, $SENTINELS_SECTION, $SENTINEL_CURRENT_KEY, "")
		ParkSentinelMaster()
	elseif not InArray($sentinel_names, $current_sentinel) then
		$current_sentinel = $sentinel_names[1]
		IniWrite($ini_path, $SENTINELS_SECTION, $SENTINEL_CURRENT_KEY, $current_sentinel)
	endif

	$ini_sentinel_commands =  KeyBindIniReadSection($strings_ini, "Sentinel Tasks")
	CreateCommandsGroup($ini_sentinel_commands, $sentinel_commands)

	for $i = 1 to $sentinel_names[0]
		LoadSentinel($sentinel_names[$i])
	next

	DisableClashingSentinels()

	; Load them all with ext => task pairs.
	GetSentinelTasks()

	debug("$do_sentinel: =>" & Human($do_sentinel) & "<=", @ScriptLineNumber, 2);debug
	debug("$current_sentinel: =>" & $current_sentinel & "<=", @ScriptLineNumber, 2);debug
	debugPrintArray($sentinel_commands, "$sentinel_commands:", @ScriptLineNumber, 3);debug
endfunc



; One folder, one active Sentinel. After loading, any enabled Sentinel
; sharing its folder with an earlier enabled one is switched off with a
; warning. Disabled Sentinels are left alone, so you can keep alternate
; setups for the same folder and switch between them.
;
func DisableClashingSentinels()
	local $seen[]
	for $i = 1 to $sentinel_names[0]
		local $name = $sentinel_names[$i]
		if not SentinelIsActive($name) then continueloop
		if $sentinel_kinds[$name] = $SENTINEL_KIND_FILE then continueloop
		local $folder = ""
		if MapExists($sentinel_folders, $name) then $folder = $sentinel_folders[$name]
		local $key = SentinelFolderKey($folder)
		if $key = "" then continueloop
		if MapExists($seen, $key) then
			IniWriteCheckBoxValue($ini_path, $SENTINELS_SECTION, SentinelEnabledKey($name), $OFF)
			$sentinel_enabled[$name] = $OFF
			WarnSentinelFolderClash($name, $seen[$key], $folder)
			continueloop
		endif
		$seen[$key] = $name
	next
	return true
endfunc


; Tell the user a Sentinel cannot be enabled because another active
; Sentinel is already watching the same folder.
;
func RefuseSentinelFolderClash($name, $owner, $folder)
	local $busy_buttons[2] = [1, "OK"]
	UserDialog("Sentinel folder in use!", "''" & $name & "'' cannot be enabled: ''" & $owner & "'' is already watching:" & _
			$MSG_LF & $MSG_LF & $folder & $MSG_LF & $MSG_LF & "Disable ''" & $owner & "'' first, or pick a different folder for this Sentinel.", _
			$busy_buttons, default, default, 0, true, false, false, $HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, $ini_path, _
									$my_name, true, false, "shell32.dll", -237, IsHWnd($GUI_configeditor) ? $GUI_configeditor : 0, 1)
	return true
endfunc


; Tell the user a Sentinel lost its folder to an earlier Sentinel.
; This second one has therefore been disabled.
func WarnSentinelFolderClash($name, $owner, $folder)
	local $clash_buttons[2] = [1, "OK"]
	UserDialog("Sentinel folder already being watched", "''" & $name & "'' is watching the same folder as ''" & $owner & "'." & _
			$MSG_LF & $MSG_LF & $folder & $MSG_LF & $MSG_LF & "Only the first Sentinel loads. ''" & $name & "'' has been disabled.", _
			$clash_buttons, default, default, 0, true, false, false, $HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, $ini_path, _
										$my_name, true, false, "shell32.dll", -237, IsHWnd($GUI_configeditor) ? $GUI_configeditor : 0, 1)
	return true
endfunc


; Load one Sentinel's settings into memory.
;
func LoadSentinel($name)

	debug("", @ScriptLineNumber, 2)
	debug("LoadSentinel(" & $name & ")", @ScriptLineNumber, 3)

	$sentinel_enabled[$name] = IniReadCheckBoxValue($ini_path, $SENTINELS_SECTION, SentinelEnabledKey($name), $OFF)
	$sentinel_kinds[$name] = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "kind"), $SENTINEL_KIND_FOLDER)
	if $sentinel_kinds[$name] <> $SENTINEL_KIND_FILE then $sentinel_kinds[$name] = $SENTINEL_KIND_FOLDER
	$sentinel_files[$name] = DeTokenizeString(FixPathSlashes(KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "file"), "")))
	$sentinel_file_tasks[$name] = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "file_task"), "")
	local $email_match = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "match"), "")
	$sentinel_email_enabled[$name] = $sentinel_kinds[$name] = $SENTINEL_KIND_FILE and $email_match <> "" and _
		ParseCommandBool(KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "email"), "off")) = $ON
	$sentinel_linked_tasks[$name] = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "linked_task"), "")
	if $sentinel_linked_tasks[$name] <> "" then _
		$linked_sentinel_tasks[$sentinel_linked_tasks[$name]] = KeyBindIniRead($ini_path, $SENTINELS_SECTION, $sentinel_linked_tasks[$name], "")
	$sentinel_folders[$name] = DeTokenizeString(FixPathSlashes(KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "folder"), "")))
	$sentinel_tasks[$name] = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "task"), "")
	$sentinel_masks[$name] = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "mask"), $sentinel_default_mask) ; let it be hacked.

	local $rate = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "rate"), $SENTINEL_DEFAULT_RATE)
	$rate = UserTimeToUnitTime($rate, "s")
	if $rate < $SENTINEL_MIN_RATE then $rate = $SENTINEL_MIN_RATE
	$sentinel_rates[$name] = $rate

	local $ignore = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "ignore"), "")
	$sentinel_ignores[$name] = StringSplit(StringReplace($ignore, ",,", ","), ",")

	GetSentinelTypes($name)

	local $type_list = $sentinel_type_lists[$name]
	local $first_type = $DEFAULT_SENTINEL_TYPE

	if $type_list[0] then $first_type = $type_list[1]

	$sentinel_current_types[$name] = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "current_type"), $first_type)

	if not InArray($type_list, $sentinel_current_types[$name]) then
		$sentinel_current_types[$name] = $first_type
	endif

	; Loading never touches the enabled flag: the ini value stands exactly as the
	; user set it, and the runtime decides at action time whether this Sentinel
	; runs.
	debug($name & " enabled: =>" & Human($sentinel_enabled[$name]) & "<=", @ScriptLineNumber, 3);debug
	debug($name & " folder: =>" & $sentinel_folders[$name] & "<=", @ScriptLineNumber, 3);debug
endfunc


; Rebuild ext => task pairs for one Sentinel ($name), or all when blank,
; discarding removed extensions.
;
func GetSentinelTasks($name="")

	debug("", @ScriptLineNumber, 2)
	debug("GetSentinelTasks(" & $name & ")", @ScriptLineNumber, 3)

	if $name then
		BuildOneSentinelTasks($name)
	else
		for $i = 1 to $sentinel_names[0]
			BuildOneSentinelTasks($sentinel_names[$i])
		next
	endif

	if $debug_level >= 3 and $name and MapExists($sentinel_type_tasks, $name) then
		local $task_keys = MapKeys($sentinel_type_tasks[$name])

		for $task_key in $task_keys
			debug($name & ": " & $task_key & " => " & $sentinel_type_tasks[$name][$task_key], @ScriptLineNumber, 3);debug
		next
	endif
endfunc


; Builds the extension-to-task maps for one Sentinel from its default and
; per-type masks and tasks. Used after prefs load and when a Sentinel changes.
;
func BuildOneSentinelTasks($name)

	local $empty_tasks[]
	$sentinel_type_tasks[$name] = $empty_tasks
	local $empty_groups[]
	$sentinel_ext_groups[$name] = $empty_groups

	GetSentinelTypes($name)
	BuildSentinelTasks($name, $sentinel_masks[$name], $sentinel_tasks[$name], $DEFAULT_SENTINEL_TYPE)

	local $type_list = $sentinel_type_lists[$name]

	for $i = 1 to $type_list[0]
		BuildSentinelTasks($name, KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, $type_list[$i]), ""), _
				KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "task_" & $type_list[$i]), ""), $type_list[$i])
	next
endfunc


; Reads one Sentinel's file-type list from the ini into the type list map.
; Used before building that Sentinel's task maps.
;
func GetSentinelTypes($name)
	debug("", @ScriptLineNumber, 2)
	debug("GetSentinelTypes(" & $name & ")", @ScriptLineNumber, 3)
	local $types = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "types"), $DEFAULT_SENTINEL_TYPE)
	CommaDelimListToArray($types)
	$sentinel_type_lists[$name] = $types
endfunc


; Maps each extension in a list to its task and group for one Sentinel, falling
; back to the default task. Later entries win. Used by the Sentinel task
; builder.
;
func BuildSentinelTasks($name, $extensions, $tasks, $group)
	debug("", @ScriptLineNumber, 2)
	debug("BuildSentinelTasks(" & $name & "," & $extensions & "," & $tasks & ")", @ScriptLineNumber, 3)
	CommaDelimListToArray($extensions)
	for $i = 1 to $extensions[0]
		if not $tasks then $tasks = $sentinel_tasks[$name]
		$sentinel_type_tasks[$name][$extensions[$i]] = $tasks ; later definitions override earlier ones
		$sentinel_ext_groups[$name][$extensions[$i]] = $group
	next
endfunc


; A Sentinel waits when its selected folder or file is unavailable while its
; saved enabled switch remains on.
;
func SentinelWaiting($name)
	if not MapExists($sentinel_enabled, $name) then return false
	if $sentinel_kinds[$name] = $SENTINEL_KIND_FILE then return $sentinel_enabled[$name] = $ON and _
		not SentinelFileListValid($sentinel_files[$name])
	if not MapExists($sentinel_tasks, $name) then return false
	if not MapExists($sentinel_folders, $name) then return false
	if not $sentinel_tasks[$name] then return false
	if IniReadCheckBoxValue($ini_path, $SENTINELS_SECTION, SentinelEnabledKey($name), $OFF) <> $ON then return false
	return not FileExists($sentinel_folders[$name])
endfunc


; Updates the tray toggle text and the editor checkbox for the current Sentinel
; state. Used after any on, off or wait change.
;
func SetSentinelToggleState()
	local $state = "Sentinel Disabled"
	local $check_state = $OFF

	if $do_sentinel = $ON then
		if $sentinel_enabled[$current_sentinel] = $ON then
			$state = "Sentinel Enabled"
		elseif SentinelWaiting($current_sentinel) then
			$state = "Sentinel Waiting.."
		endif
		$check_state = $sentinel_enabled[$current_sentinel]
		GUICtrlSetState($check_do_sentinel, $GUI_ENABLE)
	else
		GUICtrlSetState($check_do_sentinel, $GUI_DISABLE)
	endif

	GUICtrlSetData($check_do_sentinel, $state)
	GUICtrlSetState($check_do_sentinel, $check_state)
endfunc


; Master switch parked off with no fuss, for the zero-Sentinel state.
; No message: there is nothing to report.
;
func ParkSentinelMaster()
	$do_sentinel = $OFF
	IniWriteCheckBoxValue($ini_path, $SENTINELS_SECTION, $SENTINEL_MASTER_KEY, $OFF)
	TrayItemSetState($tray_toggle_do_sentinel, $OFF)
endfunc


; Master switch for all Sentinels, flipped from the tray.
;
func ToggleSentinelMaster($set=false)

	debug("", @ScriptLineNumber, 3)
	debug("ToggleSentinelMaster()", @ScriptLineNumber, 3)

	if $set = $ON or $set = $OFF then
		$do_sentinel = $set
	else
		TogglePref($do_sentinel)
	endif

	IniWriteCheckBoxValue($ini_path, $SENTINELS_SECTION, $SENTINEL_MASTER_KEY, $do_sentinel)
	MessageON($TIP_TITLE, "Sentinels are " & Human($do_sentinel) & ".", 2000)

	if $configeditor_open then
		SetMasterToggleState()
		SetSentinelToggleState()
	endif
endfunc


; One Sentinel's own enabled switch, flipped from the Sentinels tab.
;
func ToggleCurrentSentinel($set=false)

	debug("", @ScriptLineNumber, 3)
	debug("ToggleCurrentSentinel()", @ScriptLineNumber, 3)

	if $sentinel_names[0] = 0 or $current_sentinel = "" then return false

	if $set = $ON or $set = $OFF then
		$sentinel_enabled[$current_sentinel] = $set
	else
		TogglePref($sentinel_enabled[$current_sentinel])
	endif

	if $sentinel_enabled[$current_sentinel] = $ON then
		if $sentinel_kinds[$current_sentinel] = $SENTINEL_KIND_FILE then
			if not SentinelFileListValid($sentinel_files[$current_sentinel]) then ChooseSentinelFolder()
			if not SentinelFileListValid($sentinel_files[$current_sentinel]) then ToggleCurrentSentinel($OFF)
			SetSentinelToggleState()
			if not $set then IniWriteCheckBoxValue($ini_path, $SENTINELS_SECTION, SentinelEnabledKey($current_sentinel), $sentinel_enabled[$current_sentinel])
			return
		endif
		if not FileExists($sentinel_folders[$current_sentinel]) then ChooseSentinelFolder()
		if not FileExists($sentinel_folders[$current_sentinel]) then ToggleCurrentSentinel($OFF) ; och well, switch off again.
		if $sentinel_enabled[$current_sentinel] = $ON then
			local $owner = SentinelFolderOwner($sentinel_folders[$current_sentinel], $current_sentinel, true)
			if $owner <> "" then
				$sentinel_enabled[$current_sentinel] = $OFF
				SetSentinelToggleState()
				RefuseSentinelFolderClash($current_sentinel, $owner, $sentinel_folders[$current_sentinel])
				return
			endif
		endif
	endif

	SetSentinelToggleState()

	if not $set then
		IniWriteCheckBoxValue($ini_path, $SENTINELS_SECTION, SentinelEnabledKey($current_sentinel), $sentinel_enabled[$current_sentinel])
		MessageON($TIP_TITLE, $current_sentinel & " Sentinel is " & Human($sentinel_enabled[$current_sentinel]) & ".", 2000)
	endif
endfunc







func ______________________________S_SCHEDULES()
endfunc



; Grab all the schedules from the ini file.
; Create global arrays of schedule names and corresponding schedule settings.
;
; One value from a wanted-sections snapshot. First match wins with
; outer quotes removed, matching KeyBindIniRead(); missing keys return
; the fallback. The snapshot stays local to the bulk load, so later
; operations still see outside edits. Used by GetSchedules().
;
func ReadIniSnapshotField(byref $sections, $section, $key, $default)
	for $i = 1 to $sections[0][0]
		if $sections[$i][0] <> $section then continueloop
		local $rows = $sections[$i][1]
		if not IsArray($rows) then exitloop
		for $row = 1 to $rows[0][0]
			if $rows[$row][0] = $key then
				return IniUnquoteValue($rows[$row][1])
			endif
		next
		exitloop
	next
	return $default
endfunc


func GetSchedules()

	debug("", @ScriptLineNumber, 3)
	debug("GetSchedules()", @ScriptLineNumber, 3)

	$preset_names = KeyBindIniReadSectionNames($ini_schedules)

	if not IsArray($preset_names) then
		$preset_names = MakeDummyArray("unsaved schedule")
		ReDim $presets[2][$pref_size]
	else
		ReDim $presets[$preset_names[0]+1][$pref_size]
		$presets[0][0] = $preset_names[0]
	endif

	debugPrintArray($preset_names, "$preset_names:", @ScriptLineNumber, 1);debug

	; primed flag array.
	ReDim $primed[$preset_names[0]+1]

	; run through schedule names, setup their settings.
	; Snapshot every schedule section in one file pass; the reads per
	; schedule below then hit the snapshot, not the disk.
	local $wanted[1] = [0]
	for $wanted_index = 1 to $preset_names[0]
		ArrayAdd($wanted, $preset_names[$wanted_index], true)
	next
	local $sections = KeyBindIniReadWantedSections($ini_schedules, $wanted)
	for $my_index = 1 to $preset_names[0]
		$primed[$my_index] = 1 ; could check for a primed=0 (for enabled schedules)

		$presets[$my_index][10] = ReadIniSnapshotField($sections, $preset_names[$my_index], "frequency", $frequencies[1])
		$presets[$my_index][1] = ReadIniSnapshotField($sections, $preset_names[$my_index], "Hour", "12")
		$presets[$my_index][2] = ReadIniSnapshotField($sections, $preset_names[$my_index], "Min", "00")
		$presets[$my_index][3] = ReadIniSnapshotField($sections, $preset_names[$my_index], "AMPM", "pm")

		if $presets[$my_index][10] <> $frequencies[1] and $presets[$my_index][10] <> $frequencies[2] and _
			$presets[$my_index][10] <> $frequencies[3] and $presets[$my_index][10] <> $frequencies[4] _
			and $presets[$my_index][10] <> $frequencies[5] then $presets[$my_index][10] = $frequencies[1]

		if $presets[$my_index][1] < 1 or $presets[$my_index][1] > 12 then $presets[$my_index][1] = "12"
		if $presets[$my_index][2] < 0 or $presets[$my_index][2] > 59 then $presets[$my_index][2] = "00"

		if StringLower($presets[$my_index][3]) <> "am" and StringLower($presets[$my_index][3]) <> "pm" then $presets[$my_index][3] = "am"

		$presets[$my_index][4] = ReadIniSnapshotField($sections, $preset_names[$my_index], "Month", "")
		if Number($presets[$my_index][4]) < 1 or Number($presets[$my_index][4]) > 12 then $presets[$my_index][4] = ""

		$presets[$my_index][5] = ReadIniSnapshotField($sections, $preset_names[$my_index], "Day", "")
		if Number($presets[$my_index][5]) < 1 or Number($presets[$my_index][5]) > 31 then $presets[$my_index][5] = ""

		$presets[$my_index][6] = ReadIniSnapshotField($sections, $preset_names[$my_index], "Year", "")
		if Number($presets[$my_index][6]) < Number(@YEAR) then $presets[$my_index][6] = "" ; in the past

		$presets[$my_index][7] = IniReadCheckBoxValue($ini_schedules, $preset_names[$my_index], "enabled", $ON)

		$presets[$my_index][14] = ReadIniSnapshotField($sections, $preset_names[$my_index], "custom_period", 0)
		$presets[$my_index][15] = ReadIniSnapshotField($sections, $preset_names[$my_index], "custom_unit", 0)

		$presets[$my_index][16] = ReadIniSnapshotField($sections, $preset_names[$my_index], "last_event", 0)

		$presets[$my_index][19] = ReadIniSnapshotField($sections, $preset_names[$my_index], "task", "")

		$presets[$my_index][20] = ReadIniSnapshotField($sections, $preset_names[$my_index], "skip_apps", "")
	next
	$schedule_build += 1 ; tables rebuilt, the poll re-resolves by name

	debugPrintArray($presets, "$presets:", @ScriptLineNumber, 3);debug
endfunc




; Applies on, off or toggle text to the schedules master switch and reports the
; result. Used by Schedules tasks and the tray.
;
func Schedules(byref $command)

	local $set_state = GetOnOffState($command)
	if $set_state = $STATE_INVALID then return false
	if $set_state = $STATE_NO_CHANGE then return NotifySchedulesState()

	if $set_state = $STATE_TOGGLE then
		MasterSwitch(GetToggledState($schedules_enabled))
	else
		MasterSwitch($set_state)
	endif

	SaveTrayPref($tray_schedules_enabled, $schedules_enabled, "schedules_enabled")
	return NotifySchedulesState()
endfunc



func NotifySchedulesState()
	if $commands_notify = $OFF or StringLeft($current_trigger, StringLen($SERVER_OPTIONS_TRIGGER_PREFIX)) = $SERVER_OPTIONS_TRIGGER_PREFIX then return true
	DisplayTooltipMessage("Scheduled commands are " & Human($schedules_enabled) & ".", 2000, $TIP_TITLE)
	return true
endfunc



; Changes or queries one HotKey without opening dialogs, so tasks can configure
; bindings without restarting KeyBind. Reads ini_path, GLOBALS, ignore_sections,
; all_keys and registration state. Takes an action, key and optional settings;
; task= consumes the remaining text. scope defaults to Global. Mutations return
; true; get returns the selected value; report returns its HTML path and opens
; the browser (error 6 if Server startup or browser launch fails).
; Returns false with @error 1 for invalid
; input, 2 for missing, existing or ambiguous bindings, 3 for activation
; conflicts, 4 for failed persistence, or 5 for failed keyboard registration.
; New replaces a disabled entry; edit creates a missing entry when task is
; supplied. Callers receive no prompts.
func HotKeyControl($command)
	local $parts
	if IsArray($command) then
		$parts = $command
	else
		TrimCommandLine($command, true)
		$parts = StringSplit($command, "|", $STR_ENTIRESPLIT)
	endif
	if StringStripWS($parts[1], $STR_STRIP_ENDS) = "report" then
		local $report_path = ReportHotKeys($parts)
		return SetError(@error, @extended, $report_path)
	endif
	if $parts[0] < 2 then return SetError($HOTKEY_CONTROL_INVALID, 0, false)
	local $action = StringLower(StringStripWS($parts[1], $STR_STRIP_ENDS))
	if not InArray(StringSplit("new|edit|enable|disable|toggle|delete|get", "|"), $action) then return SetError($HOTKEY_CONTROL_INVALID, 0, false)
	local $raw_target = StringStripWS($parts[2], $STR_STRIP_ENDS)
	local $hotkey = NormaliseHotKeyModifiers(BraceHotKeyActivator(StripDisabledMarker($raw_target)))
	local $fields[]
	for $i = 3 to $parts[0]
		local $equals = StringInStr($parts[$i], "=")
		if $equals < 2 then return SetError($HOTKEY_CONTROL_INVALID, 0, false)
		local $key = StringLower(StringStripWS(StringLeft($parts[$i], $equals-1), $STR_STRIP_ENDS))
		if not InArray(StringSplit("scope|new_scope|hotkey|enabled|field|task", "|"), $key) or MapExists($fields, $key) then return SetError($HOTKEY_CONTROL_INVALID, 0, false)
		$fields[$key] = StringMid($parts[$i], $equals+1)
		if $key = "task" then
			for $j = $i+1 to $parts[0]
				$fields[$key] &= "|" & $parts[$j]
			next
			exitloop
		endif
	next
	local $scope = $GLOBALS
	if MapExists($fields, "scope") then $scope = Map(StringStripWS($fields["scope"], $STR_STRIP_ENDS))
	if $scope = "" or $scope = $ALL_APPS or StringRegExp($scope, "[\[\]\r\n]") or InArray($ignore_sections, $scope) then return SetError($HOTKEY_CONTROL_INVALID, 0, false)
	for $field in MapKeys($fields)
		if $field = "scope" then continueloop
		if $action = "get" then
			if $field <> "field" then return SetError($HOTKEY_CONTROL_INVALID, 0, false)
		elseif $action = "new" or $action = "edit" then
			if $field = "field" or ($action = "new" and ($field = "hotkey" or $field = "new_scope")) then return SetError($HOTKEY_CONTROL_INVALID, 0, false)
		else
			return SetError($HOTKEY_CONTROL_INVALID, 0, false)
		endif
	next
	local $old_key = "", $task = "", $matches = 0
	local $section = KeyBindIniReadSection($ini_path, $scope)
	local $exact_hits = 0
	if IsArray($section) then
		for $entry = 1 to $section[0][0]
			if $section[$entry][0] = $raw_target then
				$exact_hits += 1
				$old_key = $section[$entry][0]
				$task = $section[$entry][1]
			elseif HotKeyConflictForm($section[$entry][0]) == HotKeyConflictForm($hotkey) then
				$matches += 1
				if not $exact_hits then
					$old_key = $section[$entry][0]
					$task = $section[$entry][1]
				endif
			endif
		next
	endif
	if $exact_hits > 1 then return SetError($HOTKEY_CONTROL_TARGET, 0, false)
	if not $exact_hits then
		if not ValidControlHotKey(StripDisabledMarker($raw_target)) or not ValidControlHotKey($hotkey) then return SetError($HOTKEY_CONTROL_INVALID, 0, false)
		if $matches > 1 then return SetError($HOTKEY_CONTROL_TARGET, 0, false)
	endif
	local $exists = $old_key <> ""
	local $enabled = not TriggerDisabled($old_key)
	if $action = "get" then
		local $wanted = "task"
		if MapExists($fields, "field") then $wanted = StringLower($fields["field"])
		if $wanted <> "task" and $wanted <> "enabled" and $wanted <> "exists" and $wanted <> "hotkey" and $wanted <> "scope" then return SetError($HOTKEY_CONTROL_INVALID, 0, false)
		if $wanted = "exists" then return SetError(0, 0, $exists)
		if not $exists then return SetError($HOTKEY_CONTROL_TARGET, 0, false)
		switch $wanted
			case "enabled"
				return SetError(0, 0, $enabled)
			case "hotkey"
				return SetError(0, 0, StripDisabledMarker($old_key))
			case "scope"
				return SetError(0, 0, $scope)
		endswitch
		return SetError(0, 0, $task)
	endif
	if $action = "new" and $exists and $enabled then return SetError($HOTKEY_CONTROL_TARGET, 0, false)
	if not $exists and $action <> "new" and $action <> "edit" then return SetError($HOTKEY_CONTROL_TARGET, 0, false)
	if $action = "new" or not $exists then
		if not MapExists($fields, "task") then return SetError($HOTKEY_CONTROL_INVALID, 0, false)
		$enabled = true
	endif
	local $new_scope = $scope
	if MapExists($fields, "new_scope") then $new_scope = Map(StringStripWS($fields["new_scope"], $STR_STRIP_ENDS))
	if $new_scope = "" or $new_scope = $ALL_APPS or StringRegExp($new_scope, "[\[\]\r\n]") or InArray($ignore_sections, $new_scope) then return SetError($HOTKEY_CONTROL_INVALID, 0, false)
	if MapExists($fields, "hotkey") then
		if not ValidControlHotKey($fields["hotkey"]) then return SetError($HOTKEY_CONTROL_INVALID, 0, false)
		$hotkey = NormaliseHotKeyModifiers(BraceHotKeyActivator($fields["hotkey"]))
	endif
	if not $exact_hits and not ValidControlHotKey($hotkey) then return SetError($HOTKEY_CONTROL_INVALID, 0, false)
	if MapExists($fields, "enabled") then
		local $state = ParseCommandBool($fields["enabled"])
		if $fields["enabled"] = "" or $state = $STATE_INVALID then return SetError($HOTKEY_CONTROL_INVALID, 0, false)
		$enabled = $state = $ON
	endif
	if MapExists($fields, "task") then $task = $fields["task"]
	if StringRegExp($task, "[\r\n]") or (($action = "new" or not $exists or MapExists($fields, "task")) and StringStripWS($task, $STR_STRIP_ENDS) = "") then return SetError($HOTKEY_CONTROL_INVALID, 0, false)
	if $action = "edit" and $exists and MapExists($fields, "task") and UBound(MapKeys($fields)) = (MapExists($fields, "scope") ? 2 : 1) then
		local $task_changes[]
		$task_changes[$old_key] = $task
		if not SaveIniSectionChanges($scope, $task_changes) then return SetError($HOTKEY_CONTROL_WRITE, 0, false)
		ApplyHotKeyBindingChange($scope, $old_key, $old_key)
		NotifyHotKeyChanged($action, FriendlyHotKey($old_key))
		return SetError(0, 0, true)
	endif
	switch $action
		case "enable"
			$enabled = true
		case "disable"
			$enabled = false
		case "toggle"
			$enabled = not $enabled
		case "delete"
			if not SaveHotKeyBinding($scope, $old_key, "", "") then return SetError($HOTKEY_CONTROL_WRITE, 0, false)
			ApplyHotKeyBindingChange($scope, $old_key, "")
			NotifyHotKeyChanged($action, FriendlyHotKey($old_key))
			return SetError(0, 0, true)
	endswitch
	local $target_section = KeyBindIniReadSection($ini_path, $new_scope)
	if IsArray($target_section) and ($action = "new" or $scope <> $new_scope or HotKeyConflictForm($old_key) <> HotKeyConflictForm($hotkey)) then
		for $target = 1 to $target_section[0][0]
			if $new_scope = $scope and $target_section[$target][0] == $old_key then continueloop
			if HotKeyConflictForm($target_section[$target][0]) = HotKeyConflictForm($hotkey) then return SetError($HOTKEY_CONTROL_TARGET, 0, false)
		next
	endif
	local $new_key = $hotkey
	if not $enabled then $new_key = AddDisabledMarker($new_key)
	if $enabled and ($action = "new" or not $exists or TriggerDisabled($old_key) or $scope <> $new_scope or HotKeyConflictForm($old_key) <> HotKeyConflictForm($hotkey)) then
		if IsArray(GetHotKeyConflict($hotkey, $new_scope, $old_key, false, $scope)) or GetWindowsReservedWarning($hotkey) <> "" then return SetError($HOTKEY_CONTROL_CONFLICT, 0, false)
	endif
	; Verify a newly required keyboard registration before committing the INI.
	local $probe = $enabled and not IsWheelTrigger($hotkey) and not IsClickTrigger($hotkey) and $suspended = $OFF and not $bind_capture_active
	if $show_hotkeys_open and not $show_hotkeys_register_edits then $probe = false
	for $bound = 1 to $known_keys[0]
		if not TriggerDisabled($known_keys[$bound]) and HotKeyConflictForm($known_keys[$bound]) = HotKeyConflictForm($hotkey) then $probe = false
	next
	if $probe then
		if not HotKeySet($hotkey, "HotKeyBindAction") then return SetError($HOTKEY_CONTROL_REGISTER, 0, false)
		HotKeySet($hotkey)
	endif
	if not SaveHotKeyBinding($scope, $old_key, $new_key, $task, $new_scope) then return SetError($HOTKEY_CONTROL_WRITE, 0, false)
	ApplyHotKeyBindingChange($scope, $old_key, $new_key, $new_scope)
	NotifyHotKeyChanged($action, FriendlyHotKey($new_key))
	return SetError(0, 0, true)
endfunc


; Rejects malformed HotKey command targets before any settings are changed.
; Reads the all_keys activator list. Accepts one activator with optional
; modifiers, including wheel and click names; returns true for a recognized form
; or false for invalid input. Registration availability is checked separately
; for enabled keyboard bindings.
func ValidControlHotKey($hotkey)
	if $hotkey = "" or StringRegExp($hotkey, "[~\r\n|=]") or not HasBalancedActivatorBraces($hotkey) then return false
	local $activator = StringRegExpReplace($hotkey, "^[\^!+#]+", "")
	if StringLen($activator) = 1 then return true
	if not IsWheelTrigger($hotkey) and StringRegExp($activator, "(?i)(down|up)\}$") then return false
	if not StringRegExp($activator, "^\{[^{} ]+\}$") then return false
	for $i = 1 to $all_keys[0]
		if CanonicalKeyAlias($all_keys[$i]) = CanonicalKeyAlias($activator) then return true
	next
	return false
endfunc


; Saves a single binding without separating it from its INI comments. Reads
; ini_path; an empty old key creates, an empty new key deletes, and a different
; destination scope moves the binding. Returns true after a verified atomic file
; replacement or an unchanged result; false for read, source lookup, concurrent
; modification or write failures. Preserves encoding, indentation and unrelated
; lines. Callers validate names and conflicts before saving, then refresh
; runtime bindings.
func SaveHotKeyBinding($scope, $old_key, $new_key, $task, $new_scope="")
	if $old_key <> "" and $new_key = "" then return DeleteWithHistory($DELETION_HISTORY_HOTKEY, $scope, $old_key)
	if $new_scope = "" then $new_scope = $scope
	local $original = FileRead($ini_path)
	if @error then return false
	local $encoding = FileGetEncoding($ini_path)
	if @error then return false
	local $lines = StringSplit($original, @LF, $STR_ENTIRESPLIT)
	local $current_section = "", $source_line = 0, $insert_line = 0, $destination_found = false
	for $i = 1 to $lines[0]
		local $line = StringStripWS($lines[$i], $STR_STRIP_ENDS)
		local $section_name = ""
		if IniSectionHeader($line, $section_name) then
			if $current_section = $new_scope and not $insert_line then $insert_line = $i
			$current_section = $section_name
			if $current_section = $new_scope then $destination_found = true
			continueloop
		endif
		if $current_section <> $scope or $old_key = "" or $line = "" or StringLeft($line, 1) = ";" then continueloop
		local $equals = StringInStr($line, "=")
		if $equals < 2 or StringStripWS(StringLeft($line, $equals-1), $STR_STRIP_ENDS) <> $old_key then continueloop
		if $source_line then return false
		$source_line = $i
	next
	if $old_key <> "" and not $source_line then return false
	if not $insert_line then $insert_line = $lines[0]+1
	local $replacement = $new_key & "=" & $task
	local $result = "", $same_section = $scope = $new_scope and $source_line > 0
	for $i = 1 to $lines[0]
		if not $same_section and $new_key <> "" and $destination_found and $i = $insert_line then $result &= $replacement & @LF
		if $i = $source_line then
			if $new_key = "" or not $same_section then continueloop
			local $indent = StringLeft($lines[$i], StringLen($lines[$i])-StringLen(StringStripWS($lines[$i], $STR_STRIPLEADING)))
			local $source_equals = StringInStr($lines[$i], "=")
			local $gap = StringMid($lines[$i], StringLen($indent)+StringLen($old_key)+1, $source_equals-StringLen($indent)-StringLen($old_key)-1)
			$result &= $indent & $new_key & $gap & "=" & $task
		else
			$result &= $lines[$i]
		endif
		if $i < $lines[0] then $result &= @LF
	next
	if not $same_section and $new_key <> "" then
		if not $destination_found then
			if $result <> "" and StringRight($result, 1) <> @LF then $result &= @LF
			$result &= @LF & "[" & $new_scope & "]" & @LF & $replacement & @LF
		elseif $insert_line > $lines[0] then
			if $result <> "" and StringRight($result, 1) <> @LF then $result &= @LF
			$result &= $replacement & @LF
		endif
	endif
	return CommitKeyBindIni($original, $result, $encoding)
endfunc


; Applies one saved binding change without rereading other app sections.
; Takes the source scope, old/new raw keys and optional destination scope;
; an empty old key adds a binding and an empty new key removes one. Reads
; suspension and capture state; updates reference counts, existing keyboard,
; wheel/click and app arrays, affected registrations and Config Editor rows.
; Counts preserve a key registered by another app. Task-only edits leave the
; registrations intact. Refreshes tray captions and marks Current HotKeys
; changed. Returns true; callers save and validate the definition first.
func ApplyHotKeyBindingChange($scope, $old_key, $new_key, $new_scope="")
	if $new_scope = "" then $new_scope = $scope
	local $new_app = $new_key <> "" and not InArray($custom_apps, $new_scope)
	if $new_app then ArrayAdd($custom_apps, $new_scope, true)
	if $old_key <> $new_key then
		local $changed_keys[2] = [$old_key, $new_key]
		for $index = 0 to 1
			local $key = $changed_keys[$index]
			if $key = "" then continueloop
			local $reference = StringLower($key), $count = 0
			if MapExists($hotkey_binding_refs, $reference) then $count = $hotkey_binding_refs[$reference]
			$count += $index = 0 ? -1 : 1
			if $count > 0 then
				$hotkey_binding_refs[$reference] = $count
			else
				MapRemove($hotkey_binding_refs, $reference)
			endif
			local $keys
			if IsWheelTrigger(StripDisabledMarker($key)) then
				$keys = $known_wheel
			elseif IsClickTrigger(StripDisabledMarker($key)) then
				$keys = $known_click
			else
				$keys = $known_keys
			endif
			if $index = 0 and $count <= 0 then
				local $position = InArray($keys, $key)
				if $position then ArrayDelete($keys, $position)
			endif
			if $index = 1 then ArrayAdd($keys, $key, true)
			if IsWheelTrigger(StripDisabledMarker($key)) then
				$known_wheel = $keys
			elseif IsClickTrigger(StripDisabledMarker($key)) then
				$known_click = $keys
			else
				$known_keys = $keys
			endif
		next
		for $index = 0 to 1
			$key = StripDisabledMarker($changed_keys[$index])
			if $key = "" or IsWheelTrigger($key) or IsClickTrigger($key) then continueloop
			local $identity = HotKeyConflictForm($key), $registered_key = ""
			if $index = 1 and $identity = HotKeyConflictForm($old_key) then continueloop
			for $bound = 1 to $known_keys[0]
				if TriggerDisabled($known_keys[$bound]) then continueloop
				if HotKeyConflictForm($known_keys[$bound]) <> $identity then continueloop
				$registered_key = $known_keys[$bound]
				exitloop
			next
			if $registered_key = "" then
				HotKeySet($key)
			elseif $suspended = $OFF and not $bind_capture_active then
				if (not $show_hotkeys_open or $show_hotkeys_register_edits) and HotKeySet($registered_key, "HotKeyBindAction") then
					local $shadow = InArray($shadowed_hotkeys, $registered_key)
					if $shadow then ArrayDelete($shadowed_hotkeys, $shadow)
				endif
			endif
		next
	endif
	if $configeditor_open then
		if $new_app then
			local $keep_app = Map(GUICtrlRead($combo_apps))
			GetAppsList()
			FillAppsCombo()
			SelectComboBoxExact($combo_apps, Map($keep_app, true))
		endif
		if $scope = $new_scope then
			UpdateHotKeyRow($scope, $old_key, $new_key)
		else
			UpdateHotKeyRow($scope, $old_key, "")
			UpdateHotKeyRow($new_scope, "", $new_key)
		endif
	endif
	if $show_hotkeys_open then $show_hotkeys_config_changed = true
	RefreshTrayFor("hotkeys")
	return true
endfunc


; Refreshes the tray menu after a setting changes. Takes the changed
; setting name; reads the live globals including open_configeditor.
; Returns with no value, immediately while the Config Editor owns the
; tray with its reduced menu. Rebuild cases refresh structure and
; text through MakeTray(); check and label cases
; apply in place through their stored handles and helpers, guarded so
; calls before the first MakeTray() stay safe no-ops. Covers every
; setting with tray surface listed here; per-tick text (countdown
; labels), SaveTrayPref item writes, SaveStartupState and the Sentinel
; editor paths update their own items directly and stay outside it.
func RefreshTrayFor($setting)
	if $open_configeditor then return
	switch $setting
		case "debug_level", "server_enabled", "hotkeys", "countdowns", "color_format", "speech_voice", "imports", "scripts_dir"
			MakeTray()
		case "suspended"
			if $tray_toggle_suspended then TrayItemSetState($tray_toggle_suspended, $suspended)
		case "sentinel"
			if $tray_toggle_do_sentinel then TrayItemSetState($tray_toggle_do_sentinel, $do_sentinel)
		case "triggers"
			SyncTriggersTray()
		case "record_hotkey"
			RecorderSyncTrayText()
		case "color_to_clipboard"
			if $tray_toggle_color_to_clipboard then TrayItemSetState($tray_toggle_color_to_clipboard, $color_to_clipboard)
	endswitch
endfunc


; Changes one named schedule. New requires a complete definition; edit changes
; supplied fields on an existing schedule, or creates it with a complete
; definition. Get with field=time or field=date returns the saved display
; text for report saves. Reset starts an enabled Custom schedule's next
; interval from the current minute. Returns false without changing the
; schedule when input is invalid. Report returns the opened HTML path, or
; false on failure, without changing schedules; its optional name restricts
; the snapshot.
;
func ScheduleControl(byref $command)
	local $parts
	if IsArray($command) then
		$parts = $command
	else
		TrimCommandLine($command)
		$parts = StringSplit($command, "|", $STR_ENTIRESPLIT)
	endif
	local $action = StringLower(StringStripWS($parts[1], $STR_STRIP_ENDS))
	if $action = "report" then
		if $parts[0] > 2 then return false
		local $report_name = ""
		if $parts[0] = 2 then
			$report_name = StringStripWS($parts[2], $STR_STRIP_ENDS)
			if $report_name = "" or StringRegExp($report_name, "[\[\]\r\n]") then return false
		endif
		local $report_path = ReportSchedules($report_name), $report_error = @error
		return SetError($report_error, 0, $report_path)
	endif
	if $parts[0] < 2 then return false
	local $name = StringStripWS($parts[2], $STR_STRIP_ENDS)
	if $name = "" or StringRegExp($name, "[\[\]\r\n]") then return false
	if $action <> "new" and $action <> "edit" and $action <> "enable" and $action <> "disable" and $action <> "delete" and $action <> "reset" and $action <> "get" then return false

	local $section = KeyBindIniReadSection($ini_schedules, $name)
	local $exists = IsArray($section)
	local $was_enabled = IniReadCheckBoxValue($ini_schedules, $name, "enabled", $ON)
	if $action = "new" and $exists then return false
	if $action = "reset" then
		if not $exists or $parts[0] <> 2 or $was_enabled <> $ON then return false
		if not AdvanceCustomScheduleDue($name, _NowCalc(), true) then return false
		ReloadScheduleControlState()
		return true
	endif
	if $action = "enable" or $action = "disable" or $action = "delete" then
		if not $exists or $parts[0] <> 2 then return false
		if $action = "delete" then
			if not DeleteWithHistory($DELETION_HISTORY_SCHEDULE, $name) then return false
		else
			local $enabled_text = "false"
			if $action = "enable" then $enabled_text = "true"
			return SetScheduleControlEnabled($name, $enabled_text)
		endif
		ReloadScheduleControlState()
		if $action = "delete" then NotifyScheduleDeleted($name)
		return true
	endif
	if $action = "get" then
		if not $exists or $parts[0] <> 3 then return false
		local $get_at = StringInStr($parts[3], "=")
		if $get_at < 2 then return false
		if StringLower(StringStripWS(StringLeft($parts[3], $get_at-1), $STR_STRIP_ENDS)) <> "field" then return false
		local $get_field = StringLower(StringStripWS(StringMid($parts[3], $get_at+1), $STR_STRIP_ENDS))
		if $get_field = "time" then
			return KeyBindIniRead($ini_schedules, $name, "Hour", "12") & ":" & StringFormat("%02i", Number(KeyBindIniRead($ini_schedules, $name, "Min", "00"))) & _
				KeyBindIniRead($ini_schedules, $name, "AMPM", "pm")
		endif
		if $get_field <> "date" then return false
		return KeyBindIniRead($ini_schedules, $name, "Year", "") & "/" & KeyBindIniRead($ini_schedules, $name, "Month", "") & "/" & KeyBindIniRead($ini_schedules, $name, "Day", "")
	endif

	local $fields[]
	for $i = 3 to $parts[0]
		local $split_at = StringInStr($parts[$i], "=")
		if not $split_at then return false
		local $key = StringLower(StringStripWS(StringLeft($parts[$i], $split_at-1), $STR_STRIP_ENDS))
		if $key <> "frequency" and $key <> "date" and $key <> "time" and $key <> "repeat" and $key <> "enabled" and $key <> "task" and $key <> "skip_apps" then return false
		if MapExists($fields, $key) then return false
		$fields[$key] = StringMid($parts[$i], $split_at+1)
		if $key = "task" then
			for $j = $i+1 to $parts[0]
				$fields[$key] &= "|" & $parts[$j]
			next
			exitloop
		endif
	next
	if UBound(MapKeys($fields)) = 0 then return false
	if $exists and $action = "edit" and UBound(MapKeys($fields)) = 1 and MapExists($fields, "enabled") then return SetScheduleControlEnabled($name, $fields["enabled"])
	if $exists and $action = "edit" and UBound(MapKeys($fields)) = 1 and MapExists($fields, "task") then
		if StringStripWS($fields["task"], $STR_STRIP_ENDS) = "" or StringRegExp($fields["task"], "[\r\n]") then return false
		if not SaveIniSectionChanges($name, $fields, default, default, $ini_schedules) then return false
		ReloadScheduleControlState()
		return true
	endif

	local $frequency = KeyBindIniRead($ini_schedules, $name, "frequency", "")
	local $date = KeyBindIniRead($ini_schedules, $name, "Year", "") & "/" & KeyBindIniRead($ini_schedules, $name, "Month", "") & "/" & KeyBindIniRead($ini_schedules, $name, "Day", "")
	local $time = KeyBindIniRead($ini_schedules, $name, "Hour", "") & ":" & KeyBindIniRead($ini_schedules, $name, "Min", "") & KeyBindIniRead($ini_schedules, $name, "AMPM", "")
	local $repeat = KeyBindIniRead($ini_schedules, $name, "custom_unit", "") & " " & KeyBindIniRead($ini_schedules, $name, "custom_period", "")
	local $enabled = KeyBindIniRead($ini_schedules, $name, "enabled", "")
	local $task = KeyBindIniRead($ini_schedules, $name, "task", "")
	local $skip_apps = KeyBindIniRead($ini_schedules, $name, "skip_apps", "")
	if MapExists($fields, "frequency") then $frequency = $fields["frequency"]
	if MapExists($fields, "date") then $date = $fields["date"]
	if MapExists($fields, "time") then $time = $fields["time"]
	if MapExists($fields, "repeat") then $repeat = $fields["repeat"]
	if MapExists($fields, "enabled") then $enabled = $fields["enabled"]
	if MapExists($fields, "task") then $task = $fields["task"]
	if MapExists($fields, "skip_apps") then $skip_apps = $fields["skip_apps"]
	if $action = "new" or not $exists then
		if not MapExists($fields, "frequency") or not MapExists($fields, "time") or not MapExists($fields, "enabled") or not MapExists($fields, "task") then return false
		if $frequency = "One Date" or $frequency = "Custom" then
			if not MapExists($fields, "date") then return false
		endif
		if $frequency = "Custom" and not MapExists($fields, "repeat") then return false
	endif

	local $valid_frequency = false
	for $i = 1 to $frequencies[0]
		if StringLower($frequency) = StringLower($frequencies[$i]) then
			$frequency = $frequencies[$i]
			$valid_frequency = true
			exitloop
		endif
	next
	if not $valid_frequency or StringStripWS($task, $STR_STRIPALL) = "" then return false
	if $frequency = "One Date" or $frequency = "Custom" then
		if not StringRegExp($date, "^\d{4}/\d{1,2}/\d{1,2}$") or not _DateIsValid($date) then return false
	else
		if MapExists($fields, "date") and (not StringRegExp($date, "^\d{4}/\d{1,2}/\d{1,2}$") or not _DateIsValid($date)) then return false
		if not _DateIsValid($date) then $date = @YEAR & "/" & @MON & "/" & @MDAY
	endif
	local $date_parts = StringSplit($date, "/")
	$time = StringLower(StringStripWS($time, $STR_STRIPALL))
	if not StringRegExp($time, "^(?:0?[1-9]|1[0-2]):[0-5][0-9](?:am|pm)$") then return false
	local $clock = StringSplit(StringTrimRight($time, 2), ":")
	local $ampm = StringRight($time, 2)
	local $enabled_state = ParseCommandBool($enabled)
	if $enabled = "" or $enabled_state = $STATE_INVALID then return false

	local $period = ""
	local $count = ""
	if $frequency = "Custom" then
		$repeat = StringRegExpReplace(StringStripWS($repeat, $STR_STRIP_ENDS), " +", " ")
		if not StringRegExp($repeat, "(?i)^[1-9][0-9]* (Years|Months|Weeks|Days|Hours|Minutes)$") then return false
		local $repeat_parts = StringSplit($repeat, " ")
		$count = Number($repeat_parts[1])
		$period = StringLower($repeat_parts[2])
		local $max_count = 100
		if $period = "minutes" then $max_count = 59
		if $period = "hours" then $max_count = 24
		if $count > $max_count then return false
		$period = StringUpper(StringLeft($period, 1)) & StringMid($period, 2)
	else
		if MapExists($fields, "repeat") and StringLower($repeat) <> "none" then return false
	endif
	if $frequency = "Custom" and ($period = "Minutes" or $period = "Hours") then
		local $start = EffectiveCustomStart($period, $count, $date_parts[1], $date_parts[2], $date_parts[3], $clock[1], $ampm, $clock[2])
		$date_parts[1] = $start[0]
		$date_parts[2] = $start[1]
		$date_parts[3] = $start[2]
		$clock[1] = $start[3]
		$clock[2] = $start[4]
		$ampm = $start[5]
	endif

	IniWrite($ini_schedules, $name, "frequency", $frequency)
	IniWrite($ini_schedules, $name, "Hour", $clock[1])
	IniWrite($ini_schedules, $name, "Min", $clock[2])
	IniWrite($ini_schedules, $name, "AMPM", $ampm)
	IniWrite($ini_schedules, $name, "Year", $date_parts[1])
	IniWrite($ini_schedules, $name, "Month", $date_parts[2])
	IniWrite($ini_schedules, $name, "Day", $date_parts[3])
	IniWrite($ini_schedules, $name, "custom_period", $period)
	IniWrite($ini_schedules, $name, "custom_unit", $count)
	IniWriteCheckBoxValue($ini_schedules, $name, "enabled", $enabled_state)
	IniWrite($ini_schedules, $name, "task", $task)
	IniWrite($ini_schedules, $name, "skip_apps", $skip_apps)
	local $last_event = ""
	if $frequency = "Custom" then
		local $due = StringFormat("%04i/%02i/%02i %02i:%02i:00", $date_parts[1], $date_parts[2], $date_parts[3], HumanTimeToHour($clock[1], $ampm), $clock[2])
		if _DateDiff("n", $due, _NowCalc()) >= 1 then $last_event = $due
	endif
	IniWrite($ini_schedules, $name, "last_event", $last_event)
	if not $exists then IniWrite($ini_schedules, $name, "created", _NowCalc())
	if $action = "edit" and $was_enabled = $OFF and $enabled_state = $ON and $frequency = "Custom" then AdvanceCustomScheduleDue($name, _NowCalc(), true)
	ReloadScheduleControlState()
	if ($action = "new" or not $exists) and $configeditor_open then ControlCommand($GUI_configeditor, "", $combo_presets, "AddString", $name)
	local $when = $frequency & " @ " & $time
	if $frequency = "One Date" or $frequency = "Custom" then $when = $frequency & " @ " & $date_parts[1] & "/" & $date_parts[2] & "/" & $date_parts[3] & " " & $time
	if $action = "new" or not $exists then NotifyScheduleSaved($name, $when)
	return true
endfunc


; Announces a new schedule with a mouse-pos tooltip. Reads the schedule
; name and its when line. Returns true.
;
func NotifyScheduleSaved($name, $when)
	if $commands_notify = $OFF or StringLeft($current_trigger, StringLen($SERVER_OPTIONS_TRIGGER_PREFIX)) = $SERVER_OPTIONS_TRIGGER_PREFIX then return true
	DisplayTooltipMessage("New Schedule created:" & $MSG_LF & $name & $MSG_LF & $when, 3000, $TIP_TITLE)
	return true
endfunc


; Announces a deleted schedule with a mouse-pos tooltip. Reads the schedule
; name. Returns true.
;
func NotifyScheduleDeleted($name)
	if $commands_notify = $OFF or StringLeft($current_trigger, StringLen($SERVER_OPTIONS_TRIGGER_PREFIX)) = $SERVER_OPTIONS_TRIGGER_PREFIX then return true
	DisplayTooltipMessage("Schedule deleted:" & $MSG_LF & $name, 3000, $TIP_TITLE)
	return true
endfunc

; Past tense for a *Control() action word. Reads the lowercase action;
; returns added, deleted, enabled, disabled or toggled, else updated.
; The *Control() notifiers share this so new actions stay silent only
; by falling through to updated, never by crashing.
func ControlNotifyVerb($action)
	switch $action
		case "new"
			return "added"
		case "delete"
			return "deleted"
		case "enable"
			return "enabled"
		case "disable"
			return "disabled"
		case "toggle"
			return "toggled"
	endswitch
	return "updated"
endfunc


; Announces a Sentinel change with a mouse-pos tooltip. Reads the action
; and final name; honors the notify switch. Returns true.
func NotifySentinelChanged($action, $name)
	if $commands_notify = $OFF or StringLeft($current_trigger, StringLen($SERVER_OPTIONS_TRIGGER_PREFIX)) = $SERVER_OPTIONS_TRIGGER_PREFIX then return true
	DisplayTooltipMessage("Sentinel " & ControlNotifyVerb($action) & ":" & $MSG_LF & $name, 3000, $TIP_TITLE)
	return true
endfunc


; Announces a HotKey change with a mouse-pos tooltip. Reads the action
; and friendly key text; honors the notify switch. Returns true.
func NotifyHotKeyChanged($action, $display)
	if $commands_notify = $OFF or StringLeft($current_trigger, StringLen($SERVER_OPTIONS_TRIGGER_PREFIX)) = $SERVER_OPTIONS_TRIGGER_PREFIX then return true
	DisplayTooltipMessage("HotKey " & ControlNotifyVerb($action) & ":" & $MSG_LF & $display, 3000, $TIP_TITLE)
	return true
endfunc


; Announces a Trigger change with a mouse-pos tooltip. Reads the action
; and target text; honors the notify switch. Returns true.
func NotifyTriggerChanged($action, $display)
	if $commands_notify = $OFF or StringLeft($current_trigger, StringLen($SERVER_OPTIONS_TRIGGER_PREFIX)) = $SERVER_OPTIONS_TRIGGER_PREFIX then return true
	DisplayTooltipMessage("Trigger " & ControlNotifyVerb($action) & ":" & $MSG_LF & $display, 3000, $TIP_TITLE)
	return true
endfunc




; The last wizard dialog's spot, so later dialogs open where the user put the
; previous one. Auto-centre until a dialog is moved.
global $wizard_spot[2] = [-1, -1]

; The spot for a wizard dialog: its own stored position, else the last
; wizard dialog's spot, else auto-centre. $prefix selects the dialog's own
; storage ("inputbox_" or "msgbox_").
func WizardSpot($prefix)
	NoteWizardSpot($prefix)
	return $wizard_spot
endfunc




; Remembers a wizard dialog's stored spot for later dialogs. Returns false
; with nothing stored, as after a cancelled input box. Used after every
; wizard step.
func NoteWizardSpot($prefix)
	local $base = CleanPrefName("New Schedule")
	local $x = WindowPositionCoord(IniRead($ini_path, $app_name, $prefix & $base & "_x", -1), "x")
	local $y = WindowPositionCoord(IniRead($ini_path, $app_name, $prefix & $base & "_y", -1), "y")
	if $x == "" then $x = -1
	if $y == "" then $y = -1
	if $x = -1 and $y = -1 then return false
	local $spot[2] = [$x, $y]
	$wizard_spot = $spot
	return true
endfunc




; Picks a schedule date from a month calendar. Anything unparseable starts
; at today. Returns "YYYY/M/D", or false on cancel.
; Used by the NewSchedule() wizard date step.
func PickScheduleDate($default="")
	local $year = @YEAR
	local $month = @MON
	local $day = @MDAY
	if StringRegExp($default, "^\d{4}/\d{1,2}/\d{1,2}$") then
		local $bits = StringSplit($default, "/")
		$year = Number($bits[1])
		$month = Number($bits[2])
		$day = Number($bits[3])
	endif
	local $previous_event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $previous_coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $parent = 0
	if IsHWnd($GUI_configeditor) then $parent = $GUI_configeditor
	local $date_spot = WizardSpot("msgbox_")
	local $dialog_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $dialog_ratio = $dialog_face[1]/8.5
	local $dialog = GUICreate("New Schedule", Int((300)*$dialog_ratio), Int((300)*$dialog_ratio), $date_spot[0], $date_spot[1], BitOr($WS_CAPTION, $WS_POPUP, $WS_SYSMENU), $WS_EX_TOPMOST, $parent)
	GUISetFont($dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0], $dialog)
	local $calendar = GUICtrlCreateMonthCal("", Int((12)*$dialog_ratio), Int((10)*$dialog_ratio), Int((200)*$dialog_ratio), Int((160)*$dialog_ratio))
	GUISetState(@SW_SHOW, $dialog)
	local $cal_w = _GUICtrlMonthCal_GetMinReqWidth($calendar)
	local $cal_h = _GUICtrlMonthCal_GetMinReqHeight($calendar)
	GUICtrlSetPos($calendar, Int(12*$dialog_ratio), Int(10*$dialog_ratio), $cal_w, $cal_h)
	local $need_w = $cal_w+Int(24*$dialog_ratio)
	if $need_w < Int(168*$dialog_ratio) then $need_w = Int(168*$dialog_ratio)
	local $button_y = Int(18*$dialog_ratio)+$cal_h
	local $need_h = $button_y+Int(35*$dialog_ratio)
	local $outer = WinGetPos($dialog)
	local $client = WinGetClientSize($dialog)
	WinMove($dialog, "", default, default, $outer[2]+$need_w-$client[0], $outer[3]+$need_h-$client[1])
	_GUICtrlMonthCal_SetCurSel(GUICtrlGetHandle($calendar), $year, $month, $day)
	local $button_cancel = GUICtrlCreateButton("Cancel", $need_w-Int(132*$dialog_ratio), $button_y, Int(56*$dialog_ratio), Int(23*$dialog_ratio))
	local $button_ok = GUICtrlCreateButton("OK", $need_w-Int(68*$dialog_ratio), $button_y, Int(56*$dialog_ratio), Int(23*$dialog_ratio), $BS_DEFPUSHBUTTON)
	local $accelerators[1][2] = [["{ESC}", $button_cancel]]
	GUISetAccelerators($accelerators, $dialog)
	local $return = false
	local $error = 1
	
	while true
		Sleep(10)
		switch GUIGetMsg()
			case $GUI_EVENT_CLOSE, $button_cancel
				exitloop
			case $button_ok
				local $picked = _GUICtrlMonthCal_GetCurSel(GUICtrlGetHandle($calendar))
				$return = DllStructGetData($picked, "Year") & "/" & DllStructGetData($picked, "Month") & "/" & DllStructGetData($picked, "Day")
				$error = 0
				exitloop
		endswitch
	wend
	
	DialogSavePos("New Schedule", WinGetPos($dialog))
	NoteWizardSpot("msgbox_")
	GUIDelete($dialog)
	AutoItSetOption("GUICoordMode", $previous_coord_mode)
	AutoItSetOption("GUIOnEventMode", $previous_event_mode)
	return SetError($error, 0, $return)
endfunc




; Picks a schedule time with hour, minute and am/pm selectors plus a Now
; button for the current moment, mirroring the schedules tab time block.
; Anything unparseable starts at 9:00am. Returns "H:MMam/pm", or false on
; cancel. Used by the NewSchedule() wizard time step.
func PickScheduleTime($default="9:00am")
	local $hour = "9"
	local $minute = "00"
	local $ampm = "am"
	local $clean = StringLower(StringStripWS($default, $STR_STRIPALL))
	if StringRegExp($clean, "^(?:0?[1-9]|1[0-2]):[0-5][0-9](?:am|pm)$") then
		local $bits = StringSplit(StringTrimRight($clean, 2), ":")
		$hour = String(Int($bits[1]))
		$minute = $bits[2]
		$ampm = StringRight($clean, 2)
	endif
	local $previous_event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $previous_coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $parent = 0
	if IsHWnd($GUI_configeditor) then $parent = $GUI_configeditor
	local $time_spot = WizardSpot("msgbox_")
	local $dialog_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $input_face = ReadFontPrefs("inputbox_font", $INPUTBOX_FONT_DEFAULT)
	local $dialog_ratio = $dialog_face[1]/8.5
	if $input_face[1] > $dialog_face[1] then $dialog_ratio = $input_face[1]/8.5
	local $dialog = GUICreate("New Schedule", Int((300)*$dialog_ratio), Int((104)*$dialog_ratio), $time_spot[0], $time_spot[1], BitOr($WS_CAPTION, $WS_POPUP, $WS_SYSMENU), $WS_EX_TOPMOST, $parent)
	GUISetFont($dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0], $dialog)
	GUICtrlCreateLabel("Choose a time for your schedule:", Int((12)*$dialog_ratio), Int((8)*$dialog_ratio), Int((276)*$dialog_ratio), Int((16)*$dialog_ratio))
	local $combo_hour = GUICtrlCreateCombo($hour, Int((12)*$dialog_ratio), Int((30)*$dialog_ratio), Int((48)*$dialog_ratio), Int((22)*$dialog_ratio), $CBS_DROPDOWNLIST)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	for $i = 1 to 12
		GUICtrlSetData($combo_hour, String($i))
	next
	GUICtrlSetData($combo_hour, $hour)
	GUICtrlCreateLabel(":", Int((64)*$dialog_ratio), Int((30)*$dialog_ratio), Int((12)*$dialog_ratio), Int((22)*$dialog_ratio))
	local $combo_min = GUICtrlCreateCombo($minute, Int((80)*$dialog_ratio), Int((30)*$dialog_ratio), Int((48)*$dialog_ratio), Int((22)*$dialog_ratio), $CBS_DROPDOWNLIST)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	for $i = 0 to 59
		GUICtrlSetData($combo_min, StringFormat("%02d", $i))
	next
	GUICtrlSetData($combo_min, $minute)
	local $combo_ampm = GUICtrlCreateCombo($ampm, Int((132)*$dialog_ratio), Int((30)*$dialog_ratio), Int((52)*$dialog_ratio), Int((22)*$dialog_ratio), $CBS_DROPDOWNLIST)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetData($combo_ampm, "am")
	GUICtrlSetData($combo_ampm, "pm")
	GUICtrlSetData($combo_ampm, $ampm)
	local $button_now = GUICtrlCreateButton("Now", Int((192)*$dialog_ratio), Int((30)*$dialog_ratio), Int((60)*$dialog_ratio), Int((22)*$dialog_ratio))
	local $button_cancel = GUICtrlCreateButton("Cancel", Int((168)*$dialog_ratio), Int((72)*$dialog_ratio), Int((56)*$dialog_ratio), Int((23)*$dialog_ratio))
	local $button_ok = GUICtrlCreateButton("OK", Int((232)*$dialog_ratio), Int((72)*$dialog_ratio), Int((56)*$dialog_ratio), Int((23)*$dialog_ratio), $BS_DEFPUSHBUTTON)
	local $accelerators[1][2] = [["{ESC}", $button_cancel]]
	GUISetAccelerators($accelerators, $dialog)
	GUISetState(@SW_SHOW, $dialog)
	local $return = false
	local $error = 1
	
	while true
		Sleep(10)
		switch GUIGetMsg()
			case $GUI_EVENT_CLOSE, $button_cancel
				exitloop
			case $button_now
				local $now = HourToHumanTime(@HOUR)
				ControlCommand($dialog, "", $combo_hour, "SelectString", $now[0])
				ControlCommand($dialog, "", $combo_min, "SelectString", @MIN)
				ControlCommand($dialog, "", $combo_ampm, "SelectString", $now[1])
			case $button_ok
				$return = GUICtrlRead($combo_hour) & ":" & GUICtrlRead($combo_min) & GUICtrlRead($combo_ampm)
				$error = 0
				exitloop
		endswitch
	wend
	
	DialogSavePos("New Schedule", WinGetPos($dialog))
	NoteWizardSpot("msgbox_")
	GUIDelete($dialog)
	AutoItSetOption("GUICoordMode", $previous_coord_mode)
	AutoItSetOption("GUIOnEventMode", $previous_event_mode)
	return SetError($error, 0, $return)
endfunc




; Picks a custom repeat interval with count and unit selectors. The count
; list follows the unit, so only valid pairings can be picked. Anything
; unparseable starts at 1 Days. Returns "N Unit", or false on cancel. Used
; by the NewSchedule() wizard repeat step.
func PickScheduleRepeat($default="")
	local $repeat_units[7] = [6, "Minutes", "Hours", "Days", "Weeks", "Months", "Years"]
	local $count = 1
	local $unit = "Days"
	local $clean = StringStripWS($default, $STR_STRIP_ENDS)
	if StringRegExp($clean, "(?i)^[1-9][0-9]* (Minutes|Hours|Days|Weeks|Months|Years)$") then
		local $bits = StringSplit($clean, " ")
		$count = Number($bits[1])
		$unit = StringUpper(StringLeft($bits[2], 1)) & StringLower(StringMid($bits[2], 2))
	endif
	local $previous_event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $previous_coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $parent = 0
	if IsHWnd($GUI_configeditor) then $parent = $GUI_configeditor
	local $repeat_spot = WizardSpot("msgbox_")
	local $dialog_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $input_face = ReadFontPrefs("inputbox_font", $INPUTBOX_FONT_DEFAULT)
	local $dialog_ratio = $dialog_face[1]/8.5
	if $input_face[1] > $dialog_face[1] then $dialog_ratio = $input_face[1]/8.5
	local $dialog = GUICreate("New Schedule", Int((300)*$dialog_ratio), Int((104)*$dialog_ratio), $repeat_spot[0], $repeat_spot[1], BitOr($WS_CAPTION, $WS_POPUP, $WS_SYSMENU), $WS_EX_TOPMOST, $parent)
	GUISetFont($dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0], $dialog)
	GUICtrlCreateLabel("Choose how often your schedule repeats:", Int((12)*$dialog_ratio), Int((8)*$dialog_ratio), Int((276)*$dialog_ratio), Int((16)*$dialog_ratio))
	GUICtrlCreateLabel("Every:", Int((12)*$dialog_ratio), Int((38)*$dialog_ratio), Int((40)*$dialog_ratio), Int((22)*$dialog_ratio))
	local $combo_count = GUICtrlCreateCombo("", Int((48)*$dialog_ratio), Int((34)*$dialog_ratio), Int((60)*$dialog_ratio), Int((22)*$dialog_ratio), $CBS_DROPDOWNLIST)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	local $combo_unit = GUICtrlCreateCombo("", Int((116)*$dialog_ratio), Int((34)*$dialog_ratio), Int((120)*$dialog_ratio), Int((22)*$dialog_ratio), $CBS_DROPDOWNLIST)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	for $i = 1 to $repeat_units[0]
		GUICtrlSetData($combo_unit, $repeat_units[$i])
	next
	GUICtrlSetData($combo_unit, $unit)
	local $last_unit = ""
	local $button_cancel = GUICtrlCreateButton("Cancel", Int((168)*$dialog_ratio), Int((69)*$dialog_ratio), Int((56)*$dialog_ratio), Int((23)*$dialog_ratio))
	local $button_ok = GUICtrlCreateButton("OK", Int((232)*$dialog_ratio), Int((69)*$dialog_ratio), Int((56)*$dialog_ratio), Int((23)*$dialog_ratio), $BS_DEFPUSHBUTTON)
	local $accelerators[1][2] = [["{ESC}", $button_cancel]]
	GUISetAccelerators($accelerators, $dialog)
	GUISetState(@SW_SHOW, $dialog)
	local $return = false
	local $error = 1
	
	while true
	
		Sleep(10)
		
		local $picked_unit = GUICtrlRead($combo_unit)
		
		if $picked_unit <> $last_unit then
			$last_unit = $picked_unit
			local $max_count = 100
			if $picked_unit = "Minutes" then $max_count = 59
			if $picked_unit = "Hours" then $max_count = 24
			GUICtrlSetData($combo_count, "")
			for $i = 1 to $max_count
				GUICtrlSetData($combo_count, String($i))
			next
			if $count > $max_count then $count = $max_count
			GUICtrlSetData($combo_count, String($count))
		endif
		
		switch GUIGetMsg()
			case $GUI_EVENT_CLOSE, $button_cancel
				exitloop
			case $button_ok
				$return = GUICtrlRead($combo_count) & " " & GUICtrlRead($combo_unit)
				$error = 0
				exitloop
		endswitch
	wend
	
	DialogSavePos("New Schedule", WinGetPos($dialog))
	NoteWizardSpot("msgbox_")
	GUIDelete($dialog)
	AutoItSetOption("GUICoordMode", $previous_coord_mode)
	AutoItSetOption("GUIOnEventMode", $previous_event_mode)
	return SetError($error, 0, $return)
endfunc




; Picks schedule skip apps with a text input plus a Pick button for
; programs. Appends each picked program after a semicolon, ready to use.
; Blank means no skipping. Returns the list, or false on cancel. Used by
; the NewSchedule() wizard skip step.
func PickSkipApps($default="")
	local $previous_event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $previous_coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $parent = 0
	if IsHWnd($GUI_configeditor) then $parent = $GUI_configeditor
	local $skip_spot = WizardSpot("msgbox_")
	local $dialog_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $input_face = ReadFontPrefs("inputbox_font", $INPUTBOX_FONT_DEFAULT)
	local $dialog_ratio = $dialog_face[1]/8.5
	if $input_face[1] > $dialog_face[1] then $dialog_ratio = $input_face[1]/8.5
	local $dialog = GUICreate("New Schedule", Int((400)*$dialog_ratio), Int((104)*$dialog_ratio), $skip_spot[0], $skip_spot[1], BitOr($WS_CAPTION, $WS_POPUP, $WS_SYSMENU), $WS_EX_TOPMOST, $parent)
	GUISetFont($dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0], $dialog)
	GUICtrlCreateLabel("Skip while these apps are at the front (blank for none):", Int((12)*$dialog_ratio), Int((8)*$dialog_ratio), Int((376)*$dialog_ratio), Int((16)*$dialog_ratio))
	local $input_skip = GUICtrlCreateInput($default, Int((12)*$dialog_ratio), Int((30)*$dialog_ratio), Int((376)*$dialog_ratio), Int((22)*$dialog_ratio))
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	local $button_pick = GUICtrlCreateButton("Pick", Int((268)*$dialog_ratio), Int((68)*$dialog_ratio), Int((56)*$dialog_ratio), Int((23)*$dialog_ratio))
	GUICtrlSetTip(-1, "Choose a program to skip this schedule while it runs.")
	local $button_cancel = GUICtrlCreateButton("Cancel", Int((12)*$dialog_ratio), Int((68)*$dialog_ratio), Int((60)*$dialog_ratio), Int((23)*$dialog_ratio))
	local $button_ok = GUICtrlCreateButton("OK", Int((332)*$dialog_ratio), Int((68)*$dialog_ratio), Int((56)*$dialog_ratio), Int((23)*$dialog_ratio), $BS_DEFPUSHBUTTON)
	local $accelerators[1][2] = [["{ESC}", $button_cancel]]
	GUISetAccelerators($accelerators, $dialog)
	GUISetState(@SW_SHOW, $dialog)
	local $return = false
	local $error = 1
	while true
		Sleep(10)
		switch GUIGetMsg()
			case $GUI_EVENT_CLOSE, $button_cancel
				exitloop
			case $button_pick
				local $start_dir = KeyBindIniRead($ini_path, $my_name, "skip_pick_dir", @ProgramFilesDir)
				if not FileExists($start_dir) then $start_dir = @ProgramFilesDir
				local $chosen_path = FileOpenDialog("Choose a program:", $start_dir, "Programs (*.exe)", 1, "", $dialog)
				if @error or $chosen_path = "" then continueloop
				IniWrite($ini_path, $my_name, "skip_pick_dir", GetParent($chosen_path))
				local $exe = GetFileNameFromPath($chosen_path)
				if $exe = "" then continueloop
				local $current = StringStripWS(GUICtrlRead($input_skip), $STR_STRIP_ENDS)
				if $current <> "" and StringRight($current, 1) <> ";" then $current &= ";"
				GUICtrlSetData($input_skip, $current & $exe)
			case $button_ok
				$return = StringStripWS(GUICtrlRead($input_skip), $STR_STRIP_ENDS)
				$error = 0
				exitloop
		endswitch
	wend
	DialogSavePos("New Schedule", WinGetPos($dialog))
	NoteWizardSpot("msgbox_")
	GUIDelete($dialog)
	AutoItSetOption("GUICoordMode", $previous_coord_mode)
	AutoItSetOption("GUIOnEventMode", $previous_event_mode)
	return SetError($error, 0, $return)
endfunc




; Asks one schedule field with an input box, looping until something is
; typed. Blank entries pass at once when allowed, as with skip_apps.
; Cancel returns false. Used by the NewSchedule() wizard steps.
func AskScheduleField($title, $prompt, $default="", $allow_empty=false)
	local $field_spot = WizardSpot("inputbox_")
	while true
		local $answer = CorzFancyInputBox($title, $prompt, $default, "", default, default, $field_spot[0], $field_spot[1])
		if @error then return SetError(1, 0, false)
		NoteWizardSpot("inputbox_")
		$answer = StringStripWS($answer, $STR_STRIP_ENDS)
		if $answer <> "" or $allow_empty then return $answer
	wend
endfunc




; Walks the user through a brand new schedule: name, frequency, date and
; time, repeat, task, skip list, then enabled. Every step accepts a
; NewSchedule(Name|frequency=..|date=..|time=..|repeat=..|task=..|skip_apps=..|enabled=..)
; parameter: supplied and valid skips that dialog, missing asks with the
; value pre-filled. Cancel at any step saves nothing; one ScheduleControl()
; call validates and writes at the end, so the wizard never accepts what the
; command would reject. Returns the schedule name, or false.
func NewSchedule(byref $command)
	TrimCommandLine($command, true)
	local $seq_opened = BeginHookSeq()
	local $parts = StringSplit($command, "|", $STR_ENTIRESPLIT)
	local $name = ""
	local $first = 2
	if $parts[0] < 1 or StringInStr($parts[1], "=") then $first = 1
	if $first = 2 then $name = StringStripWS($parts[1], $STR_STRIP_ENDS)
	local $supplied[]
	for $i = $first to $parts[0]
		local $split_at = StringInStr($parts[$i], "=")
		if not $split_at then
			EndHookSeq($seq_opened)
			return SetError(1, 0, false)
		endif
		local $key = StringLower(StringStripWS(StringLeft($parts[$i], $split_at-1), $STR_STRIP_ENDS))
		if MapExists($supplied, $key) then
			EndHookSeq($seq_opened)
			return SetError(1, 0, false)
		endif
		$supplied[$key] = StringMid($parts[$i], $split_at+1)
		if $key = "task" then
			for $j = $i+1 to $parts[0]
				$supplied[$key] &= "|" & $parts[$j]
			next
			exitloop
		endif
	next
	while $name = "" or StringRegExp($name, "[\[\]\r\n]")
		$name = AskScheduleField("New Schedule", "Name this schedule:", $name)
		if @error then
			EndHookSeq($seq_opened)
			return SetError(1, 0, false)
		endif
	wend
	if IsArray(KeyBindIniReadSection($ini_schedules, $name)) then
		EndHookSeq($seq_opened)
		return SetError(2, 0, false)
	endif
	local $frequency = ""
	if MapExists($supplied, "frequency") then
		for $i = 1 to $frequencies[0]
			if StringLower($supplied["frequency"]) = StringLower($frequencies[$i]) then $frequency = $frequencies[$i]
		next
	endif
	if $frequency = "" then
		local $freq_buttons[1] = [0]
		redim $freq_buttons[$frequencies[0]+1]
		$freq_buttons[0] = $frequencies[0]
		for $i = 1 to $frequencies[0]
			$freq_buttons[$i] = $frequencies[$i]
		next
		local $freq_spot = WizardSpot("msgbox_")
		local $picked = UserDialog("New Schedule", "How often should '" & $name & "' run?", $freq_buttons, $freq_spot[0], $freq_spot[1])
		NoteWizardSpot("msgbox_")
		if @error or $picked < 1 or $picked > $frequencies[0] then
			EndHookSeq($seq_opened)
			return SetError(1, 0, false)
		endif
		$frequency = $frequencies[$picked]
	endif
	local $date = ""
	if MapExists($supplied, "date") then $date = StringStripWS($supplied["date"], $STR_STRIP_ENDS)
	if $frequency = "One Date" or $frequency = "Custom" then
		if $date = "" or not StringRegExp($date, "^\d{4}/\d{1,2}/\d{1,2}$") then
			$date = PickScheduleDate($date)
			if @error then
				EndHookSeq($seq_opened)
				return SetError(1, 0, false)
			endif
		endif
	endif
	local $time = ""
	if MapExists($supplied, "time") then $time = StringStripWS($supplied["time"], $STR_STRIP_ENDS)
	if $time = "" or not StringRegExp(StringLower(StringStripWS($time, $STR_STRIPALL)), "^(?:0?[1-9]|1[0-2]):[0-5][0-9](?:am|pm)$") then
		$time = PickScheduleTime($time)
		if @error then
			EndHookSeq($seq_opened)
			return SetError(1, 0, false)
		endif
	endif
	local $repeat = ""
	if MapExists($supplied, "repeat") then $repeat = StringStripWS($supplied["repeat"], $STR_STRIP_ENDS)
	if $frequency = "Custom" then
		if $repeat = "" or not StringRegExp($repeat, "(?i)^[1-9][0-9]* (Minutes|Hours|Days|Weeks|Months|Years)$") then
			$repeat = PickScheduleRepeat($repeat)
			if @error then
				EndHookSeq($seq_opened)
				return SetError(1, 0, false)
			endif
		endif
	endif
	local $task = ""
	if MapExists($supplied, "task") then $task = $supplied["task"]
	if $task = "" then
		$task = EditTaskValue("", $HOTKEY, 0, $name)
		if @error then
			EndHookSeq($seq_opened)
			return SetError(1, 0, false)
		endif
	endif
	local $skip_apps = ""
	if MapExists($supplied, "skip_apps") then
		$skip_apps = $supplied["skip_apps"]
	else
		$skip_apps = PickSkipApps("")
		if @error then
			EndHookSeq($seq_opened)
			return SetError(1, 0, false)
		endif
	endif
	local $enabled = "true"
	if not MapExists($supplied, "enabled") or $supplied["enabled"] = "" or ParseCommandBool($supplied["enabled"]) = $STATE_INVALID then
		local $enable_buttons[3] = [2, "Yes", "No"]
		local $enable_spot = WizardSpot("msgbox_")
		local $enable_choice = UserDialog("New Schedule", "Switch '" & $name & "' on at once?", $enable_buttons, $enable_spot[0], $enable_spot[1])
		NoteWizardSpot("msgbox_")
		if @error or ($enable_choice <> 1 and $enable_choice <> 2) then
			EndHookSeq($seq_opened)
			return SetError(1, 0, false)
		endif
		if $enable_choice = 1 then
			$enabled = "true"
		else
			$enabled = "false"
		endif
	else
		$enabled = $supplied["enabled"]
	endif
	local $schedule_command = "new|" & $name & "|frequency=" & $frequency
	if $frequency = "One Date" or $frequency = "Custom" then $schedule_command &= "|date=" & $date
	$schedule_command &= "|time=" & $time
	if $frequency = "Custom" then $schedule_command &= "|repeat=" & $repeat
	$schedule_command &= "|enabled=" & $enabled
	if $skip_apps <> "" then $schedule_command &= "|skip_apps=" & $skip_apps
	$schedule_command &= "|task=" & $task
	; ScheduleControl() unwraps its own command, so hand it the full call.
	if not ScheduleControl("ScheduleControl(" & $schedule_command & ")") then
		EndHookSeq($seq_opened)
		return SetError(3, 0, false)
	endif
	EndHookSeq($seq_opened)
	return $name
endfunc



; Writes one existing schedule's enabled state and updates the loaded presets.
; A disabled Custom schedule starts a fresh interval when enabled. Returns
; false for an invalid state or a failed INI write.
;
func SetScheduleControlEnabled($name, $enabled_text)
	if $enabled_text = "" then return false
	local $enabled_state = ParseCommandBool($enabled_text)
	if $enabled_state = $STATE_INVALID then return false
	local $stored_text = "false"
	if $enabled_state = $ON then $stored_text = "true"
	if $enabled_state = $ON and IniReadCheckBoxValue($ini_schedules, $name, "enabled", $ON) = $OFF then
		if KeyBindIniRead($ini_schedules, $name, "frequency", "") = "Custom" and not AdvanceCustomScheduleDue($name, _NowCalc(), true) then return false
	endif
	if not IniWrite($ini_schedules, $name, "enabled", $stored_text) then return false
	ReloadScheduleControlState()
	return true
endfunc



; Reloads schedule arrays after a command while retaining run guards for
; schedules that were already loaded. Rebuilds the visible schedules combo
; when the editor shows that tab; other tabs reload on next visit. Takes an
; optional refresh flag, false skips the immediate rebuild for callers that
; refill the combo themselves. Returns no value.
;
func ReloadScheduleControlState($refresh_ui=true)
	local $was_primed[]
	if IsArray($preset_names) then
		for $i = 1 to $preset_names[0]
			$was_primed[$preset_names[$i]] = $primed[$i]
		next
	endif
	GetSchedules()
	for $i = 1 to $preset_names[0]
		if MapExists($was_primed, $preset_names[$i]) then $primed[$i] = $was_primed[$preset_names[$i]]
	next
	if $configeditor_open and $current_preset <> "" then $schedule_preset_index = GetPresetIndex($current_preset)
	if $configeditor_open then
		$tab_refresh_required[$SCHEDULES_TAB] = true
		if $refresh_ui then
			$tab_data_stale[$SCHEDULES_TAB] = true
			if $current_tab = $SCHEDULES_TAB and not HasChanged(1, $pref_size-1) then RefreshPresetsCombo()
		endif
	endif
endfunc



; Master Switch.
;
; Enable/disable the master schedules_enabled switch and associated GUI elements.
; This can be switched outside the GUI, hence we check for $configeditor_open before
; performing certain actions.
func MasterSwitch($set_state)

	debug("", @ScriptLineNumber, 3)
	debug("MasterSwitch()", @ScriptLineNumber, 3)

	if $schedules_enabled = $OFF and $set_state = $ON then CatchUpEnabledCustomSchedules()
	if $schedules_enabled <> $set_state then $last_schedule_check = "" ; exclude disabled intervals, retain history on UI refresh
	$schedules_enabled = $set_state
	if $configeditor_open then ; in case from tray.
		GUICtrlSetState($check_master_enabled, $schedules_enabled)
		GUICtrlSetData($check_master_enabled, "Master " & Human($schedules_enabled) & ".")
	endif
endfunc




; Writes one schedule preset's time, date, frequency and enabled flag from memory
; to the schedules ini. Used when a schedule is saved in the editor/ScheduleControl().
;
func SaveSchedule(byref $my_index, byref $new_schedule_name)

	debug("", @ScriptLineNumber, 3)
	debug("SaveSchedule()", @ScriptLineNumber, 3)

	IniWrite($ini_schedules, $preset_names[$my_index], "Hour", $presets[$my_index][1])
	IniWrite($ini_schedules, $preset_names[$my_index], "Min", $presets[$my_index][2])
	IniWrite($ini_schedules, $preset_names[$my_index], "AMPM", $presets[$my_index][3])
	IniWrite($ini_schedules, $preset_names[$my_index], "Month", $presets[$my_index][4])
	IniWrite($ini_schedules, $preset_names[$my_index], "Day", $presets[$my_index][5])
	IniWrite($ini_schedules, $preset_names[$my_index], "Year", $presets[$my_index][6])

	IniWriteCheckBoxValue($ini_schedules, $preset_names[$my_index], "enabled", $presets[$my_index][7])

	IniWrite($ini_schedules, $preset_names[$my_index], "frequency", $presets[$my_index][10])

	IniWrite($ini_schedules, $preset_names[$my_index], "custom_period", $presets[$my_index][14])
	IniWrite($ini_schedules, $preset_names[$my_index], "custom_unit", $presets[$my_index][15])
	IniWrite($ini_schedules, $preset_names[$my_index], "task", $presets[$my_index][19])
	IniWrite($ini_schedules, $preset_names[$my_index], "skip_apps", $presets[$my_index][20])

	IniWrite($ini_path, $my_name, "current_preset", $new_schedule_name)
	local $last_event = ""
	if $presets[$my_index][10] = "Custom" then
		local $due = StringFormat("%04i/%02i/%02i %02i:%02i:00", $presets[$my_index][6], $presets[$my_index][4], $presets[$my_index][5], _
			HumanTimeToHour($presets[$my_index][1], $presets[$my_index][3]), $presets[$my_index][2])
		if _DateIsValid(StringLeft($due, 10)) and _DateDiff("n", $due, _NowCalc()) >= 1 then $last_event = $due
	endif
	IniWrite($ini_schedules, $preset_names[$my_index], "last_event", $last_event)

	; Creation stamp stops a schedule made for earlier today counting as missed on restart.
	if KeyBindIniRead($ini_schedules, $preset_names[$my_index], "created", "") = "" then
		IniWrite($ini_schedules, $preset_names[$my_index], "created", _NowCalc())
	endif
endfunc




; Import Schedules.
;
;2do. notification on nothing imported
; Append one schedule's task value as a safety row ([task, value, section]).
func SafetyRowsAddSchedule(byref $safety_items, $import_file, $section_name)
	local $safety_section = KeyBindIniReadSection($import_file, $section_name)
	if not IsArray($safety_section) then return false
	for $j = 1 to $safety_section[0][0]
		if $safety_section[$j][0] <> "task" then continueloop
		local $safety_count = $safety_items[0][0]+1
		ReDim $safety_items[$safety_count+1][3]
		$safety_items[0][0] = $safety_count
		$safety_items[$safety_count][0] = "task"
		$safety_items[$safety_count][1] = $safety_section[$j][1]
		$safety_items[$safety_count][2] = $section_name
	next
	return true
endfunc



; Import one schedules file. $parent of 0 means no owner.
func ImportSchedules(byref $import_file, $parent=0)

	debug("", @ScriptLineNumber, 3)
	debug("ImportSchedules()", @ScriptLineNumber, 3)

	local $schedule_score = 0
	local $got_schedules = false
	local $schedule_conflicts = ""
	local $schedule_imports[1] = [0]
	local $safety_items[1][3] = [[0]]

	if $import_file <> "" then
		local $ini_sections = KeyBindIniReadSectionNames($import_file)
		if not IsArray($ini_sections) then return

		; A more thorough method.
		;
		; This method enables dragging of *any* type of preset file. It interrogates the file, and
		; adds whatever presets it finds to the correct ini. This even works if the presets are all
		; mixed up in a single file, a-la "collection".

		; Currently, there is only one section: schedules. But the framework is here
		; for infinite sections, all interrogated and imported separately.
		; See corz cock source for a more complete version.

		for $i = 1 to $ini_sections[0]
			local $ini_section = KeyBindIniReadSection($import_file, $ini_sections[$i])
			if not IsArray($ini_section) then continueloop

			; Run through each ini setting, see what we have.
			for $j = 0 to uBound($ini_section)-1
				switch $ini_section[$j][0]
					; To be valid, a schedule MUST have at least.
					; Frequency, Hour, Min, and AMPM
					case "Dates"
						$ini_section[$j][0] = "frequency"
						continuecase

					case "frequency"
						$schedule_score += 1

					case "Hour"
						$schedule_score += 1

					case "Min"
						$schedule_score += 1

					case "AMPM"
						$schedule_score += 1
				endswitch
			next

			; Now check the totals.
			select
				case $schedule_score = 4 ; four criteria satisfied
					if InArray($preset_names, $ini_sections[$i]) then
						if $schedule_conflicts then $schedule_conflicts &= @LF
						$schedule_conflicts &= $ini_sections[$i]
						SafetyRowsAddSchedule($safety_items, $import_file, $ini_sections[$i])
					else
						local $schedule_count = $schedule_imports[0]+1
						ReDim $schedule_imports[$schedule_count+1]
						$schedule_imports[0] = $schedule_count
						$schedule_imports[$schedule_count] = $ini_sections[$i]
					endif
			endselect

			$schedule_score = 0
		next

		; Safety first: dangerous commands stop the import before anything is written.
		for $i = 1 to $schedule_imports[0]
			SafetyRowsAddSchedule($safety_items, $import_file, $schedule_imports[$i])
		next
		if $safety_items[0][0] then
			local $no_conflicts[1][3] = [[0]]
			if not ImportSafetyGate($safety_items, $no_conflicts, $parent) then return
		endif
		if $schedule_imports[0] then
			for $i = 1 to $schedule_imports[0]
				local $write_section = KeyBindIniReadSection($import_file, $schedule_imports[$i])
				if not IsArray($write_section) then continueloop
				for $j = 1 to $write_section[0][0]
					if $write_section[$j][0] = "Dates" then $write_section[$j][0] = "frequency"
				next
				IniWriteSection($ini_schedules, $schedule_imports[$i], $write_section)

				if KeyBindIniRead($ini_schedules, $schedule_imports[$i], "created", "") = "" then
					IniWrite($ini_schedules, $schedule_imports[$i], "created", _NowCalc())
				endif

				if IsHWnd($GUI_configeditor) then
					ControlCommand($GUI_configeditor, "", $combo_presets, "AddString", $schedule_imports[$i])
					ControlCommand($GUI_configeditor, "", $combo_presets, "SelectString", $schedule_imports[$i])
				endif
				$got_schedules = true
			next
		endif

		if $schedule_conflicts then
			local $do_schedule_overwrite = 0

			if IniReadCheckBoxValue($ini_path, $my_name, "import_always_overwrites_tasks", $OFF) = $ON then
				$do_schedule_overwrite = true
			else
				local $schedule_choices[3] = [2, "No. Keep my old schedules!", "Yes, Overwrite!"]
				$do_schedule_overwrite = UserDialog("Overwrite Schedules?", "Some imported schedules conflict with existing schedules." & _
					$MSG_LF & $MSG_LF & $schedule_conflicts & $MSG_LF & $MSG_LF & "Do you wish to overwrite the existing schedules?", _
					$schedule_choices, default, default, 0, true, true, true, $HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, $ini_path, $my_name, true, true, "shell32.dll", -237, $parent, 2) = 2
			endif

			if $do_schedule_overwrite then
				local $conflict_split = StringSplit($schedule_conflicts, @LF)

				for $c = 1 to $conflict_split[0]
					local $conflict_section = KeyBindIniReadSection($import_file, $conflict_split[$c])

					if IsArray($conflict_section) then
						IniWriteSection($ini_schedules, $conflict_split[$c], $conflict_section)

						if KeyBindIniRead($ini_schedules, $conflict_split[$c], "created", "") = "" then
							IniWrite($ini_schedules, $conflict_split[$c], "created", _NowCalc())
						endif

						$got_schedules = true
					endif
				next
			endif
		endif

		if $got_schedules then
			ReloadScheduleControlState()
			if IsHWnd($GUI_configeditor) then
				ControlCommand($GUI_configeditor, "", $combo_presets, "SelectString", $current_preset)
				SelectedComboSchedulePresets()
			endif
		endif
	endif

	return $got_schedules
endfunc












; Normalise a HotKey string so all modifiers sit before the activator key.
; Modifiers found anywhere outside {braces} are gathered and re-applied up
; front, in canonical (^!+#) order. e.g. "^6" + "+" becomes "^+6, not "^6+".
; Task strings (commands separated by "**") are ordered within the last
; segment only; earlier commands pass through untouched.
;
func NormaliseHotKeyModifiers($hotkey_string)

	if StringInStr($hotkey_string, "**") then
		local $split_pos = StringInStr($hotkey_string, "**", 0, -1)
		return StringLeft($hotkey_string, $split_pos+1) & NormaliseHotKeyCore(StringMid($hotkey_string, $split_pos+2))
	endif

	return NormaliseHotKeyCore($hotkey_string)
endfunc



; Core modifier ordering for a single HotKey. Modifiers outside
; {braces} are gathered and re-applied up front, in canonical order.
;
func NormaliseHotKeyCore($hotkey_string)

	local $has_ctrl = false
	local $has_alt = false
	local $has_shift = false
	local $has_win = false
	local $body = ""
	local $in_braces = false

	local $length = StringLen($hotkey_string)

	for $index = 1 to $length
		local $char = StringMid($hotkey_string, $index, 1)

		switch $char
			case "{"
				$in_braces = true
				$body &= $char

			case "}"
				$in_braces = false
				$body &= $char

			case "^"
				if $in_braces then
					$body &= $char
				else
					$has_ctrl = true
				endif

			case "!"
				if $in_braces then
					$body &= $char
				else
					$has_alt = true
				endif

			case "+"
				if $in_braces then
					$body &= $char
				else
					$has_shift = true
				endif

			case "#"
				if $in_braces then
					$body &= $char
				else
					$has_win = true
				endif

			case else
				$body &= $char
		endswitch
	next

	local $prefix = ""
	if $has_ctrl then $prefix &= "^"
	if $has_alt then $prefix &= "!"
	if $has_shift then $prefix &= "+"
	if $has_win then $prefix &= "#"

	return $prefix & $body
endfunc


; {BREAK} is {PAUSE} on the one physical key. And others..
func CanonicalKeyAlias($hotkey_string)
	$hotkey_string = StringRegExpReplace($hotkey_string, "(?i)\{(break|pause)\}", "{PAUSE}")
	$hotkey_string = StringRegExpReplace($hotkey_string, "(?i)\{(esc|escape)\}", "{ESC}")
	$hotkey_string = StringRegExpReplace($hotkey_string, "(?i)\{(bs|backspace)\}", "{BS}")
	$hotkey_string = StringRegExpReplace($hotkey_string, "(?i)\{(del|delete)\}", "{DEL}")
	$hotkey_string = StringRegExpReplace($hotkey_string, "(?i)\{(ins|insert)\}", "{INS}")
	return $hotkey_string
endfunc


; Returns known Windows built-in shortcuts, or "" for KeyBind.
func GetWindowsReservedWarning($hotkey_string, $ignore="")
	if not $hotkey_string then return ""
	local $known_shorcut = StringLower(HotKeyConflictForm($hotkey_string))
	if $ignore <> "" and StringLower(HotKeyConflictForm($ignore)) = $known_shorcut then return ""
	; Taskbar digits, in every Win-digit family, plain or braced.
	local $digit_family[5] = ["#", "+#", "^#", "!#", "^+#"]
	local $digit_description[5] = ["Switch to or launch taskbar slot 0-9", _
									"Open new instance of taskbar slot 0-9", _
									"Switch to last active window of taskbar slot 0-9", _
									"Open Jump List for taskbar slot 0-9", _
									"Open new instance of taskbar slot 0-9 as administrator"]
	for $family = 0 to 4
		for $digit = 0 to 9
			if $known_shorcut = $digit_family[$family] & $digit or _
				$known_shorcut = $digit_family[$family] & "{" & $digit & "}" then return $digit_description[$family]
		next
	next
	
	switch $known_shorcut
		case "#a"
			return "Open Quick Settings / Action Center"
		case "#b"
			return "Set focus to the notification area overflow/tray"
		case "#c"
			return "Open Copilot or Windows Search"
		case "#d"
			return "Display and hide the desktop"
		case "#e"
			return "Open File Explorer"
		case "#f"
			return "Open Feedback Hub"
		case "#g"
			return "Open Xbox Game Bar"
		case "#h"
			return "Open voice typing / dictation"
		case "#i"
			return "Open Settings"
		case "#j"
			return "Open Recall"
		case "#k"
			return "Open Cast / Quick Settings display connection"
		case "#l"
			return "Lock the computer"
		case "#m"
			return "Minimize all windows"
		case "#n"
			return "Open notification center and calendar"
		case "#o"
			return "Lock device orientation"
		case "#p"
			return "Open project display presentation modes"
		case "#q"
			return "Open search"
		case "#r"
			return "Open Run dialog box"
		case "#s"
			return "Open search"
		case "#t"
			return "Cycle through apps on the taskbar"
		case "#u"
			return "Open Accessibility Settings"
		case "#v"
			return "Open Clipboard history"
		case "#w"
			return "Open Widgets"
		case "#x"
			return "Open Quick Link / Power User menu"
		case "#y"
			return "Switch input between mixed reality and desktop"
		case "#z"
			return "Open snap layouts"
		case "#.", "#{.}"
			return "Open emoji panel"
		case "#;", "#{;}"
			return "Open emoji panel"
		case "#/", "#{/}"
			return "Start IME reconversion"
		case "#{+}"
			return "Zoom in with Magnifier"
		case "#-", "#{-}"
			return "Zoom out with Magnifier"
		case "#{esc}", "#{escape}"
			return "Close Magnifier"
		case "#{pause}"
			return "Open System Properties / About"
		case "#{printscreen}", "#{prtscn}"
			return "Capture full screen screenshot to file"
		case "#{home}"
			return "Minimize or restore all except active window"
		case "#{tab}"
			return "Open Task View"
		case "#{space}", "#{spacebar}"
			return "Change input method / keyboard layout"
		case "#{up}"
			return "Maximize active window"
		case "#{down}"
			return "Minimize / restore active window"
		case "#{left}"
			return "Snap window to left"
		case "#{right}"
			return "Snap window to right"
		case "#,", "#{,}"
			return "Temporarily peek at desktop"
		case "+#a"
			return "Focus Windows tip"
		case "+#c"
			return "Turn on Cortana / Copilot features"
		case "+#m"
			return "Restore minimized windows"
		case "+#s"
			return "Open Snipping Tool region capture"
		case "+#r"
			return "Record screen region"
		case "+#{up}"
			return "Stretch window vertically (or maximize)"
		case "+#{down}"
			return "Restore/minimize active window vertically"
		case "+#{left}"
			return "Move active window to left monitor"
		case "+#{right}"
			return "Move active window to right monitor"
		case "+#{enter}"
			return "Make UWP app full screen"
		case "^#a"
			return "Open Quick Assist (or settings)"
		case "^#c"
			return "Turn color filters on or off"
		case "^#d"
			return "Create new virtual desktop"
		case "^#f"
			return "Search for devices on a network"
		case "^#n"
			return "Open Narrator settings"
		case "^#o"
			return "Open On-Screen Keyboard"
		case "^#q"
			return "Open Quick Assist"
		case "^#s"
			return "Turn on Windows Speech Recognition"
		case "^#v"
			return "Open sound output settings page"
		case "^#{enter}"
			return "Open Narrator"
		case "^#{space}", "^#spacebar"
			return "Change to previously selected input option"
		case "^#{left}"
			return "Switch to virtual desktop on the left"
		case "^#{right}"
			return "Switch to virtual desktop on the right"
		case "^+#b"
			return "Reset graphics driver"
		case "!#b"
			return "Toggle HDR on or off"
		case "!#d"
			return "Display/hide date and time on desktop"
		case "!#h"
			return "Set focus to voice typing keyboard"
		case "!#k"
			return "Mute/unmute microphone in supported apps"
		case "!#{down}"
			return "Snap active window to bottom half"
		case "!#{up}"
			return "Snap active window to top half"
	endswitch
	return ""
endfunc




; Quick hash for change-detection (not cryptographic!).
func HashString($text)
	local $hash = 0
	local $length = StringLen($text)

	for $index = 1 to $length
		$hash = Mod($hash + Asc(StringMid($text, $index, 1)) * $index, 2147483647)
	next

	return $hash
endfunc






func ______________________________S_HOTKEYS()
endfunc


; Find a user's enabled hotkey for a function and return it,
; optionally formatted so it can be inserted directly into a tray menu item.
; Disabled bindings never run, so they are skipped.
;
func FindUserHotKey($pref_to_find, $ini_section=$GLOBALS, $return_clean=false)
	return FindUserHotKeyInRows($pref_to_find, KeyBindIniReadSection($ini_path, $ini_section), $return_clean)
endfunc


; Matches one task prefix against already-read section rows without reading
; any file. Takes the prefix, the rows and a format flag; reads no globals.
; Returns the last enabled match, raw or tray-formatted, else "". Used to scan
; one section read across several lookups.
func FindUserHotKeyInRows($pref_to_find, $rows, $return_clean=false)
	local $my_hotkey_string = ""
	if not IsArray($rows) then return ""
	for $i = 1 to $rows[0][0]
		if TriggerDisabled($rows[$i][0]) then continueloop
		if StringLeft($rows[$i][1], StringLen($pref_to_find)) = $pref_to_find then
			$my_hotkey_string = $rows[$i][0]
			if not $return_clean then $my_hotkey_string = HotKeyToTrayString($my_hotkey_string)
		endif
	next
	return $my_hotkey_string
endfunc


; Finds a report hotkey across its two invocation paths with one section read.
; Takes a Report() prefix and a control or alias prefix; reads ini_path globals.
; Returns the last enabled match tray-formatted, preferring the Report() path,
; else "". An empty second prefix scans once. Used by the tray KeyBind Server menu;
; report footers scan the same pair through WriteActivationReport().
func FindReportHotKey($command_pref, $control_pref="")
	local $rows = KeyBindIniReadSection($ini_path, $GLOBALS)
	local $found = FindUserHotKeyInRows($command_pref, $rows)
	if $found = "" and $control_pref <> "" then $found = FindUserHotKeyInRows($control_pref, $rows)
	return $found
endfunc



; Renders a stored HotKey with readable Ctrl+, Alt+, Shift+ and Win+ names,
; stripped of the disabled marker. Used wherever a HotKey shows in the
; interface.
;
func HotKeyToUserString($hotkey, $tab_prefix=true, $UPPERCASE=true) ; @Tab and UPPERCASE for menus.
	$hotkey = StripDisabledMarker($hotkey)
	if $tab_prefix then $hotkey = @Tab & $hotkey
	if $UPPERCASE then $hotkey = StringUpper($hotkey)
	$hotkey = StringReplace($hotkey, "+", "Shift+") ; + first, eh!
	$hotkey = StringReplace($hotkey, "^", "Ctrl+")
	$hotkey = StringReplace($hotkey, "!", "Alt+")
	$hotkey = StringReplace($hotkey, "#", "Win+")
	return $hotkey
endfunc



; Renders a HotKey for the tray through the user string with braces removed.
; Used by tray menus and tips.
;
func HotKeyToTrayString($hotkey)
	$hotkey = HotKeyToUserString($hotkey)
	$hotkey = StringReplace($hotkey, "{", "")
	return StringReplace($hotkey, "}", "")
endfunc




; Converts a readable HotKey back to stored ^!+# form.
; Used when reading HotKeys back from menus and dialogs.
;
func UserStringToHotKey($hotkey)
	$hotkey = StringStripWS($hotkey, $STR_STRIP_ENDS)
	$hotkey = StringReplace($hotkey, "Win+", "#")
	$hotkey = StringReplace($hotkey, "Alt+", "!")
	$hotkey = StringReplace($hotkey, "Ctrl+", "^")
	$hotkey = StringReplace($hotkey, "Shift+", "+")
	return $hotkey
endfunc



; Converts a HotKey either way between stored and readable form.
; Used by both HotKeys lists and the edit dialogs.
;
func MapHotKey($hotkey, $reverse=false)
	switch $reverse
		case true
			$hotkey = UserStringToHotKey($hotkey)
		case false
			$hotkey = HotKeyToUserString($hotkey, false)
	endswitch
	return $hotkey
endfunc



; Friendly HotKey display for the interface: mixed-case modifiers, capital
; activator, no braces. e.g. Ctrl+P. Exact values stay in lists and editing.
;
func FriendlyHotKey($hotkey)
	local $keys = HotKeyToUserString($hotkey, false)
	$keys = StringReplace($keys, "CTRL+", "Ctrl+")
	$keys = StringReplace($keys, "ALT+", "Alt+")
	$keys = StringReplace($keys, "SHIFT+", "Shift+")
	$keys = StringReplace($keys, "WIN+", "Win+")
	$keys = StringReplace($keys, "{", "")
	$keys = StringReplace($keys, "}", "")
	return $keys
endfunc



; Disabled triggers and HotKeys carry one glued "~" up front.
; It shows nowhere but the ini file; lists paint those rows grey instead.
;
func TriggerDisabled($key)
	return StringLeft($key, 1) = "~"
endfunc



; Removes the leading ~ that marks a disabled trigger, leaving the bare trigger.
; Used before display, matching and binding.
;
func StripDisabledMarker($key)
	if StringLeft($key, 1) = "~" then $key = StringTrimLeft($key, 1)
	return $key
endfunc



; Adds the leading ~ that marks a trigger disabled, unless already there.
; Used when a trigger is disabled in place.
;
func AddDisabledMarker($key)
	if StringLeft($key, 1) = "~" then return $key
	return "~" & $key
endfunc



; True when a window catcher matches exactly in every match mode, so the
; Exact toggle is meaningless: bracket catchers with no title text and no
; regex. Bare words, TITLE: and REGEXP catchers are left alone..
;
func CatcherForcesExact($catcher)
	$catcher = StripDisabledMarker($catcher)
	while StringLeft($catcher, 1) = "*" or StringLeft($catcher, 1) = "|"
		$catcher = StringTrimLeft($catcher, 1)
	wend
	$catcher = StringStripWS($catcher, $STR_STRIP_ENDS)
	if $catcher = "" then return false
	if StringLeft($catcher, 1) <> "<" and StringLeft($catcher, 1) <> "[" then return false
	if StringRegExp($catcher, "(?i)(?<!REGEXP)TITLE:") then return false
	if StringInStr($catcher, "REGEXP") then return false
	return true
endfunc



; Map displayed hotkey text back to its raw ini key, marker included.
; Twins resolve to the marked key.
;
func ResolveHotKeyKey($ini_section, $display_text)
	local $section_data = KeyBindIniReadSection($ini_path, $ini_section)
	if not IsArray($section_data) then return ""
	local $plain_match = ""
	for $i = 1 to $section_data[0][0]
		if HotKeyToUserString(StripDisabledMarker($section_data[$i][0]), false, false) <> $display_text then continueloop
		if TriggerDisabled($section_data[$i][0]) then return $section_data[$i][0]
		$plain_match = $section_data[$i][0]
	next
	return $plain_match
endfunc



; Tip for the HotKey display option, naming the HotKey that currently opens
; the Current HotKeys window. Same lookup the tray uses.
func GetShowHotKeysTip()
	local $hotkey = FindUserHotKey("ShowHotKeys(", $GLOBALS, true)
	local $tip = "Keep the Current HotKeys window open when you click outside it. Close it with Close or Esc."
	if $hotkey = "" then return $tip
	return "Keep the Current HotKeys window (" & FriendlyHotKey($hotkey) & ") open when you click outside it. Close it with Close or Esc."
endfunc



; Collect the ;comment lines glued to one ini section, keyed by bare setting
; name. Leaving the section name empty collects the main KeyBind section.
; Returns a map from setting name to comment text with line breaks kept, at
; most three lines, newest last. A blank line or section header breaks the
; glue.
;
func LoadCommentsInfo($section_name="")
	if $section_name = "" then $section_name = $my_name
	local $comments[]
	local $file_data = FileRead($ini_path)
	if @error then return $comments
	local $lines = StringSplit($file_data, @LF, $STR_ENTIRESPLIT)
	local $section = ""
	local $kept[3] = ["", "", ""]
	local $kept_count = 0
	for $i = 1 to $lines[0]
		local $line = StringStripWS($lines[$i], $STR_STRIP_ENDS)
		if $line = "" then
			$kept_count = 0
			continueloop
		endif
		if StringLeft($line, 1) = "[" and StringRight($line, 1) = "]" then
			$section = StringMid($line, 2, StringLen($line) - 2)
			$kept_count = 0
			continueloop
		endif
		if StringLeft($line, 1) = ";" then
			local $text = StringTrimLeft($line, 1)
			if StringLeft($text, 1) = " " then $text = StringTrimLeft($text, 1)
			if $text = "" then
				$kept_count = 0
				continueloop
			endif
			if $kept_count < 3 then
				$kept[$kept_count] = $text
				$kept_count += 1
			else
				$kept[0] = $kept[1]
				$kept[1] = $kept[2]
				$kept[2] = $text
			endif
			continueloop
		endif
		local $equals = StringInStr($line, "=")
		if $equals > 1 and $kept_count > 0 and $section = $section_name then
			local $bare = StripDisabledMarker(StringStripWS(StringLeft($line, $equals - 1), $STR_STRIP_ENDS))
			local $comment = $kept[0]
			for $k = 1 to $kept_count - 1
				$comment &= $MSG_LF & $kept[$k]
			next
			$comments[$bare] = $comment
		endif
		$kept_count = 0
	next
	return $comments
endfunc








; Builds standard Folder Sentinel groups without writing settings. Takes a
; canonical name; reads StandardSentinelGroups(), STANDARD_SENTINEL_TYPES and
; DEFAULT_SENTINEL_TYPE. Returns a key/value map of extension lists, blank per-
; group tasks and the combined types list. Creation and GUI group setup share
; this map.
func StandardSentinelGroupValues($name)

	local $changes[]
	local $groups = StandardSentinelGroups()
	local $names = StringSplit($STANDARD_SENTINEL_TYPES, ",")
	local $types = $DEFAULT_SENTINEL_TYPE

	for $i = 1 to $names[0]
		$changes[SentinelKey($name, $names[$i])] = $groups[$names[$i]]
		$changes[SentinelKey($name, "task_" & $names[$i])] = ""
		$types &= "," & $names[$i]
	next

	$changes[SentinelKey($name, "types")] = $types
	return $changes
endfunc


; Supplies required assets before an HTML report opens or the server starts.
; Reads ServerDir(); returns true when KeyBind.css, KeyBind.ico and KeyBind.js
; exist or are installed, false for directory or installation failure. Existing
; files are never overwritten. Report creation and server startup or renewal
; call this; missing assets are restored from the embedded resources.
func EnsureReportStylesheet()
	if not EnsureServerDir() then return false
	local $icon = ServerDir() & "\KeyBind.ico"
	if not FileExists($icon) then
		if not FileInstall("Resources\KeyBind.ico", $icon, $FC_NOOVERWRITE) then return false
	endif
	local $path = ServerDir() & "\KeyBind.css"
	if not FileExists($path) then
		if not FileInstall("Resources\KeyBind.css", $path, $FC_NOOVERWRITE) then return false
	endif
	local $javascript = ServerDir() & "\KeyBind.js"
	if FileExists($javascript) then return true
	return FileInstall("Resources\KeyBind.js", $javascript, $FC_NOOVERWRITE) <> 0
endfunc


; Supplies the bundled baseline widths and default offsets for Options cards.
; Reads the installed report directory and bundled CSS through a temporary
; file. Returns a 12-row, two-column array: default CSS width expression,
; then default adjustment in rem. Returns false on file errors or missing
; width expressions. Page generation calls this; the user's Server
; stylesheet is not read or replaced. Browser measurements set slider limits.
func ReadOptionsCardWidths()
	local $width_path = ServerDir() & "\Options-widths.css.tmp"
	if not FileInstall("Resources\KeyBind.css", $width_path, $FC_OVERWRITE) then return false
	local $width_css = FileRead($width_path)
	local $width_error = @error
	FileDelete($width_path)
	if $width_error then return false
	local $width_settings[12][2]
	for $width_group = 1 to UBound($width_settings)
		local $width_match = StringRegExp($width_css, '(?m)^#cards > \[data-group="' & $width_group & '"\] \{--options-card-default-width:([^;]+);--options-card-width:\s*([+-]?(?:[0-9]+(?:\.[0-9]+)?|\.[0-9]+)rem)?\s*\}', $STR_REGEXPARRAYMATCH)
		if not IsArray($width_match) then return false
		$width_settings[$width_group-1][0] = $width_match[0]
		$width_settings[$width_group-1][1] = UBound($width_match) > 1 ? Number($width_match[1]) : 0
	next
	return $width_settings
endfunc


; Builds the Options page from its template with the current HotKey
; activators. Reads the bundled template through a temp file, replaces the
; activator placeholder with the installed-keys option list (the same
; injection the activation reports receive). Embeds server_group_widths,
; defaulting to bundled CSS offsets, plus baseline widths for the per-card
; 50% limits, and writes the Server copy.
; Returns true after writing, false on template, read or write failure.
; Existing pages are always replaced; the source template keeps the
; placeholder so the list never drifts. EnsureOptionsAssets() calls this
; for missing or refreshed pages; shared assets install separately.
func InstallOptionsPage()
	local $temp_path = ServerDir() & "\Options.html.tmp"
	if not FileInstall("Resources\Options.html", $temp_path, $FC_OVERWRITE) then return false
	local $html = FileRead($temp_path)
	if @error then
		FileDelete($temp_path)
		return false
	endif
	FileDelete($temp_path)
	local $activators = ""
	if IsArray($all_keys) then
		for $activator_index = 1 to $all_keys[0]
			$activators &= '<option value="' & EscapeMarkupValue($all_keys[$activator_index]) & '">' & EscapeMarkupValue($all_keys[$activator_index]) & '</option>'
		next
	endif
	local $width_settings = ReadOptionsCardWidths()
	if not IsArray($width_settings) then return false
	local $options_width_defaults[12], $options_width_baselines[12]
	for $options_group = 0 to UBound($width_settings)-1
		$options_width_baselines[$options_group] = $width_settings[$options_group][0]
		$options_width_defaults[$options_group] = $width_settings[$options_group][1]
	next
	local $options_widths = KeyBindIniRead($ini_path, $my_name, "server_group_widths", _ArrayToString($options_width_defaults, ","))
	$html = StringReplace($html, "__OPTIONS_GROUP_WIDTHS__", EscapeMarkupValue($options_widths))
	$html = StringReplace($html, "__OPTIONS_GROUP_BASE_WIDTHS__", EscapeMarkupValue(_ArrayToString($options_width_baselines, "|")))
	$html = StringReplace($html, "__HOTKEY_ACTIVATORS__", $activators)
	$html = StringReplace($html, "__SERVER_KEEP_ALIVE__", ServerKeepAliveRow())
	local $options_hotkey = FindUserHotKey("Options(", $GLOBALS, true)
	local $options_hotkey_tip = $options_hotkey = "" ? "" : "&#10;Hotkey: " & EscapeMarkupValue(FriendlyHotKey($options_hotkey))
	$html = StringReplace($html, "__OPTIONS_HOTKEY_TIP__", $options_hotkey_tip)
	local $file = FileOpen(ServerDir() & "\Options.html", BitOr($FO_OVERWRITE, $FO_UTF8_NOBOM))
	if $file = -1 then return false
	local $written = FileWrite($file, $html)
	FileClose($file)
	if not $written then return false
	return true
endfunc


; Supplies the Options page for explicit opening and HTTP refresh. Reads
; ServerDir(); refresh_page rebuilds the HTML from the bundled template
; with fresh activators, while false installs only a missing page. Shared
; JavaScript refreshes with the HTML; existing KeyBind.css is preserved
; so user stylesheet edits survive page reloads. Missing CSS is installed
; by EnsureReportStylesheet(). Returns true when the page and assets
; exist, false on a directory or installation failure.
; ServerServeFile() calls this through the registered renderer with true;
; CommandOptions() uses false.
func EnsureOptionsAssets($refresh_page=false)
	if not EnsureReportStylesheet() then return false
	local $page = ServerDir() & "\Options.html"
	if FileExists($page) and not $refresh_page then return true
	FileInstall("Resources\KeyBind.js", ServerDir() & "\KeyBind.js", $FC_OVERWRITE)
	return InstallOptionsPage()
endfunc


; Opens the web Options page for Options(). Takes no
; parameters; reads ServerDir() and server globals. Installs the page and
; shared assets if missing, then starts or renews the listener and registers
; the page plus its script, style and icon,
; then opens the browser on the page URL. With the server disabled the
; static file opens directly with no live controls. Returns the page
; path, or false with @error 4 for installation failure or ServerOpen()
; error codes for listener, browser or registration failure.
func CommandOptions()
	if not EnsureOptionsAssets() then return SetError(4, 0, false)
	local $page = ServerDir() & "\Options.html"
	local $assets[4] = [3, ServerDir() & "\KeyBind.js", ServerDir() & "\KeyBind.css", ServerDir() & "\KeyBind.ico"]
	if not ServerOpen($page, $assets) then return SetError(@error, @extended, false)
	return $page
endfunc


; Formats a report setting as an escaped HTML definition-list entry. Takes the
; visible label, exact value and optional editable setting name. Reads the
; server generation identifier and returns escaped HTML. Empty values remain
; empty. An editable setting renders a Yes/No button or grace-period button
; with adjacent save status; an omitted setting renders plain text.
func ReportSetting($label, $value, $setting="")
	if $setting <> "" then
		local $stored = $setting = "grace" ? ($value = "None" ? "" : $value) : ($value = "Yes" ? "1" : "0")
		local $pressed = $setting = "grace" ? "" : ' aria-pressed="' & ($stored = "1" ? "true" : "false") & '"'
		return '<dt>' & EscapeMarkupValue($label) & '</dt><dd class="report-setting"><button type="button" class="report-setting-toggle" data-setting="' & _
			$setting & '" data-value="' & EscapeMarkupValue($stored) & '" data-generation="' & $server_generation & '"' & $pressed & '>' & _
			EscapeMarkupValue($value) & '</button><output class="report-setting-result" role="status" aria-live="polite"></output></dd>' & @LF
	endif
	return "<dt>" & EscapeMarkupValue($label) & "</dt><dd>" & EscapeMarkupValue($value) & "</dd>" & @LF
endfunc

; Formats a report text setting as a clickable value with edit affordance.
; Takes the visible label, exact value, setting name and optional extension
; group; reads the server generation identifier and returns escaped HTML. An
; empty value shows (empty) so it stays clickable. Clicking swaps the button
; for an input with Save and Cancel; the browser posts api/sentinel for
; Sentinel settings and api/schedule for schedule time and date settings.
func ReportTextSetting($label, $value, $setting, $group="")
	local $extra = $group = "" ? "" : ' data-group="' & EscapeMarkupValue($group) & '"'
	return '<dt>' & EscapeMarkupValue($label) & '</dt><dd class="report-setting"><button type="button" class="report-setting-text" data-setting="' & EscapeMarkupValue($setting) & '" data-value="' & EscapeMarkupValue($value) & '" data-generation="' & $server_generation & '"' & $extra & ' title="Click to edit this ' & EscapeMarkupValue(StringLower($label)) & '.">' & EscapeMarkupValue($value = "" ? "(empty)" : $value) & '</button><output class="report-setting-result" role="status" aria-live="polite"></output></dd>' & @LF
endfunc


; Renders a Link or Unlink control for a File Sentinel, sharing its card
; definition registration. Takes the Sentinel name and whether it is linked;
; returns an Edit-styled button carrying the shared control ID. Unlink posts
; api/link directly; Link opens a chooser for other unlinked file Sentinels
; and posts one api/link per choice, then reloads the regenerated report.
func ServerLinkButton($name, $linked)
	local $parts[3] = [2, "", $name]
	local $id = ServerControlId("SentinelControl", $parts)
	if $linked then
		return '<button type="button" class="report-edit" data-link="unlink" data-control="' & $id & '" data-generation="' & $server_generation & '" title="Unlink this Sentinel so it keeps its own individual Task." aria-label="Unlink this Sentinel">Unlink</button>'
	endif
	return '<button type="button" class="report-edit" data-link="link" data-control="' & $id & '" data-generation="' & $server_generation & '" title="Link this Sentinel with another file Sentinel to share one Task." aria-label="Link this Sentinel">Link</button>'
endfunc


; Registers a Sentinel Task control for its default/individual or group task.
; Takes the Sentinel name and optional extension group; returns the shared
; control ID for parts [name] or [name, group]. The browser posts api/save
; with this ID; ServerSaveTask resolves get and edit/editgroup through
; SentinelControl, whose original-text check and validation apply unchanged.
func ServerSentinelTaskControl($name, $group="")
	local $parts[4] = [2, "", $name, ""]
	if $group <> "" then
		$parts[0] = 3
		$parts[3] = "group=" & $group
	endif
	return ServerControlId("SentinelControl", $parts)
endfunc


; Maps one counted-argument identity to its report control ID, creating the
; control on first use. Takes the function name and counted parts; reads and
; writes the server control maps. Returns the numeric control ID as a string.
func ServerControlId($function, $parts)
	local $identity = $function
	for $index = 1 to $parts[0]
		$identity &= @LF & UsageJsonText($parts[$index])
	next
	local $id
	if MapExists($server_control_ids, $identity) then
		$id = $server_control_ids[$identity]
	else
		$id = String(UBound(MapKeys($server_controls))+1)
		local $control[2] = [$function, $parts]
		$server_controls[$id] = $control
		$server_control_ids[$identity] = $id
	endif
	return $id
endfunc


; Describes one Sentinel without modifying its watcher state. Takes a saved
; sections snapshot and Sentinel name; reads master/suspension state, default
; mask and runtime failure counts. Returns escaped HTML for its active kind,
; tasks, groups and saved pause details. Target availability is checked at
; generation time.
func SentinelReportCard(byref $sections, $name)
	local $prefix = $SENTINEL_KEY_PREFIX & $name & "_"
	local $kind = ReadIniSnapshotField($sections, $SENTINELS_SECTION, $prefix & "kind", $SENTINEL_KIND_FOLDER)
	$kind = $kind = $SENTINEL_KIND_FILE ? $SENTINEL_KIND_FILE : $SENTINEL_KIND_FOLDER
	local $saved_enabled = ReadIniSnapshotField($sections, $SENTINELS_SECTION, $prefix & "enabled", $OFF)
	local $enabled = Number($saved_enabled) = $ON or BoolWord(StringStripWS($saved_enabled, $STR_STRIP_ENDS), true)
	local $state = $enabled ? "Enabled" : "Disabled", $status = $state
	local $path = ReadIniSnapshotField($sections, $SENTINELS_SECTION, $prefix & StringLower($kind), "")
	local $available = $kind = $SENTINEL_KIND_FILE ? SentinelFileListValid($path) : SentinelPathValid($path, $kind)
	if $enabled then
		if $do_sentinel <> $ON then
			$status = "Master switch off"
		elseif $suspended = $ON then
			$status = "KeyBind suspended"
		elseif not $available then
			$status = "Waiting for target"
		else
			$status = "Ready"
		endif
	endif
	local $switch[3] = [2, "", $name]
	local $link = ""
	if $kind = $SENTINEL_KIND_FILE then $link = ReadIniSnapshotField($sections, $SENTINELS_SECTION, $prefix & "linked_task", "")
	local $html = '<article class="sentinel-card" data-kind="' & $kind & '" data-state="' & $state & '" data-link-key="' & $link & '"><header><h2>' & _
		EscapeMarkupValue($name) & '</h2>' & ($kind = $SENTINEL_KIND_FILE ? ServerLinkButton($name, $link <> "") : "") & ServerStateControl($kind, $enabled, "SentinelControl", $switch) & '</header><dl>' & @LF
	if $status <> $state and $status <> "Ready" then $html &= ReportSetting("Status", $status)
	$html &= ReportTextSetting("Target", $path, "target") & ReportSetting("Target available", $available ? "Yes" : "No")
	$html &= ReportSetting("Rate", ReadIniSnapshotField($sections, $SENTINELS_SECTION, $prefix & "rate", $SENTINEL_DEFAULT_RATE & "s"))
	if $kind = $SENTINEL_KIND_FILE then
		$html &= ReportSetting($SENTINEL_EMAIL_DIALOG_TITLE, ReadIniSnapshotField($sections, $SENTINELS_SECTION, $prefix & "email", "off"))
		$html &= ReportSetting("Initial email scan", ReadIniSnapshotField($sections, $SENTINELS_SECTION, $prefix & "scan", $SENTINEL_EMAIL_DEFAULT_SCAN))
		$html &= ReportSetting("Email regex", ReadIniSnapshotField($sections, $SENTINELS_SECTION, $prefix & "match", ""))
	endif
	local $task = ReadIniSnapshotField($sections, $SENTINELS_SECTION, $prefix & ($kind = $SENTINEL_KIND_FILE ? "file_task" : "task"), "")
	if $kind = $SENTINEL_KIND_FOLDER then
		$html &= ReportTextSetting("Mask", ReadIniSnapshotField($sections, $SENTINELS_SECTION, $prefix & "mask", $sentinel_default_mask), "mask")
		$html &= ReportTextSetting("Ignored extensions", ReadIniSnapshotField($sections, $SENTINELS_SECTION, $prefix & "ignore", ""), "ignore")
	else
		if $link <> "" then
			$html &= '</dl><details><summary title="Show the individual Task saved for this Sentinel. Its shared Task is ' & _
		'used while the Sentinel is linked.">Saved individual task</summary><pre><code>' & EscapeMarkupValue($task) & '</code></pre></details><dl>' & @LF
			$task = ReadIniSnapshotField($sections, $SENTINELS_SECTION, $link, "")
			local $members = ""
			local $rows = $sections[1][1]
			for $row = 1 to $rows[0][0]
				if StringRight($rows[$row][0], StringLen("_linked_task")) <> "_linked_task" then continueloop
				if ReadIniSnapshotField($sections, $SENTINELS_SECTION, $rows[$row][0], "") <> $link then continueloop
				local $member = StringTrimRight(StringTrimLeft($rows[$row][0], $SENTINEL_KEY_PREFIX_LEN), StringLen("_linked_task"))
				$members &= ($members = "" ? "" : ", ") & $member
			next
			$html &= ReportSetting("Linked Sentinels", $members)
		endif
	endif
	if $kind = $SENTINEL_KIND_FOLDER then
		$html &= '</dl><h3>Default task</h3>' & ServerTaskInput($task, "Default task", false)
	elseif $link <> "" then
		$html &= '</dl><h3>Linked Task</h3>' & ServerTaskInput($task, "Linked Task", false)
	else
		$html &= '</dl><h3>Task</h3>' & ServerTaskInput($task, "Task", false)
	endif
	if $kind = $SENTINEL_KIND_FOLDER then
		local $groups = StringSplit(ReadIniSnapshotField($sections, $SENTINELS_SECTION, $prefix & "types", $DEFAULT_SENTINEL_TYPE), ",", $STR_ENTIRESPLIT)
		for $i = 1 to $groups[0]
			local $group = $groups[$i]
			if $group = "" then continueloop
			local $paused = Number(ReadIniSnapshotField($sections, $SENTINELS_SECTION, $prefix & "pause_" & $group, "0")) = 1
			$html &= '<details><summary title="Expand or collapse this extension group to inspect its Task and any pause ' & _
		'or failure details."' & ($paused ? ' class="paused"' : '') & '>' & EscapeMarkupValue($group) & _
				($paused ? " / Paused" : "") & '</summary><dl>' & @LF
			$html &= ReportTextSetting("Extensions", ReadIniSnapshotField($sections, $SENTINELS_SECTION, $prefix & $group, ""), "extensions", $group)
			if $paused then
				local $pause_fields[4] = ["reason", "detail", "file", "target"]
				for $field in $pause_fields
					$html &= ReportSetting($field, ReadIniSnapshotField($sections, $SENTINELS_SECTION, $prefix & "pause_" & $field & "_" & $group, ""))
				next
			endif
			local $failure_prefix = $name & "|" & $group & "|"
			for $key in MapKeys($sentinel_fail_counts)
				if StringLeft($key, StringLen($failure_prefix)) = $failure_prefix then _
					$html &= ReportSetting("Pending failure (" & $sentinel_fail_counts[$key] & " attempts)", StringTrimLeft($key, StringLen($failure_prefix)))
			next
			local $group_task = ReadIniSnapshotField($sections, $SENTINELS_SECTION, $prefix & "task_" & $group, "")
			local $group_control = ServerSentinelTaskControl($name, $group)
			$html &= '</dl><h3>Task</h3>' & ($group_task = "" ? '<p>Uses default task</p>' : "") & ServerTaskInput($group_task, "Task", false, $group_control) & '</details>' & @LF
		next
	endif
	return $html & '</article>' & @LF
endfunc


; Creates the Sentinel snapshot requested by SentinelControl(report). Takes an
; optional cleaned name, reads ini_path plus current master/suspension and
; failure state, and leaves watcher maps untouched. Returns
; Server\Sentinels.html after opening it, or false with @error 2 for a missing
; Sentinel, 4 for file failure, or 5 for server/browser failure. Each request
; atomically replaces the same HTML file; CSS is installed only if absent.
func ReportSentinels($name="")
	UpdateMappings()
	local $wanted[2] = [1, $SENTINELS_SECTION]
	local $sections = KeyBindIniReadWantedSections($ini_path, $wanted)
	if not FileExists($ini_path) then return SetError($SENTINEL_CONTROL_WRITE, 0, false)
	local $names[1] = [0], $all_keys = "", $rows[1][2] = [[0]]
	if $sections[0][0] then
		if IsArray($sections[1][1]) then $rows = $sections[1][1]
	endif
	for $row = 1 to $rows[0][0]
		$all_keys &= @LF & StringLower($rows[$row][0]) & @LF
	next
	for $row = 1 to $rows[0][0]
		local $found = SentinelNameFromKey($rows[$row][0], $all_keys)
		if $found <> "" and not InArray($names, $found) then ArrayAdd($names, $found, true)
	next
	if $name <> "" and not InArray($names, $name) then return SetError($SENTINEL_CONTROL_TARGET, 0, false)
	if $names[0] > 1 then InsertionSort($names)
	local $cards = "", $folders = 0, $files = 0, $enabled = 0, $count = 0
	for $i = 1 to $names[0]
		local $current = $names[$i]
		if $name <> "" and $name <> $current then continueloop
		$count += 1
		local $prefix = $SENTINEL_KEY_PREFIX & $current & "_"
		if ReadIniSnapshotField($sections, $SENTINELS_SECTION, $prefix & "kind", $SENTINEL_KIND_FOLDER) = $SENTINEL_KIND_FILE then
			$files += 1
		else
			$folders += 1
		endif
		local $saved_enabled = ReadIniSnapshotField($sections, $SENTINELS_SECTION, $prefix & "enabled", $OFF)
		if Number($saved_enabled) = $ON or BoolWord(StringStripWS($saved_enabled, $STR_STRIP_ENDS), true) then $enabled += 1
		$cards &= SentinelReportCard($sections, $current)
	next
	local $status = $do_sentinel = $ON ? "Sentinels enabled" : "Sentinels disabled"
	if $suspended = $ON then $status &= " / KeyBind suspended"
	local $counts[]
	$counts["Sentinels"] = $count
	$counts["Folders"] = $folders
	$counts["Files"] = $files
	$counts["Enabled"] = $enabled
	$counts["Disabled"] = $count-$enabled
	local $path = WriteActivationReport("Sentinels", "Sentinels", $status, $counts, $cards, "Folder,File", "Report(Sentinels)", "", $do_sentinel = $ON, _
		"ReportSentinels", $name), $error = @error
	if $error then return SetError($error = $REPORT_ERROR_OPEN ? $SENTINEL_CONTROL_OPEN : $SENTINEL_CONTROL_WRITE, 0, false)
	return $path
endfunc



; Shows saved schedules without rebuilding runtime schedules or advancing dates.
; Takes an optional exact schedule name and reads ini_schedules, frequencies,
; schedules_enabled, available_frequencies and suspended. Returns the opened
; Server\Schedules.html
; path, false for an unknown name, or false with REPORT_ERROR_WRITE or
; REPORT_ERROR_OPEN on file or server/browser failure. Missing files produce
; an empty report. Called only by ScheduleControl(report); all details start
; collapsed, and each request replaces the same HTML while preserving CSS.
; Time and Date or Start/next-due values are clickable; the browser saves them
; through api/schedule with ScheduleControl edit validation.
func ReportSchedules($name="")
	UpdateMappings()
	local $names = KeyBindIniReadSectionNames($ini_schedules), $wanted[1] = [0]
	if not IsArray($names) then
		if FileExists($ini_schedules) then
			FileRead($ini_schedules)
			if @error then return SetError($REPORT_ERROR_WRITE, 0, false)
		endif
		if $name <> "" then return false
	else
		for $i = 1 to $names[0]
			if $name = "" or $name = $names[$i] then ArrayAdd($wanted, $names[$i], true)
		next
		if $name <> "" and not $wanted[0] then return false
	endif
	if $wanted[0] > 1 then InsertionSort($wanted)
	local $sections = KeyBindIniReadWantedSections($ini_schedules, $wanted), $cards = "", $enabled_count = 0
	for $i = 1 to $wanted[0]
		local $current = $wanted[$i], $frequency = ReadIniSnapshotField($sections, $current, "frequency", $frequencies[1])
		local $enabled = IniReadCheckBoxValue($ini_schedules, $current, "enabled", $ON) = $ON
		local $hour = ReadIniSnapshotField($sections, $current, "Hour", "12"), $minute = ReadIniSnapshotField($sections, $current, "Min", "00")
		local $ampm = ReadIniSnapshotField($sections, $current, "AMPM", "pm")
		local $overview = ReportTextSetting("Time", $hour & ":" & StringFormat("%02i", Number($minute)) & $ampm, "time")
		if $frequency = "One Date" or $frequency = "Custom" then
			local $date = ReadIniSnapshotField($sections, $current, "Year", "") & "/" & _
				ReadIniSnapshotField($sections, $current, "Month", "") & "/" & ReadIniSnapshotField($sections, $current, "Day", "")
			$overview &= ReportTextSetting($frequency = "Custom" ? "Start / next due" : "Date", $date, "date")
		endif
		if $frequency = "Custom" then
			$overview &= ReportSetting("Repeat", ReadIniSnapshotField($sections, $current, "custom_unit", "") & " " & _
				ReadIniSnapshotField($sections, $current, "custom_period", ""))
		endif
		local $details = '<dl>', $detail_fields[4][2] = [["skip_apps", "Skip for these apps"], ["created", "Created"], ["last_event", "Last event"], ["last_fired", "Last fired"]]
		for $field = 0 to UBound($detail_fields)-1
			local $value = ReadIniSnapshotField($sections, $current, $detail_fields[$field][0], "")
			if $value <> "" then $details &= ReportSetting($detail_fields[$field][1], $value)
		next
		$details &= '</dl><h3>Task</h3>' & ServerTaskInput(ReadIniSnapshotField($sections, $current, "task", ""))
		local $switch[3] = [2, "", $current]
		$cards &= ActivationReportCard($current, $frequency, $enabled, $overview, $details, "", "ScheduleControl", $switch)
		if $enabled then $enabled_count += 1
	next
	local $counts[]
	$counts["Schedules"] = $wanted[0]
	$counts["Enabled"] = $enabled_count
	$counts["Disabled"] = $wanted[0]-$enabled_count
	local $status = $schedules_enabled = $ON ? "Schedules enabled" : "Schedules disabled"
	if $suspended = $ON then $status &= " / KeyBind suspended"
	local $path = WriteActivationReport("Schedules", "Schedules", $status, $counts, $cards, _
		StringReplace($available_frequencies, "|", ","), "Report(Schedules)", "", $schedules_enabled = $ON, _
		"ReportSchedules", $name), $error = @error
	return SetError($error, 0, $path)
endfunc


; Supplies the report editor with the native Task Editor's commands and history.
; Reads all_commands, all_macros, HOTKEY and task_history; command examples come
; from GetCommandExample(), and saved history comes from GetTaskHistory(). Returns
; JSON with commands and special as [name, example] pairs, macros and history as text
; arrays, and history_enabled as a boolean. GET api/editor calls this on first focus;
; reading these lists does not renew the server timeout or write any file.
func ServerEditorData()
	local $json = '{"commands":[', $separator = ""
	for $index = 1 to $all_commands[0]
		$json &= $separator & '[' & UsageJsonText($all_commands[$index]) & ',' & UsageJsonText(GetCommandExample($all_commands[$index], $HOTKEY)) & ']'
		$separator = ","
	next
	$json &= '],"macros":['
	$separator = ""
	for $index = 1 to $all_macros[0]
		$json &= $separator & UsageJsonText($all_macros[$index])
		$separator = ","
	next
	$json &= '],"special":['
	$separator = ""
	if IsArray($sentinel_commands) then
		for $index = 1 to $sentinel_commands[0]
			$json &= $separator & '[' & UsageJsonText($sentinel_commands[$index]) & ',' & UsageJsonText(GetCommandExample($sentinel_commands[$index], "Sentinel")) & ']'
			$separator = ","
		next
	endif
	$json &= '],"history":['
	if $task_history = $ON then
		local $history = GetTaskHistory()
		for $index = 1 to $history[0]
			$json &= ($index > 1 ? "," : "") & UsageJsonText($history[$index])
		next
	endif
	return $json & '],"history_enabled":' & ($task_history = $ON ? "true" : "false") & '}'
endfunc


; Returns every web-editable option key and value for the Options page.
; Takes the token-relative route; reads ini_path, my_name and the mail and
; sounds sections. Definition, trigger, Sentinel, schedule, history,
; authorisation and token sections are never enumerated. Keys refused by
; CheckForBannedKeys() are skipped, so future bans apply here with no change. A
; "?keys=" query limits the reply to those comma-separated keys; longer or
; malformed lists fail. A "?fonts=1" query adds the installed font-family
; array and the picker sample text; the full dump without a query always
; includes them. A "?voices=1" query adds
; installed speech voice names through GetSpeechVoices(); other requests return
; an empty voices array. Requests including date_format return date_presets
; from $DATE_FORMAT_PRESETS; other filtered requests return an empty array.
; A "?sounds=1" query adds notification_sounds from the live table, including
; saved/default values, labels and parameter-only flags, plus alert_types from
; LIST_VIEW_NOTIFY_TYPES. Other requests return empty arrays for these fields.
; When voice_test_string is requested with voices=1,
; KeyBindIniRead() supplies $VOICE_TEST_STRING if the preference is absent.
; Encrypted mail text is hidden while Origin checking is off; plaintext mail
; details remain visible. Origin checking permits non-password decryption from
; the snapshot; passwords remain hidden. Tips reuse GetOptionTip() with a
; generic fallback for future keys. Returns a JSON object with options,
; installed font-family and requested speech-voice arrays. Reads the three
; sections in one file pass through KeyBindIniReadWantedSections();
; ReadIniSnapshotField() keeps first-key matching and outer-quote removal.
; Writes and logs nothing.
func ServerOptionsData($route)
	local $filter = ""
	local $fonts = true
	local $include_voices = false
	local $include_sounds = false
	local $query = StringRegExp($route, "\?(.*)\z", $STR_REGEXPARRAYMATCH)
	if IsArray($query) then
		$fonts = false
		for $pair in StringSplit($query[0], "&", $STR_ENTIRESPLIT + $STR_NOCOUNT)
			local $equals = StringInStr($pair, "=", $STR_CASESENSE)
			if $equals < 2 then continueLoop
			local $name = StringLower(StringLeft($pair, $equals - 1))
			local $setting = StringTrimLeft($pair, $equals)
			if $name = "sounds" then
				$include_sounds = $setting = "1"
			elseif $name = "voices" then
				$include_voices = $setting = "1"
			elseif $name = "fonts" then
				$fonts = $setting = "1"
			elseif $name = "keys" then
				if $setting = "" or StringLen($setting) > 4096 then return SetError(1, 0, "")
				$setting = StringLower($setting)
				if not StringRegExp($setting, "\A[a-z0-9_,]+\z") then return SetError(1, 0, "")
				$filter = "," & $setting & ","
			endif
		next
	endif
	local $json = '{"fonts":['
	local $separator = ""
	if $fonts then
		local $faces = FontChooserListFaces()
		if IsArray($faces) then
			for $face = 1 to $faces[0]
				$json &= $separator & UsageJsonText($faces[$face])
				$separator = ","
			next
		endif
	endif
	$json &= '],"sample":'
	if $fonts then
		$json &= UsageJsonText(IniRead($ini_path, $my_name, $FONT_SAMPLE_TEXT_KEY, $FONT_CHOOSER_PREVIEW_TEXT))
	else
		$json &= '""'
	endif
	$json &= ',"voices":['
	$separator = ""
	if $include_voices then
		local $speech_voices = GetSpeechVoices()
		if IsArray($speech_voices) then
			for $voice_index = 1 to $speech_voices[0]
				$json &= $separator & UsageJsonText($speech_voices[$voice_index])
				$separator = ","
			next
		endif
	endif
	$json &= '],"date_presets":['
	$separator = ""
	if $filter = "" or StringInStr($filter, ",date_format,", $STR_CASESENSE) then
		for $date_index = 0 to UBound($DATE_FORMAT_PRESETS)-1
			$json &= $separator & UsageJsonText($DATE_FORMAT_PRESETS[$date_index])
			$separator = ","
		next
	endif
	$json &= '],"notification_sounds":['
	$separator = ""
	if $include_sounds then
		for $sound_index = 1 to $notification_sounds[0][$NOTIFICATION_KEY]
			local $sound_key = $notification_sounds[$sound_index][$NOTIFICATION_KEY]
			if CheckForBannedKeys($sound_key) then continueloop
			local $sound_json = ServerOptionJson(StringLeft($sound_key, 5) = "hiit_" ? $my_name : $SOUNDS_SECTION, $sound_key, ReadNotificationSound($sound_key))
			$json &= $separator & StringTrimRight($sound_json, 1) & ',"label":' & UsageJsonText($notification_sounds[$sound_index][$NOTIFICATION_LABEL]) & _
				',"beep":' & ($notification_sounds[$sound_index][$NOTIFICATION_KIND] = $NOTIFICATION_BEEP_PARAMS ? "true" : "false") & _
				',"speech":' & ($notification_sounds[$sound_index][$NOTIFICATION_KIND] = $NOTIFICATION_SPEECH_PARAMS ? "true" : "false") & '}'
			$separator = ","
		next
	endif
	$json &= '],"alert_types":['
	if $include_sounds then
		for $alert_index = 0 to UBound($LIST_VIEW_NOTIFY_TYPES)-1
			$json &= ($alert_index ? "," : "") & UsageJsonText($LIST_VIEW_NOTIFY_TYPES[$alert_index])
		next
	endif
	$json &= '],"options":['

	$separator = ""
	if $include_voices and ($filter = "" or StringInStr($filter, ",voice_test_string,", $STR_CASESENSE)) then
		$json &= ServerOptionJson($my_name, "voice_test_string", KeyBindIniRead($ini_path, $my_name, "voice_test_string", $VOICE_TEST_STRING))
		$separator = ","
	endif
	local $hiit_defaults[7][2] = [["hiit_default_total_time", 4], ["hiit_default_work_time", 40], _
		["hiit_default_rest_time", 20], ["hiit_default_get_ready_time", 10], ["hiit_default_finish_pips", "true"], _
		["hiit_default_pips", "false"], ["hiit_default_task", ""]]
	for $hiit_index = 0 to UBound($hiit_defaults)-1
		local $hiit_key = $hiit_defaults[$hiit_index][0]
		if $filter <> "" and not StringInStr($filter, "," & $hiit_key & ",", $STR_CASESENSE) then continueloop
		$json &= $separator & ServerOptionJson($my_name, $hiit_key, KeyBindIniRead($ini_path, $my_name, $hiit_key, $hiit_defaults[$hiit_index][1]))
		$separator = ","
	next
	local $wanted[4] = [3, $my_name, "mail", $SOUNDS_SECTION]
	local $sections = KeyBindIniReadWantedSections($ini_path, $wanted)
	if not IsArray($sections) then return $json & ']}'
	for $index = 1 to $sections[0][0]
		local $section = $sections[$index][1]
		if not IsArray($section) then continueloop
		for $row = 1 to $section[0][0]
			local $key = $section[$row][0]
			if $include_voices and StringLower($key) = "voice_test_string" then continueloop
			if CheckForBannedKeys($key) then continueloop
			if $filter <> "" and not StringInStr($filter, "," & StringLower($key) & ",", $STR_CASESENSE) then continueloop
			local $value = ReadIniSnapshotField($sections, $sections[$index][0], $key, "")
			$json &= $separator & ServerOptionJson($sections[$index][0], $key, $value)
			$separator = ","
		next
	next
	return $json & ']}'
endfunc


; Formats one saved preference for Options reads and change notifications.
; Takes the section, key and stored text; reads mail security flags and uses
; GetOptionTip(). Returns one JSON record with value, protected, encrypted
; and tip fields. Encrypted mail text requires Origin checking; passwords
; are never disclosed. Callers exclude blacklisted keys. Writes nothing and
; logs nothing; decryption occurs only when preparing the response.
func ServerOptionJson($section, $key, $value)
	local $protected = false
	local $encrypted = $section = "mail" and ServerOptionStoredEncrypted($key, $value)
	if $section = "mail" and StringRegExp($key, "(?i)\A(?:" & $SERVER_MAIL_SECRET_KEYS & ")\z") then
		if $key = "mail_pass" or ($encrypted and $server_secure <> $ON) then
			$protected = true
			$value = ""
		elseif $value <> "" and $encrypted then
			local $decoded = MailDecrypt($value, $my_name)
			if not @error then
				$value = $decoded
			else
				$protected = true
				$value = ""
			endif
		endif
	endif
	return '{"section":' & UsageJsonText($section) & ',"key":' & UsageJsonText($key) & _
		',"value":' & UsageJsonText($value) & ',"protected":' & ($protected ? "true" : "false") & _
		',"encrypted":' & ($encrypted ? "true" : "false") & _
		',"tip":' & UsageJsonText(GetOptionTip($key)) & '}'
endfunc


; Watches the directories containing the main and schedule ini files.
; close releases existing notification handles and returns true. Otherwise
; reads ini_path/ini_schedules, watches their unique parent directories and
; returns true only when both directories can be watched. Failed handles
; are logged; no periodic file scan substitutes for a failed notification.
; ServerStart()/ServerStop() call this; no preferences or files are written.
func ServerEventsWatch($close=false)
	for $watched_folder in MapKeys($server_event_watches)
		_WinAPI_FindCloseChangeNotification($server_event_watches[$watched_folder])
	next
	local $empty[]
	$server_event_watches = $empty
	if $close then return true
	local $paths[2] = [$ini_path, $ini_schedules], $ready = true
	for $path in $paths
		local $folder = GetParent(_PathFull($path))
		if MapExists($server_event_watches, $folder) then continueloop
		local $watch = _WinAPI_FindFirstChangeNotification($folder, BitOr($FILE_NOTIFY_CHANGE_FILE_NAME, $FILE_NOTIFY_CHANGE_LAST_WRITE, $FILE_NOTIFY_CHANGE_SIZE), false)
		if not $watch then
			ServerLog("Cannot watch report configuration directory: " & $folder, 1)
			$ready = false
			continueloop
		endif
		$server_event_watches[$folder] = $watch
	next
	return $ready
endfunc


; Excludes unrelated directory writes from report configuration reads.
; Reads ini_path, ini_schedules and the last successful file stamps. Returns
; true if either file's identity, write time or size differs, false otherwise.
; Reads file metadata only; event service calls this after a notification or
; an explicit status change, never through a periodic file-check timer.
func ServerEventsHaveFileChanges()
	return SentinelFileState($ini_path) <> $server_event_file_stamps[0] or SentinelFileState($ini_schedules) <> $server_event_file_stamps[1]
endfunc


; Describes report definitions independently of unrelated preference writes.
; Reads the main ini sections, schedule ini and current master/suspension
; switches. Returns a map indexed by HotKeys/Triggers/Sentinels/Schedules,
; or false with @error 1 after a failed/unstable read. Definition strings stay
; in memory and are never sent to browsers. Ignores option counters, mail,
; authorization and other excluded sections; schedule details are included.
; Event service calls this after a directory notification, not on a timer.
func ServerEventsReports()
	local $main_stamp = SentinelFileState($ini_path), $schedule_stamp = SentinelFileState($ini_schedules)
	local $names = KeyBindIniReadSectionNames($ini_path)
	if not IsArray($names) then return SetError(1, 0, false)
	local $sections = KeyBindIniReadWantedSections($ini_path, $names)
	if @error or not IsArray($sections) then return SetError(1, 0, false)
	local $reports[]
	$reports["HotKeys"] = String($suspended)
	$reports["Triggers"] = $suspended & "|" & $do_triggers & "|" & $do_window_triggers & "|" & $do_system_triggers & "|" & $do_clipboard_triggers
	$reports["Sentinels"] = $suspended & "|" & $do_sentinel
	$reports["Schedules"] = $suspended & "|" & $schedules_enabled & "|"
	if FileExists($ini_schedules) then
		$reports["Schedules"] &= FileRead($ini_schedules)
		if @error then return SetError(1, 0, false)
	endif
	for $index = 1 to $sections[0][0]
		local $name = $sections[$index][0], $rows = $sections[$index][1], $kind = ""
		if not IsArray($rows) then continueloop
		switch $name
			case $SENTINELS_SECTION
				$kind = "Sentinels"
			case $WINTRIGGERS_SECTION, $EVENTTRIGGERS_SECTION, $CLIPBOARDTRIGGERS_SECTION
				$kind = "Triggers"
			case else
				if InArray($ignore_sections, $name) or $name = $ALL_APPS or StringLeft($name, 7) = "backup_" then continueloop
				$kind = "HotKeys"
		endswitch
		$reports[$kind] &= UsageJsonText($name)
		for $row = 1 to $rows[0][0]
			$reports[$kind] &= UsageJsonText($rows[$row][0]) & UsageJsonText($rows[$row][1])
		next
	next
	if SentinelFileState($ini_path) <> $main_stamp or SentinelFileState($ini_schedules) <> $schedule_stamp then return SetError(1, 0, false)
	$server_event_file_stamps[0] = $main_stamp
	$server_event_file_stamps[1] = $schedule_stamp
	return $reports
endfunc


; Collects current preference and app-list changes while the listener runs.
; force bypasses the one-second metadata check interval. Reads ini_path,
; my_name, sounds, the saved option snapshot and app-token maps; updates the
; snapshot and pending-change maps. SentinelFileState() checks high-resolution
; write time, file identity and size; only a changed file is read. The first
; successful read establishes a baseline without notifications. Later reads
; retain the latest stored value per changed key, including empty resets.
; Unstable or failed reads retain the previous snapshot for a later retry.
; App-list comparisons contain labels and kinds, never tokens. Returns no
; value. Listener startup, file-change events and explicit Options requests
; call this; no setting is saved and no Task or log entry is created.
func ServerTrackOptions($force=false)
	if $server_listener = -1 then return
	if not $force and $server_option_check <> 0 and TimerDiff($server_option_check) < $SERVER_CHANGE_CHECK_MS then return
	$server_option_check = TimerInit()
	local $stamp = SentinelFileState($ini_path)
	if $stamp <> "" and (not $server_option_ready or $stamp <> $server_option_stamp) then
		local $wanted[4] = [3, $my_name, "mail", $SOUNDS_SECTION]
		local $sections = KeyBindIniReadWantedSections($ini_path, $wanted)
		if @error or not IsArray($sections) then return
		if SentinelFileState($ini_path) <> $stamp then return
		local $current[], $security_changed = false
		for $index = 1 to $sections[0][0]
			local $section = $sections[$index][1]
			if not IsArray($section) then continueloop
			for $row = 1 to $section[0][0]
				local $key = $section[$row][0]
				if CheckForBannedKeys($key) then continueloop
				local $identity = StringLower($sections[$index][0] & "|" & $key)
				if MapExists($current, $identity) then continueloop
				local $entry[3] = [$sections[$index][0], $key, IniUnquoteValue($section[$row][1])]
				$current[$identity] = $entry
				if not $server_option_ready then continueloop
				local $changed = not MapExists($server_option_snapshot, $identity)
				if not $changed then
					local $previous = $server_option_snapshot[$identity]
					$changed = not ($previous[2] == $entry[2])
				endif
				if not $changed then continueloop
				$server_option_changes[$identity] = $entry
				if $key = "server_secure" or $key = "server_uses_tokens" then $security_changed = true
			next
		next
		for $identity in MapKeys($server_option_snapshot)
			if MapExists($current, $identity) then continueloop
			local $removed = $server_option_snapshot[$identity]
			$removed[2] = ""
			$server_option_changes[$identity] = $removed
		next
		if $security_changed then
			for $identity in MapKeys($current)
				local $mail = $current[$identity]
				if $mail[0] = "mail" then $server_option_changes[$identity] = $mail
			next
		endif
		$server_option_snapshot = $current
		$server_option_stamp = $stamp
		$server_option_ready = true
	endif
	local $apps = ServerAppAccessData()
	if $server_apps_snapshot <> "" and $apps <> $server_apps_snapshot then $server_apps_changed = true
	$server_apps_snapshot = $apps
endfunc


; Supplies pending Options changes once to the next requesting page.
; Takes no parameters; updates the tracker before reading its pending maps.
; Returns a JSON object with an options array and, only after an app-list
; change, an apps array. Values use ServerOptionJson() at response time so
; mail disclosure follows current security settings. Clears the pending maps
; after building the payload; ordinary status and option reads never clear
; them. Event delivery builds this payload once and broadcasts it to all
; connected tabs; an explicit changes request consumes its own payload.
; A lost response requires a page refresh to recover the full current state.
func ServerOptionsChanges()
	ServerTrackOptions(true)
	local $json = '{"options":[', $separator = ""
	for $identity in MapKeys($server_option_changes)
		local $entry = $server_option_changes[$identity]
		$json &= $separator & ServerOptionJson($entry[0], $entry[1], $entry[2])
		$separator = ","
	next
	$json &= "]"
	if $server_apps_changed then $json &= "," & StringTrimRight(StringTrimLeft($server_apps_snapshot, 1), 1)
	local $empty[]
	$server_option_changes = $empty
	$server_apps_changed = false
	return $json & "}"
endfunc


; Reports whether one mail text value is stored encrypted. Takes the key
; and stored text; mirrors the MailReadSecret() detection so the web
; reader and the desktop display agree. Only the six MailSaveValue()
; text fields can be encrypted; other keys always return false.
func ServerOptionStoredEncrypted($key, $stored)
	switch $key
		case "smtp_server", "mail_user", "mail_pass", "from_name", "from_address", "to_address"
			if StringLeft($stored, 4) = "ENC:" then return true
			if IsCorzBlob($stored) then return true
			if StringRegExp($stored, "^[0-9A-F]+$") and StringLen($stored) >= 32 and not Mod(StringLen($stored), 2) then return true
			return false
		case else
			return false
	endswitch
endfunc


; Saves a report Task only while its saved text matches the displayed original.
; Takes [registered control ID, original Task, replacement Task]. Reads the
; control registry and ini_schedules. Returns true after an existing control
; function saves and RecordTaskHistory() records the replacement; false with
; @error 1 for an unsupported control, 2 for a missing definition, 6 for changed
; original text, 4 when saved text cannot be verified, or the control
; function's error for a rejected save. Only
; HotKeyControl(), TriggerControl(), ScheduleControl() and SentinelControl() are
; permitted; Sentinel file Tasks resolve through linked tasks and group Tasks
; resolve through their group. ServerRunTask()
; invokes this through its queue.
func ServerSaveTask($request)
	if not MapExists($server_controls, $request[0]) then return SetError(2, 0, false)
	local $control = $server_controls[$request[0]], $parts = $control[1], $current = ""
	if $control[0] = "ScheduleControl" then
		local $section = KeyBindIniReadSection($ini_schedules, $parts[2])
		if not IsArray($section) then return SetError(2, 0, false)
		$current = KeyBindIniRead($ini_schedules, $parts[2], "task", "")
	elseif $control[0] = "HotKeyControl" or $control[0] = "TriggerControl" or $control[0] = "SentinelControl" then
		$parts[1] = "get"
		$current = Call($control[0], $parts)
		if @error then return SetError(2, 0, false)
	else
		return SetError(1, 0, false)
	endif
	if StringCompare($current, $request[1], $STR_CASESENSE) <> 0 then return SetError($SERVER_SAVE_CONFLICT, 0, false)
	local $save_group = ""
	for $save_index = 3 to $parts[0]
		if StringLeft($parts[$save_index], 6) = "group=" then $save_group = StringTrimLeft($parts[$save_index], 6)
	next
	$parts[1] = $save_group = "" ? "edit" : "editgroup"
	$parts[0] += 1
	redim $parts[$parts[0]+1]
	$parts[$parts[0]] = "task=" & $request[2]
	local $saved = Call($control[0], $parts), $error = @error, $extended = @extended
	if not $saved then return SetError($error ? $error : 1, $extended, false)
	if $control[0] = "ScheduleControl" then
		$current = KeyBindIniRead($ini_schedules, $parts[2], "task", "")
	else
		$parts = $control[1]
		$parts[1] = "get"
		$current = Call($control[0], $parts)
		if @error then return SetError(4, 0, false)
	endif
	if StringCompare($current, $request[2], $STR_CASESENSE) <> 0 then return SetError(4, 0, false)
	RecordTaskHistory($request[2])
	return true
endfunc


; Writes an on-demand activation snapshot using the shared HTML template and
; CSS. Takes a filename stem, visible title and status, label-to-count map, escaped
; cards, comma-separated kind choices, regeneration command and optional
; escaped Scope options, a status-enabled flag (true by default), an
; internal refresh function plus its original argument, and an optional
; selected filter value marking the matching Scope or Kind option. Registers
; that pair for HTTP reloads, preserving report selection while reading current state.
; Shows the user's saved HotKey for the report command or its control report
; command when one exists. Reads ServerDir(); returns the HTML
; path after loopback browser launch, or false with REPORT_ERROR_WRITE or
; REPORT_ERROR_OPEN (server startup or browser launch). Replaces only the named
; HTML atomically; existing CSS is preserved. Starts or renews Server. Adds
; the stem's New button, which runs its desktop wizard through the server.
; Called by Sentinel, HotKey, Trigger and Schedule reports.
func WriteActivationReport($stem, $title, $status, $counts, $cards, $kinds, $command, $scope_options="", $enabled=true, $refresh_function="", $refresh_argument=default, $selected="")
	if not EnsureReportStylesheet() then return SetError($REPORT_ERROR_WRITE, 0, false)
	local $path = ServerDir() & "\" & $stem & ".html", $temp_path = $path & ".tmp"
	if not FileInstall("Resources\Reporting.html", $temp_path, $FC_OVERWRITE) then return SetError($REPORT_ERROR_WRITE, 0, false)
	local $html = FileRead($temp_path)
	if @error then return SetError($REPORT_ERROR_WRITE, 0, false)
	local $summary = "", $choices = '<option value=""' & ($selected = "" ? " selected" : "") & '>All kinds</option>'
	for $label in MapKeys($counts)
		$summary &= '<p data-count="' & EscapeMarkupValue($label) & '">' & EscapeMarkupValue($label) & '<strong>' & $counts[$label] & '</strong></p>'
	next
	local $kind_list = StringSplit($kinds, ",", $STR_ENTIRESPLIT)
	for $i = 1 to $kind_list[0]
		local $kind_selected = ""
		if $scope_options = "" and $selected <> "" and StringLower($kind_list[$i]) = StringLower($selected) then $kind_selected = " selected"
		$choices &= '<option' & $kind_selected & '>' & EscapeMarkupValue($kind_list[$i]) & '</option>'
	next
	$html = StringReplace($html, "__TITLE__", EscapeMarkupValue($title))
	$html = StringReplace($html, "__STATUS_CLASS__", $enabled ? "" : " off")
	; Shorten "Sentinels enabled" to "enabled" beside the title.
	local $short_status = $status
	if StringLeft($short_status, StringLen($title)+1) = $title & " " then $short_status = StringTrimLeft($short_status, StringLen($title)+1)
	$short_status = StringReplace($short_status, "KeyBind ", "")
	$html = StringReplace($html, "__STATUS_SHORT__", EscapeMarkupValue($short_status))
	$html = StringReplace($html, "__SUMMARY__", $summary)
	$html = StringReplace($html, "__KINDS__", $choices)
	local $scope_filter = $scope_options = "" ? "" : '<label class="period scope-filter">Scope<span class="report-select"><select id="scope" title="Show bindings from one ' & _
		'application scope, or all scopes. This only filters the report; it does not change which bindings are active.">' & $scope_options & '</select></span></label>'
	$html = StringReplace($html, "__SCOPE_FILTER__", $scope_filter)
	local $activator_options = ""
	if $stem = "HotKeys" and IsArray($all_keys) then
		for $activator_index = 1 to $all_keys[0]
			$activator_options &= '<option value="' & EscapeMarkupValue($all_keys[$activator_index]) & '">' & EscapeMarkupValue($all_keys[$activator_index]) & '</option>'
		next
	endif
	$html = StringReplace($html, "__HOTKEY_ACTIVATORS__", $activator_options)
	$html = StringReplace($html, "__SERVER_ENABLED__", $server_enabled = $ON ? "1" : "0")
	$html = StringReplace($html, "__REPORT_REVISION__", EscapeMarkupValue($server_generation & ":" & $server_event_revision))
	$html = StringReplace($html, "__GENERATED__", EscapeMarkupValue(_NowCalc()))
	local $global_rows = KeyBindIniReadSection($ini_path, $GLOBALS)
	local $report_key = FindUserHotKeyInRows($command, $global_rows, true)
	if $report_key = "" then
		local $control_pref = ""
		switch $stem
			case "Sentinels"
				$control_pref = "SentinelControl(report"
			case "Schedules"
				$control_pref = "ScheduleControl(report"
			case "HotKeys"
				$control_pref = "HotKeyControl(report"
			case "Triggers"
				$control_pref = "TriggerControl(report"
		endswitch
		if $control_pref <> "" then $report_key = FindUserHotKeyInRows($control_pref, $global_rows, true)
	endif
	local $help = '<!-- keeps footer [data-task] for KeyBind.js connection messages --><code data-task hidden>' & EscapeMarkupValue($command) & '</code>'
	if $report_key <> "" then
		$help = 'Hit <code>' & EscapeMarkupValue(FriendlyHotKey($report_key)) & '</code> to create a report like this at any time.' & $help
	else
		$help = '<code data-task tabindex="0" title="Click to select this command." onclick="getSelection().selectAllChildren(this)" onkeydown="if(event.key===' & Chr(39) & 'Enter' & Chr(39) & '||event.key===' & Chr(39) & ' ' & Chr(39) & '){event.preventDefault();getSelection().selectAllChildren(this)}">' & EscapeMarkupValue($command) & '</code> created this report.'
	endif
	local $new_button = ""
	switch $stem
		case "HotKeys"
			$new_button = '<button type="button" class="report-new" data-command="NewHotKey()" title="Open the New HotKey wizard in KeyBind.">New HotKey</button>'
		case "Triggers"
			$new_button = '<button type="button" class="report-new" data-command="NewTrigger()" title="Open the New Trigger wizard in KeyBind.">New Trigger</button>'
		case "Sentinels"
			$new_button = '<button type="button" class="report-new" data-command="NewSentinel()" title="Open the New Sentinel wizard in KeyBind.">New Sentinel</button>'
		case "Schedules"
			$new_button = '<button type="button" class="report-new" data-command="NewSchedule()" title="Open the New Schedule wizard in KeyBind.">New Schedule</button>'
	endswitch
	$html = StringReplace($html, "__REPORT_HELP__", $help)
	$html = StringReplace($html, "__NEW_BUTTON__", $new_button)
	$html = StringReplace($html, "__CARDS__", $cards)
	$html = StringReplace($html, "__SERVER_PLAYGROUND__", ServerPlayground())
	$html = StringReplace($html, "__SERVER_KEEP_ALIVE__", ServerKeepAliveRow())
	local $file = FileOpen($temp_path, BitOr($FO_OVERWRITE, $FO_UTF8_NOBOM))
	if $file = -1 then return SetError($REPORT_ERROR_WRITE, 0, false)
	local $written = FileWrite($file, $html)
	FileClose($file)
	if not $written then return SetError($REPORT_ERROR_WRITE, 0, false)
	if not _WinAPI_MoveFileEx($temp_path, $path, BitOr($MOVE_FILE_REPLACE_EXISTING, $MOVE_FILE_WRITE_THROUGH)) then return SetError($REPORT_ERROR_WRITE, 0, false)
	if $refresh_function <> "" then ServerRegisterReport($path, $refresh_function, $refresh_argument)
	if not ServerOpen($path) then return SetError($REPORT_ERROR_OPEN, @extended, false)
	return $path
endfunc


; Keeps HotKey and Trigger cards compact while making tasks and exact settings
; selectable on demand. Takes the visible heading, kind, enabled flag and pre-
; escaped overview/details HTML; returns one card using the existing
; Sentinel CSS and registers its control in the Server maps. Optional scope is its raw HotKey owner, encoded for
; exact browser filtering. The internal switch function and counted arguments
; register the saved-state button. Details start collapsed; search includes
; their text. These arguments are generated by the report, not browser input.
func ActivationReportCard($heading, $kind, $enabled, $overview, $details, $scope="", $switch_function="", $switch_parts=default)
	local $state = $enabled ? "Enabled" : "Disabled"
	return '<article class="sentinel-card" data-kind="' & EscapeMarkupValue($kind) & '" data-state="' & $state & '" data-scope="' & EscapeMarkupValue($scope) & '"><header><h2>' & _
		EscapeMarkupValue($heading) & '</h2>' & ServerStateControl($kind, $enabled, $switch_function, $switch_parts) & '</header><dl>' & $overview & _
		'</dl><details><summary title="Expand or collapse the saved definition and runtime details for this item.">Details</summary>' & $details & '</details></article>' & @LF
endfunc


; Renames the saved definition selected by a report heading.
; Takes [count, control ID, new name] and reads the server control registry.
; Returns true after saving, or false for invalid, missing, conflicting or
; unwritable definitions. Schedule renames retain the existing section keys.
func ServerRenameReportItem($request)
	local $id = $request[1], $name = StringStripWS($request[2], $STR_STRIP_ENDS)
	if $name = "" or not MapExists($server_controls, $id) then return false
	local $control = $server_controls[$id], $parts = $control[1], $old_name = $parts[2]
	switch $control[0]
		case "ScheduleControl"
			local $changes[], $stage = StageIniSectionChanges($old_name, $changes, default, default, $ini_schedules, $name)
			if not IsMap($stage) then return false
			local $stages[2] = [1, $stage]
			if not CommitIniStages($stages) then return false
			if $current_preset = $old_name then $current_preset = $name
			ReloadScheduleControlState()
			return true
		case "TriggerControl"
			local $lookup = $parts
			$lookup[1] = "get"
			$lookup[0] += 1
			redim $lookup[$lookup[0]+1]
			$lookup[$lookup[0]] = "field=raw"
			TriggerControl($lookup)
			if @error then return false
			if $parts[3] = "kind=window" then
				$lookup[$lookup[0]] = "field=catcher"
				local $catcher = TriggerControl($lookup)
				if @error then return false
				local $alias = Map($catcher, true)
				if $alias <> $catcher and KeyBindIniRead($strings_ini, $TITLE_MAPPINGS_SECTION, $alias, "") = $catcher then
					if $alias <> $name and KeyBindIniRead($strings_ini, $TITLE_MAPPINGS_SECTION, $name, "") <> "" then return false
					if $name = $GLOBALS or $name = $ALL_APPS or $name = $ALL_APPS_PRETTY then return false
					local $mapping_changes[], $mapping_rename[]
					$mapping_rename[$alias] = $name
					if not SaveIniSectionChanges($TITLE_MAPPINGS_SECTION, $mapping_changes, default, $mapping_rename, $strings_ini) then return false
					UpdateMappings()
					NotifyTriggerChanged("edit", $name)
					return true
				endif
			endif
		case "SentinelControl"
			; SentinelControl validates the saved name and retargets watcher state.
		case else
			return false
	endswitch
	$parts[1] = "edit"
	$parts[0] += 1
	redim $parts[$parts[0]+1]
	$parts[$parts[0]] = "name=" & $name
	return Call($control[0], $parts)
endfunc


; Orders report row positions alphabetically by key without moving payloads.
; Takes a counted key array; reads no globals. Returns a counted position
; array containing the keys in case-insensitive ascending order for ordered
; emission. Used to list report cards alphabetically; payloads stay with
; their key through the returned positions.
func ReportRowOrder($keys)
	local $count = $keys[0]
	local $order[$count+1]
	$order[0] = $count
	for $i = 1 to $count
		$order[$i] = $i
	next
	for $i = 2 to $count
		local $at = $order[$i], $key = StringLower($keys[$at]), $j = $i
		while $j > 1 and StringLower($keys[$order[$j-1]]) > $key
			$order[$j] = $order[$j-1]
			$j -= 1
		wend
		$order[$j] = $at
	next
	return $order
endfunc


; Reports saved keyboard, wheel and mouse bindings without changing
; registration. Takes the counted HotKeyControl argument array; an optional
; HotKey defaults to Global, and scope= opens the full report with the Scope
; filter preselected to it. A missing scope fails. The page records its full
; report command. Reads ini_path, ignore_sections, mappings, key definitions
; and suspension state. Returns Server\HotKeys.html, or false/error
; 1 for invalid input, 2 for a missing scope/binding, 4 for file failure or 6
; for server/browser failure. Includes duplicate saved rows; no HotKey is
; registered or reloaded.
func ReportHotKeys($parts)
	UpdateMappings()
	local $hotkey = "", $scope = "", $has_scope = false
	for $i = 2 to $parts[0]
		local $argument = StringStripWS($parts[$i], $STR_STRIP_ENDS)
		if StringLeft($argument, StringLen("scope=")) = "scope=" then
			if $has_scope then return SetError($HOTKEY_CONTROL_INVALID, 0, false)
			$scope = Map(StringStripWS(StringTrimLeft($argument, StringLen("scope=")), $STR_STRIP_ENDS))
			$has_scope = true
			if $scope = "" or $scope = $ALL_APPS or InArray($ignore_sections, $scope) or StringRegExp($scope, "[\[\]\r\n]") then return SetError($HOTKEY_CONTROL_INVALID, 0, false)
		else
			if $hotkey <> "" or $i <> 2 or not ValidControlHotKey($argument) then return SetError($HOTKEY_CONTROL_INVALID, 0, false)
			$hotkey = NormaliseHotKeyModifiers(BraceHotKeyActivator(StripDisabledMarker($argument)))
		endif
	next
	local $names = KeyBindIniReadSectionNames($ini_path), $wanted[1] = [0]
	if not IsArray($names) then return SetError($HOTKEY_CONTROL_WRITE, 0, false)
	for $i = 1 to $names[0]
		if InArray($ignore_sections, $names[$i]) or $names[$i] = $ALL_APPS or StringLeft($names[$i], 7) = "backup_" then continueloop
		ArrayAdd($wanted, $names[$i], true)
	next
	if $scope <> "" and not InArray($wanted, $scope) then return SetError($HOTKEY_CONTROL_TARGET, 0, false)
	local $sort_keys[1] = [0], $sort_raws[1] = [0]
	for $i = 1 to $wanted[0]
		if $wanted[$i] = $GLOBALS then continueloop
		ArrayAdd($sort_keys, Map($wanted[$i], true))
		ArrayAdd($sort_raws, $wanted[$i])
	next
	local $scope_order = ReportRowOrder($sort_keys), $sorted[1] = [0]
	if InArray($wanted, $GLOBALS) then ArrayAdd($sorted, $GLOBALS)
	for $k = 1 to $scope_order[0]
		ArrayAdd($sorted, $sort_raws[$scope_order[$k]])
	next
	$wanted = $sorted
	local $scope_pairs[$wanted[0]+1][2], $app_count = 0
	for $i = 1 to $wanted[0]
		if $wanted[$i] = $GLOBALS then continueloop
		$scope_pairs[$app_count][0] = $wanted[$i]
		$scope_pairs[$app_count][1] = Map($wanted[$i], true)
		$app_count += 1
	next
	if $app_count > 1 then _ArraySort($scope_pairs, 0, 0, $app_count-1, 1)
	local $scope_options = '<option value=""' & ($scope = "" ? " selected" : "") & '>All HotKeys</option>'
	$scope_options &= '<option value="' & EscapeMarkupValue($GLOBALS) & '"' & ($scope = $GLOBALS ? " selected" : "") & '>' & EscapeMarkupValue($GLOBALS) & '</option>'
	for $i = 0 to $app_count-1
		$scope_options &= '<option value="' & EscapeMarkupValue($scope_pairs[$i][0]) & '"' & ($scope_pairs[$i][0] = $scope ? " selected" : "") & '>' & EscapeMarkupValue($scope_pairs[$i][1]) & '</option>'
	next
	local $report_command = "Report(HotKeys"
	for $part_index = 2 to $parts[0]
		$report_command &= "|" & $parts[$part_index]
	next
	$report_command &= ")"
	local $sections = KeyBindIniReadWantedSections($ini_path, $wanted), $cards = "", $count = 0, $enabled_count = 0, $scope_count = 0
	local $counts[]
	$counts["HotKeys"] = 0
	$counts["Scopes"] = 0
	$counts["Keyboard"] = 0
	$counts["Wheel"] = 0
	$counts["Mouse"] = 0
	for $wanted_index = 1 to $wanted[0]
		local $owner = $wanted[$wanted_index], $rows = 0, $in_scope = 0
		for $section = 1 to $sections[0][0]
			if $sections[$section][0] = $owner then
				$rows = $sections[$section][1]
				exitloop
			endif
		next
		if not IsArray($rows) then continueloop
		local $row_keys[1] = [0], $row_raws[1] = [0], $row_tasks[1] = [0]
		for $row = 1 to $rows[0][0]
			if $rows[$row][0] = "suspended" then continueloop
			if $hotkey <> "" and HotKeyConflictForm($rows[$row][0]) <> HotKeyConflictForm($hotkey) then continueloop
			ArrayAdd($row_keys, FriendlyHotKey($rows[$row][0]))
			ArrayAdd($row_raws, $rows[$row][0])
			ArrayAdd($row_tasks, $rows[$row][1])
		next
		local $row_order = ReportRowOrder($row_keys)
		for $k = 1 to $row_order[0]
			local $raw = $row_raws[$row_order[$k]], $task = $row_tasks[$row_order[$k]]
			local $enabled = not TriggerDisabled($raw), $kind = "Keyboard"
			if IsWheelTrigger(StripDisabledMarker($raw)) then $kind = "Wheel"
			if IsClickTrigger(StripDisabledMarker($raw)) then $kind = "Mouse"
			local $overview = ReportSetting("Scope", Map($owner, true))
			if $suspended = $ON then $overview &= ReportSetting("Status", "KeyBind suspended")
			local $details = '<dl>' & ReportSetting("Catcher", $owner) & '</dl><h3>Task</h3>' & ServerTaskInput($task)
			local $switch[4] = [3, "", $raw, "scope=" & $owner]
			$cards &= ActivationReportCard(FriendlyHotKey($raw), $kind, $enabled, $overview, $details, $owner, "HotKeyControl", $switch)
			$count += 1
			$in_scope += 1
			$counts[$kind] += 1
			if $enabled then $enabled_count += 1
		next
		if $in_scope then $scope_count += 1
	next
	if $hotkey <> "" and not $count then return SetError($HOTKEY_CONTROL_TARGET, 0, false)
	$counts["HotKeys"] = $count
	$counts["Scopes"] = $scope_count
	$counts["Enabled"] = $enabled_count
	$counts["Disabled"] = $count-$enabled_count
	local $status = $suspended = $ON ? "KeyBind suspended" : "KeyBind enabled"
	local $path = WriteActivationReport("HotKeys", "HotKeys", $status, $counts, $cards, "Keyboard,Wheel,Mouse", $report_command, $scope_options, $suspended = $OFF, _
		"ReportHotKeys", $parts), $error = @error
	if $error then return SetError($error = $REPORT_ERROR_OPEN ? $HOTKEY_CONTROL_OPEN : $HOTKEY_CONTROL_WRITE, 0, false)
	return $path
endfunc


; Creates, edits, switches, deletes, queries or reports saved triggers without
; dialogs or a restart. Takes action, target and settings, with task= last;
; reads trigger definitions, Title Mappings and runtime switches. Edit creates a
; missing definition only with a kind and complete valid settings. Mutations
; return true, get returns the requested typed value and report returns its HTML
; path. Failure returns false/error 1 for invalid input, 2 for
; missing/ambiguous/occupied targets, 3 for a conflicting friendly mapping, 4
; for file failure and 5 for report launch failure. Definitions and optional new
; mappings are staged before persistence; existing mappings are never redirected
; or deleted.
func TriggerControl($command)
	local $parts
	if IsArray($command) then
		$parts = $command
	else
		TrimCommandLine($command, true)
		$parts = SplitTriggerControlParameters($command)
	endif
	if not IsArray($parts) then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
	local $action = StringLower(StringStripWS($parts[1], $STR_STRIP_ENDS))
	if $action = "report" then
		if $parts[0] > 2 then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
		local $report_kind = ""
		if $parts[0] = 2 then
			if StringLeft($parts[2], StringLen("kind=")) <> "kind=" then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
			$report_kind = TriggerTypeName(StringStripWS(StringTrimLeft($parts[2], StringLen("kind=")), $STR_STRIP_ENDS))
			if $report_kind = "" then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
		endif
		local $report_path = ReportTriggers($report_kind)
		return SetError(@error, @extended, $report_path)
	endif
	if $parts[0] < 2 or not StringRegExp($action, "^(new|edit|enable|disable|toggle|delete|get)$") then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
	local $target = StringStripWS($parts[2], $STR_STRIP_ENDS), $fields[], $kind = ""
	if $target = "" then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
	for $i = 3 to $parts[0]
		local $equals = StringInStr($parts[$i], "="), $key = StringLower(StringStripWS(StringLeft($parts[$i], $equals-1), $STR_STRIP_ENDS))
		if $equals < 2 then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
		if not StringRegExp($key, "^(kind|name|enabled|task|field|catcher|exact|always|grace|event|filter|minutes|mode|pattern|case_sensitive)$") or MapExists($fields, $key) then _
			return SetError($TRIGGER_CONTROL_INVALID, 0, false)
		$fields[$key] = StringMid($parts[$i], $equals+1)
	next
	if MapExists($fields, "kind") then
		$kind = TriggerTypeName(StringStripWS($fields["kind"], $STR_STRIP_ENDS))
		if $kind = "" then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
	endif
	local $found = FindControlTrigger($target, $kind), $find_error = @error
	if not IsMap($found) then return SetError($find_error, 0, false)
	local $exists = $found["exists"], $old_key = "", $task = "", $section = ""
	if $exists then
		$kind = $found["kind"]
		$old_key = $found["key"]
		$task = $found["task"]
		$section = $found["section"]
	endif
	if $action = "get" then
		for $field in MapKeys($fields)
			if $field <> "kind" and $field <> "field" then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
		next
		local $wanted = MapExists($fields, "field") ? StringLower($fields["field"]) : "task"
		if not StringRegExp($wanted, "^(exists|enabled|task|kind|name|raw|catcher|exact|always|grace|event|filter|minutes|mode|pattern|case_sensitive)$") then _
			return SetError($TRIGGER_CONTROL_INVALID, 0, false)
		if $wanted = "exists" then return SetError(0, 0, $exists)
		if not $exists then return SetError($TRIGGER_CONTROL_TARGET, 0, false)
		local $query = TriggerControlValues($kind, $old_key, $task)
		if not MapExists($query, $wanted) then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
		return SetError(0, 0, $query[$wanted])
	endif
	if $action = "new" and $exists then return SetError($TRIGGER_CONTROL_TARGET, 0, false)
	if not $exists and $action <> "new" and $action <> "edit" then return SetError($TRIGGER_CONTROL_TARGET, 0, false)
	if $kind = "" then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
	local $allowed = "kind"
	if $action = "new" or $action = "edit" then
		$allowed &= "|name|enabled|task"
		switch $kind
			case "window"
				$allowed &= "|catcher|exact|always|grace"
			case "system"
				$allowed &= "|event|filter|minutes"
			case "clipboard"
				$allowed &= "|event|mode|pattern|case_sensitive"
		endswitch
	endif
	for $field in MapKeys($fields)
		if not StringRegExp($field, "^(" & $allowed & ")$") then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
	next
	if $action = "edit" and $exists and MapExists($fields, "task") and UBound(MapKeys($fields)) = (MapExists($fields, "kind") ? 2 : 1) then
		if StringStripWS($fields["task"], $STR_STRIP_ENDS) = "" then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
		local $task_changes[]
		$task_changes[$old_key] = $fields["task"]
		if not SaveTriggerControlDefinition($section, $task_changes, default, default) then return SetError(@error, @extended, false)
		if @extended then ReloadTriggerControlState($kind, $old_key, $old_key)
		NotifyTriggerChanged($action, $target)
		return SetError(0, 0, true)
	endif
	local $values = TriggerControlValues($kind, $exists ? $old_key : $target, $task), $mapping_name = ""
	if not $exists then
		if not MapExists($fields, "task") or ($kind <> "window" and not MapExists($fields, "event")) then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
		$values["enabled"] = true
		if $kind <> "window" then $values["name"] = $target
		if $kind = "clipboard" then
			$values["mode"] = "Any"
			$values["case_sensitive"] = true
		endif
	endif
	for $field in MapKeys($fields)
		if $field = "kind" then continueloop
		if StringRegExp($field, "^(enabled|exact|always|case_sensitive)$") then
			local $state = ParseCommandBool($fields[$field])
			if $fields[$field] = "" or $state = $STATE_INVALID then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
			$values[$field] = $state = $ON
		else
			$values[$field] = $fields[$field]
		endif
	next
	if $action = "enable" then $values["enabled"] = true
	if $action = "disable" then $values["enabled"] = false
	if $action = "toggle" then $values["enabled"] = not $values["enabled"]
	local $new_key = "", $changes[], $remove[], $rename[]
	if $action = "delete" then
		$remove[$old_key] = true
	else
		if StringStripWS($values["task"], $STR_STRIP_ENDS) = "" then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
		switch $kind
			case "window"
				$section = $WINTRIGGERS_SECTION
				local $mapped_target = KeyBindIniRead($strings_ini, $TITLE_MAPPINGS_SECTION, StripDisabledMarker($target), "")
				if not $exists and not MapExists($fields, "catcher") and $mapped_target = "" and not StringRegExp($target, "^[<\[]") then _
					return SetError($TRIGGER_CONTROL_TARGET, 0, false)
				$values["catcher"] = Map(StringStripWS($values["catcher"], $STR_STRIP_ENDS))
				if $values["catcher"] = "" or StringRegExp($values["catcher"], "[=\r\n]") then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
				local $bare_catcher = $values["catcher"]
				StripWinTrigger($bare_catcher)
				if not ($bare_catcher == $values["catcher"]) then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
				local $grace = StringLower(StringStripWS($values["grace"], $STR_STRIP_ENDS))
				if $grace <> "" then
					local $duration = StringRegExp($grace, "^(\d+)([smhd]?)$", $STR_REGEXPARRAYMATCH)
					if not IsArray($duration) then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
					$grace = Number($duration[0]) = 0 ? "" : Int($duration[0]) & ($duration[1] = "" ? "s" : $duration[1])
				endif
				$new_key = ($values["always"] ? "*" : "") & ($values["exact"] ? "|" : "") & $values["catcher"] & ($grace = "" ? "" : "|" & $grace)
				if MapExists($fields, "name") then
					$mapping_name = StringStripWS($fields["name"], $STR_STRIP_ENDS)
					if $mapping_name = "" then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
				elseif not $exists and MapExists($fields, "catcher") and $mapped_target = "" and not StringRegExp($target, "^[<\[]") then
					$mapping_name = $target
				endif
			case "system"
				$section = $EVENTTRIGGERS_SECTION
				if MapExists($fields, "minutes") and not StringRegExp($values["event"], "(?i)^Idle(?:End)?$") then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
				local $accepts_filter = StringRegExp($values["event"], "(?i)^(ProcessStart|ProcessEnd|USBIn|USBOut|DisplayChange|WifiChange)$")
				if MapExists($fields, "filter") and not $accepts_filter then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
				if not $accepts_filter then $values["filter"] = ""
				$new_key = BuildSystemControlEvent($values["event"], $values["filter"], $values["minutes"])
				if @error then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
			case "clipboard"
				$section = $CLIPBOARDTRIGGERS_SECTION
				if $values["event"] = "Updated" and (MapExists($fields, "mode") or MapExists($fields, "pattern") or MapExists($fields, "case_sensitive")) then _
					return SetError($TRIGGER_CONTROL_INVALID, 0, false)
				$new_key = BuildClipBoardControlEvent($values["event"], $values["mode"], $values["pattern"], $values["case_sensitive"])
				if @error then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
		endswitch
		if $kind <> "window" then
			local $name = StringStripWS($values["name"], $STR_STRIP_ENDS)
			if $name = "" or StringRegExp($name, "[=|\r\n]") then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
			$new_key &= "|" & $name
		endif
		local $collision = FindControlTrigger($kind = "window" ? $values["catcher"] : $name, $kind)
		if not IsMap($collision) then return SetError($TRIGGER_CONTROL_TARGET, 0, false)
		if $collision["exists"] and not ($collision["key"] == $old_key) then return SetError($TRIGGER_CONTROL_TARGET, 0, false)
		if not $values["enabled"] then $new_key = AddDisabledMarker($new_key)
		$changes[$new_key] = $values["task"]
		if $old_key <> "" and not ($old_key == $new_key) then $rename[$old_key] = $new_key
	endif
	if $action = "delete" then
		if not DeleteWithHistory($DELETION_HISTORY_TRIGGER, $section, $old_key) then return SetError($TRIGGER_CONTROL_WRITE, 0, false)
		ReloadTriggerControlState($kind, $old_key, "")
		NotifyTriggerChanged($action, $target)
		return SetError(0, 0, true)
	endif
	local $saved = SaveTriggerControlDefinition($section, $changes, $remove, $rename, $mapping_name, $kind = "window" ? $values["catcher"] : "")
	local $save_error = @error, $definition_changed = @extended
	if not $saved then return SetError($save_error, $definition_changed, false)
	if $definition_changed then ReloadTriggerControlState($kind, $old_key, $new_key)
	NotifyTriggerChanged($action, $target)
	return SetError(0, 0, true)
endfunc


; Describes one Window, System or Clipboard trigger using its existing parsers.
; Takes kind, raw INI key, exact task and a heading variable; reads trigger
; switches, suspension, mappings and Window grace mode. Returns an escaped
; card with task and matching details collapsed and the visible heading in
; the variable for ordered emission. Does not evaluate catchers, run regular
; expressions, change clipboard data or modify watcher state.
func TriggerReportCard($kind, $raw, $task, byref $heading)
	$heading = StripDisabledMarker($raw)
	local $enabled = not TriggerDisabled($raw), $trigger = $heading, $settings = "", $overview = ""
	local $status = "Enabled"
	if not $enabled then
		$status = "Disabled"
	elseif $suspended = $ON then
		$status = "KeyBind suspended"
	elseif $do_triggers <> $ON then
		$status = "Master switch off"
	elseif not TriggerTypeFiring(StringLower($kind)) then
		$status = $kind & " triggers off"
	endif
	if $status <> "Enabled" and $status <> "Disabled" then $overview &= ReportSetting("Status", $status)
	switch $kind
		case "Window"
			$heading = GetDisplayedWindowTrigger(Map($trigger, true, true))
			local $params = StripWinTrigger($trigger)
			$overview &= ReportSetting("Window", $trigger)
			$settings &= ReportSetting("Exact match", $params[1] ? "Yes" : "No", "exact")
			$settings &= ReportSetting("Always trigger", $params[0] ? "Yes" : "No", "always")
			$settings &= ReportSetting("Grace period", $params[2] = "" ? "None" : $params[2], "grace")
			if $params[2] <> "" then $settings &= ReportSetting("Grace timer", $fixed_trigger_delay = $ON ? "Fixed" : "Resets when reactivated")
		case "System"
			$heading = GetSystemTriggerName($raw)
			local $event = GetSystemTriggerEvent($raw)
			$overview &= ReportSetting("Event", $event)
			if $event = "Idle" or $event = "IdleEnd" then
				$settings &= ReportSetting("Idle minutes", GetSystemTriggerMinutes($raw))
			else
				$settings &= ReportSetting("Event filter", GetSystemTriggerParam($raw))
			endif
		case "Clipboard"
			$heading = GetClipBoardTriggerName($raw)
			$overview &= ReportSetting("Event", GetClipBoardTriggerEvent($raw))
			local $clipboard_matches_case, $mode = GetClipBoardTriggerMode($raw, $clipboard_matches_case)
			local $clipboard_pattern = GetClipBoardTriggerPattern($trigger)
			if $clipboard_pattern <> "" then $settings &= ReportSetting("Text match", $clipboard_pattern)
			$settings &= ReportSetting("Match mode", $mode)
			if GetClipBoardTriggerEvent($raw) = "Text" then
				$settings &= ReportSetting("Case sensitive", $clipboard_matches_case ? "Yes" : "No", "case_sensitive")
			endif
	endswitch
	if $heading = "" then $heading = StripDisabledMarker($raw)
	local $trigger_text = $raw
	if $kind = "Clipboard" then
		if $mode = "Regex" and $clipboard_pattern <> "" then
			$trigger_text = ($clipboard_matches_case ? "(?-i)" : "(?i)") & $clipboard_pattern
		elseif $clipboard_pattern <> "" then
			$trigger_text = $clipboard_pattern
		else
			$trigger_text = GetClipBoardTriggerDescription($trigger)
		endif
	endif
	local $details = '<dl>' & ReportSetting("Trigger", $trigger_text) & $settings & '</dl><h3>Task</h3>' & ServerTaskInput($task)
	if $kind = "Clipboard" then $details = '<dl>' & $settings & ReportSetting("Trigger", $trigger_text) & '</dl><h3>Task</h3>' & ServerTaskInput($task)
	local $control_target = $kind = "Window" ? $trigger : GetSystemTriggerName($raw)
	local $switch[4] = [3, "", $control_target, "kind=" & StringLower($kind)]
	return ActivationReportCard($heading, $kind, $enabled, $overview, $details, "", "TriggerControl", $switch)
endfunc


; Creates a saved-trigger snapshot without changing trigger execution. Takes an
; optional canonical kind; reads the three trigger INI sections and current
; master/type/suspension switches. The Kind filter opens on the requested
; kind and the page records its full report command. Returns
; Server\Triggers.html after browser launch, or false/error 4 for file
; failure or 5 for server/browser failure.
; Counts and
; browser filters describe the included snapshot; each request replaces the same
; file.
func ReportTriggers($kind="")
	UpdateMappings()
	local $wanted[4] = [3, $WINTRIGGERS_SECTION, $EVENTTRIGGERS_SECTION, $CLIPBOARDTRIGGERS_SECTION]
	local $sections = KeyBindIniReadWantedSections($ini_path, $wanted), $cards = "", $count = 0, $enabled_count = 0
	if not FileExists($ini_path) then return SetError($TRIGGER_CONTROL_WRITE, 0, false)
	local $counts[]
	$counts["Triggers"] = 0
	$counts["Window"] = 0
	$counts["System"] = 0
	$counts["Clipboard"] = 0
	for $section = 1 to $sections[0][0]
		local $type = "Window", $rows = $sections[$section][1]
		if not IsArray($rows) then continueloop
		if $sections[$section][0] = $EVENTTRIGGERS_SECTION then $type = "System"
		if $sections[$section][0] = $CLIPBOARDTRIGGERS_SECTION then $type = "Clipboard"
		if $kind <> "" and $kind <> StringLower($type) then continueloop
		local $card_keys[1] = [0], $card_html[1] = [0]
		for $row = 1 to $rows[0][0]
			local $card_heading = ""
			ArrayAdd($card_html, TriggerReportCard($type, $rows[$row][0], $rows[$row][1], $card_heading))
			ArrayAdd($card_keys, $card_heading)
			$count += 1
			$counts[$type] += 1
			if not TriggerDisabled($rows[$row][0]) then $enabled_count += 1
		next
		local $card_order = ReportRowOrder($card_keys)
		for $k = 1 to $card_order[0]
			$cards &= $card_html[$card_order[$k]]
		next
	next
	$counts["Triggers"] = $count
	$counts["Enabled"] = $enabled_count
	$counts["Disabled"] = $count-$enabled_count
	local $status = $do_triggers = $ON ? "Triggers enabled" : "Triggers disabled"
	if $suspended = $ON then $status &= " / KeyBind suspended"
	local $report_command = "Report(Triggers" & ($kind = "" ? "" : "|kind=" & $kind) & ")"
	local $path = WriteActivationReport("Triggers", "Triggers", $status, $counts, $cards, "Window,System,Clipboard", $report_command, "", $do_triggers = $ON, _
		"ReportTriggers", $kind, $kind), $error = @error
	if $error then return SetError($error = $REPORT_ERROR_OPEN ? $TRIGGER_CONTROL_OPEN : $TRIGGER_CONTROL_WRITE, 0, false)
	return $path
endfunc




; Builds a complete INI replacement without writing it. Takes section changes
; and optional removal/rename maps plus an optional path (ini_path by default).
; An optional new section name replaces the existing header in place.
; Returns a map containing path, original text, replacement text and encoding,
; or false for malformed input, repeated updated keys or file failures. Existing
; order, indentation, unrelated comments and LF are preserved.
func StageIniSectionChanges($section, $changes, $remove=default, $rename=default, $file_path="", $new_section="")
	if $file_path = "" then $file_path = $ini_path
	if not IsMap($changes) then return false
	local $remove_keys[], $rename_keys[], $lookup[], $seen[]
	if IsMap($remove) then
		for $key in MapKeys($remove)
			$remove_keys[StringLower($key)] = true
		next
	endif
	if IsMap($rename) then
		for $key in MapKeys($rename)
			$rename_keys[StringLower($key)] = $rename[$key]
		next
	endif
	for $key in MapKeys($changes)
		local $change_lower = StringLower($key)
		if $key = "" or StringRegExp($key, "[=\r\n]") or StringRegExp($changes[$key], "[\r\n]") or MapExists($lookup, $change_lower) then return false
		$lookup[$change_lower] = $key
	next
	local $original = FileRead($file_path)
	if @error then return false
	local $encoding = FileGetEncoding($file_path)
	if @error then return false
	local $lines = StringSplit($original, @LF, $STR_ENTIRESPLIT)
	local $current = "", $found = false, $finished = false, $result = ""
	for $i = 1 to $lines[0]
		local $line = StringStripWS($lines[$i], $STR_STRIP_ENDS), $section_name = ""
		if IniSectionHeader($line, $section_name) then
			if $current = $section then
				for $key in MapKeys($changes)
					if not MapExists($seen, StringLower($key)) then $result &= $key & "=" & $changes[$key] & @LF
				next
				$finished = true
			endif
			$current = $section_name
			if $new_section <> "" and $current = $new_section and $current <> $section then return false
			if $current = $section then
				if $found then return false
				$found = true
				if $new_section <> "" then $lines[$i] = "[" & $new_section & "]"
			endif
		elseif $current = $section and $line <> "" and StringLeft($line, 1) <> ";" then
			local $old_key = "", $old_value = ""
			if IniSplitKeyValue($line, $old_key, $old_value) then
				local $lower = StringLower($old_key), $new_key = $old_key
				if MapExists($rename_keys, $lower) then
					$new_key = $rename_keys[$lower]
				elseif MapExists($remove_keys, $lower) then
					continueloop
				endif
				local $new_lower = StringLower($new_key)
				if MapExists($lookup, $new_lower) or $new_key <> $old_key then
					if MapExists($seen, $new_lower) then return false
					local $equals = StringInStr($lines[$i], "=")
					local $indent = StringLeft($lines[$i], StringLen($lines[$i])-StringLen(StringStripWS($lines[$i], $STR_STRIPLEADING)))
					local $gap = StringMid($lines[$i], StringLen($indent)+StringLen($old_key)+1, $equals-StringLen($indent)-StringLen($old_key)-1)
					local $value = StringMid($lines[$i], $equals+1)
					if MapExists($lookup, $new_lower) then $value = $changes[$lookup[$new_lower]]
					$lines[$i] = $indent & $new_key & $gap & "=" & $value
					$seen[$new_lower] = true
				endif
			endif
		endif
		$result &= $lines[$i]
		if $i < $lines[0] then $result &= @LF
	next
	if $new_section <> "" and not $found then return false
	if not $finished then
		if $result <> "" and StringRight($result, 1) <> @LF then $result &= @LF
		if not $found then $result &= @LF & "[" & $section & "]" & @LF
		for $key in MapKeys($changes)
			if not MapExists($seen, StringLower($key)) then $result &= $key & "=" & $changes[$key] & @LF
		next
	endif
	local $stage[]
	$stage["path"] = $file_path
	$stage["original"] = $original
	$stage["result"] = $result
	$stage["encoding"] = $encoding
	return $stage
endfunc


; Commits one or more related INI replacements only after every file is staged
; and verified. Takes a counted array of maps from StageIniSectionChanges();
; reads and invalidates ini_cache. Returns true on success or false/error 1 on
; staging, concurrency or replacement failure; @extended counts files whose
; rollback failed. Each replacement is atomic. Earlier replacements are restored
; after a later failure unless another writer has changed them; process
; termination between replacements is not a cross-file transaction.
func CommitIniStages($stages)
	local const $TEMP_SUFFIX = ".settings.tmp"
	local $ready = true, $committed = 0, $rollback_errors = 0, $stage, $path, $file, $written
	for $i = 1 to $stages[0]
		$stage = $stages[$i]
		$path = $stage["path"]
		if $stage["original"] == $stage["result"] then continueloop
		if StringInStr(FileGetAttrib($path), "R") then
			$ready = false
			exitloop
		endif
		$file = FileOpen($path & $TEMP_SUFFIX, BitOr($FO_OVERWRITE, $stage["encoding"]))
		if $file = -1 then
			$ready = false
			exitloop
		endif
		$written = FileWrite($file, $stage["result"])
		FileClose($file)
		if not $written or not (FileRead($path & $TEMP_SUFFIX) == $stage["result"]) then
			$ready = false
			exitloop
		endif
	next
	if $ready then
		for $i = 1 to $stages[0]
			$stage = $stages[$i]
			if not (FileRead($stage["path"]) == $stage["original"]) then
				$ready = false
				exitloop
			endif
		next
	endif
	if $ready then
		for $i = 1 to $stages[0]
			$stage = $stages[$i]
			$path = $stage["path"]
			if not (FileRead($path) == $stage["original"]) then
				$ready = false
				exitloop
			endif
			if not ($stage["original"] == $stage["result"]) then
				if not _WinAPI_MoveFileEx($path & $TEMP_SUFFIX, $path, BitOr($MOVE_FILE_REPLACE_EXISTING, $MOVE_FILE_WRITE_THROUGH)) then
					$ready = false
					exitloop
				endif
			endif
			$committed = $i
		next
	endif
	if not $ready then
		for $i = $committed to 1 step -1
			$stage = $stages[$i]
			$path = $stage["path"]
			if $stage["original"] == $stage["result"] then continueloop
			if not (FileRead($path) == $stage["result"]) then
				$rollback_errors += 1
				continueloop
			endif
			$file = FileOpen($path & $TEMP_SUFFIX, BitOr($FO_OVERWRITE, $stage["encoding"]))
			if $file = -1 then
				$rollback_errors += 1
				continueloop
			endif
			$written = FileWrite($file, $stage["original"])
			FileClose($file)
			if not $written or not (FileRead($path & $TEMP_SUFFIX) == $stage["original"]) then
				$rollback_errors += 1
				continueloop
			endif
			if not _WinAPI_MoveFileEx($path & $TEMP_SUFFIX, $path, BitOr($MOVE_FILE_REPLACE_EXISTING, $MOVE_FILE_WRITE_THROUGH)) then $rollback_errors += 1
		next
	endif
	for $i = 1 to $stages[0]
		$stage = $stages[$i]
		if not ($stage["original"] == $stage["result"]) then FileDelete($stage["path"] & $TEMP_SUFFIX)
	next
	$ini_cache[0][0] = 0
	return SetError($ready ? 0 : 1, $rollback_errors, $ready)
endfunc


; Keeps quoted pipes usable in TriggerControl and SentinelControl settings.
; Takes the trimmed command body and reads no globals. Returns a counted parameter array or false
; for an unclosed quote, trailing text after a quoted value, or physical line
; breaks. Quotes at the start of a parameter or immediately after = are removed;
; doubled matching quotes become one. Once task= is found, its remaining text is
; copied unchanged.
func SplitTriggerControlParameters($command)
	if StringRegExp($command, "[\r\n]") then return false
	local $parts[1] = [0], $token = "", $quote = "", $closed = false
	for $i = 1 to StringLen($command)
		local $char = StringMid($command, $i, 1)
		if $quote <> "" then
			if $char = $quote then
				if StringMid($command, $i+1, 1) = $quote then
					$token &= $quote
					$i += 1
				else
					$quote = ""
					$closed = true
				endif
			else
				$token &= $char
			endif
		elseif $char = "|" then
			ArrayAdd($parts, $token, true)
			$token = ""
			$closed = false
		elseif $closed then
			if StringStripWS($char, $STR_STRIP_ENDS) <> "" then return false
		elseif ($char = '"' or $char = "'") and ($token = "" or StringRight($token, 1) = "=") then
			$quote = $char
		else
			$token &= $char
			if $parts[0] >= 2 and StringStripWS($token, $STR_STRIP_ENDS) = "task=" then
				ArrayAdd($parts, $token & StringMid($command, $i+1), true)
				return $parts
			endif
		endif
	next
	if $quote <> "" then return false
	ArrayAdd($parts, $token, true)
	return $parts
endfunc


; Identifies a Window trigger by its mapped catcher without enabled, exact,
; always or grace modifiers. Takes a raw key or friendly name; reads
; app_mappings through Map(). Returns the catcher text without altering the
; supplied value or mapping.
func TriggerWindowIdentity($catcher)
	$catcher = Map(StripDisabledMarker($catcher), false, true)
	StripWinTrigger($catcher)
	return $catcher
endfunc


; Finds exactly one saved trigger without choosing an arbitrary duplicate. Takes
; a target and optional canonical kind; reads the three trigger sections and
; app_mappings. Returns a map with exists=false when absent, or
; exists/kind/section/key/task when found. Returns false/error 2 for multiple
; matches. Window names resolve through mappings; explicit Window modifiers
; select an exact raw key. System and Clipboard targets accept a name or a
; quoted raw key.
func FindControlTrigger($target, $kind="")
	local $wanted[4] = [3, $WINTRIGGERS_SECTION, $EVENTTRIGGERS_SECTION, $CLIPBOARDTRIGGERS_SECTION]
	local $sections = KeyBindIniReadWantedSections($ini_path, $wanted), $result[]
	$result["exists"] = false
	local $mapped = Map(StripDisabledMarker($target), false, true), $identity = $mapped
	StripWinTrigger($identity)
	for $section = 1 to $sections[0][0]
		local $type = "window", $rows = $sections[$section][1]
		if not IsArray($rows) then continueloop
		if $sections[$section][0] = $EVENTTRIGGERS_SECTION then $type = "system"
		if $sections[$section][0] = $CLIPBOARDTRIGGERS_SECTION then $type = "clipboard"
		if $kind <> "" and $kind <> $type then continueloop
		for $row = 1 to $rows[0][0]
			local $raw = $rows[$row][0], $matches = false
			if $type = "window" then
				$matches = $mapped <> $identity ? StripDisabledMarker($raw) = $mapped : TriggerWindowIdentity($raw) = $identity
			else
				$matches = GetSystemTriggerName($raw) = $target or StripDisabledMarker($raw) = StripDisabledMarker($target)
			endif
			if not $matches then continueloop
			if $result["exists"] then return SetError($TRIGGER_CONTROL_TARGET, 0, false)
			$result["exists"] = true
			$result["kind"] = $type
			$result["section"] = $sections[$section][0]
			$result["key"] = $raw
			$result["task"] = $rows[$row][1]
		next
	next
	return $result
endfunc


; Supplies editable values from one trigger without changing its stored key.
; Takes canonical kind, raw key/name and task; reads mappings through Map().
; Returns a map containing common task/enabled/name and the selected kind
; fields. Missing definitions use enabled=true, five idle minutes, Clipboard Any
; and case-sensitive matching.
func TriggerControlValues($kind, $raw, $task)
	local $values[]
	$values["kind"] = $kind
	$values["task"] = $task
	$values["enabled"] = not TriggerDisabled($raw)
	$values["raw"] = $raw
	switch $kind
		case "window"
			local $catcher = Map(StripDisabledMarker($raw), false, true), $params = StripWinTrigger($catcher)
			$values["catcher"] = $catcher
			$values["name"] = Map($catcher, true)
			$values["exact"] = $params[1] ? true : false
			$values["always"] = $params[0] ? true : false
			$values["grace"] = $params[2]
		case "system"
			$values["name"] = GetSystemTriggerName($raw)
			$values["event"] = GetSystemTriggerEvent($raw)
			$values["minutes"] = GetSystemTriggerMinutes($raw)
			$values["filter"] = GetSystemTriggerParam($raw)
			if $values["event"] = "Idle" or $values["event"] = "IdleEnd" then $values["filter"] = ""
		case "clipboard"
			local $matches_case
			$values["name"] = GetClipBoardTriggerName($raw)
			$values["event"] = GetClipBoardTriggerEvent($raw)
			$values["mode"] = GetClipBoardTriggerMode($raw, $matches_case)
			$values["case_sensitive"] = $matches_case
			$values["pattern"] = GetClipBoardTriggerPattern($raw)
	endswitch
	return $values
endfunc


; Encodes a System event using the same event names and filter rules as the
; chooser. Takes an event, filter and idle minutes; reads SYSTEM_TRIGGER_EVENTS.
; Returns the canonical event prefix, or false/error 1 for an unknown event,
; invalid idle minutes, missing process name, invalid display count or
; unsupported filter. Produces no dialogs and does not check process existence.
func BuildSystemControlEvent($event, $filter, $minutes)
	local $events = StringSplit($SYSTEM_TRIGGER_EVENTS, "|", $STR_ENTIRESPLIT), $index = InArray($events, $event)
	if not $index then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
	$event = $events[$index]
	$filter = StringStripWS($filter, $STR_STRIP_ENDS)
	if StringRegExp($filter, "[|=\r\n]") then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
	switch $event
		case "Idle", "IdleEnd"
			if not StringIsDigit(String($minutes)) or Number($minutes) < 1 then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
			return $event & "@" & Int($minutes)
		case "ProcessStart", "ProcessEnd"
			$filter = StringStripWS($filter, $STR_STRIPALL)
			if $filter = "" or StringRegExp($filter, "[\\/]") then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
		case "DisplayChange"
			if $filter <> "" and (not StringIsDigit($filter) or Number($filter) < 1) then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
			if $filter <> "" then $filter = Int($filter)
		case "USBIn", "USBOut", "WifiChange"
		case else
			if $filter <> "" then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
	endswitch
	return $event & ($filter = "" ? "" : "@" & $filter)
endfunc


; Encodes Clipboard matching without exposing its stored hex syntax to callers.
; Takes Updated/Text, mode, literal pattern and Boolean case sensitivity; reads
; CLIPBOARD_UTF8_ENCODING. Returns the stored event prefix or false/error 1 for
; invalid event/mode/empty required pattern, and error 2 for invalid PCRE. Any
; mode permits an empty pattern. Regex compilation does not read clipboard
; contents.
func BuildClipBoardControlEvent($event, $mode, $pattern, $matches_case)
	if $event = "Updated" then return "Updated"
	if $event <> "Text" then return SetError(1, 0, false)
	local $modes = StringSplit("Any|Contains|Exact|Regex", "|", $STR_ENTIRESPLIT), $index = InArray($modes, $mode)
	if not $index then return SetError(1, 0, false)
	$mode = $modes[$index]
	if $mode <> "Any" and $pattern = "" then return SetError(1, 0, false)
	if $mode = "Regex" then
		StringRegExp("", ($matches_case ? "(?-i)" : "(?i)") & $pattern)
		if @error = 2 then return SetError(2, 0, false)
	endif
	return "Text:" & $mode & ":" & StringToBinary($pattern, $CLIPBOARD_UTF8_ENCODING) & ":" & Int($matches_case)
endfunc


; Saves a trigger and an optional friendly mapping without redirecting shared
; names. Takes its INI section, change/removal/rename maps and optional mapping
; name/catcher. Reads ini_path, strings_ini and TITLE_MAPPINGS_SECTION. Returns
; true after all staged files commit, false/error 1 for an invalid mapping name,
; 3 for a conflicting mapping or 4 for file failure. On failure @extended
; counts failed rollback files. On success,
; @extended is 1 if the definition changed, otherwise 0. Identical mappings are
; reused, new mappings are appended, and no mapping is deleted. Refreshes
; mappings only after success.
func SaveTriggerControlDefinition($section, $changes, $remove, $rename, $mapping_name="", $mapping_catcher="")
	local $stage = StageIniSectionChanges($section, $changes, $remove, $rename)
	if not IsMap($stage) then return SetError($TRIGGER_CONTROL_WRITE, 0, false)
	local $stages[3] = [1, $stage], $mapping_added = false
	if $mapping_name <> "" then
		if StringRegExp($mapping_name, "[=|\[\]\r\n]") then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
		if $mapping_name = $GLOBALS or $mapping_name = $ALL_APPS or $mapping_name = $ALL_APPS_PRETTY then return SetError($TRIGGER_CONTROL_INVALID, 0, false)
		local $existing = KeyBindIniRead($strings_ini, $TITLE_MAPPINGS_SECTION, $mapping_name, ""), $mapping_changes[]
		if $existing <> "" and not ($existing == $mapping_catcher) then return SetError($TRIGGER_CONTROL_CONFLICT, 0, false)
		if $existing = "" then
			$mapping_changes[$mapping_name] = $mapping_catcher
			local $mapping_stage = StageIniSectionChanges($TITLE_MAPPINGS_SECTION, $mapping_changes, default, default, $strings_ini)
			if not IsMap($mapping_stage) then return SetError($TRIGGER_CONTROL_WRITE, 0, false)
			$stages[0] = 2
			$stages[2] = $mapping_stage
			$mapping_added = true
		endif
	endif
	local $saved = CommitIniStages($stages), $error = @error, $rollback_errors = @extended
	if not $saved then return SetError($TRIGGER_CONTROL_WRITE, $rollback_errors, false)
	if $mapping_added then
		UpdateMappings()
		if $configeditor_open then
			$tab_refresh_required[$TRIGGERS_TAB] = true
			$tab_data_stale[$TRIGGERS_TAB] = true
			if $current_tab = $TRIGGERS_TAB then PopulateWinTriggerList()
		endif
	endif
	return SetError($error, $stage["original"] == $stage["result"] ? 0 : 1, true)
endfunc


; Refreshes only the changed trigger kind after persistence succeeds. Takes
; canonical kind and old/new raw keys; reads and updates trigger_control_serial,
; fired-trigger lists and the relevant watcher cache. Returns true and rebuilds
; the visible triggers list when the editor shows that tab; other tabs reload
; on next visit. Window reload preserves the user type switch; System edits
; invalidate existing caches. Clipboard dispatch reads its saved section
; directly. Shared mappings, master switches and unrelated trigger history
; remain intact.
func ReloadTriggerControlState($kind, $old_key, $new_key)
	$trigger_control_serial += 1
	switch $kind
		case "window"
			if $old_key <> "" and not ($old_key == $new_key) then ArrayRemove2D($triggered_windows, $old_key, 0)
			ReloadWindowTriggers(true)
		case "system"
			if $old_key <> "" then ArrayRemove($idle_fired_triggers, $old_key)
			InvalidateSystemTriggerUsage()
	endswitch
	if $configeditor_open then
		$tab_refresh_required[$TRIGGERS_TAB] = true
		$tab_data_stale[$TRIGGERS_TAB] = true
		if $current_tab = $TRIGGERS_TAB then PopulateWinTriggerList()
	endif
	return true
endfunc


; Prevents a stale trigger scan from executing a definition changed by an
; earlier task. Takes section, exact raw key and captured task; reads the
; current INI section. Returns true only when the same enabled key and exact
; task remain saved. Dispatchers call it only after trigger_control_serial
; changes, so ordinary event dispatch adds no file reads.
func TriggerControlDefinitionCurrent($section, $key, $task)
	if TriggerDisabled($key) then return false
	local $rows = KeyBindIniReadSection($ini_path, $section)
	if not IsArray($rows) then return false
	for $i = 1 to $rows[0][0]
		if $rows[$i][0] == $key and $rows[$i][1] == $task then return true
	next
	return false
endfunc

; Resolves a Run() path argument to an absolute .kc file. Takes the raw
; argument; reads $scripts_dir and $script_caller_dirs. Returns the path,
; or "" with @error 1 for a blank argument, 2 for a non-.kc target, 3
; for a missing file or folder. Relative paths try the calling script's
; folder deepest-first, then the scripts folder; drive-letter, UNC and
; \\?\ paths pass through after token expansion. Prefix handling reuses
; StripLongPathPrefix(); the extension reads through GetExtension().
; Separated for isolated testing; CommandRun() reports and dispatches.
func ResolveRunScriptPath($path)
	$path = StringStripWS($path, $STR_STRIP_ENDS)
	if $path = "" then return SetError(1, 0, "")
	$path = StringReplace(DeTokenizeString($path), "/", "\")
	local $bare = StripLongPathPrefix($path)
	if StringLower(GetExtension($bare)) <> "kc" then return SetError(2, 0, "")
	if StringLeft($bare, 2) <> "\\" and StringMid($bare, 2, 1) <> ":" and StringLeft($bare, 1) <> "\" then
		local $caller_index = 0, $caller_try = ""
		for $caller_index = UBound($script_caller_dirs)-1 to 0 step -1
			if $script_caller_dirs[$caller_index] <> "" then
				$caller_try = $script_caller_dirs[$caller_index] & "\" & $path
				if FileExists($caller_try) and not IsDir($caller_try) then return $caller_try
			endif
		next
		$path = $scripts_dir & "\" & $path
	endif
	if not FileExists($path) or IsDir($path) then return SetError(3, 0, "")
	return $path
endfunc

; Dumps the whole user data folder as a date-stamped zip into one
; folder. Takes the destination folder; reads $data_dir. The Logs backup
; directory and the live debug, server and schedule logs are left out.
; Returns true after moving the archive in, false when the zip or move
; fails. No prompt: "all"/"everything" exports call this automatically. The stamp
; matches the Everything exports: user date_format plus hour-minute.
; Stages in temp so the archive can never include itself.
func ExportDataDirZip($dest_dir)
	local $stamped = StringRegExpReplace(GetUserDate($ini_path, $my_name, "date_format") & " " & @Hour & "." & @Min, '[\\/:*?"<>|]', "-")
	local $name = "KeyBind Data [" & $stamped & "].zip"
	local $tmp_zip = KeyBindTempDir() & "\" & $name & ".tmp"
	FileDelete($tmp_zip)
	if not ZipAddFolder($tmp_zip, $data_dir, true) then
		FileDelete($tmp_zip)
		return false
	endif
	if not FileMove($tmp_zip, $dest_dir & "\" & $name, $FLAG_OVERWRITE) then
		FileDelete($tmp_zip)
		return false
	endif
	return true
endfunc

; Serves definition-source requests without writing preferences. Takes the
; client slot, route and UTF-8 body; reads shared lookup constants, the current
; server generation and cached sample. Fetch requests queue ServerDefineFetch;
; marker requests validate zero-based UTF-16 selection offsets and return the
; derived start/end strings, or HTTP 400/409 with an error. Returns no value.
; ServerDispatch() calls this only after normal request authentication.
func ServerDefineRequest($slot, $route, $body)
	switch $route
		case "api/define-fetch"
			if not DefineUrlValid($body) then
				ServerRespond($slot, "400 Bad Request", '{"error":' & UsageJsonText($LOOKUP_URL_REQUIREMENTS) & '}')
				return
			endif
			local $define_arguments[2] = [1, $body]
			local $define_action[2] = ["ServerDefineFetch", $define_arguments]
			ServerQueueTask($slot, $define_action)
		case "api/define-markers"
			local $define_selection = StringRegExp($body, "\A([^|]+)\|([1-9][0-9]*)\|([0-9]+)\|([0-9]+)\z", $STR_REGEXPARRAYMATCH)
			if not IsArray($define_selection) then
				ServerRespond($slot, "400 Bad Request", '{"error":"Invalid definition selection"}')
				return
			endif
			if $define_selection[0] <> $server_generation or Number($define_selection[1]) <> $server_define_id or $server_define_html = "" then
				ServerRespond($slot, "409 Conflict", '{"error":"The sample was replaced or KeyBind restarted. Fetch the sample again."}')
				return
			endif
			local $define_from = Number($define_selection[2])+1, $define_to = Number($define_selection[3])+1
			if $define_from >= $define_to or $define_to > StringLen($server_define_html)+1 then
				ServerRespond($slot, "400 Bad Request", '{"error":"Select the definition text first."}')
				return
			endif
			local $define_start = "", $define_finish = "", $define_why = ""
			if not DeriveDefineMarkers($server_define_html, $define_from, $define_to, $define_start, $define_finish, $define_why) then
				ServerRespond($slot, "400 Bad Request", '{"error":' & UsageJsonText($define_why) & '}')
				return
			endif
			ServerRespond($slot, "200 OK", '{"start":' & UsageJsonText($define_start) & ',"end":' & UsageJsonText($define_finish) & '}')
	endswitch
endfunc


; Fetches the definition sample without opening a desktop dialog. Takes the
; counted URL argument from ServerDispatch(); reads DEFINE_URL_SCHEME,
; LOOKUP_TOKEN, DEFINE_SAMPLE_WORD and server_task_id. Returns true with the
; raw HTML and task ID in server_define_html/server_define_id;
; returns false with @error 1 on fetch failure and clears server_define_html.
; ServerRunTask() calls this after acknowledging the queued browser request.
func ServerDefineFetch($arguments)
	$server_define_html = ""
	$server_define_id = $server_task_id
	local $define_url = DeTokenizeString(StringReplace($DEFINE_URL_SCHEME & LookupUrlText($arguments[1]), $LOOKUP_TOKEN, EncodeUrlWord($DEFINE_SAMPLE_WORD)))
	local $define_html = GetDefineSampleHtml($define_url)
	if @error or $define_html = "" then return SetError(1, 0, false)
	$server_define_html = $define_html
	return true
endfunc



; Reads one contiguous source token without changing its character offsets.
; Takes HTML and a one-based offset by reference; returns the next tag,
; comment, script/style block or text run and advances offset past it. Returns
; empty text at the end or on regex failure. Reads DEFINE_HTML_TOKEN_PATTERN;
; writes no preferences. Leading-content trimming and RTF coloring share it.
func ReadDefineHtmlToken($html, byref $offset)
	local $match = StringRegExp($html, $DEFINE_HTML_TOKEN_PATTERN, 1, $offset)
	if @error then return ""
	$offset = @extended
	return $match[0]
endfunc


; Finds the first readable text after leading markup in the source viewer.
; Takes HTML; skips tags, comments, script/style blocks, whitespace and common
; nonbreaking-space entities. Returns a one-based source position, or 1 when
; no readable text exists so the original source remains inspectable. Does
; not identify a definition or discard interior markup. Writes no settings.
func FirstDefineTextOffset($html)
	local $offset = 1
	while $offset <= StringLen($html)
		local $start = $offset
		local $token = ReadDefineHtmlToken($html, $offset)
		if $token = "" then exitloop
		if StringLeft($token, 1) = "<" and StringLen($token) > 1 then continueloop
		local $text = StringRegExpReplace($token, "(?i)^(?:\s|\x{00a0}|&nbsp;|&#0*160;|&#x0*a0;)*", "")
		if $text <> "" then return $start+StringLen($token)-StringLen($text)
	wend
	return 1
endfunc



; Reuses the last successful definition sample across both source selectors.
; Takes the expanded HTTPS sample URL; reads/writes fetched_sample_url and
; fetched_sample_html in memory only. Returns nonempty cached/downloaded HTML,
; or an empty string for an empty response or download failure. Failures forward
; the FetchDefineHtml() @error/@extended codes and retain the previous
; successful cache. Desktop Fetch and ServerDefineFetch() call this; a new URL
; replaces the one-entry cache after a successful nonempty download.
func GetDefineSampleHtml($sample_url)
	if $sample_url = $fetched_sample_url and $fetched_sample_html <> "" then return $fetched_sample_html
	local $sample_html = FetchDefineHtml($sample_url)
	if @error then return SetError(@error, @extended, "")
	if $sample_html = "" then return ""
	$fetched_sample_url = $sample_url
	$fetched_sample_html = $sample_html
	return $sample_html
endfunc

