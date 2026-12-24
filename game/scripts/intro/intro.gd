extends Control
## Presentación cinematográfica. Toda la línea de tiempo depende de `t`.

const PROMPT_AT := 9.6

var t := 0.0
var leaving := false
## En modo tráiler (vídeo web) no se muestra el aviso de continuar.
var trailer := OS.get_cmdline_user_args().has("--trailer")

@onready var world: Node3D = $World
@onready var shade: ColorRect = $Shade
@onready var stage: Control = $Stage
@onready var music: AudioStreamPlayer = $Music

func _ready() -> void:
	stage.draw.connect(_draw_stage)
	music.play()

func _process(delta: float) -> void:
	t += delta
	world.update_world(t)
	# Oscurece el mundo mientras aparecen las marcas.
	var dim := maxf(_window(t, 0.6, 4.9), _window(t, 5.2, 7.8))
	shade.color.a = maxf(0.45 * dim, 1.0 - clampf(t / 1.2, 0.0, 1.0))
	stage.queue_redraw()

func can_continue() -> bool:
	return t >= PROMPT_AT and not leaving

func _unhandled_input(event: InputEvent) -> void:
	var pressed := false
	if event is InputEventKey:
		pressed = event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER]
	elif event is InputEventScreenTouch:
		pressed = event.pressed
	if pressed and can_continue():
		_continue()

func _continue() -> void:
	leaving = true
	Settings.intro_seen = true
	Settings.save_settings()
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	tween.tween_callback(get_tree().change_scene_to_file.bind("res://scenes/main_menu.tscn"))

static func _window(x: float, start: float, end: float, fade := 0.6) -> float:
	return clampf(minf((x - start) / fade, (end - x) / fade), 0.0, 1.0)

func _text(text: String, y: float, font_size: int, color: Color) -> void:
	var font := stage.get_theme_default_font()
	var fit := mini(font_size, int(font_size * (stage.size.x * 0.92) / maxf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, 1.0)))
	var pos := Vector2(0, y)
	stage.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, stage.size.x, fit, 10, Color(0.03, 0.08, 0.25, 0.85 * color.a))
	stage.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, stage.size.x, fit, color)

func _draw_stage() -> void:
	var w := stage.size.x
	var h := stage.size.y
	var eco := _window(t, 0.8, 4.8)
	if eco > 0.0:
		Emblem.draw(stage, Vector2(w * 0.5, h * 0.40), 120.0 + 8.0 * (t - 0.8), eco, (t - 0.8) / 1.6, t * 1.4)
		_text("KRYTON ECOSYSTEM", h * 0.76, 64, Color(0.93, 0.97, 1.0, eco * clampf(t - 2.0, 0.0, 1.0)))
	# Barrido de luz entre marcas.
	var sweep := (t - 4.5) / 0.9
	if sweep > 0.0 and sweep < 1.0:
		var x := lerpf(-300.0, w + 300.0, sweep)
		for i in 5:
			var half := 20.0 + i * 34.0
			stage.draw_colored_polygon(PackedVector2Array([Vector2(x - half + 120, 0), Vector2(x + half + 120, 0), Vector2(x + half - 120, h), Vector2(x - half - 120, h)]), Color(0.3, 0.85, 1.0, 0.11))
	var platform := _window(t, 5.3, 7.7)
	if platform > 0.0:
		Emblem.draw(stage, Vector2(w * 0.5, h * 0.36), 80.0, platform, 1.0, -t * 1.8)
		_text("KRYTON PLATFORM", h * 0.66, 72, Color(0.93, 0.97, 1.0, platform))
	var title := clampf((t - 7.8) / 0.7, 0.0, 1.0)
	if title > 0.0:
		var slide := (1.0 - ease(title, 0.3)) * 80.0
		Emblem.draw(stage, Vector2(w * 0.5, h * 0.10), 40.0, title, 1.0, t)
		_text("KRYTON", h * 0.29 - slide, 108, Color(1.0, 0.82, 0.12, title))
		_text("KART RACING", h * 0.40 + slide, 78, Color(0.96, 0.98, 1.0, title))
	if t >= PROMPT_AT and not trailer:
		var blink := 0.55 + 0.45 * sin((t - PROMPT_AT) * 4.0)
		var prompt := "TOCA LA PANTALLA PARA CONTINUAR" if OS.has_feature("mobile") else "PRESIONA ENTER PARA CONTINUAR"
		_text(prompt, h * 0.93, 34, Color(1.0, 0.86, 0.3, blink))
