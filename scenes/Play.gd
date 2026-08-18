extends Control

var _board: PipeBoard
var _moves_label: Label
var _par_label: Label
var _level_label: Label
var _win: Control
var _howto: Control
var _star_label: Label
var _win_title: Label
var _data: Dictionary = {}
var _index := 0
var _busy_win := false
var _race := false
var _race_gen := 0
var _race_linked := false
var _linked_filled := 0
var _flow_label: Label
var _fail: Control
var _level_t0 := 0


func _ready() -> void:
	add_child(Backdrop.new())
	_index = Save.current_level
	if Save.playing_daily:
		_data = DailyGen.today_level()
		_index = -1
	else:
		_data = Levels.get_level(_index)
	if _data.is_empty():
		Game.go_home()
		return

	var safe := MarginContainer.new()
	safe.name = "Safe"
	safe.set_anchors_preset(PRESET_FULL_RECT)
	add_child(safe)
	_fill_safe(safe)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	safe.add_child(col)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	col.add_child(top)
	var back := AppTheme.make_icon_button("←")
	back.pressed.connect(try_back)
	top.add_child(back)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = SIZE_EXPAND_FILL
	var world := Levels.world_for(_index) if _index >= 0 else {"name": "Daily"}
	if Save.playing_daily:
		_level_label = AppTheme.make_label("DAILY", 36, AppTheme.TEXT, true)
		_race = false
	else:
		_level_label = AppTheme.make_label("LEVEL %d" % (_index + 1), 36, AppTheme.TEXT, true)
		_race = Save.is_race()
	titles.add_child(_level_label)
	var mode_name := "Race the Water" if _race else "Tranquility"
	if Save.playing_daily:
		var streak_bit := ""
		if Save.streak > 0:
			streak_bit = "  ·  %d streak" % Save.streak
		_par_label = AppTheme.make_label("%s%s  ·  Par %d" % [Save.date_key(0), streak_bit, int(_data.get("par", 0))], 22, AppTheme.MUTED)
	else:
		_par_label = AppTheme.make_label("%s  ·  %s  ·  Par %d" % [str(world.get("name", "")), mode_name, int(_data.get("par", 0))], 22, AppTheme.MUTED)
	titles.add_child(_par_label)
	top.add_child(titles)
	var gear := AppTheme.make_icon_button("⚙")
	gear.pressed.connect(func() -> void:
		Sfx.play("tap")
		Haptics.tap()
		Game.go_settings(Game.PLAY)
	)
	top.add_child(gear)

	_moves_label = AppTheme.make_label("0 moves", 28, AppTheme.WATER)
	col.add_child(_moves_label)
	_flow_label = AppTheme.make_label("", 28, AppTheme.GOLD, true)
	_flow_label.visible = _race
	col.add_child(_flow_label)

	_board = PipeBoard.new()
	_board.size_flags_vertical = SIZE_EXPAND_FILL
	_board.size_flags_horizontal = SIZE_EXPAND_FILL
	_board.moved.connect(_on_moved)
	_board.solved.connect(_on_solved)
	col.add_child(_board)

	var dock := HBoxContainer.new()
	dock.alignment = BoxContainer.ALIGNMENT_CENTER
	dock.add_theme_constant_override("separation", 16)
	col.add_child(dock)
	var undo := AppTheme.make_button("UNDO", false)
	undo.size_flags_horizontal = SIZE_EXPAND_FILL
	undo.pressed.connect(func() -> void:
		_board.undo()
		Analytics.event("undo_used", _level_props({"moves": _board.moves}))
	)
	dock.add_child(undo)
	var hint := AppTheme.make_button("HINT", false)
	hint.size_flags_horizontal = SIZE_EXPAND_FILL
	hint.pressed.connect(func() -> void:
		if _board.apply_hint():
			Analytics.event("hint_used", _level_props())
		else:
			Haptics.warn()
	)
	dock.add_child(hint)
	var reset := AppTheme.make_button("RESET", false)
	reset.size_flags_horizontal = SIZE_EXPAND_FILL
	reset.pressed.connect(func() -> void:
		if _busy_win:
			return
		_restart_board()
	)
	dock.add_child(reset)

	_board.race_mode = _race
	_board.load_level(_data)
	_level_t0 = Time.get_ticks_msec()
	Analytics.event("level_start", _level_props())
	_build_win()
	_build_fail()
	var need_howto := (not Save.seen_howto_race) if _race else (not Save.seen_howto)
	if need_howto:
		_build_howto()
	elif _race:
		call_deferred("_begin_race")
	call_deferred("_relayout_board")


func _fill_safe(m: MarginContainer) -> void:
	m.add_theme_constant_override("margin_left", 36)
	m.add_theme_constant_override("margin_right", 36)
	m.add_theme_constant_override("margin_top", 52)
	m.add_theme_constant_override("margin_bottom", 28)
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var r := AppTheme.safe_margins(self)
	m.add_theme_constant_override("margin_left", int(r.position.x))
	m.add_theme_constant_override("margin_top", int(r.position.y))
	m.add_theme_constant_override("margin_right", int(size.x - r.end.x))
	m.add_theme_constant_override("margin_bottom", int(size.y - r.end.y))
	_relayout_board()


func _relayout_board() -> void:
	if _board != null:
		_board.layout_tiles()


func _full_rect(node: Control) -> void:
	node.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	node.offset_left = 0
	node.offset_top = 0
	node.offset_right = 0
	node.offset_bottom = 0


func _level_secs() -> int:
	return int((Time.get_ticks_msec() - _level_t0) / 1000.0)


func _level_props(extra: Dictionary = {}) -> Dictionary:
	var d := {
		"level": (_index + 1) if _index >= 0 else 0,
		"daily": Save.playing_daily,
		"mode": "race" if _race else "tranquility",
		"par": int(_data.get("par", 0)),
		"w": int(_data.get("w", 0)),
		"h": int(_data.get("h", 0)),
		"moves": _board.moves if _board else 0,
		"seconds": _level_secs(),
	}
	for k in extra.keys():
		d[k] = extra[k]
	return d


func _on_moved(n: int) -> void:
	_moves_label.text = "%d moves" % n
	if _board.par > 0 and n > _board.par:
		_moves_label.add_theme_color_override("font_color", AppTheme.PIPE)
	else:
		_moves_label.add_theme_color_override("font_color", AppTheme.WATER)
	if _race and not _race_linked and _board.is_solved():
		_race_linked = true
		_linked_filled = _board.filled_count()


func _restart_board() -> void:
	_race_gen += 1
	_board.stop_water()
	_busy_win = false
	_race_linked = false
	_linked_filled = 0
	_hide_win()
	if _fail:
		_fail.visible = false
	_board.reset_level(_data)
	_board.race_mode = _race
	_level_t0 = Time.get_ticks_msec()
	Analytics.event("level_reset", _level_props())
	if _race:
		_begin_race()


func _begin_race() -> void:
	_race_gen += 1
	var gen := _race_gen
	_busy_win = false
	_race_linked = false
	_linked_filled = 0
	var head := _race_head_start()
	var step := clampf(2.05 - float(_index) * 0.010, 1.35, 2.05)
	_flow_label.visible = true
	_flow_label.add_theme_color_override("font_color", AppTheme.GOLD)
	var left := head
	while left > 0.0:
		if gen != _race_gen or not is_inside_tree():
			return
		if _race_linked or _board.is_solved():
			await _rush_solved_fill(gen)
			return
		_flow_label.text = "HEAD START  %.1f" % left
		var tick := minf(0.1, left)
		await get_tree().create_timer(tick).timeout
		left -= tick
	if gen != _race_gen or not is_inside_tree():
		return
	if _race_linked or _board.is_solved():
		await _rush_solved_fill(gen)
		return
	_flow_label.text = "WATER IS MOVING"
	_flow_label.add_theme_color_override("font_color", AppTheme.WATER)
	Sfx.play("fill")
	Haptics.warn()
	var result := await _board.run_water(step)
	if gen != _race_gen or not is_inside_tree():
		return
	if result == "win":
		await _finish_win(_race_stars())
	elif result == "lose":
		_show_fail()


func _race_head_start() -> float:
	var path_n := float(maxi(_board.path_len(), 3))
	var par := float(maxi(_board.par, 1))
	var generous := 10.0 + path_n * 0.95 + par * 0.65
	# ~0.7s per needed turn plus time to read the grid. Tight, still human.
	var floor_s := 7.5 + par * 0.72 + path_n * 0.16
	var t := clampf(float(_index) / 59.0, 0.0, 1.0)
	var ease := t * t * (3.0 - 2.0 * t)
	return maxf(lerpf(generous, floor_s, ease), floor_s)


func _rush_solved_fill(gen: int) -> void:
	_race_linked = true
	_linked_filled = 0
	_board.locked = true
	_flow_label.visible = true
	_flow_label.text = "FLOWING"
	_flow_label.add_theme_color_override("font_color", AppTheme.WATER)
	var n := maxi(_board.path_len(), 1)
	var rush := clampf(5.0 / float(n), 0.08, 0.45)
	Sfx.play("fill")
	var result := await _board.run_water(rush)
	if gen != _race_gen or not is_inside_tree():
		return
	if result == "win":
		await _finish_win(_race_stars())
	elif result == "lose":
		_show_fail()


func _race_stars() -> int:
	if not _race_linked or _linked_filled <= 1:
		return 3
	var path_n := maxf(float(_board.path_len()), 1.0)
	var frac := float(_linked_filled) / path_n
	if frac < 0.4:
		return 3
	if frac < 0.75:
		return 2
	return 1


func _on_solved() -> void:
	if _race or _busy_win:
		return
	_busy_win = true
	await _board.play_fill()
	if not is_inside_tree():
		return
	await _finish_win(_board.stars_for_moves())


func _finish_win(stars: int) -> void:
	_busy_win = true
	Sfx.play("win")
	Haptics.win()
	if Save.playing_daily:
		Save.complete_daily(stars, _board.used_hint)
		if _win_title:
			_win_title.text = "DAILY  ·  %d STREAK" % Save.streak
	else:
		Save.complete(_index, stars, _board.used_hint)
		if _win_title:
			_win_title.text = "FLOWING"
	Analytics.event("level_complete", _level_props({
		"stars": stars,
		"hint": _board.used_hint,
		"streak": Save.streak,
	}))
	Analytics.flush()
	await _show_win(stars)


func _build_win() -> void:
	_win = ColorRect.new()
	_win.color = Color(0, 0, 0, 0.55)
	_win.visible = false
	_win.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_win)
	_full_rect(_win)
	var center := CenterContainer.new()
	_win.add_child(center)
	_full_rect(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(820, 0)
	panel.add_theme_stylebox_override("panel", AppTheme.panel_style(36))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)
	var inner := MarginContainer.new()
	inner.add_theme_constant_override("margin_left", 40)
	inner.add_theme_constant_override("margin_right", 40)
	inner.add_theme_constant_override("margin_top", 40)
	inner.add_theme_constant_override("margin_bottom", 40)
	box.add_child(inner)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	inner.add_child(col)
	_win_title = AppTheme.make_label("FLOWING", 56, AppTheme.WATER, true)
	col.add_child(_win_title)
	_star_label = AppTheme.make_label("☆☆☆", 64, AppTheme.GOLD, true)
	col.add_child(_star_label)
	var next := AppTheme.make_button("HOME" if Save.playing_daily else "NEXT", true)
	next.pressed.connect(_on_next)
	col.add_child(next)
	var replay := AppTheme.make_button("REPLAY", false)
	replay.pressed.connect(func() -> void:
		Sfx.play("tap")
		Haptics.tap()
		_restart_board()
	)
	col.add_child(replay)
	var levels := AppTheme.make_button("LEVELS", false)
	levels.pressed.connect(func() -> void:
		Sfx.play("tap")
		Haptics.tap()
		Game.go_levels()
	)
	col.add_child(levels)


func _show_win(stars: int) -> void:
	if not is_inside_tree() or _star_label == null:
		return
	_star_label.text = "☆☆☆"
	await get_tree().process_frame
	if not is_inside_tree() or _star_label == null:
		return
	_star_label.pivot_offset = _star_label.size * 0.5
	_star_label.scale = Vector2.ONE
	if _win_title:
		_win_title.scale = Vector2(0.86, 0.86)
	_win.visible = true
	_win.mouse_filter = Control.MOUSE_FILTER_STOP
	_win.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_win, "modulate:a", 1.0, 0.2)
	if _win_title:
		tw.parallel().tween_property(_win_title, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	if not is_inside_tree() or _star_label == null:
		return
	var shown := ""
	for i in 3:
		if not is_inside_tree() or _star_label == null:
			return
		if i < stars:
			shown += "★"
			Sfx.play("star")
			Haptics.tap()
		else:
			shown += "☆"
		_star_label.text = shown + "☆".repeat(2 - i)
		_star_label.scale = Vector2(1.18, 1.18)
		var punch := create_tween()
		punch.tween_property(_star_label, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await punch.finished
		await get_tree().create_timer(0.05).timeout


func _hide_win() -> void:
	if _win:
		_win.visible = false
		_win.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _fail:
		_fail.visible = false
		_fail.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_fail() -> void:
	_fail = ColorRect.new()
	_fail.color = Color(0, 0, 0, 0.55)
	_fail.visible = false
	_fail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fail)
	_full_rect(_fail)
	var center := CenterContainer.new()
	_fail.add_child(center)
	_full_rect(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(820, 0)
	panel.add_theme_stylebox_override("panel", AppTheme.panel_style(36))
	center.add_child(panel)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 40)
	pad.add_theme_constant_override("margin_right", 40)
	pad.add_theme_constant_override("margin_top", 40)
	pad.add_theme_constant_override("margin_bottom", 40)
	panel.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	pad.add_child(col)
	col.add_child(AppTheme.make_label("WASHED OUT", 52, AppTheme.DANGER, true))
	col.add_child(AppTheme.make_label("The water hit a dead end.", 28, AppTheme.MUTED))
	var retry := AppTheme.make_button("TRY AGAIN", true)
	retry.pressed.connect(func() -> void:
		Sfx.play("tap")
		Haptics.tap()
		_restart_board()
	)
	col.add_child(retry)
	var levels := AppTheme.make_button("LEVELS", false)
	levels.pressed.connect(func() -> void:
		Sfx.play("tap")
		Haptics.tap()
		Game.go_levels()
	)
	col.add_child(levels)


func _show_fail() -> void:
	_busy_win = true
	if _flow_label:
		_flow_label.text = "DEAD END"
		_flow_label.add_theme_color_override("font_color", AppTheme.DANGER)
	Sfx.play("fail")
	Haptics.warn()
	Analytics.event("level_fail", _level_props({
		"filled": _board.filled_count() if _board else 0,
	}))
	Analytics.flush()
	if _fail:
		_fail.visible = true
		_fail.mouse_filter = Control.MOUSE_FILTER_STOP
		_fail.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(_fail, "modulate:a", 1.0, 0.2)


func _on_next() -> void:
	Sfx.play("tap")
	Haptics.tap()
	if Save.playing_daily:
		Game.go_home()
		return
	var nxt := _index + 1
	if nxt >= Levels.count():
		Game.go_levels()
		return
	if not Save.is_unlocked(nxt):
		Game.go_levels()
		return
	Game.go_play(nxt)


func _build_howto() -> void:
	_howto = ColorRect.new()
	_howto.color = Color(0, 0, 0, 0.62)
	_howto.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_howto)
	_full_rect(_howto)
	var center := CenterContainer.new()
	_howto.add_child(center)
	_full_rect(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(840, 0)
	panel.add_theme_stylebox_override("panel", AppTheme.panel_style(36))
	center.add_child(panel)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 40)
	pad.add_theme_constant_override("margin_right", 40)
	pad.add_theme_constant_override("margin_top", 40)
	pad.add_theme_constant_override("margin_bottom", 40)
	panel.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	pad.add_child(col)
	col.add_child(AppTheme.make_label("HOW TO PLAY", 44, AppTheme.TEXT, true))
	var how := "Tap a pipe to rotate it.\nFind the path from the glowing source to the drain.\nExtra pieces are decoys. Beat par for three stars."
	if _race:
		how = "You get a head start.\nThen water creeps along whatever you have connected.\nFinish the path before it starts for a fast fill.\nWet pipes lock. A dead end loses."
	var body := AppTheme.make_label(how, 30, AppTheme.MUTED)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(body)
	var got := AppTheme.make_button("GOT IT", true)
	got.pressed.connect(func() -> void:
		Sfx.play("tap")
		Haptics.tap()
		if _race:
			Save.seen_howto_race = true
		else:
			Save.seen_howto = true
		Save.persist()
		_howto.queue_free()
		_howto = null
		if _race:
			call_deferred("_begin_race")
	)
	col.add_child(got)


func try_back() -> void:
	if _busy_win and (_win == null or not _win.visible):
		return
	Sfx.play("tap")
	Haptics.tap()
	if _howto != null and is_instance_valid(_howto):
		if _race:
			Save.seen_howto_race = true
		else:
			Save.seen_howto = true
		Save.persist()
		_howto.queue_free()
		_howto = null
		if _race:
			call_deferred("_begin_race")
		return
	if _win != null and _win.visible:
		if Save.playing_daily:
			Game.go_home()
		else:
			Game.go_levels()
		return
	if _fail != null and _fail.visible:
		if Save.playing_daily:
			Game.go_home()
		else:
			Game.go_levels()
		return
	if Save.playing_daily:
		Game.go_home()
		return
	Game.go_levels()
