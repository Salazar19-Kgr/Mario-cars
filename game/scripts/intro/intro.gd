extends Control
## Presentación: marca, pilotos, cuenta regresiva y título. Todo depende de `t`.

const World := preload("res://scripts/intro/showcase_world.gd")
const Roster := preload("res://scripts/world/roster.gd")
const NAVY := Color(0.07, 0.12, 0.2)
const LOGO := preload("res://textures/logo.png")
const PAPER := Color(0.93, 0.94, 0.94)
const BRICK := Color(0.6, 0.17, 0.13)
const PROMPT_AT := World.GO_AT + 2.0

var t := 0.0
var leaving := false
## En modo tráiler (vídeo web) no se muestra el aviso de continuar.
var trailer := OS.get_cmdline_user_args().has("--trailer")

@onready var world: Node3D = $World
@onready var stage: Control = $Stage
@onready var music: AudioStreamPlayer = $Music

func _ready() -> void:
	stage.draw.connect(_draw_stage)
	music.play()

func _process(delta: float) -> void:
	t += delta
	world.update_world(t)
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

## Entrada con un leve rebote, de 0 a 1.
static func _pop(x: float) -> float:
	x = clampf(x, 0.0, 1.0) - 1.0
	return 1.0 + x * x * (2.4 * x + 1.4)

func _text(text: String, pos: Vector2, font_size: int, color: Color, outline := NAVY, width := -1.0) -> void:
	var font := stage.get_theme_default_font()
	var align := HORIZONTAL_ALIGNMENT_LEFT if width < 0.0 else HORIZONTAL_ALIGNMENT_CENTER
	stage.draw_string_outline(font, pos, text, align, width, font_size, maxi(font_size / 8, 4), Color(outline, color.a))
	stage.draw_string(font, pos, text, align, width, font_size, color)

func _draw_brand(w: float, h: float) -> void:
	var out := 1.0 - clampf((t - (World.BRAND_END - 0.5)) / 0.5, 0.0, 1.0)
	if out <= 0.0:
		return
	var shift := w * (1.0 - out)
	stage.draw_rect(Rect2(shift, 0, w * out, h), Color.WHITE)
	var font := stage.get_theme_default_font()
	var words := ["KRYTON", "PLATFORM"]
	var font_size := int(minf(w / 6.6, h / 3.4))
	var letter := 0
	for row in 2:
		var word: String = words[row]
		var x := (w - font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x) * 0.5 + shift
		for i in word.length():
			var k := (t - 0.2 - letter * 0.09) / 0.45
			if k > 0.0:
				var y := h * (0.45 + row * 0.3) - (1.0 - _pop(k)) * h * 0.4
				_text(word[i], Vector2(x, y), font_size, NAVY if row == 0 else BRICK, Color.WHITE)
			x += font.get_string_size(word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			letter += 1
	var bar := clampf((t - 1.7) / 0.6, 0.0, 1.0)
	stage.draw_rect(Rect2(w * 0.5 - w * 0.3 * bar + shift, h * 0.84, w * 0.6 * bar, 8), NAVY)

func _draw_stage() -> void:
	var w := stage.size.x
	var h := stage.size.y
	# Franjas de cine.
	stage.draw_rect(Rect2(0, 0, w, h * 0.055), NAVY)
	stage.draw_rect(Rect2(0, h * 0.945, w, h * 0.055), NAVY)
	if t >= World.BRAND_END - 0.5 and t < World.COUNT_AT:
		var index := clampi(int((t - World.BRAND_END) / World.DRIVER_TIME), 0, 3)
		var local := maxf(t - World.BRAND_END - index * World.DRIVER_TIME, 0.0)
		var x := lerpf(-w * 0.6, 48.0, _pop(local / 0.4))
		var star: Dictionary = Roster.LIST[World.STARS[index]]
		var color: Color = star["gem"]
		stage.draw_colored_polygon(PackedVector2Array([Vector2(0, h * 0.71), Vector2(x + w * 0.46, h * 0.71), Vector2(x + w * 0.42, h * 0.91), Vector2(0, h * 0.91)]), Color(NAVY, 0.9))
		stage.draw_rect(Rect2(0, h * 0.71, 18, h * 0.2), color)
		_text(str(star["name"]).to_upper(), Vector2(x, h * 0.81), 68, PAPER)
		_text(star["line"], Vector2(x, h * 0.875), 30, Color(0.68, 0.76, 0.84))
	if t >= World.COUNT_AT and t < World.GO_AT + 0.8:
		var step := int((t - World.COUNT_AT) / 0.6)
		var word: String = ["3", "2", "1", "¡YA!", "¡YA!"][mini(step, 4)]
		var size_now := int(220 * _pop(fmod(t - World.COUNT_AT, 0.6) / 0.25)) if step < 3 else 220
		_text(word, Vector2(0, h * 0.5), maxi(size_now, 1), PAPER, NAVY, w)
	if t >= World.GO_AT + 0.6:
		var k := _pop((t - World.GO_AT - 0.6) / 0.6)
		var side := h * 0.52
		stage.draw_texture_rect(LOGO, Rect2((w - side) * 0.5, h * 0.07 - (1.0 - k) * h * 0.7, side, side), false)
	if t >= PROMPT_AT and not trailer:
		var blink := 0.65 + 0.35 * sin((t - PROMPT_AT) * 4.0)
		var prompt := "TOCA LA PANTALLA PARA CONTINUAR" if OS.has_feature("mobile") else "PRESIONA ENTER PARA CONTINUAR"
		_text(prompt, Vector2(0, h * 0.9), 34, Color(PAPER, blink), NAVY, w)
	_draw_brand(w, h)
