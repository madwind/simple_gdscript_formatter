extends RefCounted
## Build layout from shader syntax. All indentation and width decisions belong to Printer.

const Doc = preload("../../common/doc.gd")
const Cst = preload("../syntax/cst.gd")
const Branch = Cst.Branch
const N = Cst.Kind
const K = preload("../syntax/token.gd").Kind


func format_shader(tree: Branch):
	if tree.children.is_empty():
		return Doc.text("")
	return Doc.concat([_series(tree.children, N.ROOT), Doc.line()])


func _layout(node: Branch):
	var parts := node.children
	match node.kind:
		N.DIRECTIVE:
			return Doc.root(Doc.text(node.first.text))
		N.COMMENT, N.TOKEN:
			return Doc.text(node.first.text)
		N.BLOCK, N.INITIALIZER, N.INDEX, N.PARENS, N.PARAMETERS:
			return _delimited(node)
		N.SIGNATURE, N.CALL, N.MEMBER, N.SUBSCRIPT, N.POSTFIX:
			return _joined(parts)
		N.PREFIX:
			# Separate two unary signs so they cannot become ++ or --.
			if parts[0].spelling() in ["+", "-"] and parts[1].first.text.begins_with(
				parts[0].spelling()
			):
				return _series(parts, node.kind)
			return _joined(parts)
		N.HINTS:
			var body: Branch = parts[1]
			var hints = _series(body.children, N.HINTS) if body.kind == N.SEQUENCE else _layout(
				body
			)
			return Doc.group(
				Doc.concat([_layout(parts[0]), Doc.indent(Doc.concat([Doc.soft_line(), hints]))])
			)
		N.BINARY, N.ASSIGNMENT, N.CONDITIONAL:
			return _operation(node)
	return _series(parts, node.kind)


func _joined(parts: Array):
	var docs := []
	for part in parts:
		docs.append(_layout(part))
	return Doc.concat(docs)


func _operation(node: Branch):
	var parts := node.children
	var docs := [_layout(parts[0])]
	for i in range(1, parts.size(), 2):
		docs.append(Doc.text(" " + parts[i].spelling()))
		var right: Branch = parts[i + 1]
		if right.kind == N.INITIALIZER:
			docs.append(Doc.text(" "))
			docs.append(_layout(right))
		else:
			docs.append(Doc.indent(Doc.concat([Doc.soft_line(), _layout(right)])))
	return Doc.group(Doc.concat(docs))


func _delimited(node: Branch):
	var parts := node.children
	var open = _layout(parts.front())
	var close = _layout(parts.back())
	var block := node.kind in [N.BLOCK, N.INITIALIZER]
	if parts.size() == 2:
		return Doc.concat([open, Doc.line(), close]) if block else Doc.concat([open, close])
	var edge = Doc.line() if block else Doc.soft_line("")
	var body = _series(parts.slice(1, -1), node.kind)
	var layout = Doc.concat([open, Doc.indent(Doc.concat([edge, body])), edge, close])
	if block:
		return layout
	var last: Branch = parts[-2]
	return Doc.group(layout, last.last.kind in [K.LINE_COMMENT, K.PREPROCESSOR])


func _series(parts: Array, context: int):
	var docs := []
	var previous: Branch
	var in_case := false
	var continuation := false
	for item: Branch in parts:
		if previous != null:
			docs.append(_separator(previous, item, context))
		if item.kind == N.CASE_LABEL:
			in_case = false
		if context == N.SEQUENCE and previous != null and previous.spelling() == ",":
			continuation = true
		var child = _layout(item)
		docs.append(Doc.indent(child) if in_case or continuation else child)
		if item.kind == N.CASE_LABEL:
			in_case = true
		previous = item
	var layout = Doc.concat(docs)
	return Doc.group(layout) if context == N.SEQUENCE else layout


func _separator(left: Branch, right: Branch, context: int):
	var a := left.last.text
	var b := right.first.text
	var breaks := right.first.leading.replace("\r\n", "\n").replace("\r", "\n").count("\n")
	var hard := left.kind == N.DIRECTIVE or right.kind == N.DIRECTIVE or left.last.kind == K.LINE_COMMENT
	if right.kind == N.COMMENT and breaks == 0 and not hard:
		return Doc.text(" ")
	if breaks > 0 and (left.kind == N.COMMENT or right.kind == N.COMMENT):
		hard = true
	if context in [N.ROOT, N.BLOCK]:
		var continuation := a == "}" and (b == "else" or (left.first.text == "do" and b == "while"))
		if not continuation and (a in [";", "}"] or left.kind == N.CASE_LABEL):
			hard = true
	if context == N.INITIALIZER and a == ",":
		hard = true
	if hard:
		return Doc.concat([Doc.line(), Doc.line()]) if breaks > 1 else Doc.line()
	if b in [",", ";", "."] or (context == N.CASE_LABEL and b == ":"):
		return Doc.text("")
	if context in [N.SEQUENCE, N.HINTS] and a == ",":
		return Doc.soft_line()
	if a in [",", ";"] and context in [N.PARENS, N.PARAMETERS, N.INDEX]:
		return Doc.soft_line()
	return Doc.text(" ")
