extends Control


func _ready() -> void:
	add_child(Backdrop.new())
	var safe := MarginContainer.new()
	safe.set_anchors_preset(PRESET_FULL_RECT)
	add_child(safe)
	_fill_safe(safe)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 20)
	safe.add_child(col)

	var top := HBoxContainer.new()
	col.add_child(top)
	var back := AppTheme.make_icon_button("←")
	back.pressed.connect(try_back)
	top.add_child(back)
	var title := AppTheme.make_label("SETTINGS", 48, AppTheme.TEXT, true)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(title)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(104, 1)
	top.add_child(spacer)

	col.add_child(_row("Music", Save.music, func(on: bool) -> void:
		Sfx.set_music_enabled(on)
	))
	col.add_child(_row("Sound", Save.sfx, func(on: bool) -> void:
		Save.sfx = on
		Save.persist()
		if on:
			Sfx.play("tap")
	))
	col.add_child(_row("Haptics", Save.haptics, func(on: bool) -> void:
		Save.haptics = on
		Save.persist()
		if on:
			Haptics.tap()
	))
	col.add_child(_row("Playtest data", Save.analytics, func(on: bool) -> void:
		Save.analytics = on
		Save.persist()
		if on:
			Analytics.event("analytics_on", {})
		else:
			Analytics.event("analytics_off", {})
			Analytics.flush(true)
	))

	var id_lab := AppTheme.make_label("Playtest ID  %s" % Analytics.short_id(), 24, AppTheme.MUTED)
	col.add_child(id_lab)
	var about := AppTheme.make_label("Pipes 0.1.1 beta\nAnonymous playtest events help tune levels.\nNo account. No ads in this build.", 26, AppTheme.MUTED)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(about)


func _fill_safe(m: MarginContainer) -> void:
	m.add_theme_constant_override("margin_left", 48)
	m.add_theme_constant_override("margin_right", 48)
	m.add_theme_constant_override("margin_top", 56)
	m.add_theme_constant_override("margin_bottom", 36)
	await get_tree().process_frame
	var r := AppTheme.safe_margins(self)
	m.add_theme_constant_override("margin_left", int(r.position.x))
	m.add_theme_constant_override("margin_top", int(r.position.y))
	m.add_theme_constant_override("margin_right", int(size.x - r.end.x))
	m.add_theme_constant_override("margin_bottom", int(size.y - r.end.y))


func _row(title: String, on: bool, cb: Callable) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", AppTheme.panel_style(28))
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 28)
	pad.add_theme_constant_override("margin_right", 28)
	pad.add_theme_constant_override("margin_top", 22)
	pad.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(pad)
	var row := HBoxContainer.new()
	pad.add_child(row)
	var lab := AppTheme.make_label(title, 36, AppTheme.TEXT, true)
	lab.size_flags_horizontal = SIZE_EXPAND_FILL
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(lab)
	var btn := AppTheme.make_button("ON" if on else "OFF", on)
	btn.custom_minimum_size = Vector2(200, 88)
	btn.pressed.connect(func() -> void:
		var now := btn.text == "OFF"
		btn.text = "ON" if now else "OFF"
		AppTheme.style_button(btn, now)
		Sfx.play("tap")
		cb.call(now)
	)
	row.add_child(btn)
	return panel


func try_back() -> void:
	Sfx.play("tap")
	Haptics.tap()
	get_tree().change_scene_to_file(Game.settings_return)
