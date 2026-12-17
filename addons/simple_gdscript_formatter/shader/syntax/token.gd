extends RefCounted

enum Kind {
	WORD,
	NUMBER,
	STRING,
	OPERATOR,
	SYMBOL,
	WHITESPACE,
	NEWLINE,
	LINE_COMMENT,
	BLOCK_COMMENT,
	PREPROCESSOR,
}

var kind: Kind
var text: String
var leading := ""


func _init(token_kind: Kind, token_text: String) -> void:
	kind = token_kind
	text = token_text


func is_atom() -> bool:
	return kind in [Kind.WORD, Kind.NUMBER, Kind.STRING]
