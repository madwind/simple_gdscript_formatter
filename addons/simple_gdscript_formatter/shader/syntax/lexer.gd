extends RefCounted

const Token = preload("token.gd")
const OPERATORS: Array[String] = [
	"<<=",
	">>=",
	"++",
	"--",
	"+=",
	"-=",
	"*=",
	"/=",
	"%=",
	"&=",
	"|=",
	"^=",
	"==",
	"!=",
	"<=",
	">=",
	"&&",
	"||",
	"<<",
	">>",
	"->",
	"=",
	"+",
	"-",
	"*",
	"/",
	"%",
	"<",
	">",
	"&",
	"|",
	"^",
	"!",
	"~",
]

var failed := false


func tokenize(code: String) -> Array[Token]:
	failed = false
	var result: Array[Token] = []
	var index := 0
	var line_start := true
	while index < code.length():
		var character := code[index]
		if character in [" ", "\t"]:
			var begin := index
			while index + 1 < code.length() and code[index + 1] in [" ", "\t"]:
				index += 1
			result.append(Token.new(Token.Kind.WHITESPACE, code.substr(begin, index - begin + 1)))
			index += 1
			continue
		if character == "\r" or character == "\n":
			var start := index
			if character == "\r" and index + 1 < code.length() and code[index + 1] == "\n":
				index += 2
			else:
				index += 1
			result.append(Token.new(Token.Kind.NEWLINE, code.substr(start, index - start)))
			line_start = true
			continue
		if line_start and character == "#":
			var directive_start := index
			while index < code.length():
				if code[index] in ["\r", "\n"]:
					if index == directive_start or code[index - 1] != "\\":
						break
					if code[index] == "\r" and index + 1 < code.length() and code[
						index + 1
					] == "\n":
						index += 1
				index += 1
			result.append(
				Token.new(
					Token.Kind.PREPROCESSOR,
					code.substr(directive_start, index - directive_start)
				)
			)
			line_start = false
			continue
		if character == "/" and index + 1 < code.length() and code[index + 1] == "/":
			var comment_start := index
			index += 2
			while index < code.length() and code[index] not in ["\r", "\n"]:
				index += 1
			result.append(
				Token.new(
					Token.Kind.LINE_COMMENT,
					code.substr(comment_start, index - comment_start)
				)
			)
			line_start = false
			continue
		if character == "/" and index + 1 < code.length() and code[index + 1] == "*":
			var block_start := index
			index += 2
			while index < code.length() and code.substr(index, 2) != "*/":
				index += 1
			if index < code.length():
				index += 2
			else:
				failed = true
			result.append(
				Token.new(Token.Kind.BLOCK_COMMENT, code.substr(block_start, index - block_start))
			)
			line_start = false
			continue
		if character in ["\"", "'"]:
			var string_start := index
			var delimiter := character
			var closed := false
			if code.substr(index, 3) == character.repeat(3):
				delimiter = character.repeat(3)
				index += 3
			else:
				index += 1
			while index < code.length():
				if code[index] == "\\":
					index += mini(2, code.length() - index)
				elif code.substr(index, delimiter.length()) == delimiter:
					index += delimiter.length()
					closed = true
					break
				else:
					index += 1
			if not closed:
				failed = true
			result.append(
				Token.new(Token.Kind.STRING, code.substr(string_start, index - string_start))
			)
			line_start = false
			continue
		if _is_identifier_start(character):
			var word_start := index
			index += 1
			while index < code.length() and _is_identifier_part(code[index]):
				index += 1
			result.append(Token.new(Token.Kind.WORD, code.substr(word_start, index - word_start)))
			line_start = false
			continue
		if _is_digit(character) or (
			character == "." and index + 1 < code.length() and _is_digit(code[index + 1])
		):
			var number_start := index
			index = _scan_number(code, index)
			result.append(
				Token.new(Token.Kind.NUMBER, code.substr(number_start, index - number_start))
			)
			line_start = false
			continue
		var operator := ""
		for candidate: String in OPERATORS:
			if code.substr(index, candidate.length()) == candidate:
				operator = candidate
				break
		if not operator.is_empty():
			result.append(Token.new(Token.Kind.OPERATOR, operator))
			index += operator.length()
		else:
			result.append(Token.new(Token.Kind.SYMBOL, character))
			index += 1
		line_start = false
	return result


func _scan_number(code: String, start: int) -> int:
	var index := start
	if code[index] == "0" and index + 1 < code.length() and code[index + 1].to_lower() in [
		"x",
		"b"
	]:
		index += 2
		while index < code.length() and (
			code[index].is_valid_int() or code[index].to_lower() in [
				"a",
				"b",
				"c",
				"d",
				"e",
				"f",
				"_"
			]
		):
			index += 1
		if index < code.length() and code[index].to_lower() == "u":
			index += 1
		return index
	while index < code.length() and (_is_digit(code[index]) or code[index] == "_"):
		index += 1
	if index < code.length() and code[index] == "." and not (
		index + 1 < code.length() and code[index + 1] == "."
	):
		index += 1
		while index < code.length() and (_is_digit(code[index]) or code[index] == "_"):
			index += 1
	if index < code.length() and code[index].to_lower() == "e":
		index += 1
		if index < code.length() and code[index] in ["+", "-"]:
			index += 1
		while index < code.length() and (_is_digit(code[index]) or code[index] == "_"):
			index += 1
	# GLSL numeric suffixes belong to the literal, not a following identifier.
	if index < code.length() and code[index].to_lower() in ["f", "u"]:
		index += 1
	return index


func _is_digit(character: String) -> bool:
	return not character.is_empty() and character >= "0" and character <= "9"


func _is_identifier_start(character: String) -> bool:
	return not character.is_empty() and (
		character == "_" or (character >= "a" and character <= "z") or (
			character >= "A" and character <= "Z"
		)
	)


func _is_identifier_part(character: String) -> bool:
	return _is_identifier_start(character) or _is_digit(character)
