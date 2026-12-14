extends Node3D

const WALK_SPEED := 4.5
const JUMP_SPEED := 5.2
const GRAVITY := 14.0
const LOOK_SENSITIVITY := 0.004
const WEAPON_NAMES := ["BLASTER ARCADE", "ESCOPETA DE PULSO", "FACA DE TREINO", "FACAO DE TREINO"]

var player: CharacterBody3D
var camera: Camera3D
var view_model: Node3D
var weapon_models: Array[Node3D] = []
var hud: Control
var hud_layer: CanvasLayer
var joystick: ColorRect
var joystick_knob: ColorRect
var status_label: Label
var hint_label: Label
var weapon_button: Button
var menu_panel: PanelContainer
var status_panel: PanelContainer
var player_bar: ProgressBar
var npc_count_label: Label

var move_input := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0
var look_touch_id := -1
var current_weapon := 0
var total_hits := 0
var action_cooldown := 0.0
var clock := 0.0
var player_integrity := 100.0
var npcs: Array[Dictionary] = []


func _ready() -> void:
	_build_world()
	_build_player()
	_build_npcs()
	_build_hud()
	_update_weapon_display()
	_update_status()


func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.42, 0.58, 0.66)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.82, 0.88, 0.92)
	environment.ambient_light_energy = 0.85
	world_env.environment = environment
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)

	var floor_body := StaticBody3D.new()
	floor_body.name = "Chao de teste"
	floor_body.position = Vector3(0.0, -0.22, 0.0)
	add_child(floor_body)
	var floor_mesh := MeshInstance3D.new()
	var floor_box := BoxMesh.new()
	floor_box.size = Vector3(14.0, 0.44, 14.0)
	floor_mesh.mesh = floor_box
	floor_mesh.material_override = _material(Color(0.22, 0.29, 0.28), 0.0)
	floor_body.add_child(floor_mesh)
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(14.0, 0.44, 14.0)
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)

	_add_world_box("Borda norte", Vector3(14.2, 0.22, 0.18), Vector3(0.0, 0.10, -7.05), Color(0.12, 0.49, 0.54))
	_add_world_box("Borda sul", Vector3(14.2, 0.22, 0.18), Vector3(0.0, 0.10, 7.05), Color(0.12, 0.49, 0.54))
	_add_world_box("Borda leste", Vector3(0.18, 0.22, 14.2), Vector3(7.05, 0.10, 0.0), Color(0.12, 0.49, 0.54))
	_add_world_box("Borda oeste", Vector3(0.18, 0.22, 14.2), Vector3(-7.05, 0.10, 0.0), Color(0.12, 0.49, 0.54))

	for x in [-6.35, 6.35]:
		for z in [-6.35, 6.35]:
			_add_world_box("Marcador de canto", Vector3(0.34, 0.16, 0.34), Vector3(x, 0.04, z), Color(0.94, 0.69, 0.20))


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
	var skin := _material(Color(0.68, 0.46, 0.33))
	var sleeve := _material(Color(0.13, 0.20, 0.29))
	var glove := _material(Color(0.79, 0.65, 0.48))
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "Braco esquerdo" if side < 0.0 else "Braco direito"
		arm.position = Vector3(side * 0.43, -0.42, -0.62)
		arm.rotation_degrees.z = side * -13.0
		view_model.add_child(arm)
		_make_box(arm, "Manga", Vector3(0.26, 0.28, 0.43), Vector3(0.0, -0.02, 0.10), sleeve)
		_make_box(arm, "Parte superior do braco", Vector3(0.23, 0.23, 0.34), Vector3(0.0, 0.03, -0.22), skin)
		_make_box(arm, "Antebraco", Vector3(0.22, 0.22, 0.30), Vector3(0.0, 0.02, -0.43), skin)
		_make_box(arm, "Punho", Vector3(0.23, 0.15, 0.13), Vector3(0.0, 0.02, -0.60), glove)
		_make_box(arm, "Palma da mao", Vector3(0.28, 0.16, 0.20), Vector3(0.0, -0.01, -0.70), glove)
		for finger in range(4):
			var finger_x := -0.105 + float(finger) * 0.07
			_make_box(arm, "Dedo %d" % (finger + 1), Vector3(0.052, 0.075, 0.14), Vector3(finger_x, -0.035, -0.84), glove)
		_make_box(arm, "Polegar", Vector3(0.075, 0.075, 0.14), Vector3(side * -0.17, 0.015, -0.72), glove, Vector3(0.0, 0.0, side * 22.0))


func _build_weapons() -> void:
	weapon_models.clear()
	var dark := _material(Color(0.055, 0.07, 0.09), 0.32)
	var graphite := _material(Color(0.15, 0.18, 0.22), 0.42)
	var blue := _material(Color(0.06, 0.34, 0.72), 0.20)
	var yellow := _material(Color(0.98, 0.69, 0.09), 0.12)
	var cyan := _material(Color(0.13, 0.80, 0.88), 0.10)
	var orange := _material(Color(0.93, 0.33, 0.08), 0.08)

	# Blaster: equipamento arcade ficticio, com detalhes coloridos e sem pecas funcionais.
	var blaster := Node3D.new()
	blaster.name = "Blaster arcade"
	blaster.position = Vector3(0.34, -0.29, -0.92)
	view_model.add_child(blaster)
	_make_box(blaster, "Carcaca escura", Vector3(0.22, 0.17, 0.38), Vector3(0.0, 0.02, 0.0), dark)
	_make_box(blaster, "Painel azul", Vector3(0.045, 0.09, 0.25), Vector3(0.13, 0.045, 0.0), blue)
	_make_box(blaster, "Faixa amarela", Vector3(0.23, 0.035, 0.12), Vector3(0.0, 0.12, -0.04), yellow)
	_make_box(blaster, "Cabo de aderencia", Vector3(0.14, 0.22, 0.15), Vector3(0.0, -0.15, 0.11), graphite, Vector3(-12.0, 0.0, 0.0))
	_make_box(blaster, "Ponteira azul", Vector3(0.15, 0.12, 0.08), Vector3(0.0, 0.035, -0.23), cyan)
	_make_box(blaster, "Detalhe superior", Vector3(0.10, 0.055, 0.12), Vector3(0.0, 0.13, 0.04), graphite)
	weapon_models.append(blaster)

	# Escopeta de pulso: silhueta larga de ficcao cientifica e acentos amarelos/azuis.
	var pulse_shotgun := Node3D.new()
	pulse_shotgun.name = "Escopeta de pulso"
	pulse_shotgun.position = Vector3(0.34, -0.30, -0.98)
	view_model.add_child(pulse_shotgun)
	_make_box(pulse_shotgun, "Corpo principal", Vector3(0.28, 0.22, 0.62), Vector3(0.0, 0.0, 0.02), dark)
	_make_box(pulse_shotgun, "Bloco frontal", Vector3(0.32, 0.24, 0.20), Vector3(0.0, 0.0, -0.34), graphite)
	_make_box(pulse_shotgun, "Ponteira amarela", Vector3(0.25, 0.17, 0.08), Vector3(0.0, 0.02, -0.47), yellow)
	_make_box(pulse_shotgun, "Painel lateral azul", Vector3(0.045, 0.12, 0.35), Vector3(0.16, 0.02, 0.02), blue)
	_make_box(pulse_shotgun, "Faixa azul superior", Vector3(0.15, 0.035, 0.38), Vector3(0.0, 0.13, 0.0), cyan)
	_make_box(pulse_shotgun, "Empunhadura", Vector3(0.16, 0.24, 0.17), Vector3(0.0, -0.20, 0.14), graphite, Vector3(-10.0, 0.0, 0.0))
	_make_box(pulse_shotgun, "Apoio traseiro", Vector3(0.23, 0.14, 0.18), Vector3(0.0, -0.02, 0.39), dark)
	weapon_models.append(pulse_shotgun)

	# Faca de treino, com lamina arredondada em material azul.
	var training_knife := Node3D.new()
	training_knife.name = "Faca de treino"
	training_knife.position = Vector3(0.34, -0.31, -0.94)
	view_model.add_child(training_knife)
	_make_box(training_knife, "Cabo preto", Vector3(0.13, 0.14, 0.20), Vector3(0.0, -0.07, 0.10), dark)
	_make_box(training_knife, "Detalhe laranja do cabo", Vector3(0.14, 0.045, 0.10), Vector3(0.0, -0.08, 0.12), orange)
	_make_box(training_knife, "Guarda azul", Vector3(0.22, 0.07, 0.07), Vector3(0.0, 0.02, -0.01), blue)
	_make_box(training_knife, "Peca de espuma azul", Vector3(0.12, 0.09, 0.32), Vector3(0.0, 0.06, -0.21), cyan)
	_make_box(training_knife, "Ponta arredondada", Vector3(0.12, 0.09, 0.08), Vector3(0.0, 0.06, -0.40), yellow)
	weapon_models.append(training_knife)

	# Facao de treino, maior e igualmente sem fio ou ponta funcional.
	var training_machete := Node3D.new()
	training_machete.name = "Facao de treino"
	training_machete.position = Vector3(0.34, -0.31, -0.96)
	view_model.add_child(training_machete)
	_make_box(training_machete, "Empunhadura escura", Vector3(0.15, 0.16, 0.24), Vector3(0.0, -0.08, 0.12), dark)
	_make_box(training_machete, "Acento amarelo do cabo", Vector3(0.16, 0.045, 0.09), Vector3(0.0, -0.09, 0.13), yellow)
	_make_box(training_machete, "Guarda", Vector3(0.24, 0.07, 0.08), Vector3(0.0, 0.02, -0.01), blue)
	_make_box(training_machete, "Corpo largo de espuma", Vector3(0.16, 0.10, 0.47), Vector3(0.0, 0.07, -0.29), cyan)
	_make_box(training_machete, "Ponta de protecao", Vector3(0.15, 0.10, 0.09), Vector3(0.0, 0.07, -0.57), yellow)
	weapon_models.append(training_machete)

	for index in range(weapon_models.size()):
		weapon_models[index].visible = index == current_weapon


func _build_npcs() -> void:
	_spawn_npc(0, Vector3(-2.8, 0.0, -2.0))
	_spawn_npc(1, Vector3(0.0, 0.0, -3.0))
	_spawn_npc(2, Vector3(2.8, 0.0, -2.0))


func _spawn_npc(kind: int, spawn_position: Vector3) -> void:
	var type_names := ["Andarilho", "Fujão", "Patrulheiro"]
	var colors := [Color(0.88, 0.38, 0.16), Color(0.10, 0.58, 0.66), Color(0.48, 0.34, 0.78)]
	var accent_colors := [Color(1.0, 0.75, 0.18), Color(0.52, 0.90, 0.96), Color(0.82, 0.70, 1.0)]

	var npc := CharacterBody3D.new()
	npc.name = type_names[kind] + " " + str(npcs.size() + 1)
	npc.position = spawn_position
	npc.add_to_group("test_targets")
	add_child(npc)

	var collision := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.31
	capsule_shape.height = 1.82
	collision.shape = capsule_shape
	collision.position.y = 0.91
	npc.add_child(collision)

	var visual := Node3D.new()
	visual.name = "Modelo quadrado"
	visual.position.y = 0.91
	npc.add_child(visual)

	var body_material := _material(colors[kind], 0.05)
	var accent_material := _material(accent_colors[kind], 0.10)
	var dark_material := _material(Color(0.09, 0.12, 0.16), 0.12)
	var eye_material := _material(Color(0.025, 0.035, 0.045))
	var limbs: Array[Node3D] = []

	_make_box(visual, "Tronco", Vector3(0.62, 0.76, 0.38), Vector3(0.0, 0.02, 0.0), body_material)
	_make_box(visual, "Colete frontal", Vector3(0.40, 0.39, 0.04), Vector3(0.0, 0.02, -0.21), accent_material)
	_make_box(visual, "Cabeca", Vector3(0.46, 0.46, 0.42), Vector3(0.0, 0.63, 0.0), accent_material)
	_make_box(visual, "Olho esquerdo", Vector3(0.06, 0.06, 0.025), Vector3(-0.10, 0.66, -0.22), eye_material)
	_make_box(visual, "Olho direito", Vector3(0.06, 0.06, 0.025), Vector3(0.10, 0.66, -0.22), eye_material)

	if kind == 2:
		_make_box(visual, "Capacete", Vector3(0.54, 0.14, 0.48), Vector3(0.0, 0.89, 0.0), dark_material)
		_make_box(visual, "Faixa do capacete", Vector3(0.36, 0.07, 0.04), Vector3(0.0, 0.80, -0.25), accent_material)

	for side in [-1.0, 1.0]:
		var upper_arm := _make_box(visual, "Braco superior", Vector3(0.19, 0.42, 0.23), Vector3(side * 0.42, 0.00, 0.0), body_material)
		limbs.append(upper_arm)
		_make_box(visual, "Antebraco", Vector3(0.17, 0.30, 0.20), Vector3(side * 0.43, -0.30, -0.01), accent_material)
		_make_box(visual, "Palma", Vector3(0.18, 0.14, 0.18), Vector3(side * 0.43, -0.51, -0.03), dark_material)
		for finger in range(3):
			var finger_x: float = float(side) * (0.37 + float(finger) * 0.06)
			_make_box(visual, "Dedo do NPC", Vector3(0.045, 0.11, 0.07), Vector3(finger_x, -0.63, -0.06), accent_material)

		var leg := _make_box(visual, "Perna", Vector3(0.23, 0.47, 0.27), Vector3(side * 0.16, -0.62, 0.0), dark_material)
		limbs.append(leg)
		_make_box(visual, "Bota", Vector3(0.25, 0.13, 0.34), Vector3(side * 0.16, -0.89, -0.035), body_material)

	var name_tag := Label3D.new()
	name_tag.text = type_names[kind]
	name_tag.position = Vector3(0.0, 2.15, 0.0)
	name_tag.font_size = 44
	name_tag.pixel_size = 0.003
	name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_tag.modulate = Color(0.98, 0.99, 1.0)
	npc.add_child(name_tag)

	npcs.append({
		"root": npc,
		"visual": visual,
		"material": body_material,
		"accent": accent_material,
		"base_color": colors[kind],
		"spawn": spawn_position,
		"kind": kind,
		"phase": float(npcs.size()) * 2.1,
		"state": "active",
		"timer": 0.0,
		"energy": 3,
		"limbs": limbs
	})
	_update_status()


func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.name = "Camada da interface"
	add_child(hud_layer)
	hud = Control.new()
	hud.name = "Interface de toque"
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_PASS
	hud_layer.add_child(hud)

	var viewport_size := get_viewport().get_visible_rect().size

	var title := Label.new()
	title.position = Vector2(20.0, 14.0)
	title.text = "GOREBOX TEST  |  v0.5"
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	hud.add_child(title)

	status_label = Label.new()
	status_label.position = Vector2(20.0, 47.0)
	status_label.add_theme_font_size_override("font_size", 17)
	status_label.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	hud.add_child(status_label)

	hint_label = Label.new()
	hint_label.position = Vector2(20.0, 76.0)
	hint_label.text = "Joystick para andar  •  Arraste a direita para olhar"
	hint_label.add_theme_font_size_override("font_size", 14)
	hint_label.add_theme_color_override("font_color", Color(0.88, 0.93, 0.96))
	hud.add_child(hint_label)

	var crosshair := Label.new()
	crosshair.text = "+"
	crosshair.add_theme_font_size_override("font_size", 28)
	crosshair.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.94))
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-8.0, -16.0)
	hud.add_child(crosshair)

	joystick = ColorRect.new()
	joystick.name = "Joystick"
	joystick.position = Vector2(34.0, viewport_size.y - 174.0)
	joystick.size = Vector2(138.0, 138.0)
	joystick.color = Color(0.035, 0.055, 0.075, 0.62)
	joystick.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.add_child(joystick)
	joystick.gui_input.connect(_on_joystick_input)

	joystick_knob = ColorRect.new()
	joystick_knob.position = Vector2(43.0, 43.0)
	joystick_knob.size = Vector2(52.0, 52.0)
	joystick_knob.color = Color(0.25, 0.65, 0.82, 0.88)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick.add_child(joystick_knob)

	_add_hud_button("PULAR", Vector2(viewport_size.x - 160.0, viewport_size.y - 92.0), Vector2(132.0, 62.0), Callable(self, "_jump"))
	_add_hud_button("AÇÃO", Vector2(viewport_size.x - 310.0, viewport_size.y - 92.0), Vector2(132.0, 62.0), Callable(self, "_perform_action"))
	weapon_button = _add_hud_button("TROCAR ITEM", Vector2(viewport_size.x - 160.0, viewport_size.y - 166.0), Vector2(132.0, 58.0), Callable(self, "_switch_weapon"))
	_add_hud_button("MENU", Vector2(viewport_size.x - 150.0, 16.0), Vector2(126.0, 52.0), Callable(self, "_toggle_menu"))
	_add_hud_button("STATUS", Vector2(viewport_size.x - 292.0, 16.0), Vector2(126.0, 52.0), Callable(self, "_toggle_status"))

	_build_menu_panel(Vector2(viewport_size.x - 310.0, 78.0))
	_build_status_panel(Vector2(20.0, 112.0))


func _style_button(button: Button) -> void:
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.045, 0.085, 0.13, 0.94)
	normal.border_color = Color(0.20, 0.54, 0.70, 0.95)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(10)
	normal.content_margin_left = 10.0
	normal.content_margin_right = 10.0
	normal.content_margin_top = 7.0
	normal.content_margin_bottom = 7.0
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.09, 0.20, 0.28, 0.98)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.12, 0.34, 0.45, 1.0)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)


func _add_hud_button(label_text: String, button_position: Vector2, button_size: Vector2, callback: Callable) -> Button:
	var button := Button.new()
	button.text = label_text
	button.position = button_position
	button.size = button_size
	_style_button(button)
	button.pressed.connect(callback)
	hud.add_child(button)
	return button


func _build_menu_panel(panel_position: Vector2) -> void:
	menu_panel = PanelContainer.new()
	menu_panel.position = panel_position
	menu_panel.custom_minimum_size = Vector2(286.0, 320.0)
	menu_panel.size = menu_panel.custom_minimum_size
	menu_panel.visible = false
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.045, 0.065, 0.97)
	panel_style.border_color = Color(0.20, 0.55, 0.70, 0.95)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.content_margin_left = 12.0
	panel_style.content_margin_right = 12.0
	panel_style.content_margin_top = 12.0
	panel_style.content_margin_bottom = 12.0
	menu_panel.add_theme_stylebox_override("panel", panel_style)
	hud.add_child(menu_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	menu_panel.add_child(column)
	var menu_title := Label.new()
	menu_title.text = "MENU DE TESTE"
	menu_title.add_theme_font_size_override("font_size", 20)
	menu_title.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	column.add_child(menu_title)

	_add_panel_button(column, "ADICIONAR ANDARILHO", Callable(self, "_add_wanderer"))
	_add_panel_button(column, "ADICIONAR FUJAO", Callable(self, "_add_runner"))
	_add_panel_button(column, "ADICIONAR PATRULHEIRO", Callable(self, "_add_patroller"))
	_add_panel_button(column, "STATUS DO PERSONAGEM", Callable(self, "_toggle_status"))
	_add_panel_button(column, "FECHAR MENU", Callable(self, "_toggle_menu"))


func _build_status_panel(panel_position: Vector2) -> void:
	status_panel = PanelContainer.new()
	status_panel.position = panel_position
	status_panel.custom_minimum_size = Vector2(270.0, 172.0)
	status_panel.size = status_panel.custom_minimum_size
	status_panel.visible = false
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.045, 0.065, 0.97)
	panel_style.border_color = Color(0.88, 0.66, 0.18, 0.96)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.content_margin_left = 12.0
	panel_style.content_margin_right = 12.0
	panel_style.content_margin_top = 12.0
	panel_style.content_margin_bottom = 12.0
	status_panel.add_theme_stylebox_override("panel", panel_style)
	hud.add_child(status_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	status_panel.add_child(column)
	var title := Label.new()
	title.text = "NUCLEO DO JOGADOR"
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color(0.98, 0.96, 0.88))
	column.add_child(title)

	var description := Label.new()
	description.text = "Integridade do personagem"
	description.add_theme_font_size_override("font_size", 14)
	column.add_child(description)

	player_bar = ProgressBar.new()
	player_bar.min_value = 0.0
	player_bar.max_value = 100.0
	player_bar.value = player_integrity
	player_bar.show_percentage = true
	column.add_child(player_bar)

	var note := Label.new()
	note.text = "Indicador de jogo, sem ferimentos detalhados."
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", Color(0.75, 0.82, 0.87))
	column.add_child(note)
	_add_panel_button(column, "FECHAR STATUS", Callable(self, "_toggle_status"))


func _add_panel_button(parent: VBoxContainer, label_text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(0.0, 38.0)
	_style_button(button)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _toggle_menu() -> void:
	menu_panel.visible = not menu_panel.visible
	if menu_panel.visible:
		status_panel.visible = false


func _toggle_status() -> void:
	status_panel.visible = not status_panel.visible
	if status_panel.visible:
		menu_panel.visible = false
	_update_status()


func _add_wanderer() -> void:
	_spawn_npc(0, _next_spawn_position())


func _add_runner() -> void:
	_spawn_npc(1, _next_spawn_position())


func _add_patroller() -> void:
	_spawn_npc(2, _next_spawn_position())


func _next_spawn_position() -> Vector3:
	var slot := npcs.size() % 8
	var angle := float(slot) * TAU / 8.0
	return Vector3(cos(angle) * 4.0, 0.0, sin(angle) * 4.0 - 0.6)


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
	if menu_panel != null and menu_panel.visible:
		return
	if status_panel != null and status_panel.visible:
		return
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
	clock += delta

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
	var bob := 0.0
	if direction.length() > 0.05:
		bob = sin(clock * 10.0) * 0.012
	view_model.position.y = bob
	view_model.position.x = sin(clock * 5.0) * 0.008 if direction.length() > 0.05 else 0.0

	_update_npcs(delta)
	_update_status()


func _update_npcs(delta: float) -> void:
	for i in range(npcs.size()):
		var data: Dictionary = npcs[i]
		var npc: CharacterBody3D = data["root"]
		var visual: Node3D = data["visual"]
		var state: String = data["state"]
		var timer: float = float(data["timer"])

		if not is_instance_valid(npc):
			continue

		if state == "active":
			var direction := Vector3.ZERO
			var speed := 0.65
			var kind := int(data["kind"])
			var phase := float(data["phase"])
			if kind == 1 and _is_npc_aimed(npc):
				direction = npc.global_position - player.global_position
				direction.y = 0.0
				if direction.length() > 0.01:
					direction = direction.normalized()
				speed = 3.3
				hint_label.text = "O FUJAO percebeu que esta sendo observado!"
			else:
				direction = Vector3(cos(clock * 0.65 + phase), 0.0, sin(clock * 0.65 + phase))
				speed = 0.55 if kind == 0 else 0.9
			npc.velocity.x = direction.x * speed
			npc.velocity.z = direction.z * speed
			if not npc.is_on_floor():
				npc.velocity.y -= GRAVITY * delta
			else:
				npc.velocity.y = 0.0
			npc.move_and_slide()
			if direction.length() > 0.05:
				npc.rotation.y = lerp_angle(npc.rotation.y, atan2(-direction.x, -direction.z), delta * 5.0)
			visual.rotation.z = sin(clock * 5.5 + phase) * 0.035
			_animate_npc_limbs(data, clock)
		elif state == "stagger":
			timer -= delta
			var away := npc.global_position - player.global_position
			away.y = 0.0
			if away.length() > 0.01:
				away = away.normalized()
			npc.velocity.x = away.x * 1.1
			npc.velocity.z = away.z * 1.1
			if not npc.is_on_floor():
				npc.velocity.y -= GRAVITY * delta
			npc.move_and_slide()
			visual.rotation.z = lerpf(visual.rotation.z, 0.24, delta * 8.0)
			if timer <= 0.0:
				data["state"] = "active"
				visual.rotation = Vector3.ZERO
			data["timer"] = timer
		elif state == "disabled":
			timer -= delta
			npc.velocity = Vector3.ZERO
			if timer <= 0.0:
				npc.visible = false
				npc.set_collision_layer_value(1, false)
				data["state"] = "respawning"
				timer = 1.6
			data["timer"] = timer
		elif state == "respawning":
			timer -= delta
			if timer <= 0.0:
				npc.global_position = data["spawn"]
				npc.velocity = Vector3.ZERO
				npc.rotation = Vector3.ZERO
				visual.rotation = Vector3.ZERO
				npc.visible = true
				npc.set_collision_layer_value(1, true)
				data["energy"] = 3
				data["state"] = "active"
				data["timer"] = 0.0
			else:
				data["timer"] = timer
		npcs[i] = data


func _animate_npc_limbs(data: Dictionary, animation_time: float) -> void:
	var limbs: Array = data["limbs"]
	var phase := float(data["phase"])
	for index in range(limbs.size()):
		var limb: Node3D = limbs[index]
		var direction := 1.0 if index % 2 == 0 else -1.0
		limb.rotation.x = sin(animation_time * 5.5 + phase + direction) * 0.14


func _is_npc_aimed(npc: CharacterBody3D) -> bool:
	if not is_instance_valid(camera):
		return false
	var origin := camera.global_position
	var target := npc.global_position + Vector3(0.0, 0.91, 0.0)
	var to_target := target - origin
	var distance := to_target.length()
	if distance > 13.0 or distance < 0.1:
		return false
	var forward := -camera.global_transform.basis.z
	if forward.dot(to_target.normalized()) < 0.985:
		return false
	var query := PhysicsRayQueryParameters3D.create(origin, target)
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.get("collider") == npc


func _jump() -> void:
	if player != null and player.is_on_floor():
		player.velocity.y = JUMP_SPEED


func _switch_weapon() -> void:
	current_weapon = (current_weapon + 1) % weapon_models.size()
	_update_weapon_display()


func _update_weapon_display() -> void:
	if weapon_models.is_empty():
		return
	for index in range(weapon_models.size()):
		weapon_models[index].visible = index == current_weapon
	if weapon_button != null:
		weapon_button.text = "ITEM: " + WEAPON_NAMES[current_weapon]
	if status_label != null:
		status_label.text = "NPCs: %d   |   Testes: %d   |   %s" % [npcs.size(), total_hits, WEAPON_NAMES[current_weapon]]


func _perform_action() -> void:
	if action_cooldown > 0.0:
		return
	var is_close_item := current_weapon >= 2
	action_cooldown = 0.48 if is_close_item else (0.58 if current_weapon == 1 else 0.28)
	_animate_player_action()
	var reach := 2.25 if is_close_item else 14.0
	var origin := camera.global_position
	var destination := origin + (-camera.global_transform.basis.z * reach)
	var query := PhysicsRayQueryParameters3D.create(origin, destination)
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var collider: Object = hit.get("collider")
		if collider is CharacterBody3D and collider.is_in_group("test_targets"):
			_hit_test_target(collider as CharacterBody3D, hit.get("position", destination))


func _animate_player_action() -> void:
	var base_rotation := view_model.rotation
	var swing := -0.15 if current_weapon >= 2 else 0.07
	var tween := create_tween()
	tween.tween_property(view_model, "rotation", base_rotation + Vector3(swing, 0.0, 0.0), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(view_model, "rotation", base_rotation, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _hit_test_target(target: CharacterBody3D, hit_position: Vector3) -> void:
	total_hits += 1
	_spawn_impact_effect(hit_position)
	for i in range(npcs.size()):
		var data: Dictionary = npcs[i]
		if data["root"] == target and data["state"] == "active":
			data["energy"] = int(data["energy"]) - 1
			if int(data["energy"]) <= 0:
				data["state"] = "disabled"
				data["timer"] = 2.0
				target.set_collision_layer_value(1, false)
				var visual: Node3D = data["visual"]
				var fall_tween := create_tween()
				var fall_side := -1.15 if target.global_position.x < player.global_position.x else 1.15
				fall_tween.tween_property(visual, "rotation", Vector3(0.0, 0.0, fall_side), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				hint_label.text = "NPC desativado por alguns segundos. Ele vai reaparecer!"
			else:
				data["state"] = "stagger"
				data["timer"] = 0.42
				hint_label.text = "Impacto de teste! O NPC tropeçou e vai se recuperar."
			npcs[i] = data
			break
	_update_weapon_display()


func _spawn_impact_effect(world_position: Vector3) -> void:
	var spark := MeshInstance3D.new()
	spark.name = "Efeito de impacto arcade"
	var sphere := SphereMesh.new()
	sphere.radius = 0.10
	sphere.height = 0.20
	spark.mesh = sphere
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.20, 0.86, 1.0)
	glow.emission_enabled = true
	glow.emission = Color(0.08, 0.42, 0.65)
	glow.roughness = 0.25
	spark.material_override = glow
	spark.global_position = world_position
	add_child(spark)
	var tween := create_tween()
	tween.tween_property(spark, "scale", Vector3(2.3, 2.3, 2.3), 0.16)
	tween.tween_callback(spark.queue_free)


func _update_status() -> void:
	if status_label != null:
		status_label.text = "NPCs: %d   |   Testes: %d   |   %s" % [npcs.size(), total_hits, WEAPON_NAMES[current_weapon]]
	if player_bar != null:
		player_bar.value = player_integrity
	if npc_count_label != null:
		npc_count_label.text = "NPCs ativos: %d" % _active_npc_count()


func _active_npc_count() -> int:
	var count := 0
	for data in npcs:
		if data["state"] == "active" or data["state"] == "stagger":
			count += 1
	return count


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
	material.roughness = 0.58
	material.metallic = metallic
	return material
