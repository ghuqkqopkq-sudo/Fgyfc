extends "res://scripts/core.gd"

func _load_map(map_index: int) -> void:
	current_map = clampi(map_index, 0, MAP_NAMES.size() - 1)
	if world_root != null and is_instance_valid(world_root):
		world_root.queue_free()
	world_root = Node3D.new()
	world_root.name = "Mapa - " + MAP_NAMES[current_map]
	add_child(world_root)
	npcs.clear()
	vehicles.clear()
	current_vehicle = null
	aimed_npc = null
	player.global_position = Vector3(0.0, 0.0, 7.0)
	player.velocity = Vector3.ZERO
	player.visible = true
	camera.top_level = false
	camera.position = Vector3(0.0, 1.58, 0.0)
	camera.rotation = Vector3(pitch, 0.0, 0.0)
	is_aiming = false
	call("_set_aim_visuals")

	var floor_colors: Array[Color] = [
		Color("#3c474d"), Color("#426747"), Color("#b58a52"), Color("#b9ced9")
	]
	var trim_colors: Array[Color] = [
		Color("#64737b"), Color("#759452"), Color("#e1b66f"), Color("#e8f4fa")
	]
	var floor_material := _material(floor_colors[current_map], 0.08)
	var trim_material := _material(trim_colors[current_map], 0.02)
	_add_solid_box(world_root, "Chão do mapa", Vector3(34.0, 0.5, 34.0), Vector3(0.0, -0.25, 0.0), floor_material)

	var wall_material := _material(Color("#35434c"), 0.12)
	_add_solid_box(world_root, "Parede norte", Vector3(34.0, 3.2, 0.5), Vector3(0.0, 1.35, -17.0), wall_material)
	_add_solid_box(world_root, "Parede sul", Vector3(34.0, 3.2, 0.5), Vector3(0.0, 1.35, 17.0), wall_material)
	_add_solid_box(world_root, "Parede leste", Vector3(0.5, 3.2, 34.0), Vector3(17.0, 1.35, 0.0), wall_material)
	_add_solid_box(world_root, "Parede oeste", Vector3(0.5, 3.2, 34.0), Vector3(-17.0, 1.35, 0.0), wall_material)

	for x in [-13.0, 13.0]:
		for z in [-13.0, 13.0]:
			_make_box(world_root, "Luz de canto", Vector3(0.42, 0.12, 0.42), Vector3(x, 0.08, z), trim_material)

	_build_map_details(current_map, trim_material)
	hint_label.text = "Mapa %s carregado. O cenário começa vazio: adicione NPCs no MENU." % MAP_NAMES[current_map]
	call("_update_status")


func _build_map_details(map_index: int, trim_material: Material) -> void:
	match map_index:
		0:
			_add_solid_box(world_root, "Contêiner azul", Vector3(4.2, 2.4, 2.2), Vector3(-8.0, 1.2, -7.0), _material(Color("#326b82"), 0.35))
			_add_solid_box(world_root, "Contêiner laranja", Vector3(4.0, 2.4, 2.2), Vector3(8.0, 1.2, 6.0), _material(Color("#a75f39"), 0.25))
			_add_solid_box(world_root, "Parede de concreto", Vector3(6.0, 2.0, 0.6), Vector3(0.0, 1.0, -10.0), trim_material)
			_add_solid_box(world_root, "Bloco de concreto", Vector3(2.2, 1.1, 2.0), Vector3(5.0, 0.55, -3.5), _material(Color("#7b858a")))
		1:
			for x in [-12.0, -7.0, 7.0, 12.0]:
				for z in [-10.0, -3.0, 5.0, 11.0]:
					_add_tree(Vector3(x, 0.0, z), Color("#32744b"))
			_add_solid_box(world_root, "Rocha da floresta", Vector3(2.6, 1.3, 2.1), Vector3(2.0, 0.65, -6.0), _material(Color("#68736a")))
		2:
			for x in [-12.0, -6.0, 7.0, 12.0]:
				for z in [-10.0, -2.0, 6.0, 12.0]:
					_add_cactus(Vector3(x, 0.0, z))
			_add_solid_box(world_root, "Duna grande", Vector3(5.0, 1.0, 3.0), Vector3(-4.0, 0.5, -8.0), _material(Color("#d0a365")))
		3:
			for x in [-12.0, -7.0, 7.0, 12.0]:
				for z in [-10.0, -3.0, 5.0, 11.0]:
					_add_tree(Vector3(x, 0.0, z), Color("#6c9c9e"), true)
			_add_solid_box(world_root, "Bloco de gelo", Vector3(3.2, 2.0, 2.0), Vector3(2.0, 1.0, -7.0), _material(Color("#a8d9e7"), 0.16))

	# Objetos físicos de teste aparecem nos quatro mapas.
	for i in range(5):
		var crate := RigidBody3D.new()
		crate.name = "Caixa móvel %d" % (i + 1)
		crate.mass = 1.0
		crate.position = Vector3(-6.0 + float(i) * 3.0, 1.0, 2.5)
		world_root.add_child(crate)
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.1, 1.1, 1.1)
		shape_node.shape = shape
		crate.add_child(shape_node)
		_make_box(crate, "Caixa", Vector3(1.1, 1.1, 1.1), Vector3.ZERO, trim_material)


func _add_tree(position: Vector3, leaf_color: Color, snowy: bool = false) -> void:
	var trunk := _material(Color("#67492e"))
	var bark := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.32
	trunk_mesh.height = 1.7
	bark.mesh = trunk_mesh
	bark.position = position + Vector3(0.0, 0.85, 0.0)
	bark.material_override = trunk
	world_root.add_child(bark)
	var leaves := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.05
	cone.height = 2.7
	leaves.mesh = cone
	leaves.position = position + Vector3(0.0, 2.55, 0.0)
	leaves.material_override = _material(Color("#e8f3f5") if snowy else leaf_color)
	world_root.add_child(leaves)


func _add_cactus(position: Vector3) -> void:
	var green := _material(Color("#438b5b"))
	_add_solid_box(world_root, "Cacto", Vector3(0.42, 1.8, 0.42), position + Vector3(0.0, 0.9, 0.0), green)
	_make_box(world_root, "Braço do cacto", Vector3(0.85, 0.30, 0.32), position + Vector3(0.46, 1.12, 0.0), green)


func _build_tool_models() -> void:
	for model in item_models:
		if is_instance_valid(model):
			model.queue_free()
	item_models.clear()
	for index in range(TOOL_NAMES.size()):
		var tool := Node3D.new()
		tool.name = TOOL_NAMES[index]
		tool.position = Vector3(0.34, -0.29, -0.92)
		view_model.add_child(tool)
		var dark := _material(Color("#202c38"), 0.22)
		var accent := _material(TOOL_COLORS[index], 0.08)
		var light := _material(Color("#e9f5fa"), 0.06)
		_make_box(tool, "Cabo", Vector3(0.14, 0.20, 0.40), Vector3(0.0, -0.06, 0.05), dark)
		match index:
			0:
				_make_box(tool, "Cabeça macia", Vector3(0.44, 0.24, 0.30), Vector3(0.0, 0.11, -0.22), accent)
				_make_box(tool, "Faixa", Vector3(0.46, 0.05, 0.32), Vector3(0.0, 0.11, -0.22), light)
			1:
				_make_box(tool, "Manopla", Vector3(0.36, 0.32, 0.40), Vector3(0.0, 0.04, -0.18), accent)
				_make_cylinder(tool, "Mola decorativa", 0.11, 0.18, Vector3(0.0, 0.06, -0.43), light)
			2:
				_make_cylinder(tool, "Bolha frontal", 0.21, 0.42, Vector3(0.0, 0.05, -0.24), accent, Vector3(90.0, 0.0, 0.0))
				_make_sphere(tool, "Cápsula de tinta", 0.12, Vector3(0.0, 0.05, -0.47), light)
			3:
				_make_box(tool, "Tanque de espuma", Vector3(0.28, 0.36, 0.42), Vector3(0.0, 0.10, 0.06), accent)
				_make_cylinder(tool, "Bocal largo", 0.16, 0.46, Vector3(0.0, 0.07, -0.34), light, Vector3(90.0, 0.0, 0.0))
			4:
				_make_box(tool, "Ímã superior", Vector3(0.48, 0.13, 0.20), Vector3(0.0, 0.19, -0.20), accent)
				_make_box(tool, "Ímã lateral A", Vector3(0.13, 0.36, 0.20), Vector3(-0.18, 0.03, -0.20), accent)
				_make_box(tool, "Ímã lateral B", Vector3(0.13, 0.36, 0.20), Vector3(0.18, 0.03, -0.20), accent)
			5:
				_make_box(tool, "Cajado", Vector3(0.08, 0.72, 0.08), Vector3(0.0, 0.10, -0.16), dark)
				_make_sphere(tool, "Cristal gelado", 0.20, Vector3(0.0, 0.48, -0.16), accent)
			6:
				_make_box(tool, "Caixa de confete", Vector3(0.36, 0.32, 0.36), Vector3(0.0, 0.08, -0.16), accent)
				_make_box(tool, "Tampa", Vector3(0.30, 0.10, 0.24), Vector3(0.0, 0.30, -0.16), light)
			7:
				_make_cylinder(tool, "Arco de bolhas", 0.20, 0.10, Vector3(0.0, 0.20, -0.32), accent, Vector3(90.0, 0.0, 0.0))
				_make_box(tool, "Haste", Vector3(0.07, 0.42, 0.07), Vector3(0.0, -0.04, -0.12), dark)
			8:
				_make_cylinder(tool, "Tambor", 0.24, 0.30, Vector3(0.0, 0.08, -0.22), accent, Vector3(90.0, 0.0, 0.0))
				_make_box(tool, "Batedor", Vector3(0.06, 0.36, 0.08), Vector3(0.0, 0.12, -0.42), light)
			9:
				_make_box(tool, "Recipiente de gel", Vector3(0.34, 0.36, 0.32), Vector3(0.0, 0.08, -0.17), accent)
				_make_sphere(tool, "Orbe verde", 0.16, Vector3(0.0, 0.10, -0.39), light)
		item_models.append(tool)
	for i in range(item_models.size()):
		item_models[i].visible = i == current_tool