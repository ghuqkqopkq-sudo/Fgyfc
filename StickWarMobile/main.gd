extends Node2D

const W := 1280.0
const H := 720.0
const GROUND := 535.0
const BLUE := Color("#56a9ff")
const RED := Color("#f16a5b")
const GOLD := Color("#ffd15c")
const PANEL := Color("#111b2b")

const UNIT_DATA := {
	"miner": {"cost": 45, "hp": 85.0, "speed": 0.0, "damage": 0.0, "range": 0.0, "cooldown": 4.0},
	"soldier": {"cost": 65, "hp": 115.0, "speed": 61.0, "damage": 19.0, "range": 43.0, "cooldown": 0.88},
	"archer": {"cost": 90, "hp": 78.0, "speed": 43.0, "damage": 15.0, "range": 205.0, "cooldown": 1.35},
	"guardian": {"cost": 115, "hp": 175.0, "speed": 36.0, "damage": 24.0, "range": 48.0, "cooldown": 1.08},
	"giant": {"cost": 150, "hp": 285.0, "speed": 27.0, "damage": 43.0, "range": 62.0, "cooldown": 1.42}
}

var gold := 180
var base_hp := 100.0
var enemy_hp := 100.0
var elapsed := 0.0
var time_left := 600.0
var wave_timer := 8.0
var passive_gold_timer := 0.0
var next_unit_id := 1
var units: Array[Dictionary] = []
var arrows: Array[Dictionary] = []
var message := "Monte seu exército e proteja seu castelo!"
var match_over := false
var paused := false
var fury_time := 0.0
var fury_cooldown := 0.0
var rain_cooldown := 0.0
var repair_cooldown := 0.0
var shield_time := 0.0
var shake := 0.0
var sky_cloud_offset := 0.0
var banner_wave := 1
var show_wave_text := 2.2

func _ready() -> void:
	randomize()
	get_viewport().size_changed.connect(queue_redraw)
	_start_match()

func _start_match() -> void:
	gold = 180
	base_hp = 100.0
	enemy_hp = 100.0
	elapsed = 0.0
	time_left = 600.0
	wave_timer = 8.0
	passive_gold_timer = 0.0
	next_unit_id = 1
	units.clear()
	arrows.clear()
	match_over = false
	paused = false
	fury_time = 0.0
	fury_cooldown = 0.0
	rain_cooldown = 0.0
	repair_cooldown = 0.0
	shield_time = 0.0
	banner_wave = 1
	show_wave_text = 2.2
	message = "Monte seu exército e proteja seu castelo!"
	units.append(_make_unit("miner", 205.0, 0))
	units.append(_make_unit("soldier", 250.0, 0))
	units.append(_make_unit("soldier", 1040.0, 1))
	queue_redraw()

func _make_unit(kind: String, x: float, team: int) -> Dictionary:
	var data: Dictionary = UNIT_DATA[kind]
	var unit := {
		"id": next_unit_id,
		"kind": kind,
		"x": x,
		"team": team,
		"hp": float(data["hp"]),
		"max_hp": float(data["hp"]),
		"cool": randf_range(0.15, 0.85),
		"mine_cd": 2.0,
		"phase": randf() * TAU,
		"attack_flash": 0.0
	}
	next_unit_id += 1
	return unit

func _process(delta: float) -> void:
	if paused or match_over:
		return

	elapsed += delta
	time_left = maxf(0.0, time_left - delta)
	sky_cloud_offset = fposmod(sky_cloud_offset + delta * 5.0, 1500.0)
	show_wave_text = maxf(0.0, show_wave_text - delta)
	fury_time = maxf(0.0, fury_time - delta)
	fury_cooldown = maxf(0.0, fury_cooldown - delta)
	rain_cooldown = maxf(0.0, rain_cooldown - delta)
	repair_cooldown = maxf(0.0, repair_cooldown - delta)
	shield_time = maxf(0.0, shield_time - delta)
	shake = maxf(0.0, shake - delta * 18.0)

	passive_gold_timer += delta
	if passive_gold_timer >= 1.0:
		gold = mini(999, gold + int(passive_gold_timer))
		passive_gold_timer = fmod(passive_gold_timer, 1.0)

	wave_timer -= delta
	if wave_timer <= 0.0 and enemy_hp > 0.0:
		_spawn_enemy_wave()
		var difficulty := minf(4.0, elapsed / 140.0)
		wave_timer = maxf(4.8, 9.5 - difficulty)
		banner_wave += 1
		show_wave_text = 1.7

	_process_units(delta)
	_process_arrows(delta)
	_remove_dead_units()

	if base_hp <= 0.0:
		match_over = true
		message = "Seu castelo foi derrotado."
	elif enemy_hp <= 0.0:
		match_over = true
		message = "Você derrubou o castelo inimigo!"
	elif time_left <= 0.0:
		match_over = true
		if base_hp > enemy_hp:
			message = "Tempo esgotado: vitória por resistência!"
		elif base_hp < enemy_hp:
			message = "Tempo esgotado: o inimigo resistiu mais."
		else:
			message = "Tempo esgotado: empate!"
	queue_redraw()

func _spawn_enemy_wave() -> void:
	var alive_enemy := 0
	for unit in units:
		if int(unit["team"]) == 1:
			alive_enemy += 1
	if alive_enemy >= 13:
		return

	var kind := "soldier"
	var roll := randf()
	if elapsed > 65.0 and roll < 0.34:
		kind = "archer"
	elif elapsed > 130.0 and roll < 0.57:
		kind = "guardian"
	elif elapsed > 220.0 and roll < 0.22:
		kind = "giant"
	units.append(_make_unit(kind, 1060.0 + randf_range(-18.0, 18.0), 1))
	if elapsed > 100.0 and randf() < 0.3 and alive_enemy < 11:
		units.append(_make_unit("soldier", 1080.0, 1))
	message = "ONDA %02d: reforços inimigos chegaram!" % banner_wave

func _process_units(delta: float) -> void:
	for unit in units:
		var team := int(unit["team"])
		var kind := String(unit["kind"])
		unit["attack_flash"] = maxf(0.0, float(unit["attack_flash"]) - delta)
		if kind == "miner":
			if team == 0:
				unit["mine_cd"] = float(unit["mine_cd"]) - delta
				if float(unit["mine_cd"]) <= 0.0:
					gold = mini(999, gold + 32)
					unit["mine_cd"] = 4.4
					message = "Seu minerador trouxe 32 de ouro!"
			continue

		var target_id := -1
		var target_distance := 100000.0
		var target_x := 0.0
		for other in units:
			if int(other["team"]) == team or float(other["hp"]) <= 0.0:
				continue
			var distance := absf(float(other["x"]) - float(unit["x"]))
			var detection := 235.0 if kind == "archer" else 155.0
			if distance < detection and distance < target_distance:
				target_distance = distance
				target_id = int(other["id"])
				target_x = float(other["x"])

		var attack_range := float(UNIT_DATA[kind]["range"])
		var cooldown := float(UNIT_DATA[kind]["cooldown"])
		if team == 0 and fury_time > 0.0:
			cooldown *= 0.58
		unit["cool"] = maxf(0.0, float(unit["cool"]) - delta)

		if target_id >= 0:
			var direction_to_target := signf(target_x - float(unit["x"]))
			if target_distance > attack_range:
				unit["x"] = float(unit["x"]) + direction_to_target * float(UNIT_DATA[kind]["speed"]) * delta
			elif float(unit["cool"]) <= 0.0:
				var damage := float(UNIT_DATA[kind]["damage"])
				if kind == "archer":
					_fire_arrow(unit, target_id, damage)
				else:
					_damage_unit(target_id, damage)
					shake = maxf(shake, 1.8 if kind == "giant" else 0.7)
				unit["attack_flash"] = 0.22
				unit["cool"] = cooldown
		else:
			var destination := 1060.0 if team == 0 else 190.0
			var direction_to_castle := signf(destination - float(unit["x"]))
			var castle_range := 66.0 if kind == "giant" else 48.0
			if absf(destination - float(unit["x"])) > castle_range:
				unit["x"] = float(unit["x"]) + direction_to_castle * float(UNIT_DATA[kind]["speed"]) * delta
			elif float(unit["cool"]) <= 0.0:
				var castle_damage := float(UNIT_DATA[kind]["damage"])
				if team == 0:
					enemy_hp = maxf(0.0, enemy_hp - castle_damage)
				else:
					var final_damage := castle_damage * (0.45 if shield_time > 0.0 else 1.0)
					base_hp = maxf(0.0, base_hp - final_damage)
				unit["attack_flash"] = 0.22
				unit["cool"] = cooldown
				shake = maxf(shake, 2.5)

		unit["x"] = clampf(float(unit["x"]), 175.0, 1100.0)

func _fire_arrow(unit: Dictionary, target_id: int, damage: float) -> void:
	var direction := 1.0 if int(unit["team"]) == 0 else -1.0
	arrows.append({
		"x": float(unit["x"]) + direction * 19.0,
		"y": GROUND - 57.0,
		"target_id": target_id,
		"team": int(unit["team"]),
		"damage": damage,
		"speed": 430.0
	})

func _process_arrows(delta: float) -> void:
	var remaining: Array[Dictionary] = []
	for arrow in arrows:
		var target := _get_unit_by_id(int(arrow["target_id"]))
		if target.is_empty() or float(target["hp"]) <= 0.0:
			continue
		var direction := 1.0 if int(arrow["team"]) == 0 else -1.0
		var target_x := float(target["x"])
		var old_x := float(arrow["x"])
		var new_x := old_x + direction * float(arrow["speed"]) * delta
		if (direction > 0.0 and new_x >= target_x - 12.0) or (direction < 0.0 and new_x <= target_x + 12.0):
			_damage_unit(int(arrow["target_id"]), float(arrow["damage"]))
		else:
			arrow["x"] = new_x
			remaining.append(arrow)
	arrows = remaining

func _get_unit_by_id(unit_id: int) -> Dictionary:
	for unit in units:
		if int(unit["id"]) == unit_id:
			return unit
	return {}

func _damage_unit(unit_id: int, amount: float) -> void:
	for unit in units:
		if int(unit["id"]) == unit_id:
			unit["hp"] = maxf(0.0, float(unit["hp"]) - amount)
			return

func _remove_dead_units() -> void:
	var survivors: Array[Dictionary] = []
	for unit in units:
		if float(unit["hp"]) > 0.0:
			survivors.append(unit)
	units = survivors

func _draw() -> void:
	_draw_background()
	_draw_castle(32.0, BLUE, true)
	_draw_castle(1130.0, RED, false)
	_draw_battlefield_details()
	for unit in units:
		_draw_unit(unit)
	_draw_arrows()
	_draw_hud()
	_draw_bottom_panel()
	if show_wave_text > 0.0 and not match_over:
		_draw_wave_label()
	if paused:
		_draw_overlay("JOGO PAUSADO", "Toque em CONTINUAR para voltar")
	elif match_over:
		_draw_overlay("FIM DA BATALHA", message + "  Toque para jogar novamente")

func _draw_background() -> void:
	draw_rect(Rect2(0, 0, W, H), Color("#83c8e6"))
	draw_circle(Vector2(1040.0, 112.0), 43.0, Color("#fff0b0"))
	for i in range(5):
		var cloud_x := fposmod(float(i) * 315.0 + sky_cloud_offset, 1500.0) - 100.0
		var cloud_y := 95.0 + float(i % 3) * 54.0
		draw_circle(Vector2(cloud_x, cloud_y), 22.0, Color("#eff8f7", 0.82))
		draw_circle(Vector2(cloud_x + 23.0, cloud_y - 8.0), 27.0, Color("#eff8f7", 0.82))
		draw_circle(Vector2(cloud_x + 48.0, cloud_y + 2.0), 19.0, Color("#eff8f7", 0.82))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 405), Vector2(140, 267), Vector2(300, 405)]), Color("#7fae8a"))
	draw_colored_polygon(PackedVector2Array([Vector2(210, 410), Vector2(440, 246), Vector2(665, 410)]), Color("#719e7d"))
	draw_colored_polygon(PackedVector2Array([Vector2(570, 410), Vector2(800, 270), Vector2(1010, 410)]), Color("#7fae8a"))
	draw_colored_polygon(PackedVector2Array([Vector2(900, 410), Vector2(1090, 255), Vector2(1280, 410)]), Color("#719e7d"))
	draw_rect(Rect2(0, 405, W, 170), Color("#c9b27b"))
	draw_rect(Rect2(0, GROUND, W, 185), Color("#648d43"))
	draw_rect(Rect2(0, GROUND, W, 10), Color("#4c7037"))
	for i in range(42):
		var gx := float((i * 97) % 1280)
		var gy := GROUND + 22.0 + float((i * 31) % 110)
		draw_line(Vector2(gx, gy), Vector2(gx + 5.0, gy - 7.0), Color("#83a94e"), 2.0)
		if i % 4 == 0:
			draw_circle(Vector2(gx + 8.0, gy - 3.0), 2.5, Color("#f4d98a"))

func _draw_battlefield_details() -> void:
	for side in [0, 1]:
		var tx := 225.0 if side == 0 else 1050.0
		for tree_i in range(3):
			var tree_x := tx + float(tree_i) * 28.0
			draw_rect(Rect2(tree_x - 4.0, 423.0, 9.0, 55.0), Color("#70513a"))
			draw_circle(Vector2(tree_x, 411.0), 19.0, Color("#3f7748"))
			draw_circle(Vector2(tree_x - 12.0, 424.0), 13.0, Color("#568a4e"))
			draw_circle(Vector2(tree_x + 10.0, 426.0), 12.0, Color("#659853"))
	draw_rect(Rect2(570.0, 486.0, 140.0, 49.0), Color("#9e875f"))
	draw_line(Vector2(570, 486), Vector2(710, 486), Color("#d4bd8d"), 3.0)
	for i in range(8):
		var stone_x := 580.0 + float(i) * 17.0
		draw_circle(Vector2(stone_x, 510.0 + sin(float(i)) * 4.0), 4.0, Color("#786b56"))

func _draw_castle(x: float, tint: Color, friendly: bool) -> void:
	var dark := tint.darkened(0.38)
	draw_rect(Rect2(x + 4, 338, 112, 198), dark)
	draw_rect(Rect2(x + 13, 354, 94, 182), tint.darkened(0.12))
	draw_rect(Rect2(x + 24, 371, 71, 165), tint)
	for i in range(4):
		var bx := x - 1.0 + float(i) * 30.0
		draw_rect(Rect2(bx, 315, 28, 43), tint.darkened(0.12))
		draw_rect(Rect2(bx + 5, 322, 18, 10), tint.lightened(0.14))
	draw_rect(Rect2(x + 48, 444, 32, 92), Color("#3a302d"))
	draw_arc(Vector2(x + 64, 445), 16, PI, TAU, 18, Color("#59463a"), 3.0)
	for row in range(4):
		draw_line(Vector2(x + 17, 381 + row * 35), Vector2(x + 103, 381 + row * 35), dark, 2.0)
	draw_rect(Rect2(x + 25, 390, 17, 24), Color("#293544"))
	draw_rect(Rect2(x + 84, 390, 17, 24), Color("#293544"))
	var flag_x := x + 61.0
	draw_line(Vector2(flag_x, 315), Vector2(flag_x, 262), Color("#453c36"), 4.0)
	var flag_dir := 1.0 if friendly else -1.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(flag_x, 265),
		Vector2(flag_x + flag_dir * 42.0, 275),
		Vector2(flag_x, 293)
	]), tint.lightened(0.18))
	draw_string(ThemeDB.fallback_font, Vector2(x - 5, 300), "ALIADOS" if friendly else "INIMIGO", HORIZONTAL_ALIGNMENT_CENTER, 130, 17, Color.WHITE)

func _draw_unit(unit: Dictionary) -> void:
	var x := float(unit["x"])
	var team := int(unit["team"])
	var kind := String(unit["kind"])
	var tint: Color = BLUE if team == 0 else RED
	var direction := 1.0 if team == 0 else -1.0
	var phase := elapsed * (8.0 if kind != "giant" else 5.5) + float(unit["phase"])
	var moving := kind != "miner" and float(unit["attack_flash"]) <= 0.0
	var stride := sin(phase) * (10.0 if moving else 2.0)
	var scale := 1.55 if kind == "giant" else (1.2 if kind == "guardian" else 1.0)
	var y := GROUND - 3.0

	draw_ellipse(Vector2(x, y + 1.0), Vector2(23.0 * scale, 6.0), Color(0.05, 0.08, 0.1, 0.22))
	if kind == "miner":
		_draw_miner(x, y, tint, phase)
		return

	var body_top := y - 55.0 * scale
	var head_y := y - 75.0 * scale
	var head_radius := 12.0 * scale
	var body_color := tint.darkened(0.1)
	if kind == "guardian":
		body_color = Color("#d6dce5") if team == 0 else Color("#e5a09a")
	elif kind == "giant":
		body_color = tint.darkened(0.28)

	draw_circle(Vector2(x, head_y), head_radius, Color("#e8c4a0"))
	draw_arc(Vector2(x, head_y), head_radius, PI, TAU, 20, Color("#302f32"), 4.0 * scale)
	draw_line(Vector2(x, body_top), Vector2(x, y - 24.0 * scale), body_color, 9.0 * scale)
	draw_line(Vector2(x, body_top + 7.0), Vector2(x - 17.0 * scale, y - 39.0 * scale + stride * 0.22), body_color, 5.5 * scale)
	draw_line(Vector2(x, body_top + 7.0), Vector2(x + 16.0 * scale, y - 38.0 * scale - stride * 0.22), body_color, 5.5 * scale)
	draw_line(Vector2(x, y - 24.0 * scale), Vector2(x - 11.0 * scale + stride, y), body_color, 6.0 * scale)
	draw_line(Vector2(x, y - 24.0 * scale), Vector2(x + 11.0 * scale - stride, y), body_color, 6.0 * scale)

	if kind == "archer":
		draw_arc(Vector2(x + direction * 19.0, y - 43.0 * scale), 15.0 * scale, -1.3, 1.3, 16, Color("#71482e"), 3.0)
		draw_line(Vector2(x + direction * 18.0, y - 57.0 * scale), Vector2(x + direction * 18.0, y - 28.0 * scale), Color("#d8c9a2"), 1.5)
	elif kind == "guardian":
		draw_rect(Rect2(x - direction * 21.0, y - 54.0 * scale, 16.0 * scale, 27.0 * scale), Color("#8794a7"))
		draw_line(Vector2(x + direction * 12.0, y - 35.0 * scale), Vector2(x + direction * 38.0, y - 51.0 * scale), Color("#d7dce4"), 5.0)
	elif kind == "giant":
		draw_line(Vector2(x + direction * 12.0, y - 35.0 * scale), Vector2(x + direction * 46.0, y - 20.0 * scale), Color("#624a3e"), 9.0)
		draw_circle(Vector2(x + direction * 47.0, y - 20.0 * scale), 8.0, Color("#71523d"))
	else:
		draw_line(Vector2(x + direction * 12.0, y - 36.0 * scale), Vector2(x + direction * 37.0, y - 58.0 * scale), Color("#dce2e8"), 4.0)
		draw_line(Vector2(x + direction * 34.0, y - 62.0 * scale), Vector2(x + direction * 41.0, y - 54.0 * scale), Color("#dce2e8"), 2.0)

	if team == 0 and fury_time > 0.0:
		draw_arc(Vector2(x, y - 42.0 * scale), 29.0 * scale, 0.0, TAU, 24, Color("#ffe36b", 0.8), 2.0)
	_draw_unit_health(x, y - 102.0 * scale, float(unit["hp"]) / float(unit["max_hp"]))

func _draw_miner(x: float, y: float, tint: Color, phase: float) -> void:
	draw_circle(Vector2(x, y - 49.0), 12.0, Color("#edbd88"))
	draw_arc(Vector2(x, y - 49.0), 12.0, PI, TAU, 16, Color("#57452c"), 5.0)
	draw_line(Vector2(x, y - 37.0), Vector2(x, y - 10.0), Color("#d6a72e"), 7.0)
	draw_line(Vector2(x, y - 29.0), Vector2(x - 14.0, y - 18.0), Color("#d6a72e"), 5.0)
	draw_line(Vector2(x, y - 29.0), Vector2(x + 14.0, y - 18.0 + sin(phase) * 7.0), Color("#d6a72e"), 5.0)
	draw_line(Vector2(x, y - 10.0), Vector2(x - 10.0, y), Color("#342f2c"), 5.0)
	draw_line(Vector2(x, y - 10.0), Vector2(x + 10.0, y), Color("#342f2c"), 5.0)
	draw_line(Vector2(x + 17.0, y - 18.0), Vector2(x + 27.0, y - 39.0 + sin(phase) * 5.0), Color("#73502f"), 4.0)
	draw_line(Vector2(x + 23.0, y - 42.0), Vector2(x + 34.0, y - 35.0), Color("#a9b3bc"), 4.0)
	_draw_unit_health(x, y - 73.0, 1.0)

func _draw_unit_health(x: float, y: float, ratio: float) -> void:
	draw_rect(Rect2(x - 17.0, y, 34.0, 5.0), Color("#242a2c"))
	var color := Color("#7fe078") if ratio > 0.45 else Color("#ffc35b")
	draw_rect(Rect2(x - 17.0, y, 34.0 * clampf(ratio, 0.0, 1.0), 5.0), color)

func _draw_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(20):
		var angle := TAU * float(i) / 20.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)

func _draw_arrows() -> void:
	for arrow in arrows:
		var x := float(arrow["x"])
		var y := float(arrow["y"])
		var direction := 1.0 if int(arrow["team"]) == 0 else -1.0
		draw_line(Vector2(x, y), Vector2(x - direction * 17.0, y + 2.5), Color("#62472c"), 3.0)
		draw_line(Vector2(x, y), Vector2(x - direction * 5.0, y - 4.0), Color("#e4e9ed"), 2.0)

func _draw_hud() -> void:
	draw_rect(Rect2(0, 0, W, 82), Color(0.055, 0.085, 0.12, 0.94))
	draw_rect(Rect2(0, 78, W, 4), Color("#d0ae5e"))
	draw_string(ThemeDB.fallback_font, Vector2(24, 34), "STICK WAR", HORIZONTAL_ALIGNMENT_LEFT, 280, 27, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(26, 62), "CONFRONTO ÉPICO  •  V 0.2", HORIZONTAL_ALIGNMENT_LEFT, 300, 15, Color("#a9c4d7"))
	draw_circle(Vector2(342, 43), 12, GOLD)
	draw_string(ThemeDB.fallback_font, Vector2(362, 51), str(gold), HORIZONTAL_ALIGNMENT_LEFT, 95, 24, GOLD)
	_draw_bar(485, 17, 235, base_hp, BLUE, "SEU CASTELO")
	var seconds := int(ceil(time_left))
	var clock := "%02d:%02d" % [seconds / 60, seconds % 60]
	draw_rect(Rect2(745, 14, 112, 51), Color("#26384a"))
	draw_string(ThemeDB.fallback_font, Vector2(758, 49), clock, HORIZONTAL_ALIGNMENT_LEFT, 90, 25, Color.WHITE)
	_draw_bar(900, 17, 235, enemy_hp, RED, "CASTELO INIMIGO")
	var pause_rect := Rect2(1160, 17, 96, 48)
	draw_rect(pause_rect, Color("#35495c"))
	draw_rect(pause_rect, Color("#8ba1b5"), false, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(1175, 48), "PAUSAR", HORIZONTAL_ALIGNMENT_LEFT, 80, 17, Color.WHITE)

func _draw_bar(x: float, y: float, width: float, value: float, color: Color, label: String) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(x, y + 13), label, HORIZONTAL_ALIGNMENT_LEFT, width, 14, Color("#e9eef2"))
	draw_rect(Rect2(x, y + 20, width, 16), Color("#202a32"))
	draw_rect(Rect2(x + 2, y + 22, (width - 4.0) * clampf(value / 100.0, 0.0, 1.0), 12), color)

func _draw_bottom_panel() -> void:
	draw_rect(Rect2(0, 574, W, 146), Color(0.055, 0.075, 0.105, 0.97))
	draw_rect(Rect2(0, 574, W, 3), Color("#d0ae5e"))
	draw_string(ThemeDB.fallback_font, Vector2(20, 596), message, HORIZONTAL_ALIGNMENT_LEFT, 900, 16, Color("#f3e6c5"))
	var names := ["MINERADOR", "ESPADACHIM", "ARQUEIRO", "GUARDIÃO", "GIGANTE"]
	var kinds := ["miner", "soldier", "archer", "guardian", "giant"]
	var short_desc := ["+ OURO", "EQUILÍBRIO", "LONGO ALCANCE", "MUITA DEFESA", "DANO PESADO"]
	for i in range(5):
		var x := 18.0 + float(i) * 174.0
		var rect := Rect2(x, 608, 164, 92)
		var cost := int(UNIT_DATA[kinds[i]]["cost"])
		var affordable := gold >= cost and not match_over
		var tint := Color("#315b55") if i == 0 else (Color("#345c83") if i == 1 else (Color("#3a6c7c") if i == 2 else (Color("#5a647c") if i == 3 else Color("#76523d"))))
		if not affordable:
			tint = tint.darkened(0.48)
		draw_rect(rect, tint)
		draw_rect(rect, Color("#91b7c6"), false, 2.0)
		draw_string(ThemeDB.fallback_font, Vector2(x + 9, 633), names[i], HORIZONTAL_ALIGNMENT_LEFT, 150, 15, Color.WHITE)
		draw_string(ThemeDB.fallback_font, Vector2(x + 9, 653), short_desc[i], HORIZONTAL_ALIGNMENT_LEFT, 150, 12, Color("#d7e3e9"))
		draw_string(ThemeDB.fallback_font, Vector2(x + 9, 685), "OURO " + str(cost), HORIZONTAL_ALIGNMENT_LEFT, 145, 17, GOLD)

	var fury_rect := Rect2(892, 608, 172, 92)
	var fury_ready := gold >= 100 and fury_cooldown <= 0.0 and not match_over
	draw_rect(fury_rect, Color("#905a24") if fury_ready else Color("#483c32"))
	draw_rect(fury_rect, Color("#f0c878"), false, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(909, 635), "FÚRIA", HORIZONTAL_ALIGNMENT_LEFT, 140, 20, Color.WHITE)
	var fury_label := "100 OURO" if fury_cooldown <= 0.0 else "RECARGA %02dS" % int(ceil(fury_cooldown))
	draw_string(ThemeDB.fallback_font, Vector2(909, 662), fury_label, HORIZONTAL_ALIGNMENT_LEFT, 150, 15, GOLD)
	draw_string(ThemeDB.fallback_font, Vector2(909, 684), "ATAQUE RÁPIDO", HORIZONTAL_ALIGNMENT_LEFT, 155, 12, Color("#ffe7bb"))
	var rain_rect := Rect2(1074, 608, 94, 92)
	var rain_ready := gold >= 80 and rain_cooldown <= 0.0 and not match_over
	draw_rect(rain_rect, Color("#315e86") if rain_ready else Color("#303d4b"))
	draw_rect(rain_rect, Color("#8dc9ed"), false, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(1082, 635), "CHUVA", HORIZONTAL_ALIGNMENT_LEFT, 80, 16, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(1082, 655), "80 OURO", HORIZONTAL_ALIGNMENT_LEFT, 80, 13, GOLD)
	draw_string(ThemeDB.fallback_font, Vector2(1082, 680), "%02dS" % int(ceil(rain_cooldown)) if rain_cooldown > 0.0 else "PRONTA", HORIZONTAL_ALIGNMENT_LEFT, 80, 12, Color("#d9e8f2"))
	var repair_rect := Rect2(1174, 608, 94, 92)
	var repair_ready := gold >= 75 and repair_cooldown <= 0.0 and base_hp < 100.0 and not match_over
	draw_rect(repair_rect, Color("#47734b") if repair_ready else Color("#303d3b"))
	draw_rect(repair_rect, Color("#a9d59c"), false, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(1180, 635), "REPARAR", HORIZONTAL_ALIGNMENT_LEFT, 82, 14, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(1180, 655), "75 OURO", HORIZONTAL_ALIGNMENT_LEFT, 82, 13, GOLD)
	draw_string(ThemeDB.fallback_font, Vector2(1180, 680), "%02dS" % int(ceil(repair_cooldown)) if repair_cooldown > 0.0 else "+30 VIDA", HORIZONTAL_ALIGNMENT_LEFT, 84, 11, Color("#d9ead5"))
	if shield_time > 0.0:
		draw_string(ThemeDB.fallback_font, Vector2(480, 105), "ESCUDO DO CASTELO: %.0fS" % shield_time, HORIZONTAL_ALIGNMENT_CENTER, 320, 16, Color("#b8e6ff"))

func _draw_wave_label() -> void:
	var alpha := clampf(show_wave_text, 0.0, 1.0)
	draw_rect(Rect2(490, 105, 300, 45), Color(0.08, 0.12, 0.16, 0.82 * alpha))
	draw_string(ThemeDB.fallback_font, Vector2(510, 135), "ONDA INIMIGA  " + str(banner_wave), HORIZONTAL_ALIGNMENT_CENTER, 260, 21, Color(1.0, 0.9, 0.65, alpha))

func _draw_overlay(title: String, subtitle: String) -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.015, 0.025, 0.04, 0.72))
	draw_rect(Rect2(280, 235, 720, 230), Color("#172638"))
	draw_rect(Rect2(280, 235, 720, 230), Color("#d3b56e"), false, 3.0)
	draw_string(ThemeDB.fallback_font, Vector2(330, 315), title, HORIZONTAL_ALIGNMENT_CENTER, 620, 36, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(330, 365), subtitle, HORIZONTAL_ALIGNMENT_CENTER, 620, 19, Color("#e4d6b5"))
	draw_string(ThemeDB.fallback_font, Vector2(330, 420), "TOQUE NA TELA", HORIZONTAL_ALIGNMENT_CENTER, 620, 17, GOLD)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_handle_tap(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_tap(event.position)

func _handle_tap(pos: Vector2) -> void:
	if match_over:
		_start_match()
		return
	if paused:
		paused = false
		message = "A batalha continua!"
		queue_redraw()
		return
	if pos.y <= 82.0 and pos.x >= 1140.0:
		paused = true
		queue_redraw()
		return
	if pos.y < 600.0:
		return

	if pos.x >= 1074.0 and pos.x <= 1168.0 and pos.y >= 608.0:
		_activate_rain()
		queue_redraw()
		return
	if pos.x >= 1174.0 and pos.x <= 1270.0 and pos.y >= 608.0:
		_repair_castle()
		queue_redraw()
		return
	if pos.x >= 892.0 and pos.x <= 1065.0 and pos.y >= 608.0:
		if fury_cooldown > 0.0:
			message = "A FÚRIA ainda está recarregando!"
		elif gold < 100:
			message = "Você precisa de 100 de ouro para ativar a FÚRIA."
		else:
			gold -= 100
			fury_time = 7.0
			fury_cooldown = 24.0
			message = "FÚRIA ATIVADA! Suas tropas atacam mais rápido!"
		queue_redraw()
		return

	if pos.x >= 18.0 and pos.x < 18.0 + 5.0 * 174.0:
		var index := int((pos.x - 18.0) / 174.0)
		var kinds := ["miner", "soldier", "archer", "guardian", "giant"]
		_train_unit(kinds[clampi(index, 0, 4)])
		queue_redraw()

func _activate_rain() -> void:
	if rain_cooldown > 0.0:
		message = "A chuva de flechas ainda está recarregando!"
		return
	if gold < 80:
		message = "Você precisa de 80 de ouro para a chuva de flechas."
		return
	gold -= 80
	rain_cooldown = 22.0
	var hit_count := 0
	for unit in units:
		if int(unit["team"]) == 1:
			unit["hp"] = maxf(0.0, float(unit["hp"]) - 38.0)
			hit_count += 1
	if hit_count == 0:
		message = "CHUVA DE FLECHAS! O campo está livre, mas o inimigo sentiu a pressão."
	else:
		message = "CHUVA DE FLECHAS! Atingiu %d tropas inimigas!" % hit_count
	shake = 4.0

func _repair_castle() -> void:
	if repair_cooldown > 0.0:
		message = "A oficina do castelo ainda está ocupada!"
		return
	if gold < 75:
		message = "Você precisa de 75 de ouro para reparar o castelo."
		return
	if base_hp >= 100.0:
		message = "Seu castelo já está com a vida completa."
		return
	gold -= 75
	base_hp = minf(100.0, base_hp + 30.0)
	repair_cooldown = 28.0
	shield_time = 8.0
	message = "CASTELO REPARADO! +30 de vida e escudo por 8 segundos."

func _train_unit(kind: String) -> void:
	var cost := int(UNIT_DATA[kind]["cost"])
	if gold < cost:
		message = "OURO INSUFICIENTE! Envie mineradores para coletar mais."
		return
	var friendly_count := 0
	var miner_count := 0
	for unit in units:
		if int(unit["team"]) == 0:
			friendly_count += 1
			if String(unit["kind"]) == "miner":
				miner_count += 1
	if friendly_count >= 19:
		message = "Seu exército já está no limite de 19 tropas."
		return
	if kind == "miner" and miner_count >= 4:
		message = "Você já tem 4 mineradores."
		return
	gold -= cost
	var spawn_x := 190.0 + randf_range(-7.0, 7.0) if kind == "miner" else 250.0 + randf_range(-9.0, 9.0)
	units.append(_make_unit(kind, spawn_x, 0))
	message = String(kind).to_upper() + " TREINADO! Prepare a próxima onda."
