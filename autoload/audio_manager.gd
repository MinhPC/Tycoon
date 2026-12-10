extends Node
## Âm thanh tự tổng hợp bằng code (không dùng file ngoài) và rung.

const RATE := 22050
const VOICES := 4

## id -> [tần số các nốt (Hz), độ dài mỗi nốt (giây), âm lượng 0..1]
const SOUNDS := {
	"tick": [[900.0], 0.03, 0.25],
	"buy": [[440.0, 660.0], 0.07, 0.4],
	"cash": [[988.0, 1319.0, 1568.0], 0.07, 0.4],
	"repair": [[523.0, 784.0], 0.12, 0.4],
	"level": [[523.0, 659.0, 784.0, 1047.0], 0.11, 0.45],
}

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for id: String in SOUNDS:
		_streams[id] = _synth(SOUNDS[id][0], SOUNDS[id][1], SOUNDS[id][2])
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


func play(sound_id: String) -> void:
	if not GameState.data.sound_on or not _streams.has(sound_id):
		return
	var player := _players[_next]
	_next = (_next + 1) % VOICES
	player.stream = _streams[sound_id]
	player.play()


func vibrate(duration_ms: int = 30) -> void:
	if GameState.data.vibration_on:
		Input.vibrate_handheld(duration_ms)


## Chuỗi nốt sóng sin tắt dần, PCM 16 bit.
func _synth(notes: Array, note_seconds: float, volume: float) -> AudioStreamWAV:
	var per_note := int(RATE * note_seconds)
	var bytes := PackedByteArray()
	bytes.resize(per_note * notes.size() * 2)
	for n in notes.size():
		for i in per_note:
			var t := i / float(RATE)
			var fade := minf(1.0, i / 100.0) * (1.0 - i / float(per_note))
			var value := sin(TAU * float(notes[n]) * t) * fade * volume
			bytes.encode_s16((n * per_note + i) * 2, int(value * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	return stream
