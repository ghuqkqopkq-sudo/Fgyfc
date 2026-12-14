extends Node3D

const WALK_SPEED := 5.0
const JUMP_VELOCITY := 6.5
const ARENA_SIZE := 22.0
const LOOK_SENSITIVITY := 0.004
const PITCH_LIMIT := 1.20
const MAX_HEALTH := 100
const REQUIRED_CORES := 3

var player: CharacterBody3D
var camera: Camera3D
var viewmodel: Node3D
var left_leg_pivot: Node3D
var right_leg_pivot: Node3D
var left_arm_pivot: Node3D
var right_arm_pivot: Node3D
var move_dir := Vector2.ZERO
var jump_requested := false
var scanner_requested := false
var flashlight_requested := false
var equipped := "LANTERNA"
var enemies: Array[Dictionary] = []
var objectives: Array[Dictionary] = []
var status_label: Label
var equipment_label: Label
var objective_label: Label
var elapsed := 0.0
var camera_pitch := 0.0
var look_touch_id := -1
var last_touch_position := Vector2.ZERO
var flashlight: SpotLight3D
var pistol_model: Node3D
var shotgun_model: Node3D
var fire_requested := false
var weapon_cooldown := 0.0
var collected_cores := 0
var player_health := MAX_HEALTH
var game_won := false
var exit_marker: Node3D

func _ready() -> void:
	_build_world()
	_build_player()
	_build_enemies()
	_build_objectives()
	_build_ui()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x > get_viewport().get_visible_rect().size.x * 0.30:
			look_touch_id = event.index
			last_touch_position = event.position
		elif not event.pressed and event.index == look_touch_id:
			look_touch_id = -1
	elif event is InputEventScreenDrag and event.index == look_touch_id and is_instance_valid(player):
		var delta := event.position - last_touch_position
		last_touch_position = event.position
		player.rotation.y -= delta.x * LOOK_SENSITIVITY
		camera_pitch = clamp(camera_pitch - delta.y * LOOK_SENSITIVITY, -PITCH_LIMIT, PITCH_LIMIT)
		camera.rotation.x = camera_pitch

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or game_won:
		return
	elapsed += delta
	if not player.is_on_floor():
		player.velocity.y -= 18.0 * delta
	elif jump_requested:
		player.velocity.y = JUMP_VELOCITY
	jump_requested = false

	var forward := -player.global_transform.basis.z
	var right := player.global_transform.basis.x
	var wish := (right * move_dir.x + forward * -move_dir.y).normalized()
	player.velocity.x = wish.x * WALK_SPEED
	player.velocity.z = wish.z * WALK_SPEED
	player.move_and_slide()

	var moving := Vector2(player.velocity.x, player.velocity.z).length() > 0.25
	var swing := sin(elapsed * 9.0) * 0.62 if moving and player.is_on_floor() else 0.0
	viewmodel.position.y = sin(elapsed * 18.0) * 0.012 if moving and player.is_on_floor() else 0.0
	left_leg_pivot.rotation.x = swing
	right_leg_pivot.rotation.x = -swing
	left_arm_pivot.rotation.x = -swing * 0.75
	right_arm_pivot.rotation.x = swing * 0.75

	_update_enemies(delta)
	_update_objectives(delta)
	weapon_cooldown = maxf(0.0, weapon_cooldown - delta)
	if fire_requested:
		_fire_equipped_weapon()
		fire_requested = false
	if scanner_requested:
		_test_scanner()
		scanner_requested = false
	if flashlight_requested:
		_test_flashlight()
		flashlight_requested = false
	_refresh_ui()

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.055, 0.075, 0.105)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.61, 0.72)
	environment.ambient_light_energy = 0.62
	env.environment = environment
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 0.75
	add_child(sun)

	var floor_body := StaticBody3D.new()
	floor_body.name = "Arena"
	var floor_mesh := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(ARENA_SIZE, 0.5, ARENA_SIZE)
	floor_mesh.mesh = plane
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.105, 0.13, 0.16)
	floor_mat.roughness = 0.95
	floor_mesh.material_override = floor_mat
	floor_body.add_child(floor_mesh)
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = plane.size
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)
	floor_body.position.y = -0.25
	add_child(floor_body)

	_add_wall(Vector3(0, 1.4, -11.15), Vector3(22.5, 2.8, 0.3))
	_add_wall(Vector3(0, 1.4, 11.15), Vector3(22.5, 2.8, 0.3))
	_add_wall(Vector3(-11.15, 1.4, 0), Vector3(0.3, 2.8, 22.5))
	_add_wall(Vector3(11.15, 1.4, 0), Vector3(0.3, 2.8, 22.5))

	# Coberturas simples para quebrar a arena vazia.
	_add_wall(Vector3(-3.5, 0.65, 1.0), Vector3(2.2, 1.3, 1.0), Color(0.19, 0.23, 0.27))
	_add_wall(Vector3(3.5, 0.65, -3.0), Vector3(2.2, 1.3, 1.0), Color(0.19, 0.23, 0.27))
	_add_wall(Vector3(0, 0.55, 3.0), Vector3(1.8, 1.1, 1.2), Color(0.16, 0.20, 0.23))

func _add_wall(pos: Vector3, size_value: Vector3, color_value: Color = Color(0.16, 0.19, 0.23)) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size_value
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color_value
	mat.roughness = 0.88
	mesh.material_override = mat
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size_value
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _make_box(parent: Node3D, size_value: Vector3, pos: Vector3, color_value: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size_value
	mesh_instance.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color_value
	mat.roughness = 0.78
	mesh_instance.material_override = mat
	mesh_instance.position = pos
	parent.add_child(mesh_instance)
	return mesh_instance

func _make_sphere(parent: Node3D, radius: float, pos: Vector3, color_value: Color) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	item.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color_value
	mat.roughness = 0.35
	mat.emission_enabled = true
	mat.emission = color_value
	item.material_override = mat
	item.position = pos
	parent.add_child(item)
	return item

func _build_detailed_person(parent: Node3D, is_player: bool, shirt_override: Color = Color(0.43, 0.13, 0.12)) -> Dictionary:
	var skin := Color(0.72, 0.51, 0.38) if is_player else Color(0.52, 0.55, 0.60)
	var shirt := Color(0.08, 0.25, 0.48) if is_player else shirt_override
	var pants := Color(0.075, 0.09, 0.13)
	var dark := Color(0.025, 0.035, 0.05)
	var white := Color(0.92, 0.92, 0.86)

	_make_box(parent, Vector3(0.78, 0.82, 0.38), Vector3(0, 1.48, 0), shirt)
	_make_box(parent, Vector3(0.22, 0.34, 0.405), Vector3(0, 1.49, -0.015), Color(0.16, 0.39, 0.62) if is_player else shirt.lightened(0.22))
	_make_box(parent, Vector3(0.22, 0.20, 0.24), Vector3(0, 1.99, 0), skin)
	_make_box(parent, Vector3(0.58, 0.58, 0.53), Vector3(0, 2.38, 0), skin)
	_make_box(parent, Vector3(0.62, 0.16, 0.56), Vector3(0, 2.70, 0), dark)
	_make_box(parent, Vector3(0.16, 0.11, 0.035), Vector3(-0.14, 2.43, -0.275), white)
	_make_box(parent, Vector3(0.16, 0.11, 0.035), Vector3(0.14, 2.43, -0.275), white)
	_make_box(parent, Vector3(0.065, 0.075, 0.025), Vector3(-0.14, 2.43, -0.30), dark)
	_make_box(parent, Vector3(0.065, 0.075, 0.025), Vector3(0.14, 2.43, -0.30), dark)
	_make_box(parent, Vector3(0.12, 0.035, 0.025), Vector3(0, 2.25, -0.29), dark)

	var left_arm := Node3D.new()
	left_arm.position = Vector3(-0.48, 1.82, 0)
	parent.add_child(left_arm)
	_make_box(left_arm, Vector3(0.25, 0.62, 0.29), Vector3(0, -0.30, 0), shirt)
	_make_box(left_arm, Vector3(0.22, 0.22, 0.24), Vector3(0, -0.70, -0.015), skin)
	for i in range(4):
		_make_box(left_arm, Vector3(0.045, 0.14, 0.07), Vector3(-0.075 + i * 0.05, -0.84, -0.04), skin)
	_make_box(left_arm, Vector3(0.07, 0.14, 0.08), Vector3(0.15, -0.72, -0.03), skin)

	var right_arm := Node3D.new()
	right_arm.position = Vector3(0.48, 1.82, 0)
	parent.add_child(right_arm)
	_make_box(right_arm, Vector3(0.25, 0.62, 0.29), Vector3(0, -0.30, 0), shirt)
	_make_box(right_arm, Vector3(0.22, 0.22, 0.24), Vector3(0, -0.70, -0.015), skin)
	for i in range(4):
		_make_box(right_arm, Vector3(0.045, 0.14, 0.07), Vector3(-0.075 + i * 0.05, -0.84, -0.04), skin)
	_make_box(right_arm, Vector3(0.07, 0.14, 0.08), Vector3(-0.15, -0.72, -0.03), skin)

	var left_leg := Node3D.new()
	left_leg.position = Vector3(-0.20, 1.08, 0)
	parent.add_child(left_leg)
	_make_box(left_leg, Vector3(0.29, 0.72, 0.32), Vector3(0, -0.36, 0), pants)
	_make_box(left_leg, Vector3(0.34, 0.18, 0.48), Vector3(0, -0.77, -0.07), dark)
	var right_leg := Node3D.new()
	right_leg.position = Vector3(0.20, 1.08, 0)
	parent.add_child(right_leg)
	_make_box(right_leg, Vector3(0.29, 0.72, 0.32), Vector3(0, -0.36, 0), pants)
	_make_box(right_leg, Vector3(0.34, 0.18, 0.48), Vector3(0, -0.77, -0.07), dark)

	return {"left_leg": left_leg, "right_leg": right_leg, "left_arm": left_arm, "right_arm": right_arm}

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Jogador"
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 2.5
	collision.shape = capsule
	collision.position.y = 1.25
	player.add_child(collision)

	var player_model := Node3D.new()
	player_model.name = "ModeloDoJogador"
	player.add_child(player_model)
	var rig := _build_detailed_person(player_model, true)
	left_leg_pivot = rig["left_leg"]
	right_leg_pivot = rig["right_leg"]
	left_arm_pivot = rig["left_arm"]
	right_arm_pivot = rig["right_arm"]
	_set_layer_recursive(player_model, 2)
	player.position = Vector3(0, 0.1, 7)
	add_child(player)

	camera = Camera3D.new()
	camera.name = "CameraPrimeiraPessoa"
	camera.current = true
	camera.position = Vector3(0, 1.67, 0)
	camera.cull_mask = 1
	player.add_child(camera)
	_build_viewmodel()

func _set_layer_recursive(node: Node, layer: int) -> void:
	if node is VisualInstance3D:
		node.layers = layer
	for child in node.get_children():
		_set_layer_recursive(child, layer)

func _build_viewmodel() -> void:
	viewmodel = Node3D.new()
	viewmodel.name = "BracosEmPrimeiraPessoa"
	camera.add_child(viewmodel)
	var skin := Color(0.72, 0.51, 0.38)
	var sleeve := Color(0.08, 0.25, 0.48)
	_make_box(viewmodel, Vector3(0.22, 0.48, 0.22), Vector3(-0.40, -0.42, -0.72), sleeve)
	_make_box(viewmodel, Vector3(0.19, 0.20, 0.20), Vector3(-0.40, -0.70, -0.78), skin)
	_make_box(viewmodel, Vector3(0.22, 0.48, 0.22), Vector3(0.40, -0.42, -0.72), sleeve)
	_make_box(viewmodel, Vector3(0.19, 0.20, 0.20), Vector3(0.40, -0.70, -0.78), skin)
	for side in [-1.0, 1.0]:
		for finger in range(4):
			_make_box(viewmodel, Vector3(0.045, 0.12, 0.055), Vector3(side * 0.40 + (finger - 1.5) * 0.045, -0.84, -0.83), skin)
	flashlight = SpotLight3D.new()
	flashlight.position = Vector3(0.28, -0.55, -0.95)
	flashlight.rotation.x = deg_to_rad(-4)
	flashlight.light_color = Color(1.0, 0.91, 0.72)
	flashlight.light_energy = 1.8
	flashlight.spot_range = 10.0
	flashlight.spot_angle = 32.0
	flashlight.visible = true
	camera.add_child(flashlight)
	_make_box(viewmodel, Vector3(0.12, 0.12, 0.34), Vector3(0.28, -0.60, -0.96), Color(0.12, 0.14, 0.16))
	_build_weapon_models()

func _build_weapon_models() -> void:
	pistol_model = Node3D.new()
	pistol_model.name = "ModeloPistola"
	viewmodel.add_child(pistol_model)
	_make_box(pistol_model, Vector3(0.16, 0.20, 0.42), Vector3(0.28, -0.48, -1.02), Color(0.10, 0.12, 0.15))
	_make_box(pistol_model, Vector3(0.13, 0.25, 0.16), Vector3(0.28, -0.67, -0.91), Color(0.055, 0.065, 0.075))
	_make_box(pistol_model, Vector3(0.19, 0.055, 0.30), Vector3(0.28, -0.36, -1.06), Color(0.24, 0.27, 0.30))
	shotgun_model = Node3D.new()
	shotgun_model.name = "ModeloEspingarda"
	viewmodel.add_child(shotgun_model)
	_make_box(shotgun_model, Vector3(0.20, 0.22, 0.92), Vector3(0.28, -0.46, -1.25), Color(0.11, 0.13, 0.15))
	_make_box(shotgun_model, Vector3(0.17, 0.25, 0.24), Vector3(0.28, -0.67, -0.94), Color(0.075, 0.085, 0.095))
	_make_box(shotgun_model, Vector3(0.24, 0.16, 0.38), Vector3(0.28, -0.43, -0.76), Color(0.25, 0.16, 0.09))
	_make_box(shotgun_model, Vector3(0.12, 0.12, 0.58), Vector3(0.28, -0.39, -1.78), Color(0.07, 0.08, 0.09))
	shotgun_model.visible = false

func _fire_equipped_weapon() -> void:
	if weapon_cooldown > 0.0:
		return
	var is_shotgun := equipped == "ESPINGARDA 12"
	weapon_cooldown = 0.72 if is_shotgun else 0.28
	var forward := -camera.global_transform.basis.z
	var origin := camera.global_position
	var hit_count := 0
	for i in range(enemies.size()):
		var data: Dictionary = enemies[i]
		var body: CharacterBody3D = data["body"]
		if not is_instance_valid(body) or bool(data.get("defeated", false)):
			continue
		var offset := body.global_position + Vector3(0, 1.35, 0) - origin
		var distance := offset.length()
		if distance > (13.0 if is_shotgun else 22.0):
			continue
		if forward.dot(offset.normalized()) < (0.86 if is_shotgun else 0.94):
			continue
		data["health"] = maxi(0, int(data["health"]) - (55 if is_shotgun else 35))
		data["stun"] = maxf(float(data["stun"]), 0.45)
		if int(data["health"]) <= 0:
			body.queue_free()
			data["defeated"] = true
		enemies[i] = data
		hit_count += 1
	if hit_count > 0:
		status_label.text = "Acertou %d inimigo(s)!" % hit_count
	else:
		status_label.text = "Disparo: nenhum inimigo atingido."

func _build_enemies() -> void:
	_create_enemy("RASTREADOR", Vector3(-5.5, 0.1, -4.0), Color(0.55, 0.12, 0.10), true)
	_create_enemy("SENTINELA", Vector3(5.5, 0.1, -4.0), Color(0.16, 0.26, 0.54), false)

func _create_enemy(kind: String, spawn: Vector3, shirt_color: Color, is_hunter: bool) -> void:
	var enemy := CharacterBody3D.new()
	enemy.name = kind
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 2.5
	collision.shape = capsule
	collision.position.y = 1.25
	enemy.add_child(collision)

	var model := Node3D.new()
	model.name = "Modelo_" + kind
	enemy.add_child(model)
	var rig := _build_detailed_person(model, false, shirt_color)
	if is_hunter:
		_make_box(model, Vector3(0.18, 0.13, 0.18), Vector3(-0.22, 2.78, 0), Color(0.72, 0.12, 0.08))
		_make_box(model, Vector3(0.18, 0.13, 0.18), Vector3(0.22, 2.78, 0), Color(0.72, 0.12, 0.08))
	else:
		_make_sphere(model, 0.18, Vector3(0, 2.98, 0), Color(0.16, 0.62, 1.0))
		_make_box(model, Vector3(0.48, 0.16, 0.12), Vector3(0, 1.75, -0.24), Color(0.16, 0.62, 1.0))
	enemy.position = spawn
	add_child(enemy)

	var patrol_points: Array[Vector3] = [
		spawn + Vector3(-2.0, 0, 0),
		spawn + Vector3(2.0, 0, 1.5),
		spawn + Vector3(0, 0, 2.5)
	]
	enemies.append({
		"body": enemy,
		"kind": kind,
		"rig": rig,
		"patrol": patrol_points,
		"patrol_index": 0,
		"stun": 0.0,
		"hit_cooldown": 0.0,
		"phase": float(enemies.size()) * 2.0,
		"health": 100
	})

func _update_enemies(delta: float) -> void:
	for i in range(enemies.size()):
		var data: Dictionary = enemies[i]
		var body: CharacterBody3D = data["body"]
		if not is_instance_valid(body):
			continue
		data["stun"] = maxf(0.0, float(data["stun"]) - delta)
		data["hit_cooldown"] = maxf(0.0, float(data["hit_cooldown"]) - delta)
		if not body.is_on_floor():
			body.velocity.y -= 18.0 * delta
		else:
			body.velocity.y = 0.0

		var to_player := player.global_position - body.global_position
		to_player.y = 0.0
		var distance := to_player.length()
		var direction := Vector3.ZERO
		var speed := 0.0
		if float(data["stun"]) > 0.0:
			speed = 0.0
		elif data["kind"] == "RASTREADOR":
			if distance < 10.0:
				direction = to_player.normalized()
				speed = 3.8
			else:
				direction = _patrol_direction(data, body)
				speed = 1.5
		else:
			if distance < 6.0:
				direction = to_player.normalized()
				speed = 2.0
			else:
				direction = _patrol_direction(data, body)
				speed = 0.75

		body.velocity.x = direction.x * speed
		body.velocity.z = direction.z * speed
		if direction.length() > 0.05:
			body.look_at(body.global_position + Vector3(direction.x, 0.0, direction.z), Vector3.UP)
		body.move_and_slide()

		var rig: Dictionary = data["rig"]
		var swing := sin(elapsed * (10.0 if data["kind"] == "RASTREADOR" else 6.0) + float(data["phase"])) * (0.5 if speed > 0.1 else 0.0)
		(rig["left_leg"] as Node3D).rotation.x = swing
		(rig["right_leg"] as Node3D).rotation.x = -swing
		(rig["left_arm"] as Node3D).rotation.x = -swing * 0.7
		(rig["right_arm"] as Node3D).rotation.x = swing * 0.7

		if distance < 1.35 and float(data["hit_cooldown"]) <= 0.0:
			_enemy_tags_player(body, data)
			data["hit_cooldown"] = 1.35
		enemies[i] = data

func _patrol_direction(data: Dictionary, body: CharacterBody3D) -> Vector3:
	var points: Array = data["patrol"]
	var index := int(data["patrol_index"])
	var destination: Vector3 = points[index]
	var offset := destination - body.global_position
	offset.y = 0.0
	if offset.length() < 0.65:
		index = (index + 1) % points.size()
		data["patrol_index"] = index
		destination = points[index]
		offset = destination - body.global_position
		offset.y = 0.0
	return offset.normalized()

func _enemy_tags_player(body: CharacterBody3D, data: Dictionary) -> void:
	player_health = maxi(0, player_health - 15)
	var push := player.global_position - body.global_position
	push.y = 0.0
	if push.length() < 0.01:
		push = Vector3.FORWARD
	push = push.normalized()
	player.velocity.x = push.x * 5.0
	player.velocity.z = push.z * 5.0
	status_label.text = "O " + str(data["kind"]) + " te alcançou! Afaste-se."
	if player_health <= 0:
		player_health = MAX_HEALTH
		player.global_position = Vector3(0, 0.1, 7)
		player.velocity = Vector3.ZERO
		status_label.text = "Você voltou ao ponto inicial. Tente outra rota."

func _build_objectives() -> void:
	_add_core(Vector3(-6.0, 0.0, 0.0), Color(0.20, 0.85, 1.0))
	_add_core(Vector3(6.0, 0.0, 0.0), Color(1.0, 0.70, 0.18))
	_add_core(Vector3(0.0, 0.0, -6.5), Color(0.55, 1.0, 0.38))

	exit_marker = Node3D.new()
	exit_marker.name = "PortaoDeSaida"
	exit_marker.position = Vector3(0, 0, -9.0)
	add_child(exit_marker)
	_make_box(exit_marker, Vector3(2.2, 2.7, 0.18), Vector3(0, 1.35, 0), Color(0.22, 0.28, 0.31))
	_make_box(exit_marker, Vector3(1.45, 2.05, 0.22), Vector3(0, 1.32, -0.04), Color(0.06, 0.11, 0.14))

func _add_core(pos: Vector3, color_value: Color) -> void:
	var node := Node3D.new()
	node.position = pos
	add_child(node)
	_make_sphere(node, 0.30, Vector3(0, 1.0, 0), color_value)
	_make_box(node, Vector3(0.12, 0.55, 0.12), Vector3(0, 0.38, 0), color_value.darkened(0.3))
	objectives.append({"node": node, "collected": false})

func _update_objectives(delta: float) -> void:
	for i in range(objectives.size()):
		var data: Dictionary = objectives[i]
		if bool(data["collected"]):
			continue
		var node: Node3D = data["node"]
		node.rotation.y += delta * 1.4
		if player.global_position.distance_to(node.global_position + Vector3(0, 1.0, 0)) < 1.45:
			data["collected"] = true
			node.queue_free()
			collected_cores += 1
			objectives[i] = data
			status_label.text = "Núcleo coletado: %d/%d" % [collected_cores, REQUIRED_CORES]

	var exit_distance := player.global_position.distance_to(exit_marker.global_position)
	if collected_cores >= REQUIRED_CORES and exit_distance < 2.4:
		game_won = true
		status_label.text = "MISSÃO CONCLUÍDA! Você encontrou a saída."
		_make_box(exit_marker, Vector3(1.1, 1.8, 0.25), Vector3(0, 1.25, -0.18), Color(0.1, 0.85, 0.38))
	elif exit_distance < 2.4 and collected_cores < REQUIRED_CORES:
		status_label.text = "Saída bloqueada: encontre os 3 núcleos."

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var title := Label.new()
	title.text = "GOREBOX TEST  v0.4"
	title.position = Vector2(20, 14)
	title.add_theme_font_size_override("font_size", 24)
	layer.add_child(title)

	equipment_label = Label.new()
	equipment_label.text = "Arma: PISTOLA"
	equipment_label.position = Vector2(20, 48)
	equipment_label.add_theme_font_size_override("font_size", 18)
	layer.add_child(equipment_label)

	objective_label = Label.new()
	objective_label.position = Vector2(20, 76)
	objective_label.add_theme_font_size_override("font_size", 18)
	layer.add_child(objective_label)

	status_label = Label.new()
	status_label.text = "Colete 3 núcleos e encontre a saída."
	status_label.position = Vector2(20, 106)
	status_label.add_theme_font_size_override("font_size", 16)
	layer.add_child(status_label)

	_add_hold_button(layer, "↑", Vector2(95, -175), Vector2(64, 64), "up")
	_add_hold_button(layer, "↓", Vector2(95, -40), Vector2(64, 64), "down")
	_add_hold_button(layer, "←", Vector2(25, -108), Vector2(64, 64), "left")
	_add_hold_button(layer, "→", Vector2(165, -108), Vector2(64, 64), "right")
	_add_action_button(layer, "PULAR", Vector2(-230, -95), Vector2(100, 58), "jump")
	_add_action_button(layer, "USAR", Vector2(-125, -165), Vector2(100, 58), "use")
	_add_action_button(layer, "TROCAR ARMA", Vector2(-125, -95), Vector2(112, 58), "swap")
	_add_action_button(layer, "ATIRAR", Vector2(-245, -165), Vector2(105, 58), "fire")

func _refresh_ui() -> void:
	if is_instance_valid(objective_label):
		objective_label.text = "VIDA: %d   NÚCLEOS: %d/%d" % [player_health, collected_cores, REQUIRED_CORES]

func _add_hold_button(layer: CanvasLayer, text_value: String, offset: Vector2, size_value: Vector2, direction: String) -> void:
	var button := Button.new()
	button.text = text_value
	button.size = size_value
	button.anchor_left = 0.0
	button.anchor_top = 1.0
	button.anchor_right = 0.0
	button.anchor_bottom = 1.0
	button.position = Vector2(18, -18) + offset
	button.add_theme_font_size_override("font_size", 26)
	layer.add_child(button)
	button.button_down.connect(func(): _set_direction(direction, true))
	button.button_up.connect(func(): _set_direction(direction, false))

func _set_direction(direction: String, pressed: bool) -> void:
	match direction:
		"up": move_dir.y = -1.0 if pressed else 0.0
		"down": move_dir.y = 1.0 if pressed else 0.0
		"left": move_dir.x = -1.0 if pressed else 0.0
		"right": move_dir.x = 1.0 if pressed else 0.0

func _add_action_button(layer: CanvasLayer, text_value: String, offset: Vector2, size_value: Vector2, action: String) -> void:
	var button := Button.new()
	button.text = text_value
	button.size = size_value
	button.anchor_left = 1.0
	button.anchor_top = 1.0
	button.anchor_right = 1.0
	button.anchor_bottom = 1.0
	button.position = offset
	button.add_theme_font_size_override("font_size", 16)
	layer.add_child(button)
	button.pressed.connect(func(): _action(action))

func _action(action: String) -> void:
	match action:
		"jump":
			jump_requested = true
		"use":
			flashlight_requested = true
		"fire":
			fire_requested = true
		"swap":
			equipped = "ESPINGARDA 12" if equipped == "PISTOLA" else "PISTOLA"
			pistol_model.visible = equipped == "PISTOLA"
			shotgun_model.visible = equipped == "ESPINGARDA 12"
			equipment_label.text = "Arma: " + equipped
			status_label.text = "Arma equipada: " + equipped

func _test_scanner() -> void:
	var index := _nearest_enemy_index(12.0)
	if index >= 0:
		var data: Dictionary = enemies[index]
		data["stun"] = maxf(float(data["stun"]), 2.5)
		enemies[index] = data
		_tint_enemy(data["body"] as Node3D, Color(0.25, 0.78, 1.0))
		status_label.text = "Scanner: %s detectado e pausado por um instante." % str(data["kind"])
	else:
		status_label.text = "Scanner: nenhum inimigo detectado por perto."

func _test_flashlight() -> void:
	flashlight.visible = true
	var index := _nearest_enemy_index(8.0)
	if index >= 0:
		var data: Dictionary = enemies[index]
		data["stun"] = maxf(float(data["stun"]), 1.25)
		enemies[index] = data
		_tint_enemy(data["body"] as Node3D, Color(1.0, 0.82, 0.32))
		status_label.text = "Lanterna: inimigo atordoado por um instante."
	else:
		status_label.text = "Lanterna ligada. Use-a para iluminar a arena."

func _nearest_enemy_index(max_distance: float) -> int:
	var nearest_index := -1
	var best := max_distance
	for i in range(enemies.size()):
		var body: Node3D = enemies[i]["body"]
		if not is_instance_valid(body):
			continue
		var distance := player.global_position.distance_to(body.global_position)
		if distance < best:
			best = distance
			nearest_index = i
	return nearest_index

func _tint_enemy(body: Node3D, color_value: Color) -> void:
	var model := body.get_node_or_null("Modelo_" + body.name)
	if model == null:
		return
	if model.get_child_count() > 0 and model.get_child(0) is MeshInstance3D:
		var mesh := model.get_child(0) as MeshInstance3D
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color_value
		mat.roughness = 0.65
		mesh.material_override = mat
