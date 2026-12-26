extends RefCounted
## Mapa do protótipo tático (1ª pessoa): "Estação Prisma".
## Ataque nasce ao sul (z +), defesa ao norte (z −). Dois pontos de plantio: A (oeste) e B (leste).
## Paredes e caixas são StaticBody3D (camada 1). Os bots andam por um grafo de pontos (AStar3D).

const H := 4.2                  # altura das paredes
const LAYER_WORLD := 1
const SITES := {"A": Vector3(-18, 0, -13), "B": Vector3(18, 0, -13)}
const SITE_R := 5.0
const SPAWN := {"atk": Vector3(0, 0, 26), "def": Vector3(0, 0, -26)}

# paredes [x0, z0, x1, z1] (altura H) e caixas [x, z, tamanho, altura]
const WALLS := [
	# contorno
	[-31, -33, 31, -32], [-31, 32, 31, 33], [-32, -33, -31, 33], [31, -33, 32, 33],
	# divisória oeste (meio | lado A), portas em z −16..−12 e 2..5
	[-8.5, -22, -7.5, -16], [-8.5, -12, -7.5, 2], [-8.5, 5, -7.5, 20],
	# divisória leste (meio | lado B), portas em z −12..−8 e 8..11
	[7.5, -22, 8.5, -12], [7.5, -8, 8.5, 8], [7.5, 11, 8.5, 20],
	# gargalo do lado A (abertura x −20..−14)
	[-31, 6.5, -20, 7.5], [-14, 6.5, -8.5, 7.5],
	# gargalo do lado B (abertura x 14..20)
	[8.5, 4.5, 14, 5.5], [20, 4.5, 31, 5.5],
	# fundo da defesa: pilares
	[-5, -24, -3, -22], [3, -24, 5, -22],
]
const BOXES := [
	[-3, 10, 2.0, 1.4], [3, -2, 2.0, 2.2], [-2, -18, 2.0, 1.4],
	[-14, -18, 2.0, 1.4], [-23, -9, 2.0, 2.2], [-21, -20, 2.4, 1.2], [-17, 15, 2.0, 1.4],
	[14, -18, 2.0, 1.4], [23, -9, 2.0, 2.2], [21, -20, 2.4, 1.2], [17, 15, 2.0, 1.4],
]
const WP := {
	"AS": Vector3(0, 0, 26), "ASL": Vector3(-18, 0, 24), "ASR": Vector3(18, 0, 24),
	"AL1": Vector3(-19, 0, 12), "AL2": Vector3(-17, 0, 7), "AL3": Vector3(-17, 0, -2),
	"SA": Vector3(-18, 0, -13), "A1": Vector3(-24, 0, -16), "A2": Vector3(-12, 0, -10),
	"M1": Vector3(0, 0, 14), "M2": Vector3(0, 0, 4), "M3": Vector3(0, 0, -6), "M4": Vector3(0, 0, -14),
	"MDA": Vector3(-8, 0, 3.5), "MDB": Vector3(8, 0, 9.5), "MSA": Vector3(-8, 0, -14), "MSB": Vector3(8, 0, -10),
	"BL1": Vector3(19, 0, 12), "BL2": Vector3(17, 0, 5), "BL3": Vector3(17, 0, -2),
	"SB": Vector3(18, 0, -13), "B1": Vector3(24, 0, -16), "B2": Vector3(12, 0, -10),
	"DS": Vector3(0, 0, -27), "DSL": Vector3(-18, 0, -26), "DSR": Vector3(18, 0, -26),
}
const EDGES := [
	["AS", "ASL"], ["AS", "ASR"], ["AS", "M1"], ["ASL", "AL1"], ["AL1", "AL2"], ["AL2", "AL3"], ["AL3", "SA"],
	["SA", "A1"], ["SA", "A2"], ["A2", "MSA"], ["MSA", "M4"], ["M1", "M2"], ["M2", "MDA"], ["MDA", "AL3"], ["MDA", "AL2"],
	["M2", "M3"], ["M3", "M4"], ["M1", "MDB"], ["MDB", "BL2"], ["ASR", "BL1"], ["BL1", "BL2"], ["BL2", "BL3"], ["BL3", "SB"],
	["SB", "B1"], ["SB", "B2"], ["B2", "MSB"], ["MSB", "M3"], ["MSB", "M4"], ["M4", "DS"], ["DS", "DSL"], ["DS", "DSR"],
	["DSL", "SA"], ["DSL", "A1"], ["DSR", "SB"], ["DSR", "B1"],
]
# onde a defesa segura cada ponto, e para onde olha
const HOLD := {
	"A": [[Vector3(-24, 0, -16), Vector3(-17, 0, 7)], [Vector3(-12, 0, -10), Vector3(-17, 0, -2)], [Vector3(-20, 0, -21), Vector3(-8, 0, -14)]],
	"B": [[Vector3(24, 0, -16), Vector3(17, 0, 5)], [Vector3(12, 0, -10), Vector3(17, 0, -2)], [Vector3(20, 0, -21), Vector3(8, 0, -10)]],
}

var astar := AStar3D.new()
var ids := {}

const Grafico = preload("res://tatico/grafico.gd")
const Cenario = preload("res://tatico/cenario.gd")
const TEX := "res://tatico/assets/tex/"
# portas: vãos nas paredes que ganham uma verga em cima [x, z, largura, eixo]
const DOORS := [[-8, -14, 4.0, "z"], [-8, 3.5, 3.0, "z"], [8, -10, 4.0, "z"], [8, 9.5, 3.0, "z"], [-17, 7, 6.0, "x"], [17, 5, 6.0, "x"]]
const BARRELS := [[-29, -30], [-28.2, -30.6], [29, 30], [-29.5, 18], [28.6, -2], [-11, 22], [11.5, -27], [-6, 12], [6.2, -20.5]]
const ZONES := [  # cor do reboco por região [x0, z0, x1, z1, cor]
	[-32, 8, 32, 33, Color("#e9cfa6")], [-8.5, -22, 8.5, 8, Color("#e2ab7c")],
	[-32, -33, -8.5, 8, Color("#dfe3d6")], [8.5, -33, 32, 8, Color("#d7e0e6")], [-32, -33, 32, -22, Color("#ead9bd")],
]
var mats := {}
var barriers: Array = []
var env_res: Environment
var sun_l: DirectionalLight3D

func tmat(name: String, tint: Color, tile: float, rough: float = 1.0, metal: float = 0.0) -> StandardMaterial3D:
	var key := "%s_%s_%.2f" % [name, tint.to_html(), tile]
	if mats.has(key):
		return mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX + name + "_cor.jpg")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load(TEX + name + "_normal.jpg")
	m.normal_scale = 0.7
	m.roughness_texture = load(TEX + name + "_rug.jpg")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GRAYSCALE
	m.roughness = rough
	m.metallic = metal
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 4.0
	m.uv1_scale = Vector3.ONE / tile
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mats[key] = m
	return m

func plain(c: Color, rough: float = 0.6, metal: float = 0.0, emit: float = 0.0) -> StandardMaterial3D:
	var key := "p_%s_%.2f_%.2f_%.1f" % [c.to_html(), rough, metal, emit]
	if mats.has(key):
		return mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit > 0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	mats[key] = m
	return m

func zone_col(p: Vector3) -> Color:
	for z in ZONES:
		if p.x >= z[0] and p.x <= z[2] and p.z >= z[1] and p.z <= z[3]:
			return z[4]
	return Color("#e6d2b0")

func build(parent: Node3D) -> void:
	var gfx: int = Grafico.level()
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("#3a72c4")
	sm.sky_horizon_color = Color("#f1d2ae")
	sm.ground_horizon_color = Color("#e6c8a6")
	sm.ground_bottom_color = Color("#6e7c8a")
	sm.sun_angle_max = 18.0
	sm.sun_curve = 0.08
	sm.sky_energy_multiplier = 1.0
	sky.sky_material = sm
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 0.45
	e.ambient_light_color = Color("#c9bfb2")
	e.ambient_light_energy = 0.85
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.05
	e.ssao_radius = 1.4
	e.ssao_intensity = 2.2
	e.ssao_power = 1.6
	e.sdfgi_use_occlusion = true
	e.sdfgi_energy = 0.9
	e.glow_enabled = true
	e.glow_intensity = 0.35
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.2
	e.fog_enabled = true
	e.fog_light_color = Color("#e8d4bc")
	e.fog_density = 0.0025
	e.fog_aerial_perspective = 0.4
	e.fog_sky_affect = 0.15
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.04
	e.adjustment_contrast = 1.05
	env.environment = e
	env_res = e
	parent.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, -32, 0)
	sun.light_energy = 1.7
	sun.light_color = Color("#ffdcae")
	sun.light_angular_distance = 0.6
	sun.shadow_bias = 0.04
	sun_l = sun
	parent.add_child(sun)
	# chão: concreto, com faixas de concreto sujo nos corredores
	_solid(parent, Vector3(0, -0.25, 0), Vector3(64, 0.5, 66), tmat("concreto", Color("#d8cfc2"), 4.0, 0.9))
	for r in [[-8.5, -22, 8.5, 20], [-31, 7.5, -8.5, 20], [8.5, 5.5, 31, 20]]:
		_deco(parent, Vector3((r[0] + r[2]) * 0.5, 0.005, (r[1] + r[3]) * 0.5), Vector3(r[2] - r[0], 0.01, r[3] - r[1]), tmat("concreto_sujo", Color("#c9bba6"), 5.0))
	for k in SITES:
		var sp: Vector3 = SITES[k]
		_deco(parent, sp + Vector3(0, 0.008, 0), Vector3(11.5, 0.012, 11.5), tmat("asfalto", Color("#9da3ab"), 3.0, 0.85))
		_site_paint(parent, k, sp)
	# paredes
	for w in WALLS:
		var c := Vector3((w[0] + w[2]) * 0.5, 0, (w[1] + w[3]) * 0.5)
		var s := Vector3(abs(w[2] - w[0]), H, abs(w[3] - w[1]))
		var outer: bool = s.x > 60 or s.z > 60
		_wall(parent, c, s, outer)
	for d in DOORS:
		_lintel(parent, d)
	_skyline(parent)
	for b in BOXES:
		_crate(parent, Vector3(b[0], 0, b[1]), b[2], b[3])
	for b in BARRELS:
		_barrel(parent, Vector3(b[0], 0, b[1]))
	_spawn_barrier(parent, -23.0, Color("#ff5a6e"))
	_spawn_barrier(parent, 21.0, Color("#3fe0d0"))
	# luzes quentes nos pontos e no meio
	for p in [Vector3(-21, 3.6, -10), Vector3(21, 3.6, -10), Vector3(0, 3.6, -4), Vector3(-17, 3.4, 8.4), Vector3(17, 3.4, 6.4)]:
		_lamp(parent, p)
	Cenario.build(self, parent)
	# grafo dos bots
	var i := 0
	for k in WP:
		ids[k] = i
		astar.add_point(i, WP[k])
		i += 1
	for ed in EDGES:
		astar.connect_points(ids[ed[0]], ids[ed[1]])
	if Game.arg("nomerge") == "":
		_merge(parent)
	else:
		env_res.set_meta("vp", parent.get_viewport())
	apply_gfx(gfx)

## qualidade gráfica: 0 baixo, 1 médio, 2 alto, 3 ultra
func apply_gfx(gfx: int) -> void:
	Grafico.apply(env_res.get_meta("vp") if env_res.has_meta("vp") else null, env_res, sun_l, gfx)

## junta as peças paradas do cenário em poucas malhas (uma por material, sombra e região de 40 m).
## Peças de cor lisa (sem textura nem brilho) com o mesmo acabamento viram uma malha só, com a cor em
## cada vértice. As colisões continuam separadas. Isso corta centenas de chamadas de desenho por quadro.
func _merge(parent: Node3D) -> void:
	env_res.set_meta("vp", parent.get_viewport())
	var inv := parent.global_transform.affine_inverse()
	var groups := {}
	var count := 0
	var vc_mats := {}
	for n in parent.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.visible or mi.has_meta("keep") or mi.material_override == null:
			continue
		if not (mi.mesh is PrimitiveMesh):
			continue
		var par := mi.get_parent()
		if par and par.get_parent() and par is StaticBody3D and barriers.has(par):
			continue
		var xf: Transform3D = inv * mi.global_transform
		var cell := Vector2i(floori((xf.origin.x + 32.0) / 40.0), floori((xf.origin.z + 33.0) / 40.0))
		var mat: Material = mi.material_override
		var key: Array
		var col := Color.WHITE
		var sm := mat as StandardMaterial3D
		if sm and sm.albedo_texture == null and not sm.emission_enabled and sm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			var fk := "vc_%.2f_%.2f" % [sm.roughness, sm.metallic]
			if not vc_mats.has(fk):
				var vm := StandardMaterial3D.new()
				vm.vertex_color_use_as_albedo = true
				vm.vertex_color_is_srgb = true
				vm.roughness = sm.roughness
				vm.metallic = sm.metallic
				vc_mats[fk] = vm
			mat = vc_mats[fk]
			col = sm.albedo_color
			key = [fk, mi.cast_shadow, cell]
		else:
			key = [mat.get_instance_id(), mi.cast_shadow, cell]
		if not groups.has(key):
			groups[key] = {"m": mat, "sh": mi.cast_shadow, "list": [], "vc": mat != mi.material_override}
		groups[key].list.append([mi, xf, col])
	for key in groups:
		var g: Dictionary = groups[key]
		if g.list.size() < 2 and not g.vc:
			continue
		var st := SurfaceTool.new()
		if g.vc:
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for it in g.list:
				var arr: Array = (it[0].mesh as PrimitiveMesh).get_mesh_arrays()
				var xf: Transform3D = it[1]
				var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var N: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
				var I: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
				var nb := xf.basis.inverse().transposed()
				var c: Color = it[2]
				if I.is_empty():
					I = PackedInt32Array(range(V.size()))
				for idx in I:
					st.set_color(c)
					st.set_normal((nb * N[idx]).normalized())
					st.add_vertex(xf * V[idx])
		else:
			for it in g.list:
				st.append_from(it[0].mesh, 0, it[1])
		var out := MeshInstance3D.new()
		out.mesh = st.commit()
		out.material_override = g.m
		out.cast_shadow = g.sh
		parent.add_child(out)
		for it in g.list:
			it[0].queue_free()
			count += 1
	if Game.arg("auto") != "":
		print("MAPA juntou %d peças em %d malhas" % [count, groups.size()])

func set_barriers(on: bool) -> void:
	for b in barriers:
		b.visible = on
		var cs: CollisionShape3D = b.get_node("C")
		cs.disabled = not on

func _solid(parent: Node3D, c: Vector3, s: Vector3, m: Material) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = LAYER_WORLD
	sb.collision_mask = 0
	sb.position = c
	parent.add_child(sb)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = s
	cs.shape = bs
	sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = s
	mi.mesh = bm
	mi.material_override = m
	sb.add_child(mi)
	return sb

func _deco(parent: Node3D, c: Vector3, s: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = s
	mi.mesh = bm
	mi.material_override = m
	mi.position = c
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if s.y < 0.05 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi

## parede de reboco com rodapé de concreto e cornija no topo
func _wall(parent: Node3D, c: Vector3, s: Vector3, outer: bool) -> void:
	var h := 7.0 if outer else H
	var col := zone_col(c)
	var body := _solid(parent, Vector3(c.x, h * 0.5, c.z), Vector3(s.x, h, s.z), tmat("tijolo", Color("#e3b9a0"), 2.2) if outer else tmat("reboco", col, 3.0))
	body.set_meta("wall", true)
	var g := 0.05
	_deco(parent, Vector3(c.x, 0.35, c.z), Vector3(s.x + g * 2, 0.7, s.z + g * 2), tmat("concreto_sujo", Color("#a99c8c"), 2.0))
	_deco(parent, Vector3(c.x, h - 0.1, c.z), Vector3(s.x + 0.16, 0.2, s.z + 0.16), plain(Color("#f4ece0"), 0.7))
	_deco(parent, Vector3(c.x, h - 0.26, c.z), Vector3(s.x + 0.1, 0.12, s.z + 0.1), plain(Color("#cdbfae"), 0.7))
	# colunas ao longo das paredes compridas
	var long := maxf(s.x, s.z)
	if long > 7.0:
		var along_x := s.x > s.z
		var n := int(long / 6.0)
		for i in range(1, n + 1):
			var t := -long * 0.5 + long * float(i) / float(n + 1)
			var off := Vector3(t, 0, 0) if along_x else Vector3(0, 0, t)
			var cs := Vector3(0.6, h - 0.3, s.z + 0.24) if along_x else Vector3(s.x + 0.24, h - 0.3, 0.6)
			_deco(parent, Vector3(c.x, (h - 0.3) * 0.5, c.z) + off, cs, tmat("tijolo", Color("#e3b9a0"), 2.2) if outer else tmat("reboco", col.darkened(0.12), 3.0))
	if not outer:
		# faixa colorida na altura do peito (ajuda a se localizar)
		var stripe := Color("#2fb5a6") if c.x < -8 else (Color("#e26a4a") if c.x > 8 else Color("#3a6fb8"))
		_deco(parent, Vector3(c.x, 1.35, c.z), Vector3(s.x + 0.03, 0.12, s.z + 0.03), plain(stripe, 0.5))

## prédios ao redor do mapa (só visual) para o horizonte não ficar vazio
func _skyline(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var cols := [Color("#e8d2b0"), Color("#d9b08a"), Color("#c9d3d6"), Color("#e2c3a3"), Color("#b9c4cc")]
	var win := plain(Color("#2b3a4a"), 0.15, 0.6)
	for i in 34:
		var a := float(i) / 34.0 * TAU + rng.randf_range(-0.05, 0.05)
		var dist := rng.randf_range(48.0, 70.0)
		var p := Vector3(cos(a) * dist * 1.05, 0, sin(a) * dist)
		var w := rng.randf_range(8.0, 16.0)
		var h := rng.randf_range(9.0, 26.0)
		var d := rng.randf_range(8.0, 14.0)
		var b := _deco(parent, p + Vector3(0, h * 0.5, 0), Vector3(w, h, d), tmat("reboco", cols[i % cols.size()], 4.0))
		b.rotation.y = -a + PI * 0.5
		# faixas de janelas
		var rows := int(h / 3.2)
		for r in rows:
			var wn := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(w * 0.84, 1.1, d + 0.06)
			wn.mesh = bm
			wn.material_override = win
			wn.position = Vector3(0, -h * 0.5 + 2.2 + r * 3.2, 0)
			wn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			b.add_child(wn)
		var roof := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(w + 0.4, 0.5, d + 0.4)
		roof.mesh = rm
		roof.position.y = h * 0.5 + 0.25
		roof.material_override = plain(Color("#f2ebe0"), 0.7)
		b.add_child(roof)

func _lintel(parent: Node3D, d: Array) -> void:
	var w: float = d[2]
	var s := Vector3(1.2, 1.1, w + 0.6) if d[3] == "z" else Vector3(w + 0.6, 1.1, 1.2)
	_solid(parent, Vector3(d[0], H - 0.55, d[1]), s, tmat("reboco", zone_col(Vector3(d[0], 0, d[1])).darkened(0.08), 3.0))
	_deco(parent, Vector3(d[0], H - 1.15, d[1]), s * Vector3(1.06, 0.0, 1.0) + Vector3(0, 0.12, 0), tmat("madeira", Color("#8a5a36"), 1.5))
	# pilares de metal nos lados do vão
	for sgn in [-1.0, 1.0]:
		var off := Vector3(0, 0, sgn * (w * 0.5 + 0.12)) if d[3] == "z" else Vector3(sgn * (w * 0.5 + 0.12), 0, 0)
		_deco(parent, Vector3(d[0], (H - 1.1) * 0.5, d[1]) + off, Vector3(1.25, H - 1.1, 0.16) if d[3] == "z" else Vector3(0.16, H - 1.1, 1.25), tmat("metal", Color("#5d6470"), 1.0, 0.5, 0.7))

## caixa de madeira com moldura
func _crate(parent: Node3D, p: Vector3, size: float, h: float) -> void:
	var wood := tmat("madeira", Color("#c08a5a"), 1.2, 0.85)
	var frame := tmat("madeira", Color("#7a4f2e"), 1.0, 0.9)
	_solid(parent, p + Vector3(0, h * 0.5, 0), Vector3(size, h, size), wood)
	var t := 0.12
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_deco(parent, p + Vector3(sx * (size * 0.5 - t * 0.4), h * 0.5, sz * (size * 0.5 - t * 0.4)), Vector3(t, h + 0.01, t), frame)
	for y in [0.06, h - 0.06]:
		_deco(parent, p + Vector3(0, y, 0), Vector3(size + 0.03, t, size + 0.03), frame)
	# faixa diagonal pintada
	var lbl := _deco(parent, p + Vector3(0, h * 0.5, size * 0.5 + 0.005), Vector3(size * 0.6, 0.14, 0.01), plain(Color("#f2c14e"), 0.6))
	lbl.rotation.z = 0.6

func _barrel(parent: Node3D, p: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = LAYER_WORLD
	sb.position = p + Vector3(0, 0.6, 0)
	parent.add_child(sb)
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 0.42
	cy.height = 1.2
	cs.shape = cy
	sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.42
	cm.bottom_radius = 0.42
	cm.height = 1.2
	mi.mesh = cm
	var cols := [Color("#2f7d6d"), Color("#c4543a"), Color("#3c5f9e")]
	mi.material_override = tmat("metal", cols[absi(int(p.x * 7 + p.z * 3)) % 3], 0.8, 0.55, 0.6)
	sb.add_child(mi)
	for y in [-0.35, 0.35]:
		var r := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.41
		tm.outer_radius = 0.45
		r.mesh = tm
		r.position.y = y
		r.material_override = plain(Color("#3a3d44"), 0.4, 0.8)
		sb.add_child(r)

func _site_paint(parent: Node3D, k: String, sp: Vector3) -> void:
	var paint := plain(Color("#f0b429"), 0.7)
	var half := 5.4
	for e in [[Vector3(0, 0, -half), Vector3(half * 2, 0.02, 0.18)], [Vector3(0, 0, half), Vector3(half * 2, 0.02, 0.18)], [Vector3(-half, 0, 0), Vector3(0.18, 0.02, half * 2)], [Vector3(half, 0, 0), Vector3(0.18, 0.02, half * 2)]]:
		_deco(parent, sp + e[0] + Vector3(0, 0.02, 0), e[1], paint)
	var lb := Label3D.new()
	lb.text = k
	lb.font_size = 512
	lb.pixel_size = 0.009
	lb.outline_size = 0
	lb.modulate = Color(0.95, 0.72, 0.18, 0.85)
	lb.rotation.x = -PI * 0.5
	lb.position = sp + Vector3(0, 0.03, 0)
	lb.shaded = true
	lb.double_sided = false
	lb.font = load("res://assets/fonts/chakra-bold.woff2")
	parent.add_child(lb)
	# placa grande na parede do fundo, atrás do ponto
	var plate := _deco(parent, Vector3(sp.x, 4.2, -31.9), Vector3(3.2, 3.2, 0.12), plain(Color("#1e2733"), 0.5))
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sign := Label3D.new()
	sign.text = k
	sign.font_size = 256
	sign.pixel_size = 0.011
	sign.modulate = Color("#f0b429")
	sign.outline_size = 0
	sign.font = lb.font
	sign.shaded = false
	sign.position = Vector3(sp.x, 4.2, -31.82)
	parent.add_child(sign)

func _spawn_barrier(parent: Node3D, z: float, col: Color) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 4      # só bloqueia combatentes
	sb.position = Vector3(0, H * 0.5, z)
	parent.add_child(sb)
	var cs := CollisionShape3D.new()
	cs.name = "C"
	var bs := BoxShape3D.new()
	bs.size = Vector3(62, H, 0.3)
	cs.shape = bs
	sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(62, H, 0.05)
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, 0.06)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 0.15
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	sb.add_child(mi)
	# faixas de luz no chão e no alto marcam a barreira
	for y in [-H * 0.5 + 0.04, H * 0.5 - 0.05]:
		var bar := MeshInstance3D.new()
		var bb := BoxMesh.new()
		bb.size = Vector3(62, 0.05, 0.06)
		bar.mesh = bb
		bar.position.y = y
		bar.material_override = plain(col, 0.4, 0.0, 1.4)
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sb.add_child(bar)
	barriers.append(sb)

func _lamp(parent: Node3D, p: Vector3) -> void:
	var o := OmniLight3D.new()
	o.position = p
	o.light_color = Color("#ffd29a")
	o.light_energy = 1.4
	o.omni_range = 9.0
	o.shadow_enabled = false
	parent.add_child(o)
	var bulb := _deco(parent, p + Vector3(0, 0.15, 0), Vector3(0.35, 0.12, 0.35), plain(Color("#ffe2b0"), 0.3, 0.0, 4.0))
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## caminho pelo grafo entre dois pontos quaisquer
func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var a := astar.get_closest_point(from)
	var b := astar.get_closest_point(to)
	var p := astar.get_point_path(a, b)
	p.append(to)
	return p

func nearest_site(p: Vector3) -> String:
	return "A" if p.distance_to(SITES.A) < p.distance_to(SITES.B) else "B"
