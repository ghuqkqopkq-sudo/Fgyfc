extends Node3D

const DinoFactory = preload("res://scripts/dino_factory.gd")
const RangerScene = preload("res://scenes/actors/park_ranger.tscn")
const SAVE_PATH: String = "user://jurassic_park_save.cfg"
const GRID_STEP: float = 2.4

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var camera: Camera3D
var world_environment: WorldEnvironment
var park_root: Node3D
var park_ranger: CharacterBody3D
var park_controls_panel: PanelContainer
var park_move_input: Vector2 = Vector2.ZERO
var saved_ranger_position: Vector3 = Vector3(0.0, 0.0, 14.0)
var autosave_clock: float = 0.0
var battle_root: Node3D
var ui_layer: CanvasLayer
var ui_root: Control
var hud_panel: PanelContainer
var hud_money: Label
var hud_level: Label
var hud_visitors: Label
var menu_panel: PanelContainer
var panel_title: Label
var panel_content: VBoxContainer
var nav_panel: PanelContainer
var battle_hud: PanelContainer
var battle_hud_content: HBoxContainer
var battle_controls_panel: PanelContainer
var battle_status_label: Label
var battle_player_text: Label
var battle_enemy_text: Label
var battle_player_bar: ProgressBar
var battle_enemy_bar: ProgressBar
var battle_toggle_button: Button
var battle_timer_label: Label
var collapse_button: Button

var current_page: String = "park"
var money: int = 1600
var level: int = 1
var xp: int = 0
var visitors: int = 12
var keeper_count: int = 1
var food_stock: int = 8
var reputation: int = 10
var owned_cards: Dictionary = {"triceratops": 1, "raptor": 1, "horror_serpent": 1}
var selected_species: String = "triceratops"
var place_species_id: String = ""
var build_material: String = "wood"
var build_kind: String = "fence"
var build_shape: String = "enclosure"
var build_mode_active: bool = false
var build_anchor: Vector2i = Vector2i.ZERO
var has_build_anchor: bool = false
var build_rotation: float = 0.0
var placed_cells: Dictionary = {}
var park_animals: Array[Dictionary] = []
var saved_park_dinos: Array[Dictionary] = []
var custom_fences: Array[Dictionary] = []
var placed_structures: Array[Node3D] = []
var visitors_3d: Array[Dictionary] = []
var camera_target: Vector3 = Vector3(0.0, 0.0, 0.0)
var camera_yaw: float = 0.68
var camera_pitch: float = 0.98
var camera_distance: float = 25.0
var dragging_camera: bool = false
var previous_pointer: Vector2 = Vector2.ZERO
var panel_collapsed: bool = false
var park_income_clock: float = 0.0
var selected_enemy_species: String = "raptor"
var selected_battle_species: String = "raptor"

# Real-time battle state.
var battle_active: bool = false
var battle_player: Node3D
var battle_enemy: Node3D
var battle_player_id: String = "raptor"
var battle_enemy_id: String = "allosaurus"
var battle_player_health: float = 100.0
var battle_enemy_health: float = 100.0
var battle_player_max: float = 100.0
var battle_enemy_max: float = 100.0
var battle_time_left: float = 60.0
var battle_move_input: Vector2 = Vector2.ZERO
var battle_player_cooldown: float = 0.0
var battle_enemy_cooldown: float = 1.8
var battle_enemy_windup: float = 0.0
var battle_enemy_attack_multiplier: float = 1.0
var battle_enemy_attack_name: String = "Mordida"
var battle_dodge_timer: float = 0.0
var battle_special_charge: float = 0.0
var battle_enemy_status: String = "Observe o adversário."
var battle_over: bool = false

func _ready() -> void:
	rng.randomize()
	_load_save()
	_create_world()
	_create_park()
	_create_park_ranger()
	_create_starting_animals()
	_create_visitors()
	_create_interface()
	_update_camera()
	_update_hud()
	_show_page("park")

func _process(delta: float) -> void:
	if battle_active:
		_update_battle(delta)
	else:
		_update_park_animals(delta)
		_update_park_income(delta)
	if park_ranger != null and is_instance_valid(park_ranger):
		park_ranger.set("move_input", park_move_input if current_page == "park" and not battle_active else Vector2.ZERO)
		park_ranger.set("camera_yaw", camera_yaw)
		if current_page == "park" and not battle_active:
			var ranger_target: Vector3 = park_ranger.position + Vector3(0.0, 0.72, 0.0)
			camera_target = camera_target.lerp(ranger_target, minf(1.0, delta * 8.0))
	if camera != null and not dragging_camera:
		_update_camera()
	autosave_clock += delta
	if autosave_clock >= 12.0:
		autosave_clock = 0.0
		_save_game()

func _notification(what: int) -> void:
	if is_node_ready() and (what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED):
		_save_game()

func _unhandled_input(event: InputEvent) -> void:
	if battle_active:
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			if _pointer_over_ui(touch.position):
				return
			if current_page == "park" and (build_mode_active or place_species_id != ""):
				_try_world_placement(touch.position)
				return
			dragging_camera = true
			previous_pointer = touch.position
		else:
			dragging_camera = false
	elif event is InputEventScreenDrag:
		var screen_drag: InputEventScreenDrag = event as InputEventScreenDrag
		if dragging_camera:
			_rotate_camera(screen_drag.position - previous_pointer)
			previous_pointer = screen_drag.position
		elif current_page == "park" and (build_kind != "" or place_species_id != ""):
			_try_world_placement(screen_drag.position)
	elif event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT:
			if mouse.pressed:
				if _pointer_over_ui(mouse.position):
					return
				if current_page == "park" and (build_mode_active or place_species_id != ""):
					_try_world_placement(mouse.position)
					return
				dragging_camera = true
				previous_pointer = mouse.position
			else:
				dragging_camera = false
		elif mouse.button_index == MOUSE_BUTTON_WHEEL_UP and mouse.pressed:
			camera_distance = maxf(13.0, camera_distance - 1.7)
			_update_camera()
		elif mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN and mouse.pressed:
			camera_distance = minf(42.0, camera_distance + 1.7)
			_update_camera()
	elif event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		if dragging_camera and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_rotate_camera(motion.relative)

func _pointer_over_ui(point: Vector2) -> bool:
	if ui_root == null:
		return false
	for control: Control in [hud_panel, menu_panel, nav_panel, battle_controls_panel, battle_hud, collapse_button, park_controls_panel]:
		if control != null and control.visible and control.get_global_rect().has_point(point):
			return true
	return false

func _rotate_camera(delta: Vector2) -> void:
	camera_yaw -= delta.x * 0.004
	camera_pitch = clampf(camera_pitch + delta.y * 0.0025, 0.42, 1.18)
	_update_camera()

func _create_world() -> void:
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky: Sky = Sky.new()
	var sky_material: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.10, 0.24, 0.35)
	sky_material.sky_horizon_color = Color(0.56, 0.69, 0.72)
	sky_material.ground_bottom_color = Color(0.07, 0.12, 0.09)
	sky_material.ground_horizon_color = Color(0.29, 0.37, 0.29)
	sky_material.sun_angle_max = 24.0
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.67, 0.59)
	environment.ambient_light_energy = 0.66
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.08
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	world_environment = WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-48.0, -31.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 72.0
	add_child(sun)
	camera = Camera3D.new()
	camera.name = "ParkCamera"
	camera.fov = 42.0
	camera.near = 0.1
	camera.far = 180.0
	add_child(camera)

func _create_park() -> void:
	park_root = Node3D.new()
	park_root.name = "ParkWorld"
	add_child(park_root)
	var ground: MeshInstance3D = MeshInstance3D.new()
	ground.name = "GrassTerrain"
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(100.0, 100.0)
	plane.subdivide_width = 60
	plane.subdivide_depth = 60
	ground.mesh = plane
	var grass_shader: Shader = Shader.new()
	grass_shader.code = """
shader_type spatial;
float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}
float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
void fragment() {
    float broad = noise2(UV * 31.0);
    float fine = noise2(UV * 430.0);
    float fleck = hash21(floor(UV * 1150.0));
    vec3 dark_grass = vec3(0.055, 0.15, 0.075);
    vec3 light_grass = vec3(0.19, 0.31, 0.105);
    vec3 grass = mix(dark_grass, light_grass, smoothstep(0.19, 0.84, broad));
    grass *= 0.88 + fine * 0.22;
    grass += vec3(0.025, 0.035, 0.012) * fleck;
    ALBEDO = grass;
    ROUGHNESS = 0.96;
}
"""
	var grass_material: ShaderMaterial = ShaderMaterial.new()
	grass_material.shader = grass_shader
	ground.material_override = grass_material
	ground.position.y = -0.08
	park_root.add_child(ground)
	var ground_body: StaticBody3D = StaticBody3D.new()
	ground_body.name = "GroundCollision"
	ground_body.position = Vector3(0.0, -0.18, 0.0)
	var ground_collision: CollisionShape3D = CollisionShape3D.new()
	var ground_shape: BoxShape3D = BoxShape3D.new()
	ground_shape.size = Vector3(100.0, 0.2, 100.0)
	ground_collision.shape = ground_shape
	ground_body.add_child(ground_collision)
	park_root.add_child(ground_body)
	_create_paths_and_water(park_root)
	_create_visitor_center(park_root)
	_create_landscape(park_root)
	_create_starting_enclosure()
	for fence_data: Dictionary in custom_fences:
		var fence_from: Vector3 = fence_data.get("from", Vector3.ZERO)
		var fence_to: Vector3 = fence_data.get("to", Vector3.ZERO)
		_create_fence_segment(fence_from, fence_to, str(fence_data.get("material", "wood")), bool(fence_data.get("gate", false)))

func _create_paths_and_water(parent: Node3D) -> void:
	var path_material: StandardMaterial3D = DinoFactory.make_material(Color(0.57, 0.49, 0.33))
	var path_main: MeshInstance3D = DinoFactory.add_box(parent, "MainVisitorPath", Vector3(0.0, 0.015, 7.0), Vector3(5.0, 0.12, 30.0), path_material)
	path_main.rotation.y = 0.0
	DinoFactory.add_box(parent, "WestPath", Vector3(-13.0, 0.015, 1.5), Vector3(23.0, 0.12, 3.2), path_material)
	DinoFactory.add_box(parent, "EastPath", Vector3(14.0, 0.015, 1.5), Vector3(23.0, 0.12, 3.2), path_material)
	DinoFactory.add_box(parent, "NorthPath", Vector3(0.0, 0.015, -11.0), Vector3(30.0, 0.12, 2.2), path_material)
	var edge_material: StandardMaterial3D = DinoFactory.make_material(Color(0.34, 0.31, 0.25))
	for side: float in [-1.0, 1.0]:
		DinoFactory.add_box(parent, "PathEdge" + str(side), Vector3(side * 2.52, 0.07, 7.0), Vector3(0.12, 0.08, 30.0), edge_material)
	var water: MeshInstance3D = MeshInstance3D.new()
	water.name = "Lagoon"
	var water_mesh: PlaneMesh = PlaneMesh.new()
	water_mesh.size = Vector2(13.0, 9.0)
	water.mesh = water_mesh
	var water_mat: StandardMaterial3D = DinoFactory.make_material(Color(0.055, 0.24, 0.28, 0.86), 0.24, 0.18)
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.metallic = 0.15
	water.material_override = water_mat
	water.position = Vector3(15.0, -0.015, -15.0)
	water.rotation.x = 0.0
	parent.add_child(water)
	var bank: StandardMaterial3D = DinoFactory.make_material(Color(0.36, 0.35, 0.23))
	for i: int in range(12):
		var angle: float = TAU * float(i) / 12.0
		var rock: MeshInstance3D = DinoFactory.add_sphere(parent, "LagoonBank" + str(i), Vector3(15.0 + cos(angle) * 6.7, 0.03, -15.0 + sin(angle) * 4.7), Vector3(0.7 + rng.randf() * 0.35, 0.3, 0.55), bank, 12)
		rock.rotation.y = angle

func _create_visitor_center(parent: Node3D) -> void:
	var concrete: StandardMaterial3D = DinoFactory.make_material(Color(0.42, 0.46, 0.40))
	var wood: StandardMaterial3D = DinoFactory.make_material(Color(0.28, 0.18, 0.10))
	var glass: StandardMaterial3D = DinoFactory.make_material(Color(0.11, 0.25, 0.28, 0.8), 0.22, 0.25)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var roof: StandardMaterial3D = DinoFactory.make_material(Color(0.22, 0.16, 0.12))
	DinoFactory.add_box(parent, "VisitorCenterBase", Vector3(0.0, 0.72, 18.0), Vector3(13.0, 1.4, 5.5), concrete)
	DinoFactory.add_box(parent, "VisitorCenterUpper", Vector3(0.0, 2.55, 18.0), Vector3(9.0, 2.6, 4.1), wood)
	DinoFactory.add_box(parent, "VisitorCenterRoof", Vector3(0.0, 4.0, 18.0), Vector3(14.0, 0.45, 6.5), roof)
	for x: float in [-4.0, -2.0, 0.0, 2.0, 4.0]:
		DinoFactory.add_box(parent, "Window" + str(x), Vector3(x, 2.45, 15.91), Vector3(1.3, 1.45, 0.07), glass)
	for x: float in [-5.2, 5.2]:
		DinoFactory.add_box(parent, "EntranceColumn" + str(x), Vector3(x, 1.9, 14.9), Vector3(0.34, 3.1, 0.34), concrete)
	var sign: StandardMaterial3D = DinoFactory.make_material(Color(0.09, 0.13, 0.10))
	DinoFactory.add_box(parent, "ParkSign", Vector3(0.0, 3.55, 15.72), Vector3(5.0, 0.8, 0.18), sign)
	for x: float in [-6.0, 6.0]:
		DinoFactory.add_segment(parent, "RoofBeam" + str(x), Vector3(x, 3.6, 14.5), Vector3(x, 3.6, 21.2), 0.12, 0.12, wood)

func _create_landscape(parent: Node3D) -> void:
	var trunk_mat: StandardMaterial3D = DinoFactory.make_material(Color(0.28, 0.19, 0.11))
	var leaf_dark: StandardMaterial3D = DinoFactory.make_material(Color(0.045, 0.18, 0.075))
	var leaf_light: StandardMaterial3D = DinoFactory.make_material(Color(0.16, 0.32, 0.10))
	var rock_mat: StandardMaterial3D = DinoFactory.make_material(Color(0.25, 0.29, 0.25))
	for index: int in range(48):
		var x: float = rng.randf_range(-38.0, 38.0)
		var z: float = rng.randf_range(-34.0, 34.0)
		if absf(x) < 9.0 and z > -19.0 and z < 23.0:
			continue
		if x > 7.0 and x < 23.0 and z > -22.0 and z < -8.0:
			continue
		var height: float = rng.randf_range(2.8, 5.8)
		var trunk: MeshInstance3D = MeshInstance3D.new()
		var trunk_mesh: CylinderMesh = CylinderMesh.new()
		trunk_mesh.top_radius = 0.12
		trunk_mesh.bottom_radius = 0.26
		trunk_mesh.height = height
		trunk_mesh.radial_segments = 9
		trunk.mesh = trunk_mesh
		trunk.material_override = trunk_mat
		trunk.position = Vector3(x, height * 0.5 - 0.08, z)
		trunk.rotation.z = rng.randf_range(-0.1, 0.1)
		parent.add_child(trunk)
		for crown_index: int in range(5):
			var angle: float = TAU * float(crown_index) / 5.0
			var leaf: MeshInstance3D = DinoFactory.add_sphere(parent, "Canopy_%d_%d" % [index, crown_index], Vector3(x + cos(angle) * 1.1, height + rng.randf_range(0.2, 0.8), z + sin(angle) * 1.1), Vector3(1.3, 0.75, 1.15), leaf_light if crown_index % 2 == 0 else leaf_dark, 12)
			leaf.rotation.y = angle
		DinoFactory.add_sphere(parent, "CanopyCenter" + str(index), Vector3(x, height + 0.85, z), Vector3(1.15, 0.9, 1.1), leaf_dark, 14)
	for index: int in range(28):
		var x: float = rng.randf_range(-35.0, 35.0)
		var z: float = rng.randf_range(-31.0, 32.0)
		if absf(x) < 7.0 and z > -10.0 and z < 21.0:
			continue
		var scale_value: float = rng.randf_range(0.55, 1.45)
		var rock: MeshInstance3D = DinoFactory.add_sphere(parent, "BasaltRock" + str(index), Vector3(x, 0.25 * scale_value, z), Vector3(0.9 * scale_value, 0.42 * scale_value, 0.72 * scale_value), rock_mat, 10)
		rock.rotation.y = rng.randf_range(0.0, TAU)
	# Fern beds add detail along the paths and enclosures.
	for index: int in range(35):
		var x: float = rng.randf_range(-24.0, 24.0)
		var z: float = rng.randf_range(-21.0, 14.0)
		if absf(x) < 4.0 and absf(z) < 5.0:
			continue
		_create_fern(parent, Vector3(x, 0.0, z), rng.randf_range(0.65, 1.25), leaf_light, leaf_dark)
	# Low hills form a distant tropical horizon.
	var hill_mat: StandardMaterial3D = DinoFactory.make_material(Color(0.13, 0.22, 0.16))
	for i: int in range(12):
		var x: float = -50.0 + float(i) * 9.0
		var hill: MeshInstance3D = DinoFactory.add_sphere(parent, "DistantHill" + str(i), Vector3(x, -1.2, -43.0 - rng.randf_range(0.0, 7.0)), Vector3(9.0, 5.0, 5.0), hill_mat, 16)
		hill.rotation.y = rng.randf_range(-0.2, 0.2)

func _create_fern(parent: Node3D, position: Vector3, scale_value: float, light: Material, dark: Material) -> void:
	DinoFactory.add_sphere(parent, "FernRoot", position + Vector3(0.0, 0.16 * scale_value, 0.0), Vector3(0.2, 0.18, 0.2) * scale_value, dark, 10)
	for blade: int in range(7):
		var angle: float = TAU * float(blade) / 7.0
		var direction: Vector3 = Vector3(cos(angle), 0.55 + rng.randf_range(0.0, 0.18), sin(angle)).normalized()
		DinoFactory.add_segment(parent, "FernStem", position + Vector3(0.0, 0.08, 0.0), position + direction * 0.7 * scale_value, 0.035 * scale_value, 0.015 * scale_value, dark)
		DinoFactory.add_sphere(parent, "FernLeaf", position + direction * 0.62 * scale_value, Vector3(0.12, 0.36, 0.07) * scale_value, light, 10)

func _create_starting_enclosure() -> void:
	var half: float = GRID_STEP * 2.5
	for i: int in range(5):
		var x0: float = -half + float(i) * GRID_STEP
		_create_fence_segment(Vector3(x0, 0.0, -half), Vector3(x0 + GRID_STEP, 0.0, -half), "wood", false)
		_create_fence_segment(Vector3(x0, 0.0, half), Vector3(x0 + GRID_STEP, 0.0, half), "wood", false)
		_create_fence_segment(Vector3(-half, 0.0, x0), Vector3(-half, 0.0, x0 + GRID_STEP), "wood", false)
		_create_fence_segment(Vector3(half, 0.0, x0), Vector3(half, 0.0, x0 + GRID_STEP), "wood", false)
	_create_fence_segment(Vector3(-GRID_STEP * 0.5, 0.0, half), Vector3(GRID_STEP * 0.5, 0.0, half), "wood", true)
	var feeder_mat: StandardMaterial3D = DinoFactory.make_material(Color(0.31, 0.20, 0.11))
	DinoFactory.add_box(park_root, "FoodTrough", Vector3(2.6, 0.48, -1.5), Vector3(1.8, 0.42, 0.62), feeder_mat)
	DinoFactory.add_box(park_root, "FoodWater", Vector3(-2.7, 0.38, 1.9), Vector3(1.0, 0.2, 0.76), DinoFactory.make_material(Color(0.11, 0.25, 0.21)))

func _create_fence_segment(from: Vector3, to: Vector3, material_name: String, gate: bool) -> void:
	var fence: Node3D = Node3D.new()
	fence.name = "Gate" if gate else "FenceSegment"
	var midpoint: Vector3 = (from + to) * 0.5
	var direction: Vector3 = to - from
	fence.position = midpoint
	fence.rotation.y = atan2(direction.z, direction.x)
	var wood: StandardMaterial3D = DinoFactory.make_material(Color(0.31, 0.20, 0.12))
	var wood_light: StandardMaterial3D = DinoFactory.make_material(Color(0.48, 0.32, 0.18))
	var iron: StandardMaterial3D = DinoFactory.make_material(Color(0.18, 0.23, 0.25), 0.36, 0.72)
	var stone: StandardMaterial3D = DinoFactory.make_material(Color(0.39, 0.41, 0.39))
	var main_mat: Material = wood if material_name == "wood" else iron if material_name == "iron" else stone
	var second_mat: Material = wood_light if material_name == "wood" else iron if material_name == "iron" else DinoFactory.make_material(Color(0.52, 0.54, 0.52))
	var half_width: float = 1.2
	if material_name == "wood":
		for side: float in [-1.0, 1.0]:
			DinoFactory.add_box(fence, "WoodPost", Vector3(side * half_width, 0.65, 0.0), Vector3(0.2, 1.3, 0.22), main_mat)
			DinoFactory.add_box(fence, "PostCap", Vector3(side * half_width, 1.34, 0.0), Vector3(0.29, 0.12, 0.3), second_mat)
		for y: float in [0.42, 0.88]:
			DinoFactory.add_box(fence, "WoodRail", Vector3(0.0, y, 0.0), Vector3(2.36, 0.16, 0.14), second_mat)
		for board: int in range(5):
			var x: float = -0.78 + float(board) * 0.39
			DinoFactory.add_box(fence, "FenceBoard", Vector3(x, 0.67, 0.0), Vector3(0.11, 0.66, 0.13), main_mat)
	elif material_name == "iron":
		for side: float in [-1.0, 1.0]:
			DinoFactory.add_segment(fence, "IronPost", Vector3(side * half_width, 0.0, 0.0), Vector3(side * half_width, 1.55, 0.0), 0.11, 0.11, main_mat)
		for bar: int in range(8):
			var x: float = -0.93 + float(bar) * 0.266
			DinoFactory.add_segment(fence, "IronBar", Vector3(x, 0.05, 0.0), Vector3(x, 1.48, 0.0), 0.035, 0.035, second_mat)
		for y: float in [0.12, 0.75, 1.43]:
			DinoFactory.add_segment(fence, "IronBrace", Vector3(-half_width, y, 0.0), Vector3(half_width, y, 0.0), 0.045, 0.045, main_mat)
	else:
		for side: float in [-1.0, 1.0]:
			DinoFactory.add_box(fence, "StonePillar", Vector3(side * half_width, 0.72, 0.0), Vector3(0.32, 1.45, 0.38), main_mat)
		for y: float in [0.34, 0.86]:
			DinoFactory.add_box(fence, "StoneBlock", Vector3(0.0, y, 0.0), Vector3(2.32, 0.42, 0.33), second_mat)
	if gate:
		var hinge: Node3D = Node3D.new()
		hinge.name = "GateHinge"
		hinge.position = Vector3(-half_width + 0.16, 0.0, 0.0)
		fence.add_child(hinge)
		DinoFactory.add_box(hinge, "GatePanel", Vector3(half_width * 0.85, 0.68, 0.0), Vector3(1.62, 1.3, 0.13), main_mat)
		for y: float in [0.27, 0.69, 1.1]:
			DinoFactory.add_box(hinge, "GateCrossbar", Vector3(half_width * 0.85, y, -0.09), Vector3(1.58, 0.11, 0.1), second_mat)
	park_root.add_child(fence)
	placed_structures.append(fence)

func _create_starting_animals() -> void:
	var serpent_present: bool = false
	if saved_park_dinos.is_empty():
		_spawn_park_dinosaur("triceratops", Vector3(-2.1, 0.0, -1.1))
		_spawn_park_dinosaur("raptor", Vector3(2.0, 0.0, 1.3))
	else:
		for saved_animal: Dictionary in saved_park_dinos:
			var species_id: String = str(saved_animal.get("species", "triceratops"))
			if DinoFactory.species_data().has(species_id):
				_spawn_park_dinosaur(species_id, saved_animal.get("position", Vector3.ZERO), float(saved_animal.get("hunger", 15.0)), float(saved_animal.get("health", 100.0)))
				if species_id == "horror_serpent":
					serpent_present = true
	if not serpent_present and int(owned_cards.get("horror_serpent", 0)) > 0:
		_spawn_park_dinosaur("horror_serpent", Vector3(0.0, 0.0, -3.5))

func _spawn_park_dinosaur(species_id: String, position: Vector3, hunger: float = 15.0, health: float = 100.0) -> Node3D:
	var actor: Node3D = DinoFactory.create_dinosaur(species_id)
	actor.position = position
	var species_data: Dictionary = DinoFactory.get_data(species_id)
	actor.scale = Vector3.ONE * float(species_data.get("world_scale", 1.18 if species_id == "tyrannosaurus" else 1.0))
	park_root.add_child(actor)
	var target: Vector3 = Vector3(rng.randf_range(-4.0, 4.0), 0.0, rng.randf_range(-4.0, 4.0))
	var animal: Dictionary = {"actor": actor, "species": species_id, "target": target, "timer": rng.randf_range(2.0, 6.0), "hunger": hunger, "health": health}
	park_animals.append(animal)
	return actor

func _create_visitors() -> void:
	var skin: StandardMaterial3D = DinoFactory.make_material(Color(0.73, 0.52, 0.36))
	var shirt_materials: Array[Material] = [DinoFactory.make_material(Color(0.18, 0.30, 0.42)), DinoFactory.make_material(Color(0.55, 0.29, 0.12)), DinoFactory.make_material(Color(0.32, 0.42, 0.25))]
	for index: int in range(14):
		var visitor: Node3D = Node3D.new()
		visitor.name = "Visitor" + str(index)
		var shirt: Material = shirt_materials[index % shirt_materials.size()]
		DinoFactory.add_sphere(visitor, "Head", Vector3(0.0, 1.55, 0.0), Vector3(0.17, 0.18, 0.17), skin, 10)
		DinoFactory.add_box(visitor, "Body", Vector3(0.0, 1.16, 0.0), Vector3(0.34, 0.52, 0.23), shirt)
		DinoFactory.add_segment(visitor, "LeftLeg", Vector3(-0.09, 0.92, 0.0), Vector3(-0.11, 0.38, 0.0), 0.07, 0.055, shirt)
		DinoFactory.add_segment(visitor, "RightLeg", Vector3(0.09, 0.92, 0.0), Vector3(0.11, 0.38, 0.0), 0.07, 0.055, shirt)
		visitor.position = Vector3(rng.randf_range(-13.0, 13.0), 0.0, rng.randf_range(6.0, 12.0))
		park_root.add_child(visitor)
		visitors_3d.append({"actor": visitor, "target": Vector3(rng.randf_range(-12.0, 12.0), 0.0, rng.randf_range(-13.0, 13.0)), "timer": rng.randf_range(2.0, 6.0)})

func _update_park_animals(delta: float) -> void:
	for index: int in range(park_animals.size()):
		var animal: Dictionary = park_animals[index]
		var actor: Node3D = animal["actor"] as Node3D
		if not is_instance_valid(actor) or not actor.visible:
			continue
		var timer_value: float = float(animal["timer"]) - delta
		animal["hunger"] = minf(100.0, float(animal.get("hunger", 15.0)) + delta * maxf(0.07, 0.32 - float(keeper_count) * 0.045))
		var target: Vector3 = animal["target"]
		if timer_value <= 0.0:
			target = Vector3(rng.randf_range(-4.0, 4.0), 0.0, rng.randf_range(-4.0, 4.0))
			timer_value = rng.randf_range(3.0, 8.0)
		animal["target"] = target
		animal["timer"] = timer_value
		var offset: Vector3 = target - actor.position
		var current_animation: String = str(actor.get("animation_name"))
		if offset.length() > 0.5:
			var direction: Vector3 = offset.normalized()
			actor.position += direction * delta * 0.58
			actor.rotation.y = lerp_angle(actor.rotation.y, atan2(-direction.z, direction.x), delta * 2.2)
			if current_animation == "idle" or current_animation == "walk" or current_animation == "run":
				actor.call("play_action", "walk")
		else:
			if current_animation == "walk" or current_animation == "run":
				actor.call("play_action", "idle")
		park_animals[index] = animal
	for index: int in range(visitors_3d.size()):
		var person: Dictionary = visitors_3d[index]
		var visitor: Node3D = person["actor"] as Node3D
		var timer_value: float = float(person["timer"]) - delta
		var target: Vector3 = person["target"]
		if timer_value <= 0.0:
			target = Vector3(rng.randf_range(-17.0, 17.0), 0.0, rng.randf_range(-12.0, 17.0))
			timer_value = rng.randf_range(3.0, 7.0)
		person["target"] = target
		person["timer"] = timer_value
		var direction: Vector3 = target - visitor.position
		if direction.length() > 0.45:
			visitor.position += direction.normalized() * delta * 0.8
			visitor.rotation.y = atan2(direction.x, direction.z)
		visitors_3d[index] = person

func _update_park_income(delta: float) -> void:
	park_income_clock += delta
	if park_income_clock >= 18.0:
		park_income_clock = 0.0
		var income: int = 16 + visitors + reputation
		if visitors > 0:
			money += income
			visitors = mini(visitors + 1, 120)
			_update_hud()

func _update_camera() -> void:
	if camera == null:
		return
	var horizontal: float = cos(camera_pitch) * camera_distance
	camera.position = camera_target + Vector3(sin(camera_yaw) * horizontal, sin(camera_pitch) * camera_distance, cos(camera_yaw) * horizontal)
	camera.look_at(camera_target + Vector3(0.0, 1.0, 0.0), Vector3.UP)

# -----------------------------------------------------------------------------
# Interface
# -----------------------------------------------------------------------------

func _create_interface() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 5
	add_child(ui_layer)
	ui_root = Control.new()
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(ui_root)
	hud_panel = PanelContainer.new()
	hud_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud_panel.offset_left = 16.0
	hud_panel.offset_top = 12.0
	hud_panel.offset_right = -16.0
	hud_panel.offset_bottom = 79.0
	hud_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.055, 0.048, 0.9), Color(0.47, 0.61, 0.43, 0.7)))
	ui_root.add_child(hud_panel)
	var hud_row: HBoxContainer = HBoxContainer.new()
	hud_row.add_theme_constant_override("separation", 18)
	hud_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hud_panel.add_child(hud_row)
	hud_money = _new_label("CRÉDITOS  1.600", 18, Color(0.95, 0.83, 0.51))
	hud_level = _new_label("NÍVEL 1  ·  0 / 100 XP", 17, Color(0.85, 0.91, 0.81))
	hud_visitors = _new_label("VISITANTES  12", 16, Color(0.76, 0.85, 0.79))
	hud_row.add_child(hud_money)
	var spacer_a: Control = Control.new()
	spacer_a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_row.add_child(spacer_a)
	hud_row.add_child(hud_level)
	var spacer_b: Control = Control.new()
	spacer_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_row.add_child(spacer_b)
	hud_row.add_child(hud_visitors)
	collapse_button = _make_button("RECOLHER PAINEL", 13, false)
	collapse_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	collapse_button.offset_left = -170.0
	collapse_button.offset_top = 91.0
	collapse_button.offset_right = -18.0
	collapse_button.offset_bottom = 126.0
	collapse_button.pressed.connect(_toggle_panel_collapse)
	ui_root.add_child(collapse_button)
	menu_panel = PanelContainer.new()
	menu_panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	menu_panel.offset_left = 18.0
	menu_panel.offset_top = 136.0
	menu_panel.offset_right = 470.0
	menu_panel.offset_bottom = -112.0
	menu_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.045, 0.04, 0.88), Color(0.52, 0.66, 0.45, 0.75)))
	ui_root.add_child(menu_panel)
	var menu_margin: MarginContainer = MarginContainer.new()
	menu_margin.add_theme_constant_override("margin_left", 18)
	menu_margin.add_theme_constant_override("margin_right", 18)
	menu_margin.add_theme_constant_override("margin_top", 12)
	menu_margin.add_theme_constant_override("margin_bottom", 12)
	menu_panel.add_child(menu_margin)
	var menu_vbox: VBoxContainer = VBoxContainer.new()
	menu_vbox.add_theme_constant_override("separation", 10)
	menu_margin.add_child(menu_vbox)
	panel_title = _new_label("PARQUE", 22, Color(0.92, 0.83, 0.58))
	menu_vbox.add_child(panel_title)
	var divider: ColorRect = ColorRect.new()
	divider.color = Color(0.48, 0.61, 0.4, 0.7)
	divider.custom_minimum_size = Vector2(0.0, 2.0)
	menu_vbox.add_child(divider)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_vbox.add_child(scroll)
	panel_content = VBoxContainer.new()
	panel_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_content.add_theme_constant_override("separation", 9)
	scroll.add_child(panel_content)
	nav_panel = PanelContainer.new()
	nav_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	nav_panel.offset_left = 16.0
	nav_panel.offset_top = -86.0
	nav_panel.offset_right = -16.0
	nav_panel.offset_bottom = -10.0
	nav_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.055, 0.048, 0.96), Color(0.42, 0.57, 0.39, 0.75)))
	ui_root.add_child(nav_panel)
	var nav_row: HBoxContainer = HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 8)
	nav_panel.add_child(nav_row)
	_add_nav_button(nav_row, "PARQUE", "park")
	_add_nav_button(nav_row, "CARTAS", "cards")
	_add_nav_button(nav_row, "CONSTRUÇÃO", "build")
	_add_nav_button(nav_row, "ALIMENTAÇÃO", "care")
	_add_nav_button(nav_row, "BATALHA", "battle")
	_add_nav_button(nav_row, "PROGRESSO", "level")
	_create_battle_hud()
	_create_battle_controls()
	_create_park_controls()

func _create_park_ranger() -> void:
	park_ranger = RangerScene.instantiate() as CharacterBody3D
	if park_ranger == null:
		push_error("Não foi possível carregar a cena do guarda do parque.")
		return
	park_ranger.name = "ParkRanger"
	park_ranger.position = saved_ranger_position
	park_root.add_child(park_ranger)

func _create_park_controls() -> void:
	park_controls_panel = PanelContainer.new()
	park_controls_panel.name = "ParkMovementControls"
	park_controls_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	park_controls_panel.offset_left = 16.0
	park_controls_panel.offset_top = -220.0
	park_controls_panel.offset_right = 154.0
	park_controls_panel.offset_bottom = -96.0
	park_controls_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.035, 0.03, 0.88), Color(0.47, 0.61, 0.43, 0.8)))
	ui_root.add_child(park_controls_panel)
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 7)
	margin.add_theme_constant_override("margin_right", 7)
	margin.add_theme_constant_override("margin_top", 5)
	margin.add_theme_constant_override("margin_bottom", 5)
	park_controls_panel.add_child(margin)
	var layout: VBoxContainer = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 3)
	margin.add_child(layout)
	var title: Label = _new_label("MOVIMENTO", 10, Color(0.82, 0.9, 0.78))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(title)
	var directions: GridContainer = GridContainer.new()
	directions.columns = 2
	directions.add_theme_constant_override("h_separation", 4)
	directions.add_theme_constant_override("v_separation", 4)
	layout.add_child(directions)
	_add_park_hold_button(directions, "↑", Vector2(0.0, -1.0))
	_add_park_hold_button(directions, "←", Vector2(-1.0, 0.0))
	_add_park_hold_button(directions, "↓", Vector2(0.0, 1.0))
	_add_park_hold_button(directions, "→", Vector2(1.0, 0.0))
	park_controls_panel.visible = true

func _add_park_hold_button(parent: GridContainer, label_text: String, direction: Vector2) -> void:
	var button: Button = _make_button(label_text, 22, false)
	button.custom_minimum_size = Vector2(57.0, 45.0)
	button.button_down.connect(func(): park_move_input = direction)
	button.button_up.connect(func():
		if park_move_input == direction:
			park_move_input = Vector2.ZERO
	)
	parent.add_child(button)

func _create_battle_hud() -> void:
	battle_hud = PanelContainer.new()
	battle_hud.set_anchors_preset(Control.PRESET_TOP_WIDE)
	battle_hud.offset_left = 16.0
	battle_hud.offset_top = 94.0
	battle_hud.offset_right = -16.0
	battle_hud.offset_bottom = 145.0
	battle_hud.add_theme_stylebox_override("panel", _panel_style(Color(0.04, 0.025, 0.022, 0.92), Color(0.68, 0.32, 0.18, 0.82)))
	ui_root.add_child(battle_hud)
	battle_hud_content = HBoxContainer.new()
	battle_hud_content.add_theme_constant_override("separation", 12)
	battle_hud.add_child(battle_hud_content)
	var player_box: VBoxContainer = VBoxContainer.new()
	player_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	battle_hud_content.add_child(player_box)
	battle_player_text = _new_label("SUA CRIATURA", 13, Color(0.85, 0.92, 0.82))
	player_box.add_child(battle_player_text)
	battle_player_bar = ProgressBar.new()
	battle_player_bar.custom_minimum_size.y = 16.0
	player_box.add_child(battle_player_bar)
	var middle: VBoxContainer = VBoxContainer.new()
	middle.custom_minimum_size.x = 176.0
	battle_hud_content.add_child(middle)
	battle_timer_label = _new_label("60 SEGUNDOS", 20, Color(0.95, 0.71, 0.38))
	battle_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	middle.add_child(battle_timer_label)
	battle_status_label = _new_label("Observe o adversário.", 10, Color(0.88, 0.82, 0.69))
	battle_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	middle.add_child(battle_status_label)
	battle_toggle_button = _make_button("OCULTAR COMANDOS", 10, false)
	battle_toggle_button.custom_minimum_size = Vector2(160.0, 26.0)
	battle_toggle_button.pressed.connect(_toggle_battle_controls)
	middle.add_child(battle_toggle_button)
	var enemy_box: VBoxContainer = VBoxContainer.new()
	enemy_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	battle_hud_content.add_child(enemy_box)
	battle_enemy_text = _new_label("ADVERSÁRIO", 13, Color(0.95, 0.77, 0.65))
	enemy_box.add_child(battle_enemy_text)
	battle_enemy_bar = ProgressBar.new()
	battle_enemy_bar.custom_minimum_size.y = 16.0
	enemy_box.add_child(battle_enemy_bar)
	battle_hud.visible = false

func _toggle_battle_controls() -> void:
	if battle_controls_panel == null:
		return
	var will_show: bool = not battle_controls_panel.visible
	battle_controls_panel.visible = will_show
	battle_toggle_button.text = "OCULTAR COMANDOS" if will_show else "MOSTRAR COMANDOS"
	camera_distance = 20.5 if will_show else 17.0
	_update_camera()

func _create_battle_controls() -> void:
	if battle_controls_panel != null and is_instance_valid(battle_controls_panel):
		battle_controls_panel.queue_free()
	battle_controls_panel = PanelContainer.new()
	battle_controls_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	battle_controls_panel.offset_left = 12.0
	battle_controls_panel.offset_top = -176.0
	battle_controls_panel.offset_right = -12.0
	battle_controls_panel.offset_bottom = -8.0
	battle_controls_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.03, 0.032, 0.95), Color(0.68, 0.31, 0.2, 0.82)))
	ui_root.add_child(battle_controls_panel)
	var root_row: HBoxContainer = HBoxContainer.new()
	root_row.add_theme_constant_override("separation", 12)
	battle_controls_panel.add_child(root_row)
	var movement: GridContainer = GridContainer.new()
	movement.columns = 2
	movement.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	movement.add_theme_constant_override("h_separation", 5)
	movement.add_theme_constant_override("v_separation", 4)
	root_row.add_child(movement)
	_add_hold_button(movement, "AVANÇAR", Vector2(112, 54), Vector2(0.0, -1.0))
	_add_hold_button(movement, "RECUAR", Vector2(112, 54), Vector2(0.0, 1.0))
	_add_hold_button(movement, "ESQUERDA", Vector2(112, 54), Vector2(-1.0, 0.0))
	_add_hold_button(movement, "DIREITA", Vector2(112, 54), Vector2(1.0, 0.0))
	var action_grid: GridContainer = GridContainer.new()
	action_grid.columns = 2
	action_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_grid.add_theme_constant_override("h_separation", 5)
	action_grid.add_theme_constant_override("v_separation", 4)
	root_row.add_child(action_grid)
	var moves: Array = DinoFactory.get_data(battle_player_id)["moves"]
	_add_battle_action(action_grid, str(moves[0]).to_upper(), "bite")
	_add_battle_action(action_grid, str(moves[1]).to_upper(), "claw")
	if battle_player_id.begins_with("horror_"):
		_add_battle_action(action_grid, "CHUTE", "kick")
	_add_battle_action(action_grid, str(moves[2]).to_upper(), "special")
	_add_battle_action(action_grid, "ESQUIVAR", "dodge")
	battle_controls_panel.visible = false

func _panel_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 7.0
	style.content_margin_bottom = 7.0
	return style

func _new_label(text_value: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label

func _make_button(text_value: String, font_size: int = 15, emphasized: bool = false) -> Button:
	var button: Button = Button.new()
	button.text = text_value
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color(0.92, 0.93, 0.87))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.91, 0.62))
	button.add_theme_stylebox_override("normal", _panel_style(Color(0.12, 0.18, 0.14, 0.96) if not emphasized else Color(0.30, 0.24, 0.12, 0.98), Color(0.35, 0.48, 0.33)))
	button.add_theme_stylebox_override("hover", _panel_style(Color(0.18, 0.28, 0.18, 0.98), Color(0.74, 0.68, 0.42)))
	button.add_theme_stylebox_override("pressed", _panel_style(Color(0.30, 0.22, 0.12, 1.0), Color(0.85, 0.71, 0.36)))
	button.custom_minimum_size = Vector2(0.0, 42.0)
	return button

func _add_nav_button(parent: HBoxContainer, text_value: String, page: String) -> void:
	var button: Button = _make_button(text_value, 14, page == "battle")
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 58.0
	button.pressed.connect(func(): _show_page(page))
	parent.add_child(button)

func _add_hold_button(parent: GridContainer, text_value: String, size: Vector2, direction: Vector2) -> void:
	var button: Button = _make_button(text_value, 13, false)
	button.custom_minimum_size = size
	button.button_down.connect(func(): battle_move_input = direction)
	button.button_up.connect(func(): battle_move_input = Vector2.ZERO)
	parent.add_child(button)

func _add_battle_action(parent: GridContainer, text_value: String, action: String) -> void:
	var button: Button = _make_button(text_value, 14, action == "special")
	button.custom_minimum_size = Vector2(112.0, 54.0)
	button.pressed.connect(func(): _player_battle_action(action))
	parent.add_child(button)

func _toggle_panel_collapse() -> void:
	panel_collapsed = not panel_collapsed
	menu_panel.visible = not panel_collapsed and current_page != "park"
	collapse_button.text = "MOSTRAR PAINEL" if panel_collapsed else "RECOLHER PAINEL"

func _update_hud() -> void:
	if hud_money != null:
		hud_money.text = "CRÉDITOS  " + _format_number(money)
		hud_level.text = "NÍVEL " + str(level) + "  ·  " + str(xp) + " / " + str(_xp_goal()) + " XP"
		hud_visitors.text = "VISITANTES  " + str(visitors)

func _format_number(value: int) -> String:
	var source: String = str(value)
	var result: String = ""
	var count: int = 0
	for index: int in range(source.length() - 1, -1, -1):
		result = source.substr(index, 1) + result
		count += 1
		if count % 3 == 0 and index > 0:
			result = "." + result
	return result

func _clear_panel() -> void:
	for child: Node in panel_content.get_children():
		child.queue_free()

func _add_page_label(text_value: String, size: int = 16, color: Color = Color(0.84, 0.89, 0.82)) -> Label:
	var label: Label = _new_label(text_value, size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel_content.add_child(label)
	return label

func _add_page_button(text_value: String, callback: Callable, emphasized: bool = false) -> Button:
	var button: Button = _make_button(text_value, 14, emphasized)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	panel_content.add_child(button)
	return button

func _add_card_panel(species_id: String, locked: bool = false) -> void:
	var data: Dictionary = DinoFactory.get_data(species_id)
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.12, 0.10, 0.95), Color(0.43, 0.55, 0.36)))
	panel_content.add_child(card)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	var portrait: SubViewportContainer = SubViewportContainer.new()
	portrait.custom_minimum_size = Vector2(120.0, 138.0)
	portrait.stretch = true
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(240, 276)
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	portrait.add_child(viewport)
	var preview_world: Node3D = Node3D.new()
	viewport.add_child(preview_world)
	var preview_environment: WorldEnvironment = WorldEnvironment.new()
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	var card_color: Color = data["color"]
	environment.background_color = Color(card_color.r * 0.38, card_color.g * 0.42, card_color.b * 0.42, 1.0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.74, 0.78, 0.72)
	environment.ambient_light_energy = 0.8
	preview_environment.environment = environment
	preview_world.add_child(preview_environment)
	var preview_light: DirectionalLight3D = DirectionalLight3D.new()
	preview_light.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	preview_light.light_energy = 1.65
	preview_world.add_child(preview_light)
	var preview_camera: Camera3D = Camera3D.new()
	preview_camera.position = Vector3(0.0, 2.2, 6.2)
	preview_camera.fov = 34.0
	preview_world.add_child(preview_camera)
	preview_camera.current = true
	preview_camera.look_at(Vector3(0.0, 1.45, 0.0), Vector3.UP)
	var preview_dino: Node3D = DinoFactory.create_dinosaur(species_id)
	preview_dino.scale = Vector3.ONE * float(data.get("preview_scale", 0.49 if species_id != "tyrannosaurus" and species_id != "brachiosaurus" else 0.42))
	preview_dino.rotation.y = -0.18
	preview_dino.position = Vector3(0.0, -0.12, 0.0)
	preview_world.add_child(preview_dino)
	row.add_child(portrait)
	var text_column: VBoxContainer = VBoxContainer.new()
	text_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text_column)
	var name_label: Label = _new_label(str(data["name"]).to_upper(), 17, Color(0.96, 0.87, 0.62))
	text_column.add_child(name_label)
	var detail: Label = _new_label(str(data["class"]) + "  ·  NÍVEL " + str(data["level"]), 12, Color(0.68, 0.8, 0.67))
	text_column.add_child(detail)
	var owned_count: int = int(owned_cards.get(species_id, 0))
	var state_text: String = "CARTAS: " + str(owned_count) if owned_count > 0 else "AINDA NÃO CAPTURADO"
	if locked:
		state_text = "BLOQUEADO ATÉ O NÍVEL " + str(data["level"])
	var state_label: Label = _new_label(state_text, 13, Color(0.82, 0.82, 0.75))
	text_column.add_child(state_label)
	var description: Label = _new_label(str(data["description"]), 12, Color(0.69, 0.75, 0.67))
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_column.add_child(description)
	var stats_label: Label = _new_label("VIDA %d  ·  ATAQUE %d  ·  DEFESA %d" % [int(data["health"]), int(data["attack"]), int(data["defense"])], 11, Color(0.8, 0.81, 0.69))
	text_column.add_child(stats_label)
	var select_button: Button = _make_button("BLOQUEADO" if locked else "SELECIONAR PARA O PARQUE", 12, not locked)
	select_button.disabled = locked or owned_count <= 0
	select_button.pressed.connect(func(): _select_species_to_place(species_id))
	text_column.add_child(select_button)

func _show_page(page: String) -> void:
	if battle_active and page != "battle":
		return
	current_page = page
	panel_collapsed = false
	collapse_button.visible = page != "park" and page != "battle"
	collapse_button.text = "RECOLHER PAINEL"
	menu_panel.visible = page != "park" and (page != "battle" or not battle_active)
	if park_controls_panel != null:
		park_controls_panel.visible = page == "park" and not battle_active
	if page != "park" or battle_active:
		park_move_input = Vector2.ZERO
	nav_panel.visible = not battle_active
	battle_hud.visible = page == "battle" and battle_active
	battle_controls_panel.visible = page == "battle" and battle_active
	if page == "park":
		panel_title.text = "PARQUE"
		if park_root != null:
			park_root.visible = true
		if battle_root != null:
			battle_root.visible = false
		camera_target = park_ranger.position + Vector3(0.0, 0.72, 0.0) if park_ranger != null and is_instance_valid(park_ranger) else Vector3.ZERO
		camera_distance = 25.0
		camera_pitch = 0.98
		_update_camera()
		return
	if page == "cards":
		_render_cards_page()
	elif page == "build":
		_render_build_page()
	elif page == "care":
		_render_care_page()
	elif page == "battle" and not battle_active:
		_render_battle_setup()
	elif page == "level":
		_render_level_page()
	if panel_collapsed:
		menu_panel.visible = false

func _render_cards_page() -> void:
	panel_title.text = "COLEÇÃO DE CRIATURAS"
	_clear_panel()
	_add_page_label("Cada criatura possui sua própria carta, atributos e estilo de combate. Capturas são limitadas ao seu nível atual.", 14)
	var pack_row: HBoxContainer = HBoxContainer.new()
	pack_row.add_theme_constant_override("separation", 12)
	panel_content.add_child(pack_row)
	var pack_title: Label = _new_label("PACOTE DE CAPTURA  ·  250 CRÉDITOS", 15, Color(0.95, 0.83, 0.51))
	pack_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pack_row.add_child(pack_title)
	var pack_button: Button = _make_button("CAPTURAR CARTA", 13, true)
	pack_button.custom_minimum_size.x = 170.0
	pack_button.pressed.connect(_capture_card)
	pack_row.add_child(pack_button)
	_add_page_label("DINOSSAUROS E ENTIDADES DISPONÍVEIS", 15, Color(0.71, 0.85, 0.68))
	var species: Dictionary = DinoFactory.species_data()
	var order: Array[String] = ["triceratops", "raptor", "stegosaurus", "allosaurus", "brachiosaurus", "pteranodon", "tyrannosaurus", "mosasaurus", "ankylosaurus", "spinosaurus", "horror_serpent", "horror_horned", "horror_loom", "horror_twins", "horror_watcher"]
	for species_id: String in order:
		var data: Dictionary = species[species_id]
		var locked: bool = level < int(data["level"])
		_add_card_panel(species_id, locked)

func _render_build_page() -> void:
	panel_title.text = "CONSTRUÇÃO DO PARQUE"
	_clear_panel()
	_add_page_label("Desenhe cercados tocando no ponto inicial e no ponto final. Os segmentos se unem automaticamente, formando uma linha contínua.", 14)
	_add_page_label("MATERIAL DAS CERCAS", 15, Color(0.74, 0.86, 0.69))
	var materials: Array[Dictionary] = [
		{"id":"wood", "name":"MADEIRA", "cost":"30 / SEGMENTO"},
		{"id":"iron", "name":"FERRO", "cost":"65 / SEGMENTO"},
		{"id":"stone", "name":"PEDRA", "cost":"90 / SEGMENTO"}
	]
	for material: Dictionary in materials:
		var material_id: String = str(material["id"])
		var button: Button = _make_button(str(material["name"]) + "  ·  " + str(material["cost"]) + ("  [SELECIONADA]" if build_material == material_id else ""), 13, build_material == material_id)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func(): _set_build_material(material_id))
		panel_content.add_child(button)
	_add_page_label("FORMATO DA CONSTRUÇÃO", 15, Color(0.74, 0.86, 0.69))
	var shape_row: HBoxContainer = HBoxContainer.new()
	shape_row.add_theme_constant_override("separation", 8)
	panel_content.add_child(shape_row)
	var enclosure_button: Button = _make_button("CERCADO COMPLETO", 12, build_shape == "enclosure")
	enclosure_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enclosure_button.pressed.connect(func():
		build_shape = "enclosure"
		_render_build_page()
	)
	shape_row.add_child(enclosure_button)
	var line_button: Button = _make_button("LINHA", 12, build_shape == "line")
	line_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line_button.pressed.connect(func():
		build_shape = "line"
		_render_build_page()
	)
	shape_row.add_child(line_button)
	_add_page_label("TIPO DE ESTRUTURA", 15, Color(0.74, 0.86, 0.69))
	var kind_row: HBoxContainer = HBoxContainer.new()
	kind_row.add_theme_constant_override("separation", 8)
	panel_content.add_child(kind_row)
	var fence_button: Button = _make_button("CERCA", 13, build_kind == "fence")
	fence_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fence_button.pressed.connect(func(): _set_build_kind("fence"))
	kind_row.add_child(fence_button)
	var gate_button: Button = _make_button("PORTÃO", 13, build_kind == "gate")
	gate_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gate_button.pressed.connect(func(): _set_build_kind("gate"))
	kind_row.add_child(gate_button)
	var gate_cost: int = _gate_cost(build_material)
	_add_page_label("PORTÃO " + build_material.to_upper() + "  ·  " + str(gate_cost) + " CRÉDITOS", 13, Color(0.82, 0.77, 0.57))
	_add_page_label("ROTAÇÃO: " + ("0°" if is_zero_approx(build_rotation) else "90°"), 13)
	var utility_row: HBoxContainer = HBoxContainer.new()
	utility_row.add_theme_constant_override("separation", 8)
	panel_content.add_child(utility_row)
	var rotate_button: Button = _make_button("GIRAR 90 GRAUS", 12, false)
	rotate_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rotate_button.visible = build_shape == "line"
	rotate_button.pressed.connect(func():
		build_rotation = fposmod(build_rotation + PI * 0.5, TAU)
		_render_build_page()
	)
	utility_row.add_child(rotate_button)
	var cancel_button: Button = _make_button("CANCELAR LINHA", 12, false)
	cancel_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_button.pressed.connect(func():
		has_build_anchor = false
		place_species_id = ""
		_add_page_label("Ponto inicial removido.", 13)
	)
	utility_row.add_child(cancel_button)
	var placement_help: String = "Toque em dois cantos opostos do terreno para fechar automaticamente os quatro lados do cercado." if build_shape == "enclosure" else "Toque no início e no final da linha. Os segmentos serão conectados sem espaços."
	_add_page_label(placement_help, 13, Color(0.9, 0.82, 0.59))
	_add_page_button("COLOCAR NO TERRENO", _activate_build_mode, true)
	_add_page_button("VOLTAR AO PARQUE", func(): _show_page("park"))

func _render_battle_setup() -> void:
	panel_title.text = "ARENA DE COMBATE"
	_clear_panel()
	_add_page_label("Escolha a criatura que vai controlar e o adversário. A batalha acontece em tempo real, com movimento livre e comandos na parte inferior da tela.", 14)
	_add_page_label("SEU DINOSSAURO", 15, Color(0.74, 0.86, 0.69))
	var all: Dictionary = DinoFactory.species_data()
	for species_id: String in ["triceratops", "raptor", "stegosaurus", "allosaurus", "brachiosaurus", "pteranodon", "tyrannosaurus", "mosasaurus", "ankylosaurus", "spinosaurus", "horror_serpent", "horror_horned", "horror_loom", "horror_twins", "horror_watcher"]:
		if int(owned_cards.get(species_id, 0)) <= 0 or level < int(all[species_id]["level"]):
			continue
		var choice: Button = _make_button(str(all[species_id]["name"]) + ("  [SELECIONADO]" if selected_battle_species == species_id else ""), 13, selected_battle_species == species_id)
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice.pressed.connect(func():
			selected_battle_species = species_id
			_render_battle_setup()
		)
		panel_content.add_child(choice)
	_add_page_label("ADVERSÁRIO", 15, Color(0.74, 0.86, 0.69))
	for species_id: String in ["raptor", "allosaurus", "stegosaurus", "triceratops", "brachiosaurus", "pteranodon", "tyrannosaurus", "mosasaurus", "ankylosaurus", "spinosaurus", "horror_serpent", "horror_horned", "horror_loom", "horror_twins", "horror_watcher"]:
		var data: Dictionary = all[species_id]
		if level < int(data["level"]):
			continue
		var enemy_choice: Button = _make_button(str(data["name"]) + ("  [ADVERSÁRIO]" if selected_enemy_species == species_id else ""), 13, selected_enemy_species == species_id)
		enemy_choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		enemy_choice.pressed.connect(func():
			selected_enemy_species = species_id
			_render_battle_setup()
		)
		panel_content.add_child(enemy_choice)
	_add_page_button("INICIAR BATALHA", _start_battle, true)
	_add_page_button("VOLTAR AO PARQUE", func(): _show_page("park"))


func _render_care_page() -> void:
	panel_title.text = "ALIMENTAÇÃO E TRATADORES"
	_clear_panel()
	_add_page_label("Mantenha as criaturas alimentadas para que continuem saudáveis e o parque possa receber visitantes.", 14)
	_add_page_label("ESTOQUE DE ALIMENTO  ·  " + str(food_stock) + " UNIDADES", 18, Color(0.95, 0.83, 0.51))
	_add_page_button("COMPRAR 5 UNIDADES  ·  100 CRÉDITOS", func():
		if money >= 100:
			money -= 100
			food_stock += 5
			_update_hud()
			_render_care_page()
			_save_game()
		else:
			_notify("Créditos insuficientes para comprar alimento.")
	)
	_add_page_label("EQUIPE DE TRATADORES  ·  " + str(keeper_count), 16, Color(0.74, 0.86, 0.69))
	_add_page_button("CONTRATAR TRATADOR  ·  220 CRÉDITOS", func():
		if money >= 220:
			money -= 220
			keeper_count += 1
			_update_hud()
			_render_care_page()
			_save_game()
		else:
			_notify("Créditos insuficientes para contratar.")
	)
	_add_page_label("CRIATURAS DO PARQUE", 15, Color(0.74, 0.86, 0.69))
	for index: int in range(park_animals.size()):
		var animal: Dictionary = park_animals[index]
		var data: Dictionary = DinoFactory.get_data(str(animal["species"]))
		var hunger: float = float(animal.get("hunger", 15.0))
		_add_page_label(str(data["name"]) + "  ·  FOME " + str(int(hunger)) + "%", 13)
		var hunger_bar: ProgressBar = ProgressBar.new()
		hunger_bar.min_value = 0.0
		hunger_bar.max_value = 100.0
		hunger_bar.value = hunger
		hunger_bar.custom_minimum_size.y = 14.0
		panel_content.add_child(hunger_bar)
		var animal_index: int = index
		_add_page_button("ALIMENTAR  ·  1 UNIDADE", func(): _feed_animal(animal_index))

func _feed_animal(index: int) -> void:
	if index < 0 or index >= park_animals.size():
		return
	if food_stock <= 0:
		_notify("Seu estoque está vazio. Compre mais alimento.")
		return
	var animal: Dictionary = park_animals[index]
	animal["hunger"] = maxf(0.0, float(animal.get("hunger", 15.0)) - 65.0)
	animal["health"] = minf(100.0, float(animal.get("health", 100.0)) + 8.0)
	park_animals[index] = animal
	food_stock -= 1
	_notify("Alimento entregue ao " + str(DinoFactory.get_data(str(animal["species"]))["name"]) + ".")
	_render_care_page()
	_save_game()

func _render_level_page() -> void:
	panel_title.text = "EVOLUÇÃO DO PARQUE"
	_clear_panel()
	_add_page_label("NÍVEL ATUAL  " + str(level), 24, Color(0.96, 0.84, 0.56))
	_add_page_label("EXPERIÊNCIA  " + str(xp) + " / " + str(_xp_goal()) + " XP", 16)
	var progress: ProgressBar = ProgressBar.new()
	progress.min_value = 0.0
	progress.max_value = float(_xp_goal())
	progress.value = float(xp)
	progress.custom_minimum_size.y = 20.0
	panel_content.add_child(progress)
	_add_page_label("NÍVEL 1", 15, Color(0.76, 0.87, 0.68))
	_add_page_label("Triceratops e Velociraptor estão disponíveis para captura e treinamento.", 14)
	_add_page_label("NÍVEL 2", 15, Color(0.76, 0.87, 0.68))
	_add_page_label("Desbloqueia Stegosaurus e Allosaurus. Continue vencendo batalhas e administrando o parque.", 14)
	_add_page_label("NÍVEIS FUTUROS", 15, Color(0.76, 0.87, 0.68))
	_add_page_label("Nível 3: Brachiosaurus e Pteranodon. Nível 4: Tyrannosaurus e Mosasaurus. Nível 5: Ankylosaurus e Spinosaurus. Categorias futuras incluem gigantes, voadores e aquáticos.", 14)
	_add_page_button("VOLTAR AO PARQUE", func(): _show_page("park"))

func _activate_build_mode() -> void:
	build_mode_active = true
	has_build_anchor = false
	_show_page("park")
	_notify("Modo de construção ativo. Marque o início e o final no terreno.")

func _set_build_material(material_id: String) -> void:
	build_material = material_id
	build_kind = "fence"
	_render_build_page()

func _set_build_kind(kind: String) -> void:
	build_kind = kind
	_render_build_page()

func _select_species_to_place(species_id: String) -> void:
	if int(owned_cards.get(species_id, 0)) <= 0:
		return
	place_species_id = species_id
	has_build_anchor = false
	_show_page("park")
	var message: Label = _new_label("POSICIONAR " + str(DinoFactory.get_data(species_id)["name"]) + ": toque no local do cercado.", 15, Color(0.96, 0.82, 0.51))
	message.set_anchors_preset(Control.PRESET_TOP_WIDE)
	message.offset_left = 24.0
	message.offset_top = 96.0
	message.offset_right = -24.0
	message.offset_bottom = 128.0
	ui_root.add_child(message)
	get_tree().create_timer(3.8).timeout.connect(func():
		if is_instance_valid(message):
			message.queue_free()
	)

func _capture_card() -> void:
	if money < 250:
		_notify("Créditos insuficientes para capturar uma carta.")
		return
	money -= 250
	var pool: Array[String] = ["triceratops", "raptor"]
	if level >= 2:
		pool.append("stegosaurus")
		pool.append("allosaurus")
	if level >= 3:
		pool.append("brachiosaurus")
		pool.append("pteranodon")
	if level >= 4:
		pool.append("tyrannosaurus")
		pool.append("mosasaurus")
	if level >= 5:
		pool.append("ankylosaurus")
		pool.append("spinosaurus")
		pool.append("horror_watcher")
	if level >= 4:
		pool.append("horror_twins")
	if level >= 3:
		pool.append("horror_loom")
	if level >= 2:
		pool.append("horror_horned")
	pool.append("horror_serpent")
	var species_id: String = pool[rng.randi_range(0, pool.size() - 1)]
	owned_cards[species_id] = int(owned_cards.get(species_id, 0)) + 1
	_add_xp(15)
	_update_hud()
	_render_cards_page()
	_notify("Carta capturada: " + str(DinoFactory.get_data(species_id)["name"]) + ".")
	_save_game()

func _gate_cost(material_id: String) -> int:
	if material_id == "wood":
		return 120
	if material_id == "iron":
		return 240
	return 320

func _try_world_placement(screen_position: Vector2) -> void:
	if camera == null:
		return
	var origin: Vector3 = camera.project_ray_origin(screen_position)
	var direction: Vector3 = camera.project_ray_normal(screen_position)
	var ground_plane: Plane = Plane(Vector3.UP, 0.0)
	var hit: Variant = ground_plane.intersects_ray(origin, direction)
	if hit == null:
		return
	var position: Vector3 = hit
	position.x = roundf(position.x / GRID_STEP) * GRID_STEP
	position.z = roundf(position.z / GRID_STEP) * GRID_STEP
	if place_species_id != "":
		_move_owned_dinosaur(place_species_id, position)
		place_species_id = ""
		return
	if not build_mode_active:
		return
	var cell: Vector2i = Vector2i(roundi(position.x / GRID_STEP), roundi(position.z / GRID_STEP))
	if not has_build_anchor:
		build_anchor = cell
		has_build_anchor = true
		_notify("Ponto inicial marcado. Agora toque no ponto final da cerca.")
	else:
		_place_fence_line(build_anchor, cell)
		has_build_anchor = false
		_save_game()
		if current_page == "build":
			_render_build_page()

func _move_owned_dinosaur(species_id: String, position: Vector3) -> void:
	var matching: Array[Dictionary] = []
	for animal: Dictionary in park_animals:
		if str(animal["species"]) == species_id:
			matching.append(animal)
	if matching.size() < int(owned_cards.get(species_id, 0)):
		var new_actor: Node3D = _spawn_park_dinosaur(species_id, position)
		new_actor.visible = true
		_notify("Uma nova criatura foi colocada no parque.")
	else:
		var actor: Node3D = matching[0]["actor"] as Node3D
		actor.position = position
		matching[0]["target"] = position + Vector3(rng.randf_range(-2.0, 2.0), 0.0, rng.randf_range(-2.0, 2.0))
		_notify("Dinossauro reposicionado no cercado.")
	_save_game()

func _place_fence_line(start: Vector2i, finish: Vector2i) -> void:
	if build_shape == "enclosure":
		_place_fence_enclosure(start, finish)
		return
	var delta: Vector2i = finish - start
	if is_zero_approx(build_rotation):
		finish.y = start.y
	else:
		finish.x = start.x
	delta = finish - start
	var steps: int = maxi(absi(delta.x), absi(delta.y))
	if steps <= 0:
		_notify("Escolha um ponto final diferente do inicial.")
		return
	if steps > 25:
		_notify("A linha ficou muito longa. Construa em trechos menores.")
		return
	var unit: Vector2 = Vector2(float(delta.x), float(delta.y)).normalized()
	var cost: int = 30 if build_material == "wood" else 65 if build_material == "iron" else 90
	if build_kind == "gate":
		cost = _gate_cost(build_material)
	var total_cost: int = cost * steps
	if build_kind == "gate":
		var fence_cost: int = 30 if build_material == "wood" else 65 if build_material == "iron" else 90
		total_cost = _gate_cost(build_material) + fence_cost * maxi(steps - 1, 0)
	if money < total_cost:
		_notify("Créditos insuficientes. Custo: " + str(total_cost) + ".")
		return
	money -= total_cost
	for i: int in range(steps):
		var a: Vector2 = Vector2(start.x, start.y) + unit * float(i)
		var b: Vector2 = Vector2(start.x, start.y) + unit * float(i + 1)
		var from: Vector3 = Vector3(a.x * GRID_STEP, 0.0, a.y * GRID_STEP)
		var to: Vector3 = Vector3(b.x * GRID_STEP, 0.0, b.y * GRID_STEP)
		var is_gate: bool = build_kind == "gate" and i == steps - 1
		_create_fence_segment(from, to, build_material, is_gate)
		custom_fences.append({"from": from, "to": to, "material": build_material, "gate": is_gate})
	_update_hud()
	build_mode_active = false
	_notify("Cercado construído. Os segmentos ficaram conectados. Custo: " + str(total_cost) + " créditos.")
	_save_game()
	_show_page("park")


func _place_fence_enclosure(first: Vector2i, second: Vector2i) -> void:
	var min_x: int = mini(first.x, second.x)
	var max_x: int = maxi(first.x, second.x)
	var min_z: int = mini(first.y, second.y)
	var max_z: int = maxi(first.y, second.y)
	var width: int = max_x - min_x
	var depth: int = max_z - min_z
	if width < 2 or depth < 2:
		_notify("O cercado precisa ter pelo menos dois segmentos em cada lado.")
		return
	if width > 18 or depth > 18:
		_notify("O cercado ficou grande demais. Use lados menores.")
		return
	var total_segments: int = width * 2 + depth * 2
	var fence_cost: int = 30 if build_material == "wood" else 65 if build_material == "iron" else 90
	var gate_cost: int = _gate_cost(build_material)
	var total_cost: int = fence_cost * total_segments
	if build_kind == "gate":
		total_cost = fence_cost * (total_segments - 1) + gate_cost
	if money < total_cost:
		_notify("Créditos insuficientes. O cercado custa " + str(total_cost) + ".")
		return
	money -= total_cost
	var gate_index: int = int(floor(float(width) * 0.5))
	for x: int in range(width):
		var a: Vector3 = Vector3(float(min_x + x) * GRID_STEP, 0.0, float(min_z) * GRID_STEP)
		var b: Vector3 = Vector3(float(min_x + x + 1) * GRID_STEP, 0.0, float(min_z) * GRID_STEP)
		var gate_here: bool = build_kind == "gate" and x == gate_index
		_create_fence_segment(a, b, build_material, gate_here)
		custom_fences.append({"from": a, "to": b, "material": build_material, "gate": gate_here})
	for x: int in range(width):
		var a: Vector3 = Vector3(float(min_x + x) * GRID_STEP, 0.0, float(max_z) * GRID_STEP)
		var b: Vector3 = Vector3(float(min_x + x + 1) * GRID_STEP, 0.0, float(max_z) * GRID_STEP)
		_create_fence_segment(a, b, build_material, false)
		custom_fences.append({"from": a, "to": b, "material": build_material, "gate": false})
	for z: int in range(depth):
		var a: Vector3 = Vector3(float(min_x) * GRID_STEP, 0.0, float(min_z + z) * GRID_STEP)
		var b: Vector3 = Vector3(float(min_x) * GRID_STEP, 0.0, float(min_z + z + 1) * GRID_STEP)
		_create_fence_segment(a, b, build_material, false)
		custom_fences.append({"from": a, "to": b, "material": build_material, "gate": false})
	for z: int in range(depth):
		var a: Vector3 = Vector3(float(max_x) * GRID_STEP, 0.0, float(min_z + z) * GRID_STEP)
		var b: Vector3 = Vector3(float(max_x) * GRID_STEP, 0.0, float(min_z + z + 1) * GRID_STEP)
		_create_fence_segment(a, b, build_material, false)
		custom_fences.append({"from": a, "to": b, "material": build_material, "gate": false})
	has_build_anchor = false
	build_mode_active = false
	_update_hud()
	_notify("Cercado fechado construído com " + str(total_segments) + " segmentos. Custo: " + str(total_cost) + " créditos.")
	_save_game()
	_show_page("park")

# -----------------------------------------------------------------------------
# Combat arena: direct movement and species-specific actions.
# -----------------------------------------------------------------------------

func _start_battle() -> void:
	if battle_active:
		return
	if int(owned_cards.get(selected_battle_species, 0)) <= 0:
		_notify("Você ainda não possui essa criatura.")
		return
	battle_active = true
	battle_over = false
	battle_player_id = selected_battle_species
	battle_enemy_id = selected_enemy_species
	var player_data: Dictionary = DinoFactory.get_data(battle_player_id)
	var enemy_data: Dictionary = DinoFactory.get_data(battle_enemy_id)
	battle_player_max = float(player_data["health"])
	battle_enemy_max = float(enemy_data["health"])
	battle_player_health = battle_player_max
	battle_enemy_health = battle_enemy_max
	battle_time_left = 60.0
	battle_player_cooldown = 0.0
	battle_enemy_cooldown = 1.6
	battle_enemy_windup = 0.0
	battle_enemy_attack_multiplier = 1.0
	battle_enemy_attack_name = "Mordida"
	battle_dodge_timer = 0.0
	battle_special_charge = 0.0
	battle_enemy_status = "A luta começou. Controle seu dinossauro pelos comandos abaixo."
	battle_move_input = Vector2.ZERO
	park_root.visible = false
	battle_root = Node3D.new()
	battle_root.name = "BattleArena"
	add_child(battle_root)
	_create_battle_environment()
	battle_player = DinoFactory.create_dinosaur(battle_player_id)
	battle_enemy = DinoFactory.create_dinosaur(battle_enemy_id)
	battle_player.name = "PlayerDinosaur"
	battle_enemy.name = "EnemyDinosaur"
	battle_player.scale = Vector3.ONE * float(player_data.get("world_scale", 1.0))
	battle_enemy.scale = Vector3.ONE * float(enemy_data.get("world_scale", 1.0))
	battle_player.position = Vector3(-4.2, 0.0, 0.0)
	battle_enemy.position = Vector3(4.2, 0.0, 0.0)
	battle_player.rotation.y = 0.0
	battle_enemy.rotation.y = PI
	battle_root.add_child(battle_player)
	battle_root.add_child(battle_enemy)
	camera_target = Vector3(0.0, 1.6, 0.0)
	camera_yaw = 0.0
	camera_pitch = 0.64
	camera_distance = 20.5
	_update_camera()
	_create_battle_controls()
	_show_page("battle")
	_update_battle_hud()

func _create_battle_environment() -> void:
	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	var cylinder: CylinderMesh = CylinderMesh.new()
	cylinder.top_radius = 10.8
	cylinder.bottom_radius = 11.2
	cylinder.height = 0.38
	cylinder.radial_segments = 56
	floor_mesh.mesh = cylinder
	floor_mesh.material_override = DinoFactory.make_material(Color(0.38, 0.31, 0.21), 0.98)
	floor_mesh.position.y = -0.2
	battle_root.add_child(floor_mesh)
	var inner_floor: MeshInstance3D = MeshInstance3D.new()
	var inner_mesh: CylinderMesh = CylinderMesh.new()
	inner_mesh.top_radius = 9.4
	inner_mesh.bottom_radius = 9.8
	inner_mesh.height = 0.04
	inner_mesh.radial_segments = 56
	inner_floor.mesh = inner_mesh
	inner_floor.position.y = 0.02
	inner_floor.material_override = DinoFactory.make_material(Color(0.52, 0.42, 0.28))
	battle_root.add_child(inner_floor)
	var fence_mat: StandardMaterial3D = DinoFactory.make_material(Color(0.2, 0.24, 0.22), 0.52, 0.36)
	var light_mat: StandardMaterial3D = DinoFactory.make_material(Color(0.41, 0.45, 0.37), 0.45, 0.42)
	for index: int in range(32):
		var angle: float = TAU * float(index) / 32.0
		var x: float = cos(angle) * 10.25
		var z: float = sin(angle) * 10.25
		DinoFactory.add_segment(battle_root, "ArenaPost" + str(index), Vector3(x, 0.0, z), Vector3(x, 1.72, z), 0.12, 0.12, fence_mat)
	for height: float in [0.52, 1.18, 1.7]:
		var rail: MeshInstance3D = MeshInstance3D.new()
		var ring: TorusMesh = TorusMesh.new()
		ring.inner_radius = 0.06
		ring.outer_radius = 10.25
		ring.rings = 6
		ring.ring_segments = 72
		rail.mesh = ring
		rail.rotation.x = PI * 0.5
		rail.position.y = height
		rail.material_override = light_mat
		battle_root.add_child(rail)
	var cliff_mat: StandardMaterial3D = DinoFactory.make_material(Color(0.11, 0.17, 0.13))
	for index: int in range(12):
		var angle: float = TAU * float(index) / 12.0
		var rock: MeshInstance3D = DinoFactory.add_sphere(battle_root, "ArenaCliff" + str(index), Vector3(cos(angle) * 16.0, 2.0, sin(angle) * 16.0), Vector3(4.0, 3.5, 2.5), cliff_mat, 12)
		rock.rotation.y = angle
	var tropical: StandardMaterial3D = DinoFactory.make_material(Color(0.07, 0.22, 0.09))
	for index: int in range(16):
		var angle: float = TAU * float(index) / 16.0
		var base: Vector3 = Vector3(cos(angle) * 13.0, 0.0, sin(angle) * 13.0)
		DinoFactory.add_segment(battle_root, "ArenaTreeTrunk" + str(index), base, base + Vector3(0.0, 3.8, 0.0), 0.18, 0.1, DinoFactory.make_material(Color(0.24, 0.16, 0.1)))
		for leaf_index: int in range(4):
			var a: float = TAU * float(leaf_index) / 4.0
			DinoFactory.add_sphere(battle_root, "ArenaFoliage" + str(index) + "_" + str(leaf_index), base + Vector3(cos(a) * 1.5, 4.2, sin(a) * 1.5), Vector3(1.5, 0.75, 1.2), tropical, 10)
	# Sand scuffs and stones make the arena floor less empty.
	var grit_mat: StandardMaterial3D = DinoFactory.make_material(Color(0.28, 0.22, 0.15))
	for index: int in range(36):
		var x: float = rng.randf_range(-8.5, 8.5)
		var z: float = rng.randf_range(-7.5, 7.5)
		DinoFactory.add_sphere(battle_root, "ArenaDirt" + str(index), Vector3(x, 0.065, z), Vector3(0.16, 0.035, 0.09), grit_mat, 8)

func _update_battle(delta: float) -> void:
	if battle_over:
		return
	battle_time_left = maxf(0.0, battle_time_left - delta)
	battle_player_cooldown = maxf(0.0, battle_player_cooldown - delta)
	battle_enemy_cooldown = maxf(0.0, battle_enemy_cooldown - delta)
	battle_dodge_timer = maxf(0.0, battle_dodge_timer - delta)
	if battle_time_left <= 0.0:
		_finish_battle(battle_player_health >= battle_enemy_health)
		return
	# Move the controlled creature inside the arena.
	if battle_player != null:
		var player_animation: String = str(battle_player.get("animation_name"))
		if battle_move_input.length() > 0.05:
			var movement: Vector3 = Vector3(battle_move_input.x, 0.0, battle_move_input.y).normalized()
			var player_data: Dictionary = DinoFactory.get_data(battle_player_id)
			var move_speed: float = 3.0 + float(player_data["speed"]) * 0.09
			battle_player.position += movement * move_speed * delta
			battle_player.position.x = clampf(battle_player.position.x, -8.6, 8.6)
			battle_player.position.z = clampf(battle_player.position.z, -7.4, 7.4)
			battle_player.rotation.y = lerp_angle(battle_player.rotation.y, atan2(-movement.z, movement.x), delta * 4.8)
			if player_animation == "idle" or player_animation == "walk" or player_animation == "run":
				battle_player.call("play_action", "run")
		else:
			if player_animation == "walk" or player_animation == "run":
				battle_player.call("play_action", "idle")
	# Opponent advances, circles and prepares attacks.
	var enemy_offset: Vector3 = battle_player.position - battle_enemy.position
	var distance: float = enemy_offset.length()
	if battle_enemy_windup > 0.0:
		battle_enemy_windup -= delta
		battle_enemy_status = "PREPARA: " + battle_enemy_attack_name.to_upper() + " — DESVIE AGORA"
		if battle_enemy_windup <= 0.0:
			if distance < 4.2 and battle_dodge_timer <= 0.0:
				var enemy_data: Dictionary = DinoFactory.get_data(battle_enemy_id)
				var damage: float = float(enemy_data["attack"]) * battle_enemy_attack_multiplier * rng.randf_range(0.78, 1.14)
				battle_player_health = maxf(0.0, battle_player_health - damage)
				battle_player.call("play_action", "hit")
				_spawn_hit_effect(battle_player.position)
				battle_enemy_status = battle_enemy_attack_name + " acertou. Reposicione-se e ataque."
			else:
				battle_enemy_status = "ATAQUE DESVIADO. Aproveite a abertura."
			battle_enemy_cooldown = rng.randf_range(2.0, 3.5)
	else:
		if distance > 3.0:
			var direction: Vector3 = enemy_offset.normalized()
			battle_enemy.position += direction * delta * 1.6
			battle_enemy.rotation.y = lerp_angle(battle_enemy.rotation.y, atan2(-direction.z, direction.x), delta * 3.0)
			var enemy_animation: String = str(battle_enemy.get("animation_name"))
			if enemy_animation == "idle" or enemy_animation == "walk" or enemy_animation == "run":
				battle_enemy.call("play_action", "walk")
		else:
			battle_enemy.call("play_action", "idle")
			if battle_enemy_cooldown <= 0.0:
				var enemy_data: Dictionary = DinoFactory.get_data(battle_enemy_id)
				var horror_enemy: bool = battle_enemy_id.begins_with("horror_")
				var move_index: int = rng.randi_range(0, 3 if horror_enemy else 2)
				var enemy_animation: String = (["bite", "claw", "kick", "special"] if horror_enemy else ["bite", "claw", "special"])[move_index]
				var enemy_names: Array = [str(enemy_data["moves"][0]), "Golpe dos braços", "Chute", str(enemy_data["special"])] if horror_enemy else enemy_data["moves"]
				battle_enemy_attack_name = str(enemy_names[move_index])
				battle_enemy_attack_multiplier = 1.3 if enemy_animation == "special" else 0.92 if enemy_animation == "kick" else 0.9 if enemy_animation == "claw" else 1.0
				battle_enemy_windup = 0.78
				battle_enemy.call("play_action", enemy_animation)
				battle_enemy_status = "O adversário prepara: " + battle_enemy_attack_name + ". DESVIE!"
	if battle_player_health <= 0.0:
		_finish_battle(false)
	elif battle_enemy_health <= 0.0:
		_finish_battle(true)
	_update_battle_hud()

func _player_battle_action(action: String) -> void:
	if not battle_active or battle_over or battle_player == null or battle_enemy == null:
		return
	if action == "dodge":
		battle_dodge_timer = 0.78
		battle_player.call("play_action", "charge")
		battle_player.position.x = clampf(battle_player.position.x - 0.85 if battle_enemy.position.x > battle_player.position.x else battle_player.position.x + 0.85, -8.6, 8.6)
		battle_enemy_status = "ESQUIVA EXECUTADA"
		return
	if battle_player_cooldown > 0.0:
		_notify("Aguarde o próximo movimento.")
		return
	var player_data: Dictionary = DinoFactory.get_data(battle_player_id)
	var distance: float = battle_player.position.distance_to(battle_enemy.position)
	var multiplier: float = 1.0
	var animation: String = "bite"
	var attack_name: String = "Mordida"
	if action == "claw":
		multiplier = 0.82 if battle_player_id == "raptor" or battle_player_id == "allosaurus" else 0.64
		animation = "claw"
		attack_name = "Golpe dos braços" if battle_player_id.begins_with("horror_") else "Ataque de garras"
	elif action == "kick":
		multiplier = 0.92
		animation = "kick"
		attack_name = "Chute"
	elif action == "special":
		if battle_special_charge < 1.0:
			_notify("Ataque especial carregando: " + str(int(battle_special_charge * 100.0)) + "%.")
			return
		multiplier = 2.0
		animation = "special"
		attack_name = str(player_data["special"])
		battle_special_charge = 0.0
	elif action == "bite":
		multiplier = 1.0
		animation = "bite"
	battle_player.call("play_action", animation)
	battle_player_cooldown = 0.85 if action != "special" else 1.25
	if distance <= 5.5:
		var defense: float = float(DinoFactory.get_data(battle_enemy_id)["defense"])
		var damage: float = maxf(5.0, float(player_data["attack"]) * multiplier - defense * 0.28)
		battle_enemy_health = maxf(0.0, battle_enemy_health - damage)
		battle_enemy.call("play_action", "hit")
		_spawn_hit_effect(battle_enemy.position)
		battle_enemy_status = attack_name + " acertou. Dano: " + str(int(damage)) + "."
		battle_special_charge = minf(1.0, battle_special_charge + 0.25)
	else:
		battle_enemy_status = "O golpe não alcançou o adversário. Aproxime-se."
	_update_battle_hud()

func _spawn_hit_effect(position: Vector3) -> void:
	var decal: MeshInstance3D = MeshInstance3D.new()
	var stain: CylinderMesh = CylinderMesh.new()
	stain.top_radius = 0.25
	stain.bottom_radius = 0.32
	stain.height = 0.025
	stain.radial_segments = 12
	decal.mesh = stain
	decal.position = Vector3(position.x, 0.055, position.z)
	decal.material_override = DinoFactory.make_material(Color(0.24, 0.035, 0.025, 0.75))
	battle_root.add_child(decal)
	get_tree().create_timer(16.0).timeout.connect(func():
		if is_instance_valid(decal):
			decal.queue_free()
	)

func _update_battle_hud() -> void:
	if battle_player_text == null or battle_enemy_text == null:
		return
	var player_data: Dictionary = DinoFactory.get_data(battle_player_id)
	var enemy_data: Dictionary = DinoFactory.get_data(battle_enemy_id)
	battle_player_text.text = str(player_data["name"]).to_upper() + "  " + str(int(battle_player_health)) + " / " + str(int(battle_player_max))
	battle_enemy_text.text = str(enemy_data["name"]).to_upper() + "  " + str(int(battle_enemy_health)) + " / " + str(int(battle_enemy_max))
	battle_player_bar.max_value = battle_player_max
	battle_player_bar.value = battle_player_health
	battle_enemy_bar.max_value = battle_enemy_max
	battle_enemy_bar.value = battle_enemy_health
	battle_timer_label.text = str(int(ceil(battle_time_left))) + " SEGUNDOS"
	battle_status_label.text = battle_enemy_status

func _finish_battle(victory: bool) -> void:
	if battle_over:
		return
	battle_over = true
	battle_active = false
	battle_move_input = Vector2.ZERO
	if victory:
		money += 180
		reputation += 2
		_add_xp(45)
		_notify("VITÓRIA! Recompensa: 180 créditos e 45 XP.")
	else:
		_notify("DERROTA. Treine sua criatura e tente novamente.")
	if battle_root != null:
		battle_root.queue_free()
		battle_root = null
	if park_root != null:
		park_root.visible = true
	_show_page("park")
	_update_hud()
	_save_game()

func _add_xp(amount: int) -> void:
	xp += amount
	while xp >= _xp_goal():
		xp -= _xp_goal()
		level += 1
		_notify("NOVO NÍVEL! Nível " + str(level) + " alcançado.")
		if level == 2:
			_notify("Stegosaurus e Allosaurus foram desbloqueados.")
	_update_hud()

func _xp_goal() -> int:
	return 100 + (level - 1) * 60

func _notify(message: String) -> void:
	var note: Label = _new_label(message, 14, Color(0.98, 0.86, 0.6))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.set_anchors_preset(Control.PRESET_CENTER_TOP)
	note.offset_left = -280.0
	note.offset_top = 126.0
	note.offset_right = 280.0
	note.offset_bottom = 164.0
	ui_root.add_child(note)
	get_tree().create_timer(2.8).timeout.connect(func():
		if is_instance_valid(note):
			note.queue_free()
	)

func _save_game() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("progress", "money", money)
	config.set_value("progress", "level", level)
	config.set_value("progress", "xp", xp)
	config.set_value("progress", "visitors", visitors)
	config.set_value("progress", "reputation", reputation)
	config.set_value("progress", "food", food_stock)
	config.set_value("collection", "owned_cards", owned_cards)
	config.set_value("park", "custom_fences", custom_fences)
	var animal_records: Array[Dictionary] = []
	for animal: Dictionary in park_animals:
		var actor: Node3D = animal["actor"] as Node3D
		if is_instance_valid(actor):
			animal_records.append({"species": str(animal["species"]), "position": actor.position, "hunger": float(animal.get("hunger", 15.0)), "health": float(animal.get("health", 100.0))})
	config.set_value("park", "animals", animal_records)
	config.set_value("staff", "keepers", keeper_count)
	if park_ranger != null and is_instance_valid(park_ranger):
		config.set_value("park", "ranger_position", park_ranger.position)
	var save_error: Error = config.save(SAVE_PATH)
	if save_error != OK:
		push_warning("Falha ao salvar o parque: " + error_string(save_error))

func _load_save() -> void:
	var config: ConfigFile = ConfigFile.new()
	var error: Error = config.load(SAVE_PATH)
	if error != OK:
		return
	money = int(config.get_value("progress", "money", money))
	level = int(config.get_value("progress", "level", level))
	xp = int(config.get_value("progress", "xp", xp))
	visitors = int(config.get_value("progress", "visitors", visitors))
	reputation = int(config.get_value("progress", "reputation", reputation))
	food_stock = int(config.get_value("progress", "food", food_stock))
	var cards: Variant = config.get_value("collection", "owned_cards", owned_cards)
	if cards is Dictionary:
		owned_cards = cards
	# Existing save files receive the first new creature without losing progress.
	if not owned_cards.has("horror_serpent"):
		owned_cards["horror_serpent"] = 1
	keeper_count = int(config.get_value("staff", "keepers", keeper_count))
	var ranger_position_value: Variant = config.get_value("park", "ranger_position", saved_ranger_position)
	if ranger_position_value is Vector3:
		saved_ranger_position = ranger_position_value
	var fence_data: Variant = config.get_value("park", "custom_fences", [])
	if fence_data is Array:
		for entry: Variant in fence_data:
			if entry is Dictionary:
				custom_fences.append(entry)
	var animal_data: Variant = config.get_value("park", "animals", [])
	if animal_data is Array:
		for entry: Variant in animal_data:
			if entry is Dictionary:
				saved_park_dinos.append(entry)
