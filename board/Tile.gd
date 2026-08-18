class_name PipeTile
extends Control

signal tapped(tile: PipeTile)
signal rotate_finished(tile: PipeTile)

const DIR_N := 1
const DIR_E := 2
const DIR_S := 4
const DIR_W := 8

const KIND_STRAIGHT := 0
const KIND_ELBOW := 1
const KIND_TEE := 2
const KIND_CROSS := 3
const KIND_CAP := 4
const KIND_EMPTY := 5

const BASE_MASK := [DIR_N | DIR_S, DIR_N | DIR_E, DIR_N | DIR_E | DIR_S, DIR_N | DIR_E | DIR_S | DIR_W, DIR_E, 0]

var grid_pos := Vector2i.ZERO
var kind := KIND_STRAIGHT
var rot := 0
var solution_rot := 0
var is_source := false
var is_sink := false
var on_path := false
var filled := false
var fill_t := 0.0
var fill_from := 0
var busy := false
var _fill_tween: Tween

var _pulse := 0.0
var _splash := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	pivot_offset = size * 0.5


func _process(delta: float) -> void:
	if is_source or filled or _splash > 0.0:
		_pulse += delta
		if _splash > 0.0:
			_splash = maxf(_splash - delta * 2.4, 0.0)
		queue_redraw()


func ports() -> int:
	if kind < 0 or kind >= BASE_MASK.size():
		return 0
	return rotate_mask(BASE_MASK[kind], rot)


static func rotate_mask(mask: int, turns: int) -> int:
	var m := mask
	for i in turns % 4:
		var nm := 0
		if m & DIR_N:
			nm |= DIR_E
		if m & DIR_E:
			nm |= DIR_S
		if m & DIR_S:
			nm |= DIR_W
		if m & DIR_W:
			nm |= DIR_N
		m = nm
	return m


static func opposite(dir: int) -> int:
	match dir:
		DIR_N:
			return DIR_S
		DIR_S:
			return DIR_N
		DIR_E:
			return DIR_W
		DIR_W:
			return DIR_E
	return 0


func setup(p_kind: int, p_rot: int, p_sol: int, p_source: bool, p_sink: bool, p_on_path: bool = false) -> void:
	kind = p_kind
	rot = p_rot
	solution_rot = p_sol
	is_source = p_source
	is_sink = p_sink
	on_path = p_on_path or p_source or p_sink
	filled = false
	fill_t = 0.0
	fill_from = 0
	_splash = 0.0
	if _fill_tween:
		_fill_tween.kill()
	rotation = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE if kind == KIND_EMPTY else Control.MOUSE_FILTER_STOP
	queue_redraw()


func is_empty() -> bool:
	return kind == KIND_EMPTY


func solution_ports() -> int:
	if kind < 0 or kind >= BASE_MASK.size():
		return 0
	return rotate_mask(BASE_MASK[kind], solution_rot)


func is_correct() -> bool:
	return kind == KIND_EMPTY or ports() == solution_ports()


func _gui_input(event: InputEvent) -> void:
	if busy:
		return
	# Touch is already emulated as a left click on Android.
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			tapped.emit(self)
			accept_event()


func spin() -> void:
	if busy or kind == KIND_EMPTY or filled:
		return
	busy = true
	pivot_offset = size * 0.5
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2(0.92, 0.92), 0.06)
	tw.parallel().tween_property(self, "rotation", rotation + PI * 0.5, 0.16)
	tw.tween_property(self, "scale", Vector2.ONE, 0.08)
	tw.tween_callback(_commit_spin)


func _commit_spin() -> void:
	rotation = 0.0
	rot = (rot + 1) % 4
	busy = false
	queue_redraw()
	rotate_finished.emit(self)


func snap_to_solution() -> void:
	rot = solution_rot
	rotation = 0.0
	queue_redraw()
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.08, 1.08), 0.08)
	tw.tween_property(self, "scale", Vector2.ONE, 0.12)


func set_filled(on: bool, animate: bool = true) -> void:
	filled = on
	fill_from = 0
	if _fill_tween:
		_fill_tween.kill()
	if not animate:
		fill_t = 1.0 if on else 0.0
		queue_redraw()
		return
	if on:
		_splash = 1.0
	_fill_tween = create_tween()
	_fill_tween.tween_property(self, "fill_t", 1.0 if on else 0.0, 0.18)
	_fill_tween.tween_callback(queue_redraw)


func fill_flow(from_dir: int, duration: float) -> void:
	filled = true
	fill_from = from_dir
	fill_t = 0.0
	_splash = 1.0
	if _fill_tween:
		_fill_tween.kill()
	_fill_tween = create_tween()
	_fill_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fill_tween.tween_property(self, "fill_t", 1.0, maxf(duration, 0.12))


func _draw() -> void:
	var s := size
	if s.x < 4.0 or s.y < 4.0:
		return
	var pad := s.x * 0.05
	var well := Rect2(Vector2(pad, pad), s - Vector2(pad, pad) * 2.0)
	var sb := StyleBoxFlat.new()
	if kind == KIND_EMPTY:
		sb.bg_color = Color("0D1320")
		sb.set_corner_radius_all(int(s.x * 0.2))
		sb.draw(get_canvas_item(), well)
		return
	sb.bg_color = AppTheme.TILE.lerp(AppTheme.TILE_FILL, fill_t)
	sb.set_corner_radius_all(int(s.x * 0.2))
	sb.shadow_color = Color(0, 0, 0, 0.32)
	sb.shadow_size = int(s.x * 0.06)
	sb.shadow_offset = Vector2(0, s.x * 0.03)
	if is_source:
		sb.border_color = AppTheme.WATER
		sb.set_border_width_all(3)
	elif is_sink:
		sb.border_color = AppTheme.PIPE
		sb.set_border_width_all(3)
	sb.draw(get_canvas_item(), well)

	var c := s * 0.5
	var thick := s.x * 0.34
	var flowing := fill_from != 0 and fill_t > 0.0 and fill_t < 0.999
	var mix_t := 0.0 if flowing else fill_t
	var body := AppTheme.PIPE.lerp(AppTheme.WATER, mix_t)
	var hi := AppTheme.PIPE_HI.lerp(AppTheme.WATER_GLOW, mix_t)
	var sh := AppTheme.PIPE_SH.lerp(AppTheme.WATER.darkened(0.35), mix_t)
	if is_source:
		var glow := 0.55 + 0.45 * sin(_pulse * 3.4)
		draw_circle(c, thick * 0.95, Color(AppTheme.WATER, 0.18 * glow))
	var p := ports()
	_stroke_pipes(c, s, thick + 5.0, sh.darkened(0.15), p)
	_stroke_pipes(c, s, thick, body, p)
	_stroke_pipes(c, s, thick * 0.36, hi, p)
	if flowing:
		_stroke_water(c, s, thick, p, fill_from, fill_t)
	if fill_t > 0.04:
		_draw_juice(c, s, thick, p)
	if is_source:
		draw_circle(c, thick * 0.48, AppTheme.WATER)
		draw_circle(c, thick * 0.22, Color(1, 1, 1, 0.92))
	elif is_sink:
		draw_circle(c, thick * 0.42, Color("071018"))
		draw_arc(c, thick * 0.42, 0.0, TAU, 28, AppTheme.PIPE, 3.0, true)


func _port_end(c: Vector2, s: Vector2, d: int) -> Vector2:
	match d:
		DIR_N:
			return Vector2(c.x, -5.0)
		DIR_E:
			return Vector2(s.x + 5.0, c.y)
		DIR_S:
			return Vector2(c.x, s.y + 5.0)
		DIR_W:
			return Vector2(-5.0, c.y)
	return c


func _stroke_pipes(c: Vector2, s: Vector2, thick: float, color: Color, p: int) -> void:
	for d in [DIR_N, DIR_E, DIR_S, DIR_W]:
		if p & d:
			draw_line(c, _port_end(c, s, d), color, thick, true)
	draw_circle(c, thick * 0.5, color)


func _stroke_water(c: Vector2, s: Vector2, thick: float, p: int, from_dir: int, t: float) -> void:
	var water := AppTheme.WATER
	var glow := AppTheme.WATER_GLOW
	if from_dir == 0:
		draw_circle(c, thick * 0.5, water)
		for d in [DIR_N, DIR_E, DIR_S, DIR_W]:
			if p & d:
				var dest := _port_end(c, s, d)
				draw_line(c, c.lerp(dest, t), water, thick, true)
				draw_circle(c.lerp(dest, t), thick * 0.42, glow)
		return
	var start := _port_end(c, s, from_dir)
	if t <= 0.5:
		var u := t * 2.0
		var mid: Vector2 = start.lerp(c, u)
		draw_line(start, mid, water, thick, true)
		draw_circle(mid, thick * 0.5, water)
		if u > 0.35:
			draw_circle(c, thick * 0.35 * ((u - 0.35) / 0.65), water)
		return
	draw_line(start, c, water, thick, true)
	draw_circle(c, thick * 0.5, water)
	var u := (t - 0.5) * 2.0
	for d in [DIR_N, DIR_E, DIR_S, DIR_W]:
		if not (p & d) or d == from_dir:
			continue
		var dest := _port_end(c, s, d)
		draw_line(c, c.lerp(dest, u), water, thick, true)
		draw_circle(c.lerp(dest, u), thick * 0.42, glow)


func _water_point(c: Vector2, s: Vector2, p: int, from_dir: int, t: float) -> Vector2:
	if from_dir == 0:
		for d in [DIR_N, DIR_E, DIR_S, DIR_W]:
			if p & d:
				return c.lerp(_port_end(c, s, d), clampf(t, 0.0, 1.0))
		return c
	var start := _port_end(c, s, from_dir)
	if t <= 0.5:
		return start.lerp(c, t * 2.0)
	var dest := c
	for d in [DIR_N, DIR_E, DIR_S, DIR_W]:
		if (p & d) and d != from_dir:
			dest = _port_end(c, s, d)
			break
	return c.lerp(dest, (t - 0.5) * 2.0)


func _draw_juice(c: Vector2, s: Vector2, thick: float, p: int) -> void:
	var tip := _water_point(c, s, p, fill_from, fill_t)
	if fill_t < 0.97:
		var pulse := 0.75 + 0.25 * sin(_pulse * 8.0)
		draw_circle(tip, thick * 0.30 * pulse, Color(1, 1, 1, 0.42))
		draw_circle(tip, thick * 0.16, AppTheme.WATER_GLOW)
	for i in 4:
		var u := fposmod(fill_t * 0.62 + _pulse * 0.22 + float(i) * 0.27, 1.0)
		if u > fill_t:
			continue
		var pos := _water_point(c, s, p, fill_from, u)
		var wob := Vector2(sin(_pulse * 2.4 + i * 1.7), cos(_pulse * 1.9 + i)) * (thick * 0.08)
		var r := thick * (0.07 + 0.04 * sin(_pulse * 3.2 + i))
		draw_circle(pos + wob, r, Color(1, 1, 1, 0.28 + 0.12 * sin(_pulse + i)))
	if _splash > 0.04:
		var origin := _port_end(c, s, fill_from) if fill_from != 0 else c
		for i in 5:
			var ang := float(i) * TAU / 5.0 + _pulse * 0.4
			var dist := (1.0 - _splash) * thick * 1.05
			draw_circle(origin + Vector2(cos(ang), sin(ang)) * dist, 3.2 * _splash + 1.0, Color(AppTheme.WATER_GLOW, 0.55 * _splash))
