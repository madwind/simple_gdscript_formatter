extends RefCounted
## Optional transformation controlled by simple_gdscript_formatter/organize_members.
## Sort only within regions whose initialization constraints are known.

enum MemberRank {
	BARRIER = -1,
	SIGNAL = 0,
	ENUM = 10,
	CONSTANT = 20,
	STATIC_VARIABLE = 30,
	EXPORTED_VARIABLE = 40,
	VARIABLE = 50,
	ONREADY_VARIABLE = 60,
	STATIC_INITIALIZER = 70,
	STATIC_FUNCTION = 71,
	VIRTUAL_FUNCTION = 72,
	INPUT_CALLBACK = 77,
	FUNCTION = 80,
}

const Parser = preload("../syntax/parser.gd")
const Cst = preload("../syntax/cst.gd")
const Token = preload("../syntax/token.gd")
const DependencyAnalyzer = preload("dependency_analyzer.gd")
const TopologicalSort = preload("topological_sort.gd")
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
	if member.kind == N.CLASS_DECL:
		return MemberRank.BARRIER
	for comment in member.attributes.get("leading_comments", []):
		var text: String = tree.tokens[comment.first_token].text
		if text.begins_with("#region") or text.begins_with("#endregion"):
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
		N.VARIABLE_DECL:
			if tree.is_static(member):
				return MemberRank.STATIC_VARIABLE + private_offset
			for annotation in member.attributes.get("annotations", []):
				if tree.tokens[annotation.first_token].text.begins_with("@export"):
					return MemberRank.EXPORTED_VARIABLE
			if tree.has_annotation(member, "onready"):
				return MemberRank.ONREADY_VARIABLE + private_offset
			return MemberRank.VARIABLE + private_offset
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
	var analyzer := DependencyAnalyzer.new(tree)
	var previous_export = null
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
		var dependencies = {}
		if rank != MemberRank.BARRIER and member.kind == N.VARIABLE_DECL:
			dependencies = analyzer.dependencies(member)
			if dependencies == null:
				rank = MemberRank.BARRIER
			elif rank == MemberRank.EXPORTED_VARIABLE:
				# Preserve Inspector order even when an earlier export is blocked.
				if previous_export != null:
					dependencies[previous_export] = true
				previous_export = member
		if rank == MemberRank.BARRIER:
			result += _flush(run) + content
			run.clear()
		else:
			var declaration := content.rstrip(" \t\r\n")
			run.append(
				{
					"rank": rank,
					"member": member,
					"dependencies": dependencies,
					"text": declaration,
					"gap": content.substr(declaration.length()),
				}
			)
	return result + _flush(run)


func _flush(run: Array) -> String:
	var ordered := TopologicalSort.sort(run)
	var result := ""
	for i in run.size():
		result += ordered[i].text + run[i].gap
		if i + 1 < run.size() and not result.ends_with("\n"):
			result += "\n"
	return result


func _line_start(index: int, limit: int) -> int:
	while index > limit and tree.tokens[index - 1].kind in [Token.Kind.SPACE, Token.Kind.TAB]:
		index -= 1
	return index
