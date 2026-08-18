class_name PipeBoard
extends Control

signal moved(moves: int)
signal solved

var w := 0
var h := 0
var tiles: Array[PipeTile] = []
var moves := 0
var locked := false
var used_hint := false
var race_mode := false
var source_pos := Vector2i.ZERO
var sink_pos := Vector2i.ZERO
var par := 0

var _undo: Array[Dictionary] = []
var _gap := 8.0
var _flow_id := 0
var flow_active := false


func clear() -> void:
	for t in tiles:
		t.queue_free()
	tiles.clear()
	_undo.clear()
	moves = 0
	locked = false
	used_hint = false
	flow_active = false
	_flow_id += 1


func _ready() -> void:
	clip_contents = false
	mouse_filter = Control.MOUSE_FILTER_STOP


func load_level(data: Dictionary) -> void:
	clear()
	w = int(data.get("w", 4))
	h = int(data.get("h", 4))
	par = int(data.get("par", 8))
	var src: Array = data.get("source", [0, 0])
	var snk: Array = data.get("sink", [w - 1, h - 1])
	source_pos = Vector2i(int(src[0]), int(src[1]))
	sink_pos = Vector2i(int(snk[0]), int(snk[1]))
	var cells: Array = data.get("cells", [])
	for y in h:
		for x in w:
			var i := y * w + x
			var cell: Dictionary = cells[i] if i < cells.size() else {"k": 5, "r": 0, "sr": 0, "p": 0}
			var tile := PipeTile.new()
			tile.grid_pos = Vector2i(x, y)
			var marked := int(cell.get("p", 0)) == 1
			tile.setup(int(cell.get("k", 0)), int(cell.get("r", 0)), int(cell.get("sr", 0)), Vector2i(x, y) == source_pos, Vector2i(x, y) == sink_pos, marked)
			tile.tapped.connect(_on_tile_tapped)
			tile.rotate_finished.connect(_on_tile_rotated)
			add_child(tile)
			tiles.append(tile)
	_mark_path_from_solution()
	layout_tiles()
	moved.emit(moves)


func layout_tiles() -> void:
	if w <= 0 or h <= 0 or size.x < 8.0:
		return
	_gap = clampf(minf(size.x, size.y) * 0.006, 3.0, 6.0)
	var cell := minf((size.x - _gap * (w - 1)) / w, (size.y - _gap * (h - 1)) / h)
	var total := Vector2(w * cell + (w - 1) * _gap, h * cell + (h - 1) * _gap)
	var origin := (size - total) * 0.5
	for y in h:
		for x in w:
			var t := tile_at(x, y)
			t.position = origin + Vector2(x * (cell + _gap), y * (cell + _gap))
			t.size = Vector2(cell, cell)
			t.pivot_offset = Vector2(cell, cell) * 0.5
			t.queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		layout_tiles()


func tile_at(x: int, y: int) -> PipeTile:
	return tiles[y * w + x]


func _on_tile_tapped(tile: PipeTile) -> void:
	if locked or tile.busy or tile.is_empty() or tile.filled:
		return
	_undo.append({"i": tiles.find(tile), "rot": tile.rot})
	if _undo.size() > 80:
		_undo.pop_front()
	Sfx.play("rotate")
	Haptics.rotate()
	tile.spin()


func _on_tile_rotated(_tile: PipeTile) -> void:
	if locked:
		return
	moves += 1
	moved.emit(moves)
	if race_mode:
		return
	if is_solved():
		locked = true
		solved.emit()


func is_solved() -> bool:
	return sink_pos in flood()


func flood() -> Dictionary:
	var seen := {}
	var stack: Array[Vector2i] = [source_pos]
	seen[source_pos] = true
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		var tile := tile_at(p.x, p.y)
		var mask := tile.ports()
		for d in [PipeTile.DIR_N, PipeTile.DIR_E, PipeTile.DIR_S, PipeTile.DIR_W]:
			if not (mask & d):
				continue
			var n := p + _delta(d)
			if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h:
				continue
			if seen.has(n):
				continue
			var other := tile_at(n.x, n.y)
			if other.ports() & PipeTile.opposite(d):
				seen[n] = true
				stack.append(n)
	return seen


func _delta(d: int) -> Vector2i:
	match d:
		PipeTile.DIR_N:
			return Vector2i(0, -1)
		PipeTile.DIR_E:
			return Vector2i(1, 0)
		PipeTile.DIR_S:
			return Vector2i(0, 1)
		PipeTile.DIR_W:
			return Vector2i(-1, 0)
	return Vector2i.ZERO


func undo() -> void:
	if locked or _undo.is_empty():
		return
	var step: Dictionary = _undo.pop_back()
	var tile := tiles[int(step["i"])]
	if tile.busy or tile.filled:
		if tile.filled:
			return
		_undo.append(step)
		return
	tile.rot = int(step["rot"])
	tile.rotation = 0.0
	tile.queue_redraw()
	moves = maxi(moves - 1, 0)
	moved.emit(moves)
	Sfx.play("tap")
	Haptics.tap()


func reset_level(data: Dictionary) -> void:
	load_level(data)
	Sfx.play("tap")
	Haptics.tap()


func _mark_path_from_solution() -> void:
	var any := false
	for t in tiles:
		if t.on_path:
			any = true
			break
	if any:
		return
	var seen := {}
	var q: Array[Vector2i] = [source_pos]
	seen[source_pos] = true
	while not q.is_empty():
		var p: Vector2i = q.pop_front()
		tile_at(p.x, p.y).on_path = true
		var mask := tile_at(p.x, p.y).solution_ports()
		for d in [PipeTile.DIR_N, PipeTile.DIR_E, PipeTile.DIR_S, PipeTile.DIR_W]:
			if not (mask & d):
				continue
			var n := p + _delta(d)
			if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h or seen.has(n):
				continue
			if tile_at(n.x, n.y).solution_ports() & PipeTile.opposite(d):
				seen[n] = true
				q.append(n)


func _path_from_source() -> Array[PipeTile]:
	var order: Array[PipeTile] = []
	var seen := {}
	var q: Array[Vector2i] = [source_pos]
	seen[source_pos] = true
	while not q.is_empty():
		var p: Vector2i = q.pop_front()
		var tile := tile_at(p.x, p.y)
		if tile.on_path:
			order.append(tile)
		var mask := tile.solution_ports()
		for d in [PipeTile.DIR_N, PipeTile.DIR_E, PipeTile.DIR_S, PipeTile.DIR_W]:
			if not (mask & d):
				continue
			var n := p + _delta(d)
			if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h or seen.has(n):
				continue
			if tile_at(n.x, n.y).solution_ports() & PipeTile.opposite(d):
				seen[n] = true
				q.append(n)
	return order


func apply_hint() -> bool:
	if locked:
		return false
	for t in _path_from_source():
		if t.is_empty() or not t.on_path or t.filled:
			continue
		if t.is_correct():
			continue
		used_hint = true
		t.snap_to_solution()
		Sfx.play("hint")
		Haptics.tap()
		if is_solved():
			locked = true
			solved.emit()
		return true
	return false


func stars_for_moves() -> int:
	if moves <= par:
		return 3
	if moves <= par + 3:
		return 2
	return 1


func play_fill() -> void:
	var order: Array[PipeTile] = []
	var seen := {}
	var q: Array[Vector2i] = [source_pos]
	seen[source_pos] = true
	while not q.is_empty():
		var p: Vector2i = q.pop_front()
		order.append(tile_at(p.x, p.y))
		var tile := tile_at(p.x, p.y)
		var mask := tile.ports()
		for d in [PipeTile.DIR_N, PipeTile.DIR_E, PipeTile.DIR_S, PipeTile.DIR_W]:
			if not (mask & d):
				continue
			var n := p + _delta(d)
			if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h or seen.has(n):
				continue
			var other := tile_at(n.x, n.y)
			if other.ports() & PipeTile.opposite(d):
				seen[n] = true
				q.append(n)
	Sfx.play("fill")
	for i in order.size():
		order[i].set_filled(true)
		await get_tree().create_timer(0.07).timeout


func path_len() -> int:
	var n := 0
	for t in tiles:
		if t.on_path:
			n += 1
	return n


func filled_count() -> int:
	var n := 0
	for t in tiles:
		if t.filled:
			n += 1
	return n


func stop_water() -> void:
	_flow_id += 1
	flow_active = false


func _next_water_from(from: Vector2i) -> Vector2i:
	var tile := tile_at(from.x, from.y)
	var mask := tile.ports()
	var path_hits: Array[Vector2i] = []
	var other_hits: Array[Vector2i] = []
	for d in [PipeTile.DIR_N, PipeTile.DIR_E, PipeTile.DIR_S, PipeTile.DIR_W]:
		if not (mask & d):
			continue
		var n := from + _delta(d)
		if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h:
			continue
		var dest := tile_at(n.x, n.y)
		if dest.filled or dest.is_empty():
			continue
		if dest.ports() & PipeTile.opposite(d):
			if dest.is_sink:
				return n
			if dest.on_path:
				path_hits.append(n)
			else:
				other_hits.append(n)
	if not path_hits.is_empty():
		return path_hits[0]
	if not other_hits.is_empty():
		return other_hits[0]
	return Vector2i(-1, -1)


func _dir_to(a: Vector2i, b: Vector2i) -> int:
	var d := b - a
	if d == Vector2i(0, -1):
		return PipeTile.DIR_N
	if d == Vector2i(1, 0):
		return PipeTile.DIR_E
	if d == Vector2i(0, 1):
		return PipeTile.DIR_S
	if d == Vector2i(-1, 0):
		return PipeTile.DIR_W
	return 0


func run_water(step: float) -> String:
	_flow_id += 1
	var id := _flow_id
	flow_active = true
	var pos := source_pos
	var head := tile_at(pos.x, pos.y)
	head.fill_flow(0, step)
	Sfx.play("fill")
	while true:
		await get_tree().create_timer(step).timeout
		if id != _flow_id or not is_inside_tree():
			return "cancel"
		var nxt := _next_water_from(pos)
		if nxt.x < 0:
			flow_active = false
			return "lose"
		var dest := tile_at(nxt.x, nxt.y)
		var incoming := PipeTile.opposite(_dir_to(pos, nxt))
		dest.fill_flow(incoming, step)
		pos = nxt
		if pos == sink_pos:
			flow_active = false
			locked = true
			return "win"
	return "cancel"
