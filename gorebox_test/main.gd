extends "res://scripts/interface.gd"


func _ready() -> void:
	_build_lighting()
	_build_player()
	_build_hud()
	_load_map(0)
	_build_tool_models()
	_update_item_display()
	_update_status()