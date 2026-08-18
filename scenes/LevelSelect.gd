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
	top.add_theme_constant_override("separation", 16)
	col.add_child(top)
	var back := AppTheme.make_icon_button("←")
	back.pressed.connect(func() -> void:
		Sfx.play("tap")
		Haptics.tap()
		Game.go_home()
	)
	top.add_child(back)
	var title := AppTheme.make_label("LEVELS", 48, AppTheme.TEXT, true)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(title)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(104, 104)
	top.add_child(spacer)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 28)
	scroll.add_child(list)

	for world in Levels.worlds():
		var from_i := int(world["from"])
		var to_i := mini(int(world["to"]), Levels.count())
		if from_i >= to_i:
			continue
		var head := AppTheme.make_label(str(world["name"]).to_upper(), 28, AppTheme.WATER, true)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		list.add_child(head)
		var grid := GridContainer.new()
		grid.columns = 4
		grid.size_flags_horizontal = SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 16)
		grid.add_theme_constant_override("v_separation", 16)
		list.add_child(grid)
		for i in range(from_i, to_i):
			grid.add_child(_make_cell(i))


func _fill_safe(m: MarginContainer) -> void:
	m.add_theme_constant_override("margin_left", 40)
	m.add_theme_constant_override("margin_right", 40)
	m.add_theme_constant_override("margin_top", 56)
	m.add_theme_constant_override("margin_bottom", 28)
	await get_tree().process_frame
	var r := AppTheme.safe_margins(self)
	m.add_theme_constant_override("margin_left", int(r.position.x))
	m.add_theme_constant_override("margin_top", int(r.position.y))
	m.add_theme_constant_override("margin_right", int(size.x - r.end.x))
	m.add_theme_constant_override("margin_bottom", int(size.y - r.end.y))


func _make_cell(i: int) -> Button:
	var unlocked := Save.is_unlocked(i)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(200, 200)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	var got := 0
	if i < Save.stars.size():
		got = Save.stars[i]
	var star_txt := ""
	if unlocked:
		if got <= 0:
			star_txt = "• • •"
		else:
			star_txt = "★".repeat(got) + "☆".repeat(3 - got)
		b.text = "%d\n%s" % [i + 1, star_txt]
	else:
		b.text = "🔒"
	b.add_theme_font_override("font", AppTheme.FONT_BOLD)
	b.add_theme_font_size_override("font_size", 36)
	var bg := AppTheme.SURFACE_2 if unlocked else Color("101726")
	var border := AppTheme.GOLD if got == 3 else (AppTheme.ACCENT if got > 0 else Color("2A354C"))
	if not unlocked:
		border = Color("1C2434")
	var sb := AppTheme._btn_style(bg, border, 28)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", AppTheme._btn_style(bg.lightened(0.06), border, 28))
	b.add_theme_stylebox_override("pressed", AppTheme._btn_style(bg.darkened(0.08), border, 28))
	b.add_theme_stylebox_override("disabled", sb)
	b.add_theme_color_override("font_color", AppTheme.TEXT if unlocked else AppTheme.MUTED)
	b.disabled = not unlocked
	if unlocked:
		b.pressed.connect(func() -> void:
			Sfx.play("tap")
			Haptics.tap()
			Game.go_play(i)
		)
	return b
