extends Node3D

var species_id: String = "horror_serpent"
var animation_name: String = "idle"
var animation_clock: float = 0.0
var action_clock: float = 0.0
var action_duration: float = 0.72
var locomotion_phase: float = 0.0
var knocked_down: bool = false

func play_action(action: String) -> void:
	animation_name = action
	action_clock = 0.0
	if action == "special":
		action_duration = 1.16
	elif action == "bite" or action == "claw" or action == "kick":
		action_duration = 0.84
	elif action == "roar":
		action_duration = 1.28
	elif action == "hit":
		action_duration = 0.62
		knocked_down = false
	elif action == "fall":
		action_duration = 1.05
		knocked_down = false
	else:
		action_duration = 0.72

func _process(delta: float) -> void:
	animation_clock += delta
	action_clock += delta

	var body: Node3D = get_node_or_null("BodyPivot") as Node3D
	if body == null:
		return

	var walking: bool = animation_name == "walk"
	var running: bool = animation_name == "run" or animation_name == "charge"
	if walking or running:
		locomotion_phase += delta * (4.3 if walking else 8.8)

	var left_arm: Node3D = get_node_or_null("BodyPivot/ArmPivotL") as Node3D
	var right_arm: Node3D = get_node_or_null("BodyPivot/ArmPivotR") as Node3D
	var left_elbow: Node3D = get_node_or_null("BodyPivot/ArmPivotL/ElbowPivotL") as Node3D
	var right_elbow: Node3D = get_node_or_null("BodyPivot/ArmPivotR/ElbowPivotR") as Node3D
	var left_leg: Node3D = get_node_or_null("BodyPivot/LegPivotL") as Node3D
	var right_leg: Node3D = get_node_or_null("BodyPivot/LegPivotR") as Node3D
	var tail: Node3D = get_node_or_null("BodyPivot/TailPivot") as Node3D
	var tail_mid: Node3D = get_node_or_null("BodyPivot/TailPivot/TailMidPivot") as Node3D
	var tail_tip: Node3D = get_node_or_null("BodyPivot/TailPivot/TailMidPivot/TailTipPivot") as Node3D
	var head: Node3D = get_node_or_null("BodyPivot/HeadPivot") as Node3D
	var jaw: Node3D = get_node_or_null("BodyPivot/HeadPivot/JawPivot") as Node3D
	var side_head_l: Node3D = get_node_or_null("BodyPivot/HeadPivot/SideHeadL") as Node3D
	var side_head_r: Node3D = get_node_or_null("BodyPivot/HeadPivot/SideHeadR") as Node3D

	var pulse: float = sin(clampf(action_clock / maxf(action_duration, 0.001), 0.0, 1.0) * PI)
	var arm_wave: float = sin(locomotion_phase)
	var arm_wave_other: float = sin(locomotion_phase + PI)

	if left_arm != null:
		left_arm.rotation = Vector3.ZERO
	if right_arm != null:
		right_arm.rotation = Vector3.ZERO
	if left_elbow != null:
		left_elbow.rotation = Vector3.ZERO
	if right_elbow != null:
		right_elbow.rotation = Vector3.ZERO
	if left_leg != null:
		left_leg.rotation = Vector3.ZERO
	if right_leg != null:
		right_leg.rotation = Vector3.ZERO
	if tail != null:
		tail.rotation = Vector3.ZERO
	if tail_mid != null:
		tail_mid.rotation = Vector3.ZERO
	if tail_tip != null:
		tail_tip.rotation = Vector3.ZERO
	if head != null:
		head.rotation = Vector3.ZERO
	if jaw != null:
		jaw.rotation = Vector3.ZERO
	if side_head_l != null:
		side_head_l.rotation = Vector3.ZERO
	if side_head_r != null:
		side_head_r.rotation = Vector3.ZERO

	body.rotation = Vector3.ZERO
	body.position = Vector3.ZERO

	# Idle: slow breathing, loose fingers, small head movements and an S-shaped tail sway.
	if animation_name == "idle" or knocked_down:
		body.position.y = sin(animation_clock * 2.0) * 0.025
		body.rotation.z = sin(animation_clock * 0.55) * 0.018
		if left_arm != null:
			left_arm.rotation.z = sin(animation_clock * 1.15) * 0.035
		if right_arm != null:
			right_arm.rotation.z = sin(animation_clock * 1.15 + 0.8) * 0.035
		if left_elbow != null:
			left_elbow.rotation.z = sin(animation_clock * 1.4) * 0.025
		if right_elbow != null:
			right_elbow.rotation.z = sin(animation_clock * 1.3 + 0.6) * 0.025
		if left_leg != null:
			left_leg.rotation.z = sin(animation_clock * 0.8) * 0.012
		if right_leg != null:
			right_leg.rotation.z = -sin(animation_clock * 0.8) * 0.012
		if tail != null:
			tail.rotation.y = sin(animation_clock * 0.9) * 0.16
		if tail_mid != null:
			tail_mid.rotation.y = sin(animation_clock * 0.9 - 0.6) * 0.12
		if tail_tip != null:
			tail_tip.rotation.y = sin(animation_clock * 1.1 - 1.0) * 0.16
		if head != null:
			head.rotation.x = sin(animation_clock * 1.25) * 0.025
			head.rotation.z = sin(animation_clock * 0.7) * 0.018

	# Slow walk: the arms hang low and sway while the tail steers the body.
	elif walking:
		var gait: float = sin(locomotion_phase)
		body.position.y = absf(sin(locomotion_phase * 2.0)) * 0.045
		body.rotation.z = sin(locomotion_phase) * 0.025
		if left_leg != null:
			left_leg.rotation.z = gait * 0.34
		if right_leg != null:
			right_leg.rotation.z = -gait * 0.34
		if left_arm != null:
			left_arm.rotation.z = gait * 0.13
		if right_arm != null:
			right_arm.rotation.z = -gait * 0.13
		if left_elbow != null:
			left_elbow.rotation.z = -0.09
		if right_elbow != null:
			right_elbow.rotation.z = -0.09
		if tail != null:
			tail.rotation.y = sin(locomotion_phase * 0.62) * 0.42
		if tail_mid != null:
			tail_mid.rotation.y = sin(locomotion_phase * 0.62 - 0.7) * 0.28
		if tail_tip != null:
			tail_tip.rotation.y = sin(locomotion_phase * 0.62 - 1.25) * 0.24
		if head != null:
			head.rotation.x = sin(locomotion_phase * 0.5) * 0.035

	# Run: the huge hands swing alternately down against the ground; the tail whips
	# in the opposite direction to help the creature accelerate.
	elif running:
		body.position.y = absf(sin(locomotion_phase * 2.0)) * 0.075
		body.rotation.z = -0.11 + sin(locomotion_phase) * 0.035
		if left_leg != null:
			left_leg.rotation.z = arm_wave * 0.56
		if right_leg != null:
			right_leg.rotation.z = arm_wave_other * 0.56
		if left_arm != null:
			left_arm.rotation.z = arm_wave * 0.88
			left_arm.rotation.x = arm_wave * 0.12
		if right_arm != null:
			right_arm.rotation.z = arm_wave_other * 0.88
			right_arm.rotation.x = arm_wave_other * 0.12
		if left_elbow != null:
			left_elbow.rotation.z = -0.18 + maxf(0.0, arm_wave) * 0.35
		if right_elbow != null:
			right_elbow.rotation.z = -0.18 + maxf(0.0, arm_wave_other) * 0.35
		if tail != null:
			tail.rotation.y = sin(locomotion_phase * 0.68) * 0.82
		if tail_mid != null:
			tail_mid.rotation.y = sin(locomotion_phase * 0.68 - 0.65) * 0.52
		if tail_tip != null:
			tail_tip.rotation.y = sin(locomotion_phase * 0.68 - 1.1) * 0.42
		if head != null:
			head.rotation.z = -0.07

	# Arm strike: both long arms pull back, then slam forward toward the ground.
	elif animation_name == "claw":
		body.position.y = 0.04 * pulse
		body.rotation.z = -0.08 * pulse
		if left_arm != null:
			left_arm.rotation.z = 0.98 * pulse
			left_arm.rotation.x = -0.18 * pulse
		if right_arm != null:
			right_arm.rotation.z = 0.98 * pulse
			right_arm.rotation.x = 0.18 * pulse
		if left_elbow != null:
			left_elbow.rotation.z = -0.42 * pulse
		if right_elbow != null:
			right_elbow.rotation.z = -0.42 * pulse
		if tail != null:
			tail.rotation.y = -0.28 * pulse

	# Kick: the creature braces with its long arms and drives one leg forward.
	elif animation_name == "kick":
		body.position.y = -0.035 * pulse
		body.rotation.z = -0.12 * pulse
		if left_arm != null:
			left_arm.rotation.z = -0.28 * pulse
		if right_arm != null:
			right_arm.rotation.z = -0.28 * pulse
		if left_leg != null:
			left_leg.rotation.z = -1.05 * pulse
		if right_leg != null:
			right_leg.rotation.z = 0.22 * pulse
		if tail != null:
			tail.rotation.y = -0.34 * pulse
		if tail_mid != null:
			tail_mid.rotation.y = 0.18 * pulse

	# Tail strike: a fast wave travels from the tail base to the pointed tip.
	elif animation_name == "special":
		body.rotation.z = 0.09 * pulse
		if left_arm != null:
			left_arm.rotation.z = -0.24 * pulse
		if right_arm != null:
			right_arm.rotation.z = 0.24 * pulse
		if tail != null:
			tail.rotation.y = sin(action_clock * 13.0) * 0.96
		if tail_mid != null:
			tail_mid.rotation.y = sin(action_clock * 13.0 - 0.7) * 0.76
		if tail_tip != null:
			tail_tip.rotation.y = sin(action_clock * 13.0 - 1.35) * 0.92

	# Bite: the head thrusts forward and the jaw opens before snapping shut.
	elif animation_name == "bite":
		if head != null:
			head.rotation.z = -0.58 * pulse
		if jaw != null:
			jaw.rotation.z = 0.64 * pulse
		body.rotation.z = -0.035 * pulse

	elif animation_name == "roar":
		if head != null:
			head.rotation.z = -0.25 * pulse
		if jaw != null:
			jaw.rotation.z = 0.82 * pulse
		if left_arm != null:
			left_arm.rotation.z = -0.22 * pulse
		if right_arm != null:
			right_arm.rotation.z = -0.22 * pulse

	elif animation_name == "hit":
		body.rotation.z = 0.22 * pulse
		body.position.y = -0.07 * pulse
		if left_arm != null:
			left_arm.rotation.z = -0.42 * pulse
		if right_arm != null:
			right_arm.rotation.z = 0.42 * pulse
		if head != null:
			head.rotation.z = 0.3 * pulse

	elif animation_name == "fall" or knocked_down:
		body.rotation.z = 1.22
		body.position.y = -0.25
		if head != null:
			head.rotation.z = 0.24

	if side_head_l != null:
		side_head_l.rotation.x += sin(animation_clock * 1.15) * 0.025
		side_head_l.rotation.z += sin(animation_clock * 0.8) * 0.018
	if side_head_r != null:
		side_head_r.rotation.x += sin(animation_clock * 1.15 + 0.9) * 0.025
		side_head_r.rotation.z += sin(animation_clock * 0.8 + 0.7) * 0.018

	if action_clock >= action_duration and animation_name != "idle" and animation_name != "walk" and animation_name != "run":
		if animation_name == "fall":
			knocked_down = true
		elif animation_name != "fall":
			animation_name = "idle"
