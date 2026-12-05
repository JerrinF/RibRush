extends Node2D

const HISTORY_SIZE := 5
const KEYS := [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D]
const KEY_NAMES := ["LEFT", "RIGHT", "A", "D"]
const KEYCAPS := ["←", "→", "A", "D"]
const TEXT := Color("#f3f5ff")
const MUTED := Color("#c0cad8")
const GOOD := Color("#a3f79b")
const BAD := Color("#ff7777")
const EPSILON := 0.01

var game: Node2D
var focused := false
var history: Array[String] = []
var touches := {}
var mouse_down := false
var last_key := "–"
var pointer_method := "Idle"
var active_method := "Idle"
var ignored_after_reset: Array[int] = []
var logical_only_keys: Array[int] = []
var requested := 0
var actual := 0
var velocity := 0.0
var edge := false
var motion_mismatch := false
var raw_mismatch := false


func _ready() -> void:
	z_index = 100
	focused = get_window().has_focus()
	get_window().focus_entered.connect(focus_changed.bind(true))
	get_window().focus_exited.connect(focus_changed.bind(false))
	hide()
	set_process(false)


func observe(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_F3 and event.pressed and not event.echo:
		visible = not visible
		set_process(visible)
		if visible:
			record("Overlay on")
		return
	if not focused:
		return
	if event is InputEventKey and not event.echo:
		var key: int = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		var index := KEYS.find(key)
		if index >= 0:
			ignored_after_reset.erase(key)
			if event.physical_keycode == KEY_NONE and event.pressed:
				if not logical_only_keys.has(key):
					logical_only_keys.append(key)
			elif not event.pressed:
				logical_only_keys.erase(key)
			if event.pressed:
				last_key = KEY_NAMES[index]
				pointer_method = "Idle"
			record("%s %s" % [KEY_NAMES[index], "down" if event.pressed else "up"])
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT:
		mouse_down = event.pressed
		record("Mouse left " + ("down" if mouse_down else "up"))
	elif event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			touches[event.index] = true
			record("Touch %d down" % event.index)
		else:
			touches.erase(event.index)
			record("Touch %d up" % event.index)


func pointer_accepted(event: InputEvent) -> void:
	if not focused:
		return
	pointer_method = "Touch" if event is InputEventScreenTouch or event is InputEventScreenDrag else "Mouse"
	set_method(pointer_method)


func focus_changed(has_focus: bool) -> void:
	focused = has_focus
	mouse_down = false
	touches.clear()
	logical_only_keys.clear()
	movement_reset()
	record("Focus " + ("gained" if focused else "lost"))


func movement_reset() -> void:
	pointer_method = "Idle"
	set_method("Idle")
	requested = 0
	actual = 0
	velocity = 0.0
	edge = false
	motion_mismatch = false
	raw_mismatch = false
	ignored_after_reset.clear()
	for key in KEYS:
		if raw_down(key):
			ignored_after_reset.append(key)


func sample_step(before: float, target: float, min_x: float, max_x: float, delta: float) -> void:
	var displacement: float = game.grill_x - before
	requested = direction(target - before)
	actual = direction(displacement)
	velocity = displacement / delta
	var expected := direction(clampf(target, min_x, max_x) - before)
	edge = requested != 0 and expected == 0
	motion_mismatch = focused and expected != actual
	set_method("Keyboard" if not game.held_movement_keys.is_empty() else pointer_method)
	raw_mismatch = false
	if focused:
		for key in KEYS:
			var should_be_held := raw_down(key) and not ignored_after_reset.has(key)
			if should_be_held != game.held_movement_keys.has(key):
				raw_mismatch = true


func raw_down(key: int) -> bool:
	return focused and (Input.is_physical_key_pressed(key) or (logical_only_keys.has(key) and Input.is_key_pressed(key)))


func set_method(method: String) -> void:
	if method != active_method:
		active_method = method
		record("Input → " + method)


func record(message: String) -> void:
	if not visible:
		return
	if history.size() >= HISTORY_SIZE:
		history.pop_front()
	history.append("%7.2f  %s" % [Time.get_ticks_msec() / 1000.0, message])


func _process(_delta: float) -> void:
	queue_redraw()


func direction(value: float) -> int:
	return 0 if absf(value) <= EPSILON else int(signf(value))


func direction_text(value: int) -> String:
	return ["←", "·", "→"][value + 1]


func _draw() -> void:
	var y := 231.0
	draw_rect(Rect2(28, y, 664, 155), Color("#141923d8"))
	draw_line(Vector2(455, y + 10), Vector2(455, y + 144), Color("#536175"), 1)
	var playing: bool = game.screen == game.Screen.PLAYING
	var flagged := playing and (raw_mismatch or motion_mismatch)
	var status := "RAW ≠ PROCESSED" if raw_mismatch else "MOTION MISMATCH"
	if not flagged:
		status = "EDGE STOP" if edge else "INPUT DEBUG · F3"
	write(status, 41, y + 22, 18, BAD if flagged else GOOD)
	for index in range(KEYS.size()):
		var key: int = KEYS[index]
		var raw := raw_down(key)
		var processed: bool = game.held_movement_keys.has(key)
		var x := 41.0 + index * 69
		var bounds := Rect2(x, y + 30, 63, 29)
		draw_rect(bounds, Color("#306338") if raw else Color("#444e5a"))
		if playing and focused and not ignored_after_reset.has(key) and raw != processed:
			draw_rect(bounds, BAD, false, 2)
		write(KEYCAPS[index], x + 12, y + 51, 20)
		write("●" if processed else "○", x + 44, y + 50, 15, GOOD if processed else MUTED)
	write("● processed", 323, y + 51, 16, MUTED)
	write("Mouse L %s   Touch %d" % ["down" if mouse_down else "up", touches.size()], 41, y + 79)
	write("%s   Last %s   Req %s  Actual %s" % [active_method, last_key, direction_text(requested), direction_text(actual)], 41, y + 101)
	write("X %.1f   Vx %+.0f px/s   %s" % [game.grill_x, velocity, "Enabled" if playing else "Disabled"], 41, y + 122)
	write("%s   %d FPS   %s" % ["Focused" if focused else "Unfocused", Engine.get_frames_per_second(), game.survival_time()], 41, y + 143)
	write("RECENT INPUT EVENTS", 468, y + 21, 15, MUTED)
	for index in range(history.size()):
		write(history[index], 468, y + 44 + index * 22, 16)


func write(value: String, x: float, y: float, size := 18, color := TEXT) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
