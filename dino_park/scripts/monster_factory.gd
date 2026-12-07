extends RefCounted

const ACTOR_SCRIPT: Script = preload("res://scripts/monster_actor.gd")

static func species_data() -> Dictionary:
	return {
		"horror_serpent": {
			"name": "Serpente Carmesim", "class": "ENTIDADE", "level": 1,
			"health": 185.0, "attack": 31.0, "defense": 19.0, "speed": 13.0,
			"color": Color(0.34, 0.025, 0.045), "light": Color(0.53, 0.055, 0.075),
			"face": Color(0.20, 0.012, 0.026), "eye": Color(1.0, 0.20, 0.35),
			"bone": Color(0.30, 0.018, 0.03), "world_scale": 1.34, "preview_scale": 0.30,
			"special": "Rabada serpentina", "moves": ["Mordida", "Golpe dos braços", "Rabada"],
			"description": "Criatura alta de pele vermelha, chifres curvos, braços enormes e cauda serpentina. Corre apoiando as mãos no chão."
		},
		"horror_horned": {
			"name": "Vulto Chifrudo", "class": "ENTIDADE", "level": 2,
			"health": 195.0, "attack": 30.0, "defense": 20.0, "speed": 11.0,
			"color": Color(0.018, 0.018, 0.023), "light": Color(0.16, 0.15, 0.17),
			"face": Color(0.055, 0.05, 0.06), "eye": Color(0.96, 0.15, 0.34),
			"bone": Color(0.08, 0.075, 0.085), "world_scale": 1.38, "preview_scale": 0.29,
			"special": "Cauda sombria", "moves": ["Mordida", "Golpe dos braços", "Rabada"],
			"description": "Sombra alta com olhos rosados, chifres recurvados e uma cauda longa que se move como uma serpente."
		},
		"horror_loom": {
			"name": "O Esticado", "class": "ENTIDADE", "level": 3,
			"health": 170.0, "attack": 34.0, "defense": 14.0, "speed": 16.0,
			"color": Color(0.025, 0.027, 0.026), "light": Color(0.67, 0.65, 0.43),
			"face": Color(0.68, 0.66, 0.47), "eye": Color(0.98, 0.96, 0.79),
			"bone": Color(0.48, 0.45, 0.33), "world_scale": 1.42, "preview_scale": 0.28,
			"special": "Varredura dos fios", "moves": ["Mordida", "Golpe dos braços", "Rabada"],
			"description": "Humanoide muito magro, com rosto pálido, olhos escuros e braços compridos terminados em dedos semelhantes a fios."
		},
		"horror_twins": {
			"name": "Gêmeo Escarlate", "class": "ENTIDADE", "level": 4,
			"health": 210.0, "attack": 35.0, "defense": 18.0, "speed": 13.0,
			"color": Color(0.31, 0.018, 0.035), "light": Color(0.48, 0.035, 0.06),
			"face": Color(0.018, 0.012, 0.018), "eye": Color(0.94, 0.30, 0.48),
			"bone": Color(0.22, 0.012, 0.025), "world_scale": 1.40, "preview_scale": 0.29,
			"special": "Chicote duplo", "moves": ["Mordida", "Golpe dos braços", "Rabada"],
			"description": "Corpo rubro e costelas salientes, com duas cabeças laterais que acompanham os movimentos do corpo."
		},
		"horror_watcher": {
			"name": "Vigia do Campo", "class": "ENTIDADE", "level": 5,
			"health": 225.0, "attack": 36.0, "defense": 21.0, "speed": 12.0,
			"color": Color(0.012, 0.014, 0.018), "light": Color(0.72, 0.70, 0.62),
			"face": Color(0.73, 0.71, 0.62), "eye": Color(0.96, 0.95, 0.88),
			"bone": Color(0.55, 0.53, 0.47), "world_scale": 1.43, "preview_scale": 0.28,
			"special": "Chicote do campo", "moves": ["Mordida", "Golpe dos braços", "Rabada"],
			"description": "Predador escuro de cabeça comprida, pernas altas e braços que quase alcançam o chão."
		}
	}

static func is_creature(species_id: String) -> bool:
	return species_data().has(species_id)

static func _make_material(color: Color, roughness: float = 0.93) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material

static func _make_skin(color: Color, seed_value: int) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.roughness = 0.96
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.08
	noise.fractal_octaves = 3
	var image: Image = Image.create(96, 96, false, Image.FORMAT_RGB8)
	for y: int in range(96):
		for x: int in range(96):
			var broad: float = noise.get_noise_2d(float(x), float(y))
			var fine: float = noise.get_noise_2d(float(x) * 3.2 + 17.0, float(y) * 3.2 - 9.0)
			var shade: float = clampf(0.92 + broad * 0.12 + fine * 0.05, 0.64, 1.06)
			image.set_pixel(x, y, Color(color.r * shade, color.g * shade, color.b * shade, 1.0))
	material.albedo_texture = ImageTexture.create_from_image(image)
	return material

static func _sphere(parent: Node3D, label: String, position: Vector3, scale_value: Vector3, material: Material, detail: int = 18) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = label
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = detail
	mesh.rings = 12
	instance.mesh = mesh
	instance.position = position
	instance.scale = scale_value
	instance.material_override = material
	parent.add_child(instance)
	return instance

static func _box(parent: Node3D, label: String, position: Vector3, size_value: Vector3, material: Material) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = label
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size_value
	instance.mesh = mesh
	instance.position = position
	instance.material_override = material
	parent.add_child(instance)
	return instance

static func _segment(parent: Node3D, label: String, from: Vector3, to: Vector3, radius_start: float, radius_end: float, material: Material) -> MeshInstance3D:
	var difference: Vector3 = to - from
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = label
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.bottom_radius = radius_start
	mesh.top_radius = radius_end
	mesh.height = maxf(difference.length(), 0.02)
	mesh.radial_segments = 14
	instance.mesh = mesh
	instance.position = (from + to) * 0.5
	if difference.length() > 0.001:
		instance.basis = Basis(Quaternion(Vector3.UP, difference.normalized()))
	instance.material_override = material
	parent.add_child(instance)
	return instance

static func _horn(parent: Node3D, label: String, base: Vector3, direction: Vector3, length: float, radius: float, material: Material) -> void:
	_segment(parent, label, base, base + direction.normalized() * length, radius, 0.008, material)

static func _curved_horn(parent: Node3D, label: String, points: Array[Vector3], radius: float, material: Material) -> void:
	for index: int in range(points.size() - 1):
		var start_radius: float = radius * (1.0 - float(index) * 0.23)
		var end_radius: float = maxf(0.01, start_radius * 0.56)
		_segment(parent, label + "_" + str(index), points[index], points[index + 1], start_radius, end_radius, material)

static func _add_arm(body: Node3D, side: float, species_id: String, skin: Material, dark: Material, claw: Material) -> void:
	var suffix: String = "L" if side < 0.0 else "R"
	var arm: Node3D = Node3D.new()
	arm.name = "ArmPivot" + suffix
	arm.position = Vector3(0.02, 2.62, side * 0.48)
	body.add_child(arm)
	var length_factor: float = 1.0
	if species_id == "horror_loom":
		length_factor = 1.13
	elif species_id == "horror_watcher":
		length_factor = 1.18
	elif species_id == "horror_horned":
		length_factor = 1.06
	var upper_length: float = 0.91 * length_factor
	var lower_length: float = 0.91 * length_factor
	_segment(arm, "UpperArm", Vector3.ZERO, Vector3(-0.08, -upper_length, 0.0), 0.22, 0.16, skin)
	_sphere(arm, "Shoulder", Vector3(0.0, -0.08, 0.0), Vector3(0.24, 0.25, 0.22), skin, 14)
	var elbow: Node3D = Node3D.new()
	elbow.name = "ElbowPivot" + suffix
	elbow.position = Vector3(-0.08, -upper_length, 0.0)
	arm.add_child(elbow)
	_segment(elbow, "Forearm", Vector3.ZERO, Vector3(-0.05, -lower_length, 0.0), 0.16, 0.105, skin)
	_sphere(elbow, "Palm", Vector3(-0.06, -lower_length, 0.0), Vector3(0.13, 0.17, 0.15), dark, 12)
	var finger_drop: float = 0.62 * length_factor
	for finger_index: int in range(5):
		var spread: float = (float(finger_index) - 2.0) * 0.095
		var finger_length: float = finger_drop * (1.0 - absf(float(finger_index) - 2.0) * 0.075)
		var finger_start: Vector3 = Vector3(-0.07, -lower_length, spread)
		var finger_middle: Vector3 = finger_start + Vector3(-0.08, -finger_length * 0.58, spread * 0.18)
		var finger_end: Vector3 = finger_start + Vector3(-0.13, -finger_length, spread * 0.34)
		_segment(elbow, "LongFingerA" + str(finger_index), finger_start, finger_middle, 0.052, 0.033, dark)
		_segment(elbow, "LongFingerB" + str(finger_index), finger_middle, finger_end, 0.033, 0.012, dark)
		_horn(elbow, "FingerClaw" + str(finger_index), finger_end, Vector3(-0.45, -0.45, 0.0), 0.13, 0.025, claw)

static func _add_leg(body: Node3D, side: float, skin: Material, dark: Material, claw: Material) -> void:
	var suffix: String = "L" if side < 0.0 else "R"
	var leg: Node3D = Node3D.new()
	leg.name = "LegPivot" + suffix
	leg.position = Vector3(-0.06, 1.36, side * 0.25)
	body.add_child(leg)
	_sphere(leg, "Hip", Vector3(0.0, -0.1, 0.0), Vector3(0.25, 0.32, 0.25), skin, 16)
	_segment(leg, "Thigh", Vector3.ZERO, Vector3(-0.04, -0.69, 0.0), 0.22, 0.15, skin)
	_segment(leg, "Shin", Vector3(-0.04, -0.64, 0.0), Vector3(0.12, -1.18, 0.0), 0.15, 0.095, skin)
	_sphere(leg, "Foot", Vector3(0.22, -1.2, 0.0), Vector3(0.34, 0.11, 0.21), dark, 14)
	for toe_index: int in range(3):
		var toe_z: float = (float(toe_index) - 1.0) * 0.13
		_horn(leg, "ToeClaw" + str(toe_index), Vector3(0.36, -1.22, toe_z), Vector3(1.0, -0.035, 0.0), 0.23, 0.045, claw)

static func _add_tail(body: Node3D, skin: Material, highlight: Material, length: float) -> void:
	var tail: Node3D = Node3D.new()
	tail.name = "TailPivot"
	tail.position = Vector3(-0.28, 1.9, 0.0)
	body.add_child(tail)
	var first_length: float = length * 0.36
	var second_length: float = length * 0.36
	_segment(tail, "TailBase", Vector3.ZERO, Vector3(-first_length, -0.08, 0.0), 0.27, 0.20, skin)
	var middle: Node3D = Node3D.new()
	middle.name = "TailMidPivot"
	middle.position = Vector3(-first_length, -0.08, 0.0)
	tail.add_child(middle)
	_segment(middle, "TailMiddle", Vector3.ZERO, Vector3(-second_length, 0.035, 0.0), 0.20, 0.115, skin)
	var tip: Node3D = Node3D.new()
	tip.name = "TailTipPivot"
	tip.position = Vector3(-second_length, 0.035, 0.0)
	middle.add_child(tip)
	_segment(tip, "TailPoint", Vector3.ZERO, Vector3(-length * 0.28, 0.02, 0.0), 0.115, 0.012, highlight)
	for spine_index: int in range(7):
		var x_value: float = -0.22 - float(spine_index) * (length * 0.10)
		_horn(tail, "TailRidge" + str(spine_index), Vector3(x_value, 0.12, 0.0), Vector3(-0.08, 1.0, 0.0), 0.18 - float(spine_index) * 0.012, 0.045, highlight)

static func _add_face(head: Node3D, species_id: String, skull_material: Material, face_material: Material, dark: Material, eye: Material, bone: Material) -> void:
	var skull_scale: Vector3 = Vector3(0.31, 0.48, 0.31)
	if species_id == "horror_loom":
		skull_scale = Vector3(0.35, 0.39, 0.34)
	elif species_id == "horror_watcher":
		skull_scale = Vector3(0.26, 0.56, 0.28)
	_sphere(head, "Skull", Vector3(0.12, 0.02, 0.0), skull_scale, skull_material, 24)
	_sphere(head, "FacePlate", Vector3(0.34, -0.12, 0.0), Vector3(0.18, 0.31, 0.26), face_material, 20)
	_sphere(head, "MouthCavity", Vector3(0.43, -0.30, 0.0), Vector3(0.08, 0.16, 0.22), dark, 16)
	var jaw: Node3D = Node3D.new()
	jaw.name = "JawPivot"
	jaw.position = Vector3(0.33, -0.28, 0.0)
	head.add_child(jaw)
	_sphere(jaw, "LowerJaw", Vector3(0.05, -0.09, 0.0), Vector3(0.17, 0.12, 0.23), dark, 16)
	for side: float in [-1.0, 1.0]:
		_sphere(head, "EyeSocket" + str(side), Vector3(0.29, 0.13, side * 0.205), Vector3(0.075, 0.14, 0.095), dark, 16)
		_sphere(head, "Eye" + str(side), Vector3(0.35, 0.14, side * 0.236), Vector3(0.055, 0.086, 0.062), eye, 16)
		_sphere(head, "Pupil" + str(side), Vector3(0.395, 0.14, side * 0.237), Vector3(0.025, 0.05, 0.028), dark, 12)
		for tooth_index: int in range(3):
			var tooth_z: float = side * (0.09 + float(tooth_index) * 0.07)
			_horn(jaw, "Tooth" + str(side) + "_" + str(tooth_index), Vector3(0.13, -0.015, tooth_z), Vector3(0.2, 1.0, 0.0), 0.10, 0.026, bone)
	if species_id == "horror_loom" or species_id == "horror_watcher":
		_sphere(head, "LeftBlackEye", Vector3(0.31, 0.16, -0.19), Vector3(0.07, 0.19, 0.12), dark, 18)
		_sphere(head, "RightBlackEye", Vector3(0.31, 0.16, 0.19), Vector3(0.07, 0.19, 0.12), dark, 18)

static func create_creature(species_id: String) -> Node3D:
	var all_data: Dictionary = species_data()
	if not all_data.has(species_id):
		species_id = "horror_serpent"
	var data: Dictionary = all_data[species_id]
	var actor: Node3D = ACTOR_SCRIPT.new() as Node3D
	actor.name = str(data["name"]).replace(" ", "")
	actor.set("species_id", species_id)

	var body: Node3D = Node3D.new()
	body.name = "BodyPivot"
	actor.add_child(body)

	var base_color: Color = data["color"]
	var base_material: StandardMaterial3D = _make_skin(base_color, abs(species_id.hash()))
	var highlight_material: StandardMaterial3D = _make_material(data["light"])
	var dark_material: StandardMaterial3D = _make_material(base_color.darkened(0.48))
	var face_material: StandardMaterial3D = _make_material(data["face"])
	var eye_material: StandardMaterial3D = _make_material(data["eye"], 0.25)
	var bone_material: StandardMaterial3D = _make_material(data["bone"])
	var mouth_material: StandardMaterial3D = _make_material(Color(0.012, 0.004, 0.009))

	# Narrow ribbed torso and a long neck preserve the thin, towering silhouette.
	_sphere(body, "Torso", Vector3(-0.02, 2.18, 0.0), Vector3(0.42, 0.92, 0.48), base_material, 26)
	_sphere(body, "Chest", Vector3(0.0, 2.53, 0.0), Vector3(0.46, 0.55, 0.53), base_material, 22)
	_sphere(body, "Abdomen", Vector3(-0.04, 1.57, 0.0), Vector3(0.30, 0.52, 0.36), dark_material, 20)
	for rib_index: int in range(6):
		var rib_y: float = 2.42 - float(rib_index) * 0.17
		for side: float in [-1.0, 1.0]:
			_sphere(body, "Rib_%d_%d" % [rib_index, int(side)], Vector3(0.16, rib_y, side * 0.39), Vector3(0.13, 0.075, 0.14), highlight_material, 10)
	_sphere(body, "ShoulderLeft", Vector3(0.02, 2.68, -0.45), Vector3(0.27, 0.30, 0.27), base_material, 16)
	_sphere(body, "ShoulderRight", Vector3(0.02, 2.68, 0.45), Vector3(0.27, 0.30, 0.27), base_material, 16)

	# Neck and skull. The face color changes by creature, while the rig remains shared.
	_segment(body, "Neck", Vector3(0.10, 2.82, 0.0), Vector3(0.28, 3.30, 0.0), 0.27, 0.22, base_material)
	var head: Node3D = Node3D.new()
	head.name = "HeadPivot"
	head.position = Vector3(0.28, 3.34, 0.0)
	body.add_child(head)
	var skull_material: Material = base_material
	if species_id == "horror_loom" or species_id == "horror_watcher":
		skull_material = face_material
	elif species_id == "horror_twins":
		skull_material = mouth_material
	_add_face(head, species_id, skull_material, face_material, mouth_material, eye_material, bone_material)

	# Large outward-curving horns on the two horned silhouettes.
	if species_id == "horror_serpent" or species_id == "horror_horned":
		var horn_material: Material = bone_material if species_id == "horror_horned" else highlight_material
		for side: float in [-1.0, 1.0]:
			var points: Array[Vector3] = [
				Vector3(-0.03, 0.29, side * 0.20),
				Vector3(-0.02, 0.60, side * 0.43),
				Vector3(-0.20, 0.91, side * 0.60),
				Vector3(-0.42, 0.70, side * 0.66)
			]
			_curved_horn(head, "CrownHorn" + str(side), points, 0.16 if species_id == "horror_horned" else 0.13, horn_material)
	elif species_id == "horror_twins":
		# The fourth reference has two red side-faces around a darker central face.
		for side: float in [-1.0, 1.0]:
			var side_head: Node3D = Node3D.new()
			side_head.name = "SideHeadL" if side < 0.0 else "SideHeadR"
			side_head.position = Vector3(0.06, 0.08, side * 0.37)
			head.add_child(side_head)
			_sphere(side_head, "SideSkull", Vector3(0.12, 0.02, side * 0.035), Vector3(0.20, 0.34, 0.19), base_material, 18)
			_sphere(side_head, "SideEyeSocket", Vector3(0.29, 0.11, side * 0.12), Vector3(0.06, 0.10, 0.07), mouth_material, 14)
			_sphere(side_head, "SideEye", Vector3(0.33, 0.12, side * 0.14), Vector3(0.045, 0.06, 0.05), eye_material, 14)
			var side_horn_points: Array[Vector3] = [
				Vector3(-0.02, 0.22, side * 0.13),
				Vector3(0.02, 0.48, side * 0.30),
				Vector3(-0.16, 0.58, side * 0.42)
			]
			_curved_horn(side_head, "SideHorn", side_horn_points, 0.09, highlight_material)
	else:
		# Small crown spines add a rough silhouette to the pale-headed and field variants.
		for spine_index: int in range(3):
			_horn(head, "CranialSpine" + str(spine_index), Vector3(-0.16, 0.27, (float(spine_index) - 1.0) * 0.13), Vector3(-0.4, 1.0, 0.0), 0.24, 0.065, dark_material)

	# Serpentine tail: three pivots let the sway travel to the pointed tip.
	var tail_length: float = 2.35
	if species_id == "horror_serpent" or species_id == "horror_horned":
		tail_length = 2.85
	elif species_id == "horror_watcher":
		tail_length = 2.55
	_add_tail(body, base_material, highlight_material, tail_length)

	# Long arms reach almost to the ground; each hand has five thin hooked fingers.
	for side: float in [-1.0, 1.0]:
		_add_arm(body, side, species_id, base_material, dark_material, bone_material)
		_add_leg(body, side, base_material, dark_material, bone_material)

	# Extra black shoulder markings on the pale-faced forms.
	if species_id == "horror_loom" or species_id == "horror_watcher":
		for side: float in [-1.0, 1.0]:
			_sphere(body, "ShoulderShadow" + str(side), Vector3(0.15, 2.72, side * 0.43), Vector3(0.15, 0.22, 0.16), dark_material, 12)

	actor.set_meta("species_data", data)
	actor.set_meta("species_id", species_id)
	return actor
