extends RefCounted

const ACTOR_SCRIPT: Script = preload("res://scripts/dino_actor.gd")
const MONSTER_FACTORY: Script = preload("res://scripts/monster_factory.gd")

static func species_data() -> Dictionary:
	var data: Dictionary = {
		"triceratops": {"name":"Triceratops", "class":"HERBÍVORO", "level":1, "health":145.0, "attack":18.0, "defense":17.0, "speed":10.0, "color":Color(0.37,0.43,0.26), "light":Color(0.65,0.63,0.37), "special":"Investida dos três chifres", "moves":["Cabeçada", "Chifrada lateral", "Investida"], "description":"Um herbívoro robusto. Usa o escudo ósseo e os três chifres para afastar predadores."},
		"raptor": {"name":"Velociraptor", "class":"CARNÍVORO", "level":1, "health":98.0, "attack":23.0, "defense":9.0, "speed":22.0, "color":Color(0.32,0.35,0.29), "light":Color(0.70,0.53,0.27), "special":"Salto predador", "moves":["Mordida", "Corte das garras", "Salto predador"], "description":"Predador pequeno, inteligente e veloz. Ataca em sequências e tenta alcançar o flanco."},
		"stegosaurus": {"name":"Stegosaurus", "class":"HERBÍVORO", "level":2, "health":174.0, "attack":25.0, "defense":22.0, "speed":8.0, "color":Color(0.34,0.43,0.30), "light":Color(0.84,0.48,0.20), "special":"Cauda com espigões", "moves":["Pisoteio", "Balanço da cauda", "Espigões"], "description":"Placas dorsais e cauda armada. Lento, mas difícil de derrubar."},
		"allosaurus": {"name":"Allosaurus", "class":"CARNÍVORO", "level":2, "health":132.0, "attack":27.0, "defense":13.0, "speed":16.0, "color":Color(0.43,0.34,0.25), "light":Color(0.78,0.58,0.34), "special":"Mordida esmagadora", "moves":["Mordida profunda", "Garras", "Investida predadora"], "description":"Caçador de grande porte, com braços fortes e uma mordida muito poderosa."},
		"brachiosaurus": {"name":"Brachiosaurus", "class":"HERBÍVORO", "level":3, "health":240.0, "attack":13.0, "defense":25.0, "speed":5.0, "color":Color(0.46,0.51,0.31), "light":Color(0.82,0.72,0.48), "special":"Golpe de pescoço", "moves":["Empurrão", "Pisada", "Golpe de pescoço"], "description":"Gigante de pescoço comprido, capaz de alcançar as copas das árvores."},
		"tyrannosaurus": {"name":"Tyrannosaurus rex", "class":"CARNÍVORO", "level":4, "health":220.0, "attack":34.0, "defense":20.0, "speed":12.0, "color":Color(0.43,0.29,0.25), "light":Color(0.77,0.52,0.34), "special":"Mordida devastadora", "moves":["Mordida", "Golpe de cabeça", "Mordida devastadora"], "description":"Predador colossal, com crânio largo e uma mordida devastadora."},
		"pteranodon": {"name":"Pteranodon", "class":"VOADOR", "level":3, "health":112.0, "attack":22.0, "defense":9.0, "speed":24.0, "color":Color(0.33,0.39,0.39), "light":Color(0.78,0.64,0.42), "special":"Mergulho de caça", "moves":["Bicada", "Golpe de asa", "Mergulho"], "description":"Réptil voador veloz. Ataca do alto e recua antes do contra-ataque."},
		"mosasaurus": {"name":"Mosasaurus", "class":"AQUÁTICO", "level":4, "health":230.0, "attack":32.0, "defense":19.0, "speed":15.0, "color":Color(0.18,0.34,0.35), "light":Color(0.54,0.68,0.57), "special":"Investida aquática", "moves":["Mordida", "Golpe de cauda", "Investida aquática"], "description":"Predador marinho gigante, com cauda poderosa e mandíbula forte."},
		"ankylosaurus": {"name":"Ankylosaurus", "class":"HERBÍVORO", "level":5, "health":215.0, "attack":26.0, "defense":27.0, "speed":7.0, "color":Color(0.35,0.40,0.28), "light":Color(0.62,0.57,0.39), "special":"Clava blindada", "moves":["Cabeçada", "Pisoteio", "Clava blindada"], "description":"Herbívoro protegido por placas e uma clava óssea na cauda."},
		"spinosaurus": {"name":"Spinosaurus", "class":"CARNÍVORO", "level":5, "health":205.0, "attack":32.0, "defense":17.0, "speed":13.0, "color":Color(0.32,0.37,0.31), "light":Color(0.75,0.43,0.24), "special":"Arrancada do pântano", "moves":["Mordida", "Garras", "Arrancada do pântano"], "description":"Grande predador semiaquático, reconhecido pela vela dorsal."}
	}
	data.merge(MONSTER_FACTORY.species_data(), true)
	return data

static func get_data(species_id: String) -> Dictionary:
	var all: Dictionary = species_data()
	return all.get(species_id, all["raptor"])

static func make_material(color: Color, roughness: float = 0.88, metallic: float = 0.0) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


static func make_skin_material(color: Color, seed_value: int) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.roughness = 0.94
	material.metallic = 0.0
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.075
	noise.fractal_octaves = 3
	var image: Image = Image.create(128, 128, false, Image.FORMAT_RGB8)
	for y: int in range(128):
		for x: int in range(128):
			var broad: float = noise.get_noise_2d(float(x), float(y))
			var fine: float = noise.get_noise_2d(float(x) * 3.7 + 31.0, float(y) * 3.7 - 17.0)
			var fleck: float = 0.0
			if noise.get_noise_2d(float(x) * 8.0, float(y) * 8.0) > 0.58:
				fleck = -0.13
			var shade: float = clampf(0.91 + broad * 0.13 + fine * 0.055 + fleck, 0.62, 1.08)
			image.set_pixel(x, y, Color(color.r * shade, color.g * shade, color.b * shade, 1.0))
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.uv1_scale = Vector3(3.2, 3.2, 3.2)
	return material

static func add_sphere(parent: Node3D, label: String, position: Vector3, scale: Vector3, material: Material, detail: int = 18) -> MeshInstance3D:
	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	mesh_instance.name = label
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = detail
	mesh.rings = 12
	mesh_instance.mesh = mesh
	mesh_instance.position = position
	mesh_instance.scale = scale
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)
	return mesh_instance

static func add_box(parent: Node3D, label: String, position: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = label
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = position
	instance.material_override = material
	parent.add_child(instance)
	return instance

static func add_segment(parent: Node3D, label: String, from: Vector3, to: Vector3, radius_start: float, radius_end: float, material: Material) -> MeshInstance3D:
	var difference: Vector3 = to - from
	var length: float = difference.length()
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = label
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius_end
	mesh.bottom_radius = radius_start
	mesh.height = maxf(length, 0.02)
	mesh.radial_segments = 12
	instance.mesh = mesh
	instance.position = (from + to) * 0.5
	if length > 0.001:
		instance.basis = Basis(Quaternion(Vector3.UP, difference.normalized()))
	instance.material_override = material
	parent.add_child(instance)
	return instance

static func add_horn(parent: Node3D, label: String, base: Vector3, direction: Vector3, length: float, radius: float, material: Material) -> void:
	var tip: Vector3 = base + direction.normalized() * length
	add_segment(parent, label, base, tip, radius, 0.012, material)

static func create_dinosaur(species_id: String) -> Node3D:
	if MONSTER_FACTORY.is_creature(species_id):
		return MONSTER_FACTORY.create_creature(species_id)
	var data: Dictionary = get_data(species_id)
	var actor: Node3D = ACTOR_SCRIPT.new() as Node3D
	actor.name = str(data["name"]).replace(" ", "")
	actor.set("species_id", species_id)
	var body: Node3D = Node3D.new()
	body.name = "BodyPivot"
	actor.add_child(body)
	var base_color: Color = data["color"]
	var highlight_color: Color = data["light"]
	var base_material: StandardMaterial3D = make_skin_material(base_color, abs(species_id.hash()))
	var highlight_material: StandardMaterial3D = make_material(highlight_color)
	var dark_material: StandardMaterial3D = make_material(base_color.darkened(0.42))
	var bone_material: StandardMaterial3D = make_material(Color(0.83, 0.75, 0.56))
	var mouth_material: StandardMaterial3D = make_material(Color(0.19, 0.075, 0.055))
	var eye_material: StandardMaterial3D = make_material(Color(0.94, 0.68, 0.18), 0.28)
	var pupil_material: StandardMaterial3D = make_material(Color(0.045, 0.035, 0.025), 0.16)
	var is_biped: bool = species_id == "raptor" or species_id == "allosaurus" or species_id == "tyrannosaurus" or species_id == "spinosaurus" or species_id == "pteranodon"
	var is_long_neck: bool = species_id == "brachiosaurus"
	var is_aquatic: bool = species_id == "mosasaurus"
	var body_scale: Vector3 = Vector3(1.13, 0.69, 0.61)
	if species_id == "stegosaurus":
		body_scale = Vector3(1.35, 0.74, 0.67)
	elif species_id == "allosaurus" or species_id == "tyrannosaurus":
		body_scale = Vector3(1.35, 0.78, 0.7)
	elif is_long_neck:
		body_scale = Vector3(1.65, 0.82, 0.78)
	elif species_id == "ankylosaurus":
		body_scale = Vector3(1.45, 0.82, 0.72)
	elif species_id == "mosasaurus":
		body_scale = Vector3(1.8, 0.65, 0.62)
	add_sphere(body, "Torso", Vector3(0.0, 1.34, 0.0), body_scale, base_material, 28)
	add_sphere(body, "Belly", Vector3(0.05, 1.02, 0.02), Vector3(0.88, 0.38, 0.55), highlight_material, 20)
	add_sphere(body, "ShoulderMuscle", Vector3(0.7, 1.34, 0.0), Vector3(0.48, 0.62, 0.57), base_material, 20)
	add_sphere(body, "HipMuscle", Vector3(-0.67, 1.32, 0.0), Vector3(0.53, 0.64, 0.6), base_material, 20)
	if species_id == "spinosaurus":
		for sail_index: int in range(7):
			var sail_x: float = 0.82 - float(sail_index) * 0.27
			var sail_height: float = 0.75 + sin(float(sail_index) / 6.0 * PI) * 0.92
			add_segment(body, "DorsalSail" + str(sail_index), Vector3(sail_x, 1.85, 0.0), Vector3(sail_x - 0.07, 1.85 + sail_height, 0.0), 0.11, 0.075, highlight_material)
	if species_id == "pteranodon":
		for side: float in [-1.0, 1.0]:
			var wing_root: Node3D = Node3D.new()
			wing_root.name = "WingPivot" + str(side)
			wing_root.position = Vector3(0.55, 1.72, side * 0.45)
			body.add_child(wing_root)
			add_segment(wing_root, "WingBone", Vector3.ZERO, Vector3(-0.48, -0.42, side * 1.95), 0.11, 0.06, bone_material)
			add_segment(wing_root, "WingTip", Vector3(-0.48, -0.42, side * 1.95), Vector3(-1.38, -0.7, side * 2.4), 0.06, 0.035, bone_material)
			var wing_material: StandardMaterial3D = make_material(highlight_color.darkened(0.1))
			var wing: MeshInstance3D = MeshInstance3D.new()
			var wing_mesh: BoxMesh = BoxMesh.new()
			wing_mesh.size = Vector3(1.15, 0.055, 2.25)
			wing.mesh = wing_mesh
			wing.position = Vector3(-0.35, -0.48, side * 1.25)
			wing.rotation.x = side * 0.12
			wing.rotation.y = side * 0.12
			wing.material_override = wing_material
			wing_root.add_child(wing)
	var tail_pivot: Node3D = Node3D.new()
	tail_pivot.name = "TailPivot"
	tail_pivot.position = Vector3(-1.02, 1.39, 0.0)
	body.add_child(tail_pivot)
	var tail_length: float = 2.0 if is_biped else 1.75
	if species_id == "brachiosaurus":
		tail_length = 2.5
	add_segment(tail_pivot, "TailBase", Vector3.ZERO, Vector3(-tail_length * 0.42, -0.04, 0.0), 0.43, 0.30, base_material)
	add_segment(tail_pivot, "TailMid", Vector3(-tail_length * 0.38, -0.04, 0.0), Vector3(-tail_length * 0.75, -0.08, 0.0), 0.31, 0.16, base_material)
	add_segment(tail_pivot, "TailTip", Vector3(-tail_length * 0.72, -0.08, 0.0), Vector3(-tail_length, -0.13, 0.0), 0.17, 0.035, highlight_material)
	if species_id == "stegosaurus":
		for index: int in range(4):
			var tail_x: float = -0.5 - float(index) * 0.36
			add_horn(tail_pivot, "TailSpikeL" + str(index), Vector3(tail_x, -0.03, -0.1), Vector3(-0.25, 0.45, -1.0), 0.62, 0.14, bone_material)
			add_horn(tail_pivot, "TailSpikeR" + str(index), Vector3(tail_x, -0.03, 0.1), Vector3(-0.25, 0.45, 1.0), 0.62, 0.14, bone_material)
	elif species_id == "ankylosaurus":
		add_sphere(tail_pivot, "TailMace", Vector3(-tail_length - 0.13, -0.12, 0.0), Vector3(0.34, 0.28, 0.34), highlight_material, 16)
		for side: float in [-1.0, 1.0]:
			add_horn(tail_pivot, "TailMaceSpike" + str(side), Vector3(-tail_length - 0.25, -0.08, side * 0.15), Vector3(-0.7, 0.3, side), 0.28, 0.08, bone_material)
	var neck: Node3D = Node3D.new()
	neck.name = "NeckPivot"
	neck.position = Vector3(0.82, 1.52, 0.0)
	body.add_child(neck)
	if is_long_neck:
		add_segment(neck, "LongNeck", Vector3.ZERO, Vector3(0.35, 2.15, 0.0), 0.53, 0.32, base_material)
		add_segment(neck, "UpperNeck", Vector3(0.35, 2.05, 0.0), Vector3(0.63, 3.0, 0.0), 0.34, 0.25, base_material)
	else:
		add_segment(neck, "Neck", Vector3.ZERO, Vector3(0.5, 0.16, 0.0), 0.48, 0.38, base_material)
	var head_pivot: Node3D = Node3D.new()
	head_pivot.name = "HeadPivot"
	head_pivot.position = Vector3(1.05, 0.08, 0.0) if not is_long_neck else Vector3(0.63, 2.96, 0.0)
	neck.add_child(head_pivot)
	var head_size: Vector3 = Vector3(0.53, 0.43, 0.48)
	if species_id == "triceratops":
		head_size = Vector3(0.62, 0.55, 0.58)
	elif species_id == "tyrannosaurus":
		head_size = Vector3(0.76, 0.58, 0.58)
	elif is_long_neck:
		head_size = Vector3(0.54, 0.38, 0.4)
	elif species_id == "mosasaurus":
		head_size = Vector3(0.78, 0.43, 0.43)
	add_sphere(head_pivot, "Skull", Vector3(0.24, 0.0, 0.0), head_size, base_material, 24)
	add_sphere(head_pivot, "Muzzle", Vector3(0.61, -0.12, 0.0), Vector3(0.43, 0.25, 0.37), highlight_material, 20)
	var jaw_pivot: Node3D = Node3D.new()
	jaw_pivot.name = "JawPivot"
	jaw_pivot.position = Vector3(0.47, -0.2, 0.0)
	head_pivot.add_child(jaw_pivot)
	add_sphere(jaw_pivot, "LowerJaw", Vector3(0.22, -0.06, 0.0), Vector3(0.48, 0.14, 0.34), mouth_material, 18)
	for side: float in [-1.0, 1.0]:
		add_sphere(head_pivot, "EyeSocket" + str(side), Vector3(0.18, 0.22, side * 0.39), Vector3(0.18, 0.17, 0.08), dark_material, 16)
		add_sphere(head_pivot, "Eye" + str(side), Vector3(0.22, 0.23, side * 0.455), Vector3(0.085, 0.085, 0.045), eye_material, 16)
		add_sphere(head_pivot, "Pupil" + str(side), Vector3(0.24, 0.235, side * 0.491), Vector3(0.035, 0.052, 0.022), pupil_material, 12)
		add_sphere(head_pivot, "Nostril" + str(side), Vector3(0.82, -0.03, side * 0.18), Vector3(0.045, 0.035, 0.028), dark_material, 10)
	if species_id == "triceratops":
		add_sphere(head_pivot, "Frill", Vector3(-0.18, 0.25, 0.0), Vector3(0.2, 0.55, 0.66), highlight_material, 20)
		add_horn(head_pivot, "NoseHorn", Vector3(0.7, 0.08, 0.0), Vector3(0.9, 0.65, 0.0), 0.58, 0.13, bone_material)
		for side: float in [-1.0, 1.0]:
			add_horn(head_pivot, "BrowHorn" + str(side), Vector3(0.0, 0.35, side * 0.4), Vector3(0.35, 0.92, side * 0.12), 0.75, 0.13, bone_material)
	elif species_id == "raptor":
		add_sphere(head_pivot, "Crest", Vector3(-0.08, 0.34, 0.0), Vector3(0.27, 0.1, 0.2), highlight_material, 16)
		for tooth_index: int in range(5):
			var tx: float = 0.23 + float(tooth_index) * 0.13
			add_horn(jaw_pivot, "Tooth" + str(tooth_index), Vector3(tx, 0.04, -0.24), Vector3(0.05, -1.0, 0.0), 0.11, 0.035, bone_material)
	elif species_id == "ankylosaurus":
		for armor_index: int in range(12):
			var armor_x: float = -0.86 + float(armor_index % 6) * 0.33
			var armor_z: float = -0.52 if armor_index < 6 else 0.52
			add_sphere(body, "ArmorPlate" + str(armor_index), Vector3(armor_x, 1.72, armor_z), Vector3(0.23, 0.19, 0.19), highlight_material, 12)
	elif species_id == "stegosaurus":
		for plate_index: int in range(7):
			var px: float = 0.7 - float(plate_index) * 0.3
			var pz: float = -0.35 if plate_index % 2 == 0 else 0.35
			add_sphere(body, "DorsalPlate" + str(plate_index), Vector3(px, 1.95, pz), Vector3(0.23, 0.44, 0.12), highlight_material, 16)
	elif species_id == "allosaurus" or species_id == "tyrannosaurus" or species_id == "spinosaurus":
		for tooth_index: int in range(7):
			var tx: float = 0.2 + float(tooth_index) * 0.115
			for side: float in [-1.0, 1.0]:
				add_horn(jaw_pivot, "LowerTooth_%d_%d" % [tooth_index, int(side)], Vector3(tx, 0.04, side * 0.25), Vector3(0.05, -1.0, 0.0), 0.15, 0.035, bone_material)
				add_horn(head_pivot, "UpperTooth_%d_%d" % [tooth_index, int(side)], Vector3(tx, -0.18, side * 0.25), Vector3(0.04, -1.0, 0.0), 0.105, 0.03, bone_material)
	var leg_positions: Array[Vector3] = [Vector3(0.65, 0.95, -0.36), Vector3(0.65, 0.95, 0.36), Vector3(-0.72, 0.95, -0.38), Vector3(-0.72, 0.95, 0.38)]
	for index: int in range(leg_positions.size()):
		if is_aquatic:
			continue
		if is_biped and index < 2:
			continue
		if is_biped and index >= 2:
			continue
		var leg: Node3D = Node3D.new()
		leg.name = ["LegFrontLeft", "LegFrontRight", "LegBackLeft", "LegBackRight"][index]
		leg.position = leg_positions[index]
		body.add_child(leg)
		var upper_scale: Vector3 = Vector3(0.24, 0.52, 0.23)
		if species_id == "stegosaurus":
			upper_scale = Vector3(0.3, 0.58, 0.28)
		add_sphere(leg, "UpperLeg", Vector3(0.0, -0.2, 0.0), upper_scale, base_material, 16)
		add_sphere(leg, "LowerLeg", Vector3(0.04, -0.64, 0.0), Vector3(0.18, 0.42, 0.19), base_material, 16)
		add_box(leg, "Foot", Vector3(0.16, -0.91, 0.0), Vector3(0.45, 0.15, 0.28), dark_material)
		for toe: int in range(3):
			var toe_z: float = (float(toe) - 1.0) * 0.13
			add_horn(leg, "Claw" + str(toe), Vector3(0.36, -0.94, toe_z), Vector3(1.0, -0.08, 0.0), 0.16, 0.04, bone_material)
	if is_aquatic:
		for side: float in [-1.0, 1.0]:
			var flipper: Node3D = Node3D.new()
			flipper.name = "Flipper" + str(side)
			flipper.position = Vector3(0.35, 1.05, side * 0.52)
			body.add_child(flipper)
			add_segment(flipper, "FlipperBone", Vector3.ZERO, Vector3(0.32, -0.12, side * 0.86), 0.18, 0.06, base_material)
			add_sphere(flipper, "FlipperPaddle", Vector3(0.34, -0.13, side * 0.83), Vector3(0.34, 0.09, 0.48), highlight_material, 14)
	if is_biped:
		for side: float in [-1.0, 1.0]:
			var hip_x: float = 0.36 if side > 0 else -0.1
			var leg_name: String = "LegFrontLeft" if side < 0 else "LegFrontRight"
			var leg: Node3D = Node3D.new()
			leg.name = leg_name
			leg.position = Vector3(hip_x, 0.9, side * 0.31)
			body.add_child(leg)
			add_sphere(leg, "Thigh", Vector3(0.0, -0.24, 0.0), Vector3(0.32, 0.57, 0.28), base_material, 18)
			add_segment(leg, "Shin", Vector3(0.04, -0.42, 0.0), Vector3(0.17, -0.9, 0.0), 0.22, 0.13, base_material)
			add_box(leg, "Foot", Vector3(0.31, -0.95, 0.0), Vector3(0.55, 0.14, 0.28), dark_material)
			for toe: int in range(3):
				add_horn(leg, "Claw" + str(toe), Vector3(0.52, -0.95, (float(toe) - 1.0) * 0.12), Vector3(1.0, -0.06, 0.0), 0.19, 0.045, bone_material)
			var arm: Node3D = Node3D.new()
			arm.name = "Arm" + str(side)
			arm.position = Vector3(0.82, 1.48, side * 0.42)
			body.add_child(arm)
			add_segment(arm, "UpperArm", Vector3.ZERO, Vector3(0.28, -0.24, side * 0.05), 0.16, 0.11, base_material)
			add_segment(arm, "Forearm", Vector3(0.28, -0.24, side * 0.05), Vector3(0.39, -0.42, side * 0.08), 0.11, 0.075, base_material)
			for claw_index: int in range(3):
				add_horn(arm, "ArmClaw" + str(claw_index), Vector3(0.39, -0.42, side * 0.08 + (float(claw_index) - 1.0) * 0.06), Vector3(0.8, -0.4, side * 0.05), 0.14, 0.028, bone_material)
	# Surface detail: irregular rows of small osteoderms and scales.
	for row: int in range(5):
		for column: int in range(13):
			var x: float = -1.02 + float(column) * 0.17
			var z: float = -0.52 + float(row) * 0.26
			var y: float = 1.82 - absf(x) * 0.13 + (0.035 if row == 2 else 0.0)
			var scale_value: float = 0.052 if column % 3 == 0 else 0.034
			var scale_color: Material = highlight_material if (column + row) % 5 == 0 else dark_material
			add_sphere(body, "Scale_%d_%d" % [row, column], Vector3(x, y, z), Vector3(scale_value, scale_value * 0.72, scale_value), scale_color, 8)
	# A small dorsal ridge gives the silhouette more depth.
	for ridge_index: int in range(7):
		var ridge_x: float = 0.65 - float(ridge_index) * 0.24
		add_sphere(body, "DorsalRidge" + str(ridge_index), Vector3(ridge_x, 2.0, 0.0), Vector3(0.12, 0.1, 0.15), dark_material, 10)
	actor.set_meta("species_data", data)
	actor.set_meta("species_id", species_id)
	return actor
