extends RefCounted
## Track only known values in this class. A forward read can observe a default
## value, so never "repair" it by moving the declaration ahead of the read.

const Cst = preload("../syntax/cst.gd")
const N = Cst.Kind
const K = preload("../syntax/token.gd").Kind

var tree
var known := {}


func _init(syntax_tree) -> void:
	tree = syntax_tree


## Return null for an ordering boundary, or a set of prerequisite members.
func dependencies(member):
	var name: String = tree.member_name(member)
	if name.is_empty() or member.attributes.has("body"):
		return null
	# Inline accessors have no separate body in the CST.
	for i in range(member.attributes.name_token + 1, member.attributes.header_end):
		var token = tree.tokens[i]
		if token.kind == K.IDENTIFIER and token.text in ["get", "set"]:
			return null
	var result := {}
	var values: Array = member.attributes.get("initializer", [])
	if member.attributes.has("assignment"):
		if values.size() != 1 or not _collect(values[0], result):
			return null
	known[name] = member
	return result


func _collect(node, result: Dictionary) -> bool:
	match node.kind:
		N.LITERAL_EXPR:
			return true
		N.IDENTIFIER_EXPR:
			var name: String = tree.tokens[node.first_token].text
			if not known.has(name):
				return false
			result[known[name]] = true
			return true
		N.PARENTHESIZED_EXPR, N.ARRAY_EXPR, N.DICTIONARY_EXPR:
			for item in node.attributes.get("expressions", []):
				if not _collect(item, result):
					return false
			return true
		N.UNARY_EXPR, N.BINARY_EXPR, N.CONDITIONAL_EXPR, N.PAIR_EXPR:
			for child in node.children:
				if not _collect(child, result):
					return false
			return true
		_:
			# Calls, getters, indexing, node paths, lambdas and unknown syntax.
			return false
