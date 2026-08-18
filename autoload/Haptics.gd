extends Node


func tap() -> void:
	if Save.haptics:
		Input.vibrate_handheld(16)


func rotate() -> void:
	if Save.haptics:
		Input.vibrate_handheld(22)


func win() -> void:
	if not Save.haptics:
		return
	Input.vibrate_handheld(40)
	var tree := get_tree()
	if tree:
		tree.create_timer(0.12).timeout.connect(func() -> void:
			if Save.haptics:
				Input.vibrate_handheld(72)
		)


func warn() -> void:
	if Save.haptics:
		Input.vibrate_handheld(30)
