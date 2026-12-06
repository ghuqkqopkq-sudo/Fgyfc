extends Node3D

var species_id: String = "raptor"
var animation_name: String = "idle"
var animation_clock: float = 0.0
var action_clock: float = 0.0
var action_duration: float = 0.72
var walk_phase: float = 0.0
var knocked_down: bool = false
var hit_light: OmniLight3D
var hit_light_timer: float = 0.0
var damage_mark_count: int = 0
var damage_marks: Array[MeshInstance3D] = []

func _ready() -> void:
	# A short warm flash makes a successful impact readable without a camera shake.
	hit_light = OmniLight3D.new()
	hit_light.name = "ImpactFlash"
	hit_light.light_color = Color(1.0, 0.48, 0.2)
	hit_light.light_energy = 0.0
	hit_light.omni_range = 3.2
	hit_light.shadow_enabled = false
	hit_light.position = Vector3(0.0, 1.55, 0.0)
	add_child(hit_light)

func play_action(action: String) -> void:
	animation_name = action
	action_clock = 0.0
	if action == "charge":
		action_duration = 0.88
	elif action == "special":
		action_duration = 1.12
	elif action == "roar":
		action_duration = 1.25
	elif action == "bite" or action == "claw" or action == "tail":
		action_duration = 0.68
	elif action == "hit":
		action_duration = 0.64
		knocked_down = false
		hit_light_timer = 0.14
		if hit_light != null:
			hit_light.light_energy = 1.8
		_add_damage_mark()
	elif action == "fall":
		action_duration = 1.0
		knocked_down = false
	else:
		action_duration = 0.72

func _process(delta: float) -> void:
	animation_clock += delta
	action_clock += delta
	var progress: float = clampf(action_clock / maxf(action_duration, 0.001), 0.0, 1.0)
	var pulse: float = sin(progress * PI)
	var walking: bool = animation_name == "walk" or animation_name == "run" or animation_name == "charge"
	var fast_move: bool = animation_name == "run" or animation_name == "charge"
	var speed: float = 8.0 if fast_move else 3.4
	walk_phase += delta * speed
	var stride: float = 0.0
	if walking:
		stride = sin(walk_phase) * (0.52 if fast_move else 0.3)

	if hit_light_timer > 0.0:
		hit_light_timer = maxf(0.0, hit_light_timer - delta)
		if hit_light != null:
			hit_light.light_energy = 1.8 * (hit_light_timer / 0.14)
	elif hit_light != null:
		hit_light.light_energy = 0.0

	# Alternating legs and counter-swinging arms give the locomotion a clearer gait.
	var leg_names: Array[String] = ["LegFrontLeft", "LegFrontRight", "LegBackLeft", "LegBackRight"]
	for index: int in range(leg_names.size()):
		var leg: Node3D = get_node_or_null("BodyPivot/" + leg_names[index]) as Node3D
		if leg != null:
			var phase_offset: float = 0.0 if index % 2 == 0 else PI
			var leg_stride: float = sin(walk_phase + phase_offset) * stride
			if animation_name == "hit":
				leg_stride += (0.24 if index % 2 == 0 else -0.24) * pulse
			leg.rotation.x = leg_stride

	var left_arm: Node3D = get_node_or_null("BodyPivot/Arm-1.0") as Node3D
	var right_arm: Node3D = get_node_or_null("BodyPivot/Arm1.0") as Node3D
	if left_arm != null:
		left_arm.rotation.z = 0.0
		if animation_name == "claw":
			left_arm.rotation.z = -0.82 * pulse
		elif animation_name == "hit":
			left_arm.rotation.z = 0.3 * pulse
	if right_arm != null:
		right_arm.rotation.z = 0.0
		if animation_name == "claw":
			right_arm.rotation.z = 0.82 * pulse
		elif animation_name == "hit":
			right_arm.rotation.z = -0.3 * pulse

	for side: float in [-1.0, 1.0]:
		var wing: Node3D = get_node_or_null("BodyPivot/WingPivot" + str(side)) as Node3D
		if wing != null:
			var flap_amount: float = 0.48 if animation_name == "special" or animation_name == "run" else 0.12
			if animation_name == "hit":
				flap_amount = 0.28
			wing.rotation.x = sin(animation_clock * 6.0) * flap_amount

	var tail: Node3D = get_node_or_null("BodyPivot/TailPivot") as Node3D
	if tail != null:
		tail.rotation.y = sin(animation_clock * 1.15) * 0.16
		tail.rotation.x = 0.0
		if animation_name == "tail" or (animation_name == "special" and species_id in ["stegosaurus", "ankylosaurus", "mosasaurus"]):
			tail.rotation.y += sin(action_clock * 11.0) * 0.62
		elif animation_name == "hit":
			tail.rotation.y += 0.42 * pulse
		elif animation_name == "charge":
			tail.rotation.x = -0.16 * pulse

	var neck: Node3D = get_node_or_null("BodyPivot/NeckPivot") as Node3D
	if neck != null:
		neck.rotation = Vector3.ZERO
		if animation_name == "hit":
			neck.rotation.z = 0.22 * pulse
		elif animation_name == "roar":
			neck.rotation.z = -0.16 * pulse
		elif animation_name == "special" and species_id in ["triceratops", "brachiosaurus"]:
			neck.rotation.z = -0.34 * pulse

	var head: Node3D = get_node_or_null("BodyPivot/NeckPivot/HeadPivot") as Node3D
	if head != null:
		head.rotation = Vector3.ZERO
		head.rotation.x = sin(animation_clock * 1.4) * 0.025
		if animation_name == "bite":
			head.rotation.x += -0.46 if action_clock < 0.28 else 0.25
		elif animation_name == "special":
			if species_id in ["triceratops", "brachiosaurus"]:
				head.rotation.x += -0.68 * pulse
			else:
				head.rotation.x += -0.4 * sin(action_clock * 5.0)
		elif animation_name == "claw":
			head.rotation.x += -0.16 * sin(action_clock * 8.0)
		elif animation_name == "hit":
			head.rotation.x += 0.48 * pulse
			head.rotation.z += 0.12 * pulse
		elif animation_name == "roar":
			head.rotation.x -= 0.5 * pulse
		elif animation_name == "fall" or knocked_down:
			head.rotation.x += 0.28

	var jaw: Node3D = get_node_or_null("BodyPivot/NeckPivot/HeadPivot/JawPivot") as Node3D
	if jaw != null:
		jaw.rotation.x = 0.0
		if animation_name == "bite" or animation_name == "special":
			jaw.rotation.x = -0.38 * pulse
		elif animation_name == "roar":
			jaw.rotation.x = -0.62 * pulse
		elif animation_name == "hit":
			jaw.rotation.x = -0.16 * pulse

	var body: Node3D = get_node_or_null("BodyPivot") as Node3D
	if body != null:
		body.position.y = 0.0
		body.rotation = Vector3.ZERO
		if animation_name == "hit":
			body.rotation.z = 0.2 * pulse
			body.rotation.x = 0.08 * pulse
			body.position.y = -0.09 * pulse
		elif animation_name == "special" or animation_name == "charge":
			body.position.x = 0.2 * sin(progress * PI)
			body.position.y = 0.06 * pulse
		elif animation_name == "roar":
			body.position.y = 0.045 * pulse
		elif animation_name == "fall" or knocked_down:
			body.rotation.z = 1.22
			body.position.y = -0.25
		elif walking:
			body.position.y = absf(sin(walk_phase * 2.0)) * 0.085
		else:
			# A restrained breathing motion keeps idle creatures from looking frozen.
			body.position.y = sin(animation_clock * 2.1) * 0.018

	if action_clock >= action_duration and animation_name != "idle" and animation_name != "walk" and animation_name != "run":
		if animation_name == "fall":
			knocked_down = true
		animation_name = "idle"

func _add_damage_mark() -> void:
	var body: Node3D = get_node_or_null("BodyPivot") as Node3D
	if body == null:
		return
	# Each impact leaves small dark scuff marks on both visible flanks. They are
	# attached to the skin mesh, so they move with the creature during the fight.
	var lane: int = damage_mark_count % 5
	var x_positions: Array[float] = [-0.62, -0.32, 0.02, 0.34, 0.62]
	var y_offsets: Array[float] = [-0.16, 0.12, 0.21, -0.08, 0.04]
	var mark_x: float = x_positions[lane]
	var mark_y: float = 1.34 + y_offsets[lane]
	var side_extent: float = 0.62
	if species_id == "brachiosaurus":
		side_extent = 0.78
	elif species_id == "mosasaurus":
		side_extent = 0.62
	elif species_id == "ankylosaurus" or species_id == "stegosaurus":
		side_extent = 0.68
	var dark_scuff: StandardMaterial3D = StandardMaterial3D.new()
	dark_scuff.albedo_color = Color(0.24, 0.055, 0.035)
	dark_scuff.roughness = 0.95
	for side: float in [-1.0, 1.0]:
		var side_node: MeshInstance3D = MeshInstance3D.new()
		side_node.name = "ImpactScuff_" + str(damage_mark_count) + "_" + str(side)
		var side_mesh: BoxMesh = BoxMesh.new()
		side_mesh.size = Vector3(0.055, 0.19, 0.026)
		side_node.mesh = side_mesh
		side_node.position = Vector3(mark_x, mark_y, side * (side_extent * 0.91))
		side_node.rotation.z = -0.34 if side > 0.0 else 0.34
		side_node.material_override = dark_scuff
		body.add_child(side_node)
		damage_marks.append(side_node)
		var second_node: MeshInstance3D = MeshInstance3D.new()
		second_node.name = "ImpactScuffShort_" + str(damage_mark_count) + "_" + str(side)
		var second_mesh: BoxMesh = BoxMesh.new()
		second_mesh.size = Vector3(0.035, 0.105, 0.028)
		second_node.mesh = second_mesh
		second_node.position = Vector3(mark_x + 0.13, mark_y - 0.11, side * (side_extent * 0.9))
		second_node.rotation.z = 0.28 if side > 0.0 else -0.28
		second_node.material_override = dark_scuff
		body.add_child(second_node)
		damage_marks.append(second_node)
	while damage_marks.size() > 16:
		var oldest: MeshInstance3D = damage_marks.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()
	damage_mark_count += 1

func stand_up() -> void:
	knocked_down = false
	animation_name = "idle"
	action_clock = 0.0
	var body: Node3D = get_node_or_null("BodyPivot") as Node3D
	if body != null:
		body.rotation = Vector3.ZERO
		body.position = Vector3.ZERO
