class_name Emblem
extends RefCounted
## Emblema original de KRYTON: hexágono de energía con una K angular.

static func draw(ci: CanvasItem, center: Vector2, radius: float, alpha: float, progress: float, spin: float) -> void:
	for i in range(6, 0, -1):
		ci.draw_circle(center, radius * (1.0 + i * 0.13), Color(0.1, 0.55, 1.0, 0.022 * alpha))
	var pts := PackedVector2Array()
	for i in 7:
		var ang := -PI / 2.0 + i * TAU / 6.0
		pts.append(center + Vector2(cos(ang), sin(ang)) * radius)
	var shown := clampf(progress, 0.0, 1.0) * 6.0
	for i in 6:
		if shown > i:
			var end := pts[i].lerp(pts[i + 1], minf(shown - i, 1.0))
			ci.draw_line(pts[i], end, Color(0.95, 0.2, 0.14, alpha), radius * 0.075, true)
	var k := clampf(progress * 1.6 - 0.6, 0.0, 1.0) * alpha
	if k > 0.0:
		var u := radius / 100.0
		_poly(ci, center, u, [Vector2(-42, -55), Vector2(-18, -55), Vector2(-18, 55), Vector2(-42, 55)], Color(0.92, 0.97, 1.0, k))
		_poly(ci, center, u, [Vector2(-10, -6), Vector2(30, -55), Vector2(56, -55), Vector2(8, 3)], Color(0.95, 0.2, 0.14, k))
		_poly(ci, center, u, [Vector2(-10, 6), Vector2(8, -3), Vector2(56, 55), Vector2(30, 55)], Color(1.0, 0.78, 0.1, k))
	for i in 3:
		var a0 := spin + i * TAU / 3.0
		ci.draw_arc(center, radius * 1.28, a0, a0 + 0.7, 16, Color(1.0, 0.78, 0.1, 0.7 * alpha), 3.0, true)

static func _poly(ci: CanvasItem, c: Vector2, u: float, src: Array, color: Color) -> void:
	var out := PackedVector2Array()
	for p: Vector2 in src:
		out.append(c + p * u)
	ci.draw_colored_polygon(out, color)
