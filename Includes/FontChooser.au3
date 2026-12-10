#include-once
global const $FONT_CHOOSER_VERSION = "0.3.0"

#include <Array.au3>
#include <ComboConstants.au3>
#include <EditConstants.au3>
#include <FontConstants.au3>
#include <GuiComboBox.au3>
#include <GuiListBox.au3>
#include <WinAPIMisc.au3>
#include <WinAPISys.au3>
#include <GUIConstantsEx.au3>
#include <StaticConstants.au3>
#include <StringConstants.au3>
#include <WinAPIGdi.au3>
#include <WindowsConstants.au3>

; Custom font picker with a decimal size field. The Windows font
; dialog only lists whole point sizes, so this dialog offers a
; filterable typeface list, a size field accepting fractions such as
; 8.5, Bold and Italic boxes and a live preview. ConfigEditor dialog
; font selection shares this.

global const $FONT_CHOOSER_MIN_SIZE = 6
global const $FONT_CHOOSER_MAX_SIZE = 14
global const $FONT_CHOOSER_DEFAULT_SIZE = 8.5
global const $FONT_CHOOSER_DEFAULT_FACE = "Consolas"
global const $FONT_CHOOSER_TITLE = "Font"
global const $FONT_CHOOSER_UI_FACE = "Segoe UI"
global const $FONT_CHOOSER_UI_SIZE = 9
global const $FONT_CHOOSER_SIZES = "6|6.5|7|7.5|8|8.5|9|9.5|10|10|11|12|14"
global const $FONT_CHOOSER_PREVIEW_TEXT = "AaBbCc 0123456789"
global const $FONT_CHOOSER_W = 422
global const $FONT_CHOOSER_H = 126
global const $FONT_CHOOSER_MARGIN = 8
global const $FONT_CHOOSER_CONTROLS_X = 220
global const $FONT_CHOOSER_CONTROLS_W = 200
global const $FONT_CHOOSER_LABEL_X = 228
global const $FONT_CHOOSER_EDIT_X = 257
global const $FONT_CHOOSER_FACE_W = 155
global const $FONT_CHOOSER_FACE_VISIBLE = 40
global const $FONT_CHOOSER_ROW_FACE = 20
global const $FONT_CHOOSER_ROW_SIZE = 54
global const $FONT_CHOOSER_LABEL_W = 29
global const $FONT_CHOOSER_LABEL_H = 20
global const $FONT_CHOOSER_LABEL_Y_OFFSET = 4
global const $FONT_CHOOSER_COMBO_H = 24
global const $FONT_CHOOSER_SIZE_W = 48
global const $FONT_CHOOSER_BOLD_X = 320
global const $FONT_CHOOSER_BOLD_W = 46
global const $FONT_CHOOSER_ITALIC_X = 370
global const $FONT_CHOOSER_ITALIC_W = 46
global const $FONT_CHOOSER_CHECK_H = 22
global const $FONT_CHOOSER_PREVIEW_Y = 8
global const $FONT_CHOOSER_PREVIEW_W = 204
global const $FONT_CHOOSER_PREVIEW_H = 108
global const $FONT_CHOOSER_BUTTON_Y = 94
global const $FONT_CHOOSER_BUTTON_H = 22
global const $FONT_CHOOSER_OK_X = 308
global const $FONT_CHOOSER_OK_W = 48
global const $FONT_CHOOSER_CANCEL_X = 364
global const $FONT_CHOOSER_CANCEL_W = 48
global const $FONT_CHOOSER_POLL_MS = 10
global const $FONT_CHOOSER_X_KEY = "font_chooser_x"
global const $FONT_CHOOSER_Y_KEY = "font_chooser_y"
global const $FONT_SAMPLE_TEXT_KEY = "font_sample_text"
global const $FONT_SAMPLE_GAP = 20
global const $FONT_SAMPLE_BOX_W = 420
global const $FONT_SAMPLE_BOX_H = 240
global const $FONT_SAMPLE_CFI_W = 420
global const $FONT_SAMPLE_CFI_H = 160
; Verbatim KeyBind dialog strings. The notice pair is the real demo
; notice, the input trio the real recorder prompt with the voice
; greeting as typed text.
global const $FONT_SAMPLE_INFO_TITLE = "This is a notice"
global const $FONT_SAMPLE_INFO_TEXT = "You never have to see this notice again"
global const $FONT_SAMPLE_INPUT_TITLE = "Add Text"
global const $FONT_SAMPLE_INPUT_PROMPT = "Text to type:"
global const $FONT_SAMPLE_INPUT_DEFAULT = "Hello. I am @Voice. Welcome to Key Bind!"

; Last picker spot, kept between calls while the program runs. Both
; start at -1 for centred first placement and update on every close.
global $font_chooser_x = -1
global $font_chooser_y = -1
global $font_sample_text = ""
global $sample_info_open = false
global $sample_saved_dialog = ""
global $sample_saved_size = ""
global $sample_saved_input = ""


; Loads the last picker spot from an ini file into the shared globals.
; Takes an ini path and a section; reads both spot keys. Keeps each
; current global when its key is missing and coerces the rest with
; Int, so stray text parks the dialog top left. Returns true.
func FontChooserLoadPos($ini_path, $section)
	$font_chooser_x = Int(IniRead($ini_path, $section, $FONT_CHOOSER_X_KEY, $font_chooser_x))
	$font_chooser_y = Int(IniRead($ini_path, $section, $FONT_CHOOSER_Y_KEY, $font_chooser_y))
	return true
endfunc


; Saves the shared picker spot globals to an ini file. Takes an ini
; path and a section; writes both spot keys. Returns true after both
; writes, false when either write fails.
func FontChooserSavePos($ini_path, $section)
	if not IniWrite($ini_path, $section, $FONT_CHOOSER_X_KEY, $font_chooser_x) then return false
	if not IniWrite($ini_path, $section, $FONT_CHOOSER_Y_KEY, $font_chooser_y) then return false
	return true
endfunc


; Decides whether a point size is usable. Takes a size value plus a
; minimum and maximum; reads nothing. Returns true when the size holds
; digits with one optional decimal fraction inside the range, else
; false. Blank, negative and non numeric input all return false.
func FontChooserValidateSize($size, $min=$FONT_CHOOSER_MIN_SIZE, $max=$FONT_CHOOSER_MAX_SIZE)
	local $text = StringStripWS(String($size), $STR_STRIPLEADING + $STR_STRIPTRAILING)
	if not StringRegExp($text, "^\d+(?:\.\d+)?$") then return false
	local $value = Number($text)
	if $value < $min or $value > $max then return false
	return true
endfunc


; Splits a stored font preference into usable parts. Takes a
; name|size|weight|attribute string plus fallbacks for each field;
; reads nothing. Returns [name, size, weight, attribute], with
; malformed fields replaced by their fallback. Sizes, weights and
; attributes outside the accepted ranges fall back as well.
func FontChooserParseSpec($spec, $default_name=$FONT_CHOOSER_DEFAULT_FACE, $default_size=$FONT_CHOOSER_DEFAULT_SIZE, $default_weight=$FW_NORMAL, $default_attribute=$GUI_FONTNORMAL)
	local $font[4] = [$default_name, $default_size, $default_weight, $default_attribute]
	local $parts = StringSplit($spec, "|", $STR_ENTIRESPLIT)
	if $parts[0] >= 1 then
		local $face_name = StringStripWS($parts[1], $STR_STRIPLEADING + $STR_STRIPTRAILING)
		if $face_name <> "" then $font[0] = $face_name
	endif
	if $parts[0] >= 2 then
		if FontChooserValidateSize($parts[2]) then $font[1] = Number($parts[2])
	endif
	if $parts[0] >= 3 then
		local $face_weight = Int($parts[3])
		if $face_weight >= 100 and $face_weight <= 900 then $font[2] = $face_weight
	endif
	if $parts[0] >= 4 then
		local $face_attribute = Int($parts[4])
		if $face_attribute >= 0 and $face_attribute <= 14 then $font[3] = $face_attribute
	endif
	return $font
endfunc


; Joins font parts into a storable preference. Takes a face name, a
; decimal size, a weight and an attribute; reads nothing. Returns the
; name|size|weight|attribute string. Callers validate the size first
; with FontChooserValidateSize().
func FontChooserFormatSpec($face_name, $face_size, $face_weight, $face_attribute=0)
	return $face_name & "|" & $face_size & "|" & $face_weight & "|" & $face_attribute
endfunc


; Returns the installed families containing the typed text for the
; picker filter. Takes the FontChooserListFaces() array and a string;
; reads nothing. Returns a StringSplit shaped array containing the full
; list when the text is blank, or an array containing only 0 when nothing
; matches. Matching ignores case and matches at any position.
func FontChooserMatchFaces($faces, $text)
	local $find = StringStripWS(String($text), $STR_STRIPLEADING + $STR_STRIPTRAILING)
	if $find = "" then return $faces
	local $hits = ""
	for $index = 1 to $faces[0]
		if StringInStr($faces[$index], $find, $STR_NOCASESENSE) then $hits &= $faces[$index] & @LF
	next
	if $hits = "" then
		local $empty[1] = [0]
		return $empty
	endif
	return StringSplit(StringTrimRight($hits, 1), @LF, $STR_ENTIRESPLIT)
endfunc


; Refills the picker typeface list around the typed text. Takes the
; combo ID, its handle, the full FontChooserListFaces() array and the
; current text; reads nothing else. Restores the full list when the
; text names a family exactly, else shows only case-insensitive
; matches. The list opens only on arrow click, never uninvited, and
; the caller skips refills while it is open so the open list never
; rebuilds mid-interaction. Sets the typed text verbatim with the
; caret at its end; GUICtrlSetData cannot do this for text matching
; no item, it silently keeps the old text. Callers re-read the text
; after refilling so the loop can never chase a stale value. Returns
; true.
func FontChooserRefilterFaces($combo_face, $face_handle, $faces, $text)
	local $filter_text = StringStripWS(String($text), $STR_STRIPLEADING + $STR_STRIPTRAILING)
	local $shown = $faces
	if _ArraySearch($faces, $filter_text, 1) = -1 then $shown = FontChooserMatchFaces($faces, $filter_text)
	_GUICtrlComboBox_ResetContent($face_handle)
	for $index = 1 to $shown[0]
		_GUICtrlComboBox_AddString($face_handle, $shown[$index])
	next
	local $visible = $shown[0]
	if $visible > $FONT_CHOOSER_FACE_VISIBLE then $visible = $FONT_CHOOSER_FACE_VISIBLE
	if $visible > 0 then _GUICtrlComboBox_SetMinVisible($face_handle, $visible)
	_GUICtrlComboBox_SetEditText($face_handle, $text)
	GUICtrlSendMsg($combo_face, $EM_SETSEL, StringLen($text), StringLen($text))
	return true
endfunc


; Lists installed typeface names for the picker. Takes nothing; reads
; the system font table. Returns a StringSplit shaped array of sorted
; unique family names, or "" with @error 2 when enumeration finds no
; usable family. Duplicate style and script entries collapse to one.
func FontChooserListFaces()
	local $families = _WinAPI_EnumFontFamilies()
	if @error or not IsArray($families) then return SetError(2, 0, "")
	local $count = $families[0][0]
	if $count < 1 then return SetError(2, 0, "")
	local $names = ""
	for $row = 1 to $count
		local $name = StringStripWS($families[$row][0], $STR_STRIPLEADING + $STR_STRIPTRAILING)
		if $name = "" then continueloop
		if StringInStr(@LF & $names, @LF & $name & @LF) then continueloop
		$names &= $name & @LF
	next
	if $names = "" then return SetError(2, 0, "")
	local $sorted = StringSplit(StringTrimRight($names, 1), @LF, $STR_ENTIRESPLIT)
	_ArraySort($sorted, 0, 1)
	return $sorted
endfunc


; Return a temporary preview value for the item under the pointer.
; Takes a combo control ID and its selected/typed value. Reads the open
; dropdown list and screen pointer position; returns the hovered item text,
; or the supplied value if the list is closed or the pointer is outside it.
; Changes no selection or preference. The chooser calls this on each poll
; for both font and size, so leaving the list restores the selected preview.
func FontChooserHoverValue($combo, $selected)
	if not _GUICtrlComboBox_GetDroppedState($combo) then return $selected
	local $info
	if not _GUICtrlComboBox_GetComboBoxInfo($combo, $info) then return $selected
	local $list = DllStructGetData($info, "hList")
	local $point = _WinAPI_GetMousePos(true, $list)
	if not IsDllStruct($point) then return $selected
	local $index = _GUICtrlListBox_ItemFromPoint($list, DllStructGetData($point, "X"), DllStructGetData($point, "Y"))
	if $index < 0 then return $selected
	local $text = ""
	if _GUICtrlComboBox_GetLBText($combo, $index, $text) = $CB_ERR then return $selected
	return $text
endfunc


; Shows a font dialog with a decimal size field and a live preview.
; Takes a face name, a decimal size, a weight, an attribute, an owner
; window handle, a size range plus an ini path and section; reads the
; installed typefaces. Returns [name, size, weight, attribute] when
; the user confirms, or "" with @error 2 for a typeface list failure
; and 3 for user cancellation. Starting sizes outside the range are
; clamped to the nearest limit; OK accepts only sizes in range. Typing in
; the Typeface box filters the list to matches for arrow opening,
; pausing while the list is open; an exact name restores the full
; exact name restores the full list. The Bold box shows checked for
; 400. The Italic box shows checked when the italic bit is set and
; returns 2 or 0; other attribute bits do not survive a picker save.
; An unknown face is appended to the list so it stays selectable. An
; invalid size on OK keeps the dialog open with a tooltip. The dialog
; opens at the last saved spot and stores its spot back when both ini
; values are given; a failed spot write never fails the pick. $font_type
; selects the sample set shown beside the picker, dialog_font or inputbox_font.
; Single-clicking the preview shows the matching sample dialog with the
; current candidate, refreshed on every click; double-clicking it edits
; the sample text.
; Restores both AutoIt options before returning.
func ChooseFontWithFraction($face_name, $face_size, $face_weight, $face_attribute=0, $owner=0, $min=$FONT_CHOOSER_MIN_SIZE, $max=$FONT_CHOOSER_MAX_SIZE, $ini_path="", $section="", $font_type="dialog_font")
	if $face_size < $min then $face_size = $min
	if $face_size > $max then $face_size = $max
	if $ini_path <> "" and $section <> "" then FontChooserLoadPos($ini_path, $section)
	if $ini_path <> "" and $section <> "" then FontSampleLoadPrefs($ini_path, $section)
	local $faces = FontChooserListFaces()
	if @error then return SetError(2, 0, "")
	local $event_mode = AutoItSetOption("GUIOnEventMode", 0)
	local $coord_mode = AutoItSetOption("GUICoordMode", 1)
	local $dialog = GUICreate($FONT_CHOOSER_TITLE, $FONT_CHOOSER_W, $FONT_CHOOSER_H, $font_chooser_x, $font_chooser_y, BitOR($WS_CAPTION, $WS_SYSMENU), BitOR($WS_EX_DLGMODALFRAME, $WS_EX_TOPMOST), $owner)
	GUISetFont($FONT_CHOOSER_UI_SIZE, $FW_NORMAL, $GUI_FONTNORMAL, $FONT_CHOOSER_UI_FACE, $dialog)
	local $face_tip = "Choose a font, or type to filter the list." & @LF & "Hover over an item in the open list for a live preview." & @LF & "Click an item to select it; click outside the list to keep your current selection."
	local $size_tip = "Size must be from " & $min & " to " & $max & " points; decimals such as 8.5 are accepted." & @LF & "Hover over an item in the open list for a live preview." & @LF & "Click an item to select it; click outside the list to keep your current selection."
	local $label_font = GUICtrlCreateLabel("Font:", $FONT_CHOOSER_LABEL_X, $FONT_CHOOSER_ROW_FACE + $FONT_CHOOSER_LABEL_Y_OFFSET, $FONT_CHOOSER_LABEL_W, $FONT_CHOOSER_LABEL_H)
	GUICtrlSetTip(-1, $face_tip)
	; local $combo_face = GUICtrlCreateCombo("", $FONT_CHOOSER_EDIT_X, $FONT_CHOOSER_ROW_FACE, $FONT_CHOOSER_FACE_W, $FONT_CHOOSER_COMBO_H, $CBS_DROPDOWN)
	local $combo_face = GUICtrlCreateCombo("", $FONT_CHOOSER_EDIT_X, $FONT_CHOOSER_ROW_FACE, $FONT_CHOOSER_FACE_W, $FONT_CHOOSER_COMBO_H, $GUI_SS_DEFAULT_COMBO)
	GUICtrlSetTip($combo_face, $face_tip)
	local $face_handle = GUICtrlGetHandle($combo_face)
	for $index = 1 to $faces[0]
		_GUICtrlComboBox_AddString($face_handle, $faces[$index])
	next
	if _ArraySearch($faces, $face_name, 1) = -1 then GUICtrlSetData($combo_face, $face_name)
	GUICtrlSetData($combo_face, $face_name)
	if GUICtrlRead($combo_face) <> $face_name then _GUICtrlComboBox_SetEditText($face_handle, $face_name)
	_GUICtrlComboBox_SetMinVisible($face_handle, $FONT_CHOOSER_FACE_VISIBLE)
	GUICtrlCreateLabel("Size:", $FONT_CHOOSER_LABEL_X, $FONT_CHOOSER_ROW_SIZE + $FONT_CHOOSER_LABEL_Y_OFFSET, $FONT_CHOOSER_LABEL_W, $FONT_CHOOSER_LABEL_H)
	GUICtrlSetTip(-1, $size_tip)
	local $combo_size = GUICtrlCreateCombo("", $FONT_CHOOSER_EDIT_X, $FONT_CHOOSER_ROW_SIZE, $FONT_CHOOSER_SIZE_W, $FONT_CHOOSER_COMBO_H)
	GUICtrlSetTip($combo_size, $size_tip)
	local $sizes = StringSplit($FONT_CHOOSER_SIZES, "|", $STR_ENTIRESPLIT)
	for $index = 1 to $sizes[0]
		GUICtrlSetData($combo_size, $sizes[$index])
	next
	GUICtrlSetData($combo_size, String($face_size))
	if GUICtrlRead($combo_size) <> String($face_size) then _GUICtrlComboBox_SetEditText(GUICtrlGetHandle($combo_size), String($face_size))
	local $check_bold = GUICtrlCreateCheckbox("Bold", $FONT_CHOOSER_BOLD_X, $FONT_CHOOSER_ROW_SIZE, $FONT_CHOOSER_BOLD_W, $FONT_CHOOSER_CHECK_H)
	GUICtrlSetTip($check_bold, "Toggle bold. The preview updates immediately.")
	if $face_weight >= $FW_MEDIUM then GUICtrlSetState($check_bold, $GUI_CHECKED)
	local $check_italic = GUICtrlCreateCheckbox("Italic", $FONT_CHOOSER_ITALIC_X, $FONT_CHOOSER_ROW_SIZE, $FONT_CHOOSER_ITALIC_W, $FONT_CHOOSER_CHECK_H)
	GUICtrlSetTip($check_italic, "Toggle italic. The preview updates immediately.")
	if BitAND($face_attribute, $GUI_FONTITALIC) then GUICtrlSetState($check_italic, $GUI_CHECKED)
	local $preview = GUICtrlCreateLabel($font_sample_text, $FONT_CHOOSER_MARGIN, $FONT_CHOOSER_PREVIEW_Y, $FONT_CHOOSER_PREVIEW_W, $FONT_CHOOSER_PREVIEW_H, BitOR($SS_CENTER, $SS_CENTERIMAGE))
	GUICtrlSetTip($preview, "Live preview of the current font, size, bold and italic settings." & @LF & "Hover over Font or Size list items to preview them before selecting." & @LF & "Single-click toggles the sample dialogs; double-click edits the sample text.")
	local $butt_ok = GUICtrlCreateButton("OK", $FONT_CHOOSER_OK_X, $FONT_CHOOSER_BUTTON_Y, $FONT_CHOOSER_OK_W, $FONT_CHOOSER_BUTTON_H)
	GUICtrlSetTip($butt_ok, "Use the selected font settings.")
	local $butt_cancel = GUICtrlCreateButton("Cancel", $FONT_CHOOSER_CANCEL_X, $FONT_CHOOSER_BUTTON_Y, $FONT_CHOOSER_CANCEL_W, $FONT_CHOOSER_BUTTON_H)
	GUICtrlSetTip($butt_cancel, "Close without changing the font preference.")
	GUICtrlSetState($combo_face, $GUI_FOCUS)
	GUISetState(@SW_SHOW, $dialog)
	local $confirmed = false
	local $result[4] = [$face_name, $face_size, $face_weight, $face_attribute]
	local $last_face = $face_name, $last_size = "", $last_bold = -1, $last_italic = -1
	local $last_face_text = GUICtrlRead($combo_face)
	local $good[4] = [$face_name, $face_size, $face_weight, $face_attribute]
	$sample_info_open = false ; fresh session owns no samples
	local $click_pending = false
	local $click_timer = 0
	local $dbl_time = 500
	local $dbl_call = DllCall("user32.dll", "uint", "GetDoubleClickTime")
	if not @error and IsArray($dbl_call) then $dbl_time = $dbl_call[0]
	while 1
		local $evt = GUIGetMsg(1)
		local $msg_id = 0
		local $msg_win = 0
		if IsArray($evt) then
			$msg_id = $evt[0]
			$msg_win = $evt[1]
		endif
		if $msg_id = $butt_cancel then exitloop
		if $msg_id = $GUI_EVENT_CLOSE or $msg_id = $info_box_label then
			if $msg_win = $dialog then exitloop
			if $msg_win = $GUI_info_box then
				CloseInfoBox()
				$sample_info_open = false
				FontSampleRestack($owner)
			endif
		endif
		if $msg_id = $butt_ok then
			local $typed = StringStripWS(GUICtrlRead($combo_size), $STR_STRIPLEADING + $STR_STRIPTRAILING)
			if not FontChooserValidateSize($typed, $min, $max) then
				ToolTip($size_tip)
				GUICtrlSetState($combo_size, $GUI_FOCUS)
				continueloop
			endif
			local $picked_bold = GUICtrlRead($check_bold)
			local $picked_weight = $FW_NORMAL
			if $picked_bold = $GUI_CHECKED then $picked_weight = $FW_BOLD
			local $picked_attribute = $GUI_FONTNORMAL
			if GUICtrlRead($check_italic) = $GUI_CHECKED then $picked_attribute = $GUI_FONTITALIC
			$result[0] = GUICtrlRead($combo_face)
			$result[1] = Number($typed)
			$result[2] = $picked_weight
			$result[3] = $picked_attribute
			$confirmed = true
			exitloop
		endif
		if $msg_id = $preview then
			if $click_pending and TimerDiff($click_timer) < $dbl_time then
				$click_pending = false
				FontSampleEdit($ini_path, $section, $preview, $good, $dialog, $owner)
			else
				$click_pending = true
				$click_timer = TimerInit()
			endif
		endif
		if $click_pending and TimerDiff($click_timer) >= $dbl_time then
			$click_pending = false
			if $font_type = "inputbox_font" then
				for $lock_id = $label_font to $butt_cancel
					GUICtrlSetState($lock_id, $GUI_DISABLE)
				next
			endif
			FontSampleToggle($font_type, $good, $dialog, $owner, $preview, $ini_path, $section)
			if $font_type = "inputbox_font" then
				for $lock_id = $label_font to $butt_cancel
					GUICtrlSetState($lock_id, $GUI_ENABLE)
				next
			endif
		endif
		local $now_face = GUICtrlRead($combo_face)
		if $now_face <> $last_face_text and not _GUICtrlComboBox_GetDroppedState($face_handle) then
			FontChooserRefilterFaces($combo_face, $face_handle, $faces, $now_face)
			$now_face = GUICtrlRead($combo_face)
		endif
		$last_face_text = $now_face
		$now_face = FontChooserHoverValue($combo_face, $now_face)
		local $now_size = FontChooserHoverValue($combo_size, GUICtrlRead($combo_size))
		$now_size = StringStripWS($now_size, $STR_STRIPLEADING + $STR_STRIPTRAILING)
		local $now_bold = GUICtrlRead($check_bold)
		local $now_italic = GUICtrlRead($check_italic)
		if $now_face <> $last_face or $now_size <> $last_size or $now_bold <> $last_bold or $now_italic <> $last_italic then
			$last_face = $now_face
			$last_size = $now_size
			$last_bold = $now_bold
			$last_italic = $now_italic
			ToolTip("")
			if FontChooserValidateSize($now_size, $min, $max) then
				local $preview_weight = $FW_NORMAL
				if $now_bold = $GUI_CHECKED then $preview_weight = $FW_BOLD
				local $preview_attribute = $GUI_FONTNORMAL
				if $now_italic = $GUI_CHECKED then $preview_attribute = $GUI_FONTITALIC
				GUICtrlSetFont($preview, Number($now_size), $preview_weight, $preview_attribute, $now_face)
				$good[0] = $now_face
				$good[1] = Number($now_size)
				$good[2] = $preview_weight
				$good[3] = $preview_attribute
				FontSampleRefresh($good, $dialog, $owner, $ini_path, $section)
			endif
		endif
		Sleep($FONT_CHOOSER_POLL_MS)
	wend
	ToolTip("")
	if $sample_info_open then
		if IsHWnd($GUI_info_box) then CloseInfoBox()
		$sample_info_open = false
	endif
	FontSampleRestack($owner)
	local $spot = WinGetPos($dialog)
	if IsArray($spot) then
		$font_chooser_x = $spot[0]
		$font_chooser_y = $spot[1]
	endif
	if $ini_path <> "" and $section <> "" then FontChooserSavePos($ini_path, $section)
	GUIDelete($dialog)
	FontSampleRestack($owner)
	AutoItSetOption("GUIOnEventMode", $event_mode)
	AutoItSetOption("GUICoordMode", $coord_mode)
	if not $confirmed then return SetError(3, 0, "")
	return $result
endfunc

; Loads the sample text for the picker preview. Takes an ini path and
; section; reads the sample text key. Keeps the current text when the
; path, section or key is missing. Falls back to the picker preview
; text, so the first run behaves exactly like before. Returns true.
func FontSampleLoadPrefs($ini_path, $section)
	if $ini_path = "" or $section = "" then return true
	$font_sample_text = IniRead($ini_path, $section, $FONT_SAMPLE_TEXT_KEY, $FONT_CHOOSER_PREVIEW_TEXT)
	return true
endfunc





; Writes the candidate font over the live preferences. Takes an ini path
; and section plus the candidate array; stashes the raw dialog_font,
; message_text_size and inputbox_font values in globals first. The next
; real dialog created reads the candidate; call FontSampleSwapOut at once
; after creation. Returns true when the swap happened, false with an
; empty ini path or section.
func FontSampleSwapIn($ini_path, $section, $candidate, $for_input)
	if $ini_path = "" or $section = "" then return false
	if $for_input then
		$sample_saved_input = IniRead($ini_path, $section, "inputbox_font", "")
		IniWrite($ini_path, $section, "inputbox_font", FontChooserFormatSpec($candidate[0], $candidate[1], $candidate[2], $candidate[3]))
	else
		$sample_saved_dialog = IniRead($ini_path, $section, "dialog_font", "")
		$sample_saved_size = IniRead($ini_path, $section, "message_text_size", "")
		IniWrite($ini_path, $section, "dialog_font", FontChooserFormatSpec($candidate[0], $candidate[1], $candidate[2], $candidate[3]))
		IniWrite($ini_path, $section, "message_text_size", Int($candidate[1]))
	endif
	return true
endfunc


; Restores the preferences stashed by FontSampleSwapIn. Takes an ini path
; and section; writes the stashed raw values back and clears the stash.
; False stashes stay untouched. Returns true.
func FontSampleSwapOut($ini_path, $section)
	if $ini_path = "" or $section = "" then return true
	if $sample_saved_dialog <> false then IniWrite($ini_path, $section, "dialog_font", $sample_saved_dialog)
	if $sample_saved_size <> false then IniWrite($ini_path, $section, "message_text_size", $sample_saved_size)
	if $sample_saved_input <> false then IniWrite($ini_path, $section, "inputbox_font", $sample_saved_input)
	$sample_saved_dialog = false
	$sample_saved_size = false
	$sample_saved_input = false
	return true
endfunc


; Clamps a spot inside the work area. Takes the spot, a width and height
; plus work area bounds; returns the spot pinned inside. Shared by the
; centred and fallback placements. Returns [x, y].
func FontSampleClampSpot($x, $y, $w, $h, $wl, $wt, $wr, $wb)
	if $x + $w > $wr then $x = $wr - $w
	if $x < $wl then $x = $wl
	if $y + $h > $wb then $y = $wb - $h
	if $y < $wt then $y = $wt
	local $at[2] = [$x, $y]
	return $at
endfunc


; Picks a spot for one sample dialog beside the picker. Takes the picker
; WinGetPos() array, an owner rect to avoid, a width and a height; reads
; the primary work area. Tries right, left, below then above with the
; sample gap; the first spot fully inside the work area and clear of both
; rects wins. Falls back to the right-side spot clamped into the work
; area, or -1, -1 for centred creation when the picker rect is missing.
; A moved sample is never moved back; this only places new samples.
; Returns [x, y]; centred on the rect when $centre is true.
func FontSampleSpotRect($rect, $avoid, $w, $h, $centre=false)
	local $centred[2] = [-1, -1]
	if not IsArray($rect) then return $centred
	local $work = _WinAPI_GetWorkArea()
	local $wl = 0, $wt = 0, $wr = @DesktopWidth, $wb = @DesktopHeight
	if IsDllStruct($work) then
		$wl = DllStructGetData($work, "Left")
		$wt = DllStructGetData($work, "Top")
		$wr = DllStructGetData($work, "Right")
		$wb = DllStructGetData($work, "Bottom")
	endif
	if $centre then
		local $cx = $rect[0] + Int($rect[2] / 2) - Int($w / 2)
		local $cy = $rect[1] + Int($rect[3] / 2) - Int($h / 2)
		return FontSampleClampSpot($cx, $cy, $w, $h, $wl, $wt, $wr, $wb)
	endif
	local $spots[4][2] = [[$rect[0] + $rect[2] + $FONT_SAMPLE_GAP, $rect[1]], [$rect[0] - $w - $FONT_SAMPLE_GAP, $rect[1]], [$rect[0], $rect[1] + $rect[3] + $FONT_SAMPLE_GAP], [$rect[0], $rect[1] - $h - $FONT_SAMPLE_GAP]]
	for $index = 0 to 3
		local $spot_x = $spots[$index][0]
		local $spot_y = $spots[$index][1]
		if $spot_x >= $wl and $spot_y >= $wt and $spot_x + $w <= $wr and $spot_y + $h <= $wb _
				and not FontSampleOverlaps($spot_x, $spot_y, $w, $h, $rect) and not FontSampleOverlaps($spot_x, $spot_y, $w, $h, $avoid) then
			local $at[2] = [$spot_x, $spot_y]
			return $at
		endif
	next
	return FontSampleClampSpot($rect[0] + $rect[2] + $FONT_SAMPLE_GAP, $rect[1], $w, $h, $wl, $wt, $wr, $wb)
endfunc


; Tells whether a candidate spot covers a window rect. Takes the spot, a
; width and height plus a WinGetPos() array; anything missing counts as
; no overlap so placement never blocks on it. Returns true on overlap.
func FontSampleOverlaps($x, $y, $w, $h, $rect)
	if not IsArray($rect) then return false
	if $x + $w <= $rect[0] or $rect[0] + $rect[2] <= $x then return false
	if $y + $h <= $rect[1] or $rect[1] + $rect[3] <= $y then return false
	return true
endfunc


; Shows the real modeless InfoBox sample at the candidate font. Takes the
; candidate array, the picker and editor handles plus an ini path and
; section. Uses the same swap dance around the real ShowInfoBox, which
; reuses its window, so repeat calls refresh the open sample in place; a
; moved sample keeps its spot. Returns true.
func FontSampleShowInfo($candidate, $dialog, $editor, $ini_path, $section)
	local $rect = 0
	if $dialog then $rect = WinGetPos($dialog)
	local $avoid = 0
	if $editor then $avoid = WinGetPos($editor)
	local $spot = FontSampleSpotRect($rect, $avoid, $FONT_SAMPLE_BOX_W, $FONT_SAMPLE_BOX_H)
	FontSampleSwapIn($ini_path, $section, $candidate, false)
	ShowInfoBox($FONT_SAMPLE_INFO_TITLE, $FONT_SAMPLE_INFO_TEXT, $spot[0], $spot[1], 0, false, true)
	FontSampleSwapOut($ini_path, $section)
	$sample_info_open = true
	return true
endfunc


; Shows the real input sample at the candidate font. Takes the candidate
; array, the picker, editor and preview handles plus an ini path and
; section. Centres the input box on the clicked preview, swaps the
; candidate over the live inputbox preference and calls the real input
; box with genuine strings; the typed result is discarded and the stash
; restored on return. Returns true.
func FontSampleShowInput($candidate, $dialog, $editor, $preview, $ini_path, $section)
	local $rect = 0
	if $preview then $rect = WinGetPos(GUICtrlGetHandle($preview))
	if not IsArray($rect) and $dialog then $rect = WinGetPos($dialog)
	local $avoid = 0
	if $editor then $avoid = WinGetPos($editor)
	local $spot = FontSampleSpotRect($rect, $avoid, $FONT_SAMPLE_CFI_W, $FONT_SAMPLE_CFI_H, true)
	FontSampleSwapIn($ini_path, $section, $candidate, true)
	CorzFancyInputBox($FONT_SAMPLE_INPUT_TITLE, $FONT_SAMPLE_INPUT_PROMPT, $FONT_SAMPLE_INPUT_DEFAULT, "", default, default, $spot[0], $spot[1], 0, 0, -1, $ini_path, $section, 0, -1, true)
	FontSampleRestack($editor)
	FontSampleSwapOut($ini_path, $section)
	return true
endfunc


; Shows the sample dialog for one font preference. Takes the set name
; and candidate array plus the picker and editor handles, ini path and
; section. Dialog mode re-shows the real InfoBox at the candidate
; font; input mode shows the real input box snapshot. A
; dismissed sample leaves nothing behind. Returns true.
func FontSampleToggle($font_type, $candidate, $dialog, $editor, $preview, $ini_path, $section)
	if $font_type = "inputbox_font" then
		FontSampleShowInput($candidate, $dialog, $editor, $preview, $ini_path, $section)
		return true
	endif
	if $sample_info_open and not IsHWnd($GUI_info_box) then $sample_info_open = false
	FontSampleShowInfo($candidate, $dialog, $editor, $ini_path, $section)
	return true
endfunc


; Refreshes the open sample InfoBox to the latest candidate font. Takes
; the candidate array, the picker and editor handles plus an ini path
; and section. Re-shows through the swap dance, which reuses the window
; in place, so a moved sample is never moved back. Does nothing when no
; sample is open. Returns true.
func FontSampleRefresh($candidate, $dialog, $editor, $ini_path, $section)
	if not $sample_info_open then return true
	if not IsHWnd($GUI_info_box) then
		$sample_info_open = false
		return true
	endif
	FontSampleShowInfo($candidate, $dialog, $editor, $ini_path, $section)
	return true
endfunc


; Edits the sample text through a standard input box. Takes an ini path
; and section, the preview label, the candidate array plus the picker
; and editor handles; reads the sample text global. Cancellation changes
; nothing. Success stores the text, saves the key when an ini path and
; section are given and shows it at once in the preview. Refreshes any
; open sample. Returns true on save, false on cancel.
func FontSampleEdit($ini_path, $section, $preview, $candidate, $dialog, $editor)
	local $text = CorzFancyInputBox("Sample text", "Words for the font preview samples:", $font_sample_text)
	FontSampleRestack($editor)
	if @error then return false
	$font_sample_text = $text
	if $ini_path <> "" and $section <> "" then IniWrite($ini_path, $section, $FONT_SAMPLE_TEXT_KEY, $text)
	GUICtrlSetData($preview, $text)
	FontSampleRefresh($candidate, $dialog, $editor, $ini_path, $section)
	return true
endfunc

; Pins the editor back on top and activates it. Takes the editor handle;
; does nothing without one. Mirrors the file-dialog close sequence so a
; closing sample or picker never strands the editor behind other apps.
; Returns true.
func FontSampleRestack($editor)
	if not IsHWnd($editor) then return true
	WinSetOnTop($editor, "", 0)
	WinSetOnTop($editor, "", A2RBool($always_on_top))
	WinActivate($editor)
	return true
endfunc
