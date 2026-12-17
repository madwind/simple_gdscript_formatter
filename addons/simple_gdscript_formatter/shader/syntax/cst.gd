extends RefCounted
## Leaves own their preceding whitespace. The root owns trailing whitespace.
## Delimiters and separators are ordinary leaves, including in argument lists.

enum Kind {
	ROOT,
	TOKEN,
	COMMENT,
	DIRECTIVE,
	BLOCK,
	INITIALIZER,
	PARENS,
	INDEX,
	STRUCT,
	FUNCTION,
	SIGNATURE,
	PARAMETERS,
	PARAMETER,
	HINTS,
	ANNOTATED,
	DECLARATION,
	CONTROL,
	CASE_LABEL,
	STATEMENT,
	RETURN,
	SEQUENCE,
	CALL,
	SUBSCRIPT,
	MEMBER,
	PREFIX,
	POSTFIX,
	BINARY,
	ASSIGNMENT,
	CONDITIONAL,
}

const Token = preload("token.gd")


class Branch:
	var kind: Kind
	var children: Array
	var first: Token
	var last: Token
	var trailing := ""


	func _init(type: Kind, parts: Array, leaf: Token = null) -> void:
		kind = type
		children = parts
		first = leaf if parts.is_empty() else parts.front().first
		last = leaf if parts.is_empty() else parts.back().last


	func source() -> String:
		if children.is_empty() and first != null:
			return first.leading + first.text
		var pieces := PackedStringArray()
		for child in children:
			pieces.append(child.source())
		return "".join(pieces) + trailing


	func spelling() -> String:
		return first.text if children.is_empty() and first != null else ""


static func leaf(token: Token) -> Branch:
	match token.kind:
		Token.Kind.PREPROCESSOR:
			return Branch.new(Kind.DIRECTIVE, [], token)
		Token.Kind.LINE_COMMENT, Token.Kind.BLOCK_COMMENT:
			return Branch.new(Kind.COMMENT, [], token)
	return Branch.new(Kind.TOKEN, [], token)
