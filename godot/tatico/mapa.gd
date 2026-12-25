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

func build(parent: Node3D) -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("#0b0626")
	sm.sky_horizon_color = Color("#c04fd0")
	sm.ground_horizon_color = Color("#c04fd0")
	sm.ground_bottom_color = Color("#120b2e")
	sm.sun_angle_max = 0.0
	sm.sky_curve = 0.12
	sky.sky_material = sm
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#8c84d8")
	e.ambient_light_energy = 0.75
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.glow_bloom = 0.08
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color("#3a2a7a")
	e.fog_density = 0.006
	e.fog_sky_affect = 0.0
	env.environment = e
	parent.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, 28, 0)
	sun.light_energy = 1.1
	sun.light_color = Color("#f0e6ff")
	sun.shadow_enabled = Game.cfg.get("gfx", 1) >= 1
	parent.add_child(sun)
	# chão
	_box(parent, Vector3(0, -0.25, 0), Vector3(64, 0.5, 66), Color("#2a2160"), 0.0, false)
	var grid := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(62, 64)
	grid.mesh = pm
	grid.position.y = 0.01
	var gm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_add;
void fragment(){
	vec2 g = abs(fract(UV * vec2(31.0, 32.0)) - 0.5);
	float l = 1.0 - smoothstep(0.46, 0.5, max(g.x, g.y));
	ALBEDO = vec3(0.35, 0.3, 0.9) * (1.0 - l) * 0.35;
}
"""
	gm.shader = sh
	grid.material_override = gm
	parent.add_child(grid)
	for w in WALLS:
		var c := Vector3((w[0] + w[2]) * 0.5, H * 0.5, (w[1] + w[3]) * 0.5)
		var s := Vector3(abs(w[2] - w[0]), H, abs(w[3] - w[1]))
		_box(parent, c, s, Color("#3b2f8a"), 0.0, true)
	for b in BOXES:
		_box(parent, Vector3(b[0], b[3] * 0.5, b[1]), Vector3(b[2], b[3], b[2]), Color("#5b3fb0"), 0.0, true, Color("#ffd23f"))
	# pontos de plantio
	for k in SITES:
		var p: Vector3 = SITES[k]
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = SITE_R - 0.15
		tm.outer_radius = SITE_R
		tm.rings = 64
		ring.mesh = tm
		ring.position = p + Vector3(0, 0.03, 0)
		ring.scale.y = 0.05
		ring.material_override = Env3D.mat(Color("#ff4f7b"), 3.0)
		parent.add_child(ring)
		var lb := Env3D.label3d(k, 220, Color("#ff4f7b"), 24)
		lb.pixel_size = 0.009
		lb.position = p + Vector3(0, 3.0, 0)
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		parent.add_child(lb)
		var o := OmniLight3D.new()
		o.position = p + Vector3(0, 3, 0)
		o.light_color = Color("#ff4f7b")
		o.omni_range = 9.0
		o.light_energy = 1.2
		parent.add_child(o)
	for p in [Vector3(0, 3, 26), Vector3(0, 3, -26), Vector3(0, 3, 0), Vector3(-19, 3, 10), Vector3(19, 3, 10)]:
		var o2 := OmniLight3D.new()
		o2.position = p
		o2.light_color = Color("#5ef0ff")
		o2.omni_range = 12.0
		o2.light_energy = 0.9
		parent.add_child(o2)
	# grafo dos bots
	var i := 0
	for k in WP:
		ids[k] = i
		astar.add_point(i, WP[k])
		i += 1
	for ed in EDGES:
		astar.connect_points(ids[ed[0]], ids[ed[1]])

func _box(parent: Node3D, c: Vector3, s: Vector3, col: Color, emit: float, trim: bool, tcol: Color = Color("#5ef0ff")) -> void:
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
	mi.material_override = Env3D.mat(col, emit, 0.3, 0.6)
	sb.add_child(mi)
	if trim:
		# filete de neon no topo
		var t := MeshInstance3D.new()
		var tb := BoxMesh.new()
		tb.size = Vector3(s.x + 0.04, 0.08, s.z + 0.04)
		t.mesh = tb
		t.position.y = s.y * 0.5
		t.material_override = Env3D.mat(tcol, 2.6)
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sb.add_child(t)

## caminho pelo grafo entre dois pontos quaisquer
func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var a := astar.get_closest_point(from)
	var b := astar.get_closest_point(to)
	var p := astar.get_point_path(a, b)
	p.append(to)
	return p

func nearest_site(p: Vector3) -> String:
	return "A" if p.distance_to(SITES.A) < p.distance_to(SITES.B) else "B"
