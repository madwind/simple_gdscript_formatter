extends RefCounted
## Editor adapter and dependency-free source formatting API.

const Parser = preload("syntax/parser.gd")
const CstFormatter = preload("format/formatter.gd")
const Printer = preload("format/printer.gd")
const ShaderFormatter = preload("shader_formatter.gd")
const MemberOrganizer = preload("transform/member_organizer.gd")

const ORGANIZE_MEMBERS_SETTING = &"simple_gdscript_formatter/organize_members"
const LINE_WIDTH_SETTING = &"simple_gdscript_formatter/line_width"
const DEFAULT_ORGANIZE_MEMBERS := true
const DEFAULT_LINE_WIDTH := Printer.DEFAULT_LINE_WIDTH
const INDENT_TYPE_SPACES := 1


func format(code_edit: CodeEdit) -> String:
	var indent_size := _indent_size_for(code_edit)
	var line_width: int = ProjectSettings.get_setting(LINE_WIDTH_SETTING, DEFAULT_LINE_WIDTH)
	return format_source(
		code_edit.text,
		_indentation_for(code_edit, indent_size),
		maxi(1, line_width),
		indent_size
	)


func format_shader(code_edit: CodeEdit) -> String:
	var indent_size := _indent_size_for(code_edit)
	return format_shader_source(code_edit.text, _indentation_for(code_edit, indent_size))


func format_source(
	source: String,
	indent_text := "\t",
	line_width := DEFAULT_LINE_WIDTH,
	tab_width := Printer.DEFAULT_TAB_WIDTH
) -> String:
	var parser = Parser.new()
	var tree = parser.parse_source(source)
	if tree == null:
		return source
	if ProjectSettings.get_setting(ORGANIZE_MEMBERS_SETTING, DEFAULT_ORGANIZE_MEMBERS):
		var organized: String = MemberOrganizer.new().organize_tree(tree)
		if organized != source:
			tree = parser.parse_source(organized)
			if tree == null:
				return organized
	var document = CstFormatter.new().format_script(tree)
	return Printer.new().print_doc(document, indent_text, line_width, tab_width)


func format_shader_source(source: String, indent_text := "\t") -> String:
	return ShaderFormatter.new().format_source(source, indent_text)


func _indent_size_for(code_edit: CodeEdit) -> int:
	var indent_size := code_edit.indent_size
	if Engine.is_editor_hint():
		indent_size = EditorInterface.get_editor_settings().get_setting(
			"text_editor/behavior/indent/size"
		)
	return maxi(1, indent_size)


func _indentation_for(code_edit: CodeEdit, indent_size: int) -> String:
	var use_spaces := code_edit.indent_use_spaces
	if Engine.is_editor_hint():
		var indent_type: int = EditorInterface.get_editor_settings().get_setting(
			"text_editor/behavior/indent/type"
		)
		use_spaces = indent_type == INDENT_TYPE_SPACES
	return " ".repeat(indent_size) if use_spaces else "\t"
