extends Node2D

const W := 1280.0
const H := 720.0
const GROUND := 565.0
const BLUE := Color(0.22, 0.66, 1.0)
const RED := Color(0.95, 0.27, 0.22)
const GOLD := Color(1.0, 0.78, 0.18)

var gold := 160
var base_hp := 100
var enemy_hp := 100
var elapsed := 0.0
var wave_timer := 5.0
var units: Array[Dictionary] = []
var message := "Treine tropas e destrua a base vermelha!"
var selected := "soldier"

func _ready() -> void:
	get_viewport().size_changed.connect(queue_redraw)
	units.append(make_unit("miner", 270.0, 0))
	units.append(make_unit("soldier", 420.0, 0))
	units.append(make_unit("soldier", 850.0, 1))
	queue_redraw()

func make_unit(kind: String, x: float, team: int) -> Dictionary:
	return {"kind": kind, "x": x, "team": team, "hp": 100.0, "cool": randf_range(0.1, 1.0), "phase": randf() * TAU}

func _process(delta: float) -> void:
	elapsed += delta
	wave_timer -= delta
	if wave_timer <= 0.0 and enemy_hp > 0:
		units.append(make_unit("soldier" if randi() % 3 != 0 else "archer", 870.0, 1))
		wave_timer = maxf(4.0, 10.0 - elapsed * 0.025)
	gold += int(delta * 2.0)
	for u in units:
		var team := int(u.team)
		var direction := 1.0 if team == 0 else -1.0
		var target := 930.0 if team == 0 else 350.0
		if u.kind == "miner" and team == 0:
			continue
		var dist := absf(target - float(u.x))
		if dist > 52.0:
			u.x = clampf(float(u.x) + direction * (42.0 if u.kind == "giant" else 58.0) * delta, 360.0 if team == 0 else 390.0, 900.0 if team == 0 else 920.0)
		else:
			u.cool = float(u.cool) - delta
			if float(u.cool) <= 0.0:
				var damage := 16.0 if u.kind == "archer" else (27.0 if u.kind == "giant" else 12.0)
				if team == 0:
					enemy_hp = maxf(0.0, enemy_hp - damage)
				else:
					base_hp = maxf(0.0, base_hp - damage)
				u.cool = 1.15 if u.kind == "archer" else 0.9
	queue_redraw()

func _draw() -> void:
	# Sky, distant hills and battlefield
	draw_rect(Rect2(0, 0, W, H), Color("#9bd5ed"))
	draw_circle(Vector2(1080, 105), 48, Color("#ffe59a"))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 470), Vector2(190, 280), Vector2(390, 470)]), Color("#7eaa8a"))
	draw_colored_polygon(PackedVector2Array([Vector2(280, 470), Vector2(520, 300), Vector2(760, 470)]), Color("#6f9d80"))
	draw_rect(Rect2(0, 470, W, 250), Color("#b8a06c"))
	draw_rect(Rect2(0, GROUND, W, 155), Color("#6e8b42"))
	draw_line(Vector2(0, GROUND), Vector2(W, GROUND), Color("#425c2e"), 5)
	_draw_castle(70, BLUE, true)
	_draw_castle(1110, RED, false)
	_draw_hud()
	for u in units:
		_draw_unit(u)
	_draw_controls()
	if base_hp <= 0.0:
		_draw_banner("SUA BASE FOI DESTRUÍDA!")
	elif enemy_hp <= 0.0:
		_draw_banner("VITÓRIA! A BASE INIMIGA CAIU!")
	else:
		draw_string(ThemeDB.fallback_font, Vector2(430, 675), message, HORIZONTAL_ALIGNMENT_LEFT, 600, 20, Color.WHITE)

func _draw_castle(x: float, tint: Color, friendly: bool) -> void:
	draw_rect(Rect2(x, 330, 105, 235), tint.darkened(0.25))
	draw_rect(Rect2(x + 12, 350, 81, 215), tint)
	for i in range(3):
		draw_rect(Rect2(x - 5 + i * 38, 305, 34, 35), tint.darkened(0.12))
	draw_rect(Rect2(x + 38, 455, 30, 110), Color("#45352d"))
	draw_string(ThemeDB.fallback_font, Vector2(x - 8, 290), "ALIADOS" if friendly else "INIMIGO", HORIZONTAL_ALIGNMENT_LEFT, 125, 17, Color.WHITE)

func _draw_hud() -> void:
	draw_rect(Rect2(0, 0, W, 74), Color(0.06, 0.09, 0.12, 0.88))
	draw_string(ThemeDB.fallback_font, Vector2(25, 30), "STICK WAR: BATTLE LEGACY", HORIZONTAL_ALIGNMENT_LEFT, 430, 25, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(25, 58), "OURO: " + str(gold), HORIZONTAL_ALIGNMENT_LEFT, 200, 20, GOLD)
	_draw_bar(475, 20, 260, base_hp, BLUE, "SUA BASE")
	_draw_bar(825, 20, 260, enemy_hp, RED, "BASE INIMIGA")

func _draw_bar(x: float, y: float, width: float, value: float, color: Color, label: String) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(x, y + 14), label, HORIZONTAL_ALIGNMENT_LEFT, width, 15, Color.WHITE)
	draw_rect(Rect2(x, y + 20, width, 15), Color("#252525"))
	draw_rect(Rect2(x, y + 20, width * value / 100.0, 15), color)

func _draw_unit(u: Dictionary) -> void:
	var x := float(u.x)
	var y := GROUND
	var team := int(u.team)
	var c: Color = BLUE if team == 0 else RED
	var phase := elapsed * 8.0 + float(u.phase)
	var stride := sin(phase) * 13.0 if absf(x - (930.0 if team == 0 else 350.0)) > 52.0 else 2.0
	if u.kind == "miner":
		c = Color("#f4c542")
		draw_circle(Vector2(x, y - 48), 13, c)
		draw_line(Vector2(x, y - 35), Vector2(x, y - 8), c, 7)
		draw_line(Vector2(x, y - 25), Vector2(x - 17, y - 12), c, 5)
		draw_line(Vector2(x, y - 25), Vector2(x + 17, y - 15), c, 5)
		draw_line(Vector2(x, y - 8), Vector2(x - 12, y), c, 5)
		draw_line(Vector2(x, y - 8), Vector2(x + 12, y), c, 5)
		draw_line(Vector2(x + 18, y - 16), Vector2(x + 30, y - 36), Color("#6b4b2a"), 5)
	else:
		draw_circle(Vector2(x, y - 57), 13 if u.kind != "giant" else 20, c.darkened(0.1))
		draw_line(Vector2(x, y - 43), Vector2(x, y - 13), c, 8 if u.kind == "giant" else 6)
		draw_line(Vector2(x, y - 35), Vector2(x - 15, y - 22 + stride * 0.2), c, 5)
		draw_line(Vector2(x, y - 35), Vector2(x + 17, y - 22 - stride * 0.2), c, 5)
		draw_line(Vector2(x, y - 13), Vector2(x - 10 + stride, y), c, 6)
		draw_line(Vector2(x, y - 13), Vector2(x + 10 - stride, y), c, 6)
		if u.kind == "archer":
			draw_arc(Vector2(x + 20, y - 30), 15, -1.2, 1.2, 16, Color("#71452b"), 3)
		else:
			draw_line(Vector2(x + 17, y - 23), Vector2(x + 39, y - 48), Color("#d7dce4"), 4)
			draw_line(Vector2(x + 35, y - 52), Vector2(x + 43, y - 43), Color("#d7dce4"), 2)
		draw_rect(Rect2(x - 16, y - 80, 32, 4), Color("#292929"))
		draw_rect(Rect2(x - 16, y - 80, 32 * float(u.hp) / 100.0, 4), Color("#7cf078"))

func _draw_controls() -> void:
	var labels := ["MINER 40", "ESPADACHIM 60", "ARQUEIRO 80", "GIGANTE 120"]
	var colors := [Color("#9a7b32"), Color("#356caa"), Color("#427f9c"), Color("#8051a0")]
	for i in range(4):
		var r := Rect2(930, 405 + i * 61, 315, 51)
		draw_rect(r, colors[i])
		draw_rect(r, Color.WHITE, false, 2)
		draw_string(ThemeDB.fallback_font, Vector2(r.position.x + 18, r.position.y + 33), labels[i], HORIZONTAL_ALIGNMENT_LEFT, 280, 22, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(950, 690), "TOQUE PARA TREINAR", HORIZONTAL_ALIGNMENT_LEFT, 280, 15, Color.WHITE)

func _draw_banner(msg: String) -> void:
	draw_rect(Rect2(300, 250, 680, 125), Color(0.04, 0.05, 0.07, 0.92))
	draw_string(ThemeDB.fallback_font, Vector2(350, 325), msg, HORIZONTAL_ALIGNMENT_CENTER, 580, 30, Color.WHITE)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_handle_tap(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_tap(event.position)

func _handle_tap(pos: Vector2) -> void:
	if base_hp <= 0.0 or enemy_hp <= 0.0:
		return
	var idx := int((pos.y - 405.0) / 61.0)
	if pos.x >= 930.0 and pos.x <= 1250.0 and idx >= 0 and idx < 4:
		var kinds := ["miner", "soldier", "archer", "giant"]
		var costs := [40, 60, 80, 120]
		if gold >= costs[idx]:
			gold -= costs[idx]
			units.append(make_unit(kinds[idx], 260.0 if idx == 0 else 390.0, 0))
			message = kinds[idx].to_upper() + " TREINADO!"
		else:
			message = "OURO INSUFICIENTE!"
		queue_redraw()
