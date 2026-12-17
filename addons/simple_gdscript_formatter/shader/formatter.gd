extends RefCounted
## Editor adapter and source formatting API for Godot shaders.

const EditorUtils = preload("../common/editor_utils.gd")
const Printer = preload("../common/printer.gd")
const Parser = preload("syntax/parser.gd")
const CstFormatter = preload("format/formatter.gd")


func format(code_edit: CodeEdit) -> String:
	var indent_size := EditorUtils.indent_size_for(code_edit)
	var width: int = ProjectSettings.get_setting(
		EditorUtils.LINE_WIDTH_SETTING,
		Printer.DEFAULT_LINE_WIDTH
	)
	return format_source(
		code_edit.text,
		EditorUtils.indentation_for(code_edit, indent_size),
		maxi(1, width),
		indent_size
	)


func format_source(
	code: String,
	indentation := "\t",
	line_width := Printer.DEFAULT_LINE_WIDTH,
	tab_width := Printer.DEFAULT_TAB_WIDTH
) -> String:
	var parser := Parser.new()
	var tree = parser.parse_source(code)
	if tree == null:
		return code
	var document = CstFormatter.new().format_shader(tree)
	var output := Printer.new().print_doc(document, indentation, line_width, tab_width)
	# A layout change must never merge operators or move code into a comment.
	return output if parser.matches_tokens(output) else code
