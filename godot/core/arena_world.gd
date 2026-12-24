class_name ArenaWorld
extends Node3D
## Cenário 3D do Campo de Portais: piso, paredes, rampas, turbos, pilares, Dragão Titã,
## cartas portal, esferas e gemas de Poder. Só gráficos — as regras ficam em PMatch.

const P = preload("res://core/pmatch.gd")

var t := 0.0
var sun: DirectionalLight3D
var ramp_fx: Array = []      # [{n, flash}]
var turbo_fx: Array = []
var bump_fx: Array = []
var slot_pads: Array = []    # MeshInstance3D por casa
var aim_marker: Node3D
var aim_ring: MeshInstance3D
var path_mesh: MeshInstance3D
var path_mat: StandardMaterial3D
var heroes := {}
# Titã
var tit_samples: Array = []  # [Vector3]
var tit_len: Array = []      # comprimento acumulado
var tit_total := 0.0
var tit_head: Node3D
var tit_jaw: Node3D
var tit_wings: Array = []
var tit_orbs: Array = []     # [{n, u, off, got, dead}]
var tit_roar := 0.0
var tit_eyes: Array = []
var motes: CPUParticles3D

static var _card_back_sh: Shader
static var _ramp_sh: Shader

# =========================================================
## party = modo Caos: sem as 9 casas, sem Dragão Titã e sem os palcos do duelo
func build(party: bool = false) -> void:
	add_child(Env3D.environment("arena"))
	sun = DirectionalLight3D.new()
	sun.light_color = Color("#f2e8ff")
	sun.light_energy = 1.35
	sun.shadow_enabled = Game.cfg.gfx >= 1
	sun.directional_shadow_max_distance = 45.0 * P.S
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.rotation_degrees = Vector3(-55, 35, 0)
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("#b9a0ff")
	fill.light_energy = 0.35
	fill.light_specular = 0.1
	fill.rotation_degrees = Vector3(-30, -150, 0)
	add_child(fill)
	for l in [[Vector3(0, 8, 0), Color("#8e5cff"), 22.0 * P.S, 1.5], [Vector3(-9 * P.S, 4, 0), Color("#ff5fe0"), 10.0 * P.S, 2.0], [Vector3(9 * P.S, 3, 0), Color("#5ef0ff"), 10.0 * P.S, 1.6],
			[Vector3(0, 4, 9 * P.S), Color("#ffd23f"), 9.0 * P.S, 1.0], [Vector3(0, 4, -9 * P.S), Color("#7dffd6"), 9.0 * P.S, 1.0]]:
		var o := OmniLight3D.new()
		o.position = l[0]
		o.light_color = l[1]
		o.omni_range = l[2]
		o.light_energy = l[3]
		add_child(o)
	_floor()
	_walls(party)
	if not party:
		_slots()
	_ramps()
	_turbos()
	_bumps()
	if not party:
		var c0 := get_child_count()
		_titan()
		if P.TSG < 0:
			_flip_titan(c0)
	_deco()
	_aim()
	if party:
		return
	for s in ["p", "a"]:
		var D: Vector2 = P.DUEL[s]
		var pl := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 1.0
		cy.bottom_radius = 1.15
		cy.height = 0.3
		cy.radial_segments = 8
		pl.mesh = cy
		pl.position = Vector3(D.x, 0.15, D.y)
		pl.material_override = Env3D.mat(Color("#2a1d6e"), 0.0, 0.6, 0.3)
		add_child(pl)
		var rg := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.96
		tm.outer_radius = 1.02
		rg.mesh = tm
		rg.position = Vector3(D.x, 0.31, D.y)
		rg.material_override = Env3D.mat(UI.CYAN if s == "p" else UI.ROSE, 3.0)
		add_child(rg)

func _floor() -> void:
	# piso octogonal com hexágonos brilhantes
	var fl := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = P.RA
	cy.bottom_radius = P.RA + 0.4
	cy.height = 0.6
	cy.radial_segments = 8
	cy.rings = 1
	fl.mesh = cy
	fl.position.y = -0.3
	fl.rotation.y = PI / 8
	fl.material_override = Env3D.floor_mat(P.RA)
	add_child(fl)
	# chão de fora (abismo com brilho)
	var out := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(140 * P.S, 140 * P.S)
	out.mesh = pm
	out.position.y = -2.0
	out.material_override = Env3D.mat(Color("#1a0f45"), 0.0, 0.2, 0.8)
	add_child(out)
	# borda brilhante do octógono
	for i in 8:
		var a0 := i * TAU / 8 + PI / 8
		var a1 := (i + 1) * TAU / 8 + PI / 8
		var p0 := Vector3(cos(a0), 0, sin(a0)) * (P.RA + 0.05)
		var p1 := Vector3(cos(a1), 0, sin(a1)) * (P.RA + 0.05)
		var e := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(p0.distance_to(p1), 0.08, 0.12)
		e.mesh = bm
		e.position = (p0 + p1) / 2 + Vector3(0, 0.02, 0)
		e.rotation.y = -atan2(p1.z - p0.z, p1.x - p0.x)
		e.material_override = Env3D.mat(UI.CYAN if i % 2 == 0 else Color("#ff7ad9"), 2.5)
		add_child(e)

func _walls(closed: bool = false) -> void:
	# paredes do octógono (com abertura para o arco do Titã à esquerda)
	var wm := Env3D.mat(Color("#2c1f6e"), 0.0, 0.5, 0.35)
	var top := Env3D.mat(Color("#7b5cff"), 2.2, 0.2, 0.3, Color("#9b7bff"))
	var rw := P.WALL + 0.55
	for i in 8:
		var a0 := i * TAU / 8 - PI / 8
		var a1 := a0 + TAU / 8
		var p0 := Vector2(cos(a0), sin(a0)) * rw / cos(PI / 8)
		var p1 := Vector2(cos(a1), sin(a1)) * rw / cos(PI / 8)
		var segs: Array = [[p0, p1]]
		var mid := (p0 + p1) / 2
		if not closed and mid.x * P.TSG < -rw * 0.9:
			# lado esquerdo: abre o arco do Titã
			var g0 := Vector2(p0.x, P.TIT_GZ - P.TIT_GW - 0.3)
			var g1 := Vector2(p0.x, P.TIT_GZ + P.TIT_GW + 0.3)
			var lo := p0 if p0.y < p1.y else p1
			var hi := p1 if p0.y < p1.y else p0
			segs = [[lo, g0], [g1, hi]]
		for sg in segs:
			var q0: Vector2 = sg[0]
			var q1: Vector2 = sg[1]
			var w := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(q0.distance_to(q1), 0.55, 0.4)
			w.mesh = bm
			var m := (q0 + q1) / 2
			w.position = Vector3(m.x, 0.27, m.y)
			w.rotation.y = -atan2(q1.y - q0.y, q1.x - q0.x)
			w.material_override = wm
			add_child(w)
			var tp := MeshInstance3D.new()
			var tb := BoxMesh.new()
			tb.size = Vector3(q0.distance_to(q1), 0.06, 0.44)
			tp.mesh = tb
			tp.position = w.position + Vector3(0, 0.3, 0)
			tp.rotation.y = w.rotation.y
			tp.material_override = top
			add_child(tp)

func _slots() -> void:
	# 9 casas: molduras sutis no chão
	for i in 9:
		var S: Vector2 = P.SLOTS[i]
		var n := Node3D.new()
		n.position = Vector3(S.x, 0.015, S.y)
		add_child(n)
		var m := Env3D.unlit(Color("#7fd8ff"), true, 0.28)
		for e in [[Vector3(0, 0, P.CD / 2), Vector3(P.CW, 0.01, 0.06)], [Vector3(0, 0, -P.CD / 2), Vector3(P.CW, 0.01, 0.06)], [Vector3(P.CW / 2, 0, 0), Vector3(0.06, 0.01, P.CD)], [Vector3(-P.CW / 2, 0, 0), Vector3(0.06, 0.01, P.CD)]]:
			var b := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = e[1]
			b.mesh = bm
			b.position = e[0]
			b.material_override = m
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(b)
		slot_pads.append({"n": n, "m": m})

func _hump_mesh(w: float, l: float, h: float, segs: int = 12) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var u0 := -1.0 + 2.0 * i / segs
		var u1 := -1.0 + 2.0 * (i + 1) / segs
		var y0 := h * (1 - u0 * u0)
		var y1 := h * (1 - u1 * u1)
		var a := Vector3(-w, y0, u0 * l)
		var b := Vector3(w, y0, u0 * l)
		var c := Vector3(w, y1, u1 * l)
		var d := Vector3(-w, y1, u1 * l)
		st.set_uv(Vector2(0, (u0 + 1) / 2))
		st.add_vertex(a)
		st.set_uv(Vector2(1, (u0 + 1) / 2))
		st.add_vertex(b)
		st.set_uv(Vector2(1, (u1 + 1) / 2))
		st.add_vertex(c)
		st.set_uv(Vector2(0, (u0 + 1) / 2))
		st.add_vertex(a)
		st.set_uv(Vector2(1, (u1 + 1) / 2))
		st.add_vertex(c)
		st.set_uv(Vector2(0, (u1 + 1) / 2))
		st.add_vertex(d)
		# laterais
		for sx in [-w, w]:
			st.set_uv(Vector2(0, 0))
			st.add_vertex(Vector3(sx, 0, u0 * l))
			st.add_vertex(Vector3(sx, y0, u0 * l))
			st.add_vertex(Vector3(sx, y1, u1 * l))
			st.add_vertex(Vector3(sx, 0, u0 * l))
			st.add_vertex(Vector3(sx, y1, u1 * l))
			st.add_vertex(Vector3(sx, 0, u1 * l))
	st.generate_normals()
	return st.commit()

func _ramps() -> void:
	if _ramp_sh == null:
		_ramp_sh = Shader.new()
		_ramp_sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 col : source_color = vec3(1.0, 0.82, 0.25);
uniform float flash = 0.0;
void fragment(){
	float s = step(0.5, fract(UV.y * 5.0 - TIME * 1.5));
	float edge = smoothstep(0.08, 0.0, min(UV.x, 1.0 - UV.x));
	ALBEDO = mix(vec3(0.16, 0.1, 0.32), col, 0.35 + 0.4 * s);
	ROUGHNESS = 0.4;
	EMISSION = col * (0.35 * s + edge * 1.5 + flash * 3.0);
}
"""
	var mesh := _hump_mesh(P.RAMP_W, P.RAMP_L, P.RAMP_H)
	for R in P.RAMPS:
		var n := MeshInstance3D.new()
		n.mesh = mesh
		var m := ShaderMaterial.new()
		m.shader = _ramp_sh
		n.material_override = m
		n.position = Vector3(R.x, 0, R.y)
		add_child(n)
		ramp_fx.append({"n": n, "m": m, "flash": 0.0})
		# setas no chão antes da rampa
		for k in [-1, 1]:
			var ar := Label3D.new()
			ar.text = "▲"
			ar.font_size = 64
			ar.pixel_size = 0.008
			ar.modulate = Color(1, 0.85, 0.3, 0.55)
			ar.outline_size = 0
			ar.rotation.x = -PI / 2
			ar.rotation.y = 0 if k > 0 else PI
			ar.position = Vector3(R.x, 0.02, R.y + k * 1.25)
			ar.shaded = false
			ar.double_sided = false
			add_child(ar)

func _turbos() -> void:
	for i in P.TURBOS.size():
		var R: Vector2 = P.TURBOS[i]
		var n := Node3D.new()
		n.position = Vector3(R.x, 0, R.y)
		add_child(n)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = P.TURBO_W - 0.12
		tm.outer_radius = P.TURBO_W
		tm.rings = 48
		ring.mesh = tm
		ring.rotation.x = PI / 2
		ring.position.y = 0.0
		var m := Env3D.mat(Color("#7dffd6"), 2.5)
		ring.material_override = m
		n.add_child(ring)
		var pad := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(P.TURBO_W * 2, 0.02, P.TURBO_L * 2)
		pad.mesh = bm
		pad.position.y = 0.01
		pad.material_override = Env3D.unlit(Color("#7dffd6"), true, 0.25)
		n.add_child(pad)
		var lb := Env3D.label3d("TURBO", 40, Color("#7dffd6"), 8)
		lb.position.y = 1.6
		n.add_child(lb)
		turbo_fx.append({"n": n, "m": m, "flash": 0.0, "ring": ring})

func _bumps() -> void:
	for i in P.BUMPS.size():
		var B: Vector2 = P.BUMPS[i]
		var n := Node3D.new()
		n.position = Vector3(B.x, 0, B.y)
		add_child(n)
		var c := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = P.BUMP_R * 0.85
		cy.bottom_radius = P.BUMP_R
		cy.height = 1.0
		cy.radial_segments = 10
		c.mesh = cy
		c.position.y = 0.5
		var m := Env3D.mat(Color("#ff7ad9"), 1.0, 0.4, 0.3, Color("#ff5fd0"))
		c.material_override = m
		n.add_child(c)
		for y in [0.25, 0.75]:
			var r := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = P.BUMP_R * 0.95
			tm.outer_radius = P.BUMP_R * 1.12
			r.mesh = tm
			r.position.y = y
			r.material_override = Env3D.mat(Color.WHITE, 2.0)
			n.add_child(r)
		var cap := Env3D.crystal(Color("#ff9bf0"), 0.7, 0.22, 2.5)
		cap.position.y = 1.4
		n.add_child(cap)
		bump_fx.append({"n": n, "m": m, "flash": 0.0, "cap": cap})

func _deco() -> void:
	# obeliscos e cristais em volta da arena
	var cols := [Color("#5ef0ff"), Color("#ff7ad9"), Color("#b98cff"), Color("#ffd23f")]
	for i in 8:
		var a := i * TAU / 8
		if abs(wrapf(a - PI, -PI, PI)) < 0.5:
			continue  # lado do Titã
		var p := Vector3(cos(a), 0, sin(a)) * (P.RA + 3.2)
		var ob := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.2
		cy.bottom_radius = 0.55
		cy.height = 4.5
		cy.radial_segments = 4
		ob.mesh = cy
		ob.position = p + Vector3(0, 0.25, 0)
		ob.material_override = Env3D.mat(Color("#2b1c63"), 0.0, 0.4, 0.5)
		add_child(ob)
		var cr := Env3D.crystal(cols[i % 4], 1.2, 0.3, 2.6)
		cr.position = p + Vector3(0, 3.6, 0)
		add_child(cr)
		var gl := Env3D.glow(cols[i % 4], 2.4, 0.5)
		gl.position = p + Vector3(0, 3.6, 0)
		add_child(gl)
	# poeira brilhante
	motes = CPUParticles3D.new()
	motes.amount = 120 if Game.cfg.gfx < 1 else 220
	motes.lifetime = 8.0
	motes.preprocess = 8.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(16 * P.S, 3, 16 * P.S)
	motes.position = Vector3(0, 3.5, 0)
	motes.gravity = Vector3(0, 0.06, 0)
	motes.initial_velocity_min = 0.05
	motes.initial_velocity_max = 0.2
	motes.direction = Vector3.UP
	motes.spread = 40
	var q := QuadMesh.new()
	q.size = Vector2(0.1, 0.1)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.albedo_texture = Env3D.glow_tex()
	qm.vertex_color_use_as_albedo = true
	q.material = qm
	motes.mesh = q
	var cr2 := Gradient.new()
	cr2.offsets = PackedFloat32Array([0, 0.2, 0.8, 1])
	cr2.colors = PackedColorArray([Color(1, 0.6, 1, 0), Color(1, 0.7, 1, 0.8), Color(0.5, 0.95, 1, 0.8), Color(0.5, 0.95, 1, 0)])
	motes.color_ramp = cr2
	add_child(motes)

func _aim() -> void:
	aim_marker = Node3D.new()
	add_child(aim_marker)
	aim_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.5
	tm.outer_radius = 0.6
	tm.rings = 40
	aim_ring.mesh = tm
	aim_ring.position.y = 0.06
	aim_ring.material_override = Env3D.mat(UI.YEL, 3.0)
	aim_marker.add_child(aim_ring)
	var dot := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.24
	dot.mesh = sm
	dot.position.y = 0.1
	dot.material_override = Env3D.mat(UI.YEL, 3.0)
	aim_marker.add_child(dot)
	path_mesh = MeshInstance3D.new()
	path_mat = StandardMaterial3D.new()
	path_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	path_mat.vertex_color_use_as_albedo = true
	path_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	path_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	path_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	path_mesh.material_override = path_mat
	path_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(path_mesh)

## trajetória prevista: fita pontilhada no chão
func set_path(pts: Array, col: Color = Color("#fff3a0")) -> void:
	if pts.size() < 2:
		path_mesh.mesh = null
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.07
	var acc := 0.0
	for i in range(pts.size() - 1):
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := b - a
		var l := Vector2(d.x, d.z).length()
		if l < 0.001:
			continue
		acc += l
		if fmod(acc, 0.7) > 0.42:
			continue
		var n := Vector3(-d.z, 0, d.x).normalized() * w
		var y := 0.07
		var f: float = 1.0 - float(i) / pts.size() * 0.6
		var c := Color(col.r, col.g, col.b, 0.9 * f)
		st.set_color(c)
		st.add_vertex(Vector3(a.x, a.y + y, a.z) - n)
		st.add_vertex(Vector3(a.x, a.y + y, a.z) + n)
		st.add_vertex(Vector3(b.x, b.y + y, b.z) + n)
		st.add_vertex(Vector3(a.x, a.y + y, a.z) - n)
		st.add_vertex(Vector3(b.x, b.y + y, b.z) + n)
		st.add_vertex(Vector3(b.x, b.y + y, b.z) - n)
	path_mesh.mesh = st.commit()

# =========================================================
#  Dragão Titã
# =========================================================
static func titF(u: float) -> float:
	var s: float = clampf(u / 0.3, 0.0, 1.0)
	return 0.35 + 0.65 * s * s * (3 - 2 * s)

func _cr(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t2: float) -> Vector3:
	var t3 := t2 * t2
	var t4 := t3 * t2
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t2 + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t3 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t4)

func _build_curve() -> void:
	var pts: Array = P.TIT_PTS
	tit_samples = []
	var n := pts.size()
	for i in range(n - 1):
		var p0: Vector3 = pts[max(0, i - 1)] if i > 0 else pts[0] * 2 - pts[1]
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[i + 1]
		var p3: Vector3 = pts[i + 2] if i + 2 < n else pts[n - 1] * 2 - pts[n - 2]
		for k in 40:
			tit_samples.append(_cr(p0, p1, p2, p3, k / 40.0))
	tit_samples.append(pts[n - 1])
	tit_len = [0.0]
	for i in range(1, tit_samples.size()):
		tit_len.append(tit_len[i - 1] + tit_samples[i].distance_to(tit_samples[i - 1]))
	tit_total = tit_len[tit_len.size() - 1]

## ponto da curva pelo comprimento (0..1)
func tit_point(u: float) -> Vector3:
	var L: float = clampf(u, 0.0, 1.0) * tit_total
	var lo := 0
	var hi := tit_len.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) / 2
		if tit_len[mid] < L:
			lo = mid
		else:
			hi = mid
	var seg: float = max(0.0001, tit_len[hi] - tit_len[lo])
	return tit_samples[lo].lerp(tit_samples[hi], (L - tit_len[lo]) / seg)

func tit_tangent(u: float) -> Vector3:
	var a := tit_point(max(0.0, u - 0.004))
	var b := tit_point(min(1.0, u + 0.004))
	return (b - a).normalized()

## posição da esfera nas costas do Titã (u ao longo, off para o lado)
func tit_pos(u: float, off: float) -> Vector3:
	var c := tit_point(u)
	var tg := tit_tangent(u)
	var sd := tg.cross(Vector3.UP).normalized()
	var rr := P.TIT_RT * titF(u) + P.BR
	var h := sqrt(max(0.01, rr * rr - off * off))
	return c + sd * off + Vector3(0, h, 0)

func _titan() -> void:
	_build_curve()
	var body := Env3D.mat(Color("#5a2a9e"), 0.25, 0.35, 0.4, Color("#ff5fe0"))
	var belly := Env3D.mat(Color("#ff9bd8"), 0.35, 0.2, 0.5)
	# tubo do corpo
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 90
	var R := 14
	var rings: Array = []
	for i in N + 1:
		var u := float(i) / N
		var c := tit_point(u)
		var tg := tit_tangent(u)
		var sd := tg.cross(Vector3.UP).normalized()
		var up := sd.cross(tg).normalized()
		var r := P.TIT_RT * titF(u)
		var ring := []
		for k in R + 1:
			var a := TAU * k / R
			ring.append(c + (sd * cos(a) + up * sin(a)) * r)
		rings.append(ring)
	for i in N:
		for k in R:
			var a: Vector3 = rings[i][k]
			var b: Vector3 = rings[i][k + 1]
			var cc: Vector3 = rings[i + 1][k + 1]
			var d: Vector3 = rings[i + 1][k]
			st.set_uv(Vector2(float(k) / R, float(i) / N))
			st.add_vertex(a)
			st.add_vertex(cc)
			st.add_vertex(b)
			st.add_vertex(a)
			st.add_vertex(d)
			st.add_vertex(cc)
	st.generate_normals()
	var tube := MeshInstance3D.new()
	tube.mesh = st.commit()
	tube.material_override = body
	add_child(tube)
	# espinhos e placas brilhantes ao longo das costas
	var spike_m := Env3D.mat(Color("#ffd23f"), 1.2, 0.5, 0.3)
	for i in 22:
		var u := 0.08 + i * 0.04
		if u > 0.97:
			break
		var c := tit_point(u)
		var tg := tit_tangent(u)
		var sd := tg.cross(Vector3.UP).normalized()
		var r := P.TIT_RT * titF(u)
		for sgn in [-1.0, 1.0]:
			var sp := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.0
			cm.bottom_radius = 0.16 * titF(u)
			cm.height = 0.7 * titF(u)
			cm.radial_segments = 5
			sp.mesh = cm
			sp.material_override = spike_m
			var pos: Vector3 = c + sd * sgn * r * 0.92 + Vector3(0, r * 0.35, 0)
			sp.position = pos
			add_child(sp)
			sp.look_at(pos + sd * sgn + Vector3(0, 0.6, 0), tg)
			sp.rotate_object_local(Vector3.RIGHT, PI / 2)
		var pl := MeshInstance3D.new()
		var bm := SphereMesh.new()
		bm.radius = 0.22 * titF(u)
		bm.height = 0.3 * titF(u)
		pl.mesh = bm
		pl.position = c + Vector3(0, -r * 0.85, 0)
		pl.material_override = belly
		add_child(pl)
	# cabeça
	var hp := tit_point(1.0)
	var htg := tit_tangent(0.99)
	tit_head = Node3D.new()
	tit_head.position = hp
	add_child(tit_head)
	tit_head.look_at(hp + htg, Vector3.UP)
	tit_head.rotate_object_local(Vector3.UP, PI)
	tit_head.scale = Vector3.ONE * 1.3
	var skull := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 1.6
	skull.mesh = sm
	skull.scale = Vector3(1.0, 0.9, 1.25)
	skull.material_override = body
	tit_head.add_child(skull)
	var snout := MeshInstance3D.new()
	var sb := BoxMesh.new()
	sb.size = Vector3(1.25, 0.6, 1.9)
	snout.mesh = sb
	snout.position = Vector3(0, 0.05, 1.3)
	snout.material_override = body
	tit_head.add_child(snout)
	tit_jaw = Node3D.new()
	tit_jaw.position = Vector3(0, -0.35, 0.4)
	tit_head.add_child(tit_jaw)
	var jm := MeshInstance3D.new()
	var jb := BoxMesh.new()
	jb.size = Vector3(1.15, 0.32, 1.9)
	jm.mesh = jb
	jm.position = Vector3(0, -0.1, 0.95)
	jm.material_override = belly
	tit_jaw.add_child(jm)
	var horn_m := Env3D.mat(Color("#ffe9a8"), 0.4, 0.3, 0.4)
	for sg in [-1.0, 1.0]:
		var hn := MeshInstance3D.new()
		var hc := CylinderMesh.new()
		hc.top_radius = 0.0
		hc.bottom_radius = 0.26
		hc.height = 1.9
		hc.radial_segments = 6
		hn.mesh = hc
		hn.position = Vector3(sg * 0.7, 0.9, -0.6)
		hn.rotation = Vector3(-1.05, 0, sg * -0.35)
		hn.material_override = horn_m
		tit_head.add_child(hn)
		var eye := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.2
		es.height = 0.4
		eye.mesh = es
		eye.position = Vector3(sg * 0.62, 0.42, 1.0)
		eye.material_override = Env3D.mat(Color("#ffe14a"), 6.0)
		tit_head.add_child(eye)
		var eg := Env3D.glow(Color("#ffd23f"), 1.4, 0.9)
		eg.position = eye.position
		tit_head.add_child(eg)
		tit_eyes.append(eg)
	var mg := Env3D.glow(Color("#ff5fe0"), 2.0, 0.8)
	mg.position = Vector3(0, -0.2, 2.1)
	tit_head.add_child(mg)
	# asas
	var wing_m := StandardMaterial3D.new()
	wing_m.albedo_color = Color(0.55, 0.25, 0.85, 0.82)
	wing_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wing_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	wing_m.emission_enabled = true
	wing_m.emission = Color("#ff5fe0")
	wing_m.emission_energy_multiplier = 0.6
	var wu := 0.55
	var wc := tit_point(wu)
	var wtg := tit_tangent(wu)
	var wsd := wtg.cross(Vector3.UP).normalized()
	for sg in [-1.0, 1.0]:
		var piv := Node3D.new()
		piv.position = wc + Vector3(0, P.TIT_RT * 0.6, 0)
		add_child(piv)
		var ws := SurfaceTool.new()
		ws.begin(Mesh.PRIMITIVE_TRIANGLES)
		var tip: Vector3 = wsd * sg * 6.5 * 1.35 + Vector3(0, 3.0, 0)
		var pts := [Vector3.ZERO, -wtg * 2.2, tip, wtg * 1.6, tip * 0.75 + wtg * 2.6, tip * 0.55 - wtg * 2.8]
		for tri in [[0, 1, 2], [0, 2, 3], [3, 2, 4], [1, 5, 2]]:
			for k in tri:
				ws.add_vertex(pts[k])
		ws.generate_normals()
		var wm := MeshInstance3D.new()
		wm.mesh = ws.commit()
		wm.material_override = wing_m
		wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piv.add_child(wm)
		tit_wings.append({"n": piv, "sg": sg, "ax": wtg})
	# arco de entrada
	var arch_m := Env3D.mat(Color("#2a1840"), 1.0, 0.3, 0.4, Color("#ff3ad0"))
	var ax := -(P.WALL + 0.55)
	for sg in [-1.0, 1.0]:
		var pm := MeshInstance3D.new()
		var bm2 := BoxMesh.new()
		bm2.size = Vector3(0.4, 3.8, 0.4)
		pm.mesh = bm2
		pm.position = Vector3(ax, 1.9, sg * (P.TIT_GW + 0.3))
		pm.material_override = arch_m
		add_child(pm)
	var beam := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(0.45, 0.4, P.TIT_GW * 2 + 1.0)
	beam.mesh = bb
	beam.position = Vector3(ax, 3.95, 0)
	beam.material_override = arch_m
	add_child(beam)
	var sign := Env3D.label3d(Game.L("TITÃ", "TITAN"), 56, Color("#ff9bf0"), 10)
	sign.position = Vector3(ax + 0.2, 4.8, 0)
	add_child(sign)
	for k in 3:
		var ar := Label3D.new()
		ar.text = "◀"
		ar.font_size = 72
		ar.pixel_size = 0.008
		ar.modulate = Color(1, 0.37, 0.88, 0.6)
		ar.rotation.x = -PI / 2
		ar.position = Vector3(-(P.WALL - 1.0 - k * 1.2), 0.03, 0)
		ar.shaded = false
		ar.double_sided = false
		add_child(ar)
	# esferas de Poder nas costas
	var offs := [0.0, -0.7, 0.7, 0.0, 0.75, -0.75, 0.0, 0.6, -0.6, 0.0]
	for i in offs.size():
		var u: float = 0.15 + i * 0.08
		var off: float = offs[i] * titF(u)
		var g := make_gem(0.85)
		g.position = tit_pos(u, off) - Vector3(0, 0.15, 0)
		add_child(g)
		tit_orbs.append({"n": g, "u": u, "off": off, "got": false, "dead": 0.0})

## online como convidado: gira o Titã para o outro lado do campo (igual ao que o anfitrião vê)
func _flip_titan(c0: int) -> void:
	var R := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	for i in range(c0, get_child_count()):
		var ch := get_child(i)
		if ch is Node3D:
			ch.transform = R * ch.transform
	for i in tit_samples.size():
		var v: Vector3 = tit_samples[i]
		tit_samples[i] = Vector3(-v.x, v.y, -v.z)
	for w in tit_wings:
		w.ax = Vector3(-w.ax.x, w.ax.y, -w.ax.z)
		w.rb = Basis(Vector3.UP, PI)

func reset_orbs() -> void:
	for o in tit_orbs:
		o.got = false
		o.dead = 0.0
		o.n.visible = true
		o.n.scale = Vector3.ONE * 0.85
		o.n.position = tit_pos(o.u, o.off) - Vector3(0, 0.15, 0)

# =========================================================
#  peças: gema, carta, esfera
# =========================================================
func make_gem(s: float = 1.0) -> Node3D:
	var g := Node3D.new()
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.24
	sm.height = 0.48
	sm.radial_segments = 4
	sm.rings = 2
	core.mesh = sm
	core.name = "core"
	core.position.y = 0.55
	core.material_override = Env3D.mat(Color("#ffd23f"), 1.4, 0.5, 0.25, Color("#ffb000"))
	g.add_child(core)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.34
	tm.outer_radius = 0.44
	ring.mesh = tm
	ring.position.y = 0.03
	ring.material_override = Env3D.unlit(Color("#ffd23f"), true, 0.7)
	g.add_child(ring)
	var lb := Env3D.label3d("+%d" % P.GEM_V, 40, Color("#ffd84a"), 8)
	lb.position.y = 1.08
	lb.pixel_size = 0.005
	g.add_child(lb)
	var gl := Env3D.glow(Color("#ffd23f"), 1.2, 0.5)
	gl.position.y = 0.55
	g.add_child(gl)
	g.scale = Vector3.ONE * s
	return g

## cristal das trilhas: pequeno, azul-turquesa, girando
func make_shard() -> Node3D:
	var g := Node3D.new()
	var core := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.22, 0.34, 0.22)
	core.mesh = pm
	core.name = "core"
	core.position.y = 0.45
	core.material_override = Env3D.mat(Color("#7dfff0"), 2.2, 0.6, 0.15, Color("#3ae8ff"))
	g.add_child(core)
	var bot := MeshInstance3D.new()
	bot.mesh = pm
	bot.rotation.x = PI
	bot.position.y = -0.34
	bot.material_override = core.material_override
	core.add_child(bot)
	var gl := Env3D.glow(Color("#5ef0ff"), 0.9, 0.55)
	gl.position.y = 0.42
	g.add_child(gl)
	var dot := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.16
	tm.outer_radius = 0.22
	dot.mesh = tm
	dot.position.y = 0.02
	dot.material_override = Env3D.unlit(Color("#5ef0ff"), true, 0.55)
	g.add_child(dot)
	return g

func _card_back_mat(owner: String) -> ShaderMaterial:
	if _card_back_sh == null:
		_card_back_sh = Shader.new()
		_card_back_sh.code = """
shader_type spatial;
uniform vec3 edge : source_color = vec3(0.37, 0.94, 1.0);
void fragment(){
	vec2 uv = UV - 0.5;
	float b = max(abs(uv.x) / 0.5, abs(uv.y) / 0.5);
	float frame = smoothstep(0.86, 0.9, b) - smoothstep(0.95, 0.99, b);
	vec2 q = abs(fract(UV * vec2(5.0, 6.3)) - 0.5);
	float dia = smoothstep(0.06, 0.0, abs(q.x + q.y - 0.42));
	float r = length(uv * vec2(1.0, 0.8));
	float emb = smoothstep(0.2, 0.17, r) - smoothstep(0.14, 0.11, r);
	vec3 base = mix(vec3(0.24, 0.12, 0.55), vec3(0.1, 0.05, 0.3), r * 1.4);
	ALBEDO = base + dia * 0.06;
	ROUGHNESS = 0.35;
	METALLIC = 0.3;
	EMISSION = edge * (frame * 2.2 + emb * 1.6) + vec3(0.6, 0.3, 1.0) * dia * 0.25;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _card_back_sh
	m.set_shader_parameter("edge", UI.CYAN if owner == "p" else UI.ROSE)
	return m

## carta portal: verso (para cima) e frente (para baixo até abrir)
func make_card(gid: String, owner: String) -> Dictionary:
	var g := Node3D.new()
	var inner := Node3D.new()
	g.add_child(inner)
	var edge := MeshInstance3D.new()
	var em := PlaneMesh.new()
	em.size = Vector2(P.CW + 0.22, P.CD + 0.22)
	edge.mesh = em
	edge.position.y = 0.004
	edge.material_override = Env3D.unlit(UI.CYAN if owner == "p" else UI.ROSE, true, 0.6)
	g.add_child(edge)
	var back := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(P.CW, 0.04, P.CD)
	back.mesh = bm
	back.position.y = 0.03
	back.material_override = _card_back_mat(owner)
	inner.add_child(back)
	# frente (embaixo)
	var gc: Color = Data.gate_color(gid)
	var front := Node3D.new()
	front.position.y = 0.008
	front.rotation.z = PI
	inner.add_child(front)
	var fp := MeshInstance3D.new()
	var fpm := PlaneMesh.new()
	fpm.size = Vector2(P.CW - 0.04, P.CD - 0.04)
	fp.mesh = fpm
	fp.position.y = 0.001
	var fmat := Env3D.mat(gc.darkened(0.55), 0.5, 0.3, 0.4, gc.darkened(0.3))
	fp.material_override = fmat
	front.add_child(fp)
	var tier := Data.gtier(gid)
	var lines := [[Data.tiern(tier).to_upper(), 30, Data.TIERC[tier], -1.25], [Data.gate_name(gid), 40, Color.WHITE, -0.55], [Data.gate_short(gid), 46, gc.lightened(0.3), 0.45]]
	for ln in lines:
		var l := Label3D.new()
		l.text = ln[0]
		l.font = UI.font("title")
		l.font_size = ln[1]
		l.modulate = ln[2]
		l.outline_size = 10
		l.outline_modulate = Color(0.04, 0.03, 0.15)
		l.pixel_size = 0.0055
		l.width = 420
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.rotation.x = -PI / 2
		l.position = Vector3(0, 0.006, ln[3])
		l.double_sided = false
		l.shaded = false
		front.add_child(l)
	return {"g": g, "inner": inner, "edge": edge, "gid": gid, "owner": owner}

## esfera holográfica (v111): casca de vidro com linhas de energia, núcleo do elemento brilhando dentro,
## dois anéis orbitando, faixa e joia. As esferas especiais (Dourada, Arco-íris, Galáxia) mudam o shader.
const SPHERE_CODE := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform vec3 col : source_color = vec3(0.4, 0.8, 1.0);
uniform float speed = 0.0;
uniform float mode = 0.0;
uniform float white = 0.0;
varying vec3 lp;
void vertex(){ lp = VERTEX; }
vec3 hue(float h){ return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0); }
float hash(vec3 p){ return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
void fragment(){
	vec3 n = normalize(lp);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 c = col;
	if (mode > 1.5 && mode < 2.5) { c = hue(fract(n.y * 0.5 + n.x * 0.35 + TIME * 0.15)); }
	vec3 base = mix(c, vec3(0.95, 0.96, 1.0), white);
	float metal = (mode > 0.5 && mode < 1.5) ? 1.0 : 0.0;
	// faixa de brilho que corre pela casca (mais rápida com a velocidade)
	float lat = asin(clamp(n.y, -1.0, 1.0));
	float sheen = smoothstep(0.97, 1.0, sin(lat * 2.0 + n.x * 1.5 - TIME * (1.2 + speed * 0.25)));
	vec3 e = c * (fr * (0.45 + speed * 0.03)) * (1.0 - white * 0.6) + vec3(1.0) * sheen * 0.18;
	if (mode > 2.5 && mode < 3.5 && white < 0.5) {
		float st = step(0.97, hash(floor(n * 30.0)));
		base = mix(vec3(0.05, 0.03, 0.18), c, 0.25);
		e += vec3(0.85, 0.95, 1.0) * st * (1.2 + sin(TIME * 5.0 + hash(floor(n * 30.0)) * 20.0));
	}
	float rough = mix(0.22, 0.12, metal);
	if (mode > 3.5 && mode < 4.5 && white < 0.5) {
		// Elétrica: raio em zigue-zague escuro ao redor da metade de cima
		float a = atan(n.z, n.x) / 6.2831853;
		float zz = abs(fract(a * 7.0) - 0.5) * 2.0;
		float ln = 0.42 + zz * 0.28;
		float k = 1.0 - smoothstep(0.045, 0.07, abs(n.y - ln));
		base = mix(base, vec3(0.08, 0.06, 0.12), k);
		e += c * (1.0 - k) * (0.25 + 0.2 * sin(TIME * 9.0 + a * 40.0));
	}
	if (mode > 4.5) {
		// Quicante: borracha com listras
		rough = 0.55;
		float k2 = step(0.5, fract(n.y * 3.2 + 0.25));
		base = mix(base, base * 0.72, k2 * (1.0 - white * 0.5));
	}
	ALBEDO = base;
	METALLIC = metal * 0.9 * (1.0 - white * 0.5);
	ROUGHNESS = rough;
	CLEARCOAT = (mode > 4.5) ? 0.2 : 1.0;
	CLEARCOAT_ROUGHNESS = 0.08;
	EMISSION = e;
	GHOST_ALPHA
}
"""
static var _sphere_sh: Shader
static var _ghost_sh: Shader

func make_sphere(cid: String, bid: String = "el") -> Dictionary:
	var col: Color = Data.el_color(cid)
	var B: Dictionary = {}
	for x in Data.BALLS:
		if x.id == bid and x.has("c"):
			B = x
			col = Color(x.c)
	if _sphere_sh == null:
		_sphere_sh = Shader.new()
		_sphere_sh.code = SPHERE_CODE.replace("GHOST_ALPHA", "")
		_ghost_sh = Shader.new()
		_ghost_sh.code = SPHERE_CODE.replace("render_mode cull_back,", "render_mode blend_mix, depth_draw_always, cull_back,").replace("GHOST_ALPHA", "ALPHA = 0.32 + fr * 0.6;")
	var mode := 1.0 if B.get("metal", 0) else (2.0 if B.get("rainbow", 0) else (3.0 if B.get("stars", 0) else 0.0))
	var fx := str(B.get("fx", ""))
	match fx:
		"pesada":
			mode = 1.0
		"eletrica":
			mode = 4.0
		"quica":
			mode = 5.0
	# esfera de captura lisa: metade de cima colorida, metade de baixo clara, faixa escura e botão no meio
	var root := Node3D.new()
	var spin := Node3D.new()
	root.add_child(spin)
	var hs := SphereMesh.new()
	hs.radius = P.BR
	hs.height = P.BR   # meia esfera: altura = raio (senão fica esticada)
	hs.is_hemisphere = true
	hs.radial_segments = 48
	hs.rings = 16
	var tmat := ShaderMaterial.new()
	tmat.shader = _ghost_sh if fx == "fantasma" else _sphere_sh
	tmat.set_shader_parameter("col", col)
	tmat.set_shader_parameter("mode", mode)
	var top := MeshInstance3D.new()
	top.mesh = hs
	top.material_override = tmat
	spin.add_child(top)
	var bmat2 := tmat.duplicate() as ShaderMaterial
	bmat2.set_shader_parameter("white", 1.0)
	var bot := MeshInstance3D.new()
	bot.mesh = hs
	bot.rotation.x = PI
	bot.material_override = bmat2
	spin.add_child(bot)
	# faixa escura no meio (brilha na cor do elemento ao abrir)
	var band := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = P.BR * 0.95
	tm.outer_radius = P.BR * 1.035
	tm.rings = 48
	tm.ring_segments = 8
	band.mesh = tm
	var bmat := Env3D.mat(Color("#1b1a2a"), 0.6, 0.3, 0.35, col)
	band.material_override = bmat
	spin.add_child(band)
	# botão central (na frente): aro escuro + botão claro com luz do elemento
	var gem := Node3D.new()
	gem.position = Vector3(0, 0, P.BR * 0.97)
	gem.rotation.x = PI / 2
	spin.add_child(gem)
	var rim := MeshInstance3D.new()
	var rc := CylinderMesh.new()
	rc.top_radius = P.BR * 0.34
	rc.bottom_radius = P.BR * 0.34
	rc.height = P.BR * 0.12
	rc.radial_segments = 32
	rim.mesh = rc
	rim.material_override = Env3D.mat(Color("#1b1a2a"), 0.0, 0.3, 0.35)
	gem.add_child(rim)
	var core := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = P.BR * 0.21
	bc.bottom_radius = P.BR * 0.23
	bc.height = P.BR * 0.16
	bc.radial_segments = 32
	core.mesh = bc
	core.position.y = P.BR * 0.03
	var cmat := Env3D.mat(Color(0.96, 0.97, 1.0), 1.2, 0.1, 0.2, col.lightened(0.3))
	core.material_override = cmat
	gem.add_child(core)
	var orb := Node3D.new()   # (compatibilidade com quem gira "orb")
	spin.add_child(orb)
	_sphere_extra(fx, spin, col, band, bmat)
	var gl := Env3D.glow(col, 1.3, 0.35)
	root.add_child(gl)
	return {"g": root, "spin": spin, "top": top, "bot": bot, "band": band, "bmat": bmat, "gem": gem, "glow": gl, "col": col,
		"core": core, "cmat": cmat, "orb": orb, "shell": [tmat, bmat2]}

## peças extras das esferas com mecânica própria (Data.FX_BALLS)
func _sphere_extra(fx: String, spin: Node3D, col: Color, band: MeshInstance3D, bmat: StandardMaterial3D) -> void:
	match fx:
		"quica":
			# dois anéis de borracha (parecem molas) acima e abaixo da faixa
			for y in [0.52, -0.52]:
				var r := MeshInstance3D.new()
				var tm := TorusMesh.new()
				var rr: float = P.BR * sqrt(1.0 - y * y)
				tm.inner_radius = rr * 0.97
				tm.outer_radius = rr * 1.05
				tm.rings = 40
				tm.ring_segments = 6
				r.mesh = tm
				r.position.y = P.BR * y
				r.material_override = Env3D.mat(Color.WHITE, 0.8, 0.0, 0.6, col)
				spin.add_child(r)
		"pesada":
			# faixa grossa de aço com rebites
			band.scale = Vector3(1.04, 2.2, 1.04)
			bmat.albedo_color = Color("#3a3f4d")
			bmat.metallic = 0.9
			for i in range(1, 10):   # i = 0 é o lugar do botão
				var a := TAU * i / 10.0
				var rv := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = P.BR * 0.07
				sm.height = P.BR * 0.14
				sm.radial_segments = 10
				sm.rings = 5
				rv.mesh = sm
				rv.position = Vector3(sin(a), 0, cos(a)) * P.BR * 1.06
				rv.material_override = Env3D.mat(Color("#c9cfdc"), 0.0, 0.95, 0.25)
				spin.add_child(rv)
		"fantasma":
			# núcleo de luz que aparece através da casca transparente
			var c := MeshInstance3D.new()
			var sm2 := SphereMesh.new()
			sm2.radius = P.BR * 0.45
			sm2.height = P.BR * 0.9
			c.mesh = sm2
			c.material_override = Env3D.mat(Color("#efeaff"), 3.0, 0.0, 0.5, col)
			spin.add_child(c)
			bmat.albedo_color = Color(0.3, 0.25, 0.5, 0.5)
			bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		"eletrica":
			# duas antenas no topo
			for sx in [-1.0, 1.0]:
				var an := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.0
				cm.bottom_radius = P.BR * 0.09
				cm.height = P.BR * 0.5
				cm.radial_segments = 8
				an.mesh = cm
				an.position = Vector3(sx * P.BR * 0.42, P.BR * 0.98, 0)
				an.rotation.z = -sx * 0.45
				an.material_override = Env3D.mat(Color("#fff3a0"), 2.0, 0.2, 0.3, col)
				spin.add_child(an)

## velocidade da esfera nos efeitos (brilho, linhas de energia, núcleo)
static func sphere_speed(bd: Dictionary, sp: float, dt: float) -> void:
	if not bd.has("shell"):
		return
	for m in bd.shell:
		(m as ShaderMaterial).set_shader_parameter("speed", sp)
	(bd.cmat as StandardMaterial3D).emission_energy_multiplier = 1.2 + sp * 0.12
	(bd.orb as Node3D).rotate_y(dt * (2.0 + sp * 0.5))
	var g: Sprite3D = bd.glow
	g.pixel_size = (1.3 + minf(sp, 20.0) * 0.06) / 128.0
	Env3D.set_glow_alpha(g, 0.35 + minf(sp, 20.0) * 0.015)

# =========================================================
func _process(dt: float) -> void:
	t += dt
	for r in ramp_fx:
		r.flash = max(0.0, r.flash - dt * 2.5)
		r.m.set_shader_parameter("flash", r.flash)
	for b in turbo_fx:
		b.flash = max(0.0, b.flash - dt * 2.5)
		b.m.emission_energy_multiplier = 2.5 + b.flash * 6
		b.ring.rotation.z += dt * (1.0 + b.flash * 10)
	for b in bump_fx:
		b.flash = max(0.0, b.flash - dt * 2.5)
		b.m.emission_energy_multiplier = 1.0 + b.flash * 6
		b.n.scale = Vector3.ONE * (1 + b.flash * 0.15)
		b.cap.rotation.y += dt
	if aim_ring:
		aim_ring.rotation.y += dt * 1.6
		var s := 1.0 + sin(t * 5) * 0.06
		aim_ring.scale = Vector3(s, 1, s)
	# Titã: respiração, asas e olhos
	if tit_head:
		tit_roar = max(0.0, tit_roar - dt)
		var open: float = 0.15 + sin(t * 1.2) * 0.08 + (0.45 if tit_roar > 0 else 0.0)
		tit_jaw.rotation.x = lerp(tit_jaw.rotation.x, open, min(1.0, dt * 8))
		for w in tit_wings:
			var a: float = sin(t * 1.4) * 0.22
			w.n.transform.basis = Basis(w.ax, a * w.sg) * w.get("rb", Basis())
		for e in tit_eyes:
			Env3D.set_glow_alpha(e, 0.7 + 0.3 * sin(t * 4))
	for o in tit_orbs:
		if o.got:
			if o.dead < 1.0:
				o.dead += dt / 0.45
				o.n.position.y += dt * 4
				o.n.scale = Vector3.ONE * max(0.01, 0.85 * (1 - o.dead))
				if o.dead >= 1.0:
					o.n.visible = false
			continue
		var core: Node3D = o.n.get_node("core")
		core.rotation.y += dt * 2.6
