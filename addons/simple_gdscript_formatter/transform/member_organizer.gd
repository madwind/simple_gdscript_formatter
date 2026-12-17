extends RefCounted
## Optional transformation controlled by simple_gdscript_formatter/organize_members.
## Initializers and annotation-region boundaries retain their source order.

enum MemberRank {
	BARRIER = -1,
	SIGNAL = 0,
	ENUM = 10,
	CONSTANT = 20,
	STATIC_INITIALIZER = 70,
	STATIC_FUNCTION = 71,
	VIRTUAL_FUNCTION = 72,
	INPUT_CALLBACK = 77,
	FUNCTION = 80,
}

const Parser = preload("../syntax/parser.gd")
const Cst = preload("../syntax/cst.gd")
const Token = preload("../syntax/token.gd")
const N = Cst.Kind
const PRIVATE_MEMBER_OFFSET := 1
const VIRTUAL_FUNCTIONS := ["_init", "_enter_tree", "_ready", "_process", "_physics_process"]

var tree


func organize(source: String) -> String:
	var syntax_tree = Parser.new().parse_source(source)
	return source if syntax_tree == null else organize_tree(syntax_tree)


func organize_tree(syntax_tree) -> String:
	tree = syntax_tree
	return _scope_text(tree.root, 0, tree.tokens.size())


func category(member) -> int:
	# Variables (including static and onready variables) must never move across
	# one another. Inner classes can also have static initialization side effects.
	if member.kind in [N.VARIABLE_DECL, N.CLASS_DECL]:
		return MemberRank.BARRIER
	# These annotations affect subsequent declarations, not just their attached
	# member. Keep the boundary fixed so members cannot cross into another region.
	for annotation in member.attributes.get("annotations", []):
		if tree.tokens[annotation.first_token].text in [
			"@tool",
			"@icon",
			"@static_unload",
			"@abstract",
			"@export_group",
			"@export_subgroup",
			"@export_category",
			"@warning_ignore_start",
			"@warning_ignore_restore",
		]:
			return MemberRank.BARRIER
	var private_offset := PRIVATE_MEMBER_OFFSET if tree.is_private(member) else 0
	match member.kind:
		N.SIGNAL_DECL:
			return MemberRank.SIGNAL
		N.ENUM_DECL:
			return MemberRank.ENUM
		N.CONSTANT_DECL:
			return MemberRank.CONSTANT + private_offset
		N.FUNCTION_DECL:
			var name: String = tree.member_name(member)
			if name == "_static_init":
				return MemberRank.STATIC_INITIALIZER
			if tree.is_static(member):
				return MemberRank.STATIC_FUNCTION
			var virtual_index := VIRTUAL_FUNCTIONS.find(name)
			if virtual_index >= 0:
				return MemberRank.VIRTUAL_FUNCTION + virtual_index
			if name.begins_with("_input") or name.begins_with("_unhandled"):
				return MemberRank.INPUT_CALLBACK
			return MemberRank.FUNCTION + private_offset
	# Headers, unknown syntax, and standalone comments are ordering barriers.
	return MemberRank.BARRIER


func _scope_text(scope, first: int, last: int) -> String:
	if scope.children.is_empty():
		return tree.text(first, last)
	var result: String = tree.text(first, _line_start(scope.children[0].first_token, first))
	var run: Array = []
	for i in scope.children.size():
		var member = scope.children[i]
		var start := _line_start(member.first_token, first)
		var end: int = _line_start(
			scope.children[i + 1].first_token,
			first
		) if i + 1 < scope.children.size() else last
		var content: String = tree.text(start, end)
		if member.kind == N.CLASS_DECL and member.attributes.has("body"):
			var body = member.attributes.body
			content = tree.text(start, body.first_token) + _scope_text(
				body,
				body.first_token,
				body.last_token
			) + tree.text(body.last_token, end)
		var rank := category(member)
		if rank == MemberRank.BARRIER:
			result += _flush(run) + content
			run.clear()
		else:
			run.append({ "rank": rank, "order": i, "text": content })
	return result + _flush(run)


func _flush(run: Array) -> String:
	run.sort_custom(func(a, b): return a.rank < b.rank if a.rank != b.rank else a.order < b.order)
	var result := ""
	for i in run.size():
		result += run[i].text
		if i + 1 < run.size() and not result.ends_with("\n"):
			result += "\n"
	return result


func _line_start(index: int, limit: int) -> int:
	while index > limit and tree.tokens[index - 1].kind in [Token.Kind.SPACE, Token.Kind.TAB]:
		index -= 1
	return index
