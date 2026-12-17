extends SceneTree
## Check all formatter addon scripts without rewriting their contents.

const MemberTests = preload("member_organization.gd")
const GDScriptFormatter = preload("res://addons/simple_gdscript_formatter/gdscript/formatter.gd")
const ShaderFormatter = preload("res://addons/simple_gdscript_formatter/shader/formatter.gd")

const ShaderParser = preload("res://addons/simple_gdscript_formatter/shader/syntax/parser.gd")
const ShaderKind = preload("res://addons/simple_gdscript_formatter/shader/syntax/cst.gd").Kind


func _collect_scripts(directory: String, paths: Array[String]) -> bool:
	var dir := DirAccess.open(directory)
	if dir == null:
		printerr("FAIL: cannot scan directory: ", directory)
		return false
	if dir.list_dir_begin() != OK:
		printerr("FAIL: cannot list directory: ", directory)
		return false
	var success := true
	var entry := dir.get_next()
	while not entry.is_empty():
		var path := directory.path_join(entry)
		if not entry.begins_with(".") and not dir.is_link(entry):
			if dir.current_is_dir():
				if not _collect_scripts(path, paths):
					success = false
			elif entry.get_extension() in ["gd", "gdshader"]:
				paths.append(path)
		entry = dir.get_next()
	dir.list_dir_end()
	return success


func _initialize() -> void:
	ProjectSettings.set_setting(
		GDScriptFormatter.ORGANIZE_MEMBERS_SETTING,
		GDScriptFormatter.DEFAULT_ORGANIZE_MEMBERS
	)
	var paths: Array[String] = []
	var failed := not _collect_scripts("res://addons/simple_gdscript_formatter/", paths)
	if not MemberTests.new().run():
		failed = true
	if not _check_shader():
		failed = true
	if paths.is_empty():
		printerr("FAIL: no formatter addon scripts found.")
		failed = true
	paths.append("res://test/gdscript_test.gd")
	paths.append("res://test/shader_test.gdshader")
	paths.sort()
	for path in paths:
		var source := FileAccess.get_file_as_string(path)
		if source.is_empty():
			printerr("FAIL: unreadable or empty script: ", path)
			failed = true
			continue
		var formatted: String
		if path.ends_with(".gdshader"):
			formatted = ShaderFormatter.new().format_source(source)
		else:
			formatted = GDScriptFormatter.new().format_source(source)
		if formatted != source:
			_report_difference(path, source, formatted)
			failed = true
		else:
			print("PASS: ", path, " is unchanged after one formatting pass.")
	quit(1 if failed else 0)


func _check_shader() -> bool:
	var parser := ShaderParser.new()
	var formatter := ShaderFormatter.new()
	var source := FileAccess.get_file_as_string("res://test/shader_test.gdshader")
	var tree = parser.parse_source(source)
	if tree == null or tree.source() != source:
		printerr("FAIL: shader catalogue did not round-trip through the CST")
		return false
	for width in [24, 40, 80, 100]:
		var output := formatter.format_source(source, "  ", width)
		if output == source or not parser.matches_tokens(output) or formatter.format_source(
			output,
			"  ",
			width
		) != output:
			printerr("FAIL: unstable shader layout or changed tokens at width ", width)
			return false
	var expression := " \tx = a + b * c;\r\n"
	tree = parser.parse_source(expression)
	if tree == null or tree.source() != expression:
		printerr("FAIL: shader whitespace was lost")
		return false
	var assignment = tree.children[0].children[0]
	if assignment.kind != ShaderKind.ASSIGNMENT or assignment.children[
		2
	].kind != ShaderKind.BINARY or assignment.children[2].children[
		1
	].spelling() != "+" or assignment.children[2].children[2].kind != ShaderKind.BINARY:
		printerr("FAIL: shader operator precedence")
		return false
	var cases := {
		"float x=calculate(alpha,beta,gamma);": "float x =\n  calculate(\n    alpha,\n    beta,\n    gamma\n  );\n",
		"void f(){call(value // note\n);}": "void f() {\n  call(\n    value // note\n  );\n}\n",
		"void f(){\n#if X\nfoo();\n#endif\n}": "void f() {\n#if X\n  foo();\n#endif\n}\n",
		"float x=a/*foo*/+b;": "float x = a /*foo*/ + b;\n",
		"x=+ +a- - -b;": "x = + +a - - -b;\n",
		"x=foo(1];": "x=foo(1];",
		"x=1;/* unfinished": "x=1;/* unfinished",
	}
	for input: String in cases:
		var actual := formatter.format_source(input, "  ", 24)
		if actual != cases[input]:
			_report_difference("shader: " + input, cases[input], actual)
			return false
	print("PASS: shader CST, precedence, token preservation, wrapping and recovery.")
	return true


func _report_difference(path: String, source: String, formatted: String) -> void:
	var expected_lines := source.split("\n")
	var actual_lines := formatted.split("\n")
	for index in maxi(expected_lines.size(), actual_lines.size()):
		var expected := expected_lines[index] if index < expected_lines.size() else "<EOF>"
		var actual := actual_lines[index] if index < actual_lines.size() else "<EOF>"
		if expected != actual:
			printerr("FAIL: %s:%d changed after one formatting pass." % [path, index + 1])
			printerr("  expected: ", expected.c_escape())
			printerr("  actual:   ", actual.c_escape())
			return
