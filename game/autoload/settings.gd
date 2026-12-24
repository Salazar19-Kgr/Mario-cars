extends Node
## Ajustes persistentes del jugador (user://settings.cfg).

var path := "user://settings.cfg"
var intro_seen := false
var skip_intro := false
var fullscreen := false
var volume := 0.8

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
	volume = clampf(float(cfg.get_value("audio", "volume", 0.8)), 0.0, 1.0)

func save_settings() -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("intro", "seen", intro_seen)
	cfg.set_value("intro", "skip", skip_intro)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("audio", "volume", volume)
	return cfg.save(path)

## La introducción solo se omite si ya se vio completa al menos una vez.
func should_skip_intro() -> bool:
	return intro_seen and skip_intro

func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(0, volume <= 0.0)
	if OS.has_feature("pc") and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
