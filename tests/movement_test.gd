extends SceneTree

const Game = preload("res://rib_rush.gd")
const Kind = Game.Kind
const TICK := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func key(code: Key, pressed: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = echo
	send(event)


func pointer(x: float, touch := false, device := 0) -> void:
	var event: InputEvent
	if touch:
		event = InputEventScreenDrag.new()
	else:
		event = InputEventMouseMotion.new()
	event.position = Vector2(x, 700)
	event.device = device
	root.push_input(event, true)


func tick(game: Game, count := 1) -> void:
	for i in range(count):
		game._physics_process(TICK)


func run() -> void:
	var game := load("res://rib_rush.tscn").instantiate() as Game
	root.add_child(game)
	game.set_physics_process(false)
	game.sounds.set_muted(true)
	game.start_game()
	game.spawn_in = 1000
	game.sound_button.grab_focus()
	key(KEY_RIGHT, true)
	tick(game, 90)
	expect(is_equal_approx(game.grill_x, 625), "Sustained hold reaches and stays at the playfield edge")
	key(KEY_RIGHT, false)
	pointer(360)
	tick(game, 20)
	key(KEY_RIGHT, true)
	tick(game, 12)
	expect(game.grill_x > 510 and game.sound_button.has_focus(), "Hold Right with focused sound button")
	key(KEY_LEFT, true)
	var x := game.grill_x
	tick(game, 3)
	expect(game.grill_x < x, "Left takes over during an overlapping reversal")
	key(KEY_RIGHT, true, true)
	x = game.grill_x
	tick(game, 3)
	expect(game.grill_x < x, "Key repeat does not change direction priority")
	key(KEY_LEFT, false)
	x = game.grill_x
	tick(game, 2)
	expect(game.grill_x > x, "Releasing Left resumes the held Right key")
	pointer(101)
	pointer(125, true)
	x = game.grill_x
	tick(game, 2)
	expect(game.grill_x > x, "Mouse and touch do not override held Right")
	key(KEY_RIGHT, false)
	x = game.grill_x
	tick(game, 4)
	expect(is_equal_approx(game.grill_x, x), "Release stops without reviving a stale pointer target")
	pointer(240)
	tick(game, 20)
	expect(is_equal_approx(game.grill_x, 240), "Fresh mouse movement takes over")
	pointer(430, true)
	tick(game, 20)
	expect(is_equal_approx(game.grill_x, 430), "Touch drag takes over")
	pointer(110, false, InputEvent.DEVICE_ID_EMULATION)
	tick(game, 3)
	expect(is_equal_approx(game.grill_x, 430), "Emulated mouse motion does not duplicate touch movement")
	for i in range(8):
		var before := game.grill_x
		key(KEY_LEFT, true)
		tick(game)
		expect(game.grill_x < before, "Rapid reversal moves left on the next tick")
		key(KEY_RIGHT, true)
		tick(game)
		expect(is_equal_approx(game.grill_x, before), "Rapid reversal moves right on the next tick")
		key(KEY_LEFT, false)
		key(KEY_RIGHT, false)

	key(KEY_A, true)
	game.catch_food(Kind.BROCCOLI, 360)
	x = game.grill_x
	tick(game, 3)
	expect(game.lives == 2 and game.grill_x < x, "A keeps moving after losing sauce")
	key(KEY_D, true)
	game.elapsed = 119.99
	x = game.grill_x
	tick(game, 3)
	expect(game.vegetable_pool.has(Kind.PEPPER) and game.grill_x > x, "D takes over during pepper introduction")
	game.elapsed = 14.99
	game.difficulty_step = 0
	x = game.grill_x
	tick(game, 3)
	expect(game.difficulty_step == 1 and game.grill_x > x, "Held D survives difficulty transition")
	key(KEY_A, false)
	key(KEY_D, false)

	key(KEY_LEFT, true)
	tick(game, 2)
	root.focus_exited.emit()
	x = game.grill_x
	key(KEY_LEFT, true, true)
	tick(game, 3)
	expect(is_equal_approx(game.grill_x, x), "Focus loss clears held input and ignores repeats")
	key(KEY_LEFT, false)
	key(KEY_RIGHT, true)
	tick(game, 2)
	expect(game.grill_x > x, "Fresh press moves after focus loss")
	key(KEY_RIGHT, false)

	for i in range(4):
		key(KEY_LEFT, true)
		tick(game, 2)
		while game.lives > 0:
			game.catch_food(Kind.BROCCOLI, 360)
		game.start_button.pressed.emit()
		game.spawn_in = 1000
		key(KEY_LEFT, true, true)
		tick(game, 3)
		expect(is_equal_approx(game.grill_x, 360), "Restart clears held key and ignores inherited repeat")
		key(KEY_LEFT, false)
		key(KEY_LEFT, true)
		tick(game, 3)
		expect(game.grill_x < 360, "Fresh press moves after restart")
		key(KEY_LEFT, false)

	await process_frame
	game.free()
	print("Movement regression tests: %d failures." % failures)
	quit(int(failures > 0))
