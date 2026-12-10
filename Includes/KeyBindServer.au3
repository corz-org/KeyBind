#include-once
global const $SERVER_VERSION = "0.3.24"

; KeyBind Server

#include <AutoItConstants.au3>
#include <FileConstants.au3>
#include <GUIConstantsEx.au3>
#include <StringConstants.au3>
#include <WindowsConstants.au3>

global const $SERVER_DEFAULT_PORT = 7566, $SERVER_MAX_PORT = 65535, $SERVER_HTTP_PORT = 80
global const $SERVER_PAGE_SCALE_DEFAULT = 100, $SERVER_PAGE_SCALE_STEP = 5
global $server_page_scale = $SERVER_PAGE_SCALE_DEFAULT
global const $SERVER_SETTING_INVALID = 6, $SERVER_SETTING_SAVE_FAILED = 7
global $server_port = $SERVER_DEFAULT_PORT, $server_uses_tokens = $ON, $server_always_on = $OFF, $server_secure = $ON, $server_enabled = $ON
global $server_debug_level = 0, $server_log = ""
global const $SERVER_HOST = "127.0.0.1"
global const $SERVER_SCHEME = "http://"
global $server_origin = "", $server_prefix = "/"
global const $SERVER_DEFAULT_MINUTES = 5
global const $SERVER_KEEP_ALIVE_CHOICES = "1m|2m|5m|10m|15m|30m|60m|on"
global const $SERVER_MINUTE_MS = 60000
global const $SERVER_MAX_CLIENTS = 8
global const $SERVER_MAX_EVENT_STREAMS = $SERVER_MAX_CLIENTS - 1, $SERVER_EVENT_HEARTBEAT_MS = 15000, $SERVER_EVENT_SETTLE_MS = 100
global $server_event_watches[], $server_event_reports[]
global $server_event_file_stamps[2] = ["", ""]
global $server_event_revision = 0, $server_event_pending = false, $server_event_timer = 0, $server_event_status_pending = false
global const $SERVER_MAX_REQUEST = 16384
global const $SERVER_MAX_TASK_BYTES = 4096
; Options Tasks retain this prefix when Wait() queues a continuation.
global const $SERVER_OPTIONS_TRIGGER_PREFIX = "ServerOptions_"
global $server_task_from_options = false
global const $SERVER_MAX_SAVE_BYTES = 12288, $SERVER_SAVE_CONFLICT = 6
global const $SERVER_MAX_HOTKEY_BYTES = 256
global const $SERVER_MAX_RESULT = 4096
; One sample is retained in memory; its task ID rejects replaced selections.
global $server_define_html = "", $server_define_id = 0
global const $SERVER_ACTIVE_TASK_PATTERN = "^(queued|ready|running)$"
global const $SERVER_CHUNK = 16384
global const $SERVER_CLIENT_TIMEOUT_MS = 30000
global const $SERVER_SERVICE_BUDGET_MS = 5
global const $SERVER_WOULD_BLOCK = 10035
global const $SERVER_TOKEN_BYTES = 16
global const $SERVER_SYSTEM_RNG = 2
; HTTP requires CR+LF on the wire. Source files use physical LF only.
global const $SERVER_LINE = BinaryToString(Binary("0x0D0A"), $SB_ANSI)
global enum $SERVER_SOCKET, $SERVER_INPUT, $SERVER_CLIENT_TIMER, $SERVER_OUTPUT, $SERVER_FILE, $SERVER_EVENT_STREAM, $SERVER_EVENT_TOKEN, $SERVER_FIELDS
global $server_listener = -1, $server_token = "", $server_timer = 0
global $server_keep_alive = $SERVER_DEFAULT_MINUTES, $server_busy = false
global $server_files[], $server_reports[]
global $server_generation = @AutoItPID & ":" & TimerInit()
global const $SERVER_CHANGE_CHECK_MS = 1000
global $server_option_snapshot[], $server_option_changes[]
global $server_option_stamp = "", $server_option_check = 0, $server_option_ready = false
global $server_apps_snapshot = "", $server_apps_changed = false
global $server_controls[], $server_control_ids[]
global $server_refreshing = false
global $server_task_id = 0, $server_task_state = "", $server_task_text = "", $server_task_result = "", $server_task_slot = -1
global $server_clients[$SERVER_MAX_CLIENTS][$SERVER_FIELDS]
global const $SERVER_AUTH_SECTION = "Authorised Apps"
global const $SERVER_REPORT_AUTH_KEY = "keybind_server", $SERVER_REPORT_AUTH_LABEL = "KeyBind Server"
global const $SERVER_AUTH_MAX_LABEL = 64
global const $SERVER_AUTH_MAX_BODY = 512
global const $SERVER_AUTH_MAX_PENDING = 4
global const $SERVER_AUTH_TIMEOUT_MS = 120000
global enum $SERVER_AUTH_KEY, $SERVER_AUTH_RAW, $SERVER_AUTH_REASON, $SERVER_AUTH_STATE, $SERVER_AUTH_TIMER, $SERVER_AUTH_TOKEN, $SERVER_AUTH_MESSAGE
global $server_app_tokens[], $server_auth_sessions[], $server_auth_pending[]
global $server_auth_order[1] = [0]
global $server_request_app = false, $server_auth_gui = 0, $server_auth_gui_id = ""
global $server_request_token = ""
global const $SERVER_MAIL_SECRET_KEYS = "smtp_server|mail_user|mail_pass|from_name|from_address|to_address"
global const $SERVER_MAIL_CHALLENGE_MS = 120000
global $server_mail_nonce = "", $server_mail_salt = "", $server_mail_token = "", $server_mail_timer = 0
global $server_access_gui = 0, $server_access_list = 0, $server_access_status = 0, $server_access_revoke = 0



; Renders one editable Task with an optional adjacent play/test button and result.
; Takes exact Task text, an accessible label, a test flag and an optional control ID;
; identifier and returns escaped HTML. Editing changes the text submitted for
; testing; only an explicit Save updates the saved binding. Playground is
; test-only. All report Task inputs reuse this form.
func ServerTaskInput($task, $label="Task", $test=true, $control="")
	return '<form class="server-task" data-generation="' & $server_generation & '" aria-label="' & EscapeMarkupValue($label) & ' data-control=' & EscapeMarkupValue($control) & '"><div class="server-task-row">' & _
		'<input class="server-task-input" type="text" aria-label="' & EscapeMarkupValue($label) & '" value="' & EscapeMarkupValue($task) & _
		'" autocomplete="off" spellcheck="false" title="Edit the Task to test in KeyBind. Testing executes ' & _
		'this text immediately. Use Save to update a report item. Chain commands using **.">' & _
		($test ? '<button class="server-task-run" type="submit" aria-label="Test this Task" title="Run the ' & _
		'adjacent Task in KeyBind, including any file or application actions it contains. Edits here are not saved to the item. Alt+T tests the last selected Task.">&#9654;</button>' : "") & '</div>' & _
		'<output class="server-task-result" role="status" aria-live="polite"></output></form>' & @LF
endfunc


; Identifies a saved definition and renders its icon and live state button.
; Takes a visible kind, saved enabled flag, internal control function name and
; counted arguments with an empty action at index one. Reads/writes the two
; control registry maps and returns escaped HTML. Identical function/argument
; pairs reuse an ID across reloads. Only server-generated definitions register;
; browser input supplies an ID and requested action, never a function or target.
; The Delete button shares the registered definition and server generation.
; HotKey kinds also get an Edit button carrying the saved key for the dialog.
func ServerStateControl($kind, $enabled, $function, $parts)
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
	local $icon = "&#128339;", $tip = $kind
	switch $kind
		case "Keyboard"
			$tip = "Keyboard HotKey"
			$icon = "&#128430;"
		case "Mouse"
			$tip = "Mouse HotKey"
			$icon = "&#128431;"
		case "Wheel"
			$tip = "Mouse Wheel HotKey"
			$icon = "&#128431;&#8597;"
		case "System"
			$tip = "System Trigger"
			$icon = "&#128187;"
		case "Window"
			$tip = "Window Trigger"
			$icon = "&#128471;"
		case "Clipboard"
			$tip = "Clipboard Trigger"
			$icon = "&#128203;"
		case "Folder"
			$tip = "Folder Sentinel"
			$icon = "&#128193;"
		case "File"
			$tip = "File Sentinel"
			$icon = "&#128196;"
	endswitch
	local $edit_button = ""
	if $kind = "Keyboard" or $kind = "Wheel" or $kind = "Mouse" then
		$edit_button = '<button type="button" class="report-edit" data-control="' & $id & '" data-hotkey="' & EscapeMarkupValue($parts[2]) & '" data-generation="' & _
			$server_generation & '" title="Edit this HotKey binding." aria-label="Edit this HotKey binding">Edit</button>'
	endif
	return $edit_button & '<button type="button" class="report-delete" data-control="' & $id & '" data-generation="' & _
		$server_generation & '" title="Delete this saved definition from KeyBind. Confirmation is required.">Delete</button><span class="report-state"><span class="report-kind" title="' & EscapeMarkupValue($tip) & '" aria-label="' & EscapeMarkupValue($tip) & '">' & $icon & _
		'</span><span class="report-state-actions"><button type="button" class="report-state-toggle" data-control="' & $id & '" title="' & ($enabled ? 'Enabled in the saved configuration. Click to disable this item and save the change.' : 'Disabled in the saved configuration. Click to enable this item and save the change. KeyBind checks for conflicts before enabling it.') & '" aria-pressed="' & ($enabled ? "true" : "false") & '">' & _
		($enabled ? "Enabled" : "Disabled") & '</button></span>' & _
		'<output class="report-state-result" role="status" aria-live="polite"></output></span>'
endfunc


; Adds the shared command-testing control at the bottom of every report page.
; Returns the Playground button after the report contents. KeyBind.js opens
; the shared Task overlay from the button.
func ServerPlayground()
	return '<section id="server-playground" aria-label="KeyBind Playground">' & _
		'<button type="button" id="server-playground-open" title="Open the KeyBind Playground task editor.">KeyBind Playground</button>' & '</section>' & @LF
endfunc


; Supplies the live timeout selector and status for Options and report pages.
; Takes no parameters and uses the server timeout choices and default.
; Returns HTML with numeric minute values, where zero disables the timeout.
func ServerKeepAliveRow()
	local $choices = StringSplit($SERVER_KEEP_ALIVE_CHOICES, "|", $STR_NOCOUNT), $options = ""
	for $choice in $choices
		local $minutes = $choice = "on" ? 0 : Number(StringTrimRight($choice, 1))
		$options &= '<option value="' & $minutes & '"' & ($minutes = $SERVER_DEFAULT_MINUTES ? " selected" : "") & ">" & $choice & "</option>"
	next
	return '<div id="server">' & _
		'<label for="server-keep-alive">KeyBind server keep-alive</label><select ' & _
		'id="server-keep-alive" title="Set how long the KeyBind server remains available without ' & _
		'activity. Selecting a duration starts a fresh countdown for all report tabs. On means until KeyBind exits. This does not change the startup preference.">' & _
		$options & '</select>' & _
		'<span id="server-status" role="status" aria-live="polite"></span></div>'
endfunc


; Allows HTTP access to one explicitly named file beneath the Server folder.
; Takes a full disk path and reads ServerDir(); returns its relative URL path,
; or an empty string when outside Server or containing parent traversal. An
; optional serve name serves the file as that root document instead; invalid
; names return empty and register nothing. Updates the file allowlist only.
; ServerOpen() registers report pages and shared assets here; App Usage
; registers its page and monthly data files under their root names.
func ServerRegisterFile($path, $serve_name="")
	local $root = ServerDir() & "\"
	if StringLeft($path, StringLen($root)) <> $root then return ""
	local $name = StringReplace(StringTrimLeft($path, StringLen($root)), "\", "/")
	if $name = "" or StringRegExp($name, "(^|/)\.\.?(/|$)") then return ""
	if $serve_name <> "" then
		if StringRegExp($serve_name, '[\\/]') or StringRegExp($serve_name, '(^|/)\.\.?(/|$)') then return ""
		$name = $serve_name
	endif
	$server_files[$name] = $path
	return $name
endfunc


; Changes how long reports remain reachable without starting the server.
; Takes an exact SERVER_KEEP_ALIVE_CHOICES value and optional save flag;
; reads server_always_on, ini_path and my_name. Returns false with
; SERVER_SETTING_INVALID for an unsupported choice or finite interval
; while Always on is enabled, or SERVER_SETTING_SAVE_FAILED if saving
; fails. On failure the interval and timer are unchanged. Returns true
; after any requested save, assigning minutes and resetting server_timer.
; On means zero minutes. Options, startup, browser requests and
; KeyBind() share this function; only KeyBind() requests saving here.
func ServerSetKeepAlive($selection, $save=false)
	if $server_always_on = $ON and $selection <> "on" then return SetError($SERVER_SETTING_INVALID, 0, false)
	if not StringRegExp($selection, "\A(" & $SERVER_KEEP_ALIVE_CHOICES & ")\z") then return SetError($SERVER_SETTING_INVALID, 0, false)
	if $save then
		local $changes[]
		$changes["server_keep_alive"] = $selection
		if not SaveIniSectionChanges($my_name, $changes) then return SetError($SERVER_SETTING_SAVE_FAILED, 0, false)
	endif
	$server_keep_alive = $selection = "on" ? 0 : Number(StringTrimRight($selection, 1))
	$server_timer = TimerInit()
	$server_event_status_pending = true
	return true
endfunc


; Changes the report server port and restarts an active server on that port.
; Takes a decimal port from 1 through SERVER_MAX_PORT and optional save
; flag; reads server_port, server_listener, server_always_on, ini_path
; and my_name. Invalid input returns false with SERVER_SETTING_INVALID;
; a failed save returns false with SERVER_SETTING_SAVE_FAILED. Both leave
; the listener and selected port unchanged. A changed port closes clients
; and restarts a running server; a stopped server stays stopped unless
; Always on starts it. An unchanged port leaves connections open. Returns
; true after applying the port, or false with ServerStart() error codes
; 1-5 if startup fails; the selected port and any requested save remain.
; Existing browser URLs retain the old port and must be reopened. GetPrefs(),
; Options and KeyBind() call this; only KeyBind() requests saving here.
func ServerSetPort($port, $save=false)
	if not StringIsDigit(String($port)) or Number($port) < 1 or Number($port) > $SERVER_MAX_PORT then return SetError($SERVER_SETTING_INVALID, 0, false)
	if $save then
		local $changes[]
		$changes["server_port"] = Int($port)
		if not SaveIniSectionChanges($my_name, $changes) then return SetError($SERVER_SETTING_SAVE_FAILED, 0, false)
	endif
	local $was_running = $server_listener <> -1
	if Int($port) <> $server_port then ServerStop()
	$server_port = Int($port)
	if $was_running or $server_always_on = $ON then return ServerStart()
	return true
endfunc


; Selects whether future report URLs require the process security token.
; Takes ON or OFF, reads/writes server_uses_tokens and returns true for a valid
; selection or false for any other value. A changed selection closes the
; listener and clients. Always on restarts an enabled listener; otherwise
; the next report starts it. Restart failure returns false with the startup
; error codes; the validated selection remains assigned.
; GetPrefs(), Options and KeyBind() call this. Writes no preferences or dialogs.
func ServerSetUsesTokens($enabled)
	if $enabled <> $ON and $enabled <> $OFF then return false
	if $enabled <> $server_uses_tokens then ServerStop()
	$server_uses_tokens = $enabled
	if $server_enabled = $ON and $server_always_on = $ON then return ServerStart()
	return true
endfunc


; Issues a single-use challenge for the encrypted mail route. Takes a
; client index; reads tokens, secure state and the request token. The
; nonce is bound to the request token when tokens are enabled and expires after
; SERVER_MAIL_CHALLENGE_MS. Responds with the nonce as JSON; writes no
; preferences. Refusals and the nonce itself are never logged with any
; secret. Origin checking is required, including when tokens are off.
func ServerMailChallenge($slot)
	if $server_secure <> $ON then
		ServerLog("Rejected mail challenge: Origin checking is required.", 2)
		ServerRespond($slot, "403 Forbidden", '{"error":"Mail settings need Origin checking on."}')
		return
	endif
	if $server_uses_tokens = $ON and $server_request_token = "" then
		ServerLog("Rejected mail challenge: unauthenticated caller.", 2)
		ServerRespond($slot, "403 Forbidden", '{"error":"Mail settings need an authenticated report session."}')
		return
	endif
	$server_mail_nonce = ServerNewToken()
	if $server_mail_nonce = "" then
		ServerLog("Mail challenge failure: security token failure.", 1)
		ServerRespond($slot, "500 Internal Server Error", '{"error":"Challenge failure"}')
		return
	endif
	$server_mail_salt = ServerNewToken()
	if $server_mail_salt = "" then
		$server_mail_nonce = ""
		ServerLog("Mail challenge failure: security token failure.", 1)
		ServerRespond($slot, "500 Internal Server Error", '{"error":"Challenge failure"}')
		return
	endif
	$server_mail_token = $server_request_token
	$server_mail_timer = TimerInit()
	ServerRespond($slot, "200 OK", '{"nonce":' & UsageJsonText($server_mail_nonce) & ',"salt":' & UsageJsonText($server_mail_salt) & '}')
endfunc


; Decrypts one wire-encrypted mail value with a SHA-256 stream. Takes hex
; text, the transport key and the challenge salt; reads nothing and writes
; nothing. This wire mechanism is separate from the storage cipher: the
; page encrypts UTF-8 bytes with SHA-256(token plus nonce plus salt plus
; counter) blocks, the server recovers them here, and MailSaveValue()
; applies storage encryption afterwards. Wire blobs can neither be stored
; nor mistaken for storage blobs. Returns the plain text, or "" with
; @error set on bad framing or hash failure. An empty payload returns
; empty with no error and clears the setting downstream.
func ServerMailWireDecrypt($hex, $key, $salt)
	if $hex = "" then return ""
	if not StringRegExp($hex, "^[0-9A-Fa-f]+$") or Mod(StringLen($hex), 2) then return SetError(1, 0, "")
	if $key = "" or $salt = "" or StringRegExp($key & $salt, "[^\x00-\x7F]") then return SetError(1, 0, "")
	local $bytes = Int(StringLen($hex) / 2)
	local $plain_hex = ""
	local $block = -1, $stream = ""
	for $p = 0 to $bytes - 1
		if Int($p / 32) <> $block then
			$block = Int($p / 32)
			$stream = bcryptHashString($key & $salt & StringLower(Hex($block, 8)), "SHA256")
			if @error or $stream = "" then return SetError(2, 0, "")
		endif
		$plain_hex &= Hex(BitXOR(Dec(StringMid($hex, $p * 2 + 1, 2)), Dec(StringMid($stream, Mod($p, 32) * 2 + 1, 2))), 2)
	next
	return BinaryToString(Binary("0x" & $plain_hex), $SB_UTF8)
endfunc


; Saves mail text while enforcing the stored field's protection level.
; Takes a client index and NONCE|KEY|HEX or plain|KEY|TEXT body. Reads the
; current stored value, request token and security flags. Plain frames are
; refused for passwords or encrypted stored values. Challenge frames require
; Origin checking; passwords additionally require token protection. Challenges
; are single-use. Enabled tokens require an authenticated request for either
; frame. Returns no value; responds 200 after MailSaveValue(), or 4xx without
; saving. Values never enter the Task queue, history or diagnostic logs.
func ServerMailSave($slot, $body)
	local $frame = StringRegExp($body, "\A([^|]+)\|([^|]+)\|([\s\S]*)\z", $STR_REGEXPARRAYMATCH)
	if not IsArray($frame) then
		ServerRespond($slot, "400 Bad Request", '{"error":"Invalid mail request"}')
		return
	endif
	local $key = StringLower(StringStripWS($frame[1], $STR_STRIP_ENDS))
	if not StringRegExp($key, "\A(?:" & $SERVER_MAIL_SECRET_KEYS & ")\z") then
		ServerRespond($slot, "400 Bad Request", '{"error":"Unknown mail setting"}')
		return
	endif
	if BinaryLen(StringToBinary($body, $SB_UTF8)) > $SERVER_MAX_TASK_BYTES then
		ServerRespond($slot, "413 Content Too Large", '{"error":"Mail setting text is too long"}')
		return
	endif
	if $server_uses_tokens = $ON and $server_request_token = "" then
		ServerRespond($slot, "403 Forbidden", '{"error":"Authenticated report session required"}')
		return
	endif
	local $stored = KeyBindIniRead($ini_path, "mail", $key, "")
	local $plain = ""
	if $frame[0] = "plain" then
		if $key = "mail_pass" or ServerOptionStoredEncrypted($key, $stored) then
			ServerRespond($slot, "403 Forbidden", '{"error":"Encrypted mail fields require the protected save route"}')
			return
		endif
		$plain = $frame[2]
	else
		if $server_secure <> $ON then
			ServerRespond($slot, "403 Forbidden", '{"error":"Origin checking required"}')
			return
		endif
		if $key = "mail_pass" and $server_uses_tokens <> $ON then
			ServerRespond($slot, "403 Forbidden", '{"error":"Full security required"}')
			return
		endif
		if $server_mail_nonce = "" or $frame[0] <> $server_mail_nonce or $server_request_token <> $server_mail_token or _
			TimerDiff($server_mail_timer) >= $SERVER_MAIL_CHALLENGE_MS then
			$server_mail_nonce = ""
			$server_mail_salt = ""
			ServerRespond($slot, "400 Bad Request", '{"error":"Challenge expired; request a fresh challenge."}')
			return
		endif
		local $salt = $server_mail_salt
		$server_mail_nonce = ""
		$server_mail_salt = ""
		$plain = ServerMailWireDecrypt($frame[2], $server_request_token & $frame[0], $salt)
		if @error then
			ServerRespond($slot, "400 Bad Request", '{"error":"KeyBind could not decode the mail setting"}')
			return
		endif
	endif
	if StringRegExp($plain, "[\x00\r\n]") then
		ServerRespond($slot, "400 Bad Request", '{"error":"Enter a single-line mail setting"}')
		return
	endif
	local $encrypt = $key = "mail_user" or $key = "mail_pass"
	if not MailSaveValue($key, $plain, $encrypt) then
		ServerRespond($slot, "400 Bad Request", '{"error":"KeyBind rejected the mail setting; check its value"}')
		return
	endif
	$server_timer = TimerInit()
	$server_event_status_pending = true
	ServerLog("Mail setting " & $key & " saved via report.", 2)
	local $encrypted = ServerOptionStoredEncrypted($key, KeyBindIniRead($ini_path, "mail", $key, ""))
	ServerRespond($slot, "200 OK", '{"updated":true,"encrypted":' & ($encrypted ? "true" : "false") & '}')
endfunc


; Makes generated reports reachable through the loopback listener.
; Takes no parameters; reads server globals and saved authorizations. Returns
; true after starting or renewing the timeout, false with @error 1 for token
; generation/save failure, 2 for TCP startup failure, 3 for a port bind failure,
; 4 for shared asset failure or 5 when Server enabled is off. The report token
; is saved under keybind_server in Authorised Apps and reused across process
; and listener restarts until revoked. Always on forces keep-alive on;
; otherwise a new listener reads server_keep_alive, defaulting to five minutes.
; Existing listeners retain their timeout choice. Registers the four control
; report renderers, the App Usage renderer and shared assets; report HTML
; regenerates only on GET. Installs
; missing shared assets without overwriting existing files. Report commands,
; launch and Always on changes call this; starts no separate process.
func ServerStart()
	if $server_enabled = $OFF then
		ServerLog("KeyBind server start refused: server_enabled is off.", 1)
		return SetError(5, 0, false)
	endif
	if not EnsureReportStylesheet() then
		ServerLog("KeyBind server asset check failed: cannot install required report assets.", 1)
		return SetError(4, 0, false)
	endif
	if $server_uses_tokens = $ON and $server_token = "" then
		ServerLoadAppTokens()
		if $server_token = "" then
			local $token = ServerNewToken()
			if $token = "" then
				ServerLog("KeyBind server start failed: security token failure.", 1)
				return SetError(1, 0, false)
			endif
			if not IniWrite($ini_path, $SERVER_AUTH_SECTION, $SERVER_REPORT_AUTH_KEY, $token) then
				ServerLog("KeyBind server start failed: cannot save report authorization.", 1)
				return SetError(1, 0, false)
			endif
			$server_app_tokens[$SERVER_REPORT_AUTH_KEY] = $token
			$server_token = $token
		endif
	endif
	$server_prefix = "/" & ($server_uses_tokens = $ON ? $server_token & "/" : "")
	if $server_listener <> -1 then
		$server_timer = TimerInit()
		$server_event_status_pending = true
		ServerLog("KeyBind server timeout renewed.", 3)
		return true
	endif
	local $root = ServerDir() & "\"
	if not TCPStartup() then
		ServerLog("KeyBind server start failed: TCPStartup failed.", 1)
		return SetError(2, 0, false)
	endif
	$server_listener = TCPListen($SERVER_HOST, $server_port, $SERVER_MAX_CLIENTS)
	if $server_listener = -1 then
		TCPShutdown()
		ServerLog("KeyBind server start failed: cannot bind " & $SERVER_HOST & ":" & $server_port & ".", 1)
		return SetError(3, 0, false)
	endif
	$server_origin = $SERVER_SCHEME & $SERVER_HOST & ($server_port = $SERVER_HTTP_PORT ? "" : ":" & $server_port)
	local $keep_alive = $server_always_on = $ON ? "on" : KeyBindIniRead($ini_path, $my_name, "server_keep_alive", $SERVER_DEFAULT_MINUTES & "m")
	if not ServerSetKeepAlive($keep_alive) then _
		ServerSetKeepAlive($SERVER_DEFAULT_MINUTES & "m")
	local $hotkey_parts[2] = [1, "report"]
	local $reports[4][3] = [["Sentinels.html", "ReportSentinels", ""], ["Schedules.html", "ReportSchedules", ""], _
		["HotKeys.html", "ReportHotKeys", $hotkey_parts], ["Triggers.html", "ReportTriggers", ""]]
	for $index = 0 to UBound($reports)-1
		local $path = $root & $reports[$index][0]
		ServerRegisterFile($path)
		if not MapExists($server_reports, $path) then ServerRegisterReport($path, $reports[$index][1], $reports[$index][2])
	next
	ServerRegisterFile($root & "KeyBind.css")
	ServerRegisterFile($root & "KeyBind.ico")
	ServerRegisterFile($root & "KeyBind.js")
	ServerRegisterFile($root & "Options.html")
	ServerRegisterReport($root & "Options.html", "EnsureOptionsAssets", true)
	local $usage_page = $root & "AppUsage\AppUsage.html"
	ServerRegisterFile($usage_page, $USAGE_REPORT_NAME)
	if not MapExists($server_reports, $usage_page) then ServerRegisterReport($usage_page, "RefreshAppUsageReport", "")
	ServerTrackOptions(true)
	ServerEventsWatch()
	ServerEventsService(true)
	ServerLog("KeyBind server listening on " & $server_origin & " keep-alive " & ($server_keep_alive = 0 ? "on" : $server_keep_alive & "m") & ".", 1)
	return true
endfunc


; Records the exact renderer and arguments needed to refresh a report.
; Takes the generated disk path, an internal function name and that function's
; original argument (text, boolean or a counted array). Returns no value
; and updates only the in-memory renderer map. WriteActivationReport() registers each of
; the four activation reports here; ServerStart() registers the Options
; template installer. HTTP input never supplies function names.
func ServerRegisterReport($path, $renderer, $argument)
	local $report[2] = [$renderer, $argument]
	$server_reports[$path] = $report
endfunc


; Reports whether report commands open through the loopback listener. Takes no
; parameters; reads server_enabled. Returns true when the master switch is on
; and reports are served, false when they fall back to static files. Earlier
; included callers use this instead of reading the global directly.
func ServerIsServing()
	return $server_enabled = $ON
endfunc


; Opens a report and explicitly supplied assets through the loopback listener.
; Takes an HTML path, an optional counted asset-path array and an optional
; root document name for the page; reads ServerDir() and server globals.
; Returns true after browser launch, false with @error 1 for listener failure,
; 2 for browser failure, 3 for shared asset installation failure or 4 for a
; report outside Server. Disk paths returned by report writers are unchanged;
; the browser receives an HTTP URL. HTTP-triggered regeneration renews the
; timeout and returns true without reinstalling assets or opening another tab.
; Server off opens the static file directly and returns true with no listener.
func ServerOpen($path, $assets=default, $serve_name="")
	if $server_enabled = $OFF then
		if not ShellExecute($path) then return SetError(2, 0, false)
		ServerLog("Opened static report (server off): " & $path & ".", 2)
		return true
	endif
	if $server_refreshing then
		$server_timer = TimerInit()
		$server_event_status_pending = true
		return true
	endif
	if not ServerStart() then
		local $start_error = @error
		return SetError($start_error = 4 ? 3 : 1, $start_error, false)
	endif
	local $name = ServerRegisterFile($path, $serve_name)
	if $name = "" then return SetError(4, 0, false)
	if IsArray($assets) then
		for $index = 1 to $assets[0]
			ServerRegisterFile($assets[$index])
		next
	endif
	if not ShellExecute($server_origin & $server_prefix & $name) then return SetError(2, 0, false)
	ServerLog("Opened report: " & $name & ".", 2)
	return true
endfunc


; Releases every connection and the listener after expiry or KeyBind exit.
; Clears connection and Task state and returns no value. The token, file
; allowlist, report renderers and control IDs remain for listener restarts
; in this KeyBind process. Generated HTML/CSS files remain on disk.
; TCPShutdown balances TCPStartup; repeated calls have no effect.
func ServerStop()
	if $server_listener = -1 then return
	ServerClearAuthPending()
	ServerEventsWatch(true)
	for $slot = 0 to $SERVER_MAX_CLIENTS - 1
		ServerCloseClient($slot)
	next
	TCPCloseSocket($server_listener)
	$server_listener = -1
	$server_timer = 0
	if $server_task_state <> "running" then
		$server_task_state = ""
		$server_task_text = ""
		$server_task_result = ""
	endif
	TCPShutdown()
	ServerLog("KeyBind server stopped.", 1)
endfunc


; Releases one client's socket, file handle and bounded transfer buffers.
; Takes a client-array index and reads/writes that row; returns no value.
; Called for disconnects, timeouts, completed responses and server shutdown.
func ServerCloseClient($slot)
	if $server_task_state = "queued" and $server_task_slot = $slot then $server_task_state = "ready"
	if $server_clients[$slot][$SERVER_SOCKET] > 0 then TCPCloseSocket($server_clients[$slot][$SERVER_SOCKET])
	if $server_clients[$slot][$SERVER_FILE] <> 0 then FileClose($server_clients[$slot][$SERVER_FILE])
	for $field = 0 to $SERVER_FIELDS - 1
		$server_clients[$slot][$field] = 0
	next
endfunc


; Checks socket readiness without using AutoIt's blocking TCP timeout.
; Takes a socket and a write/read choice (false means read); reads no globals
; and writes no state. Returns true when Winsock select reports readiness,
; false on no activity or DLL failure. Service, receive and send call this
; before AutoIt's TCP functions so idle browsers cannot delay task processing.
func ServerReady($socket, $write=false)
	local $sockets = DllStructCreate("uint count;uint_ptr socket")
	DllStructSetData($sockets, "count", 1)
	DllStructSetData($sockets, "socket", $socket)
	local $timeout = DllStructCreate("long seconds;long microseconds")
	local $read_set = 0, $write_set = 0
	if $write then
		$write_set = DllStructGetPtr($sockets)
	else
		$read_set = DllStructGetPtr($sockets)
	endif
	local $result = DllCall("ws2_32.dll", "int", "select", "int", 0, "ptr", $read_set, "ptr", $write_set, "ptr", 0, "struct*", $timeout)
	if @error then return false
	return $result[0] > 0
endfunc


; Services report connections without waiting for a browser to send data.
; Reads/writes server globals; returns no value. CheckStuff() calls this each
; pass, including task event processing. Inactive calls return immediately;
; active passes accept at most one client and transfer at most one chunk per
; client within a five-ms soft budget. Ordinary clients expire after thirty
; seconds; event streams remain open and send idle comment messages.
; the shared server expires after its selected interval without a report
; opening, timeout selection or accepted POST. Status reads do not renew it.
; Pending/running Tasks defer expiry; a returned Task renews the interval.
func ServerService()
	if $server_listener = -1 or $server_busy then return
	if $server_keep_alive > 0 and not StringRegExp($server_task_state, $SERVER_ACTIVE_TASK_PATTERN) and _
		TimerDiff($server_timer) >= $server_keep_alive * $SERVER_MINUTE_MS then
		ServerLog("KeyBind server keep-alive expired.", 1)
		ServerStop()
		return
	endif
	$server_busy = true
	local $budget = TimerInit()
	ServerEventsService()
	if ServerReady($server_listener) then
		for $slot = 0 to $SERVER_MAX_CLIENTS - 1
			if $server_clients[$slot][$SERVER_SOCKET] = 0 then
				local $socket = TCPAccept($server_listener)
				if $socket <> -1 then
					$server_clients[$slot][$SERVER_SOCKET] = $socket
					$server_clients[$slot][$SERVER_INPUT] = Binary("")
					$server_clients[$slot][$SERVER_OUTPUT] = Binary("")
					$server_clients[$slot][$SERVER_CLIENT_TIMER] = TimerInit()
				endif
				exitloop
			endif
		next
	endif
	for $slot = 0 to $SERVER_MAX_CLIENTS - 1
		if TimerDiff($budget) >= $SERVER_SERVICE_BUDGET_MS then exitloop
		if $server_clients[$slot][$SERVER_SOCKET] = 0 then continueloop
		if $server_clients[$slot][$SERVER_EVENT_STREAM] then
			if $server_uses_tokens = $ON and ($server_clients[$slot][$SERVER_EVENT_TOKEN] = "" or not ServerIsAppToken($server_clients[$slot][$SERVER_EVENT_TOKEN])) then
				ServerCloseClient($slot)
				continueloop
			endif
			if BinaryLen($server_clients[$slot][$SERVER_OUTPUT]) = 0 and TimerDiff($server_clients[$slot][$SERVER_CLIENT_TIMER]) >= $SERVER_EVENT_HEARTBEAT_MS then _
				$server_clients[$slot][$SERVER_OUTPUT] = ServerEventsFrame("", ": keep-alive" & @LF & @LF)
		elseif TimerDiff($server_clients[$slot][$SERVER_CLIENT_TIMER]) >= $SERVER_CLIENT_TIMEOUT_MS then
			ServerCloseClient($slot)
			continueloop
		endif
		if BinaryLen($server_clients[$slot][$SERVER_OUTPUT]) > 0 then
			ServerSend($slot)
			continueloop
		endif
		if not ServerReady($server_clients[$slot][$SERVER_SOCKET]) then continueloop
		local $data = TCPRecv($server_clients[$slot][$SERVER_SOCKET], $SERVER_MAX_REQUEST, $TCP_DATA_BINARY)
		local $receive_error = @error
		if $receive_error then
			ServerCloseClient($slot)
			continueloop
		endif
		if BinaryLen($data) = 0 then
			ServerCloseClient($slot)
			continueloop
		endif
		if $server_clients[$slot][$SERVER_EVENT_STREAM] then
			ServerCloseClient($slot)
			continueloop
		endif
		$server_clients[$slot][$SERVER_INPUT] = Binary($server_clients[$slot][$SERVER_INPUT] & $data)
		if BinaryLen($server_clients[$slot][$SERVER_INPUT]) > $SERVER_MAX_REQUEST then
			ServerRespond($slot, "413 Content Too Large", '{"error":"Request too large"}')
		else
			ServerReadRequest($slot)
		endif
	next
	$server_busy = false
endfunc


; Validates a complete HTTP request before serving registered files or APIs.
; Takes a client index; reads its binary input and server globals. Returns no
; value, leaving incomplete requests buffered or preparing one response.
; Requires the selected URL prefix and length-delimited GET/POST bodies.
; server_secure enables exact Host and POST Origin checks. When disabled,
; OPTIONS accepts API preflight requests without executing actions. Token
; checking remains independent; disabled checking permits credentialless CORS.
; Chunked, pipelined, duplicate-length and oversized requests are rejected.
func ServerReadRequest($slot)
	local $text = BinaryToString($server_clients[$slot][$SERVER_INPUT], $SB_ANSI)
	local $end = StringInStr($text, $SERVER_LINE & $SERVER_LINE, $STR_CASESENSE)
	if not $end then return
	local $lines = StringSplit(StringLeft($text, $end - 1), $SERVER_LINE, $STR_ENTIRESPLIT + $STR_NOCOUNT)
	local $request = StringRegExp($lines[0], "^(GET|POST|OPTIONS) (/[^ ]*) HTTP/1\.[01]$", $STR_REGEXPARRAYMATCH)
	if not IsArray($request) then
		ServerRespond($slot, "400 Bad Request", '{"error":"Invalid request line"}')
		return
	endif
	local $headers[]
	for $index = 1 to UBound($lines) - 1
		local $colon = StringInStr($lines[$index], ":", $STR_CASESENSE)
		if $colon < 2 then
			ServerRespond($slot, "400 Bad Request", '{"error":"Invalid header"}')
			return
		endif
		local $key = StringLower(StringLeft($lines[$index], $colon - 1))
		if not StringRegExp($key, "^[a-z0-9-]+$") or MapExists($headers, $key) then
			ServerRespond($slot, "400 Bad Request", '{"error":"Invalid or duplicate header"}')
			return
		endif
		$headers[$key] = StringStripWS(StringTrimLeft($lines[$index], $colon), $STR_STRIP_ENDS)
	next
	if $server_secure = $ON and (not MapExists($headers, "host") or $headers["host"] <> StringTrimLeft($server_origin, StringLen($SERVER_SCHEME))) then
		ServerRespond($slot, "403 Forbidden", '{"error":"Invalid Host"}')
		return
	endif
	$server_request_app = false
	$server_request_token = ""
	if $request[1] = "/api/auth/request" or ($request[0] = "GET" and StringLeft($request[1], StringLen("/api/auth/status?")) = "/api/auth/status?") then
		ServerReadAuthRequest($slot, $request[0], $request[1], $headers, $end)
		return
	endif
	local $prefix = $server_prefix
	if $server_uses_tokens = $ON then
		local $bearer = StringRegExp($request[1], "\A/([0-9a-f]{32})/", $STR_REGEXPARRAYMATCH)
		if not IsArray($bearer) then
			ServerRespond($slot, "403 Forbidden", '{"error":"Invalid report token"}')
			return
		endif
		if $bearer[0] <> $server_token and not ServerIsAppToken($bearer[0]) then
			ServerRespond($slot, "403 Forbidden", '{"error":"Invalid report token"}')
			return
		endif
		$prefix = "/" & $bearer[0] & "/"
		$server_request_app = $bearer[0] <> $server_token
		$server_request_token = $bearer[0]
	elseif StringLeft($request[1], StringLen($prefix)) <> $prefix then
		ServerRespond($slot, "403 Forbidden", '{"error":"Invalid report token"}')
		return
	endif
	local $length = 0
	if MapExists($headers, "content-length") then
		if not StringRegExp($headers["content-length"], "^[0-9]{1,5}$") then
			ServerRespond($slot, "400 Bad Request", '{"error":"Invalid Content-Length"}')
			return
		endif
		$length = Number($headers["content-length"])
	endif
	local $body_start = $end + StringLen($SERVER_LINE & $SERVER_LINE)
	if MapExists($headers, "transfer-encoding") or $body_start - 1 + $length > $SERVER_MAX_REQUEST then
		ServerRespond($slot, "400 Bad Request", '{"error":"Unsupported request framing"}')
		return
	endif
	local $received = BinaryLen($server_clients[$slot][$SERVER_INPUT])
	if $received < $body_start - 1 + $length then return
	if $received <> $body_start - 1 + $length then
		ServerRespond($slot, "400 Bad Request", '{"error":"Unexpected request data"}')
		return
	endif
	local $route = StringTrimLeft($request[1], StringLen($prefix))
	local $resource = StringRegExpReplace($route, "\?.*$", "")
	if $request[0] = "OPTIONS" then
		if $server_secure = $ON then
			ServerRespond($slot, "403 Forbidden", '{"error":"Origin checking is enabled"}')
		elseif not StringRegExp($route, "\Aapi/(?:events|status(?:\?changes=1)?|editor|options(?:\?.*)?|beep|beep-parameter|beep-test|beep-test-pip|speech-test|speech-save|mail-challenge|apps|keep-alive|state|save|setting|rename|delete|mail|revoke|options-task|task(?:/[1-9][0-9]*)?)\z") then
			ServerRespond($slot, "404 Not Found", '{"error":"Unknown report action"}')
		elseif $length <> 0 then
			ServerRespond($slot, "400 Bad Request", '{"error":"OPTIONS body is unsupported"}')
		else
			ServerRespond($slot, "204 No Content", "")
		endif
		return
	endif
	if $request[0] = "GET" then
		if $length <> 0 then
			ServerRespond($slot, "400 Bad Request", '{"error":"GET body is unsupported"}')
		elseif $route = "api/editor" then
			ServerRespond($slot, "200 OK", ServerEditorData())
		elseif $route = "api/events" then
			ServerEventsOpen($slot)
		elseif $route = "api/status" or $route = "api/status?changes=1" then
			ServerRespond($slot, "200 OK", ServerStatus($route = "api/status?changes=1"))
		elseif StringRegExp($route, "^api/options(\?.*)?$") then
			local $options = ServerOptionsData($route)
			if @error then
				ServerRespond($slot, "400 Bad Request", '{"error":"Invalid options request"}')
			else
				ServerRespond($slot, "200 OK", $options)
			endif
		elseif StringRegExp($route, "^api/define-source/[1-9][0-9]*$") then
			if StringTrimLeft($route, StringLen("api/define-source/")) <> String($server_define_id) or $server_define_html = "" then
				ServerRespond($slot, "404 Not Found", '{"error":"The sample was replaced. Fetch it again."}')
			else
				ServerRespond($slot, "200 OK", $server_define_html, "text/plain; charset=utf-8")
			endif
		elseif $route = "api/mail-challenge" then
			ServerMailChallenge($slot)
		elseif $route = "api/apps" then
			ServerRespond($slot, "200 OK", ServerAppAccessData())
		elseif StringRegExp($route, "^api/task/[1-9][0-9]*$") then
			if StringTrimLeft($route, StringLen("api/task/")) = String($server_task_id) and $server_task_state <> "" then
				ServerRespond($slot, "200 OK", ServerTaskStatus())
			else
				ServerRespond($slot, "404 Not Found", '{"error":"Task result is unavailable"}')
			endif
		elseif MapExists($server_files, $resource) then
			local $mime = "text/html; charset=utf-8"
			if StringRight($resource, 4) = ".css" then $mime = "text/css; charset=utf-8"
			if StringRight($resource, 3) = ".js" then $mime = "text/javascript; charset=utf-8"
			if StringRight($resource, 4) = ".ico" then $mime = "image/x-icon"
			ServerServeFile($slot, $server_files[$resource], $mime)
		else
			ServerRespond($slot, "404 Not Found", '{"error":"Unknown report resource"}')
		endif
		return
	endif
	if $server_secure = $ON and not $server_request_app and (not MapExists($headers, "origin") or $headers["origin"] <> $server_origin) then
		ServerRespond($slot, "403 Forbidden", '{"error":"Invalid Origin"}')
		return
	endif
	if not MapExists($headers, "content-length") then
		ServerRespond($slot, "411 Length Required", '{"error":"Content-Length required"}')
		return
	endif
	local $body = BinaryToString(BinaryMid($server_clients[$slot][$SERVER_INPUT], $body_start, $length), $SB_UTF8)
	ServerDispatch($slot, $route, $body)
endfunc


; Routes authenticated browser actions to their explicit implementations.
; Takes a client index, token-relative route and UTF-8 body. Reads/writes the
; server timeout globals; returns no value and prepares a JSON response.
; Timeout selection accepts minutes 1, 2, 5, 10, 15, 30, 60 or 0 (until exit).
; api/task and api/options-task accept one nonempty Task up to 4096 UTF-8
; bytes and return 202
; with its id/state before execution. A pending/running Task returns 409;
; invalid text returns 400. Unknown routes return 404. Task text and the latest
; result remain in memory. State requests save through the existing control
; functions; deletion uses those same registered targets and requires the
; current server generation. Task saves compare original text before saving.
; Ordinary Task text uses the existing test execution path.
func ServerDispatch($slot, $route, $body)
	if $route = "api/save" or $route = "api/setting" or $route = "api/delete" or $route = "api/hotkey" or $route = "api/rename" then
		local $generation = StringRegExp($body, "\A([^|]+)\|", $STR_REGEXPARRAYMATCH)
		if not IsArray($generation) then
			ServerLog("Rejected " & $route & ": invalid report action.", 2)
			ServerRespond($slot, "400 Bad Request", '{"error":"Invalid report action"}')
			return
		endif
		if $generation[0] <> $server_generation then
			ServerLog("Rejected " & $route & ": stale generation.", 2)
			ServerRespond($slot, "409 Conflict", '{"error":"KeyBind restarted. Refresh this report before saving."}')
			return
		endif
	endif
	switch $route
		case "api/keep-alive"
			if $server_always_on = $ON and $body <> "0" then
				ServerRespond($slot, "400 Bad Request", '{"error":"Always on requires keep-alive on. Disable Always on in Options first."}')
				return
			endif
			if not ServerSetKeepAlive($body = "0" ? "on" : $body & "m") then
				ServerLog("Rejected keep-alive change: invalid interval.", 2)
				ServerRespond($slot, "400 Bad Request", '{"error":"Invalid keep-alive interval"}')
				return
			endif
			ServerRespond($slot, "200 OK", ServerStatus())
			ServerLog("KeyBind server keep-alive set to " & ($body = "0" ? "on" : $body & "m") & ".", 2)
		case "api/pick-path"
			local $path_pick_parts = StringRegExp($body, "\A([a-z_]+)\|([^|\r\n\x00]*)\z", $STR_REGEXPARRAYMATCH)
			if not IsArray($path_pick_parts) or BinaryLen(StringToBinary($body, $SB_UTF8)) > $SERVER_MAX_TASK_BYTES then
				ServerRespond($slot, "400 Bad Request", '{"error":"Invalid path picker request"}')
				return
			endif
			if _ArraySearch($path_keys, $path_pick_parts[0]) < 0 or $path_pick_parts[0] = "date_format" then
				ServerRespond($slot, "400 Bad Request", '{"error":"This setting has no path picker"}')
				return
			endif
			local $path_pick_request[3] = [2, $path_pick_parts[0], $path_pick_parts[1]]
			local $path_pick_action[2] = ["ChoosePathPick", $path_pick_request]
			ServerQueueTask($slot, $path_pick_action)
		case "api/beep", "api/beep-parameter", "api/beep-test", "api/beep-test-pip"
			if BinaryLen(StringToBinary($body, $SB_UTF8)) > $SERVER_MAX_TASK_BYTES or StringRegExp($body, "[\x00-\x20\x7F]") then
				ServerRespond($slot, "400 Bad Request", '{"error":"Beep parameters must contain no whitespace and fit within 4096 UTF-8 bytes"}')
				return
			endif
			local $beep_parameters = $body
			if $route = "api/beep-parameter" then
				local $beep_change = StringRegExp($body, "\A(freq|dur|vol|wave|pan|adsr|phase|duty)\|([01])\|([^|]*)\|([\s\S]*)\z", $STR_REGEXPARRAYMATCH)
				if not IsArray($beep_change) then
					ServerRespond($slot, "400 Bad Request", '{"error":"Invalid Beep parameter edit"}')
					return
				endif
				$beep_parameters = SetBeepParameter($beep_change[3], $beep_change[0], $beep_change[2], $beep_change[1] = "1")
			endif
			$beep_parameters = NormalizeBeepParameters($beep_parameters)
			local $beep_note = ParseToneNote($beep_parameters, "Beep", true)
			local $beep_valid = not @error
			if $route = "api/beep-test" or $route = "api/beep-test-pip" then
				if not $beep_valid then
					ServerRespond($slot, "400 Bad Request", '{"error":"Invalid Beep parameters"}')
					return
				endif
				local $beep_arguments[4] = [3, $beep_parameters, $route <> "api/beep-test", $route = "api/beep-test-pip"]
				local $beep_action[2] = ["ServerPreviewBeep", $beep_arguments]
				ServerQueueTask($slot, $beep_action)
				return
			endif
			local $beep_json = '{"text":' & UsageJsonText($beep_parameters) & ',"valid":' & ($beep_valid ? "true" : "false") & ',"note":['
			if $beep_valid then
				for $beep_index = 0 to UBound($beep_note)-1
					$beep_json &= ($beep_index ? "," : "") & UsageJsonText($beep_note[$beep_index])
				next
			endif
			ServerRespond($slot, "200 OK", $beep_json & ']}')
		case "api/speech-save"
			local $speech_save = StringRegExp($body, "\A(hiit_default_speech_(?:get_ready|work|rest))\|([\s\S]*)\z", $STR_REGEXPARRAYMATCH)
			if BinaryLen(StringToBinary($body, $SB_UTF8)) > $SERVER_MAX_TASK_BYTES or not IsArray($speech_save) then
				ServerRespond($slot, "400 Bad Request", '{"error":"Invalid speech parameter save"}')
				return
			endif
			if not SaveNotificationSound($speech_save[0], $speech_save[1]) then
				ServerRespond($slot, "400 Bad Request", '{"error":"Speech parameters could not be saved"}')
				return
			endif
			ServerRespond($slot, "200 OK", '{"saved":true}')
		case "api/speech-test"
			if BinaryLen(StringToBinary($body, $SB_UTF8)) > $SERVER_MAX_TASK_BYTES or not IsArray(SpeechParameterParts($body)) then
				ServerRespond($slot, "400 Bad Request", '{"error":"Enter only Speak parameters, at most five parts and 4096 UTF-8 bytes"}')
				return
			endif
			local $speech_arguments[2] = [1, $body]
			local $speech_action[2] = ["ServerPreviewSpeech", $speech_arguments]
			ServerQueueTask($slot, $speech_action)
		case "api/define-fetch", "api/define-markers"
			ServerDefineRequest($slot, $route, $body)
		case "api/mail"
			ServerMailSave($slot, $body)
		case "api/revoke"
			ServerAppRevoke($slot, $body)
		case "api/task", "api/options-task"
			if StringRegExp($body, "(?i)KeyBind\(\s*(?:smtp_server|mail_user|mail_pass|from_name|from_address|to_address)\b") then
				ServerLog("Rejected report task: mail secret over task route.", 2)
				ServerRespond($slot, "400 Bad Request", '{"error":"Mail secrets are saved through the Options page mail form, not the task route."}')
				return
			endif
			if StringStripWS($body, $STR_STRIP_ENDS) = "" or StringInStr($body, Chr(0), $STR_CASESENSE) or _
				BinaryLen(StringToBinary($body, $SB_UTF8)) > $SERVER_MAX_TASK_BYTES then
				ServerRespond($slot, "400 Bad Request", '{"error":"Enter a Task of at most 4096 UTF-8 bytes"}')
				return
			endif
			ServerQueueTask($slot, $body, $route = "api/options-task")
		case "api/save"
			local $frame = StringRegExp($body, "\A([^|]+)\|([1-9][0-9]*)\|([0-9]+)\|", $STR_REGEXPARRAYMATCH)
			if not IsArray($frame) then
				ServerRespond($slot, "400 Bad Request", '{"error":"Invalid Task save request"}')
				return
			endif
			local $payload = StringTrimLeft($body, StringLen($frame[0])+StringLen($frame[1])+StringLen($frame[2])+3), $original_length = Number($frame[2])
			local $save[3] = [$frame[1], StringLeft($payload, $original_length), StringTrimLeft($payload, $original_length)]
			if $original_length > StringLen($payload) or StringStripWS($save[2], $STR_STRIP_ENDS) = "" or _
				StringRegExp($payload, "[\x00\r\n]") or BinaryLen(StringToBinary($save[2], $SB_UTF8)) > $SERVER_MAX_TASK_BYTES then
				ServerRespond($slot, "400 Bad Request", '{"error":"Enter a single-line Task of at most 4096 UTF-8 bytes"}')
				return
			endif
			if BinaryLen(StringToBinary($body, $SB_UTF8)) > $SERVER_MAX_SAVE_BYTES then
				ServerRespond($slot, "413 Content Too Large", '{"error":"Task save request is too large"}')
				return
			endif
			local $save_action[2] = ["ServerSaveTask", $save]
			ServerQueueTask($slot, $save_action)
		case "api/setting"
			local $setting = StringRegExp($body, "\A([^|]+)\|([1-9][0-9]*)\|(always|exact|case_sensitive|grace)\|([^|\r\n\x00]*)\z", $STR_REGEXPARRAYMATCH)
			if not IsArray($setting) then
				ServerRespond($slot, "400 Bad Request", '{"error":"Invalid setting request"}')
				return
			endif
			if not MapExists($server_controls, $setting[1]) then
				ServerRespond($slot, "404 Not Found", '{"error":"Report item is unavailable; refresh the report"}')
				return
			endif
			local $setting_control = $server_controls[$setting[1]], $setting_parts = $setting_control[1], $setting_value = $setting[3]
			if $setting_control[0] <> "TriggerControl" then
				ServerRespond($slot, "400 Bad Request", '{"error":"This item has no editable Trigger settings"}')
				return
			endif
			if $setting[2] = "grace" then
				if $setting_value <> "" and not StringRegExp($setting_value, "(?i)^\d+[smhd]?$") then
					ServerRespond($slot, "400 Bad Request", '{"error":"Grace period: use a whole number with optional s, m, h or d; empty or 0 removes it"}')
					return
				endif
			else
				if not StringRegExp($setting_value, "^[01]$") then
					ServerRespond($slot, "400 Bad Request", '{"error":"Choose Yes or No"}')
					return
				endif
				$setting_value = $setting_value = "1" ? "true" : "false"
			endif
			$setting_parts[1] = "edit"
			$setting_parts[0] += 1
			redim $setting_parts[$setting_parts[0]+1]
			$setting_parts[$setting_parts[0]] = $setting[2] & "=" & $setting_value
		local $setting_action[2] = [$setting_control[0], $setting_parts]
		ServerQueueTask($slot, $setting_action)
		case "api/sentinel"
			local $sentinel_id = "", $sentinel_field = "", $sentinel_value = "", $sentinel_group = ""
			local $sentinel_match = StringRegExp($body, "\A([^|]+)\|([1-9][0-9]*)\|(target|mask|ignore)\|([\s\S]*)", $STR_REGEXPARRAYMATCH)
			if IsArray($sentinel_match) then
				$sentinel_id = $sentinel_match[1]
				$sentinel_field = $sentinel_match[2]
				$sentinel_value = $sentinel_match[3]
			else
				$sentinel_match = StringRegExp($body, "\A([^|]+)\|([1-9][0-9]*)\|extensions\|([^|\r\n\x00]+)\|([\s\S]*)", $STR_REGEXPARRAYMATCH)
				if not IsArray($sentinel_match) then
					ServerRespond($slot, "400 Bad Request", '{"error":"Invalid sentinel setting request"}')
					return
				endif
				$sentinel_id = $sentinel_match[1]
				$sentinel_field = "extensions"
				$sentinel_group = $sentinel_match[2]
				$sentinel_value = $sentinel_match[3]
			endif
			if not MapExists($server_controls, $sentinel_id) then
				ServerRespond($slot, "404 Not Found", '{"error":"Report item is unavailable; regenerate the report"}')
				return
			endif
			local $sentinel_control = $server_controls[$sentinel_id]
			if $sentinel_control[0] <> "SentinelControl" then
				ServerRespond($slot, "400 Bad Request", '{"error":"This item has no editable Sentinel settings"}')
				return
			endif
			if StringRegExp($sentinel_value, "[\x00\r\n]") or BinaryLen(StringToBinary($sentinel_value, $SB_UTF8)) > $SERVER_MAX_SAVE_BYTES then
				ServerRespond($slot, "413 Content Too Large", '{"error":"Sentinel setting text is too long"}')
				return
			endif
			local $sentinel_parts = $sentinel_control[1]
			local $sentinel_name = $sentinel_parts[2]
			if $sentinel_field = "extensions" then
				$sentinel_parts[1] = "editgroup"
				$sentinel_parts[0] += 1
				redim $sentinel_parts[$sentinel_parts[0]+1]
				$sentinel_parts[$sentinel_parts[0]] = "group=" & $sentinel_group
				$sentinel_parts[0] += 1
				redim $sentinel_parts[$sentinel_parts[0]+1]
				$sentinel_parts[$sentinel_parts[0]] = "extensions=" & $sentinel_value
			else
				if $sentinel_field = "target" then
					local $sentinel_kind = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($sentinel_name, "kind"), $SENTINEL_KIND_FOLDER)
					$sentinel_field = $sentinel_kind = $SENTINEL_KIND_FILE ? "file" : "folder"
				endif
				$sentinel_parts[1] = "edit"
				$sentinel_parts[0] += 1
				redim $sentinel_parts[$sentinel_parts[0]+1]
				$sentinel_parts[$sentinel_parts[0]] = $sentinel_field & "=" & $sentinel_value
			endif
			local $sentinel_action[2] = ["SentinelControl", $sentinel_parts]
			ServerQueueTask($slot, $sentinel_action)
		case "api/schedule"
			local $schedule_match = StringRegExp($body, "\A([^|]+)\|([1-9][0-9]*)\|(time|date)\|([\s\S]*)", $STR_REGEXPARRAYMATCH)
			if not IsArray($schedule_match) then
				ServerRespond($slot, "400 Bad Request", '{"error":"Invalid schedule setting request"}')
				return
			endif
			if not MapExists($server_controls, $schedule_match[1]) then
				ServerRespond($slot, "404 Not Found", '{"error":"Report item is unavailable; regenerate the report"}')
				return
			endif
			local $schedule_control = $server_controls[$schedule_match[1]]
			if $schedule_control[0] <> "ScheduleControl" then
				ServerRespond($slot, "400 Bad Request", '{"error":"This item has no editable schedule settings"}')
				return
			endif
			local $schedule_value = $schedule_match[3]
			if StringRegExp($schedule_value, "[\x00\r\n]") or BinaryLen(StringToBinary($schedule_value, $SB_UTF8)) > $SERVER_MAX_SAVE_BYTES then
				ServerRespond($slot, "413 Content Too Large", '{"error":"Schedule setting text is too long"}')
				return
			endif
			if $schedule_match[2] = "time" and not StringRegExp($schedule_value, "(?i)\A(?:0?[1-9]|1[0-2]):[0-5][0-9](?:am|pm)\z") then
				ServerRespond($slot, "400 Bad Request", '{"error":"Enter a time like 9:00am"}')
				return
			endif
			if $schedule_match[2] = "date" and (not StringRegExp($schedule_value, "\A\d{4}/\d{1,2}/\d{1,2}\z") or not _DateIsValid($schedule_value)) then
				ServerRespond($slot, "400 Bad Request", '{"error":"Enter a valid date like 2026/10/25"}')
				return
			endif
			local $schedule_parts = $schedule_control[1]
			$schedule_parts[1] = "edit"
			$schedule_parts[0] += 1
			redim $schedule_parts[$schedule_parts[0]+1]
			$schedule_parts[$schedule_parts[0]] = $schedule_match[2] & "=" & $schedule_value
			local $schedule_action[2] = ["ScheduleControl", $schedule_parts]
			ServerQueueTask($slot, $schedule_action)
		case "api/browse"
			local $browse_request = StringRegExp($body, "\A([^|]+)\|([1-9][0-9]*)\z", $STR_REGEXPARRAYMATCH)
			if not IsArray($browse_request) then
				ServerRespond($slot, "400 Bad Request", '{"error":"Invalid browse request"}')
				return
			endif
			if not MapExists($server_controls, $browse_request[1]) then
				ServerRespond($slot, "404 Not Found", '{"error":"Report item is unavailable; regenerate the report"}')
				return
			endif
			local $browse_control = $server_controls[$browse_request[1]]
			if $browse_control[0] <> "SentinelControl" then
				ServerRespond($slot, "400 Bad Request", '{"error":"This item has no browsable target"}')
				return
			endif
			local $browse_parts = $browse_control[1]
			local $browse_action[2] = ["ServerBrowseTarget", $browse_parts[2]]
			ServerQueueTask($slot, $browse_action)
		case "api/link"
			local $link_request = StringRegExp($body, "\A([^|]+)\|([1-9][0-9]*)(?:\|([^|\r\n\x00]*))?\z", $STR_REGEXPARRAYMATCH)
			if not IsArray($link_request) then
				ServerRespond($slot, "400 Bad Request", '{"error":"Invalid link request"}')
				return
			endif
			if not MapExists($server_controls, $link_request[1]) then
				ServerRespond($slot, "404 Not Found", '{"error":"Report item is unavailable; regenerate the report"}')
				return
			endif
			local $link_control = $server_controls[$link_request[1]], $link_parts = $link_control[1]
			local $link_with = ""
			if UBound($link_request) > 2 then $link_with = StringStripWS($link_request[2], $STR_STRIP_ENDS)
			if $link_control[0] <> "SentinelControl" then
				ServerRespond($slot, "400 Bad Request", '{"error":"This item cannot be unlinked"}')
				return
			endif
			if $link_with <> "" then
				$link_parts[1] = "link"
				$link_parts[0] += 1
				redim $link_parts[$link_parts[0]+1]
				$link_parts[$link_parts[0]] = "with=" & $link_with
			else
				$link_parts[1] = "unlink"
			endif
			local $link_action[2] = ["SentinelControl", $link_parts]
			ServerQueueTask($slot, $link_action)
		case "api/hotkey"
			local $edit_request = StringRegExp($body, "\A([^|]+)\|([1-9][0-9]*)\|([0-9]+)\|", $STR_REGEXPARRAYMATCH)
			if not IsArray($edit_request) then
				ServerRespond($slot, "400 Bad Request", '{"error":"Invalid HotKey edit request"}')
				return
			endif
			local $new_hotkey = StringTrimLeft($body, StringLen($edit_request[0]) + StringLen($edit_request[1]) + StringLen($edit_request[2]) + 3)
			if Number($edit_request[2]) <> StringLen($new_hotkey) or $new_hotkey = "" or StringRegExp($new_hotkey, "[\x00\r\n]") then
				ServerRespond($slot, "400 Bad Request", '{"error":"Send a single-line HotKey"}')
				return
			endif
			if BinaryLen(StringToBinary($new_hotkey, $SB_UTF8)) > $SERVER_MAX_HOTKEY_BYTES then
				ServerRespond($slot, "413 Content Too Large", '{"error":"HotKey text is too long"}')
				return
			endif
			if not MapExists($server_controls, $edit_request[1]) then
				ServerRespond($slot, "404 Not Found", '{"error":"Report item is unavailable; refresh the report"}')
				return
			endif
			local $hotkey_control = $server_controls[$edit_request[1]], $hotkey_parts = $hotkey_control[1]
			if $hotkey_control[0] <> "HotKeyControl" then
				ServerRespond($slot, "400 Bad Request", '{"error":"This item is not an editable HotKey"}')
				return
			endif
			$hotkey_parts[1] = "edit"
			$hotkey_parts[0] += 1
			redim $hotkey_parts[$hotkey_parts[0]+1]
			$hotkey_parts[$hotkey_parts[0]] = "hotkey=" & $new_hotkey
			local $hotkey_action[2] = [$hotkey_control[0], $hotkey_parts]
			ServerQueueTask($slot, $hotkey_action)
		case "api/rename"
			local $rename_request = StringRegExp($body, "\A([^|]+)\|([1-9][0-9]*)\|([^|=\[\]\r\n\x00]+)\z", $STR_REGEXPARRAYMATCH)
			if not IsArray($rename_request) then
				ServerRespond($slot, "400 Bad Request", '{"error":"Enter a valid single-line name."}')
				return
			endif
			if not MapExists($server_controls, $rename_request[1]) then
				ServerRespond($slot, "404 Not Found", '{"error":"Report item is unavailable; refresh the report"}')
				return
			endif
			local $rename_args[3] = [2, $rename_request[1], $rename_request[2]], $rename_action[2] = ["ServerRenameReportItem", $rename_args]
			ServerQueueTask($slot, $rename_action)
		case "api/delete"
			local $delete_request = StringRegExp($body, "\A([^|]+)\|([1-9][0-9]*)\z", $STR_REGEXPARRAYMATCH)
			if not IsArray($delete_request) then
				ServerRespond($slot, "400 Bad Request", '{"error":"Invalid delete request"}')
				return
			endif
			if not MapExists($server_controls, $delete_request[1]) then
				ServerRespond($slot, "404 Not Found", '{"error":"Report item is unavailable; refresh the report"}')
				return
			endif
			local $delete_control = $server_controls[$delete_request[1]], $delete_parts = $delete_control[1]
			$delete_parts[1] = "delete"
			local $delete_action[2] = [$delete_control[0], $delete_parts]
			ServerQueueTask($slot, $delete_action)
		case "api/state"
			local $request = StringRegExp($body, "\A([1-9][0-9]*)\|(0|1)\z", $STR_REGEXPARRAYMATCH)
			if not IsArray($request) then
				ServerRespond($slot, "400 Bad Request", '{"error":"Invalid state request"}')
				return
			endif
			if not MapExists($server_controls, $request[0]) then
				ServerRespond($slot, "404 Not Found", '{"error":"Report item is unavailable; regenerate the report"}')
				return
			endif
			local $control = $server_controls[$request[0]], $parts = $control[1]
			$parts[1] = $request[1] = "1" ? "enable" : "disable"
			local $action[2] = [$control[0], $parts]
			ServerQueueTask($slot, $action)
		case else
			ServerLog("Unknown report action: " & $route & ".", 2)
			ServerRespond($slot, "404 Not Found", '{"error":"Unknown report action"}')
	endswitch
endfunc


; Tests Beep parameters using the volume belonging to the selected group.
; Takes [count=3, raw parameters, independent HIIT Boolean, pip Boolean] from
; ServerDispatch(). Reads keybind_volume for CountDown; HIIT uses 100 percent
; of the Beep parameter volume, independent of the KeyBind sound preferences.
; Returns DoBeep()'s playback handle, or false with @error -1 for invalid
; parameters. The acknowledged server queue calls this once per Test click.
; Plays audio without expanding Tasks or tokens and writes no settings.
func ServerPreviewBeep($request)
	local $parameters = $request[1]
	if $request[3] then return SystemBeep($parameters, true)
	return DoBeep($parameters, true, $request[2] ? 100 : $keybind_volume)
endfunc


; Tests raw Speak arguments without admitting Task execution.
; Takes [count=1, raw parameters] from ServerDispatch(). Reads speech defaults
; through SpeakText(). Returns the speech result, or false for invalid raw
; parameters. The acknowledged server queue calls once per Test click; no
; preference is written and no command wrapper or Task parser is invoked.
func ServerPreviewSpeech($request)
	return PlaySpeechParameters($request[1])
endfunc


; Serializes browser actions behind KeyBind's normal foreground work.
; Takes a client slot, Task text or a registered control request, and an
; optional Options-page origin flag. The flag selects a trigger prefix that
; suppresses *Control() notices without changing commands_notify.
; Reads/writes the Task globals and returns no value. An existing queued,
; ready or running action receives HTTP 409. Otherwise HTTP 202 precedes
; execution; closing its acknowledgement makes the action ready. Both Task
; testing, Task saves and saved-state buttons share one queue/result slot.
func ServerQueueTask($slot, $task, $from_options=false)
	if StringRegExp($server_task_state, $SERVER_ACTIVE_TASK_PATTERN) then
		ServerLog("Rejected report action: another action is pending.", 2)
		ServerRespond($slot, "409 Conflict", '{"error":"A report action is already pending or running"}')
		return
	endif
	$server_task_id += 1
	$server_task_state = "queued"
	$server_task_text = $task
	$server_task_from_options = $from_options
	$server_task_result = ""
	$server_task_slot = $slot
	$server_timer = TimerInit()
	$server_event_status_pending = true
	ServerLog("Report Task " & $server_task_id & " queued.", 2)
	local $task_tag = "Report Task " & $server_task_id
	if $server_debug_level >= 5 then ServerLog($task_tag & ": " & ServerTaskDescription($task) & ".", 5)
	if $server_debug_level >= 9 then ServerLog($task_tag & " sent: " & ServerTaskDescription($task, true) & ".", 9)
	if $server_debug_level >= 10 then ServerLog($task_tag & " detail: " & ServerTaskDetail($task) & ".", 10)
	ServerRespond($slot, "202 Accepted", ServerTaskStatus())
endfunc


; Executes acknowledged Task text or a registered saved-state change.
; Reads Task/server globals, task_hooks_depth, handling_hotkey and current
; trigger. Returns no value. CheckStuff() calls this after normal event work;
; execution starts only after the HTTP acknowledgement closes and no other
; Task is executing. RunTaskValue() supplies the normal command processing
; through KeyBindAction(), without run-history recording. Control arrays call their registered
; function with counted arguments, retaining its value and error codes.
; Options-page Tasks use SERVER_OPTIONS_TRIGGER_PREFIX so *Control()
; notifiers stay silent, including when a Wait() continuation retains its
; trigger. Restores the previous trigger/task.
; Retains one bounded result in memory, including exact error codes and value
; type. Wait() continuations remain in KeyBind and are reported as waiting;
; this result describes the initial call, not completion of that continuation.
func ServerRunTask()
	if $server_task_state <> "ready" or $task_hooks_depth or $handling_hotkey then return
	$server_task_state = "running"
	local $task = $server_task_text
	$server_task_text = ""
	local $previous_trigger = $current_trigger, $previous_task = $current_task
	local $trigger = ($server_task_from_options ? $SERVER_OPTIONS_TRIGGER_PREFIX : "Server_") & $server_task_id
	local $run_timer = TimerInit()
	if $server_debug_level >= 10 then ServerLog("Report Task " & $server_task_id & " running: trigger=" & $trigger & _
		" hooks=" & $task_hooks_depth & " hotkey=" & $handling_hotkey & ".", 10)
	local $execution[], $waiting = false
	local $message = ""
	if IsArray($task) then
		local $arguments = $task[1]
		local $returned = Call($task[0], $arguments), $error = @error, $extended = @extended
		$execution["started"] = true
		$execution["value"] = $returned
		$execution["error"] = $error
		$execution["extended"] = $extended
	else
		$execution = RunTaskValue($task, $trigger, true)
		$waiting = TriggerInCommandQueues($trigger)
	endif
	$current_trigger = $previous_trigger
	$current_task = $previous_task
	local $value = $execution["value"]
	local $text = String($value)
	if IsArray($value) or IsMap($value) then $text = "[" & VarGetType($value) & "]"
	local $truncated = StringLen($text) > $SERVER_MAX_RESULT
	if $truncated then $text = StringLeft($text, $SERVER_MAX_RESULT)
	$server_task_state = $waiting ? "waiting" : "returned"
	if not $execution["started"] then $server_task_state = "skipped"
	$server_task_result = ',"error":' & $execution["error"] & ',"extended":' & $execution["extended"] & _
		',"type":' & UsageJsonText(VarGetType($value)) & ',"value":' & UsageJsonText($text) & ',"truncated":' & ($truncated ? "true" : "false")
	if IsArray($task) then
		if $task[0] = "ServerDefineFetch" then
			if $execution["error"] = 0 then
				$server_task_result &= ',"sample":' & $server_define_id
			else
				$server_task_result &= ',"message":"KeyBind could not fetch the sample page."'
			endif
		elseif $task[0] = "ServerRenameReportItem" then
			if $execution["error"] = 0 and IsBool($value) and $value then
				$server_task_result &= ',"updated":true'
			else
				$server_task_result &= ',"message":"KeyBind could not rename this item. Check for a duplicate or invalid name, or refresh the report."'
			endif
		elseif $task[0] = "ServerBrowseTarget" then
			$server_task_result &= ',"browsed":true'
		elseif $execution["error"] = 0 and IsBool($value) and $value then
			if $task[0] = "ServerSaveTask" then
				$server_task_result &= ',"saved":true'
			elseif $arguments[1] = "delete" then
				$server_task_result &= ',"deleted":true'
			elseif $task[0] = "HotKeyControl" and $arguments[1] = "edit" then
				local $edit_key = StripDisabledMarker($arguments[2]), $edit_scope = ""
				for $edit_field = 3 to $arguments[0]
					if StringLeft($arguments[$edit_field], 7) = "hotkey=" then $edit_key = StringTrimLeft($arguments[$edit_field], 7)
					if StringLeft($arguments[$edit_field], 6) = "scope=" then $edit_scope = StringTrimLeft($arguments[$edit_field], 6)
				next
				local $stored_key = NormaliseHotKeyModifiers(BraceHotKeyActivator(StripDisabledMarker($edit_key)))
				if TriggerDisabled($arguments[2]) then $stored_key = AddDisabledMarker($stored_key)
				local $edit_kind = "Keyboard"
				if IsWheelTrigger(StripDisabledMarker($stored_key)) then $edit_kind = "Wheel"
				if IsClickTrigger(StripDisabledMarker($stored_key)) then $edit_kind = "Mouse"
				$server_task_result &= ',"updated":true,"raw":' & UsageJsonText($stored_key) & ',"scope":' & UsageJsonText($edit_scope) & _
					',"heading":' & UsageJsonText(FriendlyHotKey($stored_key)) & ',"kind":' & UsageJsonText($edit_kind)
			elseif $task[0] = "TriggerControl" and $arguments[1] = "edit" then
				local $setting_field = StringLeft($arguments[$arguments[0]], StringInStr($arguments[$arguments[0]], "=")-1)
				local $read_parts = $arguments
				$read_parts[1] = "get"
				$read_parts[$read_parts[0]] = "field=" & $setting_field
				local $setting_value = Call($task[0], $read_parts), $read_error = @error
				$read_parts[$read_parts[0]] = "field=raw"
				local $raw = Call($task[0], $read_parts)
				if $read_error or @error then
					$server_task_result &= ',"updated":false,"message":"The saved setting could not be verified. Refresh the report."'
				else
					$server_task_result &= ',"updated":true,"setting_value":' & UsageJsonText(String($setting_value)) & ',"raw":' & UsageJsonText($raw)
				endif
			elseif $task[0] = "SentinelControl" and ($arguments[1] = "unlink" or $arguments[1] = "link") then
				$server_task_result &= ',"updated":true'
			elseif $task[0] = "ScheduleControl" and $arguments[1] = "edit" then
				local $schedule_last = $arguments[$arguments[0]]
				local $schedule_field = StringLeft($schedule_last, StringInStr($schedule_last, "=")-1)
				if $schedule_field <> "time" and $schedule_field <> "date" then
					$server_task_result &= ',"updated":true'
				else
					local $schedule_get[4] = [3, "get", $arguments[2], "field=" & $schedule_field]
					local $schedule_value = Call("ScheduleControl", $schedule_get), $schedule_error = @error
					if $schedule_error then
						$server_task_result &= ',"updated":false,"message":"The saved setting could not be verified. Refresh the report."'
					else
						$server_task_result &= ',"updated":true,"setting_value":' & UsageJsonText(String($schedule_value))
					endif
				endif
		elseif $execution["error"] = 0 and $task[0] = "SentinelControl" and ($arguments[1] = "edit" or $arguments[1] = "editgroup") then
				local $sentinel_get[4] = [3, "get", $arguments[2], ""]
				if $arguments[1] = "editgroup" then
					local $sentinel_reread_group = ""
					for $sentinel_index = 3 to $arguments[0]
						if StringLeft($arguments[$sentinel_index], 6) = "group=" then $sentinel_reread_group = StringTrimLeft($arguments[$sentinel_index], 6)
					next
					$sentinel_get[0] = 4
					redim $sentinel_get[5]
					$sentinel_get[3] = "group=" & $sentinel_reread_group
					$sentinel_get[4] = "field=extensions"
				else
					local $sentinel_last = $arguments[$arguments[0]]
					$sentinel_get[3] = "field=" & StringLeft($sentinel_last, StringInStr($sentinel_last, "=")-1)
				endif
				local $sentinel_value = Call("SentinelControl", $sentinel_get), $sentinel_error = @error
				if $sentinel_error then
					$server_task_result &= ',"updated":false,"message":"The saved setting could not be verified. Refresh the report."'
				else
					$server_task_result &= ',"updated":true,"setting_value":' & UsageJsonText(String($sentinel_value))
				endif
			else
				if $execution["error"] = 0 then $server_task_result &= ',"enabled":' & ($arguments[1] = "enable" ? "true" : "false")
			endif
		else
			$message = $task[0] = "ServerSaveTask" ? "KeyBind rejected the Task save. Check the item and try again." : "KeyBind rejected the state change. Refresh this report to check the current definition."
			if $arguments[1] = "delete" then $message = "KeyBind rejected the deletion. Refresh this report to check the current definition."
			if $task[0] = "ScheduleControl" then $message = "KeyBind rejected the schedule change. Check the time or date and try again."
			switch $execution["error"]
				case 1
					$message = "The saved definition is invalid or incomplete. Check this item in the Config Editor before enabling it."
					if IsArray($task) and $task[0] = "SentinelControl" and $sentinel_rejected_field <> "" then
						switch $sentinel_rejected_field
							case "folder"
								$message = "Invalid directory."
							case "file"
								$message = "Invalid file."
							case "mask"
								$message = "Invalid mask."
							case "extensions"
								$message = "Invalid extensions."
							case "rate"
								$message = "Invalid rate."
							case "name"
								$message = "Invalid name."
						endswitch
					endif
				case 2
					$message = "This item is missing, ambiguous or has a duplicate definition. Refresh the report and check it in the Config Editor."
				case 3
					switch $task[0]
						case "HotKeyControl"
						local $scope = Map(StringTrimLeft($arguments[3], StringLen("scope=")))
						local $bare = StripDisabledMarker($arguments[2])
						for $conflict_field = 4 to $arguments[0]
							if StringLeft($arguments[$conflict_field], 7) = "hotkey=" then $bare = StripDisabledMarker(StringTrimLeft($arguments[$conflict_field], 7))
						next
						local $conflict = GetHotKeyConflict($bare, $scope, AddDisabledMarker($bare), false, $scope)
						local $reserved = GetWindowsReservedWarning($bare)
							$message = "This HotKey conflicts with another enabled binding or a Windows shortcut."
							if IsArray($conflict) then $message = "Conflicts with " & $conflict[0] & ": " & $conflict[1] & ". Disable or change that binding first."
							if not IsArray($conflict) and $reserved <> "" then $message = "Windows reserves this HotKey for: " & $reserved & ". Choose a different HotKey."
						case "SentinelControl"
							$message = "Another enabled Folder Sentinel already monitors this folder. Disable that Sentinel or choose a different folder."
						case "TriggerControl"
							$message = "The friendly name maps to a different window definition. Check its title mapping in the Config Editor."
					endswitch
				case 4
					$message = "KeyBind could not save the configuration file. Check that the file is writable, then try again."
				case $SERVER_SAVE_CONFLICT
					$message = "The saved Task changed after this report was loaded. Copy your edits, refresh the report and try again."
				case 5
					if $task[0] = "HotKeyControl" then $message = "Windows refused to register this HotKey. Another application may have registered it. Choose another HotKey or release it there first."
			endswitch
			$server_task_result &= ',"message":' & UsageJsonText($message)
		endif
	endif
	ServerLog("Report Task " & $server_task_id & " " & $server_task_state & ".", 2)
	if $server_debug_level >= 5 then
		local $task_tag = "Report Task " & $server_task_id
		local $task_outcome = $server_task_state = "skipped" ? "skipped" : ($execution["error"] = 0 ? "success" : "failed")
		local $task_result_line = $task_tag & " " & $server_task_state & ": " & $task_outcome & _
			" (error " & $execution["error"] & ", extended " & $execution["extended"] & ") " & VarGetType($value) & "=" & ServerLogText($text, 200)
		if $task_outcome = "failed" and $message <> "" then $task_result_line &= ": " & $message
		ServerLog($task_result_line & ".", 5)
	endif
	if $server_debug_level >= 9 then ServerLog($task_tag & " result: state=" & $server_task_state & " " & ServerLogText($server_task_result, 0) & ".", 9)
	if $server_debug_level >= 10 then ServerLog($task_tag & " full: run_ms=" & Int(TimerDiff($run_timer)) & _
		" value=" & ServerLogText((IsArray($value) or IsMap($value)) ? "[" & VarGetType($value) & "]" : String($value), 0) & ".", 10)
	$server_timer = TimerInit()
	$server_event_status_pending = true
endfunc


; Single-line log-safe text with an optional overlong cut. Takes text and a
; maximum length, zero for no cut; escapes line breaks and cuts longer text
; with an ellipsis marker. Reads nothing, writes nothing.
func ServerLogText($text, $max=0)
	$text = StringReplace(StringReplace(StringReplace(String($text), @CRLF, "\n"), @CR, "\n"), @LF, "\n")
	if $max > 0 and StringLen($text) > $max then $text = StringLeft($text, $max) & "..."
	return $text
endfunc


; One-line human summary of a queued browser action. Takes queued Task text or
; a counted control request with an optional full-detail flag; names the action
; and the edited definition, cutting overlong text for the summary line. Reads
; nothing, writes nothing. Queue logging calls this at 5 and 9.
func ServerTaskDescription($task, $detail=false)
	local $cut = $detail ? 0 : 200
	if not IsArray($task) then return "Task test: " & ServerLogText($task, $detail ? 0 : 160)
	local $args = $task[1]
	if $task[0] = "ServerSaveTask" then
		return "Task save for control " & $args[0] & ": " & _
			ServerLogText($args[1], $detail ? 0 : 80) & " -> " & ServerLogText($args[2], $detail ? 0 : 80)
	endif
	if $task[0] = "ServerBrowseTarget" then return "Browse target: " & ServerLogText($args, $cut)
	local $text = $task[0] & " " & $args[1]
	for $index = 2 to $args[0]
		$text &= " " & ServerLogText($args[$index], 0)
	next
	return ServerLogText($text, $cut)
endfunc


; Exhaustive action shape for the level-10 firehose. Takes queued Task text or
; a counted control request; returns one line with every part indexed plus byte
; sizes. Reads nothing, writes nothing. Queue logging calls this at 10.
func ServerTaskDetail($task)
	if not IsArray($task) then return "bytes=" & BinaryLen(StringToBinary($task, $SB_UTF8))
	local $args = $task[1]
	if $task[0] = "ServerSaveTask" then
		return "control=" & $args[0] & " original_bytes=" & BinaryLen(StringToBinary($args[1], $SB_UTF8)) & _
			" replacement_bytes=" & BinaryLen(StringToBinary($args[2], $SB_UTF8))
	endif
	if $task[0] = "ServerBrowseTarget" then return "target=" & ServerLogText($args, 0)
	local $text = "function=" & $task[0] & " args=" & $args[0]
	for $index = 1 to $args[0]
		$text &= " [" & $index & "]=" & ServerLogText($args[$index], 0)
	next
	return ServerLogText($text, 0)
endfunc


; Appends one timestamped line to the server log file. Takes the message and its
; level from 1 (lifecycle and errors) to 10 (overkill); reads server_debug_level,
; server_log and max_log_size. Returns true after writing, false when logging is
; off, disabled or the file cannot be opened. An empty server_log path and levels
; above the selected debug level write nothing. Oversized logs rotate through
; BackupLogFile() before the write.
; Task summaries log at 5, full payloads and results at 9, context at 10.
func ServerLog($message, $level=1)
	if $server_debug_level = 0 or $level > $server_debug_level then return false
	if $server_log = "" then return false
	if $max_log_size <> 0 and FileGetSize($server_log) > ($max_log_size * 1048576) then BackupLogFile($server_log)
	local $file = FileOpen($server_log, BitOr($FO_APPEND, $FO_CREATEPATH, $FO_UTF8))
	if $file = -1 then return false
	FileWrite($file, _NowCalc() & " [l:" & $level & "] " & $message & $LOG_LF)
	FileClose($file)
	return true
endfunc


; Returns the one retained browser Task's progress and initial-call result.
; Reads Task globals and returns JSON containing id/state, plus error,
; extended, type, value and truncated when the initial call has returned.
; Polling does not extend the listener lifetime or execute any Task.
func ServerTaskStatus()
	return '{"id":' & $server_task_id & ',"state":' & UsageJsonText($server_task_state) & $server_task_result & '}'
endfunc


; Reports the shared timeout and saved Options page scale without extending
; the server's lifetime. Reads server_page_scale as a percentage; reports do
; not apply this Options-only preference.
; Reads timeout and security globals; returns minutes and remaining_ms,
; where remaining_ms is -1 for until-exit operation, otherwise nonnegative.
; mail_fields_editable requires Origin checking; mail_password_editable
; additionally requires token protection.
; generation identifies the running KeyBind process so pages detect restarts
; between successful requests. Used by GET status and successful keep-alive
; changes; writes no settings. include_changes appends and consumes pending
; Options updates; false leaves them untouched for ordinary report clients.
func ServerStatus($include_changes=false)
	local $remaining = -1
	if $server_keep_alive > 0 then $remaining = Int(MaxMax(0, $server_keep_alive * $SERVER_MINUTE_MS - TimerDiff($server_timer)))
	local $json = '{"minutes":' & $server_keep_alive & ',"remaining_ms":' & $remaining & ',"always_on":' & ($server_always_on = $ON ? "true" : "false") & _
		',"server_page_scale":' & $server_page_scale & ',"generation":' & UsageJsonText($server_generation) & ',"mail_fields_editable":' & ($server_secure = $ON ? "true" : "false") & _
		',"mail_password_editable":' & (($server_uses_tokens = $ON and $server_secure = $ON) ? "true" : "false") & '}'
	if $include_changes then $json = StringTrimRight($json, 1) & ',"changes":' & ServerOptionsChanges() & "}"
	return $json
endfunc


; Collects configuration changes after Windows signals a watched directory.
; force scans immediately for listener startup; otherwise a 100-ms settling
; delay combines related writes. Reads report snapshots and pending Options
; changes; increments the revision and broadcasts one identical payload to
; every authorized stream. File identity/write stamps exclude unrelated
; directory writes before reading configuration. Failed reads retry later.
; Returns no value. ServerService() checks notification handles without
; waiting; no ordinary timer reads either configuration file. Slow clients
; with an unsent event are closed so reconnect can load current state.
func ServerEventsService($force=false)
	for $folder in MapKeys($server_event_watches)
		if _WinAPI_WaitForSingleObject($server_event_watches[$folder], 0) <> $SENTINEL_WAIT_SIGNALED then continueloop
		if not _WinAPI_FindNextChangeNotification($server_event_watches[$folder]) then ServerLog("Cannot rearm report configuration notification: " & $folder, 1)
		if not $server_event_pending then $server_event_timer = TimerInit()
		$server_event_pending = true
	next
	if not $force and ((not $server_event_pending and not $server_event_status_pending) or ($server_event_pending and TimerDiff($server_event_timer) < $SERVER_EVENT_SETTLE_MS)) then return
	local $scan = $force or ServerEventsHaveFileChanges()
	if not $scan and not $server_event_status_pending then
		$server_event_pending = false
		return
	endif
	local $reports = $server_event_reports
	if $scan then
		$reports = ServerEventsReports()
		if @error or not IsMap($reports) then
			$server_event_pending = true
			$server_event_timer = TimerInit()
			return
		endif
	endif
	ServerTrackOptions(true)
	local $changed = "", $separator = ""
	for $kind in MapKeys($reports)
		if not MapExists($server_event_reports, $kind) then continueloop
		if $reports[$kind] == $server_event_reports[$kind] then continueloop
		$changed &= $separator & UsageJsonText($kind)
		$separator = ","
	next
	$server_event_reports = $reports
	$server_event_pending = false
	local $event = "changed"
	if $changed = "" and UBound(MapKeys($server_option_changes)) = 0 and not $server_apps_changed then
		if not $server_event_status_pending then return
		$event = "status"
	else
		$server_event_revision += 1
	endif
	$server_event_status_pending = false
	local $json = StringTrimRight(ServerStatus(true), 1) & ',"revision":' & $server_event_revision & ',"reports":[' & $changed & ']}'
	if BinaryLen(StringToBinary($json, $SB_UTF8)) > $SERVER_MAX_REQUEST then _
		$json = StringTrimRight(ServerStatus(), 1) & ',"revision":' & $server_event_revision & ',"reset":true,"reports":[' & $changed & ']}'
	local $frame = ServerEventsFrame($event, $json)
	for $slot = 0 to $SERVER_MAX_CLIENTS - 1
		if not $server_clients[$slot][$SERVER_EVENT_STREAM] then continueloop
		if $server_uses_tokens = $ON and not ServerIsAppToken($server_clients[$slot][$SERVER_EVENT_TOKEN]) then
			ServerCloseClient($slot)
			continueloop
		endif
		if BinaryLen($server_clients[$slot][$SERVER_OUTPUT]) > 0 then
			ServerCloseClient($slot)
			continueloop
		endif
		$server_clients[$slot][$SERVER_OUTPUT] = $frame
	next
endfunc


; Encodes one UTF-8 event as an HTTP chunk for the existing socket sender.
; Takes an event name and single-line JSON; an empty name treats data as an
; already-formatted SSE comment. Reads SERVER_LINE for HTTP framing and
; returns binary chunk bytes. Event lines use LF; HTTP chunk boundaries use
; CR+LF. Writes nothing; initial, changed and keep-alive messages share this.
func ServerEventsFrame($event, $data)
	local $text = $event = "" ? $data : "event: " & $event & @LF & "data: " & $data & @LF & @LF
	local $bytes = StringToBinary($text, $SB_UTF8)
	return Binary(StringToBinary(Hex(BinaryLen($bytes)) & $SERVER_LINE, $SB_ANSI) & $bytes & StringToBinary($SERVER_LINE, $SB_ANSI))
endfunc


; Opens one authorized event stream without renewing the server timeout.
; Takes an accepted client slot; reads the request token, current status and
; revision. Returns no value. At least one client slot stays available for
; ordinary requests; seven event streams allow temporary overlap on reload.
; Additional streams receive HTTP 503.
; The ready event supplies current status and revision for reconnect recovery.
; Normal response headers, token checks and Origin policy remain shared.
func ServerEventsOpen($slot)
	local $count = 0
	for $client = 0 to $SERVER_MAX_CLIENTS - 1
		if $server_clients[$client][$SERVER_EVENT_STREAM] then $count += 1
	next
	if $count >= $SERVER_MAX_EVENT_STREAMS then
		ServerRespond($slot, "503 Service Unavailable", '{"error":"Too many live report connections are already open"}')
		return
	endif
	local $json = StringTrimRight(ServerStatus(), 1) & ',"revision":' & $server_event_revision & '}'
	$server_clients[$slot][$SERVER_EVENT_STREAM] = true
	$server_clients[$slot][$SERVER_EVENT_TOKEN] = $server_request_token
	ServerRespond($slot, "200 OK", ServerEventsFrame("ready", $json), "text/event-stream; charset=utf-8", -1, true)
endfunc


; Opens a desktop folder or file chooser for a Sentinel target and returns the
; tokenised pick. Takes the Sentinel name; reads the saved kind to choose the
; dialog and the current target as the starting point. Returns the picked path
; with @Tokens, or "" when cancelled. ServerRunTask() invokes this
; through its queue; the browser fills the edit field without saving.
func ServerBrowseTarget($name)
	local $kind = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "kind"), $SENTINEL_KIND_FOLDER)
	local $path_field = $kind = $SENTINEL_KIND_FILE ? "file" : "folder"
	local $start = DeTokenizeString(KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, $path_field), ""))
	local $folder = $start
	if $kind = $SENTINEL_KIND_FILE then $folder = StringTrimRight($start, StringLen($start) - StringInStr($start, Chr(92), 0, -1))
	if not IsDir($folder) then $folder = ""
	if $kind = $SENTINEL_KIND_FILE then
		local $picked = FileOpenDialog("Choose Sentinel target file", $folder, "All files (*)", $FD_FILEMUSTEXIST)
		return $picked = "" ? "" : TokenizeString($picked)
	endif
	local $chosen = FileSelectFolder("Choose Sentinel target folder", "", 0, $folder)
	return $chosen = "" ? "" : TokenizeString($chosen)
endfunc


; Frames an ordinary response or a persistent event response securely.
; Takes a client slot, status, text/binary body, MIME type and byte length
; (-1 derives it). stream=true uses chunked keep-alive framing; its binary
; body already contains HTTP chunks. Ordinary responses use Content-Length
; and close after sending. Returns no value; writes client output and clears
; request input. Both response types
; disable caching and referrer disclosure, and prohibit framing by other pages.
; Reads server_secure; OFF adds wildcard CORS for GET/POST/OPTIONS with
; Content-Type headers. Credentials are not enabled or required.
func ServerRespond($slot, $status, $body, $mime="application/json; charset=utf-8", $length=-1, $stream=false)
	local $bytes = IsBinary($body) ? $body : StringToBinary($body, $SB_UTF8)
	if $length = -1 then $length = BinaryLen($bytes)
	local $line = $SERVER_LINE
	local $framing = $stream ? "Transfer-Encoding: chunked" & $line & "Connection: keep-alive" : "Content-Length: " & $length & $line & "Connection: close"
	local $headers = "HTTP/1.1 " & $status & $line & "Content-Type: " & $mime & $line & $framing & $line & "Cache-Control: no-store" & $line & "Referrer-Policy: no-referrer" & $line & _
		"X-Content-Type-Options: nosniff" & $line & "Content-Security-Policy: default-src 'self'; script-src 'self' 'unsafe-inline'; " & _
		"style-src 'self' 'unsafe-inline'; frame-ancestors 'none'; base-uri 'none'" & $line
	if $server_secure = $OFF then $headers &= "Access-Control-Allow-Origin: *" & $line & _
		"Access-Control-Allow-Methods: GET, POST, OPTIONS" & $line & "Access-Control-Allow-Headers: Content-Type" & $line
	$headers &= $line
	$server_clients[$slot][$SERVER_OUTPUT] = Binary(StringToBinary($headers, $SB_UTF8) & $bytes)
	$server_clients[$slot][$SERVER_INPUT] = Binary("")
endfunc


; Serves current report state and streams registered assets in small chunks.
; Takes a client index, registered path and MIME type. Reads the renderer map
; and file; writes the response and client file handle. Returns no value.
; Registered report renderers run with their saved arguments before the file
; opens, so F5 reads current INI/runtime state without another browser launch.
; App Usage uses root asset links in its HTTP response and parent-directory
; asset links in the saved HTML for direct browser opening.
; Failed regeneration returns 500; missing files return 404. Assets and App
; Usage HTML without a registered renderer stream directly from disk.
func ServerServeFile($slot, $path, $mime)
	if MapExists($server_reports, $path) then
		local $report = $server_reports[$path]
		$server_refreshing = true
		local $generated = Call($report[0], $report[1])
		local $render_error = @error
		$server_refreshing = false
		if $render_error or not $generated then
			ServerLog("Could not regenerate report: " & $path & ".", 1)
			ServerRespond($slot, "500 Internal Server Error", '{"error":"Unable to regenerate this report from current KeyBind state"}')
			return
		endif
		ServerLog("Regenerated report: " & $path & ".", 2)
	endif
	local $file = FileOpen($path, $FO_READ + $FO_BINARY)
	if $file = -1 then
		ServerRespond($slot, "404 Not Found", '{"error":"Report file is unavailable"}')
		return
	endif
	if $path = ServerDir() & "\AppUsage\AppUsage.html" then
		local $usage_html = BinaryToString(FileRead($file), $SB_UTF8)
		FileClose($file)
		ServerRespond($slot, "200 OK", StringReplace($usage_html, "../KeyBind.", "KeyBind."), $mime)
		return
	endif
	$server_clients[$slot][$SERVER_FILE] = $file
	FileSetPos($file, 0, $FILE_END)
	local $length = FileGetPos($file)
	FileSetPos($file, 0, $FILE_BEGIN)
	ServerRespond($slot, "200 OK", "", $mime, $length)
endfunc


; Sends queued response bytes and replenishes one file chunk after progress.
; Takes a client index and reads/writes its socket, binary output and file
; handle. Returns no value. Partial sends retain unsent bytes; a full send
; queues the next file chunk, keeps an event stream open or closes an
; ordinary connection. Successful event sends reset the idle heartbeat timer.
; Socket errors close
; immediately except WSAEWOULDBLOCK, which retries on another service pass.
func ServerSend($slot)
	if not ServerReady($server_clients[$slot][$SERVER_SOCKET], true) then return
	local $sent = TCPSend($server_clients[$slot][$SERVER_SOCKET], $server_clients[$slot][$SERVER_OUTPUT])
	local $send_error = @error
	if $send_error then
		if $send_error <> $SERVER_WOULD_BLOCK then ServerCloseClient($slot)
		return
	endif
	$server_clients[$slot][$SERVER_OUTPUT] = BinaryMid($server_clients[$slot][$SERVER_OUTPUT], $sent + 1)
	if BinaryLen($server_clients[$slot][$SERVER_OUTPUT]) > 0 then return
	if $server_clients[$slot][$SERVER_EVENT_STREAM] then
		$server_clients[$slot][$SERVER_CLIENT_TIMER] = TimerInit()
		return
	endif
	if $server_clients[$slot][$SERVER_FILE] <> 0 then
		local $chunk = FileRead($server_clients[$slot][$SERVER_FILE], $SERVER_CHUNK)
		if BinaryLen($chunk) > 0 then
			$server_clients[$slot][$SERVER_OUTPUT] = $chunk
			return
		endif
	endif
	ServerCloseClient($slot)
endfunc

; Mints one 128-bit random token as 32 lowercase hex characters.
; Reads nothing, writes nothing. Returns the token, or "" when the
; system RNG fails. Master startup and app authorization share this.
func ServerNewToken()
	local $random = DllStructCreate("byte[" & $SERVER_TOKEN_BYTES & "]")
	local $result = DllCall("bcrypt.dll", "long", "BCryptGenRandom", "ptr", 0, "struct*", $random, "ulong", $SERVER_TOKEN_BYTES, "ulong", $SERVER_SYSTEM_RNG)
	if @error or $result[0] <> 0 then return ""
	return StringLower(StringTrimLeft(String(DllStructGetData($random, 1)), 2))
endfunc


; Normalises a client label into a safe INI key. Takes the raw label;
; reads nothing, writes nothing. Returns the lowercase key, or "" for
; an empty, overlong, multiline or otherwise unusable label. Display
; keeps the raw text; duplicate checks use this key, so variants that
; normalise alike share one entry.
func ServerNormaliseAuthLabel($label)
	$label = StringStripWS($label, $STR_STRIP_ENDS)
	if $label = "" or StringLen($label) > $SERVER_AUTH_MAX_LABEL then return ""
	if StringInStr($label, Chr(0), $STR_CASESENSE) or StringInStr($label, @CR, $STR_CASESENSE) or StringInStr($label, @LF, $STR_CASESENSE) then return ""
	local $key = StringLower(CleanPrefName($label, true))
	$key = StringReplace(StringReplace($key, ";", "_"), "#", "_")
	if $key = "" then return ""
	return $key
endfunc


; Loads persisted app tokens into memory. Takes no parameters; reads
; the authorization INI section. Returns true, skipping empty values
; and malformed tokens with a level-2 log line. Restores server_token from
; the reserved KeyBind Server entry, or clears it when that entry is absent.
; Session tokens are memory-only and never touched. GetPrefs() calls this at
; launch; report startup and the access window also use this loader.
func ServerLoadAppTokens()
	$server_token = ""
	for $old in MapKeys($server_app_tokens)
		MapRemove($server_app_tokens, $old)
	next
	local $section = KeyBindIniReadSection($ini_path, $SERVER_AUTH_SECTION)
	if not IsArray($section) then return true
	for $row = 1 to $section[0][0]
		local $key = StringLower(StringStripWS($section[$row][0], $STR_STRIP_ENDS))
		local $token = StringStripWS($section[$row][1], $STR_STRIP_ENDS)
		if $key = "" or $token = "" then continueloop
		if not StringRegExp($token, "\A[0-9a-f]{32}\z") then
			ServerLog("Ignoring malformed app authorization entry.", 2)
			continueloop
		endif
		$server_app_tokens[$key] = $token
		if $key = $SERVER_REPORT_AUTH_KEY then $server_token = $token
	next
	return true
endfunc


; Reloads persisted app tokens after outside edits. Takes no
; parameters and returns the loader result. Session tokens stay live;
; only the persisted map is rebuilt.
func ServerReloadAppTokens()
	return ServerLoadAppTokens()
endfunc


; Tests one URL prefix segment against live app credentials. Takes the
; 32-character segment; reads both token maps. Returns true for a
; saved or session token, false otherwise. Revocation removes the
; map entry, so revoked tokens fail here immediately.
func ServerIsAppToken($token)
	for $key in MapKeys($server_app_tokens)
		if $server_app_tokens[$key] = $token then return true
	next
	return MapExists($server_auth_sessions, $token)
endfunc


; Counts undecided authorization requests. Takes no parameters; reads
; the pending map. Returns the count. Request handling caps this so
; approval dialogs cannot queue without bound.
func ServerAuthPendingCount()
	local $count = 0
	for $id in MapKeys($server_auth_pending)
		local $entry = $server_auth_pending[$id]
		if $entry[$SERVER_AUTH_STATE] = "pending" then $count += 1
	next
	return $count
endfunc


; Queues one authorization request for user approval. Takes a client
; slot and the raw body containing label plus optional reason after a
; pipe. Reads/writes the pending map and order. Returns no value;
; prepares 202 with the secret pending ID, or 400/429/500 JSON. The
; KeyBind Server label is reserved and cannot be requested by an app.
; The label only names the request; knowing it grants nothing.
func ServerAuthRequest($slot, $body)
	if $body = "" or StringRegExp($body, "[\x00\r\n]") or BinaryLen(StringToBinary($body, $SB_UTF8)) > $SERVER_AUTH_MAX_BODY then
		ServerRespond($slot, "400 Bad Request", '{"error":"Invalid authorization request"}')
		return
	endif
	local $raw = $body, $reason = ""
	local $split = StringInStr($body, "|")
	if $split > 0 then
		$raw = StringLeft($body, $split-1)
		$reason = StringStripWS(StringTrimLeft($body, $split), $STR_STRIP_ENDS)
	endif
	if StringLen($reason) > 256 then
		ServerRespond($slot, "400 Bad Request", '{"error":"Invalid authorization request"}')
		return
	endif
	local $key = ServerNormaliseAuthLabel($raw)
	if $key = $SERVER_REPORT_AUTH_KEY then
		ServerRespond($slot, "400 Bad Request", '{"error":"Reserved authorization label"}')
		return
	endif
	if $key = "" then
		ServerRespond($slot, "400 Bad Request", '{"error":"Invalid authorization request"}')
		return
	endif
	if ServerAuthPendingCount() >= $SERVER_AUTH_MAX_PENDING then
		ServerLog("Rejected authorization request: too many pending.", 2)
		ServerRespond($slot, "429 Too Many Requests", '{"error":"Too many pending authorization requests"}')
		return
	endif
	local $id = ServerNewToken()
	if $id = "" then
		ServerLog("Rejected authorization request: token failure.", 1)
		ServerRespond($slot, "500 Internal Server Error", '{"error":"KeyBind could not issue a token"}')
		return
	endif
	local $entry[7] = [$key, StringStripWS($raw, $STR_STRIP_ENDS), $reason, "pending", TimerInit(), "", ""]
	$server_auth_pending[$id] = $entry
	$server_auth_order[0] += 1
	if UBound($server_auth_order) <= $server_auth_order[0] then redim $server_auth_order[$server_auth_order[0]+1]
	$server_auth_order[$server_auth_order[0]] = $id
	ServerLog("Authorization request pending.", 2)
	ServerRespond($slot, "202 Accepted", '{"id":' & UsageJsonText($id) & ',"state":"pending"}')
endfunc


; Answers one authorization status poll. Takes a client slot and the
; secret pending ID; reads/writes that entry. Returns no value. An
; approved poll revalidates the token against the live maps on every
; call, so revoked or replaced tokens report denied instead of the
; dead token. Unknown or expired IDs report 410 Gone.
func ServerAuthStatus($slot, $id)
	if not MapExists($server_auth_pending, $id) then
		ServerRespond($slot, "410 Gone", '{"error":"Authorization request expired or unknown"}')
		return
	endif
	local $entry = $server_auth_pending[$id]
	if $entry[$SERVER_AUTH_STATE] = "pending" then
		if TimerDiff($entry[$SERVER_AUTH_TIMER]) >= $SERVER_AUTH_TIMEOUT_MS then
			MapRemove($server_auth_pending, $id)
			ServerRespond($slot, "410 Gone", '{"error":"Authorization request expired or unknown"}')
			return
		endif
		ServerRespond($slot, "200 OK", '{"state":"pending"}')
		return
	endif
	if $entry[$SERVER_AUTH_STATE] = "approved" then
		local $live = MapExists($server_auth_sessions, $entry[$SERVER_AUTH_TOKEN])
		if not $live and MapExists($server_app_tokens, $entry[$SERVER_AUTH_KEY]) and $server_app_tokens[$entry[$SERVER_AUTH_KEY]] = $entry[$SERVER_AUTH_TOKEN] then $live = true
		if not $live then
			$entry[$SERVER_AUTH_STATE] = "denied"
			$entry[$SERVER_AUTH_MESSAGE] = "This authorization was revoked."
			$entry[$SERVER_AUTH_TIMER] = TimerInit()
			$server_auth_pending[$id] = $entry
			ServerLog("Authorization no longer valid at collection.", 2)
			ServerRespond($slot, "200 OK", '{"state":"denied","message":"This authorization was revoked."}')
			return
		endif
		ServerRespond($slot, "200 OK", '{"state":"approved","token":' & UsageJsonText($entry[$SERVER_AUTH_TOKEN]) & '}')
		return
	endif
	if $entry[$SERVER_AUTH_STATE] = "error" then
		ServerRespond($slot, "200 OK", '{"state":"error","message":' & UsageJsonText($entry[$SERVER_AUTH_MESSAGE]) & '}')
		return
	endif
	ServerRespond($slot, "200 OK", '{"state":"denied","message":' & UsageJsonText($entry[$SERVER_AUTH_MESSAGE]) & '}')
endfunc


; Validates framing for the two token-free authorization routes and
; passes complete requests on. Takes a client slot, method, target,
; parsed headers, raw text and header end; reads the client input.
; Returns no value, leaving incomplete bodies buffered. Origin checks
; never apply here; Host checking already ran. Writes no state beyond
; the queued request entry.
func ServerReadAuthRequest($slot, $method, $target, $headers, $end)
	local $length = 0
	if MapExists($headers, "content-length") then
		if not StringRegExp($headers["content-length"], "^[0-9]{1,5}$") then
			ServerRespond($slot, "400 Bad Request", '{"error":"Invalid Content-Length"}')
			return
		endif
		$length = Number($headers["content-length"])
	endif
	local $body_start = $end + StringLen($SERVER_LINE & $SERVER_LINE)
	if MapExists($headers, "transfer-encoding") or $body_start - 1 + $length > $SERVER_MAX_REQUEST then
		ServerRespond($slot, "400 Bad Request", '{"error":"Unsupported request framing"}')
		return
	endif
	local $received = BinaryLen($server_clients[$slot][$SERVER_INPUT])
	if $received < $body_start - 1 + $length then return
	if $received <> $body_start - 1 + $length then
		ServerRespond($slot, "400 Bad Request", '{"error":"Unexpected request data"}')
		return
	endif
	if $target = "/api/auth/request" then
		if $method <> "POST" or not MapExists($headers, "content-length") then
			ServerRespond($slot, "400 Bad Request", '{"error":"Invalid authorization request"}')
			return
		endif
		ServerAuthRequest($slot, BinaryToString(BinaryMid($server_clients[$slot][$SERVER_INPUT], $body_start, $length), $SB_UTF8))
		return
	endif
	if $method <> "GET" or $length <> 0 then
		ServerRespond($slot, "400 Bad Request", '{"error":"Invalid authorization request"}')
		return
	endif
	local $id = StringRegExp($target, "^/api/auth/status\?id=([0-9a-f]{32})$", $STR_REGEXPARRAYMATCH)
	if not IsArray($id) then
		ServerRespond($slot, "400 Bad Request", '{"error":"Invalid authorization request"}')
		return
	endif
	ServerAuthStatus($slot, $id[0])
endfunc


; Records the user decision on one pending request. Takes the pending
; ID and one of once, always, replace or deny; reads/writes the entry
; and token maps. Returns true after recording, false for an unknown
; ID, decided entry or expired request. Persistent decisions write
; the INI first and
; only join memory on success, so disk and memory never disagree. A
; silent overwrite never happens: always refuses when the label was
; authorized after the dialog opened. Denied and message fields carry
; no secrets.
func ServerAuthDecide($id, $decision)
	if not MapExists($server_auth_pending, $id) then return false
	local $entry = $server_auth_pending[$id]
	if $entry[$SERVER_AUTH_STATE] <> "pending" then return false
	if TimerDiff($entry[$SERVER_AUTH_TIMER]) >= $SERVER_AUTH_TIMEOUT_MS then
		MapRemove($server_auth_pending, $id)
		return false
	endif
	local $key = $entry[$SERVER_AUTH_KEY]
	if $decision = "deny" then
		$entry[$SERVER_AUTH_STATE] = "denied"
		$entry[$SERVER_AUTH_MESSAGE] = "This authorization was denied."
		$entry[$SERVER_AUTH_TIMER] = TimerInit()
		$server_auth_pending[$id] = $entry
		ServerLog("Authorization denied.", 2)
		return true
	endif
	local $token = ServerNewToken()
	if $token = "" then
		$entry[$SERVER_AUTH_STATE] = "error"
		$entry[$SERVER_AUTH_MESSAGE] = "KeyBind could not issue a token."
		$entry[$SERVER_AUTH_TIMER] = TimerInit()
		$server_auth_pending[$id] = $entry
		ServerLog("Authorization failed: token failure.", 1)
		return true
	endif
	if $decision = "once" then
		$server_auth_sessions[$token] = $key
		$entry[$SERVER_AUTH_TOKEN] = $token
		$entry[$SERVER_AUTH_STATE] = "approved"
		$entry[$SERVER_AUTH_TIMER] = TimerInit()
		$server_auth_pending[$id] = $entry
		ServerLog("Session authorization granted.", 1)
		return true
	endif
	if $decision <> "always" and $decision <> "replace" then return false
	if $decision = "always" and MapExists($server_app_tokens, $key) then
		$entry[$SERVER_AUTH_STATE] = "error"
		$entry[$SERVER_AUTH_MESSAGE] = "This label was authorized while deciding; request again."
		$entry[$SERVER_AUTH_TIMER] = TimerInit()
		$server_auth_pending[$id] = $entry
		ServerLog("Authorization refused: duplicate label.", 1)
		return true
	endif
	if not IniWrite($ini_path, $SERVER_AUTH_SECTION, $key, $token) then
		$entry[$SERVER_AUTH_STATE] = "error"
		$entry[$SERVER_AUTH_MESSAGE] = "KeyBind could not save this authorization."
		$entry[$SERVER_AUTH_TIMER] = TimerInit()
		$server_auth_pending[$id] = $entry
		ServerLog("Authorization save failed.", 1)
		return true
	endif
	$server_app_tokens[$key] = $token
	$entry[$SERVER_AUTH_TOKEN] = $token
	$entry[$SERVER_AUTH_STATE] = "approved"
	$entry[$SERVER_AUTH_TIMER] = TimerInit()
	$server_auth_pending[$id] = $entry
	if $decision = "replace" then ServerLog("Authorization replaced.", 1)
	if $decision = "always" then ServerLog("Authorization saved.", 1)
	return true
endfunc


; Shows the modeless approval window for one pending request. Takes
; the pending ID; reads the entry and saved tokens. The window fits its
; text; buttons follow the prompt without dead space. Returns true after
; showing, false when another window is open or the entry is gone.
; Buttons depend on duplicates: a fresh label offers Allow once,
; Always allow and Deny; a saved label offers Replace instead of
; Always allow. Event handlers record the decision; normal KeyBind
; work continues while the window is open.
func ServerShowAuthApproval($id)
	if $server_auth_gui <> 0 then return false
	if not MapExists($server_auth_pending, $id) then return false
	local $entry = $server_auth_pending[$id]
	if $entry[$SERVER_AUTH_STATE] <> "pending" then return false
	local $duplicate = MapExists($server_app_tokens, $entry[$SERVER_AUTH_KEY])
	local $text = "A local program requests KeyBind access as " & $entry[$SERVER_AUTH_RAW] & "." & @LF & @LF & _
		"This grants full Task execution power in KeyBind."
	if $entry[$SERVER_AUTH_REASON] <> "" then $text &= @LF & @LF & "Reason: " & $entry[$SERVER_AUTH_REASON]
	if $duplicate then $text &= @LF & @LF & "A saved token already exists for this label. Replace issues a new token and disables the old one."
	local $coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $dialog_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $dialog_ratio = $dialog_face[1]/8.5
	local $auth_w = Int(420*$dialog_ratio), $auth_label_w = Int(396*$dialog_ratio)
	local $auth_lines = 0, $wrap_chars = Int($auth_label_w/Int(6*$dialog_ratio))
	if $wrap_chars < 20 then $wrap_chars = 20
	local $rows = StringSplit($text, @LF, $STR_ENTIRESPLIT)
	for $row = 1 to $rows[0]
		$auth_lines += 1+Int(StringLen($rows[$row])/$wrap_chars)
	next
	local $auth_label_h = $auth_lines*Int(15*$dialog_ratio)
	local $auth_button_y = Int(12*$dialog_ratio)+$auth_label_h+Int(4*$dialog_ratio), $auth_button_h = Int(24*$dialog_ratio)
	local $auth_h = $auth_button_y+$auth_button_h+Int(7*$dialog_ratio)
	local $gui = GUICreate("KeyBind authorization", $auth_w, $auth_h, -1, -1, BitOr($WS_CAPTION, $WS_SYSMENU), $WS_EX_TOPMOST)
	local $prompt = GUICtrlCreateLabel($text, Int(12*$dialog_ratio), Int(12*$dialog_ratio), $auth_label_w, $auth_label_h)
	GUICtrlSetFont($prompt, $dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0])
	local $allow = GUICtrlCreateButton("Allow once", Int(12*$dialog_ratio), $auth_button_y, Int(100*$dialog_ratio), $auth_button_h)
	GUICtrlSetTip(-1, "Grant access until KeyBind exits. A saved token under this label keeps working.")
	local $keep = GUICtrlCreateButton($duplicate ? "Replace" : "Always allow", Int(122*$dialog_ratio), $auth_button_y, Int(110*$dialog_ratio), $auth_button_h)
	if $duplicate then GUICtrlSetTip(-1, "Save a new token for this label and disable the old one.")
	if not $duplicate then GUICtrlSetTip(-1, "Save a token for this label so later launches connect without approval.")
	local $deny = GUICtrlCreateButton("Deny", Int(318*$dialog_ratio), $auth_button_y, Int(90*$dialog_ratio), $auth_button_h)
	GUICtrlSetFont($allow, $dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0])
	GUICtrlSetFont($keep, $dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0])
	GUICtrlSetFont($deny, $dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0])
	AutoItSetOption("GUICoordMode", $coord_mode)
	$server_auth_gui = $gui
	$server_auth_gui_id = $id
	GUISetOnEvent($GUI_EVENT_CLOSE, "ServerAuthClose", $gui)
	GUICtrlSetOnEvent($allow, "ServerAuthAllowOnce")
	GUICtrlSetOnEvent($keep, $duplicate ? "ServerAuthReplace" : "ServerAuthAlways")
	GUICtrlSetOnEvent($deny, "ServerAuthDeny")
	GUISetState(@SW_SHOW, $gui)
	WinActivate($gui)
	return true
endfunc


; Closes the approval window after recording a decision. Takes the
; decision; reads/writes the window globals. Returns no value. The
; window handle resets even when the entry already expired, so the
; next pending request can show.
func ServerAuthResolve($decision)
	local $id = $server_auth_gui_id
	if $id <> "" then ServerAuthDecide($id, $decision)
	$server_auth_gui_id = ""
	if $server_auth_gui <> 0 then GUIDelete($server_auth_gui)
	$server_auth_gui = 0
	if $server_access_gui <> 0 and WinExists($server_access_gui) then ServerRefreshAuthList($server_access_list)
endfunc


; Records Allow once from the approval window. Takes no parameters;
; reads the shown request. Returns no value.
func ServerAuthAllowOnce()
	ServerAuthResolve("once")
endfunc


; Records Always allow from the approval window. Takes no parameters;
; reads the shown request. Returns no value.
func ServerAuthAlways()
	ServerAuthResolve("always")
endfunc


; Records Replace from the approval window. Takes no parameters; reads
; the shown request. Returns no value.
func ServerAuthReplace()
	ServerAuthResolve("replace")
endfunc


; Records Deny from the approval window. Takes no parameters; reads
; the shown request. Returns no value.
func ServerAuthDeny()
	ServerAuthResolve("deny")
endfunc


; Records Deny when the approval window closes. Takes no parameters;
; reads the shown request. Returns no value.
func ServerAuthClose()
	ServerAuthResolve("deny")
endfunc


; Expires old authorization entries and advances the approval window.
; Takes no parameters; reads/writes the pending map, order and window
; globals. Returns no value. CheckStuff() calls this after servicing
; sockets. A killed window denies its pending request so nothing
; sticks; the shown request is still decided by its own handler.
func ServerServiceAuth()
	for $id in MapKeys($server_auth_pending)
		local $entry = $server_auth_pending[$id]
		if TimerDiff($entry[$SERVER_AUTH_TIMER]) >= $SERVER_AUTH_TIMEOUT_MS then MapRemove($server_auth_pending, $id)
	next
	local $sweep = false
	for $index = 1 to $server_auth_order[0]
		if $server_auth_order[$index] = "" or not MapExists($server_auth_pending, $server_auth_order[$index]) then
			$sweep = true
			exitloop
		endif
	next
	if $sweep then
		local $fresh[1] = [0]
		for $index = 1 to $server_auth_order[0]
			local $kept = $server_auth_order[$index]
			if $kept = "" or not MapExists($server_auth_pending, $kept) then continueloop
			$fresh[0] += 1
			if UBound($fresh) <= $fresh[0] then redim $fresh[$fresh[0]+1]
			$fresh[$fresh[0]] = $kept
		next
		$server_auth_order = $fresh
	endif
	if $server_auth_gui <> 0 then
		local $open = WinExists($server_auth_gui)
		local $outstanding = MapExists($server_auth_pending, $server_auth_gui_id)
		if $open and $outstanding then
			local $shown = $server_auth_pending[$server_auth_gui_id]
			if $shown[$SERVER_AUTH_STATE] = "pending" then return
		endif
		if not $open and $outstanding then
			local $lost = $server_auth_pending[$server_auth_gui_id]
			if $lost[$SERVER_AUTH_STATE] = "pending" then ServerAuthDecide($server_auth_gui_id, "deny")
		endif
		if $open then GUIDelete($server_auth_gui)
		$server_auth_gui = 0
		$server_auth_gui_id = ""
		ServerLog("Authorization window closed.", 2)
	endif
	for $index = 1 to $server_auth_order[0]
		$id = $server_auth_order[$index]
		if $id = "" then continueloop
		if not MapExists($server_auth_pending, $id) then
			$server_auth_order[$index] = ""
			continueloop
		endif
		$entry = $server_auth_pending[$id]
		if $entry[$SERVER_AUTH_STATE] <> "pending" then continueloop
		if TimerDiff($entry[$SERVER_AUTH_TIMER]) >= $SERVER_AUTH_TIMEOUT_MS then
			MapRemove($server_auth_pending, $id)
			$server_auth_order[$index] = ""
			continueloop
		endif
		ServerShowAuthApproval($id)
		return
	next
endfunc


; Drops every pending request and closes the approval window. Takes no
; parameters; clears the pending map and order. Returns no value.
; ServerStop() calls this so approvals never outlive the
; listener that received them.
func ServerClearAuthPending()
	if $server_auth_gui <> 0 then GUIDelete($server_auth_gui)
	$server_auth_gui = 0
	$server_auth_gui_id = ""
	for $old in MapKeys($server_auth_pending)
		MapRemove($server_auth_pending, $old)
	next
	$server_auth_order[0] = 0
endfunc


; Revokes every token under one label. Takes the normalised key;
; reads/writes the token maps and the INI section. Returns true after
; revoking, false when a saved value exists but the INI write fails,
; leaving memory untouched. Labels without a saved value skip the
; write and lose only session tokens. Status polls revalidate, so
; already-approved retrievals report denied from here on. Revoking KeyBind
; Server also clears the current report credential, so open pages lose access
; immediately. A later explicit report command issues a new saved token.
func ServerRevokeAppToken($key)
	if MapExists($server_app_tokens, $key) then
		if not IniWrite($ini_path, $SERVER_AUTH_SECTION, $key, "") then
			ServerLog("Authorization revoke failed: cannot save.", 1)
			return false
		endif
		MapRemove($server_app_tokens, $key)
	endif
	if $key = $SERVER_REPORT_AUTH_KEY then $server_token = ""
	for $token in MapKeys($server_auth_sessions)
		if $server_auth_sessions[$token] = $key then MapRemove($server_auth_sessions, $token)
	next
	ServerLog("Authorization revoked.", 2)
	return true
endfunc


; Fills the access dialog list with one row per authorized label.
; Takes the list control; reads both token maps. Returns the number of
; distinct labels. The active access window also updates its status and button.
; Saved and session kinds show separately so Revoke selected can
; target the right label.
func ServerRefreshAuthList($list)
	local $kinds[]
	for $key in MapKeys($server_app_tokens)
		$kinds[$key] = "allowed + persistent"
	next
	for $token in MapKeys($server_auth_sessions)
		$key = $server_auth_sessions[$token]
		if MapExists($kinds, $key) then $kinds[$key] = "renewed + persistent"
		if not MapExists($kinds, $key) then $kinds[$key] = "allowed"
	next
	local $items = "", $separator = AutoItSetOption("GUIDataSeparatorChar")
	for $key in MapKeys($kinds)
		local $label = $key = $SERVER_REPORT_AUTH_KEY ? $SERVER_REPORT_AUTH_LABEL : $key
		$items &= $label & " [" & $kinds[$key] & "]" & $separator
	next
	GUICtrlSetData($list, "")
	if $items <> "" then GUICtrlSetData($list, $items)
	local $count = UBound(MapKeys($kinds))
	if $list = $server_access_list then
		GUICtrlSetData($server_access_status, $count ? "Select an app to revoke its access." : "No apps currently have access")
		ServerAccessSelectionChanged()
	endif
	return $count
endfunc


; Lists authorized apps for the Options page. Takes no parameters; reads
; both token maps. Returns JSON with one entry per label carrying its
; normalized key, display label and kind. Kinds reuse the access window
; vocabulary: allowed + persistent, renewed + persistent or allowed.
; Writes nothing and logs nothing.
func ServerAppAccessData()
	local $json = '{"apps":['
	local $separator = ""
	local $kinds[]
	for $key in MapKeys($server_app_tokens)
		$kinds[$key] = "allowed + persistent"
	next
	for $token in MapKeys($server_auth_sessions)
		$key = $server_auth_sessions[$token]
		if MapExists($kinds, $key) then $kinds[$key] = "renewed + persistent"
		if not MapExists($kinds, $key) then $kinds[$key] = "allowed"
	next
	for $key in MapKeys($kinds)
		local $label = $key = $SERVER_REPORT_AUTH_KEY ? $SERVER_REPORT_AUTH_LABEL : $key
		$json &= $separator & '{"key":' & UsageJsonText($key) & ',"label":' & UsageJsonText($label) & _
			',"kind":' & UsageJsonText($kinds[$key]) & '}'
		$separator = ","
	next
	return $json & ']}'
endfunc


; Revokes one authorized app from the Options page. Takes a client index
; and a normalized key; reads/writes the token maps and the INI section.
; Requires tokens and Origin checking on and an authenticated caller;
; process and app tokens are equal. Revoking KeyBind Server clears the
; current report token, so open pages report expiry on their next check.
; Executes synchronously so nothing enters the task queue or history;
; replies and logs never carry tokens. Returns no value; responds 200
; with updated true, or 403/400.
func ServerAppRevoke($slot, $body)
	if $server_uses_tokens <> $ON or $server_secure <> $ON then
		ServerLog("Rejected app revoke: tokens and Origin checking are required.", 2)
		ServerRespond($slot, "403 Forbidden", '{"error":"App access needs tokens and Origin checking on."}')
		return
	endif
	if $server_request_token = "" then
		ServerLog("Rejected app revoke: unauthenticated caller.", 2)
		ServerRespond($slot, "403 Forbidden", '{"error":"App access needs an authenticated report session."}')
		return
	endif
	local $key = StringLower(StringStripWS($body, $STR_STRIP_ENDS))
	if $key = "" or StringRegExp($key, "[\x00\r\n]") or BinaryLen(StringToBinary($body, $SB_UTF8)) > 256 then
		ServerRespond($slot, "400 Bad Request", '{"error":"Invalid app key"}')
		return
	endif
	if not ServerRevokeAppToken($key) then
		ServerLog("Rejected app revoke: save failed.", 2)
		ServerRespond($slot, "400 Bad Request", '{"error":"Could not save; nothing revoked."}')
		return
	endif
	$server_timer = TimerInit()
	$server_event_status_pending = true
	ServerLog("Authorization revoked via report.", 2)
	ServerRespond($slot, "200 OK", '{"updated":true}')
endfunc


; Shows the authorized-apps window from Options. Takes no parameters;
; reads the token maps. Returns no value after showing the modeless
; resizable window. Revoke and Close run as event handlers, so server
; servicing and normal KeyBind work continue while it is open. Opening
; refreshes saved tokens from disk, so hand edits appear without a
; restart. Position and client size recall from the previous close;
; controls are dock-pinned; button captions set their minimum dimensions.
func ServerAppAccessDialog()
	if $server_access_gui <> 0 then
		if WinExists($server_access_gui) then
			WinActivate($server_access_gui)
			ServerRefreshAuthList($server_access_list)
			return
		endif
		ServerAccessClose()
	endif
	ServerReloadAppTokens()
	local $title = "KeyBind app access"
	local $dialog_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $dialog_ratio = $dialog_face[1]/8.5
	local $fit_w = Int(360*$dialog_ratio), $fit_h = Int(239*$dialog_ratio)
	local $spot = DialogRecallPos($title)
	local $pref = CleanPrefName($title)
	local $width = Int(IniRead($ini_path, $app_name, "msgbox_" & $pref & "_w", $fit_w))
	local $height = Int(IniRead($ini_path, $app_name, "msgbox_" & $pref & "_h", $fit_h))
	if $width < $fit_w then $width = $fit_w
	if $height < $fit_h then $height = $fit_h
	local $coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $status_h = Int(18*$dialog_ratio), $button_h = Int(24*$dialog_ratio)
	local $revoke_w = Int(110*$dialog_ratio), $close_w = Int(60*$dialog_ratio)
	local $buttons_y = $height-7-$button_h
	local $status_y = $buttons_y-6-$status_h
	local $gui = GUICreate($title, $width, $height, $spot[0], $spot[1], BitOr($WS_CAPTION, $WS_SYSMENU, $WS_SIZEBOX))
	local $list = GUICtrlCreateList("", 10, 10, $width-20, $status_y-16)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKTOP, $GUI_DOCKRIGHT, $GUI_DOCKBOTTOM))
	local $status = GUICtrlCreateLabel("", 10, $status_y, $width-20, $status_h)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	local $revoke_text = "Revoke selected", $close_text = "Close"
	local $revoke = GUICtrlCreateButton($revoke_text, 10, $buttons_y, $revoke_w, $button_h)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	local $close = GUICtrlCreateButton($close_text, $width-10-$close_w, $buttons_y, $close_w, $button_h)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKRIGHT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	GUICtrlSetFont($list, $dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0])
	GUICtrlSetFont($status, $dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0])
	GUICtrlSetFont($revoke, $dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0])
	GUICtrlSetFont($close, $dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0])
	local $caption_width = FitLabelWidth($revoke, $revoke_text, 32767, 24)
	if $caption_width > $revoke_w then $revoke_w = $caption_width
	$caption_width = FitLabelWidth($close, $close_text, 32767, 24)
	if $caption_width > $close_w then $close_w = $caption_width
	$button_h = FitLabelHeight($revoke, $revoke_text, 32767, $button_h, 12)
	$button_h = FitLabelHeight($close, $close_text, 32767, $button_h, 12)
	if $revoke_w+$close_w+30 > $fit_w then $fit_w = $revoke_w+$close_w+30
	if $width < $fit_w then $width = $fit_w
	local $outer = WinGetPos($gui)
	local $client = WinGetClientSize($gui)
	if $client[0] <> $width then WinMove($gui, "", default, default, $width+$outer[2]-$client[0], $outer[3])
	$buttons_y = $height-7-$button_h
	$status_y = $buttons_y-6-$status_h
	GUICtrlSetPos($list, 10, 10, $width-20, $status_y-16)
	GUICtrlSetPos($status, 10, $status_y, $width-20, $status_h)
	GUICtrlSetPos($revoke, 10, $buttons_y, $revoke_w, $button_h)
	GUICtrlSetPos($close, $width-10-$close_w, $buttons_y, $close_w, $button_h)
	AutoItSetOption("GUICoordMode", $coord_mode)
	local $min_w = $fit_w, $min_h = $fit_h
	if IsArray($outer) and IsArray($client) then RegisterMinMax($gui, $min_w+($outer[2]-$client[0]), $min_h+($outer[3]-$client[1]))
	$server_access_gui = $gui
	$server_access_list = $list
	$server_access_status = $status
	$server_access_revoke = $revoke
	ServerRefreshAuthList($list)
	GUISetOnEvent($GUI_EVENT_CLOSE, "ServerAccessClose", $gui)
	GUICtrlSetOnEvent($list, "ServerAccessSelectionChanged")
	GUICtrlSetOnEvent($revoke, "ServerAccessRevoke")
	GUICtrlSetOnEvent($close, "ServerAccessClose")
	GUISetState(@SW_SHOW, $gui)
endfunc


; Enables revocation only for a selected label with a live authorization.
; Takes no parameters; reads the access window/list/button IDs and both token
; maps. Returns the selected normalized label, or empty text for no valid
; selection or no open window. Updates only the Revoke button's enabled state.
; The list selection event, list refresh and revoke handler share this check.
func ServerAccessSelectionChanged()
	if $server_access_gui = 0 or not WinExists($server_access_gui) then return ""
	local $selected = GUICtrlRead($server_access_list)
	local $cut = StringInStr($selected, " [")
	local $key = "", $valid = false
	if $cut > 1 then
		$key = StringLeft($selected, $cut-1)
		if $key = $SERVER_REPORT_AUTH_LABEL then $key = $SERVER_REPORT_AUTH_KEY
		if MapExists($server_app_tokens, $key) then $valid = $server_app_tokens[$key] <> ""
		if not $valid then
			for $token in MapKeys($server_auth_sessions)
				if $server_auth_sessions[$token] = $key then
					$valid = true
					exitloop
				endif
			next
		endif
	endif
	GUICtrlSetState($server_access_revoke, $valid ? $GUI_ENABLE : $GUI_DISABLE)
	return $valid ? $key : ""
endfunc


; Revokes the selected app from the access window. Takes no parameters;
; reads the list selection. Returns no value. Saved and session tokens
; go together; a failed INI write keeps everything and says so in the
; status line.
func ServerAccessRevoke()
	if $server_access_gui = 0 or not WinExists($server_access_gui) then return
	local $key = ServerAccessSelectionChanged()
	if $key = "" then return
	if ServerRevokeAppToken($key) then
		if ServerRefreshAuthList($server_access_list) > 0 then GUICtrlSetData($server_access_status, "Access revoked.")
	else
		GUICtrlSetData($server_access_status, "Could not save; nothing revoked.")
	endif
endfunc


; Closes the authorized-apps window. Takes no parameters; saves its
; position and client size for the next open, then clears the window
; globals. Returns no value.
func ServerAccessClose()
	if $server_access_gui = 0 then return
	if WinExists($server_access_gui) then
		local $pos = WinGetPos($server_access_gui)
		if IsArray($pos) then DialogSavePos("KeyBind app access", $pos)
		local $client = WinGetClientSize($server_access_gui)
		if IsArray($client) then
			local $pref = CleanPrefName("KeyBind app access")
			IniWrite($ini_path, $app_name, "msgbox_" & $pref & "_w", $client[0])
			IniWrite($ini_path, $app_name, "msgbox_" & $pref & "_h", $client[1])
		endif
		GUIDelete($server_access_gui)
	endif
	UnregisterMinMax($server_access_gui)
	$server_access_gui = 0
	$server_access_list = 0
	$server_access_status = 0
	$server_access_revoke = 0
endfunc

; Opens the authorized-apps window from a task or HotKey. Takes no
; parameters; shares the Options button path, so revocations apply
; immediately. Returns true after showing (or focusing) the window.
func CommandAccess()
	ServerAppAccessDialog()
	return true
endfunc
