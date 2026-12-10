#include-once
global $config_version = "1.21.55"

#cs

	KeyBind Config Editor

	You may, on inspection, realise it's easy to get confused by this code.
	It lies within the fact that the "top level" preference for HotKeys
	(the app title) equates to the "second level" preference for Window
	Triggers (app title, again).

	At the "end" level, all trigger types share one common factor, the
	"Task", but for HotKeys, there is another preference in between; the
	HotKey itself.

		HotKeys:			Window Title (App)			>>	HotKey		>>	Task
		Window Triggers:	Window Trigger (Window Title)				>>	Task

	While the user expects similar actions and operations, internally we are
	working at a different "layer". Makes for fun coding!

	So, functions are often re-used for Top-level HotKey edits and Mid-Level
	Window Trigger edits, and stuff like that. You'll get the picture.

	I've tried to make code and comments as useful as possible and hopefully
	there should be little actual confusion.

	If I'm wrong about that, feel free to get in touch!

	<software@corz.org>

#ce

#include <WindowsConstants.au3>
#include <Array.au3>
#include <WindowsNotifsConstants.au3>
#include <AutoItConstants.au3>
#include <ColorConstants.au3>
#include <FileConstants.au3>
#include <GuiMonthCal.au3>
#include <GuiEdit.au3>
#include <GuiRichEdit.au3>
#include <GuiComboBox.au3>
#include <UpDownConstants.au3>
#include <TrayConstants.au3>
#include <WinAPISysWin.au3>
#include <WinAPISys.au3>
#include <APISysConstants.au3>
#include <GuiTab.au3>
#include <WinAPIvkeysConstants.au3>
#include <Misc.au3>
#include "FontChooser.au3"

AutoItSetOption("ExpandEnvStrings", 1)

; Declared up here for use in UpgradeStringsIni().
global const $HISTORY_SECTION = "History"
global $strings_ini = $data_dir & "\Strings.ini"
global $strings_ini_backed_up = false
global $default_strings_ini = ""
UpgradeStringsIni()
global $do_sentinel

global $all_commands[1]
global $ini_all_commands = KeyBindIniReadSection($strings_ini, "Command Mappings")
CreateCommandsGroup($ini_all_commands, $all_commands)
debugPrintArray($all_commands, "$all_commands:", @ScriptLineNumber, 4)

global $all_keys = KeyBindIniRead($strings_ini, "Keys", "Available Keys", "") ;
$all_keys = StringSplit($all_keys, "|")
debugPrintArray($all_keys, "$all_keys:", @ScriptLineNumber, 4)

global $all_macros[1]
global $all_ini_macros = KeyBindIniReadSection($strings_ini, "Macros") ;
CreateCommandsGroup($all_ini_macros, $all_macros)
debugPrintArray($all_macros, "$all_macros:", @ScriptLineNumber, 4)

global $reserved_macros = TwoD2OneDArray($all_ini_macros, true, "@")
ArrayRemove($reserved_macros, "ExitValue")
debugPrintArray($reserved_macros, "$reserved_macros:", @ScriptLineNumber, 9)

; GUI Icons.
global $icon_folder = DeTokenizeString(KeyBindIniRead($ini_path, $my_name, "icon_folder", "@KeyBind"))
global $icon_arrow = DeTokenizeString(KeyBindIniRead($ini_path, $my_name, "icon_arrow", "@KeyBind"))
global $icon_arrow2 = DeTokenizeString(KeyBindIniRead($ini_path, $my_name, "icon_arrow2", "@KeyBind"))
global $icon_switch = DeTokenizeString(KeyBindIniRead($ini_path, $my_name, "icon_switch", "@KeyBind"))
global $icon_doc = DeTokenizeString(KeyBindIniRead($ini_path, $my_name, "icon_doc", "@KeyBind"))
global $icon_clock = DeTokenizeString(KeyBindIniRead($ini_path, $my_name, "icon_clock", "@KeyBind"))
global $icon_message = DeTokenizeString(KeyBindIniRead($ini_path, $my_name, "icon_message", "@KeyBind"))
global $icon_web = DeTokenizeString(KeyBindIniRead($ini_path, $my_name, "icon_web", "@KeyBind"))
; Index (position) of each icon resource in the KeyBind.exe
; (Folder 6th, ExportArrow 7th, InsertArrow 8th, etc.).
global $icon_folder_index = Int(KeyBindIniRead($ini_path, $my_name, "icon_folder_index", -6))
global $icon_arrow_index = Int(KeyBindIniRead($ini_path, $my_name, "icon_arrow_index", -7))
global $icon_arrow2_index = Int(KeyBindIniRead($ini_path, $my_name, "icon_arrow2_index", -8))
global $icon_switch_index = Int(KeyBindIniRead($ini_path, $my_name, "icon_switch_index", -9))
global $icon_doc_index = Int(KeyBindIniRead($ini_path, $my_name, "icon_doc_index", -10))
global $icon_clock_index = Int(KeyBindIniRead($ini_path, $my_name, "icon_clock_index", -11))
global $icon_message_index = Int(KeyBindIniRead($ini_path, $my_name, "icon_message_index", -14))
global $icon_web_index = Int(KeyBindIniRead($ini_path, $my_name, "icon_web_index", -15))

debug("$icon_folder: =>" & $icon_folder & "<=", @ScriptLineNumber, 7)
debug("$icon_arrow: =>" & $icon_arrow & "<=", @ScriptLineNumber, 7)
debug("$icon_arrow2: =>" & $icon_arrow2 & "<=", @ScriptLineNumber, 7)
debug("$icon_switch: =>" & $icon_switch & "<=", @ScriptLineNumber, 7)
debug("$icon_folder_index: =>" & $icon_folder_index & "<=", @ScriptLineNumber, 7)
debug("$icon_arrow_index: =>" & $icon_arrow_index & "<=", @ScriptLineNumber, 7)
debug("$icon_arrow2_index: =>" & $icon_arrow2_index & "<=", @ScriptLineNumber, 7)
debug("$icon_switch_index: =>" & $icon_switch_index & "<=", @ScriptLineNumber, 7)
debug("$icon_doc: =>" & $icon_doc & "<=", @ScriptLineNumber, 7)
debug("$icon_doc_index: =>" & $icon_doc_index & "<=", @ScriptLineNumber, 7)
debug("$icon_clock: =>" & $icon_clock & "<=", @ScriptLineNumber, 7)
debug("$icon_clock_index: =>" & $icon_clock_index & "<=", @ScriptLineNumber, 7)
debug("$icon_message: =>" & $icon_message & "<=", @ScriptLineNumber, 7)
debug("$icon_message_index: =>" & $icon_message_index & "<=", @ScriptLineNumber, 7)
debug("$icon_web: =>" & $icon_web & "<=", @ScriptLineNumber, 7)
debug("$icon_web_index: =>" & $icon_web_index & "<=", @ScriptLineNumber, 7)

; Some CONSTants.

; Pseudo-app for the read-only "all HotKeys" combo view. Never an ini
; section, so a real section of that name is skipped in GetAppsList().
global const $ALL_APPS = "All"
global const $ALL_APPS_PRETTY = "All HotKeys (read-only)"

global const $CLIPBOARD_UTF8_ENCODING = 4
global const $CLIPBOARD_DIALOG_MARGIN = 5, $CLIPBOARD_LABEL_GAP = 5, $CLIPBOARD_GROUP_GAP = 10, $CLIPBOARD_CHOICE_COUNT = 3
global const $HOVER_TIP_MS = 5000
global const $APPS_POPULATE_SETTLE_MS = 350
global const $HOTKEYS_TAB = 0
global const $TRIGGERS_TAB = 1
global const $SENTINELS_TAB = 2
global const $SCHEDULES_TAB = 3
global const $OPTIONS_TAB = 4

global $ignore_sections = $my_name & "," & $WINTRIGGERS_SECTION & "," & $EVENTTRIGGERS_SECTION & "," & $CLIPBOARDTRIGGERS_SECTION & _
							"," & $TRIGGERED_SECTION & "," & $USER_TOKENS_SECTION & _
							"," & $SENTINELS_SECTION & ",mail," & $SOUNDS_SECTION & "," & $SERVER_AUTH_SECTION
$ignore_sections = StringSplit($ignore_sections, ",")
debugPrintArray($ignore_sections, "$ignore_sections:", @ScriptLineNumber, 3)

; Strings.ini.
global const $TITLE_MAPPINGS_SECTION 		= "Title Mappings"

; Schedules.ini.
global $ini_schedules = $data_dir & "\Schedules.ini"
global $schedules_backup_ini = KeyBindTempDir() & "\" & CleanName($ini_schedules) & ".backup.ini"
FileInstall("./Resources/Schedules.ini", $ini_schedules)


global $my_title = "KeyBind Config Editor"
global $runfile = $data_dir & "\run_queue"

; GUI.
global $GUI_configeditor, $editor_x, $editor_y, $tab_container, $editor_width, $editor_height
; Hidden topmost owner for browser Pick dialogs when the Config Editor
; window is closed. Created once and reused; never shown.
global $path_pick_owner = 0
global $min_width = 736
global $min_height = 421
global const $HOTKEY_INPUT_MIN_CLIENT_WIDTH = 480
global const $HOTKEY_INPUT_MIN_CLIENT_HEIGHT = 110

; External-resize watcher (e.g. KDE-Mover-Sizer drives the window with WinMove,
; which bypasses GUI_EVENT_RESIZED/PRIMARYUP). The main loop polls the client
; size and runs the normal resize path once the size has settled.
global $external_size = 0
global $external_settle = 0
global const $EXTERNAL_SETTLE_DELAY = 300

; Virtual keys for main-loop polling (Ctrl+A select-all, Ctrl+Z undo).
global const $VK_KEY_A = 0x41
global const $VK_KEY_Z = 0x5A

; Edit HotKey dialog keyboard capture.
global const $BIND_VK_COUNT = 256
global $bind_capture_active = false
global $bind_capture_armed = false
global $bind_capture_hook = 0
global $bind_capture_proc = 0
global $bind_capture_down[$BIND_VK_COUNT]
global $bind_capture_down_count = 0
global $bind_capture_token = ""
global $bind_capture_ctrl = false
global $bind_capture_alt = false
global $bind_capture_shift = false
global $bind_capture_win = false

; GUI Layout.
;
; Shared controls.
global const $TASK_GROUP_LEFT = 5
global const $TASK_GROUP_RIGHT = 53
global const $TASK_GROUP_BOTTOM = 2
global const $TASK_GROUP_HEIGHT = 44
global const $TASK_INPUT_LEFT = 10
global const $TASK_INPUT_RIGHT = 90
global const $TASK_INPUT_BOTTOM = 8
global const $TASK_INPUT_HEIGHT = 23

global const $TASK_TEST_RIGHT = 55
global const $TASK_TEST_BOTTOM = 4
global const $TASK_BEEP_WIDTH = 44, $TASK_BEEP_SPACE = 48
global const $TASK_BEEP_TIP = "Edit the Beep command at the caret, or the first Beep when the caret is outside a Beep command."
global const $TASK_TEST_WIDTH = 32
global const $TASK_TEST_HEIGHT = 32
global const $ALL_DONE_RIGHT = 4
global const $ALL_DONE_BOTTOM = 2
global const $ALL_DONE_WIDTH = 39
global const $ALL_DONE_HEIGHT = 39
global const $TAB_HALF_WIDTH_DIVISOR = 2
global const $TAB_HALF_WIDTH_RIGHT_INSET = 10

; List views with a fill-to-width task column.
global const $LIST_COLUMN_FILL_ADJUST = 4
global const $LIST_COLUMN_MIN_TRIGGER = 100

; HotKeys tab.
global const $HOTKEY_HALF_WIDTH_DIVISOR = 2
global const $HOTKEY_SECTION_LEFT = 5
global const $HOTKEY_SECTION_TOP = 25
global const $HOTKEY_APPS_COMBO_LEFT = 98
global const $HOTKEY_APPS_COMBO_TOP = 24
global const $HOTKEY_APPS_COMBO_HALF_WIDTH_TWEAK = -6
global const $HOTKEY_APPS_COMBO_HEIGHT = 23
global const $HOTKEY_ADD_APP_HALF_LEFT_TWEAK = 100
global const $HOTKEY_ADD_APP_TOP = 22
global const $HOTKEY_ADD_APP_WIDTH = 90
global const $HOTKEY_ADD_APP_HEIGHT = 23
global const $HOTKEY_LIST_LEFT = 5
global const $HOTKEY_LIST_TOP = 50
global const $HOTKEY_LIST_RIGHT = 11
global const $HOTKEY_LIST_BOTTOM = 123
global const $HOTKEY_FILTER_CLEAR_RIGHT = $HOTKEY_LIST_RIGHT-$HOTKEY_LIST_LEFT
global const $HOTKEY_FILTER_CLEAR_TOP = 22
global const $HOTKEY_FILTER_CLEAR_WIDTH = 23
global const $HOTKEY_FILTER_CLEAR_HEIGHT = 23
global const $HOTKEY_FILTER_CLEAR_GAP = 1
global const $HOTKEY_FILTER_INPUT_RIGHT = $HOTKEY_FILTER_CLEAR_RIGHT+$HOTKEY_FILTER_CLEAR_WIDTH+$HOTKEY_FILTER_CLEAR_GAP
global const $HOTKEY_FILTER_INPUT_TOP = 22
global const $HOTKEY_FILTER_INPUT_WIDTH = 110
global const $HOTKEY_FILTER_INPUT_HEIGHT = 23
global const $HOTKEY_FILTER_GAP = 1
global const $HOTKEY_FILTER_LABEL_TOP = 27
global const $HOTKEY_FILTER_LABEL_WIDTH = 30
global const $HOTKEY_FILTER_LABEL_HEIGHT = 17
global const $HOTKEY_FILTER_LABEL_RIGHT = $HOTKEY_FILTER_INPUT_RIGHT+$HOTKEY_FILTER_INPUT_WIDTH+$HOTKEY_FILTER_GAP+$HOTKEY_FILTER_LABEL_WIDTH
global const $HOTKEY_DRAG_GAP = 2 ; Gap each side of the invisible HotKeys drag handle.
global const $HOTKEY_DRAG_MIN_WIDTH = 10 ; Bottom-row strips never shrink past this.
global const $WINTRIGGER_DRAG_GAP = 2 ; Gap each side of the invisible Triggers drag handle.
global const $WINTRIGGER_DRAG_MIN_WIDTH = 10 ; The strip never shrinks past this.
global const $SENTINEL_DRAG_GAP = 2 ; Gap each side of the invisible Sentinels drag handles.
global const $SENTINEL_DRAG_MIN_WIDTH = 10 ; The strips never shrink past this.
global const $SENTINEL_DRAG_RIGHT_MARGIN = 10 ; Right edge margin for the Sentinels drag handles.
global const $SCHEDULE_DRAG_GAP = 2 ; Gap each side of the invisible Schedules drag handles.
global const $SCHEDULE_DRAG_MIN_WIDTH = 10 ; The strips never shrink past this.

; Window Triggers tab.
global const $WINTRIGGER_LIST_LEFT = 5
global const $WINTRIGGER_LIST_TOP = 25
global const $WINTRIGGER_LIST_RIGHT = 11
global const $WINTRIGGER_LIST_BOTTOM = 98

; Sentinel tab.
global const $SENTINEL_HALF_WIDTH_DIVISOR = 2
global const $SENTINEL_TOGGLE_RIGHT = 6
global const $SENTINEL_TOGGLE_WIDTH = 120
global const $SENTINEL_SELECTOR_TOGGLE_WIDTH = 100
global const $SENTINEL_MASTER_TOP = 28
global const $SENTINEL_SELECTOR_SECTION_TOP = 44
global const $SENTINEL_SELECTOR_COMBO_LEFT = 10
global const $SENTINEL_SELECTOR_COMBO_TOP = 62
global const $SENTINEL_SELECTOR_COMBO_WIDTH = 300
global const $SENTINEL_SELECTOR_COMBO_HEIGHT = 23
global const $SENTINEL_KIND_ICON_WIDTH = 16
global const $SENTINEL_KIND_ICON_TOP = $SENTINEL_SELECTOR_COMBO_TOP+Int(($SENTINEL_SELECTOR_COMBO_HEIGHT-$SENTINEL_KIND_ICON_WIDTH)/2)
global const $SENTINEL_KIND_ICON_GAP = 6
global const $SENTINEL_KIND_TYPE_WIDTH = 85
global const $SENTINEL_LINK_LABEL_GAP = 4
global const $SENTINEL_LINK_LABEL_WIDTH = 95
global const $SENTINEL_LINK_CHECKBOX_MAX_WIDTH = 280
global const $SENTINEL_LINK_CHECKBOX_GLYPH_WIDTH = 20
global const $SENTINEL_KIND_HOVER_MARGIN = 8
global const $SENTINEL_HOVER_LABEL_COLOR = 0x6A6A6A
global const $SENTINEL_KIND_FOLDER_DIM_INDEX = -12
global const $SENTINEL_KIND_FILE_DIM_INDEX = -13
global const $SENTINEL_CREATE_BUTTON_WIDTH = 85
global const $SENTINEL_LINK_UNAVAILABLE_COLOR = 0x808080
global const $SENTINEL_CREATE_BUTTON_HEIGHT = 23
global const $SENTINEL_SELECTOR_TOGGLE_TOP = 61
global const $SENTINEL_FOLDER_INPUT_LEFT = 10
global const $SENTINEL_FOLDER_INPUT_TOP = 116
global const $SENTINEL_FOLDER_INPUT_RIGHT = 56
global const $SENTINEL_FOLDER_INPUT_HEIGHT = 23
global const $SENTINEL_FOLDER_BUTTON_TOP = 115
global const $SENTINEL_FOLDER_BUTTON_WIDTH = 28
global const $SENTINEL_FOLDER_BUTTON_HEIGHT = 23
global const $SENTINEL_TASK_INPUT_LEFT = 10
global const $SENTINEL_TASK_INPUT_TOP = 204
global const $SENTINEL_TASK_INPUT_RIGHT = 101
global const $SENTINEL_TASK_INPUT_HEIGHT = 23
global const $SENTINEL_TYPES_COMBO_LEFT = 10
global const $SENTINEL_TYPES_COMBO_TOP = 257
global const $SENTINEL_TYPES_COMBO_WIDTH = 150
global const $SENTINEL_TYPES_COMBO_HALF_WIDTH_TWEAK = 50
global const $SENTINEL_TYPES_COMBO_HEIGHT = 23
global const $SENTINEL_PAUSED_GAP = 10
global const $SENTINEL_PAUSED_LABEL_WIDTH = 70
global const $SENTINEL_FIX_BUTTON_WIDTH = 50
global const $SENTINEL_TYPE_TASK_LABEL_TOP = 287
global const $SENTINEL_TYPE_TASK_INPUT_LEFT = 10
global const $SENTINEL_TYPE_TASK_INPUT_TOP = 307
global const $SENTINEL_TYPE_TASK_INPUT_RIGHT = 101
global const $SENTINEL_TYPE_TASK_INPUT_HEIGHT = 23
global const $SENTINEL_TYPE_TASK_ARROW_RIGHT = 86
global const $SENTINEL_TYPE_TASK_ARROW_WIDTH = 28
global const $SENTINEL_TYPE_TASK_SAVE_RIGHT = 54
global const $SENTINEL_TYPE_TASK_SAVE_WIDTH = 45
global const $SENTINEL_TYPE_TASK_BUTTON_HEIGHT = 23
global const $SENTINEL_RATE_INPUT_LEFT = 10
global const $SENTINEL_RATE_INPUT_TOP = 149
global const $SENTINEL_RATE_INPUT_WIDTH = 40
global const $SENTINEL_RATE_INPUT_HEIGHT = 23
global const $SENTINEL_COMMON_RATE_TIP = "If KeyBind can't setup this messaging system, it will fall back to using the polling rate you specify here," & $MSG_LF & _
										"checking for changes exery X seconds (1 second minimum). This rate is also used when re-checking failed operations." & $MSG_LF & _
										"NOTE: Changes to this input take effect IMMEDIATELY."
global const $SENTINEL_FOLDER_RATE_TIP = "Sentinels receive messages directly from Windows when a new file appears in your watched folder, reacting instantly." & _
																																$MSG_LF & $SENTINEL_COMMON_RATE_TIP

global const $SENTINEL_IGNORE_INPUT_TOP = 149
global const $SENTINEL_IGNORE_INPUT_HEIGHT = 23
global const $SENTINEL_IGNORE_LABEL_LEFT = 128
global const $SENTINEL_IGNORE_LABEL_WIDTH = 44
; Uniform gap between a fitted label and the control after it.
global const $LABEL_CONTROL_GAP = 4
global const $SENTINEL_IGNORE_INPUT_LEFT = $SENTINEL_IGNORE_LABEL_LEFT+$SENTINEL_IGNORE_LABEL_WIDTH+$LABEL_CONTROL_GAP
global const $SENTINEL_IGNORE_RIGHT_MARGIN = $SENTINEL_FOLDER_INPUT_RIGHT
global const $SENTINEL_TASK_BACKUP_MISSING = Chr(1)
global const $SENTINEL_FOLDER_SECTION_TOP = 98
global const $SENTINEL_RATE_SECTION_TOP = 145
global const $SENTINEL_TASK_SECTION_TOP = 186
global const $SENTINEL_TYPES_SECTION_TOP = 237

; Scheduled Tasks tab.
global const $SCHEDULE_LEFT = 5
global const $SCHEDULE_BOTTOM_AREA = 76
global const $SCHEDULE_TASK_ROW_LEFT = 10
global const $SCHEDULE_TASK_ROW_OFFSET = 65
global const $SCHEDULE_COMMAND_COMBO_LEFT = 78
global const $SCHEDULE_COMMAND_COMBO_WIDTH = 150
global const $SCHEDULE_KEYS_GAP = 10
global const $SCHEDULE_KEYS_WIDTH = 65
global const $SCHEDULE_KEYS_TOP_TWEAK = -3
global const $SENTINEL_ADD_KEYS_LEFT = 248
global const $SENTINEL_ADD_KEYS_TOP_OFFSET = 68
global const $SENTINEL_ADD_KEYS_WIDTH = 65
global const $SENTINEL_ADD_KEYS_HEIGHT = 23
global const $CAPTURE_ICON_SIZE = 56
global const $CAPTURE_ICON_IMAGE = 48
global const $CAPTURE_PULSE_MS = 150
global const $CAPTURE_PULSE_DIM = 140
global const $CAPTURE_BORDER_WIDTH = 3
global const $CAPTURE_CROSS_SIZE = 25
global const $CAPTURE_CHOICE_WIDTH = 440
global const $CAPTURE_CHOICE_HEIGHT = 172
global const $GROUP_MARGIN = 12 ; Space between groups on every tab (the Options tab value); inner padding is in per-tab consts
global const $OPTION_CONTENT_TOP = 30 ; scrolled option controls hidden above this line, just below the tab bar
global const $OPTION_BOTTOM_PADDING = 10
global const $OPTION_SCROLL_NOTICE_MS = 3000, $OPTION_STATUS_HEIGHT = $OPTION_BOTTOM_PADDING, $OPTION_STATUS_LEFT = 8, $OPTION_STATUS_BOTTOM = 1
global const $SCHEDULE_TIME_TOP = 25
global const $SCHEDULE_TIME_HEIGHT = 45
global const $SCHEDULE_DATE_TOP = $SCHEDULE_TIME_TOP+$SCHEDULE_TIME_HEIGHT+$GROUP_MARGIN
global const $SCHEDULE_CALENDAR_SIDE_PADDING = 5
global const $SCHEDULE_CALENDAR_HORIZONTAL_PADDING = 10
global const $SCHEDULE_CALENDAR_TOP_PADDING = 22
global const $SCHEDULE_CALENDAR_BOTTOM_PADDING = 8
global const $SCHEDULE_MAX_MONTHS_PER_PICKER = 12
global const $SCHEDULE_PICKER_GAP = 2
global const $SCHEDULE_RIGHT_DIVISOR = 2
global const $SCHEDULE_RIGHT_MARGIN = 10
global const $SCHEDULE_PRESETS_TOP = 25
global const $SCHEDULE_PRESETS_HEIGHT = 45
global const $SCHEDULE_FREQUENCY_TOP = $SCHEDULE_PRESETS_TOP+$SCHEDULE_PRESETS_HEIGHT+$GROUP_MARGIN
global const $SCHEDULE_FREQUENCY_HEIGHT = 87
global const $SCHEDULE_FREQUENCY_DIVISOR = 3
global const $SCHEDULE_FREQUENCY_EXTRA_WIDTH = 4
global const $SCHEDULE_SWITCHES_TOP = $SCHEDULE_FREQUENCY_TOP
global const $SCHEDULE_SWITCHES_HEIGHT = 43
global const $SCHEDULE_SKIP_HEIGHT = 41
global const $SCHEDULE_SKIP_TOP = $SCHEDULE_FREQUENCY_TOP+$SCHEDULE_FREQUENCY_HEIGHT-$SCHEDULE_SKIP_HEIGHT
global const $SCHEDULE_SWITCH_BUTTON_HEIGHT = 24
global const $SCHEDULE_SWITCH_FRAME_TOP = 6
global const $SCHEDULE_SWITCH_FRAME_BOTTOM = 2
global const $SCHEDULE_SWITCH_LEFT_PADDING = 5
global const $SCHEDULE_SWITCH_RIGHT_PADDING = 6
global const $SCHEDULE_SWITCH_BUTTON_GAP = 5
global const $SCHEDULE_HELP_TOP = $SCHEDULE_FREQUENCY_TOP+$SCHEDULE_FREQUENCY_HEIGHT+$GROUP_MARGIN
global const $SCHEDULE_HELP_HEIGHT = 105
global const $SCHEDULE_GROUP_INNER_TOP = 16 ; Space between a group's frame and its first control (clears the caption)

; Yeah, I know, we got totally carried away with constants!

global $list_views[5] ; If you make more tabs, increase this!
global $task_beep_buttons[4] = [0, 0, 0, 0], $task_beep_visible = false
global $input_task, $butt_test_task, $butt_task_history, $butt_done, $ok_tip, $butt_dialog_font, $butt_input_font
global $label_version = 0, $version_hover = false, $task_history_hover = false
global $task_editor_dialog = 0, $task_editor_input = 0
global $current_tab = Abs(Int(KeyBindIniRead($ini_path, $my_name, "current_tab", 0)))
global $previous_tab = $current_tab
global $options_welcome_done = KeyBindIniRead($ini_path, $my_name, "options_welcome", "") <> ""
global $tab_refresh_pending = -1
global $tab_refresh_required[5]
global $tab_data_stale[5]
global $font_mono = "Consolas"

global $task_len_warning_at = 128	; They get informed about SCRIPTS if task input gets *this* long.
global $checked_len = false
global const $TASK_INPUT_NO_LIMIT = 0	; EM_SETLIMITTEXT 0 lifts the cap entirely.

; For Shift+ GUI Control Modifier.
global $mod_shift_down

; For Ctrl+A select-all and Ctrl+Z undo edge detection.
global $select_all_down = false
global $undo_down = false

; Hover mouse over tray icon to bring Config Editor to the front.
global $hover_to_show = IniReadCheckboxValue($ini_path, $my_name, "hover_to_show", $ON)
global $hover_sensitivity = Abs(Int(KeyBindIniRead($ini_path, $my_name, "hover_sensitivity", 8)))
if $hover_sensitivity < 1 then $hover_sensitivity = 8
if $hover_sensitivity > 10 then $hover_sensitivity = 10
global $hover_timestamp = 0
global $max_clipboard_slots = Int(KeyBindIniRead($ini_path, $my_name, "max_clipboard_slots", 100))
if $max_clipboard_slots < 1 then $max_clipboard_slots = 100
if $max_clipboard_slots > 1000 then $max_clipboard_slots = 1000
global $task_history = IniReadCheckBoxValue($ini_path, $my_name, "task_history", $ON)

; The Tabs.

; Shared.
global $butt_mod_ctrl, $butt_mod_alt, $butt_mod_shift, $butt_mod_win

; Schedules Config.
global $schedules_enabled = IniReadCheckBoxValue($ini_path, $my_name, "schedules_enabled", $ON)
global $previous_combo_schedules[51] = [50] ; for storing previous combo/dropdown selections
global $last_schedule_min, $preset_names, $configeditor_open, $open_configeditor, $calendar_blinds
global $schedule_build = 0 ; schedule table generation, bumped by every GetSchedules() rebuild
global $pref_size = 21
global $changes[$pref_size]
global $primed[1]
global $presets[2][$pref_size] = [[1]]
global $combo_presets, $current_status
global $combo_available_schedule_commands, $butt_schedule_add_keys, $label_schedule_keys_drag, $label_schedule_fill_drag, $label_schedule_switches_drag
global $combo_hours, $combo_minutes, $combo_ampm, $butt_now
global $group_skip = 0
global $input_schedule_skip, $butt_schedule_skip_pick, $current_skip_apps
global $combo_apps, $combo_available_hotkey_commands, $ctxt_delete_app, $ctxt_sort_apps, $ctxt_export_app
global $ctxt_edit_app = 0, $ctxt_edit_friendly = 0, $ctxt_duplicate_app = 0
global $label_hotkey_commands, $label_wintrigger_commands, $label_sentinel_commands, $label_schedule_commands
global $commands_macro_mode = false
global const $SENTINEL_MODE_COMMANDS = 0
global const $SENTINEL_MODE_SPECIAL = 2
global const $SENTINEL_ADD_COMMAND_LABEL = "Add Command:"
global const $SENTINEL_ADD_MACRO_LABEL = "Add @Macro:"
global const $SENTINEL_ADD_SPECIAL_LABEL = "Add Special:"
global $sentinel_commands_mode = $SENTINEL_MODE_SPECIAL
global $capture_hook = 0
global $capture_hook_proc = 0
global $capture_clicked = false
global $capture_cancelled = false
global $capture_click_x = -1
global $capture_click_y = -1
global $capture_icon_gui = 0
global $capture_pulse_up = false
global $capture_hicon = 0
global $capture_borders[6] = [0, 0, 0, 0, 0, 0]
global $group_time, $group_date, $group_presets, $group_frequency, $group_switches, $group_schedule_help, $group_apps, $group_task
global $butt_add_hotkey, $butt_add_app, $butt_save_hotkey
global $butt_del_schedule, $butt_revert_schedule, $butt_save_schedule, $calendar_date_picker
global $calendar_date_pickers[4]
global $calendar_picker_count = 1
global $calendar_tip_for = ""
global $combo_frequency, $combo_custom_unit, $check_preset_enabled
global $check_master_enabled, $label_custom_frequency, $combo_custom_period
global $schedule_right_layout[14][8]
global $schedule_right_layout_count = 0
global $current_preset, $missed_minutes, $recent_collection, $schedule_preset_index
global $context_ex_schedules, $context_ex_schedules_end
global $current_hour, $current_min, $current_ampm
global $current_month, $current_day, $current_year
global $current_freq, $current_custom_period, $current_custom_unit
global $between_layout[]
global $help_default_tip = "Hover over any control for help with its setting."
global $label_help_box
global $help_text = $help_default_tip
global $stored_help = false
global $previous_help_text
global $available_frequencies = "Daily|Weekdays|Weekends|One Date|Custom"
global $frequencies = StringSplit($available_frequencies, "|")

	; $frequencies:
	; [0] : 5
	; [1] : Daily				$frequencies[1]
	; [2] : Weekdays			$frequencies[2]
	; [3] : Weekends			$frequencies[3]
	; [4] : One Date			$frequencies[4]
	; [5] : Custom				$frequencies[5]

global $help_frequencies[6][2] = [[5]]

$help_frequencies[1][0] =	"Daily"
$help_frequencies[1][1] =	"Your schedule is set to run every day."

$help_frequencies[2][0] =	"Weekdays"
$help_frequencies[2][1] =	"Your schedule is set to run every Weekday (Mon-Fri)."

$help_frequencies[3][0] =	"Weekends"
$help_frequencies[3][1] =	"Your schedule is set to run on Weekends (Sat-Sun)."

$help_frequencies[4][0] =	"One Date"
$help_frequencies[4][1] =	"Your schedule is set to run at one specific date and time."

$help_frequencies[5][0] =	"Custom"
$help_frequencies[5][1] =	"Your schedule is set to recur at custom intervals; either minutes, hours, days, weeks, months, or years; for birthdays and anniversaries."

; Need this set now for module use.
if $schedules_enabled = $ON then GetSchedules()

; Hotkey Config.
global const $LIST_SORT_NONE = -1
global const $LIST_SORT_COLUMN_COUNT = 3
global const $EVENTTRIGGER_LIST_SORT_COLUMN_COUNT = 3
global const $EVENTTRIGGER_TYPE_COLUMN = 0
global const $EVENTTRIGGER_TRIGGER_COLUMN = 1
global const $EVENTTRIGGER_TASK_COLUMN = 2
global const $HOTKEY_APP_COLUMN = 0
global const $HOTKEY_TRIGGER_COLUMN = 1
global const $HOTKEY_TASK_COLUMN = 2
global const $EVENTTRIGGER_TYPE_MIN_WIDTH = 80
global const $LIST_SORT_DIRECTION_COUNT = 2
global const $LIST_SORT_MAX = ($LIST_SORT_COLUMN_COUNT*$LIST_SORT_DIRECTION_COUNT)-1
global const $HOTKEY_LIST_SORT_PREF = "hotkey_list_sort"
global const $EVENTTRIGGER_LIST_SORT_PREF = "eventtrigger_list_sort"
global $previous_combo_apps[51] = [50]
global $app_mappings
global $apps_list[1]
global $apps_list_pretty[1]
global $sort_apps_list = IniReadCheckBoxValue($ini_path, $my_name, "sort_apps_list", $OFF)
global $case_sensitive_hotkey_filter = IniReadCheckBoxValue($ini_path, $my_name, "case_sensitive_hotkey_filter", $OFF)
global $current_task_input, $current_task_saved, $current_hotkey_app
global $prev_active_app = ""
global $toggle_back_app = ""
global $selecting_app_section = false
global $silent_app_switch = false
global $hotkey_list[1]
global $hotkey_comments[]
global $hotkey_owner_section = ""
global $hotkey_owner_comments[]
global $apps_populate_timer = 0
global $hotkey_tip_showing = false
global $hotkey_dup_items[1] = [0]
global $hotkey_fit_content = -1
global $wintrigger_fit_content = -1
global $hotkey_row_menus[]
global $input_hotkey_filter
global $label_hotkey_filter
global $label_hotkey_drag
global $butt_hotkey_add_keys, $label_hotkey_keys_drag, $label_wintrigger_drag
global $label_sentinel_keys_drag, $label_sentinel_fill_drag, $label_sentinel_types_drag
global $butt_clear_hotkey_filter
global $updating_hotkey_list = false
global $ctxt_case_sensitive_hotkey_filter
global $current_edit_hotkey, $menu_undo_hotkeys, $menu_hotkeys_list = 0
global $hotkey_sort_sense[$LIST_SORT_COLUMN_COUNT] = [false, false, false]
global $hotkey_sort_col = $LIST_SORT_NONE ; last column the user sorted (-1 = ini order).
LoadListSortPreference($HOTKEY_LIST_SORT_PREF, $hotkey_sort_sense, $hotkey_sort_col)

; Window Triggers Config.
global $butt_save_wintrigger, $combo_available_wintrigger_commands, $butt_add_wintrigger, $butt_wintrigger_add_keys
; This is always the raw catcher string version (not "pretty" version).
global $current_edit_wintrigger
global $current_saved_wintriggers_task, $menu_undo_wintriggers
global $wintriggers_list[1] = [0]
global $wintrigger_raw[1] = [0]
global $wintrigger_sections[1] = [0]
global $current_edit_trigger_section = $WINTRIGGERS_SECTION
global $event_modifier_labels[3] = [0, 0, 0]
global $wintrigger_sort_sense[$EVENTTRIGGER_LIST_SORT_COLUMN_COUNT] = [false, false, false]
global $wintrigger_sort_col = $LIST_SORT_NONE ; last column the user sorted (-1 = ini order).
LoadEventTriggerSortPreference()
global $pending_wintrigger_selection = ""
global const $WINTRIGGER_SELECTION_PULSE_MS = 500

; Trigger List Colors.
global $always_trigger_color = ParseColorValue(KeyBindIniRead($ini_path, $my_name, "always_trigger_color", 0xBFE882))
global $exact_match_color = ParseColorValue(KeyBindIniRead($ini_path, $my_name, "exact_match_color", 0xACC3E2))
global $always_and_exact_color = ParseColorValue(KeyBindIniRead($ini_path, $my_name, "always_and_exact_color", 0xE283BE))
global $hotkey_color = ParseColorValue(KeyBindIniRead($ini_path, $my_name, "hotkey_color", 0xE8EFCF))
global $disabled_color = ParseColorValue(KeyBindIniRead($ini_path, $my_name, "disabled_color", 0xA2A2A2))

; Sentinel Config.
global $input_sentinel_folder, $butt_choose_sentinel_folder, $combo_available_sentinel_commands, $butt_sentinel_add_keys
global $ctxt_edit_hotkey_command, $ctxt_edit_wintrigger_command, $ctxt_edit_sentinel_command, $ctxt_edit_schedule_command
global $ctxt_restore_hotkey_command, $ctxt_restore_wintrigger_command, $ctxt_restore_sentinel_command, $ctxt_restore_schedule_command
global $combo_context_msg_registered = false
global $input_sentinel_task, $butt_insert_task_global, $butt_insert_task_type
global $butt_save_task_type, $butt_save_task_global
global $insert_arrow_local = @ScriptDir & "\Resources\InsertArrow.ico"
global $export_arrow_local = @ScriptDir & "\Resources\ExportArrow.ico"
global $switch_arrow_local = @ScriptDir & "\Resources\SwitchArrow.ico"
global $sentinel_names[1] = [0]
global $current_sentinel = "default"
global $sentinel_enabled[]
global $sentinel_folders[]
global $sentinel_tasks[]
global $sentinel_kinds[]
global $sentinel_files[]
global $sentinel_file_tasks[]
global $sentinel_linked_tasks[]
global $linked_sentinel_tasks[]
global $menu_link_sentinel_task
global $sentinel_masks[]
global $sentinel_rates[]
global $sentinel_ignores[]
global $sentinel_type_lists[]
global $sentinel_type_tasks[]
global $sentinel_ext_groups[]
global $sentinel_fail_counts[]
global $sentinel_fail_retry[]
global $sentinel_rescan[]
global $sentinel_fail_targets[]
global $sentinel_disabled_groups[]
global $sentinel_current_types[]
global $sentinel_commands[1]
global $ini_sentinel_commands
global $check_do_sentinel
global $check_master_sentinel
global $combo_sentinels, $butt_create_sentinel
global $icon_sentinel_kind, $label_sentinel_kind, $label_sentinel_linked, $label_sentinel_path, $label_sentinel_task
global $sentinel_kind_hover = false
global $sentinel_mouse_tracked = false
global $label_sentinel_rate, $label_sentinel_ignore
global const $SENTINEL_NAME_DIALOG_WIDTH = 380
global $label_sentinel_types, $label_sentinel_type_task, $combo_sentinel_types, $input_sentinel_types_task, $current_sentinel_type_task, $label_sentinel_extensions
global $sentinel_orphan_task = "", $sentinel_orphan_type_task = ""
global $label_sentinel_paused, $butt_sentinel_fix
global $input_sentinel_rate, $input_sentinel_ignore, $butt_sentinel_email

; Options Config.
global const $OPTION_CHECKBOX = 1
global const $OPTION_VALUE = 2
global const $OPTION_INPUT_LIMIT = 1024
global const $SENTINEL_FILE_LIST_LIMIT = 32767 ; room for many pipe-separated paths
global const $LIST_VIEW_ALERT_LABEL = "Alert type:"
global const $LIST_VIEW_ALERT_TOP_GAP = 4
global const $COUNTDOWN_CONTENT_UP = 4
global $label_listview_alert_type = 0, $check_listview_notify = 0
global const $OPTION_WHEEL_STEP = 66 ; one wheel notch scrolls three option rows
global const $OPTION_CHECKBOX_PAD = 24 ; checkbox glyph plus gap beside its text
global const $TASK_HISTORY_MAX = 50
global const $TASK_HISTORY_WIDTH = 18
global const $TASK_HISTORY_PAD = 3
global const $TASK_HISTORY_TOTAL_WIDTH = $TASK_HISTORY_WIDTH+($TASK_HISTORY_PAD*2)
global const $TASK_HISTORY_VISIBLE_EXTRA_WIDTH = 6
global const $PICKER_BUTTON_WIDTH = 40 ; single-word row buttons: Pick, Task, Test, Beep
global const $IDLE_IGNORE_GAP = 4
global const $IDLE_IGNORE_EXTRA_TOP = 4
global const $IDLE_IGNORE_INPUT_DOWN = 6
global const $IDLE_IGNORE_PICK_DOWN = 8
global const $IDLE_IGNORE_PICK_OVERHANG = 2
global const $PATH_PICK_WIDTH = 28
global const $PATH_PICK_GAP = 4
global const $GENERAL_INPUT_ALIGN_SHIFT = -6
global const $GENERAL_COMBO_ALIGN_SHIFT = -14
global const $DIALOG_FONT_BUTTON_WIDTH = 110
global const $DIALOG_FONT_BUTTON_DOWN = 6
global const $BETWEEN_DAYS = 0, $BETWEEN_WEEKS = 1, $BETWEEN_WEEKS_DAYS = 2
global const $BETWEEN_MONTHS = 3, $BETWEEN_MONTHS_WEEKS = 4, $BETWEEN_MONTHS_WEEKS_DAYS = 5
global const $BETWEEN_YEARS = 6, $BETWEEN_YEARS_MONTHS = 7, $BETWEEN_YEARS_MONTHS_WEEKS = 8
global const $BETWEEN_YEARS_MONTHS_WEEKS_DAYS = 9
global const $BETWEEN_LABEL = 0, $BETWEEN_MACRO = 1
global const $BETWEEN_TOTAL_DAYS = 0, $BETWEEN_WHOLE_WEEKS = 1, $BETWEEN_LEFT_DAYS = 2
global const $BETWEEN_WHOLE_YEARS = 3, $BETWEEN_LEFT_MONTHS = 4, $BETWEEN_MONTH_DAYS = 5
global const $BETWEEN_TOTAL_MONTHS = 6, $BETWEEN_MONTH_WEEKS = 7, $BETWEEN_MONTH_LEFT_DAYS = 8
global const $DAYS_PER_WEEK = 7
global $between_formats[10][2] = [ _
	["days", "@BetweenDays"], ["weeks", "@BetweenWeeks"], ["weeks and days", "@BetweenWeeksDays"], _
	["months", "@BetweenMonths"], ["months and weeks", "@BetweenMonthsWeeks"], _
	["months, weeks and days", "@BetweenMonthsWeeksDays"], _
	["years", "@BetweenYears"], ["years and months", "@BetweenYearsMonths"], _
	["years, months and weeks", "@BetweenYearsMonthsWeeks"], _
	["years, months, weeks and days", "@BetweenYearsMonthsWeeksDays"]]
global $abort_hotkey, $combo_voice, $butt_test_voice, $butt_edit_voice_test
global $combo_between_format
global $input_idle_ignore, $butt_idle_ignore_pick
global $input_define_url = 0, $input_define_start = 0, $input_define_end = 0, $butt_define_fetch = 0, $input_web_search_url = 0
global const $DEFINE_SAMPLE_WORD = "time"
global const $DEFINE_DIALOG_MAX = 131072
global const $DEFINE_HTML_TOKEN_PATTERN = '(?is)\G(?:<!--.*?(?:-->|$)|<script\b(?:"[^"]*"|''[^'']*''|[^''">])*>.*?(?:</script\s*>|$)|<style\b(?:"[^"]*"|''[^'']*''|[^''">])*>.*?(?:</style\s*>|$)|<(?:/?[a-z][\w:.-]*|![a-z]+|\?)(?:"[^"]*"|''[^'']*''|[^''">])*>|[^<]+|<)'
global const $DEFINE_SOURCE_COLORS[4] = [0x202020, 0x8090A0, 0xB0B0B0, 0x809080]
global $fetched_sample_url = ""
global $fetched_sample_html = ""
global $fetched_sample_view_html = "", $fetched_sample_view = "", $fetched_sample_view_from = 0, $fetched_sample_rtf = ""
global $fetched_sample_gaps[1][2] = [[0, 0]]
global const $DEFINE_URL_SCHEME = "https://"
global const $DEFINE_URL_DEFAULT = "www.thesaurus.com/browse/@LookUp"
global const $WEB_SEARCH_URL_DEFAULT = "www.google.com/search?q=@LookUp"
global const $LOOKUP_URL_REQUIREMENTS = "Use a site address containing @LookUp. HTTPS is added automatically; other schemes are not allowed."
global const $OPTION_VALID_BACKGROUND = 0xFFFFFF
global $input_startup_task = 0, $input_shutdown_task = 0, $input_sound = 0, $keybind_volume_controls = 0
global $input_mail_server = 0, $input_mail_port = 0, $check_mail_ssl = 0, $input_mail_user = 0, $input_mail_pass = 0, $input_mail_from_name = 0, $input_mail_from_addr = 0, $input_mail_to_addr = 0, $input_mail_priority = 0
global $path_inputs[8] = [0, 0, 0, 0, 0, 0, 0, 0]
global $path_buttons[8] = [0, 0, 0, 0, 0, 0, 0, 0]
global $path_labels[8] = [0, 0, 0, 0, 0, 0, 0, 0]
global $path_previous[8] = ["", "", "", "", "", "", "", ""]
global $path_has_previous[8] = [false, false, false, false, false, false, false, false]
global $last_option_label = 0
global $option_toggle_count = 0
global $option_toggle_label[80]
global $option_toggle_control[80]
global $option_toggle_key[80]
global $option_toggle_section[80]
global $option_toggle_previous[80]
global $option_toggle_has[80]
global $option_toggle_origin[80]
global $option_toggle_origin_set[80]
global $option_toggle_last[80]
global const $OPTION_TOGGLE_GROUP_MS = 1500
global $path_origin[8]
global $path_origin_set[8]
global $path_last[8]
global $color_revert_labels[8]
global $color_previous[8]
global $color_has_previous[8]
global $countdown_transparency_controls, $countdown_corner_controls
global $color_wells[8], $color_keys[8] = ["hotkey_color", "always_trigger_color", "exact_match_color", "always_and_exact_color", "disabled_color", "countdown_text_color", "warning_color", "countdown_background_color"]
global $check_fixed_trigger_delay, $check_associate_kc_files, $check_notify_on_hooks, $check_start_with_windows, $check_use_raw_hooks
global $context_start_with_windows, $context_start_with_windows_item, $hover_sensitivity_controls, $clip_slots_controls
global const $VOICE_TEST_STRING = "Hello. I am @Voice. Welcome to Key Bind!"

global const $DATE_FORMAT_PRESETS[8] = [	"@Year-@Mon-@MDay", "@MDay/@Mon/@Year", "@Mon/@MDay/@Year", "@Year@Mon@MDay", _
							"@Year-@Mon-@MDay @Hour:@Min", "@Year-@Mon-@MDay @Hour.@Min", "@Weekday @MDay @Mon @Year", "@MDay-@Mon-@Year"]
global const $BEEP_NUMBER_DELTA = -722 ; UDN_DELTAPOS
global const $TASK_PREVIEW_SIZE = 32
global const $TASK_HISTORY_TIP = "Task history. Click to recall a previously tested task." & $MSG_LF & _
	"Note: only non-trivial tasks not immediately available from the command drop-down are stored in the history."
global const $BEEP_EDITOR_BUTTON_WIDTH = 42, $BEEP_EDITOR_BUTTON_PADDING = 7
global const $BEEP_EDITOR_CANCEL_WIDTH = $BEEP_EDITOR_BUTTON_WIDTH+6
global $beep_editor_numbers[]
global $beep_editor_layout = 0
global $clipboard_event_layout = 0
global const $SOUND_TEST_WIDTH = 20
global const $NOTIFICATION_EDITOR_BUTTON_PADDING = 14
global const $VOICE_TEST_ICON = 246
global const $VOICE_STOP_ICON = 28
global const $VOICE_TEST_START_TIMEOUT = 3000
global const $SAPI_RUNSTATE_SPEAKING = 2
global $testing_voice = false
global $voice_test_queue[1] = [0]
global $voice_test_pos = 0
global $voice_test_message = ""
global $voice_test_original = ""
global $voice_test_current = ""
global $voice_test_user = ""
global $voice_test_restore = false
global $voice_test_heard = false
global $voice_test_timer = 0
global $option_control_count = 0
global $option_controls[80][3]
global $option_comments[]
global $option_tip_count = 0
global $option_tip_table[80][3]
global $option_ctrl_down = false
global $option_blanked_count = 0
global $option_blanked_table[80][2]
global $option_popup_for = 0
global $comment_info_tip = "Hold down the Ctrl key to show ini comments"
global $option_layout_count = 0
global $option_layout[128][6]
global $option_scroll_y = 0
global $option_status_bar = 0, $option_scroll_notice_shown = false, $option_status_persistent = false
global $option_current_block = 0
global $option_group_controls[13]
global $option_drag_areas[((UBound($option_group_controls)-1)*2)+1]
global $option_block_x[13], $option_block_y[13]
global $option_block_order[12] = [1, 2, 7, 3, 4, 11, 5, 6, 8, 9, 10, 12]
global const $OPTION_GROUP_ORDER_DEFAULT = "1,2,7,3,4,11,5,6,8,9,10,12"
global const $OPTION_GROUP_TITLE_H = 18
global const $OPTION_DRAG_THRESHOLD = 6
global $option_drag_block = 0, $option_drag_active = false, $option_drag_target = -1, $option_drag_start_x = 0, $option_drag_start_y = 0
global $option_lmb_was_down = false
global $option_drop_shown = -1, $option_drop_shown_scroll = -1
global $option_drop_indicator = 0
global $option_left_margin = 4
	global $option_block_width[13] = [7, 308, 244, 268, 318, 262, 330, 210, 408, 248, 284, 162, 284]
global $option_block_height[13] = [7, 115, 109, 153, 153, 120, 164, 140, 84, 84, 76, 142, 238]



; The Config Editor.
;
func KeyBindConfig()

	debug("", @ScriptLineNumber, 3)
	debug("KeyBindConfig()", @ScriptLineNumber, 3)

	if $configeditor_open then return false ; oh dear! lol

	if WinExists($my_title) then
		WinActivate($my_title)
		return -9
	endif

	$task_beep_visible = false
	for $beep_tab = 0 to UBound($task_beep_buttons)-1
		$task_beep_buttons[$beep_tab] = 0
	next
	local $build_timer = TimerInit()

	; Cache ini sections while the dialog builds, so the hundreds of option
	; reads parse once instead of once per call. Reset here so a rebuild
	; never reuses the previous build's entries; cleared below when the
	; window shows; nothing writes the ini mid-build.
	$ini_cache[0][0] = 0
	$ini_cache_active = true

	local $this_tip, $insert, $menu
	local $add_command_tip = "Select a command to add to the current Task."
	local $add_keys_tip = "Add a keyboard shortcut or key sequence to the current Task."
	local $macro_mode_tip = "Click to switch to @Macro mode."
	local const $FIXED_TOP_LEFT = $GUI_DOCKLEFT+$GUI_DOCKWIDTH+$GUI_DOCKTOP+$GUI_DOCKHEIGHT
	local const $FIXED_TOP_RIGHT = $GUI_DOCKRIGHT+$GUI_DOCKWIDTH+$GUI_DOCKTOP+$GUI_DOCKHEIGHT
	local const $FIXED_BOTTOM_LEFT = $GUI_DOCKLEFT+$GUI_DOCKWIDTH+$GUI_DOCKBOTTOM+$GUI_DOCKHEIGHT
	local const $FIXED_BOTTOM_RIGHT = $GUI_DOCKRIGHT+$GUI_DOCKWIDTH+$GUI_DOCKBOTTOM+$GUI_DOCKHEIGHT
	local $coord_mode = AutoItSetOption("GUICoordMode", 0)
	local $event_mode = AutoItSetOption("GUIOnEventMode", 1)

	if not IsArray($preset_names) then GetSchedules()
	GetAppsList()
	$prev_active_app = FindPrevActiveApp()
	$toggle_back_app = ""

	$current_preset = KeyBindIniRead($ini_path, $my_name, "current_preset", "unsaved schedule")
	if not InArray($preset_names, $current_preset) then $current_preset = $preset_names[1]
	$missed_minutes = KeyBindIniRead($ini_path, $my_name, "missed_minutes", 60)

	$recent_collection = KeyBindIniRead($ini_path, $my_name, "recent_collection", "KeyBind schedules collection")

	$schedule_preset_index = GetPresetIndex($current_preset)
	; LoadCurrentValues($schedule_preset_index)

	debug("current_preset: =>" & $current_preset & "<=", @ScriptLineNumber, 2)
	debug("index: =>" & $schedule_preset_index & "<=", @ScriptLineNumber, 2)

	$editor_x = WindowPositionCoord(KeyBindIniRead($ini_path, $my_name, "editor_x", -1), "x")
	$editor_y = WindowPositionCoord(KeyBindIniRead($ini_path, $my_name, "editor_y", -1), "y")
	$editor_width = KeyBindIniRead($ini_path, $my_name, "editor_width", 500)
	$editor_height = KeyBindIniRead($ini_path, $my_name, "editor_height", 421)
	if $editor_width < $min_width then $editor_width = $min_width
	if $editor_height < $min_height then $editor_height = $min_height

	local $half_width = ($editor_width/$TAB_HALF_WIDTH_DIVISOR)-$TAB_HALF_WIDTH_RIGHT_INSET
	local $schedule_right_x = $SCHEDULE_LEFT+$half_width+$GROUP_MARGIN
	local $schedule_right_width = $editor_width-$schedule_right_x-$SCHEDULE_RIGHT_MARGIN
	local $gui_exstyle = $WS_EX_ACCEPTFILES
	$configeditor_open = true ; set this now so MasterSwitch() will work properly.

	local $gui_style = BitOr($WS_MINIMIZEBOX, $WS_CAPTION, $WS_POPUP, $WS_SYSMENU, $WS_SIZEBOX)
	$GUI_configeditor = GUICreate($my_title, $editor_width, $editor_height, $editor_x, $editor_y, $gui_style, $gui_exstyle)
	GUISetBkColor(0xffffff)

	GUISetIcon($me_app, 0, $GUI_configeditor)

	GUISetOnEvent($GUI_EVENT_CLOSE, "CloseKeyBindConfig", $GUI_configeditor)
	GUISetOnEvent($GUI_EVENT_RESIZED, "ResizeConfigEditor")
	GUISetOnEvent($GUI_EVENT_PRIMARYUP, "PrimaryUpCheckSize")
	GUIRegisterMsg($WM_SETCURSOR, "ConfigEditorCursorEvent")
	GUIRegisterMsg($WM_MOUSELEAVE, "SentinelKindMouseLeave")
	GUIRegisterMsg($WM_MOUSEWHEEL, "OptionWheelScroll")
	RegisterSized($GUI_configeditor, "ConfigEditorSized")

	; GUI-scoped tab navigation; do not intercept these keys system-wide.
	local $previous_tab_accel = GUICtrlCreateDummy()
	GUICtrlSetOnEvent(-1, "PreviousTab")
	local $next_tab_accel = GUICtrlCreateDummy()
	GUICtrlSetOnEvent(-1, "NextTab")

	; UNDO Control.
	local $butt_undo = GUICtrlCreateDummy()
	GUICtrlSetOnEvent(-1, "UndoTaskDelete")

	; Save Control.	(on {Enter} accelerator)
	local $butt_save = GUICtrlCreateDummy()
	GUICtrlSetOnEvent(-1, "EnterSave")

	; Keep Alt+T independent of the test button's visibility.
	local $test_task_accel = GUICtrlCreateDummy()
	GUICtrlSetOnEvent(-1, "TestTaskInput")

	; Control Style Defaults.

	; Button Styles. No visual difference in Windows 10 .
	local $buttonstyle = BitOr($BS_CENTER, $BS_FLAT, $BS_VCENTER, $BS_NOTIFY, $WS_TABSTOP)
	local $lv_s = BitOr($LVS_SHOWSELALWAYS, $LVS_SORTASCENDING, $LVS_SINGLESEL, $LVS_REPORT)
	local $lv_ex = BitOr($LVS_EX_GRIDLINES, $LVS_EX_FULLROWSELECT, $LVS_EX_FLATSB, $WS_EX_CLIENTEDGE, $LVS_EX_INFOTIP)
	local $chkboxstyle = BitOr($WS_TABSTOP, $BS_AUTOCHECKBOX, $BS_RIGHTBUTTON)

	; No way to make this white! Bummer.
	local $combo_styles = BitOr($WS_TABSTOP, $CBS_DROPDOWN, $CBS_AUTOHSCROLL, $WS_VSCROLL)
	local $read_only_combo_styles = BitOr($WS_TABSTOP, $CBS_DROPDOWNLIST, $CBS_AUTOHSCROLL, $WS_VSCROLL)

	debug("Building GUI..", @ScriptLineNumber, 1)

	; Make the GUI elements.
	; Do these ones first so they persist on all tabs.

	; Task Input.
	;
	GUISetCoord($TASK_GROUP_LEFT, $editor_height-$TASK_GROUP_BOTTOM-$TASK_GROUP_HEIGHT)

	$group_task = GUICtrlCreateGroup("Task:", 0, 0, $editor_width-$TASK_GROUP_LEFT-$TASK_GROUP_RIGHT, $TASK_GROUP_HEIGHT)
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		GUICtrlSetBkColor(-1, 0xffffff)
		GUICtrlSetFont(-1, 8.5, 400, 0, $font_mono, 5)
		GUICtrlSetTip(-1, "Build, edit and test the Task associated with the current item.")

		; Task input uses its native border and ends beside the history chevron.
		$current_task_saved = KeyBindIniRead($ini_path, $my_name, "task_input", "")
		$input_task = GUICtrlCreateInput($current_task_saved, $TASK_INPUT_LEFT-$TASK_GROUP_LEFT, _
			$TASK_GROUP_BOTTOM+$TASK_GROUP_HEIGHT-$TASK_INPUT_BOTTOM-$TASK_INPUT_HEIGHT, _
			$editor_width-$TASK_INPUT_LEFT-$TASK_INPUT_RIGHT-$TASK_HISTORY_TOTAL_WIDTH, $TASK_INPUT_HEIGHT, BitOr($GUI_SS_DEFAULT_INPUT, $ES_NOHIDESEL))
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		; Tasks run at any length, so the input takes all of it.
		_GUICtrlEdit_SetLimitText(GUICtrlGetHandle($input_task), $TASK_INPUT_NO_LIMIT)
		GUICtrlSetBkColor(-1, 0xffffff)
		GUICtrlSetFont(-1, 10, 400, 0, $font_mono, 5)
		GUICtrlSetTip(-1, "Task Input - here you can edit and test the commands for any task." & $MSG_LF & _
							"As well as move tasks easily between the different config tabs." & $MSG_LF & _
							"Chain together multiple commands using twin asterisk '**'." & $MSG_LF & _
							"Drag and drop .kc scripts here to insert their path into the input." & $MSG_LF & _
							"Drag ini files here to import HotKeys, Triggers or Schedules.")

		; The chevron adjoins the input without overlapping its text or hit area.
		; Positioned by PositionTaskHistoryChevron(), in absolute coords.
		$butt_task_history = GUICtrlCreateLabel(ChrW(9660), 0, 0, $TASK_HISTORY_TOTAL_WIDTH, _
			$TASK_INPUT_HEIGHT, BitOr($SS_CENTER, $SS_CENTERIMAGE, $SS_NOTIFY))
		GUICtrlSetResizing(-1, BitOr($GUI_DOCKRIGHT, $GUI_DOCKTOP, $GUI_DOCKWIDTH, $GUI_DOCKHEIGHT))
		GUICtrlSetBkColor(-1, $COLOR_WHITE)
		GUICtrlSetColor(-1, $COLOR_SILVER)
		GUICtrlSetOnEvent(-1, "ShowTaskHistoryMenu")
		GUICtrlSetTip(-1, $TASK_HISTORY_TIP)
		PositionTaskHistoryChevron()
		SetTaskHistoryVisible($task_history = $ON)

		; Test button.
		GUISetCoord($editor_width-$TASK_TEST_RIGHT-$TASK_TEST_WIDTH, $editor_height-$TASK_TEST_BOTTOM-$TASK_TEST_HEIGHT)
		$butt_test_task = GUICtrlCreateIcon("shell32.dll", 0, 0, 0, $TASK_TEST_WIDTH, $TASK_TEST_HEIGHT)
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		GUICtrlSetImage(-1, "shell32.dll", 246, 0)
		GUICtrlSetOnEvent(-1, "TestTaskInput")
		GUICtrlSetBkColor(-1, 0xffffff)
		GUICtrlSetTip(-1, "Test the current task directly in KeyBind.	(Alt+T)")



	; All Done Button.
	; Appears on every tab.

	GUISetCoord($editor_width-$ALL_DONE_RIGHT-$ALL_DONE_WIDTH, $editor_height-$ALL_DONE_BOTTOM-$ALL_DONE_HEIGHT)

	$butt_done = GUICtrlCreateButton("All" & @CRLF & "&Done!", 0, 0, $ALL_DONE_WIDTH, $ALL_DONE_HEIGHT, BitOr($BS_MULTILINE, $buttonstyle))
	GUICtrlSetResizing(-1, $GUI_DOCKALL)
	GUICtrlSetOnEvent(-1, "ButtAllDone")
	$ok_tip = "Close this dialog and reload KeyBind. Your window position, size, sort order, etc. will be saved for next time."
	GUICtrlSetTip(-1, $ok_tip)



	; Tab container.
	;

	GUISetCoord(0, 0)
	$tab_container = GUICtrlCreateTab(-2, -2, $editor_width+4, $editor_height+4, BitOr($TCS_RIGHTJUSTIFY, $TCS_MULTILINE, $TCS_HOTTRACK, $TCS_TOOLTIPS))
	GUICtrlSetBkColor(-1, 0xffffff)
	GUICtrlSetResizing(-1, $GUI_DOCKLEFT+$GUI_DOCKRIGHT+$GUI_DOCKTOP+$GUI_DOCKBOTTOM) ; for KDE-Mover-Sizer users!
	GUICtrlSetTip(-1, "Choose which part of KeyBind you want to configure.")



	; Now the tabs.
	; These MASSIVE headers make code sections easy to find!.

	;	###  ###             #        ### ####
	;	 #    #              #         #   #
	;	 #    #     ###    #######     #  #       ###    ###   ###   #### #
	;	 #    #    #   #     #         # #       #   #    #     #   #    ##
	;	 ######   #     #    #         ####     #     #    #   #    #
	;	 #    #   #     #    #         #   #    #######    #   #     #####
	;	 #    #   #     #    #         #   #    #           # #           #
	;	 #    #    #   #     #    #    #    #    #    #     # #     #     #
	;	###  ###    ###       ####    ###   ##    ####       #      ######	##	##
	;														 #
	;													   ##

	debug("Building HotKeys Tab..", @ScriptLineNumber, 4)
	GUICtrlCreateTabItem( " HotKeys " )
	GUICtrlSetTip(-1, "Configure tasks triggered by HotKeys.. ")

		GUISetCoord($HOTKEY_SECTION_LEFT, $HOTKEY_SECTION_TOP)

		$this_tip = "These are all your configured apps (including global tasks)."
		local $label_apps = GUICtrlCreateLabel("Configured Apps:", 3, 2, 88, 15, BitOr($SS_LEFT, $SS_NOTIFY))
		GUICtrlSetResizing($label_apps, $FIXED_TOP_LEFT)
		local $label_tip_apps = $this_tip
		if $prev_active_app <> "" then $label_tip_apps &= $MSG_LF & "Click to jump to the app you came from. Click again to jump back."
		GUICtrlSetTip($label_apps, $label_tip_apps)
		GUICtrlSetOnEvent($label_apps, "TogglePrevActiveApp")

		; Put the "global" entry at the top (won't duplicate).
		$combo_apps = GUICtrlCreateCombo($GLOBALS, $HOTKEY_APPS_COMBO_LEFT-$HOTKEY_SECTION_LEFT, _
			$HOTKEY_APPS_COMBO_TOP-$HOTKEY_SECTION_TOP, Int($editor_width/$HOTKEY_HALF_WIDTH_DIVISOR)+$HOTKEY_APPS_COMBO_HALF_WIDTH_TWEAK, _
			$HOTKEY_APPS_COMBO_HEIGHT, $read_only_combo_styles)
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		GUICtrlSetTip(-1, $this_tip)

		$menu = GUICtrlCreateContextMenu($combo_apps)
		$ctxt_edit_app = GUICtrlCreateMenuitem("Edit this app", $menu)
		GUICtrlSetOnEvent(-1, "EditHotKeyApp")
		$ctxt_edit_friendly = GUICtrlCreateMenuitem("Edit 'friendly' name", $menu)
		GUICtrlSetOnEvent(-1, "EditHotKeyAppFriendlyName")
		GUICtrlCreateMenuitem("", $menu)
		$ctxt_duplicate_app = GUICtrlCreateMenuitem("Duplicate this app", $menu)
		GUICtrlSetOnEvent(-1, "DuplicateApp")
		GUICtrlCreateMenuitem("", $menu)
		GUICtrlCreateMenuitem("Add new app", $menu)	;2do - terminology: "Collection"
		GUICtrlSetOnEvent(-1, "AddNewAppOrGlobalHotKey")
		GUICtrlCreateMenuitem("", $menu)
		$ctxt_delete_app = GUICtrlCreateMenuitem("Delete this app", $menu)
		GUICtrlSetOnEvent(-1, "DeleteHotKeyApp")
		GUICtrlCreateMenuitem("", $menu)
		GUICtrlCreateMenuitem("Export All HotKeys", $menu)
		GUICtrlSetOnEvent(-1, "ExportAllHotKeys")
		$ctxt_export_app = GUICtrlCreateMenuitem("Export HotKeys for this app", $menu)
		GUICtrlSetOnEvent(-1, "ExportHotKeysForApp")
		GUICtrlCreateMenuitem("", $menu)
		$ctxt_sort_apps = GUICtrlCreateMenuitem("Sort this list", $menu)
		GUICtrlSetOnEvent(-1, "ToggleSortAppsList")
		if $sort_apps_list = $ON then GUICtrlSetState($ctxt_sort_apps, $GUI_CHECKED)

		FillAppsCombo()

		; Select the correct app.
		$current_hotkey_app = KeyBindIniRead($ini_path, $my_name, "current_hotkey_app", $current_hotkey_app)
		if not InArray($apps_list, $current_hotkey_app) then $current_hotkey_app = $GLOBALS
		ControlCommand($GUI_configeditor, "", $combo_apps, "SelectString", Map($current_hotkey_app, true))
		debug("$current_hotkey_app: =>" & $current_hotkey_app & "<=", @ScriptLineNumber, 2)

		if $current_hotkey_app = $GLOBALS or $current_hotkey_app = $ALL_APPS then GUICtrlSetState($ctxt_delete_app, $GUI_DISABLE)
		UpdateExportAppMenu()
		SaveComboSelection($previous_combo_apps, Map($current_hotkey_app, true))

		$butt_add_app = GUICtrlCreateButton("Add New A&pp", _
			Int($editor_width/$HOTKEY_HALF_WIDTH_DIVISOR)+$HOTKEY_ADD_APP_HALF_LEFT_TWEAK-$HOTKEY_SECTION_LEFT, _
			$HOTKEY_ADD_APP_TOP-$HOTKEY_SECTION_TOP, $HOTKEY_ADD_APP_WIDTH, $HOTKEY_ADD_APP_HEIGHT, $buttonstyle)
		GUICtrlSetResizing(-1, $FIXED_TOP_RIGHT)
		GUICtrlSetOnEvent(-1, "AddNewAppOrGlobalHotKey")
		GUICtrlSetTip(-1, "Add a new app to your configured apps." & $MSG_LF & _
							"Shift+Click to delete an app from the list." & $MSG_LF & _
							"Ctrl+Shift+Click to UNDO that.")

		; Invisible drag handle filling the gap between Add New App and Filter. Click and drag it to move the window.
		$label_hotkey_drag = GUICtrlCreateLabel("", _
			Int($editor_width/$HOTKEY_HALF_WIDTH_DIVISOR)+$HOTKEY_ADD_APP_HALF_LEFT_TWEAK+$HOTKEY_ADD_APP_WIDTH+$HOTKEY_DRAG_GAP-$HOTKEY_SECTION_LEFT, _
			$HOTKEY_ADD_APP_TOP-$HOTKEY_SECTION_TOP, _
			$editor_width-$HOTKEY_FILTER_LABEL_RIGHT-(Int($editor_width/$HOTKEY_HALF_WIDTH_DIVISOR)+$HOTKEY_ADD_APP_HALF_LEFT_TWEAK+$HOTKEY_ADD_APP_WIDTH+$HOTKEY_DRAG_GAP)-$HOTKEY_DRAG_GAP, _
			$HOTKEY_ADD_APP_HEIGHT, BitOr($SS_NOTIFY, $SS_LEFT), $GUI_WS_EX_PARENTDRAG)
		GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKRIGHT, $GUI_DOCKTOP, $GUI_DOCKHEIGHT))
		GUICtrlSetTip(-1, $TIP_DRAG)

		; Filter the list.
		$label_hotkey_filter = GUICtrlCreateLabel("Filter:", $editor_width-$HOTKEY_FILTER_LABEL_RIGHT-$HOTKEY_SECTION_LEFT, _
			$HOTKEY_FILTER_LABEL_TOP-$HOTKEY_SECTION_TOP, $HOTKEY_FILTER_LABEL_WIDTH, $HOTKEY_FILTER_LABEL_HEIGHT)
		GUICtrlSetResizing(-1, $FIXED_TOP_RIGHT)
		$menu = GUICtrlCreateContextMenu($label_hotkey_filter)
		$ctxt_case_sensitive_hotkey_filter = GUICtrlCreateMenuitem("Case-sensitive filtering", $menu)
		GUICtrlSetOnEvent(-1, "ToggleCaseSensitiveHotKeyFilter")
		local $my_tip = "Enter some text into the input to filter the list"
		GUICtrlSetTip(-1, $my_tip)

		if $case_sensitive_hotkey_filter = $ON then GUICtrlSetState($ctxt_case_sensitive_hotkey_filter, $GUI_CHECKED)
		$input_hotkey_filter = GUICtrlCreateInput("", $editor_width-$HOTKEY_FILTER_INPUT_RIGHT-$HOTKEY_FILTER_INPUT_WIDTH-$HOTKEY_SECTION_LEFT, _
			$HOTKEY_FILTER_INPUT_TOP-$HOTKEY_SECTION_TOP, $HOTKEY_FILTER_INPUT_WIDTH, $HOTKEY_FILTER_INPUT_HEIGHT)
		GUICtrlSetResizing(-1, $FIXED_TOP_RIGHT)
		GUICtrlSetTip(-1, $my_tip)

		$butt_clear_hotkey_filter = GUICtrlCreateButton("X", $editor_width-$HOTKEY_FILTER_CLEAR_RIGHT-$HOTKEY_FILTER_CLEAR_WIDTH-$HOTKEY_SECTION_LEFT, _
			$HOTKEY_FILTER_CLEAR_TOP-$HOTKEY_SECTION_TOP, $HOTKEY_FILTER_CLEAR_WIDTH, $HOTKEY_FILTER_CLEAR_HEIGHT, $buttonstyle)
		GUICtrlSetResizing(-1, $FIXED_TOP_RIGHT)
		GUICtrlSetOnEvent(-1, "ClearHotKeyFilter")
		GUICtrlSetTip(-1, "Clear the current filter.")

		GUISetCoord($HOTKEY_LIST_LEFT, $HOTKEY_LIST_TOP)

		$list_views[0] = GUICtrlCreateListView("AppTriggerTask", 0, 0, $editor_width-$HOTKEY_LIST_RIGHT, $editor_height-$HOTKEY_LIST_BOTTOM, $lv_s, $lv_ex)
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		GUICtrlSetOnEvent(-1, "SelectedHotKeyTask")
		; No control tip here: rows carry their own ini comment tips instead.

		$menu_hotkeys_list = GUICtrlCreateContextMenu($list_views[0])
		BuildHotKeysListMenu()

		PopulateHotKeyTasksList()

		GUISetCoord(10, $editor_height-65)

		$label_hotkey_commands = GUICtrlCreateLabel("Add Command:", 0, 0, 74, default, $SS_NOTIFY)
		GUICtrlSetResizing(-1, $FIXED_BOTTOM_LEFT)
		GUICtrlSetTip(-1, $macro_mode_tip)
		GUICtrlSetOnEvent(-1, "ToggleCommandsMacrosMode")
		$combo_available_hotkey_commands = GUICtrlCreateCombo("", 78, -2, 150, 23, $read_only_combo_styles)
		GUICtrlSetResizing(-1, $FIXED_BOTTOM_LEFT)
		GUICtrlSetTip(-1, $add_command_tip & $MSG_LF & "Click the label on the left to switch to @Macro mode.")

		if IsArray($all_commands) and $all_commands[0] > 1 then
			GUICtrlSetOnEvent(-1, "ChooseComboCommand")

			for $i = 1 to $all_commands[0]
				GUICtrlSetData(-1, $all_commands[$i])
				GUICtrlSetFont(-1, 8.5, 400, 0, $font_mono, 5)
			next
		endif

		local $hotkey_cmd_items = AttachCommandMenus($combo_available_hotkey_commands)
		$ctxt_edit_hotkey_command = $hotkey_cmd_items[1]
		$ctxt_restore_hotkey_command = $hotkey_cmd_items[2]

		local $hotkey_combo_position = ControlGetPos($GUI_configeditor, "", $combo_available_hotkey_commands)
		GUISetCoord($hotkey_combo_position[0]+$hotkey_combo_position[2]+10, $editor_height-68)
		$butt_hotkey_add_keys = GUICtrlCreateButton("Add &Keys", 0, 0, 65, 23, $buttonstyle)
		GUICtrlSetResizing(-1, $FIXED_BOTTOM_LEFT)
		GUICtrlSetTip(-1, $add_keys_tip)
		GUICtrlSetOnEvent(-1, "ButtChooseAddSendKeys")
		$task_beep_buttons[0] = CreateTaskBeepButton($buttonstyle)

		GUISetCoord($editor_width-246, $editor_height-68)

		$butt_add_hotkey = GUICtrlCreateButton("&New HotKey", 73, 0, 80, 23, $buttonstyle)
		GUICtrlSetResizing(-1, $FIXED_BOTTOM_RIGHT)
		GUICtrlSetOnEvent(-1, "ButtAddNew")
		GUICtrlSetTip(-1, "Add a new HotKey to the set.")

		$butt_save_hotkey = GUICtrlCreateButton("Save &HotKey", 85, 0, 84, 23, $buttonstyle)
		GUICtrlSetResizing(-1, $FIXED_BOTTOM_RIGHT)
		GUICtrlSetOnEvent(-1, "EnterSave")
		GUICtrlSetState(-1, $GUI_DISABLE)
		GUICtrlSetTip(-1, "Save the current HotKey.	(Enter/Ctrl+S)")

		; Invisible drag handle between Add Keys and New HotKey. Click and drag it to move the window.
		GUISetCoord(0, 0)
		local $hotkey_keys_pos = TaskKeysPosition(0, $butt_hotkey_add_keys)
		local $hotkey_new_pos = ControlGetPos($GUI_configeditor, "", $butt_add_hotkey)
		local $hotkey_keys_drag_w = $hotkey_new_pos[0]-$hotkey_keys_pos[0]-$hotkey_keys_pos[2]-$HOTKEY_DRAG_GAP*2
		if $hotkey_keys_drag_w < $HOTKEY_DRAG_MIN_WIDTH then $hotkey_keys_drag_w = $HOTKEY_DRAG_MIN_WIDTH
		$label_hotkey_keys_drag = GUICtrlCreateLabel("", $hotkey_keys_pos[0]+$hotkey_keys_pos[2]+$HOTKEY_DRAG_GAP, $hotkey_keys_pos[1], _
			$hotkey_keys_drag_w, $hotkey_keys_pos[3], BitOr($SS_NOTIFY, $SS_LEFT), $GUI_WS_EX_PARENTDRAG)
		GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKRIGHT, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
		GUICtrlSetTip(-1, $TIP_DRAG)




	;	                                  ##
	;	#### ####    #                     #
	;	 #     #                           #
	;	 #  #  #   ###     ## ###      ### #     ###    ###     ##  #### #
	;	 #  #  #     #      ##   #    #   ##    #   #    #   #   # #    ##
	;	 # # # #     #      #    #   #     #   #     #   #   #   # #
	;	 # # # #     #      #    #   #     #   #     #    # # # #   #####
	;	 # # # #     #      #    #   #     #   #     #    # # # #        #
	;	 # # # #     #      #    #    #   ##    #   #     # # # #  #     #
	;	  #   #   #######  ###  ###    ### ##    ###       #   #   ######	##	##

	debug("Building Event Triggers Tab..", @ScriptLineNumber, 4)
	GUICtrlCreateTabItem( " Triggers " )
	GUICtrlSetTip(-1, "Configure window triggers and system events. Their tasks run when the trigger occurs.")

	GUISetCoord($WINTRIGGER_LIST_LEFT, $WINTRIGGER_LIST_TOP)

		$list_views[1] = GUICtrlCreateListView("TypeTriggerTask", 0, 0, $editor_width-$WINTRIGGER_LIST_RIGHT, $editor_height-$WINTRIGGER_LIST_BOTTOM, $lv_s, $lv_ex)
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		GUICtrlSetOnEvent(-1, "SelectedWindowTrigger")
		GUICtrlSetTip(-1, "Your event triggers and their associated tasks." & $MSG_LF & "Right-Click the tasks for a useful context menu.")

		$menu = GUICtrlCreateContextMenu($list_views[1])

		GUICtrlCreateMenuitem("New Trigger", $menu)
		GUICtrlSetOnEvent(-1, "ButtAddNew")
		GUICtrlCreateMenuitem("", $menu)
		$menu_undo_wintriggers = GUICtrlCreateMenuitem("Undo deletion", $menu)
		GUICtrlSetOnEvent(-1, "UndoTaskDelete")
		GUICtrlCreateMenuitem("Deletion history", $menu)
		GUICtrlSetOnEvent(-1, "ShowDeletionHistory")
		GUICtrlCreateMenuitem("", $menu)
		GUICtrlCreateMenuitem("Export Triggers", $menu)
		GUICtrlSetOnEvent(-1, "ExportAllTriggers")

		PopulateWinTriggerList()

		GUISetCoord(10, $editor_height-65)
		$label_wintrigger_commands = GUICtrlCreateLabel("Add Command:", 0, 0, 74, default, $SS_NOTIFY)
		GUICtrlSetResizing(-1, $FIXED_BOTTOM_LEFT)
		GUICtrlSetTip(-1, $macro_mode_tip)
		GUICtrlSetOnEvent(-1, "ToggleCommandsMacrosMode")

		$combo_available_wintrigger_commands = GUICtrlCreateCombo("", 78, -2, 150, 23, $read_only_combo_styles)
		GUICtrlSetResizing(-1, $FIXED_BOTTOM_LEFT)
		GUICtrlSetTip(-1, $add_command_tip & $MSG_LF & "Click the label on the left to switch to @Macro mode.")
		GUICtrlSetOnEvent(-1, "ChooseComboCommand2")

		if IsArray($all_commands) and $all_commands[0] > 1 then
			for $i = 1 to $all_commands[0]
				GUICtrlSetData(-1, $all_commands[$i])
				GUICtrlSetFont(-1, 8.5, 400, 0, $font_mono, 5)
			next
		endif

		local $wintrigger_cmd_items = AttachCommandMenus($combo_available_wintrigger_commands)
		$ctxt_edit_wintrigger_command = $wintrigger_cmd_items[1]
		$ctxt_restore_wintrigger_command = $wintrigger_cmd_items[2]

		local $color_key_combo_gap = 10
		local $command_combo_position = ControlGetPos($GUI_configeditor, "", $combo_available_wintrigger_commands)
		GUISetCoord($command_combo_position[0]+$command_combo_position[2]+$color_key_combo_gap, $editor_height-68)
		$butt_wintrigger_add_keys = GUICtrlCreateButton("Add &Keys", 0, 0, 65, 23, $buttonstyle)
		GUICtrlSetResizing(-1, $FIXED_BOTTOM_LEFT)
		GUICtrlSetTip(-1, $add_keys_tip)
		GUICtrlSetOnEvent(-1, "ButtChooseAddSendKeys")
		$task_beep_buttons[1] = CreateTaskBeepButton($buttonstyle)
		local $keys_button_position = TaskKeysPosition(1, $butt_wintrigger_add_keys)
		$event_modifier_labels = CreateWindowTriggerModifierLabels($keys_button_position[0]+$keys_button_position[2]+$color_key_combo_gap, _
			$editor_height-66, $FIXED_BOTTOM_LEFT, "AlwaysTrigger", "AlwaysMatch", "AlwaysTriggerAndMatch")
		SetEventTriggerModifierLabels(false)

		GUISetCoord($editor_width-246, $editor_height-68)

		$butt_add_wintrigger = GUICtrlCreateButton("&New Trigger", 73, 0, 80, 23, $buttonstyle)
		GUICtrlSetResizing(-1, $FIXED_BOTTOM_RIGHT)
		GUICtrlSetOnEvent(-1, "ButtAddNew")
		GUICtrlSetTip(-1, "Create a new event trigger.")

		$butt_save_wintrigger = GUICtrlCreateButton("Save Trigger", 85, 0, 84, 23, $buttonstyle)
		GUICtrlSetResizing(-1, $FIXED_BOTTOM_RIGHT)
		GUICtrlSetOnEvent(-1, "EnterSave")
		GUICtrlSetState(-1, $GUI_DISABLE)
		; multi-function - check tab on fun() and fire.
		GUICtrlSetTip(-1, "Save the current trigger.	(Enter/Ctrl+S)")

		; Invisible drag handle between Always + Exact and New Trigger. Click and drag it to move the window.
		GUISetCoord(0, 0)
		local $wintrigger_both_pos = ControlGetPos($GUI_configeditor, "", $event_modifier_labels[2])
		local $wintrigger_new_pos = ControlGetPos($GUI_configeditor, "", $butt_add_wintrigger)
		local $wintrigger_drag_w = $wintrigger_new_pos[0]-$wintrigger_both_pos[0]-$wintrigger_both_pos[2]-$WINTRIGGER_DRAG_GAP*2
		if $wintrigger_drag_w < $WINTRIGGER_DRAG_MIN_WIDTH then $wintrigger_drag_w = $WINTRIGGER_DRAG_MIN_WIDTH
		$label_wintrigger_drag = GUICtrlCreateLabel("", $wintrigger_both_pos[0]+$wintrigger_both_pos[2]+$WINTRIGGER_DRAG_GAP, $wintrigger_new_pos[1], _
			$wintrigger_drag_w, $wintrigger_new_pos[3], BitOr($SS_NOTIFY, $SS_LEFT), $GUI_WS_EX_PARENTDRAG)
		GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKRIGHT, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
		GUICtrlSetTip(-1, $TIP_DRAG)




	;                                          #                        #
	;  	   #### #                        #     #                       ##
	;  	  #    ##                        #                              #
	;  	 #      #                        #                              #
	;  	 #            ###     # ####    ####   #    # ####      ###     #
	;  	  ##         #   #   ###    #    #    ##   ###    #    #   #    #
	;  		###     #     #   #     #    #     #    #     #   #     #   #
	;  		   #    #######   #     #    #     #    #     #   #######   #
	;  			#   #         #     #    #     #    #     #   #         #
	;  	 #      #   #         #     #    #     #    #     #   #         #
	;  	 ##    #     #    #   #     #    #     #    #     #    #    #   #
	;  	 # ####       ####   ###   ###   ###  ###  ###   ###    ####   ###  ## ## ##


	debug("Building Sentinel Tab..", @ScriptLineNumber, 4)
	GUICtrlCreateTabItem( " Sentinels " )

	GUICtrlSetTip(-1, "Configure tasks triggered by files landing in your Sentinel folders. ")
		local $sentinel_toggle_left = $editor_width-$SENTINEL_TOGGLE_RIGHT-$SENTINEL_TOGGLE_WIDTH

		GUISetCoord($sentinel_toggle_left, $SENTINEL_MASTER_TOP)
		$check_master_sentinel = GUICtrlCreateCheckBox("Enable ALL Sentinels", 0, 0, _
			$SENTINEL_TOGGLE_WIDTH, $SENTINEL_CREATE_BUTTON_HEIGHT, _
			BitOr($chkboxstyle, $BS_PUSHLIKE, $BS_CENTER))
		GUICtrlSetResizing(-1, $FIXED_TOP_RIGHT)
		GUICtrlSetOnEvent(-1, "CheckToggleMasterSentinel")
		GUICtrlSetTip(-1, "Master switch for all Sentinels.")
		SetMasterToggleState()

		GUISetCoord($SENTINEL_SELECTOR_COMBO_LEFT, $SENTINEL_SELECTOR_SECTION_TOP)

		$this_tip = "Which Sentinel you are configuring. " & $MSG_LF & _
					"Right-click the list to rename or remove it."
		GUICtrlCreateLabel("Sentinels:", 0, 0, 100)
		GUICtrlSetResizing(-1, $FIXED_TOP_LEFT)
		GUICtrlSetTip(-1, $this_tip)

		$combo_sentinels = GUICtrlCreateCombo("", 0, _
			$SENTINEL_SELECTOR_COMBO_TOP-$SENTINEL_SELECTOR_SECTION_TOP, _
			$SENTINEL_SELECTOR_COMBO_WIDTH, _
			$SENTINEL_SELECTOR_COMBO_HEIGHT, $read_only_combo_styles)
		GUICtrlSetResizing(-1, $FIXED_TOP_LEFT)
		GUICtrlSetBkColor(-1, 0xFFFFFF)
		GUICtrlSetOnEvent(-1, "SentinelComboSelected")
		GUICtrlSetTip(-1, $this_tip)

		$menu = GUICtrlCreateContextMenu($combo_sentinels)
		GUICtrlCreateMenuitem("Rename Sentinel", $menu)
		GUICtrlSetOnEvent(-1, "MenuRenameSentinel")
		GUICtrlCreateMenuitem("", $menu)
		GUICtrlCreateMenuitem("Clone Sentinel", $menu)
		GUICtrlSetOnEvent(-1, "MenuCloneSentinel")
		GUICtrlCreateMenuitem("", $menu)
		$menu_link_sentinel_task = GUICtrlCreateMenuitem("Link Sentinel's Task..", $menu)
		GUICtrlSetOnEvent(-1, "MenuLinkSentinelTask")
		GUICtrlCreateMenuitem("", $menu)
		GUICtrlCreateMenuitem("Remove this Sentinel", $menu)
		GUICtrlSetOnEvent(-1, "RemoveSentinel")
		GUICtrlCreateMenuitem("", $menu)
		GUICtrlCreateMenuitem("Import Sentinels..", $menu)
		GUICtrlSetOnEvent(-1, "OptionsImportSentinels")

		BuildSentinelsCombo($current_sentinel)
		$icon_sentinel_kind = GUICtrlCreateIcon(@Compiled ? @ScriptFullPath : @ScriptDir & "\Resources\FolderDim.ico", @Compiled ? $SENTINEL_KIND_FOLDER_DIM_INDEX : 0, _
			$SENTINEL_SELECTOR_COMBO_LEFT+$SENTINEL_SELECTOR_COMBO_WIDTH+$SENTINEL_KIND_ICON_GAP, $SENTINEL_KIND_ICON_TOP, _
			$SENTINEL_KIND_ICON_WIDTH, $SENTINEL_KIND_ICON_WIDTH)
		GUICtrlSetResizing(-1, $FIXED_TOP_LEFT)
		GUICtrlSetOnEvent(-1, "SwitchSentinelKind")
		GUICtrlSetTip(-1, "Switch this Sentinel type between Folder and File.")
		$label_sentinel_linked = GUICtrlCreateLabel("", $SENTINEL_SELECTOR_COMBO_LEFT+$SENTINEL_SELECTOR_COMBO_WIDTH+$SENTINEL_KIND_ICON_GAP+$SENTINEL_KIND_ICON_WIDTH+$SENTINEL_KIND_TYPE_WIDTH, _
			$SENTINEL_KIND_ICON_TOP+1, $SENTINEL_LINK_LABEL_WIDTH, $SENTINEL_KIND_ICON_WIDTH, BitOr($SS_NOTIFY, $SS_RIGHT))
		GUICtrlSetColor(-1, $SENTINEL_HOVER_LABEL_COLOR)
		GUICtrlSetResizing(-1, $FIXED_TOP_LEFT)
		GUICtrlSetState(-1, $GUI_HIDE)
		GUICtrlSetOnEvent(-1, "MenuLinkSentinelTask")
		GUICtrlSetTip(-1, "Choose which File Sentinels share this Task.")
		$label_sentinel_kind = GUICtrlCreateLabel("", $SENTINEL_SELECTOR_COMBO_LEFT+$SENTINEL_SELECTOR_COMBO_WIDTH+$SENTINEL_KIND_ICON_GAP+$SENTINEL_KIND_ICON_WIDTH, _
			$SENTINEL_KIND_ICON_TOP+1, $SENTINEL_KIND_TYPE_WIDTH, $SENTINEL_KIND_ICON_WIDTH, $SS_NOTIFY)
		GUICtrlSetColor(-1, $SENTINEL_HOVER_LABEL_COLOR)
		GUICtrlSetResizing(-1, $FIXED_TOP_LEFT)
		GUICtrlSetState(-1, $GUI_HIDE)
		GUICtrlSetOnEvent(-1, "SwitchSentinelKind")
		GUICtrlSetTip(-1, "Switch this Sentinel type between Folder and File.")

		GUISetCoord($sentinel_toggle_left+$SENTINEL_TOGGLE_WIDTH-$SENTINEL_SELECTOR_TOGGLE_WIDTH-$SENTINEL_CREATE_BUTTON_WIDTH-4, $SENTINEL_SELECTOR_COMBO_TOP)
		$butt_create_sentinel = GUICtrlCreateButton("New Sentinel", 0, 0, _
			$SENTINEL_CREATE_BUTTON_WIDTH, $SENTINEL_CREATE_BUTTON_HEIGHT, $buttonstyle)
		GUICtrlSetResizing(-1, $FIXED_TOP_RIGHT)
		GUICtrlSetTip(-1, "Create a new Sentinel..")
		GUICtrlSetOnEvent(-1, "CreateSentinel")

		GUISetCoord($sentinel_toggle_left+$SENTINEL_TOGGLE_WIDTH-$SENTINEL_SELECTOR_TOGGLE_WIDTH, $SENTINEL_SELECTOR_TOGGLE_TOP)
		$check_do_sentinel = GUICtrlCreateCheckBox("Sentinel Disabled", 0, 0, _
			$SENTINEL_SELECTOR_TOGGLE_WIDTH, $SENTINEL_SELECTOR_COMBO_HEIGHT, _
			BitOr($chkboxstyle, $BS_PUSHLIKE, $BS_CENTER))
		GUICtrlSetResizing(-1, $FIXED_TOP_RIGHT)
		GUICtrlSetOnEvent(-1, "CheckToggleSentinel")
		GUICtrlSetTip(-1, "Enable or disable this Sentinel.")
		SetSentinelToggleState()

		GUISetCoord($SENTINEL_FOLDER_INPUT_LEFT, $SENTINEL_FOLDER_SECTION_TOP)

		$this_tip = "This Sentinel's watched folder. " & $MSG_LF & _
					"KeyBind does things with files that land in here. Good things." & $MSG_LF & _
					"Drag and drop a folder into here to immediately set it as the Sentinel's watched folder." & $MSG_LF & _
					"NOTE: Changes to this input take effect IMMEDIATELY."
		$label_sentinel_path = GUICtrlCreateLabel("Sentinel Folder:", 0, 0, 100)
		GUICtrlSetResizing(-1, $FIXED_TOP_LEFT)
		GUICtrlSetTip(-1, $this_tip)

		$input_sentinel_folder = GUICtrlCreateInput(TokenizeString($sentinel_folders[$current_sentinel]), 0, _
			$SENTINEL_FOLDER_INPUT_TOP-$SENTINEL_FOLDER_SECTION_TOP, $editor_width-$SENTINEL_FOLDER_INPUT_RIGHT, $SENTINEL_FOLDER_INPUT_HEIGHT)
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		GUICtrlSetFont(-1, 10, 400, 0, $font_mono, 5)
		GUICtrlSetTip(-1, $this_tip)
		GUICtrlSetLimit(-1, $SENTINEL_FILE_LIST_LIMIT)
		if not FileExists($sentinel_folders[$current_sentinel]) then GUICtrlSetBkColor(-1, $warning_color)

		GUISetCoord($editor_width-10-$SENTINEL_FOLDER_BUTTON_WIDTH, $SENTINEL_FOLDER_BUTTON_TOP)
		$butt_choose_sentinel_folder = GUICtrlCreateButton("", 0, 0, _
			$SENTINEL_FOLDER_BUTTON_WIDTH, $SENTINEL_FOLDER_BUTTON_HEIGHT, BitOr($BS_ICON, $buttonstyle))
		GUICtrlSetResizing(-1, $FIXED_TOP_RIGHT)
		GUICtrlSetTip(-1, "Choose a new Sentinel Folder.." & $MSG_LF & "Right-click to open this Sentinel's folder.")
		GUICtrlSetOnEvent(-1, "ChooseSentinelFolder")

		if @Compiled then
			GUICtrlSetImage(-1, $icon_folder, $icon_folder_index, 0)
		else
			GUICtrlSetImage(-1, @ScriptDir & "\Resources\Folder.ico", 0, 0)
		endif

		$menu = GUICtrlCreateContextMenu($butt_choose_sentinel_folder)
		GUICtrlCreateMenuitem("Open Sentinel folder", $menu)
		GUICtrlSetOnEvent(-1, "MenuOpenSentinelFolder")

		GUISetCoord($SENTINEL_RATE_INPUT_LEFT, $SENTINEL_RATE_SECTION_TOP)

		$this_tip = $SENTINEL_FOLDER_RATE_TIP
		$label_sentinel_rate = GUICtrlCreateLabel("Check every:", 0, 4, 74)
		GUICtrlSetResizing(-1, $FIXED_TOP_LEFT)
		GUICtrlSetTip(-1, $this_tip)

		$input_sentinel_rate = GUICtrlCreateInput($sentinel_rates[$current_sentinel], 72, _
			$SENTINEL_RATE_INPUT_TOP-$SENTINEL_RATE_SECTION_TOP, $SENTINEL_RATE_INPUT_WIDTH, $SENTINEL_RATE_INPUT_HEIGHT)
		GUICtrlSetResizing(-1, $FIXED_TOP_LEFT)
		GUICtrlSetFont(-1, 10, 400, 0, $font_mono, 5)
		GUICtrlSetTip(-1, $this_tip)
		GUICtrlSetLimit(-1, 5)

		$this_tip = "Comma-separated file extensions this Sentinel always ignores." & $MSG_LF & _
					"NOTE: Changes to this input take effect IMMEDIATELY."
		$label_sentinel_ignore = GUICtrlCreateLabel("Ignore:", $SENTINEL_IGNORE_LABEL_LEFT, 4, $SENTINEL_IGNORE_LABEL_WIDTH)
		GUICtrlSetResizing(-1, $FIXED_TOP_LEFT)
		GUICtrlSetTip(-1, $this_tip)

		$input_sentinel_ignore = GUICtrlCreateInput(KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($current_sentinel, "ignore"), $SENTINEL_DEFAULT_IGNORE), $SENTINEL_IGNORE_INPUT_LEFT, _
			$SENTINEL_IGNORE_INPUT_TOP-$SENTINEL_RATE_SECTION_TOP, $editor_width-$SENTINEL_IGNORE_INPUT_LEFT-$SENTINEL_IGNORE_RIGHT_MARGIN, $SENTINEL_IGNORE_INPUT_HEIGHT)
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		GUICtrlSetFont(-1, 10, 400, 0, $font_mono, 5)
		GUICtrlSetTip(-1, $this_tip)
		GUICtrlSetLimit(-1, 1024)

		$butt_sentinel_email = GUICtrlCreateButton($SENTINEL_EMAIL_DIALOG_TITLE, _
			$editor_width-$SENTINEL_RATE_INPUT_LEFT-$SENTINEL_IGNORE_RIGHT_MARGIN-$SENTINEL_EMAIL_BUTTON_WIDTH, 0, $SENTINEL_EMAIL_BUTTON_WIDTH, $SENTINEL_IGNORE_INPUT_HEIGHT)
		GUICtrlSetResizing(-1, $FIXED_TOP_LEFT)
		GUICtrlSetOnEvent(-1, "ConfigureSentinelEmail")
		GUICtrlSetState(-1, $GUI_HIDE)
		GUISetCoord($SENTINEL_TASK_INPUT_LEFT, $SENTINEL_TASK_SECTION_TOP)

		$this_tip = 	"This is your current Sentinel Task for unclassified files. " & $MSG_LF & _
						"This is what KeyBind does to files landing in your Sentinel Folder" & $MSG_LF  & _
						"IF they don't have a file type-specific task set below. "
		$label_sentinel_task = GUICtrlCreateLabel("Global Sentinel Task:", 0, 0)
		GUICtrlSetResizing(-1, $FIXED_TOP_LEFT)
		GUICtrlSetTip(-1, $this_tip)

		$input_sentinel_task = GUICtrlCreateInput($sentinel_tasks[$current_sentinel], 0, _
			$SENTINEL_TASK_INPUT_TOP-$SENTINEL_TASK_SECTION_TOP, $editor_width-$SENTINEL_TASK_INPUT_RIGHT, $SENTINEL_TASK_INPUT_HEIGHT)
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		GUICtrlSetFont(-1, 10, 400, 0, $font_mono, 5)
		GUICtrlSetTip(-1, $this_tip)
		GUICtrlSetLimit(-1, 1024)

		$butt_insert_task_global = GUICtrlCreateButton("", $editor_width-96, -1, 28, 23, BitOr($BS_ICON, $buttonstyle))
		GUICtrlSetResizing(-1, $FIXED_TOP_RIGHT)
		GUICtrlSetTip(-1, "Make your current Task Input (below) the global Sentinel Task." & $MSG_LF & _
						"Shift+Click to do the exact opposite, placing this task into your main Task Input." & $MSG_LF & _
						"Ctrl+Shift+Click to switch the contents of the two inputs around, aka. swap them.")
		GUICtrlSetOnEvent(-1, "InsertSentinelTask")

		if @Compiled then
			GUICtrlSetImage(-1, $icon_arrow, $icon_arrow_index, 0)
		else
			GUICtrlSetImage(-1, $insert_arrow_local, 0, 0)
		endif

		$butt_save_task_global = GUICtrlCreateButton("Save", 32, -1, 45, 23, $buttonstyle)
		GUICtrlSetResizing(-1, $FIXED_TOP_RIGHT)
		GUICtrlSetOnEvent(-1, "SaveSentinelGlobalTask")
		GUICtrlSetTip(-1, "Save this Sentinel task." & $MSG_LF & "Shift+Click to switch between the previous and current saved tasks; click Save to keep the displayed task.")

		GUISetCoord($SENTINEL_TYPES_COMBO_LEFT, $SENTINEL_TYPES_SECTION_TOP)

		$this_tip = "This is what KeyBind does to files landing in your Sentinel Folder " & $MSG_LF & _
					"IF their extensions match one of your specified file type groups." & $MSG_LF & "Right-click here for options."
		$label_sentinel_types = GUICtrlCreateLabel("File Type Groups:", 0, 0, 150)
		GUICtrlSetResizing(-1, $FIXED_TOP_LEFT)
		GUICtrlSetTip(-1, $this_tip)

		$insert = ""
		local $type_list = $sentinel_type_lists[$current_sentinel]

		if IsArray($type_list) and $type_list[0] then
			if InArray($type_list, $sentinel_current_types[$current_sentinel]) then
				$insert = $sentinel_current_types[$current_sentinel]
			else
				$insert = $type_list[1]
			endif
		endif

		$combo_sentinel_types = GUICtrlCreateCombo("", 0, $SENTINEL_TYPES_COMBO_TOP-$SENTINEL_TYPES_SECTION_TOP, _
			$SENTINEL_TYPES_COMBO_WIDTH, _
			$SENTINEL_TYPES_COMBO_HEIGHT, $read_only_combo_styles)
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		GUICtrlSetBkColor(-1, 0xFFFFFF)
		GUICtrlSetOnEvent(-1, "SentinelTypesComboSelected")
		GUICtrlSetTip(-1, $this_tip)

		local $pause_x = Int($editor_width/$SENTINEL_HALF_WIDTH_DIVISOR)-$SENTINEL_TYPES_COMBO_HALF_WIDTH_TWEAK+$SENTINEL_PAUSED_GAP
		$label_sentinel_paused = GUICtrlCreateLabel("[PAUSED]", $pause_x, $SENTINEL_TYPES_COMBO_TOP-$SENTINEL_TYPES_SECTION_TOP, _
			$SENTINEL_PAUSED_LABEL_WIDTH, $SENTINEL_TYPES_COMBO_HEIGHT, BitOr($SS_CENTER, $SS_CENTERIMAGE, $SS_NOTIFY))
		GUICtrlSetResizing(-1, $FIXED_TOP_LEFT)
		GUICtrlSetFont(-1, 9, 700)
		GUICtrlSetColor(-1, $warning_color)
		GUICtrlSetTip(-1, "This file type group is paused. Click to fix it.")
		GUICtrlSetOnEvent(-1, "FixPausedSentinelType")
		GUICtrlSetState(-1, $GUI_HIDE)
		$butt_sentinel_fix = GUICtrlCreateButton("Fix", $pause_x+$SENTINEL_PAUSED_LABEL_WIDTH+$SENTINEL_PAUSED_GAP, _
			$SENTINEL_TYPES_COMBO_TOP-$SENTINEL_TYPES_SECTION_TOP, $SENTINEL_FIX_BUTTON_WIDTH, $SENTINEL_TYPES_COMBO_HEIGHT, $buttonstyle)
		GUICtrlSetResizing(-1, $FIXED_TOP_LEFT)
		GUICtrlSetTip(-1, "Reopen the fix dialog for this paused file type group.")
		GUICtrlSetOnEvent(-1, "FixPausedSentinelType")
		GUICtrlSetState(-1, $GUI_HIDE)

		$label_sentinel_extensions = GUICtrlCreateLabel("", 160, $SENTINEL_TYPES_COMBO_TOP-$SENTINEL_TYPES_SECTION_TOP-2, _
			Int($editor_width/$SENTINEL_HALF_WIDTH_DIVISOR)-$SENTINEL_TYPES_COMBO_HALF_WIDTH_TWEAK-170, _
			$SENTINEL_TYPES_COMBO_HEIGHT, BitOr($SS_LEFT, $SS_CENTERIMAGE, $SS_NOTIFY))
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		GUICtrlSetColor(-1, $COLOR_SILVER)
		GUICtrlSetTip(-1, "The extensions in the selected file type group. Click to edit.")
		GUICtrlSetOnEvent(-1, "MenuEditFileTypeGroup")

		BuildSentinelTypesCombo($insert)

		$this_tip = "This is what KeyBind does to files landing in your Sentinel Folder " & _
					"if their extensions match one of your specified file type groups. "
		GUISetCoord($SENTINEL_TYPES_COMBO_LEFT, $SENTINEL_TYPE_TASK_LABEL_TOP)
		$label_sentinel_type_task = GUICtrlCreateLabel("File Group's Task:", 0, 0, 150)
		GUICtrlSetResizing(-1, $FIXED_TOP_LEFT)
		GUICtrlSetTip(-1, $this_tip)

		$menu = GUICtrlCreateContextMenu($combo_sentinel_types)
		GUICtrlCreateMenuitem("Edit file type extensions", $menu)
		GUICtrlSetOnEvent(-1, "MenuEditFileTypeGroup")
		GUICtrlCreateMenuitem("", $menu)
		GUICtrlCreateMenuitem("Rename file type group", $menu)
		GUICtrlSetOnEvent(-1, "MenuRenameFileTypeGroup")
		GUICtrlCreateMenuitem("", $menu)
		GUICtrlCreateMenuitem("Create new file type group", $menu)
		GUICtrlSetOnEvent(-1, "MenuCreateFileTypeGroup")
		GUICtrlCreateMenuitem("", $menu)
		GUICtrlCreateMenuitem("Remove this Sentinel file type group", $menu)
		GUICtrlSetOnEvent(-1, "RemoveSentinelType")

		$input_sentinel_types_task = GUICtrlCreateInput("", 0, $SENTINEL_TYPE_TASK_INPUT_TOP-$SENTINEL_TYPE_TASK_LABEL_TOP, _
			$editor_width-$SENTINEL_TYPE_TASK_INPUT_RIGHT, $SENTINEL_TYPE_TASK_INPUT_HEIGHT)
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		GUICtrlSetFont(-1, 10, 400, 0, $font_mono, 5)
		GUICtrlSetTip(-1, $this_tip)
		GUICtrlSetLimit(-1, 1024)

		SentinelTypesComboSelected()

		$butt_insert_task_type = GUICtrlCreateButton("", $editor_width-96, -1, 28, 23, BitOr($BS_ICON, $buttonstyle))
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		GUICtrlSetTip(-1, "Make your current Task Input the Task for this Sentinel file type." & $MSG_LF  & _
						"Shift+Click to do the exact opposite, placing this task into your main Task Input." & $MSG_LF & _
						"Ctrl+Shift+Click to switch the contents of the two inputs around, aka. Swap them.")
		GUICtrlSetOnEvent(-1, "InsertSentinelTaskForType")

		if @Compiled then
			GUICtrlSetImage(-1, $icon_arrow, $icon_arrow_index, 0)
		else
			GUICtrlSetImage(-1, $insert_arrow_local, 0, 0)
		endif

		$butt_save_task_type = GUICtrlCreateButton("Save", 32, -1, 45, 23, $buttonstyle)
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		GUICtrlSetOnEvent(-1, "SaveFolderSentinelTypeTask")
		GUICtrlSetTip(-1, "Save the task for this file type." & $MSG_LF & "Shift+Click to switch between the previous and current saved tasks; click Save to keep the displayed task.")

		GUISetCoord(10, $editor_height-65)
		$label_sentinel_commands = GUICtrlCreateLabel("Add Command:", 0, 0, 74, default, $SS_NOTIFY)
		GUICtrlSetResizing(-1, $FIXED_BOTTOM_LEFT)
		GUICtrlSetTip(-1, $macro_mode_tip)
		GUICtrlSetOnEvent(-1, "ToggleSentinelCommandsMode")

		$combo_available_sentinel_commands = GUICtrlCreateCombo("Ignore", 78, -2, 150, 23, $read_only_combo_styles)
		GUICtrlSetFont(-1, 8.5, 400, 0, $font_mono, 5)
		GUICtrlSetResizing(-1, $FIXED_BOTTOM_LEFT)
		GUICtrlSetTip(-1, $add_command_tip & $MSG_LF & "Click the label on the left to switch to @Macro mode.")
		GUICtrlSetOnEvent(-1, "ChooseComboCommand3")

		local $sentinel_cmd_items = AttachCommandMenus($combo_available_sentinel_commands)
		$ctxt_edit_sentinel_command = $sentinel_cmd_items[1]
		$ctxt_restore_sentinel_command = $sentinel_cmd_items[2]

		ApplySentinelCommandsMode($combo_available_sentinel_commands, $label_sentinel_commands)

		GUISetCoord($SENTINEL_ADD_KEYS_LEFT, $editor_height-$SENTINEL_ADD_KEYS_TOP_OFFSET)
		$butt_sentinel_add_keys = GUICtrlCreateButton("Add &Keys", 0, 0, $SENTINEL_ADD_KEYS_WIDTH, $SENTINEL_ADD_KEYS_HEIGHT, $buttonstyle)
		GUICtrlSetResizing(-1, $FIXED_BOTTOM_LEFT)
		GUICtrlSetTip(-1, $add_keys_tip)
		GUICtrlSetOnEvent(-1, "ButtChooseAddSendKeys")
		$task_beep_buttons[2] = CreateTaskBeepButton($buttonstyle)

		; Invisible Sentinels drag handles. Click and drag any of them to move the window.
		GUISetCoord(0, 0)
		local $sentinel_keys_pos = TaskKeysPosition(2, $butt_sentinel_add_keys)
		local $sentinel_types_pos = ControlGetPos($GUI_configeditor, "", $combo_sentinel_types)
		local $sentinel_cmd_pos = ControlGetPos($GUI_configeditor, "", $label_sentinel_commands)
		local $sentinel_types_drag_w = $editor_width-$SENTINEL_DRAG_RIGHT_MARGIN-$sentinel_types_pos[0]-$sentinel_types_pos[2]-$SENTINEL_DRAG_GAP
		if $sentinel_types_drag_w < $SENTINEL_DRAG_MIN_WIDTH then $sentinel_types_drag_w = $SENTINEL_DRAG_MIN_WIDTH
		$label_sentinel_types_drag = GUICtrlCreateLabel("", $sentinel_types_pos[0]+$sentinel_types_pos[2]+$SENTINEL_DRAG_GAP, $sentinel_types_pos[1], _
			$sentinel_types_drag_w, $sentinel_types_pos[3], BitOr($SS_NOTIFY, $SS_LEFT), $GUI_WS_EX_PARENTDRAG)
		GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKRIGHT, $GUI_DOCKTOP, $GUI_DOCKHEIGHT))
		GUICtrlSetTip(-1, $TIP_DRAG)
		local $sentinel_fill_top = $SENTINEL_TYPE_TASK_INPUT_TOP+$SENTINEL_TYPE_TASK_INPUT_HEIGHT+$SENTINEL_DRAG_GAP
		local $sentinel_fill_h = $sentinel_cmd_pos[1]-$SENTINEL_DRAG_GAP-$sentinel_fill_top
		if $sentinel_fill_h < $SENTINEL_DRAG_MIN_WIDTH then $sentinel_fill_h = $SENTINEL_DRAG_MIN_WIDTH
		$label_sentinel_fill_drag = GUICtrlCreateLabel("", $SENTINEL_TYPES_COMBO_LEFT, $sentinel_fill_top, _
			$editor_width-$SENTINEL_TYPES_COMBO_LEFT-$SENTINEL_DRAG_RIGHT_MARGIN, $sentinel_fill_h, BitOr($SS_NOTIFY, $SS_LEFT), $GUI_WS_EX_PARENTDRAG)
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		GUICtrlSetTip(-1, $TIP_DRAG)
		local $sentinel_keys_drag_w = $editor_width-$SENTINEL_DRAG_RIGHT_MARGIN-$sentinel_keys_pos[0]-$sentinel_keys_pos[2]-$SENTINEL_DRAG_GAP
		if $sentinel_keys_drag_w < $SENTINEL_DRAG_MIN_WIDTH then $sentinel_keys_drag_w = $SENTINEL_DRAG_MIN_WIDTH
		$label_sentinel_keys_drag = GUICtrlCreateLabel("", $sentinel_keys_pos[0]+$sentinel_keys_pos[2]+$SENTINEL_DRAG_GAP, $sentinel_keys_pos[1], _
			$sentinel_keys_drag_w, $sentinel_keys_pos[3], BitOr($SS_NOTIFY, $SS_LEFT), $GUI_WS_EX_PARENTDRAG)
		GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKRIGHT, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
		GUICtrlSetTip(-1, $TIP_DRAG)

		SetSentinelsTabState()
		if $sentinel_names[0] then LoadSentinelTabValues()




	;  	                   ##                       ##              ###
	;  	 ### #              #                        #                #
	;  	#   ##              #                        #                #
	;  	#    #     #### #   # ###      ###       ### #   ##   ##      #        ###      #### #
	;  	#         #    ##   ##   #    #   #     #   ##    #    #      #       #   #    #    ##
	;  	 ####    #          #    #   #     #   #     #    #    #      #      #     #   #
	;  	     #   #          #    #   #######   #     #    #    #      #      #######    #####
	;  	#    #   #          #    #   #         #     #    #    #      #      #               #
	;  	##   #    #     #   #    #    #    #    #   ##    #   ##      #       #    #   #     #
	;  	# ###      #####   ###  ###    ####      ### ##    ### ##  #######     ####    ######	##	##

	debug("Building Scheduled Tasks Tab..", @ScriptLineNumber, 4)
	GUICtrlCreateTabItem( " Schedules " )
	GUICtrlSetTip(-1, "Configure tasks triggered on a schedule. ")

	GUISetCoord($SCHEDULE_LEFT, $SCHEDULE_TIME_TOP) ; this whole "block" could be moved as a group, see.

	$group_time = GUICtrlCreateGroup("Schedule Time..", 0, 0, $half_width, $SCHEDULE_TIME_HEIGHT)
	GUICtrlSetResizing(-1, $GUI_DOCKALL)
	GUICtrlSetTip(-1, "Choose the time when this schedule should run.")

		$combo_hours = GUICtrlCreateCombo("1", 5, $SCHEDULE_GROUP_INNER_TOP, 48, 23, $read_only_combo_styles)
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		local $schedule_hours[11] = ["2", "3", "4", "5", "6", "7", "8", "9", "10", "11", "12"]
		for $i = 0 to UBound($schedule_hours)-1
			GUICtrlSetData($combo_hours, $schedule_hours[$i])
		next
		GUICtrlSetTip(-1, "Choose the hour when this schedule should run.")
		GUICtrlCreateLabel(":", 51, 0)
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		GUICtrlSetFont(-1, 12, 700)
		GUICtrlSetOnEvent(-1, "SelectComboHour")
		GUICtrlSetTip(-1, "The selected schedule time.")

		$combo_minutes = GUICtrlCreateCombo("00", 11, 0, 48, 23, $read_only_combo_styles)
		GUICtrlSetResizing(-1, $GUI_DOCKALL)

		for $i = 1 To 59
			GUICtrlSetData(-1, StringFormat("%02d", $i))
		next

		GUICtrlSetOnEvent(-1, "SelectComboMin")
		GUICtrlSetTip(-1, "Choose the minute when this schedule should run.")

		$combo_ampm = GUICtrlCreateCombo("am", 60, 0, 40, 23, $read_only_combo_styles)
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		GUICtrlSetData(-1, "pm")
		GUICtrlSetOnEvent(-1, "SelectAMPM")
		GUICtrlSetTip(-1, "Choose whether the schedule runs before or after midday.")

		$butt_now = GUICtrlCreateButton("Set No&w", 50, -1, 52, 22, $buttonstyle)
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		GUICtrlSetOnEvent(-1, "ButtSetNowTime")
		GUICtrlSetTip(-1, "Set the schedule time to the current time.")

	; Calendar --> Date Picker.
	;
	GUISetCoord($SCHEDULE_LEFT, $SCHEDULE_DATE_TOP)
	local $schedule_date_tip = "Choose the date used by one-date schedules."

	$group_date = GUICtrlCreateGroup("Schedule Date..", 0, 0, $half_width, 194)
	GUICtrlSetResizing(-1, $GUI_DOCKALL)
	GUICtrlSetTip(-1, $schedule_date_tip)

		$calendar_date_picker = GUICtrlCreateMonthCal("", 5, $SCHEDULE_GROUP_INNER_TOP, $half_width-10, 165)
		$calendar_date_pickers[0] = $calendar_date_picker
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		GUICtrlSetOnEvent(-1, "SelectCalendar")

		for $i = 1 to UBound($calendar_date_pickers)-1
			$calendar_date_pickers[$i] = GUICtrlCreateMonthCal("", 0, 0, $half_width-10, 165)
			GUICtrlSetResizing(-1, $GUI_DOCKALL)
			GUICtrlSetOnEvent(-1, "SelectCalendar")
			GUICtrlSetState(-1, $GUI_HIDE)
		next

		$calendar_blinds = GUICtrlCreateLabel("Date not used", 0, 0, $half_width-10, 165, BitOr($SS_CENTER, $SS_CENTERIMAGE, $SS_NOTIFY))
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		GUICtrlSetBkColor(-1, 0xffffff)
		GUICtrlSetColor(-1, $COLOR_LTGREY)
		GUICtrlSetFont(-1, 12, 600, 0, $font_mono, 5)
		GUICtrlSetTip(-1, "This schedule frequency does not use a specific date.")

		SetCalendar()


	; User Presets.
	;
	GUISetCoord($schedule_right_x, $SCHEDULE_PRESETS_TOP)

	$group_presets = GUICtrlCreateGroup("Schedule Presets..", 0, 0, $schedule_right_width, $SCHEDULE_PRESETS_HEIGHT)
	GUICtrlSetTip(-1, "Choose, rename or create a schedule preset.")

		$insert = ""
		if IsArray($preset_names) and $preset_names[0] then $insert = $preset_names[1]

		$combo_presets = GUICtrlCreateCombo($insert, 5, $SCHEDULE_GROUP_INNER_TOP, $schedule_right_width-120, 23, $combo_styles)
		GUICtrlSetTip(-1, "Choose a saved schedule, or enter a name for a new one. Right-click for export options and deletion history.")

		if IsArray($preset_names) and $preset_names[0] > 1 then
			for $i = 2 to $preset_names[0]
				GUICtrlSetData(-1, $preset_names[$i], $current_preset)
			next
		endif

		$butt_del_schedule = GUICtrlCreateButton("X", $schedule_right_width-115, -1, 18, 22, $buttonstyle)
		GUICtrlSetOnEvent(-1, "DeleteSchedule")
		GUICtrlSetTip(-1, "Delete the selected schedule preset.")

		$butt_revert_schedule = GUICtrlCreateButton(" &Revert", 21, 0, 40, 22, $buttonstyle)
		GUICtrlSetOnEvent(-1, "RevertSchedule")
		GUICtrlSetTip(-1, "Discard unsaved changes and restore the selected schedule preset.")
		GUICtrlSetState(-1, $GUI_DISABLE)

		$butt_save_schedule = GUICtrlCreateButton(" &Save", 44, 0, 40, 22, $buttonstyle)
		GUICtrlSetOnEvent(-1, "EnterSave")
		GUICtrlSetTip(-1, "Save the current schedule settings as the named preset.")

	; Presets Combo Context menu.
	;
	$context_ex_schedules = GUICtrlCreateContextMenu($combo_presets)

		GUICtrlCreateMenuitem("Export Schedule..", $context_ex_schedules)
		GUICtrlSetOnEvent(-1, "ExportSchedule")

		GUICtrlCreateMenuitem("Export Schedule into collection..", $context_ex_schedules)
		GUICtrlSetOnEvent(-1, "ExportScheduleIntoCollection")

		GUICtrlCreateMenuitem("", $context_ex_schedules)

		GUICtrlCreateMenuitem("Export all Schedules..", $context_ex_schedules)
		GUICtrlSetOnEvent(-1, "ExportAllSchedules")

		$context_ex_schedules_end = GUICtrlCreateDummy()
		GUICtrlCreateMenuitem("Deletion history", $context_ex_schedules)
		GUICtrlSetOnEvent(-1, "ShowDeletionHistory")

	; Frequency (one-third width, shares its row with the switches group).
	;
	local $frequency_width = Int(($schedule_right_width-$GROUP_MARGIN)/$SCHEDULE_FREQUENCY_DIVISOR)+$SCHEDULE_FREQUENCY_EXTRA_WIDTH
	local $switches_width = $schedule_right_width-$frequency_width-$GROUP_MARGIN
	local $switch_button_width = Int(($switches_width-$SCHEDULE_SWITCH_LEFT_PADDING-$SCHEDULE_SWITCH_BUTTON_GAP-$SCHEDULE_SWITCH_RIGHT_PADDING)/2)
	local $pushstyle = BitOr($WS_TABSTOP, $BS_AUTOCHECKBOX, $BS_PUSHLIKE, $BS_RIGHTBUTTON)
	GUISetCoord($schedule_right_x, $SCHEDULE_FREQUENCY_TOP)

	$group_frequency = GUICtrlCreateGroup("Schedule Frequency..", 0, 0, $frequency_width, $SCHEDULE_FREQUENCY_HEIGHT)
	GUICtrlSetTip(-1, "Choose how often this schedule should run.")

		$insert = ""
		if IsArray($frequencies) and $frequencies[0] then $insert = $frequencies[1]

		$combo_frequency = GUICtrlCreateCombo($insert, 5, $SCHEDULE_GROUP_INNER_TOP, 80, 23, $read_only_combo_styles)
		GUICtrlSetTip(-1, "Choose a daily, weekday, weekend, one-date or custom schedule.")

		if IsArray($frequencies) and $frequencies[0] > 1 then
			for $i = 2 To $frequencies[0]
				GUICtrlSetData(-1, $frequencies[$i] & "")
			next
		endif

		GUICtrlSetOnEvent(-1, "SelectComboFrequency")

		$label_custom_frequency = GUICtrlCreateLabel("Repeat Every..", 1, 26)
		GUICtrlSetTip(-1, "Set the interval used by a custom schedule.")

		$combo_custom_unit = GUICtrlCreateCombo("1", 0, 15, 36, 23, $read_only_combo_styles)

		for $i = 2 To 100
			GUICtrlSetData(-1, $i)
		next

		GUICtrlSetOnEvent(-1, "SelectComboCustomUnit")
		GUICtrlSetTip(-1, "Choose how many minutes, hours, days, weeks, months or years between runs.")

		$combo_custom_period = GUICtrlCreateCombo("Years", 40, 0, 64, 23, $read_only_combo_styles)
		local $custom_periods[5] = ["Months", "Weeks", "Days", "Hours", "Minutes"]
		for $i = 0 to UBound($custom_periods)-1
			GUICtrlSetData($combo_custom_period, $custom_periods[$i])
		next
		GUICtrlSetOnEvent(-1, "SelectComboCustomPeriod")
		GUICtrlSetTip(-1, "Choose whether the custom interval is measured in minutes, hours, days, weeks, months or years.")

	; Enable/Disable Switches (two-thirds width, shares its row with the frequency group).
	;
	GUISetCoord($schedule_right_x+$frequency_width+$GROUP_MARGIN, $SCHEDULE_SWITCHES_TOP)
	$group_switches = GUICtrlCreateGroup("", 0, 0, $switches_width, $SCHEDULE_SWITCHES_HEIGHT)
	GUICtrlSetTip(-1, "Enable this preset and control the schedule system as a whole.")

		local $switch_button_top = $SCHEDULE_SWITCH_FRAME_TOP+Int(($SCHEDULE_SWITCHES_HEIGHT-$SCHEDULE_SWITCH_FRAME_TOP-$SCHEDULE_SWITCH_FRAME_BOTTOM-$SCHEDULE_SWITCH_BUTTON_HEIGHT)/2)
		$check_preset_enabled = GUICtrlCreateCheckbox("Preset " & $str_enabled & ".", _
														$SCHEDULE_SWITCH_LEFT_PADDING, $switch_button_top, $switch_button_width, $SCHEDULE_SWITCH_BUTTON_HEIGHT, $pushstyle)
		GUICtrlSetOnEvent(-1, "CheckScheduleEnabled")
		GUICtrlSetTip(-1, "Enable or disable the selected schedule preset.")

		$check_master_enabled = GUICtrlCreateCheckbox("Master " & $str_enabled & ".", _
														$switch_button_width+$SCHEDULE_SWITCH_BUTTON_GAP, 0, $switch_button_width, $SCHEDULE_SWITCH_BUTTON_HEIGHT, $pushstyle)
		GUICtrlSetOnEvent(-1, "CheckMasterEnabled")
		GUICtrlSetTip(-1, "Enable or disable all scheduled tasks.")
		MasterSwitch($schedules_enabled)


	; Skip-when-apps-foreground list.
	;
	GUISetCoord($schedule_right_x+$frequency_width+$GROUP_MARGIN, $SCHEDULE_SKIP_TOP)
	$group_skip = GUICtrlCreateGroup("Skip for these apps:", 0, 0, $switches_width, $SCHEDULE_SKIP_HEIGHT)
	GUICtrlSetTip(-1, "A schdule can skip firing when certain programs are in the foreground (e.g. your movie player)")

		$input_schedule_skip = GUICtrlCreateInput("", 5, $SCHEDULE_GROUP_INNER_TOP, $switches_width-5-$PICKER_BUTTON_WIDTH-9, 20)
		GUICtrlSetTip(-1, "The Skip List. A semicolon-separated list of program names," & @LF & "the schedule will skip firing if any othese programs are in the foreground")
		GUICtrlSetOnEvent(-1, "SkipAppsInputChanged")
		$butt_schedule_skip_pick = GUICtrlCreateButton("Pick", $switches_width-$PICKER_BUTTON_WIDTH-11, $SCHEDULE_GROUP_INNER_TOP-16, $PICKER_BUTTON_WIDTH, 20, $buttonstyle)
		GUICtrlSetOnEvent(-1, "ChooseScheduleSkipApp")
		GUICtrlSetTip(-1, "Click here to add an app to the skip lisk")

		SelectedComboSchedulePresets()


	; Help system.
	;
	GUISetCoord($schedule_right_x, $SCHEDULE_HELP_TOP)

	$group_schedule_help = GUICtrlCreateGroup("", 0, 0, $schedule_right_width, $SCHEDULE_HELP_HEIGHT)
	GUICtrlSetTip(-1, "Help for the schedule control currently under the pointer.")

		$label_help_box = GUICtrlCreateLabel($help_default_tip, 7, $SCHEDULE_GROUP_INNER_TOP, $schedule_right_width-14, 83, BitOr($SS_NOTIFY, $SS_LEFT), $GUI_WS_EX_PARENTDRAG)
		GUICtrlSetFont(-1, 8.5, 300, 0, $font_mono, 5)
		GUICtrlSetOnEvent(-1, "ClickHelp")
		GUICtrlSetTip(-1, "Shows help for schedule controls.")

	; Task helpers.
	;
	GUISetCoord($SCHEDULE_TASK_ROW_LEFT, $editor_height-$SCHEDULE_TASK_ROW_OFFSET)

		$label_schedule_commands = GUICtrlCreateLabel("Add Command:", 0, 0, 74, default, $SS_NOTIFY)
		GUICtrlSetResizing(-1, $FIXED_BOTTOM_LEFT)
		GUICtrlSetTip(-1, $macro_mode_tip)
		GUICtrlSetOnEvent(-1, "ToggleCommandsMacrosMode")
		$combo_available_schedule_commands = GUICtrlCreateCombo("", $SCHEDULE_COMMAND_COMBO_LEFT, -2, $SCHEDULE_COMMAND_COMBO_WIDTH, 23, $read_only_combo_styles)
		GUICtrlSetResizing(-1, $FIXED_BOTTOM_LEFT)
		GUICtrlSetTip(-1, $add_command_tip & $MSG_LF & "Click the label on the left to switch to @Macro mode.")

		if IsArray($all_commands) and $all_commands[0] > 1 then
			GUICtrlSetOnEvent(-1, "ChooseComboCommand4")

			for $i = 1 to $all_commands[0]
				GUICtrlSetData(-1, $all_commands[$i])
				GUICtrlSetFont(-1, 8.5, 400, 0, $font_mono, 5)
			next
		endif

		local $schedule_cmd_items = AttachCommandMenus($combo_available_schedule_commands)
		$ctxt_edit_schedule_command = $schedule_cmd_items[1]
		$ctxt_restore_schedule_command = $schedule_cmd_items[2]

		GUISetCoord($SCHEDULE_TASK_ROW_LEFT+$SCHEDULE_COMMAND_COMBO_LEFT+$SCHEDULE_COMMAND_COMBO_WIDTH+$SCHEDULE_KEYS_GAP, $editor_height-$SCHEDULE_TASK_ROW_OFFSET+$SCHEDULE_KEYS_TOP_TWEAK)
		$butt_schedule_add_keys = GUICtrlCreateButton("Add &Keys", 0, 0, $SCHEDULE_KEYS_WIDTH, 23, $buttonstyle)
		GUICtrlSetResizing(-1, $FIXED_BOTTOM_LEFT)
		GUICtrlSetTip(-1, $add_keys_tip)
		GUICtrlSetOnEvent(-1, "ButtChooseAddSendKeys")
		$task_beep_buttons[3] = CreateTaskBeepButton($buttonstyle)

		; Invisible Schedules drag handles. Click and drag either of them to move the window.
		GUISetCoord(0, 0)
		local $schedule_keys_pos = TaskKeysPosition(3, $butt_schedule_add_keys)
		local $schedule_keys_drag_w = $editor_width-$SCHEDULE_RIGHT_MARGIN-$schedule_keys_pos[0]-$schedule_keys_pos[2]-$SCHEDULE_DRAG_GAP
		if $schedule_keys_drag_w < $SCHEDULE_DRAG_MIN_WIDTH then $schedule_keys_drag_w = $SCHEDULE_DRAG_MIN_WIDTH
		$label_schedule_keys_drag = GUICtrlCreateLabel("", $schedule_keys_pos[0]+$schedule_keys_pos[2]+$SCHEDULE_DRAG_GAP, $schedule_keys_pos[1], _
			$schedule_keys_drag_w, $schedule_keys_pos[3], BitOr($SS_NOTIFY, $SS_LEFT), $GUI_WS_EX_PARENTDRAG)
		GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKRIGHT, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
		GUICtrlSetTip(-1, $TIP_DRAG)
		local $schedule_help_pos = ControlGetPos($GUI_configeditor, "", $group_schedule_help)
		local $schedule_fill_top = $schedule_help_pos[1]+$schedule_help_pos[3]
		local $schedule_fill_h = $schedule_keys_pos[1]-$schedule_fill_top
		if $schedule_fill_h < $SCHEDULE_DRAG_MIN_WIDTH then $schedule_fill_h = $SCHEDULE_DRAG_MIN_WIDTH
		$label_schedule_fill_drag = GUICtrlCreateLabel("", $schedule_help_pos[0], $schedule_fill_top, _
			$schedule_help_pos[2], $schedule_fill_h, BitOr($SS_NOTIFY, $SS_LEFT), $GUI_WS_EX_PARENTDRAG)
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		GUICtrlSetTip(-1, $TIP_DRAG)
		local $schedule_switches_pos = ControlGetPos($GUI_configeditor, "", $group_switches)
		local $schedule_switches_drag_top = $schedule_switches_pos[1]+$schedule_switches_pos[3]
		local $schedule_switches_drag_h = $schedule_help_pos[1]-$schedule_switches_drag_top
		if $schedule_switches_drag_h < $SCHEDULE_DRAG_MIN_WIDTH then $schedule_switches_drag_h = $SCHEDULE_DRAG_MIN_WIDTH
		$label_schedule_switches_drag = GUICtrlCreateLabel("", $schedule_switches_pos[0], $schedule_switches_drag_top, _
			$schedule_switches_pos[2], $schedule_switches_drag_h, BitOr($SS_NOTIFY, $SS_LEFT), $GUI_WS_EX_PARENTDRAG)
		GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKRIGHT, $GUI_DOCKTOP, $GUI_DOCKHEIGHT))
		GUICtrlSetTip(-1, $TIP_DRAG)




	; 	  ####               #           #
	; 	 #    #              #
	; 	#      #  ## ###   #######     ###        ###     ## ###     #### #
	; 	#      #   ##   #    #           #       #   #     ##   #   #    ##
	; 	#      #   #     #   #           #      #     #    #    #   #
	; 	#      #   #     #   #           #      #     #    #    #    #####
	; 	#      #   #     #   #           #      #     #    #    #         #
	; 	 #    #    ##   #    #    #      #       #   #     #    #   #     #
	; 	  ####     # ###      ####    #######     ###     ###  ###  ######
	; 	           #
	; 	           #
	; 	          ###

	; Options groups are layed out as wrapping blocks, and will slide in and
	; out as you resize the GUI. Drag a group title to reorder; the order
	; persists as option_group_order. See $option_block_order.

	debug("Building Options Tab..", @ScriptLineNumber, 4)
	local $option_tab = GUICtrlCreateTabItem( " Options " )
	SetOptionPlainTip($option_tab, "Configure KeyBind's advanced options..")

	local $options_coord_mode = AutoItSetOption("GUICoordMode", 1)
	AdlibUnRegister("ClearOptionStatus")
	LoadOptionGroupOrder()
	$option_lmb_was_down = false
	CancelOptionGroupDrag()
	$option_scroll_notice_shown = false
	$option_status_persistent = false
	$option_control_count = 0
	$option_toggle_count = 0
	for $i = 1 to UBound($option_toggle_origin_set)-1
		$option_toggle_origin_set[$i] = false
		$option_toggle_last[$i] = 0
	next
	for $i = 0 to UBound($path_origin_set)-1
		$path_origin_set[$i] = false
		$path_last[$i] = 0
	next
	$option_layout_count = 0
	$option_tip_count = 0
	$option_ctrl_down = false
	$option_blanked_count = 0
	$option_popup_for = 0

	local $left_margin = 10
	local $inner_margin = 16
	local $top_margin = 20
	local $field_gap = 10
	local $general_field_width
	local $timing_field_width = 130
	local $row_y
	$option_left_margin = $left_margin

	; Fixed blocks use separate top padding to clear their group titles/captions.
	$option_block_width[1] = 282
	$general_field_width = Int(($option_block_width[1]-($inner_margin*2)-$field_gap)/2)
	$option_block_width[2] = ($inner_margin*2)+$timing_field_width
	$option_block_width[3] = ($inner_margin*2)+248
	$option_block_width[4] = ($inner_margin*2)+338
	$option_block_width[8] = ($inner_margin*2)+328

	; Each block width drives its content (rows are zero-based): rows derive from the width above, so one number resizes a block.
	local $sound_rows = 0
	for $sound_index = 1 to $notification_sounds[0][$NOTIFICATION_KEY]
		if StringLeft($notification_sounds[$sound_index][$NOTIFICATION_KEY], 5) = "hiit_" then continueloop
		if $notification_sounds[$sound_index][$NOTIFICATION_KIND] = $NOTIFICATION_BEEP_PARAMS then $sound_rows += 1
	next
	; Master, CountDown heading, completion and the three ListView rows.
	$sound_rows += 6
	local $general_rows = 11
	local $timing_rows = 8
	local $runtime_rows = 7
	local $path_rows = 9
	local $io_rows = 6
	local $rec_rows = 6
	local $rec_label_width = 88
	local $rec_input_width
	local $rec_field_width
	$option_block_width[6] = 330
	$rec_field_width = Int(($option_block_width[6]-($inner_margin*2)-$field_gap)/2)
	$rec_input_width = $rec_field_width-$rec_label_width
	local $io_button_width
	local $color_rows = 9
	local $color_section_gap = 4
	local $web_rows = 3
	local $mail_rows = 8
	local $color_label_width
	local $color_well_width = 60
	local $color_row_height = 22
	$option_block_width[7] = 204
	$color_label_width = $option_block_width[7]-($inner_margin*2)-$field_gap-$color_well_width
	$option_block_height[1] = $top_margin+$inner_margin+(19*($general_rows-1))+20
 	$option_block_height[2] = $top_margin+$inner_margin+(22*($timing_rows-1))+18
	$option_block_height[3] = $top_margin+$inner_margin+(22*($runtime_rows-1))+18+$IDLE_IGNORE_EXTRA_TOP+$IDLE_IGNORE_PICK_DOWN
	$option_block_height[4] = $top_margin+$inner_margin+(22*($path_rows-1))+18
	$option_block_height[6] = $top_margin+$inner_margin+(22*($rec_rows-1))+18
	$option_block_width[5] = 262
	$io_button_width = Int(($option_block_width[5]-($inner_margin*2)-$field_gap)/2)
	$option_block_width[10] = ($inner_margin*2)+252
	$option_block_height[5] = $top_margin+$inner_margin+(22*($io_rows-1))+18
	$option_block_height[7] = $top_margin+$inner_margin+($color_row_height*($color_rows-1))+18+($color_section_gap*2)
	$option_block_height[8] = $top_margin+$inner_margin+(22*($web_rows-1))+18
	$option_block_height[9] = $top_margin+$inner_margin+(22*($mail_rows-1))+18
	$option_block_height[10] = $top_margin+$inner_margin+(23*($sound_rows-1))+18-$COUNTDOWN_CONTENT_UP
	$option_block_width[11] = ($inner_margin*2)+130
		$option_block_height[11] = $top_margin+$inner_margin+(22*7)+30
	$option_block_width[12] = 334
	$option_block_height[12] = $top_margin+$inner_margin+(23*7)+18
	CalculateOptionBlockPositions($editor_width)


	$option_current_block = 1
	$option_group_controls[1] = GUICtrlCreateGroup("General", $option_block_x[1], $option_block_y[1], $option_block_width[1], $option_block_height[1])
	RegisterOptionLayout($option_group_controls[1])
	SetOptionPlainTip($option_group_controls[1], "General KeyBind behaviour and interface options.")

		local $general_left = $option_block_x[1]+$inner_margin
		local $general_right = $general_left+$general_field_width+$field_gap

		for $i = 0 to $general_rows-1
			$row_y = OptionRowY($option_block_y[1], $top_margin, $i, 19)

			switch $i		; CreateOptionNumber($label, $ini_key, $default_value, $minimum, $maximum, $x, $y, $label_width, $input_width)
				case 0
					CreateOptionCheck("CAPSLOCK info", "capslock_info", $ON, $general_left, $row_y, $general_field_width)
					CreateOptionCheck("Case-sensitive titles", "case_sensitive", $ON, $general_right, $row_y, $general_field_width)

				case 1
					CreateOptionCheck("Copy window info", "copy_window_info", $OFF, $general_left, $row_y, $general_field_width)
					CreateOptionCheck("HotKey display fixed", "persistent_hotkey_window", $OFF, $general_right, $row_y, $general_field_width)

				case 2
					CreateOptionCheck("Copy colours", "color_to_clipboard", $ON, $general_left, $row_y, $general_field_width)
					$check_fixed_trigger_delay = CreateOptionCheck("Fixed trigger delay", "fixed_trigger_delay", $OFF, $general_right, $row_y, $general_field_width)

				case 3
					CreateOptionCheck("Hover to show", "hover_to_show", $ON, $general_left, $row_y, $general_field_width)
					$check_associate_kc_files = CreateOptionCheck("Associate .kc files", "associate_kc_files", $OFF, $general_right, $row_y, $general_field_width)
					if not @Compiled then GUICtrlSetState($check_associate_kc_files, $GUI_DISABLE)

				case 4
					CreateOptionCheck("Always on top", "always_on_top", $OFF, $general_left, $row_y, $general_field_width)
					$check_start_with_windows = CreateOptionCheck("Start with Windows", "start_with_windows", $OFF, $general_right, $row_y, $general_field_width)
					if not @Compiled then GUICtrlSetState($check_start_with_windows, $GUI_DISABLE)
					$context_start_with_windows = 0
					$context_start_with_windows_item = 0
					RefreshStartWithWindowsContextMenu()

				case 5
					CreateOptionCheck("Show Runtime", "show_runtime", $ON, $general_left, $row_y, $general_field_width)
					CreateOptionCheck("Monitor app usage", "usage_monitor", $OFF, $general_right, $row_y, $general_field_width)

				case 6
					CreateOptionCheck("Task History", "task_history", $ON, $general_left, $row_y, $general_field_width)
					CreateOptionCheck("CountDown persists", "keep_countdown", $OFF, $general_right, $row_y, $general_field_width)

				case 7
					$hover_sensitivity_controls = CreateOptionNumber("Hover to show", "hover_sensitivity", 8, 1, 10, $general_left, $row_y-2, 76, 36)
					SetHoverSensitivityState()
					$countdown_corner_controls = CreateOptionNumber("Timer corners", "countdown_corner_radius", 6, 0, $COUNTDOWN_MINI_HEIGHT/2, $general_right, $row_y-2, 76, 36)

				case 8
					$clip_slots_controls = CreateOptionNumber("ClipBoard slots", "max_clipboard_slots", 100, 1, 1000, $general_left, $row_y, 76, 42, $GENERAL_INPUT_ALIGN_SHIFT)

					CreateOptionCombo("Line Feeds", "line_feed", "LF", $LINE_FEED_ITEMS, $general_right, $row_y, 76, 50, default, -2, 0, $GENERAL_COMBO_ALIGN_SHIFT)

				case 9
					CreateOptionCombo("Coords", "position_saving_method", "absolute", "absolute" & Chr(30) & "desktop" & Chr(30) & "workarea", _
						$general_left, $row_y+2, 64, 68, default, 0, 0, $GENERAL_COMBO_ALIGN_SHIFT-8)
					CreateOptionCheck("Notify on *Control()", "commands_notify", $ON, $general_right, $row_y+4, $general_field_width)
				case 10
					$butt_dialog_font = GUICtrlCreateButton("Dialog Font", $general_left, $row_y+$DIALOG_FONT_BUTTON_DOWN, $DIALOG_FONT_BUTTON_WIDTH, 20)
					RegisterOptionLayout($butt_dialog_font)
					GUICtrlSetOnEvent($butt_dialog_font, "ChooseDialogFont")
					SyncFontButton($butt_dialog_font, "dialog_font", $DIALOG_FONT_DEFAULT)
					$butt_input_font = GUICtrlCreateButton("Input font", $general_right, $row_y+$DIALOG_FONT_BUTTON_DOWN, $DIALOG_FONT_BUTTON_WIDTH, 20)
					RegisterOptionLayout($butt_input_font)
					GUICtrlSetOnEvent($butt_input_font, "ChooseInputFont")
					SyncFontButton($butt_input_font, "inputbox_font", $INPUTBOX_FONT_DEFAULT)
			endswitch
		next


	GUICtrlCreateGroup("", -99, -99, 1, 1)

	$option_current_block = 2
	$option_group_controls[2] = GUICtrlCreateGroup("Mouse && Timing", $option_block_x[2], $option_block_y[2], $option_block_width[2], $option_block_height[2])
	RegisterOptionLayout($option_group_controls[2])
	SetOptionPlainTip($option_group_controls[2], "Timing and mouse options.")

		local $timing_left = $option_block_x[2]+$inner_margin

		$row_y = OptionRowY($option_block_y[2], $top_margin, 0, 22)
		CreateOptionCombo("Mouse", "mouse_pos_scheme", "absolute", "absolute" & Chr(30) & "relative" & Chr(30) & "window", $timing_left, $row_y, 64, $timing_field_width-64)

		$row_y = OptionRowY($option_block_y[2], $top_margin, 1, 22)
		CreateOptionNumber("Mouse delay", "mouse_delay", 50, 0, 1000, $timing_left, $row_y, 64, $timing_field_width-64)

		$row_y = OptionRowY($option_block_y[2], $top_margin, 2, 22)
		CreateOptionNumber("Key down", "sendkeydown_delay", 25, 0, 1000, $timing_left, $row_y, 64, $timing_field_width-64)

		$row_y = OptionRowY($option_block_y[2], $top_margin, 3, 22)
		CreateOptionNumber("Key delay", "sendkey_delay", 25, 0, 1000, $timing_left, $row_y, 64, $timing_field_width-64)

		$row_y = OptionRowY($option_block_y[2], $top_margin, 4, 22)
		CreateOptionNumber("Block sec", "block_time", 0, 0, 60000, $timing_left, $row_y, 64, $timing_field_width-64)

		$row_y = OptionRowY($option_block_y[2], $top_margin+4, 5, 22)
		CreateOptionCheck("Low-level hooks", "low_level_hooks", $ON, $timing_left, $row_y, $timing_field_width)

		$row_y = OptionRowY($option_block_y[2], $top_margin+4, 6, 22)
		$check_use_raw_hooks = CreateOptionCheck("Use Raw Input", "use_raw_hooks", $OFF, $timing_left, $row_y, $timing_field_width)

		$row_y = OptionRowY($option_block_y[2], $top_margin+4, 7, 22)
		$check_notify_on_hooks = CreateOptionCheck("Notify on hooks", "notify_on_hooks", $OFF, $timing_left, $row_y, $timing_field_width)
		SetNotifyOnHooksState()


	GUICtrlCreateGroup("", -99, -99, 1, 1)

	$option_current_block = 4
	$option_group_controls[4] = GUICtrlCreateGroup("Paths and Dates", $option_block_x[4], $option_block_y[4], $option_block_width[4], $option_block_height[4])
	RegisterOptionLayout($option_group_controls[4])
	SetOptionPlainTip($option_group_controls[4], "Task defaults and paths used by KeyBind.")

		local $path_x = $option_block_x[4]+$inner_margin
		local $path_label_width = 72
		local $path_input_width = $option_block_width[4]-($inner_margin*2)-$path_label_width-$PATH_PICK_WIDTH-$PATH_PICK_GAP
		local $path_button_x = $path_x+$path_label_width+$path_input_width+$PATH_PICK_GAP

		for $i = 0 to $path_rows-1
			$row_y = OptionRowY($option_block_y[4], $top_margin, $i, 23)

			switch $i
				case 0
					$path_inputs[$i] = CreateOptionInput("Editor", "editor", "notepad.exe", $path_x, $row_y, $path_label_width, $path_input_width, _
																								$OPTION_INPUT_LIMIT, false, "TogglePathPrevious")
					ArmPathRevertLabel($i)
					$path_buttons[$i] = CreatePathPickButton($path_button_x, $row_y, "editor", "ChoosePathPick", "doc", $buttonstyle)

				case 1
					$path_inputs[$i] = CreateOptionInput("Scripts", "scripts_dir", "@DataDir\Scripts", $path_x, $row_y, $path_label_width, _
																	$path_input_width, $OPTION_INPUT_LIMIT, false, "TogglePathPrevious")
					ArmPathRevertLabel($i)
					$path_buttons[$i] = CreatePathPickButton($path_button_x, $row_y, "scripts_dir", "ChoosePathPick", "folder", $buttonstyle)

				case 2
					$path_inputs[$i] = CreateOptionInput("Date format", "date_format", "@Year-@Mon-@MDay", $path_x, $row_y, $path_label_width, _
																		$path_input_width, $OPTION_INPUT_LIMIT, false, "TogglePathPrevious")
					ArmPathRevertLabel($i)
					$path_buttons[$i] = CreatePathPickButton($path_button_x, $row_y, "date_format", "ChooseDateFormat", "clock", $buttonstyle)

				case 3
					$path_inputs[$i] = CreateOptionInput("Info file", "info_file", "@DataDir\KeyBind_Window_Info.txt", _
										$path_x, $row_y, $path_label_width, $path_input_width, $OPTION_INPUT_LIMIT, false, "TogglePathPrevious")
					ArmPathRevertLabel($i)
					$path_buttons[$i] = CreatePathPickButton($path_button_x, $row_y, "info_file", "ChoosePathPick", "doc", $buttonstyle)

				case 4
					$path_inputs[$i] = CreateOptionInput("Debug log", "debug_log", "@DataDir\debug.log", _
										$path_x, $row_y, $path_label_width, $path_input_width, $OPTION_INPUT_LIMIT, false, "TogglePathPrevious")
					ArmPathRevertLabel($i)
					$path_buttons[$i] = CreatePathPickButton($path_button_x, $row_y, "debug_log", "ChoosePathPick", "doc", $buttonstyle)

				case 5
					$path_inputs[$i] = CreateOptionInput("Server log", "server_log", "@DataDir\server.log", $path_x, $row_y, $path_label_width, $path_input_width, _
																								$OPTION_INPUT_LIMIT, false, "TogglePathPrevious")
					ArmPathRevertLabel($i)
					$path_buttons[$i] = CreatePathPickButton($path_button_x, $row_y, "server_log", "ChoosePathPick", "doc", $buttonstyle)

				case 6
					$path_inputs[$i] = CreateOptionInput("Log viewer", "log_viewer", "", $path_x, $row_y, $path_label_width, $path_input_width, _
																								$OPTION_INPUT_LIMIT, false, "TogglePathPrevious")
					ArmPathRevertLabel($i)
					$path_buttons[$i] = CreatePathPickButton($path_button_x, $row_y, "log_viewer", "ChoosePathPick", "doc", $buttonstyle)

				case 7
					$path_inputs[$i] = CreateOptionInput("Colour report", "color_report_file", "@DataDir\Color Report.txt", _
									$path_x, $row_y, $path_label_width, $path_input_width, $OPTION_INPUT_LIMIT, false, "TogglePathPrevious")
					ArmPathRevertLabel($i)
					$path_buttons[$i] = CreatePathPickButton($path_button_x, $row_y, "color_report_file", "ChoosePathPick", "doc", $buttonstyle)

				case 8
					$combo_between_format = CreateOptionCombo("Between Days", "between_date_format", "days", GetBetweenFormatItems(), $path_x, $row_y, $path_label_width, $path_input_width)
					local $between_button = GUICtrlCreateButton("", $path_button_x, $row_y-1, $PATH_PICK_WIDTH, 20, BitOr($BS_ICON, $buttonstyle))
					RegisterOptionLayout($between_button)
					GUICtrlSetOnEvent($between_button, "EditBetweenDaysLines")
					GUICtrlSetTip($between_button, "Edit the custom 'BetweenDays' messages shown in calendar tips.")
					if @Compiled then
						GUICtrlSetImage($between_button, $icon_message, $icon_message_index, 0)
					else
						GUICtrlSetImage($between_button, @ScriptDir & "\Resources\message.ico", 0, 0)
					endif
			endswitch
		next


	GUICtrlCreateGroup("", -99, -99, 1, 1)

	$option_current_block = 3
	$option_group_controls[3] = GUICtrlCreateGroup("Runtime && Speech", $option_block_x[3], $option_block_y[3], $option_block_width[3], $option_block_height[3])
	RegisterOptionLayout($option_group_controls[3])
	SetOptionPlainTip($option_group_controls[3], "Runtime controls, logging and speech options.")

		local $runtime_left = $option_block_x[3]+$inner_margin
		local $runtime_content_width = $option_block_width[3]-($inner_margin*2)
		local $runtime_label_width = 80
		local $runtime_row_height = 22
		local $runtime_action_gap = 6
		local $runtime_action_width = Int(($runtime_content_width-$runtime_action_gap)/2)
		local $runtime_right = $runtime_left+$runtime_action_width+$runtime_action_gap
		local $runtime_input_width = $runtime_content_width-$runtime_label_width

		$row_y = OptionRowY($option_block_y[3], $top_margin, 0, $runtime_row_height)
		local $butt_abort_hotkey = GUICtrlCreateButton("Abort HotKey", $runtime_left, $row_y-2, $runtime_action_width-5, 20)
		RegisterOptionLayout($butt_abort_hotkey)
		GUICtrlSetOnEvent($butt_abort_hotkey, "ChooseAbortHotKey")
		local $abort_tip = GetAbortHotKeyTip(KeyBindIniRead($ini_path, $my_name, "abort_hotkey", "^!#{Pause}"))
		GUICtrlSetTip($butt_abort_hotkey, $abort_tip)
		RegisterOptionTip($butt_abort_hotkey, "abort_hotkey", $abort_tip)
		CreateOptionInput("Max history (MiB)", "max_history_file", $RUN_HISTORY_DEFAULT_MIB, $runtime_right, $row_y, 89, 31, 5)

		$row_y = OptionRowY($option_block_y[3], $top_margin, 1, $runtime_row_height)
		CreateOptionInput("Log (MiB)", "max_log_size", 0, $runtime_left, $row_y, $runtime_label_width, 36, 8)
		CreateOptionCombo("Debug level", "debug_level", "off", "off" & Chr(30) & _
						"1" & Chr(30) & "2" & Chr(30) & "3" & Chr(30) & "4" & Chr(30) & "5" & Chr(30) & _
						"6" & Chr(30) & "7" & Chr(30) & "8" & Chr(30) & "9" & Chr(30) & "10", _
						$runtime_left+$runtime_content_width-70-52, $row_y, 70, 52)

		$row_y = OptionRowY($option_block_y[3], $top_margin, 2, $runtime_row_height)+4
		local $voice_test_width = 22
		local $voice_test_gap = 2
		local $voice_test_x = $runtime_left+$runtime_label_width+$runtime_input_width-$voice_test_width
		$combo_voice = CreateOptionCombo("Voice", "speech_default_voice", "", GetSpeechVoiceItems(), $runtime_left, $row_y, _
													$runtime_label_width, $runtime_input_width-$voice_test_gap-$voice_test_width)
		$butt_test_voice = GUICtrlCreateIcon("shell32.dll", $VOICE_TEST_ICON, $voice_test_x, $row_y-1, $voice_test_width, $voice_test_width)

		RegisterOptionLayout($butt_test_voice)
		GUICtrlSetOnEvent($butt_test_voice, "TestVoice")
		GUICtrlSetBkColor($butt_test_voice, 0xffffff)
		local $voice_tip = "Test this voice" & $MSG_LF & "Right-click for voice options" & $MSG_LF & $comment_info_tip
		GUICtrlSetTip($butt_test_voice, $voice_tip)
		RegisterOptionTip($butt_test_voice, "speech_default_voice", $voice_tip)
		CreateVoiceTestContextMenu($butt_test_voice)
		$butt_edit_voice_test = GUICtrlCreateButton("?", $voice_test_x, $row_y, $voice_test_width, $voice_test_width)

		RegisterOptionLayout($butt_edit_voice_test)
		GUICtrlSetOnEvent($butt_edit_voice_test, "TestVoice")
		local $voice_edit_tip = "Test this voice" & $MSG_LF & $comment_info_tip
		GUICtrlSetTip($butt_edit_voice_test, $voice_edit_tip)
		RegisterOptionTip($butt_edit_voice_test, "speech_default_voice", $voice_edit_tip)
		GUICtrlSetState($butt_edit_voice_test, $GUI_HIDE)
		CreateVoiceTestContextMenu($butt_edit_voice_test)
		ResetVoiceTest()

		$row_y = OptionRowY($option_block_y[3], $top_margin, 3, $runtime_row_height)+6
		CreateOptionNumber("Volume", "speech_default_volume", 50, 0, 100, $runtime_left, $row_y, $runtime_label_width, 44)
		local $rate_input_x = $runtime_right+54
		local $rate_label_width = 38
		CreateOptionInput("Rate", "speech_default_rate", 0, $rate_input_x-$rate_label_width, $row_y, $rate_label_width, 68, 3)

		$row_y = OptionRowY($option_block_y[3], $top_margin, 4, $runtime_row_height)+$IDLE_IGNORE_EXTRA_TOP
		local $idle_tip = GetOptionTip("idle_ignore") & $MSG_LF & $comment_info_tip
		local $idle_input_y = $row_y+$IDLE_IGNORE_INPUT_DOWN
		local $label_idle_ignore = GUICtrlCreateLabel("Idle Ignores:", $runtime_left, $idle_input_y+3, $runtime_label_width, 15, $SS_NOTIFY)
		GUICtrlSetPos($label_idle_ignore, $runtime_left, $idle_input_y+3, FitLabelWidth($label_idle_ignore, "Idle Ignores:", $runtime_label_width), 15)
		RegisterOptionLayout($label_idle_ignore)
		GUICtrlSetOnEvent($label_idle_ignore, "ToggleOptionPrevious")
		GUICtrlSetTip($label_idle_ignore, $idle_tip)
		RegisterOptionTip($label_idle_ignore, "idle_ignore", $idle_tip)

		local $idle_pick_x = $runtime_left+$runtime_content_width-$PICKER_BUTTON_WIDTH+$IDLE_IGNORE_PICK_OVERHANG
		$input_idle_ignore = GUICtrlCreateInput(KeyBindIniRead($ini_path, $my_name, "idle_ignore", ""), _
			$runtime_left+$runtime_label_width, $idle_input_y, $idle_pick_x-$IDLE_IGNORE_GAP-($runtime_left+$runtime_label_width), 18)
		RegisterOptionLayout($input_idle_ignore)
		GUICtrlSetTip($input_idle_ignore, $idle_tip)
		RegisterOptionControl($input_idle_ignore, "idle_ignore", $OPTION_VALUE)
		RegisterOptionTip($input_idle_ignore, "idle_ignore", $idle_tip)
		ArmOptionToggle($label_idle_ignore, $input_idle_ignore, "idle_ignore", $my_name)
		$butt_idle_ignore_pick = GUICtrlCreateButton("Pick", $idle_pick_x, $row_y-2+$IDLE_IGNORE_PICK_DOWN-1, $PICKER_BUTTON_WIDTH, 20)
		RegisterOptionLayout($butt_idle_ignore_pick)
		GUICtrlSetOnEvent($butt_idle_ignore_pick, "ChooseIdleIgnoreApp")
		GUICtrlSetTip($butt_idle_ignore_pick, $idle_tip)
		RegisterOptionTip($butt_idle_ignore_pick, "idle_ignore", $idle_tip)

		$row_y = OptionRowY($option_block_y[3], $top_margin, 5, $runtime_row_height)+$IDLE_IGNORE_EXTRA_TOP+$IDLE_IGNORE_PICK_DOWN
		$input_startup_task = CreateOptionTaskRow("Startup Task", "startup_task", "", $runtime_left, $row_y, $runtime_label_width, $runtime_input_width, "EditStartupTask")

		$row_y = OptionRowY($option_block_y[3], $top_margin, 6, $runtime_row_height)+$IDLE_IGNORE_EXTRA_TOP+$IDLE_IGNORE_PICK_DOWN
		$input_shutdown_task = CreateOptionTaskRow("Shutdown Task", "shutdown_task", "", $runtime_left, $row_y, $runtime_label_width, $runtime_input_width, "EditShutdownTask")


	GUICtrlCreateGroup("", -99, -99, 1, 1)

	$option_current_block = 5
	$option_group_controls[5] = GUICtrlCreateGroup("Import && Export", $option_block_x[5], $option_block_y[5], $option_block_width[5], $option_block_height[5])
	RegisterOptionLayout($option_group_controls[5])
	SetOptionPlainTip($option_group_controls[5], "Import settings from ini files, or export your own for backup and sharing.")

		local $io_left = $option_block_x[5]+$inner_margin
		local $io_button_gap = 10
		local $io_scripts_gap = 4
		local $io_first_gap = 2
		local $io_right = $io_left+$io_button_width+$io_button_gap
		local $io_row_height = 22

		$row_y = OptionRowY($option_block_y[5], $top_margin, 0, $io_row_height)
		local $butt_import_all = GUICtrlCreateButton("Import Anything", $io_left, $row_y-2, $io_button_width, 20)
		RegisterOptionLayout($butt_import_all)
		GUICtrlSetOnEvent($butt_import_all, "ImportTrayAnything")
		SetOptionPlainTip($butt_import_all, "Import everything from an ini file: HotKeys, triggers, schedules and Sentinels.")
		local $butt_export_all = GUICtrlCreateButton("Export Everything", $io_right, $row_y-2, $io_button_width, 20)
		RegisterOptionLayout($butt_export_all)
		GUICtrlSetOnEvent($butt_export_all, "ExportTrayEverything")
		SetOptionPlainTip($butt_export_all, "Export everything: HotKeys, triggers, schedules, Sentinels, plus a dated data backup.")

		$row_y = OptionRowY($option_block_y[5], $top_margin, 1, $io_row_height)+$io_first_gap
		local $butt_import_hotkeys = GUICtrlCreateButton("Import HotKeys", $io_left, $row_y-2, $io_button_width, 20)
		RegisterOptionLayout($butt_import_hotkeys)
		GUICtrlSetOnEvent($butt_import_hotkeys, "OptionsImportHotKeys")
		SetOptionPlainTip($butt_import_hotkeys, "Import HotKeys from an ini file.")
		local $butt_export_hotkeys = GUICtrlCreateButton("Export HotKeys", $io_right, $row_y-2, $io_button_width, 20)
		RegisterOptionLayout($butt_export_hotkeys)
		GUICtrlSetOnEvent($butt_export_hotkeys, "ExportTrayHotKeys")
		SetOptionPlainTip($butt_export_hotkeys, "Export HotKeys to an ini file. You choose which ones first.")

		$row_y = OptionRowY($option_block_y[5], $top_margin, 2, $io_row_height)+$io_first_gap
		local $butt_import_triggers = GUICtrlCreateButton("Import Triggers", $io_left, $row_y-2, $io_button_width, 20)
		RegisterOptionLayout($butt_import_triggers)
		GUICtrlSetOnEvent($butt_import_triggers, "OptionsImportTriggers")
		SetOptionPlainTip($butt_import_triggers, "Import triggers from an ini file.")
		local $butt_export_triggers = GUICtrlCreateButton("Export Triggers", $io_right, $row_y-2, $io_button_width, 20)
		RegisterOptionLayout($butt_export_triggers)
		GUICtrlSetOnEvent($butt_export_triggers, "ExportTrayTriggers")
		SetOptionPlainTip($butt_export_triggers, "Export triggers to an ini file. You choose which type first.")

		$row_y = OptionRowY($option_block_y[5], $top_margin, 3, $io_row_height)+$io_first_gap
		local $butt_import_schedules = GUICtrlCreateButton("Import Schedules", $io_left, $row_y-2, $io_button_width, 20)
		RegisterOptionLayout($butt_import_schedules)
		GUICtrlSetOnEvent($butt_import_schedules, "OptionsImportSchedules")
		SetOptionPlainTip($butt_import_schedules, "Import schedules from an ini file.")
		local $butt_export_schedules = GUICtrlCreateButton("Export Schedules", $io_right, $row_y-2, $io_button_width, 20)
		RegisterOptionLayout($butt_export_schedules)
		GUICtrlSetOnEvent($butt_export_schedules, "ExportAllSchedules")
		SetOptionPlainTip($butt_export_schedules, "Export all schedules to an ini file.")

		$row_y = OptionRowY($option_block_y[5], $top_margin, 4, $io_row_height)+$io_first_gap
		local $butt_import_sentinels = GUICtrlCreateButton("Import Sentinels", $io_left, $row_y-2, $io_button_width, 20)
		RegisterOptionLayout($butt_import_sentinels)
		GUICtrlSetOnEvent($butt_import_sentinels, "OptionsImportSentinels")
		SetOptionPlainTip($butt_import_sentinels, "Import Sentinels from an ini file.")
		local $butt_export_sentinels = GUICtrlCreateButton("Export Sentinels", $io_right, $row_y-2, $io_button_width, 20)
		RegisterOptionLayout($butt_export_sentinels)
		GUICtrlSetOnEvent($butt_export_sentinels, "ExportSentinels")
		SetOptionPlainTip($butt_export_sentinels, "Export your Sentinels to an ini file.")

		$row_y = OptionRowY($option_block_y[5], $top_margin, 5, $io_row_height)+$io_first_gap+($io_scripts_gap-$io_first_gap)
		local $butt_import_scripts = GUICtrlCreateButton("Import Scripts", $io_left, $row_y-2, $io_button_width, 20)
		RegisterOptionLayout($butt_import_scripts)
		GUICtrlSetOnEvent($butt_import_scripts, "ImportTrayScripts")
		SetOptionPlainTip($butt_import_scripts, "Import .kc script files into your scripts folder.")
		local $butt_export_scripts = GUICtrlCreateButton("Export Scripts", $io_right, $row_y-2, $io_button_width, 20)
		RegisterOptionLayout($butt_export_scripts)
		GUICtrlSetOnEvent($butt_export_scripts, "ExportTrayScripts")
		SetOptionPlainTip($butt_export_scripts, "Export .kc script files out of your scripts folder.")


	GUICtrlCreateGroup("", -99, -99, 1, 1)

	$option_current_block = 6
	$option_group_controls[6] = GUICtrlCreateGroup("Recorder Options", $option_block_x[6], $option_block_y[6], $option_block_width[6], $option_block_height[6])
	RegisterOptionLayout($option_group_controls[6])
	SetOptionPlainTip($option_group_controls[6], "How the script recorder captures your actions. Changes save immediately.")

		local $rec_left = $option_block_x[6]+$inner_margin
		local $rec_right = $rec_left+$rec_field_width+$field_gap
		local $rec_row_height = 22
		local $rec_combo_label = 60

		$row_y = OptionRowY($option_block_y[6], $top_margin, 0, $rec_row_height)
		local $butt_record_hotkey = GUICtrlCreateButton("Recorder HotKey", $rec_left, $row_y-2, $rec_field_width, 20)
		RegisterOptionLayout($butt_record_hotkey)
		GUICtrlSetOnEvent($butt_record_hotkey, "ChooseRecordHotKey")
		local $record_tip = GetRecordHotKeyTip(KeyBindIniRead($ini_path, $my_name, "record_hotkey", "^!#{F9}"))
		GUICtrlSetTip($butt_record_hotkey, $record_tip)
		RegisterOptionTip($butt_record_hotkey, "record_hotkey", $record_tip)
		CreateOptionCombo("Coords", "record_coords", "absolute", "absolute" & Chr(30) & "window", $rec_right+4, $row_y, $rec_combo_label-4, $rec_field_width-$rec_combo_label)

		$row_y = OptionRowY($option_block_y[6], $top_margin, 1, $rec_row_height)
		CreateOptionNumber("Settle (ms)", "record_settle_ms", 350, 0, 10000, $rec_left, $row_y, $rec_label_width, $rec_input_width)
		CreateOptionNumber("Jitter (px)", "record_jitter_px", 6, 0, 500, $rec_right+4, $row_y, $rec_label_width-4, $rec_input_width)

		$row_y = OptionRowY($option_block_y[6], $top_margin, 2, $rec_row_height)
		CreateOptionNumber("Min pause (ms)", "record_min_pause_ms", 750, 0, 120000, $rec_left, $row_y, $rec_label_width, $rec_input_width)
		CreateOptionNumber("Drag (px)", "record_drag_px", 8, 0, 500, $rec_right+4, $row_y, $rec_label_width-4, $rec_input_width)

		$row_y = OptionRowY($option_block_y[6], $top_margin, 3, $rec_row_height)
		CreateOptionNumber("Click time (ms)", "record_click_ms", 450, 0, 10000, $rec_left, $row_y, $rec_label_width, $rec_input_width)
		CreateOptionNumber("Max events", "record_max_events", 5000, 100, 100000, $rec_right+4, $row_y, $rec_label_width-4, $rec_input_width)

		$row_y = OptionRowY($option_block_y[6], $top_margin, 4, $rec_row_height)
		CreateOptionNumber("Stop lag (ms)", "record_stoplag_ms", 800, 0, 10000, $rec_left, $row_y, $rec_label_width, $rec_input_width)
		CreateOptionCombo("Hotkeys", "record_hotkeys", "embed", "embed" & Chr(30) & "raw", $rec_right+4, $row_y, $rec_combo_label-4, $rec_field_width-$rec_combo_label)

		$row_y = OptionRowY($option_block_y[6], $top_margin, 5, $rec_row_height)+4
		CreateOptionCheck("Skip passwords", "record_skip_passwords", $ON, $rec_left, $row_y, $rec_field_width)
		CreateOptionCheck("Edit after recording", "recorder_edit", $ON, $rec_right+4, $row_y, $rec_field_width-4)


	GUICtrlCreateGroup("", -99, -99, 1, 1)

	$option_current_block = 7
	$option_group_controls[7] = GUICtrlCreateGroup("Colors", $option_block_x[7], $option_block_y[7], $option_block_width[7], $option_block_height[7])
	RegisterOptionLayout($option_group_controls[7])
	SetOptionPlainTip($option_group_controls[7], "HotKey, trigger and CountDown colors, and mini CountDown transparency. Changes save immediately.")

		local $color_left = $option_block_x[7]+$inner_margin
		local $color_labels[8] = ["HotKeys:", "Always Trigger:", "Exact Match:", "Always + Exact:", "Disabled:", "CountDown Text:", "Warning Color:", "Timer background:"]

		for $i = 0 to UBound($color_wells)-1
			local $color_row = $i
			if $i = 6 then $color_row = 5 ; warning follows Disabled
			if $i = 5 then $color_row = 6 ; countdown follows the color rows
			if $i = 7 then $color_row = 7 ; mini background follows countdown text
			$row_y = OptionRowY($option_block_y[7], $top_margin, $color_row, $color_row_height)
			if $color_row >= 5 then $row_y += $color_section_gap
			if $color_row >= 6 then $row_y += $color_section_gap
			local $label_color = GUICtrlCreateLabel($color_labels[$i], $color_left, $row_y+3, $color_label_width, 15, $SS_NOTIFY)
			RegisterOptionLayout($label_color)
			GUICtrlSetOnEvent($label_color, "ToggleColorPrevious")
			$color_revert_labels[$i] = $label_color
			local $label_tip = $color_labels[$i] & " list color." & $MSG_LF & "Click to switch back to the previous value." & $MSG_LF & $comment_info_tip
			if $i = 5 then $label_tip = "Normal CountDown digit color; completion alternates warning-colored digits and a warning-colored background." & $MSG_LF & "Click to switch back to the previous value." & $MSG_LF & $comment_info_tip
			if $i = 6 then $label_tip = "Warning color for invalid inputs, duplicate entries, paused groups, capture outlines, low disk space and CountDown completion." & $MSG_LF & "Click to switch back to the previous value." & $MSG_LF & $comment_info_tip
			if $i = 7 then $label_tip = "Mini CountDown background color. Completion alternates warning-colored digits on this color and normal digits on the warning background." & $MSG_LF & "Click to switch back to the previous value." & $MSG_LF & $comment_info_tip
			GUICtrlSetTip($label_color, $label_tip)
			RegisterOptionTip($label_color, $color_keys[$i], $label_tip)
			$color_wells[$i] = GUICtrlCreateLabel("", $color_left+$color_label_width+$field_gap, $row_y-2, $color_well_width, 20, BitOr($SS_SUNKEN, $SS_NOTIFY))
			RegisterOptionLayout($color_wells[$i])
			GUICtrlSetOnEvent($color_wells[$i], "ChooseTriggerColor")
			local $well_tip = $color_labels[$i] & " Click to choose." & $MSG_LF & $comment_info_tip
			GUICtrlSetTip($color_wells[$i], $well_tip)
			RegisterOptionTip($color_wells[$i], $color_keys[$i], $well_tip)
		next

		$row_y = OptionRowY($option_block_y[7], $top_margin, 8, $color_row_height)+($color_section_gap*3)
		$countdown_transparency_controls = CreateOptionNumber("CountDown Trasparency", "countdown_transparency", $COUNTDOWN_TRANSPARENCY_DEFAULT, 0, $COUNTDOWN_TRANSPARENCY_MAX, _
			$color_left, $row_y-2, $color_label_width+$field_gap+$color_well_width-40, 40)
		RefreshColorButtons()


	$option_current_block = 8
	$option_group_controls[8] = GUICtrlCreateGroup("Web", $option_block_x[8], $option_block_y[8], $option_block_width[8], $option_block_height[8])
	RegisterOptionLayout($option_group_controls[8])
	SetOptionPlainTip($option_group_controls[8], "Define-word lookup: the page address and the markers KeyBind cuts the definition between.")

		local $web_left = $option_block_x[8]+$inner_margin
		local $web_label_width = 116
		local $web_define_label_width = 92
		local $web_input_width = $option_block_width[8]-($inner_margin*2)-$web_define_label_width-$PATH_PICK_WIDTH-$PATH_PICK_GAP
		local $web_search_input_width = $option_block_width[8]-($inner_margin*2)-$web_label_width
		local $web_button_x = $web_left+$web_define_label_width+$web_input_width+$PATH_PICK_GAP

		$row_y = OptionRowY($option_block_y[8], $top_margin, 0, 23)
		$input_web_search_url = CreateOptionInput("WebSearchSelected()", "web_search_url", $WEB_SEARCH_URL_DEFAULT, _
														$web_left, $row_y, $web_label_width, $web_search_input_width, $OPTION_INPUT_LIMIT)
		if not DefineUrlValid(GUICtrlRead($input_web_search_url)) then GUICtrlSetBkColor($input_web_search_url, $warning_color)

		$row_y = OptionRowY($option_block_y[8], $top_margin, 1, 23)
		$input_define_url = CreateOptionInput("DefineSelected()", "speak_task_define_url", $DEFINE_URL_DEFAULT, _
														$web_left, $row_y, $web_define_label_width, $web_input_width, $OPTION_INPUT_LIMIT)
		if not DefineUrlValid(GUICtrlRead($input_define_url)) then GUICtrlSetBkColor($input_define_url, $warning_color)
		$butt_define_fetch = GUICtrlCreateButton("", $web_button_x, $row_y-1, $PATH_PICK_WIDTH, 20, BitOr($BS_ICON, $buttonstyle))
		RegisterOptionLayout($butt_define_fetch)
		GUICtrlSetOnEvent($butt_define_fetch, "FetchDefineSample")
		local $fetch_tip = GetOptionTip("speak_task_define_url") & $MSG_LF & $comment_info_tip
		GUICtrlSetTip($butt_define_fetch, $fetch_tip)
		RegisterOptionTip($butt_define_fetch, "speak_task_define_url", $fetch_tip)
		if @Compiled then
			GUICtrlSetImage($butt_define_fetch, $icon_web, $icon_web_index, 0)
		else
			GUICtrlSetImage($butt_define_fetch, @ScriptDir & "\Resources\Web.ico", 0, 0)
		endif

		$row_y = OptionRowY($option_block_y[8], $top_margin, 2, 23)
		local $web_marker_gap = 8
		local $web_edge_width = 40
		local $web_marker_width = $option_block_width[8]-($inner_margin*2)-$web_marker_gap-($web_edge_width*2)
		local $web_start_width = Int($web_marker_width*2/3)
		local $web_end_width = $web_marker_width-$web_start_width
		local $start_tip = GetOptionTip("speak_task_define_start") & $MSG_LF & $comment_info_tip
		local $label_define_start = GUICtrlCreateLabel("Start:", $web_left, $row_y+3, $web_edge_width, 15, $SS_NOTIFY)
		RegisterOptionLayout($label_define_start)
		GUICtrlSetOnEvent($label_define_start, "ToggleOptionPrevious")
		GUICtrlSetTip($label_define_start, $start_tip)
		RegisterOptionTip($label_define_start, "speak_task_define_start", $start_tip)
		$input_define_start = GUICtrlCreateInput(KeyBindIniRead($ini_path, $my_name, "speak_task_define_start", ""), $web_left+$web_edge_width, $row_y, $web_start_width, 18)
		RegisterOptionLayout($input_define_start)
		GUICtrlSetLimit($input_define_start, $OPTION_INPUT_LIMIT)
		GUICtrlSetTip($input_define_start, $start_tip)
		RegisterOptionTip($input_define_start, "speak_task_define_start", $start_tip)
		RegisterOptionControl($input_define_start, "speak_task_define_start", $OPTION_VALUE)
		ArmOptionToggle($label_define_start, $input_define_start, "speak_task_define_start", $my_name)
		local $web_right = $web_left+$web_edge_width+$web_start_width+$web_marker_gap
		local $end_tip = GetOptionTip("speak_task_define_end") & $MSG_LF & $comment_info_tip
		local $label_define_end = GUICtrlCreateLabel("End:", $web_right, $row_y+3, $web_edge_width, 15, $SS_NOTIFY)
		RegisterOptionLayout($label_define_end)
		GUICtrlSetOnEvent($label_define_end, "ToggleOptionPrevious")
		GUICtrlSetTip($label_define_end, $end_tip)
		RegisterOptionTip($label_define_end, "speak_task_define_end", $end_tip)
		$input_define_end = GUICtrlCreateInput(KeyBindIniRead($ini_path, $my_name, "speak_task_define_end", ""), $web_right+$web_edge_width, $row_y, $web_end_width, 18)
		RegisterOptionLayout($input_define_end)
		GUICtrlSetLimit($input_define_end, $OPTION_INPUT_LIMIT)
		GUICtrlSetTip($input_define_end, $end_tip)
		RegisterOptionTip($input_define_end, "speak_task_define_end", $end_tip)
		RegisterOptionControl($input_define_end, "speak_task_define_end", $OPTION_VALUE)
		ArmOptionToggle($label_define_end, $input_define_end, "speak_task_define_end", $my_name)


	$option_current_block = 9
	$option_group_controls[9] = GUICtrlCreateGroup("Mail settings", $option_block_x[9], $option_block_y[9], $option_block_width[9], $option_block_height[9])
	RegisterOptionLayout($option_group_controls[9])
	SetOptionPlainTip($option_group_controls[9], "Mail server settings used by SendMail().")

		local $mail_left = $option_block_x[9]+$inner_margin
		local $mail_label_width = 82
		local $mail_input_width = $option_block_width[9]-($inner_margin*2)-$mail_label_width

		$row_y = OptionRowY($option_block_y[9], $top_margin, 0, 23)
		$input_mail_server = CreateMailOptionInput("Server", "smtp_server", "", $mail_left, $row_y, $mail_label_width, $mail_input_width, true)

		$row_y = OptionRowY($option_block_y[9], $top_margin, 1, 23)
		local $mail_port_tip = GetOptionTip("mail_port") & $MSG_LF & $comment_info_tip
		local $label_mail_port = GUICtrlCreateLabel("Port:", $mail_left, $row_y+3, $mail_label_width, 15, $SS_NOTIFY)
		RegisterOptionLayout($label_mail_port)
		GUICtrlSetOnEvent($label_mail_port, "ToggleOptionPrevious")
		GUICtrlSetTip($label_mail_port, $mail_port_tip)
		RegisterOptionTip($label_mail_port, "mail_port", $mail_port_tip)
		$input_mail_port = GUICtrlCreateInput(KeyBindIniRead($ini_path, "mail", "mail_port", 25), $mail_left+$mail_label_width, $row_y, 56, 18, $ES_NUMBER)
		RegisterOptionLayout($input_mail_port)
		GUICtrlSetTip($input_mail_port, $mail_port_tip)
		RegisterOptionTip($input_mail_port, "mail_port", $mail_port_tip)
		RegisterOptionControl($input_mail_port, "mail_port", $OPTION_VALUE)
		local $spin_mail_port = GUICtrlCreateUpdown($input_mail_port)
		RegisterOptionLayout($spin_mail_port)
		GUICtrlSetLimit($spin_mail_port, 65535, 1)
		GUICtrlSetTip($spin_mail_port, $mail_port_tip)
		RegisterOptionTip($spin_mail_port, "mail_port", $mail_port_tip)
		RegisterOptionControl($spin_mail_port, "mail_port", $OPTION_VALUE)
		ArmOptionToggle($label_mail_port, $input_mail_port, "mail_port", "mail")
		local $ssl_tip = GetOptionTip("mail_ssl") & $MSG_LF & $comment_info_tip
		$check_mail_ssl = GUICtrlCreateCheckbox("Use SSL", $mail_left+$mail_label_width+66, $row_y+3, $mail_input_width-70, 15)
		RegisterOptionLayout($check_mail_ssl)
		GUICtrlSetState($check_mail_ssl, IniReadCheckBoxValue($ini_path, "mail", "mail_ssl", $OFF))
		GUICtrlSetOnEvent($check_mail_ssl, "SaveOptionControl")
		GUICtrlSetTip($check_mail_ssl, $ssl_tip)
		RegisterOptionControl($check_mail_ssl, "mail_ssl", $OPTION_CHECKBOX)
		RegisterOptionTip($check_mail_ssl, "mail_ssl", $ssl_tip)

		$row_y = OptionRowY($option_block_y[9], $top_margin, 2, 23)
		$input_mail_user = CreateMailOptionInput("User", "mail_user", "", $mail_left, $row_y, $mail_label_width, $mail_input_width, true)

		$row_y = OptionRowY($option_block_y[9], $top_margin, 3, 23)
		$input_mail_pass = CreateMailOptionInput("Password", "mail_pass", "", $mail_left, $row_y, $mail_label_width, $mail_input_width, true, true)

		$row_y = OptionRowY($option_block_y[9], $top_margin, 4, 23)
		$input_mail_from_name = CreateMailOptionInput("From name", "from_name", "KeyBind", $mail_left, $row_y, $mail_label_width, $mail_input_width, true)

		$row_y = OptionRowY($option_block_y[9], $top_margin, 5, 23)
		$input_mail_from_addr = CreateMailOptionInput("From address", "from_address", "", $mail_left, $row_y, $mail_label_width, $mail_input_width, true)

		$row_y = OptionRowY($option_block_y[9], $top_margin, 6, 23)
		$input_mail_to_addr = CreateMailOptionInput("To address", "to_address", "", $mail_left, $row_y, $mail_label_width, $mail_input_width, true)

		$row_y = OptionRowY($option_block_y[9], $top_margin, 7, 23)
		local $mail_priority_width = 70
		local $mail_priority_items = "Highest" & Chr(30) & "High" & Chr(30) & "Normal" & Chr(30) & "Low" & Chr(30) & "Lowest"
		$input_mail_priority = CreateOptionCombo("Priority", "mail_priority", "Normal", $mail_priority_items, _
			$mail_left, $row_y, $mail_label_width, $mail_priority_width, "mail")
		local $butt_mail_test = GUICtrlCreateButton("Test", $mail_left+$mail_label_width+$mail_input_width-$PICKER_BUTTON_WIDTH, $row_y+1, $PICKER_BUTTON_WIDTH, 20, $buttonstyle)
		RegisterOptionLayout($butt_mail_test)
		GUICtrlSetOnEvent($butt_mail_test, "TestMailSettings")
		GUICtrlSetTip($butt_mail_test, "Send a test mail with these settings.")


	GUICtrlCreateGroup("", -99, -99, 1, 1)

	$option_current_block = 10
	$option_group_controls[10] = GUICtrlCreateGroup("Sounds and Alerts", $option_block_x[10], $option_block_y[10], $option_block_width[10], $option_block_height[10])
	RegisterOptionLayout($option_group_controls[10])
	SetOptionPlainTip($option_group_controls[10], "Notification beep parameters, the countdown completion sound/task and ListView update alerts.")

		local $sound_left = $option_block_x[10]+$inner_margin
		local $sound_label_width = 112
		local $sound_label_gap = 4
		local $sound_button_gap = 6
		local $sound_input_x = $sound_left+$sound_label_width+$sound_label_gap
		local $sound_input_width = $option_block_width[10]-($inner_margin*2)-$sound_label_width-$sound_label_gap-$sound_button_gap-$PICKER_BUTTON_WIDTH
		local $sound_button_x = $sound_input_x+$sound_input_width+$sound_button_gap

		$row_y = OptionRowY($option_block_y[10], $top_margin, 0, 23)
		CreateOptionCheck("KeyBind sounds", "keybind_sounds", $ON, $sound_left, $row_y, 106)
		$keybind_volume_controls = CreateOptionNumber("Volume", "keybind_volume", 50, 0, 100, $sound_left+$option_block_width[10]-($inner_margin*2)-52-36, $row_y-2, 52, 36)

		local $sound_row = 1
		$row_y = OptionRowY($option_block_y[10], $top_margin, $sound_row, 23)
		local $label_countdown = GUICtrlCreateLabel("CountDown:", $sound_left, $row_y, $sound_label_width, 15)
		RegisterOptionLayout($label_countdown)
		local $beep_count = 0
		local $sound_test_x = $sound_button_x-$sound_button_gap-$SOUND_TEST_WIDTH+4
		local $beep_field_width = $sound_test_x-$sound_left
		local $beep_label_width = 0
		for $sound_index = 1 to $notification_sounds[0][$NOTIFICATION_KEY]
			if StringLeft($notification_sounds[$sound_index][$NOTIFICATION_KEY], 5) = "hiit_" then continueloop
			if $notification_sounds[$sound_index][$NOTIFICATION_KIND] <> $NOTIFICATION_BEEP_PARAMS then continueloop
			local $caption_width = FitLabelWidth($label_countdown, $notification_sounds[$sound_index][$NOTIFICATION_LABEL], $sound_label_width)
			if $caption_width > $beep_label_width then $beep_label_width = $caption_width
		next
		for $sound_index = 1 to $notification_sounds[0][$NOTIFICATION_KEY]
			if StringLeft($notification_sounds[$sound_index][$NOTIFICATION_KEY], 5) = "hiit_" then continueloop
			if $notification_sounds[$sound_index][$NOTIFICATION_KIND] <> $NOTIFICATION_BEEP_PARAMS then continueloop
			$row_y = OptionRowY($option_block_y[10], $top_margin, $sound_row+1+$beep_count, 23)-$COUNTDOWN_CONTENT_UP
			CreateNotificationBeepRow($sound_index, $sound_left, $row_y, $beep_label_width, $beep_field_width, $sound_test_x, $sound_button_x, $buttonstyle)
			$beep_count += 1
		next
		$sound_row += 1+$beep_count
		RefreshOptionWarningColors()
		SetNotificationSoundState()

		$row_y = OptionRowY($option_block_y[10], $top_margin, $sound_row, 23)-$COUNTDOWN_CONTENT_UP
		local $sound_tip = GetOptionTip("countdown_complete") & $MSG_LF & $comment_info_tip
		local $completion_label = "Complete"
		local $label_sound = GUICtrlCreateLabel($completion_label, $sound_left, $row_y+3, $sound_label_width, 15, $SS_NOTIFY)
		$sound_label_width = FitLabelWidth($label_sound, $completion_label, $sound_label_width)
		GUICtrlSetPos($label_sound, $sound_left, $row_y+3, $sound_label_width, 15)
		RegisterOptionLayout($label_sound)
		GUICtrlSetOnEvent($label_sound, "ToggleOptionPrevious")
		GUICtrlSetTip($label_sound, $sound_tip)
		RegisterOptionTip($label_sound, "countdown_complete", $sound_tip)
		$sound_input_x = $sound_left+$sound_label_width+$sound_label_gap
		$sound_input_width = $option_block_width[10]-($inner_margin*2)-$sound_label_width-$sound_label_gap-$sound_button_gap-$PICKER_BUTTON_WIDTH
		$sound_button_x = $sound_input_x+$sound_input_width+$sound_button_gap
		$input_sound = GUICtrlCreateInput(KeyBindIniRead($ini_path, $SOUNDS_SECTION, "countdown_complete", ""), _
			$sound_input_x, $row_y, $sound_input_width, 18)
		RegisterOptionLayout($input_sound)
		GUICtrlSetLimit($input_sound, $OPTION_INPUT_LIMIT)
		GUICtrlSetTip($input_sound, $sound_tip)
		RegisterOptionControl($input_sound, "countdown_complete", $OPTION_VALUE)
		RegisterOptionTip($input_sound, "countdown_complete", $sound_tip)
		ArmOptionToggle($label_sound, $input_sound, "countdown_complete", $SOUNDS_SECTION)
		local $butt_sound_task = GUICtrlCreateButton("Task", $sound_button_x, $row_y-1, $PICKER_BUTTON_WIDTH, 20, $buttonstyle)
		RegisterOptionLayout($butt_sound_task)
		GUICtrlSetOnEvent($butt_sound_task, "EditCountdownTask")
		GUICtrlSetTip($butt_sound_task, $sound_tip)
		RegisterOptionTip($butt_sound_task, "countdown_complete", $sound_tip)

		$row_y = OptionRowY($option_block_y[10], $top_margin, $sound_row+1, 23)+$LIST_VIEW_ALERT_TOP_GAP-$COUNTDOWN_CONTENT_UP
		local $label_listview = GUICtrlCreateLabel("ListView:", $sound_left, $row_y, 50, 15)
		RegisterOptionLayout($label_listview)
		$row_y = OptionRowY($option_block_y[10], $top_margin, $sound_row+2, 23)-$COUNTDOWN_CONTENT_UP
		$check_listview_notify = CreateOptionCheck("Notifications", "listview_notify", $OFF, $sound_left, $row_y, 160)

		local $notify_position = ControlGetPos($GUI_configeditor, "", $check_listview_notify)
		local $alert_top = $notify_position[1]+$notify_position[3]-14
		local $alert_left = $notify_position[0]+$notify_position[2]+$sound_label_gap
		local $alert_width = $sound_left+$option_block_width[10]-($inner_margin*2)-$alert_left
		local $alert_tip = GetOptionTip("listview_notify_type")
		local $label_alert = GUICtrlCreateLabel($LIST_VIEW_ALERT_LABEL, $alert_left, $alert_top, $alert_width, 15, $SS_NOTIFY)
		local $alert_label_width = FitLabelWidth($label_alert, $LIST_VIEW_ALERT_LABEL, $alert_width)
		GUICtrlSetPos($label_alert, $alert_left, $alert_top, $alert_label_width, 15)
		RegisterOptionLayout($label_alert)
		GUICtrlSetOnEvent($label_alert, "CycleListViewAlertType")
		GUICtrlSetTip($label_alert, $alert_tip)
		RegisterOptionTip($label_alert, "listview_notify_type", $alert_tip)
		$label_listview_alert_type = GUICtrlCreateLabel($LIST_VIEW_NOTIFY_TYPES[$listview_notify_type], $alert_left+$alert_label_width, $alert_top, _
				$alert_width-$alert_label_width, 15, $SS_NOTIFY)
		GUICtrlSetFont($label_listview_alert_type, default, $FW_BOLD)
		GUICtrlSetColor($label_listview_alert_type, $COLOR_DIMGRAY)
		RegisterOptionLayout($label_listview_alert_type)
		RegisterOptionControl($label_listview_alert_type, "listview_notify_type", $OPTION_VALUE)
		GUICtrlSetOnEvent($label_listview_alert_type, "CycleListViewAlertType")
		GUICtrlSetTip($label_listview_alert_type, $alert_tip)
		RegisterOptionTip($label_listview_alert_type, "listview_notify_type", $alert_tip)

		$row_y = OptionRowY($option_block_y[10], $top_margin, $sound_row+3, 23)-$COUNTDOWN_CONTENT_UP
		CreateOptionNumber("On", "listview_notify_ontime", $LIST_VIEW_NOTIFY_ON_DEFAULT, 1, $LIST_VIEW_NOTIFY_PREF_MAX, $sound_left, $row_y, 24, 44)
		CreateOptionNumber("Off", "listview_notify_offtime", $LIST_VIEW_NOTIFY_OFF_DEFAULT, 0, $LIST_VIEW_NOTIFY_PREF_MAX, $sound_left+85, $row_y, 26, 44)
		CreateOptionNumber("Repeat", "listview_notify_repeat", $LIST_VIEW_NOTIFY_REPEAT_DEFAULT, 1, $LIST_VIEW_NOTIFY_PREF_MAX, $sound_left+170, $row_y, 46, 36)
		SetListViewNotifyState()


	GUICtrlCreateGroup("", -99, -99, 1, 1)

	$option_current_block = 11
	$option_group_controls[11] = GUICtrlCreateGroup("Server", $option_block_x[11], $option_block_y[11], $option_block_width[11], $option_block_height[11])
	RegisterOptionLayout($option_group_controls[11])
	SetOptionPlainTip($option_group_controls[11], "Enable the KeyBind server, then set keep-alive, port, security token, launch behaviour, Origin checking and debug level. Open reports from the tray KeyBind Server submenu. Manage authorized apps with App access.")

		local $report_left = $option_block_x[11]+$inner_margin
		local $report_content_width = $option_block_width[11]-($inner_margin*2)
		local $report_input_width = $report_content_width-64
		$row_y = OptionRowY($option_block_y[11], $top_margin, 0, 22)
		CreateOptionCheck("Enabled", "server_enabled", $ON, $report_left, $row_y, $report_content_width)
		$row_y = OptionRowY($option_block_y[11], $top_margin+2, 1, 22)
		CreateOptionCheck("Always on", "server_always_on", $OFF, $report_left, $row_y, $report_content_width)
		$row_y = OptionRowY($option_block_y[11], $top_margin+2, 2, 22)
		CreateOptionCombo("Keep-alive", "server_keep_alive", $SERVER_DEFAULT_MINUTES & "m", _
			StringReplace($SERVER_KEEP_ALIVE_CHOICES, "|", Chr(30)), $report_left, $row_y, 64, $report_input_width)
		$row_y = OptionRowY($option_block_y[11], $top_margin+4, 3, 22)
		CreateOptionNumber("Port", "server_port", $SERVER_DEFAULT_PORT, 1, $SERVER_MAX_PORT, _
			$report_left, $row_y, 64, $report_input_width)
		$row_y = OptionRowY($option_block_y[11], $top_margin+4, 4, 22)
		CreateOptionCombo("Debug level", "server_debug_level", "off", "off" & Chr(30) & "1" & Chr(30) & "2" & Chr(30) & "3" & Chr(30) & "4" & Chr(30) & "5" & Chr(30) & _
			"6" & Chr(30) & "7" & Chr(30) & "8" & Chr(30) & "9" & Chr(30) & "10", $report_left, $row_y, 64, $report_input_width)
		$row_y = OptionRowY($option_block_y[11], $top_margin+4, 5, 22)+6
		local $butt_app_access = GUICtrlCreateButton("App Access", $report_left, $row_y, 84, 20)
		RegisterOptionLayout($butt_app_access)
		GUICtrlSetOnEvent($butt_app_access, "ServerAppAccessDialog")
		GUICtrlSetTip($butt_app_access, "View authorized apps and revoke app access. Saved tokens persist across launches; session tokens last until KeyBind exits.")
		$row_y = OptionRowY($option_block_y[11], $top_margin+4, 6, 22)+12
		CreateOptionCheck("Security token", "server_uses_tokens", $ON, $report_left+10, $row_y, $report_content_width)
		$row_y = OptionRowY($option_block_y[11], $top_margin+4, 7, 22)+12
		CreateOptionCheck("Origin checking", "server_secure", $ON, $report_left+10, $row_y, $report_content_width)
		SetServerOptionState()
		SetDebugLogState()

	GUICtrlCreateGroup("", -99, -99, 1, 1)

	$option_current_block = 12
	$option_group_controls[12] = GUICtrlCreateGroup("HIIT", $option_block_x[12], $option_block_y[12], $option_block_width[12], $option_block_height[12])
	RegisterOptionLayout($option_group_controls[12])
	local $hiit_left = $option_block_x[12]+$inner_margin
	local $hiit_width = $option_block_width[12]-($inner_margin*2)
	$row_y = OptionRowY($option_block_y[12], $top_margin, 0, 23)
	CreateOptionNumber("Total time", "hiit_default_total_time", 4, 1, $HIIT_TOTAL_MINUTES_MAX, $hiit_left, $row_y, 62, 50)
	CreateOptionNumber("Work", "hiit_default_work_time", 40, 1, $HIIT_PERIOD_SECONDS_MAX, $hiit_left+150, $row_y, 32, 50)
	$row_y = OptionRowY($option_block_y[12], $top_margin, 1, 23)
	CreateOptionNumber("Get ready", "hiit_default_get_ready_time", 10, 0, $HIIT_GET_READY_SECONDS_MAX, $hiit_left, $row_y, 62, 50)
	CreateOptionNumber("Rest", "hiit_default_rest_time", 20, 1, $HIIT_REST_SECONDS_MAX, $hiit_left+150, $row_y, 32, 50)
	local $hiit_row = 2
	local $hiit_editor_width = $PICKER_BUTTON_WIDTH
	local $hiit_editor_captions[3] = ["Speech", "Beep", "Task"]
	for $hiit_editor_caption in $hiit_editor_captions
		local $hiit_caption_width = FitLabelWidth($option_group_controls[12], $hiit_editor_caption, $PICKER_BUTTON_WIDTH*2, $NOTIFICATION_EDITOR_BUTTON_PADDING)
		if $hiit_caption_width > $hiit_editor_width then $hiit_editor_width = $hiit_caption_width
	next
	local $hiit_button_x = $hiit_left+$hiit_width-$hiit_editor_width
	local $hiit_test_x = $hiit_button_x-$SOUND_TEST_WIDTH-2
	local $hiit_input_right = $hiit_test_x-4
	for $hiit_sound = 1 to $notification_sounds[0][$NOTIFICATION_KEY]
		if StringLeft($notification_sounds[$hiit_sound][$NOTIFICATION_KEY], 5) <> "hiit_" then continueloop
		$row_y = OptionRowY($option_block_y[12], $top_margin, $hiit_row, 23)
		CreateNotificationBeepRow($hiit_sound, $hiit_left, $row_y, 88, $hiit_input_right-$hiit_left, $hiit_test_x, $hiit_button_x, $buttonstyle, $hiit_editor_width)
		$hiit_row += 1
	next
	$row_y = OptionRowY($option_block_y[12], $top_margin, $hiit_row, 23)
	CreateOptionInput("Complete", "hiit_default_task", "", $hiit_left, $row_y, 88, $hiit_input_right-$hiit_left-88, $OPTION_INPUT_LIMIT, true, "", default, 0)
	local $hiit_task_button = GUICtrlCreateButton("Task", $hiit_button_x, $row_y-1, $hiit_editor_width, 20, $buttonstyle)
	RegisterOptionLayout($hiit_task_button)
	RegisterOptionTip($hiit_task_button, "hiit_default_task", GetOptionTip("hiit_default_task"))
	GUICtrlSetOnEvent($hiit_task_button, "EditCountdownTask")
	$row_y = OptionRowY($option_block_y[12], $top_margin, $hiit_row+1, 23)
	CreateOptionCheck("Final 5s pips", "hiit_default_finish_pips", $ON, $hiit_left, $row_y, 112)
	CreateOptionCheck("Work pips", "hiit_default_pips", $OFF, $hiit_left+120, $row_y, 126)
	GUICtrlCreateGroup("", -99, -99, 1, 1)

	$option_current_block = 0

	; Version readout, pinned to the top-right of the tab, just inside the frame
	; edge. Deliberately outside RegisterOptionLayout(): as the layout engine
	; would drag it back into a group on every resize and scroll.
	$label_version = GUICtrlCreateLabel("v" & $VERSION, $editor_width-5-90, $OPTION_CONTENT_TOP-9, 90, 14, BitOr($SS_RIGHT, $SS_NOTIFY))
	GUICtrlSetResizing($label_version, $FIXED_TOP_RIGHT)
	GUICtrlSetFont(-1, 8, 400, 0, $font_mono, 5)
	GUICtrlSetColor(-1, $COLOR_SILVER)
	GUICtrlSetTip(-1, "Show the About box.")
	GUICtrlSetOnEvent(-1, "DoAboutBox")
	$option_status_bar = GUICtrlCreateLabel("", $OPTION_STATUS_LEFT, _
		$editor_height-$OPTION_STATUS_BOTTOM-$OPTION_STATUS_HEIGHT, _
		$editor_width-$ALL_DONE_WIDTH-$ALL_DONE_RIGHT-$OPTION_STATUS_LEFT, $OPTION_STATUS_HEIGHT, $SS_CENTERIMAGE)
	GUICtrlSetResizing(-1, $GUI_DOCKALL)
	GUICtrlSetFont(-1, 8, 400, 0, $font_mono, 5)
	GUICtrlSetColor(-1, $COLOR_SILVER)
	GUICtrlSetState(-1, $GUI_HIDE)

	for $drag_area = 0 to UBound($option_drag_areas)-1
		$option_drag_areas[$drag_area] = GUICtrlCreateLabel("", 0, 0, 1, 1, BitOr($SS_NOTIFY, $SS_LEFT), $GUI_WS_EX_PARENTDRAG)
		GUICtrlSetBkColor(-1, $GUI_BKCOLOR_TRANSPARENT)
		GUICtrlSetResizing(-1, $GUI_DOCKALL)
		GUICtrlSetState(-1, $GUI_HIDE)
		SetOptionPlainTip($option_drag_areas[$drag_area], $TIP_DRAG)
	next
	$option_drop_indicator = GUICtrlCreateLabel("", 0, 0, 1, 1)
	GUICtrlSetBkColor(-1, $COLOR_LINK_HOVER)
	GUICtrlSetResizing(-1, $GUI_DOCKALL)
	GUICtrlSetState(-1, $GUI_HIDE)

	LayoutOptionBlocks()
	PadDialogInputs($GUI_configeditor)

	debug("All Done Building GUI in " & Int(TimerDiff($build_timer)) & "ms.", @ScriptLineNumber, 1)
	$ini_cache_active = false
	AutoItSetOption("GUICoordMode", $options_coord_mode)





	; 		  #### #    ####      ##
	; 		 #    ##   #    #     ##
	; 		#         #      #    ##
	; 		#         #      #    ##
	; 		#         #      #    ##
	; 		#   ##### #      #    ##
	; 		#      #  #      #
	; 		 #     #   #    #     ##
	; 		  #####     ####      ##


	; HotKeys for the GUI.
	global $acc_keys[6][2] = _
						[["^+z", $butt_undo], _	; Ctrl+Shift+Z
						["{Enter}", $butt_save], _
						["^s", $butt_save], _
						["!t", $test_task_accel], _
						["^+{TAB}", $previous_tab_accel], _
						["^{TAB}", $next_tab_accel]]
	GUISetAccelerators($acc_keys, $GUI_configeditor)

	; Allow drag-and-drop from non-admin
	if IsAdmin() Then
		_WinAPI_ChangeWindowMessageFilterEx($GUI_configeditor, $WM_COPYGLOBALDATA, $MSGFLT_ALLOW)
		_WinAPI_ChangeWindowMessageFilterEx($GUI_configeditor, $WM_DROPFILES, $MSGFLT_ALLOW)
	endif

	; Custom event handling.
	GUIRegisterMsg($WM_DROPFILES, "GetDroppedItems")
	GUIRegisterMsg($WM_COMMAND, "InputCatcher")
	RegisterNotify(GUICtrlGetHandle($list_views[0]), "ConfigNotify")
	RegisterNotify(GUICtrlGetHandle($list_views[1]), "ConfigNotify")

	; SelectedComboSchedulePresets() already loaded the schedule task above.
	; Do not replace it with the remembered task input when Schedules is active.
	if $current_tab <> 3 then GUICtrlSetData($input_task, $current_task_saved)
	; This may have been filled by now. Let's set the global "current" var.
	; This var is constantly updated on each change to the input.
	$current_task_input = GUICtrlRead($input_task)
	ShowSharedTaskControls()
	SetScheduleRightControlResizing()

	; Show the GUI.
	GUISetState(@SW_SHOW, $GUI_configeditor)
	debug("$current_tab: =>" & $current_tab & "<=", @ScriptLineNumber, 2)

	; Weird toggle to get Alt+T working on first show, which it doesn't.
	GUISetState(@SW_HIDE, $GUI_configeditor)
	GUISetState(@SW_DISABLE, $GUI_configeditor)
	GUISetState(@SW_ENABLE, $GUI_configeditor)
	GUISetState(@SW_SHOW, $GUI_configeditor)
	; But this shit actually works!
	if $current_tab then _GUICtrlTab_SetCurFocus($tab_container, $current_tab)
	LayoutCurrentTab()
	LayoutScheduleTaskControls() ; position the hidden schedules row now, so it never paints stale.
	FlagTabsForRefresh()
	$tab_refresh_required[$current_tab] = false
	_WinAPI_RedrawWindow($GUI_configeditor, 0, 0, BitOr($RDW_INVALIDATE, $RDW_ERASE, $RDW_ALLCHILDREN, $RDW_UPDATENOW))
	WinSetOnTop($GUI_configeditor, "", A2RBool($always_on_top))

	; Main loop.
	;
	local $check_stuff_timer = 0
	SyncExternalSize()
	UpdateTaskBeepButton()

	while $configeditor_open

		$current_tab = Int(GUICtrlRead($tab_container))
		if $tab_refresh_pending = $current_tab then RefreshCurrentTab()

		if $current_tab <> $previous_tab then
			debug("$current_tab: =>" & $current_tab & "<=", @ScriptLineNumber, 5)
			$previous_tab = $current_tab
			ShowSharedTaskControls()
			$tab_refresh_pending = -1
			if $tab_refresh_required[$current_tab] then $tab_refresh_pending = $current_tab
		endif
		if not $options_welcome_done and $current_tab = $OPTIONS_TAB then ShowOptionsWelcome()

		if $mod_shift_down = false and _IsPressed($VK_SHIFT) then SetModShiftDown()

		if _IsPressed($VK_CONTROL) and _IsPressed($VK_KEY_A) then
			if not $select_all_down then
				$select_all_down = true
				SelectAllInput()
			endif
		elseif $select_all_down then
			$select_all_down = false
		endif

		if _IsPressed($VK_CONTROL) and _IsPressed($VK_KEY_Z) then
			if not $undo_down then
				$undo_down = true
				UndoInput()
			endif
		elseif $undo_down then
			$undo_down = false
		endif

		PollOptionCommentTips()
		PollOptionGroupDrag()
		PollHotKeyHoverLeave()
		PollCalendarDateTip()
		PollVersionHover()
		PollLabelHover($GUI_configeditor, $butt_task_history, $task_history_hover, $task_history = $ON and $current_tab <> $OPTIONS_TAB)

		DoHelp()

		; Check for KeyBind Tasks.
		if $check_stuff_timer = 0 or TimerDiff($check_stuff_timer) >= $BACKGROUND_PUMP_RATE then
			CheckStuff()
			$check_stuff_timer = TimerInit()
		endif

		; External resizers bypass the GUI resize events; relayout once settled.
		CheckExternalResize()

		; Step any running voice test through its voices.
		if $testing_voice then PollVoiceTest()

		Sleep(5)
	wend

	ServerReloadAppTokens()
	ClearOptionStatus()
	$option_scroll_notice_shown = false
	$option_status_bar = 0
	$option_drop_indicator = 0
	$option_lmb_was_down = false
	CancelOptionGroupDrag()
	ClearHotKeyHoverTipNow()
	PollVersionHover(true)
	PollLabelHover($GUI_configeditor, $butt_task_history, $task_history_hover, false)
	RestoreOptionBlankedTips()

	; Exit the schedules editor.
	UnregisterSized($GUI_configeditor)
	UnregisterNotify(GUICtrlGetHandle($list_views[0]))
	UnregisterNotify(GUICtrlGetHandle($list_views[1]))
	GUIRegisterMsg($WM_SETCURSOR, "")
	GUIRegisterMsg($WM_MOUSELEAVE, "")
	GUIRegisterMsg($WM_MOUSEWHEEL, "")
	$sentinel_mouse_tracked = false
	GUIDelete($GUI_configeditor)
	for $old_hotkey_control in MapKeys($hotkey_row_menus)
		MapRemove($hotkey_row_menus, $old_hotkey_control)
	next
	debug("Closing KeyBindConfig..", @ScriptLineNumber, 4)

	; Save this for recall next launch (I may be working on something!).
	IniWrite($ini_path, $my_name, "task_input", $current_task_input)
	SaveTab()

	AutoItSetOption("GUICoordMode", $coord_mode)
	AutoItSetOption("GUIOnEventMode", $event_mode)

	; Just-in-case something happens to their regular schedules ini. Who knows?
	StoreSchedulesBackup()
	KeyBindReload()
endfunc



func _________________________________HELPERS()
endfunc



; Creates the Always Trigger, Exact Match and Both column labels for a trigger
; tab, wiring optional click events. Used when the HotKeys and trigger tabs are
; built.
;
func CreateWindowTriggerModifierLabels($left, $top, $resize_mode, $always_event="", $exact_event="", $both_event="", $face=default, $row_h=19)

	local $previous_coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $labels[3]
	local $mods_face = IsArray($face) and UBound($face) >= 3
	local $mods_attribute = $GUI_FONTNORMAL
	if IsArray($face) and UBound($face) >= 4 then $mods_attribute = $face[3]
	local $mods_ratio = $mods_face ? $face[1]/10 : 1
	local $mods_w1 = Int(80*$mods_ratio), $mods_w2 = Int(66*$mods_ratio), $mods_w3 = Int(80*$mods_ratio)

	$labels[0] = GUICtrlCreateLabel("Always Trigger", $left, $top, $mods_w1, $row_h, BitOr($SS_CENTER, $SS_CENTERIMAGE, $SS_NOTIFY))
	if $mods_face then GUICtrlSetFont(-1, $face[1], $face[2], $mods_attribute, $face[0])
	GUICtrlSetResizing(-1, $resize_mode)
	GUICtrlSetBkColor(-1, $always_trigger_color)
	GUICtrlSetColor(-1, $COLOR_BLACK)
	GUICtrlSetTip(-1, "Toggle 'Always Trigger'.")
	if $always_event then GUICtrlSetOnEvent(-1, $always_event)

	$labels[1] = GUICtrlCreateLabel("Exact Match", $left+$mods_w1+1, $top, $mods_w2, $row_h, BitOr($SS_CENTER, $SS_CENTERIMAGE, $SS_NOTIFY))
	if $mods_face then GUICtrlSetFont(-1, $face[1], $face[2], $mods_attribute, $face[0])
	GUICtrlSetResizing(-1, $resize_mode)
	GUICtrlSetBkColor(-1, $exact_match_color)
	GUICtrlSetColor(-1, $COLOR_BLACK)
	GUICtrlSetTip(-1, "Toggle 'Exact Match'.")
	if $exact_event then GUICtrlSetOnEvent(-1, $exact_event)

	$labels[2] = GUICtrlCreateLabel("Always + Exact", $left+$mods_w1+1+$mods_w2+1, $top, $mods_w3, $row_h, BitOr($SS_CENTER, $SS_CENTERIMAGE, $SS_NOTIFY))
	if $mods_face then GUICtrlSetFont(-1, $face[1], $face[2], $mods_attribute, $face[0])
	GUICtrlSetResizing(-1, $resize_mode)
	GUICtrlSetBkColor(-1, $always_and_exact_color)
	GUICtrlSetColor(-1, $COLOR_BLACK)
	GUICtrlSetTip(-1, "Set 'Exact Match' AND 'Always Trigger'; clear both if already set.")
	if $both_event then GUICtrlSetOnEvent(-1, $both_event)

	AutoItSetOption("GUICoordMode", $previous_coord_mode)
	return $labels
endfunc



func OptionRowY($group_y, $top_margin, $row_index, $row_gap)
	return $group_y+$top_margin+($row_gap*$row_index)
endfunc



; Flows the option blocks into rows for the current editor width in the
; stored display order. Used before registered option controls are moved.
;
func CalculateOptionBlockPositions($window_width)

	local $margin = $option_left_margin
	local $gap = $GROUP_MARGIN
	local $x = $margin
	local $y = $OPTION_CONTENT_TOP
	local $row_height = 0
	local $row_first = 0

	for $i = 0 to UBound($option_block_order)-1
		local $block = $option_block_order[$i]
		if $i > $row_first and $x+$option_block_width[$block] > $window_width-$margin then
			$x = $margin
			$y += $row_height+$gap
			$row_height = 0
			$row_first = $i
		endif

		$option_block_x[$block] = $x
		$option_block_y[$block] = $y
		$x += $option_block_width[$block]+$gap
		if $option_block_height[$block] > $row_height then $row_height = $option_block_height[$block]
	next
endfunc



; Records a control's offset inside its option block so later resizes keep it
; glued in place. Used by every option row builder.
;
func RegisterOptionLayout($control)

	if $option_current_block < 1 then return false

	local $position = ControlGetPos($GUI_configeditor, "", GUICtrlGetHandle($control))
	if not IsArray($position) then return false
	if $control = $option_group_controls[$option_current_block] then
		$position[0] = $option_block_x[$option_current_block]
		$position[1] = $option_block_y[$option_current_block]
		$position[2] = $option_block_width[$option_current_block]
		$position[3] = $option_block_height[$option_current_block]
		GUICtrlSetPos($control, $position[0], $position[1], $position[2], $position[3])
	endif
	GUICtrlSetResizing($control, $GUI_DOCKALL)

	$option_layout_count += 1
	if $option_layout_count > UBound($option_layout)-1 then ReDim $option_layout[$option_layout_count+32][6]
	$option_layout[$option_layout_count][0] = $control
	$option_layout[$option_layout_count][1] = $option_current_block
	$option_layout[$option_layout_count][2] = $position[0]-$option_block_x[$option_current_block]
	$option_layout[$option_layout_count][3] = $position[1]-$option_block_y[$option_current_block]
	$option_layout[$option_layout_count][4] = $position[2]
	$option_layout[$option_layout_count][5] = $position[3]
	return true
endfunc



; Keep Options controls between the tab bar and a permanent ten-pixel footer.
; Reads option_layout, block geometry, option_scroll_y, current_tab and the
; status and scroll-hint flags. Recalculates wrapping and clamps scrolling; controls crossing
; either vertical boundary move off-screen without changing visibility flags. No
; window regions are changed. When visible Options groups first extend beyond
; the tab, shows the scroll notice for three seconds inside the footer, eight
; pixels from the left. All groups fitting rearms the notice and hides any
; active notice. Showing or hiding it does not change available
; content space. Persistent work messages take priority over scroll hints.
; Updates the blank drag areas. Returns true after layout, false
; when no controls or client geometry are available. Creation, resize and wheel
; scrolling call this.
func LayoutOptionBlocks()
	if $option_layout_count < 1 then return false
	local $window_size = WinGetClientSize($GUI_configeditor)
	if not IsArray($window_size) then return false
	CalculateOptionBlockPositions($window_size[0])
	local $max_scroll = OptionContentBottom()+$OPTION_BOTTOM_PADDING-$window_size[1]
	if $max_scroll < 0 then $max_scroll = 0
	if $option_scroll_y > $max_scroll then $option_scroll_y = $max_scroll
	local $content_bottom = $window_size[1]-$OPTION_BOTTOM_PADDING
	if $current_tab = 4 and BitAND(WinGetState($GUI_configeditor), $WIN_STATE_VISIBLE) then
		local $groups_hidden = false
		for $group_index = 1 to UBound($option_group_controls)-1
			local $group_top = $option_block_y[$group_index]-$option_scroll_y
			if $group_top < $OPTION_CONTENT_TOP or $group_top+$option_block_height[$group_index] > $content_bottom or _
				$option_block_x[$group_index]+$option_block_width[$group_index] > $window_size[0] then
				$groups_hidden = true
				exitloop
			endif
		next
		if not $option_status_persistent then
			if $groups_hidden and not $option_scroll_notice_shown then
				SetOptionStatus("Scroll / Wheel to show the hidden options", $OPTION_SCROLL_NOTICE_MS)
			elseif not $groups_hidden then
				ClearOptionStatus()
			endif
		endif
		$option_scroll_notice_shown = $groups_hidden
	endif
	for $i = 1 to $option_layout_count
		local $block = $option_layout[$i][1]
		local $pos_y = $option_block_y[$block]+$option_layout[$i][3]-$option_scroll_y
		if $pos_y < $OPTION_CONTENT_TOP or $pos_y+$option_layout[$i][5] > $content_bottom then $pos_y = -($option_layout[$i][5]+10)
		GUICtrlSetPos($option_layout[$i][0], $option_block_x[$block]+$option_layout[$i][2], $pos_y, $option_layout[$i][4], $option_layout[$i][5])
	next
	GUICtrlSetPos($option_status_bar, $OPTION_STATUS_LEFT, $window_size[1]-$OPTION_STATUS_BOTTOM-$OPTION_STATUS_HEIGHT, _
		$window_size[0]-$OPTION_STATUS_LEFT-$ALL_DONE_RIGHT-$ALL_DONE_WIDTH, $OPTION_STATUS_HEIGHT)
	LayoutOptionDragAreas($window_size[0], $window_size[1])
	return true
endfunc


; Shows work messages and timed scroll hints in the Options status bar.
; Takes message text and an optional lifetime in milliseconds. Empty text
; clears the bar; zero lifetime keeps nonempty text until explicitly cleared.
; Reads option_status_bar and updates option_status_persistent to prevent
; scroll hints replacing work messages. Cancels any preceding expiry, updates
; the existing label and paints its rectangle through the parent before
; blocking operations. Includes intersecting children within that rectangle
; so showing and clearing update both the label and its background.
; Returns true after updating the label, false when it has not been created.
; Writes no preferences. Fetching, layout and ClearOptionStatus() call this.
func SetOptionStatus($message="", $timeout=0)
	AdlibUnRegister("ClearOptionStatus")
	$option_status_persistent = $message <> "" and $timeout = 0
	if not $option_status_bar then return false
	if $message <> "" and $timeout > 0 then AdlibRegister("ClearOptionStatus", $timeout)
	if GUICtrlRead($option_status_bar) == $message then return true
	GUICtrlSetData($option_status_bar, $message)
	GUICtrlSetState($option_status_bar, ($message = "" ? $GUI_HIDE : $GUI_SHOW))
	local $position = ControlGetPos($GUI_configeditor, "", GUICtrlGetHandle($option_status_bar))
	if IsArray($position) then
		local $status_rect = _WinAPI_CreateRectEx($position[0], $position[1], $position[2], $position[3])
		_WinAPI_RedrawWindow($GUI_configeditor, $status_rect, 0, BitOr($RDW_INVALIDATE, $RDW_ERASE, $RDW_UPDATENOW, $RDW_ALLCHILDREN))
	endif
	return true
endfunc


; Clears the Options status bar after a timed hint or editor shutdown.
; Takes no parameters, returns SetOptionStatus()'s success flag and reads no
; additional globals. Cancels expiry, clears the label and releases persistent
; status. The layout's scroll-hint rearming flag is unaffected. Writes no
; settings. Used as the Adlib callback because callbacks take no arguments.
func ClearOptionStatus()
	return SetOptionStatus()
endfunc


; Lowest bottom edge of the option blocks, for scroll clamping.
; Mirrors the block walk in LayoutOptionDragAreas().
;
func OptionContentBottom()
	local $bottom_y = 0
	for $i = 1 to UBound($option_group_controls)-1
		local $block_bottom = $option_block_y[$i]+$option_block_height[$i]
		if $block_bottom > $bottom_y then $bottom_y = $block_bottom
	next
	return $bottom_y
endfunc


; Wheel scrolling for the Options tab. Runs on every wheel message over the
; editor while the tab is live; combos and other wheelable controls keep
; their native behaviour. Bare tab surface scrolls the whole tab content.
;
func OptionWheelScroll($hWnd, $msg, $wParam, $lParam)
	#forceref $msg, $lParam
	if $hWnd <> $GUI_configeditor then return $GUI_RUNDEFMSG
	if not $configeditor_open or $current_tab <> 4 then return $GUI_RUNDEFMSG
	if not WinActive($GUI_configeditor) then return $GUI_RUNDEFMSG
	local $cursor = GUIGetCursorInfo($GUI_configeditor)
	if not IsArray($cursor) then return $GUI_RUNDEFMSG
	if $cursor[4] <> 0 then
		local $hover_class = _WinAPI_GetClassName(GUICtrlGetHandle($cursor[4]))
		if $hover_class = "ComboBox" then return $GUI_RUNDEFMSG
	endif
	local $notches = BitAND($wParam, 0xFFFF0000)/0x10000
	if $notches > 32767 then $notches -= 65536
	if $notches = 0 then return $GUI_RUNDEFMSG
	local $window_size = WinGetClientSize($GUI_configeditor)
	if not IsArray($window_size) then return $GUI_RUNDEFMSG
	local $max_scroll = OptionContentBottom()+$OPTION_BOTTOM_PADDING-$window_size[1]
	if $max_scroll < 0 then $max_scroll = 0
	local $steps = Int($notches/120)
	if $steps = 0 then
		if $notches > 0 then
			$steps = 1
		else
			$steps = -1
		endif
	endif
	$option_scroll_y -= $OPTION_WHEEL_STEP*$steps
	if $option_scroll_y < 0 then $option_scroll_y = 0
	if $option_scroll_y > $max_scroll then $option_scroll_y = $max_scroll
	LayoutOptionBlocks()
	return $GUI_RUNDEFMSG
endfunc



; Makes empty Options spaces draggable as groups wrap and scroll.
; Takes the editor client size and reads block positions/sizes, scroll offset,
; content boundaries, margin and option_drag_areas. For each group, fills the
; space below it to its row's tallest bottom; only the row's last group also
; fills the space to the right. Index zero covers the space below all groups.
; Clips rectangles above the status bar and below the tab bar, hiding labels
; with no visible area. Updates existing transparent parent-drag labels and
; returns true. Writes no preferences. LayoutOptionBlocks() calls it after
; resize, creation and wheel scrolling. Labels are created after controls so
; existing buttons and inputs retain their place above the blank drag areas.
func LayoutOptionDragAreas($client_w, $client_h)
	local $areas[UBound($option_drag_areas)][4]
	local $bottom_y = $OPTION_CONTENT_TOP
	for $block = 1 to UBound($option_group_controls)-1
		local $top = $option_block_y[$block]
		local $bottom = $top+$option_block_height[$block]
		local $row_bottom = $bottom
		local $last_in_row = true
		for $other = 1 to UBound($option_group_controls)-1
			if $option_block_y[$other] <> $top then continueloop
			local $other_bottom = $top+$option_block_height[$other]
			if $other_bottom > $row_bottom then $row_bottom = $other_bottom
			if $option_block_x[$other] > $option_block_x[$block] then $last_in_row = false
		next
		if $bottom > $bottom_y then $bottom_y = $bottom
		local $right_area = ($block*2)-1
		if $last_in_row then
			$areas[$right_area][0] = $option_block_x[$block]+$option_block_width[$block]
			$areas[$right_area][1] = $top-$option_scroll_y
			$areas[$right_area][2] = $client_w-$option_left_margin-$areas[$right_area][0]
			$areas[$right_area][3] = $row_bottom-$top
		endif
		local $under_area = $block*2
		$areas[$under_area][0] = $option_block_x[$block]
		$areas[$under_area][1] = $bottom-$option_scroll_y
		$areas[$under_area][2] = $option_block_width[$block]
		$areas[$under_area][3] = $row_bottom-$bottom
	next
	local $content_bottom = $client_h-$OPTION_BOTTOM_PADDING
	$areas[0][0] = $option_left_margin
	$areas[0][1] = $bottom_y-$option_scroll_y
	$areas[0][2] = $client_w-($option_left_margin*2)
	$areas[0][3] = $content_bottom-$areas[0][1]
	for $area = 0 to UBound($option_drag_areas)-1
		local $left = $areas[$area][0]
		local $top_edge = $areas[$area][1]
		local $right = $left+$areas[$area][2]
		local $bottom_edge = $top_edge+$areas[$area][3]
		if $left < $option_left_margin then $left = $option_left_margin
		if $right > $client_w-$option_left_margin then $right = $client_w-$option_left_margin
		if $top_edge < $OPTION_CONTENT_TOP then $top_edge = $OPTION_CONTENT_TOP
		if $bottom_edge > $content_bottom then $bottom_edge = $content_bottom
		if $right > $left and $bottom_edge > $top_edge then
			GUICtrlSetPos($option_drag_areas[$area], $left, $top_edge, $right-$left, $bottom_edge-$top_edge)
			GUICtrlSetState($option_drag_areas[$area], $GUI_SHOW)
		else
			GUICtrlSetState($option_drag_areas[$area], $GUI_HIDE)
		endif
	next
	return true
endfunc


; Loads the stored Options group order into option_block_order. Reads the
; ini_path option_group_order value and falls back to the default order on
; any missing or partial value. Returns true; writes no preferences.
;
func LoadOptionGroupOrder()
	local $default[12] = [1, 2, 7, 3, 4, 11, 5, 6, 8, 9, 10, 12]
	local $saved = KeyBindIniRead($ini_path, $my_name, "option_group_order", $OPTION_GROUP_ORDER_DEFAULT)
	local $parts = StringSplit($saved, ",", $STR_NOCOUNT)
	local $seen[13]
	local $order[12]
	local $count = 0
	for $i = 0 to UBound($parts)-1
		local $block = Int(StringStripWS($parts[$i], $STR_STRIPALL))
		if $block < 1 or $block >= UBound($option_group_controls) then continueLoop
		if $seen[$block] then continueLoop
		$seen[$block] = true
		$order[$count] = $block
		$count += 1
	next
	for $i = 0 to UBound($option_block_order)-1
		if $seen[$default[$i]] then continueLoop
		$seen[$default[$i]] = true
		$order[$count] = $default[$i]
		$count += 1
	next
	for $i = 0 to UBound($option_block_order)-1
		$option_block_order[$i] = $order[$i]
	next
	return true
endfunc



; Saves the current Options group order. Reads option_block_order and
; writes option_group_order to ini_path. Returns true after writing.
;
func SaveOptionGroupOrder()
	local $saved = ""
	for $i = 0 to UBound($option_block_order)-1
		if $i then $saved &= ","
		$saved &= $option_block_order[$i]
	next
	IniWrite($ini_path, $my_name, "option_group_order", $saved)
	return true
endfunc



; Finds the Options group whose title strip contains one client point.
; Takes client x/y matching GUIGetCursorInfo() coordinates. Reads block
; geometry and option_scroll_y. Returns the block number, else zero.
;
func OptionGroupTitleAt($x, $y)
	for $block = 1 to UBound($option_group_controls)-1
		if not $option_group_controls[$block] then continueLoop
		local $top = $option_block_y[$block]-$option_scroll_y
		if $x < $option_block_x[$block] or $x > $option_block_x[$block]+$option_block_width[$block] then continueLoop
		if $y < $top or $y > $top+$OPTION_GROUP_TITLE_H then continueLoop
		return $block
	next
	return 0
endfunc



; Finds the drop position for one client point during a group drag. Takes
; client x/y and the dragged block. Reads order, geometry and scroll.
; Returns the order index before the hovered group, after it when past
; its middle, else the end position. Never returns the dragged slot.
;
func OptionDropIndexAt($x, $y, $dragged)
	local $best = UBound($option_block_order)
	for $i = 0 to UBound($option_block_order)-1
		local $block = $option_block_order[$i]
		if $block = $dragged then continueLoop
		local $left = $option_block_x[$block]
		local $top = $option_block_y[$block]-$option_scroll_y
		if $x < $left or $x > $left+$option_block_width[$block] then continueLoop
		if $y < $top or $y > $top+$option_block_height[$block] then continueLoop
		if $x > $left+Int($option_block_width[$block]/2) then return $i+1
		return $i
	next
	return $best
endfunc



; Moves one Options group to a new order index and saves. Takes the
; dragged block and the target index from OptionDropIndexAt(). Reads and
; rewrites option_block_order, then lays out once. Returns true; false
; when the block is unknown or already in place.
;
func MoveOptionGroup($dragged, $target)
	local $from = -1
	for $i = 0 to UBound($option_block_order)-1
		if $option_block_order[$i] = $dragged then $from = $i
	next
	if $from < 0 then return false
	if $target < 0 then $target = 0
	if $target > UBound($option_block_order) then $target = UBound($option_block_order)
	if $target = $from or $target = $from+1 then return false
	local $kept[UBound($option_block_order)-1]
	local $kept_count = 0
	for $i = 0 to UBound($option_block_order)-1
		if $option_block_order[$i] = $dragged then continueLoop
		$kept[$kept_count] = $option_block_order[$i]
		$kept_count += 1
	next
	local $insert_at = $target
	if $target > $from then $insert_at = $target-1
	if $insert_at < 0 then $insert_at = 0
	if $insert_at > $kept_count then $insert_at = $kept_count
	local $order[12]
	for $i = 0 to $insert_at-1
		$order[$i] = $kept[$i]
	next
	$order[$insert_at] = $dragged
	for $i = $insert_at to $kept_count-1
		$order[$i+1] = $kept[$i]
	next
	for $i = 0 to UBound($option_block_order)-1
		$option_block_order[$i] = $order[$i]
	next
	SaveOptionGroupOrder()
	LayoutOptionBlocks()
	return true
endfunc



; Polls Options group title dragging with a drop indicator. Reads the
; left mouse button, cursor position, tab state and drag globals. Arms
; only on a newly-pressed button over a title, starts past the movement
; threshold, shows one link-hover-blue bar at the drop index, and moves
; once on release. The bar repositions only when the target or scroll
; changes, so steady holds never repaint. Returns true while handling.
;
func PollOptionGroupDrag()
	if $current_tab <> $OPTIONS_TAB or not $configeditor_open then
		CancelOptionGroupDrag()
		return false
	endif
	if not $option_drop_indicator then return false
	local $down = _IsPressed("01")
	local $info = GUIGetCursorInfo($GUI_configeditor)
	if not IsArray($info) then
		if not $down then
			$option_lmb_was_down = false
			CancelOptionGroupDrag()
		endif
		return false
	endif
	if not $option_drag_block then
		if not $down then
			$option_lmb_was_down = false
			return false
		endif
		if $option_lmb_was_down then return false
		$option_lmb_was_down = true
		if $info[4] then
			local $is_group = false
			for $group = 1 to UBound($option_group_controls)-1
				if $option_group_controls[$group] = $info[4] then $is_group = true
			next
			if not $is_group then return false
		endif
		local $block = OptionGroupTitleAt($info[0], $info[1])
		if not $block then return false
		$option_drag_block = $block
		$option_drag_active = false
		$option_drag_target = -1
		$option_drop_shown = -1
		$option_drag_start_x = $info[0]
		$option_drag_start_y = $info[1]
		return true
	endif
	if not $down then
		$option_lmb_was_down = false
		if $option_drag_active and $option_drag_target >= 0 then MoveOptionGroup($option_drag_block, $option_drag_target)
		CancelOptionGroupDrag()
		return true
	endif
	$option_lmb_was_down = true
	if not $option_drag_active then
		if Abs($info[0]-$option_drag_start_x) < $OPTION_DRAG_THRESHOLD and Abs($info[1]-$option_drag_start_y) < $OPTION_DRAG_THRESHOLD then return true
		$option_drag_active = true
	endif
	$option_drag_target = OptionDropIndexAt($info[0], $info[1], $option_drag_block)
	if $option_drag_target = $option_drop_shown and $option_scroll_y = $option_drop_shown_scroll then return true
	local $window_size = WinGetClientSize($GUI_configeditor)
	if not IsArray($window_size) then return true
	local $margin = $option_left_margin
	local $gap = $GROUP_MARGIN
	local $x = $margin
	local $y = $OPTION_CONTENT_TOP
	local $row_height = 0
	local $row_first = 0
	local $count = 0
	for $i = 0 to UBound($option_block_order)
		if $i = $option_drag_target then
			$count += 1
			if $count > $row_first and $x+4 > $window_size[0]-$margin then
				$x = $margin
				$y += $row_height+$gap
				$row_height = 0
				$row_first = $count
			endif
			if $row_height = 0 then
				GUICtrlSetPos($option_drop_indicator, $x, $y-$option_scroll_y, $window_size[0]-($margin*2), 4)
			else
				GUICtrlSetPos($option_drop_indicator, $x, $y-$option_scroll_y, 4, $row_height)
			endif
			GUICtrlSetState($option_drop_indicator, $GUI_SHOW)
			$option_drop_shown = $option_drag_target
			$option_drop_shown_scroll = $option_scroll_y
			exitLoop
		endif
		if $i >= UBound($option_block_order) then exitLoop
		$block = $option_block_order[$i]
		if $block = $option_drag_block then continueLoop
		$count += 1
		if $count > $row_first and $x+$option_block_width[$block] > $window_size[0]-$margin then
			$x = $margin
			$y += $row_height+$gap
			$row_height = 0
			$row_first = $count
		endif
		$x += $option_block_width[$block]+$gap
		if $option_block_height[$block] > $row_height then $row_height = $option_block_height[$block]
	next
	return true
endfunc



; Hides the Options drop indicator and clears drag state. Reads the
; indicator control. Returns true; writes no preferences.
;
func CancelOptionGroupDrag()
	$option_drag_block = 0
	$option_drag_active = false
	$option_drag_target = -1
	$option_drop_shown = -1
	if $option_drop_indicator then GUICtrlSetState($option_drop_indicator, $GUI_HIDE)
	return true
endfunc



; Builds a checkbox row that loads its ini value and saves on click.
; Used for every on/off option in the editor.
;
func CreateOptionCheck($label, $ini_key, $default_value, $x, $y, $width)
	local $control = GUICtrlCreateCheckbox($label, $x, $y, $width, 15)
	local $fitted = FitLabelWidth($control, $label, $width, $OPTION_CHECKBOX_PAD)
	if $fitted <> $width then GUICtrlSetPos($control, $x, $y, $fitted, 15)
	RegisterOptionLayout($control)
	GUICtrlSetState($control, IniReadCheckBoxValue($ini_path, $my_name, $ini_key, $default_value))
	GUICtrlSetOnEvent($control, "SaveOptionControl")
	local $tip = GetOptionTip($ini_key) & $MSG_LF & $comment_info_tip
	GUICtrlSetTip($control, $tip)
	RegisterOptionControl($control, $ini_key, $OPTION_CHECKBOX)
	RegisterOptionTip($control, $ini_key, $tip)
	return $control
endfunc










; Creates a plain preference input using the shared Options layout.
; Takes label, key, fallback, geometry and optional label/limit settings.
; Reads ini_path and section (default my_name); returns the input control ID.
; Registers the control, tooltip and layout. InputCatcher() routes changes to
; SaveOptionControlByID(), which validates registered sound preferences before
; writing. Existing callers omit section; parameter-only sounds use [sounds].
; Labels without a custom handler switch back to the previous value on click.
; input_gap fits the caption and preserves the requested total field width;
; omitting it keeps the input column fixed. label_suffix defaults to a colon.
func CreateOptionInput($label, $ini_key, $default_value, $x, $y, $label_width, $input_width, $limit=$OPTION_INPUT_LIMIT, _
		$fit_label=false, $label_handler="", $section=default, $input_gap=default, $label_suffix=":")
	if $section = default then $section = $my_name
	local $tip = GetOptionTip($ini_key) & $MSG_LF & $comment_info_tip
	local $label_style = $SS_NOTIFY
	if $label_handler = "" then $label_handler = "ToggleOptionPrevious"
	local $caption = $label & $label_suffix
	local $label_control = GUICtrlCreateLabel($caption, $x, $y+3, $label_width, 15, $label_style)
	GUICtrlSetOnEvent($label_control, $label_handler)
	$last_option_label = $label_control
	if $fit_label or not IsKeyword($input_gap) then
		local $fitted_width = FitLabelWidth($label_control, $caption, $label_width)
		GUICtrlSetPos($label_control, $x, $y+3, $fitted_width, 15)
		if not IsKeyword($input_gap) then
			$input_width += $label_width-$fitted_width-$input_gap
			$label_width = $fitted_width+$input_gap
		endif
	endif
	RegisterOptionLayout($label_control)
	GUICtrlSetTip($label_control, $tip)
	RegisterOptionTip($label_control, $ini_key, $tip)
	local $value = KeyBindIniRead($ini_path, $section, $ini_key, $default_value)
	if $ini_key = "speak_task_define_url" or $ini_key = "web_search_url" then $value = LookupUrlText($value)
	local $control = GUICtrlCreateInput($value, $x+$label_width, $y, $input_width, 18)
	RegisterOptionLayout($control)
	GUICtrlSetLimit($control, $limit)
	GUICtrlSetTip($control, $tip)
	RegisterOptionControl($control, $ini_key, $OPTION_VALUE)
	RegisterOptionTip($control, $ini_key, $tip)
	if $label_handler = "ToggleOptionPrevious" then ArmOptionToggle($label_control, $control, $ini_key, $section)
	return $control
endfunc




; Builds a label + text input row for the [mail] section, like
; CreateOptionInput but reading and writing mail keys. Secret fields
; decrypt on fill ($secret) and the password field masks ($masked).
; The label switches back to the previous value on click.
func CreateMailOptionInput($label, $ini_key, $default_value, $x, $y, $label_width, $input_width, $secret=false, $masked=false)
	local $tip = GetOptionTip($ini_key) & $MSG_LF & $comment_info_tip
	local $label_control = GUICtrlCreateLabel($label & ":", $x, $y+3, $label_width, 15, $SS_NOTIFY)
	GUICtrlSetOnEvent($label_control, "ToggleOptionPrevious")
	RegisterOptionLayout($label_control)
	GUICtrlSetTip($label_control, $tip)
	RegisterOptionTip($label_control, $ini_key, $tip)
	local $value = KeyBindIniRead($ini_path, "mail", $ini_key, $default_value)
	if $secret then $value = MailReadSecret($ini_key, $default_value)
	local $style = $ES_AUTOHSCROLL
	if $masked then $style = BitOr($style, $ES_PASSWORD)
	local $control = GUICtrlCreateInput($value, $x+$label_width, $y, $input_width, 18, $style)
	RegisterOptionLayout($control)
	GUICtrlSetLimit($control, $OPTION_INPUT_LIMIT)
	GUICtrlSetTip($control, $tip)
	RegisterOptionControl($control, $ini_key, $OPTION_VALUE)
	RegisterOptionTip($control, $ini_key, $tip)
	ArmOptionToggle($label_control, $control, $ini_key, "mail")
	return $control
endfunc




; Reads a [mail] secret, decrypting when possible.
; Hand-typed plain values still work: failed decrypts fall back to the raw text.
func MailReadSecret($key, $default_value="")
	local $stored = KeyBindIniRead($ini_path, "mail", $key, $default_value)
	if $stored = "" then return ""
	local $hex_cipher = StringRegExp($stored, "^[0-9A-F]+$") and StringLen($stored) >= 32 and not Mod(StringLen($stored), 2)
	if StringLeft($stored, 4) <> "ENC:" and not IsCorzBlob($stored) and not $hex_cipher then return $stored
	local $plain = MailDecrypt($stored, $my_name)
	if @error then return $stored
	return $plain
endfunc



; Saves mail preferences in the section used by SendMail(). Reads ini_path
; and my_name; takes the key, exact text and an optional encryption flag.
; Validates port, SSL and priority. Six text fields can be encrypted; existing
; ENC: or CorzSpaZio values retain encryption even when the flag is false.
; Empty text clears the value without deleting its key. Returns false for an
; unknown key, invalid value, failed encryption round trip or failed save;
; true after an atomic save preserving unrelated INI content. Never logs the
; value. Options preserves optional encryption; KeyBind() requests encryption.
func MailSaveValue($key, $value, $encrypt=false)
	local $stored = $value
	switch $key
		case "mail_port"
			local $port = StringStripWS($value, $STR_STRIP_ENDS)
			if not StringIsDigit($port) or Number($port) < 1 or Number($port) > $SERVER_MAX_PORT then return false
			$stored = Int($port)
		case "mail_ssl"
			local $clean = StringStripWS($value, $STR_STRIP_ENDS)
			if $clean = "" or IsToggleWord($clean) then return false
			local $state = ParseCommandBool($clean)
			if $state = $STATE_INVALID then return false
			$stored = $state = $ON ? "true" : "false"
		case "mail_priority"
			local $priorities[5] = ["Highest", "High", "Normal", "Low", "Lowest"]
			local $priority = _ArraySearch($priorities, StringStripWS($value, $STR_STRIP_ENDS))
			if $priority < 0 then return false
			$stored = $priorities[$priority]
		case "smtp_server", "mail_user", "mail_pass", "from_name", "from_address", "to_address"
			local $previous = KeyBindIniRead($ini_path, "mail", $key, "")
			if $value <> "" then
				if IsCorzBlob($previous) then
					$stored = MailEncryptCorz($value)
					if @error or $stored = "" then return false
				elseif $encrypt or StringLeft($previous, 4) = "ENC:" then
					$stored = MailEncrypt($value, $my_name)
					if @error or $stored = "" then return false
				endif
				if $stored <> $value then
					local $decoded = MailDecrypt($stored, $my_name)
					if @error or not ($decoded == $value) then return false
				endif
			endif
		case else
			return false
	endswitch
	local $changes[]
	$changes[$key] = $stored
	return SaveIniSectionChanges("mail", $changes)
endfunc


; Reports whether a stored mail value wears the CorzSpaZio base64 cipher:
; base64 alphabet, long enough to decode past the salt, and no ENC: marker.
; Decides which cipher re-saving keeps. Short or plain values fail it, so
; they keep their current handling.
func IsCorzBlob($text)
	if StringLeft($text, 4) = "ENC:" then return false
	if StringLen($text) < 16 then return false
	return StringRegExp($text, "^[A-Za-z0-9+/=]+$")
endfunc



; Obscures a mail secret in the corzCrypto base64 cipher, so values copied
; from CorzSpaZio et al keep their shape when re-saved. Uses corzCrypto's own
; CSEncrypt, with wordwrap off: ini values must stay single-line. A blob
; that reads as plain hex would take MailDecrypt's hex branch instead, so
; retry until the output is unmistakably base64. ASCII only, like
; MailEncrypt. Returns the blob, empty on failure.
func MailEncryptCorz($text)
	if $text = "" then return SetError(1, 0, "")
	local $blob = ""
	while $blob = ""
		$blob = CSEncrypt($text, "CorzSpaZio", 20, false)
		if @error then return SetError(2, 0, "")
		if StringRegExp($blob, "^[0-9A-F]+$") and StringLen($blob) >= 32 and not Mod(StringLen($blob), 2) then $blob = ""
	wend
	return $blob
endfunc



; Tests the saved Mail settings through the same sender used by SendMail().
; Reads ini_path/my_name through DoSendMail() for the saved Mail fields.
; Returns true when the SMTP server accepts the test, false on failure;
; preserves DoSendMail()'s @error code. The Config Editor calls with the
; default true to display a result dialog. The TestMailSettings() command
; passes false so its caller can display the returned result without a
; desktop dialog. Sends one message to the saved to_address; writes nothing.
func TestMailSettings($show_result=true)
	local $test_mail = StringReplace("SendMail(Hello from KeyBind!|KeyBind mail test.\n\nIt works!)", "\n", @LF)
	local $sent = DoSendMail($test_mail), $send_error = @error
	if $show_result then
		if $sent then
			UserDialog($my_name, "Testmail sent." & @LF & "Check your inbox!", $USER_DIALOG_OK)
		else
			UserDialog($my_name, "Test mail failed (@error " & $send_error & "). Check the mail settings and try again.", $USER_DIALOG_OK)
		endif
	endif
	return SetError($send_error, 0, $sent)
endfunc



; Builds a Startup/Shutdown Task row with a revert label and Task button.
; Takes label, key, fallback, geometry and the Task editor handler for the
; button. The label switches back to the previous value on click; the button
; opens the Task editor. Input and button reuse the shared picker-button
; geometry ($PICKER_BUTTON_WIDTH), so all such rows share one right edge.
; Returns the input control ID.
func CreateOptionTaskRow($label, $ini_key, $default_value, $x, $y, $label_width, $input_width, $handler)
	local $tip = GetOptionTip($ini_key) & $MSG_LF & $comment_info_tip
	local $label_control = GUICtrlCreateLabel($label & ":", $x, $y+3, $label_width, 15, $SS_NOTIFY)
	GUICtrlSetPos($label_control, $x, $y+3, FitLabelWidth($label_control, $label & ":", $label_width), 15)
	RegisterOptionLayout($label_control)
	GUICtrlSetOnEvent($label_control, "ToggleOptionPrevious")
	local $label_tip = GetOptionTip($ini_key) & $MSG_LF & "Click to switch back to the previous value." & $MSG_LF & $comment_info_tip
	GUICtrlSetTip($label_control, $label_tip)
	RegisterOptionTip($label_control, $ini_key, $label_tip)
	local $button_width = $PICKER_BUTTON_WIDTH
	local $button_gap = $IDLE_IGNORE_GAP
	local $edit_width = $input_width-$button_width-$button_gap+$IDLE_IGNORE_PICK_OVERHANG
	local $control = GUICtrlCreateInput(KeyBindIniRead($ini_path, $my_name, $ini_key, $default_value), $x+$label_width, $y, $edit_width, 18)
	RegisterOptionLayout($control)
	GUICtrlSetLimit($control, $OPTION_INPUT_LIMIT)
	GUICtrlSetTip($control, $tip)
	RegisterOptionControl($control, $ini_key, $OPTION_VALUE)
	RegisterOptionTip($control, $ini_key, $tip)
	ArmOptionToggle($label_control, $control, $ini_key, $my_name)
	local $button = GUICtrlCreateButton("Task", $x+$label_width+$edit_width+$button_gap, $y-1, $button_width, 20)
	RegisterOptionLayout($button)
	GUICtrlSetOnEvent($button, $handler)
	local $button_tip = GetOptionTip($ini_key) & $MSG_LF & "Click to edit in the Task editor." & $MSG_LF & $comment_info_tip
	GUICtrlSetTip($button, $button_tip)
	RegisterOptionTip($button, $ini_key, $button_tip)
	return $control
endfunc



; Create the small icon button at the right of a Tasks & Paths input.
; Button top sits 1px above its input top, same as the Idle Ignores Pick button.
; $icon_kind is "folder", "doc" or "clock".
func CreatePathPickButton($x, $y, $ini_key, $handler, $icon_kind, $base_style)
	local $icon_file = $icon_doc
	local $icon_index = $icon_doc_index
	local $fallback_ico = @ScriptDir & "\Resources\Document.ico"
	if $icon_kind = "folder" then
		$icon_file = $icon_folder
		$icon_index = $icon_folder_index
		$fallback_ico = @ScriptDir & "\Resources\Folder.ico"
	elseif $icon_kind = "clock" then
		$icon_file = $icon_clock
		$icon_index = $icon_clock_index
		$fallback_ico = @ScriptDir & "\Resources\Clock.ico"
	endif
	local $button = GUICtrlCreateButton("", $x, $y-1, $PATH_PICK_WIDTH, 20, BitOr($BS_ICON, $base_style))
	RegisterOptionLayout($button)
	GUICtrlSetOnEvent($button, $handler)
	local $tip = GetOptionTip($ini_key) & $MSG_LF & $comment_info_tip
	GUICtrlSetTip($button, $tip)
	RegisterOptionTip($button, $ini_key, $tip)
	if @Compiled then
		GUICtrlSetImage($button, $icon_file, $icon_index, 0)
	else
		GUICtrlSetImage($button, $fallback_ico, 0, 0)
	endif
	return $button
endfunc



; Builds a bound numeric input with an up-down control clamped to a range.
; Used for numeric options like delays and counts. The label switches back
; to the previous value on click. $input_shift nudges the input (and its
; spin button) horizontally without moving the label; used to right-align
; inputs under labels of differing widths.
func CreateOptionNumber($label, $ini_key, $default_value, $minimum, $maximum, $x, $y, $label_width, $input_width, $input_shift=0)
	local $tip = GetOptionTip($ini_key) & $MSG_LF & "Default: " & $default_value & $MSG_LF & $comment_info_tip
	local $label_control = GUICtrlCreateLabel($label & ":", $x, $y+3, $label_width, 15, $SS_NOTIFY)
	RegisterOptionLayout($label_control)
	GUICtrlSetOnEvent($label_control, "ToggleOptionPrevious")
	GUICtrlSetTip($label_control, $tip)
	RegisterOptionTip($label_control, $ini_key, $tip)
	local $value = KeyBindIniRead($ini_path, $my_name, $ini_key, $default_value)
	if $ini_key = "hover_sensitivity" then $value = $hover_sensitivity
	local $control = GUICtrlCreateInput($value, $x+$label_width+$input_shift, $y, $input_width, 18, $ES_NUMBER)
	RegisterOptionLayout($control)
	GUICtrlSetTip($control, $tip)
	RegisterOptionControl($control, $ini_key, $OPTION_VALUE)
	RegisterOptionTip($control, $ini_key, $tip)
	local $spin = GUICtrlCreateUpdown($control, $ini_key = "server_port" ? BitOr($UDS_ALIGNRIGHT, $UDS_NOTHOUSANDS) : default)
	RegisterOptionLayout($spin)
	GUICtrlSetLimit($spin, $maximum, $minimum)
	GUICtrlSetOnEvent($spin, "SaveOptionControl")
	GUICtrlSetTip($spin, $tip)
	RegisterOptionControl($spin, $ini_key, $OPTION_VALUE)
	RegisterOptionTip($spin, $ini_key, $tip)
	ArmOptionToggle($label_control, $control, $ini_key, $my_name)
	local $handles = [$label_control, $control, $spin]
	return $handles
endfunc



; Disables the countdown beep labels and inputs when KeyBind sounds are off.
; Reads keybind_sounds, notification_sounds and option_tip_table; changes only
; controls registered to parameter-only sound preferences. Returns true and
; writes no settings. Options creation and the master sound checkbox call it;
; completion-task controls retain their enabled state.
func SetNotificationSoundState()
	local $state = $GUI_DISABLE
	if $keybind_sounds = $ON then $state = $GUI_ENABLE
	for $index = 1 to $option_tip_count
		local $row = InArray2D($notification_sounds, $option_tip_table[$index][1], $NOTIFICATION_KEY)
		if not $row then continueloop
		if StringLeft($notification_sounds[$row][$NOTIFICATION_KEY], 5) = "hiit_" then continueloop
		if $notification_sounds[$row][$NOTIFICATION_KIND] = $NOTIFICATION_BEEP_PARAMS then GUICtrlSetState($option_tip_table[$index][0], $state)
	next
	return true
endfunc


; Greys the whole Server group and the Server log row while the master
; switch is off, and locks the keep-alive row while Always on is set. Reads
; server_enabled, server_always_on, the saved timeout and registered
; Options controls/tooltips. Returns true after setting the combo value and
; enabling or disabling the group frame plus every row below the master
; switch. Creation, master-switch and Always on changes call this; the saved
; timeout is never overwritten.
func SetServerOptionState()
	local $below[7] = ["server_always_on", "server_keep_alive", "server_port", "server_uses_tokens", "server_secure", "server_debug_level", "server_log"]
	local $master = $server_enabled = $ON
	local $state = $master ? $GUI_ENABLE : $GUI_DISABLE
	for $index = 1 to $option_tip_count
		for $pref in $below
			if $option_tip_table[$index][1] = $pref then GUICtrlSetState($option_tip_table[$index][0], $state)
		next
	next
	GUICtrlSetState($option_group_controls[11], $state)
	local $selection = ($master and $server_always_on = $ON) ? "on" : KeyBindIniRead($ini_path, $my_name, "server_keep_alive", $SERVER_DEFAULT_MINUTES & "m")
	for $index = 1 to $option_control_count
		if $option_controls[$index][1] = "server_keep_alive" then SelectComboBoxExact($option_controls[$index][0], $selection)
	next
	if (not $master) or $server_always_on = $ON then
		for $index = 1 to $option_tip_count
			if $option_tip_table[$index][1] = "server_keep_alive" then GUICtrlSetState($option_tip_table[$index][0], $GUI_DISABLE)
		next
	endif
	SetServerLogState()
	return true
endfunc


; Grey the Debug log row while the main debug level is off.
; Reads $debug_level; enables or disables the registered debug_log label and
; input. Build and debug_level changes call it; returns true and writes no
; settings.
func SetDebugLogState()
	local $state = $GUI_ENABLE
	if $debug_level = 0 then $state = $GUI_DISABLE
	for $index = 1 to $option_tip_count
		if $option_tip_table[$index][1] = "debug_log" then GUICtrlSetState($option_tip_table[$index][0], $state)
	next
	return true
endfunc


; Grey the Server log row while the server debug level is off or the
; master switch is off. Reads $server_debug_level and $server_enabled;
; enables or disables every registered server_log control. Build,
; master-switch and server-debug-level changes reach this through
; SetServerOptionState() and ApplyOptionValue; returns true and
; writes no settings.
func SetServerLogState()
	local $state = $GUI_ENABLE
	if $server_debug_level = 0 or $server_enabled = $OFF then $state = $GUI_DISABLE
	for $index = 1 to $option_tip_count
		if $option_tip_table[$index][1] = "server_log" then GUICtrlSetState($option_tip_table[$index][0], $state)
	next
	return true
endfunc


; Grey the Hover sensitivity control while Hover to show is off.
;
func SetHoverSensitivityState()
	if not IsArray($hover_sensitivity_controls) then return false
	local $state = $GUI_ENABLE
	if $hover_to_show = $OFF then $state = $GUI_DISABLE
	for $i = 0 to 2
		GUICtrlSetState($hover_sensitivity_controls[$i], $state)
	next
	return true
endfunc



; Grey the Notify on hooks and Use Raw Input controls while low-level hooks are off.
;
func SetNotifyOnHooksState()
	if not $check_notify_on_hooks then return false
	local $state = $GUI_ENABLE
	if $low_level_hooks = $OFF then $state = $GUI_DISABLE
	GUICtrlSetState($check_notify_on_hooks, $state)
	if $check_use_raw_hooks then GUICtrlSetState($check_use_raw_hooks, $state)
	return true
endfunc



; Returns the Between Days choices from the same table used by tooltip macros.
;
func GetBetweenFormatItems()
	local $items = ""
	for $i = 0 to UBound($between_formats)-1
		if $i then $items &= Chr(30)
		$items &= $between_formats[$i][$BETWEEN_LABEL]
	next
	return $items
endfunc



; Builds a bound drop-down row that loads its ini value and saves on select.
; Used for choice options like voices and formats. Mail keys live in the
; [mail] section, everything else in the main section, hence $section.
; Optional height and vertical offsets affect the combo alone; labels
; keep their coordinates. Layout registration records the adjusted size.
; The label switches back to the previous value on click. $input_shift
; nudges the combo horizontally without moving the label.
func CreateOptionCombo($label, $ini_key, $default_value, $items, $x, $y, $label_width, $combo_width, $section=default, $height_adjust=0, $control_y_offset=0, $input_shift=0)
	local $tip = GetOptionTip($ini_key) & $MSG_LF & $comment_info_tip
	local $label_control = GUICtrlCreateLabel($label & ":", $x, $y+3, $label_width, 15, $SS_NOTIFY)
	RegisterOptionLayout($label_control)
	GUICtrlSetOnEvent($label_control, "ToggleOptionPrevious")
	GUICtrlSetTip($label_control, $tip)
	RegisterOptionTip($label_control, $ini_key, $tip)
	local $control = GUICtrlCreateCombo("", $x+$label_width+$input_shift, $y+$control_y_offset, $combo_width, 18, BitOr($WS_TABSTOP, $CBS_DROPDOWNLIST, $WS_VSCROLL))
	if $height_adjust then _GUICtrlComboBox_SetItemHeight($control, _GUICtrlComboBox_GetItemHeight($control)+$height_adjust)
	RegisterOptionLayout($control)
	if $section = default then $section = $my_name
	local $selected_value = KeyBindIniRead($ini_path, $section, $ini_key, $default_value)
	if ($ini_key = "debug_level" or $ini_key = "server_debug_level") and ($selected_value = "" or $selected_value = "0") then $selected_value = "off"
	if ($ini_key = "debug_level" or $ini_key = "server_debug_level") and $selected_value = "Disabled" then $selected_value = "off"
	if $ini_key = "line_feed" then $selected_value = $line_feed
	GUICtrlSetData($control, $items, $selected_value)
	GUICtrlSetOnEvent($control, "SaveOptionControl")
	GUICtrlSetTip($control, $tip)
	RegisterOptionControl($control, $ini_key, $OPTION_VALUE)
	RegisterOptionTip($control, $ini_key, $tip)
	ArmOptionToggle($label_control, $control, $ini_key, $section)
	return $control
endfunc






; Returns the help tip text for one option ini key.
; Used by every option row and the abort and record HotKey buttons.
;
func GetOptionTip($ini_key)

	switch $ini_key

		case "capslock_info"
			return "Enable the Caps Lock shortcut for Window Info."

		case "copy_window_info"
			return "Copy captured window information to the clipboard."

		case "hover_to_show"
			return "Bring KeyBind's config dialog to the front when you hover over KeyBind's tray icon."

		case "always_on_top"
			return "Keep KeyBind's config dialog above other windows."

		case "start_with_windows"
			return "Start KeyBind automatically when you log in to Windows."  & $MSG_LF & _
					"Right-click to set KeyBind.exe admin rights."

		case "case_sensitive"
			return "Match uppercase and lowercase letters exactly when comparing window titles."

		case "persistent_hotkey_window"
			return GetShowHotKeysTip()


		case "fixed_trigger_delay"
			return "You can set an optional 'grace' period for a window (e.g. 'Notepad|30m'), after which keyBind will re-arm triggers for the window."  & $MSG_LF & _
					"Normally, activating/working in the window extends the grace period; check this to let this grace period expire even while the window is active."

		case "associate_kc_files"
			return "Associate .kc script files with KeyBind and use your chosen editor for Edit."

		case "line_feed"
			return "Line breaks inserted into user text: LF, CRLF or CR. Used where KeyBind pastes lines of text into your documents."

		case "server_secure"
			return "Check that Host and Origin identify the KeyBind server. Uncheck to accept requests from other local servers or apps without those checks." & $MSG_LF & _
				"This also allows browser pages from other addresses to read API responses. Applies immediately; token checking remains independent."

		case "server_enabled"
			return "Master switch for the KeyBind server. Uncheck to grey out every option below; reports still open as static local files without live controls." & $MSG_LF & _
				"Stopping is immediate; a running listener is closed. App Usage always opens locally and is unaffected."

		case "server_always_on"
			return "Start the KeyBind server when KeyBind launches and keep it available until KeyBind exits. Enabling this also starts it immediately." & $MSG_LF & _
				"Keep-alive is locked to on in Options and report pages. Disable Always on to restore the saved timeout."

		case "server_uses_tokens"
			return "Require the secret token in report URLs. Disabling it lets local programs address the server without a secret and can expose Task execution." & $MSG_LF & _
				"Origin checking is a separate setting. Changing tokens restarts an Always on server; otherwise reopen a report. App Usage is unaffected."

		case "server_port"
			return "Local KeyBind server port, from 1 to " & $SERVER_MAX_PORT & ". Changing it restarts a running server on the new port; a stopped server stays stopped unless Always on starts it." & $MSG_LF & _
				"Existing report tabs retain the old port and must be reopened. App Usage does not use the server."

		case "server_keep_alive"
			return "Default KeyBind server availability after a report opens. Changing this starts a fresh interval if the server is running." & $MSG_LF & _
				"Always on locks this to on. Disable Always on to change it. App Usage opens locally and does not use this server."

		case "server_debug_level"
			return "KeyBind server diagnostic output from 1 (minimal) to 10 (overkill), or off for no server logging." & $MSG_LF & _
				"This is dynamic and takes effect immediately; lines go to the Server log file."

		case "usage_monitor"
			return 	"KeyBind can monitor the foreground time of all applications. Use AppUsage() or Usage() to open the HTML report." & $MSG_LF & _
					"Usage data are saved every minute to @DataDir\Server\AppUsage\AppUsage.YYYY-MM.js; a new report begins each month." & $MSG_LF & _
					"F5 on that page loads the data afresh. The refresh button does the same, but keeps your existing options, sort order, etc.."

		case "position_saving_method"
			return "Save window X/Y as absolute pixels from the top-left of your desktop, or an expressions pinned to the nearest desktop/work-area corner." & $MSG_LF & _
					"'workarea' is like desktop, but automatically excludes visible taskbars. Note: relative coordinates follow the active window monitor."

		case "mouse_pos_scheme"
			return "Default positioning for mouse commands: screen positions, window position, or offsets from the current mouse pointer position."  & $MSG_LF & _
					"You can override positioning from inside a command."  & $MSG_LF & _
					"Note: ClickDrag() is always absolute unless specified otherwise."

		case "sendkey_delay"
			return "Milliseconds to pause between keystrokes sent by KeyBind; zero removes the pause."

		case "sendkeydown_delay"
			return "Milliseconds to hold each sent key down before releasing it; zero removes the delay."

		case "mouse_delay"
			return "Milliseconds to pause between mouse-wheel notches sent by KeyBind; zero removes the pause."

		case "low_level_hooks"
			return "Run the low-level background mouse listener to capture click and wheel triggers." & $MSG_LF & _
					"When disabled, {Click}, {WheelUp} and {WheelDown} HotKey triggers don't fire." & $MSG_LF & _
					"All mouse commands, Mag picker, recorder, etc. keep working fine with this disabled."

		case "use_raw_hooks"
			return "Read click and wheel triggers through Raw Input instead of the low-level hook." & $MSG_LF & _
					"Movement never reaches KeyBind, so high-rate mice stay smooth." & $MSG_LF & _
					"Needs low-level hooks switched on; note: {Click} triggers will (mostly!) reach the app you click on."

		case "hover_sensitivity"
			return "How quickly tray-icon hovering brings KeyBind's config dialog to the front: 1 is very slow and 10 is immediate." & $MSG_LF & _
					"8 is about right, enabling you to move the mouse over quickly without activating, but instantly when stopping the mouse."

		case "smtp_server"
			return "Mail server used by SendMail(), e.g. smtp.gmail.com."

		case "mail_port"
			return "SMTP port: 465 for SSL mail, 25 for plain servers."

		case "mail_ssl"
			return "Use implicit SSL for the SMTP connection."

		case "mail_user"
			return "SMTP login name, often the full address. Stored obscured."

		case "mail_pass"
			return "SMTP password, stored obscured. Hidden until the field receives focus; hidden again when focus leaves. Blank for open relays."

		case "from_name"
			return "Name shown in the From field of sent mail."

		case "from_address"
			return "Address shown in the From field and used for replies."

		case "to_address"
			return "Default recipient used when SendMail() names none."

		case "mail_priority"
			return "Importance header: Highest, High, Normal, Low or Lowest. No one uses this, so you can safely set it to high or highest."

		case "countdown_corner_radius"
			return "Mini CountDown corner radius in pixels: 0 gives square corners; " & Int($COUNTDOWN_MINI_HEIGHT/2) & " gives semi-circular ends." & $MSG_LF & _
			"Changes apply to open timers immediately."

		case "disabled_color"
			return "Colour used for disabled HotKey and Window Trigger entries."

		case "countdown_text_color"
			return "Normal digit colour in full and mini CountDown windows. Open timers update immediately."

		case "countdown_background_color"
			return "Mini CountDown background colour. Open mini timers update immediately; full timers use the Windows dialog background."

		case "countdown_transparency"
			return "Mini CountDown transparency, including digits: 0% opaque to 95% transparent. The full window is always fully opaque."

		case "max_clipboard_slots"
			return "How many CopyAppend()/CutAppend() slots KeyBind maintains for PasteSlot() operations, from 1 to 1000."

		case "block_time"
			return "Minimum seconds between any two window triggers; zero disables blocking, which is the default."

		case "editor"
			return "Program used to edit KeyBind scripts and text files (your favourite text editor)."

		case "scripts_dir"
			return "Folder containing the scripts shown in KeyBind's system tray Scripts menu."

		case "date_format"
			return "Your date format: used for the output of the Date() command, also used wherever KeyBind stamps a date you can see." & $MSG_LF & _
					"Date macros such as @Year, @Mon and @MDay are supported; click the clock button to build one, with buttons for everything."

		case "startup_task"
			return "Task to run when KeyBind starts; this can also be the path to a .kc script." & $MSG_LF & _
					"VarsLoadAll() is useful here."

		case "shutdown_task"
			return "The task to run when KeyBind shuts down." & $MSG_LF & _
					"VarsSaveAll() is useful here."

		case "info_file"
			return "File where captured window information is saved."

		case "log_viewer"
			return "Program used to open KeyBind log files; leave blank to use your preferred text editor." & $MSG_LF & _
					"A dedicated log viewer is better."

		case "debug_log"
			return "File where compiled debug output is written. Applies immediately."

		case "server_log"
			return "File where KeyBind server request logging is written. Empty disables server logging." & $MSG_LF & _
					"Raise the KeyBind server debug level to write here."

		case "color_report_file"
			return "File where the Mag/Colour Picker saves its colour reports."

		case "abort_hotkey"
			return "Choose the system-wide hotkey that immediately aborts all KeyBind activity and reloads KeyBind."

		case "record_hotkey"
			return "Choose the system-wide hotkey that starts and stops KeyBind's Macro Recorder."

		case "record_coords"
			return "Recorder mouse coordinate positioning:" & $MSG_LF & _
					"Either absolute screen coordinates, or coordinates relative to the active window."

		case "record_settle_ms"
			return "Milliseconds to ignore after recording starts, so the recording HotKey itself never ends up inside the script."

		case "record_min_pause_ms"
			return "Gaps at least this long become Pause() commands; shorter gaps are ignored."

		case "record_click_ms"
			return "A mouse button press shorter than this (and held steady) counts as a simple click; a longer press become Down/Pause/Up."

		case "record_stoplag_ms"
			return "Milliseconds to ignore after recording stops, so the StopRecording() HotKey itself never lands inside the script."

		case "record_jitter_px"
			return "How far the pointer may wander (pixels) and still count as a click in one place."

		case "record_drag_px"
			return "Pointer travel beyond this (pixels) turns a press into a drag."

		case "record_max_events"
			return "Maximum number of actions which can be recorded in one recording, from 100 - 5000." & $MSG_LF & _
					"At this point, recording will stop and present the recording editor (if configured)."

		case "record_hotkeys"
			return "HotKeys fired mid-recording get stored in the recording as either fully replayable commands (embed)" & $MSG_LF & _
					"or as a the HotKey itself (raw), the functionality of which might change if you later edit that HotKey."

		case "record_skip_passwords"
			return "Skip keystrokes typed into password fields, leaving a visible gap instead." & $MSG_LF & _
					"Live changes to this setting are refused; the only place you can set this, is here."

		case "recorder_edit"
			return "Open the Recording Editor to edit and save the script as soon as the recording stops (recommended)."

		case "color_to_clipboard"
			return "Copy every colour sampled by KeyBind's Mag/Colour Picker immediately to the clipboard."

		case "max_log_size"
			return "Maximum debug and server log size, in MiB;" & $MSG_LF & _
				"zero means unlimited, decimals are allowed. An oversized log" & $MSG_LF & _
				"moves to a timestamped backup in the Logs folder and a fresh log starts."

		case "max_history_file"
			return "Maximum run-history file size, in MiB, before the oldest entries fall off;" & $MSG_LF & _
					"minimum 0.1, decimals are allowed."

		case "show_entire_history"
			return "New Run History windows include retained events from previous launches;" & $MSG_LF & _
					"off shows this session only."

		case "speech_default_voice"
			return "Full name of the Windows speech voice used when a task does not specify its own voice."

		case "speech_default_volume"
			return "Default speech volume from 0 to 100. 100 is loudest!"

		case "speech_default_rate"
			return "Default speech speed from -10 to 10; zero is 'normal' speed."

		case "idle_ignore"
			return "Idle and IdleEnd events are ignored while any of these apps are in the foreground." & $MSG_LF & _
					"Separate entries with a semicolon; each entry is a Perl-compatible regular expression (PCRE)" & $MSG_LF & _
					"matched against the program name and window title, e.g. vlc.exe;mpc-hc.*" & $MSG_LF & _
					"Drop .exe files or their shortcuts into the input to append program names." & $MSG_LF & _
					"Note: Use regex anchors for extra-tight matching, e.g. ^vlc.exe$"

		case "show_runtime"
			return "Show how long KeyBind has been running in the About Box." & $MSG_LF & _
					"Click the KeyBind icon in the About Box to toggle this on and off."

		case "task_history"
			return "Remember tested tasks in a history dropdown by the Task Input. Click the chevron to recall a Task."

		case "notify_on_hooks"
			return "Show a tip under the mouse whenever KeyBind pauses and resumes its low-level mouse hooks." & $MSG_LF & _
					"Enable this if you want to know when hooks switch off and on"

		case "dialog_font"
			return "Font used for KeyBind's dialog prompts and buttons." & $MSG_LF & _
					"Click here to choose its font, size, weight and italic style."

		case "inputbox_font"
			return "Font used for the editable input in input-box dialogs." & $MSG_LF & _
					"Click here to choose its font, size, weight and italic style."

		case "commands_notify"
			return "Show a tip under the mouse when a HotKey, Trigger, Sentinel or Schedule definition is added, changed or deleted through a *Control() command." & $MSG_LF & _
					"Switch this off to work silently."

		case "debug_level"
			return "Amount of diagnostic output from 1 (minimal) to 10 (overkill), or off for no debug output." & $MSG_LF & _
					"This is dynamic, so you can alter this and immediately see the difference live in your console / log reader"

		case "between_date_format"
			return "Format of the schedules calendar hover tip: days, weeks, months or years, with combined units for more detail."

		case "speak_task_define_url"
			return "Page address shared by Define() and DefineSelected(). " & $LOOKUP_URL_REQUIREMENTS & $MSG_LF & _
					"Define() can read literal text, the clipboard, a user variable or selected text. DefineSelected() always reads selected text." & $MSG_LF & _
					"The Fetch button grabs the page so you can select the definition area yourself." & $MSG_LF & _
					"KeyBind will then work out which unique identifier to 'start' from, and set it below."

		case "speak_task_define_start"
			return "HTML marker Define() and DefineSelected() use to locate the definition. Extraction begins after its opening tag." & $MSG_LF & _
					"This gets set automatically when you click Fetch button and save your selection."

		case "speak_task_define_end"
			return "HTML text the definition is cut at. Blank means read to the natural end. Set by the Fetch button from your selection."

		case "web_search_url"
			return "Page address for WebSearchSelected(). " & $LOOKUP_URL_REQUIREMENTS

		case "hiit_default_total_time"
			return "Total workout time in whole minutes, 1-40. HIIT() uses this value; explicit command durations apply only to that workout."
		case "hiit_default_work_time"
			return "Each Work period in whole seconds, 1-120. The workout always starts with Work."
		case "hiit_default_rest_time"
			return "Each Rest period in whole seconds, 1-60. Work and Rest alternate until the total time expires."
		case "hiit_default_get_ready_time"
			return "Extra Get Ready! seconds before the first Work period, 0-30. A pip sounds every second. 0 disables it."
		case "hiit_default_finish_pips"
			return "Play one pip per second during the final five seconds of each Work period. No pips during Rest."
		case "hiit_default_pip"
			return "Pip frequency and duration for Final 5s pips and Work pips. SystemBeep playback uses the System Volume control, not KeyBind's. Only frequency and duration apply. Saved changes apply to the next pip in every workout."
		case "hiit_default_speech_get_ready", "hiit_default_speech_work", "hiit_default_speech_rest"
			return "Speak() parameters only: text|volume|rate|voice. HIIT speech never waits for completion. Speech tags are allowed. Use - for inherited options. Blank spoken text disables that alert. The Speech editor never executes Tasks; saved changes apply at the next matching period."
		case "hiit_default_pips"
			return "One pip on each Work digit update. Pips use SystemBeep(); Work and Rest use the same countdown clock."
		case "hiit_default_task"
			return "Task run once when the total HIIT workout time expires. Empty means no Task. Closing a workout does not run this Task."
		case "countdown_complete"
			return "Sound or task fired when a countdown finishes. Drop a WAV or MP3 here, use the Task button, or leave it empty for a silent warning-color flash."

		case "countdown_start", "countdown_stop"
			return "Beep parameters only: frequency, then optional |duration or |dur=, |vol=, |wave=, |pan=, |adsr=, |phase= and |duty=." & $MSG_LF & _
				"No command name, braces, tokens, spaces or task chains. Invalid input uses the warning color and is not saved. vol= is scaled by KeyBind Volume."

		case "listview_notify_ontime"
			return "Milliseconds warning_color is displayed during each ListView flash. Minimum: 1."
		case "listview_notify_offtime"
			return "Milliseconds of normal color between ListView flashes. Zero gives no off interval."
		case "listview_notify_repeat"
			return "Number of complete on/off cycles per ListView change notification. Minimum: 1."

		case "listview_notify"
			return "Enable ListView change notifications globally. Open viewers share this choice; Live Update must be enabled in each viewer."

		case "listview_notify_type"
			return "Click either label to cycle Tooltip, Flash, Tooltip+Flash, Full Flash and ToolTip+Full Flash. Flash colors changed items; Full Flash colors the whole list."

		case "keybind_sounds"
			return "Switch KeyBind notification sounds on and off."

		case "keybind_volume"
			return "Volume of KeyBind notification sounds from 0 to 100."

		case "keep_countdown"
			return "Normally, when you set a sound/Task for CountDown complete, the CountDown dialog will close before running the Task." & $MSG_LF & _
					"Check this to leave finished countdown dialogs open, the same way a task-less CountDown does."
	endswitch

	return "Configure this KeyBind preference."

endfunc



; Records a control's ini key and data type in the save lookup table.
; Used by every option row builder.
;
func RegisterOptionControl($control, $ini_key, $data_type)
	$option_control_count += 1
	if $option_control_count > UBound($option_controls)-1 then ReDim $option_controls[$option_control_count+16][3]
	$option_controls[$option_control_count][0] = $control
	$option_controls[$option_control_count][1] = $ini_key
	$option_controls[$option_control_count][2] = $data_type
endfunc



; Notes one Options control against its setting name with the standard
; ToolTip kept for restore. Refreshes the entry when the control is already
; noted. The stored ToolTip returns when Control is released.
;
func RegisterOptionTip($control, $ini_key, $tip_text)
	for $i = 1 to $option_tip_count
		if $option_tip_table[$i][0] = $control then
			$option_tip_table[$i][1] = $ini_key
			$option_tip_table[$i][2] = $tip_text
			return
		endif
	next
	$option_tip_count += 1
	if $option_tip_count > UBound($option_tip_table)-1 then ReDim $option_tip_table[$option_tip_count+32][3]
	$option_tip_table[$option_tip_count][0] = $control
	$option_tip_table[$option_tip_count][1] = $ini_key
	$option_tip_table[$option_tip_count][2] = $tip_text
endfunc



; Sets a standard Options ToolTip and records its text for use while Control
; is held. Controls without ini comments display this text in the custom tip.
;
func SetOptionPlainTip($control, $tip_text)
	$tip_text &= $MSG_LF & $comment_info_tip
	GUICtrlSetTip($control, $tip_text)
	RegisterOptionTip($control, "", $tip_text)
endfunc



; Shows the hovered Options tip beside the pointer while Control key is down.
; The ini comment replaces the standard tip (when available). Native tips return
; on release. Returns true when the Options tab handled Control.
;
func PollOptionCommentTips()
	if $current_tab <> $OPTIONS_TAB then
		RestoreOptionBlankedTips()
		$option_ctrl_down = false
		return false
	endif
	local $down = _IsPressed($VK_CONTROL)
	if not $down and not $option_ctrl_down then return true
	if not WinActive($GUI_configeditor) then
		RestoreOptionBlankedTips()
		$option_ctrl_down = false
		return false
	endif
	if $down <> $option_ctrl_down then
		$option_ctrl_down = $down
		if $down then
			$option_comments = LoadCommentsInfo()
			local $mail_comments = LoadCommentsInfo("mail")
			for $mail_key in MapKeys($mail_comments)
				$option_comments[$mail_key] = $mail_comments[$mail_key]
			next
		else
			RestoreOptionBlankedTips()
			return true
		endif
	endif
	if not $option_ctrl_down then return true
	local $info = GUIGetCursorInfo($GUI_configeditor)
	local $hovered = 0
	if IsArray($info) then $hovered = $info[4]
	local $target = 0
	local $text = ""
	if $hovered <> 0 then
		for $i = 1 to $option_tip_count
			if $option_tip_table[$i][0] = $hovered then
				$target = $hovered
				$text = $option_tip_table[$i][2]
				if $option_tip_table[$i][1] <> "" and MapExists($option_comments, $option_tip_table[$i][1]) then
					$text = $option_comments[$option_tip_table[$i][1]]
				endif
				exitloop
			endif
		next
	endif
	if $target <> 0 and not OptionTipBlanked($target) then
		for $i = 1 to $option_tip_count
			if $option_tip_table[$i][0] = $target then
				BlankOptionTip($target, $option_tip_table[$i][2])
				exitloop
			endif
		next
	endif
	if $target <> 0 then
		if $option_popup_for <> $target then
			local $mouse = MouseGetPos()
			ToolTip($text, $mouse[0] + 16, $mouse[1] + 16, Default, Default, $TIP_FORCEVISIBLE)
			$option_popup_for = $target
		endif
	else
		if $option_popup_for <> 0 and $hovered <> 0 then
			ToolTip("")
			$option_popup_for = 0
		endif
	endif
	return true
endfunc



; Notes one blanked Options control with its standard ToolTip and clears the
; visible ToolTip. The standard ToolTip returns when Control is released.
;
func BlankOptionTip($control, $tip_text)
	$option_blanked_count += 1
	if $option_blanked_count > UBound($option_blanked_table)-1 then ReDim $option_blanked_table[$option_blanked_count+32][2]
	$option_blanked_table[$option_blanked_count][0] = $control
	$option_blanked_table[$option_blanked_count][1] = $tip_text
	GUICtrlSetTip($control, "")
endfunc



; Reports if one Options control is already blanked. Takes the control number.
;
func OptionTipBlanked($control)
	for $i = 1 to $option_blanked_count
		if $option_blanked_table[$i][0] = $control then return true
	next
	return false
endfunc



; Restores every blanked Options ToolTip and clears any comment popup.
; Runs on Control release or when leaving the Options tab.
;
func RestoreOptionBlankedTips()
	for $i = 1 to $option_blanked_count
		GUICtrlSetTip($option_blanked_table[$i][0], $option_blanked_table[$i][1])
	next
	$option_blanked_count = 0
	if $option_popup_for <> 0 then
		ToolTip("")
		$option_popup_for = 0
	endif
endfunc



; Adds the plural ending to one unit name unless the count is exactly one.
; Takes the count and the singular name. Returns the unit string.
;
func PluralUnit($count, $unit)
	if $count = 1 then return $unit
	return $unit & "s"
endfunc



; Returns whole days, weeks, calendar months and years between today and one
; date, plus the smaller units remaining after each larger unit.
;
func BetweenDateParts($date)
	local $today = _NowCalcDate()
	local $start_date = $today
	local $end_date = $date
	if _DateDiff("D", $today, $date) < 0 then
		$start_date = $date
		$end_date = $today
	endif
	local $parts[9]
	$parts[$BETWEEN_TOTAL_DAYS] = _DateDiff("D", $start_date, $end_date)
	$parts[$BETWEEN_WHOLE_WEEKS] = Int($parts[$BETWEEN_TOTAL_DAYS]/$DAYS_PER_WEEK)
	$parts[$BETWEEN_LEFT_DAYS] = Mod($parts[$BETWEEN_TOTAL_DAYS], $DAYS_PER_WEEK)
	$parts[$BETWEEN_TOTAL_MONTHS] = _DateDiff("M", $start_date, $end_date)
	local $after_total_months = _DateAdd("M", $parts[$BETWEEN_TOTAL_MONTHS], $start_date)
	local $days_after_months = _DateDiff("D", $after_total_months, $end_date)
	$parts[$BETWEEN_MONTH_WEEKS] = Int($days_after_months/$DAYS_PER_WEEK)
	$parts[$BETWEEN_MONTH_LEFT_DAYS] = Mod($days_after_months, $DAYS_PER_WEEK)
	$parts[$BETWEEN_WHOLE_YEARS] = _DateDiff("Y", $start_date, $end_date)
	local $after_years = _DateAdd("Y", $parts[$BETWEEN_WHOLE_YEARS], $start_date)
	if _DateDiff("Y", $start_date, $after_years) < $parts[$BETWEEN_WHOLE_YEARS] then $after_years = _DateAdd("D", 1, $after_years)
	$parts[$BETWEEN_LEFT_MONTHS] = _DateDiff("M", $after_years, $end_date)
	local $after_months = _DateAdd("M", $parts[$BETWEEN_LEFT_MONTHS], $after_years)
	$parts[$BETWEEN_MONTH_DAYS] = _DateDiff("D", $after_months, $end_date)
	return $parts
endfunc



; Joins nonzero calendar units into a readable interval phrase.
; When all counts are zero, returns zero in the smallest unit supplied.
;
func FormatBetweenParts($counts, $names)
	local $phrases[UBound($counts)]
	local $used = 0
	for $i = 0 to UBound($counts)-1
		if not $counts[$i] then continueloop
		$phrases[$used] = $counts[$i] & " " & PluralUnit($counts[$i], $names[$i])
		$used += 1
	next
	if not $used then return "0 " & PluralUnit(0, $names[UBound($names)-1])
	local $result = $phrases[0]
	for $i = 1 to $used-1
		if $i = $used-1 then
			$result &= " and "
		else
			$result &= ", "
		endif
		$result &= $phrases[$i]
	next
	return $result
endfunc



; Returns English words for a non-negative whole count used by a tooltip macro.
; Large counts are assembled from the same smaller word forms.
;
func BetweenCountWords($count)
	local $ones[20] = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", _
					"eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
	local $tens[10] = ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]
	local $result = ""
	if $count < 20 then return $ones[$count]
	if $count < 100 then
		$result = $tens[Int($count/10)]
		if Mod($count, 10) then $result &= "-" & BetweenCountWords(Mod($count, 10))
		return $result
	endif
	if $count < 1000 then
		$result = BetweenCountWords(Int($count/100)) & " hundred"
		if Mod($count, 100) then $result &= " and " & BetweenCountWords(Mod($count, 100))
		return $result
	endif
	if $count < 1000000 then
		$result = BetweenCountWords(Int($count/1000)) & " thousand"
		if Mod($count, 1000) then $result &= " " & BetweenCountWords(Mod($count, 1000))
		return $result
	endif
	$result = BetweenCountWords(Int($count/1000000)) & " million"
	if Mod($count, 1000000) then $result &= " " & BetweenCountWords(Mod($count, 1000000))
	return $result
endfunc



; Returns one distance phrase or count from the shared Between Days format
; index. The main calendar tip includes units; single-unit macros omit them.
;
func FormatBetweenDays($format_index, $parts, $for_macro=false)
	local $days = $parts[$BETWEEN_TOTAL_DAYS]
	local $weeks = 0, $months = 0, $years = 0
	switch $format_index
		case $BETWEEN_DAYS
			if $for_macro then return BetweenCountWords($days)
			return $days & " " & PluralUnit($days, "day")
		case $BETWEEN_WEEKS
			$weeks = Round($days/$DAYS_PER_WEEK, 2)
			if $for_macro then return $weeks
			return $weeks & " " & PluralUnit($weeks, "week")
		case $BETWEEN_WEEKS_DAYS
			$weeks = $parts[$BETWEEN_WHOLE_WEEKS]
			local $week_counts[2] = [$weeks, $parts[$BETWEEN_LEFT_DAYS]]
			local $week_names[2] = ["week", "day"]
			return FormatBetweenParts($week_counts, $week_names)
		case $BETWEEN_MONTHS
			$months = $parts[$BETWEEN_TOTAL_MONTHS]
			if $for_macro then return BetweenCountWords($months)
			return $months & " " & PluralUnit($months, "month")
		case $BETWEEN_MONTHS_WEEKS
			local $month_week_counts[2] = [$parts[$BETWEEN_TOTAL_MONTHS], $parts[$BETWEEN_MONTH_WEEKS]]
			local $month_week_names[2] = ["month", "week"]
			return FormatBetweenParts($month_week_counts, $month_week_names)
		case $BETWEEN_MONTHS_WEEKS_DAYS
			local $month_day_counts[3] = [$parts[$BETWEEN_TOTAL_MONTHS], $parts[$BETWEEN_MONTH_WEEKS], $parts[$BETWEEN_MONTH_LEFT_DAYS]]
			local $month_day_names[3] = ["month", "week", "day"]
			return FormatBetweenParts($month_day_counts, $month_day_names)
		case $BETWEEN_YEARS
			$years = $parts[$BETWEEN_WHOLE_YEARS]
			if $for_macro then
				local $year_words = BetweenCountWords($years)
				return StringUpper(StringLeft($year_words, 1)) & StringTrimLeft($year_words, 1)
			endif
			return $years & " " & PluralUnit($years, "year")
		case $BETWEEN_YEARS_MONTHS
			local $year_month_counts[2] = [$parts[$BETWEEN_WHOLE_YEARS], $parts[$BETWEEN_LEFT_MONTHS]]
			local $year_month_names[2] = ["year", "month"]
			return FormatBetweenParts($year_month_counts, $year_month_names)
		case $BETWEEN_YEARS_MONTHS_WEEKS
			local $year_week_counts[3] = [$parts[$BETWEEN_WHOLE_YEARS], $parts[$BETWEEN_LEFT_MONTHS], Int($parts[$BETWEEN_MONTH_DAYS]/$DAYS_PER_WEEK)]
			local $year_week_names[3] = ["year", "month", "week"]
			return FormatBetweenParts($year_week_counts, $year_week_names)
		case $BETWEEN_YEARS_MONTHS_WEEKS_DAYS
			local $year_full_counts[4] = [$parts[$BETWEEN_WHOLE_YEARS], $parts[$BETWEEN_LEFT_MONTHS], _
				Int($parts[$BETWEEN_MONTH_DAYS]/$DAYS_PER_WEEK), Mod($parts[$BETWEEN_MONTH_DAYS], $DAYS_PER_WEEK)]
			local $year_full_names[4] = ["year", "month", "week", "day"]
			return FormatBetweenParts($year_full_counts, $year_full_names)
	endswitch
	return ""
endfunc



; Renders the distance from today to one yyyy/mm/dd date in the chosen
; Between Days format, followed by one random valid line from the text file.
; Each time you hover over a date, even the same date, you get a new "message".
;
func CalendarDateTipText($date)
	local $parts = BetweenDateParts($date)
	local $format_index = $BETWEEN_DAYS
	local $selected = KeyBindIniRead($ini_path, $my_name, "between_date_format", "days")
	for $i = 0 to UBound($between_formats)-1
		if $selected = $between_formats[$i][$BETWEEN_LABEL] then $format_index = $i
	next
	local $ending = " from NOW"
	local $is_past = _DateDiff("D", _NowCalcDate(), $date) < 0
	if $is_past then $ending = " ago"
	local $tip = FormatBetweenDays($format_index, $parts) & $ending
	local $extra_line = GetBetweenDaysExtraTip($parts, $is_past)
	if $extra_line <> "" then $tip &= @LF & $extra_line
	return $tip
endfunc




; Returns true when every @macro in one tooltip line belongs to the shared
; Between Days list. Blank lines and comment lines are valid file content.
;
func BetweenLineValid($line)
	local $trimmed = StringStripWS($line, $STR_STRIP_ENDS)
	if $trimmed = "" or StringLeft($trimmed, 1) = ";" or StringLeft($trimmed, 1) = "#" then return true
	local $tokens = StringRegExp($line, "@[A-Za-z][A-Za-z0-9_]*", $STR_REGEXPARRAYGLOBALMATCH)
	if not IsArray($tokens) then return true
	for $i = 0 to UBound($tokens)-1
		local $allowed = false
		for $j = 0 to UBound($between_formats)-1
			if $tokens[$i] = $between_formats[$j][$BETWEEN_MACRO] then $allowed = true
		next
		if not $allowed then return false
	next
	return true
endfunc



; Returns one random valid line from BetweenDays.txt for a past or future
; date with its distance macros expanded, or blank when no line qualifies.
;
func GetBetweenDaysExtraTip($parts, $is_past)
	local $file_path = $data_dir & "\BetweenDays.txt"
	if not FileExists($file_path) and FileExists(@ScriptDir & "\BetweenDays.txt") then
		$file_path = @ScriptDir & "\BetweenDays.txt"
	endif
	if not FileExists($file_path) then return ""

	local $raw_lines = FileReadToArray($file_path)
	if @error or not IsArray($raw_lines) then return ""

	local $valid_lines[1] = [0]
	for $i = 0 to UBound($raw_lines)-1
		local $trimmed = StringStripWS($raw_lines[$i], $STR_STRIP_ENDS)
		if $trimmed = "" then continueloop
		if StringLeft($trimmed, 1) = ";" or StringLeft($trimmed, 1) = "#" then continueloop
		if not BetweenLineValid($trimmed) then continueloop
		local $prefix = StringLeft($trimmed, 1)
		if $prefix = "-" and not $is_past then continueloop
		if $prefix = "+" and $is_past then continueloop
		if $prefix = "-" or $prefix = "+" then $trimmed = StringStripWS(StringTrimLeft($trimmed, 1), $STR_STRIP_ENDS)
		if $trimmed = "" then continueloop
		ArrayAdd($valid_lines, $trimmed)
	next

	if $valid_lines[0] < 1 then return ""

	local $chosen_line = $valid_lines[Random(1, $valid_lines[0], 1)]
	local $unit_formats[4] = [$BETWEEN_DAYS, $BETWEEN_WEEKS, $BETWEEN_MONTHS, $BETWEEN_YEARS]
	local $unit_names[4] = ["day", "week", "month", "year"]
	for $i = 0 to UBound($unit_formats)-1
		local $format_index = $unit_formats[$i]
		local $count = 0
		switch $format_index
			case $BETWEEN_DAYS
				$count = $parts[$BETWEEN_TOTAL_DAYS]
			case $BETWEEN_WEEKS
				$count = Round($parts[$BETWEEN_TOTAL_DAYS]/$DAYS_PER_WEEK, 2)
			case $BETWEEN_MONTHS
				$count = $parts[$BETWEEN_TOTAL_MONTHS]
			case $BETWEEN_YEARS
				$count = $parts[$BETWEEN_WHOLE_YEARS]
		endswitch
		$chosen_line = StringReplace($chosen_line, $between_formats[$format_index][$BETWEEN_MACRO] & " " & $unit_names[$i] & "[s]", _
			FormatBetweenDays($format_index, $parts, true) & " " & PluralUnit($count, $unit_names[$i]), 0, $STR_NOCASESENSEBASIC)
	next
	for $i = UBound($between_formats)-1 to 0 step -1
		$chosen_line = StringReplace($chosen_line, $between_formats[$i][$BETWEEN_MACRO], FormatBetweenDays($i, $parts, true), 0, $STR_NOCASESENSEBASIC)
	next
	return StringReplace($chosen_line, "\n", @LF)
endfunc



; Returns the yyyy/mm/dd date under the cursor in one schedules calendar, or
; "" when the cursor sits on no date. Takes the calendar control and the GUI
; client cursor position.
;
func CalendarHitDate($picker, $mouse_x, $mouse_y)
	local $pos = ControlGetPos($GUI_configeditor, "", $picker)
	if not IsArray($pos) then return ""
	local $hit = _GUICtrlMonthCal_HitTest(GUICtrlGetHandle($picker), $mouse_x-$pos[0], $mouse_y-$pos[1])
	if DllStructGetData($hit, "Hit") <> $MCHT_CALENDARDATE then return ""
	return DllStructGetData($hit, "Year") & "/" & StringFormat("%02d", DllStructGetData($hit, "Month")) & "/" & StringFormat("%02d", DllStructGetData($hit, "Day"))
endfunc



; Shows the distance from today beside the pointer when hovering a schedules
; calendar date, hiding it when the editor loses focus or the pointer leaves
; the date. Runs from the main loop on the Schedules tab.
;
func PollCalendarDateTip()
	if $current_tab <> $SCHEDULES_TAB or not WinActive($GUI_configeditor) then
		if $calendar_tip_for <> "" then
			ToolTip("")
			$calendar_tip_for = ""
		endif
		return false
	endif
	local $info = GUIGetCursorInfo($GUI_configeditor)
	local $hovered = 0
	if IsArray($info) then $hovered = $info[4]
	local $date = ""
	if $hovered <> 0 then
		for $i = 0 to UBound($calendar_date_pickers)-1
			if $hovered = $calendar_date_pickers[$i] then
				$date = CalendarHitDate($calendar_date_pickers[$i], $info[0], $info[1])
				exitloop
			endif
		next
	endif
	if $date = "" then
		if $calendar_tip_for <> "" then
			ToolTip("")
			$calendar_tip_for = ""
		endif
		return true
	endif
	if $date <> $calendar_tip_for then
		$calendar_tip_for = $date
		local $mouse = MouseGetPos()
		ToolTip(CalendarDateTipText($date), $mouse[0] + 16, $mouse[1] + 16)
	endif
	return true
endfunc



func SaveOptionControl()
	SaveOptionControlByID(@GUI_CtrlID)
endfunc



; Builds the start-with-Windows checkbox context menu once and refreshes its
; admin label. Used when the option is saved or toggled.
;
func RefreshStartWithWindowsContextMenu()

	if not @Compiled then return

	if not $context_start_with_windows then
		$context_start_with_windows = GUICtrlCreateContextMenu($check_start_with_windows)
		local $admin_rights = "Give KeyBind.exe admin rights"
		$context_start_with_windows_item = GUICtrlCreateMenuItem($admin_rights, $context_start_with_windows)
		GUICtrlSetOnEvent($context_start_with_windows_item, "ToggleKeyBindAdminRights")
	endif

	if IsExeRunAsAdmin() then
		GUICtrlSetData($context_start_with_windows_item, "Strip admin rights from KeyBind.exe")
	else
		GUICtrlSetData($context_start_with_windows_item, $admin_rights)
	endif
endfunc



; Adds or strips the always-run-as-admin layer on the exe and refreshes the
; menu. Used by the start-with-Windows context item.
;
func ToggleKeyBindAdminRights()
	local $was_admin = IsExeRunAsAdmin()
	local $changed = false

	if $was_admin then
		$changed = StripRunAsAdminLayer()
	else
		$changed = SetRunAsAdminLayer()
	endif

	RefreshStartWithWindowsContextMenu()

	if not $changed or IsExeRunAsAdmin() = $was_admin then
		local $message = "Windows could not set KeyBind.exe to always start as administrator."
		if $was_admin then $message = "Windows could not remove KeyBind.exe's administrator setting." & @LF & "Use Windows properties dialog, instead."
		UserDialog($my_name, $message, $USER_DIALOG_OK)
		return false
	endif

	local $success_message = "KeyBind.exe is now set to always start as administrator."

	if $was_admin then
		$success_message = "KeyBind.exe is no longer set to always start as administrator."
		if StartupTaskExists() then $success_message &= @LF & "Your admin startup task is unaffected."
	endif

	UserDialog($my_name, $success_message, $USER_DIALOG_OK, default, default, 10)
	return true
endfunc



; Updates invalid Options drafts when their text or warning color changes.
; Reads option_controls, notification_sounds, warning_color and input text.
; Returns nothing and writes no preferences. Parameter-only sounds use their
; shared validator; Define and Web Search URLs use DefineUrlValid(). Valid
; inputs use OPTION_VALID_BACKGROUND. Called during sound row creation,
; sound edits and warning-color selection; unrelated controls are skipped.
func RefreshOptionWarningColors()
	for $i = 1 to $option_control_count
		local $key = $option_controls[$i][1]
		local $row = InArray2D($notification_sounds, $key, $NOTIFICATION_KEY)
		local $valid = true
		if $row and $notification_sounds[$row][$NOTIFICATION_KIND] <> $NOTIFICATION_TASK then
			$valid = NotificationSoundValueValid($key, GUICtrlRead($option_controls[$i][0]))
		elseif $key = "speak_task_define_url" or $key = "web_search_url" then
			$valid = DefineUrlValid(GUICtrlRead($option_controls[$i][0]))
		else
			continueloop
		endif
		local $background = $OPTION_VALID_BACKGROUND
		if not $valid then $background = $warning_color
		GUICtrlSetBkColor($option_controls[$i][0], $background)
	next
endfunc


; Saves the option control with one id back to the ini and applies it live.
; Used as the change handler for all option rows.
;
func SaveOptionControlByID($control)

	StashPathPrevious($control)
	StashOptionToggle($control)
	for $i = 1 to $option_control_count
		if $option_controls[$i][0] <> $control then continueloop

		if $option_controls[$i][1] = "start_with_windows" then
			CheckStartupLink(GUICtrlRead($control))
			GUICtrlSetState($control, $start_with_windows)
			RefreshStartWithWindowsContextMenu()
			return true
		endif

		if $option_controls[$i][1] = "listview_notify_ontime" or $option_controls[$i][1] = "listview_notify_offtime" or $option_controls[$i][1] = "listview_notify_repeat" then
			local $alert_value = GUICtrlRead($control)
			local $minimum = 1
			if $option_controls[$i][1] = "listview_notify_offtime" then $minimum = 0
			if not StringIsDigit($alert_value) or Number($alert_value) < $minimum or Number($alert_value) > $LIST_VIEW_NOTIFY_PREF_MAX then return true
			IniWrite($ini_path, $my_name, $option_controls[$i][1], Int($alert_value))
			ApplyOptionValue($option_controls[$i][1], Int($alert_value))
			return true
		endif

		if $option_controls[$i][1] = "server_uses_tokens" or $option_controls[$i][1] = "server_secure" then
			local $security_key = $option_controls[$i][1], $security_value = GUICtrlRead($control)
			local $current_security = $security_key = "server_uses_tokens" ? $server_uses_tokens : $server_secure
			if $security_value = $OFF and $current_security = $ON then
				local $title = "Disable KeyBind server Security Token?", $disable_label = "Disable security token"
				local $warning = "WARNING: The KeyBind server can execute Tasks and change enabled states in your configuration." & $MSG_LF & $MSG_LF
				if $security_key = "server_uses_tokens" then
					$warning &= "Without a security token, any program on this computer that can reach the port can submit requests without knowing a secret." & $MSG_LF & _
						"A program can forge the Host and Origin headers. Loopback access is not authentication." & $MSG_LF & $MSG_LF & _
						"Host and Origin checks block other web pages only while Origin checking is enabled. With both protections disabled, web pages can submit Tasks." & $MSG_LF & _
						"Disable the token only if you accept this loss of protection. Reopen reports after changing this setting."
				else
					$title = "Disable KeyBind server Origin Checking?"
					$disable_label = "Disable Origin checking"
					$warning &= "Without Host and Origin checks, browser pages from any address can submit requests and read responses if they know the token, when enabled." & $MSG_LF & _
						"The security token becomes the only authentication check." & $MSG_LF & $MSG_LF & _
						"With both Origin checking and the security token disabled, any web page that can reach the listener can execute Tasks with KeyBind's permissions." & $MSG_LF & _
						"Disable Origin checking only if you accept this loss of protection. This change takes effect immediately."
				endif
				local $choices[3] = [2, $disable_label, "Cancel"]
				local $choice = UserDialog($title, $warning, $choices, default, default, 0, true, true, false, _
					$HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, $ini_path, $my_name, true, true, "shell32.dll", -220, $GUI_configeditor, 2, _
					"Remember my choice; do not show this warning again.")
				if $choice <> 1 then
					GUICtrlSetState($control, $current_security)
					return true
				endif
			endif
			if IniWrite($ini_path, $my_name, $security_key, $security_value = $ON ? "true" : "false") then
				ApplyOptionValue($security_key, $security_value)
			else
				GUICtrlSetState($control, $current_security)
			endif
			return true
		endif

		if $option_controls[$i][1] = "server_keep_alive" then
			if not ServerSetKeepAlive(GUICtrlRead($control)) then
				SetServerOptionState()
				return true
			endif
			IniWrite($ini_path, $my_name, "server_keep_alive", GUICtrlRead($control))
			return true
		endif

		if $option_controls[$i][1] = "server_port" then
			if not ServerSetPort(GUICtrlRead($control)) then return true
			IniWrite($ini_path, $my_name, "server_port", $server_port)
			return true
		endif

		if $option_controls[$i][1] = "hover_sensitivity" then
			local $hover_value = GUICtrlRead($hover_sensitivity_controls[1])
			if $hover_value = "" or Int($hover_value) < 1 or Int($hover_value) > 10 then return true
			IniWrite($ini_path, $my_name, "hover_sensitivity", $hover_value)
			ApplyOptionValue("hover_sensitivity", $hover_value)
			return true
		endif

		if $option_controls[$i][1] = "countdown_corner_radius" then
			local $radius_value = GUICtrlRead($countdown_corner_controls[1])
			if not StringIsDigit($radius_value) or Number($radius_value) > $COUNTDOWN_MINI_HEIGHT/2 then return true
			IniWrite($ini_path, $my_name, "countdown_corner_radius", Int($radius_value))
			ApplyOptionValue("countdown_corner_radius", Int($radius_value))
			return true
		endif

		if $option_controls[$i][1] = "countdown_transparency" then
			local $transparency_value = GUICtrlRead($countdown_transparency_controls[1])
			if $transparency_value = "" or not StringIsDigit($transparency_value) or Int($transparency_value) > $COUNTDOWN_TRANSPARENCY_MAX then return true
			IniWrite($ini_path, $my_name, "countdown_transparency", Int($transparency_value))
			ApplyOptionValue("countdown_transparency", Int($transparency_value))
			return true
		endif

		if $option_controls[$i][1] = "max_clipboard_slots" then
			local $slots_value = GUICtrlRead($clip_slots_controls[1])
			if $slots_value = "" or Int($slots_value) < 1 or Int($slots_value) > 1000 then return true
			IniWrite($ini_path, $my_name, "max_clipboard_slots", $slots_value)
			ApplyOptionValue("max_clipboard_slots", $slots_value)
			return true
		endif

		if $option_controls[$i][1] = "smtp_server" or $option_controls[$i][1] = "from_name" or $option_controls[$i][1] = "from_address" or $option_controls[$i][1] = "to_address" then
			local $mail_value = GUICtrlRead($control)
			if $mail_value == MailReadSecret($option_controls[$i][1]) then return true
			return MailSaveValue($option_controls[$i][1], $mail_value)
		endif

		if StringRegExp($option_controls[$i][1], "^hiit_default_(total|work|rest|get_ready)_time$") then
			local $hiit_setting = "KeyBind(" & $option_controls[$i][1] & "|" & GUICtrlRead($control) & ")"
			return KeyBindCommand($hiit_setting)
		endif
		local $sound_row = InArray2D($notification_sounds, $option_controls[$i][1], $NOTIFICATION_KEY)
		if $sound_row then
			local $sound_value = GUICtrlRead($control)
			RefreshOptionWarningColors()
			SaveNotificationSound($option_controls[$i][1], $sound_value)
			return true
		endif

		if $option_controls[$i][1] = "keybind_volume" then
			local $volume_value = GUICtrlRead($keybind_volume_controls[1])
			if $volume_value = "" or not StringIsDigit($volume_value) or Int($volume_value) < 0 or Int($volume_value) > 100 then return true
			IniWrite($ini_path, $my_name, "keybind_volume", Int($volume_value))
			ApplyOptionValue("keybind_volume", Int($volume_value))
			return true
		endif

		if $option_controls[$i][1] = "mail_priority" then
			local $priority_value = StringStripWS(GUICtrlRead($control), $STR_STRIPALL)
			if $priority_value <> "Highest" and $priority_value <> "High" and $priority_value <> "Normal" and $priority_value <> "Low" and $priority_value <> "Lowest" then return true
			IniWrite($ini_path, "mail", "mail_priority", $priority_value)
			return true
		endif

		if $option_controls[$i][1] = "mail_port" then
			local $port_value = GUICtrlRead($input_mail_port)
			if $port_value = "" or not StringIsDigit($port_value) or Int($port_value) < 1 or Int($port_value) > 65535 then return true
			IniWrite($ini_path, "mail", "mail_port", Int($port_value))
			return true
		endif

		if $option_controls[$i][1] = "mail_ssl" then
			IniWriteCheckBoxValue($ini_path, "mail", "mail_ssl", GUICtrlRead($control))
			if GUICtrlRead($control) = $GUI_CHECKED then
				local $ssl_port = GUICtrlRead($input_mail_port)
				if $ssl_port = "" or not StringIsDigit($ssl_port) or Int($ssl_port) = 25 then $ssl_port = 465
				GUICtrlSetData($input_mail_port, Int($ssl_port))
				IniWrite($ini_path, "mail", "mail_port", Int($ssl_port))
			else
				GUICtrlSetData($input_mail_port, 25)
				IniWrite($ini_path, "mail", "mail_port", 25)
			endif
			return true
		endif

		if $option_controls[$i][1] = "sendkey_delay" or $option_controls[$i][1] = "sendkeydown_delay" or $option_controls[$i][1] = "mouse_delay" then
			local $delay_value = GUICtrlRead($control)
			switch $option_controls[$i][1]
				case "sendkey_delay"
					SetSystemDelay($delay_value, $sendkey_delay, "sendkey_delay", "SendKey delay", "SendKeyDelay", false)
				case "sendkeydown_delay"
					SetSystemDelay($delay_value, $sendkeydown_delay, "sendkeydown_delay", "SendKeyDown delay", "SendKeyDownDelay", false)
				case "mouse_delay"
					SetSystemDelay($delay_value, $mouse_delay, "mouse_delay", "Mouse click delay", "MouseClickDelay", false)
			endswitch
			return true
		endif

		if $option_controls[$i][1] = "block_time" then
			local $block_value = GUICtrlRead($control)
			if $block_value = "" or not StringIsDigit($block_value) or Int($block_value) < 0 or Int($block_value) > 60000 then return true
			IniWrite($ini_path, $my_name, "block_time", Int($block_value))
			ApplyOptionValue("block_time", Int($block_value))
			return true
		endif

		if $option_controls[$i][1] = "max_log_size" then
			local $log_value = StringStripWS(GUICtrlRead($control), $STR_STRIP_ENDS)
			if not StringRegExp($log_value, "^\d+(\.\d+)?$") or Number($log_value) < 0 then return true
			IniWrite($ini_path, $my_name, "max_log_size", Number($log_value))
			ApplyOptionValue("max_log_size", Number($log_value))
			return true
		endif

		if $option_controls[$i][1] = "max_history_file" then
			local $history_value = StringStripWS(GUICtrlRead($control), $STR_STRIP_ENDS)
			if not StringRegExp($history_value, "^\d+(\.\d+)?$") or Number($history_value) < $RUN_HISTORY_MIN_MIB then return true
			IniWrite($ini_path, $my_name, "max_history_file", Number($history_value))
			ApplyOptionValue("max_history_file", Number($history_value))
			return true
		endif

		if $option_controls[$i][1] = "speech_default_volume" then
			local $voice_volume = GUICtrlRead($control)
			if $voice_volume = "" or not StringIsDigit($voice_volume) or Int($voice_volume) < 0 or Int($voice_volume) > 100 then return true
			IniWrite($ini_path, $my_name, "speech_default_volume", Int($voice_volume))
			ApplyOptionValue("speech_default_volume", Int($voice_volume))
			return true
		endif

		if $option_controls[$i][1] = "speech_default_rate" then
			local $voice_rate = StringStripWS(GUICtrlRead($control), $STR_STRIP_ENDS)
			if not StringRegExp($voice_rate, "^-?\d+$") or Int($voice_rate) < -10 or Int($voice_rate) > 10 then return true
			IniWrite($ini_path, $my_name, "speech_default_rate", Int($voice_rate))
			ApplyOptionValue("speech_default_rate", Int($voice_rate))
			return true
		endif

		if $option_controls[$i][1] = "record_settle_ms" or $option_controls[$i][1] = "record_click_ms" or $option_controls[$i][1] = "record_stoplag_ms" then
			local $record_ms = GUICtrlRead($control)
			if $record_ms = "" or not StringIsDigit($record_ms) or Int($record_ms) < 0 or Int($record_ms) > 10000 then return true
			IniWrite($ini_path, $my_name, $option_controls[$i][1], Int($record_ms))
			ApplyOptionValue($option_controls[$i][1], Int($record_ms))
			return true
		endif

		if $option_controls[$i][1] = "record_min_pause_ms" then
			local $pause_ms = GUICtrlRead($control)
			if $pause_ms = "" or not StringIsDigit($pause_ms) or Int($pause_ms) < 0 or Int($pause_ms) > 120000 then return true
			IniWrite($ini_path, $my_name, "record_min_pause_ms", Int($pause_ms))
			ApplyOptionValue("record_min_pause_ms", Int($pause_ms))
			return true
		endif

		if $option_controls[$i][1] = "record_jitter_px" or $option_controls[$i][1] = "record_drag_px" then
			local $record_px = GUICtrlRead($control)
			if $record_px = "" or not StringIsDigit($record_px) or Int($record_px) < 0 or Int($record_px) > 500 then return true
			IniWrite($ini_path, $my_name, $option_controls[$i][1], Int($record_px))
			ApplyOptionValue($option_controls[$i][1], Int($record_px))
			return true
		endif

		if $option_controls[$i][1] = "record_max_events" then
			local $max_events = GUICtrlRead($control)
			if $max_events = "" or not StringIsDigit($max_events) or Int($max_events) < 100 or Int($max_events) > 100000 then return true
			IniWrite($ini_path, $my_name, "record_max_events", Int($max_events))
			ApplyOptionValue("record_max_events", Int($max_events))
			return true
		endif

		if $option_controls[$i][1] = "editor" or $option_controls[$i][1] = "scripts_dir" or $option_controls[$i][1] = "info_file" or _
				$option_controls[$i][1] = "color_report_file" or $option_controls[$i][1] = "date_format" or $option_controls[$i][1] = "debug_log" or _
				$option_controls[$i][1] = "server_log" then
			local $path_value = StringStripWS(GUICtrlRead($control), $STR_STRIP_ENDS)
			if $path_value = "" then return true
			IniWrite($ini_path, $my_name, $option_controls[$i][1], $path_value)
			ApplyOptionValue($option_controls[$i][1], $path_value)
			return true
		endif

		if $option_controls[$i][1] = "mail_user" or $option_controls[$i][1] = "mail_pass" then
			local $secret_value = GUICtrlRead($control)
			if $secret_value == MailReadSecret($option_controls[$i][1]) then return true
			return MailSaveValue($option_controls[$i][1], $secret_value, true)
		endif

		if $option_controls[$i][1] = "speak_task_define_url" or $option_controls[$i][1] = "web_search_url" then
			local $lookup_value = GUICtrlRead($control)
			local $lookup_text = LookupUrlText($lookup_value)
			if $lookup_text <> $lookup_value then GUICtrlSetData($control, $lookup_text)
			if not DefineUrlValid($lookup_text) then
				GUICtrlSetBkColor($control, $warning_color)
				return true
			endif
			GUICtrlSetBkColor($control, $OPTION_VALID_BACKGROUND)
		endif

		if $option_controls[$i][1] = "debug_level" or $option_controls[$i][1] = "server_debug_level" then
			local $debug_value = GUICtrlRead($control)
			if $debug_value = "off" then $debug_value = 0
			IniWrite($ini_path, $my_name, $option_controls[$i][1], $debug_value)
		elseif $option_controls[$i][2] = $OPTION_CHECKBOX then
			IniWriteCheckBoxValue($ini_path, $my_name, $option_controls[$i][1], GUICtrlRead($control))
		else
			IniWrite($ini_path, $my_name, $option_controls[$i][1], GUICtrlRead($control))
		endif

		ApplyOptionValue($option_controls[$i][1], GUICtrlRead($control))
		if $option_controls[$i][1] = "between_date_format" then $calendar_tip_for = ""
		return true
	next

	return false
endfunc



; Applies the global notification choice to Options and all open ListViews.
; Reads listview_notify, option_tip_table and list_viewers; sets both mode
; labels and the On/Off/Repeat controls enabled or disabled, synchronizes
; notification checkboxes and cancels active flashes when disabled. Returns
; true; writes no preferences. Creation and saved checkbox changes call this.
func SetListViewNotifyState()
	local $state = $GUI_DISABLE
	if $listview_notify = $ON then $state = $GUI_ENABLE
	if $configeditor_open then
		local $prefix = "listview_notify_"
		for $index = 1 to $option_tip_count
			if StringLeft($option_tip_table[$index][1], StringLen($prefix)) = $prefix then GUICtrlSetState($option_tip_table[$index][0], $state)
		next
		if $check_listview_notify then GUICtrlSetState($check_listview_notify, $listview_notify)
	endif
	for $key in MapKeys($list_viewers)
		local $viewer = $list_viewers[$key]
		if $viewer["notify"] then GUICtrlSetState($viewer["notify"], $listview_notify)
		if $listview_notify = $OFF then StopListViewerFlash($viewer["window"])
	next
	return true
endfunc


; Chooses the next alert method for live ListView source changes.
; Reads listview_notify_type and LIST_VIEW_NOTIFY_TYPES; writes the shared
; mode label, then SaveOptionControlByID() saves [KeyBind] listview_notify_type
; and applies its live global. Returns that save function's true/false result.
; Either touching label calls this once per click; no ListView is opened.
func CycleListViewAlertType()
	if $listview_notify <> $ON then return false
	local $next_type = Mod($listview_notify_type+1, UBound($LIST_VIEW_NOTIFY_TYPES))
	GUICtrlSetData($label_listview_alert_type, $LIST_VIEW_NOTIFY_TYPES[$next_type])
	return SaveOptionControlByID($label_listview_alert_type)
endfunc


; Keeps an open Options checkbox consistent with an applied setting.
; Reads configeditor_open and option_controls. Accepts an INI key and an
; ON/OFF state or boolean command word. Returns true if a registered checkbox
; matches, false for a closed editor, invalid value or absent checkbox. Sets
; only matching checkbox states; sends no click event and writes no setting.
func SyncOptionCheckbox($ini_key, $value)
	if not $configeditor_open then return false
	local $state = $value
	if $state <> $ON and $state <> $OFF then $state = ParseCommandBool($value)
	if $state <> $ON and $state <> $OFF then return false
	local $matched = false
	for $index = 1 to $option_control_count
		if $option_controls[$index][1] <> $ini_key or $option_controls[$index][2] <> $OPTION_CHECKBOX then continueloop
		GUICtrlSetState($option_controls[$index][0], $state)
		$matched = true
	next
	return $matched
endfunc


; Applies a saved option to its live state. Reads globals for the named
; option; Options and KeyBind() supply its saved value. The four server
; switches return true after applying, or false if required startup fails;
; their saved preference and assigned state remain on startup failure.
; Other cases retain their existing return values. Writes no preference
; for these server switches; their callers save before applying.
func ApplyOptionValue($ini_key, $value)

	SyncOptionCheckbox($ini_key, $value)
	switch $ini_key
		case "capslock_info"
			if $capslock_info = $value then return
			if $suspended = $OFF then UnSetHotKeys()
			if $value = $OFF and $info_tip_showing then DismissWindowInfoTip()
			$capslock_info = $value
			if $suspended = $OFF then SetHotKeys()

		case "listview_notify_ontime"
			$listview_notify_ontime = Int($value)
		case "listview_notify_offtime"
			$listview_notify_offtime = Int($value)
		case "listview_notify_repeat"
			$listview_notify_repeat = Int($value)

		case "listview_notify"
			$listview_notify = $value
			SetListViewNotifyState()

		case "listview_notify_type"
			$listview_notify_type = _ArraySearch($LIST_VIEW_NOTIFY_TYPES, $value)
			if $listview_notify_type < 0 then $listview_notify_type = $LIST_VIEW_NOTIFY_BOTH

		case "keybind_sounds"
			$keybind_sounds = $value
			SetNotificationSoundState()

		case "keybind_volume"
			$keybind_volume = $value

		case "show_runtime"
			$show_runtime = $value
			if $about_open and $launched_time then GUICtrlSetState($launched_time, $show_runtime = $ON ? $GUI_SHOW : $GUI_HIDE)

		case "hiit_default_total_time", "hiit_default_work_time", "hiit_default_rest_time", "hiit_default_get_ready_time", "hiit_default_finish_pips", "hiit_default_pips", "hiit_default_task"
			ReadHIITPreferences()

		case "keep_countdown"
			$keep_countdown = $value

		case "case_sensitive"
			$case_sensitive = $value

		case "persistent_hotkey_window"
			$persistent_hotkey_window = $value

		case "copy_window_info"
			$copy_window_info = $value

		case "task_history"
			$task_history = $value
			SetTaskHistoryVisible($task_history = $ON or $sentinel_orphan_task <> "" or $sentinel_orphan_type_task <> "")

		case "fixed_trigger_delay"
			$fixed_trigger_delay = $value

		case "hover_to_show"
			$hover_to_show = $value
			SetHoverSensitivityState()

		case "hover_sensitivity"
			$hover_sensitivity = Abs(Int($value))

		case "countdown_corner_radius"
			$countdown_corner_radius = Int($value)
			RefreshCountDownAppearance()

		case "countdown_transparency"
			$countdown_transparency = Int($value)
			RefreshCountDownAppearance()

		case "max_clipboard_slots"
			$max_clipboard_slots = Int($value)
			TrimClipSlots()

		case "associate_kc_files"
			$associate_kc_files = $value
			AssociateKCFiles()

		case "always_on_top"
			$always_on_top = $value
			WinSetOnTop($GUI_configeditor, "", A2RBool($always_on_top))

		case "start_with_windows"
			CheckStartupLink($value)

		case "line_feed"
			$line_feed = StringUpper($value)
			$LF = GetLineFeed($line_feed)

		case "server_enabled"
			$server_enabled = $value
			local $enabled_applied = true
			if $server_enabled = $OFF then
				ServerStop()
			elseif $server_always_on = $ON then
				$enabled_applied = ServerStart()
				if not $enabled_applied then DisplayTooltipMessage("KeyBind server could not start on port " & $server_port & ". Check the port in Options.", 5000, $TIP_TITLE)
			endif
			SetServerOptionState()
			RefreshTrayFor("server_enabled")
			return $enabled_applied

		case "server_secure"
			$server_secure = $value
			return true

		case "server_always_on"
			$server_always_on = $value
			local $launch_applied = true
			if $server_enabled = $ON and $server_always_on = $ON then
				ServerSetKeepAlive("on")
				$launch_applied = ServerStart()
				if not $launch_applied then DisplayTooltipMessage("KeyBind server could not start on port " & $server_port & ". Check the port in Options.", 5000, $TIP_TITLE)
			else
				if not ServerSetKeepAlive(KeyBindIniRead($ini_path, $my_name, "server_keep_alive", $SERVER_DEFAULT_MINUTES & "m")) then _
					ServerSetKeepAlive($SERVER_DEFAULT_MINUTES & "m")
			endif
			SetServerOptionState()
			return $launch_applied

		case "server_uses_tokens"
			return ServerSetUsesTokens($value)

		case "server_port"
			ServerSetPort($value)

		case "server_keep_alive"
			ServerSetKeepAlive($value)

		case "usage_monitor"
			$usage_monitor = $value
			UsageSync()

		case "position_saving_method"
			$position_saving_method = StringLower($value)

		case "mouse_pos_scheme"
			$mouse_pos_scheme = $value

		case "low_level_hooks"
			$low_level_hooks = $value
			SyncMouseInput()
			SetNotifyOnHooksState()

		case "use_raw_hooks"
			$use_raw_hooks = $value
			SyncMouseInput()

		case "notify_on_hooks"
			$notify_on_hooks = $value

		case "block_time"
			$block_time = Number($value)

		case "scripts_dir"
			$scripts_dir = DeTokenizeString(FixPathSlashes($value))
			RefreshTrayFor("scripts_dir")

		case "info_file"
			$info_file = DeTokenizeString(FixPathSlashes($value))

		case "color_report_file"
			$color_report_file = DeTokenizeString(FixPathSlashes($value))

		case "debug_log"
			if $value <> "" then $debug_log = DeTokenizeString(FixPathSlashes($value))

		case "server_log"
			$server_log = DeTokenizeString(FixPathSlashes($value))

		case "color_to_clipboard"
			$color_to_clipboard = $value
			RefreshTrayFor("color_to_clipboard")

		case "max_log_size"
			$max_log_size = Number($value)

		case "max_history_file"
			$max_history_file = Number($value)
			TrimRunHistoryFile()

		case "show_entire_history"
			$show_entire_history = $value
			if $GUI_run_history then
				GUICtrlSetState($run_history_entire, $value)
				ToggleRunHistoryEntire()
			endif

		case "speech_default_voice"
			GetSpeechSettings()
			RefreshTrayFor("speech_voice")

		case "speech_default_volume", "speech_default_rate"
			GetSpeechSettings()

		case "idle_ignore"
			LoadIdleIgnore()

		case "debug_level"
			$debug_level = 0

			if $value <> "off" then
				$debug_level = Int($value)
			endif
			SetDebugLogState()
			RefreshTrayFor("debug_level")

		case "server_debug_level"
			$server_debug_level = 0

			if $value <> "off" then
				$server_debug_level = Int($value)
			endif
			SetServerLogState()

		case "editor"
			if $associate_kc_files = $ON then AssociateKCFiles()

		case "record_settle_ms", "record_min_pause_ms", "record_click_ms", "record_stoplag_ms", _
			"record_jitter_px", "record_drag_px", "record_max_events", "record_hotkeys", _
			"record_skip_passwords", "recorder_edit", "record_coords"
			RecorderLoadPrefs()
	endswitch
endfunc



; Prompts for a new abort HotKey and rejects clashes with the abort HotKey.
; Used by the abort HotKey button.
;
func ChooseAbortHotKey()

	local $button = @GUI_CtrlID
	local $old_hotkey = $abort_hotkey
	local $new_hotkey = AddEditHotKey("Abort HotKey:", $old_hotkey, false, true, true)
	if not $new_hotkey then return false

	local $record_hotkey_check = $record_hotkey
	if not $record_hotkey_check then $record_hotkey_check = KeyBindIniRead($ini_path, $my_name, "record_hotkey", "^!#{F9}")

	if $new_hotkey = $record_hotkey_check then
		UserDialog("HotKey Unavailable", "That hotkey is already assigned to Record HotKey. The previous abort hotkey is unchanged.", $USER_DIALOG_OK)
		return false
	endif

	HotKeySet($old_hotkey)

	if not HotKeySet($new_hotkey, "AbortKeyBind") then
		HotKeySet($old_hotkey, "AbortKeyBind")
		UserDialog("HotKey Unavailable", "That hotkey could not be registered. The previous abort hotkey is unchanged.", $USER_DIALOG_OK)
		return false
	endif

	$abort_hotkey = $new_hotkey
	IniWrite($ini_path, $my_name, "abort_hotkey", $abort_hotkey)
	GUICtrlSetTip($button, GetAbortHotKeyTip($abort_hotkey))
	RegisterOptionTip($button, "abort_hotkey", GetAbortHotKeyTip($abort_hotkey))
	return true
endfunc


func GetAbortHotKeyTip($hotkey)
	return GetOptionTip("abort_hotkey") & $MSG_LF & "Current hotkey: " & FriendlyHotKey($hotkey) & $MSG_LF & $comment_info_tip
endfunc



; Prompts for a new record HotKey and rejects clashes with the record HotKey.
; Used by the record HotKey button.
;
func ChooseRecordHotKey()
	local $button = @GUI_CtrlID
	local $old_hotkey = $record_hotkey
	local $new_hotkey = AddEditHotKey("Record HotKey:", $old_hotkey, false, true, true)
	if not $new_hotkey then return false

	local $abort_hotkey_check = $abort_hotkey
	if not $abort_hotkey_check then $abort_hotkey_check = KeyBindIniRead($ini_path, $my_name, "abort_hotkey", "^!#{Pause}")

	if HotKeyConflictForm($new_hotkey) = HotKeyConflictForm($abort_hotkey_check) then
		UserDialog("HotKey Unavailable", "That hotkey is already assigned to Abort HotKey. The previous record hotkey is unchanged.", $USER_DIALOG_OK)
		return false
	endif

	HotKeySet($old_hotkey)

	if not HotKeySet($new_hotkey, "RecorderToggle") then
		HotKeySet($old_hotkey, "RecorderToggle")
		UserDialog("HotKey Unavailable", "That hotkey could not be registered. The previous record hotkey is unchanged.", $USER_DIALOG_OK)
		return false
	endif

	$record_hotkey = $new_hotkey
	IniWrite($ini_path, $my_name, "record_hotkey", $record_hotkey)
	GUICtrlSetTip($button, GetRecordHotKeyTip($record_hotkey))
	RegisterOptionTip($button, "record_hotkey", GetRecordHotKeyTip($record_hotkey))
	RecorderSyncTrayText()
	return true
endfunc

func GetRecordHotKeyTip($hotkey)
	return GetOptionTip("record_hotkey") & $MSG_LF & "Current hotkey: " & FriendlyHotKey($hotkey) & $MSG_LF & $comment_info_tip
endfunc
; Show the effective font for an Options font button.
; Takes its control ID, preference key and fallback specification; reads the
; INI via ReadFontPrefs() and the shared tooltip suffix. Returns false for
; a missing control, true after registering its tooltip. Saves no preference.
func SyncFontButton($button, $font_type, $fallback_font)
	if not $button then return false
	local $font = ReadFontPrefs($font_type, $fallback_font)
	local $spec = FontChooserFormatSpec($font[0], $font[1], $font[2], $font[3])
	local $tip = GetOptionTip($font_type) & $MSG_LF & "Current: " & $spec & $MSG_LF & $comment_info_tip
	GUICtrlSetTip($button, $tip)
	RegisterOptionTip($button, $font_type, $tip)
	return true
endfunc


; Open the dialog-font chooser from the Options button.
; Reads its control ID and delegates preference persistence to
; ChooseOptionFont(). Returns its true on save or false on failure/cancel.
func ChooseDialogFont()
	return ChooseOptionFont("dialog_font", $DIALOG_FONT_DEFAULT, $butt_dialog_font)
endfunc


; Open the input-font chooser from the Options button.
; Reads its control ID and delegates preference persistence to
; ChooseOptionFont(). Returns its true on save or false on failure/cancel.
func ChooseInputFont()
	return ChooseOptionFont("inputbox_font", $INPUTBOX_FONT_DEFAULT, $butt_input_font)
endfunc


; Save a font chosen for one Options preference.
; Takes the preference key, fallback and button ID; reads $ini_path,
; $my_name and $GUI_configeditor. Returns true after writing the selected
; name|size|weight|attribute and refreshing its tooltip; false for cancel,
; chooser failure or failed INI write. A failed write displays an error.
; The shared chooser validates point sizes before any preference is saved.
func ChooseOptionFont($font_type, $fallback_font, $button)
	local $current = ReadFontPrefs($font_type, $fallback_font)
	local $picked = ChooseFontWithFraction($current[0], $current[1], $current[2], $current[3], $GUI_configeditor, $FONT_CHOOSER_MIN_SIZE, $FONT_CHOOSER_MAX_SIZE, $ini_path, $my_name, $font_type)
	if @error then return false
	local $spec = FontChooserFormatSpec($picked[0], $picked[1], $picked[2], $picked[3])
	if not IniWrite($ini_path, $my_name, $font_type, $spec) then
		SyncFontButton($button, $font_type, $fallback_font)
		DisplayTooltipMessage("Could not save the " & GUICtrlRead($button) & ".", 2000, $TIP_TITLE)
		return false
	endif
	SyncFontButton($button, $font_type, $fallback_font)
	return true
endfunc



; Appends a program name to an app-pattern input without replacing its list.
; Takes an input control and .exe path or shortcut; reads its current text.
; Resolves shortcuts with LnkToReal(), rejects missing files, folders and
; non-executables, then appends the basename after a semicolon. Returns false
; for rejected input, true after addition. Pickers and drops share this;
; schedules are marked changed, while Idle Ignores saves immediately.
func AppendAppToList($control, $path)
	$path = LnkToReal($path)
	if not $path or not FileExists($path) or IsDir($path) or StringLower(GetExtension($path)) <> "exe" then return false
	local $exe = GetFileNameFromPath($path)
	if $exe = "" then return false
	local $current = StringStripWS(GUICtrlRead($control), $STR_STRIP_ENDS)
	if $current <> "" and StringRight($current, 1) <> ";" then $current &= ";"
	GUICtrlSetData($control, $current & $exe)
	if $control = $input_schedule_skip then
		SkipAppsInputChanged()
	else
		SaveOptionControlByID($control)
	endif
	return true
endfunc



; Pick a program to add to the global Idle ignore list. The program name
; is appended after a semicolon, ready to use as a valid regex entry.
;
func ChooseIdleIgnoreApp()
	local $chosen_path = FileOpenDialog("Choose a program..", @ProgramFilesDir, "Programs (*.exe)", 1, "", $GUI_configeditor)
	if @error or $chosen_path = "" then return false
	return AppendAppToList($input_idle_ignore, $chosen_path)
endfunc




; Pick a program to skip the current schedule while it runs.
; Same story as above.
;
func ChooseScheduleSkipApp()
	local $start_dir = KeyBindIniRead($ini_path, $my_name, "skip_pick_dir", @ProgramFilesDir)
	if not FileExists($start_dir) then $start_dir = @ProgramFilesDir
	local $chosen_path = FileOpenDialog("Choose a program..", $start_dir, "Programs (*.exe)", 1, "", $GUI_configeditor)
	if @error or $chosen_path = "" then return false
	IniWrite($ini_path, $my_name, "skip_pick_dir", GetParent($chosen_path))
	return AppendAppToList($input_schedule_skip, $chosen_path)
endfunc



; Chooses a configured path for the desktop Options row or browser Pick.
; With no request, reads @GUI_CTRLID, $path_buttons, $path_keys, $path_inputs
; and $GUI_configeditor; saves the chosen row and returns true. A counted
; request [2, setting key, current text] returns the tokenized chosen path
; without saving or using Config Editor controls. The request mode parents
; the native dialog to $GUI_configeditor when that window exists; without
; an editor window it parents to a hidden topmost owner, so the browser
; Pick stays on top in both cases. Both modes return false on cancellation
; or invalid selection. Reads $data_dir for file defaults;
; SystemPathKind() selects folder, program or output-file rules. The native
; dialog blocks the caller until closed. ServerRunTask() calls the request
; mode; existing desktop button callbacks pass no arguments.
func ChoosePathPick($path_pick_request=default)
	local $key, $current, $input, $path_pick_parent = 0
	if IsArray($path_pick_request) then
		$key = $path_pick_request[1]
		$current = $path_pick_request[2]
		if IsHWnd($GUI_configeditor) then
			$path_pick_parent = $GUI_configeditor
		else
			if not IsHWnd($path_pick_owner) then $path_pick_owner = GUICreate("", 1, 1, -200, -200, $WS_POPUP, BitOr($WS_EX_TOPMOST, $WS_EX_TOOLWINDOW))
			$path_pick_parent = $path_pick_owner
		endif
	else
		local $row = -1
		for $i = 0 to UBound($path_buttons)-1
			if $path_buttons[$i] = @GUI_CTRLID then $row = $i
		next
		if $row < 0 or $row > UBound($path_keys)-1 then return false
		$key = $path_keys[$row]
		$input = $path_inputs[$row]
		$current = GUICtrlRead($input)
		$path_pick_parent = $GUI_configeditor
	endif
	local $init_dir, $chosen_path, $start_path, $default_name, $title, $filter, $suggestion

	switch SystemPathKind($key)

		case "folder"

			$current = DeTokenizeString(StringStripWS($current, $STR_STRIP_ENDS))
			local $dialog_flags = BitOr($FSF_CREATEBUTTON, $FSF_NEWDIALOG, $FSF_EDITCONTROL)
			$chosen_path = FileSelectFolder("Choose your scripts folder..", "", $dialog_flags, $current, $path_pick_parent)
			if @error or $chosen_path = "" or not FileExists($chosen_path) then return false

		case "program"

			if $key = "editor" then
				$title = "Choose your editor.."
			elseif $key = "log_viewer" then
				$title = "Choose your log viewer.."
			else
				return false
			endif

			$current = DeTokenizeString(StringStripWS($current, $STR_STRIP_ENDS))
			$init_dir = @ProgramFilesDir

			if $current <> "" then
				local $parent = GetParent($current)
				if $parent <> "" then $init_dir = $parent
			endif
			$chosen_path = FileOpenDialog($title, $init_dir, "Programs (*.exe)", $FD_FILEMUSTEXIST, "", $path_pick_parent)
			if @error or $chosen_path = "" then return false
			if StringLower(GetExtension($chosen_path)) <> "exe" then return false

		case else

			if $key = "info_file" then
				$title = "Choose info file.."
				$filter = "Log and text files (*.log;*.txt)|All files (*)"
				$suggestion = "@DataDir\Window_Info.log"
			elseif $key = "color_report_file" then
				$title = "Choose colour report file.."
				$filter = "Text files (*.txt)|All files (*)"
				$suggestion = "@DataDir\Server\Color Report.txt"
			elseif $key = "debug_log" or $key = "server_log" then
				$title = "Choose log file.."
				$filter = "Log files (*.log)|All files (*)"
				$suggestion = $key = "debug_log" ? "@DataDir\debug.log" : "@DataDir\KeyBind.server.log"
			else
				return false
			endif

			$current = StringStripWS($current, $STR_STRIP_ENDS)
			$start_path = $current
			if $start_path = "" then $start_path = $suggestion
			$start_path = DeTokenizeString($start_path)
			$init_dir = GetParent($start_path)
			$default_name = GetFileNameFromPath($start_path)
			if $init_dir = "" then $init_dir = $data_dir
			$chosen_path = FileOpenDialog($title, $init_dir, $filter, 0, $default_name, $path_pick_parent)
			if @error or $chosen_path = "" then return false
	endswitch

	if IsArray($path_pick_request) then return TokenizeString($chosen_path)
	GUICtrlSetData($input, TokenizeString($chosen_path))
	SaveOptionControlByID($input)
	return true

endfunc



; Notes the label of a Tasks & Paths row for click-to-revert and tells the
; tip about it. The row's ini key comes from the shared $path_keys table.
;
func ArmPathRevertLabel($row)
	$path_labels[$row] = $last_option_label
	local $key = $path_keys[$row]
	local $label_tip = GetOptionTip($key) & $MSG_LF & "Click to switch back to the previous value." & $MSG_LF & $comment_info_tip
	GUICtrlSetTip($path_labels[$row], $label_tip)
	RegisterOptionTip($path_labels[$row], $key, $label_tip)
	return true
endfunc



; Click handler for the Tasks & Paths revert labels. Finds its row through
; @GUI_CTRLID and hands it to TogglePathRow().
;
func TogglePathPrevious()
	local $row = -1
	for $i = 0 to UBound($path_labels)-1
		if $path_labels[$i] = @GUI_CTRLID then $row = $i
	next
	return TogglePathRow($row)
endfunc



; Swaps a Tasks & Paths input back to its previous value and saves. Each toggle
; stores the outgoing value as the new previous one, so repeated clicks toggle
; between the two values. If nothing has changed yet, this does nothing.
;
func TogglePathRow($row)
	if $row < 0 or $row > UBound($path_labels)-1 then return false
	if not $path_has_previous[$row] then return false
	$path_origin_set[$row] = false
	$path_last[$row] = 0
	GUICtrlSetData($path_inputs[$row], $path_previous[$row])
	SaveOptionControlByID($path_inputs[$row])
	ArmPathFocus($path_inputs[$row])
	return true
endfunc



; Remembers the ini value of a Tasks & Paths row before a new input value
; overwrites it. Keystrokes from one editing session share the value noted
; at focus, so typing 25 to 10 toggles back to 25 rather than to 1. Rapid
; saves without focus share one previous value; toggles always start fresh.
func StashPathPrevious($control)
	for $i = 0 to UBound($path_inputs)-1
		if $path_inputs[$i] <> $control then continueloop
		if $path_origin_set[$i] then
			if GUICtrlRead($control) <> $path_origin[$i] then
				$path_previous[$i] = $path_origin[$i]
				$path_has_previous[$i] = true
			endif
			return true
		endif
		local $old = KeyBindIniRead($ini_path, $my_name, $path_keys[$i], "")
		if GUICtrlRead($control) <> $old then
			if $path_last[$i] and TimerDiff($path_last[$i]) < $OPTION_TOGGLE_GROUP_MS then return true
			$path_previous[$i] = $old
			$path_has_previous[$i] = true
			$path_last[$i] = TimerInit()
		endif
		return true
	next
	return false
endfunc



; Reports the ini section containing one option key. Mail keys live in [mail],
; notification sounds in [sounds], everything else in the main section.
func OptionToggleSection($ini_key)
	if StringLeft($ini_key, 5) = "hiit_" then return $my_name
	if $ini_key = "smtp_server" or $ini_key = "mail_port" or $ini_key = "mail_ssl" or $ini_key = "mail_user" or $ini_key = "mail_pass" or _
			$ini_key = "from_name" or $ini_key = "from_address" or $ini_key = "to_address" or $ini_key = "mail_priority" then return "mail"
	if InArray2D($notification_sounds, $ini_key, $NOTIFICATION_KEY) then return $SOUNDS_SECTION
	return $my_name
endfunc



; Reports the display value of one option key before a save overwrites it.
; Mail secrets return decrypted text so toggling restores typed text rather
; than the stored cipher. All other keys return the raw ini value.
func OptionToggleOldValue($ini_key, $section)
	if $section = "mail" then return MailReadSecret($ini_key)
	return KeyBindIniRead($ini_path, $section, $ini_key, "")
endfunc



; Notes one option label for click-to-revert and tells the tip about it.
; Takes the label control, its main value control, the ini key and section.
; Refreshes the entry when the label is already noted. Returns true.
func ArmOptionToggle($label, $control, $ini_key, $section)
	for $i = 1 to $option_toggle_count
		if $option_toggle_label[$i] = $label then
			$option_toggle_control[$i] = $control
			$option_toggle_key[$i] = $ini_key
			$option_toggle_section[$i] = $section
			local $refresh_tip = GetOptionTip($ini_key) & $MSG_LF & "Click to switch back to the previous value." & $MSG_LF & $comment_info_tip
			GUICtrlSetTip($label, $refresh_tip)
			RegisterOptionTip($label, $ini_key, $refresh_tip)
			return true
		endif
	next
	$option_toggle_count += 1
	if $option_toggle_count > UBound($option_toggle_label)-1 then
		ReDim $option_toggle_label[$option_toggle_count+32]
		ReDim $option_toggle_control[$option_toggle_count+32]
		ReDim $option_toggle_key[$option_toggle_count+32]
		ReDim $option_toggle_section[$option_toggle_count+32]
		ReDim $option_toggle_previous[$option_toggle_count+32]
		ReDim $option_toggle_has[$option_toggle_count+32]
		ReDim $option_toggle_origin[$option_toggle_count+32]
		ReDim $option_toggle_origin_set[$option_toggle_count+32]
		ReDim $option_toggle_last[$option_toggle_count+32]
	endif
	$option_toggle_label[$option_toggle_count] = $label
	$option_toggle_control[$option_toggle_count] = $control
	$option_toggle_key[$option_toggle_count] = $ini_key
	$option_toggle_section[$option_toggle_count] = $section
	local $label_tip = GetOptionTip($ini_key) & $MSG_LF & "Click to switch back to the previous value." & $MSG_LF & $comment_info_tip
	GUICtrlSetTip($label, $label_tip)
	RegisterOptionTip($label, $ini_key, $label_tip)
	return true
endfunc



; Click handler for option revert labels. Finds its row through @GUI_CTRLID
; and hands it to ToggleOptionRow().
func ToggleOptionPrevious()
	local $row = -1
	for $i = 1 to $option_toggle_count
		if $option_toggle_label[$i] = @GUI_CTRLID then $row = $i
	next
	return ToggleOptionRow($row)
endfunc



; Swaps one option row back to its previous value and saves. Each toggle
; stores the outgoing value as the new previous one, so repeated clicks toggle
; between the two values. Updates every registered control sharing the same
; key and section, so number inputs and their spin buttons stay together. If
; nothing has changed yet, this does nothing.
func ToggleOptionRow($row)
	if $row < 1 or $row > $option_toggle_count then return false
	if not $option_toggle_has[$row] then return false
	local $key = $option_toggle_key[$row]
	local $section = $option_toggle_section[$row]
	local $previous = $option_toggle_previous[$row]
	$option_toggle_origin_set[$row] = false
	$option_toggle_last[$row] = 0
	for $i = 1 to $option_control_count
		if $option_controls[$i][1] <> $key then continueloop
		if OptionToggleSection($key) <> $section then continueloop
		if $option_controls[$i][2] = $OPTION_CHECKBOX then continueloop
		GUICtrlSetData($option_controls[$i][0], $previous)
	next
	SaveOptionControlByID($option_toggle_control[$row])
	ArmOptionFocus($option_toggle_control[$row])
	return true
endfunc



; Finds the toggle entry behind any of its registered value controls, so
; number inputs and their spin buttons share one entry. Returns the entry
; number, or 0 when the control belongs to no toggle row.
func OptionToggleEntryForControl($control)
	local $key = ""
	for $i = 1 to $option_control_count
		if $option_controls[$i][0] <> $control then continueloop
		$key = $option_controls[$i][1]
		exitloop
	next
	if $key = "" then return 0
	local $section = OptionToggleSection($key)
	for $i = 1 to $option_toggle_count
		if $option_toggle_key[$i] <> $key then continueloop
		if $option_toggle_section[$i] <> $section then continueloop
		return $i
	next
	return 0
endfunc



; Notes the value showing when one option control gains focus, so the whole
; editing session shares one previous value. Reads the saved display value,
; which matches the input while no invalid draft is showing.
func ArmOptionFocus($control)
	local $row = OptionToggleEntryForControl($control)
	if not $row then return false
	$option_toggle_origin[$row] = OptionToggleOldValue($option_toggle_key[$row], $option_toggle_section[$row])
	if ($option_toggle_key[$row] = "debug_level" or $option_toggle_key[$row] = "server_debug_level") and ($option_toggle_origin[$row] = "" or $option_toggle_origin[$row] = "0" or $option_toggle_origin[$row] = "Disabled") then $option_toggle_origin[$row] = "off"
	$option_toggle_origin_set[$row] = true
	return true
endfunc



; Forgets the focus value of one option row when its control loses focus, so
; the next editing session starts fresh. Picker and dialog saves after this
; point store their own single previous value.
func ClearOptionFocus($control)
	local $row = OptionToggleEntryForControl($control)
	if not $row then return false
	$option_toggle_origin_set[$row] = false
	return true
endfunc



; Notes the ini value showing when one Tasks & Paths input gains focus, so
; the whole editing session shares one previous value.
func ArmPathFocus($control)
	for $i = 0 to UBound($path_inputs)-1
		if $path_inputs[$i] <> $control then continueloop
		$path_origin[$i] = KeyBindIniRead($ini_path, $my_name, $path_keys[$i], "")
		$path_origin_set[$i] = true
		return true
	next
	return false
endfunc



; Forgets the focus value of one Tasks & Paths input when it loses focus, so
; the next editing session starts fresh.
func ClearPathFocus($control)
	for $i = 0 to UBound($path_inputs)-1
		if $path_inputs[$i] <> $control then continueloop
		$path_origin_set[$i] = false
		return true
	next
	return false
endfunc



; Remembers the display value of one option row before a new value overwrites
; it. Keystrokes from one editing session share the value noted at focus, so
; typing 25 to 10 toggles back to 25 rather than to 1. Rapid saves without
; focus share one previous value; toggles always start fresh. Only stores
; when the two differ, so untouched rows keep reporting no previous value.
func StashOptionToggle($control)
	local $row = OptionToggleEntryForControl($control)
	if not $row then return false
	if $option_toggle_origin_set[$row] then
		local $origin = $option_toggle_origin[$row]
		local $typed = GUICtrlRead($control)
		if ($option_toggle_key[$row] = "debug_level" or $option_toggle_key[$row] = "server_debug_level") and $typed = 0 then $typed = "off"
		if $typed <> $origin then
			$option_toggle_previous[$row] = $origin
			$option_toggle_has[$row] = true
		endif
		return true
	endif
	local $key = $option_toggle_key[$row]
	local $section = $option_toggle_section[$row]
	local $old = OptionToggleOldValue($key, $section)
	if ($key = "debug_level" or $key = "server_debug_level") and ($old = "" or $old = "0" or $old = "Disabled") then $old = "off"
	local $current = GUICtrlRead($control)
	if ($key = "debug_level" or $key = "server_debug_level") and $current = 0 then $current = "off"
	if $current <> $old then
		if $option_toggle_last[$row] and TimerDiff($option_toggle_last[$row]) < $OPTION_TOGGLE_GROUP_MS then return true
		$option_toggle_previous[$row] = $old
		$option_toggle_has[$row] = true
		$option_toggle_last[$row] = TimerInit()
	endif
	return true
endfunc



; Click handler for the Colors revert labels. Finds its row through
; @GUI_CTRLID and swaps that well back to its previous pick.
func ToggleColorPrevious()
	local $row = -1
	for $i = 0 to UBound($color_revert_labels)-1
		if $color_revert_labels[$i] = @GUI_CTRLID then $row = $i
	next
	if $row < 0 then return false
	if not $color_has_previous[$row] then return false
	if not SetTriggerColor($row, $color_previous[$row]) then return false
	RefreshColorButtons()
	RefreshWindowTriggerRowColors()
	RefreshHotKeyRowColors()
	return true
endfunc



; Build user date format: the output for the Date() command. Pick a preset,
; type freely, or click macros to insert them at the caret. Big fun!
;
func DateFormatDialog()

	debug("", @ScriptLineNumber, 3)
	debug("DateFormatDialog()", @ScriptLineNumber, 3)

	PrefsFileDialogOpen()

	local $title = "Output format for Date() command"
	local $event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $coord_mode = AutoItSetOption("GUICoordMode", 1)

	local $dialog_spot = DialogRecallPos($title, $ini_path, $my_name)
	local $date_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $input_face = ReadFontPrefs("inputbox_font", $INPUTBOX_FONT_DEFAULT)
	local $date_ratio = $date_face[1]/8.5
	if $input_face[1] > $date_face[1] then $date_ratio = $input_face[1]/8.5
	local $date_m = Int(10*$date_ratio)
	local $date_label_h = Int(15*$date_ratio), $date_input_h = Int(20*$date_ratio), $date_control_h = Int(23*$date_ratio)
	local $date_cancel_w = Int(60*$date_ratio), $date_ok_w = Int(45*$date_ratio)
	local $dialog_width = Int(480*$date_ratio)
	local $dialog_height = Int(240*$date_ratio)
	local $style = BitOr($WS_MINIMIZEBOX, $WS_CAPTION, $WS_POPUP, $WS_SYSMENU)
	local $combo_style = BitOr($WS_TABSTOP, $CBS_DROPDOWNLIST, $WS_VSCROLL)
	local $GUI_date = GUICreate($title, $dialog_width, $dialog_height, $dialog_spot[0], $dialog_spot[1], $style, $WS_EX_TOPMOST, $GUI_configeditor)
	GUISetFont($date_face[1], $date_face[2], $date_face[3], $date_face[0], $GUI_date)

	local $buttonstyle = BitOr($BS_CENTER, $BS_FLAT, $BS_VCENTER, $BS_NOTIFY, $WS_TABSTOP)
	local $margin = $date_m
	local $content_width = $dialog_width-($margin*2)

	GUICtrlCreateLabel("Your Date() format. Type in the box, pick a preset, or click a macro to insert it.", $margin, Int(8*$date_ratio), $content_width, $date_label_h)
	GUICtrlSetTip(-1, GetOptionTip("date_format"))

	local $presets = $DATE_FORMAT_PRESETS
	local $combo_presets = GUICtrlCreateCombo("", $margin, Int(26*$date_ratio), $content_width, Int(120*$date_ratio), $combo_style)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetTip(-1, "Pick a ready-made format. You can still edit it afterwards.")
	for $i = 0 to UBound($presets)-1
		GUICtrlSetData($combo_presets, $presets[$i])
	next

	local $current_format = StringStripWS(GUICtrlRead($path_inputs[2]), $STR_STRIP_ENDS)
	local $input_format = GUICtrlCreateInput($current_format, $margin, Int(54*$date_ratio), $content_width, $date_input_h)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetTip(-1, GetOptionTip("date_format"))
	GUICtrlSetLimit(-1, $OPTION_INPUT_LIMIT)

	local $label_raw = GUICtrlCreateLabel("", $margin, Int(80*$date_ratio), $content_width, $date_label_h)
	local $label_safe = GUICtrlCreateLabel("", $margin, Int(96*$date_ratio), $content_width, $date_label_h)
	GUICtrlSetTip(-1, 	"File names cannot contain any of the following characters\ / : * ? " & Chr(34) & " < > |" & $MSG_LF & _
						"These are transformed into dashes when using your Date() file operations.")

	local $macros[17] = [	"@Year", "@Mon", "@MDay", "@WDay", "@YDay", "@Weekday", _
							"@Hour", "@Min", "@Sec", "@MSec", "@Time", "@DateTime0", _
							"@DateTime1", "@DateTime2", "@DateTime3", "@DateTime4", "@DateTime5"]
	local $macro_columns = 6
	local $macro_gap = Int(5*$date_ratio)
	local $macro_width = Int(($content_width-($macro_gap*($macro_columns-1)))/$macro_columns)
	local $macro_height = $date_control_h
	local $macro_top = Int(120*$date_ratio)
	local $macro_buttons[17]
	for $i = 0 to UBound($macros)-1
		local $macro_x = $margin+Int(Mod($i, $macro_columns)*($macro_width+$macro_gap))
		local $macro_y = $macro_top+Int($i/$macro_columns)*($macro_height+$macro_gap)
		$macro_buttons[$i] = GUICtrlCreateButton($macros[$i], $macro_x, $macro_y, $macro_width, $macro_height, $buttonstyle)
		GUICtrlSetTip(-1, "Insert " & $macros[$i] & " at the caret.")
	next

	local $butt_cancel = GUICtrlCreateButton("Cancel", 5, $dialog_height-7-$date_control_h, $date_cancel_w, $date_control_h, $buttonstyle)
	GUICtrlSetTip(-1, "Close without changing your format.")
	local $butt_OK = GUICtrlCreateButton("OK", $dialog_width-5-$date_ok_w, $dialog_height-7-$date_control_h, $date_ok_w, $date_control_h, BitOr($buttonstyle, $BS_DEFPUSHBUTTON))
	GUICtrlSetTip(-1, "Save this as your date format.")

	GUISetState(@SW_SHOW, $GUI_date)
	PadDialogInputs($GUI_date)
	local $restart_hooks = DialogHooksSuspend()

	local $saved = false
	local $last_format = ""
	local $last_preset = GUICtrlRead($combo_presets)

	while true

		Sleep(25)

		local $message = GUIGetMsg()
		if $message = $GUI_EVENT_CLOSE or $message = $butt_cancel then exitloop
		if $message = $butt_OK then
			$saved = true
			exitloop
		endif
		for $i = 0 to UBound($macro_buttons)-1
			if $message = $macro_buttons[$i] then
				InsertMacroAtCaret($input_format, $macros[$i], $GUI_date)
				exitloop
			endif
		next
		local $picked = GUICtrlRead($combo_presets)
		if $picked <> "" and $picked <> $last_preset then
			$last_preset = $picked
			GUICtrlSetData($input_format, $picked)
		endif
		local $format = GUICtrlRead($input_format)
		if $format <> $last_format then
			$last_format = $format
			local $expanded = ReplaceDateTimeToken(DeTokenizeTimeStrings($format))
			GUICtrlSetData($label_raw,  "In text output: " & $expanded)
			GUICtrlSetData($label_safe, "In file names: " & StringRegExpReplace($expanded, '[\\/:*?"<>|]', "-"))
		endif
	wend

	if $saved then
		GUICtrlSetData($path_inputs[2], GUICtrlRead($input_format))
		SaveOptionControlByID($path_inputs[2])
	endif

	local $size_array = WinGetPos($title)	; 0-1-2-3:x-y-w-h
	DialogSavePos($title, $size_array, $ini_path, $my_name)
	DialogHooksResume($restart_hooks)

	GUIDelete($GUI_date)
	AutoItSetOption("GUIOnEventMode", $event_mode)
	AutoItSetOption("GUICoordMode", $coord_mode)

	PrefsFileDialogClose()

	return $saved
endfunc



func ChooseDateFormat()
	return DateFormatDialog()
endfunc


; Saves the tooltip editor's ListView lines to the user data file. Existing
; UTF-8 or UTF-16 encoding is retained, and every line separator is @LF (\n).
;
func SaveBetweenDaysLines($list_view)
	local $file_path = $data_dir & "\BetweenDays.txt"
	local $encoding = $FO_UTF8_NOBOM
	if FileExists($file_path) then
		local $reader = FileOpen($file_path, BitOr($FO_READ, $FO_BINARY))
		if $reader <> -1 then
			local $prefix = FileRead($reader, 3)
			FileClose($reader)
			if BinaryMid($prefix, 1, 2) = Binary("0xFFFE") then $encoding = $FO_UTF16_LE
			if BinaryMid($prefix, 1, 2) = Binary("0xFEFF") then $encoding = $FO_UTF16_BE
			if $prefix = Binary("0xEFBBBF") then $encoding = $FO_UTF8
		endif
	endif
	local $content = ""
	for $i = 0 to _GUICtrlListView_GetItemCount($list_view)-1
		if $i then $content &= @LF
		$content &= _GUICtrlListView_GetItemText($list_view, $i)
	next
	local $writer = FileOpen($file_path, BitOr($FO_OVERWRITE, $encoding))
	if $writer = -1 then return false
	local $written = FileWrite($writer, $content)
	FileClose($writer)
	return $content = "" or $written <> 0
endfunc



; Re-lays the Between Days tooltip lines dialog after a resize. The list takes
; all extra width and height; the label, input, macro buttons and bottom buttons
; keep their spacing and shift down with it. Macro buttons share the row width
; equally, the last taking any rounding. Sizes never shrink below what fits the
; content, and nothing is fitted to content. design_client supplies the
; minimum client width, minimum client height and font-size ratio.
;
func LayoutBetweenLines($dialog, $design_client, $list_view, $label_info, $input_line, $macro_buttons, $button_add, $button_delete, $button_cancel, $button_ok)
	local $client = WinGetClientSize($dialog)
	if not IsArray($client) or not IsArray($design_client) then return
	local $dialog_ratio = $design_client[2]
	local $cw = $client[0]
	local $ch = $client[1]
	if $cw < $design_client[0] then $cw = $design_client[0]
	if $ch < $design_client[1] then $ch = $design_client[1]
	local $drop = $ch-$design_client[1]
	local $inner = $cw-Int(20*$dialog_ratio)
	GUICtrlSetPos($list_view, Int(10*$dialog_ratio), Int(10*$dialog_ratio), $inner, Int(145*$dialog_ratio)+$drop)
	FitListColumnsToWidth($list_view, 0, $dialog)
	GUICtrlSetPos($label_info, Int(10*$dialog_ratio), Int(164*$dialog_ratio)+$drop, $inner, Int(17*$dialog_ratio))
	GUICtrlSetPos($input_line, Int(10*$dialog_ratio), Int(182*$dialog_ratio)+$drop, $inner, Int(21*$dialog_ratio))
	local $gap = Int(10*$dialog_ratio)
	local $bw = Int(($inner-2*$gap)/3)
	for $i = 0 to UBound($macro_buttons)-1
		local $column = Mod($i, 3)
		local $row = Int($i/3)
		local $bwid = $bw
		if $column = 2 then $bwid = $inner-2*($bw+$gap)
		GUICtrlSetPos($macro_buttons[$i], Int(10*$dialog_ratio)+$column*($bw+$gap), Int((213+$row*27)*$dialog_ratio)+$drop, $bwid, Int(23*$dialog_ratio))
	next
	GUICtrlSetPos($button_add, Int(10*$dialog_ratio), Int(336*$dialog_ratio)+$drop, Int(55*$dialog_ratio), Int(25*$dialog_ratio))
	GUICtrlSetPos($button_delete, Int(70*$dialog_ratio), Int(336*$dialog_ratio)+$drop, Int(60*$dialog_ratio), Int(25*$dialog_ratio))
	GUICtrlSetPos($button_cancel, $cw-Int(120*$dialog_ratio), Int(336*$dialog_ratio)+$drop, Int(60*$dialog_ratio), Int(25*$dialog_ratio))
	GUICtrlSetPos($button_ok, $cw-Int(55*$dialog_ratio), Int(336*$dialog_ratio)+$drop, Int(45*$dialog_ratio), Int(25*$dialog_ratio))
endfunc


; Live layout for the resizable Between Days tooltip lines dialog. Runs on
; every WM_SIZE through SizedDispatch, so the input and macro buttons track
; the drag instead of snapping into place afterwards. Minimised and dead
; windows pass through untouched.
;
func BetweenLinesSized($hWnd, $msg, $wParam, $lParam)
	#forceref $msg, $wParam, $lParam
	if not MapExists($sized_handlers, String($hWnd)) then return $GUI_RUNDEFMSG
	if not MapExists($between_layout, String($hWnd)) then return $GUI_RUNDEFMSG
	local $client = WinGetClientSize($hWnd)
	if not IsArray($client) or $client[0] < 1 or $client[1] < 1 then return $GUI_RUNDEFMSG
	local $state = $between_layout[String($hWnd)]
	LayoutBetweenLines($hWnd, $state[0], $state[1], $state[2], $state[3], $state[4], $state[5], $state[6], $state[7], $state[8])
	return $GUI_RUNDEFMSG
endfunc


; Opens a small editor for the extra schedules calendar BetweenDays tooltip.
; A selected line changes as it is edited.
;
func EditBetweenDaysLines()
	PrefsFileDialogOpen()
	local $event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $coord_mode = AutoItSetOption("GUICoordMode", 1)
	local const $DESIGN_W = 740
	local const $DESIGN_H = 379
	local const $NEED_CLIENT_W = 740
	local const $NEED_CLIENT_H = 371
	local $title = "Between Days tooltip lines"
	local $spot = DialogRecallPos($title, $ini_path, $my_name)
	local $dialog_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $input_face = ReadFontPrefs("inputbox_font", $INPUTBOX_FONT_DEFAULT)
	local $dialog_ratio = $dialog_face[1]/8.5
	if $input_face[1] > $dialog_face[1] then $dialog_ratio = $input_face[1]/8.5
	local $dlg_w = Int($DESIGN_W*$dialog_ratio)
	local $dlg_h = Int($DESIGN_H*$dialog_ratio)
	local $saved_w = KeyBindIniRead($ini_path, $my_name, "msgbox_" & CleanPrefName($title) & "_width", 0)
	local $saved_h = KeyBindIniRead($ini_path, $my_name, "msgbox_" & CleanPrefName($title) & "_height", 0)
	if $saved_w >= Int($DESIGN_W*$dialog_ratio) then $dlg_w = $saved_w
	if $saved_h >= Int($DESIGN_H*$dialog_ratio) then $dlg_h = $saved_h
	local $GUI_between = GUICreate($title, $dlg_w, $dlg_h, $spot[0], $spot[1], BitOr($WS_CAPTION, $WS_POPUP, $WS_SYSMENU, $WS_SIZEBOX), $WS_EX_TOPMOST, $GUI_configeditor)
	GUISetFont($dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0], $GUI_between)
	local $list_view = GUICtrlCreateListView("Tooltip line", 10, 10, 720, 145, BitOr($LVS_REPORT, $LVS_SINGLESEL))
	GUICtrlSetResizing($list_view, BitOr($GUI_DOCKLEFT, $GUI_DOCKTOP, $GUI_DOCKRIGHT, $GUI_DOCKBOTTOM))
	_GUICtrlListView_SetColumnWidth($list_view, 0, 695)
	local $file_path = $data_dir & "\BetweenDays.txt"
	if not FileExists($file_path) then $file_path = @ScriptDir & "\BetweenDays.txt"
	if FileExists($file_path) then
		local $lines = FileReadToArray($file_path)
		if IsArray($lines) then
			for $i = 0 to UBound($lines)-1
				GUICtrlCreateListViewItem($lines[$i], $list_view)
			next
		endif
	endif
	local $label_info = GUICtrlCreateLabel("Click a line to edit. Click Add a create new one (under the current line). Prefix - for only-past, + for only-future.", 10, 164, 720, 17)
	GUICtrlSetResizing($label_info, BitOr($GUI_DOCKLEFT, $GUI_DOCKTOP, $GUI_DOCKRIGHT))
	local $input_line = GUICtrlCreateInput("", 10, 182, 720, 21)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetResizing($input_line, BitOr($GUI_DOCKLEFT, $GUI_DOCKTOP, $GUI_DOCKRIGHT))
	GUICtrlSetLimit($input_line, $OPTION_INPUT_LIMIT)
	local $macro_buttons[UBound($between_formats)]
	for $i = 0 to UBound($between_formats)-1
		local $column = Mod($i, 3)
		local $row = Int($i/3)
		$macro_buttons[$i] = GUICtrlCreateButton($between_formats[$i][$BETWEEN_MACRO], 10+($column*240), 213+($row*27), 230, 23)
		GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKTOP, $GUI_DOCKSIZE))
		GUICtrlSetTip(-1, "Insert this macro at the caret.")
	next
	local $button_add = GUICtrlCreateButton("Add", 10, 336, 55, 25)
	GUICtrlSetResizing($button_add, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	local $button_delete = GUICtrlCreateButton("Delete", 70, 336, 60, 25)
	GUICtrlSetResizing($button_delete, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	local $button_cancel = GUICtrlCreateButton("Cancel", 620, 336, 60, 25)
	GUICtrlSetResizing($button_cancel, BitOr($GUI_DOCKRIGHT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	local $button_ok = GUICtrlCreateButton("OK", 685, 336, 45, 25, $BS_DEFPUSHBUTTON)
	GUICtrlSetResizing($button_ok, BitOr($GUI_DOCKRIGHT, $GUI_DOCKBOTTOM, $GUI_DOCKSIZE))
	local $accelerators[1][2] = [["{ESC}", $button_cancel]]
	GUISetAccelerators($accelerators, $GUI_between)
	GUISetState(@SW_SHOW, $GUI_between)
	PadDialogInputs($GUI_between)
	local $required_width = Int($NEED_CLIENT_W*$dialog_ratio)
	local $info_width = FitLabelWidth($label_info, GUICtrlRead($label_info), 32767)+Int(20*$dialog_ratio)
	if $info_width > $required_width then $required_width = $info_width
	for $button in $macro_buttons
		local $macro_width = 3*FitLabelWidth($button, GUICtrlRead($button), 32767, Int(16*$dialog_ratio))+Int(40*$dialog_ratio)
		if $macro_width > $required_width then $required_width = $macro_width
	next
	local $start_client = WinGetClientSize($GUI_between)
	local $start_pos = WinGetPos($GUI_between)
	local $chrome_w = 0
	local $chrome_h = 0
	if IsArray($start_pos) and IsArray($start_client) then
		$chrome_w = $start_pos[2]-$start_client[0]
		$chrome_h = $start_pos[3]-$start_client[1]
		local $need_w = $required_width+$chrome_w
		local $need_h = Int($NEED_CLIENT_H*$dialog_ratio)+$chrome_h
		if $need_w < $start_pos[2] then $need_w = $start_pos[2]
		if $need_h < $start_pos[3] then $need_h = $start_pos[3]
		if $need_w <> $start_pos[2] or $need_h <> $start_pos[3] then WinMove($GUI_between, "", default, default, $need_w, $need_h)
	endif
	local $design_client[3] = [$required_width, Int($NEED_CLIENT_H*$dialog_ratio), $dialog_ratio]
	LayoutBetweenLines($GUI_between, $design_client, $list_view, $label_info, $input_line, $macro_buttons, $button_add, $button_delete, $button_cancel, $button_ok)
	local $between_state = [$design_client, $list_view, $label_info, $input_line, $macro_buttons, $button_add, $button_delete, $button_cancel, $button_ok]
	$between_layout[String($GUI_between)] = $between_state
	RegisterMinMax($GUI_between, $required_width+$chrome_w, Int($NEED_CLIENT_H*$dialog_ratio)+$chrome_h)
	RegisterSized($GUI_between, "BetweenLinesSized")
	local $restart_hooks = DialogHooksSuspend()
	local $selected = -1
	local $last_input = ""
	local $ok_state = -1

	while true
		Sleep(25)
		local $message = GUIGetMsg()
		if $message = $GUI_EVENT_CLOSE or $message = $button_cancel then exitloop
		local $current_selected = -1
		for $i = 0 to _GUICtrlListView_GetItemCount($list_view)-1
			if _GUICtrlListView_GetItemSelected($list_view, $i) then $current_selected = $i
		next
		if $current_selected <> $selected then
			$selected = $current_selected
			$last_input = ""
			if $selected >= 0 then $last_input = _GUICtrlListView_GetItemText($list_view, $selected)
			GUICtrlSetData($input_line, $last_input)
		endif
		for $i = 0 to UBound($macro_buttons)-1
			if $message = $macro_buttons[$i] then InsertMacroAtCaret($input_line, $between_formats[$i][$BETWEEN_MACRO], $GUI_between)
		next
		local $line = GUICtrlRead($input_line)
		if $line <> $last_input then
			$last_input = $line
			if $selected >= 0 and BetweenLineValid($line) then _GUICtrlListView_SetItemText($list_view, $selected, $line)
		endif
		if $message = $button_add then
			local $insert_at = _GUICtrlListView_GetItemCount($list_view)
			if $selected >= 0 then
				_GUICtrlListView_SetItemSelected($list_view, $selected, false)
				$insert_at = $selected+1
			endif
			_GUICtrlListView_InsertItem($list_view, "", $insert_at)
			$selected = $insert_at
			_GUICtrlListView_SetItemSelected($list_view, $selected, true)
			_GUICtrlListView_EnsureVisible($list_view, $selected)
			GUICtrlSetData($input_line, "")
			$last_input = ""
			GUICtrlSetState($input_line, $GUI_FOCUS)
		endif
		if $message = $button_delete and $selected >= 0 then
			_GUICtrlListView_DeleteItem($list_view, $selected)
			$selected = -1
			GUICtrlSetData($input_line, "")
			$last_input = ""
		endif
		local $valid = BetweenLineValid(GUICtrlRead($input_line))
		if $selected < 0 and GUICtrlRead($input_line) <> "" then $valid = false
		for $i = 0 to _GUICtrlListView_GetItemCount($list_view)-1
			if not BetweenLineValid(_GUICtrlListView_GetItemText($list_view, $i)) then $valid = false
		next
		local $new_ok_state = $GUI_DISABLE
		if $valid then $new_ok_state = $GUI_ENABLE
		if $new_ok_state <> $ok_state then
			$ok_state = $new_ok_state
			GUICtrlSetState($button_ok, $ok_state)
		endif
		if $message = $button_ok and $valid then
			if SaveBetweenDaysLines($list_view) then
				$calendar_tip_for = ""
				exitloop
			endif
			MessageON($TIP_TITLE, "Could not save BetweenDays.txt.", 3000)
		endif
	wend

	local $size = WinGetPos($GUI_between)
	if IsArray($size) then DialogSavePos($title, $size, $ini_path, $my_name)
	local $between_client = WinGetClientSize($GUI_between)

	if IsArray($between_client) then
		IniWrite($ini_path, $my_name, "msgbox_" & CleanPrefName($title) & "_width", $between_client[0])
		IniWrite($ini_path, $my_name, "msgbox_" & CleanPrefName($title) & "_height", $between_client[1])
	endif

	DialogHooksResume($restart_hooks)
	UnregisterSized($GUI_between)
	UnregisterMinMax($GUI_between)
	if MapExists($between_layout, String($GUI_between)) then MapRemove($between_layout, String($GUI_between))

	GUIDelete($GUI_between)
	AutoItSetOption("GUIOnEventMode", $event_mode)
	AutoItSetOption("GUICoordMode", $coord_mode)
	PrefsFileDialogClose()
endfunc


; Opens the reusable Task editor for one option input and saves the result.
; Takes the input control and a test label, saves optino when done.
;
func EditOptionTaskInput($input, $test_trigger)
	local $current = StringStripWS(GUICtrlRead($input), $STR_STRIP_ENDS)
	local $edited = EditTaskValue($current, $HOTKEY, $GUI_configeditor, $test_trigger)
	if @error then return false
	GUICtrlSetData($input, $edited)
	SaveOptionControlByID($input)
	return true
endfunc


; Edits the Startup Task in the reusable Task editor. Used by its "..." button.
func EditStartupTask()
	return EditOptionTaskInput($input_startup_task, "Startup_Task")
endfunc


; Edits the Shutdown Task in the reusable Task editor. Used by its "..." button.
func EditShutdownTask()
	return EditOptionTaskInput($input_shutdown_task, "Shutdown_Task")
endfunc


; Edits the countdown completion in the reusable Task editor. Used by the
; Sounds "Task" button.
;
func EditCountdownTask()
	local $hiit_key = NotificationSoundButtonKey(@GUI_CtrlID)
	if $hiit_key = "hiit_default_task" then
		for $hiit_index = 1 to $option_control_count
			if $option_controls[$hiit_index][1] = $hiit_key then return EditOptionTaskInput($option_controls[$hiit_index][0], "HIIT_Complete")
		next
		return false
	endif
	return EditOptionTaskInput($input_sound, "Countdown_Complete")
endfunc

; Creates identical Beep input, preview and editor controls for one sound.
; Takes a notification table row, input and button coordinates, label/field
; widths and button style. Reads notification_sounds and registers the row
; with the existing Options save, tooltip and layout tables. Returns true.
; An explicit sound_button_width uses the supplied button and input positions;
; default measures the caption and reserves extra width from the input. The
; Sounds and HIIT groups call once for each parameter-only sound.
func CreateNotificationBeepRow($sound_index, $sound_left, $row_y, $beep_label_width, $beep_field_width, $sound_test_x, $sound_button_x, $buttonstyle, $sound_button_width=default)
	local $sound_editor_caption = $notification_sounds[$sound_index][$NOTIFICATION_KIND] = $NOTIFICATION_SPEECH_PARAMS ? "Speech" : "Beep"
	local $butt_beep = GUICtrlCreateButton($sound_editor_caption, $sound_button_x, $row_y-1, $PICKER_BUTTON_WIDTH, 20, $buttonstyle)
	local $sound_button_extra = 0
	if $sound_button_width = default then
		$sound_button_width = FitLabelWidth($butt_beep, $sound_editor_caption, $PICKER_BUTTON_WIDTH*2, $NOTIFICATION_EDITOR_BUTTON_PADDING)
		if $sound_button_width < $PICKER_BUTTON_WIDTH then $sound_button_width = $PICKER_BUTTON_WIDTH
		$sound_button_extra = $sound_button_width-$PICKER_BUTTON_WIDTH
	endif
	$sound_button_x -= $sound_button_extra
	$sound_test_x -= $sound_button_extra
	$beep_field_width -= $sound_button_extra
	GUICtrlSetPos($butt_beep, $sound_button_x, $row_y-1, $sound_button_width, 20)
	CreateOptionInput($notification_sounds[$sound_index][$NOTIFICATION_LABEL], $notification_sounds[$sound_index][$NOTIFICATION_KEY], _
		$notification_sounds[$sound_index][$NOTIFICATION_DEFAULT], $sound_left, $row_y, $beep_label_width, $beep_field_width-$beep_label_width, _
		$OPTION_INPUT_LIMIT, true, "", OptionToggleSection($notification_sounds[$sound_index][$NOTIFICATION_KEY]), 0, "")
	local $test_beep = GUICtrlCreateIcon("shell32.dll", $VOICE_TEST_ICON, $sound_test_x, $row_y-1, $SOUND_TEST_WIDTH, $SOUND_TEST_WIDTH)
	GUICtrlSetOnEvent($test_beep, "TestNotificationBeep")
	RegisterOptionLayout($test_beep)
	local $test_tip = "Play the configured " & $notification_sounds[$sound_index][$NOTIFICATION_LABEL]
	GUICtrlSetTip($test_beep, $test_tip)
	RegisterOptionTip($test_beep, $notification_sounds[$sound_index][$NOTIFICATION_KEY], $test_tip)
	GUICtrlSetOnEvent($butt_beep, "EditNotificationBeep")
	RegisterOptionLayout($butt_beep)
	local $beep_tip = GetOptionTip($notification_sounds[$sound_index][$NOTIFICATION_KEY])
	GUICtrlSetTip($butt_beep, $beep_tip)
	RegisterOptionTip($butt_beep, $notification_sounds[$sound_index][$NOTIFICATION_KEY], $beep_tip)
	return true
endfunc


; Find the sound setting associated with a registered Options control.
; Reads option_tip_table and option_tip_count; returns its key, or empty text
; for an unknown control ID. Beep edit and preview callbacks share this lookup.
func NotificationSoundButtonKey($control)
	for $i = 0 to $option_tip_count-1
		if $option_tip_table[$i][0] = $control then return $option_tip_table[$i][1]
	next
	return ""
endfunc


; Preview the configured notification sound selected by its Options button.
; Reads @GUI_CtrlID and registered option metadata; PlayNotificationSound reads
; the saved setting, sound master and volume. Returns its playback result, or
; false for an unknown key or disabled sounds. No settings are written.
func TestNotificationBeep()
	return PlayNotificationSound(NotificationSoundButtonKey(@GUI_CtrlID))
endfunc


; Edit a countdown Beep without saving changes when its dialog is cancelled.
; Reads @GUI_CtrlID, option_tip_table and option_controls to find the setting.
; Uses BeepEditorDialog() and SaveOptionControlByID(); returns true after Save,
; false for cancellation or an unregistered button. Called by either Beep button.
func EditNotificationBeep()
	local $key = NotificationSoundButtonKey(@GUI_CtrlID)
	if $key = "" then return false
	for $i = 1 to $option_control_count
		if $option_controls[$i][1] <> $key then continueloop
		local $control = $option_controls[$i][0]
		local $sound_row = InArray2D($notification_sounds, $key, $NOTIFICATION_KEY)
		local $parameters
		if $notification_sounds[$sound_row][$NOTIFICATION_KIND] = $NOTIFICATION_SPEECH_PARAMS then
			$parameters = SpeechEditorDialog(GUICtrlRead($control))
		else
			$parameters = BeepEditorDialog(GUICtrlRead($control))
		endif
		if @error then return false
		GUICtrlSetData($control, $parameters)
		return SaveOptionControlByID($control)
	next
	return false
endfunc


; Edits only Speak arguments so period alerts cannot execute Tasks.
; Takes raw parameters and an optional parent window; reads speech voices,
; font preferences and the config window. Returns parameters after Save, or
; empty text with @error 1 after Cancel. Test calls PlaySpeechParameters().
; Text accepts speech tags and literal \n; optional fields accept "-".
; HIIT playback is asynchronous. The raw input and four fields update each other. No preference is
; written here. Notification editor buttons call this modal dialog on demand.
func SpeechEditorDialog($parameters, $parent_window=default)
	if $parent_window = default then $parent_window = $GUI_configeditor
	if $parent_window = $GUI_configeditor then
		PrefsFileDialogOpen()
	elseif $parent_window then
		GUISetState(@SW_DISABLE, $parent_window)
	endif
	local $speech_event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $speech_coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $speech_dialog = GUICreate("Speech Editor", 640, 261, -1, -1, BitOr($WS_CAPTION, $WS_SYSMENU, $WS_POPUP), $WS_EX_TOPMOST, $parent_window)
	local $speech_font = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	GUISetFont($speech_font[1], $speech_font[2], $speech_font[3], $speech_font[0], $speech_dialog)
	GUICtrlCreateLabel("Speak( parameters )    - = use the speech default", 12, 8, 616, 18)
	local $speech_raw = GUICtrlCreateInput($parameters, 12, 28, 616, 22)
	GUICtrlCreateLabel("Spoken text (speech tags allowed)", 12, 58, 616, 18)
	local $speech_controls[4]
	$speech_controls[0] = GUICtrlCreateEdit("", 12, 79, 616, 80, BitOr($ES_MULTILINE, $ES_AUTOVSCROLL, $WS_VSCROLL))
	GUICtrlCreateLabel("Volume", 12, 172, 52, 18)
	$speech_controls[1] = GUICtrlCreateInput("", 66, 168, 68, 22)
	GUICtrlSetTip(-1, "1-100 percent, or - to use the speech default.")
	GUICtrlCreateLabel("Rate", 148, 172, 38, 18)
	$speech_controls[2] = GUICtrlCreateInput("", 188, 168, 68, 22)
	GUICtrlSetTip(-1, "-10 to 10, or - to use the speech default.")
	GUICtrlCreateLabel("Voice", 270, 172, 42, 18)
	$speech_controls[3] = GUICtrlCreateCombo("", 314, 168, 314, 24, $CBS_DROPDOWN)
	GUICtrlSetData(-1, "-" & Chr(30) & GetSpeechVoiceItems())
	local $speech_test = GUICtrlCreateButton("Test", 344, 217, 88, 28)
	local $speech_cancel = GUICtrlCreateButton("Cancel", 442, 217, 88, 28)
	local $speech_save = GUICtrlCreateButton("Save", 540, 217, 88, 28)
	local $speech_previous[4], $speech_last = Chr(0), $speech_saved = false
	local $speech_restart_hooks = DialogHooksSuspend()
	GUISetState(@SW_SHOW, $speech_dialog)
	while true
		local $speech_message = GUIGetMsg()
		if $speech_message = $GUI_EVENT_CLOSE or $speech_message = $speech_cancel then exitloop
		local $speech_text = GUICtrlRead($speech_raw)
		local $speech_parts = SpeechParameterParts($speech_text)
		local $speech_valid = IsArray($speech_parts)
		if $speech_text <> $speech_last then
			if $speech_valid then
				for $speech_part = 0 to 3
					local $speech_value = $speech_parts[$speech_part]
					if $speech_part = 0 then $speech_value = StringReplace($speech_value, "\n", @LF)
					if $speech_part >= 3 then
						_GUICtrlComboBox_SetEditText($speech_controls[$speech_part], $speech_value)
					else
						GUICtrlSetData($speech_controls[$speech_part], $speech_value)
					endif
					$speech_previous[$speech_part] = $speech_value
				next
			endif
			$speech_last = $speech_text
		else
			local $speech_changed = false, $speech_fields[4]
			for $speech_part = 0 to 3
				$speech_fields[$speech_part] = GUICtrlRead($speech_controls[$speech_part])
				if $speech_fields[$speech_part] <> $speech_previous[$speech_part] then $speech_changed = true
				$speech_previous[$speech_part] = $speech_fields[$speech_part]
			next
			if $speech_changed then
				$speech_fields[0] = StringReplace(StringReplace(StringReplace($speech_fields[0], @CRLF, "\n"), @CR, "\n"), @LF, "\n")
				$speech_text = $speech_fields[0]
				if $speech_text <> "" then
					for $speech_part = 1 to 3
						$speech_value = $speech_fields[$speech_part]
						if $speech_value = "" then $speech_value = "-"
						$speech_text &= "|" & $speech_value
					next
				endif
				GUICtrlSetData($speech_raw, $speech_text)
				$speech_last = $speech_text
				$speech_valid = IsArray(SpeechParameterParts($speech_text))
			endif
		endif
		GUICtrlSetState($speech_save, $speech_valid ? $GUI_ENABLE : $GUI_DISABLE)
		GUICtrlSetState($speech_test, $speech_valid ? $GUI_ENABLE : $GUI_DISABLE)
		if $speech_message = $speech_test and $speech_valid then PlaySpeechParameters($speech_text)
		if $speech_message = $speech_save and $speech_valid then
			$parameters = $speech_text
			$speech_saved = true
			exitloop
		endif
		Sleep(10)
	wend
	GUIDelete($speech_dialog)
	AutoItSetOption("GUIOnEventMode", $speech_event_mode)
	AutoItSetOption("GUICoordMode", $speech_coord_mode)
	DialogHooksResume($speech_restart_hooks)
	if $parent_window = $GUI_configeditor then
		PrefsFileDialogClose()
	elseif $parent_window then
		GUISetState(@SW_ENABLE, $parent_window)
		WinActivate($parent_window)
	endif
	if not $speech_saved then return SetError(1, 0, "")
	return $parameters
endfunc


; Keep one occurrence of each Beep parameter, using the last value supplied.
; Takes parameter text without Beep(); returns text in its original order with
; earlier duplicates removed. Bare durations and dur= share the same key.
; Invalid values remain available for editing. No globals or settings are read.
func NormalizeBeepParameters($parameters)
	local $slots = StringSplit($parameters, "|", $STR_NOCOUNT)
	local $seen[]
	local $result = ""
	for $i = UBound($slots)-1 to 1 step -1
		local $key = "dur"
		local $equals = StringInStr($slots[$i], "=")
		if $equals then $key = StringLower(StringLeft($slots[$i], $equals-1))
		if MapExists($seen, $key) then continueloop
		$seen[$key] = true
		$result = "|" & $slots[$i] & $result
	next
	return $slots[0] & $result
endfunc


; Replace or remove a Beep parameter without duplicating another occurrence.
; Takes parameter text, a key (freq for the first slot), value and enabled flag.
; Returns edited text; missing enabled keys are appended, disabled keys removed.
; Bare durations are dur. Normalization retains the last duplicate. No globals.
func SetBeepParameter($parameters, $key, $value, $enabled=true)
	local $slots = StringSplit(NormalizeBeepParameters($parameters), "|", $STR_NOCOUNT)
	if $key = "freq" then $slots[0] = $value
	local $result = $slots[0]
	local $found = $key = "freq"
	for $i = 1 to UBound($slots)-1
		local $slot_key = "dur"
		local $equals = StringInStr($slots[$i], "=")
		if $equals then $slot_key = StringLower(StringLeft($slots[$i], $equals-1))
		if $slot_key = $key then
			$found = true
			if $enabled then $result &= "|" & $key & "=" & $value
		else
			$result &= "|" & $slots[$i]
		endif
	next
	if not $found and $enabled then $result &= "|" & $key & "=" & $value
	return $result
endfunc


; Create a bounded decimal field without Windows rounding its buddy text.
; Takes initial text, position, size, inclusive bounds, tooltip and optional
; duration flag (ms/s units, bounds in milliseconds). Returns
; [input ID, spinner ID, fixed edit width]. Width fits range limits and two
; decimal places; longer fractions scroll without changing the width.
; Registers the spinner in beep_editor_numbers for
; BeepNumberNotify(); the dialog unregisters both on close. Decimal and signed
; text is validated by BeepEditorDialog(), rather than the integer ES_NUMBER.
func CreateBeepNumber($value, $x, $y, $width, $height, $minimum, $maximum, $tip, $duration=false)
	local $input_face = ReadFontPrefs("inputbox_font", $INPUTBOX_FONT_DEFAULT)
	$tip &= @LF & "Range: " & $minimum & " to " & $maximum & ". Step: 1; fractions are retained."
	local $input = GUICtrlCreateInput($value, $x, $y, $width, $height, $ES_AUTOHSCROLL)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	local $spin = GUICtrlCreateUpdown($input, BitOr($UDS_ALIGNRIGHT, $UDS_ARROWKEYS, $UDS_NOTHOUSANDS))
	GUICtrlSetLimit($spin, Int($maximum), Int($minimum))
	local $sizing_text = (Int($maximum)-1) & ".99"
	if $minimum < 0 then $sizing_text = (Int($minimum)+1) & ".99"
	local $limit_text = String($maximum)
	if $duration then
		$sizing_text &= "ms"
		$limit_text &= "ms"
	endif
	local $number_width = FitLabelWidth($input, $sizing_text, 32767, 10)
	local $limit_width = FitLabelWidth($input, $limit_text, 32767, 10)
	if $limit_width > $number_width then $number_width = $limit_width
	local $entry[4] = [$input, $minimum, $maximum, $duration]
	$beep_editor_numbers[String(GUICtrlGetHandle($spin))] = $entry
	RegisterNotify(GUICtrlGetHandle($spin), "BeepNumberNotify")
	GUICtrlSetTip($input, $tip)
	GUICtrlSetTip($spin, $tip)
	local $fixed = BitOr($GUI_DOCKLEFT, $GUI_DOCKTOP, $GUI_DOCKSIZE)
	GUICtrlSetResizing($input, $fixed)
	GUICtrlSetResizing($spin, $fixed)
	local $controls[3] = [$input, $spin, $number_width]
	return $controls
endfunc


; Step a Beep field by whole units while retaining its fractional component.
; RegisterNotify supplies the native message; beep_editor_numbers supplies
; the input ID, bounds and duration flag. Seconds step by 1s; other values
; step by 1. Returns 1 for a handled delta, preventing Windows'
; integer update, or GUI_RUNDEFMSG for other notifications. Only the field
; text changes; BeepEditorDialog validates it and edits the parameter string.
func BeepNumberNotify($window, $message, $parameter, $data)
	#forceref $window, $message, $parameter
	local $change = DllStructCreate("hwnd from;uint_ptr id;int code;int position;int delta", $data)
	if DllStructGetData($change, "code") <> $BEEP_NUMBER_DELTA then return $GUI_RUNDEFMSG
	local $key = String(HWnd(DllStructGetData($change, "from")))
	if not MapExists($beep_editor_numbers, $key) then return $GUI_RUNDEFMSG
	local $entry = $beep_editor_numbers[$key]
	local $text = GUICtrlRead($entry[0]), $suffix = "", $step = 1
	local $value = Number($text)
	if $entry[3] then
		$value = UserTimeToUnitTime($text)
		if StringRight($text, 2) = "ms" then
			$suffix = "ms"
		elseif StringRight($text, 1) = "s" then
			$suffix = "s"
			$step = 1000
		endif
	endif
	$value -= DllStructGetData($change, "delta")*$step
	if $value < $entry[1] then $value = $entry[1]
	if $value > $entry[2] then $value = $entry[2]
	if $suffix = "s" then $value /= 1000
	GUICtrlSetData($entry[0], $value & $suffix)
	return 1
endfunc


; Fit Beep audio controls into at most two rows without wrapping the input.
; Reads beep_editor_layout's window, font-size ratio, headers, captions,
; fields, spinners,
; envelope labels, description and buttons. Uses FitLabelWidth() with each
; control's font;
; numeric widths are fixed at creation, with adjacent native spinner widths.
; Returns false for another window, re-entry or unchanged geometry;
; true after positioning controls and setting width limits and automatic height.
; RegisterSized() calls on resize; the editor calls once before showing.
func LayoutBeepEditor($dialog)
	if not IsMap($beep_editor_layout) then return false
	if $beep_editor_layout["window"] <> $dialog or $beep_editor_layout["busy"] then return false
	local $client = WinGetClientSize($dialog)
	local $outer = WinGetPos($dialog)
	if not IsArray($client) or not IsArray($outer) then return false
	local $dialog_ratio = $beep_editor_layout["ratio"]
	local $margin = Int(12*$dialog_ratio), $top = Int(62*$dialog_ratio), $gap = Int(10*$dialog_ratio)
	local $row_gap = Int(9*$dialog_ratio), $button_space = Int(41*$dialog_ratio)
	local $input_height = Int(20*$dialog_ratio), $label_height = Int(21*$dialog_ratio)
	local $headers = $beep_editor_layout["headers"], $captions = $beep_editor_layout["captions"]
	local $fields = $beep_editor_layout["fields"], $spins = $beep_editor_layout["spins"], $stages = $beep_editor_layout["stages"]
	if $client[0] = $beep_editor_layout["width"] and $client[1] = $beep_editor_layout["height"] then return false
	$beep_editor_layout["busy"] = true
	local $order[8] = [0, 1, 2, 3, 4, 6, 7, 5]
	local $blocks[8][4], $input_widths = $beep_editor_layout["input_widths"], $label_widths[8], $stage_widths[4]
	local $spin_width = _WinAPI_GetSystemMetrics($SM_CXVSCROLL)
	local $header_offset = Int(3*$dialog_ratio), $text_gap = Int(4*$dialog_ratio)
	local $largest = 0, $total = 0
	for $i = 0 to UBound($headers)-1
		local $padding = $OPTION_CHECKBOX_PAD
		if $i = 0 then $padding = 4
		$label_widths[$i] = FitLabelWidth($headers[$i], $captions[$i], 32767, $padding)
		local $caption_height = FitLabelHeight($headers[$i], $captions[$i], $label_widths[$i])+$header_offset+$text_gap
		if $caption_height > $label_height then $label_height = $caption_height
		local $entry_height = FitLabelHeight($fields[$i][0], "Ag", $input_widths[$i][0], 0, 8)
		if $entry_height > $input_height then $input_height = $entry_height
		$blocks[$i][0] = $label_widths[$i]
		if $i = 5 then
			for $stage = 0 to 3
				$stage_widths[$stage] = FitLabelWidth($stages[$stage], GUICtrlRead($stages[$stage]), 32767, 4)
				$blocks[$i][0] += $gap+$stage_widths[$stage]+4+$input_widths[$i][$stage]+$spin_width
			next
		else
			local $field_width = $input_widths[$i][0]
			if $i <> 3 then $field_width += $spin_width
			if $field_width > $blocks[$i][0] then $blocks[$i][0] = $field_width
		endif
		if $blocks[$i][0] > $largest then $largest = $blocks[$i][0]
		$total += $blocks[$i][0]+$gap
	next

	for $i = 0 to UBound($headers)-1
		$blocks[$i][1] = $label_height+$input_height
		if $i = 5 then $blocks[$i][1] = $label_height
	next

	; Keep the seven ordinary controls on the first row, with ADSR last.
	; ADSR can share that row or wrap as one block onto the second row.
	local $first_row_width = $total-$blocks[5][0]-2*$gap
	local $low = $first_row_width
	if $largest > $low then $low = $largest
	$low += 2*$margin
	local $width = $client[0]
	if $width < $low then $width = $low
	local $effective_y = Int(9*$dialog_ratio), $effective_width = $width-2*$margin-2
	local $effective_text = GUICtrlRead($beep_editor_layout["effective"])
	if $effective_text = "" then $effective_text = "Ag"
	local $effective_height = FitLabelHeight($beep_editor_layout["effective"], $effective_text, $effective_width, Int(18*$dialog_ratio))
	local $command_y = $effective_y+$effective_height+$text_gap
	local $command_rect = ControlGetPos($dialog, "", $beep_editor_layout["input"])
	local $command_height = $command_rect[3]
	local $test_y = $command_y+Int(($command_height-$TASK_PREVIEW_SIZE)/2)
	local $controls_top = $command_y+$command_height+$gap
	if $test_y+$TASK_PREVIEW_SIZE+$gap > $controls_top then $controls_top = $test_y+$TASK_PREVIEW_SIZE+$gap
	if $controls_top > $top then $top = $controls_top
	local $x = $margin, $y = $top, $row_height = 0
	for $index = 0 to UBound($order)-1
		local $block = $order[$index]
		if $x > $margin and $x+$blocks[$block][0] > $width-$margin then
			$y += $row_height+$row_gap
			$x = $margin
			$row_height = 0
		endif
		$blocks[$block][2] = $x
		$blocks[$block][3] = $y
		if $blocks[$block][1] > $row_height then $row_height = $blocks[$block][1]
		$x += $blocks[$block][0]+$gap
	next
	local $height = $y+$row_height+$button_space
	local $frame_width = $outer[2]-$client[0], $frame_height = $outer[3]-$client[1]
	RegisterMinMax($dialog, $low+$frame_width, $height+$frame_height, $height+$frame_height)
	if $width <> $client[0] or $height <> $client[1] then WinMove($dialog, "", default, default, $width+$frame_width, $height+$frame_height)
	for $i = 0 to UBound($headers)-1
		$x = $blocks[$i][2]
		$y = $blocks[$i][3]
		local $header_y = $y
		if $i = 0 then $header_y += $header_offset
		GUICtrlSetPos($headers[$i], $x, $header_y, $label_widths[$i], $i = 0 ? $label_height-$header_offset : $label_height)
		if $i = 5 then
			$x += $label_widths[$i]
			for $stage = 0 to 3
				$x += $gap
				GUICtrlSetPos($stages[$stage], $x, $y+$header_offset, $stage_widths[$stage], $label_height-$header_offset)
				$x += $stage_widths[$stage]+4
				GUICtrlSetPos($spins[$i][$stage], $x+$input_widths[$i][$stage], $y, $spin_width, $input_height)
				GUICtrlSetPos($fields[$i][$stage], $x, $y, $input_widths[$i][$stage]+$spin_width, $input_height)
				$x += $input_widths[$i][$stage]+$spin_width
			next
		else
			if $spins[$i][0] then GUICtrlSetPos($spins[$i][0], $x+$input_widths[$i][0], $y+$label_height, $spin_width, $input_height)
			GUICtrlSetPos($fields[$i][0], $x, $y+$label_height, $input_widths[$i][0]+($i = 3 ? 0 : $spin_width), $input_height)
		endif
	next
	GUICtrlSetPos($beep_editor_layout["effective"], $margin+2, $effective_y, $effective_width, $effective_height)
	GUICtrlSetPos($beep_editor_layout["input"], $margin, $command_y, $width-2*$margin-$TASK_PREVIEW_SIZE, $command_height)
	GUICtrlSetPos($beep_editor_layout["test"], $width-$TASK_PREVIEW_SIZE-$margin, $test_y, $TASK_PREVIEW_SIZE, $TASK_PREVIEW_SIZE)
	local $button_padding = Int($BEEP_EDITOR_BUTTON_PADDING*$dialog_ratio), $button_height = Int(24*$dialog_ratio)
	local $cancel_width = FitLabelWidth($beep_editor_layout["cancel"], "Cancel", 32767, Int(16*$dialog_ratio))
	local $save_width = FitLabelWidth($beep_editor_layout["save"], "Save", 32767, Int(16*$dialog_ratio))
	local $button_y = $height-$button_padding-$button_height
	local $drag_x = $button_padding*2+$cancel_width
	GUICtrlSetPos($beep_editor_layout["cancel"], $button_padding, $button_y, $cancel_width, $button_height)
	GUICtrlSetPos($beep_editor_layout["drag"], $drag_x, $button_y, $width-$drag_x-$button_padding*2-$save_width, $button_height)
	GUICtrlSetPos($beep_editor_layout["save"], $width-$button_padding-$save_width, $button_y, $save_width, $button_height)
	$beep_editor_layout["width"] = $width
	$beep_editor_layout["height"] = $height
	$beep_editor_layout["busy"] = false
	return true
endfunc


; Reflow only the audio parameter blocks during a Beep Editor width change.
; RegisterSized supplies the window and message fields. LayoutBeepEditor reads
; the active editor's controls and fits its height. Returns GUI_RUNDEFMSG so
; Windows completes normal resize processing; other dialogs are unaffected.
func BeepEditorSized($window, $message, $parameter, $data)
	#forceref $message, $parameter, $data
	LayoutBeepEditor($window)
	return $GUI_RUNDEFMSG
endfunc


; Builds and tests Beep parameters before returning them to the calling input.
; Reads ini_path/my_name for geometry, dialog_font for the controls,
; font_mono for the command input and keybind_volume for preview gain. An omitted parent uses GUI_configeditor; a supplied parent is disabled
; during editing and enabled on exit. ParseToneNote validates the parameters
; and supplies effective values; DoBeep plays only on Test. Returns parameter
; text on Save, or empty text with @error=1 on Cancel/close. Only geometry is
; saved here. Callers save sound settings or replace selected Task arguments.
; Duplicate keys retain the last value.
func BeepEditorDialog($parameters, $parent_window=default)
	if $parent_window = default then $parent_window = $GUI_configeditor
	local const $TITLE = "Beep Editor"
	local const $MIN_WIDTH = 620, $MIN_HEIGHT = 144
	local const $FIELD_WIDTH = 140
	local $keys[8] = ["freq", "dur", "vol", "wave", "pan", "adsr", "phase", "duty"]
	local $captions[8] = ["Frequency (Hz)", "Duration", "Volume (%)", "Wave", "Pan", "ADSR", "Phase", "Duty (%)"]
	local $defaults[8] = ["500", "1000", "100", "sine", "0", "5,0,100,5", "0", "50"]
	local $tips[8] = ["Frequency in hertz (Hz), 37 to 32767. Sets the tone's pitch.", _
		"Tone duration, 10ms to 10s. This field and the command input accept ms or s; a number without a unit means milliseconds.", _
		"Tone volume, 0 to 100 percent. Uses KeyBind Volume setting.", "Waveform: sine, triangle or square.", _
		"Stereo position: -100 is fully left, 0 is centre, 100 is fully right.", _
		"Attack and decay times, sustain level and release time. Attack/decay/release are scaled proportionally if their total exceeds the tone duration.", _
		"Starting phase in degrees. 360 degrees is one cycle; negative values are allowed. Playback wraps the value into 0 up to, but excluding, 360 degrees.", _
		"Duty cycle. Triangle: 0 to 100 percent rising time; 0% gives a descending ramp, 100% an ascending ramp. Square: 1 to 99 percent high time." & @LF & _
		"Triangle: 50% gives equal rise/fall times; below 50% gives fast rise/slow fall; above 50% gives slow rise/fast fall. Sine ignores this parameter."]
	local $boxes[8], $headers[8], $stage_controls[4], $fields[8][4], $spins[8][4], $input_widths[8][4], $previous[8]
	local $minimums[8] = [37, 10, 0, 0, -100, 0, -360, 0]
	local $maximums[8] = [32767, 10000, 100, 0, 100, 10000, 360, 100]
	local $stage_labels[4] = ["Attack", "Decay", "Sustain", "Release"]
	local $stage_tips[4] = ["Attack time in milliseconds: fade from silence to full level.", "Decay time in milliseconds: fall from full level to the sustain level.", _
		"Sustain level, 0 to 100 percent of the tone's volume.", "Release time in milliseconds: fade from the sustain level to silence at the end of the tone."]

	if $parent_window = $GUI_configeditor then
		PrefsFileDialogOpen()
	elseif $parent_window then
		GUISetState(@SW_DISABLE, $parent_window)
	endif
	local $event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $spot = DialogRecallPos($TITLE, $ini_path, $my_name)
	local $dialog_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $input_face = ReadFontPrefs("inputbox_font", $INPUTBOX_FONT_DEFAULT)
	local $dialog_ratio = $dialog_face[1]/8.5
	if $input_face[1] > $dialog_face[1] then $dialog_ratio = $input_face[1]/8.5
	local $dialog = GUICreate($TITLE, $MIN_WIDTH, $MIN_HEIGHT, $spot[0], $spot[1], _
		BitOr($WS_CAPTION, $WS_POPUP, $WS_SYSMENU, $WS_SIZEBOX), $WS_EX_TOPMOST, $parent_window)
	GUISetFont($dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0], $dialog)
	local $window = WinGetPos($dialog)
	local $client = WinGetClientSize($dialog)
	; Restore width and position; the audio controls determine the height.
	if $spot[2] > $window[2] then $window[2] = $spot[2]
	WinMove($dialog, "", default, default, $window[2], $window[3])
	$client = SnapWindowToMin($dialog, $MIN_WIDTH, $MIN_HEIGHT)
	local $width = $client[0], $height = $client[1]
	local $fixed = BitOr($GUI_DOCKLEFT, $GUI_DOCKTOP, $GUI_DOCKSIZE)
	local $stretch = BitOr($GUI_DOCKLEFT, $GUI_DOCKRIGHT, $GUI_DOCKTOP, $GUI_DOCKHEIGHT)
	local $effective = GUICtrlCreateLabel("", 14, 9, $width-26, 18)
	GUICtrlSetResizing($effective, $fixed)
	local $input = GUICtrlCreateInput($parameters, 12, 27, $width-$TASK_PREVIEW_SIZE-24, 24, $ES_AUTOHSCROLL)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetResizing($input, $stretch)
	GUICtrlSetTip($input, "The parameters for the Beep() command.")

	for $i = 0 to UBound($keys)-1
		local $x = 12, $y = 62
		if $i = 0 then
			$headers[$i] = GUICtrlCreateLabel($captions[$i], $x, $y+3, $FIELD_WIDTH, 18)
		else
			$boxes[$i] = GUICtrlCreateCheckbox($captions[$i], $x, $y, $keys[$i] = "adsr" ? 60 : $FIELD_WIDTH, 21)
			$headers[$i] = $boxes[$i]
		endif
		GUICtrlSetTip(-1, $tips[$i])
		GUICtrlSetResizing(-1, $fixed)
		if $keys[$i] = "adsr" then
			local $stages = StringSplit($defaults[$i], ",", $STR_NOCOUNT)
			for $stage = 0 to 3
				$stage_controls[$stage] = GUICtrlCreateLabel($stage_labels[$stage], 82+$stage*130, $y+3, 45, 16)
				GUICtrlSetTip(-1, $stage_tips[$stage])
				GUICtrlSetResizing(-1, $fixed)
				local $stage_maximum = $maximums[$i]
				if $stage = 2 then $stage_maximum = 100
				local $controls = CreateBeepNumber($stages[$stage], 127+$stage*130, $y, 78, 20, 0, $stage_maximum, $stage_tips[$stage])
				$fields[$i][$stage] = $controls[0]
				$spins[$i][$stage] = $controls[1]
				$input_widths[$i][$stage] = $controls[2]
			next
		elseif $keys[$i] = "wave" then
			$fields[$i][0] = GUICtrlCreateCombo("", $x, $y+21, $FIELD_WIDTH, 22, BitOr($CBS_DROPDOWNLIST, $WS_VSCROLL))
			GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
			GUICtrlSetData(-1, "sine" & Chr(30) & "triangle" & Chr(30) & "square", $defaults[$i])
			$input_widths[$i][0] = FitLabelWidth($fields[$i][0], "triangle", 32767, _WinAPI_GetSystemMetrics($SM_CXVSCROLL)+10)
		else
			local $number_controls = CreateBeepNumber($defaults[$i], $x, $y+21, $FIELD_WIDTH, 20, $minimums[$i], $maximums[$i], $tips[$i], $i = 1)
			$fields[$i][0] = $number_controls[0]
			$spins[$i][0] = $number_controls[1]
			$input_widths[$i][0] = $number_controls[2]
		endif
		GUICtrlSetTip($fields[$i][0], $tips[$i])
		GUICtrlSetResizing($fields[$i][0], $fixed)
	next
	local $test = GUICtrlCreateIcon("shell32.dll", $VOICE_TEST_ICON, $width-$TASK_PREVIEW_SIZE-12, 23, $TASK_PREVIEW_SIZE, $TASK_PREVIEW_SIZE)
	GUICtrlSetTip($test, "Test this Beep at the configured KeyBind volume.")
	GUICtrlSetResizing($test, BitOr($GUI_DOCKRIGHT, $GUI_DOCKTOP, $GUI_DOCKSIZE))
	local $button_y = $height-$BEEP_EDITOR_BUTTON_PADDING-24
	local $drag_x = $BEEP_EDITOR_BUTTON_PADDING*2+$BEEP_EDITOR_CANCEL_WIDTH
	local $cancel = GUICtrlCreateButton("Cancel", $BEEP_EDITOR_BUTTON_PADDING, $button_y, $BEEP_EDITOR_CANCEL_WIDTH, 24)
	GUICtrlSetResizing($cancel, $fixed)
	local $save = GUICtrlCreateButton("Save", $width-$BEEP_EDITOR_BUTTON_PADDING-$BEEP_EDITOR_BUTTON_WIDTH, $button_y, $BEEP_EDITOR_BUTTON_WIDTH, 24, $BS_DEFPUSHBUTTON)
	GUICtrlSetResizing($save, $fixed)
	local $drag = GUICtrlCreateLabel("", $drag_x, $button_y, $width-$drag_x-$BEEP_EDITOR_BUTTON_PADDING*2-$BEEP_EDITOR_BUTTON_WIDTH, 24, BitOr($SS_NOTIFY, $SS_LEFT), $GUI_WS_EX_PARENTDRAG)
	GUICtrlSetTip($drag, $TIP_DRAG)
	GUICtrlSetResizing($drag, $fixed)
	PadDialogInputs($dialog)
	local $layout[]
	$layout["window"] = $dialog
	$layout["ratio"] = $dialog_ratio
	$layout["effective"] = $effective
	$layout["input"] = $input
	$layout["test"] = $test
	$layout["headers"] = $headers
	$layout["captions"] = $captions
	$layout["fields"] = $fields
	$layout["spins"] = $spins
	$layout["stages"] = $stage_controls
	$layout["cancel"] = $cancel
	$layout["save"] = $save
	$layout["drag"] = $drag
	$layout["width"] = 0
	$layout["input_widths"] = $input_widths
	$layout["height"] = 0
	$layout["busy"] = false
	$beep_editor_layout = $layout
	RegisterSized($dialog, "BeepEditorSized")
	LayoutBeepEditor($dialog)
	local $restart_hooks = DialogHooksSuspend()
	GUISetState(@SW_SHOW, $dialog)
	local $last_text = Chr(0), $validated_text = Chr(0), $saved = false, $valid = false, $last_valid = -1, $last_fields_valid = true

	while true
		Sleep(25)
		local $message = GUIGetMsg()
		if $message = $GUI_EVENT_CLOSE or $message = $cancel then exitloop
		local $text = NormalizeBeepParameters(GUICtrlRead($input))
		if $text <> GUICtrlRead($input) then
			local $caret = _GUICtrlEdit_GetSel($input)
			GUICtrlSetData($input, $text)
			_GUICtrlEdit_SetSel($input, $caret[0], $caret[1])
		endif
		local $syncing = $text <> $last_text
		if $syncing then
			local $values[]
			local $slots = StringSplit($text, "|", $STR_NOCOUNT)
			$values["freq"] = $slots[0]
			for $i = 1 to UBound($slots)-1
				local $equals = StringInStr($slots[$i], "=")
				local $key = "dur", $value = $slots[$i]
				if $equals then
					$key = StringLower(StringLeft($slots[$i], $equals-1))
					$value = StringMid($slots[$i], $equals+1)
				endif
				$values[$key] = $value
			next
			; Show effective numeric values, including duration units converted to ms.
			local $parsed = ParseToneNote($text, "Beep", true)
			if not @error then
				for $i = 0 to 4
					if $i <> 1 and MapExists($values, $keys[$i]) then $values[$keys[$i]] = $parsed[$i]
				next
				if MapExists($values, "dur") then
					if not StringRegExp($values["dur"], "^\d+(?:\.\d+)?(?:ms|s)?$") then $values["dur"] = $parsed[1]
				endif
				if MapExists($values, "adsr") then $values["adsr"] = $parsed[5] & "," & $parsed[6] & "," & $parsed[7] & "," & $parsed[8]
				if MapExists($values, "phase") then $values["phase"] = $parsed[9]
				if MapExists($values, "duty") then $values["duty"] = $parsed[10]
			endif
			for $i = 0 to UBound($keys)-1
				local $present = MapExists($values, $keys[$i])
				if $i then GUICtrlSetState($boxes[$i], $present ? $GUI_CHECKED : $GUI_UNCHECKED)
				if $present then
					if $keys[$i] = "adsr" then
						local $parts = StringSplit($values[$keys[$i]], ",", $STR_NOCOUNT)
						for $stage = 0 to 3
							local $part = ""
							if $stage < UBound($parts) then $part = $parts[$stage]
							if GUICtrlRead($fields[$i][$stage]) <> $part then GUICtrlSetData($fields[$i][$stage], $part)
						next
					elseif $keys[$i] = "wave" then
						SelectComboBoxExact($fields[$i][0], StringLower($values[$keys[$i]]))
					else
						if GUICtrlRead($fields[$i][0]) <> $values[$keys[$i]] then GUICtrlSetData($fields[$i][0], $values[$keys[$i]])
					endif
				endif
				local $enabled = $present
				if $keys[$i] = "duty" then
					local $wave = "sine"
					if MapExists($values, "wave") then $wave = StringLower($values["wave"])
					$minimums[$i] = 0
					$maximums[$i] = 100
					if $wave = "square" then
						$minimums[$i] = 1
						$maximums[$i] = 99
					endif
					local $duty_spin_key = String(GUICtrlGetHandle($spins[$i][0]))
					local $duty_entry = $beep_editor_numbers[$duty_spin_key]
					$duty_entry[1] = $minimums[$i]
					$duty_entry[2] = $maximums[$i]
					$beep_editor_numbers[$duty_spin_key] = $duty_entry
					GUICtrlSetLimit($spins[$i][0], $maximums[$i], $minimums[$i])
					GUICtrlSetTip($spins[$i][0], $tips[$i])
					$enabled = $present and ($wave = "square" or $wave = "triangle")
				endif
				for $stage = 0 to 3
					if $fields[$i][$stage] then GUICtrlSetState($fields[$i][$stage], $enabled ? $GUI_ENABLE : $GUI_DISABLE)
					if $spins[$i][$stage] then GUICtrlSetState($spins[$i][$stage], $enabled ? $GUI_ENABLE : $GUI_DISABLE)
				next
			next
			$last_text = $text
		endif

		local $fields_valid = true
		for $i = 0 to UBound($keys)-1
			local $field_valid = true
			if $keys[$i] <> "wave" and BitAND(GUICtrlGetState($fields[$i][0]), $GUI_ENABLE) then
				for $stage = 0 to 3
					if not $fields[$i][$stage] then continueloop
					local $number_text = GUICtrlRead($fields[$i][$stage])
					local $maximum = $maximums[$i]
					if $keys[$i] = "adsr" and $stage = 2 then $maximum = 100
					local $number = Number($number_text)
					local $number_pattern = "^-?\d+(?:\.\d+)?$"
					if $i = 1 then
						$number_pattern = "^\d+(?:\.\d+)?(?:ms|s)?$"
						$number = UserTimeToUnitTime($number_text)
					endif
					if not StringRegExp($number_text, $number_pattern) or $number < $minimums[$i] or $number > $maximum then $field_valid = false
				next
			endif
			if not $field_valid then $fields_valid = false
			local $field_text = GUICtrlRead($fields[$i][0])
			if $keys[$i] = "adsr" then
				for $stage = 1 to 3
					$field_text &= "," & GUICtrlRead($fields[$i][$stage])
				next
			endif
			if not $syncing and (($i > 0 and $message = $boxes[$i]) or ($field_valid and ($field_text <> $previous[$i] or ($keys[$i] = "wave" and $message = $fields[$i][0])))) then
				local $field_enabled = true
				if $i then $field_enabled = GUICtrlRead($boxes[$i]) = $GUI_CHECKED
				$text = SetBeepParameter($text, $keys[$i], $field_text, $field_enabled)
				GUICtrlSetData($input, $text)
			endif
			$previous[$i] = $field_text
		next
		if $text <> $validated_text or $fields_valid <> $last_fields_valid then
			local $note = ParseToneNote($text, "Beep", true)
			$valid = not @error and not StringRegExp($text, "[\x00-\x20\x7F]") and $fields_valid
			if $valid <> $last_valid then
				GUICtrlSetState($save, $valid ? $GUI_ENABLE : $GUI_DISABLE)
				GUICtrlSetState($test, $valid ? $GUI_ENABLE : $GUI_DISABLE)
				$last_valid = $valid
			endif
			local $effective_text = "Invalid Beep parameters. Check the numbers and their limits."
			if $valid then
				local $details[8] = [$note[0] & " Hz", $note[1] & " ms", "volume " & $note[2] & "%", $note[3], "pan " & $note[4], _
					"ADSR " & $note[5] & "," & $note[6] & "," & $note[7] & "," & $note[8], "phase " & $note[9], "duty " & $note[10] & "%"]
				$effective_text = $details[0]
				local $description_slots = StringSplit($text, "|", $STR_NOCOUNT)
				for $slot_index = 1 to UBound($description_slots)-1
					local $description_key = "dur"
					local $description_equals = StringInStr($description_slots[$slot_index], "=")
					if $description_equals then $description_key = StringLower(StringLeft($description_slots[$slot_index], $description_equals-1))
					for $detail_index = 1 to UBound($keys)-1
						if $keys[$detail_index] <> $description_key then continueloop
						$effective_text &= ", " & $details[$detail_index]
						exitloop
					next
				next
			endif
			if GUICtrlRead($effective) <> $effective_text then
				GUICtrlSetData($effective, $effective_text)
				$beep_editor_layout["width"] = 0
				LayoutBeepEditor($dialog)
			endif
			$validated_text = $text
			$last_fields_valid = $fields_valid
		endif
		if $message = $test and $valid then DoBeep($text, true, $keybind_volume)
		if $message = $save and $valid then
			$parameters = $text
			$saved = true
			exitloop
		endif
	wend
	for $i = 0 to UBound($keys)-1
		for $stage = 0 to 3
			if not $spins[$i][$stage] then continueloop
			local $spin_key = String(GUICtrlGetHandle($spins[$i][$stage]))
			UnregisterNotify(GUICtrlGetHandle($spins[$i][$stage]))
			MapRemove($beep_editor_numbers, $spin_key)
		next
	next
	UnregisterSized($dialog)
	$beep_editor_layout = 0
	DialogSavePos($TITLE, WinGetPos($dialog), $ini_path, $my_name)
	UnregisterMinMax($dialog)
	GUIDelete($dialog)
	AutoItSetOption("GUIOnEventMode", $event_mode)
	AutoItSetOption("GUICoordMode", $coord_mode)
	DialogHooksResume($restart_hooks)
	if $parent_window = $GUI_configeditor then
		PrefsFileDialogClose()
	elseif $parent_window then
		GUISetState(@SW_ENABLE, $parent_window)
		WinActivate($parent_window)
	endif
	if not $saved then return SetError(1, 0, "")
	return $parameters
endfunc


; Show the current colors in the group wells.
func RefreshColorButtons()
	for $i = 0 to UBound($color_wells)-1
		if not $color_wells[$i] then continueloop
		GUICtrlSetBkColor($color_wells[$i], Number(GetTriggerColor($i)))
	next
endfunc


; Current value of a Colors group pref, by row index. Read directly;
; Execute() cannot see these globals, so no cleverness here.
func GetTriggerColor($index)
	switch $index
		case 0
			return $hotkey_color
		case 1
			return $always_trigger_color
		case 2
			return $exact_match_color
		case 3
			return $always_and_exact_color
		case 4
			return $disabled_color
		case 5
			return $countdown_text_color
		case 6
			return $warning_color
		case 7
			return $countdown_background_color
	endswitch
	return 0
endfunc



; Saves a Colors preference as uppercase six-digit HTML RGB hex without #.
; Takes a row index and numeric, HTML hex or AutoIt hex color. Reads
; color_keys, the current color, configeditor_open, ini_path and my_name.
; Returns false for an invalid row or failed save without changing live or
; previous colors; true after saving and updating both values. CountDown
; colors refresh open timers immediately; warning colors also refresh open
; Options warnings. The chooser, previous-color labels and KeyBind() call
; this. Native numbers remain numbers when recalled by a previous label.
func SetTriggerColor($index, $picked)

	if $index < 0 or $index > UBound($color_keys)-1 then return false
	$picked = ParseColorValue($picked)
	local $old = GetTriggerColor($index)
	local $changes[]
	$changes[$color_keys[$index]] = Hex($picked, 6)
	if not SaveIniSectionChanges($my_name, $changes) then return false
	if $picked <> $old then
		$color_previous[$index] = $old
		$color_has_previous[$index] = true
	endif

	switch $index
		case 0
			$hotkey_color = $picked
		case 1
			$always_trigger_color = $picked
		case 2
			$exact_match_color = $picked
		case 3
			$always_and_exact_color = $picked
		case 4
			$disabled_color = $picked
		case 5
			$countdown_text_color = $picked
			RefreshCountDownAppearance()
		case 6
			$warning_color = $picked
			RefreshCountDownAppearance()
			if $configeditor_open then
				RefreshOptionWarningColors()
				GUICtrlSetColor($label_sentinel_paused, $warning_color)
			endif
		case 7
			$countdown_background_color = $picked
			RefreshCountDownAppearance()
		case else
			return false
	endswitch

	return true
endfunc



; Pick a list color from the Colors group.
; Saves immediately, then the well and both lists show the new color.
func ChooseTriggerColor()

	local $button = @GUI_CtrlID

	for $i = 0 to UBound($color_wells)-1
		if $color_wells[$i] <> $button then continueloop
		local $picked = _ChooseColor(2, Number(GetTriggerColor($i)), 2, $GUI_configeditor)
		if @error or $picked = -1 then return false
		if not SetTriggerColor($i, $picked) then return false
		RefreshColorButtons()
		RefreshWindowTriggerRowColors()
		RefreshHotKeyRowColors()
		return true
	next

	return false
endfunc



; Shows or hides the shared task input row for the current tab.
; Used when switching tabs and toggling task history.
;
func ShowSharedTaskControls()
	UpdateTaskBeepButton(true)
	local $state = $GUI_SHOW
	if $current_tab = 4 then $state = $GUI_HIDE
	GUICtrlSetState($group_task, $state)
	GUICtrlSetState($input_task, $state)
	GUICtrlSetState($butt_test_task, $state)
	if $task_history = $OFF then $state = $GUI_HIDE
	GUICtrlSetState($butt_task_history, $state)
endfunc



; Sets the strings of certain buttons to their alternative (modified) functions.
; We don't do all this in the loop because it would waste CPU. Instead we set a
; timed function to check Shift is /still/ down, and if not, reset the controls
; back to their original state.
;
func SetModShiftDown()

	; Shift is DOWN.
	debug("SetModShiftDown() Shift activated...", @ScriptLineNumber, 3)

	GUICtrlSetData($butt_del_schedule, ChrW(8634)) ; or 11148
	GUICtrlSetData($butt_save_task_type, "Revert")
	GUICtrlSetData($butt_save_task_global, "Revert")
	GUICtrlSetState($butt_test_voice, $GUI_HIDE)
	GUICtrlSetState($butt_edit_voice_test, $GUI_SHOW)

	; Ctrl+Shift.
	if _IsPressed($VK_CONTROL) then
		debug("SetModShiftDown() Ctrl+Shift activated...", @ScriptLineNumber, 3)
		GUICtrlSetData($butt_add_app, "Undo")

		if GotBackupApps() then
			GUICtrlSetState($butt_add_app, $GUI_ENABLE)
		else
			GUICtrlSetState($butt_add_app, $GUI_DISABLE)
		endif
	elseif $current_hotkey_app <> $GLOBALS then
		GUICtrlSetData($butt_add_app, "Delete App")
	endif

	if @Compiled then
		; Ctrl+Shift.
		if _IsPressed($VK_CONTROL) then
			debug("SetModShiftDown(@Compiled) Ctrl+Shift activated...", @ScriptLineNumber, 4)
			GUICtrlSetImage($butt_insert_task_global, $icon_switch, $icon_switch_index, 0)
			GUICtrlSetImage($butt_insert_task_type, $icon_switch, $icon_switch_index, 0)
		else
			GUICtrlSetImage($butt_insert_task_global, $icon_arrow2, $icon_arrow2_index, 0)
			GUICtrlSetImage($butt_insert_task_type, $icon_arrow2, $icon_arrow2_index, 0)
		endif
	else
		if _IsPressed($VK_CONTROL) then
			debug("SetModShiftDown() Ctrl+Shift activated...", @ScriptLineNumber, 4)
			GUICtrlSetImage($butt_insert_task_global, $switch_arrow_local, 0, 0)
			GUICtrlSetImage($butt_insert_task_type, $switch_arrow_local, 0, 0)
		else
			GUICtrlSetImage($butt_insert_task_global, $export_arrow_local, 0, 0)
			GUICtrlSetImage($butt_insert_task_type, $export_arrow_local, 0, 0)
		endif
	endif

	AdLibRegister("CheckShiftDown", 50)
	$mod_shift_down = true
endfunc



; Restores shift-modified button labels and states after a shift action.
; Used when shift is released or an action completes.
;
func UnSetModShiftDown()

	debug("UnSetModShiftDown()", @ScriptLineNumber, 3)
	GUICtrlSetData($butt_del_schedule, "X")
	GUICtrlSetData($butt_save_task_type, "Save")
	GUICtrlSetData($butt_save_task_global, "Save")
	GUICtrlSetData($butt_add_app, "Add New A&pp")
	GUICtrlSetState($butt_add_app, $GUI_ENABLE)
	GUICtrlSetState($butt_edit_voice_test, $GUI_HIDE)
	GUICtrlSetState($butt_test_voice, $GUI_SHOW)

	if @Compiled then
		GUICtrlSetImage($butt_insert_task_global, $icon_arrow, $icon_arrow_index, 0)
		GUICtrlSetImage($butt_insert_task_type, $icon_arrow, $icon_arrow_index, 0)
	else
		GUICtrlSetImage($butt_insert_task_global, $insert_arrow_local, 0, 0)
		GUICtrlSetImage($butt_insert_task_type, $insert_arrow_local, 0, 0)
	endif

	AdLibUnRegister("CheckShiftDown")
	$mod_shift_down = false
endfunc



; Reports if shift is still held, resetting shift-modified buttons once
; released. Used by shift-click save and delete paths.
;
func CheckShiftDown()
	if _IsPressed($VK_SHIFT) then return false
	UnSetModShiftDown()
endfunc



; Selects the previous editor tab with wrap-around from a cached index.
; Used by the Ctrl+Shift+Tab accelerator.
;
func PreviousTab()
	debug("", @ScriptLineNumber, 3)
	debug("PreviousTab()", @ScriptLineNumber, 3)
	; Select from the cached pre-key index: the native tab control has already
	; processed Ctrl+Shift+Tab before this accelerator callback runs.
	local $tab_index = $current_tab-1
	if $tab_index < 0 then $tab_index = UBound($list_views)-1
	_GUICtrlTab_SetCurFocus($tab_container, $tab_index)
endfunc


; Selects the next editor tab with wrap-around from a cached index.
; Used by the Ctrl+Tab accelerator.
;
func NextTab()
	debug("", @ScriptLineNumber, 3)
	debug("NextTab()", @ScriptLineNumber, 3)
	; Select from the cached pre-key index: the native tab control has already
	; processed Ctrl+Tab before this accelerator callback runs.
	local $tab_index = $current_tab+1
	if $tab_index = UBound($list_views) then $tab_index = 0
	_GUICtrlTab_SetCurFocus($tab_container, $tab_index)
endfunc



; Refresh on the loop after a tab switch, AFTER AutoIt has finished changing
; the visible tab controls. Rebuilds the tab content first when an outside
; change marked it stale, then lays out.
func RefreshCurrentTab()
	if $tab_data_stale[$current_tab] then
		switch $current_tab
			case $HOTKEYS_TAB
				RefreshHotKeys()
			case $TRIGGERS_TAB
				PopulateWinTriggerList()
			case $SENTINELS_TAB
				if not SentinelTabHasUnsavedEdits() then
					GetSentinelNames()
					$current_sentinel = KeyBindIniRead($ini_path, $SENTINELS_SECTION, $SENTINEL_CURRENT_KEY, "")
					if $current_sentinel = "" and $sentinel_names[0] then $current_sentinel = $sentinel_names[1]
					BuildSentinelsCombo($current_sentinel)
					LoadSentinelTabValues()
				endif
			case $SCHEDULES_TAB
				if not HasChanged(1, $pref_size-1) then RefreshPresetsCombo()
		endswitch
	endif
	LayoutCurrentTab()
	_WinAPI_RedrawWindow($GUI_configeditor, 0, 0, BitOr($RDW_INVALIDATE, $RDW_ERASE, $RDW_ALLCHILDREN, $RDW_UPDATENOW))
	$tab_refresh_required[$current_tab] = false
	$tab_refresh_pending = -1
endfunc


; Marks every editor tab for rebuild on next selection.
; Used after imports and global changes.
;
func FlagTabsForRefresh()
	local $i
	for $i = 0 to UBound($tab_refresh_required)-1
		$tab_refresh_required[$i] = true
	next
endfunc







func __________________________________SPEECH()
endfunc



; Joins installed speech voices into a separator-delimited combo string.
; Used to fill the voice drop-down.
;
func GetSpeechVoiceItems()
	local $voices = GetSpeechVoices()
	local $items = ""
	if not IsArray($voices) then return $items

	for $i = 1 to $voices[0]
		if $items then $items &= Chr(30)
		$items &= $voices[$i]
	next

	return $items
endfunc



; Builds the voice test box menu with edit, test-all and voice-pack items.
; Used by the voice test control.
;
func CreateVoiceTestContextMenu($control)
	local $menu = GUICtrlCreateContextMenu($control)
	GUICtrlCreateMenuItem("Edit the test message", $menu)
	GUICtrlSetOnEvent(-1, "EditSpeechTestMsg")
	GUICtrlCreateMenuItem("", $menu)
	GUICtrlCreateMenuItem("Test all voices", $menu)
	GUICtrlSetOnEvent(-1, "TestAllVoices")
	GUICtrlCreateMenuItem("", $menu)
	GUICtrlCreateMenuItem("Activate installed voices", $menu)
	GUICtrlSetOnEvent(-1, "UnlockLanguagePackVoices")
	GUICtrlCreateMenuItem("Remove all extra voices", $menu)
	GUICtrlSetOnEvent(-1, "RemoveExtraLanguages")
endfunc



; Speak the test message in the selected voice. While a test runs the
; button shows a stop icon and clicking it stops the test at once.
;
func TestVoice()

	if _IsPressed($VK_SHIFT) then
		EditSpeechTestMsg()
		return
	endif

	if $testing_voice then return StopVoiceTest()

	local $my_test_string = KeyBindIniRead($ini_path, $my_name, "voice_test_string", $VOICE_TEST_STRING)
	local $voice = GUICtrlRead($combo_voice)
	if $voice = "" then return Speak($my_test_string, $speech_default_volume, $speech_default_rate, $voice)

	local $queue[2] = [1, ""]
	$queue[1] = $voice
	StartVoiceTest($my_test_string, $queue, false)
	return true
endfunc



; Speak the test message in every installed voice, showing each voice in the
; combo as it speaks. Nothing is saved; the combo is set for display only.
; Afterwards the combo returns to its previous value, unless you pick a voice
; yourself mid-demo (saved as normal), then your new choice is kept instead.
;
func TestAllVoices()
	if $testing_voice then return StopVoiceTest()

	local $voices = GetSpeechVoices()
	if not IsArray($voices) or $voices[0] < 1 then return false

	local $my_test_string = KeyBindIniRead($ini_path, $my_name, "voice_test_string", $VOICE_TEST_STRING)
	local $queue[$voices[0]+1] = [0]
	$queue[0] = $voices[0]

	for $i = 1 to $voices[0]
		$queue[$i] = $voices[$i]
	next

	StartVoiceTest($my_test_string, $queue, true)
	return true
endfunc



; Begin a voice test over the given queue of voices. Speech runs
; asynchronously so the test button stays responsive; PollVoiceTest()
; in the main loop steps through the queue. The button shows a stop
; icon until the test finishes or is stopped.
;
func StartVoiceTest($message, $queue, $restore)
	$voice_test_message = $message
	$voice_test_queue = $queue
	$voice_test_pos = 0
	$voice_test_original = GUICtrlRead($combo_voice)
	$voice_test_current = ""
	$voice_test_user = ""
	$voice_test_restore = $restore
	$testing_voice = true
	GUICtrlSetImage($butt_test_voice, "shell32.dll", $VOICE_STOP_ICON, 0)
	GUICtrlSetTip($butt_test_voice, "Stop the voice test" & $MSG_LF & $comment_info_tip)
	RegisterOptionTip($butt_test_voice, "speech_default_voice", "Stop the voice test" & $MSG_LF & $comment_info_tip)
	SpeakNextVoice()
endfunc



; Show a voice in the combo for display only. The list itself is never
; rewritten (rewriting appends duplicates), and a programmed selection
; sends no notification, so nothing is saved.
;
func ShowVoiceInCombo($voice)
	ControlCommand($GUI_configeditor, "", $combo_voice, "SelectString", $voice)
	if @error then return false
	return true
endfunc



; Speak the next voice in the queue and show it in the combo for display only.
; A voice that will not start, or is no longer listed, is skipped.
;
func SpeakNextVoice()
	while $voice_test_pos < $voice_test_queue[0]
		$voice_test_pos += 1
		local $voice = $voice_test_queue[$voice_test_pos]
		NoteVoiceTestPick()
		if not ShowVoiceInCombo($voice) then continueloop
		$voice_test_current = GUICtrlRead($combo_voice)
		if Speak($voice_test_message, $speech_default_volume, $speech_default_rate, $voice) then
			$voice_test_heard = false
			$voice_test_timer = TimerInit()
			return true
		endif
	wend
	FinishVoiceTest()
	return false
endfunc



; Tells the main loop whether the voice test may advance yet, asked every pass:
; a speaking voice means wait, a silence past the start grace means speak the
; next voice or finish when the list is spent. False means no test is running.
; No parameters; it reads the queue, the speech object and the timer, all
; globals.
func PollVoiceTest()
	if not $testing_voice then return false

	if not IsObj($o_speech) then
		SpeakNextVoice()
		return true
	endif

	local $status = $o_speech.Status
	if IsObj($status) and $status.RunningState = $SAPI_RUNSTATE_SPEAKING then
		$voice_test_heard = true
		return true
	endif

	if not $voice_test_heard and TimerDiff($voice_test_timer) < $VOICE_TEST_START_TIMEOUT then return true
	SpeakNextVoice()
	return true
endfunc



; Remember a hand-picked voice. Called before each programmed combo
; change; if the combo no longer shows the voice we set, you chose a
; different one yourself (which saved as normal) and it wins at the end.
;
func NoteVoiceTestPick()
	if $voice_test_current = "" then return false
	local $shown = GUICtrlRead($combo_voice)
	if $shown = "" or $shown = $voice_test_current then return false
	$voice_test_user = $shown
	return true
endfunc



; Stop the running voice test immediately, then tidy up the button and,
; after a multi-voice tour, the combo.
;
func StopVoiceTest()
	Speak("")
	NoteVoiceTestPick()
	FinishVoiceTest()
	return true
endfunc



; End the voice test and restore the test button. After a multi-voice
; tour the combo goes back to your hand-picked voice, if any, else to
; the value it showed before the tour. Nothing is written to the ini.
;
func FinishVoiceTest()
	$testing_voice = false
	GUICtrlSetImage($butt_test_voice, "shell32.dll", $VOICE_TEST_ICON, 0)
	GUICtrlSetTip($butt_test_voice, "Test this voice" & $MSG_LF & "Right-click for voice options" & $MSG_LF & $comment_info_tip)
	RegisterOptionTip($butt_test_voice, "speech_default_voice", "Test this voice" & $MSG_LF & "Right-click for voice options" & $MSG_LF & $comment_info_tip)
	if $voice_test_restore then
		if $voice_test_user then
			ShowVoiceInCombo($voice_test_user)
		else
			ShowVoiceInCombo($voice_test_original)
		endif
	endif
	$voice_test_pos = 0
endfunc



; Clear any stale voice-test state when the Options tab is rebuilt.
;
func ResetVoiceTest()
	$testing_voice = false
	$voice_test_restore = false
	$voice_test_pos = 0
endfunc



; Prompts for new voice test text and saves it to the ini.
; Used by the voice test context menu.
;
func EditSpeechTestMsg()
	local $my_test_string = KeyBindIniRead($ini_path, $my_name, "voice_test_string", $VOICE_TEST_STRING)
	$my_test_string = CorzFancyInputBox("Voice Test String", "Enter the text to speak:", $my_test_string, "", default, default, default, default, 0, $GUI_configeditor)
	if @error then return false
	return IniWrite($ini_path, $my_name, "voice_test_string", $my_test_string)
endfunc



; Copies OneCore voice keys into the desktop SAPI branches for 64 and 32 bit.
; Used to activate installed language-pack voices.
;
func UnlockLanguagePackVoices()
	if not IsAdmin() then
		DisplayTooltipMessage("Activating voices needs an elevated KeyBind. Restart KeyBind as administrator and try again.", 5000, $TIP_TITLE)
		return false
	endif
	local $source_base = "HKLM\SOFTWARE\Microsoft\Speech_OneCore\Voices\Tokens"
	local $target_64_base = "HKLM\SOFTWARE\Microsoft\Speech\Voices\Tokens"
	local $target_32_base = "HKLM\SOFTWARE\WOW6432Node\Microsoft\SPEECH\Voices\Tokens"
	local $index = 1
	local $voice_key

	while true
		$voice_key = RegEnumKey($source_base, $index)
		if @Error then exitloop
		CopyRegistryTree($source_base & "\" & $voice_key, $target_64_base & "\" & $voice_key)
		CopyRegistryTree($source_base & "\" & $voice_key, $target_32_base & "\" & $voice_key)
		$index += 1
	wend

	RefreshSpeechVoiceCombo()
endfunc



; Deletes the desktop SAPI keys that mirror OneCore language-pack voices.
; Used to remove extra voices again.
;
func RemoveExtraLanguages()
	if not IsAdmin() then
		DisplayTooltipMessage("Removing voices needs an elevated KeyBind. Restart KeyBind as administrator and try again.", 5000, $TIP_TITLE)
		return false
	endif
	local $source_base = "HKLM\SOFTWARE\Microsoft\Speech_OneCore\Voices\Tokens"
	local $target_64_base = "HKLM\SOFTWARE\Microsoft\Speech\Voices\Tokens"
	local $target_32_base = "HKLM\SOFTWARE\WOW6432Node\Microsoft\SPEECH\Voices\Tokens"
	local $index = 1
	local $voice_key

	while true
		$voice_key = RegEnumKey($source_base, $index)
		if @error then exitloop
		; Remove the corresponding keys from the desktop SAPI branches
		RegDelete($target_64_base & "\" & $voice_key)
		RegDelete($target_32_base & "\" & $voice_key)
		$index += 1
	wend

	RefreshSpeechVoiceCombo()
endfunc



; Refills the voice combo while keeping the current selection.
; Used after voices are unlocked or removed.
;
func RefreshSpeechVoiceCombo()
	local $selected_voice = GUICtrlRead($combo_voice)
	GUICtrlSetData($combo_voice, "")
	GUICtrlSetData($combo_voice, GetSpeechVoiceItems(), $selected_voice)
endfunc







func _________________TASKS_AND_COMMANDS()
endfunc



; Select all text in the focused input (Ctrl+A).
; Plain single-line inputs do not do this on their own, so the task input
; (and every other text input in the Config Editor) gets it this way.
; Polled from the main loop; accelerators do not reach inputs in this GUI.
;
func SelectAllInput()

	debug("", @ScriptLineNumber, 3)

	if not WinActive($GUI_configeditor) then return false
	local $focus = ControlGetFocus($GUI_configeditor)
	debug("SelectAllInput() focus: =>" & $focus & "<=", @ScriptLineNumber, 3)

	if not $focus then return false
	if StringLeft($focus, 4) <> "Edit" then return false
	_GUICtrlEdit_SetSel(ControlGetHandle($GUI_configeditor, "", $focus), 0, -1)
	return true
endfunc



; Undo the last change in the focused input (Ctrl+Z).
; Sent straight to the control; keystrokes do not reach inputs in this GUI.
;
func UndoInput()

	debug("", @ScriptLineNumber, 3)

	if not WinActive($GUI_configeditor) then return false
	local $focus = ControlGetFocus($GUI_configeditor)
	debug("UndoInput() focus: =>" & $focus & "<=", @ScriptLineNumber, 3)

	if not $focus then return false
	if StringLeft($focus, 4) <> "Edit" then return false
	_GUICtrlEdit_Undo(ControlGetHandle($GUI_configeditor, "", $focus))
	return true
endfunc




; Something changed in the Task Input.
;
func TaskInputChanged()
	UpdateTaskBeepButton()

	debug("", @ScriptLineNumber, 3)
	debug("TaskInputChanged()", @ScriptLineNumber, 3)

	$current_task_input = GUICtrlRead($input_task)
	debug("$current_task_input: =>" & $current_task_input & "<=", @ScriptLineNumber, 2)

	switch $current_tab
		case 0	; HotKeys
			if $current_task_input == $current_task_saved then
				GUICtrlSetState($butt_save_hotkey, $GUI_DISABLE)
			else
				; Only enable if there is a current, valid HotKey selected.
				if $current_edit_hotkey then GUICtrlSetState($butt_save_hotkey, $GUI_ENABLE)
			endif

			debug("$butt_save_hotkey: STATE =>ENABLED<=", @ScriptLineNumber, 2)

		case 1 ; Window Triggers
			if $current_task_input == $current_saved_wintriggers_task  then
				GUICtrlSetState($butt_save_wintrigger, $GUI_DISABLE)
			else
				if $current_edit_wintrigger then GUICtrlSetState($butt_save_wintrigger, $GUI_ENABLE)
			endif

			debug("$butt_save_wintrigger: STATE =>ENABLED<=", @ScriptLineNumber, 2)

		case 2 ; Sentinel Folder
		case 3	; Schedules
			$changes[19] = 0
			if not ($current_task_input == $presets[$schedule_preset_index][19]) then $changes[19] = 1
			UpdateScheduleButtons()

		case 4 ; Options
	endswitch

	if not $checked_len and StringLen($current_task_input) > $task_len_warning_at then
		$checked_len = true

		if IniReadCheckBoxValue($ini_path, $my_name, "got_task_length_warning", $OFF) <> $ON then
			UserDialog("KeyBind can work with SCRIPTS!", "You may not be aware, but KeyBind has the " & _
						"ability to work with script files. " & $MSG_LF & $MSG_LF & "You will find that for long " & _
						"series of commands, a script is WAY easier to work with. To use it, you simply " & _
						"enter the path to the script as your task.", $USER_DIALOG_OK, default, default, 60)
			IniWriteCheckBoxValue($ini_path, $my_name, "got_task_length_warning", $ON)
		endif
	endif
endfunc






; Choosing a command from the commands combo.
func ChooseComboCommand()

	if $commands_macro_mode then
		InsertMacroAtCaret($input_task, GUICtrlRead($combo_available_hotkey_commands), $GUI_configeditor)
	else
		MasterChooseCommand($combo_available_hotkey_commands, $HOTKEY)
	endif

	; now we know the current "app", we can set the button text.
	if $current_hotkey_app = $GLOBALS then
		GUICtrlSetTip($butt_add_hotkey, "Add a new global HotKey.")
	else
		GUICtrlSetTip($butt_add_hotkey, "Add a new HotKey for this " & $current_hotkey_app & ".")
	endif
	RefreshCommandComboTip($combo_available_hotkey_commands, $HOTKEY, $commands_macro_mode)
endfunc



; Inserts a macro at the caret or picks a window-trigger command from its combo.
; Used by the window-trigger command drop-down.
;
func ChooseComboCommand2()

	if $commands_macro_mode then
		InsertMacroAtCaret($input_task, GUICtrlRead($combo_available_wintrigger_commands), $GUI_configeditor)
	else
		MasterChooseCommand($combo_available_wintrigger_commands, $WINTRIGGERS_SECTION)
	endif
	RefreshCommandComboTip($combo_available_wintrigger_commands, $WINTRIGGERS_SECTION, $commands_macro_mode)
endfunc



; Inserts a macro at the caret or picks a Sentinel command from its combo.
; Used by the Sentinel command drop-down.
;
func ChooseComboCommand3()

	if $sentinel_commands_mode = $SENTINEL_MODE_MACROS then
		InsertMacroAtCaret($input_task, GUICtrlRead($combo_available_sentinel_commands), $GUI_configeditor)
	else
		MasterChooseCommand($combo_available_sentinel_commands, "Sentinel")
	endif
	RefreshCommandComboTip($combo_available_sentinel_commands, "Sentinel", $sentinel_commands_mode = $SENTINEL_MODE_MACROS)
endfunc



; Inserts a macro at the caret or picks a schedule command from its combo.
; Used by the schedule command drop-down.
;
func ChooseComboCommand4()

	if $commands_macro_mode then
		InsertMacroAtCaret($input_task, GUICtrlRead($combo_available_schedule_commands), $GUI_configeditor)
	else
		MasterChooseCommand($combo_available_schedule_commands, "Schedule")
	endif
	RefreshCommandComboTip($combo_available_schedule_commands, "Schedule", $commands_macro_mode)
endfunc



; Tip for one Add Command combo follows its selection: the chosen
; command's definition, or just the @macro itself in macro mode. The
; generic hint stays when nothing is chosen.
;
func RefreshCommandComboTip($combo, $type, $macro_mode=false)
	local $chosen = GUICtrlRead($combo)
	if $chosen = "" then return false
	local $tip = $chosen
	if not $macro_mode then
		$tip = GetCommandExample($chosen, $type)
		if $tip = "" then return false
	endif
	GUICtrlSetTip($combo, $tip)
	return true
endfunc



; Inserts the chosen combo command into the task input for one section type.
; Used by all command drop-downs outside macro mode.
;
func MasterChooseCommand($combo, $type)

	debug("", @ScriptLineNumber, 3)
	debug("MasterChooseCommand()", @ScriptLineNumber, 3)

	$current_task_input = InsertTaskCommand($input_task, GUICtrlRead($combo), $type, $GUI_configeditor)
	debug("New Task Input: " & $current_task_input, @ScriptLineNumber, 2)
endfunc




; Give one Add Command combo its Edit and Restore context items.
; Returns [edit_id, restore_id].
;
func AttachCommandMenus($combo)
	local $menu = GUICtrlCreateContextMenu($combo)
	local $items[3] = [2]
	$items[1] = GUICtrlCreateMenuitem("Edit this command", $menu)
	GUICtrlSetOnEvent(-1, "EditComboCommandExample")
	$items[2] = GUICtrlCreateMenuitem("Restore default command", $menu)
	GUICtrlSetOnEvent(-1, "RestoreComboCommandDefault")
	if not $combo_context_msg_registered then
		$combo_context_msg_registered = true
		GUIRegisterMsg($WM_CONTEXTMENU, "ComboCommandContextMenu")
	endif
	return $items
endfunc




; The text inside one example's (). Blank when there is none.
;
func CommandExampleInner($example)
	local $open = StringInStr($example, "(")
	local $close = StringInStr($example, ")", 0, -1)
	if not $open or not $close or $close < $open then return ""
	return StringMid($example, $open + 1, $close - $open - 1)
endfunc





; The TRUTH:
;

;
; Default commands are stored in a temp copy of the default Strings.ini
;
; We call this the TRUTH file, as it speaks the truth! If this file is lost mid-
; session ("System cleaners" and such-like) it is simply staged afresh, and this
; is checked every time it is required, just in case.


; Retrieve one command's default example from the session's "TRUTH" file.
; Blank when the TRUTH file is missing or contains no such command.
;
func RetrieveDefaultCommand($cmd_name)
	if $cmd_name = "" then return ""
	if $default_strings_ini = "" or not FileExists($default_strings_ini) then
		if not StageDefaultStringsIni() then return ""
	endif
	return KeyBindIniRead($default_strings_ini, "Command Mappings", $cmd_name, "")
endfunc



; Which menu items earn their place for this combo's selection, judged
; against the default truth. Edit requires genuine params in either shape;
; Restore requires a value that drifted from default.
;
func CommandMenuStates($combo, $type, byref $edit_on, byref $restore_on)
	$edit_on = false
	$restore_on = false
	local $chosen = GUICtrlRead($combo)
	if $chosen = "" then return false

	if StringLeft($chosen, 1) = "@" then
		$edit_on = true
		$restore_on = true
		return true
	endif

	local $example = GetCommandExample($chosen, $type)
	local $open = StringInStr($example, "(")
	if not $open then return false
	local $cmd_name = StringLeft($example, $open - 1)

	if KeyBindIniRead($strings_ini, "Command Mappings", $cmd_name, "") = "" then return false

	local $default = RetrieveDefaultCommand($cmd_name)

	if $default = "" then
		; No default value to judge by: fall back to the current shape.
		$edit_on = CommandExampleInner($example) <> ""
		return $edit_on
	endif

	$edit_on = CommandExampleInner($example) <> "" or CommandExampleInner($default) <> ""
	$restore_on = $example <> $default
	return $edit_on or $restore_on
endfunc




; True when this combo's menu earns its place.
;
func CommandDoMenuItem($combo, $type)
	local $edit_on = false
	local $restore_on = false
	return CommandMenuStates($combo, $type, $edit_on, $restore_on)
endfunc




; No selection, no menu. Suppress the Add Command context menus while
; there is nothing worth doing. Item states are set on every showing,
; so each menu offers exactly what applies. Anything else keeps its menu.
;
func ComboCommandContextMenu($hWnd, $msg, $wParam, $lParam)
	#forceref $hWnd, $msg, $lParam
	local $combos[5] = [4, $combo_available_hotkey_commands, $combo_available_wintrigger_commands, _
		$combo_available_sentinel_commands, $combo_available_schedule_commands]
	local $types[5] = [4, $HOTKEY, $WINTRIGGERS_SECTION, "Sentinel", "Schedule"]
	local $edits[5] = [4, $ctxt_edit_hotkey_command, $ctxt_edit_wintrigger_command, _
		$ctxt_edit_sentinel_command, $ctxt_edit_schedule_command]
	local $restores[5] = [4, $ctxt_restore_hotkey_command, $ctxt_restore_wintrigger_command, _
		$ctxt_restore_sentinel_command, $ctxt_restore_schedule_command]
	local $target = $wParam

	while $target
		for $i = 1 to $combos[0]
			if $combos[$i] and $target = GUICtrlGetHandle($combos[$i]) then
				local $edit_on = false
				local $restore_on = false
				if not CommandMenuStates($combos[$i], $types[$i], $edit_on, $restore_on) then return 0
				if $edit_on then
					GUICtrlSetState($edits[$i], $GUI_ENABLE)
				else
					GUICtrlSetState($edits[$i], $GUI_DISABLE)
				endif
				if $restore_on then
					GUICtrlSetState($restores[$i], $GUI_ENABLE)
				else
					GUICtrlSetState($restores[$i], $GUI_DISABLE)
				endif
				return $GUI_RUNDEFMSG
			endif
		next
		$target = _WinAPI_GetParent($target)
	wend

	return $GUI_RUNDEFMSG
endfunc




; Which Add Command combo owns this Edit/Restore menu event.
;
func ComboCommandMenuTarget($menu_id, byref $combo, byref $type)
	$combo = 0
	$type = $HOTKEY

	switch $menu_id
		case $ctxt_edit_hotkey_command, $ctxt_restore_hotkey_command
			$combo = $combo_available_hotkey_commands
			$type = $HOTKEY
		case $ctxt_edit_wintrigger_command, $ctxt_restore_wintrigger_command
			$combo = $combo_available_wintrigger_commands
			$type = $WINTRIGGERS_SECTION
		case $ctxt_edit_sentinel_command, $ctxt_restore_sentinel_command
			$combo = $combo_available_sentinel_commands
			$type = "Sentinel"
		case $ctxt_edit_schedule_command, $ctxt_restore_schedule_command
			$combo = $combo_available_schedule_commands
			$type = "Schedule"
		case else
			return false
	endswitch

	return true
endfunc




; The editable Command Mappings name behind one combo's selection.
; Returns blank with a notification when there is nothing editable.
;
func ComboCommandEditName($combo, $type)
	local $chosen = GUICtrlRead($combo)
	if $chosen = "" then return ""

	if StringLeft($chosen, 1) = "@" then
		MessageON($TIP_TITLE, "Only commands have editable examples, not @macros.", 3000)
		return ""
	endif

	local $example = GetCommandExample($chosen, $type)
	local $open = StringInStr($example, "(")
	if not $open then return ""

	local $cmd_name = StringLeft($example, $open - 1)

	if KeyBindIniRead($strings_ini, "Command Mappings", $cmd_name, "") = "" then
		MessageON($TIP_TITLE, "''" & $cmd_name & "'' lives outside the Command Mappings, so it cannot be changed here.", 3000)
		return ""
	endif

	return $cmd_name
endfunc




; Edit the example of the command selected in any Add Command combo. Only
; the part inside the () is edited. Saves back to the Command Mappings
; section and refills every combo.
;
func EditComboCommandExample()
	local $combo = 0
	local $type = $HOTKEY
	if not ComboCommandMenuTarget(@GUI_CtrlId, $combo, $type) then return false

	local $cmd_name = ComboCommandEditName($combo, $type)
	if $cmd_name = "" then return false

	local $my_sample_commands = RetrieveDefaultCommand($cmd_name)

	local $example = GetCommandExample(GUICtrlRead($combo), $type)
	local $open = StringInStr($example, "(")
	local $close = StringInStr($example, ")", 0, -1)

	if not $open or not $close or $close < $open then return false

	local $inner = StringMid($example, $open + 1, $close - $open - 1)

	if $inner = "" and CommandExampleInner($my_sample_commands) = "" then
		MessageON($TIP_TITLE, "''" & $cmd_name & "'' takes no parameters, so there is nothing to edit.", 3000)
		return false
	endif

	local $new_inner = CorzFancyInputBox("Edit " & $cmd_name & " command", _
		"Edit the example text for " & $cmd_name & "..", _
		$inner, "", default, default, -1, -1, 0, $GUI_configeditor)
	if @Error then return false

	local $rebuilt = $cmd_name & "(" & $new_inner & ")"

	if not CommandExampleValid($cmd_name, $new_inner, $rebuilt) then
		MessageON($TIP_TITLE, "That text cannot be a command example, nothing saved.", 3000)
		return false
	endif

	if not BackupStringsIni() then
		MessageON($TIP_TITLE, "Could not back up the command examples, nothing saved.", 3000)
		return SetError(2, 0, false)
	endif

	if not IniWrite($strings_ini, "Command Mappings", $cmd_name, $rebuilt) then
		MessageON($TIP_TITLE, "Could not save the command example.", 3000)
		return SetError(1, 0, false)
	endif

	RefreshCommandMappings()
	return true
endfunc




; Replace one abused Command Mappings example with its default.
; Touches that one single setting and nothing else.
;
func RestoreComboCommandDefault()
	local $combo = 0
	local $type = $HOTKEY
	if not ComboCommandMenuTarget(@GUI_CtrlId, $combo, $type) then return false

	local $cmd_name = ComboCommandEditName($combo, $type)
	if $cmd_name = "" then return false

	if not EnsureDefaultStringsIni() then
		MessageON($TIP_TITLE, "Could not unpack the defaults.", 3000)
		return SetError(1, 0, false)
	endif

	local $my_sample_commands = RetrieveDefaultCommand($cmd_name)

	if $my_sample_commands = "" then
		MessageON($TIP_TITLE, "There is no default for ''" & $cmd_name & "''.", 3000)
		return false
	endif

	if KeyBindIniRead($strings_ini, "Command Mappings", $cmd_name, "") = $my_sample_commands then
		MessageON($TIP_TITLE, "''" & $cmd_name & "'' is already the default example.", 3000)
		return true
	endif

	if not BackupStringsIni() then
		MessageON($TIP_TITLE, "Could not back up the command examples, nothing changed.", 3000)
		return SetError(3, 0, false)
	endif

	if not IniWrite($strings_ini, "Command Mappings", $cmd_name, $my_sample_commands) then
		MessageON($TIP_TITLE, "Could not restore the command example.", 3000)
		return SetError(2, 0, false)
	endif

	RefreshCommandMappings()
	MessageON($TIP_TITLE, "''" & $cmd_name & "'' is back to its default example.", 3000)
	return true
endfunc




; The TRUTH file (Strings ini) is staged at startup.
;
func EnsureDefaultStringsIni()
	return StageDefaultStringsIni()
endfunc




; Best-effort check of an edited command example. The name must still be a known
; command, and the new inside text must not break the () shape.
;
func CommandExampleValid($cmd_name, $new_inner, $rebuilt)
	if $cmd_name = "" then return false
	if not InArray($all_commands, $cmd_name) then return false
	if StringInStr($new_inner, "(") or StringInStr($new_inner, ")") then return false
	if GetCommandType($rebuilt) <> $cmd_name then return false
	return true
endfunc




; Re-read the Command Mappings section and refill every Add Command combo,
; retaining each combo's current selection.
;
func RefreshCommandMappings()
	$ini_all_commands = KeyBindIniReadSection($strings_ini, "Command Mappings")
	redim $all_commands[1]
	$all_commands[0] = 0
	CreateCommandsGroup($ini_all_commands, $all_commands)

	local $hotkey_choice = GUICtrlRead($combo_available_hotkey_commands)
	local $wintrigger_choice = GUICtrlRead($combo_available_wintrigger_commands)
	local $sentinel_choice = GUICtrlRead($combo_available_sentinel_commands)
	local $schedule_choice = GUICtrlRead($combo_available_schedule_commands)

	ApplyCommandsMacrosMode()
	ApplySentinelCommandsMode($combo_available_sentinel_commands, $label_sentinel_commands)

	if $hotkey_choice <> "" then GUICtrlSetData($combo_available_hotkey_commands, $hotkey_choice)
	if $wintrigger_choice <> "" then GUICtrlSetData($combo_available_wintrigger_commands, $wintrigger_choice)
	if $sentinel_choice <> "" then GUICtrlSetData($combo_available_sentinel_commands, $sentinel_choice)
	if $schedule_choice <> "" then GUICtrlSetData($combo_available_schedule_commands, $schedule_choice)
endfunc



; Flip any Add-commands combo between Commands, @Macros and Special.
; One shared mode, so the tab and the New Sentinel dialog always offer
; the same menu.
;
func FlipSentinelCommandsMode($combo, $label)

	debug("", @ScriptLineNumber, 3)
	debug("FlipSentinelCommandsMode()", @ScriptLineNumber, 3)

	$sentinel_commands_mode = Mod($sentinel_commands_mode+1, 3)
	ApplySentinelCommandsMode($combo, $label)
endfunc



; Simple wrapper for the tab label click.
;
func ToggleSentinelCommandsMode()
	FlipSentinelCommandsMode($combo_available_sentinel_commands, $label_sentinel_commands)
endfunc




; Relabel and refill the Sentinels tab Add combo for its own mode.
; Pass another combo and label to set those up the same way.
;
func ApplySentinelCommandsMode($combo, $label)

	debug("", @ScriptLineNumber, 3)
	debug("ApplySentinelCommandsMode()", @ScriptLineNumber, 3)

	if $combo = 0 then $combo = $combo_available_sentinel_commands
	if $label = 0 then $label = $label_sentinel_commands
	local $label_text = $SENTINEL_ADD_COMMAND_LABEL
	local $label_tip = "Click to switch to @Macro mode."
	local $combo_tip = "Select a command to add to the current Task." & $MSG_LF & "Click the label on the left to switch to @Macro mode."

	if $sentinel_commands_mode = $SENTINEL_MODE_MACROS then
		$label_text = $SENTINEL_ADD_MACRO_LABEL
		$label_tip = "Click to switch to Special mode."
		$combo_tip = "Select a @macro to insert at the caret position in the current Task." & $MSG_LF & "Click the label on the left to switch to Special mode."
	elseif $sentinel_commands_mode = $SENTINEL_MODE_SPECIAL then
		$label_text = $SENTINEL_ADD_SPECIAL_LABEL
		$label_tip = "Click to switch to Command mode."
		$combo_tip = "Select a Sentinel command to add to the current Task." & $MSG_LF & "Click the label on the left to switch to Command mode."
	endif

	GUICtrlSetData($label, $label_text)
	GUICtrlSetTip($label, $label_tip)
	GUICtrlSetTip($combo, $combo_tip)

	GUICtrlSetData($combo, "")
	if $sentinel_commands_mode = $SENTINEL_MODE_MACROS then
		if IsArray($all_macros) then
			for $i = 1 to $all_macros[0]
				GUICtrlSetData($combo, $all_macros[$i])
			next
		endif
	elseif $sentinel_commands_mode = $SENTINEL_MODE_SPECIAL then
		if IsArray($sentinel_commands) and $sentinel_commands[0] then
			for $i = 1 to $sentinel_commands[0]
				GUICtrlSetData($combo, $sentinel_commands[$i])
			next
		endif
	else
		if IsArray($all_commands) and $all_commands[0] then
			for $i = 1 to $all_commands[0]
				GUICtrlSetData($combo, $all_commands[$i])
			next
		endif
	endif

	GUICtrlSetData($combo, "Ignore")
endfunc




; Flip every Add Command combo between Commands and @Macros.
;
func ToggleCommandsMacrosMode()

	debug("", @ScriptLineNumber, 3)
	debug("ToggleCommandsMacrosMode()", @ScriptLineNumber, 3)

	$commands_macro_mode = not $commands_macro_mode
	ApplyCommandsMacrosMode()
endfunc



; Refill every Add Command combo for the current mode and relabel them.
;
func ApplyCommandsMacrosMode()

	debug("", @ScriptLineNumber, 3)
	debug("ApplyCommandsMacrosMode()", @ScriptLineNumber, 3)

	local $label_text = "Add Command:"
	local $label_tip = "Click to switch to @Macro mode."
	local $combo_tip = "Select a command to add to the current Task." & $MSG_LF & "Click the label on the left to switch to @Macro mode."

	if $commands_macro_mode then
		$label_text = "Add @Macro:"
		$label_tip = "Click to switch to Command mode."
		$combo_tip = "Select a @macro to insert at the caret position in the current Task." & $MSG_LF & "Click the label on the left to switch to Command mode."
	endif

	GUICtrlSetData($label_hotkey_commands, $label_text)
	GUICtrlSetData($label_wintrigger_commands, $label_text)
	GUICtrlSetData($label_schedule_commands, $label_text)
	GUICtrlSetTip($label_hotkey_commands, $label_tip)
	GUICtrlSetTip($label_wintrigger_commands, $label_tip)
	GUICtrlSetTip($label_schedule_commands, $label_tip)

	FillCommandsMacrosCombo($combo_available_hotkey_commands, "", 1)
	GUICtrlSetTip($combo_available_hotkey_commands, $combo_tip)
	RefreshCommandComboTip($combo_available_hotkey_commands, $HOTKEY, $commands_macro_mode)
	FillCommandsMacrosCombo($combo_available_wintrigger_commands, "", 1)
	GUICtrlSetTip($combo_available_wintrigger_commands, $combo_tip)
	RefreshCommandComboTip($combo_available_wintrigger_commands, $WINTRIGGERS_SECTION, $commands_macro_mode)
	FillCommandsMacrosCombo($combo_available_schedule_commands, "", 1)
	GUICtrlSetTip($combo_available_schedule_commands, $combo_tip)
	RefreshCommandComboTip($combo_available_schedule_commands, "Schedule", $commands_macro_mode)
endfunc



; Refill one Commands/@Macros combo for the current mode, restoring its
; display text. Pass the start index and flags matching how the combo was
; first filled, so its contents never change between flips. Sentinel-only
; combos show just the Sentinel commands in command mode.
;
func FillCommandsMacrosCombo($combo, $default_text="", $start=1, $include_sentinel=false, $sentinel_only=false)

	debug("", @ScriptLineNumber, 3)
	debug("FillCommandsMacrosCombo()", @ScriptLineNumber, 3)

	GUICtrlSetData($combo, "")

	if $commands_macro_mode then
		if IsArray($all_macros) then
			for $i = 1 to $all_macros[0]
				GUICtrlSetData($combo, $all_macros[$i])
			next
		endif
	else
		if $include_sentinel and IsArray($sentinel_commands) and $sentinel_commands[0] then
			for $i = 1 to $sentinel_commands[0]
				GUICtrlSetData($combo, $sentinel_commands[$i])
			next
		endif

		if not $sentinel_only and IsArray($all_commands) and $all_commands[0] > $start then
			for $i = $start to $all_commands[0]
				GUICtrlSetData($combo, $all_commands[$i])
			next
		endif
	endif

	GUICtrlSetFont($combo, 8.5, 400, 0, $font_mono, 5)
	if $default_text <> "" then GUICtrlSetData($combo, $default_text)
endfunc



; Insert a @macro into a Task input at the caret, replacing any selection.
;
func InsertMacroAtCaret($task_input, $macro, $parent_window)

	if not $macro then return GUICtrlRead($task_input)
	local $task = GUICtrlRead($task_input)
	local $caret = _GUICtrlEdit_GetSel($task_input)
	$task = StringLeft($task, $caret[0]) & $macro & StringMid($task, $caret[1]+1)

	GUICtrlSetData($task_input, $task)
	ControlFocus($parent_window, "", $task_input)
	_GUICtrlEdit_SetSel($task_input, $caret[0]+StringLen($macro), $caret[0]+StringLen($macro))
	return $task
endfunc



; Append a command example to any Task input and select its editable argument.
;
func InsertTaskCommand($task_input, $chosen_command, $type, $parent_window)

	if not $chosen_command then return GUICtrlRead($task_input)
	local $separator = "**"
	if GUICtrlRead($task_input) = "" then $separator = ""
	local $task = GUICtrlRead($task_input) & $separator & GetCommandExample($chosen_command, $type)

	GUICtrlSetData($task_input, $task)
	ControlFocus($parent_window, "", $task_input)

	; Check if there is an editable part to select and if so, select it.
	local $str_len = StringLen($task)
	local $second_last_brace = StringInStr($task, "(", 0, -1)

	if $second_last_brace < ($str_len-1) then
		_GUICtrlEdit_SetSel($task_input, $second_last_brace, $str_len-1)
	endif

	return $task
endfunc



; Fills the Task editor combo with commands or @macros for its own mode.
; Takes the combo and the macro flag. Display text is always left blank.
;
func FillTaskEditorCombo($combo, $macro_mode)
	GUICtrlSetData($combo, "")
	if $macro_mode then
		if IsArray($all_macros) then
			for $i = 1 to $all_macros[0]
				GUICtrlSetData($combo, $all_macros[$i])
			next
		endif
	else
		if IsArray($all_commands) and $all_commands[0] > 1 then
			for $i = 1 to $all_commands[0]
				GUICtrlSetData($combo, $all_commands[$i])
			next
		endif
	endif
endfunc



; Finds the Beep arguments at the caret, or the first complete Beep's args.
; Takes Task text and a zero-based native edit caret position. Returns a
; two-element [start, end] array of zero-based argument selection offsets,
; excluding parentheses, or false if no complete command exists. Command
; names are case-insensitive and must follow a Task/parameter boundary.
; Balanced parentheses retain expressions inside arguments. Reads no globals
; and writes nothing. Button visibility and Task Beep editing call this.
func FindTaskBeep($task, $caret=0)
	local $first = false, $offset = 1
	while $offset <= StringLen($task)
		local $match = StringRegExp($task, "(?i)(?:^|\*\*|\n|\|)[ \t]*\KBeep\(", 1, $offset)
		if @error then exitloop
		local $start = @extended-1, $command_start = $start-StringLen($match[0])
		local $depth = 1
		for $position = $start+1 to StringLen($task)
			local $character = StringMid($task, $position, 1)
			if $character = "(" then $depth += 1
			if $character = ")" then $depth -= 1
			if $depth then continueloop
			local $range[2] = [$start, $position-1]
			if not IsArray($first) then $first = $range
			if $caret >= $command_start and $caret <= $range[1] then return $range
			exitloop
		next
		$offset = $start+1
	wend
	return $first
endfunc


; Edits only the arguments of the Beep command chosen by the input's caret.
; Takes an input ID and its parent window; reads their text and selection.
; Selects the containing command's arguments, falling back to the first
; complete Beep, and opens BeepEditorDialog with that text. Save replaces the
; selected arguments as one native undo operation and retains selection of
; the replacement. Cancel preserves Task text and argument selection. Returns
; true after replacement, false on Cancel or absent Beep. Writes no settings
; beyond the existing dialog geometry. Both Task editors call this.
func EditTaskBeep($input, $parent)
	local $task = GUICtrlRead($input)
	local $selection = _GUICtrlEdit_GetSel($input)
	local $range = FindTaskBeep($task, $selection[0])
	if not IsArray($range) then return false
	ControlFocus($parent, "", $input)
	_GUICtrlEdit_SetSel($input, $range[0], $range[1])
	_WinAPI_RedrawWindow(GUICtrlGetHandle($input), 0, 0, BitOr($RDW_INVALIDATE, $RDW_UPDATENOW))
	local $parameters = BeepEditorDialog(StringMid($task, $range[0]+1, $range[1]-$range[0]), $parent)
	if @error then return false
	_GUICtrlEdit_SetSel($input, $range[0], $range[1])
	_GUICtrlEdit_ReplaceSel($input, $parameters, true)
	ControlFocus($parent, "", $input)
	_GUICtrlEdit_SetSel($input, $range[0], $range[0]+StringLen($parameters))
	return true
endfunc


; Creates a normal Beep button for one Config Editor Add Keys row.
; Takes the row's button style, reads no geometry or preferences and returns
; the new control ID. The button starts hidden, uses the shared Task Beep
; callback and follows bottom-left resizing. TaskKeysPosition places it.
func CreateTaskBeepButton($style)
	local $button = GUICtrlCreateButton("Beep", 0, 0, $TASK_BEEP_WIDTH, 23, $style)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKWIDTH, $GUI_DOCKHEIGHT))
	GUICtrlSetTip(-1, $TASK_BEEP_TIP)
	GUICtrlSetOnEvent(-1, "EditSharedTaskBeep")
	GUICtrlSetState(-1, $GUI_HIDE)
	return $button
endfunc


; Places a tab's Beep button directly after Add Keys without moving Add Keys.
; Takes a tab index and its Add Keys control; reads GUI_configeditor,
; task_beep_buttons and task_beep_visible. Returns the native Add Keys
; rectangle, extending only its returned width by TASK_BEEP_SPACE when Beep
; is available, or false if Add Keys has no rectangle. Callers use that right
; edge for following drag areas or modifier labels. No Task row is changed.
func TaskKeysPosition($tab, $add_keys)
	local $position = ControlGetPos($GUI_configeditor, "", $add_keys)
	if not IsArray($position) then return false
	if $task_beep_buttons[$tab] then
		GUICtrlSetPos($task_beep_buttons[$tab], $position[0]+$position[2]+$TASK_BEEP_SPACE-$TASK_BEEP_WIDTH, _
			$position[1], $TASK_BEEP_WIDTH, $position[3])
	endif
	if $task_beep_visible then $position[2] += $TASK_BEEP_SPACE
	return $position
endfunc


; Shows a Beep button beside Add Keys on the active Config Editor Task tab.
; Reads shared Task text, current_tab and task_beep_buttons; updates the
; volatile task_beep_visible flag and the active command row when visibility
; changes. True forces row layout after a tab switch. Returns false before
; all four buttons exist, true after checking. Writes no settings and does
; not resize or move the Task input, history chevron or Test button.
func UpdateTaskBeepButton($force_layout=false)
	if not $task_beep_buttons[3] or not $input_task then return false
	local $visible = IsArray(FindTaskBeep(GUICtrlRead($input_task)))
	local $changed = $visible <> $task_beep_visible
	$task_beep_visible = $visible
	for $tab = 0 to UBound($task_beep_buttons)-1
		GUICtrlSetState($task_beep_buttons[$tab], ($visible and $current_tab = $tab) ? $GUI_SHOW : $GUI_HIDE)
	next
	if $changed or $force_layout then
		switch $current_tab
			case 0
				LayoutHotKeysTab()
			case 1
				LayoutWindowTriggersTab()
			case 2
				LayoutSentinelTab()
			case 3
				LayoutScheduleTaskControls()
		endswitch
	endif
	return true
endfunc


; Opens the shared Task input's Beep command from its Config Editor button.
; Reads the shared input and GUI IDs. Returns EditTaskBeep's true after a
; replacement or false for Cancel/no command. Task input notifications track
; unsaved edits; this callback saves no Task or preference itself.
func EditSharedTaskBeep()
	return EditTaskBeep($input_task, $GUI_configeditor)
endfunc


; Reusable Task editor for HotKeys and other Task-bearing scopes.
;
func EditTaskValue($initial_task, $type=$HOTKEY, $parent_window=0, $test_trigger="Task_Editor")

	local $task_min_width = 560
	local $task_min_height = 107
	local $task_spot = DialogRecallPos("Edit Task", $ini_path, $my_name)
	local $editor_x = $task_spot[0]
	local $editor_y = $task_spot[1]
	local $editor_width = Int(KeyBindIniRead($ini_path, $my_name, "task_editor_width", 680))
	local $editor_height = $task_min_height
	if $editor_width < $task_min_width then $editor_width = $task_min_width

	local $event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $style = BitOr($WS_CAPTION, $WS_SYSMENU, $WS_SIZEBOX, $WS_MINIMIZEBOX)
	local $task_button_style = BitOr($BS_CENTER, $BS_FLAT, $BS_VCENTER, $BS_NOTIFY, $WS_TABSTOP)
	local $GUI_task_editor = GUICreate("Edit Task", $editor_width, $editor_height, _
		$editor_x, $editor_y, $style, BitOr($WS_EX_TOPMOST, $WS_EX_ACCEPTFILES), $parent_window)
	if IsAdmin() then
		_WinAPI_ChangeWindowMessageFilterEx($GUI_task_editor, $WM_COPYGLOBALDATA, $MSGFLT_ALLOW)
		_WinAPI_ChangeWindowMessageFilterEx($GUI_task_editor, $WM_DROPFILES, $MSGFLT_ALLOW)
	endif

	local $dialog_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $input_face = ReadFontPrefs("inputbox_font", $INPUTBOX_FONT_DEFAULT)
	GUISetFont($dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0], $GUI_task_editor)
	local $task_tip = "Edit the complete Task command that KeyBind will run."
	local $task_label = GUICtrlCreateLabel("Task:", 12, 10, $editor_width-24, 18)
	GUICtrlSetResizing(-1, $GUI_DOCKALL)
	GUICtrlSetTip(-1, $task_tip)
	local $task_label_height = FitLabelHeight($task_label, "Task:", $editor_width-24)
	local $task_button_height = FitLabelHeight($task_label, "Add Keys", 32767, $TASK_INPUT_HEIGHT, 8)
	GUICtrlSetPos($task_label, 12, 10, $editor_width-24, $task_label_height)
	local $input_top = 12+$task_label_height
	local $history_width = ($task_history = $ON) ? $TASK_HISTORY_TOTAL_WIDTH-$TASK_HISTORY_VISIBLE_EXTRA_WIDTH : 0
	local $input_gap = $TASK_INPUT_RIGHT-$TASK_TEST_RIGHT-$TASK_TEST_WIDTH
	local $task_input_width = $editor_width-24-$TASK_PREVIEW_SIZE-$input_gap-$history_width
	local $task_input = GUICtrlCreateInput($initial_task, 12, $input_top, $task_input_width, $TASK_INPUT_HEIGHT, BitOr($GUI_SS_DEFAULT_INPUT, $ES_NOHIDESEL))
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetLimit(-1, 32767)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKRIGHT, $GUI_DOCKTOP, $GUI_DOCKHEIGHT))
	GUICtrlSetTip(-1, $task_tip)
	local $task_entry_height = FitLabelHeight($task_input, "Ag", 32767, $TASK_INPUT_HEIGHT, 8)
	GUICtrlSetPos($task_input, 12, $input_top, $task_input_width, $task_entry_height)
	if $task_entry_height > $task_button_height then $task_button_height = $task_entry_height
	local $task_row_height = $TASK_PREVIEW_SIZE
	if $task_entry_height > $task_row_height then $task_row_height = $task_entry_height
	$task_min_height = $input_top+$task_row_height+$task_button_height+20
	local $initial_outer = WinGetPos($GUI_task_editor), $initial_client = WinGetClientSize($GUI_task_editor)
	WinMove($GUI_task_editor, "", default, default, $initial_outer[2], $task_min_height+$initial_outer[3]-$initial_client[1])
	local $editor_size = SnapWindowToMin($GUI_task_editor, $task_min_width, $task_min_height)
	if IsArray($editor_size) then
		$editor_width = $editor_size[0]
		$editor_height = $editor_size[1]
	endif
	local $butt_history = GUICtrlCreateLabel(ChrW(9660), 12+$task_input_width, $input_top, $TASK_HISTORY_TOTAL_WIDTH, _
		$TASK_INPUT_HEIGHT, BitOr($SS_CENTER, $SS_CENTERIMAGE, $SS_NOTIFY))
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKRIGHT, $GUI_DOCKTOP, $GUI_DOCKWIDTH, $GUI_DOCKHEIGHT))
	GUICtrlSetBkColor(-1, $GUI_BKCOLOR_TRANSPARENT)
	GUICtrlSetColor(-1, $COLOR_SILVER)
	GUICtrlSetTip(-1, $TASK_HISTORY_TIP)
	if $task_history = $OFF and $sentinel_orphan_task = "" and $sentinel_orphan_type_task = "" then GUICtrlSetState(-1, $GUI_HIDE)
	local $butt_test = GUICtrlCreateIcon("shell32.dll", $VOICE_TEST_ICON, $editor_width-$TASK_PREVIEW_SIZE-12, $input_top-4, $TASK_PREVIEW_SIZE, $TASK_PREVIEW_SIZE)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKRIGHT, $GUI_DOCKTOP, $GUI_DOCKSIZE))
	GUICtrlSetTip(-1, "Run this Task now without saving it.")
	$task_editor_dialog = $GUI_task_editor
	$task_editor_input = $task_input

	local $button_top = $editor_height-$task_button_height-7
	local $combo_width = 150
	local $dialog_command_tip = "Select a command to add to the current Task." & $MSG_LF & "Click the label on the left to switch to @Macro mode."
	local $dialog_macro_tip = "Select a @macro to insert at the caret position in the current Task." & $MSG_LF & "Click the label on the left to switch to Command mode."
	local $dialog_command_mode_tip = "Click to switch to @Macro mode."
	local $dialog_macro_mode_tip = "Click to switch to Command mode."
	local $dialog_macro_mode = false
	local $label_task_commands = GUICtrlCreateLabel($SENTINEL_ADD_COMMAND_LABEL, 12, $button_top+5, 74, 15, $SS_NOTIFY)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKWIDTH, $GUI_DOCKHEIGHT))
	GUICtrlSetTip(-1, $dialog_command_mode_tip)
	local $command_label_width = FitLabelWidth($label_task_commands, $SENTINEL_ADD_COMMAND_LABEL, 32767)
	local $macro_label_width = FitLabelWidth($label_task_commands, $SENTINEL_ADD_MACRO_LABEL, 32767)
	if $macro_label_width > $command_label_width then $command_label_width = $macro_label_width
	local $command_x = 16+$command_label_width
	local $command_label_height = FitLabelHeight($label_task_commands, $SENTINEL_ADD_COMMAND_LABEL, $command_label_width, 15)
	local $combo_commands = GUICtrlCreateCombo("", $command_x, $button_top+1, $combo_width, $task_entry_height, _
		BitOr($WS_TABSTOP, $CBS_DROPDOWNLIST, $CBS_AUTOHSCROLL, $WS_VSCROLL))
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKWIDTH, $GUI_DOCKHEIGHT))
	GUICtrlSetTip(-1, $dialog_command_tip)
	FillTaskEditorCombo($combo_commands, $dialog_macro_mode)

	local $butt_add_keys = GUICtrlCreateButton("Add Keys", $command_x+$combo_width+4, $button_top, 65, $task_button_height, $task_button_style)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKWIDTH, $GUI_DOCKHEIGHT))
	GUICtrlSetTip(-1, "Build a key sequence and append it to the Task.")
	local $keys_width = FitLabelWidth($butt_add_keys, "Add Keys", 32767, 16)
	if $keys_width < 65 then $keys_width = 65
	local $beep_x = $command_x+$combo_width+$keys_width+8
	local $butt_beep = GUICtrlCreateButton("Beep", $beep_x, $button_top, $TASK_BEEP_WIDTH, $task_button_height, $task_button_style)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKBOTTOM, $GUI_DOCKWIDTH, $GUI_DOCKHEIGHT))
	GUICtrlSetTip(-1, $TASK_BEEP_TIP)
	GUICtrlSetState(-1, $GUI_HIDE)
	local $butt_cancel = GUICtrlCreateButton("Cancel", $editor_width-90, $button_top, 44, $task_button_height, $task_button_style)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKRIGHT, $GUI_DOCKBOTTOM, $GUI_DOCKWIDTH, $GUI_DOCKHEIGHT))
	GUICtrlSetTip(-1, "Close the Task editor without saving changes.")
	local $butt_save = GUICtrlCreateButton("Save", $editor_width-42, $button_top, 35, $task_button_height, BitOr($task_button_style, $BS_DEFPUSHBUTTON))
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKRIGHT, $GUI_DOCKBOTTOM, $GUI_DOCKWIDTH, $GUI_DOCKHEIGHT))
	GUICtrlSetTip(-1, "Save this Task and close the editor.")

	local $beep_width = FitLabelWidth($butt_beep, "Beep", 32767, 16)
	local $cancel_width = FitLabelWidth($butt_cancel, "Cancel", 32767, 16)
	local $save_width = FitLabelWidth($butt_save, "Save", 32767, 16)
	local $required_width = $beep_x+$beep_width+$cancel_width+$save_width+23
	if $required_width > $task_min_width then $task_min_width = $required_width
	$editor_size = SnapWindowToMin($GUI_task_editor, $task_min_width, $task_min_height)
	if IsArray($editor_size) then
		$editor_width = $editor_size[0]
		$editor_height = $editor_size[1]
	endif
	$button_top = $editor_height-$task_button_height-7
	GUICtrlSetPos($label_task_commands, 12, $button_top+Int(($task_button_height-$command_label_height)/2), $command_label_width, $command_label_height)
	GUICtrlSetPos($combo_commands, $command_x, $button_top+Int(($task_button_height-$task_entry_height)/2), $combo_width, $task_entry_height)
	GUICtrlSetPos($butt_add_keys, $command_x+$combo_width+4, $button_top, $keys_width, $task_button_height)
	GUICtrlSetPos($butt_beep, $beep_x, $button_top, $beep_width, $task_button_height)
	GUICtrlSetPos($butt_cancel, $editor_width-$save_width-$cancel_width-11, $button_top, $cancel_width, $task_button_height)
	GUICtrlSetPos($butt_save, $editor_width-$save_width-7, $button_top, $save_width, $task_button_height)

	local $editor_outer = WinGetPos($GUI_task_editor)
	local $editor_frame_height = $editor_outer[3]-$editor_height
	RegisterMinMax($GUI_task_editor, $task_min_width+$editor_outer[2]-$editor_width, $editor_height+$editor_frame_height, $editor_height+$editor_frame_height)

	local $accelerators[1][2] = [["{ESC}", $butt_cancel]]
	GUISetAccelerators($accelerators, $GUI_task_editor)
	if $parent_window then GUISetState(@SW_DISABLE, $parent_window)
	GUISetState(@SW_SHOW, $GUI_task_editor)
	local $restart_hooks = DialogHooksSuspend()
	GUICtrlSetState($task_input, $GUI_FOCUS)
	_GUICtrlEdit_SetSel($task_input, StringLen($initial_task), StringLen($initial_task))

	local $saved = false
	local $last_combo_choice = ""
	local $last_task_text = "", $history_hover = false
	if $last_task_text = "" then GUICtrlSetState($butt_save, $GUI_DISABLE)

	while true
		local $combo_choice = GUICtrlRead($combo_commands)

		local $task_text = GUICtrlRead($task_input)
		if $task_text <> $last_task_text then
			$last_task_text = $task_text
			local $has_beep = IsArray(FindTaskBeep($task_text))
			GUICtrlSetState($butt_beep, $has_beep ? $GUI_SHOW : $GUI_HIDE)
			if $task_text = "" then
				GUICtrlSetState($butt_save, $GUI_DISABLE)
			else
				GUICtrlSetState($butt_save, $GUI_ENABLE)
			endif
		endif

		if $combo_choice <> $last_combo_choice then
			$last_combo_choice = $combo_choice
			RefreshCommandComboTip($combo_commands, $type, $dialog_macro_mode)
		endif

		PollLabelHover($GUI_task_editor, $butt_history, $history_hover, $task_history = $ON)
		local $message = GUIGetMsg()

		switch $message
			case $GUI_EVENT_CLOSE, $butt_cancel
				exitloop

			case $label_task_commands
				$dialog_macro_mode = not $dialog_macro_mode
				if $dialog_macro_mode then
					GUICtrlSetData($label_task_commands, $SENTINEL_ADD_MACRO_LABEL)
					GUICtrlSetTip($label_task_commands, $dialog_macro_mode_tip)
					GUICtrlSetTip($combo_commands, $dialog_macro_tip)
				else
					GUICtrlSetData($label_task_commands, $SENTINEL_ADD_COMMAND_LABEL)
					GUICtrlSetTip($label_task_commands, $dialog_command_mode_tip)
					GUICtrlSetTip($combo_commands, $dialog_command_tip)
				endif
				FillTaskEditorCombo($combo_commands, $dialog_macro_mode)
				$last_combo_choice = ""

			case $combo_commands
				local $chosen_command = GUICtrlRead($combo_commands)
				if $dialog_macro_mode then
					if InArray($all_macros, $chosen_command) then InsertMacroAtCaret($task_input, $chosen_command, $GUI_task_editor)
				elseif InArray($all_commands, $chosen_command) then
					InsertTaskCommand($task_input, $chosen_command, $type, $GUI_task_editor)
				endif
				RefreshCommandComboTip($combo_commands, $type, $dialog_macro_mode)

			case $butt_add_keys
				local $task_with_keys = AddEditHotKey("", GUICtrlRead($task_input), true, false, true, $GUI_task_editor)
				if $task_with_keys then GUICtrlSetData($task_input, $task_with_keys)

			case $butt_beep
				EditTaskBeep($task_input, $GUI_task_editor)

			case $butt_history
				ChooseTaskHistory($task_input, $GUI_task_editor)

			case $butt_test
				GUICtrlSetState($butt_test, $GUI_DISABLE)
				RecordTaskHistory(GUICtrlRead($task_input))
				RunTaskValue(GUICtrlRead($task_input), $test_trigger)
				GUICtrlSetState($butt_test, $GUI_ENABLE)

			case $butt_save
				$saved = true
				exitloop

			case $GUI_EVENT_RESIZED
				local $resize_client = WinGetClientSize($GUI_task_editor)
				if IsArray($resize_client) and _
						($resize_client[0] < $task_min_width or $resize_client[1] <> $editor_height) then
					local $resize_window = WinGetPos($GUI_task_editor)
					local $resize_width = $resize_window[2]
					local $resize_height = $resize_window[3]
					if $resize_client[0] < $task_min_width then _
						$resize_width += $task_min_width-$resize_client[0]
					$resize_height += $editor_height-$resize_client[1]
					WinMove($GUI_task_editor, "", default, default, $resize_width, $resize_height)
				endif
		endswitch

		Sleep(10)
	wend

	local $edited_task = GUICtrlRead($task_input)
	local $position = WinGetPos($GUI_task_editor)
	DialogSavePos("Edit Task", $position, $ini_path, $my_name)

	local $client_size = WinGetClientSize($GUI_task_editor)

	if IsArray($client_size) then
		IniWrite($ini_path, $my_name, "task_editor_width", $client_size[0])
	endif

	DialogHooksResume($restart_hooks)
	$task_editor_dialog = 0
	$task_editor_input = 0
	UnregisterMinMax($GUI_task_editor)
	GUIDelete($GUI_task_editor)

	if $parent_window then
		GUISetState(@SW_ENABLE, $parent_window)
		WinActivate($parent_window)
	endif

	AutoItSetOption("GUIOnEventMode", $event_mode)
	AutoItSetOption("GUICoordMode", $coord_mode)
	if $saved then return $edited_task
	return SetError(1, 0, $initial_task)
endfunc



; Return the command's user example string.
;
func GetCommandExample($my_command, $type)

	debug("", @ScriptLineNumber, 3)
	debug("GetCommandExample(" & $my_command & ")", @ScriptLineNumber, 3)

	local $types[1]

	switch $type
		case $WINTRIGGERS_SECTION
			ArrayAdd($types, $ini_all_commands)
			ArrayAdd($types, $all_ini_macros)

		case "Sentinel"
			ArrayAdd($types, $ini_sentinel_commands)
			ArrayAdd($types, $ini_all_commands)
			ArrayAdd($types, $all_ini_macros)

		case $HOTKEY
			ArrayAdd($types, $ini_all_commands)
			ArrayAdd($types, $all_ini_macros)

		case "Schedule"
			ArrayAdd($types, $ini_all_commands)
			ArrayAdd($types, $all_ini_macros)

		case "Macro"
			ArrayAdd($types, $all_ini_macros)
	endswitch

	debugPrintArray($types, "$types:", @ScriptLineNumber, 3)

	; Pluck the corresponding example string from the ini array.
	;
	local $my_array

	for $k = 1 to $types[0]
		$my_array = $types[$k]

		for $i = 1 to $my_array[0][0]
			if $my_array[$i][0] = $my_command then
				debug("Got command for:" & $my_command & ": Returning ==>" & $my_array[$i][1] & "<==", @ScriptLineNumber, 7)
				return $my_array[$i][1]
			endif
		next
	next

	; No command found in command array, return regular command string.
	; (this should never happen!)
	debug("@Error! Returning original command! =>" & $my_command & "<=", @ScriptLineNumber, 1)
	return $my_command & "()"
endfunc



; User pressed the "Test Command" button from the GUI.	(or hit Alt+T)
;
func TestTaskInput()
	debug("", @ScriptLineNumber, 3)
	debug("TestTaskInput(Tab: " & $current_tab & ")", @ScriptLineNumber, 3)
	TestTask("Config_Test")
endfunc



; Runs the current task input as a one-off test, flashing the warning color when empty.
; Used by the Test button on every tab.
;
func TestTask($trigger)

	debug("", @ScriptLineNumber, 3)
	debug("TestTask($trigger: " & $trigger & ")", @ScriptLineNumber, 3)

	local $input = GUICtrlRead($input_task)

	if not $input then
		GUICtrlSetData($input_task, "First type something in here!")
		GUICtrlSetColor($input_task, 0xffffff)
		GUICtrlSetBkColor($input_task, $warning_color)
		Sleep(1500)
		GUICtrlSetData($input_task, "")
		GUICtrlSetBkColor($input_task, default)
		GUICtrlSetColor($input_task, default)
		return SetError(-1, 0, false)
	endif

	GUICtrlSetImage($butt_test_task, "shell32.dll", 200, 0) ; 0=NO ENTRY (transparent), 28=RED Stop Sign (device off)
	GUICtrlSetState($butt_test_task, $GUI_DISABLE)
	RecordTaskHistory($input)
	RunTaskValue($input, $trigger)

	GUICtrlSetState($butt_test_task, $GUI_ENABLE)
	GUICtrlSetImage($butt_test_task, "shell32.dll", 246, 0)
endfunc



; Runs supplied Task text through the Config Editor Test button path.
; Takes a trigger identity and optional capture_result flag. Reads/writes
; current_trigger and normal Task execution globals. Returns false for empty
; text. Default calls return true after dispatch, not proof of Task success.
; capture_result=true returns KeyBindAction()'s started/value/error/extended
; map, describing the initial call, not completion of a Wait() continuation.
func RunTaskValue($task, $trigger, $capture_result=false)
	if not $task then return false
	$current_trigger = $trigger
	local $execution = KeyBindAction($task, false, default, $capture_result)
	if $capture_result then return $execution
	return true
endfunc



; Task history for the chevron beside the Task Input. Most recent first,
; one task per numbered key in the History section of the Strings ini,
; so pipe characters survive intact and no keys clutter the KeyBind prefs.
;
func TaskHistoryKey($index)
	return StringRight("0" & $index, 2)
endfunc



; Reads recent task strings from the history section into a counted array.
; Used to fill the task history drop-down.
;
func GetTaskHistory()
	local $items[1] = [0]
	for $i = 1 to $TASK_HISTORY_MAX
		local $task = KeyBindIniRead($strings_ini, $HISTORY_SECTION, TaskHistoryKey($i), "")
		if $task = "" then exitloop
		local $count = $items[0]+1
		ReDim $items[$count+1]
		$items[0] = $count
		$items[$count] = $task
	next
	return $items
endfunc



; True when a task is too trivial to keep: an unmodified Command Mappings
; default, a lone @Macro, or a bare function call with no arguments.
;
func IsTrivialTask($task)
	if IsArray($ini_all_commands) then
		for $i = 1 to $ini_all_commands[0][0]
			if $ini_all_commands[$i][1] = $task then return true
		next
	endif
	if IsArray($ini_sentinel_commands) then
		for $i = 1 to $ini_sentinel_commands[0][0]
			if $ini_sentinel_commands[$i][1] = $task then return true
		next
	endif
	if IsArray($all_macros) then
		for $i = 1 to $all_macros[0]
			if $all_macros[$i] = $task then return true
		next
	endif
	if StringRegExp($task, "(?i)^[a-z_]\w*\(\s*\)$") then return true
	return false
endfunc



; Prepends a task to the history, dropping duplicates and overflow.
; Used after a task is saved or tested.
;
func RecordTaskHistory($task)
	if $task_history = $OFF then return false
	$task = StringStripWS($task, $STR_STRIP_ENDS)
	if $task = "" then return false
	if IsTrivialTask($task) then return false
	local $items = GetTaskHistory()
	local $kept[1] = [0]
	for $i = 1 to $items[0]
		if $items[$i] = $task then continueloop
		if $kept[0] >= $TASK_HISTORY_MAX-1 then exitloop
		local $count = $kept[0]+1
		ReDim $kept[$count+1]
		$kept[0] = $count
		$kept[$count] = $items[$i]
	next
	IniWrite($strings_ini, $HISTORY_SECTION, TaskHistoryKey(1), $task)
	for $i = 1 to $kept[0]
		IniWrite($strings_ini, $HISTORY_SECTION, TaskHistoryKey($i+1), $kept[$i])
	next
	for $i = $kept[0]+2 to $TASK_HISTORY_MAX
		IniDelete($strings_ini, $HISTORY_SECTION, TaskHistoryKey($i))
	next
	return true
endfunc



func ClearTaskHistory()
	IniDelete($strings_ini, $HISTORY_SECTION)
	return true
endfunc



; Task history dropdown. Rebuilt on every click so it never goes stale.
;
func ShowTaskHistoryMenu()
	return ChooseTaskHistory($input_task, $GUI_configeditor)
endfunc


; Recalls one shared history entry into the requested Task input.
; Takes an input ID and parent window. Reads task_history and GetTaskHistory();
; displays the same menu and Clear history action for both Task editors, with
; any orphaned Sentinel drafts listed first. Returns false for disabled/empty
; history, menu failure or dismissal; returns ClearTaskHistory's true when
; ClearTaskHistory's true when cleared, or true after recalling an entry and
; moving its caret to the end. Recall changes no saved Task. The main input's
; change handler runs only for that input; Edit Task observes its own text.
; Clearing a nonempty history asks for confirmation and keeps a backup copy first.
func ChooseTaskHistory($input, $parent)
	local $items = GetTaskHistory()
	local $file_count = $items[0]
	local $all[1] = [0]
	if $sentinel_orphan_task <> "" then ArrayAdd($all, $sentinel_orphan_task, true)
	if $sentinel_orphan_type_task <> "" then ArrayAdd($all, $sentinel_orphan_type_task, true)
	if $task_history <> $OFF then
		for $i = 1 to $items[0]
			ArrayAdd($all, $items[$i], true)
		next
	endif
	$items = $all
	if $items[0] < 1 then
		ToolTip("No task history yet. Test a task first.")
		Sleep(1500)
		ToolTip("")
		return false
	endif
	local $menu = _GUICtrlMenu_CreatePopup()
	if not $menu then return false
	for $i = 1 to $items[0]
		local $shown = StringReplace(StringReplace($items[$i], "&", "&&"), @CRLF, " ")
		$shown = StringReplace($shown, @LF, " ")
		if StringLen($shown) > 100 then $shown = StringLeft($shown, 100) & "..."
		_GUICtrlMenu_AddMenuItem($menu, $shown, $i)
	next
	_GUICtrlMenu_AddMenuItem($menu, "")
	_GUICtrlMenu_AddMenuItem($menu, "Clear history", $items[0]+1)
	local $choice = _GUICtrlMenu_TrackPopupMenu($menu, $parent, -1, -1, $MENU_ALIGN_LEFT, $MENU_ALIGN_TOP, $MENU_RETURN_COMMAND)
	_GUICtrlMenu_DestroyMenu($menu)
	if $choice < 1 then return false
	if $choice > $items[0] then
		if $file_count > 0 then
			if MsgBox(BitOr($MB_YESNO, $MB_ICONWARNING), "Clear Task History", "Clear " & $file_count & " tasks from the history?") <> $IDYES then return false
			local $clear_stamp = StringRegExpReplace(GetUserDate($ini_path, $my_name, "date_format"), '[\\/:*?"<>|]', "-")
			BackupDataFile($strings_ini, "[" & $clear_stamp & "@" & @HOUR & "." & @MIN & "]Strings.ini.pre-clear-history")
		endif
		return ClearTaskHistory()
	endif
	GUICtrlSetData($input, $items[$choice])
	_GUICtrlEdit_SetSel($input, StringLen($items[$choice]), StringLen($items[$choice]))
	ControlFocus($parent, "", $input)
	if $input = $input_task and $parent = $GUI_configeditor then TaskInputChanged()
	return true
endfunc



; Show or hide the history chevron and use the available input width.
;
func SetTaskHistoryVisible($show)
	local $input_pos = ControlGetPos($GUI_configeditor, "", $input_task)
	local $window_size = WinGetClientSize($GUI_configeditor)
	if not IsArray($input_pos) or not IsArray($window_size) then return false
	local $input_width = $window_size[0]-$TASK_INPUT_LEFT-$TASK_INPUT_RIGHT
	if $show then
		GUICtrlSetPos($input_task, $input_pos[0], $input_pos[1], $input_width-$TASK_HISTORY_TOTAL_WIDTH+$TASK_HISTORY_VISIBLE_EXTRA_WIDTH, $TASK_INPUT_HEIGHT)
		PositionTaskHistoryChevron()
		if $current_tab = 4 then
			GUICtrlSetState($butt_task_history, $GUI_HIDE)
		else
			GUICtrlSetState($butt_task_history, $GUI_SHOW)
		endif
	else
		GUICtrlSetState($butt_task_history, $GUI_HIDE)
		GUICtrlSetPos($input_task, $input_pos[0], $input_pos[1], $input_width, $TASK_INPUT_HEIGHT)
	endif
	return true
endfunc



; Place the chevron directly beside the task input.
; Absolute coords both ways, so no GUISetCoord origin can shift it.
; Called after every layout, as the input moves on resizes.
;
func PositionTaskHistoryChevron()
	local $input_pos = ControlGetPos($GUI_configeditor, "", $input_task)
	if not IsArray($input_pos) then return false
	GUICtrlSetPos($butt_task_history, $input_pos[0]+$input_pos[2], $input_pos[1], _
		$TASK_HISTORY_TOTAL_WIDTH, $TASK_INPUT_HEIGHT)
	return true
endfunc



; Adding a new App to the HotKeys list.
func AddNewAppOrGlobalHotKey()

	if _IsPressed($VK_SHIFT) then
		if _IsPressed($VK_CONTROL) then
			RecoverHotKeysBackup()
		else
			DeleteHotKeyApp()
		endif
	else
		MasterAddNewApp($HOTKEY)
	endif
endfunc



; Create the queue file.
func CreateRunFile()

	if not FileExists($runfile) then
		local $rf = FileOpen($runfile, 257)
		FileClose($rf)
		FileSetAttrib($runfile, "+HT")
	else
		return false
	endif

	return true
endfunc



; "Edit this app" from HotKey apps drop-down context menu.
func EditHotKeyApp()
	return MasterAddNewApp($HOTKEY, "", "", false, true)
endfunc



; Edit only the mapped name shown in the HotKey Apps drop-down.
func EditHotKeyAppFriendlyName()

	local $old_friendly_name = Map($current_hotkey_app, true)
	local $new_friendly_name = UserChoosePrettyAppName($old_friendly_name)
	if not $new_friendly_name or $new_friendly_name = $old_friendly_name then return

	AddMapping($new_friendly_name, $current_hotkey_app, $old_friendly_name)
	RefreshHotKeys()
	ControlCommand($GUI_configeditor, "", $combo_apps, "SelectString", $new_friendly_name)
endfunc



; Duplicate an entire HotKey app.
func DuplicateApp()
	debug("", @ScriptLineNumber, 3)
	debug("DuplicateApp()", @ScriptLineNumber, 3)
	MasterAddNewApp($HOTKEY, "", "", true)
endfunc



; After a rename the Task Input can still show text from elsewhere while the
; renamed item is selected. When it already shows the renamed task, sync up and
; disable the save button. Otherwise ask once: keep your text (save stays
; enabled) or show the renamed task. Always returns true. $renamed_task is the
; renamed item's task, $save_button the dialog's save button.
func SyncTaskInputAfterRename($renamed_task, $save_button)

	local $current = GUICtrlRead($input_task)

	if $current = $renamed_task then
		$current_task_input = $renamed_task
		GUICtrlSetState($save_button, $GUI_DISABLE)
		return true
	endif

	local $keep_choices[3] = [2, "Show renamed task", "Keep my text"]
	local $choice = UserDialog("Keep Which Task?", _
		"The Task Input holds text that does not belong to the renamed item." & $MSG_LF & $MSG_LF & _
		"Keep your text, or show the renamed item's task?", _
		$keep_choices, default, default, 0, true, true, true, $HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, _
											$ini_path, $my_name, true, true, "shell32.dll", -237, $GUI_configeditor, 2)

	if $choice <> 1 then
		$current_task_input = $current
		GUICtrlSetState($save_button, $GUI_ENABLE)
		return true
	endif

	GUICtrlSetData($input_task, $renamed_task)
	$current_task_input = $renamed_task
	GUICtrlSetState($save_button, $GUI_DISABLE)
	return true
endfunc



; Adds a new HotKey app or Window Trigger catcher; the same code edits catchers
; and duplicates app groups: HotKey apps and Window Triggers are both catchers
; under the hood. Pass just the type for a new app, add the existing catcher and
; task to edit one, and set $copy to duplicate a HotKey app. $edit keeps the
; friendly name instead of asking for a new one. Returns false with @error set
; when the user cancels or the catcher is already in use.
;
func MasterAddNewApp($type, $existing_catcher="", $task="", $copy=false, $edit=false)

	debug("", @ScriptLineNumber, 3)
	debug("MasterAddNewApp(" & $type & "," & $existing_catcher & "," & $task & "," & $copy & ")", @ScriptLineNumber, 3)

	local $new_app_title
	local $old_friendly = ""

	local $new_catcher

	switch $type
		case $HOTKEY
			if $edit then $old_friendly = Map($current_hotkey_app, true)
			if $copy then $old_friendly = "NEW 'Friendly' Name"

			if $edit then
				$new_app_title = $old_friendly
			else
				$new_app_title = UserChoosePrettyAppName($old_friendly)
			endif

			if not $new_app_title then return SetError(1, 0, false)
			if $edit then $existing_catcher = $current_hotkey_app
			; If there already exists a mapping for this "friendly" name, we enter it into the input.
			if not $existing_catcher then $existing_catcher = Map($new_app_title, false)
			$new_catcher = GetCatcher($existing_catcher)

		case $WINTRIGGERS_SECTION
			$old_friendly = Map(StripDisabledMarker($existing_catcher), true, true)
			StripWinTrigger($old_friendly)
			if KeyBindIniRead($strings_ini, $TITLE_MAPPINGS_SECTION, $old_friendly, "") = "" then $old_friendly = ""
			local $trigger_details = GetTriggerNameAndType($old_friendly, $edit)
			if not IsArray($trigger_details) then return SetError(1, 0, false)
			$new_app_title = $trigger_details[0]

			switch $trigger_details[1]
				case "Window"
					local $catcher_input = StripDisabledMarker($existing_catcher)
					if not $edit then $catcher_input = Map($new_app_title, false, true)
					$new_catcher = GetCatcher($catcher_input, $WINTRIGGERS_SECTION)

					if not $edit and $new_catcher <> "" and InArray($wintrigger_raw, $new_catcher) then
						MessageON($TIP_TITLE, "That Window Trigger is already in use. Operation Aborted.", 3000)
						return SetError(3, 0, false)
					endif

				case "System"
					return SaveSystemTrigger($new_app_title)

				case "ClipBoard"
					return SaveClipBoardTrigger($new_app_title)
			endswitch
	endswitch

	if $new_catcher = "" then return SetError(2, 0, false)

	debug("$old_friendly: =>" & $old_friendly & "<=", @ScriptLineNumber, 2)
	debug("$new_app_title: =>" & $new_app_title & "<=", @ScriptLineNumber, 2)
	debug("$existing_catcher: =>" & $existing_catcher & "<=", @ScriptLineNumber, 2)
	debug("$new_catcher: =>" & $new_catcher & "<=", @ScriptLineNumber, 2)

	switch $type
		case $HOTKEY
			local $values = ""
			if $copy or $edit then $values = KeyBindIniReadSection($ini_path, $current_hotkey_app)

			; copy or new.
			if $new_app_title <> $old_friendly then
				if not OverWriteTrigger($new_catcher, $HOTKEY) then return SetError(1, 0, false)
			endif

			AddMapping($new_app_title, $new_catcher, $old_friendly)

			if IsArray($values) and not $copy then
				IniDelete($ini_path, $current_hotkey_app)
			endif

			IniWriteSection($ini_path, $new_catcher, $values) ; possibly empty, for now

			RefreshHotKeys()
			ControlCommand($GUI_configeditor, "", $combo_apps, "SelectString", $new_app_title)

		case $WINTRIGGERS_SECTION
			if not WriteWindowTrigger($new_catcher, $new_app_title, $old_friendly, $task, $existing_catcher) then return SetError(2, 0, false)

			; Renames keep their task; the input follows the renamed item.
			if $existing_catcher then SyncTaskInputAfterRename($task, $butt_save_wintrigger)
	endswitch
endfunc



; Write a Window Trigger without asking anything. The name and catcher
; come from the earlier dialogs, in MasterAddNewApp() or CreateNewTrigger().
; Writes the new key first and deletes the old one only when the key
; changed, so an unchanged key keeps its place and a failed write keeps
; the old task.
;
func WriteWindowTrigger($catcher, $name, $old_name, $task, $existing_catcher="")

	if TriggerDisabled($existing_catcher) then $catcher = AddDisabledMarker($catcher)
	if $catcher <> $existing_catcher then
		if not OverWriteTrigger($catcher, "Window Trigger") then return SetError(2, 0, false)
	endif

	AddMapping($name, $catcher, $old_name, true)
	if not IniWrite($ini_path, $WINTRIGGERS_SECTION, $catcher, $task) then return false
	if $existing_catcher <> "" and $existing_catcher <> $catcher then IniDelete($ini_path, $WINTRIGGERS_SECTION, $existing_catcher)
	$current_edit_wintrigger = $catcher

	if $configeditor_open then
		PopulateWinTriggerList()

		; Pulse the selection, as with modifier toggles (see ManipulateTask).
		; The raw trigger key always matches; the friendly title does not.
		PulseWindowTriggerSelection($catcher)
	endif
	return true
endfunc



; Walk the user through a brand new trigger: name and type, the trigger
; itself, then its task in the regular task editor. Saved and live the
; moment the task is saved. Returns the new trigger, or false if the
; user cancelled at any step, in which case nothing is saved.
;
func CreateNewTrigger()

	local $seq_opened = BeginHookSeq()
	local $details = GetTriggerNameAndType()
	if not IsArray($details) then
		EndHookSeq($seq_opened)
		return SetError(1, 0, false)
	endif

	switch $details[1]
		case "Window"
			local $catcher = GetCatcher(Map($details[0], false, true), $WINTRIGGERS_SECTION)
			if not $catcher then
				EndHookSeq($seq_opened)
				return SetError(1, 0, false)
			endif
			local $task = EditTaskValue("", $WINTRIGGERS_SECTION, 0, $catcher)
			if @error then
				EndHookSeq($seq_opened)
				return SetError(1, 0, false)
			endif
			if not WriteWindowTrigger($catcher, $details[0], "", $task) then
				EndHookSeq($seq_opened)
				return SetError(2, 0, false)
			endif
			ReloadWindowTriggers()
			EndHookSeq($seq_opened)
			return $catcher

		case "System"
			local $event = GetSystemEvent("")
			if $event = "" then
				EndHookSeq($seq_opened)
				return SetError(1, 0, false)
			endif
			local $system_trigger = $event & "|" & $details[0]
			local $system_task = EditTaskValue("", $WINTRIGGERS_SECTION, 0, $system_trigger)
			if @error then
				EndHookSeq($seq_opened)
				return SetError(1, 0, false)
			endif
			if not WriteSystemTrigger($details[0], $event, $system_task) then
				EndHookSeq($seq_opened)
				return SetError(2, 0, false)
			endif
			EndHookSeq($seq_opened)
			return $system_trigger

		case "ClipBoard"
			local $clip_event = GetClipBoardEvent("")
			if $clip_event = "" then
				EndHookSeq($seq_opened)
				return SetError(1, 0, false)
			endif
			local $clip_trigger = $clip_event & "|" & $details[0]
			local $clip_task = EditTaskValue("", $WINTRIGGERS_SECTION, 0, $clip_trigger)
			if @error then
				EndHookSeq($seq_opened)
				return SetError(1, 0, false)
			endif
			if not WriteClipBoardTrigger($details[0], $clip_event, $clip_task) then
				EndHookSeq($seq_opened)
				return SetError(2, 0, false)
			endif
			EndHookSeq($seq_opened)
			return $clip_trigger
	endswitch

	EndHookSeq($seq_opened)
	return SetError(1, 0, false)
endfunc



; Check a suggested HotKey scope (app section) for the NewHotKey()
; command. Accepts friendly or raw names. Returns the raw section when
; it exists and may hold HotKeys, or blank when the app picker is
; needed instead. Sections are never created here.
;
func ValidHotKeyScope($scope)
	if $scope = "" then return ""
	local $candidate = Map($scope)
	if $candidate = $GLOBALS then return $GLOBALS
	if InArray($ignore_sections, $candidate) then return ""
	local $section = KeyBindIniReadSection($ini_path, $candidate)
	if not IsArray($section) then return ""
	return $candidate
endfunc



; Match the HotKey dialog's canonical form: a bare single-character
; activator is stored braced, as the activator combo lists it. Longer
; keys and already-braced activators pass through untouched.
;
func BraceHotKeyActivator($hotkey)
	local $prefix = ""

	while $hotkey <> "" and StringInStr("^!+#", StringLeft($hotkey, 1))
		$prefix &= StringLeft($hotkey, 1)
		$hotkey = StringTrimLeft($hotkey, 1)
	wend

	if StringLen($hotkey) = 1 and StringRegExp($hotkey, "^[A-Za-z0-9]$") then $hotkey = "{" & $hotkey & "}"

	return $prefix & $hotkey
endfunc



; Check a suggested HotKey for the NewHotKey() command. True when the
; HotKey dialog can be skipped: the key is well-formed, clashes with
; nothing in the target scope and takes nothing Windows keeps.
;
func ValidNewHotKey($hotkey, $target)
	if $hotkey = "" then return false
	if not HasBalancedActivatorBraces($hotkey) then return false
	if IsArray(GetHotKeyConflict($hotkey, $target)) then return false
	if GetWindowsReservedWarning($hotkey) <> "" then return false
	return true
endfunc



; Let the user pick which app scope a new HotKey belongs to. The combo
; lists Global plus each friendly app name; unmapped window catchers
; are left out. It defaults to the app matching the foreground window,
; else Global. Returns the raw section name, or false if the user
; cancelled.
;
func ChooseHotKeyApp()

	debug("", @ScriptLineNumber, 3)
	debug("ChooseHotKeyApp()", @ScriptLineNumber, 3)

	local const $APP_DIALOG_WIDTH = 310
	local const $APP_DIALOG_HEIGHT = 59

	local $previous_event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $previous_coord_mode = AutoItSetOption("GUICoordMode", 1)

	GetAppsList()

	local $default_scope = $GLOBALS

	for $i = 2 to $apps_list[0]
		if $apps_list[$i] = $ALL_APPS then continueloop
		if ShowHotKeyScopeIsActive($apps_list[$i]) then
			$default_scope = $apps_list[$i]
			exitloop
		endif
	next

	local $default_pretty = Map($default_scope, true)

	local $combo_data = ""

	for $i = 1 to $apps_list[0]
		if $apps_list[$i] = $ALL_APPS then continueloop
		if StringLeft($apps_list_pretty[$i], 1) = "<" then continueloop ; raw catchers stay out of the wizard
		$combo_data &= $apps_list_pretty[$i] & Chr(30)
	next

	; A raw-catcher default is not listed, so start at Global instead.
	if $default_scope <> $GLOBALS and StringLeft($default_pretty, 1) = "<" then
		$default_scope = $GLOBALS
		$default_pretty = Map($default_scope, true)
	endif

	$combo_data = StringTrimRight($combo_data, 1)

	local $dialog_parent = 0
	if IsHWnd($GUI_configeditor) then $dialog_parent = $GUI_configeditor

	local $app_spot = DialogRecallPos("New HotKey", $ini_path, $my_name)

	local $dialog_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $input_face = ReadFontPrefs("inputbox_font", $INPUTBOX_FONT_DEFAULT)
	local $dialog_ratio = $dialog_face[1]/8.5
	if $input_face[1] > $dialog_face[1] then $dialog_ratio = $input_face[1]/8.5
	local $gui_app = GUICreate("New HotKey", Int(($APP_DIALOG_WIDTH)*$dialog_ratio), Int(($APP_DIALOG_HEIGHT)*$dialog_ratio), $app_spot[0], $app_spot[1], _
		BitOr($WS_CAPTION, $WS_POPUP, $WS_SYSMENU), $WS_EX_TOPMOST, $dialog_parent)
	GUISetFont($dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0], $gui_app)
	debug("ChooseHotKeyApp() dialog created: =>" & $gui_app & "<=, error=" & @error, @ScriptLineNumber, 4)

	GUICtrlCreateLabel("App:", Int((9)*$dialog_ratio), Int((8)*$dialog_ratio), Int((30)*$dialog_ratio), Int((20)*$dialog_ratio))
	local $combo_app = GUICtrlCreateCombo("", Int((44)*$dialog_ratio), Int((5)*$dialog_ratio), Int((261)*$dialog_ratio), Int((22)*$dialog_ratio), BitOr($WS_TABSTOP, $CBS_DROPDOWNLIST, $CBS_AUTOHSCROLL, $WS_VSCROLL))
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetData(-1, $combo_data, $default_pretty)
	GUICtrlSetTip(-1, "Choose which app this HotKey belongs to.")
	GUICtrlSetState(-1, $GUI_FOCUS)

	local $button_cancel = GUICtrlCreateButton("Cancel", Int((200)*$dialog_ratio), Int((32)*$dialog_ratio), Int((60)*$dialog_ratio), Int((22)*$dialog_ratio))
	local $button_ok = GUICtrlCreateButton("OK", Int((265)*$dialog_ratio), Int((32)*$dialog_ratio), Int((40)*$dialog_ratio), Int((22)*$dialog_ratio), $BS_DEFPUSHBUTTON)
	local $accelerators[1][2] = [["{ESC}", $button_cancel]]
	GUISetAccelerators($accelerators, $gui_app)
	GUISetState(@SW_SHOW, $gui_app)
	debug("ChooseHotKeyApp() dialog shown, suspending hooks", @ScriptLineNumber, 4)
	local $restart_hooks = DialogHooksSuspend()
	debug("ChooseHotKeyApp() hooks suspended, was=" & $restart_hooks & ", entering loop", @ScriptLineNumber, 4)

	local $return = false
	local $error = 0

	while true
		Sleep(10)
		switch GUIGetMsg()
			case $GUI_EVENT_CLOSE, $button_cancel
				$error = 1
				exitloop

			case $button_ok
				$return = Map(GUICtrlRead($combo_app))
				if $return = "" then
					UserDialog("New HotKey", "Choose an app for the HotKey.", $USER_DIALOG_OK)
					continueloop
				endif
				exitloop
		endswitch
	wend

	DialogHooksResume($restart_hooks)
	DialogSavePos("New HotKey", WinGetPos($gui_app), $ini_path, $my_name)

	GUIDelete($gui_app)
	debug("ChooseHotKeyApp() loop exited, deleted, return=" & $return & ", error=" & $error, @ScriptLineNumber, 4)
	AutoItSetOption("GUICoordMode", $previous_coord_mode)
	AutoItSetOption("GUIOnEventMode", $previous_event_mode)
	return SetError($error, 0, $return)
endfunc



; Walk the user through a brand new HotKey: the app scope, the HotKey
; itself, then its task in the regular task editor. Saved and live the
; moment the task is saved. Each stage accepts a NewHotKey(scope|hotkey|task)
; parameter: supplied and valid skips that dialog, missing or invalid
; shows it pre-filled. Returns the new HotKey, or false if the user
; cancelled or refused at any step, in which case nothing is saved.
;
func NewHotKey(byref $command)

	debug("", @ScriptLineNumber, 3)
	debug("NewHotKey()", @ScriptLineNumber, 3)

	TrimCommandLine($command, true)

	local $scope = ""
	local $new_hotkey = ""
	local $task = ""

	if $command <> "" then
		local $parts = StringSplit($command, "|")
		if $parts[0] >= 1 then $scope = $parts[1]
		if $parts[0] >= 2 then $new_hotkey = $parts[2]
		if $parts[0] >= 3 then
			$task = $parts[3]
			for $i = 4 to $parts[0]
				$task &= "|" & $parts[$i]
			next
		endif
	endif

	local $target = ValidHotKeyScope($scope)

	if $target = "" then
		$target = ChooseHotKeyApp()
		if @error then return SetError(1, 0, false)
	endif

	if StringLeft($new_hotkey, 1) = "~" then $new_hotkey = StringTrimLeft($new_hotkey, 1)
	if $new_hotkey <> "" then $new_hotkey = NormaliseHotKeyModifiers(BraceHotKeyActivator($new_hotkey))

	if not ValidNewHotKey($new_hotkey, $target) then
		$new_hotkey = AddEditHotKey("New HotKey:", $new_hotkey, false, true, true, 0, $target, true)
		if not $new_hotkey then return SetError(1, 0, false)
	endif

	if StringStripWS($task, $STR_STRIP_ENDS) = "" then
		$task = EditTaskValue($task, $HOTKEY, 0, $new_hotkey)
		if @error then return SetError(1, 0, false)
	endif

	local $save_command = "HotKeyControl(new|" & $new_hotkey & "|scope=" & $target & "|task=" & $task & ")"
	if not HotKeyControl($save_command) then return SetError(@error, 0, false)

	return $new_hotkey
endfunc



; Check if a trigger already exists (before adding/replacing) and if
; it does, ask the user if they wish to overwrite the existing trigger.
; The user may have already provided a response to this question. if so, this
; function will return true immediately (UserDialog() will auto-respond).
;
func OverWriteTrigger($new_trigger, $type, $new_section="")

	debug("", @ScriptLineNumber, 3)
	debug("OverWriteTrigger(" & $new_trigger & ")", @ScriptLineNumber, 3)

	local $already_exists, $ini_section

	switch $type
		case "Trigger"
			$ini_section = $new_section

		case $HOTKEY
			$ini_section = $current_hotkey_app
			if $new_section <> "" then $ini_section = $new_section

		case "Window Trigger"
			$ini_section = $WINTRIGGERS_SECTION
	endswitch

	$already_exists = KeyBindIniRead($ini_path, $ini_section, $new_trigger, "")
	debug("$already_exists: =>" & $already_exists & "<=", @ScriptLineNumber, 2)

	; A disabled twin counts as the same activator.
	if not $already_exists then
		local $twin_trigger = AddDisabledMarker($new_trigger)
		if $twin_trigger = $new_trigger then $twin_trigger = StripDisabledMarker($new_trigger)
		$already_exists = KeyBindIniRead($ini_path, $ini_section, $twin_trigger, "")
	endif

	if not $already_exists then
		return true
	else
		local $overwrite_choices[3] = [2, "No. Keep The Old One!", "Yes, Do It!"]
		local $user_response = UserDialog("Overwrite " & $type & "?", _
			"A " & $type & " with that activator already exists. Do you wish to overwrite it?", _
			$overwrite_choices, default, default, 0, true, true, true, $HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, _
													$ini_path, $my_name, true, true, "shell32.dll", -237, $GUI_configeditor, 2)
		debug("$user_response: =>" & $user_response & "<=", @ScriptLineNumber, 2)
		if $user_response = 2 then return true
		return false
	endif
endfunc



; Compare equivalent HotKeys: single letters and digits in either form, x or
; {x}, and named keys AutoIt spells two ways, e.g. {BREAK} and {PAUSE}.
;
func HotKeyConflictForm($hotkey)

	$hotkey = StripDisabledMarker($hotkey)
	$hotkey = CanonicalKeyAlias(NormaliseHotKeyModifiers($hotkey))
	return StringRegExpReplace($hotkey, "\{([A-Za-z0-9])\}", "$1")
endfunc



; Prevents enabled bindings from conflicting with KeyBind preferences, the
; target scope or Global. Reads ini_path, abort_hotkey, record_hotkey, my_name
; and GLOBALS. Returns [section, task] for an enabled conflict, otherwise false.
; Disabled candidates and disabled entries do not conflict. ignore_hotkey
; excludes the original entry; optional ignore_scope identifies its source
; during a move. An empty ignore_scope retains target-scope matching. is_pref
; permits an unchanged Abort/Recorder preference. GUI callers display the
; result; HotKeyControl returns an error.
func GetHotKeyConflict($hotkey, $ini_section, $ignore_hotkey="", $is_pref=false, $ignore_scope="")

	if not $hotkey or TriggerDisabled($hotkey) then return false
	local $original_hotkey = $ignore_hotkey
	; Narrow excuse: only an unchanged pref excuses itself, by raw text.
	; Anything else is fully checked, so aliases and pre-existing clashes
	; never hide, e.g. opening {Pause} still flags the abort clash.
	local $pref_unchanged = $is_pref and $hotkey == $ignore_hotkey and _
		($ignore_hotkey == $abort_hotkey or ($record_hotkey and $ignore_hotkey == $record_hotkey))
	$hotkey = HotKeyConflictForm($hotkey)

	local $conflict[2]

	if not $pref_unchanged and HotKeyConflictForm($abort_hotkey) = $hotkey then
		$conflict[0] = $my_name
		$conflict[1] = "Abort HotKey"
		return $conflict
	endif

	if not $pref_unchanged and $record_hotkey and HotKeyConflictForm($record_hotkey) = $hotkey then
		$conflict[0] = $my_name
		$conflict[1] = "Record HotKey"
		return $conflict
	endif

	local $hotkeys = KeyBindIniReadSection($ini_path, $ini_section)

	if IsArray($hotkeys) then
		for $i = 1 to $hotkeys[0][0]
			if TriggerDisabled($hotkeys[$i][0]) then continueloop
			if ($ignore_scope = "" or $ignore_scope = $ini_section) and $hotkeys[$i][0] == $original_hotkey then continueloop

			if HotKeyConflictForm($hotkeys[$i][0]) = $hotkey then
				$conflict[0] = $ini_section
				$conflict[1] = $hotkeys[$i][1]
				return $conflict
			endif
		next
	endif

	if $ini_section <> $GLOBALS then
		$hotkeys = KeyBindIniReadSection($ini_path, $GLOBALS)

		if IsArray($hotkeys) then
			for $i = 1 to $hotkeys[0][0]
				if TriggerDisabled($hotkeys[$i][0]) then continueloop
				if $ignore_scope = $GLOBALS and $hotkeys[$i][0] == $original_hotkey then continueloop
				if HotKeyConflictForm($hotkeys[$i][0]) = $hotkey then
					$conflict[0] = $GLOBALS
					$conflict[1] = $hotkeys[$i][1]
					return $conflict
				endif
			next
		endif
	endif

	return false
endfunc



; Editing the name (activator) of a HotKey or the title+catcher of a Window Trigger.
; Fired from list context menu item.
;
func EditTrigger()

	debug("EditTrigger() fired from context menu", @ScriptLineNumber, 3)

	local $context_item_data

	switch $current_tab
		case 0 ; HotKeys
			$context_item_data = GetSelectedLVItemDetails($list_views[0], $hotkey_list)

			if IsArray($context_item_data) then
				$current_edit_hotkey = ResolveHotKeyKey($current_hotkey_app, $context_item_data[0])
				$current_task_saved = $context_item_data[1]
				AddEditHotKey("", $current_edit_hotkey)
			endif

		case 1 ; Window Triggers
			$context_item_data = GetSelectedLVItemDetails($list_views[1], $wintriggers_list)

			if IsArray($context_item_data) then
				local $section = GetTriggerSection($context_item_data[2])
				local $trigger = $context_item_data[0]
				local $details

				if $section = $EVENTTRIGGERS_SECTION then
					$details = GetTriggerNameAndType(GetSystemTriggerName($trigger), true, "System")
					if IsArray($details) then SaveSystemTrigger($details[0], $trigger, $context_item_data[1])
				elseif $section = $CLIPBOARDTRIGGERS_SECTION then
					$details = GetTriggerNameAndType(GetClipBoardTriggerName($trigger), true, "ClipBoard")
					if IsArray($details) then SaveClipBoardTrigger($details[0], $trigger, $context_item_data[1])
				else
					MasterAddNewApp($WINTRIGGERS_SECTION, $context_item_data[0], $context_item_data[1], false, true)
				endif
			endif
	endswitch
endfunc



; Copies the selected HotKey or trigger task to the clipboard.
; Used by the task context menu on both tabs.
;
func TaskToClipBoard()
	debug("TaskToClipBoard() fired from context menu", @ScriptLineNumber, 3)

	switch $current_tab
		case 0
			ManipulateTask($list_views[0], $hotkey_list, $current_hotkey_app, "TaskToClipBoard")

		case 1
			ManipulateTask($list_views[1], $wintriggers_list, $WINTRIGGERS_SECTION, "TaskToClipBoard")
	endswitch
endfunc



; Copy a task from one HotKey App to another.
;
func CopyTask()
	switch $current_tab
		case 0
			ManipulateTask($list_views[0], $hotkey_list, $current_hotkey_app, "CopyTrigger")
	endswitch
endfunc

; Moves the selected HotKey trigger within its section.
; Used by the task context menu on the HotKeys tab.
;
func MoveTask()
	switch $current_tab
		case 0
			ManipulateTask($list_views[0], $hotkey_list, $current_hotkey_app, "MoveTrigger")
	endswitch
endfunc


; Replace a Trigger's task with the task in your task input.
;
func ReplaceTask()
	switch $current_tab
		case 0 ; HotKeys
			ManipulateTask($list_views[0], $hotkey_list, $current_hotkey_app, "Replace")

		case 1 ; Window Triggers
			ManipulateTask($list_views[1], $wintriggers_list, $WINTRIGGERS_SECTION, "Replace")
	endswitch
endfunc



; Delete a Trigger from the list.
;
func DeleteTask()
	debug("DeleteTask() fired from context menu", @ScriptLineNumber, 3)
	switch $current_tab
		case 0 ; HotKeys
			ManipulateTask($list_views[0], $hotkey_list, $current_hotkey_app, "Delete")

		case 1 ; Window Triggers
			ManipulateTask($list_views[1], $wintriggers_list, $WINTRIGGERS_SECTION, "Delete")
	endswitch
endfunc



; Removes shadowed repeats of the selected HotKey and repopulates the list.
; Used by the duplicate cleanup context menu item. Returns true when the
; menu choice was handled.
;
func RemoveDuplicateHotKey()
	if $updating_hotkey_list then return false
	for $i = 0 to ($hotkey_list[0]-1)
		if _GUICtrlListView_GetItemSelected($list_views[0], $i) then
			local $my_hotkey = _GUICtrlListView_GetItem($list_views[0], $i, $HOTKEY_TRIGGER_COLUMN)
			if not IsArray($my_hotkey) then return false
			local $raw_key = ResolveHotKeyKey($current_hotkey_app, $my_hotkey[3])
			if $raw_key = "" then return false
			local $removed = RemoveDuplicateHotKeys($current_hotkey_app, $raw_key)
			if $removed > 0 then
				local $reference = StringLower($raw_key)
				if MapExists($hotkey_binding_refs, $reference) then $hotkey_binding_refs[$reference] -= $removed
				UpdateHotKeyRow($current_hotkey_app, $raw_key, $raw_key)
			endif
			return true
		endif
	next
	return false
endfunc



; Deletes shadowed repeats of one HotKey from a section, keeping the first
; line and its comments. Returns the removed count. Used by the duplicate
; cleanup handler.
;
func RemoveDuplicateHotKeys($section, $trigger)
	local $file_data = FileRead($ini_path)
	if @error then return 0
	local $encoding = FileGetEncoding($ini_path)
	if @error then $encoding = $FO_UTF8_NOBOM
	local $lines = StringSplit($file_data, @LF, $STR_ENTIRESPLIT)
	local $current_section = ""
	local $kept_first = false
	local $removed = 0
	local $kept[1] = [0]
	for $line_index = 1 to $lines[0]
		local $line = StringStripWS($lines[$line_index], $STR_STRIP_ENDS)
		if StringLeft($line, 1) = "[" and StringRight($line, 1) = "]" then
			$current_section = StringMid($line, 2, StringLen($line)-2)
			$kept_first = false
		elseif $current_section = $section and $line <> "" and StringLeft($line, 1) <> ";" then
			local $equals_pos = StringInStr($line, "=")
			if $equals_pos > 1 and StringStripWS(StringLeft($line, $equals_pos-1), $STR_STRIP_ENDS) = $trigger then
				if $kept_first then
					$removed += 1
					continueloop
				endif
				$kept_first = true
			endif
		endif
		$kept[0] += 1
		redim $kept[$kept[0]+1]
		$kept[$kept[0]] = $lines[$line_index]
	next
	if not $removed then return 0
	$file_data = $kept[1]
	for $line_index = 2 to $kept[0]
		$file_data &= @LF & $kept[$line_index]
	next
	local $file_handle = FileOpen($ini_path, BitOr($FO_OVERWRITE, $encoding))
	if $file_handle = -1 then return 0
	local $written = FileWrite($file_handle, $file_data)
	FileClose($file_handle)
	if $written = 0 then return 0
	return $removed
endfunc



; Flips the disabled marker on the selected HotKey or trigger task.
; Used by the task context menu on both tabs.
;
func ToggleTaskEnabled()
	debug("ToggleTaskEnabled() fired from context menu", @ScriptLineNumber, 3)
	switch $current_tab
		case 0 ; HotKeys
			ManipulateTask($list_views[0], $hotkey_list, $current_hotkey_app, "Toggle")

		case 1 ; Window Triggers
			ManipulateTask($list_views[1], $wintriggers_list, $WINTRIGGERS_SECTION, "Toggle")
	endswitch
endfunc



; Opens the .kc script behind the selected task for editing.
; Used by the task context menu when the task is a script.
;
func EditTaskScript()

	local $my_task_data, $list
	local $task_column = 1

	switch $current_tab
		case 0
			$list = $hotkey_list

		case 1
			$list = $wintriggers_list
			$task_column = $EVENTTRIGGER_TASK_COLUMN
	endswitch

	for $i = 0 to ($list[0]-1)
		if _GUICtrlListView_GetItemSelected($list_views[$current_tab], $i) then
			$my_task_data = _GUICtrlListView_GetItem($list_views[$current_tab], $i, $task_column)
			if IsArray($my_task_data) then OpenSomething(DeTokenizeString($my_task_data[3]))
		endif
	next

endfunc



; Master ListView Replace/Delete/Modify Function.
;
func ManipulateTask($list_view, $list, $ini_section, $type)

	if $ini_section = $ALL_APPS then return false

	debug("", @ScriptLineNumber, 3)
	debug("ManipulateTask(" & $list_view & ", <array of IDs>" & "," & $ini_section & "," & $type & ")", @ScriptLineNumber, 3)
 debugPrintArray($list, "$list:", @ScriptLineNumber, 5)
	local $pulse_wintrigger_selection = $type = "Forced" or $type = "ExactMatch" or $type = "ForcedExact"

	for $i = 0 to ($list[0]-1)

		; The Selected ListView Item.
		if _GUICtrlListView_GetItemSelected($list_view, $i) then
			if $ini_section = $WINTRIGGERS_SECTION then $ini_section = GetTriggerSection($i)
			if ($ini_section = $EVENTTRIGGERS_SECTION or $ini_section = $CLIPBOARDTRIGGERS_SECTION) and _
					($type = "Forced" or $type = "ExactMatch" or $type = "ForcedExact" or $type = "WinTriggerTest") then return false

			local $key_column = $HOTKEY_TRIGGER_COLUMN
			local $task_column = $HOTKEY_TASK_COLUMN

			if $ini_section = $WINTRIGGERS_SECTION or $ini_section = $EVENTTRIGGERS_SECTION or $ini_section = $CLIPBOARDTRIGGERS_SECTION then
				$key_column = $EVENTTRIGGER_TRIGGER_COLUMN
				$task_column = $EVENTTRIGGER_TASK_COLUMN
			endif

			local $my_item = _GUICtrlListView_GetItem($list_view, $i, $key_column)		; Key Data
			local $my_task_data = _GUICtrlListView_GetItem($list_view, $i, $task_column)	; Value Data
			local $my_key = $my_item[3]
			debug("$my_key: =>" & $my_key & "<=", @ScriptLineNumber, 5)

			; A valid selected item.
			if $my_key then
				local $my_trigger = $my_key

				if $ini_section = $WINTRIGGERS_SECTION or $ini_section = $EVENTTRIGGERS_SECTION or $ini_section = $CLIPBOARDTRIGGERS_SECTION then
					$my_trigger = GetRawWindowTrigger($i)
				else
					$my_trigger = ResolveHotKeyKey($ini_section, $my_trigger)
				endif

				local $my_task = $my_task_data[3]
				debug("$my_trigger: =>" & $my_trigger & "<=", @ScriptLineNumber, 5)
				debug("$my_task: =>" & $my_task & "<=", @ScriptLineNumber, 5)

				local $disp_type = $HOTKEY
				if $ini_section = $WINTRIGGERS_SECTION then $disp_type = "Window Trigger"
				if $ini_section = $EVENTTRIGGERS_SECTION then $disp_type = "System Trigger"
				if $ini_section = $CLIPBOARDTRIGGERS_SECTION then $disp_type = "ClipBoard Trigger"

				; What are we doing with this item? .
				;
				switch $type
					case "TaskToClipBoard"
						ClipPut($my_task)

					case "WinTriggerTest"
						debug("WinTriggerTest: =>" & $my_trigger & "<=", @ScriptLineNumber, 5)

						if @Compiled and not ProcessExists("KeyBind.exe") then
							MessageON($TIP_TITLE, "KeyBind is not running!." & $MSG_LF & "You should run KeyBind before attempting that again", 3000)
							return false
						endif

						if $do_triggers = $OFF or $do_window_triggers = $OFF then
							MessageON($TIP_TITLE, "Please enable Window Triggers first!.", 4000)
							return false
						endif

						MessageON($TIP_TITLE, "KeyBind will wait 10s for the Window to appear." & $MSG_LF & "You should activate the window now", 4000)

						StripWinTrigger($my_key)
						; Show the mapping's wait example in the task input, selected.
						local $wait_task = GetCommandExample("Wait", $HOTKEY)
						GUICtrlSetData($input_task, $wait_task)
						ControlFocus($GUI_configeditor, "", $input_task)
						_GUICtrlEdit_SetSel($input_task, StringInStr($wait_task, "(", 0, -1), StringLen($wait_task)-1)
						debug("Window Trigger Catcher Test for: =>" & $my_key & "<=", @ScriptLineNumber, 5)
						; The flag goes up the instant the window matches, before any
						; blocking celebration, so the 11s check cannot false-fire.
						CreateTestScript("Assign(WintriggerMatch|false)**Wait(" & $my_key & "|10s)**Assign(WintriggerMatch|true)" & _
								"**Speak(Success! Window Trigger Matches!|100)**MessageBox(Success!|Success! Window Trigger Matches!)")
						AdLibRegister("Check4WinTriggerMatch", 11000)
						return true

					case "MoveTrigger"
						debug("MoveTrigger: =>" & $my_trigger & "<=", @ScriptLineNumber, 5)

						; We will employ the following two operations. (copy then delete)
						continuecase

					case "CopyTrigger"
						debug("CopyTrigger: =>" & $my_trigger & "<=", @ScriptLineNumber, 5)
						local $copyto_app = Map(UserAppChooser("Move"))
						if not $copyto_app then return SetError(2, 0, false)
						; Check if Trigger will overwrite some existing HotKey/Window Trigger.
						if OverWriteTrigger($my_trigger, "Trigger", $copyto_app) then
							local $copy_key = ResolveHotKeyKey($copyto_app, HotKeyToUserString($my_trigger, false, false))
							if not SaveHotKeyBinding($copyto_app, $copy_key, $my_trigger, $my_task) then return false
							ApplyHotKeyBindingChange($copyto_app, $copy_key, $my_trigger)
							if $type = "MoveTrigger" then continuecase
							MessageON($TIP_TITLE, "HotKey Copied Successfully.", 2000)
						endif

						return true

					case "Delete"
						debug("Delete: =>" & $my_trigger & "<=", @ScriptLineNumber, 5)


						local $deleted
						if $disp_type = $HOTKEY then
							$deleted = SaveHotKeyBinding($ini_section, $my_trigger, "", "")
							if $deleted then ApplyHotKeyBindingChange($ini_section, $my_trigger, "")
						else
							$deleted = DeleteWithHistory($DELETION_HISTORY_TRIGGER, $ini_section, $my_trigger)
						endif
						if $deleted then
							local $this_op = "Removed"
							if $type = "MoveTrigger" then $this_op = "Moved"
							MessageON($TIP_TITLE, $disp_type & " " & $this_op & " Successfully.", 2000)
						endif

					case "Replace"
						debug("Replace: =>" & $my_trigger & "<=", @ScriptLineNumber, 5)
						if $disp_type = $HOTKEY then
							if not SaveHotKeyBinding($ini_section, $my_trigger, $my_trigger, $current_task_input) then return false
							ApplyHotKeyBindingChange($ini_section, $my_trigger, $my_trigger)
						else
							IniWrite($ini_path, $ini_section, $my_trigger, $current_task_input)
						endif

					case "Toggle"
						debug("Toggle Enabled: =>" & $my_trigger & "<=", @ScriptLineNumber, 5)
						$my_trigger = ToggleTriggerEnabled($ini_section, $my_trigger)
						if $my_trigger = "" then exitloop

					; Set a Window Trigger to "FORCED", so it always fires when window activates.
					; Or unset it. ToggleTriggerModifier() does both, alternately.
					case "Forced"
						debug("Toggle Force Modifier: =>" & $my_trigger & "<=", @ScriptLineNumber, 5)
						$my_trigger = ToggleTriggerModifier($my_trigger, $my_task)

					case "ExactMatch"
						debug("Toggle Exact Match Modifier: =>" & $my_trigger & "<=", @ScriptLineNumber, 5)
						$my_trigger = ToggleTriggerModifier($my_trigger, $my_task, "|")

					case "ForcedExact"
						debug("Toggle Force and Exact Match Modifiers: =>" & $my_trigger & "<=", @ScriptLineNumber, 5)
						$my_trigger = ToggleTriggerModifier($my_trigger, $my_task, "*|")
				endswitch
			endif

			debug("Refreshing lists..", @ScriptLineNumber, 5)

			if $ini_section = $EVENTTRIGGERS_SECTION then InvalidateSystemTriggerUsage()

			switch $ini_section
				case $WINTRIGGERS_SECTION, $EVENTTRIGGERS_SECTION, $CLIPBOARDTRIGGERS_SECTION
					if $pulse_wintrigger_selection then
						PopulateWinTriggerList()
						PulseWindowTriggerSelection($my_trigger)
					else
						RefreshWinTriggers()
						SelectWindowTrigger($my_trigger)
					endif

				case else
					debug("Choosing APP =>" & $ini_section & "<=", @ScriptLineNumber, 5)
					debug("Choosing HotKey =>" & $my_trigger & "<=", @ScriptLineNumber, 5)
					local $my_id = GetLVItemIndex($list_views[0], $hotkey_list, HotKeyToUserString($my_trigger, false, false))
					_GUICtrlListView_SetItemSelected($list_views[0],$my_id, true, true)
					SelectedHotKeyTask()
			endswitch
			exitloop
		endif
	next
endfunc





func _____________________________APP_CHOOSER()
endfunc



; User chooses an app from the customised apps list.
; Returns the "Pretty" name, which we can then Map()
;
func UserAppChooser($action="Copy")

	debug("", @ScriptLineNumber, 3)
	debug("UserAppChooser()", @ScriptLineNumber, 3)

	PrefsFileDialogOpen()

	local $chosen_app = false

	local $title = $action & " Task:"
	local $prompt = "Choose which app to " & StringLower($action) & " your HotKey+Task to:"

	local $event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $coord_mode = AutoItSetOption("GUICoordMode", 0)

	local $chooser_spot = DialogRecallPos($title, $ini_path, $my_name)
	local $chooser_input_x = $chooser_spot[0]
	local $chooser_input_y = $chooser_spot[1]

	local $chooser_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $input_face = ReadFontPrefs("inputbox_font", $INPUTBOX_FONT_DEFAULT)
	local $chooser_ratio = $chooser_face[1]/10
	if $input_face[1] > $chooser_face[1] then $chooser_ratio = $input_face[1]/10
	local $chooser_label_h = Int(20*$chooser_ratio)
	local $chooser_control_h = Int(23*$chooser_ratio)
	local $chooser_cancel_w = Int(60*$chooser_ratio), $chooser_ok_w = Int(45*$chooser_ratio)
	local $chooser_input_height = Int(75*$chooser_ratio)
	local $chooser_input_width = Int(430*$chooser_ratio)
	local $chooser_min_h = 10+$chooser_label_h+6+$chooser_control_h+7
	if $chooser_input_height < $chooser_min_h then $chooser_input_height = $chooser_min_h
	local $chooser_row_y = $chooser_input_height-7-$chooser_control_h

	local $style = BitOr($WS_MINIMIZEBOX, $WS_CAPTION, $WS_POPUP, $WS_SYSMENU)
	local $read_only_combo_styles = BitOr($WS_TABSTOP, $CBS_DROPDOWNLIST, $CBS_AUTOHSCROLL, $WS_VSCROLL)

	local $GUI_chooser = GUICreate($title, $chooser_input_width, $chooser_input_height, $chooser_input_x, $chooser_input_y, $style, $WS_EX_TOPMOST, $GUI_configeditor)

	local $buttonstyle = BitOr($BS_CENTER, $BS_FLAT, $BS_VCENTER, $BS_NOTIFY, $WS_TABSTOP)

	GUISetCoord(10, 10)
	local $label_prompt = GUICtrlCreateLabel($prompt, 0, 0, $chooser_input_width-30, $chooser_label_h)
	GUICtrlSetFont(-1, $chooser_face[1], $chooser_face[2], $chooser_face[3], $chooser_face[0])
	GUICtrlSetTip(-1, $prompt)

	GUISetCoord($chooser_cancel_w+10, $chooser_row_y)
	local $insert = ""
	if IsArray($apps_list_pretty) and $apps_list_pretty[0] then $insert = $apps_list_pretty[1]
	local $combo_choose_app = GUICtrlCreateCombo($insert, 0, 0, $chooser_input_width-$chooser_ok_w-$chooser_cancel_w-20, $chooser_control_h, $read_only_combo_styles)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetTip(-1, "Choose the app whose HotKeys should receive this Task.")

	if IsArray($apps_list_pretty) and $apps_list_pretty[0] > 1 then
		for $i = 2 to $apps_list_pretty[0]
			GUICtrlSetData(-1, $apps_list_pretty[$i])
		next
	endif

	GUISetCoord(5, $chooser_row_y)
	local $butt_cancel = GUICtrlCreateButton("Cancel", 0, 0, $chooser_cancel_w, $chooser_control_h, $buttonstyle)
	GUICtrlSetFont(-1, $chooser_face[1], $chooser_face[2], $chooser_face[3], $chooser_face[0])
	GUICtrlSetTip(-1, "Close this window without copying or moving the Task.")

	GUISetCoord($chooser_input_width-5-$chooser_ok_w, $chooser_row_y)
	local $butt_OK = GUICtrlCreateButton("OK", 0, 0, $chooser_ok_w, $chooser_control_h, Bitor($buttonstyle, $BS_DEFPUSHBUTTON))
	GUICtrlSetFont(-1, $chooser_face[1], $chooser_face[2], $chooser_face[3], $chooser_face[0])
	GUICtrlSetTip(-1, "Apply this operation to the selected app.")

	; Resizing.
	GUICtrlSetResizing($label_prompt, $GUI_DOCKALL)
	GUICtrlSetResizing($butt_OK, $GUI_DOCKSTATEBAR+$GUI_DOCKWIDTH+$GUI_DOCKRIGHT)
	GUICtrlSetResizing($butt_cancel, $GUI_DOCKSTATEBAR+$GUI_DOCKLEFT+$GUI_DOCKWIDTH)

	GUISetState(@SW_SHOW, $GUI_chooser)
	local $restart_hooks = DialogHooksSuspend()

	while true
		Sleep(25)
		switch GUIGetMsg()
			case $GUI_EVENT_CLOSE, $butt_cancel
				exitloop

			case $butt_OK
				$chosen_app = GUICtrlRead($combo_choose_app)
				exitloop
		endswitch
	wend

	debug("$chosen_app: =>" & $chosen_app & "<=", @ScriptLineNumber, 2)

	local $size_array = WinGetPos($title)	; 0-1-2-3:x-y-w-h
	DialogSavePos($title, $size_array, $ini_path, $my_name)
	DialogHooksResume($restart_hooks)

	GUIDelete($GUI_chooser)
	AutoItSetOption("GUIOnEventMode", $event_mode)
	AutoItSetOption("GUICoordMode", $coord_mode)

	PrefsFileDialogClose()

	if $chosen_app then
		return $chosen_app
	else
		return SetError(2, 0, false)
	endif
endfunc



; Restores the latest deletion for the HotKeys or Triggers tab.
;
; Reads current_tab and returns UndoDeletion() success, or false on other
; tabs. The original record determines the destination, not the selected App.
func UndoTaskDelete()
	switch $current_tab
		case $HOTKEYS_TAB
			local $undone = UndoDeletion($DELETION_HISTORY_HOTKEY)
			CheckDeletionHistoryStatus($DELETION_HISTORY_HOTKEY, $menu_undo_hotkeys)
			return $undone
		case $TRIGGERS_TAB
			return UndoDeletion($DELETION_HISTORY_TRIGGER)
	endswitch
	return false
endfunc



; Save HotKeys/Window Triggers/Schedules.
;
; This function is activated by two buttons and one dummy accelerator. It then
; checks which tab we are in and implements the corresponding save function.
;
func EnterSave()

	debug("", @ScriptLineNumber, 3)
	debug("EnterSave()", @ScriptLineNumber, 3)
	debug("$current_edit_hotkey: =>" & $current_edit_hotkey & "<=", @ScriptLineNumber, 2)
	debug("$current_edit_wintrigger: =>" & $current_edit_wintrigger & "<=", @ScriptLineNumber, 2)

	$current_task_input = GUICtrlRead($input_task) ; not required, but safer.

	switch $current_tab
		case 0 ; HotKeys.
			$current_hotkey_app = Map(GUICtrlRead($combo_apps))
			debug("$current_hotkey_app: =>" & $current_hotkey_app & "<=", @ScriptLineNumber, 2)

			if $current_edit_hotkey and $current_hotkey_app <> $ALL_APPS then
				if not SaveHotKeyBinding($current_hotkey_app, $current_edit_hotkey, $current_edit_hotkey, $current_task_input) then return false
				$current_task_saved = $current_task_input
				GUICtrlSetState($butt_save_hotkey, $GUI_DISABLE)

				ApplyHotKeyBindingChange($current_hotkey_app, $current_edit_hotkey, $current_edit_hotkey)

				local $my_id = GetLVItemIndex($list_views[0], $hotkey_list, HotKeyToUserString($current_edit_hotkey, false, false))

				if $my_id <> false then
					_GUICtrlListView_SetItemSelected($list_views[0], $my_id, true, true)
					SelectedHotKeyTask()
				endif
			endif

		case 1 ; Window triggers.
			if $current_edit_wintrigger then
				debug("$current_edit_wintrigger: =>" & $current_edit_wintrigger & "<=", @ScriptLineNumber, 2)

				$current_saved_wintriggers_task = $current_task_input ; not technically saved yet, but hey! .
				IniWrite($ini_path, $current_edit_trigger_section, $current_edit_wintrigger, $current_saved_wintriggers_task)

				PopulateWinTriggerList()

				local $item_ID = GetLVItemIndex($list_views[1], $wintriggers_list, $current_edit_wintrigger)

				if $item_ID <> false then
					_GUICtrlListView_SetItemSelected($list_views[1], $item_ID, true, true)
					SelectedWindowTrigger()
				endif

				if $current_edit_trigger_section = $WINTRIGGERS_SECTION then
					if CreateTestScript("ReloadWindowTriggers()") then _
						MessageON($TIP_TITLE, "Window Trigger Saved. " & $MSG_LF & "Window Triggers Reloaded.", 2000)
				else
					MessageON($TIP_TITLE, $current_edit_trigger_section & " Saved.", 2000)
				endif
			endif

		case 2
			; Nothing to do. move along now.. (Sentinel tab)
		case 3
			; Save doubles as Add for unsaved names; a clean existing preset
			; writes nothing, so stray Enter keys cannot clobber the ini.
			if not InArray($preset_names, GUICtrlRead($combo_presets)) or HasChanged(1, $pref_size-1) then SaveAddSchedule()
	endswitch
endfunc



; User clicked the button to close up the dialog.
func ButtAllDone()
	debug("", @ScriptLineNumber, 3)
	debug("ButtAllDone()", @ScriptLineNumber, 3)
	SaveXYPrefs()
	if SafeToClosePrefs() then $configeditor_open = false
endfunc



func PrimaryUpCheckSize()
	ResizeSaveXYPrefs()
	SyncExternalSize()
endfunc



; Get window to conform to minimum sizes.
func CheckSize()

	local $client_size = WinGetClientSize($GUI_configeditor)
	if not IsArray($client_size) then return false

	; User window made too small for controls.
	if $client_size[0] < $min_width or $client_size[1] < $min_height then
		; WinMove() can occur during a resize callback, so do not rely on a
		; second GUI_EVENT_RESIZED event to replace the stale small layout.
		$client_size = SnapWindowToMin($GUI_configeditor, $min_width, $min_height)
		LayoutCurrentTab()
		if not IsArray($client_size) then return false
		return $client_size[0] >= $min_width and $client_size[1] >= $min_height
	endif

	return true
endfunc



; Flags tabs, saves the new size and repaints the whole editor.
; Used as the editor resize handler.
;
func ResizeConfigEditor()
	FlagTabsForRefresh()
	if not ResizeSaveXYPrefs() then return false
	$tab_refresh_required[$current_tab] = false
	SyncExternalSize()
	; Like RefreshCurrentTab(): moved transparent frames (group boxes) smear
	; without a full erase, so repaint everything once the layout settles.
	_WinAPI_RedrawWindow($GUI_configeditor, 0, 0, BitOr($RDW_INVALIDATE, $RDW_ERASE, $RDW_ALLCHILDREN, $RDW_UPDATENOW))
	return true
endfunc



; Relays out the current tab for the new size and saves the prefs.
; Used after a resize is validated.
;
func ResizeSaveXYPrefs()
	if not CheckSize() then return false
	LayoutCurrentTab()
	SaveXYPrefs()
	return true
endfunc



; Record the current client size so the external-resize watcher treats the
; native resize path as already handled (no duplicate settle layout).
func SyncExternalSize()
	$external_size = WinGetClientSize($GUI_configeditor)
	$external_settle = 0
endfunc



; Poll for resizes that bypass the GUI events (KDE-Mover-Sizer / WinMove loop).
; Layout runs exactly once, after the size has stopped changing.
func CheckExternalResize()
	local $now_size = WinGetClientSize($GUI_configeditor)
	if not IsArray($now_size) then return false

	if not IsArray($external_size) then
		$external_size = $now_size
		return false
	endif

	if $now_size[0] <> $external_size[0] or $now_size[1] <> $external_size[1] then
		$external_size = $now_size
		$external_settle = TimerInit()
		return false
	endif

	if $external_settle <> 0 and TimerDiff($external_settle) >= $EXTERNAL_SETTLE_DELAY then
		$external_settle = 0
		; Same path as a native resize: flag hidden tabs so they lay out on
		; switch (RefreshCurrentTab), not just the visible one.
		return ResizeConfigEditor()
	endif

	return false
endfunc



; Lays out the visible tab while a native drag is still running. WM_SIZE
; arrives on the GUI thread during the modal sizing loop, when the main loop
; and its resize events are frozen. Positions only, no prefs or repaint.
;
func ConfigEditorSized($hWnd, $msg, $wParam, $lParam)
	#forceref $msg, $wParam, $lParam
	if $hWnd <> $GUI_configeditor then return $GUI_RUNDEFMSG
	if not $configeditor_open then return $GUI_RUNDEFMSG
	local $client_size = WinGetClientSize($GUI_configeditor)
	if not IsArray($client_size) then return $GUI_RUNDEFMSG
	if $client_size[0] < $min_width or $client_size[1] < $min_height then return $GUI_RUNDEFMSG
	LayoutCurrentTab(true)
	return $GUI_RUNDEFMSG
endfunc



; Reposition only controls belonging to the visible tab. Moving controls on a
; hidden tab can expose native child controls such as the Options up/down arrows.
; $live skips content measuring on the list tabs for a running native drag;
; rows cannot change mid-drag, so the stored widths apply.
func LayoutCurrentTab($live=false)

	switch $current_tab
		case 0 ; HotKeys
			LayoutHotKeysTab($live)
			LayoutSharedTaskControls()

		case 1 ; Window Triggers
			LayoutWindowTriggersTab($live)
			LayoutSharedTaskControls()

		case 2 ; Sentinel
			LayoutSentinelTab()
			LayoutSharedTaskControls()

		case 3 ; Schedules
			LayoutScheduleRightControls()
			LayoutScheduleCalendar()
			LayoutScheduleTaskControls()
			LayoutSharedTaskControls()

		case 4 ; Options
			LayoutOptionBlocks()

		case else
			LayoutSharedTaskControls()
	endswitch

	LayoutAllDoneButton()
endfunc



; Positions the HotKeys tab controls for the current editor width.
; $live reuses the stored task-column content width instead of remeasuring.
; Used when that tab is laid out.
;
func LayoutHotKeysTab($live=false)
	local $window_size = WinGetClientSize($GUI_configeditor)
	if not IsArray($window_size) then return false
	GUICtrlSetPos($combo_apps, $HOTKEY_APPS_COMBO_LEFT, $HOTKEY_APPS_COMBO_TOP, _
		Int($window_size[0]/$HOTKEY_HALF_WIDTH_DIVISOR)+$HOTKEY_APPS_COMBO_HALF_WIDTH_TWEAK, $HOTKEY_APPS_COMBO_HEIGHT)
	GUICtrlSetPos($butt_add_app, Int($window_size[0]/$HOTKEY_HALF_WIDTH_DIVISOR)+$HOTKEY_ADD_APP_HALF_LEFT_TWEAK, _
		$HOTKEY_ADD_APP_TOP, $HOTKEY_ADD_APP_WIDTH, $HOTKEY_ADD_APP_HEIGHT)
	local $hotkey_drag_left = Int($window_size[0]/$HOTKEY_HALF_WIDTH_DIVISOR)+$HOTKEY_ADD_APP_HALF_LEFT_TWEAK+$HOTKEY_ADD_APP_WIDTH+$HOTKEY_DRAG_GAP
	GUICtrlSetPos($label_hotkey_drag, $hotkey_drag_left, $HOTKEY_ADD_APP_TOP, $window_size[0]-$HOTKEY_FILTER_LABEL_RIGHT-$hotkey_drag_left-$HOTKEY_DRAG_GAP, $HOTKEY_ADD_APP_HEIGHT)
	GUICtrlSetPos($label_hotkey_filter, $window_size[0]-$HOTKEY_FILTER_LABEL_RIGHT, _
		$HOTKEY_FILTER_LABEL_TOP, $HOTKEY_FILTER_LABEL_WIDTH, $HOTKEY_FILTER_LABEL_HEIGHT)
	GUICtrlSetPos($input_hotkey_filter, $window_size[0]-$HOTKEY_FILTER_INPUT_RIGHT-$HOTKEY_FILTER_INPUT_WIDTH, _
		$HOTKEY_FILTER_INPUT_TOP, $HOTKEY_FILTER_INPUT_WIDTH, $HOTKEY_FILTER_INPUT_HEIGHT)
	GUICtrlSetPos($butt_clear_hotkey_filter, $window_size[0]-$HOTKEY_FILTER_CLEAR_RIGHT-$HOTKEY_FILTER_CLEAR_WIDTH, _
		$HOTKEY_FILTER_CLEAR_TOP, $HOTKEY_FILTER_CLEAR_WIDTH, $HOTKEY_FILTER_CLEAR_HEIGHT)
	GUICtrlSetPos($list_views[0], $HOTKEY_LIST_LEFT, $HOTKEY_LIST_TOP, _
		$window_size[0]-$HOTKEY_LIST_RIGHT, $window_size[1]-$HOTKEY_LIST_BOTTOM)
	local $hotkey_keys_pos = TaskKeysPosition(0, $butt_hotkey_add_keys)
	local $hotkey_new_pos = ControlGetPos($GUI_configeditor, "", $butt_add_hotkey)
	if IsArray($hotkey_keys_pos) and IsArray($hotkey_new_pos) then
		local $hotkey_keys_drag_w = $hotkey_new_pos[0]-$hotkey_keys_pos[0]-$hotkey_keys_pos[2]-$HOTKEY_DRAG_GAP*2
		if $hotkey_keys_drag_w < $HOTKEY_DRAG_MIN_WIDTH then $hotkey_keys_drag_w = $HOTKEY_DRAG_MIN_WIDTH
		GUICtrlSetPos($label_hotkey_keys_drag, $hotkey_keys_pos[0]+$hotkey_keys_pos[2]+$HOTKEY_DRAG_GAP, $hotkey_keys_pos[1], $hotkey_keys_drag_w, $hotkey_keys_pos[3])
	endif
	FitListColumnsToWidth($list_views[0], 1, $GUI_configeditor, not $live)
	return true
endfunc



; Positions the window-triggers list and its drag handle for the size.
; $live reuses the stored task-column content width instead of remeasuring.
; Used when that tab is laid out.
;
func LayoutWindowTriggersTab($live=false)
	local $window_size = WinGetClientSize($GUI_configeditor)
	if not IsArray($window_size) then return false
	GUICtrlSetPos($list_views[1], $WINTRIGGER_LIST_LEFT, $WINTRIGGER_LIST_TOP, _
		$window_size[0]-$WINTRIGGER_LIST_RIGHT, $window_size[1]-$WINTRIGGER_LIST_BOTTOM)
	local $keys_position = TaskKeysPosition(1, $butt_wintrigger_add_keys)
	local $first_modifier = ControlGetPos($GUI_configeditor, "", $event_modifier_labels[0])
	if IsArray($keys_position) and IsArray($first_modifier) then
		local $shift = $keys_position[0]+$keys_position[2]+10-$first_modifier[0]
		for $modifier in $event_modifier_labels
			local $position = ControlGetPos($GUI_configeditor, "", $modifier)
			if IsArray($position) then GUICtrlSetPos($modifier, $position[0]+$shift, $position[1])
		next
	endif
	local $wintrigger_both_pos = ControlGetPos($GUI_configeditor, "", $event_modifier_labels[2])
	local $wintrigger_new_pos = ControlGetPos($GUI_configeditor, "", $butt_add_wintrigger)
	if IsArray($wintrigger_both_pos) and IsArray($wintrigger_new_pos) then
		local $wintrigger_drag_w = $wintrigger_new_pos[0]-$wintrigger_both_pos[0]-$wintrigger_both_pos[2]-$WINTRIGGER_DRAG_GAP*2
		if $wintrigger_drag_w < $WINTRIGGER_DRAG_MIN_WIDTH then $wintrigger_drag_w = $WINTRIGGER_DRAG_MIN_WIDTH
		GUICtrlSetPos($label_wintrigger_drag, $wintrigger_both_pos[0]+$wintrigger_both_pos[2]+$WINTRIGGER_DRAG_GAP, $wintrigger_new_pos[1], $wintrigger_drag_w, $wintrigger_new_pos[3])
	endif
	FitListColumnsToWidth($list_views[1], 1, $GUI_configeditor, not $live)
	return true
endfunc



; Positions every Sentinel tab control for the current editor size.
; Used when that tab is laid out.
;
func LayoutSentinelTab()
	local $window_size = WinGetClientSize($GUI_configeditor)
	if not IsArray($window_size) then return false
	local $sentinel_toggle_left = $window_size[0]-$SENTINEL_TOGGLE_RIGHT-$SENTINEL_TOGGLE_WIDTH
	GUICtrlSetPos($check_master_sentinel, $sentinel_toggle_left, $SENTINEL_MASTER_TOP, _
		$SENTINEL_TOGGLE_WIDTH, $SENTINEL_CREATE_BUTTON_HEIGHT)
	GUICtrlSetPos($combo_sentinels, $SENTINEL_SELECTOR_COMBO_LEFT, $SENTINEL_SELECTOR_COMBO_TOP, _
		$SENTINEL_SELECTOR_COMBO_WIDTH, $SENTINEL_SELECTOR_COMBO_HEIGHT)
	GUICtrlSetPos($icon_sentinel_kind, $SENTINEL_SELECTOR_COMBO_LEFT+$SENTINEL_SELECTOR_COMBO_WIDTH+$SENTINEL_KIND_ICON_GAP, _
		$SENTINEL_KIND_ICON_TOP, $SENTINEL_KIND_ICON_WIDTH, $SENTINEL_KIND_ICON_WIDTH)
	local $type_pos = ControlGetPos($GUI_configeditor, "", $label_sentinel_kind)
	local $type_width = IsArray($type_pos) ? $type_pos[2] : $SENTINEL_KIND_TYPE_WIDTH
	GUICtrlSetPos($label_sentinel_kind, $SENTINEL_SELECTOR_COMBO_LEFT+$SENTINEL_SELECTOR_COMBO_WIDTH+$SENTINEL_KIND_ICON_GAP+$SENTINEL_KIND_ICON_WIDTH, _
		$SENTINEL_KIND_ICON_TOP+1, $type_width, $SENTINEL_KIND_ICON_WIDTH)
	GUICtrlSetPos($label_sentinel_linked, $SENTINEL_SELECTOR_COMBO_LEFT+$SENTINEL_SELECTOR_COMBO_WIDTH+$SENTINEL_KIND_ICON_GAP+$SENTINEL_KIND_ICON_WIDTH+$type_width, _
		$SENTINEL_KIND_ICON_TOP+1, FitLabelWidth($label_sentinel_linked, GUICtrlRead($label_sentinel_linked), $SENTINEL_LINK_LABEL_WIDTH), $SENTINEL_KIND_ICON_WIDTH)
	GUICtrlSetPos($butt_create_sentinel, $sentinel_toggle_left+$SENTINEL_TOGGLE_WIDTH-$SENTINEL_SELECTOR_TOGGLE_WIDTH-$SENTINEL_CREATE_BUTTON_WIDTH-4, $SENTINEL_SELECTOR_COMBO_TOP, _
		$SENTINEL_CREATE_BUTTON_WIDTH, $SENTINEL_CREATE_BUTTON_HEIGHT)
	GUICtrlSetPos($check_do_sentinel, $sentinel_toggle_left+$SENTINEL_TOGGLE_WIDTH-$SENTINEL_SELECTOR_TOGGLE_WIDTH, $SENTINEL_SELECTOR_TOGGLE_TOP, _
		$SENTINEL_SELECTOR_TOGGLE_WIDTH, $SENTINEL_SELECTOR_COMBO_HEIGHT)
	GUICtrlSetPos($input_sentinel_folder, $SENTINEL_FOLDER_INPUT_LEFT, $SENTINEL_FOLDER_INPUT_TOP, _
		$window_size[0]-$SENTINEL_FOLDER_INPUT_RIGHT, $SENTINEL_FOLDER_INPUT_HEIGHT)
	GUICtrlSetPos($butt_choose_sentinel_folder, $window_size[0]-10-$SENTINEL_FOLDER_BUTTON_WIDTH, _
		$SENTINEL_FOLDER_BUTTON_TOP, $SENTINEL_FOLDER_BUTTON_WIDTH, $SENTINEL_FOLDER_BUTTON_HEIGHT)
	GUICtrlSetPos($input_sentinel_task, $SENTINEL_TASK_INPUT_LEFT, $SENTINEL_TASK_INPUT_TOP, _
		$window_size[0]-$SENTINEL_TASK_INPUT_RIGHT, $SENTINEL_TASK_INPUT_HEIGHT)
	GUICtrlSetPos($combo_sentinel_types, $SENTINEL_TYPES_COMBO_LEFT, $SENTINEL_TYPES_COMBO_TOP, _
		$SENTINEL_TYPES_COMBO_WIDTH, $SENTINEL_TYPES_COMBO_HEIGHT)
	GUICtrlSetPos($label_sentinel_extensions, $SENTINEL_TYPES_COMBO_LEFT+160, $SENTINEL_TYPES_COMBO_TOP-2, _
		Int($window_size[0]/$SENTINEL_HALF_WIDTH_DIVISOR)-$SENTINEL_TYPES_COMBO_HALF_WIDTH_TWEAK-170, $SENTINEL_TYPES_COMBO_HEIGHT)
	GUICtrlSetPos($label_sentinel_paused, $SENTINEL_TYPES_COMBO_LEFT+Int($window_size[0]/$SENTINEL_HALF_WIDTH_DIVISOR)-$SENTINEL_TYPES_COMBO_HALF_WIDTH_TWEAK+$SENTINEL_PAUSED_GAP, _
		$SENTINEL_TYPES_COMBO_TOP, $SENTINEL_PAUSED_LABEL_WIDTH, $SENTINEL_TYPES_COMBO_HEIGHT)
	GUICtrlSetPos($butt_sentinel_fix, _
	$SENTINEL_TYPES_COMBO_LEFT+Int($window_size[0]/$SENTINEL_HALF_WIDTH_DIVISOR)-$SENTINEL_TYPES_COMBO_HALF_WIDTH_TWEAK+$SENTINEL_PAUSED_GAP+$SENTINEL_PAUSED_LABEL_WIDTH+$SENTINEL_PAUSED_GAP, _
		$SENTINEL_TYPES_COMBO_TOP, $SENTINEL_FIX_BUTTON_WIDTH, $SENTINEL_TYPES_COMBO_HEIGHT)
	GUICtrlSetPos($input_sentinel_types_task, $SENTINEL_TYPE_TASK_INPUT_LEFT, $SENTINEL_TYPE_TASK_INPUT_TOP, _
		$window_size[0]-$SENTINEL_TYPE_TASK_INPUT_RIGHT, $SENTINEL_TYPE_TASK_INPUT_HEIGHT)
	GUICtrlSetPos($butt_insert_task_type, $window_size[0]-$SENTINEL_TYPE_TASK_ARROW_RIGHT, $SENTINEL_TYPE_TASK_INPUT_TOP, _
		$SENTINEL_TYPE_TASK_ARROW_WIDTH, $SENTINEL_TYPE_TASK_BUTTON_HEIGHT)
	GUICtrlSetPos($butt_save_task_type, $window_size[0]-$SENTINEL_TYPE_TASK_SAVE_RIGHT, $SENTINEL_TYPE_TASK_INPUT_TOP, _
		$SENTINEL_TYPE_TASK_SAVE_WIDTH, $SENTINEL_TYPE_TASK_BUTTON_HEIGHT)
	GUICtrlSetPos($input_sentinel_rate, $SENTINEL_RATE_INPUT_LEFT+78, $SENTINEL_RATE_INPUT_TOP, _
		$SENTINEL_RATE_INPUT_WIDTH, $SENTINEL_RATE_INPUT_HEIGHT)
	GUICtrlSetPos($label_sentinel_rate, $SENTINEL_RATE_INPUT_LEFT, $SENTINEL_RATE_INPUT_TOP+4, 74, 15)
	GUICtrlSetPos($butt_sentinel_email, $window_size[0]-$SENTINEL_IGNORE_RIGHT_MARGIN-$SENTINEL_EMAIL_BUTTON_WIDTH, _
		$SENTINEL_IGNORE_INPUT_TOP, $SENTINEL_EMAIL_BUTTON_WIDTH, $SENTINEL_IGNORE_INPUT_HEIGHT)
	local $ignore_label_width = FitLabelWidth($label_sentinel_ignore, "Ignore:", $SENTINEL_IGNORE_LABEL_WIDTH)
	local $ignore_input_left = $SENTINEL_IGNORE_LABEL_LEFT+$ignore_label_width+$LABEL_CONTROL_GAP
	GUICtrlSetPos($label_sentinel_ignore, $SENTINEL_RATE_INPUT_LEFT+$SENTINEL_IGNORE_LABEL_LEFT, $SENTINEL_IGNORE_INPUT_TOP+4, $ignore_label_width, 15)
	GUICtrlSetPos($input_sentinel_ignore, $SENTINEL_RATE_INPUT_LEFT+$ignore_input_left, $SENTINEL_IGNORE_INPUT_TOP, _
		$window_size[0]-$ignore_input_left-$SENTINEL_IGNORE_RIGHT_MARGIN, $SENTINEL_IGNORE_INPUT_HEIGHT)
	GUICtrlSetPos($butt_sentinel_add_keys, $SENTINEL_ADD_KEYS_LEFT, $window_size[1]-$SENTINEL_ADD_KEYS_TOP_OFFSET, $SENTINEL_ADD_KEYS_WIDTH, $SENTINEL_ADD_KEYS_HEIGHT)
	local $sentinel_keys_pos = TaskKeysPosition(2, $butt_sentinel_add_keys)
	local $sentinel_types_pos = ControlGetPos($GUI_configeditor, "", $combo_sentinel_types)
	local $sentinel_cmd_pos = ControlGetPos($GUI_configeditor, "", $label_sentinel_commands)
	if IsArray($sentinel_keys_pos) and IsArray($sentinel_types_pos) and IsArray($sentinel_cmd_pos) then
		local $sentinel_types_left = $sentinel_types_pos[0]+$sentinel_types_pos[2]+$SENTINEL_DRAG_GAP
		if BitAnd(GUICtrlGetState($butt_sentinel_fix), $GUI_SHOW) then
			local $sentinel_fix_pos = ControlGetPos($GUI_configeditor, "", $butt_sentinel_fix)
			if IsArray($sentinel_fix_pos) then $sentinel_types_left = $sentinel_fix_pos[0]+$sentinel_fix_pos[2]+$SENTINEL_DRAG_GAP
		endif
		local $sentinel_types_drag_w = $window_size[0]-$SENTINEL_DRAG_RIGHT_MARGIN-$sentinel_types_left
		if $sentinel_types_drag_w < $SENTINEL_DRAG_MIN_WIDTH then $sentinel_types_drag_w = $SENTINEL_DRAG_MIN_WIDTH
		GUICtrlSetPos($label_sentinel_types_drag, $sentinel_types_left, $sentinel_types_pos[1], $sentinel_types_drag_w, $sentinel_types_pos[3])
		local $sentinel_fill_top = $SENTINEL_TYPE_TASK_INPUT_TOP+$SENTINEL_TYPE_TASK_INPUT_HEIGHT+$SENTINEL_DRAG_GAP
		local $sentinel_fill_h = $sentinel_cmd_pos[1]-$SENTINEL_DRAG_GAP-$sentinel_fill_top
		if $sentinel_fill_h < $SENTINEL_DRAG_MIN_WIDTH then $sentinel_fill_h = $SENTINEL_DRAG_MIN_WIDTH
		GUICtrlSetPos($label_sentinel_fill_drag, $SENTINEL_TYPES_COMBO_LEFT, $sentinel_fill_top, _
			$window_size[0]-$SENTINEL_TYPES_COMBO_LEFT-$SENTINEL_DRAG_RIGHT_MARGIN, $sentinel_fill_h)
		local $sentinel_keys_drag_w = $window_size[0]-$SENTINEL_DRAG_RIGHT_MARGIN-$sentinel_keys_pos[0]-$sentinel_keys_pos[2]-$SENTINEL_DRAG_GAP
		if $sentinel_keys_drag_w < $SENTINEL_DRAG_MIN_WIDTH then $sentinel_keys_drag_w = $SENTINEL_DRAG_MIN_WIDTH
		GUICtrlSetPos($label_sentinel_keys_drag, $sentinel_keys_pos[0]+$sentinel_keys_pos[2]+$SENTINEL_DRAG_GAP, $sentinel_keys_pos[1], $sentinel_keys_drag_w, $sentinel_keys_pos[3])
	endif
	return true
endfunc



; Keep the calendar inside the left half of the Scheduled Tasks tab while
; allowing the native month control to add or remove months as space permits.
func LayoutScheduleCalendar()
	local $window_size = WinGetClientSize($GUI_configeditor)
	if not IsArray($window_size) then return false

	local $right_position = ControlGetPos($GUI_configeditor, "", $group_presets)
	if not IsArray($right_position) then return false

	local $group_width = $right_position[0]-$SCHEDULE_LEFT-$GROUP_MARGIN
	local $group_height = $window_size[1]-$SCHEDULE_DATE_TOP-$SCHEDULE_BOTTOM_AREA
	local $calendar_width = $group_width-$SCHEDULE_CALENDAR_HORIZONTAL_PADDING
	local $calendar_height = $group_height-$SCHEDULE_CALENDAR_TOP_PADDING-$SCHEDULE_CALENDAR_BOTTOM_PADDING
	local $month_width = _GUICtrlMonthCal_GetMinReqWidth($calendar_date_picker)
	local $month_height = _GUICtrlMonthCal_GetMinReqHeight($calendar_date_picker)
	local $columns = Int($calendar_width/$month_width)
	local $rows = Int($calendar_height/$month_height)
	if $columns < 1 then $columns = 1
	if $rows < 1 then $rows = 1
	$calendar_picker_count = Ceiling(($columns*$rows)/$SCHEDULE_MAX_MONTHS_PER_PICKER)
	if $calendar_picker_count < 1 then $calendar_picker_count = 1
	if $calendar_picker_count > UBound($calendar_date_pickers) then $calendar_picker_count = UBound($calendar_date_pickers)
	local $picker_height = Int(($calendar_height-(($calendar_picker_count-1)*$SCHEDULE_PICKER_GAP))/$calendar_picker_count)

	GUICtrlSetPos($group_time, $SCHEDULE_LEFT, $SCHEDULE_TIME_TOP, $group_width, $SCHEDULE_TIME_HEIGHT)
	GUICtrlSetPos($group_date, $SCHEDULE_LEFT, $SCHEDULE_DATE_TOP, $group_width, $group_height)

	for $i = 0 to UBound($calendar_date_pickers)-1
		if $i < $calendar_picker_count then
			GUICtrlSetPos($calendar_date_pickers[$i], $SCHEDULE_LEFT+$SCHEDULE_CALENDAR_SIDE_PADDING, _
				$SCHEDULE_DATE_TOP+$SCHEDULE_CALENDAR_TOP_PADDING+(($picker_height+$SCHEDULE_PICKER_GAP)*$i), $calendar_width, $picker_height)
		else
			GUICtrlSetState($calendar_date_pickers[$i], $GUI_HIDE)
		endif
	next

	GUICtrlSetPos($calendar_blinds, $SCHEDULE_LEFT+$SCHEDULE_CALENDAR_SIDE_PADDING, _
		$SCHEDULE_DATE_TOP+$SCHEDULE_CALENDAR_TOP_PADDING, $calendar_width, $calendar_height)
	SetCalendar()
	return true
endfunc



; Keep the Schedules task helpers on their bottom-left row above the Task.
;
func LayoutScheduleTaskControls()
	local $window_size = WinGetClientSize($GUI_configeditor)
	if not IsArray($window_size) then return false
	local $row_y = $window_size[1]-$SCHEDULE_TASK_ROW_OFFSET
	local $label_position = ControlGetPos($GUI_configeditor, "", $label_schedule_commands)
	if IsArray($label_position) then GUICtrlSetPos($label_schedule_commands, $SCHEDULE_TASK_ROW_LEFT, $row_y, $label_position[2], $label_position[3])
	GUICtrlSetPos($combo_available_schedule_commands, $SCHEDULE_TASK_ROW_LEFT+$SCHEDULE_COMMAND_COMBO_LEFT, $row_y-2, $SCHEDULE_COMMAND_COMBO_WIDTH, 23)
	GUICtrlSetPos($butt_schedule_add_keys, $SCHEDULE_TASK_ROW_LEFT+$SCHEDULE_COMMAND_COMBO_LEFT+$SCHEDULE_COMMAND_COMBO_WIDTH+$SCHEDULE_KEYS_GAP, _
																						$row_y+$SCHEDULE_KEYS_TOP_TWEAK, $SCHEDULE_KEYS_WIDTH, 23)
	local $schedule_keys_pos = TaskKeysPosition(3, $butt_schedule_add_keys)
	if IsArray($schedule_keys_pos) then
		local $schedule_keys_drag_w = $window_size[0]-$SCHEDULE_RIGHT_MARGIN-$schedule_keys_pos[0]-$schedule_keys_pos[2]-$SCHEDULE_DRAG_GAP
		if $schedule_keys_drag_w < $SCHEDULE_DRAG_MIN_WIDTH then $schedule_keys_drag_w = $SCHEDULE_DRAG_MIN_WIDTH
		GUICtrlSetPos($label_schedule_keys_drag, $schedule_keys_pos[0]+$schedule_keys_pos[2]+$SCHEDULE_DRAG_GAP, $schedule_keys_pos[1], $schedule_keys_drag_w, $schedule_keys_pos[3])
		local $schedule_help_pos = ControlGetPos($GUI_configeditor, "", $group_schedule_help)
		if IsArray($schedule_help_pos) then
			local $schedule_fill_top = $schedule_help_pos[1]+$schedule_help_pos[3]
			local $schedule_fill_h = $schedule_keys_pos[1]-$schedule_fill_top
			if $schedule_fill_h < $SCHEDULE_DRAG_MIN_WIDTH then $schedule_fill_h = $SCHEDULE_DRAG_MIN_WIDTH
			GUICtrlSetPos($label_schedule_fill_drag, $schedule_help_pos[0], $schedule_fill_top, $schedule_help_pos[2], $schedule_fill_h)
		endif
	endif
	return true
endfunc



; Capture fixed control dimensions and their offsets within the right-side
; groups. Only explicitly expandable fields are allowed to change width.
func SetScheduleRightControlResizing()
	local $groups[] = [$group_presets, $group_frequency, $group_switches, $group_schedule_help]

	for $group in $groups
		GUICtrlSetResizing($group, $GUI_DOCKALL)
	next

	$schedule_right_layout_count = 0
	RegisterScheduleRightControl($combo_presets, $group_presets, "expand")
	RegisterScheduleRightControl($butt_del_schedule, $group_presets, "right")
	RegisterScheduleRightControl($butt_revert_schedule, $group_presets, "right")
	RegisterScheduleRightControl($butt_save_schedule, $group_presets, "right")
	RegisterScheduleRightControl($combo_frequency, $group_frequency)
	RegisterScheduleRightControl($label_custom_frequency, $group_frequency)
	RegisterScheduleRightControl($combo_custom_unit, $group_frequency)
	RegisterScheduleRightControl($combo_custom_period, $group_frequency)
	RegisterScheduleRightControl($check_preset_enabled, $group_switches, "switch_left")
	RegisterScheduleRightControl($check_master_enabled, $group_switches, "switch_right")
	RegisterScheduleRightControl($label_help_box, $group_schedule_help, "expand")
	RegisterScheduleRightControl($input_schedule_skip, $group_skip, "expand")
	RegisterScheduleRightControl($butt_schedule_skip_pick, $group_skip, "right")
endfunc



; Records a schedule control's offsets inside its group for later resizing.
; Used while the schedule tab is built.
;
func RegisterScheduleRightControl($control, $group, $resize_mode="fixed")
	local $control_position = ControlGetPos($GUI_configeditor, "", $control)
	local $group_position = ControlGetPos($GUI_configeditor, "", $group)
	if not IsArray($control_position) or not IsArray($group_position) then return false
	$schedule_right_layout_count += 1
	$schedule_right_layout[$schedule_right_layout_count][0] = $control
	$schedule_right_layout[$schedule_right_layout_count][1] = $group
	$schedule_right_layout[$schedule_right_layout_count][2] = $control_position[0]-$group_position[0]
	$schedule_right_layout[$schedule_right_layout_count][3] = $control_position[1]-$group_position[1]
	$schedule_right_layout[$schedule_right_layout_count][4] = $control_position[2]
	$schedule_right_layout[$schedule_right_layout_count][5] = $control_position[3]
	$schedule_right_layout[$schedule_right_layout_count][6] = $group_position[2]-$schedule_right_layout[$schedule_right_layout_count][2]-$control_position[2]
	$schedule_right_layout[$schedule_right_layout_count][7] = $resize_mode
	GUICtrlSetResizing($control, $GUI_DOCKALL)
	return true
endfunc



; Repositions the right-hand schedule groups and registered controls.
; Used when the schedule tab is laid out.
;
func LayoutScheduleRightControls()
	local $window_size = WinGetClientSize($GUI_configeditor)
	if not IsArray($window_size) then return false
	local $left_width = Int($window_size[0]/$SCHEDULE_RIGHT_DIVISOR)-$TAB_HALF_WIDTH_RIGHT_INSET
	local $right_x = $SCHEDULE_LEFT+$left_width+$GROUP_MARGIN
	local $group_width = $window_size[0]-$right_x-$SCHEDULE_RIGHT_MARGIN
	GUICtrlSetPos($group_presets, $right_x, $SCHEDULE_PRESETS_TOP, $group_width, $SCHEDULE_PRESETS_HEIGHT)
	local $frequency_width = Int(($group_width-$GROUP_MARGIN)/$SCHEDULE_FREQUENCY_DIVISOR)+$SCHEDULE_FREQUENCY_EXTRA_WIDTH
	local $switches_x = $right_x+$frequency_width+$GROUP_MARGIN
	GUICtrlSetPos($group_frequency, $right_x, $SCHEDULE_FREQUENCY_TOP, $frequency_width, $SCHEDULE_FREQUENCY_HEIGHT)
	GUICtrlSetPos($group_switches, $switches_x, $SCHEDULE_SWITCHES_TOP, $right_x+$group_width-$switches_x, $SCHEDULE_SWITCHES_HEIGHT)
	GUICtrlSetPos($group_skip, $switches_x, $SCHEDULE_SKIP_TOP, $right_x+$group_width-$switches_x, $SCHEDULE_SKIP_HEIGHT)
	GUICtrlSetPos($group_schedule_help, $right_x, $SCHEDULE_HELP_TOP, $group_width, $SCHEDULE_HELP_HEIGHT)

	for $i = 1 to $schedule_right_layout_count
		local $group_position = ControlGetPos($GUI_configeditor, "", $schedule_right_layout[$i][1])
		if not IsArray($group_position) then continueloop
		local $control_x = $group_position[0]+$schedule_right_layout[$i][2]
		local $control_y = $group_position[1]+$schedule_right_layout[$i][3]
		local $control_width = $schedule_right_layout[$i][4]

		switch $schedule_right_layout[$i][7]
			case "expand"
				$control_width = $group_position[2]-$schedule_right_layout[$i][2]- $schedule_right_layout[$i][6]

			case "right"
				$control_x = $group_position[0]+$group_position[2]- $schedule_right_layout[$i][6]-$control_width

			case "switch_left", "switch_right"
				$control_width = Int(($group_position[2]-$SCHEDULE_SWITCH_LEFT_PADDING-$SCHEDULE_SWITCH_BUTTON_GAP-$SCHEDULE_SWITCH_RIGHT_PADDING)/2)
				$control_y = $group_position[1]+$SCHEDULE_SWITCH_FRAME_TOP+Int(($group_position[3]-$SCHEDULE_SWITCH_FRAME_TOP-$SCHEDULE_SWITCH_FRAME_BOTTOM-$schedule_right_layout[$i][5])/2)

				if $schedule_right_layout[$i][7] = "switch_left" then
					$control_x = $group_position[0]+$SCHEDULE_SWITCH_LEFT_PADDING
				else
					$control_x = $group_position[0]+$group_position[2]-$SCHEDULE_SWITCH_RIGHT_PADDING-$control_width
				endif
			endswitch

		GUICtrlSetPos($schedule_right_layout[$i][0], $control_x, $control_y, $control_width, $schedule_right_layout[$i][5])
	next

	local $schedule_switches_pos = ControlGetPos($GUI_configeditor, "", $group_switches)
	local $schedule_help_pos = ControlGetPos($GUI_configeditor, "", $group_schedule_help)
	if IsArray($schedule_switches_pos) and IsArray($schedule_help_pos) then
		local $schedule_switches_drag_top = $schedule_switches_pos[1]+$schedule_switches_pos[3]
		local $schedule_switches_drag_h = $schedule_help_pos[1]-$schedule_switches_drag_top
		if $schedule_switches_drag_h < $SCHEDULE_DRAG_MIN_WIDTH then $schedule_switches_drag_h = $SCHEDULE_DRAG_MIN_WIDTH
		GUICtrlSetPos($label_schedule_switches_drag, $schedule_switches_pos[0], $schedule_switches_drag_top, $schedule_switches_pos[2], $schedule_switches_drag_h)
	endif

	return true
endfunc



; Keep the shared Task controls at their original height and bottom offsets.
func LayoutSharedTaskControls()
	local $window_size = WinGetClientSize($GUI_configeditor)
	if not IsArray($window_size) then return false
	GUICtrlSetPos($group_task, $TASK_GROUP_LEFT, _
		$window_size[1]-$TASK_GROUP_BOTTOM-$TASK_GROUP_HEIGHT, _
		$window_size[0]-$TASK_GROUP_LEFT-$TASK_GROUP_RIGHT, $TASK_GROUP_HEIGHT)
	local $history_width = 0
	if $task_history = $ON then $history_width = $TASK_HISTORY_TOTAL_WIDTH-$TASK_HISTORY_VISIBLE_EXTRA_WIDTH
	GUICtrlSetPos($input_task, $TASK_INPUT_LEFT, _
		$window_size[1]-$TASK_INPUT_BOTTOM-$TASK_INPUT_HEIGHT, _
		$window_size[0]-$TASK_INPUT_LEFT-$TASK_INPUT_RIGHT-$history_width, $TASK_INPUT_HEIGHT)
	GUICtrlSetPos($butt_test_task, $window_size[0]-$TASK_TEST_RIGHT-$TASK_TEST_WIDTH, _
		$window_size[1]-$TASK_TEST_BOTTOM-$TASK_TEST_HEIGHT, _
		$TASK_TEST_WIDTH, $TASK_TEST_HEIGHT)
	PositionTaskHistoryChevron()
	return true
endfunc



; All Done remains visible and bottom-right on every tab, including Options.
func LayoutAllDoneButton()
	local $window_size = WinGetClientSize($GUI_configeditor)
	if not IsArray($window_size) then return false
	GUICtrlSetPos($butt_done, $window_size[0]-$ALL_DONE_RIGHT-$ALL_DONE_WIDTH, _
		$window_size[1]-$ALL_DONE_BOTTOM-$ALL_DONE_HEIGHT, $ALL_DONE_WIDTH, $ALL_DONE_HEIGHT)
	return true
endfunc



; Saves the editor position and size to the ini when on screen.
; Used after moves and resizes.
;
func SaveXYPrefs()

	if not CheckSize() then return

	; Set the actual variables, too, so we can refer to them
	local $size_array = WinGetPos($GUI_configeditor)
	if not IsArray($size_array) then return

	if not BitAND(WinGetState($GUI_configeditor), $WIN_STATE_MINIMIZED) then
		IniWrite($ini_path, $my_name, "editor_x", WindowPositionCoord($size_array[0], "x", true, $size_array))
		IniWrite($ini_path, $my_name, "editor_y", WindowPositionCoord($size_array[1], "y", true, $size_array))
	endif

	$size_array = WinGetClientSize($GUI_configeditor)

	if not IsArray($size_array) then return

	if $size_array[0] >= $min_width then
		IniWrite($ini_path, $my_name, "editor_width", $size_array[0])
	endif

	if $size_array[1] >= $min_height then
		IniWrite($ini_path, $my_name, "editor_height", $size_array[1])
	endif
endfunc



; Import Tasks.
;
; Import safety scan. Flags tasks containing commands that could harm the
; importer: running programs, capturing keystrokes, destroying files,
; persisting itself or disrupting the session. Findings land in a [0]-count
; array of [tier, origin, evidence] rows, where evidence is the offending
; command itself; the report prints one section per tier, 4 down to 1, most
; dangerous first. Recoverable actions are ignored. $scope hushes routine
; Sentinel plumbing, Sentinels section only.
;
func ScanImportTask($task, $origin, byref $findings, $scope="")
	local $seen = @LF
	local $chunks = StringSplit($task, "**", $STR_ENTIRESPLIT)
	for $i = 1 to $chunks[0]
		local $chunk = StringStripWS($chunks[$i], $STR_STRIP_ENDS)
		if $chunk = "" then continueloop
		local $matches = StringRegExp($chunk, "(?i)\b(launch|executeselected|execute|runselected|download|record|delete|killprocess|killwindow|terminate|emptyrecyclebin|filewritedata|fileappenddata|filecreate|filesave|filecopy|foldercopy|movefile|movefolder|moveto|rename|createstartuptask|systemshutdown|systemreboot|systemlogoff|systemhibernate|systemsleep|lockpc|lockworkstation)\s*\(", 3)
		if IsArray($matches) then
			for $j = 0 to UBound($matches)-1
				local $head = StringLower(StringRegExpReplace($matches[$j], "\s*\($", ""))
				if StringInStr($seen, @LF & $head & $chunk & @LF) then continueloop
				$seen &= $head & $chunk & @LF
				local $tier = ImportSafetyTier($head)
				if not $tier then continueloop
				if $scope = $SENTINELS_SECTION and SentinelPlumbingHead($head) then continueloop
				AddSafetyFinding($findings, $tier, $origin, $chunk)
			next
		endif
		; A task that is a file path runs that file's contents as commands.
		if StringInStr($seen, @LF & $chunk & @LF) then continueloop
		if StringRegExp($chunk, "(?i)^([a-z]:[\\/]|\\\\)") then
			$seen &= $chunk & @LF
			AddSafetyFinding($findings, 4, $origin, $chunk)
		elseif StringRegExp($chunk, "(?i)\.(exe|bat|cmd|ps1|vbs|vbe|js|jse|wsf|wsh|msi|lnk|au3|a3x|kc|scr|com|pif|reg|cpl|msc|ini)\s*$") then
			$seen &= $chunk & @LF
			AddSafetyFinding($findings, 4, $origin, $chunk)
		endif
	next
endfunc


; Tier for one denylisted command head (lowercase). Empty when safe.
func ImportSafetyTier($head)
	switch $head
		case "launch", "executeselected", "execute", "runselected", "download"
			return 4
		case "record"
			return 3
		case "delete", "killprocess", "killwindow", "terminate", "emptyrecyclebin", "filewritedata", "fileappenddata", _
			"filecreate", "filesave", "filecopy", "foldercopy", "movefile", "movefolder", "moveto", "rename"
			return 3
		case "createstartuptask"
			return 2
		case "systemshutdown", "systemreboot", "systemlogoff", "systemhibernate", "systemsleep", "lockpc", "lockworkstation"
			return 1
	endswitch
	return ""
endfunc


; Routine Sentinel file plumbing (lowercase head). Everyday move and copy
; work a Sentinel does to dropped files, never worth flagging on import.
func SentinelPlumbingHead($head)
	switch $head
		case "rename", "moveto", "movefile", "movefolder", "filecopy", "foldercopy"
			return true
	endswitch
	return false
endfunc


; Display name for one safety tier.
func SafetyTierName($tier)
	switch $tier
		case 4
			return "Runs programs / fetches remote files:"
		case 3
			return "Potentially destroys data:"
		case 2
			return "Persists itself:"
		case else
			return "Potentially disruptive:"
	endswitch
endfunc


; Append one finding to a [0]-count findings array.
func AddSafetyFinding(byref $findings, $tier, $origin, $detail)
	local $count = $findings[0][0]+1
	ReDim $findings[$count+1][3]
	$findings[0][0] = $count
	$findings[$count][0] = $tier
	$findings[$count][1] = $origin
	$findings[$count][2] = $detail
endfunc


; Scan one batch of collected import rows ([key, task, section] triplets).
; Each row carries its own section, so Sentinel plumbing hushes per row.
func ScanImportRows($items, byref $findings)
	if not IsArray($items) then return false
	for $i = 1 to $items[0][0]
		ScanImportTask($items[$i][1], FriendlyImportOrigin($items[$i][2], $items[$i][0]), $findings, $items[$i][2])
	next
	return true
endfunc


; Friendly "[section] trigger" for safety and import reports. Sentinel keys
; are not HotKeys, so they print raw instead of going through the HotKey formatter.
func FriendlyImportOrigin($section, $key)
	switch $section
		case $WINTRIGGERS_SECTION
			return "[" & $section & "] " & GetDisplayedWindowTrigger($key)
		case $EVENTTRIGGERS_SECTION, $CLIPBOARDTRIGGERS_SECTION
			return "[" & $section & "] " & GetSystemTriggerName($key)
		case $SENTINELS_SECTION
			return "[" & $section & "] " & $key
		case else
			return "[" & $section & "] " & HotKeyToUserString($key)
	endswitch
endfunc


; Checks imported tasks for dangerous commands before anything is written.
; Returns true when the import may proceed: either nothing was flagged, or you
; read the report and picked "Yes, Import!". Returns false when you pick "No",
; which cancels the import. Flagged imports always write a fresh timestamped
; report file and open it beside the prompt; reports are never appended to.
; $parent owns the follow-on dialog, 0 means no owner.
func ImportSafetyGate($clean_items, $conflict_items, $parent=0)
	local $findings[1][3] = [[0]]
	ScanImportRows($clean_items, $findings)
	ScanImportRows($conflict_items, $findings)
	if not $findings[0][0] then return true
	local $report = "KeyBind Import Safety Report: [ " & _
			_NowCalcDate() & " @ " & _NowTime() & " ]" & $LOG_LF & _
			"The following imported tasks contain potentially dangerous commands.." & $LOG_LF
	local $seen_origins = @LF
	for $tier = 4 to 1 step -1
		local $tier_headed = false
		for $i = 1 to $findings[0][0]
			if $findings[$i][0] <> $tier then continueloop
			; One entry per trigger, kept at its most dangerous tier.
			if StringInStr($seen_origins, @LF & $findings[$i][1] & @LF) then continueloop
			$seen_origins &= $findings[$i][1] & @LF
			if not $tier_headed then
				$report &= $LOG_LF & SafetyTierName($tier) & $LOG_LF & $LOG_LF
				$tier_headed = true
			endif
			$report &= $findings[$i][1] & @Tab & "=>" & @Tab & $findings[$i][2] & $LOG_LF
		next
		if $tier_headed then $report &= $LOG_LF
	next
	local $safety_report = ServerDir() & "\KeyBindImportSafety [" & StringRegExpReplace(GetUserDate($ini_path, $my_name, "date_format"), '[\\/:*?"<>|]', "-") & _
		" @" & @HOUR & "." & @MIN & "." & @SEC & "].log"
	if not EnsureServerDir() then
		ReportDirUnavailable($parent)
		return false
	endif
	FileWrite($safety_report, $report & $LOG_LF & $LOG_LF & _
		"Note: This security check cannot read the commands inside any script files that tasks may call " & _
		"(which can be referenced by a relative path or a " & '@Token' & " without being flagged here)." & $LOG_LF & _
		"Review any called script files carefully before implementing." & $LOG_LF)
	OpenSomething($safety_report)
	local $small_desc = "Some"
	if $findings[0][0] > 9 then $small_desc = "Many"
	local $description = $small_desc & " imported tasks contain potentially dangerous commands." & $MSG_LF & $MSG_LF & _
		"A report of the flagged tasks has been created and opened in your preferred editor." & $MSG_LF & $MSG_LF & _
		"Do you want to import anyway?"
	local $unsafe_choices[3] = [2, "Yes, Import!", "No. Cancel import!"]
	; $remember stays false: this warning always posts, on every import.
	return UserDialog("Unsafe Tasks?", $description, $unsafe_choices, default, 0.25, 0, true, false, true, _
					$HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, $ini_path, $my_name, true, true, "shell32.dll", -237, $parent, 2) == 1
endfunc


; Remove the optional HTTPS prefix from a lookup template for storage.
; Takes a template string; reads $DEFINE_URL_SCHEME. Returns trimmed text
; without one leading HTTPS prefix, matched case-insensitively. Leaves other
; schemes and repeated HTTPS prefixes intact for DefineUrlValid() to reject.
; Reads/writes no files.
; Options, command setters and runtime requests share this representation.
func LookupUrlText($url)
	$url = StringStripWS($url, $STR_STRIP_ENDS)
	if StringLeft($url, StringLen($DEFINE_URL_SCHEME)) = $DEFINE_URL_SCHEME then
		local $bare = StringTrimLeft($url, StringLen($DEFINE_URL_SCHEME))
		if StringLeft($bare, StringLen($DEFINE_URL_SCHEME)) <> $DEFINE_URL_SCHEME then $url = $bare
	endif
	return $url
endfunc


; Accept lookup templates that can be opened over HTTPS with a lookup target.
; Takes a full HTTPS URL or scheme-free template; reads $LOOKUP_TOKEN via
; validation and $DEFINE_URL_SCHEME via LookupUrlText(). Returns true when
; @LookUp exists and no other scheme or leading relative path is present;
; false otherwise. A numeric port in the authority is allowed. Saves nothing.
; Options, definition fetching and web searches use the same validation.
func DefineUrlValid($url)
	$url = LookupUrlText($url)
	if StringRegExp($url, "^[/?#]") then return false
	if StringRegExp($url, "^[^/?#]*:(?![0-9]+(?:[/?#]|$))") then return false
	return StringInStr($url, $LOOKUP_TOKEN) <> 0
endfunc



; Fetches the sample word through the Define URL input and opens the fetched
; page for marker marking. The dialog shows the page body; your OK derives
; markers from your selection alone and writes them into the display inputs.
; The saved Start and End values play no part. False when the URL, the
; fetch or your selection fails.
;
func FetchDefineSample()
	local $url = LookupUrlText(GUICtrlRead($input_define_url))
	if not DefineUrlValid($url) then
		UserDialog($my_name, $LOOKUP_URL_REQUIREMENTS, $USER_DIALOG_OK)
		return false
	endif
	GUICtrlSetState($butt_define_fetch, $GUI_DISABLE)
	SetOptionStatus("Fetch in progress...")
	_WinAPI_RedrawWindow(GUICtrlGetHandle($butt_define_fetch), 0, 0, BitOr($RDW_INVALIDATE, $RDW_UPDATENOW))
	local $sample_url = DeTokenizeString(StringReplace($DEFINE_URL_SCHEME & $url, $LOOKUP_TOKEN, EncodeUrlWord($DEFINE_SAMPLE_WORD)))
	local $html = GetDefineSampleHtml($sample_url)
	if @error or not $html then
		GUICtrlSetState($butt_define_fetch, $GUI_ENABLE)
		ClearOptionStatus()
		UserDialog($my_name, "KeyBind could not fetch the sample page.", $USER_DIALOG_OK)
		return false
	endif
	SetOptionStatus("Preparing source...")
	local $work = StringRegExpReplace($html, "(*BSR_UNICODE)\R", @CRLF)
	local $body_at = StringInStr($work, "<body")
	if not $body_at then $body_at = StringInStr($work, "<BODY")
	local $body_from = 1
	if $body_at then
		local $body_end = StringInStr($work, ">", 0, 1, $body_at)
		if $body_end then $body_from = $body_end+1
	endif
	local $view = StringMid($work, $body_from)
	if not DefineMarkersDialog($view, $work, $html, $body_from) then return false
	return true
endfunc



; Encodes source characters as RTF without changing displayed source text.
; Takes a source string; returns escaped ASCII RTF, using signed UTF-16 units
; for Unicode and one paragraph break per LF. CR is skipped because callers
; supply CRLF or LF source. No globals or settings are read or written.
func EscapeDefineRtf($text)
	local $result = StringRegExpReplace($text, "\\", "\\\\")
	$result = StringRegExpReplace($result, "{", "\\{")
	$result = StringRegExpReplace($result, "}", "\\}")
	$result = StringReplace($result, @CR, "")
	$result = StringReplace($result, @LF, "\par ")
	$result = StringReplace($result, @TAB, "\tab ")
	local $odd = StringRegExp($result, "[^\x20-\x7E]", 3)
	if @error then return $result
	local $done = ""
	for $i = 0 to UBound($odd)-1
		if StringInStr($done, $odd[$i]) then continueloop
		$done &= $odd[$i]
		local $code = AscW($odd[$i])
		if $code > 32767 then $code -= 65536
		$result = StringReplace($result, $odd[$i], "\u" & $code & "?")
	next
	return $result
endfunc


; Colors HTML source while leaving all visible characters selectable.
; Takes the displayed source and reads font_mono plus DEFINE_SOURCE_COLORS.
; Returns one ASCII RTF document: dark text, muted blue tags, grey comments
; and script/style blocks, and muted green quoted tag values. Does not render
; HTML, decode entities or remove interior source. Called once when opening
; the RichEdit viewer; writes no settings and performs no native formatting.
func DefineSourceRtf($source)
	local $rtf = "{\rtf1\ansi\uc1{\fonttbl{\f0 " & EscapeDefineRtf($font_mono) & ";}}{\colortbl;"
	for $color in $DEFINE_SOURCE_COLORS
		local $hex = Hex($color, 6)
		$rtf &= "\red" & Dec(StringLeft($hex, 2)) & "\green" & Dec(StringMid($hex, 3, 2)) & "\blue" & Dec(StringRight($hex, 2)) & ";"
	next
	$rtf &= "}\f0\fs18\sa0\sb0 "
	local $offset = 1
	while $offset <= StringLen($source)
		local $token = ReadDefineHtmlToken($source, $offset)
		if $token = "" then exitloop
		if StringRegExp($token, "(?is)^(?:<!--|<(?:script|style)\b)") then
			$rtf &= "\cf3 " & EscapeDefineRtf($token)
		elseif StringLeft($token, 1) = "<" and StringLen($token) > 1 then
			local $parts = StringRegExp($token, '(?s)"[^"]*"|''[^'']*''|[^"'']+|["'']', 3)
			for $part in $parts
				local $quoted = StringLeft($part, 1) = '"' or StringLeft($part, 1) = "'"
				$rtf &= ($quoted ? "\cf4 " : "\cf2 ") & EscapeDefineRtf($part)
			next
		else
			$rtf &= "\cf1 " & EscapeDefineRtf($token)
		endif
	wend
	return $rtf & "}"
endfunc


; Removes excessive blank lines from the displayed HTML source.
; Takes CRLF source and fills gaps with a count in [0][0], followed by rows
; containing a zero-based compacted offset and the removed character count.
; Returns source with at most two consecutive empty lines; spaces and tabs
; alone also count as empty. Retains indentation on nonempty lines. Reads no
; globals and writes no settings. The RichEdit viewer uses gaps to translate
; both selection edges back to the original HTML before deriving markers.
func CompactDefineSource($source, byref $gaps)
	redim $gaps[1][2]
	$gaps[0][0] = 0
	local $result = "", $from = 1, $offset = 1
	while true
		local $match = StringRegExp($source, "(?m)(?:^[ \t]*\r\n){3,}", 1, $offset)
		if @error then exitloop
		$offset = @extended
		local $length = StringLen($match[0])
		local $kept = StringLeft($match[0], StringInStr($match[0], @LF, 0, 2))
		$result &= StringMid($source, $from, $offset-$length-$from) & $kept
		$gaps[0][0] += 1
		local $count = $gaps[0][0]
		if $count >= UBound($gaps) then redim $gaps[$count+32][2]
		$gaps[$count][0] = StringLen($result)
		$gaps[$count][1] = $length-StringLen($kept)
		$from = $offset
	wend
	return $result & StringMid($source, $from)
endfunc


; Maps a RichEdit selection edge back to the original CRLF source.
; Takes displayed source, a zero-based native offset and the gap table from
; CompactDefineSource(). Returns the original zero-based source offset by
; accounting for CRLF paragraphs and removed blank lines. Reads no globals
; and writes nothing. Both selection edges use this before the existing
; marker derivation receives its one-based source positions.
func DefineRichOffset($view, $offset, byref $gaps)
	local $prefix = StringLeft(StringReplace($view, @CRLF, @LF), $offset)
	StringReplace($prefix, @LF, "")
	local $compact_offset = $offset+@extended
	local $source_offset = $compact_offset
	for $gap = 1 to $gaps[0][0]
		if $compact_offset < $gaps[$gap][0] then exitloop
		$source_offset += $gaps[$gap][1]
	next
	return $source_offset
endfunc


; Shows sample source so a selected definition can produce unique markers.
; Takes source after body, the full CRLF work buffer, raw HTML and the
; one-based source offset. Rich mode trims leading markup, limits runs to
; two empty lines and colors source. Source preparation disables environment
; expansion temporarily; the previous option is restored before GUI creation.
; A false rich value retains the original plain Edit method. Plain text switches methods;
; RichEdit initialization failure also uses the plain method. Reopening the
; same source reuses the cached view and RTF instead of rebuilding them. Maps selection
; offsets before calling the existing marker derivation. Returns true after
; updating marker inputs, false on Cancel. Saves only existing dialog geometry;
; failed marker checks leave the dialog open with their reason.
;
func DefineMarkersDialog($view, $work, $html, $view_from, $rich=true)
	local $define_source_expand_env_strings = AutoItSetOption("ExpandEnvStrings", 0)
	local $plain_view = StringLeft($view, $DEFINE_DIALOG_MAX), $plain_from = $view_from
	local $gaps[1][2] = [[0, 0]]
	if $rich and $html = $fetched_sample_view_html and $fetched_sample_rtf <> "" then
		$view = $fetched_sample_view
		$view_from = $fetched_sample_view_from
		$gaps = $fetched_sample_gaps
	elseif $rich then
		local $first_text = FirstDefineTextOffset($view)
		$view = StringLeft(CompactDefineSource(StringMid($view, $first_text), $gaps), $DEFINE_DIALOG_MAX)
		$view_from += $first_text-1
		$fetched_sample_view_html = $html
		$fetched_sample_view = $view
		$fetched_sample_view_from = $view_from
		$fetched_sample_gaps = $gaps
		$fetched_sample_rtf = DefineSourceRtf($view)
	else
		$view = $plain_view
	endif
	AutoItSetOption("ExpandEnvStrings", $define_source_expand_env_strings)
	local $old_gui_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $old_coord_mode = AutoItSetOption("GUICoordMode", 1)
	local const $DESIGN_W = 720
	local const $DESIGN_H = 480
	local $mark_title = "Mark the definition"
	local $mark_spot = DialogRecallPos($mark_title, $ini_path, $my_name)
	local $mark_w = $DESIGN_W
	local $mark_h = $DESIGN_H
	local $mark_saved_w = KeyBindIniRead($ini_path, $my_name, "msgbox_" & CleanPrefName($mark_title) & "_width", 0)
	local $mark_saved_h = KeyBindIniRead($ini_path, $my_name, "msgbox_" & CleanPrefName($mark_title) & "_height", 0)
	if $mark_saved_w >= $DESIGN_W then $mark_w = $mark_saved_w
	if $mark_saved_h >= $DESIGN_H then $mark_h = $mark_saved_h
	local $dialog_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $input_face = ReadFontPrefs("inputbox_font", $INPUTBOX_FONT_DEFAULT)
	local $dialog_ratio = $dialog_face[1]/8.5
	local $gui = GUICreate($mark_title, $mark_w, $mark_h, $mark_spot[0], $mark_spot[1], BitOR($WS_CAPTION, $WS_SYSMENU, $WS_SIZEBOX, $WS_MAXIMIZEBOX), _
																											BitOR($WS_EX_DLGMODALFRAME, $WS_EX_TOPMOST))
	GUISetFont($dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0], $gui)
	local const $PROMPT_TOP = 8, $SOURCE_GAP = 4
	local $prompt_height = Int(20*$dialog_ratio)
	local $source_top = $PROMPT_TOP+$prompt_height+$SOURCE_GAP
	local $button_height = Int(26*$dialog_ratio), $bottom_space = Int(54*$dialog_ratio)
	local $prompt = GUICtrlCreateLabel("", 10, $PROMPT_TOP, $mark_w-20, $prompt_height)
	GUICtrlSetResizing($prompt, BitOR($GUI_DOCKLEFT, $GUI_DOCKTOP, $GUI_DOCKRIGHT))
	local $sample_word = StringUpper(StringLeft($DEFINE_SAMPLE_WORD, 1)) & StringTrimLeft($DEFINE_SAMPLE_WORD, 1)
	GUICtrlSetData($prompt, "Select the text you would *expect* to get back from a definition of '" & $sample_word & "', and let KeyBind work out the rest")
	$prompt_height = FitLabelHeight($prompt, GUICtrlRead($prompt), $mark_w-20, $prompt_height)
	$source_top = $PROMPT_TOP+$prompt_height+$SOURCE_GAP
	GUICtrlSetPos($prompt, 10, $PROMPT_TOP, $mark_w-20, $prompt_height)
	local $edit = 0, $edit_handle = 0
	if $rich then
		$edit_handle = _GUICtrlRichEdit_Create($gui, "", 10, $source_top, $mark_w-20, $mark_h-$source_top-$bottom_space, BitOr($ES_MULTILINE, $ES_NOHIDESEL, $WS_VSCROLL, $WS_TABSTOP))
		if $edit_handle then
			_GUICtrlRichEdit_SetBkColor($edit_handle, $COLOR_WHITE)
			_GUICtrlRichEdit_SetLimitOnText($edit_handle, $DEFINE_DIALOG_MAX)
			$rich = _GUICtrlRichEdit_StreamFromVar($edit_handle, $fetched_sample_rtf)
			_SendMessage($edit_handle, $EM_SETSEL, 0, -1)
			_GUICtrlRichEdit_SetFont($edit_handle, $input_face[1], $input_face[0])
			_GUICtrlRichEdit_SetReadOnly($edit_handle)
			_SendMessage($edit_handle, $EM_SETSEL, 0, 0)
			_SendMessage($edit_handle, $EM_SCROLLCARET)
		else
			$rich = false
		endif
	endif
	if not $rich then
		if $edit_handle then _GUICtrlRichEdit_Destroy($edit_handle)
		$view = $plain_view
		$view_from = $plain_from
		$edit = GUICtrlCreateEdit("", 10, $source_top, $mark_w-20, $mark_h-$source_top-$bottom_space, BitOR($ES_READONLY, $ES_MULTILINE, $ES_NOHIDESEL, $WS_VSCROLL, $WS_TABSTOP))
		GUICtrlSetResizing($edit, BitOR($GUI_DOCKLEFT, $GUI_DOCKTOP, $GUI_DOCKRIGHT, $GUI_DOCKBOTTOM))
		GUICtrlSetFont($edit, 9, 400, 0, $font_mono)
		GUICtrlSetBkColor($edit, $COLOR_WHITE)
		$edit_handle = GUICtrlGetHandle($edit)
		_GUICtrlEdit_SetLimitText($edit_handle, $DEFINE_DIALOG_MAX)
		GUICtrlSetData($edit, $view)
	endif
	local $butt_plain = GUICtrlCreateButton("Plain text", 10, $mark_h-$bottom_space+10, Int(85*$dialog_ratio), $button_height)
	GUICtrlSetResizing(-1, BitOr($GUI_DOCKLEFT, $GUI_DOCKWIDTH, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
	GUICtrlSetTip(-1, "Open the original plain-text source viewer.")
	if not $rich then GUICtrlSetState(-1, $GUI_HIDE)
	local $butt_cancel = GUICtrlCreateButton("Cancel", $mark_w-Int(166*$dialog_ratio), $mark_h-$bottom_space+10, Int(75*$dialog_ratio), $button_height)
	GUICtrlSetResizing($butt_cancel, BitOR($GUI_DOCKRIGHT, $GUI_DOCKWIDTH, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
	GUICtrlSetTip($butt_cancel, "Close without changing the markers.")
	local $butt_ok = GUICtrlCreateButton("OK", $mark_w-Int(85*$dialog_ratio), $mark_h-$bottom_space+10, Int(75*$dialog_ratio), $button_height)
	GUICtrlSetResizing($butt_ok, BitOR($GUI_DOCKRIGHT, $GUI_DOCKWIDTH, $GUI_DOCKBOTTOM, $GUI_DOCKHEIGHT))
	GUICtrlSetTip($butt_ok, "Derive markers from your selection and save them.")
	GUICtrlSetState($butt_define_fetch, $GUI_ENABLE)
	ClearOptionStatus()
	GUISetState(@SW_SHOW, $gui)
	ControlFocus($gui, "", $edit_handle)
	local $result = false, $plain_requested = false
	local $select_down = false

	while true
		Sleep(10)
		local $msg = GUIGetMsg()
		if $msg = $GUI_EVENT_RESIZED then
			local $size = WinGetClientSize($gui)
			if IsArray($size) then
				$prompt_height = FitLabelHeight($prompt, GUICtrlRead($prompt), $size[0]-20, Int(20*$dialog_ratio))
				$source_top = $PROMPT_TOP+$prompt_height+$SOURCE_GAP
				GUICtrlSetPos($prompt, 10, $PROMPT_TOP, $size[0]-20, $prompt_height)
				local $source_height = $size[1]-$source_top-$bottom_space
				if $source_height < 1 then $source_height = 1
				if $rich then
					_WinAPI_MoveWindow($edit_handle, 10, $source_top, $size[0]-20, $source_height, true)
				else
					GUICtrlSetPos($edit, 10, $source_top, $size[0]-20, $source_height)
				endif
			endif
		endif
		if $msg = $butt_plain then
			$plain_requested = true
			exitloop
		endif
		if _IsPressed($VK_CONTROL) and _IsPressed($VK_KEY_A) then
			if not $select_down then
				$select_down = true
				_GUICtrlEdit_SetSel($edit_handle, 0, -1)
			endif
		elseif $select_down then
			$select_down = false
		endif
		if $msg = $GUI_EVENT_CLOSE or $msg = $butt_cancel then exitloop
		if $msg <> $butt_ok then continueloop
		local $sel
		if $rich then
			$sel = _GUICtrlRichEdit_GetSel($edit_handle)
		else
			$sel = _GUICtrlEdit_GetSel($edit_handle)
		endif
		if not IsArray($sel) or $sel[1] <= $sel[0] then
			UserDialog($my_name, "Select the definition text first.", $USER_DIALOG_OK)
			continueloop
		endif
		if $rich then
			$sel[0] = DefineRichOffset($view, $sel[0], $gaps)
			$sel[1] = DefineRichOffset($view, $sel[1], $gaps)
		endif
		local $sel_from = $view_from+$sel[0]
		local $sel_to = $view_from+$sel[1]
		local $start = ""
		local $finish = ""
		local $why = ""
		if not DeriveDefineMarkers($work, $sel_from, $sel_to, $start, $finish, $why) then
			UserDialog($my_name, $why, $USER_DIALOG_OK)
			continueloop
		endif
		if not StringInStr($html, $start) then
			UserDialog($my_name, "The derived start marker matches nothing on the live page. Move your selection.", $USER_DIALOG_OK)
			continueloop
		endif
		GUICtrlSetData($input_define_start, $start)
		GUICtrlSetData($input_define_end, $finish)
		$result = true
		exitloop
	wend

	local $mark_spot_now = WinGetPos($gui)
	local $mark_client_now = WinGetClientSize($gui)
	if IsArray($mark_spot_now) then DialogSavePos($mark_title, $mark_spot_now, $ini_path, $my_name)
	if IsArray($mark_client_now) then
		IniWrite($ini_path, $my_name, "msgbox_" & CleanPrefName($mark_title) & "_width", $mark_client_now[0])
		IniWrite($ini_path, $my_name, "msgbox_" & CleanPrefName($mark_title) & "_height", $mark_client_now[1])
	endif
	if $rich then _GUICtrlRichEdit_Destroy($edit_handle)
	GUIDelete($gui)
	AutoItSetOption("GUIOnEventMode", $old_gui_mode)
	AutoItSetOption("GUICoordMode", $old_coord_mode)
	if $plain_requested then return DefineMarkersDialog($plain_view, $work, $html, $plain_from, false)
	return $result
endfunc



; Import one ini file. $parent owns the safety and overwrite prompts, 0 means no owner.
func ImportIniFile(byref $import_file, $overwrite=false, $limit=false, $parent=0)

	debug("", @ScriptLineNumber, 3)
	debug("ImportIniFile(" & $import_file & "," & $overwrite & ")", @ScriptLineNumber, 3)

	if $import_file <> "" then
		local $ini_sections = KeyBindIniReadSectionNames($import_file)
		if not IsArray($ini_sections) then return

		; Sentinels travel through their own aware importer, never the blanket writer.
		if $limit = $SENTINEL then return ImportSentinels($import_file, $parent)

		local $this_trigger, $ini_section, $section_name
		local $final_msg = "Import Complete."
		local $msg_add = ""
		local $existing_value, $this_overwrite, $do_import_overwrite
		local $import_index = 0
		local $import_conflicts_index = 0
		local $import_items[1][3] = [[$import_index]]
		local $import_overwrite_items[1][3] = [[$import_conflicts_index]]

		local $schedule_score = 0

		for $i = 1 to $ini_sections[0]
			$section_name = $ini_sections[$i]
			$schedule_score = 0
			if $section_name = "KeyBind" then continueloop
			;if InArray($ignore_sections, $section_name) then continueloop	;	 NO! (used for backup restore, etc.)
			if $section_name = $SENTINELS_SECTION then
				if not $limit or $limit = $HOTKEY then ImportSentinels($import_file, $parent)
				continueloop
			endif
			if $limit then
			switch $limit
				case $HOTKEY
					if $section_name = $WINTRIGGERS_SECTION or $section_name = $EVENTTRIGGERS_SECTION or $section_name = $CLIPBOARDTRIGGERS_SECTION then continueloop

				case $WINTRIGGERS_SECTION
					if $section_name <> $WINTRIGGERS_SECTION then continueloop

				case $ALL_TRIGGERS
					if $section_name <> $WINTRIGGERS_SECTION and $section_name <> $EVENTTRIGGERS_SECTION and $section_name <> $CLIPBOARDTRIGGERS_SECTION then continueloop
			endswitch
			endif

			$ini_section = KeyBindIniReadSection($import_file, $section_name)
			if not IsArray($ini_section) then continueloop

			for $k = 1 to $ini_section[0][0]
				$this_overwrite = $overwrite
				$this_trigger = $ini_section[$k][0]

				; Store HotKeys in canonical (^!+#) modifier order, so a Win (#)
				; modifier never starts the key. Window triggers are untouched.
				if $section_name <> $WINTRIGGERS_SECTION and $section_name <> $EVENTTRIGGERS_SECTION and $section_name <> $CLIPBOARDTRIGGERS_SECTION then _
					$this_trigger = NormaliseHotKeyModifiers($this_trigger)

				; Check it isn't a schedule we are looking at.
				switch $this_trigger
					case "Dates"
						$schedule_score += 1

					case "frequency"
						$schedule_score += 1

					case "Hour"
						$schedule_score += 1

					case "Min"
						$schedule_score += 1

					case "AMPM"
				endswitch

				if $schedule_score then continueloop

				$existing_value = KeyBindIniRead($ini_path, $section_name, $this_trigger, "-*-*-DUMMY-*-*-")

				; Aliased activators ({BREAK} vs {PAUSE}, {ESC} vs {ESCAPE} et al)
				; They never match literally, so conflict forms when the exact lookup misses.
				; WE store the umodified-normalised trigger either way.
				if $existing_value = "-*-*-DUMMY-*-*-" then
					local $existing_section = KeyBindIniReadSection($ini_path, $section_name)
					if IsArray($existing_section) then
						local $import_form = HotKeyConflictForm($this_trigger)
						for $e = 1 to $existing_section[0][0]
							if HotKeyConflictForm($existing_section[$e][0]) = $import_form then
								$existing_value = $existing_section[$e][1]
								exitloop
							endif
						next
					endif
				endif

				; They didn't have this hotkey, safe to "overwrite"
				if $existing_value = "-*-*-DUMMY-*-*-" then
					$this_overwrite = true
				else
					debug("Conflicting Trigger in [" & $section_name & "]:: ", @ScriptLineNumber, 6)
					$import_conflicts_index += 1
					ReDim $import_overwrite_items[$import_conflicts_index+1][3]
					$import_overwrite_items[0][0] = $import_conflicts_index
					$import_overwrite_items[$import_conflicts_index][0] = $this_trigger
					$import_overwrite_items[$import_conflicts_index][1] = $ini_section[$k][1]
					$import_overwrite_items[$import_conflicts_index][2] = $section_name
				endif

				if $this_overwrite then
					debug("Importing [" & $section_name & "]::", @ScriptLineNumber, 6)
					$import_index += 1
					ReDim $import_items[$import_index+1][3]
					$import_items[0][0] = $import_index
					$import_items[$import_index][0] = $this_trigger
					$import_items[$import_index][1] = $ini_section[$k][1]
					$import_items[$import_index][2] = $section_name
				endif

				debug("this trigger: =>" & $this_trigger & "<=", @ScriptLineNumber, 7)
				debug("this task: =>" & $ini_section[$k][1] & "<=", @ScriptLineNumber, 7)
			next
		next

		debugPrintArray($import_overwrite_items, "$import_overwrite_items:", @ScriptLineNumber, 3)
		debugPrintArray($import_items, "$import_items:", @ScriptLineNumber, 3)

		; Safety first: dangerous commands stop the import before anything is written.
		if not ImportSafetyGate($import_items, $import_overwrite_items, $parent) then return

		; There are some conflicts with existing tasks.
		if $import_overwrite_items[0][0] then
			; User may have already decided on a course of action.
			local $import_always_overwrites_tasks = IniReadCheckBoxValue($ini_path, $my_name, "import_always_overwrites_tasks", $OFF)

			if $import_always_overwrites_tasks == $ON then
				$do_import_overwrite = 1

			; If not, we notify the user of these conflicts.
			else
				$do_import_overwrite = 0

				local $conflicts_report_string = "KeyBind Import Conflict Report: [ " & _
						_NowCalcDate() & " @ " & _NowTime()  & " ]" 		 & $LOG_LF & _
						"The following items conflict with existing trigger => tasks:" & $LOG_LF
				local $previous_trigger	= ""

				for $i = 1 to $import_overwrite_items[0][0]
					if $previous_trigger <> $import_overwrite_items[$i][2] then
						$conflicts_report_string &= $LOG_LF & "[" & $import_overwrite_items[$i][2] & "]" & $LOG_LF
					endif

					$conflicts_report_string &= $import_overwrite_items[$i][0] & @Tab & @Tab & "=>" & @Tab & @Tab & $import_overwrite_items[$i][1] & $LOG_LF
					$previous_trigger = $import_overwrite_items[$i][2]
				next

				local $conflicts_report = ServerDir() & "\KeyBindImportConflicts.log"
				local $report_note = ""
				if EnsureServerDir() then
					FileWrite($conflicts_report, $conflicts_report_string & $LOG_LF & $LOG_LF)
					OpenSomething($conflicts_report)
					$report_note = "A report of the conflicts has been created and opened in your preferred editor." & $MSG_LF
				else
					ReportDirUnavailable($parent)
				endif

				local $small_desc = "Some"
				if $import_overwrite_items[0][0] > 9 then $small_desc = "Many"
				local $description = $small_desc & " imported triggers conflict with existing triggers in your " & _
				"KeyBind configuration. if you continue, those existing triggers and tasks will be OVERWRITTEN."

				local $others_fine_str
				if $import_items[0][0] then $others_fine_str = $MSG_LF & "Note: other, non-conflicting tasks will be imported regardless of this choice." & $MSG_LF

				local $task_choices[3] = [2, "No. Keep my old tasks!", "Yes, Overwrite!"]
				$do_import_overwrite = UserDialog("Overwrite Tasks?", $description & $MSG_LF & $MSG_LF & _
					$report_note & $others_fine_str & $MSG_LF & "Do you wish to overwrite existing tasks?", _
					$task_choices, default, default, 0, true, true, true, $HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, $ini_path, $my_name, true, true, "shell32.dll", -237, $parent, 2)
			endif
		endif

		; The user wants to overwrite these tasks. (pushed Yes, button 2)
		local $import_overwrote = false
		if $import_conflicts_index and $do_import_overwrite == 2 then
			for $i = 1 to $import_overwrite_items[0][0]
				IniWrite($ini_path, $import_overwrite_items[$i][2], $import_overwrite_items[$i][0], $import_overwrite_items[$i][1])
			next
			$import_overwrote = true
			$msg_add &= "Conflicting Tasks Overwritten."
		endif

		; There was no problem with these tasks, import away.
		if $import_items[0][0] then
			for $i = 1 to $import_items[0][0]
				IniWrite($ini_path, $import_items[$i][2], $import_items[$i][0], $import_items[$i][1])
			next
		elseif not $import_overwrote then
			$msg_add &= $MSG_LF & "Absolutely Nothing Was Done!"
		endif

		; Show the new arrivals immediately.
		if IsHWnd($GUI_configeditor) then
			switch $limit
				case $HOTKEY
					RefreshHotKeys()

				case $ALL_TRIGGERS, $WINTRIGGERS_SECTION
					RefreshWinTriggers()

				case else
					RefreshHotKeys()
					RefreshWinTriggers()
			endswitch
		endif

		if $limit then $final_msg = $limit & " " & $final_msg
		MessageON($TIP_TITLE, $final_msg & $MSG_LF & $msg_add, 2000)

		; Maybe better Reload() at this point (and easier for indside config editor)
	endif
	return $import_overwrote or $import_items[0][0]
endfunc


; Sentinel-aware ini import.
;
; Checks for naing collisions with existing Sentinels and offersOnly replaces whole Sentinels

; KeyBind's business at runtime. $parent owns the clash prompts, 0 means no owner.
func ImportSentinels($import_file, $parent=0)

	debug("", @ScriptLineNumber, 3)
	debug("ImportSentinels(" & $import_file & ")", @ScriptLineNumber, 3)

	if $import_file = "" then return false
	local $section = KeyBindIniReadSection($import_file, $SENTINELS_SECTION)
	if not IsArray($section) then return false

	; Group the keys per Sentinel. Template keys and the current pointer stay yours.
	local $all_keys = @LF
	for $i = 1 to $section[0][0]
		$all_keys &= StringLower($section[$i][0]) & @LF
	next
	local $names[1] = [0]
	for $i = 1 to $section[0][0]
		local $group_name = SentinelNameFromKey($section[$i][0], $all_keys)
		if not $group_name then continueloop
		if not InArray($names, $group_name) then ArrayAdd($names, $group_name, true)
	next
	if not $names[0] then return false

	; Safety first, like every other import: nothing is written until the gate passes.
	; Scan individual and shared Tasks; folder, mask and rate are settings.
	local $rows[1][3] = [[0]]
	local $row_count = 0
	for $i = 1 to $names[0]
		local $task_prefix = StringLower($SENTINEL_KEY_PREFIX & $names[$i] & "_task")
		for $k = 1 to $section[0][0]
			if SentinelNameFromKey($section[$k][0], $all_keys) <> $names[$i] then continueloop
			if StringLeft(StringLower($section[$k][0]), StringLen($task_prefix)) <> $task_prefix and _
				StringLower($section[$k][0]) <> StringLower(SentinelKey($names[$i], "file_task")) then continueloop
			$row_count += 1
			ReDim $rows[$row_count+1][3]
			$rows[0][0] = $row_count
			$rows[$row_count][0] = $section[$k][0]
			$rows[$row_count][1] = $section[$k][1]
			$rows[$row_count][2] = $SENTINELS_SECTION
		next
	next
	for $k = 1 to $section[0][0]
		if StringLeft(StringLower($section[$k][0]), StringLen("linked_task_")) <> "linked_task_" then continueloop
		$row_count += 1
		ReDim $rows[$row_count+1][3]
		$rows[0][0] = $row_count
		$rows[$row_count][0] = $section[$k][0]
		$rows[$row_count][1] = $section[$k][1]
		$rows[$row_count][2] = $SENTINELS_SECTION
	next
	local $no_conflicts[1][3] = [[0]]
	if not ImportSafetyGate($rows, $no_conflicts, $parent) then return false

	local $imported[1] = [0]
	local $mapped_links[]
	local $old_links[1] = [0]
	local $clash_choices[4] = [3, "Skip importing this Sentinel", "Rename Sentinel", "Overwrite existing Sentinel"]
	for $i = 1 to $names[0]
		local $name = $names[$i]
		local $target = $name
		local $skip_sentinel = false
		while true
			if KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelEnabledKey($target), "") = "" then exitloop
			local $choice = UserDialog("Sentinel Exists?", "There is already a Sentinel called ''" & $target & "''." & $MSG_LF & $MSG_LF & _
						"Overwrite it, skip it, or import it under a new name? One whole Sentinel is either imported or not, never half." & $MSG_LF & $MSG_LF & _
						"Your choice is remembered for the rest of this import, and for next time.", $clash_choices, default, default, 0, true, true, true, _
						$HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, $ini_path, $my_name, true, true, "shell32.dll", -237, $parent, 3)
			if $choice = 2 then
				$target = CorzFancyInputBox("Sentinel naming conflict", "Please choose a new name for the imported ''" & $name & _
												"'' Sentinel..", $target, "", $SENTINEL_NAME_DIALOG_WIDTH, default, -1, 1, 0, $parent)
				if @error then
					$skip_sentinel = true
					exitloop
				endif
				$target = CleanSentinelName($target)
				if not $target then
					$skip_sentinel = true
					exitloop
				endif
				continueloop
			endif
			if $choice <> 3 then
				$skip_sentinel = true
				exitloop
			endif
			StopSentinelWatcher($target)
			StopSentinelFileWatcher($target)
			if MapExists($sentinel_linked_tasks, $target) and $sentinel_linked_tasks[$target] <> "" then _
				ArrayAdd($old_links, $sentinel_linked_tasks[$target], true)
			DeleteSentinelKeys($target)
			exitloop
		wend
		if $skip_sentinel then continueloop
		local $old_prefix_len = StringLen($SENTINEL_KEY_PREFIX & $name & "_")
		local $old_prefix_lower = StringLower($SENTINEL_KEY_PREFIX & $name & "_")
		for $k = 1 to $section[0][0]
			if SentinelNameFromKey($section[$k][0], $all_keys) <> $name then continueloop
			local $new_key = $section[$k][0]
			if $target <> $name and StringLeft(StringLower($section[$k][0]), $old_prefix_len) = $old_prefix_lower then _
				$new_key = $SENTINEL_KEY_PREFIX & $target & "_" & StringTrimLeft($section[$k][0], $old_prefix_len)
			local $value = $section[$k][1]
			if StringLower($new_key) = StringLower(SentinelKey($target, "linked_task")) and $value <> "" then
				local $shared_task = KeyBindIniRead($import_file, $SENTINELS_SECTION, $value, "")
				if $shared_task = "" then
					$value = ""
				else
					if not MapExists($mapped_links, $value) then
						local $new_link = NextLinkedSentinelTaskKey()
						$mapped_links[$value] = $new_link
						IniWrite($ini_path, $SENTINELS_SECTION, $new_link, $shared_task)
						IniWrite($ini_path, $SENTINELS_SECTION, $new_link & "_backup", KeyBindIniRead($import_file, $SENTINELS_SECTION, $value & "_backup", ""))
						$linked_sentinel_tasks[$new_link] = $shared_task
					endif
					$value = $mapped_links[$value]
				endif
			endif
			IniWrite($ini_path, $SENTINELS_SECTION, $new_key, $value)
		next
		IniWriteCheckBoxValue($ini_path, $SENTINELS_SECTION, SentinelEnabledKey($target), $ON)
		ArrayAdd($imported, $target, true)
	next

	if not $imported[0] then
		MessageON($TIP_TITLE, "Sentinel Import Complete." & $MSG_LF & "Absolutely Nothing Was Done!")
		return false
	endif

	GetSentinelNames()
	for $i = 1 to $imported[0]
		LoadSentinel($imported[$i])
		if $sentinel_kinds[$imported[$i]] = $SENTINEL_KIND_FILE then
			StartSentinelFileWatcher($imported[$i])
		else
			StartSentinelWatcher($imported[$i])
		endif
	next
	for $i = 1 to $old_links[0]
		CleanupLinkedSentinelTask($old_links[$i])
	next

	if IsHWnd($GUI_configeditor) then
		local $show = $current_sentinel
		if not InArray($sentinel_names, $show) then $show = $imported[1]
		SelectSentinel($show)
	endif

	MessageON($TIP_TITLE, "Sentinel Import Complete.")
	return true
endfunc


; Delete every key of one Sentinel, case-insensitively.
; Whole-sentinel overwrite starts here, so no stale keys survive the import.
func DeleteSentinelKeys($name)
	local $section = KeyBindIniReadSection($ini_path, $SENTINELS_SECTION)
	if not IsArray($section) then return false
	local $prefix = $SENTINEL_KEY_PREFIX & StringLower($name) & "_"
	for $i = 1 to $section[0][0]
		if StringLeft(StringLower($section[$i][0]), StringLen($prefix)) = $prefix then _
			IniDelete($ini_path, $SENTINELS_SECTION, $section[$i][0])
	next
	return true
endfunc


; Editor-side imports for the Options tab buttons. The picker is shared; the
; typed limits match the tab drops, and the lists refresh inside ImportIniFile().
func OptionsImportHotKeys()
	return EditorImport($HOTKEY)
endfunc


func OptionsImportTriggers()
	return EditorImport($ALL_TRIGGERS)
endfunc


; Prompts for files and imports schedules from each into the editor.
; Used by the options import button.
;
func OptionsImportSchedules()
	local $seq_opened = BeginHookSeq()
	local $files = ChooseImportFiles()
	if @error then
		EndHookSeq($seq_opened)
		return false
	endif
	for $i = 1 to $files[0]
		ImportSchedules($files[$i], $GUI_configeditor)
	next
	EndHookSeq($seq_opened)
	return true
endfunc


func OptionsImportSentinels()
	return EditorImport($SENTINEL)
endfunc


; Prompts for files and imports one limit type from each into the editor.
; Used by the trigger and Sentinel import buttons.
;
func EditorImport($limit)
	local $seq_opened = BeginHookSeq()
	local $files = ChooseImportFiles()
	if @error then
		EndHookSeq($seq_opened)
		return false
	endif
	for $i = 1 to $files[0]
		ImportIniFile($files[$i], false, $limit, $GUI_configeditor)
	next
	EndHookSeq($seq_opened)
	return true
endfunc


; Multi-select ini picker for imports. Returns the StringSplit file array, or
; "" with @error on cancel. Remembers the folder like the tray importer.
func ChooseImportFiles()
	local $last_import_dir = KeyBindIniRead($ini_path, $my_name, "last_import_dir", @MyDocumentsDir)
	local $picked = FileOpenDialog("Choose a file to import from..", $last_import_dir, "KeyBind Settings (*.ini)", 7)
	if $picked = "" or @error then return SetError(1, 0, "")
	local $files = StringSplit($picked, "|")
	IniWrite($ini_path, $my_name, "last_import_dir", Getparent($files[1]))
	return $files
endfunc



; Enables a tab Undo control when its type has a retained deletion record.
; Takes the deletion type and control ID; reads shared history and updates
; the control. Returns 0. Used when HotKey and trigger rows are refreshed.
func CheckDeletionHistoryStatus($kind, $undo_control)
	GUICtrlSetState($undo_control, LatestDeletion($kind) <> "" ? $GUI_ENABLE : $GUI_DISABLE)
endfunc






;	###  ###             #        ### ####
;	 #    #              #         #   #
;	 #    #     ###    #######     #  #       ###    ###   ###   #### #
;	 #    #    #   #     #         # #       #   #    #     #   #    ##
;	 ######   #     #    #         ####     #     #    #   #    #
;	 #    #   #     #    #         #   #    #######    #   #     #####
;	 #    #   #     #    #         #   #    #           # #           #
;	 #    #    #   #     #    #    #    #    #    #     # #     #     #
;	###  ###    ###       ####    ###   ##    ####       #      ######	##	##
;														 #
;													   ##
func _________________________________HOTKEYS()
endfunc



; Create a list of HotKey sections ($apps_list).
;
func GetAppsList()

	debug("", @ScriptLineNumber, 3)
	debug("GetAppsList()", @ScriptLineNumber, 3)

	UpdateMappings()

	local $raw_apps_list = KeyBindIniReadSectionNames($ini_path)
	debugPrintArray($raw_apps_list, "$raw_apps_list:", @ScriptLineNumber, 3)

	ReDim $apps_list[2]
	ReDim $apps_list_pretty[2]

	$apps_list[0] = 1
	$apps_list[1] = $GLOBALS
	$apps_list_pretty[0] = 1
	$apps_list_pretty[1] = $GLOBALS

	if IsArray($raw_apps_list) then
		for $i = 1 to $raw_apps_list[0]
			if not StringStripWS($raw_apps_list[$i], $STR_STRIPALL) then continueloop

			if $raw_apps_list[$i] = $ALL_APPS then continueloop
			if StringLeft($raw_apps_list[$i], 7) = "backup_" then
				ArrayAdd($ignore_sections, $raw_apps_list[$i], true) ; utterly pointless! haha!
				continueloop
			endif

			if InArray($ignore_sections, $raw_apps_list[$i]) then continueloop
			ArrayAdd($apps_list, $raw_apps_list[$i], true)
			ArrayAdd($apps_list_pretty, Map($raw_apps_list[$i], true), true)
		next
	endif

	if $sort_apps_list = $ON and $apps_list[0] > 2 then
		local $paired[$apps_list[0]-1][2]
		for $i = 2 to $apps_list[0]
			$paired[$i-2][0] = $apps_list[$i]
			$paired[$i-2][1] = $apps_list_pretty[$i]
		next
		_ArraySort($paired, 0, 0, UBound($paired)-1, 1)
		for $i = 2 to $apps_list[0]
			$apps_list[$i] = $paired[$i-2][0]
			$apps_list_pretty[$i] = $paired[$i-2][1]
		next
	endif

	ArrayAdd($apps_list, $ALL_APPS, true)
	ArrayAdd($apps_list_pretty, $ALL_APPS_PRETTY, true)

	debugPrintArray($apps_list, "$apps_list:", @ScriptLineNumber, 2)
	debugPrintArray($ignore_sections, "$ignore_sections:", @ScriptLineNumber, 3)
endfunc



; Fills the HotKeys app combo from the apps list with readable names.
; Used when the HotKeys tab is built and refreshed.
;
func FillAppsCombo()

	debug("", @ScriptLineNumber, 3)
	debug("FillAppsCombo()", @ScriptLineNumber, 3)

	GUICtrlSetData($combo_apps, "")

	for $i = 1 to $apps_list[0]
		GUICtrlSetData($combo_apps, Map($apps_list[$i], true), $GLOBALS)
		GUICtrlSetFont($combo_apps, 8.5, 400, 0, $font_mono, 5)
	next
endfunc



; Flip the apps list sort and remember the choice.
;
func ToggleSortAppsList()

	debug("", @ScriptLineNumber, 3)
	debug("ToggleSortAppsList()", @ScriptLineNumber, 3)

	if $sort_apps_list = $ON then
		$sort_apps_list = $OFF
	else
		$sort_apps_list = $ON
	endif

	IniWriteCheckBoxValue($ini_path, $my_name, "sort_apps_list", $sort_apps_list)

	if $sort_apps_list = $ON then
		GUICtrlSetState($ctxt_sort_apps, $GUI_CHECKED)
	else
		GUICtrlSetState($ctxt_sort_apps, $GUI_UNCHECKED)
	endif

	local $keep_app = Map(GUICtrlRead($combo_apps))
	GetAppsList()
	FillAppsCombo()
	ControlCommand($GUI_configeditor, "", $combo_apps, "SelectString", Map($keep_app, true))
	PopulateHotKeyTasksList()
endfunc



func ClearHotKeyFilter()
	if GUICtrlRead($input_hotkey_filter) = "" then return
	GUICtrlSetData($input_hotkey_filter, "")
	GUICtrlSetState($input_hotkey_filter, $GUI_FOCUS)
endfunc



; Flips the HotKey filter matching mode and rebuilds the list.
; Used by the filter context menu.
;
func ToggleCaseSensitiveHotKeyFilter()

	if $case_sensitive_hotkey_filter = $ON then
		$case_sensitive_hotkey_filter = $OFF
		GUICtrlSetState($ctxt_case_sensitive_hotkey_filter, $GUI_UNCHECKED)
	else
		$case_sensitive_hotkey_filter = $ON
		GUICtrlSetState($ctxt_case_sensitive_hotkey_filter, $GUI_CHECKED)
	endif

	IniWriteCheckBoxValue($ini_path, $my_name, "case_sensitive_hotkey_filter", $case_sensitive_hotkey_filter)
	if GUICtrlRead($input_hotkey_filter) = "" then return
	$current_edit_hotkey = ""
	GUICtrlSetState($butt_save_hotkey, $GUI_DISABLE)
	PopulateHotKeyTasksList()
endfunc



; Keep one blank row pinned to the bottom of a tasks list, somewhere to
; click. Sorting would strand it elsewhere, so strip blanks and re-add
; with auto-sort flipped off for the insert. Pass the list's plain row
; color so the spacer blends in.
;
func RespaceListView($list_view, $row_color="")
	local $count = _GUICtrlListView_GetItemCount($list_view)
	for $i = $count - 1 to 0 step -1
		if StringStripWS(_GUICtrlListView_GetItemText($list_view, $i, 0), $STR_STRIPALL) = "" then _
			_GUICtrlListView_DeleteItem($list_view, $i)
	next
	local $handle = GUICtrlGetHandle($list_view)
	local $style = _WinAPI_GetWindowLong($handle, $GWL_STYLE)
	_WinAPI_SetWindowLong($handle, $GWL_STYLE, BitAND($style, BitNOT(BitOR($LVS_SORTASCENDING, $LVS_SORTDESCENDING))))
	local $spacer = GUICtrlCreateListViewItem("", $list_view)
	if $row_color <> "" then GUICtrlSetBkColor($spacer, $row_color)
	_WinAPI_SetWindowLong($handle, $GWL_STYLE, $style)
endfunc




; Builds the HotKeys list background menu. Used at tab build and whenever
; leaving the All view, which has no menus at all.
;
func BuildHotKeysListMenu()
	GUICtrlCreateMenuitem("Add new HotKey", $menu_hotkeys_list)
	GUICtrlSetOnEvent(-1, "ButtAddNew")
	GUICtrlCreateMenuitem("", $menu_hotkeys_list)
	$menu_undo_hotkeys = GUICtrlCreateMenuitem("Undo deletion", $menu_hotkeys_list)
	GUICtrlSetOnEvent(-1, "UndoTaskDelete")
	GUICtrlSetTip(-1, "Restore the most recently deleted HotKey to its original App.")
	GUICtrlCreateMenuitem("Deletion history", $menu_hotkeys_list)
	GUICtrlSetOnEvent(-1, "ShowDeletionHistory")
	return true
endfunc


; Drops the HotKeys list background menu for the read-only All view and
; rebuilds it on leaving. Used on every HotKeys list rebuild, before the
; undo item state is refreshed.
;
func SetHotKeysListMenu()
	if $current_hotkey_app = $ALL_APPS then
		if $menu_hotkeys_list then GUICtrlDelete($menu_hotkeys_list)
		$menu_hotkeys_list = 0
		$menu_undo_hotkeys = 0
	elseif not $menu_hotkeys_list then
		$menu_hotkeys_list = GUICtrlCreateContextMenu($list_views[0])
		BuildHotKeysListMenu()
	endif
	return true
endfunc


; Arms the delayed HotKeys list rebuild after an app combo change, so a
; wheel spin through apps settles before the list rebuilds once. Used by
; the apps combo change handler.
;
func ArmAppsPopulate()
	$apps_populate_timer = TimerInit()
	AdLibRegister("DelayedAppsPopulate", $APPS_POPULATE_SETTLE_MS)
	return true
endfunc


; Rebuilds the HotKeys list once the app combo settles. Unregisters
; itself; bails while the wheel still turns or the editor is gone.
;
func DelayedAppsPopulate()
	if $apps_populate_timer = 0 or TimerDiff($apps_populate_timer) < $APPS_POPULATE_SETTLE_MS then return false
	AdLibUnRegister("DelayedAppsPopulate")
	$apps_populate_timer = 0
	if not $configeditor_open then return false
	PopulateHotKeyTasksList()
	return true
endfunc


; Fills the HotKeys list from the selected app's ini section with colors.
; Used whenever the app, filter or sort changes.
;
func PopulateHotKeyTasksList()
	GUISwitch($GUI_configeditor)

	debug("", @ScriptLineNumber, 3)
	debug("PopulateHotKeyTasksList()", @ScriptLineNumber, 3)

	$current_hotkey_app = Map(GUICtrlRead($combo_apps))
	debug("$current_hotkey_app: =>" & $current_hotkey_app & "<=", @ScriptLineNumber, 2)

	AdLibUnRegister("DelayedAppsPopulate")
	$apps_populate_timer = 0
	if not $silent_app_switch then IniWrite($ini_path, $my_name, "current_hotkey_app", $current_hotkey_app)
	UpdateExportAppMenu()
	SetHotKeysListMenu()

	$updating_hotkey_list = true
	$hotkey_list[0] = 0
	redim $hotkey_dup_items[1]
	$hotkey_dup_items[0] = 0
	$hotkey_owner_section = ""
	$hotkey_comments = LoadCommentsInfo($current_hotkey_app)
	ClearHotKeyHoverTipNow()
	GUICtrlSetState($list_views[0], $GUI_HIDE)
	for $item_control in MapKeys($hotkey_row_menus)
		GUICtrlDelete($hotkey_row_menus[$item_control])
		MapRemove($hotkey_row_menus, $item_control)
	next
	_GUICtrlListView_DeleteAllItems($list_views[0])
	local $filter = GUICtrlRead($input_hotkey_filter)

	if $current_hotkey_app = $ALL_APPS then
		PopulateHotKeySectionRows($GLOBALS, $filter, true)
		local $rest[1] = [0]
		for $i = 2 to $apps_list[0]
			if $apps_list[$i] = $ALL_APPS then continueloop
			local $sort_key = StringLower($apps_list_pretty[$i])
			local $j = $rest[0]
			while $j >= 1 and StringLower($apps_list_pretty[$rest[$j]]) > $sort_key
				$j -= 1
			wend
			ReDim $rest[$rest[0]+2]
			for $k = $rest[0] to $j+1 step -1
				$rest[$k+1] = $rest[$k]
			next
			$rest[$j+1] = $i
			$rest[0] += 1
		next
		for $j = 1 to $rest[0]
			PopulateHotKeySectionRows($apps_list[$rest[$j]], $filter, true)
		next
	else
		for $i = 1 to $apps_list[0]
			if $apps_list[$i] = $current_hotkey_app then
				PopulateHotKeySectionRows($apps_list[$i], $filter, false)
				exitloop
			endif
		next
	endif

	; Re-apply the user's chosen column ordering, if any. The stored sense is
	; the *next* direction, so flip-sort (without toggle)-flip to keep it exact.
	SortHotKeyTasksList()

	CheckDeletionHistoryStatus($DELETION_HISTORY_HOTKEY, $menu_undo_hotkeys)

	$hotkey_list[0] = _GUICtrlListView_GetItemCount($list_views[0])
	RespaceListView($list_views[0], $hotkey_color)
	SetColumnWidths($list_views[0])
	GUICtrlSetState($list_views[0], $GUI_SHOW)
	SetHotKeysEditState()
	$updating_hotkey_list = false
endfunc


; Updates, appends or removes one saved HotKey's Config Editor row.
; Takes its raw scope and old/new keys; empty keys mean add/remove. Reads the
; selected app, filter and saved section through PopulateHotKeySectionRows().
; Reuses the existing row control and replaces its menu; other rows and their
; selections remain intact. All view also matches the owner app. Updates the
; row count, duplicate colors, sort and Undo state. Returns the row control
; ID, or zero if the binding is deleted, filtered out or in another app.
func UpdateHotKeyRow($scope, $old_key, $new_key)
	local $shown_app = Map(GUICtrlRead($combo_apps))
	if $shown_app <> $scope and $shown_app <> $ALL_APPS then return 0
	GUISwitch($GUI_configeditor)
	local $owner = Map($scope, true), $item_control = 0
	if $owner = "" then $owner = $scope
	if $old_key <> "" then
		local $display_key = HotKeyToUserString($old_key, false, false)
		for $row = 0 to _GUICtrlListView_GetItemCount($list_views[0])-1
			if _GUICtrlListView_GetItemText($list_views[0], $row, $HOTKEY_APP_COLUMN) <> $owner then continueloop
			if _GUICtrlListView_GetItemText($list_views[0], $row, $HOTKEY_TRIGGER_COLUMN) <> $display_key then continueloop
			$item_control = _GUICtrlListView_GetItemParam($list_views[0], $row)
			exitloop
		next
	endif
	$updating_hotkey_list = true
	local $duplicate = InArray($hotkey_dup_items, $item_control)
	if $duplicate then ArrayDelete($hotkey_dup_items, $duplicate)
	local $updated_item = 0
	if $new_key <> "" then $updated_item = PopulateHotKeySectionRows($scope, GUICtrlRead($input_hotkey_filter), $shown_app = $ALL_APPS, $new_key, $item_control)
	if not $updated_item and $item_control then
		if MapExists($hotkey_row_menus, $item_control) then
			GUICtrlDelete($hotkey_row_menus[$item_control])
			MapRemove($hotkey_row_menus, $item_control)
		endif
		GUICtrlDelete($item_control)
	endif
	$hotkey_list[0] = _GUICtrlListView_GetItemCount($list_views[0])
	if $shown_app = $ALL_APPS then
		$hotkey_owner_section = ""
	else
		$hotkey_comments = LoadCommentsInfo($scope)
	endif
	SortHotKeyTasksList()
	CheckDeletionHistoryStatus($DELETION_HISTORY_HOTKEY, $menu_undo_hotkeys)
	SetColumnWidths($list_views[0])
	$updating_hotkey_list = false
	return $updated_item
endfunc


; Restores the selected HotKeys sort direction without toggling it.
; Reads the list control, sort column and next-direction array. Sorts existing
; rows when a column is selected; returns no value and changes no preference.
; Full population and single-row updates share this operation.
func SortHotKeyTasksList()
	if $hotkey_sort_col >= 0 then
		$hotkey_sort_sense[$hotkey_sort_col] = not $hotkey_sort_sense[$hotkey_sort_col]
		_GUICtrlListView_SimpleSort($list_views[0], $hotkey_sort_sense, $hotkey_sort_col, false)
		$hotkey_sort_sense[$hotkey_sort_col] = not $hotkey_sort_sense[$hotkey_sort_col]
	endif
endfunc


; Lists one app section's HotKeys with colors and duplicate marks. Reads
; the section, the list filter and whether row menus stay off for the
; read-only All view. Optional only_key limits rendering to one raw key;
; item_control updates that existing row. Returns the last rendered control
; ID, or zero when no row matches. Used by full and single-row updates.
;
func PopulateHotKeySectionRows($section, $filter, $read_only, $only_key=default, $item_control=0)
	local $my_hotkey_list = KeyBindIniReadSection($ini_path, $section)
	if not IsArray($my_hotkey_list) then return false ; There could be no HotKeys yet (new section)
	local $owner_pretty = Map($section, true)
	if not $owner_pretty then $owner_pretty = $section
	local $seen_triggers[1] = [0], $updated_item = 0
	for $k = 1 to $my_hotkey_list[0][0]
		local $my_trigger = $my_hotkey_list[$k][0]
		if not IsKeyword($only_key) and $my_trigger <> $only_key then continueloop
		if InArray($seen_triggers, $my_trigger) then continueloop
		ArrayAdd($seen_triggers, $my_trigger)
		local $my_task = $my_hotkey_list[$k][1]
		local $my_shadows = GetDuplicateHotKeyTasks($my_hotkey_list, $my_trigger)
		local $my_dup_label = ""
		if $my_shadows[0] > 0 then
			$my_dup_label = $my_shadows[1]
			if StringLen($my_dup_label) > 120 then $my_dup_label = StringLeft($my_dup_label, 117) & "..."
			if $my_shadows[0] > 1 then $my_dup_label &= " (+" & ($my_shadows[0]-1) & " more)"
		endif
		local $my_friendly_hotkey = HotKeyToUserString($my_trigger, false, false)
		if $filter <> "" and not StringInStr($my_friendly_hotkey, $filter, $case_sensitive_hotkey_filter = $ON) and _
			not StringInStr($my_task, $filter, $case_sensitive_hotkey_filter = $ON) then continueloop
		local $row_text = $owner_pretty & Chr(30) & $my_friendly_hotkey & Chr(30) & $my_task
		local $hotkey_item = $item_control
		if $hotkey_item then
			GUICtrlSetData($hotkey_item, $row_text)
		else
			$hotkey_item = GUICtrlCreateListViewItem($row_text, $list_views[0])
			GUICtrlSetOnEvent($hotkey_item, "SelectedHotKeyTask")
		endif
		$updated_item = $hotkey_item
		local $add_file_edit_menu = false
		; A quick test is enough for now.
		if GetExtension($my_task) = "kc" then
			debug("SCRIPT FILE as Task: =>" & $my_task & "<=", @ScriptLineNumber, 6)
			$add_file_edit_menu = true
		endif
		if not $read_only then AddTaskContextMenu($hotkey_item, $my_friendly_hotkey, $HOTKEY, $add_file_edit_menu, $my_trigger, $my_dup_label)
		if $my_dup_label <> "" then
			GUICtrlSetBkColor($hotkey_item, $warning_color)
			$hotkey_dup_items[0] += 1
			redim $hotkey_dup_items[$hotkey_dup_items[0]+1]
			$hotkey_dup_items[$hotkey_dup_items[0]] = $hotkey_item
		else
			SetTriggerRowColor($hotkey_item, $my_trigger, $hotkey_color)
		endif
	next
	return $updated_item
endfunc


; Locks HotKeys editing while the All pseudo-app is shown, leaving the
; list itself browsable, and clears any pending edit. Used after every
; HotKeys list rebuild.
;
func SetHotKeysEditState()
	if $current_hotkey_app = $ALL_APPS then
		$current_edit_hotkey = ""
		GUICtrlSetState($butt_add_hotkey, $GUI_DISABLE)
		GUICtrlSetState($butt_save_hotkey, $GUI_DISABLE)
		GUICtrlSetState($ctxt_edit_app, $GUI_DISABLE)
		GUICtrlSetState($ctxt_edit_friendly, $GUI_DISABLE)
		GUICtrlSetState($ctxt_duplicate_app, $GUI_DISABLE)
		GUICtrlSetState($ctxt_delete_app, $GUI_DISABLE)
	else
		GUICtrlSetState($butt_add_hotkey, $GUI_ENABLE)
		GUICtrlSetState($ctxt_edit_app, $GUI_ENABLE)
		GUICtrlSetState($ctxt_edit_friendly, $GUI_ENABLE)
		GUICtrlSetState($ctxt_duplicate_app, $GUI_ENABLE)
		if $current_hotkey_app = $GLOBALS then
			GUICtrlSetState($ctxt_delete_app, $GUI_DISABLE)
		else
			GUICtrlSetState($ctxt_delete_app, $GUI_ENABLE)
		endif
	endif
	return true
endfunc



; Sort the HotKeys or Window Triggers list when a column header is clicked
; or at startup (previous sort order sent in call). $sort_max caps the
; stored number, defaulting to the sense array's own range. Returns true
; when a saved sort applied, false when nothing valid was stored.
;
func LoadListSortPreference($ini_key, ByRef $sort_sense, ByRef $sort_col, $sort_max = -1)
	if $sort_max < 0 then $sort_max = (UBound($sort_sense)*$LIST_SORT_DIRECTION_COUNT)-1
	local $sort_preference = Int(KeyBindIniRead($ini_path, $my_name, $ini_key, $LIST_SORT_NONE))
	if $sort_preference < 0 or $sort_preference > $sort_max then return false

	$sort_col = Int($sort_preference/$LIST_SORT_DIRECTION_COUNT)
	$sort_sense[$sort_col] = not Mod($sort_preference, $LIST_SORT_DIRECTION_COUNT)
	return true
endfunc



; Loads the trigger list sort with fallback to the legacy window-trigger key.
; Used when the editor opens.
;
func LoadEventTriggerSortPreference()
	if KeyBindIniRead($ini_path, $my_name, $EVENTTRIGGER_LIST_SORT_PREF, "") <> "" then
		LoadListSortPreference($EVENTTRIGGER_LIST_SORT_PREF, $wintrigger_sort_sense, $wintrigger_sort_col)
		return
	endif

	local $previous_sort = Int(KeyBindIniRead($ini_path, $my_name, "wintrigger_list_sort", $LIST_SORT_NONE))
	if $previous_sort < 0 or $previous_sort > $LIST_SORT_MAX then return
	$wintrigger_sort_col = Int($previous_sort/$LIST_SORT_DIRECTION_COUNT)+1
	$wintrigger_sort_sense[$wintrigger_sort_col] = not Mod($previous_sort, $LIST_SORT_DIRECTION_COUNT)
endfunc



; Saves a list column sort as one ini number.
; Used when a trigger list header is clicked.
;
func SaveListSortPreference($ini_key, $sort_col, $sort_sense)
	local $sort_descending = Int(not $sort_sense[$sort_col])
	IniWrite($ini_path, $my_name, $ini_key, ($sort_col*$LIST_SORT_DIRECTION_COUNT)+$sort_descending)
endfunc



; Handles hover tips and column sorting for the editor lists.
; Used as the editor list notify callback.
;
func ConfigNotify($window_handle, $message_id, $control_id, $message_data)

	#forceref $window_handle, $message_id, $control_id

	local $notify_header = DllStructCreate($tagNMHDR, $message_data)
	local $notify_code = DllStructGetData($notify_header, "Code")
	if $notify_code = $LVN_HOTTRACK then return HotKeyHoverTip($message_data)
	if $notify_code <> $LVN_COLUMNCLICK then return $GUI_RUNDEFMSG

	local $notify_data = DllStructCreate($tagNMLISTVIEW, $message_data)
	local $column = DllStructGetData($notify_data, "SubItem")
	local $list_view_handle = HWnd(DllStructGetData($notify_header, "hWndFrom"))
	local $column_count = $LIST_SORT_COLUMN_COUNT
	if $list_view_handle = GUICtrlGetHandle($list_views[1]) then $column_count = $EVENTTRIGGER_LIST_SORT_COLUMN_COUNT
	if $column < 0 or $column >= $column_count then return $GUI_RUNDEFMSG

	switch $list_view_handle
		case GUICtrlGetHandle($list_views[0])
			$hotkey_sort_col = $column
			_GUICtrlListView_SimpleSort($list_views[0], $hotkey_sort_sense, $column)
			SaveListSortPreference($HOTKEY_LIST_SORT_PREF, $column, $hotkey_sort_sense)
			RespaceListView($list_views[0], $hotkey_color)

		case GUICtrlGetHandle($list_views[1])
			$wintrigger_sort_col = $column
			_GUICtrlListView_SimpleSort($list_views[1], $wintrigger_sort_sense, $column)
			SaveListSortPreference($EVENTTRIGGER_LIST_SORT_PREF, $column, $wintrigger_sort_sense)
			RefreshWindowTriggerRowColors()
			RespaceListView($list_views[1])
	endswitch

	return $GUI_RUNDEFMSG
endfunc




; Resolve one HotKeys tab row to its ini comment, or "" when it has none.
; Takes the display row index. Returns the comment text with line breaks kept.
;
func HotKeyRowComment($row)
	if $row < 0 then return ""
	local $cell = _GUICtrlListView_GetItem($list_views[0], $row, $HOTKEY_TRIGGER_COLUMN)
	if not IsArray($cell) then return ""
	if $current_hotkey_app = $ALL_APPS then
		local $cell_app = _GUICtrlListView_GetItem($list_views[0], $row, $HOTKEY_APP_COLUMN)
		if not IsArray($cell_app) or $cell_app[3] = "" then return ""
		local $owner_raw = Map($cell_app[3])
		if $owner_raw = "" then return ""
		if $owner_raw <> $hotkey_owner_section then
			$hotkey_owner_section = $owner_raw
			$hotkey_owner_comments = LoadCommentsInfo($owner_raw)
		endif
		local $owner_key = StripDisabledMarker(ResolveHotKeyKey($owner_raw, $cell[3]))
		if $owner_key = "" then return ""
		if not MapExists($hotkey_owner_comments, $owner_key) then return ""
		return $hotkey_owner_comments[$owner_key]
	endif
	local $raw = StripDisabledMarker(ResolveHotKeyKey($current_hotkey_app, $cell[3]))
	if $raw = "" then return ""
	if not MapExists($hotkey_comments, $raw) then return ""
	return $hotkey_comments[$raw]
endfunc



; Reports if a HotKeys list row carries the shadowed-repeat warning color.
; Reads the row's item control and the duplicate list built with the rows,
; so hovering costs two in-memory lookups and never re-reads the ini file.
; Full population resets that list and single-row updates keep it current;
; item controls survive column sorting. Used by the hover tip only; the
; row color in RefreshHotKeyRowColors() reads the same list.
;
func HotKeyRowIsDuplicate($row)
	if $row < 0 then return false
	local $item_control = _GUICtrlListView_GetItemParam($list_views[0], $row)
	if not $item_control then return false
	return InArray($hotkey_dup_items, $item_control) <> 0
endfunc




; Show the hovered HotKeys tab row's ini comment beside the pointer, or clear
; the tip when the row has none. The tip also clears itself after a pause with
; no further track messages, and at once when the hover leaves the list.
;
func HotKeyHoverTip($message_data)
	local $notify_header = DllStructCreate($tagNMHDR, $message_data)
	if HWnd(DllStructGetData($notify_header, "hWndFrom")) <> GUICtrlGetHandle($list_views[0]) then return $GUI_RUNDEFMSG
	local $notify_data = DllStructCreate($tagNMLISTVIEW, $message_data)
	local $hover_row = DllStructGetData($notify_data, "Item")
	if $current_hotkey_app = $ALL_APPS then
		local $cell_app = _GUICtrlListView_GetItem($list_views[0], $hover_row, $HOTKEY_APP_COLUMN)
		if not IsArray($cell_app) or $cell_app[3] = "" then
			ClearHotKeyHoverTipNow()
			return $GUI_RUNDEFMSG
		endif
		local $owner_raw = Map($cell_app[3])
		if $owner_raw = "" then
			ClearHotKeyHoverTipNow()
			return $GUI_RUNDEFMSG
		endif
		if $owner_raw <> $hotkey_owner_section then
			$hotkey_owner_section = $owner_raw
			$hotkey_owner_comments = LoadCommentsInfo($owner_raw)
		endif
		local $owner_text = $cell_app[3]
		local $owner_comment = HotKeyRowComment($hover_row)
		if HotKeyRowIsDuplicate($hover_row) then
			if $owner_comment <> "" then $owner_comment &= $MSG_LF
			$owner_comment &= "** Duplicate HotKey Found! **"
		endif
		if $owner_comment <> "" then $owner_text &= $MSG_LF & $owner_comment
		local $owner_mouse = MouseGetPos()
		ToolTip($owner_text, $owner_mouse[0] + 16, $owner_mouse[1] + 16)
		$hotkey_tip_showing = true
		AdLibUnRegister("HotKeyClearHoverTip")
		AdLibRegister("HotKeyClearHoverTip", $HOVER_TIP_MS)
		return $GUI_RUNDEFMSG
	endif
	local $comment = HotKeyRowComment($hover_row)
	if HotKeyRowIsDuplicate($hover_row) then
		if $comment <> "" then $comment &= $MSG_LF
		$comment &= "** Duplicate HotKey Found! **"
	endif
	if $comment = "" then
		ClearHotKeyHoverTipNow()
		return $GUI_RUNDEFMSG
	endif
	local $mouse = MouseGetPos()
	ToolTip($comment, $mouse[0] + 16, $mouse[1] + 16)
	$hotkey_tip_showing = true
	AdLibUnRegister("HotKeyClearHoverTip")
	AdLibRegister("HotKeyClearHoverTip", $HOVER_TIP_MS)
	return $GUI_RUNDEFMSG
endfunc




; Clear the HotKeys hover tip. Runs through AdLib some time after the last
; track message, and unregisters itself once done.
;
func HotKeyClearHoverTip()
	ToolTip("")
	AdLibUnRegister("HotKeyClearHoverTip")
	$hotkey_tip_showing = false
endfunc



; Clears any visible HotKeys hover tip at once.
; Runs when the hover leaves the list, the tab changes or the editor closes.
;
func ClearHotKeyHoverTipNow()
	ToolTip("")
	AdLibUnRegister("HotKeyClearHoverTip")
	$hotkey_tip_showing = false
endfunc



; Hides the HotKeys hover tip the moment the pointer leaves the list or the tab.
; Runs from the main loop, only while a tip is showing.
;
func PollHotKeyHoverLeave()
	if not $hotkey_tip_showing then return
	if $current_tab <> $HOTKEYS_TAB then
		ClearHotKeyHoverTipNow()
		return
	endif
	local $info = GUIGetCursorInfo($GUI_configeditor)
	if not IsArray($info) or $info[4] <> $list_views[0] then ClearHotKeyHoverTipNow()
endfunc




; Highlights a silver label while the mouse is over that control.
; Takes its parent, control ID, caller-owned hover flag, enabled state and
; hover color, defaulting to COLOR_LINK_HOVER. Reads GUIGetCursorInfo for the
; requested parent. Updates the flag and label color only on a transition;
; disabled polling restores silver. Returns the resulting hover flag. Writes
; no preferences or geometry. Both history chevrons and version info use it.
func PollLabelHover($parent, $control, byref $hovered, $enabled=true, $hover_color=$COLOR_LINK_HOVER)
	local $over = false
	if $enabled and $control then
		local $info = GUIGetCursorInfo($parent)
		if IsArray($info) and $info[4] = $control then $over = true
	endif
	if $over <> $hovered then
		$hovered = $over
		if $control then GUICtrlSetColor($control, $hovered ? $hover_color : $COLOR_SILVER)
	endif
	return $hovered
endfunc


; Highlights Options version info and retains its hand cursor while hovered.
; Reads GUI_configeditor, label_version, current_tab and version_hover. Uses
; PollLabelHover for blue/silver transitions; updates the cursor on the same
; transitions. True disables hovering for editor cleanup. Returns no value
; and writes no preferences. The Config Editor loop and its cleanup call it.
func PollVersionHover($shutdown=false, $hover_color=$COLOR_LINK_HOVER)
	local $previous = $version_hover
	PollLabelHover($GUI_configeditor, $label_version, $version_hover, not $shutdown and $current_tab = $OPTIONS_TAB, $hover_color)
	if $version_hover = $previous then return
	if $version_hover then
		GUISetCursor(0, 1, $GUI_configeditor)
	else
		GUISetCursor()
	endif
endfunc



; Show the friendly app name in the apps combo export menu, so the user
; always sees which app will be exported. Falls back to raw when unmapped.
func UpdateExportAppMenu()
	if not $ctxt_export_app then return false
	local $friendly = Map($current_hotkey_app, true)
	if not $friendly then $friendly = $current_hotkey_app
	GUICtrlSetData($ctxt_export_app, "Export HotKeys for " & $friendly)
	return true
endfunc



; Applies the newly picked HotKeys app and saves it as current.
; Used when the app combo changes.
;
func SelectedComboApps()
	debug("", @ScriptLineNumber, 3)
	debug("SelectedComboApps()" , @ScriptLineNumber, 3)

	$current_hotkey_app = Map(GUICtrlRead($combo_apps))
	debug("$current_hotkey_app: =>" & $current_hotkey_app & "<=", @ScriptLineNumber, 2)

	if not $silent_app_switch then
		SaveComboSelection($previous_combo_apps, GUICtrlRead($combo_apps))
		IniWrite($ini_path, $my_name, "current_hotkey_app", $current_hotkey_app)
	endif
	UpdateExportAppMenu()

	if $current_hotkey_app = $GLOBALS or $current_hotkey_app = $ALL_APPS then
		GUICtrlSetState($ctxt_delete_app, $GUI_DISABLE)
	else
		GUICtrlSetState($ctxt_delete_app, $GUI_ENABLE)
	endif
endfunc



; Finds the configured app section matching the window active before the
; editor opened. Returns the raw section name, or "" when nothing matches.
; Runs before the editor window exists, while that window is still active.
;
func FindPrevActiveApp()
	for $i = 1 to $apps_list[0]
		if $apps_list[$i] = $GLOBALS or $apps_list[$i] = $ALL_APPS then continueloop
		if ShowHotKeyScopeIsActive($apps_list[$i]) then return $apps_list[$i]
	next
	return ""
endfunc



; Shows one HotKeys app section in the editor. Takes the raw section name.
; Selects it in the apps combo and rebuilds the list. The combo echoes the
; change back through its notification, which is ignored as already done.
;
func SelectHotKeyAppSection($app)
	$silent_app_switch = true
	$selecting_app_section = true
	ControlCommand($GUI_configeditor, "", $combo_apps, "SelectString", Map($app, true))
	if $selecting_app_section then
		$selecting_app_section = false
		SelectedComboApps()
		PopulateHotKeyTasksList()
	endif
	$silent_app_switch = false
endfunc



; Jumps the HotKeys list to the app active before the editor opened, toggling
; back to the previously shown app on the next click. Used by the Configured
; Apps label. Does nothing when the previous app has no configured section.
;
func TogglePrevActiveApp()
	if $prev_active_app = "" or not InArray($apps_list, $prev_active_app) then return false
	if $current_hotkey_app = $prev_active_app then
		if $toggle_back_app = "" or not InArray($apps_list, $toggle_back_app) then return false
		SelectHotKeyAppSection($toggle_back_app)
	else
		$toggle_back_app = $current_hotkey_app
		SelectHotKeyAppSection($prev_active_app)
	endif
	return true
endfunc



; Put the currently selected task into the task input for editing.
; Make a note of task in its saved state for later comparisson, as well as the
; currently selected HotKey (for enabling / disabling save button).
;
func SelectedHotKeyTask()
	debug("", @ScriptLineNumber, 3)
	debug("SelectedHotKeyTask()", @ScriptLineNumber, 3)
	if $updating_hotkey_list then return false

	local $got_hotkey = false
	$current_hotkey_app = Map(GUICtrlRead($combo_apps))
	debug("$current_hotkey_app: =>" & $current_hotkey_app & "<=", @ScriptLineNumber, 2)
	$current_task_saved = ""
	if $hotkey_list[0] = 0 or _GUICtrlListView_GetItemCount($list_views[0]) = 0 then return false

	for $i = 0 to ($hotkey_list[0]-1)
		if _GUICtrlListView_GetItemSelected($list_views[0], $i) then
			local $my_task_data = _GUICtrlListView_GetItem($list_views[0], $i, $HOTKEY_TASK_COLUMN)
			$current_task_saved = $my_task_data[3]
			debug("$current_task_saved: =>" & $current_task_saved & "<=", @ScriptLineNumber, 5)
			local $my_hotkey = _GUICtrlListView_GetItem($list_views[0], $i, $HOTKEY_TRIGGER_COLUMN)
			$current_edit_hotkey = ResolveHotKeyKey($current_hotkey_app, $my_hotkey[3])
			debug("$current_edit_hotkey: =>" & $current_edit_hotkey & "<=", @ScriptLineNumber, 5)
		if $current_task_saved then GUICtrlSetData($input_task, $current_task_saved)
		$current_task_input = $current_task_saved
		GUICtrlSetState($butt_save_hotkey, $GUI_DISABLE)
		; A HotKey with no saved task yet still takes the shown text: selecting
		; it arms Save when the input is not empty, or a clone keeps no button.
		if not $current_task_saved and $current_edit_hotkey and GUICtrlRead($input_task) <> "" then GUICtrlSetState($butt_save_hotkey, $GUI_ENABLE)
			$got_hotkey = true
			exitloop
		endif
	next

	; Theoretically, this will never go into a perpetual loop!
	if not $got_hotkey then
		_GUICtrlListView_SetItemSelected($list_views[0], 0, true, true)
		SelectedHotKeyTask()
	endif

	ControlFocus($GUI_configeditor, "", $input_task)
endfunc



; Clicked the button to add a new HotKey/Window Trigger.
;
func ButtAddNew()
	if $current_tab = 0 and $current_hotkey_app = $ALL_APPS then return false
	switch $current_tab
		case 0
			AddEditHotKey("", "")

		case 1
			MasterAddNewApp($WINTRIGGERS_SECTION)
	endswitch
endfunc



; Clicked the button to add some HotKeys to their Task Command.
;
func ButtChooseAddSendKeys()
	AddEditHotKey("", $current_task_input, true, false)
endfunc



; User adds a new HotKey to an app.
;
; Or supply an initial HotKey string to edit an existing HotKey activator.
; Supply the second parameter if simply making changes to the Task.
;
; Screen rect of a control (Left, Top, Right, Bottom), for glued ToolTips,
; plucker-style.
;
func ControlScreenPos($control_id)

	local $rect = DllStructCreate("int Left;int Top;int Right;int Bottom")
	local $result = DllCall("user32.dll", "bool", "GetWindowRect", "hwnd", GUICtrlGetHandle($control_id), _
			"ptr", DllStructGetPtr($rect))
	if @error or not IsArray($result) then return false

	local $pos[4]
	$pos[0] = DllStructGetData($rect, "Left")
	$pos[1] = DllStructGetData($rect, "Top")
	$pos[2] = DllStructGetData($rect, "Right")
	$pos[3] = DllStructGetData($rect, "Bottom")
	return $pos
endfunc



; Pop-up a HotKey conflict, plucker-style. $shown tracks the displayed text.
;
; Fresh screen position for the conflict pop-up, over the prompt label.
func ConflictTipPos($label_prompt)
	local $label_rect = ControlScreenPos($label_prompt)
	if not IsArray($label_rect) then return false
	local $tip_xy[2] = [$label_rect[0]-6, $label_rect[1]-6]
	return $tip_xy
endfunc


; Shows a conflict tooltip once per unique conflict text.
; Used while picking HotKeys that clash.
;
func ShowHotKeyConflict($conflict, $tip_pos, byref $shown)

	if not IsArray($conflict) then return false

	local $conflict_app = Map($conflict[0], true)
	if not $conflict_app then $conflict_app = $conflict[0]

	local $conflict_task = $conflict[1]
	if not $conflict_task then $conflict_task = "(no task assigned)"
	if StringLen($conflict_task) > 120 then $conflict_task = StringLeft($conflict_task, 117) & "..."

	local $conflict_text = "Conflicts with " & $conflict_app & ": " & $conflict_task
	if $conflict_text = $shown then return true
	$shown = $conflict_text

	if IsArray($tip_pos) then
		ToolTip($conflict_text, $tip_pos[0], $tip_pos[1], "HotKey Conflict")
	else
		ToolTip($conflict_text, default, default, "HotKey Conflict")
	endif

	return true
endfunc



; User adds a new HotKey, or edits an existing HotKey activator.
; Supply a custom title to label the dialog for its calling context,
; or blank for the automatic Add / Edit title. Supply $command_input
; when building key sequences for a task input rather than a HotKey.
; Supply $is_suggestion when the initial string is a suggestion, not an
; entry being edited: it shows for editing but excuses nothing, so any
; clash it brings is reported immediately.
;
func AddEditHotKey($custom_title, $initial_hotkey_string, $command_input=false, $error_check=true, $return_only=false, $parent_window=0, $hotkey_scope="", $is_suggestion=false)

	debug("", @ScriptLineNumber, 3)
	debug("AddEditHotKey()", @ScriptLineNumber, 3)

	local $dialog_parent = $GUI_configeditor
	if $parent_window then $dialog_parent = $parent_window
	local $dialog_scope = $current_hotkey_app
	if $hotkey_scope then $dialog_scope = $hotkey_scope
	local $configeditor_parent = $dialog_parent = $GUI_configeditor
	if $configeditor_parent and not $hotkey_scope then $dialog_scope = Map(GUICtrlRead($combo_apps))

	; Disabled HotKeys carry a "~" marker the user never needs to see.
	; Show the bare HotKey greyed instead; the marker goes back on when saving.
	local $hotkey_disabled = (not $command_input) and TriggerDisabled($initial_hotkey_string)
	local $original_hotkey_string = $initial_hotkey_string
	; A suggestion excuses nothing; an entry being edited excuses itself.
	local $ignore_hotkey_string = $original_hotkey_string
	if $is_suggestion then $ignore_hotkey_string = ""
	if $hotkey_disabled then $initial_hotkey_string = StripDisabledMarker($initial_hotkey_string)

	if $configeditor_parent then
		PrefsFileDialogOpen()
	elseif $dialog_parent then
		GUISetState(@SW_DISABLE, $dialog_parent)
	endif

	local $new_hotkey = false
	local $do_replace = true

	local $pre = "Add a "
	local $title = "HotKey:"
	if $initial_hotkey_string then $pre = "Edit Your "
	$title = $pre & "HotKey:"
	if $command_input then $title = "Add some HotKeys to your Task:"
	if $custom_title <> "" then $title = $custom_title
	if $hotkey_disabled then $title &= "    [DISABLED]"
	local $prompt = "Select the modifier and activator keys to use:"

	local $event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $coord_mode = AutoItSetOption("GUICoordMode", 0)

	local $hotkey_spot = DialogRecallPos($title, $ini_path, $my_name)
	local $hotkey_input_x = $hotkey_spot[0]
	local $hotkey_input_y = $hotkey_spot[1]

	local $hotkey_input_height = $HOTKEY_INPUT_MIN_CLIENT_HEIGHT
	local $hotkey_input_width = KeyBindIniRead($ini_path, $my_name, "hotkey_input_width", $HOTKEY_INPUT_MIN_CLIENT_WIDTH)
	if $hotkey_input_width < $HOTKEY_INPUT_MIN_CLIENT_WIDTH then $hotkey_input_width = $HOTKEY_INPUT_MIN_CLIENT_WIDTH

	local $style = BitOr($WS_MINIMIZEBOX, $WS_CAPTION, $WS_POPUP, $WS_SYSMENU, $WS_SIZEBOX)
	local $read_only_combo_styles = BitOr($WS_TABSTOP, $CBS_DROPDOWNLIST, $CBS_AUTOHSCROLL, $WS_VSCROLL)

	; Make the dialog.
	local $GUI_add_hotkey = GUICreate($title, $hotkey_input_width, $hotkey_input_height, _
				$hotkey_input_x, $hotkey_input_y, $style, $WS_EX_TOPMOST, $dialog_parent)
	local $dialog_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $input_face = ReadFontPrefs("inputbox_font", $INPUTBOX_FONT_DEFAULT)
	GUISetFont($dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0], $GUI_add_hotkey)
	local $button_height = Int(24*$dialog_face[1]/8.5)
	if $button_height < 24 then $button_height = 24
	local $key_input_h = Int(23*$input_face[1]/10)
	if $key_input_h < 23 then $key_input_h = 23
	if $key_input_h > $button_height then $button_height = $key_input_h

	local $buttonstyle = BitOr($BS_CENTER, $BS_FLAT, $BS_VCENTER, $BS_NOTIFY, $WS_TABSTOP)
	local $chkboxstyle = BitOr($WS_TABSTOP, $BS_AUTOCHECKBOX, $BS_PUSHLIKE, $BS_RIGHTBUTTON)

	local const $PROMPT_LEFT = 10, $PROMPT_RIGHT = 4, $PROMPT_TOP = 10
	local $prompt_width = $hotkey_input_width-$PROMPT_LEFT-$PROMPT_RIGHT
	GUISetCoord($PROMPT_LEFT, $PROMPT_TOP)
	local $label_prompt = GUICtrlCreateLabel($prompt, 0, 0, $prompt_width)
	GUICtrlSetTip(-1, $prompt)

	local $prompt_height = FitLabelHeight($label_prompt, $prompt, $prompt_width, 18)
	GUICtrlSetPos($label_prompt, $PROMPT_LEFT, $PROMPT_TOP, $prompt_width, $prompt_height)
	local $required_height = 10+$prompt_height+10+$key_input_h+8+$button_height+8
	if $required_height > $hotkey_input_height then $hotkey_input_height = $required_height
	SnapWindowToMin($GUI_add_hotkey, $HOTKEY_INPUT_MIN_CLIENT_WIDTH, $hotkey_input_height)
	local $hotkey_window = WinGetPos($GUI_add_hotkey)
	local $hotkey_client = WinGetClientSize($GUI_add_hotkey)
	if IsArray($hotkey_window) and IsArray($hotkey_client) then
		RegisterMinMax($GUI_add_hotkey, $HOTKEY_INPUT_MIN_CLIENT_WIDTH+$hotkey_window[2]-$hotkey_client[0], $hotkey_input_height+$hotkey_window[3]-$hotkey_client[1])
	endif
	local $button_y = $hotkey_input_height-8-$button_height
	GUISetCoord(6, $button_y-8-$key_input_h)
	local $butt_width = 60
	$butt_mod_ctrl = GUICtrlCreateCheckBox("Ctrl", 0, 0, $butt_width, 23, $chkboxstyle)
	GUICtrlSetFont (-1, 10 , 400, "", $font_mono, 5)
	GUICtrlSetTip(-1, "Include the Ctrl modifier in the key combination.")

	$butt_mod_alt = GUICtrlCreateCheckBox("Alt", $butt_width+5, 0, $butt_width, 23, $chkboxstyle)
	GUICtrlSetFont (-1, 10 , 400, "", $font_mono, 5)
	GUICtrlSetTip(-1, "Include the Alt modifier in the key combination.")

	$butt_mod_shift = GUICtrlCreateCheckBox("Shift", $butt_width+5, 0, $butt_width, 23, $chkboxstyle)
	GUICtrlSetFont (-1, 10 , 400, "", $font_mono, 5)
	GUICtrlSetTip(-1, "Include the Shift modifier in the key combination.")

	$butt_mod_win = GUICtrlCreateCheckBox("Win", $butt_width+5, 0, $butt_width, 23, $chkboxstyle)
	GUICtrlSetFont (-1, 10 , 400, "", $font_mono, 5)
	GUICtrlSetTip(-1, "Include the Windows modifier in the key combination.")

	; Keys are pre-sorted (in prefs) - save user time.
	local $insert = ""
	if IsArray($all_keys) and $all_keys[0] then $insert = $all_keys[1]

	local $combo_keys = GUICtrlCreateCombo($insert, $butt_width+5, 1, 158, 23, $read_only_combo_styles)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetTip(-1, "Choose the activator key.")

	if IsArray($all_keys) and $all_keys[0] > 1 then
		for $i = 2 to $all_keys[0]
			GUICtrlSetData(-1, $all_keys[$i])
		next
	endif

	; Pre-select the current activator when editing an existing HotKey, so the
	; combo opens on the key already in use. Bare activators match their
	; braced list entry; anything else keeps the default first key.
	if not $command_input and $initial_hotkey_string <> "" then
		local $current_activator = StringRegExpReplace($initial_hotkey_string, "^[\^!+#]+", "")
		if not SelectComboBoxExact($combo_keys, $current_activator) then SelectComboBoxExact($combo_keys, "{" & $current_activator & "}")
	endif

	local $butt_bind = -1

	if not $command_input then
		$butt_bind = GUICtrlCreateCheckBox("&Bind", 163, 0, 45, 23, $chkboxstyle)
		GUICtrlSetFont(-1, 8.5, 400, "", $font_mono, 5)
		GUICtrlSetTip(-1, "Click to set the HotKey dynamically.")
	endif

	GUISetCoord(5, $button_y)
	local $butt_cancel = GUICtrlCreateButton("Cancel", 0, 0, 60, $button_height, $buttonstyle)
	GUICtrlSetTip(-1, "Close this window and revert to the saved HotKey.")

	GUISetCoord(70, $button_y+Int(($button_height-$key_input_h)/2))
	local $input_styles = BitOr($ES_NOHIDESEL, $ES_AUTOHSCROLL, $ES_CENTER)
	local $input_hotkey = GUICtrlCreateEdit($initial_hotkey_string, 0, 0, $hotkey_input_width-125, $key_input_h, $input_styles)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetState(-1, $GUI_FOCUS)
	GUICtrlSetLimit(-1, 1024)
	GUICtrlSetTip(-1, "Review and edit the HotKey combination being built.")
	if $hotkey_disabled then GUICtrlSetBkColor($input_hotkey, $disabled_color)

	GUISetCoord($hotkey_input_width-50, $button_y)
	local $butt_OK = GUICtrlCreateButton("OK", 0, 0, 45, $button_height, Bitor($buttonstyle, $BS_DEFPUSHBUTTON))
	GUICtrlSetTip(-1, "Save your chosen HotKey.")

	local $cancel_width = FitLabelWidth($butt_cancel, "Cancel", 32767, 16)
	if $cancel_width < 60 then $cancel_width = 60
	local $ok_width = FitLabelWidth($butt_OK, "OK", 32767, 16)
	if $ok_width < 45 then $ok_width = 45
	local $input_left = 10+$cancel_width
	GUICtrlSetPos($butt_cancel, 5, $button_y, $cancel_width, $button_height)
	GUICtrlSetPos($input_hotkey, $input_left, $button_y+Int(($button_height-$key_input_h)/2), $hotkey_input_width-$input_left-$ok_width-10, $key_input_h)
	GUICtrlSetPos($butt_OK, $hotkey_input_width-$ok_width-5, $button_y, $ok_width, $button_height)

	; Resizing.
	GUICtrlSetResizing($label_prompt, BitOr($GUI_DOCKLEFT, $GUI_DOCKRIGHT, $GUI_DOCKTOP, $GUI_DOCKHEIGHT))
	GUICtrlSetResizing($butt_OK, $GUI_DOCKSTATEBAR+$GUI_DOCKWIDTH+$GUI_DOCKRIGHT)
	GUICtrlSetResizing($butt_cancel, $GUI_DOCKSTATEBAR+$GUI_DOCKLEFT+$GUI_DOCKWIDTH)
	GUICtrlSetResizing($input_hotkey, $GUI_DOCKSTATEBAR+$GUI_DOCKLEFT+$GUI_DOCKRIGHT)
	GUICtrlSetResizing($butt_mod_ctrl, $GUI_DOCKSTATEBAR+$GUI_DOCKLEFT+$GUI_DOCKWIDTH)
	GUICtrlSetResizing($butt_mod_alt, $GUI_DOCKSTATEBAR+$GUI_DOCKLEFT+$GUI_DOCKWIDTH)
	GUICtrlSetResizing($butt_mod_shift, $GUI_DOCKSTATEBAR+$GUI_DOCKLEFT+$GUI_DOCKWIDTH)
	GUICtrlSetResizing($butt_mod_win, $GUI_DOCKSTATEBAR+$GUI_DOCKLEFT+$GUI_DOCKWIDTH)
	GUICtrlSetResizing($combo_keys, BitOr($GUI_DOCKSTATEBAR, $GUI_DOCKLEFT, $GUI_DOCKWIDTH))
	if $butt_bind <> -1 then GUICtrlSetResizing($butt_bind, BitOr($GUI_DOCKSTATEBAR, $GUI_DOCKLEFT, $GUI_DOCKWIDTH))

	GUISetState(@SW_SHOW, $GUI_add_hotkey)
	local $restart_hooks = DialogHooksSuspend()
	; WinMove($title, "", default, default, $hotkey_input_width, $hotkey_input_height)

	; Scroll long tasks into view, caret ready to append at the end.
	_GUICtrlEdit_SetSel($input_hotkey, StringLen($initial_hotkey_string), StringLen($initial_hotkey_string))

	; Ensures buttons and input command-line are in sync.
	CheckModifierButtons(GUICtrlRead($input_hotkey))

	local $msg, $current_input_str, $caret_pos, $ret_strlen, $ban_warn
	local $input_is_duplicate = false
	local $input_is_reserved = false
	local $input_has_bad_braces = false
	local $input_has_equals = false
	local $reserved_warning = ""
	local $was_red = false
	local $was_ok_blocked = false
	local $conflict = false
	local $last_conflict_input = ""
	local $conflict_checked = false
	local $shown_conflict = ""
	local $conflict_tip_timer = TimerInit()
	local $last_modifier_input = GUICtrlRead($input_hotkey)
	local $shown_capture_token = ""
	local $capture_previous_input = ""
	local $capture_previous_key_index = $CB_ERR
	local $capture_previous_caret = false

	; Screen position for the conflict pop-up, over the prompt label, plucker-style.
	; About 4px padding all around the top of the client area. Refreshed while
	; showing, so the warning follows the dialog if the user moves it.
	local $conflict_tip_pos = ConflictTipPos($label_prompt)
	local $conflict_anchor = false

	; Idle around, checking for changes to user input.
	;
	while true

		Sleep(10)

		$current_input_str = GUICtrlRead($input_hotkey)
		; $return_only marks the original as a pref so an unchanged input
		; excuses itself; section entries never pass it, so their
		; pre-existing clashes stay visible. Suggestions excuse nothing.
		if not $command_input and not $hotkey_disabled and (not $conflict_checked or $current_input_str <> $last_conflict_input) then
			$conflict = GetHotKeyConflict($current_input_str, $dialog_scope, $ignore_hotkey_string, $return_only)
			$last_conflict_input = $current_input_str
			$conflict_checked = true
		endif
		$input_is_duplicate = IsArray($conflict)
		$reserved_warning = ""
		if not $command_input and not $hotkey_disabled then $reserved_warning = GetWindowsReservedWarning($current_input_str, $ignore_hotkey_string)
		$input_is_reserved = $reserved_warning <> ""
		$input_has_bad_braces = false
		if not $command_input then $input_has_bad_braces = not HasBalancedActivatorBraces($current_input_str)
		$input_has_equals = false
		if not $command_input then $input_has_equals = StringInStr(StripDisabledMarker($current_input_str), "=") <> 0

		if ($input_is_duplicate or $input_is_reserved or $input_has_equals) <> $was_red then
			if $input_is_duplicate or $input_is_reserved or $input_has_equals then
				GUICtrlSetBkColor($input_hotkey, $warning_color)
			elseif $hotkey_disabled then
				GUICtrlSetBkColor($input_hotkey, $disabled_color)
			else
				GUICtrlSetBkColor($input_hotkey, default)
			endif

			$was_red = $input_is_duplicate or $input_is_reserved or $input_has_equals
		endif

		; A moved dialog repaints its warning at the new spot.
		local $dialog_pos = WinGetPos($GUI_add_hotkey)
		if IsArray($dialog_pos) and (not IsArray($conflict_anchor) or _
				$dialog_pos[0] <> $conflict_anchor[0] or $dialog_pos[1] <> $conflict_anchor[1]) then
			$conflict_anchor = $dialog_pos
			$conflict_tip_pos = ConflictTipPos($label_prompt)
			$shown_conflict = ""
		endif

		; Format errors win over conflicts for the pop-up; nothing flagged can be saved.
		if $input_has_equals then
			local $equals_text = '"=" cannot be used in a HotKey.'
			if $equals_text <> $shown_conflict then
				$shown_conflict = $equals_text
				$conflict_tip_timer = TimerInit()
				if IsArray($conflict_tip_pos) then
					ToolTip($equals_text, $conflict_tip_pos[0], $conflict_tip_pos[1], "Bad HotKey!")
				else
					ToolTip($equals_text, default, default, "Bad HotKey!")
				endif
			endif
		elseif $input_is_reserved then
			local $reserved_text = "Conflicts with Windows built-in: " & $reserved_warning
			if $reserved_text <> $shown_conflict then
				$shown_conflict = $reserved_text
				$conflict_tip_timer = TimerInit()
				if IsArray($conflict_tip_pos) then
					ToolTip($reserved_text, $conflict_tip_pos[0], $conflict_tip_pos[1], "HotKey Conflict")
				else
					ToolTip($reserved_text, default, default, "HotKey Conflict")
				endif
			endif
		elseif $input_is_duplicate then
			local $before_conflict = $shown_conflict
			ShowHotKeyConflict($conflict, $conflict_tip_pos, $shown_conflict)
			if $shown_conflict <> $before_conflict then $conflict_tip_timer = TimerInit()
		elseif $shown_conflict then
			ToolTip("")
			$shown_conflict = ""
		endif

		; A persisting warning re-asserts itself: transient tips (hook
		; pause/resume) clear whatever tooltip is up when they expire.
		if ($input_is_reserved or $input_is_duplicate or $input_has_equals) and $shown_conflict <> "" and TimerDiff($conflict_tip_timer) >= 1000 then
			$conflict_tip_timer = TimerInit()
			if IsArray($conflict_tip_pos) then
				ToolTip($shown_conflict, $conflict_tip_pos[0], $conflict_tip_pos[1], "HotKey Conflict")
			else
				ToolTip($shown_conflict, default, default, "HotKey Conflict")
			endif
		endif

		local $ok_blocked = $input_is_duplicate or $input_is_reserved or $input_has_bad_braces or $input_has_equals
		if $ok_blocked <> $was_ok_blocked then
			GUICtrlSetState($butt_OK, $ok_blocked ? $GUI_DISABLE : $GUI_ENABLE)
			$was_ok_blocked = $ok_blocked
		endif

		; Used to calculate final caret position.
		$caret_pos = _GUICtrlEdit_GetSel($input_hotkey)
		local $modifier_caret = $caret_pos
		if not $command_input then $modifier_caret = -1
		$ret_strlen = 0
		local $activator_replaced = false

		$msg = GUIGetMsg()

		switch $msg
			case $butt_mod_ctrl
					GUICtrlSetData($input_hotkey, ToggleHotKeyModifier($current_input_str, "^", $modifier_caret))
					$ret_strlen = 1

			case $butt_mod_alt
					GUICtrlSetData($input_hotkey, ToggleHotKeyModifier($current_input_str, "!", $modifier_caret))
					$ret_strlen = 1

			case $butt_mod_shift
					GUICtrlSetData($input_hotkey, ToggleHotKeyModifier($current_input_str, "+", $modifier_caret))
					$ret_strlen = 1

			case $butt_mod_win
					GUICtrlSetData($input_hotkey, ToggleHotKeyModifier($current_input_str, "#", $modifier_caret))
					$ret_strlen = 1

			case $combo_keys
					local $ch_key = GUICtrlRead($combo_keys)

					if $command_input then
						GUICtrlSetData($input_hotkey, AddRemoveModifier($current_input_str, $ch_key, $ON, $caret_pos))
					else
						GUICtrlSetData($input_hotkey, SetHotKeyActivator($current_input_str, $ch_key))
						$activator_replaced = true
					endif

					$ret_strlen = StringLen($ch_key)

			case $butt_bind
				if $bind_capture_active then
					StopHotKeyCapture()
					GUICtrlSetData($input_hotkey, $capture_previous_input)
					CheckModifierButtons($capture_previous_input)
					_GUICtrlComboBox_SetCurSel($combo_keys, $capture_previous_key_index)
					WinSetTitle($GUI_add_hotkey, "", $title)
					GUICtrlSetState($butt_bind, BitOr($GUI_UNCHECKED, $GUI_ENABLE))
					GUICtrlSetState($butt_mod_ctrl, $GUI_ENABLE)
					GUICtrlSetState($butt_mod_alt, $GUI_ENABLE)
					GUICtrlSetState($butt_mod_shift, $GUI_ENABLE)
					GUICtrlSetState($butt_mod_win, $GUI_ENABLE)
					GUICtrlSetState($combo_keys, $GUI_ENABLE)
					GUICtrlSetState($input_hotkey, $GUI_ENABLE)
					GUICtrlSetState($butt_cancel, $GUI_ENABLE)
					GUICtrlSetState($butt_OK, $GUI_ENABLE)
					ControlFocus($GUI_add_hotkey, "", $input_hotkey)
					if IsArray($capture_previous_caret) then _
						_GUICtrlEdit_SetSel($input_hotkey, $capture_previous_caret[0], $capture_previous_caret[1])
				else
					$capture_previous_input = $current_input_str
					$capture_previous_key_index = _GUICtrlComboBox_GetCurSel($combo_keys)
					$capture_previous_caret = $caret_pos
					GUICtrlSetData($input_hotkey, "")
					CheckModifierButtons("")
					$shown_capture_token = ""

					if StartHotKeyCapture() then
						WinSetTitle($GUI_add_hotkey, "", $title & "        PRESS YOUR HOTKEY!")
						GUICtrlSetState($butt_bind, $GUI_CHECKED)
						GUICtrlSetState($butt_mod_ctrl, $GUI_DISABLE)
						GUICtrlSetState($butt_mod_alt, $GUI_DISABLE)
						GUICtrlSetState($butt_mod_shift, $GUI_DISABLE)
						GUICtrlSetState($butt_mod_win, $GUI_DISABLE)
						GUICtrlSetState($combo_keys, $GUI_DISABLE)
						GUICtrlSetState($input_hotkey, $GUI_DISABLE)
						GUICtrlSetState($butt_cancel, $GUI_DISABLE)
						GUICtrlSetState($butt_OK, $GUI_DISABLE)
					else
						GUICtrlSetData($input_hotkey, $capture_previous_input)
						CheckModifierButtons($capture_previous_input)
						_GUICtrlComboBox_SetCurSel($combo_keys, $capture_previous_key_index)
						GUICtrlSetState($butt_bind, $GUI_UNCHECKED)
						UserDialog($title, "KeyBind couldn't listen for a new HotKey.", $USER_DIALOG_OK)
					endif
				endif

			case $GUI_EVENT_CLOSE, $butt_cancel
				exitloop
				send

			case $butt_OK
				if not $command_input and not $hotkey_disabled and IsArray(GetHotKeyConflict($current_input_str, $dialog_scope, $ignore_hotkey_string, $return_only)) then
					$conflict_checked = false
					continueloop
				endif
				$new_hotkey = $current_input_str
				exitloop

			case $GUI_EVENT_RESIZED
				local $resize_client = WinGetClientSize($GUI_add_hotkey)
				if IsArray($resize_client) then
					$prompt_width = $resize_client[0]-$PROMPT_LEFT-$PROMPT_RIGHT
					$prompt_height = FitLabelHeight($label_prompt, $prompt, $prompt_width, 18)
					GUICtrlSetPos($label_prompt, $PROMPT_LEFT, $PROMPT_TOP, $prompt_width, $prompt_height)
					$hotkey_input_height = $PROMPT_TOP+$prompt_height+10+$key_input_h+8+$button_height+8
					if $hotkey_input_height < $HOTKEY_INPUT_MIN_CLIENT_HEIGHT then $hotkey_input_height = $HOTKEY_INPUT_MIN_CLIENT_HEIGHT
					SnapWindowToMin($GUI_add_hotkey, $HOTKEY_INPUT_MIN_CLIENT_WIDTH, $hotkey_input_height)
					local $resize_window = WinGetPos($GUI_add_hotkey)
					$resize_client = WinGetClientSize($GUI_add_hotkey)
					if IsArray($resize_window) and IsArray($resize_client) then _
						RegisterMinMax($GUI_add_hotkey, $HOTKEY_INPUT_MIN_CLIENT_WIDTH+$resize_window[2]-$resize_client[0], $hotkey_input_height+$resize_window[3]-$resize_client[1])
				endif
		endswitch

		if $bind_capture_active then
			GUICtrlSetState($butt_mod_ctrl, ($bind_capture_ctrl ? $GUI_CHECKED : $GUI_UNCHECKED))
			GUICtrlSetState($butt_mod_alt, ($bind_capture_alt ? $GUI_CHECKED : $GUI_UNCHECKED))
			GUICtrlSetState($butt_mod_shift, ($bind_capture_shift ? $GUI_CHECKED : $GUI_UNCHECKED))
			GUICtrlSetState($butt_mod_win, ($bind_capture_win ? $GUI_CHECKED : $GUI_UNCHECKED))

			if $bind_capture_token and $bind_capture_token <> $shown_capture_token then
				if not SelectComboBoxExact($combo_keys, $bind_capture_token) then
					GUICtrlSetData($combo_keys, $bind_capture_token)
					SelectComboBoxExact($combo_keys, $bind_capture_token)
				endif
				$shown_capture_token = $bind_capture_token
			endif

			if not $bind_capture_armed and $bind_capture_down_count = 0 then $bind_capture_armed = true

			if $bind_capture_token and $bind_capture_down_count = 0 then
				local $captured_hotkey = ""
				if $bind_capture_ctrl then $captured_hotkey &= "^"
				if $bind_capture_alt then $captured_hotkey &= "!"
				if $bind_capture_shift then $captured_hotkey &= "+"
				if $bind_capture_win then $captured_hotkey &= "#"
				$captured_hotkey &= $bind_capture_token

				StopHotKeyCapture()
				GUICtrlSetData($input_hotkey, $captured_hotkey)
				WinSetTitle($GUI_add_hotkey, "", $title)
				GUICtrlSetState($butt_bind, BitOr($GUI_UNCHECKED, $GUI_ENABLE))
				GUICtrlSetState($butt_mod_ctrl, $GUI_ENABLE)
				GUICtrlSetState($butt_mod_alt, $GUI_ENABLE)
				GUICtrlSetState($butt_mod_shift, $GUI_ENABLE)
				GUICtrlSetState($butt_mod_win, $GUI_ENABLE)
				GUICtrlSetState($combo_keys, $GUI_ENABLE)
				GUICtrlSetState($input_hotkey, $GUI_ENABLE)
				GUICtrlSetState($butt_cancel, $GUI_ENABLE)
				GUICtrlSetState($butt_OK, $GUI_ENABLE)
				ControlFocus($GUI_add_hotkey, "", $input_hotkey)
				_GUICtrlEdit_SetSel($input_hotkey, StringLen($captured_hotkey), StringLen($captured_hotkey))
			endif
		endif

		; Synchronise only when the text changes. Reapplying checkbox states while
		; Windows is processing mouse-down/up can cancel the pending click.
		$current_input_str = GUICtrlRead($input_hotkey)

		if $current_input_str <> $last_modifier_input then
			CheckModifierButtons($current_input_str)
			$last_modifier_input = $current_input_str
		endif

		if $error_check then
			; User gets one warning per dialog.
			if not $ban_warn and HasBadAlphaNumerics($current_input_str) then
				UserDialog("Bad HotKey!", "Placing two AplhaNumeric characters together at the start of a HotKey " & _
						"activator is BAD Voodoo!" & $MSG_LF & $MSG_LF & "Please double-check your HotKey string!", $USER_DIALOG_OK, default, default, 30)
				$ban_warn = true
			endif
		endif

		; Another use for a switch.
		switch $msg
			case $butt_mod_ctrl, $butt_mod_alt, $butt_mod_shift, $butt_mod_win, $combo_keys
				; Place the caret at the <end> position of the new input, ready for further input.
				ControlFocus($GUI_add_hotkey, "", $input_hotkey)

				if $activator_replaced or not $command_input then
					_GUICtrlEdit_SetSel($input_hotkey, StringLen($current_input_str), StringLen($current_input_str))
				else
					_GUICtrlEdit_SetSel($input_hotkey, $caret_pos[0]+$ret_strlen, $caret_pos[0]+$ret_strlen)
				endif
		endswitch

	wend

	ToolTip("") ; clear any conflict pop-up.
	StopHotKeyCapture()

	local $size_array = WinGetPos($title)	; 0-1-2-3:x-y-w-h

	local $saved_client = WinGetClientSize($GUI_add_hotkey)
	if IsArray($saved_client) then $hotkey_input_width = $saved_client[0]

	UnregisterMinMax($GUI_add_hotkey)
	GUIDelete($GUI_add_hotkey)
	AutoItSetOption("GUIOnEventMode", $event_mode)
	AutoItSetOption("GUICoordMode", $coord_mode)

	DialogSavePos($title, $size_array, $ini_path, $my_name)
	if $hotkey_input_width then IniWrite($ini_path, $my_name, "hotkey_input_width", $hotkey_input_width)
	DialogHooksResume($restart_hooks)

	if $return_only then
		if $new_hotkey and not $command_input then
			$new_hotkey = NormaliseHotKeyModifiers($new_hotkey)
			if $hotkey_disabled then $new_hotkey = AddDisabledMarker($new_hotkey)
		endif

		if $configeditor_parent then
			PrefsFileDialogClose()
		elseif $dialog_parent then
			GUISetState(@SW_ENABLE, $dialog_parent)
			WinActivate($dialog_parent)
		endif

		return $new_hotkey
	endif

	if $new_hotkey then
		; Store HotKeys in canonical (^!+#) modifier order, so a Win (#)
		; modifier never leads the key unless it is the only modifier.
		$new_hotkey = NormaliseHotKeyModifiers($new_hotkey)

		if $command_input then
			; They are simply adding HotKeys to their current task input.
			; Fill the input with the new value and return.
			$current_task_input = $new_hotkey
			GUICtrlSetData($input_task, $current_task_input)
		else
			$current_hotkey_app = Map(GUICtrlRead($combo_apps))
			debug("$current_hotkey_app: =>" & $current_hotkey_app & "<=", @ScriptLineNumber, 2)
			if $current_hotkey_app = $ALL_APPS then return false
			local $value = ""

			; Check if NEW HotKey will overwrite some existing HotKey.
			if not $initial_hotkey_string and not OverWriteTrigger($new_hotkey, $HOTKEY) then $do_replace = false

			if $do_replace then
				; We are editing an existing HotKey - grab its task commands.
				if $original_hotkey_string then
					$value = KeyBindIniRead($ini_path, $current_hotkey_app, $original_hotkey_string, "")
				endif

				if $hotkey_disabled then $new_hotkey = AddDisabledMarker($new_hotkey)
				local $source_key = $original_hotkey_string
				if $source_key = "" then $source_key = ResolveHotKeyKey($current_hotkey_app, HotKeyToUserString($new_hotkey, false, false))
				if StringInStr(StripDisabledMarker($new_hotkey), "=") then
					UserDialog($my_name, '"' & $new_hotkey & '" cannot be saved: "=" cannot be used in a HotKey.', $USER_DIALOG_OK)
					return SetError(4, 0, false)
				endif
				if not SaveHotKeyBinding($current_hotkey_app, $source_key, $new_hotkey, $value) then return SetError(4, 0, false)
				ApplyHotKeyBindingChange($current_hotkey_app, $source_key, $new_hotkey)

				;2do. again, why not ControlCommand(?)
				local $item_ID = GetLVItemIndex($list_views[0], $hotkey_list, HotKeyToUserString($new_hotkey, false, false))

				if $item_ID <> false then
					_GUICtrlListView_SetItemSelected($list_views[0], $item_ID, true, true)
				endif

				SelectedHotKeyTask()

				if $original_hotkey_string then SyncTaskInputAfterRename($value, $butt_save_hotkey)
			endif
		endif
	endif

	if $configeditor_parent then PrefsFileDialogClose()
	ControlFocus($GUI_configeditor, "", $input_task)

	if $do_replace then
		return true
	else
		return SetError(2, 0, false)
	endif
endfunc



; Capture one physical HotKey without allowing it through to Windows. Key-downs
; are swallowed; key-ups always pass, so no modifier can stick afterwards.
;
func StartHotKeyCapture()
	redim $bind_capture_down[$BIND_VK_COUNT]
	$bind_capture_down_count = 0
	$bind_capture_token = ""
	$bind_capture_ctrl = false
	$bind_capture_alt = false
	$bind_capture_shift = false
	$bind_capture_win = false
	$bind_capture_armed = false
	$bind_capture_active = true

	$bind_capture_proc = DllCallbackRegister("HotKeyCaptureKeyboardHook", "long", "int;wparam;lparam")

	if not $bind_capture_proc then
		$bind_capture_active = false
		return false
	endif

	$bind_capture_hook = _WinAPI_SetWindowsHookEx($WH_KEYBOARD_LL, DllCallbackGetPtr($bind_capture_proc), _WinAPI_GetModuleHandle(0))

	if not $bind_capture_hook then
		StopHotKeyCapture()
		return false
	endif

	return true
endfunc



; Stops HotKey capture and frees its hook and callback.
; Used when capture ends or is cancelled.
;
func StopHotKeyCapture()
	$bind_capture_active = false

	if $bind_capture_hook then
		_WinAPI_UnhookWindowsHookEx($bind_capture_hook)
		$bind_capture_hook = 0
	endif

	if $bind_capture_proc then
		DllCallbackFree($bind_capture_proc)
		$bind_capture_proc = 0
	endif
endfunc



; Low-level hook: remember the first activator, latch modifiers, and track all
; held keys so capture completes only when the user's hands leave the keyboard.
;
func HotKeyCaptureKeyboardHook($code, $w_param, $l_param)
	if $code < 0 or not $bind_capture_active then _
		return _WinAPI_CallNextHookEx($bind_capture_hook, $code, $w_param, $l_param)

	local $key_info = DllStructCreate("dword vk;dword scan;dword flags;dword time;ptr extra", $l_param)
	local $flags = DllStructGetData($key_info, "flags")
	if BitAND($flags, $LLKHF_INJECTED) then _
		return _WinAPI_CallNextHookEx($bind_capture_hook, $code, $w_param, $l_param)

	local $vk = DllStructGetData($key_info, "vk")
	local $key_down = ($w_param = $WM_KEYDOWN or $w_param = $WM_SYSKEYDOWN)
	local $key_up = ($w_param = $WM_KEYUP or $w_param = $WM_SYSKEYUP)

	if $vk >= 0 and $vk < $BIND_VK_COUNT then
		if $key_down then
			if not $bind_capture_down[$vk] then
				$bind_capture_down[$vk] = true
				$bind_capture_down_count += 1
			endif

			switch $vk
				case $VK_SHIFT, $VK_LSHIFT, $VK_RSHIFT
					$bind_capture_shift = true

				case $VK_CONTROL, $VK_LCONTROL, $VK_RCONTROL
					$bind_capture_ctrl = true

				case $VK_MENU, $VK_LMENU, $VK_RMENU
					$bind_capture_alt = true

				case $VK_LWIN, $VK_RWIN
					$bind_capture_win = true

				case else
					if $bind_capture_armed and not $bind_capture_token then _
						$bind_capture_token = HotKeyCaptureToken($vk, $flags)
			endswitch
		elseif $key_up and $bind_capture_down[$vk] then
			$bind_capture_down[$vk] = false
			$bind_capture_down_count -= 1
		endif
	endif

	; Key-downs are swallowed so nothing activates, but key-ups always pass
	; through: swallowing those leaves Windows believing keys are still held.
	if $key_up then return _WinAPI_CallNextHookEx($bind_capture_hook, $code, $w_param, $l_param)
	return 1
endfunc



; Convert a physical virtual-key code to KeyBind's long-form activator.
;
func HotKeyCaptureToken($vk, $flags)
	; Whole rows first.
	if $vk >= $VK_0 and $vk <= $VK_9 then return "{" & Chr(Asc("0")+$vk-$VK_0) & "}"
	if $vk >= $VK_A and $vk <= $VK_Z then return "{" & Chr(Asc("a")+$vk-$VK_A) & "}"
	if $vk >= $VK_NUMPAD0 and $vk <= $VK_NUMPAD9 then return "{Numpad" & ($vk-$VK_NUMPAD0) & "}"
	if $vk >= $VK_F1 and $vk <= $VK_F12 then return "{F" & ($vk-$VK_F1+1) & "}"

	switch $vk
		; Typing keys.
		case $VK_BACK
			return "{BackSpace}"

		case $VK_TAB
			return "{Tab}"

		case $VK_CANCEL
			return "{Break}"

		case $VK_RETURN
			if BitAND($flags, $LLKHF_EXTENDED) then return "{NumpadEnter}"
			return "{Enter}"

		case $VK_PAUSE
			return "{Pause}"

		case $VK_CAPITAL
			return "{CapsLock}"

		case $VK_ESCAPE
			return "{Esc}"

		case $VK_SPACE
			return "{Space}"

		; Navigation keys.
		case $VK_PRIOR
			return "{PgUp}"

		case $VK_NEXT
			return "{PgDn}"

		case $VK_END
			return "{End}"

		case $VK_HOME
			return "{Home}"

		case $VK_LEFT
			return "{Left}"

		case $VK_UP
			return "{Up}"

		case $VK_RIGHT
			return "{Right}"

		case $VK_DOWN
			return "{Down}"

		; System keys.
		case $VK_SNAPSHOT
			return "{PrintScreen}"

		case $VK_INSERT
			return "{Ins}"

		case $VK_DELETE
			return "{Del}"

		case $VK_APPS
			return "{AppsKey}"

		case $VK_SLEEP
			return "{Sleep}"

		; Numpad operators.
		case $VK_MULTIPLY
			return "{NumpadMult}"

		case $VK_ADD
			return "{NumpadAdd}"

		case $VK_SUBTRACT
			return "{NumpadSub}"

		case $VK_DECIMAL
			return "{NumpadDot}"

		case $VK_DIVIDE
			return "{NumpadDiv}"

		case $VK_NUMLOCK
			return "{Numlock toggle}"

		case $VK_SCROLL
			return "{ScrollLock toggle}"

		; Browser keys.
		case $VK_BROWSER_BACK
			return "{BROWSER_BACK}"

		case $VK_BROWSER_FORWARD
			return "{BROWSER_FORWARD}"

		case $VK_BROWSER_REFRESH
			return "{BROWSER_REFRESH}"

		case $VK_BROWSER_STOP
			return "{BROWSER_STOP}"

		case $VK_BROWSER_SEARCH
			return "{BROWSER_SEARCH}"

		case $VK_BROWSER_FAVORITES
			return "{BROWSER_FAVORITES}"

		case $VK_BROWSER_HOME
			return "{BROWSER_HOME}"

		; Media keys.
		case $VK_VOLUME_MUTE
			return "{VOLUME_MUTE}"

		case $VK_VOLUME_DOWN
			return "{VOLUME_DOWN}"

		case $VK_VOLUME_UP
			return "{VOLUME_UP}"

		case $VK_MEDIA_NEXT_TRACK
			return "{MEDIA_NEXT}"

		case $VK_MEDIA_PREV_TRACK
			return "{MEDIA_PREV}"

		case $VK_MEDIA_STOP
			return "{MEDIA_STOP}"

		case $VK_MEDIA_PLAY_PAUSE
			return "{MEDIA_PLAY_PAUSE}"

		; App launch keys.
		case $VK_LAUNCH_MAIL
			return "{LAUNCH_MAIL}"

		case $VK_LAUNCH_MEDIA_SELECT
			return "{LAUNCH_MEDIA}"

		case $VK_LAUNCH_APP1
			return "{LAUNCH_APP1}"

		case $VK_LAUNCH_APP2
			return "{LAUNCH_APP2}"
		; Punctuation.
		case $VK_OEM_1
			return "{;}"

		case $VK_OEM_PLUS
			return "{=}"

		case $VK_OEM_COMMA
			return "{,}"

		case $VK_OEM_MINUS
			return "{-}"

		case $VK_OEM_PERIOD
			return "{.}"

		case $VK_OEM_2
			return "{/}"

		case $VK_OEM_3
			return "{`}"

		case $VK_OEM_4
			return "{[}"

		case $VK_OEM_5
			return "{\}"

		case $VK_OEM_6
			return "{]}"

		case $VK_OEM_7
			return "{'}"

		case $VK_OEM_102
			return "{OEM_102}"
	endswitch

	; Anything else is not a hotkey.
	return ""
endfunc



func HasBadAlphaNumerics(byref $hotkeys)
	return StringRegExp($hotkeys, "^\w{2,}.*")
endfunc


; True when the activator carries no braces, or exactly one pair around the
; whole of it. Anything else ("#{d", "d}", "{{d}}") can never bind, so the
; dialog greys its save button until it is fixed.
func HasBalancedActivatorBraces($hotkey_string)
	local $activator = StringRegExpReplace($hotkey_string, "^[\^!+#]+", "")
	if not StringInStr($activator, "{") and not StringInStr($activator, "}") then return true
	return StringRegExp($activator, "^\{[^}]+\}$") = 1
endfunc



; Checks the modifier buttons matching the modifiers in a string.
; Used while editing HotKeys and triggers.
;
func CheckModifierButtons($string)
	GUICtrlSetState($butt_mod_ctrl, ModifierSetInString($string, "^"))
	GUICtrlSetState($butt_mod_alt, ModifierSetInString($string, "!"))
	GUICtrlSetState($butt_mod_shift, ModifierSetInString($string, "+"))
	GUICtrlSetState($butt_mod_win, ModifierSetInString($string, "#"))
endfunc



; Checks if a modifier (Ctrl, Alt, etc.) exists in a HotKey String (e.g. "^!p")
; and if so returns an AutoIt Boolean for use in GUICtrlSetState(some control)
func ModifierSetInString($initial_hotkey_string, $modifier)
	; Task strings: sense modifiers only within the last "**" segment, so
	; buttons stay off when modifiers exist only in earlier commands.
	local $split_pos = StringInStr($initial_hotkey_string, "**", 0, -1)
	if $split_pos then $initial_hotkey_string = StringMid($initial_hotkey_string, $split_pos+2)
	if StringInStr($initial_hotkey_string, $modifier) then return $ON
	return $OFF
endfunc



; Toggle from the HotKey text, never from the checkbox's transient UI state.
;
func ToggleHotKeyModifier($hotkey_string, $modifier, $caret_pos)
	local $new_state = $ON
	if ModifierSetInString($hotkey_string, $modifier) = $ON then $new_state = $OFF
	return AddRemoveModifier($hotkey_string, $modifier, $new_state, $caret_pos)
endfunc



; Replace the one activator key while retaining the existing modifier prefix.
;
func SetHotKeyActivator($hotkey_string, $activator)
	local $modifier_prefix = ""

	for $character_index = 1 to StringLen($hotkey_string)
		local $character = StringMid($hotkey_string, $character_index, 1)

		switch $character
			case "^", "!", "+", "#"
				$modifier_prefix &= $character

			case else
				exitloop
		endswitch
	next

	return $modifier_prefix & $activator
endfunc



; Between this and AddEditHotKey(), the input (Edit Control) logic is complete.
; User selections are handled on automatic inputs and the inputs themselves
; switch live to provide instant feedback of the state of the modifier keys
; applied. At the end of an auto-insert operation, the caret is set to the <end>
; of that new data, ready for further input from the user, typed or auto-
; inserted from one of the controls (buttons and drop-down).
; Modifiers are always normalised to sit before the activator key.
;
func AddRemoveModifier($hotkey_string, $modifier, $switch_it, $caretpos=-1)

	debug("", @ScriptLineNumber, 3)
	debug("AddRemoveModifier(" & $hotkey_string & "," & $modifier  & "," & $switch_it & ")", @ScriptLineNumber, 3)
	debugPrintArray($caretpos, "$caretpos:", @ScriptLineNumber, 3)

	; Task strings ("**" separated commands): toggle modifiers only within
	; the last segment, leaving earlier commands untouched.
	local $head = ""
	local $tail = $hotkey_string
	local $split_pos = StringInStr($hotkey_string, "**", 0, -1)

	if $split_pos then
		$head = StringLeft($hotkey_string, $split_pos+1)
		$tail = StringMid($hotkey_string, $split_pos+2)
	endif

	if $switch_it = $OFF or StringInStr($tail, $modifier) then
		$tail = StringReplace($tail, $modifier, "")
	else
		local $string1, $string2

		if IsArray($caretpos) then
			local $caret_offset = StringLen($head)
			local $rel_start = $caretpos[0] - $caret_offset
			local $rel_end = $caretpos[1] - $caret_offset

			if $rel_start >= 0 and $rel_end >= 0 then
				$string1 = StringMid($tail, 1, $rel_start)	; [0] - Starting position
				$string2 = StringMid($tail, $rel_end+1)	; [1] - Ending position
			endif
		endif

		if $string1 or $string2 then
			$tail = $string1 & $modifier & $string2
		else
			$tail &= $modifier
		endif
	endif

	$hotkey_string = NormaliseHotKeyModifiers($head & $tail)

	return $hotkey_string
endfunc



; Delete an app group.
;
func DeleteHotKeyApp()
	debug("", @ScriptLineNumber, 3)
	debug("DeleteHotKeyApp()", @ScriptLineNumber, 3)

	local $chosen_app = Map(GUICtrlRead($combo_apps))
	debug("$chosen_app: =>" & $chosen_app & "<=", @ScriptLineNumber, 2)
	if $chosen_app = $GLOBALS or $chosen_app = $ALL_APPS or not InArray($apps_list, $chosen_app) then return false

	local $deleted_app_rows = KeyBindIniReadSection($ini_path, $chosen_app)
	if not DeleteWithHistory($DELETION_HISTORY_APP, $chosen_app) then
		MessageON($TIP_TITLE, "Unable to back up App. Deletion Aborted!", 2000)
		return false
	endif
	if IsArray($deleted_app_rows) then
		for $i = 1 to $deleted_app_rows[0][0]
			if $deleted_app_rows[$i][0] = "suspended" then continueloop
			ApplyHotKeyBindingChange($chosen_app, $deleted_app_rows[$i][0], "")
		next
	endif

	GetAppsList()
	FillAppsCombo()

	GetComboSelection($previous_combo_apps, $apps_list_pretty)
	ControlCommand($GUI_configeditor, "", $combo_apps, "SelectString", GetComboSelection($previous_combo_apps, $apps_list_pretty))
	;PopulateHotKeyTasksList()
endfunc








; Restores the latest App deletion through the shared history.
; Reads app_ records and returns UndoDeletion() success. Used by Ctrl+Shift
; on Add App; refuses an existing original App or friendly-name conflict.
func RecoverHotKeysBackup()
	return UndoDeletion($DELETION_HISTORY_APP)
endfunc



; Enables App Undo when an App deletion remains in shared history.
; Reads app_ records and returns true when one exists, false otherwise.
; Conflicts are checked by RestoreDeletion() when restoration is requested.
func GotBackupApps()
	return LatestDeletion($DELETION_HISTORY_APP) <> ""
endfunc



; Rebuilds the HotKeys app combo and task list, keeping the selected app.
;
func RefreshHotKeys()
	local $keep_app = Map(GUICtrlRead($combo_apps))
	GetAppsList()
	FillAppsCombo()
	SelectComboBoxExact($combo_apps, Map($keep_app, true))
	PopulateHotKeyTasksList()
	$tab_data_stale[$HOTKEYS_TAB] = false
endfunc







;	                                  ##
;	#### ####    #                     #
;	 #     #                           #
;	 #  #  #   ###     ## ###      ### #     ###    ###     ##  #### #
;	 #  #  #     #      ##   #    #   ##    #   #    #   #   # #    ##
;	 # # # #     #      #    #   #     #   #     #   #   #   # #
;	 # # # #     #      #    #   #     #   #     #    # # # #   #####
;	 # # # #     #      #    #   #     #   #     #    # # # #        #
;	 # # # #     #      #    #    #   ##    #   #     # # # #  #     #
;	  #   #   #######  ###  ###    ### ##    ###       #   #   ######	##	##
func _________________________________WINDOWS()
endfunc



; Loads the selected window trigger into the edit controls.
; Used when the trigger selection changes.
;
func SelectedWindowTrigger()

	debug("", @ScriptLineNumber, 3)
	debug("SelectedWindowTrigger()", @ScriptLineNumber, 3)

	local $got_wintriggers = false
	$current_saved_wintriggers_task = ""

	for $i = 0 to ($wintriggers_list[0]-1)
		if _GUICtrlListView_GetItemSelected($list_views[1], $i) then
			local $my_task_data = _GUICtrlListView_GetItem($list_views[1], $i, $EVENTTRIGGER_TASK_COLUMN)
			$current_saved_wintriggers_task = $my_task_data[3]
			$current_edit_wintrigger = GetRawWindowTrigger($i)
			$current_edit_trigger_section = GetTriggerSection($i)
			SetEventTriggerModifierLabels($current_edit_trigger_section = $WINTRIGGERS_SECTION)
			if $current_saved_wintriggers_task then GUICtrlSetData($input_task, $current_saved_wintriggers_task)
			$current_task_input = $current_saved_wintriggers_task
			GUICtrlSetState($butt_save_wintrigger, $GUI_DISABLE)
			$got_wintriggers = true
			exitloop
		endif
	next

	debug("$current_edit_wintriggers: =>" & $current_edit_wintrigger & "<=", @ScriptLineNumber, 2)
	debug("$current_saved_wintriggers_task: =>" & $current_saved_wintriggers_task & "<=", @ScriptLineNumber, 2)

	; Theoretically, this will never go into a perpetual loop!
	if not $got_wintriggers and $wintriggers_list[0] <> 0 then
		; maybe it got deleted. Select the first item on the list.
		_GUICtrlListView_SetItemSelected($list_views[1], 0, true, true)
		SelectedWindowTrigger()
	endif

	if not $got_wintriggers then SetEventTriggerModifierLabels(false)

	ControlFocus($GUI_configeditor, "", $input_task)
endfunc



; Fills the trigger list from the window, system and clipboard sections.
; Used whenever triggers change.
;
func PopulateWinTriggerList()

	GUISwitch($GUI_configeditor)

	debug("", @ScriptLineNumber, 3)
	debug("PopulateWinTriggerList()", @ScriptLineNumber, 3)

	_GUICtrlListView_DeleteAllItems($list_views[1])
	GUICtrlSetState($list_views[1], $GUI_HIDE)

	local $my_wintriggers_list = KeyBindIniReadSection($ini_path, $WINTRIGGERS_SECTION)
	local $my_eventtriggers_list = KeyBindIniReadSection($ini_path, $EVENTTRIGGERS_SECTION)
	local $my_clipboardtriggers_list = KeyBindIniReadSection($ini_path, $CLIPBOARDTRIGGERS_SECTION)
	debugPrintArray($my_wintriggers_list, "$my_wintriggers_list:", @ScriptLineNumber, 3)
	local $window_count = 0
	local $event_count = 0
	local $clipboard_count = 0
	if IsArray($my_wintriggers_list) then $window_count = $my_wintriggers_list[0][0]
	if IsArray($my_eventtriggers_list) then $event_count = $my_eventtriggers_list[0][0]
	if IsArray($my_clipboardtriggers_list) then $clipboard_count = $my_clipboardtriggers_list[0][0]
	ReDim $wintriggers_list[$window_count+$event_count+$clipboard_count+1]
	ReDim $wintrigger_raw[$window_count+$event_count+$clipboard_count+1]
	ReDim $wintrigger_sections[$window_count+$event_count+$clipboard_count+1]
	$wintriggers_list[0] = $window_count+$event_count+$clipboard_count
	$wintrigger_raw[0] = $wintriggers_list[0]
	$wintrigger_sections[0] = $wintriggers_list[0]

	; We got Window Triggers!
	if IsArray($my_wintriggers_list) then
		for $i = 1 to $my_wintriggers_list[0][0]
			local $my_trigger = $my_wintriggers_list[$i][0]
			local $my_task = $my_wintriggers_list[$i][1]
			local $my_friendly_trigger = Map($my_trigger, true, true)
			local $my_display_trigger = GetDisplayedWindowTrigger($my_friendly_trigger)
			$wintrigger_raw[$i] = $my_trigger
			$wintrigger_sections[$i] = $WINTRIGGERS_SECTION
			debug("$my_trigger: =>" & $my_trigger & "<=", @ScriptLineNumber, 5)
			debug("$my_task: =>" & $my_task & "<=", @ScriptLineNumber, 5)
			debug("$my_friendly_trigger: =>" & $my_friendly_trigger & "<=", @ScriptLineNumber, 5)

			$wintriggers_list[$i] = GUICtrlCreateListViewItem("Window" & $my_display_trigger & "" & $my_task, $list_views[1])
			GUICtrlSetOnEvent(-1, "SelectedWindowTrigger")

			local $add_file_edit_menu = false

			if GetExtension($my_task) = "kc" then
				debug("SCRIPT FILE as Task: =>" & $my_task & "<=", @ScriptLineNumber, 6)
				$add_file_edit_menu = true
			endif

			AddTaskContextMenu($wintriggers_list[$i], $my_display_trigger, $WINTRIGGERS_SECTION, $add_file_edit_menu, $my_trigger)
			SetTriggerRowColor($wintriggers_list[$i], $my_trigger)
		next

		debug("Window Triggers Total: " & $my_wintriggers_list[0][0], @ScriptLineNumber, 2)
	endif

	if IsArray($my_eventtriggers_list) then
		for $i = 1 to $event_count
			local $item = $window_count+$i
			local $trigger = $my_eventtriggers_list[$i][0]
			local $task = $my_eventtriggers_list[$i][1]
			local $event_label = GetSystemTriggerEvent($trigger)
			if $event_label = "Idle" or $event_label = "IdleEnd" then $event_label &= ": " & GetSystemTriggerMinutes($trigger) & " min"
			if $event_label = "ProcessStart" or $event_label = "ProcessEnd" then $event_label &= ": " & GetSystemTriggerParam($trigger)
			if ($event_label = "USBIn" or $event_label = "USBOut" or $event_label = "DisplayChange" or $event_label = "WifiChange") and GetSystemTriggerParam($trigger) <> "" then _
				$event_label &= ": " & GetSystemTriggerParam($trigger)
			$wintrigger_raw[$item] = $trigger
			$wintrigger_sections[$item] = $EVENTTRIGGERS_SECTION
			$wintriggers_list[$item] = GUICtrlCreateListViewItem("System (" & $event_label & ")" & GetSystemTriggerName($trigger) & "" & $task, $list_views[1])
			GUICtrlSetOnEvent(-1, "SelectedWindowTrigger")
			GUICtrlSetTip(-1, "System event: " & GetSystemTriggerEvent($trigger))
			AddTaskContextMenu($wintriggers_list[$item], GetSystemTriggerName($trigger), $EVENTTRIGGERS_SECTION, GetExtension($task) = "kc", $trigger)
			SetTriggerRowColor($wintriggers_list[$item], $trigger)
		next
	endif

	if IsArray($my_clipboardtriggers_list) then
		for $i = 1 to $clipboard_count
			$item = $window_count+$event_count+$i
			$trigger = $my_clipboardtriggers_list[$i][0]
			$task = $my_clipboardtriggers_list[$i][1]
			$event_label = GetClipBoardTriggerEvent($trigger)
			$wintrigger_raw[$item] = $trigger
			$wintrigger_sections[$item] = $CLIPBOARDTRIGGERS_SECTION
			$wintriggers_list[$item] = GUICtrlCreateListViewItem("ClipBoard (" & $event_label & ")" & GetClipBoardTriggerName($trigger) & "" & $task, $list_views[1])
			GUICtrlSetOnEvent(-1, "SelectedWindowTrigger")
			GUICtrlSetTip(-1, GetClipBoardTriggerDescription($trigger))
			AddTaskContextMenu($wintriggers_list[$item], GetClipBoardTriggerName($trigger), $CLIPBOARDTRIGGERS_SECTION, GetExtension($task) = "kc", $trigger)
			SetTriggerRowColor($wintriggers_list[$item], $trigger)
		next
	endif

	; Re-apply the user's chosen column ordering, if any. The stored sense is
	; the *next* direction, so flip-sort (without toggle)-flip to keep it exact.
	if $wintrigger_sort_col >= 0 then
		$wintrigger_sort_sense[$wintrigger_sort_col] = not $wintrigger_sort_sense[$wintrigger_sort_col]
		_GUICtrlListView_SimpleSort($list_views[1], $wintrigger_sort_sense, $wintrigger_sort_col, false)
		$wintrigger_sort_sense[$wintrigger_sort_col] = not $wintrigger_sort_sense[$wintrigger_sort_col]
		RefreshWindowTriggerRowColors()
	endif

	RespaceListView($list_views[1])

	CheckDeletionHistoryStatus($DELETION_HISTORY_TRIGGER, $menu_undo_wintriggers)

	SetColumnWidths($list_views[1])
	GUICtrlSetState($list_views[1], $GUI_SHOW)
	$tab_data_stale[$TRIGGERS_TAB] = false
endfunc



; Colors one trigger row by kind, match flags or disabled state.
; Used when trigger lists are filled and refreshed.
;
func SetTriggerRowColor($control, $trigger, $plain_color="")

	if TriggerDisabled($trigger) then
		GUICtrlSetBkColor($control, $disabled_color)
		return
	endif

	; Property-only catchers are never green or white: exact-blue, or pink
	; when "*" leads. Text catchers carry on below.
	if CatcherForcesExact($trigger) then
		if StringInStr(StringLeft($trigger, 2), "*") then
			GUICtrlSetBkColor($control, $always_and_exact_color)
		else
			GUICtrlSetBkColor($control, $exact_match_color)
		endif
		return
	endif

	if StringLeft($trigger, 2) = "|*" then $trigger = StringReplace($trigger, "|*", "*|", 1)

	if $plain_color = "" then
		GUICtrlSetBkColor($control, $COLOR_WHITE)
	else
		GUICtrlSetBkColor($control, $plain_color)
	endif

	switch StringLeft($trigger, 1)
		case "*"
			if StringLeft($trigger, 2) = "*|" then
				GUICtrlSetBkColor($control, $always_and_exact_color)
			else
				GUICtrlSetBkColor($control, $always_trigger_color)
			endif

		case "|"
			GUICtrlSetBkColor($control, $exact_match_color)
	endswitch
endfunc



; Recolors every trigger row from its stored trigger string.
; Used after edits and preference changes.
;
func RefreshWindowTriggerRowColors()
	for $i = 0 to ($wintriggers_list[0]-1)
		local $item_control = _GUICtrlListView_GetItemParam($list_views[1], $i)
		SetTriggerRowColor($item_control, GetRawWindowTrigger($i))
	next
endfunc



; Recolor the HotKeys list rows without rebuilding it, so the selection stays.
func RefreshHotKeyRowColors()

	if $hotkey_list[0] < 1 then return

	for $i = 0 to ($hotkey_list[0]-1)
		local $item_control = _GUICtrlListView_GetItemParam($list_views[0], $i)
		if not $item_control then continueloop
		if InArray($hotkey_dup_items, $item_control) then
			GUICtrlSetBkColor($item_control, $warning_color)
			continueloop
		endif
		local $my_hotkey = _GUICtrlListView_GetItem($list_views[0], $i, $HOTKEY_TRIGGER_COLUMN)
		if not IsArray($my_hotkey) then continueloop
		SetTriggerRowColor($item_control, ResolveHotKeyKey($current_hotkey_app, $my_hotkey[3]), $hotkey_color)
	next
endfunc



; Enables and colors the three trigger modifier labels or dims them.
; Used when the trigger tab or selection changes.
;
func SetEventTriggerModifierLabels($enabled)
	for $i = 0 to 2
		if not $event_modifier_labels[$i] then continueloop

		if $enabled then
			GUICtrlSetState($event_modifier_labels[$i], $GUI_ENABLE)

			switch $i
				case 0
					GUICtrlSetBkColor($event_modifier_labels[$i], $always_trigger_color)

				case 1
					GUICtrlSetBkColor($event_modifier_labels[$i], $exact_match_color)

				case 2
					GUICtrlSetBkColor($event_modifier_labels[$i], $always_and_exact_color)
			endswitch
		else
			GUICtrlSetState($event_modifier_labels[$i], $GUI_DISABLE)
			GUICtrlSetBkColor($event_modifier_labels[$i], default)
		endif
	next
endfunc



; Set a window trigger to ALWAYS fire when window is activated.
; Basically, we add/remove a "*" at the start of the title string.
func AlwaysTrigger()
	ManipulateTask($list_views[1], $wintriggers_list, $WINTRIGGERS_SECTION, "Forced")
endfunc


; Set a window trigger so that it only fires on an exact match to the window
; title. Basically, we add/remove a "|" at the start of the title string.
func AlwaysMatch()
	ManipulateTask($list_views[1], $wintriggers_list, $WINTRIGGERS_SECTION, "ExactMatch")
endfunc


func AlwaysTriggerAndMatch()
	ManipulateTask($list_views[1], $wintriggers_list, $WINTRIGGERS_SECTION, "ForcedExact")
endfunc


func WinTriggerTest()
	ManipulateTask($list_views[1], $wintriggers_list, $WINTRIGGERS_SECTION, "WinTriggerTest")
endfunc


; Failure check for a window trigger test. Runs 11s after the test starts;
; by then a match has raised the flag, so silence means it never came.
func Check4WinTriggerMatch()
	debug("", @ScriptLineNumber, 3)
	debug("Check4WinTriggerMatch()", @ScriptLineNumber, 3)
	CreateTestScript("IfNot(@WintriggerMatch|true)**speak(Test Failed! No Window Matched!)**MessageBox(Test Failed!|Fail! No Window Matched!)")
	AdLibUnRegister("Check4WinTriggerMatch")
	CreateTestScript("Assign(WintriggerMatch|false)")
endfunc



; Add Modifier to Window Trigger. ("Always Trigger" ("*") or "Exact Match" ("|")).
; Or if that same modifier already exists, remove it; a-la: Toggle.
; Supplying both modifiers sets both unless both are already set, then clears both.
;
; Called from within ManipulateTask()
;
func ToggleTriggerModifier($trigger, byref $task, $modifier="*")

	debug("", @ScriptLineNumber, 3)
	debug("ToggleTriggerModifier(" & $trigger & "," & $task  & "," & $modifier & ")", @ScriptLineNumber, 3)

	local $new_trigger
	local $first_chunk = StringLeft($trigger, 2)

	; Toggle.
	if $modifier = "*|" then
		local $both_set = StringInStr($first_chunk, "*") and StringInStr($first_chunk, "|")
		$first_chunk = StringReplace($first_chunk, "*", "")
		$first_chunk = StringReplace($first_chunk, "|", "")
		if not $both_set then $first_chunk = $modifier & $first_chunk
	else
		if not StringInStr($first_chunk, $modifier) then
			$first_chunk = $modifier & $first_chunk
		else
			$first_chunk = StringReplace($first_chunk, $modifier, "")
		endif
	endif

	; We prefer *| over |*	.
	$first_chunk = StringReplace($first_chunk, "|*", "*|", 1)
	$new_trigger = $first_chunk & StringMid($trigger, 3)

	; Property-only catchers stay exact-coded whatever was clicked: the "|"
	; goes back, after a leading "*", keeping the canonical "*|" order.
	if not TriggerDisabled($new_trigger) and CatcherForcesExact($new_trigger) _
		and not StringInStr(StringLeft($new_trigger, 2), "|") then
		if StringLeft($new_trigger, 1) = "*" then
			$new_trigger = "*|" & StringMid($new_trigger, 2)
		else
			$new_trigger = "|" & $new_trigger
		endif
	endif

	if not OverWriteTrigger($new_trigger, "Window Trigger") then return $trigger

	IniDelete($ini_path, $WINTRIGGERS_SECTION, $trigger)
	IniWrite($ini_path, $WINTRIGGERS_SECTION, $new_trigger, $task)
	return $new_trigger
endfunc



func RefreshWinTriggers()
	PopulateWinTriggerList()
	SelectedWindowTrigger()
endfunc



; Scrolls to a trigger and pulses its selection through a timer.
; Used after a trigger is saved.
;
func PulseWindowTriggerSelection($trigger)

	$pending_wintrigger_selection = $trigger
	local $selected_item_id = GetLVItemIndex($list_views[1], $wintriggers_list, $trigger)

	if $selected_item_id <> false or GetRawWindowTrigger(0) = $trigger then
		_GUICtrlListView_EnsureVisible($list_views[1], $selected_item_id)
	endif

	AdLibUnRegister("RestoreWindowTriggerSelection")
	AdLibRegister("RestoreWindowTriggerSelection", $WINTRIGGER_SELECTION_PULSE_MS)
endfunc



; Reselects the pulsed trigger when its timer fires.
; Used as the pulse timer callback.
;
func RestoreWindowTriggerSelection()
	AdLibUnRegister("RestoreWindowTriggerSelection")
	local $trigger = $pending_wintrigger_selection
	$pending_wintrigger_selection = ""
	if not $configeditor_open or not IsHWnd($GUI_configeditor) then return false
	return SelectWindowTrigger($trigger)
endfunc



; Selects and shows the row for one trigger string.
; Used to reveal a trigger after edits.
;
func SelectWindowTrigger($trigger)
	local $selected_item_id = GetLVItemIndex($list_views[1], $wintriggers_list, $trigger)
	if $selected_item_id = false and GetRawWindowTrigger(0) <> $trigger then return false
	_GUICtrlListView_SetItemSelected($list_views[1], $selected_item_id, true, true)
	_GUICtrlListView_EnsureVisible($list_views[1], $selected_item_id)
	SelectedWindowTrigger()
	return true
endfunc








func __________________________________SENTINEL()
endfunc




; Fills the Sentinel picker from the Sentinel names.
; Used when the Sentinel tab loads and changes.
;
func BuildSentinelsCombo($default)
	debug("", @ScriptLineNumber, 3)
	debug("BuildSentinelsCombo(" & $default & ")", @ScriptLineNumber, 3)
	GUICtrlSetData($combo_sentinels, "")

	for $i = 1 to $sentinel_names[0]
		GUICtrlSetData($combo_sentinels, $sentinel_names[$i], $default)
		GUICtrlSetFont($combo_sentinels, 8.5, 400, 0, $font_mono, 5)
	next
endfunc




; Applies the picked Sentinel as current and loads its values.
; Used when the Sentinel combo changes.
;
func SentinelComboSelected()

	debug("", @ScriptLineNumber, 3)
	debug("SentinelComboSelected()", @ScriptLineNumber, 3)

	local $selected = GUICtrlRead($combo_sentinels)
	if not $selected or not InArray($sentinel_names, $selected) then return false

	$current_sentinel = $selected
	debug("$current_sentinel: =>" & $current_sentinel & "<=", @ScriptLineNumber, 2)

	IniWrite($ini_path, $SENTINELS_SECTION, $SENTINEL_CURRENT_KEY, $current_sentinel)
	LoadSentinelTabValues()
	return true
endfunc




; Reload every Sentinels tab input for $current_sentinel.
;
; Reports unsaved Sentinel task edits without changing them. Reads the task
; inputs and saved task maps; returns true when either task input differs
; from its saved value. Used to keep outside refreshes from wiping edits.
func SentinelTabHasUnsavedEdits()
	if not $configeditor_open or $sentinel_names[0] = 0 or $current_sentinel = "" then return false
	if not InArray($sentinel_names, $current_sentinel) then return false
	if StringCompare(GUICtrlRead($input_sentinel_task), $sentinel_kinds[$current_sentinel] = $SENTINEL_KIND_FILE ? EffectiveSentinelFileTask($current_sentinel) : $sentinel_tasks[$current_sentinel], $STR_CASESENSE) <> 0 then return true
	return StringCompare(GUICtrlRead($input_sentinel_types_task), $current_sentinel_type_task, $STR_CASESENSE) <> 0
endfunc


func LoadSentinelTabValues()

	debug("", @ScriptLineNumber, 3)
	debug("LoadSentinelTabValues(" & $current_sentinel & ")", @ScriptLineNumber, 3)

	if $sentinel_names[0] = 0 then
		$tab_data_stale[$SENTINELS_TAB] = false
		return false
	endif

	LoadSentinel($current_sentinel)

	local $kind = $sentinel_kinds[$current_sentinel]
	GUICtrlSetState($menu_link_sentinel_task, $kind = $SENTINEL_KIND_FILE ? $GUI_ENABLE : $GUI_DISABLE)
	GUICtrlSetState($menu_link_sentinel_task, $kind = $SENTINEL_KIND_FILE and $sentinel_linked_tasks[$current_sentinel] <> "" ? $GUI_CHECKED : $GUI_UNCHECKED)
	local $path, $task_text, $icon_file, $icon_index = 0, $type_state, $rate_tip
	if $kind = $SENTINEL_KIND_FILE then
		$path = $sentinel_files[$current_sentinel]
		$task_text = "Sentinel File Task" & ($sentinel_linked_tasks[$current_sentinel] <> "" ? " [Linked]" : "") & ":"
		GUICtrlSetTip($input_sentinel_task, "Runs when the watched file changes. @WatchedFile is its full path.")
		GUICtrlSetData($input_sentinel_task, EffectiveSentinelFileTask($current_sentinel))
		$icon_file = @ScriptDir & "\Resources\Document.ico"
		if @Compiled then
			$icon_file = $icon_doc
			$icon_index = $icon_doc_index
		endif
		$type_state = $GUI_DISABLE
		$rate_tip = "Sentinels receive messages directly from Windows when there are changes to your watched file, reacting instantly." & _
				$MSG_LF & $SENTINEL_COMMON_RATE_TIP
	else
		$path = $sentinel_folders[$current_sentinel]
		$task_text = "Global Sentinel Task:"
		GUICtrlSetTip($input_sentinel_task, "Runs on unclassified files landing in this Sentinel folder.")
		GUICtrlSetData($input_sentinel_task, $sentinel_tasks[$current_sentinel])
		$icon_file = @ScriptDir & "\Resources\Folder.ico"
		if @Compiled then
			$icon_file = $icon_folder
			$icon_index = $icon_folder_index
		endif
		$type_state = $GUI_ENABLE
		$rate_tip = $SENTINEL_FOLDER_RATE_TIP
	endif
	GUICtrlSetData($label_sentinel_task, $task_text)
	local $task_pos = ControlGetPos($GUI_configeditor, "", $label_sentinel_task)
	if IsArray($task_pos) then GUICtrlSetPos($label_sentinel_task, $task_pos[0], $task_pos[1], _
		FitLabelWidth($label_sentinel_task, $task_text, $editor_width-$SENTINEL_TASK_INPUT_LEFT-$SENTINEL_DRAG_RIGHT_MARGIN), $task_pos[3])
	GUICtrlSetData($label_sentinel_path, "Sentinel " & $kind & ":")
	GUICtrlSetTip($input_sentinel_folder, "The " & StringLower($kind) & " this Sentinel watches.")
	GUICtrlSetTip($label_sentinel_rate, $rate_tip)
	GUICtrlSetTip($input_sentinel_rate, $rate_tip)
	local $show_path = $path
	if $kind = $SENTINEL_KIND_FILE then
		$show_path = SentinelDisplayFileList($path)
	elseif $show_path <> "" and FileExists($show_path) and not SentinelPathValid($show_path, $kind) then
		$show_path = ""
	endif
	GUICtrlSetData($input_sentinel_folder, TokenizeString($show_path))
	UpdateSentinelKindHover()
	GUICtrlSetImage($butt_choose_sentinel_folder, $icon_file, $icon_index, 0)

	local $path_ok = false
	if $kind = $SENTINEL_KIND_FILE then
		$path_ok = SentinelFileListValid($path)
	else
		$path_ok = SentinelPathValid($path, $kind)
	endif
	if $path_ok then
		GUICtrlSetBkColor($input_sentinel_folder, 0xFFFFFF)
	else
		GUICtrlSetBkColor($input_sentinel_folder, $warning_color)
	endif

	GUICtrlSetData($input_sentinel_rate, $sentinel_rates[$current_sentinel])
	GUICtrlSetData($input_sentinel_ignore, KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($current_sentinel, "ignore"), $SENTINEL_DEFAULT_IGNORE))

	SetSentinelToggleState()
	RefreshSentinelTypes($sentinel_current_types[$current_sentinel])
	GUICtrlSetState($label_sentinel_types, $type_state)
	GUICtrlSetState($label_sentinel_type_task, $type_state)
	GUICtrlSetState($combo_sentinel_types, $type_state)
	GUICtrlSetState($input_sentinel_types_task, $type_state)
	GUICtrlSetState($butt_insert_task_type, $type_state)
	GUICtrlSetState($butt_save_task_type, $type_state)
	GUICtrlSetState($label_sentinel_ignore, $type_state)
	GUICtrlSetState($input_sentinel_ignore, $type_state)
	GUICtrlSetState($label_sentinel_ignore, $kind = $SENTINEL_KIND_FILE ? $GUI_HIDE : $GUI_SHOW)
	GUICtrlSetState($input_sentinel_ignore, $kind = $SENTINEL_KIND_FILE ? $GUI_HIDE : $GUI_SHOW)
	GUICtrlSetState($butt_sentinel_email, $kind = $SENTINEL_KIND_FILE ? $GUI_SHOW : $GUI_HIDE)
	GUICtrlSetData($butt_sentinel_email, $SENTINEL_EMAIL_DIALOG_TITLE)
	$tab_data_stale[$SENTINELS_TAB] = false
endfunc


; Show the bright Sentinel kind icon on hover and the dim icon at rest.
; File Sentinels show a link label beside the type label.
;
func UpdateSentinelKindHover()
	if $current_sentinel = "" or $sentinel_names[0] = 0 then return
	local $kind = $sentinel_kinds[$current_sentinel]
	local $icon_file, $icon_index = 0
	if $sentinel_kind_hover then
		$icon_file = $kind = $SENTINEL_KIND_FILE ? $icon_doc : $icon_folder
		$icon_index = $kind = $SENTINEL_KIND_FILE ? $icon_doc_index : $icon_folder_index
	else
		$icon_file = @Compiled ? @ScriptFullPath : @ScriptDir & ($kind = $SENTINEL_KIND_FILE ? "\Resources\DocumentDim.ico" : "\Resources\FolderDim.ico")
		if @Compiled then $icon_index = $kind = $SENTINEL_KIND_FILE ? $SENTINEL_KIND_FILE_DIM_INDEX : $SENTINEL_KIND_FOLDER_DIM_INDEX
	endif
	GUICtrlSetImage($icon_sentinel_kind, $icon_file, $icon_index)
	local $type_text = " [" & $kind & " Type]"
	GUICtrlSetData($label_sentinel_kind, $type_text)
	local $type_pos = ControlGetPos($GUI_configeditor, "", $label_sentinel_kind)
	local $first_gap = Int($SENTINEL_LINK_LABEL_GAP/2)
	local $type_width = $kind = $SENTINEL_KIND_FILE ? FitLabelWidth($label_sentinel_kind, $type_text, $SENTINEL_KIND_TYPE_WIDTH, $first_gap) : $SENTINEL_KIND_TYPE_WIDTH
	if IsArray($type_pos) then GUICtrlSetPos($label_sentinel_kind, $type_pos[0], $type_pos[1], $type_width, $type_pos[3])
	local $link_text = $sentinel_linked_tasks[$current_sentinel] <> "" ? "[Linked]" : "[Not Linked]"
	GUICtrlSetData($label_sentinel_linked, $link_text)
	local $link_pos = ControlGetPos($GUI_configeditor, "", $label_sentinel_linked)
	if IsArray($link_pos) and IsArray($type_pos) then GUICtrlSetPos($label_sentinel_linked, $type_pos[0]+$type_width, $link_pos[1], _
		FitLabelWidth($label_sentinel_linked, $link_text, $SENTINEL_LINK_LABEL_WIDTH, $SENTINEL_LINK_LABEL_GAP-$first_gap), $link_pos[3])
	GUICtrlSetTip($label_sentinel_linked, $sentinel_linked_tasks[$current_sentinel] <> "" ? _
		"Edit the File Sentinels sharing this Task." : "Choose File Sentinels to link to this Task.")
	if $sentinel_kind_hover then
		GUICtrlSetState($label_sentinel_kind, $GUI_SHOW)
	else
		GUICtrlSetState($label_sentinel_kind, $GUI_HIDE)
	endif
	if $sentinel_kind_hover and $kind = $SENTINEL_KIND_FILE then
		GUICtrlSetState($label_sentinel_linked, $GUI_SHOW)
	else
		GUICtrlSetState($label_sentinel_linked, $GUI_HIDE)
	endif
endfunc


; Identifies movable Options titles with the Windows hand cursor.
; Takes the WM_SETCURSOR window; reads the active tab, editor window, Options
; title geometry and drag state. Also refreshes Sentinel kind hover controls.
; Returns 1 after setting the hand over an eligible title or during its drag;
; otherwise GUI_RUNDEFMSG leaves cursor selection to Windows. Writes no prefs.
func ConfigEditorCursorEvent($hWnd)
	if $hWnd <> $GUI_configeditor then return $GUI_RUNDEFMSG
	SentinelKindMouseMove()
	if $current_tab = $OPTIONS_TAB and WinActive($GUI_configeditor) then
		local $cursor = GUIGetCursorInfo($GUI_configeditor)
		if IsArray($cursor) then
			local $title = OptionGroupTitleAt($cursor[0], $cursor[1])
			if $option_drag_block or ($title and (not $cursor[4] or InArray($option_group_controls, $cursor[4]))) then
				_WinAPI_SetCursor(_WinAPI_LoadCursor(0, $IDC_HAND))
				return 1
			endif
		endif
	endif
	return $GUI_RUNDEFMSG
endfunc


; Update the Sentinel kind controls when Windows reports pointer movement.
; Hidden labels can be entered from any side.
;
func SentinelKindMouseMove()
	if not $sentinel_mouse_tracked then $sentinel_mouse_tracked = _WinAPI_TrackMouseEvent($GUI_configeditor, $TME_LEAVE)
	local $hover = false
	if $current_tab = $SENTINELS_TAB and $sentinel_names[0] > 0 and $current_sentinel <> "" and WinActive($GUI_configeditor) then
		local $cursor = GUIGetCursorInfo($GUI_configeditor)
		local $combo_pos = ControlGetPos($GUI_configeditor, "", $combo_sentinels)
		local $icon_pos = ControlGetPos($GUI_configeditor, "", $icon_sentinel_kind)
		local $type_pos = ControlGetPos($GUI_configeditor, "", $label_sentinel_kind)
		local $link_pos = ControlGetPos($GUI_configeditor, "", $label_sentinel_linked)
		if IsArray($cursor) and IsArray($combo_pos) and IsArray($icon_pos) and IsArray($type_pos) and IsArray($link_pos) then
			local $label_width = $sentinel_kinds[$current_sentinel] = $SENTINEL_KIND_FILE ? $type_pos[2]+$link_pos[2] : $type_pos[2]
			$hover = ($cursor[0] >= $combo_pos[0] and $cursor[0] < $combo_pos[0]+$combo_pos[2] and _
				$cursor[1] >= $combo_pos[1] and $cursor[1] < $combo_pos[1]+$combo_pos[3]) or _
				($cursor[0] >= $icon_pos[0] and $cursor[0] < $icon_pos[0]+$icon_pos[2]+$label_width and _
				$cursor[1] >= $icon_pos[1]-$SENTINEL_KIND_HOVER_MARGIN and _
				$cursor[1] < $icon_pos[1]+$icon_pos[3]+$SENTINEL_KIND_HOVER_MARGIN)
		endif
	endif
	if $hover = $sentinel_kind_hover then
		if not $hover then
			GUICtrlSetState($label_sentinel_kind, $GUI_HIDE)
			GUICtrlSetState($label_sentinel_linked, $GUI_HIDE)
		endif
		return
	endif
	$sentinel_kind_hover = $hover
	UpdateSentinelKindHover()
endfunc


; Hide the Sentinel kind labels when the pointer leaves the Config Editor.
; Windows can also report leaving its parent window on entry to a control.
;
func SentinelKindMouseLeave($hWnd)
	if $hWnd <> $GUI_configeditor then return $GUI_RUNDEFMSG
	$sentinel_mouse_tracked = false
	local $cursor = MouseGetPos()
	local $window = WinGetPos($GUI_configeditor)
	if IsArray($cursor) and IsArray($window) then
		if $cursor[0] >= $window[0] and $cursor[0] < $window[0]+$window[2] and _
				$cursor[1] >= $window[1] and $cursor[1] < $window[1]+$window[3] then return $GUI_RUNDEFMSG
	endif
	if $sentinel_kind_hover then
		$sentinel_kind_hover = false
		UpdateSentinelKindHover()
	endif
	return $GUI_RUNDEFMSG
endfunc


; Switch to the other Sentinel kind when its target and task are saved.
; Otherwise open the setup dialog; Cancel keeps the current kind.
;
func SwitchSentinelKind()
	if $sentinel_names[0] = 0 then return false
	local $name = $current_sentinel
	local $kind = $sentinel_kinds[$name] = $SENTINEL_KIND_FILE ? $SENTINEL_KIND_FOLDER : $SENTINEL_KIND_FILE
	local $path = $kind = $SENTINEL_KIND_FILE ? $sentinel_files[$name] : $sentinel_folders[$name]
	local $task = $kind = $SENTINEL_KIND_FILE ? EffectiveSentinelFileTask($name) : $sentinel_tasks[$name]
	if $kind = $SENTINEL_KIND_FILE then
		$path = SentinelDisplayFileList($path)
	elseif $path <> "" and FileExists($path) and not SentinelPathValid($path, $kind) then
		$path = ""
	endif
	if $kind = $SENTINEL_KIND_FOLDER and $path = "" and $task = "Ignore()" then $task = ""
	if $path = "" or $task = "" then
		local $ignore = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, "ignore"), $SENTINEL_DEFAULT_IGNORE)
		local $type_list = $sentinel_type_lists[$name]
		local $with_groups = $type_list[0] > 1
		if not NewSentinelDialog($name, $path, $sentinel_rates[$name], $ignore, $task, $with_groups, $kind, true) then return false
	else
		$sentinel_kinds[$name] = $kind
		IniWrite($ini_path, $SENTINELS_SECTION, SentinelKey($name, "kind"), $kind)
	endif
	if $sentinel_kinds[$name] = $SENTINEL_KIND_FOLDER and $sentinel_linked_tasks[$name] <> "" then
		local $old_link = $sentinel_linked_tasks[$name]
		IniWrite($ini_path, $SENTINELS_SECTION, SentinelKey($name, "linked_task"), "")
		$sentinel_linked_tasks[$name] = ""
		CleanupLinkedSentinelTask($old_link)
	endif
	LoadSentinelTabValues()
	return true
endfunc





; Prompts for a cleaned name and creates a Sentinel with defaults.
; Used by the Sentinel create button.
;
func CreateSentinel()

	debug("", @ScriptLineNumber, 3)
	debug("CreateSentinel()", @ScriptLineNumber, 3)

	local $created = NewSentinelDialog("", "", "", "", "")
	if not $created then return SetError(@Error, 0, false)
	SelectSentinel($created)
	return true
endfunc



; Show this Sentinel in the Sentinels tab, e.g. after NewSentinel().
;
func SelectSentinel($name)
	$current_sentinel = $name
	IniWrite($ini_path, $SENTINELS_SECTION, $SENTINEL_CURRENT_KEY, $current_sentinel)
	BuildSentinelsCombo($current_sentinel)
	SetSentinelsTabState()
	LoadSentinelTabValues()
	return true
endfunc


; Clone the selected Sentinel's settings into the New Sentinel dialog.
; The original settings are read before the dialog and saved under the new
; name only after OK creates it. The watched path must be chosen separately.
;
func MenuCloneSentinel()
	local $source_name = $current_sentinel
	if $source_name = "" then return false
	local $source_settings = KeyBindIniReadSection($ini_path, $SENTINELS_SECTION)
	local $kind = $sentinel_kinds[$source_name]
	local $task = $kind = $SENTINEL_KIND_FILE ? EffectiveSentinelFileTask($source_name) : $sentinel_tasks[$source_name]
	local $ignore = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($source_name, "ignore"), $SENTINEL_DEFAULT_IGNORE)
	local $type_list = $sentinel_type_lists[$source_name]
	local $created = NewSentinelDialog($source_name & "_2", "", $sentinel_rates[$source_name], $ignore, $task, $type_list[0] > 1, $kind, false, $source_name)
	if not $created then return false

	local $source_prefix = StringLower(SentinelKey($source_name, ""))
	local $target_prefix = SentinelKey($created, "")
	local $pause_prefix = "pause_"
	if IsArray($source_settings) then
		for $i = 1 to $source_settings[0][0]
			if StringLeft(StringLower($source_settings[$i][0]), StringLen($source_prefix)) <> $source_prefix then continueloop
			local $field = StringTrimLeft($source_settings[$i][0], StringLen($source_prefix))
			if $field = "folder" or $field = "file" or $field = "linked_task" or StringLeft($field, StringLen($pause_prefix)) = $pause_prefix then continueloop
			local $target_key = $target_prefix & $field
			if $field = "mask" or $field = "current_type" then
				IniWrite($ini_path, $SENTINELS_SECTION, $target_key, $source_settings[$i][1])
				continueloop
			endif
			if KeyBindIniRead($ini_path, $SENTINELS_SECTION, $target_key, Chr(1)) = Chr(1) then _
				IniWrite($ini_path, $SENTINELS_SECTION, $target_key, $source_settings[$i][1])
		next
	endif
	SelectSentinel($created)
	return true
endfunc


; Return the first unused linked Task key.
; Empty entries can be reused after their final member is unlinked or removed.
;
func NextLinkedSentinelTaskKey()
	local $number = 1
	while true
		local $key = "linked_task_" & $number
		if KeyBindIniRead($ini_path, $SENTINELS_SECTION, $key, "") = "" then
			local $in_use = false
			for $i = 1 to $sentinel_names[0]
				if $sentinel_linked_tasks[$sentinel_names[$i]] = $key then $in_use = true
			next
			if not $in_use then return $key
		endif
		$number += 1
	wend
endfunc


; Clears a shared File task and final member link atomically when fewer than two
; members remain. Takes the link key; reads current names, links and ini_path.
; Returns false when no cleanup is needed or the write fails, otherwise reloads
; task preferences and returns true. Individual tasks remain available after
; unlinking.
func CleanupLinkedSentinelTask($link)
	local $changes[]
	CleanLinkedSentinelChanges($link, $changes)
	if UBound(MapKeys($changes)) = 0 then return false
	if not SaveIniSectionChanges($SENTINELS_SECTION, $changes) then return false
	for $i = 1 to $sentinel_names[0]
		LoadSentinel($sentinel_names[$i])
	next
	return true
endfunc


; Return the File Sentinels sharing this Sentinel's Task, excluding itself.
; The returned map is empty when the Sentinel has no link.
;
func LinkedSentinelTaskMembers($source_name, $link)
	local $selected[]
	if $link = "" then return $selected
	for $i = 1 to $sentinel_names[0]
		local $name = $sentinel_names[$i]
		if $name <> $source_name and $sentinel_kinds[$name] = $SENTINEL_KIND_FILE and $sentinel_linked_tasks[$name] = $link then _
			$selected[$name] = true
	next
	return $selected
endfunc


; Let the user choose File Sentinels and a shared Task without writing either.
; Current group members can be removed; other groups show their members.
; An unlinked Sentinel can join one existing group. Returns true on OK.
;
func ChooseSentinelTaskLinks($source_name, $source_task, byref $link, $parent, $task_input, byref $selected, byref $task, byref $copy_state)
	local $individual_task = $source_task
	local $boxes[]
	local $linked_boxes[]
	local $copy_targets[]
	local $group_links[]
	local $seen_groups[]
	local $join_link = ""
	if $link = "" then
		for $selected_name in MapKeys($selected)
			if $sentinel_linked_tasks[$selected_name] <> "" then $join_link = $sentinel_linked_tasks[$selected_name]
		next
	endif
	local $other_count = 0
	local $has_group = false, $has_sentinel = false
	for $i = 1 to $sentinel_names[0]
		local $name = $sentinel_names[$i]
		if $name = $source_name or $sentinel_kinds[$name] <> $SENTINEL_KIND_FILE then continueloop
		local $other_link = $sentinel_linked_tasks[$name]
		if $other_link <> "" and $other_link <> $link then
			if MapExists($seen_groups, $other_link) then continueloop
			$seen_groups[$other_link] = true
			$has_group = true
		else
			$has_sentinel = true
		endif
		$other_count += 1
	next
	if $other_count = 0 then return false
	local $join_target = $has_group ? ($has_sentinel ? "Sentinel or Sentinels group" : "Sentinels group") : "Sentinel"

	local const $DIALOG_WIDTH = 430
	local const $ROW_HEIGHT = 25
	local const $DIALOG_TITLE = "Edit Linked Sentinels"
	local $dialog_pos = DialogRecallPos($DIALOG_TITLE, $ini_path, $my_name)
	if MapExists($copy_state, "owner") then
		if $copy_state["owner"] <> $source_name then $copy_state["source"] = ""
	else
		$copy_state["source"] = ""
	endif
	$copy_state["owner"] = $source_name
	local $previous_event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $previous_coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $dialog_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $dialog_ratio = $dialog_face[1]/8.5
	local $dialog = GUICreate($DIALOG_TITLE, Int(($DIALOG_WIDTH)*$dialog_ratio), Int((155+$other_count*$ROW_HEIGHT)*$dialog_ratio), $dialog_pos[0], $dialog_pos[1], _
		BitOr($WS_CAPTION, $WS_POPUP, $WS_SYSMENU), $WS_EX_TOPMOST, $parent)
	GUISetFont($dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0], $dialog)
	GUICtrlCreateLabel(($source_name <> "" ? $source_name : "This Sentinel") & " Link Status:", Int((15)*$dialog_ratio), Int((10)*$dialog_ratio), Int((400)*$dialog_ratio), Int((20)*$dialog_ratio))
	GUICtrlSetTip(-1, "The Sentinel whose Task links you are editing.")
	GUICtrlCreateLabel($link = "" ? "Select a " & $join_target & " to link to:" : _
		"Checked means a Sentinel is linked to this Sentinel." & @LF & "Leave Group removes only this Sentinel from the linked group.", Int((15)*$dialog_ratio), Int((35)*$dialog_ratio), Int((400)*$dialog_ratio), Int((36)*$dialog_ratio))
	GUICtrlSetTip(-1, "Save Links applies the checked selections.")
	GUICtrlCreateGroup($link = "" ? "Join:" : "Linked Sentinels:", Int((12)*$dialog_ratio), Int((74)*$dialog_ratio), Int(($DIALOG_WIDTH-24)*$dialog_ratio), Int((38+$other_count*$ROW_HEIGHT)*$dialog_ratio))
	GUICtrlSetTip(-1, $link = "" ? "Choose one linked group or any unlinked Sentinels." : "Checked Sentinels share this Task.")
	local $listed_groups[]
	local $row = 0
	for $i = 1 to $sentinel_names[0]
		$name = $sentinel_names[$i]
		if $name = $source_name or $sentinel_kinds[$name] <> $SENTINEL_KIND_FILE then continueloop
		local $row_text = $name
		local $copy_tip = "Copy this Sentinel's Task; click again to restore your Task."
		if $sentinel_linked_tasks[$name] <> "" and $sentinel_linked_tasks[$name] <> $link then
			local $group_key = $sentinel_linked_tasks[$name]
			if MapExists($listed_groups, $group_key) then continueloop
			$listed_groups[$group_key] = true
			local $group_members = "Members:" & @LF & $name
			for $member_index = 1 to $sentinel_names[0]
				local $member = $sentinel_names[$member_index]
				if $member <> $name and $sentinel_linked_tasks[$member] = $group_key then $group_members &= @LF & $member
			next
			if $link = "" then
				$row_text &= " (group)"
				$linked_boxes[$name] = GUICtrlCreateCheckbox($row_text, Int((25)*$dialog_ratio), Int((98+$row*$ROW_HEIGHT)*$dialog_ratio), Int(($SENTINEL_LINK_CHECKBOX_MAX_WIDTH)*$dialog_ratio), Int((20)*$dialog_ratio))
				$boxes[$name] = $linked_boxes[$name]
				$group_links[$name] = $group_key
				if $join_link <> "" and $join_link <> $group_key then GUICtrlSetState(-1, $GUI_DISABLE)
				if $join_link = $group_key then GUICtrlSetState(-1, $GUI_CHECKED)
				GUICtrlSetTip(-1, "Check to link to (share a Task with) this Group" & @LF & $group_members)
			else
				GUICtrlCreateLabel($name & " (other group)", Int((25)*$dialog_ratio), Int((98+$row*$ROW_HEIGHT)*$dialog_ratio), Int((280)*$dialog_ratio), Int((20)*$dialog_ratio))
				GUICtrlSetTip(-1, "This group is linked separately." & @LF & $group_members)
			endif
			$copy_tip = "Copy this group's Task; click again to restore your Task." & @LF & $group_members
		else
			$boxes[$name] = GUICtrlCreateCheckbox($name, Int((25)*$dialog_ratio), Int((98+$row*$ROW_HEIGHT)*$dialog_ratio), Int(($SENTINEL_LINK_CHECKBOX_MAX_WIDTH)*$dialog_ratio), Int((20)*$dialog_ratio))
			if MapExists($selected, $name) then GUICtrlSetState(-1, $GUI_CHECKED)
			GUICtrlSetTip(-1, $link = "" ? "Check to link to (share a Task with) this Sentinel" : _
				"Checked = Linked to (shares a Task with) " & $name)
		endif
		if MapExists($boxes, $name) then GUICtrlSetPos($boxes[$name], Int(25*$dialog_ratio), Int((98+$row*$ROW_HEIGHT)*$dialog_ratio), _
			FitLabelWidth($boxes[$name], $row_text, Int($SENTINEL_LINK_CHECKBOX_MAX_WIDTH*$dialog_ratio)-$SENTINEL_LINK_CHECKBOX_GLYPH_WIDTH)+$SENTINEL_LINK_CHECKBOX_GLYPH_WIDTH, Int(20*$dialog_ratio))
		$copy_targets[$name] = GUICtrlCreateLabel("Copy Task", Int((320)*$dialog_ratio), Int((98+$row*$ROW_HEIGHT)*$dialog_ratio), Int((80)*$dialog_ratio), Int((20)*$dialog_ratio), $SS_NOTIFY)
		GUICtrlSetBkColor(-1, $GUI_BKCOLOR_TRANSPARENT)
		GUICtrlSetColor(-1, $SENTINEL_LINK_UNAVAILABLE_COLOR)
		GUICtrlSetTip(-1, $copy_tip)
		$row += 1
	next
	local $button_leave = 0
	if $link <> "" then
		$button_leave = GUICtrlCreateButton("Leave Group", Int((15)*$dialog_ratio), Int((119+$other_count*$ROW_HEIGHT)*$dialog_ratio), Int((105)*$dialog_ratio), Int((24)*$dialog_ratio))
		GUICtrlSetTip(-1, "Remove only this Sentinel from its linked group; the others stay linked.")
	endif
	local $button_cancel = GUICtrlCreateButton("Cancel", Int((250)*$dialog_ratio), Int((119+$other_count*$ROW_HEIGHT)*$dialog_ratio), Int((75)*$dialog_ratio), Int((24)*$dialog_ratio))
	GUICtrlSetTip(-1, "Close without changing Task links.")
	local $button_ok = GUICtrlCreateButton("Save Links", Int((335)*$dialog_ratio), Int((119+$other_count*$ROW_HEIGHT)*$dialog_ratio), Int((80)*$dialog_ratio), Int((24)*$dialog_ratio), $BS_DEFPUSHBUTTON)
	GUICtrlSetTip(-1, "Apply the checked Task links.")
	GUISetState(@SW_SHOW, $dialog)
	local $restart_hooks = DialogHooksSuspend()
	local $accepted = false
	local $leave = false
	local $copy_names = MapKeys($copy_targets)

	while true
		Sleep(25)
		local $message = GUIGetMsg()
		if $message = $GUI_EVENT_CLOSE or $message = $button_cancel then exitloop
		if $message = $button_ok then
			$accepted = true
			exitloop
		endif
		if $link <> "" and $message = $button_leave then
			$accepted = true
			$leave = true
			exitloop
		endif
		for $name in $copy_names
			if $message <> $copy_targets[$name] then continueloop
			$source_task = ToggleSentinelTaskCopy($name, GUICtrlRead($task_input), EffectiveSentinelFileTask($name), $copy_state)
			$task = $source_task
			GUICtrlSetData($task_input, $source_task)
			exitloop
		next
		for $name in MapKeys($linked_boxes)
			if $message <> $linked_boxes[$name] then continueloop
			$join_link = BitAND(GUICtrlRead($linked_boxes[$name]), $GUI_CHECKED) = $GUI_CHECKED ? $group_links[$name] : ""
			for $other_name in MapKeys($linked_boxes)
				if $join_link = "" then
					GUICtrlSetState($linked_boxes[$other_name], $GUI_UNCHECKED)
					GUICtrlSetState($linked_boxes[$other_name], $GUI_ENABLE)
				elseif $group_links[$other_name] = $join_link then
					GUICtrlSetState($linked_boxes[$other_name], $GUI_CHECKED)
				else
					GUICtrlSetState($linked_boxes[$other_name], $GUI_UNCHECKED)
					GUICtrlSetState($linked_boxes[$other_name], $GUI_DISABLE)
				endif
			next
			exitloop
		next
	wend

	local $picked[]

	if $accepted and not $leave then
		for $i = 1 to $sentinel_names[0]
			$name = $sentinel_names[$i]
			if not MapExists($boxes, $name) then continueloop
			if BitAND(GUICtrlRead($boxes[$name]), $GUI_CHECKED) <> $GUI_CHECKED then continueloop
			$picked[$name] = true
			if not MapExists($group_links, $name) then continueloop
			for $member_index = 1 to $sentinel_names[0]
				local $group_member = $sentinel_names[$member_index]
				if $sentinel_linked_tasks[$group_member] = $group_links[$name] then $picked[$group_member] = true
			next
		next
	endif

	DialogSavePos($DIALOG_TITLE, WinGetPos($dialog), $ini_path, $my_name)
	GUIDelete($dialog)
	AutoItSetOption("GUIOnEventMode", $previous_event_mode)
	AutoItSetOption("GUICoordMode", $previous_coord_mode)
	DialogHooksResume($restart_hooks)
	if not $accepted then return false
	local $target_link = $link <> "" ? $link : $join_link

	if $target_link <> "" and UBound(MapKeys($picked)) > 0 then
		$selected = $picked
		$task = $link <> "" ? $source_task : KeyBindIniRead($ini_path, $SENTINELS_SECTION, $target_link, "")
		$copy_state["individual_task"] = $individual_task
		$copy_state["leave"] = $leave
		$link = $target_link
		return true
	endif

	local $names[1] = [0]
	local $tasks[1] = [0]
	if $source_task <> "" then
		ArrayAdd($names, $source_name <> "" ? $source_name : "This Sentinel")
		ArrayAdd($tasks, $source_task)
	endif
	local $selected_names = MapKeys($picked)
	for $name in $selected_names
		ArrayAdd($names, $name, true)
		ArrayAdd($tasks, EffectiveSentinelFileTask($name))
	next

	local $chosen_task = $source_task
	if $names[0] > 0 then $chosen_task = $tasks[1]
	local $different = false

	for $i = 2 to $names[0]
		if not ($tasks[$i] == $chosen_task) then $different = true
	next

	if $different then
		local $choices[$names[0]+1]
		$choices[0] = $names[0]
		for $i = 1 to $names[0]
			$choices[$i] = $names[$i]
		next
		local $chosen = UserDialog("Choose Master Task", "Which Sentinel's Task should become the shared Task?", $choices, default, default, 0, _
			true, false, true, $HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, $ini_path, $my_name, true, true, "shell32.dll", -237, $parent, 1)
		if $chosen < 1 or $chosen > $names[0] then return false
		$chosen_task = $tasks[$chosen]
	endif

	$selected = $picked
	$task = $chosen_task
	$copy_state["leave"] = $leave
	if $link = "" then $link = $join_link

	return true
endfunc



; Toggle a copied File Sentinel Task against the text that preceded it.
; Editing the input between clicks makes that text the next restore value.
;
func ToggleSentinelTaskCopy($source_name, $current_task, $copied_task, byref $copy_state)
	if MapExists($copy_state, "source") and MapExists($copy_state, "copied") then
		if $copy_state["source"] = $source_name and $current_task == $copy_state["copied"] then
			$copy_state["source"] = ""
			return $copy_state["previous"]
		endif
	endif
	$copy_state["source"] = $source_name
	$copy_state["previous"] = $current_task
	$copy_state["copied"] = $copied_task
	return $copied_task
endfunc


; Saves a linked File Sentinel task and membership together for the existing
; GUI. Takes source, selected-member map, task and optional join/leave choices;
; reads current Sentinel maps. Returns false when planning or atomic persistence
; fails, otherwise reloads member preferences and returns true. Individual tasks
; are preserved. SentinelControl uses the same change builder before its own
; runtime refresh.
func ApplyLinkedSentinelTask($source_name, $selected, $task, $join_link="", $leave=false)
	local $changes = LinkedSentinelTaskChanges($source_name, $selected, $task, $join_link, $leave)
	if not IsMap($changes) then return false
	if not SaveIniSectionChanges($SENTINELS_SECTION, $changes) then return false
	for $i = 1 to $sentinel_names[0]
		LoadSentinel($sentinel_names[$i])
	next
	return true
endfunc


; Open the shared link chooser for the selected File Sentinel and apply it.
;
func MenuLinkSentinelTask()
	local $source_name = $current_sentinel
	if $source_name = "" or $sentinel_kinds[$source_name] <> $SENTINEL_KIND_FILE then return false
	local $link = $sentinel_linked_tasks[$source_name]
	local $selected = LinkedSentinelTaskMembers($source_name, $link)
	local $current_task = GUICtrlRead($input_sentinel_task)
	local $task = $current_task
	local $copy_state[]
	if not ChooseSentinelTaskLinks($source_name, $task, $link, $GUI_configeditor, $input_sentinel_task, $selected, $task, $copy_state) then return false
	if $sentinel_linked_tasks[$source_name] = "" and $link <> "" then
		if not SaveSentinelFileTask($source_name, $copy_state["individual_task"]) then return false
	endif
	if not ApplyLinkedSentinelTask($source_name, $selected, $task, $link, $copy_state["leave"]) then return false
	LoadSentinelTabValues()
	return true
endfunc


; Grey out every Sentinels tab control below the selector when no Sentinel
; exists, and clear the inputs. The selector and Create stay live.
; Re-enables everything once a sentinel exists.
func SetSentinelsTabState()
	local $state = $GUI_DISABLE
	if $sentinel_names[0] > 0 then $state = $GUI_ENABLE
	GUICtrlSetState($check_do_sentinel, $state)
	$sentinel_kind_hover = false
	GUICtrlSetState($icon_sentinel_kind, $state)
	GUICtrlSetState($icon_sentinel_kind, $sentinel_names[0] > 0 ? $GUI_SHOW : $GUI_HIDE)
	GUICtrlSetState($label_sentinel_kind, $GUI_HIDE)
	GUICtrlSetState($label_sentinel_linked, $GUI_HIDE)
	if $sentinel_names[0] > 0 then UpdateSentinelKindHover()
	GUICtrlSetState($input_sentinel_folder, $state)
	GUICtrlSetState($butt_choose_sentinel_folder, $state)
	GUICtrlSetState($butt_sentinel_email, $state)
	if $sentinel_names[0] = 0 then GUICtrlSetState($butt_sentinel_email, $GUI_HIDE)
	GUICtrlSetState($input_sentinel_rate, $state)
	GUICtrlSetState($label_sentinel_ignore, $state)
	GUICtrlSetState($input_sentinel_ignore, $state)
	GUICtrlSetState($input_sentinel_task, $state)
	GUICtrlSetState($butt_insert_task_global, $state)
	GUICtrlSetState($butt_save_task_global, $state)
	GUICtrlSetState($label_sentinel_types, $state)
	GUICtrlSetState($label_sentinel_type_task, $state)
	GUICtrlSetState($combo_sentinel_types, $state)
	GUICtrlSetState($input_sentinel_types_task, $state)
	GUICtrlSetState($butt_insert_task_type, $state)
	GUICtrlSetState($butt_save_task_type, $state)
	GUICtrlSetState($butt_sentinel_add_keys, $state)
	GUICtrlSetState($butt_sentinel_fix, $state)
	GUICtrlSetState($label_sentinel_paused, $state)
	if $sentinel_names[0] = 0 then
		GUICtrlSetData($input_sentinel_folder, "")
		GUICtrlSetData($input_sentinel_rate, "")
		GUICtrlSetData($input_sentinel_ignore, "")
		GUICtrlSetData($input_sentinel_task, "")
		GUICtrlSetData($combo_sentinel_types, "")
		GUICtrlSetData($input_sentinel_types_task, "")
		GUICtrlSetState($butt_sentinel_fix, $GUI_HIDE)
		GUICtrlSetState($label_sentinel_paused, $GUI_HIDE)
		SetSentinelToggleState()
	endif
	return true
endfunc




; Collects confirmation or a new name for the selected Sentinel editor
; operation. Reads current_sentinel and the existing dialog controls; returns
; false on cancellation or invalid input. After confirmation calls
; SentinelControl for the atomic write and runtime refresh, returning its
; result. Prompts remain confined to this GUI caller.
func MenuRenameSentinel()

	debug("", @ScriptLineNumber, 3)
	debug("MenuRenameSentinel()", @ScriptLineNumber, 3)

	local $old_name = $current_sentinel
	if not $old_name then return false

	local $new_name = CorzFancyInputBox("Rename Sentinel", _
		"Enter a new name for the ''" & $old_name & "'' Sentinel..", _
		$old_name, "", $SENTINEL_NAME_DIALOG_WIDTH, default, -1, 1, 0, $GUI_configeditor)
	if @Error then return false
	debug("$new_name: =>" & $new_name & "<=", @ScriptLineNumber, 2)
	$new_name = CleanSentinelName($new_name)
	if not $new_name then return SetError(1, 0, "Invalid Sentinel Name")
	if $new_name = $old_name then return false

	GetSentinelNames()
	if InArray($sentinel_names, $new_name) then return SetError(2, 0, "Sentinel Exists")

	return SentinelControl("SentinelControl(edit|" & $old_name & "|name=" & $new_name & ")")
endfunc




; Collects confirmation or a new name for the selected Sentinel editor
; operation. Reads current_sentinel and the existing dialog controls; returns
; false on cancellation or invalid input. After confirmation calls
; SentinelControl for the atomic write and runtime refresh, returning its
; result. Prompts remain confined to this GUI caller.
func RemoveSentinel()

	debug("", @ScriptLineNumber, 3)
	debug("RemoveSentinel()", @ScriptLineNumber, 3)

	local $old_name = $current_sentinel
	debug("Removing Sentinel: =>" & $old_name & "<=", @ScriptLineNumber, 2)

	if $sentinel_names[0] = 0 or $old_name = "" then return false

	local $remove_choices[3] = [2, "Yes. Do it!", "No. Stop!"]
	local $remove = UserDialog("Remove Sentinel?", _
		"Are you absolutely sure you want to remove the ''" & $old_name & _
		"'' Sentinel?" & $MSG_LF & $MSG_LF & _
		"You will lose all settings for this Sentinel, including its watched location and associated tasks." & $MSG_LF & $MSG_LF & _
		"Really remove it?                             ", _
		$remove_choices, default, default, 0, true, false, true, $HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, _
												$ini_path, $my_name, true, true, "shell32.dll", -237, $GUI_configeditor, 2)

	if $remove <> 1 then return false
	return SentinelControl("SentinelControl(delete|" & $old_name & ")")
endfunc




; Fills the file-type group combo for the current Sentinel.
; Used when the Sentinel tab loads and changes.
;
func BuildSentinelTypesCombo($default)
	debug("", @ScriptLineNumber, 3)
	debug("BuildSentinelTypesCombo(" & $default & ")", @ScriptLineNumber, 3)
	GUICtrlSetData($combo_sentinel_types, "")
	local $type_list = $sentinel_type_lists[$current_sentinel]

	if IsArray($type_list) and $type_list[0] then
		for $i = 1 to $type_list[0]
			GUICtrlSetData($combo_sentinel_types, SimpleProper($type_list[$i]), $default)
			GUICtrlSetFont($combo_sentinel_types, 8.5, 400, 0, $font_mono, 5)
		next
	endif
endfunc




; Applies the picked file-type group and saves it as current.
; Used when the type combo changes.
;
func SentinelTypesComboSelected()

	debug("", @ScriptLineNumber, 3)
	debug("SentinelTypesComboSelected()", @ScriptLineNumber, 3)

	if $sentinel_names[0] = 0 then return false

	local $selected = GUICtrlRead($combo_sentinel_types)
	debug("$selected: =>" & $selected & "<=", @ScriptLineNumber, 2)

	$sentinel_current_types[$current_sentinel] = $selected
	IniWrite($ini_path, $SENTINELS_SECTION, SentinelKey($current_sentinel, "current_type"), $selected)

	local $type_list = $sentinel_type_lists[$current_sentinel]
	for $i = 1 to $type_list[0]
		if $type_list[$i] = $selected then
			$current_sentinel_type_task = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($current_sentinel, "task_" & $type_list[$i]), "")
			GUICtrlSetData($input_sentinel_types_task, $current_sentinel_type_task)
		endif
	next

	RefreshSentinelPauseUI()
	RefreshSentinelExtensionsLabel()
endfunc




; Shows the selected file type group's extensions beside the File
; Type Groups label, greyed like the version readout. Commas in the
; stored list display as spaces.
;
func RefreshSentinelExtensionsLabel()
	if $sentinel_names[0] = 0 then return false
	local $text = ""
	local $raw = SentinelSelectedRawGroup()
	if $raw <> "" then
		local $extensions = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($current_sentinel, $raw), "")
		local $parts = StringSplit($extensions, ",", $STR_ENTIRESPLIT)
		for $i = 1 to $parts[0]
			$parts[$i] = StringStripWS($parts[$i], $STR_STRIP_ENDS)
			if $parts[$i] <> "" then
				if $text <> "" then $text &= " "
				$text &= $parts[$i]
			endif
		next
	endif
	GUICtrlSetData($label_sentinel_extensions, $text)
	return true
endfunc




; The raw file type group behind the types combo's display text.
;
func SentinelSelectedRawGroup()
	if $sentinel_names[0] = 0 then return ""
	local $selected = GUICtrlRead($combo_sentinel_types)
	local $type_list = $sentinel_type_lists[$current_sentinel]
	for $i = 1 to $type_list[0]
		if SimpleProper($type_list[$i]) = $selected then return $type_list[$i]
	next
	return ""
endfunc




; Show the [PAUSED] label and Fix button only while the selected file
; type group is paused.
;
func RefreshSentinelPauseUI()
	if $sentinel_names[0] = 0 then return false
	local $raw = SentinelSelectedRawGroup()
	if $raw <> "" and SentinelGroupDisabled($current_sentinel, $raw) then
		GUICtrlSetState($label_sentinel_paused, $GUI_SHOW)
		GUICtrlSetState($butt_sentinel_fix, $GUI_SHOW)
	else
		GUICtrlSetState($label_sentinel_paused, $GUI_HIDE)
		GUICtrlSetState($butt_sentinel_fix, $GUI_HIDE)
	endif
endfunc




; The Fix button, or its [PAUSED] label, for a paused file type group.
; Reopens that group's own fix dialog.
;
func FixPausedSentinelType()
	if $sentinel_names[0] = 0 then return false
	local $raw = SentinelSelectedRawGroup()
	if $raw = "" then return false
	return ReopenSentinelFixBox($current_sentinel, $raw)
endfunc




; Show the repaired task text after a fix dialog repair, so the tab
; inputs never display stale commands.
;
func RefreshSentinelTaskInputs($name, $group)
	if not $configeditor_open or $current_sentinel <> $name then return false
	local $fresh = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($name, SentinelGroupTaskKey($group)), "")
	if $group = $DEFAULT_SENTINEL_TYPE then
		GUICtrlSetData($input_sentinel_task, $fresh)
	elseif SentinelSelectedRawGroup() = $group then
		GUICtrlSetData($input_sentinel_types_task, $fresh)
		$current_sentinel_type_task = $fresh
	endif
	return true
endfunc




; Prompts for a cleaned group name and creates it for the Sentinel.
; Used by the type combo context menu.
;
func MenuCreateFileTypeGroup()

	debug("", @ScriptLineNumber, 3)
	debug("MenuCreateFileTypeGroup()", @ScriptLineNumber, 3)

	if $sentinel_names[0] = 0 then return false

	local $group_name = CorzFancyInputBox("Enter a name for the new file type group", _
		"Enter some string which will be used to name the new File Type Group..", _
		"", "", default, default, -1, 1, 0, $GUI_configeditor)
	if @Error then return false
	debug("$group_name: =>" & $group_name & "<=", @ScriptLineNumber, 2)
	$group_name = CleanPrefName($group_name)
	if not $group_name then return SetError(1, 0, "Invalid File Type Group Name")

	local $file_types = CorzFancyInputBox("Enter Some File Extensions", _
		"Enter the extension of files to group in this 'File Type'.." & $MSG_LF & _
		"NOTE: Separate multiple extensions with a comma, e.g. foo,bar,fab", "", _
		"", default, default, -1, 1, 0, $GUI_configeditor)
	if @Error then return false
	debug("$file_types: =>" & $file_types & "<=", @ScriptLineNumber, 2)

	local $group_command[5] = [4, "newgroup", $current_sentinel, "group=" & $group_name, "extensions=" & $file_types]
	if not SentinelControl($group_command) then return false
	RefreshSentinelTypes($group_name)
endfunc




; Confirms deletion of the selected Folder Sentinel type group. Reads
; current_sentinel, sentinel_type_lists and the group combo; refuses deletion of
; the final group. Returns false on cancellation or invalid selection, otherwise
; returns SentinelControl's result after its atomic deletion and runtime
; refresh.
func RemoveSentinelType()

	debug("", @ScriptLineNumber, 3)
	debug("RemoveSentinelType()", @ScriptLineNumber, 3)

	if $sentinel_names[0] = 0 then return false

	local $current_type = GUICtrlRead($combo_sentinel_types)
	debug("Removing Sentinel File Type Group: =>" & $current_type & "<=", @ScriptLineNumber, 2)

	local $type_list = $sentinel_type_lists[$current_sentinel]

	if $type_list[0] < 2 then
		MessageON($TIP_TITLE, "A Sentinel requires at least one file type group.", 3000)
		return false
	endif

	local $remove_choices[3] = [2, "Yes. Do it!", "No. Stop!"]
	local $remove = UserDialog("Remove File Type Group?", _
		"Are you absolutely sure you want to remove the ''" & $current_type & _
		"'' Sentinel file type group?" & $MSG_LF & $MSG_LF & _
		"You will lose all the file extension settings associated with this group." & $MSG_LF & $MSG_LF & _
		"Really remove it?                             ", _
		$remove_choices, default, default, 0, true, false, true, $HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, _
												$ini_path, $my_name, true, true, "shell32.dll", -237, $GUI_configeditor, 2)

	if $remove <> 1 then return false
	return SentinelControl("SentinelControl(deletegroup|" & $current_sentinel & "|group=" & $current_type & ")")
endfunc



;	sentinel_default_foobar=foo,bar
;	sentinel_default_task_foobar=<your commands here>
;	sentinel_default_types=Archives,Documents,Images,Music,Videos,Custom,Foobar


func MenuEditFileTypeGroup()

	debug("", @ScriptLineNumber, 3)
	debug("MenuEditFileTypeGroup()", @ScriptLineNumber, 3)

	if $sentinel_names[0] = 0 then return false

	$sentinel_current_types[$current_sentinel] = GUICtrlRead($combo_sentinel_types)

	local $existing_extensions = KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($current_sentinel, $sentinel_current_types[$current_sentinel]), "")
	CBT($existing_extensions)
	local $new_extensions = CorzFancyInputBox("Enter Some File Extensions", _
		"Enter the extensions of files to group in this 'File Type'.." & $MSG_LF & _
		"NOTE: Separate multiple extensions with a comma, e.g. foo,bar,fab", $existing_extensions, "", default, default, -1, 1, 0, $GUI_configeditor)
	if @Error then return false
	debug("$new_extensions: =>" & $new_extensions & "<=", @ScriptLineNumber, 2)

	local $clean_extensions = ""
	local $extension_parts = StringSplit($new_extensions, ",", $STR_ENTIRESPLIT)
	for $i = 1 to $extension_parts[0]
		$extension_parts[$i] = StringStripWS($extension_parts[$i], $STR_STRIP_ENDS)
		if $extension_parts[$i] <> "" then
			if $clean_extensions <> "" then $clean_extensions &= ","
			$clean_extensions &= $extension_parts[$i]
		endif
	next
	if not $clean_extensions then return SetError(1, 0, "Invalid Extensions")
	if not SentinelControl("SentinelControl(editgroup|" & $current_sentinel & "|group=" & $sentinel_current_types[$current_sentinel] & "|extensions=" & $clean_extensions & ")") then return false
	RefreshSentinelTypes($sentinel_current_types[$current_sentinel])
endfunc



; Collects confirmation or a new name for the selected Sentinel editor
; operation. Reads current_sentinel and the existing dialog controls; returns
; false on cancellation or invalid input. After confirmation calls
; SentinelControl for the atomic write and runtime refresh, returning its
; result. Prompts remain confined to this GUI caller.
func MenuRenameFileTypeGroup()

	debug("", @ScriptLineNumber, 3)
	debug("MenuRenameFileTypeGroup()", @ScriptLineNumber, 3)

	if $sentinel_names[0] = 0 then return false

	local $old_name = GUICtrlRead($combo_sentinel_types)
	if not $old_name then return false

	local $new_name = CorzFancyInputBox("Rename File Type Group", _
		"Enter a new name for the ''" & $old_name & "'' file type group..", _
		$old_name, "", default, default, -1, 1, 0, $GUI_configeditor)
	if @Error then return false
	debug("$new_name: =>" & $new_name & "<=", @ScriptLineNumber, 2)
	$new_name = CleanPrefName($new_name)
	if not $new_name then return SetError(1, 0, "Invalid File Type Group Name")
	if $new_name = $old_name then return false

	return SentinelControl("SentinelControl(editgroup|" & $current_sentinel & "|group=" & $old_name & "|name=" & $new_name & ")")
endfunc



; Saves a Sentinel task, its previous value and pause resets in one atomic
; update. Takes a task field, GUI input and output reverting flag; reads
; current_sentinel, linked-task settings and Shift state. Shift previews the
; previous saved task without writing. Returns false for a missing preview or
; failed save; true after preview or committed runtime refresh. The existing GUI
; save buttons call this.
func SaveSentinelTaskValue($field, $input, byref $reverting)
	local $task_key = SentinelKey($current_sentinel, $field)
	if $field = "file_task" and $sentinel_linked_tasks[$current_sentinel] <> "" then $task_key = $sentinel_linked_tasks[$current_sentinel]
	local $backup_key = $task_key & "_backup"
	$reverting = _IsPressed($VK_SHIFT)
	if $reverting then
		local $previous = KeyBindIniRead($ini_path, $SENTINELS_SECTION, $backup_key, $SENTINEL_TASK_BACKUP_MISSING)
		if $previous = $SENTINEL_TASK_BACKUP_MISSING or ($field = "file_task" and $sentinel_linked_tasks[$current_sentinel] <> "" and $previous = "") then return false
		if GUICtrlRead($input) == $previous then
			GUICtrlSetData($input, KeyBindIniRead($ini_path, $SENTINELS_SECTION, $task_key, ""))
		else
			GUICtrlSetData($input, $previous)
		endif
		return true
	endif

	local $changes[]
	SentinelTaskChanges($current_sentinel, $field, GUICtrlRead($input), $changes)
	if not SaveIniSectionChanges($SENTINELS_SECTION, $changes) then return false
	ReloadSentinelControlState($current_sentinel, $current_sentinel, false, false, $changes)
	return true
endfunc


; Saves an individual or shared File Sentinel task with its previous-value
; backup. Takes a canonical name and task; reads linked-task membership. Returns
; false when the atomic write fails, otherwise reloads task preferences and
; returns true. A linked edit preserves every member's individual task. Setup-
; dialog callers keep their existing interface.
func SaveSentinelFileTask($name, $task)
	local $changes[]
	SentinelTaskChanges($name, "file_task", $task, $changes)
	if not SaveIniSectionChanges($SENTINELS_SECTION, $changes) then return false
	for $i = 1 to $sentinel_names[0]
		LoadSentinel($sentinel_names[$i])
	next
	return true
endfunc


; Save the selected Sentinel's main task, or load its previous saved value
; into the input while Shift is held.
;
func SaveSentinelGlobalTask()

	debug("", @ScriptLineNumber, 3)
	debug("SaveSentinelGlobalTask()", @ScriptLineNumber, 3)

	if $sentinel_names[0] = 0 then return false
	local $task_key = $sentinel_kinds[$current_sentinel] = $SENTINEL_KIND_FILE ? "file_task" : "task"
	local $reverting = false
	if not SaveSentinelTaskValue($task_key, $input_sentinel_task, $reverting) then return false
	if $reverting then return true

	if $sentinel_kinds[$current_sentinel] = $SENTINEL_KIND_FILE then
		local $link = $sentinel_linked_tasks[$current_sentinel]
		if $link <> "" then
			$linked_sentinel_tasks[$link] = GUICtrlRead($input_sentinel_task)
		else
			$sentinel_file_tasks[$current_sentinel] = GUICtrlRead($input_sentinel_task)
		endif
		return true
	endif
	$sentinel_tasks[$current_sentinel] = GUICtrlRead($input_sentinel_task)
	debug("NEW sentinel task to save: " & $sentinel_tasks[$current_sentinel], @ScriptLineNumber, 2)
	; New default task: every pause lifts.

	RefreshSentinelTypes($sentinel_current_types[$current_sentinel])
endfunc



; Save the selected file-type task, or load its previous saved value into the
; input while Shift is held.
;
func SaveFolderSentinelTypeTask()

	debug("", @ScriptLineNumber, 3)
	debug("SaveFolderSentinelTypeTask()..", @ScriptLineNumber, 3)

	if $sentinel_names[0] = 0 then return false

	; Not really required, but still.
	local $test = GUICtrlRead($combo_sentinel_types)
	debug("$test: " & $test, @ScriptLineNumber, 2)
	local $type_list = $sentinel_type_lists[$current_sentinel]
	if not InArray($type_list, $test) then return false
	$sentinel_current_types[$current_sentinel] = $test
	debug("$test: " & $test, @ScriptLineNumber, 2)

	local $reverting = false
	if not SaveSentinelTaskValue("task_" & $sentinel_current_types[$current_sentinel], $input_sentinel_types_task, $reverting) then return false
	if $reverting then return true
	$current_sentinel_type_task = GUICtrlRead($input_sentinel_types_task)
	debug("$current_sentinel_type_task: " & $current_sentinel_type_task, @ScriptLineNumber, 2)
	; New task: this group's pause lifts.

	RefreshSentinelTypes($sentinel_current_types[$current_sentinel])
endfunc



; This Sentinel toggled from the checkbox.
;
func CheckToggleSentinel()
	ToggleCurrentSentinel()
endfunc


; Master switch toggled from the top button.
;
func CheckToggleMasterSentinel()
	ToggleSentinelMaster()
	SetMasterToggleState()
	SetSentinelToggleState()
	TrayItemSetState($tray_toggle_do_sentinel, $do_sentinel)
endfunc


; Updates the master Sentinel toggle label and state.
; Used after the master switch changes.
;
func SetMasterToggleState()
	local $state = "All Sentinels Disabled"
	if $do_sentinel = $ON then $state = "All Sentinels Enabled"
	GUICtrlSetData($check_master_sentinel, $state)
	GUICtrlSetState($check_master_sentinel, $do_sentinel)
endfunc



; Insert Current Task Commands into the Sentinel Folder Task Input.
; And the reverse. And both at once (swap).
;
func InsertSentinelTask()

	if $sentinel_names[0] = 0 then return false
	if _IsPressed($VK_SHIFT) then
		; Ctrl+Shift.
		if _IsPressed($VK_CONTROL) then
			local $old_type = GUICtrlRead($input_sentinel_task)
			GUICtrlSetData($input_sentinel_task, $current_task_input)
			GUICtrlSetData($input_task, $old_type)
		else
			GUICtrlSetData($input_task, GUICtrlRead($input_sentinel_task))
		endif
	else
		GUICtrlSetData($input_sentinel_task, $current_task_input)
	endif
endfunc



; Moves task text between the type task and main inputs with shift variants.
; Used by the Sentinel insert button.
;
func InsertSentinelTaskForType()

	if $sentinel_names[0] = 0 then return false
	if _IsPressed($VK_SHIFT) then
		if _IsPressed($VK_CONTROL) then
			local $old_type = GUICtrlRead($input_sentinel_types_task)
			GUICtrlSetData($input_sentinel_types_task, $current_task_input)
			GUICtrlSetData($input_task, $old_type)
		else
			GUICtrlSetData($input_task, GUICtrlRead($input_sentinel_types_task))
		endif
	else
		GUICtrlSetData($input_sentinel_types_task, $current_task_input)
	endif
endfunc



; Save a finished path edit only when it matches the selected Sentinel kind.
; Invalid text is replaced with that kind's last saved path.
;
func SentinelFolderInputChanged()
	if $sentinel_names[0] = 0 then return false
	local $kind = $sentinel_kinds[$current_sentinel]
	local $path = DeTokenizeString(GUICtrlRead($input_sentinel_folder))
	if $kind = $SENTINEL_KIND_FILE then
		if not SentinelFileListValid($path) then
			GUICtrlSetData($input_sentinel_folder, TokenizeString(SentinelDisplayFileList($sentinel_files[$current_sentinel])))
			return false
		endif
		$path = SentinelJoinFileList(SentinelFileList($path))
		local $file_changes[]
		$file_changes[SentinelKey($current_sentinel, "file")] = TokenizeString($path)
		if SentinelCanonicalPath($path) <> SentinelCanonicalPath($sentinel_files[$current_sentinel]) then $file_changes[SentinelKey($current_sentinel, "email_marker")] = ""
		if not SaveIniSectionChanges($SENTINELS_SECTION, $file_changes) then return false
		$sentinel_files[$current_sentinel] = $path
		GUICtrlSetData($input_sentinel_folder, TokenizeString($path))
		GUICtrlSetBkColor($input_sentinel_folder, 0xFFFFFF)
		GUICtrlSetTip($input_sentinel_folder, "The file this Sentinel watches.")
		EnableSentinelNow($current_sentinel)
		return true
	endif
	if not SentinelPathValid($path, $kind) then
		local $previous = $sentinel_folders[$current_sentinel]
		if $previous <> "" and FileExists($previous) and not SentinelPathValid($previous, $kind) then $previous = ""
		GUICtrlSetData($input_sentinel_folder, TokenizeString($previous))
		return false
	endif
	local $key = $kind = $SENTINEL_KIND_FILE ? "file" : "folder"
	local $path_changes[]
	$path_changes[SentinelKey($current_sentinel, $key)] = TokenizeString($path)
	if $kind = $SENTINEL_KIND_FILE and $path <> $sentinel_files[$current_sentinel] then $path_changes[SentinelKey($current_sentinel, "email_marker")] = ""
	if not SaveIniSectionChanges($SENTINELS_SECTION, $path_changes) then return false
	if $kind = $SENTINEL_KIND_FILE then
		$sentinel_files[$current_sentinel] = $path
	else
		$sentinel_folders[$current_sentinel] = $path
	endif
	GUICtrlSetData($input_sentinel_folder, TokenizeString($path))
	GUICtrlSetBkColor($input_sentinel_folder, 0xFFFFFF)
	EnableSentinelNow($current_sentinel)
	return true
endfunc


; Opens email settings for the selected File Sentinel without editing its Task.
; Takes no arguments; reads current_sentinel and its saved email settings.
; Returns false for invalid selection, otherwise the Boolean SentinelControl
; result. OK enables scanning; cancelling leaves everything untouched.
; A successful edit refreshes the existing controls.
func ConfigureSentinelEmail()
	if not $sentinel_names[0] or $sentinel_kinds[$current_sentinel] <> $SENTINEL_KIND_FILE then return false
	local $values[3] = [KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($current_sentinel, "email"), "off"), _
		KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($current_sentinel, "scan"), $SENTINEL_EMAIL_DEFAULT_SCAN), _
		KeyBindIniRead($ini_path, $SENTINELS_SECTION, SentinelKey($current_sentinel, "match"), "")]
	local $chosen = SentinelEmailDialog($values, $GUI_configeditor)
	if @error then return true
	local $command[6] = [5, "edit", $current_sentinel, "email=" & $chosen[0], "scan=" & $chosen[1], "match=" & $chosen[2]]
	return SentinelControl($command)
endfunc

; User typing in this Sentinel's check-rate input.
;
func SentinelRateChanged()
	if $sentinel_names[0] = 0 then return false
	local $rate = UserTimeToUnitTime(GUICtrlRead($input_sentinel_rate), "s")
	if $rate < $SENTINEL_MIN_RATE then $rate = $SENTINEL_MIN_RATE
	$sentinel_rates[$current_sentinel] = $rate
	IniWrite($ini_path, $SENTINELS_SECTION, SentinelKey($current_sentinel, "rate"), $rate)
	if GUICtrlRead($input_sentinel_rate) <> String($rate) then GUICtrlSetData($input_sentinel_rate, $rate)
endfunc


; User typing in this Sentinel's ignore-extensions input. The map
; and ini take the normalized list on every keystroke; the input
; itself snaps to the saved state when leaving the field, so typing
; is never disturbed. Pass true to rewrite the input now.
;
func SentinelIgnoreChanged($rewrite_input=false)
	if $sentinel_names[0] = 0 then return false
	local $ignore = GUICtrlRead($input_sentinel_ignore)
	local $clean_ignore = ""
	local $ignore_parts = StringSplit($ignore, ",", $STR_ENTIRESPLIT)
	for $i = 1 to $ignore_parts[0]
		$ignore_parts[$i] = StringStripWS($ignore_parts[$i], $STR_STRIP_ENDS)
		if $ignore_parts[$i] <> "" then
			if $clean_ignore <> "" then $clean_ignore &= ","
			$clean_ignore &= $ignore_parts[$i]
		endif
	next
	$sentinel_ignores[$current_sentinel] = StringSplit($clean_ignore, ",", $STR_ENTIRESPLIT)
	IniWrite($ini_path, $SENTINELS_SECTION, SentinelKey($current_sentinel, "ignore"), $clean_ignore)
	if $rewrite_input and $clean_ignore <> $ignore then GUICtrlSetData($input_sentinel_ignore, $clean_ignore)
	return true
endfunc


; Refresh this Sentinel's file types.
;
func RefreshSentinelTypes($default)
	debug("RefreshSentinelTypes()..", @ScriptLineNumber, 3)
	if $sentinel_names[0] = 0 then return false
	GetSentinelTasks($current_sentinel)
	local $type_list = $sentinel_type_lists[$current_sentinel]
	if not InArray($type_list, $default) then
		if $type_list[0] then $default = $type_list[1]
	endif
	$sentinel_current_types[$current_sentinel] = $default
	BuildSentinelTypesCombo($default)
	SentinelTypesComboSelected()
endfunc









;  	                   ##                       ##              ###
;  	 ### #              #                        #                #
;  	#   ##              #                        #                #
;  	#    #     #### #   # ###      ###       ### #   ##   ##      #        ###      #### #
;  	#         #    ##   ##   #    #   #     #   ##    #    #      #       #   #    #    ##
;  	 ####    #          #    #   #     #   #     #    #    #      #      #     #   #
;  	     #   #          #    #   #######   #     #    #    #      #      #######    #####
;  	#    #   #          #    #   #         #     #    #    #      #      #               #
;  	##   #    #     #   #    #    #    #    #   ##    #   ##      #       #    #   #     #
;  	# ###      #####   ###  ###    ####      ### ##    ### ##  #######     ####    ######	##	##

func _________________________________SCHEDULES()
endfunc



; The "current" values change with user interaction.
; Here we load the preset's default (saved) values.
func LoadCurrentValues(byref $my_index)

	debug("", @ScriptLineNumber, 3)
	debug("LoadCurrentValues(" & $my_index & ")", @ScriptLineNumber, 3)
	$current_hour			= $presets[$my_index][1]	; hour			; load even when "Daily", or whatever,
	$current_min			= $presets[$my_index][2]	; minute		; in case they switch back to $frequencies[4]
	$current_ampm			= $presets[$my_index][3]	; am/pm			; etc.
	$current_month			= $presets[$my_index][4]	; month
	$current_day			= $presets[$my_index][5]	; day
	$current_year			= $presets[$my_index][6]	; year
	$current_freq			= $presets[$my_index][10]	; frequency
	$current_custom_period	= $presets[$my_index][14]	; custom interval unit
	$current_custom_unit	= $presets[$my_index][15]	; custom interval period
	$current_task_input		= $presets[$my_index][19]	; scheduled command
	$current_skip_apps		= $presets[$my_index][20]	; skip while foreground
endfunc



; Feed it the preset name.
; Returns the index number of that preset.
;
func GetPresetIndex($preset_name)

	debug("", @ScriptLineNumber, 3)
	debug("GetPresetIndex(" & $preset_name & ")", @ScriptLineNumber, 3)

	for $i = 1 to $preset_names[0]
		if $preset_names[$i] = $preset_name then
			return $i
		endif
	next
endfunc


; Resolves one snapshotted schedule name to its table row for the
; once-per-second poll. Data in: the snapshot name and the pass name
; to row map. Data out: the row, or 0 when the name is gone. The map
; covers steady-state passes with no scan; renames, deletes and
; mid-pass rebuilds fail validation and fall back to the linear scan
; with GetPresetIndex() first-match order. Runs twice per preset per
; pass from the schedules poll beside GetPresetIndex(), which keeps
; its shape for its other callers.
func SchedulePollIndex($schedule_name, byref $schedule_indexes)
	local $poll_index = 0
	if MapExists($schedule_indexes, $schedule_name) then $poll_index = $schedule_indexes[$schedule_name]
	if $poll_index < 1 or $poll_index > $preset_names[0] or $preset_names[$poll_index] <> $schedule_name then $poll_index = GetPresetIndex($schedule_name)
	return $poll_index
endfunc



; The master schedule switch.
;
func TrayToggleSchedules()

	debug("", @ScriptLineNumber, 3)
	debug("TrayToggleSchedules()", @ScriptLineNumber, 3)

	local $command = "Schedules(toggle)"
	Schedules($command)
endfunc



; Flips one schedule preset's enabled flag and saves it.
; Used by the schedule enable checkbox.
;
func ToggleThisSchedule($my_index)

	debug("", @ScriptLineNumber, 3)
	debug("ToggleThisSchedule()", @ScriptLineNumber, 3)

	local $next_status = GetToggledState($current_status)
	local $enabled_text = "false"
	if $next_status = $ON then $enabled_text = "true"
	if not SetScheduleControlEnabled($preset_names[$my_index], $enabled_text) then
		GUICtrlSetState($check_preset_enabled, $current_status)
		return false
	endif
	$current_status = $next_status
	GUICtrlSetData($check_preset_enabled, "Preset " & Human($current_status) & ".")
	GUICtrlSetState($check_preset_enabled, $current_status)
	return true
endfunc



; Enable/disable calendar as required.
func SetCalendar()

	debug("", @ScriptLineNumber, 3)
	debug("SetCalendar()", @ScriptLineNumber, 3)

	if $current_freq = $frequencies[4] or $current_freq = $frequencies[5] then
		local $calendar_date = $current_year & "/" & $current_month & "/" & $current_day

		for $i = 0 to UBound($calendar_date_pickers)-1
			if $i < $calendar_picker_count then
				GUICtrlSetState($calendar_date_pickers[$i], $GUI_ENABLE)
				GUICtrlSetState($calendar_date_pickers[$i], $GUI_SHOW)

				if $i = 0 then
					GUICtrlSetData($calendar_date_pickers[$i], $calendar_date)
				else
					local $previous_end = _GUICtrlMonthCal_GetMonthRangeMax($calendar_date_pickers[$i-1])
					local $first_date = _DateAdd("M", 1, DllStructGetData($previous_end, "Year") & "/" & DllStructGetData($previous_end, "Month") & "/01")
					local $anchor_date = _DateAdd("M", _GUICtrlMonthCal_GetCalendarCount($calendar_date_pickers[$i])-1, $first_date)
					_GUICtrlMonthCal_SetCurSel($calendar_date_pickers[$i], Number(StringLeft($first_date, 4)), Number(StringMid($first_date, 6, 2)), 1)
					_GUICtrlMonthCal_SetCurSel($calendar_date_pickers[$i], Number(StringLeft($anchor_date, 4)), Number(StringMid($anchor_date, 6, 2)), 1)
				endif
			else
				GUICtrlSetState($calendar_date_pickers[$i], $GUI_HIDE)
			endif
		next

		GUICtrlSetState($calendar_blinds, $GUI_HIDE)
	else
		GUICtrlSetData($calendar_date_picker, $current_year & "/" & $current_month & "/" & $current_day)
		GUICtrlSetData($calendar_blinds, "Date not used for " & $current_freq & " schedules")

		for $i = 0 to UBound($calendar_date_pickers)-1
			GUICtrlSetState($calendar_date_pickers[$i], $GUI_HIDE)
		next

		GUICtrlSetState($calendar_blinds, $GUI_SHOW)
	endif
endfunc



; Shows the custom frequency controls only for custom schedules.
; Used when the frequency changes.
;
func ToggleCustomControls()

	debug("", @ScriptLineNumber, 3)
	debug("ToggleCustomControls()", @ScriptLineNumber, 3)

	if $current_freq = $frequencies[5] then
		for $i = $label_custom_frequency to $combo_custom_period
			GUICtrlSetState($i, $GUI_SHOW)
		next

		ControlCommand($GUI_configeditor, "", $combo_custom_unit, "SelectString", $current_custom_unit)
		ControlCommand($GUI_configeditor, "", $combo_custom_period, "SelectString", $current_custom_period)
		RefreshCustomUnitRange()
	else
		for $i = $label_custom_frequency to $combo_custom_period
			GUICtrlSetState($i, $GUI_HIDE)
		next
	endif
endfunc



; User changed the preset combo selection.
;
func SelectedComboSchedulePresets()

	debug("", @ScriptLineNumber, 3)
	debug("SelectedComboSchedulePresets()" , @ScriptLineNumber, 3)

	$current_preset = GUICtrlRead($combo_presets)
	debug("$current_preset: =>" & $current_preset & "<=", @ScriptLineNumber, 2)

	SaveComboSelection($previous_combo_schedules, $current_preset)
	IniWrite($ini_path, $my_name, "current_preset", $current_preset)

	$schedule_preset_index = GetPresetIndex($current_preset)
	LoadCurrentValues($schedule_preset_index)

	; A new name carries no date of its own, so stop the shared calendar
	; showing whichever preset was viewed before. Today is the sane start.
	if not InArray($preset_names, $current_preset) then
		$current_year = @YEAR
		$current_month = @MON
		$current_day = @MDAY
	endif

	ControlCommand($GUI_configeditor, "", $combo_frequency, "SelectString", $current_freq)
	ControlCommand($GUI_configeditor, "", $combo_hours, "SelectString", $current_hour)
	ControlCommand($GUI_configeditor, "", $combo_minutes, "SelectString", $current_min)
	ControlCommand($GUI_configeditor, "", $combo_ampm, "SelectString", $current_ampm)

	SetCalendar()
	ToggleCustomControls()

	$current_status = IniReadCheckboxValue($ini_schedules, $current_preset, "enabled", $ON)
	GUICtrlSetData($check_preset_enabled, "Preset " & Human($current_status) & ".")
	GUICtrlSetState($check_preset_enabled, $current_status)

	$current_task_input = KeyBindIniRead($ini_schedules, $current_preset, "task", "")
	GUICtrlSetData($input_task, $current_task_input)

	$current_skip_apps = KeyBindIniRead($ini_schedules, $current_preset, "skip_apps", "")
	GUICtrlSetData($input_schedule_skip, $current_skip_apps)

	if $preset_names[0] > 1 or ($preset_names[0] = 1 and $preset_names[1] <> "unsaved schedule") then
		for $i = $context_ex_schedules+1 to $context_ex_schedules_end
			GUICtrlSetState($i, $GUI_ENABLE)
		next
	else
		for $i = $context_ex_schedules+1 to $context_ex_schedules_end
			GUICtrlSetState($i, $GUI_DISABLE)
		next
	endif

	; Fresh preset, fresh baseline: earlier edits belong to the old one.
	ResetChanges(1, $pref_size-1)
	UpdateScheduleButtons()

	ControlFocus($GUI_configeditor, "", $combo_presets)
endfunc



; Deletes the selected schedule, or restores the latest schedule deletion.
; Reads the selected preset and Shift state. Returns false on save/restore
; failure, true after refreshing the schedule controls. Shift restoration
; selects the original recorded schedule; other schedules are not imported.
func DeleteSchedule()
	if _IsPressed($VK_SHIFT) then
		if not RecoverSchedulesBackup() then return false
	else
		if not DeleteWithHistory($DELETION_HISTORY_SCHEDULE, GUICtrlRead($combo_presets)) then return false
		ReloadScheduleControlState(false)
		if not InArray($preset_names, $current_preset) and $preset_names[0] then $current_preset = $preset_names[1]
	endif
	ResetChanges(1, $pref_size-1)
	RefreshPresetsCombo()
	UpdateScheduleButtons()
	return true
endfunc



; Selects a combo entry by exact name. ControlCommand SelectString
; prefix-matches, so saving TEST would land on Test 1. Returns false when
; no exact match exists, leaving the combo untouched.
;
func SelectComboBoxExact($combo_control, $combo_text)
	local $found_index = _GUICtrlComboBox_FindStringExact($combo_control, $combo_text)
	if $found_index = $CB_ERR then return false
	_GUICtrlComboBox_SetCurSel($combo_control, $found_index)
	return true
endfunc




; Reloads schedules and reselects the shown preset, clearing edits.
; Used by the schedule revert button.
;
func RevertSchedule()
	debug("", @ScriptLineNumber, 3)
	debug("RevertSchedule()", @ScriptLineNumber, 3)
	ReloadScheduleControlState()
	SelectedComboSchedulePresets()
endfunc



; Save/Add button.
;
;2do. Check for changes and enable/disable button.
; Describes how far away a future start date is, for the save confirm. Later
; today and tomorrow get their own lines; past dates get no line at all.
;
func FutureStartLine($year, $mon, $mday)
	local $days = _DateDiff("D", @YEAR & "/" & @MON & "/" & @MDAY, $year & "/" & $mon & "/" & $mday)
	if $days < 0 then return ""
	if $days = 0 then return "That's later today!"
	if $days = 1 then return "That's Tomorrow!"
	return "That's " & $days & " days in the future!"
endfunc



func SaveAddSchedule()

	debug("", @ScriptLineNumber, 3)
	debug("SaveAddSchedule()", @ScriptLineNumber, 3)

	RemoveSchedulesBackup()

	; The ini may have changed under us (hand edits while open). Reload
	; first, so untouched fields keep file values; panel edits win through
	; the $changes flags below. The refresh keeps primed run guards.
	ReloadScheduleControlState()

	local $caret_pos = _GUICtrlEdit_GetSel($input_task)

	local $new_schedule = StringReplace(GUICtrlRead($combo_presets), "[", "{")
	local $is_new = false
	$new_schedule = StringReplace($new_schedule, "]", "}")

	; NEW Schedule Preset.
	if not InArray($preset_names, $new_schedule) then
		$is_new = true

		; We may be replacing the default "unsaved schedule" or mabye not.
		local $my_index = $presets[0][0]

		;  Create a new preset.
		if $preset_names[0] > 1 or ($preset_names[0] = 1 and $preset_names[1] <> "unsaved schedule") then
			$my_index += 1
			Redim $presets[$my_index+1][$pref_size]
			ReDim $preset_names[$my_index+1]
			; ArrayAdd() only works on 1D arrays.
			ArrayAdd($primed, 1)
		endif

		; Either way, the index and schedule name is now set.
		$presets[0][0] = $my_index
		$preset_names[$my_index] = $new_schedule
	else
		$new_schedule = $current_preset
		$my_index = GetPresetIndex($new_schedule)
		$is_new = false
	endif

	; Snapshot only edited fields (or everything for a new preset), so a
	; hand edit to any other key survives the save. Enabled writes through
	; immediately elsewhere, so its checkbox is always current.
	if $is_new or $changes[1] then
		if Number(GUICtrlRead($combo_hours)) > 0 and Number(GUICtrlRead($combo_hours)) < 13 then
			$presets[$my_index][1] = GUICtrlRead($combo_hours)
		else
			$presets[$my_index][1] = 12
			ControlCommand($GUI_configeditor, "", $combo_hours, "SelectString", "12")
		endif
	endif

	if $is_new or $changes[2] then
		if Number(GUICtrlRead($combo_minutes)) >= 0 and Number(GUICtrlRead($combo_minutes)) < 60 then
			$presets[$my_index][2] = GUICtrlRead($combo_minutes)
		else
			$presets[$my_index][2] = 00
			ControlCommand($GUI_configeditor, "", $combo_minutes, "SelectString", "00")
		endif
	endif

	if $is_new or $changes[3] then
		if StringLower(GUICtrlRead($combo_ampm)) = "am" or StringLower(GUICtrlRead($combo_ampm)) = "pm" then
			$presets[$my_index][3] = GUICtrlRead($combo_ampm)
		else
			$presets[$my_index][3] = "am"
			ControlCommand($GUI_configeditor, "", $combo_ampm, "SelectString", "am")
		endif
	endif

	; We don't care if these apply, it's user information (date of schedule creation/update), and so we'll store it.
	; You can check that date in the prefs, by switching to 'One Date', or 'Custom'. In short, why not?
	local $user_date = GUICtrlRead($calendar_date_picker)
	$user_date = StringSplit($user_date, "/")

	if $is_new or $changes[4] or $changes[5] or $changes[6] then
		$presets[$my_index][4] = $user_date[2]
		$presets[$my_index][5] = $user_date[3]
		$presets[$my_index][6] = $user_date[1]
	endif

	if $is_new or $changes[10] then $presets[$my_index][10] = GUICtrlRead($combo_frequency)

	if $is_new or $changes[14] then $presets[$my_index][14] = GUICtrlRead($combo_custom_period) ; yup, this came later, hence 14/15
	if $is_new or $changes[15] then $presets[$my_index][15] = GUICtrlRead($combo_custom_unit)

	; Minutes and Hours schedules count from their stored moment. A stale one
	; is silently re-anchored one period out; a deliberate future start is kept
	; and confirmed below. Anything else saves exactly as shown.
	local $confirm_start = ""
	local $future_line = ""
	if $presets[$my_index][10] = "Custom" then
		if $presets[$my_index][14] = "Minutes" or $presets[$my_index][14] = "Hours" then
			local $due = EffectiveCustomStart($presets[$my_index][14], $presets[$my_index][15], $user_date[1], $user_date[2], $user_date[3], _
				$presets[$my_index][1], $presets[$my_index][3], $presets[$my_index][2])
			local $stamped = @extended
			$presets[$my_index][6] = $due[0]
			$presets[$my_index][4] = $due[1]
			$presets[$my_index][5] = $due[2]
			$presets[$my_index][1] = $due[3]
			$presets[$my_index][2] = $due[4]
			$presets[$my_index][3] = $due[5]
			if $stamped then
				GUICtrlSetData($calendar_date_picker, $due[0] & "/" & $due[1] & "/" & $due[2])
				ControlCommand($GUI_configeditor, "", $combo_hours, "SelectString", $due[3])
				ControlCommand($GUI_configeditor, "", $combo_minutes, "SelectString", $due[4])
				ControlCommand($GUI_configeditor, "", $combo_ampm, "SelectString", $due[5])
			else
				$confirm_start = "This schedule will begin on " & $due[0] & "/" & $due[1] & "/" & $due[2] & " at " & $due[3] & ":" & $due[4] & " " & $due[5] & "."
				$future_line = FutureStartLine($due[0], $due[1], $due[2])
			endif
		else
			$confirm_start = "This schedule will begin on " & $presets[$my_index][6] & "/" & $presets[$my_index][4] & "/" & $presets[$my_index][5] & _
				" at " & $presets[$my_index][1] & ":" & $presets[$my_index][2] & " " & $presets[$my_index][3] & "."
			$future_line = FutureStartLine($presets[$my_index][6], $presets[$my_index][4], $presets[$my_index][5])
		endif
		if $future_line <> "" then $confirm_start &= @LF & $future_line
	endif
	; A running Custom schedule's future date is its next occurrence.
	; Confirm only creation or an explicit start date, time or type edit.
	if $confirm_start <> "" and ($is_new or $changes[1] or $changes[2] or $changes[3] or $changes[4] or $changes[5] or $changes[6] or $changes[10]) then
		local $ok[2] = [1, "OK"]
		if UserDialog("Custom Schedule Start?", $confirm_start, $ok, default, default, 0, true, true, false, "", "", "", $ini_path, $my_name, true, true, "", 0, $GUI_configeditor, 1, _
			"Don't bug me again about starting scheduled in the future.") = "" then return false
	endif

	if $is_new or $changes[19] then $presets[$my_index][19] = GUICtrlRead($input_task)

	if $is_new or $changes[20] then $presets[$my_index][20] = GUICtrlRead($input_schedule_skip)

	; New schedules begin enabled, primed and ready-to-go.
	if $is_new then
		$presets[$my_index][7] = $ON
		$primed[$my_index] = 1
		$current_status = $ON
		GUICtrlSetData($check_preset_enabled, "Preset " & Human($ON) & ".")
		GUICtrlSetState($check_preset_enabled, $ON)
	else
		$presets[$my_index][7] = GUICtrlRead($check_preset_enabled)
	endif

	; Set globals.
	$current_preset = $new_schedule
	$schedule_preset_index = $my_index

	SaveSchedule($schedule_preset_index, $current_preset)
	RefreshPresetsCombo()

	; Focus back on Task Input and re-place the user caret/selection.
	ControlFocus($GUI_configeditor, "", $input_task)
	_GUICtrlEdit_SetSel($input_task, $caret_pos[0], $caret_pos[1])
endfunc



; Refills the schedule preset combo from reloaded schedules.
; Used after schedules change.
;
func RefreshPresetsCombo()

	debug("", @ScriptLineNumber, 3)
	debug("RefreshPresetsCombo()", @ScriptLineNumber, 3)

	GUICtrlSetData($combo_presets, "")

	; Reloaded with run guards kept, so a revert or save during the
	; firing minute cannot re-fire a schedule that already ran.
	ReloadScheduleControlState(false)

	for $i = 1 to $preset_names[0]
		GUICtrlSetData($combo_presets, $preset_names[$i])
	next

	; Programmatic selection sends no CBN_SELCHANGE; load the saved fields.
	SelectComboBoxExact($combo_presets, $current_preset)
	SelectedComboSchedulePresets()
	$tab_data_stale[$SCHEDULES_TAB] = false
endfunc



; Stores the picked hour and flags the preset as changed.
; Used when the hour combo changes.
;
func SelectComboHour()
	$current_hour = GUICtrlRead($combo_hours)
	$changes[1] = 0
	if $current_hour <> $presets[$schedule_preset_index][1] then $changes[1] = 1
	UpdateScheduleButtons()
endfunc



; Marks the schedule changed when its ignored app patterns differ.
; Reads input_schedule_skip, presets and schedule_preset_index; updates
; current_skip_apps, changes[20] and the schedule buttons. Ignores empty
; leading and trailing semicolon entries and surrounding whitespace when
; comparing, preserving input text and saved patterns. Returns no value and
; writes no preferences. Typing, program pickers and file drops call this.
func SkipAppsInputChanged()
	$current_skip_apps = GUICtrlRead($input_schedule_skip)
	local $empty_entries = "^[;\s]+|[;\s]+$"
	$changes[20] = 0
	if StringRegExpReplace($current_skip_apps, $empty_entries, "") <> StringRegExpReplace($presets[$schedule_preset_index][20], $empty_entries, "") then $changes[20] = 1
	UpdateScheduleButtons()
endfunc




; Stores the picked minute and flags the preset as changed.
; Used when the minute combo changes.
;
func SelectComboMin()
	$current_min = GUICtrlRead($combo_minutes)
	$changes[2] = 0
	if $current_min <> $presets[$schedule_preset_index][2] then $changes[2] = 1
	UpdateScheduleButtons()
endfunc



; Stores the picked AMPM value and flags the preset as changed.
; Used when the AMPM combo changes.
;
func SelectAMPM()
	$current_ampm = GUICtrlRead($combo_ampm)
	$changes[3] = 0
	if $current_ampm <> $presets[$schedule_preset_index][3] then $changes[3] = 1
	UpdateScheduleButtons()
endfunc



; Fills the schedule time and date controls with the current moment.
; Used by the Now button.
;
func ButtSetNowTime()

	debug("", @ScriptLineNumber, 3)
	debug("ButtSetNowTime()", @ScriptLineNumber, 3)

	local $this_hour = HourToHumanTime(@HOUR)
	$current_hour = $this_hour[0]
	$current_min = @MIN
	$current_ampm = $this_hour[1]
	ControlCommand($GUI_configeditor, "", $combo_hours, "SelectString", $current_hour)
	ControlCommand($GUI_configeditor, "", $combo_minutes, "SelectString", $current_min)
	ControlCommand($GUI_configeditor, "", $combo_ampm, "SelectString", $current_ampm)

	$current_month = @MON
	$current_day = @MDAY
	$current_year = @YEAR
	GUICtrlSetData($calendar_date_picker, @YEAR & "/" & @MON & "/" & @MDAY)

	ResetChanges(1,6)
	if $current_hour <> $presets[$schedule_preset_index][1] then $changes[1] = 1	; hour
	if $current_min <> $presets[$schedule_preset_index][2] then $changes[2] = 1	; minute
	if $current_ampm <> $presets[$schedule_preset_index][3] then $changes[3] = 1	; ampm
	if $current_month <> $presets[$schedule_preset_index][4] then $changes[4] = 1	; month
	if $current_day <> $presets[$schedule_preset_index][5] then $changes[5] = 1	; day
	if $current_year <> $presets[$schedule_preset_index][6] then $changes[6] = 1	; year

	ControlFocus($GUI_configeditor, "", $combo_minutes)
	UpdateScheduleButtons()
endfunc



; Parses the picked calendar date into the schedule date fields.
; Used when the calendar changes.
;
func SelectCalendar()

	debug("", @ScriptLineNumber, 3)
	debug("SelectCalendar()", @ScriptLineNumber, 3)

	local $user_date = StringSplit(GUICtrlRead(@GUI_CtrlID), "/")
	if $user_date[0] < 3 then return false
	$current_month = $user_date[2]
	$current_day = $user_date[3]
	$current_year = $user_date[1]
	ResetChanges(4,6)
	if $current_month <> $presets[$schedule_preset_index][4] then $changes[4] = 1
	if $current_day <> $presets[$schedule_preset_index][5] then $changes[5] = 1
	if $current_year <> $presets[$schedule_preset_index][6] then $changes[6] = 1
	UpdateScheduleButtons()
	SetCalendar()
endfunc



; User selects a frequency. Show/hide custom control (interval/unit) as
; required and show timed help specific to that frequency.
func SelectComboFrequency()

	debug("", @ScriptLineNumber, 3)
	debug("SelectComboFrequency()", @ScriptLineNumber, 3)

	$current_freq = GUICtrlRead($combo_frequency)

	SetCalendar()
	ToggleCustomControls()

	$changes[10] = 0
	if $current_freq <> $presets[$schedule_preset_index][10] then $changes[10] = 1
	UpdateScheduleButtons()

	local $help_string

	for $i = 1 to $help_frequencies[0][0]
		if $help_frequencies[$i][0] = $current_freq then exitloop
	next

	$help_string = $help_frequencies[$i][1]
	SetHelpTimed($help_string)
	GUICtrlSetTip($combo_frequency, $help_string)
endfunc



; Just for fun!
; note: you can click and drag this label to move the window around.
; Yes, references to not one but MORE of my lifetime favourite comedy media.
func ClickHelp()
	debug("", @ScriptLineNumber, 3)
	debug("ClickHelp()", @ScriptLineNumber, 3)
	local $poked =	"Click-and-drag me!|Ouch!|Yaroo!|Yikes!|Ooof!|Oi!|OW!|Oooh!|Stop it!|Ooh, me prolapse!|Hello, good evening, and bollocks.|" & _
					"Get on with yer work!|That left mouse switch is failing..|RSI *IS* a thing you know!|Crivens!|" & _
					"I'm only tryin' to be 'elpful!|MATE!|Okay, that's enough!|Careful Now!|Stop Smeggin' Clicking!"
	$poked = StringSplit($poked, "|")
	SetHelpTimed($poked[Random(1, $poked[0], 1)], 1500)
endfunc



; User is typing in the combo.
; Called from the InputCatcher().
;
func ComboSchPresetsChanged()
	debug("", @ScriptLineNumber, 3)
	debug("ComboSchPresetsChanged()", @ScriptLineNumber, 3)
	if not InArray($preset_names, GUICtrlRead($combo_presets)) then GUICtrlSetState($check_preset_enabled, $ON)
	UpdateScheduleButtons()
endfunc



; Stores the picked custom period and flags the preset as changed.
; Used when that combo changes.
;
func SelectComboCustomPeriod()

	debug("", @ScriptLineNumber, 3)
	debug("SelectComboCustomPeriod()", @ScriptLineNumber, 3)

	$current_custom_period = GUICtrlRead($combo_custom_period)
	$changes[14] = 0
	if $current_custom_period <> $presets[$schedule_preset_index][14] then $changes[14] = 1
	RefreshCustomUnitRange()
	UpdateScheduleButtons()
endfunc



; Refills the custom count combo for its period: 1-59 for minutes, 1-24
; for hours, 1-100 otherwise. Keeps the picked count when it still fits,
; else drops to the top of the range. Used when the period changes and on
; preset load.
;
func RefreshCustomUnitRange()
	local $max = 100
	local $period = GUICtrlRead($combo_custom_period)
	if $period = "Minutes" then $max = 59
	if $period = "Hours" then $max = 24
	local $picked = GUICtrlRead($combo_custom_unit)
	if not StringIsInt($picked) or Number($picked) < 1 then $picked = "1"
	if Number($picked) > $max then $picked = String($max)
	GUICtrlSetData($combo_custom_unit, "")
	for $i = 1 to $max
		GUICtrlSetData($combo_custom_unit, $i)
	next
	ControlCommand($GUI_configeditor, "", $combo_custom_unit, "SelectString", $picked)
	$current_custom_unit = GUICtrlRead($combo_custom_unit)
	$changes[15] = 0
	if $current_custom_unit <> $presets[$schedule_preset_index][15] then $changes[15] = 1
	UpdateScheduleButtons()
	return $max
endfunc



; Stores the picked custom unit and flags the preset as changed.
; Used when that combo changes.
;
func SelectComboCustomUnit()

	debug("", @ScriptLineNumber, 3)
	debug("SelectComboCustomUnit()", @ScriptLineNumber, 3)

	$current_custom_unit = GUICtrlRead($combo_custom_unit)
	$changes[15] = 0
	if $current_custom_unit <> $presets[$schedule_preset_index][15] then $changes[15] = 1
	UpdateScheduleButtons()
endfunc



func CheckScheduleEnabled()
	ToggleThisSchedule(GetPresetIndex(GUICtrlRead($combo_presets)))
	ControlFocus($GUI_configeditor, "", $combo_presets)
endfunc



func CheckMasterEnabled()
	TrayToggleSchedules()
endfunc







  #cs
  ##                                                 ##   ########
  ##                                        ##       ##   ##                                          ##
  ##                                        ##       ##   ##                                          ##
  ##  #########   #######    ######   ####  ####     ##   ######    ##  ##  ######     ######   ####  ####
  ##  ##  ##  ##  ##    ##  ##    ##  ##    ##     ##     ##          ##    ##    ##  ##    ##  ##    ##
  ##  ##  ##  ##  ##    ##  ##    ##  ##    ##     ##     ##          ##    ##    ##  ##    ##  ##    ##
  ##  ##  ##  ##  ######     ######   ##     ###   ##     ########  ##  ##  ######     ######   ##     ###
                  ##                              ##                        ##
                  ##                              ##                        ##
                  ##                                                        ##
																									#ce	## ##

func ___________________________IMPORT_EXPORT()
endfunc



; Export Schedules.
;
func ExportSchedule()
	ExportScheduleMaster($ini_schedules, "save_schedules", GUICtrlRead($combo_presets))
endfunc

func ExportScheduleIntoCollection()
	ExportScheduleMaster($ini_schedules, "save_collections", GUICtrlRead($combo_presets), "", "", true)
endfunc

func ExportAllSchedules()
	ExportScheduleMaster($ini_schedules, "save_schedules", "", "Schedules", true)
endfunc


; Export HotKeys and triggers. Unlike schedules (whole sections of their own
; file), these are sections of KeyBind.ini, so they go through
; ExportIniSections(). Everything exported here drops straight back through
; the matching tab import.
;

func ExportHotKeysForApp()
	ExportHotKeys($current_hotkey_app)
endfunc


func ExportAllHotKeys()
	ExportHotKeys("All")
endfunc


func ExportAllTriggers()
	ExportTriggers("All")
endfunc


; The whole [Sentinels] section, dropping straight back through ImportSentinels().
func ExportSentinels()
	if not IsArray(KeyBindIniReadSection($ini_path, $SENTINELS_SECTION)) then return false
	local $single[2] = [1, $SENTINELS_SECTION]
	return ExportIniSections($single, "save_hotkeys", "Sentinels")
endfunc


; Prompts for a HotKey scope and exports it to a chosen file.
; Used by the tray export menu.
;
func ExportTrayHotKeys()
	local $scope = ChooseExportScope("Export which HotKeys?", HotKeyScopeOptions())
	if $scope = "" then return false
	return ExportHotKeys($scope)
endfunc


; Prompts for a trigger scope and exports it to a chosen file.
; Used by the tray export menu.
;
func ExportTrayTriggers()
	local $scope = ChooseExportScope("Export which triggers?", TriggerScopeOptions())
	if $scope = "" then return false
	return ExportTriggers($scope)
endfunc


; Exports every HotKey, trigger and Sentinel section plus schedules.
; Dumps the dated data backup alongside. Used by the tray export
; everything item and the Options Export All button.
;
func ExportTrayEverything()
	local $sections = HotKeySections()
	local $count = $sections[0]
	ReDim $sections[$count+5]
	$sections[$count+1] = $WINTRIGGERS_SECTION
	$sections[$count+2] = $EVENTTRIGGERS_SECTION
	$sections[$count+3] = $CLIPBOARDTRIGGERS_SECTION
	$sections[$count+4] = $SENTINELS_SECTION
	$sections[0] = $count+4
	if not ExportIniSections($sections, "save_hotkeys", "Everything") then return false
	ExportDataDirZip(DeTokenizeString(FixPathSlashes(KeyBindIniRead($ini_path, $my_name, "save_hotkeys", @MyDocumentsDir))))
	ExportAllSchedules()
	return true
endfunc



; Export everything like ExportTrayEverything(), but into one zip file.
; Stages the ini sections plus schedules in a KeyBind Export folder in
; temp, then zips the folder to a chosen archive with ZipAddFolder().
; Same dated file names as the loose exports, same
; save_hotkeys path. The dated data backup lands beside the archive.
; Used by the tray export everything as zip item.
;
func ExportTrayEverythingZip()
	debug("ExportTrayEverythingZip()   ------------------------------------->", @ScriptLineNumber, 3)

	local $stamped = StringRegExpReplace(GetUserDate($ini_path, $my_name, "date_format") & " " & @Hour & "." & @Min, '[\\/:*?"<>|]', "-")
	local $export_name = "KeyBind Export " & $stamped
	local $stage = KeyBindTempDir() & "\" & $export_name
	if FileExists($stage) then DirRemove($stage, 1)
	if not DirCreate($stage) then return false

	local $sections = HotKeySections()
	local $count = $sections[0]
	redim $sections[$count+5]
	$sections[$count+1] = $WINTRIGGERS_SECTION
	$sections[$count+2] = $EVENTTRIGGERS_SECTION
	$sections[$count+3] = $CLIPBOARDTRIGGERS_SECTION
	$sections[$count+4] = $SENTINELS_SECTION
	$sections[0] = $count+4

	local $everything_file = $stage & "\Everything [" & $stamped & "].ini"
	for $i = 1 to $sections[0]
		local $section_data = KeyBindIniReadSection($ini_path, $sections[$i])
		if IsArray($section_data) then
			if not IniWriteSection($everything_file, $sections[$i], $section_data) then
				DirRemove($stage, 1)
				return false
			endif
		endif
	next

	if FileExists($ini_schedules) then
		if not FileCopy($ini_schedules, $stage & "\Schedules [" & $stamped & "].ini", $FLAG_OVERWRITE) then
			DirRemove($stage, 1)
			return false
		endif
	endif

	local $save_to = DeTokenizeString(FixPathSlashes(KeyBindIniRead($ini_path, $my_name, "save_hotkeys", @MyDocumentsDir)))
	local $zip_path = FileSaveDialog("Save everything backup..", $save_to, "Zip archives (*.zip)", $FD_PROMPTOVERWRITE, $export_name & ".zip")
	if @error or not $zip_path then
		DirRemove($stage, 1)
		return false
	endif
	IniWrite($ini_path, $my_name, "save_hotkeys", GetParent($zip_path))
	if StringLower(StringRight($zip_path, 4)) <> ".zip" then $zip_path &= ".zip"
	local $tmp_zip = $zip_path & ".tmp"
	FileDelete($tmp_zip)

	local $zipped = ZipAddFolder($tmp_zip, $stage)
	DirRemove($stage, 1)
	if not $zipped then
		FileDelete($tmp_zip)
		return false
	endif
	if not FileMove($tmp_zip, $zip_path, $FLAG_OVERWRITE) then
		FileDelete($tmp_zip)
		return false
	endif
	if not ExportDataDirZip(GetParent($zip_path)) then return false
	MessageON($TIP_TITLE, "Everything zipped.", 2000)
	return true
endfunc





; Asks how to export the Scripts folder, then runs the chosen
; method: flat files, a folder tree, or a zip.
;
func ExportTrayScripts()
	debug("ExportTrayScripts()   ------------------------------------------->", @ScriptLineNumber, 3)
	local $methods[4] = [3, "Save to folder", "Recreate folder tree", "Zip into one backup"]
	local $choice = UserDialog("Export Scripts", "How should your scripts be exported?", $methods, default, default, 0, true, false, true, _
								$HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, $ini_path, $my_name, true, true, _
								"shell32.dll", 24, IsHWnd($GUI_configeditor) ? $GUI_configeditor : 0)
	if $choice = "" then return false
	switch $choice
		case 1
			return ExportScriptsFlat()
		case 2
			return ExportScriptsTree()
		case 3
			return ExportScriptsZip()
	endswitch
	return false
endfunc


; Master scripts folder name, honouring a custom scripts_dir.
;
func ScriptsDirName()
	local $scripts_root = $scripts_dir
	CRT($scripts_root)
	local $scripts_name = Basename($scripts_root)
	if not $scripts_name then $scripts_name = "Scripts"
	return $scripts_name
endfunc


; Where scripts were last exported. All three methods share it, falling
; back to the documents folder when unset or gone.
;
func LastExportDir()
	local $last_dir = KeyBindIniRead($ini_path, $my_name, "last_export_dir", @MyDocumentsDir)
	if not FileExists($last_dir) then $last_dir = @MyDocumentsDir
	return $last_dir
endfunc


; Dump every .kc under the scripts folder into one chosen folder. Nested files
; take their relative path with separators swapped for "~", so test.kc stays
; test.kc and foobar\test.kc lands as foobar~test.kc, always unique.
;
func ExportScriptsFlat()
	local $dest_dir = FileSelectFolder("Choose a folder for the exported scripts..", "", BitOr($FSF_CREATEBUTTON, $FSF_NEWDIALOG, $FSF_EDITCONTROL), LastExportDir(), 0)
	if @error or not $dest_dir then return false
	IniWrite($ini_path, $my_name, "last_export_dir", $dest_dir)
	local $scripts_root = $scripts_dir
	CRT($scripts_root)
	local $files = RecurseDir($scripts_root, "*.kc")
	if not IsArray($files) then
		MessageON($TIP_TITLE, "There are no scripts to export.", 2000)
		return false
	endif
	local $exported = 0
	for $i = 1 to $files[0]
		local $relative = StringTrimLeft($files[$i], StringLen($scripts_root)+1)
		if FileCopy($files[$i], $dest_dir & "\" & StringReplace($relative, "\", "~"), $FLAG_OVERWRITE) then $exported += 1
	next
	if $exported then MessageON($TIP_TITLE, $exported & " script(s) exported.", 2000)
	return $exported > 0
endfunc


; Mirror the whole scripts tree under one master folder in the chosen location.
;
func ExportScriptsTree()
	local $dest_dir = FileSelectFolder("Choose where to recreate the scripts tree..", "", BitOr($FSF_CREATEBUTTON, $FSF_NEWDIALOG, $FSF_EDITCONTROL), LastExportDir(), 0)
	if @error or not $dest_dir then return false
	IniWrite($ini_path, $my_name, "last_export_dir", $dest_dir)
	if DirCopy($scripts_dir, $dest_dir & "\" & ScriptsDirName(), $FLAG_OVERWRITE) then
		MessageON($TIP_TITLE, "Scripts tree exported.", 2000)
		return true
	endif
	return false
endfunc


; Zip the whole scripts folder to a chosen Scripts.zip.
;
func ExportScriptsZip()
	local $zip_path = FileSaveDialog("Save scripts backup..", LastExportDir(), "Zip archives (*.zip)", $FD_PROMPTOVERWRITE, ScriptsDirName() & ".zip")
	if @error or not $zip_path then return false
	IniWrite($ini_path, $my_name, "last_export_dir", GetParent($zip_path))
	if StringLower(StringRight($zip_path, 4)) <> ".zip" then $zip_path &= ".zip"
	local $tmp_zip = $zip_path & ".tmp"
	FileDelete($tmp_zip)
	if not ZipAddFolder($tmp_zip, $scripts_dir) then
		FileDelete($tmp_zip)
		return false
	endif
	if not FileMove($tmp_zip, $zip_path, $FLAG_OVERWRITE) then
		FileDelete($tmp_zip)
		return false
	endif
	MessageON($TIP_TITLE, "Scripts zipped.", 2000)
	return true
endfunc


; One section, or every HotKey section when "All".
func ExportHotKeys($scope="All")
	if $scope = "All" then
		local $sections = HotKeySections()
		if not $sections[0] then return false
		return ExportIniSections($sections, "save_hotkeys", "HotKeys")
	endif
	if not IsArray(KeyBindIniReadSection($ini_path, $scope)) then return false
	local $single[2] = [1, $scope]
	return ExportIniSections($single, "save_hotkeys", $scope)
endfunc


; One trigger type, or all three when "All".
func ExportTriggers($scope="All")
	if $scope = "All" then
		local $all[4] = [3, $WINTRIGGERS_SECTION, $EVENTTRIGGERS_SECTION, $CLIPBOARDTRIGGERS_SECTION]
		return ExportIniSections($all, "save_triggers", "Triggers")
	endif
	if not IsArray(KeyBindIniReadSection($ini_path, $scope)) then return false
	local $single[2] = [1, $scope]
	return ExportIniSections($single, "save_triggers", $scope)
endfunc


; Sections containing HotKeys: every section that is not prefs, triggers,
; storage or backups. Sections with nothing readable in them are left out.
func HotKeySections()
	local $sections[1] = [0]
	local $names = KeyBindIniReadSectionNames($ini_path)
	if not IsArray($names) then return $sections
	for $i = 1 to $names[0]
		switch $names[$i]
			case $my_name, $WINTRIGGERS_SECTION, $EVENTTRIGGERS_SECTION, $CLIPBOARDTRIGGERS_SECTION, _
				$TRIGGERED_SECTION, $USER_TOKENS_SECTION, $SENTINELS_SECTION
				continueloop
		endswitch
		if not IsArray(KeyBindIniReadSection($ini_path, $names[$i])) then continueloop
		local $count = $sections[0]+1
		ReDim $sections[$count+1]
		$sections[0] = $count
		$sections[$count] = $names[$i]
	next
	return $sections
endfunc


; Scope choices for the export chooser: "All" first, Global right below it,
; then every app with HotKeys.
func HotKeyScopeOptions()
	local $sections = HotKeySections()
	local $options[1] = [0]
	AddScopeOption($options, "All")
	for $i = 1 to $sections[0]
		if $sections[$i] = $GLOBALS then continueloop
		AddScopeOption($options, $sections[$i])
	next
	; Global goes right below All, when there are global HotKeys.
	for $i = 1 to $sections[0]
		if $sections[$i] <> $GLOBALS then continueloop
		local $count = $options[0]+1
		ReDim $options[$count+1]
		for $j = $count to 3 step -1
			$options[$j] = $options[$j-1]
		next
		$options[2] = $GLOBALS
		$options[0] = $count
		exitloop
	next
	return $options
endfunc


; Append one scope choice to a [0]-count options array.
func AddScopeOption(byref $options, $option)
	local $count = $options[0]+1
	ReDim $options[$count+1]
	$options[0] = $count
	$options[$count] = $option
endfunc


; Scope choices for the export chooser: "All" first, then each trigger type.
func TriggerScopeOptions()
	local $options[5] = [4, "All", $WINTRIGGERS_SECTION, $EVENTTRIGGERS_SECTION, $CLIPBOARDTRIGGERS_SECTION]
	return $options
endfunc


; One small scope chooser for the export buttons. Returns the chosen scope, or
; "" when cancelled. $options is a [0]-count array, $default is preselected.
func ChooseExportScope($title, $options, $default="All")
	if not IsArray($options) or not $options[0] then return ""
	local const $SCOPE_DIALOG_WIDTH = 300
	local const $SCOPE_DIALOG_HEIGHT = 78
	local $previous_event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $previous_coord_mode = AutoItSetOption("GUICoordMode", 1)
	GUISetCoord(0, 0)
	local $parent = 0
	if IsHWnd($GUI_configeditor) then $parent = $GUI_configeditor
	local $dialog_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $input_face = ReadFontPrefs("inputbox_font", $INPUTBOX_FONT_DEFAULT)
	local $dialog_ratio = $dialog_face[1]/8.5
	if $input_face[1] > $dialog_face[1] then $dialog_ratio = $input_face[1]/8.5
	local $gui_scope = GUICreate($title, Int(($SCOPE_DIALOG_WIDTH)*$dialog_ratio), Int(($SCOPE_DIALOG_HEIGHT)*$dialog_ratio), -1, -1, _
		BitOr($WS_CAPTION, $WS_POPUP, $WS_SYSMENU), $WS_EX_TOPMOST, $parent)
	GUISetFont($dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0], $gui_scope)
	local $combo_scope = GUICtrlCreateCombo("", Int((12)*$dialog_ratio), Int((10)*$dialog_ratio), Int(($SCOPE_DIALOG_WIDTH-24)*$dialog_ratio), Int((22)*$dialog_ratio), $CBS_DROPDOWNLIST)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	for $i = 1 to $options[0]
		GUICtrlSetData($combo_scope, Map($options[$i], true))
	next
	GUICtrlSetData($combo_scope, Map($default, true))
	local $button_cancel = GUICtrlCreateButton("Cancel", Int(($SCOPE_DIALOG_WIDTH-132)*$dialog_ratio), Int(($SCOPE_DIALOG_HEIGHT-35)*$dialog_ratio), Int((56)*$dialog_ratio), Int((23)*$dialog_ratio))
	local $button_ok = GUICtrlCreateButton("OK", Int(($SCOPE_DIALOG_WIDTH-68)*$dialog_ratio), Int(($SCOPE_DIALOG_HEIGHT-35)*$dialog_ratio), Int((56)*$dialog_ratio), Int((23)*$dialog_ratio), $BS_DEFPUSHBUTTON)
	local $accelerators[1][2] = [["{ESC}", $button_cancel]]
	GUISetAccelerators($accelerators, $gui_scope)
	GUISetState(@SW_SHOW, $gui_scope)
	local $return = ""
	while true
		Sleep(10)
		switch GUIGetMsg()
			case $GUI_EVENT_CLOSE, $button_cancel
				exitloop
			case $button_ok
				$return = Map(GUICtrlRead($combo_scope))
				exitloop
		endswitch
	wend
	GUIDelete($gui_scope)
	AutoItSetOption("GUICoordMode", $previous_coord_mode)
	AutoItSetOption("GUIOnEventMode", $previous_event_mode)
	return $return
endfunc



; The master ini export: every readable section lands in the chosen file, so
; exports can be collected together and round-trip through tab import.
; Titles are user facing, so show the friendly app name. File names use
; CleanPath() because raw sections can hold characters Windows forbids.
func ExportIniSections($sections, $default_save_to, $title)
	if not IsArray($sections) or not $sections[0] then return false
	local $save_to = DeTokenizeString(FixPathSlashes(KeyBindIniRead($ini_path, $my_name, $default_save_to, @MyDocumentsDir)))
	local $writable = 0
	for $i = 1 to $sections[0]
		if IsArray(KeyBindIniReadSection($ini_path, $sections[$i])) then $writable += 1
	next
	if not $writable then return false
	PrefsFileDialogOpen()
	local $display = Map($title, true)
	if not $display then $display = $title
	local $save_name = CleanPath($display) & " [" & StringRegExpReplace(GetUserDate($ini_path, $my_name, "date_format"), '[\\/:*?"<>|]', "-") & "]"
	local $save_file = FileSaveDialog("Export " & $display & " as..", $save_to, "ini files (*.ini)", 16, $save_name & ".ini")
	if not $save_file then
		PrefsFileDialogClose()
		return false
	endif
	IniWrite($ini_path, $my_name, $default_save_to, GetParent($save_file))
	for $i = 1 to $sections[0]
		local $section_data = KeyBindIniReadSection($ini_path, $sections[$i])
		if IsArray($section_data) then IniWriteSection($save_file, $sections[$i], $section_data)
	next
	PrefsFileDialogClose()
	return true
endfunc



; The master export function.
;
func ExportScheduleMaster(byref $ini_file, $default_save_to="save_inis", $preset="", $title="Settings", $all_sections=false, $collect=false)

	debug($LOG_LF)
	debug("ExportScheduleMaster(" & $ini_file & "," & $default_save_to  & "," & $preset &  "," & $title &  "," & $all_sections &  "," & $collect & ")", @ScriptLineNumber)

	local $save_to = DeTokenizeString(FixPathSlashes(KeyBindIniRead($ini_path, $my_name, $default_save_to, @MyDocumentsDir)))
	local $old_section = KeyBindIniReadSection($ini_file, $preset)
	local $label = $preset
	local $save_name = $preset
	local $opt = 16
	local $thingie = " as.."

	if $collect then
		$opt = 0 ; Don't prompt for overwrite
		$thingie = " into a new or existing collection.."
		$save_name =  $recent_collection
	endif

	; Technically, these should never action, but the user may be *really* quick, and
	; grab a menu item before it is greyed out. They also serve as a fall-back check.
	if not $all_sections and not IsArray($old_section) then return
	if $all_sections and not FileExists($ini_file) then return

	PrefsFileDialogOpen()

	if $all_sections then
		$label = "All " & $title
		$save_name = CleanPath($title) & " [" & StringRegExpReplace(GetUserDate($ini_path, $my_name, "date_format"), '[\\/:*?"<>|]', "-") & "]"
	endif

	local $save_file = FileSaveDialog( "Export " & $label & $thingie, $save_to, "ini files (*.ini)" , $opt, CleanPath($save_name) & ".ini")

	if $save_file then
		IniWrite($ini_path, $my_name, $default_save_to, GetParent($save_file))

		if $all_sections then
			; Simple is best, this way we also get the comments.
			FileCopy($ini_file, $save_file)
		else
			IniWriteSection($save_file, $preset, $old_section) ; you can add to existing ini files, make collections
		endif

		$recent_collection = CleanName($save_file)
		IniWrite($ini_path, $my_name, "recent_collection", $recent_collection)
	endif

	PrefsFileDialogClose()
endfunc








; Restores the latest deleted schedule without importing other schedules.
; Reads schedule_ records and returns UndoDeletion() success. Called by
; Shift+Delete on the Schedules tab; refuses an existing original name.
func StoreSchedulesBackup()
	debug("", @ScriptLineNumber, 3)
	debug("StoreSchedulesBackup()", @ScriptLineNumber, 3)
	if FileCopy($ini_schedules, $schedules_backup_ini, 1) then
		debug("Copied Backup: =>" & $ini_schedules & " to " & $schedules_backup_ini, @ScriptLineNumber, 2)
	endif
endfunc

func RecoverSchedulesBackup()
	return UndoDeletion("schedule")
endfunc

func RemoveSchedulesBackup()
	debug("", @ScriptLineNumber, 3)
	debug("RemoveSchedulesBackup()", @ScriptLineNumber, 3)
	FileDelete($schedules_backup_ini)
endfunc










; 	                     ###                  #
; 	###  ###               #                  #
; 	 #    #                #                  #
; 	 #    #     ###        #     ## ###       #
; 	 #    #    #   #       #      ##   #      #
; 	 ######   #     #      #      #     #     #
; 	 #    #   #######      #      #     #     #
; 	 #    #   #            #      #     #
; 	 #    #    #    #      #      ##   #     ###
; 	###  ###    ####    #######   # ###      ###
; 	                              #
; 	                              #
; 	                             ###
;
func ______________________________________HELP()
endfunc



; ToolTip Message that displays at Window XY 0,0.
func MessageON($title, $message, $time=4000)

	debug("", @ScriptLineNumber, 3)
	debug("MessageON(" & $title & "," & $message  & ")", @ScriptLineNumber, 3)

	if not $configeditor_open then return false

	local $size_array = WinGetPos($GUI_configeditor)

	if IsArray($size_array) then
		ToolTip($message, $size_array[0]+3, $size_array[1], $title, 1) ; Magic!
	endif

	AdlibRegister("ConfigMessageOFF", $time)
endfunc



func ConfigMessageOFF()
	debug("", @ScriptLineNumber, 3)
	debug("ConfigMessageOFF()", @ScriptLineNumber, 3)
	ToolTip("")
	AdlibUnRegister("ConfigMessageOFF")
endfunc



; Updates the editor help line when the text actually changed.
; Used by hover and focus handlers.
;
func SetHelp($clear=false)
	if $stored_help and not $clear then return

	if $help_text <> $previous_help_text then
		GUICtrlSetData($label_help_box, $help_text)
		$previous_help_text = $help_text
	endif
endfunc



; Shows temporary help text and schedules its revert.
; Used for momentary confirmations.
;
func SetHelpTimed($timed_text, $time=3000)
	local $my_stored_help = $help_text
	$help_text = $timed_text
	SetHelp(true) ; always override help with fresh "timed" help.
	$stored_help = $my_stored_help
	AdLibRegister("RevertTimedHelp", $time)
endfunc



; Restores the stored help text after a timed message.
; Used as the timed help callback.
;
func RevertTimedHelp()
	$help_text = $stored_help
	SetHelp(true)
	AdLibUnregister("RevertTimedHelp")
	$stored_help = false
endfunc



;	Mouse-over help system.
;	Only occurs when the mouse is inside the GUI.
;
func DoHelp()

	local $mouse_info = GUIGetCursorInfo($GUI_configeditor)

	if IsArray($mouse_info) and $mouse_info[4] <> 0 then
		switch $mouse_info[4]
			; Time.
			case $combo_hours
				$help_text = "On which hour to run the schedule?"

			case $combo_minutes
				$help_text = "On which minute to run the schedule?"

			case $combo_ampm
				$help_text = "Is that the wee small hours/morning (am) or afternoon/evening (pm)?"

			case $butt_now
				$help_text = "Set the time and date to RIGHT NOW."

			case $group_time
				$help_text = "Time Settings. Options controlling the timing of the schedule."

			; Calendar Date Picker.
			case $calendar_date_picker, $group_date
				$help_text = "Click to select a date for the schedule. Click the headings to switch years/months. " & _
							"This is only enabled for 'One Date' and custom repeating schedules, aka. anniversaries." & _
							"Note: you can use your mouse wheel to scroll back-and-forth through the months years."

			case $calendar_blinds
				$help_text = "The Calendar is disabled for " & $current_freq & " scheduling."

			; Presets.
			case $butt_del_schedule
				$help_text = "Click here to DELETE a schedule preset. Shift-click to UNDO that action. *phew!*"

			case $butt_revert_schedule
				$help_text = "Click here to revert the preset to its last-saved state."

			case $butt_save_schedule
				$help_text = "Click here to save the current preset (overwrites previous settings)." & _
				"if you type something in the combo input, this becomes an 'add' button, for saving a new preset. " & _
				"Pressing {Enter} or Ctrl+S also activates the save function."

			case $combo_presets, $group_presets
				$help_text = "Add, delete and update your schedule presets here. Right-click the chevron for " & _
							"import / export options. Drag .ini files here to import their schedules. " & _
							"NOTE: Preset need to be ENABLED (above) before they will operate."

			; Frequency.
			case $combo_frequency
				$help_text = "Choose how frequently this schedule should be run. " & _
				 "Choose from Daily, Weekdays, Weekends, One Specific Date, or a Custom Repeating Schedule."

			case $combo_custom_unit
				$help_text = "Select the interval unit. This is how often the schedule repeats."

			case $combo_custom_period
				$help_text = "Select the interval period. Choose from years (birthdays), Months, Weeks, and Days."

			case $group_frequency
				$help_text = "Frequency options. For yearly anniversaries, birthdays and such, choose ''Custom''."


			case $check_preset_enabled
				$help_text = "Enable/Disable the current schedule preset (takes effect immediately)"

			case $check_master_enabled
				$help_text = "Enable/Disable the master schedule switch (takes effect immediately)"


			; Skip Apps.
			case $group_skip, $input_schedule_skip, $butt_schedule_skip_pick
				$help_text = "The Skip List. A semicolon-separated list of programs." & $MSG_LF & _
							"If any program matching this patterns is in the foreground, this schedule will skip firing."  & $MSG_LF & _
							"Type program names, PCRE regex patters, pick via the button, or drop .exe files or shortcuts here to append program names."


			case $group_apps, $combo_apps
				$help_text = "These are your configured app triggers and global triggers. " & _
														"Select the trigger you wish to configure. "

			; Task.
			case $group_task, $input_task
				$help_text = "This is the task which will run at the scheduled time. e.g. Speak(Wake Up!|100) " & _
								"You can drag and drop .kc scripts here to insert their path into the input. " & _
								"As usual, separate multiple commands with twin asterisk ('**')."

			case $butt_test_task
				$help_text = "Test the current task directly in KeyBind. (Alt+T)"

			; All Done.
			case $butt_done
				$help_text = $ok_tip

			case else
				$help_text = $help_default_tip
		endswitch

		; Set the current mouse-over help text.
		SetHelp()
	endif
endfunc



; Is it safe to close the editor? (returns true/false)
; if there are unsaved changes, do we save them?
; The user may have already decided on a default action for this.
; if not, we ask them.
;
func SafeToClosePrefs()

	debug("", @ScriptLineNumber, 3)
	debug("SafeToClosePrefs()", @ScriptLineNumber, 3)

	local $seq_opened = BeginHookSeq()

	if not DefineUrlValid(GUICtrlRead($input_define_url)) then
		local $define_choices[3] = [2, "Close anyway", "Stay and fix"]
		local $define_answer = UserDialog("Invalid Define URL", "The Define URL is invalid and was not saved." & $MSG_LF & $MSG_LF & _
						$LOOKUP_URL_REQUIREMENTS & $MSG_LF & $MSG_LF & "Close without saving it?", _
						$define_choices, default, default, 0, true, false, false, $HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, _
						$ini_path, $my_name, true, false, "shell32.dll", 24, $GUI_configeditor, 2)
		if $define_answer <> 1 then
			EndHookSeq($seq_opened)
			return false
		endif
	endif

	if not DefineUrlValid(GUICtrlRead($input_web_search_url)) then
		local $web_choices[3] = [2, "Close anyway", "Stay and fix"]
		local $web_answer = UserDialog("Invalid Web Search URL", "The Web Search URL is invalid and was not saved." & $MSG_LF & $MSG_LF & _
						$LOOKUP_URL_REQUIREMENTS & $MSG_LF & $MSG_LF & "Close without saving it?", _
						$web_choices, default, default, 0, true, false, false, $HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, _
						$ini_path, $my_name, true, false, "shell32.dll", 24, $GUI_configeditor, 2)
		if $web_answer <> 1 then
			EndHookSeq($seq_opened)
			return false
		endif
	endif

	if HasChanged(1, $pref_size-1) then
		; There were changes. Let's spit that out for debugging purposes.
		debugPrintArray($changes, "$changes:", @ScriptLineNumber, 3)
		debug("UNSAVED CHANGES MADE!", @ScriptLineNumber, 4)
		PrefsFileDialogOpen()

		; They may have already decided about this.
		local $warn_about_changes = IniReadCheckBoxValue($ini_path, $my_name, "warn_about_changes", "")
		if $warn_about_changes = $OFF then
			EndHookSeq($seq_opened)
			return true
		endif

		; if not, let's ask.
		if $warn_about_changes <> $ON then
			local $warn_choices[3] = [2, "No", "Yes"]
			local $do_warnings = UserDialog("Warn About Unsaved Changes?", "Do you wish to be notified about unsaved changes?", _
								$warn_choices, default, default, 0, true, false, false, $HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, _
								$ini_path, $my_name, true, false, "shell32.dll", 24, $GUI_configeditor, 2)
			if $do_warnings = 1 then
				$warn_about_changes = $OFF
				IniWriteCheckBoxValue($ini_path, $my_name, "warn_about_changes", $warn_about_changes)
				EndHookSeq($seq_opened)
				return true
			endif

			if $do_warnings = 2 then
				$warn_about_changes = $ON
				IniWriteCheckBoxValue($ini_path, $my_name, "warn_about_changes", $warn_about_changes)
			endif
		endif

		; Okay, they want to be warned about unsaved changes. Let's do that.
		if $warn_about_changes = $ON then
			local $save_choices[3] = [2, "No", "Yes"]
			local $do_save_changes = UserDialog("Save Changes?", "Save changes to '" & $preset_names[$schedule_preset_index] & "'?", _
										$save_choices, default, default, 0, true, false, false, $HOOK_SUSPEND_FUNC, $HOOK_RESUME_FUNC, $HOOK_FAIL_MSG, _
										$ini_path, $my_name, true, false, "shell32.dll", 24, $GUI_configeditor, 2)

			if $do_save_changes = 2 then
				SaveAddSchedule()
				EndHookSeq($seq_opened)
				return true
			endif

			; No means forget these changes and close up; only ask again after further edits.
			ResetChanges(1, $pref_size-1)
			EndHookSeq($seq_opened)
			return true
		endif
	else
		; No changes were made, return true (you may close schedules editor).
		EndHookSeq($seq_opened)
		return true
	endif

	; Okay, not gonna exit, back to the schedule editor.
	PrefsFileDialogClose()
	EndHookSeq($seq_opened)
	return false
endfunc



; Simple, yet highly effective changes tracker.
;
; Basically, it's an array of zeros. If anything gets changed, some unique
; element is set to 1 if the setting is reverted, or manually goes back to
; previous setting, the element is set to 0. Then, when we need to check for
; changes, we simply run through the array, or any part of it, and look for 1s.
;
; Different areas of the preferences are split into "ranges".
; 	changes ranges.	(use whatever suits your needs)
; 		schedules: 1-20
; 		schemes: 21-40
; 	or whatever.
; 		alerts: 41-49
;
func HasChanged($start=1, $end=$changes[0])
	for $i = $start to $end
		if $changes[$i] = 1 then return true
	next
endfunc

; Clears a range of schedule change flags. Used after saves and reverts.
;
func ResetChanges($start=1, $end=$changes[0])
	for $i = $start to $end
		$changes[$i] = 0
	next
endfunc



; Show Add for an unsaved schedule name and Save for a saved name. Reads
; combo_presets, preset_names, changes and pref_size. Updates the save caption
; and tooltip on every field or name change, enables Delete only for saved
; names, enables Revert only for unsaved field changes, and enables Save/Add for
; changed fields or a new name. Returns no value. Selection, edit, save and
; revert handlers share this function.
func UpdateScheduleButtons()
	local $is_saved = InArray($preset_names, GUICtrlRead($combo_presets))
	local $has_changes = HasChanged(1, $pref_size-1)
	local $help_txt = " save this schedule preset with the current settings" & @TAB & "(Enter)."
	if $is_saved then
		GUICtrlSetData($butt_save_schedule, "&Save")
		GUICtrlSetState($butt_del_schedule, $GUI_ENABLE)
	else
		GUICtrlSetData($butt_save_schedule, "&Add")
		$help_txt &= @LF & " NOTE: new schedules are enabled and ready-to-go. "
		GUICtrlSetState($butt_del_schedule, $GUI_DISABLE)
	endif
	GUICtrlSetTip($butt_save_schedule, $help_txt)
	GUICtrlSetState($butt_revert_schedule, $has_changes ? $GUI_ENABLE : $GUI_DISABLE)
	GUICtrlSetState($butt_save_schedule, (not $is_saved or $has_changes) ? $GUI_ENABLE : $GUI_DISABLE)
endfunc








;	   ###     ###  ### ###   ###
;	    ##      #    #   #     #
;	   #  #     #    #    #   #
;	   #  #     #    #     # #
;	   #  #     #    #      #
;	  ######    #    #     # #
;	  #    #    #    #    #   #
;	 #      #   #    #   #     #
;	###    ###   ####   ###   ###	##	##
func ______________________________________AUX()
endfunc



; Asking KeyBind to do this, is pointless. It's likely running as admin.
; Let's do it ourself.
func CreateTestScript($command)

	debug("", @ScriptLineNumber, 3)
	debug("CreateTestScript()", @ScriptLineNumber, 3)

	if FileExists($runfile) then
		if StringInStr($command,"reload(") and StringInStr(FileRead($runfile), "reload(") then return false
	endif

	CreateRunFile()
	return FileWrite($runfile, $command & $LOG_LF)
endfunc



; Returns the stored trigger string behind one trigger list row.
; Used when editing and running triggers.
;
func GetRawWindowTrigger($item_index)

	local $item_control = _GUICtrlListView_GetItemParam($list_views[1], $item_index)

	for $i = 1 to $wintriggers_list[0]
		if $wintriggers_list[$i] = $item_control then return $wintrigger_raw[$i]
	next

	return ""
endfunc


; Returns the ini section behind one trigger list row.
; Used when editing and running triggers.
;
func GetTriggerSection($item_index)

	local $item_control = _GUICtrlListView_GetItemParam($list_views[1], $item_index)

	for $i = 1 to $wintriggers_list[0]
		if $wintriggers_list[$i] = $item_control then return $wintrigger_sections[$i]
	next

	return ""
endfunc



; When a ListView item is right-clicked - this returns data about the SELECTED
; item (the one that was right-clicked); namely an array with three values.
;
;	$array[0] = the key name
;	$array[1] = the value
;	$array[2] = the index of the ListView (the "list" item will be at +1)
;
func GetSelectedLVItemDetails(byref $list_view, byref $list); $list is only used for its count[0]

	debug("", @ScriptLineNumber, 3)
	debug("GetSelectedLVItemDetails(" & $list_view & "," & $list &  ")", @ScriptLineNumber, 3)

	local $ret[3]

	for $i = 0 to ($list[0]-1)
		if _GUICtrlListView_GetItemSelected($list_view, $i) then
			if $list_view = $list_views[1] then
				$ret[0] = GetRawWindowTrigger($i)
			else
				local $my_task_data = _GUICtrlListView_GetItem($list_view, $i, $HOTKEY_TRIGGER_COLUMN)
				$ret[0] = $my_task_data[3]
			endif

			debug("Right-Clicked		KEY: =>" & $ret[0] & "<=", @ScriptLineNumber, 5)
			local $task_column = $HOTKEY_TASK_COLUMN
			if $list_view = $list_views[1] then $task_column = $EVENTTRIGGER_TASK_COLUMN
			local $my_lvitem_data = _GUICtrlListView_GetItem($list_view, $i, $task_column)
			$ret[1] = $my_lvitem_data[3]
			debug("Right-Clicked		VALUE: =>" & $ret[1] & "<=", @ScriptLineNumber, 5)
			$ret[2] = $i
			exitloop
		endif
	next

	return $ret
endfunc




; $wintriggers_list

; Supply a ListView Control ID, and a string from the "list" you are using.
; $list is used only for its count - it is the array of items matching the left-
; hand row of the ListView, i.e. the Triggers, so we know how many items to
; check.
;
; Returns the index of the ListView item matching that string.
; You can use this index to set the selection of the ListView.
;
;
func GetLVItemIndex(byref $list_view, byref $list, $item)

	debug("", @ScriptLineNumber, 3)
	debug("GetLVItemIndex(" & $list_view & "," & $item  & ")", @ScriptLineNumber, 3)

	for $i = 0 to ($list[0]-1)
		local $trigger_column = 0
		if $list_view = $list_views[0] then $trigger_column = $HOTKEY_TRIGGER_COLUMN
		local $my_lvitem_data = _GUICtrlListView_GetItem($list_view, $i, $trigger_column)
		local $my_wintrigger = $my_lvitem_data[3]

		if $list_view = $list_views[1] then
			local $raw_trigger = GetRawWindowTrigger($i)
			local $section = GetTriggerSection($i)

			if $section = $EVENTTRIGGERS_SECTION or $section = $CLIPBOARDTRIGGERS_SECTION then
				if $raw_trigger = $item or GetSystemTriggerName($raw_trigger) = $item then return $i
				continueloop
			endif

			local $friendly_trigger = Map($raw_trigger, true, true)
			local $display_trigger = GetDisplayedWindowTrigger($friendly_trigger)

			if $raw_trigger = $item or $friendly_trigger = $item or $display_trigger = $item then
				debug("Returning ID: =>" & $i & "<=", @ScriptLineNumber, 3)
				return $i
			endif

			continueloop
		endif

		debug("ID : $my_wintrigger: " & $i & " : " & $my_wintrigger, @ScriptLineNumber, 5)

		if $my_wintrigger = $item then
			debug("Returning ID: =>" & $i & "<=", @ScriptLineNumber, 3)
			return $i
		endif
	next

	return false
endfunc



; Set the column widths if they get too small.
;
func SetColumnWidths($list_view)

	debug("", @ScriptLineNumber, 3)
	debug("SetColumnWidths(" & $list_view & ")", @ScriptLineNumber, 3)

	; Back-to-front to stop the first title disappearing!
	if $list_view = $list_views[1] then _GUICtrlListView_SetColumnWidth($list_view, $EVENTTRIGGER_TASK_COLUMN, $LVSCW_AUTOSIZE)
	_GUICtrlListView_SetColumnWidth($list_view, 1, $LVSCW_AUTOSIZE)
	_GUICtrlListView_SetColumnWidth($list_view, 0, $LVSCW_AUTOSIZE)

	if $list_view = $list_views[1] then
		local $type_width = _GUICtrlListView_GetColumnWidth($list_view, $EVENTTRIGGER_TYPE_COLUMN)
		if $type_width < $EVENTTRIGGER_TYPE_MIN_WIDTH then _GUICtrlListView_SetColumnWidth($list_view, $EVENTTRIGGER_TYPE_COLUMN, $EVENTTRIGGER_TYPE_MIN_WIDTH)
	endif

	local $trigger_column = $HOTKEY_TRIGGER_COLUMN
	if $list_view = $list_views[1] then $trigger_column = $EVENTTRIGGER_TRIGGER_COLUMN
	local $trigger_width = _GUICtrlListView_GetColumnWidth($list_view, $trigger_column)
	if $trigger_width < $LIST_COLUMN_MIN_TRIGGER then _GUICtrlListView_SetColumnWidth($list_view, $trigger_column, $LIST_COLUMN_MIN_TRIGGER)

	if $list_view = $list_views[0] then
		if $current_hotkey_app = $ALL_APPS then
			_GUICtrlListView_SetColumnWidth($list_view, $HOTKEY_APP_COLUMN, $LVSCW_AUTOSIZE)
		else
			_GUICtrlListView_SetColumnWidth($list_view, $HOTKEY_APP_COLUMN, 0)
		endif
	endif

	FitListColumnsToWidth($list_view)
endfunc



; Expand the task column to fill the list's inner width, when there
; is spare space. Leaves column widths from content autosize alone when the
; content is wider than the list, so the horizontal scrollbar still appears.
; $fill_column picks the filling column, $parent owns the list. $measure
; re-autosizes the fill column and stores its content width; a live drag
; passes false to reuse the stored width instead. Falls back to measuring
; when nothing is stored yet; other lists always measure.
func FitListColumnsToWidth($list_view, $fill_column=1, $parent=$GUI_configeditor, $measure=true)

	debug("FitListColumnsToWidth(" & $list_view & ")", @ScriptLineNumber, 3)

	local $list_position = ControlGetPos($parent, "", $list_view)
	if not IsArray($list_position) then return false

	; Measure the content width, then fill only if space is spare.
	local $task_column = $fill_column
	if $list_view = $list_views[0] then $task_column = $HOTKEY_TASK_COLUMN
	if $fill_column = 1 and $list_view = $list_views[1] then $task_column = $EVENTTRIGGER_TASK_COLUMN
	local $content_width = -1
	if not $measure then
		if $list_view = $list_views[0] then $content_width = $hotkey_fit_content
		if $list_view = $list_views[1] then $content_width = $wintrigger_fit_content
	endif
	if $content_width < 0 then
		_GUICtrlListView_SetColumnWidth($list_view, $task_column, $LVSCW_AUTOSIZE)
		$content_width = _GUICtrlListView_GetColumnWidth($list_view, $task_column)
		if $list_view = $list_views[0] then $hotkey_fit_content = $content_width
		if $list_view = $list_views[1] then $wintrigger_fit_content = $content_width
	endif
	local $fill_width = $list_position[2]-$LIST_COLUMN_FILL_ADJUST

	for $column = 0 to $task_column-1
		$fill_width -= _GUICtrlListView_GetColumnWidth($list_view, $column)
	next

	if _GUICtrlListView_GetItemCount($list_view) > _GUICtrlListView_GetCounterPage($list_view) then
		local $scrollbar = DllCall("user32.dll", "int", "GetSystemMetrics", "int", 2)
		if IsArray($scrollbar) then $fill_width -= $scrollbar[0]
	endif

	if $fill_width > $content_width then _GUICtrlListView_SetColumnWidth($list_view, $task_column, $fill_width)
	return true
endfunc



; Task Context Menu.
; Each Task gets one.
func AddTaskContextMenu($title, $trigger, $type=$HOTKEY, $file_menu=false, $raw_key="", $dup_label="")
	GUISwitch($GUI_configeditor)

	debug("", @ScriptLineNumber, 5)
	debug("AddTaskContextMenu("&$title & "," & $trigger  & "," & $type & "," & $file_menu & ")", @ScriptLineNumber, 3)

	local $toggle_text = "Disable '" & $trigger & "'"
	if $raw_key <> "" and TriggerDisabled($raw_key) then $toggle_text = "Enable '" & $trigger & "'"

	if $type = $HOTKEY and MapExists($hotkey_row_menus, $title) then GUICtrlDelete($hotkey_row_menus[$title])
	local $menu = GUICtrlCreateContextMenu($title)
	if $type = $HOTKEY then $hotkey_row_menus[$title] = $menu
	GUICtrlCreateMenuitem("Edit '" & $trigger & "'", $menu)
	GUICtrlSetOnEvent(-1, "EditTrigger")

	if $type = $HOTKEY then
		GUICtrlCreateMenuitem("", $menu)
		GUICtrlCreateMenuitem("Copy Task to another app", $menu)
		GUICtrlSetOnEvent(-1, "CopyTask")
		GUICtrlCreateMenuitem("", $menu)
		GUICtrlCreateMenuitem("Move Task to another app", $menu)
		GUICtrlSetOnEvent(-1, "MoveTask")
	endif

	GUICtrlCreateMenuitem("", $menu)
	GUICtrlCreateMenuitem("Copy Task to ClipBoard", $menu)
	GUICtrlSetOnEvent(-1, "TaskToClipBoard")
	GUICtrlCreateMenuitem("", $menu)
	GUICtrlCreateMenuitem("Replace with current Task", $menu)
	GUICtrlSetOnEvent(-1, "ReplaceTask")

	if $type = $WINTRIGGERS_SECTION then
		GUICtrlCreateMenuitem("", $menu)
		GUICtrlCreateMenuitem("Toggle 'Always Trigger'", $menu)
		GUICtrlSetOnEvent(-1, "AlwaysTrigger")
		GUICtrlCreateMenuitem("Toggle 'Exact Title Match'", $menu)
		GUICtrlSetOnEvent(-1, "AlwaysMatch")
		GUICtrlCreateMenuitem("", $menu)
		GUICtrlCreateMenuitem("Test this Window Trigger", $menu)
		GUICtrlSetOnEvent(-1, "WinTriggerTest")
	endif

	if $file_menu then
		debug("Adding Script File Edit Menu =>", @ScriptLineNumber, 4)
		GUICtrlCreateMenuitem("", $menu)
		GUICtrlCreateMenuitem("Edit script file", $menu)
		GUICtrlSetOnEvent(-1, "EditTaskScript")
	endif

	GUICtrlCreateMenuitem("", $menu)
	GUICtrlCreateMenuitem($toggle_text, $menu)
	GUICtrlSetOnEvent(-1, "ToggleTaskEnabled")
	GUICtrlCreateMenuitem("", $menu)
	GUICtrlCreateMenuitem("Delete '" & $trigger & "'", $menu)
	GUICtrlSetOnEvent(-1, "DeleteTask")

	if $type = $HOTKEY and $dup_label <> "" then
		GUICtrlCreateMenuitem("", $menu)
		GUICtrlCreateMenuitem("Remove duplicate HotKey: " & $dup_label, $menu)
		GUICtrlSetOnEvent(-1, "RemoveDuplicateHotKey")
	endif

	return true
endfunc



; Some input/dialog opening in front of schedule editor.
func PrefsFileDialogOpen()
	if not IsHWnd($GUI_configeditor) then return false
	WinSetOnTop($GUI_configeditor, "", 0)
	GUISetState(@SW_DISABLE, $GUI_configeditor)
	; on top status is only disabled for file dialogs, else gui paint issues
	return true
endfunc



; And back again.
func PrefsFileDialogClose()
	if not IsHWnd($GUI_configeditor) then return false
	GUISetState(@SW_ENABLE, $GUI_configeditor)
	WinSetOnTop($GUI_configeditor, "", A2RBool($always_on_top))
	WinActivate($GUI_configeditor)
	return true
endfunc



; Edit the schedules ini file.
func EditSchedulesIni()
	OpenSomething($ini_schedules)
endfunc



; Flips the editor always-on-top flag and saves it with feedback.
; Used by the tray and options toggle.
;
func ToggleAlwaysOnTop()
	debug("", @ScriptLineNumber, 3)
	debug("ToggleAlwaysOnTop()", @ScriptLineNumber, 3)
	TogglePref($always_on_top)
	WinSetOnTop($GUI_configeditor, "", A2RBool($always_on_top))
	SaveTrayPref($tray_always_on_top, $always_on_top, "always_on_top")
	MessageON($TIP_TITLE, "Always On-Top is " & Human($always_on_top) & ".", 2000)
endfunc



; Add new strings from the built-in copy without replacing user values or comments.
;
func UpgradeStringsIni()

	debug("", @ScriptLineNumber, 3)
	debug("UpgradeStringsIni()", @ScriptLineNumber, 3)

	local $wrote = 0

	if not FileExists($strings_ini) then
		FileInstall("./Resources/Strings.ini", $strings_ini)
		StageDefaultStringsIni()
	else
		; Stage a fresh built-in master copy.
		; It stays put as the session's source of truth until shutdown cleans it up.
		$default_strings_ini = KeyBindTempDir() & "\MASTER_Strings.ini"
		FileDelete($default_strings_ini)
		if not FileInstall("./Resources/Strings.ini", $default_strings_ini, $FC_OVERWRITE) then
			$default_strings_ini = ""
			return false
		endif
		local $tmp_strings_ini = $default_strings_ini
		local $existing_sections = KeyBindIniReadSectionNames($tmp_strings_ini)

		; Interrogate user ini file for missing prefs and add default/new prefs as required.
		if IsArray($existing_sections) then
			for $i = 1 to $existing_sections[0]
				; User history is never touched by defaults.
				if $existing_sections[$i] = $HISTORY_SECTION then continueloop
				local $this_section_data = KeyBindIniReadSection($tmp_strings_ini, $existing_sections[$i])
				local $user_section_data = KeyBindIniReadSection($strings_ini, $existing_sections[$i])

				if IsArray($this_section_data) then
					for $k = 1 to $this_section_data[0][0]
						local $key_exists = false

						if IsArray($user_section_data) then
							for $j = 1 to $user_section_data[0][0]
								if $user_section_data[$j][0] = $this_section_data[$k][0] then
									$key_exists = true
									exitloop
								endif
							next
						endif

						if not $key_exists then
							if not BackupStringsIni() then
								debug("UpgradeStringsIni() backup failed, upgrade skipped.", @ScriptLineNumber, 1)
								return false
							endif
							IniWrite($strings_ini, $existing_sections[$i], $this_section_data[$k][0], $this_section_data[$k][1])
							$wrote += 1
						elseif $existing_sections[$i] = "Keys" and $this_section_data[$k][0] = "Available Keys" then
							if MergePipeListPref($strings_ini, "Keys", "Available Keys", $this_section_data[$k][1]) then $wrote += 1
						endif
					next
				endif
			next
		endif

		; The pristine copy stays behind as the session truth file now.
		; OnExit() deletes it.
	endif

	debug("Strings.ini updated. Wrote: " & $wrote & " ini settings", @ScriptLineNumber, 2)
	return true
endfunc




; Drop default Strings.ini as the session file, a source of TRUTH!
; (If no copy yet exists).
;
func StageDefaultStringsIni()
	if $default_strings_ini <> "" and FileExists($default_strings_ini) then return true
	$default_strings_ini = KeyBindTempDir() & "\MASTER_Strings.ini"
	FileDelete($default_strings_ini)
	if FileInstall("./Resources/Strings.ini", $default_strings_ini, $FC_OVERWRITE) then return true
	$default_strings_ini = ""
	return false
endfunc



; Dated copy of the user Strings ini, once per session, before first write.
; The date stamp follows the user's Tasks & Paths date format. Stored via
; the master backup setting, like the version-upgrade ini backups. The
; flag sets only after a backup succeeds, so a failed attempt retries on
; the next write instead of passing silently.
;
func BackupStringsIni()
	if $strings_ini_backed_up then return true
	local $stamp = GetUserDate($ini_path, $my_name, "date_format")
	$stamp = StringRegExpReplace($stamp, '[\\/:*?"<>|]', "-")
	if not BackupDataFile($strings_ini, "[" & $stamp & "@" & @Hour & "." & @Min & "]Strings.ini") then return SetError(1, 0, false)
	$strings_ini_backed_up = true
	return true
endfunc



; Append default pipe-list items the user lacks, keeping their order first.
;
func MergePipeListPref($ini, $section, $key, $default_value)
	local $user_value = KeyBindIniRead($ini, $section, $key, "")
	if not $user_value then return false
	local $user_items = StringSplit($user_value, "|", $STR_ENTIRESPLIT)
	local $default_items = StringSplit($default_value, "|", $STR_ENTIRESPLIT)
	local $merged = $user_value
	local $changed = false
	for $i = 1 to $default_items[0]
		local $found = false
		for $j = 1 to $user_items[0]
			if $user_items[$j] = $default_items[$i] then
				$found = true
				exitloop
			endif
		next
		if not $found then
			$merged &= "|" & $default_items[$i]
			$changed = true
		endif
	next
	if not $changed then return false
	if not BackupStringsIni() then return false
	IniWrite($ini, $section, $key, $merged)
	return true
endfunc




; GUI-Activate-on-tray-hover
;
; This looks simple, and is, but provides BIG functionality! Essentially,
; this is how to fire ONE "event" on a mousover the tray icon, as opposed
; to multiple, uncontrollable events. You can even set the hover sensitivity!
;
; They can set the sensitivity from 1 (min sensitivity = one second to show)
; up to 10 (max sensitivity = show gui immediately). Remember to setup, so.
;
;	$hover_to_show = IniReadCheckboxValue($ini_path, $my_name, "hover_to_show", $ON) ; $ON = $GUI_CHECKED
;	$hover_sensitivity = Abs(Int(IniRead($ini_path, $my_name, "hover_sensitivity", 10)))
;	if $hover_sensitivity > 10 then $hover_sensitivity = 10
;	global $hover_timestamp = 0
;	TraySetOnEvent($TRAY_EVENT_MOUSEOVER, "ActivateEditorWindow") ; hover
;
func ActivateEditorWindow()

	; This variable is dynamically set, elsewhere.
	if not $configeditor_open then return
	if $hover_to_show = $OFF then return

	if $hover_timestamp = 0 or TimerDiff($hover_timestamp) > 1000 then
		$hover_timestamp = TimerInit()
	endif

	local $diff = TimerDiff($hover_timestamp)

	if $diff > ((11 - $hover_sensitivity) * 100) then
		$hover_timestamp = 0
		WinSetOnTop($GUI_configeditor, "", 0)
		WinSetOnTop($GUI_configeditor, "", A2RBool($always_on_top))
		Sleep(100)
		WinActivate($GUI_configeditor)
		;RePaintGUI($GUI_configeditor)
	endif
endfunc




; Choose a name and trigger type before opening the type-specific editor.
;
func GetTriggerNameAndType($existing_name="", $edit=false, $existing_type="Window")

	local const $TRIGGER_DIALOG_WIDTH = 310
	local const $TRIGGER_DIALOG_HEIGHT = 59
	local const $TRIGGER_TYPE_PREF = "last_trigger_type"
	local $selected_type = $existing_type

	if not $edit then
		$selected_type = KeyBindIniRead($ini_path, $my_name, $TRIGGER_TYPE_PREF, "Window")
		if $selected_type <> "Window" and $selected_type <> "System" and $selected_type <> "ClipBoard" then $selected_type = "Window"
	endif

	local $previous_event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $previous_coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $title = "New Trigger"
	if $edit then $title = "Edit Trigger"
	local $trigger_spot = DialogRecallPos($title, $ini_path, $my_name)
	local $trigger_x = $trigger_spot[0]
	local $trigger_y = $trigger_spot[1]
	local $dialog_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $input_face = ReadFontPrefs("inputbox_font", $INPUTBOX_FONT_DEFAULT)
	local $dialog_ratio = $dialog_face[1]/8.5
	if $input_face[1] > $dialog_face[1] then $dialog_ratio = $input_face[1]/8.5
	local $gui_trigger = GUICreate($title, Int(($TRIGGER_DIALOG_WIDTH)*$dialog_ratio), Int(($TRIGGER_DIALOG_HEIGHT)*$dialog_ratio), $trigger_x, $trigger_y, _
		BitOr($WS_CAPTION, $WS_POPUP, $WS_SYSMENU), $WS_EX_TOPMOST, $GUI_configeditor)
	GUISetFont($dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0], $gui_trigger)

	GUICtrlCreateLabel("Name:", Int((5)*$dialog_ratio), Int((6)*$dialog_ratio), Int((45)*$dialog_ratio), Int((20)*$dialog_ratio))
	local $input_name = GUICtrlCreateInput($existing_name, Int((55)*$dialog_ratio), Int((5)*$dialog_ratio), Int((250)*$dialog_ratio), Int((22)*$dialog_ratio), $ES_AUTOHSCROLL)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetTip(-1, "The name shown in the Trigger list." & $MSG_LF & "This can be anything you want, something you can use to identify the trigger in the list.")
	GUICtrlSetState(-1, $GUI_FOCUS)
	_GUICtrlEdit_SetSel($input_name, 0, -1)

	GUICtrlCreateLabel("Type:", Int((5)*$dialog_ratio), Int((34)*$dialog_ratio), Int((45)*$dialog_ratio), Int((20)*$dialog_ratio))
	local $combo_type = GUICtrlCreateCombo("", Int((55)*$dialog_ratio), Int((32)*$dialog_ratio), Int((140)*$dialog_ratio), Int((22)*$dialog_ratio), BitOr($WS_TABSTOP, $CBS_DROPDOWNLIST, $CBS_AUTOHSCROLL, $WS_VSCROLL))
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetData(-1, "WindowSystemClipBoard", $selected_type)
	if $edit then GUICtrlSetState($combo_type, $GUI_DISABLE)
	GUICtrlSetTip(-1, "Choose the type of event to trigger KeyBind." & $MSG_LF & "Either a window being activated, the ClipBoard changing, or a some system event.")

	local $button_cancel = GUICtrlCreateButton("Cancel", Int((200)*$dialog_ratio), Int((32)*$dialog_ratio), Int((60)*$dialog_ratio), Int((22)*$dialog_ratio))
	local $button_ok = GUICtrlCreateButton("OK", Int((265)*$dialog_ratio), Int((32)*$dialog_ratio), Int((40)*$dialog_ratio), Int((22)*$dialog_ratio), $BS_DEFPUSHBUTTON)
	local $accelerators[1][2] = [["{ESC}", $button_cancel]]
		GUISetAccelerators($accelerators, $gui_trigger)
		GUISetState(@SW_SHOW, $gui_trigger)
		PadDialogInputs($gui_trigger)
		local $restart_hooks = DialogHooksSuspend()

	local $return = false
	local $error = 0

	while true
		Sleep(10)
		switch GUIGetMsg()
			case $GUI_EVENT_CLOSE, $button_cancel
				$error = 1
				exitloop

			case $button_ok
				local $name = StringStripWS(GUICtrlRead($input_name), $STR_STRIP_ENDS)

				if $name = "" then
					UserDialog($title, "Enter a name for the trigger.", $USER_DIALOG_OK)
					GUICtrlSetState($input_name, $GUI_FOCUS)
					continueloop
				endif

				if $edit and $existing_type = "Window" and $name <> $existing_name and KeyBindIniRead($strings_ini, $TITLE_MAPPINGS_SECTION, $name, "") <> "" then
					UserDialog($title, "That name is already in use.", $USER_DIALOG_OK)
					GUICtrlSetState($input_name, $GUI_FOCUS)
					continueloop
				endif

				local $details[2] = [$name, GUICtrlRead($combo_type)]
				$return = $details
				exitloop
		endswitch
	wend

	if not $edit and GUICtrlRead($combo_type) <> $selected_type then _
		IniWrite($ini_path, $my_name, $TRIGGER_TYPE_PREF, GUICtrlRead($combo_type))
	DialogSavePos($title, WinGetPos($gui_trigger), $ini_path, $my_name)
	DialogHooksResume($restart_hooks)
	GUIDelete($gui_trigger)
	AutoItSetOption("GUICoordMode", $previous_coord_mode)
	AutoItSetOption("GUIOnEventMode", $previous_event_mode)
	return SetError($error, 0, $return)
endfunc



; One-line help for each system event, shown on the event list in the
; Choose System Event dialog. Refreshed on every pick, rebuild or not.
func GetSystemEventTip($event)

	switch $event
		case "Lock"
			return "Runs when you lock Windows."
		case "Unlock"
			return "Runs when you unlock Windows."
		case "Login"
			return "Runs when you sign in and KeyBind starts with Windows."
		case "Logout"
			return "Runs as you sign out; keep this task short."
		case "Startup"
			return "Runs once when KeyBind starts with Windows after you sign in."
		case "Shutdown"
			return "Runs as Windows shuts down or restarts; keep it quick."
		case "Sleep"
			return "Runs just before the PC sleeps; keep it short."
		case "Wake"
			return "Runs after the PC wakes up."
		case "Idle"
			return "Runs after the minutes pass with no keyboard or mouse input."
		case "IdleEnd"
			return "Runs when you return after being away for so-many minutes."
		case "USBIn"
			return "Runs when a matching drive is plugged in; empty matches any drive."
		case "USBOut"
			return "Runs when a matching drive is unplugged."
		case "NetworkUp"
			return "Runs when the network connects; checks take a moment."
		case "NetworkDown"
			return "Runs when the network drops; checks take a moment."
		case "OnAC"
			return "Runs when the charger plugs in and PC begins using mains power."
		case "OnBattery"
			return "Runs when the charger unplugs and the PC begins using battery power."
		case "BatteryLow"
			return "Runs when the battery runs low. Laptops only."
		case "ProcessStart"
			return "Runs when the program starts; KeyBind checks every couple of seconds."
		case "ProcessEnd"
			return "Runs when the program stops; KeyBind checks every couple of seconds."
		case "BluetoothConnect"
			return "Runs when a Bluetooth device connects."
		case "BluetoothDisconnect"
			return "Runs when a Bluetooth device disconnects."
		case "DisplayChange"
			return "Runs when screens change; a count only fires for that many screens."
		case "AudioChange"
			return "Runs when the sound output swaps; KeyBind checks every few seconds."
		case "WifiChange"
			return "Runs when the wifi network changes; empty matches any network."
	endswitch

	return "The system event that runs your task."
endfunc



; Tip for the minutes box of an Idle or IdleEnd trigger.
func GetIdleMinutesTip($event)

	if $event = "IdleEnd" then return "Whole minutes away that count before returning runs the task."
	return "Whole minutes with no keyboard or mouse input before the task runs."
endfunc




; Label and tip for the match box of USB, display and wifi triggers.
; Returns a two-item array with the label text and the input tip for the event.
func GetMatchBoxText($event)
	local $text[2] = ["Match:", "Drive letter, label or volume ID; leave it empty to trigger on *any* drive"]
	if $event = "DisplayChange" then
		$text[0] = "Count:"
		$text[1] = "Monitor count, e.g. 2; leave it empty to trigger on any display change"
	elseif $event = "WifiChange" then
		$text[1] = "Network name; leave it empty to trigger on any network change"
	endif
	return $text
endfunc



; Shows the system event chooser dialog for new or existing triggers.
; Used when a system trigger is created or edited.
;
func GetSystemEvent($existing_event="")

	local const $EVENT_DIALOG_WIDTH = 280
	local const $IDLE_DIALOG_WIDTH = 385
	local const $PROCESS_DIALOG_WIDTH = 510
	local const $USB_DIALOG_WIDTH = 510
	local const $EVENT_DIALOG_HEIGHT = 32
	local const $SYSTEM_EVENT_PREF = "last_system_event"
	local $selected_event = GetSystemTriggerEvent($existing_event)
	if $selected_event = "" then $selected_event = KeyBindIniRead($ini_path, $my_name, $SYSTEM_EVENT_PREF, "Lock")
	local $initial_event = $selected_event
	local $minutes = GetSystemTriggerMinutes($existing_event)
	local $exe = GetSystemTriggerParam($existing_event)
	local $filter = GetSystemTriggerParam($existing_event)
	local $previous_event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $previous_coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $return = ""
	local $error = 0
	local $finished = false
	local $button_choose
	local $event_spot = DialogRecallPos($TIP_EVENT, $ini_path, $my_name)
	local $dialog_x = $event_spot[0]
	local $dialog_y = $event_spot[1]
	local $restart_hooks = DialogHooksSuspend()
	local $event_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $input_face = ReadFontPrefs("inputbox_font", $INPUTBOX_FONT_DEFAULT)
	local $event_ratio = $event_face[1]/8.5
	if $input_face[1] > $event_face[1] then $event_ratio = $input_face[1]/8.5
	local $event_label_h = Int(20*$event_ratio), $event_control_h = Int(22*$event_ratio)
	local $event_top_l = Int(6*$event_ratio), $event_top_c = Int(5*$event_ratio)
	local $event_cancel_w = Int(50*$event_ratio), $event_ok_w = Int(40*$event_ratio)

	while true
		local $idle = $selected_event = "Idle"
		local $idle_end = $selected_event = "IdleEnd"
		local $timed = $idle or $idle_end
		local $process = $selected_event = "ProcessStart" or $selected_event = "ProcessEnd"
		local $usb = $selected_event = "USBIn" or $selected_event = "USBOut"
		local $display = $selected_event = "DisplayChange"
		local $wifi = $selected_event = "WifiChange"
		local $match_event = $usb or $display or $wifi
		local $dialog_width = Int($EVENT_DIALOG_WIDTH*$event_ratio)
		if $timed then $dialog_width = Int($IDLE_DIALOG_WIDTH*$event_ratio)
		if $process then $dialog_width = Int($PROCESS_DIALOG_WIDTH*$event_ratio)
		if $match_event then $dialog_width = Int($USB_DIALOG_WIDTH*$event_ratio)
		local $gui_event = GUICreate($TIP_EVENT, $dialog_width, Int($EVENT_DIALOG_HEIGHT*$event_ratio), $dialog_x, $dialog_y, _
			BitOr($WS_CAPTION, $WS_POPUP, $WS_SYSMENU), $WS_EX_TOPMOST, $GUI_configeditor)
		GUISetFont($event_face[1], $event_face[2], $event_face[3], $event_face[0], $gui_event)
		GUICtrlCreateLabel("Event:", Int(5*$event_ratio), $event_top_l, Int(35*$event_ratio), $event_label_h)
		local $combo_event = GUICtrlCreateCombo("", Int(42*$event_ratio), $event_top_c, Int(130*$event_ratio), $event_control_h, _
			BitOr($WS_TABSTOP, $CBS_DROPDOWNLIST, $CBS_AUTOHSCROLL, $WS_VSCROLL))
		GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
		GUICtrlSetTip(-1, GetSystemEventTip($selected_event))
		GUICtrlSetData(-1, StringReplace($SYSTEM_TRIGGER_EVENTS, "|", Chr(30)), $selected_event)
		local $button_left = Int(178*$event_ratio)

		if $timed then
			GUICtrlCreateLabel("After:", Int(178*$event_ratio), $event_top_l, Int(35*$event_ratio), $event_label_h)
			local $input_minutes = GUICtrlCreateInput($minutes, Int(215*$event_ratio), $event_top_c, Int(35*$event_ratio), $event_control_h, $ES_NUMBER)
			GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
			GUICtrlSetTip(-1, GetIdleMinutesTip($selected_event))
			GUICtrlCreateLabel("min", Int(252*$event_ratio), $event_top_l, Int(20*$event_ratio), $event_label_h)
			$button_left = Int(278*$event_ratio)
		endif

		if $process then
			GUICtrlCreateLabel("Program:", Int(178*$event_ratio), $event_top_l, Int(50*$event_ratio), $event_label_h)
			local $input_exe = GUICtrlCreateInput($exe, Int(230*$event_ratio), $event_top_c, Int(105*$event_ratio), $event_control_h, $ES_AUTOHSCROLL)
			GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
			GUICtrlSetTip(-1, "Program name, e.g. notepad.exe")
			$button_choose = GUICtrlCreateButton("Choose", Int(340*$event_ratio), $event_top_c, Int(55*$event_ratio), $event_control_h)
			GUICtrlSetTip(-1, "Pick the program from your files.")
			$button_left = Int(401*$event_ratio)
		endif

		if $match_event then
			local $match_text = GetMatchBoxText($selected_event)
			local $label_match = GUICtrlCreateLabel($match_text[0], Int(178*$event_ratio), $event_top_l, Int(40*$event_ratio), $event_label_h)
			local $input_filter = GUICtrlCreateInput($filter, Int(220*$event_ratio), $event_top_c, Int(175*$event_ratio), $event_control_h, $ES_AUTOHSCROLL)
			GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
			GUICtrlSetTip(-1, $match_text[1])
			$button_left = Int(401*$event_ratio)
		endif

		local $button_cancel = GUICtrlCreateButton("Cancel", $button_left, $event_top_c, $event_cancel_w, $event_control_h)
		GUICtrlSetTip(-1, "Close without choosing.")
		local $button_ok = GUICtrlCreateButton("OK", $button_left+$event_cancel_w+Int(5*$event_ratio), $event_top_c, $event_ok_w, $event_control_h, $BS_DEFPUSHBUTTON)
		GUICtrlSetTip(-1, "Use this event.")
		local $accelerators[1][2] = [["{ESC}", $button_cancel]]
		GUISetAccelerators($accelerators, $gui_event)
		GUISetState(@SW_SHOW, $gui_event)
		PadDialogInputs($gui_event)

		while true
			Sleep(10)
			switch GUIGetMsg()
				case $combo_event
					local $new_event = GUICtrlRead($combo_event)
					if $timed then $minutes = GUICtrlRead($input_minutes)
					if $process then $exe = GUICtrlRead($input_exe)
					if $match_event then $filter = GUICtrlRead($input_filter)
					local $new_match = $new_event = "USBIn" or $new_event = "USBOut" or $new_event = "DisplayChange" or $new_event = "WifiChange"

					if ($new_event = "Idle" or $new_event = "IdleEnd") <> $timed or _
						(($new_event = "ProcessStart" or $new_event = "ProcessEnd") <> $process) or _
						($new_match <> $match_event) then
					$selected_event = $new_event
					exitloop
				endif

				; Same kind of event, so the dialog stays as it is.
				; Refresh the tips, which otherwise still describe the previous event.
				$selected_event = $new_event
				GUICtrlSetTip($combo_event, GetSystemEventTip($selected_event))
				if $timed then GUICtrlSetTip($input_minutes, GetIdleMinutesTip($selected_event))
				if $match_event then
					local $same_text = GetMatchBoxText($selected_event)
					GUICtrlSetData($label_match, $same_text[0])
					GUICtrlSetTip($input_filter, $same_text[1])
				endif

				case $GUI_EVENT_CLOSE, $button_cancel
					$error = 1
					$finished = true
					exitloop

				case $button_choose
					if $process then
						local $chosen_path = FileOpenDialog("Choose a program:", @ProgramFilesDir, "Programs (*.exe)", 1, "", $gui_event)

						if not @error and $chosen_path <> "" then
							$exe = GetFileNameFromPath($chosen_path)
							GUICtrlSetData($input_exe, $exe)
						endif
					endif

				case $button_ok
					$return = GUICtrlRead($combo_event)

					if $return = "" then
						UserDialog($TIP_EVENT, "Choose an event.", $USER_DIALOG_OK)
						continueloop
					endif

					if $return = "Idle" or $return = "IdleEnd" then
						$minutes = GUICtrlRead($input_minutes)

						if not StringIsDigit($minutes) or Int($minutes) < 1 then
							UserDialog($TIP_EVENT, "Enter a whole number of minutes greater than zero.", $USER_DIALOG_OK)
							continueloop
						endif

						$return &= "@" & Int($minutes)
					endif

					if $return = "ProcessStart" or $return = "ProcessEnd" then
						$exe = StringStripWS(GUICtrlRead($input_exe), $STR_STRIPALL)

						if $exe = "" or StringInStr($exe, "|") or StringInStr($exe, "=") then
							UserDialog($TIP_EVENT, "Enter a program name, e.g. notepad.exe", $USER_DIALOG_OK)
							continueloop
						endif

						$return &= "@" & $exe
					endif

					if $return = "USBIn" or $return = "USBOut" then
						$filter = StringStripWS(GUICtrlRead($input_filter), $STR_STRIP_ENDS)

						if StringInStr($filter, "|") or StringInStr($filter, "=") then
							UserDialog($TIP_EVENT, "The match cannot contain | or =.", $USER_DIALOG_OK)
							continueloop
						endif

						if $filter <> "" then $return &= "@" & $filter
					endif

					if $return = "DisplayChange" then
						$filter = StringStripWS(GUICtrlRead($input_filter), $STR_STRIPALL)

						if $filter <> "" and (not StringIsDigit($filter) or Int($filter) < 1) then
							UserDialog($TIP_EVENT, "Enter a monitor count greater than zero, or leave it empty.", $USER_DIALOG_OK)
							continueloop
						endif

						if $filter <> "" then $return &= "@" & Int($filter)
					endif

					if $return = "WifiChange" then
						$filter = StringStripWS(GUICtrlRead($input_filter), $STR_STRIP_ENDS)

						if StringInStr($filter, "|") or StringInStr($filter, "=") then
							UserDialog($TIP_EVENT, "The match cannot contain | or =.", $USER_DIALOG_OK)
							continueloop
						endif

						if $filter <> "" then $return &= "@" & $filter
					endif

					$selected_event = GUICtrlRead($combo_event)
					$finished = true
					exitloop
			endswitch
		wend

		local $event_pos = WinGetPos($gui_event)
		if IsArray($event_pos) then
			$dialog_x = $event_pos[0]
			$dialog_y = $event_pos[1]
		endif
		GUIDelete($gui_event)
		if $finished then exitloop
	wend

	DialogHooksResume($restart_hooks)
	DialogSavePos($TIP_EVENT, $event_pos, $ini_path, $my_name)
	if $existing_event = "" and $selected_event <> $initial_event then _
		IniWrite($ini_path, $my_name, $SYSTEM_EVENT_PREF, $selected_event)
	AutoItSetOption("GUICoordMode", $previous_coord_mode)
	AutoItSetOption("GUIOnEventMode", $previous_event_mode)
	return SetError($error, 0, $return)
endfunc



; Returns the name part after the pipe in a system trigger.
; Used wherever trigger names display.
;
func GetSystemTriggerName($trigger)
	local $separator = StringInStr($trigger, "|")
	if $separator = 0 then return ""
	return StringMid($trigger, $separator+1)
endfunc



; Returns the event part before pipe and duration markers.
; Used when matching and displaying system triggers.
;
func GetSystemTriggerEvent($trigger)
	$trigger = StripDisabledMarker($trigger)
	local $separator = StringInStr($trigger, "|")
	if $separator = 0 then return ""
	local $event = StringLeft($trigger, $separator-1)
	local $duration = StringInStr($event, "@")
	if $duration then $event = StringLeft($event, $duration-1)
	return $event
endfunc



; Returns the idle minutes from a trigger, defaulting to five.
; Used when evaluating idle triggers.
;
func GetSystemTriggerMinutes($trigger)
	local const $DEFAULT_IDLE_MINUTES = 5
	local $separator = StringInStr($trigger, "|")
	if $separator = 0 then return $DEFAULT_IDLE_MINUTES
	local $duration = StringInStr($trigger, "@")
	if $duration = 0 or $duration > $separator then return $DEFAULT_IDLE_MINUTES
	local $minutes = StringMid($trigger, $duration+1, $separator-$duration-1)
	if not StringIsDigit($minutes) or Int($minutes) < 1 then return $DEFAULT_IDLE_MINUTES
	return Int($minutes)
endfunc




; The parameter after @ in a System trigger, e.g. the exe for ProcessStart.
func GetSystemTriggerParam($trigger)
	local $separator = StringInStr($trigger, "|")
	if $separator = 0 then return ""
	local $marker = StringInStr($trigger, "@")
	if $marker = 0 or $marker > $separator then return ""
	return StringMid($trigger, $marker+1, $separator-$marker-1)
endfunc



; Validates a trigger name and writes it through the event chooser.
; Used when a system trigger is saved.
;
func SaveSystemTrigger($name, $existing_trigger="", $task="")

	if StringInStr($name, "|") or StringInStr($name, "=") then
		UserDialog("System Trigger", "The name cannot contain | or =.", $USER_DIALOG_OK)
		return false
	endif

	local $event = GetSystemEvent($existing_trigger)
	if $event = "" then return false
	return WriteSystemTrigger($name, $event, $task, $existing_trigger)
endfunc



; Write a System Trigger without asking anything. The event comes from
; GetSystemEvent(), so callers show that dialog first when they need it.
;
func WriteSystemTrigger($name, $event, $task, $existing_trigger="")

	local $trigger = $event & "|" & $name
	if TriggerDisabled($existing_trigger) then $trigger = AddDisabledMarker($trigger)
	local $existing = KeyBindIniReadSection($ini_path, $EVENTTRIGGERS_SECTION)

	if IsArray($existing) then
		for $i = 1 to $existing[0][0]
			if GetSystemTriggerName($existing[$i][0]) = $name and $existing[$i][0] <> $existing_trigger then
				UserDialog("System Trigger", "That System trigger name is already in use.", $USER_DIALOG_OK)
				return false
			endif
		next
	endif

	if not IniWrite($ini_path, $EVENTTRIGGERS_SECTION, $trigger, $task) then return false
	if $existing_trigger <> "" and $existing_trigger <> $trigger then IniDelete($ini_path, $EVENTTRIGGERS_SECTION, $existing_trigger)
	InvalidateSystemTriggerUsage()
	if $configeditor_open then
		PopulateWinTriggerList()
		SelectWindowTrigger($trigger)
	endif
	return true
endfunc



func GetClipBoardTriggerName($trigger)
	return GetSystemTriggerName($trigger)
endfunc



; Returns Updated or Text from a clipboard trigger prefix.
; Used when matching and displaying clipboard triggers.
;
func GetClipBoardTriggerEvent($trigger)
	$trigger = StripDisabledMarker($trigger)
	if StringLeft($trigger, 8) = "Updated|" then return "Updated"
	if StringLeft($trigger, 5) = "Text:" then return "Text"
	return ""
endfunc



; Read the clipboard match mode and whether letter case must match.
; Reads no globals. Returns Any for non-Text triggers, an empty string for a
; malformed Text prefix, otherwise the stored mode. The case output is
; true unless the fourth colon-delimited field is 0; absent fields retain
; case-sensitive matching. Used by the chooser and ClipBoardTextMatches().
func GetClipBoardTriggerMode($trigger, byref $clipboard_matches_case)
	$clipboard_matches_case = true
	if GetClipBoardTriggerEvent($trigger) <> "Text" then return "Any"
	local $parts = StringSplit(StringLeft($trigger, StringInStr($trigger, "|")-1), ":")
	if $parts[0] < 3 then return ""
	if $parts[0] > 3 then $clipboard_matches_case = $parts[4] <> "0"
	return $parts[2]
endfunc



; Returns the decoded match pattern of a clipboard trigger.
; Used when matching clipboard content.
;
func GetClipBoardTriggerPattern($trigger)
	if GetClipBoardTriggerEvent($trigger) <> "Text" then return ""
	local $parts = StringSplit(StringLeft($trigger, StringInStr($trigger, "|")-1), ":")
	if $parts[0] < 3 or $parts[3] = "" then return ""
	return BinaryToString(Binary($parts[3]), $CLIPBOARD_UTF8_ENCODING)
endfunc



; Returns a human sentence describing a clipboard trigger.
; Used in the trigger list and dialogs.
;
func GetClipBoardTriggerDescription($trigger)
	local $event = GetClipBoardTriggerEvent($trigger)
	if $event = "Updated" then return "Fires when the ClipBoard changes, including empty and non-text content."
	local $clipboard_matches_case
	local $mode = GetClipBoardTriggerMode($trigger, $clipboard_matches_case)
	if $mode = "Any" then return "Fires when the ClipBoard contains text."
	return "Text " & StringLower($mode) & ($clipboard_matches_case ? " (case sensitive): " : " (case insensitive): ") & GetClipBoardTriggerPattern($trigger)
endfunc



; Keep the clipboard event choices readable as the chooser width changes. Reads
; clipboard_event_layout and the CLIPBOARD spacing/count constants. The map
; supplies window and control IDs, labels and fitted widths. RegisterSized()
; calls for each WM_SIZE; GetClipBoardEvent() calls once before showing.
; Allocates one third of extra width to each choice. Dropdowns fill their
; allocation; the checkbox retains its fitted caption-and-box width at the left
; of its allocation. Stretches the text input and anchors buttons below it.
; Returns GUI_RUNDEFMSG for every call, including other windows and unavailable
; client geometry.
func ClipBoardEventSized($window, $message, $parameter, $data)
	#forceref $message, $parameter, $data
	if not IsMap($clipboard_event_layout) then return $GUI_RUNDEFMSG
	if $clipboard_event_layout["window"] <> $window then return $GUI_RUNDEFMSG
	local $client = WinGetClientSize($window)
	if not IsArray($client) or $client[0] < 1 or $client[1] < 1 then return $GUI_RUNDEFMSG
	local $labels = $clipboard_event_layout["labels"], $controls = $clipboard_event_layout["controls"]
	local $label_widths = $clipboard_event_layout["label_widths"], $widths = $clipboard_event_layout["widths"]
	local $sized_label_h = $clipboard_event_layout["label_h"]
	local $sized_control_h = $clipboard_event_layout["control_h"]
	local $sized_ok_w = $clipboard_event_layout["ok_w"]
	local $sized_cancel_w = $clipboard_event_layout["cancel_w"]
	local $sized_m = Int(10*$clipboard_event_layout["ratio"]), $sized_gap = Int(5*$clipboard_event_layout["ratio"])
	local $extra = $client[0]-$clipboard_event_layout["min_width"]
	if $extra < 0 then $extra = 0
	local $x = $CLIPBOARD_DIALOG_MARGIN
	for $i = 0 to $CLIPBOARD_CHOICE_COUNT-1
		if $labels[$i] then
			GUICtrlSetPos($labels[$i], $x, $clipboard_event_layout["row1"], $label_widths[$i], $sized_label_h)
			$x += $label_widths[$i]+$CLIPBOARD_LABEL_GAP
		endif
		local $width = $widths[$i]+Int($extra*($i+1)/$CLIPBOARD_CHOICE_COUNT)-Int($extra*$i/$CLIPBOARD_CHOICE_COUNT)
		GUICtrlSetPos($controls[$i], $x, $clipboard_event_layout["combo_y"], $labels[$i] ? $width : $widths[$i], $sized_control_h)
		$x += $width+$CLIPBOARD_GROUP_GAP
	next
	GUICtrlSetPos($clipboard_event_layout["text_label"], $CLIPBOARD_DIALOG_MARGIN, _
		$clipboard_event_layout["row2"]+$clipboard_event_layout["row1"]-$clipboard_event_layout["combo_y"], $label_widths[0], $sized_label_h)
	local $input_x = $CLIPBOARD_DIALOG_MARGIN+$label_widths[0]+$CLIPBOARD_LABEL_GAP
	GUICtrlSetPos($clipboard_event_layout["input"], $input_x, $clipboard_event_layout["row2"], $client[0]-$input_x-$CLIPBOARD_GROUP_GAP, $sized_control_h)
	local $sized_buttons_y = $client[1]-8-$sized_control_h
	local $sized_ok_x = $client[0]-$sized_m-$sized_ok_w
	GUICtrlSetPos($clipboard_event_layout["cancel"], $sized_ok_x-$sized_gap-$sized_cancel_w, $sized_buttons_y, $sized_cancel_w, $sized_control_h)
	GUICtrlSetPos($clipboard_event_layout["ok"], $sized_ok_x, $sized_buttons_y, $sized_ok_w, $sized_control_h)
	return $GUI_RUNDEFMSG
endfunc


; Choose a clipboard event and its text matching rules. Reads GUI_configeditor
; as the parent and ini_path/my_name for saved position and size. An empty
; trigger selects Updated; a supplied trigger restores its event, mode, pattern
; and case choice. Returns an empty string on Cancel or close, Updated for any
; clipboard change, or Text:mode:UTF-8-hex:case for a text event, where case is
; 1 for sensitive and 0 for insensitive. The caller adds the trigger name. Saves
; geometry on every close and releases the temporary clipboard_event_layout map
; and resize registrations.
func GetClipBoardEvent($existing_trigger="")
	local const $CLIPBOARD_DIALOG_WIDTH = 440
	local const $TITLE = "Choose ClipBoard Event"
	local const $CLIPBOARD_DIALOG_HEIGHT = 95
	local $event = GetClipBoardTriggerEvent($existing_trigger)
	if $event = "" then $event = "Updated"
	local $clipboard_matches_case
	local $mode = GetClipBoardTriggerMode($existing_trigger, $clipboard_matches_case)
	local $pattern = GetClipBoardTriggerPattern($existing_trigger)
	local $previous_event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $previous_coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $clipboard_spot = DialogRecallPos($TITLE, $ini_path, $my_name)
	local $clipboard_x = $clipboard_spot[0]
	local $clipboard_y = $clipboard_spot[1]
	local $clipboard_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $input_face = ReadFontPrefs("inputbox_font", $INPUTBOX_FONT_DEFAULT)
	local $clipboard_ratio = $clipboard_face[1]/8.5
	if $input_face[1] > $clipboard_face[1] then $clipboard_ratio = $input_face[1]/8.5
	local $clipboard_w = Int($CLIPBOARD_DIALOG_WIDTH*$clipboard_ratio)
	local $clipboard_h = Int($CLIPBOARD_DIALOG_HEIGHT*$clipboard_ratio)
	local $clipboard_label_h = Int(20*$clipboard_ratio), $clipboard_control_h = Int(22*$clipboard_ratio)
	local $clipboard_row1 = Int(8*$clipboard_ratio), $clipboard_combo_y = Int(5*$clipboard_ratio), $clipboard_row2 = Int(35*$clipboard_ratio)
	local $clipboard_cancel_w = Int(55*$clipboard_ratio), $clipboard_ok_w = Int(40*$clipboard_ratio)
	local $clipboard_buttons_y = $clipboard_h-8-$clipboard_control_h
	local $clipboard_ok_x = $clipboard_w-Int(10*$clipboard_ratio)-$clipboard_ok_w
	local $gui_event = GUICreate($TITLE, $clipboard_w, $clipboard_h, $clipboard_x, $clipboard_y, _
		BitOr($WS_CAPTION, $WS_POPUP, $WS_SYSMENU, $WS_SIZEBOX), $WS_EX_TOPMOST, $GUI_configeditor)
	GUISetFont($clipboard_face[1], $clipboard_face[2], $clipboard_face[3], $clipboard_face[0], $gui_event)
	; Which board change sets it off.
	local $label_event = GUICtrlCreateLabel("Event:", Int(5*$clipboard_ratio), $clipboard_row1, Int(45*$clipboard_ratio), $clipboard_label_h)
	local $combo_event = GUICtrlCreateCombo("", Int(55*$clipboard_ratio), $clipboard_combo_y, Int(105*$clipboard_ratio), $clipboard_control_h, $CBS_DROPDOWNLIST)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetTip(-1, "Updated fires on any clipboard change; Text fires when the text matches.")
	GUICtrlSetData(-1, "UpdatedText", $event)
	; How the text must match.
	local $label_mode = GUICtrlCreateLabel("Match:", Int(170*$clipboard_ratio), $clipboard_row1, Int(45*$clipboard_ratio), $clipboard_label_h)
	local $combo_mode = GUICtrlCreateCombo("", Int(215*$clipboard_ratio), $clipboard_combo_y, Int(110*$clipboard_ratio), $clipboard_control_h, $CBS_DROPDOWNLIST)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetTip(-1, "How the clipboard text must match: anywhere inside, exactly, or as a regular expression.")
	GUICtrlSetData(-1, "AnyContainsExactRegex", $mode)
	local $check_case = GUICtrlCreateCheckbox("Case Sensitive:", Int(330*$clipboard_ratio), $clipboard_combo_y, Int(105*$clipboard_ratio), $clipboard_control_h, _
		BitOr($BS_AUTOCHECKBOX, $BS_RIGHTBUTTON, $WS_TABSTOP))
	GUICtrlSetTip(-1, "Require matching letter case. Regex uses (?-i) when checked and (?i) when unchecked; inline flags can override this.")
	if $clipboard_matches_case then GUICtrlSetState($check_case, $GUI_CHECKED)
	; What to look for.
	local $label_text = GUICtrlCreateLabel("Text:", Int(5*$clipboard_ratio), Int(38*$clipboard_ratio), Int(45*$clipboard_ratio), $clipboard_label_h)
	local $input_pattern = GUICtrlCreateInput($pattern, Int(55*$clipboard_ratio), $clipboard_row2, _
		$clipboard_w-Int(10*$clipboard_ratio)-Int(55*$clipboard_ratio), $clipboard_control_h, $ES_AUTOHSCROLL)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetTip(-1, "Text to find. Regex uses Perl-compatible Regular Expressions (PCRE).")

	if $event = "Updated" then
		GUICtrlSetState($combo_mode, $GUI_DISABLE)
		GUICtrlSetState($input_pattern, $GUI_DISABLE)
		GUICtrlSetState($check_case, $GUI_DISABLE)
	elseif $mode = "Any" then
		GUICtrlSetState($input_pattern, $GUI_DISABLE)
		GUICtrlSetState($check_case, $GUI_DISABLE)
	endif

	local $button_cancel = GUICtrlCreateButton("Cancel", $clipboard_ok_x-Int(5*$clipboard_ratio)-$clipboard_cancel_w, $clipboard_buttons_y, $clipboard_cancel_w, $clipboard_control_h)
	GUICtrlSetTip(-1, "Close without choosing.")
	local $button_ok = GUICtrlCreateButton("OK", $clipboard_ok_x, $clipboard_buttons_y, $clipboard_ok_w, $clipboard_control_h, $BS_DEFPUSHBUTTON)
	GUICtrlSetTip(-1, "Use this event.")
	local $labels[$CLIPBOARD_CHOICE_COUNT] = [$label_event, $label_mode, 0]
	local $controls[$CLIPBOARD_CHOICE_COUNT] = [$combo_event, $combo_mode, $check_case]
	local $label_widths[$CLIPBOARD_CHOICE_COUNT] = [FitLabelWidth($label_event, "Event:", 32767, 0), FitLabelWidth($label_mode, "Match:", 32767, 0), 0]
	local $combo_padding = _WinAPI_GetSystemMetrics($SM_CXVSCROLL)+10
	local $widths[$CLIPBOARD_CHOICE_COUNT] = [FitLabelWidth($combo_event, "Updated", 32767, $combo_padding), _
		FitLabelWidth($combo_mode, "Contains", 32767, $combo_padding), FitLabelWidth($check_case, "Case Sensitive:", 32767, $OPTION_CHECKBOX_PAD)]
	local $minimum_width = $label_widths[0]+$label_widths[1]+$widths[0]+$widths[1]+$widths[2]+2*($CLIPBOARD_DIALOG_MARGIN+$CLIPBOARD_LABEL_GAP+$CLIPBOARD_GROUP_GAP)
	local $text_label_width = FitLabelWidth($label_text, "Text:", 32767, 0)
	if $text_label_width > $label_widths[0] then
		$minimum_width += $text_label_width-$label_widths[0]
		$label_widths[0] = $text_label_width
	endif
	local $label_height = FitLabelHeight($label_event, "Event:", $label_widths[0], $clipboard_label_h)
	if $label_height > $clipboard_label_h then $clipboard_label_h = $label_height
	$clipboard_control_h = FitLabelHeight($input_pattern, "Ag", $widths[1], $clipboard_control_h, 8)
	$clipboard_row1 = $clipboard_combo_y+Int(($clipboard_control_h-$clipboard_label_h)/2)
	$clipboard_row2 = $clipboard_combo_y+$clipboard_control_h+Int(8*$clipboard_ratio)
	local $minimum_height = $clipboard_row2+2*$clipboard_control_h+Int(8*$clipboard_ratio)+8
	local $layout[]
	$layout["window"] = $gui_event
	$layout["ratio"] = $clipboard_ratio
	$layout["label_h"] = $clipboard_label_h
	$layout["control_h"] = $clipboard_control_h
	$layout["ok_w"] = $clipboard_ok_w
	$layout["cancel_w"] = $clipboard_cancel_w
	$layout["row1"] = $clipboard_row1
	$layout["row2"] = $clipboard_row2
	$layout["combo_y"] = $clipboard_combo_y
	$layout["text_label"] = $label_text
	$layout["labels"] = $labels
	$layout["controls"] = $controls
	$layout["label_widths"] = $label_widths
	$layout["widths"] = $widths
	$layout["min_width"] = $minimum_width
	$layout["input"] = $input_pattern
	$layout["cancel"] = $button_cancel
	$layout["ok"] = $button_ok
	$clipboard_event_layout = $layout
	for $control = $label_event to $button_ok
		GUICtrlSetResizing($control, BitOr($GUI_DOCKLEFT, $GUI_DOCKTOP, $GUI_DOCKSIZE))
	next
	local $outer = WinGetPos($gui_event), $client = WinGetClientSize($gui_event)
	local $minimum_outer_width = $minimum_width+$outer[2]-$client[0]
	local $minimum_outer_height = $minimum_height+$outer[3]-$client[1]
	RegisterMinMax($gui_event, $minimum_outer_width, $minimum_outer_height)
	RegisterSized($gui_event, "ClipBoardEventSized")
	local $saved_width = $minimum_outer_width, $saved_height = $minimum_outer_height
	if $clipboard_spot[2] > $saved_width then $saved_width = $clipboard_spot[2]
	if $clipboard_spot[3] > $saved_height then $saved_height = $clipboard_spot[3]
	WinMove($gui_event, "", default, default, $saved_width, $saved_height)
	ClipBoardEventSized($gui_event, 0, 0, 0)
	local $accelerators[1][2] = [["{ESC}", $button_cancel]]
	GUISetAccelerators($accelerators, $gui_event)
	GUISetState(@SW_SHOW, $gui_event)
	PadDialogInputs($gui_event)
	local $restart_hooks = DialogHooksSuspend()
	local $return = ""

	while true
		Sleep(10)
		switch GUIGetMsg()
			; Grey out what does not apply.
			case $combo_event, $combo_mode
				local $text_event = GUICtrlRead($combo_event) = "Text"

				if $text_event then
					GUICtrlSetState($combo_mode, $GUI_ENABLE)
				else
					GUICtrlSetState($combo_mode, $GUI_DISABLE)
				endif

				if $text_event and GUICtrlRead($combo_mode) <> "Any" then
					GUICtrlSetState($input_pattern, $GUI_ENABLE)
					GUICtrlSetState($check_case, $GUI_ENABLE)
				else
					GUICtrlSetState($input_pattern, $GUI_DISABLE)
					GUICtrlSetState($check_case, $GUI_DISABLE)
				endif

			case $GUI_EVENT_CLOSE, $button_cancel
				exitloop

			case $button_ok
				$event = GUICtrlRead($combo_event)
				$mode = GUICtrlRead($combo_mode)
				$pattern = GUICtrlRead($input_pattern)
				$clipboard_matches_case = GUICtrlRead($check_case) = $GUI_CHECKED

				$return = BuildClipBoardControlEvent($event, $mode, $pattern, $clipboard_matches_case)
				local $match_error = @error
				if $match_error then
					UserDialog("ClipBoard Event", $match_error = 2 ? "The regular expression is invalid." : "Enter text to match.", $USER_DIALOG_OK)
					continueloop
				endif
				exitloop
		endswitch
	wend

	DialogSavePos($TITLE, WinGetPos($gui_event), $ini_path, $my_name)
	DialogHooksResume($restart_hooks)
	UnregisterSized($gui_event)
	UnregisterMinMax($gui_event)
	$clipboard_event_layout = 0
	GUIDelete($gui_event)
	AutoItSetOption("GUICoordMode", $previous_coord_mode)
	AutoItSetOption("GUIOnEventMode", $previous_event_mode)
	return $return
endfunc


; Validates a trigger name and writes it through the event chooser.
; Used when a clipboard trigger is saved.
;
func SaveClipBoardTrigger($name, $existing_trigger="", $task="")

	if StringInStr($name, "|") or StringInStr($name, "=") then
		UserDialog("ClipBoard Trigger", "The name cannot contain | or =.", $USER_DIALOG_OK)
		return false
	endif

	local $event = GetClipBoardEvent($existing_trigger)
	if $event = "" then return false
	return WriteClipBoardTrigger($name, $event, $task, $existing_trigger)
endfunc



; Write a ClipBoard Trigger without asking anything. The event comes from
; GetClipBoardEvent(), so callers show that dialog first when they need it.
;
func WriteClipBoardTrigger($name, $event, $task, $existing_trigger="")

	local $trigger = $event & "|" & $name
	if TriggerDisabled($existing_trigger) then $trigger = AddDisabledMarker($trigger)
	local $existing = KeyBindIniReadSection($ini_path, $CLIPBOARDTRIGGERS_SECTION)

	if IsArray($existing) then
		for $i = 1 to $existing[0][0]
			if GetClipBoardTriggerName($existing[$i][0]) = $name and $existing[$i][0] <> $existing_trigger then
				UserDialog("ClipBoard Trigger", "That ClipBoard trigger name is already in use.", $USER_DIALOG_OK)
				return false
			endif
		next
	endif

	if not IniWrite($ini_path, $CLIPBOARDTRIGGERS_SECTION, $trigger, $task) then return false
	if $existing_trigger <> "" and $existing_trigger <> $trigger then IniDelete($ini_path, $CLIPBOARDTRIGGERS_SECTION, $existing_trigger)
	if $configeditor_open then
		PopulateWinTriggerList()
		SelectWindowTrigger($trigger)
	endif
	return true
endfunc



; Ask the user for an app name.
;
func UserChoosePrettyAppName($existing_val="")

	debug("", @ScriptLineNumber, 3)
	debug("UserChoosePrettyAppName(" & $existing_val & ")", @ScriptLineNumber, 3)

	local $new_pretty_app_name = CorzFancyInputBox("Enter a new title for this app", _
		"This is the 'pretty' name which will appear in your apps drop-down list." , _
		$existing_val, "", default, default, -1, 1, 0, $GUI_configeditor)
	if @Error then return SetError(1, 0, false)

	debug("$new_pretty_app_name: =>" & $new_pretty_app_name & "<=", @ScriptLineNumber, 2)
	return $new_pretty_app_name
endfunc



; AddMapping()
;
; Add a new Title <> Catcher mapping for the strings.ini.
; Supply 1) New pretty name, 2) New catcher and (optionally) 3) old mapping to
; delete (replace).
func AddMapping($new_friendly_name, $new_catcher, $old_friendly_name="", $wintrigger=false)

	debug("", @ScriptLineNumber, 3)
	debug("AddMapping(" & $new_friendly_name & "," & $new_catcher  & "," & $old_friendly_name & "," & $wintrigger & ")", @ScriptLineNumber, 3)

	debug("Got changes. Updating App Mappings..", @ScriptLineNumber, 4)

	; Remove stale entry.
	if $old_friendly_name then IniDelete($strings_ini, $TITLE_MAPPINGS_SECTION, $old_friendly_name)

	; Add an app mapping to the strings.ini.
	if $wintrigger then
		StripWinTrigger($new_friendly_name)
		StripWinTrigger($new_catcher)
	endif

	if not $new_friendly_name then return SetError(-1, 0, false)

	local $ret = IniWrite($strings_ini, $TITLE_MAPPINGS_SECTION, $new_friendly_name, $new_catcher)
	UpdateMappings()

	return $ret
endfunc



; Remove only the hidden list-view modifiers from a Window Trigger.
func GetDisplayedWindowTrigger($window_trigger)
	$window_trigger = StripDisabledMarker($window_trigger)

	for $i = 1 to 2
		switch StringLeft($window_trigger, 1)
			case "*", "|"
				$window_trigger = StringTrimLeft($window_trigger, 1)

			case else
				exitloop
		endswitch
	next

	return $window_trigger
endfunc



; Colors a trigger input by its always and exact match flags.
; Used while editing window triggers.
;
func SetWindowTriggerInputColor($input, $always_trigger, $exact_match)

	GUICtrlSetBkColor($input, default)

	if $always_trigger and $exact_match then
		GUICtrlSetBkColor($input, $always_and_exact_color)
	elseif $always_trigger then
		GUICtrlSetBkColor($input, $always_trigger_color)
	elseif $exact_match then
		GUICtrlSetBkColor($input, $exact_match_color)
	endif

	GUICtrlSetColor($input, $COLOR_BLACK)
endfunc



; Shows the catcher string chooser with history and validation.
; Used when a window trigger is created or edited.
;
func GetWindowTriggerCatcher($prompt, $existing_val)

	local const $CATCHER_DIALOG_MIN_WIDTH = 720
	local const $CATCHER_DIALOG_HEIGHT = 113 ; client height giving 145px visible outer (113+32 frame)
	local const $FIXED_BOTTOM_LEFT_RIGHT = $GUI_DOCKLEFT+$GUI_DOCKRIGHT+$GUI_DOCKBOTTOM+$GUI_DOCKHEIGHT
	local const $FIXED_BOTTOM_RIGHT = $GUI_DOCKRIGHT+$GUI_DOCKWIDTH+$GUI_DOCKBOTTOM+$GUI_DOCKHEIGHT
	local $catcher_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $input_face = ReadFontPrefs("inputbox_font", $INPUTBOX_FONT_DEFAULT)
	local $catcher_ratio = $catcher_face[1]/10
	if $input_face[1] > $catcher_face[1] then $catcher_ratio = $input_face[1]/10
	local $catcher_mods_w = Int(80*$catcher_ratio)+1+Int(66*$catcher_ratio)+1+Int(80*$catcher_ratio) ; matches CreateWindowTriggerModifierLabels()
	local $catcher_label_h = Int(68*$catcher_ratio)
	local $catcher_control_h = Int(22*$catcher_ratio)
	local $catcher_ok_w = Int(40*$catcher_ratio), $catcher_cancel_w = Int(60*$catcher_ratio), $catcher_capture_w = Int(65*$catcher_ratio)
	local $catcher_height = Int($CATCHER_DIALOG_HEIGHT*$catcher_ratio)
	local $catcher_min_h = 5+$catcher_label_h+6+$catcher_control_h+8
	if $catcher_height < $catcher_min_h then $catcher_height = $catcher_min_h
	local $catcher_input_min = Int(100*$catcher_ratio)
	local $catcher_min_w = $catcher_cancel_w+10+$catcher_input_min+5+$catcher_capture_w+5+$catcher_mods_w+5+$catcher_ok_w+5
	if $catcher_min_w < $CATCHER_DIALOG_MIN_WIDTH then $catcher_min_w = $CATCHER_DIALOG_MIN_WIDTH
	local $catcher_row_y = $catcher_height-8-$catcher_control_h
	local $previous_event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $previous_coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $title = "Enter a Catcher String:"
	local $pref_name = CleanPrefName($title)
	local $catcher_spot = DialogRecallPos($title, $ini_path, $my_name)
	local $dialog_x = $catcher_spot[0]
	local $dialog_y = $catcher_spot[1]
	local $dialog_width = KeyBindIniRead($ini_path, $my_name, "inputbox_" & $pref_name & "_width", $CATCHER_DIALOG_MIN_WIDTH)
	if $dialog_width < $catcher_min_w then $dialog_width = $catcher_min_w

	local $gui_catcher = 	GUICreate($title, $dialog_width, $catcher_height, $dialog_x, $dialog_y, _
		BitOr($WS_CAPTION, $WS_POPUP, $WS_SYSMENU, $WS_SIZEBOX), $WS_EX_TOPMOST, $GUI_configeditor)
	GUICtrlCreateLabel($prompt, 10, 5, $dialog_width-20, $catcher_label_h)
	GUICtrlSetFont(-1, $catcher_face[1], $catcher_face[2], $catcher_face[3], $catcher_face[0])
	GUICtrlSetResizing(-1, $GUI_DOCKLEFT+$GUI_DOCKRIGHT+$GUI_DOCKTOP+$GUI_DOCKHEIGHT)
	GUICtrlSetTip(-1, $prompt)

	local $button_ok = GUICtrlCreateButton("OK", $dialog_width-5-$catcher_ok_w, $catcher_row_y, $catcher_ok_w, $catcher_control_h, $BS_DEFPUSHBUTTON)
	GUICtrlSetResizing(-1, $FIXED_BOTTOM_RIGHT)
	GUICtrlSetTip(-1, "Use this catcher and its selected attributes.")
	GUICtrlSetFont(-1, $catcher_face[1], $catcher_face[2], $catcher_face[3], $catcher_face[0])
	local $button_cancel = GUICtrlCreateButton("Cancel", 5, $catcher_row_y, $catcher_cancel_w, $catcher_control_h)
	GUICtrlSetResizing(-1, $GUI_DOCKLEFT+$GUI_DOCKWIDTH+$GUI_DOCKBOTTOM+$GUI_DOCKHEIGHT)
	GUICtrlSetTip(-1, "Close this window without changing the catcher string.")
	GUICtrlSetFont(-1, $catcher_face[1], $catcher_face[2], $catcher_face[3], $catcher_face[0])

	local $modifier_left = $dialog_width-5-$catcher_ok_w-5-$CATCHER_MODS_W
	local $modifier_labels = CreateWindowTriggerModifierLabels($modifier_left, $catcher_row_y+2, $FIXED_BOTTOM_RIGHT, "", "", "", $catcher_face, Int(19*$catcher_ratio))
	local $input_catcher = GUICtrlCreateInput(GetDisplayedWindowTrigger($existing_val), $catcher_cancel_w+10, $catcher_row_y, _
		$modifier_left-$catcher_capture_w-$catcher_cancel_w-20, $catcher_control_h, $ES_AUTOHSCROLL)
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])
	GUICtrlSetResizing(-1, $FIXED_BOTTOM_LEFT_RIGHT)
	GUICtrlSetTip(-1, $prompt)
	GUICtrlSetState(-1, $GUI_FOCUS)
	_GUICtrlEdit_SetSel($input_catcher, 0, -1)

	local $butt_capture = GUICtrlCreateButton("Capture", $modifier_left-5-$catcher_capture_w, $catcher_row_y, $catcher_capture_w, $catcher_control_h)
	GUICtrlSetResizing(-1, $FIXED_BOTTOM_RIGHT)
	GUICtrlSetTip(-1, "Point at any window to capture its title and class for the catcher.")
	GUICtrlSetFont(-1, $catcher_face[1], $catcher_face[2], $catcher_face[3], $catcher_face[0])

	local $trigger_modifiers = StringLeft($existing_val, 2)
	local $always_trigger = StringLeft($trigger_modifiers, 1) = "*" or $trigger_modifiers = "|*"
	local $exact_match = StringLeft($trigger_modifiers, 1) = "|" or $trigger_modifiers = "*|"
	SetWindowTriggerInputColor($input_catcher, $always_trigger, $exact_match)

	; Property-only catchers stay exact: the Exact label locks, Always lives on.
	if CatcherForcesExact($existing_val) then
		$exact_match = true
		GUICtrlSetState($modifier_labels[1], $GUI_DISABLE)
		SetWindowTriggerInputColor($input_catcher, $always_trigger, $exact_match)
	endif

	local $accelerators[1][2] = [["{ESC}", $button_cancel]]
		GUISetAccelerators($accelerators, $gui_catcher)
		GUISetState(@SW_SHOW, $gui_catcher)
		PadDialogInputs($gui_catcher)
		local $restart_hooks = DialogHooksSuspend()

	local $return = false
	local $error = 0

	while true
		Sleep(10)
		switch GUIGetMsg()
			case $GUI_EVENT_CLOSE, $button_cancel
				$error = 1
				exitloop

			case $button_ok
				$return = GetDisplayedWindowTrigger(StringStripWS(GUICtrlRead($input_catcher), $STR_STRIP_ENDS))

				if $return then
					SwitchClassBraces($return, true)
					if $exact_match or CatcherForcesExact($return) then $return = "|" & $return
					if $always_trigger then $return = "*" & $return
				endif

				exitloop

			case $butt_capture
				local $captured = CaptureWindowCatcher($gui_catcher, $exact_match)

				if $captured <> "" then
					GUICtrlSetData($input_catcher, $captured)
					if CatcherForcesExact($captured) then
						$exact_match = true
						GUICtrlSetState($modifier_labels[1], $GUI_DISABLE)
					else
						GUICtrlSetState($modifier_labels[1], $GUI_ENABLE)
					endif
					SetWindowTriggerInputColor($input_catcher, $always_trigger, $exact_match)
					GUICtrlSetState($input_catcher, $GUI_FOCUS)
					_GUICtrlEdit_SetSel($input_catcher, 0, -1)
				endif

			case $modifier_labels[0]
				$always_trigger = not $always_trigger
				SetWindowTriggerInputColor($input_catcher, $always_trigger, $exact_match)

			case $modifier_labels[1]
				$exact_match = not $exact_match
				SetWindowTriggerInputColor($input_catcher, $always_trigger, $exact_match)

			case $modifier_labels[2]
				if CatcherForcesExact(GUICtrlRead($input_catcher)) then
					$always_trigger = not $always_trigger
				elseif $always_trigger and $exact_match then
					$always_trigger = false
					$exact_match = false
				else
					$always_trigger = true
					$exact_match = true
				endif

				SetWindowTriggerInputColor($input_catcher, $always_trigger, $exact_match)

			case $GUI_EVENT_RESIZED
				local $client_size = WinGetClientSize($gui_catcher)
				if IsArray($client_size) and _
						($client_size[0] < $catcher_min_w or $client_size[1] < $catcher_height) then
					local $window_size = WinGetPos($gui_catcher)
					local $new_width = $window_size[2]
					local $new_height = $window_size[3]
					if $client_size[0] < $catcher_min_w then _
						$new_width = $catcher_min_w+$window_size[2]-$client_size[0]
					if $client_size[1] < $catcher_height then _
						$new_height = $catcher_height+$window_size[3]-$client_size[1]
					WinMove($gui_catcher, "", default, default, $new_width, $new_height)
				endif
		endswitch
	wend

	if $return then
		local $dialog_position = WinGetPos($gui_catcher)
		$client_size = WinGetClientSize($gui_catcher)

		DialogSavePos($title, $dialog_position, $ini_path, $my_name)

		if IsArray($client_size) then IniWrite($ini_path, $my_name, "inputbox_" & $pref_name & "_width", $client_size[0])
	endif

	DialogHooksResume($restart_hooks)
	GUIDelete($gui_catcher)
	AutoItSetOption("GUICoordMode", $previous_coord_mode)
	AutoItSetOption("GUIOnEventMode", $previous_event_mode)
	return SetError($error, 0, $return)
endfunc



; Point-and-capture a window catcher. Hides the catcher dialog, floats a
; pulsing icon in its place, and lets the user click any window (even in the
; background) to fill the catcher. Right-click, or clicking the icon, cancels.
; Returns the catcher in display [...] form, or "" when cancelled.
;
func CaptureWindowCatcher($gui_catcher, byref $exact_match)

	debug("", @ScriptLineNumber, 3)
	debug("CaptureWindowCatcher()", @ScriptLineNumber, 3)

	$capture_clicked = false
	$capture_cancelled = false
	$capture_click_x = -1
	$capture_click_y = -1

	; Never stack sessions. Clear any leftovers first.
	if $capture_hook then _WinAPI_UnhookWindowsHookEx($capture_hook)
	$capture_hook = 0
	if $capture_hook_proc then DllCallbackFree($capture_hook_proc)
	$capture_hook_proc = 0
	AdLibUnRegister("PulseCaptureIcon")

	GUISetState(@SW_HIDE, $gui_catcher)

	; Pulsing stand-in icon, centred where the dialog sat.
	local $dialog_position = WinGetPos($gui_catcher)
	local $icon_x = (@DesktopWidth-$CAPTURE_ICON_SIZE)/2
	local $icon_y = (@DesktopHeight-$CAPTURE_ICON_SIZE)/2

	if IsArray($dialog_position) then
		$icon_x = $dialog_position[0]+($dialog_position[2]-$CAPTURE_ICON_SIZE)/2
		$icon_y = $dialog_position[1]+($dialog_position[3]-$CAPTURE_ICON_SIZE)/2
	endif

	$capture_icon_gui = GUICreate("", $CAPTURE_ICON_SIZE, $CAPTURE_ICON_SIZE, $icon_x, $icon_y, $WS_POPUP, BitOr($WS_EX_TOPMOST, $WS_EX_TOOLWINDOW))
	GUISetBkColor(0xffffff, $capture_icon_gui)
	local $icon_source = "Resources\KeyBindConfig.ico"
	if @Compiled then $icon_source = $me_app
	GUICtrlCreateIcon($icon_source, 0, 4, 4, $CAPTURE_ICON_IMAGE, $CAPTURE_ICON_IMAGE)
	local $hires_icon = _WinAPI_ShellExtractIcon($icon_source, 0, $CAPTURE_ICON_IMAGE, $CAPTURE_ICON_IMAGE)

	if $hires_icon then
		_WinAPI_DestroyIcon(GUICtrlSendMsg(-1, $STM_SETIMAGE, $IMAGE_ICON, $hires_icon))
		$capture_hicon = $hires_icon
	endif

	GUISetState(@SW_SHOW, $capture_icon_gui)
	$capture_pulse_up = false
	AdLibRegister("PulseCaptureIcon", $CAPTURE_PULSE_MS)

	; Highlight strips and crosshair. Click-through, so they never steal hover or clicks.
	for $i = 0 to 5
		$capture_borders[$i] = GUICreate("", 1, 1, -200, -200, $WS_POPUP, BitOr($WS_EX_TOPMOST, $WS_EX_TOOLWINDOW, $WS_EX_TRANSPARENT))
		GUISetBkColor($warning_color, $capture_borders[$i])
		GUISetState(@SW_SHOW, $capture_borders[$i])
	next

	; The terminating click is swallowed by our own hook (own callback and
	; handles, so Mag and the Recorder never notice). Poll fallbacks below
	; mean a dead hook can never wedge the session.
	$capture_hook_proc = DllCallbackRegister("CaptureMouseProc", "long", "int;wparam;lparam")
	$capture_hook = _WinAPI_SetWindowsHookEx($WH_MOUSE_LL, DllCallbackGetPtr($capture_hook_proc), _WinAPI_GetModuleHandle(0))
	if not $capture_hook then debug("Capture hook failed. Polling fallback only, clicks pass through.", @ScriptLineNumber, 1)

	local $mouse, $win, $pos
	local $hover_win = 0
	local $last_x = -99999
	local $last_y = -99999
	local $lmb_down = false
	local $lmb_now, $poll_win

	while true
		if $capture_clicked or $capture_cancelled then exitloop
		if _IsPressed("02") then $capture_cancelled = true

		if not $capture_cancelled then
			$lmb_now = _IsPressed("01")

			if $lmb_now and not $lmb_down and not $capture_clicked then
				$mouse = MouseGetPos()

				if IsArray($mouse) then
					$capture_click_x = $mouse[0]
					$capture_click_y = $mouse[1]
					$poll_win = GetWindowUnderMouse($mouse[0], $mouse[1])

					if $poll_win = $capture_icon_gui then
						$capture_cancelled = true
					else
						$capture_clicked = true
					endif
				endif
			endif

			$lmb_down = $lmb_now
		endif

		if $capture_clicked or $capture_cancelled then exitloop
		$mouse = MouseGetPos()

		if IsArray($mouse) then
			if $mouse[0] <> $last_x or $mouse[1] <> $last_y then
				$last_x = $mouse[0]
				$last_y = $mouse[1]
				CaptureMoveCross($last_x, $last_y)
				$win = GetWindowUnderMouse($last_x, $last_y)

				if $win <> $gui_catcher and $win <> $capture_icon_gui and $win <> 0 and $win <> $hover_win then
					if _WinAPI_GetClassName($win) <> "tooltips_class32" then
						$hover_win = $win
						$pos = WinGetPos($win)

						if IsArray($pos) then
							CaptureMoveBorders($pos)
							ToolTip("Title: " & WinGetTitle($win) & $MSG_LF & "Class: " & _WinAPI_GetClassName($win) & $MSG_LF & "Click to capture - right-click to cancel", $last_x+16, $last_y+16)
						endif
					endif
				endif
			endif
		endif

		Sleep(30)
	wend

	; Tear everything down before anything else happens.
	if $capture_hook then _WinAPI_UnhookWindowsHookEx($capture_hook)
	$capture_hook = 0
	if $capture_hook_proc then DllCallbackFree($capture_hook_proc)
	$capture_hook_proc = 0
	AdLibUnRegister("PulseCaptureIcon")
	ToolTip("")

	for $i = 0 to 5
		if $capture_borders[$i] then GUIDelete($capture_borders[$i])
		$capture_borders[$i] = 0
	next

	if $capture_icon_gui then GUIDelete($capture_icon_gui)
	$capture_icon_gui = 0
	if $capture_hicon then _WinAPI_DestroyIcon($capture_hicon)
	$capture_hicon = 0
	GUISetState(@SW_SHOW, $gui_catcher)

	if not $capture_clicked or $capture_cancelled then return ""
	if $capture_click_x < 0 then return ""

	local $clicked_win = GetWindowUnderMouse($capture_click_x, $capture_click_y)
	if not $clicked_win or $clicked_win = $gui_catcher or $clicked_win = $capture_icon_gui then return ""

	return CaptureChoiceDialog($clicked_win, $gui_catcher, $exact_match)
endfunc



; Low-level mouse hook for a capture session. Left click captures (swallowed),
; right-click cancels (swallowed), a click on the stand-in icon cancels.
;
func CaptureMouseProc($_nCode, $_wParam, $_lParam)
	if $_nCode < 0 then return _WinAPI_CallNextHookEx($capture_hook, $_nCode, $_wParam, $_lParam)

	switch $_wParam
		case $WM_LBUTTONDOWN
			local $mouse = MouseGetPos()

			if IsArray($mouse) then
				$capture_click_x = $mouse[0]
				$capture_click_y = $mouse[1]

				if GetWindowUnderMouse($mouse[0], $mouse[1]) = $capture_icon_gui then
					$capture_cancelled = true
				else
					$capture_clicked = true
				endif
			endif

			return 1

		case $WM_RBUTTONDOWN
			$capture_cancelled = true
			return 1
	endswitch

	return _WinAPI_CallNextHookEx($capture_hook, $_nCode, $_wParam, $_lParam)
endfunc



; Breathe the stand-in icon while a capture session runs.
;
func PulseCaptureIcon()
	if not $capture_icon_gui then return

	if $capture_pulse_up then
		WinSetTrans($capture_icon_gui, "", 255)
	else
		WinSetTrans($capture_icon_gui, "", $CAPTURE_PULSE_DIM)
	endif

	$capture_pulse_up = not $capture_pulse_up
endfunc



; Frame a rect with the highlight strips (0-3).
;
func CaptureMoveBorders($pos)
	WinMove($capture_borders[0], "", $pos[0], $pos[1], $pos[2], $CAPTURE_BORDER_WIDTH)
	WinMove($capture_borders[1], "", $pos[0], $pos[1]+$pos[3]-$CAPTURE_BORDER_WIDTH, $pos[2], $CAPTURE_BORDER_WIDTH)
	WinMove($capture_borders[2], "", $pos[0], $pos[1], $CAPTURE_BORDER_WIDTH, $pos[3])
	WinMove($capture_borders[3], "", $pos[0]+$pos[2]-$CAPTURE_BORDER_WIDTH, $pos[1], $CAPTURE_BORDER_WIDTH, $pos[3])
endfunc



; Centre the crosshair (strips 4-5) on the cursor.
;
func CaptureMoveCross($x, $y)
	local $half = Int($CAPTURE_CROSS_SIZE/2)
	WinMove($capture_borders[4], "", $x-$half, $y-1, $CAPTURE_CROSS_SIZE, $CAPTURE_BORDER_WIDTH)
	WinMove($capture_borders[5], "", $x-1, $y-$half, $CAPTURE_BORDER_WIDTH, $CAPTURE_CROSS_SIZE)
endfunc



; Let the user choose which catcher to build from a captured window. Every
; choice is a documented window descriptor, so it fires as a trigger. Only
; choices with real data are offered. Returns "" when cancelled.
;
func CaptureChoiceDialog($win, $gui_catcher, byref $exact_match)

	debug("", @ScriptLineNumber, 3)
	debug("CaptureChoiceDialog()", @ScriptLineNumber, 3)

	local $title = StringStripWS(WinGetTitle($win), $STR_STRIP_ENDS)
	local $class = _WinAPI_GetClassName($win)
	if @Error then $class = ""
	local $pos = WinGetPos($win)
	local $have_geometry = IsArray($pos) and $pos[2] > 0 and $pos[3] > 0

	local $options[7][3] = [[0]]
	local $count = 0

	if $title <> "" then
		$count += 1
		$options[$count][0] = "Title"
		$options[$count][1] = $title
		$options[$count][2] = false
		$count += 1
		$options[$count][0] = "Exact title"
		$options[$count][1] = $title
		$options[$count][2] = true
	endif

	if $class <> "" and not StringInStr($class, "]") and not StringInStr($class, ";") then
		$count += 1
		$options[$count][0] = "Class"
		$options[$count][1] = "[CLASS:" & $class & "]"
		$options[$count][2] = false
	endif

	if $have_geometry then
		$count += 1
		$options[$count][0] = "Dimensions"
		$options[$count][1] = "[X:" & $pos[0] & "; Y:" & $pos[1] & "; W:" & $pos[2] & "; H:" & $pos[3] & "]"
		$options[$count][2] = false
	endif

	local $full = ""
	local $full_parts = 0

	if $title <> "" and not StringInStr($title, "]") then
		$full = "TITLE:" & StringReplace($title, ";", ";;")
		$full_parts += 1
	endif

	if $class <> "" and not StringInStr($class, "]") and not StringInStr($class, ";") then
		if $full then $full &= "; "
		$full &= "CLASS:" & $class
		$full_parts += 1
	endif

	if $have_geometry then
		if $full then $full &= "; "
		$full &= "X:" & $pos[0] & "; Y:" & $pos[1] & "; W:" & $pos[2] & "; H:" & $pos[3]
		$full_parts += 1
	endif

	if $full_parts > 1 then
		$count += 1
		$options[$count][0] = "Full details"
		$options[$count][1] = "[" & $full & "]"
		$options[$count][2] = false
	endif

	$options[0][0] = $count
	if not $count then return ""

	; This chooser has its own modal loop. Pause the persistent wheel/click hook
	; so mouse input in other apps never waits for this dialog's thread.
	local $restart_hooks = DialogHooksSuspend()

	GUISetState(@SW_DISABLE, $gui_catcher)
	local $dialog_face = ReadFontPrefs("dialog_font", $DIALOG_FONT_DEFAULT)
	local $input_face = ReadFontPrefs("inputbox_font", $INPUTBOX_FONT_DEFAULT)
	local $dialog_ratio = $dialog_face[1]/8.5
	if $input_face[1] > $dialog_face[1] then $dialog_ratio = $input_face[1]/8.5
	local $choice_gui = GUICreate("Capture Catcher:", Int(($CAPTURE_CHOICE_WIDTH)*$dialog_ratio), Int(($CAPTURE_CHOICE_HEIGHT)*$dialog_ratio), -1, -1, _
		BitOr($WS_CAPTION, $WS_POPUP, $WS_SYSMENU), $WS_EX_TOPMOST, $gui_catcher)
	GUISetFont($dialog_face[1], $dialog_face[2], $dialog_face[3], $dialog_face[0], $choice_gui)
	GUICtrlCreateLabel("Build the catcher from the captured window:", Int((10)*$dialog_ratio), Int((8)*$dialog_ratio), Int(($CAPTURE_CHOICE_WIDTH-20)*$dialog_ratio), Int((18)*$dialog_ratio))
	local $combo_choices = GUICtrlCreateCombo("", Int((10)*$dialog_ratio), Int((30)*$dialog_ratio), Int(($CAPTURE_CHOICE_WIDTH-20)*$dialog_ratio), Int((23)*$dialog_ratio), _
		BitOr($WS_TABSTOP, $CBS_DROPDOWNLIST, $CBS_AUTOHSCROLL, $WS_VSCROLL))
	GUICtrlSetFont(-1, $input_face[1], $input_face[2], $input_face[3], $input_face[0])

	for $i = 1 to $count
		GUICtrlSetData($combo_choices, $options[$i][0])
	next

	GUICtrlSetData($combo_choices, $options[1][0])
	local $label_preview = GUICtrlCreateLabel("", Int((10)*$dialog_ratio), Int((58)*$dialog_ratio), Int(($CAPTURE_CHOICE_WIDTH-20)*$dialog_ratio), Int((36)*$dialog_ratio))
	local $button_ok = GUICtrlCreateButton("OK", Int(($CAPTURE_CHOICE_WIDTH-115)*$dialog_ratio), Int(($CAPTURE_CHOICE_HEIGHT-32)*$dialog_ratio), Int((50)*$dialog_ratio), Int((22)*$dialog_ratio), $BS_DEFPUSHBUTTON)
	local $button_cancel = GUICtrlCreateButton("Cancel", Int(($CAPTURE_CHOICE_WIDTH-60)*$dialog_ratio), Int(($CAPTURE_CHOICE_HEIGHT-32)*$dialog_ratio), Int((50)*$dialog_ratio), Int((22)*$dialog_ratio))
	CaptureChoicePreview($label_preview, $options, 1)
	GUISetState(@SW_SHOW, $choice_gui)

	local $return = ""

	while true
		Sleep(10)
		switch GUIGetMsg()
			case $GUI_EVENT_CLOSE, $button_cancel
				exitloop

			case $combo_choices
				CaptureChoicePreview($label_preview, $options, _GUICtrlComboBox_GetCurSel($combo_choices)+1)

			case $button_ok
				local $sel = _GUICtrlComboBox_GetCurSel($combo_choices)+1
				if $options[$sel][2] then $exact_match = true
				$return = $options[$sel][1]
				exitloop
		endswitch
	wend

	GUIDelete($choice_gui)

	DialogHooksResume($restart_hooks)

	GUISetState(@SW_ENABLE, $gui_catcher)
	WinActivate($gui_catcher)
	return $return
endfunc



; Show the effective catcher for one choice dialog option.
;
func CaptureChoicePreview($label, byref $options, $sel)
	local $text = $options[$sel][1]
	if $options[$sel][2] then $text = "|" & $text & "  (exact match)"
	GUICtrlSetData($label, $text)
endfunc



; Ask the user for a new App Catcher.

; CorzFancyInputBox($title, $prompt, $default="", $pass="", $ib_w=default, $ib_h=default, $ib_x=-1, $ib_y=-1, _
;						$timeout=0, $gui_ex=false, $style=-1, $inipath=$ini_path, $sectionname=$my_name)
func GetCatcher($existing_val="", $type=$HOTKEY)

	debug("", @ScriptLineNumber, 3)
	debug("GetCatcher(" & $existing_val & ")", @ScriptLineNumber, 3)

	local $prompt = "Enter a Catcher: Some string which will match the window's Title." & $MSG_LF & _
		"(See the HowTo for ways to catch a window, including CLASS, RegExp and Window Dimensions)." & $MSG_LF  & $MSG_LF & _
		"NOTE: if KeyBind is running, you can use the {CAPSLOCK} window info facility to help with this information."
	local $new_match_string

	if $type = $HOTKEY then
		$new_match_string = CorzFancyInputBox("Enter a Catcher String:", $prompt, $existing_val, "", default, default, -1, 80, 0, $GUI_configeditor)
	else
		$new_match_string = GetWindowTriggerCatcher($prompt, $existing_val)
	endif

	if @Error then return SetError(1, 0, false)

	SwitchClassBraces($new_match_string, true)

	debug("$new_match_string: =>" & $new_match_string & "<=", @ScriptLineNumber, 2)

	switch $type
		case $HOTKEY
			if InArray($apps_list, $new_match_string) then
				MessageON($TIP_TITLE, "That Catcher is already used by ''" & Map($new_match_string, true) & "''. Operation Aborted.", 3000)
				return SetError(3, 0, false)
			endif

		case $WINTRIGGERS_SECTION
			if $new_match_string <> $existing_val and InArray($wintrigger_raw, $new_match_string) then
				MessageON($TIP_TITLE, "That Catcher is already in use! Operation Aborted.", 3000)
				return SetError(3, 0, false)
			endif
	endswitch

	return $new_match_string
endfunc



; Catch user changing and typing in inputs & combos. Activates on change events.
; Technically it catches everything, but only some stuff is actioned.
; It was a late addition (switch to event mode), is why it's not used more.
func InputCatcher($hWnd, $msg, $wParam, $lParam)
  #forceref $hWnd, $msg, $lParam

	debug("", @ScriptLineNumber, 6)
	debug("$InputCatcher: =>"  & "<=", @ScriptLineNumber, 6)

	local $notification = HiWord($wParam)
	local $control_id = LoWord($wParam)

	; Remember the value at the start of each editing session, so label
	; clicks toggle back past whole sessions rather than past keystrokes.
	switch $notification
		case $EN_SETFOCUS, $CBN_SETFOCUS
			ArmOptionFocus($control_id)
			ArmPathFocus($control_id)
		case $EN_KILLFOCUS, $CBN_KILLFOCUS
			ClearOptionFocus($control_id)
			ClearPathFocus($control_id)
	endswitch

	debug("$CBN_EDITUPDATE: =>" & $CBN_EDITUPDATE & "<=", @ScriptLineNumber, 6)
	debug("$CBN_EDITCHANGE: =>" & $CBN_EDITCHANGE & "<=", @ScriptLineNumber, 6)
	debug("$CBN_SELCHANGE: =>" & $CBN_SELCHANGE & "<=", @ScriptLineNumber, 6)
	debug("$control_id: =>" & $control_id & "<=", @ScriptLineNumber, 6)
	debug("$notification: =>" & $notification & "<=", @ScriptLineNumber, 6)

	; Retain the native mask character in memory, including Unicode dots.
	local static $password_char = 0
	; Focus affects only the password's display, not its stored text.
	if $input_mail_pass and $lParam = GUICtrlGetHandle($input_mail_pass) then
		switch $notification
			case $EN_SETFOCUS
				local $current_char = _GUICtrlEdit_GetPasswordChar($lParam)
				if $current_char then $password_char = $current_char
				_GUICtrlEdit_SetPasswordChar($lParam)
				return $GUI_RUNDEFMSG
			case $EN_KILLFOCUS
				if $password_char then _SendMessage($lParam, $EM_SETPASSWORDCHAR, $password_char)
				return $GUI_RUNDEFMSG
		endswitch
	endif

	if $notification = $EN_CHANGE and SaveOptionControlByID($control_id) then return $GUI_RUNDEFMSG

	switch $control_id
		; case $input_sentinel_types_task
			; $current_sentinel_type_task = GUICtrlread($input_sentinel_types_task)
		case $input_sentinel_folder
			; A path is a draft until the user leaves the input.
			local $draft_ok = false
			if $sentinel_kinds[$current_sentinel] = $SENTINEL_KIND_FILE then
				$draft_ok = SentinelFileListValid(GUICtrlRead($input_sentinel_folder))
			else
				$draft_ok = SentinelPathValid(GUICtrlRead($input_sentinel_folder), $sentinel_kinds[$current_sentinel])
			endif
			if not $draft_ok then
				GUICtrlSetBkColor($input_sentinel_folder, $warning_color)
			else
				GUICtrlSetBkColor($input_sentinel_folder, 0XFFFFFF)
			endif

			switch $notification
				case $EN_KILLFOCUS
					SentinelFolderInputChanged()
			endswitch

		case $input_define_url
			; Drafts use warning_color until valid; only valid text ever reaches the ini.
			if not DefineUrlValid(GUICtrlRead($input_define_url)) then
				GUICtrlSetBkColor($input_define_url, $warning_color)
			else
				GUICtrlSetBkColor($input_define_url, $OPTION_VALID_BACKGROUND)
			endif

		case $input_web_search_url
			; Drafts use warning_color until valid; only valid text ever reaches the ini.
			if not DefineUrlValid(GUICtrlRead($input_web_search_url)) then
				GUICtrlSetBkColor($input_web_search_url, $warning_color)
			else
				GUICtrlSetBkColor($input_web_search_url, $OPTION_VALID_BACKGROUND)
			endif

		case $input_sentinel_rate
			switch $notification
				case $EN_CHANGE
					SentinelRateChanged()
			endswitch

		case $input_sentinel_ignore
			switch $notification
				case $EN_CHANGE
					SentinelIgnoreChanged()
				case $EN_KILLFOCUS
					SentinelIgnoreChanged(true)
			endswitch

		case $input_task
			switch $notification
				; Something being typed in the task input.
				case $EN_CHANGE	; 0x300	= Decimal 768 [512 = killed focus, 256 = Gained focus]
					TaskInputChanged()
			endswitch

		case $input_schedule_skip
			switch $notification
				case $EN_CHANGE
					SkipAppsInputChanged()
			endswitch

		case $combo_presets
			switch $notification
				case $CBN_EDITUPDATE, $CBN_EDITCHANGE ; Typing in data
					ComboSchPresetsChanged()

				case $CBN_SELCHANGE ; Selected an item from the drop down
					SelectedComboSchedulePresets()
					ComboSchPresetsChanged()
			endswitch

		case $input_hotkey_filter
			if $notification = $EN_CHANGE then
				$current_edit_hotkey = ""
				GUICtrlSetState($butt_save_hotkey, $GUI_DISABLE)
				PopulateHotKeyTasksList()
			endif

		case $combo_apps
			switch $notification ; Read-only input, so no $CBN_EDITCHANGE, etc.
				case $CBN_SELCHANGE
					if $selecting_app_section then $selecting_app_section = false
					if Map(GUICtrlRead($combo_apps)) <> $current_hotkey_app then
						SelectedComboApps()
						ArmAppsPopulate()
					endif
			endswitch
	endswitch

	return $GUI_RUNDEFMSG
endfunc



; For InputCatcher().
func HiWord($x)
	return BitShift($x, 16)
endfunc



func LoWord($x)
	return BitAND($x, 0xFFFF)
endfunc



; React to items (plural) dropped on the GUI.
; Credit to ProgAndy for DLL calls
;
func GetDroppedItems($hWnd, $iMsg, $wParam, $lParam)

	#forceref $iMsg, $lParam
	local $list_view_drop = Call("ListViewerDroppedItems", $hWnd)
	if $hWnd <> $GUI_configeditor and $hWnd <> $task_editor_dialog and not $list_view_drop then return $GUI_RUNDEFMSG

	debug("", @ScriptLineNumber, 3)
	debug("GetDroppedItems()", @ScriptLineNumber, 3)

 	;2do - see lParam in InputCatcher() for a possible way to get control ID!

	local $iSize, $pFileName
	; Where this drop landed, in screen coordinates. DragQueryPoint cannot
	; be used here: it reports failure for genuine drops, every time.
	global $drop_point[2] = [-1, -1]
	local $msg_pos = DllCall("user32.dll", "dword", "GetMessagePos")
	if not @error then
		$drop_point[0] = BitAND($msg_pos[0], 0xFFFF)
		if $drop_point[0] > 32767 then $drop_point[0] -= 65536
		$drop_point[1] = BitAND(BitShift($msg_pos[0], 16), 0xFFFF)
		if $drop_point[1] > 32767 then $drop_point[1] -= 65536
	endif
	; Get number of files dropped.
	local $ret_array = DllCall("shell32.dll", "int", "DragQueryFileW", "hwnd", $wParam, "int", 0xFFFFFFFF, "ptr", 0, "int", 0)
	; Reset array to correct size.
	global $dropped_items[$ret_array[0] + 1] = [$ret_array[0]]
	; Add item names to return array.
	for $i = 0 to $ret_array[0]-1
		$ret_array = DllCall("shell32.dll", "int", "DragQueryFileW", "hwnd", $wParam, "int", $i, "ptr", 0, "int", 0)
		$iSize = $ret_array[0]+1
		$pFileName = DllStructCreate("wchar[" & $iSize & "]")
		DllCall("shell32.dll", "int", "DragQueryFileW", "hwnd", $wParam, "int", $i, "ptr", DllStructGetPtr($pFileName), "int", $iSize)
		$dropped_items[$i + 1] = DllStructGetData($pFileName, 1)
		$pFileName = 0 ; release memory.
	next

	; Using UDF functions makes system go "Ding!"
	; global $dropped_items = _WinAPI_DragQueryFileEx($wParam, 0) ; 0 = files and folders (1=files, 2=folders)

	; $dropped_items is a [0] count array of all the files dropped.
	if $list_view_drop then
		Call("ListViewerDroppedItems", $hWnd, $dropped_items)
		return $GUI_RUNDEFMSG
	endif
	if $hWnd = $task_editor_dialog and $task_editor_input then
		if $dropped_items[0] then InsertDropPathIntoTask($task_editor_input, $task_editor_dialog, $dropped_items[1])
		return $GUI_RUNDEFMSG
	endif
	ProcessDroppedItems()
endfunc




; Keeps drops on app lists from being inserted into the task editor.
; Reads the current tab, target control IDs, $drop_point and $dropped_items.
; Uses ControlScreenPos() to accept the schedule skip group or the Options
; Idle Ignores input; appends every valid program through AppendAppToList().
; Returns false outside these targets, true for a targeted drop even when
; all files are rejected. ProcessDroppedItems() calls once for each drop.
func HandleAppListDrop()
	local $control = 0
	local $target = 0
	switch $current_tab
		case $SCHEDULES_TAB
			$control = $input_schedule_skip
			$target = $group_skip
		case $OPTIONS_TAB
			$control = $input_idle_ignore
			$target = $control
		case else
			return false
	endswitch
	if not $control or not $target then return false
	local $rect = ControlScreenPos($target)
	if not IsArray($rect) then return false
	if $drop_point[0] < $rect[0] or $drop_point[1] < $rect[1] or $drop_point[0] >= $rect[2] or $drop_point[1] >= $rect[3] then return false
	for $index = 1 to $dropped_items[0]
		AppendAppToList($control, $dropped_items[$index])
	next
	return true
endfunc

; Inserts a dropped path at the caret of a task input, replacing the
; selection and selecting the inserted text. Used by the config editor and
; the standalone task editor alike. Returns the new input text.
func InsertDropPathIntoTask($input_ctrl, $parent_gui, $drop_path)
	local $caret_pos = _GUICtrlEdit_GetSel($input_ctrl)
	local $current = GUICtrlRead($input_ctrl)
	local $chunk1 = $current
	local $chunk2 = ""
	if $caret_pos[0] <= $caret_pos[1] then
		$chunk1 = StringMid($current, 1, $caret_pos[0])
		$chunk2 = StringMid($current, $caret_pos[1]+1)
	endif
	local $item = TokenizeString($drop_path)
	local $sel_start = StringLen($chunk1)
	$current = $chunk1 & $item & $chunk2
	local $sel_end = -1
	if $chunk2 then $sel_end = StringLen($current)-StringLen($chunk2)
	GUICtrlSetData($input_ctrl, $current)
	ControlFocus($parent_gui, "", $input_ctrl)
	_GUICtrlEdit_SetSel($input_ctrl, $sel_start, $sel_end)
	return $current
endfunc




; DO something about those dropped items.
;
; Drop on a Tasks & Paths input used by the Options tab. Same filter
; rules as the picker buttons, values stored tokenized. Anything dropped
; here is consumed, misses included, so no drop on these inputs ever
; reaches the task input.
func HandlePathDrop($drop_path)
	local $is_dir = IsDir($drop_path)
	local $drop_ext = StringLower(GetExtension($drop_path))
	if $is_dir then $drop_ext = ""

	for $i = 0 to UBound($path_inputs)-1
		if not $path_inputs[$i] then continueloop
		local $path_rect = DllStructCreate("int l;int t;int r;int b")
		DllCall("user32.dll", "int", "GetWindowRect", "hwnd", GUICtrlGetHandle($path_inputs[$i]), "ptr", DllStructGetPtr($path_rect))
		if $drop_point[0] < DllStructGetData($path_rect, "l") or $drop_point[1] < DllStructGetData($path_rect, "t") or _
			$drop_point[0] >= DllStructGetData($path_rect, "r") or $drop_point[1] >= DllStructGetData($path_rect, "b") then continueloop

		switch $i
			case 1 ; Scripts folder. Files give their parent folder.
				local $drop_folder = $drop_path
				if not $is_dir then $drop_folder = GetParent($drop_folder)
				GUICtrlSetData($path_inputs[$i], TokenizeString($drop_folder))
				SaveOptionControlByID($path_inputs[$i])
				return true
			case 0, 4 ; Editor and log viewer. Only *.exe.
				if $is_dir or $drop_ext <> "exe" then return true
				GUICtrlSetData($path_inputs[$i], TokenizeString($drop_path))
				SaveOptionControlByID($path_inputs[$i])
				return true
			case 2 ; Date format has no drop behaviour. Swallow.
				return true
			case else ; Info file and colour report. Any file, no folders.
				if $is_dir then return true
				GUICtrlSetData($path_inputs[$i], TokenizeString($drop_path))
				SaveOptionControlByID($path_inputs[$i])
				return true
		endswitch
	next
	return false
endfunc



; Drops an audio file on the Sounds input, wrapped as its PlaySound()
; task. Anything else falls through to the path handling. Used by the
; editor drag-and-drop handler.
;
func HandleSoundDrop($drop_path)
	if not $input_sound then return false
	if IsDir($drop_path) then return false
	switch StringLower(GetExtension($drop_path))
		case "wav", "mp3"
		case else
			return false
	endswitch
	local $sound_rect = DllStructCreate("int l;int t;int r;int b")
	DllCall("user32.dll", "int", "GetWindowRect", "hwnd", GUICtrlGetHandle($input_sound), "ptr", DllStructGetPtr($sound_rect))
	if $drop_point[0] < DllStructGetData($sound_rect, "l") or $drop_point[1] < DllStructGetData($sound_rect, "t") or _
		$drop_point[0] >= DllStructGetData($sound_rect, "r") or $drop_point[1] >= DllStructGetData($sound_rect, "b") then return false
	GUICtrlSetData($input_sound, "PlaySound(" & TokenizeString($drop_path) & ")")
	SaveOptionControlByID($input_sound)
	return true
endfunc


; Routes dropped files and folders to the tab under the cursor.
; Used by the editor drag-and-drop handler.
;
func ProcessDroppedItems()

	debug("", @ScriptLineNumber, 3)
	debug("ProcessDroppedItems()", @ScriptLineNumber, 3)

	local $seq_opened = BeginHookSeq()

	if not $dropped_items[0] then
		EndHookSeq($seq_opened)
		return false
	endif

	if HandleAppListDrop() then
		EndHookSeq($seq_opened)
		return true
	endif

	; Drop a target only when it matches this Sentinel's kind.
	if $current_tab = $SENTINELS_TAB then
		local $input_rect = DllStructCreate("int l;int t;int r;int b")
		DllCall("user32.dll", "int", "GetWindowRect", "hwnd", GUICtrlGetHandle($input_sentinel_folder), "ptr", DllStructGetPtr($input_rect))
		if $drop_point[0] >= DllStructGetData($input_rect, "l") and $drop_point[1] >= DllStructGetData($input_rect, "t") and _
			$drop_point[0] < DllStructGetData($input_rect, "r") and $drop_point[1] < DllStructGetData($input_rect, "b") then
			if $sentinel_kinds[$current_sentinel] = $SENTINEL_KIND_FILE then
				local $added = false
				local $dupes = 0
				local $bad_drop = ""
				local $appended = SentinelAppendDropList(DeTokenizeString(GUICtrlRead($input_sentinel_folder)), $dropped_items, $added, $dupes, $bad_drop)
				if $added and SentinelFileListValid($appended) then
					GUICtrlSetData($input_sentinel_folder, TokenizeString($appended))
					SentinelFolderInputChanged()
				elseif $added then
					GUICtrlSetTip($input_sentinel_folder, "Not a valid file list.")
					DisplayTooltipMessage("Not a valid file list.", 2500, $TIP_TITLE)
				elseif $dupes > 0 then
					GUICtrlSetTip($input_sentinel_folder, "Already in the list.")
					DisplayTooltipMessage("Already in the list.", 2500, $TIP_TITLE)
				elseif $bad_drop <> "" then
					GUICtrlSetTip($input_sentinel_folder, "Not a valid file: " & $bad_drop)
					GUICtrlSetBkColor($input_sentinel_folder, $warning_color)
					DisplayTooltipMessage("Not a valid file: " & $bad_drop, 2500, $TIP_TITLE)
				endif
			elseif SentinelPathValid($dropped_items[1], $sentinel_kinds[$current_sentinel]) then
				GUICtrlSetData($input_sentinel_folder, TokenizeString($dropped_items[1]))
				SentinelFolderInputChanged()
			endif
			EndHookSeq($seq_opened)
			return true
		endif
	endif

	; Drops on the Options tab belong to Tasks & Paths.
	; Everything dropped here is consumed, so misses never reach the task input.
	if $current_tab = 4 then
		if $dropped_items[0] and HandleSoundDrop($dropped_items[1]) then
			EndHookSeq($seq_opened)
			return true
		endif
		if $dropped_items[0] then HandlePathDrop($dropped_items[1])
		EndHookSeq($seq_opened)
		return true
	endif

	$current_task_input = GUICtrlRead($input_task)
	local $item

	for $i = 1 to $dropped_items[0]
		$item = $dropped_items[$i]

		local $item_ext = GetExtension($item)
		if IsDir($item) then $item_ext = ""

		switch $item_ext
			case "ini"
				switch $current_tab
					case 0	; HotKeys
						ImportIniFile($item, false, $HOTKEY, $GUI_configeditor)

				case 1	; Triggers
					ImportIniFile($item, false, $ALL_TRIGGERS, $GUI_configeditor)

				case 2	; Sentinels
					ImportSentinels($item, $GUI_configeditor)

				case 3	; Schedules
					ImportSchedules($item, $GUI_configeditor)
				endswitch

			case else ; "kc" scripts, apps, whatever
				$current_task_input = InsertDropPathIntoTask($input_task, $GUI_configeditor, $item)

				exitloop ; This is fine - can only put one path usefully into command input.
		endswitch
	next
	EndHookSeq($seq_opened)
endfunc



Func Savetab()
	Iniwrite($Ini_Path, $my_name, "current_tab", $current_tab)
endfunc

; One-time Options tab welcome. Shows the scroll and drag instruction
; dialog on the first visit to the Options tab, then records
; options_welcome in the ini so later visits stay silent. Reads $ini_path
; and $GUI_configeditor, writes the ini once. Called from the editor main
; loop; runs no more than once per session via $options_welcome_done.
func ShowOptionsWelcome()
	$options_welcome_done = true
	if KeyBindIniRead($ini_path, $my_name, "options_welcome", "") <> "" then return
	UserDialog("KeyBind Options", "Welcome to KeyBind Options!" & @LF & @LF & _
		"Use scroll / wheel to show hidden groups." & @LF & _
		"Click labels to revert to previous settings." & @LF & _
		"Click and drag groups around by their titles." & @LF & _
		"This is a one-time notice!", $USER_DIALOG_OK)
	Iniwrite($ini_path, $my_name, "options_welcome", 1)
endfunc


; Good facility. Let's use it.
; Ask KeyBind to Reload() the new prefs (used on save and close)
func KeyBindReload()
	return DoReload()
endfunc


; Goodbye and Goodnight.
func CloseKeyBindConfig()
	debug("", @ScriptLineNumber, 3)
	debug("CloseKeyBindConfig()", @ScriptLineNumber, 3)
	SaveXYPrefs()
	$configeditor_open = false
endfunc


; Plans linked File Sentinel membership and task changes without writing files
; or runtime state. Takes the same source, member map, task and join/leave
; choices as ApplyLinkedSentinelTask; reads Sentinel names, links and saved
; tasks. Returns a pending key/value map on success or false when membership
; conflicts or no unlink is possible. Includes shared-task backups and cleanup
; of groups with fewer than two members.
func LinkedSentinelTaskChanges($source_name, $selected, $task, $join_link="", $leave=false)
	local $changes[]
	local $link = $sentinel_linked_tasks[$source_name]
	local $selected_names = MapKeys($selected)

	if UBound($selected_names) = 0 then
		if $link = "" then return false
		if not $leave then
			for $i = 1 to $sentinel_names[0]
				local $member = $sentinel_names[$i]
				if $member = $source_name or $sentinel_linked_tasks[$member] <> $link then continueloop
				$changes[SentinelKey($member, "linked_task")] = ""
			next
		endif
		$changes[SentinelKey($source_name, "linked_task")] = ""
		CleanLinkedSentinelChanges($link, $changes)
		return $changes
	endif

	if $link = "" and $join_link <> "" then
		local $group_found = false
		for $selected_name in $selected_names
			if $sentinel_linked_tasks[$selected_name] = $join_link then $group_found = true
		next
		if not $group_found then return false
	endif
	local $target_link = $link <> "" ? $link : $join_link
	for $selected_name in $selected_names
		if $sentinel_linked_tasks[$selected_name] <> "" and $sentinel_linked_tasks[$selected_name] <> $target_link then return false
	next
	if $link <> "" then
		for $i = 1 to $sentinel_names[0]
			local $other_member = $sentinel_names[$i]
			if $other_member = $source_name or $sentinel_linked_tasks[$other_member] <> $link or MapExists($selected, $other_member) then continueloop
			$changes[SentinelKey($other_member, "linked_task")] = ""
		next
	endif

	local $joining = $link = "" and $join_link <> ""
	local $saved_task
	if $link = "" then
		$link = $joining ? $join_link : NextLinkedSentinelTaskKey()
		if $joining then
			$saved_task = KeyBindIniRead($ini_path, $SENTINELS_SECTION, $link, "")
			if not ($saved_task == $task) then IniWrite($ini_path, $SENTINELS_SECTION, $link & "_backup", $saved_task)
		else
			$changes[$link & "_backup"] = ""
		endif
	else
		$saved_task = KeyBindIniRead($ini_path, $SENTINELS_SECTION, $link, "")
		if not ($saved_task == $task) then IniWrite($ini_path, $SENTINELS_SECTION, $link & "_backup", $saved_task)
	endif

	$changes[$link] = $task
	for $i = 1 to $sentinel_names[0]
		local $name = $sentinel_names[$i]
		if $name = $source_name or $sentinel_kinds[$name] <> $SENTINEL_KIND_FILE then continueloop
		if not MapExists($selected, $name) or $sentinel_linked_tasks[$name] <> "" then continueloop
		$changes[SentinelKey($name, "linked_task")] = $link
	next
	if $sentinel_linked_tasks[$source_name] <> $link then
		$changes[SentinelKey($source_name, "linked_task")] = $link
	endif

	CleanLinkedSentinelChanges($link, $changes)
	return $changes
endfunc
