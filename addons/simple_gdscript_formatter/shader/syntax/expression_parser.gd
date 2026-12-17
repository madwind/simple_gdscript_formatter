extends RefCounted
## Parse expressions over balanced groups. Leave unknown macro syntax in source order.

const Cst = preload("cst.gd")
const Branch = Cst.Branch
const N = Cst.Kind
const PRECEDENCE := {
	"=": 1,
	"+=": 1,
	"-=": 1,
	"*=": 1,
	"/=": 1,
	"%=": 1,
	"&=": 1,
	"|=": 1,
	"^=": 1,
	"<<=": 1,
	">>=": 1,
	"?": 2,
	"||": 3,
	"&&": 4,
	"|": 5,
	"^": 6,
	"&": 7,
	"==": 8,
	"!=": 8,
	"<": 9,
	">": 9,
	"<=": 9,
	">=": 9,
	"<<": 10,
	">>": 10,
	"+": 11,
	"-": 11,
	"*": 12,
	"/": 12,
	"%": 12,
}
const PREFIX := ["!", "~", "+", "-", "++", "--"]

var items: Array
var cursor := 0
var failed := false


func parse(parts: Array) -> Branch:
	items = parts
	cursor = 0
	failed = false
	var sequence := []
	while cursor < items.size() and not failed:
		if _peek() == ",":
			sequence.append(_take())
		else:
			sequence.append(_expression(1, 0))
	if failed or sequence.is_empty():
		return Branch.new(N.SEQUENCE, parts)
	return sequence[0] if sequence.size() == 1 else Branch.new(N.SEQUENCE, sequence)


func _peek() -> String:
	return items[cursor].spelling() if cursor < items.size() else ""


func _take() -> Branch:
	var item: Branch = items[cursor]
	cursor += 1
	return item


func _expression(minimum: int, depth: int) -> Branch:
	if cursor >= items.size() or depth > 96:
		failed = true
		return null
	var left := _take()
	if left.spelling() in PREFIX:
		var operand := _expression(13, depth + 1)
		if failed:
			return null
		left = Branch.new(N.PREFIX, [left, operand])
	var chain := 0
	while cursor < items.size():
		chain += 1
		if chain > 128:
			failed = true
			return null
		var next: Branch = items[cursor]
		var op := _peek()
		if next.kind in [N.PARENS, N.INDEX]:
			var kind := N.CALL if next.kind == N.PARENS else N.SUBSCRIPT
			left = Branch.new(kind, [left, _take()])
		elif op == "." and cursor + 1 < items.size():
			left = Branch.new(N.MEMBER, [left, _take(), _take()])
		elif op in ["++", "--"]:
			left = Branch.new(N.POSTFIX, [left, _take()])
		else:
			var power: int = PRECEDENCE.get(op, 0)
			if power < minimum:
				break
			var operator := _take()
			if op == "?":
				var yes := _expression(1, depth + 1)
				if failed or _peek() != ":":
					failed = true
					return null
				var colon := _take()
				var no := _expression(2, depth + 1)
				if failed:
					return null
				left = Branch.new(N.CONDITIONAL, [left, operator, yes, colon, no])
			else:
				var right := _expression(power if power == 1 else power + 1, depth + 1)
				if failed:
					return null
				left = Branch.new(N.ASSIGNMENT if power == 1 else N.BINARY, [left, operator, right])
	return left
