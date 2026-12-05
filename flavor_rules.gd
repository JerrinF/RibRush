extends RefCounted

enum Kind { RIB, GOLD, SAUCE, BROCCOLI, CARROT, ONION, CABBAGE, CORN, PEPPER }

const MAX_LIVES := 3
const RIB_POINTS := 10
const GOLD_POINTS := 100
const SAUCE_BONUS := 50
const GOLD_CHANCE := 0.028
const GOLD_COOLDOWN := 8.0
const SAUCE_WAVE_CHANCE := 0.075
const SAUCE_FIRST_TIME := 9.0
const SAUCE_COOLDOWN := 15.0
const MILESTONES := {5: "GRILLIN'!", 10: "SMOKIN'!", 20: "PITMASTER!", 30: "RIB LEGEND!"}

const DROP_Y := 222.0
const GRILL_Y := 1120.0
const GRATE_HALF_WIDTH := 79.0
const GRATE_TOP := -9.0
const GRATE_BOTTOM := 14.0
const LANES := [110.0, 235.0, 360.0, 485.0, 610.0]
const MIN_IMPACT_GAP := 0.33
const SLOWEST_SPEED_FACTOR := 0.90
const MOTION_SETTLE_DISTANCE := 158.0
const STANDARD_RADIUS := 30.0
const MEDALLION_COLOR := Color("#1b1116")

# Seconds, level, fall speed, wave interval, vegetable chance, pair+, triple+, four.
# Values interpolate between rows. The final row caps endless mode.
const DIFFICULTY := [
	[0.0, "Warm-up", 420.0, 1.05, 0.18, 0.0, 0.0, 0.0],
	[15.0, "Heating Up", 590.0, 0.76, 0.32, 0.10, 0.0, 0.0],
	[30.0, "Grill Master", 735.0, 0.60, 0.43, 0.48, 0.05, 0.0],
	[60.0, "BBQ Chaos", 925.0, 0.46, 0.53, 0.79, 0.32, 0.02],
	[90.0, "Ribocalypse", 1060.0, 0.41, 0.60, 0.92, 0.58, 0.12],
	[120.0, "Ribocalypse", 1160.0, 0.38, 0.64, 0.97, 0.72, 0.23],
	[240.0, "Ribocalypse", 1250.0, 0.35, 0.68, 1.0, 0.85, 0.36],
]

# Unlock seconds, display name, nickname, speed factor, medallion radius, drift amplitude.
const VEGETABLES := {
	Kind.BROCCOLI: [0.0, "Broccoli", "The Rookie", 1.0, 30.0, 0.0],
	Kind.CARROT: [15.0, "Carrot", "The Speed Demon", 1.30, 30.0, 0.0],
	Kind.ONION: [30.0, "Onion", "The Drifter", 1.0, 30.0, 47.0],
	Kind.CABBAGE: [60.0, "Cabbage", "The Blocker", 0.90, 40.0, 0.0],
	Kind.CORN: [90.0, "Corn", "The Curveball", 1.0, 30.0, 150.0],
	Kind.PEPPER: [120.0, "Bell Pepper", "The Menace", 1.06, 30.0, 48.0],
}


class Food:
	var kind: Kind
	var lane: int
	var x: float
	var speed: float
	var radius: float
	var impact: float
	var direction: float
	var position: Vector2

	func sample(time: float) -> Vector2:
		var y := GRILL_Y + (time - impact) * speed
		var progress := clampf(inverse_lerp(DROP_Y, GRILL_Y, y), 0.0, 1.0)
		var offset := 0.0
		match kind:
			Kind.ONION:
				offset = sin(progress * TAU * 1.15) * VEGETABLES[kind][5]
			Kind.CORN:
				offset = (1.0 - progress) * VEGETABLES[kind][5]
			Kind.PEPPER:
				offset = (pingpong(progress * 6.0 + 0.5, 1.0) * 2.0 - 1.0) * VEGETABLES[kind][5]
		var settle := smoothstep(0.0, MOTION_SETTLE_DISTANCE, GRILL_Y - y)
		return Vector2(clampf(x + offset * direction * settle, radius + 21, 699 - radius), y)

	func contact(grill_x: float, previous_y: float) -> bool:
		var gap_x := maxf(absf(position.x - grill_x) - GRATE_HALF_WIDTH, 0.0)
		var gap_y := maxf(maxf(GRILL_Y + GRATE_TOP - position.y, previous_y - GRILL_Y - GRATE_BOTTOM), 0.0)
		return gap_x * gap_x + gap_y * gap_y <= radius * radius

	func departure_time() -> float:
		return impact + (GRATE_BOTTOM + radius) / speed

	func arrival_time() -> float:
		return impact + (GRATE_TOP - radius) / speed


static func is_rib(kind: Kind) -> bool:
	return kind == Kind.RIB or kind == Kind.GOLD


static func multiplier(combo: int) -> int:
	if combo >= 30:
		return 5
	if combo >= 20:
		return 4
	if combo >= 10:
		return 3
	return 2 if combo >= 5 else 1


static func unlocked_vegetables(time: float) -> Array[int]:
	var kinds: Array[int] = []
	for kind in VEGETABLES:
		if time >= VEGETABLES[kind][0]:
			kinds.append(kind)
	return kinds
