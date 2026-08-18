class_name DailyGen
extends RefCounted

const N := 1
const E := 2
const S := 4
const W := 8
const OPP := {N: S, S: N, E: W, W: E}
const BASE := [N | S, N | E, N | E | S, N | E | S | W, E, 0]


static func today_key() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d.year), int(d.month), int(d.day)]


static func yesterday_key() -> String:
	var unix := int(Time.get_unix_time_from_system()) - 86400
	var d := Time.get_datetime_dict_from_unix_time(unix)
	return "%04d-%02d-%02d" % [int(d.year), int(d.month), int(d.day)]


static func today_seed() -> int:
	var d := Time.get_date_dict_from_system()
	return int(d.year) * 10000 + int(d.month) * 100 + int(d.day)


static func today_level() -> Dictionary:
	var seed := today_seed()
	var size := 4 + absi(seed) % 5
	if size > 8:
		size = 8
	for attempt in 40:
		var lv := _make(size, seed + attempt * 97)
		if not lv.is_empty():
			lv["id"] = 0
			lv["daily"] = today_key()
			return lv
	return Levels.get_level(absi(seed) % maxi(Levels.count(), 1))


static func _rot(mask: int, turns: int) -> int:
	var m := mask
	for i in turns % 4:
		var nm := 0
		if m & N:
			nm |= E
		if m & E:
			nm |= S
		if m & S:
			nm |= W
		if m & W:
			nm |= N
		m = nm
	return m


static func _kind_rot(mask: int) -> Vector2i:
	var bits := 0
	if mask & N:
		bits += 1
	if mask & E:
		bits += 1
	if mask & S:
		bits += 1
	if mask & W:
		bits += 1
	if bits == 0:
		return Vector2i(5, 0)
	var base := 4
	if bits == 2 and (mask == (N | S) or mask == (E | W)):
		base = 0
	elif bits == 2:
		base = 1
	elif bits == 3:
		base = 2
	elif bits == 4:
		return Vector2i(3, 0)
	for r in 4:
		if _rot(BASE[base], r) == mask:
			return Vector2i(base, r)
	return Vector2i(5, 0)


static func _delta(d: int) -> Vector2i:
	match d:
		N:
			return Vector2i(0, -1)
		E:
			return Vector2i(1, 0)
		S:
			return Vector2i(0, 1)
		W:
			return Vector2i(-1, 0)
	return Vector2i.ZERO


static func _make(n: int, seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var path := _walk(n, n, rng, maxi(n + 1, 5), n * n - 2, maxi(3, n - 1))
	if path.size() < 4:
		return {}
	var src: Vector2i = path[0]
	var sink: Vector2i = path[path.size() - 1]
	if absi(src.x - sink.x) + absi(src.y - sink.y) < 2:
		return {}
	var on := {}
	for i in path.size():
		on[path[i]] = true
	var masks := {}
	for i in path.size():
		var m := 0
		if i > 0:
			m |= _dir_to(path[i], path[i - 1])
		if i + 1 < path.size():
			m |= _dir_to(path[i], path[i + 1])
		masks[path[i]] = m
	var fake := _fake(n, n, path, on, rng)
	for k in fake.keys():
		if not masks.has(k):
			masks[k] = fake[k]
	var cells: Array = []
	for y in n:
		for x in n:
			var p := Vector2i(x, y)
			var mask := int(masks.get(p, 0))
			if mask == 0:
				var forbid := 0
				for d in [N, E, S, W]:
					var nb := p + _delta(d)
					if on.has(nb) or nb == sink:
						forbid |= d
				var opts: Array[int] = []
				for d in [N, E, S, W]:
					if not (forbid & d):
						opts.append(d)
				if opts.is_empty():
					opts.append(N)
				mask = opts[rng.randi() % opts.size()]
			var kr := _kind_rot(mask)
			var sr := kr.y
			var r := sr
			if on.has(p):
				var extra := 1 + rng.randi() % 3
				if kr.x == 0 and extra == 2:
					extra = 1
				r = (sr + extra) % 4
			else:
				r = (sr + 1 + rng.randi() % 3) % 4
			cells.append({"k": kr.x, "r": r, "sr": sr, "p": 1 if on.has(p) else 0})
	var level := {
		"w": n,
		"h": n,
		"source": [src.x, src.y],
		"sink": [sink.x, sink.y],
		"cells": cells,
		"par": _par(cells, n, path),
	}
	if not _reaches(level, true):
		return {}
	if _reaches(level, false):
		return {}
	return level


static func _dir_to(a: Vector2i, b: Vector2i) -> int:
	var d := b - a
	if d == Vector2i(1, 0):
		return E
	if d == Vector2i(-1, 0):
		return W
	if d == Vector2i(0, 1):
		return S
	if d == Vector2i(0, -1):
		return N
	return 0


static func _walk(w: int, h: int, rng: RandomNumberGenerator, min_len: int, max_len: int, min_sep: int) -> Array[Vector2i]:
	var starts: Array[Vector2i] = []
	for x in w:
		starts.append(Vector2i(x, 0))
		if h > 1:
			starts.append(Vector2i(x, h - 1))
	for y in range(1, h - 1):
		starts.append(Vector2i(0, y))
		if w > 1:
			starts.append(Vector2i(w - 1, y))
	var best: Array[Vector2i] = []
	for _try in mini(starts.size(), 6):
		var s: Vector2i = starts[rng.randi() % starts.size()]
		var path: Array[Vector2i] = [s]
		var used := {}
		used[s] = true
		var guard := 0
		while path.size() < max_len and guard < 400:
			guard += 1
			var p: Vector2i = path[path.size() - 1]
			var opts: Array[Vector2i] = []
			for d in [N, E, S, W]:
				var n := p + _delta(d)
				if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h or used.has(n):
					continue
				opts.append(n)
			if opts.is_empty():
				if path.size() > 1:
					used.erase(path.pop_back())
					continue
				break
			var pick: Vector2i = opts[rng.randi() % opts.size()]
			if rng.randf() < 0.55:
				var sinkish := Vector2i(w - 1 - s.x, h - 1 - s.y)
				opts.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
					return a.distance_to(sinkish) < b.distance_to(sinkish)
				)
				pick = opts[0]
			path.append(pick)
			used[pick] = true
		var sep := absi(path[0].x - path[path.size() - 1].x) + absi(path[0].y - path[path.size() - 1].y)
		if path.size() >= min_len and sep >= min_sep and path.size() > best.size():
			best = path.duplicate()
	return best


static func _fake(w: int, h: int, path: Array[Vector2i], on: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var sink: Vector2i = path[path.size() - 1]
	var start := Vector2i(-1, -1)
	for i in mini(path.size(), 4):
		var p: Vector2i = path[i]
		for d in [N, E, S, W]:
			var n := p + _delta(d)
			if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h or on.has(n):
				continue
			if absi(n.x - sink.x) + absi(n.y - sink.y) <= 1:
				continue
			start = n
			break
		if start.x >= 0:
			break
	if start.x < 0:
		return {}
	var walk: Array[Vector2i] = [start]
	var used := {start: true}
	var want := maxi(4, int(path.size() * 0.6))
	while walk.size() < want:
		var p: Vector2i = walk[walk.size() - 1]
		var opts: Array[Vector2i] = []
		for d in [N, E, S, W]:
			var n := p + _delta(d)
			if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h or on.has(n) or used.has(n):
				continue
			if n == sink or absi(n.x - sink.x) + absi(n.y - sink.y) <= 1:
				continue
			opts.append(n)
		if opts.is_empty():
			break
		opts.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return a.distance_to(sink) < b.distance_to(sink)
		)
		var pick: Vector2i = opts[0] if rng.randf() < 0.7 or opts.size() == 1 else opts[mini(1, opts.size() - 1)]
		walk.append(pick)
		used[pick] = true
	var masks := {}
	for i in walk.size():
		var m := 0
		if i > 0:
			m |= _dir_to(walk[i], walk[i - 1])
		if i + 1 < walk.size():
			m |= _dir_to(walk[i], walk[i + 1])
		masks[walk[i]] = m
	return masks


static func _par(cells: Array, w: int, path: Array[Vector2i]) -> int:
	var total := 0
	for p in path:
		var c: Dictionary = cells[p.y * w + p.x]
		var d := (int(c["r"]) - int(c["sr"])) % 4
		total += mini(d, 4 - d)
	return maxi(total, 1)


static func _reaches(level: Dictionary, use_sol: bool) -> bool:
	var w := int(level["w"])
	var h := int(level["h"])
	var cells: Array = level["cells"]
	var src := Vector2i(int(level["source"][0]), int(level["source"][1]))
	var sink := Vector2i(int(level["sink"][0]), int(level["sink"][1]))
	var seen := {src: true}
	var stack: Array[Vector2i] = [src]
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		if p == sink:
			return true
		var c: Dictionary = cells[p.y * w + p.x]
		var r := int(c["sr"] if use_sol else c["r"])
		var mask := _rot(BASE[int(c["k"])], r)
		for d in [N, E, S, W]:
			if not (mask & d):
				continue
			var n := p + _delta(d)
			if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h or seen.has(n):
				continue
			var o: Dictionary = cells[n.y * w + n.x]
			var om := _rot(BASE[int(o["k"])], int(o["sr"] if use_sol else o["r"]))
			if om & int(OPP[d]):
				seen[n] = true
				stack.append(n)
	return false
