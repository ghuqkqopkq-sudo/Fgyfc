extends Node3D

const NPC_SCENE: PackedScene = preload("res://scenes/npc_template.tscn")
const VEHICLE_SCENE: PackedScene = preload("res://scenes/vehicle_template.tscn")

const MAP_NAMES: Array[String] = ["CIDADE INDUSTRIAL", "FLORESTA", "DESERTO", "NEVE"]
const NPC_NAMES: Array[String] = ["CIVIL", "FUJÃO", "PATRULHEIRO", "SOMBRIO", "ZUMBI CARTOON"]
const CAR_NAMES: Array[String] = ["SEDÃ", "PICAPE", "VIATURA", "VAN", "ESPORTIVO", "BUGGY"]
const TOOL_NAMES: Array[String] = [
    "BASTÃO CINÉTICO", "ESCUDO DE PULSO", "DISPERSOR DE PIGMENTO", "GERADOR DE ESPUMA",
    "ÂNCORA MAGNÉTICA", "PRISMA CRIOGÊNICO", "DIFUSOR LUMINOSO", "DOMO DE CONTENÇÃO",
    "RESSONADOR SÔNICO", "NÚCLEO MUTÁVEL"
]
const TOOL_COLORS: Array[Color] = [
    Color("#c78d34"), Color("#42a6bd"), Color("#ad5c80"), Color("#6aa88f"),
    Color("#b89a45"), Color("#6d9fce"), Color("#ce7854"), Color("#8a78bf"),
    Color("#559eaa"), Color("#70a84f")
]
const CAR_COLORS: Array[Color] = [
	Color("#427cba"), Color("#b87842"), Color("#e4e8ef"),
	Color("#6c7c88"), Color("#d84e4e"), Color("#d1a82d")
]

const WALK_SPEED: float = 5.0
const JUMP_SPEED: float = 5.6
const GRAVITY: float = 17.0
const LOOK_SENSITIVITY: float = 0.004

var world_root: Node3D
var player: CharacterBody3D
var camera: Camera3D
var view_model: Node3D
var item_models: Array[Node3D] = []
var hud_layer: CanvasLayer
var hud: Control
var joystick: ColorRect
var joystick_knob: ColorRect
var status_label: Label
var hint_label: Label
var item_button: Button
var menu_panel: PanelContainer
var aim_button: Button
var aim_crosshair: Label

var npcs: Array[Dictionary] = []
var vehicles: Array[Dictionary] = []
var move_input: Vector2 = Vector2.ZERO
var yaw: float = 0.0
var pitch: float = 0.0
var look_touch_id: int = -1
var current_map: int = 0
var current_tool: int = 0
var current_vehicle: RigidBody3D
var is_aiming: bool = false
var aimed_npc: CharacterBody3D
var clock: float = 0.0
var action_cooldown: float = 0.0
var total_actions: int = 0
var dents_total: int = 0
var menu_open: bool = false


func _build_lighting() -> void:
	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#8ca5b4")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#d7e5ee")
	environment.ambient_light_energy = 0.85
	world_env.environment = environment
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)


func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Jogador"
	player.position = Vector3(0.0, 0.0, 7.0)
	add_child(player)

	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.76
	collision.shape = capsule
	collision.position.y = 0.88
	player.add_child(collision)

	camera = Camera3D.new()
	camera.name = "Camera do jogador"
	camera.position = Vector3(0.0, 1.58, 0.0)
	camera.current = true
	camera.fov = 76.0
	player.add_child(camera)

	view_model = Node3D.new()
	view_model.name = "Maos e ferramenta"
	camera.add_child(view_model)
	_build_player_hands()


func _build_player_hands() -> void:
	var skin := _material(Color("#c48d68"))
	var sleeve := _material(Color("#263b50"))
	var glove := _material(Color("#d9b99d"))
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.42, -0.40, -0.58)
		arm.rotation_degrees.z = side * -12.0
		view_model.add_child(arm)
		_make_box(arm, "Manga", Vector3(0.25, 0.27, 0.42), Vector3(0.0, -0.02, 0.10), sleeve)
		_make_box(arm, "Braço", Vector3(0.22, 0.22, 0.34), Vector3(0.0, 0.02, -0.20), skin)
		_make_box(arm, "Antebraço", Vector3(0.21, 0.21, 0.30), Vector3(0.0, 0.02, -0.42), skin)
		_make_box(arm, "Mão", Vector3(0.25, 0.15, 0.22), Vector3(0.0, -0.01, -0.65), glove)
		for finger in range(4):
			var finger_x: float = -0.105 + float(finger) * 0.07
			_make_box(arm, "Dedo", Vector3(0.05, 0.07, 0.13), Vector3(finger_x, -0.04, -0.79), glove)
		_make_box(arm, "Polegar", Vector3(0.07, 0.07, 0.13), Vector3(side * -0.16, 0.01, -0.67), glove, Vector3(0.0, 0.0, side * 22.0))



func _make_box(parent: Node3D, label_text: String, box_size: Vector3, box_position: Vector3, material: Material, box_rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = label_text
	var mesh := BoxMesh.new()
	mesh.size = box_size
	mesh_instance.mesh = mesh
	mesh_instance.position = box_position
	mesh_instance.rotation_degrees = box_rotation
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)
	return mesh_instance


func _add_solid_box(parent: Node3D, label_text: String, box_size: Vector3, box_position: Vector3, material: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label_text
	body.position = box_position
	parent.add_child(body)
	_make_box(body, label_text + " visual", box_size, Vector3.ZERO, material)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	collision.shape = shape
	body.add_child(collision)
	return body


func _make_cylinder(parent: Node3D, label_text: String, radius: float, height: float, position: Vector3, material: Material, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label_text
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	instance.mesh = mesh
	instance.position = position
	instance.rotation_degrees = rotation
	instance.material_override = material
	parent.add_child(instance)
	return instance


func _make_sphere(parent: Node3D, label_text: String, radius: float, position: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label_text
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	instance.mesh = mesh
	instance.position = position
	instance.material_override = material
	parent.add_child(instance)
	return instance


func _material(color: Color, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.54
	material.metallic = metallic
	return material


func _emissive_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color * 0.55
	material.roughness = 0.28
	return material
