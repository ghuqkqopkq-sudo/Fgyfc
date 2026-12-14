extends Node3D

const WALK_SPEED := 5.0
const JUMP_VELOCITY := 6.5
const ARENA_SIZE := 18.0
const LOOK_SENSITIVITY := 0.004
const PITCH_LIMIT := 1.25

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
var targets: Array[Node3D] = []
var animated_people: Array[Dictionary] = []
var status_label: Label
var equipment_label: Label
var elapsed := 0.0
var camera_pitch := 0.0
var look_touch_id := -1
var last_touch_position := Vector2.ZERO
var flashlight: SpotLight3D

func _ready() -> void:
	_build_world()
	_build_player()
	_build_targets()
	_build_ui()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x > get_viewport().get_visible_rect().size.x * 0.30:
			look_touch_id = event.index
			last_touch_position = event.position
		elif not event.pressed and event.index == look_touch_id:
			look_touch_id = -1
	elif event is InputEventScreenDrag and event.index == look_touch_id:
		var delta := event.position - last_touch_position
		last_touch_position = event.position
		player.rotation.y -= delta.x * LOOK_SENSITIVITY
		camera_pitch = clamp(camera_pitch - delta.y * LOOK_SENSITIVITY, -PITCH_LIMIT, PITCH_LIMIT)
		camera.rotation.x = camera_pitch

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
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

	if scanner_requested:
		_test_scanner()
		scanner_requested = false
	if flashlight_requested:
		_test_flashlight()
		flashlight_requested = false

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.12, 0.15, 0.19)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.76, 0.82)
	environment.ambient_light_energy = 0.8
	env.environment = environment
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_energy = 1.2
	add_child(sun)

	var floor_body := StaticBody3D.new()
	floor_body.name = "ChaoPequeno"
	var floor_mesh := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(ARENA_SIZE, 0.5, ARENA_SIZE)
	floor_mesh.mesh = plane
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.27, 0.31, 0.30)
	floor_mat.roughness = 0.92
	floor_mesh.material_override = floor_mat
	floor_body.add_child(floor_mesh)
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = plane.size
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)
	floor_body.position.y = -0.25
	add_child(floor_body)

func _make_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rounded := false) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.78
	mesh_instance.material_override = mat
	mesh_instance.position = pos
	parent.add_child(mesh_instance)
	return mesh_instance

func _make_sphere(parent: Node3D, radius: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	item.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.55
	item.material_override = mat
	item.position = pos
	parent.add_child(item)
	return item

func _build_detailed_person(parent: Node3D, is_player: bool) -> Dictionary:
	var skin := Color(0.72, 0.51, 0.38) if is_player else Color(0.58, 0.62, 0.67)
	var shirt := Color(0.08, 0.25, 0.48) if is_player else Color(0.43, 0.13, 0.12)
	var pants := Color(0.10, 0.13, 0.18)
	var dark := Color(0.035, 0.045, 0.06)
	var white := Color(0.92, 0.92, 0.86)

	_make_box(parent, Vector3(0.78, 0.82, 0.38), Vector3(0, 1.48, 0), shirt)
	_make_box(parent, Vector3(0.22, 0.34, 0.405), Vector3(0, 1.49, -0.015), Color(0.16, 0.39, 0.62) if is_player else Color(0.62, 0.25, 0.20))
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
	_build_detailed_person(player_model, true)
	_set_layer_recursive(player_model, 2)
	player.position = Vector3(0, 0.1, 4)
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
	flashlight.light_energy = 1.5
	flashlight.spot_range = 9.0
	flashlight.spot_angle = 32.0
	flashlight.visible = true
	camera.add_child(flashlight)
	_make_box(viewmodel, Vector3(0.12, 0.12, 0.34), Vector3(0.28, -0.60, -0.96), Color(0.12, 0.14, 0.16))

func _build_targets() -> void:
	for i in range(2):
		var npc := Node3D.new()
		npc.name = "NPC_%d" % (i + 1)
		var rig := _build_detailed_person(npc, false)
		npc.position = Vector3(-3.5 + i * 7.0, 0.1, -2.5)
		add_child(npc)
		targets.append(npc)
		animated_people.append(rig)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var title := Label.new()
	title.text = "GOREBOX TEST  v0.2"
	title.position = Vector2(20, 14)
	title.add_theme_font_size_override("font_size", 24)
	layer.add_child(title)

	equipment_label = Label.new()
	equipment_label.text = "Ferramenta: LANTERNA"
	equipment_label.position = Vector2(20, 48)
	equipment_label.add_theme_font_size_override("font_size", 18)
	layer.add_child(equipment_label)

	status_label = Label.new()
	status_label.text = "Arraste o lado direito para olhar ao redor"
	status_label.position = Vector2(20, 78)
	status_label.add_theme_font_size_override("font_size", 16)
	layer.add_child(status_label)

	_add_hold_button(layer, "↑", Vector2(95, -175), Vector2(64, 64), "up")
	_add_hold_button(layer, "↓", Vector2(95, -40), Vector2(64, 64), "down")
	_add_hold_button(layer, "←", Vector2(25, -108), Vector2(64, 64), "left")
	_add_hold_button(layer, "→", Vector2(165, -108), Vector2(64, 64), "right")
	_add_action_button(layer, "PULAR", Vector2(-230, -95), Vector2(100, 58), "jump")
	_add_action_button(layer, "USAR", Vector2(-125, -165), Vector2(100, 58), "use")
	_add_action_button(layer, "TROCAR", Vector2(-125, -95), Vector2(100, 58), "swap")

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
			if equipped == "LANTERNA":
				flashlight_requested = true
			else:
				scanner_requested = true
		"swap":
			equipped = "SCANNER" if equipped == "LANTERNA" else "LANTERNA"
			equipment_label.text = "Ferramenta: " + equipped
			flashlight.visible = equipped == "LANTERNA"
			status_label.text = "Ferramenta equipada: " + equipped

func _test_scanner() -> void:
	var target := _nearest_target(9.0)
	if target:
		status_label.text = "Scanner: NPC localizado com sucesso."
		_flash_target(target)
	else:
		status_label.text = "Scanner: nenhum NPC no alcance."

func _test_flashlight() -> void:
	var target := _nearest_target(5.0)
	if target:
		status_label.text = "Lanterna: NPC iluminado."
		_flash_target(target)
	else:
		status_label.text = "Lanterna ligada. Procure os NPCs."

func _nearest_target(max_distance: float) -> Node3D:
	var nearest: Node3D = null
	var best := max_distance
	for target in targets:
		if is_instance_valid(target):
			var distance := player.global_position.distance_to(target.global_position)
			if distance < best:
				best = distance
				nearest = target
	return nearest

func _flash_target(target: Node3D) -> void:
	var body_mesh := target.get_child(0) as MeshInstance3D
	if body_mesh:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.95, 0.75, 0.22)
		body_mesh.material_override = mat
