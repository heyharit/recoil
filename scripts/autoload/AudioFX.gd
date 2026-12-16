extends Node

## ASMR Musical Pitch-Escalating SFX + Calm Ambient Loop for RECOIL.
## Every consecutive launch walks up a warm pentatonic scale!

const PENTATONIC_RATIOS: Array[float] = [1.0, 1.122, 1.260, 1.498, 1.682, 2.0, 2.245, 2.520]

var muted: bool = false
var bgm_enabled: bool = true
var sfx_pool: Array[AudioStreamPlayer] = []
var bgm_player: AudioStreamPlayer
var bgm_gen: AudioStreamGenerator
var bgm_pb: AudioStreamGeneratorPlayback
var bgm_phase: float = 0.0
var bgm_phase2: float = 0.0
var bgm_phase3: float = 0.0
var bgm_step_t: float = 0.0
var bgm_note_idx: int = 0
var bgm_freq: float = 220.0
var bgm_amp: float = 0.0
var bgm_lfo: float = 0.0

var snd_pop: AudioStream
var snd_clink: AudioStream
var snd_sparkle: AudioStream
var snd_boing: AudioStream
var snd_cheer: AudioStream
var snd_splat: AudioStream
var snd_glass: AudioStream
var snd_bomb: AudioStream
var snd_gear: AudioStream
var snd_kalimba: AudioStream

func _ready() -> void:
	snd_pop = load("res://assets/sfx/pop.wav")
	snd_clink = load("res://assets/sfx/clink.wav")
	snd_sparkle = load("res://assets/sfx/sparkle.wav")
	snd_boing = load("res://assets/sfx/boing.wav")
	snd_cheer = load("res://assets/sfx/cheer.wav")
	snd_splat = load("res://assets/sfx/splat.wav")
	snd_glass = load("res://assets/sfx/glass_shatter.wav")
	snd_bomb = load("res://assets/sfx/bomb_thump.wav")
	snd_gear = load("res://assets/sfx/gear_click.wav")
	snd_kalimba = load("res://assets/sfx/kalimba_tick.wav")

	for _i in range(10):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		sfx_pool.append(p)

	bgm_gen = AudioStreamGenerator.new()
	bgm_gen.mix_rate = 22050.0
	bgm_gen.buffer_length = 0.25
	bgm_player = AudioStreamPlayer.new()
	bgm_player.stream = bgm_gen
	bgm_player.volume_db = -21.0
	add_child(bgm_player)
	bgm_player.play()
	bgm_pb = bgm_player.get_stream_playback()

func _process(delta: float) -> void:
	var active: bool = bgm_enabled and not muted
	if bgm_player != null and bgm_player.stream_paused == active:
		bgm_player.stream_paused = not active
	if not active or bgm_pb == null:
		return
	bgm_step_t += delta
	bgm_lfo += delta * 0.45
	if bgm_step_t >= 1.65:
		bgm_step_t = 0.0
		# Warm Monument-style Lydian/Pentatonic chord roots (C4, F4, G4, A4, E4, D4)
		var notes: Array[float] = [261.63, 349.23, 392.00, 440.00, 329.63, 293.66]
		bgm_freq = notes[bgm_note_idx % notes.size()]
		bgm_note_idx += 1
		bgm_amp = 0.095

	var frames: int = bgm_pb.get_frames_available()
	var sr: float = 22050.0
	for _i in range(mini(frames, 512)):
		bgm_phase += bgm_freq / sr
		bgm_phase2 += (bgm_freq * 1.498) / sr
		bgm_phase3 += (bgm_freq * 2.245) / sr
		if bgm_phase > 1.0: bgm_phase -= 1.0
		if bgm_phase2 > 1.0: bgm_phase2 -= 1.0
		if bgm_phase3 > 1.0: bgm_phase3 -= 1.0
		bgm_amp = maxf(0.022, bgm_amp - 0.000038)
		var swell: float = 0.78 + 0.22 * sin(bgm_lfo)
		var sample: float = (sin(bgm_phase * TAU) * 0.56 + sin(bgm_phase2 * TAU) * 0.28 + sin(bgm_phase3 * TAU) * 0.16) * bgm_amp * swell
		bgm_pb.push_frame(Vector2(sample, sample))

func _play_stream(stream: AudioStream, pitch: float = 1.0, vol_db: float = -5.0) -> void:
	if muted or stream == null:
		return
	for p in sfx_pool:
		if not p.playing:
			p.stream = stream
			p.pitch_scale = pitch
			p.volume_db = vol_db
			p.play()
			return
	var first := sfx_pool[0]
	first.stream = stream
	first.pitch_scale = pitch
	first.volume_db = vol_db
	first.play()

func play_tap() -> void:
	_play_stream(snd_clink, randf_range(0.95, 1.05), -8.0)

func play_launch(streak: int = 0) -> void:
	var ratio: float = PENTATONIC_RATIOS[clampi(streak, 0, PENTATONIC_RATIOS.size() - 1)]
	_play_stream(snd_pop, ratio, -3.5)

func play_pair_launch(streak: int = 0) -> void:
	var ratio: float = PENTATONIC_RATIOS[clampi(streak, 0, PENTATONIC_RATIOS.size() - 1)]
	_play_stream(snd_sparkle, ratio * 0.95, -3.0)
	_play_stream(snd_pop, ratio * 1.12, -4.0)

func play_recoil_clack() -> void:
	_play_stream(snd_clink, 0.85, -4.5)

func play_shatter() -> void:
	var st: AudioStream = snd_glass if snd_glass != null else snd_splat
	_play_stream(st, randf_range(0.94, 1.08), -3.5)

func play_ice_crack() -> void:
	var st: AudioStream = snd_glass if snd_glass != null else snd_clink
	_play_stream(st, 1.38, -6.5)

func play_portal_warp() -> void:
	_play_stream(snd_sparkle, 1.32, -4.0)
	_play_stream(snd_boing, 1.45, -10.5)

func play_bomb_blast() -> void:
	var st: AudioStream = snd_bomb if snd_bomb != null else snd_splat
	_play_stream(st, randf_range(0.95, 1.05), -1.5)
	if snd_glass != null:
		_play_stream(snd_glass, 0.88, -7.5)

func play_gear_click() -> void:
	var st: AudioStream = snd_gear if snd_gear != null else snd_clink
	_play_stream(st, randf_range(0.96, 1.06), -4.0)

func play_wave_tick(step_idx: int = 0) -> void:
	var st: AudioStream = snd_kalimba if snd_kalimba != null else snd_clink
	var ratio: float = PENTATONIC_RATIOS[clampi(step_idx % 8, 0, PENTATONIC_RATIOS.size() - 1)]
	_play_stream(st, ratio, -13.5)

func play_dud() -> void:
	_play_stream(snd_boing, 0.58, -6.5)

func play_win() -> void:
	_play_stream(snd_cheer, 1.0, -3.0)
	_play_stream(snd_sparkle, 1.15, -3.0)
