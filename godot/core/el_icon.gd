class_name ElIcon
extends Control
## Ícone de elemento desenhado em vetor (fogo, água, ar, terra, luz, trevas).

@export var el := "fogo"
@export var ring := true

func _draw() -> void:
	var s: float = min(size.x, size.y)
	var c := size / 2
	var col: Color = Data.ELC.get(el, Color.WHITE)
	if ring:
		draw_circle(c, s * 0.5, Color(col.r * 0.25, col.g * 0.25, col.b * 0.3, 0.95))
		draw_arc(c, s * 0.47, 0, TAU, 32, col, max(1.5, s * 0.07), true)
	var k := s / 24.0 * (0.72 if ring else 1.0)
	var o := c - Vector2(12, 12) * k
	var P := func(x, y): return o + Vector2(x, y) * k
	match el:
		"fogo":
			var pts := PackedVector2Array()
			for a in [[12, 2], [15.5, 7], [18.5, 11], [18.5, 15], [16.5, 19.5], [12, 21.5], [7.5, 19.5], [5.5, 15], [6.8, 10.5], [8.7, 7.6], [9.6, 11], [11, 12.2], [11, 7.5]]:
				pts.append(P.call(a[0], a[1]))
			draw_colored_polygon(pts, col)
		"agua":
			var pts := PackedVector2Array()
			pts.append(P.call(12, 2.5))
			for i in 13:
				var a := PI * (i / 12.0)
				pts.append(P.call(12 + cos(a) * 7.0, 15 + sin(a) * 7.0))
			pts.append(P.call(5, 15))
			draw_colored_polygon(pts, col)
		"ar":
			for y in [8.0, 13.0, 18.0]:
				var pts := PackedVector2Array()
				for i in 9:
					var x := 3.0 + i * 2.2
					pts.append(P.call(x, y + sin(i * 0.9) * 1.4))
				draw_polyline(pts, col, 2.4 * k, true)
		"terra":
			draw_colored_polygon(PackedVector2Array([P.call(1.5, 20.5), P.call(8.5, 7), P.call(12.7, 13.2), P.call(16, 9), P.call(22.5, 20.5)]), col)
		"luz":
			var pts := PackedVector2Array()
			for i in 8:
				var a := i * PI / 4.0 - PI / 2
				var r := 9.5 if i % 2 == 0 else 3.2
				pts.append(P.call(12 + cos(a) * r, 11 + sin(a) * r))
			draw_colored_polygon(pts, col)
		"trevas":
			draw_circle(P.call(11, 12), 9.0 * k, col)
			draw_circle(P.call(15.5, 9), 7.6 * k, Color(col.r * 0.25, col.g * 0.25, col.b * 0.3, 1) if ring else Color(0, 0, 0, 0))
