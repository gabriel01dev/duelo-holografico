extends RefCounted
## Detalhes do cenário da Estação Prisma: fachadas com janelas, canos e ar-condicionado, contêineres,
## canteiros com árvores, varais de luz sobre os corredores, letreiros holográficos e marcas no chão.
## Quase tudo é só visual (sem colisão) e é juntado pelo _merge do mapa em poucas malhas.

static var _rng := RandomNumberGenerator.new()

static func build(m, parent: Node3D) -> void:
	_rng.seed = 20261226
	for w in m.WALLS:
		var s := Vector3(absf(w[2] - w[0]), 0, absf(w[3] - w[1]))
		if s.x > 60 or s.z > 60:
			continue
		_facade(m, parent, w)
	_outer(m, parent)
	_containers(m, parent)
	for p in [Vector3(-11, 0, 29.6), Vector3(11, 0, 29.6), Vector3(-12, 0, -29.8), Vector3(12, 0, -29.8), Vector3(-29.6, 0, -6), Vector3(29.6, 0, -6)]:
		_planter(m, parent, p)
	_string_lights(m, parent, Vector3(-30.8, 3.9, 10), Vector3(-8.8, 3.9, 16), Color("#ffd27a"))
	_string_lights(m, parent, Vector3(-30.8, 3.9, 16), Vector3(-8.8, 3.9, 12), Color("#ff9ad0"))
	_string_lights(m, parent, Vector3(8.8, 3.9, 9), Vector3(30.8, 3.9, 15), Color("#ffd27a"))
	_string_lights(m, parent, Vector3(8.8, 3.9, 16), Vector3(30.8, 3.9, 11), Color("#8fe8ff"))
	_string_lights(m, parent, Vector3(-7.4, 3.9, -6), Vector3(7.4, 3.9, -2), Color("#ffd27a"))
	_floor(m, parent)
	_plaza(m, parent)
	for d in m.DOORS:
		_awning(m, parent, d)
	for it in [[Vector3(-31, 0, 13), PI * 0.5, Color("#2fb5a6")], [Vector3(-31, 0, -18), PI * 0.5, Color("#2fb5a6")], [Vector3(31, 0, 13), -PI * 0.5, Color("#e26a4a")], [Vector3(31, 0, -18), -PI * 0.5, Color("#e26a4a")], [Vector3(-8, 0, -32), 0.0, Color("#3a6fb8")], [Vector3(8, 0, -32), 0.0, Color("#3a6fb8")]]:
		_banner(m, parent, it[0], it[1], it[2])
	_holo_sign(m, parent, Vector3(0, 5.5, 31.88), PI, "PRISMA", Color("#3fe0d0"))
	_holo_sign(m, parent, Vector3(0, 5.5, -31.88), 0.0, "PRISMA", Color("#ff5a6e"))

static func _box(m, parent: Node3D, c: Vector3, s: Vector3, mat: Material, rot: float = 0.0) -> MeshInstance3D:
	var mi: MeshInstance3D = m._deco(parent, c, s, mat)
	mi.rotation.y = rot
	# detalhe pequeno não faz sombra (metade das chamadas de desenho)
	if minf(s.x, minf(s.y, s.z)) < 0.5:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func _cyl(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material, sides: int = 8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = a.distance_to(b)
	cm.radial_segments = sides
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if r < 0.085 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(side, up, side.cross(up)), (a + b) * 0.5)
	return mi

## janelas, canos, ar-condicionado e luminárias de parede nas duas faces de uma parede interna
static func _facade(m, parent: Node3D, w: Array) -> void:
	var along_x: bool = absf(w[2] - w[0]) > absf(w[3] - w[1])
	var length: float = absf(w[2] - w[0]) if along_x else absf(w[3] - w[1])
	var c := Vector3((w[0] + w[2]) * 0.5, 0, (w[1] + w[3]) * 0.5)
	var half_t: float = (absf(w[3] - w[1]) if along_x else absf(w[2] - w[0])) * 0.5
	var col: Color = m.zone_col(c)
	var frame: Material = m.plain(col.darkened(0.45), 0.6)
	var glass: Material = m.plain(Color("#1d2a36"), 0.08, 0.7)
	var lit: Material = m.plain(Color("#ffc98a"), 0.4, 0.0, 1.6)
	var metal: Material = m.tmat("metal", Color("#8a919c"), 1.0, 0.45, 0.8)
	var pipe_m: Material = m.plain(Color("#6d7480"), 0.35, 0.85)
	if length < 3.0:
		return
	for face in [-1.0, 1.0]:
		var nrm := Vector3(0, 0, face) if along_x else Vector3(face, 0, 0)
		var tan := Vector3(1, 0, 0) if along_x else Vector3(0, 0, 1)
		var rot := 0.0 if along_x else PI * 0.5
		var base := c + nrm * half_t
		var n := int((length - 2.0) / 3.6)
		for i in n:
			var t := -length * 0.5 + 1.0 + (length - 2.0) * (float(i) + 0.5) / float(n)
			var p := base + tan * t
			var kind := _rng.randi() % 5
			if kind <= 1:
				# janela com moldura, peitoril e vidro (às vezes acesa)
				_box(m, parent, p + nrm * 0.03 + Vector3(0, 3.05, 0), Vector3(1.5, 1.1, 0.06), frame, rot)
				_box(m, parent, p + nrm * 0.05 + Vector3(0, 3.07, 0), Vector3(1.3, 0.92, 0.04), lit if _rng.randf() < 0.3 else glass, rot)
				_box(m, parent, p + nrm * 0.1 + Vector3(0, 2.47, 0), Vector3(1.7, 0.08, 0.2), frame, rot)
				_box(m, parent, p + nrm * 0.07 + Vector3(0, 3.07, 0), Vector3(0.05, 0.92, 0.04), frame, rot)
			elif kind == 2:
				# ar-condicionado com grade e cano
				_box(m, parent, p + nrm * 0.25 + Vector3(0, 2.9, 0), Vector3(0.9, 0.6, 0.45), metal, rot)
				_box(m, parent, p + nrm * 0.48 + Vector3(0, 2.9, 0), Vector3(0.7, 0.42, 0.02), m.plain(Color("#3b4048"), 0.5, 0.6), rot)
				_cyl(parent, p + nrm * 0.08 + tan * 0.35 + Vector3(0, 2.6, 0), p + nrm * 0.08 + tan * 0.35 + Vector3(0, 0.7, 0), 0.03, pipe_m)
			elif kind == 3:
				# luminária de parede
				_box(m, parent, p + nrm * 0.1 + Vector3(0, 3.3, 0), Vector3(0.5, 0.12, 0.2), m.plain(Color("#2c3036"), 0.4, 0.6), rot)
				_box(m, parent, p + nrm * 0.12 + Vector3(0, 3.23, 0), Vector3(0.42, 0.03, 0.14), m.plain(Color("#ffe4b8"), 0.3, 0.0, 3.0), rot)
			else:
				# painel elétrico e placa
				_box(m, parent, p + nrm * 0.07 + Vector3(0, 1.9, 0), Vector3(0.6, 0.8, 0.14), m.plain(Color("#9aa3ad"), 0.5, 0.5), rot)
				_box(m, parent, p + nrm * 0.15 + Vector3(0.0, 2.1, 0), Vector3(0.18, 0.12, 0.02), m.plain(Color("#f2c14e"), 0.6), rot)
		# cano horizontal ao longo da parede, alto
		if length > 8.0 and _rng.randf() < 0.6:
			var y := 3.75
			var a := base + nrm * 0.12 + tan * (-length * 0.5 + 0.4) + Vector3(0, y, 0)
			var b := base + nrm * 0.12 + tan * (length * 0.5 - 0.4) + Vector3(0, y, 0)
			_cyl(parent, a, b, 0.07, pipe_m)
			var k := 0.0
			while k < length - 1.0:
				_box(m, parent, a + tan * k, Vector3(0.06, 0.18, 0.2), metal, rot)
				k += 2.5
		# grafite colorido de faixas (só nos corredores do meio)
		if absf(c.x) < 9.0 and _rng.randf() < 0.5:
			var gc: Color = [Color("#ff5a6e"), Color("#3fe0d0"), Color("#f0b429"), Color("#9b7bff")][_rng.randi() % 4]
			var gp := base + nrm * 0.02 + tan * _rng.randf_range(-length * 0.3, length * 0.3)
			for j in 3:
				var g := _box(m, parent, gp + Vector3(0, 0.95 + j * 0.16, 0) + tan * j * 0.12, Vector3(1.6 - j * 0.3, 0.1, 0.01), m.plain(gc.lightened(j * 0.15), 0.8), rot)
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## muro externo: janelas em fileira, varandas e faixas de luz no alto
static func _outer(m, parent: Node3D) -> void:
	var glass: Material = m.plain(Color("#22313f"), 0.08, 0.7)
	var lit: Material = m.plain(Color("#ffd3a0"), 0.4, 0.0, 1.4)
	var sill: Material = m.plain(Color("#efe6d8"), 0.7)
	var rail: Material = m.plain(Color("#3a3f47"), 0.4, 0.8)
	for side in [[Vector3(0, 0, -32), Vector3(1, 0, 0), 0.0, Vector3(0, 0, 1)], [Vector3(0, 0, 32), Vector3(1, 0, 0), 0.0, Vector3(0, 0, -1)], [Vector3(-31, 0, 0), Vector3(0, 0, 1), PI * 0.5, Vector3(1, 0, 0)], [Vector3(31, 0, 0), Vector3(0, 0, 1), PI * 0.5, Vector3(-1, 0, 0)]]:
		var o: Vector3 = side[0]
		var tan: Vector3 = side[1]
		var rot: float = side[2]
		var nrm: Vector3 = side[3]
		var t := -28.0
		while t <= 28.0:
			var p := o + tan * t + nrm * 0.02
			var on_sign := (absf(t) < 4.5 and absf(o.z) > 30.0) or (absf(absf(t) - 18.0) < 2.2 and o.z < -30.0)
			if not on_sign:
				_box(m, parent, p + Vector3(0, 5.4, 0), Vector3(1.4, 1.3, 0.06), lit if _rng.randf() < 0.25 else glass, rot)
				_box(m, parent, p + nrm * 0.08 + Vector3(0, 4.7, 0), Vector3(1.6, 0.08, 0.18), sill, rot)
				if _rng.randf() < 0.18:
					# varandinha com grade
					_box(m, parent, p + nrm * 0.45 + Vector3(0, 4.6, 0), Vector3(1.8, 0.1, 0.9), sill, rot)
					_box(m, parent, p + nrm * 0.88 + Vector3(0, 5.05, 0), Vector3(1.8, 0.05, 0.05), rail, rot)
					for k in [-0.85, -0.3, 0.3, 0.85]:
						_box(m, parent, p + nrm * 0.88 + tan * k + Vector3(0, 4.85, 0), Vector3(0.04, 0.45, 0.04), rail, rot)
			t += 4.0

## contêineres nos cantos (cobertura e volume)
static func _containers(m, parent: Node3D) -> void:
	var list := [
		[Vector3(-24.0, 0, -30.2), 0.0, Color("#2f6f8f")], [Vector3(24.0, 0, -30.2), 0.0, Color("#b8452e")],
		[Vector3(-24.0, 0, 30.0), 0.0, Color("#c99a2e")], [Vector3(24.5, 0, 30.0), 0.0, Color("#3d7a4a")],
	]
	for it in list:
		_container(m, parent, it[0], it[1], it[2], true)
	# um em cima do outro (só visual, acima do alcance)
	_container(m, parent, Vector3(-24.0, 2.6, -30.2), 0.0, Color("#d8d2c6"), false)
	_container(m, parent, Vector3(24.5, 2.6, 30.0), 0.0, Color("#3a5f9e"), false)

static func _container(m, parent: Node3D, p: Vector3, rot: float, col: Color, solid: bool) -> void:
	var s := Vector3(6.0, 2.6, 2.4)
	var mat: Material = m.tmat("metal", col, 1.6, 0.6, 0.45)
	if solid:
		var sb: StaticBody3D = m._solid(parent, p + Vector3(0, s.y * 0.5, 0), s, mat)
		sb.rotation.y = rot
	else:
		_box(m, parent, p + Vector3(0, s.y * 0.5, 0), s, mat, rot)
	var dark: Material = m.plain(col.darkened(0.35), 0.6, 0.4)
	var b := Basis(Vector3.UP, rot)
	# nervuras nas laterais compridas
	for i in 13:
		var x := -s.x * 0.5 + 0.3 + i * (s.x - 0.6) / 12.0
		for sz in [-1.0, 1.0]:
			_box(m, parent, p + b * Vector3(x, s.y * 0.5, sz * (s.z * 0.5 + 0.02)), Vector3(0.12, s.y - 0.2, 0.04), dark, rot)
	# quadro das pontas e trancas
	for sx in [-1.0, 1.0]:
		_box(m, parent, p + b * Vector3(sx * (s.x * 0.5 + 0.02), s.y * 0.5, 0), Vector3(0.05, s.y, s.z), dark, rot)
		for k in [-0.35, 0.35]:
			_box(m, parent, p + b * Vector3(sx * (s.x * 0.5 + 0.06), s.y * 0.5, k), Vector3(0.04, s.y - 0.3, 0.05), m.plain(Color("#c9ccd1"), 0.3, 0.9), rot)
	_box(m, parent, p + b * Vector3(0, s.y + 0.02, 0), Vector3(s.x, 0.04, s.z), dark, rot)

## canteiro de concreto com árvore estilizada
static func _planter(m, parent: Node3D, p: Vector3) -> void:
	m._solid(parent, p + Vector3(0, 0.35, 0), Vector3(1.8, 0.7, 1.8), m.tmat("concreto", Color("#cfc6b8"), 2.0, 0.9))
	_box(m, parent, p + Vector3(0, 0.71, 0), Vector3(1.5, 0.04, 1.5), m.plain(Color("#3b2c22"), 1.0))
	var trunk: Material = m.plain(Color("#5a4030"), 0.9)
	_cyl(parent, p + Vector3(0, 0.7, 0), p + Vector3(0, 2.6, 0), 0.09, trunk, 6)
	var leaf: Material = m.plain(Color("#4f8a45"), 0.85)
	var leaf2: Material = m.plain(Color("#6aa257"), 0.85)
	for k in 4:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		var r := _rng.randf_range(0.55, 0.8)
		sm.radius = r
		sm.height = r * 1.7
		sm.radial_segments = 10
		sm.rings = 6
		mi.mesh = sm
		mi.material_override = leaf if k % 2 == 0 else leaf2
		var a := k * TAU / 4.0 + _rng.randf() * 0.5
		mi.position = p + Vector3(cos(a) * 0.35, 2.7 + _rng.randf_range(-0.2, 0.4), sin(a) * 0.35)
		parent.add_child(mi)

## varal de lâmpadas atravessando um corredor
static func _string_lights(m, parent: Node3D, a: Vector3, b: Vector3, col: Color) -> void:
	var wire: Material = m.plain(Color("#24272c"), 0.6)
	var bulb: Material = m.plain(col, 0.3, 0.0, 3.5)
	var n := int(a.distance_to(b) / 1.2)
	var prev := a
	for i in range(1, n + 1):
		var t := float(i) / float(n)
		var q := a.lerp(b, t) - Vector3(0, sin(t * PI) * 0.6, 0)
		_cyl(parent, prev, q, 0.012, wire, 4)
		var bm := _box(m, parent, q - Vector3(0, 0.09, 0), Vector3(0.09, 0.12, 0.09), bulb)
		bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		prev = q
	var o := OmniLight3D.new()
	o.position = (a + b) * 0.5 - Vector3(0, 0.6, 0)
	o.light_color = col
	o.light_energy = 0.8
	o.omni_range = 8.0
	parent.add_child(o)

## marcas no chão: tampas de bueiro, ralos, setas para os pontos
static func _floor(m, parent: Node3D) -> void:
	var iron: Material = m.plain(Color("#4a4d52"), 0.5, 0.8)
	for p in [Vector3(-3, 0, 18), Vector3(4, 0, -12), Vector3(-20, 0, 14), Vector3(22, 0, 12), Vector3(-26, 0, -4), Vector3(26, 0, -24)]:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.45
		cm.bottom_radius = 0.45
		cm.height = 0.02
		cm.radial_segments = 16
		mi.mesh = cm
		mi.material_override = iron
		mi.position = p + Vector3(0, 0.012, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
	# setas pintadas apontando para A e B
	var paint: Material = m.plain(Color("#f4f0e6"), 0.8)
	for it in [[Vector3(-17, 0, 2), 0.0, "A"], [Vector3(17, 0, 0), 0.0, "B"], [Vector3(-4, 0, -10), -PI * 0.5, "A"], [Vector3(4, 0, -8), PI * 0.5, "B"]]:
		var p: Vector3 = it[0]
		var r: float = it[1]
		var bs := Basis(Vector3.UP, r)
		var g := _box(m, parent, p + Vector3(0, 0.015, 0), Vector3(0.3, 0.01, 1.6), paint, r)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for sx in [-1.0, 1.0]:
			var h := _box(m, parent, p + bs * Vector3(sx * 0.3, 0.015, -0.95), Vector3(0.28, 0.01, 0.9), paint, r + sx * 0.7)
			h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lb := Label3D.new()
		lb.text = it[2]
		lb.font_size = 256
		lb.pixel_size = 0.006
		lb.outline_size = 0
		lb.modulate = Color(0.96, 0.94, 0.9, 0.9)
		lb.font = load("res://assets/fonts/chakra-bold.woff2")
		lb.shaded = true
		lb.transform = Transform3D(bs * Basis(Vector3.RIGHT, -PI * 0.5), p + bs * Vector3(0, 0.02, 1.4))
		parent.add_child(lb)

## letreiro holográfico em cima do muro dos spawns
static func _holo_sign(m, parent: Node3D, p: Vector3, rot: float, text: String, col: Color) -> void:
	var bs := Basis(Vector3.UP, rot)
	var panel := _box(m, parent, p, Vector3(8.0, 2.2, 0.15), m.plain(Color("#12161d"), 0.4, 0.5), rot)
	panel.set_meta("keep", true)
	_box(m, parent, p + bs * Vector3(0, -1.15, 0.05), Vector3(8.2, 0.08, 0.1), m.plain(col, 0.3, 0.0, 3.0), rot)
	_box(m, parent, p + bs * Vector3(0, 1.15, 0.05), Vector3(8.2, 0.08, 0.1), m.plain(col, 0.3, 0.0, 3.0), rot)
	var lb := Label3D.new()
	lb.text = text
	lb.font_size = 200
	lb.pixel_size = 0.012
	lb.outline_size = 0
	lb.modulate = col * Color(1.6, 1.6, 1.6, 1.0)
	lb.font = load("res://assets/fonts/chakra-bold.woff2")
	lb.shaded = false
	lb.transform = Transform3D(bs, p + bs * Vector3(0, 0, 0.09))
	parent.add_child(lb)
	for sx in [-1.0, 1.0]:
		_cyl(parent, p + bs * Vector3(sx * 3.2, -1.1, -0.1), p + bs * Vector3(sx * 3.2, -2.2, -0.4), 0.06, m.plain(Color("#3a3f47"), 0.4, 0.8))

## toldo de lona inclinado sobre cada porta, nas duas faces
static func _awning(m, parent: Node3D, d: Array) -> void:
	var w: float = d[2] + 0.8
	var col: Color = Color("#2fb5a6") if d[0] < -8 or (d[3] == "x" and d[0] < 0) else (Color("#e26a4a") if d[0] > 8 or (d[3] == "x" and d[0] > 0) else Color("#3a6fb8"))
	if d[3] == "z" and absf(d[0]) < 9:
		col = Color("#3a6fb8") if d[1] > 0 else Color("#d9a441")
	var cloth: Material = m.plain(col, 0.9)
	var stripe: Material = m.plain(Color("#f4efe6"), 0.9)
	var p := Vector3(d[0], m.H - 1.25, d[1])
	for face in [-1.0, 1.0]:
		var nrm := Vector3(face, 0, 0) if d[3] == "z" else Vector3(0, 0, face)
		var rot := PI * 0.5 if d[3] == "z" else 0.0
		var c := p + nrm * 1.05
		var mi := _box(m, parent, c, Vector3(w, 0.05, 0.95), cloth, rot)
		mi.rotation = Vector3(0, rot, 0)
		mi.rotate_object_local(Vector3.RIGHT, -0.38 * face if d[3] == "x" else 0.0)
		if d[3] == "z":
			mi.rotate_object_local(Vector3.RIGHT, 0.38 * face)
		# franja listrada na ponta
		var n := int(w / 0.5)
		for i in n:
			var off := -w * 0.5 + 0.25 + i * 0.5
			var tp := Vector3(0, 0, off) if d[3] == "z" else Vector3(off, 0, 0)
			_box(m, parent, c + nrm * 0.47 + Vector3(0, -0.28, 0) + tp, Vector3(0.5, 0.18, 0.03), cloth if i % 2 == 0 else stripe, rot)

## piso em placas no meio e nos pontos (quebra o concreto liso)
static func _plaza(m, parent: Node3D) -> void:
	var a: Material = m.tmat("concreto", Color("#cbbfae"), 2.0, 0.85)
	var b: Material = m.tmat("concreto", Color("#b7ab9b"), 2.0, 0.85)
	var joint: Material = m.plain(Color("#8d8478"), 0.95)
	for zone in [[-7.0, -21.0, 7.0, 19.0], [-30.0, 8.5, -9.5, 19.5], [9.5, 6.5, 30.0, 19.5]]:
		var x0: float = zone[0]
		var z0: float = zone[1]
		var x := x0
		var i := 0
		while x < zone[2]:
			var z := z0
			var j := 0
			while z < zone[3]:
				if (i + j) % 3 == 0:
					var t := _box(m, parent, Vector3(x + 1.0, 0.014, z + 1.0), Vector3(1.96, 0.012, 1.96), a if (i * 7 + j * 3) % 2 == 0 else b)
					t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				z += 2.0
				j += 1
			x += 2.0
			i += 1
	# meio-fio ao longo das paredes do meio
	for x in [-7.3, 7.3]:
		var k := _box(m, parent, Vector3(x, 0.06, -1.0), Vector3(0.25, 0.12, 40.0), joint)
		k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## bandeira vertical de tecido presa no muro externo
static func _banner(m, parent: Node3D, p: Vector3, rot: float, col: Color) -> void:
	var bs := Basis(Vector3.UP, rot)
	var nrm := bs * Vector3(0, 0, 1)
	var c := p + nrm * 0.12 + Vector3(0, 4.6, 0)
	_box(m, parent, c + Vector3(0, 1.75, 0), Vector3(1.6, 0.08, 0.1), m.plain(Color("#2c3036"), 0.4, 0.8), rot)
	_box(m, parent, c, Vector3(1.4, 3.4, 0.03), m.plain(col, 0.95), rot)
	_box(m, parent, c + nrm * 0.02 + Vector3(0, 0.6, 0), Vector3(0.9, 0.9, 0.01), m.plain(Color("#f4efe6"), 0.9), rot)
	var lb := Label3D.new()
	lb.text = "◆"
	lb.font_size = 160
	lb.pixel_size = 0.005
	lb.outline_size = 0
	lb.modulate = col
	lb.shaded = true
	lb.transform = Transform3D(bs, c + nrm * 0.035 + Vector3(0, 0.6, 0))
	parent.add_child(lb)
	for k in 5:
		var tri := _box(m, parent, c + Vector3(0, -1.78, 0) + bs * Vector3(-0.56 + k * 0.28, 0, 0), Vector3(0.14, 0.14, 0.03), m.plain(col.darkened(0.2), 0.95), rot)
		tri.rotate_object_local(Vector3.FORWARD, PI * 0.25)
