extends AudioStreamPlayer

const RATE := 22050
# Duration, start and end pitch, noise mix, note count, volume.
const CUES := {
	"rib": [0.13, 480.0, 180.0, 0.86, 1, 0.26],
	"gold": [0.38, 570.0, 1140.0, 0.04, 4, 0.33],
	"sauce": [0.22, 490.0, 90.0, 0.62, 2, 0.35],
	"veg": [0.24, 245.0, 78.0, 0.19, 1, 0.41],
	"combo": [0.32, 390.0, 780.0, 0.08, 3, 0.34],
	"level": [0.26, 330.0, 594.0, 0.04, 3, 0.26],
	"over": [0.54, 360.0, 90.0, 0.13, 4, 0.37],
	"button": [0.065, 430.0, 620.0, 0.08, 1, 0.23],
	"record": [0.32, 525.0, 900.0, 0.05, 4, 0.28],
}

var clips := {}
var muted := false
var last_priority := 0


func _ready() -> void:
	var noise := RandomNumberGenerator.new()
	noise.seed = 310
	for cue in CUES:
		clips[cue] = synthesize(CUES[cue], noise)


func play_cue(cue: String, priority: int) -> void:
	if muted or (playing and priority <= last_priority):
		return
	stream = clips[cue]
	last_priority = priority
	play()


func set_muted(value: bool) -> void:
	muted = value
	if muted:
		stop()


func synthesize(settings: Array, noise: RandomNumberGenerator) -> AudioStreamWAV:
	var frames := int(RATE * settings[0])
	var data := PackedByteArray()
	data.resize(frames * 2)
	var phase := 0.0
	var note_count: int = settings[4]
	for index in range(frames):
		var progress := float(index) / frames
		var note := progress * note_count
		var pitch_progress := progress if note_count == 1 else floorf(note) / (note_count - 1)
		phase += TAU * lerpf(settings[1], settings[2], pitch_progress) / RATE
		var tone := sin(phase) * 0.8 + sin(phase * 2.0) * 0.2
		var envelope := smoothstep(0.0, 0.05, progress) * pow(1.0 - progress, 1.15)
		if note_count > 1:
			envelope *= 0.55 + 0.45 * sin(fmod(note, 1.0) * PI)
		var value := lerpf(tone, noise.randf_range(-1.0, 1.0), settings[3])
		data.encode_s16(index * 2, int(value * envelope * float(settings[5]) * 32767))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = data
	return clip
