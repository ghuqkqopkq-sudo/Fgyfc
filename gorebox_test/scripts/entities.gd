extends "res://scripts/world.gd"

func _spawn_npc(kind: int) -> void:
	var safe_kind: int = clampi(kind, 0, NPC_NAMES.size() - 1)
	var npc := NPC_SCENE.instantiate() as CharacterBody3D
	npc.name = NPC_NAMES[safe_kind].capitalize() + " " + str(npcs.size() + 1)
	npc.position = _next_spawn_position()
	world_root.add_child(npc)
	npc.add_to_group("npcs")

	var visual := npc.get_node("Visual") as Node3D
	var body_colors: Array[Color] = [
		Color("#bd8058"), Color("#298f9a"), Color("#566b87"), Color("#55476b"), Color("#6bad46")
	]
	var accent_colors: Array[Color] = [
		Color("#e5b34e"), Color("#7be0d2"), Color("#dce5ef"), Color("#b58ad9"), Color("#b7ee6b")
	]
	var body_mat := _material(body_colors[safe_kind])
	var accent_mat := _material(accent_colors[safe_kind])
	var dark_mat := _material(Color("#1a222b"))
	var eye_mat := _material(Color("#f4f8fb"), 0.04)

	_make_box(visual, "Tronco", Vector3(0.62, 0.76, 0.36), Vector3(0.0, 0.0, 0.0), body_mat)
	_make_box(visual, "Colete", Vector3(0.42, 0.40, 0.045), Vector3(0.0, 0.02, -0.205), accent_mat)
	_make_box(visual, "Cabeça", Vector3(0.46, 0.46, 0.42), Vector3(0.0, 0.63, 0.0), body_mat)
	_make_box(visual, "Olho esquerdo", Vector3(0.07, 0.07, 0.035), Vector3(-0.11, 0.66, -0.22), eye_mat)
	_make_box(visual, "Olho direito", Vector3(0.07, 0.07, 0.035), Vector3(0.11, 0.66, -0.22), eye_mat)
	_make_box(visual, "Sobrancelha", Vector3(0.28, 0.035, 0.045), Vector3(0.0, 0.79, -0.22), dark_mat)

	var arm_pivots: Array[Node3D] = []
	var leg_pivots: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var arm_pivot := Node3D.new()
		arm_pivot.position = Vector3(side * 0.40, 0.29, 0.0)
		visual.add_child(arm_pivot)
		_make_box(arm_pivot, "Braço", Vector3(0.20, 0.48, 0.22), Vector3(0.0, -0.22, 0.0), body_mat)
		_make_box(arm_pivot, "Mão", Vector3(0.20, 0.15, 0.20), Vector3(0.0, -0.49, -0.015), accent_mat)
		arm_pivots.append(arm_pivot)

		var leg_pivot := Node3D.new()
		leg_pivot.position = Vector3(side * 0.16, -0.34, 0.0)
		visual.add_child(leg_pivot)
		_make_box(leg_pivot, "Perna", Vector3(0.23, 0.55, 0.26), Vector3(0.0, -0.27, 0.0), dark_mat)
		_make_box(leg_pivot, "Bota", Vector3(0.25, 0.13, 0.34), Vector3(0.0, -0.54, -0.04), body_mat)
		leg_pivots.append(leg_pivot)

	if safe_kind == 2:
		_make_box(visual, "Capacete do patrulheiro", Vector3(0.55, 0.14, 0.48), Vector3(0.0, 0.90, 0.0), dark_mat)
		_make_box(visual, "Faixa do capacete", Vector3(0.34, 0.06, 0.05), Vector3(0.0, 0.82, -0.25), accent_mat)
	elif safe_kind == 3:
		_make_box(visual, "Capuz sombrio", Vector3(0.54, 0.20, 0.50), Vector3(0.0, 0.84, 0.02), dark_mat)
		_make_box(visual, "Marca brilhante", Vector3(0.24, 0.05, 0.035), Vector3(0.0, 0.65, -0.24), accent_mat)
	elif safe_kind == 4:
		_make_sphere(visual, "Olho brilhante A", 0.07, Vector3(-0.11, 0.66, -0.25), _emissive_material(Color("#9aff53")))
		_make_sphere(visual, "Olho brilhante B", 0.07, Vector3(0.11, 0.66, -0.25), _emissive_material(Color("#9aff53")))

	var label := Label3D.new()
	label.text = NPC_NAMES[safe_kind]
	label.position = Vector3(0.0, 1.95, 0.0)
	label.font_size = 38
	label.pixel_size = 0.0035
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color("#f7fbff")
	npc.add_child(label)

	var data: Dictionary = {
		"root": npc,
		"kind": safe_kind,
		"phase": randf() * TAU,
		"arms": arm_pivots,
		"legs": leg_pivots,
		"body_mat": body_mat,
		"accent_mat": accent_mat,
		"base_color": body_colors[safe_kind],
		"panic_timer": 0.0,
		"stun_timer": 0.0,
		"push_vector": Vector3.ZERO,
		"push_timer": 0.0
	}
	npcs.append(data)
	hint_label.text = "%s colocado no mapa." % NPC_NAMES[safe_kind]
	call("_update_status")


func _next_spawn_position() -> Vector3:
	var slot: int = npcs.size() % 10
	var angle: float = float(slot) * TAU / 10.0
	var radius: float = 5.0 + float(slot % 3) * 1.1
	return Vector3(cos(angle) * radius, 0.0, sin(angle) * radius - 2.0)


func _spawn_vehicle(kind: int) -> void:
	var safe_kind: int = clampi(kind, 0, CAR_NAMES.size() - 1)
	var car := VEHICLE_SCENE.instantiate() as RigidBody3D
	car.name = CAR_NAMES[safe_kind].capitalize() + " " + str(vehicles.size() + 1)
	car.position = Vector3(-5.0 + float(vehicles.size() % 3) * 5.0, 0.60, -6.0 + float(vehicles.size() / 3) * 5.0)
	world_root.add_child(car)
	car.add_to_group("vehicles")
	var visual := car.get_node("Visual") as Node3D
	var body_color := CAR_COLORS[safe_kind]
	var body_mat := _material(body_color, 0.35)
	var window_mat := _material(Color("#8dd4e5"), 0.24)
	var dark_mat := _material(Color("#202b34"), 0.18)
	var trim_mat := _material(Color("#dce5ec"), 0.55)

	var length: float = 3.9 if safe_kind != 3 else 4.6
	var width: float = 1.95 if safe_kind != 5 else 1.8
	_make_box(visual, "Chassi", Vector3(width, 0.62, length), Vector3(0.0, 0.0, 0.0), body_mat)
	_make_box(visual, "Capô", Vector3(width * 0.96, 0.22, 1.05), Vector3(0.0, 0.38, -1.25), body_mat)
	_make_box(visual, "Para-choque dianteiro", Vector3(width + 0.12, 0.17, 0.18), Vector3(0.0, -0.16, -length * 0.52), trim_mat)
	_make_box(visual, "Para-choque traseiro", Vector3(width + 0.12, 0.17, 0.18), Vector3(0.0, -0.16, length * 0.52), trim_mat)

	var cabin_length: float = 1.85 if safe_kind in [0, 2, 4] else 1.55
	var cabin_height: float = 0.85 if safe_kind != 5 else 0.55
	_make_box(visual, "Cabine", Vector3(width * 0.78, cabin_height, cabin_length), Vector3(0.0, 0.70, -0.04), body_mat)
	_make_box(visual, "Para-brisa", Vector3(width * 0.72, 0.53, 0.045), Vector3(0.0, 0.72, -0.82), window_mat, Vector3(-12.0, 0.0, 0.0))
	_make_box(visual, "Vidro traseiro", Vector3(width * 0.70, 0.46, 0.045), Vector3(0.0, 0.72, 0.78), window_mat, Vector3(12.0, 0.0, 0.0))
	_make_box(visual, "Janela esquerda", Vector3(0.045, 0.48, cabin_length * 0.72), Vector3(-width * 0.40, 0.72, -0.03), window_mat)
	_make_box(visual, "Janela direita", Vector3(0.045, 0.48, cabin_length * 0.72), Vector3(width * 0.40, 0.72, -0.03), window_mat)

	if safe_kind == 1:
		_make_box(visual, "Caçamba", Vector3(width * 0.90, 0.48, 1.35), Vector3(0.0, 0.48, 1.28), dark_mat)
	elif safe_kind == 2:
		_make_box(visual, "Faixa da viatura", Vector3(width + 0.02, 0.16, 0.42), Vector3(0.0, 0.18, 0.0), _material(Color("#253b66")))
		_make_box(visual, "Luz azul", Vector3(0.30, 0.14, 0.16), Vector3(-0.20, 1.18, -0.05), _emissive_material(Color("#328cff")))
		_make_box(visual, "Luz vermelha", Vector3(0.30, 0.14, 0.16), Vector3(0.20, 1.18, -0.05), _emissive_material(Color("#ff5656")))
	elif safe_kind == 3:
		_make_box(visual, "Teto da van", Vector3(width * 0.94, 0.14, 1.75), Vector3(0.0, 1.17, 0.02), trim_mat)
	elif safe_kind == 4:
		_make_box(visual, "Aerofólio", Vector3(width * 0.90, 0.10, 0.24), Vector3(0.0, 0.90, 1.55), dark_mat)
	elif safe_kind == 5:
		_make_box(visual, "Gaiola do buggy", Vector3(width * 0.86, 0.10, 0.10), Vector3(0.0, 1.10, 0.0), trim_mat)

	for side in [-1.0, 1.0]:
		for front_back in [-1.0, 1.0]:
			var wheel := MeshInstance3D.new()
			wheel.name = "Roda"
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.42
			wheel_mesh.bottom_radius = 0.42
			wheel_mesh.height = 0.24
			wheel.mesh = wheel_mesh
			wheel.position = Vector3(side * (width * 0.53), -0.18, front_back * (length * 0.34))
			wheel.rotation_degrees.z = 90.0
			wheel.material_override = dark_mat
			visual.add_child(wheel)
			_make_cylinder(visual, "Cubo da roda", 0.16, 0.26, Vector3(side * (width * 0.53), -0.18, front_back * (length * 0.34)), trim_mat, Vector3(0.0, 0.0, 90.0))
		_make_box(visual, "Farol", Vector3(0.36, 0.13, 0.06), Vector3(side * 0.62, 0.18, -length * 0.51), _emissive_material(Color("#fff1be")))

	var name_tag := Label3D.new()
	name_tag.text = CAR_NAMES[safe_kind]
	name_tag.position = Vector3(0.0, 1.48, 0.0)
	name_tag.font_size = 30
	name_tag.pixel_size = 0.003
	name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_tag.modulate = Color("#ffffff")
	car.add_child(name_tag)

	car.body_entered.connect(_on_vehicle_body_entered.bind(car))
	vehicles.append({"root": car, "visual": visual, "kind": safe_kind, "dents": 0, "body_mat": body_mat})
	hint_label.text = "%s criado. Chegue perto e toque em VEÍCULO para dirigir." % CAR_NAMES[safe_kind]
	call("_update_status")


func _on_vehicle_body_entered(body: Node, car: RigidBody3D) -> void:
	if not is_instance_valid(car):
		return
	if car.linear_velocity.length() > 3.0:
		_dent_car(car)


func _dent_car(car: RigidBody3D) -> void:
	for data in vehicles:
		if data["root"] != car:
			continue
		var dents: int = int(data["dents"])
		if dents >= 8:
			return
		var visual: Node3D = data["visual"]
		var side: float = -1.0 if dents % 2 == 0 else 1.0
		var z_pos: float = -1.3 + float(dents % 4) * 0.78
		var dent_mat := _material(Color("#59616a"), 0.25)
		_make_box(visual, "Marca de amassado", Vector3(0.035, 0.28, 0.48), Vector3(side * 0.99, 0.05, z_pos), dent_mat, Vector3(0.0, 0.0, float(dents % 3) * 7.0))
		var body_mesh := visual.get_node_or_null("Chassi") as MeshInstance3D
		if body_mesh != null:
			body_mesh.scale = Vector3(1.0 - float(dents + 1) * 0.008, 1.0, 1.0)
		data["dents"] = dents + 1
		dents_total += 1
		hint_label.text = "Carro com detalhe amassado! Impactos: %d" % int(data["dents"])
		call("_update_status")
		return