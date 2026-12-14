extends Node3D

const WALK_SPEED := 5.0
const JUMP_VELOCITY := 6.5
const ARENA_SIZE := 18.0

var player: CharacterBody3D
var camera: Camera3D
var move_dir := Vector2.ZERO
var jump_requested := false
var scanner_requested := false
var flashlight_requested := false
var equipped := "LANTERNA"
var targets: Array[Node3D] = []
var status_label: Label
var equipment_label: Label

func _ready() -> void:
	_build_world()
	_build_player()
	_build_targets()
	_build_ui()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	if not player.is_on_floor():
		player.velocity.y -= 18.0 * delta
	elif jump_requested:
		player.velocity.y = JUMP_VELOCITY
	jump_requested = false

	var forward := Vector3.FORWARD
	var right := Vector3.RIGHT
	var wish := (right * move_dir.x + forward * move_dir.y).normalized()
	player.velocity.x = wish.x * WALK_SPEED
	player.velocity.z = wish.z * WALK_SPEED
	if wish.length() > 0.1:
		player.rotation.y = atan2(-wish.x, -wish.z)
	player.move_and_slide()
	camera.global_position = player.global_position + Vector3(0, 4.2, 7.0)
	camera.look_at(player.global_position + Vector3(0, 1.0, 0), Vector3.UP)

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
	environment.background_color = Color(0.18, 0.21, 0.24)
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
	floor_mat.albedo_color = Color(0.34, 0.38, 0.34)
	floor_mesh.material_override = floor_mat
	floor_body.add_child(floor_mesh)
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = plane.size
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)
	floor_body.position.y = -0.25
	add_child(floor_body)

func _make_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mesh_instance.material_override = mat
	mesh_instance.position = pos
	parent.add_child(mesh_instance)
	return mesh_instance

func _build_block_person(parent: Node3D, is_player: bool) -> void:
	var skin := Color(0.78, 0.62, 0.48) if is_player else Color(0.66, 0.68, 0.72)
	var shirt := Color(0.12, 0.34, 0.58) if is_player else Color(0.48, 0.20, 0.18)
	var pants := Color(0.12, 0.15, 0.20)
	_make_box(parent, Vector3(0.72, 0.9, 0.38), Vector3(0, 1.45, 0), shirt)
	_make_box(parent, Vector3(0.52, 0.52, 0.52), Vector3(0, 2.18, 0), skin)
	_make_box(parent, Vector3(0.27, 0.72, 0.3), Vector3(-0.48, 1.48, 0), shirt)
	_make_box(parent, Vector3(0.27, 0.72, 0.3), Vector3(0.48, 1.48, 0), shirt)
	_make_box(parent, Vector3(0.3, 0.24, 0.34), Vector3(-0.48, 1.0, 0), skin)
	_make_box(parent, Vector3(0.3, 0.24, 0.34), Vector3(0.48, 1.0, 0), skin)
	_make_box(parent, Vector3(0.3, 0.85, 0.34), Vector3(-0.2, 0.55, 0), pants)
	_make_box(parent, Vector3(0.3, 0.85, 0.34), Vector3(0.2, 0.55, 0), pants)
	# Dedos quadrados simples nas duas mãos.
	for side in [-1.0, 1.0]:
		for finger in range(3):
			_make_box(parent, Vector3(0.075, 0.16, 0.09), Vector3(side * 0.48 + (finger - 1) * 0.09, 0.82, -0.02), skin)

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
	_build_block_person(player, true)
	player.position = Vector3(0, 0.1, 4)
	add_child(player)

	camera = Camera3D.new()
	camera.current = true
	add_child(camera)

func _build_targets() -> void:
	for i in range(2):
		var npc := Node3D.new()
		npc.name = "NPC_%d" % (i + 1)
		_build_block_person(npc, false)
		npc.position = Vector3(-3.5 + i * 7.0, 0.1, -2.5)
		add_child(npc)
		targets.append(npc)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var title := Label.new()
	title.text = "GOREBOX TEST  v0.1"
	title.position = Vector2(20, 14)
	title.add_theme_font_size_override("font_size", 24)
	layer.add_child(title)

	equipment_label = Label.new()
	equipment_label.text = "Ferramenta: LANTERNA"
	equipment_label.position = Vector2(20, 48)
	equipment_label.add_theme_font_size_override("font_size", 18)
	layer.add_child(equipment_label)

	status_label = Label.new()
	status_label.text = "Teste de movimento e interação"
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
		"jump": jump_requested = true
		"use":
			if equipped == "LANTERNA":
				flashlight_requested = true
			else:
				scanner_requested = true
		"swap":
			equipped = "SCANNER" if equipped == "LANTERNA" else "LANTERNA"
			equipment_label.text = "Ferramenta: " + equipped

func _test_scanner() -> void:
	var target := _nearest_target(9.0)
	if target:
		status_label.text = "Scanner: NPC localizado com sucesso."
		_flash_target(target)
	else:
		status_label.text = "Scanner: nenhum NPC no alcance."

func _test_flashlight() -> void:
	var target := _nearest_target(2.2)
	if target:
		status_label.text = "Lanterna: NPC iluminado."
		_flash_target(target)
	else:
		status_label.text = "Lanterna: aproxime-se de um NPC."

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
	var body_mesh := target.get_child(1) as MeshInstance3D
	if body_mesh:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.95, 0.75, 0.22)
		body_mesh.material_override = mat
