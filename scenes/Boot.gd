extends Control

const ICON := preload("res://assets/images/icon.png")


func _ready() -> void:
	add_child(Backdrop.new())
	var center := CenterContainer.new()
	center.set_anchors_preset(PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 28)
	center.add_child(box)
	var tex := TextureRect.new()
	tex.texture = ICON
	tex.custom_minimum_size = Vector2(280, 280)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(tex)
	var title := AppTheme.make_label("PIPES", 72, AppTheme.TEXT, true)
	box.add_child(title)
	var sub := AppTheme.make_label("CONNECT THE FLOW", 26, AppTheme.MUTED)
	box.add_child(sub)
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.35)
	await get_tree().create_timer(1.05).timeout
	Game.go_home()
