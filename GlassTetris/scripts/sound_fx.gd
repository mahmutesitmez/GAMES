class_name SoundFX
extends Node

const SAMPLE_RATE: int = 22050

const MUSIC_PATHS: Array[String] = [
	"res://assets/audio/music.ogg",
	"res://assets/audio/music.mp3",
	"res://assets/audio/music.wav",
]

var enabled: bool = true
var music_enabled: bool = true
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _streams: Dictionary = {}
var _music: AudioStreamPlayer

func _ready() -> void:
	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)

	_music = AudioStreamPlayer.new()
	_music.volume_db = -15.0
	add_child(_music)

	_streams["ui_tap"] = _make_tone(620.0, 860.0, 0.032, 0.16, "sine")

	_streams["move"] = _make_tone(320.0, 260.0, 0.035, 0.25, "square")
	_streams["rotate"] = _make_tone(480.0, 740.0, 0.055, 0.28, "triangle")
	_streams["hold"] = _make_tone(380.0, 520.0, 0.07, 0.25, "sine")
	_streams["lock"] = _make_tone(180.0, 95.0, 0.065, 0.35, "triangle")
	_streams["hard_drop"] = _make_tone(240.0, 70.0, 0.095, 0.48, "square")
	_streams["clear"] = _make_arpeggio([523.25, 659.25, 783.99], 0.065, 0.35)
	_streams["tetris"] = _make_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.08, 0.42)
	_streams["level_up"] = _make_arpeggio([440.0, 554.37, 659.25, 880.0], 0.075, 0.35)
	_streams["game_over"] = _make_arpeggio([392.0, 349.23, 311.13, 261.63], 0.14, 0.38)

## Returns true if a music file exists under res://assets/audio/.
func has_music_file() -> bool:
	for p in MUSIC_PATHS:
		if ResourceLoader.exists(p):
			return true
	return false

## Starts looping background music if enabled and a file is present. Silently does nothing otherwise.
func start_music() -> void:
	if not music_enabled or _music == null or _music.playing:
		return
	for p in MUSIC_PATHS:
		if ResourceLoader.exists(p):
			var s: AudioStream = load(p)
			if s is AudioStreamOggVorbis:
				(s as AudioStreamOggVorbis).loop = true
			elif s is AudioStreamMP3:
				(s as AudioStreamMP3).loop = true
			elif s is AudioStreamWAV:
				(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			_music.stream = s
			_music.play()
			return

func set_music_enabled(on: bool) -> void:
	music_enabled = on
	if on:
		start_music()
	elif _music:
		_music.stop()

func play(sfx_name: String) -> void:
	if not enabled or not _streams.has(sfx_name):
		return
	var p := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = _streams[sfx_name]
	p.play()

func _make_tone(freq_start: float, freq_end: float, duration: float, gain: float, wave: String) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0

	for i in range(count):
		var t := float(i) / float(maxi(1, count - 1))
		var freq := lerpf(freq_start, freq_end, t)
		phase += (TAU * freq) / float(SAMPLE_RATE)
		var env := (1.0 - t) * (1.0 - t)
		var s := 0.0
		match wave:
			"square":
				s = 1.0 if sin(phase) >= 0.0 else -1.0
			"triangle":
				s = asin(sin(phase)) * (2.0 / PI)
			_:
				s = sin(phase)
		var sample := int(clampf(s * env * gain, -1.0, 1.0) * 32767.0)
		data[i * 2] = sample & 0xFF
		data[i * 2 + 1] = (sample >> 8) & 0xFF

	return _build_wav(data)

func _make_arpeggio(freqs: Array, note_dur: float, gain: float) -> AudioStreamWAV:
	var note_samples := int(SAMPLE_RATE * note_dur)
	var total := note_samples * freqs.size()
	var data := PackedByteArray()
	data.resize(total * 2)

	for n_idx in range(freqs.size()):
		var freq: float = freqs[n_idx]
		var phase := 0.0
		for i in range(note_samples):
			var t := float(i) / float(maxi(1, note_samples - 1))
			phase += (TAU * freq) / float(SAMPLE_RATE)
			var env := (1.0 - t * 0.75)
			var s := (sin(phase) * 0.65) + ((1.0 if sin(phase) >= 0.0 else -1.0) * 0.35)
			var sample := int(clampf(s * env * gain, -1.0, 1.0) * 32767.0)
			var idx := (n_idx * note_samples + i) * 2
			data[idx] = sample & 0xFF
			data[idx + 1] = (sample >> 8) & 0xFF

	return _build_wav(data)

func _build_wav(pcm_data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm_data
	return wav
