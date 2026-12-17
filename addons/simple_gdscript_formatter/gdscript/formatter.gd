extends RefCounted
## Editor adapter and dependency-free source formatting API.

const Parser = preload("syntax/parser.gd")
const CstFormatter = preload("format/formatter.gd")
const Printer = preload("../common/printer.gd")
const EditorUtils = preload("../common/editor_utils.gd")
const MemberOrganizer = preload("transform/member_organizer.gd")

const ORGANIZE_MEMBERS_SETTING = &"simple_gdscript_formatter/organize_members"
const LINE_WIDTH_SETTING = EditorUtils.LINE_WIDTH_SETTING
const DEFAULT_ORGANIZE_MEMBERS := true
const DEFAULT_LINE_WIDTH := Printer.DEFAULT_LINE_WIDTH


func format(code_edit: CodeEdit) -> String:
	var indent_size := EditorUtils.indent_size_for(code_edit)
	var line_width: int = ProjectSettings.get_setting(LINE_WIDTH_SETTING, DEFAULT_LINE_WIDTH)
	return format_source(
		code_edit.text,
		EditorUtils.indentation_for(code_edit, indent_size),
		maxi(1, line_width),
		indent_size
	)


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
