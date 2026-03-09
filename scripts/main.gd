extends Node2D
@onready var fx: Node2D = get_node_or_null("FX")
var ring_scene: PackedScene = preload("res://scenes/RingFX.tscn")

# Music effects
@onready var sfx_pop: AudioStreamPlayer = $SFXPop
@onready var bgm: AudioStreamPlayer = $BGM

@onready var score_label: Label = $ScoreLabel
@onready var timer_label: Label = $TimerLabel
@onready var tap_button: Button = $TapButton

const ROUND_SECONDS: float = 10.0

const START_BALLS: int = 10
const MAX_BALLS: int = 24
const SPAWN_INTERVAL: float = 0.55
const BONUS_CHECK_INTERVAL: float = 1.8
const BONUS_CHANCE: float = 0.22

const COMBO_WINDOW: float = 0.33
const COMBO_MAX: int = 6

var score: int = 0
var time_left: float = ROUND_SECONDS
var game_active: bool = false

var last_pop_time_ms: int = 0
var combo: int = 1

# Shake of screen
var shake_time: float = 0.0

# progression
var target: int = 25
var popped: int = 0
var target_label: Label

var ball_scene: PackedScene = preload("res://scenes/Ball.tscn")

var spawn_timer: Timer
var bonus_timer: Timer

var time_bar: ProgressBar
var combo_label: Label

func _ready() -> void:
	randomize()
	tap_button.pressed.connect(_on_button_pressed)
	_build_runtime_ui()
	_set_idle_ui()
	_setup_audio()

	print("BGM node:", bgm.name, " path:", bgm.get_path())
	print("BGM stream:", bgm.stream)
	print("BGM playing before:", bgm.playing)

	# FORCE new bgm
	bgm.stop()
	bgm.stream = load("res://assets/audio/bgm_space.ogg")
	bgm.volume_db = -40.0
	bgm.play()

	var tween := create_tween()
	tween.tween_property(bgm, "volume_db", -12.0, 2.0)

func _process(delta: float) -> void:
	if not game_active:
		return

	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		_finish_round()

	_update_ui()
	_process_music(delta)

	if shake_time > 0.0:
		shake_time -= delta
		position = Vector2(randf_range(-6,6), randf_range(-6,6))
	else:
		position = Vector2.ZERO

func _on_button_pressed() -> void:
	if game_active:
		return
	_start_round()

func _build_runtime_ui() -> void:
	time_bar = ProgressBar.new()
	time_bar.name = "TimeBar"
	time_bar.min_value = 0.0
	time_bar.max_value = ROUND_SECONDS
	time_bar.value = ROUND_SECONDS
	time_bar.show_percentage = false
	time_bar.size = Vector2(get_viewport_rect().size.x - 40.0, 18.0)
	time_bar.position = Vector2(20.0, 16.0)
	add_child(time_bar)

	combo_label = Label.new()
	combo_label.name = "ComboLabel"
	combo_label.text = ""
	combo_label.position = Vector2(20.0, 44.0)
	add_child(combo_label)

	target_label = Label.new()
	target_label.name = "TargetLabel"
	target_label.position = Vector2(20.0, 68.0)
	add_child(target_label)

	spawn_timer = Timer.new()
	spawn_timer.wait_time = SPAWN_INTERVAL
	spawn_timer.one_shot = false
	spawn_timer.timeout.connect(_spawn_ball_tick)
	add_child(spawn_timer)

	bonus_timer = Timer.new()
	bonus_timer.wait_time = BONUS_CHECK_INTERVAL
	bonus_timer.one_shot = false
	bonus_timer.timeout.connect(_bonus_ball_tick)
	add_child(bonus_timer)

func _set_idle_ui() -> void:
	score_label.text = "Tap balls!"
	timer_label.text = "Time: %.1f" % ROUND_SECONDS
	tap_button.text = "START"
	tap_button.disabled = false
	time_bar.value = ROUND_SECONDS
	combo_label.text = ""
	target_label.text = "Pop: 0/%d" % target

func _start_round() -> void:
	_clear_balls()

	score = 0
	popped = 0
	time_left = ROUND_SECONDS
	game_active = true
	combo = 1
	last_pop_time_ms = Time.get_ticks_msec()

	tap_button.text = "GO!"
	tap_button.disabled = true

	for i in START_BALLS:
		_spawn_ball(false)

	spawn_timer.start()
	bonus_timer.start()
	_update_ui()

func _finish_round() -> void:
	game_active = false
	spawn_timer.stop()
	bonus_timer.stop()

	tap_button.text = "RESTART"
	tap_button.disabled = false

	score_label.text = "Done: %d" % score
	timer_label.text = "Time: %.1f" % time_left
	combo_label.text = ""
	target_label.text = "Pop: %d/%d" % [popped, target]

func _update_ui() -> void:
	if game_active:
		score_label.text = "Score: %d" % score
		timer_label.text = "Time: %.1f" % time_left
		time_bar.value = time_left
		combo_label.text = ("COMBO x%d" % combo) if combo > 1 else ""
		target_label.text = "Pop: %d/%d" % [popped, target]
	else:
		time_bar.value = time_left

func _spawn_ball_tick() -> void:
	if not game_active:
		return
	if _ball_count() >= MAX_BALLS:
		return
	_spawn_ball(false)

func _bonus_ball_tick() -> void:
	if not game_active:
		return
	if _ball_count() >= MAX_BALLS:
		return
	if randf() <= BONUS_CHANCE:
		_spawn_ball(true)

func _spawn_ball(is_bonus: bool) -> void:
	var node := ball_scene.instantiate()
	if node == null:
		push_error("Ball.tscn instantiate() returned null. Check res://scenes/Ball.tscn and its root type/script.")
		return

	var b := node as Area2D
	if b == null:
		push_error("Ball.tscn root is not Area2D.")
		return

	add_child(b)

	var size := get_viewport_rect().size
	var r := 26.0 if not is_bonus else 22.0

	var x := randf_range(r, size.x - r)
	var y := randf_range(r + 90.0, size.y - r - 110.0)
	b.position = Vector2(x, y)

	var speed := randf_range(90.0, 160.0) * (1.20 if is_bonus else 1.0)
	var ang := randf_range(0.0, TAU)
	var v := Vector2(cos(ang), sin(ang)) * speed

	var c := Color.from_hsv(randf(), 0.85, 1.0, 1.0)
	if is_bonus:
		c = Color.from_hsv(randf(), 0.35, 1.0, 1.0)

	if b.has_method("setup"):
		b.call("setup", r, v, c, is_bonus)

	if b.has_signal("popped"):
		b.connect("popped", Callable(self, "_on_ball_popped"))

func _on_ball_popped(is_bonus: bool, _pos: Vector2) -> void:
	_play_pop()
	shake_time = 0.12
	_spawn_ring_fx(_pos)
	if not game_active:
		return

	popped += 1

	var now := Time.get_ticks_msec()
	var dt := float(now - last_pop_time_ms) / 1000.0
	last_pop_time_ms = now

	combo = min(combo + 1, COMBO_MAX) if dt <= COMBO_WINDOW else 1

	var add := combo
	if is_bonus:
		add += 8
		time_left = min(time_left + 0.6, ROUND_SECONDS)

	score += add

	if popped >= target:
		time_left = 0.0
		_update_ui()
		return

	if _ball_count() < MAX_BALLS:
		_spawn_ball(false)
		if randf() < 0.25 and _ball_count() < MAX_BALLS:
			_spawn_ball(false)

	_update_ui()

func _ball_count() -> int:
	return get_tree().get_nodes_in_group("balls").size()

func _clear_balls() -> void:
	for n in get_tree().get_nodes_in_group("balls"):
		(n as Node).queue_free()

func _spawn_ring_fx(pos: Vector2) -> void:
	var r = ring_scene.instantiate()
	fx.add_child(r)
	r.global_position = pos

# Music processing
func _setup_audio() -> void:
	# POP
	var pop := AudioStreamGenerator.new()
	pop.mix_rate = 44100
	sfx_pop.stream = pop
	sfx_pop.volume_db = -6
	sfx_pop.autoplay = false
	sfx_pop.play()

	# BGM (простая “мелодичная” подложка)
	var music := AudioStreamGenerator.new()
	music.mix_rate = 44100
	bgm.stream = music
	bgm.volume_db = -18
	bgm.autoplay = false
	bgm.play()

func _play_pop() -> void:
	var gen := sfx_pop.stream as AudioStreamGenerator
	if gen == null:
		return
	var pb := sfx_pop.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return
	# короткий “пик”
	var sr := float(gen.mix_rate)
	var n := int(sr * 0.03)
	var f := randf_range(420.0, 720.0)
	for i in n:
		var t := float(i) / sr
		var env := 1.0 - (float(i) / float(n))
		var s := sin(TAU * f * t) * env * 0.55
		pb.push_frame(Vector2(s, s))

var music_phase: float = 0.0
var music_t: float = 0.0

func _process_music(delta: float) -> void:
	var gen := bgm.stream as AudioStreamGenerator
	if gen == null:
		return
	var pb := bgm.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return

	var sr := float(gen.mix_rate)
	# частоты по кругу (детская “пиликалка”)
	var notes := [261.63, 329.63, 392.00, 523.25]
	music_t += delta
	var idx := int(music_t * 1.8) % notes.size()
	var f := float(notes[idx])

	var frames := 256
	for i in frames:
		music_phase += TAU * f / sr
		if music_phase > TAU:
			music_phase -= TAU
		var s := sin(music_phase) * 0.08
		pb.push_frame(Vector2(s, s))
