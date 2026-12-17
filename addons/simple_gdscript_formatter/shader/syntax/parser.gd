extends RefCounted

const Cst = preload("cst.gd")
const Branch = Cst.Branch
const N = Cst.Kind
const Lexer = preload("lexer.gd")
const ExpressionParser = preload("expression_parser.gd")
const Token = preload("token.gd")
const K = Token.Kind
const CLOSE := { "(": ")", "[": "]", "{": "}" }
const CONTROL := ["if", "else", "do", "while", "for", "switch"]
const DECLARATIONS := [
	"uniform",
	"varying",
	"global",
	"instance",
	"const",
	"shader_type",
	"render_mode",
	"group_uniforms",
	"lowp",
	"mediump",
	"highp",
	"precision",
]

var tokens: Array[Token] = []
var cursor := 0
var failed := false


func parse_source(source: String) -> Branch:
	tokens.clear()
	cursor = 0
	failed = false
	var whitespace := ""
	var lexer := Lexer.new()
	var scanned := lexer.tokenize(source)
	if lexer.failed:
		return null
	for token in scanned:
		if token.kind in [K.WHITESPACE, K.NEWLINE]:
			whitespace += token.text
			continue
		token.leading = whitespace
		whitespace = ""
		tokens.append(token)
	var root := Branch.new(N.ROOT, _scope(N.ROOT, "", 0))
	if failed:
		return null
	root.trailing = whitespace
	return root


func matches_tokens(source: String) -> bool:
	var index := 0
	for token in Lexer.new().tokenize(source):
		if token.kind in [K.WHITESPACE, K.NEWLINE]:
			continue
		if index >= tokens.size() or token.kind != tokens[index].kind or token.text != tokens[
			index
		].text:
			return false
		index += 1
	return index == tokens.size()


func _scope(kind: int, closing: String, depth: int) -> Array:
	var result := []
	var pending := []
	var statements := kind in [N.ROOT, N.BLOCK]
	var questions := 0
	while cursor < tokens.size():
		var token := tokens[cursor]
		var value := token.text
		if value in [")", "]", "}"]:
			if closing != value:
				failed = true
			break
		cursor += 1
		var node := Cst.leaf(token)
		if value in CLOSE:
			if depth >= 96:
				failed = true
				return []
			var group := N.PARENS if value == "(" else N.INDEX
			if value == "{":
				group = N.INITIALIZER if kind == N.INITIALIZER or (
					not pending.is_empty() and pending.back().spelling() == "="
				) else N.BLOCK
			var inside := _scope(group, CLOSE[value], depth + 1)
			if failed or cursor >= tokens.size():
				failed = true
				return []
			node = Branch.new(group, [node] + inside + [Cst.leaf(tokens[cursor])])
			cursor += 1
			pending.append(node)
			if group == N.BLOCK:
				if cursor < tokens.size() and tokens[cursor].text == ";":
					pending.append(Cst.leaf(tokens[cursor]))
					cursor += 1
				_flush(result, pending, true)
		elif token.kind == K.BLOCK_COMMENT and not pending.is_empty() and (
			pending.back().last.is_atom() or pending.back().kind in [N.PARENS, N.INDEX]
		) and not token.leading.contains("\n") and not token.leading.contains("\r"):
			pending.append(Branch.new(N.ANNOTATED, [pending.pop_back(), node]))
		elif node.kind in [N.COMMENT, N.DIRECTIVE]:
			_flush(result, pending, statements)
			result.append(node)
		elif not statements and value in [",", ";"]:
			_flush(result, pending, false)
			result.append(node)
		else:
			pending.append(node)
			if value == "?":
				questions += 1
			elif value == ":" and questions > 0:
				questions -= 1
			elif value == ":" and pending.front().spelling() in ["case", "default"]:
				var label := [pending.front()]
				if pending.size() > 2:
					label.append(_expression(pending.slice(1, -1)))
				label.append(node)
				result.append(Branch.new(N.CASE_LABEL, label))
				pending.clear()
			elif value == ";":
				_flush(result, pending, true)
	_flush(result, pending, statements)
	return result


func _flush(output: Array, pending: Array, statements: bool) -> void:
	if pending.is_empty():
		return
	var parts := pending.duplicate()
	pending.clear()
	if not statements:
		output.append(_expression(parts))
		return
	var suffix := []
	if parts.back().spelling() == ";":
		suffix.push_front(parts.pop_back())
	var block: bool = not parts.is_empty() and parts.back().kind == N.BLOCK
	if block:
		suffix.push_front(parts.pop_back())
	var children := []
	var kind := N.STATEMENT
	if not parts.is_empty():
		var head: String = parts.front().spelling()
		if head == "struct":
			kind = N.STRUCT
		elif head in CONTROL:
			kind = N.CONTROL
			while not parts.is_empty() and parts.front().spelling() in CONTROL:
				children.append(parts.pop_front())
				if not parts.is_empty() and parts.front().kind == N.PARENS:
					children.append(parts.pop_front())
		elif head == "return":
			kind = N.RETURN
			children.append(parts.pop_front())
		elif block and parts.back().kind == N.PARENS:
			kind = N.FUNCTION
			var parameters: Branch = parts.pop_back()
			parameters.kind = N.PARAMETERS
			for i in range(1, parameters.children.size() - 1):
				var arg: Branch = parameters.children[i]
				if arg.kind == N.SEQUENCE:
					arg.kind = N.PARAMETER
			if not parts.is_empty():
				var name: Branch = parts.pop_back()
				if not parts.is_empty():
					children.append(_expression(parts))
				children.append(Branch.new(N.SIGNATURE, [name, parameters]))
			else:
				children.append(parameters)
			parts.clear()
		elif head in DECLARATIONS or (
			parts.size() > 1 and parts[0].first.kind == K.WORD and parts[1].first.kind == K.WORD
		):
			kind = N.DECLARATION
			for i in parts.size():
				var symbol: String = parts[i].spelling()
				if symbol == "=":
					break
				if symbol == ":":
					var end := i + 1
					while end < parts.size() and parts[end].spelling() != "=":
						end += 1
					if end == i + 1 or i == 0:
						break
					children.append(_expression(parts.slice(0, i)))
					children.append(
						Branch.new(N.HINTS, [parts[i], _expression(parts.slice(i + 1, end))])
					)
					parts = parts.slice(end)
					if not parts.is_empty():
						children.append(parts.pop_front())
					break
		if not parts.is_empty():
			children.append(_expression(parts))
	output.append(Branch.new(kind, children + suffix))


func _expression(parts: Array) -> Branch:
	return ExpressionParser.new().parse(parts)
