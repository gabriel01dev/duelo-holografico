class_name MK
## Kit de malhas "hard-surface" (facetadas) geradas em código para as criaturas blindadas.
## Todas as peças usam normais por face (visual de armadura lapidada).

## Construtor que acumula triângulos e orienta cada um para fora a partir de um centro de referência.
class Build:
	var st := SurfaceTool.new()
	var n := 0
	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	## triângulo virado para longe de `c` (centro de referência)
	func tri(a: Vector3, b: Vector3, cc: Vector3, c: Vector3) -> void:
		var nn := (b - a).cross(cc - a)
		if nn.length_squared() < 1e-14:
			return
		nn = nn.normalized()
		if nn.dot((a + b + cc) / 3.0 - c) < 0.0:
			var t := b
			b = cc
			cc = t
			nn = -nn
		# Godot: face da frente em sentido horário visto de fora
		st.set_normal(nn)
		st.add_vertex(a)
		st.set_normal(nn)
		st.add_vertex(cc)
		st.set_normal(nn)
		st.add_vertex(b)
		n += 1
	func quad(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, c: Vector3) -> void:
		tri(a, b, cc, c)
		tri(a, cc, d, c)
	func mesh() -> ArrayMesh:
		return st.commit()

## Sólido de revolução em torno de Y. prof = [Vector2(raio, y)...] de baixo para cima.
## sx/sz achatam; `off` desloca cada anel em Z (para formas curvadas como pescoços).
static func lathe(prof: Array, segs: int = 8, sx: float = 1.0, sz: float = 1.0, off: Array = [], rot0: float = 0.0) -> ArrayMesh:
	var B := Build.new()
	var rings := []
	for i in prof.size():
		var p: Vector2 = prof[i]
		var oz: float = off[i] if i < off.size() else 0.0
		var ring := []
		for s in segs:
			var a := rot0 + TAU * s / segs
			ring.append(Vector3(cos(a) * p.x * sx, p.y, sin(a) * p.x * sz + oz))
		rings.append(ring)
	for i in prof.size() - 1:
		var pa: Vector2 = prof[i]
		var pb: Vector2 = prof[i + 1]
		var oza: float = off[i] if i < off.size() else 0.0
		var ozb: float = off[i + 1] if i + 1 < off.size() else 0.0
		var c := Vector3(0, (pa.y + pb.y) * 0.5, (oza + ozb) * 0.5)
		for s in segs:
			var s2 := (s + 1) % segs
			var a0: Vector3 = rings[i][s]
			var a1: Vector3 = rings[i][s2]
			var b0: Vector3 = rings[i + 1][s]
			var b1: Vector3 = rings[i + 1][s2]
			if pa.x < 0.0005:
				B.tri(a0, b1, b0, c - Vector3(0, 0.001, 0))
			elif pb.x < 0.0005:
				B.tri(a0, a1, b0, c + Vector3(0, 0.001, 0))
			else:
				B.quad(a0, a1, b1, b0, c)
	# tampas
	var f: Vector2 = prof[0]
	var l: Vector2 = prof[prof.size() - 1]
	if f.x > 0.0005:
		var cf := Vector3(0, f.y, off[0] if off.size() > 0 else 0.0)
		for s in segs:
			B.tri(cf, rings[0][s], rings[0][(s + 1) % segs], cf + Vector3(0, 1, 0))
	if l.x > 0.0005:
		var li := prof.size() - 1
		var cl := Vector3(0, l.y, off[li] if li < off.size() else 0.0)
		for s in segs:
			B.tri(cl, rings[li][s], rings[li][(s + 1) % segs], cl - Vector3(0, 1, 0))
	return B.mesh()

## Elipsoide lapidado (gema). u = lados, v = faixas.
static func gem(rx: float, ry: float, rz: float, u: int = 8, v: int = 4) -> ArrayMesh:
	var prof := []
	for i in v + 1:
		var a := -PI / 2 + PI * i / v
		prof.append(Vector2(cos(a), sin(a) * ry))
	return lathe(prof, u, rx, rz)

## Chifre / garra / espinho: cone curvo do ponto (0,0,0) na direção `dir`, curvando para `bend`.
static func horn(length: float, r0: float, dir: Vector3 = Vector3.UP, bend: Vector3 = Vector3.ZERO, segs: int = 5, rings: int = 6, flat: float = 1.0) -> ArrayMesh:
	var B := Build.new()
	dir = dir.normalized()
	var p0 := Vector3.ZERO
	var p2 := dir * length + bend
	var p1 := dir * length * 0.55
	var pts := []
	for i in rings + 1:
		var t := float(i) / rings
		pts.append(p0.lerp(p1, t).lerp(p1.lerp(p2, t), t))
	var ringv := []
	for i in rings + 1:
		var t := float(i) / rings
		var tg: Vector3 = (pts[mini(i + 1, rings)] - pts[maxi(i - 1, 0)]).normalized()
		var side := tg.cross(Vector3.FORWARD if absf(tg.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
		var up := side.cross(tg).normalized()
		var r := r0 * pow(1.0 - t, 0.85)
		var ring := []
		for s in segs:
			var a := TAU * s / segs
			ring.append(pts[i] + (side * cos(a) * flat + up * sin(a)) * r)
		ringv.append(ring)
	for i in rings:
		var c: Vector3 = (pts[i] + pts[i + 1]) * 0.5
		for s in segs:
			var s2 := (s + 1) % segs
			if i == rings - 1:
				B.tri(ringv[i][s], ringv[i][s2], pts[rings], c)
			else:
				B.quad(ringv[i][s], ringv[i][s2], ringv[i + 1][s2], ringv[i + 1][s], c)
	for s in segs:
		B.tri(pts[0], ringv[0][s], ringv[0][(s + 1) % segs], pts[0] + dir * 0.01)
	return B.mesh()

## Placa / lâmina: polígono 2D (XY) extrudado em Z com chanfro na borda.
static func blade(poly: PackedVector2Array, thick: float = 0.04, bevel: float = 0.35) -> ArrayMesh:
	var B := Build.new()
	var idx := Geometry2D.triangulate_polygon(poly)
	if idx.is_empty():
		poly.reverse()
		idx = Geometry2D.triangulate_polygon(poly)
	var cen := Vector2.ZERO
	for p in poly:
		cen += p
	cen /= poly.size()
	var inner := PackedVector2Array()
	for p in poly:
		inner.append(cen + (p - cen) * (1.0 - bevel * 0.25))
	var h := thick * 0.5
	var c3 := Vector3(cen.x, cen.y, 0)
	# faces (miolo menor = chanfro)
	for k in range(0, idx.size(), 3):
		var a := inner[idx[k]]
		var b := inner[idx[k + 1]]
		var d := inner[idx[k + 2]]
		B.tri(Vector3(a.x, a.y, h), Vector3(b.x, b.y, h), Vector3(d.x, d.y, h), Vector3(a.x, a.y, -1))
		B.tri(Vector3(a.x, a.y, -h), Vector3(b.x, b.y, -h), Vector3(d.x, d.y, -h), Vector3(a.x, a.y, 1))
	var m := poly.size()
	for i in m:
		var j := (i + 1) % m
		var o0 := Vector3(poly[i].x, poly[i].y, 0)
		var o1 := Vector3(poly[j].x, poly[j].y, 0)
		var f0 := Vector3(inner[i].x, inner[i].y, h)
		var f1 := Vector3(inner[j].x, inner[j].y, h)
		var k0 := Vector3(inner[i].x, inner[i].y, -h)
		var k1 := Vector3(inner[j].x, inner[j].y, -h)
		B.quad(o0, o1, f1, f0, c3 - Vector3(0, 0, h * 4))
		B.quad(o0, o1, k1, k0, c3 + Vector3(0, 0, h * 4))
	return B.mesh()

## Caixa chanfrada (placas de armadura)
static func slab(w: float, h: float, d: float, ch: float = 0.25) -> ArrayMesh:
	var x := w * 0.5
	var y := h * 0.5
	var cx := x * ch
	var cy := y * ch
	var poly := PackedVector2Array([Vector2(-x + cx, -y), Vector2(x - cx, -y), Vector2(x, -y + cy), Vector2(x, y - cy), Vector2(x - cx, y), Vector2(-x + cx, y), Vector2(-x, y - cy), Vector2(-x, -y + cy)])
	return blade(poly, d, 0.5)

## Anel facetado (aros dourados nas juntas)
static func ring(r: float, tube: float, segs: int = 10, sides: int = 4) -> ArrayMesh:
	var B := Build.new()
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var c0 := Vector3(cos(a0) * r, 0, sin(a0) * r)
		var c1 := Vector3(cos(a1) * r, 0, sin(a1) * r)
		for s in sides:
			var b0 := TAU * s / sides + PI / sides
			var b1 := TAU * (s + 1) / sides + PI / sides
			var p00 := c0 + (c0.normalized() * cos(b0) + Vector3.UP * sin(b0)) * tube
			var p01 := c0 + (c0.normalized() * cos(b1) + Vector3.UP * sin(b1)) * tube
			var p10 := c1 + (c1.normalized() * cos(b0) + Vector3.UP * sin(b0)) * tube
			var p11 := c1 + (c1.normalized() * cos(b1) + Vector3.UP * sin(b1)) * tube
			B.quad(p00, p10, p11, p01, (c0 + c1) * 0.5)
	return B.mesh()

## Membrana de asa: leque entre "dedos" (lista de pontas a partir da origem)
static func membrane(tips: Array, thick: float = 0.015) -> ArrayMesh:
	var B := Build.new()
	for i in tips.size() - 1:
		var a: Vector3 = tips[i]
		var b: Vector3 = tips[i + 1]
		var mid := (a + b) * 0.5 * 0.72
		var up := Vector3(0, 0, thick)
		B.tri(Vector3.ZERO + up, a + up, mid + up, Vector3(0, 0, -1))
		B.tri(Vector3.ZERO + up, mid + up, b + up, Vector3(0, 0, -1))
		B.tri(Vector3.ZERO - up, a - up, mid - up, Vector3(0, 0, 1))
		B.tri(Vector3.ZERO - up, mid - up, b - up, Vector3(0, 0, 1))
	return B.mesh()
