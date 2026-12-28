global const $VERSION = "1.23.121"
#AutoIt3Wrapper_Res_Fileversion=1.23.121
global const $build_name = "Measles Cured!"

#cs

	KeyBind

		Custom Key Binding and more for Windows
		From corz.org

		BEFORE COMPILING: Please see the compile options at the foot.

#ce

#include <GuiEdit.au3>
#include <GuiRichEdit.au3>
#include <GuiMenu.au3>
#include <AutoItConstants.au3>
#include <ColorConstants.au3>
#include <MsgBoxConstants.au3>
#include <APIErrorsConstants.au3>
#include <WinAPI.au3>
#include <APISysConstants.au3>
#include <WinAPISys.au3>
#include <WinAPIFiles.au3>
#include <WinAPIShellEx.au3>
#include <WindowsNotifsConstants.au3>
#include <GuiListView.au3>
#include <TrayConstants.au3>

#include "Includes\corzShared.au3"
#include "Includes\corzRegistry.au3"
#include "Includes\corzCrypto.au3"
#include "Includes\WinCrypto.au3"

; Set AutoIt Options (some will change later).
AutoItSetOption("GUICoordMode", 0)
AutoItSetOption("GUIOnEventMode", 1)
AutoItSetOption("GUIEventOptions", 1)
AutoItSetOption("TrayAutoPause", 0)
AutoItSetOption("TrayMenuMode", 11)
AutoItSetOption("TrayOnEventMode", 1)
AutoItSetOption("WinTitleMatchMode", 2)

; Record Separator, Chr(30). Splits GUI item data, leaving "|" pipes usable inside item text.
AutoItSetOption("GUIDataSeparatorChar", Chr(30))


; Initialisation.

; These are declared inside corzShared.au3. (and a couple of others, further down)
global $my_name = "KeyBind"
$app_name = $my_name
$ini_path = $my_name & ".ini"
$data_dir = @AppDataDir & "\corz\" & $my_name

; Declared up here: the first-run picker scans tasks before the const block
; below has executed.

; Task scopes and trigger groups used by the main script and Config Editor.
global const $GLOBALS 					= "Global"
global const $HOTKEY 						= "HotKey"
global const $ALL_TRIGGERS 			= "AllTriggers"
global const $SENTINEL 					= "Sentinel"

; INI sections used by the main script and Config Editor.
global const $WINTRIGGERS_SECTION 			  = "Window Triggers"
global const $EVENTTRIGGERS_SECTION 			= "Event Triggers"
global const $CLIPBOARDTRIGGERS_SECTION   = "ClipBoard Triggers"
global const $TRIGGERED_SECTION 			    = "Triggered Storage"
global const $USER_TOKENS_SECTION 			  = "User Tokens"
global const $SENTINELS_SECTION           = "Sentinels"
global const $SOUNDS_SECTION              = "sounds"

; Sentinel command mode and target kinds used by the main script and editor.
global const $SENTINEL_MODE_MACROS = 1
global const $SENTINEL_KIND_FOLDER = "Folder"
global const $SENTINEL_KIND_FILE = "File"

; Pristine standard file type groups, mirroring the default Sentinel in
; Resources\KeyBind.ini. New Sentinels can start with this set. If you change 
; the template, change these too..
global const $STANDARD_SENTINEL_TYPES = "Archives,Documents,Images,Music,Videos,WebDev"
global const $SYSTEM_BEEP_DEFAULT = "1000|50"
global const $HIIT_GET_READY_SPEECH_DEFAULT = "Get Ready!"
global const $HIIT_WORK_SPEECH_DEFAULT = "<emph>Work!</emph>|100"
global const $HIIT_REST_SPEECH_DEFAULT = "And, Rest|66"
global enum $NOTIFICATION_BEEP_PARAMS = 1, $NOTIFICATION_TASK, $NOTIFICATION_SPEECH_PARAMS
global enum $NOTIFICATION_KEY, $NOTIFICATION_DEFAULT, $NOTIFICATION_KIND, $NOTIFICATION_LABEL

; Registered [sounds] keys, defaults, permitted value types and Options labels.
; Row zero contains the count. Beep rows create plain Options inputs; task
; rows keep their event-specific task editors and execution context.
global $notification_sounds[8][4] = [[7, "", 0, ""], _
	["countdown_start", "372|50", $NOTIFICATION_BEEP_PARAMS, "Start Beep:"], _
	["countdown_stop", "245|50", $NOTIFICATION_BEEP_PARAMS, "Stop Beep:"], _
	["countdown_complete", "", $NOTIFICATION_TASK, "Countdown"], _
	["hiit_default_pip", "1000|50", $NOTIFICATION_BEEP_PARAMS, "Pip Beep:"], _
	["hiit_default_speech_get_ready", $HIIT_GET_READY_SPEECH_DEFAULT, $NOTIFICATION_SPEECH_PARAMS, """Get Ready!"""], _
	["hiit_default_speech_work", $HIIT_WORK_SPEECH_DEFAULT, $NOTIFICATION_SPEECH_PARAMS, """Work!"""], _
	["hiit_default_speech_rest", $HIIT_REST_SPEECH_DEFAULT, $NOTIFICATION_SPEECH_PARAMS, """Rest"""]]

global $me_app
global $count_value = 1
global const $MUTEX_WAIT_OBJECT = 0x00000000
global const $MUTEX_WAIT_ABANDONED = 0x00000080
global const $FLAG_NO_OVERWRITE = 0
global const $FLAG_OVERWRITE = 1
global const $SHELL_NO_PROGRESS = 4
global const $SHELL_YES_TO_ALL = 16
global const $SHELL_NO_ERROR_UI = 1024

global const $EXPLORER_SELECTION_READ_ERROR = -13
global const $EXPLORER_SELECTION_NOTICE_MS = 3000
global const $COMMAND_QUEUE_COLUMNS = 7
global const $COMMAND_QUEUE_EXPLORER = 6
global const $QUEUE_RESULT_EXPLORER = 4
global const $SID_EXPLORER_BROWSER = "{4C96BE40-915C-11CF-99D3-00AA004AE837}"
global const $IID_EXPLORER_BROWSER = "{000214E2-0000-0000-C000-000000000046}"
global const $IID_EXPLORER_VIEW = "{000214E3-0000-0000-C000-000000000046}"
global const $IID_EXPLORER_DISPATCH = "{00020400-0000-0000-C000-000000000046}"
global const $EXPLORER_BACKGROUND_OBJECT = 0
global const $TAG_EXPLORER_BROWSER = "GetWindow hresult(hwnd*);ContextSensitiveHelp hresult(bool);InsertMenusSB hresult(handle;ptr);" & _
	"SetMenuSB hresult(handle;handle;hwnd);RemoveMenusSB hresult(handle);SetStatusTextSB hresult(wstr);EnableModelessSB hresult(bool);" & _
	"TranslateAcceleratorSB hresult(ptr;word);BrowseObject hresult(ptr;uint);GetViewStateStream hresult(dword;ptr*);" & _
	"GetControlWindow hresult(uint;hwnd*);SendControlMsg hresult(uint;uint;wparam;lparam;lresult*);QueryActiveShellView hresult(ptr*);"
global const $TAG_EXPLORER_VIEW = "GetWindow hresult(hwnd*);ContextSensitiveHelp hresult(bool);TranslateAccelerator hresult(ptr);" & _
	"EnableModeless hresult(bool);UIActivate hresult(uint);Refresh hresult();CreateViewWindow hresult(ptr;ptr;ptr;ptr;hwnd*);" & _
	"DestroyViewWindow hresult();GetCurrentInfo hresult(ptr);AddPropertySheetPages hresult(dword;ptr;lparam);" & _
	"SaveViewState hresult();SelectItem hresult(ptr;uint);GetItemObject hresult(uint;ptr;idispatch*);"
global $explorer_source_window = 0
global $explorer_tray_context = default
global const $RUN_SCRIPT_CONTEXT_SEPARATOR = Chr(30)
global const $RUN_SCRIPT_CONTEXT_PATTERN = "(?i)^\{[0-9A-F]{8}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{12}\}$"
global $run_script_context[]
global const $ZIP_MAX_DEPTH = 64
global const $STARTUP_LAUNCH_FLAG = "startup"
global const $EVENT_MATCH_NONE = 0
global const $EVENT_MATCH_EXE = 1
global const $EVENT_MATCH_EXACT = 2
global const $EVENT_MATCH_TEXT = 3
global $launch_is_startup = false
global $doing_startup_task = false
global $ini_mutex = 0

; FolderSync's consts and job globals sit ahead of the worker branch
; below, because a worker starts before the rest of this file has
; executed and late declarations are fatal to it. They are pure
; declarations with no side effects, so the main flow is unaffected.
global const $FOLDER_SYNC_ERROR_PARAMETERS = 1
global const $FOLDER_SYNC_ERROR_SOURCE = 2
global const $FOLDER_SYNC_ERROR_TARGET = 3
global const $FOLDER_SYNC_ERROR_OVERLAP = 4
global const $FOLDER_SYNC_COPY_CHUNK = 1048576
global const $FOLDER_SYNC_MAX_DEPTH = 64
global const $FOLDER_SYNC_REPORT_BATCH_DIRS = 1000
global const $FOLDER_SYNC_REPORT_BATCH_FILES = 500
global $folder_sync_workers[1] = [0]
global $folder_sync_tipped = false
global $folder_sync_job_seq = 0
global $folder_sync_cleaned = false
global $folder_sync_done_file = ""
global $folder_sync_source = ""
global $folder_sync_target = ""
global $folder_sync_newonly = false
global $folder_sync_nodelete = false
global $folder_sync_report = false
global $folder_sync_build_stage = 0
global $folder_sync_report_lines[1] = [0]
global $folder_sync_dirs[1] = [0]
global $folder_sync_source_files[1] = [0]
global $folder_sync_source_dirs[1] = [0]
global $folder_sync_target_files[1] = [0]
global $folder_sync_target_dirs[1] = [0]
global $folder_sync_dir_index = 1
global $folder_sync_file_index = 1
global $folder_sync_delete_index = 1
global $folder_sync_copy_open = false
global $folder_sync_copy_read = -1
global $folder_sync_copy_write = -1
global $folder_sync_copy_left = 0
global $folder_sync_copy_size = 0
global $folder_sync_copy_time = ""
global $folder_sync_copy_target = ""
global $folder_sync_copy_temp = ""
global $folder_sync_known_files = 0
global $folder_sync_known_dirs = 0
global $folder_sync_made = 0
global $folder_sync_copied = 0
global $folder_sync_skipped = 0
global $folder_sync_deleted = 0
global $folder_sync_removed = 0
global $folder_sync_errors = 0
global $folder_sync_total = 0
global $folder_sync_done_count = 0
global $folder_sync_last_pct = -1
global $folder_sync_job_file = ""
global $folder_sync_report_path = ""
global $folder_sync_scan_failed = false

; FolderSync worker instances run one job file and leave, ahead of the
; ini mutex, the instance gate and everything else. They never touch
; the user ini, the tray or any hooks.
if $CmdLine[0] >= 2 and $CmdLine[1] = "/foldersync" then
	FolderSyncWorkerMain($CmdLine[2])
	exit
endif

global $my_url = "http://corz.org/windows/software/" & $my_name & "/"
global $versioncheck_url = "http://corz.org/inc/versions.php?app=" & $my_name
global $download_url = "http://corz.org/windows/software/" & $my_name & "/#section-Download"
global $launch_time =  _NowCalcDate() & " " & _NowTime()

if not AcquireIniMutex() then
	MsgBox($MB_ICONERROR, $my_name, "Timed out waiting for access to the INI file.")
	exit -2
endif

; Command-line parameters.
;
local $cmd_array = $CmdLine
local $cmds = GetCommandLine($CmdLineRaw, $cmd_array)
global $switches = $cmds[0]
global $inputfile = $cmds[1]
$str_enabled = "enabled"
$str_disabled = "disabled"

; The "startup" launch flag (passed by the startup shortcut/task) is not a task.
if $inputfile = $STARTUP_LAUNCH_FLAG then
	$inputfile = ""
	$launch_is_startup = true
elseif StringRight($switches, StringLen($STARTUP_LAUNCH_FLAG)+1) = " " & $STARTUP_LAUNCH_FLAG then
	$switches = StringStripWS(StringLeft($switches, StringLen($switches)-StringLen($STARTUP_LAUNCH_FLAG)-1), $STR_STRIP_ENDS)
	$launch_is_startup = true
elseif $switches = $STARTUP_LAUNCH_FLAG then
	$switches = ""
	$launch_is_startup = true
endif

debug("cli switches: " & $switches, @ScriptLineNumber, 2)
debug("inputfile: " & $inputfile, @ScriptLineNumber, 2)

; This enables you to see icons and such without compiling.
; Alter the second $me_app to match a place where you keep a KeyBind.exe.
if @Compiled then
	$me_app = @ScriptFullPath
else
	; enter the path to your own local binary.
	$me_app = "C:\Program Files\corz\KeyBind\KeyBind.exe"
endif

global $installed_ini
global $custom_apps[1]
global $known_keys[1]
; Triggers that failed their last HotKeySet() registration, usually shadowed by
; a system hotkey or an identical combo elsewhere. Rebuilt by every SetHotKeys()
; pass; entries leave it when a later registration succeeds. Never silent:
; startup warns while any remain, and DebugInputState() lists them.
global $shadowed_hotkeys[1] = [0]
global $hotkey_binding_refs[]
global $info_tip_showing = false
global $window_info_clip = ""
global $window_info_last = ""
global $__hMouseProc
global $__hHook
global $kill_tip_open = false
global const $WHEEL_DELTA = 120
global const $MAX_PENDING_WHEEL = 32
global const $MAX_PENDING_NOTCHES = 16
global const $WHEEL_DISPATCH_PER_PASS = 4
global const $WHEEL_STALE_MS = 2000
global const $MAX_PENDING_HOTKEYS = 8
global const $HOTKEY_ALT_MENU_MASK_KEY = 0xE8 ; Windows unassigned key prevents Alt menu activation.
global const $HOTKEY_CONTROL_INVALID = 1
global const $HOTKEY_CONTROL_TARGET = 2
global const $HOTKEY_CONTROL_CONFLICT = 3
global const $HOTKEY_CONTROL_WRITE = 4
global const $HOTKEY_CONTROL_REGISTER = 5
global const $HOTKEY_CONTROL_OPEN = 6
global const $DELETION_HISTORY_HOTKEY = "hotkey"
global const $DELETION_HISTORY_APP = "app"
global const $DELETION_HISTORY_TRIGGER = "trigger"
global const $DELETION_HISTORY_SCHEDULE = "schedule"

global const $REPORT_ERROR_WRITE = 1, $REPORT_ERROR_OPEN = 2
global const $TRIGGER_CONTROL_INVALID = 1, $TRIGGER_CONTROL_TARGET = 2, $TRIGGER_CONTROL_CONFLICT = 3, $TRIGGER_CONTROL_WRITE = 4, $TRIGGER_CONTROL_OPEN = 5
global $trigger_control_serial = 0
global const $SYSTEM_TRIGGER_EVENTS = "Lock|Unlock|Login|Logout|Startup|Shutdown|Sleep|Wake|Idle|IdleEnd|USBIn|USBOut|NetworkUp|NetworkDown|OnAC|OnBattery|BatteryLow|" & _
	"ProcessStart|ProcessEnd|BluetoothConnect|BluetoothDisconnect|DisplayChange|AudioChange|WifiChange"

global const $LOOP_DELAY_DEFAULT = 25
global const $LOOP_DELAY_MIN = 10
global const $LOOP_DELAY_MAX = 250
global const $MOUSE_SOURCE_HOOK = "hook"
global const $MOUSE_SOURCE_RAW = "raw"
global const $RAW_WPARAM_FOREGROUND = 0
global const $RAW_WPARAM_BACKGROUND = 1
global const $HOOK_SEQ_OFF = 0
global const $HOOK_SEQ_ARMED = 1
global const $HOOK_SEQ_QUIET = 2

; Names for UserDialog()'s suspend/resume dance plus its failure message.
; The MsgBox rebuild in DialogHooksResume() depends on the ". " joint in the message.
global const $HOOK_SUSPEND_FUNC = "SuspendMouseInput"
global const $HOOK_RESUME_FUNC = "ResumeMouseInput"
global const $HOOK_FAIL_MSG = "KeyBind could not restart its mouse input. Wheel and click triggers will be inactive until you reload."
global const $TIP_TITLE = "KeyBind Notice"
global const $TIP_DRAG = "Click and drag here to move the window."
global const $TIP_EVENT = "Choose System Event"
global const $NO_MOVE_MSG = "KeyBind couldn't move "

global $hook_seq = $HOOK_SEQ_OFF
; Nested task calls share one pending mouse-input restoration, in memory.
global $task_hooks_depth = 0
global $task_hooks_restore = false
global $wheel_proc = 0
global $wheel_hook = 0
global $wheel_remainder = 0
global $known_wheel[1]
global $known_click[1]
global $click_pressed = false
global $pressed_click_trigger = ""
global $pending_click_trigger = ""
global $last_wheel_trigger = ""
global $last_wheel_time = 0
global $pending_wheel[1][3] = [[0, "", 0]]
global $pending_hotkeys[1] = [0]
global $loop_delay = $LOOP_DELAY_DEFAULT
global $mouse_source = $MOUSE_SOURCE_HOOK
global $use_raw_hooks = $OFF
global $raw_mouse_active = false
global $GUI_show_hotkeys = 0
global $show_hotkeys_open = false
global $show_hotkeys_selected = ""
global $show_hotkeys_opening_trigger = ""

global $GUI_info_box = 0
global $info_box_timer = 0
global $info_box_timeout = 0
global $info_box_demo = false
global $GUI_system_msg = 0
global $system_msg_label = 0
global $system_msg_icon = 0
global $system_msg_icon_handle = 0
global $system_msg_queue[1][4] = [[0]]
global $GUI_message_box = 0
global $message_box_demo = false
global $GUI_keybind_box = 0
global $keybind_box_timer = 0
global $keybind_box_timeout = 0
global $info_box_label = 0
global $message_box_label = 0
global $message_box_drag_label = 0
global $message_box_button = 0
global $keybind_box_label = 0
global $keybind_box_drag_label = 0
global $keybind_box_button = 0

; User changes are saved for each box, these are simply defaults.
global const $INFO_BOX_WIDTH = 420
global const $INFO_BOX_HEIGHT = 180
global const $INFO_BOX_MARGIN = 12
global const $INFO_BOX_BUTTON_WIDTH = 70
global const $INFO_BOX_BUTTON_HEIGHT = 25
global const $INFO_BOX_POLL_MS = 25
global const $INFO_BOX_CENTER = -1
global const $INFO_BOX_MAX_PARAMETERS = 6
global const $INFO_BOX_MS_PER_SECOND = 1000
global const $SYSTEM_MSG_ICON_SIZE = 32
global const $SYSTEM_MSG_DEFAULT_POSITION = 8
global const $INFO_BOX_TIMEOUT_POLL_MS = 250
global const $INFO_BOX_SINGLE_BODY_HEIGHT = 26
global const $INFO_BOX_EXTRA_LINE_HEIGHT = 15
global const $INFO_BOX_MIN_WIDTH = 200
global const $INFO_BOX_TEXT_PADDING = 8
global const $INFO_BOX_FONT_SIZE = 9
global const $INFO_BOX_HEIGHT_TRIM = 4
global const $INFO_BOX_BUTTON_NUDGE = 2
global const $INFO_BOX_BUTTON_PAD = 7
global const $PROGRESS_CENTER = -1
global const $PROGRESS_MAX_PARAMETERS = 6

; Seconds CDO waits for the SMTP server before SendMail() fails instead of
; hanging the task.
global const $MAIL_SEND_TIMEOUT = 30
global const $VAR_SAVE_DEFAULT_MAX_SIZE = 512
global const $BOX_SAVE_MAX_SIZE = 512

; COM error recorder, installed once. A failed COM call records its number
; and description here instead of killing the script.
global $com_error_obj = ObjEvent("AutoIt.Error", "ComErrorHandler")
global $com_error_info[2] = ["", ""]

; Ctrl+Win+Alt+K (by default) to show all applicable HotKeys.
global const $SHOW_HOTKEYS_SORT_NONE = -1
global const $SHOW_HOTKEYS_SORT_DIRECTION_COUNT = 2
global const $SHOW_HOTKEYS_APP_SORT_COLUMN_COUNT = 3
global const $SHOW_HOTKEYS_GLOBAL_SORT_COLUMN_COUNT = 2
global const $SHOW_HOTKEYS_APP_SORT_MAX = ($SHOW_HOTKEYS_APP_SORT_COLUMN_COUNT*$SHOW_HOTKEYS_SORT_DIRECTION_COUNT)-1
global const $SHOW_HOTKEYS_GLOBAL_SORT_MAX = ($SHOW_HOTKEYS_GLOBAL_SORT_COLUMN_COUNT*$SHOW_HOTKEYS_SORT_DIRECTION_COUNT)-1
global const $SHOW_HOTKEYS_APP_SORT_PREF = "show_hotkeys_app_sort"
global const $SHOW_HOTKEYS_GLOBAL_SORT_PREF = "show_hotkeys_global_sort"
global $show_hotkeys_rows[1][5] = [[0]]
global $show_hotkeys_lists[2] = [0, 0]
global $show_hotkeys_menu_popups[2] = [0, 0]
global $show_hotkeys_app_sort_sense[$SHOW_HOTKEYS_APP_SORT_COLUMN_COUNT] = [false, false, false]
global $show_hotkeys_global_sort_sense[$SHOW_HOTKEYS_GLOBAL_SORT_COLUMN_COUNT] = [false, false]
global $show_hotkeys_app_sort_col = $SHOW_HOTKEYS_SORT_NONE
global $show_hotkeys_global_sort_col = $SHOW_HOTKEYS_SORT_NONE
global $show_hotkeys_config_changed = false
global $show_hotkeys_register_edits = false
global $show_hotkeys_split_y = 0
global const $SHOW_HOTKEYS_SPLITTER_HEIGHT = 5
global const $SHOW_HOTKEYS_SPLITTER_GAP = 3
global const $SHOW_HOTKEYS_SIDE_MARGIN = 10
global const $SHOW_HOTKEYS_APP_LIST_TOP = 28
global const $SHOW_HOTKEYS_APP_LIST_SPLITTER_GAP = 4
global const $SHOW_HOTKEYS_CONTENT_BOTTOM_MARGIN = 48
global const $SHOW_HOTKEYS_SPLITTER_MIN_Y = 82
global const $SHOW_HOTKEYS_GLOBAL_MIN_BLOCK_HEIGHT = 84
global const $SHOW_HOTKEYS_GLOBAL_LABEL_HEIGHT = 18
global const $SHOW_HOTKEYS_GLOBAL_LIST_OFFSET = 20
global const $SHOW_HOTKEYS_LABEL_DROP = 3
global const $SHOW_HOTKEYS_FILTER_CLEAR_RIGHT = $SHOW_HOTKEYS_SIDE_MARGIN
global const $SHOW_HOTKEYS_FILTER_CLEAR_TOP = 3
global const $SHOW_HOTKEYS_FILTER_INPUT_TOP = 4
global const $SHOW_HOTKEYS_FILTER_CLEAR_WIDTH = 23
global const $SHOW_HOTKEYS_FILTER_CLEAR_HEIGHT = 23
global const $SHOW_HOTKEYS_FILTER_CLEAR_GAP = 1
global const $SHOW_HOTKEYS_FILTER_INPUT_WIDTH = 110
global const $SHOW_HOTKEYS_FILTER_INPUT_HEIGHT = 21
global const $SHOW_HOTKEYS_FILTER_INPUT_GAP = 1
global const $SHOW_HOTKEYS_FILTER_LABEL_WIDTH = 30
global const $SHOW_HOTKEYS_FILTER_LABEL_HEIGHT = 17
global const $SHOW_HOTKEYS_FILTER_LABEL_TOP = 8

; Used to store queues. A trigger can have only one active queue.
global $current_trigger
global $record_hotkey = ""

; One-time special portable install switch.
if $inputfile = "portable" then
	; No overwrite flag, so will intentionally fail if ini already exists.
	$installed_ini = FileInstall("Resources\KeyBind.ini", @ScriptDir & "\" & $ini_path)
	$inputfile = ""
endif

; Portable mode.
if FileExists($ini_path) then
	debug("KeyBind running in Portable Mode..", @ScriptLineNumber, 1)
	$data_dir = @ScriptDir
	$ini_path = $data_dir & "\" & $ini_path
else
	debug("KeyBind running in Installed/Dev Mode..", @ScriptLineNumber, 1)
	; Regular AppData usage.
	if not FileExists($data_dir) then DirCreate($data_dir)
	$ini_path = $data_dir & "\" & $ini_path
	$installed_ini = FileInstall("Resources\KeyBind.ini", $ini_path)
endif

; STILL NO INI FILE!
if not FileExists($ini_path) then
	debug("Problem with ini ==> " & $ini_path, @ScriptLineNumber, 1)
	MsgBox($MB_ICONWARNING, "No KeyBind.ini found!", "KeyBind.ini was not found and cound not be created." & $MSG_LF & "KeyBind will now exit.. ")
	exit -1
endif

; Install the sample calendar lines only when the user's file is absent.
if not FileExists($data_dir & "\BetweenDays.txt") then FileInstall("Resources\BetweenDays.txt", $data_dir & "\BetweenDays.txt", $FC_NOOVERWRITE)

; Okay, we've got an ini file. Let's go!
;

;;;;;;;;;;;;;;;													     ;;;;;;;;;;;;;;;
;:debugging:::^^||←--↑↑↓↓↑↑--→||VVV||--/\/\/\--||VVV||←--↑↑↓↓↑↑--→||^^;::debugging::
;;;;;;;;;;;;;;;                                               	     ;;;;;;;;;;;;;;;

; Enable/Disable Debugging.
$debug_log = DeTokenizeString(FixPathSlashes(KeyBindIniRead($ini_path, $my_name, "debug_log", $data_dir & "\debug.log")))
if not $debug_log then $debug_log = $data_dir & "\debug.log"
FileDelete($debug_log)
FileDelete($data_dir & "\Schedules.log")

; Run history persists across launches; the session boundary is recorded below.

; Debugging enabled in ini file.
debug("my_exe_name: =>" & @ScriptName & "<=" , @ScriptLineNumber, 2)

; Set debug level.
$debug_level = Int(KeyBindIniRead($ini_path, $my_name, "debug_level", 0))
if $debug_level == "" or $debug_level = "default" then $debug_level = 0 ; == cuz 0 is okay

; Statements @ level 0 will always output.
if $debug_level then debug("KeyBind Running in DEBUG MODE (Level: " & $debug_level & ") @ " & _NowDate() & " " & _NowTime() & $LOG_LF, @ScriptLineNumber, 0)



; Picker state must live above the first-run block: the picker can fire
; before anything further down has executed.
global $pick_hotkeys_list = 0
global $pick_hotkeys_rows[1][4] = [[0]]
global $pick_hotkeys_sense[2] = [false, false]





;			WELCOME To KeyBind!
;
func _________________________________Welcome()
endfunc
;
; Dummy function so I can easily jump here in my text editor ;o)


; These goodies get transformed into a Tray Menu.
$scripts_dir = DeTokenizeString(FixPathSlashes(KeyBindIniRead($ini_path, $my_name, "scripts_dir", $data_dir & "\Scripts")))

global $install_other_samples = false

if $installed_ini then

	; New-install dialogs centre a quarter down the screen.
	local $centre_x = Int(@DesktopWidth / 2)
	local $centre_y = Int(@DesktopHeight * 0.25)

	local $welcome_buttons[2] = [1, "OK"]
	local $first_welcome = UserDialog("Welcome To KeyBind!", "Okay, it's a fresh install. You have a couple of choices to make." & $MSG_LF & $MSG_LF & _
										"First up are your default HotKeys. These are the keys used to control most of KeyBind's major toggles and " & _
										"switches, and mostly run actual keyBind user commands when activated.", $welcome_buttons, $centre_x, $centre_y, _
										default, default, default, true, default, default, default, default, default, default, default, "shell32.dll", -278)

	ChooseOptionalHotKeys()

	local $sample_buttons[3] = [2, "No", "Yes"]
	local $welcome_choice = UserDialog("Install Samples?", "KeyBind can install some highly useful sample HotKeys to get you started." & $MSG_LF & $MSG_LF & _
				"If you are new to KeyBind, this is probably a Good Idea. You can tinker with them, " & _
				"delete any you don't want, and get a better understanding of how KeyBind works." & $MSG_LF & $MSG_LF & _
				"As well as sample HotKeys, you can also install an example Schedule, Triggers and Sentinels. Some will be disabled until you review them." & $MSG_LF & $MSG_LF & _
				"Shall I install the sample HotKeys?", $sample_buttons, $centre_x, $centre_y, _
				default, default, default, true, default, default, default, default, default, default, default, "shell32.dll", 24, 0, 2, "Include sample Schedule, Triggers and Sentinels", true)
	$install_other_samples = @extended = $ON and $welcome_choice <> ""

	if $welcome_choice = 2 then
		FileInstall("Resources\SampleHotKeys.ini", KeyBindTempDir() & "\KeyBindTempHotKeys.ini")
		InsertSampleHotKeys($ini_path, KeyBindTempDir() & "\KeyBindTempHotKeys.ini")
		FileDelete(KeyBindTempDir() & "\KeyBindTempHotKeys.ini")
		; Only advertise the shortcut if it survived setup, still enabled.
		local $show_hotkeys_task = KeyBindIniRead($ini_path, "Global", "^!#{k}", "")
		if $show_hotkeys_task <> "" and StringInStr($show_hotkeys_task, "ShowHotKeys(") then
			local $tip_buttons[2] = [1, "OK"]
			UserDialog("Almost there!", "Once keyBind is running, you can hit Ctrl+Win+Alt+K at any time to see all current HotKeys.", $tip_buttons, _
				$centre_x, $centre_y, default, default, default, true, default, default, default, default, default, default, default, "shell32.dll", -278)
		endif
	else
		IniWrite($ini_path, "Global", "^!#{,}", "ConfigEditor()")
	endif

	; Install the examples. They can easily delete them if they want.
	InstallScripts()
endif


; Begin prefs.
;
global $old_win, $block, $mouse_pos_scheme, $picker_color_format
global $picker_color_format_revision = 0
global $last_win_handle = 0
global $last_win_catcher = ""
global $color_output_formats[10] = [9, "RGB Int", "AutoIt RGB", "AutoIt BGR", "Delphi Hex", "Visual C++ Hex", "RGB Float", "Hue/Sat/Lum", "CMYK", "Web Hex"]

global $doc_icon = DeTokenizeString(KeyBindIniRead($ini_path, $my_name, "doc_icon", @ScriptFullPath))
global $doc_icon_index = KeyBindIniRead($ini_path, $my_name, "doc_icon_index", 4)
debug("$doc_icon: =>" & $doc_icon & "<=", @ScriptLineNumber, 2)

global $color_add_prefix, $create_color_report, $scripts_menu[1024][3], $scripts_total
global $pixel_color
global $color_was_clicked = false
global $clicked_mouse_x
global $clicked_mouse_y
global $last_clipboard_color = ""
global $last_clipboard_color_rgb = ""
global $tray_toggle_color_add_prefix, $tray_toggle_create_color_report, $tray_toggle_enable_color_report
global $tray_toggle_color_to_clipboard, $tray_toggle_open_report_on_sample, $tray_toggle_color_report_to_file, $tray_open_color_report
global $color_report_to_file, $color_report_file, $color_to_clipboard, $open_report_on_sample, $mag_open = false, $plucking = false
global $mag_report_pending = "", $mag_has_base = false, $mag_persistent = false, $mag_pending[], $mag_written = 0, $mag_read = 0, $mag_servicing = false, $mag_stop_requested = false
global $dimensions_has_base = false, $dimensions_persistent = false, $dimensions_result = false
global $dimensions_pending[], $dimensions_written = 0, $dimensions_read = 0
global $tray_toggle_suspended, $suspended, $show_runtime
global $commands_notify = $ON
global $tray_about_box, $about_open = false
global $GUI_About = 0, $launched_time = 0
global $about_link_hover = false
global $about_link_label = 0
global $about_event_mode = 1
global $about_coord_mode = 1
global $display_state = $ON
global $tray_record_toggle = 0
global $do_window_triggers, $trigger_rate, $tray_toggle_do_window_triggers
global $do_triggers, $do_system_triggers, $do_clipboard_triggers
global $tray_toggle_do_triggers, $tray_toggle_do_system_triggers, $tray_toggle_do_clipboard_triggers
global const $BACKGROUND_PUMP_RATE = 250
global const $SPEECH_WAIT_PUMP_MS = 10
global const $RUNFILE_CHECK_RATE = 500
global const $FOREGROUND_SAFETY_RATE = 10000
global const $SENTINEL_WAIT_SIGNALED = 0
global const $SENTINEL_WAIT_TIMEOUT = 258
global const $SENTINEL_FILE_SETTLE_MS = 500
global const $SENTINEL_FILE_UNKNOWN = Chr(1)

; All Sentinel settings live in the [Sentinels] section, one key set per
; Sentinel. A Sentinel called X exists if any sentinel_X_ key exists.
global const $DEFAULT_SENTINEL = "default"
global const $DEFAULT_SENTINEL_TYPE = "All"
global const $SENTINEL_MASTER_KEY = "do_sentinels"
global const $SENTINEL_CURRENT_KEY = "current_sentinel"
global const $SENTINEL_KEY_PREFIX = "sentinel_"
global const $SENTINEL_KEY_PREFIX_LEN = 9
global const $SENTINEL_ENABLED_SUFFIX = "_enabled"
global const $SENTINEL_ENABLED_SUFFIX_LEN = 8
global const $SENTINEL_MIN_RATE = 1
global const $SENTINEL_DEFAULT_RATE = 3
global const $SENTINEL_DEFAULT_IGNORE = "ini,desktop"
global $sentinel_default_mask = KeyBindIniRead($ini_path, $SENTINELS_SECTION, "sentinel_default_mask", "*")
global const $SENTINEL_FAIL_MAX = 3
global const $SENTINEL_FAIL_NO_MOVETO = "no_moveto"
global const $SENTINEL_FAIL_MOVE = "move"
global const $SENTINEL_FAIL_COLLISION = "collision"
global const $SENTINEL_FAIL_RENAME = "rename"
global const $SENTINEL_FAIL_COMMAND = "command"
global const $SENTINEL_FAIL_DEST_MISSING = "dest_missing"
global const $SENTINEL_FAIL_ACCESS = "access"
global const $SENTINEL_FAIL_GONE = "gone"
global const $SENTINEL_ERROR_MOVE = 3
global const $SENTINEL_ERROR_COLLISION = 4
global const $SENTINEL_ERROR_RENAME = 5
global const $SENTINEL_ERROR_DEST_MISSING = 6
global const $SENTINEL_ERROR_ACCESS = 7
global const $SENTINEL_ERROR_GONE = 8

; WM_SIZE state for a minimized window. Minimized sizes are never laid
; out or remembered; there is no constant for this in the includes.
global const $SIZE_MINIMIZED = 1
global $triggered_windows[1][3] = [[0]]
global $ignore_windows = "Default IMEMSCTFIME UITask Switching"
global $window_triggers, $sequence_count, $case_sensitive, $fixed_trigger_delay, $persistent_hotkey_window
global $session_counter = 0
global $session_counter_flushed = 0
global $session_counter_timer = 0
global $counter_path = ""

; Compiled triggers: raw/task/catcher/exact/always/timing.
; Keeping the raw INI array separate preserves config-editor and persistence compatibility.
global $parsed_window_triggers[1][6] = [[0]]
global $tray_toggle_do_sentinel, $doing_sentinel_stuff, $sentinel_target_dir
global $sentinel_last_target = ""
global $sentinel_rejected_field = ""
global $dialog_sentinel, $dialog_task_input, $dialog_command_combo
global $dialog_folder_input = 0, $dialog_folder_kind = ""
global $sentinel_mouse_was_down = false, $sentinel_drag_release_time = 0, $sentinel_folder_last_change = 0
global const $SENTINEL_CONTROL_INVALID = 1
global const $SENTINEL_CONTROL_TARGET = 2
global const $SENTINEL_CONTROL_CONFLICT = 3
global const $SENTINEL_CONTROL_WRITE = 4, $SENTINEL_CONTROL_OPEN = 5
; Revision numbers invalidate a running scan after its definition changes.
global $sentinel_change_serial = 0
global $sentinel_revisions[]
global $sentinel_handles[]
global $sentinel_watched[]
global $sentinel_retry[]
global $sentinel_file_watch_ids[]
global $sentinel_file_watch_paths[]
global $sentinel_file_watch_retry[]
global $sentinel_file_targets[]
global $sentinel_file_states[]
global $sentinel_file_candidates[]
global $sentinel_file_candidate_timers[]
global $sentinel_file_poll_timers[]
global $sentinel_email_enabled[], $sentinel_email_scans[]
global $sentinel_file_message = 0, $sentinel_file_dirty = false
global $block_time, $sendkey_delay, $sendkeydown_delay, $mouse_delay, $low_level_hooks, $notify_on_hooks, $keybind_sounds
global $keybind_volume, $info_file, $conflicts_report, $capslock_info, $copy_window_info, $random_seed
global $speech_default_voice, $speech_default_volume, $speech_default_rate, $speech_always_complete, $previous_input, $color_report_dimensions
global $speak_task_define_url, $speak_task_define_start, $speak_task_define_end
global $web_search_url
global const $TONE_MMSYSERR_NOERROR = 0
global const $TONE_WAVE_MAPPER = 0xFFFFFFFF
global const $TONE_CALLBACK_NULL = 0x00000000
global const $TONE_FORMAT_PCM = 1
global const $TONE_HEADER_DONE = 0x00000001
global const $TONE_SAMPLE_RATE = 44100
global const $TONE_AMPLITUDE = 12000
global const $TONE_PI = 3.141592653589793
global const $MAX_CHORD_NOTES = 8
global $active_beeps[1][3] = [[0]]
global const $STARTUP_TYPE_TASK = "task"
global const $STARTUP_TYPE_SHORTCUT = "shortcut"
global const $STARTUP_TASK_NAME = "KeyBind STARTUP"
global const $LOGIN_EVENT_WINDOW_MS = 60000
global const $STARTUP_LOGON_MARKER_KEY = "last_startup_logon"
global const $APP_COMPAT_LAYERS_HKCU = "HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers"
global const $APP_COMPAT_LAYERS_HKLM = "HKLM\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers"
global const $RUN_AS_ADMIN_LAYER = "RUNASADMIN"
global const $SECURITY_MANDATORY_MEDIUM_RID = 0x00002000
global const $SECURITY_MANDATORY_HIGH_RID = 0x00003000
global const $TAG_SID_AND_ATTRIBUTES = "ptr SID;dword Attributes"
global const $DEESCALATE_ERROR_NO_SHELL = 1
global const $DEESCALATE_ERROR_NO_SHELL_PID = 2
global const $DEESCALATE_ERROR_SESSION = 3
global const $DEESCALATE_ERROR_OPEN_PROCESS = 4
global const $DEESCALATE_ERROR_OPEN_TOKEN = 5
global const $DEESCALATE_ERROR_CURRENT_TOKEN = 6
global const $DEESCALATE_ERROR_WRONG_USER = 7
global const $DEESCALATE_ERROR_INTEGRITY = 8
global const $DEESCALATE_ERROR_DUPLICATE_TOKEN = 9
global const $DEESCALATE_ERROR_ENVIRONMENT = 10
global const $DEESCALATE_ERROR_CREATE_PROCESS = 11
global const $DEESCALATE_ERROR_DLL_CALL = 12
global const $LAUNCH_ERROR_ELEVATED_SHELL = 20
global const $LAUNCH_ERROR_FAILED = 21
global const $LAUNCH_SOURCE_STANDARD = "standard"
global const $LAUNCH_SOURCE_SHELL = "shell"
global const $LAUNCH_NO_PID = -1
global const $SHELL_SUCCESS_MIN = 33
global const $LAUNCH_ERROR_ICON_RESOURCE = -98
global const $TOKEN_ERROR_SUB_AUTHORITY_COUNT = 30
global const $TOKEN_ERROR_EMPTY_SUB_AUTHORITY = 31
global const $TOKEN_ERROR_SUB_AUTHORITY = 32
global $tray_stop_speaking, $tray_toggle_start_with_windows, $start_with_windows, $startup_type, $tray_toggle_associate_kc_files
global const $REPORT_CHOOSER_TITLE = "KeyBind Reports"
global $GUI_report_chooser = 0, $report_chooser_buttons[5]
	global $tray_report_items[6]
global $tray_scripts_menu, $tray_tools, $tray_import_export, $associate_kc_files, $last_timeout_check, $previous_sentinel_task, $tray_toggle_server_enabled

; global static $current_window
global $current_window, $old_window, $old_handle, $current_handle, $last_seen_handle
global $current_window_trigger, $previous_window_trigger
global $foreground_callback, $foreground_hook, $pending_foreground_handle
global $foreground_event_pending = false
global $foreground_hook_attempted = false
global $foreground_poll_timer = 0
global $runfile_check_timer = 0
global $last_schedule_check = ""
global $schedule_skipped_occurrences[]
global const $SCHEDULE_LATE_GRACE_SECONDS = 60, $SCHEDULE_POLL_GAP_SECONDS = 1, $SCHEDULE_LATE_NOTICE_SECONDS = 10
global const $MAX_CUSTOM_RESCHEDULES = 10000
global $skip_state_save = false
global const $WTS_SESSION_LOCK = 0x7
global const $WTS_SESSION_UNLOCK = 0x8
global const $WTS_SESSION_INFO = 24
global const $WTS_INFO_SIZE = 216
global const $WTS_LOGON_OFFSET = 200
global const $WTS_CURRENT_OFFSET = 208
global const $WTS_TIME_SKEW_TICKS = 1200000000
global const $ENDSESSION_CLOSEAPP = 0x00000001
global const $ENDSESSION_LOGOFF = 0x80000000
global const $PBT_APMSUSPEND = 0x0004
global const $PBT_APMRESUMEAUTOMATIC = 0x0012
global const $PBT_APMRESUMESUSPEND = 0x0007
global const $PBT_APMPOWERSTATUSCHANGE = 0x000A
global const $PBT_APMBATTERYLOW = 0x0009
global const $POWER_SOURCE_AC = "AC"
global const $DBT_DEVICEARRIVAL = 0x8000
global const $DBT_DEVICEREMOVECOMPLETE = 0x8004
global const $DBT_DEVTYP_VOLUME = 0x0002
global const $DRIVE_LETTER_A = 65
global const $DRIVE_LETTER_COUNT = 26
global const $VOLUME_GUID_CHARS = 51
global const $NOTIFY_FOR_THIS_SESSION = 0
global const $SESSION_WATCHER_RETRY_MS = 30000
global const $IDLE_CHECK_RATE_MS = 1000
global const $IDLE_MINUTE_MS = 60000
global const $NETWORK_CHECK_RATE_MS = 3000
global const $PROCESS_CHECK_RATE_MS = 2000
global const $BLUETOOTH_CHECK_RATE_MS = 5000
global const $DISPLAY_CHECK_RATE_MS = 3000
global const $AUDIO_CHECK_RATE_MS = 5000
global const $WIFI_CHECK_RATE_MS = 10000
global const $WLAN_API_VERSION = 2
global const $WLAN_INTERFACE_INFO_SIZE = 532
global const $WLAN_INTERFACE_CONNECTED = 1
global const $WLAN_CURRENT_CONNECTION = 7
global const $WLAN_SSID_MAX_LENGTH = 32
global const $TRIGGER_USAGE_REFRESH_MS = 15000
global const $ACTION_COUNTER_SAVE_MS = 60000
global const $TRIGGER_USAGE_IDLE = 1
global const $TRIGGER_USAGE_PROCESS = 2
global const $TRIGGER_USAGE_BLUETOOTH = 4
global const $TRIGGER_USAGE_DISPLAY = 8
global const $TRIGGER_USAGE_AUDIO = 16
global const $TRIGGER_USAGE_WIFI = 32
global const $TRIGGER_USAGE_NETWORK = 64
global const $IDLE_IGNORE_SEPARATOR = ";"
global const $TICK_COUNT_WRAP = 4294967296
global const $CLIPBOARD_RETRY_MS = 100
global const $CLIPBOARD_RETRY_LIMIT = 10

global $GUI_session_events = 0
global $session_watcher_registered = false
global $session_watcher_retry_timer = 0
global $pending_system_events[1] = [0]
global $last_session_event = ""
global $last_power_event = ""
global $last_power_source = ""
global $processing_system_events = false
global $exit_system_event_fired = false
global $idle_check_timer = 0
global $idle_last_input = -1
global $idle_fired_triggers[1] = [0]
global $idle_ignore_patterns[1] = [0]
global $network_check_timer = 0
global $last_network_connected = ""
global $process_check_timer = 0
global $process_watch_names[1] = [0]
global $process_watch_running[1] = [0]
global $bluetooth_check_timer = 0
global $bluetooth_known[1] = [0]
global $display_check_timer = 0
global $last_display_signature = ""
global $audio_check_timer = 0
global $last_audio_signature = ""
global $wifi_check_timer = 0
global $last_wifi_ssid = "?"
global $usb_drive_cache[1][3] = [[0, "", ""]]
global $bluetooth_baseline_done = false
global $bluetooth_read_ok = false
global $trigger_usage_timer = 0
global $trigger_usage_mask = 0
global $timed_trigger_cache[1][4]
global $timed_trigger_cache_valid = false
global $process_watch_cache[1] = [0]
global $process_watch_cache_valid = false
global $clipboard_watcher_registered = false
global $pending_clipboard_sequence = 0
global $last_clipboard_sequence = 0
global $self_clipboard_sequence = 0
global $task_clipboard_sequence = 0
global $clipboard_retry_count = 0
global $clipboard_retry_timer = 0
global $clip_event_data = ""
global $clip_event_active = false
global $var_ClipData = ""
global $clip_slots[1] = [0]
global $GUI_clip_slots = 0
global $clip_slots_list = 0
global $clip_slots_target = 0
global $clip_slots_rev = 0
global $clip_slots_seen = -1
global $clip_slots_sort_col = -1
global $clip_slots_sort_sense[2] = [false, false]
global const $CLIP_SLOTS_COLUMN_COUNT = 2
global $run_history[1] = [0]
global $run_history_time[1] = [0]
global $run_history_kind[1] = [0]
global $run_history_repeats[1] = [0]
global $run_history_latest_task = "", $run_history_latest_kind = "", $run_history_latest_seen = false
global $run_history_previous_task = "", $run_history_previous_kind = ""
global $GUI_run_history = 0
; Shared hook used across the modeless viewers, so closing one doesn't
; restart input while another dialog stays open. The flag remembers whether the
;  first pause actually stopped anything.
global const $VIEWER_MIN_WIDTH = 500
global const $LIST_VIEW_LIVE_MIN_WIDTH = 600
global const $LIST_VIEW_FILE_MIN_WIDTH = 800
global const $LIST_VIEW_TIP_TEXT = "Double-click to launch one item; Enter opens the selected items." & @LF & _
	"With Auto-launch on selection, selecting a single row opens it." & @LF & _
	"Click a header to sort. Ctrl-click and Shift-click select several lines." & @LF & _
	"Copy and Paste use original line order."
global const $LIST_VIEW_TIP_DELAY_MS = 400
global const $VIEWER_MIN_HEIGHT = 180
global const $LIST_VIEW_COLUMN_COUNT = 2
global const $LIST_VIEW_FILE_COLUMN_COUNT = 3
global const $LIST_VIEW_OPEN_CONFIRM_COUNT = 12
global const $LIST_VIEW_WARNING_FLASH_MS = 500
global const $LIST_VIEW_LIVE_POLL_MS = 500
global const $LIST_VIEW_WATCH_RETRY_MS = 1000
; For internal uses only by FileList() command, dies when Task ends.
global const $LIST_VIEW_FILE_SIGNAL = "@@FILE@@"
global const $LIST_VIEW_NOTIFY_TOOLTIP = 0, $LIST_VIEW_NOTIFY_FLASH = 1, $LIST_VIEW_NOTIFY_BOTH = 2, $LIST_VIEW_NOTIFY_FULL = 3, $LIST_VIEW_NOTIFY_TOOLTIP_FULL = 4
global const $LIST_VIEW_NOTIFY_TYPES[5] = ["Tooltip", "Flash", "Tooltip+Flash", "Full Flash", "ToolTip+Full Flash"]
global const $LIST_VIEW_NOTIFY_PREF_MAX = 2147483647
global const $LIST_VIEW_NOTIFY_ON_DEFAULT = 150, $LIST_VIEW_NOTIFY_OFF_DEFAULT = 50, $LIST_VIEW_NOTIFY_REPEAT_DEFAULT = 3
global $listview_notify = $OFF
global $listview_liveview = $OFF
global $list_view_flashes[]
global const $LIST_VIEW_FLASH_TICK_MS = 10
global const $LIST_VIEW_FLASH_CALLBACK = "ServiceListViewerFlashes"
global $listview_notify_type = $LIST_VIEW_NOTIFY_BOTH
global $listview_notify_ontime = $LIST_VIEW_NOTIFY_ON_DEFAULT, $listview_notify_offtime = $LIST_VIEW_NOTIFY_OFF_DEFAULT, $listview_notify_repeat = $LIST_VIEW_NOTIFY_REPEAT_DEFAULT
global $line_feed = "LF"
global $list_viewers[]
; Task-only FileList source parameters and Boolean @@FILE@@ signals.
global $list_source_signals[]
global $list_view_target = 0
global $list_view_tip_for = 0
global $listview_on_top = $ON
global const $LIST_VIEW_MIB = 1048576
global const $LIST_VIEW_DEFAULT_MIB = 1
global const $LIST_VIEW_MIN_MIB = 0.1
global const $LIST_VIEW_TEXT_EXTENSIONS = "txt"
global $listview_max_file = $LIST_VIEW_DEFAULT_MIB
global $listview_allows = $LIST_VIEW_TEXT_EXTENSIONS
global $listview_text_exts = $LIST_VIEW_TEXT_EXTENSIONS
global $viewer_hook_holds = 0
global $viewer_hooks_were_active = false
global $run_history_list = 0
global $run_history_filter_input = 0
global $run_history_filter = ""
global $run_history_ontop = 0
global $history_on_top = $ON
global $run_history_sort_col = -1
global $run_history_sort_sense[3] = [false, false, false]
global const $RUN_HISTORY_COLUMN_COUNT = 3
global const $RUN_HISTORY_DEFAULT_MIB = 1
global $max_history_file = $RUN_HISTORY_DEFAULT_MIB
global $show_entire_history = $OFF
global $run_history_entire = 0
global const $RUN_HISTORY_BATCH = 200
global const $RUN_HISTORY_READ_BYTES = 65536
global const $RUN_HISTORY_WORK_MS = 25
global const $RUN_HISTORY_SCROLL_MARGIN = 20
global const $RUN_HISTORY_MIB = 1048576
global const $RUN_HISTORY_MIN_MIB = 0.1
global const $RUN_HISTORY_KEEP_FRACTION = 0.9
global $run_history_session_start = FileGetSize(RunHistoryFile())
global $run_history_read_pos = 0
global $run_history_read_min = 0
global $run_history_read_buffer = ""
global $run_history_skip_tail = true
global $run_history_loading = false
global $run_history_batch_left = 0
global const $RUN_HISTORY_EXCLUDE = "ShowRunHistory(|History("
global $var_USBDrive = ""
global $var_USBLabel = ""
global $var_USBID = ""
global $var_DisplayCount = ""
global $var_AudioDevice = ""
global $var_SSID = ""
global $processing_clipboard_events = false

; Schedules.
global $tray_schedules_enabled
global $tray_always_on_top, $always_on_top

; That wonderful GUI!
; Menu flags up here so the ConfigEditor include can use them too.
global const $MENU_ALIGN_LEFT = 1
global const $MENU_ALIGN_TOP = 1
global const $MENU_RETURN_COMMAND = 2
; Ini lookup cache up here so the ConfigEditor include can reset it too.
global $ini_cache[1][3] = [[0]]
global $current_task, $handling_hotkey = false
; Script nesting limit, up here so the caller-folder array can size itself.
global const $MAX_SCRIPT_DEPTH = 256
; One folder per active script depth, so Run() finds files beside the
; calling script. DoActionStep() writes its own depth on every step and
; clears deeper depths; ResolveRunScriptPath() reads deepest-first.
global $script_caller_dirs[$MAX_SCRIPT_DEPTH + 2]
#include "Includes\AppUsage.au3"
; Preference keys shared by desktop rows and browser path-picker validation.
global $path_keys[8] = ["editor", "scripts_dir", "date_format", "info_file", "debug_log", "server_log", "log_viewer", "color_report_file"]

#include "Includes\Timers.au3"
#include "Includes\KeyBindServer.au3"
#include "Includes\SentinelEmail.au3"
#include "Includes\ConfigEditor.au3"
#include "Includes\KeyBindShared.au3"
#include "Includes\DeletionHistory.au3"

; Macro recorder. Kept after all host globals so Au3Check stays clean.
#include "Includes\KeyBindRecorder.au3"

; Single per-session tally file. One name, no PID or timestamps. Rebuilt every
; session, absorbed into the ini once on clean exit or after a crash.
$counter_path = KeyBindTempDir() & "\KeyBindActionCounter"

; Sample settings require the schedule path declared by ConfigEditor.au3.
if $installed_ini and $install_other_samples then
	local $sample_settings_file = KeyBindTempDir() & "\SampleSettings.ini"
	if FileInstall("Resources\SampleSettings.ini", $sample_settings_file, $FC_OVERWRITE) then
		if not InstallSampleSettings($sample_settings_file) then debug("Could not install all Other Samples.", @ScriptLineNumber, 0)
		FileDelete($sample_settings_file)
	endif
endif

; We want debugging immediately, for UpdateIniFile().
local $clean_ini = IniReadCheckBoxValue($ini_path, $my_name, "clean_ini", $OFF)

; Update ini to latest version.
; Sections containing samples never gain default values key by key.
; First installs skip the upgrade entirely: the fresh ini already holds every
; default, so there is nothing to add, back up, or ask about. Stamp and move on.
if $installed_ini then
	IniWrite($ini_path, $my_name, "version", $VERSION)
else
	UpdateIniFile($VERSION, $clean_ini, default, "Sentinels,Global")
endif

global $command_queues[1][$COMMAND_QUEUE_COLUMNS] = [[0]]
global $done_commands
global $am_waiting = 0
global $last_hotkey = ""
global $last_hotkey_time = 0
global const $DO_ACTION_TAIL_CALL = -4
global const $DO_ACTION_DEPTH_ERROR = -5
global const $DO_ACTION_CONDITIONAL_ERROR = -6
global const $WIN_TARGET_LOST = -7
global const $DO_ACTION_DIALOG_DISMISSED = -8
global const $DO_ACTION_FOREACH_PARAMETERS = -9
global const $DO_ACTION_FOREACH_SOURCE = -10
global const $DO_ACTION_FOREACH_TIMEOUT = -11
global const $DO_ACTION_FOREACH_STOPPED = -12
global const $DO_ACTION_BREAK = -14
global const $DO_ACTION_CONTINUE = -15
global const $DO_ACTION_RETURN = -16
global const $DO_ACTION_SCRIPT_SYNTAX = -17
global $script_call_active = false
global $foreach_depth = 0
global $foreach_running[]
global const $MENU_ITEM_HEIGHT = 24
global const $MENU_MAX_COMMAND_LENGTH = 32768
global const $DOWNLOAD_ERROR_PARAMETERS = 1
global const $DOWNLOAD_ERROR_CANCELLED = 2
global const $DOWNLOAD_ERROR_NETWORK = 3
global const $DOWNLOAD_ERROR_WRITE = 4
global const $DOWNLOAD_FILENAME_MAX_LENGTH = 200
global const $HTTP_ERROR_PARAMETERS = 1
global const $HTTP_ERROR_VARIABLE = 2
global const $HTTP_ERROR_NETWORK = 3
global const $HTTP_ERROR_STATUS = 4
global const $HTTP_ERROR_CREATE = 5
global const $HTTP_ERROR_STORE = 6
global const $HTTP_TIMEOUT_RESOLVE = 10000
global const $HTTP_TIMEOUT_CONNECT = 10000
global const $HTTP_TIMEOUT_SEND = 15000
global const $HTTP_TIMEOUT_RECEIVE = 15000
global const $JSON_MAX_DEPTH = 64
global const $USER_VAR_ERROR_NAME = 1
global const $DEFINE_ERROR_PARAMETERS = 1
global const $DEFINE_ERROR_SELECTION = 2
global const $DEFINE_ERROR_NETWORK = 3
global const $DEFINE_ERROR_NOT_FOUND = 4
global const $DEFINE_ERROR_VARIABLE = 5
global const $WEBSEARCH_ERROR_PARAMETERS = 1
global const $WEBSEARCH_ERROR_SELECTION = 2
global const $WEBSEARCH_ERROR_SETTINGS = 3

OnAutoItExitRegister("OnExit")

; Check if already running. A failed mutex lookup must not start another copy.
local $instance_mutex = _Singleton(RemoveExtension(@ScriptName), 1)
local $instance_error = @error

if not $instance_mutex and $instance_error <> $ERROR_ALREADY_EXISTS then
	MsgBox($MB_ICONERROR, $my_name, "Unable to check whether KeyBind is already running." & $MSG_LF & _
									"KeyBind will exit rather than start a second instance.")
	exit -3
endif

; Already running.
if $instance_error = $ERROR_ALREADY_EXISTS then
	; Script on the command-line - pass to running instance and quit
	if $inputfile and FileExists(DeTokenizeString(FixPathSlashes($inputfile))) then
		AddRunScript($inputfile)
		Quit(99)
	endif

	if $switches and StringLeft($switches, 1) = "|" then
		$current_trigger = "launchandquit"
		CLT($switches, "|")
		AddRunScript($switches, true) ; create flag = true
		Quit(99)
	else
		debug("ALREADY RUNNING!!! (code 183): " & @Error, @ScriptLineNumber, 1)
		CloseProcess(@ScriptName)
		Sleep(100)

		if not @Compiled then ; for developers

			if ProcessExists("AutoIt3_x64.exe") then
				debug("Closing AutoIt3_x64.exe: ", @ScriptLineNumber, 4)
				SetError(0)
				local $closed = ProcessWaitClose("AutoIt3_x64.exe", 1)
				if @Error then debug("error: " & @Error, @ScriptLineNumber, 1)
				debug("Closed AutoIt3_x64.exe: " & $closed, @ScriptLineNumber, 2)
			endif
		endif
	endif
else
	if $inputfile and FileExists(DeTokenizeString(FixPathSlashes($inputfile))) then
		AddRunScript($inputfile)
		$inputfile = ""
	endif
endif

debug("All done with INIT ", @ScriptLineNumber, 1)





func _________________________________GO()
endfunc



; Grab some settings, do some stuff.
;
GetPrefs()
UpdateMappings()
if $server_enabled = $ON and $server_always_on = $ON and not ServerStart() then _
	DisplayTooltipMessage("KeyBind server could not start on port " & $server_port & ". Check the port in Options.", 5000, $TIP_TITLE)
SyncForegroundWatcher()
StartSessionWatcher()
UsageSync()
CheckMissedSchedules()
LogScheduleEvent("BOOT version=" & $VERSION)
ResetExitValue()


; Let's do it.
;

MakeTray()

HotKeySet($abort_hotkey, "AbortKeyBind")
if $record_hotkey then HotKeySet($record_hotkey, "RecorderToggle")

GetListOfKeysToBind()
if $suspended = $OFF then SetHotKeys()

if $shadowed_hotkeys[0] then
	local $shadow_names = ""
	local $shadow_binding = ""
	for $shadow_index = 1 to $shadowed_hotkeys[0]
		if $shadow_index > 5 then exitloop
		$shadow_binding = BindingForHotKeyForm(HotKeyConflictForm($shadowed_hotkeys[$shadow_index]))
		$shadow_names &= $MSG_LF & (IsArray($shadow_binding) ? "[" & $shadow_binding[0] & "] " : "") & FriendlyHotKey($shadowed_hotkeys[$shadow_index])
	next
	if $shadowed_hotkeys[0] > 5 then $shadow_names &= $MSG_LF & "... and " & ($shadowed_hotkeys[0]-5) & " more"
	DisplayTooltipMessage($shadowed_hotkeys[0] & " HotKey(s) could not be registered (already in use):" & $shadow_names, 0, $TIP_TITLE, false, true)
endif

SyncMouseInput()

; Startup tasks (after tray menu is ready)
CheckStartupLink()
AssociateKCFiles()

; Run task and quit.
if $switches and StringLeft($switches, 1) = "|" then
	CLT($switches, "|")
	KeyBindAction($switches, true) ; Set true to exit after command. (KeyBind will wait for speech commands to quit)
	Quit(99)
endif

; On command-line.
if $switches then
	$current_trigger = "launch"
	KeyBindAction($switches)
	$switches = ""
endif

; "Startup" and "Login" system events (only on a flagged, first launch right after logon).
if $launch_is_startup then ProcessStartupLaunch()

; User's startup_task, if there is one.
local $startup_task = KeyBindIniRead($ini_path, $my_name, "startup_task", "")

if $startup_task then
	$current_trigger = "startup"
	$doing_startup_task = true
	KeyBindAction($startup_task)
	$doing_startup_task = false
endif

debug("-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-", @ScriptLineNumber, 1)
if not RestoreCountdownSnapshot() and @error then DisplayTooltipMessage("CountDown reload state could not be restored.", 3000, $TIP_TITLE)

debug("Entering main loop.. ", @ScriptLineNumber, 1)

local $check_window


; Main idle loop.
;
while true
	CheckStuff()
	Sleep($loop_delay)
	if $open_configeditor then OpenKeyBindConfig()
wend

; fin!
;


; We keep all this in a function so it can be called from inside KeyBindConfig()
;
func CheckStuff()
	ServerService()
	ServerServiceAuth()
	if $plucking then ServiceDimensions()
	if $mag_open then ServiceMag()
	RememberExplorerWindow()

	if (not $session_watcher_registered or not $clipboard_watcher_registered) and _
			($session_watcher_retry_timer = 0 or TimerDiff($session_watcher_retry_timer) >= $SESSION_WATCHER_RETRY_MS) then StartSessionWatcher()
	if $do_triggers = $ON and $do_system_triggers = $ON then
		ProcessSystemEvents()
		CheckIdleTriggers()
		CheckNetworkTriggers()
		CheckProcessTriggers()
		CheckBluetoothTriggers()
		CheckDisplayTriggers()
		CheckAudioTriggers()
		CheckWifiTriggers()
	endif
	ProcessClipBoardEvents()

	if $session_counter <> $session_counter_flushed and _
			($session_counter_timer = 0 or TimerDiff($session_counter_timer) >= $ACTION_COUNTER_SAVE_MS) then SaveSessionCounterTemp()

	if $pending_click_trigger then
		local $click_trigger = $pending_click_trigger
		$pending_click_trigger = ""
		WheelBindAction($click_trigger)
	endif

	if $pending_wheel[0][0] then DispatchPendingWheel()

	if $pending_hotkeys[0] then DispatchPendingHotKeys()

	if $active_beeps[0][0] then CleanupBeeps()

	if $folder_sync_workers[0] then FolderSyncTrackWorkers()

	if $countdowns[0][0] then CountDownTick()

	if $GUI_run_history then ServiceRunHistory()

	if $GUI_clip_slots then ServiceClipSlots()

	if UBound(MapKeys($list_viewers)) then ServiceListViewers()

	if $about_open then ServiceAboutBox()

	if $sysinfo_open then SysInfoTick($warning_color)

	if $suspended = $OFF then
		if $runfile_check_timer = 0 or TimerDiff($runfile_check_timer) >= $RUNFILE_CHECK_RATE then
			$runfile_check_timer = TimerInit()
			if FileExists($runfile) then ProcessRunScripts()
		endif

		; Those handy Window Triggers.
		if $do_triggers = $ON and $do_window_triggers = $ON then

			; Capture foreground changes once; queues, trigger state and dispatch
			; are handled below in that order.

			local $foreground_changed = CheckForegroundWatcher()
			debug("$current_window: =>" & $current_window & "<=", @ScriptLineNumber, 6)
			debug("$current_handle: =>" & $current_handle & "<=", @ScriptLineNumber, 6)

			; Check if user has current Wait() command set.
			if $am_waiting then
				if @Sec <> $last_timeout_check then
					CheckForTimeOuts() ; every second.
					$last_timeout_check = @Sec ; flag set after check, so it's actually at least a second /between/ checks
				endif
			endif

			; A valid foreground-window change.
			if $foreground_changed >= 0 then
				debug("$old_window: =>" & $old_window & "<=", @ScriptLineNumber, 2)
				debug("$old_handle: =>" & $old_handle & "<=", @ScriptLineNumber, 2)
				debug("NEW $current_window: =>" & $current_window & "<=" , @ScriptLineNumber, 2)

				local $win_q_commands = CheckWindow4Queue()
				; Account for the window being left before a task can activate another.
				if $previous_window_trigger and $old_handle <> $current_handle then SwitchedWindows($previous_window_trigger)
				SwitchedWindows()

				; A window that we have been waiting for has been activated.
				; $win_q_commands = [<TRIGGER>,<REMAINING_COMMANDS{STRING}>, 0]
				if IsArray($win_q_commands) then
					FindActiveWindowTrigger()
					local $ret = ResumeCommandQueue($win_q_commands)
					debug("DoAction(main loop) returned: =>" & $ret & "<=", @ScriptLineNumber, 3)
					debug("@Error: =>" & @Error & "<=", @ScriptLineNumber, 1)
					debug("@Extended: =>" & @Extended & "<=", @ScriptLineNumber, 2)
				else
					local $matched_trigger = FindActiveWindowTrigger(true)
					CheckActiveWin4Task($matched_trigger)
				endif

				$old_handle = $current_handle
				$old_window = $current_window
				$previous_window_trigger = $current_window_trigger
			endif
		endif; master and Window Triggers enabled

			CheckSentinelWatcher()
			CheckFileSentinels()
	endif

	; Schedules.
	;
	local $schedule_now = _NowCalc()
	if $schedules_enabled <> $ON then $last_schedule_check = ""
	if $schedules_enabled = $ON and $schedule_now <> $last_schedule_check then
		local $previous_schedule_check = $last_schedule_check
		$last_schedule_check = $schedule_now
		if $previous_schedule_check <> "" and _DateDiff("s", $previous_schedule_check, $schedule_now) > $SCHEDULE_POLL_GAP_SECONDS then _
			CheckMissedSchedules($previous_schedule_check)

		; Run through schedules, checking for any matches. Names snapshot
		; once with a name to row map, so steady-state passes skip the
		; linear scan (and its debug file writes) per preset. Tasks run
		; synchronously and can rebuild the tables mid-loop, so every
		; index is validated by name before use and re-resolved on change.
		local $schedule_snapshot[$preset_names[0]+1]
		$schedule_snapshot[0] = $preset_names[0]
		local $schedule_indexes[]
		local $snapshot_index = 0
		for $snapshot_index = 1 to $preset_names[0]
			$schedule_snapshot[$snapshot_index] = $preset_names[$snapshot_index]
			if not MapExists($schedule_indexes, $preset_names[$snapshot_index]) then $schedule_indexes[$preset_names[$snapshot_index]] = $snapshot_index
		next
		local $i = 0
		for $snapshot_index = 1 to $schedule_snapshot[0]
			local $schedule_name = $schedule_snapshot[$snapshot_index]
			$i = SchedulePollIndex($schedule_name, $schedule_indexes)
			if not $i then continueloop
			local $entry_build = $schedule_build
			; This schedule preset is enabled and primed.
			if $presets[$i][7] = $ON and $primed[$i] = 1 then
				switch $presets[$i][10] ; Frequency
					case "One Date"
						if @YEAR = $presets[$i][6] and @MON = $presets[$i][4] and @MDAY = $presets[$i][5] and @MIN = $presets[$i][2] then
							CheckTheHour($i)
						endif

					case "Weekdays"
						if DateToDayOfWeekISO(@YEAR, @MON, @MDAY) <= 4 and @MIN = $presets[$i][2] then
							CheckTheHour($i)
						endif

					case "Weekends"
						if DateToDayOfWeekISO(@YEAR, @MON, @MDAY) > 4 and @MIN = $presets[$i][2] then
							CheckTheHour($i)
						endif

					case "Custom"
						local $custom_due = StringFormat("%04i/%02i/%02i %02i:%02i:00", $presets[$i][6], $presets[$i][4], $presets[$i][5], _
							HumanTimeToHour($presets[$i][1], $presets[$i][3]), $presets[$i][2])
						if _DateIsValid($custom_due) and $custom_due <= $schedule_now then CheckTheHour($i, $custom_due)

					case else
						if @MIN = $presets[$i][2] then
							CheckTheHour($i)
						endif
				endswitch
			endif

			if $entry_build <> $schedule_build or $i > $preset_names[0] or $preset_names[$i] <> $schedule_name then
				$i = SchedulePollIndex($schedule_name, $schedule_indexes)
				if not $i then continueloop
			endif
			; To play, a schedule must be "primed". This is the normal state.
			; They are "unprimed" only for one minute, to prevent repeat firing.
			if $primed[$i] = 0 and $last_schedule_min <> @MIN then
				$primed[$i] = 1 ; reset $primed on next minute
			endif
		next
	endif
	ServerRunTask()
endfunc




; Loads every KeyBind pref from the ini into globals.
; Used at startup and reload before hooks and tray are built.
;
func GetPrefs()

	debug("GetPrefs()   -------------------------------------------------->", @ScriptLineNumber, 3)

	; Every report writer lands here, so the folder exists before anything requires it.
	EnsureServerDir()

	$abort_hotkey = KeyBindIniRead($ini_path, $my_name, "abort_hotkey", "^!#{Pause}")
	$record_hotkey = KeyBindIniRead($ini_path, $my_name, "record_hotkey", "^!#{F9}")

	; CAPSLOCK window info temp file.
	$info_file = KeyBindIniRead($ini_path, $my_name, "info_file", $data_dir & "\KeyBind_Window_Info.log")
	$info_file = DeTokenizeString(FixPathSlashes($info_file))
	FileDelete($info_file)

	; For catchers WinMatch*().
	$case_sensitive = IniReadCheckBoxValue($ini_path, $my_name, "case_sensitive", $ON)
	$persistent_hotkey_window = IniReadCheckBoxValue($ini_path, $my_name, "persistent_hotkey_window", $OFF)
	$fixed_trigger_delay = IniReadCheckBoxValue($ini_path, $my_name, "fixed_trigger_delay", $OFF)
	$notify_on_hooks = IniReadCheckBoxValue($ini_path, $my_name, "notify_on_hooks", $OFF)
	$keybind_sounds = IniReadCheckBoxValue($ini_path, $my_name, "keybind_sounds", $ON)
	$keybind_volume = Int(KeyBindIniRead($ini_path, $my_name, "keybind_volume", 50))
	ReadCountDownPreferences()
	ReadHIITPreferences()

	$capslock_info = IniReadCheckBoxValue($ini_path, $my_name, "capslock_info", $ON)
	$copy_window_info = IniReadCheckBoxValue($ini_path, $my_name, "copy_window_info", $OFF)

	$conflicts_report = KeyBindIniRead($ini_path, $my_name, "conflicts_report", $data_dir & "\Server\KeyBindImportConflicts.log")
	$conflicts_report = DeTokenizeString(FixPathSlashes($conflicts_report))
	FileDelete($conflicts_report)

	; Override SendKey timing.
	$sendkey_delay = KeyBindIniRead($ini_path, $my_name, "sendkey_delay", 25); AutoIt default 5 (ms)
	$sendkeydown_delay = KeyBindIniRead($ini_path, $my_name, "sendkeydown_delay", 25)
	$mouse_delay = KeyBindIniRead($ini_path, $my_name, "mouse_delay", 50)
	$loop_delay = KeyBindIniRead($ini_path, $my_name, "loop_delay", $LOOP_DELAY_DEFAULT)
	if not NumberInRange($sendkey_delay, 0, 1000) then $sendkey_delay = 25
	if not NumberInRange($sendkeydown_delay, 0, 1000) then $sendkeydown_delay = 25
	if not NumberInRange($mouse_delay, 0, 1000) then $mouse_delay = 50
	if not NumberInRange($loop_delay, $LOOP_DELAY_MIN, $LOOP_DELAY_MAX) then $loop_delay = $LOOP_DELAY_DEFAULT

	; Master switch for the low-level mouse hook behind {Click} and {WheelUp} / {WheelDown} triggers.
	$low_level_hooks = IniReadCheckBoxValue($ini_path, $my_name, "low_level_hooks", $ON)

	; Alternate mouse trigger source for A/B testing: Raw Input instead of the hook.
	$use_raw_hooks = IniReadCheckBoxValue($ini_path, $my_name, "use_raw_hooks", $OFF)
	$mouse_source = $MOUSE_SOURCE_HOOK
	if $use_raw_hooks = $ON then $mouse_source = $MOUSE_SOURCE_RAW

	AutoItSetOption("SendKeyDelay", $sendkey_delay)
	AutoItSetOption("SendKeyDownDelay", $sendkeydown_delay)
	AutoItSetOption("MouseClickDelay", $mouse_delay)

	$max_log_size = KeyBindIniRead($ini_path, $my_name, "max_log_size", 0)	; MiB
	LoadIdleIgnore()

	; absolute or relative - the "master" setting.
	$mouse_pos_scheme = KeyBindIniRead($ini_path, $my_name, "mouse_pos_scheme", "absolute")
	$position_saving_method = StringLower(KeyBindIniRead($ini_path, $my_name, "position_saving_method", "absolute"))
	$usage_monitor = IniReadCheckBoxValue($ini_path, $my_name, "usage_monitor", $OFF)
	$commands_notify = IniReadCheckBoxValue($ini_path, $my_name, "commands_notify", $ON)
	$server_secure = IniReadCheckBoxValue($ini_path, $my_name, "server_secure", $ON)
	ServerSetUsesTokens(IniReadCheckBoxValue($ini_path, $my_name, "server_uses_tokens", $ON))
	if not ServerSetPort(KeyBindIniRead($ini_path, $my_name, "server_port", $SERVER_DEFAULT_PORT)) then _
		ServerSetPort($SERVER_DEFAULT_PORT)

	$server_enabled = IniReadCheckBoxValue($ini_path, $my_name, "server_enabled", $ON)
	$server_always_on = IniReadCheckBoxValue($ini_path, $my_name, "server_always_on", $OFF)
	local $server_page_scale_pref = KeyBindIniRead($ini_path, $my_name, "server_page_scale", $SERVER_PAGE_SCALE_DEFAULT)
	$server_page_scale = $SERVER_PAGE_SCALE_DEFAULT
	if StringRegExp($server_page_scale_pref, "\A[0-9]+\z") and Number($server_page_scale_pref) >= $SERVER_PAGE_SCALE_STEP and _
		Mod(Number($server_page_scale_pref), $SERVER_PAGE_SCALE_STEP) = 0 then $server_page_scale = Number($server_page_scale_pref)
	$server_debug_level = Int(KeyBindIniRead($ini_path, $my_name, "server_debug_level", 0))
	$server_log = DeTokenizeString(FixPathSlashes(KeyBindIniRead($ini_path, $my_name, "server_log", $data_dir & "\server.log")))
	FileDelete($server_log)
	ServerLoadAppTokens()

	$sequence_count = KeyBindIniRead($ini_path, $my_name, "sequence_count", 1)
	if not $sequence_count then $sequence_count = 1

	; Absorb any orphaned session tally left by a crash. This is the only
	; startup write to the ini, and only happens when the temp file exists.
	if FileExists($counter_path) then
		local $orphan_counter = Int(FileRead($counter_path))
		if $orphan_counter > 0 then
			IniWrite($ini_path, $my_name, "action_counter", Int(KeyBindIniRead($ini_path, $my_name, "action_counter", 0)) + $orphan_counter)
		endif
		FileDelete($counter_path)
	endif
	$session_counter = 0
	$session_counter_flushed = 0
	$session_counter_timer = 0

	; Load triggered windows.
	local $currently_triggered = KeyBindIniReadSection($ini_path, $TRIGGERED_SECTION)

	if IsArray($currently_triggered) then
		for $i = 1 to $currently_triggered[0][0]
			if StringInStr($currently_triggered[$i][1], "**") then
				IniDelete($ini_path, $TRIGGERED_SECTION, $currently_triggered[$i][0])
				ArrayAdd2D($triggered_windows, $currently_triggered[$i][0] & "**" & $currently_triggered[$i][1], true, true, "**")
			endif							;  ↑ Full trigger string				↑ Grace Period**Timestamp
		next
	endif

	IniDelete($ini_path, $TRIGGERED_SECTION)
	; It's like it never happened.

	; Recall active window across Reload(). (one-shot handover, cleared on read)
	local $reloaded_title = KeyBindIniRead($ini_path, $my_name, "reload_active_title", "")
	local $reloaded_trigger = KeyBindIniRead($ini_path, $my_name, "reload_active_trigger", "")
	IniDelete($ini_path, $my_name, "reload_active_title")
	IniDelete($ini_path, $my_name, "reload_active_trigger")
	ReleaseIniMutex()

	if $reloaded_title then
		local $fresh_handle = WinGetHandle("[active]")

		if $fresh_handle and WinGetTitle($fresh_handle) = $reloaded_title then
			$last_seen_handle = $fresh_handle
			$current_handle = $fresh_handle
			$old_handle = $fresh_handle
			$current_window = $reloaded_title
			$old_window = $reloaded_title
			$current_window_trigger = $reloaded_trigger
			$previous_window_trigger = $reloaded_trigger
			debug("RECALLED Reload Window: =>" & $reloaded_title & "<=", @ScriptLineNumber, 2)
		endif
	endif

	; Mag-Color-Picker.
	;
	; Color format the color-picker dumps in the clipboard.
	$picker_color_format = KeyBindIniRead($ini_path, $my_name, "picker_color_format", "web"); default 5 (ms)

	$color_add_prefix = IniReadCheckBoxValue($ini_path, $my_name, "color_add_prefix", $OFF)

	$create_color_report = IniReadCheckBoxValue($ini_path, $my_name, "create_color_report", $OFF)
	$color_report_to_file = IniReadCheckBoxValue($ini_path, $my_name, "color_report_to_file", $ON)

	$color_report_file = KeyBindIniRead($ini_path, $my_name, "color_report_file", $data_dir & "\Server\Color Report.txt")
	$color_report_file = DeTokenizeString(FixPathSlashes($color_report_file))
	FileDelete($color_report_file)

	; Always copy the color to the clipboard.
	$color_to_clipboard = IniReadCheckBoxValue($ini_path, $my_name, "color_to_clipboard", $ON)

	; Open the color report immadiately on sampling.
	$open_report_on_sample = IniReadCheckBoxValue($ini_path, $my_name, "open_report_on_sample", $ON)

	; Add windows dimensions information to color report?
	$color_report_dimensions = IniReadCheckBoxValue($ini_path, $my_name, "color_report_dimensions", $ON)

	; Suspend from tray.
	$suspended = IniReadCheckBoxValue($ini_path, $my_name, "suspended", $OFF)
	if $suspended <> $ON then $suspended = $OFF

	; Master Triggers switch and per-type switches.
	$do_triggers = IniReadCheckBoxValue($ini_path, $my_name, "do_triggers", $ON)
	$do_window_triggers = IniReadCheckBoxValue($ini_path, $my_name, "do_window_triggers", $OFF)
	$do_system_triggers = IniReadCheckBoxValue($ini_path, $my_name, "do_system_triggers", $ON)
	$do_clipboard_triggers = IniReadCheckBoxValue($ini_path, $my_name, "do_clipboard_triggers", $ON)

	$trigger_rate = KeyBindIniRead($ini_path, $my_name, "trigger_rate", 0.5)
	if $trigger_rate < 0.1 then $trigger_rate = 1
	if $trigger_rate > 10 then $trigger_rate = 10
	$trigger_rate *= 1000

	GetWindowTriggers()

	; Sentinels.
	$doing_sentinel_stuff = false
	DedupeSentinelNames()
	GetSentinelPrefs()
	RestoreSentinelPauses()

	$random_seed = KeyBindIniRead($ini_path, $my_name, "random_seed", "@Min*@Sec*@MSec")
	$block_time = KeyBindIniRead($ini_path, $my_name, "block_time", 0)

	; OK, gonna need UI stuff.
	$start_with_windows = IniReadCheckBoxValue($ini_path, $my_name, "start_with_windows", $OFF)
	$startup_type = StringLower(KeyBindIniRead($ini_path, $my_name, "startup_type", ""))
	if $startup_type <> $STARTUP_TYPE_TASK and $startup_type <> $STARTUP_TYPE_SHORTCUT then $startup_type = ""
	$associate_kc_files = IniReadCheckBoxValue($ini_path, $my_name, "associate_kc_files", $OFF)
	$last_timeout_check = @Sec

	; User Speech settings
	GetSpeechSettings()

	; User text separators. Invalid choices use LF without rewriting the ini.
	$line_feed = StringUpper(KeyBindIniRead($ini_path, $my_name, "line_feed", "LF"))
	if not StringRegExp($line_feed, "^(LF|CRLF|CR)$") then $line_feed = "LF"
	$LF = GetLineFeed($line_feed)

	; Config Editor.
	$always_on_top = IniReadCheckBoxValue($ini_path, $my_name, "always_on_top", $OFF)
	$show_runtime = IniReadCheckBoxValue($ini_path, $my_name, "show_runtime", $ON)
	$listview_on_top = IniReadCheckBoxValue($ini_path, $my_name, "listview_on_top", $ON)
	$listview_notify = IniReadCheckBoxValue($ini_path, $my_name, "listview_notify", $OFF)
	$listview_liveview = IniReadCheckBoxValue($ini_path, $my_name, "listview_liveview", $OFF)
	$listview_notify_type = _ArraySearch($LIST_VIEW_NOTIFY_TYPES, KeyBindIniRead($ini_path, $my_name, "listview_notify_type", $LIST_VIEW_NOTIFY_TYPES[$LIST_VIEW_NOTIFY_BOTH]))
	if $listview_notify_type < 0 then $listview_notify_type = $LIST_VIEW_NOTIFY_BOTH
	$listview_notify_ontime = Int(KeyBindIniRead($ini_path, $my_name, "listview_notify_ontime", $LIST_VIEW_NOTIFY_ON_DEFAULT))
	$listview_notify_offtime = Int(KeyBindIniRead($ini_path, $my_name, "listview_notify_offtime", $LIST_VIEW_NOTIFY_OFF_DEFAULT))
	$listview_notify_repeat = Int(KeyBindIniRead($ini_path, $my_name, "listview_notify_repeat", $LIST_VIEW_NOTIFY_REPEAT_DEFAULT))
	if $listview_notify_ontime < 1 then $listview_notify_ontime = $LIST_VIEW_NOTIFY_ON_DEFAULT
	if $listview_notify_offtime < 0 then $listview_notify_offtime = $LIST_VIEW_NOTIFY_OFF_DEFAULT
	if $listview_notify_repeat < 1 then $listview_notify_repeat = $LIST_VIEW_NOTIFY_REPEAT_DEFAULT
	$history_on_top = IniReadCheckBoxValue($ini_path, $my_name, "history_on_top", $ON)
	$max_history_file = Number(KeyBindIniRead($ini_path, $my_name, "max_history_file", $RUN_HISTORY_DEFAULT_MIB))
	if $max_history_file <= 0 then $max_history_file = $RUN_HISTORY_DEFAULT_MIB
	if $max_history_file < $RUN_HISTORY_MIN_MIB then $max_history_file = $RUN_HISTORY_MIN_MIB
	$deletion_history_limit = Number(KeyBindIniRead($ini_path, $my_name, "deletion_history_limit", $DELETION_HISTORY_DEFAULT_LIMIT))
	if $deletion_history_limit < 1 or Int($deletion_history_limit) <> $deletion_history_limit then $deletion_history_limit = $DELETION_HISTORY_DEFAULT_LIMIT
	local $deletion_history_rows = DeletionHistoryRows()
	if $deletion_history_rows[0][0] > $deletion_history_limit then SetDeletionHistoryLimit($deletion_history_limit)
	$listview_max_file = Number(KeyBindIniRead($ini_path, $my_name, "listview_max_file", $LIST_VIEW_DEFAULT_MIB))
	if $listview_max_file <= 0 then $listview_max_file = $LIST_VIEW_DEFAULT_MIB
	if $listview_max_file < $LIST_VIEW_MIN_MIB then $listview_max_file = $LIST_VIEW_MIN_MIB
	$listview_allows = KeyBindIniRead($ini_path, $my_name, "listview_allows", $LIST_VIEW_TEXT_EXTENSIONS)
	if $listview_allows = "" then $listview_allows = $LIST_VIEW_TEXT_EXTENSIONS
	$listview_text_exts = $listview_allows
	CommaDelimListToArray($listview_text_exts)
	$show_entire_history = IniReadCheckBoxValue($ini_path, $my_name, "show_entire_history", $OFF)
	TrimRunHistoryFile()

	debug("$abort_hotkey: =>" & $abort_hotkey & "<=", @ScriptLineNumber, 2)
	debug("$record_hotkey: =>" & $record_hotkey & "<=", @ScriptLineNumber, 2)
	debug("$info_file: =>" & $info_file & "<=", @ScriptLineNumber, 2)
	debug("$case_sensitive: =>" & Human($case_sensitive) & "<=", @ScriptLineNumber, 2)
	debug("$fixed_trigger_delay: =>" & Human($fixed_trigger_delay) & "<=", @ScriptLineNumber, 2)
	debug("$notify_on_hooks: =>" & Human($notify_on_hooks) & "<=", @ScriptLineNumber, 2)
	debug("$capslock_info: =>" & Human($capslock_info) & "<=", @ScriptLineNumber, 2)
	debug("$copy_window_info: =>" & Human($copy_window_info) & "<=", @ScriptLineNumber, 2)
	debug("$conflicts_report: =>" & $conflicts_report & "<=", @ScriptLineNumber, 2)
	debug("$sendkey_delay: =>" & $sendkey_delay & "<=", @ScriptLineNumber, 2)
	debug("$sendkeydown_delay: =>" & $sendkeydown_delay & "<=", @ScriptLineNumber, 2)
	debug("$mouse_delay: =>" & $mouse_delay & "<=", @ScriptLineNumber, 2)
	debug("$low_level_hooks: =>" & Human($low_level_hooks) & "<=", @ScriptLineNumber, 2)
	debug("$max_log_size: =>" & $max_log_size & "<=", @ScriptLineNumber, 2)
	debug("$mouse_pos_scheme: =>" & $mouse_pos_scheme & "<=", @ScriptLineNumber, 2)
	debug("$picker_color_format: =>" & $picker_color_format & "<=", @ScriptLineNumber, 2)
	debug("$sequence_count: =>" & $sequence_count & "<=", @ScriptLineNumber, 2)
	debug("$color_add_prefix: =>" & Human($color_add_prefix) & "<=", @ScriptLineNumber, 2)
	debug("$create_color_report: =>" & Human($create_color_report) & "<=", @ScriptLineNumber, 2)
	debug("$color_report_dimensions: =>" & Human($color_report_dimensions) & "<=", @ScriptLineNumber, 2)
	debug("$color_report_to_file: =>" & Human($color_report_to_file) & "<=", @ScriptLineNumber, 2)
	debug("$color_report_file: =>" & $color_report_file & "<=", @ScriptLineNumber, 2)
	debug("$color_to_clipboard: =>" & Human($color_to_clipboard) & "<=", @ScriptLineNumber, 2)
	debug("$open_report_on_sample: =>" & Human($open_report_on_sample) & "<=", @ScriptLineNumber, 2)
	debug("$suspended: =>" & Human($suspended) & "<=", @ScriptLineNumber, 2)
	debug("$do_triggers: =>" & Human($do_triggers) & "<=", @ScriptLineNumber, 2)
	debug("$do_window_triggers: =>" & Human($do_window_triggers) & "<=", @ScriptLineNumber, 2)
	debug("$do_system_triggers: =>" & Human($do_system_triggers) & "<=", @ScriptLineNumber, 2)
	debug("$do_clipboard_triggers: =>" & Human($do_clipboard_triggers) & "<=", @ScriptLineNumber, 2)
	debug("MACHINE trigger_rate: =>" & $trigger_rate & "<=" , @ScriptLineNumber, 2)
	debug("$do_sentinel: =>" & Human($do_sentinel) & "<=", @ScriptLineNumber, 2)
	debug("$random_seed: =>" & $random_seed & "<=", @ScriptLineNumber, 2)
	debug("$block_time: =>" & $block_time & "<=", @ScriptLineNumber, 2)
	debug("$start_with_windows: =>" & Human($start_with_windows) & "<=", @ScriptLineNumber, 2)
	debug("$associate_kc_files: =>" & Human($associate_kc_files) & "<=", @ScriptLineNumber, 2)
	debug("$always_on_top: =>" & Human($always_on_top) & "<=", @ScriptLineNumber, 2)
	debug("$history_on_top: =>" & Human($history_on_top) & "<=", @ScriptLineNumber, 2)
	debug("$max_history_file: =>" & $max_history_file & "<=", @ScriptLineNumber, 2)
	debug("$listview_max_file: =>" & $listview_max_file & "<=", @ScriptLineNumber, 2)
	debug("$listview_allows: =>" & $listview_allows & "<=", @ScriptLineNumber, 2)
	debugPrintArray($triggered_windows, "LOADED $triggered_windows:", @ScriptLineNumber, 3)
endfunc






func ________________________________HOTKEYS()
endfunc



; Determine which keys are set for which apps and build array of $custom_apps
;
func GetListOfKeysToBind()

	debug("GetListOfKeysToBind()   --------------------------------------->", @ScriptLineNumber, 3)

	redim $custom_apps[1]
	redim $known_keys[1]
	redim $known_wheel[1]
	redim $known_click[1]
	$custom_apps[0] = 0
	$known_keys[0] = 0
	$known_wheel[0] = 0
	$known_click[0] = 0
	for $old_reference in MapKeys($hotkey_binding_refs)
		MapRemove($hotkey_binding_refs, $old_reference)
	next

	; Canonicalise any stale HotKey modifier orders (Win "#" last), so no
	; stored HotKey leads with "#" unless Win is its only modifier.
	RepairUnnormalisedHotKeys($ini_path)

	local $raw_custom_apps = KeyBindIniReadSectionNames($ini_path)
	local $section_index, $key_index
	debugPrintArray($raw_custom_apps, "$raw_custom_apps:", @ScriptLineNumber, 3)

	if IsArray($raw_custom_apps) then
		for $section_index = 1 to $raw_custom_apps[0]
			if not StringStripWS($raw_custom_apps[$section_index], $STR_STRIPALL) then continueloop
			if InArray($ignore_sections, $raw_custom_apps[$section_index]) then continueloop
			ArrayAdd($custom_apps, $raw_custom_apps[$section_index], true)
		local $my_section = KeyBindIniReadSection($ini_path, $raw_custom_apps[$section_index])
		debugPrintArray($my_section, $raw_custom_apps[$section_index] & " section:", @ScriptLineNumber, 3)

		if IsArray($my_section) then
			for $key_index = 1 to $my_section[0][0]
			if $my_section[$key_index][0] = "suspended" then continueloop
				local $reference = StringLower($my_section[$key_index][0])
				if not MapExists($hotkey_binding_refs, $reference) then $hotkey_binding_refs[$reference] = 0
				$hotkey_binding_refs[$reference] += 1

				local $collect_key = StripDisabledMarker($my_section[$key_index][0])
				if IsWheelTrigger($collect_key) then
					ArrayAdd($known_wheel, $my_section[$key_index][0], true)
					debug("Adding Wheel Trigger to Database=>" & $my_section[$key_index][0] & "<=" , @ScriptLineNumber, 6)
				elseif IsClickTrigger($collect_key) then
					ArrayAdd($known_click, $my_section[$key_index][0], true)
				else
				ArrayAdd($known_keys, $my_section[$key_index][0], true)
				debug("Adding HotKey to Database=>" & $my_section[$key_index][0] & "<=" , @ScriptLineNumber, 6)
			endif
			next
		endif
		next
	endif

	debugPrintArray($custom_apps, "$custom_apps:", @ScriptLineNumber, 5)

	if not $custom_apps[0] then
		UserDialog($my_name, "NINCOMPOOP!!!" & _
			$MSG_LF & "THIS is why computer intelligence will take over. Machines READ." & $MSG_LF & _
			$MSG_LF & "" & $my_name & ".ini has no HotKey directives in it." & $MSG_LF & _
			$MSG_LF & "Please define (or uncomment) some HotKey directives and reload me!", $USER_DIALOG_OK, default, default, 30)
	endif

	debugPrintArray($known_keys, "$known_keys:", @ScriptLineNumber, 5)
endfunc




; HotKeys.
; We set only the customised HotKeys.
;
func SetHotKeys($refresh_list=false)

	debug("SetHotKeys()   ------------------------------------------------>", @ScriptLineNumber, 3)

	if $refresh_list then GetListOfKeysToBind() ; also creates $custom_apps array

	local $hotkey_count = $known_keys[0]
	local $hotkey_index
	local $shadow_binding = ""
	redim $shadowed_hotkeys[1]
	$shadowed_hotkeys[0] = 0

	for $hotkey_index = 1 to $hotkey_count
		if TriggerDisabled($known_keys[$hotkey_index]) then continueloop
		if HotKeySet($known_keys[$hotkey_index], "HotKeyBindAction") then
			debug("Setting Hotkey " & $known_keys[$hotkey_index] , @ScriptLineNumber, 8)
			continueloop
		endif
		$shadow_binding = BindingForHotKeyForm(HotKeyConflictForm($known_keys[$hotkey_index]))
		debug("HotKey shadowed, kept for retry: " & (IsArray($shadow_binding) ? "[" & $shadow_binding[0] & "] " : "") & FriendlyHotKey($known_keys[$hotkey_index]), @ScriptLineNumber, 1)
		ArrayAdd($shadowed_hotkeys, $known_keys[$hotkey_index])
	next

	debug("Bound " & $hotkey_count & " HotKeys across " & $custom_apps[0] & " apps.", @ScriptLineNumber, 5)

	if $capslock_info = $ON then HotKeySet("{CAPSLOCK}", "ShowWindowInfoTip")
endfunc




; Un-hook from all the custom keys.
;
func UnSetHotKeys()
	debug("UnSetHotKeys()   ----------------------------------------------->", @ScriptLineNumber, 3)
	local $hotkey_count = $known_keys[0]
	local $hotkey_index
	for $hotkey_index = 1 to $hotkey_count
		HotKeySet($known_keys[$hotkey_index])
	next
	if $capslock_info = $ON then HotKeySet("{CAPSLOCK}")
endfunc




; Reports what currently holds the keyboard: every registered HotKey, the
; bind-capture state, the recorder state and the live modifier state. Run
; it the moment keys die;
; the report returns for @ExitValue, so chain Copy(@ExitValue) to paste it.
func DebugInputState()
	local $report = "hotkeys=" & $known_keys[0] & @CRLF
	for $i = 1 to $known_keys[0]
		$report &= $known_keys[$i] & @CRLF
	next
	$report &= "capture=" & ($bind_capture_active ? "yes" : "no") & @CRLF
	$report &= "recorder=" & ($recorder_active ? "yes" : "no") & @CRLF
	$report &= "shadowed=" & $shadowed_hotkeys[0] & @CRLF
	local $shadow_binding = ""
	for $i = 1 to $shadowed_hotkeys[0]
		$shadow_binding = BindingForHotKeyForm(HotKeyConflictForm($shadowed_hotkeys[$i]))
		$report &= (IsArray($shadow_binding) ? "[" & $shadow_binding[0] & "] " : "") & FriendlyHotKey($shadowed_hotkeys[$i]) & @CRLF
	next
	$report &= "suspended=" & ($suspended = $OFF ? "no" : "yes") & @CRLF
	$report &= "mods=" & GetHeldModifierMask(true) & @CRLF
	debug("DebugInputState(): " & @CRLF & $report, @ScriptLineNumber, 1)
	return $report
endfunc




; Prevents Alt menu activation and dispatches a registered keyboard HotKey.
; Reads @HotKeyPressed and the physical Alt state. An Alt HotKey sends
; unassigned key 0xE8 down/up while Alt remains down, preventing its
; release from activating the application menu. Reads/writes the HotKey
; viewer selection and pending queue through the existing dispatch paths.
; Returns 0 after selecting, queueing or running the HotKey. Called for
; each registered keyboard HotKey press; changes no saved settings.
func HotKeyBindAction()

	if StringInStr(@HotKeyPressed, "!") and _IsPressed($VK_MENU) then
		_WinAPI_Keybd_Event($HOTKEY_ALT_MENU_MASK_KEY, 0)
		_WinAPI_Keybd_Event($HOTKEY_ALT_MENU_MASK_KEY, $KEYEVENTF_KEYUP)
	endif

	if $show_hotkeys_open then
		if @HotKeyPressed = "{ESC}" then
			return
		endif

		if @HotKeyPressed <> $show_hotkeys_opening_trigger then
			$show_hotkeys_selected = @HotKeyPressed
			$show_hotkeys_open = false
		endif

		return
	endif

	if $handling_hotkey then
		if $mag_open and @HotKeyPressed = $current_trigger then CloseMouseWin()
		QueuePendingHotKey(@HotKeyPressed)
		return
	endif

	FireHotKey(@HotKeyPressed)
endfunc


; Runs one HotKey press through the dispatch guards. Takes the exact pressed
; key; reads/writes last_hotkey/time and the handling flag, reads
; current_trigger for the Mag special case. Drops repeats of the same key
; inside 50ms. Runs KeyBindAction() synchronously, so a second press during
; a task waits in the pending queue instead of being lost. HotKeyBindAction()
; and DispatchPendingHotKeys() share this; inline and queued presses behave
; identically.
func FireHotKey($pressed_hotkey)
	local $now = TimerInit()
	if $pressed_hotkey = $last_hotkey and TimerDiff($last_hotkey_time) < 50 then return
	$last_hotkey = $pressed_hotkey
	$last_hotkey_time = $now
	$handling_hotkey = true

	debug("HotKeyBindAction()   ------------------------------------------>", @ScriptLineNumber, 3)
	debug("ACTION!!! @HotKeyPressed: =>" & $pressed_hotkey & "<=", @ScriptLineNumber, 4)
	debug("ACTION PRESSED:=>>> XXX >>> XXX >>> XX >>> XX >>> @HotKeyPressed: >>>XXX>>>" & $pressed_hotkey, @ScriptLineNumber, 4)

	$current_trigger = $pressed_hotkey
	debug("NEW $current_trigger =>" & $pressed_hotkey & "<=", @ScriptLineNumber, 2)

	KeyBindAction()
	$handling_hotkey = false
endfunc


; Queues a HotKey press that arrived while a task runs. Takes the exact
; pressed key; reads/writes the pending queue, capped at MAX_PENDING_HOTKEYS
; with further presses dropped silently. Empty keys are refused. Returns true
; after queueing, false when refused. HotKeyBindAction() calls this instead
; of dropping the press; CheckStuff() drains the queue when free.
func QueuePendingHotKey($pressed_hotkey)
	if $pressed_hotkey = "" then return false
	if $pending_hotkeys[0] >= $MAX_PENDING_HOTKEYS then return false
	ArrayAdd($pending_hotkeys, $pressed_hotkey)
	return true
endfunc


; Runs queued HotKey presses in order on the main loop. Takes no parameters;
; reads/writes the pending queue. Each press runs synchronously through the
; same guards as an inline press, so a second Esc fires its ^w as soon as
; the first finishes. Stops the pass while a task runs. Returns true.
func DispatchPendingHotKeys()
	while $pending_hotkeys[0] > 0
		if $handling_hotkey then return true
		local $pressed = $pending_hotkeys[1]
		_ArrayDelete($pending_hotkeys, 1)
		$pending_hotkeys[0] -= 1
		FireHotKey($pressed)
	wend
	return true
endfunc




; ShowHotKeys()
;
; Display the "Current HotKeys" GUI.
; Tap modifier keys to show matching HotKeys. Quite nifty.
; Clicking outside closes it unless fixed (see prefs).
;
func ShowHotKeys()

	if $show_hotkeys_open then
		WinActivate($GUI_show_hotkeys)
		return false
	endif

	local $app_bindings[1][3] = [[0]]
	local $global_bindings[1][3] = [[0]]
	local $foreground_window = WinGetHandle("[ACTIVE]")
	GetCurrentHotKeyBindings($app_bindings, $global_bindings)
	$show_hotkeys_register_edits = $suspended = $OFF

	local const $MIN_WIDTH = 555
	local const $MIN_HEIGHT = 330
	local $dialog_x = Int(WindowPositionCoord(KeyBindIniRead($ini_path, $my_name, "show_hotkeys_x", -1), "x"))
	local $dialog_y = Int(WindowPositionCoord(KeyBindIniRead($ini_path, $my_name, "show_hotkeys_y", -1), "y"))
	local $dialog_width = Int(KeyBindIniRead($ini_path, $my_name, "show_hotkeys_width", 620))
	local $dialog_height = Int(KeyBindIniRead($ini_path, $my_name, "show_hotkeys_height", 440))
	if $dialog_width < $MIN_WIDTH then $dialog_width = $MIN_WIDTH
	if $dialog_height < $MIN_HEIGHT then $dialog_height = $MIN_HEIGHT

	; A local message loop remains responsive when ShowHotKeys() is launched
	; from the Config Editor's Test button callback.
	local $event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $gui_style = BitOr($WS_CAPTION, $WS_SYSMENU, $WS_SIZEBOX)
	$GUI_show_hotkeys = GUICreate("Current HotKeys    (hold down modifiers to highlight matching HotKeys)", $dialog_width, $dialog_height, $dialog_x, $dialog_y, $gui_style, $WS_EX_TOPMOST)

	local $label_app = GUICtrlCreateLabel("App HotKeys:", 12, 8+$SHOW_HOTKEYS_LABEL_DROP, $dialog_width-20, 18)
	local $butt_clear_filter = GUICtrlCreateButton("X", $dialog_width-$SHOW_HOTKEYS_FILTER_CLEAR_RIGHT-$SHOW_HOTKEYS_FILTER_CLEAR_WIDTH, _
		$SHOW_HOTKEYS_FILTER_CLEAR_TOP, $SHOW_HOTKEYS_FILTER_CLEAR_WIDTH, $SHOW_HOTKEYS_FILTER_CLEAR_HEIGHT, BitOr($WS_TABSTOP, $BS_FLAT))
	GUICtrlSetTip(-1, "Clear the current filter.")

	local $input_filter = GUICtrlCreateInput("", $dialog_width-$SHOW_HOTKEYS_FILTER_CLEAR_RIGHT-$SHOW_HOTKEYS_FILTER_CLEAR_WIDTH- _
		$SHOW_HOTKEYS_FILTER_CLEAR_GAP-$SHOW_HOTKEYS_FILTER_INPUT_WIDTH, $SHOW_HOTKEYS_FILTER_INPUT_TOP, _
		$SHOW_HOTKEYS_FILTER_INPUT_WIDTH, $SHOW_HOTKEYS_FILTER_INPUT_HEIGHT)
	local $filter_tip = "Enter some text into the input to filter the lists"
	GUICtrlSetTip(-1, $filter_tip)

	local $label_filter = GUICtrlCreateLabel("Filter:", $dialog_width-$SHOW_HOTKEYS_FILTER_CLEAR_RIGHT-$SHOW_HOTKEYS_FILTER_CLEAR_WIDTH- _
		$SHOW_HOTKEYS_FILTER_CLEAR_GAP-$SHOW_HOTKEYS_FILTER_INPUT_WIDTH-$SHOW_HOTKEYS_FILTER_INPUT_GAP-$SHOW_HOTKEYS_FILTER_LABEL_WIDTH, _
		$SHOW_HOTKEYS_FILTER_LABEL_TOP, $SHOW_HOTKEYS_FILTER_LABEL_WIDTH, $SHOW_HOTKEYS_FILTER_LABEL_HEIGHT)
	GUICtrlSetTip(-1, $filter_tip)

	local $menu_filter = GUICtrlCreateContextMenu($label_filter)
	local $ctxt_case_sensitive_filter = GUICtrlCreateMenuItem("Case-Sensitive filtering", $menu_filter)
	if $case_sensitive_hotkey_filter = $ON then GUICtrlSetState($ctxt_case_sensitive_filter, $GUI_CHECKED)
	local $list_app = GUICtrlCreateListView("HotKeyCommandScope", 10, 28, $dialog_width-20, 150, _
		BitOr($LVS_REPORT, $LVS_SHOWSELALWAYS), BitOr($LVS_EX_FULLROWSELECT, $LVS_EX_GRIDLINES, $WS_EX_CLIENTEDGE))
	local $label_global = GUICtrlCreateLabel("Global HotKeys:", 12, 184, $dialog_width-20, 18)
	local $list_global = GUICtrlCreateListView("HotKeyCommand", 10, 204, $dialog_width-20, 150, _
		BitOr($LVS_REPORT, $LVS_SHOWSELALWAYS), BitOr($LVS_EX_FULLROWSELECT, $LVS_EX_GRIDLINES, $WS_EX_CLIENTEDGE))
	$show_hotkeys_lists[0] = $list_app
	$show_hotkeys_lists[1] = $list_global
	local $menu_app_commands = CreateShowHotKeysContextMenu(0)
	local $menu_global_commands = CreateShowHotKeysContextMenu(1)

	local $splitter = GUICtrlCreateLabel("", 10, 180, $dialog_width-20, $SHOW_HOTKEYS_SPLITTER_HEIGHT, $SS_SUNKEN)
	GUICtrlSetBkColor($splitter, $COLOR_GRAY)
	GUICtrlSetCursor($splitter, $MCID_SIZENS)

	local $buttons[6]
	$buttons[0] = GUICtrlCreateButton("Copy Task", 10, $dialog_height-35, 72, 25, BitOr($WS_TABSTOP, $BS_FLAT))
	$buttons[1] = GUICtrlCreateButton("Edit HotKey", 87, $dialog_height-35, 76, 25, BitOr($WS_TABSTOP, $BS_FLAT))
	$buttons[2] = GUICtrlCreateButton("Delete", 168, $dialog_height-35, 72, 25, BitOr($WS_TABSTOP, $BS_FLAT))
	$buttons[3] = GUICtrlCreateButton("Edit Task", 245, $dialog_height-35, 72, 25, BitOr($WS_TABSTOP, $BS_FLAT))
	$buttons[4] = GUICtrlCreateButton("Run Task", 322, $dialog_height-35, 72, 25, BitOr($WS_TABSTOP, $BS_FLAT))
	$buttons[5] = GUICtrlCreateButton("New HotKey", 399, $dialog_height-35, 78, 25, BitOr($WS_TABSTOP, $BS_FLAT))
	local $butt_close = GUICtrlCreateButton("Close", $dialog_width-73, $dialog_height-35, 63, 25, BitOr($WS_TABSTOP, $BS_FLAT))
	local $fixed_controls[15] = [$label_app, $label_filter, $input_filter, $butt_clear_filter, $list_app, $splitter, _
		$label_global, $list_global, $buttons[0], $buttons[1], $buttons[2], $buttons[3], $buttons[4], $buttons[5], $butt_close]

	for $control in $fixed_controls
		GUICtrlSetResizing($control, $GUI_DOCKALL)
	next

	GUICtrlSetState($input_filter, $GUI_FOCUS)
	SetShowHotKeysButtonState($buttons, false)

	$show_hotkeys_config_changed = false
	$show_hotkeys_app_sort_col = $SHOW_HOTKEYS_SORT_NONE
	$show_hotkeys_global_sort_col = $SHOW_HOTKEYS_SORT_NONE
	local $sense_index
	for $sense_index = 0 to UBound($show_hotkeys_app_sort_sense)-1
		$show_hotkeys_app_sort_sense[$sense_index] = false
	next
	for $sense_index = 0 to UBound($show_hotkeys_global_sort_sense)-1
		$show_hotkeys_global_sort_sense[$sense_index] = false
	next
	LoadListSortPreference($SHOW_HOTKEYS_APP_SORT_PREF, $show_hotkeys_app_sort_sense, $show_hotkeys_app_sort_col, $SHOW_HOTKEYS_APP_SORT_MAX)
	LoadListSortPreference($SHOW_HOTKEYS_GLOBAL_SORT_PREF, $show_hotkeys_global_sort_sense, $show_hotkeys_global_sort_col, $SHOW_HOTKEYS_GLOBAL_SORT_MAX)
	RefreshShowHotKeysLists($list_app, $list_global, $app_bindings, $global_bindings, "", $case_sensitive_hotkey_filter = $ON)
	$show_hotkeys_split_y = 56+($app_bindings[0][0]+2)*17
	LayoutShowHotKeys($label_app, $label_filter, $input_filter, $butt_clear_filter, $list_app, $splitter, $label_global, $list_global, $buttons, $butt_close)

	$show_hotkeys_selected = ""
	$show_hotkeys_opening_trigger = ($handling_hotkey ? $current_trigger : "")
	$show_hotkeys_open = true
	RegisterNotify(GUICtrlGetHandle($show_hotkeys_lists[0]), "ShowHotKeysNotify")
	RegisterNotify(GUICtrlGetHandle($show_hotkeys_lists[1]), "ShowHotKeysNotify")
	GUISetState(@SW_SHOW, $GUI_show_hotkeys)
	PadDialogInputs($GUI_show_hotkeys)

	local $last_width = 0
	local $last_height = 0
	local $show_hotkeys_resize_settle = 0
	local $last_modifiers = -1
	local $last_filter = ""
	local $last_case_sensitive_filter = $case_sensitive_hotkey_filter
	local $active_list = 0
	local $split_dragging = false
	local $buttons_enabled = false
	local $last_selected_binding = Chr(1)
	local $last_drag_cursor_y = -1

	while $show_hotkeys_open

		Sleep(25)

		local $gui_message = GUIGetMsg($GUI_EVENT_ARRAY)
		if IsArray($gui_message) and $gui_message[1] = $GUI_show_hotkeys and _
			($gui_message[0] = $GUI_EVENT_CLOSE or $gui_message[0] = $butt_close) then
			$show_hotkeys_open = false
			continueloop
		endif

		if IsArray($gui_message) and $gui_message[1] = $GUI_show_hotkeys then
			switch $gui_message[0]
				case $buttons[5]
					if NewHotKey("NewHotKey()") then
						GetCurrentHotKeyBindings($app_bindings, $global_bindings, $foreground_window)
						RefreshShowHotKeysLists($list_app, $list_global, $app_bindings, $global_bindings, GUICtrlRead($input_filter), $case_sensitive_hotkey_filter = $ON)
						$active_list = 0
						$buttons_enabled = true
						$last_modifiers = -1
					endif
					WinActivate($GUI_show_hotkeys)

				case $butt_clear_filter
					GUICtrlSetData($input_filter, "")
					GUICtrlSetState($input_filter, $GUI_FOCUS)

				case $ctxt_case_sensitive_filter
					$case_sensitive_hotkey_filter = ($case_sensitive_hotkey_filter = $ON ? $OFF : $ON)
					GUICtrlSetState($ctxt_case_sensitive_filter, _
						($case_sensitive_hotkey_filter = $ON ? $GUI_CHECKED : $GUI_UNCHECKED))
					if $configeditor_open then GUICtrlSetState($ctxt_case_sensitive_hotkey_filter, _
						($case_sensitive_hotkey_filter = $ON ? $GUI_CHECKED : $GUI_UNCHECKED))
					IniWriteCheckBoxValue($ini_path, $my_name, "case_sensitive_hotkey_filter", $case_sensitive_hotkey_filter)
			endswitch
		endif

		if $persistent_hotkey_window = $OFF and not WinActive($GUI_show_hotkeys) then
			$show_hotkeys_open = false
			continueloop
		endif

		if _IsPressed($VK_ESCAPE) then
			; Keep dialog routing active until the key is released.
			while _IsPressed($VK_ESCAPE)
				Sleep(10)
			wend

			$show_hotkeys_selected = ""
			$show_hotkeys_open = false
			continueloop
		endif

		if IsArray($gui_message) and $gui_message[1] = $GUI_show_hotkeys and _
			$gui_message[0] = $GUI_EVENT_SECONDARYUP then TrackShowHotKeysMenu($list_app, $list_global, $menu_app_commands, $menu_global_commands, $active_list, $app_bindings, $global_bindings)

		if IsArray($gui_message) and $active_list then
			switch $gui_message[0]
				case $buttons[0]
					HandleShowHotKeysContextCommand($menu_app_commands[3], $menu_app_commands, $active_list, $app_bindings, $global_bindings)

				case $buttons[1]
					HandleShowHotKeysContextCommand($menu_app_commands[0], $menu_app_commands, $active_list, $app_bindings, $global_bindings)

				case $buttons[2]
					HandleShowHotKeysContextCommand($menu_app_commands[5], $menu_app_commands, $active_list, $app_bindings, $global_bindings)

				case $buttons[3]
					HandleShowHotKeysContextCommand($menu_app_commands[1], $menu_app_commands, $active_list, $app_bindings, $global_bindings)

				case $buttons[4]
					HandleShowHotKeysContextCommand($menu_app_commands[2], $menu_app_commands, $active_list, $app_bindings, $global_bindings)
			endswitch
		endif

		local $filter = GUICtrlRead($input_filter)

		if $filter <> $last_filter or $case_sensitive_hotkey_filter <> $last_case_sensitive_filter then
			RefreshShowHotKeysLists($list_app, $list_global, $app_bindings, $global_bindings, $filter, $case_sensitive_hotkey_filter = $ON)
			$last_filter = $filter
			$last_case_sensitive_filter = $case_sensitive_hotkey_filter
			$active_list = 0
			$buttons_enabled = true
			$last_modifiers = -1
		endif

		local $cursor_info = GUIGetCursorInfo($GUI_show_hotkeys)

		if IsArray($cursor_info) then
			if $cursor_info[2] and ($cursor_info[4] = $list_app or $cursor_info[4] = $list_global) then
				$active_list = $cursor_info[4]
				local $other_list = ($active_list = $list_app ? $list_global : $list_app)
				_GUICtrlListView_SetItemSelected($other_list, -1, false)
			endif

			if not $split_dragging and $cursor_info[4] = $splitter then
				if $cursor_info[2] then
					$split_dragging = true
					$last_drag_cursor_y = $cursor_info[1]
				endif
			endif

			if $split_dragging then
				if $cursor_info[2] then
					if $cursor_info[1] <> $last_drag_cursor_y then
						$last_drag_cursor_y = $cursor_info[1]
						if SetShowHotKeysSplitPosition($cursor_info[1]) then _
							LayoutShowHotKeysDivider($list_app, $splitter, $label_global, $list_global)
					endif
				else
					$split_dragging = false
					$last_drag_cursor_y = -1
					SetShowHotKeysColumnWidths($list_app, true)
					SetShowHotKeysColumnWidths($list_global, false)
				endif
			endif
		endif

		local $app_selection = _GUICtrlListView_GetNextItem($list_app)
		local $global_selection = _GUICtrlListView_GetNextItem($list_global)

		if $active_list = 0 or _GUICtrlListView_GetNextItem($active_list) < 0 then
			if $app_selection >= 0 then
				$active_list = $list_app
			elseif $global_selection >= 0 then
				$active_list = $list_global
			else
				$active_list = 0
			endif
		endif

		local $has_selection = false
		if $active_list then $has_selection = _GUICtrlListView_GetNextItem($active_list) >= 0

		if $has_selection <> $buttons_enabled then
			SetShowHotKeysButtonState($buttons, $has_selection)
			$buttons_enabled = $has_selection
		endif

		local $selected_binding = ""
		if $has_selection then
			local $selected_now = GetSelectedShowHotKeyBinding($active_list)
			if IsArray($selected_now) then $selected_binding = $selected_now[0]
		endif
		if $selected_binding <> $last_selected_binding then
			$last_selected_binding = $selected_binding
			SetToggleMenuText($selected_binding)
		endif

		local $client_size = WinGetClientSize($GUI_show_hotkeys)

		if IsArray($client_size) and ($client_size[0] <> $last_width or $client_size[1] <> $last_height) then
			if $client_size[0] < $MIN_WIDTH or $client_size[1] < $MIN_HEIGHT then
				local $window_size = WinGetPos($GUI_show_hotkeys)
				local $new_width = $window_size[2]
				local $new_height = $window_size[3]
				if $client_size[0] < $MIN_WIDTH then $new_width += $MIN_WIDTH-$client_size[0]
				if $client_size[1] < $MIN_HEIGHT then $new_height += $MIN_HEIGHT-$client_size[1]
				WinMove($GUI_show_hotkeys, "", default, default, $new_width, $new_height)
			endif

			LayoutShowHotKeys($label_app, $label_filter, $input_filter, $butt_clear_filter, $list_app, $splitter, $label_global, $list_global, $buttons, $butt_close)
			_WinAPI_RedrawWindow($GUI_show_hotkeys, 0, 0, BitOr($RDW_INVALIDATE, $RDW_UPDATENOW, $RDW_ALLCHILDREN))
			$client_size = WinGetClientSize($GUI_show_hotkeys)
			$last_width = $client_size[0]
			$last_height = $client_size[1]
			$show_hotkeys_resize_settle = TimerInit()
		elseif IsArray($client_size) and $show_hotkeys_resize_settle <> 0 and TimerDiff($show_hotkeys_resize_settle) >= $EXTERNAL_SETTLE_DELAY then
			; Repaint after external resizers finish moving the window.
			$show_hotkeys_resize_settle = 0
			_WinAPI_RedrawWindow($GUI_show_hotkeys, 0, 0, BitOr($RDW_INVALIDATE, $RDW_ERASE, $RDW_ALLCHILDREN, $RDW_UPDATENOW))
		endif

		local $modifiers = GetHeldModifierMask()

		if $modifiers <> $last_modifiers then
			HighlightShowHotKeys($modifiers)
			$last_modifiers = $modifiers
		endif

	wend

		SaveShowHotKeysDimensions()
		if $show_hotkeys_menu_popups[0] then _GUICtrlMenu_DestroyMenu($show_hotkeys_menu_popups[0])
		if $show_hotkeys_menu_popups[1] then _GUICtrlMenu_DestroyMenu($show_hotkeys_menu_popups[1])
		$show_hotkeys_menu_popups[0] = 0
		$show_hotkeys_menu_popups[1] = 0
		UnregisterNotify(GUICtrlGetHandle($show_hotkeys_lists[0]))
		UnregisterNotify(GUICtrlGetHandle($show_hotkeys_lists[1]))
		GUIDelete($GUI_show_hotkeys)
	$GUI_show_hotkeys = 0
	$show_hotkeys_lists[0] = 0
	$show_hotkeys_lists[1] = 0

	$show_hotkeys_opening_trigger = ""
	AutoItSetOption("GUIOnEventMode", $event_mode)
	AutoItSetOption("GUICoordMode", $coord_mode)
	if $show_hotkeys_config_changed and $configeditor_open then PopulateHotKeyTasksList()

	if $show_hotkeys_selected then
		local $previous_trigger = $current_trigger
		$current_trigger = $show_hotkeys_selected
		$show_hotkeys_selected = ""

		if $foreground_window and WinExists($foreground_window) then
			WinActivate($foreground_window)
			WinWaitActive($foreground_window, "", 1)
		endif

		KeyBindAction()
		$current_trigger = $previous_trigger
	endif

	return true
endfunc

; Helpers
; Builds one Current HotKeys popup menu with fixed command IDs 1 to 6,
; matching the $commands array positions. ID 6 routes the Delete button;
; only 1 to 5 show in the menu, Delete last under a separator. Tracked
; manually on right-click so capture, label and invoke share one call
; stack. Returns the IDs.
func CreateShowHotKeysContextMenu($slot)
	local $menu = _GUICtrlMenu_CreatePopup()
	if not $menu then return SetError(1, 0, 0)
	local $commands[6] = [1, 2, 3, 4, 5, 6]
	_GUICtrlMenu_AddMenuItem($menu, "Edit this HotKey", 1)
	_GUICtrlMenu_AddMenuItem($menu, "Edit this Task", 2)
	_GUICtrlMenu_AddMenuItem($menu, "")
	_GUICtrlMenu_AddMenuItem($menu, "Run this Task", 3)
	_GUICtrlMenu_AddMenuItem($menu, "")
	_GUICtrlMenu_AddMenuItem($menu, "Copy Task to ClipBoard", 4)
	_GUICtrlMenu_AddMenuItem($menu, "")
	_GUICtrlMenu_AddMenuItem($menu, "Disable HotKey", 5)
	_GUICtrlMenu_AddMenuItem($menu, "")
	_GUICtrlMenu_AddMenuItem($menu, "Delete HotKey", 6)
	$show_hotkeys_menu_popups[$slot] = $menu
	return $commands
endfunc



; Runs the Current HotKeys menu choice for the given binding, or the live
; selection when none is passed. The tracked menu captures before anything
; can block, so a later click cannot steal the command; dialog buttons pass
; nothing and act on the live selection. Used by the dialog loop for edit,
; run, copy and toggle.
;
func HandleShowHotKeysContextCommand($command, byref $commands, $list_view, byref $app_bindings, byref $global_bindings, $binding=false)
	if $command <> $commands[0] and $command <> $commands[1] and $command <> $commands[2] and $command <> $commands[3] and $command <> $commands[4] and $command <> $commands[5] then return false

	if not IsArray($binding) then $binding = GetSelectedShowHotKeyBinding($list_view)
	if not IsArray($binding) then return true

	; App bindings carry the friendly scope name for display; the save and
	; conflict-check paths need the raw INI section name.
	local $show_hotkeys_raw_scope = $binding[2]
	if $show_hotkeys_raw_scope <> $GLOBALS then $show_hotkeys_raw_scope = Map($show_hotkeys_raw_scope, false)

	switch $command
		case $commands[0]
			local $new_hotkey = AddEditHotKey("", $binding[0], false, true, true, $GUI_show_hotkeys, $show_hotkeys_raw_scope)
			if not $new_hotkey or $new_hotkey = $binding[0] then return true

			if not WriteShowHotKeyBinding($show_hotkeys_raw_scope, $binding[0], $new_hotkey, $binding[1]) then
				UserDialog($my_name, "The HotKey could not be saved.", $USER_DIALOG_OK)
				return true
			endif

			UpdateShowHotKeySourceBinding($app_bindings, $global_bindings, $binding, $new_hotkey, $binding[1])
			UpdateShowHotKeyBinding($list_view, $binding, $new_hotkey, $binding[1])
			ApplyShowHotKeysSort($show_hotkeys_lists[0], $show_hotkeys_lists[1])
			$show_hotkeys_config_changed = true

		case $commands[1]
			local $new_task = EditTaskValue($binding[1], $HOTKEY, $GUI_show_hotkeys, $binding[0])
			if @error or $new_task == $binding[1] then return true

			if not WriteShowHotKeyBinding($show_hotkeys_raw_scope, $binding[0], $binding[0], $new_task) then
				UserDialog($my_name, "The Task could not be saved.", $USER_DIALOG_OK)
				return true
			endif

			UpdateShowHotKeySourceBinding($app_bindings, $global_bindings, $binding, $binding[0], $new_task)
			UpdateShowHotKeyBinding($list_view, $binding, $binding[0], $new_task)
			ApplyShowHotKeysSort($show_hotkeys_lists[0], $show_hotkeys_lists[1])
			$show_hotkeys_config_changed = true

		case $commands[2]
			$show_hotkeys_selected = $binding[0]
			$show_hotkeys_open = false

		case $commands[3]
			ClipPut($binding[1])

		case $commands[4]
			local $toggle_scope = $binding[2]
			if $toggle_scope <> $GLOBALS then $toggle_scope = Map($binding[2], false)
			local $toggled_trigger = ToggleTriggerEnabled($toggle_scope, $binding[0])
			if $toggled_trigger = "" then return true
			UpdateShowHotKeySourceBinding($app_bindings, $global_bindings, $binding, $toggled_trigger, $binding[1])
			UpdateShowHotKeyBinding($list_view, $binding, $toggled_trigger, $binding[1])
			SetTriggerRowColor($show_hotkeys_rows[$binding[3]][1], $toggled_trigger)
			$show_hotkeys_config_changed = true

		case $commands[5]
			if not DeleteShowHotKeyBinding($app_bindings, $global_bindings, $binding) then return true
	endswitch

	return true
endfunc




; Deletes one HotKey binding from the ini (backed up first), the source
; arrays, the rows cache and the list, then rebinds. Used by the dialog
; Delete button and menu item. Returns true when dropped.
func DeleteShowHotKeyBinding(byref $app_bindings, byref $global_bindings, $binding)
	local $delete_choices[3] = [2, "Yes, delete it", "No, keep it"]
	if UserDialog("Delete HotKey?", "Delete '" & MapHotKey($binding[0]) & "' from '" & $binding[2] & "'?", _
		$delete_choices, default, default, 0, true, true, false, $HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, _
		$ini_path, $my_name, true, false, "", 0, $GUI_show_hotkeys, 2, "Don't ask about deleting HotKeys again") <> 1 then return false
	local $delete_scope = $binding[2]
	if $delete_scope <> $GLOBALS then $delete_scope = Map($binding[2], false)
	if not SaveHotKeyBinding($delete_scope, $binding[0], "", "") then
		UserDialog($my_name, "The HotKey could not be deleted.", $USER_DIALOG_OK)
		return false
	endif
	if $binding[2] = $GLOBALS then
		for $binding_index = 1 to $global_bindings[0][0]
			if $global_bindings[$binding_index][0] = $binding[0] then
				for $i = $binding_index to $global_bindings[0][0]-1
					$global_bindings[$i][0] = $global_bindings[$i+1][0]
					$global_bindings[$i][1] = $global_bindings[$i+1][1]
					$global_bindings[$i][2] = $global_bindings[$i+1][2]
				next
				$global_bindings[0][0] -= 1
				redim $global_bindings[$global_bindings[0][0]+1][3]
				exitloop
			endif
		next
	else
		for $binding_index = 1 to $app_bindings[0][0]
			if $app_bindings[$binding_index][0] = $binding[0] and $app_bindings[$binding_index][2] = $binding[2] then
				for $i = $binding_index to $app_bindings[0][0]-1
					$app_bindings[$i][0] = $app_bindings[$i+1][0]
					$app_bindings[$i][1] = $app_bindings[$i+1][1]
					$app_bindings[$i][2] = $app_bindings[$i+1][2]
				next
				$app_bindings[0][0] -= 1
				redim $app_bindings[$app_bindings[0][0]+1][3]
				exitloop
			endif
		next
	endif
	GUICtrlDelete($show_hotkeys_rows[$binding[3]][1])
	for $i = $binding[3] to $show_hotkeys_rows[0][0]-1
		$show_hotkeys_rows[$i][0] = $show_hotkeys_rows[$i+1][0]
		$show_hotkeys_rows[$i][1] = $show_hotkeys_rows[$i+1][1]
		$show_hotkeys_rows[$i][2] = $show_hotkeys_rows[$i+1][2]
		$show_hotkeys_rows[$i][3] = $show_hotkeys_rows[$i+1][3]
		$show_hotkeys_rows[$i][4] = $show_hotkeys_rows[$i+1][4]
	next
	$show_hotkeys_rows[0][0] -= 1
	redim $show_hotkeys_rows[$show_hotkeys_rows[0][0]+1][5]
	ApplyHotKeyBindingChange($delete_scope, $binding[0], "")
	$show_hotkeys_config_changed = true
	return true
endfunc


; Updates the in-memory binding after a HotKey edit is saved.
; Used by the Current HotKeys dialog to avoid a full reload.
;
func UpdateShowHotKeySourceBinding(byref $app_bindings, byref $global_bindings, byref $binding, $trigger, $task)

	if $binding[2] = $GLOBALS then
		for $binding_index = 1 to $global_bindings[0][0]
			if $global_bindings[$binding_index][0] = $binding[0] then
				$global_bindings[$binding_index][0] = $trigger
				$global_bindings[$binding_index][1] = $task
				exitloop
			endif
		next
	else
		for $binding_index = 1 to $app_bindings[0][0]
			if $app_bindings[$binding_index][0] = $binding[0] and $app_bindings[$binding_index][2] = $binding[2] then
				$app_bindings[$binding_index][0] = $trigger
				$app_bindings[$binding_index][1] = $task
				exitloop
			endif
		next
	endif
endfunc


; Returns the binding behind the selected Current HotKeys row.
; Used by context menus and buttons; false when none.
;
func GetSelectedShowHotKeyBinding($list_view)
	local $selected_index = _GUICtrlListView_GetNextItem($list_view)
	if $selected_index < 0 then return false
	local $item_control = _GUICtrlListView_GetItemParam($list_view, $selected_index)

	for $row_index = 1 to $show_hotkeys_rows[0][0]
		if $show_hotkeys_rows[$row_index][1] = $item_control then
			local $binding[5] = [$show_hotkeys_rows[$row_index][0], $show_hotkeys_rows[$row_index][3], _
				$show_hotkeys_rows[$row_index][4], $row_index, $selected_index]
			return $binding
		endif
	next

	return false
endfunc




; Selects the Current HotKeys row under a right-click. Sets the active list
; and clears the other one, mirroring left-clicks. Returns true when a row
; was selected.
func SelectShowHotKeysRightRow($list_app, $list_global, byref $active_list)
	local $hit_app = _GUICtrlListView_SubItemHitTest(GUICtrlGetHandle($list_app))
	if IsArray($hit_app) and $hit_app[0] >= 0 then
		$active_list = $list_app
		_GUICtrlListView_SetItemSelected($list_global, -1, false)
		_GUICtrlListView_SetItemSelected($list_app, -1, false)
		_GUICtrlListView_SetItemSelected($list_app, $hit_app[0])
		return true
	endif
	local $hit_global = _GUICtrlListView_SubItemHitTest(GUICtrlGetHandle($list_global))
	if IsArray($hit_global) and $hit_global[0] >= 0 then
		$active_list = $list_global
		_GUICtrlListView_SetItemSelected($list_app, -1, false)
		_GUICtrlListView_SetItemSelected($list_global, -1, false)
		_GUICtrlListView_SetItemSelected($list_global, $hit_global[0])
		return true
	endif
	return false
endfunc




; Labels both toggle menu items for one trigger string.
; Runs right before each manual track, so the open menu always matches its row.
func SetToggleMenuText($trigger)
	local $toggle_menu_text = "Disable HotKey"
	if TriggerDisabled($trigger) then $toggle_menu_text = "Enable HotKey"
	_GUICtrlMenu_SetItemText($show_hotkeys_menu_popups[0], 5, $toggle_menu_text, false)
	_GUICtrlMenu_SetItemText($show_hotkeys_menu_popups[1], 5, $toggle_menu_text, false)
endfunc




; Right-clicks a Current HotKeys list: selects the row under the cursor,
; labels the toggle for it, then tracks a popup menu and runs the choice at
; once. Capture, label and invoke share one call stack, so a later click can
; never steal the command. Returns the command result, or false.
func TrackShowHotKeysMenu($list_app, $list_global, $menu_app, $menu_global, byref $active_list, byref $app_bindings, byref $global_bindings)
	if not SelectShowHotKeysRightRow($list_app, $list_global, $active_list) then return false
	local $binding = GetSelectedShowHotKeyBinding($active_list)
	if not IsArray($binding) then return false
	SetToggleMenuText($binding[0])
	local $popup_slot = 1
	local $list_commands = $menu_global
	if $active_list = $list_app then
		$popup_slot = 0
		$list_commands = $menu_app
	endif
	local $menu = $show_hotkeys_menu_popups[$popup_slot]
	local $mouse = MouseGetPos()
	local $foreground_window = WinGetHandle("[ACTIVE]")
	local $menu_window = GUICreate("", 1, 1, $mouse[0], $mouse[1], $WS_POPUP, $WS_EX_TOOLWINDOW)
	GUISetState(@SW_SHOW, $menu_window)
	_WinAPI_SetForegroundWindow($menu_window)
	if not WinActive($menu_window) then WinActivate($menu_window)
	if not WinActive($menu_window) then
		GUIDelete($menu_window)
		return false
	endif
	local $pause_mouse_hook = IsClickTrigger($current_trigger) and $low_level_hooks = $ON
	local $restart_hooks = false
	if $pause_mouse_hook then $restart_hooks = DialogHooksSuspend(false)
	local $picked = _GUICtrlMenu_TrackPopupMenu($menu, $menu_window, $mouse[0], $mouse[1], $MENU_ALIGN_LEFT, $MENU_ALIGN_TOP, $MENU_RETURN_COMMAND)
	GUIDelete($menu_window)
	if $picked < 1 or $picked > 6 then
		if $pause_mouse_hook then DialogHooksResume($restart_hooks, false)
		return false
	endif
	if $foreground_window then WinActivate($foreground_window)
	local $result = HandleShowHotKeysContextCommand($picked, $list_commands, $active_list, $app_bindings, $global_bindings, $binding)
	if $pause_mouse_hook then DialogHooksResume($restart_hooks, false)
	return $result
endfunc


; Refreshes the cached row and list text after an edit.
; Used with the source update so the dialog shows new values.
;
func UpdateShowHotKeyBinding($list_view, byref $binding, $trigger, $task)
	$show_hotkeys_rows[$binding[3]][0] = $trigger
	$show_hotkeys_rows[$binding[3]][2] = GetHotKeyModifierMask($trigger)
	$show_hotkeys_rows[$binding[3]][3] = $task
	_GUICtrlListView_SetItemText($list_view, $binding[4], MapHotKey($trigger), 0)
	_GUICtrlListView_SetItemText($list_view, $binding[4], $task, 1)
	SetShowHotKeysColumnWidths($list_view, $list_view = $show_hotkeys_lists[0])
endfunc




; Saves Current HotKeys edits through the shared binding writer. Takes the raw
; scope, old and new keys and task; preserves a disabled source state. Returns
; false if saving fails, otherwise refreshes runtime bindings and returns true.
; The dialog updates its own row after success.
func WriteShowHotKeyBinding($scope, $old_trigger, $new_trigger, $task)
	if TriggerDisabled($old_trigger) then $new_trigger = AddDisabledMarker($new_trigger)
	if not SaveHotKeyBinding($scope, $old_trigger, $new_trigger, $task) then return false
	ApplyHotKeyBindingChange($scope, $old_trigger, $new_trigger)
	return true
endfunc




; Sort list when column header is clicked.
;
func ShowHotKeysNotify($window_handle, $message_id, $control_id, $message_data)

	#forceref $window_handle, $message_id, $control_id

	local $notify_header = DllStructCreate($tagNMHDR, $message_data)
	if DllStructGetData($notify_header, "Code") <> $LVN_COLUMNCLICK then return $GUI_RUNDEFMSG

	local $notify_data = DllStructCreate($tagNMLISTVIEW, $message_data)
	local $column = DllStructGetData($notify_data, "SubItem")
	local $list_view_handle = HWnd(DllStructGetData($notify_header, "hWndFrom"))

	switch $list_view_handle
		case GUICtrlGetHandle($show_hotkeys_lists[0])
			if $column >= 0 and $column < $SHOW_HOTKEYS_APP_SORT_COLUMN_COUNT then
				$show_hotkeys_app_sort_col = $column
				_GUICtrlListView_SimpleSort($show_hotkeys_lists[0], $show_hotkeys_app_sort_sense, $column)
				SaveListSortPreference($SHOW_HOTKEYS_APP_SORT_PREF, $column, $show_hotkeys_app_sort_sense)
			endif

		case GUICtrlGetHandle($show_hotkeys_lists[1])
			if $column >= 0 and $column < $SHOW_HOTKEYS_GLOBAL_SORT_COLUMN_COUNT then
				$show_hotkeys_global_sort_col = $column
				_GUICtrlListView_SimpleSort($show_hotkeys_lists[1], $show_hotkeys_global_sort_sense, $column)
				SaveListSortPreference($SHOW_HOTKEYS_GLOBAL_SORT_PREF, $column, $show_hotkeys_global_sort_sense)
			endif
	endswitch

	return $GUI_RUNDEFMSG
endfunc



; Reapplies the saved sorts to the app and global lists.
; Used after the lists are rebuilt, filtered or edited.
;
func ApplyShowHotKeysSort($list_app, $list_global)
	if $show_hotkeys_app_sort_col >= 0 then
		$show_hotkeys_app_sort_sense[$show_hotkeys_app_sort_col] = not $show_hotkeys_app_sort_sense[$show_hotkeys_app_sort_col]
		_GUICtrlListView_SimpleSort($list_app, $show_hotkeys_app_sort_sense, $show_hotkeys_app_sort_col, false)
		$show_hotkeys_app_sort_sense[$show_hotkeys_app_sort_col] = not $show_hotkeys_app_sort_sense[$show_hotkeys_app_sort_col]
	endif
	if $show_hotkeys_global_sort_col >= 0 then
		$show_hotkeys_global_sort_sense[$show_hotkeys_global_sort_col] = not $show_hotkeys_global_sort_sense[$show_hotkeys_global_sort_col]
		_GUICtrlListView_SimpleSort($list_global, $show_hotkeys_global_sort_sense, $show_hotkeys_global_sort_col, false)
		$show_hotkeys_global_sort_sense[$show_hotkeys_global_sort_col] = not $show_hotkeys_global_sort_sense[$show_hotkeys_global_sort_col]
	endif
	return true
endfunc


func CloseShowHotKeys()
	$show_hotkeys_open = false
endfunc





; Builds the application and Global rows for Current HotKeys without activating
; another window. Replaces the counted contents of both output arrays using
; known_keys, known_wheel, known_click and custom_apps. A zero window selects
; the foreground scopes; a supplied HWND selects scopes matching that window, so
; wizard completion can refresh the original application. Reads ini_path and
; mappings; returns no value.
func GetCurrentHotKeyBindings(byref $app_bindings, byref $global_bindings, $window=0)
	$app_bindings[0][0] = 0
	$global_bindings[0][0] = 0

	UpdateMappings()
	local $all_triggers[1] = [0]
	local $active_scopes[1] = [0]
	local $trigger_index, $app_index, $scope_index

	for $trigger_index = 1 to $known_keys[0]
		ArrayAdd($all_triggers, $known_keys[$trigger_index], true)
	next

	for $trigger_index = 1 to $known_wheel[0]
		ArrayAdd($all_triggers, $known_wheel[$trigger_index], true)
	next

	for $trigger_index = 1 to $known_click[0]
		ArrayAdd($all_triggers, $known_click[$trigger_index], true)
	next

	; Resolve matching foreground scopes once.
	; Doing this inside the trigger loop makes large configurations appear to hang.
	for $app_index = 1 to $custom_apps[0]
		if $custom_apps[$app_index] = $GLOBALS then continueloop
		if ShowHotKeyScopeIsActive($custom_apps[$app_index], $window) then ArrayAdd($active_scopes, $app_index)
	next

	; Read the needed sections in one file pass.
	; Per-section reads re-parse the whole file and stall large configurations.
	local $wanted[1] = [0]
	for $scope_index = 1 to $active_scopes[0]
		ArrayAdd($wanted, $custom_apps[$active_scopes[$scope_index]], true)
	next
	ArrayAdd($wanted, $GLOBALS, true)
	local $section_cache = KeyBindIniReadWantedSections($ini_path, $wanted)

	for $trigger_index = 1 to $all_triggers[0]
		local $trigger = $all_triggers[$trigger_index]
		local $overridden = false

		for $scope_index = 1 to $active_scopes[0]
			$app_index = $active_scopes[$scope_index]
			local $app_task = ReadIniSnapshotField($section_cache, $custom_apps[$app_index], $trigger, "")
			if $app_task = "" then continueloop
			$overridden = true
			if $app_task <> "-" then AddShowHotKeyBinding($app_bindings, $trigger, $app_task, Map($custom_apps[$app_index], true))
			exitloop
		next

		if $overridden then continueloop

		local $global_task = ReadIniSnapshotField($section_cache, $GLOBALS, $trigger, "")
		if $global_task <> "" then AddShowHotKeyBinding($global_bindings, $trigger, $global_task, $GLOBALS)
	next
endfunc



; Determines whether a HotKey application scope matches the relevant window.
; Takes a raw scope and optional HWND; zero checks the foreground window,
; otherwise checks that specific window without activating it. Reads and
; restores the window catcher match mode. Returns a nonzero HWND or true for a
; match, otherwise false or zero. Current HotKeys calls this once per
; application scope.
func ShowHotKeyScopeIsActive($scope, $window=0)

	local $window_title = $scope
	local $exact_match = false

	if StringLeft($window_title, 1) = "|" then
		CLT($window_title, "|")
		$exact_match = true
	endif

	GetWindowTimings($window_title)
	SwitchClassBraces($window_title)
	local $previous_matchmode = SetCatcherMode($exact_match)
	local $is_active = WinActive($window_title)
	if $window then
		$is_active = false
		local $matches = WinList($window_title)
		for $i = 1 to $matches[0][0]
			if $matches[$i][1] = $window then $is_active = true
		next
	endif
	ResetCatcher($previous_matchmode)
	return $is_active
endfunc




; Appends one trigger, task and scope row to a binding array.
; Used while building the Current HotKeys data.
;
func AddShowHotKeyBinding(byref $bindings, $trigger, $task, $scope)
	$bindings[0][0] += 1
	redim $bindings[$bindings[0][0]+1][3]
	$bindings[$bindings[0][0]][0] = $trigger
	$bindings[$bindings[0][0]][1] = $task
	$bindings[$bindings[0][0]][2] = $scope
endfunc


; Rebuilds both Current HotKeys lists from the bindings.
; Used on open and whenever the filter text changes.
;
func RefreshShowHotKeysLists($list_app, $list_global, byref $app_bindings, byref $global_bindings, $filter, $case_sensitive)

	for $row_index = 1 to $show_hotkeys_rows[0][0]
		GUICtrlDelete($show_hotkeys_rows[$row_index][1])
	next

	_GUICtrlListView_DeleteAllItems($list_app)
	_GUICtrlListView_DeleteAllItems($list_global)
	redim $show_hotkeys_rows[1][5]
	$show_hotkeys_rows[0][0] = 0
	PopulateShowHotKeysList($list_app, $app_bindings, true, $filter, $case_sensitive)
	PopulateShowHotKeysList($list_global, $global_bindings, false, $filter, $case_sensitive)
	SetShowHotKeysColumnWidths($list_app, true)
	SetShowHotKeysColumnWidths($list_global, false)
	ApplyShowHotKeysSort($list_app, $list_global)
endfunc


; Adds matching bindings to one Current HotKeys list.
; Used by refresh; keeps row cache, colors and masks.
;
func PopulateShowHotKeysList($list_view, byref $bindings, $show_scope=false, $filter="", $case_sensitive=false)

	for $binding_index = 1 to $bindings[0][0]
		local $friendly_hotkey = MapHotKey($bindings[$binding_index][0])
		if $filter <> "" and not StringInStr($friendly_hotkey, $filter, $case_sensitive) and _
			not StringInStr($bindings[$binding_index][1], $filter, $case_sensitive) and _
			not StringInStr($bindings[$binding_index][2], $filter, $case_sensitive) then continueloop
		local $item_data = $friendly_hotkey & Chr(30) & $bindings[$binding_index][1]
		if $show_scope then $item_data &= Chr(30) & $bindings[$binding_index][2]
		local $item = GUICtrlCreateListViewItem($item_data, $list_view)
		$show_hotkeys_rows[0][0] += 1
		redim $show_hotkeys_rows[$show_hotkeys_rows[0][0]+1][5]
		$show_hotkeys_rows[$show_hotkeys_rows[0][0]][0] = $bindings[$binding_index][0]
		$show_hotkeys_rows[$show_hotkeys_rows[0][0]][1] = $item
		SetTriggerRowColor($item, $bindings[$binding_index][0])
		$show_hotkeys_rows[$show_hotkeys_rows[0][0]][2] = GetHotKeyModifierMask($bindings[$binding_index][0])
		$show_hotkeys_rows[$show_hotkeys_rows[0][0]][3] = $bindings[$binding_index][1]
		$show_hotkeys_rows[$show_hotkeys_rows[0][0]][4] = $bindings[$binding_index][2]
	next
endfunc


; Positions every Current HotKeys control for the client size.
; Used on open and resize; then sizes the list columns.
;
func LayoutShowHotKeys($label_app, $label_filter, $input_filter, $butt_clear_filter, $list_app, $splitter, $label_global, $list_global, byref $buttons, $butt_close)

	local $client_size = WinGetClientSize($GUI_show_hotkeys)
	if not IsArray($client_size) then return false
	local $clear_left = $client_size[0]-$SHOW_HOTKEYS_FILTER_CLEAR_RIGHT-$SHOW_HOTKEYS_FILTER_CLEAR_WIDTH
	local $input_left = $clear_left-$SHOW_HOTKEYS_FILTER_CLEAR_GAP-$SHOW_HOTKEYS_FILTER_INPUT_WIDTH
	local $filter_label_left = $input_left-$SHOW_HOTKEYS_FILTER_INPUT_GAP-$SHOW_HOTKEYS_FILTER_LABEL_WIDTH
	GUICtrlSetPos($label_app, 12, 8+$SHOW_HOTKEYS_LABEL_DROP, $filter_label_left-17, 18)
	GUICtrlSetPos($label_filter, $filter_label_left, $SHOW_HOTKEYS_FILTER_LABEL_TOP, _
		$SHOW_HOTKEYS_FILTER_LABEL_WIDTH, $SHOW_HOTKEYS_FILTER_LABEL_HEIGHT)
	GUICtrlSetPos($input_filter, $input_left, $SHOW_HOTKEYS_FILTER_INPUT_TOP, _
		$SHOW_HOTKEYS_FILTER_INPUT_WIDTH, $SHOW_HOTKEYS_FILTER_INPUT_HEIGHT)
	GUICtrlSetPos($butt_clear_filter, $clear_left, $SHOW_HOTKEYS_FILTER_CLEAR_TOP, _
		$SHOW_HOTKEYS_FILTER_CLEAR_WIDTH, $SHOW_HOTKEYS_FILTER_CLEAR_HEIGHT)
	LayoutShowHotKeysDivider($list_app, $splitter, $label_global, $list_global)
	GUICtrlSetPos($buttons[0], 10, $client_size[1]-35, 72, 25)
	GUICtrlSetPos($buttons[1], 87, $client_size[1]-35, 76, 25)
	GUICtrlSetPos($buttons[2], 168, $client_size[1]-35, 72, 25)
	GUICtrlSetPos($buttons[3], 245, $client_size[1]-35, 72, 25)
	GUICtrlSetPos($buttons[4], 322, $client_size[1]-35, 72, 25)
	GUICtrlSetPos($buttons[5], 399, $client_size[1]-35, 78, 25)
	GUICtrlSetPos($butt_close, $client_size[0]-73, $client_size[1]-35, 63, 25)
	SetShowHotKeysColumnWidths($list_app, true)
	SetShowHotKeysColumnWidths($list_global, false)
	return true
endfunc


; Moves both lists around the draggable splitter position.
; Used by layout and while the splitter is dragged.
;
func LayoutShowHotKeysDivider($list_app, $splitter, $label_global, $list_global)

	local $client_size = WinGetClientSize($GUI_show_hotkeys)
	if not IsArray($client_size) then return false
	local $list_width = $client_size[0]-($SHOW_HOTKEYS_SIDE_MARGIN*2)
	local $content_bottom = $client_size[1]-$SHOW_HOTKEYS_CONTENT_BOTTOM_MARGIN
	SetShowHotKeysSplitPosition($show_hotkeys_split_y)
	local $global_label_top = $show_hotkeys_split_y+$SHOW_HOTKEYS_SPLITTER_HEIGHT+$SHOW_HOTKEYS_SPLITTER_GAP
	local $global_list_top = $global_label_top+$SHOW_HOTKEYS_GLOBAL_LIST_OFFSET
	local $global_list_height = SnapShowHotKeysListHeight($list_global, $content_bottom-$global_list_top)
	; Keep AutoIt's stored control positions consistent with the native
	; rectangles used when Windows resizes the dialog.
	GUICtrlSetPos($list_app, $SHOW_HOTKEYS_SIDE_MARGIN, $SHOW_HOTKEYS_APP_LIST_TOP, $list_width, _
		$show_hotkeys_split_y-$SHOW_HOTKEYS_APP_LIST_TOP-$SHOW_HOTKEYS_APP_LIST_SPLITTER_GAP)
	GUICtrlSetPos($splitter, $SHOW_HOTKEYS_SIDE_MARGIN, $show_hotkeys_split_y, $list_width, $SHOW_HOTKEYS_SPLITTER_HEIGHT)
	GUICtrlSetPos($label_global, $SHOW_HOTKEYS_SIDE_MARGIN, $global_label_top+$SHOW_HOTKEYS_LABEL_DROP, $list_width, $SHOW_HOTKEYS_GLOBAL_LABEL_HEIGHT)
	GUICtrlSetPos($list_global, $SHOW_HOTKEYS_SIDE_MARGIN, $global_list_top, $list_width, $global_list_height)
	return true
endfunc




; Trim a Current HotKeys list height down to whole rows, so the last visible
; item is never cut off part-way down the list.
;
func SnapShowHotKeysListHeight($list_view, $height)

	if $height <= 0 then return $height
	if _GUICtrlListView_GetItemCount($list_view) <= 0 then return $height
	local $header_rect = _GUICtrlHeader_GetItemRect(_GUICtrlListView_GetHeader($list_view), 0)
	if not IsArray($header_rect) then return $height
	local $header_height = $header_rect[3]-$header_rect[1]
	if $header_height <= 0 then return $height
	local $top_index = _GUICtrlListView_GetTopIndex($list_view)
	if $top_index < 0 then $top_index = 0
	local $item_rect = _GUICtrlListView_GetItemRect($list_view, $top_index)
	if not IsArray($item_rect) then return $height
	local $item_height = $item_rect[3]-$item_rect[1]

	if _GUICtrlListView_GetItemCount($list_view) > $top_index+1 then
		local $next_rect = _GUICtrlListView_GetItemRect($list_view, $top_index+1)
		if IsArray($next_rect) then $item_height = $next_rect[1]-$item_rect[1]
	endif

	if $item_height <= 0 then return $height
	local $list_position = ControlGetPos($GUI_show_hotkeys, "", $list_view)
	if not IsArray($list_position) then return $height
	local $borders = $list_position[3]-_WinAPI_GetClientHeight(GUICtrlGetHandle($list_view))
	local $rows = Int(($height-$borders-$header_height)/$item_height)
	if $rows < 1 then $rows = 1
	return $borders+$header_height+($rows*$item_height)
endfunc


; Clamps the splitter height and stores it for the dialog.
; Used by layout and drag; false when nothing changed.
;
func SetShowHotKeysSplitPosition($split_y)

	local $client_size = WinGetClientSize($GUI_show_hotkeys)
	if not IsArray($client_size) then return false
	local $content_bottom = $client_size[1]-$SHOW_HOTKEYS_CONTENT_BOTTOM_MARGIN
	if $split_y < $SHOW_HOTKEYS_SPLITTER_MIN_Y then $split_y = $SHOW_HOTKEYS_SPLITTER_MIN_Y
	if $split_y > $content_bottom-$SHOW_HOTKEYS_GLOBAL_MIN_BLOCK_HEIGHT then _
		$split_y = $content_bottom-$SHOW_HOTKEYS_GLOBAL_MIN_BLOCK_HEIGHT
	if $split_y = $show_hotkeys_split_y then return false
	$show_hotkeys_split_y = $split_y
	return true
endfunc


; Autosizes list columns with minimums and fills the width.
; Used after populate and layout; allows for the scrollbar.
;
func SetShowHotKeysColumnWidths($list_view, $has_scope)

	local $last_column = ($has_scope ? 2 : 1)
	local $fill_min = ($has_scope ? 60 : 100)

	for $column = $last_column to 0 step -1
		_GUICtrlListView_SetColumnWidth($list_view, $column, $LVSCW_AUTOSIZE)
	next

	if _GUICtrlListView_GetColumnWidth($list_view, 0) < 125 then _GUICtrlListView_SetColumnWidth($list_view, 0, 125)
	if _GUICtrlListView_GetColumnWidth($list_view, 1) < 100 then _GUICtrlListView_SetColumnWidth($list_view, 1, 100)
	if $has_scope and _GUICtrlListView_GetColumnWidth($list_view, 2) < 60 then _GUICtrlListView_SetColumnWidth($list_view, 2, 60)

	local $fitted = FitListColumnsToWidth($list_view, $last_column, $GUI_show_hotkeys)
	if _GUICtrlListView_GetColumnWidth($list_view, $last_column) < $fill_min then _GUICtrlListView_SetColumnWidth($list_view, $last_column, $fill_min)
	return $fitted
endfunc


; Enables selection-dependent actions while allowing new HotKeys without a
; selection. Takes the six Current HotKeys buttons and a Boolean enabled state.
; Updates the first five controls; the New HotKey button remains enabled.
; Returns no value and reads no globals.
func SetShowHotKeysButtonState(byref $buttons, $enabled)

	local $state = ($enabled ? $GUI_ENABLE : $GUI_DISABLE)

	for $i = 0 to 4
		GUICtrlSetState($buttons[$i], $state)
	next
endfunc


; Returns a bit mask for the leading modifiers in a trigger.
; Used to highlight rows while modifiers are held down.
;
func GetHotKeyModifierMask($trigger)
	local $mask = 0
	for $character_index = 1 to StringLen($trigger)
		switch StringMid($trigger, $character_index, 1)
			case "^"
				$mask = BitOr($mask, 1)
			case "!"
				$mask = BitOr($mask, 2)
			case "+"
				$mask = BitOr($mask, 4)
			case "#"
				$mask = BitOr($mask, 8)
			case else
				exitloop
		endswitch
	next
	return $mask
endfunc


; Returns a bit mask for the modifiers held down right now.
; Used to highlight matching rows in the dialog. Pass true for the
; HotKey-style prefix string instead, used by the mouse callbacks.
;
func GetHeldModifierMask($prefix_mode = false)
	local $ctrl = _IsPressed($VK_CONTROL)
	local $alt = _IsPressed($VK_MENU)
	local $shift = _IsPressed($VK_SHIFT)
	local $win = _IsPressed($VK_LWIN) or _IsPressed($VK_RWIN)
	if $prefix_mode then
		local $prefix = ""
		if $ctrl then $prefix &= "^"
		if $alt then $prefix &= "!"
		if $shift then $prefix &= "+"
		if $win then $prefix &= "#"
		return $prefix
	endif
	local $mask = 0
	if $ctrl then $mask = BitOr($mask, 1)
	if $alt then $mask = BitOr($mask, 2)
	if $shift then $mask = BitOr($mask, 4)
	if $win then $mask = BitOr($mask, 8)
	return $mask
endfunc



; Recolor the Current HotKeys rows for held modifiers.
; All colors are explicit; default does not clear a row that was highlighted.
func HighlightShowHotKeys($modifiers)

	for $row_index = 1 to $show_hotkeys_rows[0][0]
		if $modifiers and $show_hotkeys_rows[$row_index][2] = $modifiers then
			GUICtrlSetBkColor($show_hotkeys_rows[$row_index][1], 0xFFF2A8)
		elseif TriggerDisabled($show_hotkeys_rows[$row_index][0]) then
			GUICtrlSetBkColor($show_hotkeys_rows[$row_index][1], $disabled_color)
		else
			GUICtrlSetBkColor($show_hotkeys_rows[$row_index][1], $COLOR_WHITE)
		endif
	next
endfunc


; Saves the Current HotKeys position and size to the ini.
; Used when the dialog closes.
;
func SaveShowHotKeysDimensions()
	local $window_position = WinGetPos($GUI_show_hotkeys)
	if IsArray($window_position) then
		IniWrite($ini_path, $my_name, "show_hotkeys_x", WindowPositionCoord($window_position[0], "x", true, $window_position))
		IniWrite($ini_path, $my_name, "show_hotkeys_y", WindowPositionCoord($window_position[1], "y", true, $window_position))
	endif
	local $client_size = WinGetClientSize($GUI_show_hotkeys)
	if IsArray($client_size) then
		IniWrite($ini_path, $my_name, "show_hotkeys_width", $client_size[0])
		IniWrite($ini_path, $my_name, "show_hotkeys_height", $client_size[1])
	endif
endfunc






func _________________________________MOUSE()
endfunc




; Double-Click.
; Selects the word under the mouse, or whatever.
;
func DoubleClick()
	return MouseClick($MOUSE_CLICK_LEFT, default, default, 2, 1)
endfunc






; Mouse-wheel triggers. HotKeySet() is keyboard-only, so vertical wheel
; notches are caught here with a persistent low-level mouse hook and
; dispatched through KeyBindAction(), like ordinary HotKeys.
;
; Trigger syntax is {WheelUp} / {WheelDown} with standard modifiers, e.g.
; ^!{WheelUp}. We always pass-through: the notch still reaches the app.
;
func IsWheelTrigger($trigger)
	return StringRegExp($trigger, "(?i)^[\^!+#]*\{(WheelUp|WheelDown)\}$")
endfunc


; Reports if a trigger is the {Click} mouse trigger.
; Used to route clicks through the mouse hook path.
;
func IsClickTrigger($trigger)
	return StringRegExp($trigger, "(?i)^[\^!+#]*\{Click\}$")
endfunc


; Installs the low-level mouse hook for wheel and click.
; Used when those triggers exist and hooks are enabled.
;
func StartWheelHook($notify=true)
	if $wheel_hook then return true
	if $low_level_hooks <> $ON then return false
	$wheel_proc = DllCallbackRegister("WheelHook", "long", "int;wparam;lparam")
	if not $wheel_proc then return false
	$wheel_hook = _WinAPI_SetWindowsHookEx($WH_MOUSE_LL, DllCallbackGetPtr($wheel_proc), _WinAPI_GetModuleHandle(0))

	if not $wheel_hook then
		DllCallbackFree($wheel_proc)
		$wheel_proc = 0
		return false
	endif

	if $notify then NotifyMouseHooks("Mouse hooks resumed.", true)
	return true
endfunc



; Removes the mouse hook and frees its callback.
; Used on suspend, reload and quit; returns prior state.
;
func StopWheelHook($notify=true)
	local $was_active = ($wheel_hook <> 0)
	if $wheel_hook then
		_WinAPI_UnhookWindowsHookEx($wheel_hook)
		$wheel_hook = 0
	endif
	if $wheel_proc then
		DllCallbackFree($wheel_proc)
		$wheel_proc = 0
	endif
	if $notify and $was_active then NotifyMouseHooks("Mouse hooks paused" & $MSG_LF & "click and wheel triggers inactive.")
	return $was_active
endfunc



; Tell the user the mouse hook paused or resumed on its own, unless they
; switched these messages off. Only ever called when the hook actually
; changed state, so with low-level hooks disabled you never see a thing.
; Inside a marked multi-dialog sequence only the first pause is announced
; and the rest stays silent until the sequence ends.
;
func NotifyMouseHooks($message, $is_resume=false)
	if $notify_on_hooks <> $ON then return false
	if $hook_seq = $HOOK_SEQ_QUIET then return false
	if not $is_resume and $hook_seq = $HOOK_SEQ_ARMED then $hook_seq = $HOOK_SEQ_QUIET
	DisplayTooltipMessage($message, 1500, $TIP_TITLE)
	return true
endfunc



; Announce that mouse input paused, for sources the hook never reports.
; Raw Input stops silently, so without this Raw mode suspends with no
; notice while the resume still announces one. Uses the hook's own pause
; message, with its first-pause-only sequencing. Returns true when the
; message showed, false when notices are off or the sequence is quiet.
;
func NotifyMousePaused()
	return NotifyMouseHooks("Mouse hooks paused" & $MSG_LF & "click and wheel triggers inactive.")
endfunc



; Mark the start of a multi-dialog sequence. The first real pause inside
; announces itself and quiets the rest; solitary dialogs are unaffected.
; Returns true when this call opened the sequence; pass it to EndHookSeq().
; Nested sequences return false and change nothing.
;
func BeginHookSeq()
	if $hook_seq <> $HOOK_SEQ_OFF then return false
	$hook_seq = $HOOK_SEQ_ARMED
	return true
endfunc



; Close a sequence opened with BeginHookSeq(). False does nothing. Posts the
; single closing message when a pause was announced and the hook is back.
;
func EndHookSeq($opened)
	if not $opened then return false
	local $announced = ($hook_seq = $HOOK_SEQ_QUIET)
	$hook_seq = $HOOK_SEQ_OFF
	if $announced and ($wheel_hook <> 0 or $raw_mouse_active) then NotifyMouseHooks("Mouse hooks resumed.", true)
	return true
endfunc



; Bring the persistent wheel/click hook in line with the low_level_hooks
; setting. Call after loading prefs or toggling the setting. When disabled
; the hook stays stopped and {Click} / {WheelUp} / {WheelDown} triggers
; never fire; everything else, including MouseClick() tasks, the Mag picker
; and the recorder, is unaffected.
;
func SyncMouseHook()
	if $low_level_hooks = $ON then
		if StartWheelHook(false) then return true
		debug("SyncMouseHook() could not start the mouse hook.", @ScriptLineNumber, 1)
		return false
	endif
	StopWheelHook(false)
	if $known_wheel[0] or $known_click[0] then debug("Low-level hooks are disabled; click and wheel triggers are inactive.", @ScriptLineNumber, 2)
	return true
endfunc



; Prevents a dialog loop from blocking live mouse-trigger processing.
; Reads the active hook/Raw Input state and task depth; stops active sources
; and records task-owned restoration when a task is running. Clears any
; half-pressed click, so a release landing inside the dialog cannot complete
; it in the next app clicked. Returns true
; if either source was active, false otherwise. Pass that value to
; DialogHooksResume(). False suppresses notices; the Config Editor also
; suppresses them. Nested dialogs find input stopped and return false.
func DialogHooksSuspend($notify=true)
	local $was_hook = ($wheel_hook <> 0)
	local $was_raw = $raw_mouse_active
	local $was_active = ($was_hook or $was_raw)
	if $was_active and $task_hooks_depth then $task_hooks_restore = true
	if $was_hook then StopWheelHook($notify and not $configeditor_open)
	if $was_raw then StopRawMouse()
	$click_pressed = false
	$pressed_click_trigger = ""
	$pending_click_trigger = ""
	if $notify and not $was_hook and $was_raw and not $configeditor_open then NotifyMousePaused()
	return $was_active
endfunc



; Requests restoration of input previously paused for a dialog or task.
; A false prior-state value returns true without action. ResumeMouseInput()
; defers within a task or to an open modeless viewer. A false notice flag
; suppresses a resume notice. Returns true on success or deferral, false on
; restart failure; that failure offers Reload through the existing dialog.
func DialogHooksResume($was_active, $notify=true)
	if not $was_active then return true
	if ResumeMouseInput($notify) then return true
	if UserDialog("Mouse Input Failed", _
		StringReplace($HOOK_FAIL_MSG, ". ", "." & $MSG_LF, 1) & $MSG_LF & $MSG_LF & _
		"Reload KeyBind now?", $USER_DIALOG_YES_NO) = 1 then DoReload()
	return false
endfunc




; Starts Raw Input mouse reporting on the session watcher window.
; Receives movement, button and wheel packets; RawMouseMessage() discards
; movement-only packets. Alternate source for A/B testing against the
; low-level hook. Silent unless asked.
;
func StartRawMouse($notify=true)
	if $raw_mouse_active then return true
	StartSessionWatcher()
	if not $GUI_session_events then return false
	GUIRegisterMsg($WM_INPUT, "RawMouseMessage")
	local $device = DllStructCreate($tagRAWINPUTDEVICE)
	if @error then return false
	DllStructSetData($device, "UsagePage", 1)
	DllStructSetData($device, "Usage", 2)
	DllStructSetData($device, "Flags", $RIDEV_INPUTSINK)
	DllStructSetData($device, "hTarget", $GUI_session_events)
	if not _WinAPI_RegisterRawInputDevices($device, 1) then return false
	$raw_mouse_active = true
	if $notify then DisplayTooltipMessage("Raw mouse input active.", 1500, $TIP_TITLE)
	return true
endfunc




; Stops Raw Input mouse reporting. Keeps the message handler registered; it
; early-outs while inactive, so toggling costs one device call.
;
func StopRawMouse()
	if not $raw_mouse_active then return false
	local $device = DllStructCreate($tagRAWINPUTDEVICE)
	if not @error then
		DllStructSetData($device, "UsagePage", 1)
		DllStructSetData($device, "Usage", 2)
		DllStructSetData($device, "Flags", $RIDEV_REMOVE)
		DllStructSetData($device, "hTarget", 0)
		_WinAPI_RegisterRawInputDevices($device, 1)
	endif
	$raw_mouse_active = false
	return true
endfunc



; Stops all live mouse input, hook and Raw Input alike, so the two never
; end up half-running. Returns true when anything was running.
;
func StopMouseInput($notify=true)
	local $was_active = StopWheelHook($notify)
	if StopRawMouse() then $was_active = true
	return $was_active
endfunc




; Selects the configured mouse-input source without overlapping backends.
; Reads low_level_hooks, use_raw_hooks and task-owned suspension. Disabled
; input is stopped; a pending task pause defers activation until task exit.
; Otherwise Raw Input replaces the hook, or the hook replaces Raw Input.
; Returns true on success or deferral, false on startup failure. Called
; after preferences load, source changes and temporary suspension.
func SyncMouseInput()
	$mouse_source = $MOUSE_SOURCE_HOOK
	if $use_raw_hooks = $ON then $mouse_source = $MOUSE_SOURCE_RAW
	if $low_level_hooks <> $ON then
		StopMouseInput(false)
		return true
	endif
	; A task-owned pause lasts until its outermost execution returns.
	if $task_hooks_depth and $task_hooks_restore then return true
	if $mouse_source = $MOUSE_SOURCE_RAW then
		StopWheelHook(false)
		if StartRawMouse(false) then return true
		debug("SyncMouseInput() could not start raw mouse input.", @ScriptLineNumber, 1)
		return false
	endif
	StopRawMouse()
	return SyncMouseHook()
endfunc



; Stop live mouse input for a UserDialog() pause, whichever source is
; active. Called by name through $HOOK_SUSPEND_FUNC; takes no arguments
; because UserDialog() supplies none. Hands straight through to
; DialogHooksSuspend(), whose return UserDialog() uses to decide the resume.
;
func SuspendMouseInput()
	return DialogHooksSuspend()
endfunc



; Restores the configured mouse-input source after a temporary pause.
; Reads task depth, modeless-viewer holds and hook preferences. Returns
; true when restoration is deferred to a task or the last open viewer,
; when hooks are disabled, or when the configured source starts; returns
; false on startup failure. A false notice flag suppresses the resume
; notice. UserDialog() calls without arguments and reports its own startup
; failure; DialogHooksResume() supplies its notice preference.
func ResumeMouseInput($notify=true)
	if $task_hooks_depth then
		$task_hooks_restore = true
		return true
	endif
	if $viewer_hook_holds > 0 then
		$viewer_hooks_were_active = true
		return true
	endif
	if $low_level_hooks <> $ON then return true
	if SyncMouseInput() then
		if $notify and not $configeditor_open then NotifyMouseHooks("Mouse hooks resumed.", true)
		return true
	endif
	return false
endfunc




; Converts Raw Input button and wheel packets into pending KeyBind actions.
; Reads the input source, suspension, known trigger and capture state. Returns
; GUI_RUNDEFMSG on every path. Reuses one packet buffer; movement-only packets
; are discarded after reading their flags. Button/wheel packets update click,
; wheel remainder and pending/capture state. No task runs in this callback.
; Cannot swallow clicks; a pressed {Click} also reaches the foreground app.
;
func RawMouseMessage($window, $message, $wparam, $lparam)
	if $window <> $GUI_session_events or $message <> $WM_INPUT then return $GUI_RUNDEFMSG
	; Foreground or background delivery both count; anything else is not mouse input.
	if $wparam <> $RAW_WPARAM_FOREGROUND and $wparam <> $RAW_WPARAM_BACKGROUND then return $GUI_RUNDEFMSG
	if not $raw_mouse_active or $mouse_source <> $MOUSE_SOURCE_RAW then return $GUI_RUNDEFMSG

	local static $raw = DllStructCreate($tagRAWINPUTMOUSE), $size = DllStructGetSize($raw)
	if not $size then return $GUI_RUNDEFMSG
	if not _WinAPI_GetRawInputData($lparam, $raw, $size, $RID_INPUT) then return $GUI_RUNDEFMSG
	if DllStructGetData($raw, "Type") <> $RIM_TYPEMOUSE then return $GUI_RUNDEFMSG

	local $button_flags = DllStructGetData($raw, "ButtonFlags")
	if not $button_flags then return $GUI_RUNDEFMSG

	; Click pressed - recorded but never swallowed; Raw Input only observes.
	if BitAnd($button_flags, $RI_MOUSE_LEFT_BUTTON_DOWN) and $known_click[0] and $suspended = $OFF and not $handling_hotkey then
		local $click_prefix = GetHeldModifierMask(true)
		local $click_trigger = $click_prefix & "{Click}"

		if InArray($known_click, $click_trigger) and not $mag_open and not $plucking then
			$click_pressed = true
			$pressed_click_trigger = $click_trigger
		endif
	endif

	; Click released - fires the pressed trigger via the main loop, as the hook does.
	if BitAnd($button_flags, $RI_MOUSE_LEFT_BUTTON_UP) and $click_pressed then
		$click_pressed = false
		$pending_click_trigger = $pressed_click_trigger
		$pressed_click_trigger = ""
		return $GUI_RUNDEFMSG
	endif

	if not BitAnd($button_flags, $RI_MOUSE_WHEEL) then return $GUI_RUNDEFMSG
	; Unpack the scroll distance, carrying any remainder.
	local $delta = DllStructGetData($raw, "ButtonData")
	; High bit set means scrolling down.
	if $delta >= 0x8000 then $delta -= 0x10000
	$wheel_remainder += $delta
	local $notches = Int($wheel_remainder / $WHEEL_DELTA)
	if not $notches then return $GUI_RUNDEFMSG
	$wheel_remainder -= $notches * $WHEEL_DELTA
	local $prefix = GetHeldModifierMask(true)
	local $wheel_trigger = $prefix & ($notches > 0 ? "{WheelUp}" : "{WheelDown}")
	if not InArray($known_wheel, $wheel_trigger) then return $GUI_RUNDEFMSG

	; Steering the hotkeys window instead.
	if $show_hotkeys_open then
		if $wheel_trigger <> $show_hotkeys_opening_trigger then
			$show_hotkeys_selected = $wheel_trigger
			$show_hotkeys_open = false
		endif

		return $GUI_RUNDEFMSG
	endif

	; The task runs later on the main loop, so slow tasks never stall input.
	QueueWheelTrigger($wheel_trigger, $notches)

	return $GUI_RUNDEFMSG
endfunc




; Low-level mouse callback. Fast path only: count notches, build the
; trigger string, dispatch. Always passes the message on (pass-through).
;
func WheelHook($code, $wparam, $lparam)
	if $code < 0 then return _WinAPI_CallNextHookEx($wheel_hook, $code, $wparam, $lparam)

	; Click released - fire the pressed trigger.
	if $wparam = $WM_LBUTTONUP and $click_pressed then
		$click_pressed = false
		$pending_click_trigger = $pressed_click_trigger
		$pressed_click_trigger = ""
		return 1
	endif

	; Click pressed - swallow it if it is one of ours.
	if $wparam = $WM_LBUTTONDOWN and $known_click[0] and $suspended = $OFF and not $handling_hotkey then
		local $click_prefix = GetHeldModifierMask(true)
		local $click_trigger = $click_prefix & "{Click}"

		if InArray($known_click, $click_trigger) and not $mag_open and not $plucking then
			$click_pressed = true
			$pressed_click_trigger = $click_trigger
			return 1
		endif
	endif

	; Anything else passes straight through.
	if $wparam <> $WM_MOUSEWHEEL then return _WinAPI_CallNextHookEx($wheel_hook, $code, $wparam, $lparam)
	; Unpack the scroll distance, carrying any remainder.
	local $info = DllStructCreate("long X;long Y;dword mouseData;dword flags;dword time;ptr extra", $lparam)
	local $delta = BitShift(DllStructGetData($info, "mouseData"), 16)
	; High bit set means scrolling down.
	if $delta >= 0x8000 then $delta -= 0x10000
	$wheel_remainder += $delta
	local $notches = Int($wheel_remainder / $WHEEL_DELTA)
	if not $notches then return _WinAPI_CallNextHookEx($wheel_hook, $code, $wparam, $lparam)
	$wheel_remainder -= $notches * $WHEEL_DELTA
	local $prefix = GetHeldModifierMask(true)
	local $wheel_trigger = $prefix & ($notches > 0 ? "{WheelUp}" : "{WheelDown}")
	if not InArray($known_wheel, $wheel_trigger) then return _WinAPI_CallNextHookEx($wheel_hook, $code, $wparam, $lparam)

	; Steering the hotkeys window instead.
	if $show_hotkeys_open then
		if $wheel_trigger <> $show_hotkeys_opening_trigger then
			$show_hotkeys_selected = $wheel_trigger
			$show_hotkeys_open = false
		endif

		return _WinAPI_CallNextHookEx($wheel_hook, $code, $wparam, $lparam)
	endif

	; The task runs later on the main loop, so slow tasks never stall input.
	QueueWheelTrigger($wheel_trigger, $notches)

	return _WinAPI_CallNextHookEx($wheel_hook, $code, $wparam, $lparam)
endfunc

;	 KeyBind(hooks|off)	 KeyBind(hooks|on)


; Wheel notch fired - launcher function, mirrors HotKeyBindAction().
; Returns true when the notch ran, false when a dispatch guard (busy,
; suspended, picking, or under 50ms since the same trigger) refused it.
;
func WheelBindAction($wheel_trigger)
	if $handling_hotkey then return false
	if $suspended = $ON then return false
	if $mag_open or $plucking then return false
	if $wheel_trigger = $last_wheel_trigger and TimerDiff($last_wheel_time) < 50 then return false
	$last_wheel_trigger = $wheel_trigger
	$last_wheel_time = TimerInit()
	$handling_hotkey = true
	debug("WheelBindAction()   ------------------------------------------->", @ScriptLineNumber, 3)
	debug("WHEEL!!! Trigger: =>" & $wheel_trigger & "<=", @ScriptLineNumber, 4)

	$current_trigger = $wheel_trigger
	debug("NEW $current_trigger =>" & $current_trigger & "<=", @ScriptLineNumber, 2)

	KeyBindAction()
	$handling_hotkey = false
	return true
endfunc




; Queues wheel notches for main-loop dispatch. Coalesces with the tail row
; when it carries the same trigger, drops the oldest row past the row cap,
; and clamps to the notch cap so pathological tasks cannot hold the hotkey
; lock indefinitely. Each row carries a timestamp so the dispatcher can shed
; scrolls older than a couple of seconds. Records nothing while a modal owns
; the thread, matching hook suspension.
;
func QueueWheelTrigger($wheel_trigger, $notches)
	if $configeditor_open or $about_open or $mag_open or $plucking then return false
	local $total = 0
	local $rows = $pending_wheel[0][0]
	for $row_index = 1 to $rows
		$total += Abs($pending_wheel[$row_index][1])
	next
	if $total >= $MAX_PENDING_NOTCHES then return false
	local $capped = $notches
	if $total + Abs($capped) > $MAX_PENDING_NOTCHES then
		if $notches > 0 then $capped = $MAX_PENDING_NOTCHES - $total
		if $notches < 0 then $capped = $total - $MAX_PENDING_NOTCHES
	endif
	if $rows > 0 and $pending_wheel[$rows][0] = $wheel_trigger then
		$pending_wheel[$rows][1] += $capped
		$pending_wheel[$rows][2] = TimerInit()
		return true
	endif
	if $rows >= $MAX_PENDING_WHEEL then
		_ArrayDelete($pending_wheel, 1)
		$rows -= 1
	endif
	$pending_wheel[0][0] = $rows + 1
	redim $pending_wheel[$rows + 2][3]
	$pending_wheel[$rows + 1][0] = $wheel_trigger
	$pending_wheel[$rows + 1][1] = $capped
	$pending_wheel[$rows + 1][2] = TimerInit()
	return true
endfunc




; Runs queued wheel triggers in order on the main loop, at most a few notch
; executions per pass so the loop keeps turning and hotkeys stay live even
; mid-backlog. A refused notch stays queued and stops the pass, so no notch
; is ever removed without running; stale rows still expire below. Existing
; dispatch guards still apply per notch, so busy, suspended and picking
; states behave as they do for inline dispatch.
;
func DispatchPendingWheel()
	local $budget = $WHEEL_DISPATCH_PER_PASS
	while $pending_wheel[0][0] > 0 and $budget > 0
		if $handling_hotkey then exitloop
		if TimerDiff($pending_wheel[1][2]) > $WHEEL_STALE_MS then
			_ArrayDelete($pending_wheel, 1)
			$pending_wheel[0][0] -= 1
			continueloop
		endif
		if not WheelBindAction($pending_wheel[1][0]) then exitloop
		if $pending_wheel[1][1] > 0 then $pending_wheel[1][1] -= 1
		if $pending_wheel[1][1] < 0 then $pending_wheel[1][1] += 1
		$budget -= 1
		if $pending_wheel[1][1] = 0 then
			_ArrayDelete($pending_wheel, 1)
			$pending_wheel[0][0] -= 1
		endif
	wend
	return true
endfunc




; Parses a Mouse or Click task and moves or clicks accordingly.
; Used by mouse task commands with window relative positions.
;
func MouseAction(byref $coords)

	debug("MouseAction()   ----------------------------------------------->", @ScriptLineNumber, 3)

	local $do_click = false
	local $this_mouse_pos_scheme
	local $m_button, $multi_click

	if StringInStr($coords, "Click") then
		if StringLeft($coords, 10) = "MouseClick" then
			$coords = StringMid($coords, 12)
		elseif StringLeft($coords, 5) = "Click" then
			$coords = StringMid($coords, 7)
		endif

		$do_click = true
	else
		$coords = StringMid($coords, 11)
	endif

	CRT($coords, ")")
	$coords = ReplaceWorkAreaTokens($coords)
	local $coords_array = StringSplit($coords, "|")
	if not IsArray($coords_array) then return
	debugPrintArray($coords_array, "$coords_array:", @ScriptLineNumber, 3)

	local $m_x
	local $m_y
	local $m_speed = 10

	if $coords_array[1] then
		SwitchCentrePos($coords_array[1], "x")
		$m_x = Int(Execute($coords_array[1]))
	else
		; Nothing given. do 0,0, here.
		$this_mouse_pos_scheme = "r"
	endif

	if $coords_array[0] > 1 then
		SwitchCentrePos($coords_array[2], "y")
		$m_y = Int(Execute($coords_array[2]))
	endif

	if not $m_x then $m_x = 0
	if not $m_y then $m_y = 0
	debug("$m_x: =>" & $m_x & "<=", @ScriptLineNumber, 2)
	debug("$m_y: =>" & $m_y & "<=", @ScriptLineNumber, 2)

	; Grab master coords system pref.

	; Use master setting with local pref. Use "-" to keep the default.
	if $coords_array[0] > 2 and $coords_array[3] <> "-" then $this_mouse_pos_scheme = $coords_array[3]

	if not $this_mouse_pos_scheme or $this_mouse_pos_scheme = "-" then
		$this_mouse_pos_scheme = $mouse_pos_scheme; blank value
	endif

	if $coords_array[0] > 3 and $coords_array[4] <> "-" then $m_speed = $coords_array[4]
	if not $m_speed or $m_speed = "-" or $m_speed < 0 then $m_speed = 5
	if $m_speed > 1000 then $m_speed = 1000

	if $do_click then
		if $coords_array[0] > 4 and $coords_array[5] <> "-" then $m_button = $coords_array[5]
		$m_button = GetMouseButton($m_button)
		if $coords_array[0] > 5 and $coords_array[6] <> "-" then $multi_click = $coords_array[6]
		if not $multi_click or $multi_click = "-" or $multi_click < 1 then $multi_click = 1
		if $multi_click > 100 then $multi_click = 100
	endif

	; Switch for valid int.
	switch $this_mouse_pos_scheme
		case "relative", "r"
			$this_mouse_pos_scheme = 0
			local $current_mousepos = MouseGetPos()
			if not IsArray($current_mousepos) then return
			$m_x = $current_mousepos[0] + $m_x
			$m_y = $current_mousepos[1] + $m_y

		case "window"
			if not CheckWindowTarget() then return SetError($WIN_TARGET_LOST, 0, 0)
			local $window_pos = WinGetPos("[active]")
			if not IsArray($window_pos) then return
			$m_x = $window_pos[0] + $m_x
			$m_y = $window_pos[1] + $m_y

		case else
			; Otherwise leave as-is.
	endswitch

	if $m_x < 0 then $m_x = 0
	if $m_y < 0 then $m_y = 0

	debug("x: =>				" & $m_x,			@ScriptLineNumber, 2)
	debug("y: =>				" & $m_y,			@ScriptLineNumber, 2)
	debug("move speed: =>		" & $m_speed,		@ScriptLineNumber, 2)
	debug("button: =>			" & $m_button,		@ScriptLineNumber, 2)
	debug("No. of clicks: =>	" & $multi_click,	@ScriptLineNumber, 2)

	; return MouseClick($m_button, default, default, $multi_click)
	if $do_click then
		return MouseClick($m_button, $m_x, $m_y, $multi_click, $m_speed)
	else
		MouseMove($m_x, $m_y, $m_speed)
	endif
endfunc




; Simple mouse-down. Use "-" for the default (left) button.
func MouseButtonDown(byref $command)
	TrimCommandLine($command)
	debug("MouseButtonDown()   ------------------------------------------->", @ScriptLineNumber, 3)
	if $command = "-" then $command = "left"
	$command = GetMouseButton($command)
	return MouseDown($command)
endfunc




; Simple mouse-up. Use "-" for the default (left) button.
func MouseButtonUp(byref $command)
	TrimCommandLine($command)
	debug("MouseButtonUp()   --------------------------------------------->", @ScriptLineNumber, 3)
	if $command = "-" then $command = "left"
	$command = GetMouseButton($command)
	return MouseUp($command)
endfunc




; Scroll the wheel, e.g. MouseWheel(up|2) or MouseWheel(up|5|50) for a
; slower 50ms-between-notches scroll that apps can keep up with.
; Use "-" for any parameter to keep its default.
;
func MouseWheelAction(byref $command)
	TrimCommandLine($command)
	debug("MouseWheelAction()   ------------------------------------------>", @ScriptLineNumber, 3)
	local $wheel_parts = StringSplit($command, "|")
	local $wheel_direction = "up"
	if $wheel_parts[0] > 0 then $wheel_direction = StringLower(StringStripWS($wheel_parts[1], $STR_STRIP_ENDS))
	if $wheel_direction <> "down" then $wheel_direction = "up"
	local $wheel_clicks = 1
	if $wheel_parts[0] > 1 and $wheel_parts[2] <> "-" then $wheel_clicks = Int($wheel_parts[2])
	if $wheel_clicks < 1 then $wheel_clicks = 1
	if $wheel_clicks > 100 then $wheel_clicks = 100
	local $wheel_delay = $mouse_delay
	if $wheel_parts[0] > 2 and $wheel_parts[3] <> "-" then $wheel_delay = Int($wheel_parts[3])
	if $wheel_delay < 0 then $wheel_delay = 0
	if $wheel_delay > 1000 then $wheel_delay = 1000

	if $wheel_delay then
		for $i = 1 to $wheel_clicks
			MouseWheel($wheel_direction, 1)
			if $i < $wheel_clicks then Sleep($wheel_delay)
		next
	else
		MouseWheel($wheel_direction, $wheel_clicks)
	endif

	return true
endfunc



; Figure out which mouse button the user wants clicked.
; right/left/middle/main/menu/primary/secondary
;
func GetMouseButton(byref $string)
	local $butt

	switch $string
		case "primary", "p"
			 $butt = $MOUSE_CLICK_PRIMARY

		case "main"
			 $butt = $MOUSE_CLICK_MAIN

		case "right", "r"
			 $butt = $MOUSE_CLICK_RIGHT

		case "secondary", "s"
			 $butt = $MOUSE_CLICK_SECONDARY

		case "middle", "m"
			 $butt = $MOUSE_CLICK_MIDDLE

		case "menu", "u"
			 $butt = $MOUSE_CLICK_MENU

		case else
			 $butt = $MOUSE_CLICK_LEFT
	endswitch

	return $butt
endfunc




; Click and Drag the mouse.
; Especially for drag-and-drop.
; Use "-" for the optional button/speed/coordinate mode to keep their defaults.
;
func ClickDrag(byref $command)

	TrimCommandLine($command, true)
	$command = ReplaceWorkAreaTokens($command)

	debug("ClickDrag()   ------------------------------------------------->", @ScriptLineNumber, 3)

	local $use_butt = $MOUSE_CLICK_LEFT
	local $speed = default

	local $command_array = StringSplit($command, "|")
	debugPrintArray($command_array, "$command_array:", @ScriptLineNumber, 3)

	if not IsArray($command_array) or $command_array[0] < 4 then
		debug("ClickDrag ERROR: Incorrect parameters sent: " & $command, @ScriptLineNumber, 1)
		return SetError(1,0, "Error moving Window")
	endif

	local $x1, $y1, $x2, $y2

	; User can supply "x" and "y" as starting points,
	; which is the current mouse position.
	local $current_mousepos = MouseGetPos()

	if IsArray($current_mousepos) and $command_array[1] = "x" then
		$x1 = $current_mousepos[0]
	else
		SwitchCentrePos($command_array[1], "x")
		$x1 = Int(Execute($command_array[1]))
	endif

	if IsArray($current_mousepos) and $command_array[2] = "y" then
		$y1 = $current_mousepos[1]
	else
		SwitchCentrePos($command_array[2], "y")
		$y1 = Int(Execute($command_array[2]))
	endif

	SwitchCentrePos($command_array[3], "x")
	$x2 = Int(Execute($command_array[3]))

	SwitchCentrePos($command_array[4], "y")
	$y2 = Int(Execute($command_array[4]))

	if $command_array[0] > 4 and $command_array[5] <> "-" then $use_butt = GetMouseButton($command_array[5])
	if $command_array[0] > 5 and $command_array[6] <> "-" then $speed = $command_array[6]

	local $coord_mode = "absolute"
	if $command_array[0] > 6 and $command_array[7] <> "-" then $coord_mode = $command_array[7]
	local $origin_x = 0
	local $origin_y = 0

	switch $coord_mode
		case "relative", "r"
			if not IsArray($current_mousepos) then return
			$origin_x = $current_mousepos[0]
			$origin_y = $current_mousepos[1]

		case "window"
			if not CheckWindowTarget() then return SetError($WIN_TARGET_LOST, 0, 0)
			local $window_pos = WinGetPos("[active]")
			if not IsArray($window_pos) then return
			$origin_x = $window_pos[0]
			$origin_y = $window_pos[1]
	endswitch

	if $command_array[1] <> "x" then $x1 += $origin_x
	if $command_array[2] <> "y" then $y1 += $origin_y
	$x2 += $origin_x
	$y2 += $origin_y

	debug("$use_butt: =>" & $use_butt & "<=", @ScriptLineNumber, 2)
	debug("$x1: =>" & $x1 & "<=", @ScriptLineNumber, 2)
	debug("$y1: =>" & $y1 & "<=", @ScriptLineNumber, 2)
	debug("$x2: =>" & $x2 & "<=", @ScriptLineNumber, 2)
	debug("$y2: =>" & $y2 & "<=", @ScriptLineNumber, 2)

	return MouseClickDrag($use_butt, $x1, $y1, $x2, $y2, $speed)
endfunc









func ____________________________CLIPBOARD()
endfunc




; Selects the word around the current caret position.
;
func SelectWordInText()
	SendWait("^{LEFT}")
	SendWait("^+{RIGHT}")
	Send("{CTRLUP}{SHIFTUP}")
	return true
endfunc



; Returns the current Windows clipboard sequence number.
; Used to detect real clipboard changes and retries.
;
func GetClipBoardSequence()
	local $result = DllCall("user32.dll", "dword", "GetClipboardSequenceNumber")
	if @Error or not IsArray($result) then return 0
	return $result[0]
endfunc



; Handles the clipboard-changed message from the hidden window.
; Used to queue the new sequence for processing.
;
func ClipBoardUpdateMessage($window, $message, $unused_one, $unused_two)
	if $window <> $GUI_session_events or $message <> $WM_CLIPBOARDUPDATE then return $GUI_RUNDEFMSG
	debug("ClipBoard notification: " & $unused_one & ", " & $unused_two, @ScriptLineNumber, 5)
	$pending_clipboard_sequence = GetClipBoardSequence()
	$clipboard_retry_count = 0
	$clipboard_retry_timer = 0
	return $GUI_RUNDEFMSG
endfunc



; Reports if KeyBind itself currently owns the clipboard.
; Used to ignore changes caused by its own tasks.
;
func OwnsClipBoard()
	local $owner = DllCall("user32.dll", "hwnd", "GetClipboardOwner")
	if @Error or not IsArray($owner) or not $owner[0] then return false
	local $process_id = DllStructCreate("dword")
	DllCall("user32.dll", "dword", "GetWindowThreadProcessId", "hwnd", $owner[0], "struct*", $process_id)
	if @Error then return false
	return DllStructGetData($process_id, 1) = @AutoItPID
endfunc



; Runs clipboard trigger tasks for the pending clipboard change.
; Used by the main loop; skips own writes and busy retries.
;
func ProcessClipBoardEvents()
	if $processing_clipboard_events or not $pending_clipboard_sequence then return false
	if $clipboard_retry_timer and TimerDiff($clipboard_retry_timer) < $CLIPBOARD_RETRY_MS then return false
	local $sequence = $pending_clipboard_sequence
	local $current_sequence = GetClipBoardSequence()
	if $current_sequence <> $sequence then $sequence = $current_sequence

	if $sequence = $last_clipboard_sequence then
		$pending_clipboard_sequence = 0
		return false
	endif

	; Trigger machinery already handled this write - ignore it outright.
	if $sequence = $self_clipboard_sequence then
		debug("Own trigger write ignored: " & $sequence, @ScriptLineNumber, 5)
		$last_clipboard_sequence = $sequence
		$pending_clipboard_sequence = 0
		return false
	endif

	; Note what is there; empty and images count as changes too.
	local $has_text = DllCall("user32.dll", "bool", "IsClipboardFormatAvailable", "uint", $CF_UNICODETEXT)
	if @Error or not IsArray($has_text) then return false
	local $text_data = ""

	if $has_text[0] then
		$text_data = ClipGet()

		; Board is busy - try again shortly.
		if @Error then
			$clipboard_retry_count += 1

			if $clipboard_retry_count < $CLIPBOARD_RETRY_LIMIT then
				$clipboard_retry_timer = TimerInit()
				return false
			endif

			$has_text[0] = false
		endif
	endif

	$current_sequence = GetClipBoardSequence()

	; Changed while reading - start over.
	if $current_sequence <> $sequence then
		$pending_clipboard_sequence = $current_sequence
		$clipboard_retry_count = 0
		return false
	endif

	$last_clipboard_sequence = $sequence
	$pending_clipboard_sequence = 0
	$clipboard_retry_count = 0
	if $suspended <> $OFF or $do_triggers <> $ON or $do_clipboard_triggers <> $ON then return false
	; A genuine outside copy ends the pile; task writes keep their rows
	; while the trigger rules still see every change.
	if $sequence <> $task_clipboard_sequence and not OwnsClipBoard() then
		debug("Genuine outside clipboard change: " & $sequence, @ScriptLineNumber, 5)
		ResetClipSlots()
	else
		debug("Own task write kept: " & $sequence, @ScriptLineNumber, 5)
	endif
	; Stable - fire the triggers.
	$processing_clipboard_events = true
	RunClipBoardTriggerTasks($text_data, $has_text[0])
	$processing_clipboard_events = false
	return true
endfunc



; Tests clipboard text against Any, Contains, Exact or Regex.
; Used to decide if a clipboard trigger fires.
;
func ClipBoardTextMatches($trigger, $text_data)
	local $clipboard_matches_case
	local $mode = GetClipBoardTriggerMode($trigger, $clipboard_matches_case)
	local $pattern = GetClipBoardTriggerPattern($trigger)

	switch $mode
		case "Any"
			return true

		case "Contains"
			return StringInStr($text_data, $pattern, $clipboard_matches_case) > 0

		case "Exact"
			return StringCompare($text_data, $pattern, $clipboard_matches_case) = 0

		case "Regex"
			return StringRegExp($text_data, ($clipboard_matches_case ? "(?-i)" : "(?i)") & $pattern) = 1
	endswitch

	return false
endfunc



; Runs matching clipboard Tasks only while that category can fire.
; Takes clipboard text and a text-available flag; reads trigger definitions,
; suspension and trigger switches. Returns false when disabled or no section
; exists, true after checking its rows. Rechecks switches before each Task,
; so a Task can disable later matches. Restores ClipData after dispatch.
;
func RunClipBoardTriggerTasks($text_data, $has_text)
	if $suspended <> $OFF or not TriggerTypeFiring("clipboard") then return false
	local $triggers = KeyBindIniReadSection($ini_path, $CLIPBOARDTRIGGERS_SECTION)
	if not IsArray($triggers) then return false
	local $clip_state = PushClipData($text_data)

	local $serial = $trigger_control_serial
	for $i = 1 to $triggers[0][0]
		if $suspended <> $OFF or not TriggerTypeFiring("clipboard") then exitloop
		local $trigger = $triggers[$i][0]
		if TriggerDisabled($trigger) then continueloop
		if $serial <> $trigger_control_serial and not TriggerControlDefinitionCurrent($CLIPBOARDTRIGGERS_SECTION, $trigger, $triggers[$i][1]) then continueloop
		local $event = GetClipBoardTriggerEvent($trigger)
		if $event = "" or ($event = "Text" and (not $has_text or not ClipBoardTextMatches($trigger, $text_data))) then continueloop
		local $task = $triggers[$i][1]
		if $task = "" then continueloop
		local $previous_trigger = $current_trigger
		$current_trigger = $trigger
		local $before_task_sequence = GetClipBoardSequence()
		DoAction($task)
		local $after_task_sequence = GetClipBoardSequence()
		if $after_task_sequence <> $before_task_sequence then $self_clipboard_sequence = $after_task_sequence
		$current_trigger = $previous_trigger
	next

	PopClipData($clip_state)
	return true
endfunc


; Saves clipboard state and exposes new text as ClipData.
; Used before clipboard tasks run; returns state for restore.
;
func PushClipData($text_data)
	local $state[4] = [$clip_event_data, $clip_event_active, $var_ClipData, false]

	if not InArray2D($known_user_tokens, "ClipData", 0) then
		local $token_count = $known_user_tokens[0][0]+1
		ReDim $known_user_tokens[$token_count+1][2]
		$known_user_tokens[0][0] = $token_count
		$known_user_tokens[$token_count][0] = "ClipData"
		$known_user_tokens[$token_count][1] = ""
		$state[3] = true
	endif

	$clip_event_data = $text_data
	$clip_event_active = true
	$var_ClipData = $text_data
	return $state
endfunc



; Restores the clipboard state saved by the matching push.
; Used after clipboard tasks finish.
;
func PopClipData(byref $state)
	$clip_event_data = $state[0]
	$clip_event_active = $state[1]
	$var_ClipData = $state[2]
	if $state[3] then ArrayRemove2D($known_user_tokens, "ClipData", 0)
endfunc






func _______________________SYSTEM_EVENTS()
endfunc


; Creates the hidden window for session and clipboard events.
; Used at startup; registers clipboard and session listeners.
;
func StartSessionWatcher()

	if $session_watcher_registered and $clipboard_watcher_registered then return true
	$session_watcher_retry_timer = TimerInit()

	if not $GUI_session_events then
		$GUI_session_events = GUICreate("KeyBind Session Events", 1, 1, -1, -1, $WS_POPUP, $WS_EX_TOOLWINDOW)
		if not $GUI_session_events then return false
		GUIRegisterMsg($WM_WTSSESSION_CHANGE, "SessionEventMessage")
		GUIRegisterMsg($WM_POWERBROADCAST, "PowerEventMessage")
		GUIRegisterMsg($WM_DEVICECHANGE, "DeviceEventMessage")
		GUIRegisterMsg($WM_ENDSESSION, "EndSessionEventMessage")
		GUIRegisterMsg($WM_CLIPBOARDUPDATE, "ClipBoardUpdateMessage")
	endif

	if not $clipboard_watcher_registered then
		local $clipboard_result = DllCall("user32.dll", "bool", "AddClipboardFormatListener", "hwnd", $GUI_session_events)
		if IsArray($clipboard_result) and $clipboard_result[0] then $clipboard_watcher_registered = true
		$last_clipboard_sequence = GetClipBoardSequence()
	endif

	if not $session_watcher_registered then
		local $result = DllCall("wtsapi32.dll", "bool", "WTSRegisterSessionNotification", _
			"hwnd", $GUI_session_events, "dword", $NOTIFY_FOR_THIS_SESSION)

		if @Error or not IsArray($result) or not $result[0] then
			debug("Unable to register session notifications; will retry.", @ScriptLineNumber, 1)
			return false
		endif

		$session_watcher_registered = true
	endif

	if $last_power_source = "" then $last_power_source = GetPowerSource()
	PrimeUSBDriveCache()

	return $clipboard_watcher_registered
endfunc



; Unregisters session listeners and deletes the hidden window.
; Used on reload and quit.
;
func StopSessionWatcher()
	StopAllSentinelFileWatchers()
	if $clipboard_watcher_registered then DllCall("user32.dll", "bool", "RemoveClipboardFormatListener", "hwnd", $GUI_session_events)
	if $session_watcher_registered then DllCall("wtsapi32.dll", "bool", "WTSUnRegisterSessionNotification", "hwnd", $GUI_session_events)
	GUIRegisterMsg($WM_CLIPBOARDUPDATE, "")
	GUIRegisterMsg($WM_WTSSESSION_CHANGE, "")
	GUIRegisterMsg($WM_POWERBROADCAST, "")
	GUIRegisterMsg($WM_DEVICECHANGE, "")
	GUIRegisterMsg($WM_ENDSESSION, "")
	if $GUI_session_events then GUIDelete($GUI_session_events)
	$GUI_session_events = 0
	$session_watcher_registered = false
	$clipboard_watcher_registered = false
endfunc




; Run exit tasks when Windows commits to ending this session.
; OnExit remains the fallback if this message is missed.
func EndSessionEventMessage($window, $message, $ending, $reason)

	if $window <> $GUI_session_events or $message <> $WM_ENDSESSION then return $GUI_RUNDEFMSG
	if not $ending or BitAND($reason, $ENDSESSION_CLOSEAPP) then return true
	if $exit_system_event_fired then return true
	$exit_system_event_fired = true
	UsageShutdown()

	if $suspended = $OFF then
		if BitAND($reason, $ENDSESSION_LOGOFF) then
			RunSystemEventTasks("Logout")
		else
			RunSystemEventTasks("Shutdown")
		endif
	endif

	return true
endfunc



; Queues session tasks and checkpoints usage at lock/unlock boundaries.
; Queued tasks run in CheckStuff().
func SessionEventMessage($window, $message, $event, $session_id)

	if $window <> $GUI_session_events or $message <> $WM_WTSSESSION_CHANGE then return $GUI_RUNDEFMSG
	debug("Session notification from session " & $session_id, @ScriptLineNumber, 5)

	switch $event
		case $WTS_SESSION_LOCK
			UsagePause(true)
			QueueSystemEvent("Lock")

		case $WTS_SESSION_UNLOCK
			UsagePause(false)
			QueueSystemEvent("Unlock")
	endswitch

	return $GUI_RUNDEFMSG
endfunc



; Handles sleep, wake and power messages from the hidden window.
; Used to queue system tasks and track the power source.
; Checkpoints usage when sleep or resume changes its paused state.
;
func PowerEventMessage($window, $message, $event, $data)

	if $window <> $GUI_session_events or $message <> $WM_POWERBROADCAST then return $GUI_RUNDEFMSG
	debug("Power notification data: " & $data, @ScriptLineNumber, 5)

	switch $event
		case $PBT_APMSUSPEND
			UsagePause(default, true)
			if $last_power_event <> "Sleep" then
				$last_power_event = "Sleep"
				if $suspended = $OFF then RunSystemEventTasks("Sleep")
			endif

		case $PBT_APMRESUMEAUTOMATIC, $PBT_APMRESUMESUSPEND
			UsagePause(default, false)
			if $last_power_event <> "Wake" then
				$last_power_event = "Wake"
				QueueSystemEvent("Wake")
			endif

		case $PBT_APMPOWERSTATUSCHANGE
			CheckPowerSourceChange()

		case $PBT_APMBATTERYLOW
			QueueSystemEvent("BatteryLow")
	endswitch

	return $GUI_RUNDEFMSG
endfunc



; Record the current power source without firing, or queue OnAC / OnBattery
; when the source swaps since the last check.
func CheckPowerSourceChange()

	local $source = GetPowerSource()
	if $source = "" then return
	if $last_power_source = "" then
		$last_power_source = $source
		return
	endif
	if $source = $last_power_source then return
	$last_power_source = $source
	if $source = $POWER_SOURCE_AC then
		QueueSystemEvent("OnAC")
	else
		QueueSystemEvent("OnBattery")
	endif
endfunc



; The current power source, "AC" or "Battery". Empty when unknown.
func GetPowerSource()
	local $status = DllStructCreate("byte ac;byte flag;byte percent;byte reserved;dword lifetime;dword fulllife")
	local $result = DllCall("kernel32.dll", "bool", "GetSystemPowerStatus", "struct*", $status)
	if @error or not IsArray($result) or not $result[0] then return ""
	local $ac = DllStructGetData($status, "ac")
	if $ac = 1 then return $POWER_SOURCE_AC
	if $ac = 0 then return "Battery"
	return ""
endfunc



; A volume (USB stick, drive) arrived or left. Only volume notifications
; become USBIn / USBOut tasks; other device types are ignored.
func DeviceEventMessage($window, $message, $event, $data)

	if $window <> $GUI_session_events or $message <> $WM_DEVICECHANGE then return $GUI_RUNDEFMSG

	switch $event
		case $DBT_DEVICEARRIVAL
			if DeviceNotificationIsVolume($data) then
				local $arrival_info = GetVolumeEventInfo($data)
				CacheUSBDriveInfo($arrival_info)
				if $suspended = $OFF then RunUSBEventTasks("USBIn", $arrival_info)
			endif

		case $DBT_DEVICEREMOVECOMPLETE
			if DeviceNotificationIsVolume($data) then
				local $removal_info = EnrichUSBRemovalInfo(GetVolumeEventInfo($data))
				if $suspended = $OFF then RunUSBEventTasks("USBOut", $removal_info)
				ForgetUSBDriveInfo($removal_info)
			endif
	endswitch

	return $GUI_RUNDEFMSG
endfunc




; Remember drive details while mounted. Removals arrive after Windows has
; dropped the drive, so label and ID lookups fail; the cache fills them in.
; Rows hold letter, label and volume ID, with the count in [0][0].
func CacheUSBDriveInfo($info)
	for $i = 1 to $info[0][0]
		if $info[$i][1] = "" and $info[$i][2] = "" then continueloop
		local $index = USBCacheIndex($info[$i][0])
		if $index = 0 then
			local $count = $usb_drive_cache[0][0]+1
			ReDim $usb_drive_cache[$count+1][3]
			$usb_drive_cache[0][0] = $count
			$index = $count
		endif
		$usb_drive_cache[$index][0] = $info[$i][0]
		$usb_drive_cache[$index][1] = $info[$i][1]
		$usb_drive_cache[$index][2] = $info[$i][2]
	next
endfunc



; Fill blank labels and IDs in removal info from remembered drives.
func EnrichUSBRemovalInfo($info)

	for $i = 1 to $info[0][0]
		if $info[$i][1] <> "" and $info[$i][2] <> "" then continueloop
		local $index = USBCacheIndex($info[$i][0])
		if $index = 0 then continueloop
		if $info[$i][1] = "" then $info[$i][1] = $usb_drive_cache[$index][1]
		if $info[$i][2] = "" then $info[$i][2] = $usb_drive_cache[$index][2]
	next
	return $info
endfunc



; Row of a remembered drive letter, or 0 when unknown.
func USBCacheIndex($letter)
	for $i = 1 to $usb_drive_cache[0][0]
		if $usb_drive_cache[$i][0] = $letter then return $i
	next
	return 0
endfunc



; Remember drives already mounted at launch, so their removals match too.
func PrimeUSBDriveCache()
	local $info[1][3]
	$info[0][0] = 0
	for $bit = 0 to $DRIVE_LETTER_COUNT-1
		local $letter = Chr($DRIVE_LETTER_A + $bit)
		if DriveStatus($letter & ":\") <> "READY" then continueloop
		local $count = $info[0][0]+1
		ReDim $info[$count+1][3]
		$info[0][0] = $count
		$info[$count][0] = $letter
		$info[$count][1] = DriveGetLabel($letter & ":\")
		if @error then $info[$count][1] = ""
		$info[$count][2] = GetVolumeGuid($letter)
	next
	CacheUSBDriveInfo($info)
endfunc



; Forget removed drives so a later drive reusing the letter starts clean.
func ForgetUSBDriveInfo($info)
	local $kept[1][3] = [[0, "", ""]]

	for $i = 1 to $usb_drive_cache[0][0]
		local $gone = false
		for $j = 1 to $info[0][0]
			if $usb_drive_cache[$i][0] <> "" and $usb_drive_cache[$i][0] = $info[$j][0] then $gone = true
		next
		if $gone then continueloop
		local $count = $kept[0][0]+1
		ReDim $kept[$count+1][3]
		$kept[0][0] = $count
		$kept[$count][0] = $usb_drive_cache[$i][0]
		$kept[$count][1] = $usb_drive_cache[$i][1]
		$kept[$count][2] = $usb_drive_cache[$i][2]
	next

	$usb_drive_cache = $kept
endfunc




; Details of the drives in a volume notification. A 2D array with the count
; in [0][0] and one row per drive: letter, label and volume ID (GUID path).
; Labels and IDs may be empty when Windows cannot read them.
func GetVolumeEventInfo($data)

	local $info[1][3]
	$info[0][0] = 0
	$info[0][1] = ""
	$info[0][2] = ""
	if not $data then return $info
	local $volume = DllStructCreate("dword size;dword devtype;dword reserved;dword mask;word flags", $data)
	if @error then return $info
	local $mask = DllStructGetData($volume, "mask")

	for $bit = 0 to $DRIVE_LETTER_COUNT-1
		if not BitAND($mask, BitShift(1, $bit)) then continueloop
		local $letter = Chr($DRIVE_LETTER_A + $bit)
		local $count = $info[0][0]+1
		ReDim $info[$count+1][3]
		$info[0][0] = $count
		$info[$count][0] = $letter
		$info[$count][1] = DriveGetLabel($letter & ":\")
		if @error then $info[$count][1] = ""
		$info[$count][2] = GetVolumeGuid($letter)
	next

	return $info
endfunc




; The volume ID (GUID path) of a drive letter. Empty when unknown.
func GetVolumeGuid($letter)
	local $buffer = DllStructCreate("wchar[" & $VOLUME_GUID_CHARS & "]")
	if @error then return ""
	local $result = DllCall("kernel32.dll", "bool", "GetVolumeNameForVolumeMountPointW", _
		"wstr", $letter & ":\", "struct*", $buffer, "dword", $VOLUME_GUID_CHARS)
	if @error or not IsArray($result) or not $result[0] then return ""
	return DllStructGetData($buffer, 1)
endfunc




; Runs matching USB Tasks only while System Triggers can fire.
; Takes USBIn/USBOut and the counted drive-info array; reads definitions,
; suspension and trigger switches. Returns false when disabled or no section
; exists, true after checking its rows. An empty filter matches any drive.
; Rechecks switches before each Task and restores USB data after dispatch.
func RunUSBEventTasks($event, $info)
	if $suspended <> $OFF or not TriggerTypeFiring("system") then return false

	local $triggers = KeyBindIniReadSection($ini_path, $EVENTTRIGGERS_SECTION)
	if not IsArray($triggers) then return false
	local $usb_state = PushUSBData($info)

	local $serial = $trigger_control_serial
	for $i = 1 to $triggers[0][0]
		if $suspended <> $OFF or not TriggerTypeFiring("system") then exitloop
		local $trigger = $triggers[$i][0]
		if TriggerDisabled($trigger) then continueloop
		if $serial <> $trigger_control_serial and not TriggerControlDefinitionCurrent($EVENTTRIGGERS_SECTION, $trigger, $triggers[$i][1]) then continueloop
		if GetSystemTriggerEvent($trigger) <> $event then continueloop
		if not USBParamMatches(GetSystemTriggerParam($trigger), $info) then continueloop
		local $task = $triggers[$i][1]
		if $task = "" then continueloop
		local $previous_trigger = $current_trigger
		$current_trigger = $trigger
		debug("System event: " & $trigger, @ScriptLineNumber, 4)
		DoAction($task)
		$current_trigger = $previous_trigger
	next

	PopUSBData($usb_state)
	return true
endfunc




; Expose the arrived drive as @USBDrive (E:\), @USBLabel and @USBID for
; the task. When several drives arrive together, the first one counts.
; Anything the user already had under those names is restored after.
func PushUSBData($info)

	local $names[3] = ["USBDrive", "USBLabel", "USBID"]
	local $values[3] = ["", "", ""]
	if $info[0][0] > 0 then
		$values[0] = $info[1][0] & ":\"
		$values[1] = $info[1][1]
		$values[2] = $info[1][2]
	endif
	local $state[6] = [$var_USBDrive, $var_USBLabel, $var_USBID, false, false, false]

	for $j = 0 to 2
		if not InArray2D($known_user_tokens, $names[$j], 0) then
			local $token_count = $known_user_tokens[0][0]+1
			ReDim $known_user_tokens[$token_count+1][2]
			$known_user_tokens[0][0] = $token_count
			$known_user_tokens[$token_count][0] = $names[$j]
			$known_user_tokens[$token_count][1] = ""
			$state[3+$j] = true
		endif
		Assign("var_" & $names[$j], $values[$j], 2)
	next

	return $state
endfunc




; Restores USB token state saved before USB event tasks.
; Used after the tasks finish.
;
func PopUSBData(byref $state)
	$var_USBDrive = $state[0]
	$var_USBLabel = $state[1]
	$var_USBID = $state[2]
	local $names[3] = ["USBDrive", "USBLabel", "USBID"]
	for $j = 0 to 2
		if $state[3+$j] then ArrayRemove2D($known_user_tokens, $names[$j], 0)
	next
endfunc




; True when a USB filter matches one of the notified drives. A single
; letter (E, E:, E:\) matches the drive letter, a \\?\Volume ID matches
; exactly, and anything else matches part of the drive label.
func USBParamMatches($param, $info)

	local $clean = StringStripWS($param, $STR_STRIP_ENDS)
	if $clean = "" then return true
	local $letter = ""

	if StringLen($clean) = 1 then
		$letter = $clean
	elseif StringLen($clean) = 2 and StringRight($clean, 1) = ":" then
		$letter = StringLeft($clean, 1)
	elseif StringLen($clean) = 3 and StringMid($clean, 2, 2) = ":\" then
		$letter = StringLeft($clean, 1)
	endif

	if $letter <> "" and StringIsAlpha($letter) then
		for $i = 1 to $info[0][0]
			if $info[$i][0] = StringUpper($letter) then return true
		next
		return false
	endif

	if StringLeft($clean, 4) = "\\?\" then
		for $i = 1 to $info[0][0]
			if $info[$i][2] <> "" and StringLower($info[$i][2]) = StringLower($clean) then return true
		next
		return false
	endif

	for $i = 1 to $info[0][0]
		if $info[$i][1] <> "" and StringInStr($info[$i][1], $clean) then return true
	next
	return false
endfunc




; True when a WM_DEVICECHANGE notification points at a volume device.
func DeviceNotificationIsVolume($data)
	if not $data then return false
	local $header = DllStructCreate("dword size;dword devtype", $data)
	if @error then return false
	return DllStructGetData($header, "devtype") = $DBT_DEVTYP_VOLUME
endfunc




; Queues a system event only while its master and category are enabled.
; Takes the event name and reads do_triggers/do_system_triggers. Returns
; false if disabled or the last queued event matches; true after appending.
; Session and power watchers call this; disabled-interval events are dropped.
;
func QueueSystemEvent($event)
	if not TriggerTypeFiring("system") then return false

	local $count = $pending_system_events[0]

	if $count > 0 then
		if $pending_system_events[$count] = $event then return false
	endif

	ReDim $pending_system_events[$count+2]
	$pending_system_events[0] = $count+1
	$pending_system_events[$count+1] = $event

	return true

endfunc




; Runs queued system events in order through their tasks.
; Used by the main loop; Wake also checks missed schedules.
;
func ProcessSystemEvents()

	if $processing_system_events then return false
	$processing_system_events = true

	while $pending_system_events[0] > 0
		local $event = $pending_system_events[1]

		for $i = 1 to $pending_system_events[0]-1
			$pending_system_events[$i] = $pending_system_events[$i+1]
		next

		$pending_system_events[0] -= 1
		ReDim $pending_system_events[$pending_system_events[0]+1]

		if $event = "Lock" or $event = "Unlock" then
			if $event = $last_session_event then continueloop
			$last_session_event = $event
		endif

		if $suspended = $OFF then RunSystemEventTasks($event)
		if $event = "Wake" then CheckMissedSchedules($last_schedule_check)
	wend

	$processing_system_events = false
	return true

endfunc




; Runs matching event Tasks only while System Triggers can fire.
; Takes an event, optional event data and matching mode (none, executable
; name, exact or text; empty exact/text filters match any value). Reads
; definitions, suspension and trigger switches. Returns false when disabled
; or no section exists, true after checking its rows. Rechecks switches
; before each Task so a Task can disable later matches. Direct Windows
; notifications and polled event dispatchers share this check.
;
func RunSystemEventTasks($event, $match_value = "", $match_mode = $EVENT_MATCH_NONE)
	if $suspended <> $OFF or not TriggerTypeFiring("system") then return false

	local $triggers = KeyBindIniReadSection($ini_path, $EVENTTRIGGERS_SECTION)
	if not IsArray($triggers) then return false

	local $serial = $trigger_control_serial
	for $i = 1 to $triggers[0][0]
		if $suspended <> $OFF or not TriggerTypeFiring("system") then exitloop
		local $trigger = $triggers[$i][0]
		if TriggerDisabled($trigger) then continueloop
		if $serial <> $trigger_control_serial and not TriggerControlDefinitionCurrent($EVENTTRIGGERS_SECTION, $trigger, $triggers[$i][1]) then continueloop
		if GetSystemTriggerEvent($trigger) <> $event then continueloop
		switch $match_mode
			case $EVENT_MATCH_EXE
				if StringLower(GetSystemTriggerParam($trigger)) <> $match_value then continueloop
			case $EVENT_MATCH_EXACT
				local $exact_filter = StringStripWS(GetSystemTriggerParam($trigger), $STR_STRIPALL)
				if $exact_filter <> "" and $exact_filter <> $match_value then continueloop
			case $EVENT_MATCH_TEXT
				local $text_filter = StringStripWS(GetSystemTriggerParam($trigger), $STR_STRIP_ENDS)
				if $text_filter <> "" and StringLower($text_filter) <> StringLower($match_value) then continueloop
		endswitch
		local $task = $triggers[$i][1]
		if $task = "" then continueloop
		local $previous_trigger = $current_trigger
		$current_trigger = $trigger
		debug("System event: " & $trigger, @ScriptLineNumber, 4)
		DoAction($task)
		$current_trigger = $previous_trigger
	next

	return true
endfunc




; True when any trigger of a polled System event kind exists. The Event
; Triggers section is scanned at most every few seconds, so hungry polls
; can skip their work when nobody is listening.
func SystemTriggerInUse($usage)

	if $trigger_usage_timer = 0 or TimerDiff($trigger_usage_timer) >= $TRIGGER_USAGE_REFRESH_MS then _
		RefreshSystemTriggerUsage()
	return BitAND($trigger_usage_mask, $usage) <> 0
endfunc




; Rebuild the mask of polled System event kinds in use.
func RefreshSystemTriggerUsage()

	$trigger_usage_timer = TimerInit()
	$trigger_usage_mask = 0
	local $triggers = KeyBindIniReadSection($ini_path, $EVENTTRIGGERS_SECTION)
	if not IsArray($triggers) then return

	for $i = 1 to $triggers[0][0]
		if TriggerDisabled($triggers[$i][0]) then continueloop
		switch GetSystemTriggerEvent($triggers[$i][0])
			case "NetworkUp", "NetworkDown"
				$trigger_usage_mask = BitOR($trigger_usage_mask, $TRIGGER_USAGE_NETWORK)

			case "Idle", "IdleEnd"
				$trigger_usage_mask = BitOR($trigger_usage_mask, $TRIGGER_USAGE_IDLE)

			case "ProcessStart", "ProcessEnd"
				$trigger_usage_mask = BitOR($trigger_usage_mask, $TRIGGER_USAGE_PROCESS)

			case "BluetoothConnect", "BluetoothDisconnect"
				$trigger_usage_mask = BitOR($trigger_usage_mask, $TRIGGER_USAGE_BLUETOOTH)

			case "DisplayChange"
				$trigger_usage_mask = BitOR($trigger_usage_mask, $TRIGGER_USAGE_DISPLAY)

			case "AudioChange"
				$trigger_usage_mask = BitOR($trigger_usage_mask, $TRIGGER_USAGE_AUDIO)

			case "WifiChange"
				$trigger_usage_mask = BitOR($trigger_usage_mask, $TRIGGER_USAGE_WIFI)
		endswitch
	next
endfunc




; Forget the cached usage so the next poll rescans.
; Called whenever Event Triggers are saved, deleted or restored.
func InvalidateSystemTriggerUsage()
	$trigger_usage_timer = 0
	$timed_trigger_cache_valid = false
	$process_watch_cache_valid = false
endfunc




; The launch carried the "startup" flag. "Startup" and "Login" event tasks run
; here, once, in that order, before the user's startup_task. A flagged launch
; only counts if it is the first since this logon and we are still inside the
; logon window; the marker is written so later flagged launches fire nothing.
;
func ProcessStartupLaunch()

	local $logon_ticks = GetLogonStartTime()
	if $logon_ticks = "" then return false
	local $elapsed_ms = Int((Number(GetFileTimeNow()) - Number($logon_ticks)) / 10000)

	local $previous_stamp = KeyBindIniRead($ini_path, $my_name, $STARTUP_LOGON_MARKER_KEY, "")
	IniWrite($ini_path, $my_name, $STARTUP_LOGON_MARKER_KEY, $logon_ticks)
	if $previous_stamp = $logon_ticks then return false ; already launched flagged this logon.
	if $elapsed_ms < 0 or $elapsed_ms > $LOGIN_EVENT_WINDOW_MS then return false ; logon not fresh.

	if $suspended = $OFF then
		$doing_startup_task = true
		RunSystemEventTasks("Startup")
		RunSystemEventTasks("Login")
		$doing_startup_task = false
	endif

	return true
endfunc




; Start of the current logon session, in 100ns ticks since 1601, as a
; string. Asked of Windows directly, so other users' sessions and an
; explorer restart cannot move it. Empty on failure.
;
func GetLogonStartTime()
	local $logon = GetSessionLogonTicks()
	if $logon <> "" then return $logon
	return GetSessionExplorerTicks()
endfunc



; Logon time of our own session from Windows, validated against the
; current time. Empty when the answer is missing or implausible.
;
func GetSessionLogonTicks()

	local $session = DllCall("kernel32.dll", "bool", "ProcessIdToSessionId", "dword", @AutoItPID, "dword*", 0)
	if @error or not IsArray($session) or not $session[0] then return ""
	local $info = DllCall("wtsapi32.dll", "bool", "WTSQuerySessionInformationW", "handle", 0, _
		"dword", $session[2], "dword", $WTS_SESSION_INFO, "ptr*", 0, "dword*", 0)
	if @error or not IsArray($info) or not $info[0] then return ""
	if $info[5] <> $WTS_INFO_SIZE then
		DllCall("wtsapi32.dll", "none", "WTSFreeMemory", "ptr", $info[4])
		return ""
	endif
	local $logon = DllStructCreate("int64", $info[4]+$WTS_LOGON_OFFSET)
	local $current = DllStructCreate("int64", $info[4]+$WTS_CURRENT_OFFSET)
	local $logon_ticks = String(DllStructGetData($logon, 1))
	local $current_ticks = String(DllStructGetData($current, 1))
	DllCall("wtsapi32.dll", "none", "WTSFreeMemory", "ptr", $info[4])
	local $now_ticks = GetFileTimeNow()
	if Number($logon_ticks) < 1 or Number($logon_ticks) > Number($now_ticks) then return ""
	if Abs(Number($current_ticks)-Number($now_ticks)) > $WTS_TIME_SKEW_TICKS then return ""
	return $logon_ticks
endfunc



; Oldest explorer.exe in our own session, in 100ns ticks since 1601, as a
; string. Explorers elsewhere belong to other logons and are ignored.
; Empty on failure.
;
func GetSessionExplorerTicks()

	local $session = DllCall("kernel32.dll", "bool", "ProcessIdToSessionId", "dword", @AutoItPID, "dword*", 0)
	if @error or not IsArray($session) or not $session[0] then return ""
	local $processes = ProcessList("explorer.exe")
	if not IsArray($processes) or $processes[0][0] < 1 then return ""
	local $oldest = ""

	for $i = 1 to $processes[0][0]
		local $owner = DllCall("kernel32.dll", "bool", "ProcessIdToSessionId", "dword", $processes[$i][1], "dword*", 0)
		if @error or not IsArray($owner) or not $owner[0] then continueloop
		if $owner[2] <> $session[2] then continueloop
		local $created = GetProcessCreationTicks($processes[$i][1])
		if $created = "" then continueloop
		if $oldest = "" or Number($created) < Number($oldest) then $oldest = $created
	next

	return $oldest
endfunc




; Creation time of a process, in 100ns ticks since 1601, as a string.
;
func GetProcessCreationTicks($process_id)
	local $open = DllCall("kernel32.dll", "handle", "OpenProcess", "dword", $PROCESS_QUERY_LIMITED_INFORMATION, "bool", 0, "dword", $process_id)
	if @error or not IsArray($open) or not $open[0] then return ""
	local $created = DllStructCreate("int64")
	local $exited = DllStructCreate("int64")
	local $kernel = DllStructCreate("int64")
	local $user = DllStructCreate("int64")
	local $times = DllCall("kernel32.dll", "bool", "GetProcessTimes", "handle", $open[0], _
		"struct*", $created, "struct*", $exited, "struct*", $kernel, "struct*", $user)
	local $times_error = @error
	DllCall("kernel32.dll", "bool", "CloseHandle", "handle", $open[0])
	if $times_error or not IsArray($times) or not $times[0] then return ""
	return String(DllStructGetData($created, 1))
endfunc




; Current UTC time, in 100ns ticks since 1601, as a string.
;
func GetFileTimeNow()
	local $file_time = DllStructCreate("int64")
	DllCall("kernel32.dll", "none", "GetSystemTimeAsFileTime", "struct*", $file_time)
	if @error then return "0"
	return String(DllStructGetData($file_time, 1))
endfunc




; Fires Idle tasks after quiet time and End triggers on input.
; Used by the main loop; throttled and skipped while suspended.
;
func CheckIdleTriggers()
	if not SystemTriggerInUse($TRIGGER_USAGE_IDLE) then
		if $idle_last_input <> -1 then
			$idle_last_input = -1
			ReDim $idle_fired_triggers[1]
			$idle_fired_triggers[0] = 0
		endif
		$idle_check_timer = 0
		return
	endif

	if $idle_check_timer and TimerDiff($idle_check_timer) < $IDLE_CHECK_RATE_MS then return
	$idle_check_timer = TimerInit()
	local $input_info = DllStructCreate("dword cbSize;dword dwTime")
	DllStructSetData($input_info, "cbSize", DllStructGetSize($input_info))
	local $result = DllCall("user32.dll", "bool", "GetLastInputInfo", "struct*", $input_info)
	if @error or not IsArray($result) or not $result[0] then return
	local $last_input = DllStructGetData($input_info, "dwTime")
	local $ignored = IsIdleIgnored()

	if $last_input <> $idle_last_input then
		if $idle_last_input <> -1 and not $ignored then CheckIdleEndTriggers()
		$idle_last_input = $last_input
		ReDim $idle_fired_triggers[1]
		$idle_fired_triggers[0] = 0
	endif

	if $ignored then return
	if $suspended <> $OFF then return
	local $ticks = DllCall("kernel32.dll", "uint64", "GetTickCount64")
	if @error or not IsArray($ticks) then return
	local $idle_ms = Mod($ticks[0]-$last_input, $TICK_COUNT_WRAP)
	local $timed = GetTimedTriggerCache(), $serial = $trigger_control_serial

	for $i = 1 to $timed[0][0]
		if $serial <> $trigger_control_serial and not TriggerControlDefinitionCurrent($EVENTTRIGGERS_SECTION, $timed[$i][0], $timed[$i][3]) then continueloop
		if $timed[$i][1] <> "Idle" then continueloop
		if $timed[$i][2] < 1 or $idle_ms < $timed[$i][2]*$IDLE_MINUTE_MS then continueloop
		if InArray($idle_fired_triggers, $timed[$i][0]) then continueloop
		local $count = $idle_fired_triggers[0]+1
		ReDim $idle_fired_triggers[$count+1]
		$idle_fired_triggers[0] = $count
		$idle_fired_triggers[$count] = $timed[$i][0]
		local $previous_trigger = $current_trigger
		$current_trigger = $timed[$i][0]
		debug("System event: " & $timed[$i][0], @ScriptLineNumber, 4)
		DoAction($timed[$i][3])
		$current_trigger = $previous_trigger
	next
endfunc




; Idle ignore patterns from the global list. Split on semicolons so commas
; stay free for regex. Rebuilt at launch and whenever the option is saved.
func LoadIdleIgnore()
	$idle_ignore_patterns = ParsePatternList(KeyBindIniRead($ini_path, $my_name, "idle_ignore", ""), $IDLE_IGNORE_SEPARATOR)
	return $idle_ignore_patterns
endfunc



; True when the foreground app matches the given pattern list. Each entry
; is a regex tested against the foreground process and window title. Shared
; by the idle ignore list and per-schedule skip lists.
;
func MatchForegroundApp(byref $patterns)
	if not IsArray($patterns) or $patterns[0] < 1 then return false
	local $handle = WinGetHandle("[ACTIVE]")
	if not $handle then return false
	local $exe = GetFileNameFromPath(_WinAPI_GetWindowFileName($handle))
	local $title = WinGetTitle($handle)
	if $exe = "" and $title = "" then return false
	for $i = 1 to $patterns[0]
		if $exe <> "" and StringRegExp($exe, $patterns[$i]) then return true
		if $title <> "" and StringRegExp($title, $patterns[$i]) then return true
	next
	return false
endfunc




; Splits a semicolon pattern list into a validated array, [0] containing the
; count. Bad regexes are skipped silently. Used by the idle loader and the
; schedule skip matcher.
;
func ParsePatternList($raw, $separator)
	local $patterns[1] = [0]
	local $parts = StringSplit($raw, $separator)
	if @error then return $patterns
	for $i = 1 to $parts[0]
		local $pattern = StringStripWS($parts[$i], $STR_STRIP_ENDS)
		if $pattern = "" then continueloop
		StringRegExp("", $pattern)
		if @error = 2 then continueloop
		local $count = $patterns[0]+1
		redim $patterns[$count+1]
		$patterns[0] = $count
		$patterns[$count] = $pattern
	next
	return $patterns
endfunc




; True when the foreground app matches a semicolon-separated skip list.
; Used for per-schedule skip lists.
;
func SkipAppsMatch($skip_string)
	if StringStripWS($skip_string, $STR_STRIPALL) = "" then return false
	return MatchForegroundApp(ParsePatternList($skip_string, $IDLE_IGNORE_SEPARATOR))
endfunc




; True when the foreground app matches the global Idle ignore list.
;
func IsIdleIgnored()
	if $idle_ignore_patterns[0] < 1 then return false
	return MatchForegroundApp($idle_ignore_patterns)
endfunc



; The Idle and IdleEnd triggers with live tasks. Read once and cached;
; saving, deleting or restoring a trigger (or reloading) rebuilds it.
; Columns hold trigger, event, minutes and task, with the count in [0][0].
func GetTimedTriggerCache()
	if $timed_trigger_cache_valid then return $timed_trigger_cache
	ReDim $timed_trigger_cache[1][4]
	$timed_trigger_cache[0][0] = 0
	local $triggers = KeyBindIniReadSection($ini_path, $EVENTTRIGGERS_SECTION)

	if IsArray($triggers) then
		for $i = 1 to $triggers[0][0]
			if TriggerDisabled($triggers[$i][0]) then continueloop
			local $event = GetSystemTriggerEvent($triggers[$i][0])
			if $event <> "Idle" and $event <> "IdleEnd" then continueloop
			if $triggers[$i][1] = "" then continueloop
			local $count = $timed_trigger_cache[0][0]+1
			ReDim $timed_trigger_cache[$count+1][4]
			$timed_trigger_cache[0][0] = $count
			$timed_trigger_cache[$count][0] = $triggers[$i][0]
			$timed_trigger_cache[$count][1] = $event
			$timed_trigger_cache[$count][2] = GetSystemTriggerMinutes($triggers[$i][0])
			$timed_trigger_cache[$count][3] = $triggers[$i][1]
		next
	endif

	$timed_trigger_cache_valid = true
	return $timed_trigger_cache
endfunc




; Fire IdleEnd tasks when input returns after being away. The minutes in
; each trigger decide how long counts as away; shorter breaks fire nothing.
; Called before the idle baseline moves on, so the away time is intact.
func CheckIdleEndTriggers()
	if not SystemTriggerInUse($TRIGGER_USAGE_IDLE) then return
	if $suspended <> $OFF then return
	local $ticks = DllCall("kernel32.dll", "uint64", "GetTickCount64")
	if @error or not IsArray($ticks) then return
	local $away_ms = Mod($ticks[0]-$idle_last_input, $TICK_COUNT_WRAP)
	local $timed = GetTimedTriggerCache(), $serial = $trigger_control_serial

	for $i = 1 to $timed[0][0]
		if $serial <> $trigger_control_serial and not TriggerControlDefinitionCurrent($EVENTTRIGGERS_SECTION, $timed[$i][0], $timed[$i][3]) then continueloop
		if $timed[$i][1] <> "IdleEnd" then continueloop
		if $timed[$i][2] < 1 or $away_ms < $timed[$i][2]*$IDLE_MINUTE_MS then continueloop
		local $previous_trigger = $current_trigger
		$current_trigger = $timed[$i][0]
		debug("System event: " & $timed[$i][0], @ScriptLineNumber, 4)
		DoAction($timed[$i][3])
		$current_trigger = $previous_trigger
	next
endfunc




; Poll the network connection and queue NetworkUp / NetworkDown on change.
; The first check only records the state, so nothing fires at launch.
func CheckNetworkTriggers()
	if not SystemTriggerInUse($TRIGGER_USAGE_NETWORK) then
		$last_network_connected = ""
		$network_check_timer = 0
		return
	endif
	if $network_check_timer and TimerDiff($network_check_timer) < $NETWORK_CHECK_RATE_MS then return
	$network_check_timer = TimerInit()
	local $connected = GetNetworkConnected()
	if $last_network_connected = "" then
		$last_network_connected = $connected
		return
	endif
	if $connected = $last_network_connected then return
	$last_network_connected = $connected
	if $connected then
		QueueSystemEvent("NetworkUp")
	else
		QueueSystemEvent("NetworkDown")
	endif
endfunc




; True when Windows reports any network connection.
func GetNetworkConnected()
	local $flags = DllStructCreate("dword")
	local $result = DllCall("wininet.dll", "bool", "InternetGetConnectedState", "struct*", $flags, "dword", 0)
	if @error or not IsArray($result) then
		if $last_network_connected = "" then return true
		return $last_network_connected
	endif
	return $result[0] = true
endfunc




; Poll watched programs and fire ProcessStart / ProcessEnd tasks on change.
; New programs only record their state, so running apps do not fire at launch.
func CheckProcessTriggers()

	if not SystemTriggerInUse($TRIGGER_USAGE_PROCESS) then return
	if $process_check_timer and TimerDiff($process_check_timer) < $PROCESS_CHECK_RATE_MS then return
	$process_check_timer = TimerInit()
	local $watched = GetWatchedProcessNames()
	if not IsArray($watched) or $watched[0] = 0 then
		if $process_watch_names[0] > 0 then
			ReDim $process_watch_names[1]
			ReDim $process_watch_running[1]
			$process_watch_names[0] = 0
			$process_watch_running[0] = 0
		endif
		return
	endif
	SyncProcessWatchState($watched)

	for $i = 1 to $watched[0]
		local $exe = $watched[$i]
		local $running = ProcessExists($exe) <> 0
		local $index = ProcessWatchIndex($exe)
		if $index = 0 then continueloop
		if $running = ($process_watch_running[$index] <> 0) then continueloop
		if $running then
			$process_watch_running[$index] = 1
		else
			$process_watch_running[$index] = 0
		endif
		if $suspended <> $OFF then continueloop
		if $running then
			RunProcessEventTasks("ProcessStart", $exe)
		else
			RunProcessEventTasks("ProcessEnd", $exe)
		endif
	next
endfunc




; Distinct program names watched by ProcessStart / ProcessEnd triggers.
; Lowercase, with [0] containing the count. Read once and cached; saving,
; deleting or restoring a trigger (or reloading) rebuilds it.
func GetWatchedProcessNames()

	if $process_watch_cache_valid then return $process_watch_cache
	ReDim $process_watch_cache[1]
	$process_watch_cache[0] = 0
	local $triggers = KeyBindIniReadSection($ini_path, $EVENTTRIGGERS_SECTION)

	if IsArray($triggers) then
		for $i = 1 to $triggers[0][0]
			if TriggerDisabled($triggers[$i][0]) then continueloop
			local $event = GetSystemTriggerEvent($triggers[$i][0])
			if $event <> "ProcessStart" and $event <> "ProcessEnd" then continueloop
			local $exe = StringLower(StringStripWS(GetSystemTriggerParam($triggers[$i][0]), $STR_STRIPALL))
			if $exe = "" or InArray($process_watch_cache, $exe) then continueloop
			local $count = $process_watch_cache[0]+1
			ReDim $process_watch_cache[$count+1]
			$process_watch_cache[0] = $count
			$process_watch_cache[$count] = $exe
		next
	endif

	$process_watch_cache_valid = true
	return $process_watch_cache
endfunc




; Keep watch state aligned with the watched list. New entries record the
; current state without firing; stale entries are dropped.
func SyncProcessWatchState($watched)

	for $i = 1 to $watched[0]
		if ProcessWatchIndex($watched[$i]) then continueloop
		local $count = $process_watch_names[0]+1
		ReDim $process_watch_names[$count+1]
		ReDim $process_watch_running[$count+1]
		$process_watch_names[0] = $count
		$process_watch_running[0] = $count
		$process_watch_names[$count] = $watched[$i]
		if ProcessExists($watched[$i]) then
			$process_watch_running[$count] = 1
		else
			$process_watch_running[$count] = 0
		endif
	next

	local $kept_names[1] = [0]
	local $kept_running[1] = [0]

	for $i = 1 to $process_watch_names[0]
		if not InArray($watched, $process_watch_names[$i]) then continueloop
		$count = $kept_names[0]+1
		ReDim $kept_names[$count+1]
		ReDim $kept_running[$count+1]
		$kept_names[0] = $count
		$kept_running[0] = $count
		$kept_names[$count] = $process_watch_names[$i]
		$kept_running[$count] = $process_watch_running[$i]
	next

	$process_watch_names = $kept_names
	$process_watch_running = $kept_running
endfunc




; Position of a program in the watch state, or 0 when not watched.
func ProcessWatchIndex($exe)
	for $i = 1 to $process_watch_names[0]
		if $process_watch_names[$i] = $exe then return $i
	next
	return 0
endfunc




; Fire ProcessStart / ProcessEnd tasks watching a program name.
func RunProcessEventTasks($event, $exe)
	return RunSystemEventTasks($event, $exe, $EVENT_MATCH_EXE)
endfunc




; Poll Bluetooth gadgets and queue BluetoothConnect / BluetoothDisconnect
; when one appears or leaves. The first check only records what is there,
; so nothing fires at launch, and nothing is polled without triggers.
func CheckBluetoothTriggers()

	if $bluetooth_check_timer and TimerDiff($bluetooth_check_timer) < $BLUETOOTH_CHECK_RATE_MS then return
	$bluetooth_check_timer = TimerInit()
	if not SystemTriggerInUse($TRIGGER_USAGE_BLUETOOTH) then
		$bluetooth_baseline_done = false
		return
	endif
	local $current = GetConnectedBluetoothIds()
	if not $bluetooth_read_ok then return
	if not IsArray($current) then return
	if not $bluetooth_baseline_done then
		$bluetooth_known = $current
		$bluetooth_baseline_done = true
		return
	endif

	for $i = 1 to $current[0]
		if not InArray($bluetooth_known, $current[$i]) then QueueSystemEvent("BluetoothConnect")
	next

	for $i = 1 to $bluetooth_known[0]
		if not InArray($current, $bluetooth_known[$i]) then QueueSystemEvent("BluetoothDisconnect")
	next

	$bluetooth_known = $current
endfunc




; Addresses of the Bluetooth gadgets currently connected, as hex strings.
; Paired-but-sleeping gadgets are not listed, so arrivals and departures
; mean real connects and disconnects. The result only counts when
; $bluetooth_read_ok is set, so a failed read never looks like every
; gadget leaving at once.
func GetConnectedBluetoothIds()

	local $empty[1] = [0]
	$bluetooth_read_ok = false
	local $search = DllStructCreate("dword dwSize;int auth;int remembered;int unknown;int connected;int inquiry;byte timeout;byte pad[7];ptr radio")
	if @error then return $empty
	DllStructSetData($search, "dwSize", DllStructGetSize($search))
	DllStructSetData($search, "auth", 1)
	DllStructSetData($search, "remembered", 1)
	DllStructSetData($search, "connected", 1)
	; Unknown and inquiry stay off: remembered gadgets only, no slow radio scan.
	local $device = DllStructCreate("dword dwSize;byte addr[8];dword class;int connected;int remembered;int authenticated;word seen[8];word used[8];wchar name[248]")
	if @error then return $empty
	DllStructSetData($device, "dwSize", DllStructGetSize($device))
	local $find = DllCall("BluetoothAPIs.dll", "handle", "BluetoothFindFirstDevice", "struct*", $search, "struct*", $device)
	if @error or not IsArray($find) then return $empty

	if $find[0] = 0 or $find[0] = -1 then
		local $search_error = DllCall("kernel32.dll", "dword", "GetLastError")
		if not @error and IsArray($search_error) and $search_error[0] = $ERROR_NO_MORE_ITEMS then
			$bluetooth_read_ok = true
			return $empty
		endif
		return $empty
	endif

	local $ids[1] = [0]
	local $scan_ok = true

	while true
		if DllStructGetData($device, "connected") then
			local $id = ""
			for $byte = 6 to 1 step -1
				$id &= Hex(DllStructGetData($device, "addr", $byte), 2)
			next
			local $count = $ids[0]+1
			ReDim $ids[$count+1]
			$ids[0] = $count
			$ids[$count] = $id
		endif
		local $next = DllCall("BluetoothAPIs.dll", "bool", "BluetoothFindNextDevice", "handle", $find[0], "struct*", $device)
		if @error or not IsArray($next) then
			$scan_ok = false
			exitloop
		endif
		if $next[0] then continueloop
		local $next_error = DllCall("kernel32.dll", "dword", "GetLastError")
		if @error or not IsArray($next_error) or $next_error[0] <> $ERROR_NO_MORE_ITEMS then $scan_ok = false
		exitloop
	wend

	DllCall("BluetoothAPIs.dll", "bool", "BluetoothFindDeviceClose", "handle", $find[0])
	if not $scan_ok then return $empty
	$bluetooth_read_ok = true
	return $ids
endfunc




; Exposes one event value as an @token for the running task. Registers the
; name once so detokenizing finds it, sets the matching global, and returns
; the prior state for the matching pop. Used by display, audio and wifi
; tasks, which each expose a single value.
func PushEventToken($token_name, $token_value)
	local $was_registered = InArray2D($known_user_tokens, $token_name, 0)
	local $state[3] = [Eval("var_" & $token_name), $was_registered, $token_name]
	if not $was_registered then
		local $token_count = $known_user_tokens[0][0]+1
		redim $known_user_tokens[$token_count+1][2]
		$known_user_tokens[0][0] = $token_count
		$known_user_tokens[$token_count][0] = $token_name
		$known_user_tokens[$token_count][1] = ""
	endif
	Assign("var_" & $token_name, $token_value, 2)
	return $state
endfunc




; Restores the token state saved by the matching push.
; Used after display, audio and wifi tasks finish.
func PopEventToken(byref $state)
	Assign("var_" & $state[2], $state[0], 2)
	if not $state[1] then ArrayRemove2D($known_user_tokens, $state[2], 0)
endfunc




; Monitor count with desktop size, e.g. "2|3840x1080". Empty when the count
; cannot be read.
func GetDisplaySignature()
	local $count = _WinAPI_GetSystemMetrics($SM_CMONITORS)
	if @error then return ""
	return $count & "|" & @DesktopWidth & "x" & @DesktopHeight
endfunc




; Checks screens and fires DisplayChange tasks on change. The first check
; only remembers the layout, so nothing fires at launch. Skipped entirely
; without DisplayChange triggers.
func CheckDisplayTriggers()
	if not SystemTriggerInUse($TRIGGER_USAGE_DISPLAY) then
		$last_display_signature = ""
		return
	endif
	if $display_check_timer and TimerDiff($display_check_timer) < $DISPLAY_CHECK_RATE_MS then return
	$display_check_timer = TimerInit()
	local $signature = GetDisplaySignature()
	if $signature = "" then return
	if $last_display_signature = "" then
		$last_display_signature = $signature
		return
	endif
	if $signature = $last_display_signature then return
	$last_display_signature = $signature
	if $suspended <> $OFF then return
	RunDisplayEventTasks(StringLeft($signature, StringInStr($signature, "|")-1))
endfunc




; Fires DisplayChange tasks whose count matches. An empty filter matches any
; change, otherwise only the named count fires. Exposes @DisplayCount for
; the task.
func RunDisplayEventTasks($count)
	local $token_state = PushEventToken("DisplayCount", $count)
	local $ran = RunSystemEventTasks("DisplayChange", $count, $EVENT_MATCH_EXACT)
	PopEventToken($token_state)
	return $ran
endfunc




; Playback device count with device names, e.g. "2|Speakers, Headphones".
; Empty when the list cannot be read.
func GetAudioSignature()
	local $total = DllCall("winmm.dll", "uint", "waveOutGetNumDevs")
	if @error or not IsArray($total) then return ""
	local $names = ""
	for $i = 0 to $total[0]-1
		local $caps = DllStructCreate("ushort maker;ushort product;dword version;char name[32];dword formats;ushort channels;ushort reserved;dword support")
		if @error then exitloop
		local $read = DllCall("winmm.dll", "uint", "waveOutGetDevCapsA", "uint", $i, "struct*", $caps, "uint", DllStructGetSize($caps))
		if @error or not IsArray($read) or $read[0] <> 0 then continueloop
		if $names <> "" then $names &= ", "
		$names &= DllStructGetData($caps, "name")
	next
	return $total[0] & "|" & $names
endfunc




; Checks playback devices and fires AudioChange tasks on change. The first
; check only remembers the devices, so nothing fires at launch. Skipped
; entirely without AudioChange triggers.
func CheckAudioTriggers()
	if not SystemTriggerInUse($TRIGGER_USAGE_AUDIO) then
		$last_audio_signature = ""
		return
	endif
	if $audio_check_timer and TimerDiff($audio_check_timer) < $AUDIO_CHECK_RATE_MS then return
	$audio_check_timer = TimerInit()
	local $signature = GetAudioSignature()
	if $signature = "" then return
	if $last_audio_signature = "" then
		$last_audio_signature = $signature
		return
	endif
	if $signature = $last_audio_signature then return
	$last_audio_signature = $signature
	if $suspended <> $OFF then return
	RunAudioEventTasks(StringMid($signature, StringInStr($signature, "|")+1))
endfunc




; Fires every enabled AudioChange task with @AudioDevice set to the current
; device names. Used after a verified device swap.
func RunAudioEventTasks($devices)
	local $token_state = PushEventToken("AudioDevice", $devices)
	local $ran = RunSystemEventTasks("AudioChange")
	PopEventToken($token_state)
	return $ran
endfunc




; Return the joined wifi network without starting a child process. An absent
; adapter or disconnected interface gives an empty name. API failures set
; @error, so callers keep their previous network until the next check.
func GetCurrentSSID()
	local $opened = DllCall("wlanapi.dll", "dword", "WlanOpenHandle", "dword", $WLAN_API_VERSION, "ptr", 0, "dword*", 0, "handle*", 0)
	if @error or not IsArray($opened) then return SetError(1, 0, "")
	if $opened[0] = $ERROR_SERVICE_NOT_ACTIVE then return ""
	if $opened[0] <> 0 then return SetError(1, 0, "")
	local $handle = $opened[4]
	local $interfaces = DllCall("wlanapi.dll", "dword", "WlanEnumInterfaces", "handle", $handle, "ptr", 0, "ptr*", 0)
	local $ssid = "", $failed = false
	if @error or not IsArray($interfaces) or $interfaces[0] <> 0 then
		$failed = true
	else
		local $list = DllStructCreate("dword count;dword index", $interfaces[3])
		if @error then
			$failed = true
		else
			for $i = 0 to DllStructGetData($list, "count")-1
				local $interface_ptr = $interfaces[3] + DllStructGetSize($list) + $i*$WLAN_INTERFACE_INFO_SIZE
				local $interface = DllStructCreate("byte guid[16];wchar description[256];dword state", $interface_ptr)
				if @error then
					$failed = true
					exitloop
				endif
				if DllStructGetData($interface, "state") <> $WLAN_INTERFACE_CONNECTED then continueloop
				local $connection = DllCall("wlanapi.dll", "dword", "WlanQueryInterface", "handle", $handle, "ptr", $interface_ptr, _
					"dword", $WLAN_CURRENT_CONNECTION, "ptr", 0, "dword*", 0, "ptr*", 0, "ptr", 0)
				if @error or not IsArray($connection) or $connection[0] <> 0 then
					$failed = true
					exitloop
				endif
				local $attributes = DllStructCreate("dword state;dword mode;wchar profile[256];dword length;byte ssid[32]", $connection[6])
				if @error or DllStructGetData($attributes, "length") > $WLAN_SSID_MAX_LENGTH then
					$failed = true
				else
					local $length = DllStructGetData($attributes, "length")
					if $length then $ssid = StringStripWS(BinaryToString(BinaryMid(DllStructGetData($attributes, "ssid"), 1, $length), $SB_UTF8), $STR_STRIP_ENDS)
				endif
				DllCall("wlanapi.dll", "none", "WlanFreeMemory", "ptr", $connection[6])
				if $failed or $ssid <> "" then exitloop
			next
		endif
		DllCall("wlanapi.dll", "none", "WlanFreeMemory", "ptr", $interfaces[3])
	endif
	DllCall("wlanapi.dll", "dword", "WlanCloseHandle", "handle", $handle, "ptr", 0)
	if $failed then return SetError(1, 0, "")
	return $ssid
endfunc




; Checks the joined wifi network and fires WifiChange tasks on change. The
; first check only remembers the network, so nothing fires at launch. A
; failed lookup keeps the old network. Skipped without WifiChange triggers.
func CheckWifiTriggers()
	if not SystemTriggerInUse($TRIGGER_USAGE_WIFI) then
		$last_wifi_ssid = "?"
		return
	endif
	if $wifi_check_timer and TimerDiff($wifi_check_timer) < $WIFI_CHECK_RATE_MS then return
	$wifi_check_timer = TimerInit()
	local $ssid = GetCurrentSSID()
	if @error then return
	if $last_wifi_ssid = "?" then
		$last_wifi_ssid = $ssid
		return
	endif
	if $ssid = $last_wifi_ssid then return
	$last_wifi_ssid = $ssid
	if $suspended <> $OFF then return
	RunWifiEventTasks($ssid)
endfunc




; Fires WifiChange tasks whose network matches. An empty filter matches any
; change, otherwise only the named network fires. Exposes @SSID for the
; task, empty when wifi dropped.
func RunWifiEventTasks($ssid)
	local $token_state = PushEventToken("SSID", $ssid)
	local $ran = RunSystemEventTasks("WifiChange", $ssid, $EVENT_MATCH_TEXT)
	PopEventToken($token_state)
	return $ran
endfunc




; Read the user's window triggers from the ini and fill $window_triggers
; array with all the current window triggers and their tasks.
func GetWindowTriggers($preserve_enabled=false)

	debug("GetWindowTriggers()   ----------------------------------------->", @ScriptLineNumber, 3)

	; Pick up the list of window_triggers.
	$window_triggers = KeyBindIniReadSection($ini_path, $WINTRIGGERS_SECTION)

	if IsArray($window_triggers) then
		; Parse the user syntax once. Foreground checks can now use these fields
		; without repeatedly stripping switches, timings and class delimiters.
		redim $parsed_window_triggers[$window_triggers[0][0]+1][6]
		$parsed_window_triggers[0][0] = $window_triggers[0][0]

		for $i = 1 to $window_triggers[0][0]
			local $catcher = $window_triggers[$i][0]
			local $params = StripWinTrigger($catcher)
			SwitchClassBraces($catcher)
			$parsed_window_triggers[$i][0] = $window_triggers[$i][0] ; raw trigger
			$parsed_window_triggers[$i][1] = $window_triggers[$i][1] ; task
			$parsed_window_triggers[$i][2] = $catcher                ; Win* catcher
			$parsed_window_triggers[$i][3] = $params[1]              ; exact match
			$parsed_window_triggers[$i][4] = $params[0]              ; fire always
			$parsed_window_triggers[$i][5] = $params[2]              ; grace timing
		next

		debugPrintArray($window_triggers, "$window_triggers:", @ScriptLineNumber, 3)

		; Window triggers fire once per window. Individual triggers can
		; still force "always" with a "*" prefix (see StripWinTrigger).
	else
		if not $preserve_enabled then $do_window_triggers = $OFF
		redim $parsed_window_triggers[1][6]
		$parsed_window_triggers[0][0] = 0
	endif
endfunc




; StartForegroundWatcher()
;
; Register for foreground-window changes. If registration fails, the regular
; watcher falls back to the user's trigger_rate polling interval.
;
func StartForegroundWatcher()

	if $foreground_hook then return true
	$foreground_hook_attempted = true

	$foreground_callback = DllCallbackRegister("ForegroundEventProc", "none", "ptr;dword;hwnd;long;long;dword;dword")

	if not $foreground_callback then
		debug("Unable to register foreground-window callback; using polling.", @ScriptLineNumber, 1)
		QueueForegroundWindow()
		return false
	endif

	$foreground_hook = _WinAPI_SetWinEventHook($EVENT_SYSTEM_FOREGROUND, $EVENT_SYSTEM_FOREGROUND, _
			DllCallbackGetPtr($foreground_callback), 0, 0, $WINEVENT_OUTOFCONTEXT)

	if not $foreground_hook then
		debug("Unable to register foreground-window hook; using polling.", @ScriptLineNumber, 1)
		DllCallbackFree($foreground_callback)
		$foreground_callback = 0
		QueueForegroundWindow()
		return false
	endif

	$foreground_poll_timer = TimerInit()
	QueueForegroundWindow()
	return true
endfunc




; StopForegroundWatcher()
;
; Release the event hook and callback. Safe to call after partial setup.
;
func StopForegroundWatcher()
	if $foreground_hook then _WinAPI_UnhookWinEvent($foreground_hook)
	if $foreground_callback then DllCallbackFree($foreground_callback)
	$foreground_hook = 0
	$foreground_callback = 0
	$pending_foreground_handle = 0
	$foreground_event_pending = false
	$foreground_hook_attempted = false
	$foreground_poll_timer = 0
endfunc




; SyncForegroundWatcher()
;
; Keep foreground notifications while Window Triggers or usage need them.
;
func SyncForegroundWatcher()
	if $usage_running or ($do_triggers = $ON and $do_window_triggers = $ON) then
		if not $foreground_hook_attempted then StartForegroundWatcher()
		QueueForegroundWindow()
	else
		StopForegroundWatcher()
	endif
endfunc




; QueueForegroundWindow()
;
; Queue the current foreground HWND for normal, non-callback processing.
;
func QueueForegroundWindow()
	local $active_now = WinGetHandle("[active]")
	if not $active_now then return false

	$pending_foreground_handle = $active_now
	$foreground_event_pending = true
	return true
endfunc




; ForegroundEventProc()
;
; Records the latest HWND for triggers and timestamps every usage change.
; UsageQueue() only captures identity and timing; no tasks or file writes run
; here. Trigger processing could re-enter a task already running.
;
func ForegroundEventProc($hook, $event, $window_handle, $object_id, $child_id, $thread_id, $event_time)
	#forceref $hook, $object_id, $child_id, $thread_id
	if $event <> $EVENT_SYSTEM_FOREGROUND then return
	UsageQueue($window_handle, $event_time)
	if not $window_handle then return
	$pending_foreground_handle = $window_handle
	$foreground_event_pending = true
endfunc




; CheckForegroundWatcher()
;
; Process queued foreground events, with a slow safety poll. If the hook is
; unavailable, we retain the original trigger_rate polling behaviour.
;
func CheckForegroundWatcher()

	if not $foreground_hook_attempted then StartForegroundWatcher()

	if $foreground_event_pending then
		local $active_now = $pending_foreground_handle
		$foreground_event_pending = false
		$pending_foreground_handle = 0
		return GetCurrentWindow($active_now)
	endif

	local $poll_rate = $FOREGROUND_SAFETY_RATE
	if not $foreground_hook then $poll_rate = $trigger_rate

	if $foreground_poll_timer = 0 or TimerDiff($foreground_poll_timer) >= $poll_rate then
		$foreground_poll_timer = TimerInit()
		return GetCurrentWindow()
	endif

	return -1
endfunc




; GetCurrentWindow()
;
; Capture the current foreground HWND and title for change detection, queues
; and WinMove(). Returns -1 when there is nothing new to process.
;
; This function only fires if master and Window Triggers are $ON
;
; This function fires a *lot*, so it is designed to be quickish.
;
func GetCurrentWindow($active_now=0)

	debug("GetCurrentWindow()   ------------------------------------------>", @ScriptLineNumber, 3)

	; User is Alt-Tabbing, pointless to check this window.
	if _IsPressed($VK_MENU) and _IsPressed($VK_TAB) then return -1

	; Event handles can become stale before the main loop processes them.
	if not $active_now or not WinActive($active_now) then $active_now = WinGetHandle("[active]")
	if not $active_now or $active_now = $last_seen_handle then return -1
	$last_seen_handle = $active_now

	$current_handle = $active_now
	$current_window = WinGetTitle($current_handle)
	$current_window_trigger = ""

	; We already have the exact HWND, so there is no reason to enumerate every
	; open desktop window merely to discover this title.
	if not $current_window or StringInStr($ignore_windows, "" & $current_window) then return -1

	; Trigger matching happens after stale fire-once state is updated.
	return 0
endfunc




; Return the first trigger matching the foreground window. When $actionable is
; true, skip triggers that are queued or have already fired for this lifecycle.
func FindActiveWindowTrigger($actionable=false)

	$current_window_trigger = ""

	for $trigger_index = 1 to $parsed_window_triggers[0][0]
		if TriggerDisabled($parsed_window_triggers[$trigger_index][0]) then continueloop
		local $previous_matchmode = SetCatcherMode($parsed_window_triggers[$trigger_index][3])
		local $is_match = WinActive($parsed_window_triggers[$trigger_index][2])
		ResetCatcher($previous_matchmode)
		if not $is_match then continueloop

		local $raw_trigger = $parsed_window_triggers[$trigger_index][0]
		if not $current_window_trigger then $current_window_trigger = $raw_trigger
		if not $actionable then return $trigger_index
		if not $parsed_window_triggers[$trigger_index][1] then continueloop

		; Overlapping catchers are legal. Skip an ineligible first match and
		; retain the old behaviour of choosing the next actionable trigger.
		if TriggerInCommandQueues($raw_trigger) then continueloop
		local $fire_once = $ON
		if $parsed_window_triggers[$trigger_index][4] then $fire_once = $OFF
		if $fire_once = $ON and InArray2D($triggered_windows, $raw_trigger, 0) then continueloop
		$current_window_trigger = $raw_trigger
		return $trigger_index
	next

	return 0
endfunc




; SwitchedWindows()
;
; Runs just before CheckActiveWin4Task()
;
; The user switched to a new App/Window.
; Let's get our triggered list up-to-date.
;
; NOTE: This fires whenever the foreground HWND changes. Browser tab changes
; do not normally change the HWND, so they remain intentionally invisible.
;
; We only run this check at the moment a window activates.
; Either that, or we'd be checking all the time for stale windows.
;
func SwitchedWindows($final=false)

	debug("SwitchedWindows()   ------------------------------------------->", @ScriptLineNumber, 3)

	local $previous_matchmode = false
	local $entry_matchmode = AutoItSetOption("WinTitleMatchMode")
	local $got_new_window = false
	local $do_remove[1] = [0]
	debugPrintArray($triggered_windows, "$triggered_windows:", @ScriptLineNumber, 6)

	for $k = 1 to $triggered_windows[0][0]
		local $tmp_fire_once = $ON
		debug("$k: =>" & $k & "<=", @ScriptLineNumber, 5)
		debugPrintArray($triggered_windows, "$triggered_windows:", @ScriptLineNumber, 4)

		local $check_triggered_app = $triggered_windows[$k][0] ; full trigger string
		debug("$check_triggered_app: =>" & $check_triggered_app & "<=", @ScriptLineNumber, 5)

		local $exact_match = false

		; Per-trigger override - "*" fires always.
		if StringLeft($check_triggered_app, 1) = "*" then
			CLT($check_triggered_app, "*")
			$tmp_fire_once = $OFF
		endif

		; NOT for windows that /always/ trigger.
		; They didn't get saved to triggered list, anyway.
		;
		if $tmp_fire_once = $ON then
			; Exact match.
			if StringLeft($check_triggered_app, 1) = "|" then
				CLT($check_triggered_app, "|")
				$exact_match = true
			endif

			; It could be REGEXP, or it could be timing.
			GetWindowTimings($check_triggered_app)
			SwitchClassBraces($check_triggered_app)
			debug("$check_triggered_app: =>" & $check_triggered_app & "<=", @ScriptLineNumber, 5)

			; Set Matching mode.
			$previous_matchmode = SetCatcherMode($exact_match)

			local $remove_trigger
			local $grace_period = $triggered_windows[$k][1]
			debug("$grace_period: =>" & $grace_period & "<=", @ScriptLineNumber, 5)

			; We are here to set a final timestamp.
			; Quickly move through the list.
			;
			if $final then
				; It's not active, but it was, *just* a moment ago.
				; Set final timestamp on deactivating a particular window (killing or switching away from).
				if $final = $triggered_windows[$k][0] then
					ArrayAdd2D($triggered_windows, $triggered_windows[$k][0] & "**" & $grace_period & "**" & _NowCalc(), true, true, "**")
					exitloop
				endif
			else
				local $timestamp = $triggered_windows[$k][2]
				local $window_age = 0
				if $timestamp then $window_age = _DateDiff("s", $timestamp, _NowCalc())
				local $err = @Error
				if $err then debug("@Error: =>" & $err & "<=", @ScriptLineNumber, 1)
				debug("$timestamp: =>" & $timestamp & "<=", @ScriptLineNumber, 5)
				debug("$window_age: =>" & $window_age & "<=", @ScriptLineNumber, 5)

				; This window is CURRENTLY ACTIVE, but NOT yet processed.
				if not $got_new_window and WinActive($check_triggered_app) then
					debug("$check_triggered_app: [ACTIVE] =>" & $check_triggered_app & "<=", @ScriptLineNumber, 5)
					$got_new_window = true

					; After "grace" period, remove trigger from triggered list.
					; If $grace_period is zero, no grace period is set, so triggered once means
					if $grace_period <> 0 then
						if $window_age >= $grace_period then ; Remove this trigger from the triggered list.
							debug("GRACE Period Over for: =>" & $check_triggered_app & "<=", @ScriptLineNumber, 5)
							ArrayAdd($do_remove, $triggered_windows[$k][0])
							ResetCatcher($previous_matchmode)
							continueloop
						endif

						; We're not ignoring the user's actions (user chose this option!)
						; and so we reset the timestamp. The Grace period counter begins afresh.
						if $fixed_trigger_delay = $OFF then
							ArrayAdd2D($triggered_windows, $triggered_windows[$k][0] & "**" & $grace_period & "**" & _NowCalc(), true, true, "**")
						endif
					endif;$grace_period <> 0
				else ; NOT the active window.
					; Although not active, we check our triggered window still exists.
					; If not, its trigger should be removed from the triggered list
					; (so it can fire afresh on window's re-activation)
					; So long as its grace period has expired, that is.

					$remove_trigger = false

					; This triggered window no longer exists.
					if not WinExists($check_triggered_app) then
						; A Grace period was set with the original Catcher.
						if $grace_period <> 0 then
							; And has now expired.
							if $window_age >= $grace_period then $remove_trigger = true
						else
							; No Grace period set. Remove trigger.
							$remove_trigger = true
						endif

						; But only if its grace (if applicable) is over.
						if $remove_trigger then ArrayAdd($do_remove, $triggered_windows[$k][0])
					endif
				endif;WinActive()

				; Reset at every loop AND when all-done.
				ResetCatcher($previous_matchmode)
			endif;$final = true

			ResetCatcher($previous_matchmode)
		endif;$tmp_fire_once = $ON
	next;$triggered_windows[..]

	; Remove stale entries.
	if $do_remove[0] then
		for $r = 1 to $do_remove[0]
			ArrayRemove2D($triggered_windows, $do_remove[$r], 0)
		next
	endif

	ResetCatcher($entry_matchmode)
	debugPrintArray($triggered_windows, "$triggered_windows:", @ScriptLineNumber, 4)
endfunc




; CheckActiveWin4Task()
;
; Check if the NEW active window has an associated task and if so, action it.
;
; $trigger_index points at the already parsed and matched trigger record.
func CheckActiveWin4Task($trigger_index)

	debug("CheckActiveWin4Task()   --------------------------------------->", @ScriptLineNumber, 3)

	if $block then return
	if $trigger_index < 1 or $trigger_index > $parsed_window_triggers[0][0] then return false

	local $serial = $trigger_control_serial
	local $raw_trigger = $parsed_window_triggers[$trigger_index][0]
	local $my_task = $parsed_window_triggers[$trigger_index][1]
	; Tasks may reload the trigger table, so retain everything needed afterwards.
	local $timings = $parsed_window_triggers[$trigger_index][5]
	local $tmp_fire_once = $ON
	if $parsed_window_triggers[$trigger_index][4] then $tmp_fire_once = $OFF

	debug("Checking Triggered Tasks for: =>" & $raw_trigger & "<=", @ScriptLineNumber, 2)
	if TriggerInCommandQueues($raw_trigger) then return false
	if $tmp_fire_once = $ON and InArray2D($triggered_windows, $raw_trigger, 0) then return false

	if $my_task then
		$current_trigger = $raw_trigger
		local $ret = DoAction($my_task)
		debug("DoAction() returned: =>" & $ret & "<=", @ScriptLineNumber, 3)
		debug("@Error: =>" & @Error & "<=", @ScriptLineNumber, 1)
		debug("@Extended: =>" & @Extended & "<=", @ScriptLineNumber, 2)
	endif

	if $block_time then
		AdlibRegister( "ActionUnBlocker", $block_time*1000)
		$block = true
	endif

	if $my_task and $tmp_fire_once = $ON and ($serial = $trigger_control_serial or TriggerControlDefinitionCurrent($WINTRIGGERS_SECTION, $raw_trigger, $my_task)) then
		AddTriggerToTriggeredList($raw_trigger, $timings)
	endif
endfunc




; We have actioned a window trigger; make a note, so we don't action it again.
; Unless it is "forced". Store a "triggered at" timestamp, and any timing info.
; This trigger may have a "grace" period.
;
func AddTriggerToTriggeredList(byref $trigger, $time=0)

	debug("AddTriggerToTriggeredList()   --------------------------------->", @ScriptLineNumber, 3)

	if not $trigger then return
	local $grace_period

	if $time <> 0 then
		$grace_period = UserTimeToUnitTime($time, "s")
		debug("Applying 'Grace' period for: " & $trigger & " (" & $grace_period & " seconds)", @ScriptLineNumber, 4)
	endif

	ArrayAdd2D($triggered_windows, $trigger & "**" & $grace_period & "**" & _NowCalc(), true, false, "**")
	debugPrintArray($triggered_windows, "$triggered_windows:", @ScriptLineNumber, 3)
endfunc




; Now the functions those action called.
;
func ________________________________ACTIONS()
endfunc




; Action user HotKeys (or startup tasks / command-line) .
; Global HotKey Function. Where everything /almost/ happens.
;
; Optional capture_result=true returns a map with started/value/error/
; extended from DoAction(). Default callers retain their existing return
; value; an existing Wait() queue leaves started false in the captured map.
func KeyBindAction($override_task="", $and_exit=false, $explorer_context=default, $capture_result=false)

	debug("KeyBindAction()   --------------------------------------------->", @ScriptLineNumber, 3)

	if $capture_result then
		local $execution[]
		$execution["started"] = false
		$execution["value"] = false
		$execution["error"] = 0
		$execution["extended"] = 0
	endif

	; Each trigger can have only ONE queue. This trigger already has one.
	if TriggerInCommandQueues($current_trigger) then
		if $capture_result then return $execution
		return
	endif

	local $my_hotkey
	local $do_action = false
	local $previous_matchmode = false

	if $override_task then
		$current_task = $override_task
	else
		$my_hotkey = $current_trigger
		; You really don't want recursive hotkey action.
		; if InArray($known_keys, $my_hotkey) then
		if not IsWheelTrigger($my_hotkey) and not IsClickTrigger($my_hotkey) then HotKeySet($my_hotkey)
		; endif
		$current_task = KeyBindIniRead($ini_path, $GLOBALS, $my_hotkey, "")
	endif

	if not $my_hotkey and not $override_task then return

	if $my_hotkey then debug("PRESSED:=>>>XXX>>> $my_hotkey: >>>XXX>>>" & $my_hotkey & "<<<XXX<<<=" , @ScriptLineNumber, 4)
	debug("current_task: =>" & $current_task & "<=" , @ScriptLineNumber, 2)

	$current_task = StringStripWS($current_task, $STR_STRIP_ENDS)
	if $current_task <> "" then $do_action = true

	local $my_win_title = $GLOBALS

	; App-specific setting could still override global key.
	if not $override_task then
		for $i = 1 to $custom_apps[0]
			if $custom_apps[$i] = $GLOBALS then continueloop

			$my_win_title = $custom_apps[$i]
			local $exact_match = false
			debug("checking keys for: =>" & $my_win_title & "<=" , @ScriptLineNumber, 6)

			; Exact match.
			if StringLeft($my_win_title, 1) = "|" then
				CLT($my_win_title, "|")
				$exact_match = true
			endif

			; Timings not used here, but still need to be stripped off.
			GetWindowTimings($my_win_title)

			; We will access the original value again later at $custom_apps[$i]
			SwitchClassBraces($my_win_title)

			; Don't waste time reading prefs if it's not the active window.
			$previous_matchmode = SetCatcherMode($exact_match)
			local $is_active = WinActive($my_win_title)
			ResetCatcher($previous_matchmode)

			if not $is_active then
				debug("Window not active: " & $my_win_title, @ScriptLineNumber, 6)
				continueloop
			endif

			; From here on in, we are working with the active window, for sure.
			debug("IT'S ACTIVE:=>>> XXX >>> XXX >>> XXX >>>" & $my_win_title, @ScriptLineNumber, 5)

			; It might be better to grab ALL values ONE TIME at init, create an array of values.
			; Anyway, check if there exists a HotKey for this app.
			local $my_task = KeyBindIniRead($ini_path, $custom_apps[$i], $my_hotkey, "") ; un-friendly title
			debug("Checking: " & $custom_apps[$i] & " for HotKey: " & $my_hotkey & ": Task =>"&$my_task&"<=",@ScriptLineNumber, 6)

			if not $my_task then continueloop

			if $my_task = "-" then
				debug("Override Global Task: =>" & $custom_apps[$i] & "<=" , @ScriptLineNumber, 6)
				$current_task = ""
				debug("$current_task: =>" & $current_task & "<=", @ScriptLineNumber, 5)
				$do_action = false
				exitloop
			else
				debug("App Task is VALID: =>" & $my_task & "<=" , @ScriptLineNumber, 5)
				$current_task = $my_task
				debug("$current_task: =>" & $current_task & "<=", @ScriptLineNumber, 5)
				$do_action = true
				exitloop
			endif
		next
	endif

	debug("FINAL Command(s): =>" & $current_task & "<=" , @ScriptLineNumber, 4)

	if $do_action then
		debug("*** MATCH! *** " & " DoAction() =>>> XXX >>> XXX >>>" & $current_task, @ScriptLineNumber, 4)
		RecorderBeginForeign($current_trigger, $current_task, $override_task <> "")
		local $ret = DoAction($current_task, $and_exit, 1, $explorer_context)
		local $task_error = @error, $task_extended = @extended
		if $capture_result then
			$execution["started"] = true
			$execution["value"] = $ret
			$execution["error"] = $task_error
			$execution["extended"] = $task_extended
		endif
		RecorderEndForeign()
		debug("DoAction(KeyBindAction()) returned: =>" & $ret & "<=", @ScriptLineNumber, 3)
		debug("@Error: =>" & @Error & "<=", @ScriptLineNumber, 1)
		debug("@Extended: =>" & @Extended & "<=", @ScriptLineNumber, 2)
		elseif IsWheelTrigger($my_hotkey) or IsClickTrigger($my_hotkey) then
		debug("No action for wheel trigger:" & $my_hotkey & " (pass-through, nothing sent)...", @ScriptLineNumber, 4)
	else
		; A bound HotKey with no task passes straight through. Bare words can
		; never be deliberate HotKeys, so swallow those instead of typing them.
		if StringLen($my_hotkey) > 1 and StringRegExp($my_hotkey, "^[A-Za-z0-9_]+$") then
			debug("Swallowing bogus trigger, nothing sent: =>" & $my_hotkey & "<=", @ScriptLineNumber, 1)
		else
			debug("No action for:" & $my_hotkey & " Send()ing to current window...", @ScriptLineNumber, 4)
			SendWait($my_hotkey)
		endif
	endif

	if not $override_task and not IsWheelTrigger($my_hotkey) and not IsClickTrigger($my_hotkey) and $suspended = $OFF and InArray($known_keys, $my_hotkey) then HotKeySet($my_hotkey , "HotKeyBindAction")
	if $capture_result then return $execution
endfunc




;
; global:
; $current_task = Launch(|SystemPropertiesAdvanced.exe)**Wait(System)**Activate(System)**Pause(500)**^{tab}**Pause(50)**{tab}{tab}{tab}{space}{down}{enter}
; or.
; $current_task = @DataDir\Scripts\control.kc
; $current_trigger = HotKey/Window Title/Startup Task

; GO!
;
; THIS is where stuff gets told to happen.
; Window triggers and HotKeys get actioned here.
;
; Send DoAction() an entire task string, which can be one or more commands
; separated by double-asterisk ("**"). The string can also be the path to a
; KeyBind script, itself containing poterntially many commands (some of which
; may be in turn, be script file paths..).
;
; The outermost executing task owns pauses acquired by dialogs and waiting
; speech. Nested scripts and iterations share that ownership. Every task
; return releases it; modeless viewers retain their outstanding restoration.
; A queued Wait() releases this execution before its continuation resumes.
; Top-level calls capture Explorer selection; nested calls share it. A
; supplied [selection, error] context resumes a queued snapshot. Every
; return restores the interrupted caller's selection and capture error.
;
; Strips one HotKey form to its lowercase base key. Takes the raw binding;
; reads nothing. Removes the disabled marker and leading modifiers, then any
; braces, returning the first word lowercased. SendTextNeedsUnbind() uses
; this to compare bindings against sent keystrokes.
func HotKeyBaseKey($hotkey)
	$hotkey = StripDisabledMarker($hotkey)
	$hotkey = HotKeyConflictForm($hotkey)
	while StringLeft($hotkey, 1) = "^" or StringLeft($hotkey, 1) = "!" or StringLeft($hotkey, 1) = "+" or StringLeft($hotkey, 1) = "#"
		$hotkey = StringTrimLeft($hotkey, 1)
	wend
	if StringLeft($hotkey, 1) = "{" then
		local $close = StringInStr($hotkey, "}")
		if $close = 0 then return StringLower($hotkey)
		$hotkey = StringMid($hotkey, 2, $close-2)
		local $space = StringInStr($hotkey, " ")
		if $space then $hotkey = StringLeft($hotkey, $space-1)
	endif
	return StringLower($hotkey)
endfunc


; Collects the bindings that sent keystrokes could trigger. Takes the exact
; SEND text; reads known_keys and the system HotKeys. Tokenizes literal
; characters and brace groups, matching base keys case-insensitively through
; HotKeyBaseKey(). Returns a counted array of key|target pairs for the
; overlapping bindings, empty when nothing can fire. Anything unclassifiable
; returns every candidate, matching the old full unbind. Modifiers alone never
; match. DoAction() unbinds and rebinds only the returned pairs around the
; send, so rapid keystrokes keep working while genuine recursion stays safe.
func SendTextClashingHotKeys($send_text)
	local $clash[1] = [0]
	local $candidates[1] = [0]
	for $index = 1 to $known_keys[0]
		if TriggerDisabled($known_keys[$index]) then continueloop
		ArrayAdd($candidates, $known_keys[$index] & "|HotKeyBindAction")
	next
	if $abort_hotkey <> "" then ArrayAdd($candidates, $abort_hotkey & "|AbortKeyBind")
	if $record_hotkey <> "" then ArrayAdd($candidates, $record_hotkey & "|RecorderToggle")
	if $capslock_info = $ON then ArrayAdd($candidates, "{CAPSLOCK}|ShowWindowInfoTip")
	local $matched[]
	local $pos = 1, $length = StringLen($send_text)
	while $pos <= $length
		local $char = StringMid($send_text, $pos, 1)
		local $token = ""
		if $char = "{" then
			local $close = StringInStr($send_text, "}", 0, 1, $pos)
			if $close <= $pos then return $candidates
			$token = StringMid($send_text, $pos+1, $close-$pos-1)
			local $space = StringInStr($token, " ")
			if $space then $token = StringLeft($token, $space-1)
			$token = StringLower($token)
			if $token = "" then return $candidates
			$pos = $close+1
		elseif $char = "^" or $char = "!" or $char = "+" or $char = "#" then
			$pos += 1
			continueloop
		else
			$token = StringLower($char)
			$pos += 1
		endif
		if MapExists($matched, $token) then continueloop
		$matched[$token] = true
		for $candidate = 1 to $candidates[0]
			local $at = StringInStr($candidates[$candidate], "|", 0, -1)
			if HotKeyBaseKey(StringLeft($candidates[$candidate], $at-1)) = $token then ArrayAdd($clash, $candidates[$candidate])
		next
	wend
	return $clash
endfunc


func DoAction(byref $task_string, $and_exit=false, $script_depth=1, $explorer_context=default)

	if $script_depth > $MAX_SCRIPT_DEPTH then
		debug("Maximum script recursion depth exceeded: " & $script_depth, @ScriptLineNumber, 1)
		return SetError($DO_ACTION_DEPTH_ERROR, $script_depth, "Beyond three levels of recursion, space-time has been known to warp and bend, please re-organize your script logic!")
	endif

	; Event servicing must not restart the iteration owning this trigger.
	if $script_depth = 1 and MapExists($foreach_running, $current_trigger) then return false

	local $hook_sequence_opened = BeginHookSeq()
	$task_hooks_depth += 1
	local $parent_item = $foreach_item
	local $parent_foreach_depth = $foreach_depth
	local $parent_script_call = $script_call_active
	local $parent_explorer_selection = $explorer_selection
	local $parent_explorer_error = $explorer_selection_error
	local $parent_list_source_signals = $list_source_signals
	if $script_depth = 1 then
		local $task_list_source_signals[]
		$list_source_signals = $task_list_source_signals
		if IsArray($explorer_context) then
			$explorer_selection = $explorer_context[0]
			$explorer_selection_error = $explorer_context[1]
		else
			$explorer_selection = GetExplorerSelection()
			$explorer_selection_error = @error
		endif
		$foreach_item = ""
		$foreach_depth = 0
		$script_call_active = false
		RecordRunHistory($task_string)
	endif

	local $next_task = $task_string
	local $first_task = true

	while true
		local $return_value = DoActionStep($next_task, $and_exit, $script_depth)
		local $error = @Error
		local $extended = @Extended

		; Preserve the task-string transformation performed by the first script.
		if $first_task then
			$task_string = $next_task
			$first_task = false
		endif

		if $error <> $DO_ACTION_TAIL_CALL then
			$foreach_item = $parent_item
			$foreach_depth = $parent_foreach_depth
			$script_call_active = $parent_script_call
			$explorer_selection = $parent_explorer_selection
			$explorer_selection_error = $parent_explorer_error
			if $script_depth = 1 then $list_source_signals = $parent_list_source_signals
			$task_hooks_depth -= 1
			if not $task_hooks_depth and $task_hooks_restore then
				$task_hooks_restore = false
				DialogHooksResume(true, false)
			endif
			EndHookSeq($hook_sequence_opened)
			return SetError($error, $extended, $return_value)
		endif

		; The previous script has finished. Run its final script call in this frame.
		$next_task = $return_value
		$and_exit = false
	wend
endfunc




; Separates task steps while preserving commands that contain other tasks.
; Reads task text and returns a count-prefixed command array. Menu(),
; CountDown(), ForEach(), SentinelControl() and NewSentinel() retain **
; and LF inside balanced parentheses; quoted Sentinel settings ignore braces;
; outside them either separator starts a step. The script flag removes
; column-one comments outside owned lists/tasks. DoActionStep() calls this.
func SplitTaskCommands($task_string, $from_file=false)
	local $commands[1] = [0]
	local $part = ""
	local $command_depth = 0
	local $nested_task = false, $sentinel_parameters = false, $sentinel_quote = ""

	for $index = 1 to StringLen($task_string)
		; Script comments are removed only outside a command-owned list/task.
		if $from_file and not $nested_task and StringMid($task_string, $index, 1) = ";" and ($index = 1 or StringMid($task_string, $index-1, 1) = @LF) then
			local $line_end = StringInStr($task_string, @LF, 0, 1, $index)
			if not $line_end then exitloop
			$index = $line_end
			continueloop
		endif
		if $part = "" and (StringMid($task_string, $index, 5) = "Menu(" or StringMid($task_string, $index, 10) = "CountDown(" or StringMid($task_string, $index, 8) = "ForEach(") then $nested_task = true
		if $part = "" and (StringMid($task_string, $index, 16) = "SentinelControl(" or StringMid($task_string, $index, 12) = "NewSentinel(") then
			$nested_task = true
			$sentinel_parameters = true
		endif
		local $character = StringMid($task_string, $index, 1)
		local $quoted_character = false
		if $sentinel_parameters then
			if $sentinel_quote <> "" then
				$quoted_character = true
				if $character = $sentinel_quote then
					if StringMid($task_string, $index+1, 1) = $sentinel_quote then
						$part &= $character
						$index += 1
					else
						$sentinel_quote = ""
					endif
				endif
			elseif ($character = '"' or $character = "'") and (StringRight($part, 1) = "=" or StringRight($part, 1) = "|") then
				$sentinel_quote = $character
				$quoted_character = true
			endif
		endif
		if $nested_task and not $quoted_character then
			if $character = "(" then $command_depth += 1
			if $character = ")" then $command_depth -= 1
			if $command_depth = 0 and $character = ")" then
				$nested_task = false
				$sentinel_parameters = false
			endif
		endif

		if not $nested_task and (StringMid($task_string, $index, 2) = "**" or $character = @LF) then
			ArrayAdd($commands, $part)
			$part = ""
			if $character <> @LF then $index += 1
		else
			$part &= $character
		endif
	next

	ArrayAdd($commands, $part)
	return $commands
endfunc




; Services independent events without changing the calling task's context.
; Reads the current task, trigger, window expectation, HotKey execution
; state, @Item and @ExitValue. CheckStuff() runs with no iteration item and
; permits other HotKeys during processing and the optional sleep. True
; requests a sleep before restoring caller state: $loop_delay milliseconds
; unless a wait duration is supplied. False skips the sleep. Other
; user-variable changes remain.
; Returns true. Pause(), Sleep(), iteration boundaries and pending iteration
; Wait() and waiting speech call this.
func ServiceTaskEvents($wait=false, $wait_ms=default)
	local $task = $current_task
	local $done = $done_commands
	local $trigger = $current_trigger
	local $handle = $last_win_handle
	local $catcher = $last_win_catcher
	local $item = $foreach_item
	local $depth = $foreach_depth
	local $handling = $handling_hotkey
	local $exit_value = Eval("var_ExitValue")
	$foreach_item = ""
	$foreach_depth = 0
	$handling_hotkey = false
	CheckStuff()
	if $wait then
		if $wait_ms = default then $wait_ms = $loop_delay
		Sleep($wait_ms)
	endif
	$handling_hotkey = $handling
	$current_task = $task
	$done_commands = $done
	$current_trigger = $trigger
	$last_win_handle = $handle
	$last_win_catcher = $catcher
	$foreach_item = $item
	$foreach_depth = $depth
	local $exit_row[2] = ["ExitValue", $exit_value]
	ArrayAdd2D($known_user_tokens, $exit_row, true, true)
	Assign("var_ExitValue", $exit_value, 2)
	return true
endfunc


; Applies one task to each nonempty list entry in its original order.
; Reads literal text, a ReadTextSource() source, or file:<path>. Only literal
; text decodes INI-style escapes; file and variable values retain backslashes.
; The list is captured once and split on LF after line-ending normalization.
; Reads $current_trigger and $loop_delay; $foreach_running prevents this
; trigger from restarting during event servicing. Reads and restores
; $foreach_item and $foreach_depth; nested tasks receive
; the current entry as @Item. Empty lines are skipped, spaces are preserved.
; Returns completed-item count; errors return that count with @error set to
; the task error or a DO_ACTION_FOREACH_* error. False results alone are not
; errors. DoActionStep() calls this; Wait() finishes an item before advancing.
func CommandForEach($command, $and_exit, $script_depth)
	if StringRight($command, 1) <> ")" then return SetError($DO_ACTION_FOREACH_PARAMETERS, 0, 0)
	TrimCommandLine($command, true)
	local $separator = StringInStr($command, "|")
	if not $separator then return SetError($DO_ACTION_FOREACH_PARAMETERS, 0, 0)
	local $source = StringLeft($command, $separator-1)
	local $task = StringStripWS(StringMid($command, $separator+1), $STR_STRIP_ENDS)
	if $task = "" then return SetError($DO_ACTION_FOREACH_PARAMETERS, 0, 0)
	local $source_kind = ""
	local $list = ReadListSource($source, $source_kind)
	local $source_error = @error
	local $source_extended = @extended
	if $source_error then return SetError($source_error, $source_extended, 0)
	$list = UnifyCRLF($list, @LF)
	local $items = StringSplit($list, @LF, $STR_ENTIRESPLIT)
	local $parent_item = $foreach_item
	local $parent_depth = $foreach_depth
	local $completed = 0
	local $error = 0
	local $extended = 0
	local $owner_trigger = $current_trigger
	local $service_timer = TimerInit()
	if not $parent_depth then $foreach_running[$owner_trigger] = true
	$foreach_depth += 1
	for $index = 1 to $items[0]
		if $items[$index] = "" then continueloop
		$foreach_item = $items[$index]
		local $item_task = $task
		local $item_result = DoAction($item_task, $and_exit, $script_depth+1)
		$error = @error
		$extended = @extended
		if $error = $DO_ACTION_BREAK then
			$error = 0
			$extended = 0
			exitloop
		endif
		if $error = $DO_ACTION_CONTINUE then
			$error = 0
			$extended = 0
		elseif $error then
			if $error = $DO_ACTION_RETURN then $completed = $item_result
			exitloop
		else
			$completed += 1
		endif
		if $index < $items[0] and TimerDiff($service_timer) >= $loop_delay then
			ServiceTaskEvents()
			$service_timer = TimerInit()
		endif
	next
	if not $parent_depth then MapRemove($foreach_running, $owner_trigger)
	$foreach_item = $parent_item
	$foreach_depth = $parent_depth
	return SetError($error, $extended, $completed)
endfunc


; Pairs While steps before running a task so malformed blocks cannot run.
; Takes the counted task steps, reads no globals, and returns a map from
; opening index to closing index. Returns false for an unmatched delimiter,
; a missing condition, an empty body or an EndWhile with arguments.
func PairWhileSteps(byref $steps)
	local $ends[], $starts[1] = [0]
	for $index = 1 to $steps[0]
		local $step = StringStripWS($steps[$index], $STR_STRIP_ENDS)
		if StringLeft($step, 6) = "While(" then
			if StringRight($step, 1) <> ")" or StringStripWS(StringMid($step, 7, StringLen($step)-7), $STR_STRIP_ENDS) = "" then return false
			ArrayAdd($starts, $index)
		elseif StringLeft($step, 9) = "EndWhile(" then
			if $step <> "EndWhile()" or not $starts[0] then return false
			local $start = $starts[$starts[0]]
			if $index = $start+1 then return false
			if StringStripWS(_ArrayToString($steps, "", $start+1, $index-1), $STR_STRIP_ENDS) = "" then return false
			$ends[$start] = $index
			ArrayDelete($starts, $starts[0])
		endif
	next
	if $starts[0] then return false
	return $ends
endfunc


; Repeats a task while its If-style condition matches. Takes the original
; While step, body, exit flag and script depth. Reads current_trigger and
; loop_delay, and uses the iteration context so Wait retains the body.
; Returns the number of completed bodies, excluding Break/Continue passes.
; A Return or task error propagates with its result and error flags. Services
; events periodically and prevents this trigger restarting its own iteration.
func CommandWhile($condition, $body, $and_exit, $script_depth)
	local $parent_depth = $foreach_depth, $owner_trigger = $current_trigger
	local $completed = 0, $error = 0, $extended = 0, $service_timer = TimerInit()
	if not $parent_depth then $foreach_running[$owner_trigger] = true
	$foreach_depth += 1
	while true
		local $test = ExpandCountTokens($condition)
		if not ConditionalIF($test) then exitloop
		local $iteration = $body
		local $result = DoAction($iteration, $and_exit, $script_depth+1)
		$error = @error
		$extended = @extended
		if $error = $DO_ACTION_BREAK then
			$error = 0
			$extended = 0
			exitloop
		endif
		if $error = $DO_ACTION_CONTINUE then
			$error = 0
			$extended = 0
		elseif $error then
			if $error = $DO_ACTION_RETURN then $completed = $result
			exitloop
		else
			$completed += 1
		endif
		if TimerDiff($service_timer) >= $loop_delay then
			ServiceTaskEvents()
			$service_timer = TimerInit()
		endif
	wend
	if not $parent_depth then MapRemove($foreach_running, $owner_trigger)
	$foreach_depth = $parent_depth
	return SetError($error, $extended, $completed)
endfunc


; A cute menu, wherever uour mouse is.
; Supply alternating labels|actions. A lone "-" adds a separator.
; Only the chosen action is parsed.
func CommandMenu($command, $script_depth)
	if StringRight($command, 1) <> ")" or StringLen($command) > $MENU_MAX_COMMAND_LENGTH then return false
	local $parameters = StringMid($command, 6, StringLen($command)-6)
	local $parts[1] = [0]
	local $part = ""
	local $depth = 0
	local $max_items = Int(@DesktopHeight / $MENU_ITEM_HEIGHT)

	for $index = 1 to StringLen($parameters)
		local $character = StringMid($parameters, $index, 1)
		if $character = "(" then $depth += 1
		if $character = ")" then $depth -= 1
		if $depth < 0 then return false

		if $character = "|" and $depth = 0 then
			ArrayAdd($parts, StringStripWS($part, $STR_STRIP_ENDS))
			if $parts[0] > $max_items * 2 then return false
			$part = ""
		else
			$part &= $character
		endif
	next

	if $depth then return false
	ArrayAdd($parts, StringStripWS($part, $STR_STRIP_ENDS))
	if $parts[0] < 2 or $parts[0] > $max_items * 2 then return false

	local $item_count = 0
	local $action_count = 0
	$index = 1

	while $index <= $parts[0]
		$item_count += 1

		if $parts[$index] = "-" then
			$index += 1
		else
			if $index = $parts[0] or $parts[$index] = "" or $parts[$index+1] = "" then return false
			$action_count += 1
			$index += 2
		endif

		if $item_count > $max_items then return false
	wend

	if not $action_count then return false

	local $menu = _GUICtrlMenu_CreatePopup()
	if not $menu then return false
	local $menu_actions[1] = [0]
	$index = 1

	while $index <= $parts[0]
		if $parts[$index] = "-" then
			_GUICtrlMenu_AddMenuItem($menu, "")
			$index += 1
		else
			ArrayAdd($menu_actions, $parts[$index+1])
			_GUICtrlMenu_AddMenuItem($menu, StringReplace(DeTokenizeString($parts[$index]), "&", "&&"), $menu_actions[0])
			$index += 2
		endif
	wend

	local $mouse_position = MouseGetPos()
	local $foreground_window = WinGetHandle("[ACTIVE]")
	local $menu_window = GUICreate("", 1, 1, $mouse_position[0], $mouse_position[1], $WS_POPUP, $WS_EX_TOOLWINDOW)
	GUISetState(@SW_SHOW, $menu_window)
	_WinAPI_SetForegroundWindow($menu_window)
	if not WinActive($menu_window) then WinActivate($menu_window)

	if not WinActive($menu_window) then
		debug("Menu() could not activate its popup window.", @ScriptLineNumber, 1)
		_GUICtrlMenu_DestroyMenu($menu)
		GUIDelete($menu_window)
		return false
	endif

	; The popup now owns the foreground. The click hook can be paused while
	; this thread waits for a choice, without losing the popup's focus.
	local $pause_mouse_hook = IsClickTrigger($current_trigger) and $low_level_hooks = $ON
	local $restart_hooks = false
	if $pause_mouse_hook then $restart_hooks = DialogHooksSuspend(false)
	local $menu_timer = TimerInit()
	local $selection = _GUICtrlMenu_TrackPopupMenu($menu, $menu_window, $mouse_position[0], $mouse_position[1], _
		$MENU_ALIGN_LEFT, $MENU_ALIGN_TOP, $MENU_RETURN_COMMAND)
	debug("Menu() selection: " & $selection & ", open for " & Int(TimerDiff($menu_timer)) & " ms", @ScriptLineNumber, 4)
	_GUICtrlMenu_DestroyMenu($menu)
	GUIDelete($menu_window)

	if $selection < 1 or $selection > $menu_actions[0] then
		if $pause_mouse_hook then DialogHooksResume($restart_hooks, false)
		return false
	endif

	if $foreground_window then WinActivate($foreground_window)
	local $action = $menu_actions[$selection]
	local $result = DoAction($action, false, $script_depth+1)
	local $error = @Error
	local $extended = @Extended
	if $pause_mouse_hook then DialogHooksResume($restart_hooks, false)
	return SetError($error, $extended, $result)
endfunc




; Tally every executed command, whatever fired it. The count lives in memory
; and is checkpointed to temp every minute. The ini is touched once on exit.
func CountAction()
	$session_counter += 1
	return $session_counter
endfunc


; Checkpoint this session tally to temp, never touching the user ini.
func SaveSessionCounterTemp()
	if $session_counter = $session_counter_flushed then return false
	local $handle = FileOpen($counter_path, $FO_OVERWRITE + $FO_CREATEPATH)
	if $handle = -1 then return false
	FileWrite($handle, $session_counter)
	FileClose($handle)
	$session_counter_flushed = $session_counter
	$session_counter_timer = TimerInit()
	return true
endfunc


; Add this session tally to the ini once, then wipe the temp file.
; Re-reads the ini fresh so edits made during the session are kept.
func FinalizeSessionCounter()
	if $session_counter <= 0 then
		FileDelete($counter_path)
		return false
	endif
	local $stored_counter = Int(KeyBindIniRead($ini_path, $my_name, "action_counter", 0))
	if not IniWrite($ini_path, $my_name, "action_counter", $stored_counter + $session_counter) then return false
	$session_counter = 0
	$session_counter_flushed = 0
	FileDelete($counter_path)
	return true
endfunc


; Puts Windows to sleep or hibernate when Shutdown() alone is refused
; while power requests are active. Takes $hibernate (false requests sleep,
; true requests hibernate); reads no globals. Returns true when Windows
; accepted the request, false when the power call and the Shutdown()
; fallback both failed. Tries forced SetSuspendState first, then Shutdown().
; The PC sleeps during the call and execution continues after wake; hibernate
; needs Windows hibernation enabled or it returns false. Called from the
; systemsleep and systemhibernate cases, once per hotkey press.
func PowerSuspend($hibernate=false)
	local $power_result = DllCall("powrprof.dll", "boolean", "SetSuspendState", "boolean", $hibernate, "boolean", true, "boolean", false)
	if not @error and IsArray($power_result) and $power_result[0] then return true
	if $hibernate then return Shutdown($SD_HIBERNATE) ? true : false
	return Shutdown($SD_STANDBY) ? true : false
endfunc


; Runs the next command step from a task string.
; Used by the task runner; loads file tasks and splits commands.
;
func DoActionStep(byref $task_string, $and_exit=false, $script_depth=1)

	debug("DoAction()   -------------------------------------------------->", @ScriptLineNumber, 4)

	if $am_sending then
		debug("ALREADY SENDING!: =>" & $task_string & "<=", @ScriptLineNumber, 1)
		return SetError(-3, 0, false)
	endif

	; We accept file paths as task commands, so long as this is the ONLY
	; command in the task. NOT THIS: command()**C:\path\script.kc**command()
	; You can easily put ALL those commands inside script.kc! Or even create
	; a wrapper script which calls other scripts. Nested scripts are supported.

	local $from_file = false
	local $caller_index = 0
	local $parent_task = $current_task
	local $parent_done = $done_commands
	local $task_color_format = $picker_color_format
	local $task_color_revision = $picker_color_format_revision

	local $test_task_string = DeTokenizeString(FixPathSlashes($task_string))
	; task was a file path - read tasks from the file.
	if FileExists($test_task_string) then
		debug("Reading Tasks from FILE: $task_string: =>" & $task_string & "<=", @ScriptLineNumber, 4)
		$task_string = FileRead($test_task_string)

		if @Error then
			debug("@Error => Invalid tasks script!", @ScriptLineNumber, 1)
			return "Invalid tasks script!"
		endif

		$task_string = UnifyCRLF(StringStripWS($task_string, $STR_STRIP_ENDS), @LF)
		$current_task = $task_string
		$from_file = true
	endif
	; Remember this step's script folder so Run() finds files beside the
	; calling script, clearing folders left by deeper scripts now done.
	if $from_file and StringInStr($test_task_string, "\") then
		$script_caller_dirs[$script_depth] = StringLeft($test_task_string, StringInStr($test_task_string, "\", 0, -1) - 1)
	else
		$script_caller_dirs[$script_depth] = ""
	endif
	for $caller_index = $script_depth+1 to UBound($script_caller_dirs)-1
		$script_caller_dirs[$caller_index] = ""
	next

	debug("task_string: =>" & $task_string & "<=", @ScriptLineNumber, 2)
	debug("from_file: =>" & $from_file & "<=", @ScriptLineNumber, 2)

	CLT($task_string, "**")
	$current_task = $task_string
	local $task_array = SplitTaskCommands($task_string, $from_file)
	local $while_ends[]
	if StringInStr($task_string, "While(") then
		$while_ends = PairWhileSteps($task_array)
		if not IsMap($while_ends) then
			$current_task = $parent_task
			return SetError($DO_ACTION_SCRIPT_SYNTAX, 0, false)
		endif
	endif
	$task_string = _ArrayToString($task_array, "**", 1)
	$current_task = $task_string
	debugPrintArray($task_array, "$task_array:", @ScriptLineNumber, 3)

	; Keep a note of the completed commands, in case we need to create a queue after Wait()
	$done_commands = ""
	local $error[2] = [0]
	local $return_value = ""
	local $conditional_depth = 0
	local $conditional_result[1] = [false]
	local $conditional_active[1] = [true]
	local $conditional_else_seen[1] = [false]

	; A fresh top-level task starts with no expected window.
	; Nested script calls keep their parent's expectation.
	if $script_depth = 1 then
		$last_win_handle = 0
		$last_win_catcher = ""
	endif

	; Run through the user's commands in order.
	for $i = 1 to $task_array[0]
		local $my_user_command = StringStripWS($task_array[$i], $STR_STRIP_ENDS)

		$done_commands &= "**" & $my_user_command

		; comment lines in script files.
		if $from_file and StringLeft($my_user_command, 1) = ";" then continueloop

		local $command_is_if = StringLeft($my_user_command, 3) = "If("
		local $command_is_if_not = StringLeft($my_user_command, 6) = "IfNot("
		local $command_is_else = StringLeft($my_user_command, 6) = "Else()"
		local $command_is_end_if = StringLeft($my_user_command, 7) = "EndIf()"
		local $conditional_branch_active = true
		if $conditional_depth then $conditional_branch_active = $conditional_active[$conditional_depth]
		local $while_start = $i, $while_end = 0, $while_body = ""
		if MapExists($while_ends, $i) then
			$while_end = $while_ends[$i]
			$while_body = _ArrayToString($task_array, "**", $i+1, $while_end-1)
			$done_commands &= "**" & $while_body & "**" & $task_array[$while_end]
			$i = $while_end
			if not $conditional_branch_active then continueloop
			$my_user_command = StringStripWS($my_user_command, $STR_STRIP_ENDS)
		endif
		if not $conditional_branch_active and not $command_is_if and not $command_is_if_not and _
				not $command_is_else and not $command_is_end_if then continueloop
		if not $while_end and StringLeft($my_user_command, 6) <> "Count(" then $my_user_command = ExpandCountTokens($my_user_command)

		debug("Running my_user_command: =>" & $my_user_command & "<=" , @ScriptLineNumber, 5)

		CountAction()

		local $before_command_clipboard = GetClipBoardSequence()

		; Switch compares loosely, so only string labels live in it;
		; the boolean and file tests below run as plain ifs where = means =.
		local $command_type = ""
		if $explorer_selection_error and StringInStr($my_user_command, "@ExplorerSelection", 0) then
			DisplayTooltipMessage("Unable to read the Explorer selection. The task has stopped.", $EXPLORER_SELECTION_NOTICE_MS, $TIP_TITLE)
			$error[0] = $explorer_selection_error
			$return_value = false
			exitloop
		endif
		if StringInStr($my_user_command, "(") then $command_type = StringLower(GetCommandType($my_user_command))

		if $command_is_if or $command_is_if_not then
			local $condition_result = false
			if $conditional_branch_active then $condition_result = ConditionalIF($my_user_command, $command_is_if_not)
			$conditional_depth += 1
			redim $conditional_result[$conditional_depth+1]
			redim $conditional_active[$conditional_depth+1]
			redim $conditional_else_seen[$conditional_depth+1]
			$conditional_result[$conditional_depth] = $condition_result
			$conditional_active[$conditional_depth] = $conditional_branch_active and $condition_result
			$conditional_else_seen[$conditional_depth] = false
			$return_value = $condition_result
		elseif $command_is_else then
			if not $conditional_depth then
				debug("Else() has no matching If() or IfNot().", @ScriptLineNumber, 1)
				$error[0] = $DO_ACTION_CONDITIONAL_ERROR
				exitloop
			endif

			if $conditional_else_seen[$conditional_depth] then
				debug("Conditional block contains more than one Else().", @ScriptLineNumber, 1)
				$error[0] = $DO_ACTION_CONDITIONAL_ERROR
				exitloop
			endif

			local $parent_branch_active = true
			if $conditional_depth > 1 then $parent_branch_active = $conditional_active[$conditional_depth-1]
			$conditional_else_seen[$conditional_depth] = true
			$conditional_active[$conditional_depth] = $parent_branch_active and not $conditional_result[$conditional_depth]
		elseif $command_is_end_if then
			if not $conditional_depth then
				debug("EndIf() has no matching If() or IfNot().", @ScriptLineNumber, 1)
				$error[0] = $DO_ACTION_CONDITIONAL_ERROR
				exitloop
			endif

			$conditional_depth -= 1
		else
			switch $command_type
		; "internal" commands.
			case "editinifile"
				$return_value = EditIniFile()

			case "opendatadir"
				$return_value = OpenDataDir()

			case "opentempdir"
				$return_value = OpenTempDir()

			case "opensentinelfolder"
				$return_value = OpenSentinelFolder($my_user_command)

			case "resetsequence"
				$return_value = ResetSequenceCount($my_user_command)

			case "sentinelcontrol"
				$return_value = SentinelControl($my_user_command)

			case "sentinels"
				$return_value = Sentinels($my_user_command)

			case "keybind"
				$return_value = KeyBindCommand($my_user_command)

			case "newsentinel"
				$return_value = NewSentinel($my_user_command)

			case "newtrigger"
				$return_value = CreateNewTrigger()

			case "options"
				$return_value = CommandOptions()
				$error[0] = @error
				$error[1] = @extended
				if $error[0] then exitloop

			case "report"
				$return_value = CommandReport($my_user_command)
				$error[0] = @error
				$error[1] = @extended
				if $error[0] then exitloop

			case "hotkeycontrol"
				$return_value = HotKeyControl($my_user_command)

			case "newhotkey"
				$return_value = NewHotKey($my_user_command)

			case "triggercontrol"
				$return_value = TriggerControl($my_user_command)

			case "triggers"
				$return_value = Triggers($my_user_command)

			case "reloadwindowtriggers"
				$return_value = ReloadWindowTriggers()

			case "stopspeaking"
				$return_value = StopSpeaking()

			case "stopaudio"
				$return_value = StopAudio()

			case "silence"
				$return_value = Silence()

			case "schedules"
				$return_value = Schedules($my_user_command)

			case "schedulecontrol"
				$return_value = ScheduleControl($my_user_command)

			case "newschedule"
				$return_value = NewSchedule($my_user_command)

			case "createstartuptask"
				$return_value = CreateStartupTask()

			case "copycolor"
				$return_value = CopyColor($my_user_command)

			case "colorreport"
				$return_value = ColorReport($my_user_command)

			case "switchcolorformat"
				$return_value = SwitchColorFormat($my_user_command)

			case "suspend"
				$return_value = Suspend($my_user_command)

			case "abort"
				$return_value = AbortKeyBind()

			case "reload"
				$return_value = DoReload()

			case "quit"
				$return_value = DoQuit()

			case "record", "stoprecording"
				$return_value = RecorderCommand($my_user_command)

			case "recordercontrol"
				$return_value = RecorderControl($my_user_command)

		; "Regular" User Commands.

			; ClipBoard Commands.
			case "copy"
				ResetClipSlots()
				if StringLeft($my_user_command, 6) = "Copy()" then
					$return_value = SendWait("^c")
				else
					$return_value = CopySomething($my_user_command)
				endif

			case "cut"
				$return_value = SendWait("^x")

			case "paste"
				$return_value = SendWait("^v")

			case "pasteplaintext"
				$return_value = PastePlainText()

			case "cutappend", "copyappend"
				$return_value = ClipAppend($my_user_command)

			case "pasteslot"
				$return_value = PasteSlot($my_user_command)

			case "clipboardslots"
				$return_value = ClipBoardSlots()

			case "appusage", "usage"
				$return_value = CommandAppUsage($my_user_command)
				$error[0] = @error
				$error[1] = @extended
				if $error[0] then exitloop

			case "access"
				$return_value = CommandAccess()

			case "listview"
				$return_value = CommandListView($my_user_command)
				$error[0] = @error
				$error[1] = @extended
				if $error[0] then exitloop

			case "history"
				$return_value = ShowRunHistory()

			case "showrunhistory"
				$return_value = ShowRunHistory()

			case "clearslots"
				$return_value = ClearSlots($my_user_command)

			case "sortlines"
				$return_value = SortLines($my_user_command)

			case "dedupelines"
				$return_value = DeDupeLines($my_user_command)

			case "wordcount"
				$return_value = WordCount($my_user_command)

			case "num2words"
				$return_value = Num2Words($my_user_command)

			; Speech & Sound Commands.
			case "speak"
				$return_value = DoSpeakText($my_user_command, $and_exit)

			case "speakselected"
				$return_value = DoSpeakSelectedText($and_exit)

			case "define", "defineselected"
				$return_value = DoDefineText($my_user_command, $and_exit)

			case "websearchselected"
				$return_value = DoWebSearchSelectedText($my_user_command)

			case "playsound"
				$return_value = PlaySound($my_user_command)

			case "hiit"
				$return_value = HIIT($my_user_command)

			case "countdown"
				$return_value = CountDown($my_user_command)

			case "setvolume", "volume"
				$return_value = SetSystemVolume($my_user_command)

			case "systembeep"
				$return_value = SystemBeep($my_user_command)

			case "beep"
				$return_value = DoBeep($my_user_command)

			case "chord"
				$return_value = DoChord($my_user_command)

			; Text Commands.
			case "text"
				$return_value = InsertText($my_user_command)

			case "date"
				$return_value = InsertDateAtCaret()

			case "time"
				$return_value = InsertTimeAtCaret()

			case "selectword"
				$return_value = SelectWordInText()

			case "changecase"
				$return_value = ChangeCase($my_user_command)

			case "findreplace"
				$return_value = FindReplace($my_user_command)

			; Run KeyBind Commands.
			case "runselected"
				$return_value = RunSelected()

			; Run one .kc script file, beside the calling script, else the scripts folder.
			case "run"
				$return_value = CommandRun($my_user_command, $script_depth, $and_exit)

			case "call"
				$return_value = CommandRun($my_user_command, $script_depth, $and_exit, true)
				$error[0] = @error
				$error[1] = @extended
				if $error[0] then exitloop

			case "break", "continue"
				$error[0] = $DO_ACTION_SCRIPT_SYNTAX
				if $foreach_depth and $my_user_command = $command_type & "()" then $error[0] = $command_type = "break" ? $DO_ACTION_BREAK : $DO_ACTION_CONTINUE
				$error[1] = 0
				exitloop

			case "return"
				$error[0] = $DO_ACTION_SCRIPT_SYNTAX
				$error[1] = 0
				if $script_call_active and StringRight($my_user_command, 1) = ")" then
					TrimCommandLine($my_user_command)
					$return_value = $my_user_command
					$error[0] = $DO_ACTION_RETURN
				endif
				exitloop

			case "while"
				$return_value = CommandWhile($task_array[$while_start], $while_body, $and_exit, $script_depth)
				$error[0] = @error
				$error[1] = @extended
				if $error[0] then exitloop

			; Execute AutoIt Code.

			; Run AutoIt Script with built-in interpreter.
			case "execute"
				$return_value = ExecuteAutoItCode($my_user_command)

			; Same, but with whatever text is currently selected.
			case "executeselected"
				$return_value = ExecuteSelectedAutoItCode()

			; Mouse Commands.
			case "mousemove"
				$return_value = MouseAction($my_user_command)
				if @error = $WIN_TARGET_LOST then
					if $foreach_depth then $error[0] = $WIN_TARGET_LOST
					exitloop
				endif ; target window gone. abort this queue.

			case "mouseclick", "click"
				$return_value = MouseAction($my_user_command)
				if @error = $WIN_TARGET_LOST then
					if $foreach_depth then $error[0] = $WIN_TARGET_LOST
					exitloop
				endif ; target window gone. abort this queue.

			case "mousedown"
				$return_value = MouseButtonDown($my_user_command)

			case "mouseup"
				$return_value = MouseButtonUp($my_user_command)

			case "clickdrag"
				$return_value = ClickDrag($my_user_command)
				if @error = $WIN_TARGET_LOST then
					if $foreach_depth then $error[0] = $WIN_TARGET_LOST
					exitloop
				endif ; target window gone. abort this queue.

			case "doubleclick"
				$return_value = DoubleClick()

			case "mousewheel"
				$return_value = MouseWheelAction($my_user_command)

			; Files AND Folders.
			case "filecreate"
				$return_value = FileCreate($my_user_command)

			case "foldercreate"
				$return_value = FolderCreate($my_user_command)

			case "download"
				$return_value = Download($my_user_command)

			case "httpget"
				$return_value = HttpGET($my_user_command)

			case "httppost"
				$return_value = HttpPOST($my_user_command)

			case "testmailsettings"
				$return_value = TestMailSettings(false)

			case "sendmail", "mail"
				$return_value = DoSendMail($my_user_command)

		; Import/Export desktop functions for the Options page buttons.
			case "importtrayanything"
				$return_value = ImportTrayAnything()

			case "optionsimporthotkeys"
				$return_value = OptionsImportHotKeys()

			case "optionsimporttriggers"
				$return_value = OptionsImportTriggers()

			case "optionsimportschedules"
				$return_value = OptionsImportSchedules()

			case "optionsimportsentinels"
				$return_value = OptionsImportSentinels()

			case "importtrayscripts"
				$return_value = ImportTrayScripts()

			case "exporttrayeverything"
				$return_value = ExportTrayEverything()

			case "exporttrayhotkeys"
				$return_value = ExportTrayHotKeys()

			case "exporttraytriggers"
				$return_value = ExportTrayTriggers()

			case "exportallschedules"
				$return_value = ExportAllSchedules()

			case "exportsentinels"
				$return_value = ExportSentinels()

			case "exporttrayscripts"
				$return_value = ExportTrayScripts()

			case "filecopy"
				$return_value = DoFileCopy($my_user_command)

			case "filemove"
				$return_value = DoFileCopy($my_user_command, true)

			case "foldercopy"
				$return_value = FolderCopy($my_user_command)

			case "foldermove"
				$return_value = FolderCopy($my_user_command, true)

			case "foldersync"
				$return_value = FolderSync($my_user_command)

			case "rename"
				$return_value = Rename($my_user_command)
				; the return value here is the target path (Rename() used in Sentinel command processing)
			case "filereaddata"
				$return_value = FileReadData($my_user_command)

			case "filelist"
				$return_value = FileList($my_user_command)

			case "filewritedata", "filesave"
				$return_value = FileWriteData($my_user_command)

			case "fileappenddata"
				$return_value = FileWriteData($my_user_command, true)

			case "delete"
				$return_value = Delete($my_user_command)

			case "recycle"
				$return_value = Recycle($my_user_command)

			case "filesize"
				$return_value = GetFileSize($my_user_command)

			case "filelinecount"
				$return_value = GetFileLineCount($my_user_command)

			case "filetime"
				$return_value = GetFileTime($my_user_command)

			; User Variables.	(these don't return anything useful)
			case "count"
				$return_value = Count($my_user_command)

			case "input"
				$return_value = DoUserInput($my_user_command)

			case "varassign", "assign"
				$return_value = AssignVar($my_user_command)

			case "varsave"
				$return_value = LoadSaveUserVars($my_user_command, "Save")

			case "varssaveall"
				$return_value = LoadSaveUserVars("", "SaveAll")

			case "varload"
				$return_value = LoadSaveUserVars($my_user_command, "Load")

			case "varsloadall"
				$return_value = LoadSaveUserVars("", "LoadAll")

			case "vardelete"
				$return_value = LoadSaveUserVars($my_user_command, "VarDelete")

			case "varsdeleteall"
				$return_value = LoadSaveUserVars("", "DeleteAll")

			; Diplay all the user variables.
			case "varsdisplay"
				$return_value = VarsDisplay()

			case "debuginputstate"
				$return_value = DebugInputState()

			; Display/Monitor Control.
			case "screen"
				$return_value = DisplayControl($my_user_command)

			; Exec/App/Window Commands.
			case "activate"
				$return_value = ActivateWindow($my_user_command)
				if $return_value == 0 then
					if $foreach_depth then $error[0] = $DO_ACTION_FOREACH_STOPPED
					exitloop ; window does not exist.
				endif

			case "closewindow"
				$return_value = CloseWindow($my_user_command)

			case "getwindow"
				$return_value = GetWindow($my_user_command)

			case "killwindow"
				$return_value = KillWindow($my_user_command)

			case "minimize"
				$return_value = MinimizeWindow($my_user_command)

			case "maximize"
				$return_value = MaximizeWindow($my_user_command)

			case "restore"
				$return_value = RestoreWindow($my_user_command)

			case "windowontop", "ontop"
				$return_value = WindowOnTop($my_user_command)

			case "settransparency"
				$return_value = SetTransparency($my_user_command)

			case "killprocess"
				$return_value = KillProcess($my_user_command)

			case "launch"
				$return_value = LaunchSomething($my_user_command)

			case "terminate"
				$return_value = Terminate($my_user_command)

			case "ifrunning"
				$return_value = IfRunning($my_user_command)

			case "winmove", "windowmove"
				$return_value = MoveWindow($my_user_command)

			case "snapwin", "winsnap"
				$return_value = SnapActiveWindow()

			case "messagebox", "msgbox"
				$return_value = MessageBox($my_user_command)

			case "choicebox"
				$return_value = ChoiceBox($my_user_command)

			case "confirm"
				$return_value = Confirm($my_user_command)

			case "fileopendialog"
				$return_value = DoFileOpenDialog($my_user_command)
				if @error = $DO_ACTION_DIALOG_DISMISSED then
					if $foreach_depth then $error[0] = $DO_ACTION_DIALOG_DISMISSED
					exitloop
				endif ; dismissed. abort this queue.

			case "filesavedialog"
				$return_value = DoFileSaveDialog($my_user_command)
				if @error = $DO_ACTION_DIALOG_DISMISSED then
					if $foreach_depth then $error[0] = $DO_ACTION_DIALOG_DISMISSED
					exitloop
				endif ; dismissed. abort this queue.

			case "folderselect"
				$return_value = DoFolderSelect($my_user_command)
				if @error = $DO_ACTION_DIALOG_DISMISSED then
					if $foreach_depth then $error[0] = $DO_ACTION_DIALOG_DISMISSED
					exitloop
				endif ; dismissed. abort this queue.

			case "infobox"
				$return_value = InfoBox($my_user_command)

			case "progressbar"
				$return_value = ProgressBar($my_user_command)

			case "foreach"
				$return_value = CommandForEach($my_user_command, $and_exit, $script_depth)
				$error[0] = @error
				$error[1] = @extended
				if $error[0] then exitloop

			case "menu"
				$return_value = CommandMenu($my_user_command, $script_depth)
				$error[0] = @Error
				$error[1] = @Extended
				if $error[0] = $DO_ACTION_DEPTH_ERROR then exitloop

			case "emptyrecyclebin"
				$return_value = EmptyRecycleBin($my_user_command)

			; Lock the Workstation.
			case "lockpc", "lockworkstation"
				$return_value = LockWorkStation()

			; ShutDown and Power Off System.
			case "systemshutdown"
				$return_value = Shutdown(BitOr($SD_SHUTDOWN, $SD_POWERDOWN, $SD_FORCEHUNG))
				DoQuit()

			; Reboot System.
			case "systemreboot"
				$return_value = Shutdown(BitOr($SD_REBOOT, $SD_FORCEHUNG))
				DoQuit()

			; LogOff User Account.
			case "systemlogoff"
				$return_value = Shutdown(BitOr($SD_LOGOFF, $SD_FORCEHUNG))

			; Suspend System.
			case "systemsleep"
				$return_value = PowerSuspend(false)

			; Hibernate System.
			case "systemhibernate"
				$return_value = PowerSuspend(true)

			case "cdtrayopen", "opticaltrayopen"
				$return_value = CDTrayOpen($my_user_command)

			case "cdtrayclose", "opticaltrayclose"
				$return_value = CDTrayClose($my_user_command)

			; Visit a URL.
			case "url", "visit"
				TrimCommandLine($my_user_command)
				$return_value = VisitUrl($my_user_command)

			; Special Script Commands.
			case "wait"
				local $conditional_queue_prefix = ""

				for $conditional_index = 1 to $conditional_depth
					if $conditional_queue_prefix then $conditional_queue_prefix &= "**"
					$conditional_queue_prefix &= "If("
					if $conditional_result[$conditional_index] then $conditional_queue_prefix &= "1"
					$conditional_queue_prefix &= ")"
					if $conditional_else_seen[$conditional_index] then $conditional_queue_prefix &= "**Else()"
				next

				$return_value = WaitForWin($my_user_command, $conditional_queue_prefix)
				$error[0] = @error
				$error[1] = @extended
				debug("WaitForWin() return_value: =>" & $return_value & "<=", @ScriptLineNumber, 3)

				if $return_value == "DONE" then
					; continue as normal.
				else
					exitloop
				endif

			case "keydelay"
				$return_value = SetKeyDelay($my_user_command)

			case "pause", "sleep"
				$return_value = DoPause($my_user_command)

			; Launch Special Stuff.
			case "showhotkeys"
				$return_value = ShowHotKeys()

			case "configeditor"
				if $handling_hotkey then
					if $configeditor_open then
						WinActivate($GUI_configeditor)
					else
						$open_configeditor = true
					endif
				else
					if not $configeditor_open then OpenKeyBindConfig()
				endif

			case "screensaver"
				$return_value = StartScreenSaver()

			case "dimensions"
				$return_value = DimensionPlucker($my_user_command)

			case "magpicker", "mag"
				$return_value = Mag($my_user_command)

			; Script file as command.
			case else
				if FileExists(DeTokenizeString(FixPathSlashes($my_user_command))) then
					if $i = $task_array[0] then
						$return_value = $my_user_command
						$error[0] = $DO_ACTION_TAIL_CALL
						exitloop
					endif

					$return_value = DoAction($my_user_command, false, $script_depth + 1) ; Middle call must return here.
					$error[0] = @Error
					$error[1] = @Extended
					debug("DoAction(DoAction()) returned: =>" & $return_value & "<=", @ScriptLineNumber, 3)
					debug("@Error: =>" &$error[0] & "<=", @ScriptLineNumber, 1)
					debug("@Extended: =>" & $error[1] & "<=", @ScriptLineNumber, 5)
					if $error[0] = $DO_ACTION_DEPTH_ERROR then exitloop
				else
					; HotKey or Plain text (Tut Tut! It will NOT be plain!) .
					;
					; Plain text is never sent by the startup task: at logon time
					; no window can be trusted with the keystrokes.
					if $doing_startup_task then
						debug("Skipping plain SEND during startup task: =>" & $my_user_command & "<=", @ScriptLineNumber, 1)
						$return_value = false
					else
						local $send_text = StringReplace($my_user_command, "\n", "{ENTER}")
						local $clash = SendTextClashingHotKeys($send_text)
						for $off_index = 1 to $clash[0]
							local $off_at = StringInStr($clash[$off_index], "|", 0, -1)
							HotKeySet(StringLeft($clash[$off_index], $off_at-1))
						next
						debug("Plain SEND: =>" & $my_user_command & "<=", @ScriptLineNumber, 5)
						$return_value = SendWait($send_text)
						$error[0] = @Error
						$error[1] = @Extended
						if $suspended = $OFF then
							for $on_index = 1 to $clash[0]
								local $on_at = StringInStr($clash[$on_index], "|", 0, -1)
								HotKeySet(StringLeft($clash[$on_index], $on_at-1), StringTrimLeft($clash[$on_index], $on_at))
							next
						endif
					endif
				endif
		endswitch
		endif

		local $step_error = @error, $step_extended = @extended
		if $step_error <= $DO_ACTION_BREAK and $step_error >= $DO_ACTION_SCRIPT_SYNTAX then
			$error[0] = $step_error
			$error[1] = $step_extended
		else
			if not $error[0] then $error[0] = $step_error
			if not $error[1] then $error[1] = $step_extended
		endif
		if $error[0] then
			if $foreach_depth or $script_call_active or ($error[0] <= $DO_ACTION_BREAK and $error[0] >= $DO_ACTION_SCRIPT_SYNTAX) then exitloop
		endif

		; Set @ExitValue Macro for user commands to access.
		debug("$return_value: =>" & $return_value & "<=", @ScriptLineNumber, 3)
		local $exit_row[2] = ["ExitValue", $return_value]
		ArrayAdd2D($known_user_tokens, $exit_row, true, true)	; 2,3 = unique, replace
		Assign("var_ExitValue", $return_value, 2) ; flag = 2: Force Global Variable

		; Note task clipboard writes, so the watcher keeps their rows
		; while the trigger rules still see them. Trigger writes keep
		; the self mark and stay fully ignored.
		local $after_command_clipboard = GetClipBoardSequence()
		if $after_command_clipboard <> $before_command_clipboard and not $processing_clipboard_events then $task_clipboard_sequence = $after_command_clipboard

		if $i <> $task_array[0] then Sleep(25)
	next

	; Reset SendKeyDelay.
	$current_task = $parent_task
	$done_commands = $parent_done
	AutoItSetOption("SendKeyDelay", $sendkey_delay)
	if $task_color_revision = $picker_color_format_revision then
		$picker_color_format = $task_color_format
	else
		$picker_color_format = KeyBindIniRead($ini_path, $my_name, "picker_color_format", $task_color_format)
	endif

	; Reset @ExitValue after the final script in a tail-call chain.
	if $error[0] <> $DO_ACTION_TAIL_CALL then ResetExitValue()

	; Falsy results (false, 0, "") carry @error/@extended like any other.
	return SetError($error[0], $error[1], $return_value)
endfunc




; Insert plain text.
; We send the keys RAW.
;
func InsertText(byref $text)
	TrimCommandLine($text, true)
	debug("InsertText()   ------------------------------------------------>", @ScriptLineNumber, 3)
	; $text = ReplaceDateToken($text)
	$text = DeTokenizeString($text, $ini_path, $app_name, "date_format", default, true)
	debug("Inserting Text: =>" & $text & "<=" , @ScriptLineNumber, 2)
	if $text then return SendWait($text, 1)
endfunc




; Inser the current date at the user's caret position.
;
func InsertDateAtCaret()
	debug("InsertDateAtCaret()   ----------------------------------------->", @ScriptLineNumber, 3)
	local $date_string = GetUserDate()
	debug("InsertDateAtCaret: =>" & $date_string & "<=" , @ScriptLineNumber, 2)
	if $date_string then return SendWait($date_string, 1)
endfunc




; Like above, but for Time.
;
func InsertTimeAtCaret()
	debug("InsertTimeAtCaret()   ----------------------------------------->", @ScriptLineNumber, 3)
	local $time_string = _NowTime()
	debug("InsertTimeAtCaret: =>" & $time_string & "<=" , @ScriptLineNumber, 2)
	if $time_string then return SendWait($time_string, 1)
endfunc




; Delays the calling task while permitting normal KeyBind event processing
; unless the optional second field requests blocking. Expands command tokens
; through TrimCommandLine() and replaces the command parameter with total
; milliseconds. Bare numbers mean milliseconds; space-separated parts may use
; ms, s, m, h or d. Missing, empty or "-" mode fields process events; other
; mode fields use ParseCommandBool(), with true selecting one native sleep.
; Reads $loop_delay to cap event-processing sleeps. ServiceTaskEvents()
; preserves caller context and permits other HotKeys throughout each wait.
; Pause() and Sleep() call this function. Returns true after at least 10ms or
; the requested duration; returns false without sleeping for an unknown mode
; or more than two fields. Event tasks can extend the delay before returning.
func DoPause(byref $pause_time)
	TrimCommandLine($pause_time)
	debug("DoPause()   --------------------------------------------------->", @ScriptLineNumber, 3)
	local $parameters = StringSplit($pause_time, "|")
	if $parameters[0] > 2 then return false
	local $blocking = $OFF
	if $parameters[0] = 2 then
		local $mode = StringStripWS($parameters[2], $STR_STRIP_ENDS)
		if $mode <> "" and $mode <> "-" then $blocking = ParseCommandBool($mode)
	endif
	if $blocking = $STATE_INVALID then return false
	$pause_time = ParseDuration($parameters[1], "ms")
	if not $pause_time or $pause_time < 10 then $pause_time = 10
	if $blocking = $ON then
		Sleep($pause_time)
		return true
	endif
	local $timer = TimerInit()
	while TimerDiff($timer) < $pause_time
		local $remaining = $pause_time-TimerDiff($timer)
		if $remaining > $loop_delay then $remaining = $loop_delay
		if $remaining > 0 then ServiceTaskEvents(true, $remaining)
	wend
	return true
endfunc




; Splits a task-command window argument into catcher and timeout. A trailing
; "-" means no wait; a trailing time value (3s, bare 10) becomes the timeout.
; Anything else, including pipes inside <REGEXPTITLE:...> catchers, stays part
; of the catcher. Friendly names map and catcher braces switch, the same
; sequence the trigger engine uses, so Win* calls receive a ready catcher.
; Returns the timeout string, empty when the call had none.
func ResolveWindowCatcher(byref $catcher)
	local $timeout = ""
	local $bar = StringInStr($catcher, "|", 0, -1)
	if $bar then
		local $tail = StringStripWS(StringMid($catcher, $bar+1), $STR_STRIPALL)
		if $tail = "-" then
			$catcher = StringLeft($catcher, $bar-1)
		elseif StringRegExp($tail, "(?i)^\d+(\.\d+)?\s*(ms|s|m|h|d)?$") then
			$catcher = StringLeft($catcher, $bar-1)
			$timeout = $tail
		endif
	endif
	$catcher = Map($catcher)
	SwitchClassBraces($catcher)
	return $timeout
endfunc




; Bring a window to the front.
; (no regex in titles for activate, cuz only 1 can be activated!)
; Use "-" for the timeout to keep the default (no wait).
;
func ActivateWindow(byref $command)
	TrimCommandLine($command)
	debug("ActivateWindow()   -------------------------------------------->", @ScriptLineNumber, 3)

	local $timeout = ResolveWindowCatcher($command)
	local $window = $command
	local $activated = WinActivate($window)
	debug("$activated: =>" & $activated & "<=", @ScriptLineNumber, 2)

	if $activated == 0 then
		local $wait_for = 0
		local $last_sec = -1

		if $timeout <> "" then $wait_for = UserTimeToUnitTime($timeout, "s")
		debug("$wait_for: =>" & $wait_for & "<=", @ScriptLineNumber, 2)

		while $wait_for
			$activated = WinActivate($window)
			debug("$activated: =>" & $activated & "<=", @ScriptLineNumber, 5)

			if $activated == 0 then
				Sleep(50)

				if @Sec <> $last_sec then
				$last_sec = @Sec
					$wait_for -= 1
					debug("$wait_for: =>" & $wait_for & "<=", @ScriptLineNumber, 5)
				endif
			else
				exitloop
			endif
		wend
	endif

	debug("Activating: =>" & $activated & "<=", @ScriptLineNumber, 2)
	local $active_now = WinActive($window)
	if $active_now then
		$last_win_handle = WinGetHandle("[ACTIVE]")
		$last_win_catcher = $window
	endif
	return $active_now
endfunc


; Find one window and store its bounds in the @WindowX, @WindowY,
; @WindowWidth and @WindowHeight macros. Takes a catcher, a geometry
; catcher or a friendly name. Returns the window handle, or false when
; nothing matches, leaving the macros untouched.
;
func GetWindow(byref $command)
	TrimCommandLine($command)
	debug("GetWindow()   ------------------------------------------------->", @ScriptLineNumber, 3)
	$command = Map($command)
	SwitchClassBraces($command)
	local $window_handle = WinGetHandle($command)
	if not $window_handle then return false
	local $window_pos = WinGetPos($window_handle)
	if not IsArray($window_pos) then return false
	$window_x = $window_pos[0]
	$window_y = $window_pos[1]
	$window_width = $window_pos[2]
	$window_height = $window_pos[3]
	Assign("var_ExitValue", $window_handle, 2) ; flag = 2: Force Global Variable
	return $window_handle
endfunc




; Close a window. If the window has data to save or what-not, it will prompt
; you about this, or do whatever its closing protocol dictates.
;
func CloseWindow($window)
	TrimCommandLine($window)
	debug("CloseWindow()   ----------------------------------------------->", @ScriptLineNumber, 3)
	ResolveWindowCatcher($window)
	if StringLeft($window, 2) = "0x" then $window = HWnd($window)
	return WinClose($window)
endfunc




; This will kill a window. It's closing protocol can get stuffed.
;
func KillWindow($window)
	TrimCommandLine($window)
	debug("KillWindow()   ------------------------------------------------>", @ScriptLineNumber, 3)
	ResolveWindowCatcher($window)
	if StringLeft($window, 2) = "0x" then $window = HWnd($window)
	return WinKill($window)
endfunc




; Minimizes a window. Takes the usual catcher, or nothing for the active
; window. Remembers the window for later catcher-less commands. Returns true
; when the window accepted the state, false otherwise.
func MinimizeWindow($window)
	TrimCommandLine($window)
	debug("MinimizeWindow()   -------------------------------------------->", @ScriptLineNumber, 3)
	ResolveWindowCatcher($window)
	if $window = "" then $window = "[ACTIVE]"
	if StringLeft($window, 2) = "0x" then $window = HWnd($window)
	local $window_handle = WinGetHandle($window)
	if not $window_handle then return false
	local $state_set = WinSetState($window_handle, "", @SW_MINIMIZE)
	if $state_set then
		$last_win_handle = $window_handle
		$last_win_catcher = $window
	endif
	return $state_set
endfunc




; Maximizes a window. Takes the usual catcher, or nothing for the active
; window. Remembers the window for later catcher-less commands. Returns true
; when the window accepted the state, false otherwise.
func MaximizeWindow($window)
	TrimCommandLine($window)
	debug("MaximizeWindow()   -------------------------------------------->", @ScriptLineNumber, 3)
	ResolveWindowCatcher($window)
	if $window = "" then $window = "[ACTIVE]"
	if StringLeft($window, 2) = "0x" then $window = HWnd($window)
	local $window_handle = WinGetHandle($window)
	if not $window_handle then return false
	local $state_set = WinSetState($window_handle, "", @SW_MAXIMIZE)
	if $state_set then
		$last_win_handle = $window_handle
		$last_win_catcher = $window
	endif
	return $state_set
endfunc




; Restores a minimized or maximized window. Takes the usual catcher, or
; nothing for the window your task last touched (the active window when the
; task touched none yet, or the touched window closed since). Returns true
; when the window accepted the state, false otherwise.
func RestoreWindow($window)
	TrimCommandLine($window)
	debug("RestoreWindow()   --------------------------------------------->", @ScriptLineNumber, 3)
	ResolveWindowCatcher($window)
	if $window = "" then
		if $last_win_handle and WinExists($last_win_handle) then
			$window = $last_win_handle
		else
			$window = "[ACTIVE]"
		endif
	endif
	if StringLeft($window, 2) = "0x" then $window = HWnd($window)
	local $window_handle = WinGetHandle($window)
	if not $window_handle then return false
	local $state_set = WinSetState($window_handle, "", @SW_RESTORE)
	if $state_set then
		$last_win_handle = $window_handle
		$last_win_catcher = $window
	endif
	return $state_set
endfunc




; Pins a window above all others. Takes the usual catcher with an on/off
; value (WindowOnTop(catcher|off)), a lone value for the active window
; (WindowOnTop(off)), or nothing to pin the active window (WindowOnTop()
; enables). A lone on/off word always counts as the value, never the window.
; Remembers the window for later catcher-less commands. Returns true when the
; window accepted the state, false otherwise.
func WindowOnTop($window)
	TrimCommandLine($window)
	debug("WindowOnTop()   --------------------------------------------->", @ScriptLineNumber, 3)
	local $enabled_text = "on"
	local $bar = StringInStr($window, "|", 0, -1)
	if $bar then
		local $tail = StringStripWS(StringMid($window, $bar+1), $STR_STRIPALL)
		if $tail = "-" or IsToggleWord($tail) or ParseCommandBool($tail) <> $STATE_INVALID then
			$window = StringLeft($window, $bar-1)
			$enabled_text = $tail
		endif
	elseif $window <> "" and ($window = "-" or IsToggleWord($window) or ParseCommandBool($window) <> $STATE_INVALID) then
		$enabled_text = $window
		$window = ""
	endif
	ResolveWindowCatcher($window)
	if $window = "" then $window = "[ACTIVE]"
	if StringLeft($window, 2) = "0x" then $window = HWnd($window)
	local $window_handle = WinGetHandle($window)
	if not $window_handle then return false
	if $enabled_text = "-" then return true
	local $state = ParseCommandBool($enabled_text)
	if $state = $STATE_INVALID then
		if not IsToggleWord($enabled_text) then return false
		if BitAND(_WinAPI_GetWindowLong($window_handle, $GWL_EXSTYLE), $WS_EX_TOPMOST) then
			$state = $OFF
		else
			$state = $ON
		endif
	endif
	local $ontop_set = WinSetOnTop($window_handle, "", $state = $ON ? 1 : 0)
	if $ontop_set then
		$last_win_handle = $window_handle
		$last_win_catcher = $window
	endif
	return $ontop_set
endfunc




; Sets the see-through level of one window so notes stay readable over work.
; Reads a catcher plus 0 (invisible) to 100 (solid) percent or off,
; defaulting to the active window when only a value arrives; writes nothing
; except the remembered last-window handle. The percent converts to the
; 0-255 machine scale at the window call. Returns true when the window
; accepted the level, false for a dead window, a blank value or a number
; outside 0-100. Runs from DoActionStep for every SetTransparency() task, as
; often as tasks run.
func SetTransparency($window)
	TrimCommandLine($window)
	debug("SetTransparency()   ------------------------------------------->", @ScriptLineNumber, 3)
	local $alpha_text = ""
	local $bar = StringInStr($window, "|", 0, -1)
	if $bar then
		local $tail = StringStripWS(StringMid($window, $bar + 1), $STR_STRIPALL)
		if $tail = "-" or $tail = "" or StringLower($tail) = "off" or StringIsInt($tail) then
			$window = StringLeft($window, $bar - 1)
			$alpha_text = $tail
		endif
	elseif $window <> "" and ($window = "-" or StringLower($window) = "off" or StringIsInt($window)) then
		$alpha_text = $window
		$window = ""
	endif
	ResolveWindowCatcher($window)
	if $window = "" then $window = "[ACTIVE]"
	if StringLeft($window, 2) = "0x" then $window = HWnd($window)
	local $window_handle = WinGetHandle($window)
	if not $window_handle then return false
	if $alpha_text = "-" or StringLower($alpha_text) = "off" then
		local $cleared = WinSetTrans($window_handle, "", 255)
		if $cleared then
			$last_win_handle = $window_handle
			$last_win_catcher = $window
		endif
		return $cleared
	endif
	if $alpha_text = "" or not StringIsInt($alpha_text) then return false
	local $percent = Int($alpha_text)
	if not NumberInRange($percent, 0, 100) then return false
	local $alpha = Int(Round($percent * 255 / 100))
	local $trans_set = WinSetTrans($window_handle, "", $alpha)
	if $trans_set then
		$last_win_handle = $window_handle
		$last_win_catcher = $window
	endif
	return $trans_set
endfunc




; Kill a running process.
func KillProcess($process)
	TrimCommandLine($process)
	debug("KillProcess()   ----------------------------------------------->", @ScriptLineNumber, 3)
	return ProcessClose ($process)
endfunc




; Normalizes a delay argument and applies it to SendKeyDelay.
; Used by the KeyDelay task command; returns the applied value.
;
func SetKeyDelay(byref $new_key_delay)
	TrimCommandLine($new_key_delay)
	debug("SetKeyDelay()   ----------------------------------------------->", @ScriptLineNumber, 3)

	if $new_key_delay = "-" or $new_key_delay = "+" or $new_key_delay = "" then
		$new_key_delay = 10
	elseif StringRegExp($new_key_delay, "^[+-]\d+$") then
		local $current_delay = AutoItSetOption("SendKeyDelay", 0)
		AutoItSetOption("SendKeyDelay", $current_delay)
		$new_key_delay = $current_delay + Number($new_key_delay)
		if $new_key_delay < 0 then $new_key_delay = 0
		if $new_key_delay > 1000 then $new_key_delay = 1000
	elseif not NumberInRange($new_key_delay, 0, 1000) then
		$new_key_delay = 10
	endif

	return AutoItSetOption("SendKeyDelay", $new_key_delay)
endfunc






func _________________________________SPEECH()
endfunc



; Grab user's current speech settings.
;
func GetSpeechSettings()
	$speech_default_voice = KeyBindIniRead($ini_path, $my_name, "speech_default_voice", "Microsoft David")
	$speech_default_volume = KeyBindIniRead($ini_path, $my_name, "speech_default_volume", 50)
	$speech_default_rate = KeyBindIniRead($ini_path, $my_name, "speech_default_rate", 0)
	$speech_always_complete = ParseCommandBool(KeyBindIniRead($ini_path, $my_name, "speech_always_complete", "true")) = $ON
	$speak_task_define_url = LookupUrlText(KeyBindIniRead($ini_path, $my_name, "speak_task_define_url", $DEFINE_URL_DEFAULT))
	$speak_task_define_start = KeyBindIniRead($ini_path, $my_name, "speak_task_define_start", "")
	$speak_task_define_end = KeyBindIniRead($ini_path, $my_name, "speak_task_define_end", "")
endfunc




; Speak() task from HotKey/Window.
;
func DoSpeakText(byref $text, $wait=false)
	TrimCommandLine($text)
	debug("DoSpeakText()   ----------------------------------------------->", @ScriptLineNumber, 3)
	if not $text then return false
	return SpeakText($text, $wait)
endfunc




func DoSpeakSelectedText($wait=false)
	debug("DoSpeakSelectedText()   --------------------------------------->", @ScriptLineNumber, 3)
	return ActionSelectedText("Speaking", $wait)
endfunc




; Looks up a word or phrase and either speaks its definition or assigns it
; to a user variable. Define() accepts target|url|start|end|variable;
; DefineSelected() accepts url|start|end|variable and reads selected text.
; Missing, empty or "-" targets use @Selected; ReadTextSource() resolves
; explicit targets without writing back to them. GetSpeechSettings() loads
; $speak_task_define_url, $speak_task_define_start and $speak_task_define_end;
; omitted, empty or "-" overrides retain those values. Updates $lookup_text
; with the normalized phrase for @LookUp; @Selected remains selection text.
; A variable field
; assigns the definition through AssignUserVar() instead of speaking. Returns
; true on assignment success; otherwise returns SpeakText()'s result and
; error flags, passing the caller's wait option. Returns false with @error 1
; for parameters, 2 for empty or unreadable input, 3 for download failure,
; 4 for extraction failure, or 5 for variable failure. Network, extraction
; and assignment failures retain their detail codes in @extended.
func DoDefineText($command, $wait=false)
	local $command_name = GetCommandType($command)
	debug($command_name & " started: " & $command, @ScriptLineNumber, 2)

	GetSpeechSettings()
	local $url = $speak_task_define_url
	local $start = $speak_task_define_start
	local $finish = $speak_task_define_end
	local $variable_name = ""
	local $target = "@Selected"
	TrimCommandLine($command, true)
	if StringLower($command_name) = "define" then
		local $separator = StringInStr($command, "|", $STR_NOCASESENSE)
		if $separator then
			$target = StringLeft($command, $separator-1)
			$command = StringMid($command, $separator+1)
		else
			$target = $command
			$command = ""
		endif
		$target = StringStripWS($target, $STR_STRIP_ENDS)
		if $target = "" or $target = "-" then $target = "@Selected"
	endif
	debug($command_name & " arguments: =>" & $command & "<=", @ScriptLineNumber, 2)

	if $command then
		local $parts = StringSplit($command, "|", $STR_ENTIRESPLIT)

		if $parts[0] > 4 then
			debug($command_name & " stopped: too many arguments", @ScriptLineNumber, 1)
			return SetError($DEFINE_ERROR_PARAMETERS, 0, false)
		endif

		if $parts[0] >= 1 and $parts[1] <> "" and $parts[1] <> "-" then $url = $parts[1]
		if $parts[0] >= 2 and $parts[2] <> "" and $parts[2] <> "-" then $start = $parts[2]
		if $parts[0] >= 3 and $parts[3] <> "" and $parts[3] <> "-" then $finish = $parts[3]

		if $parts[0] = 4 then
			$variable_name = $parts[4]
			CLT($variable_name, "@")

			AssignUserVar($variable_name, "", true, true)
			if @error then
				debug($command_name & " stopped: invalid variable name =>" & $variable_name & "<=", @ScriptLineNumber, 1)
				return SetError($DEFINE_ERROR_VARIABLE, 0, false)
			endif
		endif
	endif

	if not $url or not $start then
		debug($command_name & " stopped: missing lookup URL or start marker", @ScriptLineNumber, 1)
		return SetError($DEFINE_ERROR_PARAMETERS, 0, false)
	endif

	if not DefineUrlValid($url) then
		debug($command_name & " stopped: invalid HTTPS lookup URL", @ScriptLineNumber, 1)
		return SetError($DEFINE_ERROR_PARAMETERS, 0, false)
	endif

	local $source_kind = ""
	local $phrase = ReadTextSource($target, $source_kind)
	local $source_error = @error

	if $source_error or not $phrase then
		debug($command_name & " stopped: no lookup text (error " & $source_error & ")", @ScriptLineNumber, 1)
		return SetError($DEFINE_ERROR_SELECTION, 0, false)
	endif

	$phrase = NormaliseSelectedPhrase($phrase)

	if not $phrase then
		debug($command_name & " stopped: lookup text is empty after cleanup", @ScriptLineNumber, 1)
		return SetError($DEFINE_ERROR_SELECTION, 0, false)
	endif

	$lookup_text = $phrase
	if $source_kind = "selected" then $selected_text = $phrase
	debug($command_name & " lookup text: =>" & $phrase & "<=", @ScriptLineNumber, 2)

	$url = StringReplace($DEFINE_URL_SCHEME & LookupUrlText($url), $LOOKUP_TOKEN, EncodeUrlWord($phrase))
	$url = DeTokenizeString($url)
	$start = DeTokenizeString($start)
	$finish = DeTokenizeString($finish)
	debug($command_name & " fetching URL: =>" & $url & "<=", @ScriptLineNumber, 2)
	local $html = FetchDefineHtml($url)
	local $fetch_error = @error
	local $fetch_extended = @extended

	if $fetch_error then
		debug($command_name & " stopped: page fetch failed for =>" & $url & "<= (error " & $fetch_error & ", detail " & $fetch_extended & ")", @ScriptLineNumber, 1)
		return SetError($DEFINE_ERROR_NETWORK, $fetch_extended, false)
	endif

	debug($command_name & " fetched " & StringLen($html) & " characters", @ScriptLineNumber, 4)
	debug($command_name & " extracting at =>" & $start & "<=, end =>" & $finish & "<=", @ScriptLineNumber, 4)
	local $definition = ExtractInnerText($html, $start, $finish)
	local $extract_error = @error
	local $extract_extended = @extended

	if $extract_error then
		debug($command_name & " stopped: markers match nothing (start =>" & $start & "<=, end =>" & $finish & "<=, detail " & $extract_extended & ")", @ScriptLineNumber, 1)
		return SetError($DEFINE_ERROR_NOT_FOUND, $extract_extended, false)
	endif

	debug($command_name & " extracted: =>" & $definition & "<=", @ScriptLineNumber, 2)

	if $variable_name then
		local $assigned = AssignUserVar($variable_name, $definition)
		local $assign_error = @error

		if $assign_error or not $assigned then
			debug($command_name & " stopped: could not store @" & $variable_name & " (error " & $assign_error & ")", @ScriptLineNumber, 1)
			return SetError($DEFINE_ERROR_VARIABLE, $assign_error, false)
		endif

		debug($command_name & " stored definition in @" & $variable_name, @ScriptLineNumber, 4)
		return SetError(0, 0, true)
	endif

	debug($command_name & " sending text to speech", @ScriptLineNumber, 4)
	local $spoken = SpeakText($definition, $wait)
	local $speech_error = @error
	local $speech_extended = @extended
	debug($command_name & " speech returned " & $spoken & " (error " & $speech_error & ")", @ScriptLineNumber, 3)
	return SetError($speech_error, $speech_extended, $spoken)
endfunc




;
; DoWebSearchSelectedText()
;
; Opens the selected word or phrase in your preferred search engine. Uses the
; shared selection pipeline, so an existing multi-word selection stays intact
; and a bare caret falls back to the word under it. Empty command uses the
; web_search_url ini setting; WebSearchSelected(url) overrides it per-task.
; The search URL must contain @LookUp where the selected phrase goes.
;
func DoWebSearchSelectedText($command)
	debug("DoWebSearchSelectedText()   ----------------------------------->", @ScriptLineNumber, 3)

	$web_search_url = LookupUrlText(KeyBindIniRead($ini_path, $my_name, "web_search_url", $WEB_SEARCH_URL_DEFAULT))
	TrimCommandLine($command, true)
	debug("WebSearchSelected arguments: =>" & $command & "<=", @ScriptLineNumber, 2)

	if $command then
		if StringInStr($command, "|") then
			debug("WebSearchSelected stopped: too many arguments", @ScriptLineNumber, 1)
			return SetError($WEBSEARCH_ERROR_PARAMETERS, 0, false)
		endif

		if $command <> "-" then $web_search_url = $command
	endif

	if not DefineUrlValid($web_search_url) then
		UserDialog("KeyBind Error!", "Your web search is incorrectly configured!" & $MSG_LF & $MSG_LF & _
								$LOOKUP_URL_REQUIREMENTS & $MSG_LF & "For example:" & $MSG_LF & _
								"https://www.google.com/search?q=@LookUp", $USER_DIALOG_OK, default, default, 30)
		debug("WebSearchSelected stopped: invalid HTTPS search URL", @ScriptLineNumber, 1)
		return SetError($WEBSEARCH_ERROR_SETTINGS, 0, false)
	endif

	local $phrase = GetSelectedText()
	local $selection_error = @error

	if $selection_error or not $phrase then
		debug("WebSearchSelected stopped: no selected text (error " & $selection_error & ")", @ScriptLineNumber, 1)
		return SetError($WEBSEARCH_ERROR_SELECTION, 0, false)
	endif

	$phrase = NormaliseSelectedPhrase($phrase)

	if not $phrase then
		debug("WebSearchSelected stopped: selected text is empty after cleanup", @ScriptLineNumber, 1)
		return SetError($WEBSEARCH_ERROR_SELECTION, 0, false)
	endif

	$selected_text = $phrase
	$lookup_text = $phrase
	debug("WebSearchSelected selected: =>" & $phrase & "<=", @ScriptLineNumber, 2)

	$web_search_url = StringReplace($DEFINE_URL_SCHEME & LookupUrlText($web_search_url), $LOOKUP_TOKEN, EncodeUrlWord($phrase))
	$web_search_url = DeTokenizeString($web_search_url)
	debug("WebSearchSelected opening URL: =>" & $web_search_url & "<=", @ScriptLineNumber, 2)
	return VisitUrl($web_search_url)
endfunc




; Separates editable Speak arguments without executing command or Task text.
; Takes only the text inside Speak(). Reads no globals. Returns five strings
; for text, volume, rate, voice and wait, filling omitted arguments with "-".
; Empty text is valid. Returns false with @error 1 for more than five parts,
; NUL or physical line separators; literal \n remains valid speech data.
; SpeakText() supplies the existing parameter interpretation at playback.
; Speech editors and notification validation call this without playing audio.
func SpeechParameterParts($parameters)
	if StringRegExp($parameters, "[\x00\r\n]") then return SetError(1, 0, false)
	local $speech_parts = StringSplit($parameters, "|", $STR_NOCOUNT)
	if UBound($speech_parts) > 5 then return SetError(1, 0, false)
	local $speech_fields[5] = ["", "-", "-", "-", "-"]
	for $speech_part = 0 to UBound($speech_parts)-1
		$speech_fields[$speech_part] = $speech_parts[$speech_part]
	next
	return $speech_fields
endfunc


; Plays a configured speech alert without interpreting it as a Task.
; Takes raw Speak arguments; reads speech defaults through SpeakText(). Empty
; or whitespace-only spoken text returns true without starting or stopping
; speech. Invalid arguments return false with @error 1. Other values return
; SpeakText()'s result. HIIT alerts and previews force the fifth argument to
; false, overriding speech_always_complete and any supplied Wait argument.
func PlaySpeechParameters($parameters)
	local $speech_parts = SpeechParameterParts($parameters)
	if not IsArray($speech_parts) then return SetError(1, 0, false)
	if StringStripWS($speech_parts[0], $STR_STRIP_ENDS) = "" then return true
	return SpeakText(DeTokenizeString(_ArrayToString($speech_parts, "|", 0, 3)) & "|false")
endfunc


; Speak some text using Windows built-in speech synthesis.
; Pass true to wait until it finishes; otherwise speech_always_complete decides.
;
func SpeakText($text, $wait=false)

	debug("SpeakText()   ------------------------------------------------->", @ScriptLineNumber, 3)

	; Not a StopSpeaking() command.
	if $text = "" then
		Speak("")
		return
	endif

	GetSpeechSettings()
	local $volume = $speech_default_volume
	local $rate = $speech_default_rate
	local $voice = $speech_default_voice
	$wait = $wait or $speech_always_complete

	local $split_task = StringSplit($text, "|")
	$text = $split_task[1]

	; Read a URL.
	if IsWebUrl($text) then $text = SanitizePlainTextLineBreaks(UrlToText($text, false))
	if not FileExists(DeTokenizeString($text)) then $text = StringReplace($text, "\n", $LF)

	; parameters given inside speech command.
	; volume.
	if $split_task[0] > 1 then
		if $split_task[2] <> "-" then
			$volume = $split_task[2]
			if $volume < 1 or $volume > 100 then $volume = 50
		endif

		; rate.
		if $split_task[0] > 2 then
			if $split_task[3] <> "-" then
				$rate = $split_task[3]
				if $rate < -10 or $rate > 10 then $rate = 0
			endif

			; voice.
			if $split_task[0] > 3 then
				if $split_task[4] <> "-" then $voice = $split_task[4]
			endif

			; wait for speech to complete.
			if $split_task[0] > 4 then
				if $split_task[5] <> "-" then $wait = ParseCommandBool($split_task[5]) = $ON
			endif
		endif
	endif

	; TrayItemSetState($tray_stop_speaking, $TRAY_ENABLE)
	local $log_snippet = StringLeft($text, 40)
	LogScheduleEvent("SPEAK START " & $log_snippet)
	debug("Speak: " & $text & "  Volume: " & $volume & "  Rate: " & $rate & "  Voice: " & $voice, @ScriptLineNumber, 2)
	if not $wait then
		local $spoken_async = Speak($text, $volume, $rate, $voice, false)
		LogScheduleEvent("SPOKE ASYNC " & $log_snippet)
		return $spoken_async
	endif
	local $resume_mouse = DialogHooksSuspend()
	local $spoken = Speak($text, $volume, $rate, $voice, false)
	local $completed = false

	while IsObj($o_speech)
		if not $spoken then exitloop

		if $o_speech.WaitUntilDone($SPEECH_WAIT_PUMP_MS) then
			$completed = true
			exitloop
		endif

		ServiceTaskEvents(true, $SPEECH_WAIT_PUMP_MS)
	wend

	if $resume_mouse then ResumeMouseInput()
	LogScheduleEvent("SPOKE OK " & $log_snippet)
	return $completed
endfunc





func StopSpeaking()
	debug("StopSpeaking()   ---------------------------------------------->", @ScriptLineNumber, 3)
	return SpeakText("")
	; TrayItemSetState($tray_stop_speaking, $TRAY_DISABLE)
endfunc




; Stops any playing sound and all active beeps.
; Used by audio tasks and Silence.
;
func StopAudio()
	debug("StopAudio()   ------------------------------------------------->", @ScriptLineNumber, 3)
	SoundPlay("")
	CleanupBeeps(true)
	return true
endfunc




; Stops both speech and audio output together.
; Used by the Silence task command.
;
func Silence()
	debug("Silence()   --------------------------------------------------->", @ScriptLineNumber, 3)
	StopSpeaking()
	return StopAudio()
endfunc




func _____________________________________BEEP()
endfunc




; Decides whether a registered notification value may be stored or played.
; Takes the [sounds] key and raw value, reads notification_sounds, and returns
; true for a permitted value or false for an unknown key or invalid syntax.
; Task values retain their existing file/task syntax. Parameter-only values
; must pass ParseToneNote() and contain no whitespace or control characters;
; they permit no command wrappers, tokens, braces or task chains.
func NotificationSoundValueValid($key, $value)
	local $row = InArray2D($notification_sounds, $key, $NOTIFICATION_KEY)
	if not $row then return false
	if $notification_sounds[$row][$NOTIFICATION_KIND] = $NOTIFICATION_TASK then return true
	if $notification_sounds[$row][$NOTIFICATION_KIND] = $NOTIFICATION_SPEECH_PARAMS then return IsArray(SpeechParameterParts($value))
	if StringRegExp($value, "[\x00-\x20\x7F]") then return false
	ParseToneNote($value, "Beep", true)
	return @error = 0
endfunc


; Supplies a registered sound value without admitting invalid beep syntax.
; Takes its key; reads notification_sounds and ini_path. HIIT keys use the
; main section; other registered sounds use [sounds].
; Returns the stored value, or the registered default for an absent or invalid
; parameter value. Unknown keys return "" with @error 1. Writes nothing and
; does not expand tokens; task values remain complete tasks or file paths.
func ReadNotificationSound($key)
	local $row = InArray2D($notification_sounds, $key, $NOTIFICATION_KEY)
	if not $row then return SetError(1, 0, "")
	local $value = KeyBindIniRead($ini_path, StringLeft($key, 5) = "hiit_" ? $my_name : $SOUNDS_SECTION, $key, $notification_sounds[$row][$NOTIFICATION_DEFAULT])
	if not NotificationSoundValueValid($key, $value) then return $notification_sounds[$row][$NOTIFICATION_DEFAULT]
	return $value
endfunc


; Saves a notification setting only when its registered type permits it.
; Takes key and raw value; reads notification_sounds and writes ini_path's
; main section for HIIT or [sounds] for other keys. Returns false for an
; unknown key, invalid parameters or
; write failure, true after a successful write. Invalid drafts never replace
; the saved value. Successful HIIT pip saves replace the shared parsed note
; for the next pip in every workout. Options inputs and KeyBind() settings
; share this check.
func SaveNotificationSound($key, $value)
	if not NotificationSoundValueValid($key, $value) then return false
	if not IniWrite($ini_path, StringLeft($key, 5) = "hiit_" ? $my_name : $SOUNDS_SECTION, $key, $value) then return false
	switch $key
		case "hiit_default_pip"
			$hiit_default_pip_note = ParseToneNote($value, "HIIT pip", true)
		case "hiit_default_speech_get_ready"
			$hiit_default_speech_get_ready = $value
		case "hiit_default_speech_work"
			$hiit_default_speech_work = $value
		case "hiit_default_speech_rest"
			$hiit_default_speech_rest = $value
	endswitch
	return true
endfunc


; Plays a repeatable notification without executing task or token syntax.
; Takes a registered parameter-only key; reads keybind_sounds, keybind_volume,
; notification_sounds and ini_path. Returns false when sounds are off or the
; key is unknown/task-valued, otherwise the selected playback result. HIIT
; pips use SystemBeep(). HIIT keys ignore
; the master switch and KeyBind volume; other sounds scale parsed vol by
; the KeyBind volume percentage. Task-valued sounds execute only
; from their event's existing task path, which retains its event context.
func PlayNotificationSound($key)
	local $hiit_sound = StringLeft($key, 5) = "hiit_"
	if not $hiit_sound and $keybind_sounds <> $ON then return false
	local $row = InArray2D($notification_sounds, $key, $NOTIFICATION_KEY)
	if not $row then return false
	local $parameters = ReadNotificationSound($key)
	if $notification_sounds[$row][$NOTIFICATION_KIND] = $NOTIFICATION_SPEECH_PARAMS then
		return PlaySpeechParameters($parameters)
	endif
	if $notification_sounds[$row][$NOTIFICATION_KIND] <> $NOTIFICATION_BEEP_PARAMS then return false
	if $key = "hiit_default_pip" then return SystemBeep($parameters, true)
	return DoBeep($parameters, true, $hiit_sound ? 100 : $keybind_volume)
endfunc


; Plays a Windows tone without synthesizing an application audio buffer.
; Takes command text, raw Beep parameters when parameters_only is true, or
; an already parsed ParseToneNote() array for timer use. Reads no preferences;
; empty text uses SYSTEM_BEEP_DEFAULT. Frequency and duration are used; other
; Beep parameters have no effect. Windows supplies the sound volume and wave.
; Returns native Beep()'s result, or false with @error -1 for invalid text.
; The call waits for the tone duration. Task dispatch and HIIT pips call it.
func SystemBeep($command, $parameters_only=false)
	local $system_beep_note
	if IsArray($command) then
		$system_beep_note = $command
	else
		if not $parameters_only then TrimCommandLine($command)
		if $command = "" then $command = $SYSTEM_BEEP_DEFAULT
		$system_beep_note = ParseToneNote($command, "SystemBeep")
		if @error then return SetError(-1, 0, false)
	endif
	return Beep(Int($system_beep_note[0]), Int($system_beep_note[1]))
endfunc


; Plays a generated tone through KeyBind's application mixer.
; Takes a complete Beep command by default, or raw parameters when selected;
; volume_scale is a percentage of the parsed volume, capped to 0-100. Command
; mode expands
; tokens through TrimCommandLine(); parameter mode performs no expansion.
; Returns the PlayTone() handle or false with @error -1 for invalid parameters.
; Task dispatch uses command mode; notification playback uses parameter mode.
func DoBeep(byref $command, $parameters_only=false, $volume_scale=100)

	if not $parameters_only then TrimCommandLine($command)
	if $volume_scale < 0 then $volume_scale = 0
	if $volume_scale > 100 then $volume_scale = 100

	debug("DoBeep()   ---------------------------------------------------->", @ScriptLineNumber, 3)

	local $note = ParseToneNote($command)
	if @error then return SetError(-1, 0, false)

	debug("$frequency: =>" & $note[0] & "<=", @ScriptLineNumber, 2)
	debug("$duration: =>" & $note[1] & "<=", @ScriptLineNumber, 2)

	return PlayTone($note[0], $note[1], $note[2]*$volume_scale/100, $note[3], $note[4], $note[5], $note[6], $note[7], $note[8], $note[9], $note[10])
endfunc



; Validates tone parameters without playing or expanding command text.
; Takes pipe-separated frequency and optional parameters; label identifies
; debug errors, and quiet suppresses those messages during input validation.
; Returns 11 values: frequency, duration, volume, wave, pan, attack, decay,
; sustain, release, phase and duty; invalid syntax returns "" with @error -1.
; Existing numeric fallback, clamping and phase wrapping rules apply. Used by
; DoBeep(), DoChord() and parameter-only notification preference validation.
func ParseToneNote($note_string, $label="Beep", $quiet=false)
	local $slots = StringSplit($note_string, "|")

	if $slots[0] < 1 or not StringRegExp($slots[1], "^\d+(?:\.\d+)?$") then
		if not $quiet then debug("Invalid " & $label & "() command.", @ScriptLineNumber, 1)
		return SetError(-1, 0, "")
	endif

	local $frequency = $slots[1]
	if $frequency < 37 or $frequency > 32767 then $frequency = 500

	local $duration = 1000
	local $volume = 100
	local $wave = "sine"
	local $pan = 0
	local $attack = 5
	local $decay = 0
	local $sustain = 100
	local $release = 5
	local $phase = 0
	local $duty = 50
	local $key, $value, $split_at, $stages

	; Slots after the frequency are key=value pairs; a bare value means dur=, bare unit means ms.
	for $i = 2 to $slots[0]
		$key = "dur"
		$value = $slots[$i]
		$split_at = StringInStr($value, "=")
		if $split_at then
			$key = StringLower(StringLeft($value, $split_at-1))
			$value = StringMid($value, $split_at+1)
		endif

		switch $key
			case "dur"
				$value = StringLower($value)
				if not StringRegExp($value, "^\d+(?:\.\d+)?(?:ms|s|m|h|d)?$") then
					if not $quiet then debug("Invalid " & $label & "() duration.", @ScriptLineNumber, 1)
					return SetError(-1, 0, "")
				endif
				$duration = UserTimeToUnitTime($value) ; returns milliseconds
				if $duration < 10 or $duration > 10000 then $duration = 1000

			case "vol"
				if not StringRegExp($value, "^\d+(?:\.\d+)?$") then
					if not $quiet then debug("Invalid " & $label & "() volume.", @ScriptLineNumber, 1)
					return SetError(-1, 0, "")
				endif
				$volume = $value
				if $volume < 0 then $volume = 0
				if $volume > 100 then $volume = 100

			case "wave"
				$wave = StringLower($value)
				if $wave <> "sine" and $wave <> "triangle" and $wave <> "square" then
					if not $quiet then debug("Invalid " & $label & "() waveform.", @ScriptLineNumber, 1)
					return SetError(-1, 0, "")
				endif

			case "pan"
				if not StringRegExp($value, "^-?\d+(?:\.\d+)?$") then
					if not $quiet then debug("Invalid " & $label & "() pan.", @ScriptLineNumber, 1)
					return SetError(-1, 0, "")
				endif
				$pan = $value
				if $pan < -100 then $pan = -100
				if $pan > 100 then $pan = 100

			case "adsr"
				$stages = StringSplit($value, ",", $STR_ENTIRESPLIT)
				if $stages[0] <> 4 or not StringRegExp($stages[1], "^\d+(?:\.\d+)?$") or not StringRegExp($stages[2], "^\d+(?:\.\d+)?$") or _
					not StringRegExp($stages[3], "^\d+(?:\.\d+)?$") or not StringRegExp($stages[4], "^\d+(?:\.\d+)?$") then
					if not $quiet then debug("Invalid " & $label & "() envelope.", @ScriptLineNumber, 1)
					return SetError(-1, 0, "")
				endif
				$attack = $stages[1]
				$decay = $stages[2]
				$sustain = $stages[3]
				$release = $stages[4]
				if $attack < 0 then $attack = 0
				if $decay < 0 then $decay = 0
				if $sustain < 0 then $sustain = 0
				if $sustain > 100 then $sustain = 100
				if $release < 0 then $release = 0

			case "phase"
				if not StringRegExp($value, "^-?\d+(?:\.\d+)?$") then
					if not $quiet then debug("Invalid " & $label & "() phase.", @ScriptLineNumber, 1)
					return SetError(-1, 0, "")
				endif
				$phase = Mod($value, 360)
				if $phase < 0 then $phase += 360

			case "duty"
				if not StringRegExp($value, "^\d+(?:\.\d+)?$") then
					if not $quiet then debug("Invalid " & $label & "() duty.", @ScriptLineNumber, 1)
					return SetError(-1, 0, "")
				endif
				$duty = $value

			case else
				if not $quiet then debug("Invalid " & $label & "() parameter: " & $key, @ScriptLineNumber, 1)
				return SetError(-1, 0, "")
		endswitch
	next

	; Apply waveform-specific limits after every key, including a later wave=.
	if $wave = "square" then
		if $duty < 1 then $duty = 1
		if $duty > 99 then $duty = 99
	else
		if $duty < 0 then $duty = 0
		if $duty > 100 then $duty = 100
	endif
	local $note[11] = [$frequency, $duration, $volume, $wave, $pan, $attack, $decay, $sustain, $release, $phase, $duty]
	return $note
endfunc



; Plays semicolon-separated Beep-style notes as one chord. Every note is
; parsed first with no audio output, so an invalid later note fails the
; whole command before anything sounds. All notes start at sample zero in
; a single submitted buffer, which keeps their timing sample-accurate.
;
func DoChord(byref $command)

	TrimCommandLine($command)

	debug("DoChord()   --------------------------------------------------->", @ScriptLineNumber, 3)

	local $parts = StringSplit($command, ";", $STR_ENTIRESPLIT)
	if $parts[0] < 2 or $parts[0] > $MAX_CHORD_NOTES then
		debug("Invalid Chord() command.", @ScriptLineNumber, 1)
		return SetError(-1, 0, false)
	endif

	local $notes[$parts[0]][11]
	for $i = 1 to $parts[0]
		local $text = StringStripWS($parts[$i], $STR_STRIP_ENDS)
		if $text = "" then
			debug("Invalid Chord() command.", @ScriptLineNumber, 1)
			return SetError(-1, 0, false)
		endif
		local $note = ParseToneNote($text, "Chord")
		if @error then return SetError(-1, 0, false)
		for $j = 0 to 10
			$notes[$i-1][$j] = $note[$j]
		next
	next

	return PlayChord($notes)
endfunc




; Height of the named wave at a position in cycles. Wraps freely, so any phase
; offset works. Returns -1 to 1; duty shapes square (1..99) and triangle
; (0..100). Triangle endpoints return descending/ascending ramps directly.
; Triangle starts at +1; duty sets the rising portion of each cycle. A duty
; of 50 preserves the symmetrical triangle; below 50 gives a fast rise and
; slow fall, while above 50 gives a slow rise and fast fall.
;
func ToneWaveLevel($wave, $pos, $duty)
	local $wrapped = Mod($pos, 1)
	if $wrapped < 0 then $wrapped += 1

	switch $wave
		case "sine"
			return Sin(2*$TONE_PI*$wrapped)
		case "triangle"
			if $duty <= 0 then return 1-2*$wrapped
			if $duty >= 100 then return 2*$wrapped-1
			local $split = 1-$duty/100
			if $wrapped < $split then return 1-2*$wrapped/$split
			return -1+2*($wrapped-$split)/(1-$split)
		case "square"
			if $wrapped*100 < $duty then return 1
			return -1
	endswitch

	return 0
endfunc



; ADSR loudness 0 to 1 for one sample. Times are in samples, sustain is a
; 0 to 1 level. Zero stages are skipped, so plain attack/release fades and
; flat tones all fall out naturally.
;
func ToneEnvelopeLevel($i, $total, $attack, $decay, $sustain, $release)
	if $total <= 1 then return 0
	if $attack > 0 and $i < $attack then return $i/$attack
	if $decay > 0 and $i-$attack < $decay then return 1-(1-$sustain)*(($i-$attack)/$decay)
	if $release > 0 and $i >= $total-$release then return $sustain*(($total-1-$i)/$release)
	return $sustain
endfunc



; Equal-power stereo gains for a -100 to 100 pan. Centre gives both sides
; 0.707, so total power never dips or peaks as you sweep.
;
func TonePanGains($pan, byref $left, byref $right)
	local $angle = ($pan/100+1)*$TONE_PI/4
	$left = Cos($angle)
	$right = Sin($angle)
endfunc



; Synthesizes and plays one enveloped tone through waveOut.
; Used by the Beep task command with pan and ADSR shaping.
;
func PlayTone($frequency, $duration, $volume=100, $wave="sine", $pan=0, $attack=5, $decay=0, $sustain=100, $release=5, $phase=0, $duty=50)

	CleanupBeeps()

	local $channels = 2
	local $sample_count = Int(($TONE_SAMPLE_RATE*$duration)/1000)

	; Times to samples, shrinking attack, decay and release proportionally
	; when together they outlast the note.
	local $attack_samples = $attack*$TONE_SAMPLE_RATE/1000
	local $decay_samples = $decay*$TONE_SAMPLE_RATE/1000
	local $release_samples = $release*$TONE_SAMPLE_RATE/1000
	local $envelope_samples = $attack_samples+$decay_samples+$release_samples
	if $envelope_samples > $sample_count and $envelope_samples > 0 then
		local $shrink = $sample_count/$envelope_samples
		$attack_samples *= $shrink
		$decay_samples *= $shrink
		$release_samples *= $shrink
	endif

	local $left_gain, $right_gain
	TonePanGains($pan, $left_gain, $right_gain)
	local $amplitude = $TONE_AMPLITUDE*($volume/100)
	local $sustain_level = $sustain/100
	local $tone_buffer = DllStructCreate("short samples[" & $sample_count*$channels & "]")

	for $i = 0 to $sample_count-1
		local $pos = $frequency*$i/$TONE_SAMPLE_RATE+$phase/360
		local $sample = ToneWaveLevel($wave, $pos, $duty)*ToneEnvelopeLevel($i, $sample_count, $attack_samples, $decay_samples, $sustain_level, $release_samples)*$amplitude
		DllStructSetData($tone_buffer, "samples", Int($sample*$left_gain), $i*$channels+1)
		DllStructSetData($tone_buffer, "samples", Int($sample*$right_gain), $i*$channels+2)
	next

	return SubmitToneBuffer($tone_buffer, $sample_count)
endfunc



; Synthesizes parsed chord notes into one stereo buffer and submits it once, 
; so every note starts at sample zero. Shorter notes pad with silence after 
; their own envelope ends. Loudness is averaged across notes, so a chord at 
; vol=100 sounds about as loud as one Beep.
;
func PlayChord(byref $notes)
	local $count = UBound($notes)
	if $count < 2 or $count > $MAX_CHORD_NOTES then return SetError(-1, 0, false)

	CleanupBeeps()

	local $channels = 2
	local $sample_count = 0
	for $n = 0 to $count-1
		local $note_samples = Int(($TONE_SAMPLE_RATE*$notes[$n][1])/1000)
		if $note_samples > $sample_count then $sample_count = $note_samples
	next

	local $attack_samples[$count], $decay_samples[$count], $release_samples[$count], $sustain_levels[$count]
	local $note_samples[$count], $left_gains[$count], $right_gains[$count], $amplitudes[$count]
	
	for $n = 0 to $count-1
		$note_samples[$n] = Int(($TONE_SAMPLE_RATE*$notes[$n][1])/1000)
		$attack_samples[$n] = $notes[$n][5]*$TONE_SAMPLE_RATE/1000
		$decay_samples[$n] = $notes[$n][6]*$TONE_SAMPLE_RATE/1000
		$release_samples[$n] = $notes[$n][8]*$TONE_SAMPLE_RATE/1000
		local $envelope_samples = $attack_samples[$n]+$decay_samples[$n]+$release_samples[$n]
		if $envelope_samples > $note_samples[$n] and $envelope_samples > 0 then
			local $shrink = $note_samples[$n]/$envelope_samples
			$attack_samples[$n] *= $shrink
			$decay_samples[$n] *= $shrink
			$release_samples[$n] *= $shrink
		endif
		$sustain_levels[$n] = $notes[$n][7]/100
		local $left_gain, $right_gain
		TonePanGains($notes[$n][4], $left_gain, $right_gain)
		$left_gains[$n] = $left_gain
		$right_gains[$n] = $right_gain
		$amplitudes[$n] = $TONE_AMPLITUDE*($notes[$n][2]/100)/$count
	next

	local $tone_buffer = DllStructCreate("short samples[" & $sample_count*$channels & "]")

	for $i = 0 to $sample_count-1
		local $left = 0, $right = 0
		for $n = 0 to $count-1
			if $i >= $note_samples[$n] then continueloop
			local $pos = $notes[$n][0]*$i/$TONE_SAMPLE_RATE+$notes[$n][9]/360
			local $sample = ToneWaveLevel($notes[$n][3], $pos, $notes[$n][10])*ToneEnvelopeLevel($i, $note_samples[$n], $attack_samples[$n], _
																$decay_samples[$n], $sustain_levels[$n], $release_samples[$n])*$amplitudes[$n]
			$left += $sample*$left_gains[$n]
			$right += $sample*$right_gains[$n]
		next
		if $left > $TONE_AMPLITUDE then $left = $TONE_AMPLITUDE
		if $left < -$TONE_AMPLITUDE then $left = -$TONE_AMPLITUDE
		if $right > $TONE_AMPLITUDE then $right = $TONE_AMPLITUDE
		if $right < -$TONE_AMPLITUDE then $right = -$TONE_AMPLITUDE
		DllStructSetData($tone_buffer, "samples", Int($left), $i*$channels+1)
		DllStructSetData($tone_buffer, "samples", Int($right), $i*$channels+2)
	next

	return SubmitToneBuffer($tone_buffer, $sample_count)
endfunc



; Submits one filled stereo tone buffer through waveOut. Used by PlayTone
; and PlayChord, so single tones and chords share open, write and handle
; tracking, StopAudio silences both.
;
func SubmitToneBuffer(byref $tone_buffer, $sample_count)
	local $channels = 2
	local $bytes_per_sample = 2

	local $wave_format = DllStructCreate( _
		"word format_tag;" & _
		"word channels;" & _
		"dword samples_per_second;" & _
		"dword average_bytes_per_second;" & _
		"word block_align;" & _
		"word bits_per_sample;" & _
		"word extra_size")

	DllStructSetData($wave_format, "format_tag", $TONE_FORMAT_PCM)
	DllStructSetData($wave_format, "channels", $channels)
	DllStructSetData($wave_format, "samples_per_second", $TONE_SAMPLE_RATE)
	DllStructSetData($wave_format, "average_bytes_per_second", $TONE_SAMPLE_RATE*$channels*$bytes_per_sample)
	DllStructSetData($wave_format, "block_align", $channels*$bytes_per_sample)
	DllStructSetData($wave_format, "bits_per_sample", 16)
	DllStructSetData($wave_format, "extra_size", 0)

	local $open_result = DllCall("winmm.dll", "uint", "waveOutOpen", _
		"handle*", 0, _
		"uint", $TONE_WAVE_MAPPER, _
		"struct*", $wave_format, _
		"ulong_ptr", 0, _
		"ulong_ptr", 0, _
		"dword", $TONE_CALLBACK_NULL)

	if @Error or not IsArray($open_result) or $open_result[0] <> $TONE_MMSYSERR_NOERROR then
		return SetError(1, 0, false)
	endif

	local $wave_handle = $open_result[1]
	local $wave_header = DllStructCreate( _
		"ptr data;" & _
		"dword buffer_length;" & _
		"dword bytes_recorded;" & _
		"ulong_ptr user;" & _
		"dword flags;" & _
		"dword loops;" & _
		"ptr next_header;" & _
		"ulong_ptr reserved")

	DllStructSetData($wave_header, "data", DllStructGetPtr($tone_buffer))
	DllStructSetData($wave_header, "buffer_length", $sample_count*$channels*$bytes_per_sample)

	local $header_size = DllStructGetSize($wave_header)
	local $prepare_result = DllCall("winmm.dll", "uint", "waveOutPrepareHeader", _
		"handle", $wave_handle, _
		"struct*", $wave_header, _
		"uint", $header_size)

	if @Error or not IsArray($prepare_result) or $prepare_result[0] <> $TONE_MMSYSERR_NOERROR then
		DllCall("winmm.dll", "uint", "waveOutClose", "handle", $wave_handle)
		return SetError(2, 0, false)
	endif

	local $write_result = DllCall("winmm.dll", "uint", "waveOutWrite", _
		"handle", $wave_handle, _
		"struct*", $wave_header, _
		"uint", $header_size)

	if @Error or not IsArray($write_result) or $write_result[0] <> $TONE_MMSYSERR_NOERROR then
		DllCall("winmm.dll", "uint", "waveOutUnprepareHeader", _
			"handle", $wave_handle, _
			"struct*", $wave_header, _
			"uint", $header_size)
		DllCall("winmm.dll", "uint", "waveOutClose", "handle", $wave_handle)
		return SetError(3, 0, false)
	endif

	local $beep_index = $active_beeps[0][0]+1
	redim $active_beeps[$beep_index+1][3]
	$active_beeps[0][0] = $beep_index
	$active_beeps[$beep_index][0] = $wave_handle
	$active_beeps[$beep_index][1] = $tone_buffer
	$active_beeps[$beep_index][2] = $wave_header

	return $wave_handle
endfunc




; Closes finished beep handles, or all of them when forced.
; Used before new tones and when audio stops.
;
func CleanupBeeps($force=false)

	for $i = $active_beeps[0][0] to 1 step -1
		local $wave_handle = $active_beeps[$i][0]
		local $wave_header = $active_beeps[$i][2]
		local $is_done = BitAND(DllStructGetData($wave_header, "flags"), $TONE_HEADER_DONE)

		if not $is_done and not $force then continueloop

		if $force then
			DllCall("winmm.dll", "uint", "waveOutReset", "handle", $wave_handle)
		endif

		DllCall("winmm.dll", "uint", "waveOutUnprepareHeader", _
			"handle", $wave_handle, _
			"struct*", $wave_header, _
			"uint", DllStructGetSize($wave_header))
		DllCall("winmm.dll", "uint", "waveOutClose", "handle", $wave_handle)

		_ArrayDelete($active_beeps, $i)
		$active_beeps[0][0] -= 1
	next
endfunc




; Plays a sound file, optionally waiting for it finish.
;
func PlaySound(byref $command)

	TrimCommandLine($command)

	debug("PlaySound()   ------------------------------------------------->", @ScriptLineNumber, 3)

	$command = StringSplit($command, "|")
	if $command[0] < 1 then return false
	debugPrintArray($command, "$command:", @ScriptLineNumber, 3)

	local $file_path = $command[1]
	debug("$file_path: =>" & $file_path & "<=", @ScriptLineNumber, 2)

	local $memory = GetFreeMem()

	if FileGetSize($file_path) >= $memory then
		Beep(40, 150)
		Speak("File, 2. Big!", 100, -2)
	endif

	local $wait = 0 ; use "-" to keep the default (don't wait).
	if $command[0] > 1 and $command[2] <> "-" then $wait = 1

	SoundPlay($file_path, $wait)
	if $wait then SoundPlay("")

	return ""
endfunc





; Set the Volume to a percentage.
; Reads the current wave-out volume as a percentage from 0 to 100. Returns
; -1 when the system volume cannot be read.
func SetSystemVolume(byref $command)
	TrimCommandLine($command)
	debug("SetSystemVolume()   ------------------------------------------->", @ScriptLineNumber, 3)
	local $first_char = StringLeft($command, 1)
	if ($first_char = "+" or $first_char = "-") and $command <> "-" then
		local $current_volume = GetSystemVolume()
		if $current_volume < 0 then return SetError(-1, 0, "Could not read current volume")
		$command = $current_volume+Execute($command)
		if $command < 0 then $command = 0
		if $command > 100 then $command = 100
	endif
	if not StringIsDigit($command) then return SetError(-1, 0, "Invalid Volume Setting")
	return SoundSetWaveVolume($command)
endfunc

;
func GetSystemVolume()
	local $full_scale = 0xFFFF
	local $read = DllCall("winmm.dll", "int", "waveOutGetVolume", "ptr", 0, "dword*", 0)
	if @error or not IsArray($read) then return -1
	return Round(BitAND($read[2], $full_scale)/$full_scale*100)
endfunc





#cs

Do stuff to master $command_queues array.
original command:

Launch(|SystemPropertiesAdvanced.exe)**Pause(500)**Activate(System)**Wait(System)**^{tab}**Pause(50)**{tab}{tab}{tab}{space}{down}{enter}

$command_queues:

		[0]	=>	[2]
		[1]	=>	[[trigger],[window being waited for - user match string],[command queue]]
e.g.	[2]	=>	["^!+4", "System", "^{tab}**Pause(50)**{tab}{tab}{tab}{space}{down}{enter}"]

#ce

; Wait for a Window.			Wait(Control Panel)
; Use "-" for the timeout to wait indefinitely (the default).
;
; We create a command queue for the not-yet-done commands, and record this to a
; 2D array: [trigger,window,command queue, timestamp]
;
; If a queue has /already/ been created for this trigger, return false, or else
; return true. (either way, we exit the commands loop, so it dunt matter)
;
func WaitForWin(byref $catcher, $conditional_queue_prefix="")

	TrimCommandLine($catcher)

	debug("WaitForWin()   ------------------------------------------------>", @ScriptLineNumber, 3)

	local $max_wait_time = 0

	; User has set max wait time.
	local $wait_timeout = ResolveWindowCatcher($catcher)
	if $wait_timeout <> "" then
		$max_wait_time = UserTimeToUnitTime($wait_timeout, "s"); the max wait time in seconds
		$max_wait_time = _DateAdd("s", $max_wait_time, _NowCalcDate() & " " & _NowTime()) ; add those seconds to NOW
		; $max_wait_time is now a date & time: "2018/04/21 00:27:00". Effectively a TimeOut-stamp.
	endif

	if WinActive($catcher) then return "DONE"

	; Iteration retains its item and call stack until this window is active.
	; Pump the existing event service so independent triggers can run meanwhile.
	if $foreach_depth or $script_call_active then
		while not WinActive($catcher)
			if $max_wait_time and _DateDiff("s", _NowCalc(), $max_wait_time) <= 0 then return SetError($DO_ACTION_FOREACH_TIMEOUT, 0, false)
			ServiceTaskEvents(true)
		wend
		return "DONE"
	endif

	; Create a string of commands yet-to-be-done.
	CLT($done_commands, "**")
	local $command_queue = StringMid($current_task, StringLen($done_commands)+1)
	if $conditional_queue_prefix then $command_queue = $conditional_queue_prefix & $command_queue
	debug("this command_queue: =>" & $command_queue & "<=" , @ScriptLineNumber, 2)

	; There may already be a queue for this trigger.
	if TriggerInCommandQueues($current_trigger) then
		debug("CAN'T WAIT! Trigger already exists! : =>" & $current_trigger & "<=" , @ScriptLineNumber, 1)
		return SetError(1, 1, false)
	else
		; Add this trigger => command queue to the $command_queues array.
		debug("storing: =>" & $command_queue & "<= for =>" & $current_trigger & "<=", @ScriptLineNumber, 2)
		debug('"'&$current_trigger&'" will wait for "'&$catcher&'" until: '&$max_wait_time,@ScriptLineNumber, 3)
		AddCommandQueue($current_trigger, $catcher, $command_queue, $max_wait_time)
		return true
	endif
endfunc




; Check if the newly activated window has a trigger set in the $command_queues
; array. If so, a queue is waiting to be actioned - return that commands queue.
;
; return [<Trigger>,<Remaining Commands>]
;
; Wait(<Window Title Catcher>)	;	<Window Title Catcher> = $my_window
;
func CheckWindow4Queue()

	debug("CheckWindow4Queue()   ----------------------------------------->", @ScriptLineNumber, 3)

	if not IsArray($command_queues) or $command_queues[0][0] = 0 then return
	debugPrintArray($command_queues, "$command_queues:", @ScriptLineNumber, 4)

	; Run through the command queues looking for the current window.
	for $i = 1 to $command_queues[0][0]
		local $my_trigger = $command_queues[$i][0]			; The trigger, e.g. "^!+4" or "Window Title".
		local $my_window = $command_queues[$i][1]			; Wait() Catcher, e.g. "Google Chrome" or "<REGEXPTITLE:(?i)(.*Microsoft Edge.*|.*Google Chrome.*|.*Mozilla Firefox.*)>".
		local $my_task_queue = $command_queues[$i][2]		; The actual remaining commands to run.

		debug("my_trigger: =>" & $my_trigger & "<=", @ScriptLineNumber, 5)
		debug("my_window: =>" & $my_window & "<=", @ScriptLineNumber, 5)
		debug("my_task_queue: =>" & $my_task_queue & "<=", @ScriptLineNumber, 5)

		if WinActive($my_window) then
			debug("GOT A QUEUE FOR: =>" & $my_trigger & ":: " & $my_task_queue & "<=", @ScriptLineNumber, 6)
			local $ret_array[$QUEUE_RESULT_EXPLORER+1]
			$ret_array[0] = $my_trigger 		; Return the trigger for deletion from $command_queues.
			$ret_array[1] = $my_task_queue 		; Return the commands queue for processing.
			$ret_array[2] = $command_queues[$i][4]
			$ret_array[3] = $command_queues[$i][5]
			$ret_array[$QUEUE_RESULT_EXPLORER] = $command_queues[$i][$COMMAND_QUEUE_EXPLORER]
			return $ret_array
		endif
	next

	return false
endfunc




; Check to see if any Wait()ing windows have timed-out.
;
func CheckForTimeOuts()

	; If there are no active Wait() timers, return immediately.
	if not $am_waiting then return false

	local $remove_array[1]

	for $i = 1 to $command_queues[0][0]
		local $my_trigger = $command_queues[$i][0]

		local $window_time_up = $command_queues[$i][3]	; 2018/04/21 00:27:00
		debug($my_trigger & " window_time_up: @ =>" & $window_time_up & "<=", @ScriptLineNumber, 4)

		; No time limit (wait indefinitely).
		if not $window_time_up then continueloop

		; Check if max_wait_time is up for any triggers.
		if _DateDiff ("s", _NowCalcDate() & " " & _NowTime(), $window_time_up) <= 1 then	; could be negative
			debug("Wait() TIME-UP! For: =>" & $my_trigger & "<=", @ScriptLineNumber, 5)
			; Mark for removal.
			ArrayAdd($remove_array, $my_trigger)
			; For newbies: We don't remove the items here because it would change
			; the dimensions of the array and cause all sorts of trouble as we
			; are currently /in the middle of/ iterating the same array.
		endif
	next

	; Remove the stale triggers from $command_queues.
	for $i = 1 to $remove_array[0]
		RemoveCommandQueue($remove_array[$i])
	next
endfunc




; Check if a trigger is already stored in the $command_queues array.
;
; A trigger cannot have more than one queue associated with it. Attempts to
; repeat the trigger (hotkey, whatever) will fail until its previous command
; queue has been processed.
func TriggerInCommandQueues(byref $this_trigger)

	for $i = 1 to $command_queues[0][0]
		if $command_queues[$i][0] = $this_trigger then
			return true
		endif
	next

	return false
endfunc




; Add a trigger to the $command_queues array.
;
func AddCommandQueue(byref $new_trigger, byref $new_window, byref $new_command_queue, $max_wait_time=0)
	debug("AddCommandQueue()   ------------------------------------------->", @ScriptLineNumber, 3)
	debugPrintArray($command_queues, "$command_queues:", @ScriptLineNumber, 3)

	if not $new_command_queue then return
	local $i = $command_queues[0][0]
	$i += 1
	redim $command_queues[$i+1][$COMMAND_QUEUE_COLUMNS] ; I go *ouch* whenever I see this command!
	$command_queues[0][0] = $i
	$command_queues[$i][0] = $new_trigger				; whatever is triggering this command queue (Full raw trigger)
	$command_queues[$i][1] = $new_window				; short user-specified match string Wait(some-window)
	$command_queues[$i][2] = $new_command_queue			; the command queue itself (remaining commands after Wait())
	if $max_wait_time then $am_waiting += 1				; flag indicating there are active Wait() timers
	$command_queues[$i][3] = $max_wait_time				; maximum wait time (variable value)
	$command_queues[$i][4] = $clip_event_active
	$command_queues[$i][5] = $clip_event_data
	local $explorer_context[2] = [$explorer_selection, $explorer_selection_error]
	$command_queues[$i][$COMMAND_QUEUE_EXPLORER] = $explorer_context

	debugPrintArray($command_queues, " UPDATED (Add) command_queues: ", @ScriptLineNumber, 3)
endfunc




; Remove a trigger from the $command_queues array.
;
func RemoveCommandQueue(byref $trigger_to_remove)

	debug("RemoveCommandQueue()   ---------------------------------------->", @ScriptLineNumber, 3)

	for $i = 1 to $command_queues[0][0]
		if $command_queues[$i][0] = $trigger_to_remove then
			local $was_timed = $command_queues[$i][3]
			local $new_total = _ArrayDelete($command_queues, $i)
			debug("new_total: =>" & $new_total & "<=", @ScriptLineNumber, 5)

			if $new_total <> -1 then
				$command_queues[0][0] = $new_total-1
				if $was_timed then $am_waiting -= 1
			endif

			exitloop
		endif
	next

	debugPrintArray($command_queues, "UPDATED (Remove) command_queues: ", @ScriptLineNumber, 3)
endfunc







func ______________________________LAUNCHING()
endfunc




; Return the Windows session containing a process.
;
func GetProcessSessionId($pid)
	local $result = DllCall("kernel32.dll", "bool", "ProcessIdToSessionId", "dword", $pid, "dword*", 0)
	if @error or not $result[0] then return SetError($DEESCALATE_ERROR_SESSION, _WinAPI_GetLastError(), -1)
	return $result[2]
endfunc



; Return the account SID attached to a token.
;
func GetTokenUserSid($token)
	local $token_info = _Security__GetTokenInformation($token, $TOKENUSER)
	if @error then return SetError(@error, @extended, "")

	local $token_user = DllStructCreate($TAG_SID_AND_ATTRIBUTES, DllStructGetPtr($token_info))
	local $user_sid = _Security__SidToStringSid(DllStructGetData($token_user, "SID"))
	local $sid_error = @error
	local $sid_extended = @extended
	return SetError($sid_error, $sid_extended, $user_sid)
endfunc



; Return the mandatory integrity RID attached to a token.
;
func GetTokenIntegrityLevel($token)
	local $token_info = _Security__GetTokenInformation($token, $TOKENINTEGRITYLEVEL)
	if @error then return SetError(@error, @extended, 0)

	local $token_label = DllStructCreate($TAG_SID_AND_ATTRIBUTES, DllStructGetPtr($token_info))
	local $integrity_sid = DllStructGetData($token_label, "SID")
	local $count_result = DllCall("advapi32.dll", "ptr", "GetSidSubAuthorityCount", "ptr", $integrity_sid)
	if @error or not $count_result[0] then return SetError($TOKEN_ERROR_SUB_AUTHORITY_COUNT, _WinAPI_GetLastError(), 0)

	local $count_value = DllStructCreate("byte Value", $count_result[0])
	local $sub_authority_count = DllStructGetData($count_value, "Value")
	if not $sub_authority_count then return SetError($TOKEN_ERROR_EMPTY_SUB_AUTHORITY, 0, 0)

	local $rid_result = DllCall("advapi32.dll", "ptr", "GetSidSubAuthority", "ptr", $integrity_sid, "dword", $sub_authority_count - 1)
	if @error or not $rid_result[0] then return SetError($TOKEN_ERROR_SUB_AUTHORITY, _WinAPI_GetLastError(), 0)

	local $rid_value = DllStructCreate("dword Value", $rid_result[0])
	return DllStructGetData($rid_value, "Value")
endfunc



; Duplicate the standard-user token belonging to this desktop shell.
;
func GetStandardUserToken()
	local $shell_window = _WinAPI_GetShellWindow()
	if not $shell_window then return SetError($DEESCALATE_ERROR_NO_SHELL, _WinAPI_GetLastError(), 0)

	local $shell_pid = 0
	_WinAPI_GetWindowThreadProcessId($shell_window, $shell_pid)
	if not $shell_pid then return SetError($DEESCALATE_ERROR_NO_SHELL_PID, _WinAPI_GetLastError(), 0)

	local $shell_session = GetProcessSessionId($shell_pid)
	if @error then return SetError($DEESCALATE_ERROR_SESSION, @extended, 0)
	local $current_session = GetProcessSessionId(@AutoItPID)
	if @error or $shell_session <> $current_session then return SetError($DEESCALATE_ERROR_SESSION, @extended, 0)

	local $shell_process = _WinAPI_OpenProcess($PROCESS_QUERY_LIMITED_INFORMATION, false, $shell_pid)
	if not $shell_process then return SetError($DEESCALATE_ERROR_OPEN_PROCESS, _WinAPI_GetLastError(), 0)

	local $token_access = BitOR($TOKEN_ASSIGN_PRIMARY, $TOKEN_DUPLICATE, $TOKEN_QUERY)
	local $shell_token = _WinAPI_OpenProcessToken($token_access, $shell_process)
	local $token_error = _WinAPI_GetLastError()
	_WinAPI_CloseHandle($shell_process)
	if not $shell_token then return SetError($DEESCALATE_ERROR_OPEN_TOKEN, $token_error, 0)

	local $current_token = _WinAPI_OpenProcessToken($TOKEN_QUERY)

	if not $current_token then
		$token_error = _WinAPI_GetLastError()
		_WinAPI_CloseHandle($shell_token)
		return SetError($DEESCALATE_ERROR_CURRENT_TOKEN, $token_error, 0)
	endif

	local $shell_user = GetTokenUserSid($shell_token)
	local $shell_user_error = @error
	local $current_user = GetTokenUserSid($current_token)
	local $current_user_error = @error
	_WinAPI_CloseHandle($current_token)

	if $shell_user_error or $current_user_error or not $shell_user or $shell_user <> $current_user then
		_WinAPI_CloseHandle($shell_token)
		return SetError($DEESCALATE_ERROR_WRONG_USER, 0, 0)
	endif

	local $integrity_level = GetTokenIntegrityLevel($shell_token)

	if @error or $integrity_level < $SECURITY_MANDATORY_MEDIUM_RID or $integrity_level >= $SECURITY_MANDATORY_HIGH_RID then
		_WinAPI_CloseHandle($shell_token)
		return SetError($DEESCALATE_ERROR_INTEGRITY, $integrity_level, 0)
	endif

	local $standard_token = _WinAPI_DuplicateTokenEx($shell_token, $token_access, $SECURITYIMPERSONATION, $TOKENPRIMARY)
	$token_error = _WinAPI_GetLastError()
	_WinAPI_CloseHandle($shell_token)
	if not $standard_token then return SetError($DEESCALATE_ERROR_DUPLICATE_TOKEN, $token_error, 0)

	return $standard_token
endfunc



; Temporarily enable the privileges used by CreateProcessAsUser().
;
func SetProcessCreationPrivileges($enable)
	local $process_token = _WinAPI_OpenProcessToken(BitOR($TOKEN_ADJUST_PRIVILEGES, $TOKEN_QUERY))
	if not $process_token then return false

	_Security__SetPrivilege($process_token, $SE_INCREASE_QUOTA_NAME, $enable)
	_Security__SetPrivilege($process_token, $SE_ASSIGNPRIMARYTOKEN_NAME, $enable)
	_WinAPI_CloseHandle($process_token)
	return true
endfunc



; Run a command with the standard-user token belonging to this desktop.
;
func RunStandardUser($command, $show_flag = @SW_SHOW, $workdir = @WorkingDir)

	if not IsAdmin() then return Run($command, $workdir, $show_flag)

	local $arguments = ""
	local $application = SplitLaunchCommand($command, $arguments)

	if not FileExists($application) then
		local $resolved_application = _WinAPI_SearchPath($application)
		if not $resolved_application then $resolved_application = _WinAPI_SearchPath($application & ".exe")
		if $resolved_application then $application = $resolved_application
	endif

	local $command_line = '"' & $application & '"'
	if $arguments then $command_line &= " " & $arguments

	local $standard_token = GetStandardUserToken()
	if @error then return SetError(@error, @extended, 0)

	local $environment_result = DllCall("userenv.dll", "bool", "CreateEnvironmentBlock", "ptr*", 0, "handle", $standard_token, "bool", false)

	if @error or not $environment_result[0] then
		local $environment_error = _WinAPI_GetLastError()
		_WinAPI_CloseHandle($standard_token)
		return SetError($DEESCALATE_ERROR_ENVIRONMENT, $environment_error, 0)
	endif

	local $environment = $environment_result[1]

	local $startup_info = DllStructCreate($tagSTARTUPINFO)
	DllStructSetData($startup_info, "Size", DllStructGetSize($startup_info))
	DllStructSetData($startup_info, "Flags", $STARTF_USESHOWWINDOW)
	DllStructSetData($startup_info, "ShowWindow", $show_flag)
	local $process_info = DllStructCreate($tagPROCESS_INFORMATION)

	SetProcessCreationPrivileges(true)
	local $create_result = DllCall("advapi32.dll", "bool", "CreateProcessAsUserW", _
		"handle", $standard_token, "wstr", $application, "wstr", $command_line, _
		"ptr", 0, "ptr", 0, "bool", false, "dword", $CREATE_UNICODE_ENVIRONMENT, _
		"ptr", $environment, "wstr", $workdir, "struct*", $startup_info, "struct*", $process_info)
	local $call_error = @error
	local $create_error = _WinAPI_GetLastError()
	SetProcessCreationPrivileges(false)
	DllCall("userenv.dll", "bool", "DestroyEnvironmentBlock", "ptr", $environment)
	_WinAPI_CloseHandle($standard_token)

	if $call_error then return SetError($DEESCALATE_ERROR_DLL_CALL, $call_error, 0)
	if not $create_result[0] then return SetError($DEESCALATE_ERROR_CREATE_PROCESS, $create_error, 0)

	local $pid = DllStructGetData($process_info, "ProcessID")
	_WinAPI_CloseHandle(DllStructGetData($process_info, "hThread"))
	_WinAPI_CloseHandle(DllStructGetData($process_info, "hProcess"))
	return $pid
endfunc



; Split a launch command into its executable and untouched argument string.
;
func SplitLaunchCommand($command, byref $arguments)
	$command = StringStripWS($command, $STR_STRIP_ENDS)

	; shell: addresses name a Windows folder, spaces included. Keep the
	; whole address as the program name, never split off arguments.
	if StringLower(StringLeft($command, 6)) = "shell:" then
		$arguments = ""
		return $command
	endif

	if StringLeft($command, 1) = '"' then
		local $end_quote = StringInStr($command, '"', 0, 2)

		if $end_quote then
			$arguments = StringStripWS(StringTrimLeft($command, $end_quote), $STR_STRIP_ENDS)
			return StringTrimLeft(StringLeft($command, $end_quote - 1), 1)
		endif
	endif

	if FileExists($command) or FileExists($command & ".exe") then
		$arguments = ""
		return $command
	endif

	local $first_space = StringInStr($command, " ")
	local $candidate = ""

	while $first_space
		$candidate = StringLeft($command, $first_space - 1)

		if FileExists($candidate) or FileExists($candidate & ".exe") then
			$arguments = StringStripWS(StringTrimLeft($command, $first_space), $STR_STRIP_ENDS)
			return $candidate
		endif

		$first_space = StringInStr($command, " ", 0, 1, $first_space + 1)
	wend

	$first_space = StringInStr($command, " ")

	if $first_space then
		$arguments = StringStripWS(StringTrimLeft($command, $first_space), $STR_STRIP_ENDS)
		return StringLeft($command, $first_space - 1)
	endif

	$arguments = ""
	return $command
endfunc



; Launch a file through the Windows shell without its own error dialogs.
; Returns its process ID, or -1 when the shell succeeds without a new process.
; On failure, @error is the shell result and @extended is the Windows error.
;
func ShellLaunch($file, $parameters="", $verb="", $show_flag=@SW_SHOW)
	local $file_text = DllStructCreate("wchar[" & (StringLen($file)+1) & "]")
	local $parameter_text = DllStructCreate("wchar[" & (StringLen($parameters)+1) & "]")
	local $verb_text = DllStructCreate("wchar[" & (StringLen($verb)+1) & "]")
	DllStructSetData($file_text, 1, $file)
	DllStructSetData($parameter_text, 1, $parameters)
	DllStructSetData($verb_text, 1, $verb)

	local $shell_info = DllStructCreate($tagSHELLEXECUTEINFO)
	DllStructSetData($shell_info, "Size", DllStructGetSize($shell_info))
	DllStructSetData($shell_info, "Mask", BitOr($SEE_MASK_FLAG_NO_UI, $SEE_MASK_NOCLOSEPROCESS))
	DllStructSetData($shell_info, "File", DllStructGetPtr($file_text))
	if $parameters <> "" then DllStructSetData($shell_info, "Parameters", DllStructGetPtr($parameter_text))
	if $verb <> "" then DllStructSetData($shell_info, "Verb", DllStructGetPtr($verb_text))
	DllStructSetData($shell_info, "Show", $show_flag)

	local $launched = _WinAPI_ShellExecuteEx($shell_info)
	local $windows_error = _WinAPI_GetLastError()
	if not $launched then
		local $shell_error = DllStructGetData($shell_info, "hInstApp")
		if not $shell_error or $shell_error >= $SHELL_SUCCESS_MIN then $shell_error = $LAUNCH_ERROR_FAILED
		return SetError($shell_error, $windows_error, 0)
	endif

	local $pid = $LAUNCH_NO_PID
	local $process = DllStructGetData($shell_info, "hProcess")
	if $process then
		local $process_id = DllCall("kernel32.dll", "dword", "GetProcessId", "handle", $process)
		if not @error and $process_id[0] then $pid = $process_id[0]
		_WinAPI_CloseHandle($process)
	endif
	return $pid
endfunc



; Launch a command elevated, prompting only when KeyBind is not already elevated.
;
func RunElevated($command, $show_flag = @SW_SHOW)
	local $pid
	if IsAdmin() then
		$pid = Run($command, "", $show_flag)
		return SetError(@error, @extended, $pid)
	endif

	local $arguments = ""
	local $executable = SplitLaunchCommand($command, $arguments)
	$pid = ShellLaunch($executable, $arguments, "runas", $show_flag)
	return SetError(@error, @extended, $pid)
endfunc



; Explain a launch failure using the error codes of the method that failed.
;
func GetLaunchErrorDescription($source, $launch_error, $launch_extended)

	if $source = $LAUNCH_SOURCE_STANDARD then
		switch $launch_error
			case $DEESCALATE_ERROR_NO_SHELL
				return "The Windows desktop shell was not found."

			case $DEESCALATE_ERROR_NO_SHELL_PID
				return "The Windows desktop shell process was not found."

			case $DEESCALATE_ERROR_SESSION
				return "The desktop shell is not in KeyBind's Windows session."

			case $DEESCALATE_ERROR_OPEN_PROCESS
				return "The desktop shell process could not be opened."

			case $DEESCALATE_ERROR_OPEN_TOKEN
				return "The desktop shell token could not be opened."

			case $DEESCALATE_ERROR_CURRENT_TOKEN
				return "KeyBind's process token could not be opened."

			case $DEESCALATE_ERROR_WRONG_USER
				return "The desktop shell belongs to a different Windows account."

			case $DEESCALATE_ERROR_INTEGRITY
				return "The desktop shell does not have standard-user integrity."

			case $DEESCALATE_ERROR_DUPLICATE_TOKEN
				return "The desktop shell token could not be duplicated."

			case $DEESCALATE_ERROR_ENVIRONMENT
				return "The standard-user environment could not be created."

			case $DEESCALATE_ERROR_CREATE_PROCESS
				return "CreateProcessAsUser failed."

			case $DEESCALATE_ERROR_DLL_CALL
				return "AutoIt could not call the Windows process API."
		endswitch
	elseif $source = $LAUNCH_SOURCE_SHELL then
		switch $launch_error
			case $SE_ERR_FNF
				return "Windows cannot find the file."

			case $SE_ERR_PNF
				return "Windows cannot find the file's folder."

			case $SE_ERR_NOASSOC, $SE_ERR_ASSOCINCOMPLETE
				return "No application is associated with this file."
		endswitch
	endif

	if $launch_extended then
		local $windows_message = StringStripWS(_WinAPI_GetErrorMessage($launch_extended), $STR_STRIP_ENDS)
		if $windows_message then return $windows_message
	endif
	return "Windows could not launch the command."
endfunc




; Show one KeyBind error dialog for a failed launch, with numeric details in debug.
;
func ShowLaunchError($command, $source, $launch_error, $launch_extended)
	local $message = GetLaunchErrorDescription($source, $launch_error, $launch_extended) & @LF & @LF & "Command:" & @LF & $command
	SystemMsg($my_name & " Launch Error", $message, "imageres.dll", $LAUNCH_ERROR_ICON_RESOURCE)
endfunc




; Launch (*something*) (in braces) using standard Execute() or ShellExecute()
;
func LaunchSomething(byref $command)

	TrimCommandLine($command)

	debug("LaunchSomething()   ------------------------------------------->", @ScriptLineNumber, 3)

	if not $command then return false

	local $pid, $launch_error, $launch_extended
	local $launch_source = "run"
	local $elevate = false

	if StringLeft($command, 1) = ">" then
		CLT($command, ">")
		$elevate = true
	endif

	; ShellExecute() method. Extra pipes carry parameters, then a verb:
	; Launch(|program|parameters|verb). The verb defaults to open.
	if StringLeft($command, 1) = "|" then
		if $elevate then
			debug("elevated pipe launches are not supported: =>" & $command & "<=", @ScriptLineNumber, 1)
			DisplayTooltipMessage("Elevated pipe launches are not supported: " & $command, 4000, "KeyBind Warning")
			return SetError($LAUNCH_ERROR_ELEVATED_SHELL, 0, 0)
		endif

		CLT($command, "|")
		local $pipe_parts = StringSplit($command, "|")
		local $legacy_args = ""
		local $pipe_program = SplitLaunchCommand($pipe_parts[1], $legacy_args)
		local $pipe_params = $legacy_args
		if $pipe_parts[0] > 1 then $pipe_params = StringStripWS($pipe_params & " " & $pipe_parts[2], $STR_STRIP_ENDS)
		local $pipe_verb = ""
		if $pipe_parts[0] > 2 then $pipe_verb = $pipe_parts[3]

		if StringLower($pipe_verb) = "runas" then
			debug("elevated pipe launches are not supported: =>" & $command & "<=", @ScriptLineNumber, 1)
			DisplayTooltipMessage("Elevated pipe launches are not supported: " & $command, 4000, "KeyBind Warning")
			return SetError($LAUNCH_ERROR_ELEVATED_SHELL, 0, 0)
		endif

		debug("ShellExecute: =>" & $pipe_program & "<= params: =>" & $pipe_params & "<= verb: =>" & $pipe_verb & "<=", @ScriptLineNumber, 2)
		$launch_source = $LAUNCH_SOURCE_SHELL
		$pid = ShellLaunch($pipe_program, $pipe_params, $pipe_verb)
		$launch_error = @error
		$launch_extended = @extended

	; DOS command handling.
	elseif StringLeft($command, 1) = "*" then
		local $show_flag = @SW_HIDE
		local $comspec_flag = "c"

		if StringLeft($command, 6) = "*show*" then
			CLT($command, "*show*")
			$show_flag = @SW_SHOW
			$comspec_flag = "k"
		else
			CLT($command, "*")
			$show_flag = @SW_SHOW
		endif

		debug("Run() $command: =>" & $command & "<=", @ScriptLineNumber, 4)

		if $elevate and not IsAdmin() then
			$launch_source = $LAUNCH_SOURCE_SHELL
			$pid = ShellLaunch(@ComSpec, "/" & $comspec_flag & " " & $command, "runas", $show_flag)
		elseif $elevate then
			$pid = Run(@ComSpec & " /" & $comspec_flag & " " & $command, "", $show_flag)
		elseif IsAdmin() then
			$launch_source = $LAUNCH_SOURCE_STANDARD
			$pid = RunStandardUser(@ComSpec & " /" & $comspec_flag & " " & $command, $show_flag)
		else
			$pid = Run(@ComSpec & " /" & $comspec_flag & " " & $command, "", $show_flag)
		endif

		$launch_error = @error
		$launch_extended = @extended
		; $PID = Run(@ComSpec & " " & $command, "", $show_flag)

	; Regular Run().
	else
		debug("Run() $command: =>" & $command & "<=", @ScriptLineNumber, 4)

		if $elevate then
			if not IsAdmin() then $launch_source = $LAUNCH_SOURCE_SHELL
			$pid = RunElevated($command)
		elseif IsAdmin() then
			$launch_source = $LAUNCH_SOURCE_STANDARD
			$pid = RunStandardUser($command)
		else
			$pid = Run($command)
		endif

		$launch_error = @error
		$launch_extended = @extended
	endif

	if not $pid then
		if not $launch_error then $launch_error = $LAUNCH_ERROR_FAILED
		debug("Launch failed (" & $launch_source & "): =>" & $command & "<= @error: " & $launch_error & " @extended: " & $launch_extended, @ScriptLineNumber, 1)
		ShowLaunchError($command, $launch_source, $launch_error, $launch_extended)
		return SetError($launch_error, $launch_extended, 0)
	endif

	debug("Launched: =>" & $command & "<= with PID: " & $pid, @ScriptLineNumber, 2)
	DisplayTooltipMessage("Launched: " & $command & " with PID: " & $pid, 2000, "KeyBind Warning")
	return $pid
endfunc




; Terminate a process.
;
func Terminate($program)
	TrimCommandLine($program)
	debug("Terminate()   ------------------------------------------------->", @ScriptLineNumber, 3)
	ProcessClose($program)
	return @Error
endfunc



; Check if a process is running.
;
func IfRunning($program)
	debug("IfRunning()   ------------------------------------------------->", @ScriptLineNumber, 3)
	TrimCommandLine($program)
	return ProcessExists($program)
endfunc



; Moves and resizes the window selected by an optional catcher, or the
; active window when omitted or empty. Reads the command parameter and uses
; $current_handle only as a verified active-window fallback. Replaces the
; parameter with its four coordinate expressions and expanded @WorkArea
; tokens for the target monitor. The fifth field uses ResolveWindowCatcher();
; hexadecimal handles are accepted. A lone "-" retains a coordinate; signed
; expressions offset the target's current bounds. Maximized windows restore
; before moving; placement is constrained to a display work area. WinMove()
; and WindowMove() call this function. Returns true after issuing the move,
; false when no window matches, or "Error moving Window" with @error -1 for
; an incorrect coordinate count. Catcher timeouts do not cause a wait.
func MoveWindow(byref $coords)

	TrimCommandLine($coords, true) ; x|y|w|h[|catcher]
	local $window = ""
	local $separator = StringInStr($coords, "|", $STR_NOCASESENSE, 4)
	if $separator then
		$window = DeTokenizeString(StringStripWS(StringMid($coords, $separator+1), $STR_STRIP_ENDS))
		$coords = StringLeft($coords, $separator-1)
	endif

	debug("MoveWindow()   ------------------------------------------------>", @ScriptLineNumber, 3)

	local $window_handle = 0
	if $window <> "" then
		ResolveWindowCatcher($window)
		if StringLeft($window, 2) = "0x" then $window = HWnd($window)
		$window_handle = WinGetHandle($window)
	else
		; HotKey callbacks can precede the foreground watcher's cache refresh.
		$window_handle = WinGetHandle("[active]")
		if not $window_handle and $current_handle and WinActive($current_handle) then $window_handle = $current_handle
	endif
	if not $window_handle then return false
	$coords = ReplaceWorkAreaTokens($coords, $window_handle)

	local $split_coords = StringSplit($coords, "|")

	if $split_coords[0] = 4 then
		; Use "-" for any coordinate to keep the window's current value.
		local $current_pos = WinGetPos($window_handle)

		if IsArray($current_pos) then
			if $split_coords[1] = "-" then $split_coords[1] = $current_pos[0]
			if $split_coords[2] = "-" then $split_coords[2] = $current_pos[1]
			if $split_coords[3] = "-" then $split_coords[3] = $current_pos[2]
			if $split_coords[4] = "-" then $split_coords[4] = $current_pos[3]
			; A leading "+" or "-" (other than a lone "-") offsets the
			; window's current value instead, e.g. "+50" widens by 50.
			local $first_char = ""
			for $i = 1 to 4
				$first_char = StringLeft($split_coords[$i], 1)
				if ($first_char = "+" or $first_char = "-") and $split_coords[$i] <> "-" then
					$split_coords[$i] = $current_pos[$i-1]+Execute($split_coords[$i])
				endif
			next
		endif

		local $got_center_x = SwitchCentrePos($split_coords[1], "x")
		local $got_center_y = SwitchCentrePos($split_coords[2], "y")
		; Cuz why not? 1/2 @DesktopHeight is useful for sizing, too.
		SwitchCentrePos($split_coords[3], "y")
		SwitchCentrePos($split_coords[4], "y")

		local $coord_x = Int(Execute($split_coords[1]))
		local $coord_y = Int(Execute($split_coords[2]))
		local $coord_w = Int(Execute($split_coords[3]))
		local $coord_h = Int(Execute($split_coords[4]))

		debug("coord_x: =>" & $coord_x & "<=" , @ScriptLineNumber, 2)
		debug("coord_y: =>" & $coord_y & "<=" , @ScriptLineNumber, 2)

		if $got_center_x then $coord_x -= $coord_w/2
		if $got_center_y then $coord_y -= $coord_h/2

		; Take a note of these.
		local $orig_x = $coord_x
		local $orig_y = $coord_y
		local $orig_w = $coord_w
		local $orig_h = $coord_h

		debug("orig_x: =>" & $orig_x & "<=" , @ScriptLineNumber, 2)
		debug("orig_y: =>" & $orig_y & "<=" , @ScriptLineNumber, 2)
		debug("orig_w: =>" & $orig_w & "<=" , @ScriptLineNumber, 2)
		debug("orig_h: =>" & $orig_h & "<=" , @ScriptLineNumber, 2)

		; Run a few checks, then pull the placement inside the nearest
		; display's work area.
		if $coord_w < 32 then $coord_w = 32
		if $coord_h < 32 then $coord_h = 32
		SnapBoxIntoView($coord_x, $coord_y, $coord_w, $coord_h)

		debug("coord_x: =>" & $coord_x & "<=" , @ScriptLineNumber, 2)
		debug("coord_y: =>" & $coord_y & "<=" , @ScriptLineNumber, 2)
		debug("coord_w: =>" & $coord_w & "<=" , @ScriptLineNumber, 2)
		debug("coord_h: =>" & $coord_h & "<=" , @ScriptLineNumber, 2)

		; We can't move maximized windows, so restore them first.
		local $win_state = WinGetState($window_handle)
		if BitAND($win_state, $WIN_STATE_MAXIMIZED) then WinSetState ($window_handle, "", @SW_RESTORE)

		debug("Moving window to: " & "x:" & $coord_x & " y:" & $coord_y &" w:"&$coord_w&" h:"&$coord_h, @ScriptLineNumber, 2)
		WinMove($window_handle, "", $coord_x, $coord_y, $coord_w, $coord_h)

		if $orig_x <> $coord_x or $orig_y <> $coord_y or $orig_w <> $coord_w or $orig_h <> $coord_h then
			DisplayTooltipMessage("Window placement fixed to fit on-screen. Please check your ini settings.", 3000, $TIP_TITLE)
		endif
	else
		debug("MoveWindow() ERROR: Incorrect parameters sent: " & $coords, @ScriptLineNumber, 1)
		return SetError(-1, 0, "Error moving Window")
	endif

	return true
endfunc




; Pulls the active window fully inside its display's work area.
; Used by the SnapWin() and WinSnap() commands; silent when already inside.
;
func SnapActiveWindow()

	debug("SnapActiveWindow()   ------------------------------------------>", @ScriptLineNumber, 3)

	; HotKey callbacks can run before the foreground watcher refreshes its cache.
	local $window_handle = WinGetHandle("[active]")
	if not $window_handle and $current_handle and WinActive($current_handle) then $window_handle = $current_handle
	if not $window_handle then return false

	local $win_state = WinGetState($window_handle)
	if BitAND($win_state, $WIN_STATE_MAXIMIZED) then return true
	if BitAND($win_state, $WIN_STATE_MINIMIZED) then return true

	local $window_pos = WinGetPos($window_handle)
	if not IsArray($window_pos) then return false

	local $window_x = $window_pos[0]
	local $window_y = $window_pos[1]
	if not SnapBoxIntoView($window_x, $window_y, $window_pos[2], $window_pos[3]) then return false
	if $window_x = $window_pos[0] and $window_y = $window_pos[1] then return true

	WinMove($window_handle, "", $window_x, $window_y)
	return true
endfunc




;  Mouse Action.
;
;	MouseMove(x|y|coords-system {absolute/relative/window}|speed)
;
;	MouseClick(x|y|coords-system {absolute/relative/window}|speed|mouse button|no. of clicks)
;
; Use "-" for any optional parameter to keep its default.
;
;	e.g.	MouseMove(100|0|relative|5)
;
; Window-mode clicks first confirm the active window is still the one
; Activate() woke, healing once when focus wandered. A lost window sets
; $WIN_TARGET_LOST so the task aborts instead of clicking blind.
;
func CheckWindowTarget()
	if $last_win_handle = 0 or $last_win_handle = "" then return true
	if WinGetHandle("[ACTIVE]") = $last_win_handle then return true
	debug("Window target lost, healing once: " & $last_win_catcher, @ScriptLineNumber, 1)
	if $last_win_catcher = "" then return SetError($WIN_TARGET_LOST, 0, false)
	local $heal = "Activate(" & $last_win_catcher & ")"
	if ActivateWindow($heal) then return true
	return SetError($WIN_TARGET_LOST, 0, false)
endfunc





func _______________________________CLIPBOARD()
endfunc



; Copy *something* into the clipboard.
;
func CopySomething($something)
	TrimCommandLine($something, true)
	$something = DeTokenizeString($something, $ini_path, $app_name, "date_format", default, false, false)
	debug("CopySomething()   --------------------------------------------->", @ScriptLineNumber, 3)
	if $clip_event_active then $something = StringReplace($something, "@ClipData", $clip_event_data, 0, 0)
	return ClipPut(ExpandListTokens(StringReplace($something, "\n", $LF)))
endfunc



; Paste the clipboard as plain text, without rich formatting.
; Reads the clipboard with ClipGet(); takes no parameters and reads
; no globals; returns the SendWait() result for CTRL+V; the stripped
; text stays on the clipboard for later pastes. Empty or non-text
; clipboards skip the strip step and paste directly with CTRL+V,
; showing no popup. Runs from DoActionStep() for the
; PastePlainText() user command, beside ClipAppend().
;
func PastePlainText()
	debug("PastePlainText()   ---------------------------------------------->", @ScriptLineNumber, 3)
	local $text = ClipGet()
	if @error then return SendWait("^v")
	SetClipPile($text)
	return SendWait("^v")
endfunc



; Stores user-variable text without evaluating arithmetic expressions.
; Reads a name with or without @ and literal text; AssignUserVar() validates
; the name and updates its variable and token table. Returns 1 on assignment
; success, 0 on native assignment failure, or false with the shared error
; code for an invalid or reserved name. Text commands, file reads, variable
; loads and HTTP responses call this function.
func AssignTextVar($var, $data="")
	local $assigned = AssignUserVar($var, $data, true)
	if @error then return SetError(@error, @extended, false)
	return $assigned
endfunc



; Change the case of selection, clipboard, variable or literal text.
; Reads ChangeCase(mode|target) without detokenizing so @names arrive
; intact; mode is upper (or uppercase), lower (or lowercase), title or
; sentence in any letter case; target is @Selected, @ClipBoard, an
; @variable, or literal text with @Tokens inside. A bare declared
; name still resolves to its variable, though only the @ shape is
; documented. Data out: the converted text, or false when the mode
; unknown or there is no text to convert. @Selected grabs the live
; selection and pastes the result back over it; @ClipBoard is
; rewritten; variables go through AssignTextVar(); anything else is
; converted as-is for @ExitValue. Runs from DoActionStep(), beside
; PastePlainText().
;
func ChangeCase(byref $command)
	TrimCommandLine($command, true)
	debug("ChangeCase()   -------------------------------------------------->", @ScriptLineNumber, 3)
	local $parts = StringSplit($command, "|")
	if $parts[0] <> 2 then return SetError(1, 0, false)

	local $mode = StringLower($parts[1])
	switch $mode
		case "uppercase"
			$mode = "upper"
		case "lowercase"
			$mode = "lower"
		case "upper", "lower", "title", "sentence"
		case else
			debug("ChangeCase(): unknown mode =>" & $parts[1] & "<=", @ScriptLineNumber, 1)
			return SetError(2, 0, false)
	endswitch

	local $target = $parts[2]
	local $source = ""
	local $write_back = "literal"

	if StringLower($target) = "@selected" then
		$source = GetSelectedText()
		$write_back = "selected"
	elseif StringLower($target) = "@clipboard" then
		$source = ClipGet()
		$write_back = "clipboard"
	else
		local $var_name = $target
		CLT($var_name, "@")
		if IsDeclared("var_" & $var_name) then
			$source = Eval("var_" & $var_name)
			$write_back = "variable"
		else
			$source = DeTokenizeString($target)
		endif
	endif

	if $source = "" then
		debug("ChangeCase(): nothing to convert for =>" & $target & "<=", @ScriptLineNumber, 1)
		return SetError(3, 0, false)
	endif

	local $converted = $source
	local $char = ""
	local $new_word = true
	local $pos = 1

	switch $mode
		case "upper"
			$converted = StringUpper($source)
		case "lower"
			$converted = StringLower($source)
		case "title"
			$converted = ""
			$new_word = true
			for $pos = 1 to StringLen($source)
				$char = StringMid($source, $pos, 1)
				if $new_word and StringIsAlpha($char) then
					$converted &= StringUpper($char)
					$new_word = false
				else
					$converted &= StringLower($char)
					if not StringIsAlNum($char) then $new_word = true
				endif
			next
		case "sentence"
			$converted = ""
			$new_word = true
			for $pos = 1 to StringLen($source)
				$char = StringMid($source, $pos, 1)
				if $new_word and StringIsAlpha($char) then
					$converted &= StringUpper($char)
					$new_word = false
				else
					$converted &= StringLower($char)
					if $char = "." or $char = "!" or $char = "?" then $new_word = true
				endif
			next
	endswitch

	switch $write_back
		case "selected"
			$selected_text = $converted
			SetClipPile($converted)
			SendWait("^v")
		case "clipboard"
			SetClipPile($converted)
		case "variable"
			AssignTextVar($target, $converted)
	endswitch

	return $converted
endfunc



; Find text with a regex and save the result to a variable.
; Reads FindReplace(source|find|replace|var) without detokenizing so
; @names arrive intact; source is @Selected, @ClipBoard, a declared
; @variable, or literal text with @Tokens inside, and is never
; changed. Find is always a regular expression; replace may use \1
; backreferences and may be empty to delete matches. Data out: the
; number of replacements made, or false when the shape is wrong, the
; pattern is invalid, or the variable cannot be assigned. The result
; goes through AssignTextVar(). Runs from DoActionStep(), beside
; ChangeCase().
;
func FindReplace(byref $command)
	TrimCommandLine($command, true)
	debug("FindReplace()   ------------------------------------------------->", @ScriptLineNumber, 3)
	local $parts = StringSplit($command, "|")
	if $parts[0] <> 4 or $parts[4] = "" then return SetError(1, 0, false)

	local $find = $parts[2]
	if $find = "" then return SetError(2, 0, false)

	local $target = $parts[1]
	local $source = ""

	if StringLower($target) = "@selected" then
		$source = GetSelectedText()
	elseif StringLower($target) = "@clipboard" then
		$source = ClipGet()
	else
		local $var_name = $target
		CLT($var_name, "@")
		if IsDeclared("var_" & $var_name) then
			$source = Eval("var_" & $var_name)
		else
			$source = DeTokenizeString($target)
		endif
	endif

	local $replaced = StringRegExpReplace($source, $find, $parts[3])
	if @error then
		debug("FindReplace(): invalid pattern =>" & $find & "<=", @ScriptLineNumber, 1)
		return SetError(3, 0, false)
	endif

	; @extended counts backreference substitutions, not matches, so count
	; the flag 4 position rows instead: one row per match, whatever the
	; groups, and a non-array when nothing matches.
	local $match_rows = StringRegExp($source, $find, 4)
	local $match_count = 0
	if IsArray($match_rows) then $match_count = UBound($match_rows)

	AssignTextVar($parts[4], $replaced)
	if @error then return SetError(4, 0, false)

	return $match_count
endfunc



; Cut/Copy and Append text to text in clipboard.
;
func ClipAppend(byref $command)

	debug("ClipAppend()   ------------------------------------------------>", @ScriptLineNumber, 3)

	local $sc
	local $method
	local $return = false

	if StringLeft($command, 3) = "cut" then
		$method = "cut"
		$sc = "Ctrl+X"
	else
		$method = "copy"
		$sc = "Ctrl+C"
	endif

	local $old_clip = ClipGet()
	local $err = @Error

	if $err then
		local $err_text = "The ClipBoard is not accessible! Operation aborted."

		switch $err
			case 1
				$err_text = "The ClipBoard is empty! KeyBind will " & $method & " your text to the ClipBoard " & _
							"and humbly remind you that you only need to do " & $sc & " to " & $method & " text."

			case 2
				$err_text = "The ClipBoard contains non-text data. Appending plain text to this could " & _
							"be extremely problematic. The operation has been aborted. You are on your own!"
				$return = true

			case 3, 4
				$return = true
		endswitch

		UserDialog("KeyBind ClipBoard Error!", $err_text, $USER_DIALOG_OK)
		debug("ClipBoard Error!: =>" & $err_text & "<=", @ScriptLineNumber, 1)

		if $return then return SetError($err, 0, $err_text)
	endif

	; Good to go.

	ClipPut("")

	switch $method
		case "copy"
			SendWait("^c")

		case "cut"
			SendWait("^x")
	endswitch

	; Grab current ClipBoard contents.
	local $new_clip = ClipGet()

	if @Error or not $new_clip then
		ClipPut($old_clip) ;hey, worth a try!
		return SetError(5, 0, "Error in ClipBoard operation")
	endif

	; Append copied/cut data and put the whole lot back in the ClipBoard. The
	; first grab seeds slot one with the previous clipboard text; later
	; grabs each add exactly one row, so the rows always partition the pile.
	if $clip_slots[0] < 1 and $old_clip <> "" then PushClipSlot($old_clip)
	PushClipSlot($new_clip)
	return ClipPut($old_clip & $new_clip)
endfunc




; Pushes one grab onto the clipboard slot stack, dropping the oldest past
; the max. Runs after every CopyAppend()/CutAppend(); the clipboard result
; itself never changes.
func PushClipSlot($text)
	local $count = $clip_slots[0]+1
	redim $clip_slots[$count+1]
	$clip_slots[0] = $count
	$clip_slots[$count] = $text
	TrimClipSlots()
endfunc




; Drops the oldest slots past the max, keeping the newest.
; Used after pushes and when the max shrinks.
func TrimClipSlots()
	while $clip_slots[0] > $max_clipboard_slots
		for $i = 1 to $clip_slots[0]-1
			$clip_slots[$i] = $clip_slots[$i+1]
		next
		$clip_slots[0] -= 1
		redim $clip_slots[$clip_slots[0]+1]
	wend
	$clip_slots_rev += 1
endfunc




; Empties the slot stack. Used when a fresh copy ends the pile.
func ResetClipSlots()
	redim $clip_slots[1]
	$clip_slots[0] = 0
	$clip_slots_rev += 1
endfunc




; Replaces the whole clipboard pile with one text and collapses the slot
; rows to that single text. Reads the new pile text. Returns the ClipPut()
; result. Runs from commands which rewrite @ClipBoard as one text, so the
; viewer rows and a plain paste always agree.
func SetClipPile($text)
	ResetClipSlots()
	if $text <> "" then PushClipSlot($text)
	return ClipPut($text)
endfunc




; Wipes every created slot, leaving the base entry in the clipboard.
; Captures slot one, empties the stack, then puts the base back as the
; clipboard pile, so the next CopyAppend() piles onto it as normal.
; Runs from ClearSlots() with nothing given and the viewer Clear all
; slots button. Returns true with the clipboard restored, false with an
; empty stack, leaving stack and clipboard untouched.
func ClearSlotsToBase()
	if $clip_slots[0] < 1 then return false
	local $base = $clip_slots[1]
	ResetClipSlots()
	ClipPut($base)
	return true
endfunc




; Rebuilds the clipboard pile from the surviving rows in order, glued
; exactly as ClipAppend() builds it. An empty stack empties the pile.
; Runs after every single-slot drop, so the viewer rows and a plain
; paste always agree. Returns the rebuilt text.
func RebuildClipPile()
	local $pile = ""
	for $i = 1 to $clip_slots[0]
		$pile &= $clip_slots[$i]
	next
	ClipPut($pile)
	return $pile
endfunc




; Splits a slot request (5, 2-6, 5-, -7) into a 1-based start/end pair for
; the filled slots. Open ends run to the edges; ends past the last slot
; stop there. Returns the pair, or false when nothing in range matches.
func ParseSlotRange($spec, $total)
	local $range[2] = [0, 0]
	$spec = StringStripWS($spec, $STR_STRIPALL)
	if $spec = "" or $total < 1 then return false
	local $start = 0
	local $finish = 0
	local $dash = StringInStr($spec, "-")
	if not $dash then
		if not StringIsDigit($spec) then return false
		$start = Int($spec)
		$finish = $start
	else
		local $left = StringLeft($spec, $dash-1)
		local $right = StringMid($spec, $dash+1)
		if $left = "" then
			$start = 1
		elseif not StringIsDigit($left) then
			return false
		else
			$start = Int($left)
		endif
		if $right = "" then
			$finish = $total
		elseif not StringIsDigit($right) then
			return false
		else
			$finish = Int($right)
		endif
	endif
	if $start < 1 then return false
	if $start > $total then return false
	if $finish > $total then $finish = $total
	if $finish < $start then return false
	$range[0] = $start
	$range[1] = $finish
	return $range
endfunc



; Expands one comma-separated slot list (1,4,6 or 1-3,5) into a count
; array in the order given, for JoinSlotList(). Each part re-uses
; ParseSlotRange(), so open ends (-7) and end clamping behave as
; before. Parts naming no kept slot are skipped; malformed parts fail
; the whole list. Takes the raw list text and the filled slot count.
; Returns the count array, or false when no slot matches.
func ParseSlotList($spec, $total)
	local $slots[1] = [0]
	if $total < 1 then return false
	local $parts = StringSplit($spec, ",", $STR_NOCOUNT)
	for $p = 0 to UBound($parts)-1
		local $part = StringStripWS($parts[$p], $STR_STRIPALL)
		if $part = "" then return false
		local $range = ParseSlotRange($part, $total)
		if IsArray($range) then
			for $i = $range[0] to $range[1]
				$slots[0] += 1
				if $slots[0] > UBound($slots)-1 then redim $slots[$slots[0]+32]
				$slots[$slots[0]] = $i
			next
			continueloop
		endif
		if SlotPartPastEnd($part, $total) then continueloop
		return false
	next
	if not $slots[0] then return false
	redim $slots[$slots[0]+1]
	return $slots
endfunc



; Reports whether one slot list part names only slots past the pile
; end (5 or 8- when four slots are kept). Takes the stripped part
; and the filled slot count. Malformed parts return false, so the
; caller fails them instead of skipping them. Reads no globals and
; writes no preferences.
func SlotPartPastEnd($part, $total)
	local $head = $part
	local $dash = StringInStr($part, "-")
	if $dash then $head = StringLeft($part, $dash-1)
	if $head = "" then return false
	if not StringIsDigit($head) then return false
	if Int($head) < 1 then return false
	return Int($head) > $total
endfunc








; Joins numbered slots with the configured line feed, in the given order,
; adding it only between entries that do not already end with one. Takes
; a count array as built by SelectedClipSlots(). Out-of-range slot
; numbers are skipped. Runs from PasteSlot() ranges and the viewer Paste
; button. Reads $LF for the separator; stored slot text stays unchanged.
func JoinSlotList($slots)
	local $joiner = $LF
	local $text = ""
	local $first = true
	for $s = 1 to $slots[0]
		if $slots[$s] < 1 or $slots[$s] > $clip_slots[0] then continueloop
		if not $first and StringRight($text, 1) <> @LF and StringRight($text, 1) <> @CR then $text &= $joiner
		$text &= $clip_slots[$slots[$s]]
		$first = false
	next
	return $text
endfunc




; Pastes one slot or a joined range (5, 2-6, 5-, -7). With nothing given,
; shows the slot viewer to pick, or a tooltip when no slots are kept.
; Own writes never disturb the stack.
; Returns the SendWait() result, or false when no slot matches.
; Opens the clipboard slots viewer, the canonical way to see the
; CopyAppend()/CutAppend() pile. Takes no parameters. Shows a notice
; and returns false when no slots exist, otherwise shows the viewer
; and returns true. Runs from ClipBoardSlots() commands and from
; PasteSlot() when supplied no parameters.
func ClipBoardSlots()
	debug("ClipBoardSlots()   -------------------------------------------->", @ScriptLineNumber, 3)
	if $clip_slots[0] < 1 then
		DisplayTooltipMessage("The clipboard slots are empty, nothing to show.", 3000, $TIP_TITLE)
		return false
	endif
	return ShowClipSlots()
endfunc




; Pastes one slot, several slots (1,4,6) or mixed ranges (1-3,5),
; joined with the configured line feed. Takes the raw slot list;
; parts naming no kept slot are skipped, so PasteSlot(1,4,6) still
; pastes 1 and 4 when 6 is gone. With nothing given, shows the slot
; viewer to pick, or a tooltip when no slots are kept. Own writes
; never disturb the stack. Returns the SendWait() result, or false
; when no slot matches.
func PasteSlot(byref $command)
	TrimCommandLine($command)
	debug("PasteSlot()   ------------------------------------------------->", @ScriptLineNumber, 3)
	if $command = "" then return ClipBoardSlots()
	local $slots = ParseSlotList($command, $clip_slots[0])
	if not IsArray($slots) then return SetError(1, 0, false)
	ClipPut(JoinSlotList($slots))
	return SendWait("^v")
endfunc




; Drops one slot (ClearSlots(3)) or every created slot (ClearSlots()),
; leaving the base entry in the clipboard. Returns true when something
; dropped, false when the slot does not exist.
func ClearSlots(byref $command)
	TrimCommandLine($command)
	debug("ClearSlots()   ------------------------------------------------>", @ScriptLineNumber, 3)
	if $command = "" then
		ClearSlotsToBase()
		return true
	endif
	if not StringIsDigit(StringStripWS($command, $STR_STRIPALL)) then return SetError(1, 0, false)
	local $slot = Int($command)
	if $slot < 1 or $slot > $clip_slots[0] then return SetError(2, 0, false)
	for $i = $slot to $clip_slots[0]-1
		$clip_slots[$i] = $clip_slots[$i+1]
	next
	$clip_slots[0] -= 1
	redim $clip_slots[$clip_slots[0]+1]
	$clip_slots_rev += 1
	RebuildClipPile()
	return true
endfunc




; Opens the clipboard slot viewer to pick slots to paste. Takes no
; input and always returns true. The viewer is modeless, so KeyBind
; keeps running while it is open, and new grabs appear live. Opening
; it again focuses the open viewer. Enter pastes, Delete drops, Up and
; Down reorder, Ctrl-click and Shift-click select several rows.
; Delete drops the selection and rebuilds the pile, Clear all slots
; wipes the rows leaving the base entry in the clipboard, Wipe
; clipboard empties rows and pile alike; both clearing buttons close the
; viewer. Paste goes to the last window active outside the viewer and leaves
; the viewer open. Runs from PasteSlot() with no
; slot given.
func ShowClipSlots()
	debug("ShowClipSlots()   --------------------------------------------->", @ScriptLineNumber, 3)
	local $foreground_window = WinGetHandle("[ACTIVE]")
	if $foreground_window and $foreground_window <> $GUI_clip_slots then $clip_slots_target = $foreground_window
	if $GUI_clip_slots and WinExists($GUI_clip_slots) then
		WinActivate($GUI_clip_slots)
		return true
	endif
	local $title = "ClipBoard Slots"
	local $spot = DialogRecallPos($title, $ini_path, $my_name)
	local const $MIN_WIDTH = 500
	local const $MIN_HEIGHT = 180
	local const $BUTTON_GAP = 7
	local $win_w = $spot[2]
	local $win_h = $spot[3]
	if $win_w < $MIN_WIDTH then $win_w = $MIN_WIDTH
	if $win_h < $MIN_HEIGHT then $win_h = $MIN_HEIGHT
	local $list_w = $win_w-14
	local $button_y = $win_h-32
	local $list_h = $button_y-$BUTTON_GAP-7 ; buttons up 7 gap up list top 7
	local $dialog = GUICreate($title, $win_w, $win_h, $spot[0], $spot[1], BitOr($WS_CAPTION, $WS_POPUP, $WS_SYSMENU, $WS_SIZEBOX), $WS_EX_TOPMOST)
	debug("ShowClipSlots() dialog created: =>" & $dialog & "<=, error=" & @error, @ScriptLineNumber, 4)
	if not $dialog then return SetError(1, 0, false)
	local $coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $list_view = GUICtrlCreateListView("Slot" & Chr(30) & "Preview", 7, 7, $list_w, $list_h, BitOr($LVS_REPORT, $LVS_SHOWSELALWAYS))
	if not $list_view then
		GUIDelete($dialog)
		AutoItSetOption("GUICoordMode", $coord_mode)
		return SetError(2, 0, false)
	endif
	GUICtrlSetTip($list_view, "Click a column header to sort. Ctrl-click and Shift-click select several rows.")
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKTOP, $GUI_DOCKRIGHT, $GUI_DOCKBOTTOM))
	$GUI_clip_slots = $dialog
	$clip_slots_list = $list_view
	$clip_slots_seen = -1
	RefreshClipSlotList($list_view)
	$clip_slots_seen = $clip_slots_rev
	FitListColumnsToWidth($list_view, 1, $dialog)
	local $button_paste = GUICtrlCreateButton("Paste", 7, $button_y, 42, 25, $BS_DEFPUSHBUTTON)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	GUICtrlSetTip($button_paste, "Paste the selected rows into the active window.")
	local $button_delete = GUICtrlCreateButton("Delete", 54, $button_y, 42, 25)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	GUICtrlSetTip($button_delete, "Drop the selected rows and rebuild the pile.")
	local $button_up = GUICtrlCreateButton("Up", 101, $button_y, 30, 25)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	GUICtrlSetTip($button_up, "Move the selected rows up.")
	local $button_down = GUICtrlCreateButton("Down", 136, $button_y, 36, 25)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	GUICtrlSetTip($button_down, "Move the selected rows down.")
	local $button_clear_slots = GUICtrlCreateButton("Clear all slots", 177, $button_y, 74, 25)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	GUICtrlSetTip($button_clear_slots, "Wipe the rows leaving the base entry in the clipboard.")
	local $button_wipe = GUICtrlCreateButton("Wipe clipboard", 256, $button_y, 81, 25)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	GUICtrlSetTip($button_wipe, "Empty rows and pile alike.")
	; Drag handle filling the space between Wipe clipboard and Close.
	local $drag_left = 342 ; wipe right (256+81) + 5 gap
	local $drag_right = $win_w-54 ; close left ($win_w-49) - 5 gap
	local $label_drag = GUICtrlCreateLabel("", $drag_left, $button_y, $drag_right-$drag_left, 25, BitOr($SS_NOTIFY, $SS_LEFT), $GUI_WS_EX_PARENTDRAG)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKRIGHT, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
	GUICtrlSetTip($label_drag, "Drag to move the window.")
	local $button_close = GUICtrlCreateButton("Close", $win_w-49, $button_y, 42, 25)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKRIGHT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	GUICtrlSetTip($button_close, "Close the slot viewer.")
	local $accelerators[3][2] = [["{ESC}", $button_close], ["{ENTER}", $button_paste], ["{DEL}", $button_delete]]
	GUISetAccelerators($accelerators, $dialog)
	GUISetOnEvent($GUI_EVENT_CLOSE, "CloseClipSlots", $dialog)
	GUISetOnEvent($GUI_EVENT_RESIZED, "ClipSlotsResized", $dialog)
	GUICtrlSetOnEvent($button_paste, "ClipSlotsPaste")
	GUICtrlSetOnEvent($button_delete, "ClipSlotsDelete")
	GUICtrlSetOnEvent($button_up, "ClipSlotsUp")
	GUICtrlSetOnEvent($button_down, "ClipSlotsDown")
	GUICtrlSetOnEvent($button_clear_slots, "ClipSlotsClear")
	GUICtrlSetOnEvent($button_wipe, "ClipSlotsWipe")
	GUICtrlSetOnEvent($button_close, "CloseClipSlots")
	RegisterNotify(GUICtrlGetHandle($list_view), "ViewerListNotify")
	AutoItSetOption("GUICoordMode", $coord_mode)
	SetViewerHookHold(true)
	GUISetState(@SW_SHOW, $dialog)
	debug("ShowClipSlots() dialog shown", @ScriptLineNumber, 4)
	return true
endfunc



; Closes the modeless slot viewer, remembering its spot and size.
; Takes no input, returns false when nothing was open. Runs from the
; viewer Close button and window close, and from ServiceClipSlots()
; when the window is gone.
func CloseClipSlots()
	if not $GUI_clip_slots then return false
	DialogSavePos("ClipBoard Slots", WinGetPos($GUI_clip_slots), $ini_path, $my_name)
	UnregisterNotify(GUICtrlGetHandle($clip_slots_list))
	GUIDelete($GUI_clip_slots)
	SetViewerHookHold(false)
	$GUI_clip_slots = 0
	$clip_slots_list = 0
	$clip_slots_target = 0
	debug("CloseClipSlots() dialog closed", @ScriptLineNumber, 4)
	return true
endfunc



; Pastes selected clipboard slots into the last external foreground window.
; Reads $GUI_clip_slots, $clip_slots_list, $clip_slots_target and $clip_slots.
; Joins the selected slots, activates the remembered window and waits up to
; one second before writing the clipboard and sending Ctrl+V. Returns false
; for an absent viewer, empty selection or text, unavailable target, or failed
; activation; otherwise returns SendWait()'s result. The viewer remains open.
func ClipSlotsPaste()
	if not $GUI_clip_slots then return false
	local $slots = SelectedClipSlots($clip_slots_list)
	if $slots[0] < 1 then return false
	local $text = JoinSlotList($slots)
	if $text = "" then return false
	return PasteTextToWindow($text, $clip_slots_target, $GUI_clip_slots)
endfunc



; Deletes selected clipboard slots and closes the viewer if none remain.
; Reads $GUI_clip_slots, $clip_slots_list and $clip_slots. The Delete button
; uses DeleteSelectedClipSlot() for single and multiple selections, then
; CloseClipSlots() for an empty result or resizes columns for remaining slots.
; Returns no value; an absent viewer changes nothing.
func ClipSlotsDelete()
	if not $GUI_clip_slots then return
	DeleteSelectedClipSlot($clip_slots_list)
	if not $clip_slots[0] then
		CloseClipSlots()
		return
	endif
	FitListColumnsToWidth($clip_slots_list, 1, $GUI_clip_slots)
endfunc



; Moves the viewer selection one step up, keeping order and selection.
; Takes no input, returns nothing. Runs from the viewer Up button.
func ClipSlotsUp()
	if not $GUI_clip_slots then return
	MoveSelectedClipSlots($clip_slots_list, -1)
	FitListColumnsToWidth($clip_slots_list, 1, $GUI_clip_slots)
endfunc



; Moves the viewer selection one step down, keeping order and
; selection. Takes no input, returns nothing. Runs from the viewer
; Down button.
func ClipSlotsDown()
	if not $GUI_clip_slots then return
	MoveSelectedClipSlots($clip_slots_list, 1)
	FitListColumnsToWidth($clip_slots_list, 1, $GUI_clip_slots)
endfunc



; Clears all created clipboard slots and closes the viewer immediately.
; Reads $GUI_clip_slots and the clipboard slot globals through
; ClearSlotsToBase(); the base entry remains in the clipboard. Returns no
; value. The Clear all slots button calls this; CloseClipSlots() saves viewer
; placement and restores suspended hooks through the existing cleanup path.
func ClipSlotsClear()
	if not $GUI_clip_slots then return
	ClearSlotsToBase()
	CloseClipSlots()
endfunc



; Empties clipboard slots and the clipboard, then closes the viewer.
; Reads $GUI_clip_slots and resets the slot globals through ResetClipSlots().
; Returns no value. The Wipe clipboard button calls this; CloseClipSlots()
; saves viewer placement and restores hooks through the existing cleanup path.
func ClipSlotsWipe()
	if not $GUI_clip_slots then return
	ResetClipSlots()
	ClipPut("")
	CloseClipSlots()
endfunc



; Keeps the modeless slot viewer above its minimum size with the
; Preview column fitted. Takes no input, returns false when closed.
; Runs on viewer resize.
func ClipSlotsResized()
	if not $GUI_clip_slots then return false
	return ResizeViewerList($GUI_clip_slots, $clip_slots_list, 1)
endfunc



; Keeps the clipboard viewer's paste target and displayed slots current.
; Reads $GUI_clip_slots, $clip_slots_rev and $clip_slots_seen; records the last
; foreground window outside the viewer in $clip_slots_target. Returns false
; when closed or the slot revision is unchanged, true after refreshing, or
; CloseClipSlots()'s result if its window disappeared. CheckStuff() calls this
; while the viewer is open; target tracking also runs without slot changes.
func ServiceClipSlots()
	if not $GUI_clip_slots then return false
	if not WinExists($GUI_clip_slots) then return CloseClipSlots()
	local $foreground_window = WinGetHandle("[ACTIVE]")
	if $foreground_window and $foreground_window <> $GUI_clip_slots then $clip_slots_target = $foreground_window
	if $clip_slots_rev = $clip_slots_seen then return false
	RefreshClipSlotList($clip_slots_list)
	FitListColumnsToWidth($clip_slots_list, 1, $GUI_clip_slots)
	$clip_slots_seen = $clip_slots_rev
	return true
endfunc



func _________________________________LISTVIEW()
endfunc

; Reads a list without interpreting paths or captured text as commands.
; Takes a literal, @Token, variable, clipboard, selected text or file:path;
; reads ReadTextSource() globals and files. Returns the complete text, or
; "" with DO_ACTION_FOREACH_SOURCE and the source error in @extended.
; Literal escapes alone are decoded. The optional literal-path flag skips
; @Token expansion in a file: path supplied by a Windows drop. ForEach()
; and ListView() call once; existing callers expand file path @Tokens.
func ReadListSource($source, byref $source_kind, $literal_path=false)
	local $text = ""
	$source_kind = ""
	if StringLeft($source, 5) = "file:" then
		$source_kind = "file"
		local $path = StringMid($source, 6)
		if not $literal_path then $path = DeTokenizeString($path)
		if $path = "" or not FileExists($path) or IsDir($path) then return SetError($DO_ACTION_FOREACH_SOURCE, 0, "")
		$text = FileRead($path)
		if @error then return SetError($DO_ACTION_FOREACH_SOURCE, 0, "")
		return $text
	endif
	$text = ReadTextSource($source, $source_kind)
	local $source_error = @error
	if $source_error then return SetError($DO_ACTION_FOREACH_SOURCE, $source_error, "")
	if $source_kind = "literal" then
		local $decoded = IniLineDecoded($source)
		if $decoded <> $source then $text = DeTokenizeString($decoded)
	endif
	return $text
endfunc


; Opens an independent list for filtering and copying into another app.
; Takes ListView(source|optional title); reads list sources, $line_feed,
; $list_view_target and dialog geometry. Returns the new HWND, or false
; with @error for source/creation failure. The title counts nonempty rows.
; Restores outer window size and fits its monitor work area. Geometry saves
; per viewer title, so named viewers keep their own spot and size. Empty lists
; are valid. Directory FileList sources use file-launch controls; file-text
; sources do so only when their first nonempty row names an existing file.
; Other sources remain text-only. Stores per-window state; tasks continue
; without waiting. Internal drop reloads may supply an existing HWND and
; FileList source map; the HWND is retained and its controls are rebuilt.
; Dropped paths bypass command parsing and @Token expansion.
; Source reads finish before existing controls are removed; failed reads
; retain the previous list. No user variables are created for drops.
func CommandListView($command, $dialog=0, $file_source=0, $dropped=false)
	local $source = $command
	local $title = "List Viewer"
	if $dropped then
		$title = $source
		$source = "file:" & $source
	else
		TrimCommandLine($command, true)
		local $separator = StringInStr($command, "|")
		$source = $command
		if $separator then
			$source = StringLeft($command, $separator-1)
			$title = DeTokenizeString(StringMid($command, $separator+1))
			if $title = "" then $title = "List Viewer"
		endif
	endif
	local $source_kind = ""
	local $text
	if IsMap($file_source) then
		$source_kind = "directory"
		$text = ReadFileList($file_source["folder"], $file_source["pattern"], $file_source["full_paths"], $file_source["recurse"])
	else
		$text = ReadListSource($source, $source_kind, $dropped)
	endif
	local $source_error = @error
	local $source_extended = @extended
	if $source_error then return SetError($source_error, $source_extended, false)
	local $items = StringSplit(UnifyCRLF($text, @LF), @LF, $STR_ENTIRESPLIT)
	local $live_source = ($source_kind = "clipboard" or $source_kind = "file" or $source_kind = "directory")
	if $source_kind = "variable" then
		local $var_name = $source
		CLT($var_name, "@")
		$var_name = StringLower($var_name)
		$live_source = MapExists($list_source_signals, $var_name & $LIST_VIEW_FILE_SIGNAL)
		if $live_source then $file_source = $list_source_signals[$var_name]
	endif
	local $file_mode = IsMap($file_source)
	if not $file_mode and $source_kind = "file" then
		for $source_index = 1 to $items[0]
			if $items[$source_index] = "" then continueloop
			$file_mode = not PathHasWildcard($items[$source_index]) and FileExists($items[$source_index]) and not IsDir($items[$source_index])
			exitloop
		next
	endif
	local $min_width = $VIEWER_MIN_WIDTH
	if $live_source then $min_width = $LIST_VIEW_LIVE_MIN_WIDTH
	if $file_mode then $min_width = $LIST_VIEW_FILE_MIN_WIDTH
	local $foreground = WinGetHandle("[ACTIVE]")
	if $foreground and WinGetProcess($foreground) <> @AutoItPID then $list_view_target = $foreground
	local $reloading = ($dialog <> 0)
	local $spot
	local $feed_choice = $line_feed
	local $ontop_choice = $listview_on_top
	local $launch_choice = $listview_liveview
	local $live_choice = $GUI_UNCHECKED
	if $reloading then
		if not MapExists($list_viewers, String($dialog)) or not WinExists($dialog) then return SetError(1, 0, false)
		local $previous_state = $list_viewers[String($dialog)]
		$feed_choice = GUICtrlRead($previous_state["feed"])
		$ontop_choice = GUICtrlRead($previous_state["ontop"])
		if $previous_state["launch"] then $launch_choice = GUICtrlRead($previous_state["launch"])
		if $previous_state["live"] then $live_choice = GUICtrlRead($previous_state["live"])
		$spot = WinGetPos($dialog)
		CloseListViewer($dialog, true)
		GUISwitch($dialog)
	else
		$spot = DialogRecallPos($title, $ini_path, $my_name)
		local $ex_style = $WS_EX_ACCEPTFILES
		if $ontop_choice = $GUI_CHECKED then $ex_style = BitOr($ex_style, $WS_EX_TOPMOST)
		$dialog = GUICreate($title, $min_width, $VIEWER_MIN_HEIGHT, $spot[0], $spot[1], BitOr($WS_CAPTION, $WS_POPUP, $WS_SYSMENU, $WS_SIZEBOX), $ex_style)
		if not $dialog then return SetError(1, 0, false)
	endif
	; Saved dimensions include the frame; restore them before client layout.
	local $window_size = WinGetPos($dialog)
	if $spot[2] > $window_size[2] then $window_size[2] = $spot[2]
	if $spot[3] > $window_size[3] then $window_size[3] = $spot[3]
	local $area = UserDialogWorkArea($dialog)
	if IsArray($area) then
		if $window_size[2] > $area[2]-$area[0] then $window_size[2] = $area[2]-$area[0]
		if $window_size[3] > $area[3]-$area[1] then $window_size[3] = $area[3]-$area[1]
		if $window_size[0]+$window_size[2] > $area[2] then $window_size[0] = $area[2]-$window_size[2]
		if $window_size[1]+$window_size[3] > $area[3] then $window_size[1] = $area[3]-$window_size[3]
		if $window_size[0] < $area[0] then $window_size[0] = $area[0]
		if $window_size[1] < $area[1] then $window_size[1] = $area[1]
	endif
	WinMove($dialog, "", $window_size[0], $window_size[1], $window_size[2], $window_size[3])
	local $client_size = SnapWindowToMin($dialog, $min_width, $VIEWER_MIN_HEIGHT)
	local $width = $client_size[0]
	local $height = $client_size[1]
	local $coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $filter = GUICtrlCreateInput("", 7, 7, $width-14, 21)
	GUICtrlSetResizing($filter, BitOr($GUI_DOCKLEFT, $GUI_DOCKTOP, $GUI_DOCKRIGHT, $GUI_DOCKHEIGHT))
	GUICtrlSetTip($filter, "Type here to filter lines. Clear the text to show every line.")
	local $column_count = IsMap($file_source) ? $LIST_VIEW_FILE_COLUMN_COUNT : $LIST_VIEW_COLUMN_COUNT
	local $columns = "Line" & Chr(30)
	if IsMap($file_source) then $columns &= "Modified" & Chr(30)
	$columns &= "Content"
	local $list = GUICtrlCreateListView($columns, 7, 35, $width-14, $height-74, BitOr($LVS_REPORT, $LVS_SHOWSELALWAYS))
	if not $filter or not $list then
		GUIDelete($dialog)
		if $reloading then SetViewerHookHold(false)
		AutoItSetOption("GUICoordMode", $coord_mode)
		return SetError(2, 0, false)
	endif
	GUICtrlSetResizing($list, BitOr($GUI_DOCKLEFT, $GUI_DOCKTOP, $GUI_DOCKRIGHT, $GUI_DOCKBOTTOM))
	_GUICtrlListView_SetExtendedListViewStyle($list, BitOr($LVS_EX_FULLROWSELECT, $LVS_EX_DOUBLEBUFFER))
	local $button_y = $height-32
	local $ontop = GUICtrlCreateCheckbox("On Top", 7, $button_y, 54, 25)
	GUICtrlSetResizing($ontop, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	GUICtrlSetTip($ontop, "Keep this list above other windows. Saves the default for future ListView windows.")
	if $ontop_choice = $GUI_CHECKED then GUICtrlSetState($ontop, $GUI_CHECKED)
	local $live = 0
	local $notify = 0
	local $feed_x = 80
	if $live_source then
		$live = GUICtrlCreateCheckbox("Live Update", 66, $button_y, 85, 25)
		GUICtrlSetResizing($live, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
		GUICtrlSetTip($live, "Update this list when its source changes. FileList folders use Windows change notifications.")
		GUICtrlSetState($live, $live_choice)
		$notify = GUICtrlCreateCheckbox("Notify on changes", 154, $button_y, 124, 25)
		GUICtrlSetResizing($notify, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
		GUICtrlSetState($notify, $listview_notify)
		GUICtrlSetState($notify, $live_choice = $GUI_CHECKED ? $GUI_ENABLE : $GUI_DISABLE)
		GUICtrlSetTip($notify, "Enable or disable ListView change notifications globally. Live Update must be checked in this window.")
		$feed_x = 286
	endif
	local $launch = 0
	if $file_mode then
		$launch = GUICtrlCreateCheckbox("Auto-launch on selection", 284, $button_y, 176, 25)
		GUICtrlSetResizing($launch, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
		GUICtrlSetTip($launch, "Open the single selected file as soon as it is selected. New files select themselves, so they open on arrival.")
		if $launch_choice = $GUI_CHECKED then GUICtrlSetState($launch, $GUI_CHECKED)
		$feed_x = 468
	endif
	local $feed_label = GUICtrlCreateLabel("Line Feeds:", $feed_x, $button_y+5, 65, 18)
	GUICtrlSetResizing($feed_label, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	local $feed_combo_x = $feed_x + 58
	local $feed = GUICtrlCreateCombo("", $feed_combo_x, $button_y+2, 64, 21, BitOr($CBS_DROPDOWNLIST, $WS_VSCROLL, $WS_TABSTOP))
	GUICtrlSetData($feed, $LINE_FEED_ITEMS, $feed_choice)
	GUICtrlSetResizing($feed, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	GUICtrlSetTip($feed, "Line breaks between copied or pasted lines. This choice applies to this window only.")
	local $button_x = $feed_combo_x + 72
	local $copy = GUICtrlCreateButton("Copy", $button_x, $button_y, 42, 25)
	GUICtrlSetResizing($copy, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	GUICtrlSetState($copy, $GUI_DISABLE)
	GUICtrlSetTip($copy, "Copy the selected content in original line order to the clipboard.")
	local $paste = GUICtrlCreateButton("Paste", $button_x + 47, $button_y, 42, 25)
	GUICtrlSetState($paste, $GUI_DISABLE)
	GUICtrlSetResizing($paste, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	GUICtrlSetTip($paste, "Paste the selected content in original line order into the last active application window. Disabled while Auto-launch on selection is checked.")
	local $close = GUICtrlCreateButton("Close", $width-49, $button_y, 42, 25)
	GUICtrlSetResizing($close, BitOr($GUI_DOCKRIGHT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	GUICtrlSetTip($close, "Close this list viewer.")
	local $drag = GUICtrlCreateLabel("", $button_x + 94, $button_y, $width-($button_x + 94) - 56, 25, BitOr($SS_NOTIFY, $SS_LEFT), $GUI_WS_EX_PARENTDRAG)
	GUICtrlSetResizing($drag, BitOr($GUI_DOCKLEFT, $GUI_DOCKRIGHT, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
	GUICtrlSetTip($drag, "Drag to move the window.")
	local $open_selected = GUICtrlCreateDummy()
	local $state[]
	$state["window"] = $dialog
	$state["list"] = $list
	$state["open_selected"] = $open_selected
	local $open_files[1] = [0]
	$state["open_files"] = $open_files
	$state["items"] = $items
	$state["open_line"] = 0
	$state["warning_line"] = 0
	$state["warning_timer"] = 0
	$state["filter_input"] = $filter
	$state["filter"] = ""
	$state["copy"] = $copy
	$state["paste"] = $paste
	$state["buttons_enabled"] = $GUI_DISABLE
	$state["paste_enabled"] = $GUI_DISABLE
	$state["feed"] = $feed
	$state["ontop"] = $ontop
	$state["live"] = $live
	$state["notify"] = $notify
	$state["launch"] = $launch
	$state["file_mode"] = $file_mode
	$state["refreshing"] = false
	$state["tip_inside"] = false
	$state["tip_timer"] = 0
	$state["min_width"] = $min_width
	$state["source"] = $source
	$state["dropped_source"] = $dropped
	$state["title"] = $title
	$state["live_timer"] = 0
	$state["file_source"] = $file_source
	$state["watch"] = 0
	local $dropped_paths[1] = [0]
	$state["dropped_paths"] = $dropped_paths
	local $controls[13] = [$filter, $list, $ontop, $live, $notify, $launch, $feed_label, $feed, $copy, $paste, $close, $drag, $open_selected]
	$state["controls"] = $controls
	$state["target"] = $list_view_target
	$state["sort_column"] = -1
	local $sort_sense[$column_count]
	$state["sort_sense"] = $sort_sense
	$list_viewers[String($dialog)] = $state
	GUICtrlSetOnEvent($ontop, "ListViewerAction")
	if $live then GUICtrlSetOnEvent($live, "ListViewerAction")
	if $notify then GUICtrlSetOnEvent($notify, "ListViewerAction")
	if $launch then GUICtrlSetOnEvent($launch, "ListViewerAction")
	GUICtrlSetOnEvent($open_selected, "ListViewerAction")
	GUICtrlSetOnEvent($copy, "ListViewerAction")
	GUICtrlSetOnEvent($paste, "ListViewerAction")
	GUICtrlSetOnEvent($close, "ListViewerCloseEvent")
	GUISetOnEvent($GUI_EVENT_CLOSE, "ListViewerCloseEvent", $dialog)
	GUISetOnEvent($GUI_EVENT_RESIZED, "ListViewerResized", $dialog)
	local $accelerators[2][2] = [["{ESC}", $close], ["{ENTER}", $open_selected]]
	GUISetAccelerators($accelerators, $dialog)
	RegisterNotify(GUICtrlGetHandle($list), "ViewerListNotify")
	RefreshListViewer($dialog)
	if $file_mode and $launch_choice = $GUI_CHECKED and _GUICtrlListView_GetItemCount($list) then
		local $first[]
		$first[String(Int(_GUICtrlListView_GetItemText($list, 0, 0)))] = true
		local $picked = SelectViewerSourceLines($dialog, $first)
		if $picked[0] then
			local $load_state = $list_viewers[String($dialog)]
			$load_state["open_line"] = $picked[1]
			$list_viewers[String($dialog)] = $load_state
		endif
	endif
	AutoItSetOption("GUICoordMode", $coord_mode)
	if not $reloading then SetViewerHookHold(true)
	if IsAdmin() then
		_WinAPI_ChangeWindowMessageFilterEx($dialog, $WM_COPYGLOBALDATA, $MSGFLT_ALLOW)
		_WinAPI_ChangeWindowMessageFilterEx($dialog, $WM_DROPFILES, $MSGFLT_ALLOW)
	endif
	GUIRegisterMsg($WM_DROPFILES, "GetDroppedItems")
	GUISetState(@SW_SHOW, $dialog)
	return $dialog
endfunc


; Preserves each viewer's original line identities through filtering.
; Takes a viewer HWND and optional clicked column (-1 keeps the sort);
; reads its snapshot and controls in $list_viewers.
; Rebuilds matching rows, retaining visible selections and active sort;
; updates widths. Returns false for an unknown HWND, true on completion.
; Called on opening, filtering, sorting and live updates; empty lines are
; excluded. Directory FileList sources include last-modified timestamps;
; unavailable files have an empty date. The title counts displayed rows.
func RefreshListViewer($dialog, $sort_column=-1)
	local $key = String($dialog)
	if not MapExists($list_viewers, $key) then return false
	local $state = $list_viewers[$key]
	local $list = $state["list"]
	local $selected = SelectedListLines($list)
	local $items = $state["items"]
	local $filter = GUICtrlRead($state["filter_input"])
	local $sense = $state["sort_sense"]
	local $column_count = UBound($sense)
	local $file_source = $state["file_source"]
	local $file_paths = $items
	if IsMap($file_source) then
		if not $file_source["full_paths"] then $file_paths = StringSplit(ReadFileList($file_source["folder"], $file_source["pattern"], true, $file_source["recurse"]), @LF, $STR_ENTIRESPLIT)
	endif
	local $rows[$items[0]][$column_count]
	local $count = 0
	for $index = 1 to $items[0]
		if $items[$index] = "" or ($filter <> "" and not StringInStr($items[$index], $filter)) then continueloop
		$rows[$count][0] = $index
		$rows[$count][$column_count-1] = $items[$index]
		if IsMap($file_source) then $rows[$count][1] = ""
		if IsMap($file_source) and $index <= $file_paths[0] then
			local $file_path = $file_paths[$index]
			if $file_source["full_paths"] or GetFileNameFromPath($file_path) = $items[$index] then
				local $modified = _LFN_FileGetTime($file_path, $FT_MODIFIED, $FT_STRING)
				if not @error then $rows[$count][1] = StringRegExpReplace($modified, "^(\d{4})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})$", "$1-$2-$3 $4:$5:$6")
			endif
		endif
		$count += 1
	next
	local $descending = false
	if $sort_column >= 0 then
		$state["sort_column"] = $sort_column
		$descending = $sense[$sort_column]
		$sense[$sort_column] = not $descending
		$state["sort_sense"] = $sense
	elseif $state["sort_column"] >= 0 then
		$descending = not $sense[$state["sort_column"]]
	endif
	if $count > 1 and $state["sort_column"] >= 0 then _ArraySort($rows, $descending, 0, $count-1, $state["sort_column"])
	$state["refreshing"] = true
	$list_viewers[$key] = $state
	_GUICtrlListView_BeginUpdate($list)
	_GUICtrlListView_DeleteAllItems($list)
	for $index = 0 to $count-1
		local $source_line = $rows[$index][0]
		local $row = _GUICtrlListView_AddItem($list, $source_line)
		for $column = 1 to $column_count-1
			_GUICtrlListView_AddSubItem($list, $row, $rows[$index][$column], $column)
		next
		if $selected[0] and _ArraySearch($selected, $source_line, 1) >= 1 then _GUICtrlListView_SetItemSelected($list, $row, true)
	next
	_GUICtrlListView_EndUpdate($list)
	$state["refreshing"] = false
	$state["filter"] = $filter
	$list_viewers[$key] = $state
	_GUICtrlListView_SetColumnWidth($list, 0, $LVSCW_AUTOSIZE_USEHEADER)
	if IsMap($file_source) then _GUICtrlListView_SetColumnWidth($list, 1, $LVSCW_AUTOSIZE_USEHEADER)
	FitListColumnsToWidth($list, $column_count-1, $dialog)
	local $item_label = "items"
	if $count = 1 then $item_label = "item"
	WinSetTitle($dialog, "", $state["title"] & @TAB & "[" & StringRegExpReplace($count, "(\d)(?=(\d{3})+$)", "\1,") & " " & $item_label & "]")
	return true
endfunc


; Identifies selected source lines without relying on their displayed order.
; Takes the list control; returns a count array of original line numbers in
; ascending order, or [0] when none are selected. Reads the Line column,
; never clipboard data. Used by filtering and selected-text assembly.
func SelectedListLines($list)
	local $selected = _GUICtrlListView_GetSelectedIndices($list, true)
	for $index = 1 to $selected[0]
		$selected[$index] = Int(_GUICtrlListView_GetItemText($list, $selected[$index], 0))
	next
	if $selected[0] > 1 then _ArraySort($selected, 0, 1)
	return $selected
endfunc


; Assembles selected list lines using that window's chosen separator.
; Takes a viewer HWND; reads its snapshot, selected rows and dropdown.
; Returns text in original source order without a final line break, or
; "" for an unknown window or empty selection. Copy and Paste call once.
func ListViewerSelectedText($dialog)
	local $key = String($dialog)
	if not MapExists($list_viewers, $key) then return ""
	local $state = $list_viewers[$key]
	local $selected = SelectedListLines($state["list"])
	local $items = $state["items"]
	local $joiner = GetLineFeed(GUICtrlRead($state["feed"]))
	local $text = ""
	for $index = 1 to $selected[0]
		if $index > 1 then $text &= $joiner
		$text &= $items[$selected[$index]]
	next
	return $text
endfunc


; Applies the viewer's On Top, Auto-launch or Notify choice, or
; copies/pastes its selected lines. Reads @GUI_WinHandle, @GUI_CtrlId
; and $list_viewers. On Top updates only that window and saves
; $listview_on_top for future viewers in the INI; Auto-launch saves
; $listview_liveview the same way. Returns true for a choice, false
; for an unknown window or no selected text, ClipPut()'s result for
; Copy, or PasteTextToWindow()'s result for Paste. The viewer remains
; open; Copy and Paste change no choice.
; Returns the source lines of one refreshed list which are absent
; from its previous snapshot, keyed by new line number. Takes the old
; and new count arrays. Runs from live ListView refreshes for change
; flashes and liveview auto-selection; unchanged text yields an empty
; map. Reads no globals.
func NewListViewerLines($old_items, $new_items)
	local $lines[]
	local $previous[]
	for $index = 1 to $old_items[0]
		if $old_items[$index] = "" then continueloop
		if not MapExists($previous, $old_items[$index]) then $previous[$old_items[$index]] = 0
		$previous[$old_items[$index]] += 1
	next
	for $index = 1 to $new_items[0]
		if $new_items[$index] = "" then continueloop
		if MapExists($previous, $new_items[$index]) and $previous[$new_items[$index]] > 0 then
			$previous[$new_items[$index]] -= 1
		else
			$lines[String($index)] = true
		endif
	next
	return $lines
endfunc



; Selects the displayed rows of one viewer whose source lines sit in
; the given map, clearing any other selection. Takes its window and
; the map. Returns the selected source lines in display order, or [0]
; when none match. Runs from liveview auto-select on viewer load and
; live updates; the selection notification queues the launch, like a
; manual click.
func SelectViewerSourceLines($dialog, $lines)
	local $selected[1] = [0]
	local $key = String($dialog)
	if not MapExists($list_viewers, $key) then return $selected
	local $state = $list_viewers[$key]
	local $list = $state["list"]
	for $row = 0 to _GUICtrlListView_GetItemCount($list)-1
		local $source_line = Int(_GUICtrlListView_GetItemText($list, $row, 0))
		if MapExists($lines, String($source_line)) then
			$selected[0] += 1
			redim $selected[$selected[0]+1]
			$selected[$selected[0]] = $source_line
			_GUICtrlListView_SetItemSelected($list, $row, true, true)
		else
			_GUICtrlListView_SetItemSelected($list, $row, false)
		endif
	next
	return $selected
endfunc



func ListViewerAction()
	local $dialog = @GUI_WinHandle
	local $key = String($dialog)
	if not MapExists($list_viewers, $key) then return false
	local $state = $list_viewers[$key]
	if @GUI_CtrlId = $state["open_selected"] then
		if not $state["file_mode"] or _WinAPI_GetFocus() <> GUICtrlGetHandle($state["list"]) then return false
		local $selected = _GUICtrlListView_GetSelectedIndices($state["list"], true)
		if not $selected[0] then return false
		local $items = $state["items"]
		for $index = 1 to $selected[0]
			$selected[$index] = $items[Int(_GUICtrlListView_GetItemText($state["list"], $selected[$index], 0))]
		next
		if $selected[0] > $LIST_VIEW_OPEN_CONFIRM_COUNT then
			if MsgBox($MB_OKCANCEL, $my_name, "Really open " & $selected[0] & " items?", 0, $dialog) <> $IDOK then return false
		endif
		_ArrayReverse($selected, 1)
		$state["open_files"] = $selected
		$list_viewers[$key] = $state
		return true
	endif
	if @GUI_CtrlId = $state["ontop"] then
		$listview_on_top = $OFF
		if GUICtrlRead($state["ontop"]) = $GUI_CHECKED then $listview_on_top = $ON
		WinSetOnTop($dialog, "", A2RBool($listview_on_top))
		IniWriteCheckBoxValue($ini_path, $my_name, "listview_on_top", $listview_on_top)
		return true
	endif
	if $state["launch"] and @GUI_CtrlId = $state["launch"] then
		$listview_liveview = $OFF
		if GUICtrlRead($state["launch"]) = $GUI_CHECKED then $listview_liveview = $ON
		IniWriteCheckBoxValue($ini_path, $my_name, "listview_liveview", $listview_liveview)
		return true
	endif
	if $state["notify"] and @GUI_CtrlId = $state["notify"] then
		$listview_notify = GUICtrlRead($state["notify"])
		IniWriteCheckBoxValue($ini_path, $my_name, "listview_notify", $listview_notify)
		return SetListViewNotifyState()
	endif
	if $state["live"] and @GUI_CtrlId = $state["live"] then
		local $notify_state = $GUI_DISABLE
		if GUICtrlRead($state["live"]) = $GUI_CHECKED then $notify_state = $GUI_ENABLE
		GUICtrlSetState($state["notify"], $notify_state)
		if $notify_state = $GUI_DISABLE then StopListViewerFlash($dialog)
		if $state["watch"] then _WinAPI_FindCloseChangeNotification($state["watch"])
		$state["watch"] = 0
		$state["live_timer"] = 0
		$list_viewers[$key] = $state
		return true
	endif
	local $text = ListViewerSelectedText($dialog)
	if $text = "" then return false
	if @GUI_CtrlId = $state["copy"] then return ClipPut($text)
	if $state["launch"] and GUICtrlRead($state["launch"]) = $GUI_CHECKED then return false
	return PasteTextToWindow($text, $state["target"], $dialog)
endfunc


; Decides whether a Windows drop may open in a ListView viewer. Takes a
; dropped path; reads $listview_text_exts ($listview_allows pref),
; $listview_max_file and
; $LIST_VIEW_MIB. Returns true for folders, which become directory
; listings, and for plain-text files within the size limit. Shows a
; tooltip naming the rejected path and returns false for other types
; and oversized files. ServiceListViewers() calls once per queued drop.
func ListViewDropAllowed($drop_path)
	if IsDir($drop_path) then return true
	if not InArray($listview_text_exts, GetExtension($drop_path)) then
		DisplayTooltipMessage("ListView drop skipped, file type not allowed: " & $drop_path, $DEF_MSG_TIME, $TIP_TITLE)
		return false
	endif
	if FileGetSize($drop_path) > Int($listview_max_file*$LIST_VIEW_MIB) then
		DisplayTooltipMessage("ListView drop skipped, larger than " & $listview_max_file & " MiB: " & $drop_path, $DEF_MSG_TIME, $TIP_TITLE)
		return false
	endif
	return true
endfunc


; Opens queued ListView rows and keeps each viewer current. Reads and
; updates $list_viewers and the external paste target; calls ShellLaunch()
; without dialogs and clears a failed row's flash after 500 milliseconds.
; Enter queues selected file paths in displayed order; one opens per call.
; Queued paths retain their identity across source refreshes.
; Refreshes filters and selection buttons and closes destroyed viewers.
; Live Update polls clipboard and file text every 500 milliseconds. FileList
; folders use Windows notifications; only a notification or initial enable
; rebuilds their file list. Failed watchers retry and scan once per second.
; Failed reads retain rows; changed text refreshes rows and title. FileList
; parameters are captured per viewer; refresh never rewrites its variable.
; Notify on changes uses the configured item flash, full-list flash and/or
; tooltip only when source text differs and its checkbox is checked. Item
; flashes mark new text occurrences; unchanged text and moved rows do not flash.
; Flash phases use the configured on/off durations and repeat count without
; sleeping. Filtering alone sends no notification.
; Returns no value. CheckStuff() calls while a ListView remains open.
func ServiceListViewers()
	local $foreground = WinGetHandle("[ACTIVE]")
	local $external = ($foreground and WinGetProcess($foreground) <> @AutoItPID)
	local $items
	local $source_kind
	if $external then $list_view_target = $foreground
	for $key in MapKeys($list_viewers)
		local $state = $list_viewers[$key]
		local $dialog = $state["window"]
		if not WinExists($dialog) then
			CloseListViewer($dialog)
			continueloop
		endif
		local $dropped_paths = $state["dropped_paths"]
		if $dropped_paths[0] then
			local $empty_drops[1] = [0]
			$state["dropped_paths"] = $empty_drops
			$list_viewers[$key] = $state
			for $drop_index = 1 to $dropped_paths[0]
				local $drop_path = $dropped_paths[$drop_index]
				if not ListViewDropAllowed($drop_path) then continueloop
				local $drop_folder = 0
				if IsDir($drop_path) then
					local $directory_source[]
					$directory_source["folder"] = $drop_path
					$directory_source["pattern"] = "*"
					$directory_source["full_paths"] = true
					$directory_source["recurse"] = false
					$drop_folder = $directory_source
				endif
				local $drop_dialog = $drop_index = 1 ? $dialog : 0
				if not CommandListView($drop_path, $drop_dialog, $drop_folder, true) then DisplayTooltipMessage("Unable to load list: " & $drop_path, $DEF_MSG_TIME, $TIP_TITLE)
			next
			continueloop
		endif
		if $external then
			$state["target"] = $foreground
			$list_viewers[$key] = $state
		endif
		if GUICtrlRead($state["filter_input"]) <> $state["filter"] then
			RefreshListViewer($dialog)
			$state = $list_viewers[$key]
		endif
		local $open_files = $state["open_files"]
		if $state["open_line"] or $open_files[0] then
			$items = $state["items"]
			local $source_line = $state["open_line"]
			local $open_file
			if $source_line then
				$open_file = $items[$source_line]
			else
				$open_file = $open_files[$open_files[0]]
				$open_files[0] -= 1
				if not $open_files[0] then redim $open_files[1]
				$state["open_files"] = $open_files
				$source_line = _ArraySearch($items, $open_file, 1)
			endif
			$state["open_line"] = 0
			$state["warning_line"] = 0
			if not ShellLaunch($open_file) and $source_line > 0 then
				$state["warning_line"] = $source_line
				$state["warning_timer"] = TimerInit()
			endif
			$list_viewers[$key] = $state
			_WinAPI_InvalidateRect(GUICtrlGetHandle($state["list"]), 0, false)
		elseif $state["warning_line"] and TimerDiff($state["warning_timer"]) >= $LIST_VIEW_WARNING_FLASH_MS then
			$state["warning_line"] = 0
			$list_viewers[$key] = $state
			_WinAPI_InvalidateRect(GUICtrlGetHandle($state["list"]), 0, false)
		endif
		if $state["live"] and GUICtrlRead($state["live"]) = $GUI_CHECKED then
			local $file_source = $state["file_source"]
			local $read_source = false
			if IsMap($file_source) then
				if not $state["watch"] then
					if $state["live_timer"] = 0 or TimerDiff($state["live_timer"]) >= $LIST_VIEW_WATCH_RETRY_MS then
						$state["watch"] = _WinAPI_FindFirstChangeNotification($file_source["folder"], _
								BitOr($FILE_NOTIFY_CHANGE_FILE_NAME, $FILE_NOTIFY_CHANGE_DIR_NAME, $FILE_NOTIFY_CHANGE_SIZE, $FILE_NOTIFY_CHANGE_LAST_WRITE), $file_source["recurse"])
						$state["live_timer"] = TimerInit()
						$read_source = true
					endif
				else
					local $wait_result = _WinAPI_WaitForSingleObject($state["watch"], 0)
					if $wait_result = $SENTINEL_WAIT_SIGNALED then
						if not _WinAPI_FindNextChangeNotification($state["watch"]) then
							_WinAPI_FindCloseChangeNotification($state["watch"])
							$state["watch"] = 0
							$state["live_timer"] = TimerInit()
						endif
						$read_source = true
					elseif $wait_result <> $SENTINEL_WAIT_TIMEOUT then
						_WinAPI_FindCloseChangeNotification($state["watch"])
						$state["watch"] = 0
						$state["live_timer"] = 0
					endif
				endif
			elseif $state["live_timer"] = 0 or TimerDiff($state["live_timer"]) >= $LIST_VIEW_LIVE_POLL_MS then
				$state["live_timer"] = TimerInit()
				$read_source = true
			endif
			$list_viewers[$key] = $state
			if $read_source then
				local $source_text
				if IsMap($file_source) then
					$source_text = ReadFileList($file_source["folder"], $file_source["pattern"], $file_source["full_paths"], $file_source["recurse"])
				else
					$source_text = ReadListSource($state["source"], $source_kind, $state["dropped_source"])
				endif
				local $source_error = @error
				if not $source_error then
					$source_text = UnifyCRLF($source_text, @LF)
					$items = $state["items"]
					if StringCompare($source_text, _ArrayToString($items, @LF, 1), 1) then
						local $new_items = StringSplit($source_text, @LF, $STR_ENTIRESPLIT)
						local $notify_lines[]
						local $watch_new = $state["notify"] and GUICtrlRead($state["notify"]) = $GUI_CHECKED and $listview_notify_type <> $LIST_VIEW_NOTIFY_TOOLTIP
						local $launch_new = $state["file_mode"] and $state["launch"] and GUICtrlRead($state["launch"]) = $GUI_CHECKED
						if $watch_new or $launch_new then $notify_lines = NewListViewerLines($items, $new_items)
						$state["items"] = $new_items
						$state["warning_line"] = 0
						$list_viewers[$key] = $state
						RefreshListViewer($dialog)
						$state = $list_viewers[$key]
						if $launch_new then
							local $added = SelectViewerSourceLines($dialog, $notify_lines)
							$state = $list_viewers[$key]
							if $added[0] then
								$state["open_line"] = $added[1]
								$list_viewers[$key] = $state
								$state = $list_viewers[$key]
							endif
						endif
						if $state["notify"] and GUICtrlRead($state["notify"]) = $GUI_CHECKED then
							if $listview_notify_type <> $LIST_VIEW_NOTIFY_TOOLTIP then _
									StartListViewerFlash($dialog, $state["list"], $notify_lines, $listview_notify_type = $LIST_VIEW_NOTIFY_FULL or $listview_notify_type = $LIST_VIEW_NOTIFY_TOOLTIP_FULL)
							if $listview_notify_type = $LIST_VIEW_NOTIFY_TOOLTIP or $listview_notify_type = $LIST_VIEW_NOTIFY_BOTH or $listview_notify_type = $LIST_VIEW_NOTIFY_TOOLTIP_FULL then _
									DisplayTooltipMessage("List changed: " & $state["title"], $DEF_MSG_TIME, $TIP_TITLE)
						endif
					elseif IsMap($file_source) then
						RefreshListViewer($dialog)
						$state = $list_viewers[$key]
					endif
				elseif IsMap($file_source) and $state["watch"] then
					_WinAPI_FindCloseChangeNotification($state["watch"])
					$state["watch"] = 0
					$state["live_timer"] = TimerInit()
					$list_viewers[$key] = $state
				endif
			endif
		endif
		UpdateListViewItemTip($dialog)
		local $enabled = $GUI_DISABLE
		if _GUICtrlListView_GetSelectedCount($state["list"]) then $enabled = $GUI_ENABLE
		local $paste_enabled = $enabled
		if $state["launch"] and GUICtrlRead($state["launch"]) = $GUI_CHECKED then $paste_enabled = $GUI_DISABLE
		if $enabled <> $state["buttons_enabled"] or $paste_enabled <> $state["paste_enabled"] then
			GUICtrlSetState($state["copy"], $enabled)
			GUICtrlSetState($state["paste"], $paste_enabled)
			$state["buttons_enabled"] = $enabled
			$state["paste_enabled"] = $paste_enabled
			$list_viewers[$key] = $state
		endif
	next
endfunc


; Starts a complete ListView flash sequence independently of task servicing.
; Takes its window, list control, source-line map and whole-list choice;
; reads the on/off/repeat preferences and replaces any alert for that window.
; Returns true. Records phase durations in list_view_flashes; the first phase
; paints immediately and Adlib services later phases without main-loop sleeps.
func StartListViewerFlash($dialog, $list, byref $lines, $full)
	StopListViewerFlash($dialog)
	local $flash[]
	$flash["window"] = $dialog
	$flash["list"] = $list
	$flash["lines"] = $lines
	$flash["full"] = $full
	$flash["on"] = false
	$flash["timer"] = 0
	$flash["remaining"] = $listview_notify_repeat*2
	$flash["ontime"] = $listview_notify_ontime
	$flash["offtime"] = $listview_notify_offtime
	$list_view_flashes[String($dialog)] = $flash
	ServiceListViewerFlashes()
	AdlibRegister($LIST_VIEW_FLASH_CALLBACK, $LIST_VIEW_FLASH_TICK_MS)
	return true
endfunc


; Displays every requested on/off phase without skipping intervening phases.
; Reads list_view_flashes, listview_notify and warning_color; advances each
; due alert once, paints synchronously, then starts that phase's timer. Returns
; no value. Adlib calls every 10 ms while alerts exist; expired, disabled or
; destroyed-window alerts are removed and the callback stops when none remain.
func ServiceListViewerFlashes()
	for $key in MapKeys($list_view_flashes)
		local $flash = $list_view_flashes[$key]
		if $listview_notify <> $ON or not WinExists($flash["window"]) then
			StopListViewerFlash($flash["window"])
			continueloop
		endif
		if $flash["timer"] then
			local $duration = $flash["offtime"]
			if $flash["on"] then $duration = $flash["ontime"]
			if TimerDiff($flash["timer"]) < $duration then continueloop
			$flash["remaining"] -= 1
			if not $flash["remaining"] then
				StopListViewerFlash($flash["window"])
				continueloop
			endif
		endif
		$flash["on"] = not $flash["on"]
		$list_view_flashes[$key] = $flash
		if $flash["full"] then
			local $background = _WinAPI_GetSysColor($COLOR_WINDOW)
			if $flash["on"] then $background = _WinAPI_SwitchColor($warning_color)
			_GUICtrlListView_SetBkColor($flash["list"], $background)
		endif
		_WinAPI_RedrawWindow(GUICtrlGetHandle($flash["list"]), 0, 0, BitOr($RDW_INVALIDATE, $RDW_UPDATENOW))
		$flash["timer"] = TimerInit()
		$list_view_flashes[$key] = $flash
	next
endfunc


; Ends one ListView's alert and restores its normal drawing immediately.
; Takes its window; reads and removes its list_view_flashes record. Returns
; false when no alert exists, true after removal. Closing, disabling and the
; phase timer call this. Stops the Adlib callback after the final alert ends.
func StopListViewerFlash($dialog)
	local $key = String($dialog)
	if not MapExists($list_view_flashes, $key) then return false
	local $flash = $list_view_flashes[$key]
	MapRemove($list_view_flashes, $key)
	if not UBound(MapKeys($list_view_flashes)) then AdlibUnRegister($LIST_VIEW_FLASH_CALLBACK)
	if WinExists($dialog) then
		if $flash["full"] then _GUICtrlListView_SetBkColor($flash["list"], _WinAPI_GetSysColor($COLOR_WINDOW))
		_WinAPI_RedrawWindow(GUICtrlGetHandle($flash["list"]), 0, 0, BitOr($RDW_INVALIDATE, $RDW_UPDATENOW))
	endif
	return true
endfunc


; Sizes a ListView command window using the shared viewer geometry rules.
; Reads the event HWND and $list_viewers. Returns false for an unknown
; window, otherwise ResizeViewerList()'s result. Called on window resize.
func ListViewerResized()
	local $key = String(@GUI_WinHandle)
	if not MapExists($list_viewers, $key) then return false
	local $state = $list_viewers[$key]
	local $sense = $state["sort_sense"]
	return ResizeViewerList(@GUI_WinHandle, $state["list"], UBound($sense)-1, $state["min_width"])
endfunc


; Closes the ListView window that sent a GUI close event.
; Takes no parameters; reads @GUI_WinHandle and passes that HWND to
; CloseListViewer(). Returns the worker's true/false result. Close, Escape
; and the window close event call this; AutoIt OnEvent callbacks must not
; declare parameters, including parameters with defaults.
func ListViewerCloseEvent()
	return CloseListViewer(@GUI_WinHandle)
endfunc


; Explains file launching while the pointer stays over a file-list viewer.
; Takes its HWND; reads list_viewers, list_view_tip_for and the tip text and
; delay constants. Returns false for an unknown window or a text viewer,
; true for a known file-list viewer. Shows one tooltip after the hover
; delay, keeps its position and hides it on leave or focus loss.
; Updates the shared tip owner and per-window hover timer, without changing
; preferences. ServiceListViewers() calls this for every open viewer.
func UpdateListViewItemTip($dialog)
	local $key = String($dialog)
	if not MapExists($list_viewers, $key) then return false
	local $state = $list_viewers[$key]
	if not $state["file_mode"] then return false
	local $mouse = MouseGetPos()
	local $inside = false
	if WinActive($dialog) then
		local $rect = WinGetPos(GUICtrlGetHandle($state["list"]))
		if IsArray($rect) and $mouse[0] >= $rect[0] and $mouse[0] < $rect[0]+$rect[2] and $mouse[1] >= $rect[1] and $mouse[1] < $rect[1]+$rect[3] then $inside = true
	endif
	if not $inside then
		if $state["tip_inside"] then
			$state["tip_inside"] = false
			$state["tip_timer"] = 0
			$list_viewers[$key] = $state
			if $list_view_tip_for = $dialog then
				$list_view_tip_for = 0
				ToolTip("")
			endif
		endif
		return true
	endif
	if not $state["tip_inside"] then
		$state["tip_inside"] = true
		$state["tip_timer"] = TimerInit()
		$list_viewers[$key] = $state
		return true
	endif
	if $list_view_tip_for = $dialog then return true
	if TimerDiff($state["tip_timer"]) < $LIST_VIEW_TIP_DELAY_MS then return true
	$list_view_tip_for = $dialog
	ToolTip($LIST_VIEW_TIP_TEXT, $mouse[0]+16, $mouse[1]+16)
	return true
endfunc




; Accepts dropped sources for a ListView without reading files in a message.
; Takes a viewer HWND and optionally the parser's count array of paths.
; Reads and updates list_viewers. Returns false for an unknown viewer; true
; for a known viewer, including a probe with paths omitted. Supplied paths
; append to its pending drop queue in Windows drop order. No files or user
; settings are written. GetDroppedItems() probes and then queues; the main
; service loop replaces the first viewer and opens additional sources.
func ListViewerDroppedItems($dialog, $paths=default)
	local $key = String($dialog)
	if not MapExists($list_viewers, $key) then return false
	if not IsArray($paths) then return true
	local $state = $list_viewers[$key]
	local $pending = $state["dropped_paths"]
	for $index = 1 to $paths[0]
		ArrayAppendFast($pending, $paths[$index])
	next
	$state["dropped_paths"] = $pending
	$list_viewers[$key] = $state
	return true
endfunc


; Releases a ListView source, stopping its watcher, flash and tooltip.
; Takes a viewer HWND and optional keep-window flag. Reads list_viewers;
; returns false for an unknown HWND, true after removing its source state.
; Normal closure saves position, destroys the window and releases its mouse
; hook suspension. A source reload deletes only registered controls and
; keeps the HWND and suspension. CommandListView() rebuilds those controls.

func CloseListViewer($dialog, $keep_window=false)
	local $key = String($dialog)
	if not MapExists($list_viewers, $key) then return false
	local $state = $list_viewers[$key]
	StopListViewerFlash($dialog)
	if $state["watch"] then _WinAPI_FindCloseChangeNotification($state["watch"])
	if not $keep_window and WinExists($dialog) then DialogSavePos($state["title"], WinGetPos($dialog), $ini_path, $my_name)
	UnregisterNotify(GUICtrlGetHandle($state["list"]))
	if $keep_window then
		local $controls = $state["controls"]
		for $control in $controls
			if $control then GUICtrlDelete($control)
		next
	else
		GUIDelete($dialog)
	endif
	MapRemove($list_viewers, $key)
	if $list_view_tip_for = $dialog then
		$list_view_tip_for = 0
		ToolTip("")
	endif
	if not $keep_window then SetViewerHookHold(false)
	return true
endfunc


; Coordinates modeless viewers with task-scoped mouse suspension.
; Takes true on opening or false on closing; reads/writes the shared
; viewer hold count and prior hook state. Returns no value. The first
; viewer suspends hooks; the last requests restoration, which running
; tasks defer. Clipboard slots, History and ListView windows call once
; for each successful opening and closing.
func SetViewerHookHold($hold)
	if $hold then
		if $viewer_hook_holds < 1 then $viewer_hooks_were_active = DialogHooksSuspend()
		$viewer_hook_holds += 1
	else
		$viewer_hook_holds -= 1
		if $viewer_hook_holds < 1 then
			$viewer_hook_holds = 0
			DialogHooksResume($viewer_hooks_were_active)
			$viewer_hooks_were_active = false
		endif
	endif
endfunc


; Fits a modeless viewer's text column without hiding long-line scrolling.
; Takes its HWND, list control, optional fill column and minimum width.
; Reads minimum height; enlarges undersized windows and calls the existing
; column fitter. Returns false for an unavailable client size, true
; otherwise. Clipboard slots, History and ListView resize events call it.
func ResizeViewerList($dialog, $list, $fill_column=1, $min_width=$VIEWER_MIN_WIDTH)
	local $client_size = WinGetClientSize($dialog)
	if not IsArray($client_size) then return false
	if $client_size[0] < $min_width or $client_size[1] < $VIEWER_MIN_HEIGHT then
		local $window_size = WinGetPos($dialog)
		local $width = $window_size[2]
		local $height = $window_size[3]
		if $client_size[0] < $min_width then $width += $min_width-$client_size[0]
		if $client_size[1] < $VIEWER_MIN_HEIGHT then $height += $VIEWER_MIN_HEIGHT-$client_size[1]
		WinMove($dialog, "", default, default, $width, $height)
	endif
	FitListColumnsToWidth($list, $fill_column, $dialog)
	return true
endfunc


; Pastes prepared text only after the destination has become active.
; Takes text, target HWND and originating viewer HWND; reads no globals.
; Returns false for empty text, a missing/same-window target or activation
; failure within one second. Otherwise writes the clipboard and returns
; SendWait("^v")'s result. Used by clipboard slots and ListView Paste.
func PasteTextToWindow($text, $target, $viewer)
	if $text = "" or not $target or $target = $viewer or not WinExists($target) then return false
	WinActivate($target)
	if not WinWaitActive($target, "", 1) then return false
	ClipPut($text)
	return SendWait("^v")
endfunc


; Makes every clipboard slot line visible in its single-row preview.
; Reads $clip_slots and the active sort globals; rebuilds $list_view
; without changing stored text. Multiline previews show a line count
; and " | " separators; a final line break adds no empty line. Returns
; no value. Called on opening, deletion, clearing and live arrivals;
; reapplies the active column sort, if any.
func RefreshClipSlotList($list_view)
	_GUICtrlListView_DeleteAllItems($list_view)
	for $i = 1 to $clip_slots[0]
		local $preview = StringReplace(StringReplace($clip_slots[$i], @CRLF, @LF), @CR, @LF)
		if StringRight($preview, 1) = @LF then $preview = StringTrimRight($preview, 1)
		local $lines = StringSplit($preview, @LF, $STR_ENTIRESPLIT)
		$preview = StringReplace(StringReplace($preview, @TAB, " "), @LF, " | ")
		if $lines[0] > 1 then $preview = "[" & $lines[0] & " lines] " & $preview
		GUICtrlCreateListViewItem($i & Chr(30) & $preview, $list_view)
	next
	if $clip_slots_sort_col >= 0 then
		$clip_slots_sort_sense[$clip_slots_sort_col] = not $clip_slots_sort_sense[$clip_slots_sort_col]
		_GUICtrlListView_SimpleSort($list_view, $clip_slots_sort_sense, $clip_slots_sort_col, false)
		$clip_slots_sort_sense[$clip_slots_sort_col] = not $clip_slots_sort_sense[$clip_slots_sort_col]
	endif
endfunc




; Drops the viewer-selected rows, closing ranks, and rebuilds the pile
; from the survivors. Used by the viewer Delete button.
func DeleteSelectedClipSlot($list_view)
	local $slots = SelectedClipSlots($list_view)
	if $slots[0] < 1 then return
	for $s = $slots[0] to 1 step -1
		for $i = $slots[$s] to $clip_slots[0]-1
			$clip_slots[$i] = $clip_slots[$i+1]
		next
		$clip_slots[0] -= 1
	next
	redim $clip_slots[$clip_slots[0]+1]
	RebuildClipPile()
	RefreshClipSlotList($list_view)
endfunc




; Moves the viewer-selected rows one step up (-1) or down (1), keeping
; their order and reselection. A selection already at the edge does not
; move. Rebuilds the pile from the new order. Used by the viewer Up and
; Down buttons. Returns true when rows moved, false when nothing moved.
func MoveSelectedClipSlots($list_view, $direction)
	local $slots = SelectedClipSlots($list_view)
	if $slots[0] < 1 then return false
	if $direction < 0 and $slots[1] = 1 then return false
	if $direction > 0 and $slots[$slots[0]] = $clip_slots[0] then return false
	local $slot = 0
	local $swap = ""
	if $direction < 0 then
		for $s = 1 to $slots[0]
			$slot = $slots[$s]
			$swap = $clip_slots[$slot-1]
			$clip_slots[$slot-1] = $clip_slots[$slot]
			$clip_slots[$slot] = $swap
			$slots[$s] -= 1
		next
	else
		for $s = $slots[0] to 1 step -1
			$slot = $slots[$s]
			$swap = $clip_slots[$slot+1]
			$clip_slots[$slot+1] = $clip_slots[$slot]
			$clip_slots[$slot] = $swap
			$slots[$s] += 1
		next
	endif
	RebuildClipPile()
	RefreshClipSlotList($list_view)
	for $s = 1 to $slots[0]
		for $r = 0 to _GUICtrlListView_GetItemCount($list_view)-1
			if Int(_GUICtrlListView_GetItemText($list_view, $r)) = $slots[$s] then
				_GUICtrlListView_SetItemSelected($list_view, $r)
				_GUICtrlListView_EnsureVisible($list_view, $r)
				exitloop
			endif
		next
	next
	return true
endfunc




; The 1-based slots behind the viewer selection in ascending order, as a
; count array. Ctrl-click and Shift-click selections arrive together.
; Reads the slot number from each row, so a sorted display still maps.
; Returns the array, empty with nothing usable selected. Shared by the
; viewer Paste and Delete buttons.
func SelectedClipSlots($list_view)
	local $slots[1] = [0]
	local $selected = _GUICtrlListView_GetSelectedIndices($list_view)
	if $selected = "" then return $slots
	local $indices = StringSplit($selected, "|", $STR_ENTIRESPLIT)
	for $i = 1 to $indices[0]
		if not StringIsDigit($indices[$i]) then continueloop
		local $slot = Int(_GUICtrlListView_GetItemText($list_view, Int($indices[$i])))
		if $slot < 1 or $slot > $clip_slots[0] then continueloop
		$slots[0] += 1
		redim $slots[$slots[0]+1]
		$slots[$slots[0]] = $slot
	next
	if $slots[0] > 1 then _ArraySort($slots, 0, 1)
	return $slots
endfunc




; Sorts viewer columns and queues one ListView row for shell opening.
; Reads the sending control, $list_viewers and $warning_color. Only
; ListView windows accept double-clicks with one selected, clicked row;
; source text is passed literally to ShellLaunch() by ServiceListViewers().
; Draws failed rows or notified items in warning_color without changing
; selection. Full Flash colors every row and the empty list area.
; Returns custom-draw flags for a flashing row, $GUI_RUNDEFMSG otherwise.
; NotifyDispatch() calls for ListView, clipboard slots and History lists;
; clipboard slots and History retain their column-click sorting only.
;
func ViewerListNotify($window_handle, $message_id, $control_id, $message_data)
	#forceref $window_handle, $message_id, $control_id
	local $row, $state
	local $notify_header = DllStructCreate($tagNMHDR, $message_data)
	local $code = DllStructGetData($notify_header, "Code")
	if $code <> $LVN_COLUMNCLICK and $code <> $NM_DBLCLK and $code <> $NM_CUSTOMDRAW and $code <> $LVN_ITEMCHANGED then return $GUI_RUNDEFMSG
	local $from = HWnd(DllStructGetData($notify_header, "hWndFrom"))
	if $code <> $LVN_COLUMNCLICK then
		for $key in MapKeys($list_viewers)
			$state = $list_viewers[$key]
			if $from <> GUICtrlGetHandle($state["list"]) then continueloop
			if $code = $NM_DBLCLK then
				if not $state["file_mode"] then return $GUI_RUNDEFMSG
				local $click = DllStructCreate($tagNMITEMACTIVATE, $message_data)
				$row = DllStructGetData($click, "Index")
				if $row < 0 or _GUICtrlListView_GetSelectedCount($state["list"]) <> 1 then return $GUI_RUNDEFMSG
				if not _GUICtrlListView_GetItemSelected($state["list"], $row) then return $GUI_RUNDEFMSG
				$state["open_line"] = Int(_GUICtrlListView_GetItemText($state["list"], $row, 0))
				$list_viewers[$key] = $state
				return $GUI_RUNDEFMSG
			endif
			if $code = $LVN_ITEMCHANGED then
				if not $state["file_mode"] or not $state["launch"] or $state["refreshing"] then return $GUI_RUNDEFMSG
				if GUICtrlRead($state["launch"]) <> $GUI_CHECKED then return $GUI_RUNDEFMSG
				local $changed = DllStructCreate($tagNMLISTVIEW, $message_data)
				if not BitAnd(DllStructGetData($changed, "NewState"), $LVIS_SELECTED) then return $GUI_RUNDEFMSG
				if BitAnd(DllStructGetData($changed, "OldState"), $LVIS_SELECTED) then return $GUI_RUNDEFMSG
				if _GUICtrlListView_GetSelectedCount($state["list"]) <> 1 then return $GUI_RUNDEFMSG
				$state["open_line"] = Int(_GUICtrlListView_GetItemText($state["list"], DllStructGetData($changed, "Item"), 0))
				$list_viewers[$key] = $state
				return $GUI_RUNDEFMSG
			endif
			local $flash = 0
			local $notify_on = false
			if MapExists($list_view_flashes, $key) then
				$flash = $list_view_flashes[$key]
				$notify_on = $flash["on"]
			endif
			if not $state["warning_line"] and not $notify_on then return $GUI_RUNDEFMSG
			local $draw = DllStructCreate($tagNMLVCUSTOMDRAW, $message_data)
			local $stage = DllStructGetData($draw, "dwDrawStage")
			if $stage = $CDDS_PREPAINT then return $CDRF_NOTIFYITEMDRAW
			if $stage <> $CDDS_ITEMPREPAINT and $stage <> BitOr($CDDS_ITEMPREPAINT, $CDDS_SUBITEM) then return $GUI_RUNDEFMSG
			$row = DllStructGetData($draw, "dwItemSpec")
			local $source_line = Int(_GUICtrlListView_GetItemText($state["list"], $row, 0))
			local $notify_row = false
			if $notify_on then $notify_row = $flash["full"] or MapExists($flash["lines"], String($source_line))
			if not $notify_row and $source_line <> $state["warning_line"] then return $GUI_RUNDEFMSG
			DllStructSetData($draw, "clrTextBk", _WinAPI_SwitchColor($warning_color))
			DllStructSetData($draw, "clrText", _WinAPI_GetSysColor($COLOR_WINDOWTEXT))
			DllStructSetData($draw, "uItemState", BitAnd(DllStructGetData($draw, "uItemState"), BitNot($CDIS_SELECTED)))
			if $stage = $CDDS_ITEMPREPAINT then return BitOr($CDRF_NEWFONT, $CDRF_NOTIFYSUBITEMDRAW)
			return $CDRF_NEWFONT
		next
		return $GUI_RUNDEFMSG
	endif
	local $notify_data = DllStructCreate($tagNMLISTVIEW, $message_data)
	local $column = DllStructGetData($notify_data, "SubItem")
	if $from = GUICtrlGetHandle($clip_slots_list) then
		if $clip_slots_list = 0 then return $GUI_RUNDEFMSG
		if $column < 0 or $column > $CLIP_SLOTS_COLUMN_COUNT-1 then return $GUI_RUNDEFMSG
		$clip_slots_sort_col = $column
		_GUICtrlListView_SimpleSort($clip_slots_list, $clip_slots_sort_sense, $column)
		return $GUI_RUNDEFMSG
	endif
	if $from = GUICtrlGetHandle($run_history_list) then
		if $run_history_list = 0 then return $GUI_RUNDEFMSG
		if $column < 0 or $column > $RUN_HISTORY_COLUMN_COUNT-1 then return $GUI_RUNDEFMSG
		$run_history_sort_col = $column
		_GUICtrlListView_SimpleSort($run_history_list, $run_history_sort_sense, $column)
		return $GUI_RUNDEFMSG
	endif
	for $key in MapKeys($list_viewers)
		$state = $list_viewers[$key]
		if $from <> GUICtrlGetHandle($state["list"]) then continueloop
		local $sense = $state["sort_sense"]
		if $column < 0 or $column >= UBound($sense) then return $GUI_RUNDEFMSG
		RefreshListViewer($state["window"], $column)
		return $GUI_RUNDEFMSG
	next
	return $GUI_RUNDEFMSG
endfunc






func ____________________________TXT_PROCESS()
endfunc


; Remembers the Explorer window from which KeyBind's UI was opened.
; Reads the foreground window and $explorer_source_window. Explorer replaces
; that handle; another application clears it. KeyBind windows and tray/menu
; windows retain it. Returns the remembered handle, or 0 when none exists.
; CheckStuff() calls this each pass; selection capture calls it too. An
; unchanged foreground handle skips the class and process queries.
func RememberExplorerWindow()
	local static $previous_window = 0
	local $window = WinGetHandle("[ACTIVE]")
	if not $window or $window = $previous_window then return $explorer_source_window
	$previous_window = $window
	local $class = _WinAPI_GetClassName($window)
	if $class = "CabinetWClass" or $class = "ExploreWClass" then
		$explorer_source_window = $window
	elseif WinGetProcess($window) <> @AutoItPID and $class <> "Shell_TrayWnd" and $class <> "Shell_SecondaryTrayWnd" and _
			$class <> "NotifyIconOverflowWindow" and $class <> "#32768" then
		$explorer_source_window = 0
	endif
	return $explorer_source_window
endfunc


; Obtains the visible folder view belonging to one Explorer browser object.
; Reads that ShellWindows object, its frame handle and the interface constants.
; Queries the active Shell view and checks its native visibility and root HWND
; so a hidden tab cannot supply a different selection. Returns its automation
; object, or false when the interface/view is unavailable or belongs elsewhere.
; GetExplorerSelection() calls this for browsers matching its chosen window.
func GetExplorerFolderView($browser, $window)
	local $service_id = _WinAPI_GUIDFromString($SID_EXPLORER_BROWSER)
	local $browser_id = _WinAPI_GUIDFromString($IID_EXPLORER_BROWSER)
	local $query = DllCall("shlwapi.dll", "long", "IUnknown_QueryService", "idispatch", $browser, "struct*", $service_id, "struct*", $browser_id, "ptr*", 0)
	if @error or not IsArray($query) then return false
	if $query[0] <> $S_OK or not $query[4] then return false
	local $shell_browser = ObjCreateInterface($query[4], $IID_EXPLORER_BROWSER, $TAG_EXPLORER_BROWSER)
	local $pointer = 0
	if not IsObj($shell_browser) then return false
	$pointer = 0
	if $shell_browser.QueryActiveShellView($pointer) <> $S_OK or not $pointer then return false
	local $view = ObjCreateInterface($pointer, $IID_EXPLORER_VIEW, $TAG_EXPLORER_VIEW)
	if not IsObj($view) then return false
	local $view_window = 0
	if $view.GetWindow($view_window) <> $S_OK or not $view_window then return false
	if _WinAPI_GetAncestor($view_window, $GA_ROOT) <> $window or not _WinAPI_IsWindowVisible($view_window) then return false
	local $dispatch_id = _WinAPI_GUIDFromString($IID_EXPLORER_DISPATCH)
	local $folder_view = 0
	if $view.GetItemObject($EXPLORER_BACKGROUND_OBJECT, DllStructGetPtr($dispatch_id), $folder_view) <> $S_OK then return false
	return $folder_view
endfunc


; Captures selected filesystem paths without sending keys or using clipboard.
; Default reads RememberExplorerWindow(); an explicit HWND reads that Explorer
; frame. Reads ShellWindows and $LF; preserves $com_error_info. Returns
; unquoted paths joined by $LF, without a final separator. No source or no
; selected filesystem items returns "" with @error 0. An unreadable view
; returns "" with
; @error $EXPLORER_SELECTION_READ_ERROR. Virtual Shell items are omitted. Tasks
; and tray-menu capture call this once; no background selection polling occurs.
func GetExplorerSelection($window=default)
	if $window = default then $window = RememberExplorerWindow()
	if not $window then return ""
	if not WinExists($window) then return SetError($EXPLORER_SELECTION_READ_ERROR, 0, "")
	local $parent_com_info = $com_error_info
	$com_error_info[0] = ""
	$com_error_info[1] = ""
	local $selection = "", $error = $EXPLORER_SELECTION_READ_ERROR
	do
		local $shell = ObjCreate("Shell.Application")
		if not IsObj($shell) then exitloop
		local $windows = $shell.Windows()
		if not IsObj($windows) then exitloop
		for $browser in $windows
			if HWnd($browser.HWND) <> $window then continueloop
			local $view = GetExplorerFolderView($browser, $window)
			if not IsObj($view) then continueloop
			local $items = $view.SelectedItems()
			if not IsObj($items) or $com_error_info[0] <> "" then exitloop
			for $item in $items
				if not $item.IsFileSystem then continueloop
				local $path = $item.Path
				if $com_error_info[0] <> "" then exitloop
				if $path = "" then continueloop
				if $selection <> "" then $selection &= $LF
				$selection &= $path
			next
			if $com_error_info[0] = "" then $error = 0
			exitloop
		next
	until true
	$com_error_info = $parent_com_info
	if $error then $selection = ""
	return SetError($error, 0, $selection)
endfunc


; Captures the tray script's selection before the menu changes foreground UI.
; Reads the remembered Explorer source, writes [path list, capture error]
; to $explorer_tray_context and returns true. The tray's secondary-down event
; calls this; MenuRunScript() passes the snapshot into the existing run queue.
func CaptureExplorerTraySelection()
	local $selection = GetExplorerSelection()
	local $context[2] = [$selection, @error]
	$explorer_tray_context = $context
	return true
endfunc


; Chooses the text source without treating captured paths as typed escapes.
; Reads a source name and user variables; @ExplorerSelection reads the
; current task's selection/error, @Selected captures text, @ClipBoard reads
; clipboard text. Writes explorer, selected, clipboard, variable or literal
; to write_back. Returns source text, including empty text; Explorer capture
; failure returns "" with its capture error. Other text expands @Tokens.
; Text commands and ForEach() call this; the Explorer source is read-only.
func ReadTextSource($target, byref $write_back)
	$write_back = "literal"
	if StringLower($target) = "@explorerselection" then
		$write_back = "explorer"
		return SetError($explorer_selection_error, 0, $explorer_selection)
	endif
	if StringLower($target) = "@selected" then
		$write_back = "selected"
		return GetSelectedText()
	endif
	if StringLower($target) = "@clipboard" then
		$write_back = "clipboard"
		return ClipGet()
	endif
	local $var_name = $target
	CLT($var_name, "@")
	if IsDeclared("var_" & $var_name) then
		$write_back = "variable"
		return Eval("var_" & $var_name)
	endif
	return DeTokenizeString($target)
endfunc




; Sorts lines from selection, clipboard or variable text without changing
; it. A missing target reads the clipboard pile. Returns the sorted text,
; or false when there is nothing to sort. Runs from DoActionStep(), beside
; ChangeCase().
func SortLines(byref $command)
	TrimCommandLine($command, true)
	debug("SortLines()   ------------------------------------------------->", @ScriptLineNumber, 3)
	local $target = $command
	if $target = "" then $target = "@ClipBoard"
	local $write_back = ""
	local $source = ReadTextSource($target, $write_back)
	if $source = "" then return SetError(1, 0, false)
	if $write_back = "literal" then return SetError(2, 0, false)
	local $lines = StringSplit(UnifyCRLF($source, @LF), @LF, $STR_ENTIRESPLIT)
	_ArraySort($lines, 0, 1)
	local $sorted = ""
	for $i = 1 to $lines[0]
		if $i > 1 then $sorted &= $LF
		$sorted &= $lines[$i]
	next
	return $sorted
endfunc




; Drops later duplicate lines, keeping first-seen order without sorting and
; without changing the source. Reads selection, clipboard or variable text,
; defaulting to the clipboard pile. Returns the deduped text, or false when
; there is nothing to read. Runs from DoActionStep(), beside SortLines().
func DeDupeLines(byref $command)
	TrimCommandLine($command, true)
	debug("DeDupeLines()   ----------------------------------------------->", @ScriptLineNumber, 3)
	local $target = $command
	if $target = "" then $target = "@ClipBoard"
	local $write_back = ""
	local $source = ReadTextSource($target, $write_back)
	if $source = "" then return SetError(1, 0, false)
	if $write_back = "literal" then return SetError(2, 0, false)
	local $lines = StringSplit(UnifyCRLF($source, @LF), @LF, $STR_ENTIRESPLIT)
	local $kept = ""
	local $seen[1] = [0]
	for $i = 1 to $lines[0]
		if InArray($seen, $lines[$i], 1) then continueloop
		local $known = $seen[0]+1
		redim $seen[$known+1]
		$seen[0] = $known
		$seen[$known] = $lines[$i]
		if $kept <> "" then $kept &= $LF
		$kept &= $lines[$i]
	next
	return $kept
endfunc




; Counts words from selection, clipboard, variable or literal text. A
; missing target reads the clipboard pile. Writes nothing back; the count
; lands in @ExitValue. Returns the count, or false when there is no text.
; Runs from DoActionStep(), beside SortLines().
func WordCount(byref $command)
	TrimCommandLine($command, true)
	debug("WordCount()   ------------------------------------------------->", @ScriptLineNumber, 3)
	local $target = $command
	if $target = "" then $target = "@ClipBoard"
	local $write_back = ""
	local $source = ReadTextSource($target, $write_back)
	if $source = "" then return SetError(1, 0, false)
	local $words = StringRegExp($source, "\S+", 3)
	if not IsArray($words) then return 0
	return UBound($words)
endfunc




; Translates a whole number into English words for any numeric result. A
; leading dash counts as negative ("Negative three"); minus zero reads as
; plain zero. Commands never nest, so this runs as its own chain step
; reading the previous @ExitValue. Returns the words, or false when the
; value is not a whole number. Runs from DoActionStep(), beside WordCount().
func Num2Words(byref $command)
	TrimCommandLine($command)
	debug("Num2Words()   ------------------------------------------------->", @ScriptLineNumber, 3)
	$command = StringStripWS($command, $STR_STRIP_ENDS)
	local $prefix = ""
	if StringLeft($command, 1) = "-" then
		$prefix = "Negative "
		$command = StringMid($command, 2)
	endif
	if not StringIsDigit($command) then return SetError(1, 0, false)
	if Int($command) = 0 then $prefix = ""
	return $prefix & BetweenCountWords(Int($command))
endfunc



; For Project Gutenberg, et al.
func SanitizePlainTextLineBreaks($input_text)

	local $processed_text = StringReplace($input_text, @CRLF, @LF)
	$processed_text = StringReplace($processed_text, @CR, @LF)

	; Protect paragraph breaks with CR, which normalization removed above.
	$processed_text = StringReplace($processed_text, @LF & @LF, @CR)
	$processed_text = StringReplace($processed_text, @LF, " ")
	$processed_text = StringReplace($processed_text, @CR, @LF)
	$processed_text = StringRegExpReplace($processed_text, "[ \t]{2,}", " ")

	return $processed_text
endfunc








func ___________________________________HISTORY()
endfunc


; Decides whether a task stays out of the run history. Reads the
; $RUN_HISTORY_EXCLUDE prefix list ($task) and returns true when the
; task starts with any listed prefix, false otherwise. Called for
; every top-level task, so keep the list short.
func IsRunHistoryExcluded($task)
	local $prefixes = StringSplit($RUN_HISTORY_EXCLUDE, "|", $STR_ENTIRESPLIT)
	for $i = 1 to $prefixes[0]
		if $prefixes[$i] = "" then continueloop
		if StringLeft($task, StringLen($prefixes[$i])) = $prefixes[$i] then return true
	next
	return false
endfunc



; Names the source behind the current task for the run history Type
; column. Reads $current_trigger, which every firing path sets before
; executing. Returns Wheel, Click, Startup, Countdown, Schedule,
; Window, Idle, IdleEnd, HotKey, Sentinel, Clipboard, System or Other.
; Memory tables first, ini sections last, so HotKeys cost no file reads.
func RunHistoryKind()
	local $trigger = $current_trigger
	if IsWheelTrigger($trigger) then return "Wheel"
	if IsClickTrigger($trigger) then return "Click"
	switch $trigger
		case "startup", "launch", "launchandquit"
			return "Startup"
	endswitch
	if StringLeft($trigger, 10) = "countdown_" then return "Countdown"
	if InArray($known_keys, $trigger) then return "HotKey"
	if InArray($preset_names, $trigger) then return "Schedule"
	if InArray2D($parsed_window_triggers, $trigger, 0) then return "Window"
	local $timed_row = InArray2D($timed_trigger_cache, $trigger, 0)
	if $timed_row then return $timed_trigger_cache[$timed_row][1]
	if InArray($sentinel_names, $trigger) then return "Sentinel"
	if InArray2D(KeyBindIniReadSection($ini_path, $CLIPBOARDTRIGGERS_SECTION), $trigger, 0) then return "Clipboard"
	if InArray2D(KeyBindIniReadSection($ini_path, $EVENTTRIGGERS_SECTION), $trigger, 0) then return "System"
	return "Other"
endfunc




; The persistent run history file inside KeyBind's temp folder. Takes no
; input, returns the full path. Runs whenever history is read or written.
func RunHistoryFile()
	return KeyBindTempDir() & "\Run History.log"
endfunc




; Makes one task a single tab-free file field: line breaks, tabs and old
; separators become Chr(31) so every entry stays on its own tabbed line.
; Takes the raw task, returns the escaped field. Runs from
; RecordRunHistory().
func RunHistoryEscape($task)
	$task = StringReplace($task, @CRLF, Chr(31))
	$task = StringReplace($task, @LF, Chr(31))
	$task = StringReplace($task, @TAB, Chr(31))
	return StringReplace($task, Chr(30), Chr(31))
endfunc




; Undoes RunHistoryEscape(). Takes one file line, returns the task with
; real line breaks back in. Runs from LoadRunHistory().
func RunHistoryUnescape($task)
	return StringReplace($task, Chr(31), @LF)
endfunc




; Starts the selected history scope with its newest 200 matching records.
; Reads show_entire_history, the session byte boundary and current filter.
; Returns the loaded count; ServiceRunHistory() continues searches that take
; over 25 ms. Called when the viewer opens or its scope or filter changes.
func LoadRunHistory()
	ClearRunHistoryMemory()
	$run_history_read_pos = FileGetSize(RunHistoryFile())
	$run_history_read_min = 0
	if $show_entire_history = $OFF then $run_history_read_min = $run_history_session_start
	$run_history_loading = true
	$run_history_batch_left = $RUN_HISTORY_BATCH
	return ReadRunHistoryBatch()
endfunc




; Releases loaded records and stops the pending backward file search.
; Takes no input, reads no globals, returns nothing. Resets all history
; arrays and reader state when the viewer closes or changes its scope.
func ClearRunHistoryMemory()
	redim $run_history[1]
	$run_history[0] = 0
	redim $run_history_time[1]
	$run_history_time[0] = 0
	redim $run_history_kind[1]
	$run_history_kind[0] = 0
	redim $run_history_repeats[1]
	$run_history_latest_seen = false
	$run_history_latest_task = ""
	$run_history_latest_kind = ""
	$run_history_previous_task = ""
	$run_history_previous_kind = ""
	$run_history_read_buffer = ""
	$run_history_skip_tail = true
	$run_history_read_pos = 0
	$run_history_read_min = 0
	$run_history_loading = false
	$run_history_batch_left = 0
endfunc




; Adds a matching record to the viewer without reallocating for every row.
; Takes task, time and source; prepend selects a live newest record instead
; of an older record. Reads the filter and arrays, returns false for a
; nonmatching task or true after storing or merging it. @extended is 1 for
; a merged repeat, 0 for a new row. Exact consecutive task/source matches
; increment the row count; filtered-out records also end repeat groups.
; Live repeats update the displayed time; older repeats retain the newest
; time. Reads and updates consecutive-record globals and repeat counts.
; Capacity grows by 200 records.
func AddRunHistoryMemory($task, $stamp, $kind, $prepend=false)
	local $previous_task = $run_history_previous_task
	local $previous_kind = $run_history_previous_kind
	local $repeat_index = $run_history[0]
	if $prepend then
		$previous_task = $run_history_latest_task
		$previous_kind = $run_history_latest_kind
		$repeat_index = 1
	else
		$run_history_previous_task = $task
		$run_history_previous_kind = $kind
	endif
	if $prepend or not $run_history_latest_seen then
		$run_history_latest_task = $task
		$run_history_latest_kind = $kind
		$run_history_latest_seen = true
	endif
	if $run_history_filter <> "" and not StringInStr($task, $run_history_filter) then return false
	if $run_history[0] and $previous_task == $task and $previous_kind == $kind then
		if $run_history[$repeat_index] == $task and $run_history_kind[$repeat_index] == $kind then
			$run_history_repeats[$repeat_index] += 1
			if $prepend then $run_history_time[$repeat_index] = $stamp
			return SetExtended(1, true)
		endif
	endif
	local $total = $run_history[0]+1
	if $total >= UBound($run_history) then
		local $capacity = UBound($run_history)+$RUN_HISTORY_BATCH
		redim $run_history[$capacity]
		redim $run_history_time[$capacity]
		redim $run_history_kind[$capacity]
		redim $run_history_repeats[$capacity]
	endif
	local $index = $total
	if $prepend then
		for $i = $total-1 to 1 step -1
			$run_history[$i+1] = $run_history[$i]
			$run_history_time[$i+1] = $run_history_time[$i]
			$run_history_kind[$i+1] = $run_history_kind[$i]
			$run_history_repeats[$i+1] = $run_history_repeats[$i]
		next
		$index = 1
	endif
	$run_history[0] = $total
	$run_history_time[0] = $total
	$run_history_kind[0] = $total
	$run_history[$index] = $task
	$run_history_time[$index] = $stamp
	$run_history_kind[$index] = $kind
	$run_history_repeats[$index] = 1
	return SetExtended(0, true)
endfunc


; Reads older matching events in bounded work periods so KeyBind can run.
; Reads the scope byte boundary, hex buffer, tail flag, filter and remaining
; batch count. Returns the number added this call, or zero if no records were
; added. @extended is true if a repeat changed an existing row. Keeps
; incomplete UTF-8 records as bytes across 64 KiB reads;
; ServiceRunHistory() resumes unfinished batches, including sparse filters.
; Ignores an unterminated final record; accepts tabs or Chr(30) between fields.
func ReadRunHistoryBatch()
	local $file = FileOpen(RunHistoryFile(), BitOr($FO_READ, $FO_BINARY))
	if $file = -1 then
		$run_history_loading = false
		return 0
	endif
	local $clock = TimerInit()
	local $added = 0, $merged = false
	while $run_history_batch_left > 0
		local $separator = StringInStr($run_history_read_buffer, "0A", $STR_NOCASESENSE, -1)
		while $separator and Mod($separator, 2) = 0
			$separator = StringInStr(StringLeft($run_history_read_buffer, $separator-1), "0A", $STR_NOCASESENSE, -1)
		wend
		local $line = ""
		if $separator then
			if not $run_history_skip_tail then $line = StringMid($run_history_read_buffer, $separator+2)
			$run_history_skip_tail = false
			$run_history_read_buffer = StringLeft($run_history_read_buffer, $separator-1)
		elseif $run_history_read_pos > $run_history_read_min then
			local $bytes = $run_history_read_pos-$run_history_read_min
			if $bytes > $RUN_HISTORY_READ_BYTES then $bytes = $RUN_HISTORY_READ_BYTES
			$run_history_read_pos -= $bytes
			FileSetPos($file, $run_history_read_pos, $FILE_BEGIN)
			local $chunk = FileRead($file, $bytes)
			if @error or BinaryLen($chunk) <> $bytes then exitloop
			$run_history_read_buffer = StringTrimLeft(String($chunk), 2) & $run_history_read_buffer
		else
			if not $run_history_skip_tail then $line = $run_history_read_buffer
			$run_history_skip_tail = false
			$run_history_read_buffer = ""
			$run_history_loading = false
		endif
		if $line <> "" then
			local $record = BinaryToString(Binary("0x" & $line), $SB_UTF8)
			local $parts = StringSplit($record, @TAB, $STR_ENTIRESPLIT)
			if StringInStr($record, Chr(30)) then $parts = StringSplit($record, Chr(30), $STR_ENTIRESPLIT)
			if $parts[0] >= $RUN_HISTORY_COLUMN_COUNT then
				if AddRunHistoryMemory(RunHistoryUnescape($parts[3]), $parts[1], $parts[2]) then
					if @extended then $merged = true
					$added += 1
					$run_history_batch_left -= 1
				endif
			endif
		endif
		if not $run_history_loading or TimerDiff($clock) >= $RUN_HISTORY_WORK_MS then exitloop
	wend
	FileClose($file)
	if $run_history_batch_left = 0 then $run_history_loading = false
	return SetExtended($merged, $added)
endfunc




; Limits retained history to max_history_file MiB by removing oldest runs.
; Reads the file and byte limit, returns false for no trim or an I/O failure,
; true after a successful rewrite. Retains complete UTF-8 records up to 90%
; of the limit to avoid rewriting on each append. Adjusts session and reader
; byte positions; displayed rows stay until the window closes, the filter
; changes or the history scope toggles.
func TrimRunHistoryFile()
	local $size = FileGetSize(RunHistoryFile())
	local $limit = Int($max_history_file*$RUN_HISTORY_MIB)
	if $size <= $limit then return false
	local $file = FileOpen(RunHistoryFile(), BitOr($FO_READ, $FO_BINARY))
	if $file = -1 then return false
	local $removed = $size-Int($limit*$RUN_HISTORY_KEEP_FRACTION)
	FileSetPos($file, $removed, $FILE_BEGIN)
	local $data = FileRead($file)
	local $read_error = @error
	FileClose($file)
	if $read_error then return false
	local $hex = StringTrimLeft(String($data), 2)
	local $separator = StringInStr($hex, "0A")
	while $separator and Mod($separator, 2) = 0
		$separator = StringInStr($hex, "0A", $STR_NOCASESENSE, 1, $separator+1)
	wend
	if $separator then
		$removed += ($separator+1)/2
		$data = BinaryMid($data, ($separator+1)/2+1)
	else
		$removed = $size
		$data = Binary("")
	endif
	$file = FileOpen(RunHistoryFile(), BitOr($FO_OVERWRITE, $FO_BINARY))
	if $file = -1 then return false
	local $written = FileWrite($file, $data)
	FileClose($file)
	if not $written then return false
	$run_history_session_start -= $removed
	if $run_history_session_start < 0 then $run_history_session_start = 0
	; $removed includes the LF after the discarded record, so the adjusted
	; buffer starts at a complete record without skipping another line.
	if $removed > $run_history_read_pos then $run_history_read_buffer = StringTrimLeft($run_history_read_buffer, ($removed-$run_history_read_pos)*2)
	$run_history_read_pos -= $removed
	if $run_history_read_pos < 0 then $run_history_read_pos = 0
	$run_history_read_min -= $removed
	if $run_history_read_min < 0 then $run_history_read_min = 0
	return true
endfunc




; Sets the persistent history size limit in MiB and trims older records.
; Takes a numeric setting at least RUN_HISTORY_MIN_MIB MiB and updates
; max_history_file via SetSystemNumber(). Returns true on success or false
; for invalid input.
; Called by KeyBind(max_history_file|value); fractional MiB are permitted.
func SetMaxHistoryFile($value)
	if not SetSystemNumber($value, $max_history_file, "max_history_file", "Max history file", $RUN_HISTORY_MIN_MIB, -1, 1, "MiB") then return false
	TrimRunHistoryFile()
	return true
endfunc



; Persists each eligible top-level task and displays matching live events.
; Takes the task; reads the exclusion list, size limit and open viewer state.
; Server tasks never record, including their Wait() continuations, which
; retain the server trigger. Returns true after writing the UTF-8 record or
; false for a server, excluded or empty task, or I/O failure. DoAction()
; calls once per top-level task. The file survives launches, and only
; exceeding the byte limit removes old complete records.
func RecordRunHistory($task)
	$task = StringStripWS($task, $STR_STRIP_ENDS)
	if $task = "" then return false
	if StringRegExp($current_trigger, "^(" & $SERVER_OPTIONS_TRIGGER_PREFIX & "|Server_)\d+$") then return false
	if IsRunHistoryExcluded($task) then return false
	local $stamp = @HOUR & ":" & @MIN & ":" & @SEC
	local $kind = RunHistoryKind()
	local $file = FileOpen(RunHistoryFile(), BitOr($FO_APPEND, $FO_UTF8_NOBOM))
	if $file = -1 then return false
	local $written = FileWrite($file, $stamp & @TAB & $kind & @TAB & RunHistoryEscape($task) & @LF)
	FileClose($file)
	if not $written then return false
	TrimRunHistoryFile()
	if $GUI_run_history then
		if AddRunHistoryMemory($task, $stamp, $kind, true) then
			if @extended then
				RefreshRunHistoryList($run_history_list, $run_history_filter, 1, true, true)
			else
				RefreshRunHistoryList($run_history_list, $run_history_filter, 1, true)
			endif
			FitListColumnsToWidth($run_history_list, 2, $GUI_run_history)
		endif
	endif
	return true
endfunc



; Open the modeless Run History viewer without growing its saved dimensions.
; Takes no parameters; reads saved outer geometry, history_on_top and
; show_entire_history. Returns true after opening or focusing the viewer, false
; with @error 1 for window creation or @error 2 for filter/list creation
; failure. Restores saved outer dimensions before measuring the client area for
; controls, using the existing SnapWindowToMin() helper. Loads the newest
; matching batch; ServiceRunHistory() loads older records on scroll. Closing
; saves outer geometry and releases loaded history. History() and the tray menu
; call this.
func ShowRunHistory()
	debug("ShowRunHistory()   --------------------------------------------->", @ScriptLineNumber, 3)
	if $GUI_run_history and WinExists($GUI_run_history) then
		WinActivate($GUI_run_history)
		return true
	endif
	local $title = "Run History"
	local $spot = DialogRecallPos($title, $ini_path, $my_name)
	local const $MIN_WIDTH = 500
	local const $MIN_HEIGHT = 180
	local $win_w = $MIN_WIDTH
	local $win_h = $MIN_HEIGHT
	local $ex_style = 0
	if $history_on_top = $ON then $ex_style = $WS_EX_TOPMOST
	local $dialog = GUICreate($title, $win_w, $win_h, $spot[0], $spot[1], BitOr($WS_CAPTION, $WS_POPUP, $WS_SYSMENU, $WS_SIZEBOX), $ex_style)
	debug("ShowRunHistory() dialog created: =>" & $dialog & "<=, error=" & @error, @ScriptLineNumber, 4)
	if not $dialog then return SetError(1, 0, false)
	local $window_size = WinGetPos($dialog)
	if $spot[2] > $window_size[2] then $window_size[2] = $spot[2]
	if $spot[3] > $window_size[3] then $window_size[3] = $spot[3]
	WinMove($dialog, "", default, default, $window_size[2], $window_size[3])
	local $client_size = SnapWindowToMin($dialog, $MIN_WIDTH, $MIN_HEIGHT)
	$win_w = $client_size[0]
	$win_h = $client_size[1]
	local $coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $input_w = $win_w-14
	local $list_h = $win_h-74
	local $button_y = $win_h-32
	local $input_filter = GUICtrlCreateInput("", 7, 7, $input_w, 21)
	if not $input_filter then
		GUIDelete($dialog)
		AutoItSetOption("GUICoordMode", $coord_mode)
		return SetError(2, 0, false)
	endif
	GUICtrlSetTip($input_filter, "Type here to filter the results.")
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKTOP, $GUI_DOCKRIGHT, $GUI_DOCKSIZE))
	local $list_view = GUICtrlCreateListView("Time" & Chr(30) & "Type" & Chr(30) & "Task", 7, 35, $input_w, $list_h, BitOr($LVS_REPORT, $LVS_SHOWSELALWAYS, $LVS_SINGLESEL))
	if not $list_view then
		GUIDelete($dialog)
		AutoItSetOption("GUICoordMode", $coord_mode)
		return SetError(3, 0, false)
	endif
	GUICtrlSetTip($list_view, "Click a column header to sort loaded events. Scroll down to load older events.")
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKTOP, $GUI_DOCKRIGHT, $GUI_DOCKBOTTOM))
	$GUI_run_history = $dialog
	$run_history_list = $list_view
	$run_history_filter_input = $input_filter
	$run_history_filter = ""
	LoadRunHistory()
	RefreshRunHistoryList($list_view, "")
	_GUICtrlListView_SetColumnWidth($list_view, 0, $LVSCW_AUTOSIZE)
	_GUICtrlListView_SetColumnWidth($list_view, 1, $LVSCW_AUTOSIZE)
	FitListColumnsToWidth($list_view, 2, $dialog)
	local $button_close = GUICtrlCreateButton("Close", $win_w-49, $button_y, 42, 25, $BS_DEFPUSHBUTTON)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKRIGHT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	GUICtrlSetTip($button_close, "Close the run history.")
	$run_history_ontop = GUICtrlCreateCheckbox("On Top", 7, $button_y, 70, 25)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	GUICtrlSetTip(-1, "Keep the run history above other windows.")
	if $history_on_top = $ON then GUICtrlSetState($run_history_ontop, $GUI_CHECKED)
	$run_history_entire = GUICtrlCreateCheckbox("Show entire history", 80, $button_y, 145, 25)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	GUICtrlSetTip(-1, "Include retained events from previous KeyBind sessions.")
	if $show_entire_history = $ON then GUICtrlSetState($run_history_entire, $GUI_CHECKED)
	GUICtrlSetOnEvent($run_history_entire, "ToggleRunHistoryEntire")
	AutoItSetOption("GUICoordMode", $coord_mode)
	local $accelerators[2][2] = [["{ESC}", $button_close], ["{ENTER}", $button_close]]
	GUISetAccelerators($accelerators, $dialog)
	GUISetOnEvent($GUI_EVENT_CLOSE, "CloseRunHistory", $dialog)
	GUISetOnEvent($GUI_EVENT_RESIZED, "RunHistoryResized", $dialog)
	GUICtrlSetOnEvent($button_close, "CloseRunHistory")
	GUICtrlSetOnEvent($run_history_ontop, "ToggleRunHistoryOnTop")
	RegisterNotify(GUICtrlGetHandle($list_view), "ViewerListNotify")
	AutoItSetOption("GUICoordMode", $coord_mode)
	SetViewerHookHold(true)
	GUISetState(@SW_SHOW, $dialog)
	debug("ShowRunHistory() dialog shown", @ScriptLineNumber, 4)
	return true
endfunc



; Opens the run history viewer under its everyday name. Takes no input
; and returns what ShowRunHistory() gives. Runs from History() tasks.
;
func History()
	return ShowRunHistory()
endfunc



; Closes the modeless run history viewer, remembering its spot and
; size and dropping every loaded entry from memory. Takes no input,
; returns false when nothing was open. Runs from
; the viewer Close button and window close, and from
; ServiceRunHistory() when the window is gone.
func CloseRunHistory()
	if not $GUI_run_history then return false
	DialogSavePos("Run History", WinGetPos($GUI_run_history), $ini_path, $my_name)
	UnregisterNotify(GUICtrlGetHandle($run_history_list))
	GUIDelete($GUI_run_history)
	SetViewerHookHold(false)
	$GUI_run_history = 0
	$run_history_list = 0
	$run_history_filter_input = 0
	$run_history_ontop = 0
	$run_history_entire = 0
	ClearRunHistoryMemory()
	debug("CloseRunHistory() dialog closed", @ScriptLineNumber, 4)
	return true
endfunc



; Applies the Run History On Top checkbox to its window and preference.
; Reads GUI_run_history and run_history_ontop; assigns history_on_top.
; Saves to ini_path/my_name unless save_pref is false. Returns false when
; closed, true after applying the checkbox. The viewer event saves;
; KeyBind() passes false because its validated preference is already saved.
func ToggleRunHistoryOnTop($save_pref=true)
	if not $GUI_run_history then return false
	if GUICtrlRead($run_history_ontop) = $GUI_CHECKED then
		$history_on_top = $ON
	else
		$history_on_top = $OFF
	endif
	WinSetOnTop($GUI_run_history, "", A2RBool($history_on_top))
	if $save_pref then IniWriteCheckBoxValue($ini_path, $my_name, "history_on_top", $history_on_top)
	return true
endfunc



; Selects whether Run History includes events from previous launches.
; Reads GUI_run_history, run_history_entire and run_history_filter; assigns
; show_entire_history and reloads its newest records with the current filter.
; Saves to ini_path/my_name unless save_pref is false. Returns false when
; closed, true after loading and fitting the list. The checkbox event saves;
; KeyBind() passes false because its validated preference is already saved.
func ToggleRunHistoryEntire($save_pref=true)
	if not $GUI_run_history then return false
	$show_entire_history = $OFF
	if GUICtrlRead($run_history_entire) = $GUI_CHECKED then $show_entire_history = $ON
	if $save_pref then IniWriteCheckBoxValue($ini_path, $my_name, "show_entire_history", $show_entire_history)
	LoadRunHistory()
	RefreshRunHistoryList($run_history_list, $run_history_filter)
	FitListColumnsToWidth($run_history_list, 2, $GUI_run_history)
	return true
endfunc


; Keeps the modeless run history viewer above its minimum size with
; the Task column fitted. Takes no input, returns false when closed.
; Runs on viewer resize.
func RunHistoryResized()
	if not $GUI_run_history then return false
	return ResizeViewerList($GUI_run_history, $run_history_list, 2)
endfunc



; Load older Run History records without resetting the reading position. Reads
; viewer controls, reader state and loaded count. Returns false when closed or
; idle, true after servicing a batch or changed filter. Filter changes rebuild
; from newest records. Older batches append new rows and update an existing
; boundary repeat in place, preserving viewport and selection. CheckStuff()
; calls while open; each reader call works for at most 25 ms apart from an
; individual record operation. Sorting covers loaded rows.
func ServiceRunHistory()
	if not $GUI_run_history then return false
	if not WinExists($GUI_run_history) then return CloseRunHistory()
	local $filter = GUICtrlRead($run_history_filter_input)
	if $filter <> $run_history_filter then
		$run_history_filter = $filter
		LoadRunHistory()
		RefreshRunHistoryList($run_history_list, $filter)
		FitListColumnsToWidth($run_history_list, 2, $GUI_run_history)
		return true
	endif
	local $count = $run_history[0]
	if not $run_history_loading then
		if $run_history_read_pos <= $run_history_read_min and $run_history_read_buffer = "" then return false
		local $bottom = _GUICtrlListView_GetTopIndex($run_history_list)+_GUICtrlListView_GetCounterPage($run_history_list)
		if $bottom < $count-$RUN_HISTORY_SCROLL_MARGIN then return false
		$run_history_batch_left = $RUN_HISTORY_BATCH
		$run_history_loading = true
	endif
	if ReadRunHistoryBatch() then
		if @extended then
			RefreshRunHistoryList($run_history_list, $filter, $count, false, true)
		else
			RefreshRunHistoryList($run_history_list, $filter, $count+1)
		endif
		FitListColumnsToWidth($run_history_list, 2, $GUI_run_history)
	endif
	return true
endfunc



; Update Run History rows without losing the record being read. Takes the
; ListView, an already applied filter, first model index, prepend flag and
; update_first flag; reads history arrays and sorting. Returns no value. Zero
; first rebuilds after opening or a filter/scope change. Positive indexes append
; new rows; update_first updates the existing first row before appending.
; Prepend limits the operation to one live row, shifting existing model indexes
; only for a new record. Item parameters associate rows with model indexes
; across sorting. Incremental updates preserve the top visible record and its
; vertical offset when scrolled down; selection remains on existing rows. The
; top of the list follows new live entries. ServiceRunHistory() and
; RecordRunHistory() call this.
func RefreshRunHistoryList($list_view, $filter="", $first=0, $prepend=false, $update_first=false)
	#forceref $filter
	local $top = _GUICtrlListView_GetTopIndex($list_view)
	local $anchor = 0, $anchor_y = 0
	if $first > 0 and $top > 0 then
		local $top_rect = _GUICtrlListView_GetItemRect($list_view, $top)
		if IsArray($top_rect) then
			$anchor = _GUICtrlListView_GetItemParam($list_view, $top)
			$anchor_y = $top_rect[1]
		endif
	endif
	_GUICtrlListView_BeginUpdate($list_view)
	if $first = 0 then
		_GUICtrlListView_DeleteAllItems($list_view)
		$first = 1
	elseif $prepend and not $update_first then
		for $existing_row = 0 to _GUICtrlListView_GetItemCount($list_view)-1
			_GUICtrlListView_SetItemParam($list_view, $existing_row, _GUICtrlListView_GetItemParam($list_view, $existing_row)+1)
		next
		if $anchor then $anchor += 1
	endif
	local $last = $run_history[0]
	if $prepend then $last = $first
	for $i = $first to $last
		local $preview = StringSplit(StringReplace($run_history[$i], @CRLF, @LF), @LF, $STR_ENTIRESPLIT)
		local $text = StringReplace(StringReplace($preview[1], @CR, ""), @TAB, " ")
		if StringLen($text) > 100 then $text = StringLeft($text, 100) & "..."
		if $run_history_repeats[$i] > 1 then $text = "[x" & $run_history_repeats[$i] & "] " & $text
		local $row = -1
		if $update_first and $i = $first then $row = _GUICtrlListView_FindParam($list_view, $i)
		if $row < 0 then
			$row = _GUICtrlListView_GetItemCount($list_view)
			if $prepend then $row = 0
			$row = _GUICtrlListView_InsertItem($list_view, $run_history_time[$i], $row)
		else
			_GUICtrlListView_SetItemText($list_view, $row, $run_history_time[$i])
		endif
		_GUICtrlListView_SetItemParam($list_view, $row, $i)
		_GUICtrlListView_SetItemText($list_view, $row, $run_history_kind[$i], 1)
		_GUICtrlListView_SetItemText($list_view, $row, $text, 2)
	next
	if $run_history_sort_col >= 0 then
		$run_history_sort_sense[$run_history_sort_col] = not $run_history_sort_sense[$run_history_sort_col]
		_GUICtrlListView_SimpleSort($list_view, $run_history_sort_sense, $run_history_sort_col, false)
		$run_history_sort_sense[$run_history_sort_col] = not $run_history_sort_sense[$run_history_sort_col]
	endif
	_GUICtrlListView_EndUpdate($list_view)
	if $anchor then
		local $anchor_row = _GUICtrlListView_FindParam($list_view, $anchor)
		local $anchor_rect = _GUICtrlListView_GetItemRect($list_view, $anchor_row)
		if IsArray($anchor_rect) then _GUICtrlListView_Scroll($list_view, 0, $anchor_rect[1]-$anchor_y)
	endif
endfunc








func ________________________________USER_VARS()
endfunc



; Expand the counter where each command runs,
; so a command sequence sees every change in order.
func ExpandCountTokens($command)
	local $matches
	$command = StringStripWS($command, $STR_STRIP_ENDS)
	local $completion = ""
	if StringLeft($command, 10) = "CountDown(" or StringLeft($command, 8) = "ForEach(" then
		local $separator = StringInStr($command, "|")
		if $separator then
			$completion = StringMid($command, $separator)
			$command = StringLeft($command, $separator-1)
		endif
	endif

	while true
		$matches = StringRegExp($command, "(?i)(?<!\\)@Count[+-]?(?!\w)", $STR_REGEXPARRAYMATCH)
		if not IsArray($matches) then exitloop

		switch StringRight($matches[0], 1)
			case "+"
				$count_value += 1

			case "-"
				$count_value -= 1
		endswitch

		$command = StringReplace($command, $matches[0], $count_value, 1)
	wend

	return $command & $completion
endfunc



; A leading sign changes the current value; an unsigned integer or user token sets it.
func Count(byref $command)
	TrimCommandLine($command, true)
	local $value = StringStripWS($command, $STR_STRIP_ENDS)

	if StringRegExp($value, "^[+-][0-9]+$") then
		$count_value += Number($value)
		return $count_value
	endif

	$value = DeTokenizeString(ExpandCountTokens($value))
	$value = StringStripWS($value, $STR_STRIP_ENDS)
	if not StringRegExp($value, "^[+-]?[0-9]+$") then return SetError(1, 0, false)
	$count_value = Number($value)
	return $count_value
endfunc




; See also FileReadData()
;
; Present a user input box and save the answer to a variable named by the user
;
;	Input(title|prompt|varname)
;
;	Input(Name This File!|Please provide a valid name for this file|filename)
;
;	example.
;	^!+b=Input(Say Something!|Please enter some text to be spoken|spokentext)**Speak(@spokentext|100|Hazel)
;
func DoUserInput(byref $some_command)

	TrimCommandLine($some_command)	; title|prompt|varname

	debug("DoUserInput()   ----------------------------------------------->", @ScriptLineNumber, 3)

	local $input_parts = StringSplit($some_command, "|")
	if not IsArray($input_parts) or $input_parts[0] <> 3 then return false

	;	$input_parts[0]	= 3
	;	$input_parts[1]	= title
	;	$input_parts[2]	= prompt
	;	$input_parts[3]	= variable name
	AssignUserVar($input_parts[3], "", true, true)
	if @error then return SetError(@error, 0, false)

	; $input_parts[1] = DeUserTokenizeString($input_parts[1])
	; $input_parts[2] = DeUserTokenizeString($input_parts[2])

	local $prompt = StringReplace($input_parts[2], "\n", @CRLF)
	local $returned_value = CorzFancyInputBox($input_parts[1], $prompt, $previous_input)
	debug("$returned_value: =>" & $returned_value & "<=", @ScriptLineNumber, 3)

	if $returned_value then
		$previous_input = $returned_value
	endif

	; Assign a user variable.
	return AssignUserVar($input_parts[3], $returned_value)
endfunc




; Directly assign a value to a user variable.
;
func AssignVar(byref $command)

	TrimCommandLine($command, true)	; varname|value

	debug("AssignVar()   ------------------------------------------------->", @ScriptLineNumber, 3)

	local $var_parts = StringSplit($command, "|")
	if $var_parts[0] < 2 then return SetError(17, 0, false)

	CLT($var_parts[1], "@")

	; Destroy a variable.
	if $var_parts[0] = 1 then
		debug("Destroying USER Variable: =>" & "var_" & $var_parts[1] & "<=", @ScriptLineNumber, 2)
		Assign( "var_" & $var_parts[1], "", 2)
		ArrayRemove2D($known_user_tokens, $var_parts[1], 0)
	endif

	; Non-text data will come back blank - this is okay.
	; Better than not assigning the variable and getting "@foobar" in the result.

	local $value = $var_parts[2]

	; Allow saving of literal @Macros.
	$value = StringReplace($value, "\@", Chr(16))
	$value = DeTokenizeString($value)
	$value = StringReplace($value, Chr(16), "@")

	; Non-text clipboard comes back blank: say so instead of staying silent.
	if $value = "" and StringInStr($var_parts[2], "@ClipBoard", 0) and ClipGet() = "" then _
		DisplayTooltipMessage("Invalid ClipBoard Data" & $MSG_LF & "@" & $var_parts[1] & " is EMPTY", 2000, $TIP_TITLE)

	return AssignUserVar($var_parts[1], $value)
endfunc




; Conditional If/IfNot.
;
; If there's only one condition, it's a simple boolean (something that will
; evaluate to true).
;
;	If(@ClipBoard)**Speak(There's something in the ClipBoard!|100|1|George)
;
; You can enter a file path as your one condition. In which case ConditionalIF()
; checks if the file exists and uses that as your condition, so If(C:\real.file)
; would return true (the remaining commands will be processed) and
; If(C:\not a real.file) would return false (remaining commands are discarded).
; IfNot() returns the opposite results, i.e true if the file does not exist.
;
; If there are two conditions, ensure they match (If) or don't match (IfNot).
;
;	If(@ClipBoard|George)**Speak(it's George!)
;
; If the condition is true, continue with the queue.
; If it's false, discard the queue.
;
func ConditionalIF(byref $conditions, $not=false)

	TrimCommandLine($conditions)

	debug("ConditionalIF()   --------------------------------------------->", @ScriptLineNumber, 3)

	$conditions = StringSplit($conditions, "|")
	if not $conditions[0] then return false
	debugPrintArray($conditions, "$conditions:", @ScriptLineNumber, 3)

	debug("$conditions[1]: =>" & $conditions[1] & "<=", @ScriptLineNumber, 2)

	; If it's a file path - check it exists and use that to determine return bool.
	if (StringLeft($conditions[1], 2) = "\\") or StringMid($conditions[1], 2, 1) = ":" then
		$conditions[1] = FileExists($conditions[1])
	endif

	; A lone 0 reads as false, like empty. Two-part comparisons still
	; match it exactly, and IfNot() paths keep working untouched.
	if $conditions[0] = 1 and $conditions[1] = "0" then $conditions[1] = ""

	local $match = true

	if $conditions[0] > 1 then
		$match = $conditions[2]
	endif

	debug("Looking to match with: =>" & $match & "<=", @ScriptLineNumber, 2)

	if ($not and $conditions[1] <> $match) or (not $not and $conditions[1] = $match) then
		debug("MATCH! Returning TRUE: =>", @ScriptLineNumber, 3)
		return true
	endif

	debug("NO MATCH! Returning FALSE: =>", @ScriptLineNumber, 3)
	return false
endfunc




; @ExitValue always exists, starting (and resetting) empty. Empty is the
; only value If() guards read as false, so this is what "false" means here,
; and the token is never passed through verbatim.
;
func ResetExitValue()
	local $exit_row[2] = ["ExitValue", ""]
	ArrayAdd2D($known_user_tokens, $exit_row, true, true)	; 2,3 = unique, replace
	Assign("var_ExitValue", "", 2) ; flag = 2: Force Global Variable
endfunc


; Keep saved text on one INI line without losing line breaks or literal
; backslashes. The value and maximum encoded length are inputs; the encoded
; value is returned, or "" with @error = 1 if it exceeds the limit. Variable
; and box save paths use this without changing the displayed or runtime value.
func IniLineValue($value, $max_size)
	$value = StringReplace($value, "\", "\\")
	$value = StringReplace($value, @CR, "\r")
	$value = StringReplace($value, @LF, "\n")
	if StringLen($value) > $max_size then return SetError(1, 0, "")
	return $value
endfunc


; Restore line breaks and literal backslashes from saved INI text.
; The encoded value is the input; the exact original text is returned.
; Variable loads and InfoBox(open) use this.
func IniLineDecoded($value)
	local $decoded = ""
	local $i = 1
	while $i <= StringLen($value)
		local $char = StringMid($value, $i, 1)
		if $char = "\" and $i < StringLen($value) then
			local $next = StringMid($value, $i+1, 1)
			switch $next
				case "n"
					$decoded &= @LF
				case "r"
					$decoded &= @CR
				case "\"
					$decoded &= "\"
				case else
					$decoded &= $char & $next
			endswitch
			$i += 2
		else
			$decoded &= $char
			$i += 1
		endif
	wend
	return $decoded
endfunc



; Load/Save/Delete User Variables from/to/from the ini file.
;
func LoadSaveUserVars($user_var, $command)

	if $user_var then
		TrimCommandLine($user_var, true)
		CLT($user_var, "@")
	endif

	debug("LoadSaveUserVars()   ------------------------------------------>", @ScriptLineNumber, 3)
	debugPrintArray($known_user_tokens, "$known_user_tokens:", @ScriptLineNumber, 3)

	debug("$user_var: =>" & $user_var & "<=", @ScriptLineNumber, 2)

	if $user_var and InArray($reserved_macros, $user_var) then return SetError(-1, 0, "That, Macro Is Reserved!")
	local $max_size = $VAR_SAVE_DEFAULT_MAX_SIZE
	if $command = "Save" or $command = "SaveAll" then
		$max_size = Int(KeyBindIniRead($ini_path, $my_name, "var_save_max_size", $VAR_SAVE_DEFAULT_MAX_SIZE))
		if $max_size < 1 then $max_size = $VAR_SAVE_DEFAULT_MAX_SIZE
	endif

	switch $command

		case "Load"
			local $user_section = KeyBindIniReadSection($ini_path, $USER_TOKENS_SECTION)
			if IsArray($user_section) then
				for $load_index = 1 to $user_section[0][0]
					if $user_section[$load_index][0] = $user_var then
						AssignTextVar($user_var, IniLineDecoded($user_section[$load_index][1]))
						exitloop
					endif
				next
			endif

		case "LoadAll"
			local $get_user_tokens = KeyBindIniReadSection($ini_path, $USER_TOKENS_SECTION)

			if not @Error and IsArray($get_user_tokens) then
				for $i = 1 to $get_user_tokens[0][0]
					if InArray($reserved_macros, $get_user_tokens[$i][0]) then continueloop
					AssignTextVar($get_user_tokens[$i][0], IniLineDecoded($get_user_tokens[$i][1]))
				next
			endif

		case "Save"
			if InArray2D($known_user_tokens, $user_var, 0) and IsDeclared ("var_" & $user_var) then
				local $value = IniLineValue(Eval("var_" & $user_var), $max_size)
				if @error then debug("VarSave() cleared a value exceeding var_save_max_size: " & $user_var, @ScriptLineNumber, 1)
				IniWrite($ini_path, $USER_TOKENS_SECTION, $user_var, $value)
			endif

		case "SaveAll"
			local $saved_tokens = $known_user_tokens
			for $i = 1 to $saved_tokens[0][0]
				$saved_tokens[$i][1] = IniLineValue($saved_tokens[$i][1], $max_size)
				if @error then debug("VarsSaveAll() cleared a value exceeding var_save_max_size: " & $saved_tokens[$i][0], @ScriptLineNumber, 1)
			next
			IniWriteSection($ini_path, $USER_TOKENS_SECTION, $saved_tokens)

		case "VarDelete"
			IniDelete($ini_path, $USER_TOKENS_SECTION, $user_var)
			Assign("var_" & $user_var, "", 2)
			ArrayRemove2D($known_user_tokens, $user_var, 0)

		case "DeleteAll"
			IniDelete($ini_path, $USER_TOKENS_SECTION)

			for $token_index = 1 to $known_user_tokens[0][0]
				Assign("var_" & $known_user_tokens[$token_index][0], "", 2)
			next

			redim $known_user_tokens[1][2]
			$known_user_tokens[0][0] = 0
			ResetExitValue()

	endswitch

	debugPrintArray($known_user_tokens, "$known_user_tokens:", @ScriptLineNumber, 3)
	return true
endfunc




; Rejects invalid user-variable names before storing or validating data.
; Reads a name with optional leading @ characters, data, literal-text mode,
; validation-only mode and $reserved_macros. A name must start with an ASCII
; letter or underscore and continue with letters, digits or underscores.
; Invalid names return false with $USER_VAR_ERROR_NAME; reserved names return
; "That, Macro Is Reserved!" with @error -1. Validation-only returns true
; for valid names without changing data or $known_user_tokens. Assignment
; mode updates the token table and global var_<name>, returning native
; Assign()'s 1 on success or 0 on failure with its error flags. Arithmetic
; text is evaluated unless literal-text mode is true; digits stay literal.
; Assignment commands and AssignTextVar() store here; Define() and HTTP
; parameter parsing use validation-only mode before requesting data.
func AssignUserVar($var, $data="", $literal=false, $validate_only=false)

	debug("AssignUserVar()   --------------------------------------------->", @ScriptLineNumber, 3)

	CLT($var, "@")
	if not StringRegExp($var, "^[A-Za-z_][A-Za-z0-9_]*$") then return SetError($USER_VAR_ERROR_NAME, 0, false)
	if InArray($reserved_macros, $var) then return SetError(-1, 0, "That, Macro Is Reserved!")
	if $validate_only then return true

	; Arithmetic calculates; all-digits text (zips and the like) stays literal.
	if not $literal and StringRegExp($data, "[+*/()-]") and StringRegExp($data, "^[0-9\s+*/().-]+$") then
		local $calculated = Execute($data)
		if not @error and (StringIsInt($calculated) or StringIsFloat($calculated)) then $data = $calculated
	endif

	local $token_row[2] = [$var, $data]
	ArrayAdd2D($known_user_tokens, $token_row, true, true)
	debugPrintArray($known_user_tokens, "$known_user_tokens:", @ScriptLineNumber, 3)

	debug("ASSIGN: =>" & $data & " to variable: " & "var_" & $var & "<=", @ScriptLineNumber, 2)
	return Assign("var_" & $var, $data, 2) ; flag = 2: Force Global Variable
endfunc




; Simple display of all current User Vriables.
;
func VarsDisplay()

	debug("VarsDisplay()   ------------------------------------------->", @ScriptLineNumber, 3)
	local $display_str = ""

	for $i = 1 to $known_user_tokens[0][0]
		local $key = $known_user_tokens[$i][0]
		if StringLen($key) < 16 then $key &= StringRepeat(" ", 16-StringLen($key))
		$display_str &= "@" & $key & "	=>	" & $known_user_tokens[$i][1] & $LOG_LF & $LOG_LF
	next

	return DisplayText($display_str, "User-Defined Variables..", 350, 220, $ini_path, $app_name, $HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG)
endfunc







func _______________________________HTTP_FUNCS()
endfunc




; Download a URL to a supplied destination, or prompt for an HTML filename based
; on the downloaded document's title when no destination is supplied.
;
; Download(https://example.com)
; Download(https://example.com|@DesktopDir\example.html)
;
func Download(byref $command)

	TrimCommandLine($command, true)

	debug("Download()   -------------------------------------------------->", @ScriptLineNumber, 3)

	local $parameters = StringSplit($command, "|", $STR_ENTIRESPLIT)
	if $parameters[0] > 2 or not $parameters[1] then return SetError($DOWNLOAD_ERROR_PARAMETERS, 0, false)
	debugPrintArray($parameters, "$parameters:", @ScriptLineNumber, 3)

	local $url = DeTokenizeString($parameters[1])
	local $destination = ""
	local $inet_error
	if $parameters[0] = 2 then $destination = DeTokenizeString(FixPathSlashes($parameters[2]))

	if $destination then
		MakeTheParents($destination)
		local $downloaded = InetGet($url, $destination, BitOR($INET_FORCERELOAD, $INET_FORCEBYPASS))
		$inet_error = @Error
		if $inet_error then return SetError($DOWNLOAD_ERROR_NETWORK, $inet_error, false)
		return $downloaded
	endif

	local $download_data = InetRead($url, BitOR($INET_FORCERELOAD, $INET_FORCEBYPASS))
	$inet_error = @Error
	if $inet_error then return SetError($DOWNLOAD_ERROR_NETWORK, $inet_error, false)

	local $document_title = GetDownloadDocumentTitle($download_data)
	$destination = FileSaveDialog(_T("Save Download"), @MyDocumentsDir, _
			_T("HTML documents ({{*.html}})"), BitOR($FD_PATHMUSTEXIST, $FD_PROMPTOVERWRITE), $document_title & ".html")
	if @Error or not $destination then return SetError($DOWNLOAD_ERROR_CANCELLED, 0, false)

	local $target_file = FileOpen($destination, BitOR($FO_OVERWRITE, $FO_BINARY))
	if $target_file = -1 then return SetError($DOWNLOAD_ERROR_WRITE, 0, false)

	local $written = FileWrite($target_file, $download_data)
	local $write_error = @Error
	FileClose($target_file)
	if not $written or $write_error then return SetError($DOWNLOAD_ERROR_WRITE, $write_error, false)

	return BinaryLen($download_data)
endfunc




; Sends one HTTP request through WinHTTP and hands back the response
; text. This is the shared transport behind HttpGET() and HttpPOST(),
; so both commands share timeouts, decoding and status rules. Data
; in: the method ("GET" or "POST"), the full URL (https:// is
; assumed when no scheme is given), the request body
; for POST, and the content type for POST (empty means none is
; sent). Data out: the response text, empty when the server sends
; nothing (HTTP 204), including on status failures outside 200-299
; so error bodies survive. Failures without any response return
; false instead. @error set: $HTTP_ERROR_CREATE when the WinHTTP
; object cannot be made, $HTTP_ERROR_NETWORK when a request step
; fails, $HTTP_ERROR_STATUS with the status code in @extended for
; answers outside 200-299.
; Timeouts come from the $HTTP_TIMEOUT_* constants and bound single
; operations, not the whole request. Runs from HttpGET() and
; HttpPOST(), beside Download().
;
func HttpRequest($method, $url, $body="", $content_type="")
	$com_error_info[0] = ""
	$com_error_info[1] = ""
	$http_status = 0
	if not StringInStr($url, "://") then $url = "https://" & $url
	local $http = ObjCreate("WinHttp.WinHttpRequest.5.1")
	local $op_error = @error
	if $op_error or not IsObj($http) then return SetError($HTTP_ERROR_CREATE, $op_error, false)
	$com_error_info[0] = ""
	$com_error_info[1] = ""
	$http.SetTimeouts($HTTP_TIMEOUT_RESOLVE, $HTTP_TIMEOUT_CONNECT, $HTTP_TIMEOUT_SEND, $HTTP_TIMEOUT_RECEIVE)
	$op_error = @error
	if $op_error or $com_error_info[0] <> "" then return SetError($HTTP_ERROR_NETWORK, $op_error, false)
	$com_error_info[0] = ""
	$com_error_info[1] = ""
	$http.Open($method, $url, false)
	$op_error = @error
	if $op_error or $com_error_info[0] <> "" then return SetError($HTTP_ERROR_NETWORK, $op_error, false)
	if $method = "POST" and $content_type <> "" then
		$com_error_info[0] = ""
		$com_error_info[1] = ""
		$http.SetRequestHeader("Content-Type", $content_type)
		$op_error = @error
		if $op_error or $com_error_info[0] <> "" then return SetError($HTTP_ERROR_NETWORK, $op_error, false)
	endif
	$com_error_info[0] = ""
	$com_error_info[1] = ""
	$http.Send($body)
	$op_error = @error
	if $op_error or $com_error_info[0] <> "" then return SetError($HTTP_ERROR_NETWORK, $op_error, false)
	$com_error_info[0] = ""
	$com_error_info[1] = ""
	local $status = $http.Status
	$op_error = @error
	if $op_error or $com_error_info[0] <> "" then return SetError($HTTP_ERROR_NETWORK, $op_error, false)
	$http_status = $status
	$com_error_info[0] = ""
	$com_error_info[1] = ""
	local $response = $http.ResponseText
	$op_error = @error
	if $op_error or $com_error_info[0] <> "" then return SetError($HTTP_ERROR_NETWORK, $op_error, false)
	$http = ""
	if $status < 200 or $status > 299 then return SetError($HTTP_ERROR_STATUS, $status, $response)
	return $response
endfunc




; Splits an HttpGET()/HttpPOST() command into its three working
; parts. This is the one traversal both commands share: strip the
; wrapper without expanding, take the URL before the first | and the
; destination after the last, with everything between kept as the
; middle. Data in: the full command and whether a middle is
; required (true for POST, false for GET, where URL|var alone is a
; plain fetch). Data out, all byref: the expanded URL, the expanded
; middle ("" when the command holds none), the destination name and
; whether storing is skipped. Destination "-" skips validation,
; storing and failure-clearing; any other destination is stripped of
; a leading @ and validated by AssignUserVar() without assignment before
; anything is sent. Only the URL and middle are
; expanded; the destination never is. Failure returns false with
; @error set ($HTTP_ERROR_PARAMETERS or $HTTP_ERROR_VARIABLE) and
; $http_status cleared to 0. Runs from HttpGET() and HttpPOST().
;
func HttpParseCommand($command, $need_middle, byref $url, byref $middle, byref $var, byref $skip_store)
	TrimCommandLine($command, true)
	debug("HttpParseCommand()   ------------------------------------------>", @ScriptLineNumber, 3)
	$http_status = 0
	local $first_bar = StringInStr($command, "|")
	local $last_bar = StringInStr($command, "|", 0, -1)
	if not $first_bar then return SetError($HTTP_ERROR_PARAMETERS, 0, false)
	if $need_middle and $first_bar = $last_bar then return SetError($HTTP_ERROR_PARAMETERS, 0, false)
	$var = StringMid($command, $last_bar+1)
	$skip_store = false
	if $var = "-" then $skip_store = true
	if not $skip_store then
		CLT($var, "@")
		AssignUserVar($var, "", true, true)
		if @error then return SetError($HTTP_ERROR_VARIABLE, 0, false)
	endif
	if not $var then return SetError($HTTP_ERROR_PARAMETERS, 0, false)
	$url = DeTokenizeString(StringLeft($command, $first_bar-1))
	if not $url then return SetError($HTTP_ERROR_PARAMETERS, 0, false)
	if $first_bar = $last_bar then
		$middle = ""
	else
		$middle = DeTokenizeString(StringMid($command, $first_bar+1, $last_bar-$first_bar-1))
	endif
	return true
endfunc




; Fetches a URL into one of your @variables as text. Reads
; HttpGET(url[|key=val|...]|var) through the shared HttpParseCommand()
; traversal: URL before the first |, destination after the last,
; everything between joined as the query string (?k=v&k2=v2).
; A query riding on the URL (scheme://host/path?a=1) is stripped off
; and leads the parameters raw; a bare ? is dropped. User pairs
; split on | and & with every name and value encoded, so send raw
; text: pre-encoded input double-encodes. A bare URL|var stays a
; plain fetch. Only the URL and middle are expanded; the destination
; never is. Data out: the response status code (200, 404 and the
; like, 0 when no response arrived) for @ExitValue and, except for
; "-", the response text for your variable; failure returns the
; code with @error set and clears a named variable. Branch on the
; code: If(@ExitValue|200). @HttpStatus mirrors the code until the
; next HTTP request. Runs from DoActionStep(), beside Download().
;
func HttpGET(byref $command)
	debug("HttpGET()   ------------------------------------------------->", @ScriptLineNumber, 3)
	local $url = "", $middle = "", $var = ""
	local $skip_store = false
	HttpParseCommand($command, false, $url, $middle, $var, $skip_store)
	local $parse_error = @error
	local $parse_extended = @extended
	if $parse_error then return SetError($parse_error, $parse_extended, $http_status)
	; A query riding on the URL is stripped off and leads the parameters.
	local $query_bar = StringInStr($url, "?")
	local $url_query = ""
	if $query_bar then
		$url_query = StringMid($url, $query_bar+1)
		$url = StringLeft($url, $query_bar-1)
		if not $url then return SetError($HTTP_ERROR_PARAMETERS, 0, false)
	endif
	if $middle <> "" or $url_query <> "" then
		local $query = $url_query
		if $middle <> "" then
			local $query_parts = StringSplit(StringReplace($middle, "&", "|"), "|", $STR_ENTIRESPLIT)
			if $query <> "" then $query &= "&"
			$query &= HttpJoinEncodedPairs($query_parts)
		endif
		$url &= "?" & $query
	endif
	local $response = HttpRequest("GET", $url)
	local $request_error = @error
	local $request_extended = @extended
	if $request_error then
		if not $skip_store then AssignTextVar($var, "")
		return SetError($request_error, $request_extended, $http_status)
	endif
	if $skip_store then return $http_status
	local $stored = AssignTextVar($var, $response)
	$request_error = @error
	$request_extended = @extended
	debug("HttpGET() stored: =>" & $stored & "<= in @" & $var, @ScriptLineNumber, 4)
	if $request_error then return SetError($HTTP_ERROR_STORE, $request_error, $http_status)
	return $http_status
endfunc




; Posts to a URL and reports back in your variable. Reads
; HttpPOST(url|body|var) through the shared HttpParseCommand()
; traversal: the first | ends the URL and the last starts the
; destination, so everything between is the body. The destination
; is required: omit it and the call fails. The body is freeform: JSON, one form pair
; (name=value), or many pairs split on | (& works too), which go
; out rejoined as valid parameters. A body of JSONfile:path posts
; that file's contents as JSON after validating them; invalid JSON
; fails before anything is sent. A value of file:path posts the
; text contents of that file instead of the path itself, and a value
; of name=JSONfile:path substitutes validated JSON the same way; a
; missing or unreadable file, or invalid JSON, fails before anything
; is sent. A body starting
; with { or [ is labelled application/json; valid bodies go
; untouched, slightly malformed ones are repaired and sent with
; a warning, unrepairable ones go out as-is with a warning,
; file: included, anything else application/x-www-form-urlencoded. Only the URL and body are
; expanded; the destination name never is. Reserved macro names are
; refused. Use "-" for the destination to skip storing and take
; only the code. Data out: the response status code (200, 404 and
; the like, 0 when no response arrived) for @ExitValue, and a human
; message for your variable: "Success!" plus "POST command sent"
; on 200-299, followed by the response text when the server sent
; any, or "POST ERROR!" plus the code and whatever data came
; back. Branch on the code: If(@ExitValue|200). @HttpStatus mirrors
; the code until the next HTTP request. Runs from DoActionStep(),
; beside Download().
;
; Expands file: and JSONfile: values inside a form middle, then
; joins every pair encoded for transport. Separators typed in the
; command split; substituted file contents encode whole and travel
; as data. Runs from HttpPOST() on non-JSON bodies without
; upload: pairs.
;
func HttpExpandFilePairs($middle)
	local $pairs = StringSplit(StringReplace($middle, "&", "|"), "|", $STR_ENTIRESPLIT)
	for $i = 1 to $pairs[0]
		local $name = "", $value = ""
		HttpExpandFilePair($pairs[$i], $name, $value)
		if @error then return SetError(@error, @extended, "")
		if StringInStr($pairs[$i], "=") then
			$pairs[$i] = $name & "=" & $value
		else
			$pairs[$i] = $name
		endif
	next
	return HttpJoinEncodedPairs($pairs)
endfunc




; Joins split form pairs with every name and value encoded,
; leaving the & and = structure alone. Names and values go through
; EncodeUrlWord(), which converts the whole string to UTF-8 before
; encoding bytes, so supplementary characters survive. Data in: the
; 1-based split pair array. Data out: the joined body. Runs from
; HttpExpandFilePairs() and HttpGET().
;
func HttpJoinEncodedPairs(byref $pairs)
	local $body = ""
	for $i = 1 to $pairs[0]
		local $equals = StringInStr($pairs[$i], "=")
		if $i > 1 then $body &= "&"
		if $equals then
			$body &= EncodeUrlWord(StringLeft($pairs[$i], $equals-1)) & "=" & EncodeUrlWord(StringMid($pairs[$i], $equals+1))
		else
			$body &= EncodeUrlWord($pairs[$i])
		endif
	next
	return $body
endfunc




; Strict JSON validation for HttpPOST() file bodies. True when
; the whole text is one valid JSON value, false otherwise. Runs
; from JSONfile: handling.
;
func JsonValid($text)
	local $pos = 1
	if not JsonSkipValue($text, $pos) then return false
	JsonSkipSpace($text, $pos)
	return $pos > StringLen($text)
endfunc

; Repairs slightly malformed inline JSON so the send-it bias of
; HttpPOST() survives typing slips. Data in: the attempted body
; text. Data out: the repaired text in fixed, true when the
; repaired text differs and passes JsonValid(), false with fixed
; set to the input when no safe repair validates. Only trailing
; commas before a closer, a trailing semicolon, obvious trailing
; closers and one missing outer closer are attempted; inner
; quotes, names, colons and nesting are left for the server.
;
func JsonRepair($text, byref $fixed)
	local $try = $text
	$fixed = $text
	if JsonValid($try) then return false
	$try = StringRegExpReplace($try, ",(\s*[}\]])", "$1")
	if $try <> $text and JsonValid($try) then
		$fixed = $try
		return true
	endif
	local $tail = StringStripWS($try, $STR_STRIP_ENDS)
	while StringRegExp($tail, ";$")
		$tail = StringTrimRight($tail, 1)
		$tail = StringStripWS($tail, $STR_STRIP_ENDS)
	wend
	if $tail <> $try and JsonValid($tail) then
		$fixed = $tail
		return true
	endif
	$try = $tail
	local $scan = 1
	JsonSkipSpace($try, $scan)
	local $first = StringMid($try, $scan, 1)
	local $shut = ""
	if $first = "{" then $shut = "}"
	if $first = "[" then $shut = "]"
	if $shut <> "" then
		local $closed = $try & $shut
		if JsonValid($closed) then
			$fixed = $closed
			return true
		endif
		local $trimmed = StringStripWS($try, $STR_STRIP_ENDS)
		while $trimmed <> "" and StringInStr(",;", StringRight($trimmed, 1), $STR_CASESENSE)
			$trimmed = StringTrimRight($trimmed, 1)
			$trimmed = StringStripWS($trimmed, $STR_STRIP_ENDS)
		wend
		$closed = $trimmed & $shut
		if $closed <> $text and JsonValid($closed) then
			$fixed = $closed
			return true
		endif
		$closed = StringRegExpReplace($trimmed, ",(\s*[}\]])", "$1") & $shut
		if $closed <> $text and JsonValid($closed) then
			$fixed = $closed
			return true
		endif
	endif
	local $pos = 1
	if JsonSkipValue($try, $pos) then
		JsonSkipSpace($try, $pos)
		if $pos <= StringLen($try) then
			local $rest = StringMid($try, $pos)
			if StringRegExp($rest, "(?s)^[\s\};,]+$") then
				local $head = StringLeft($try, $pos - 1)
				$head = StringRegExpReplace($head, ",(\s*[}\]])", "$1")
				if $head <> $text and JsonValid($head) then
					$fixed = $head
					return true
				endif
			endif
		endif
	endif
	return false
endfunc




; Skips JSON whitespace. Moves the position past spaces, tabs and
; line breaks. Runs from the JSON validator.
;
func JsonSkipSpace($text, byref $pos)
	while $pos <= StringLen($text) and StringInStr(" " & @TAB & @CR & @LF, StringMid($text, $pos, 1))
		$pos += 1
	wend
endfunc




; Skips one JSON value: object, array, string, number or literal.
; False when no value starts here. Depth counts nesting levels
; against $JSON_MAX_DEPTH. Runs from the JSON validator.
;
func JsonSkipValue($text, byref $pos, $depth=0)
	JsonSkipSpace($text, $pos)
	if $pos > StringLen($text) then return false
	local $char = StringMid($text, $pos, 1)
	if $char = "{" then return JsonSkipObject($text, $pos, $depth+1)
	if $char = "[" then return JsonSkipArray($text, $pos, $depth+1)
	if $char = '"' then return JsonSkipString($text, $pos)
	if $char = "t" then return JsonSkipWord($text, $pos, "true")
	if $char = "f" then return JsonSkipWord($text, $pos, "false")
	if $char = "n" then return JsonSkipWord($text, $pos, "null")
	if $char = "-" or ($char >= "0" and $char <= "9") then return JsonSkipNumber($text, $pos)
	return false
endfunc




; Skips one JSON object with strict syntax: double-quoted names,
; single colons, no trailing commas. Deeper than $JSON_MAX_DEPTH
; fails. Runs from the JSON validator.
;
func JsonSkipObject($text, byref $pos, $depth=0)
	if $depth > $JSON_MAX_DEPTH then return false
	$pos += 1
	JsonSkipSpace($text, $pos)
	if $pos <= StringLen($text) and StringMid($text, $pos, 1) = "}" then
		$pos += 1
		return true
	endif
	while true
		JsonSkipSpace($text, $pos)
		if $pos > StringLen($text) or StringMid($text, $pos, 1) <> '"' then return false
		if not JsonSkipString($text, $pos) then return false
		JsonSkipSpace($text, $pos)
		if $pos > StringLen($text) or StringMid($text, $pos, 1) <> ":" then return false
		$pos += 1
		if not JsonSkipValue($text, $pos, $depth) then return false
		JsonSkipSpace($text, $pos)
		if $pos > StringLen($text) then return false
		local $char = StringMid($text, $pos, 1)
		if $char = "}" then
			$pos += 1
			return true
		endif
		if $char <> "," then return false
		$pos += 1
	wend
endfunc




; Skips one JSON array with strict syntax: values separated by
; single commas, no trailing comma. Deeper than $JSON_MAX_DEPTH
; fails. Runs from the JSON validator.
;
func JsonSkipArray($text, byref $pos, $depth=0)
	if $depth > $JSON_MAX_DEPTH then return false
	$pos += 1
	JsonSkipSpace($text, $pos)
	if $pos <= StringLen($text) and StringMid($text, $pos, 1) = "]" then
		$pos += 1
		return true
	endif
	while true
		if not JsonSkipValue($text, $pos, $depth) then return false
		JsonSkipSpace($text, $pos)
		if $pos > StringLen($text) then return false
		local $char = StringMid($text, $pos, 1)
		if $char = "]" then
			$pos += 1
			return true
		endif
		if $char <> "," then return false
		$pos += 1
	wend
endfunc




; Skips one JSON string with strict escapes. Unescaped control
; characters, bad \u sequences and a missing quote fail. Runs from
; the JSON validator.
;
func JsonSkipString($text, byref $pos)
	$pos += 1
	local $length = StringLen($text)
	while $pos <= $length
		local $char = StringMid($text, $pos, 1)
		if $char = '"' then
			$pos += 1
			return true
		endif
		if $char = "\" then
			$pos += 1
			if $pos > $length then return false
			local $esc = StringMid($text, $pos, 1)
			if $esc == "u" then
				if $pos + 4 > $length then return false
				if not StringRegExp(StringMid($text, $pos+1, 4), "^[0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]$") then return false
				$pos += 4
			elseif StringInStr('/"\bfnrt', $esc, $STR_CASESENSE) = 0 then
				return false
			endif
		elseif AscW($char) < 32 then
			return false
		endif
		$pos += 1
	wend
	return false
endfunc




; Skips one JSON number with strict syntax: optional minus, no
; leading zeroes, fraction and exponent digits required when
; present. Runs from the JSON validator.
;
func JsonSkipNumber($text, byref $pos)
	local $length = StringLen($text)
	if StringMid($text, $pos, 1) = "-" then $pos += 1
	if $pos > $length then return false
	local $char = StringMid($text, $pos, 1)
	local $digits = false
	if $char = "0" then
		$pos += 1
	elseif $char >= "0" and $char <= "9" then
		while $pos <= $length and StringMid($text, $pos, 1) >= "0" and StringMid($text, $pos, 1) <= "9"
			$pos += 1
		wend
	else
		return false
	endif
	if $pos <= $length and StringMid($text, $pos, 1) = "." then
		$pos += 1
		$digits = false
		while $pos <= $length and StringMid($text, $pos, 1) >= "0" and StringMid($text, $pos, 1) <= "9"
			$pos += 1
			$digits = true
		wend
		if not $digits then return false
	endif
	if $pos <= $length and (StringMid($text, $pos, 1) = "e" or StringMid($text, $pos, 1) = "E") then
		$pos += 1
		if $pos <= $length and (StringMid($text, $pos, 1) = "+" or StringMid($text, $pos, 1) = "-") then $pos += 1
		$digits = false
		while $pos <= $length and StringMid($text, $pos, 1) >= "0" and StringMid($text, $pos, 1) <= "9"
			$pos += 1
			$digits = true
		wend
		if not $digits then return false
	endif
	return true
endfunc




; Skips one lowercase JSON literal: true, false or null. Anything
; else, including other letter cases, fails. Runs from the JSON
; validator.
;
func JsonSkipWord($text, byref $pos, $word)
	if StringMid($text, $pos, StringLen($word)) == $word then
		$pos += StringLen($word)
		if $pos <= StringLen($text) and StringRegExp(StringMid($text, $pos, 1), "[A-Za-z0-9_]") then return false
		return true
	endif
	return false
endfunc




; Reads a small text file for form values. Data in: the raw path.
; Data out: the file contents. A missing or unreadable file fails
; with a parameter error. Runs from file: and JSONfile: handling.
;
func HttpLoadTextFile($path)
	$path = FixPathSlashes($path)
	if not FileExists($path) then return SetError($HTTP_ERROR_PARAMETERS, 0, "")
	local $contents = FileRead($path)
	if @error then return SetError($HTTP_ERROR_PARAMETERS, @error, "")
	return $contents
endfunc




; Splits one form pair and expands a file: value to its file text.
; Data in: the raw pair. Data out, both byref: the name and the
; value with file: contents substituted. Pairs without = keep the
; whole text as the name with an empty value. A missing or
; unreadable file fails with a parameter error. Runs from
; HttpExpandFilePairs() and HttpBuildMultipart().
;
func HttpExpandFilePair($pair, byref $name, byref $value)
	local $equals = StringInStr($pair, "=")
	if not $equals then
		$name = $pair
		$value = ""
		return true
	endif
	$name = StringLeft($pair, $equals-1)
	$value = StringMid($pair, $equals+1)
	if StringLeft($value, 9) = "JSONfile:" then
		$value = HttpLoadTextFile(StringMid($value, 10))
		if @error then return SetError(@error, @extended, false)
		if not JsonValid($value) then return SetError($HTTP_ERROR_PARAMETERS, 0, false)
		return true
	endif
	if StringLeft($value, 5) <> "file:" then return true
	$value = HttpLoadTextFile(StringMid($value, 6))
	if @error then return SetError(@error, @extended, false)
	return true
endfunc




; Strips header-breaking characters from multipart names. Data in:
; the raw name. Data out: the name without carriage returns, line
; feeds or double quotes. Runs from HttpBuildMultipart().
;
func HttpHeaderSafe($text)
	$text = StringReplace($text, @CR, "")
	$text = StringReplace($text, @LF, "")
	return StringReplace($text, '"', "")
endfunc




; Maps a file name to its multipart content type. Unknown types go
; as application/octet-stream. Runs from HttpBuildMultipart().
;
func HttpMultipartMime($filename)
	switch StringLower(GetExtension($filename))
		case "jpg", "jpeg"
			return "image/jpeg"
		case "png"
			return "image/png"
		case "gif"
			return "image/gif"
		case "webp"
			return "image/webp"
		case "bmp"
			return "image/bmp"
		case "txt", "log", "ini", "csv"
			return "text/plain"
		case "html", "htm"
			return "text/html"
		case else
			return "application/octet-stream"
	endswitch
endfunc




; Builds a multipart/form-data body when any pair carries upload:.
; Text pairs go out as plain fields (with file: text inlined);
; upload: pairs go out as file parts with the original file name
; and binary contents intact. Data in: the detokenized middle.
; Data out: the binary body with the content type set byref,
; including a unique boundary. Empty string with no error means no
; upload: pairs were found. A missing or unreadable file fails with
; a parameter error and changes nothing. Runs from HttpPOST() on
; non-JSON bodies.
;
func HttpBuildMultipart($middle, byref $content_type)
	local $pairs = StringSplit($middle, "|", $STR_ENTIRESPLIT)
	local $equals = 0
	local $have_files = false
	for $i = 1 to $pairs[0]
		$equals = StringInStr($pairs[$i], "=")
		if $equals and StringLeft(StringMid($pairs[$i], $equals+1), 7) = "upload:" then
			$have_files = true
			exitloop
		endif
	next
	if not $have_files then return ""
	local $boundary = "------KeyBind" & @AutoItPID & @MSec
	$content_type = "multipart/form-data; boundary=" & $boundary
	local $body = Binary("")
	local $crlf = StringToBinary(@CRLF, $SB_UTF8)
	for $i = 1 to $pairs[0]
		$equals = StringInStr($pairs[$i], "=")
		local $name = HttpHeaderSafe($pairs[$i])
		local $value = ""
		if $equals then $name = HttpHeaderSafe(StringLeft($pairs[$i], $equals-1))
		if $equals then $value = StringMid($pairs[$i], $equals+1)
		$body &= StringToBinary("--" & $boundary & @CRLF, $SB_UTF8)
		if $equals and StringLeft($value, 7) = "upload:" then
			local $path = FixPathSlashes(StringMid($value, 8))
			if not FileExists($path) then return SetError($HTTP_ERROR_PARAMETERS, 0, "")
			local $file = FileOpen($path, $FO_BINARY)
			if $file = -1 then return SetError($HTTP_ERROR_PARAMETERS, @error, "")
			local $data = FileRead($file)
			local $read_error = @error
			FileClose($file)
			if $read_error then return SetError($HTTP_ERROR_PARAMETERS, $read_error, "")
			local $filename = HttpHeaderSafe(StringMid($path, StringInStr($path, "\", 0, -1)+1))
			$body &= StringToBinary('Content-Disposition: form-data; name="' & $name & '"; filename="' & $filename & '"' & @CRLF, $SB_UTF8)
			$body &= StringToBinary("Content-Type: " & HttpMultipartMime($filename) & @CRLF & @CRLF, $SB_UTF8)
			$body &= $data
			$body &= $crlf
		else
			local $field_name = "", $field_value = ""
			HttpExpandFilePair($pairs[$i], $field_name, $field_value)
			if @error then return SetError(@error, @extended, "")
			$field_name = HttpHeaderSafe($field_name)
			$body &= StringToBinary('Content-Disposition: form-data; name="' & $field_name & '"' & @CRLF & @CRLF, $SB_UTF8)
			$body &= StringToBinary($field_value & @CRLF, $SB_UTF8)
		endif
	next
	$body &= StringToBinary("--" & $boundary & "--" & @CRLF, $SB_UTF8)
	return $body
endfunc




func HttpPOST(byref $command)
	debug("HttpPOST()   ------------------------------------------------>", @ScriptLineNumber, 3)
	local $url = "", $middle = "", $var = ""
	local $skip_store = false
	HttpParseCommand($command, true, $url, $middle, $var, $skip_store)
	local $parse_error = @error
	local $parse_extended = @extended
	if $parse_error then return SetError($parse_error, $parse_extended, $http_status)
	local $body = $middle
	local $content_type = "application/x-www-form-urlencoded"
	if StringLeft($body, 9) = "JSONfile:" then
		$body = HttpLoadTextFile(StringMid($body, 10))
		if @error then return SetError(@error, @extended, $http_status)
		if not JsonValid($body) then return SetError($HTTP_ERROR_PARAMETERS, 0, $http_status)
		$content_type = "application/json"
	elseif StringRegExp($body, "(?s)^\s*[\{\[]") then
		$content_type = "application/json"
		if not JsonValid($body) then
			local $fixed_body = $body
			local $warn_title = "KeyBind Warning"
			if JsonRepair($body, $fixed_body) then
				$body = $fixed_body
				debug("HttpPOST() repaired inline JSON: =>" & $body & "<=", @ScriptLineNumber, 1)
				DisplayTooltipMessage("Your JSON had to be repaired", 3000, $warn_title)
			else
				debug("HttpPOST() unrepaired inline JSON sent as-is", @ScriptLineNumber, 1)
				DisplayTooltipMessage("KeyBind could not fix your JSON." & $MSG_LF & "JSON sent as-is. Check your syntax.", 3000, $warn_title)
			endif
		endif
	else
		local $multi_error = 0
		$body = HttpBuildMultipart($middle, $content_type)
		$multi_error = @error
		if $multi_error then return SetError($multi_error, @extended, $http_status)
		if not IsBinary($body) then
			$body = HttpExpandFilePairs($middle)
			$multi_error = @error
			if $multi_error then return SetError($multi_error, @extended, $http_status)
			$content_type = "application/x-www-form-urlencoded"
		endif
	endif
	local $response = HttpRequest("POST", $url, $body, $content_type)
	local $request_error = @error
	local $request_extended = @extended
	local $message = ""
	if not $request_error then
		$message = "Success!" & @LF & "POST command sent"
		if $response <> "" then $message &= @LF & $response
	elseif $http_status then
		$message = "POST ERROR!" & @LF & $http_status
		if $response <> "" then $message &= " " & $response
	else
		$message = "POST ERROR!" & @LF & "no response received"
		if $com_error_info[1] <> "" then $message &= ": " & $com_error_info[1]
	endif
	if $request_error then
		if not $skip_store then AssignTextVar($var, $message)
		return SetError($request_error, $request_extended, $http_status)
	endif
	if $skip_store then return $http_status
	local $stored = AssignTextVar($var, $message)
	$request_error = @error
	$request_extended = @extended
	debug("HttpPOST() stored: =>" & $stored & "<= in @" & $var, @ScriptLineNumber, 4)
	if $request_error then return SetError($HTTP_ERROR_STORE, $request_error, $http_status)
	return $http_status
endfunc




; Sends an email through the [Mail] ini settings (smtp_server, mail_port,
; mail_ssl, mail_user, mail_pass, from_name, from_address), decrypting the
; stored secrets. Reads SendMail(subject|body[|to|attachment]) with full
; detokenizing; subject and body are required, to falls back to the stored
; to_address, attachments split on semicolons and apply only when supplied.
; Secrets arrive obscured; hand-typed plain values still work. Returns true
; when the server accepted the mail, false otherwise. Runs from
; DoActionStep(), beside Download().
func DoSendMail(byref $command)
	TrimCommandLine($command)
	debug("DoSendMail()   ------------------------------------------------>", @ScriptLineNumber, 3)
	local $parts = StringSplit($command, "|", $STR_ENTIRESPLIT)
	if $parts[0] < 2 or $parts[0] > 4 then return SetError(1, 0, false)
	if $parts[1] = "" or $parts[2] = "" then return SetError(2, 0, false)
	local $to = ""
	if $parts[0] >= 3 then $to = $parts[3]
	if $to = "" then $to = MailReadSecret("to_address")
	if $to = "" then return SetError(3, 0, false)
	local $attachments = ""
	if $parts[0] = 4 then $attachments = $parts[4]
	local $sent = SendMailMessage(MailReadSecret("smtp_server"), _
		MailReadSecret("from_name", $my_name), _
		MailReadSecret("from_address"), _
		$to, $parts[1], $parts[2], $attachments, _
		MailReadSecret("mail_user"), _
		MailReadSecret("mail_pass"), _
		Int(KeyBindIniRead($ini_path, "mail", "mail_port", 25)), _
		IniReadCheckBoxValue($ini_path, "mail", "mail_ssl", $OFF), _
		KeyBindIniRead($ini_path, "mail", "mail_priority", "Normal"))
	if not $sent then return SetError(@error, 0, false)
	return true
endfunc




; Sends one email through CDO.Message, the Windows built-in mailer also
; used by checksum and CorzSpaZio. Bodies containing angle brackets use
; HTML; plain text uses CRLF line endings and an appended CRLF, regardless
; of line_feed. Missing attachments fail the send. Returns
; true when the server accepted the mail, false otherwise with @error set.
func SendMailMessage($server, $from_name, $from_email, $to_email, $subject, $body, $attachments, $user, $pass, $port, $ssl, $priority="Normal")
	if $server = "" or $from_email = "" or $to_email = "" then return SetError(1, 0, false)
	local $mail = ObjCreate("CDO.Message")
	if @error or not IsObj($mail) then return SetError(2, 0, false)
	$mail.from = '"' & $from_name & '" <' & $from_email & ">"
	$mail.to = $to_email
	$mail.subject = $subject
	if StringInStr($body, "<") and StringInStr($body, ">") then
		$mail.htmlbody = $body
	else
		$mail.textbody = UnifyCRLF($body, @CRLF) & @CRLF
	endif
	if $attachments <> "" then
		local $files = StringSplit($attachments, ";", $STR_ENTIRESPLIT)
		for $i = 1 to $files[0]
			$files[$i] = ResolveAndNormalizePath($files[$i])
			if not FileExists($files[$i]) then return SetError(3, 0, false)
			$mail.addattachment($files[$i])
		next
	endif
	$mail.configuration.fields.item("http://schemas.microsoft.com/cdo/configuration/sendusing") = 2
	$mail.configuration.fields.item("http://schemas.microsoft.com/cdo/configuration/smtpserver") = $server
	$mail.configuration.fields.item("http://schemas.microsoft.com/cdo/configuration/smtpconnectiontimeout") = $MAIL_SEND_TIMEOUT
	if Number($port) = 0 then $port = 25
	$mail.configuration.fields.item("http://schemas.microsoft.com/cdo/configuration/smtpserverport") = $port
	if $ssl = $ON then
		$mail.configuration.fields.item("http://schemas.microsoft.com/cdo/configuration/smtpusessl") = true
	endif
	if $user <> "" then
		$mail.configuration.fields.item("http://schemas.microsoft.com/cdo/configuration/smtpauthenticate") = 1
		$mail.configuration.fields.item("http://schemas.microsoft.com/cdo/configuration/sendusername") = $user
		$mail.configuration.fields.item("http://schemas.microsoft.com/cdo/configuration/sendpassword") = $pass
	endif
	$mail.configuration.fields.update
	switch $priority
		case "Highest"
			$mail.fields.item("urn:schemas:mailheader:Importance") = "Highest"
			$mail.fields.item("urn:schemas:mailheader:Priority") = "Highest"
			$mail.fields.item("urn:schemas:mailheader:X-Priority") = "1 (Highest)"
		case "High"
			$mail.fields.item("urn:schemas:mailheader:Importance") = "High"
			$mail.fields.item("urn:schemas:mailheader:Priority") = "High"
			$mail.fields.item("urn:schemas:mailheader:X-Priority") = "2 (High)"
		case "Low"
			$mail.fields.item("urn:schemas:mailheader:Importance") = "Low"
			$mail.fields.item("urn:schemas:mailheader:Priority") = "Low"
			$mail.fields.item("urn:schemas:mailheader:X-Priority") = "4 (Low)"
		case "Lowest"
			$mail.fields.item("urn:schemas:mailheader:Importance") = "Lowest"
			$mail.fields.item("urn:schemas:mailheader:Priority") = "Lowest"
			$mail.fields.item("urn:schemas:mailheader:X-Priority") = "5 (Lowest)"
		case else
			$mail.fields.item("urn:schemas:mailheader:Importance") = "Normal"
			$mail.fields.item("urn:schemas:mailheader:Priority") = "Normal"
			$mail.fields.item("urn:schemas:mailheader:X-Priority") = "3 (Normal)"
	endswitch
	$mail.fields.item("urn:schemas:mailheader:X-Mailer") = "KeyBind " & $VERSION
	$mail.fields.item("urn:schemas:mailheader:Reply-To") = $from_email
	$mail.fields.item("urn:schemas:mailheader:Reply-To") = $from_email
	$mail.fields.update
	$mail.send
	if @error then
		debug("Mail send failed: " & $com_error_info[1], @ScriptLineNumber, 1)
		return SetError(4, 0, false)
	endif
	$mail = ""
	return true
endfunc




; Records COM errors instead of dying on them. Used for the mail send and
; any later COM call; check $com_error_info after a suspicious call.
func ComErrorHandler()
	local $hex_code = Hex($com_error_obj.number, 8)
	$com_error_info[0] = $hex_code
	$com_error_info[1] = StringStripWS($com_error_obj.description, $STR_STRIP_ENDS)
	if StringInStr($com_error_info[1], "connect") then $com_error_info[1] &= @LF & @LF & "Check your network and firewall settings."
	debug("### COM Error	!  Number: " & $hex_code & "	ScriptLine:	" & $com_error_obj.scriptline & "   Description: " & $com_error_info[1], @ScriptLineNumber)
	return
endfunc



; Derives a safe file name from a downloaded page title.
; Used when saving downloads; falls back to download.
;
func GetDownloadDocumentTitle($download_data)

	local $document_title = "download"
	local $document_text = BinaryToString($download_data, $SB_UTF8)
	local $title_matches = StringRegExp($document_text, "(?is)<title\b[^>]*>(.*?)</title>", $STR_REGEXPARRAYMATCH)

	if IsArray($title_matches) then
		$document_title = StringRegExpReplace($title_matches[0], "(?is)<[^>]+>", "")
		$document_title = ReplaceHTMLEntities($document_title)
		$document_title = StringRegExpReplace($document_title, "\s+", " ")
		$document_title = StringStripWS($document_title, $STR_STRIP_ENDS)
		$document_title = StringRegExpReplace($document_title, "[<>:""/\\|?*\x00-\x1F]", "-")
		$document_title = StringRegExpReplace($document_title, "[ .]+$", "")
		if StringRegExp($document_title, "(?i)^(con|prn|aux|nul|com[1-9]|lpt[1-9])$") then $document_title &= "-document"
		if not $document_title then $document_title = "download"
	endif

	return StringLeft($document_title, $DOWNLOAD_FILENAME_MAX_LENGTH)
endfunc






func _______________________________FILE_FUNCS()
endfunc



; Returns a file size in bytes or a requested unit.
; Used by file task commands; false when the path is missing.
;
func GetFileSize(byref $file_path)

	TrimCommandLine($file_path)

	debug("GetFileSize()   ----------------------------------------------->", @ScriptLineNumber, 3)

	$file_path = StringSplit($file_path, "|")
	if not $file_path[0] then return SetError(1, 0, false)
	debugPrintArray($file_path, "$file_path:", @ScriptLineNumber, 6)

	local $size = FileGetSize(DeTokenizeString($file_path[1]))
	debug("$size (BYTES): =>" & $size & "<=", @ScriptLineNumber, 2)

	if $file_path[0] > 1 and $file_path[2] <> "-" then
		$size = BytesToByteUnit($size, $file_path[2])
		debug("$size (" & $file_path[2] & "): =>" & $size & "<=", @ScriptLineNumber, 2)
	endif

	debug("$size (FINAL): =>" & $size & "<=", @ScriptLineNumber, 2)
	return $size
endfunc



; Counts line breaks in a file and returns that total for @ExitValue.
; With File|UserVar the total is also stored in @UserVar for later steps.
; Returns false with @error = -1 when the file is missing; passes "quit"
; through when the user aborts the count.
;
func GetFileLineCount(byref $command)

	TrimCommandLine($command)

	debug("GetFileLineCount()   ------------------------------------------->", @ScriptLineNumber, 3)

	$command = StringSplit($command, "|")
	if not $command[0] then return SetError(1, 0, false)
	debugPrintArray($command, "$command:", @ScriptLineNumber, 6)

	local $file_path = DeTokenizeString($command[1])
	debug("$file_path: =>" & $file_path & "<=", @ScriptLineNumber, 2)
	if not FileExists($file_path) then return SetError(-1, 0, false)

	local $count = CountFileLines($file_path)
	if $count == "quit" then return $count
	if @error then return SetError(-1, 0, false)

	debug("$count (BREAKS): =>" & $count & "<=", @ScriptLineNumber, 2)
	if $command[0] > 1 and $command[2] <> "-" then
		local $stored = AssignUserVar($command[2], $count)
		if @error then return SetError(@error, @extended, $stored)
		return $stored
	endif
	return $count
endfunc



; Get the mod/created/accessed timestamp of a file and return that
; (to be put into @ExitValue).
func GetFileTime(byref $command)

	TrimCommandLine($command)

	debug("GetFileTime()   ----------------------------------------------->", @ScriptLineNumber, 3)

	$command = StringSplit($command, "|")
	if $command[0] < 1 then return false
	debugPrintArray($command, "$command:", @ScriptLineNumber, 3)

	local $file_path
	local $file_flag=0
	local $unit

	; $file_path = DeTokenizeString($command[1])
	$file_path = $command[1]
	if $command[0] > 1 and $command[2] <> "-" then $file_flag = $command[2]
	if $command[0] > 2 and $command[3] <> "-" then $unit = $command[3]

	debug("$file_path: =>" & $file_path & "<=", @ScriptLineNumber, 2)
	debug("$file_flag: =>" & $file_flag & "<=", @ScriptLineNumber, 2)
	debug("$unit: =>" & $unit & "<=", @ScriptLineNumber, 2)

	local $time_array = FileGetTime($file_path, $file_flag)
	if @error or not IsArray($time_array) then return SetError(-1, 0, false)

		; $time_array[0] = Year (four digits)
		; $time_array[1] = month (range 01 - 12)
		; $time_array[2] = day (range 01 - 31)
		; $time_array[3] = hour (range 00 - 23)
		; $time_array[4] = min (range 00 - 59)
		; $time_array[5] = sec (range 00 - 59)

		; _DateTimeFormat("YYYY/MM/DD[ HH:MM:SS]", type)

	local $user_datetime = $time_array[0] & "/" & $time_array[1] & "/" & $time_array[2]  & " " & $time_array[3] & ":" & $time_array[4] & ":" & $time_array[5]
	debug("$user_datetime: =>" & $user_datetime & "<=", @ScriptLineNumber, 2)
	; $user_datetime = _DateTimeFormat($user_datetime, $unit)

	return $user_datetime
endfunc



; Create an empty file. An existing file is left alone unless the second
; parameter says otherwise: true overwrites, or any FileOpen() mode integer
; passes straight through.
;
;	FileCreate(C:\some.file)
;	FileCreate(C:\some.file|true)
;	FileCreate(C:\some.file|1)
;
; If the parent directories don't exist, create them too.
;
func FileCreate(byref $file_path)

	TrimCommandLine($file_path)
	debug("FileCreate()   ------------------------------------------------>", @ScriptLineNumber, 3)

	local $parameters = StringSplit($file_path, "|", $STR_ENTIRESPLIT)
	local $new_path = StringStripWS($parameters[1], $STR_STRIP_ENDS)
	local $mode = -1
	if $parameters[0] > 1 then
		local $flag = StringStripWS($parameters[2], $STR_STRIP_ENDS)
		if StringRegExp($flag, "^\d+$") then
			$mode = Int($flag)
		elseif ParseCommandBool($flag) = $ON then
			$mode = $FO_OVERWRITE
		endif
	endif
	if $mode = -1 then
		if FileExists($new_path) then return false
		$mode = $FO_OVERWRITE
	endif
	MakeTheParents($new_path)
	local $new_file = FileOpen($new_path, $mode)
	return FileClose($new_file)
endfunc



; FolderCreate()
;
; Create a Folder/Directory.
;
;	FolderCreate(C:\Path\To\folder)
;
;
func FolderCreate(byref $dir_path)
	TrimCommandLine($dir_path)
	debug("FolderCreate()   ---------------------------------------------->", @ScriptLineNumber, 3)
	return DirCreate($dir_path)
endfunc




; Write data to a file.
; Either overwrite, or append.
;
;	FileWriteData(C:\Path\To\File.txt|data-to-write)
;	FileSave(C:\Path\To\File.txt|data-to-write)
;	FileAppendData(C:\Path\To\File.txt|data-to-append)
;
func FileWriteData(byref $command, $append=false)

	TrimCommandLine($command, true)
	$command = DeTokenizeString($command, $ini_path, $app_name, "date_format", default, false, false)

	debug("FileWriteData()   --------------------------------------------->", @ScriptLineNumber, 3)

	local $pipe = StringInStr($command, "|")
	local $file_path = $command
	local $my_data = ""

	; Data may hold pipes of its own; only the first pipe parts the path.
	if $pipe then
		$file_path = ExpandListTokens(StringLeft($command, $pipe-1))
		$my_data = DeTokenizeString(StringMid($command, $pipe+1), $ini_path, $app_name, "date_format", default, true)
	else
		$file_path = ExpandListTokens($file_path)
	endif

	debug("$my_data: =>" & $my_data & "<=", @ScriptLineNumber, 2)

	; if FileExists($my_data) then $my_data = FileRead($my_data)
	; Seems like a good idea, but what if the user wants to write an actual
	; file path? Better to use FileReadData() to create a @var and then write
	; that to a file. One extra step, but worth it.

	local $target_file
	local $written
	local $flag = 2

	MakeTheParents($file_path)

	if $append then $flag = 1
	$target_file = FileOpen($file_path, $flag)
	if $target_file = -1 then return SetError(1, 0, false)

	$written = FileWrite($target_file, $my_data)
	FileClose($target_file)

	return $written
endfunc




; Read a file data into a variable. The variable is only ever assigned
; the file contents; a missing or unreadable file clears it to "" and
; returns false with @error = -1, so If(@var) reads false.
;
;	FileReadData(C:\Path\To\File.txt|variable-name)
;
;
func FileReadData(byref $command)

	TrimCommandLine($command)

	debug("FileReadData()   ---------------------------------------------->", @ScriptLineNumber, 3)

	$command = StringSplit($command, "|")
	if $command[0] < 2 then return false
	debugPrintArray($command, "$command:", @ScriptLineNumber, 3)

	local $file_path = $command[1]
	debug("$file_path: =>" & $file_path & "<=", @ScriptLineNumber, 2)
	if not FileExists($file_path) then
		AssignTextVar($command[2], "")
		return SetError(-1, 0, false)
	endif

	local $my_data = FileRead($file_path)
	if @error then
		AssignTextVar($command[2], "")
		return SetError(-1, 0, false)
	endif
	debug("Assigning: (contents of) =>" & $file_path & "<= to =>(USER VAR)var_" & $command[2] & "<=", @ScriptLineNumber, 4)

	return AssignTextVar($command[2], $my_data)
endfunc


; Lists a folder's files into one of your @variables, one per line.
; You get bare names unless "fullpaths" is among the options, in
; which case every line feeds straight into FileCopy and friends.
; Reads FileList(folder|pattern|options|var) with full detokenizing,
; so FileList(@Desktop|*.txt||textfiles) works. The pattern is one
; Windows wildcard, empty means *. Options use semicolons in any
; order: "recurse" walks the whole tree, "fullpaths" lists full
; paths, and any other word fails the call. Empty options mean top
; level bare names. Data out: the file count, with the $LF joined
; enumeration-order list in your variable; a missing folder, or no matches at
; all, clears it to "" and returns false with @error = -1, so
; If(@var) reads false. Sets an internal @@FILE@@ Boolean for the output
; variable during this task, enabling Live Update when ListView() opens.
; Keeps the folder, pattern and options in task-only metadata for the viewer.
; Runs from DoActionStep(), beside FileReadData().
;
func FileList(byref $command)
	TrimCommandLine($command)
	debug("FileList()   -------------------------------------------------->", @ScriptLineNumber, 3)
	local $parts = StringSplit($command, "|", $STR_ENTIRESPLIT)
	if $parts[0] <> 4 then return false
	local $folder = FolderSyncTidyPath($parts[1])
	local $pattern = StringStripWS($parts[2], $STR_STRIP_ENDS)
	if $pattern = "" or $pattern = "-" then $pattern = "*"
	if StringInStr($pattern, "\") or StringInStr($pattern, "/") then return false
	local $recurse = false
	local $full_paths = false
	if $parts[3] <> "" and $parts[3] <> "-" then
		local $options = StringSplit($parts[3], ";")
		for $i = 1 to $options[0]
			switch StringLower(StringStripWS($options[$i], $STR_STRIP_ENDS))
				case "recurse"
					$recurse = true
				case "fullpaths"
					$full_paths = true
				case ""
				case else
					return false
			endswitch
		next
	endif
	if not AssignUserVar($parts[4], "", false, true) then return false
	local $var_name = $parts[4]
	CLT($var_name, "@")
	local $file_source[]
	$file_source["folder"] = $folder
	$file_source["pattern"] = $pattern
	$file_source["full_paths"] = $full_paths
	$file_source["recurse"] = $recurse
	$var_name = StringLower($var_name)
	$list_source_signals[$var_name & $LIST_VIEW_FILE_SIGNAL] = true
	$list_source_signals[$var_name] = $file_source
	local $list = ReadFileList($folder, $pattern, $full_paths, $recurse)
	local $source_error = @error
	local $count = @extended
	AssignUserVar($parts[4], $list)
	if $source_error or not $count then return SetError(-1, 0, false)
	return $count
endfunc

; Reads a folder's matching file names without assigning user variables.
; Takes the root folder, wildcard, full-path choice and recursive choice;
; reads $LF and FileListScanDir()'s recursion limit. Returns LF-separated
; text and the file count in @extended, including "" and zero for no matches.
; An unavailable root returns "" with @error 1. Uses the same enumeration
; for FileList() and notification-driven ListView refreshes; no data is saved.
func ReadFileList($folder, $pattern, $full_paths, $recurse)
	if $folder = "" or not FileExists($folder) or not IsDir($folder) then return SetError(1, 0, "")
	local $files[64]
	$files[0] = 0
	local $stack[64]
	$stack[0] = 0
	FileListScanDir($folder, $folder, $pattern, $full_paths, $recurse, $files, $stack)
	; Pops only decrement the live count; spare capacity stays for the next push.
	while $recurse and $stack[0] >= 1
		local $dir = $stack[$stack[0]]
		$stack[0] -= 1
		FileListScanDir($dir, $folder, $pattern, $full_paths, $recurse, $files, $stack)
	wend
	local $list = ""
	if $files[0] then $list = $files[1]
	for $i = 2 to $files[0]
		$list &= $LF & $files[$i]
	next
	return SetExtended($files[0], $list)
endfunc


; Scans one folder for the pattern, collecting matching files and,
; when wanted, stacking its subfolders for a later pass. Folders
; themselves are never listed. You get nothing back; the file list
; and the stack grow byref. Data in: the scanned folder, the tree
; root, the wildcard, whether lines hold full paths, whether to
; descend, and the two arrays. Runs from ReadFileList().
;
func FileListScanDir($dir, $folder, $pattern, $full_paths, $recurse, byref $files, byref $stack)
	local $find = FileFindFirstFile($dir & "\" & $pattern)
	if $find <> -1 then
		while true
			local $name = FileFindNextFile($find)
			if @error then exitloop
			if $name = "." or $name = ".." then continueloop
			local $full = $dir & "\" & $name
			if not StringInStr(FileGetAttrib($full), "D") then
				if $full_paths then
					ArrayAppendFast($files, $full)
				else
					ArrayAppendFast($files, $name)
				endif
			endif
		wend
		FileClose($find)
	endif
	if not $recurse then return
	$find = FileFindFirstFile($dir & "\*")
	if $find = -1 then return
	while true
		local $sub_name = FileFindNextFile($find)
		if @error then exitloop
		if $sub_name = "." or $sub_name = ".." then continueloop
		local $sub_full = $dir & "\" & $sub_name
		if StringInStr(FileGetAttrib($sub_full), "D") and FolderSyncRelDepth(StringTrimLeft($sub_full, StringLen($folder)+1)) <= $FOLDER_SYNC_MAX_DEPTH then ArrayAppendFast($stack, $sub_full)
	wend
	FileClose($find)
endfunc




; GetOverwriteFlag()
;
; Translates a user overwrite flag to a FileCopy/DirCopy flag.
;
;	1 / true (and other true-words) => overwrite, 0 / false => no overwrite.
;	Numbers pass through untouched (so combined flags keep working).
;	Use "-" (or leave it out) to keep the default.
;
func GetOverwriteFlag($flag_text)
	local $clean = StringLower(StringStripWS($flag_text, $STR_STRIP_ENDS))
	if $clean = "" then return $FLAG_NO_OVERWRITE
	if $clean = "1" then return $FLAG_OVERWRITE
	if $clean = "0" then return $FLAG_NO_OVERWRITE
	if BoolWord($clean, true) then return $FLAG_OVERWRITE
	if BoolWord($clean, false) then return $FLAG_NO_OVERWRITE
	if StringIsInt($clean) then return Int($clean)
	return $flag_text
endfunc



; Copy a file with FileCopy(), or move it with FileMove() when the FileMove()
; command sets $del_src. The third (pipe) slot is the overwrite flag: 1/true to
; overwrite, 0/false to keep, "-" keeps the default. Needs source AND target.
func DoFileCopy(byref $command, $del_src=false)

	TrimCommandLine($command)

	debug("DoFileCopy()   -------------------------------------------------->", @ScriptLineNumber, 3)

	$command = StringSplit($command, "|")
	if $command[0] < 2 then return false
	debugPrintArray($command, "$command:", @ScriptLineNumber, 3)

	local $source = $command[1]
	local $target = $command[2]

	debug("$source: =>" & $source & "<=", @ScriptLineNumber, 2)
	debug("$target: =>" & $target & "<=", @ScriptLineNumber, 2)

	local $flag = $FLAG_NO_OVERWRITE
	if $command[0] > 2 and $command[3] <> "-" then $flag = GetOverwriteFlag($command[3])

	MakeTheParents($target)

	if $del_src then
		debug("MOVING: =>" & $source & "<= to =>" & $target & "<=", @ScriptLineNumber, 2)
		return FileMove($source, $target, $flag)
	else
		debug("COPYING: =>" & $source & "<= to =>" & $target & "<=", @ScriptLineNumber, 2)
		return FileCopy($source, $target, $flag)
	endif
endfunc




; FolderCopy()
;
; Copy/Move a Folder.
;
; Copy a folder with DirCopy(), or move it with DirMove() when the calling
; FolderMove() command sets $del_src. The third pipe slot is the overwrite 
; flag: 1/true to overwrite, 0/false to keep, "-" keeps the default setting. 
; Needs source AND target.
;
;	FolderCopy(c:\Path\To\Source|C:\Path\To\Target)
;
; To Move a folder, set the second parameter to true.
; Overwrite flag accepts 1/true (overwrite) or 0/false. Use "-" to keep the default.
;
func FolderCopy(byref $command, $del_src=false)

	TrimCommandLine($command)

	debug("FolderCopy()   ------------------------------------------------>", @ScriptLineNumber, 3)

	$command = StringSplit($command, "|")
	if $command[0] < 2 then return false
	debugPrintArray($command, "$command:", @ScriptLineNumber, 3)

	local $source_path = $command[1]
	CRT($source_path)

	local $target_path = $command[2]
	CRT($target_path)

	local $flag = $FLAG_NO_OVERWRITE
	if $command[0] > 2 and $command[3] <> "-" then $flag = GetOverwriteFlag($command[3])

	if $del_src then
		debug("MOVING: =>" & $source_path & "<= to =>" & $target_path & "<=", @ScriptLineNumber, 2)
		return DirMove($source_path, $target_path, $flag)
	else
		debug("COPYING: =>" & $source_path & "<= to =>" & $target_path & "<=", @ScriptLineNumber, 2)
		return DirCopy($source_path, $target_path, $flag)
	endif
endfunc




; Rename().
;
; Rename a file or a folder.
;
;
; Sentinel command version
;
;	Rename(@Random|10)
;
; For a numeric sequence do:
;
;	Rename(@Sequence)
;
; For a time and/or date stamp do:
;
;	Rename(@Stamp)
;
;
; Regular rename:
;
;	Rename(C:\Path\To\Old.txt|Existing.txt|true)
;	Rename(@DroppedItem|@Random|true|6)
;
; To keep the original name and add text before the extension, prefix any
; target with @Append. A generator name resolves like its standalone
; namesake (optional length follows); anything else appends literally:
;
;	Rename(@DroppedItem|@Append@Random|true|18)
;	Rename(@DroppedItem|@Append_sorted|true)
;
; $command is a pipe-delimited string of parameters.
; Rename() requires at least 2 parameters; the original file (full) path
; and a target path/name. The optional third parameter tells KeyBind to
; overwrite files. The optional 4th parameter is the character length/padding for
; the special @Random and @Sequence instructions.
;
func Rename(byref $command, $create_only=false)

	TrimCommandLine($command)

	debug("Rename()   ---------------------------------------------------->", @ScriptLineNumber, 3)

	$command = StringSplit($command, "|")
	if $command[0] < 2 then return SetError(1, 0, false)
	debugPrintArray($command, "$command:", @ScriptLineNumber, 3)

	local $source_path = $command[1]
	CRT($source_path)

	local $target_path = $command[2]
	CRT($target_path)

	debug("$source_path: =>" & $source_path & "<=", @ScriptLineNumber, 2)
	debug("$target_path: =>" & $target_path & "<=", @ScriptLineNumber, 2)

	local $params = 12
	if $command[0] > 3 and $command[4] <> "-" then $params = $command[4]
	debug("$params: =>" & $params & "<=", @ScriptLineNumber, 2)

	switch StringLower($target_path)
		case "@Sequence"
			$target_path = MakeSequenceName($source_path, $params)

		case "@Random"
			$target_path = MakeRandomName($source_path, $params)

		case "@StampDate"
			$target_path = MakeTimeStampName($source_path, 2)

		case "@StampTime"
			$target_path = MakeTimeStampName($source_path, 3)

		case "@Stamp"
			$target_path = MakeTimeStampName($source_path, $params)

		; Simple basename supplied.
		case else
			if StringLower(StringLeft($target_path, 7)) = "@append" then
				local $append_len = 0
				if $command[0] > 3 then $append_len = Number($command[4])
				$target_path = MakeAppendName($source_path, MakeAppendText($source_path, StringTrimLeft($target_path, 7), $append_len))
			elseif not StringInStr($target_path, "\") then
				$target_path = GetParent($source_path) & "\" & $target_path
			endif
	endswitch

	debug("$source_path: =>" & $source_path & "<=", @ScriptLineNumber, 2)
	debug("$target_path: =>" & $target_path & "<=", @ScriptLineNumber, 2)

	; Called from within DoSentinelAction().
	if $create_only then return $target_path

	local $err
	local $flag = $FLAG_NO_OVERWRITE
	if $command[0] > 2 and $command[3] <> "-" then $flag = GetOverwriteFlag($command[3])

	; A rename never creates folders: keep overwrite, drop the rest.
	if StringIsInt($flag) then $flag = BitAND(Int($flag), $FLAG_OVERWRITE)

	if IsDir($source_path) then
		$err = DirMove($source_path, $target_path, $flag)
	else
		$err = FileMove($source_path, $target_path, $flag)
	endif

	if $err then return SetError(0, 0, $target_path)
	return SetError(1, 0, false)
endfunc




; Turn an @Append target into the text to append. A generator name behaves
; like its standalone namesake; anything else appends literally.
;
func MakeAppendText($file, $spec, $gen_param=0)

	if StringLeft($spec, 1) <> "@" then return $spec
	local $generated = ""

	switch StringLower($spec)
		case "@Random"
			$generated = MakeRandomName($file, $gen_param)
		case "@Sequence"
			$generated = MakeSequenceName($file, $gen_param)
		case "@StampDate"
			$generated = MakeTimeStampName($file, 2)
		case "@StampTime"
			$generated = MakeTimeStampName($file, 3)
		case "@Stamp"
			$generated = MakeTimeStampName($file, $gen_param)
	endswitch

	if $generated = "" then
		debug("Unknown @Append generator: =>" & $spec & "<=", @ScriptLineNumber, 1)
		return ""
	endif

	return CleanName($generated)
endfunc



; Create a filename as part of a numeric sequence.
;
func MakeSequenceName($old_name, $parameters)

	debug("MakeSequenceName()   ------------------------------------------>", @ScriptLineNumber, 3)

	local $sequence_name
	if not $parameters then $parameters = 1
	$parameters = printf("%02i", $parameters)	; $parameters = 2::	1 => 01
	$sequence_name = StringReplace($old_name, CleanName($old_name), printf("%" & $parameters & "i", $sequence_count))
	$sequence_count += 1

	debug("@Sequence NEW sequence_name: =>" & $sequence_name & "<=", @ScriptLineNumber, 2)
	return $sequence_name
endfunc




; Create a Pseudo-Random Name.
;
; Supply the full path to a file (1st param) and the length of the name you
; require (param 2). The default is 12 characters.
;
; If it came from a Sentinel Command, the original command would have
; looked like this:
;
;	Rename(@Random|10).
;
; If it came from a regular Rename(), like this.
;
;	Rename(<Some file path>|@Random|true|10)
;
; By the time it gets here we have a path and an integer.
;
func MakeRandomName($old_name, $parameters)
	debug("MakeRandomName()   -------------------------------------------->", @ScriptLineNumber, 3)
	local $random_name
	if not $parameters then $parameters = 12
	$random_name = StringReplace($old_name, CleanName($old_name), MakeRandomString($parameters, Execute($random_seed)))
	debug("@Random NEW random_name: =>" & $random_name & "<=", @ScriptLineNumber, 2)
	$last_random = $random_name
	return $random_name
endfunc




; Create a name based on the current timestamp.	Rename(@Stamp|3)
func MakeTimeStampName($old_name, $parameters=1)

	debug("MakeTimeStampName()   ----------------------------------------->", @ScriptLineNumber, 3)

	local $date = StringReplace(GetUserDate(), "/", "-")
	local $time = StringReplace(_NowTime(), ":", ".")
	local $timestamp_name = ""

	debug("$date: =>" & $date & "<=", @ScriptLineNumber, 2)
	debug("$time: =>" & $time & "<=", @ScriptLineNumber, 2)

	switch $parameters
		case -1
			$timestamp_name = $old_name & "_"
			continuecase

		case 1
			$timestamp_name &= $date & "_" & $time

		case -2
			$timestamp_name = $old_name & "_"
			continuecase

		case 2
			$timestamp_name &= $date

		case -3
			$timestamp_name = $old_name & "_"
			continuecase

		case 3
			$timestamp_name &= $time

		case else
			$timestamp_name &= $date & $time
	endswitch

	$timestamp_name = StringReplace($old_name, CleanName($old_name), $timestamp_name)

	debug("NEW TimeStamp Name: =>" & $timestamp_name & "<=", @ScriptLineNumber, 2)
	return $timestamp_name
endfunc




; How many unique-name attempts MADUNE gets before handing over to the failure routine.
; Random renames scale with the requested name length, 3 attempts per character,
; so Rename(@Random|12) tries 36 times. Anything else keeps the old cap.
;
func MaxRenameAttempts($command_type, $my_task, $my_params)
	local const $RANDOM_ATTEMPTS_PER_CHAR = 3
	local const $DEFAULT_RANDOM_LENGTH = 12
	local const $DEFAULT_MAX_ATTEMPTS = 32
	local $is_random = false
	local $random_length = 0
	if $command_type = "MoveTo" then
		local $prev_command = $previous_sentinel_task
		local $prev_action = ""
		local $prev_params = ""
		PrepareCommandLine($prev_command, $prev_action, $prev_params)
		if $prev_action = "rename" and StringLower($prev_command) <> "@sequence" and StringLower($prev_command) <> "@stamp" then
			$is_random = true
			$random_length = Int($prev_params)
		endif
	elseif StringLower($my_task) <> "@sequence" and StringLower($my_task) <> "@stamp" then
		$is_random = true
		$random_length = Int($my_params)
	endif
	if not $is_random then return $DEFAULT_MAX_ATTEMPTS
	if not $random_length then $random_length = $DEFAULT_RANDOM_LENGTH
	return $RANDOM_ATTEMPTS_PER_CHAR*$random_length
endfunc


; Make A Damn Unique Name Eh!

; Either rename failed because another file of the same name exists in the
; Sentinel folder or MoveTo failed because the target file name already exists
; in the target folder. If you are trying to MoveTo() and /previously/ renamed,
; this function will keep trying rename combinations, using your previous
; command parameters, until it finds a unique target.
;
func MADUNE(byref $command_type, byref $my_old_file, byref $my_task, byref $my_params)

	debug("MADUNE()   ---------------------------------------------------->", @ScriptLineNumber, 3)

	local $attempt_count = 1
	local $max_attempts = MaxRenameAttempts($command_type, $my_task, $my_params)
	local $my_new_file

	while true
		debug("MADUNE()   ---------------------------------------------------->", @ScriptLineNumber, 3)
		debug("$command_type: =>" & $command_type & "<=", @ScriptLineNumber, 5)

		switch $command_type
			case "rename"
				switch StringLower($my_task)
					case "@Sequence"
						$my_new_file = MakeSequenceName($my_old_file, $my_params)

					case "@Stamp"
						$my_new_file = MakeTimeStampName($my_old_file, $my_params)

					case else ; "@Random"
						$my_new_file = MakeRandomName($my_old_file, $my_params)
				endswitch

			case "MoveTo"
				;	$my_task is the target path
				;	$my_params is empty (we'll use it for previous params, if required)

				;	$my_previous_command 	=>	"@Random"
				;	$my_previous_action		=>	"rename"
				;	$my_params 				=>	"15"

				; IF we previously renamed this file and are now attempting to
				; move it, we should try another rename operation.

				; Prepare $previous_sentinel_task.
				local $my_previous_command = $previous_sentinel_task
				local $my_previous_action
				local $my_prev_params
				PrepareCommandLine($my_previous_command, $my_previous_action, $my_prev_params)

				switch $my_previous_action
					case "rename"
						switch StringLower($my_previous_command)
							case "@Sequence"
								$my_new_file = MakeSequenceName($my_task & "\" & Basename($my_old_file), $my_prev_params)

							case else ; random.
								$my_new_file = MakeRandomName($my_task & "\" & Basename($my_old_file), $my_prev_params)
						endswitch

					case else
					; Nothing we can do here.
					; We have no right to assume the user wants a rename operation.
					return SetError($SENTINEL_ERROR_COLLISION, $SENTINEL_ERROR_COLLISION, -9)
				endswitch
		endswitch

		debug("$my_new_file: =>" & $my_new_file & "<=", @ScriptLineNumber, 5)

		; Okay, let's test that new name and see if it's unique.
		if FileExists($my_new_file) = 0 then
			debug("GOT UNIQUE FILE TARGET! ==>" & $my_new_file & "<=", @ScriptLineNumber, 6)
			return $my_new_file ; at last!
		endif

		; Damn! Try again.
		debug("FAILED ATTEMPT No. " &$attempt_count& ": $my_new_file: =>" &$my_new_file& "<=", @ScriptLineNumber, 6)
		$attempt_count += 1
		if $attempt_count > $max_attempts then exitloop
	wend

	debug("@error: MADUNE() can't rename =>" & $my_old_file & "<=", @ScriptLineNumber, 1)
	return SetError($SENTINEL_ERROR_RENAME, $SENTINEL_ERROR_RENAME, -9) ; oh shit!
endfunc




; Delete()
;
; Delete a file or a folder.
;
;	Delete(File/Directory|<recursive>)
;
; Affirmative words (1, yes, on, true) delete folders recursively;
; "-" or negative words keep the default (non-recursive). Anything
; else is refused without deleting.
;
func Delete(byref $command)

	TrimCommandLine($command)

	debug("Delete()   ---------------------------------------------------->", @ScriptLineNumber, 3)

	$command = StringSplit($command, "|")
	if not $command[0] then return false
	debugPrintArray($command, "$command:", @ScriptLineNumber, 3)

	local $file_path = $command[1]
	debug("$file_path: =>" & $file_path & "<=", @ScriptLineNumber, 2)

	local $flag = 0
	if $command[0] > 1 and $command[2] <> "-" then
		local $recursive = ParseCommandBool($command[2])
		if $recursive = $STATE_INVALID then return false
		if $recursive = $ON then $flag = 1
	endif

	if IsDir($file_path) then
		return DirRemove($file_path, $flag)
	else
		return FileDelete($file_path)
	endif
endfunc




; Recycle()
;
; Send a file or folder to the Recycle Bin.
;
;	Recycle(C:\Path\To\File.txt)
;	Recycle(C:\Path\To)
;	Recycle(C:\Path\To\*.txt)
;
func Recycle(byref $file_path)
	TrimCommandLine($file_path)
	debug("Recycle()   --------------------------------------------------->", @ScriptLineNumber, 3)
	CRT($file_path)
	debug("$file_path: =>" & $file_path & "<=", @ScriptLineNumber, 2)
	return FileRecycle($file_path)
endfunc




func ______________________________FOLDER_SYNC()
endfunc


; FolderSync() mirrors one folder onto another in a second KeyBind
; process, so this one never waits. The call hands the whole job to a
; detached worker and returns at once. You get a 100% mirror: missing
; files and folders are created, changed files copy over, and target
; files and folders gone from the source are deleted, files first so
; the folders they leave behind are visibly empty. Reads
; FolderSync(source|target[|option...]) with full detokenizing, so
; FolderSync(@InDir|@InMirror) works. Options are plain words in any
; order and you can stack them: "newonly" only adds missing files and
; never touches existing ones (old target files still get deleted),
; "nodelete" skips every deletion, and "report" changes nothing and
; instead hands a background job to a worker that saves the full list
; of what the sync would do to your Server folder, then asks if you
; want to read it. Data out: true once the worker is started, or false
; when the shape is wrong, the source is no folder, or the folders
; overlap, including any live worker's folders. Runs from DoActionStep(), beside FolderCopy().
;
func FolderSync(byref $command)
	TrimCommandLine($command)
	debug("FolderSync()   ------------------------------------------------>", @ScriptLineNumber, 3)
	local $parts = StringSplit($command, "|", $STR_ENTIRESPLIT)
	if $parts[0] < 2 then return SetError($FOLDER_SYNC_ERROR_PARAMETERS, 0, false)
	local $source = FolderSyncTidyPath($parts[1])
	local $target = FolderSyncTidyPath($parts[2])
	local $newonly = false
	local $nodelete = false
	local $report = false
	for $i = 3 to $parts[0]
		local $word = StringLower(StringStripWS($parts[$i], $STR_STRIP_ENDS))
		if $word = "" or $word = "-" then continueloop
		switch $word
			case "newonly"
				$newonly = true
			case "nodelete"
				$nodelete = true
			case "report"
				$report = true
			case else
				return SetError($FOLDER_SYNC_ERROR_PARAMETERS, 0, false)
		endswitch
	next
	if $source = "" or not FileExists($source) or not IsDir($source) then return SetError($FOLDER_SYNC_ERROR_SOURCE, 0, false)
	if $target = "" then return SetError($FOLDER_SYNC_ERROR_TARGET, 0, false)
	if FolderSyncPathsOverlap($source, $target) then return SetError($FOLDER_SYNC_ERROR_OVERLAP, 0, false)
	for $i = 1 to $folder_sync_workers[0]
		local $live = StringSplit($folder_sync_workers[$i], "|", $STR_ENTIRESPLIT)
		if $live[0] < 4 or not ProcessExists($live[1]) then continueloop
		if StringLower($live[2]) = StringLower($source) and StringLower($live[3]) = StringLower($target) then return true
		if FolderSyncPathsOverlap($target, $live[3]) then return SetError($FOLDER_SYNC_ERROR_OVERLAP, 0, false)
		if FolderSyncPathsOverlap($target, $live[2]) then return SetError($FOLDER_SYNC_ERROR_OVERLAP, 0, false)
		if FolderSyncPathsOverlap($source, $live[3]) then return SetError($FOLDER_SYNC_ERROR_OVERLAP, 0, false)
	next
	return FolderSyncSpawnWorker($source, $target, $newonly, $nodelete, $report)
endfunc


; Cleans a sync folder path for comparing and joining. You get blanks
; and forward slashes fixed and trailing backslashes dropped, except a
; drive root like C:\ keeps its own. Data in: the raw path. Data out:
; the cleaned path. Used by FolderSync() for both folders.
;
func FolderSyncTidyPath($path)
	$path = StringStripWS($path, $STR_STRIP_ENDS)
	$path = StringReplace($path, "/", "\")
	while StringRight($path, 1) = "\" and StringLen($path) > 3
		$path = StringTrimRight($path, 1)
	wend
	return $path
endfunc


; Tells whether two sync folders are the same folder or one sits inside
; the other, in which case a mirror would eat its own tail. Both paths
; resolve through the filesystem so junctions and symlinks compare by
; destination, then each is compared with exactly one trailing
; separator so a drive root matches its children. You get true when
; syncing must not run, false when the pair is safe. Data in: both
; cleaned folders. Runs from FolderSync(), beside FolderSyncTidyPath().
;
func FolderSyncPathsOverlap($source, $target)
	local $separator = "\"
	local $full_source = FolderSyncFinalPath($source)
	local $full_target = FolderSyncFinalPath($target)
	$full_source = StringReplace($full_source, "/", $separator)
	while StringRight($full_source, 1) = $separator and StringLen($full_source) > StringLen($separator)
		$full_source = StringTrimRight($full_source, StringLen($separator))
	wend
	$full_source &= $separator
	$full_target = StringReplace($full_target, "/", $separator)
	while StringRight($full_target, 1) = $separator and StringLen($full_target) > StringLen($separator)
		$full_target = StringTrimRight($full_target, StringLen($separator))
	wend
	$full_target &= $separator
	local $low_source = StringLower($full_source)
	local $low_target = StringLower($full_target)
	if $low_source = $low_target then return true
	if StringLeft($low_target, StringLen($low_source)) = $low_source then return true
	if StringLeft($low_source, StringLen($low_target)) = $low_target then return true
	return false
endfunc


; Canonical on-disk path of a folder with junctions and symbolic links
; resolved. The nearest existing ancestor resolves through the
; filesystem and any missing tail is re-appended, so new targets
; compare by where they will actually live. Falls back to the
; normalized input when nothing on the path exists. Used by the
; overlap check, beside FolderSyncTidyPath().
;
func FolderSyncFinalPath($path)
	local $full = _WinAPI_GetFullPathName($path)
	if @error or $full = "" then $full = $path
	while StringRight($full, 1) = "\" and StringLen($full) > 3
		$full = StringTrimRight($full, 1)
	wend
	local $tail = ""
	local $probe = $full
	while true
		if $probe = "" or FileExists($probe) then exitloop
		if StringRegExp($probe, "^[A-Za-z]:\\$") then exitloop
		if StringRegExp($probe, "^\\\\[^\\]+\\[^\\]+$") then exitloop
		local $cut = StringInStr($probe, "\", 0, -1)
		if $cut < 1 then return $full
		local $part = StringMid($probe, $cut + 1)
		if $tail = "" then
			$tail = $part
		else
			$tail = $part & "\" & $tail
		endif
		if $cut = 3 and StringRegExp($probe, "^[A-Za-z]:\\") then
			$probe = StringLeft($probe, 3)
			exitloop
		endif
		$probe = StringLeft($probe, $cut - 1)
	wend
	if $probe = "" then return $full
	local $handle = _WinAPI_CreateFileEx($probe, $OPEN_EXISTING, $GENERIC_READ, BitOR($FILE_SHARE_READ, $FILE_SHARE_WRITE, $FILE_SHARE_DELETE), $FILE_FLAG_BACKUP_SEMANTICS)
	if @error or not $handle then return $full
	local $final = _WinAPI_GetFinalPathNameByHandleEx($handle)
	_WinAPI_CloseHandle($handle)
	if @error or $final = "" then return $full
	if StringLeft($final, 8) = "\\?\UNC\" then
		$final = "\\" & StringMid($final, 9)
	elseif StringLeft($final, 4) = "\\?\" then
		$final = StringMid($final, 5)
	endif
	if $tail <> "" then
		if StringRight($final, 1) <> "\" then $final &= "\"
		$final &= $tail
	endif
	return $final
endfunc


; Counts the folders deep a relative path sits, so the scan can stop
; before a folder loop sends it round forever. You get 0 for a top
; level name, 1 for one folder down, and so on. Data in: the path
; relative to its tree root. Used by the sync scan, beside
; FolderSyncScanOneDir().
;
func FolderSyncRelDepth($rel)
	return UBound(StringSplit($rel, "\")) - 2
endfunc


; Hands one job to a detached worker process and returns, leaving
; this process free. You get a job file in the temp folder, a second
; KeyBind running it, and the worker tracked for the tray indicator.
; A job whose source vanished while handing over is dropped with a
; debug line. Data out: true when a worker started, false otherwise.
; Runs from FolderSync(), beside FolderSyncTrackWorkers().
;
func FolderSyncSpawnWorker($source, $target, $newonly, $nodelete, $report)
	if not $folder_sync_cleaned then
		$folder_sync_cleaned = true
		FolderSyncCleanHandoffs()
	endif
	$folder_sync_job_seq += 1
	local $job_file = KeyBindTempDir() & "\FolderSync_" & $folder_sync_job_seq & ".job.ini"
	IniWrite($job_file, "job", "source", $source)
	IniWrite($job_file, "job", "target", $target)
	IniWrite($job_file, "job", "newonly", Int($newonly))
	IniWrite($job_file, "job", "nodelete", Int($nodelete))
	IniWrite($job_file, "job", "report", Int($report))
	IniWrite($job_file, "job", "ini", $ini_path)
	if not FileExists($source) or not IsDir($source) then
		debug("FolderSync() source is gone, job dropped: =>" & $source & "<=", @ScriptLineNumber, 1)
		FileDelete($job_file)
		return false
	endif
	local $pid = Run('"' & $me_app & '" /foldersync "' & $job_file & '"')
	if not $pid then
		debug("FolderSync() could not start its worker.", @ScriptLineNumber, 1)
		FileDelete($job_file)
		return false
	endif
	ArrayAdd($folder_sync_workers, $pid & "|" & $source & "|" & $target & "|" & $job_file & ".done")
	debug("FolderSync() worker started: =>" & $source & "<= to =>" & $target & "<=", @ScriptLineNumber, 2)
	return true
endfunc


; Watches the tracked workers for almost nothing: one live check per
; worker per pass. You get dead workers forgotten (their counts shown
; in a tray tip when they finished a mirror), handoff files removed,
; and the tray tip swapped while any worker lives. A worker that left
; no done file never finished, which earns a debug line instead of a
; tip. Runs from CheckStuff() while workers are tracked, beside
; DispatchPendingWheel().
;
func FolderSyncTrackWorkers()
	if not $folder_sync_workers[0] then return false
	local $i = 1
	while $i <= $folder_sync_workers[0]
		local $tracked = StringSplit($folder_sync_workers[$i], "|", $STR_ENTIRESPLIT)
		if $tracked[0] >= 4 and ProcessExists($tracked[1]) then
			$i += 1
			continueloop
		endif
		if $tracked[0] >= 4 then
			if FileExists($tracked[4]) then
				local $verb = "finished"
				if Int(KeyBindIniRead($tracked[4], "done", "cancelled", 0)) then
					$verb = "cancelled"
				elseif Int(KeyBindIniRead($tracked[4], "done", "errors", 0)) then
					$verb = "incomplete"
				endif
				DisplayTooltipMessage("FolderSync " & $verb & ": " & Int(KeyBindIniRead($tracked[4], "done", "copied", 0)) & " copied, " & _
					Int(KeyBindIniRead($tracked[4], "done", "skipped", 0)) & " already matched, " & _
					Int(KeyBindIniRead($tracked[4], "done", "made", 0)) & " folders created, " & _
					(Int(KeyBindIniRead($tracked[4], "done", "deleted", 0)) + Int(KeyBindIniRead($tracked[4], "done", "removed", 0))) & " deleted, " & _
					Int(KeyBindIniRead($tracked[4], "done", "errors", 0)) & " errors.", 3000, $TIP_TITLE)
				FileDelete($tracked[4])
			else
				debug("FolderSync() worker left no done file.", @ScriptLineNumber, 1)
			endif
			FileDelete(StringTrimRight($tracked[4], 5))
		endif
		for $j = $i + 1 to $folder_sync_workers[0]
			$folder_sync_workers[$j-1] = $folder_sync_workers[$j]
		next
		$folder_sync_workers[0] -= 1
		redim $folder_sync_workers[$folder_sync_workers[0]+1]
	wend
	if $folder_sync_workers[0] and not $folder_sync_tipped then
		$folder_sync_tipped = true
		if not $recorder_active then TraySetToolTip("KeyBind" & $MSG_LF & "Syncing folders in the background.")
	elseif not $folder_sync_workers[0] and $folder_sync_tipped then
		$folder_sync_tipped = false
		if not $recorder_active then TraySetToolTip($my_name & $MSG_LF & "Left-click to suspend/resume KeyBind's operation" & $MSG_LF & "Right-click to bring up the tray menu.")
	endif
	return $folder_sync_workers[0] > 0
endfunc


; Deletes stale FolderSync handoff files from an earlier session, so a
; dead worker's leftovers never confuse this one. Runs once from
; FolderSyncSpawnWorker().
;
func FolderSyncCleanHandoffs()
	local $find = FileFindFirstFile(KeyBindTempDir() & "\FolderSync_*.job.ini*")
	if $find = -1 then return false
	while true
		local $name = FileFindNextFile($find)
		if @error then exitloop
		FileDelete(KeyBindTempDir() & "\" & $name)
	wend
	FileClose($find)
	return true
endfunc


; Asks whether to read the finished report, the same question every
; report ends with. You get the report opened in your preferred editor
; when you pick View Report. Checking the remember box replays your
; answer on its own from then on. A missing report file only earns a
; debug line. Data in: the saved report path. Runs from the worker
; process, beside FolderSyncWorkerWriteReport().
;
func FolderSyncOfferReport($report_path)
	if $report_path = "" or not FileExists($report_path) then
		debug("FolderSync() report never landed.", @ScriptLineNumber, 1)
		return false
	endif
	debug("FolderSync() report saved: =>" & $report_path & "<=", @ScriptLineNumber, 2)
	local $view[3] = [2, "View Report", "Close"]
	local $picked = UserDialog("KeyBind FolderSync()", "Folder Sync Complete!" & $MSG_LF & "Do you wish to view the report?", $view, default, default, 0, true, true, true, _
		"", "", "", $ini_path, $my_name, true, true, "", 0, 0, 2, "Don't ask about FolderSync reports again.")
	if $picked = 1 then OpenSomething($report_path)
	return true
endfunc


; Shows this worker's own tray icon, so you can tell it apart from the
; main KeyBind icon. The lone menu item stops the sync cleanly. Only
; the worker process ever runs this.
;
func FolderSyncWorkerTray()
	local $icon = KeyBindTempDir() & "\KeyBindWorker.ico"
	if not FileExists($icon) then FileInstall("Resources\KeyBindWorker.ico", $icon)
	TraySetIcon($icon)
	TrayCreateItem("Exit Sync")
	TrayItemSetOnEvent(-1, "FolderSyncWorkerQuit")
	TraySetToolTip(FolderSyncWorkerTip(0))
	TraySetState($TRAY_ICONSTATE_SHOW)
endfunc


; Builds the worker tray text: which command this worker is running
; plus its estimated completion. Data in: the percent so far. Runs
; from FolderSyncWorkerTray() and FolderSyncWorkerNoteDone().
;
func FolderSyncWorkerTip($pct)
	return "KeyBind Folder Sync" & @LF & "Source: " & $folder_sync_source & @LF & "Target: " & $folder_sync_target & @LF & $pct & "% Complete"
endfunc


; Records finished work and refreshes the tray percent, but only when
; the number moved, so 100,000 files do not mean 100,000 tooltip
; writes. Data in: how many items just finished. Data out: the shown
; percent. Runs from the sync and report steps, beside FolderSyncTip().
;
func FolderSyncWorkerNoteDone($count=1)
	$folder_sync_done_count += $count
	local $pct = 100
	if $folder_sync_total > 0 then
		$pct = Int($folder_sync_done_count * 100 / $folder_sync_total)
		if $pct > 100 then $pct = 100
	endif
	if $pct = $folder_sync_last_pct then return $pct
	$folder_sync_last_pct = $pct
	TraySetToolTip(FolderSyncWorkerTip($pct))
	return $pct
endfunc


; Writes the done file beside the job file, carrying every tally and
; whether the job was cancelled. Closing any open copy first keeps a
; stopped file intact on disk. Data in: true when Exit Sync cut the
; job short. Runs from FolderSyncWorkerMain() and FolderSyncWorkerQuit().
;
func FolderSyncWorkerWriteDone($cancelled)
	FolderSyncCloseCopy("", false)
	IniWrite($folder_sync_done_file, "done", "cancelled", Int($cancelled))
	IniWrite($folder_sync_done_file, "done", "made", $folder_sync_made)
	IniWrite($folder_sync_done_file, "done", "copied", $folder_sync_copied)
	IniWrite($folder_sync_done_file, "done", "skipped", $folder_sync_skipped)
	IniWrite($folder_sync_done_file, "done", "deleted", $folder_sync_deleted)
	IniWrite($folder_sync_done_file, "done", "removed", $folder_sync_removed)
	IniWrite($folder_sync_done_file, "done", "errors", $folder_sync_errors)
	IniWrite($folder_sync_done_file, "done", "report", $folder_sync_report_path)
	return true
endfunc


; Stops the sync from the worker tray menu. You get the open file
; closed, the tallies so far saved as cancelled, and the worker gone,
; with the destination untouched and the unfinished sibling deleted,
; so the next run recopies the file. Only the worker process ever runs
; this.
;
func FolderSyncWorkerQuit()
	FolderSyncWorkerWriteDone(true)
	FileDelete($folder_sync_job_file)
	exit
endfunc


; Runs one job file to completion, then the process leaves. You get
; the target synced, or the full report saved and offered, with the
; tallies written to the done file beside the job file. The main process
; hands over its absolute ini path in the job file, since this process
; never runs the startup lines that build it; without that every
; preference read would fall back to defaults. Nothing else here
; touches the user ini or any hooks; it shows its own tray icon
; instead of the main one. Data in: the job file path from the
; /foldersync switch. Data out: true when the job finished without
; errors.
;
func FolderSyncWorkerMain($job_file)
	$folder_sync_job_file = $job_file
	$ini_path = KeyBindIniRead($job_file, "job", "ini", $ini_path)
	$folder_sync_source = KeyBindIniRead($job_file, "job", "source", "")
	$folder_sync_target = KeyBindIniRead($job_file, "job", "target", "")
	$folder_sync_newonly = Int(KeyBindIniRead($job_file, "job", "newonly", 0)) <> 0
	$folder_sync_nodelete = Int(KeyBindIniRead($job_file, "job", "nodelete", 0)) <> 0
	$folder_sync_report = Int(KeyBindIniRead($job_file, "job", "report", 0)) <> 0
	$folder_sync_done_file = $job_file & ".done"
	$folder_sync_report_path = ""
	$folder_sync_build_stage = 0
	$folder_sync_report_lines[0] = 0
	redim $folder_sync_report_lines[64]
	$folder_sync_source_files[0] = 0
	$folder_sync_source_dirs[0] = 0
	$folder_sync_target_files[0] = 0
	$folder_sync_target_dirs[0] = 0
	redim $folder_sync_source_files[64]
	redim $folder_sync_source_dirs[64]
	redim $folder_sync_target_files[64]
	redim $folder_sync_target_dirs[64]
	if UBound($folder_sync_dirs) < 2 then redim $folder_sync_dirs[64]
	$folder_sync_copy_open = false
	$folder_sync_copy_read = -1
	$folder_sync_copy_write = -1
	$folder_sync_copy_left = 0
	$folder_sync_copy_size = 0
	$folder_sync_copy_time = ""
	$folder_sync_copy_target = ""
	$folder_sync_copy_temp = ""
	$folder_sync_known_files = 0
	$folder_sync_known_dirs = 0
	$folder_sync_made = 0
	$folder_sync_copied = 0
	$folder_sync_skipped = 0
	$folder_sync_deleted = 0
	$folder_sync_removed = 0
	$folder_sync_errors = 0
	$folder_sync_scan_failed = false
	if FileExists($folder_sync_source) and IsDir($folder_sync_source) then
		FolderSyncWorkerTray()
		if not $folder_sync_report and not FileExists($folder_sync_target) then DirCreate($folder_sync_target)
		$folder_sync_dirs[0] = 1
		$folder_sync_dirs[1] = $folder_sync_source
		$folder_sync_dir_index = 1
		while not FolderSyncScanStep($folder_sync_source, true)
		wend
		; A missing target root is valid; report mode offers its creation below.
		if ($folder_sync_report or not $folder_sync_nodelete) and FileExists($folder_sync_target) then
			$folder_sync_dirs[0] = 1
			$folder_sync_dirs[1] = $folder_sync_target
			while not FolderSyncScanStep($folder_sync_target, false)
			wend
		endif
		redim $folder_sync_source_files[$folder_sync_source_files[0]+1]
		redim $folder_sync_source_dirs[$folder_sync_source_dirs[0]+1]
		redim $folder_sync_target_files[$folder_sync_target_files[0]+1]
		redim $folder_sync_target_dirs[$folder_sync_target_dirs[0]+1]
		if $folder_sync_scan_failed then
			ArrayAppendFast($folder_sync_report_lines, "Deletions skipped: the source scan did not finish.")
			debug("FolderSync() scan incomplete, deletions skipped.", @ScriptLineNumber, 1)
		endif
		$folder_sync_total = $folder_sync_source_files[0] + $folder_sync_source_dirs[0] + $folder_sync_target_files[0] + $folder_sync_target_dirs[0]
		if $folder_sync_report then
			if not FileExists($folder_sync_target) then ArrayAppendFast($folder_sync_report_lines, "CREATE target folder: " & $folder_sync_target)
			if not $folder_sync_nodelete and not $folder_sync_scan_failed then FolderSyncStartDeletes()
			$folder_sync_file_index = 1
			while not FolderSyncReportStep()
			wend
			$folder_sync_report_path = FolderSyncWorkerWriteReport()
		else
			$folder_sync_dir_index = 1
			$folder_sync_file_index = 1
			while not FolderSyncCopyStep()
			wend
			if not $folder_sync_nodelete and not $folder_sync_scan_failed then
				FolderSyncStartDeletes()
				$folder_sync_delete_index = 1
				while not FolderSyncDeleteFilesStep()
				wend
				$folder_sync_delete_index = $folder_sync_target_dirs[0]
				while not FolderSyncDeleteDirsStep()
				wend
			endif
		endif
	else
		$folder_sync_errors += 1
	endif
	FolderSyncWorkerWriteDone(false)
	if $folder_sync_report then FolderSyncOfferReport($folder_sync_report_path)
	FileDelete($job_file)
	return $folder_sync_errors = 0
endfunc


; Records one folder that could not be enumerated, or was cut short by
; depth or link skips. The job scan-failed flag goes on and the error
; tally grows by one, so the delete passes stay off. Data in: the folder
; that failed. Runs from FolderSyncScanOneDir(), beside FolderSyncScanStep().
;
func FolderSyncScanFailed($dir)
	$folder_sync_scan_failed = true
	$folder_sync_errors += 1
	debug("FolderSync() could not scan: =>" & $dir & "<=", @ScriptLineNumber, 1)
endfunc


; Scans a single folder off the stack into the file and folder lists,
; pushing its subfolders for later passes. You get false while folders
; remain and true once the whole tree is listed. A folder that cannot
; be enumerated sets the job scan-failed flag and counts an error, so
; later deletes stay off; the folder itself stays off the stack either
; way. Entries past the depth ceiling and directory links (junctions and
; symlinks, never followed) are skipped instead, and any skip marks the
; scan failed the same way. An empty folder is a clean success. Data in:
; the tree root for relative names, the stack, and the lists to fill,
; source or target. Runs from FolderSyncScanStep().
;
func FolderSyncScanOneDir($root, byref $stack, byref $files, byref $dirs)
	if not $stack[0] then return true
	local $dir = $stack[$stack[0]]
	$stack[0] -= 1
	local $data = DllStructCreate($tagWIN32_FIND_DATA)
	if @error then
		FolderSyncScanFailed($dir)
		return $stack[0] = 0
	endif
	local $handle = _WinAPI_FindFirstFile($dir & "\*", $data)
	if @error then
		if @extended <> $ERROR_FILE_NOT_FOUND or not FileExists($dir) then FolderSyncScanFailed($dir)
		return $stack[0] = 0
	endif
	local $first = true
	local $truncated = false
	while true
		local $name = ""
		if $first then
			$name = DllStructGetData($data, "cFileName")
			$first = false
		elseif _WinAPI_FindNextFile($handle, $data) then
			$name = DllStructGetData($data, "cFileName")
		elseif @extended = $ERROR_NO_MORE_FILES then
			exitloop
		else
			FolderSyncScanFailed($dir)
			exitloop
		endif
		if $name = "." or $name = ".." then continueloop
		local $full = $dir & "\" & $name
		local $rel = StringTrimLeft($full, StringLen($root)+1)
		if FolderSyncRelDepth($rel) > $FOLDER_SYNC_MAX_DEPTH then
			$truncated = true
			continueloop
		endif
		; Directory state comes from the enumeration itself. Links are
		; never followed: a junction cycle would otherwise walk to the
		; depth ceiling instead of ending here.
		local $attrib = DllStructGetData($data, "dwFileAttributes")
		if BitAND($attrib, $FILE_ATTRIBUTE_DIRECTORY) = 0 then
			ArrayAppendFast($files, $rel)
		elseif BitAND($attrib, $FILE_ATTRIBUTE_REPARSE_POINT) <> 0 then
			$truncated = true
		else
			ArrayAppendFast($dirs, $rel)
			ArrayAppendFast($stack, $full)
		endif
	wend
	if $truncated then FolderSyncScanFailed($dir)
	_WinAPI_FindClose($handle)
	return $stack[0] = 0
endfunc


; Scans one step of the named tree for the background pump. You get the
; same true or false FolderSyncScanOneDir() gives, working on the job
; globals. Data in: the tree root and whether it is the source tree.
; Runs from FolderSyncWorkerMain(), beside FolderSyncCopyStep().
;
func FolderSyncScanStep($root, $is_source)
	if $is_source then return FolderSyncScanOneDir($root, $folder_sync_dirs, $folder_sync_source_files, $folder_sync_source_dirs)
	return FolderSyncScanOneDir($root, $folder_sync_dirs, $folder_sync_target_files, $folder_sync_target_dirs)
endfunc


; Tells whether the target file needs (re)writing. You get false when
; the target matches, which under "newonly" means whenever it merely
; exists, else when size and modified stamp both match the source.
; Data in: both full paths. Runs from FolderSyncCopyStep(), beside
; FolderSyncOpenCopy().
;
func FolderSyncNeedsCopy($from, $to)
	if not FileExists($to) then return true
	if $folder_sync_newonly then return false
	if FileGetSize($from) <> FileGetSize($to) then return true
	return FileGetTime($from, 0, 1) <> FileGetTime($to, 0, 1)
endfunc


; Opens one file copy into 1MB pieces, so even a huge file never holds
; the main loop. Bytes go to a sibling temp, never the destination,
; so a failed or cancelled copy leaves the previous file alone. Source
; metadata is checked first and the source is opened even for empty
; files, so an unreadable source fails here instead of installing an
; empty temp later. You get true with the handles, temp path and byte
; count waiting in the job globals, false when the source or temp
; would not open. Data in: both full paths. Runs from
; FolderSyncCopyStep(), beside FolderSyncCopyChunk().
;
func FolderSyncOpenCopy($from, $to)
	MakeTheParents($to)
	$folder_sync_copy_target = $to
	$folder_sync_copy_temp = $to & ".keybind-part-" & @AutoItPID
	FileSetAttrib($folder_sync_copy_temp, "-R")
	$folder_sync_copy_size = FileGetSize($from)
	if @error then
		$folder_sync_copy_target = ""
		$folder_sync_copy_temp = ""
		return false
	endif
	$folder_sync_copy_time = FileGetTime($from, 0, 1)
	if @error then
		$folder_sync_copy_target = ""
		$folder_sync_copy_temp = ""
		return false
	endif
	$folder_sync_copy_left = $folder_sync_copy_size
	$folder_sync_copy_read = FileOpen($from, BitOR($FO_READ, $FO_BINARY))
	if $folder_sync_copy_read = -1 then
		$folder_sync_copy_target = ""
		$folder_sync_copy_temp = ""
		return false
	endif
	if $folder_sync_copy_size = 0 then
		FileClose($folder_sync_copy_read)
		$folder_sync_copy_read = -1
		local $empty = FileOpen($folder_sync_copy_temp, BitOR($FO_OVERWRITE, $FO_BINARY))
		if $empty = -1 then
			$folder_sync_copy_target = ""
			$folder_sync_copy_temp = ""
			return false
		endif
		FileClose($empty)
		return true
	endif
	$folder_sync_copy_write = FileOpen($folder_sync_copy_temp, BitOR($FO_OVERWRITE, $FO_BINARY))
	if $folder_sync_copy_write = -1 then
		FileClose($folder_sync_copy_read)
		$folder_sync_copy_read = -1
		$folder_sync_copy_target = ""
		$folder_sync_copy_temp = ""
		return false
	endif
	$folder_sync_copy_open = true
	return true
endfunc


; Writes the next 1MB piece of the open copy. You get true when the
; piece landed (or there is no open copy), false when a read or write
; failed. Runs from FolderSyncCopyStep(), beside FolderSyncOpenCopy().
;
func FolderSyncCopyChunk()
	if not $folder_sync_copy_open then return true
	local $want = $FOLDER_SYNC_COPY_CHUNK
	if $want > $folder_sync_copy_left then $want = $folder_sync_copy_left
	local $data = FileRead($folder_sync_copy_read, $want)
	if @error then return false
	FileWrite($folder_sync_copy_write, $data)
	if @error then return false
	$folder_sync_copy_left -= $want
	return true
endfunc


; Closes the open copy. On success the temp is verified, stamped with
; the source modified time and moved over the destination, which keeps
; its previous contents until then. On failure the temp is deleted and
; the destination is untouched. You get true when the destination now
; holds the completed copy, false otherwise. Data in: the target path
; and whether this close means success. Runs from FolderSyncCopyStep()
; and FolderSyncWorkerWriteDone(), beside FolderSyncOpenCopy().
;
func FolderSyncCloseCopy($target, $stamp)
	if $folder_sync_copy_read <> -1 then FileClose($folder_sync_copy_read)
	if $folder_sync_copy_write <> -1 then FileClose($folder_sync_copy_write)
	$folder_sync_copy_read = -1
	$folder_sync_copy_write = -1
	$folder_sync_copy_open = false
	local $temp = $folder_sync_copy_temp
	local $dest = $target
	if $dest = "" then $dest = $folder_sync_copy_target
	$folder_sync_copy_target = ""
	$folder_sync_copy_temp = ""
	if not $stamp then
		if $temp <> "" then FileDelete($temp)
		return false
	endif
	if $dest = "" or $temp = "" then return false
	if FileGetSize($temp) <> $folder_sync_copy_size then
		FileDelete($temp)
		return false
	endif
	if $folder_sync_copy_time <> "" then FileSetTime($temp, $folder_sync_copy_time, 0)
	FileSetAttrib($dest, "-R")
	if not FileMove($temp, $dest, $FC_OVERWRITE) then
		FileDelete($temp)
		return false
	endif
	return true
endfunc


; Copies a small step of the source tree: one new folder or one piece
; of the current file per call, skipping files that already match. You
; get true once every folder exists and every file is done, false
; while work remains. A file that will not copy counts an error and
; the sync carries on with the next one. Runs from FolderSyncWorkerMain(),
; beside FolderSyncDeleteFilesStep().
;
func FolderSyncCopyStep()
	while $folder_sync_dir_index <= $folder_sync_source_dirs[0]
		local $new_dir = $folder_sync_target & "\" & $folder_sync_source_dirs[$folder_sync_dir_index]
		$folder_sync_dir_index += 1
		if FileExists($new_dir) then
			FolderSyncWorkerNoteDone()
			continueloop
		endif
		if DirCreate($new_dir) then
			$folder_sync_made += 1
		else
			$folder_sync_errors += 1
			debug("FolderSync() could not create: =>" & $new_dir & "<=", @ScriptLineNumber, 1)
		endif
		FolderSyncWorkerNoteDone()
		return false
	wend
	if $folder_sync_file_index > $folder_sync_source_files[0] then
		FolderSyncCloseCopy("", false)
		return true
	endif
	local $rel = $folder_sync_source_files[$folder_sync_file_index]
	local $from = $folder_sync_source & "\" & $rel
	local $to = $folder_sync_target & "\" & $rel
	if not FileExists($from) then
		$folder_sync_errors += 1
		debug("FolderSync() source file is gone: =>" & $rel & "<=", @ScriptLineNumber, 1)
		$folder_sync_file_index += 1
		FolderSyncWorkerNoteDone()
		return false
	endif
	if not $folder_sync_copy_open then
		if not FolderSyncNeedsCopy($from, $to) then
			$folder_sync_skipped += 1
			$folder_sync_file_index += 1
			FolderSyncWorkerNoteDone()
			return false
		endif
		if not FolderSyncOpenCopy($from, $to) then
			$folder_sync_errors += 1
			debug("FolderSync() could not copy: =>" & $rel & "<=", @ScriptLineNumber, 1)
			$folder_sync_file_index += 1
			FolderSyncWorkerNoteDone()
			return false
		endif
	endif
	if not FolderSyncCopyChunk() then
		FolderSyncCloseCopy($to, false)
		$folder_sync_errors += 1
			debug("FolderSync() failed mid-copy: =>" & $rel & "<=", @ScriptLineNumber, 1)
			$folder_sync_file_index += 1
			FolderSyncWorkerNoteDone()
			return false
	endif
	if $folder_sync_copy_left > 0 then return false
	if not FolderSyncCloseCopy($to, true) or FileGetSize($to) <> $folder_sync_copy_size then
		$folder_sync_errors += 1
		debug("FolderSync() size mismatch after copy: =>" & $rel & "<=", @ScriptLineNumber, 1)
	else
		$folder_sync_copied += 1
	endif
	$folder_sync_file_index += 1
	FolderSyncWorkerNoteDone()
	return false
endfunc


; Builds instant lookups of every source file and folder, so the delete
; passes below can tell old from current. When the lookups cannot be
; built the target lists are emptied instead, which skips every delete
; rather than risking a wrong one. Data out: true, always. Runs from
; FolderSyncWorkerMain(), beside FolderSyncCopyStep().
;
func FolderSyncStartDeletes()
	local $known_files = ObjCreate("Scripting.Dictionary")
	local $known_dirs = ObjCreate("Scripting.Dictionary")
	if not IsObj($known_files) or not IsObj($known_dirs) then
		debug("FolderSync() has no lookups, deletions skipped.", @ScriptLineNumber, 1)
		$folder_sync_target_files[0] = 0
		$folder_sync_target_dirs[0] = 0
		$folder_sync_known_files = 0
		$folder_sync_known_dirs = 0
		$folder_sync_delete_index = 1
		return true
	endif
	for $i = 1 to $folder_sync_source_files[0]
		$known_files.Add(StringLower($folder_sync_source_files[$i]), true)
	next
	for $i = 1 to $folder_sync_source_dirs[0]
		$known_dirs.Add(StringLower($folder_sync_source_dirs[$i]), true)
	next
	$folder_sync_known_files = $known_files
	$folder_sync_known_dirs = $known_dirs
	$folder_sync_delete_index = 1
	return true
endfunc


; Deletes one old target file per call, counting anything that will
; not go as an error and carrying on. You get true once every old
; file is gone, false while work remains. Runs from FolderSyncWorkerMain(),
; beside FolderSyncDeleteDirsStep().
;
func FolderSyncDeleteFilesStep()
	if $folder_sync_scan_failed then return true
	while $folder_sync_delete_index <= $folder_sync_target_files[0]
		local $rel = $folder_sync_target_files[$folder_sync_delete_index]
		$folder_sync_delete_index += 1
		if IsObj($folder_sync_known_files) and $folder_sync_known_files.Exists(StringLower($rel)) then
			FolderSyncWorkerNoteDone()
			continueloop
		endif
		local $full = $folder_sync_target & "\" & $rel
		FileSetAttrib($full, "-R")
		if FileDelete($full) then
			$folder_sync_deleted += 1
		elseif FileExists($full) then
			$folder_sync_errors += 1
			debug("FolderSync() could not delete: =>" & $rel & "<=", @ScriptLineNumber, 1)
		endif
		FolderSyncWorkerNoteDone()
		return false
	wend
	return true
endfunc


; Removes one old target folder per call, walking the target list
; backwards. Parents always sit ahead of their children in the list,
; so backwards means children go first and each folder is already
; empty when its turn comes. Folders the source still has are kept.
; You get true once every old folder is gone, false while work
; remains. Runs from FolderSyncWorkerMain().
;
func FolderSyncDeleteDirsStep()
	if $folder_sync_scan_failed then return true
	while $folder_sync_delete_index >= 1
		local $rel = $folder_sync_target_dirs[$folder_sync_delete_index]
		$folder_sync_delete_index -= 1
		if IsObj($folder_sync_known_dirs) and $folder_sync_known_dirs.Exists(StringLower($rel)) then
			FolderSyncWorkerNoteDone()
			continueloop
		endif
		local $full = $folder_sync_target & "\" & $rel
		if DirRemove($full) then
			$folder_sync_removed += 1
		elseif FileExists($full) then
			$folder_sync_errors += 1
			debug("FolderSync() could not remove folder: =>" & $rel & "<=", @ScriptLineNumber, 1)
		endif
		FolderSyncWorkerNoteDone()
		return false
	wend
	return true
endfunc


; Builds the report in small batches. You get false while lines remain and true once every
; planned action sits in the report lines. Stage 0 lists folders to
; create, stage 1 files to copy, stage 2 files to delete and stage 3
; folders to remove, each in small batches per call. Runs from
; FolderSyncWorkerMain(), beside FolderSyncWorkerWriteReport().
;
func FolderSyncReportStep()
	switch $folder_sync_build_stage
		case 0
			local $dir_batch = 0
			while $folder_sync_dir_index <= $folder_sync_source_dirs[0] and $dir_batch < $FOLDER_SYNC_REPORT_BATCH_DIRS
				if not FileExists($folder_sync_target & "\" & $folder_sync_source_dirs[$folder_sync_dir_index]) then
					ArrayAppendFast($folder_sync_report_lines, "MKDIR: " & $folder_sync_source_dirs[$folder_sync_dir_index])
					$folder_sync_made += 1
				endif
				$folder_sync_dir_index += 1
				$dir_batch += 1
				FolderSyncWorkerNoteDone()
			wend
			if $folder_sync_dir_index > $folder_sync_source_dirs[0] then $folder_sync_build_stage = 1
		case 1
			local $file_batch = 0
			while $folder_sync_file_index <= $folder_sync_source_files[0] and $file_batch < $FOLDER_SYNC_REPORT_BATCH_FILES
				local $rel = $folder_sync_source_files[$folder_sync_file_index]
				local $from = $folder_sync_source & "\" & $rel
				local $to = $folder_sync_target & "\" & $rel
				if not FileExists($to) then
					ArrayAppendFast($folder_sync_report_lines, "COPY (new): " & $rel)
					$folder_sync_copied += 1
				elseif not $folder_sync_newonly and (FileGetSize($from) <> FileGetSize($to) or FileGetTime($from, 0, 1) <> FileGetTime($to, 0, 1)) then
					ArrayAppendFast($folder_sync_report_lines, "COPY (overwrite): " & $rel)
					$folder_sync_copied += 1
				else
					$folder_sync_skipped += 1
				endif
				$folder_sync_file_index += 1
				$file_batch += 1
				FolderSyncWorkerNoteDone()
			wend
			if $folder_sync_file_index > $folder_sync_source_files[0] then
				if $folder_sync_nodelete then return true
				$folder_sync_build_stage = 2
			endif
		case 2
			if $folder_sync_scan_failed then return true
			local $delete_batch = 0
			while $folder_sync_delete_index <= $folder_sync_target_files[0] and $delete_batch < $FOLDER_SYNC_REPORT_BATCH_DIRS
				local $old_file = $folder_sync_target_files[$folder_sync_delete_index]
				$folder_sync_delete_index += 1
				$delete_batch += 1
				FolderSyncWorkerNoteDone()
				if IsObj($folder_sync_known_files) and $folder_sync_known_files.Exists(StringLower($old_file)) then continueloop
				ArrayAppendFast($folder_sync_report_lines, "DELETE: " & $old_file)
				$folder_sync_deleted += 1
			wend
			if $folder_sync_delete_index > $folder_sync_target_files[0] then
				$folder_sync_delete_index = $folder_sync_target_dirs[0]
				$folder_sync_build_stage = 3
			endif
		case 3
			local $remove_batch = 0
			while $folder_sync_delete_index >= 1 and $remove_batch < $FOLDER_SYNC_REPORT_BATCH_DIRS
				local $old_dir = $folder_sync_target_dirs[$folder_sync_delete_index]
				$folder_sync_delete_index -= 1
				$remove_batch += 1
				FolderSyncWorkerNoteDone()
				if IsObj($folder_sync_known_dirs) and $folder_sync_known_dirs.Exists(StringLower($old_dir)) then continueloop
				ArrayAppendFast($folder_sync_report_lines, "RMDIR: " & $old_dir)
				$folder_sync_removed += 1
			wend
			if $folder_sync_delete_index < 1 then return true
		case else
			return true
	endswitch
	return false
endfunc


; Saves the finished report the same way your other reports are saved.
; You get a timestamped file in your Server folder containing every
; planned action plus the closing tally. Data out: the saved path, or
; empty when the Server folder or the file itself would not oblige.
; Runs from FolderSyncWorkerMain(), beside FolderSyncReportStep().
;
func FolderSyncWorkerWriteReport()
	local $options = "mirror"
	if $folder_sync_newonly then $options = "newonly"
	if $folder_sync_nodelete then $options &= " + nodelete"
	local $summary = "Would copy " & $folder_sync_copied & " file(s), " & $folder_sync_skipped & " already match, create " & $folder_sync_made & " folder(s)"
	if $folder_sync_nodelete then
		$summary &= ", deletions skipped (nodelete)"
	else
		$summary &= ", delete " & $folder_sync_deleted & " file(s) and remove " & $folder_sync_removed & " folder(s)"
	endif
	ArrayAppendFast($folder_sync_report_lines, $summary)
	if not EnsureServerDir() then return ""
	local $report_path = ServerDir() & "\FolderSync Report [" & StringRegExpReplace(GetUserDate($ini_path, $my_name, "date_format"), '[\\/:*?"<>|]', "-") & _
		" @" & @HOUR & "." & @MIN & "." & @SEC & "].txt"
	local $handle = FileOpen($report_path, BitOR($FO_OVERWRITE, $FO_CREATEPATH))
	if $handle = -1 then return ""
	FileWrite($handle, "FolderSync Report: [ " & _NowCalcDate() & " @ " & _NowTime() & " ]" & @LF)
	FileWrite($handle, "Source: " & $folder_sync_source & @LF)
	FileWrite($handle, "Target: " & $folder_sync_target & @LF)
	FileWrite($handle, "Options: " & $options & @LF)
	FileWrite($handle, @LF)
	for $i = 1 to $folder_sync_report_lines[0]
		FileWrite($handle, $folder_sync_report_lines[$i] & @LF)
	next
	FileClose($handle)
	return $report_path
endfunc





func _____________________________SYSTEM_CTRLS()
endfunc



#cs
			FileRecycleEmpty ( ["source"] )
#ce

; EmptyRecycleBin()
;
; Empties the Recycle Bin on one or all drives.
;
; Leave the parameters empty to empty all recycle bins.
;
;	EmptyRecycleBin()
;
; Or supply a drive letter.
;
;	EmptyRecycleBin("C")
;
;
func EmptyRecycleBin(byref $drive)

	TrimCommandLine($drive)

	debug("EmptyRecycleBin()   ------------------------------------------->", @ScriptLineNumber, 3)

	; Normalise this. Use "-" for all drives (the default).
	if $drive and $drive <> "-" then
		CRT($drive, ":")
		$drive &= ":"
	else
		$drive = ""
	endif

	debug("$drive: =>" & $drive & "<=", @ScriptLineNumber, 2)

	return FileRecycleEmpty($drive)
endfunc




; Control The CD Tray.
;
func CDTrayOpen(byref $command)
	TrimCommandLine($command)
	CDTrayControl("open", $command)
endfunc




func CDTrayClose(byref $command)
	TrimCommandLine($command)
	CDTrayControl("close", $command)
endfunc




; Opens or closes the first CD tray or the named drive.
; Used by CD task commands; reports errors for bad drives.
;
func CDTrayControl($action, $drive=false)

	debug("CDTrayControl()   --------------------------------------------->", @ScriptLineNumber, 3)

	; List all CD Drives.
	local $cd_drives = DriveGetDrive($DT_CDROM)

	if @Error then
		return SetError(-1, 0, "No CDRom found!")
	endif

	local $my_drive = $cd_drives[1]

	if $drive and $drive <> "-" then
		CRT($drive, ":")

		if StringIsAlNum($drive) and StringLen($drive) == 1 then
			$my_drive = $drive & ":"
		else
			return SetError(-2, 0, "Invalid Drive Specified.")
		endif
	endif

	local $ret

	switch $action
		case "open"
			; Open the tray of the /first/ CDRom.
			$ret = CDTray($my_drive, $CDTRAY_OPEN)

		case "close"
			; does not work on laptop-style cd trays that can only be closed manually.
			$ret = CDTray($my_drive, $CDTRAY_CLOSED)
	endswitch

	return $ret
endfunc




; Control The PC Display.
;
func DisplayControl(byref $command)

	local $set_state = GetOnOffState($command)

	debug("DisplayControl()   -------------------------------------------->", @ScriptLineNumber, 3)

	if $set_state = $STATE_INVALID then return false
	if $set_state = $STATE_NO_CHANGE then return true ; keep current state

	if $set_state = $STATE_TOGGLE then
		$display_state = GetToggledState($display_state)
	else
		$display_state = $set_state
	endif

	local $ret
	local $hwnd = WinGetHandle('[CLASS:Progman]')

	if $display_state = $ON then
		DllCall("user32.dll", "int", "SendMessage", "hwnd", $hwnd, "int", 274, "int", 61808, "int", -1)
		$ret = DllCall("Kernel32.dll", "long", "SetThreadExecutionState", "long", 2)
	else
		$ret = DllCall("user32.dll", "int", "SendMessage", "hwnd", $hwnd, "int", 274, "int", 61808, "int", 2)
	endif

	return IsArray($ret)
endfunc




; MessageBox() 
;
; MessageBox(Title[|message|x|y|timeout|modal])
; A "-" in any optional slot keeps that slot's default.
func MessageBox(byref $command)
	TrimCommandLine($command, true)
	SnapshotBoxPos($GUI_message_box, "message_box_x", "message_box_y")

	local $parameters = StringSplit($command, "|", $STR_ENTIRESPLIT)

	local $title = ""
	local $message = ""
	local $x = 0
	local $y = 0
	local $timeout = 0
	local $modal = false
	if not ParseBoxParams($parameters, $title, $message, $x, $y, $timeout, $modal, "message_box_x", "message_box_y", "", "") then return SetError(1, 0, false)
	return ShowMessageBox($title, $message, $x, $y, $timeout, $modal)
endfunc



; Ask the user to pick one of several options.
; Reads ChoiceBox(title|message|option...) with full detokenizing so
; options carry @Tokens; title is parts[1], message is parts[2] with
; literal \n line breaks, options run from parts[3]. Empty options
; are skipped, so a stray trailing | never kills the dialog. Data
; out: the picked option text, or false when fewer than three parts
; arrive or no usable option remains, or empty when the dialog is
; dismissed. The dialog itself is UserDialog() on defaults: modal,
; waits, remembers its spot per title. Runs from DoActionStep(),
; beside MessageBox().
;
func ChoiceBox(byref $command)
	TrimCommandLine($command)
	debug("ChoiceBox()   --------------------------------------------------->", @ScriptLineNumber, 3)
	local $parts = StringSplit($command, "|")
	if $parts[0] < 3 then return SetError(1, 0, false)

	local $buttons[$parts[0] - 1]
	$buttons[0] = 0
	local $pos
	for $pos = 3 to $parts[0]
		if $parts[$pos] = "" then continueloop
		$buttons[0] += 1
		$buttons[$buttons[0]] = $parts[$pos]
	next

	if $buttons[0] < 1 then
		debug("ChoiceBox(): no usable options for =>" & $parts[1] & "<=", @ScriptLineNumber, 1)
		return SetError(2, 0, false)
	endif

	local $picked = UserDialog($parts[1], $parts[2], $buttons)
	if $picked = "" then return ""
	return $buttons[$picked]
endfunc



; Ask a Yes/No/Cancel question.
; Reads Confirm([Title[|Message]]) with full detokenizing; an empty or
; omitted title falls back to Confirm, an omitted message to Are you
; sure?, and an explicitly empty message stays blank for a buttons-only
; box. Buttons are always Yes/No/Cancel. Data out:
; the picked button text, or empty when the dialog is dismissed, or
; false when more than two parts arrive. The dialog itself is
; UserDialog() on defaults: modal, waits, remembers its spot per
; title. Runs from DoActionStep(), beside ChoiceBox().
;
func Confirm(byref $command)
	TrimCommandLine($command)
	debug("Confirm()   --------------------------------------------------------->", @ScriptLineNumber, 3)
	local $parts = StringSplit($command, "|")
	if $parts[0] > 2 then return SetError(1, 0, false)

	local $title = "Confirm"
	local $message = "Are you sure?"
	if $command <> "" then
		if $parts[1] <> "" then $title = $parts[1]
		if $parts[0] >= 2 then $message = $parts[2]
	endif

	local $buttons[4] = [3, "Yes", "No", "Cancel"]
	local $picked = UserDialog($title, $message, $buttons)
	if $picked = "" then return ""
	return $buttons[$picked]
endfunc










; Join ;-separated filter groups into AutoIt |-separated groups.
; A ; right before * stays an extension separator, so Log (*.log;*.txt)
; stays one group while Text (*.txt);All (*) becomes two. Shared by
; the file dialog commands, beside DoFileOpenDialog().
;
func JoinFilterGroups($filter)
	return StringRegExpReplace($filter, ";(?!\*)", "|")
endfunc



; Ask the user to pick a file to open.
; Reads FileOpenDialog(title|dir[|filter|options|default]) with full
; detokenizing; missing slots fall back to entry defaults, filter to
; All (*), options to 0. Only one filter group fits (AutoIt splits
; groups with |). Data out: the picked path, or false when the shape
; is wrong. A dismissed dialog aborts the queue. Runs from
; DoActionStep(), beside DoFileSaveDialog().
;
func DoFileOpenDialog(byref $command)
	TrimCommandLine($command)
	debug("DoFileOpenDialog()   -------------------------------------------->", @ScriptLineNumber, 3)
	local $parts = StringSplit($command, "|")
	if $parts[0] < 2 or $parts[0] > 5 then return SetError(1, 0, false)

	local $title = $parts[1]
	local $init_dir = ""
	if $parts[0] >= 2 then $init_dir = $parts[2]
	local $filter = "All (*)"
	if $parts[0] >= 3 and $parts[3] <> "" then $filter = JoinFilterGroups($parts[3])
	local $options = 0
	if $parts[0] >= 4 and $parts[4] <> "" then $options = Number($parts[4])
	; Multi-select packs dir|file|... which no task command can process,
	; so it stays off whatever arrives: one file per pick.
	if BitAND($options, $FD_MULTISELECT) then $options -= $FD_MULTISELECT
	local $default_name = ""
	if $parts[0] >= 5 then $default_name = $parts[5]

	local $picked = FileOpenDialog($title, $init_dir, $filter, $options, $default_name)
	if @error or $picked = "" then return SetError($DO_ACTION_DIALOG_DISMISSED, 0, "")
	return $picked
endfunc



; Ask the user to name a file to save.
; Reads FileSaveDialog(title|dir[|filter|options|default]) with full
; detokenizing; same slots as DoFileOpenDialog(), except options fall
; back to 16 (prompt before overwriting). For all the flags, see
; DoFileOpenDialog(). Data out: the saved path, or false when the
; shape is wrong. A dismissed dialog aborts the queue. Runs from
; DoActionStep(), beside DoFileOpenDialog().
;
func DoFileSaveDialog(byref $command)
	TrimCommandLine($command)
	debug("DoFileSaveDialog()   -------------------------------------------->", @ScriptLineNumber, 3)
	local $parts = StringSplit($command, "|")
	if $parts[0] < 2 or $parts[0] > 5 then return SetError(1, 0, false)

	local $title = $parts[1]
	local $init_dir = ""
	if $parts[0] >= 2 then $init_dir = $parts[2]
	local $filter = "All (*)"
	if $parts[0] >= 3 and $parts[3] <> "" then $filter = JoinFilterGroups($parts[3])
	local $options = 16
	if $parts[0] >= 4 and $parts[4] <> "" then $options = Number($parts[4])
	local $default_name = ""
	if $parts[0] >= 5 then $default_name = $parts[5]

	local $picked = FileSaveDialog($title, $init_dir, $filter, $options, $default_name)
	if @error or $picked = "" then return SetError($DO_ACTION_DIALOG_DISMISSED, 0, "")
	return $picked
endfunc



; Ask the user to pick a folder.
; Reads FolderSelect(text|root[|flag|dir]) with full detokenizing;
; missing slots fall back to entry defaults, flag to 7 (new-folder
; button, new dialog and edit field combined). Data out: the picked
; folder, or false when the shape is wrong. A dismissed dialog aborts
; the queue. Runs from DoActionStep(), beside DoFileSaveDialog().
;
func DoFolderSelect(byref $command)
	TrimCommandLine($command)
	debug("DoFolderSelect()   ---------------------------------------------->", @ScriptLineNumber, 3)
	local $parts = StringSplit($command, "|")
	if $parts[0] < 2 or $parts[0] > 4 then return SetError(1, 0, false)

	local $text = $parts[1]
	local $root_dir = ""
	if $parts[0] >= 2 then $root_dir = $parts[2]
	local $flags = 7
	if $parts[0] >= 3 and $parts[3] <> "" then $flags = Number($parts[3])
	local $init_dir = ""
	if $parts[0] >= 4 then $init_dir = $parts[4]

	local $picked = FileSelectFolder($text, $root_dir, $flags, $init_dir)
	if @error or $picked = "" then return SetError($DO_ACTION_DIALOG_DISMISSED, 0, "")
	return $picked
endfunc



; Shows, reopens or closes the InfoBox message window.
; Used by InfoBox task commands with saved position and text.
;
func InfoBox(byref $command)
	TrimCommandLine($command, true)
	SnapshotBoxPos($GUI_info_box, "info_box_x", "info_box_y")

	local $parameters = StringSplit($command, "|", $STR_ENTIRESPLIT)

	if $parameters[0] = 1 then
		switch StringLower($parameters[1])
			case "open"
				local $open_title = ""
				local $open_message = ""
				local $open_x = ""
				local $open_y = ""
			if not ReadSavedBox($open_title, $open_message, $open_x, $open_y, "info_box_x", "info_box_y", "info_box_title", "info_box_message") then return SetError(1, 0, false)
			return ShowInfoBox($open_title, $open_message, $open_x, $open_y, 0, false)

			case "close"
				if not $GUI_info_box then return SetError(1, 0, false)
				return CloseInfoBox()
		endswitch
	endif

	local $title = ""
	local $message = ""
	local $x = 0
	local $y = 0
	local $timeout = 0
	local $modal = false
	if not ParseBoxParams($parameters, $title, $message, $x, $y, $timeout, $modal, "info_box_x", "info_box_y", "info_box_title", "info_box_message") then return SetError(1, 0, false)
	return ShowInfoBox($title, $message, $x, $y, $timeout, $modal)
endfunc


; Internal reminder box. Looks like a MessageBox (OK button) but never blocks:
; KeyBind keeps running while it is open. Close it with OK or its X. Its
; settings live in their own keybind_box_* slot, well away from the user's
; MessageBox()/InfoBox() slots. The displayed message uses literal "\n";
; saved title and message use single-line encoding with a 512-character limit.
func KeyBindBox($title, $message, $x, $y, $timeout, $modal)
	$message = StringReplace(StringReplace(StringReplace($message, @CRLF, "\n"), @LF, "\n"), @CR, "\n")
	SnapshotBoxPos($GUI_keybind_box, "keybind_box_x", "keybind_box_y")
	local $saved_x = WindowPositionCoord(KeyBindIniRead($ini_path, $my_name, "keybind_box_x", ""), "x")
	local $saved_y = WindowPositionCoord(KeyBindIniRead($ini_path, $my_name, "keybind_box_y", ""), "y")
	if $x = $INFO_BOX_CENTER and StringRegExp($saved_x, "^-?[0-9]+$") then $x = Int($saved_x)
	if $y = $INFO_BOX_CENTER and StringRegExp($saved_y, "^-?[0-9]+$") then $y = Int($saved_y)
	if not IniWrite($ini_path, $my_name, "keybind_box_title", IniLineValue($title, $BOX_SAVE_MAX_SIZE)) then return SetError(1, 0, false)
	if not IniWrite($ini_path, $my_name, "keybind_box_message", IniLineValue($message, $BOX_SAVE_MAX_SIZE)) then return SetError(1, 0, false)
	if not IniWrite($ini_path, $my_name, "keybind_box_x", WindowPositionCoord($x, "x", true)) then return SetError(1, 0, false)
	if not IniWrite($ini_path, $my_name, "keybind_box_y", WindowPositionCoord($y, "y", true)) then return SetError(1, 0, false)
	return ShowKeyBindBox($title, $message, $x, $y, $timeout, $modal)
endfunc




; Basically a wrapper around AutoIt's ProgressOn/ProgressOff/ProgressSet, with
; a couple extra features (strings for options and X/Y stored for next time).
;
func ProgressBar(byref $command)
	TrimCommandLine($command)
	local $parameters = StringSplit($command, "|", $STR_ENTIRESPLIT)

	if $parameters[0] = 1 then
		switch StringLower($parameters[1])
			case "off", "close"
				return ProgressOff()
		endswitch

		if StringRegExp($parameters[1], "^[0-9]+$") then return ProgressSet(Int($parameters[1]))
	endif

	if $parameters[0] > $PROGRESS_MAX_PARAMETERS then return false

	local $title = $parameters[1]
	local $maintext = ""
	local $subtext = ""
	if $parameters[0] > 1 then $maintext = $parameters[2]
	if $parameters[0] > 2 and $parameters[3] <> "-" then $subtext = $parameters[3]

	local $x = $PROGRESS_CENTER
	local $y = $PROGRESS_CENTER

	if $parameters[0] > 3 then
		switch $parameters[4]
			case "-"
				$x = WindowPositionCoord(KeyBindIniRead($ini_path, $my_name, "progress_bar_x", $PROGRESS_CENTER), "x")
				if $x = "" then $x = $PROGRESS_CENTER

			case ""
			case else
				if not StringRegExp($parameters[4], "^-?[0-9]+$") then return false
				$x = Int($parameters[4])
		endswitch
	endif

	if $parameters[0] > 4 then
		switch $parameters[5]
			case "-"
				$y = WindowPositionCoord(KeyBindIniRead($ini_path, $my_name, "progress_bar_y", $PROGRESS_CENTER), "y")
				if $y = "" then $y = $PROGRESS_CENTER

			case ""
			case else
				if not StringRegExp($parameters[5], "^-?[0-9]+$") then return false
				$y = Int($parameters[5])
		endswitch
	endif

	local $option = 0

	if $parameters[0] > 5 and $parameters[6] <> "-" and $parameters[6] <> "" then
		local $flags = StringSplit(StringLower(StringStripWS($parameters[6], $STR_STRIPALL)), "+", $STR_ENTIRESPLIT)

		for $i = 1 to $flags[0]
			switch $flags[$i]
				case "plain"
					$option = BitOR($option, $DLG_NOTITLE)

				case "notop"
					$option = BitOR($option, $DLG_NOTONTOP)

				case "move"
					$option = BitOR($option, $DLG_MOVEABLE)

				case else
					if not StringRegExp($flags[$i], "^[0-9]+$") then return false
					$option = BitOR($option, Int($flags[$i]))
			endswitch
		next
	endif

	if $parameters[0] > 3 and $parameters[4] <> "-" then
		if not IniWrite($ini_path, $my_name, "progress_bar_x", WindowPositionCoord($parameters[4], "x", true)) then return false
	endif

	if $parameters[0] > 4 and $parameters[5] <> "-" then
		if not IniWrite($ini_path, $my_name, "progress_bar_y", WindowPositionCoord($parameters[5], "y", true)) then return false
	endif

	return ProgressOn($title, $maintext, $subtext, $x, $y, $option)
endfunc




; Saves the live position of an open box to its own slot, so reopening with
; "-" keeps a dragged box right where it is.
func SnapshotBoxPos($box, $x_key, $y_key)
	if not $box then return false
	if not BitAND(WinGetState($box), $WIN_STATE_VISIBLE) then return false
	local $position = WinGetPos($box)
	if not IsArray($position) then return false
	IniWrite($ini_path, $my_name, $x_key, WindowPositionCoord($position[0], "x", true, $position))
	IniWrite($ini_path, $my_name, $y_key, WindowPositionCoord($position[1], "y", true, $position))
	return true
endfunc




; Validates one MessageBox()/InfoBox() parameter block into display settings and
; saves them to that box's own slot. A "-" (or omitted value) keeps the saved
; X/Y; a blank one clears it. An omitted InfoBox message displays the title
; without clearing saved text. "-" displays saved text, an empty field clears
; it, and other text replaces it.
; An empty saved message displays the title. MessageBox has no saved message.
func ParseBoxParams($parameters, byref $title, byref $message, byref $x, byref $y, byref $timeout, byref $modal, $x_key, $y_key, $title_key, $message_key)
	if $parameters[0] > $INFO_BOX_MAX_PARAMETERS or not $parameters[1] then return false

	$title = DeTokenizeString($parameters[1], $ini_path, $app_name, "date_format", default, false, false)
	$message = ExpandListTokens(StringReplace($title, "\n", @LF))
	$title = ExpandListTokens($title)
	local $saved_message = ""
	if $message_key <> "" then $saved_message = IniLineDecoded(KeyBindIniRead($ini_path, $my_name, $message_key, ""))

	if $parameters[0] > 1 and $parameters[2] <> "-" then
		$saved_message = ""
		if $parameters[2] <> "" then $saved_message = DeTokenizeString($parameters[2], $ini_path, $app_name, "date_format", default, true)
	endif
	if $parameters[0] > 1 and $saved_message <> "" then $message = $saved_message

	$x = $INFO_BOX_CENTER
	$y = $INFO_BOX_CENTER
	local $saved_x = WindowPositionCoord(KeyBindIniRead($ini_path, $my_name, $x_key, ""), "x")
	local $saved_y = WindowPositionCoord(KeyBindIniRead($ini_path, $my_name, $y_key, ""), "y")
	if StringRegExp($saved_x, "^-?[0-9]+$") then $x = Int($saved_x)
	if StringRegExp($saved_y, "^-?[0-9]+$") then $y = Int($saved_y)

	if $parameters[0] > 2 and $parameters[3] <> "-" then
		if $parameters[3] = "" then
			$x = $INFO_BOX_CENTER
			$saved_x = ""
		else
			local $x_value = DeTokenizeString($parameters[3])
			if not StringRegExp($x_value, "^-?[0-9]+$") then return false
			$x = Int($x_value)
			$saved_x = $x
		endif
	endif

	if $parameters[0] > 3 and $parameters[4] <> "-" then
		if $parameters[4] = "" then
			$y = $INFO_BOX_CENTER
			$saved_y = ""
		else
			local $y_value = DeTokenizeString($parameters[4])
			if not StringRegExp($y_value, "^-?[0-9]+$") then return false
			$y = Int($y_value)
			$saved_y = $y
		endif
	endif

	$timeout = 0

	if $parameters[0] > 4 and $parameters[5] <> "-" then
		local $timeout_value = DeTokenizeString($parameters[5])
		if not StringRegExp($timeout_value, "^[0-9]+(\.[0-9]+)?(ms|s|m|h|d)?$") then return false

		if StringRegExp($timeout_value, "^[0-9]+(\.[0-9]+)?$") then
			$timeout = Number($timeout_value)
		else
			$timeout = UserTimeToUnitTime($timeout_value, "s")
		endif
	endif

	$modal = false
	if $parameters[0] > 5 and $parameters[6] <> "-" then $modal = ParseCommandBool(DeTokenizeString($parameters[6])) = $ON

	if $title_key <> "" then
		if not IniWrite($ini_path, $my_name, $title_key, IniLineValue($title, $BOX_SAVE_MAX_SIZE)) then return false
		if not IniWrite($ini_path, $my_name, $message_key, IniLineValue($saved_message, $BOX_SAVE_MAX_SIZE)) then return false
	endif
	if not IniWrite($ini_path, $my_name, $x_key, WindowPositionCoord($saved_x, "x", true)) then return false
	if not IniWrite($ini_path, $my_name, $y_key, WindowPositionCoord($saved_y, "y", true)) then return false
	return true
endfunc




; Reads one box's saved slot. False when there is no saved box to reopen.
func ReadSavedBox(byref $title, byref $message, byref $x, byref $y, $x_key, $y_key, $title_key, $message_key)
	$title = IniLineDecoded(KeyBindIniRead($ini_path, $my_name, $title_key, ""))
	if not $title then return false
	$message = IniLineDecoded(KeyBindIniRead($ini_path, $my_name, $message_key, ""))
	if $message = "" then $message = $title
	$x = WindowPositionCoord(KeyBindIniRead($ini_path, $my_name, $x_key, ""), "x")
	$y = WindowPositionCoord(KeyBindIniRead($ini_path, $my_name, $y_key, ""), "y")
	if $x = "" then $x = $INFO_BOX_CENTER
	if $y = "" then $y = $INFO_BOX_CENTER
	return true
endfunc




; Pull a box position fully inside the nearest display's work area, so boxes
; never open off-screen or half under the taskbar. Oversized boxes pin to the
; work area's top-left. Returns false when no monitor answers.
;
func SnapBoxIntoView(byref $window_x, byref $window_y, $outer_w, $outer_h)

	debug("", @ScriptLineNumber, 3)
	debug("SnapBoxIntoView()", @ScriptLineNumber, 3)

	local $point = DllStructCreate($tagPOINT)
	DllStructSetData($point, "X", $window_x+Int($outer_w/2))
	DllStructSetData($point, "Y", $window_y+Int($outer_h/2))
	local $monitor = _WinAPI_MonitorFromPoint($point)
	if not $monitor then return false
	local $info = _WinAPI_GetMonitorInfo($monitor)
	if not IsArray($info) then return false

	local $work_left = DllStructGetData($info[1], "Left")
	local $work_top = DllStructGetData($info[1], "Top")
	local $work_right = DllStructGetData($info[1], "Right")
	local $work_bottom = DllStructGetData($info[1], "Bottom")

	if $window_x < $work_left then $window_x = $work_left
	if $window_y < $work_top then $window_y = $work_top
	if $window_x+$outer_w > $work_right then $window_x = $work_right-$outer_w
	if $window_y+$outer_h > $work_bottom then $window_y = $work_bottom-$outer_h
	if $window_x < $work_left then $window_x = $work_left
	if $window_y < $work_top then $window_y = $work_top
	return true
endfunc




; Pixel width of one string in the selected DC font, or zero when the
; measure fails. Shared by the box word-breaker.
func BoxTextWidth($dc, $text)
	if $text = "" then return 0
	local $size = _WinAPI_GetTextExtentPoint32($dc, $text)
	if not IsDllStruct($size) then return 0
	return DllStructGetData($size, "X")
endfunc




; Breaks words longer than the label width with real line breaks, so paths
; and other spaceless runs wrap where word-wrap cannot. Shorter words and
; existing breaks pass through untouched. Used before measuring and showing
; box text, so the measured height always matches the display.
func BreakLongBoxWords($text, $dc, $avail)
	if $avail < 1 then return $text
	local $fixed = ""
	local $lines = StringSplit($text, @LF, $STR_ENTIRESPLIT)
	for $l = 1 to $lines[0]
		if $l > 1 then $fixed &= @LF
		local $words = StringSplit($lines[$l], " ", $STR_ENTIRESPLIT)
		for $w = 1 to $words[0]
			if $w > 1 then $fixed &= " "
			local $word = $words[$w]
			if BoxTextWidth($dc, $word) > $avail and $word <> "" then
				local $piece = ""
				for $c = 1 to StringLen($word)
					local $try = $piece & StringMid($word, $c, 1)
					if BoxTextWidth($dc, $try) > $avail and $piece <> "" then
						$fixed &= $piece & @LF
						$piece = StringMid($word, $c, 1)
					else
						$piece = $try
					endif
				next
				$fixed &= $piece
			else
				$fixed &= $word
			endif
		next
	next
	return $fixed
endfunc




; Creates or reuses a sized message box window and controls. SystemMsg keeps
; real line breaks and reads its own font setting. Returns false on failure.
;
func BuildBoxWindow($title, $message, $x, $y, $modal, $with_button, byref $box, byref $label, byref $drag_label, byref $button, byref $box_w, byref $box_h, _
	$decode_linefeeds=true, $font_key="message_text_size")

	local $coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $dialog_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $display_message = $message
	if $decode_linefeeds then $display_message = StringReplace($message, "\n", @LF)
	$display_message = UnifyCRLF($display_message, @LF)
	local $max_body_height = $INFO_BOX_HEIGHT-($INFO_BOX_MARGIN*2)
	if not $with_button then $max_body_height -= $INFO_BOX_MARGIN+$INFO_BOX_BUTTON_HEIGHT
	local $message_lines = StringSplit($display_message, @LF, $STR_ENTIRESPLIT)
	local $body_height = $INFO_BOX_SINGLE_BODY_HEIGHT+(($message_lines[0]-1)*$INFO_BOX_EXTRA_LINE_HEIGHT)
	if $body_height < $INFO_BOX_SINGLE_BODY_HEIGHT then $body_height = $INFO_BOX_SINGLE_BODY_HEIGHT
	if $body_height > $max_body_height then $body_height = $max_body_height
	local $window_height = $body_height+($INFO_BOX_MARGIN*2)
	if $with_button then $window_height += $INFO_BOX_MARGIN+$INFO_BOX_BUTTON_HEIGHT
	$window_height -= $INFO_BOX_HEIGHT_TRIM
	local $font_size = Int(KeyBindIniRead($ini_path, $my_name, $font_key, $INFO_BOX_FONT_SIZE))
	if $font_size < 1 then $font_size = $INFO_BOX_FONT_SIZE
	local $reused = $box <> 0

	if not $reused then
		local $ex_style = 0
		if $modal then $ex_style = $WS_EX_TOPMOST
		$box = GUICreate($title, $INFO_BOX_WIDTH, $window_height, $x, $y, _
			BitOr($WS_CLIPSIBLINGS, $WS_CAPTION, $WS_SYSMENU, $WS_SIZEBOX), $ex_style)

		if not $box then
			AutoItSetOption("GUICoordMode", $coord_mode)
			return SetError(1, 0, false)
		endif

		$label = GUICtrlCreateLabel("", $INFO_BOX_MARGIN, $INFO_BOX_MARGIN, $INFO_BOX_WIDTH-($INFO_BOX_MARGIN*2), _
			$body_height)

		if not $label then
			GUIDelete($box)
			$box = 0
			AutoItSetOption("GUICoordMode", $coord_mode)
			return SetError(1, 0, false)
		endif

		GUICtrlSetResizing($label, $GUI_DOCKBORDERS)
		if $with_button then GUICtrlSetStyle($label, -1, $GUI_WS_EX_PARENTDRAG)
		$drag_label = 0
		$button = 0

		if $with_button then
			$drag_label = GUICtrlCreateLabel("", $INFO_BOX_MARGIN, $window_height-$INFO_BOX_BUTTON_PAD-$INFO_BOX_BUTTON_HEIGHT, _
				$INFO_BOX_WIDTH-$INFO_BOX_BUTTON_PAD-$INFO_BOX_BUTTON_WIDTH-$INFO_BOX_BUTTON_PAD-$INFO_BOX_MARGIN, $INFO_BOX_BUTTON_HEIGHT)
			if not $drag_label then
				GUIDelete($box)
				$box = 0
				$label = 0
				AutoItSetOption("GUICoordMode", $coord_mode)
				return SetError(1, 0, false)
			endif
			GUICtrlSetStyle($drag_label, -1, $GUI_WS_EX_PARENTDRAG)
			GUICtrlSetResizing($drag_label, BitOr($GUI_DOCKLEFT, $GUI_DOCKRIGHT, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
			$button = GUICtrlCreateButton("OK", $INFO_BOX_WIDTH-$INFO_BOX_BUTTON_PAD-$INFO_BOX_BUTTON_WIDTH, _
				$window_height-$INFO_BOX_BUTTON_PAD-$INFO_BOX_BUTTON_HEIGHT, $INFO_BOX_BUTTON_WIDTH, $INFO_BOX_BUTTON_HEIGHT)

			if not $button then
				GUIDelete($box)
				$box = 0
				$label = 0
				AutoItSetOption("GUICoordMode", $coord_mode)
				return SetError(1, 0, false)
			endif

			GUICtrlSetResizing($button, BitOr($GUI_DOCKBOTTOM, $GUI_DOCKRIGHT, $GUI_DOCKSIZE))
		endif
	else
		WinSetTitle($box, "", $title)
	endif

	GUICtrlSetData($label, $display_message)
	GUICtrlSetFont($label, $font_size, $dialog_face[2], $dialog_face[3], $dialog_face[0])
	local $window_width = $INFO_BOX_WIDTH
	local $chrome_w = 0
	local $chrome_h = 0
	local $outer_size = WinGetPos($box)
	local $client_size = WinGetClientSize($box)

	if IsArray($outer_size) and IsArray($client_size) then
		$chrome_w = $outer_size[2]-$client_size[0]
		$chrome_h = $outer_size[3]-$client_size[1]
	endif

	local $label_dc = _WinAPI_GetDC(GUICtrlGetHandle($label))

	if $label_dc then
		local $label_font = GUICtrlSendMsg($label, $WM_GETFONT, 0, 0)
		local $previous_font = _WinAPI_SelectObject($label_dc, $label_font)
		local $text_width = 0

		; Measuring every line of a giant message wedges the box before it ever shows.
		; Only the lines that fit the capped body matter.
		local $measure_lines = $message_lines[0]
		local $fit_lines = 1+Int(($max_body_height-$INFO_BOX_SINGLE_BODY_HEIGHT)/$INFO_BOX_EXTRA_LINE_HEIGHT)
		if $fit_lines < 1 then $fit_lines = 1
		if $measure_lines > $fit_lines then $measure_lines = $fit_lines
		for $i = 1 to $measure_lines
			local $line_size = _WinAPI_GetTextExtentPoint32($label_dc, $message_lines[$i])
			if not IsDllStruct($line_size) then continueloop
			local $line_width = DllStructGetData($line_size, "X")
			if $line_width > $text_width then $text_width = $line_width
		next

		_WinAPI_SelectObject($label_dc, $previous_font)
		_WinAPI_ReleaseDC(GUICtrlGetHandle($label), $label_dc)
		$window_width = $text_width+($INFO_BOX_MARGIN*2)+$INFO_BOX_TEXT_PADDING
		if $window_width < $INFO_BOX_MIN_WIDTH then $window_width = $INFO_BOX_MIN_WIDTH
		if $window_width > $INFO_BOX_WIDTH then $window_width = $INFO_BOX_WIDTH
		; Long lines wrap inside the label, so the raw line count understates
		; the height. Measure the wrapped text and grow, never shrink.
		local $wrap_dc = _WinAPI_GetDC(GUICtrlGetHandle($label))
		if $wrap_dc then
			local $wrap_font = GUICtrlSendMsg($label, $WM_GETFONT, 0, 0)
			local $wrap_previous = _WinAPI_SelectObject($wrap_dc, $wrap_font)
			local $label_avail = $window_width-($INFO_BOX_MARGIN*2)
			if $label_avail > 0 then $display_message = BreakLongBoxWords($display_message, $wrap_dc, $label_avail)
			GUICtrlSetData($label, $display_message)
			local $wrap_rect = DllStructCreate("int left;int top;int right;int bottom")
			if IsDllStruct($wrap_rect) then
				DllStructSetData($wrap_rect, "right", $window_width-($INFO_BOX_MARGIN*2))
				if _WinAPI_DrawText($wrap_dc, $display_message, $wrap_rect, BitOr($DT_CALCRECT, $DT_WORDBREAK)) then
					local $wrapped_height = DllStructGetData($wrap_rect, "bottom")
					if $wrapped_height > $body_height then $body_height = $wrapped_height
					if $body_height > $max_body_height then $body_height = $max_body_height
				endif
			endif
			_WinAPI_SelectObject($wrap_dc, $wrap_previous)
			_WinAPI_ReleaseDC(GUICtrlGetHandle($label), $wrap_dc)
		endif
		$window_height = $body_height+($INFO_BOX_MARGIN*2)
		if $with_button then $window_height += $INFO_BOX_MARGIN+$INFO_BOX_BUTTON_HEIGHT
		$window_height -= $INFO_BOX_HEIGHT_TRIM
		local $window_x = $x
		local $window_y = $y
		if $window_x = $INFO_BOX_CENTER then $window_x = Int((@DesktopWidth-$window_width-$chrome_w)/2)
		if $window_y = $INFO_BOX_CENTER then $window_y = Int((@DesktopHeight-$window_height-$chrome_h)/2)
		SnapBoxIntoView($window_x, $window_y, $window_width+$chrome_w, $window_height+$chrome_h)
		WinMove($box, "", $window_x, $window_y, $window_width+$chrome_w, $window_height+$chrome_h)
		GUICtrlSetPos($label, $INFO_BOX_MARGIN, $INFO_BOX_MARGIN, $window_width-($INFO_BOX_MARGIN*2), $body_height)
	endif

	if $with_button then
		GUICtrlSetPos($drag_label, $INFO_BOX_MARGIN, $window_height-$INFO_BOX_BUTTON_PAD-$INFO_BOX_BUTTON_HEIGHT, _
			$window_width-$INFO_BOX_BUTTON_PAD-$INFO_BOX_BUTTON_WIDTH-$INFO_BOX_BUTTON_PAD-$INFO_BOX_MARGIN, $INFO_BOX_BUTTON_HEIGHT)
		local $previous_gui = GUISwitch($box)
		if $button then GUICtrlDelete($button)
		$button = GUICtrlCreateButton("OK", $window_width-$INFO_BOX_BUTTON_PAD-$INFO_BOX_BUTTON_WIDTH, _
			$window_height-$INFO_BOX_BUTTON_PAD-$INFO_BOX_BUTTON_HEIGHT, $INFO_BOX_BUTTON_WIDTH, $INFO_BOX_BUTTON_HEIGHT)
		GUISwitch($previous_gui)
		if not $button then
			GUIDelete($box)
			$box = 0
			$label = 0
			AutoItSetOption("GUICoordMode", $coord_mode)
			return SetError(1, 0, false)
		endif
		GUICtrlSetFont($button, $dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0])
		GUICtrlSetResizing($button, BitOr($GUI_DOCKBOTTOM, $GUI_DOCKRIGHT, $GUI_DOCKSIZE))
		_WinAPI_SetWindowPos(GUICtrlGetHandle($button), $HWND_TOP, 0, 0, 0, 0, BitOr($SWP_NOMOVE, $SWP_NOSIZE))
	endif

	WinSetOnTop($box, "", $modal ? 1 : 0)
	$box_w = $window_width+$chrome_w
	$box_h = $window_height+$chrome_h
	AutoItSetOption("GUICoordMode", $coord_mode)
	return $box
endfunc




; Blocking message box with an OK button. While it waits it also notices the
; modeless info box being closed, since event mode is off during the wait.
func ShowMessageBox($title, $message, $x, $y, $timeout, $modal, $demo=false)

	local $restart_hooks = DialogHooksSuspend()
	local $event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $box_w = 0
	local $box_h = 0
	$GUI_message_box = BuildBoxWindow($title, $message, $x, $y, $modal, true, _
		$GUI_message_box, $message_box_label, $message_box_drag_label, $message_box_button, $box_w, $box_h, false)

	if not $GUI_message_box then
		AutoItSetOption("GUIOnEventMode", $event_mode)
		DialogHooksResume($restart_hooks)
		return SetError(1, 0, false)
	endif

	RegisterMinMax($GUI_message_box, $box_w, $box_h)
	GUISetState(@SW_SHOW, $GUI_message_box)
	local $timer = TimerInit()
	local $result = $IDCANCEL
	$message_box_demo = $demo

	local $shown = false
	local $waits = 0

	while $GUI_message_box
		local $gui_message = GUIGetMsg($GUI_EVENT_ARRAY)

		if IsArray($gui_message) then
			if $gui_message[1] = $GUI_message_box then
				switch $gui_message[0]
					case $message_box_button
						$result = $IDOK
						exitloop

					case $GUI_EVENT_CLOSE
						exitloop
				endswitch
			elseif $gui_message[1] = $GUI_info_box and $gui_message[0] = $GUI_EVENT_CLOSE then
				CloseInfoBox()
			elseif $gui_message[1] = $GUI_keybind_box and $gui_message[0] = $GUI_EVENT_CLOSE then
				CloseKeyBindBox()
			elseif $gui_message[1] = $GUI_system_msg and _
					($gui_message[0] = $GUI_EVENT_CLOSE or $gui_message[0] = $system_msg_label or $gui_message[0] = $system_msg_icon) then
				CloseSystemMsg()
			endif
		endif

		if BitAND(WinGetState($GUI_message_box), $WIN_STATE_VISIBLE) then
			$shown = true
		elseif $shown then
			exitloop
		endif

		$waits += 1
		if $waits > 200 and not $shown then exitloop ; never appeared: give up

		if $timeout > 0 and TimerDiff($timer) >= ($timeout*$INFO_BOX_MS_PER_SECOND) then
			$result = $IDTIMEOUT
			exitloop
		endif

		Sleep($INFO_BOX_POLL_MS)
	wend

	if $GUI_message_box then CloseMessageBox()
	AutoItSetOption("GUIOnEventMode", $event_mode)
	DialogHooksResume($restart_hooks)

	return $result
endfunc




; Fire-and-forget info box.
; KeyBind keeps running while it is open; close it with its X or InfoBox(close).
func ShowInfoBox($title, $message, $x, $y, $timeout, $modal, $demo=false)

	local $event_mode = AutoItSetOption("GUIOnEventMode", 1)
	local $box_w = 0
	local $box_h = 0
	local $no_drag = 0
	local $no_button = 0
	$GUI_info_box = BuildBoxWindow($title, $message, $x, $y, $modal, false, $GUI_info_box, $info_box_label, $no_drag, $no_button, $box_w, $box_h, false)

	if not $GUI_info_box then
		AutoItSetOption("GUIOnEventMode", $event_mode)
		return SetError(1, 0, false)
	endif
	$info_box_demo = $demo

	RegisterMinMax($GUI_info_box, $box_w, $box_h)
	GUISetOnEvent($GUI_EVENT_CLOSE, "CloseInfoBox", $GUI_info_box)
	GUICtrlSetOnEvent($info_box_label, "CloseInfoBox")
	GUISetState($modal ? @SW_SHOW : @SW_SHOWNOACTIVATE, $GUI_info_box)
	_WinAPI_RedrawWindow($GUI_info_box, 0, 0, BitOr($RDW_INVALIDATE, $RDW_UPDATENOW, $RDW_ALLCHILDREN))
	$info_box_timeout = $timeout * $INFO_BOX_MS_PER_SECOND

	if $info_box_timeout > 0 then
		$info_box_timer = TimerInit()
		AdlibRegister("CheckInfoBoxTimeout", $INFO_BOX_TIMEOUT_POLL_MS)
	endif

	AutoItSetOption("GUIOnEventMode", $event_mode)
	return true
endfunc




func CheckInfoBoxTimeout()
	if $GUI_info_box and $info_box_timeout > 0 and TimerDiff($info_box_timer) >= $info_box_timeout then CloseInfoBox()
endfunc


; Queue an information window without waiting for it to close. The default
; icon is Windows' blue information icon; callers can supply an icon resource.
; Returns true when queued; false when the first window could not be shown.
;
func SystemMsg($title, $message, $icon_path="", $icon_id=$SIID_INFO)
	local $next = $system_msg_queue[0][0]+1
	redim $system_msg_queue[$next+1][4]
	$system_msg_queue[$next][0] = $title
	$system_msg_queue[$next][1] = $message
	$system_msg_queue[$next][2] = $icon_path
	$system_msg_queue[$next][3] = $icon_id
	$system_msg_queue[0][0] = $next
	if $GUI_system_msg then return true
	return ShowNextSystemMsg()
endfunc



; Show the oldest SystemMsg. Real line breaks are displayed, while backslashes
; in file paths remain. The window has its own saved position.
; Returns true when shown, false when there is no message or creation fails.
;
func ShowNextSystemMsg()
	if $GUI_system_msg or $system_msg_queue[0][0] < 1 then return false
	local $event_mode = AutoItSetOption("GUIOnEventMode", 1)
	local $x = $SYSTEM_MSG_DEFAULT_POSITION
	local $y = $SYSTEM_MSG_DEFAULT_POSITION
	local $saved_x = WindowPositionCoord(KeyBindIniRead($ini_path, $my_name, "system_msg_x", ""), "x")
	local $saved_y = WindowPositionCoord(KeyBindIniRead($ini_path, $my_name, "system_msg_y", ""), "y")
	if StringRegExp($saved_x, "^-?[0-9]+$") then $x = Int($saved_x)
	if StringRegExp($saved_y, "^-?[0-9]+$") then $y = Int($saved_y)
	local $message = StringReplace(StringReplace($system_msg_queue[1][1], @CRLF, @LF), @CR, @LF)
	$message = StringReplace($message, @LF, @CRLF)
	local $box_w = 0
	local $box_h = 0
	local $no_drag = 0
	local $no_button = 0
	$GUI_system_msg = BuildBoxWindow($system_msg_queue[1][0], $message, $x, $y, true, false, _
		$GUI_system_msg, $system_msg_label, $no_drag, $no_button, $box_w, $box_h, false, "system_msg_text_size")
	if not $GUI_system_msg then
		AutoItSetOption("GUIOnEventMode", $event_mode)
		return false
	endif
	GUICtrlSetStyle($system_msg_label, $SS_NOTIFY)

	local $coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $icon_path = $system_msg_queue[1][2]
	local $icon_id = $system_msg_queue[1][3]
	if $icon_path then
		$system_msg_icon = GUICtrlCreateIcon($icon_path, $icon_id, $INFO_BOX_MARGIN, $INFO_BOX_MARGIN, $SYSTEM_MSG_ICON_SIZE, $SYSTEM_MSG_ICON_SIZE)
	else
		local $stock_icon = _WinAPI_ShellGetStockIconInfo($icon_id, $SHGSI_ICON)
		if IsDllStruct($stock_icon) then
			$system_msg_icon_handle = DllStructGetData($stock_icon, "hIcon")
			$system_msg_icon = GUICtrlCreateLabel("", $INFO_BOX_MARGIN, $INFO_BOX_MARGIN, $SYSTEM_MSG_ICON_SIZE, $SYSTEM_MSG_ICON_SIZE, BitOr($SS_ICON, $SS_NOTIFY))
			if $system_msg_icon then GUICtrlSendMsg($system_msg_icon, $STM_SETICON, $system_msg_icon_handle, 0)
		endif
	endif
	if $system_msg_icon then
		local $extra_width = $SYSTEM_MSG_ICON_SIZE+$INFO_BOX_MARGIN
		local $position = WinGetPos($GUI_system_msg)
		local $label_pos = ControlGetPos($GUI_system_msg, "", $system_msg_label)
		if IsArray($position) and IsArray($label_pos) then
			$box_w += $extra_width
			WinMove($GUI_system_msg, "", $position[0], $position[1], $box_w, $box_h)
			GUICtrlSetPos($system_msg_label, $label_pos[0]+$extra_width, $label_pos[1], $label_pos[2], $label_pos[3])
		endif
		GUICtrlSetOnEvent($system_msg_icon, "CloseSystemMsg")
	endif

	RegisterMinMax($GUI_system_msg, $box_w, $box_h)
	GUISetOnEvent($GUI_EVENT_CLOSE, "CloseSystemMsg", $GUI_system_msg)
	GUICtrlSetOnEvent($system_msg_label, "CloseSystemMsg")
	GUISetState(@SW_SHOWNOACTIVATE, $GUI_system_msg)
	_WinAPI_RedrawWindow($GUI_system_msg, 0, 0, BitOr($RDW_INVALIDATE, $RDW_UPDATENOW, $RDW_ALLCHILDREN))
	AutoItSetOption("GUICoordMode", $coord_mode)
	AutoItSetOption("GUIOnEventMode", $event_mode)
	return true
endfunc


; Dismiss the visible SystemMsg and show the next queued message. Its saved
; position and icon are independent of InfoBox and KeyBindBox.
; Returns true when a window was closed, false when none was open.
;
func CloseSystemMsg()
	if not $GUI_system_msg then return false
	local $position = WinGetPos($GUI_system_msg)
	if IsArray($position) then
		IniWrite($ini_path, $my_name, "system_msg_x", WindowPositionCoord($position[0], "x", true, $position))
		IniWrite($ini_path, $my_name, "system_msg_y", WindowPositionCoord($position[1], "y", true, $position))
	endif
	UnregisterMinMax($GUI_system_msg)
	GUIDelete($GUI_system_msg)
	$GUI_system_msg = 0
	$system_msg_label = 0
	$system_msg_icon = 0
	if $system_msg_icon_handle then _WinAPI_DestroyIcon($system_msg_icon_handle)
	$system_msg_icon_handle = 0
	local $count = $system_msg_queue[0][0]
	for $i = 1 to $count-1
		for $field = 0 to 3
			$system_msg_queue[$i][$field] = $system_msg_queue[$i+1][$field]
		next
	next
	$system_msg_queue[0][0] = $count-1
	redim $system_msg_queue[$count][4]
	if $system_msg_queue[0][0] then ShowNextSystemMsg()
	return true
endfunc


; Fire-and-forget internal box with an OK button.
; KeyBind keeps running while it is open; close it with OK or its X.
func ShowKeyBindBox($title, $message, $x, $y, $timeout, $modal)

	local $event_mode = AutoItSetOption("GUIOnEventMode", 1)
	local $box_w = 0
	local $box_h = 0
	$GUI_keybind_box = BuildBoxWindow($title, $message, $x, $y, $modal, true, $GUI_keybind_box, $keybind_box_label, $keybind_box_drag_label, $keybind_box_button, $box_w, $box_h)

	if not $GUI_keybind_box then
		AutoItSetOption("GUIOnEventMode", $event_mode)
		return SetError(1, 0, false)
	endif

	RegisterMinMax($GUI_keybind_box, $box_w, $box_h)
	GUISetOnEvent($GUI_EVENT_CLOSE, "CloseKeyBindBox", $GUI_keybind_box)
	GUICtrlSetOnEvent($keybind_box_label, "CloseKeyBindBox")
	GUICtrlSetOnEvent($keybind_box_button, "CloseKeyBindBox")
	GUISetState(@SW_SHOW, $GUI_keybind_box)
	_WinAPI_RedrawWindow($GUI_keybind_box, 0, 0, BitOr($RDW_INVALIDATE, $RDW_UPDATENOW, $RDW_ALLCHILDREN))
	$keybind_box_timeout = $timeout * $INFO_BOX_MS_PER_SECOND

	if $keybind_box_timeout > 0 then
		$keybind_box_timer = TimerInit()
		AdlibRegister("CheckKeyBindBoxTimeout", $INFO_BOX_TIMEOUT_POLL_MS)
	endif

	AutoItSetOption("GUIOnEventMode", $event_mode)
	return true
endfunc


func CheckKeyBindBoxTimeout()
	if $GUI_keybind_box and $keybind_box_timeout > 0 and TimerDiff($keybind_box_timer) >= $keybind_box_timeout then CloseKeyBindBox()
endfunc




; Shared guts for both closers: remember the position, hide the window. The window
; and its controls persist for the next showing, instead of being rebuilt.
func DeleteBoxWindow($box, $x_key, $y_key)
	if not $box then return false
	if not BitAND(WinGetState($box), $WIN_STATE_VISIBLE) then return false
	local $position = WinGetPos($box)

	if IsArray($position) then
		IniWrite($ini_path, $my_name, $x_key, WindowPositionCoord($position[0], "x", true, $position))
		IniWrite($ini_path, $my_name, $y_key, WindowPositionCoord($position[1], "y", true, $position))
	endif

	GUISetState(@SW_HIDE, $box)
	return true
endfunc




; Closes the InfoBox and clears its timeout and position hooks.
; Used by timeout checks and InfoBox close tasks.
;
func CloseInfoBox()
	if not $GUI_info_box then return false
	if $info_box_demo then
		$info_box_demo = false
		AdlibUnRegister("CheckInfoBoxTimeout")
		$info_box_timeout = 0
		UnregisterMinMax($GUI_info_box)
		GUISetState(@SW_HIDE, $GUI_info_box)
		return true
	endif
	if not DeleteBoxWindow($GUI_info_box, "info_box_x", "info_box_y") then return false
	AdlibUnRegister("CheckInfoBoxTimeout")
	$info_box_timeout = 0
	UnregisterMinMax($GUI_info_box)
	return true
endfunc




; Closes the message box window and releases its hooks.
; Used by message box close tasks.
;
func CloseMessageBox()
	if not $GUI_message_box then return false
	if $message_box_demo then
		$message_box_demo = false
		UnregisterMinMax($GUI_message_box)
		GUISetState(@SW_HIDE, $GUI_message_box)
		return true
	endif
	if not DeleteBoxWindow($GUI_message_box, "message_box_x", "message_box_y") then return false
	UnregisterMinMax($GUI_message_box)
	return true
endfunc


; Closes the KeyBind box and clears its timeout and hooks.
; Used by timeout checks and KeyBind box tasks.
;
func CloseKeyBindBox()
	if not $GUI_keybind_box then return false
	if not DeleteBoxWindow($GUI_keybind_box, "keybind_box_x", "keybind_box_y") then return false
	AdlibUnRegister("CheckKeyBindBoxTimeout")
	$keybind_box_timeout = 0
	UnregisterMinMax($GUI_keybind_box)
	return true
endfunc




func ________________________________SCHEDULES()
endfunc



; Run a schedule in its due hour, or for an explicit delayed occurrence. Reads
; presets and preset_names; updates the supplied row after a task rebuilds the
; schedule tables. An empty due stamp uses the current-hour check; a supplied
; YYYY/MM/DD HH:MM:SS stamp permits recovery across an hour or date boundary.
; Returns false when the hour differs or ItsScheduleTime() refuses execution,
; true after the task runs. Advances Custom schedules only if the task leaves
; the same dated occurrence configured. Called by normal polling and
; CheckMissedSchedules().
func CheckTheHour(byref $my_index, $due="")
	if $due = "" and HumanTimeToHour($presets[$my_index][1], $presets[$my_index][3]) <> @HOUR then return false
	local $schedule_name = $preset_names[$my_index]
	local $frequency = $presets[$my_index][10]
	local $fired_due = $presets[$my_index][6] & "/" & $presets[$my_index][4] & "/" & $presets[$my_index][5] & " " & _
		$presets[$my_index][1] & ":" & $presets[$my_index][2] & $presets[$my_index][3]
	if not ItsScheduleTime($my_index, $due) then return false
	if $frequency <> "Custom" then return true
	$my_index = GetPresetIndex($schedule_name)
	if not $my_index or $presets[$my_index][10] <> "Custom" then return true
	if $presets[$my_index][6] & "/" & $presets[$my_index][4] & "/" & $presets[$my_index][5] & " " & _
		$presets[$my_index][1] & ":" & $presets[$my_index][2] & $presets[$my_index][3] <> $fired_due then return true
	; Preserve the cadence when dispatch was delayed past the due minute.
	if $due <> "" and AdvanceCustomScheduleDue($schedule_name, _NowCalc()) then
		ReloadScheduleControlState()
		$my_index = GetPresetIndex($schedule_name)
		return true
	endif
	Reschedule($my_index)
	; A recovered occurrence can advance to another occurrence due this minute.
	if $due <> "" and $my_index then
		if $presets[$my_index][6] = @YEAR and $presets[$my_index][4] = @MON and $presets[$my_index][5] = @MDAY and _
			HumanTimeToHour($presets[$my_index][1], $presets[$my_index][3]) = @HOUR and $presets[$my_index][2] = @MIN then $primed[$my_index] = 1
	endif
	return true
endfunc



; Splits a "YYYY/MM/DD HH:MM:SS" stamp into date and 12-hour time parts for
; custom schedule rollover. Returns year, month, day, hour, minute and ampm
; in ini format; a stamp without time counts as midnight.
;
func StampToParts($stamp)
	local $date = StringSplit(StringLeft($stamp, 10), "/")
	local $time = StringSplit(StringMid($stamp, 12), ":")
	local $hour24 = 0
	local $min = "00"
	if $time[0] >= 2 then
		$hour24 = Number($time[1])
		$min = StringFormat("%02i", Number($time[2]))
	endif
	local $human = HourToHumanTime($hour24)
	local $parts[6] = [StringFormat("%04i", Number($date[1])), StringFormat("%02i", Number($date[2])), StringFormat("%02i", Number($date[3])), _
		$human[0], $min, $human[1]]
	return $parts
endfunc



; First due moment for a minutes or hours schedule saved now. Returns the
; same six ini-format parts as StampToParts(), one full period out, so the
; first firing waits out the interval instead of running at once.
;
func FirstCustomDue($period_name, $count, $year, $mon, $mday, $hour, $min)
	local $unit = "n"
	if $period_name = "Hours" then $unit = "h"
	local $stamp = StringFormat("%04i/%02i/%02i %02i:%02i:00", $year, $mon, $mday, $hour, $min)
	return StampToParts(_DateAdd($unit, $count, $stamp))
endfunc



; Effective start for a minutes or hours schedule at save time. A widget
; moment past the current minute is kept as the deliberate future start;
; anything else is re-anchored one period out. Returns the six ini-format
; parts and sets @extended when it re-anchored.
;
func EffectiveCustomStart($period_name, $count, $year, $mon, $mday, $hour12, $ampm, $min)
	local $widget_stamp = StringFormat("%04i/%02i/%02i %02i:%02i:00", $year, $mon, $mday, HumanTimeToHour($hour12, $ampm), $min)
	if _DateDiff("n", _NowCalc(), $widget_stamp) > 0 then return SetExtended(0, StampToParts($widget_stamp))
	return SetExtended(1, FirstCustomDue($period_name, $count, @YEAR, @MON, @MDAY, @HOUR, @MIN))
endfunc



; ReSchedule.
;
; Novel and effective!
;
; The "trick" to recurring schedules is; after playing the schedule, we
; immediately re-save it, except with a new date. Thanks to _DateAdd(), it's a
; trivial matter to retrieve that by simply adding the user's custom schedule
; to the old schedule date.
;
; Respect to Jos van der Zande for _DateAdd() which makes all this possible.
; Very nice.
;
func Reschedule(byref $my_index)

	debug("Reschedule()   ------------------------------------------------>", @ScriptLineNumber, 3)

	; The ini may have changed under us; reload first so the full-row write
	; below carries current file values, then re-resolve the row by name. A
	; schedule deleted under us has nothing left to advance.
	local $schedule_name = $preset_names[$my_index]
	ReloadScheduleControlState()
	$my_index = GetPresetIndex($schedule_name)
	if not $my_index then return false

	local $current_custom_date = $presets[$my_index][6] & "/" & $presets[$my_index][4] & "/" & $presets[$my_index][5]
	local $unit

	switch $presets[$my_index][14]
		case "Months"
			$unit = "M"

		case "Weeks"
			$unit = "w"

		case "Days"
			$unit = "D"

		case "Hours"
			$unit = "h"

		case "Minutes"
			$unit = "n"

		case else
			$unit = "Y"
	endswitch

	if $unit = "n" or $unit = "h" then
		local $old_stamp = StringFormat("%04i/%02i/%02i %02i:%02i:00", $presets[$my_index][6], $presets[$my_index][4], $presets[$my_index][5], _
			HumanTimeToHour($presets[$my_index][1], $presets[$my_index][3]), $presets[$my_index][2])
		local $mins = Abs(Int($presets[$my_index][15]))
		if not $mins then $mins = 1
		local $new_parts = StampToParts(_DateAdd($unit, $mins, $old_stamp))
		$presets[$my_index][6] = $new_parts[0] ; "Year"
		$presets[$my_index][4] = $new_parts[1] ; "Month"
		$presets[$my_index][5] = $new_parts[2] ; "Day"
		$presets[$my_index][1] = $new_parts[3] ; "Hour"
		$presets[$my_index][2] = $new_parts[4] ; "Min"
		$presets[$my_index][3] = $new_parts[5] ; "AMPM"
	else
		local $new_date = _DateAdd($unit, $presets[$my_index][15], $current_custom_date)
		local $new_schedule = StringSplit($new_date, "/")
		$presets[$my_index][6] = $new_schedule[1] ; "Year"
		$presets[$my_index][4] = $new_schedule[2] ; "Month"
		$presets[$my_index][5] = $new_schedule[3] ; "Day"
	endif

	local $last_event = KeyBindIniRead($ini_schedules, $preset_names[$my_index], "last_event", "")
	SaveSchedule($my_index, $preset_names[$my_index])
	IniWrite($ini_schedules, $preset_names[$my_index], "last_event", $last_event)
	local $reschedule_name = $preset_names[$my_index]
	ReloadScheduleControlState()
	$my_index = GetPresetIndex($reschedule_name)
	if not $my_index then return false
	$primed[$my_index] = 0 ; this schedule re-arms on its next interval; every other schedule keeps its guard
	$last_schedule_min = @MIN ; set this so it can be succesfully re-primed (above)
	LogScheduleEvent("RESCHEDULED " & $preset_names[$my_index] & " new_due=" & $presets[$my_index][6] & "/" & $presets[$my_index][4] & "/" & $presets[$my_index][5] & _
		" " & $presets[$my_index][1] & ":" & $presets[$my_index][2] & $presets[$my_index][3])
	return true
endfunc




; Sets a Custom schedule's next due time. A restart begins one interval after
; the current minute; otherwise only an overdue schedule moves forward on its
; existing cadence. Returns true when the saved due time changes.
;
func AdvanceCustomScheduleDue($schedule_name, $now, $restart=false)
	if KeyBindIniRead($ini_schedules, $schedule_name, "frequency", "") <> "Custom" then return false
	local $date = KeyBindIniRead($ini_schedules, $schedule_name, "Year", "") & "/" & KeyBindIniRead($ini_schedules, $schedule_name, "Month", "") & "/" & _
		KeyBindIniRead($ini_schedules, $schedule_name, "Day", "")
	if not _DateIsValid($date) then return false
	local $hour = HumanTimeToHour(KeyBindIniRead($ini_schedules, $schedule_name, "Hour", 12), KeyBindIniRead($ini_schedules, $schedule_name, "AMPM", "pm"))
	local $minute = KeyBindIniRead($ini_schedules, $schedule_name, "Min", "00")
	local $due = $date & " " & StringFormat("%02i:%02i:00", $hour, $minute)
	local $period = Abs(Int(KeyBindIniRead($ini_schedules, $schedule_name, "custom_unit", 0)))
	if not $period then return false
	local $unit = "Y"
	switch KeyBindIniRead($ini_schedules, $schedule_name, "custom_period", "Years")
		case "Months"
			$unit = "M"
		case "Weeks"
			$unit = "w"
		case "Days"
			$unit = "D"
		case "Hours"
			$unit = "h"
		case "Minutes"
			$unit = "n"
	endswitch
	local $next_due = $due
	if $restart then
		$next_due = _DateAdd($unit, $period, StringLeft($now, 16) & ":00")
	else
		local $late = _DateDiff("n", $due, $now)
		if $late < 1 then return false
		if $unit = "n" or $unit = "h" then
			local $interval_minutes = $period
			if $unit = "h" then $interval_minutes *= 60
			$next_due = _DateAdd("n", (Int($late / $interval_minutes) + 1) * $interval_minutes, $due)
		else
			local $reschedules = 0
			while _DateDiff("n", $next_due, $now) >= 0 and $reschedules < $MAX_CUSTOM_RESCHEDULES
				$next_due = _DateAdd($unit, $period, $next_due)
				$reschedules += 1
			wend
			if $reschedules = $MAX_CUSTOM_RESCHEDULES then return false
		endif
	endif
	if not _DateIsValid(StringLeft($next_due, 10)) then return false
	local $next_bits = StampToParts($next_due)
	IniWrite($ini_schedules, $schedule_name, "Year", $next_bits[0])
	IniWrite($ini_schedules, $schedule_name, "Month", $next_bits[1])
	IniWrite($ini_schedules, $schedule_name, "Day", $next_bits[2])
	if $restart or $unit = "n" or $unit = "h" then
		IniWrite($ini_schedules, $schedule_name, "Hour", $next_bits[3])
		IniWrite($ini_schedules, $schedule_name, "Min", $next_bits[4])
		IniWrite($ini_schedules, $schedule_name, "AMPM", $next_bits[5])
	endif
	if $restart then IniWrite($ini_schedules, $schedule_name, "last_event", "")
	return true
endfunc



; Moves overdue enabled Custom schedules to their next scheduled occurrence
; when the schedules master switch turns on. Disabled schedules are untouched.
;
func CatchUpEnabledCustomSchedules()
	local $names = KeyBindIniReadSectionNames($ini_schedules)
	if not IsArray($names) then return
	local $now = _NowCalc()
	local $changed = false
	for $i = 1 to $names[0]
		if IniReadCheckBoxValue($ini_schedules, $names[$i], "enabled", $ON) <> $ON then continueloop
		if AdvanceCustomScheduleDue($names[$i], $now) then $changed = true
	next
	if $changed then ReloadScheduleControlState()
endfunc



; Account for schedules whose due time passed while processing was unavailable.
; Reads schedule INI data, presets, schedules_enabled, ini_path/my_name,
; schedule_skipped_occurrences and the grace-period constants. An empty since
; stamp checks startup/wake misses without running tasks; a YYYY/MM/DD HH:MM:SS
; stamp checks from that minute through now, including intervening dates.
; Default now reads the clock before each occurrence; a supplied timestamp fixes
; time for the check. Runtime occurrences up to 60 seconds late execute once;
; those over 10 seconds late add a nonblocking SystemMsg notice. Older
; occurrences receive one KeyBindBox
; warning; runtime warnings ignore missed_minutes, while startup/wake recurring
; warnings retain that preference. Foreground application exclusions apply to
; startup, wake and runtime checks. Disabled schedules, intentional application
; skips, newly created past schedules and recorded occurrences are excluded.
; Overdue Custom schedules advance on their cadence; tables reload only when
; their due date changes. Returns true if a delayed task ran or a missed warning
; was issued, false otherwise. Startup, Wake and a gap in normal schedule
; polling call this.
func CheckMissedSchedules($since="", $now=default)
	if $schedules_enabled = $OFF then return false
	local $runtime = $since <> "", $live_time = $now = default
	if $live_time then $now = _NowCalc()
	if $runtime and (not _DateIsValid($since) or $since > $now) then return false
	local $schedule_names = KeyBindIniReadSectionNames($ini_schedules)
	if not IsArray($schedule_names) then return false
	local $missed_window = Abs(Int(KeyBindIniRead($ini_path, $my_name, "missed_minutes", 60)))
	local $missed = "", $late_notices = "", $changed = false, $ran = false
	for $schedule_index = 1 to $schedule_names[0]
		if $schedules_enabled <> $ON then exitloop
		local $schedule_name = $schedule_names[$schedule_index]
		if $runtime and not GetPresetIndex($schedule_name) then continueloop
		if IniReadCheckBoxValue($ini_schedules, $schedule_name, "enabled", $ON) = $OFF then continueloop
		local $frequency = KeyBindIniRead($ini_schedules, $schedule_name, "frequency", "Daily")
		local $hour = HumanTimeToHour(KeyBindIniRead($ini_schedules, $schedule_name, "Hour", 12), KeyBindIniRead($ini_schedules, $schedule_name, "AMPM", "pm"))
		local $minute = KeyBindIniRead($ini_schedules, $schedule_name, "Min", "00")
		local $dated = $frequency = "One Date" or $frequency = "Custom"
		local $date = StringLeft($now, 10), $last_date = $date
		if not $runtime and not $dated and $missed_window then $date = StringLeft(_DateAdd("n", -$missed_window, $now), 10)
		if $runtime then $date = StringLeft($since, 10)
		if $dated then
			$date = KeyBindIniRead($ini_schedules, $schedule_name, "Year", "") & "/" & _
				KeyBindIniRead($ini_schedules, $schedule_name, "Month", "") & "/" & KeyBindIniRead($ini_schedules, $schedule_name, "Day", "")
			$last_date = $date
		endif
		if not _DateIsValid($date) then continueloop
		$date = StringLeft(_DateAdd("D", 0, $date), 10)
		if $dated then $last_date = $date
		local $created = KeyBindIniRead($ini_schedules, $schedule_name, "created", "")
		local $last_event = KeyBindIniRead($ini_schedules, $schedule_name, "last_event", "")
		while $date <> "" and $date <= $last_date
			if $schedules_enabled <> $ON then exitloop
			local $due_date = $date
			$date = $dated ? "" : StringLeft(_DateAdd("D", 1, $date), 10)
			if $live_time then $now = _NowCalc()
			local $due = $due_date & " " & StringFormat("%02i:%02i:00", $hour, $minute)
			local $seconds_late = _DateDiff("s", $due, $now)
			if @error or $seconds_late < 1 then continueloop
			if $runtime and $due < StringLeft($since, 16) & ":00" then continueloop
			local $weekday = DateToDayOfWeekISO(StringLeft($due_date, 4), StringMid($due_date, 6, 2), StringRight($due_date, 2))
			if $frequency = "Weekdays" and $weekday > 4 then continueloop
			if $frequency = "Weekends" and $weekday < 5 then continueloop
			if $frequency <> "Daily" and $frequency <> "Weekdays" and $frequency <> "Weekends" and not $dated then continueloop
			local $started_late = false
			if $created <> "" then
				local $late_diff = _DateDiff("n", $due, $created)
				if not @error and $late_diff > 0 then $started_late = true
			endif
			if $started_late and $frequency <> "Custom" then continueloop
			if $last_event >= $due and $frequency <> "Custom" then continueloop
			if SkipAppsMatch(KeyBindIniRead($ini_schedules, $schedule_name, "skip_apps", "")) then continueloop
			if $runtime then
				if MapExists($schedule_skipped_occurrences, $schedule_name) then
					if $schedule_skipped_occurrences[$schedule_name] = $due then continueloop
				endif
				if $seconds_late <= $SCHEDULE_LATE_GRACE_SECONDS and not $started_late and $last_event <> $due then
					local $poll_index = GetPresetIndex($schedule_name)
					if $poll_index and CheckTheHour($poll_index, $due) then
						$ran = true
						$last_event = $due
						if $seconds_late > $SCHEDULE_LATE_NOTICE_SECONDS then
							local $lateness = $seconds_late & "s"
							if $seconds_late = $SCHEDULE_LATE_GRACE_SECONDS then $lateness = "1m"
							$late_notices &= $MSG_LF & $schedule_name & " - " & $lateness & " late (due " & $due & ")"
						endif
					endif
					continueloop
				endif
			else
				if $seconds_late < $SCHEDULE_LATE_GRACE_SECONDS then continueloop
				if not $dated and (not $missed_window or _DateDiff("n", $due, $now) > $missed_window) then continueloop
			endif
			if $frequency = "Custom" then
				if not AdvanceCustomScheduleDue($schedule_name, $now) then continueloop
				$changed = true
			endif
			if $started_late or $last_event = $due then
				if $frequency = "Custom" then IniWrite($ini_schedules, $schedule_name, "last_event", "")
				continueloop
			endif
			IniWrite($ini_schedules, $schedule_name, "last_event", $due)
			$last_event = $due
			$missed &= $MSG_LF & $schedule_name & " - " & $due
		wend
	next
	if $changed then ReloadScheduleControlState()
	if $late_notices <> "" then SystemMsg("Late Schedules", "Schedules ran after processing was delayed:" & $MSG_LF & $late_notices)
	if $missed <> "" then KeyBindBox("Missed Schedules", "Schedules missed while processing was unavailable:" & $MSG_LF & $missed, $INFO_BOX_CENTER, $INFO_BOX_CENTER, 0, true)
	return $ran or $missed <> ""
endfunc




; Writes schedule and speech milestones to an append-only event log for
; later timing analysis, once debug_level reaches 8. Data in: the event
; text; $data_dir supplies the live log path. Data out: true when the line is
; written or the debug level is below 8, false when the file cannot be
; opened. Each line carries the _NowCalc() stamp plus @MSEC. Oversized logs
; rotate through BackupLogFile() into the Logs directory before the write,
; honouring max_log_size with zero meaning no limit. The file is removed at
; launch with the other logs, so each session starts fresh. Called on
; schedule fire, speech start and finish, reschedule, quit, exit and boot,
; a few lines per hour at most.
;
func LogScheduleEvent($event_text)
	if $debug_level <> 8 then return true
	local $log_path = $data_dir & "\Schedules.log"
	if $max_log_size <> 0 and FileGetSize($log_path) > ($max_log_size * 1048576) then BackupLogFile($log_path)
	local $handle = FileOpen($log_path, $FO_APPEND + $FO_CREATEPATH + $FO_UTF8)
	if $handle = -1 then return false
	FileWrite($handle, _NowCalc() & "." & @MSEC & " " & $event_text & @LF)
	FileClose($handle)
	return true
endfunc




; Runs an enabled schedule unless its foreground application exclusion matches.
; Reads schedules_enabled, presets and preset_names. An empty due stamp uses
; today at the configured time; a supplied YYYY/MM/DD HH:MM:SS stamp identifies
; a delayed occurrence. Writes that due stamp to last_event before dispatch and
; clears the primed flag. Writes the actual dispatch time to last_fired after
; KeyBindAction() reports started=true, error=0 and a value other than Boolean
; false. Queued continuations and external programs can finish later. Does not
; recreate a schedule removed by its Task. Application exclusions instead record
; the due stamp in schedule_skipped_occurrences. Returns false when disabled or
; excluded, true after dispatch is attempted regardless of the Task result or
; timestamp write failure. CheckTheHour() calls this for normal and delayed
; execution.
func ItsScheduleTime($my_index=0, $due="")

	debug("ItsScheduleTime()   ------------------------------------------->", @ScriptLineNumber, 3)

	if $presets[$my_index][7] <> $ON then return false ; This schedule preset is disabled
	if $schedules_enabled = $OFF then return false ; Schedules master disabled
	if $due = "" then $due = StringFormat("%04i/%02i/%02i %02i:%02i:00", @YEAR, @MON, @MDAY, _
		HumanTimeToHour($presets[$my_index][1], $presets[$my_index][3]), $presets[$my_index][2])
	if SkipAppsMatch($presets[$my_index][20]) then
		$schedule_skipped_occurrences[$preset_names[$my_index]] = $due
		debug("Skipped schedule " & $preset_names[$my_index] & " for foreground app.", @ScriptLineNumber, 3)
		LogScheduleEvent("SKIPPED " & $preset_names[$my_index] & " for foreground app")
		return false ; Custom schedules retry when the foreground exclusion clears
	endif

	$primed[$my_index] = 0
	$last_schedule_min = @MIN
	local $schedule_name = $preset_names[$my_index], $fired_at = _NowCalc()
	$current_trigger = $schedule_name
	IniWrite($ini_schedules, $schedule_name, "last_event", $due)
	LogScheduleEvent("FIRED " & $schedule_name & " due=" & $due)
	local $execution = KeyBindAction($presets[$my_index][19], false, default, true)
	if IsMap($execution) then
		if $execution["started"] and $execution["error"] = 0 then
			if not IsBool($execution["value"]) or $execution["value"] then
				if KeyBindIniRead($ini_schedules, $schedule_name, "frequency", "") <> "" then IniWrite($ini_schedules, $schedule_name, "last_fired", $fired_at)
			endif
		endif
	endif
	return true
endfunc






func _____________________________________MAG()
endfunc




; Start or stop window measurement without blocking persistent operation.
; Takes Dimensions() command text or oneshot/on/off/toggle; an empty value
; means oneshot. Reads the picker/magnifier state and shared mouse-hook IDs.
; Returns true when persistent mode starts or stopping succeeds, the
; clipboard result for a completed one-shot, or false with @error 1 for an
; unknown mode and 2 for an unavailable hook or active magnifier. One-shot
; waits for one click and copies its geometry; persistent mode returns at
; once and CheckStuff() creates one ClipBoard slot per click. No INI writes.
; Repeated on keeps one hook; switching to oneshot waits for its next click.
func DimensionPlucker($command="oneshot")
	local $mode = "oneshot"
	; Tray events supply no arguments and do not initialize parameters.
	if @NumParams then $mode = $command
	if StringInStr($mode, "(") then TrimCommandLine($mode, true)
	$mode = StringLower(StringStripWS($mode, $STR_STRIP_ENDS))
	if $mode = "" then $mode = "oneshot"
	switch $mode
		case "off"
			return CloseDimensionPlucker()
		case "toggle"
			if $plucking then return CloseDimensionPlucker()
			$mode = "on"
		case "on", "oneshot"
		case else
			return SetError(1, 0, false)
	endswitch
	if $mag_open then return SetError(2, 0, false)
	if $plucking then ServiceDimensions()
	if not $plucking then
		$__hMouseProc = DllCallbackRegister("MouseHook", "long", "int;wparam;lparam")
		if not $__hMouseProc then return SetError(2, 0, false)
		$__hHook = _WinAPI_SetWindowsHookEx($WH_MOUSE_LL, DllCallbackGetPtr($__hMouseProc), _WinAPI_GetModuleHandle(0))
		if not $__hHook then
			DllCallbackFree($__hMouseProc)
			$__hMouseProc = 0
			return SetError(2, 0, false)
		endif
		$plucking = true
		$dimensions_has_base = false
		$dimensions_result = false
	endif
	$dimensions_persistent = $mode = "on"
	ServiceDimensions()
	if $dimensions_persistent then return true
	while $plucking and not $dimensions_persistent
		ServiceDimensions()
		Sleep(10)
	wend
	return $dimensions_result or $dimensions_persistent
endfunc


; Format measured geometry for the picker or a captured report.
; Takes WinGetPos()'s [x, y, width, height] and whether to add a numeric
; tuple. Returns the X/Y/Width/Height text, optionally followed by the
; tab-separated tuple, or empty text for an invalid array. Reads no globals
; and writes nothing; the tooltip and mouse hook share this formatting.
func DimensionData($position, $complete=false)
	if not IsArray($position) or UBound($position) < 4 then return ""
	local $data = "X:" & $position[0] & "px Y:" & $position[1] & "px Width:" & $position[2] & "px Height:" & $position[3] & "px"
	if $complete then $data &= @TAB & "==>" & @TAB & "(" & $position[0] & "," & $position[1] & "," & $position[2] & "," & $position[3] & ")"
	return $data
endfunc


; Deliver queued dimension captures and refresh the picker tooltip.
; Takes no parameters; reads picker mode, pending capture map and counters.
; Returns false when idle or no target geometry is available, true after
; processing captures or a valid target. The first persistent capture uses
; SetClipPile() to replace the clipboard; later clicks add separate slots. One-shot
; copies its first capture and closes. The active window supplies the
; persistent tooltip; one-shot follows the mouse. The hook queues snapshots
; under increasing integer keys so clicks arriving during delivery survive.
; CheckStuff() polls persistent mode; DimensionPlucker() polls one-shot.
func ServiceDimensions()
	if not $plucking and $dimensions_read >= $dimensions_written then return false
	while $dimensions_read < $dimensions_written
		$dimensions_read += 1
		local $data = $dimensions_pending[$dimensions_read]
		MapRemove($dimensions_pending, $dimensions_read)
		if $dimensions_persistent then
			if not $dimensions_has_base then
				SetClipPile($data & @LF)
				$dimensions_has_base = true
			else
				PushClipSlot($data & @LF)
				RebuildClipPile()
			endif
			$dimensions_result = true
		else
			$dimensions_result = ClipPut($data)
			CloseDimensionPlucker()
			return true
		endif
	wend
	if not $plucking then return true
	local $window
	if $dimensions_persistent then
		$window = WinGetHandle("[ACTIVE]")
	else
		local $mouse = MouseGetPos()
		if not IsArray($mouse) then return false
		$window = GetWindowUnderMouse($mouse[0], $mouse[1])
	endif
	local $position = WinGetPos($window)
	local $display = DimensionData($position)
	if $display = "" then return false
	local $tip = "Click to copy these dimensions to ClipBoard"
	if $dimensions_persistent then $tip = "Click to create a ClipBoard slot; Dimensions(off) to stop"
	ToolTip($display, $position[0], $position[1], $tip)
	return true
endfunc


; Release the dimensions picker while preserving captures already queued.
; Takes no parameters; reads the picker flag, shared hook/callback handles
; and persistent state. Returns true, including when already stopped.
; Unhooks before draining persistent captures, clears pending state and
; removes the tooltip. One-shot discards extra queued clicks after its first
; report. Called by off/toggle, completed one-shot, Mag() and shutdown.
func CloseDimensionPlucker()
	if not $plucking then return true
	$plucking = false
	_WinAPI_UnhookWindowsHookEx($__hHook)
	DllCallbackFree($__hMouseProc)
	$__hHook = 0
	$__hMouseProc = 0
	if $dimensions_persistent then ServiceDimensions()
	local $empty[]
	$dimensions_pending = $empty
	$dimensions_written = 0
	$dimensions_read = 0
	$dimensions_persistent = false
	ToolTip("")
	return true
endfunc




; Magnifier-Color-Picker.
;
; Props to McBarby for the cross-hairs.
; Thanks to Jos for fixing the re-load! Oh Man!
;
; Select one colour or keep collecting colours without blocking commands.
; Accepts an optional mode or full Mag()/MagPicker() command. Reads the
; picker and colour-output preferences. Returns true on start/stop or after
; a one-shot selection, false with @error 1 for an invalid mode or @error 2
; when the mouse hook cannot be installed. Persistent clicks create slots;
; one-shot output follows the clipboard/report preferences. Modes are not
; saved. Starting this picker closes Dimensions().
;
func Mag($command="oneshot")
	local $mode = "oneshot"
	; Tray events supply no arguments and do not initialize parameters.
	if @NumParams then $mode = $command
	if StringInStr($mode, "(") then TrimCommandLine($mode, true)
	$mode = StringLower(StringStripWS($mode, $STR_STRIP_ENDS))
	if $mode = "" then $mode = "oneshot"
	switch $mode
		case "off"
			return CloseMouseWin(false)
		case "toggle"
			if $mag_open then return CloseMouseWin(false)
			$mode = "on"
		case "on", "oneshot"
		case else
			return SetError(1, 0, false)
	endswitch
	if $plucking then CloseDimensionPlucker()
	if $mag_open then ServiceMag()
	if $mag_open then
		$mag_persistent = $mode = "on"
	else
		$color_was_clicked = false
		$mag_has_base = false
		$mag_report_pending = ""
		$mag_persistent = $mode = "on"
		global $iMagZoom = 5
		global $iMagWidth = Ceiling(100/$iMagZoom)
		global $iMagHeight = Ceiling(100/$iMagZoom)

		global $hDCDesk = 0
		global $hDCZoom = 0
		global $hPen = 0, $mag_previous_pen = 0
		global $hUser32 = DllOpen("user32.dll")
		global $hGDI32 = DllOpen("gdi32.dll")

		global $hCross = GUICreate('', 48, 48, -1, -1, $WS_POPUP, $WS_EX_TOPMOST)
		WinSetTrans($hCross, '', 0)
		GUISetCursor(3, 1, $hCross)
		local $my_width = $iMagWidth * $iMagZoom
		local $my_height = $iMagHeight * $iMagZoom

		global $hZoom = GUICreate("MagPicker", $my_width, $my_height, MouseGetPos(0), MouseGetPos(1), BitOr($WS_POPUP, $WS_BORDER), $WS_EX_TOPMOST)

		global $mag_xy = 	GUICtrlCreateLabel("", 1, 1, ($my_width/1.33), 13, $SS_LEFTNOWORDWRAP)
		GUICtrlSetBkColor(-1, 0xEFEFEF)

		global $mag_label = GUICtrlCreateLabel("", ($my_width/2)+2, $my_height-13, (($my_width)/2)-3, 13, $SS_RIGHT)
		GUICtrlSetBkColor(-1, 0xEFEFEF)


		$__hMouseProc = DllCallbackRegister("MouseHook", "long", "int;wparam;lparam")
		if $__hMouseProc then $__hHook = _WinAPI_SetWindowsHookEx($WH_MOUSE_LL, DllCallbackGetPtr($__hMouseProc), _WinAPI_GetModuleHandle(0))
		if not $__hMouseProc or not $__hHook then
			if $__hMouseProc then DllCallbackFree($__hMouseProc)
			$__hMouseProc = 0
			$__hHook = 0
			GUIDelete($hZoom)
			GUIDelete($hCross)
			DllClose($hUser32)
			DllClose($hGDI32)
			$mag_persistent = false
			return SetError(2, 0, false)
		endif
		$mag_open = true
		GUISetState(@SW_SHOWNOACTIVATE, $hCross)
		GUISetState(@SW_SHOWNOACTIVATE, $hZoom)
		UpdateMag()
		$pixel_color = Hex(PixelGetColor(MouseGetPos(0), MouseGetPos(1)), 6)
		GUICtrlSetData($mag_label, $pixel_color)
	endif
	if $mag_persistent then return true
	while $mag_open and not $mag_persistent
		ServiceMag()
		Sleep(10)
	wend
	return true
endfunc



; Deliver captured colours without doing clipboard or file work in the hook.
; Accepts whether automatic report opening is permitted; reads the capture
; queue and colour preferences. Returns
; false when idle or another service call is active, true after servicing an
; open picker. Copy colors enables clipboard output and persistent slots.
; The first copied capture replaces the pile; later captures add slots.
; Report-file output is independent. One-shot captures retain the existing
; clipboard/report output and close the picker. Called by CheckStuff(), Mag()
; and CloseMouseWin(); captures arriving during delivery remain in the queue.
func ServiceMag($allow_open=true)
	if not $mag_open or $mag_servicing then return false
	$mag_servicing = true
	while $mag_read < $mag_written
		$mag_read += 1
		local $sample = $mag_pending[$mag_read]
		MapRemove($mag_pending, $mag_read)
		$pixel_color = $sample[0]
		$color_was_clicked = true
		$clicked_mouse_x = $sample[1]
		$clicked_mouse_y = $sample[2]
		if $color_to_clipboard = $ON then
			if $mag_persistent then
				local $value = ConvertColorValue($sample[0], $picker_color_format, $color_add_prefix)
				if not $mag_has_base then
					SetClipPile($value & @LF)
					$mag_has_base = true
				else
					PushClipSlot($value & @LF)
					RebuildClipPile()
				endif
			else
				PutColorInClipboard($sample[0], $picker_color_format)
			endif
		endif
		if $create_color_report = $ON then
			local $report = CreateColorReport($sample, $color_to_clipboard = $ON and not $mag_persistent, $allow_open and not $mag_persistent and $mag_report_pending = "")
			if $mag_persistent and IsString($report) and $color_report_to_file = $ON then $mag_report_pending = $color_report_file
		endif
		if not $mag_persistent then
			$mag_servicing = false
			CloseMouseWin(false, $allow_open)
			return true
		endif
	wend
	$mag_servicing = false
	if $mag_stop_requested then CloseMouseWin(false, $allow_open)
	return true
endfunc


; Repaints the magnifier view around the mouse or given point.
; Used by the magnifier loop; reset restores fresh contexts.
;
func UpdateMag($_iX=-1, $_iY=-1, $reset = false)

	local static $fInit = true
	if $reset then
		$fInit = true
		return
	endif

	if $fInit then
		$fInit = False
		$hDCDesk = _WinAPI_GetDC(0)
		$hDCZoom = _WinAPI_GetDC($hZoom)
		$hPen = _WinAPI_CreatePen($PS_SOLID, 3, 0x008B9094)
		$mag_previous_pen = _WinAPI_SelectObject($hDCZoom, $hPen)
		$_iX = MouseGetPos(0)
		$_iY = MouseGetPos(1)
	endif

	local $iW = $iMagWidth * $iMagZoom
	local $iH = $iMagHeight * $iMagZoom

	if not @error then
		DLLCall($hGDI32, "int", "StretchBlt", "int", $hDCZoom, "int", _
			0, "int", 0, "int", $iW, "int", $iH, "int", $hDCDesk, "int", _
			$_iX - $iMagWidth/2, "int", $_iY - $iMagHeight/2, "int", $iMagWidth ,"int", $iMagHeight, _
			"long", $SRCCOPY)
		; draw the crosshair	(start x, start y, end x, end y)
		GDI32_DrawLine($hDCZoom, ($iW/2)+2, $iH/8+12, ($iW/2)+2, 4*($iH/8)-2, $hGDI32)     ; vertical top
		GDI32_DrawLine($hDCZoom, ($iW/2)+2, 5*($iH/8)-6, ($iW/2)+2, 7*($iH/8)-8, $hGDI32) ; vertical bottom
		GDI32_DrawLine($hDCZoom, $iW/8+4, ($iH/2)+2, (3*($iW/8))+10, ($iH/2)+2, $hGDI32)     ; horizontal left
		GDI32_DrawLine($hDCZoom, 4*($iW/8)+7, ($iH/2)+2, 7*($iW/8)+4, ($iH/2)+2, $hGDI32) ; horizontal right
	endif

endfunc



; Draws one line on a device context through GDI.
; Used for the magnifier crosshair; returns the end struct.
;
func GDI32_DrawLine(byref $_hDC, $_iX0, $i_Y0, $_iX1, $i_Y1, $_hDll=-1)
	If $_hDll = -1 then $_hDll = "gdi32.dll"
	Local $tCurrent = DllStructCreate("struct; long X;long Y; endstruct")
	DllCall($_hDll, "int", "MoveToEx", "int", $_hDC, "int", $_iX0, "int", $i_Y0, "ptr", DllStructGetPtr($tCurrent))
	DllCall($_hDll, "int", "LineTo", "int", $_hDC, "int", $_iX1, "int", $i_Y1)
	return $tCurrent
endfunc



; Low-level mouse hook.
func MouseHook($_nCode, $_wParam, $_lParam)
	local $tMSLLHookSTRUCT = DllStructCreate("struct; long X;long Y; endstruct; " & _
		"DWORD mouseData; DWORD flags; DWORD time; ULONG_PTR dwExtraInfo;endstruct", $_lParam)
	if $_nCode < 0 Then Return _WinAPI_CallNextHookEx($__hHook, $_nCode, $_wParam, $_lParam)
	local $iXz
	local $iYz
	local $mX
	local $mY
	local $iX = $tMSLLHookSTRUCT.X
	local $iY = $tMSLLHookSTRUCT.Y

	if $plucking then
		if $_wParam = $WM_LBUTTONDOWN then
			local $window = GetWindowUnderMouse($iX, $iY)
			if _WinAPI_GetClassName($window) = "tooltips_class32" then $window = WinGetHandle("[ACTIVE]")
			local $position = WinGetPos($window)
			local $report = DimensionData($position, true)
			if $report <> "" then
				local $title = WinGetTitle($window)
				if $dimensions_persistent and $title <> "" then $report = $title & @LF & $report
				$dimensions_written += 1
				$dimensions_pending[$dimensions_written] = $report
			endif
		endif
		return _WinAPI_CallNextHookEx($__hHook, $_nCode, $_wParam, $_lParam)
	endif

	switch $_wParam
		case $WM_LButtonDown
			if $mag_open and not $mag_stop_requested and ($mag_persistent or $mag_written = 0) then
				local $clicked_window = GetWindowUnderMouse($iX, $iY)
				local $clicked_position = WinGetPos($clicked_window)
				local $sample[6] = [Hex(PixelGetColor($iX, $iY), 6), $iX, $iY, WinGetTitle($clicked_window), $clicked_position, _NowTime()]
				$mag_written += 1
				$mag_pending[$mag_written] = $sample
			endif

		case $WM_MouseMove
			if not $mag_open then return
			WinMove($hCross, "", $iX -24, $iY -24)
			$iXz = ($iX +24 + $iMagWidth*$iMagZoom > @DesktopWidth) ? $iX -(24 + $iMagWidth*$iMagZoom) : $iX +24
			$iYz = ($iY +24 + $iMagHeight*$iMagZoom > @DesktopHeight) ? $iY -(24 + $iMagHeight*$iMagZoom) : $iY +24
			WinMove($hZoom, "", $iXz + $iMagWidth/2, $iYz)
			UpdateMag($iX, $iY)
			$mX = MouseGetPos(0)
			$mY = MouseGetPos(1)
			; $pixel_color is also used elsewhere.
			$pixel_color = Hex(PixelGetColor($mX, $mY), 6)
			GUICtrlSetData($mag_label, $pixel_color)
			GUICtrlSetData($mag_xy, " x:" & $mX & " y:" & $mY)
	endswitch

	return _WinAPI_CallNextHookEx($__hHook, $_nCode, $_wParam, $_lParam)
endfunc




; Releases magnifier handles, DLLs and the mouse hook.
; Used when the magnifier closes and at shutdown.
;
func ReleaseHooks()
	UpdateMag(default, default, true)
	if $mag_previous_pen then _WinAPI_SelectObject($hDCZoom, $mag_previous_pen)
	if $hPen then _WinAPI_DeleteObject($hPen)
	if $hDCZoom then _WinAPI_ReleaseDC($hZoom, $hDCZoom)
	if $hDCDesk then _WinAPI_ReleaseDC(0, $hDCDesk)
	DllClose($hUser32)
	DllClose($hGDI32)
	if $__hHook then _WinAPI_UnhookWindowsHookEx($__hHook)
	if $__hMouseProc then DllCallbackFree($__hMouseProc)
	$__hHook = 0
	$__hMouseProc = 0
	$hDCDesk = 0
	$hDCZoom = 0
	$hPen = 0
	$mag_previous_pen = 0
endfunc




; Stop the magnifier and release its windows, GDI objects and mouse hook.
; Takes whether an unclicked one-shot sample should use the current colour;
; and whether deferred report opening is permitted. Reads picker state and
; output preferences. Returns true, including when
; already closed. A stop requested during delivery waits for the queued
; captures to finish; further clicks are ignored. Called by off/toggle,
; completed selection, the opening HotKey and shutdown;
; false prevents an extra sample when stopping or exiting. Opens the last
; report written by persistent capture once if Open report on sample is on.
;
func CloseMouseWin($sample_current=true, $allow_open=true)
	if not $mag_open then return true
	if $mag_servicing then
		$mag_stop_requested = true
		return true
	endif
	$mag_stop_requested = false
	ServiceMag($allow_open)
	if not $mag_open then return true
	$mag_open = false
	if $sample_current and not $mag_persistent then
		if $color_to_clipboard = $ON then PutColorInClipboard($pixel_color, $picker_color_format)
		if $create_color_report = $ON then CreateColorReport(default, $color_to_clipboard = $ON, $mag_report_pending = "")
	endif
	ReleaseHooks()
	GUIDelete($hZoom)
	GUIDelete($hCross)
	local $empty[]
	$mag_pending = $empty
	$mag_written = 0
	$mag_read = 0
	$mag_persistent = false
	local $report_path = $mag_report_pending
	$mag_report_pending = ""
	if $allow_open and $report_path <> "" and $open_report_on_sample = $ON then ShellExecute($report_path)
	return true
endfunc




; Switch color output format for the rest of the current task.
;
func SwitchColorFormat(byref $command)

	TrimCommandLine($command)
	$command = StringStripWS($command, $STR_STRIP_ENDS)

	local $format_index = -1

	if StringIsInt($command) then
		$format_index = Int($command)
	else
		$format_index = FindUniqueArrayPrefix($color_output_formats, $command, 1)
	endif

	if $format_index < 1 or $format_index > $color_output_formats[0] then return false

	return SetColorOutputFormat($color_output_formats[$format_index])
endfunc




; Selects the format for sampled colors and refreshes a copied color.
; Takes a canonical color_output_formats name and optional save flag; reads
; ini_path, my_name and the remembered clipboard color. Returns false on a
; requested save failure without changing live or clipboard state; true
; otherwise. Saving increments the in-memory picker_color_format_revision,
; so Task cleanup restores the saved choice instead of an older temporary
; format. Updates clipboard text only if it still exactly matches the last
; copied color. KeyBind() and the tray save; SwitchColorFormat() is temporary.
func SetColorOutputFormat($new_color_format, $save=false)
	if $save then
		local $changes[]
		$changes["picker_color_format"] = $new_color_format
		if not SaveIniSectionChanges($my_name, $changes) then return false
		$picker_color_format_revision += 1
	endif
	local $clipboard = ClipGet()
	local $clipboard_error = @error
	if not $clipboard_error and $last_clipboard_color <> "" and $clipboard == $last_clipboard_color then _
		PutColorInClipboard($last_clipboard_color_rgb, $new_color_format)
	$picker_color_format = $new_color_format
	return true
endfunc




; Put a converted color in the clipboard and remember its exact value.
;
func PutColorInClipboard($rgb_color, $color_format)

	local $color_value = ConvertColorValue($rgb_color, $color_format, $color_add_prefix)
	if not ClipPut($color_value) then return false

	$last_clipboard_color = $color_value
	$last_clipboard_color_rgb = $rgb_color
	return true
endfunc




; Format a colour sample and send its report to the configured destination.
; Accepts an optional [RGB, x, y, title, position array, time] click snapshot
; and whether clipboard output and automatic opening are permitted. Reads
; colour-format/report
; preferences; omitted snapshots use the current colour and click globals.
; Returns the report text, or false when its file cannot be written. When
; file output is enabled, appends and optionally opens the report. Persistent
; Mag() disables clipboard output and defers opening until capture stops.
;
func CreateColorReport($sample=default, $copy_to_clipboard=true, $allow_open=true)

	debug("CreateColorReport()   ----------------------------------------->", @ScriptLineNumber, 3)

	local $report_string, $reporting_format, $format_color
	local $sample_clicked = IsArray($sample) or $color_was_clicked
	if not IsArray($sample) then
		local $clicked_window = GetWindowUnderMouse($clicked_mouse_x, $clicked_mouse_y)
		local $position = WinGetPos($clicked_window)
		local $current[6] = [$pixel_color, $clicked_mouse_x, $clicked_mouse_y, WinGetTitle($clicked_window), $position, _NowTime()]
		$sample = $current
	endif
	local $window_position = $sample[4]
	$report_string = "Color Picked @ " & $sample[5] & ": " & ConvertColorValue($sample[0], $picker_color_format, $color_add_prefix) & $LOG_LF

	if $sample_clicked and $color_report_dimensions = $ON then
		$report_string &= $LOG_LF & "Mouse position: " & $sample[1] & "," & $sample[2] & $LOG_LF
		if IsArray($window_position) then
			$report_string &= $LOG_LF & "Clicked: " & $LOG_LF & _
					@TAB & $sample[3] & $LOG_LF & _
					@TAB & @TAB & "Position: " & $window_position[0] & "," & $window_position[1] & $LOG_LF & _
					@TAB & @TAB & "Size: " & $window_position[2] & "x" & $window_position[3] & $LOG_LF
		endif
	endif

	$report_string &= $LOG_LF & "Converted Color Values:" & $LOG_LF & $LOG_LF

	for $i = 1 to $color_output_formats[0]
		$reporting_format = $color_output_formats[$i]
		$format_color = ConvertColorValue($sample[0], $reporting_format, $color_add_prefix)
		$report_string &= @Tab & $reporting_format & ":" & @Tab & $format_color & $LOG_LF
	next

	switch $color_report_to_file
		case $OFF
			if $copy_to_clipboard then ClipPut($report_string)

		case else
			if not EnsureServerDir() then
				ReportDirUnavailable()
				return false
			endif
			if FileExists($color_report_file) then $report_string = $LOG_LF & $LOG_LF & $report_string
			if not FileWrite($color_report_file, $report_string) then return false
			if $tray_open_color_report then TrayItemSetState($tray_open_color_report, $TRAY_ENABLE)
			if $allow_open and $open_report_on_sample = $ON then ShellExecute($color_report_file)
	endswitch
	return $report_string
endfunc






func ________________________________SENTINELS()
endfunc



; CheckSentinelWatcher()
;
; Use directory notifications while available. If a watcher notification cannot
; be created or becomes invalid, scan and retry using Sentinel's check rate.
;
func CheckSentinelWatcher()

	if $do_sentinel <> $ON then
		StopAllSentinelWatchers()
		return false
	endif

	local $did_work = false

	local $names = $sentinel_names, $pass_revision = $sentinel_change_serial
	for $i = 1 to $names[0]
		local $name = $names[$i]
		if $pass_revision <> $sentinel_change_serial then
			if not InArray($sentinel_names, $name) then continueloop
		endif
		if $sentinel_kinds[$name] = $SENTINEL_KIND_FILE then
			StopSentinelWatcher($name)
			continueloop
		endif

		if $sentinel_enabled[$name] <> $ON then
			StopSentinelWatcher($name)
			continueLoop
		endif

		if MapExists($sentinel_watched, $name) and _
				($sentinel_watched[$name] <> $sentinel_folders[$name] or not FileExists($sentinel_folders[$name])) then StopSentinelWatcher($name)

		if not MapExists($sentinel_handles, $name) or not $sentinel_handles[$name] then
			if MapExists($sentinel_retry, $name) and $sentinel_retry[$name] and TimerDiff($sentinel_retry[$name]) < ($sentinel_rates[$name] * 1000) then continueLoop

			$sentinel_retry[$name] = TimerInit()
			if not StartSentinelWatcher($name) then
				if RunSentinelCheck($name) then $did_work = true
				continueLoop
			endif

			; The watcher is active before this catch-up scan, so changes during the scan
			; remain signalled for the next pass.
			$sentinel_retry[$name] = 0
			if RunSentinelCheck($name) then $did_work = true
			continueLoop
		endif

		local $wait_result = _WinAPI_WaitForSingleObject($sentinel_handles[$name], 0)

		switch $wait_result
			case $SENTINEL_WAIT_SIGNALED
				if not _WinAPI_FindNextChangeNotification($sentinel_handles[$name]) then
					debug("Unable to rearm Sentinel folder notification; using polling.", @ScriptLineNumber, 1)
					StopSentinelWatcher($name)
					$sentinel_retry[$name] = TimerInit()
				endif

				if RunSentinelCheck($name) then $did_work = true

			case $SENTINEL_WAIT_TIMEOUT
				; A FAILED file sitting unchanged raises no notification,
				; so a Sentinel with pending failures rescans at its own
				; rate until the file succeeds or trips its error condition.
				; A repaired group rescans once, the same way.
				if SentinelHasFailures($name) or SentinelNeedsRescan($name) then
					if not MapExists($sentinel_fail_retry, $name) or not $sentinel_fail_retry[$name] or _
							TimerDiff($sentinel_fail_retry[$name]) >= ($sentinel_rates[$name] * 1000) then
						$sentinel_fail_retry[$name] = TimerInit()
						if RunSentinelCheck($name) then $did_work = true
					endif
				endif

			case else
				debug("Sentinel folder notification failed; using polling.", @ScriptLineNumber, 1)
				StopSentinelWatcher($name)
				$sentinel_retry[$name] = TimerInit()
				if RunSentinelCheck($name) then $did_work = true
		endswitch
	next

	return $did_work
endfunc




; StartSentinelWatcher($name)
;
func StartSentinelWatcher($name)

	if MapExists($sentinel_handles, $name) and $sentinel_handles[$name] then return true
	if not FileExists($sentinel_folders[$name]) then return false

	$sentinel_handles[$name] = _WinAPI_FindFirstChangeNotification($sentinel_folders[$name], _
			BitOR($FILE_NOTIFY_CHANGE_FILE_NAME, $FILE_NOTIFY_CHANGE_SIZE, $FILE_NOTIFY_CHANGE_LAST_WRITE), false)

	if not $sentinel_handles[$name] then
		debug("Unable to watch Sentinel folder; using polling: =>" & $sentinel_folders[$name] & "<=", @ScriptLineNumber, 1)
		return false
	endif

	$sentinel_watched[$name] = $sentinel_folders[$name]
	debug("Watching Sentinel folder: =>" & $sentinel_watched[$name] & "<=", @ScriptLineNumber, 2)
	return true
endfunc




; StopSentinelWatcher($name)
;
func StopSentinelWatcher($name)

	if MapExists($sentinel_handles, $name) and $sentinel_handles[$name] then _WinAPI_FindCloseChangeNotification($sentinel_handles[$name])
	$sentinel_handles[$name] = 0
	$sentinel_watched[$name] = ""
	$sentinel_retry[$name] = 0
endfunc




; StopAllSentinelWatchers()
;
func StopAllSentinelWatchers()

	for $i = 1 to $sentinel_names[0]
		StopSentinelWatcher($sentinel_names[$i])
	next
endfunc


; Read a watched file's identity, write time, and size. An empty result means
; the file is missing or unavailable; no task runs for that state.
;
func SentinelFileState($path)
	if not SentinelPathValid($path, $SENTINEL_KIND_FILE) then return ""
	local $handle = _WinAPI_CreateFileEx($path, $OPEN_EXISTING, $FILE_READ_ATTRIBUTES, $FILE_SHARE_ANY)
	if not $handle then return ""
	local $info = _WinAPI_GetFileInformationByHandle($handle)
	_WinAPI_CloseHandle($handle)
	if not IsArray($info) or not IsDllStruct($info[3]) then return ""
	return $info[4] & "|" & $info[7] & "|" & DllStructGetData($info[3], "Hi") & ":" & DllStructGetData($info[3], "Lo") & "|" & $info[5]
endfunc


; Mark file Sentinels for verification after a Windows shell change message.
; Task commands run later from the main loop, outside this message callback.
;
func SentinelFileMessage($window, $message, $wparam, $lparam)
	#forceref $window, $message, $wparam, $lparam
	$sentinel_file_dirty = true
	return $GUI_RUNDEFMSG
endfunc




; Register every distinct parent folder of one Sentinel's watched files
; for shell change messages. Missing folders are skipped and retried on
; the rate timer; the poll check covers all files regardless.
func StartSentinelFileWatcher($name)
	if $sentinel_files[$name] = "" then return false
	if MapExists($sentinel_file_watch_ids, $name) then return true
	local $file_list = SentinelFileList($sentinel_files[$name])
	if $file_list[0] = 0 then return false
	local $parents[1] = [0]
	for $f = 1 to $file_list[0]
		local $parent = GetParent($file_list[$f])
		if $parent = "" then continueLoop
		local $seen = false
		for $p = 1 to $parents[0]
			if StringLower($parents[$p]) = StringLower($parent) then $seen = true
		next
		if $seen then continueLoop
		$parents[0] += 1
		if $parents[0] >= UBound($parents) then redim $parents[$parents[0] + 4]
		$parents[$parents[0]] = $parent
	next
	if $parents[0] = 0 then return false
	if MapExists($sentinel_file_watch_retry, $name) and $sentinel_file_watch_retry[$name] and _
		TimerDiff($sentinel_file_watch_retry[$name]) < $sentinel_rates[$name] * 1000 then return false
	$sentinel_file_watch_retry[$name] = TimerInit()
	if not $GUI_session_events then return false
	if not $sentinel_file_message then
		$sentinel_file_message = _WinAPI_RegisterWindowMessage("KeyBindSentinelFileChange")
		GUIRegisterMsg($sentinel_file_message, "SentinelFileMessage")
	endif
	local $watch_ids[1] = [0]
	local $watch_paths[1] = [0]
	for $p = 1 to $parents[0]
		if not IsDir($parents[$p]) then continueLoop
		local $watch_id = _WinAPI_ShellChangeNotifyRegister($GUI_session_events, $sentinel_file_message, _
			BitOR($SHCNE_CREATE, $SHCNE_DELETE, $SHCNE_RENAMEITEM, $SHCNE_UPDATEITEM, $SHCNE_UPDATEDIR), _
			BitOR($SHCNRF_INTERRUPTLEVEL, $SHCNRF_SHELLLEVEL), $parents[$p])
		if not $watch_id then continueLoop
		$watch_ids[0] += 1
		if $watch_ids[0] >= UBound($watch_ids) then redim $watch_ids[$watch_ids[0] + 4]
		$watch_ids[$watch_ids[0]] = $watch_id
		$watch_paths[0] += 1
		if $watch_paths[0] >= UBound($watch_paths) then redim $watch_paths[$watch_paths[0] + 4]
		$watch_paths[$watch_paths[0]] = $parents[$p]
	next
	if $watch_ids[0] = 0 then return false
	$sentinel_file_watch_ids[$name] = $watch_ids
	$sentinel_file_watch_paths[$name] = $watch_paths
	$sentinel_file_watch_retry[$name] = 0
	return true
endfunc


; Remove one file Sentinel's shell registration and cached verification state.
;
func StopSentinelFileWatcher($name)
	if MapExists($sentinel_file_watch_ids, $name) then
		local $watch_ids = $sentinel_file_watch_ids[$name]
		if IsArray($watch_ids) then
			for $w = 1 to $watch_ids[0]
				if $watch_ids[$w] then _WinAPI_ShellChangeNotifyDeregister($watch_ids[$w])
			next
		endif
		MapRemove($sentinel_file_watch_ids, $name)
	endif
	MapRemove($sentinel_file_watch_paths, $name)
	$sentinel_file_watch_retry[$name] = 0
	MapRemove($sentinel_file_targets, $name)
	MapRemove($sentinel_file_states, $name)
	MapRemove($sentinel_file_candidates, $name)
	MapRemove($sentinel_file_candidate_timers, $name)
	$sentinel_file_poll_timers[$name] = 0
	MapRemove($sentinel_email_scans, $name)
endfunc


; Stop every file registration before the hidden message window is removed.
;
func StopAllSentinelFileWatchers()
	for $i = 1 to $sentinel_names[0]
		StopSentinelFileWatcher($sentinel_names[$i])
	next
	if $sentinel_file_message then GUIRegisterMsg($sentinel_file_message, "")
	$sentinel_file_message = 0
endfunc


; Verify file changes after they settle, then run that Sentinel's task once.
; The rate timer catches changes for which Windows sends no shell message.
;
func CheckFileSentinels()
	if $do_sentinel <> $ON then
		StopAllSentinelFileWatchers()
		return false
	endif
	local $dirty = $sentinel_file_dirty
	$sentinel_file_dirty = false
	local $names = $sentinel_names, $pass_revision = $sentinel_change_serial
	for $i = 1 to $names[0]
		local $name = $names[$i]
		if $pass_revision <> $sentinel_change_serial then
			if not InArray($sentinel_names, $name) then continueloop
		endif
		if $sentinel_kinds[$name] <> $SENTINEL_KIND_FILE or $sentinel_enabled[$name] <> $ON then
			if MapExists($sentinel_file_targets, $name) and $sentinel_file_targets[$name] <> "" then StopSentinelFileWatcher($name)
			continueloop
		endif
		if not MapExists($sentinel_file_targets, $name) or $sentinel_file_targets[$name] <> $sentinel_files[$name] then
			StopSentinelFileWatcher($name)
			$sentinel_file_targets[$name] = $sentinel_files[$name]
		endif
		local $file_list = SentinelFileList($sentinel_files[$name])
		if $file_list[0] = 0 then continueLoop
		if not MapExists($sentinel_file_watch_ids, $name) then
			StartSentinelFileWatcher($name)
		endif
		SentinelInitFileStates($name)
		local $due = $dirty or not MapExists($sentinel_file_poll_timers, $name) or not $sentinel_file_poll_timers[$name]
		if not $due then $due = TimerDiff($sentinel_file_poll_timers[$name]) >= $sentinel_rates[$name] * 1000
		if not $due then
			for $f = 1 to $file_list[0]
				local $candidate_due = 0
				if MapExists($sentinel_file_candidate_timers[$name], $file_list[$f]) then $candidate_due = $sentinel_file_candidate_timers[$name][$file_list[$f]]
				if $candidate_due then
					$due = true
					exitloop
				endif
			next
		endif
		if not $due then continueLoop
		$sentinel_file_poll_timers[$name] = TimerInit()
		local $file_markers = SentinelFileMarkers($name)
		if $configeditor_open and $current_sentinel = $name then
			for $f = 1 to $file_list[0]
				local $fresh_state = SentinelFileState($file_list[$f])
				local $stored_present = false
				if MapExists($sentinel_file_states[$name], $file_list[$f]) then $stored_present = $sentinel_file_states[$name][$file_list[$f]] <> ""
				if $stored_present <> ($fresh_state <> "") then
					SetSentinelToggleState()
					exitloop
				endif
			next
		endif
		for $f = 1 to $file_list[0]
			local $file = $file_list[$f]
			local $state = SentinelFileState($file)
			local $stored_state = $SENTINEL_FILE_UNKNOWN
			if MapExists($sentinel_file_states[$name], $file) then $stored_state = $sentinel_file_states[$name][$file]
			if $stored_state = $SENTINEL_FILE_UNKNOWN then
				$sentinel_file_states[$name][$file] = $state
				if $sentinel_email_enabled[$name] and $state <> "" then
					$sentinel_file_states[$name][$file] = ""
					$sentinel_file_candidates[$name][$file] = $state
					$sentinel_file_candidate_timers[$name][$file] = TimerInit()
				endif
				continueloop
			endif
			local $has_scan = false
			if MapExists($sentinel_email_scans, $name) then $has_scan = IsMap($sentinel_email_scans[$name][$file])
			if $has_scan and $state <> $sentinel_file_candidates[$name][$file] then
				$sentinel_email_scans[$name][$file] = ""
				$has_scan = false
			endif
			if $state = $stored_state or $state = "" then
				$sentinel_file_states[$name][$file] = $state
				$sentinel_file_candidate_timers[$name][$file] = 0
				continueloop
			endif
			if $sentinel_file_candidates[$name][$file] <> $state then
				$sentinel_file_candidates[$name][$file] = $state
				$sentinel_file_candidate_timers[$name][$file] = TimerInit()
				continueloop
			endif
			local $settle_ms = $sentinel_email_enabled[$name] ? $sentinel_rates[$name] * 1000 : $SENTINEL_FILE_SETTLE_MS
			if TimerDiff($sentinel_file_candidate_timers[$name][$file]) < $settle_ms or $doing_sentinel_stuff then continueloop
			if $sentinel_email_enabled[$name] then
				if not $has_scan then
					local $file_marker = ""
					if $f <= $file_markers[0] then $file_marker = $file_markers[$f]
					local $email_scan = StartSentinelEmailScan($file, _
						SentinelEmailScanBytes(KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "scan"), $SENTINEL_EMAIL_DEFAULT_SCAN)), _
						$file_marker, _
						KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "match"), ""))
					if not IsMap($email_scan) then continueloop
					if not MapExists($sentinel_email_scans, $name) then
						local $fresh_scans[]
						$sentinel_email_scans[$name] = $fresh_scans
					endif
					$sentinel_email_scans[$name][$file] = $email_scan
				endif
				local $email_work = $sentinel_email_scans[$name][$file], $email_result = StepSentinelEmailScan($email_work), $email_error = @error
				$sentinel_email_scans[$name][$file] = $email_work
				if $email_error then
					$sentinel_email_scans[$name][$file] = ""
					continueloop
				endif
				if $email_result = -1 then continueloop
				if SentinelFileState($file) <> $state then
					$sentinel_email_scans[$name][$file] = ""
					continueloop
				endif
				if $email_result = 1 and $email_work["newest"] <> "" then
					if not SentinelSaveFileMarker($name, $f, $email_work["newest"]) then continueloop
					$file_markers = SentinelFileMarkers($name)
				endif
				$sentinel_email_scans[$name][$file] = ""
				if $email_result <> 1 or not $email_work["matched"] then
					$sentinel_file_states[$name][$file] = $state
					$sentinel_file_candidate_timers[$name][$file] = 0
					continueloop
				endif
			endif
			$sentinel_file_states[$name][$file] = $state
			$sentinel_file_candidate_timers[$name][$file] = 0
			local $task = StringReplace(EffectiveSentinelFileTask($name), "@WatchedFileName", BaseName($file), 0, 0)
			$task = StringReplace($task, "@WatchedFile", $file, 0, 0)
			if $task <> "" then
				$doing_sentinel_stuff = true
				local $previous_trigger = $current_trigger
				$current_trigger = $name
				local $revision = MapExists($sentinel_revisions, $name) ? $sentinel_revisions[$name] : 0
				DoAction($task)
				$current_trigger = $previous_trigger
				$doing_sentinel_stuff = false
				if not InArray($sentinel_names, $name) then exitloop
				if $revision <> (MapExists($sentinel_revisions, $name) ? $sentinel_revisions[$name] : 0) then exitloop
			endif
			$sentinel_file_states[$name][$file] = SentinelFileState($file)
		next
	next
	return true
endfunc




; RunSentinelCheck($name)
;
; Run one Sentinel's scan. Failures are handled inside CheckSentinelFolder()
; per file type group, with one must-dismiss fix dialog per error condition.
; Other groups, other Sentinels and KeyBind itself keep running.
;
func RunSentinelCheck($name)

	if $doing_sentinel_stuff then return false

	local $sentinel_check = CheckSentinelFolder($name)
	debug("CHECKING Sentinel Folder (" & $name & "): =>" & $sentinel_check & "<=", @ScriptLineNumber, 5)

	return $sentinel_check
endfunc




; Watching folders?
; Let's see if there's anything to do, and if so, do it.
;
func CheckSentinelFolder($name)

	debug("CheckSentinelFolder(" & $name & ")   --------------------------------------->", @ScriptLineNumber, 3)

	if not MapExists($sentinel_type_tasks, $name) then GetSentinelTasks($name)
	if not FileExists($sentinel_folders[$name]) then return false
	local $revision = MapExists($sentinel_revisions, $name) ? $sentinel_revisions[$name] : 0

	; The folder may have come back on its own (reconnected drive and the
	; like). Wake the Sentinel if that was the only thing preventing it working.
	GotNewSentinelFolder($name)

	debug("Sentinel Folder Exists!", @ScriptLineNumber, 5)
	debug("$sentinel_folders: =>" & $sentinel_folders[$name] & "<=", @ScriptLineNumber, 5)
	debug("$sentinel_masks: =>" & $sentinel_masks[$name] & "<=", @ScriptLineNumber, 5)

	$doing_sentinel_stuff = true
	$sentinel_target_dir = ""

	; Grab a list of all files in this directory.
	local $file_list = RecurseDir($sentinel_folders[$name], $sentinel_masks[$name], true)

	debug("$file_list: =>" & $file_list & "<=", @ScriptLineNumber, 5)

	; We got files.
	if IsArray($file_list) and $file_list[0] then
		debug("CheckSentinelFolder( GOT FILES! )", @ScriptLineNumber, 3)
		local $this_file, $this_command, $my_ext, $my_task, $my_command

		; For each of the files in dir.
		;
		for $i = 1 to $file_list[0]
			$previous_sentinel_task = ""
			$my_ext = GetExtension($file_list[$i])
			local $ignore_list = $sentinel_ignores[$name]
			if InArray($ignore_list, $my_ext) then continueloop

			local $fail_group = SentinelGroupForExt($name, $my_ext)

			; A paused group stays paused.
			; Only an explicit fix lifts the pause, never a scan.
			if SentinelGroupDisabled($name, $fail_group) then continueloop

			$my_task = ""

			if MapExists($sentinel_type_tasks[$name], $my_ext) then
				$my_task = $sentinel_type_tasks[$name][$my_ext]
			elseif MapExists($sentinel_type_tasks[$name], $sentinel_masks[$name]) then
				$my_task = $sentinel_type_tasks[$name][$sentinel_masks[$name]] ; may be "ignore"
			endif

			debug("$my_task: =>" & $my_task & "<=", @ScriptLineNumber, 5)

			; Multiple commands.
			;
			; StringSplit() finding no delimiter returns an array with 2 elements - count(1) and original string, so it
			; is safe to use where there may or may not be a delimiter (comma). Then we joyfully work with the array.

			; Convert $my_task to an array of commands.
			local $my_commands = StringSplit(StringReplace($my_task, "****", "**"), "**", $STR_ENTIRESPLIT)
			debugPrintArray($my_commands, "$my_commands:", @ScriptLineNumber, 3)

			; A missing MoveTo() is an action-time failure, not a creation
			; error: log it and move on. The third FAILED attempt for
			; the same file disables only this file type group and raises
			; its own fix dialog. A leading ignore is a deliberate skip
			; instead, so it clears any strikes and moves on unlogged, and
			; a default Ignore() task never pauses its group.
			local $got_moveto = false

			if $my_task <> "" then
				for $test = 1 to $my_commands[0]
					if StringLeft($my_commands[$test], 6) = "MoveTo" then $got_moveto = true
				next
			endif

			if not $got_moveto then
				if StringLeft($my_commands[1], 6) = "ignore" then
					ClearSentinelFailure($name, $fail_group, $file_list[$i])
					continueloop
				endif
				RecordSentinelFailure($name, $fail_group, $file_list[$i], $SENTINEL_FAIL_NO_MOVETO, $my_ext)
				continueloop
			endif

			; Perform each command in turn (there may only be one command).
			; A failure records one FAILED attempt for this file. The third
			; FAILED attempt disables only this file type group. Anything
			; else keeps running.
			;
			local $orig_file = $file_list[$i]
			local $skip_file = false

			for $k = 1 to $my_commands[0]
				$this_file = $file_list[$i]

				; Replace any user tokens.
				$this_command = DeTokenizeString($my_commands[$k])
				$this_command = StringReplace($this_command, "@DroppedItemName", BaseName($this_file), 0, 0)
				$this_command = StringReplace($this_command, "@DroppedItem", $this_file, 0, 0)
				debug("$this_command: =>" & $this_command & "<=", @ScriptLineNumber, 5)

				; This type may be ignored.
				if StringLeft($this_command, 6) = "ignore" then
					ClearSentinelFailure($name, $fail_group, $orig_file)
					$skip_file = true
					exitloop ; move immediately to next file.
				endif

				; Separate out command type.	>> 		Rename(@Random|15)	=>	"Rename"
				$my_command = GetCommandType($this_command)
				debug("$my_command: =>" & $my_command & "<=", @ScriptLineNumber, 5)

				; Perform a REGULAR command.
				;
				; There are, in effect, two Rename() commands. This ensures we get the right one.
				if InArray($all_commands, $my_command) and not InArray($sentinel_commands, $my_command) then
					debug("Performing REGULAR command (" & $this_command & ") on Sentinel Item: =>" & $this_file & "<=", @ScriptLineNumber, 5)
					local $previous_trigger = $current_trigger
					$current_trigger = $name
					local $ret = DoAction($this_command)
					$current_trigger = $previous_trigger
					local $da_err = @Error
					local $da_ext = @Extended
					if not InArray($sentinel_names, $name) or $revision <> (MapExists($sentinel_revisions, $name) ? $sentinel_revisions[$name] : 0) then
						$doing_sentinel_stuff = false
						return true
					endif
					debug("DoAction(CheckSentinelFolder()) returned: =>" & $ret & "<=", @ScriptLineNumber, 3)
					if $da_err then debug("@Error: =>" & $da_err & "<=", @ScriptLineNumber, 1)
					if $da_ext then debug("@Extended: =>" & $da_ext & "<=", @ScriptLineNumber, 5)

					if $da_err then
						RecordSentinelFailure($name, $fail_group, $orig_file, $SENTINEL_FAIL_COMMAND, $this_command)
						$skip_file = true
						exitloop
					endif

				; Perform a Sentinel command.
				;
				else
					; DoSentinelAction() returns the *new* path. Crucially, we update $file_list[$i]
					; with this updated path, in case we have more commands to perform on this same file.

					$file_list[$i] = DoSentinelAction($this_file, $this_command)
					local $extended = @Extended
					debug("DoSentinelAction() returned: =>" & $this_file & " @Extended =>" & $extended & "<=", @ScriptLineNumber, 3)

					; We may need this, next time around.
					$previous_sentinel_task = $this_command

					; There was a serious error moving/renaming the file.
					; Record it and move on to the next file. Never abort
					; the whole scan.
					if $file_list[$i] == -9 then
						debug("@error: CheckSentinelFolder() SERIOUS ERROR =>" & $extended & "<= moving/renaming =>" & $orig_file & "<=", @ScriptLineNumber, 1)
						local $fail_reason = $SENTINEL_FAIL_MOVE
						switch $extended
							case $SENTINEL_ERROR_COLLISION
								$fail_reason = $SENTINEL_FAIL_COLLISION
							case $SENTINEL_ERROR_RENAME
								$fail_reason = $SENTINEL_FAIL_RENAME
							case $SENTINEL_ERROR_DEST_MISSING
								$fail_reason = $SENTINEL_FAIL_DEST_MISSING
							case $SENTINEL_ERROR_ACCESS
								$fail_reason = $SENTINEL_FAIL_ACCESS
							case $SENTINEL_ERROR_GONE
								$fail_reason = $SENTINEL_FAIL_GONE
						endswitch
						$sentinel_fail_targets[$name & "|" & $fail_group] = $sentinel_last_target
						RecordSentinelFailure($name, $fail_group, $orig_file, $fail_reason, $this_command)
						$skip_file = true
						exitloop
					endif
				endif
			next

			if $skip_file then continueloop
			ClearSentinelFailure($name, $fail_group, $orig_file)
			if $file_list[$i] <> $orig_file then ClearSentinelFailure($name, $fail_group, $file_list[$i])
		next
	endif

	; Only NOW do we reset this flag.
	$doing_sentinel_stuff = false

	return true
endfunc




; Key for one file's FAILED attempts within a Sentinel file type group.
;
func SentinelFailKey($name, $group, $file)
	return $name & "|" & $group & "|" & StringLower($file)
endfunc




; Which file type group handles this extension. Falls back to All.
;
func SentinelGroupForExt($name, $ext)
	if MapExists($sentinel_ext_groups, $name) and MapExists($sentinel_ext_groups[$name], $ext) then return $sentinel_ext_groups[$name][$ext]
	if MapExists($sentinel_ext_groups, $name) and MapExists($sentinel_ext_groups[$name], $sentinel_masks[$name]) then return $sentinel_ext_groups[$name][$sentinel_masks[$name]]
	return $DEFAULT_SENTINEL_TYPE
endfunc




; True when this Sentinel has any pending FAILED files.
;
func SentinelHasFailures($name)
	local $prefix = StringLower($name & "|")
	local $fail_keys = MapKeys($sentinel_fail_counts)
	for $fail_key in $fail_keys
		if StringLeft(StringLower($fail_key), StringLen($prefix)) = $prefix then return true
	next
	return false
endfunc


; True once after a group is repaired and re-enabled, so the fixed
; task runs on the next pump without waiting for a folder change.
;
func SentinelNeedsRescan($name)
	if not MapExists($sentinel_rescan, $name) or not $sentinel_rescan[$name] then return false
	$sentinel_rescan[$name] = false
	return true
endfunc




; True when this Sentinel file type group tripped its error condition and
; waits for the user to fix it. Other groups are unaffected.
;
func SentinelGroupDisabled($name, $group)
	return MapExists($sentinel_disabled_groups, $name & "|" & $group)
endfunc




; Record one FAILED attempt for this file. Success clears the entry, so
; only the same file failing three times disables its file type group.
; Returns true when this call disabled the group. Each error condition
; raises exactly one must-dismiss fix dialog.
;
func RecordSentinelFailure($name, $group, $file, $reason, $detail)
	local $group_key = $name & "|" & $group
	if SentinelGroupDisabled($name, $group) then return true
	local $fail_key = SentinelFailKey($name, $group, $file)
	local $fail_count = 1
	if MapExists($sentinel_fail_counts, $fail_key) then $fail_count = $sentinel_fail_counts[$fail_key] + 1
	$sentinel_fail_counts[$fail_key] = $fail_count
	debug("Sentinel FAILED attempt " & $fail_count & " for =>" & $fail_key & "<=", @ScriptLineNumber, 1)

	if $fail_count < $SENTINEL_FAIL_MAX then return false

	$sentinel_disabled_groups[$group_key] = true
	PersistSentinelPause($name, $group, $reason, $detail, $file)
	if $configeditor_open and $current_sentinel = $name then SetSentinelToggleState()
	if $configeditor_open and $current_sentinel = $name then RefreshSentinelPauseUI()
	ShowSentinelFixBox($name, $group, $reason, $detail, $file)
	return true
endfunc




; Forget one file's FAILED attempts, after it succeeds.
;
func ClearSentinelFailure($name, $group, $file)
	local $fail_key = SentinelFailKey($name, $group, $file)
	if MapExists($sentinel_fail_counts, $fail_key) then MapRemove($sentinel_fail_counts, $fail_key)
endfunc




; Forget every FAILED file entry for one Sentinel file type group.
;
func ClearSentinelGroupFailures($name, $group)
	local $prefix = StringLower($name & "|" & $group & "|")
	local $fail_keys = MapKeys($sentinel_fail_counts)
	for $fail_key in $fail_keys
		if StringLeft(StringLower($fail_key), StringLen($prefix)) = $prefix then MapRemove($sentinel_fail_counts, $fail_key)
	next
endfunc



; Save one paused Sentinel file type group to the ini, so the pause survives
; reload. The group stays paused until it is explicitly fixed. The saved
; reason, detail, file and target rebuild the fix dialog on demand.
;
func PersistSentinelPause($name, $group, $reason, $detail, $file)
	local $group_key = $name & "|" & $group
	local $target = ""
	if MapExists($sentinel_fail_targets, $group_key) then $target = $sentinel_fail_targets[$group_key]
	IniWrite($ini_path, $SENTINELS_SECTION, SentinelKey($name, "pause_" & $group), "1")
	IniWrite($ini_path, $SENTINELS_SECTION, SentinelKey($name, "pause_reason_" & $group), $reason)
	IniWrite($ini_path, $SENTINELS_SECTION, SentinelKey($name, "pause_detail_" & $group), $detail)
	IniWrite($ini_path, $SENTINELS_SECTION, SentinelKey($name, "pause_file_" & $group), $file)
	IniWrite($ini_path, $SENTINELS_SECTION, SentinelKey($name, "pause_target_" & $group), $target)
	return true
endfunc



; Forget one paused Sentinel file type group's saved state.
;
func ClearSentinelPause($name, $group)
	IniDelete($ini_path, $SENTINELS_SECTION, SentinelKey($name, "pause_" & $group))
	IniDelete($ini_path, $SENTINELS_SECTION, SentinelKey($name, "pause_reason_" & $group))
	IniDelete($ini_path, $SENTINELS_SECTION, SentinelKey($name, "pause_detail_" & $group))
	IniDelete($ini_path, $SENTINELS_SECTION, SentinelKey($name, "pause_file_" & $group))
	IniDelete($ini_path, $SENTINELS_SECTION, SentinelKey($name, "pause_target_" & $group))
	return true
endfunc


; Forget every paused file type group for one Sentinel, e.g. after its
; default task is saved. New commands deserve fresh chances.
;
func ClearSentinelPauses($name)
	local $section = KeyBindIniReadSection($ini_path, $SENTINELS_SECTION)
	if not IsArray($section) then return false
	local $prefix = StringLower(SentinelKey($name, "pause_"))
	for $i = 1 to $section[0][0]
		local $key_lower = StringLower($section[$i][0])
		if StringLeft($key_lower, StringLen($prefix)) <> $prefix then continueloop
		local $rest_lower = StringTrimLeft($key_lower, StringLen($prefix))
		if $rest_lower = "" or StringLeft($rest_lower, 7) = "reason_" or StringLeft($rest_lower, 7) = "detail_" or _
				StringLeft($rest_lower, 5) = "file_" or StringLeft($rest_lower, 7) = "target_" then continueloop
		if KeyBindIniRead($ini_path, $SENTINELS_SECTION, $section[$i][0], "") <> "1" then continueloop
		ClearSentinelPause($name, StringTrimLeft($section[$i][0], StringLen($prefix)))
	next
	return true
endfunc



; Bring back every paused Sentinel file type group saved in the ini.
; Runs once at startup, after the prefs load. The flag alone decides:
; a paused group stays paused until it is explicitly fixed.
;
func RestoreSentinelPauses()
	local $section = KeyBindIniReadSection($ini_path, $SENTINELS_SECTION)
	if not IsArray($section) then return false
	for $i = 1 to $section[0][0]
		local $key_lower = StringLower($section[$i][0])
		if StringLeft($key_lower, 9) <> "sentinel_" then continueloop
		local $pause_at = StringInStr($key_lower, "_pause_", 0, 1)
		if $pause_at < 10 then continueloop
		local $rest_lower = StringTrimLeft($key_lower, $pause_at + 6)
		if $rest_lower = "" or StringLeft($rest_lower, 7) = "reason_" or StringLeft($rest_lower, 7) = "detail_" or _
				StringLeft($rest_lower, 5) = "file_" or StringLeft($rest_lower, 7) = "target_" then continueloop
		if KeyBindIniRead($ini_path, $SENTINELS_SECTION, $section[$i][0], "") <> "1" then continueloop
		local $name = StringTrimLeft(StringLeft($section[$i][0], $pause_at - 1), 9)
		local $group = StringTrimLeft($section[$i][0], $pause_at + 6)
		if $name = "" then continueloop
		local $group_key = $name & "|" & $group
		$sentinel_disabled_groups[$group_key] = true
		local $target = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "pause_target_" & $group), "")
		if $target <> "" then $sentinel_fail_targets[$group_key] = $target
		debug("Sentinel pause restored for =>" & $group_key & "<=", @ScriptLineNumber, 2)
	next
	return true
endfunc



; Which ini task key contains this file type group's commands.
;
func SentinelGroupTaskKey($group)
	if $group = $DEFAULT_SENTINEL_TYPE then return "task"
	return "task_" & $group
endfunc



; Re-enable one Sentinel file type group after a fix.
; Clears its FAILED files, closes its dialog and picks the repaired task up.
;
func ReenableSentinelGroup($name, $group)
	local $group_key = $name & "|" & $group
	if MapExists($sentinel_disabled_groups, $group_key) then MapRemove($sentinel_disabled_groups, $group_key)
	ClearSentinelGroupFailures($name, $group)
	ClearSentinelPause($name, $group)
	; The ini changed under us, so reload the Sentinel's own settings first.
	; Without this, GetSentinelTasks() rebuilds from the stale in-memory
	; default task and the just-saved fix never takes effect.
	LoadSentinel($name)
	GetSentinelTasks($name)
	; The repaired task must run now, not on the next folder change.
	$sentinel_rescan[$name] = true
	if MapExists($sentinel_fail_targets, $group_key) then MapRemove($sentinel_fail_targets, $group_key)
	if $configeditor_open and $current_sentinel = $name then SetSentinelToggleState()
	if $configeditor_open and $current_sentinel = $name then RefreshSentinelPauseUI()
	if $configeditor_open and $current_sentinel = $name then RefreshSentinelTaskInputs($name, $group)
endfunc



; Reopen one paused group's fix dialog from the Sentinels tab. It is the
; same dialog the failures raised, with the same fix and the same flow,
; rebuilt from the saved pause, so a pause also reopens after a reload.
;
func ReopenSentinelFixBox($name, $group)
	if KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "pause_" & $group), "") <> "1" then
		DisplayTooltipMessage("There is no paused task here any more.", 3000, $TIP_TITLE)
		return false
	endif
	local $reason = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "pause_reason_" & $group), $SENTINEL_FAIL_MOVE)
	local $detail = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "pause_detail_" & $group), "")
	local $file = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "pause_file_" & $group), "")
	return ShowSentinelFixBox($name, $group, $reason, $detail, $file)
endfunc



; Show one fix dialog per error condition.
; KeyBind waits for the choice before carrying on.
;
func ShowSentinelFixBox($name, $group, $reason, $detail, $file)

	local $group_key = $name & "|" & $group
	local $title = "KeyBind Sentinel"
	local $fix_label = "Fix"
	local $message = ""
	local $base_name = BaseName($file)
	local $target = ""

	if MapExists($sentinel_fail_targets, $group_key) then $target = $sentinel_fail_targets[$group_key]
	if $target = "" then $target = $detail

	local $pre_title = "KeyBind Sentinel Error: "
	switch $reason
		case $SENTINEL_FAIL_NO_MOVETO
			$title = $pre_title & "no destination"
			$message = "KeyBind lacks a MoveTo() command to process " & $base_name & "."
			$fix_label = "Choose destination"

		case $SENTINEL_FAIL_COLLISION
			$title = $pre_title & "file exists"
			$message = $NO_MOVE_MSG & $base_name & ", a file with than name already exists in the destination." & "\n" & "\n" & _
				$target
			$fix_label = "Make name unique"

		case $SENTINEL_FAIL_RENAME
			$title = $pre_title & "names taken"
			$message = $NO_MOVE_MSG & $base_name & ", every fresh name was taken." & "\n" & "\n" & $target
			$fix_label = "Choose new destination"

		case $SENTINEL_FAIL_COMMAND
			$title = $pre_title & "step failed"
			$message = "KeyBind couldn't run this step for " & $base_name & "."
			$fix_label = "Try again"

		case $SENTINEL_FAIL_DEST_MISSING
			$title = $pre_title & "folder missing"
			$message = $NO_MOVE_MSG & $base_name & ", its destination folder is missing." & "\n" & "\n" & $target
			$fix_label = "Choose new destination"

		case $SENTINEL_FAIL_ACCESS
			$title = $pre_title & "access denied"
			$message = $NO_MOVE_MSG & $base_name & ", access was denied." & "\n" & "\n" & $target
			$fix_label = "Choose new destination"

		case $SENTINEL_FAIL_GONE
			$title = $pre_title & "File gone"
			$message = $NO_MOVE_MSG & $base_name & ", it disappeared first."
			$fix_label = "Carry on"

		case else
			$title = $pre_title & "Moving file"
			$message = $NO_MOVE_MSG & $base_name & " for some unknown reason." & "\n" & "\n" & $target
			$fix_label = "Choose new destination"
	endswitch

	$message = StringReplace($message, "\n", @CRLF)

	; Name the Sentinel and file type group, so a fix lands on the right one.
	$title &= " (" & $name & ": " & $group & ")"
	$message &= @CRLF & @CRLF & "Sentinel: " & $name & ", file type: " & $group & "."

	local $pause_label = "Pause Sentinel for " & $group
	local $choices[3] = [2, $fix_label, $pause_label]
	local $choice = UserDialog($title, $message, $choices, default, default, 0, true, false, true, $HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, _
					$HOOK_FAIL_MSG, $ini_path, $my_name, true, true, "shell32.dll", -220, IsHWnd($GUI_configeditor) ? $GUI_configeditor : 0, 2)
	if $choice <> 1 then return false

	if RepairSentinelGroup($name, $group, $reason, 0) then
		ReenableSentinelGroup($name, $group)
		RunSentinelCheck($name)
	endif

	return true
endfunc




; Repair one Sentinel file type group.
; Returns true when the group is ready to run again.
;
func RepairSentinelGroup($name, $group, $reason, $parent=0)
	debug("RepairSentinelGroup(" & $name & " / " & $group & " / " & $reason & ")", @ScriptLineNumber, 1)
	local $task_key = SentinelGroupTaskKey($group)
	local $old_task = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, $task_key), "")

	if $reason = $SENTINEL_FAIL_COLLISION and $old_task <> "" and not StringInStr($old_task, "Rename(") then
		if IniWrite($ini_path, $SENTINELS_SECTION, SentinelKey($name, $task_key), "Rename(@Random|12)**" & $old_task) then return true
		return false
	endif

	if $reason = $SENTINEL_FAIL_COMMAND or $reason = $SENTINEL_FAIL_RENAME or $reason = $SENTINEL_FAIL_GONE then return true

	local $picked = FileSelectFolder("Choose a folder for the '" & $name & "' Sentinel (" & $group & ")..", "", _
											BitOR($FSF_CREATEBUTTON, $FSF_NEWDIALOG, $FSF_EDITCONTROL), "", $parent)
	debug("Sentinel fix picked: =>" & $picked & "<=", @ScriptLineNumber, 1)
	if $picked = "" or not FileExists($picked) then return false

	if $reason = $SENTINEL_FAIL_NO_MOVETO then
		local $new_task = $old_task
		; A destination already on record can never be missing. Do not duplicate!
		if StringInStr($new_task, "MoveTo(") then return true
		; A lone Ignore() skips every file, so anything appended behind
		; it would never run. Swap it for the new destination.
		if $new_task = "" or $new_task = "Ignore()" then
			$new_task = "MoveTo(" & TokenizeString($picked) & ")"
		else
			; etc.
			if StringLeft($new_task, 10) = "Ignore()**" then $new_task = StringTrimLeft($new_task, 10)
			$new_task &= "**MoveTo(" & TokenizeString($picked) & ")"
		endif
		if $group = $DEFAULT_SENTINEL_TYPE then
			if not IniWrite($ini_path, $SENTINELS_SECTION, SentinelKey($name, "task"), $new_task) then return false
			; New default task: fresh chance for every group to heal.
			ClearSentinelPauses($name)
			return true
		endif
		if IniWrite($ini_path, $SENTINELS_SECTION, SentinelKey($name, $task_key), $new_task) then return true
		return false
	endif

	if $old_task <> "" then
		local $moveto_match = StringRegExp($old_task, "(?i)MoveTo\(.*?\)", $STR_REGEXPARRAYMATCH)
		if IsArray($moveto_match) then
			; StringRegExpReplace() eats backslashes in its replacement, C:\TEMP becomes C:TEMP, so swap the literal text instead..
			local $fixed_task = StringReplace($old_task, $moveto_match[0], "MoveTo(" & TokenizeString($picked) & ")")
			if IniWrite($ini_path, $SENTINELS_SECTION, SentinelKey($name, $task_key), $fixed_task) then return true
			return false
		endif
	endif

	return true
endfunc




; DoSentinelAction()
;
; Each Sentinel command comes through here for processing.
;
; Perform the Sentinel action, whatever it is.
; Returns the updated file path, as it has probably changed.
;
;	$file = C:\full\Path\To\File.ext
;	$command = Rename(@Random|15)
;
; Sentinel Actions:
;
; Ignore(), MoveTo(), OpenTargetDir(), OpenWith(), Rename().
;
func DoSentinelAction(byref $file, byref $command)

	debug("DoSentinelAction()   ------------------------------------------>", @ScriptLineNumber, 3)

	local $new_name
	local $new_command = $command
	local $params
	local $this_action

	PrepareCommandLine($new_command, $this_action, $params);				Rename(@Random|15),,

	debug("this_action: =>" & $this_action & "<=", @ScriptLineNumber, 2);	rename
	debug("new_command: =>" & $new_command & "<=", @ScriptLineNumber, 2);	@Random
	debug("params: =>" & $params & "<=", @ScriptLineNumber, 2)			;	15

	local $do_move_action = false

	switch $this_action
		case "OpenTargetDir"
			if $sentinel_target_dir then OpenSomething($sentinel_target_dir)
			return $file ; file name has not changed, return original $file

		case "OpenWith"
			if StringLower($new_command) = "default" then
				ShellExecute($file)
				return $file
			endif
			Run('"' & DeTokenizeString($new_command) & '" "' & $file & '"')
			return $file

		case "Rename"
			$do_move_action = $this_action
			$new_name = ""

			switch StringLower($new_command)
				case "@Sequence"
					$new_name = MakeSequenceName($file, $params)	; full path returned (for FileMove())

				case "@Random"
					$new_name = MakeRandomName($file, $params)		; ditto for all these functions .

				case "@StampDate"
					$new_name = MakeTimeStampName($file, 2)

				case "@StampTime"
					$new_name = MakeTimeStampName($file, 3)

				case "@Stamp"
					$new_name = MakeTimeStampName($file, $params)

				; May still contain @Random, @Sequence or @Stamp* params.
				; User has chosen to use "full" version of Rename().
				; They can still get @Random, @Sequence or @Stamp*, if required.
				case else
					if StringLower(StringLeft($new_command, 7)) = "@append" then
						local $append_text = MakeAppendText($file, StringTrimLeft($new_command, 7), $params)
						if $append_text = "" then return $file
						$new_name = MakeAppendName($file, $append_text)
					else
						$new_name = Rename($command, true)
					endif
			endswitch

		case "MoveTo"
			$do_move_action = $this_action							; "MoveTo"
			CRT($new_command)										; path to move to
			$sentinel_target_dir = $new_command						; set this - may need next pass
			$new_name = $new_command & "\" & BaseName($file)		; full target path
	endswitch

	debug("$new_name: =>" & $new_name & "<=", @ScriptLineNumber, 2)

	if $do_move_action then
		; Just in case. the target file already exists!
		if FileExists($new_name) then
			debug("@error " & $do_move_action & "! FILE EXISTS! WTF! CALL GUINNESS! " & $file & " to: =>" & $new_name & "<=", @ScriptLineNumber, 1)
			$new_name = MADUNE($this_action, $file, $new_command, $params)
			local $madune_code = @Extended
			$sentinel_last_target = ""

			if $new_name = -9 then
				debug("MADUNE() failed with code =>" & $madune_code & "<= for =>" & $file & "<=", @ScriptLineNumber, 1)
				return SetError($madune_code, $madune_code, -9)
			endif
		endif

		; Theoretically, we have a unique target path to work with. Let's move/rename the file.
		debug("$new_name: =>" & $new_name & "<=", @ScriptLineNumber, 2)
		debug("MOVE ACTION:: " & $do_move_action & " '" & $file & "' to: =>" & $new_name & "<=", @ScriptLineNumber, 4)

		if FileMove($file, $new_name) == 1 then
			return $new_name
		else
			debug("@error: Moving File =>" & $file & "<= to =>" & $new_name & "<=", @ScriptLineNumber, 1)
			$sentinel_last_target = $new_name
			local $move_code = ClassifySentinelMoveFailure($file, $new_name)
			return SetError($move_code, $move_code, -9)
		endif
	endif
endfunc




; Work out exactly why a file move failed, so the dialog can say so
; in three words. Returns a $SENTINEL_ERROR_* code.
;
func ClassifySentinelMoveFailure($file, $new_name)
	if FileExists($new_name) then return $SENTINEL_ERROR_COLLISION
	if not FileExists($file) then return $SENTINEL_ERROR_GONE
	if not FileExists(GetParent($new_name)) then return $SENTINEL_ERROR_DEST_MISSING
	if not SentinelDirWritable(GetParent($new_name)) then return $SENTINEL_ERROR_ACCESS
	return $SENTINEL_ERROR_MOVE
endfunc




; True when KeyBind can create files in this folder.
; Probes with a uniquely named temporary file rather than guessing
; from attributes, so existing files are never touched.
;
func SentinelDirWritable($dir)
	return TestFileWrite($dir & "\KeyBind_write_test_" & @AutoItPID & ".tmp")
endfunc




; Open one, several, or all Sentinel folders. Blank or "all" opens them
; all; anything else must name real Sentinels. Only the exact word "all"
; means all.
;
;	OpenSentinelFolder()
;	OpenSentinelFolder(Inbox)
;	OpenSentinelFolder(Inbox|Downloads)
;	OpenSentinelFolder(all)
;
func OpenSentinelFolder(byref $command)

	debug("", @ScriptLineNumber, 3)
	debug("OpenSentinelFolder()", @ScriptLineNumber, 3)

	local $inner = $command
	TrimCommandLine($inner, true)

	local $bits = StringSplit($inner, "|")
	local $names[1] = [0]
	local $want_all = false

	for $i = 1 to $bits[0]
		if $bits[$i] = "" then continueLoop
		if StringLower($bits[$i]) = "all" then
			$want_all = true
			exitloop
		endif
		local $candidate = CleanSentinelName($bits[$i])
		if $candidate = "" then continueLoop
		ArrayAdd($names, $candidate, true)
	next

	GetSentinelNames()

	if $want_all or $names[0] = 0 then
		for $i = 1 to $sentinel_names[0]
			ArrayAdd($names, $sentinel_names[$i], true)
		next
	else
		for $i = 1 to $names[0]
			if not InArray($sentinel_names, $names[$i]) then
				UserDialog($my_name, "There is no Sentinel called ''" & $names[$i] & "''.", $USER_DIALOG_OK)
				return SetError(2, 0, false)
			endif
		next
	endif

	return OpenSentinelFolders($names)
endfunc




; Open each Sentinel's folder once. For a file Sentinel, open the file's
; parent folder. Missing folders share one notice at the end.
;
func OpenSentinelFolders($names)

	debug("", @ScriptLineNumber, 3)
	debug("OpenSentinelFolders()", @ScriptLineNumber, 3)

	local $opened = 0
	local $seen = ""
	local $skipped = ""

	for $i = 1 to $names[0]
		local $targets[1] = [0]
		if $sentinel_kinds[$names[$i]] = $SENTINEL_KIND_FILE then
			local $open_files = SentinelFileList($sentinel_files[$names[$i]])
			for $o = 1 to $open_files[0]
				$targets[0] += 1
				if $targets[0] >= UBound($targets) then redim $targets[$targets[0] + 4]
				$targets[$targets[0]] = GetParent($open_files[$o])
			next
		elseif $sentinel_folders[$names[$i]] <> "" then
			$targets[0] = 1
			redim $targets[2]
			$targets[1] = $sentinel_folders[$names[$i]]
		endif
		local $any_open = false
		for $t = 1 to $targets[0]
			local $folder = $targets[$t]
			if $folder = "" or not IsDir($folder) then continueLoop
			if StringInStr(@LF & $seen & @LF, @LF & StringLower($folder) & @LF) then continueLoop
			$seen &= StringLower($folder) & @LF
			ShellExecute($folder)
			if not @error then $opened += 1
			$any_open = true
		next
		if not $any_open then
			if $skipped then $skipped &= ", "
			$skipped &= $names[$i]
		endif
	next

	if $skipped then UserDialog($my_name, "No folder to open for: " & $skipped & ".", $USER_DIALOG_OK)
	if $opened then return true
	return false
endfunc




; Open the currently selected Sentinel's folder, from the tab button menu.
;
func MenuOpenSentinelFolder()

	debug("", @ScriptLineNumber, 3)
	debug("MenuOpenSentinelFolder()", @ScriptLineNumber, 3)

	if $sentinel_names[0] = 0 then return false

	local $names[2] = [1, $current_sentinel]
	OpenSentinelFolders($names)
endfunc




; Choose a target matching the current Sentinel kind.
; A valid choice switches that Sentinel on immediately.
;
func ChooseSentinelFolder()

	debug("", @ScriptLineNumber, 3)
	debug("ChooseSentinelFolder()", @ScriptLineNumber, 3)

	if $sentinel_names[0] = 0 or $current_sentinel = "" then return false
	if $sentinel_kinds[$current_sentinel] = $SENTINEL_KIND_FILE then
		local $first_parent = ""
		local $current_files = SentinelFileList($sentinel_files[$current_sentinel])
		if $current_files[0] > 0 then $first_parent = GetParent($current_files[1])
		local $picked_file = FileOpenDialog("Choose a file for this Sentinel..", $first_parent, "All files (*)", $FD_FILEMUSTEXIST, "", _
			$configeditor_open ? $GUI_configeditor : 0)
		if not SentinelPathValid($picked_file, $SENTINEL_KIND_FILE) then return false
		local $file_changes[]
		$file_changes[SentinelKey($current_sentinel, "file")] = TokenizeString($picked_file)
		if $picked_file <> $sentinel_files[$current_sentinel] then $file_changes[SentinelKey($current_sentinel, "email_marker")] = ""
		if not SaveIniSectionChanges($SENTINELS_SECTION, $file_changes) then return false
		$sentinel_files[$current_sentinel] = DeTokenizeString(FixPathSlashes($picked_file))
		if $configeditor_open then GUICtrlSetData($input_sentinel_folder, TokenizeString($picked_file))
		EnableSentinelNow($current_sentinel)
		return true
	endif

	local $hwnd = 0

	if $configeditor_open then
		$hwnd = $GUI_configeditor
	endif

	local $dialog_flags = BitOR($FSF_CREATEBUTTON, $FSF_NEWDIALOG, $FSF_EDITCONTROL)
	local $new_sentinel_dir = FileSelectFolder("Choose a new Sentinel Folder..", "", $dialog_flags, $sentinel_folders[$current_sentinel], $hwnd)

	if $new_sentinel_dir and FileExists($new_sentinel_dir) then
		$sentinel_folders[$current_sentinel] = $new_sentinel_dir
		IniWrite($ini_path, $SENTINELS_SECTION, SentinelKey($current_sentinel, "folder"), TokenizeString($sentinel_folders[$current_sentinel]))
		EnableSentinelNow($current_sentinel)

		if $configeditor_open then
			; This will activate GotNewSentinelFolder().
			GUICtrlSetData($input_sentinel_folder, TokenizeString($sentinel_folders[$current_sentinel]))
		endif
	endif
endfunc




; Switch one Sentinel on right now, in memory, in the ini and on screen.
; Refuses silently when another active Sentinel already watches its
; folder, or when no Sentinels exist: this runs from folder picks and
; typing, where no dialog is wanted. Only the explicit enable switch
; warns. Returns true when on.
;
func EnableSentinelNow($name)
	if $sentinel_names[0] = 0 then return false
	local $owner = ""
	if $sentinel_kinds[$name] = $SENTINEL_KIND_FOLDER then $owner = SentinelFolderOwner($sentinel_folders[$name], $name, true)
	if $owner <> "" then
		$sentinel_enabled[$name] = $OFF
		IniWriteCheckBoxValue($ini_path, $SENTINELS_SECTION, SentinelEnabledKey($name), $OFF)
		if $configeditor_open and $current_sentinel = $name then SetSentinelToggleState()
		return false
	endif
	$sentinel_enabled[$name] = $ON
	IniWriteCheckBoxValue($ini_path, $SENTINELS_SECTION, SentinelEnabledKey($name), $ON)
	if $configeditor_open and $current_sentinel = $name then SetSentinelToggleState()
	return true
endfunc




; Another drop of Artificial Intelligence.
; The persisted switch is never changed here. A missing folder simply means
; the scan skips this Sentinel until the folder is valid again.
;
func GotNewSentinelFolder($name=$current_sentinel)

	debug("", @ScriptLineNumber, 3)
	debug("GotNewSentinelFolder(" & $name & ")", @ScriptLineNumber, 3)

	if not FileExists($sentinel_folders[$name]) then
		debug("WAITING on Sentinel Folder:::", @ScriptLineNumber, 4)
	else
		debug("Sentinel Folder OK:::", @ScriptLineNumber, 4)
	endif

	if $configeditor_open and $current_sentinel = $name then SetSentinelToggleState()
endfunc





func TrayToggleSentinel()
	local $command = "Sentinels(toggle)"
	Sentinels($command)
endfunc




; Create a Sentinel immediately. Full params create silently (task is last,
; as task text may itself contain a pipe "|"); partial params open the dialog
; prefilled, with a clashing name left blank. Returns the new name.
;
;	NewSentinel(name|path|rate|ignore|groups|email|scan|match|task)
;
func NewSentinel(byref $command)

	debug("", @ScriptLineNumber, 3)
	debug("NewSentinel()", @ScriptLineNumber, 3)

	TrimCommandLine($command, true)

	local $parts = SplitTriggerControlParameters($command)
	if not IsArray($parts) then return SetError(1, 0, false)
	local $name = "", $folder = "", $rate = "", $ignore = "", $groups = "", $email = "off", $scan = $SENTINEL_EMAIL_DEFAULT_SCAN, $match = "", $task = ""
	if $parts[0] >= 1 then $name = $parts[1]
	if $parts[0] >= 2 then $folder = $parts[2]
	if $parts[0] >= 3 then $rate = $parts[3]
	if $parts[0] >= 4 then $ignore = $parts[4]
	if $parts[0] >= 5 then $groups = $parts[5]
	if $parts[0] >= 6 and $parts[6] <> "" then $email = $parts[6]
	if $parts[0] >= 7 and $parts[7] <> "" then $scan = $parts[7]
	if $parts[0] >= 8 then $match = $parts[8]
	if $parts[0] >= 9 then
		$task = $parts[9]
		for $i = 10 to $parts[0]
			$task &= "|" & $parts[$i]
		next
	endif

	local $with_groups = true
	if $groups <> "" then
		local $flag = StringLower($groups)
		$with_groups = $flag = "on" or $flag = "true" or $flag = "1" or $flag = "yes"
	endif

	if $name <> "" and $folder <> "" and $task <> "" then
		GetSentinelNames()
		if InArray($sentinel_names, CleanSentinelName($name)) then return SetError(2, 0, false)
		local $new_kind = FileExists(DeTokenizeString($folder)) and not IsDir(DeTokenizeString($folder)) ? $SENTINEL_KIND_FILE : $SENTINEL_KIND_FOLDER
		local $created = CreateNewSentinel($name, $folder, $rate, $ignore, $with_groups, $task, "", "", $new_kind, $email, $scan, $match)
		if $created and $configeditor_open then SelectSentinel($created)
		return SetError(@Error, @Extended, $created)
	endif

	local $dialog_name = $name
	if $dialog_name <> "" then
		GetSentinelNames()
		if InArray($sentinel_names, CleanSentinelName($dialog_name)) then $dialog_name = ""
	endif

	local $dialog_created = NewSentinelDialog($dialog_name, $folder, $rate, $ignore, $task, $with_groups, $SENTINEL_KIND_FOLDER, false, "", $email, $scan, $match)
	if $dialog_created and $configeditor_open then SelectSentinel($dialog_created)
	return SetError(@Error, @Extended, $dialog_created)
endfunc




; Fill the New Sentinel dialog's file-types combo.
; Groups ticked: All plus the standard set; unticked: All alone.
;
func RefreshNewSentinelTypes($combo, $with_groups, $select)
	GUICtrlSetData($combo, "")
	GUICtrlSetData($combo, $DEFAULT_SENTINEL_TYPE, $select)
	if $with_groups then
		local $names = StringSplit($STANDARD_SENTINEL_TYPES, ",")
		for $i = 1 to $names[0]
			GUICtrlSetData($combo, $names[$i], $select)
		next
	endif
endfunc







; Edit one file type's extensions inside the New Sentinel dialog, staging
; the result until OK. Returns false when nothing changed.
;
func EditDialogTypeExtensions($combo_types, byref $type_exts, $dialog)

	debug("", @ScriptLineNumber, 3)
	debug("EditDialogTypeExtensions()", @ScriptLineNumber, 3)

	local $edit_type = GUICtrlRead($combo_types)
	if $edit_type = "" then return false

	local $current_exts = ""
	if MapExists($type_exts, $edit_type) then
		$current_exts = $type_exts[$edit_type]
	elseif $edit_type = $DEFAULT_SENTINEL_TYPE then
		$current_exts = $sentinel_default_mask
	else
		local $standard = StandardSentinelGroups()
		if MapExists($standard, $edit_type) then $current_exts = $standard[$edit_type]
	endif
	CBT($current_exts)

	local $new_exts = CorzFancyInputBox("Enter Some File Extensions", _
		"Enter the extensions of files to group in ''" & $edit_type & "'':" & $MSG_LF & _
		"NOTE: Separate multiple extensions with a comma, e.g. foo,bar,fab", $current_exts, "", default, default, -1, 1, 0, $dialog)
	if @Error then return false
	debug("$new_exts: =>" & $new_exts & "<=", @ScriptLineNumber, 2)

	if not $new_exts then return SetError(1, 0, false)
	$type_exts[$edit_type] = StringReplace($new_exts, ",,", ",")
	return true
endfunc




; Paint the New Sentinel path input red when it is still invalid. Fires
; once per arming from the input's change handler; a drop disarms it
; first, so a drop in flight never flashes. Reads the dialog globals;
; does nothing once the dialog is gone or the input turned valid.
func PaintSentinelFolderRed()
	AdlibUnRegister("PaintSentinelFolderRed")
	if $dialog_folder_input = 0 or not $dialog_sentinel or not WinExists($dialog_sentinel) then return
	; Never paint while the mouse button is held (a drag is in progress), or
	; within a short grace period after release, or until the input has been
	; stable for a short period, so a drop in flight never flashes red.
	if _IsPressed("01") or ($sentinel_drag_release_time > 0 and TimerDiff($sentinel_drag_release_time) < 400) or _
		($sentinel_folder_last_change > 0 and TimerDiff($sentinel_folder_last_change) < 400) then
		AdlibRegister("PaintSentinelFolderRed", 200)
		return
	endif
	local $text = GUICtrlRead($dialog_folder_input)
	local $ok = $dialog_folder_kind = $SENTINEL_KIND_FILE ? SentinelFileListValid($text) : SentinelPathValid($text, $dialog_folder_kind)
	if not $ok then GUICtrlSetBkColor($dialog_folder_input, $warning_color)
endfunc


; The Sentinel setup dialog creates or edits a Sentinel of either kind.
; File Task links are staged until OK. New File Sentinels save the chosen
; shared Task as their individual Task for use after unlinking.
; OK requires a valid target and task; Cancel leaves settings alone.
; Returns the Sentinel name, or false.
;
func NewSentinelDialog($name, $folder, $rate, $ignore, $task, $with_groups=true, $kind=$SENTINEL_KIND_FOLDER, $editing=false, $clone_source="", _
		$email="off", $scan=$SENTINEL_EMAIL_DEFAULT_SCAN, $match="")

	debug("", @ScriptLineNumber, 3)
	debug("NewSentinelDialog()", @ScriptLineNumber, 3)

	local $previous_event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $previous_coord_mode = AutoItSetOption("GUICoordMode", 1)

	local $parent = 0
	if $configeditor_open then $parent = $GUI_configeditor

	GetSentinelNames()

	if $rate = "" then $rate = $SENTINEL_DEFAULT_RATE
	if $ignore = "" then $ignore = $SENTINEL_DEFAULT_IGNORE

	; Staged tasks: the global task, plus one task and extension list per file type.
	local $dialog_global_task = $task
	local $dialog_file_task = ""
	local $dialog_folder_path = ""
	local $dialog_file_path = ""
	if $kind = $SENTINEL_KIND_FILE then
		$dialog_file_task = $task
		$dialog_file_path = $folder
		$dialog_global_task = ""
	else
		$dialog_folder_path = $folder
	endif
	local $dialog_type_tasks[]
	local $dialog_type_exts[]
	local $dialog_current_type = $DEFAULT_SENTINEL_TYPE
	local $dialog_link_members[]
	local $dialog_link_changed = false
	local $dialog_join_link = ""
	local $dialog_copy_state[]
	if $editing then $dialog_link_members = LinkedSentinelTaskMembers($name, $sentinel_linked_tasks[$name])
	if $editing or $clone_source <> "" then
		local $source_name = $editing ? $name : $clone_source
		$dialog_folder_path = $editing ? $sentinel_folders[$source_name] : ""
		$dialog_file_path = $editing ? $sentinel_files[$source_name] : ""
		$dialog_global_task = $sentinel_tasks[$source_name]
		$dialog_file_task = EffectiveSentinelFileTask($source_name)
		if $kind = $SENTINEL_KIND_FILE then
			$dialog_file_path = $folder
			$dialog_file_task = $task
		else
			$dialog_folder_path = $folder
			$dialog_global_task = $task
		endif
		local $standard_types = StringSplit($STANDARD_SENTINEL_TYPES, ",")
		for $i = 1 to $standard_types[0]
			local $saved_task = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($source_name, "task_" & $standard_types[$i]), Chr(1))
			local $saved_exts = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($source_name, $standard_types[$i]), Chr(1))
			if $saved_task <> Chr(1) then $dialog_type_tasks[$standard_types[$i]] = $saved_task
			if $saved_exts <> Chr(1) then $dialog_type_exts[$standard_types[$i]] = $saved_exts
		next
		local $saved_all_exts = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($source_name, $DEFAULT_SENTINEL_TYPE), Chr(1))
		if $saved_all_exts <> Chr(1) then $dialog_type_exts[$DEFAULT_SENTINEL_TYPE] = $saved_all_exts
	endif

	local $buttonstyle = BitOr($BS_CENTER, $BS_FLAT, $BS_VCENTER, $BS_NOTIFY, $WS_TABSTOP)
	local $read_only_combo_styles = BitOr($WS_TABSTOP, $CBS_DROPDOWNLIST, $CBS_AUTOHSCROLL, $WS_VSCROLL)

	local $sentinel_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $input_face = ReadFontPrefs("inputbox_font", $INPUTBOX_FONT_DEFAULT)
	local $sentinel_ratio = $sentinel_face[1]/8.5
	if $input_face[1] > $sentinel_face[1] then $sentinel_ratio = $input_face[1]/8.5
	local $sentinel_m = Int(10*$sentinel_ratio)
	local $sentinel_row_h = Int(23*$sentinel_ratio), $sentinel_label_h = Int(20*$sentinel_ratio), $sentinel_dy = Int(4*$sentinel_ratio)
	local $sentinel_btn_w = Int(75*$sentinel_ratio), $sentinel_gap = Int(10*$sentinel_ratio)
	local $sentinel_y1 = Int(10*$sentinel_ratio), $sentinel_y2 = Int(40*$sentinel_ratio), $sentinel_y3 = Int(70*$sentinel_ratio)
	local $sentinel_y4 = Int(100*$sentinel_ratio), $sentinel_y5 = Int(130*$sentinel_ratio), $sentinel_y6 = Int(166*$sentinel_ratio)
	local $dialog_w = Int(440*$sentinel_ratio), $dialog_h = Int(199*$sentinel_ratio)
	local $dialog_title = $editing ? "Edit Sentinel" : "New Sentinel"
	local $dialog_spot = DialogRecallPos($dialog_title, $ini_path, $my_name)
	local $dialog = GUICreate($dialog_title, $dialog_w, $dialog_h, $dialog_spot[0], $dialog_spot[1], _
		BitOr($WS_CAPTION, $WS_POPUP, $WS_SYSMENU), BitOr($WS_EX_ACCEPTFILES, $WS_EX_TOPMOST), $parent)
	GUISetFont($sentinel_face[1], $sentinel_face[2], $sentinel_face[3], $sentinel_face[0], $dialog)
	$dialog_sentinel = $dialog

	; Allow drag-and-drop from non-admin, like the config editor.
	if IsAdmin() then
		_WinAPI_ChangeWindowMessageFilterEx($dialog, $WM_COPYGLOBALDATA, $MSGFLT_ALLOW)
		_WinAPI_ChangeWindowMessageFilterEx($dialog, $WM_DROPFILES, $MSGFLT_ALLOW)
	endif

	local $label_name = GUICtrlCreateLabel("Name:", $sentinel_m, $sentinel_y1+$sentinel_dy, Int(50*$sentinel_ratio), $sentinel_label_h)
	local $my_tip = "A unique name for the new Sentinel."
	GUICtrlSetTip(-1, $my_tip)
	local $input_name = GUICtrlCreateInput($name, Int(54*$sentinel_ratio), $sentinel_y1, $dialog_w-Int(54*$sentinel_ratio)-$sentinel_m, $sentinel_row_h)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetTip(-1, $my_tip)
	if $editing then GUICtrlSetState($input_name, $GUI_DISABLE)
	local $label_path = GUICtrlCreateLabel("Folder:", $sentinel_m, $sentinel_y2+$sentinel_dy, Int(50*$sentinel_ratio), $sentinel_label_h)
	$my_tip = "The folder this Sentinel watches. Each Sentinel watches one folder."
	GUICtrlSetTip(-1, $my_tip)
	local $input_folder = GUICtrlCreateInput($folder, Int(54*$sentinel_ratio), $sentinel_y2, Int(402*$sentinel_ratio)-Int(54*$sentinel_ratio)-Int(8*$sentinel_ratio), $sentinel_row_h)
	$dialog_folder_input = $input_folder
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetTip(-1, $my_tip)
	GUICtrlSetState(-1, $GUI_DROPACCEPTED)
	local $butt_browse = GUICtrlCreateButton("", Int(402*$sentinel_ratio), $sentinel_y2, Int(28*$sentinel_ratio), $sentinel_row_h, BitOr($BS_ICON, $buttonstyle))
	GUICtrlSetTip(-1, "Choose a folder for this Sentinel:")

	if @Compiled then
		GUICtrlSetImage(-1, $icon_folder, $icon_folder_index, 0)
	else
		GUICtrlSetImage(-1, @ScriptDir & "\Resources\Folder.ico", 0, 0)
	endif

	local $label_types = GUICtrlCreateLabel("File Types:", $sentinel_m, $sentinel_y3+$sentinel_dy, Int(60*$sentinel_ratio), $sentinel_label_h)

	$my_tip = "Which file type the task below applies to. Right-click to edit its extensions."
	GUICtrlSetTip(-1, $my_tip)
	local $combo_types = GUICtrlCreateCombo($DEFAULT_SENTINEL_TYPE, Int(75*$sentinel_ratio), $sentinel_y3, Int(100*$sentinel_ratio), $sentinel_row_h, $read_only_combo_styles)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetTip(-1, $my_tip)
	local $menu_types = GUICtrlCreateContextMenu($combo_types)
	local $menu_edit_exts = GUICtrlCreateMenuitem("Edit extensions", $menu_types)
	local const $SENTINEL_LINK_TASK_CAPTION = "Link Sentinel Task"
	local $butt_link_sentinel = GUICtrlCreateButton($SENTINEL_LINK_TASK_CAPTION, Int(54*$sentinel_ratio), $sentinel_y3, Int(96*$sentinel_ratio), $sentinel_row_h)
	GUICtrlSetTip(-1, "Choose File Sentinels to share this Task with.")
	if $kind = $SENTINEL_KIND_FOLDER then GUICtrlSetState($butt_link_sentinel, $GUI_HIDE)
	local $other_file_sentinels = 0
	for $i = 1 to $sentinel_names[0]
		local $other_name = $sentinel_names[$i]
		if $other_name <> $name and $sentinel_kinds[$other_name] = $SENTINEL_KIND_FILE then $other_file_sentinels += 1
	next
	if $other_file_sentinels = 0 then GUICtrlSetState($butt_link_sentinel, $GUI_DISABLE)
	local $label_dialog_commands = GUICtrlCreateLabel("Add Special:", Int(225*$sentinel_ratio), $sentinel_y3+$sentinel_dy, Int(75*$sentinel_ratio), $sentinel_label_h, $SS_NOTIFY)
	$dialog_command_combo = GUICtrlCreateCombo("Ignore", $dialog_w-$sentinel_m-Int(130*$sentinel_ratio), $sentinel_y3, Int(130*$sentinel_ratio), $sentinel_row_h, $read_only_combo_styles)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	ApplySentinelCommandsMode($dialog_command_combo, $label_dialog_commands)
	RefreshNewSentinelTypes($combo_types, $with_groups, $DEFAULT_SENTINEL_TYPE)

	local $label_task = GUICtrlCreateLabel("Task:", $sentinel_m, $sentinel_y4+$sentinel_dy, Int(50*$sentinel_ratio), $sentinel_label_h)
	$my_tip = "What this Sentinel does with unclassified files. Include a MoveTo() command, to avoid re-processing."
	GUICtrlSetTip(-1, $my_tip)
	local $sentinel_task_btn_w = Int(40*$sentinel_ratio)
	local $sentinel_task_gap = Int(8*$sentinel_ratio)
	$dialog_task_input = GUICtrlCreateInput($task, Int(54*$sentinel_ratio), $sentinel_y4, $dialog_w-Int(54*$sentinel_ratio)-$sentinel_m-$sentinel_task_btn_w-$sentinel_task_gap, $sentinel_row_h)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetTip(-1, $my_tip)
	local $butt_dialog_task = GUICtrlCreateButton("Task", $dialog_w-$sentinel_m-$sentinel_task_btn_w, $sentinel_y4, $sentinel_task_btn_w, $sentinel_row_h, $buttonstyle)
	GUICtrlSetTip(-1, "Edit this Task in the Task editor.")
	local $label_rate = GUICtrlCreateLabel("Rate:", $sentinel_m, $sentinel_y5+$sentinel_dy, Int(50*$sentinel_ratio), $sentinel_label_h)
	$my_tip = "Seconds between checks for new files. 1 second minimum."
	GUICtrlSetTip(-1, $my_tip)
	local $input_rate = GUICtrlCreateInput($rate, Int(54*$sentinel_ratio), $sentinel_y5, Int(50*$sentinel_ratio), $sentinel_row_h)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetTip(-1, $my_tip)
	local $label_seconds = GUICtrlCreateLabel("seconds", Int(109*$sentinel_ratio), $sentinel_y5+$sentinel_dy, Int(55*$sentinel_ratio), $sentinel_label_h)
	local $label_ignore = GUICtrlCreateLabel("Ignore:", Int(195*$sentinel_ratio), $sentinel_y5+$sentinel_dy, Int(40*$sentinel_ratio), $sentinel_label_h)
	$my_tip = "File extensions this Sentinel always ignores."
	GUICtrlSetTip(-1, $my_tip)
	local $input_ignore = GUICtrlCreateInput($ignore, $dialog_w-$sentinel_m-Int(191*$sentinel_ratio), $sentinel_y5, Int(191*$sentinel_ratio), $sentinel_row_h)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetTip(-1, $my_tip)
	local $email_values[3] = [$email, $scan, $match]
	if $editing or $clone_source <> "" then
		local $email_source = $editing ? $name : $clone_source
		$email_values[0] = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($email_source, "email"), "off")
		$email_values[1] = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($email_source, "scan"), $SENTINEL_EMAIL_DEFAULT_SCAN)
		$email_values[2] = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($email_source, "match"), "")
	endif
	local $email_button_width = Int($SENTINEL_EMAIL_BUTTON_WIDTH*$sentinel_ratio)
	local $butt_email = GUICtrlCreateButton($SENTINEL_EMAIL_DIALOG_TITLE, $dialog_w-$sentinel_m-$email_button_width, _
		$sentinel_y5, $email_button_width, $sentinel_row_h)
	GUICtrlSetState($butt_email, $GUI_HIDE)
	local $check_groups = GUICtrlCreateCheckbox("Include standard file groups", $sentinel_m, $sentinel_y6, Int(240*$sentinel_ratio), $sentinel_row_h)
	GUICtrlSetTip(-1, "Add the standard file type groups now, with blank tasks.")
	if $with_groups then GUICtrlSetState($check_groups, $GUI_CHECKED)
	GUICtrlSetPos($check_groups, Int(149*$sentinel_ratio), $sentinel_y6, Int(112*$sentinel_ratio), $sentinel_row_h)
	GUICtrlSetData($check_groups, "Standard groups")
	GUICtrlCreateGroup("Type:", $sentinel_m, Int(155*$sentinel_ratio), Int(132*$sentinel_ratio), Int(39*$sentinel_ratio))
	local $radio_folder = GUICtrlCreateRadio($SENTINEL_KIND_FOLDER, Int(24*$sentinel_ratio), Int(168*$sentinel_ratio), Int(56*$sentinel_ratio), $sentinel_row_h)
	local $radio_file = GUICtrlCreateRadio($SENTINEL_KIND_FILE, Int(86*$sentinel_ratio), Int(168*$sentinel_ratio), Int(42*$sentinel_ratio), $sentinel_row_h)
	GUICtrlSetState($kind = $SENTINEL_KIND_FILE ? $radio_file : $radio_folder, $GUI_CHECKED)
	GUICtrlCreateGroup("", -99, -99, 1, 1)
	local $butt_cancel = GUICtrlCreateButton("Cancel", $dialog_w-$sentinel_m-$sentinel_btn_w-$sentinel_gap-$sentinel_btn_w, $sentinel_y6, $sentinel_btn_w, $sentinel_row_h)
	GUICtrlSetTip(-1, "Give up. Nothing is created.")
	local $butt_ok = GUICtrlCreateButton("OK", $dialog_w-$sentinel_m-$sentinel_btn_w, $sentinel_y6, $sentinel_btn_w, $sentinel_row_h, $BS_DEFPUSHBUTTON)
	GUICtrlSetTip(-1, "Create this Sentinel now.")
	GUICtrlSetState($butt_ok, $GUI_DISABLE)

	; Fit captions in their actual font before positioning adjacent controls.
	local $name_labels[4] = [$label_name, $label_path, $label_task, $label_rate]
	local $name_width = 0
	for $label in $name_labels
		local $label_width = FitLabelWidth($label, GUICtrlRead($label), 32767)
		if $label_width > $name_width then $name_width = $label_width
	next
	local $path_width = FitLabelWidth($label_path, "Folder:", 32767)
	if $path_width > $name_width then $name_width = $path_width
	local $field_x = $sentinel_m+$name_width+$sentinel_gap
	local $sentinel_right = $dialog_w-$sentinel_m
	local $link_task_width = FitLabelWidth($butt_link_sentinel, $SENTINEL_LINK_TASK_CAPTION, 32767, $sentinel_gap*2)
	local $link_task_left = $sentinel_right-$link_task_width
	local $file_task_button_left = $link_task_left-$sentinel_task_gap-$sentinel_task_btn_w
	GUICtrlSetPos($label_name, $sentinel_m, $sentinel_y1+$sentinel_dy, $name_width, $sentinel_label_h)
	GUICtrlSetPos($label_path, $sentinel_m, $sentinel_y2+$sentinel_dy, $name_width, $sentinel_label_h)
	GUICtrlSetPos($label_task, $sentinel_m, $sentinel_y4+$sentinel_dy, $name_width, $sentinel_label_h)
	GUICtrlSetPos($label_rate, $sentinel_m, $sentinel_y5+$sentinel_dy, $name_width, $sentinel_label_h)
	GUICtrlSetPos($input_name, $field_x, $sentinel_y1, $dialog_w-$field_x-$sentinel_m, $sentinel_row_h)
	GUICtrlSetPos($butt_browse, $sentinel_right-Int(28*$sentinel_ratio), $sentinel_y2, Int(28*$sentinel_ratio), $sentinel_row_h)
	GUICtrlSetPos($input_folder, $field_x, $sentinel_y2, $sentinel_right-Int(28*$sentinel_ratio)-$field_x-$sentinel_gap, $sentinel_row_h)
	GUICtrlSetPos($dialog_task_input, $field_x, $sentinel_y4, $dialog_w-$field_x-$sentinel_m-$sentinel_task_btn_w-$sentinel_task_gap, $sentinel_row_h)
	GUICtrlSetPos($butt_dialog_task, $dialog_w-$sentinel_m-$sentinel_task_btn_w, $sentinel_y4, $sentinel_task_btn_w, $sentinel_row_h)
	GUICtrlSetPos($input_rate, $field_x, $sentinel_y5, Int(50*$sentinel_ratio), $sentinel_row_h)
	GUICtrlSetPos($butt_link_sentinel, $link_task_left, $sentinel_y4, $link_task_width, $sentinel_row_h)
	local $types_width = FitLabelWidth($label_types, "File Types:", 32767)
	local $commands_width = 0
	local $command_labels[3] = [$SENTINEL_ADD_COMMAND_LABEL, $SENTINEL_ADD_MACRO_LABEL, $SENTINEL_ADD_SPECIAL_LABEL]
	for $caption in $command_labels
		local $caption_width = FitLabelWidth($label_dialog_commands, $caption, 32767)
		if $caption_width > $commands_width then $commands_width = $caption_width
	next
	local $commands_x = $dialog_w-$sentinel_m-Int(130*$sentinel_ratio)
	local $special_x = $commands_x-$sentinel_gap-$commands_width
	local $types_x = $sentinel_m+$types_width+$sentinel_gap
	GUICtrlSetPos($label_types, $sentinel_m, $sentinel_y3+$sentinel_dy, $types_width, $sentinel_label_h)
	GUICtrlSetPos($combo_types, $types_x, $sentinel_y3, $special_x-$sentinel_gap-$types_x, $sentinel_row_h)
	GUICtrlSetPos($label_dialog_commands, $special_x, $sentinel_y3+$sentinel_dy, $commands_width, $sentinel_label_h)
	local $seconds_width = FitLabelWidth($label_seconds, "seconds", 32767)
	local $seconds_x = $field_x+Int(50*$sentinel_ratio)+$sentinel_gap
	local $ignore_width = FitLabelWidth($label_ignore, "Ignore:", 32767)
	local $ignore_x = $seconds_x+$seconds_width+$sentinel_gap
	local $ignore_field_x = $ignore_x+$ignore_width+$sentinel_gap
	GUICtrlSetPos($label_seconds, $seconds_x, $sentinel_y5+$sentinel_dy, $seconds_width, $sentinel_label_h)
	GUICtrlSetPos($label_ignore, $ignore_x, $sentinel_y5+$sentinel_dy, $ignore_width, $sentinel_label_h)
	GUICtrlSetPos($input_ignore, $ignore_field_x, $sentinel_y5, $dialog_w-$sentinel_m-$ignore_field_x, $sentinel_row_h)
	local $groups_width = FitLabelWidth($check_groups, "Standard groups", 32767, $OPTION_CHECKBOX_PAD)
	GUICtrlSetPos($check_groups, Int(149*$sentinel_ratio), $sentinel_y6, $groups_width, $sentinel_row_h)

	GUISetState(@SW_SHOW, $dialog)
	PadDialogInputs($dialog)
	local $restart_hooks = DialogHooksSuspend()

	local $last_name = Chr(1)
	local $last_folder = Chr(1)
	local $last_groups = $with_groups
	local $last_kind = ""
	local $drop_switch_pending = false
	local $last_task = Chr(1)
	local $result = false
	local $cancelled = true
	local $saved_spot = WinGetPos($dialog)

	$sentinel_mouse_was_down = _IsPressed("01")
	$sentinel_drag_release_time = 0

	while true

		; Track mouse release so the red-paint adlib stays suppressed for a
		; short grace period after a drag ends, until the drop is processed.
		local $mouse_now = _IsPressed("01")
		if not $mouse_now and $sentinel_mouse_was_down then $sentinel_drag_release_time = TimerInit()
		$sentinel_mouse_was_down = $mouse_now

		local $current_spot = WinGetPos($dialog)
		if IsArray($current_spot) and IsArray($saved_spot) and ($current_spot[0] <> $saved_spot[0] or $current_spot[1] <> $saved_spot[1]) then
			DialogSavePos($dialog_title, $current_spot, $ini_path, $my_name)
			$saved_spot = $current_spot
		endif
		local $selected_kind = BitAND(GUICtrlRead($radio_file), $GUI_CHECKED) = $GUI_CHECKED ? $SENTINEL_KIND_FILE : $SENTINEL_KIND_FOLDER
		$dialog_folder_kind = $selected_kind
		if $selected_kind <> $last_kind then
			if $last_kind = $SENTINEL_KIND_FOLDER then
				StoreFileGroupTask($dialog_current_type, $dialog_global_task, $dialog_type_tasks, $dialog_task_input)
				if not $drop_switch_pending then $dialog_folder_path = GUICtrlRead($input_folder)
			endif
			if $last_kind = $SENTINEL_KIND_FILE then
				$dialog_file_task = GUICtrlRead($dialog_task_input)
				if not $drop_switch_pending then $dialog_file_path = GUICtrlRead($input_folder)
			endif
			$drop_switch_pending = false
			$last_kind = $selected_kind
			GUICtrlSetData($label_path, $selected_kind & ":")
			if $editing then GUICtrlSetData($input_folder, $selected_kind = $SENTINEL_KIND_FILE ? $dialog_file_path : $dialog_folder_path)
			GUICtrlSetTip($input_folder, "The " & StringLower($selected_kind) & " this Sentinel watches.")
			local $task_tip = $selected_kind = $SENTINEL_KIND_FILE ? _
				"Runs when the watched file changes. @WatchedFile is its full path." : "Include MoveTo() so incoming files are not processed again."
			GUICtrlSetTip($dialog_task_input, $task_tip)
			GUICtrlSetTip($label_task, $task_tip)
			GUICtrlSetTip($butt_browse, "Choose a " & StringLower($selected_kind) & " for this Sentinel:")
			if @Compiled then
				GUICtrlSetImage($butt_browse, $selected_kind = $SENTINEL_KIND_FILE ? $icon_doc : $icon_folder, _
					$selected_kind = $SENTINEL_KIND_FILE ? $icon_doc_index : $icon_folder_index, 0)
			else
				GUICtrlSetImage($butt_browse, @ScriptDir & ($selected_kind = $SENTINEL_KIND_FILE ? "\Resources\Document.ico" : "\Resources\Folder.ico"), 0, 0)
			endif
			GUICtrlSetState($check_groups, $selected_kind = $SENTINEL_KIND_FOLDER ? $GUI_SHOW : $GUI_HIDE)
			GUICtrlSetState($combo_types, $selected_kind = $SENTINEL_KIND_FOLDER ? $GUI_SHOW : $GUI_HIDE)
			GUICtrlSetState($label_types, $selected_kind = $SENTINEL_KIND_FOLDER ? $GUI_SHOW : $GUI_HIDE)
			GUICtrlSetState($butt_link_sentinel, $selected_kind = $SENTINEL_KIND_FILE ? $GUI_SHOW : $GUI_HIDE)
			local $task_button_left = $selected_kind = $SENTINEL_KIND_FILE ? $file_task_button_left : $sentinel_right-$sentinel_task_btn_w
			GUICtrlSetPos($dialog_task_input, $field_x, $sentinel_y4, $task_button_left-$sentinel_task_gap-$field_x, $sentinel_row_h)
			GUICtrlSetPos($butt_dialog_task, $task_button_left, $sentinel_y4, $sentinel_task_btn_w, $sentinel_row_h)
			local $command_label_left = $selected_kind = $SENTINEL_KIND_FILE ? $field_x : $special_x
			local $command_input_left = $selected_kind = $SENTINEL_KIND_FILE ? $field_x+$commands_width+$sentinel_gap : $commands_x
			GUICtrlSetPos($label_dialog_commands, $command_label_left, $sentinel_y3+$sentinel_dy, $commands_width, $sentinel_label_h)
			GUICtrlSetPos($dialog_command_combo, $command_input_left, $sentinel_y3, Int(130*$sentinel_ratio), $sentinel_row_h)
			GUICtrlSetState($butt_email, $selected_kind = $SENTINEL_KIND_FILE ? $GUI_SHOW : $GUI_HIDE)
			GUICtrlSetState($label_ignore, $selected_kind = $SENTINEL_KIND_FOLDER ? $GUI_SHOW : $GUI_HIDE)
			GUICtrlSetState($input_ignore, $selected_kind = $SENTINEL_KIND_FOLDER ? $GUI_SHOW : $GUI_HIDE)
			if $editing then
				if $selected_kind = $SENTINEL_KIND_FOLDER then
					RetrieveFileGroupTask($dialog_current_type, $dialog_global_task, $dialog_type_tasks, $dialog_task_input)
				else
					GUICtrlSetData($dialog_task_input, $dialog_file_task)
				endif
			endif
			$last_folder = Chr(1)
		endif

		local $msg = GUIGetMsg()
		switch $msg
			case $GUI_EVENT_CLOSE, $butt_cancel
				exitloop
			case $butt_link_sentinel
				local $link_name = $editing ? $name : GUICtrlRead($input_name)
				local $link = $editing ? $sentinel_linked_tasks[$name] : ""
				local $chosen_task = GUICtrlRead($dialog_task_input)
				if ChooseSentinelTaskLinks($link_name, $chosen_task, $link, $dialog, $dialog_task_input, $dialog_link_members, $chosen_task, $dialog_copy_state) then
					$dialog_copy_state["source"] = ""
					$dialog_join_link = $link
					if $link <> "" or UBound(MapKeys($dialog_link_members)) > 0 then $dialog_link_changed = true
					if $editing and $link <> "" and UBound(MapKeys($dialog_link_members)) = 0 then $chosen_task = $sentinel_file_tasks[$name]
					$dialog_file_task = $chosen_task
					GUICtrlSetData($dialog_task_input, $chosen_task)
				endif
			case $butt_browse
				local $start_dir = GUICtrlRead($input_folder)
				if $selected_kind = $SENTINEL_KIND_FILE then
					local $start_files = SentinelFileList($start_dir)
					$start_dir = ""
					for $start_i = 1 to $start_files[0]
						if SentinelPathValid($start_files[$start_i], $SENTINEL_KIND_FILE) then $start_dir = GetParent($start_files[$start_i])
						if $start_dir <> "" then exitloop
					next
					if $start_dir = "" then
						$start_dir = KeyBindIniRead($ini_path, $my_name, "last_sentinel_folder", "")
						if SentinelPathValid($start_dir, $SENTINEL_KIND_FILE) then $start_dir = GetParent($start_dir)
					endif
				elseif not SentinelPathValid($start_dir, $selected_kind) then
					$start_dir = KeyBindIniRead($ini_path, $my_name, "last_sentinel_folder", "")
				endif
				local $chosen
				if $selected_kind = $SENTINEL_KIND_FILE then
					$chosen = FileOpenDialog("Choose a file for this Sentinel:", $start_dir, "All files (*)", $FD_FILEMUSTEXIST, "", $dialog)
				else
					$chosen = FileSelectFolder("Choose a folder for this Sentinel:", "", BitOR($FSF_CREATEBUTTON, $FSF_NEWDIALOG, $FSF_EDITCONTROL), $start_dir, $dialog)
				endif
				if $chosen and FileExists($chosen) then
					if $selected_kind = $SENTINEL_KIND_FILE then
						GUICtrlSetData($input_folder, SentinelAppendFile(GUICtrlRead($input_folder), $chosen))
						$dialog_file_path = GUICtrlRead($input_folder)
					else
						GUICtrlSetData($input_folder, $chosen)
					endif
					IniWrite($ini_path, $my_name, "last_sentinel_folder", $chosen)
				endif
			case $GUI_EVENT_DROPPED
				if @GUI_DropId = $input_folder then
					AdlibUnRegister("PaintSentinelFolderRed")
					GUICtrlSetBkColor($input_folder, 0xFFFFFF)
					local $drop_list = StringSplit(@GUI_DragFile, "|")
					local $drop_folder = ""
					for $drop_i = 1 to $drop_list[0]
						if SentinelPathValid($drop_list[$drop_i], $SENTINEL_KIND_FOLDER) then $drop_folder = $drop_list[$drop_i]
						if $drop_folder <> "" then exitloop
					next
					if $drop_folder <> "" then
						if $editing then $dialog_folder_path = $drop_folder
						GUICtrlSetData($input_folder, $drop_folder)
						$drop_switch_pending = $editing and $SENTINEL_KIND_FOLDER <> $selected_kind
						GUICtrlSetState($radio_folder, $GUI_CHECKED)
						GUICtrlSetState($radio_file, $GUI_UNCHECKED)
					else
						local $added = false
						local $dupes = 0
						local $bad_drop = ""
						; The control swallows the drop itself, so a cleared box reads back
						; as just the dropped path, and an emptied one reads empty.
						; Start fresh then, instead of resurrecting the stored list.
						local $drop_current = GUICtrlRead($input_folder)
						local $drop_base = $dialog_file_path
						if $drop_current = "" or ($drop_list[0] = 1 and $drop_current = $drop_list[1]) then $drop_base = ""
						local $appended = SentinelAppendDropList($drop_base, $drop_list, $added, $dupes, $bad_drop)
						if $added then
							$dialog_file_path = $appended
							GUICtrlSetData($input_folder, $appended)
							$drop_switch_pending = $editing and $SENTINEL_KIND_FILE <> $selected_kind
							GUICtrlSetState($radio_folder, $GUI_UNCHECKED)
							GUICtrlSetState($radio_file, $GUI_CHECKED)
						elseif $dupes > 0 then
							GUICtrlSetData($input_folder, $dialog_file_path)
							GUICtrlSetTip($input_folder, "Already in the list.")
							DisplayTooltipMessage("Already in the list.", 2500, $TIP_TITLE)
						elseif $bad_drop <> "" then
							GUICtrlSetData($input_folder, $dialog_file_path)
							GUICtrlSetTip($input_folder, "Not a valid file: " & $bad_drop)
							GUICtrlSetBkColor($input_folder, $warning_color)
							DisplayTooltipMessage("Not a valid file: " & $bad_drop, 2500, $TIP_TITLE)
						endif
					endif
				endif
			case $combo_types
				StoreFileGroupTask($dialog_current_type, $dialog_global_task, $dialog_type_tasks, $dialog_task_input)
				$dialog_current_type = GUICtrlRead($combo_types)
				RetrieveFileGroupTask($dialog_current_type, $dialog_global_task, $dialog_type_tasks, $dialog_task_input)
			case $menu_edit_exts
				EditDialogTypeExtensions($combo_types, $dialog_type_exts, $dialog)
			case $dialog_command_combo
				if $sentinel_commands_mode = $SENTINEL_MODE_MACROS then
					InsertMacroAtCaret($dialog_task_input, GUICtrlRead($dialog_command_combo), $dialog)
				else
					InsertTaskCommand($dialog_task_input, GUICtrlRead($dialog_command_combo), "Sentinel", $dialog)
				endif
			case $butt_dialog_task
				local $dialog_task_current = GUICtrlRead($dialog_task_input)
				local $dialog_task_edited = EditTaskValue($dialog_task_current, $SENTINEL, $dialog, "Sentinel")
				if not @error then GUICtrlSetData($dialog_task_input, $dialog_task_edited)
			case $label_dialog_commands
				FlipSentinelCommandsMode($dialog_command_combo, $label_dialog_commands)
			case $butt_email
				local $email_chosen = SentinelEmailDialog($email_values, $dialog)
				$email_values = $email_chosen
			case $butt_ok
				if $selected_kind = $SENTINEL_KIND_FOLDER then
					StoreFileGroupTask($dialog_current_type, $dialog_global_task, $dialog_type_tasks, $dialog_task_input)
				else
					$dialog_file_task = GUICtrlRead($dialog_task_input)
				endif
				local $ok_name = GUICtrlRead($input_name)
				local $ok_folder = GUICtrlRead($input_folder)
				local $ok_rate = GUICtrlRead($input_rate)
				local $ok_ignore = GUICtrlRead($input_ignore)
				local $ok_groups = BitAND(GUICtrlRead($check_groups), $GUI_CHECKED) = $GUI_CHECKED
				local $ok_kind = $selected_kind
				$cancelled = false
				exitloop
		endswitch

		local $typed_name = GUICtrlRead($input_name)
		local $typed_folder = GUICtrlRead($input_folder)
		local $typed_task = GUICtrlRead($dialog_task_input)
		if $typed_name <> $last_name or $typed_folder <> $last_folder or $typed_task <> $last_task then
			if $typed_folder <> $last_folder then $sentinel_folder_last_change = TimerInit()
			$last_name = $typed_name
			if not _IsPressed("01") and not ($sentinel_drag_release_time > 0 and TimerDiff($sentinel_drag_release_time) < 400) then $last_folder = $typed_folder
			$last_task = $typed_task
			local $clean = CleanSentinelName($typed_name)
			local $name_ok = $clean <> "" and ($editing or not InArray($sentinel_names, $clean))
			local $folder_ok = $selected_kind = $SENTINEL_KIND_FILE ? SentinelFileListValid($typed_folder) : SentinelPathValid($typed_folder, $selected_kind)
			if $selected_kind = $SENTINEL_KIND_FOLDER and $folder_ok then $folder_ok = SentinelFolderOwner($typed_folder, $name, true) = ""
			if $selected_kind = $SENTINEL_KIND_FILE then
				local $bad_name = ""
				local $bad_files = SentinelFileList($typed_folder)
				for $bad_i = 1 to $bad_files[0]
					if not SentinelPathValid($bad_files[$bad_i], $SENTINEL_KIND_FILE) then $bad_name = $bad_files[$bad_i]
					if $bad_name <> "" then exitloop
				next
				if $folder_ok then
					GUICtrlSetTip($input_folder, "The file this Sentinel watches.")
				elseif $bad_name <> "" then
					GUICtrlSetTip($input_folder, "Not a valid file: " & $bad_name)
				else
					GUICtrlSetTip($input_folder, "Enter one file, or several separated by |.")
				endif
			endif
			if $name_ok then
				GUICtrlSetBkColor($input_name, 0xFFFFFF)
			else
				GUICtrlSetBkColor($input_name, $warning_color)
			endif
			if _IsPressed("01") or ($sentinel_drag_release_time > 0 and TimerDiff($sentinel_drag_release_time) < 400) then
				; Suppress color changes while a drag is in flight or the input is unsettled.
			elseif $folder_ok then
				GUICtrlSetBkColor($input_folder, 0xFFFFFF)
			else
				GUICtrlSetBkColor($input_folder, $warning_color)
			endif
			if $name_ok and $folder_ok and $typed_task <> "" then
				GUICtrlSetState($butt_ok, $GUI_ENABLE)
			else
				GUICtrlSetState($butt_ok, $GUI_DISABLE)
			endif
		endif

		local $tick = BitAND(GUICtrlRead($check_groups), $GUI_CHECKED) = $GUI_CHECKED
		if $tick <> $last_groups then
			$last_groups = $tick
			StoreFileGroupTask($dialog_current_type, $dialog_global_task, $dialog_type_tasks, $dialog_task_input)
			$dialog_current_type = $DEFAULT_SENTINEL_TYPE
			RefreshNewSentinelTypes($combo_types, $tick, $DEFAULT_SENTINEL_TYPE)
			RetrieveFileGroupTask($dialog_current_type, $dialog_global_task, $dialog_type_tasks, $dialog_task_input)
		endif

		; Keep the folder input's colour in sync every pass, but never while a
		; drag is in flight or the value is still settling, so drag transients
		; cannot flash red before a drop is decided.
		if not (_IsPressed("01") or ($sentinel_drag_release_time > 0 and TimerDiff($sentinel_drag_release_time) < 400)) then
			local $current_folder_ok = $selected_kind = $SENTINEL_KIND_FILE ? SentinelFileListValid(GUICtrlRead($input_folder)) : SentinelPathValid(GUICtrlRead($input_folder), $selected_kind)
			if $selected_kind = $SENTINEL_KIND_FOLDER and $current_folder_ok then $current_folder_ok = SentinelFolderOwner(GUICtrlRead($input_folder), $name, true) = ""
			if $current_folder_ok then
				GUICtrlSetBkColor($input_folder, 0xFFFFFF)
			else
				GUICtrlSetBkColor($input_folder, $warning_color)
			endif
		endif

		Sleep(50)
	wend

	AutoItSetOption("GUIOnEventMode", $previous_event_mode)
	AutoItSetOption("GUICoordMode", $previous_coord_mode)
	DialogSavePos($dialog_title, WinGetPos($dialog), $ini_path, $my_name)
	DialogHooksResume($restart_hooks)
	AdlibUnRegister("PaintSentinelFolderRed")
	$dialog_folder_input = 0
	$dialog_folder_kind = ""
	GUIDelete($dialog)

	if not $cancelled then
		if $editing then
			if $ok_kind = $SENTINEL_KIND_FILE then
				local $email_reset = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "file"), "") <> TokenizeString($ok_folder) or _
					KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "match"), "") <> $email_values[2]
				local $email_changes[]
				$email_changes[SentinelKey($name, "email")] = $email_values[0]
				$email_changes[SentinelKey($name, "scan")] = $email_values[1]
				$email_changes[SentinelKey($name, "match")] = '"' & $email_values[2] & '"'
				if $email_reset then $email_changes[SentinelKey($name, "email_marker")] = ""
				if not SaveIniSectionChanges($SENTINELS_SECTION, $email_changes) then
					UserDialog($dialog_title, "The Sentinel could not be saved.", $USER_DIALOG_OK)
					return SetError(1, 0, false)
				endif
				IniWrite($ini_path, $SENTINELS_SECTION, SentinelKey($name, "file"), TokenizeString($ok_folder))
				local $joining_group = $dialog_link_changed and $dialog_join_link <> "" and $sentinel_linked_tasks[$name] = ""
				if $joining_group then
					local $shared_task = KeyBindIniRead($ini_path, $SENTINELS_SECTION, $dialog_join_link, "")
					local $individual_task = $dialog_copy_state["individual_task"]
					if not ($dialog_file_task == $shared_task) then $individual_task = $dialog_file_task
					SaveSentinelFileTask($name, $individual_task)
					ApplyLinkedSentinelTask($name, $dialog_link_members, $shared_task, $dialog_join_link, $dialog_copy_state["leave"])
				else
					if $dialog_link_changed then ApplyLinkedSentinelTask($name, $dialog_link_members, $dialog_file_task, $dialog_join_link, $dialog_copy_state["leave"])
					SaveSentinelFileTask($name, $dialog_file_task)
				endif
			else
				IniWrite($ini_path, $SENTINELS_SECTION, SentinelKey($name, "folder"), TokenizeString($ok_folder))
				IniWrite($ini_path, $SENTINELS_SECTION, SentinelKey($name, "task"), $dialog_global_task)
				IniWrite($ini_path, $SENTINELS_SECTION, SentinelKey($name, "ignore"), $ok_ignore)
				local $groups_selected = $ok_groups
				if $groups_selected and not $with_groups then CloneStandardTypeGroups($name)
				SaveSentinelDialogGroups($name, $groups_selected, $dialog_type_tasks, $dialog_type_exts)
			endif
			IniWrite($ini_path, $SENTINELS_SECTION, SentinelKey($name, "kind"), $ok_kind)
			IniWrite($ini_path, $SENTINELS_SECTION, SentinelKey($name, "rate"), $ok_rate)
			LoadSentinel($name)
			$result = $name
		elseif $ok_kind = $SENTINEL_KIND_FILE then
			local $new_shared_task = $dialog_file_task
			local $new_individual_task = $dialog_file_task
			if $dialog_link_changed and $dialog_join_link <> "" then
				$new_shared_task = KeyBindIniRead($ini_path, $SENTINELS_SECTION, $dialog_join_link, "")
				$new_individual_task = $dialog_copy_state["individual_task"]
				if not ($dialog_file_task == $new_shared_task) then $new_individual_task = $dialog_file_task
			endif
			$result = CreateNewSentinel($ok_name, $ok_folder, $ok_rate, "", false, $new_individual_task, "", "", $SENTINEL_KIND_FILE, $email_values[0], $email_values[1], $email_values[2])
			if $result then
				if $dialog_link_changed then ApplyLinkedSentinelTask($result, $dialog_link_members, $new_shared_task, $dialog_join_link, $dialog_copy_state["leave"])
				LoadSentinel($result)
			endif
		else
			$result = CreateNewSentinel($ok_name, $ok_folder, $ok_rate, $ok_ignore, $ok_groups, $dialog_global_task, $dialog_type_tasks, $dialog_type_exts)
		endif
	endif

	if $cancelled then return SetError(1, 0, false)
	return $result
endfunc



; The user switched the file type group: store the Task for this file type group.
;
func StoreFileGroupTask(byref $current_type, byref $global_task, byref $type_tasks, $task_input)
	if $current_type = $DEFAULT_SENTINEL_TYPE then
		$global_task = GUICtrlRead($task_input)
	else
		$type_tasks[$current_type] = GUICtrlRead($task_input)
	endif
endfunc


; The user switched the file type group: retrieve the stored Task for this file type group.
;
func RetrieveFileGroupTask($current_type, $global_task, $type_tasks, $task_input)
	if $current_type = $DEFAULT_SENTINEL_TYPE then
		GUICtrlSetData($task_input, $global_task)
	elseif MapExists($type_tasks, $current_type) then
		GUICtrlSetData($task_input, $type_tasks[$current_type])
	else
		GUICtrlSetData($task_input, "")
	endif
endfunc




; Master Sentinel switch, toggled from the tray. Name Sentinels to switch
; just those instead, leaving the master alone.
;
;	Master switch.
;	Sentinels(on/off/toggle)
;
; Switch on three Sentinals at once.
;	Sentinels(on|MY-NAME|foo|bar)
;
func Sentinels(byref $command)

	local $inner = $command
	TrimCommandLine($inner, true)

	local $bits = StringSplit($inner, "|")
	local $state_word = ""
	if $bits[0] >= 1 then $state_word = $bits[1]

	local $set_state
	if $state_word = "-" then
		$set_state = $STATE_NO_CHANGE
	elseif $state_word = "" or IsToggleWord($state_word) then
		$set_state = $STATE_TOGGLE
	else
		$set_state = ParseCommandBool($state_word)
	endif

	if $set_state = $STATE_INVALID then return false
	if $set_state = $STATE_NO_CHANGE then return true

	; No Sentinels at all: every form fails silently.
	GetSentinelNames()
	if $sentinel_names[0] = 0 then return SetError(3, 0, false)

	; Collect the named Sentinels, if any.
	local $targets[1] = [0]
	for $i = 2 to $bits[0]
		local $candidate = CleanSentinelName($bits[$i])
		if $candidate = "" then continueLoop
		ArrayAdd($targets, $candidate, true)
	next

	; No names: the master switch, as always.
	if $targets[0] = 0 then
		if $set_state = $STATE_TOGGLE then
			ToggleSentinelMaster()
		else
			ToggleSentinelMaster($set_state)
		endif

		IniWriteCheckBoxValue($ini_path, $SENTINELS_SECTION, $SENTINEL_MASTER_KEY, $do_sentinel)
		RefreshTrayFor("sentinel")

		DisplayTooltipMessage("Sentinels are " & Human($do_sentinel) & ".", 2000, $TIP_TITLE)

		return true
	endif

	; Every name must exist, or nothing changes.
	GetSentinelNames()
	for $i = 1 to $targets[0]
		if not InArray($sentinel_names, $targets[$i]) then return SetError(2, 0, false)
	next

	local $done = ""
	local $all_on = true
	local $all_off = true

	for $i = 1 to $targets[0]
		local $new_state = $set_state
		if $new_state = $STATE_TOGGLE then $new_state = GetToggledState($sentinel_enabled[$targets[$i]])
		if $new_state = $ON and $sentinel_kinds[$targets[$i]] = $SENTINEL_KIND_FOLDER and MapExists($sentinel_folders, $targets[$i]) and _
				SentinelFolderOwner($sentinel_folders[$targets[$i]], $targets[$i], true) <> "" then $new_state = $OFF
		if $new_state = $ON then
			$all_off = false
		else
			$all_on = false
		endif
		$sentinel_enabled[$targets[$i]] = $new_state
		IniWriteCheckBoxValue($ini_path, $SENTINELS_SECTION, SentinelEnabledKey($targets[$i]), $new_state)
		if $done then $done &= ", "
		$done &= $targets[$i]

		; A Sentinel switched on requires the master on to do anything.
		if $new_state = $ON and $do_sentinel = $OFF then
			ToggleSentinelMaster($ON)
			RefreshTrayFor("sentinel")
		endif
	next

	if $configeditor_open and InArray($targets, $current_sentinel) then SetSentinelToggleState()

	if $all_on then
		DisplayTooltipMessage("Sentinels " & $done & " are " & Human($ON) & ".", 2000, $TIP_TITLE)
	elseif $all_off then
		DisplayTooltipMessage("Sentinels " & $done & " are " & Human($OFF) & ".", 2000, $TIP_TITLE)
	else
		DisplayTooltipMessage("Sentinels " & $done & " switched.", 2000, $TIP_TITLE)
	endif

	return true
endfunc





func ______________________KeyBind_COMMAND()
endfunc



; Generic KeyBind system command.

; For stuff that doesn't really need a proper user-facing command, yet still
; might be useful enough for advanced users to "get to", if required. It would
; be soooo easy just to chuck everything in here! Fortunately for you, KeyBind
; already has all the commands most people could ever need. So this exists for
; the "extra" stuff that few people would ever want to mess with in the middle
; of a .ks script or regular task, but hey, maybe would. Go nuts!

; The first part names the setting (a few shorthand aliases are also recognised,
; to save typing), the second part is the new value you want to set. There are
; "toggle" facilities with a KeyBind() command, if you don't set a specific
; value (usually on or off) it will simply be ignored and you'll get a
; notification about it failing, which you probably don't want to see.
;
; Only valid values are accepted, don't be using this command unless you can
; RTFM. Errors are *always* reported: unknown settings, bad values. Each handler
; reports its own success, so trivial stuff doesn't annoy and important stuff
; does.
;
;  Current list of KeyBind "System" commands:
;
;	low_level_hooks [hooks] <on or off or raw or default or show>
;	notify_on_hooks <on or off>
;	capslock_info [caps] <on or off>
;	copy_window_info [wininfo] <on or off>
;	case_sensitive [case] <on or off>
;	fixed_trigger_delay [fixed] <on or off>
;	color_report_dimensions <on or off>
;	abort_hotkey [abort] <key name and blank fails>
;	record_hotkey [recordkey record] <key name or blank to disable>
;	sendkey_delay <whole number 0-1000 ms>
;	sendkeydown_delay <whole number 0-1000 ms>
;	mouse_delay <whole number 0-1000 ms>
;	loop_delay [loopdelay loop] <whole number 10-250 ms>
;	debug_level [debug] [debugging] <off or 0-10>
;	mouse_pos_scheme [mouse mousepos] <absolute or relative or window>
;	block_time <number 0-60000 seconds>
;	trigger_rate [rate] <number 0.1-10 seconds>
;	info_file [info] <non-blank path>
;	color_report_file [report] <non-blank path>
;	conflicts_report <non-blank path>
;	debug_log [debuglog] <non-blank path>
;	random_seed [seed] <non-blank expression>
;	idle_ignore [idle] <anything including blank>
;	start_with_windows [startwin] <on or off and requires compiled program>
;	associate_kc_files [associate] <on or off and requires compiled program>
;	max_log_size [maxlog] <number 0 or more MiB>
;	max_history_file [maxhistoryfile] <positive number in MiB>
;	open_report_on_sample <on or off>
;	color_add_prefix <on or off>
;	color_report_to_file <on or off>
;	scripts_dir [scripts] <must be an existing folder>
;	editor [edit] <must be an existing exe path>
;	log_viewer [viewer] <must be an existing exe path>
;	startup_task <anything including blank for none>
;	shutdown_task <anything including blank for none>
;	speak_task_define_start <anything including blank>
;	speak_task_define_end <anything including blank>
;	speak_task_define_url [defineurl] <must contain @LookUp>
;	web_search_url [weburl] <must contain @LookUp>
;	date_format [date] <non-blank and mini-notification shows result>
;	import_always_overwrites_tasks <on or off>
;	dialog_font / inputbox_font <name|size|weight|attribute; - retains a field>
;	usage_monitor / suspended / schedules_enabled <on or off>
;	do_triggers / do_window_triggers / do_system_triggers / do_clipboard_triggers <on or off>
;	keep_countdown <on or off>
;	countdown_corner_radius <whole number 0 to half the mini timer height>
;	countdown_transparency <whole number 0-95 percent>
;	countdown_text_color / countdown_background_color / warning_color <RGB color>
;	keybind_sounds / commands_notify / listview_notify <on or off>
;	keybind_volume <whole number 0-100>
;	listview_notify_type <Tooltip/Flash/Tooltip+Flash/Full Flash/ToolTip+Full Flash>
;	listview_notify_ontime / listview_notify_repeat <whole number 1-2147483647>
;	listview_notify_offtime <whole number 0-2147483647>
;	server_port <whole number 1-65535; restarts an active server>
;	server_keep_alive <1m/2m/5m/10m/15m/30m/60m/on>
;	server_page_scale <Options page percent, positive multiple of 5; default 100>
;	server_debug_level <off or whole number 0-10>
;	server_log <non-blank file path>
;	server_enabled / server_always_on / server_uses_tokens / server_secure <on or off>
;	smtp_server / mail_user / mail_pass / from_name / from_address / to_address <text or blank>
;	mail_port <whole number 1-65535>; mail_ssl <on or off>; mail_priority <Highest/High/Normal/Low/Lowest>
;	speech_default_voice <installed voice name or substring; blank selects first>
;	speech_default_volume <whole number 0-100>
;	speech_default_rate <whole number -10 to 10>
;	speech_always_complete <on or off>
;	message_text_size <whole number 1 or more>
;	missed_minutes <whole number 0 or more>
;	max_clipboard_slots <whole number 1-1000>
;	color_to_clipboard / create_color_report <on or off>
;	picker_color_format <format name or number 1-9>
;	position_saving_method <absolute, desktop or workarea>
;	var_save_max_size <whole number 1 or more>
;	listview_on_top / listview_liveview / history_on_top / show_entire_history <on or off>
;	task_history <on or off>
;	listview_max_file <MiB, 0.1 or more>
;	listview_allows <comma-separated extensions; blank restores the default list>
;	record_settle_ms / record_click_ms / record_stoplag_ms <whole number 0-10000>
;	record_min_pause_ms <whole number 0-120000>
;	record_jitter_px / record_drag_px <whole number 0-500>
;	record_max_events <whole number 100-100000>
;	record_coords <absolute or window>
;	record_hotkeys <embed or raw>
;	recorder_edit <on or off>
;	persistent_hotkey_window <on or off>
;
;	Anything else passes straight to the ini, unhandled. A few sensitive
;	settings (version, action_counter and friends) are always refused.
;
; Use like this:
;
;	KeyBind(low_level_hooks|off)
;	KeyBind(hooks|off)
;	KeyBind(debug|3)
;	KeyBind(rate|1)
;
; To add a setting later: add its alias line to CanonicalSystemSetting(),
; add one case below calling a small handler, and write that handler in
; the same shape as SetLowLevelHooks(): validate the value, set the
; global, sync the live mechanism, save to the ini, notify the user,
; return true. Shared workers (SetSystemBool and friends) cover the common
; shapes, so most new settings need only aliases and a case.
;
func KeyBindCommand(byref $command)

	debug("", @ScriptLineNumber, 3)
	debug("KeyBindCommand()		--> Command: " & $command, @ScriptLineNumber, 3)

	local $inner = $command
	TrimCommandLine($inner, true)

	local $bits = StringSplit($inner, "|")
	local $setting = ""
	local $value = ""
	if $bits[0] >= 1 then $setting = $bits[1]
	if $bits[0] >= 2 then $value = $bits[2]
	for $i = 3 to $bits[0]
		$value &= "|" & $bits[$i]
	next
	local $asked = StringStripWS($setting, $STR_STRIP_ENDS)
	if CheckForBannedKeys($asked) then
		debug("KeyBindCommand() refused blacklisted setting: " & $asked, @ScriptLineNumber, 1)
		DisplayTooltipMessage("KeyBind: '" & $asked & "' cannot be edited with the KeyBind() command.", 2000, $TIP_TITLE)
		return false
	endif
	$setting = CanonicalSystemSetting($setting)
	if $setting = "" then
		DisplayTooltipMessage("KeyBind: '" & $asked & "' is not a recognised setting.", 2000, $TIP_TITLE)
		return false
	endif

	if InArray2D($notification_sounds, $setting, $NOTIFICATION_KEY) then
		if SaveNotificationSound($setting, $value) then return true
		DisplayTooltipMessage("KeyBind: invalid sound parameters for " & $setting & ".", 2000, $TIP_TITLE)
		return false
	endif

	switch $setting

		case "low_level_hooks"
			return SetLowLevelHooks($value)

		case "use_raw_hooks"
			if not SetSystemBool($value, $use_raw_hooks, $setting, "Raw Input") then return false
			ApplyOptionValue($setting, $use_raw_hooks)
			return true

		case "notify_on_hooks"
			return SetSystemBool($value, $notify_on_hooks, "notify_on_hooks", "Hook notifications")

		case "usage_monitor", "suspended", "schedules_enabled", "do_triggers", "do_window_triggers", "do_system_triggers", "do_clipboard_triggers"
			if not SetSystemFlag($value, $setting, $setting) then return false
			local $runtime_state = ParseCommandBool($value)
			switch $setting
				case "usage_monitor"
					$usage_monitor = $runtime_state
					if not UsageSync() then
						DisplayTooltipMessage("KeyBind: usage_monitor is saved, but usage monitoring could not complete the change. Check the App Usage data files.", 5000, $TIP_TITLE)
						return false
					endif
				case "suspended"
					if $suspended <> $runtime_state then SetSuspended($runtime_state, false)
				case "schedules_enabled"
					MasterSwitch($runtime_state)
					if $tray_schedules_enabled then TrayItemSetState($tray_schedules_enabled, $schedules_enabled)
				case "do_triggers"
					SetMasterTriggers($runtime_state, false)
				case else
					local $trigger_type = StringTrimRight(StringTrimLeft($setting, StringLen("do_")), StringLen("_triggers"))
					SetTriggerType($trigger_type, $runtime_state, false)
			endswitch
			return true

		case "hiit_default_total_time", "hiit_default_work_time", "hiit_default_rest_time"
			local $hiit_maximum = $setting = "hiit_default_total_time" ? $HIIT_TOTAL_MINUTES_MAX : ($setting = "hiit_default_rest_time" ? $HIIT_REST_SECONDS_MAX : $HIIT_PERIOD_SECONDS_MAX)
			local $hiit_unit = $setting = "hiit_default_total_time" ? "minutes" : "seconds"
			if not SetPersistedNumber($value, $setting, $setting, 1, $hiit_unit, $hiit_maximum) then return false
			ReadHIITPreferences()
			return true
		case "hiit_default_get_ready_time"
			if not SetPersistedNumber($value, $setting, $setting, 0, "seconds", $HIIT_GET_READY_SECONDS_MAX) then return false
			ReadHIITPreferences()
			return true
		case "hiit_default_finish_pips"
			return SetSystemBool($value, $hiit_finish_pips, $setting, "HIIT final five seconds pips")
		case "hiit_default_pips"
			return SetSystemBool($value, $hiit_default_pips, $setting, "HIIT Work pips")
		case "hiit_default_task"
			if not IniWrite($ini_path, $my_name, $setting, $value) then return false
			$hiit_default_task = $value
			return true

		case "keep_countdown"
			return SetSystemBool($value, $keep_countdown, $setting, "Keep completed CountDowns open")

		case "disabled_color", "countdown_text_color", "countdown_background_color", "warning_color"
			local $color_value = StringStripWS($value, $STR_STRIP_ENDS)
			if not StringRegExp($color_value, "\A(?:#?[0-9A-Fa-f]{6}|0[xX][0-9A-Fa-f]{1,6}|[0-9]+)\z") then
				DisplayTooltipMessage("KeyBind: " & $setting & " requires six-digit RGB hex, #RRGGBB, 0xRGB hex or a decimal RGB integer.", 2000, $TIP_TITLE)
				return false
			endif
			local $color_rgb = ParseColorValue($color_value)
			if not NumberInRange($color_rgb, $COLOR_BLACK, $COLOR_WHITE) then
				DisplayTooltipMessage("KeyBind: " & $setting & " requires an RGB value from 0 to " & $COLOR_WHITE & ".", 2000, $TIP_TITLE)
				return false
			endif
			if not SetTriggerColor(_ArraySearch($color_keys, $setting), $color_rgb) then
				DisplayTooltipMessage("KeyBind: could not save " & $setting & ".", 2000, $TIP_TITLE)
				return false
			endif
			if $configeditor_open then
				RefreshColorButtons()
				if $setting = "disabled_color" then
					RefreshWindowTriggerRowColors()
					RefreshHotKeyRowColors()
				endif
			endif
			DisplayTooltipMessage($setting & " is #" & Hex($color_rgb, 6) & ".", 2000, $TIP_TITLE)
			return true

		case "keybind_sounds"
			if not SetSystemBool($value, $keybind_sounds, $setting, "Notification sounds") then return false
			SetNotificationSoundState()
			return true

		case "commands_notify"
			return SetSystemBool($value, $commands_notify, $setting, "Control command notifications")

		case "listview_notify"
			if not SetSystemBool($value, $listview_notify, $setting, "ListView notifications") then return false
			SetListViewNotifyState()
			return true

		case "listview_notify_type"
			local $notify_type = _ArraySearch($LIST_VIEW_NOTIFY_TYPES, StringStripWS($value, $STR_STRIP_ENDS))
			if $notify_type < 0 then
				DisplayTooltipMessage("KeyBind: listview_notify_type accepts " & _ArrayToString($LIST_VIEW_NOTIFY_TYPES, ", ") & ".", 2000, $TIP_TITLE)
				return false
			endif
			local $notify_name = $LIST_VIEW_NOTIFY_TYPES[$notify_type]
			if not SetSystemText($notify_name, $setting, "ListView notification type") then return false
			ApplyOptionValue($setting, $notify_name)
			return true

		case "debug_level", "server_debug_level"
			return SetDebugLevel($value, $setting)

		case "server_port", "server_keep_alive"
			local $server_value = StringLower(StringStripWS($value, $STR_STRIP_ENDS))
			local $server_applied = $setting = "server_port" ? ServerSetPort($server_value, true) : ServerSetKeepAlive($server_value, true)
			local $server_failure = @error
			if not $server_applied then
				local $server_message = "KeyBind: could not save " & $setting & "."
				if $server_failure = $SERVER_SETTING_INVALID then
					if $setting = "server_port" then
						$server_message = "KeyBind: server_port accepts a whole number from 1 to " & $SERVER_MAX_PORT & "."
					else
						$server_message = "KeyBind: server_keep_alive accepts " & $SERVER_KEEP_ALIVE_CHOICES & ". Always on requires on."
					endif
				elseif $server_failure <> $SERVER_SETTING_SAVE_FAILED then
					$server_message = "KeyBind: server port " & $server_port & " is saved, but the server could not start."
				endif
				DisplayTooltipMessage($server_message, 3000, $TIP_TITLE)
				return false
			endif
			DisplayTooltipMessage($setting & " is " & $server_value & ".", 2000, $TIP_TITLE)
			return true

		case "server_enabled", "server_always_on", "server_uses_tokens", "server_secure"
			if not SetSystemFlag($value, $setting, $setting) then return false
			local $server_state = ParseCommandBool($value)
			local $switch_applied = ApplyOptionValue($setting, $server_state)
			if not $switch_applied then DisplayTooltipMessage("KeyBind: " & $setting & " is saved, but the server could not start on port " & $server_port & ".", 5000, $TIP_TITLE)
			return $switch_applied

		case "smtp_server", "mail_user", "mail_pass", "from_name", "from_address", "to_address", "mail_port", "mail_ssl", "mail_priority"
			local $encrypt_mail = $setting = "mail_user" or $setting = "mail_pass"
			if not MailSaveValue($setting, $value, $encrypt_mail) then
				DisplayTooltipMessage("KeyBind: could not save " & $setting & ". Check its value and the ini file.", 3000, $TIP_TITLE)
				return false
			endif
			if $configeditor_open then
				for $mail_option = 1 to $option_control_count
					if $option_controls[$mail_option][1] <> $setting then continueloop
					if $setting = "mail_ssl" then
						GUICtrlSetState($option_controls[$mail_option][0], ParseCommandBool($value))
					elseif $setting = "mail_priority" then
						SelectComboBoxExact($option_controls[$mail_option][0], KeyBindIniRead($ini_path, "mail", $setting, "Normal"))
					else
						GUICtrlSetData($option_controls[$mail_option][0], MailReadSecret($setting))
					endif
				next
			endif
			DisplayTooltipMessage("Mail setting " & $setting & " saved.", 2000, $TIP_TITLE)
			return true

		case "server_log"
			return SetSystemPath($value, $server_log, "server_log", "Server log")

		case "abort_hotkey"
			return SetSystemHotkey($value, $abort_hotkey, "abort_hotkey", "AbortKeyBind", false, "Abort hotkey")

		case "record_hotkey"
			return SetSystemHotkey($value, $record_hotkey, "record_hotkey", "RecorderToggle", true, "Record hotkey")

		case "sendkey_delay"
			return SetSystemDelay($value, $sendkey_delay, "sendkey_delay", "SendKey delay", "SendKeyDelay")

		case "sendkeydown_delay"
			return SetSystemDelay($value, $sendkeydown_delay, "sendkeydown_delay", "SendKeyDown delay", "SendKeyDownDelay")

		case "loop_delay"
			return SetLoopDelay($value)

		case "mouse_delay"
			return SetSystemDelay($value, $mouse_delay, "mouse_delay", "Mouse click delay", "MouseClickDelay")

		case "line_feed"
			local $feed_name = StringUpper(StringStripWS($value, $STR_STRIP_ENDS))
			if not StringRegExp($feed_name, "^(LF|CRLF|CR)$") then
				DisplayTooltipMessage("KeyBind: line_feed accepts LF, CRLF or CR.", 2000, $TIP_TITLE)
				return false
			endif
			ApplyOptionValue("line_feed", $feed_name)
			return SetSystemText($feed_name, "line_feed", "Line feeds")

		case "mouse_pos_scheme"
			return SetMousePosScheme($value)

		case "block_time"
			return SetSystemNumber($value, $block_time, "block_time", "Block time", 0, 60000, 1, "seconds")

		case "trigger_rate"
			return SetSystemNumber($value, $trigger_rate, "trigger_rate", "Trigger rate", 0.1, 10, 1000, "seconds")

		case "hover_to_show", "always_on_top", "show_runtime"
			if not SetSystemFlag($value, $setting, $setting) then return false
			ApplyOptionValue($setting, ParseCommandBool($value))
			return true

		case "capslock_info"
			return SetSystemBool($value, $capslock_info, "capslock_info", "CapsLock info")

		case "copy_window_info"
			return SetSystemBool($value, $copy_window_info, "copy_window_info", "Window info copying")

		case "case_sensitive"
			return SetSystemBool($value, $case_sensitive, "case_sensitive", "Case-sensitive matching")

		case "fixed_trigger_delay"
			return SetSystemBool($value, $fixed_trigger_delay, "fixed_trigger_delay", "Fixed trigger delay")

		case "idle_ignore"
			return SetIdleIgnore($value)

		case "scripts_dir"
			return SetScriptsDir($value)

		case "info_file"
			return SetSystemPath($value, $info_file, "info_file", "Window info file")

		case "color_report_file"
			return SetSystemPath($value, $color_report_file, "color_report_file", "Color report file")

		case "conflicts_report"
			return SetSystemPath($value, $conflicts_report, "conflicts_report", "Conflicts report")

		case "random_seed"
			return SetRandomSeed($value)

		case "start_with_windows"
			return SetStartupWindows($value)

		case "associate_kc_files"
			return SetAssociateKCFiles($value)

		case "max_log_size"
			return SetMaxLogSize($value)

		case "max_history_file"
			return SetMaxHistoryFile($value)

		case "deletion_history_limit"
			return SetDeletionHistoryLimit($value)

		case "debug_log"
			return SetSystemPath($value, $debug_log, "debug_log", "Debug log")

		case "open_report_on_sample"
			return SetTrayBool($value, $open_report_on_sample, $tray_toggle_open_report_on_sample, "open_report_on_sample", "Open Report on Sample")

		case "color_to_clipboard"
			return SetTrayBool($value, $color_to_clipboard, $tray_toggle_color_to_clipboard, $setting, "Copy sampled colors")

		case "create_color_report"
			if not SetTrayBool($value, $create_color_report, $tray_toggle_create_color_report, $setting, "Create color report") then return false
			TrayItemSetState($tray_toggle_enable_color_report, $create_color_report)
			return true

		case "position_saving_method"
			local $saving_method = StringLower(StringStripWS($value, $STR_STRIP_ENDS))
			switch $saving_method
				case "absolute", "desktop", "workarea"
					if not SetSystemText($saving_method, $setting, "Window position saving method") then return false
					$position_saving_method = $saving_method
					return true
			endswitch
			DisplayTooltipMessage("KeyBind: position_saving_method accepts absolute, desktop or workarea.", 2000, $TIP_TITLE)
			return false

		case "var_save_max_size"
			return SetPersistedNumber($value, $setting, "Maximum saved variable size", 1, "encoded characters")

		case "listview_on_top", "listview_liveview", "history_on_top", "show_entire_history"
			if not SetSystemFlag($value, $setting, $setting) then return false
			local $viewer_state = ParseCommandBool($value)
			switch $setting
				case "listview_on_top", "listview_liveview"
					if $setting = "listview_on_top" then
						$listview_on_top = $viewer_state
					else
						$listview_liveview = $viewer_state
					endif
					for $viewer_key in MapKeys($list_viewers)
						local $viewer = $list_viewers[$viewer_key]
						if $setting = "listview_on_top" then
							GUICtrlSetState($viewer["ontop"], $viewer_state)
							WinSetOnTop($viewer["window"], "", A2RBool($viewer_state))
						elseif $viewer["launch"] then
							GUICtrlSetState($viewer["launch"], $viewer_state)
						endif
					next
				case "history_on_top"
					$history_on_top = $viewer_state
					if $GUI_run_history then
						GUICtrlSetState($run_history_ontop, $viewer_state)
						ToggleRunHistoryOnTop(false)
					endif
				case "show_entire_history"
					if $show_entire_history = $viewer_state then return true
					$show_entire_history = $viewer_state
					if $GUI_run_history then
						GUICtrlSetState($run_history_entire, $viewer_state)
						ToggleRunHistoryEntire(false)
					endif
			endswitch
			return true

		case "max_clipboard_slots"
			if not SetPersistedNumber($value, $setting, "Maximum clipboard slots", 1, "slots", 1000) then return false
			ApplyOptionValue($setting, $value)
			return true

		case "picker_color_format"
			local $format_value = StringStripWS($value, $STR_STRIP_ENDS)
			local $format_index = _ArraySearch($color_output_formats, $format_value, 1)
			if StringIsInt($format_value) then $format_index = Number($format_value)
			if $format_index < 1 or $format_index > $color_output_formats[0] then
				DisplayTooltipMessage("KeyBind: picker_color_format requires a full color format name or a whole number from 1 to " & $color_output_formats[0] & ".", 2000, $TIP_TITLE)
				return false
			endif
			if not SetColorOutputFormat($color_output_formats[$format_index], true) then
				DisplayTooltipMessage("KeyBind: could not save picker_color_format.", 2000, $TIP_TITLE)
				return false
			endif
			RefreshTrayFor("color_format")
			DisplayTooltipMessage("Picker color format is " & $picker_color_format & ".", 2000, $TIP_TITLE)
			return true

		case "color_add_prefix"
			return SetTrayBool($value, $color_add_prefix, $tray_toggle_color_add_prefix, "color_add_prefix", "Color Prefix")

		case "color_report_to_file"
			return SetColorReportToFile($value)

		case "color_report_dimensions"
			return SetSystemBool($value, $color_report_dimensions, "color_report_dimensions", "Color report dimensions")

		case "editor"
			return SetEditorPath($value, "editor", "Editor")

		case "log_viewer"
			return SetEditorPath($value, "log_viewer", "Log viewer")

		case "startup_task"
			return SetSystemTask($value, "startup_task", "Startup task")

		case "shutdown_task"
			return SetSystemTask($value, "shutdown_task", "Shutdown task")

		case "speak_task_define_url"
			return SetLookupUrl($value, "speak_task_define_url", "Define URL")

		case "web_search_url"
			return SetLookupUrl($value, "web_search_url", "Web search URL")

		case "speak_task_define_start"
			return SetSystemTask($value, "speak_task_define_start", "Define start marker")

		case "speak_task_define_end"
			return SetSystemTask($value, "speak_task_define_end", "Define end marker")

		case "date_format"
			return SetDateFormat($value)

		case "persistent_hotkey_window"
			return SetSystemBool($value, $persistent_hotkey_window, "persistent_hotkey_window", "Persistent hotkey window")

		case "import_always_overwrites_tasks"
			return SetSystemFlag($value, "import_always_overwrites_tasks", "Import overwrites")

		case "dialog_font", "inputbox_font"
			return SetSystemFont($value, $setting)

		case "voice_test_string"
			return SetSystemTask($value, "voice_test_string", "Voice test text")

		case "test_voice"
			return Speak(KeyBindIniRead($ini_path, $my_name, "voice_test_string", $VOICE_TEST_STRING), $speech_default_volume, $speech_default_rate, $speech_default_voice)

		case "speech_default_voice"
			return SetSpeechVoice($value)

		case "speech_default_volume", "speech_default_rate", "keybind_volume", "listview_notify_ontime", "listview_notify_offtime", "listview_notify_repeat", _
				"countdown_corner_radius", "countdown_transparency"
			local $minimum = 0, $maximum = 100, $label = "Speech volume", $unit = "%"
			switch $setting
				case "speech_default_rate"
					$minimum = -10
					$maximum = 10
					$label = "Speech rate"
					$unit = ""
				case "keybind_volume"
					$label = "Notification volume"
				case "countdown_corner_radius"
					$maximum = $COUNTDOWN_MINI_HEIGHT/2
					$label = "CountDown corner radius"
					$unit = "px"
				case "countdown_transparency"
					$maximum = $COUNTDOWN_TRANSPARENCY_MAX
					$label = "CountDown transparency"
				case "listview_notify_ontime", "listview_notify_offtime", "listview_notify_repeat"
					$maximum = $LIST_VIEW_NOTIFY_PREF_MAX
					$minimum = $setting = "listview_notify_offtime" ? 0 : 1
					$unit = "ms"
					switch $setting
						case "listview_notify_ontime"
							$label = "ListView flash on time"
						case "listview_notify_offtime"
							$label = "ListView flash off time"
						case "listview_notify_repeat"
							$label = "ListView flash repetitions"
							$unit = ""
					endswitch
			endswitch
			if not SetPersistedNumber($value, $setting, $label, $minimum, $unit, $maximum) then return false
			ApplyOptionValue($setting, $value)
			return true

		case "speech_always_complete"
			return SetSystemFlag($value, "speech_always_complete", "Wait for speech")

		case "message_text_size"
			return SetPersistedNumber($value, "message_text_size", "Message text size", 1, "pt")

		case "missed_minutes"
			return SetPersistedNumber($value, "missed_minutes", "Missed minutes", 0, "minutes")

		case "record_settle_ms", "record_min_pause_ms", "record_click_ms", "record_stoplag_ms", "record_jitter_px", "record_drag_px", "record_max_events"
			local $record_minimum = 0, $record_maximum = 10000, $record_unit = "ms", $record_label = "Recording settle time"
			switch $setting
				case "record_min_pause_ms"
					$record_maximum = 120000
					$record_label = "Minimum recorded pause"
				case "record_click_ms"
					$record_label = "Recorder click time"
				case "record_stoplag_ms"
					$record_label = "Recorder stop-key trim window"
				case "record_jitter_px", "record_drag_px"
					$record_maximum = 500
					$record_unit = "px"
					$record_label = $setting = "record_jitter_px" ? "Recorder click tolerance" : "Recorder drag threshold"
				case "record_max_events"
					$record_minimum = 100
					$record_maximum = 100000
					$record_unit = "events"
					$record_label = "Recording event limit"
			endswitch
			if not SetPersistedNumber($value, $setting, $record_label, $record_minimum, $record_unit, $record_maximum) then return false
			return SetRecorderOption(StringTrimLeft($setting, StringLen("record_")), $value)

		case "record_coords"
			return SetRecorderWord($value, "record_coords", "absolute", "window", "Record coords")

		case "record_hotkeys"
			return SetRecorderWord($value, "record_hotkeys", "embed", "raw", "Record hotkeys")

		case "recorder_edit"
			return SetRecorderBool($value, "recorder_edit", "Post-record edits")

		case "server_page_scale"
			if not StringRegExp($value, "\A[0-9]+\z") or Number($value) < $SERVER_PAGE_SCALE_STEP or Mod(Number($value), $SERVER_PAGE_SCALE_STEP) <> 0 then return false
			if not IniWrite($ini_path, $my_name, $setting, Number($value)) then return false
			$server_page_scale = Number($value)
			return true

		case "server_group_widths"
			if not StringRegExp($value, "\A-?(?:[0-9]+(?:\.[0-9]+)?|\.[0-9]+)(?:,-?(?:[0-9]+(?:\.[0-9]+)?|\.[0-9]+)){11}\z") then return false
			return IniWrite($ini_path, $my_name, $setting, $value)

		case "task_history"
			if not SetSystemFlag($value, $setting, "Task history") then return false
			ApplyOptionValue($setting, ParseCommandBool($value))
			return true

		case "listview_max_file"
			if not SetSystemNumber($value, $listview_max_file, "listview_max_file", "ListView drop limit", $LIST_VIEW_MIN_MIB, 0, 1, "MiB") then return false
			return true

		case "listview_allows"
			local $drop_types = StringStripWS($value, $STR_STRIP_ENDS)
			if $drop_types = "" then $drop_types = $LIST_VIEW_TEXT_EXTENSIONS
			if not SetSystemText($drop_types, $setting, "ListView text extensions") then return false
			$listview_allows = $drop_types
			$listview_text_exts = $drop_types
			return true


		case "record_skip_passwords"
			return SetRecorderBool($value, "record_skip_passwords", "Skip passwords")

		case else

			if IniWrite($ini_path, $my_name, $setting, $value) then return true
			return false

	endswitch

	return false
endfunc




; Map a KeyBind() setting name or shorthand alias to its actual ini key.
; Case-insensitive. Names with no alias pass straight through.
;
func CanonicalSystemSetting($name)

	local $clean = StringLower(StringStripWS($name, $STR_STRIP_ENDS))
	switch $clean

		; Add as many aliases as you need, conflict are served-first
		; type deals, so don't!

		case "low_level_hooks", "hooks"
			return "low_level_hooks"

		case "debug_level", "debug", "debugging"
			return "debug_level"

		case "abort_hotkey", "abort"
			return "abort_hotkey"

		case "record_hotkey", "record", "recordkey"
			return "record_hotkey"

		case "line_feed"
			return "line_feed"

		case "mouse_pos_scheme", "mouse", "mousepos"
			return "mouse_pos_scheme"

		case "trigger_rate", "rate"
			return "trigger_rate"

		case "loop_delay", "loopdelay", "loop"
			return "loop_delay"

		case "capslock_info", "caps"
			return "capslock_info"

		case "copy_window_info", "wininfo"
			return "copy_window_info"

		case "case_sensitive", "case"
			return "case_sensitive"

		case "fixed_trigger_delay", "fixed"
			return "fixed_trigger_delay"

		case "idle_ignore", "idle"
			return "idle_ignore"

		case "scripts_dir", "scripts"
			return "scripts_dir"

		case "info_file", "info"
			return "info_file"

		case "color_report_file", "report"
			return "color_report_file"

		case "random_seed", "seed"
			return "random_seed"

		case "start_with_windows", "startwin"
			return "start_with_windows"

		case "associate_kc_files", "associate"
			return "associate_kc_files"

		case "max_log_size", "maxlog"
			return "max_log_size"

		case "deletion_history_limit"
			return "deletion_history_limit"

		case "max_history_file", "maxhistoryfile"
			return "max_history_file"

		case "debug_log", "debuglog"
			return "debug_log"

		case "editor", "edit"
			return "editor"

		case "log_viewer", "viewer"
			return "log_viewer"

		case "speak_task_define_url", "defineurl"
			return "speak_task_define_url"

		case "web_search_url", "weburl"
			return "web_search_url"

		case "date_format", "date"
			return "date_format"

	endswitch

	return $clean
endfunc


; 2do - add param to DisplayTooltipMessage() to check a named var and if set (or not sent), do the notification, otherwise return



; Helpers for KeyBind() commands.
; Until a helper exists, the setting accept ANYTHING!
;


; Set the low-level mouse hooks on or off, e.g.: KeyBind(hooks|on).
; Raw and default select the input source and switch hooks on; show only
; reports the state. Only these words are allowed, anything else fails.
;
func SetLowLevelHooks($value)
	local $clean = StringLower(StringStripWS($value, $STR_STRIP_ENDS))
	if $clean = "show" then
		local $source = "default"
		if $mouse_source = $MOUSE_SOURCE_RAW then $source = "raw"
		DisplayTooltipMessage("Hooks: " & Human($low_level_hooks) & $MSG_LF & "Hooks: " & $source, 2000, $TIP_TITLE)
		return true
	endif
	if $clean = "raw" or $clean = "default" then
		if $clean = "raw" then $use_raw_hooks = $ON
		if $clean = "default" then $use_raw_hooks = $OFF
		IniWriteCheckBoxValue($ini_path, $my_name, "use_raw_hooks", $use_raw_hooks)
		ApplyOptionValue("use_raw_hooks", $use_raw_hooks)
		DisplayTooltipMessage("Hooks: " & $clean & ".", 2000, $TIP_TITLE)
		return true
	endif
	local $new_state = $STATE_INVALID
	if $clean <> "" and not IsToggleWord($clean) then $new_state = ParseCommandBool($clean)
	if $new_state = $STATE_INVALID then
		DisplayTooltipMessage("KeyBind: hooks accepts on, off, raw, default or show.", 2000, $TIP_TITLE)
		return false
	endif
	$low_level_hooks = $new_state
	IniWriteCheckBoxValue($ini_path, $my_name, "low_level_hooks", $low_level_hooks)
	ApplyOptionValue("low_level_hooks", $low_level_hooks)
	DisplayTooltipMessage("Low-level hooks are " & Human($low_level_hooks) & ".", 2000, $TIP_TITLE)
	return true
endfunc




;
; CheckForBannedKeys()

; Banned keys. These keys CANNOT be set with a KeyBind() command. This list gets
; checked before aliases resolve so neither the name, nor any future alias can
; bypass the check.
;
; These are mainly keys maintained dynamically by KeyBind. The last one is to
; prevent potential security issues (it can be set in config editor / ini);
; that key is allowed only while token protection and Origin checking are both on.
;
; Current list of banned keys:
;
; 	version, clean_ini, action_counter, backup_store, reload_active_title,
; 	reload_active_trigger, record_skip_passwords
;
func CheckForBannedKeys($name)
	if StringLower(StringStripWS($name, $STR_STRIP_ENDS)) = "record_skip_passwords" and $server_uses_tokens = $ON and $server_secure = $ON then return false
	switch StringLower(StringStripWS($name, $STR_STRIP_ENDS))
		case "version", "clean_ini", "action_counter", "backup_store", "reload_active_title", "reload_active_trigger", "record_skip_passwords"
			return true
	endswitch
	return false
endfunc



; Saves an explicit on/off preference before changing its live value.
; Takes a boolean word, current value by reference, INI key and notification
; label; reads ini_path and my_name. Blank, toggle and unrecognised values
; fail. Returns true after saving and assigning ON/OFF, false on invalid
; input or a failed save. On failure the current value is unchanged. Uses
; the shared INI writer to preserve unrelated settings and file encoding.
; KeyBind() boolean handlers share validation, tooltip notification and
; synchronisation of the matching open Options checkbox.
func SetSystemBool($value, byref $current, $key, $label)

	local $clean = StringLower(StringStripWS($value, $STR_STRIP_ENDS))
	local $new_state = $STATE_INVALID
	if $clean <> "" and not IsToggleWord($clean) then $new_state = ParseCommandBool($clean)

	if $new_state = $STATE_INVALID then
		DisplayTooltipMessage("KeyBind: " & $key & " accepts on or off.", 2000, $TIP_TITLE)
		return false
	endif

	local $changes[]
	$changes[$key] = $new_state = $ON ? "true" : "false"
	if not SaveIniSectionChanges($my_name, $changes) then
		DisplayTooltipMessage("KeyBind: could not save " & $key & ".", 2000, $TIP_TITLE)
		return false
	endif
	if $key = "capslock_info" then
		ApplyOptionValue($key, $new_state)
	else
		$current = $new_state
		SyncOptionCheckbox($key, $new_state)
	endif
	DisplayTooltipMessage($label & " is " & Human($current) & ".", 2000, $TIP_TITLE)
	return true
endfunc



; Finds the saved binding behind one normalised HotKey form. Takes the
; conflict form; reads ini_path and custom_apps; writes nothing. Returns
; [scope, task] for the first enabled match, or false when none remains.
; GetSystemHotkeyConflict() and shadow reporting share it, so the scope
; search exists exactly once.
func BindingForHotKeyForm($form)
	local $found[2] = ["", ""]
	if not IsArray($custom_apps) then return false
	for $scope_index = 1 to $custom_apps[0]
		local $bindings = KeyBindIniReadSection($ini_path, $custom_apps[$scope_index])
		if not IsArray($bindings) then continueloop
		for $binding_index = 1 to $bindings[0][0]
			if $bindings[$binding_index][0] = "suspended" then continueloop
			if TriggerDisabled($bindings[$binding_index][0]) then continueloop
			if HotKeyConflictForm($bindings[$binding_index][0]) = $form then
				$found[0] = $custom_apps[$scope_index]
				$found[1] = $bindings[$binding_index][1]
				return $found
			endif
		next
	next
	return false
endfunc



; Reports whether a system-wide hotkey collides with saved bindings. Takes the
; cleaned candidate, its pref key (abort_hotkey or record_hotkey) and the
; current saved value. Reads ini_path, both system prefs, custom_apps and
; my_name; writes nothing. Returns [section, task] for the first enabled
; collision (the other system pref first, then every HotKey scope), or false
; when free. Disabled entries never collide; an unchanged value excuses
; itself. KeyBind() system-hotkey saves call this before releasing anything.
func GetSystemHotkeyConflict($clean, $key, $old)
	local $conflict[2] = ["", ""]
	local $form = HotKeyConflictForm($clean)
	if $form = HotKeyConflictForm($old) then return false
	if $key = "abort_hotkey" then
		if $record_hotkey and HotKeyConflictForm($record_hotkey) = $form then
			$conflict[0] = $my_name
			$conflict[1] = "Record HotKey"
			return $conflict
		endif
	elseif HotKeyConflictForm($abort_hotkey) = $form then
		$conflict[0] = $my_name
		$conflict[1] = "Abort HotKey"
		return $conflict
	endif
	return BindingForHotKeyForm($form)
endfunc



; Hotkey switch for KeyBind() commands. Blank is only allowed when it means
; disabled (record_hotkey). Conflicting saved bindings refuse the change
; before anything is released; otherwise the old key is released, the new key
; registered, and if registration fails the old key is restored and nothing
; is saved. A freed combo re-registers user HotKeys unless suspended.
;
func SetSystemHotkey($value, byref $current, $key, $target, $allow_blank, $label)

	local $clean = StringStripWS($value, $STR_STRIP_ENDS)

	if $clean = "" then
		if not $allow_blank then
			DisplayTooltipMessage("KeyBind: " & $key & " accepts a key name.", 2000, $TIP_TITLE)
			return false
		endif
		if $current then HotKeySet($current)
		$current = ""
		IniWrite($ini_path, $my_name, $key, "")
		DisplayTooltipMessage($label & " disabled.", 2000, $TIP_TITLE)
		RefreshTrayFor($key)
		if $suspended = $OFF then SetHotKeys()
		return true
	endif

	local $conflict = GetSystemHotkeyConflict($clean, $key, $current)
	if IsArray($conflict) then
		DisplayTooltipMessage("KeyBind: '" & $clean & "' is already assigned to " & $conflict[1] & " (" & $conflict[0] & "). The previous " & $label & " is unchanged.", 2000, $TIP_TITLE)
		debug("System hotkey refused: '" & $clean & "' already assigned to " & $conflict[1] & " (" & $conflict[0] & ").", @ScriptLineNumber, 1)
		return false
	endif

	local $old = $current
	if $old then HotKeySet($old)

	if not HotKeySet($clean, $target) then
		if $old then HotKeySet($old, $target)
		local $kept = $old
		if $kept = "" then $kept = "disabled"
		DisplayTooltipMessage("KeyBind: could not use '" & $clean & "', keeping " & $kept & ".", 2000, $TIP_TITLE)
		return false
	endif

	$current = $clean
	IniWrite($ini_path, $my_name, $key, $clean)
	DisplayTooltipMessage($label & " is " & $clean & ".", 2000, $TIP_TITLE)
	RefreshTrayFor($key)
	if $suspended = $OFF then SetHotKeys()
	return true
endfunc



; Delay for sendkey_delay, sendkeydown_delay, mouse_delay commands
; (0-1000 [millisecond]). $notify shows the result tooltip; GUI callers
; pass false to stay silent.
;
func SetSystemDelay($value, byref $current, $key, $label, $option, $notify = true)

	local $clean = StringStripWS($value, $STR_STRIP_ENDS)

	if not StringIsInt($clean) or not NumberInRange(Int($clean), 0, 1000) then
		if $notify then DisplayTooltipMessage("KeyBind: " & $key & " accepts a whole number 0-1000.", 2000, $TIP_TITLE)
		return false
	endif

	$current = Int($clean)
	AutoItSetOption($option, $current)
	IniWrite($ini_path, $my_name, $key, $current)
	if $notify then DisplayTooltipMessage($label & " is " & $current & "ms.", 2000, $TIP_TITLE)

	return true
endfunc




; Main loop pause from KeyBind(loop_delay|..). Whole milliseconds 10-250.
; Applies live on the next pass, saves to the ini, reports the value.
;
func SetLoopDelay($value)
	local $clean = StringStripWS($value, $STR_STRIP_ENDS)

	if not StringIsInt($clean) or not NumberInRange(Int($clean), $LOOP_DELAY_MIN, $LOOP_DELAY_MAX) then
		DisplayTooltipMessage("KeyBind: loop_delay accepts a whole number 10-250.", 2000, $TIP_TITLE)
		return false
	endif

	$loop_delay = Int($clean)
	IniWrite($ini_path, $my_name, "loop_delay", $loop_delay)
	DisplayTooltipMessage("Loop delay is " & $loop_delay & "ms.", 2000, $TIP_TITLE)

	return true
endfunc



; Sets the amount of diagnostic output for KeyBind or its report server.
; Takes off or a whole number 0-10 and an optional debug_level or
; server_debug_level key; reads ini_path and my_name. Returns false on an
; invalid key/value or failed save, leaving live settings unchanged; true
; after saving and applying the level. ApplyOptionValue() updates the
; corresponding live level, Options controls and, for KeyBind diagnostics,
; the tray menu. KeyBind() calls this; omitting the key selects debug_level.
func SetDebugLevel($value, $key="debug_level")
	if $key <> "debug_level" and $key <> "server_debug_level" then return false
	local $clean = StringLower(StringStripWS($value, $STR_STRIP_ENDS))
	if $clean <> "off" and (not StringIsInt($clean) or not NumberInRange(Number($clean), 0, 10)) then
		DisplayTooltipMessage("KeyBind: " & $key & " accepts off or a whole number 0-10.", 2000, $TIP_TITLE)
		return false
	endif
	local $changes[]
	$changes[$key] = $clean
	if not SaveIniSectionChanges($my_name, $changes) then
		DisplayTooltipMessage("KeyBind: could not save " & $key & ".", 2000, $TIP_TITLE)
		return false
	endif
	ApplyOptionValue($key, $clean)
	DisplayTooltipMessage(($key = "server_debug_level" ? "Server debug level" : "Debug level") & " is " & $clean & ".", 2000, $TIP_TITLE)
	return true
endfunc



; Master mouse position scheme: KeyBind(mouse|..).
; "absolute", "relative", "window" or FAIL!
;
func SetMousePosScheme($value)
	local $clean = StringLower(StringStripWS($value, $STR_STRIP_ENDS))
	switch $clean
		case "absolute", "relative", "window"
			$mouse_pos_scheme = $clean
			IniWrite($ini_path, $my_name, "mouse_pos_scheme", $clean)
			DisplayTooltipMessage("Mouse positions are " & $clean & ".", 2000, $TIP_TITLE)
			return true
	endswitch
	DisplayTooltipMessage("KeyBind: mouse_pos_scheme accepts absolute, relative or window.", 2000, $TIP_TITLE)
	return false
endfunc



; Plain number setting for KeyBind() commands. Validates $min-$max, stores live
; $current scaled (trigger_rate keeps milliseconds, saves seconds), saves
; the value as given, reports it. A $max below $min means no upper bound, and
; the notice says so.
;
func SetSystemNumber($value, byref $current, $key, $label, $min, $max, $scale, $unit)
	local $clean = StringStripWS($value, $STR_STRIP_ENDS)
	local $range = $min & "-" & $max
	if $max < $min then $range = $min & " or more"
	if not (StringIsInt($clean) or StringIsFloat($clean)) or Number($clean) < $min or ($max >= $min and Number($clean) > $max) then
		DisplayTooltipMessage("KeyBind: " & $key & " accepts a number " & $range & " " & $unit & ".", 2000, $TIP_TITLE)
		return false
	endif
	$current = Number($clean) * $scale
	IniWrite($ini_path, $my_name, $key, $clean)
	DisplayTooltipMessage($label & " is " & $clean & " " & $unit & ".", 2000, $TIP_TITLE)
	return true
endfunc




; SystemPathKind()
;
; Send it your preference key and it returns the type of file/folder chooser
; required, so we know what filters to set.
;
func SystemPathKind($key)
	switch $key
		; Any setting requiring a directory, put them in here.
		case "scripts_dir"
			return "folder"
		; For settings that require a valid *.exe (program).
		case "editor", "log_viewer"
			return "program"
		; Plain files, each with their own picker heading and filter.
		case "info_file", "color_report_file"
			return "file"
	endswitch
	; Anything else, aka. regular file.
	return "file"
endfunc



; File or folder path for KeyBind() commands. Must not be blank. Folders
; and programs must exist, files must not be existing folders; KeyBind creates
; missing output files itself, but a folder of the same name would prevent this.
;
; Puts the *resolved* path into the live setting, saves the *original* text so
; @tokens keep working; shows the resolved path in a mini-notification.
;
func SetSystemPath($value, byref $current, $key, $label)

	local $clean = StringStripWS($value, $STR_STRIP_ENDS)
	if $clean = "" then
		DisplayTooltipMessage("KeyBind: " & $key & " requires a file or folder path.", 2000, $TIP_TITLE)
		return false
	endif

	local $resolved = DeTokenizeString(FixPathSlashes($clean))

	switch SystemPathKind($key)
		case "folder"
			if not IsDir($resolved) then
				DisplayTooltipMessage("KeyBind: " & $key & " requires an existing folder.", 2000, $TIP_TITLE)
				return false
			endif
		case "program"
			if not FileExists($resolved) or IsDir($resolved) or StringLower(GetExtension($resolved)) <> "exe" then
				DisplayTooltipMessage("KeyBind: " & $key & " requires an existing exe program.", 2000, $TIP_TITLE)
				return false
			endif
		case else
			if IsDir($resolved) then
				DisplayTooltipMessage("KeyBind: " & $key & " requires a file path, not a folder.", 2000, $TIP_TITLE)
				return false
			endif
	endswitch

	local $changes[]
	$changes[$key] = $clean
	if not SaveIniSectionChanges($my_name, $changes) then
		DisplayTooltipMessage("KeyBind: could not save " & $key & ".", 2000, $TIP_TITLE)
		return false
	endif
	$current = $resolved
	DisplayTooltipMessage($label & " is " & $current & ".", 2000, $TIP_TITLE)
	RefreshTrayFor($key)

	return true
endfunc



; Random seed expression from KeyBind(seed|..). Any non-blank value goes: only
; Execute() at point of use can judge it. Sets, saves, tells you.
;
func SetRandomSeed($value)
	local $clean = StringStripWS($value, $STR_STRIP_ENDS)
	if $clean = "" then
		DisplayTooltipMessage("KeyBind: random_seed requires an expression.", 2000, $TIP_TITLE)
		return false
	endif
	$random_seed = $clean
	IniWrite($ini_path, $my_name, "random_seed", $clean)
	DisplayTooltipMessage("Random seed is " & $clean & ".", 2000, $TIP_TITLE)
	return true
endfunc



; Idle ignore list from KeyBind(idle|..). Any string goes, even blank (clears
; the list); LoadIdleIgnore() skips bad regexes itself. Saves first, so the
; loader picks up the new value, then reports the count.
;
func SetIdleIgnore($value)
	local $clean = StringStripWS($value, $STR_STRIP_ENDS)
	IniWrite($ini_path, $my_name, "idle_ignore", $clean)
	LoadIdleIgnore()
	if $idle_ignore_patterns[0] then
		DisplayTooltipMessage("Idle ignore list has " & $idle_ignore_patterns[0] & " patterns.", 2000, $TIP_TITLE)
	else
		DisplayTooltipMessage("Idle ignore list is empty.", 2000, $TIP_TITLE)
	endif
	return true
endfunc



; Start with Windows from KeyBind(startup|on|off). Only explicit on or off
; values pass. CheckStartupLink() saves the choice and syncs the tray;
; enabling pops the elevation type chooser. Only works when @Compiled.
;
; Returns true when the startup state changes.
;
func SetStartupWindows($value)
	local $clean = StringLower(StringStripWS($value, $STR_STRIP_ENDS))
	local $new_state = $STATE_INVALID
	if $clean <> "" and not IsToggleWord($clean) then $new_state = ParseCommandBool($clean)
	if $new_state = $STATE_INVALID then
		DisplayTooltipMessage("KeyBind: start_with_windows accepts on or off.", 2000, $TIP_TITLE)
		return false
	endif
	if not @Compiled then
		DisplayTooltipMessage("KeyBind: start_with_windows requires a compiled program.", 2000, $TIP_TITLE)
		return false
	endif
	if not CheckStartupLink($new_state) then
		DisplayTooltipMessage("Start with Windows unchanged.", 2000, $TIP_TITLE)
		return false
	endif
	DisplayTooltipMessage("Start with Windows is " & Human($start_with_windows) & ".", 2000, $TIP_TITLE)
	return true
endfunc



; Script file association from KeyBind(associate|on|off). Only explicit on or
; off values pass. Sets the global and tray, then applies the Explorer entries.
; requires a compiled program for the live apply.
; Returns true when the value stores and applies.
;
func SetAssociateKCFiles($value)
	local $clean = StringLower(StringStripWS($value, $STR_STRIP_ENDS))
	local $new_state = $STATE_INVALID
	if $clean <> "" and not IsToggleWord($clean) then $new_state = ParseCommandBool($clean)
	if $new_state = $STATE_INVALID then
		DisplayTooltipMessage("KeyBind: associate_kc_files accepts on or off.", 2000, $TIP_TITLE)
		return false
	endif
	$associate_kc_files = $new_state
	SaveTrayPref($tray_toggle_associate_kc_files, $associate_kc_files, "associate_kc_files")
	SyncOptionCheckbox("associate_kc_files", $associate_kc_files)
	if not @Compiled then
		DisplayTooltipMessage("KeyBind: associate_kc_files requires a compiled program.", 2000, $TIP_TITLE)
		return false
	endif
	AssociateKCFiles()
	DisplayTooltipMessage(".kc script file association is " & Human($associate_kc_files) & ".", 2000, $TIP_TITLE)
	return true
endfunc



; Maximum debug log size from KeyBind(maxlog|..). Zero means unlimited, anything
; at or above zero stores, in megabytes. Shares the number worker with no upper
; bound.
;
; Returns true on success.
;
func SetMaxLogSize($value)
	return SetSystemNumber($value, $max_log_size, "max_log_size", "Max log size", 0, -1, 1, "MiB")
endfunc



; Saves an explicit on/off preference and updates its existing tray item.
; Takes the value, current state by reference, tray ID, INI key and label.
; SetSystemBool() reads ini_path/my_name, validates, saves, assigns the live
; state and reports the result. Returns false on invalid input or a failed
; save; true after success and checking the tray item when its ID is nonzero.
; KeyBind() tray-setting handlers share this worker.
func SetTrayBool($value, byref $current, $tray, $key, $label)
	if not SetSystemBool($value, $current, $key, $label) then return false
	if $tray then TrayItemSetState($tray, $current)
	return true
endfunc



; Color report destination from KeyBind() commands. Takes the explicit on or off
; value, then syncs the sample-report tray item the same way the tray toggle
; does. Returns true when the value stores.
;
func SetColorReportToFile($value)
	local $clean = StringLower(StringStripWS($value, $STR_STRIP_ENDS))
	local $new_state = $STATE_INVALID
	if $clean <> "" and not IsToggleWord($clean) then $new_state = ParseCommandBool($clean)
	if $new_state = $STATE_INVALID then
		DisplayTooltipMessage("KeyBind: color_report_to_file accepts on or off.", 2000, $TIP_TITLE)
		return false
	endif
	$color_report_to_file = $new_state
	if $color_report_to_file = $ON then
		TrayItemSetState($tray_toggle_open_report_on_sample, $TRAY_ENABLE)
		TrayItemSetText($tray_toggle_open_report_on_sample, "Open Report File On Sampling")
	else
		TrayItemSetState($tray_toggle_open_report_on_sample, $TRAY_DISABLE)
		TrayItemSetText($tray_toggle_open_report_on_sample, "Report Saved To ClipBoard")
	endif
	SaveTrayPref($tray_toggle_color_report_to_file, $color_report_to_file, "color_report_to_file")
	DisplayTooltipMessage("Color Report to File is " & Human($color_report_to_file) & ".", 2000, $TIP_TITLE)
	return true
endfunc



; Scripts folder from KeyBind(scripts|..). The folder must already exist; output
; files may not exist yet, but this folder must. Checks existence, then shares
; the path worker for the set, save and notice. Returns true when the folder
; exists.
;
func SetScriptsDir($value)
	local $clean = StringStripWS($value, $STR_STRIP_ENDS)
	if $clean = "" then
		DisplayTooltipMessage("KeyBind: scripts_dir requires a folder path.", 2000, $TIP_TITLE)
		return false
	endif
	local $resolved = DeTokenizeString(FixPathSlashes($clean))
	if not FileExists($resolved) or not IsDir($resolved) then
		DisplayTooltipMessage("KeyBind: scripts folder not found.", 2000, $TIP_TITLE)
		return false
	endif
	return SetSystemPath($value, $scripts_dir, "scripts_dir", "Scripts folder")
endfunc



; Editor or log viewer from KeyBind(edit|..). The detokenized path must name an
; existing file; bare names relying on the system path fail here. Saves the
; tokenized path so the value stays portable. The runtime reads the ini per use,
; so the change takes effect immediately.
;
; Returns true when the file exists.
;
func SetEditorPath($value, $key, $label)
	local $clean = StringStripWS($value, $STR_STRIP_ENDS)
	if $clean = "" then
		DisplayTooltipMessage("KeyBind: " & $key & " requires a program path.", 2000, $TIP_TITLE)
		return false
	endif
	local $resolved = DeTokenizeString(FixPathSlashes($clean))
	if not FileExists($resolved) or IsDir($resolved) or StringLower(GetExtension($resolved)) <> "exe" then
		DisplayTooltipMessage("KeyBind: " & $key & " requires an existing exe program.", 2000, $TIP_TITLE)
		return false
	endif
	IniWrite($ini_path, $my_name, $key, TokenizeString(FixPathSlashes($clean)))
	DisplayTooltipMessage($label & " is " & $resolved & ".", 2000, $TIP_TITLE)
	return true
endfunc



; Saves task definitions, define markers or voice test text without running it.
; Takes the value, preference key and notification label; reads $ini_path and
; $my_name. Trims end whitespace, writes the preference and shows a tooltip.
; Blank values are accepted. Returns true even if the INI write fails.
func SetSystemTask($value, $key, $label)
	local $clean = StringStripWS($value, $STR_STRIP_ENDS)
	IniWrite($ini_path, $my_name, $key, $clean)
	if $clean = "" then
		DisplayTooltipMessage($label & " is none.", 2000, $TIP_TITLE)
	else
		DisplayTooltipMessage($label & " stored.", 2000, $TIP_TITLE)
	endif
	return true
endfunc



; Saves a definition or web-search URL only when it has a lookup target.
; Reads the URL value, preference key, label and $LOOKUP_TOKEN. Writes the
; scheme-free value to $ini_path in $my_name and reports it with a tooltip.
; Returns false for an invalid template or failed write, true after saving.
; Full HTTPS and bare forms are accepted; other schemes are rejected.
; KeyBind() URL-setting commands call this.
func SetLookupUrl($value, $key, $label)
	local $clean = LookupUrlText($value)
	if not DefineUrlValid($clean) then
		DisplayTooltipMessage("KeyBind: " & $key & ". " & $LOOKUP_URL_REQUIREMENTS, 2000, $TIP_TITLE)
		return false
	endif
	if not IniWrite($ini_path, $my_name, $key, $clean) then return false
	DisplayTooltipMessage($label & " is " & $clean & ".", 2000, $TIP_TITLE)
	return true
endfunc



; Date format from KeyBind(datefmt|..). Any non-blank value stores; the notice
; shows the expanded date so a typo shows at once. Saves it to the ini and
; reports the pattern plus the result.
;
; Returns true on success.
;
func SetDateFormat($value)
	local $clean = StringStripWS($value, $STR_STRIP_ENDS)
	if $clean = "" then
		DisplayTooltipMessage("KeyBind: date_format requires a valid format.", 2000, $TIP_TITLE)
		return false
	endif
	IniWrite($ini_path, $my_name, "date_format", $clean)
	DisplayTooltipMessage("Date format is " & $clean & " (" & GetUserDate($ini_path, $my_name, "date_format") & ").", 2000, $TIP_TITLE)
	return true
endfunc




; Persist-only on/off switch for KeyBind() settings the runtime reads fresh
; itself, so no live global exists here. Shares the bool worker with a discard
; global.
;
; Returns true on success.
;
func SetSystemFlag($value, $key, $label)
	local $discard
	return SetSystemBool($value, $discard, $key, $label)
endfunc




; Saves one partial font change using the preference loader's checks.
; Takes a pipe-separated specification and dialog_font or inputbox_font key.
; Reads ini_path, my_name, configeditor_open and the two font button IDs.
; "-" and omitted fields retain the loaded saved/default values. Returns true
; after an atomic settings save or an all-skipped request, false for an
; unknown key, invalid field, uninstalled font or failed save. Saves one complete specification
; under the requested key; creates no other preference. Reports failures and
; success through a tooltip, and refreshes the open Options font button tip.
; Existing windows keep their font; newly created controls read the setting.
func SetSystemFont($value, $key)
	local $fallback, $button, $label
	switch $key
		case "dialog_font"
			$fallback = $DIALOG_FONT_DEFAULT
			$button = $butt_dialog_font
			$label = "Dialog font"
		case "inputbox_font"
			$fallback = $INPUTBOX_FONT_DEFAULT
			$button = $butt_input_font
			$label = "Input font"
		case else
			return false
	endswitch
	local $font = ReadFontPrefs($key, $fallback, $ini_path, $my_name, $value)
	local $invalid = @error, $changed_fields = @extended
	if $invalid then
		local $requirements[5] = ["at most four fields: name|size|weight|attribute", "a nonempty font name", _
			"a size from " & $FONT_PREFS_MIN_SIZE & " to " & $FONT_PREFS_MAX_SIZE & " points", "an integer weight from " & $FW_THIN & " to " & $FW_HEAVY, _
			"attributes 0, 2, 4, 6, 8, 10, 12 or " & $FONT_PREFS_ATTRIBUTES]
		DisplayTooltipMessage("KeyBind: " & $key & " requires " & $requirements[$changed_fields] & ". Use - to retain a field.", 2000, $TIP_TITLE)
		return false
	endif
	if $changed_fields = 0 then return true
	local $faces = FontChooserListFaces(), $face_index = -1
	if IsArray($faces) then $face_index = _ArraySearch($faces, $font[0], 1)
	if $face_index < 1 then
		DisplayTooltipMessage("KeyBind: " & $key & " requires an installed font name.", 2000, $TIP_TITLE)
		return false
	endif
	$font[0] = $faces[$face_index]
	local $spec = FontChooserFormatSpec($font[0], $font[1], $font[2], $font[3])
	local $changes[]
	$changes[$key] = $spec
	if not SaveIniSectionChanges($my_name, $changes) then
		DisplayTooltipMessage("KeyBind: could not save " & $key & ".", 2000, $TIP_TITLE)
		return false
	endif
	if $configeditor_open then SyncFontButton($button, $key, $fallback)
	local $font_description = $font[0] & " " & $font[1] & "pt"
	switch $font[2]
		case $FW_THIN
			$font_description &= " Thin"
		case $FW_EXTRALIGHT
			$font_description &= " Extra Light"
		case $FW_LIGHT
			$font_description &= " Light"
		case $FW_MEDIUM
			$font_description &= " Medium"
		case $FW_SEMIBOLD
			$font_description &= " Semibold"
		case $FW_BOLD
			$font_description &= " Bold"
		case $FW_EXTRABOLD
			$font_description &= " Extra Bold"
		case $FW_HEAVY
			$font_description &= " Heavy"
		case else
			if $font[2] <> $FW_NORMAL then $font_description &= " Weight " & $font[2]
	endswitch
	if BitAND($font[3], $GUI_FONTITALIC) then $font_description &= " Italic"
	if BitAND($font[3], $GUI_FONTUNDER) then $font_description &= " Underline"
	if BitAND($font[3], $GUI_FONTSTRIKE) then $font_description &= " Strikeout"
	DisplayTooltipMessage($label & " is " & $font_description & ".", 2000, $TIP_TITLE)
	return true
endfunc


; Selects an installed speech voice so a misspelled name cannot silently
; use a different voice. Takes a name or case-insensitive substring; blank
; selects the first installed voice, matching Speak(). Reads ini_path and
; my_name. Returns false without saving when no voice matches, enumeration
; fails or saving fails; true after saving the full matched name, reloading
; speech preferences and updating the tray voice selection. Does not speak
; or interrupt current speech. KeyBind() calls this for speech_default_voice.
func SetSpeechVoice($value)
	local $clean = StringStripWS($value, $STR_STRIP_ENDS)
	local $voices = GetSpeechVoices()
	local $selected = ""
	if IsArray($voices) then
		for $i = 1 to $voices[0]
			if $clean = "" or StringInStr($voices[$i], $clean) then
				$selected = $voices[$i]
				exitloop
			endif
		next
	endif
	if $selected = "" then
		DisplayTooltipMessage("KeyBind: speech_default_voice requires an installed speech voice name or matching part of one.", 2000, $TIP_TITLE)
		return false
	endif
	local $changes[]
	$changes["speech_default_voice"] = $selected
	if not SaveIniSectionChanges($my_name, $changes) then
		DisplayTooltipMessage("KeyBind: could not save speech_default_voice.", 2000, $TIP_TITLE)
		return false
	endif
	ApplyOptionValue("speech_default_voice", $selected)
	DisplayTooltipMessage("Speech voice is " & $selected & ".", 2000, $TIP_TITLE)
	return true
endfunc



; Saves a non-blank text preference without applying live changes.
; Takes the value, INI key and notification label; reads ini_path and
; my_name. Trims surrounding whitespace and preserves unrelated INI
; content and encoding. Returns true after saving and reporting the value,
; false for blank input or a failed save. KeyBind() callers apply any
; required live changes after success; other callers read it on next use.
func SetSystemText($value, $key, $label)
	local $clean = StringStripWS($value, $STR_STRIP_ENDS)
	if $clean = "" then
		DisplayTooltipMessage("KeyBind: " & $key & " requires a value.", 2000, $TIP_TITLE)
		return false
	endif
	local $changes[]
	$changes[$key] = $clean
	if not SaveIniSectionChanges($my_name, $changes) then
		DisplayTooltipMessage("KeyBind: could not save " & $key & ".", 2000, $TIP_TITLE)
		return false
	endif
	DisplayTooltipMessage($label & " is " & $clean & ".", 2000, $TIP_TITLE)
	return true
endfunc




; Saves a whole-number preference after checking its permitted range.
; Takes a value, INI key, notification label, minimum, unit and optional
; maximum; reads ini_path and my_name. An omitted maximum allows any value
; at least the minimum. Returns true after saving, false for invalid input
; or a failed save. Preserves unrelated INI content and reports the result
; in a tooltip. KeyBind() callers apply any required live changes.
func SetPersistedNumber($value, $key, $label, $min, $unit, $max=default)
	local $clean = StringStripWS($value, $STR_STRIP_ENDS)
	local $range = $min & " or more"
	if $max <> default then $range = $min & " to " & $max
	if not StringIsInt($clean) or Number($clean) < $min or ($max <> default and Number($clean) > $max) then
		DisplayTooltipMessage("KeyBind: " & $key & " accepts a whole number " & $range & ".", 2000, $TIP_TITLE)
		return false
	endif
	local $changes[]
	$changes[$key] = $clean
	if not SaveIniSectionChanges($my_name, $changes) then
		DisplayTooltipMessage("KeyBind: could not save " & $key & ".", 2000, $TIP_TITLE)
		return false
	endif
	local $shown = $clean
	if $unit <> "" then $shown &= " " & $unit
	DisplayTooltipMessage($label & " is " & $shown & ".", 2000, $TIP_TITLE)
	return true
endfunc




;
; KeyBind() command Macro Recorder settings.
;
; Only understands two words per key:
;
;		record_coords: "absolute" and "window"
;		record_hotkeys: "embed" and "raw"
;
; Any other word fails. Reloads the recorder prefs so the changes take effect
; immediately.
;
; Returns true on success.
;
func SetRecorderWord($value, $key, $word1, $word2, $label)
	local $clean = StringLower(StringStripWS($value, $STR_STRIP_ENDS))
	if $clean <> $word1 and $clean <> $word2 then
		DisplayTooltipMessage("KeyBind: " & $key & " accepts " & $word1 & " or " & $word2 & ".", 2000, $TIP_TITLE)
		return false
	endif
	IniWrite($ini_path, $my_name, $key, $clean)
	RecorderLoadPrefs()
	DisplayTooltipMessage($label & " is " & $clean & ".", 2000, $TIP_TITLE)
	return true
endfunc



; Recorder on/off switch from KeyBind() commands. Empty, toggle and unknown
; words all fail. Saves value to ini, reloads the recorder prefs so the change
; takes effect immediately, reports the state.
;
; Returns true on success.
;
func SetRecorderBool($value, $key, $label)
	if not SetSystemFlag($value, $key, $label) then return false
	RecorderLoadPrefs()
	return true
endfunc









func _______________________TRAY_AND_TOGGLES()
endfunc




; The system tray menu.
; With no main GUI, this has to be pretty comprehensive.
;
func MakeTray()

	debug("MakeTray()   -------------------------------------------------->", @ScriptLineNumber, 3)

	DestroyTray()

	local $hotkey_string

	$tray_about_box = TrayCreateItem("About " & $my_name & @TAB & "v" & $VERSION)
	TrayItemSetOnEvent(-1, "DoAboutBox")

	debug("$debug_level: " & $debug_level, @ScriptLineNumber, 2)

	if $debug_level then
		TrayCreateItem("")
		TrayCreateItem(":: DEBUG mode enabled. Level: " & $debug_level & "::")	; ɘ ₿ 				ƉϵьƲʛ ൩౦Ժҽ Ƹɳ̦Əβլҿɖ
		TrayItemSetOnEvent(-1, "OpenDebugLog")
	endif

	CreateCountDownTrayItems()

	TrayCreateItem("")

	$tray_tools = TrayCreateMenu("Tools..")

		$hotkey_string = FindUserHotKey("MagPicker(")
		TrayCreateItem("Activate Mag/Color Picker.." & $hotkey_string, $tray_tools)
		TrayItemSetOnEvent(-1, "Mag")

		$hotkey_string = FindUserHotKey("ColorReport(")
		$tray_toggle_enable_color_report = TrayCreateItem("Enable Color Report" & $hotkey_string, $tray_tools)
		TrayItemSetOnEvent(-1, "TrayToggleColorReport")
		TrayItemSetState(-1, $create_color_report)

		$tray_open_color_report = TrayCreateItem("Open Color Report", $tray_tools)
		TrayItemSetOnEvent(-1, "TrayOpenColorReport")
		if not FileExists($color_report_file) then TrayItemSetState(-1, $TRAY_DISABLE)

		TrayCreateItem("", $tray_tools)

		$hotkey_string = FindUserHotKey("Dimensions(")
		TrayCreateItem("Pluck Window Dimensions.." & $hotkey_string, $tray_tools)
		TrayItemSetOnEvent(-1, "DimensionPlucker")

		TrayCreateItem("", $tray_tools)

		$hotkey_string = FindUserHotKey("CountDown()")
		TrayCreateItem("CountDown Timer" & $hotkey_string, $tray_tools)
		TrayItemSetOnEvent(-1, "TrayCountDown")

		TrayCreateItem("", $tray_tools)

		$hotkey_string = FindUserHotKey("Schedules(")
		$tray_schedules_enabled = TrayCreateItem("Schedules Enabled" & $hotkey_string, $tray_tools)
		TrayItemSetState(-1, $schedules_enabled)
		TrayItemSetOnEvent(-1, "TrayToggleSchedules")

		TrayCreateItem("", $tray_tools)

		$hotkey_string = FindUserHotKey("Triggers(")
		$tray_toggle_do_triggers = TrayCreateItem("Triggers Enabled" & $hotkey_string, $tray_tools)
		TrayItemSetOnEvent(-1, "TrayToggleTriggers")
		$tray_toggle_do_window_triggers = TrayCreateItem("Window Triggers Enabled", $tray_tools)
		TrayItemSetOnEvent(-1, "TrayToggleWindowTriggers")
		$tray_toggle_do_system_triggers = TrayCreateItem("System Triggers Enabled", $tray_tools)
		TrayItemSetOnEvent(-1, "TrayToggleSystemTriggers")
		$tray_toggle_do_clipboard_triggers = TrayCreateItem("ClipBoard Triggers Enabled", $tray_tools)
		TrayItemSetOnEvent(-1, "TrayToggleClipBoardTriggers")
		SyncTriggersTray()

		TrayCreateItem("", $tray_tools)

		$hotkey_string = FindUserHotKey("Sentinels(")
		$tray_toggle_do_sentinel = TrayCreateItem("Sentinels Enabled" & $hotkey_string, $tray_tools)
		TrayItemSetOnEvent(-1, "TrayToggleSentinel")
		TrayItemSetState(-1, $do_sentinel)

		$hotkey_string = FindUserHotKey("ResetSequence(")
		TrayCreateItem("Reset Renaming Sequence Count" & $hotkey_string, $tray_tools)
		TrayItemSetOnEvent(-1, "TrayResetSequenceCount")

		TrayCreateItem("", $tray_tools)

		$tray_toggle_associate_kc_files = TrayCreateItem("Associate .kc files", $tray_tools)
		TrayItemSetOnEvent(-1, "TrayToggleAssociateKCFiles")

		$tray_toggle_start_with_windows = TrayCreateItem("Start with Windows", $tray_tools)
		TrayItemSetOnEvent(-1, "TrayToggleStartWithWindows")

		if @Compiled then
			TrayItemSetState($tray_toggle_associate_kc_files, $associate_kc_files)
			TrayItemSetState($tray_toggle_start_with_windows, $start_with_windows)
		else
			TrayItemSetState($tray_toggle_associate_kc_files, $TRAY_DISABLE)
			TrayItemSetState($tray_toggle_start_with_windows, $TRAY_DISABLE)
		endif

		TrayCreateItem("", $tray_tools)

		$hotkey_string = FindUserHotKey("EditIniFile(")
		TrayCreateItem("Edit KeyBind.ini.." & $hotkey_string, $tray_tools)
		TrayItemSetOnEvent(-1, "EditIniFile")

		$hotkey_string = FindUserHotKey("OpenDataDir(")
		TrayCreateItem("Open KeyBind data folder.." & $hotkey_string, $tray_tools)
		TrayItemSetOnEvent(-1, "OpenDataDir")

		$hotkey_string = FindUserHotKey("OpenTempDir(")
		TrayCreateItem("Open KeyBind temp folder.." & $hotkey_string, $tray_tools)
		TrayItemSetOnEvent(-1, "OpenTempDir")

	TrayCreateItem("")

	local $tray_server = TrayCreateMenu("Server..")
	local $report_labels[6] = ["App Usage", "HotKeys", "Triggers", "Sentinels", "Schedules", "Show All Reports"]
	local $report_commands[6] = ["AppUsage(", "Report(HotKeys)", "Report(Triggers)", "Report(Sentinels)", "Report(Schedules)", "Report(all)"]
	local $report_controls[6] = ["Usage(", "HotKeyControl(report", "TriggerControl(report", "SentinelControl(report", "ScheduleControl(report", ""]
	for $report = 0 to UBound($report_labels)-1
		if $report = 1 or $report = UBound($report_labels)-1 then TrayCreateItem("", $tray_server)
		$hotkey_string = FindReportHotKey($report_commands[$report], $report_controls[$report])
		$tray_report_items[$report] = TrayCreateItem($report_labels[$report] & $hotkey_string, $tray_server)
		TrayItemSetOnEvent(-1, "OpenTrayReport")
	next
	TrayCreateItem("", $tray_server)
	$tray_toggle_server_enabled = TrayCreateItem("Enable KeyBind Server", $tray_server)
	TrayItemSetState(-1, $server_enabled)
	TrayItemSetOnEvent(-1, "TrayToggleServerEnabled")

	TrayCreateItem("")

	$tray_import_export = TrayCreateMenu("Import/Export..")

		TrayCreateItem("Import HotKeys", $tray_import_export)
		TrayItemSetOnEvent(-1, "ImportTrayHotKeys")

		TrayCreateItem("Import Triggers", $tray_import_export)
		TrayItemSetOnEvent(-1, "ImportTrayTriggers")

		TrayCreateItem("Import Schedules", $tray_import_export)
		TrayItemSetOnEvent(-1, "ImportKeyBindSchedules")

		TrayCreateItem("Import Sentinels", $tray_import_export)
		TrayItemSetOnEvent(-1, "ImportTraySentinels")

		TrayCreateItem("Import Scripts", $tray_import_export)
		TrayItemSetOnEvent(-1, "ImportTrayScripts")

		TrayCreateItem("Import Anything", $tray_import_export)
		TrayItemSetOnEvent(-1, "ImportTrayAnything")

		TrayCreateItem("", $tray_import_export)

		TrayCreateItem("Export HotKeys", $tray_import_export)
		TrayItemSetOnEvent(-1, "ExportTrayHotKeys")

		TrayCreateItem("Export Triggers", $tray_import_export)
		TrayItemSetOnEvent(-1, "ExportTrayTriggers")

		TrayCreateItem("Export Schedules", $tray_import_export)
		TrayItemSetOnEvent(-1, "ExportAllSchedules")

		TrayCreateItem("Export Scripts", $tray_import_export)
		TrayItemSetOnEvent(-1, "ExportTrayScripts")

		TrayCreateItem("Export Everything", $tray_import_export)
		TrayItemSetOnEvent(-1, "ExportTrayEverything")

		TrayCreateItem("", $tray_import_export)

		TrayCreateItem("Export Everything as Zip", $tray_import_export)
		TrayItemSetOnEvent(-1, "ExportTrayEverythingZip")

	TrayCreateItem("")

	$tray_scripts_menu = TrayCreateMenu("Scripts..")
	DigToMenu($scripts_dir, $scripts_dir, $tray_scripts_menu, "kc")

	TrayCreateItem("")

	local $tray_color_value_formats = TrayCreateMenu("Color Output..")

		if IsArray($color_output_formats) and $color_output_formats[0] then
			$tray_toggle_color_add_prefix = TrayCreateItem("Use prefix", $tray_color_value_formats)
			TrayItemSetOnEvent(-1, "TrayToggleColorPrefix")
			TrayItemSetState(-1, $color_add_prefix)

			TrayCreateItem("", $tray_color_value_formats)

			for $i = 1 to $color_output_formats[0]
				TrayCreateItem($color_output_formats[$i], $tray_color_value_formats)
				TrayItemSetOnEvent(-1, "TraySwitchColorFormat")
				if $color_output_formats[$i] = $picker_color_format then TrayItemSetState(-1, $ON)
			next

			TrayCreateItem("", $tray_color_value_formats)

			$hotkey_string = FindUserHotKey("CopyColor(")
			$tray_toggle_color_to_clipboard = TrayCreateItem("Copy sampled color to ClipBoard" & $hotkey_string, $tray_color_value_formats)
			TrayItemSetOnEvent(-1, "TrayToggleCopyColor")
			TrayItemSetState(-1, $color_to_clipboard)

			TrayCreateItem("", $tray_color_value_formats)

			$hotkey_string = FindUserHotKey("ColorReport(")
			$tray_toggle_create_color_report = TrayCreateItem("Create color report" & $hotkey_string, $tray_color_value_formats)
			TrayItemSetOnEvent(-1, "TrayToggleColorReport")
			TrayItemSetState(-1, $create_color_report)

			$tray_toggle_color_report_to_file = TrayCreateItem("Save color report to file", $tray_color_value_formats)
			TrayItemSetOnEvent(-1, "TrayToggleColorReportToFile")
			TrayItemSetState(-1, $color_report_to_file)

			$tray_toggle_open_report_on_sample = TrayCreateItem("Open report file on sampling", $tray_color_value_formats)
			TrayItemSetOnEvent(-1, "TrayToggleOpenReport")
			TrayItemSetState(-1, $open_report_on_sample)

			if $color_report_to_file = $OFF then
				TrayItemSetState(-1, $TRAY_DISABLE)
				TrayItemSetText(-1, "Report Saved To ClipBoard")
			endif
		endif

	TrayCreateItem("")

	local $tray_voices = TrayCreateMenu("Speech..")

		$hotkey_string = FindUserHotKey("StopSpeaking(")
		$tray_stop_speaking = TrayCreateItem("Stop Speaking!" & $hotkey_string, $tray_voices)
		TrayItemSetOnEvent(-1, "StopSpeaking")

		TrayCreateItem("", $tray_voices)
		local $voices = GetSpeechVoices()

		if $voices <> -1 then
			for $i = 1 to $voices[0]
				TrayCreateItem($voices[$i], $tray_voices)
				TrayItemSetOnEvent(-1, "TrayChangeSpeechVoice")
				if $speech_default_voice = $voices[$i] then TrayItemSetState(-1, $TRAY_CHECKED)
			next
		endif

	TrayCreateItem("")

	$hotkey_string = FindUserHotKey("Silence(")
	TrayCreateItem("Silence!" & $hotkey_string)
	TrayItemSetOnEvent(-1, "Silence")

	TrayCreateItem("")

	$hotkey_string = FindUserHotKey("ConfigEditor(")
	TrayCreateItem("Config Editor.." & $hotkey_string)
	TrayItemSetOnEvent(-1, "TrayOpenKeyBindConfig")

	TrayCreateItem("")

	$hotkey_string = FindUserHotKey("Options(")
	TrayCreateItem("Options (in browser)" & $hotkey_string)
	TrayItemSetOnEvent(-1, "CommandOptions")

	TrayCreateItem("")

	$hotkey_string = HotKeyToTrayString($record_hotkey)
	$tray_record_toggle = TrayCreateItem("Record .kc script.." & $hotkey_string)
	TrayItemSetOnEvent(-1, "RecorderToggle")
	RecorderSyncTrayText()

	TrayCreateItem("")

	$hotkey_string = FindUserHotKey("Suspend(")
	$tray_toggle_suspended = TrayCreateItem("Suspend KeyBind" & $hotkey_string)
		TrayItemSetOnEvent(-1, "TrayToggleSuspendKeyBind")
	TrayItemSetState(-1, $suspended)
	if $suspended = $ON then TraySetState($TRAY_ICONSTATE_FLASH)

	TrayCreateItem("")

	$hotkey_string = HotKeyToTrayString($abort_hotkey)
	TrayCreateItem("Abort and reload" & $hotkey_string)
	TrayItemSetOnEvent(-1, "AbortKeyBind")

	TrayCreateItem("")

	$hotkey_string = FindUserHotKey("Reload(")
	TrayCreateItem("Reload" & $hotkey_string)
	TrayItemSetOnEvent(-1, "TrayDoReload")

	TrayCreateItem("")

	$hotkey_string = FindUserHotKey("Quit(")
	TrayCreateItem("Exit" & $hotkey_string)
	TrayItemSetOnEvent(-1, "TrayDoQuit")

	; All done with menu items.

	TraySetIcon($me_app, 0)
	TraySetToolTip($my_name & $MSG_LF & "Left-click to suspend/resume KeyBind's operation" & $MSG_LF & "Right-click to bring up the tray menu.")
	TraySetOnEvent($TRAY_EVENT_SECONDARYDOWN, "CaptureExplorerTraySelection")
	TraySetOnEvent($TRAY_EVENT_PRIMARYDOWN, "TrayToggleSuspendKeyBind") ; left-click
	TraySetOnEvent($TRAY_EVENT_MOUSEOVER, "ActivateEditorWindow") ; hover
	TraySetClick(8) ; right-click to bring up the menu
	TraySetState($TRAY_ICONSTATE_SHOW)
endfunc


; Selects a report or opens the report chooser from a Report() command.
; Takes the complete command, trims its argument and matches the first two
; characters without case sensitivity: ho, tr, se, sc or al. Empty opens
; the chooser; al opens HotKeys, Triggers, Sentinels and Schedules in order,
; the same four the report chooser offers.
; Returns the single report's HTML path, or the chooser's true/false result.
; All returns true if every report opens, false otherwise, continuing after
; failures. Invalid selections return false with @error 1. Reads no selection
; globals; OpenReport() and ShowReportChooser() read their own runtime state.
func CommandReport($command)
	TrimCommandLine($command, true)
	local $selection = StringLower(StringLeft(StringStripWS($command, $STR_STRIP_ENDS), 2))
	if $selection = "" then return ShowReportChooser()
	local $prefixes[4] = ["ho", "tr", "se", "sc"]
	if $selection = "al" then
		local $opened = true
		for $index = 1 to UBound($prefixes)
			if not OpenReport($index) then $opened = false
		next
		return $opened
	endif
	for $index = 0 to UBound($prefixes)-1
		if $selection = $prefixes[$index] then return OpenReport($index+1)
	next
	return SetError(1, 0, false)
endfunc


; Offers five report buttons without blocking KeyBind's main event loop.
; Reads/writes GUI_report_chooser and report_chooser_buttons. Returns true
; after opening or activating the existing chooser, false with @error 1 for
; window creation failure or 2 for button creation failure. Buttons reuse
; OpenReport() after closing the chooser. Close or Escape also calls
; CloseReportChooser(). Reads its saved position from ini_path/my_name through
; DialogRecallPos(); the fixed client dimensions do not use saved size.
func ShowReportChooser()
	if $GUI_report_chooser and WinExists($GUI_report_chooser) then
		WinActivate($GUI_report_chooser)
		return true
	endif
	local $spot = DialogRecallPos($REPORT_CHOOSER_TITLE, $ini_path, $my_name)
	local $report_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $report_ratio = $report_face[1]/8.5
	local $report_m = Int(10*$report_ratio)
	local $report_button_h = Int(22*$report_ratio), $report_row_h = Int(28*$report_ratio)
	local $report_col_w = Int(115*$report_ratio), $report_col_x = Int(125*$report_ratio), $report_full_w = Int(240*$report_ratio)
	$GUI_report_chooser = GUICreate($REPORT_CHOOSER_TITLE, Int(260*$report_ratio), Int(98*$report_ratio), $spot[0], $spot[1], BitOr($WS_CAPTION, $WS_SYSMENU))
	GUISetFont($report_face[1], $report_face[2], $report_face[3], $report_face[0], $GUI_report_chooser)
	if not $GUI_report_chooser then return SetError(1, 0, false)
	local $coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $labels[5] = ["All Reports", "HotKeys", "Triggers", "Sentinels", "Schedules"]
	for $button = 1 to UBound($labels)
		local $index = Mod($button, UBound($labels))
		local $row = $index = 0 ? 2 : Int(($index-1)/2)
		local $left = $report_m+($index > 0 and Mod($index, 2) = 0 ? $report_col_x : 0)
		$report_chooser_buttons[$index] = GUICtrlCreateButton($labels[$index], $left, $report_m+($row*$report_row_h), $index = 0 ? $report_full_w : $report_col_w, $report_button_h)
		if not $report_chooser_buttons[$index] then
			CloseReportChooser()
			AutoItSetOption("GUICoordMode", $coord_mode)
			return SetError(2, 0, false)
		endif
		GUICtrlSetOnEvent($report_chooser_buttons[$index], "OpenReportChooserSelection")
		GUICtrlSetTip($report_chooser_buttons[$index], $index = 0 ? "Open all four control reports and close this window." : _
			"Open the " & $labels[$index] & " report and close this window.")
	next
	GUICtrlSetState($report_chooser_buttons[0], $GUI_FOCUS)
	local $close = GUICtrlCreateDummy()
	GUICtrlSetOnEvent($close, "CloseReportChooser")
	local $accelerators[1][2] = [["{ESC}", $close]]
	GUISetAccelerators($accelerators, $GUI_report_chooser)
	GUISetOnEvent($GUI_EVENT_CLOSE, "CloseReportChooser", $GUI_report_chooser)
	AutoItSetOption("GUICoordMode", $coord_mode)
	GUISetState(@SW_SHOW, $GUI_report_chooser)
	return true
endfunc


; Releases the report chooser so Report() can create it again.
; Reads/writes GUI_report_chooser and report_chooser_buttons. Takes no input;
; returns false when no chooser is registered, true after deleting its window
; and clearing its IDs. Saves its position through DialogSavePos() under
; REPORT_CHOOSER_TITLE in ini_path/my_name. Called by report selection, window
; close, Escape and creation failure.
func CloseReportChooser()
	if not $GUI_report_chooser then return false
	DialogSavePos($REPORT_CHOOSER_TITLE, WinGetPos($GUI_report_chooser), $ini_path, $my_name)
	GUIDelete($GUI_report_chooser)
	$GUI_report_chooser = 0
	for $index = 0 to UBound($report_chooser_buttons)-1
		$report_chooser_buttons[$index] = 0
	next
	return true
endfunc


; Opens the report selected by one of the chooser's five buttons.
; Reads GUI_CtrlID and report_chooser_buttons; takes no parameters and returns
; OpenReport()'s HTML path or false for individual reports, or CommandReport()'s
; boolean result for All reports. Unknown control IDs return false. Saves
; position and closes the chooser before report generation or browser launch.
; GUICtrlSetOnEvent() requires this zero-argument entry.
func OpenReportChooserSelection()
	for $index = 0 to UBound($report_chooser_buttons)-1
		if @GUI_CtrlID = $report_chooser_buttons[$index] then
			CloseReportChooser()
			if $index = 0 then return CommandReport("Report(all)")
			return OpenReport($index)
		endif
	next
	return false
endfunc


; Opens one report for the tray, Report() command or report chooser.
; Indices 0 through 4 select App Usage, HotKeys, Triggers, Sentinels and
; Schedules respectively. Returns the existing report command's HTML path
; or false with its error codes; an unknown index returns false. Each report
; starts or renews the shared HTTP listener; with the server disabled the
; static file opens directly. Reads no selection globals and saves no
; Options preferences.
func OpenReport($report_index)
	switch $report_index
		case 0
			return CommandAppUsage("")
		case 1
			return HotKeyControl("report")
		case 2
			return TriggerControl("report")
		case 3
			return SentinelControl("report")
		case 4
			return ScheduleControl("report")
	endswitch
	return false
endfunc


; Opens reports selected from the tray without requiring the Options window.
; Reads TRAY_ID and tray_report_items; delegates single selections to
; OpenReport(), returning its HTML path or false. Show all reports calls
; the four control reports in menu order and returns true only when every
; report opens; a failure does not prevent later reports opening. Unknown
; tray IDs return false.
func OpenTrayReport()
	for $report = 0 to UBound($tray_report_items)-1
		if @TRAY_ID <> $tray_report_items[$report] then continueloop
		if $report < UBound($tray_report_items)-1 then return OpenReport($report)
		local $opened = true
		for $index = 1 to UBound($tray_report_items)-2
			if not OpenReport($index) then $opened = false
		next
		return $opened
	next
	return false
endfunc




; Wipe the tray.
func DestroyTray()
	TraySetState($TRAY_ICONSTATE_HIDE)

	for $i = 0 to 999 ; Tell me a better way! No, really.
		TrayItemDelete($i)
	next
endfunc




; User switched something from the tray menu.
;
func ColorReport(byref $command)

	local $set_state = GetOnOffState($command)
	if $set_state = $STATE_INVALID then return false
	if $set_state = $STATE_NO_CHANGE then return true

	if $set_state = $STATE_TOGGLE then
		$create_color_report = GetToggledState($create_color_report)
	else
		$create_color_report = $set_state
	endif

	SaveTrayPref($tray_toggle_create_color_report, $create_color_report, "create_color_report")
	TrayItemSetState($tray_toggle_enable_color_report, $create_color_report)
	DisplayTooltipMessage("Create Color Report is " & Human($create_color_report) & ".", 2000, $TIP_TITLE)
	return true
endfunc




func TrayToggleColorReport()
	local $command = "ColorReport(toggle)"
	ColorReport($command)
endfunc



; Opens the saved color report in its registered viewer. Reads
; color_report_file; shows a notice when no report has been written yet.
; Returns true after opening, false with the notice instead.
func TrayOpenColorReport()
	if not FileExists($color_report_file) then
		DisplayTooltipMessage("No color report has been written yet.", 2000, $TIP_TITLE)
		return false
	endif
	ShellExecute($color_report_file)
	return true
endfunc




; Toggles whether sampling opens the color report.
; Used by the tray menu with tooltip confirmation.
;
func TrayToggleOpenReport()
	TogglePref($open_report_on_sample)
	SaveTrayPref($tray_toggle_open_report_on_sample, $open_report_on_sample, "open_report_on_sample")
	DisplayTooltipMessage("Open Report on Sample is " & Human($open_report_on_sample) & ".", 2000, $TIP_TITLE)
	return true
endfunc




func TrayToggleCopyColor()
	local $command = "CopyColor(toggle)"
	CopyColor($command)
endfunc




; Toggles the color prefix in sampled color output.
; Used by the tray menu with tooltip confirmation.
;
func TrayToggleColorPrefix()
	TogglePref($color_add_prefix)
	SaveTrayPref($tray_toggle_color_add_prefix, $color_add_prefix, "color_add_prefix")
	DisplayTooltipMessage("Color Prefix is " & Human($color_add_prefix) & ".", 2000, $TIP_TITLE)
	return true
endfunc


; Flips the KeyBind server master switch from the tray KeyBind Server menu. Reads and
; writes server_enabled and its preference; stops the listener when turning
; off, restarts an Always on server when turning on. Rebuilds the tray for
; the checkmark. Reports still generate while off, as static local files.
func TrayToggleServerEnabled()
	$server_enabled = $server_enabled = $ON ? $OFF : $ON
	IniWriteCheckBoxValue($ini_path, $my_name, "server_enabled", $server_enabled)
	if $server_enabled = $OFF then
		ServerStop()
	elseif $server_always_on = $ON then
		if not ServerStart() then _
			DisplayTooltipMessage("KeyBind server could not start on port " & $server_port & ". Check the port in Options.", 5000, $TIP_TITLE)
	endif
	RefreshTrayFor("server_enabled")
endfunc


func TrayToggleTriggers()
	local $command = "Triggers(toggle)"
	Triggers($command)
endfunc




func TrayToggleWindowTriggers()
	local $command = "Triggers(toggle|window)"
	Triggers($command)
endfunc




func TrayToggleSystemTriggers()
	local $command = "Triggers(toggle|system)"
	Triggers($command)
endfunc




func TrayToggleClipBoardTriggers()
	local $command = "Triggers(toggle|clipboard)"
	Triggers($command)
endfunc




; Sets copy color behavior from on, off or toggle task text.
; Used by CopyColor tasks with tray and tooltip feedback.
;
func CopyColor(byref $command)

	local $set_state = GetOnOffState($command)
	if $set_state = $STATE_INVALID then return false
	if $set_state = $STATE_NO_CHANGE then return true

	if $set_state = $STATE_TOGGLE then
		$color_to_clipboard = GetToggledState($color_to_clipboard)
	else
		$color_to_clipboard = $set_state
	endif

	SaveTrayPref($tray_toggle_color_to_clipboard, $color_to_clipboard, "color_to_clipboard")
	DisplayTooltipMessage("Copy Color to ClipBoard is " & Human($color_to_clipboard) & ".", 2000, $TIP_TITLE)
	return true
endfunc




; Toggles color reports between file and clipboard targets.
; Used by the tray menu; enables the matching open option.
;
func TrayToggleColorReportToFile()

	if $color_report_to_file = $ON then
		$color_report_to_file = $OFF
		TrayItemSetState($tray_toggle_open_report_on_sample, $TRAY_DISABLE)
		TrayItemSetText($tray_toggle_open_report_on_sample, "Report Saved To ClipBoard")
	else
		$color_report_to_file = $ON
		TrayItemSetState($tray_toggle_open_report_on_sample, $TRAY_ENABLE)
		TrayItemSetText($tray_toggle_open_report_on_sample, "Open Report File On Sampling")
	endif

	DisplayTooltipMessage("Color Report to File is " & Human($color_report_to_file) & ".", 2000, $TIP_TITLE)
	SaveTrayPref($tray_toggle_color_report_to_file, $color_report_to_file, "color_report_to_file")
	return true
endfunc




; Master and per-type trigger switches.
;	Triggers(on|off|toggle)			-> the master switch, all types at once.
;	Triggers(off|window|system)		-> named types only, master untouched.
;	Triggers(clipboard|on)			-> a single type.
; Unknown type names change nothing and return false.
func Triggers(byref $command)

	local $inner = $command
	TrimCommandLine($inner, true)

	local $bits = StringSplit($inner, "|")
	local $state_word = ""
	if $bits[0] >= 1 then $state_word = $bits[1]

	local $set_state
	if $state_word = "-" then
		$set_state = $STATE_NO_CHANGE
	elseif $state_word = "" or IsToggleWord($state_word) then
		$set_state = $STATE_TOGGLE
	else
		$set_state = ParseCommandBool($state_word)
	endif

	if $set_state = $STATE_INVALID then return false
	if $set_state = $STATE_NO_CHANGE then return NotifyTriggersState()

	; No names: the master switch, as always.
	if $bits[0] <= 1 then
		SetMasterTriggers($set_state)
		return NotifyTriggersState()
	endif

	; Every name must exist, or nothing changes.
	for $i = 2 to $bits[0]
		if TriggerTypeName($bits[$i]) = "" then return SetError(2, 0, false)
	next

	for $i = 2 to $bits[0]
		SetTriggerType(TriggerTypeName($bits[$i]), $set_state)
	next
	return NotifyTriggersState()
endfunc




; Canonical trigger type name (window, system or clipboard).
; Anything else returns an empty string.
func TriggerTypeName($name)
	switch StringLower($name)
		case "window"
			return "window"
		case "system"
			return "system"
		case "clipboard"
			return "clipboard"
	endswitch
	return ""
endfunc




; True when a trigger type is effectively firing, that is, the
; master switch and the type's own switch are both on.
func TriggerTypeFiring($type)
	if $do_triggers <> $ON then return false
	switch $type
		case "window"
			return $do_window_triggers = $ON
		case "system"
			return $do_system_triggers = $ON
		case "clipboard"
			return $do_clipboard_triggers = $ON
	endswitch
	return false
endfunc




; Applies the trigger master switch without changing category choices.
; Takes ON, OFF or STATE_TOGGLE and an optional preference-save flag. Reads
; and updates do_triggers; compares each category before and after the change
; to call its existing stop/start transition only when effective firing
; changes. Refreshes the foreground watcher and tray. Returns no value.
; Tray and Triggers() calls save by default; KeyBind() saves first and passes
; false to avoid a second preference write.
func SetMasterTriggers($set_state, $save_pref=true)
	local $was_window = TriggerTypeFiring("window")
	local $was_system = TriggerTypeFiring("system")
	local $was_clipboard = TriggerTypeFiring("clipboard")

	if $set_state = $STATE_TOGGLE then
		$do_triggers = GetToggledState($do_triggers)
	else
		$do_triggers = $set_state
	endif

	if $was_window and not TriggerTypeFiring("window") then StopTriggerType("window")
	if $was_system and not TriggerTypeFiring("system") then StopTriggerType("system")
	if $was_clipboard and not TriggerTypeFiring("clipboard") then StopTriggerType("clipboard")
	if not $was_window and TriggerTypeFiring("window") then StartTriggerType("window")
	if not $was_system and TriggerTypeFiring("system") then StartTriggerType("system")
	if not $was_clipboard and TriggerTypeFiring("clipboard") then StartTriggerType("clipboard")

	if $save_pref then SaveTrayPref($tray_toggle_do_triggers, $do_triggers, "do_triggers")
	SyncForegroundWatcher()
	RefreshTrayFor("triggers")
endfunc




; Applies one trigger category without changing the master switch.
; Takes window, system or clipboard, ON/OFF/STATE_TOGGLE and an optional
; preference-save flag. Reads and updates that category global and compares
; effective firing before and after the change to run its stop/start
; transition only when needed. Refreshes the foreground watcher and tray.
; Returns no value. Existing callers save by default; KeyBind() saves first
; and passes false to avoid a second preference write.
func SetTriggerType($type, $set_state, $save_pref=true)
	local $was_firing = TriggerTypeFiring($type)

	switch $type
		case "window"
			if $set_state = $STATE_TOGGLE then
				$do_window_triggers = GetToggledState($do_window_triggers)
			else
				$do_window_triggers = $set_state
			endif
			if $save_pref then SaveTrayPref($tray_toggle_do_window_triggers, $do_window_triggers, "do_window_triggers")
		case "system"
			if $set_state = $STATE_TOGGLE then
				$do_system_triggers = GetToggledState($do_system_triggers)
			else
				$do_system_triggers = $set_state
			endif
			if $save_pref then SaveTrayPref($tray_toggle_do_system_triggers, $do_system_triggers, "do_system_triggers")
		case "clipboard"
			if $set_state = $STATE_TOGGLE then
				$do_clipboard_triggers = GetToggledState($do_clipboard_triggers)
			else
				$do_clipboard_triggers = $set_state
			endif
			if $save_pref then SaveTrayPref($tray_toggle_do_clipboard_triggers, $do_clipboard_triggers, "do_clipboard_triggers")
	endswitch

	if $was_firing and not TriggerTypeFiring($type) then StopTriggerType($type)
	if not $was_firing and TriggerTypeFiring($type) then StartTriggerType($type)
	SyncForegroundWatcher()
	RefreshTrayFor("triggers")
endfunc




; A type just stopped firing. System queues are dropped outright;
; a disabled type must not act on anything, old or new.
func StopTriggerType($type)
	if $type = "system" then
		ReDim $pending_system_events[1]
		$pending_system_events[0] = 0
	endif
endfunc




; A Trigger just started firing. Poll baselines return to their
; startup values, so the first check records state instead
; of firing on anything that happened while disabled.
func StartTriggerType($type)
	switch $type
		case "window"
			$last_seen_handle = ""
		case "system"
			$last_network_connected = ""
			$bluetooth_baseline_done = false
			$last_display_signature = ""
			$last_audio_signature = ""
			$last_wifi_ssid = "?"
			$display_check_timer = 0
			$audio_check_timer = 0
			$wifi_check_timer = 0
			$idle_last_input = -1
			ReDim $idle_fired_triggers[1]
			$idle_fired_triggers[0] = 0
			ReDim $process_watch_names[1]
			$process_watch_names[0] = 0
			ReDim $process_watch_running[1]
			$process_watch_running[0] = 0
			InvalidateSystemTriggerUsage()
	endswitch
endfunc




; Grey the per-type tray items while the master switch is off.
func SyncTriggersTray()
	if $do_triggers = $ON then
		TrayItemSetState($tray_toggle_do_window_triggers, BitOR($do_window_triggers, $TRAY_ENABLE))
		TrayItemSetState($tray_toggle_do_system_triggers, BitOR($do_system_triggers, $TRAY_ENABLE))
		TrayItemSetState($tray_toggle_do_clipboard_triggers, BitOR($do_clipboard_triggers, $TRAY_ENABLE))
	else
		TrayItemSetState($tray_toggle_do_window_triggers, BitOR($do_window_triggers, $TRAY_DISABLE))
		TrayItemSetState($tray_toggle_do_system_triggers, BitOR($do_system_triggers, $TRAY_DISABLE))
		TrayItemSetState($tray_toggle_do_clipboard_triggers, BitOR($do_clipboard_triggers, $TRAY_DISABLE))
	endif
	TrayItemSetState($tray_toggle_do_triggers, $do_triggers)
endfunc




; Shows a tooltip summary of all trigger on and off states.
; Used after trigger toggles from tray or tasks.
;
func NotifyTriggersState()
	if $do_triggers <> $ON then
		DisplayTooltipMessage("Triggers are " & Human($do_triggers) & ".", 2000, $TIP_TITLE)
		return true
	endif

	local $summary = "Triggers (window " & Human($do_window_triggers) & ", system " & Human($do_system_triggers) & ", "
	$summary &= "clipboard " & Human($do_clipboard_triggers) & ")."
	DisplayTooltipMessage($summary, 2000, $TIP_TITLE)
	return true
endfunc




; Reloads window triggers and resyncs the foreground watcher.
; Used after edits, imports and suspend changes. preserve_enabled=true keeps
; the type switch unchanged when the last definition is removed.
;
func ReloadWindowTriggers($preserve_enabled=false)
	GetWindowTriggers($preserve_enabled)
	$last_seen_handle = ""
	SyncForegroundWatcher()
endfunc




; Remove the completed wait before running its continuation, which may Wait()
; again. Restore the interrupted caller's identity when the continuation returns.
func ResumeCommandQueue(byref $queue)
	local $parent_trigger = $current_trigger
	RemoveCommandQueue($queue[0])
	$current_trigger = $queue[0]
	local $clip_state
	if $queue[2] then $clip_state = PushClipData($queue[3])
	local $before_queue_sequence = GetClipBoardSequence()
	local $result = DoAction($queue[1], false, 1, $queue[$QUEUE_RESULT_EXPLORER])
	local $error = @Error
	local $extended = @Extended
	local $after_queue_sequence = GetClipBoardSequence()
	if $queue[2] and $after_queue_sequence <> $before_queue_sequence then $self_clipboard_sequence = $after_queue_sequence
	if $queue[2] then PopClipData($clip_state)
	$current_trigger = $parent_trigger
	return SetError($error, $extended, $result)
endfunc




func TrayResetSequenceCount()
	return ResetSequenceCount(1)
endfunc






; Sets the sequence counter from a task number, at least one.
; Used by sequence task commands with tooltip feedback.
;
func ResetSequenceCount($command)

	debug("ResetSequenceCount()   ---------------------------------------->", @ScriptLineNumber, 3)

	TrimCommandLine($command)
	$command = Int($command)
	if $command < 1 then $command = 1
	$sequence_count = $command
	DisplayTooltipMessage("Sequence Count Reset to: " & $sequence_count, 1500, $TIP_TITLE)
	return true
endfunc




; Applies suspend from on, off or toggle task text.
; Used by Suspend task commands.
;
func Suspend(byref $command)

	local $set_state = GetOnOffState($command)
	if $set_state = $STATE_INVALID then return false
	if $set_state = $STATE_NO_CHANGE then return true

	if $set_state = $STATE_TOGGLE then
		SetSuspended(GetToggledState($suspended))
	else
		SetSuspended($set_state)
	endif

	return true
endfunc




; Flips suspension on or off from the tray menu.
; Used by the tray suspend toggle.
;
func TrayToggleSuspendKeyBind()
	local $set_state = $OFF
	if $suspended = $OFF then $set_state = $ON
	SetSuspended($set_state)
endfunc




; Applies suspension with hooks, icon and optional pref save.
; Used by all suspend and resume paths.
;
func SetSuspended($set_state, $save_pref=true)

	debug("SetSuspended()   ---------------------------------------------->", @ScriptLineNumber, 3)

	if $set_state = $OFF then
		$suspended = $OFF
		SetHotKeys()
		TraySetState($TRAY_ICONSTATE_STOPFLASH)
		DisplayTooltipMessage("Suspension is lifted!", 1500, $TIP_TITLE)
	else
		$suspended = $ON
		UnSetHotKeys()
		TraySetState($TRAY_ICONSTATE_FLASH)
		DisplayTooltipMessage("OPERATIONS SUSPENDED!", 1500, "KeyBind Warning")
	endif

	if $save_pref then IniWriteCheckBoxValue($ini_path, $my_name, "suspended", $suspended)
	RefreshTrayFor("suspended")
	debug("$suspended: =>" & Human($suspended) & "<=", @ScriptLineNumber, 2)
endfunc




; Applies the color format clicked in the tray menu.
; Used by the tray; rebuilds the menu to show the choice.
;
func TraySwitchColorFormat()
	local $new_color_format = TrayItemGetText(@TRAY_ID)
	if not SetColorOutputFormat($new_color_format, true) then return false
	RefreshTrayFor("color_format")
endfunc




; Saves the speech voice chosen from the tray menu.
; Used by the tray; rebuilds the menu to show the choice.
;
func TrayChangeSpeechVoice()
	local $user_voice = TrayItemGetText(@TRAY_ID)
	$speech_default_voice = $user_voice
	IniWrite($ini_path, $my_name, "speech_default_voice", $user_voice)
	RefreshTrayFor("speech_voice")
endfunc




; Toggles .kc script file association on or off.
; Used by the tray menu with tooltip confirmation.
;
func TrayToggleAssociateKCFiles()
	debug("TrayToggleAssociateKCFiles()   -------------------------------->", @ScriptLineNumber, 3)
	TogglePref($associate_kc_files)
	SaveTrayPref($tray_toggle_associate_kc_files, $associate_kc_files, "associate_kc_files")
	SyncOptionCheckbox("associate_kc_files", $associate_kc_files)
	AssociateKCFiles()
	DisplayTooltipMessage(".kc script file association is " & Human($associate_kc_files) & ".", 2000, $TIP_TITLE)
endfunc




; Set or UnSet the script file association.
;
func AssociateKCFiles()

	if not @Compiled then return false

	debug("AssociateKCFiles()   ------------------------------------------>", @ScriptLineNumber, 3)

	local $user_editor = DeTokenizeString(KeyBindIniRead($ini_path, $my_name, "editor", "notepad.exe"))
	SetExplorerContextMenu($my_name, "kc", $associate_kc_files, true, "Run The Script", "KeyBind Commands File", "", @ScriptFullPath, $doc_icon & "," & $doc_icon_index)
	SetExplorerContextMenu($my_name, "kc", $associate_kc_files, false, "Edit KeyBind Script|Edit", "", "", $user_editor)
endfunc




; Toggle the start-with-windows.
;
func TrayToggleStartWithWindows()
	if not @Compiled then return false
	debug("TrayToggleStartWithWindows()   -------------------------------->", @ScriptLineNumber, 3)
	local $set_state = $ON
	if $start_with_windows = $ON then $set_state = $OFF
	return CheckStartupLink($set_state)
endfunc




func TrayOpenKeyBindConfig()
	$open_configeditor = true
endfunc




; The funky Config Editor.
; We create a new, simple, tray menu for this - prevent user doing stuff that
; will simply queue. Opening the editor ends in reload() anyway.
;
func OpenKeyBindConfig()

	debug("OpenKeyBindConfig()   ----------------------------------------->", @ScriptLineNumber, 3)

	; Mouse input stays live while the editor is open; per-dialog pauses
	; still suspend and resume around their own loops.

	$open_configeditor = true
	TraySetState($TRAY_ICONSTATE_HIDE)
	DestroyTray()
	TrayCreateItem("KeyBind" & @TAB & "v" & $VERSION)
	TrayCreateItem("Config Editor" & @TAB & "v" & $config_version)
	TrayCreateItem("")
	TrayCreateItem("Deletion History")
	TrayItemSetOnEvent(-1, "ShowDeletionHistory")
	TraySetOnEvent($TRAY_EVENT_MOUSEOVER, "ActivateEditorWindow") ; Hover
	TraySetToolTip($my_name & $MSG_LF & "Left-click to suspend/resume KeyBind's operation" & $MSG_LF & "Right-click / Hover to bring the Config Editor to the front.")
	TraySetState($TRAY_ICONSTATE_SHOW)
	if $hover_to_show = $OFF then $always_on_top = $ON
	KeyBindConfig()
	; KeyBind will now reload.
endfunc







func ______________________IMPORT_AND_EXPORT()
endfunc



; Select ini file(s) to import settings from. "Anything" takes every setting the
; file contains: HotKeys and triggers through ImportIniFile(), Sentinels through
; ImportSentinels(), schedules through ImportSchedules(). The typed imports
; take only their own kind.
;

func ImportTrayAnything()
	Import()
endfunc

func ImportTrayHotKeys()
	Import($HOTKEY)
endfunc

func ImportTrayTriggers()
	Import($ALL_TRIGGERS)
endfunc

func ImportTraySentinels()
	Import($SENTINEL)
endfunc

func ImportKeyBindSchedules()
	Import("Schedules")
endfunc



; Copy chosen .kc files into the scripts folder, asking where they go and what
; to do with name clashes. The tray menu is rebuilt so new scripts show up.
;
func ImportTrayScripts()
	debug("ImportTrayScripts()   ------------------------------------------->", @ScriptLineNumber, 3)
	local $seq_opened = BeginHookSeq()
	local $last_import_dir = KeyBindIniRead($ini_path, $my_name, "last_import_dir", @MyDocumentsDir)
	local $picked = FileOpenDialog("Choose script files to import..", $last_import_dir, "KeyBind Scripts (*.kc)", 7)
	if @error or not $picked then
		EndHookSeq($seq_opened)
		return false
	endif
	local $files = StringSplit($picked, "|")
	local $base_dir = ""
	local $start = 1
	if $files[0] > 1 then
		$base_dir = $files[1] & "\"
		$start = 2
		IniWrite($ini_path, $my_name, "last_import_dir", $files[1])
	else
		IniWrite($ini_path, $my_name, "last_import_dir", GetParent($files[1]))
	endif
	local $dest_choice = AskScriptDest()
	if $dest_choice = "" then
		EndHookSeq($seq_opened)
		return false
	endif
	local $dest_dir = $scripts_dir
	if $dest_choice = "folder" then
		local const $DIALOG_W = 380
		local $folder_name = CorzFancyInputBox("New script folder", "Name for the new folder inside your scripts folder:", "", "", $DIALOG_W)
		if @error then
			EndHookSeq($seq_opened)
			return false
		endif
		$folder_name = StringRegExpReplace($folder_name, '[\\/:*?"<>|]', "")
		$folder_name = StringStripWS($folder_name, $STR_STRIP_ENDS)
		if not $folder_name or $folder_name = "." or $folder_name = ".." then
			EndHookSeq($seq_opened)
			return false
		endif
		$dest_dir = $scripts_dir & "\" & $folder_name
		DirCreate($dest_dir)
	endif
	local $imported = 0
	for $i = $start to $files[0]
		if ImportScriptFile($base_dir & $files[$i], $dest_dir) then $imported += 1
	next
	RefreshTrayFor("imports")
	if $imported then MessageON($TIP_TITLE, $imported & " script(s) imported.", 2000)
	EndHookSeq($seq_opened)
	return $imported > 0
endfunc


; Where imported scripts go. Returns "main", "folder" or "" when closed with X.
;
func AskScriptDest()
	local $choices[3] = [2, "Drop in main script folder", "Create a new folder"]
	local $choice = UserDialog("Import Scripts", "Where do you want your script files placed?", $choices, _
					default, default, 0, true, false, true, $HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, _
					$ini_path, $my_name, true, true, "shell32.dll", 24, IsHWnd($GUI_configeditor) ? $GUI_configeditor : 0)
	switch $choice
		case 1
			return "main"
		case 2
			return "folder"
	endswitch
	return ""
endfunc


; Copy one script file into the destination folder. Name clashes offer
; overwrite, automatic rename or skip, with an option to remember the
; choice for the rest of the imports.
;
func ImportScriptFile($source_path, $dest_dir)
	local $file_name = Basename($source_path)
	if not FileExists($dest_dir & "\" & $file_name) then return FileCopy($source_path, $dest_dir & "\" & $file_name)
	local $choices[4] = [3, "Skip", "Rename automatically", "Overwrite"]
	local $action = UserDialog("Script already exists?", "A file named ''" & $file_name & "'' already exists in that folder." & _
					@LF & @LF & "Overwrite it, rename the new file, or skip it?", $choices, default, default, 0, true, true, true, _
					$HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, $ini_path, $my_name, true, true, "shell32.dll", -237, IsHWnd($GUI_configeditor) ? $GUI_configeditor : 0, 3)
	if $action = "" or $action = 1 then return false
	if $action = 2 then $file_name = UniqueScriptName($dest_dir, $file_name)
	return FileCopy($source_path, $dest_dir & "\" & $file_name, $FLAG_OVERWRITE)
endfunc


; First free "name (2).kc" style name in the destination folder.
;
func UniqueScriptName($dest_dir, $file_name)
	local $stem = RemoveExtension(Basename($file_name))
	local $ext = GetExtension($file_name)
	local $i = 2
	while FileExists($dest_dir & "\" & $stem & " (" & $i & ")." & $ext)
		$i += 1
	wend
	return $stem & " (" & $i & ")." & $ext
endfunc




; Imports settings from chosen ini files by import type.
; Used by tray import items; rebuilds hooks, tray, watchers.
;
func Import($type=false)

	debug("Import()   ---------------------------------------------------->", @ScriptLineNumber, 3)

	local $seq_opened = BeginHookSeq()
	local $last_import_dir = KeyBindIniRead($ini_path, $my_name, "last_import_dir", @MyDocumentsDir)

	; User can select multiple files. !
	local $user_import_file = FileOpenDialog( "Choose a file to import from..", $last_import_dir, "KeyBind Settings (*.ini)", 7)
	if @error or $user_import_file = "" then
		EndHookSeq($seq_opened)
		return false
	endif

	$user_import_file = StringSplit($user_import_file, "|")
	IniWrite($ini_path, $my_name, "last_import_dir", Getparent($user_import_file[1]))

	local $import_parent = IsHWnd($GUI_configeditor) ? $GUI_configeditor : 0
	local $imported = false

	for $i = 1 to $user_import_file[0]
		switch $type
			case "Schedules"
				if ImportSchedules($user_import_file[$i], $import_parent) then $imported = true

			case $HOTKEY
				if ImportIniFile($user_import_file[$i], false, $HOTKEY, $import_parent) then $imported = true

			case $ALL_TRIGGERS
				if ImportIniFile($user_import_file[$i], false, $ALL_TRIGGERS, $import_parent) then
					$imported = true
					GetWindowTriggers()
				endif

			case $SENTINEL
				if ImportSentinels($user_import_file[$i], $import_parent) then $imported = true

			case else
				if ImportIniFile($user_import_file[$i], false, false, $import_parent) then
					$imported = true
					GetWindowTriggers()
				endif
				if ImportSchedules($user_import_file[$i], $import_parent) then $imported = true
		endswitch
	next

	if not $imported then
		EndHookSeq($seq_opened)
		return false
	endif

	UnSetHotKeys()
	SyncForegroundWatcher()

	RefreshTrayFor("imports")
	SetHotKeys(true)
	EndHookSeq($seq_opened)
	return true
endfunc




; Title and CLASS information about the window under the mouse.
; Text the tip copies over is put back when the tip is dismissed.
;
func ShowWindowInfoTip()

	debug("ShowWindowInfoTip()   ----------------------------------------->", @ScriptLineNumber, 3)

	if $capslock_info <> $ON then return
	HotKeySet("{CAPSLOCK}")
	SendWait("{CAPSLOCK toggle}")
	if $capslock_info = $ON and $suspended = $OFF then HotKeySet("{CAPSLOCK}", "ShowWindowInfoTip")

	if $info_tip_showing then
		DismissWindowInfoTip()
	else
		local $aMousePos
		$info_tip_showing = true
		debug("ShowWindowInfoTip (..) " , @ScriptLineNumber, 4)
		$aMousePos = MouseGetPos()
		local $hWin = GetWindowUnderMouse($aMousePos[0],$aMousePos[1])
		debug("Got info for: " & $hWin, @ScriptLineNumber, 2)

		if $hWin <> $old_win then
			local $this_info = "ACTIVE Window: " & $MSG_LF& "Title: " & WinGetTitle($hWin) & $MSG_LF & "CLASS: " & _WinAPI_GetClassName($hWin) ; TODO size and position info
			if $capslock_info = $ON then ToolTip($this_info)
			FileWrite($info_file, "Window Capture @ " & GetUserDate() & " " & @Hour & ":" & @Min & ":" & @Sec & $LOG_LF & $this_info & $LOG_LF & $LOG_LF)
			if $copy_window_info = $ON then
				$window_info_clip = ClipGet()
				$window_info_last = $this_info
				ClipPut($this_info)
			endif
			$old_win = $hWin
		endif
	endif
endfunc




; Closes Window Info and restores the previous clipboard text when its current
; contents still match the captured text. Clears the saved clipboard text,
; capture text and visibility flag. Returns no explicit value.
func DismissWindowInfoTip()
	debug("DestroyWindowInfoTip (..) " , @ScriptLineNumber, 4)
	if $capslock_info = $ON then ToolTip("")
	if $window_info_clip <> "" and ClipGet() = $window_info_last then ClipPut($window_info_clip)
	$window_info_clip = ""
	$window_info_last = ""
	$info_tip_showing = false

endfunc




func __________________________KEYBIND_SCRIPTS()
endfunc




; Script file sent on the command-line.
; Add script path to queue file, remove line when run
;
func ProcessRunScripts()

	debug("ProcessRunScripts()   ----------------------------------------->", @ScriptLineNumber, 3)

	local $script_file
	local $explorer_context = default
	local $tmp_allfiles = FileReadToArray($runfile)
	local $total = @Extended

	if $total then
		$script_file = StringStripWS($tmp_allfiles[0], $STR_STRIP_ENDS) ; first line (1st in queue)
		local $context_id = ""
		local $context_start = StringInStr($script_file, $RUN_SCRIPT_CONTEXT_SEPARATOR, 0, -1)
		if $context_start then
			local $candidate = StringMid($script_file, $context_start+1)
			if StringRegExp($candidate, $RUN_SCRIPT_CONTEXT_PATTERN) then
				$context_id = $candidate
				$script_file = StringLeft($script_file, $context_start-1)
				if MapExists($run_script_context, $context_id) then $explorer_context = $run_script_context[$context_id]
			endif
		endif
		debug("Running script file: =>" & $script_file & "<=", @ScriptLineNumber, 2)

		if not FileDelete($runfile) then
			debug("Unable to delete run queue; script execution deferred: " & $runfile, @ScriptLineNumber, 1)
			return false
		endif

		if $context_id <> "" then MapRemove($run_script_context, $context_id)

		; Write other lines back to queue file.
		if $total > 1 then
			for $i = 1 to $total-1
				$tmp_allfiles[$i] = StringStripWS($tmp_allfiles[$i], $STR_STRIP_ENDS)
				if $tmp_allfiles[$i] then FileWrite($runfile, $tmp_allfiles[$i] & @LF)
			next
		endif
	endif

	; Run the commands.
	if $script_file then
		$current_trigger = "cmdline"	; for storing queues (Wait())
		KeyBindAction($script_file, false, $explorer_context)
		; More files in the queue? The main loop will catch them.
	endif
endfunc




; Add a script file to the running queue.
;
; $create=..
; Add a command or script path to the running instance's queue.
;
func AddRunScript(byref $file, $create=false, $explorer_context=default)
	debug("AddRunScript()   ---------------------------------------------->", @ScriptLineNumber, 3)
	CreateRunFile()
	local $entry = $file
	if not $create then $entry = DeTokenizeString(FixPathSlashes($file))
	local $context_id = ""
	if IsArray($explorer_context) then
		$context_id = _WinAPI_CreateGUID()
		if $context_id = "" then return false
		$run_script_context[$context_id] = $explorer_context
		$entry &= $RUN_SCRIPT_CONTEXT_SEPARATOR & $context_id
	endif
	local $written = FileWrite($runfile, $entry & $LOG_LF)
	if not $written and $context_id <> "" then MapRemove($run_script_context, $context_id)
endfunc




; And from the tray menu.
func MenuRunScript()

	debug("MenuRunScript()   --------------------------------------------->", @ScriptLineNumber, 3)

	if not @TRAY_ID then return false
	if @TRAY_ID >= UBound($scripts_menu) then return false
	local $runpath = $scripts_menu[@TRAY_ID][2]
	if not IsArray($explorer_tray_context) then CaptureExplorerTraySelection()
	AddRunScript($runpath, false, $explorer_tray_context)
	$explorer_tray_context = default
endfunc




; 	(2132)  scripts_menu: :
; 	[0]	[0] = 		[1] = 		[2] =
; 	[1]	[0] = 24		[1] = Control-Freak.kc		[2] = C:\Users\Dad\AppData\Roaming\corz\KeyBind\Scripts\Examples\Control-Freak.kc
; 	[2]	[0] = 26		[1] = Close the door please.kc		[2] = C:\Users\Dad\AppData\Roaming\corz\KeyBind\Scripts\Examples\Speech\Close the door please.kc
; 	[3]	[0] = 27		[1] = Hazel.kc		[2] = C:\Users\Dad\AppData\Roaming\corz\KeyBind\Scripts\Examples\Speech\Hazel.kc
; 	[4]	[0] = 28		[1] = Read my Blog.kc		[2] = C:\Users\Dad\AppData\Roaming\corz\KeyBind\Scripts\Examples\Speech\Read my Blog.kc
; 	[5]	[0] = 29		[1] = Read a URL2.kc		[2] = C:\Users\Dad\AppData\Roaming\corz\KeyBind\Scripts\Examples\Speech\Read a URL2.kc
; 	[6]	[0] = 30		[1] = Read Great Expectations by Charles Dickens.kc		[2] = C:\Users\Dad\AppData\Roaming\corz\KeyBind\Scripts\Examples\Speech\Read Great Expectations by Charles Dickens.kc
; 	[7]	[0] = 31		[1] = Shut Up.kc		[2] = C:\Users\Dad\AppData\Roaming\corz\KeyBind\Scripts\Examples\Speech\Shut Up.kc
; 	[8]	[0] = 32		[1] = Test1.kc		[2] = C:\Users\Dad\AppData\Roaming\corz\KeyBind\Scripts\Examples\Speech\Test1.kc
; 	[9]	[0] = 33		[1] = Test2.kc		[2] = C:\Users\Dad\AppData\Roaming\corz\KeyBind\Scripts\Examples\Speech\Test2.kc
; 	[10]	[0] = 34		[1] = Test3.kc		[2] = C:\Users\Dad\AppData\Roaming\corz\KeyBind\Scripts\Examples\Speech\Test3.kc
; 	[11]	[0] = 35		[1] = Use XML (click me!).kc		[2] = C:\Users\Dad\AppData\Roaming\corz\KeyBind\Scripts\Examples\Speech\Use XML (click me!).kc
; 	[12]	[0] = 36		[1] = Variable Speed & Pitch.kc		[2] = C:\Users\Dad\AppData\Roaming\corz\KeyBind\Scripts\Examples\Speech\Variable Speed & Pitch.kc

; Execute the text the user currently has selected as AutoIt code.
;
func ExecuteSelectedAutoItCode()
	return ActionSelectedText("Running")
endfunc




; Execute the text the user currently has selected as KeyBind Commands.
;
func RunSelected()
	return ActionSelectedText("Executing")
endfunc
; Runs one .kc script file from a task or HotKey. Takes the full command
; text, the caller depth and the exit flag; only an existing .kc file
; runs, relative paths resolving against the scripts folder. Returns the
; script result with its error codes; false with @error 1 for a blank
; path, 2 for a non-.kc target, 3 for a missing file or folder.
; Anything else is refused, never executed. Depth threading keeps the
; script recursion limit and iteration ownership intact. With call=true,
; parses path|result variable and requires Return(). A returned value is
; stored literally in the named variable and success is true. Invalid syntax
; or fallthrough returns false with DO_ACTION_SCRIPT_SYNTAX; task errors
; propagate without assigning the result. Reads/restores script_call_active.
func CommandRun($my_user_command, $script_depth, $and_exit=false, $call=false)
	if $call and StringRight($my_user_command, 1) <> ")" then return SetError($DO_ACTION_SCRIPT_SYNTAX, 0, false)
	TrimCommandLine($my_user_command, true)
	local $result_var = ""
	if $call then
		local $separator = StringInStr($my_user_command, "|")
		if not $separator then return SetError($DO_ACTION_SCRIPT_SYNTAX, 0, false)
		$result_var = StringStripWS(StringMid($my_user_command, $separator+1), $STR_STRIP_ENDS)
		AssignUserVar($result_var, "", true, true)
		if @error then return SetError($DO_ACTION_SCRIPT_SYNTAX, 0, false)
		$my_user_command = StringLeft($my_user_command, $separator-1)
	endif
	local $path = ResolveRunScriptPath($my_user_command)
	local $resolve_error = @error
	if $path = "" then
		switch $resolve_error
			case 1
				DisplayTooltipMessage("KeyBind: Run() needs the path to a .kc script file.", 2000, $TIP_TITLE)
			case 2
				DisplayTooltipMessage("KeyBind: Run() only runs .kc script files.", 2000, $TIP_TITLE)
			case else
				DisplayTooltipMessage("KeyBind: script not found: " & $my_user_command & ".", 2000, $TIP_TITLE)
		endswitch
		return SetError($resolve_error, 0, false)
	endif
	local $parent_call = $script_call_active
	if $call then $script_call_active = true
	local $result = DoAction($path, $and_exit, $script_depth+1)
	local $run_error = @error, $run_extended = @extended
	$script_call_active = $parent_call
	if $call then
		if $run_error = $DO_ACTION_RETURN then return AssignTextVar($result_var, $result)
		if not $run_error then return SetError($DO_ACTION_SCRIPT_SYNTAX, 0, false)
	endif
	return SetError($run_error, $run_extended, $result)
endfunc




; Do something with the text the user currently has selected.
;
; Shared selection pipeline. An existing selection (one word or many)
; is kept intact; only an empty selection falls back to the word at the caret.
;
func GetSelectedText($select_word_if_empty=true)

	debug("GetSelectedText()   ------------------------------------------->", @ScriptLineNumber, 3)

	local $old_clip = ClipGet()
	ClipPut("")

	; Another app can be keeping the clipboard open, so the clear above
	; can silently fail. Anything read after that would be stale content,
	; so make sure the clipboard *really* /is/ empty before continuing.
	local $clear_tries = 0
	while ClipGet() <> "" and $clear_tries < 10
		Sleep(20)
		ClipPut("")
		$clear_tries += 1
	wend

	if ClipGet() <> "" then
		debug("ClipBoard locked, cannot clear. =>" & @error & "<=", @ScriptLineNumber, 1)
		ClipPut($old_clip)
		return SetError(5, 0, "")
	endif

	SendWait("^c")
	local $new_clip = ClipGet()

	if (not $new_clip or @error) and $select_word_if_empty then
		SelectWordInText()
		Sleep(50)
		SendWait("^c")
		$new_clip = ClipGet()
	endif

	ClipPut($old_clip)

	if @error or not $new_clip then
		debug("ClipBoard Error! =>" & @error & "<=", @ScriptLineNumber, 1)
		return SetError(5, 0, "")
	endif

	$selected_text = $new_clip
	return $new_clip
endfunc




; Speaks, runs or saves the currently selected text.
; Used by selection task commands; reports clipboard errors.
;
func ActionSelectedText($type, $wait=false)

	debug("ActionSelectedText()   ---------------------------------------->", @ScriptLineNumber, 3)

	local $new_clip = GetSelectedText()

	if @error or not $new_clip then
		return SetError(5, 0, "Error in ClipBoard operation")
	endif

	debug($type & ": " & $new_clip & "<=", @ScriptLineNumber, 3)

	switch $type
		case "Speaking"
			SpeakText($new_clip, $wait)

		case "Running"
			if @Compiled then
				local $tmp_file = KeyBindTempDir() & "\KeyBind_temp.au3"
				local $tmp_fh = FileOpen($tmp_file, 2)
				FileWrite($tmp_fh, $new_clip)
				FileClose($tmp_fh)
				ExecuteAutoItCode("Execute(" & $tmp_file & ")")
			else
				local $returned = Execute($new_clip)	; this actually works!
				if $returned then
					DisplayText($returned, "ExecuteSelected Returned:")
				endif
			endif

		case "Executing"
			; A selection can hold many lines, but the run queue takes one task per line, which would split If()/Else()/EndIf() apart.
			; Glue the lines with "**" first, exactly like file tasks, so the whole selection runs as a single task. Simple!
			$new_clip = StringRegExpReplace($new_clip, "(?m)^;[^\r\n]*(?:\r\n|\r|\n|$)", "")
			$new_clip = StringReplace(UnifyCRLF(StringStripWS($new_clip, $STR_STRIP_ENDS)), @LF, "**")
			CreateTestScript($new_clip)
	endswitch

	return true
endfunc




; Execute an AutoIt Script with the built-in interpreter.
;
func ExecuteAutoItCode($script_path)
	TrimCommandLine($script_path)
	debug("ExecuteAutoItCode()   ----------------------------------------->", @ScriptLineNumber, 3)
	local $cmdline = '"' & $me_app & '" /AutoIt3ExecuteScript "' & $script_path & '"'
	debug("Running: " & $cmdline, @ScriptLineNumber, 2)
	return Run($cmdline)
endfunc







func ___________________________RUN_AT_STARTUP()
endfunc




; Create, remove or verify the chosen "Start with Windows" method.
;
func CheckStartupLink($set_state=-1)

	if not @Compiled then return false

	debug("CheckStartupLink()   ------------------------------------------>", @ScriptLineNumber, 3)

	if $set_state = -1 then
		if $start_with_windows <> $ON then return true

		if not $startup_type then
			$startup_type = $STARTUP_TYPE_SHORTCUT
			IniWrite($ini_path, $my_name, "startup_type", $startup_type)
		endif

		if $startup_type = $STARTUP_TYPE_TASK then
			if StartupTaskExists() then return true
			return SaveStartupState($OFF, "")
		endif

		if CreateStartupShortcut() then return true
		return SaveStartupState($OFF, "")
	endif

	if $set_state = $ON then
		local $selected_type = ChooseStartupType()
		if not $selected_type then return false
		if $selected_type = $STARTUP_TYPE_TASK then return CreateStartupTask()

		if not CreateStartupShortcut() then
			UserDialog($my_name, "Windows could not create the KeyBind startup shortcut.", $USER_DIALOG_OK)
			return false
		endif

		return SaveStartupState($ON, $STARTUP_TYPE_SHORTCUT)
	endif

	local $removed_type = $startup_type
	local $removed = true

	if $startup_type = $STARTUP_TYPE_TASK then
		$removed = RemoveStartupTask()
	elseif $startup_type = $STARTUP_TYPE_SHORTCUT then
		$removed = RemoveStartupShortcut()
	endif

	if not $removed then return false
	SaveStartupState($OFF, "")

	if $removed_type = $STARTUP_TYPE_TASK then
		UserDialog($my_name, "The KeyBind startup task was removed.", $USER_DIALOG_OK, default, default, 10)
	elseif $removed_type = $STARTUP_TYPE_SHORTCUT then
		UserDialog($my_name, "The KeyBind startup shortcut was removed.", $USER_DIALOG_OK, default, default, 10)
	endif

	return true
endfunc



; A Windows Scheduled Task is preferred, but you do you!
func ChooseStartupType()
	local $prompt = "Create elevated KeyBind startup task?" & @LF & @LF & _
		"Yes - Task Scheduler" & @LF & _
		"Starts KeyBind with administrator privileges, so it can control elevated applications. Windows will request administrator approval now." & @LF & @LF & _
		"No - Startup shortcut" & @LF & _
		"The simpler option and requires no administrator approval, but KeyBind cannot control elevated applications." & @LF & @LF & _
		"Cancel - Make no change"
	local $startup_buttons[4] = [3, "Yes", "No", "Cancel"]
	local $choice = UserDialog("Start KeyBind with Windows", $prompt, $startup_buttons)
	if $choice = 1 then return $STARTUP_TYPE_TASK
	if $choice = 2 then return $STARTUP_TYPE_SHORTCUT
	return ""
endfunc


; Saves the start with Windows state and type to the ini.
; Used by startup task commands; updates the tray check.
;
func SaveStartupState($state, $type)
	$start_with_windows = $state
	$startup_type = $type
	IniWriteCheckboxValue($ini_path, $my_name, "start_with_windows", $start_with_windows)
	IniWrite($ini_path, $my_name, "startup_type", $startup_type)
	if $tray_toggle_start_with_windows then TrayItemSetState($tray_toggle_start_with_windows, $start_with_windows)
	SyncOptionCheckbox("start_with_windows", $start_with_windows)
	return true
endfunc



; Check if the "Run as Admin" flag is set.
func HasRunAsAdminLayer($layers)
	return StringRegExp($layers, "(?i)(^|\s)" & $RUN_AS_ADMIN_LAYER & "($|\s)")
endfunc


; Windows may store this setting for the current user or for all users.
func IsExeRunAsAdmin()
	local $layers = RegRead($APP_COMPAT_LAYERS_HKCU, @ScriptFullPath)
	if not @error and HasRunAsAdminLayer($layers) then return true
	$layers = RegRead($APP_COMPAT_LAYERS_HKLM, @ScriptFullPath)
	return not @error and HasRunAsAdminLayer($layers)
endfunc


; Add the current user's flag without replacing other compatibility settings.
func SetRunAsAdminLayer()
	local $layers = RegRead($APP_COMPAT_LAYERS_HKCU, @ScriptFullPath)
	if @error then $layers = ""
	if HasRunAsAdminLayer($layers) then return true
	local $updated = "~ " & $RUN_AS_ADMIN_LAYER
	if $layers then $updated = $layers & " " & $RUN_AS_ADMIN_LAYER
	return RegWrite($APP_COMPAT_LAYERS_HKCU, @ScriptFullPath, "REG_SZ", $updated)
endfunc



; Remove only the administrator flag, preserving any other compatibility settings.
func RemoveRunAsAdminLayer($registry_key)
	local $layers = RegRead($registry_key, @ScriptFullPath)
	if @error then return true
	if not HasRunAsAdminLayer($layers) then return true
	local $updated = StringRegExpReplace($layers, "(?i)(^|\s)" & $RUN_AS_ADMIN_LAYER & "(?=\s|$)", "$1")
	$updated = StringStripWS($updated, $STR_STRIP_ENDS)
	if $updated = "~" or not $updated then return RegDelete($registry_key, @ScriptFullPath)
	return RegWrite($registry_key, @ScriptFullPath, "REG_SZ", $updated)
endfunc


; Do the opposite. But, WHY?!?
func StripRunAsAdminLayer()
	local $user_removed = RemoveRunAsAdminLayer($APP_COMPAT_LAYERS_HKCU)
	local $machine_removed = RemoveRunAsAdminLayer($APP_COMPAT_LAYERS_HKLM)
	return $user_removed and $machine_removed
endfunc


; Reports if the Windows scheduled startup task exists.
; Used by startup install and removal logic.
;
func StartupTaskExists()
	local $parameters = '/Query /TN "' & $STARTUP_TASK_NAME & '"'
	local $result = ShellExecuteWait(@SystemDir & "\schtasks.exe", $parameters, @SystemDir, "open", @SW_HIDE)
	if @error then return false
	return $result = 0
endfunc


; Deletes the Windows scheduled startup task for KeyBind.
; Used when startup is removed; warns on approval failure.
;
func RemoveStartupTask()
	if not StartupTaskExists() then return true
	local $verb = "open"
	if not IsAdmin() then $verb = "runas"
	local $parameters = '/Delete /TN "' & $STARTUP_TASK_NAME & '" /F'
	local $result = ShellExecuteWait(@SystemDir & "\schtasks.exe", $parameters, @SystemDir, $verb, @SW_HIDE)
	local $launch_error = @error

	if $launch_error then
		UserDialog($my_name, "The startup task was not removed. Administrator approval may have been cancelled.", $USER_DIALOG_OK)
		return false
	endif

	if $result <> 0 then
		UserDialog($my_name, "Windows Task Scheduler could not remove the startup task. Error code: " & $result, $USER_DIALOG_OK)
		return false
	endif

	return true
endfunc


; Create or replace a delayed, elevated logon task for the current user.
;
func CreateStartupTask()

	debug("CreateStartupTask()   ----------------------------------------->", @ScriptLineNumber, 3)

	local $user_id = @LogonDomain & "\" & @UserName
	local $command = @ScriptFullPath
	local $arguments = $STARTUP_LAUNCH_FLAG

	if not @Compiled then
		$command = @AutoItExe
		$arguments = '"' & @ScriptFullPath & '" ' & $STARTUP_LAUNCH_FLAG
	endif

	$user_id = EscapeMarkupValue($user_id)
	$command = EscapeMarkupValue($command)
	$arguments = EscapeMarkupValue($arguments)

	local $task_xml = '<?xml version="1.0" encoding="UTF-16"?>' & @LF & _
		'<Task version="1.4" xmlns="http://schemas.microsoft.com/windows/2004/02/mit/task">' & @LF & _
		'  <RegistrationInfo>' & @LF & _
		'    <Author>' & $user_id & '</Author>' & @LF & _
		'    <URI>\' & $STARTUP_TASK_NAME & '</URI>' & @LF & _
		'  </RegistrationInfo>' & @LF & _
		'  <Triggers>' & @LF & _
		'    <LogonTrigger>' & @LF & _
		'      <Enabled>true</Enabled>' & @LF & _
		'      <UserId>' & $user_id & '</UserId>' & @LF & _
		'    </LogonTrigger>' & @LF & _
		'  </Triggers>' & @LF & _
		'  <Principals>' & @LF & _
		'    <Principal id="Author">' & @LF & _
		'      <UserId>' & $user_id & '</UserId>' & @LF & _
		'      <LogonType>InteractiveToken</LogonType>' & @LF & _
		'      <RunLevel>HighestAvailable</RunLevel>' & @LF & _
		'    </Principal>' & @LF & _
		'  </Principals>' & @LF & _
		'  <Settings>' & @LF & _
		'    <MultipleInstancesPolicy>StopExisting</MultipleInstancesPolicy>' & @LF & _
		'    <DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries>' & @LF & _
		'    <StopIfGoingOnBatteries>false</StopIfGoingOnBatteries>' & @LF & _
		'    <AllowHardTerminate>true</AllowHardTerminate>' & @LF & _
		'    <StartWhenAvailable>false</StartWhenAvailable>' & @LF & _
		'    <RunOnlyIfNetworkAvailable>false</RunOnlyIfNetworkAvailable>' & @LF & _
		'    <IdleSettings>' & @LF & _
		'      <StopOnIdleEnd>false</StopOnIdleEnd>' & @LF & _
		'      <RestartOnIdle>false</RestartOnIdle>' & @LF & _
		'    </IdleSettings>' & @LF & _
		'    <AllowStartOnDemand>true</AllowStartOnDemand>' & @LF & _
		'    <Enabled>true</Enabled>' & @LF & _
		'    <Hidden>false</Hidden>' & @LF & _
		'    <RunOnlyIfIdle>false</RunOnlyIfIdle>' & @LF & _
		'    <DisallowStartOnRemoteAppSession>false</DisallowStartOnRemoteAppSession>' & @LF & _
		'    <UseUnifiedSchedulingEngine>true</UseUnifiedSchedulingEngine>' & @LF & _
		'    <WakeToRun>false</WakeToRun>' & @LF & _
		'    <ExecutionTimeLimit>PT0S</ExecutionTimeLimit>' & @LF & _
		'    <Priority>4</Priority>' & @LF & _
		'    <RestartOnFailure>' & @LF & _
		'      <Interval>PT1M</Interval>' & @LF & _
		'      <Count>3</Count>' & @LF & _
		'    </RestartOnFailure>' & @LF & _
		'  </Settings>' & @LF & _
		'  <Actions Context="Author">' & @LF & _
		'    <Exec>' & @LF & _
		'      <Command>' & $command & '</Command>' & @LF
	if $arguments then $task_xml &= '      <Arguments>' & $arguments & '</Arguments>' & @LF
	$task_xml &= '    </Exec>' & @LF & _
		'  </Actions>' & @LF & _
		'</Task>' & @LF

	local $xml_path = KeyBindTempDir() & "\KeyBindStartupTask-" & @AutoItPID & ".xml"
	local $xml_handle = FileOpen($xml_path, $FO_UNICODE + $FO_OVERWRITE)

	if $xml_handle = -1 then
		UserDialog($my_name, "Unable to create the temporary Task Scheduler definition.", $USER_DIALOG_OK)
		return false
	endif

	local $write_result = FileWrite($xml_handle, $task_xml)
	FileClose($xml_handle)

	if not $write_result then
		FileDelete($xml_path)
		UserDialog($my_name, "Unable to write the temporary Task Scheduler definition.", $USER_DIALOG_OK)
		return false
	endif

	local $verb = "open"
	if not IsAdmin() then $verb = "runas"
	local $parameters = '/Create /TN "' & $STARTUP_TASK_NAME & '" /XML "' & $xml_path & '" /F'
	local $result = ShellExecuteWait(@SystemDir & "\schtasks.exe", $parameters, @SystemDir, $verb, @SW_HIDE)
	local $launch_error = @error
	FileDelete($xml_path)

	if $launch_error then
		UserDialog($my_name, "The startup task was not created. Administrator approval may have been cancelled.", $USER_DIALOG_OK)
		return false
	endif

	if $result <> 0 then
		UserDialog($my_name, "Windows Task Scheduler could not create the startup task. Error code: " & $result, $USER_DIALOG_OK)
		return false
	endif

	RemoveStartupShortcut()
	SaveStartupState($ON, $STARTUP_TYPE_TASK)

	if @Compiled and not IsExeRunAsAdmin() then
		local $prompt = "Do you wish to set KeyBind.exe to always start as administrator?" & @LF & @LF & _
			"This lets scripts launched when KeyBind isn't running run with administrator privileges."

		local $admin_buttons[3] = [2, "Yes", "No"]
		if UserDialog($my_name, $prompt, $admin_buttons) = 1 then
			if not SetRunAsAdminLayer() then
				UserDialog($my_name, "The startup task was created, but Windows could not set KeyBind.exe to always start as administrator.", $USER_DIALOG_OK)
				return true
			endif
		endif
	endif

	UserDialog($my_name, "The KeyBind startup task was created for " & @LogonDomain & "\" & @UserName & ".", $USER_DIALOG_OK, default, default, 10)
	return true
endfunc


; Keeps generated HTML and XML readable while escaping markup-sensitive text.
; Takes a value, reads no globals and returns text with ampersands, angle
; brackets and both quote characters escaped. Ordinary text and Unicode remain
; unchanged. Used by report text/attributes and startup-task XML; do not pass
; values that have already been escaped.
;
func EscapeMarkupValue($value)
	$value = StringReplace($value, "&", "&amp;")
	$value = StringReplace($value, "<", "&lt;")
	$value = StringReplace($value, ">", "&gt;")
	$value = StringReplace($value, '"', "&quot;")
	$value = StringReplace($value, "'", "&apos;")
	return $value
endfunc




; Simple shortcut method.
func CreateStartupShortcut()
	local $shortcut_path = @StartupDir & "\KeyBind.lnk"
	if FileExists($shortcut_path) then return true
	return FileCreateShortCut(@ScriptFullPath, $shortcut_path, "", "startup", "HotKeys and much, much, MUCH more!")
endfunc


; Deletes the KeyBind shortcut from the startup folder.
; Used when startup is removed; false when deletion fails.
;
func RemoveStartupShortcut()
	local $shortcut_path = @StartupDir & "\KeyBind.lnk"
	if not FileExists($shortcut_path) then return true
	if FileDelete($shortcut_path) then return true
	UserDialog($my_name, "Windows could not remove the KeyBind startup shortcut.", $USER_DIALOG_OK)
	return false
endfunc






; First-run optional HotKeys. Rows get ranked most disruptive first through the
; shared scanner; the picker lists them all and the user decides. Uncheck to
; disable that HotKey (writes a tilde ~ before its command). This runs one time.
;
func ChooseOptionalHotKeys()

	; Literal section name: the section consts execute later.
	local $section = KeyBindIniReadSection($ini_path, "Global")
	if not IsArray($section) then return false
	; Rows: trigger, task, friendly trigger, tier.
	local $rows[1][4] = [[0]]
	local $row_count = 0

	for $k = 1 to $section[0][0]
		if $section[$k][0] = "" then continueloop
		$row_count += 1
		ReDim $rows[$row_count+1][4]
		$rows[0][0] = $row_count
		$rows[$row_count][0] = $section[$k][0]
		$rows[$row_count][1] = $section[$k][1]
		$rows[$row_count][2] = FriendlyHotKey($section[$k][0])
		local $scan[1][3] = [[0]]
		ScanImportTask($section[$k][1], "", $scan)
		local $tier = 0
		for $f = 1 to $scan[0][0]
			if $scan[$f][0] > $tier then $tier = $scan[$f][0]
		next
		$rows[$row_count][3] = $tier
	next

	; Stable sort, tier down. Everything else goes underneath.
	for $i = 2 to $row_count
		local $sort_trigger = $rows[$i][0]
		local $sort_task = $rows[$i][1]
		local $sort_friendly = $rows[$i][2]
		local $sort_tier = $rows[$i][3]
		local $j = $i - 1
		while $j >= 1 and $rows[$j][3] < $sort_tier
			$rows[$j+1][0] = $rows[$j][0]
			$rows[$j+1][1] = $rows[$j][1]
			$rows[$j+1][2] = $rows[$j][2]
			$rows[$j+1][3] = $rows[$j][3]
			$j -= 1
		wend
		$rows[$j+1][0] = $sort_trigger
		$rows[$j+1][1] = $sort_task
		$rows[$j+1][2] = $sort_friendly
		$rows[$j+1][3] = $sort_tier
	next

	local $checked = ShowOptionalHotKeysPicker($rows)
	if not IsArray($checked) then
		; Cancel leaves every command enabled.
		for $i = 1 to $row_count
			if TriggerDisabled($rows[$i][0]) then
				SetHotKeyDisabledInPlace("Global", $rows[$i][0], false)
			endif
		next
		return true
	endif

	for $i = 1 to $row_count
		if InArray($checked, $rows[$i][0]) then continueloop
		if TriggerDisabled($rows[$i][0]) then continueloop
		SetHotKeyDisabledInPlace("Global", $rows[$i][0], true)
	next
	return true

endfunc


; Changes the disabled marker without moving a binding away from its comments.
; Reads ini_path and takes a scope, key, desired disabled state and optional
; exact marker match. Returns true when the shared writer saves the entry,
; including an unchanged state, or false for missing entries and write failures.
; Callers validate conflicts and refresh runtime registrations separately;
; trigger entries also use this writer.
func SetHotKeyDisabledInPlace($scope, $trigger, $disable, $exact = false)
	local $section = KeyBindIniReadSection($ini_path, $scope)
	if not IsArray($section) then return false
	for $i = 1 to $section[0][0]
		if $exact then
			if $section[$i][0] <> $trigger then continueloop
		elseif StripDisabledMarker($section[$i][0]) <> StripDisabledMarker($trigger) then
			continueloop
		endif
		local $new_key = StripDisabledMarker($section[$i][0])
		if $disable then $new_key = AddDisabledMarker($new_key)
		return SaveHotKeyBinding($scope, $section[$i][0], $new_key, $section[$i][1])
	next
	return false
endfunc



; HotKeys chooser. All checked by default.
; Returns the checked HotKeys, or "" when cancelled.
;
func ShowOptionalHotKeysPicker($rows)

	local $row_count = $rows[0][0]
	if not $row_count then return ""
	$pick_hotkeys_rows = $rows
	$pick_hotkeys_sense[0] = false
	$pick_hotkeys_sense[1] = false
	SortPickHotKeysRows(0)
	local const $PICK_DIALOG_WIDTH = 560
	local const $PICK_LIST_TOP = 34
	local const $PICK_LIST_HEIGHT = 400
	local const $PICK_BUTTON_WIDTH = 100
	local const $PICK_BUTTON_HEIGHT = 23
	local const $PICK_BOTTOM_PAD = 7
	local const $PICK_DIALOG_HEIGHT = 478
	local const $PICK_LIST_GAP = 14
	local const $PICK_HEIGHT_BUDGET = 138 ; title chrome plus the label, buttons and pads around the list
	local $list_h = $PICK_LIST_HEIGHT
	local $button_top = $PICK_LIST_TOP + $list_h + $PICK_LIST_GAP
	local $dialog_h = $PICK_DIALOG_HEIGHT

	local $previous_event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $previous_coord_mode = AutoItSetOption("GUICoordMode", 1)
	GUISetCoord(0, 0)

	local $gui_pick = GUICreate("Choose Your HotKeys..", $PICK_DIALOG_WIDTH, $dialog_h, -1, -1, _
		BitOr($WS_CAPTION, $WS_SYSMENU, $WS_MINIMIZEBOX, $WS_MAXIMIZEBOX, $WS_SIZEBOX), BitOr($WS_EX_DLGMODALFRAME, $WS_EX_TOPMOST), 0)

	local $pick_area = UserDialogWorkArea($gui_pick)
	local $pick_area_height = $pick_area[3] - $pick_area[1]

	GUICtrlCreateLabel("The built-in HotKeys. These can be enabled / disabled / edited later in the config editor.", 12, 10, $PICK_DIALOG_WIDTH-24, 18)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKTOP, $GUI_DOCKRIGHT, $GUI_DOCKHEIGHT))
	GUICtrlSetFont(-1, 9)

	local $list = GUICtrlCreateListView("HotKey" & Chr(30) & "Task", 12, $PICK_LIST_TOP, $PICK_DIALOG_WIDTH-24, $list_h)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKTOP, $GUI_DOCKRIGHT, $GUI_DOCKBOTTOM))
	_GUICtrlListView_SetExtendedListViewStyle($list, BitOr($LVS_EX_CHECKBOXES, $LVS_EX_FULLROWSELECT, $LVS_EX_TRACKSELECT))
	_GUICtrlListView_SetColumnWidth($list, 0, 150)
	_GUICtrlListView_SetColumnWidth($list, 1, $PICK_DIALOG_WIDTH-24-150-25)

	; Tasks hold "|" pipes, so rows go through Str2LV like the editor lists.
	for $i = 1 to $row_count
		GUICtrlCreateListViewItem(Str2LV($pick_hotkeys_rows[$i][2]) & Chr(30) & Str2LV($pick_hotkeys_rows[$i][1]), $list)
		_GUICtrlListView_SetItemChecked($list, $i-1, true)
	next
	; Grow to fit the rows within the monitor work area.
	local $last_rect = _GUICtrlListView_GetItemRect($list, $row_count - 1)
	if IsArray($last_rect) then
		local $need_h = $last_rect[3] + 8
		local $max_h = $pick_area_height - $PICK_HEIGHT_BUDGET
		if $need_h > $list_h and $max_h > $list_h then
			$list_h = $need_h
			if $list_h > $max_h then $list_h = $max_h
			$button_top = $PICK_LIST_TOP + $list_h + $PICK_LIST_GAP
			$dialog_h = $button_top + $PICK_BUTTON_HEIGHT + $PICK_BOTTOM_PAD
			GUICtrlSetPos($list, 12, $PICK_LIST_TOP, $PICK_DIALOG_WIDTH-24, $list_h)
		endif
	endif
	local $button_all = GUICtrlCreateButton("All", 12, $button_top, 56, $PICK_BUTTON_HEIGHT)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKWIDTH, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
	local $button_none = GUICtrlCreateButton("None", 74, $button_top, 56, $PICK_BUTTON_HEIGHT)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKWIDTH, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
	local $button_ok = GUICtrlCreateButton("Let's Go!", $PICK_DIALOG_WIDTH-108, $button_top, $PICK_BUTTON_WIDTH, $PICK_BUTTON_HEIGHT, $BS_DEFPUSHBUTTON)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKRIGHT, $GUI_DOCKWIDTH, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))

	$pick_hotkeys_list = $list
	RegisterNotify(GUICtrlGetHandle($list), "PickHotKeysNotify")

	local $pick_outer = WinGetPos($gui_pick)
	if IsArray($pick_outer) then
		local $win_h = $pick_outer[3] + $dialog_h - $PICK_DIALOG_HEIGHT
		local $pick_x = $pick_area[0] + Int(($pick_area[2] - $pick_area[0] - $pick_outer[2]) / 2)
		local $pick_y = $pick_area[1] + Int(($pick_area_height - $win_h) / 2)
		if $pick_y < $pick_area[1] then $pick_y = $pick_area[1]
		if $pick_x < $pick_area[0] then $pick_x = $pick_area[0]
		WinMove($gui_pick, "", $pick_x, $pick_y, $pick_outer[2], $win_h)
	endif

	GUISetState(@SW_SHOW, $gui_pick)
	local $checked[1] = [0]
	local $apply = false

	while true
		Sleep(10)
		switch GUIGetMsg()
			case $GUI_EVENT_CLOSE
				exitloop
			case $GUI_EVENT_RESIZED, $GUI_EVENT_MAXIMIZE, $GUI_EVENT_RESTORE
				local $pick_pos = WinGetPos($gui_pick)
				if IsArray($pick_pos) then
					if $pick_pos[2] < $PICK_DIALOG_WIDTH or $pick_pos[3] < $dialog_h then
						local $pick_w = $pick_pos[2]
						local $pick_h = $pick_pos[3]
						if $pick_w < $PICK_DIALOG_WIDTH then $pick_w = $PICK_DIALOG_WIDTH
						if $pick_h < $dialog_h then $pick_h = $dialog_h
						WinMove($gui_pick, "", $pick_pos[0], $pick_pos[1], $pick_w, $pick_h)
					else
						local $pick_client = WinGetClientSize($gui_pick)
						if IsArray($pick_client) then _GUICtrlListView_SetColumnWidth($list, 1, $pick_client[0]-24-150-25)
					endif
				endif
			case $button_all
				for $i = 0 to $row_count-1
					_GUICtrlListView_SetItemChecked($list, $i, true)
				next
			case $button_none
				for $i = 0 to $row_count-1
					_GUICtrlListView_SetItemChecked($list, $i, false)
				next
			case $button_ok
				$apply = true
				exitloop
		endswitch
	wend

	if $apply then
		for $i = 1 to $row_count
			if _GUICtrlListView_GetItemChecked($list, $i-1) then ArrayAdd($checked, $pick_hotkeys_rows[$i][0], true)
		next
	endif

	UnregisterNotify(GUICtrlGetHandle($pick_hotkeys_list))
	$pick_hotkeys_list = 0
	GUIDelete($gui_pick)

	AutoItSetOption("GUICoordMode", $previous_coord_mode)
	AutoItSetOption("GUIOnEventMode", $previous_event_mode)

	if not $apply then return ""
	return $checked
endfunc



; Sort the picker by the displayed HotKey or Task, preserving the order of
; equal values. The next sort on the same column reverses direction.
;
func SortPickHotKeysRows($column)
	local $descending = $pick_hotkeys_sense[$column]
	local $key_col = 2
	if $column = 1 then $key_col = 1
	local $count = $pick_hotkeys_rows[0][0]
	for $i = 2 to $count
		local $move_trigger = $pick_hotkeys_rows[$i][0]
		local $move_task = $pick_hotkeys_rows[$i][1]
		local $move_friendly = $pick_hotkeys_rows[$i][2]
		local $move_tier = $pick_hotkeys_rows[$i][3]
		local $move_key = StringLower($pick_hotkeys_rows[$i][$key_col])
		local $j = $i - 1
		while $j >= 1
			local $cmp = StringCompare(StringLower($pick_hotkeys_rows[$j][$key_col]), $move_key)
			if not $descending and $cmp <= 0 then exitloop
			if $descending and $cmp >= 0 then exitloop
			$pick_hotkeys_rows[$j+1][0] = $pick_hotkeys_rows[$j][0]
			$pick_hotkeys_rows[$j+1][1] = $pick_hotkeys_rows[$j][1]
			$pick_hotkeys_rows[$j+1][2] = $pick_hotkeys_rows[$j][2]
			$pick_hotkeys_rows[$j+1][3] = $pick_hotkeys_rows[$j][3]
			$j -= 1
		wend
		$pick_hotkeys_rows[$j+1][0] = $move_trigger
		$pick_hotkeys_rows[$j+1][1] = $move_task
		$pick_hotkeys_rows[$j+1][2] = $move_friendly
		$pick_hotkeys_rows[$j+1][3] = $move_tier
	next
	$pick_hotkeys_sense[$column] = not $descending
endfunc


; Handler for the actual column clicks.
;
func PickHotKeysNotify($window_handle, $message_id, $control_id, $message_data)
	#forceref $window_handle, $message_id, $control_id
	local $notify_header = DllStructCreate($tagNMHDR, $message_data)
	if DllStructGetData($notify_header, "Code") <> $LVN_COLUMNCLICK then return $GUI_RUNDEFMSG
	if $pick_hotkeys_list = 0 then return $GUI_RUNDEFMSG
	local $notify_data = DllStructCreate($tagNMLISTVIEW, $message_data)
	local $column = DllStructGetData($notify_data, "SubItem")
	if $column < 0 or $column > 1 then return $GUI_RUNDEFMSG
	if HWnd(DllStructGetData($notify_header, "hWndFrom")) <> GUICtrlGetHandle($pick_hotkeys_list) then return $GUI_RUNDEFMSG
	local $checked_triggers[1] = [0]
	local $item_count = _GUICtrlListView_GetItemCount($pick_hotkeys_list)
	for $r = 0 to $item_count - 1
		if _GUICtrlListView_GetItemChecked($pick_hotkeys_list, $r) then ArrayAdd($checked_triggers, $pick_hotkeys_rows[$r+1][0], true)
	next
	SortPickHotKeysRows($column)
	_GUICtrlListView_DeleteAllItems($pick_hotkeys_list)
	for $r = 1 to $pick_hotkeys_rows[0][0]
		GUICtrlCreateListViewItem(Str2LV($pick_hotkeys_rows[$r][2]) & Chr(30) & Str2LV($pick_hotkeys_rows[$r][1]), $pick_hotkeys_list)
		_GUICtrlListView_SetItemChecked($pick_hotkeys_list, $r-1, InArray($checked_triggers, $pick_hotkeys_rows[$r][0]) > 0)
	next
	return $GUI_RUNDEFMSG
endfunc









func _____________________________SHARED_FUNC()
endfunc




; Return the index of the first unique prefix match in a one-dimensional array.
; Returns -1 if the supplied text is empty, invalid or still ambiguous.
;
func FindUniqueArrayPrefix(byref $values, $search, $first_index=0)

	if not IsArray($values) or $search = "" then return -1

	local $last_index = UBound($values)-1
	if $first_index < 0 or $first_index > $last_index then return -1

	for $character_count = 1 to StringLen($search)
		local $prefix = StringLeft($search, $character_count)
		local $match_index = -1
		local $match_count = 0

		for $i = $first_index to $last_index
			if StringLeft(String($values[$i]), $character_count) = $prefix then
				$match_index = $i
				$match_count += 1
			endif
		next

		if $match_count = 1 then return $match_index
		if $match_count = 0 then return -1
		next

	return -1
endfunc




; Trim a command-line string of its command(and braces). This is used a lot.
;
; Changes happen byref so you simply do:
;
;	TrimCommandLine($string)
;
; And the string will be transformed.
;
;	"MouseMove(100|0|relative|5)"	==> 	"100|0|relative|5"
;	"Rename(@Random|15)"			==>		"@Random|15"
;
; This function also removes any extraneous text after the last brace ")".
;
;	"MouseMove(100|0|relative|5)barfoo"		==> 	"100|0|relative|5"
;
; It's fairly robust, can handle braces inside your command (paths) and so on.
; Simple is often best.
;
func TrimCommandLine(byref $command_line, $dont_detokenize=false)
	$command_line = StringMid($command_line, StringInStr($command_line, "(")+1)
	$command_line = StringMid($command_line, 1, StringInStr($command_line, ")", 0, -1)-1)
	if $dont_detokenize then return true
	$command_line = DeTokenizeString($command_line)
endfunc




; Boolean command states: "on" sets on, "off" sets off, "toggle" or
; "switch" (or an empty call) flips the current state, "-" keeps the
; current state (no change, returns true). Unknown words return
; $STATE_INVALID (callers return false, changing nada).
;
func GetOnOffState(byref $command)
	TrimCommandLine($command)
	if $command = "-" then return $STATE_NO_CHANGE
	if $command = "" then return $STATE_TOGGLE
	if IsToggleWord($command) then return $STATE_TOGGLE
	return ParseCommandBool($command)
endfunc


func GetOppositeState($state)
	if $state = $ON then return "off"
	return "on"
endfunc





; Plucks the command type out of a command string: the text before the
; first bracket. A string with no bracket returns unchanged.
;
;	Rename(@Random|15)		=>	Rename
;	Rename(Rename)			=>	Rename
;
; No byref changes - the original string is unchanged.
;
func GetCommandType(byref $some_command_string)
	local $bracket = StringInStr($some_command_string, "(")
	if not $bracket then return $some_command_string
	return StringLeft($some_command_string, $bracket-1)
endfunc




; Splits a task string like Rename(@Random|15) into its three parts.
; $my_action gets the command name, $my_task_line keeps the first inner value,
; and $my_params gets the second inner value as a number. So Rename(@Random|15)
; gives "Rename", "@Random" and 15. The original string is pulled apart, so all
; three are passed byref.
;
func PrepareCommandLine(byref $my_task_line, byref $my_action, byref $my_params)

	debug("PrepareCommandLine()   ---------------------------------------->", @ScriptLineNumber, 3)

	; set $my_action now before it's stripped off.
	$my_action = StringLeft($my_task_line, StringInStr($my_task_line, "(")-1)
	TrimCommandLine($my_task_line, true)
	debug("my_task_line: =>" & $my_task_line & "<=", @ScriptLineNumber, 2)

	if StringInStr($my_task_line, "|") then
		local $split_task = StringSplit($my_task_line, "|")
		$my_task_line = $split_task[1]
		if $split_task[0] > 1 then $my_params = Number($split_task[2])
	endif
endfunc




; Recursive search function to dig-and-add-items-to-context-menu-as-it-goes.
; Damn! I love recursive functions!
;
; Param 1 remains the same through all recursion. When initially called, this
; should be the same as Param 2. Param 2 will alter as recursion ensues.
;
;
func DigToMenu(byref $root_dir, byref $base_dir, $menu_id=false, $ext="")

	debug("DigToMenu()   ------------------------------------------------->", @ScriptLineNumber, 3)

	if not FileExists($base_dir) then return
	local $item_text, $item_id, $full_item
	local $dir_list = ReadDir($base_dir, "", "*")

	if IsArray($dir_list) then
		for $i = 1 to $dir_list[0]
			$item_text = BaseName($dir_list[$i])
			$full_item = $base_dir & "\" & $dir_list[$i]
			if IsDir($full_item) then
				debug("Digging in : =>" & $full_item & "<=", @ScriptLineNumber, 6)
				local $submenu = TrayCreateMenu($item_text, $menu_id)
				DigToMenu($root_dir, $full_item, $submenu, $ext)
			endif
		next
		for $i = 1 to $dir_list[0]
			$item_text = BaseName($dir_list[$i])
			$full_item = $base_dir & "\" & $dir_list[$i]
			if not IsDir($full_item) and GetExtension($item_text) = $ext then
				debug("Adding Tray Menu Item : =>" & $item_text & "	ID: " & $menu_id, @ScriptLineNumber, 6)
				$item_id = TrayCreateItem(RemoveExtension($item_text), $menu_id)
				TrayItemSetOnEvent(-1, "MenuRunScript")
				AddScriptToMenuList($scripts_menu, $item_id, $item_text, $full_item)
			endif
		next
	else
		TrayCreateItem("No scripts available", $menu_id)
		TrayItemSetState(-1, $TRAY_DISABLE)
	endif
endfunc




; Add script to script_menu array to easily access path, etc, later.
; Helper function for DigToMenu().
func AddScriptToMenuList(byref $array, byref $id, byref $text, byref $fullpath)
	if $id < 1 then return false
	if not IsArray($array) then
		global $array[1024][3]
	endif
	if $id >= UBound($array) then redim $array[$id+1024][3]
	$scripts_total += 1
	$array[$id][0] = $id
	$array[$id][1] = $text
	$array[$id][2] = $fullpath
	return $id
endfunc


; Manual unblock after X seconds.
func ActionUnBlocker()
	$block = false
	AdLibUnRegister("ActionUnBlocker")
endfunc




; Replaces @Center in a coordinate with the desktop center.
; Used by mouse and box positioning; true when replaced.
;
func SwitchCentrePos(byref $string, $xy)
	switch $xy
		case "x"
			$xy = "@DesktopWidth/2"
		case "y"
			$xy = "@DesktopHeight/2"
	endswitch
	$string = StringReplace($string, "@Center", $xy)
	if @Extended then return true
	return false
endfunc




; Set Catcher Matcher mode.
func SetCatcherMode($exactmatch)
	local $mode = 2
	if $exactmatch then $mode = 3
	if $case_sensitive = $OFF then $mode = 0-$mode
	return AutoItSetOption("WinTitleMatchMode", $mode)
endfunc



; And Reset.
func ResetCatcher($previous_mode)
	if $previous_mode then AutoItSetOption("WinTitleMatchMode", $previous_mode)
endfunc





; Clears the run queue and reloads to abort running tasks.
; Used by the abort hotkey.
;
func AbortKeyBind()
	debug("KeyBind ABORTED! Reload()..", @ScriptLineNumber, 1)

	if FileExists($runfile) and not FileDelete($runfile) then
		local $queue_handle = FileOpen($runfile, $FO_OVERWRITE + $FO_UTF8_NOBOM)

		if $queue_handle = -1 then
			debug("Unable to clear run queue during Abort(): " & $runfile, @ScriptLineNumber, 1)
		else
			FileClose($queue_handle)
			if not FileDelete($runfile) then debug("Run queue cleared but could not be deleted during Abort(): " & $runfile, @ScriptLineNumber, 1)
		endif
	endif

	DoReload(false, false)
endfunc




; Save fire-once + active-window state so a fresh instance picks up where
; this one left off. Called synchronously before Run() in DoReload().
; OnExit() alone is too late - the new instance may read the ini first.
func SaveTriggeredState()
	UsageShutdown()
	debug("SaveTriggeredState()", @ScriptLineNumber, 3)

	FinalizeSessionCounter()

	for $k = 1 to $triggered_windows[0][0]	;	 ↓ Full trigger string		↓ Grace Period					   ↓ Timestamp
		IniWrite($ini_path, $TRIGGERED_SECTION, $triggered_windows[$k][0], $triggered_windows[$k][1] & "**" & $triggered_windows[$k][2])
		debug("STORED Triggered Window: =>" & $triggered_windows[$k][0] & " = " & $triggered_windows[$k][1] & "**" & $triggered_windows[$k][2] & "<=", @ScriptLineNumber, 6)
	next

	if $current_window then
		IniWrite($ini_path, $my_name, "reload_active_title", $current_window)
		IniWrite($ini_path, $my_name, "reload_active_trigger", $current_window_trigger)
	endif
endfunc




; Forget any persisted window state, for paths that must start afresh.
func ClearTriggeredState()
	UsageShutdown()
	FinalizeSessionCounter()
	IniDelete($ini_path, $TRIGGERED_SECTION)
	IniDelete($ini_path, $my_name, "reload_active_title")
	IniDelete($ini_path, $my_name, "reload_active_trigger")
endfunc




; Windows version of a file lock.
func AcquireIniMutex($timeout=30000)
	if $ini_mutex then return true

	local $result = DllCall("kernel32.dll", "handle", "CreateMutexW", "ptr", 0, "bool", false, "wstr", "Global\KeyBindIniMutex")
	if @Error or not IsArray($result) or not $result[0] then return false

	$ini_mutex = $result[0]
	$result = DllCall("kernel32.dll", "dword", "WaitForSingleObject", "handle", $ini_mutex, "dword", $timeout)

	if not @Error and IsArray($result) then
		switch $result[0]
			case $MUTEX_WAIT_OBJECT, $MUTEX_WAIT_ABANDONED
				return true
		endswitch
	endif

	ReleaseIniMutex(false)
	return false
endfunc



; Releases and closes the ini file mutex handle.
; Used on reload and shutdown paths.
;
func ReleaseIniMutex($owned=true)
	if not $ini_mutex then return
	if $owned then DllCall("kernel32.dll", "bool", "ReleaseMutex", "handle", $ini_mutex)
	DllCall("kernel32.dll", "bool", "CloseHandle", "handle", $ini_mutex)
	$ini_mutex = 0
endfunc




; Installs bundled example scripts.
; First run seeds every script; later runs add only the untouched Show Me set.
;
func InstallScripts()

	debug("InstallScripts()   -------------------------------------------->", @ScriptLineNumber, 3)

	if not FileExists($scripts_dir) then
		DirCreate($scripts_dir & "\Examples\Speech") ; creates parents, too.
		FileInstall("Resources\Scripts\ShowMe.kc", $scripts_dir & "\ShowMe.kc")
		FileInstall("Resources\Scripts\Control-Freak.kc", $scripts_dir & "\Examples\Control-Freak.kc")
		FileInstall("Resources\Scripts\Drag+Drop-eBay-Image.kc", $scripts_dir & "\Examples\Drag+Drop-eBay-Image.kc")
		FileInstall("Resources\Scripts\E-flat minor sixth.kc", $scripts_dir & "\Examples\E-flat minor sixth.kc")
		FileInstall("Resources\Scripts\ShowMe.kc", $scripts_dir & "\Examples\ShowMe.kc")
		FileInstall("Resources\Scripts\Speech\Close the door please.kc", $scripts_dir & "\Examples\Speech\Close the door please.kc")
		FileInstall("Resources\Scripts\Speech\Hazel.kc", $scripts_dir & "\Examples\Speech\Hazel.kc")
		FileInstall("Resources\Scripts\Speech\Read my Blog.kc", $scripts_dir & "\Examples\Speech\Read my Blog.kc")
		FileInstall("Resources\Scripts\Speech\Read a URL2.kc", $scripts_dir & "\Examples\Speech\Read a URL2.kc")
		; FileInstall("Resources\Scripts\Speech\Shut Up.kc", $scripts_dir & "\Examples\Speech\Shut Up.kc")
		FileInstall("Resources\Scripts\Speech\Test1.kc", $scripts_dir & "\Examples\Speech\Test1.kc")
		FileInstall("Resources\Scripts\Speech\Test2.kc", $scripts_dir & "\Examples\Speech\Test2.kc")
		FileInstall("Resources\Scripts\Speech\Test3.kc", $scripts_dir & "\Examples\Speech\Test3.kc")
		FileInstall("Resources\Scripts\Speech\Use XML.kc", $scripts_dir & "\Examples\Speech\Use XML (click me!).kc")
		FileInstall("Resources\Scripts\Speech\Variable Speed & Pitch.kc", $scripts_dir & "\Examples\Speech\Variable Speed & Pitch.kc")
		FileInstall("Resources\Scripts\Speech\Speech.xml", $scripts_dir & "\Examples\Speech\Speech.xml")
		FileInstall("Resources\Scripts\Speech\Read Great Expectations by Charles Dickens.kc", $scripts_dir & "\Examples\Speech\Read Great Expectations by Charles Dickens.kc")
		FileInstall("Resources\Scripts\Speech\Use SSML.kc", $scripts_dir & "\Examples\Speech\Use SSML (click me!).kc")
		FileInstall("Resources\Scripts\Speech\Proper SSML.xml", $scripts_dir & "\Examples\Speech\Proper SSML.xml")
		FileInstall("Resources\Scripts\Speech\Wake Up!.kc", $scripts_dir & "\Examples\Speech\Wake Up!.kc")
	endif

	local $show_me_dir = $scripts_dir & "\Show Me"
	if not FileExists($show_me_dir) and DirCreate($show_me_dir) then
		FileInstall("Resources\Scripts\Show Me\A six-second timer.kc", $show_me_dir & "\A six-second timer.kc", $FC_NOOVERWRITE)
		FileInstall("Resources\Scripts\Show Me\Choices and loops.kc", $show_me_dir & "\Choices and loops.kc", $FC_NOOVERWRITE)
		FileInstall("Resources\Scripts\Show Me\Clipboard viewer.kc", $show_me_dir & "\Clipboard viewer.kc", $FC_NOOVERWRITE)
		FileInstall("Resources\Scripts\Show Me\HotKeys and reports.kc", $show_me_dir & "\HotKeys and reports.kc", $FC_NOOVERWRITE)
		FileInstall("Resources\Scripts\Show Me\Speech and sound.kc", $show_me_dir & "\Speech and sound.kc", $FC_NOOVERWRITE)
		FileInstall("Resources\Scripts\Show Me\Text workshop.kc", $show_me_dir & "\Text workshop.kc", $FC_NOOVERWRITE)
		FileInstall("Resources\Scripts\Show Me\Window choreography.kc", $show_me_dir & "\Window choreography.kc", $FC_NOOVERWRITE)
	endif
endfunc






func ___________________________________ABOUT()
endfunc



; Cute About Box.
;
func DoAboutBox()

	debug("DoAboutBox()   ------------------------------------------------>", @ScriptLineNumber, 3)

	if $about_open then
		WinActivate($GUI_About)
		return
	endif
	$about_open = true

	$about_event_mode = AutoItSetOption("GUIOnEventMode", 1)
	$about_coord_mode = AutoItSetOption("GUICoordMode", 0)

	local $aw = 372
	local $ah = 169
	local $pic = KeyBindTempDir() & "\KeyBind_48.gif"
	local $about_x = Int(WindowPositionCoord(KeyBindIniRead($ini_path, $my_name, "about_x", -1), "x"))
	local $about_y = Int(WindowPositionCoord(KeyBindIniRead($ini_path, $my_name, "about_y", @DesktopHeight/4), "y"))
	$GUI_About = GUICreate(" About " & $my_name & ".. ", $aw, $ah, $about_x, $about_y, $WS_CAPTION, $WS_EX_TOPMOST)
	; local $dialog_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	GUISetFont(8.5, $FW_NORMAL, $GUI_FONTNORMAL, "Consolas", $GUI_About, 5)
	GUISetOnEvent($GUI_EVENT_CLOSE, "CloseAbout", $GUI_About)

	if $debug_level  then
		GUISetCoord($aw-75, 5)
		GUICtrlCreateButton("debug log", 0, 0, 70, 20, BitOr($WS_TABSTOP,$BS_FLAT))
		GUICtrlSetOnEvent(-1, "AboutDebugLog")
	endif

	GUISetCoord(13, 3)

	FileInstall("Resources\KeyBind_48.gif", $pic)
	GUICtrlCreatePic($pic, 0, 0, 48, 48)
	GUICtrlSetTip(-1, " Click me to toggle the elapsed runtime readout..  ")
	GUICtrlSetOnEvent(-1, "AboutClickIcon")

	GUICtrlCreateLabel($my_name & " v" & $VERSION & " '" & $build_name & "'", 59, 14)
	GUICtrlCreateLabel(chr(169) & " corz.org 2017-" & @Year, 0, 15)

	GUISetCoord(15, 54)
	GUICtrlCreateLabel($my_name & 	" enables you to create custom keyboard shortcuts " & _
									"(so you can use 'Esc' to close a window in Explorer, for example), " & _
									"as well as quite a few other tricks you might want activated with a HotKey, " & _
									"Trigger or Schedule. " & $MSG_LF  & $MSG_LF & _
									"Do you want to visit the " & $my_name & " web page at this time? ", 0, 0, $aw-25, $ah-85) ; -59, 20

	GUISetCoord(15, $ah-25)
	$launched_time = GUICtrlCreateLabel("", 0, 0, 140, 25)
	if $show_runtime = $OFF then GUICtrlSetState(-1, $GUI_HIDE)
	GUICtrlSetTip(-1, " Click the main KeyBind icon to toggle this display.")

	GUISetCoord($aw-170, $ah-25)
	GUICtrlCreateButton("Nah", 0, 0, 75, 20, BitOr($WS_TABSTOP,$BS_FLAT))
	GUICtrlSetOnEvent(-1, "CloseAbout")
	GUICtrlSetTip(-1, " Click here to close the About Box..  ")

	local $GUI_About_OK = GUICtrlCreateButton("Okay", 85, 0, 75, 20, BitOr($WS_TABSTOP,$BS_FLAT))
	GUICtrlSetOnEvent(-1, "AboutOK")
	GUICtrlSetTip(-1, " Click here to close the About Box and visit the KeyBind web site..  ")

	local $vbit = "x86"
	if @AutoItX64 = 1 then $vbit = "x64"
	GUISetCoord($aw-26, 29)
	$about_link_label = GUICtrlCreateLabel($vbit, 0, 0, 18, 12)
	GUICtrlSetOnEvent(-1, "GoSysInfoBox")
	GUICtrlSetTip(-1, " Click here for system info.. ")

	GUICtrlSetState($GUI_About_OK, $GUI_FOCUS)
	GUISetState(@SW_SHOW, $GUI_About)
	TrayItemSetState($tray_about_box, $TRAY_DISABLE)
	global $time_sec = @Sec
	$about_link_hover = false
	debug("DoAboutBox() dialog shown", @ScriptLineNumber, 4)
endfunc


; Updates the About dialog runtime label once per second.
; Used by the About dialog timer.
func SetAboutTime()
	if @Sec <> $time_sec then
		GUICtrlSetData($launched_time, "Runtime: " & SecondsToDHMS(_DateDiff ("s", $launch_time, _NowCalcDate() & " " & _NowTime()), false))
		$time_sec = @Sec
	endif
endfunc


; Shows the system info box modelessly above the About dialog.
; Used by the About dialog button.
func GoSysInfoBox()
	SysInfoCreate($my_name, $warning_color)
endfunc


; Toggles Runtime visibility from the About icon and saves the new state.
; Reads show_runtime, ini_path and my_name. ApplyOptionValue() updates the
; About label and any open Options checkbox without triggering another save.
; Takes no parameters and returns no value; writes show_runtime once.
func AboutClickIcon()
	ApplyOptionValue("show_runtime", GetToggledState($show_runtime))
	IniWriteCheckBoxValue($ini_path, $my_name, "show_runtime", $show_runtime)
endfunc


func CloseAbout()
	if not $about_open and not $GUI_About then return false
	$about_open = false
	if WinExists($GUI_About) then
		local $about_position = WinGetPos($GUI_About)
		if IsArray($about_position) then
			IniWrite($ini_path, $my_name, "about_x", WindowPositionCoord($about_position[0], "x", true, $about_position))
			IniWrite($ini_path, $my_name, "about_y", WindowPositionCoord($about_position[1], "y", true, $about_position))
		endif
		GUIDelete($GUI_About)
	endif
	FileDelete(KeyBindTempDir() & "\KeyBind_48.gif")
	AutoItSetOption("GUIOnEventMode", $about_event_mode)
	AutoItSetOption("GUICoordMode", $about_coord_mode)
	$launched_time = ""
	$about_open = ""
	$GUI_About = ""
	$time_sec = ""
	TrayItemSetState($tray_about_box, $TRAY_ENABLE)
	return true
endfunc


; Checks About box once per pass.
; Runs from CheckStuff() while the About box is open.
func ServiceAboutBox()
	if not $about_open then return false
	if not WinExists($GUI_About) then return CloseAbout()
	SetAboutTime()
	local $mouse = GUIGetCursorInfo($GUI_About)
	if not IsArray($mouse) then return true
	if $mouse[4] <> $about_link_hover then
		if $mouse[4] = $about_link_label and $about_link_hover = false then
			$about_link_hover = $mouse[4]
			GUICtrlSetColor($about_link_label, $COLOR_LINK_HOVER)
			GUISetCursor(0, 1, $GUI_About)
		else
			GUICtrlSetColor($about_link_label, default)
			GUISetCursor()
			$about_link_hover = false
		endif
	endif
	return true
endfunc



func AboutOK()
	VisitUrl($my_url)
	CloseAbout()
endfunc




func AboutDebugLog()
	OpenSomething($debug_log, true)
	CloseAbout()
endfunc






func _____________________________QUIT_RELOAD()
endfunc




func TrayDoReload()
	DoReload(true)
endfunc


; KeyBind corner of the system temp folder, home of the session counter.
func OpenTempDir()
	OpenSomething(KeyBindTempDir())
endfunc




; Bye Now!
func DoReload($save_state=true, $preserve_command_line=true)

	if not AcquireIniMutex() then
		debug("Timed out waiting for the INI mutex.", @ScriptLineNumber, 1)
		return
	endif

	if $save_state then
		SaveTriggeredState()
	else
		ClearTriggeredState()
	endif

	$skip_state_save = true
	UnSetHotKeys() ; yes, twice! but we want this done here before the Run()
	local $reload_command = '"' & @AutoItExe & '"'

	if $preserve_command_line then
		; A reload is a manual launch; the startup flag must not survive it.
		local $reload_arguments = StringReplace(" " & $CmdLineRaw & " ", " " & $STARTUP_LAUNCH_FLAG & " ", " ")
		$reload_command &= " " & StringStripWS($reload_arguments, $STR_STRIP_ENDS)
	elseif not @Compiled then
		$reload_command &= ' "' & @ScriptFullPath & '"'
	endif

	if not SaveCountdownSnapshot() then
		$skip_state_save = false
		if $suspended = $OFF then SetHotKeys()
		ReleaseIniMutex()
		UsageSync()
		DisplayTooltipMessage("Reload cancelled: countdown state could not be saved.", 3000, $TIP_TITLE)
		return false
	endif
	$countdown_reload_pending = true
	Run($reload_command, "", @SW_HIDE)

	Quit(-99)
endfunc



func DoQuit()
	Quit(-9)
endfunc



func TrayDoQuit()
	Quit(0)
endfunc




; Really, Bye!
; Well, almost.
func Quit($ext=0)

	LogScheduleEvent("QUIT requested")
	HotKeySet($abort_hotkey)
	UnSetHotKeys()

	; User's Shutdown Task, if there is one.
	local $shutdown_task = KeyBindIniRead($ini_path, $my_name, "shutdown_task", "")

	if $shutdown_task then
		$current_trigger = "shutdown"
		KeyBindAction($shutdown_task)
	endif

	exit $ext
endfunc



; Essential shut-down stuff.
;
func OnExit()
	ServerStop()
	UsageShutdown()
	LogScheduleEvent("EXIT method=" & @ExitMethod)
	ProcessExitEvents()
	CloseDimensionPlucker()
	CloseMouseWin(false, false)
	StopMouseInput(false)
	RecorderCancel(false)
	StopForegroundWatcher()
	StopSessionWatcher()
	StopAllSentinelWatchers()
	CleanupBeeps(true)
	$sequence_count = IniWrite($ini_path, $my_name, "sequence_count", $sequence_count)
	if not $skip_state_save then SaveTriggeredState()
	DeleteDefaultStringsIni()
	ReleaseIniMutex()
	; The Sentinel Map is released automatically when the process exits.
endfunc




; The session is ending. "Logout" fires on a sign-out; "Shutdown" on a
; Windows shutdown or restart. Manual exits (tray, abort HotKey, reload)
; fire neither; they run the built-in shutdown_task instead. Windows is on
; its way out, so the tasks only get a few seconds. Keep them quick.
;
func ProcessExitEvents()
	if $exit_system_event_fired then return
	local $exit_method = @ExitMethod
	if $exit_method <> $EXITCLOSE_BYLOGOFF and $exit_method <> $EXITCLOSE_BYSHUTDOWN then return
	if $suspended <> $ON and $suspended <> $OFF then return ; prefs not loaded yet.

	if $suspended = $OFF then
		if $exit_method = $EXITCLOSE_BYLOGOFF then
			RunSystemEventTasks("Logout")
		else
			RunSystemEventTasks("Shutdown")
		endif
	endif
endfunc




; Delete the session's TRUTH file, if it exists.
;
func DeleteDefaultStringsIni()
	if $default_strings_ini = "" then return false
	local $old_truth = $default_strings_ini
	$default_strings_ini = ""
	if not FileExists($old_truth) then return false
	return FileDelete($old_truth)
endfunc





func __________________________________BACKUP()
endfunc


; Update the users ini with any new settings (unless we force settings)
; Leave their old examples and comments intact.
;
; Version-upgrade ini backups go to BackUp.zip first, then the BackUp
; folder, then beside the ini. The BackUp folder stays NTFS-compressed.
; When neither target exists the user is asked once and the answer is
; stored as backup_store (zip, folder or root) for future upgrades.
;
; Create an empty zip archive so the archiver can open it.
;
func EnsureEmptyZip($zip_path)
	if FileExists($zip_path) then return true
	local $handle = FileOpen($zip_path, $FO_OVERWRITE + $FO_CREATEPATH)
	if $handle = -1 then return false
	FileWrite($handle, "PK" & Chr(5) & Chr(6) & StringRepeat(Chr(0), 18))
	FileClose($handle)
	return FileExists($zip_path)
endfunc




; Quote one string for a single-quoted PowerShell command argument.
; Doubling is the escaping. Used by the zip updater.
;
func ZipPsQuote($text)
	return StringReplace($text, "'", "''")
endfunc


; Add or replace one file entry in a zip through .NET ZipFile in Update
; mode. Works on a sibling copy and moves it over the original only
; after verification, so a failed update never touches the archive.
; Runs PowerShell synchronously and returns true only when the process
; exits cleanly with the entry present at the expected uncompressed
; size. Existing entries keep their own methods and metadata; only the
; named entry is replaced. Used by ZipAddFile().
;
func ZipUpdateEntry($zip_path, $disk_path, $entry_name, $expect_size)
	local $manifest[2] = [1, "F|" & $entry_name & "|" & $disk_path & "|" & Int($expect_size)]
	return ZipUpdateManifest($zip_path, $manifest)
endfunc


; Apply one manifest of zip changes through .NET ZipFile. The manifest
; holds counted F|entry|disk|size and D|entry lines. Works on a sibling
; copy in a single PowerShell invocation and moves it over the original
; only after every entry is present, size-checked and fully read back,
; so a failed update never touches the archive. Returns true on verified
; success, false otherwise with leftovers deleted. Used by
; ZipUpdateEntry() and ZipAddFolder().
;
func ZipUpdateManifest($zip_path, byref $manifest)
	if $manifest[0] < 1 then return false
	local $tmp_path = $zip_path & ".tmp"
	if not FileCopy($zip_path, $tmp_path, $FLAG_OVERWRITE) then return false
	local $manifest_path = KeyBindTempDir() & "\zipmanifest_" & @AutoItPID & ".txt"
	local $out = FileOpen($manifest_path, $FO_OVERWRITE + $FO_CREATEPATH + $FO_UTF8)
	if $out = -1 then
		FileDelete($tmp_path)
		return false
	endif
	for $i = 1 to $manifest[0]
		if not FileWrite($out, $manifest[$i] & @LF) then
			FileClose($out)
			FileDelete($manifest_path)
			FileDelete($tmp_path)
			return false
		endif
	next
	FileClose($out)
	local $check_manifest = FileRead($manifest_path)
	if @error then
		FileDelete($manifest_path)
		FileDelete($tmp_path)
		return false
	endif
	local $check_rows = StringSplit($check_manifest, @LF, $STR_ENTIRESPLIT)
	if $check_rows[0] <> $manifest[0] + 1 then
		FileDelete($manifest_path)
		FileDelete($tmp_path)
		return false
	endif
	local $dollar = Chr(36) ; PowerShell variable sigil; a literal $ would interpolate here.
	local $script = $dollar & "ErrorActionPreference='Stop';" & _
		"Add-Type -AssemblyName System.IO.Compression.FileSystem;" & _
		$dollar & "rows=@(foreach(" & $dollar & "line in [IO.File]::ReadAllLines('" & ZipPsQuote($manifest_path) & "')){" & _
		"if(" & $dollar & "line -ne ''){" & $dollar & "line}});" & _
		"if(" & $dollar & "rows.Count -lt 1){exit 1};" & _
		$dollar & "zip=[System.IO.Compression.ZipFile]::Open('" & ZipPsQuote($tmp_path) & "','Update');" & _
		"try{" & _
		"foreach(" & $dollar & "line in " & $dollar & "rows){" & _
		$dollar & "p=" & $dollar & "line.Split('|');" & _
		"if(" & $dollar & "p.Count -lt 2 -or (" & $dollar & "p[0] -ne 'D' -and " & $dollar & "p[0] -ne 'F')){exit 1};" & _
		"if(" & $dollar & "p[0] -eq 'D'){" & $dollar & "old=" & $dollar & "zip.GetEntry(" & $dollar & "p[1]);" & _
		"if(" & $dollar & "old){" & $dollar & "old.Delete()};" & $dollar & "zip.CreateEntry(" & $dollar & "p[1])|Out-Null}" & _
		"else{if(" & $dollar & "p.Count -lt 4){" & "exit 1};" & $dollar & "old=" & $dollar & "zip.GetEntry(" & $dollar & "p[1]);" & _
		"if(" & $dollar & "old){" & $dollar & "old.Delete()};" & _
		"[System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(" & $dollar & "zip," & $dollar & "p[2]," & $dollar & "p[1],'Optimal')|Out-Null}}" & _
		"}finally{" & $dollar & "zip.Dispose()};" & _
		$dollar & "zr=[System.IO.Compression.ZipFile]::Open('" & ZipPsQuote($tmp_path) & "','Read');" & _
		$dollar & "ok=$true;" & _
		"try{" & _
		"foreach(" & $dollar & "line in " & $dollar & "rows){" & _
		$dollar & "p=" & $dollar & "line.Split('|');" & _
		$dollar & "e=" & $dollar & "zr.GetEntry(" & $dollar & "p[1]);" & _
		"if(!" & $dollar & "e){" & $dollar & "ok=$false;break};" & _
		"if(" & $dollar & "p[0] -eq 'F'){" & _
		"if(" & $dollar & "e.Length -ne [long]" & $dollar & "p[3]){" & $dollar & "ok=$false;break};" & _
		$dollar & "rs=" & $dollar & "e.Open();" & _
		"try{" & $dollar & "buf=New-Object byte[] 65536;" & _
		"while((" & $dollar & "n=" & $dollar & "rs.Read(" & $dollar & "buf,0,65536)) -gt 0){}}" & _
		"catch{" & $dollar & "ok=$false;break}" & _
		"finally{" & $dollar & "rs.Dispose()}}}" & _
		"}finally{" & $dollar & "zr.Dispose()};" & _
		"if(!" & $dollar & "ok){exit 1}"
	local $exit_code = RunWait("powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command """ & $script & """", "", @SW_HIDE)
	local $launch_error = @error
	FileDelete($manifest_path)
	if $launch_error or $exit_code <> 0 then
		FileDelete($tmp_path)
		return false
	endif
	if not FileMove($tmp_path, $zip_path, $FLAG_OVERWRITE) then
		FileDelete($tmp_path)
		return false
	endif
	return true
endfunc


; Add a whole folder to a zip with one synchronous .NET ZipFile update.
; The entire folder is inside the archive, whole tree intact. Takes an optional
; skip flag; when true the Logs backup directory and the live debug, server
; and schedule logs are left out. Returns true once every entry is present,
; size-checked and fully read back, false otherwise with the original left
; alone, quietly. Used by the export functions alongside ZipAddFile().
;
func ZipAddFolder($zip_path, $source_dir, $skip_logs=false)
	if not FileExists($source_dir) then return false
	if not EnsureEmptyZip($zip_path) then return false
	local $root_name = $source_dir
	while StringRight($root_name, 1) = "\" or StringRight($root_name, 1) = "/"
		$root_name = StringTrimRight($root_name, 1)
	wend
	$root_name = StringReplace(BaseName($root_name), "\", "/")
	if not $root_name then return false
	local $manifest[1] = [0]
	ArrayAppendFast($manifest, "D|" & $root_name & "/")
	if not ZipCollectFolderTree($source_dir, $root_name & "/", 0, $manifest, $skip_logs) then return false
	return ZipUpdateManifest($zip_path, $manifest)
endfunc


; Reports whether a disk path is a live log or inside the log backup folder.
; Takes the full disk path; reads $data_dir through LogsDir() and the live
; debug, server and schedule log paths. Returns true for the Logs directory
; itself, anything beneath it, or one of the live logs, false otherwise.
; ZipCollectFolderTree() uses this to keep logs out of the data export.
func IsLogPath($disk_path)
	local $lower = StringLower($disk_path)
	local $logs = StringLower(LogsDir())
	if $lower = $logs or StringLeft($lower, StringLen($logs) + 1) = $logs & "\" then return true
	if $lower = StringLower($debug_log) then return true
	if $lower = StringLower($server_log) then return true
	if $lower = StringLower($data_dir & "\Schedules.log") then return true
	return false
endfunc


; Collect one tree level into a manifest of F|entry|disk|size and
; D|entry lines, depth-capped against junction loops. Directory entries
; come first so empty folders survive. An unreadable directory fails the
; whole collection; only a missing search on an existing directory
; counts as empty, matching FolderSyncScanOneDir(). An optional skip flag
; leaves the Logs backup directory and live logs out. Returns false on
; the first failure. Runs from ZipAddFolder().
;
func ZipCollectFolderTree($disk_dir, $entry_base, $depth, byref $manifest, $skip_logs=false)
	if $depth > $ZIP_MAX_DEPTH then return false
	local $data = DllStructCreate($tagWIN32_FIND_DATA)
	if @error then return false
	local $handle = _WinAPI_FindFirstFile($disk_dir & "\*", $data)
	if @error then
		if @extended <> $ERROR_FILE_NOT_FOUND or not FileExists($disk_dir) then return false
		return true
	endif
	local $first = true
	while true
		local $item = ""
		if $first then
			$item = DllStructGetData($data, "cFileName")
			$first = false
		elseif _WinAPI_FindNextFile($handle, $data) then
			$item = DllStructGetData($data, "cFileName")
		elseif @extended = $ERROR_NO_MORE_FILES then
			exitloop
		else
			_WinAPI_FindClose($handle)
			return false
		endif
		if $item = "." or $item = ".." then continueloop
		local $disk_path = $disk_dir & "\" & $item
		local $entry_name = $entry_base & StringReplace($item, "\", "/")
		if $skip_logs and IsLogPath($disk_path) then continueloop
		if StringInStr(FileGetAttrib($disk_path), "D") then
			ArrayAppendFast($manifest, "D|" & $entry_name & "/")
			if not ZipCollectFolderTree($disk_path, $entry_name & "/", $depth + 1, $manifest, $skip_logs) then
				_WinAPI_FindClose($handle)
				return false
			endif
		else
			local $item_size = FileGetSize($disk_path)
			if @error then
				_WinAPI_FindClose($handle)
				return false
			endif
			ArrayAppendFast($manifest, "F|" & $entry_name & "|" & $disk_path & "|" & $item_size)
		endif
	wend
	_WinAPI_FindClose($handle)
	return true
endfunc


; Add one file to a zip with a synchronous .NET ZipFile update.
; $entry_name renames the file inside the archive. Brackets become parens in
; the staged name. The staged copy is deleted only after the entry lands; a
; false result leaves it in place. Returns true once the entry is verified
; back from the archive, false otherwise, quietly.
;
func ZipAddFile($zip_path, $source_path, $entry_name="")
	if not FileExists($source_path) then return false
	if not EnsureEmptyZip($zip_path) then return false
	local $final_name = $entry_name
	if not $final_name then $final_name = Basename($source_path)
	$final_name = StringReplace($final_name, "\", "/")
	while StringLeft($final_name, 1) = "/"
		$final_name = StringTrimLeft($final_name, 1)
	wend
	if not $final_name then return false
	local $stage_path = $source_path
	local $staged = false
	if $entry_name and $entry_name <> Basename($source_path) then
		local $safe_name = StringReplace(StringReplace($entry_name, "[", "("), "]", ")")
		$stage_path = KeyBindTempDir() & "\" & $safe_name
		if not FileCopy($source_path, $stage_path, $FLAG_OVERWRITE) then return false
		if not FileExists($stage_path) then return false
		$staged = true
	endif
	local $expect_size = FileGetSize($stage_path)
	if @error then return false
	if not ZipUpdateEntry($zip_path, $stage_path, $final_name, $expect_size) then return false
	if $staged then FileDelete($stage_path)
	return true
endfunc


; One-time backup choice. Returns "zip", "folder", "root" or "" when closed with X.
;
func AskBackupStore()
	local $choices[4] = [3, "Zip the BackUp", "Store in BackUp folder", "Next to KeyBind.ini"]
	local $choice = UserDialog($my_name, "During upgrade, KeyBind makes a backup of its ini file." & @LF & @LF & _
										"How would you like these backups be stored?", $choices, default, default, 0, true, false, false, _
										$HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, $ini_path, $my_name, true, true, "shell32.dll", 24)
	switch $choice
		case 1
			return "zip"
		case 2
			return "folder"
		case 3
			return "root"
	endswitch
	return ""
endfunc


; Back up any data file, honouring BackUp.zip, the BackUp folder then
; the stored backup_store choice, in that order.
;
func BackupDataFile($source_path, $backup_name)
	local $data_dir = GetParent($ini_path)
	local $zip_path = $data_dir & "\BackUp.zip"
	local $backup_dir = $data_dir & "\BackUp"
	if FileExists($zip_path) then
		if ZipAddFile($zip_path, $source_path, $backup_name) then return true
		if FileExists($backup_dir) then
			if FileCopy($source_path, $backup_dir & "\" & $backup_name) then return true
		endif
		if FileCopy($source_path, $data_dir & "\" & $backup_name) then return true
		return false
	endif
	if FileExists($backup_dir) then
		if FileCopy($source_path, $backup_dir & "\" & $backup_name) then return true
	endif
	local $stored = KeyBindIniRead($ini_path, $my_name, "backup_store", "")
	switch $stored
		case "zip"
			if EnsureEmptyZip($zip_path) then
				if ZipAddFile($zip_path, $source_path, $backup_name) then return true
			endif
		case "folder"
			DirCreate($backup_dir)
			CompressBackupDir($backup_dir)
			if FileCopy($source_path, $backup_dir & "\" & $backup_name) then return true
		case "root"
			if FileCopy($source_path, $data_dir & "\" & $backup_name) then return true
	endswitch
	if $stored = "zip" or $stored = "folder" or $stored = "root" then
		if FileCopy($source_path, $data_dir & "\" & $backup_name) then return true
		return false
	endif
	local $choice = AskBackupStore()
	switch $choice
		case "zip"
			IniWrite($ini_path, $my_name, "backup_store", "zip")
			if EnsureEmptyZip($zip_path) then
				if ZipAddFile($zip_path, $source_path, $backup_name) then return true
			endif
			if FileCopy($source_path, $data_dir & "\" & $backup_name) then return true
			return false
		case "folder"
			IniWrite($ini_path, $my_name, "backup_store", "folder")
			DirCreate($backup_dir)
			CompressBackupDir($backup_dir)
			if FileCopy($source_path, $backup_dir & "\" & $backup_name) then return true
			return false
		case "root"
			IniWrite($ini_path, $my_name, "backup_store", "root")
			if FileCopy($source_path, $data_dir & "\" & $backup_name) then return true
			return false
	endswitch
	if FileCopy($source_path, $data_dir & "\" & $backup_name) then return true
	return false
endfunc



; Back up the user ini before a version upgrade, honouring BackUp.zip,
; the BackUp folder then the stored backup_store choice, in that order.
;
func BackupVersionIni($old_version)
	local $stamp = StringRegExpReplace(GetUserDate($ini_path, $my_name, "date_format"), '[\\/:*?"<>|]', "-")
	local $backup_name = "[" & $stamp & "@" & @Hour & "." & @Min & "][v" & $old_version & "]" & $my_name & ".ini"
	return BackupDataFile($ini_path, $backup_name)
endfunc




; Compress a folder and everything in it.
func CompressBackupDir($backup_dir)
	return CompressDir($backup_dir)
endfunc


; NTFS-compress one folder and everything in it. 
; BackUp compression and the Server folder share this.
func CompressDir($dir)
	Run(@ComSpec & ' /c compact.exe /C /S:"' & $dir & '"', "", @SW_HIDE)
	return true
endfunc


; Reports live in their own compressed folder in the data dir, not loose at
; the top. Idea being; users keep them around.
func ServerDir()
	return $data_dir & "\Server"
endfunc


; Makes the Server directory available for generated reports and their assets.
; Reads $data_dir through ServerDir(); returns true when the directory is
; writeable, false for directory creation, README installation or write-test
; failure. A missing directory is created, compressed and supplied with
; README.txt. Existing directories skip compression and README installation,
; including when the README has been deleted. Saves no settings.
func EnsureServerDir()
	local $server_dir = ServerDir()
	if not FileExists($server_dir) then
		DirCreate($server_dir)
		if not FileExists($server_dir) then return false
		CompressDir($server_dir)
		if not FileInstall("Resources\README-Server.txt", $server_dir & "\README.txt", $FC_NOOVERWRITE) then return false
	endif
	return IsServerDirWriteable($server_dir)
endfunc


; Drop a temp file into the dir, see if that works. If not returns false.
func IsServerDirWriteable($server_dir)
	return TestFileWrite($server_dir & "\.write_test_" & @AutoItPID)
endfunc


; Locate the timestamped log backup directory and optionally create it. Takes
; a Boolean create flag and reads $data_dir. Returns Logs as a full path, or
; false with @error 1 if requested creation fails. On creation, calls
; CompressDir() to request NTFS compression through background compact.exe.
; Existing directories do not repeat that request. Reading a path alone
; creates nothing. BackupFile() shares this; live logs stay where they are.
func LogsDir($create=false)
	local $path = $data_dir & "\Logs"
	if $create and not FileExists($path) then
		if not DirCreate($path) then return SetError(1, 0, false)
		CompressDir($path)
	endif
	return $path
endfunc


; The Server folder cannot be created or written. WTF!
func ReportDirUnavailable($parent=0)
	local $ok[2] = [1, "OK"]
	UserDialog("Server folder cannot be created! W*F!", "KeyBind could not create its Server folder:" & $MSG_LF & $MSG_LF & ServerDir() & $MSG_LF & $MSG_LF & _
				"This report will not be written.", $ok, default, default, 0, true, false, true, _
				$HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, $ini_path, $my_name, true, true, "shell32.dll", -237, $parent, 1)
	return false
endfunc




; Upgrades the user ini with new defaults and keeps a backup.
; Used when the version changes; false when already current or the
; backup fails, so a failed backup stops the upgrade.
;
func UpdateIniFile($new_version, $clean_comments=$OFF, $forced_settings="", $no_new_prefs="")

 debug("", @ScriptLineNumber, 7)
 debug("UpdateIniFile(" & $new_version & "," & $clean_comments  & "," & $forced_settings & ")", @ScriptLineNumber, 7)

	if $clean_comments = default then $clean_comments = $OFF
	if $forced_settings = default then $forced_settings = ""
	if $no_new_prefs = default then $no_new_prefs = ""

	debug("Update ini file: " & $ini_path & $LOG_LF, @ScriptLineNumber, 7)

	local $old_version = KeyBindIniRead($ini_path, $my_name, "version", 0)
	local $vcomp = _VersionCompare($new_version, $old_version)

	; User's ini is up-to-date.
	switch $vcomp
		case 0, -1	; both equal
			return false
	endswitch

	; Backup their existing app.ini before upgrading.
	if not BackupVersionIni($old_version) then return false

	if $forced_settings then
		$forced_settings = StringSplit($forced_settings, ",")
	endif

	if $no_new_prefs then
		$no_new_prefs = StringSplit($no_new_prefs, ",")
	endif

	local $wrote = 0

	if not FileExists($ini_path) then
		FileInstall("Resources\KeyBind.ini", $ini_path)
	else
		; Create a temporary default strings.ini.
		local $tmp_ini_path = KeyBindTempDir() & "\TEMP_.ini"
		FileInstall("Resources\KeyBind.ini", $tmp_ini_path)
		local $existing_sections = KeyBindIniReadSectionNames($tmp_ini_path)

		; Sections in the skip list never gain defaults key by key.
		; Whole new sections land verbatim instead, comments included.
		if IsArray($existing_sections) then
			local $user_sections = KeyBindIniReadSectionNames($ini_path)
			for $i = 1 to $existing_sections[0]
				local $current_section = $existing_sections[$i]
				debug("SECTION:: =>" & $current_section & "<=", @ScriptLineNumber, 7)

				if not InArray($no_new_prefs, $current_section) then
				debug("Writing prefs to:: =>" & $current_section & "<=", @ScriptLineNumber, 7)

					local $section_missing = true
					if IsArray($user_sections) then
						for $j = 1 to $user_sections[0]
							if $user_sections[$j] = $current_section then
								$section_missing = false
								exitloop
							endif
						next
					endif

					if $section_missing then
						if AppendIniSectionRaw($tmp_ini_path, $ini_path, $current_section) then
							$wrote += 1
							continueloop
						endif
					endif

					local $this_section_data = KeyBindIniReadSection($tmp_ini_path, $current_section)
					debugPrintArray($this_section_data, "$this_section_data:", @ScriptLineNumber, 7)

					if IsArray($this_section_data) then
						for $k = 1 to $this_section_data[0][0]
							local $current_setting = $this_section_data[$k][0]
							debug("$current_setting: =>" & $current_setting & "<=", @ScriptLineNumber, 7)

							local $user_value = KeyBindIniRead($ini_path, $current_section, $current_setting, "")
							local $default_value = KeyBindIniRead($tmp_ini_path, $current_section, $current_setting, "")
							debug("$user_value: =>" & $user_value & "<=", @ScriptLineNumber, 7)
							debug("$default_value: =>" & $default_value & "<=", @ScriptLineNumber, 7)

							; If empty or gone, write the setting.
							; If it's different, leave it alone - they edited it.
							; Unless it's a forced pref, in which case they get the (new) default value.
							if not $user_value or InArray($forced_settings, $current_setting) then
								$wrote += 1
								IniWrite($ini_path, $current_section, $current_setting, $default_value)
							endif
						next
					endif
				endif
			next
		endif
	endif

	FileDelete($tmp_ini_path)

	; Purge the ini file of all comments.
	if $clean_comments = $ON then
		if _FileReadToArray($ini_path, $file_array) then
			for $i = 1 to $file_array[0]
				local $line = StringStripWS($file_array[$i], $STR_STRIP_ENDS)

				if StringLeft($line, 1) <> ";" then
					if $line then ArrayAdd($new_array, $line)
				endif
			next

			local $file_handle = Fileopen($ini_path, $FO_UNICODE+$FO_OVERWRITE)
			_FileWriteFromArray($file_handle, $new_array, 1)
			FileClose($file_handle)
		endif
	endif

	; Finally, update the version info in the ini file.
	IniWrite($ini_path, $my_name, "version", $new_version)

	debug($ini_path & " updated. Wrote: " & $wrote & " ini settings", @ScriptLineNumber, 2)
endfunc



; Append one default ini section to the user ini, comments included.
; Copies the header, the contiguous comment run above it, and every line
; through to the next section. LF-only, like the defailt file.
;
func AppendIniSectionRaw($src_ini, $dest_ini, $section)
	local $src = FileOpen($src_ini, $FO_UTF16_LE)
	if $src = -1 then return false
	local $block[1] = [0]
	local $pending[1] = [0]
	local $in_section = false
	while true
		local $line = FileReadLine($src)
		if @error then exitloop
		local $stripped = StringStripWS($line, $STR_STRIP_ENDS)
		if $stripped = "[" & $section & "]" then
			$in_section = true
			for $c = 1 to $pending[0]
				ArrayAdd($block, $pending[$c])
			next
			ArrayAdd($block, $line)
		elseif $in_section then
			if StringLeft($stripped, 1) = "[" and StringRight($stripped, 1) = "]" then exitloop
			ArrayAdd($block, $line)
		elseif StringLeft($stripped, 1) = ";" then
			ArrayAdd($pending, $line)
		else
			ReDim $pending[1]
			$pending[0] = 0
		endif
	wend
	FileClose($src)
	if not $block[0] then return false
	local $dest = FileOpen($dest_ini, $FO_APPEND+$FO_UTF16_LE)
	if $dest = -1 then return false
	for $i = 1 to $block[0]
		FileWrite($dest, $block[$i] & @LF)
	next
	FileClose($dest)
	return true
endfunc




; Installs optional first-run examples without replacing existing settings.
; Reads the supplied INI and globals ini_path and ini_schedules. Schedule:
; sections go to Schedules.ini without that prefix; other sections go to
; KeyBind.ini. Existing keys are retained. A newly added Take-A-Break starts
; one interval after installation. Returns true if every write succeeds,
; false for an unreadable section or failed write; earlier writes remain.
; Called once after the first-run dialogs when Other Samples is checked.
func InstallSampleSettings($sample_settings_file)

	local $sample_sections = IniReadSectionNames($sample_settings_file)
	if @error then return false
	IniReadSection($ini_schedules, "Take-A-Break")
	local $sample_break_new = @error <> 0
	for $sample_section_index = 1 to $sample_sections[0]
		local $sample_section = $sample_sections[$sample_section_index]
		local $sample_destination = $ini_path
		local $sample_target_section = $sample_section
		if StringLeft($sample_section, 9) = "Schedule:" then
			$sample_destination = $ini_schedules
			$sample_target_section = StringTrimLeft($sample_section, 9)
		endif
		local $sample_entries = IniReadSection($sample_settings_file, $sample_section)
		if @error then return false
		for $sample_entry_index = 1 to $sample_entries[0][0]
			if IniRead($sample_destination, $sample_target_section, $sample_entries[$sample_entry_index][0], @LF) = @LF then
				if not IniWrite($sample_destination, $sample_target_section, $sample_entries[$sample_entry_index][0], $sample_entries[$sample_entry_index][1]) then return false
			endif
		next
	next
	if $sample_break_new then
		if not AdvanceCustomScheduleDue("Take-A-Break", _NowCalc(), true) then return false
	endif
	return true
endfunc


; Insert the sample HotKeys after the last entry in [Global].
;
func InsertSampleHotKeys($ini_path, $sample_file)

	local $file_data = FileRead($ini_path)
	if @error then return false

	local $sample_data = FileRead($sample_file)
	if @error then return false

; The sample file ships its own [global] header, but the new ini already
; has [Global], and only the first block found is ever read. Drop the
; duplicate header so the sample keys join the live section. The two key
; lists share no names, so nothing is lost and the defaults keep priority.
	$sample_data = StringReplace($sample_data, "[global]", "", 1, $STR_CASESENSE)

	local $global_pos = StringInStr($file_data, @LF & "[Global]" & @LF, $STR_CASESENSE)
	if not $global_pos then return false

	local $insert_pos = StringInStr($file_data, @LF & "[", $STR_CASESENSE, 1, $global_pos + StringLen(@LF & "[Global]" & @LF))
	if not $insert_pos then $insert_pos = StringLen($file_data) + 1

	while $insert_pos > 1 and StringMid($file_data, $insert_pos - 1, 1) = @LF
		$insert_pos -= 1
	wend

	local $file_handle = FileOpen($ini_path, BitOr($FO_OVERWRITE, $FO_UTF16_LE))
	if $file_handle = -1 then return false

	local $written = FileWrite($file_handle, StringLeft($file_data, $insert_pos - 1) & $sample_data & StringTrimLeft($file_data, $insert_pos - 1))
	FileClose($file_handle)

	return $written <> 0

endfunc





; Compiler directives.
;

#Region

#pragma compile(AutoItExecuteAllowed, true)
; #pragma compile(ExecLevel, HighestAvailable)
#pragma compile(Compression, 9)

#AutoIt3Wrapper_LogFile="%scriptdir%\wrapper.log"

#AutoIt3Wrapper_Run_Au3Stripper=N
#Au3Stripper_Parameters=/StripOnly /rsln
#AutoIt3Wrapper_UseX64=Y
#AutoIt3Wrapper_UseUpx=N
#AutoIt3Wrapper_Run_AU3Check=Y
#AutoIt3Wrapper_AU3Check_Parameters=-d -w 1 -w 2 -w 3 -w- 4 -w 5 -w 6 -w 7 -v 1
#AutoIt3Wrapper_AU3Check_Stop_OnWarning=N
#AutoIt3Wrapper_Run_Stop_OnError=N


; I must get a shot of my son's Surface and see if this does anything!
#AutoIt3Wrapper_Res_HiDpi=Y


;	*** YOU MIGHT NEED TO USE FORWARD SLASHES IN RELATIVE PATHS - YMMV!!! **
#AutoIt3Wrapper_Icon=Resources\KeyBind.ico
#AutoIt3Wrapper_Res_Icon_Add=Resources\Script.ico
#AutoIt3Wrapper_Res_Icon_Add=Resources\Folder.ico
#AutoIt3Wrapper_Res_Icon_Add=Resources\ExportArrow.ico
#AutoIt3Wrapper_Res_Icon_Add=Resources\InsertArrow.ico
#AutoIt3Wrapper_Res_Icon_Add=Resources\SwitchArrow.ico
#AutoIt3Wrapper_Res_Icon_Add=Resources\Document.ico
#AutoIt3Wrapper_Res_Icon_Add=Resources\Clock.ico
#AutoIt3Wrapper_Res_Icon_Add=Resources\FolderDim.ico
#AutoIt3Wrapper_Res_Icon_Add=Resources\DocumentDim.ico
#AutoIt3Wrapper_Res_Icon_Add=Resources\Message.ico
#AutoIt3Wrapper_Res_Icon_Add=Resources\Web.ico
#AutoIt3Wrapper_Res_Icon_Add=Resources\KeyBindWorker.ico

; Free-Form Res Fields.
#AutoIt3Wrapper_Res_Field=Contact|software@corz.org
#AutoIt3Wrapper_Res_Field=Copyright|corz.org
#AutoIt3Wrapper_Res_Field=Instructions|Launch KeyBind.exe.
#AutoIt3Wrapper_Res_Field=Long Description|KeyBind is a Windows Automation tool enabling you to create tasks which can be triggered by HotKeys, Windows, Schedules and more. Save weeks of time every year, for the price of a free yacht!
#AutoIt3Wrapper_Res_Field=ProductName|KeyBind
#AutoIt3Wrapper_Res_Field=Publisher|corz.org
#AutoIt3Wrapper_Res_Field=Web Page|http://corz.org/
#AutoIt3Wrapper_Res_Field=Compiled|%date% %time%

; Application's resource info.
#AutoIt3Wrapper_Res_Comment=KeyBind
; This is the one that shows up in Process Explorer.
#AutoIt3Wrapper_Res_Description=KeyBind - from corz.org
#AutoIt3Wrapper_Res_LegalCopyright=corz.org
#AutoIt3Wrapper_Res_ProductVersion=1

;Build|debug	Build|Beta Release	Build|Public Release
#AutoIt3Wrapper_Res_Field=Build|Beta Release

; Copy latest binaries to app folders.
#AutoIt3Wrapper_Run_Before_Admin=Y
#AutoIt3Wrapper_Run_After_Admin=Y

; Stamp the schedules log, so build times can be correlated with schedule fires.
; #AutoIt3Wrapper_Run_Before=cmd /c echo BUILD-START %DATE% %TIME% >> "%APPDATA%\corz\KeyBind\Schedules.log"
; Kill my .exe if it is running. We'll use this new version immediately.
#AutoIt3Wrapper_Run_Before=taskkill /F /IM KeyBind.exe

; Clear last release's package, fresh one is built below.
#AutoIt3Wrapper_Run_Before=del /f /q "..\KeyBind.zip"
#AutoIt3Wrapper_Run_Before=del /f /q "..\KeyBind.hash"

#AutoIt3Wrapper_Run_Before=del /f /q "C:\Users\Dad\AppData\Roaming\corz\KeyBind\Server\KeyBind.css"
#AutoIt3Wrapper_Run_Before=del /f /q "C:\Users\Dad\AppData\Roaming\corz\KeyBind\Server\KeyBind.js"
#AutoIt3Wrapper_Run_Before=del /f /q "C:\Users\Dad\AppData\Roaming\corz\KeyBind\Server\Options.html"
#AutoIt3Wrapper_Run_Before=del /f /q "C:\Users\Dad\AppData\Roaming\corz\KeyBind\Server\AppUsage\AppUsage.html"

; Copy finished binaries to program files folder(s).
; Stamp the schedules log again, so build duration is visible. Absent on failed builds.
; #AutoIt3Wrapper_Run_After=cmd /c echo BUILD-DONE %DATE% %TIME% >> "%APPDATA%\corz\KeyBind\Schedules.log"
#AutoIt3Wrapper_Run_After=copy "C:\Program Files\corz\KeyBind\KeyBind.exe" "C:\Program Files\corz\KeyBind\KeyBind.exe.backup"
; #AutoIt3Wrapper_Run_After=copy "%outx64%" "C:\Program Files\corz\KeyBind\KeyBind.exe"
#AutoIt3Wrapper_Run_After=move "%outx64%" "C:\Program Files\corz\KeyBind\KeyBind.exe"

; ; Move latest binaries to distro folder (out of way of source pack).
; #AutoIt3Wrapper_Run_After=move /Y "%outx64%" "%scriptdir%\.\KeyBind\KeyBind.exe"

; #AutoIt3Wrapper_Run_After=copy "%scriptdir%\Resources\KeyBind.ini" "%scriptdir%\.\KeyBind\Data\KeyBind.ini"
; #AutoIt3Wrapper_Run_After=copy "%scriptdir%\Resources\Strings.ini" "%scriptdir%\.\KeyBind\Data\Strings.ini"
; #AutoIt3Wrapper_Run_After=copy "%scriptdir%\Resources\itstory.txt" "%scriptdir%\.\KeyBind\itstory.txt"

; ; #AutoIt3Wrapper_Run_After=copy "%scriptdir%/resources/QuickStart.txt" "./KeyBind/info/QuickStart.txt"
; ; #AutoIt3Wrapper_Run_After=copy "%scriptdir%/resources/QuickStart.txt" "./KeyBind_x64/info/QuickStart.txt"

; ; Backup this version of the script (dropped into backup.zip). So I don't have to remember to.
; #AutoIt3Wrapper_Run_After=copy "%in%" ".\%scriptfile% - %fileversion%.au3"

; ; ; delete temporary script (hmm. maybe not!).

; ; #AutoIt3Wrapper_Run_After=del /f /q .\%scriptfile%_stripped.au3
; #AutoIt3Wrapper_Run_After=move /Y .\%scriptfile%_stripped.au3 ".\%scriptfile% - %fileversion%_stripped.au3"

; ; When you run AutoIt wrapper, compile the script; the version number is automatically increased. Neat! But.
; #AutoIt3Wrapper_Res_FileVersion_AutoIncrement=N

;; BASIC BACKUP:

; Backup this version of the script (dropped into a backup.zip, below). So I don't have to remember to.
#AutoIt3Wrapper_Run_After=copy "%in%" 									".\%scriptfile% - %fileversion%.au3"


; #AutoIt3Wrapper_Run_After=copy /Y "C:\Users\Dad\Documents\Dev\AutoIt\KeyBind\Source\Resources\KeyBind.css" "C:\Users\Dad\AppData\Roaming\corz\KeyBind\Server\KeyBind.css"
; #AutoIt3Wrapper_Run_After=copy /Y "C:\Users\Dad\Documents\Dev\AutoIt\KeyBind\Source\Resources\KeyBind.js" "C:\Users\Dad\AppData\Roaming\corz\KeyBind\Server\KeyBind.js"


; Handy to keep a backup of the stripped version, too, if we made that.
#AutoIt3Wrapper_Run_After=move /Y .\%scriptfile%_stripped.au3 			".\%scriptfile% - %fileversion%_stripped.au3"

;::dev::.
; Copy latest binaries to app folders (overwrites existing binary). 	  Your copy may be somewhere else.
; #AutoIt3Wrapper_Run_After=copy "%outx64%" 								"C:\Program Files\corz\KeyBind\KeyBind.exe"

; Backup this version of the source files to BackUp.zip.
#AutoIt3Wrapper_Run_After=7z.exe a -mx7 -tzip "..\BackUp\BackUp.zip" ".\%scriptfile% - %fileversion%.au3"
#AutoIt3Wrapper_Run_After=7z.exe a -mx7 -tzip "..\BackUp\BackUp.zip" ".\%scriptfile% - %fileversion%_stripped.au3"

; Note: The 7z and checksum program directories are in my %PATH% (System Properties >> Advanced >> Environment Variables).
; Which is why I don't need to supply the full paths in these commands.

; Finally, remove the (now-zipped) source files.
#AutoIt3Wrapper_Run_After=del /f /q ".\%scriptfile% - %fileversion%.au3"
#AutoIt3Wrapper_Run_After=del /f /q ".\%scriptfile% - %fileversion%_stripped.au3"

; RELEASE, same shape as the other apps. The fresh exe is already
; in Program Files (moved there above), so the distro takes it
; from there into ..\KeyBind, next to Source, then zips it.
#AutoIt3Wrapper_Run_After=cmd /c if not exist "..\KeyBind" mkdir "..\KeyBind"
#AutoIt3Wrapper_Run_After=copy "C:\Program Files\corz\KeyBind\KeyBind.exe" "..\KeyBind\KeyBind.exe"
#AutoIt3Wrapper_Run_After=copy ".\LICENSE" "..\KeyBind\"
; #AutoIt3Wrapper_Run_After=copy "..\HowTo.txt" "..\KeyBind\"
#AutoIt3Wrapper_Run_After=7z.exe a -mx7 -tzip "..\KeyBind.zip" "..\KeyBind\"
#AutoIt3Wrapper_Run_After=checksum.exe cq-t-h "..\KeyBind.zip"

; Fire-up the new version.
#AutoIt3Wrapper_Run_After=start "" "C:\Program Files\corz\KeyBind\KeyBind.exe"

; Enable both directives for a GitHub source publish.
;#AutoIt3Wrapper_Run_After_Admin=N
;#AutoIt3Wrapper_Run_After="C:\UNIX\Python312\python.exe" "C:\Users\Dad\Documents\Scripts\publish-autoit-source.py" "%scriptdir%" KeyBind "%fileversion%"
#EndRegion

; Startup command tests.
;
;	C:\Users\Dad\AppData\Roaming\corz\KeyBind\Scripts\Examples\Speech\Wake Up!.kc
;
; 					 |Speak(This is a LAUNCH command|50|-4)
;
;						C:\Users\Dad\AppData\Roaming\corz\KeyBind\Scripts\Examples\Speech\Hazel.kc
;
