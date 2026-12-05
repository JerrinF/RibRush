extends RefCounted

const Rules = preload("res://flavor_rules.gd")
const Kind = Rules.Kind
const CREAM := Color("#fff0cc")
const GOLD := Color("#ffda62")
const LEAF := Color("#a5e368")


static func bottle(canvas: CanvasItem, at: Vector2, size: float, full: bool) -> void:
	var liquid := Color("#d34f34") if full else Color("#67454a")
	var cap := Color("#ffd082") if full else Color("#80636a")
	var label := Color("#ffe5a4") if full else Color("#856369")
	capsule(canvas, at + Vector2(0, 4) * size, 13 * size, 17 * size, liquid)
	canvas.draw_rect(Rect2(at + Vector2(-7, -18) * size, Vector2(14, 14) * size), liquid)
	canvas.draw_rect(Rect2(at + Vector2(-9, -21) * size, Vector2(18, 6) * size), cap)
	canvas.draw_rect(Rect2(at + Vector2(-12, 0) * size, Vector2(24, 12) * size), label)
	if full:
		canvas.draw_circle(at + Vector2(0, 6) * size, 3.5 * size, liquid, true, -1, true)
		canvas.draw_line(at + Vector2(-7, -7) * size, at + Vector2(-7, -2) * size, CREAM, 2 * size, true)


static func capsule(canvas: CanvasItem, center: Vector2, radius: float, half_height: float, color: Color) -> void:
	var offset := Vector2(0, half_height - radius)
	canvas.draw_rect(Rect2(center - Vector2(radius, offset.y), Vector2(2 * radius, 2 * offset.y)), color)
	canvas.draw_circle(center - offset, radius, color, true, -1, true)
	canvas.draw_circle(center + offset, radius, color, true, -1, true)


static func food(canvas: CanvasItem, at: Vector2, kind: int, radius: float, time: float) -> void:
	var backdrop := Color("#65382e")
	if kind in Rules.VEGETABLES:
		backdrop = Color("#334a35")
	if kind == Kind.GOLD:
		backdrop = Color("#946024")
		canvas.draw_circle(at, radius + 5 + sin(time * 7.0) * 3, Color(1, 0.74, 0.22, 0.22), true, -1, true)
	canvas.draw_circle(at + Vector2(0, 3), radius, Rules.MEDALLION_COLOR, true, -1, true)
	canvas.draw_circle(at, radius, backdrop, true, -1, true)
	match kind:
		Kind.RIB, Kind.GOLD:
			var meat := GOLD if kind == Kind.GOLD else Color("#ff7159")
			canvas.draw_line(at + Vector2(-15, 9), at + Vector2(14, -11), meat, 20, true)
			for index in range(3):
				var bone := at + Vector2(-12 + index * 10, 7 - index * 7)
				canvas.draw_line(bone + Vector2(-4, -6), bone + Vector2(6, 9), CREAM, 4, true)
				canvas.draw_circle(bone + Vector2(6, 9), 3.5, CREAM, true, -1, true)
			if kind == Kind.GOLD:
				for index in range(3):
					var angle := time * 2.8 + index * TAU / 3.0
					var spark := at + Vector2.from_angle(angle) * (radius + 4)
					star(canvas, spark, 3.5 + sin(time * 11 + index) * 1.5, GOLD)
		Kind.SAUCE:
			bottle(canvas, at, 1.0, true)
		Kind.BROCCOLI:
			canvas.draw_line(at, at + Vector2(0, 17), LEAF, 9, true)
			canvas.draw_circle(at + Vector2(-11, -5), 10.5, Color("#70ca64"), true, -1, true)
			canvas.draw_circle(at + Vector2(11, -5), 10.5, Color("#70ca64"), true, -1, true)
			canvas.draw_circle(at + Vector2(0, -12), 12, LEAF, true, -1, true)
		Kind.CARROT:
			canvas.draw_colored_polygon(PackedVector2Array([
				at + Vector2(-15, -11), at + Vector2(8, -7), at + Vector2(-9, 23),
			]), Color("#ff9844"))
			canvas.draw_line(at + Vector2(-5, -8), at + Vector2(5, -21), LEAF, 5, true)
			canvas.draw_line(at + Vector2(-5, -8), at + Vector2(13, -15), LEAF, 4, true)
			canvas.draw_line(at + Vector2(-12, -2), at + Vector2(-5, 0), Color("#ac4624"), 2, true)
			canvas.draw_line(at + Vector2(-9, 7), at + Vector2(-3, 9), Color("#ac4624"), 2, true)
		Kind.ONION:
			canvas.draw_circle(at + Vector2(0, 4), 18, Color("#cd86e9"), true, -1, true)
			canvas.draw_circle(at + Vector2(0, 4), 12, Color("#f4daff"), true, -1, true)
			canvas.draw_circle(at + Vector2(0, 4), 7, Color("#ba70da"), true, -1, true)
			canvas.draw_line(at + Vector2(0, -10), at + Vector2(-5, -21), Color("#e8a5ff"), 5, true)
		Kind.CABBAGE:
			canvas.draw_circle(at, 33, Color("#619d56"), true, -1, true)
			canvas.draw_circle(at + Vector2(-9, -2), 24, Color("#88b963"), true, -1, true)
			canvas.draw_circle(at + Vector2(9, 3), 20, LEAF, true, -1, true)
			canvas.draw_arc(at + Vector2(10, 3), 14, 1.4, 4.8, 14, Color("#619d56"), 3, true)
			canvas.draw_arc(at + Vector2(-7, -2), 16, 3.1, 5.1, 12, Color("#c3eb91"), 2.5, true)
		Kind.CORN:
			capsule(canvas, at, 11, 23, GOLD)
			for row in range(5):
				for column in range(3):
					canvas.draw_circle(at + Vector2((column - 1) * 6, (row - 2) * 7), 2, Color("#d69331"))
			canvas.draw_colored_polygon(PackedVector2Array([
				at + Vector2(-20, -4), at + Vector2(1, 10), at + Vector2(17, -3),
				at + Vector2(10, 17), at + Vector2(0, 24), at + Vector2(-11, 18),
			]), Color("#86be59"))
		Kind.PEPPER:
			canvas.draw_line(at + Vector2(-3, -8), at + Vector2(4, -20), LEAF, 6, true)
			canvas.draw_circle(at + Vector2(-9, 4), 12, Color("#dc473d"), true, -1, true)
			canvas.draw_circle(at + Vector2(10, 4), 11, Color("#de493a"), true, -1, true)
			canvas.draw_circle(at + Vector2(0, 7), 13, Color("#ff6550"), true, -1, true)
			canvas.draw_arc(at + Vector2(0, 5), 8, 3.0, 4.5, 8, Color("#ffa377"), 2.5, true)


static func star(canvas: CanvasItem, at: Vector2, size: float, color: Color) -> void:
	canvas.draw_line(at - Vector2(size, 0), at + Vector2(size, 0), color, 2.0, true)
	canvas.draw_line(at - Vector2(0, size), at + Vector2(0, size), color, 2.0, true)
