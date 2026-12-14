class_name Icon
extends Control
## Ícones vetoriais simples da interface (desenhados, sem imagens).

@export var kind := "book"
@export var col := Color.WHITE
@export var line := 2.2

static func make(k: String, s: float = 28.0, c: Color = Color.WHITE) -> Icon:
	var i := Icon.new()
	i.kind = k
	i.col = c
	i.custom_minimum_size = Vector2(s, s)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i

func _draw() -> void:
	var s: float = min(size.x, size.y)
	var k := s / 24.0
	var o := (size - Vector2(s, s)) / 2
	var w := line * k
	var P := func(x, y): return o + Vector2(x, y) * k
	var poly := func(pts: Array, closed: bool = true):
		var a := PackedVector2Array()
		for p in pts:
			a.append(P.call(p[0], p[1]))
		if closed:
			a.append(a[0])
		draw_polyline(a, col, w, true)
	var fill := func(pts: Array, c: Color):
		var a := PackedVector2Array()
		for p in pts:
			a.append(P.call(p[0], p[1]))
		draw_colored_polygon(a, c)
	match kind:
		"book":
			poly.call([[4, 5.5], [8, 4.5], [12, 5.5], [12, 19.5], [8, 18.5], [4, 19.5]])
			poly.call([[20, 5.5], [16, 4.5], [12, 5.5], [12, 19.5], [16, 18.5], [20, 19.5]])
		"tower":
			poly.call([[7, 21], [7, 9], [5, 7], [5, 3], [8, 3], [8, 5], [10, 5], [10, 3], [14, 3], [14, 5], [16, 5], [16, 3], [19, 3], [19, 7], [17, 9], [17, 21]])
			poly.call([[10, 21], [10, 17], [14, 17], [14, 21]], false)
		"box":
			poly.call([[3, 9], [21, 9], [21, 20], [3, 20]])
			poly.call([[2, 5], [22, 5], [22, 9], [2, 9]])
			poly.call([[12, 5], [12, 20]], false)
		"palette":
			draw_arc(P.call(12, 12), 9 * k, 0, TAU, 32, col, w, true)
			for p in [[8, 9], [12, 7], [16, 9], [8, 14]]:
				draw_circle(P.call(p[0], p[1]), 1.6 * k, col)
		"bag":
			poly.call([[5, 9], [19, 9], [18, 21], [6, 21]])
			draw_arc(P.call(12, 9), 4 * k, PI, TAU, 16, col, w, true)
		"shield":
			poly.call([[12, 3], [20, 6], [19, 14], [12, 21], [5, 14], [4, 6]])
			fill.call([[12, 8], [13.3, 11], [16.5, 11.2], [14, 13.2], [14.8, 16.4], [12, 14.6], [9.2, 16.4], [10, 13.2], [7.5, 11.2], [10.7, 11]], col)
		"people":
			draw_arc(P.call(9, 8), 3.5 * k, 0, TAU, 20, col, w, true)
			draw_arc(P.call(9, 21), 7 * k, PI * 1.1, PI * 1.9, 16, col, w, true)
			draw_arc(P.call(17, 9), 2.8 * k, 0, TAU, 20, col, w, true)
			draw_arc(P.call(17, 20), 5.5 * k, PI * 1.2, PI * 1.85, 16, col, w, true)
		"gear":
			draw_arc(P.call(12, 12), 3 * k, 0, TAU, 20, col, w, true)
			for i in 8:
				var a := i * TAU / 8
				draw_line(P.call(12 + cos(a) * 6, 12 + sin(a) * 6), P.call(12 + cos(a) * 9.5, 12 + sin(a) * 9.5), col, w * 1.6, true)
			draw_arc(P.call(12, 12), 6.5 * k, 0, TAU, 24, col, w, true)
		"chat":
			poly.call([[4, 5], [20, 5], [20, 15], [11, 15], [7, 19], [7, 15], [4, 15]])
		"trophy":
			fill.call([[6, 3], [18, 3], [17, 10], [12, 14], [7, 10]], col)
			draw_rect(Rect2(P.call(10.5, 14), Vector2(3, 3) * k), col)
			draw_rect(Rect2(P.call(7, 17), Vector2(10, 3) * k), col)
		"bolt":
			fill.call([[13, 2], [4, 14], [11, 14], [10, 22], [19, 10], [12, 10]], col)
		"gem":
			fill.call([[7, 3], [17, 3], [21, 9], [12, 21], [3, 9]], col)
			poly.call([[3, 9], [21, 9]], false)
		"cards":
			fill.call([[4, 7], [12, 5], [15, 19], [7, 21]], col.darkened(0.25))
			fill.call([[11, 4], [20, 4], [20, 19], [11, 19]], col)
		"swords":
			draw_line(P.call(4, 3), P.call(17, 16), col, w * 1.3, true)
			draw_line(P.call(20, 3), P.call(7, 16), col, w * 1.3, true)
			draw_line(P.call(3, 18), P.call(9, 14), col, w * 1.6, true)
			draw_line(P.call(21, 18), P.call(15, 14), col, w * 1.6, true)
		"ticket":
			poly.call([[3, 7], [21, 7], [21, 10], [19.5, 12], [21, 14], [21, 17], [3, 17], [3, 14], [4.5, 12], [3, 10]])
			fill.call([[12, 9], [13, 11.2], [15.4, 11.4], [13.6, 12.9], [14.2, 15.2], [12, 14], [9.8, 15.2], [10.4, 12.9], [8.6, 11.4], [11, 11.2]], col)
		"target":
			for r in [9.0, 6.0, 3.0]:
				draw_arc(P.call(12, 12), r * k, 0, TAU, 32, col, w, true)
		"help":
			draw_arc(P.call(12, 12), 9.5 * k, 0, TAU, 32, col, w, true)
			draw_arc(P.call(12, 9.5), 3 * k, PI * 1.05, PI * 2.4, 16, col, w, true)
			draw_line(P.call(12, 13), P.call(12, 14.5), col, w, true)
			draw_circle(P.call(12, 17.5), 1.2 * k, col)
		"close":
			draw_line(P.call(6, 6), P.call(18, 18), col, w * 1.4, true)
			draw_line(P.call(18, 6), P.call(6, 18), col, w * 1.4, true)
		"play":
			fill.call([[7, 4], [20, 12], [7, 20]], col)
		"back":
			poly.call([[15, 4], [7, 12], [15, 20]], false)
		"star":
			var pts := []
			for i in 10:
				var a := i * PI / 5 - PI / 2
				var r := 9.5 if i % 2 == 0 else 4.0
				pts.append([12 + cos(a) * r, 12.5 + sin(a) * r])
			fill.call(pts, col)
		"sphere":
			draw_circle(P.call(12, 12), 9 * k, col)
			draw_rect(Rect2(P.call(3, 11), Vector2(18, 2) * k), Color(0, 0, 0, 0.5))
			draw_circle(P.call(12, 12), 3 * k, Color.WHITE)
		"lock":
			poly.call([[5, 11], [19, 11], [19, 21], [5, 21]])
			draw_arc(P.call(12, 11), 4.5 * k, PI, TAU, 16, col, w, true)
		"plus":
			draw_line(P.call(12, 5), P.call(12, 19), col, w * 1.6, true)
			draw_line(P.call(5, 12), P.call(19, 12), col, w * 1.6, true)
