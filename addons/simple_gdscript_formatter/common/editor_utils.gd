extends RefCounted

const LINE_WIDTH_SETTING = &"simple_gdscript_formatter/line_width"
const INDENT_TYPE_SPACES := 1


static func indent_size_for(code_edit: CodeEdit) -> int:
	var indent_size := code_edit.indent_size
	if Engine.is_editor_hint():
		indent_size = EditorInterface.get_editor_settings().get_setting(
			"text_editor/behavior/indent/size"
		)
	return maxi(1, indent_size)


static func indentation_for(code_edit: CodeEdit, indent_size: int) -> String:
	var use_spaces := code_edit.indent_use_spaces
	if Engine.is_editor_hint():
		var indent_type: int = EditorInterface.get_editor_settings().get_setting(
			"text_editor/behavior/indent/type"
		)
		use_spaces = indent_type == INDENT_TYPE_SPACES
	return " ".repeat(indent_size) if use_spaces else "\t"
