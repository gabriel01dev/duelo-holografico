extends RefCounted
## Peças low-poly do personagem feitas em código (cabelos, chapéus, acessórios de rosto e de costas).
## As coordenadas são do modelo em repouso (cabeça ≈ y 1.2 a 2.2, rosto virado para +z);
## cada peça é presa a um osso com BoneAttachment3D e acompanha as animações.

const HEAD := Vector3(0, 1.2414, 0)    # origem do osso "head" no repouso
const CHEST := Vector3(0, 0.9726, 0)   # origem do osso "chest"

## Gerador de malha com sombreamento chapado (cada triângulo com a própria normal) e cor por vértice.
class G:
	var st := SurfaceTool.new()
	var n := 0
	var off := Vector3.ZERO

	func _init(o: Vector3 = Vector3.ZERO) -> void:
		off = o
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		var nr := (b - a).cross(c - a)
		if nr.length_squared() < 1e-12:
			return
		nr = nr.normalized()
		for p in [a, b, c]:
			st.set_color(col)
			st.set_normal(nr)
			st.add_vertex(p - off)
		n += 1

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
		tri(a, b, c, col)
		tri(a, c, d, col)

	## elipsoide (ou parte dele, entre as latitudes la0 e la1 em graus), girado por bs
	func ellip(c: Vector3, r: Vector3, col: Color, seg := 10, rings := 6, la0 := -90.0, la1 := 90.0, bs := Basis(), bump := 0.0, seed := 0, cut := Callable()) -> void:
		var pts := []
		for i in rings + 1:
			var la := deg_to_rad(lerpf(la0, la1, float(i) / rings))
			var row := []
			for j in seg:
				var lo := TAU * j / seg
				var v := Vector3(cos(la) * sin(lo) * r.x, sin(la) * r.y, cos(la) * cos(lo) * r.z)
				if bump > 0.0 and absf(la) < 1.5:
					var h := sin(float(i * 7 + j * 13 + seed) * 12.9898) * 43758.5453
					v *= 1.0 + bump * (h - floorf(h) - 0.5)
				row.append(c + bs * v)
			pts.append(row)
		for i in rings:
			for j in seg:
				var j2 := (j + 1) % seg
				if cut.is_valid() and cut.call((pts[i][j] + pts[i][j2] + pts[i + 1][j2] + pts[i + 1][j]) / 4.0):
					continue
				quad(pts[i][j], pts[i][j2], pts[i + 1][j2], pts[i + 1][j], col)

	## cilindro / cone de a até b (raios ra e rb)
	func tube(a: Vector3, b: Vector3, ra: float, rb: float, col: Color, sides := 6, caps := true) -> void:
		var ax := (b - a).normalized()
		var up := Vector3.UP if absf(ax.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
		var u := ax.cross(up).normalized()
		var w := ax.cross(u).normalized()
		var A := []
		var B := []
		for i in sides:
			var t := TAU * i / sides
			var d := u * cos(t) + w * sin(t)
			A.append(a + d * ra)
			B.append(b + d * rb)
		for i in sides:
			var i2 := (i + 1) % sides
			quad(A[i], A[i2], B[i2], B[i], col)
			if caps:
				tri(a, A[i2], A[i], col)
				if rb > 0.001:
					tri(b, B[i], B[i2], col)

	## caixa centrada em c, com tamanho s e rotação bs
	func box(c: Vector3, s: Vector3, col: Color, bs := Basis()) -> void:
		var h := s / 2.0
		var P := []
		for k in 8:
			P.append(c + bs * Vector3(h.x * (1 if k & 1 else -1), h.y * (1 if k & 2 else -1), h.z * (1 if k & 4 else -1)))
		for f in [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]:
			quad(P[f[0]], P[f[1]], P[f[2]], P[f[3]], col)

	## anel (toro de seção quadrada) no plano perpendicular a nrm
	func ring(c: Vector3, r: float, th: float, col: Color, nrm := Vector3.UP, seg := 14, a0 := 0.0, a1 := TAU, depth := -1.0) -> void:
		var up := Vector3.FORWARD if absf(nrm.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
		var u := nrm.cross(up).normalized()
		var w := nrm.cross(u).normalized()
		var d := th if depth < 0 else depth
		for i in seg:
			var t0 := lerpf(a0, a1, float(i) / seg)
			var t1 := lerpf(a0, a1, float(i + 1) / seg)
			var e0 := u * cos(t0) + w * sin(t0)
			var e1 := u * cos(t1) + w * sin(t1)
			var o0 := c + e0 * (r + th / 2)
			var o1 := c + e1 * (r + th / 2)
			var i0 := c + e0 * (r - th / 2)
			var i1 := c + e1 * (r - th / 2)
			var dz := nrm * d / 2
			quad(o0 + dz, o1 + dz, i1 + dz, i0 + dz, col)
			quad(i0 - dz, i1 - dz, o1 - dz, o0 - dz, col)
			quad(o0 - dz, o1 - dz, o1 + dz, o0 + dz, col)
			quad(i0 + dz, i1 + dz, i1 - dz, i0 - dz, col)

	## faixa curva em volta da cabeça (parte de um cilindro vertical), ângulos a partir da frente (+z)
	func band(c: Vector3, r: float, y0: float, y1: float, col: Color, a0 := -PI, a1 := PI, seg := 16, th := 0.03, rb := -1.0) -> void:
		var r0 := r if rb < 0 else rb
		for i in seg:
			var t0 := lerpf(a0, a1, float(i) / seg)
			var t1 := lerpf(a0, a1, float(i + 1) / seg)
			var d0 := Vector3(sin(t0), 0, cos(t0))
			var d1 := Vector3(sin(t1), 0, cos(t1))
			var Y0 := Vector3(0, y0, 0)
			var Y1 := Vector3(0, y1, 0)
			var o0 := [c + d0 * r0 + Y0, c + d1 * r0 + Y0, c + d1 * r + Y1, c + d0 * r + Y1]
			var i0 := [c + d0 * (r0 - th) + Y0, c + d1 * (r0 - th) + Y0, c + d1 * (r - th) + Y1, c + d0 * (r - th) + Y1]
			quad(o0[0], o0[1], o0[2], o0[3], col)
			quad(i0[1], i0[0], i0[3], i0[2], col)
			quad(o0[3], o0[2], i0[2], i0[3], col)
			quad(i0[0], i0[1], o0[1], o0[0], col)

	func mesh() -> ArrayMesh:
		return st.commit() if n > 0 else null

static var _vmat: StandardMaterial3D
static var _hmat := {}

## material de cor por vértice (com brilho opcional para peças holográficas)
static func vmat() -> StandardMaterial3D:
	if _vmat == null:
		_vmat = StandardMaterial3D.new()
		_vmat.vertex_color_use_as_albedo = true
		_vmat.vertex_color_is_srgb = true
		_vmat.roughness = 0.8
	return _vmat

static func holo(c: Color) -> StandardMaterial3D:
	var k := c.to_html()
	if not _hmat.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(c.r, c.g, c.b, 0.55)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 1.6
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_hmat[k] = m
	return _hmat[k]

static func _dk(c: Color, f: float) -> Color:
	return Color(c.r * f, c.g * f, c.b * f, 1)

# ================= cabelos =================
## calota de cabelo curto (rente à cabeça), base dos penteados feitos em código
static func _cap(g: G, col: Color, grow := 0.0) -> void:
	g.ellip(Vector3(0, 1.7, -0.03), Vector3(0.575, 0.46, 0.565) * (1.0 + grow), col, 14, 9, -62.0, 90.0, Basis(Vector3.RIGHT, deg_to_rad(-12)), 0.0, 0,
		func(p: Vector3): return p.z > 0.28 and p.y < 1.86 - absf(p.x) * 0.2)

## devolve [malha, material] das peças de cabelo do estilo; skin = cor da pele (para a calota da careca)
static func hair(style: String, col: Color, skin: Color) -> Array:
	var g := G.new(HEAD)
	var d := _dk(col, 0.82)
	match style:
		"buzz":
			_cap(g, col)
		"mohawk":
			for i in 7:
				var t := float(i) / 6.0
				var a := deg_to_rad(lerpf(62.0, 205.0, t))
				var base := Vector3(0, 1.72 + sin(a) * 0.38, -0.03 + cos(a) * 0.54)
				var out := Vector3(0, sin(a), cos(a)).normalized()
				var h := 0.3 - absf(t - 0.35) * 0.18
				g.box(base + out * h * 0.45, Vector3(0.16, h, 0.22), col if i % 2 == 0 else d, Basis(Vector3.RIGHT, -a + PI / 2))
		"afro":
			g.ellip(Vector3(0, 1.98, -0.12), Vector3(0.7, 0.52, 0.66), col, 16, 8, -40, 90, Basis(), 0.05, 1)
			var S := [[Vector3(-0.3, 2.28, 0.05), 0.2], [Vector3(0.32, 2.26, -0.05), 0.2], [Vector3(0, 2.36, -0.25), 0.22], [Vector3(-0.55, 1.98, -0.25), 0.2], [Vector3(0.56, 2.0, -0.2), 0.2], [Vector3(0, 2.0, -0.7), 0.22]]
			for i in S.size():
				g.ellip(S[i][0], Vector3.ONE * S[i][1], d if i % 2 else col, 8, 4, -90, 90, Basis(), 0.06, i)
		"bun":
			_cap(g, col)
			g.ellip(Vector3(0, 2.16, -0.36), Vector3(0.23, 0.21, 0.23), d, 10, 6, -90, 90, Basis(), 0.06, 3)
		"pony":
			_cap(g, col)
			var P := [[Vector3(0, 1.92, -0.6), 0.14], [Vector3(0, 1.72, -0.72), 0.15], [Vector3(0, 1.5, -0.74), 0.13], [Vector3(0, 1.32, -0.7), 0.1], [Vector3(0, 1.18, -0.64), 0.06]]
			for i in P.size():
				g.ellip(P[i][0], Vector3(1, 1.3, 1) * P[i][1], col if i % 2 == 0 else d, 8, 5)
		"pigtails":
			_cap(g, col)
			for s in [-1, 1]:
				g.ellip(Vector3(s * 0.6, 1.78, -0.2), Vector3(0.15, 0.13, 0.15), d, 8, 5)
				g.ellip(Vector3(s * 0.7, 1.58, -0.22), Vector3(0.14, 0.17, 0.14), col, 8, 5)
				g.ellip(Vector3(s * 0.72, 1.38, -0.22), Vector3(0.1, 0.13, 0.1), d, 8, 5)
		"spiky":
			_cap(g, col)
			var sp := [[0, 70], [-22, 40], [22, 40], [-40, 10], [40, 10], [0, 20], [-14, -20], [14, -20], [0, -50], [-30, -45], [30, -45]]
			for i in sp.size():
				var yaw := deg_to_rad(float(sp[i][0]))
				var pit := deg_to_rad(float(sp[i][1]))
				var dir := Vector3(sin(yaw) * cos(pit) * 0.9, 0.75 + 0.25 * cos(pit), cos(yaw) * cos(pit) * 0.25 - sin(pit) * 0.6).normalized()
				var base := Vector3(0, 1.76, -0.05) + dir * 0.4
				g.tube(base, base + dir * 0.34, 0.13, 0.0, col if i % 2 else d, 5)
		"curly":
			_cap(g, col, 0.03)
			for i in 16:
				var a := TAU * i / 16.0
				var y := 1.95 + 0.18 * sin(i * 2.3)
				var p := Vector3(sin(a) * 0.5, y, cos(a) * 0.47 - 0.04)
				if p.z > 0.25 and y < 2.05:
					p.y = 2.08
				g.ellip(p, Vector3.ONE * 0.16, col if i % 2 else d, 7, 4, -90, 90, Basis(), 0.15, i)
	return [g.mesh(), vmat()]

# ================= chapéus feitos em código =================
static func hat(kind: String, cloth: Color, hair_c: Color) -> Array:
	var g := G.new(HEAD)
	var out := []
	match kind:
		"cap":
			var c := cloth
			g.ellip(Vector3(0, 1.84, -0.04), Vector3(0.62, 0.44, 0.61), c, 16, 6, -4, 90, Basis(Vector3.RIGHT, deg_to_rad(-8)))
			# aba
			for i in 10:
				var a0 := lerpf(-1.2, 1.2, i / 10.0)
				var a1 := lerpf(-1.2, 1.2, (i + 1) / 10.0)
				var p0 := Vector3(sin(a0) * 0.6, 1.9, cos(a0) * 0.56)
				var p1 := Vector3(sin(a1) * 0.6, 1.9, cos(a1) * 0.56)
				var q0 := Vector3(sin(a0) * 0.68, 1.8, cos(a0) * 0.98)
				var q1 := Vector3(sin(a1) * 0.68, 1.8, cos(a1) * 0.98)
				var tk := Vector3(0, 0.035, 0)
				g.quad(p0 + tk, p1 + tk, q1 + tk, q0 + tk, _dk(c, 0.85))
				g.quad(q0, q1, p1, p0, _dk(c, 0.55))
				g.quad(q0, q0 + tk, q1 + tk, q1, _dk(c, 0.7))
			g.ellip(Vector3(0, 2.27, -0.02), Vector3(0.06, 0.04, 0.06), _dk(c, 0.7), 6, 3)
		"beanie":
			var c := cloth
			g.ellip(Vector3(0, 1.86, -0.04), Vector3(0.62, 0.5, 0.61), c, 16, 6, -4, 90, Basis(Vector3.RIGHT, deg_to_rad(-8)))
			g.band(Vector3(0, 0, -0.04), 0.655, 1.8, 1.98, _dk(c, 0.88), -PI, PI, 20, 0.1)
			g.ellip(Vector3(0, 2.42, -0.08), Vector3(0.15, 0.14, 0.15), Color("#f5f5f5"), 8, 5, -90, 90, Basis(), 0.25, 4)
		"crown":
			var gold := Color("#f4c542")
			g.band(Vector3(0, 0, -0.05), 0.44, 2.02, 2.15, gold, -PI, PI, 16, 0.05)
			for i in 8:
				var a := TAU * i / 8.0
				var p := Vector3(sin(a) * 0.42, 2.15, cos(a) * 0.42 - 0.05)
				g.tube(p, p + Vector3(0, 0.16, 0), 0.065, 0.0, gold, 4)
			for i in 4:
				var a := TAU * i / 4.0
				g.ellip(Vector3(sin(a) * 0.45, 2.085, cos(a) * 0.45 - 0.05), Vector3.ONE * 0.04, [Color("#e74c3c"), Color("#3498db"), Color("#2ecc71"), Color("#9b59b6")][i], 6, 3)
		"cat":
			for s in [-1, 1]:
				var bs := Basis(Vector3.BACK, deg_to_rad(-18 * s))
				var base := Vector3(s * 0.33, 2.02, -0.02)
				var tip := base + bs * Vector3(0, 0.36, 0)
				var a := base + bs * Vector3(-0.15, 0, 0)
				var b := base + bs * Vector3(0.15, 0, 0)
				var zf := Vector3(0, 0, 0.06)
				g.tri(a + zf, b + zf, tip, hair_c)
				g.tri(b - zf, a - zf, tip, _dk(hair_c, 0.8))
				g.quad(a - zf, b - zf, b + zf, a + zf, hair_c)
				g.tri(a.lerp(b, 0.2) + zf * 1.2, a.lerp(b, 0.8) + zf * 1.2, base.lerp(tip, 0.7) + zf * 0.6, Color("#ff9fc3"))
		"horns":
			var iv := Color("#efe3c8")
			for s in [-1, 1]:
				var p := [Vector3(s * 0.3, 1.98, 0.12), Vector3(s * 0.5, 2.14, 0.1), Vector3(s * 0.6, 2.34, 0.02), Vector3(s * 0.58, 2.5, -0.08)]
				var r := [0.12, 0.09, 0.06, 0.0]
				for i in 3:
					g.tube(p[i], p[i + 1], r[i], r[i + 1], iv if i < 2 else Color("#c9b48f"), 6)
		"halo":
			var h := G.new(HEAD)
			h.ring(Vector3(0, 2.5, -0.05), 0.32, 0.06, Color.WHITE, Vector3(0, 1, -0.15).normalized(), 18)
			out.append([h.mesh(), holo(Color("#ffe066"))])
	if g.n > 0:
		out.append([g.mesh(), vmat()])
	return out

# ================= acessórios de rosto =================
static func face_acc(kind: String, cloth: Color, hair_c: Color) -> Array:
	var g := G.new(HEAD)
	var out := []
	var fr := Color("#2b2b33")
	match kind:
		"glasses":
			for s in [-1, 1]:
				g.ring(Vector3(s * 0.19, 1.6, 0.53), 0.11, 0.035, fr, Vector3(0, 0, 1), 12)
				g.tube(Vector3(s * 0.3, 1.62, 0.52), Vector3(s * 0.55, 1.64, 0.05), 0.018, 0.018, fr, 4)
			g.tube(Vector3(-0.08, 1.62, 0.54), Vector3(0.08, 1.62, 0.54), 0.018, 0.018, fr, 4)
			var l := G.new(HEAD)
			for s in [-1, 1]:
				l.ellip(Vector3(s * 0.19, 1.6, 0.535), Vector3(0.095, 0.095, 0.01), Color.WHITE, 10, 2)
			out.append([l.mesh(), holo(Color("#bfe9ff"))])
		"shades":
			for s in [-1, 1]:
				g.box(Vector3(s * 0.19, 1.6, 0.545), Vector3(0.24, 0.15, 0.04), Color("#121218"), Basis(Vector3.UP, deg_to_rad(8 * s)))
				g.tube(Vector3(s * 0.31, 1.63, 0.52), Vector3(s * 0.55, 1.64, 0.05), 0.02, 0.02, fr, 4)
			g.box(Vector3(0, 1.64, 0.56), Vector3(0.14, 0.03, 0.03), Color("#121218"))
		"visor":
			var v := G.new(HEAD)
			v.band(Vector3(0, 0, -0.02), 0.6, 1.53, 1.69, Color.WHITE, -1.25, 1.25, 14, 0.02)
			out.append([v.mesh(), holo(Color("#3fe0ff"))])
			g.band(Vector3(0, 0, -0.02), 0.605, 1.69, 1.72, Color("#2a2f45"), -1.3, 1.3, 14, 0.03)
		"patch":
			g.box(Vector3(0.19, 1.6, 0.53), Vector3(0.2, 0.17, 0.04), Color("#141414"))
			g.band(Vector3(0, 0, -0.02), 0.575, 1.66, 1.70, Color("#141414"), -PI, PI, 18, 0.02)
		"bandana":
			var c := cloth
			g.band(Vector3(0, 0, -0.02), 0.57, 1.24, 1.5, c, -1.5, 1.5, 18, 0.03, 0.49)
			g.tri(Vector3(-0.14, 1.26, 0.52), Vector3(0.14, 1.26, 0.52), Vector3(0, 1.08, 0.47), _dk(c, 0.85))
		"phones":
			var c := Color("#2d3142")
			g.ring(Vector3(0, 1.62, -0.02), 0.6, 0.06, c, Vector3(0, 0, 1), 16, -PI / 2 + 0.25, PI / 2 - 0.25, 0.09)
			for s in [-1, 1]:
				g.tube(Vector3(s * 0.55, 1.58, -0.02), Vector3(s * 0.66, 1.58, -0.02), 0.15, 0.15, c, 10)
				g.tube(Vector3(s * 0.66, 1.58, -0.02), Vector3(s * 0.68, 1.58, -0.02), 0.11, 0.11, cloth, 10)
		"stache":
			var h := _dk(hair_c, 0.9)
			for s in [-1, 1]:
				g.tube(Vector3(s * 0.02, 1.43, 0.6), Vector3(s * 0.13, 1.41, 0.57), 0.045, 0.04, h, 6)
				g.tube(Vector3(s * 0.13, 1.41, 0.57), Vector3(s * 0.22, 1.45, 0.52), 0.04, 0.0, h, 6)
	if g.n > 0:
		out.append([g.mesh(), vmat()])
	return out

# ================= costas =================
static func back(kind: String, cloth: Color) -> Array:
	var g := G.new(CHEST)
	var out := []
	match kind:
		"bag":
			var c := Color("#9a6434")
			g.box(Vector3(0, 0.82, -0.44), Vector3(0.5, 0.52, 0.24), c)
			g.box(Vector3(0, 1.02, -0.44), Vector3(0.52, 0.16, 0.28), _dk(c, 0.78))
			g.box(Vector3(0, 0.7, -0.58), Vector3(0.32, 0.2, 0.06), _dk(c, 0.88))
			g.box(Vector3(0, 0.95, -0.6), Vector3(0.08, 0.1, 0.02), Color("#d9c27a"))
			for s in [-1, 1]:
				g.box(Vector3(s * 0.17, 0.85, 0.0), Vector3(0.06, 0.55, 0.06), Color("#3d2b1f"), Basis(Vector3.RIGHT, deg_to_rad(10)))
		"wings":
			var w := G.new(CHEST)
			var shp := [Vector2(0.45, 0.5), Vector2(0.95, 0.62), Vector2(1.08, 0.32), Vector2(0.9, 0.08), Vector2(0.98, -0.12), Vector2(0.72, -0.2), Vector2(0.72, -0.38), Vector2(0.4, -0.25), Vector2(0.18, -0.12)]
			for s in [-1, 1]:
				var r := Vector3(s * 0.12, 1.0, -0.4)
				var p := [r]
				for q in shp:
					p.append(r + Vector3(s * q.x, q.y, -0.18 * q.x))
				for i in range(1, p.size() - 1):
					w.tri(p[0], p[i], p[i + 1], Color.WHITE)
			out.append([w.mesh(), holo(Color("#7ae7ff"))])
		"jet":
			var m := Color("#6b7280")
			for s in [-1, 1]:
				g.tube(Vector3(s * 0.16, 1.15, -0.45), Vector3(s * 0.16, 0.6, -0.45), 0.13, 0.13, m, 8)
				g.tube(Vector3(s * 0.16, 0.6, -0.45), Vector3(s * 0.16, 0.5, -0.45), 0.1, 0.07, Color("#2d3142"), 8)
				g.ellip(Vector3(s * 0.16, 1.15, -0.45), Vector3(0.13, 0.08, 0.13), cloth, 8, 3, 0, 90)
			g.box(Vector3(0, 0.9, -0.38), Vector3(0.2, 0.4, 0.1), _dk(m, 0.7))
			var f := G.new(CHEST)
			for s in [-1, 1]:
				f.tube(Vector3(s * 0.16, 0.48, -0.45), Vector3(s * 0.16, 0.22, -0.45), 0.07, 0.0, Color.WHITE, 6)
			out.append([f.mesh(), holo(Color("#ff9a3c"))])
	if g.n > 0:
		out.append([g.mesh(), vmat()])
	return out
