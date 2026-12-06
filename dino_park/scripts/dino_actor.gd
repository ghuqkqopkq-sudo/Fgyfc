extends Node3D

var species_id: String = "raptor"
var animation_name: String = "idle"
var animation_clock: float = 0.0
var action_clock: float = 0.0
var action_duration: float = 0.72
var walk_phase: float = 0.0
var knocked_down: bool = false

func play_action(action: String) -> void:
	animation_name = action
	action_clock = 0.0
	if action == "charge":
		action_duration = 0.85
	elif action == "special":
		action_duration = 1.05
	elif action == "bite" or action == "claw" or action == "tail":
		action_duration = 0.62
	elif action == "hit":
		action_duration = 0.5
	elif action == "fall":
		action_duration = 1.0
	else:
		action_duration = 0.72

func _process(delta: float) -> void:
	animation_clock += delta
	action_clock += delta
	var walking: bool = animation_name == "walk" or animation_name == "run" or animation_name == "charge"
	var speed: float = 7.5 if animation_name == "run" or animation_name == "charge" else 3.4
	walk_phase += delta * speed
	var stride: float = 0.0
	if walking:
		stride = sin(walk_phase) * (0.52 if speed > 5.0 else 0.3)
	var leg_names: Array[String] = ["LegFrontLeft", "LegFrontRight", "LegBackLeft", "LegBackRight"]
	for index: int in range(leg_names.size()):
		var leg: Node3D = get_node_or_null("BodyPivot/" + leg_names[index]) as Node3D
		if leg != null:
			var phase_offset: float = 0.0 if index % 2 == 0 else PI
			leg.rotation.x = sin(walk_phase + phase_offset) * stride
	var left_arm: Node3D = get_node_or_null("BodyPivot/Arm-1.0") as Node3D
	var right_arm: Node3D = get_node_or_null("BodyPivot/Arm1.0") as Node3D
	if left_arm != null:
		left_arm.rotation.z = 0.0
		if animation_name == "claw":
			left_arm.rotation.z = -0.72 * sin(minf(action_clock / action_duration, 1.0) * PI)
	if right_arm != null:
		right_arm.rotation.z = 0.0
		if animation_name == "claw":
			right_arm.rotation.z = 0.72 * sin(minf(action_clock / action_duration, 1.0) * PI)
	for side: float in [-1.0, 1.0]:
		var wing: Node3D = get_node_or_null("BodyPivot/WingPivot" + str(side)) as Node3D
		if wing != null:
			wing.rotation.x = sin(animation_clock * 6.0) * (0.48 if animation_name == "special" or animation_name == "run" else 0.12)
	var tail: Node3D = get_node_or_null("BodyPivot/TailPivot") as Node3D
	if tail != null:
		tail.rotation.y = sin(animation_clock * 1.15) * 0.16
		if animation_name == "tail" or (animation_name == "special" and species_id in ["stegosaurus", "ankylosaurus", "mosasaurus"]):
			tail.rotation.y += sin(action_clock * 11.0) * 0.52
	var head: Node3D = get_node_or_null("BodyPivot/NeckPivot/HeadPivot") as Node3D
	if head != null:
		head.rotation.x = sin(animation_clock * 1.4) * 0.025
		if animation_name == "bite":
			head.rotation.x = -0.45 if action_clock < 0.3 else 0.22
		elif animation_name == "special":
			if species_id in ["triceratops", "brachiosaurus"]:
				head.rotation.x = -0.65 * sin(minf(action_clock / action_duration, 1.0) * PI)
			else:
				head.rotation.x = -0.38 * sin(action_clock * 5.0)
		elif animation_name == "claw":
			head.rotation.x = -0.12 * sin(action_clock * 8.0)
		elif animation_name == "hit":
			head.rotation.x = 0.38
	var jaw: Node3D = get_node_or_null("BodyPivot/NeckPivot/HeadPivot/JawPivot") as Node3D
	if jaw != null:
		jaw.rotation.x = 0.0
		if animation_name == "bite" or animation_name == "special":
			jaw.rotation.x = -0.32 * sin(minf(action_clock / action_duration, 1.0) * PI)
	var body: Node3D = get_node_or_null("BodyPivot") as Node3D
	if body != null:
		body.position.y = 0.0
		body.rotation.z = 0.0
		if animation_name == "hit":
			body.rotation.z = 0.16
		elif animation_name == "special" or animation_name == "charge":
			body.position.x = 0.18 * sin(minf(action_clock / action_duration, 1.0) * PI)
		elif animation_name == "fall" or knocked_down:
			body.rotation.z = 1.22
			body.position.y = -0.25
		elif walking:
			body.position.y = absf(sin(walk_phase * 2.0)) * 0.075
	if action_clock >= action_duration and animation_name != "idle" and animation_name != "walk" and animation_name != "run":
		if animation_name == "fall":
			knocked_down = true
		animation_name = "idle"

func stand_up() -> void:
	knocked_down = false
	animation_name = "idle"
	action_clock = 0.0
	var body: Node3D = get_node_or_null("BodyPivot") as Node3D
	if body != null:
		body.rotation.z = 0.0
		body.position.y = 0.0
