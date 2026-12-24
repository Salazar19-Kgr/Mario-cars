extends Node
## Decide la primera pantalla: introducción o menú.

func _ready() -> void:
	var next := "res://scenes/main_menu.tscn" if Settings.should_skip_intro() else "res://scenes/intro.tscn"
	get_tree().change_scene_to_file.call_deferred(next)
