extends Node3D

const WALK_SPEED := 4.5
const JUMP_SPEED := 5.2
const GRAVITY := 14.0
const LOOK_SENSITIVITY := 0.004

var player: CharacterBody3D
var camera: Camera3D
var view_model: Node3D
var pistol_model: Node3D
var knife_model: Node3D
var hud: Control
var hud_layer: CanvasLayer
var joystick: ColorRect
var joystick_knob: ColorRect
var status_label: Label
var hint_label: Label
var weapon_button: Button

var move_input := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0
var look_touch_id := -1
var current_weapon := 0
var total_hits := 0
var action_cooldown := 0.0
var weapon_kick := 0.0
var npcs: Array[Dictionary] = []


func _ready() -> void:
	_build_world()
	_build_player()
	_build_npcs()
	_build_hud()
	_update_weapon_display()


func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.48, 0.64, 0.70)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.78, 0.84, 0.88)
	environment.ambient_light_energy = 0.75
	world_env.environment = environment
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

	var floor_body := StaticBody3D.new()
	floor_body.name = "Chao pequeno"
	floor_body.position = Vector3(0.0, -0.22, 0.0)
	add_child(floor_body)
	var floor_mesh := MeshInstance3D.new()
	var floor_box := BoxMesh.new()
	floor_box.size = Vector3(14.0, 0.44, 14.0)
	floor_mesh.mesh = floor_box
	floor_mesh.material_override = _material(Color(0.23, 0.31, 0.29))
	floor_body.add_child(floor_mesh)
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(14.0, 0.44, 14.0)
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)

	_add_world_box("Borda norte", Vector3(14.2, 0.22, 0.18), Vector3(0.0, 0.10, -7.05), Color(0.20, 0.55, 0.58))
	_add_world_box("Borda sul", Vector3(14.2, 0.22, 0.18), Vector3(0.0, 0.10, 7.05), Color(0.20, 0.55, 0.58))
	_add_world_box("Borda leste", Vector3(0.18, 0.22, 14.2), Vector3(7.05, 0.10, 0.0), Color(0.20, 0.55, 0.58))
	_add_world_box("Borda oeste", Vector3(0.18, 0.22, 14.2), Vector3(-7.05, 0.10, 0.0), Color(0.20, 0.55, 0.58))
	for x in [-6.35, 6.35]:
		for z in [-6.35, 6.35]:
			_add_world_box("Marcador", Vector3(0.34, 0.16, 0.34), Vector3(x, 0.04, z), Color(0.92, 0.66, 0.22))


func _add_world_box(label: String, box_size: Vector3, box_position: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = box_position
	add_child(body)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = box_size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _material(color)
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	collision.shape = shape
	body.add_child(collision)


func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Jogador"
	player.position = Vector3(0.0, 0.0, 4.5)
	add_child(player)

	var capsule := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.34
	capsule_shape.height = 1.72
	capsule.shape = capsule_shape
	capsule.position.y = 0.86
	player.add_child(capsule)

	camera = Camera3D.new()
	camera.name = "Camera em primeira pessoa"
	camera.position = Vector3(0.0, 1.52, 0.0)
	camera.current = true
	camera.fov = 76.0
	player.add_child(camera)

	view_model = Node3D.new()
	view_model.name = "Bracos e equipamentos"
	camera.add_child(view_model)
	_build_blocky_arms()
	_build_weapons()


func _build_blocky_arms() -> void:
	var skin := _material(Color(0.70, 0.48, 0.34))
	var sleeve := _material(Color(0.18, 0.30, 0.42))
	var glove := _material(Color(0.80, 0.65, 0.48))
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "Braco esquerdo" if side < 0.0 else "Braco direito"
		arm.position = Vector3(side * 0.43, -0.42, -0.62)
		arm.rotation_degrees.z = side * -13.0
		view_model.add_child(arm)
		_make_box(arm, "Manga", Vector3(0.25, 0.27, 0.43), Vector3(0.0, -0.02, 0.10), sleeve)
		_make_box(arm, "Antebraco", Vector3(0.22, 0.22, 0.37), Vector3(0.0, 0.03, -0.25), skin)
		_make_box(arm, "Punho", Vector3(0.23, 0.15, 0.14), Vector3(0.0, 0.02, -0.46), glove)
		_make_box(arm, "Palma da mao", Vector3(0.28, 0.16, 0.21), Vector3(0.0, -0.01, -0.58), glove)
		for finger in range(4):
			var finger_x := -0.105 + float(finger) * 0.07
			_make_box(arm, "Dedo %d" % (finger + 1), Vector3(0.052, 0.075, 0.16), Vector3(finger_x, -0.035, -0.745), glove)
		_make_box(arm, "Polegar", Vector3(0.075, 0.075, 0.15), Vector3(side * -0.17, 0.015, -0.61), glove, Vector3(0.0, 0.0, side * 22.0))


func _build_weapons() -> void:
	pistol_model = Node3D.new()
	pistol_model.name = "Pistola arcade"
	pistol_model.position = Vector3(0.34, -0.29, -0.92)
	view_model.add_child(pistol_model)
	var blue := _material(Color(0.10, 0.42, 0.82), 0.18)
	var dark := _material(Color(0.12, 0.16, 0.20), 0.16)
	var yellow := _material(Color(0.98, 0.72, 0.16), 0.12)
	_make_box(pistol_model, "Corpo quadrado da pistola", Vector3(0.19, 0.15, 0.34), Vector3(0.0, 0.03, 0.0), blue)
	_make_box(pistol_model, "Ponta colorida", Vector3(0.11, 0.09, 0.12), Vector3(0.0, 0.04, -0.22), yellow)
	_make_box(pistol_model, "Cabo", Vector3(0.13, 0.23, 0.14), Vector3(0.0, -0.15, 0.10), dark, Vector3(-12.0, 0.0, 0.0))
	_make_box(pistol_model, "Detalhe lateral", Vector3(0.04, 0.045, 0.18), Vector3(0.115, 0.09, 0.0), yellow)

	knife_model = Node3D.new()
	knife_model.name = "Faca de treino"
	knife_model.position = Vector3(0.34, -0.31, -0.94)
	view_model.add_child(knife_model)
	var orange := _material(Color(0.95, 0.38, 0.10))
	var cyan := _material(Color(0.20, 0.78, 0.83), 0.16)
	_make_box(knife_model, "Cabo laranja", Vector3(0.13, 0.14, 0.22), Vector3(0.0, -0.06, 0.10), orange)
	_make_box(knife_model, "Guarda", Vector3(0.24, 0.08, 0.08), Vector3(0.0, 0.02, -0.02), yellow)
	_make_box(knife_model, "Lamina de treino sem ponta", Vector3(0.11, 0.10, 0.34), Vector3(0.0, 0.06, -0.22), cyan)
	knife_model.visible = false


func _build_npcs() -> void:
	_spawn_npc("NPC 01", Vector3(-2.6, 0.0, -2.0), Color(0.82, 0.32, 0.23))
	_spawn_npc("NPC 02", Vector3(2.6, 0.0, -2.0), Color(0.32, 0.55, 0.85))


func _spawn_npc(label: String, spawn_position: Vector3, body_color: Color) -> void:
	var npc := StaticBody3D.new()
	npc.name = label
	npc.position = spawn_position
	npc.add_to_group("test_targets")
	add_child(npc)
	var body_material := _material(body_color)
	var trim_material := _material(body_color.lightened(0.22))
	var dark_material := _material(Color(0.16, 0.19, 0.22))
	_make_box(npc, "Corpo do NPC", Vector3(0.62, 0.82, 0.38), Vector3(0.0, 1.00, 0.0), body_material)
	_make_box(npc, "Cabeca quadrada", Vector3(0.45, 0.45, 0.42), Vector3(0.0, 1.66, 0.0), trim_material)
	_make_box(npc, "Braco esquerdo", Vector3(0.20, 0.67, 0.24), Vector3(-0.43, 1.00, 0.0), body_material)
	_make_box(npc, "Braco direito", Vector3(0.20, 0.67, 0.24), Vector3(0.43, 1.00, 0.0), body_material)
	_make_box(npc, "Perna esquerda", Vector3(0.23, 0.58, 0.28), Vector3(-0.16, 0.29, 0.0), dark_material)
	_make_box(npc, "Perna direita", Vector3(0.23, 0.58, 0.28), Vector3(0.16, 0.29, 0.0), dark_material)
	_make_box(npc, "Olho esquerdo", Vector3(0.06, 0.06, 0.025), Vector3(-0.10, 1.70, -0.22), dark_material)
	_make_box(npc, "Olho direito", Vector3(0.06, 0.06, 0.025), Vector3(0.10, 1.70, -0.22), dark_material)

	var collision := CollisionShape3D.new()
	var collision_box := BoxShape3D.new()
	collision_box.size = Vector3(0.70, 1.86, 0.48)
	collision.shape = collision_box
	collision.position.y = 0.94
	npc.add_child(collision)

	var name_tag := Label3D.new()
	name_tag.text = label
	name_tag.position = Vector3(0.0, 2.12, 0.0)
	name_tag.font_size = 48
	name_tag.pixel_size = 0.003
	name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_tag.modulate = Color(0.96, 0.97, 0.99)
	npc.add_child(name_tag)

	npcs.append({
		"root": npc,
		"material": body_material,
		"base_color": body_color,
		"flash": 0.0,
		"hits": 0
	})


func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.name = "Camada da interface"
	add_child(hud_layer)
	hud = Control.new()
	hud.name = "Interface de toque"
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_PASS
	hud_layer.add_child(hud)

	var title := Label.new()
	title.position = Vector2(20.0, 16.0)
	title.text = "GOREBOX TEST  |  v0.1"
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	hud.add_child(title)

	status_label = Label.new()
	status_label.position = Vector2(20.0, 48.0)
	status_label.text = "NPCs: 2   |   Acertos: 0   |   Arma: PISTOLA"
	status_label.add_theme_font_size_override("font_size", 17)
	status_label.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	hud.add_child(status_label)

	hint_label = Label.new()
	hint_label.position = Vector2(20.0, 78.0)
	hint_label.text = "Arraste a direita para olhar  •  Joystick para andar"
	hint_label.add_theme_font_size_override("font_size", 14)
	hint_label.add_theme_color_override("font_color", Color(0.88, 0.93, 0.96))
	hud.add_child(hint_label)

	var crosshair := Label.new()
	crosshair.text = "+"
	crosshair.add_theme_font_size_override("font_size", 28)
	crosshair.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.9))
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-8.0, -16.0)
	hud.add_child(crosshair)

	var viewport_size := get_viewport().get_visible_rect().size
	joystick = ColorRect.new()
	joystick.name = "Joystick"
	joystick.position = Vector2(34.0, viewport_size.y - 174.0)
	joystick.size = Vector2(138.0, 138.0)
	joystick.color = Color(0.06, 0.09, 0.12, 0.46)
	joystick.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.add_child(joystick)
	joystick.gui_input.connect(_on_joystick_input)

	joystick_knob = ColorRect.new()
	joystick_knob.position = Vector2(43.0, 43.0)
	joystick_knob.size = Vector2(52.0, 52.0)
	joystick_knob.color = Color(0.72, 0.82, 0.88, 0.78)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick.add_child(joystick_knob)

	_add_hud_button("PULAR", Vector2(viewport_size.x - 160.0, viewport_size.y - 92.0), Vector2(132.0, 62.0), _jump)
	_add_hud_button("AÇÃO", Vector2(viewport_size.x - 310.0, viewport_size.y - 92.0), Vector2(132.0, 62.0), _perform_action)
	weapon_button = _add_hud_button("TROCAR", Vector2(viewport_size.x - 160.0, viewport_size.y - 166.0), Vector2(132.0, 58.0), _switch_weapon)


func _add_hud_button(label_text: String, button_position: Vector2, button_size: Vector2, callback: Callable) -> Button:
	var button := Button.new()
	button.text = label_text
	button.position = button_position
	button.size = button_size
	button.add_theme_font_size_override("font_size", 18)
	button.pressed.connect(callback)
	hud.add_child(button)
	return button


func _on_joystick_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_update_joystick(event.position)
		else:
			move_input = Vector2.ZERO
			_reset_joystick()
	elif event is InputEventScreenDrag:
		_update_joystick(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_update_joystick(event.position)
		else:
			move_input = Vector2.ZERO
			_reset_joystick()
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_update_joystick(event.position)


func _update_joystick(pointer_position: Vector2) -> void:
	var center := joystick.size * 0.5
	var offset := pointer_position - center
	var radius := 43.0
	if offset.length() > radius:
		offset = offset.normalized() * radius
	move_input = Vector2(offset.x / radius, offset.y / radius)
	joystick_knob.position = center + offset - joystick_knob.size * 0.5


func _reset_joystick() -> void:
	joystick_knob.position = joystick.size * 0.5 - joystick_knob.size * 0.5


func _input(event: InputEvent) -> void:
	var screen_size := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x > screen_size.x * 0.43 and event.position.y < screen_size.y - 190.0:
				look_touch_id = event.index
		elif event.index == look_touch_id:
			look_touch_id = -1
	elif event is InputEventScreenDrag:
		if event.index == look_touch_id:
			_rotate_camera(event.relative)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_rotate_camera(event.relative)


func _rotate_camera(relative_motion: Vector2) -> void:
	yaw -= relative_motion.x * LOOK_SENSITIVITY
	pitch = clampf(pitch - relative_motion.y * LOOK_SENSITIVITY, deg_to_rad(-72.0), deg_to_rad(72.0))
	player.rotation.y = yaw
	camera.rotation.x = pitch


func _physics_process(delta: float) -> void:
	if player == null:
		return

	var keyboard_input := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		keyboard_input.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		keyboard_input.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		keyboard_input.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		keyboard_input.y += 1.0
	if keyboard_input.length() > 1.0:
		keyboard_input = keyboard_input.normalized()

	var combined := move_input
	if keyboard_input.length() > 0.05:
		combined = keyboard_input
	var forward := -camera.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var right := camera.global_transform.basis.x
	right.y = 0.0
	right = right.normalized()
	var direction := right * combined.x + forward * -combined.y
	if direction.length() > 1.0:
		direction = direction.normalized()

	player.velocity.x = direction.x * WALK_SPEED
	player.velocity.z = direction.z * WALK_SPEED
	if not player.is_on_floor():
		player.velocity.y -= GRAVITY * delta
	elif player.velocity.y < 0.0:
		player.velocity.y = 0.0
	player.move_and_slide()

	if action_cooldown > 0.0:
		action_cooldown = maxf(0.0, action_cooldown - delta)
	if weapon_kick > 0.0:
		weapon_kick = maxf(0.0, weapon_kick - delta * 5.0)
		view_model.position.y = -weapon_kick * 0.04
	else:
		view_model.position.y = 0.0
	_update_npc_flashes(delta)


func _update_npc_flashes(delta: float) -> void:
	for i in range(npcs.size()):
		var data := npcs[i]
		if float(data["flash"]) > 0.0:
			data["flash"] = maxf(0.0, float(data["flash"]) - delta)
			if float(data["flash"]) <= 0.0:
				var target_material: StandardMaterial3D = data["material"]
				target_material.albedo_color = data["base_color"]
		npcs[i] = data


func _jump() -> void:
	if player != null and player.is_on_floor():
		player.velocity.y = JUMP_SPEED


func _switch_weapon() -> void:
	current_weapon = 1 - current_weapon
	_update_weapon_display()


func _update_weapon_display() -> void:
	if pistol_model == null or knife_model == null:
		return
	pistol_model.visible = current_weapon == 0
	knife_model.visible = current_weapon == 1
	if weapon_button != null:
		weapon_button.text = "USAR FACA" if current_weapon == 0 else "USAR PISTOLA"
	if status_label != null:
		status_label.text = "NPCs: 2   |   Acertos: %d   |   Arma: %s" % [total_hits, "PISTOLA" if current_weapon == 0 else "FACA"]


func _perform_action() -> void:
	if action_cooldown > 0.0:
		return
	action_cooldown = 0.28 if current_weapon == 0 else 0.42
	weapon_kick = 1.0
	var reach := 14.0 if current_weapon == 0 else 2.0
	var origin := camera.global_position
	var destination := origin + (-camera.global_transform.basis.z * reach)
	var query := PhysicsRayQueryParameters3D.create(origin, destination)
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var collider: Object = hit.get("collider")
		if collider is Node and collider.is_in_group("test_targets"):
			_hit_test_target(collider as StaticBody3D)


func _hit_test_target(target: StaticBody3D) -> void:
	total_hits += 1
	for i in range(npcs.size()):
		var data := npcs[i]
		if data["root"] == target:
			data["flash"] = 0.32
			data["hits"] = int(data["hits"]) + 1
			var target_material: StandardMaterial3D = data["material"]
			target_material.albedo_color = Color(1.0, 0.83, 0.24)
			npcs[i] = data
			break
	_update_weapon_display()
	if hint_label != null:
		hint_label.text = "Acerto de teste! NPC marcado: %d" % total_hits


func _make_box(parent: Node3D, label: String, box_size: Vector3, box_position: Vector3, material: Material, box_rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = label
	var mesh := BoxMesh.new()
	mesh.size = box_size
	mesh_instance.mesh = mesh
	mesh_instance.position = box_position
	mesh_instance.rotation_degrees = box_rotation
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)
	return mesh_instance


func _material(color: Color, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.78
	material.metallic = metallic
	return material
