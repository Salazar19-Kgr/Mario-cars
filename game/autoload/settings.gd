extends Node
## Ajustes persistentes y controles de los dos jugadores (user://settings.cfg).

const ACTIONS := ["accel", "brake", "left", "right", "jump", "drift", "item"]
const DEFAULT_KEYS := {
	"p1_accel": KEY_W, "p1_brake": KEY_S, "p1_left": KEY_A, "p1_right": KEY_D, "p1_jump": KEY_SPACE, "p1_drift": KEY_SHIFT, "p1_item": KEY_E,
	"p2_accel": KEY_UP, "p2_brake": KEY_DOWN, "p2_left": KEY_LEFT, "p2_right": KEY_RIGHT, "p2_jump": KEY_ENTER, "p2_drift": KEY_PERIOD, "p2_item": KEY_COMMA,
}
const QUALITY_NAMES := ["BAJA", "MEDIA", "ALTA"]
const FPS_OPTIONS := [30, 45, 60, 120]
## Botones táctiles: [distancia al borde lateral, distancia abajo, tamaño].
const DEFAULT_LAYOUT := {
	"left": [74.0, 82.0, 1.0], "right": [202.0, 82.0, 1.0], "accel": [74.0, 82.0, 1.0],
	"brake": [202.0, 82.0, 1.0], "jump": [74.0, 210.0, 1.0], "drift": [202.0, 199.0, 1.0],
	"item": [86.0, 322.0, 1.0],
}

var path := "user://settings.cfg"
var intro_seen := false
var skip_intro := false
var fullscreen := false
var vsync := true
var volume := 0.8
var quality := 1
var max_fps := 60
var touch_alpha := 1.0
var layouts: Dictionary = {}
var keys: Dictionary = DEFAULT_KEYS.duplicate()
## Elegidos en el menú para la próxima carrera.
var players := 1
var pilots := [0, 1]  # Siempre distintos.
var map := 0

func _ready() -> void:
	load_settings()
	apply()

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	intro_seen = bool(cfg.get_value("intro", "seen", false))
	skip_intro = bool(cfg.get_value("intro", "skip", false))
	fullscreen = bool(cfg.get_value("video", "fullscreen", false))
	vsync = bool(cfg.get_value("video", "vsync", true))
	quality = clampi(int(cfg.get_value("video", "quality", 1)), 0, 2)
	max_fps = int(cfg.get_value("video", "max_fps", 60))
	volume = clampf(float(cfg.get_value("audio", "volume", 0.8)), 0.0, 1.0)
	touch_alpha = clampf(float(cfg.get_value("touch", "alpha", 1.0)), 0.25, 1.0)
	layouts = {}
	for mode in [1, 2]:
		for action: String in DEFAULT_LAYOUT:
			var key := "%d_%s" % [mode, action]
			var saved: Variant = cfg.get_value("touch", key, null)
			if saved is Array and saved.size() == 3:
				layouts[key] = saved.duplicate()
	map = clampi(int(cfg.get_value("race", "map", 0)), 0, 2)
	var saved_pilots: Variant = cfg.get_value("race", "pilots", null)
	if saved_pilots is Array and saved_pilots.size() == 2 and saved_pilots[0] != saved_pilots[1]:
		pilots = [clampi(int(saved_pilots[0]), 0, 9), clampi(int(saved_pilots[1]), 0, 9)]
	for action: String in DEFAULT_KEYS:
		keys[action] = int(cfg.get_value("controls", action, DEFAULT_KEYS[action]))

func save_settings() -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("intro", "seen", intro_seen)
	cfg.set_value("intro", "skip", skip_intro)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "vsync", vsync)
	cfg.set_value("video", "quality", quality)
	cfg.set_value("video", "max_fps", max_fps)
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("touch", "alpha", touch_alpha)
	cfg.set_value("race", "map", map)
	cfg.set_value("race", "pilots", pilots)
	for key: String in layouts:
		cfg.set_value("touch", key, layouts[key])
	for action: String in keys:
		cfg.set_value("controls", action, keys[action])
	return cfg.save(path)

## Disposición de un botón para 1 o 2 jugadores; el array se puede modificar.
func layout(mode: int, action: String) -> Array:
	var key := "%d_%s" % [mode, action]
	if not layouts.has(key):
		var item: Array = DEFAULT_LAYOUT[action].duplicate()
		if mode == 2:
			for i in 3:
				item[i] *= 0.82
		layouts[key] = item
	return layouts[key]

func reset_layout(mode: int) -> void:
	for action: String in DEFAULT_LAYOUT:
		layouts.erase("%d_%s" % [mode, action])

## La introducción solo se omite si ya se vio completa al menos una vez.
func should_skip_intro() -> bool:
	return intro_seen and skip_intro

## Asigna una tecla. Devuelve la acción que ya la usa, o "" si se pudo asignar.
func assign_key(action: String, keycode: int) -> String:
	if keycode == KEY_ESCAPE:
		return "pausa"
	for other: String in keys:
		if other != action and keys[other] == keycode:
			return other
	keys[action] = keycode
	apply_controls()
	return ""

func reset_controls() -> void:
	keys = DEFAULT_KEYS.duplicate()
	apply_controls()

func apply_controls() -> void:
	for action: String in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var event := InputEventKey.new()
		event.physical_keycode = keys[action]
		InputMap.action_add_event(action, event)

func apply() -> void:
	apply_controls()
	Engine.max_fps = max_fps
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(0, volume <= 0.0)
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	if OS.has_feature("pc"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

## Aplica la calidad gráfica a una vista 3D.
func apply_quality(viewport: Viewport) -> void:
	# Resolución completa desde "media": es lo que más nitidez da.
	viewport.scaling_3d_scale = [0.75, 1.0, 1.0][quality]
	viewport.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][quality]
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096][quality], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][quality])
