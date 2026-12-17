extends RefCounted

const Formatter = preload("res://addons/simple_gdscript_formatter/gdscript/formatter.gd")

var passed := true


func run() -> bool:
	_check(
		"multiple dependencies",
		[
			"var _base := 10",
			"var _scale := 2",
			"var damage := _base * _scale",
			"var health := 100",
			"var speed := 5"
		],
		[3, 4, 0, 1, 2]
	)
	_check(
		"transitive and duplicate references",
		["var _a := 1", "var _b := _a + _a", "var c := -(_b + 1)", "var d := 2"],
		[3, 0, 1, 2]
	)
	_check(
		"newly available priority",
		["var _a := 1", "var _b := 2", "var x := _a", "var y := 3"],
		[3, 0, 2, 1]
	)
	_check(
		"nested collections",
		["var _a := 1", 'var data := { "a": [_a, (_a + 1)] }', "var b := 0"],
		[2, 0, 1]
	)
	_check(
		"category order",
		[
			"var _x := 1",
			"@onready var delayed := 1",
			"var normal := 0",
			"static var shared := 1",
			"@export var speed := 2"
		],
		[3, 4, 2, 0, 1]
	)
	_check(
		"export dependency and Inspector order",
		["var _x := 1", "@export var a := _x", "@export var b := 2", "var c := 3"],
		[3, 0, 1, 2]
	)
	_check(
		"attached documentation",
		["var _x := 1", "## Speed\nvar speed := 2"],
		[1, 0]
	)
	_check("cycle", ["var _a = b", "var b = _a", "var c := 3"], [0, 1, 2])
	_check("forward read", ["var _a = b", "var b := 1", "var c := 3"], [0, 1, 2])
	for boundary in [
		"var value := randf()",
		"var value = load(path)",
		"var value := Node.new()",
		"var value = [nested()]",
		"var value = object.property",
		"var value = data[0]",
		"var value = unknown",
		"var value: int:\n\tget:\n\t\treturn 1",
		"@onready var value := $Node",
		"@export_group(\"Movement\")\n@export var _speed := 5",
		"@warning_ignore_start(\"unused_private_class_variable\")\nvar _unused := 0",
		"#region Fields\nvar _value := 1",
	]:
		_check(boundary, ["var _x := 1", boundary, "var y := 2"], [0, 1, 2])
	_expect(
		"inner class",
		"class Nested:\n\tvar _a := 1\n\tvar b := 2\n\nvar _c := 3\nvar d := 4\n",
		"class Nested:\n\tvar b := 2\n\tvar _a := 1\n\n\nvar d := 4\nvar _c := 3\n"
	)
	_expect(
		"blank line before a call",
		"var _x := 1\nvar y := 2\n\nvar z := randf()\n",
		"var y := 2\nvar _x := 1\n\nvar z := randf()\n"
	)
	_check_runtime()
	var original := "var _x := 1\nvar y := 2\n"
	var enabled = ProjectSettings.get_setting(Formatter.ORGANIZE_MEMBERS_SETTING)
	ProjectSettings.set_setting(Formatter.ORGANIZE_MEMBERS_SETTING, false)
	_expect("disabled", original, original)
	ProjectSettings.set_setting(Formatter.ORGANIZE_MEMBERS_SETTING, enabled)
	if passed:
		print("PASS: dependency-aware member ordering and initialization boundaries.")
	return passed


func _check_runtime() -> void:
	var source := """extends RefCounted

var _base := 10
var _scale := 2
var damage := _base * _scale
var health := 100
var events := []
var _first := record(1)
var second := record(2)


func record(value: int) -> int:
	events.append(value)
	return value
"""
	var formatted := Formatter.new().format_source(source)
	if formatted.find("var health") >= formatted.find("var _base"):
		printerr("FAIL: independent public variable did not move")
		passed = false
	for code in [source, formatted]:
		var script := GDScript.new()
		script.source_code = code
		if script.reload() != OK:
			printerr("FAIL: initialization example did not compile")
			passed = false
			return
		var instance = script.new()
		if instance.damage != 20 or instance.health != 100 or instance.events != [1, 2]:
			printerr("FAIL: initialization values or side effect order changed")
			passed = false


func _check(label: String, lines: Array, order: Array) -> void:
	var expected := []
	for index in order:
		expected.append(lines[index])
	_expect(label, "\n".join(lines) + "\n", "\n".join(expected) + "\n")


func _expect(label: String, source: String, expected: String) -> void:
	var formatter := Formatter.new()
	var actual := formatter.format_source(source)
	if actual != expected or formatter.format_source(actual) != actual:
		printerr("FAIL: ", label, "\nExpected:\n", expected, "Actual:\n", actual)
		passed = false
