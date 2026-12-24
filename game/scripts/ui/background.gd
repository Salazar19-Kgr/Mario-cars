extends Control
## Fondo animado: horizonte, pista en perspectiva y estelas de velocidad.

var t := 0.0
var intensity := 1.0

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	var horizon := h * 0.62
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.016, 0.035))
	if intensity <= 0.0:
		return
	for i in 12:
		var a := (1.0 - i / 12.0) * 0.035 * intensity
		draw_rect(Rect2(0, horizon - i * 14.0, w, 14.0), Color(0.15, 0.35, 0.9, a))
	for i in range(-9, 10):
		draw_line(Vector2(w * 0.5 + i * 18.0, horizon), Vector2(w * 0.5 + i * w * 0.16, h), Color(0.1, 0.75, 1.0, 0.22 * intensity), 2.0, true)
	for i in 12:
		var k := fmod(i / 12.0 + t * 0.22, 1.0)
		var y := horizon + (h - horizon) * k * k
		draw_line(Vector2(0, y), Vector2(w, y), Color(0.55, 0.25, 1.0, 0.45 * k * intensity), 1.0 + 2.0 * k)
	for i in 34:
		var x := fmod(i * 397.0 + t * (240.0 + (i % 5) * 110.0), w + 240.0) - 120.0
		var y := fmod(i * 131.0, horizon - 30.0)
		draw_line(Vector2(x, y), Vector2(x + 30.0 + (i % 4) * 22.0, y), Color(0.6, 0.9, 1.0, 0.16 * intensity), 2.0)
