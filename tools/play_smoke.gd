extends SceneTree
var vp: SubViewport
var game
var failures := 0

func _initialize():
	call_deferred("run")

func check(ok: bool, detail: String):
	if not ok:
		failures += 1
		push_error(detail)

func key(code: Key):
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.pressed = down
		vp.push_input(ev, true)

func click(b: Button):
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = b.position + b.size * 0.5
		ev.global_position = ev.position
		ev.pressed = down
		vp.push_input(ev, true)

func find_pair(a: bool, b: bool) -> int:
	var rng := RandomNumberGenerator.new()
	for j in range(1, 64):
		rng.seed = j
		if (rng.randi_range(0,1) == 1) == a and (rng.randi_range(0,1) == 1) == b:
			return j
	return -1

func run():
	vp = SubViewport.new()
	vp.size = Vector2i(1040,680)
	root.add_child(vp)
	game = load("res://main.tscn").instantiate()
	vp.add_child(game)
	await process_frame

	var tails := find_pair(false,false)
	var heads := find_pair(true,true)
	check(tails > 0 and heads > 0, "Reproducible seeds exist")
	game.reset_run(tails)
	game.hp = 3
	click(game.coin_buttons[0])
	click(game.coin_buttons[2])
	key(KEY_2)
	check(game.picks == [0,2] and game.phase == "pick", "A third coin must not overwrite a slot")
	click(game.coin_buttons[2])
	key(KEY_2)
	key(KEY_SPACE)
	check(game.phase == "reveal" and game.faces == [false,false] and game.result_text.ends_with("You take 3"), "Risk: offense shows lethal counter on two tails")
	key(KEY_ENTER)
	check(game.phase == "loss" and game.hp == 0 and game.foe_hp == 5, "Offense loses without guard")
	key(KEY_ENTER)
	check(game.phase == "loss" and game.foe_hp == 5, "Terminal input must not resolve again")
	click(game.retry_button)
	check(game.run_seed == tails and game.hp == 14 and game.room == 0 and game.tray == [0,1,2] and game.picks.is_empty() and game.faces.is_empty() and game.anneal, "Retry restores run and RNG")
	game.hp = 3
	key(KEY_1)
	key(KEY_3)
	key(KEY_SPACE)
	check(game.faces == [false,false] and game.result_text.ends_with("You take 0"), "Defense forecasts survival with the same tosses")
	click(game.apply_button)
	check(game.phase == "pick" and game.hp == 3 and game.foe_hp == 7 and game.incoming() == 4, "Defense blocks the counter, next threat is visible")
	game.reset_run(heads)
	key(KEY_2)
	key(KEY_1)
	key(KEY_SPACE)
	check(game.outcomes().x == 7, "A non-leading Rivet deals three on heads")
	key(KEY_R)
	key(KEY_1)
	key(KEY_2)
	key(KEY_SPACE)
	check(game.outcomes().x == 9, "Leading Rivet deals five on identical heads")
	key(KEY_ENTER)
	check(game.phase == "draft" and game.foe_hp == 0 and game.hp == 14, "Enemy-only KO skips counter")
	click(game.draft[0])
	check(game.room == 1 and game.tray == [0,1,2,3] and game.picks.is_empty() and game.faces.is_empty(), "Draft adds one coin and opens next room")

	# Find a complete, ordinary run using only the documented commands.
	var win_seed := -1
	for j in range(1, 81):
		game.reset_run(j)
		for exchange in 24:
			if game.phase in ["win","loss"]: break
			if game.phase == "draft": key(KEY_1)
			key(KEY_1)
			key(KEY_2 if game.room == 0 else (KEY_4 if game.room == 1 else KEY_5))
			key(KEY_SPACE)
			if j == 1 and exchange == 0:
				var from_state: int = game.rng.state
				key(KEY_3)
				check(game.anneal and game.rng.state == from_state, "An unflipped coin cannot consume anneal")
				key(KEY_2)
				check(not game.anneal and game.rng.state != from_state, "Anneal rerolls one coin")
				from_state = game.rng.state
				key(KEY_1)
				check(game.rng.state == from_state, "Anneal cannot be used twice")
			key(KEY_ENTER)
		if game.phase == "win":
			win_seed = j
			break
	check(win_seed > 0 and game.room == 2 and game.tray == [0,1,2,3,5] and game.hp > 0, "Full three-room winning run with two drafts")
	key(KEY_N)
	check(game.run_seed != win_seed and game.phase == "pick" and game.hp == 14 and game.tray == [0,1,2], "New seed resets after victory")
	if failures == 0: print("BELL FOUNDRY PASSED: tails seed %d; heads seed %d; clear seed %d; routed mouse/keys, risk, order, anneal, two drafts, win/loss and restart" % [tails,heads,win_seed])
	quit(1 if failures else 0)
