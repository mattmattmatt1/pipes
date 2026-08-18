class_name Backdrop
extends Control

const BG_TEX := preload("res://assets/images/bg.jpg")

var _drift := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	z_index = -10


func _process(delta: float) -> void:
	_drift += delta * 0.15
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_texture_rect(BG_TEX, r, false)
	draw_rect(r, Color(AppTheme.BG, 0.22))
	var c1 := Vector2(size.x * (0.2 + 0.04 * sin(_drift)), size.y * 0.18)
	var c2 := Vector2(size.x * 0.86, size.y * (0.72 + 0.03 * cos(_drift * 0.8)))
	draw_circle(c1, size.x * 0.42, Color(AppTheme.WATER.r, AppTheme.WATER.g, AppTheme.WATER.b, 0.05))
	draw_circle(c2, size.x * 0.38, Color(AppTheme.PIPE.r, AppTheme.PIPE.g, AppTheme.PIPE.b, 0.04))
