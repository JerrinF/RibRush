extends Node2D

const Rules = preload("res://flavor_rules.gd")
const Art = preload("res://flavor_art.gd")
const Sounds = preload("res://flavor_audio.gd")
const Kind = Rules.Kind
const WIDTH := 720.0
const KEYBOARD_SPEED := 790.0
const GRILL_Y := Rules.GRILL_Y
const GRILL_HALF_WIDTH := Rules.GRATE_HALF_WIDTH
const LANES := Rules.LANES
const NOTICE_SECONDS := 2.65
const MAX_POPUPS := 6
const DIFFICULTY := Rules.DIFFICULTY
const SAVE_PATH := "user://rib_rush.cfg"
const CREAM := Color("#fff0cc")
const MUTED := Color("#f0b997")
const ORANGE := Color("#ffae49")
const RED := Color("#ff7159")
const GREEN := Color("#a5e368")
const INK := Color("#261519")
const PANEL := Color("#45262a")

enum Screen { MENU, PLAYING, GAME_OVER }

class ScorePopup:
	var text: String
	var position: Vector2
	var color: Color
	var age := 0.0

var screen := Screen.MENU
var score := 0
var lives := Rules.MAX_LIVES
var high_score := 0
var combo := 0
var best_combo := 0
var elapsed := 0.0
var spawn_in := 0.0
var difficulty_step := 0
var level_notice := 0.0
var combo_notice := 0.0
var combo_message := ""
var unlock_notice := ""
var vegetable_pool: Array[int] = []
var safe_lane := 2
var last_impact := -10.0
var next_sauce := Rules.SAUCE_FIRST_TIME
var next_gold := 0.0
var grill_x := WIDTH / 2.0
var target_x := WIDTH / 2.0
var held_movement_keys: Array[Key] = []
var popups: Array[ScorePopup] = []
var hit_flash := 0.0
var splash := 0.0
var splash_x := 0.0
var celebration := 0.0
var record_celebrated := false
var food: Array[Rules.Food] = []
var rng := RandomNumberGenerator.new()
var save := ConfigFile.new()
var save_path := SAVE_PATH
var sounds: AudioStreamPlayer
var start_button: Button
var menu_button: Button
var sound_button: Button
var input_debug: Node2D
var hud_style := rounded_box(PANEL, 24)
var card_style := rounded_box(PANEL, 34)
var grill_body_style := rounded_box(RED, 25)
var grill_accent_style := rounded_box(Color("#f39061"), 5)
var grill_grate_style := rounded_box(Color("#463737"), 12)


func _ready() -> void:
	rng.randomize()
	get_window().focus_exited.connect(reset_movement_input)
	var backdrop := Node2D.new()
	backdrop.z_index = -1
	backdrop.draw.connect(draw_background.bind(backdrop))
	add_child(backdrop)
	if save.load(save_path) == OK:
		high_score = maxi(0, int(save.get_value("scores", "high_score", 0)))
	sounds = Sounds.new()
	add_child(sounds)
	sounds.set_muted(bool(save.get_value("settings", "muted", false)))
	start_button = make_button(Rect2(132, 801, 456, 94), ORANGE)
	start_button.pressed.connect(start_game)
	menu_button = make_button(Rect2(222, 917, 276, 64), Color("#e8bd9e"))
	menu_button.text = "Main menu"
	menu_button.pressed.connect(return_to_menu)
	sound_button = make_button(Rect2(514, 147, 148, 54), Color("#e8bd9e"))
	sound_button.add_theme_font_size_override("font_size", 22)
	sound_button.pressed.connect(toggle_sound)
	refresh_sound_button()
	show_menu()
	if OS.is_debug_build() and ResourceLoader.exists("res://input_debug.gd"):
		input_debug = load("res://input_debug.gd").new()
		input_debug.game = self
		add_child(input_debug)


func make_button(bounds: Rect2, fill: Color) -> Button:
	var button := Button.new()
	button.position = bounds.position
	button.size = bounds.size
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 31)
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(color_name, INK)
	button.add_theme_stylebox_override("normal", rounded_box(fill, 21))
	button.add_theme_stylebox_override("hover", rounded_box(fill.lightened(0.22), 21))
	button.add_theme_stylebox_override("pressed", rounded_box(fill.darkened(0.16), 21))
	var outline := rounded_box(Color.TRANSPARENT, 21)
	outline.border_color = CREAM
	outline.set_border_width_all(3)
	button.add_theme_stylebox_override("focus", outline)
	add_child(button)
	return button


func show_menu() -> void:
	screen = Screen.MENU
	start_button.text = "Start game"
	start_button.show()
	menu_button.hide()
	sound_button.position.y = 56
	start_button.grab_focus()
	queue_redraw()


func return_to_menu() -> void:
	sounds.play_cue("button", 2)
	show_menu()


func toggle_sound() -> void:
	sounds.set_muted(not sounds.muted)
	refresh_sound_button()
	save.set_value("settings", "muted", sounds.muted)
	save_settings()
	sounds.play_cue("button", 2)


func refresh_sound_button() -> void:
	sound_button.text = "Sound off" if sounds.muted else "Sound on"


func save_settings() -> void:
	var error := save.save(save_path)
	if error != OK:
		push_warning("Could not save RibRush data: %s" % error_string(error))


func start_game() -> void:
	sounds.play_cue("button", 2)
	score = 0
	lives = Rules.MAX_LIVES
	combo = 0
	best_combo = 0
	elapsed = 0.0
	spawn_in = 0.45
	difficulty_step = 0
	level_notice = NOTICE_SECONDS
	combo_notice = 0.0
	vegetable_pool = Rules.unlocked_vegetables(0.0)
	unlock_notice = vegetable_description(Kind.BROCCOLI)
	safe_lane = 2
	last_impact = -10.0
	next_sauce = Rules.SAUCE_FIRST_TIME
	next_gold = 0.0
	grill_x = WIDTH / 2.0
	reset_movement_input()
	popups.clear()
	hit_flash = 0.0
	splash = 0.0
	celebration = 0.0
	record_celebrated = false
	food.clear()
	screen = Screen.PLAYING
	start_button.hide()
	menu_button.hide()
	sound_button.position.y = 147
	queue_redraw()


func finish_game() -> void:
	screen = Screen.GAME_OVER
	reset_movement_input()
	sounds.play_cue("over", 10)
	start_button.text = "Play again"
	start_button.show()
	menu_button.show()
	sound_button.position.y = 56
	start_button.grab_focus()
	queue_redraw()


func _input(event: InputEvent) -> void:
	if input_debug != null:
		input_debug.observe(event)
	if screen != Screen.PLAYING:
		return
	if event is InputEventKey:
		var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		if key in [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D]:
			get_viewport().set_input_as_handled()
			if not event.pressed:
				held_movement_keys.erase(key)
			elif not event.echo and not held_movement_keys.has(key):
				held_movement_keys.append(key)
				target_x = grill_x
		return
	if not held_movement_keys.is_empty():
		return
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		# Direct touch moves the grill. Its emulated mouse event still reaches buttons.
		return
	if (event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag):
		if sound_button.get_global_rect().has_point(event.position):
			return
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		target_x = event.position.x
	elif event is InputEventScreenTouch and event.pressed:
		target_x = event.position.x
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		target_x = event.position.x
	else:
		return
	if input_debug != null:
		input_debug.pointer_accepted(event)


func reset_movement_input() -> void:
	held_movement_keys.clear()
	target_x = grill_x
	if input_debug != null:
		input_debug.movement_reset()


func _physics_process(delta: float) -> void:
	if screen != Screen.PLAYING:
		return
	var min_x := GRILL_HALF_WIDTH + 16.0
	var max_x := WIDTH - min_x
	var previous_x := grill_x
	var requested_x := target_x
	if held_movement_keys.is_empty():
		grill_x = move_toward(grill_x, clampf(target_x, min_x, max_x), 1550.0 * delta)
	else:
		var key: Key = held_movement_keys.back()
		var direction := -1.0 if key == KEY_LEFT or key == KEY_A else 1.0
		requested_x = grill_x + direction * KEYBOARD_SPEED * delta
		grill_x = clampf(requested_x, min_x, max_x)
		target_x = grill_x
	if input_debug != null and input_debug.visible:
		input_debug.sample_step(previous_x, requested_x, min_x, max_x, delta)
	elapsed += delta
	update_difficulty(delta)
	update_effects(delta)
	spawn_in -= delta
	if spawn_in <= 0.0:
		spawn_wave()
		spawn_in += difficulty_value(3) * rng.randf_range(0.96, 1.04)
	for index in range(food.size() - 1, -1, -1):
		var item := food[index]
		var previous_y := item.position.y
		item.position = item.sample(elapsed)
		if item.contact(grill_x, previous_y):
			food.remove_at(index)
			catch_food(item.kind, item.position.x)
			if screen == Screen.GAME_OVER:
				break
		elif previous_y <= GRILL_Y + Rules.GRATE_BOTTOM + item.radius and elapsed > item.departure_time():
			if Rules.is_rib(item.kind):
				combo = 0
		elif item.position.y > 1280.0 + item.radius:
			food.remove_at(index)
	queue_redraw()


func update_difficulty(delta: float) -> void:
	level_notice = maxf(0.0, level_notice - delta)
	var latest_pool := Rules.unlocked_vegetables(elapsed)
	var new_vegetable := latest_pool.size() > vegetable_pool.size()
	if new_vegetable:
		vegetable_pool = latest_pool
		unlock_notice = vegetable_description(vegetable_pool.back())
		level_notice = NOTICE_SECONDS
		sounds.play_cue("level", 4)
	while difficulty_step < DIFFICULTY.size() - 1 and elapsed >= DIFFICULTY[difficulty_step + 1][0]:
		var previous_level: String = DIFFICULTY[difficulty_step][1]
		difficulty_step += 1
		if DIFFICULTY[difficulty_step][1] != previous_level:
			level_notice = NOTICE_SECONDS
			if not new_vegetable:
				unlock_notice = ""
				sounds.play_cue("level", 4)


func vegetable_description(kind: int) -> String:
	var info: Array = Rules.VEGETABLES[kind]
	return "%s · %s" % [info[1], info[2]]


func difficulty_value(column: int) -> float:
	var current: Array = DIFFICULTY[difficulty_step]
	if difficulty_step == DIFFICULTY.size() - 1:
		return current[column]
	var next: Array = DIFFICULTY[difficulty_step + 1]
	var progress := inverse_lerp(float(current[0]), float(next[0]), elapsed)
	return lerpf(current[column], next[column], progress)


func spawn_wave() -> void:
	var speed := difficulty_value(2)
	var vegetable_chance := difficulty_value(4)
	var group_roll := rng.randf()
	var count := 1
	for column in range(5, 8):
		if group_roll < difficulty_value(column):
			count += 1

	# Every wave leaves a clear lane within one keyboard move of the previous
	# safe lane. Keep the arrival gap long enough to make that move.
	var min_lane := maxi(0, safe_lane - 1)
	var max_lane := mini(LANES.size() - 1, safe_lane + 1)
	safe_lane = rng.randi_range(min_lane, max_lane)
	var available: Array[int] = []
	for lane in range(LANES.size()):
		if lane != safe_lane:
			available.append(lane)

	# Speed and motion vary, so synchronize the wave at the grate. The
	# slowest possible item sets the lead time, even in all-fast waves.
	var lead := (GRILL_Y - Rules.DROP_Y) / (speed * Rules.SLOWEST_SPEED_FACTOR)
	var impact := maxf(elapsed + lead, last_impact + Rules.MIN_IMPACT_GAP)
	last_impact = impact

	# Put at most one rib in a wave so every rib can be caught along the safe route.
	if rng.randf() < minf(1.0, count * (1.0 - vegetable_chance)):
		var kind := Kind.RIB
		if elapsed >= next_gold and rng.randf() < Rules.GOLD_CHANCE:
			kind = Kind.GOLD
			next_gold = elapsed + Rules.GOLD_COOLDOWN
		add_food(kind, safe_lane, speed, impact)
		count -= 1
	if count > 0 and elapsed >= next_sauce and rng.randf() < Rules.SAUCE_WAVE_CHANCE:
		var sauce_lane := safe_lane
		if not food.is_empty() and food.back().impact == impact:
			sauce_lane = available.pop_at(rng.randi_range(0, available.size() - 1))
		add_food(Kind.SAUCE, sauce_lane, speed, impact)
		next_sauce = elapsed + Rules.SAUCE_COOLDOWN
		count -= 1

	var pattern := rng.randf()
	for index in range(count):
		var pick := rng.randi_range(0, available.size() - 1)
		if count > 1 and pattern < 0.25:
			# Pack food toward an edge, leaving the opposite side open.
			pick = 0 if safe_lane >= 2 else available.size() - 1
		elif count > 1 and pattern < 0.50:
			# Fill from both edges inward, leaving openings between objects.
			pick = 0 if index % 2 == 0 else available.size() - 1
		var lane: int = available.pop_at(pick)
		var vegetable: int = vegetable_pool[rng.randi_range(0, vegetable_pool.size() - 1)]
		add_food(vegetable, lane, speed, impact)


func add_food(kind: int, lane: int, speed: float, impact: float) -> void:
	var item := Rules.Food.new()
	item.kind = kind
	item.lane = lane
	item.x = LANES[lane]
	item.radius = Rules.STANDARD_RADIUS
	item.speed = speed
	item.impact = impact
	item.direction = -1.0 if rng.randf() < 0.5 else 1.0
	if Rules.VEGETABLES.has(kind):
		var info: Array = Rules.VEGETABLES[kind]
		item.speed *= info[3]
		item.radius = info[4]
	if kind == Kind.CORN:
		item.direction = 1.0 if lane < 2 else -1.0 if lane > 2 else item.direction
	item.position = item.sample(elapsed)
	food.append(item)


func catch_food(kind: int, at_x: float) -> void:
	if Rules.is_rib(kind):
		combo += 1
		best_combo = maxi(best_combo, combo)
		var golden := kind == Kind.GOLD
		var points := (Rules.GOLD_POINTS if golden else Rules.RIB_POINTS) * Rules.multiplier(combo)
		sounds.play_cue("gold" if golden else "rib", 7 if golden else 1)
		if Rules.MILESTONES.has(combo):
			combo_notice = NOTICE_SECONDS
			combo_message = Rules.MILESTONES[combo]
			sounds.play_cue("combo", 6)
		award(points, at_x, Art.GOLD if golden else CREAM)
	elif kind == Kind.SAUCE:
		splash = 0.58
		splash_x = at_x
		sounds.play_cue("sauce", 5)
		if lives < Rules.MAX_LIVES:
			lives += 1
			add_popup("+1 SAUCE", at_x, ORANGE)
		else:
			award(Rules.SAUCE_BONUS, at_x, ORANGE)
	else:
		combo = 0
		lives -= 1
		hit_flash = 0.23
		add_popup("−1 SAUCE", at_x, RED)
		sounds.play_cue("veg", 5)
		if lives == 0:
			finish_game()


func award(points: int, at_x: float, color: Color) -> void:
	score += points
	add_popup("+%d" % points, at_x, color)
	if score > high_score:
		high_score = score
		save.set_value("scores", "high_score", high_score)
		save_settings()
		if not record_celebrated:
			record_celebrated = true
			celebration = 1.3
			sounds.play_cue("record", 3)


func add_popup(value: String, at_x: float, color: Color) -> void:
	if popups.size() >= MAX_POPUPS:
		popups.pop_front()
	var popup := ScorePopup.new()
	popup.text = value
	popup.position = Vector2(clampf(at_x, 96, WIDTH - 96), 1080)
	popup.color = color
	popups.append(popup)


func update_effects(delta: float) -> void:
	combo_notice = maxf(0.0, combo_notice - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	splash = maxf(0.0, splash - delta)
	celebration = maxf(0.0, celebration - delta)
	for index in range(popups.size() - 1, -1, -1):
		popups[index].age += delta
		if popups[index].age >= 0.65:
			popups.remove_at(index)


func _draw() -> void:
	if screen == Screen.PLAYING and hit_flash > 0.0:
		var shake := Vector2(sin(hit_flash * 95.0), cos(hit_flash * 70.0)) * (hit_flash * 26.0)
		draw_set_transform(shake)
	if screen == Screen.PLAYING:
		draw_grill_heat()
		for item in food:
			if item.position.y >= Rules.DROP_Y:
				Art.food(self, item.position, item.kind, item.radius, elapsed)
				draw_landing_warning(item)
		draw_grill(Vector2(grill_x, GRILL_Y))
		draw_catch_effects()
		draw_set_transform(Vector2.ZERO)
		draw_hud()
		draw_level_notice()
	else:
		draw_title_screen()


func draw_background(canvas: CanvasItem) -> void:
	canvas.draw_rect(Rect2(0, 0, 720, 1280), INK)
	for row in range(18):
		var y := row * 76.0
		for column in range(10):
			var x := column * 80.0 + 20.0 + (row % 2) * 40.0
			canvas.draw_circle(Vector2(x, y), 2.0, Color("#6c3c38"))
	canvas.draw_line(Vector2(24, 0), Vector2(24, 1280), Color("#5c3432"), 2.0)
	canvas.draw_line(Vector2(696, 0), Vector2(696, 1280), Color("#5c3432"), 2.0)
	canvas.draw_rect(Rect2(0, 1205, 720, 75), Color("#341e22"))
	for index in range(30):
		var x := index * 26.0 - 25.0
		canvas.draw_line(Vector2(x, 1280), Vector2(x + 75.0, 1205), Color("#4d2b2d"), 3.0)
	canvas.draw_line(Vector2(0, 1205), Vector2(720, 1205), Color("#bc6548"), 3.0)


func draw_hud() -> void:
	draw_style_box(hud_style, Rect2(34, 20, 652, 205))
	draw_label("SCORE", Vector2(48, 62), 182, 20, MUTED)
	draw_label("BEST", Vector2(490, 62), 182, 20, MUTED)
	draw_label("SAUCE", Vector2(269, 62), 182, 20, MUTED)
	draw_label(str(score), Vector2(48, 108), 182, 37, CREAM)
	draw_label(str(high_score), Vector2(490, 108), 182, 37, ORANGE)
	for index in range(Rules.MAX_LIVES):
		Art.bottle(self, Vector2(314 + index * 46, 91), 0.86, index < lives)
	draw_line(Vector2(57, 122), Vector2(663, 122), Color("#805044"), 1.0)
	draw_label("TIME  " + survival_time(), Vector2(55, 161), 180, 24, CREAM)
	draw_label(DIFFICULTY[difficulty_step][1], Vector2(230, 161), 265, 24, ORANGE)
	draw_label("COMBO  %d" % combo, Vector2(55, 200), 180, 26, CREAM)
	draw_label("%d× MULTIPLIER" % Rules.multiplier(combo), Vector2(230, 200), 265, 26, ORANGE)


func survival_time() -> String:
	var seconds := int(elapsed)
	return "%02d:%02d" % [floori(elapsed / 60.0), seconds % 60]


func draw_level_notice() -> void:
	if level_notice > 0.0:
		draw_notice(DIFFICULTY[difficulty_step][1], unlock_notice, level_notice, 34, 405, ORANGE)
	if combo_notice > 0.0:
		draw_notice(combo_message, "COMBO MILESTONE", combo_notice, 449, 237, Art.GOLD)


func draw_notice(title: String, subtitle: String, remaining: float, x: float, width: float, tint: Color) -> void:
	var intro := smoothstep(0.0, 0.25, NOTICE_SECONDS - remaining)
	var opacity := intro * smoothstep(0.0, 0.32, remaining)
	var y := lerpf(1236.0, 1210.0, intro)
	var fill := PANEL
	fill.a = opacity * 0.98
	draw_style_box(rounded_box(fill, 16), Rect2(x, y, width, 63))
	draw_label(title, Vector2(x, y + (41 if subtitle.is_empty() else 29)), width, 26, Color(tint, opacity))
	if not subtitle.is_empty():
		draw_label(subtitle, Vector2(x, y + 53), width, 19, Color(CREAM, opacity))


func draw_grill_heat() -> void:
	var strength := Rules.multiplier(combo)
	for index in range(2 + strength):
		var phase := fposmod(elapsed * (0.95 + strength * 0.06) + index * 0.37, 1.0)
		var x := grill_x + sin(index * 5.1 + phase * 3.0) * 51
		var at := Vector2(x, GRILL_Y - phase * (54 + strength * 8))
		draw_circle(at, 4 + phase * 13, Color(1.0, 0.72, 0.49, (1.0 - phase) * 0.19), true, -1, true)
		if phase < 0.4:
			draw_line(at + Vector2(0, 10), at - Vector2(0, 8), Color(1, 0.57, 0.19, (0.4 - phase) * 1.8), 5, true)


func draw_landing_warning(item: Rules.Food) -> void:
	if item.kind != Kind.ONION and item.kind != Kind.CORN and item.kind != Kind.PEPPER:
		return
	var time_left := item.impact - elapsed
	if time_left < 0.0 or time_left > 0.38:
		return
	var opacity := smoothstep(0.38, 0.05, time_left) * 0.55
	var center := Vector2(item.x, GRILL_Y - 15)
	draw_line(center - Vector2(16, 0), center + Vector2(16, 0), Color(RED, opacity), 4, true)


func draw_catch_effects() -> void:
	if splash > 0.0:
		var age := 0.58 - splash
		for index in range(12):
			var velocity := Vector2.from_angle(-PI + index * PI / 11.0) * (95 + 27 * (index % 4))
			var at := Vector2(splash_x, GRILL_Y - 23) + velocity * age + Vector2(0, 200 * age * age)
			var color := Color("#ed6847") if index % 3 else ORANGE
			color.a = splash / 0.58
			draw_circle(at, 3.5 + index % 3, color, true, -1, true)
	for popup in popups:
		var at := popup.position - Vector2(96, 64 * popup.age / 0.65)
		var opacity := smoothstep(0.0, 0.27, 0.65 - popup.age)
		draw_label(popup.text, at + Vector2(2, 2), 192, 31, Color(INK, opacity))
		draw_label(popup.text, at, 192, 31, Color(popup.color, opacity))
	if celebration > 0:
		draw_label("NEW PIT RECORD!", Vector2(148, 1195), 424, 26, Color(Art.GOLD, minf(1.0, celebration * 3.0)))
		for index in range(10):
			var angle := index * TAU / 10.0
			var spread := 1.0 - celebration / 1.3
			var at := Vector2(360, 1187) + Vector2.from_angle(angle) * Vector2(120 + spread * 150, 11 + spread * 15)
			Art.star(self, at, 4, Color(Art.GOLD, minf(1.0, celebration * 2.0)))


func draw_title_screen() -> void:
	draw_style_box(card_style, Rect2(59, 163, 602, 945))
	draw_line(Vector2(132, 343), Vector2(588, 343), Color("#805044"), 2.0)
	draw_label("RibRush", Vector2(59, 311), 602, 96, ORANGE)
	if screen == Screen.MENU:
		draw_label("THE FLAVOR UPDATE  •  v0.3", Vector2(59, 382), 602, 24, MUTED)
		Art.food(self, Vector2(248, 448), Kind.RIB, 30, 0)
		Art.food(self, Vector2(360, 448), Kind.GOLD, 30, 0)
		Art.food(self, Vector2(472, 448), Kind.SAUCE, 30, 0)
		draw_grill(Vector2(360, 506))
		draw_label("Catch ribs for 10. Gold is worth 100.", Vector2(59, 626), 602, 28, CREAM)
		draw_label("Streaks pay up to 5×. Miss a rib and reset.", Vector2(59, 666), 602, 26, CREAM)
		draw_label("Veggies cost sauce and reset your streak.", Vector2(59, 705), 602, 26, GREEN)
		draw_label("Bottles restore sauce, or pay 50 at full.", Vector2(59, 744), 602, 26, ORANGE)
		draw_label("Mouse, touch, ← → or A / D", Vector2(59, 778), 602, 22, MUTED)
		draw_label("BEST  %d" % high_score, Vector2(59, 990), 602, 31, ORANGE)
		draw_label("A Carolina cookout gone sideways. Pass the vinegar.", Vector2(59, 1050), 602, 22, MUTED)
	else:
		draw_label("OUT OF SAUCE!", Vector2(59, 455), 602, 55, RED)
		draw_label("FINAL SCORE", Vector2(59, 527), 602, 23, MUTED)
		draw_label(str(score), Vector2(59, 625), 602, 91, ORANGE)
		draw_label("BEST  %d" % high_score, Vector2(59, 686), 602, 29, CREAM)
		draw_label("SURVIVED  " + survival_time(), Vector2(88, 744), 271, 24, MUTED)
		draw_label("TOP COMBO  %d" % best_combo, Vector2(361, 744), 271, 24, MUTED)


func draw_grill(center: Vector2) -> void:
	draw_line(center + Vector2(-42, 37), center + Vector2(-59, 78), CREAM, 8, true)
	draw_line(center + Vector2(42, 37), center + Vector2(59, 78), CREAM, 8, true)
	draw_style_box(grill_body_style, Rect2(center + Vector2(-72, 3), Vector2(144, 49)))
	draw_style_box(grill_accent_style, Rect2(center + Vector2(-40, 22), Vector2(80, 9)))
	draw_style_box(grill_grate_style, Rect2(center + Vector2(-79, -9), Vector2(158, 23)))
	for index in range(8):
		var x := -59.0 + 17.0 * index
		draw_line(center + Vector2(x, -5), center + Vector2(x, 9), CREAM, 3, true)


func draw_label(value: String, baseline: Vector2, width: float, size: int, color: Color) -> void:
	draw_string(ThemeDB.fallback_font, baseline, value, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)


func rounded_box(color: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	return box
