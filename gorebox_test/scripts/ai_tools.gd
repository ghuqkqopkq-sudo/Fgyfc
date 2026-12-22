extends "res://scripts/entities.gd"

func _update_npcs(delta: float) -> void:
	for index in range(npcs.size()):
		var data: Dictionary = npcs[index]
		var npc: CharacterBody3D = data["root"]
		if not is_instance_valid(npc):
			continue
		var kind: int = int(data["kind"])
		var phase: float = float(data["phase"])
		var direction := Vector3(cos(clock * 0.50 + phase), 0.0, sin(clock * 0.50 + phase))
		var speed: float = 0.62
		var panic_timer: float = maxf(0.0, float(data["panic_timer"]) - delta)
		var stun_timer: float = maxf(0.0, float(data["stun_timer"]) - delta)
		var push_timer: float = maxf(0.0, float(data["push_timer"]) - delta)
		data["panic_timer"] = panic_timer
		data["stun_timer"] = stun_timer
		data["push_timer"] = push_timer

		if push_timer > 0.0:
			direction = data["push_vector"]
			speed = 5.2
		elif panic_timer > 0.0:
			var away: Vector3 = npc.global_position - player.global_position
			away.y = 0.0
			if away.length() > 0.01:
				direction = away.normalized()
			speed = 4.0
		elif kind == 2:
			direction = Vector3(cos(clock * 0.38 + phase), 0.0, sin(clock * 0.38 + phase))
			speed = 0.90
		elif kind == 3:
			var toward: Vector3 = player.global_position - npc.global_position
			toward.y = 0.0
			direction = toward.normalized() if toward.length() > 0.1 else Vector3.ZERO
			speed = 1.65
		elif kind == 4:
			var toward_zombie: Vector3 = player.global_position - npc.global_position
			toward_zombie.y = 0.0
			direction = toward_zombie.normalized() if toward_zombie.length() > 0.1 else Vector3.ZERO
			speed = 1.05
		elif kind == 1:
			speed = 1.10

		if stun_timer > 0.0:
			speed = 0.0
		npc.velocity.x = direction.x * speed
		npc.velocity.z = direction.z * speed
		if not npc.is_on_floor():
			npc.velocity.y -= GRAVITY * delta
		else:
			npc.velocity.y = maxf(npc.velocity.y, 0.0)
		npc.move_and_slide()
		if direction.length() > 0.05:
			npc.rotation.y = lerp_angle(npc.rotation.y, atan2(-direction.x, -direction.z), delta * 4.5)

		var arms: Array = data["arms"]
		var legs: Array = data["legs"]
		var hands_up: bool = panic_timer > 0.0 and push_timer <= 0.0
		for arm_index in range(arms.size()):
			var arm: Node3D = arms[arm_index]
			var sign: float = -1.0 if arm_index == 0 else 1.0
			var target_angle: float = sign * (-1.55 if hands_up else 0.08)
			arm.rotation.z = lerp_angle(arm.rotation.z, target_angle, delta * 7.0)
		for leg_index in range(legs.size()):
			var leg: Node3D = legs[leg_index]
			var step: float = sin(clock * (8.5 if speed > 2.0 else 4.4) + phase + float(leg_index) * PI)
			leg.rotation.x = step * (0.42 if speed > 0.5 and stun_timer <= 0.0 else 0.04)
		npcs[index] = data


func _update_aim_target() -> void:
	aimed_npc = null
	if not is_aiming or camera == null:
		return
	var origin: Vector3 = camera.global_position
	var direction: Vector3 = -camera.global_transform.basis.z
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 28.0)
	query.exclude = [player.get_rid()]
	var result: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		return
	var collider: Object = result.get("collider")
	if collider is CharacterBody3D and (collider as CharacterBody3D).is_in_group("npcs"):
		aimed_npc = collider as CharacterBody3D
		for index in range(npcs.size()):
			var data: Dictionary = npcs[index]
			if data["root"] == aimed_npc and int(data["kind"]) != 4:
				data["panic_timer"] = maxf(float(data["panic_timer"]), 1.4)
				npcs[index] = data
				hint_label.text = "NPC percebeu a mira, levantou os braços e está correndo!"
				break


func _apply_tool_to_npc(npc: CharacterBody3D, tool_index: int) -> void:
	for index in range(npcs.size()):
		var data: Dictionary = npcs[index]
		if data["root"] != npc:
			continue
		var away: Vector3 = npc.global_position - player.global_position
		away.y = 0.0
		if away.length() > 0.01:
			data["push_vector"] = away.normalized()
		else:
			data["push_vector"] = Vector3.BACK
		match tool_index:
			0, 1:
				data["push_timer"] = 0.55
				data["panic_timer"] = 1.1
				hint_label.text = "Ferramenta de espuma: empurrão de brincadeira!"
			2:
				data["stun_timer"] = 1.0
				data["body_mat"].albedo_color = Color("#f08ac1")
				hint_label.text = "Bolha de tinta colorida!"
			3:
				data["panic_timer"] = 2.0
				data["push_timer"] = 0.3
				hint_label.text = "Nuvem de espuma: o NPC saiu correndo!"
			4:
				data["push_timer"] = 0.85
				data["stun_timer"] = 0.35
				hint_label.text = "Ímã fez o NPC deslizar de forma cartunesca!"
			5:
				data["stun_timer"] = 2.2
				hint_label.text = "Efeito de gelo: NPC congelado por um instante!"
			6:
				data["stun_timer"] = 0.65
				hint_label.text = "Confetes! O NPC entrou na animação de festa."
			7:
				data["push_timer"] = 0.55
				data["push_vector"] = Vector3.UP + away.normalized() * 0.35
				hint_label.text = "Bolha gigante levantou o NPC suavemente!"
			8:
				data["push_timer"] = 0.7
				data["panic_timer"] = 0.8
				hint_label.text = "Onda sonora de brincadeira!"
			9:
				data["kind"] = 4
				data["panic_timer"] = 0.0
				data["stun_timer"] = 0.0
				data["body_mat"].albedo_color = Color("#79db58")
				data["accent_mat"].albedo_color = Color("#b7ee6b")
				hint_label.text = "Transformação fictícia: NPC virou zumbi cartoon!"
		npcs[index] = data
		_spawn_effect(npc.global_position + Vector3(0.0, 1.0, 0.0), TOOL_COLORS[tool_index], 0.42)
		return


func _fire_current_tool() -> void:
	if action_cooldown > 0.0:
		return
	action_cooldown = 0.28 if current_tool >= 2 else 0.42
	total_actions += 1
	var origin: Vector3 = camera.global_position
	var direction: Vector3 = -camera.global_transform.basis.z
	var reach: float = 2.8 if current_tool < 2 else 28.0
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * reach)
	query.exclude = [player.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	var end_point: Vector3 = origin + direction * reach
	if not hit.is_empty():
		end_point = hit["position"]
		var collider: Object = hit.get("collider")
		if collider is CharacterBody3D and (collider as CharacterBody3D).is_in_group("npcs"):
			_apply_tool_to_npc(collider as CharacterBody3D, current_tool)
		elif collider is RigidBody3D and (collider as RigidBody3D).is_in_group("vehicles"):
			_dent_car(collider as RigidBody3D)
		elif collider is RigidBody3D:
			(collider as RigidBody3D).apply_central_impulse(direction * 2.5)
		else:
			hint_label.text = "Efeito aplicado no cenário."
	else:
		hint_label.text = "%s ativado." % TOOL_NAMES[current_tool]
	if current_tool >= 2:
		_spawn_projectile(origin + direction * 0.75, end_point, TOOL_COLORS[current_tool])
	else:
		_spawn_effect(end_point, TOOL_COLORS[current_tool], 0.36)
	call("_update_status")


func _spawn_projectile(start: Vector3, finish: Vector3, color: Color) -> void:
	var orb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.10
	sphere.height = 0.20
	orb.mesh = sphere
	orb.material_override = _emissive_material(color)
	world_root.add_child(orb)
	orb.global_position = start
	var tween := create_tween()
	tween.tween_property(orb, "global_position", finish, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(orb.queue_free)


func _spawn_effect(position: Vector3, color: Color, size: float) -> void:
	var effect := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.12
	sphere.height = 0.24
	effect.mesh = sphere
	effect.material_override = _emissive_material(color)
	world_root.add_child(effect)
	effect.global_position = position
	var tween := create_tween()
	tween.tween_property(effect, "scale", Vector3.ONE * size * 4.0, 0.22)
	tween.parallel().tween_property(effect, "transparency", 1.0, 0.22)
	tween.tween_callback(effect.queue_free)


func _toggle_aim() -> void:
	is_aiming = not is_aiming
	_set_aim_visuals()
	if is_aiming:
		hint_label.text = "Mira ativada: aponte para um NPC para ele levantar os braços."
	else:
		hint_label.text = "Mira desativada."


func _set_aim_visuals() -> void:
	if aim_button != null:
		aim_button.text = "MIRA: ON" if is_aiming else "MIRAR"
	if aim_crosshair != null:
		aim_crosshair.visible = is_aiming
	if camera != null and current_vehicle == null:
		camera.fov = 58.0 if is_aiming else 76.0


func _switch_tool() -> void:
	current_tool = (current_tool + 1) % TOOL_NAMES.size()
	_update_item_display()


func _update_item_display() -> void:
	for index in range(item_models.size()):
		item_models[index].visible = index == current_tool
	if item_button != null:
		item_button.text = "ITEM: %02d" % (current_tool + 1)
	if status_label != null:
		status_label.text = "%s  |  NPCs: %d  |  Carros: %d" % [TOOL_NAMES[current_tool], npcs.size(), vehicles.size()]


func _toggle_vehicle() -> void:
	if current_vehicle != null and is_instance_valid(current_vehicle):
		current_vehicle = null
		player.visible = true
		camera.top_level = false
		camera.position = Vector3(0.0, 1.58, 0.0)
		camera.rotation = Vector3(pitch, 0.0, 0.0)
		hint_label.text = "Você saiu do veículo."
		return
	var nearest: RigidBody3D
	var nearest_distance: float = 999.0
	for data in vehicles:
		var car: RigidBody3D = data["root"]
		if not is_instance_valid(car):
			continue
		var distance: float = player.global_position.distance_to(car.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = car
	if nearest != null and nearest_distance < 5.0:
		current_vehicle = nearest
		player.visible = false
		camera.top_level = true
		hint_label.text = "Dirigindo! Use o joystick para acelerar e virar."
	else:
		hint_label.text = "Nenhum carro perto. Crie um no MENU e chegue mais perto."