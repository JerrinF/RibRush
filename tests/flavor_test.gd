extends SceneTree

const Game = preload("res://rib_rush.gd")
const Rules = preload("res://flavor_rules.gd")
const Kind = Rules.Kind
const TICK := 1.0 / 60.0
const WAVES_SEEDS := 48
var failures := 0
var wave_count := 0
var tightest_margin := INF


func _initialize() -> void:
	call_deferred("run")


func expect(condition: bool, message: String) -> bool:
	if not condition:
		failures += 1
		push_error(message)
	return condition


func run() -> void:
	var path := "res://.flavor-test-%d.cfg" % OS.get_process_id()
	var legacy := ConfigFile.new()
	legacy.set_value("scores", "high_score", 123)
	if not expect(legacy.save(path) == OK, "Write isolated save fixture"):
		quit(1)
		return
	var game := make_game(path)
	expect(game.high_score == 123 and not game.sounds.muted, "Load legacy high score")
	test_scoring(game)
	test_motion(game)
	await test_runtime(game)
	test_waves(game)
	game.free()
	var reloaded := make_game(path)
	expect(reloaded.high_score == 560 and reloaded.sounds.muted, "Reload score and mute preference together")
	reloaded.free()
	expect(DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK, "Remove test save")
	print("Flavor Update tests: %d failures; %d waves; %.3fs minimum safe-route margin." % [failures, wave_count, tightest_margin])
	quit(int(failures > 0))


func make_game(path: String) -> Game:
	var game := load("res://rib_rush.tscn").instantiate() as Game
	game.save_path = path
	root.add_child(game)
	game.set_physics_process(false)
	return game


func test_scoring(game: Game) -> void:
	game.start_button.pressed.emit()
	expect(game.lives == 3 and game.combo == 0 and game.survival_time() == "00:00", "Start state")
	game.catch_food(Kind.SAUCE, 360)
	expect(game.lives == 3 and game.score == 50 and game.splash > 0, "Full-life sauce and splash")
	for index in range(4):
		game.catch_food(Kind.RIB, 360)
	expect(game.score == 90 and game.combo == 4 and not game.record_celebrated, "Base points and legacy record")
	game.catch_food(Kind.GOLD, 360)
	expect(game.score == 290 and game.combo == 5 and game.combo_message == "GRILLIN'!", "Gold earns new combo tier")
	expect(game.celebration > 0 and game.sounds.stream == game.sounds.clips["gold"], "Record effect and gold audio priority")
	game.catch_food(Kind.CARROT, 360)
	expect(game.lives == 2 and game.combo == 0 and game.hit_flash > 0, "Vegetable costs sauce, shakes and resets")
	game.catch_food(Kind.SAUCE, 360)
	expect(game.lives == 3 and game.score == 290, "Restore sauce without bonus")
	for mark in [10, 20, 30]:
		game.combo = mark - 1
		game.catch_food(Kind.RIB, 360)
		expect(game.combo_message == Rules.MILESTONES[mark] and game.combo_notice > 0, "Combo milestone %d" % mark)
	expect(game.score == 410 and game.best_combo == 30 and Rules.multiplier(80) == 5, "3×, 4× and 5× scoring")
	for kind in [Kind.SAUCE, Kind.RIB, Kind.GOLD]:
		game.combo = 8
		game.spawn_in = 10
		game.add_food(kind, 0, 500, game.elapsed - 0.08)
		game._physics_process(TICK)
		expect(game.combo == (8 if kind == Kind.SAUCE else 0), "Miss behavior for kind %d" % kind)
		game.food.clear()
	for index in range(3):
		game.catch_food(Kind.PEPPER, 360)
	expect(game.lives == 0 and game.menu_button.visible and game.best_combo == 30, "Game over and stats")
	game.start_button.pressed.emit()
	expect(game.lives == 3 and game.score == 0 and game.best_combo == 0 and game.high_score == 410, "Restart")
	game.menu_button.pressed.emit()
	expect(game.screen == Game.Screen.MENU, "Return to menu")
	game.start_game()
	for index in range(10):
		game.catch_food(Kind.RIB, 360)
	for index in range(12):
		game.catch_food(Kind.RIB, 360)
	expect(game.high_score == 560, "Record from a later round")


func test_motion(game: Game) -> void:
	game.start_game()
	var unlocks := [0, 15, 30, 60, 90, 120]
	for index in range(unlocks.size()):
		var time: float = unlocks[index]
		game.elapsed = time
		game.update_difficulty(TICK)
		expect(game.vegetable_pool.size() == index + 1 and game.level_notice > 0.0, "Unlock notice at %s" % time)
		if index > 0:
			expect(Rules.unlocked_vegetables(time - 0.01).size() == index, "No early unlock at %s" % time)
		var kind: int = game.vegetable_pool.back()
		game.add_food(kind, 2, 500, time + 3)
		var item := game.food.pop_back() as Rules.Food
		expect(is_equal_approx(item.speed, 500 * Rules.VEGETABLES[kind][3]), "Speed configured for %d" % kind)
		var origin_time := item.impact - (Rules.GRILL_Y - Rules.DROP_Y) / item.speed
		var later := origin_time + 0.12
		var a := item.sample(origin_time)
		var b := item.sample(later)
		expect(is_equal_approx(a.x, b.x) == (index in [0, 1, 3]), "Horizontal motion for %d" % kind)
		var left_steps := 0
		var right_steps := 0
		for step in range(1, 40):
			var previous := item.sample(lerpf(origin_time, item.impact, (step - 1) / 40.0))
			var current := item.sample(lerpf(origin_time, item.impact, step / 40.0))
			left_steps += int(current.x < previous.x - 0.001)
			right_steps += int(current.x > previous.x + 0.001)
		if kind == Kind.ONION or kind == Kind.PEPPER:
			expect(left_steps > 2 and right_steps > 2, "Direction reversals for %d" % kind)
		if kind == Kind.CORN:
			expect(left_steps == 0 or right_steps == 0, "Corn advances diagonally toward its lane")
		item.position = item.sample(item.impact)
		var edge := item.x + Rules.GRATE_HALF_WIDTH + item.radius
		expect(item.contact(edge - 0.01, item.position.y) and not item.contact(edge + 0.01, item.position.y), "Hitbox edge for %d" % kind)
		item.position.y = Rules.GRILL_Y + Rules.GRATE_TOP - item.radius * 0.95
		expect(not item.contact(edge - item.radius * 0.1, item.position.y), "Rounded collision corner for %d" % kind)
		item.position.y = Rules.GRILL_Y + Rules.GRATE_BOTTOM + item.radius + 1
		expect(item.contact(item.x, Rules.GRILL_Y + Rules.GRATE_TOP - item.radius - 1), "Swept vertical contact")


func test_runtime(game: Game) -> void:
	game.start_game()
	var mouse := InputEventMouseMotion.new()
	mouse.position = Vector2(620, 600)
	game._input(mouse)
	game._physics_process(0.1)
	expect(game.grill_x > 360, "Mouse control")
	var drag := InputEventScreenDrag.new()
	drag.position = Vector2(120, 600)
	game._input(drag)
	game._physics_process(0.2)
	expect(game.grill_x < 360, "Touch control")
	var right := InputEventKey.new()
	right.keycode = KEY_RIGHT
	right.pressed = true
	Input.parse_input_event(right)
	Input.flush_buffered_events()
	var previous := game.grill_x
	game._physics_process(TICK)
	var release := InputEventKey.new()
	release.keycode = KEY_RIGHT
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()
	expect(game.grill_x > previous, "Keyboard control")
	for cue in game.sounds.CUES:
		game.sounds.stop()
		game.sounds.play_cue(cue, 1)
		expect(game.sounds.playing and game.sounds.stream.get_length() > 0.05, "Audio cue %s" % cue)
	game.sound_button.pressed.emit()
	expect(game.sounds.muted and not game.sounds.playing, "Mute stops active audio")
	game.sounds.play_cue("gold", 7)
	expect(not game.sounds.playing, "Mute blocks audio")
	game.catch_food(Kind.SAUCE, 360)
	game.catch_food(Kind.ONION, 360)
	game.combo = 4
	game.catch_food(Kind.GOLD, 360)
	game.add_food(Kind.GOLD, 2, 500, game.elapsed + 0.5)
	game.add_food(Kind.PEPPER, 2, 500, game.elapsed + 0.3)
	game.update_effects(0.1)
	game.queue_redraw()
	await process_frame
	await process_frame
	expect(game.splash > 0 and game.hit_flash > 0 and game.combo_notice > 0 and not game.popups.is_empty(), "Effects active during a drawn frame")
	game.update_effects(3.0)
	expect(game.splash == 0 and game.hit_flash == 0 and game.popups.is_empty() and game.combo_notice == 0, "Effects expire")


func test_waves(game: Game) -> void:
	var kinds_seen := {}
	for seed_value in range(WAVES_SEEDS):
		game.start_game()
		game.rng.seed = seed_value
		var earliest_move := 0.0
		var previous_x := 360.0
		while game.elapsed < 300:
			game.update_difficulty(TICK)
			game.food.clear()
			game.spawn_wave()
			wave_count += 1
			var safe_x: float = Rules.LANES[game.safe_lane]
			var arrival := INF
			var departure := 0.0
			var ribs := 0
			var lanes := {}
			for item in game.food:
				kinds_seen[item.kind] = true
				var start := item.arrival_time()
				var finish := item.departure_time()
				arrival = minf(arrival, start)
				departure = maxf(departure, finish)
				if not expect(not lanes.has(item.lane), "Wave reuses occupied lane"):
					return
				lanes[item.lane] = true
				if Rules.is_rib(item.kind):
					ribs += 1
					if not expect(item.x == safe_x, "Rib is catchable from the safe lane"):
						return
				if Rules.VEGETABLES.has(item.kind):
					for step in range(9):
						item.position = item.sample(lerpf(start, finish, step / 8.0))
						if not expect(not item.contact(safe_x, item.position.y), "Vegetable overlaps safe lane"):
							return
			var margin := arrival - earliest_move - absf(previous_x - safe_x) / Game.KEYBOARD_SPEED - TICK * 2
			if not expect(margin > 0.025 and ribs <= 1, "Wave leaves enough travel and catch time"):
				return
			tightest_margin = minf(tightest_margin, margin)
			earliest_move = departure
			previous_x = safe_x
			game.elapsed += game.difficulty_value(3) * game.rng.randf_range(0.96, 1.04)
	expect(kinds_seen.size() == 9 and game.difficulty_step == Game.DIFFICULTY.size() - 1, "All kinds spawn and difficulty caps")
