#include-once
global const $APP_USAGE_VERSION = "0.2.5"
#include <Date.au3>
#include <Process.au3>

global const $USAGE_TICK_MS = 1000, $USAGE_SAVE_MS = 60000, $USAGE_CACHE_MAX = 256
global const $USAGE_FILE_STEM = "AppUsage"
global const $USAGE_REPORT_NAME = $USAGE_FILE_STEM & ".html"
global const $USAGE_MONTH_PREFIX = $USAGE_FILE_STEM & ".", $USAGE_REGISTER = "KeyBindAppUsage("

global $usage_monitor = $OFF, $usage_running = false, $usage_busy = false
global $usage_locked = false, $usage_asleep = false, $usage_state_dirty = false
global $usage_totals[], $usage_apps[], $usage_dirty[], $usage_months[], $usage_process_cache[]
global $usage_events[2] = ["", ""], $usage_event_buffer = 0
global $usage_app = "", $usage_last_tick = 0, $usage_last_utc = 0, $usage_last_window = 0
global $usage_save_tick = 0, $usage_poll_tick = 0


; Locate the separate AppUsage report directory and optionally create it. Takes
; a Boolean create flag and reads ServerDir(). Returns Server/AppUsage as a
; full path, or false with @error 1 if requested directory creation fails. On
; creation, calls CompressDir() to request NTFS compression through background
; compact.exe. Existing directories do not repeat that request. Reading a path
; alone creates nothing. Recording and report generation share this location.
func UsageServerDir($create=false)
	local $path = ServerDir() & "\AppUsage"
	if $create and not FileExists($path) then
		if not EnsureServerDir() or not DirCreate($path) then return SetError(1, 0, false)
		CompressDir($path)
	endif
	return $path
endfunc


; Supplies UTC milliseconds for dating monotonic foreground intervals.
; Reads the Windows clock; returns milliseconds since 1601-01-01 UTC.
; No globals or files are changed. Queueing and accounting call this.
func UsageUtcNow()
	return Int(Number(GetFileTimeNow())/10000)
endfunc


; Assigns an interval to local calendar dates, including DST boundaries.
; Takes UTC milliseconds. Returns YYYY-MM-DD, or the UTC milliseconds of the
; next local midnight when next_midnight is true. Reads the system timezone;
; writes nothing. UsageAccrue() uses both results to split midnight crossings.
func UsageDay($utc, $next_midnight=false)
	local $time = DllStructCreate($tagFILETIME)
	local $ticks = DllStructCreate("uint64", DllStructGetPtr($time))
	DllStructSetData($ticks, 1, $utc*10000)
	local $system = _Date_Time_FileTimeToSystemTime($time)
	local $local_time = _Date_Time_SystemTimeToTzSpecificLocalTime($system)
	local $day = StringFormat("%04d-%02d-%02d", DllStructGetData($local_time, "Year"), DllStructGetData($local_time, "Month"), DllStructGetData($local_time, "Day"))
	if not $next_midnight then return $day
	local $tomorrow = StringSplit(StringLeft(_DateAdd("D", 1, StringReplace($day, "-", "/")), 10), "/", $STR_NOCOUNT)
	DllStructSetData($local_time, "Year", $tomorrow[0])
	DllStructSetData($local_time, "Month", $tomorrow[1])
	DllStructSetData($local_time, "Day", $tomorrow[2])
	DllStructSetData($local_time, "Hour", 0)
	DllStructSetData($local_time, "Minute", 0)
	DllStructSetData($local_time, "Second", 0)
	DllStructSetData($local_time, "Milliseconds", 0)
	$system = _Date_Time_TzSpecificLocalTimeToSystemTime($local_time)
	$time = _Date_Time_SystemTimeToFileTime($system)
	$ticks = DllStructCreate("uint64", DllStructGetPtr($time))
	return Int(DllStructGetData($ticks, 1)/10000)
endfunc


; Add foreground duration to local daily totals, splitting midnight boundaries.
; Takes the executable, UTC start and elapsed milliseconds. Reads required
; monthly files before adding any duration, updating
; usage_totals/apps/dirty/months. Returns true for accounted or empty intervals,
; false on a month-load failure or invalid midnight boundary. UsageTick() calls
; this; unsaved adjacent months remain in memory until UsageSave() succeeds.
func UsageAccrue($app, $utc, $elapsed)
	if $app = "" or $elapsed <= 0 then return true
	local $identity = StringLower($app)
	local $month = StringLeft(UsageDay($utc), 7)
	local $last_month = StringLeft(UsageDay($utc+$elapsed-1), 7)
	while 1
		if not UsageLoad($month) then return false
		if $month >= $last_month then exitloop
		$month = StringLeft(StringReplace(_DateAdd("M", 1, StringReplace($month & "-01", "-", "/")), "/", "-"), 7)
	wend
	while $elapsed > 0
		local $day = UsageDay($utc)
		$usage_apps[$identity] = $app
		local $remaining = UsageDay($utc, true)-$utc
		if $remaining <= 0 then return false
		local $part = $elapsed
		if $part > $remaining then $part = $remaining
		local $key = $day & @TAB & $identity
		local $total = 0
		if MapExists($usage_totals, $key) then $total = $usage_totals[$key]
		$usage_totals[$key] = $total+$part
		$usage_dirty[$key] = true
		$elapsed -= $part
		$utc += $part
	wend
	return true
endfunc


; Resolves an executable with a bounded, process-creation-aware cache.
; Takes a PID and reads/updates usage_process_cache. Returns a full path when
; Windows permits, otherwise the process name, a PID label, or Unknown
; application when a stale HWND provides no PID. Access failure does not
; exclude foreground time. Cache identity includes process creation
; time so PID reuse cannot inherit another executable. No disk writes occur.
func UsageProcess($pid)
	if $pid <= 0 then return "Unknown application"
	local $created = GetProcessCreationTicks($pid)
	local $key = $pid & ":" & $created
	if $created <> "" and $created <> "0" and MapExists($usage_process_cache, $key) then return $usage_process_cache[$key]
	local $app = ""
	local $process = _WinAPI_OpenProcess($PROCESS_QUERY_LIMITED_INFORMATION, false, $pid)
	if $process then
		local $buffer = DllStructCreate("wchar[32768]")
		local $query = DllCall("kernel32.dll", "bool", "QueryFullProcessImageNameW", "handle", $process, "dword", 0, "struct*", $buffer, "dword*", 32768)
		if not @error and $query[0] then $app = DllStructGetData($buffer, 1)
		_WinAPI_CloseHandle($process)
	endif
	if $app = "" then $app = _ProcessGetName($pid)
	if $app = "" or $app = -1 then $app = "Process " & $pid
	if UBound(MapKeys($usage_process_cache)) >= $USAGE_CACHE_MAX then
		local $empty[]
		$usage_process_cache = $empty
	endif
	if $created <> "" and $created <> "0" then $usage_process_cache[$key] = $app
	return $app
endfunc


; Records every foreground transition without running tasks or writing files.
; Takes an HWND and optional Windows event tick. Reads usage_running and
; lock/sleep flags; appends tick, UTC time and executable to the active event
; buffer. Returns false when disabled, true after queueing. Event timestamps
; retain elapsed boundaries when processing is delayed. Hook callbacks and
; UsageSync()/UsageTick() call this; process identity lookup uses its cache.
func UsageQueue($window, $event_tick=-1)
	if not $usage_running then return false
	local $now = _WinAPI_GetTickCount64()
	local $stamp = $now
	if $event_tick >= 0 then $stamp -= Mod(Mod($now, $TICK_COUNT_WRAP)-$event_tick+$TICK_COUNT_WRAP, $TICK_COUNT_WRAP)
	local $utc = UsageUtcNow()-($now-$stamp)
	local $app = ""
	if not $usage_locked and not $usage_asleep and $window then $app = UsageProcess(WinGetProcess($window))
	$usage_last_window = $window
	$usage_events[$usage_event_buffer] &= $stamp & @TAB & $utc & @TAB & $app & @LF
	return true
endfunc


; Load one month for foreground recording without reading historical files.
; Takes YYYY-MM, defaulting to the current local month; reads
; Server/AppUsage/AppUsage.YYYY-MM.js. Reads usage_months and merges validated
; daily totals into usage_totals/apps only after the whole file validates.
; Returns true for an already loaded, absent or valid month, false with @error 1
; for a read/format failure. Ignores optional monitoring metadata because the
; running recorder supplies its own state. Writes no files; unsaved adjacent
; months can coexist until a checkpoint succeeds.
func UsageLoad($month="")
	if $month = "" then $month = StringLeft(UsageDay(UsageUtcNow()), 7)
	if MapExists($usage_months, $month) then return true
	local $path = UsageServerDir() & "\" & $USAGE_MONTH_PREFIX & $month & ".js"
	if not FileExists($path) then
		$usage_months[$month] = true
		return true
	endif
	local $file = FileOpen($path, BitOr($FO_READ, $FO_UTF8_NOBOM))
	if $file = -1 then return SetError(1, 0, false)
	local $text = FileRead($file)
	FileClose($file)
	local $lines = StringSplit($text, @LF, $STR_ENTIRESPLIT+$STR_NOCOUNT)
	local $last = UBound($lines)-2
	if $last < 1 or $lines[0] <> $USAGE_REGISTER & UsageJsonText($month) & ", [" or not StringRegExp($lines[$last], '^\](?:, \{"monitoring":"(?:enabled|disabled)"\})?\);$') then return SetError(1, 0, false)
	if StringRight($text, 1) <> @LF then return SetError(1, 0, false)
	local $totals[], $apps[]
	for $i = 1 to $last-1
		local $fields = StringRegExp($lines[$i], '^\s*\["(\d{4}-\d{2}-\d{2})",\s*("(?:[^"\\\x00-\x1f]|\\(?:["\\/bfnrt]|u[0-9A-Fa-f]{4}))*"),\s*(0|[1-9]\d*)\],?$', 3)
		if @error or UBound($fields) <> 3 then return SetError(1, 0, false)
		if StringLeft($fields[0], 7) <> $month or not _DateIsValid(StringReplace($fields[0], "-", "/")) then return SetError(1, 0, false)
		local $app = UsageJsonRead($fields[1])
		if $app = "" then return SetError(1, 0, false)
		local $identity = StringLower($app)
		$apps[$identity] = $app
		$totals[$fields[0] & @TAB & $identity] = Int($fields[2])
	next
	for $key in MapKeys($totals)
		$usage_totals[$key] = $totals[$key]
	next
	for $key in MapKeys($apps)
		$usage_apps[$key] = $apps[$key]
	next
	$usage_months[$month] = true
	return true
endfunc


; Checkpoint monthly usage and publish monitoring changes for report refresh.
; Reads usage_totals/apps/dirty/months, usage_running and usage_state_dirty.
; Rewrites dirty months atomically as UTF-8 JSON records in KeyBindAppUsage(),
; with a monitoring metadata argument. A pending state change also writes the
; current month, loading its totals first; its array can be empty. Returns true
; for no changes or successful writes, false with @error 1 on failure. Failed
; data and state remain pending for retry. Evicts completed months after
; successful writes and releases unused app paths. Minute checkpoints,
; preference changes, report creation and exit call this; no HTML is written.
func UsageSave()
	local $state_month = StringLeft(UsageDay(UsageUtcNow()), 7)
	local $months[]
	if $usage_state_dirty then
		if not UsageLoad($state_month) then return SetError(1, 0, false)
		$months[$state_month] = true
	endif
	for $key in MapKeys($usage_dirty)
		$months[StringLeft($key, 7)] = true
	next
	if not UBound(MapKeys($months)) then return true
	local $dir = UsageServerDir(true)
	if $dir = false then return SetError(1, 0, false)
	for $month in MapKeys($months)
		local $text = $USAGE_REGISTER & UsageJsonText($month) & ", [" & @LF
		local $separator = ""
		for $key in MapKeys($usage_totals)
			if StringLeft($key, 7) <> $month then continueloop
			local $at = StringInStr($key, @TAB)
			$text &= $separator & "  [" & UsageJsonText(StringLeft($key, $at-1)) & ", " & UsageJsonText($usage_apps[StringMid($key, $at+1)]) & ", " & Int($usage_totals[$key]) & "]"
			$separator = "," & @LF
		next
		if $separator <> "" then $text &= @LF
		$text &= '], {"monitoring":' & UsageJsonText($usage_running ? "enabled" : "disabled") & "});" & @LF
		local $path = $dir & "\" & $USAGE_MONTH_PREFIX & $month & ".js"
		local $target = $path & ".tmp"
		local $file = FileOpen($target, BitOr($FO_OVERWRITE, $FO_UTF8_NOBOM))
		if $file = -1 then return SetError(1, 0, false)
		local $written = FileWrite($file, $text)
		local $flushed = FileFlush($file)
		FileClose($file)
		if not $written or not $flushed then return SetError(1, 0, false)
		if not _WinAPI_MoveFileEx($target, $path, BitOr($MOVE_FILE_REPLACE_EXISTING, $MOVE_FILE_WRITE_THROUGH)) then return SetError(1, 0, false)
		if $month = $state_month then $usage_state_dirty = false
		for $key in MapKeys($usage_dirty)
			if StringLeft($key, 7) = $month then MapRemove($usage_dirty, $key)
		next
		if $month <> StringLeft(UsageDay(UsageUtcNow()), 7) then
			for $key in MapKeys($usage_totals)
				if StringLeft($key, 7) = $month then MapRemove($usage_totals, $key)
			next
			MapRemove($usage_months, $month)
		endif
	next
	local $apps[]
	for $key in MapKeys($usage_totals)
		local $identity = StringMid($key, StringInStr($key, @TAB)+1)
		$apps[$identity] = $usage_apps[$identity]
	next
	$usage_apps = $apps
	return true
endfunc


; Account foreground transitions and checkpoint monthly totals once a minute.
; Takes an optional force flag; reads and updates the event buffers, usage state
; and save/poll clocks. Returns true after accounting, false when busy, stopped
; or unable to read a required month. A month-read failure retains the pending
; interval and remaining events for retry. Double buffers separate callback
; appends from consumed events. Force accounts through the current instant.
; Checkpoint write failures retain dirty totals and log an error. The one-second
; UsageTimer() callback calls this; commands, pause and exit can force it.
; Foreground safety polling repairs missed hook transitions. No HTML is
; produced.
func UsageTick($force=false)
	if $usage_busy or not $usage_running then return false
	$usage_busy = true
	local $now = _WinAPI_GetTickCount64()
	if not $foreground_hook or $now-$usage_poll_tick >= $FOREGROUND_SAFETY_RATE then
		$usage_poll_tick = $now
		local $window = WinGetHandle("[ACTIVE]")
		if $window <> $usage_last_window then UsageQueue($window)
	endif
	local $buffer = $usage_event_buffer
	$usage_event_buffer = 1-$buffer
	local $events = StringSplit($usage_events[$buffer], @LF, $STR_ENTIRESPLIT+$STR_NOCOUNT)
	$usage_events[$buffer] = ""
	for $i = 0 to UBound($events)-2
		local $fields = StringSplit($events[$i], @TAB, $STR_ENTIRESPLIT+$STR_NOCOUNT)
		if UBound($fields) <> 3 then continueloop
		local $stamp = Int($fields[0])
		if $stamp < $usage_last_tick then $stamp = $usage_last_tick
		if not UsageAccrue($usage_app, $usage_last_utc, $stamp-$usage_last_tick) then
			local $pending = ""
			for $j = $i to UBound($events)-2
				$pending &= $events[$j] & @LF
			next
			$usage_events[$usage_event_buffer] = $pending & $usage_events[$usage_event_buffer]
			$usage_busy = false
			return false
		endif
		$usage_app = $fields[2]
		$usage_last_tick = $stamp
		$usage_last_utc = Int($fields[1])
	next
	if $force or $now-$usage_save_tick >= $USAGE_SAVE_MS then
		$now = _WinAPI_GetTickCount64()
		if not UsageAccrue($usage_app, $usage_last_utc, $now-$usage_last_tick) then
			$usage_busy = false
			return false
		endif
		$usage_last_tick = $now
		$usage_last_utc = UsageUtcNow()
		$usage_save_tick = $now
		if not UsageSave() then debug("App Usage: checkpoint failed; retaining unsaved totals.", @ScriptLineNumber, 1)
	endif
	$usage_busy = false
	return true
endfunc


; Runs periodic accounting through an argument-free AutoIt Adlib callback.
; Reads and updates the usage state through UsageTick(); returns its boolean
; result. UsageSync() registers this once per second while monitoring is on.
; Adlib callbacks cannot initialize optional function parameters.
func UsageTimer()
	return UsageTick()
endfunc


; Stop collection and publish disabled monitoring state before exit or restart.
; Reads usage_running, checkpoints the active interval, clears the running flag
; and cancels UsageTimer(). Marks state dirty if collection was running, then
; returns UsageSave()'s result. Failed writes retain pending data and state.
; Does not change usage_monitor or create HTML. Repeated calls without pending
; changes write nothing.
func UsageShutdown()
	if $usage_running then
		UsageTick(true)
		$usage_state_dirty = true
	endif
	$usage_running = false
	AdlibUnRegister("UsageTimer")
	return UsageSave()
endfunc


; Apply the monitoring preference and publish its actual running state. Reads
; usage_monitor/running and the report-directory path. Returns false on month-
; load or state-write failure, true otherwise. Enabling loads the current month,
; starts UsageTimer() and queues the active app. Disabling checkpoints and
; cancels it. Existing reports also receive disabled state at startup when
; monitoring is off; an unused feature creates no directory. Syncs the
; foreground hook. State-write failures remain pending for retry; no preference
; is written.
func UsageSync()
	if $usage_monitor = $ON and not $usage_running then
		if not UsageLoad() then
			DisplayTooltipMessage("App usage could not start: the current monthly data file could not be read or has invalid records.", 5000, $TIP_TITLE)
			return false
		endif
		$usage_running = true
		$usage_state_dirty = true
		$usage_last_tick = _WinAPI_GetTickCount64()
		$usage_last_utc = UsageUtcNow()
		$usage_save_tick = $usage_last_tick
		UsageQueue(WinGetHandle("[ACTIVE]"))
		AdlibRegister("UsageTimer", $USAGE_TICK_MS)
	elseif $usage_monitor <> $ON and $usage_running then
		UsageShutdown()
	elseif not $usage_running and FileExists(UsageServerDir()) then
		$usage_state_dirty = true
	endif
	SyncForegroundWatcher()
	if $usage_state_dirty and not UsageSave() then
		debug("App Usage: monitoring state could not be saved; retaining it for retry.", @ScriptLineNumber, 1)
		return false
	endif
	return true
endfunc


; Excludes lock and sleep intervals without excluding any application.
; Takes optional lock/sleep booleans; default leaves that flag unchanged.
; Updates usage_locked/asleep, queues the active app or an empty interval and
; checkpoints when running. Returns true. Session/power notifications call
; this even when monitoring is off, so enabling retains their current state.
func UsagePause($locked=default, $asleep=default)
	if not IsKeyword($locked) then $usage_locked = $locked
	if not IsKeyword($asleep) then $usage_asleep = $asleep
	if $usage_running then
		UsageQueue(WinGetHandle("[ACTIVE]"))
		UsageTick(true)
	endif
	return true
endfunc


; Decode an already validated JSON string from a monthly usage record. Takes a
; quoted JSON string matched by UsageLoad(); returns its decoded text, including
; escaped controls, backslashes and Unicode UTF-16 units. Reads no globals and
; writes nothing. This is the inverse of UsageJsonText() for monthly executable
; paths, not a general JSON document parser.
func UsageJsonRead($text)
	$text = StringTrimLeft(StringTrimRight($text, 1), 1)
	local $parts = StringRegExp($text, '\\(?:u[0-9A-Fa-f]{4}|["\\/bfnrt])|[^\\]+', 3)
	local $result = ""
	for $part in $parts
		if StringLeft($part, 1) <> "\" then
			$result &= $part
			continueloop
		endif
		switch StringMid($part, 2, 1)
			case "u"
				$result &= ChrW(Dec(StringMid($part, 3)))
			case "b"
				$result &= Chr(8)
			case "f"
				$result &= Chr(12)
			case "n"
				$result &= @LF
			case "r"
				$result &= @CR
			case "t"
				$result &= @TAB
			case else
				$result &= StringMid($part, 2)
		endswitch
	next
	return $result
endfunc


; Quotes one string for JSON embedded safely inside an HTML script element.
; Takes Unicode text; returns a JSON string including quotes, escaping
; backslashes, quotes, controls and '<'. Reads no globals and writes nothing.
; CommandAppUsage() uses this for filter text, dates and executable paths.
func UsageJsonText($text)
	$text = StringReplace($text, "\", "\\")
	$text = StringReplace($text, '"', '\"')
	local $controls = StringRegExp($text, "[\x00-\x1f]", 3)
	if IsArray($controls) then
		local $escaped_controls[]
		for $control in $controls
			if MapExists($escaped_controls, $control) then continueloop
			$escaped_controls[$control] = true
			$text = StringReplace($text, $control, "\u" & Hex(AscW($control), 4))
		next
	endif
	return '"' & StringReplace($text, "<", "\u003c") & '"'
endfunc


; Writes the App Usage report HTML without opening a browser. Takes the
; already trimmed filter text for the embedded search field.
; Reads usage_monitor, available monthly filenames and the running state,
; checkpointing the active interval before writing. Writes
; Server/AppUsage/AppUsage.html and creates Server/KeyBind.css only if
; absent. The saved HTML uses parent-directory links to the shared assets.
; Returns the HTML path,
; or false with @error 1 for a data, template or write failure.
; CommandAppUsage() and RefreshAppUsageReport() share this; no listener or
; browser starts here.
func BuildAppUsagePage($filter)
	if $usage_running then
		if not UsageTick(true) then return SetError(1, 0, false)
	elseif not UsageLoad() then
		return SetError(1, 0, false)
	endif
	$usage_state_dirty = true
	if not UsageSave() then return SetError(1, 0, false)
	local $dir = UsageServerDir(true)
	if $dir = false then return SetError(1, 0, false)
	if not EnsureReportStylesheet() then return SetError(1, 0, false)
	local $template_path = $dir & "\" & $USAGE_REPORT_NAME & ".tmp"
	if not FileInstall("Resources\AppUsage.html", $template_path, $FC_OVERWRITE) then return SetError(1, 0, false)
	local $file = FileOpen($template_path, BitOr($FO_READ, $FO_UTF8_NOBOM))
	if $file = -1 then return SetError(1, 0, false)
	local $html = FileRead($file)
	FileClose($file)
	local $data = '{"generated":' & UsageJsonText(_NowCalc()) & ',"today":' & UsageJsonText(UsageDay(UsageUtcNow())) & _
		',"filter":' & UsageJsonText($filter) & ',"monitoring":' & ($usage_running ? "true" : "false") & ',"stem":' & UsageJsonText($USAGE_FILE_STEM) & ',"months":['
	local $current_month = StringLeft(UsageDay(UsageUtcNow()), 7)
	local $has_current_usage = false
	for $key in MapKeys($usage_totals)
		if StringLeft($key, 7) = $current_month then
			$has_current_usage = true
			exitloop
		endif
	next
	local $separator = ""
	local $search = FileFindFirstFile($dir & "\" & $USAGE_MONTH_PREFIX & "*.js")
	if $search <> -1 then
		while 1
			local $name = FileFindNextFile($search)
			if @error then exitloop
			local $month = StringTrimRight(StringTrimLeft($name, StringLen($USAGE_MONTH_PREFIX)), 3)
			if not StringRegExp($month, '^\d{4}-(0[1-9]|1[0-2])$') then continueloop
			if $month = $current_month and not $has_current_usage then continueloop
			$data &= $separator & UsageJsonText($month)
			$separator = ","
		wend
		FileClose($search)
	endif
	$data &= "]}"
	$html = StringReplace($html, "__KEYBIND_APP_USAGE_DATA__", $data)
	local $path = $dir & "\" & $USAGE_REPORT_NAME
	$file = FileOpen($template_path, BitOr($FO_OVERWRITE, $FO_UTF8_NOBOM))
	if $file = -1 then return SetError(1, 0, false)
	local $written = FileWrite($file, $html)
	FileClose($file)
	if not $written then return SetError(1, 0, false)
	if not _WinAPI_MoveFileEx($template_path, $path, BitOr($MOVE_FILE_REPLACE_EXISTING, $MOVE_FILE_WRITE_THROUGH)) then return SetError(1, 0, false)
	return $path
endfunc


; Collects monthly App Usage data files for HTTP serving. Takes the report
; directory; reads its AppUsage.YYYY-MM.js filenames. Registers each valid
; monthly file under its root document name through ServerRegisterFile() so
; the script-tag requests issued by the served root page resolve. Returns a
; counted array of the registered disk paths. Writes no files and starts no
; listener or browser.
func AppUsageDataAssets($dir)
	local $assets[1] = [0]
	local $search = FileFindFirstFile($dir & "\" & $USAGE_MONTH_PREFIX & "*.js")
	if $search = -1 then return $assets
	while 1
		local $name = FileFindNextFile($search)
		if @error then exitloop
		if StringRight($name, 3) <> ".js" then continueloop
		local $month = StringTrimRight(StringTrimLeft($name, StringLen($USAGE_MONTH_PREFIX)), 3)
		if not StringRegExp($month, '^\d{4}-(0[1-9]|1[0-2])$') then continueloop
		local $data_path = $dir & "\" & $name
		ServerRegisterFile($data_path, $name)
		ArrayAdd($assets, $data_path)
	wend
	FileClose($search)
	return $assets
endfunc


; Regenerates the App Usage report for HTTP refresh without opening a browser.
; Takes the filter text saved from the opening AppUsage()/Usage() command.
; Rebuilds the page through BuildAppUsagePage() and registers the monthly data
; files present at refresh time so new months resolve. Returns the HTML path,
; or false with @error 1 when regeneration fails. ServerServeFile() calls this
; on GET; callers keep their existing tab because no browser launch happens.
func RefreshAppUsageReport($filter)
	local $path = BuildAppUsagePage($filter)
	if $path = false then return SetError(1, @extended, false)
	AppUsageDataAssets(UsageServerDir())
	return $path
endfunc


; Opens the App Usage report through the loopback listener when the server is
; enabled, or as a local file when it is disabled. Takes the full
; AppUsage()/Usage() command with an optional name/path filter. Reads
; usage_monitor and available monthly filenames through BuildAppUsagePage(),
; checkpointing the active interval before writing. The served page uses root
; document asset names under its token-protected root URL; the local file
; keeps its parent-directory layout. Registers the served page for refresh
; with its filter, then opens the server URL or the static file. Returns the
; HTML path, or false with @error 1 for a data or report failure, 2 for a
; local browser failure, or ServerOpen() error codes when serving. Monthly
; data and the Refresh control use the same saved JavaScript files over either
; transport.
func CommandAppUsage($command)
	TrimCommandLine($command)
	local $serve = ServerIsServing()
	local $path = BuildAppUsagePage($command)
	if $path = false then return SetError(1, 0, false)
	if not $serve then
		if not ShellExecute($path) then return SetError(2, @error, false)
		return $path
	endif
	ServerRegisterReport($path, "RefreshAppUsageReport", $command)
	AppUsageDataAssets(UsageServerDir())
	local $root = ServerDir()
	local $assets[4] = [3, $root & "\KeyBind.js", $root & "\KeyBind.css", $root & "\KeyBind.ico"]
	if not ServerOpen($path, $assets, $USAGE_REPORT_NAME) then return SetError(@error, @extended, false)
	return $path
endfunc
