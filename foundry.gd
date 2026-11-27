extends Node2D
## A pocket-sized coin-building dungeon. All art is drawn in-engine.

const INK := Color("#111819")
const PANEL := Color("#202b2b")
const EDGE := Color("#425150")
const CREAM := Color("#f9edd5")
const MUTED := Color("#b7c6bd")
const GOLD := Color("#f0bc69")
const TEAL := Color("#90e0c6")
const RED := Color("#ffa194")
const MAX_HP := 14
const COINS := [
	["Rivet", "Lead H: 5 hit | H in #2: 3 hit", "T: 1 hit", Color("#d79768")],
	["Ember", "H: 4 hit", "T: 2 hit", Color("#f0bc69")],
	["Scale", "H: 1 hit + 3 guard", "T: 4 guard", Color("#8cd0c5")],
	["Prism", "H: 2 hit + 4 guard", "T: 2 hit + 1 guard", Color("#b5d0fc")],
	["Crucible", "H: 7 hit", "T: 1 hit + 1 guard", Color("#eb9d91")],
	["Anvil", "H: 4 hit + 2 guard", "T: 2 hit + 2 guard", Color("#d1bdff")],
]
const FOES := [
	["SLAG MITE", 8, [3, 4, 5]],
	["CINDER KNIGHT", 11, [4, 6, 5]],
	["THE HOLLOW BELL", 15, [5, 7, 6]],
]

var rng := RandomNumberGenerator.new()
var run_seed: int
var room: int
var turn: int
var hp: int
var foe_hp: int
var anneal: bool
var phase: String
var tray: Array[int] = []
var picks: Array[int] = []
var faces: Array[bool] = []
var ledger: String
var result_text: String
var coin_buttons: Array[Button] = []
var flip_button: Button
var apply_button: Button
var draft: Array[Button] = []
var retry_button: Button
var new_button: Button

func _ready():
	for i in 5:
		var row := 1 if i >= 3 else 0
		var col := i % 3
		var b := make_button(Vector2(48 + col * 318, 312 + row * 84), Vector2(306, 74), "")
		b.pressed.connect(coin_pressed.bind(i))
		coin_buttons.append(b)
	flip_button = make_button(Vector2(48, 589), Vector2(172, 46), "Flip both [Space]")
	flip_button.pressed.connect(flip)
	apply_button = make_button(Vector2(232, 589), Vector2(176, 46), "Resolve [Enter]")
	apply_button.pressed.connect(resolve)
	for i in 2:
		var b := make_button(Vector2(60 + i * 462, 348), Vector2(448, 104), "")
		b.pressed.connect(take_coin.bind(i))
		draft.append(b)
	retry_button = make_button(Vector2(665, 589), Vector2(148, 46), "Retry seed [R]")
	retry_button.pressed.connect(retry)
	new_button = make_button(Vector2(825, 589), Vector2(163, 46), "New seed [N]")
	new_button.pressed.connect(new_seed)
	var chosen := int(randi() % 1000000)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed=") and arg.trim_prefix("--seed=").is_valid_int():
			chosen = int(arg.trim_prefix("--seed="))
	reset_run(chosen)

func make_button(at: Vector2, dimensions: Vector2, label: String) -> Button:
	var b := Button.new()
	b.position = at
	b.size = dimensions
	b.text = label
	b.add_theme_font_size_override("font_size", 17)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = PANEL if state == "normal" else PANEL.lightened(0.11)
		if state == "disabled": s.bg_color = INK.lightened(0.03)
		s.border_color = GOLD if state in ["hover", "pressed"] else EDGE
		s.set_border_width_all(1)
		s.set_corner_radius_all(9)
		b.add_theme_stylebox_override(state, s)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = TEAL
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(9)
	b.add_theme_stylebox_override("focus", focus)
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_disabled_color", MUTED.darkened(0.30))
	add_child(b)
	return b

func reset_run(chosen: int):
	run_seed = chosen
	rng.seed = chosen
	room = 0
	hp = MAX_HP
	tray.assign([0, 1, 2])
	ledger = "Two coins per exchange. Pick Rivet first to strengthen its heads."
	begin_room()

func retry():
	reset_run(run_seed)

func new_seed():
	var chosen := int(randi() % 1000000)
	reset_run(chosen if chosen != run_seed else (chosen + 1) % 1000000)

func begin_room():
	foe_hp = FOES[room][1]
	turn = 0
	anneal = true
	picks.clear()
	faces.clear()
	phase = "pick"
	result_text = ""
	refresh()

func incoming() -> int:
	var pattern: Array = FOES[room][2]
	return int(pattern[turn % pattern.size()]) + int(float(turn) / 3.0)

func effect(coin: int, heads: bool, lead: bool) -> Vector2i:
	match coin:
		0: return Vector2i((5 if lead else 3) if heads else 1, 0)
		1: return Vector2i(4 if heads else 2, 0)
		2: return Vector2i(1, 3) if heads else Vector2i(0, 4)
		3: return Vector2i(2, 4 if heads else 1)
		4: return Vector2i(7, 0) if heads else Vector2i(1, 1)
	return Vector2i(4 if heads else 2, 2)

func coin_pressed(index: int):
	if index >= tray.size(): return
	if phase == "pick":
		if index in picks:
			picks.erase(index)
		elif picks.size() < 2:
			picks.append(index)
		else:
			ledger = "Both slots are full. Remove a selected coin before swapping."
	elif phase == "reveal" and anneal:
		var slot := picks.find(index)
		if slot < 0: return
		faces[slot] = rng.randi_range(0, 1) == 1
		anneal = false
		ledger = "Annealed %s. One reflip per room, even if the face stays the same." % COINS[tray[index]][0]
	refresh()

func flip():
	if phase != "pick" or picks.size() != 2: return
	faces.assign([rng.randi_range(0, 1) == 1, rng.randi_range(0, 1) == 1])
	phase = "reveal"
	refresh()

func outcomes() -> Vector2i:
	var total := Vector2i.ZERO
	for i in faces.size():
		total += effect(tray[picks[i]], faces[i], i == 0)
	return total

func resolve():
	if phase != "reveal": return
	var total := outcomes()
	foe_hp = maxi(0, foe_hp - total.x)
	if foe_hp == 0:
		ledger = "%d hit broke the %s. Its return strike was canceled." % [total.x, FOES[room][0].to_lower()]
		picks.clear()
		faces.clear()
		phase = "win" if room == FOES.size() - 1 else "draft"
	else:
		var counter := incoming()
		var harm := maxi(0, counter - total.y)
		hp = maxi(0, hp - harm)
		ledger = "%d hit dealt. %d guard against %d incoming. You took %d." % [total.x, total.y, counter, harm]
		turn += 1
		picks.clear()
		faces.clear()
		phase = "loss" if hp == 0 else "pick"
	refresh()

func draft_coin(index: int) -> int:
	return (3 + index) if room == 0 else (5 if index == 0 else (4 if 4 not in tray else 3))

func take_coin(index: int):
	if phase != "draft": return
	var add_id := draft_coin(index)
	tray.append(add_id)
	hp = mini(MAX_HP, hp + 4)
	room += 1
	ledger = "%s joined your kit. Repaired up to 4 integrity." % COINS[add_id][0]
	begin_room()

func refresh():
	for i in coin_buttons.size():
		var b := coin_buttons[i]
		b.visible = phase in ["pick", "reveal"] and i < tray.size()
		if not b.visible: continue
		var data: Array = COINS[tray[i]]
		var slot := picks.find(i)
		var mark := "  [slot %d]" % (slot + 1) if slot >= 0 else ""
		if phase == "reveal" and slot >= 0: mark += "  •  HEADS" if faces[slot] else "  •  TAILS"
		b.text = "%d  %s%s\n%s\n%s" % [i + 1, data[0], mark, data[1], data[2]]
		b.disabled = phase == "reveal" and (not anneal or slot < 0)
		b.add_theme_color_override("font_color", data[3])
		b.add_theme_color_override("font_disabled_color", data[3].darkened(0.18))
	flip_button.disabled = phase != "pick" or picks.size() != 2
	apply_button.disabled = phase != "reveal"
	for i in draft.size():
		var b := draft[i]
		b.visible = phase == "draft"
		if b.visible:
			var id := draft_coin(i)
			var data: Array = COINS[id]
			b.text = "%d  Add %s\n%s\n%s" % [i + 1, data[0], data[1], data[2]]
			b.add_theme_color_override("font_color", data[3])
	if phase == "reveal":
		var total := outcomes()
		result_text = "%d HIT     %d GUARD     %s" % [total.x, total.y, ("Foe breaks before counter" if total.x >= foe_hp else "You take %d" % maxi(0, incoming() - total.y))]
	queue_redraw()

func _input(event: InputEvent):
	if not (event is InputEventKey) or not event.pressed or event.echo: return
	var key: int = event.keycode
	if key >= KEY_1 and key <= KEY_5:
		if phase == "draft" and key <= KEY_2: take_coin(key - KEY_1)
		else: coin_pressed(key - KEY_1)
	elif key == KEY_SPACE: flip()
	elif key == KEY_ENTER: resolve()
	elif key == KEY_R: retry()
	elif key == KEY_N: new_seed()
	else: return
	get_viewport().set_input_as_handled()

func _draw():
	draw_rect(Rect2(0, 0, 1040, 680), INK)
	for i in range(16, 1040, 16):
		draw_line(Vector2(i, 108), Vector2(i, 571), Color("#1a2324"))
	draw_rect(Rect2(24, 24, 992, 632), EDGE, false, 1.0)
	engrave(Vector2(48, 57), "BELL FOUNDRY", 36, CREAM)
	engrave(Vector2(49, 83), "THREE ROOMS  /  TWO COINS  /  ONE LAST BELL", 14, GOLD)
	engrave(Vector2(867, 55), "SEED %s" % run_seed, 15, MUTED)
	draw_rect(Rect2(48, 104, 940, 130), PANEL)
	draw_rect(Rect2(48, 104, 940, 130), EDGE, false)
	engrave(Vector2(68, 134), "0%d  /  03" % (room + 1), 16, GOLD)
	engrave(Vector2(68, 170), FOES[room][0], 30, CREAM)
	engrave(Vector2(68, 208), "Enemy %d / %d" % [foe_hp, FOES[room][1]], 17, CREAM)
	draw_bar(Vector2(216, 194), 154, float(foe_hp) / float(FOES[room][1]), RED)
	engrave(Vector2(628, 139), "NEXT STRIKE   %d" % incoming() if phase in ["pick", "reveal"] else "STRIKE CANCELED" if foe_hp == 0 else "RUN ENDED", 23, RED)
	engrave(Vector2(628, 171), "Your integrity  %d / %d" % [hp, MAX_HP], 18, TEAL)
	draw_bar(Vector2(628, 192), 242, float(hp) / MAX_HP, TEAL)
	draw_glyph(Vector2(936, 168))
	if phase in ["pick", "reveal"]:
		var title := "CHOOSE TWO COINS (%d / 2)" % picks.size() if phase == "pick" else result_text
		engrave(Vector2(48, 267), title, 22, TEAL if phase == "reveal" else CREAM)
		var hint := "First pick leads. Click selected coins to remove. Guard does not carry over."
		if phase == "reveal": hint = "Select either tossed coin to reflip it once this room, or Resolve." if anneal else "Anneal used this room. Resolve to apply both faces."
		engrave(Vector2(48, 291), hint, 16, MUTED)
	else:
		var title: String = {"draft":"SALVAGE TABLE", "win":"THE BELL IS STILL", "loss":"THE FOUNDRY HOLDS"}[phase]
		engrave(Vector2(60, 301), title, 33, GOLD if phase != "loss" else RED)
		var detail: String = {"draft":"Add one coin and repair up to 4 integrity before entering the next room.", "win":"All three guardians are down. Retry the seed or try a fresh run.", "loss":"Your integrity reached zero. Retry the seed or try a fresh run."}[phase]
		engrave(Vector2(60, 332), detail, 19, CREAM)
	draw_line(Vector2(48, 516), Vector2(988, 516), EDGE)
	engrave(Vector2(48, 547), ledger, 16, MUTED)
	engrave(Vector2(48, 571), "Anneal: %s   /   Enemy strikes intensify every three exchanges." % ("ready" if anneal else "used"), 14, GOLD)

func draw_bar(at: Vector2, width: float, fill: float, tint: Color):
	draw_rect(Rect2(at, Vector2(width, 12)), INK)
	draw_rect(Rect2(at, Vector2(width * fill, 12)), tint)

func draw_glyph(at: Vector2):
	draw_circle(at, 30, INK)
	draw_arc(at, 31, 0.0, TAU, 48, GOLD, 2.0, true)
	draw_arc(at, 24, 0.0, TAU, 48, EDGE, 1.0, true)
	if room == 2:
		draw_polyline(PackedVector2Array([at+Vector2(-16, 10), at+Vector2(-10,-9), at+Vector2(0,-16), at+Vector2(10,-9), at+Vector2(16,10), at+Vector2(-16,10)]), GOLD, 2.0, true)
		draw_circle(at+Vector2(0,15), 3, GOLD)
	else:
		for i in 4 + room:
			var ray := Vector2.from_angle(TAU * i / (4 + room))
			draw_line(at + ray * 7, at + ray * 18, GOLD, 3.0, true)
		draw_circle(at, 5, GOLD)

func engrave(at: Vector2, value: String, size: int, tint: Color):
	draw_string(ThemeDB.fallback_font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, tint)
