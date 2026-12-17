extends SceneTree
## Check all formatter addon scripts without rewriting their contents.

const Formatter = preload("res://addons/simple_gdscript_formatter/formatter.gd")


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
	ProjectSettings.set_setting(Formatter.ORGANIZE_MEMBERS_SETTING, Formatter.DEFAULT_ORGANIZE_MEMBERS)
	var paths: Array[String] = []
	var failed := not _collect_scripts("res://addons/simple_gdscript_formatter/", paths)
	paths.sort()
	if paths.is_empty():
		printerr("FAIL: no formatter addon scripts found.")
		failed = true
	for path in paths:
		var source := FileAccess.get_file_as_string(path)
		if source.is_empty():
			printerr("FAIL: unreadable or empty script: ", path)
			failed = true
			continue
		var formatter = Formatter.new()
		var formatted: String
		if path.ends_with(".gdshader"):
			formatted = formatter.format_shader_source(source, "\t")
		else:
			formatted = formatter.format_source(source)
		if formatted != source:
			_report_difference(path, source, formatted)
			failed = true
		else:
			print("PASS: ", path, " is unchanged after one formatting pass.")
	quit(1 if failed else 0)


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
