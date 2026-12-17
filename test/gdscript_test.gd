@tool
@static_unload
@icon("res://icon.png")
class_name FormatterSyntaxFixture
extends Node
## Godot 4.7 syntax catalogue. Formatting this file once must leave it unchanged.
## Keywords, literals, operators, declarations, annotations, statements and expressions.

signal changed(value: int)
signal pinged
signal payload_received(payload)

enum State {
	IDLE,
	RUNNING,
	DONE,
}
enum SingleState { ONLY }
enum Flags {
	LEFT = 1 << 0,
	RIGHT = 1 << 1,
}
enum {
	UNNAMED_ZERO,
	UNNAMED_ONE,
}

const DEFAULT_LIMIT := 3
const TYPED_LIMIT: int = 8
const TokenScript = preload("res://addons/simple_gdscript_formatter/gdscript/syntax/token.gd")

static var multiplier: int = 2

@export_category("Syntax")
@export_group("Properties")
@export_subgroup("Values")
## Keep this documentation attached to the exported property.
@export_range(-90.0, 90.0, 0.5, "degrees")
var angle: float = 0.0
@export var title: String = "formatter"
@export var enabled: bool = true
@export_enum("Idle", "Running", "Done")
var exported_state: int = 0
@export_file("*.gd")
var script_path: String
@export_file_path("*.txt")
var save_path: String
@export_dir var resource_directory: String
@export_global_file("*.txt") var external_file: String
@export_global_dir var external_directory: String
@export_multiline var description: String
@export_placeholder("Enter a name") var display_name: String
@export_exp_easing("attenuation") var easing: float = 1.0
@export_color_no_alpha var tint: Color = Color.WHITE
@export_node_path("Node") var target_path: NodePath
@export_flags("Read", "Write", "Execute") var permissions: int = 0
@export_flags_2d_render var render_layers_2d: int = 1
@export_flags_2d_physics var physics_layers_2d: int = 1
@export_flags_2d_navigation var navigation_layers_2d: int = 1
@export_flags_3d_render var render_layers_3d: int = 1
@export_flags_3d_physics var physics_layers_3d: int = 1
@export_flags_3d_navigation var navigation_layers_3d: int = 1
@export_flags_avoidance var avoidance_layers: int = 1
@export_storage var stored_value: int = 0
@export_custom(PROPERTY_HINT_NONE, "", PROPERTY_USAGE_DEFAULT)
var custom_value: int = 0
@export_tool_button("Syntax example") var example_action: Callable = case_empty
@export_group("")
var score: int = 0:
	set(value):
		score = clampi(value, 0, 10)
	get:
		return score

var accessor_reference: int:
	get = _get_accessor, set = _set_accessor

var inline_accessors: int: get = _get_accessor, set = _set_accessor
var getter_only: int:
	get:
		return score
var setter_only: int:
	set(value):
		setter_only = value

var untyped_value
var nullable_object: Object = null
var inferred_value := 42
var explicit_value: Variant = 42
var unicode_名称: String = "Unicode identifier"

# Code-like text and indentation inside literals must be preserved exactly.
var literal_values := [
	"var x=[1,2]; # not a comment: @export $Node %Unique",
	"a \"quote\", a backslash \\, and a tab\t",
	r"\d+\s+# literal \n",
	'single-quoted string',
	r'raw\single',
	r"""raw
	multiline "double" quotes""",
	r'''raw
	multiline 'single' quotes''',
	"\a\b\f\n\r\t\v\"\'\\\u0041\U01F600",
	"explicit string \
continuation",
	&"Player",
	&'Player',
	^"../Player",
	^'../Player',
	"""first line
		# This indentation belongs to the string.
		\"\"\" var fake = { "key": [1, 2] }
	last line""",
	'''first line
	# Keep this literal tab and the "double quotes".
last line''',
]

var _initialization_log: Array[int] = []
var _second: int = _record(2)
var _first: int = _record(1)

@onready var _scene_parent: Node = get_parent()


static func _static_init() -> void:
	multiplier = 2


static func case_static(value: int = DEFAULT_LIMIT) -> int:
	var result := value * multiplier
	result += 1
	return result


static func case_static_variadic(...values: Array) -> int:
	return values.size()


func _init() -> void:
	pass


@warning_ignore("integer_division")
func case_arithmetic(a: int = 10, b: int = 3) -> Array:
	var values = [a + b, a - b, a * b, a / b, a % b, a ** b]
	values.append(-a)
	values.append(+b)
	values.append(-2 ** 2)
	values.append(2 ** 3 ** 2)
	values.append((a + b) / (b + 1))
	return values


func case_bitwise(a: int = 10, b: int = 3) -> Array:
	return [a & b, a | b, a ^ b, ~a, a << 1, a >> 1]


func case_comparisons(value: Variant = 3) -> Array:
	return [
		value == 3,
		value != 0,
		value > 1,
		value < 4,
		value >= 3,
		value <= 3,
		value > 0 and value < 4,
		value < 0 or value == 3,
		not value in [0, 1],
		value not in [4, 5],
		not false,
		value > 0 && value < 4,
		value < 0 || value == 3,
		!false,
		value is int,
		value is not String,
		value as float == 3.0,
		"yes" if value > 0 else "no",
	]


@warning_ignore("integer_division")
func case_assignments() -> int:
	var value: int = 8
	value += 2
	value -= 1
	value *= 2
	value /= 3
	value %= 5
	value **= 2
	value <<= 2
	value >>= 1
	value &= 7
	value ^= 1
	value |= 8
	return value


func case_containers() -> Dictionary:
	var numbers: Array[int] = [1, 2, 3]
	var lookup: Dictionary[String, int] = { "first": 1, "second": 2 }
	var shorthand = { label = "ready", count = 2 }
	var nested = {
		"items": [
			{ "name": "first", "values": [1, 2] },
			{ "name": "second", "values": [] },
		],
		"empty": {},
	}
	var length: int = nested["items"][0]["name"].to_upper().length()
	return {
		"numbers": numbers,
		"lookup": lookup,
		"shorthand": shorthand,
		"nested": nested,
		"length": length,
	}


func case_control_flow() -> Array[int]:
	var results: Array[int] = []
	for item: int in [0, 1, 2, 3, 4]:
		if item == 0:
			continue
		elif item < 3:
			results.append(item)
		else:
			match item:
				3, 4 when item > 2:
					results.append(item * 2)
				_:
					pass

	var remaining := 3
	while remaining > 0:
		remaining -= 1
		if remaining == 1:
			continue
		if remaining == 0:
			break
		results.append(remaining)
	return results


func case_continuation() -> int:
	var total := (
		1
		+ 2
		+ 3
	)
	if total > 0 and total < 10 and total != 4:
		total += 1
	return total


func case_lambdas() -> Array:
	var callbacks = [
		func(value: int) -> int: return value * 2,
		func(value: int) -> int:
			return value - 1,
	]
	var dispatch = { "run": func(value: int) -> int: return value + 3 }
	var nested = [1, 2].map(
		func(value: int):
			return [value].map(
				func(other: int):
					if other > 0:
						return other + 1
					return 0
			)[0]
	)
	return [
		callbacks[0].call(3),
		callbacks[1].call(3),
		dispatch["run"].call(3),
		nested,
	]


func case_node_paths() -> Array:
	var branch := Node.new()
	branch.name = "Branch"
	add_child(branch)
	var leaf := Node.new()
	leaf.name = "UniqueLeaf"
	branch.add_child(leaf)
	leaf.owner = self
	leaf.unique_name_in_owner = true
	var values = [
		$Branch/UniqueLeaf.name,
		$"Branch/UniqueLeaf".name,
		%UniqueLeaf.name,
		10 - %UniqueLeaf.get_child_count(),
		10 % 3,
	]
	branch.free()
	return values


func case_signals() -> Array[int]:
	var observed: Array[int] = []
	var listener := func(value: int) -> void: observed.append(value)
	changed.connect(listener)
	changed.emit(4)
	changed.disconnect(listener)
	return observed


@rpc("any_peer", "call_local", "reliable")
func receive_value(value: int) -> void:
	score = value


func wait_for_change() -> int:
	return await changed


func case_coroutine() -> int:
	return await wait_for_change()


func case_numeric_literals() -> Array:
	return [0, 1_000, 0xFF, 0b1010, 1.0, .5, 1., 1e3, 2.5e-2, PI, TAU, INF, NAN]


func case_variadic(first: int = 1, ...rest: Array) -> int:
	var callback := func named_callback(...values: Array) -> int: return values.size()
	return first + rest.size() + callback.call(1, 2)


func case_dynamic(argument = null):
	return argument


func case_inferred_parameter(argument := 1) -> int:
	const LOCAL_LIMIT: int = 2
	var inferred: = LOCAL_LIMIT
	return argument + inferred


func case_empty() -> void:
	pass


func case_inline_statements() -> int:
	var value := 2; value += 3
	if value > 0: return value
	return 0


func case_explicit_continuation() -> int:
	var value := 1 + \
			# Comments may occur inside explicit continuations.
			2 + \
			3
	return value


func case_match_patterns(value: Variant) -> Variant:
	match value:
		null:
			return null
		true, false:
			return value
		-1, 0, DEFAULT_LIMIT:
			return value
		"ready":
			return "string pattern"
		[]:
			return "empty array"
		[1, var second, ..] when second is int:
			return second
		{}:
			return "empty dictionary"
		{ "kind": "point", "x": var x, .. } when x is float:
			return x
		{ "present" }:
			return "key-only dictionary pattern"
		var bound:
			return bound
	return null


func case_iteration() -> int:
	var total := 0
	for index in 3:
		total += index
	for index: int in range(2):
		total += index
	for key in { "first": 1, "second": 2 }:
		total += key.length()
	return total


func case_assertions(value: int) -> void:
	assert(value >= 0)
	assert(value >= 0, "Value must be nonnegative")
	breakpoint
	return


func case_self_and_types(value: Variant) -> Array:
	var object := value as Node
	var packed := PackedInt32Array([1, 2, 3])
	return [self.score, object, packed, value is Node, value is not Node, value in [1, 2]]


func case_warning_annotation() -> void:
	@warning_ignore("unused_variable")
	var intentionally_unused := 1


func evaluate() -> Dictionary:
	receive_value(20)
	return {
		"declaration_order": _initialization_log.duplicate(),
		"annotations": [angle, title, enabled],
		"property": score,
		"enums": [State.DONE, SingleState.ONLY, Flags.LEFT | Flags.RIGHT],
		"literals": literal_values,
		"arithmetic": case_arithmetic(),
		"bitwise": case_bitwise(),
		"comparisons": case_comparisons(),
		"assignments": case_assignments(),
		"containers": case_containers(),
		"control_flow": case_control_flow(),
		"continuation": case_continuation(),
		"lambdas": case_lambdas(),
		"classes": [ConcreteRecord.new().read(), RecordGroup.new().entry.read()],
		"nodes": case_node_paths(),
		"signals": case_signals(),
		"static": case_static(),
	}


func _get_accessor() -> int:
	return score


func _set_accessor(value: int) -> void:
	score = value


func _record(value: int) -> int:
	_initialization_log.append(value)
	return value


@abstract class AbstractRecord:
	@abstract func read() -> int


class ConcreteRecord extends AbstractRecord:
	var value: int = 7


	func read() -> int:
		return value


class RecordGroup:
	var entry := Entry.new()


	class Entry:
		var value: int = 5


		func read() -> int:
			return value


class ConstructorBase:
	var value: int


	func _init(initial: int = 1) -> void:
		value = initial


	func read() -> int:
		return value


class ConstructorChild extends ConstructorBase:
	func _init() -> void:
		super(2)


	func read() -> int:
		return super.read() + self.value


class QualifiedChild extends RecordGroup.Entry:
	pass


class PreloadedChild extends TokenScript:
	pass


class PathChild extends "res://addons/simple_gdscript_formatter/gdscript/syntax/token.gd":
	pass


@warning_ignore_start("unused_variable")
func case_warning_region() -> void:
	var unused := 0


@warning_ignore_restore("unused_variable")
