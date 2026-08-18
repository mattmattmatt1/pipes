extends Control

const ICON := preload("res://assets/images/icon.png")

var _tag: Label
var _mode_calm: Button
var _mode_race: Button


func _ready() -> void:
	add_child(Backdrop.new())
	var safe := MarginContainer.new()
	safe.set_anchors_preset(PRESET_FULL_RECT)
	safe.add_theme_constant_override("margin_left", 56)
	safe.add_theme_constant_override("margin_right", 56)
	safe.add_theme_constant_override("margin_top", 72)
	safe.add_theme_constant_override("margin_bottom", 48)
	add_child(safe)
	_apply_safe(safe)

	var root := VBoxContainer.new()
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_theme_constant_override("separation", 18)
	safe.add_child(root)

	var spacer_top := Control.new()
	spacer_top.size_flags_vertical = SIZE_EXPAND_FILL
	root.add_child(spacer_top)

	var tex := TextureRect.new()
	tex.texture = ICON
	tex.custom_minimum_size = Vector2(320, 320)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.size_flags_horizontal = SIZE_SHRINK_CENTER
	root.add_child(tex)

	root.add_child(AppTheme.make_label("PIPES", 84, AppTheme.TEXT, true))
	_tag = AppTheme.make_label(_tagline(), 30, AppTheme.MUTED)
	root.add_child(_tag)

	var mid := Control.new()
	mid.custom_minimum_size = Vector2(0, 24)
	root.add_child(mid)

	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 12)
	root.add_child(modes)
	_mode_calm = AppTheme.make_button("TRANQUILITY", not Save.is_race())
	_mode_calm.size_flags_horizontal = SIZE_EXPAND_FILL
	_mode_calm.pressed.connect(func() -> void:
		_set_mode("tranquility")
	)
	modes.add_child(_mode_calm)
	_mode_race = AppTheme.make_button("RACE THE WATER", Save.is_race())
	_mode_race.size_flags_horizontal = SIZE_EXPAND_FILL
	_mode_race.pressed.connect(func() -> void:
		_set_mode("race")
	)
	modes.add_child(_mode_race)

	var next_i := Save.next_unsolved()
	var started := false
	for s in Save.stars:
		if int(s) > 0:
			started = true
			break
	var play_txt := "PLAY"
	if started:
		play_txt = "LEVEL %d" % (next_i + 1)
	var play := AppTheme.make_button(play_txt, true)
	play.pressed.connect(_on_play)
	root.add_child(play)
	var world := Levels.world_for(next_i)
	if started:
		root.add_child(AppTheme.make_label(str(world.get("name", "")), 24, AppTheme.MUTED))
	var daily_txt := "DAILY"
	if Save.daily_done_today():
		daily_txt = "DAILY  DONE"
		if Save.streak > 0:
			daily_txt = "DAILY  DONE  ·  %d" % Save.streak
	elif Save.streak > 0:
		daily_txt = "DAILY  ·  %d STREAK" % Save.streak
	var daily := AppTheme.make_button(daily_txt, not Save.daily_done_today())
	daily.pressed.connect(func() -> void:
		Sfx.play("tap")
		Haptics.tap()
		Analytics.event("daily_open", {"streak": Save.streak, "done": Save.daily_done_today()})
		Game.go_daily()
	)
	root.add_child(daily)
	var levels := AppTheme.make_button("LEVELS", false)
	levels.pressed.connect(func() -> void:
		Sfx.play("tap")
		Haptics.tap()
		Game.go_levels()
	)
	root.add_child(levels)
	var settings := AppTheme.make_button("SETTINGS", false)
	settings.pressed.connect(func() -> void:
		Sfx.play("tap")
		Haptics.tap()
		Game.go_settings(Game.HOME)
	)
	root.add_child(settings)

	var spacer_bot := Control.new()
	spacer_bot.size_flags_vertical = SIZE_EXPAND_FILL
	root.add_child(spacer_bot)

	var stars_total := 0
	for i in Save.stars.size():
		stars_total += Save.stars[i]
	var cap := Levels.count() * 3
	root.add_child(AppTheme.make_label("%d / %d stars" % [stars_total, cap], 24, AppTheme.GOLD))


func _apply_safe(m: MarginContainer) -> void:
	await get_tree().process_frame
	var r := AppTheme.safe_margins(self)
	m.add_theme_constant_override("margin_left", int(r.position.x))
	m.add_theme_constant_override("margin_top", int(r.position.y))
	m.add_theme_constant_override("margin_right", int(size.x - r.end.x))
	m.add_theme_constant_override("margin_bottom", int(size.y - r.end.y))


func _tagline() -> String:
	if Save.is_race():
		return "Head start. Then the water comes."
	return "No clock. Find the path. Let it flow."


func _set_mode(mode: String) -> void:
	Sfx.play("tap")
	Haptics.tap()
	Save.mode = mode
	Save.persist()
	Analytics.event("mode_set", {"mode": mode})
	if _tag:
		_tag.text = _tagline()
	if _mode_calm:
		AppTheme.style_button(_mode_calm, not Save.is_race())
	if _mode_race:
		AppTheme.style_button(_mode_race, Save.is_race())


func _on_play() -> void:
	Sfx.play("tap")
	Haptics.tap()
	Analytics.event("play_tap", {"level": Save.next_unsolved() + 1, "mode": Save.mode})
	Game.go_play(Save.next_unsolved())


func try_back() -> void:
	Game.minimize_or_quit()
