extends RefCounted
## Kahn's algorithm. Only ready members compete by style rank and source order.


static func sort(run: Array) -> Array:
	if run.size() < 2:
		return run
	var indices := {}
	var incoming := PackedInt32Array()
	var outgoing := []
	for i in run.size():
		indices[run[i].member] = i
		incoming.append(0)
		outgoing.append([])
	var ready := []
	# Use reverse order so the highest priority entry can be popped in O(1).
	var later := func(a, b):
		return run[a].rank > run[b].rank if run[a].rank != run[b].rank else a > b
	for i in run.size():
		for dependency in run[i].dependencies:
			# A prerequisite in a preceding run cannot cross its boundary.
			if indices.has(dependency):
				outgoing[indices[dependency]].append(i)
				incoming[i] += 1
		if incoming[i] == 0:
			ready.append(i)
	ready.sort_custom(later)
	var ordered := []
	while not ready.is_empty():
		var index: int = ready.pop_back()
		ordered.append(run[index])
		for target in outgoing[index]:
			incoming[target] -= 1
			if incoming[target] == 0:
				ready.insert(ready.bsearch_custom(target, later), target)
	return ordered if ordered.size() == run.size() else run
