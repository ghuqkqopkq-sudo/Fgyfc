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

        # Equipamentos de ficção científica: carcaças industriais e núcleos de energia.
        # Não representam armas reais nem reproduzem mecanismos do mundo real.
        var shell := _material(Color("#202a34"), 0.72)
        var steel := _material(Color("#788894"), 0.82)
        var ceramic := _material(Color("#c4cdd2"), 0.28)
        var accent := _emissive_material(TOOL_COLORS[index])
        var glow := _emissive_material(Color("#d9f4ff"))

        match index:
            0:
                # Escudo cinético compacto.
                _make_box(tool, "Placa externa", Vector3(0.54, 0.62, 0.13), Vector3(0.0, 0.08, -0.18), shell)
                _make_box(tool, "Painel central", Vector3(0.38, 0.44, 0.045), Vector3(0.0, 0.08, -0.27), steel)
                _make_cylinder(tool, "Núcleo circular", 0.17, 0.07, Vector3(0.0, 0.09, -0.32), accent, Vector3(90.0, 0.0, 0.0))
                _make_sphere(tool, "Ponto de energia", 0.075, Vector3(0.0, 0.10, -0.38), glow)
                _make_box(tool, "Alça traseira", Vector3(0.16, 0.28, 0.18), Vector3(0.0, -0.12, 0.02), shell)
            1:
                # Manopla emissora de pulsos.
                _make_box(tool, "Corpo da manopla", Vector3(0.38, 0.25, 0.48), Vector3(0.0, -0.02, -0.10), shell)
                _make_box(tool, "Placa superior", Vector3(0.40, 0.09, 0.40), Vector3(0.0, 0.16, -0.12), steel)
                _make_cylinder(tool, "Anel emissor", 0.18, 0.075, Vector3(0.0, 0.22, -0.31), accent, Vector3(90.0, 0.0, 0.0))
                _make_sphere(tool, "Centro luminoso", 0.09, Vector3(0.0, 0.23, -0.37), glow)
                _make_box(tool, "Proteção lateral A", Vector3(0.08, 0.20, 0.34), Vector3(-0.23, 0.0, -0.10), steel)
                _make_box(tool, "Proteção lateral B", Vector3(0.08, 0.20, 0.34), Vector3(0.23, 0.0, -0.10), steel)
            2:
                # Dispersor fictício de pigmentos.
                _make_box(tool, "Carcaça", Vector3(0.38, 0.44, 0.34), Vector3(0.0, 0.04, -0.13), shell)
                _make_box(tool, "Visor frontal", Vector3(0.27, 0.24, 0.055), Vector3(0.0, 0.08, -0.33), steel)
                _make_sphere(tool, "Cápsula central", 0.12, Vector3(0.0, 0.09, -0.39), accent)
                _make_sphere(tool, "Cápsula lateral A", 0.065, Vector3(-0.14, -0.16, -0.22), glow)
                _make_sphere(tool, "Cápsula lateral B", 0.065, Vector3(0.14, -0.16, -0.22), glow)
                _make_box(tool, "Base de apoio", Vector3(0.23, 0.10, 0.30), Vector3(0.0, -0.23, 0.02), ceramic)
            3:
                # Gerador de espuma cenográfica.
                _make_box(tool, "Tanque principal", Vector3(0.34, 0.48, 0.34), Vector3(0.0, 0.02, 0.0), shell)
                _make_cylinder(tool, "Câmara lateral", 0.12, 0.40, Vector3(0.24, 0.04, -0.08), steel)
                _make_box(tool, "Janela de nível", Vector3(0.12, 0.27, 0.035), Vector3(0.0, 0.04, -0.19), accent)
                _make_cylinder(tool, "Grade circular", 0.15, 0.06, Vector3(0.0, 0.10, -0.22), ceramic, Vector3(90.0, 0.0, 0.0))
                _make_box(tool, "Base reforçada", Vector3(0.40, 0.10, 0.40), Vector3(0.0, -0.24, 0.02), steel)
            4:
                # Âncora magnética em formato de ferradura.
                _make_box(tool, "Ponte superior", Vector3(0.48, 0.14, 0.18), Vector3(0.0, 0.22, -0.18), steel)
                _make_box(tool, "Polo esquerdo", Vector3(0.14, 0.43, 0.18), Vector3(-0.17, 0.02, -0.18), shell)
                _make_box(tool, "Polo direito", Vector3(0.14, 0.43, 0.18), Vector3(0.17, 0.02, -0.18), shell)
                _make_sphere(tool, "Campo magnético", 0.13, Vector3(0.0, 0.03, -0.30), accent)
                _make_box(tool, "Punho de suporte", Vector3(0.18, 0.24, 0.20), Vector3(0.0, -0.25, 0.02), ceramic)
            5:
                # Prisma criogênico fictício.
                _make_cylinder(tool, "Coluna de suporte", 0.08, 0.66, Vector3(0.0, 0.02, -0.12), shell)
                _make_sphere(tool, "Cristal principal", 0.20, Vector3(0.0, 0.40, -0.15), accent)
                _make_box(tool, "Aleta superior", Vector3(0.30, 0.06, 0.12), Vector3(0.0, 0.61, -0.15), ceramic, Vector3(0.0, 0.0, 25.0))
                _make_box(tool, "Aleta lateral A", Vector3(0.08, 0.25, 0.10), Vector3(-0.20, 0.40, -0.15), steel, Vector3(0.0, 0.0, -18.0))
                _make_box(tool, "Aleta lateral B", Vector3(0.08, 0.25, 0.10), Vector3(0.20, 0.40, -0.15), steel, Vector3(0.0, 0.0, 18.0))
                _make_sphere(tool, "Ponto de brilho", 0.07, Vector3(0.0, 0.40, -0.31), glow)
            6:
                # Difusor luminoso.
                _make_box(tool, "Moldura", Vector3(0.48, 0.44, 0.14), Vector3(0.0, 0.04, -0.18), shell)
                _make_box(tool, "Painel interno", Vector3(0.34, 0.30, 0.05), Vector3(0.0, 0.04, -0.27), steel)
                _make_sphere(tool, "Lente luminosa", 0.13, Vector3(0.0, 0.05, -0.33), accent)
                _make_box(tool, "Aleta superior", Vector3(0.40, 0.07, 0.12), Vector3(0.0, 0.29, -0.16), ceramic)
                _make_box(tool, "Aleta inferior", Vector3(0.40, 0.07, 0.12), Vector3(0.0, -0.21, -0.16), ceramic)
            7:
                # Domo de contenção.
                _make_cylinder(tool, "Aro externo", 0.25, 0.10, Vector3(0.0, 0.14, -0.20), steel, Vector3(90.0, 0.0, 0.0))
                _make_sphere(tool, "Campo de contenção", 0.19, Vector3(0.0, 0.15, -0.25), accent)
                _make_box(tool, "Suporte central", Vector3(0.16, 0.36, 0.18), Vector3(0.0, -0.12, -0.04), shell)
                _make_box(tool, "Travessa", Vector3(0.44, 0.08, 0.16), Vector3(0.0, -0.29, -0.04), steel)
            8:
                # Ressonador sônico cenográfico.
                _make_cylinder(tool, "Câmara inferior", 0.20, 0.16, Vector3(0.0, -0.02, -0.18), shell, Vector3(90.0, 0.0, 0.0))
                _make_cylinder(tool, "Câmara superior", 0.15, 0.11, Vector3(0.0, 0.16, -0.20), steel, Vector3(90.0, 0.0, 0.0))
                _make_cylinder(tool, "Núcleo ressonante", 0.09, 0.08, Vector3(0.0, 0.18, -0.27), accent, Vector3(90.0, 0.0, 0.0))
                _make_box(tool, "Suporte", Vector3(0.20, 0.34, 0.18), Vector3(0.0, -0.23, 0.02), ceramic)
            9:
                # Núcleo mutável protegido por uma gaiola visual.
                _make_box(tool, "Base do núcleo", Vector3(0.40, 0.12, 0.36), Vector3(0.0, -0.18, -0.08), shell)
                _make_box(tool, "Coluna esquerda", Vector3(0.06, 0.46, 0.08), Vector3(-0.17, 0.04, -0.18), steel)
                _make_box(tool, "Coluna direita", Vector3(0.06, 0.46, 0.08), Vector3(0.17, 0.04, -0.18), steel)
                _make_box(tool, "Travessa superior", Vector3(0.40, 0.07, 0.10), Vector3(0.0, 0.27, -0.18), steel)
                _make_sphere(tool, "Orbe mutável", 0.15, Vector3(0.0, 0.06, -0.25), accent)
                _make_sphere(tool, "Ponto de energia", 0.055, Vector3(0.0, 0.08, -0.36), glow)

        item_models.append(tool)

    for i in range(item_models.size()):
        item_models[i].visible = i == current_tool
