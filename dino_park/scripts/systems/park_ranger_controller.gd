extends CharacterBody3D

@export var walk_speed: float = 5.2
@export var acceleration: float = 18.0
@export var braking: float = 22.0

var move_input: Vector2 = Vector2.ZERO
var camera_yaw: float = 0.68
var walk_phase: float = 0.0

@onready var visuals: Node3D = $Visuals

func _physics_process(delta: float) -> void:
	var input_vector: Vector2 = move_input.limit_length(1.0)
	var camera_forward: Vector3 = Vector3(-sin(camera_yaw), 0.0, -cos(camera_yaw))
	var camera_right: Vector3 = Vector3(cos(camera_yaw), 0.0, -sin(camera_yaw))
	var direction: Vector3 = (camera_right * input_vector.x + camera_forward * -input_vector.y).normalized()
	var target_velocity: Vector3 = direction * walk_speed
	var rate: float = acceleration if direction.length_squared() > 0.001 else braking
	velocity.x = move_toward(velocity.x, target_velocity.x, rate * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, rate * delta)

	if not is_on_floor():
		var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.35

	if direction.length_squared() > 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), minf(1.0, delta * 10.0))
		walk_phase += delta * 10.0
	move_and_slide()

	if visuals != null:
		if direction.length_squared() > 0.001:
			visuals.position.y = 0.025 + absf(sin(walk_phase)) * 0.035
		else:
			visuals.position.y = 0.0
