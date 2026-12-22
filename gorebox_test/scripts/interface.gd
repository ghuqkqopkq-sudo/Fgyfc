extends "res://scripts/ai_tools.gd"

func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.name = "Interface Android"
	add_child(hud_layer)
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_PASS
	hud_layer.add_child(hud)
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size

	var title := Label.new()
	title.position = Vector2(20.0, 13.0)
	title.text = "PHYSICS PLAYGROUND  |  v0.8"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("#ffffff"))
	hud.add_child(title)

	status_label = Label.new()
	status_label.position = Vector2(20.0, 43.0)
	status_label.add_theme_font_size_override("font_size", 15)
	status_label.add_theme_color_override("font_color", Color("#f1f6fb"))
	hud.add_child(status_label)

	hint_label = Label.new()
	hint_label.position = Vector2(20.0, 68.0)
	hint_label.size = Vector2(780.0, 40.0)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.text = "Escolha um mapa e adicione NPCs pelo MENU."
	hint_label.add_theme_font_size_override("font_size", 14)
	hint_label.add_theme_color_override("font_color", Color("#e4edf4"))
	hud.add_child(hint_label)

	aim_crosshair = Label.new()
	aim_crosshair.text = "⊕"
	aim_crosshair.add_theme_font_size_override("font_size", 36)
	aim_crosshair.add_theme_color_override("font_color", Color("#ffffff"))
	aim_crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	aim_crosshair.position = Vector2(-15.0, -22.0)
	aim_crosshair.visible = false
	hud.add_child(aim_crosshair)

	joystick = ColorRect.new()
	joystick.name = "Joystick"
	joystick.position = Vector2(30.0, viewport_size.y - 170.0)
	joystick.size = Vector2(138.0, 138.0)
	joystick.color = Color(0.025, 0.045, 0.065, 0.64)
	joystick.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.add_child(joystick)
	joystick.gui_input.connect(_on_joystick_input)
	joystick_knob = ColorRect.new()
	joystick_knob.position = Vector2(43.0, 43.0)
	joystick_knob.size = Vector2(52.0, 52.0)
	joystick_knob.color = Color(0.22, 0.68, 0.88, 0.92)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick.add_child(joystick_knob)

	_add_hud_button("PULAR", Vector2(viewport_size.x - 154.0, viewport_size.y - 88.0), Vector2(132.0, 60.0), Callable(self, "_jump"))
	_add_hud_button("AÇÃO", Vector2(viewport_size.x - 302.0, viewport_size.y - 88.0), Vector2(132.0, 60.0), Callable(self, "_fire_current_tool"))
	item_button = _add_hud_button("ITEM: 01", Vector2(viewport_size.x - 154.0, viewport_size.y - 158.0), Vector2(132.0, 54.0), Callable(self, "_switch_tool"))
	aim_button = _add_hud_button("MIRAR", Vector2(viewport_size.x - 302.0, viewport_size.y - 158.0), Vector2(132.0, 54.0), Callable(self, "_toggle_aim"))
	_add_hud_button("VEÍCULO", Vector2(viewport_size.x - 154.0, viewport_size.y - 224.0), Vector2(132.0, 52.0), Callable(self, "_toggle_vehicle"))
	_add_hud_button("MENU", Vector2(viewport_size.x - 154.0, 15.0), Vector2(132.0, 50.0), Callable(self, "_toggle_menu"))
	_build_menu_panel(Vector2(viewport_size.x - 370.0, 74.0))


func _style_button(button: Button) -> void:
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color("#f5f9fc"))
	button.add_theme_color_override("font_hover_color", Color("#ffffff"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.035, 0.075, 0.11, 0.94)
	normal.border_color = Color(0.18, 0.55, 0.72, 0.96)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(9)
	normal.content_margin_left = 8.0
	normal.content_margin_right = 8.0
	normal.content_margin_top = 6.0
	normal.content_margin_bottom = 6.0
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.08, 0.19, 0.27, 0.98)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.12, 0.32, 0.40, 1.0)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)


func _add_hud_button(text_value: String, pos: Vector2, button_size: Vector2, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text_value
	button.position = pos
	button.size = button_size
	_style_button(button)
	button.pressed.connect(callback)
	hud.add_child(button)
	return button


func _build_menu_panel(panel_position: Vector2) -> void:
	menu_panel = PanelContainer.new()
	menu_panel.position = panel_position
	menu_panel.custom_minimum_size = Vector2(350.0, 520.0)
	menu_panel.size = menu_panel.custom_minimum_size
	menu_panel.visible = false
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.02, 0.04, 0.06, 0.97)
	panel_style.border_color = Color("#2688aa")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.content_margin_left = 10.0
	panel_style.content_margin_right = 10.0
	panel_style.content_margin_top = 10.0
	panel_style.content_margin_bottom = 10.0
	menu_panel.add_theme_stylebox_override("panel", panel_style)
	hud.add_child(menu_panel)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(328.0, 500.0)
	menu_panel.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 7)
	scroll.add_child(column)

	_add_menu_heading(column, "MAPAS — 4 BIOMAS")
	var map_grid := _new_grid(column)
	for i in range(MAP_NAMES.size()):
		_add_grid_button(map_grid, MAP_NAMES[i], Callable(self, "_load_map").bind(i))

	_add_menu_heading(column, "COLOCAR NPC — CENÁRIO COMEÇA VAZIO")
	var npc_grid := _new_grid(column)
	for i in range(NPC_NAMES.size()):
		_add_grid_button(npc_grid, "+ " + NPC_NAMES[i], Callable(self, "_spawn_npc").bind(i))

	_add_menu_heading(column, "CRIAR VEÍCULOS")
	var car_grid := _new_grid(column)
	for i in range(CAR_NAMES.size()):
		_add_grid_button(car_grid, "+ " + CAR_NAMES[i], Callable(self, "_spawn_vehicle").bind(i))

	_add_menu_heading(column, "ARMAS E EQUIPAMENTOS DE JOGO")
	var tool_grid := _new_grid(column)
	for i in range(TOOL_NAMES.size()):
		_add_grid_button(tool_grid, "%02d  %s" % [i + 1, TOOL_NAMES[i]], Callable(self, "_select_tool").bind(i))

	var close_button := Button.new()
	close_button.text = "FECHAR MENU"
	close_button.custom_minimum_size = Vector2(0.0, 38.0)
	_style_button(close_button)
	close_button.pressed.connect(_toggle_menu)
	column.add_child(close_button)


func _new_grid(parent: VBoxContainer) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 5)
	parent.add_child(grid)
	return grid


func _add_menu_heading(parent: VBoxContainer, text_value: String) -> void:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color("#8ed5ed"))
	parent.add_child(label)


func _add_grid_button(parent: GridContainer, text_value: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(150.0, 34.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(button)
	button.add_theme_font_size_override("font_size", 12)
	button.pressed.connect(callback)
	parent.add_child(button)


func _select_tool(tool_index: int) -> void:
	current_tool = clampi(tool_index, 0, TOOL_NAMES.size() - 1)
	_update_item_display()
	hint_label.text = "Ferramenta selecionada: %s" % TOOL_NAMES[current_tool]


func _toggle_menu() -> void:
	menu_open = not menu_open
	menu_panel.visible = menu_open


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
	var center: Vector2 = joystick.size * 0.5
	var offset: Vector2 = pointer_position - center
	var radius: float = 43.0
	if offset.length() > radius:
		offset = offset.normalized() * radius
	move_input = Vector2(offset.x / radius, offset.y / radius)
	joystick_knob.position = center + offset - joystick_knob.size * 0.5


func _reset_joystick() -> void:
	joystick_knob.position = joystick.size * 0.5 - joystick_knob.size * 0.5


func _input(event: InputEvent) -> void:
	if menu_open:
		return
	var screen_size: Vector2 = get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x > screen_size.x * 0.43 and event.position.y < screen_size.y - 235.0 and event.position.y > 90.0:
				look_touch_id = event.index
		elif event.index == look_touch_id:
			look_touch_id = -1
	elif event is InputEventScreenDrag and event.index == look_touch_id:
		_rotate_camera(event.relative)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_rotate_camera(event.relative)


func _rotate_camera(relative_motion: Vector2) -> void:
	if current_vehicle != null:
		return
	yaw -= relative_motion.x * LOOK_SENSITIVITY
	pitch = clampf(pitch - relative_motion.y * LOOK_SENSITIVITY, deg_to_rad(-72.0), deg_to_rad(72.0))
	player.rotation.y = yaw
	camera.rotation.x = pitch


func _jump() -> void:
	if current_vehicle == null and player.is_on_floor():
		player.velocity.y = JUMP_SPEED


func _physics_process(delta: float) -> void:
	clock += delta
	if action_cooldown > 0.0:
		action_cooldown = maxf(0.0, action_cooldown - delta)
	_update_aim_target()
	if current_vehicle != null and is_instance_valid(current_vehicle):
		_update_vehicle_drive(delta)
	else:
		_update_player(delta)
	_update_npcs(delta)
	_update_status()


func _update_player(delta: float) -> void:
	var keyboard := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		keyboard.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		keyboard.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		keyboard.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		keyboard.y += 1.0
	var controls: Vector2 = keyboard if keyboard.length() > 0.05 else move_input
	if controls.length() > 1.0:
		controls = controls.normalized()
	var forward: Vector3 = -camera.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var right: Vector3 = camera.global_transform.basis.x
	right.y = 0.0
	right = right.normalized()
	var direction: Vector3 = right * controls.x + forward * -controls.y
	if direction.length() > 1.0:
		direction = direction.normalized()
	player.velocity.x = direction.x * WALK_SPEED
	player.velocity.z = direction.z * WALK_SPEED
	if not player.is_on_floor():
		player.velocity.y -= GRAVITY * delta
	else:
		player.velocity.y = maxf(player.velocity.y, 0.0)
	player.move_and_slide()
	if view_model != null:
		view_model.position.y = sin(clock * 10.0) * 0.012 if direction.length() > 0.05 else 0.0
		view_model.position.x = sin(clock * 5.0) * 0.008 if direction.length() > 0.05 else 0.0


func _update_vehicle_drive(delta: float) -> void:
	if not is_instance_valid(current_vehicle):
		current_vehicle = null
		player.visible = true
		camera.top_level = false
		return
	var keyboard := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		keyboard.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		keyboard.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		keyboard.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		keyboard.y += 1.0
	var controls: Vector2 = keyboard if keyboard.length() > 0.05 else move_input
	var forward: Vector3 = -current_vehicle.global_transform.basis.z
	current_vehicle.apply_central_force(forward * -controls.y * 2100.0)
	current_vehicle.apply_torque(Vector3(0.0, -controls.x * 950.0 * delta, 0.0))
	camera.global_position = current_vehicle.global_position + Vector3(0.0, 4.3, 7.0).rotated(Vector3.UP, current_vehicle.rotation.y)
	camera.look_at(current_vehicle.global_position + Vector3(0.0, 0.6, 0.0), Vector3.UP)


func _update_status() -> void:
	if status_label != null:
		status_label.text = "%s  |  NPCs: %d  |  Carros: %d  |  Amassados: %d" % [MAP_NAMES[current_map], npcs.size(), vehicles.size(), dents_total]