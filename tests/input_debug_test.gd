extends SceneTree

const Game = preload("res://rib_rush.gd")
const TICK := 1.0 / 60.0
var failures := 0


class InputProbe extends Node:
	var f3_seen := 0

	func _unhandled_key_input(event: InputEvent) -> void:
		if event.keycode == KEY_F3 and event.pressed:
			f3_seen += 1


func _initialize() -> void:
	call_deferred("run")


func expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func tick(game: Game, count := 1) -> void:
	for index in range(count):
		game._physics_process(TICK)


func run() -> void:
	var game := load("res://rib_rush.tscn").instantiate() as Game
	root.add_child(game)
	game.set_physics_process(false)
	game.sounds.set_muted(true)
	game.start_game()
	game.spawn_in = 1000
	var overlay := game.input_debug
	if overlay == null:
		expect(false, "Debug run has overlay")
		quit(1)
		return
	expect(not overlay.visible, "Hidden by default")
	root.focus_entered.emit()
	var input_probe := InputProbe.new()
	root.add_child(input_probe)
	key(KEY_RIGHT, true)
	tick(game)
	var hidden_step := game.grill_x - 360
	game.sound_button.grab_focus()
	key(KEY_F3, true)
	key(KEY_F3, false)
	var before := game.grill_x
	tick(game)
	expect(overlay.visible and input_probe.f3_seen == 1, "F3 toggles without consuming the press")
	expect(game.sound_button.has_focus() and is_equal_approx(game.grill_x - before, hidden_step), "Overlay preserves focus and held movement")
	expect(overlay.raw_down(KEY_RIGHT) and overlay.active_method == "Keyboard" and overlay.requested == 1 and overlay.actual == 1, "Raw and processed movement agree")
	expect(not overlay.raw_mismatch and not overlay.motion_mismatch and is_equal_approx(overlay.velocity, Game.KEYBOARD_SPEED), "Velocity and consistency")
	tick(game, 100)
	expect(overlay.edge and not overlay.motion_mismatch and not overlay.raw_mismatch and overlay.actual == 0, "Edge is intentional")
	key(KEY_LEFT, true)
	tick(game)
	expect(overlay.last_key == "LEFT" and overlay.actual == -1 and not overlay.edge, "Reversal is recorded")
	key(KEY_RIGHT, false)
	game.held_movement_keys.clear()
	tick(game)
	expect(overlay.raw_mismatch, "Missing processed key is diagnosed")
	overlay.sample_step(game.grill_x, game.grill_x - 30, 95, 625, TICK)
	expect(overlay.motion_mismatch, "Missing displacement is diagnosed")
	key(KEY_LEFT, false)
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	mouse.position = Vector2(140, 260)
	root.push_input(mouse, true)
	tick(game)
	expect(overlay.mouse_down and overlay.active_method == "Mouse" and overlay.actual == -1, "Click passes through the panel")
	var touch := InputEventScreenTouch.new()
	touch.position = Vector2(610, 260)
	touch.pressed = true
	root.push_input(touch, true)
	tick(game)
	expect(overlay.touches.size() == 1 and overlay.active_method == "Touch" and overlay.actual == 1, "Touch passes through the panel")
	await process_frame
	await process_frame
	root.focus_exited.emit()
	var old_history: Array[String] = overlay.history.duplicate()
	key(KEY_A, true)
	key(KEY_A, false)
	expect(not overlay.focused and overlay.touches.is_empty() and not overlay.mouse_down, "Focus loss clears raw pointer state")
	expect(overlay.history == old_history and overlay.history.back().ends_with("Focus lost"), "Unfocused input stays out of history")
	root.focus_entered.emit()
	key(KEY_F3, true)
	key(KEY_F3, false)
	key(KEY_D, true)
	before = game.grill_x
	tick(game)
	expect(not overlay.visible and is_equal_approx(game.grill_x - before, hidden_step), "Turning overlay off preserves movement")
	key(KEY_D, false)
	game.free()
	print("Input debug tests: %d failures." % failures)
	quit(int(failures > 0))
