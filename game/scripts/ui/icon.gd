extends Control
## Iconos propios dibujados con líneas.

var kind := ""
var color := Color(0.9, 0.93, 0.95)

func _init(name := "", side := 62.0) -> void:
	kind = name
	custom_minimum_size = Vector2(side, side)
	size_flags_horizontal = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE

func _line(points: Array, width := 4.0) -> void:
	draw_polyline(PackedVector2Array(points), color, width, true)

func _ring(c: Vector2, r: float, from := 0.0, to := TAU) -> void:
	draw_arc(c, r, from, to, 40, color, 4.0, true)

func _helmet(c: Vector2, r: float) -> void:
	_ring(c, r, PI * 0.75, TAU + PI * 0.25)
	_line([c + Vector2.from_angle(PI * 0.75) * r, c + Vector2.from_angle(PI * 0.25) * r])
	_line([c + Vector2(-r * 0.2, -r * 0.15), c + Vector2(r, -r * 0.15)])
	_line([c + Vector2(-r * 0.2, -r * 0.15), c + Vector2(r * 0.05, r * 0.35), c + Vector2(r * 0.9, r * 0.35)])

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, size / 64.0)
	match kind:
		"one":
			_helmet(Vector2(32, 32), 22)
		"two":
			_helmet(Vector2(20, 26), 15)
			_helmet(Vector2(44, 42), 15)
		"story":
			_line([Vector2(32, 16), Vector2(8, 10), Vector2(8, 48), Vector2(32, 54), Vector2(56, 48), Vector2(56, 10), Vector2(32, 16), Vector2(32, 54)])
		"pilot":
			_ring(Vector2(32, 20), 12)
			_ring(Vector2(32, 58), 22, PI, TAU)
		"gear":
			_ring(Vector2(32, 32), 9)
			_ring(Vector2(32, 32), 19)
			for i in 8:
				var d := Vector2.from_angle(TAU * i / 8)
				draw_line(Vector2(32, 32) + d * 19, Vector2(32, 32) + d * 28, color, 7.0, true)
		"controls":
			_ring(Vector2(19, 32), 14)
			draw_circle(Vector2(19, 32), 5, color)
			_ring(Vector2(48, 20), 9)
			_ring(Vector2(48, 45), 9)
		"graphics":
			_line([Vector2(4, 52), Vector2(24, 18), Vector2(36, 38), Vector2(44, 28), Vector2(60, 52), Vector2(4, 52)])
		"fps":
			_ring(Vector2(32, 40), 26, PI, TAU)
			_line([Vector2(32, 40), Vector2(46, 24)], 5.0)
			_line([Vector2(6, 50), Vector2(58, 50)])
		"volume":
			_line([Vector2(8, 24), Vector2(20, 24), Vector2(34, 12), Vector2(34, 52), Vector2(20, 40), Vector2(8, 40), Vector2(8, 24)])
			_ring(Vector2(34, 32), 14, -0.8, 0.8)
			_ring(Vector2(34, 32), 23, -0.8, 0.8)
		"sync":
			_ring(Vector2(32, 32), 20, 0.3, PI - 0.3)
			_ring(Vector2(32, 32), 20, PI + 0.3, TAU - 0.3)
			_line([Vector2(52, 20), Vector2(51, 27), Vector2(44, 26)])
			_line([Vector2(12, 44), Vector2(13, 37), Vector2(20, 38)])
		"screen":
			for c in [[Vector2(8, 24), Vector2(8, 12), Vector2(22, 12)], [Vector2(42, 12), Vector2(56, 12), Vector2(56, 24)], [Vector2(56, 40), Vector2(56, 52), Vector2(42, 52)], [Vector2(22, 52), Vector2(8, 52), Vector2(8, 40)]]:
				_line(c)
		"skip":
			_line([Vector2(10, 14), Vector2(30, 32), Vector2(10, 50), Vector2(10, 14)])
			_line([Vector2(32, 14), Vector2(52, 32), Vector2(32, 50), Vector2(32, 14)])
			_line([Vector2(56, 14), Vector2(56, 50)])
