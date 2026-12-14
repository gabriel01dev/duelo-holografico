extends Node3D
## Modo História — Capítulo 1: A Floresta do Guardião.
## Mundo em grade (vila, trilha, mato alto, clareira), treinadores com linha de visão,
## criaturas selvagens, loja, baús e o guardião. Os duelos acontecem no Campo de Portais.

const MW := 30
const MH := 50
const STEP := 0.2
const CAM_OFF := Vector3(0, 7.6, 7.0)
const SKEY := "dh-story-v1"
const DIRS := {"up": Vector2i(0, -1), "down": Vector2i(0, 1), "left": Vector2i(-1, 0), "right": Vector2i(1, 0)}
const ROT := {"down": 0.0, "up": PI, "left": -PI / 2, "right": PI / 2}
const SOLID := ["T", "W", "F", "r", "H", "S", "c", "X"]

const HOUSES := [
	{"id": "home", "x0": 4, "y0": 41, "x1": 8, "y1": 43, "door": Vector2i(6, 44), "wall": "#f1e3c6", "roof": "#d0533a", "h": 1.9},
	{"id": "lab", "x0": 18, "y0": 36, "x1": 24, "y1": 38, "door": Vector2i(21, 39), "wall": "#dfe8f2", "roof": "#3a7bd5", "h": 2.3},
	{"id": "shop", "x0": 20, "y0": 43, "x1": 24, "y1": 45, "door": Vector2i(22, 46), "wall": "#f6efe0", "roof": "#2f9e6a", "h": 2.0},
]
const SIGNS := {
	"12,35": ["Vila Raiz — onde toda jornada começa.", "Root Village — where every journey begins."],
	"19,47": ["Loja da Vila: esferas, tônicos e cartas.", "Village Shop: spheres, tonics and cards."],
	"16,31": ["Trilha da Floresta e Clareira do Guardião, ao norte. Cuidado com o mato alto!", "Forest Trail and Guardian's Clearing, to the north. Beware of tall grass!"],
	"16,10": ["Clareira do Guardião. Só desafie o guardião com uma equipe preparada.", "Guardian's Clearing. Only challenge the guardian with a ready team."],
}
const REG := {"vila": ["Vila Raiz", "Root Village"], "trilha": ["Trilha da Floresta", "Forest Trail"], "clareira": ["Clareira do Guardião", "Guardian's Clearing"]}
const STARTERS := ["c1", "c12", "c13"]
const RIVAL_PICK := {"c1": "c12", "c12": "c13", "c13": "c1"}
const WILD := [["c2", 3], ["c3", 3], ["c9", 2], ["c7", 2], ["c14", 2], ["c15", 1]]
const WILD_CLEAR := [["c11", 2], ["c10", 2], ["c16", 1]]
const ITEMS := {
	"sphere": {"n": ["Esfera Vazia", "Empty Sphere"], "d": ["Captura uma criatura selvagem vencida.", "Captures a defeated wild creature."], "price": 100},
	"tonic": {"n": ["Tônico de Poder", "Power Tonic"], "d": ["+40 de Poder para a equipe no próximo duelo.", "+40 Power for your team in the next duel."], "price": 150},
	"gate": {"n": ["Carta de Portal", "Portal Card"], "d": ["Libera uma carta de portal nova.", "Unlocks a new portal card."], "price": 200},
	"hab": {"n": ["Carta de Habilidade", "Ability Card"], "d": ["Libera uma habilidade nova.", "Unlocks a new ability."], "price": 250},
}
const SHOP_MON := [["c5", ""], ["c8", ""], ["c6", "lyra"], ["starters", "lyra"], ["c4", "bran"], ["c16", "bran"]]
const BALL_SHOP := [["ouro", 300], ["arco", 450], ["galaxia", 600]]
const CHEST_LOOT := {"3,21": ["sphere", 2], "26,13": ["tonic", 1], "12,2": ["coins", 250]}
const NPC0 := [
	{"id": "oren", "name": ["Mestre Oren", "Master Oren"], "x": 20, "y": 41, "f": "up", "av": "dante", "role": "mentor"},
	{"id": "zeca", "name": ["Zeca", "Zeca"], "x": 13, "y": 35, "f": "right", "av": "kael", "role": "guard"},
	{"id": "lia", "name": ["Dona Lia", "Mrs. Lia"], "x": 9, "y": 46, "f": "down", "av": "iara", "talk": [["Dizem que a Fenda no céu cresce um pouco a cada noite…", "They say the Rift in the sky grows a little every night…"], ["Se cansar, descanse em casa. Lá você também salva o progresso.", "If you get tired, rest at home. You can save there too."]]},
	{"id": "nico", "name": ["Nico", "Nico"], "x": 25, "y": 39, "f": "left", "av": "yumi", "talk": [["No mato alto aparecem criaturas selvagens! Vença e use uma Esfera Vazia para capturar.", "Wild creatures hide in tall grass! Win and use an Empty Sphere to catch one."]]},
	{"id": "teo", "name": ["Guarda Téo", "Ranger Téo"], "x": 17, "y": 30, "f": "left", "av": "dante", "talk": [["Os treinadores da trilha desafiam quem passa na frente deles.", "Trail trainers challenge anyone who walks in front of them."], ["Arremesso Forte dá Poder extra; a curva desvia das criaturas no caminho.", "Power shots add Power; curve shots dodge creatures in the way."]]},
	{"id": "pi", "name": ["Pi", "Pi"], "x": 7, "y": 26, "f": "down", "av": "kael", "trainer": 1, "range": 4, "team": ["c9"], "extra": 0, "coins": 120,
		"pre": [["Ei! Seus olhos cruzaram os meus. Duelo!", "Hey! Our eyes met. Duel!"]], "post": [["Perdi… Seus arremessos são bons.", "I lost… Nice throws."]]},
	{"id": "tito", "name": ["Tito", "Tito"], "x": 14, "y": 23, "f": "left", "av": "rafa", "trainer": 1, "range": 4, "team": ["c3", "c14"], "extra": 20, "coins": 150,
		"pre": [["Eu treino aqui todo dia. Mostre o que sabe!", "I train here every day. Show me what you've got!"]], "post": [["Uau. Vou precisar de cartas melhores.", "Wow. I need better cards."]]},
	{"id": "mara", "name": ["Mara", "Mara"], "x": 21, "y": 18, "f": "down", "av": "iara", "trainer": 1, "range": 4, "team": ["c11", "c7", "c15"], "extra": 30, "coins": 200,
		"pre": [["A clareira fica logo ali. Antes, passe por mim!", "The clearing is just ahead. Get past me first!"]], "post": [["Você está pronto para o guardião… talvez.", "You might be ready for the guardian… maybe."]]},
	{"id": "lyra", "rival": 1, "x": 14, "y": 13, "f": "down", "av": "yumi", "trainer": 1, "range": 3, "extra": 40, "coins": 300},
	{"id": "bran", "boss": 1, "x": 14, "y": 4, "f": "down", "av": "rafa", "trainer": 1, "range": 2, "extra": 60, "coins": 500},
]

var G: Array = []            # G[y][x] = caractere do mapa
var S: Dictionary            # progresso da história
var cast := {}               # id do NPC -> duelista usado
var pl: Dictionary           # jogador {n, x, y, f}
var fol = null               # criatura que segue o jogador
var npcs: Array = []
var chests := {}
var mv = null                # movimento em andamento
var busy := false
var cam: Camera3D
var t := 0.0
var held := ""
var turn_t := 0.0
var bump_t := 0.0
var last_reg := ""
var on := false

# interface
var ui: Control
var hud_coins: Label
var hud_reg: Label
var dlg: PanelContainer
var dlg_name: Label
var dlg_text: Label
var dlg_pic: TextureRect
var dlg_opts: HBoxContainer
var panel_layer: Control
var fade_rect: ColorRect
signal _adv(v)
var _dlg_wait_opts := false

# ================= início =================
func _ready() -> void:
	_map()
	_load()
	cast = _cast()
	_world()
	_build_ui()
	Sfx.music("hero")
	if S.get("pending") is Dictionary and not (S.pending as Dictionary).is_empty():
		_spawn_all()
		on = true
		await get_tree().process_frame
		await _after_duel()
	else:
		_title()

func _load() -> void:
	var v = St.K.get(SKEY)
	S = _fresh()
	if v is Dictionary and int(v.get("v", 0)) == 1:
		S.merge(v, true)

func _fresh() -> Dictionary:
	return {"v": 1, "started": false, "av": "", "x": 6, "y": 45, "f": "down", "coins": 300, "team": [], "box": [], "items": {"sphere": 0, "tonic": 0},
		"gates": ["l1", "l2", "l3", "l4"], "habs": ["a16", "a15", "a6"], "dG": ["l1", "l2", "l3"], "dH": ["a16", "a15", "a6"],
		"beaten": {}, "chests": {}, "badge": 0, "tonicOn": false, "wins": 0, "caught": 0, "done": false, "pending": {}}

func save(quiet: bool = true) -> void:
	St.K[SKEY] = S
	St.save()
	if not quiet:
		Game.toast(Game.L("Progresso salvo.", "Progress saved."))

func L2(p) -> String:
	return St.L(p)

# ================= mapa =================
func _map() -> void:
	G.clear()
	for y in MH:
		var row := []
		row.resize(MW)
		row.fill("T")
		G.append(row)
	var rect := func(x0, y0, x1, y1, ch):
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				if y >= 0 and y < MH and x >= 0 and x < MW:
					G[y][x] = ch
	var put := func(x, y, ch):
		if y >= 0 and y < MH and x >= 0 and x < MW:
			G[y][x] = ch
	rect.call(5, 1, 24, 10, "."); rect.call(6, 2, 23, 9, ".")
	rect.call(12, 11, 18, 16, "."); rect.call(17, 13, 27, 24, "."); rect.call(5, 20, 23, 24, ".")
	rect.call(2, 21, 13, 32, "."); rect.call(13, 29, 16, 33, ".")
	rect.call(2, 24, 5, 31, "\""); rect.call(8, 25, 12, 28, "\""); rect.call(9, 20, 13, 21, "\"")
	rect.call(22, 16, 26, 23, "\""); rect.call(17, 17, 19, 20, "\""); rect.call(7, 6, 10, 8, "\""); rect.call(19, 6, 22, 8, "\"")
	rect.call(14, 29, 15, 33, ","); rect.call(6, 29, 15, 30, ","); rect.call(6, 22, 7, 30, ",")
	rect.call(6, 22, 21, 23, ","); rect.call(20, 14, 21, 23, ","); rect.call(14, 14, 21, 15, ",")
	rect.call(14, 4, 15, 15, ",")
	rect.call(9, 31, 12, 32, "W")
	for p in [[10, 25], [3, 22], [24, 13], [17, 13], [25, 21], [11, 21]]:
		put.call(p[0], p[1], "T")
	for p in [[12, 24], [23, 24], [26, 14], [6, 3], [23, 3], [6, 9], [23, 9], [16, 12]]:
		put.call(p[0], p[1], "r")
	for p in [[9, 4], [10, 3], [19, 3], [20, 4], [12, 8], [17, 8], [4, 21], [18, 21], [26, 18]]:
		put.call(p[0], p[1], "f")
	put.call(3, 21, "c"); put.call(26, 13, "c"); put.call(12, 2, "c")
	put.call(16, 31, "S"); put.call(16, 10, "S")
	rect.call(14, 0, 15, 0, "X"); rect.call(14, 1, 15, 3, ",")
	rect.call(1, 34, 28, 49, "F"); rect.call(2, 35, 27, 48, ".")
	rect.call(14, 34, 15, 34, ","); rect.call(14, 35, 15, 47, ",")
	rect.call(4, 41, 8, 43, "H"); put.call(6, 44, "D")
	rect.call(18, 36, 24, 38, "H"); put.call(21, 39, "D")
	rect.call(20, 43, 24, 45, "H"); put.call(22, 46, "D")
	rect.call(16, 40, 21, 40, ","); rect.call(6, 45, 6, 47, ","); rect.call(6, 47, 22, 47, ","); put.call(22, 47, ",")
	rect.call(3, 36, 7, 38, "W")
	for p in [[9, 36], [10, 37], [25, 40], [26, 41], [3, 47], [11, 43], [17, 45], [26, 47], [9, 39]]:
		put.call(p[0], p[1], "f")
	put.call(12, 35, "S"); put.call(19, 47, "S")

func tile(x: int, y: int) -> String:
	if y < 0 or y >= MH or x < 0 or x >= MW:
		return "T"
	return G[y][x]

static func region(y: int) -> String:
	return "vila" if y >= 34 else ("clareira" if y <= 10 else "trilha")

static func tw(x: int, y: int) -> Vector3:
	return Vector3(x + 0.5 - MW / 2.0, 0, y + 0.5 - MH / 2.0)

func npc_at(x: int, y: int):
	for n in npcs:
		if not n.get("gone", false) and n.x == x and n.y == y:
			return n
	return null

func walkable(x: int, y: int) -> bool:
	if SOLID.has(tile(x, y)):
		return false
	if npc_at(x, y) != null:
		return false
	return true

func _cast() -> Dictionary:
	var used := [S.av]
	var avfor := func(pref: String) -> String:
		if not used.has(pref):
			return pref
		for a in Data.AVS:
			if not used.has(a.id):
				return a.id
		return pref
	var r: String = avfor.call("yumi")
	used.append(r)
	var b: String = avfor.call("rafa")
	used.append(b)
	var others := []
	for a in Data.AVS:
		if a.id != S.av:
			others.append(a.id)
	var out := {}
	for n in NPC0:
		if n.get("rival", 0):
			out[n.id] = r
		elif n.get("boss", 0):
			out[n.id] = b
		elif others.has(n.av):
			out[n.id] = n.av
		else:
			out[n.id] = others[(n.id.unicode_at(0) + n.id.length()) % maxi(1, others.size())] if others.size() else n.av
	return out

func npc_name(d: Dictionary) -> String:
	if d.get("rival", 0) or d.get("boss", 0):
		return Data.hero_name(cast[d.id]).split(" ")[0]
	return L2(d.name)

func who(n) -> Dictionary:
	if n == null:
		return {}
	return {"name": npc_name(n.def), "av": cast[n.def.id]}

# ================= cenário 3D =================
func _world() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("#5aa8ff")
	sm.sky_horizon_color = Color("#cfeaff")
	sm.ground_horizon_color = Color("#cfeaff")
	sm.ground_bottom_color = Color("#2f5a2a")
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.55
	e.ambient_light_sky_contribution = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 6.0
	e.glow_enabled = true
	e.glow_intensity = 0.7
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.3
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.fog_enabled = true
	e.fog_light_color = Color("#9fd0ff")
	e.fog_density = 0.005
	e.fog_sky_affect = 0.0
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.2
	e.adjustment_contrast = 1.1
	if Game.cfg.gfx >= 2:
		e.ssao_enabled = true
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#fff0d8")
	sun.light_energy = 1.25
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	add_child(sun)
	_ground()
	_props()
	cam = Camera3D.new()
	cam.fov = 45
	add_child(cam)
	cam.position = tw(14, 40) + CAM_OFF + Vector3(0, 2, 2)
	cam.look_at(tw(14, 40))

func _ground() -> void:
	var px := 8
	var img := Image.create(MW * px, MH * px, false, Image.FORMAT_RGB8)
	for y in MH:
		for x in MW:
			var ch := tile(x, y)
			var base: Color
			match ch:
				",", "D":
					base = Color("#d8b77a")
				"W":
					base = Color("#2f74c0")
				"\"":
					base = Color("#3f8f3a")
				"H":
					base = Color("#9c8a6a")
				"X":
					base = Color("#6a4fa8")
				_:
					base = Color("#5fae4a") if region(y) != "clareira" else Color("#58b86a")
			for j in px:
				for i in px:
					var h := _hash(x * px + i, y * px + j)
					var c := base.darkened(h * 0.12) if ch != "W" else base.lightened(h * 0.1)
					img.set_pixel(x * px + i, y * px + j, c)
	var tex := ImageTexture.create_from_image(img)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(MW, MH)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.95
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mi.material_override = m
	add_child(mi)
	# chão de fora do mapa
	var out := MeshInstance3D.new()
	var om := PlaneMesh.new()
	om.size = Vector2(160, 160)
	out.mesh = om
	out.position.y = -0.02
	out.material_override = Env3D.mat(Color("#2f6a2a"), 0.0, 0.0, 1.0)
	add_child(out)

static func _hash(x: int, y: int) -> float:
	var s := sin(x * 127.1 + y * 311.7) * 43758.5453
	return s - floor(s)

func _mm(mesh: Mesh, xfs: Array, cols: Array, mat: Material) -> void:
	if xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = cols.size() > 0
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		if cols.size():
			mm.set_instance_color(i, cols[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	add_child(mi)

func _vc_mat(rough: float = 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = rough
	return m

func _props() -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.09
	trunk.bottom_radius = 0.13
	trunk.height = 0.7
	trunk.radial_segments = 6
	var pine := CylinderMesh.new()
	pine.top_radius = 0.0
	pine.bottom_radius = 0.62
	pine.height = 1.25
	pine.radial_segments = 7
	var round := SphereMesh.new()
	round.radius = 0.6
	round.height = 1.05
	round.radial_segments = 8
	round.rings = 5
	var tx := []
	var px := []
	var pc := []
	var rx := []
	var rc := []
	var grass_x := []
	var grass_c := []
	var post_x := []
	var rock_x := []
	var flower_x := []
	var flower_c := []
	var water_x := []
	for y in range(-4, MH + 4):
		for x in range(-4, MW + 4):
			var ch := tile(x, y)
			var p := tw(x, y)
			var h := _hash(x, y)
			match ch:
				"T":
					var s := 0.85 + h * 0.4
					var off := Vector3((h - 0.5) * 0.3, 0, (_hash(y, x) - 0.5) * 0.3)
					tx.append(Transform3D(Basis().scaled(Vector3.ONE * s), p + off + Vector3(0, 0.35 * s, 0)))
					if h < 0.55:
						px.append(Transform3D(Basis().scaled(Vector3.ONE * s), p + off + Vector3(0, 1.15 * s, 0)))
						pc.append(Color("#2f7a3a").lerp(Color("#3f9a46"), _hash(y, x)))
					else:
						rx.append(Transform3D(Basis().scaled(Vector3.ONE * s), p + off + Vector3(0, 1.05 * s, 0)))
						rc.append(Color("#4aa040").lerp(Color("#6cc24a"), _hash(y, x)))
				"\"":
					for k in 3:
						var o := Vector3((_hash(x * 3 + k, y) - 0.5) * 0.7, 0, (_hash(y * 3 + k, x) - 0.5) * 0.7)
						grass_x.append(Transform3D(Basis(Vector3.UP, h * 6 + k).scaled(Vector3.ONE * (0.8 + _hash(k, x + y) * 0.5)), p + o))
						grass_c.append(Color("#2f8a30").lerp(Color("#5cc23a"), _hash(x + k, y)))
				"F":
					post_x.append(Transform3D(Basis(), p + Vector3(0, 0.3, 0)))
				"r":
					rock_x.append(Transform3D(Basis(Vector3.UP, h * 6).scaled(Vector3(1, 0.8, 1)), p + Vector3(0, 0.22, 0)))
				"f":
					for k in 3:
						flower_x.append(Transform3D(Basis(), p + Vector3((_hash(k, x) - 0.5) * 0.6, 0.1, (_hash(y, k) - 0.5) * 0.6)))
						flower_c.append([Color("#ff6fa8"), Color("#ffd166"), Color("#ffffff"), Color("#a77bff")][(x + y + k) % 4])
				"W":
					water_x.append(Transform3D(Basis(), p + Vector3(0, 0.03, 0)))
				"S":
					_sign(p)
				"c":
					_chest(x, y, p)
				"X":
					_rift(p)
	var bark := Env3D.mat(Color("#6a4528"), 0.0, 0.0, 0.9)
	_mm(trunk, tx, [], bark)
	_mm(pine, px, pc, _vc_mat())
	_mm(round, rx, rc, _vc_mat())
	# mato alto (balança com o vento)
	var gsh := Shader.new()
	gsh.code = "shader_type spatial;\nrender_mode cull_disabled;\nvarying vec3 col;\nvoid vertex(){ col = COLOR.rgb; vec3 wp = MODEL_MATRIX[3].xyz; VERTEX.x += sin(TIME * 2.2 + wp.x * 0.7 + wp.z * 0.5) * VERTEX.y * 0.18; }\nvoid fragment(){ ALBEDO = col * (0.75 + 0.35 * UV.y); ROUGHNESS = 0.8; }\n"
	var gm := ShaderMaterial.new()
	gm.shader = gsh
	_mm(_tuft(), grass_x, grass_c, gm)
	var post := BoxMesh.new()
	post.size = Vector3(0.14, 0.6, 0.14)
	_mm(post, post_x, [], Env3D.mat(Color("#a8794a"), 0.0, 0.0, 0.8))
	var rail := BoxMesh.new()
	rail.size = Vector3(1.0, 0.08, 0.06)
	var rx2 := []
	for y in MH:
		for x in MW:
			if tile(x, y) == "F":
				if tile(x + 1, y) == "F":
					rx2.append(Transform3D(Basis(), tw(x, y) + Vector3(0.5, 0.42, 0)))
				if tile(x, y + 1) == "F":
					rx2.append(Transform3D(Basis(Vector3.UP, PI / 2), tw(x, y) + Vector3(0, 0.42, 0.5)))
	_mm(rail, rx2, [], Env3D.mat(Color("#c49460"), 0.0, 0.0, 0.8))
	_mm(MK.gem(0.36, 0.3, 0.34, 6, 3), rock_x, [], Env3D.mat(Color("#8a8fa0"), 0.0, 0.1, 0.8))
	var fl := SphereMesh.new()
	fl.radius = 0.07
	fl.height = 0.12
	fl.radial_segments = 6
	fl.rings = 3
	_mm(fl, flower_x, flower_c, _vc_mat(0.5))
	var wq := PlaneMesh.new()
	wq.size = Vector2(1, 1)
	var wsh := Shader.new()
	wsh.code = "shader_type spatial;\nrender_mode blend_mix;\nvoid fragment(){ vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; float w = sin(wp.x * 3.0 + TIME * 1.5) * sin(wp.z * 2.5 - TIME * 1.2); ALBEDO = mix(vec3(0.12, 0.42, 0.8), vec3(0.55, 0.85, 1.0), smoothstep(0.6, 1.0, w)); ALPHA = 0.82; ROUGHNESS = 0.05; METALLIC = 0.2; }\n"
	var wm := ShaderMaterial.new()
	wm.shader = wsh
	_mm(wq, water_x, [], wm)
	for h in HOUSES:
		_house(h)

func _tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:
		var a := k * TAU / 5
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x) * 0.05
		var base := d * 0.06
		var tip := d * 0.18 + Vector3(0, 0.55 + 0.1 * (k % 2), 0)
		st.set_uv(Vector2(0, 0))
		st.add_vertex(base - side)
		st.set_uv(Vector2(0, 0))
		st.add_vertex(base + side)
		st.set_uv(Vector2(0, 1))
		st.add_vertex(tip)
	st.generate_normals()
	return st.commit()

func _box(par: Node3D, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = pos
	mi.rotation = rot
	mi.material_override = m
	par.add_child(mi)
	return mi

func _house(h: Dictionary) -> void:
	var w: float = h.x1 - h.x0 + 1
	var d: float = h.y1 - h.y0 + 1
	var c := (tw(h.x0, h.y0) + tw(h.x1, h.y1)) / 2.0
	var n := Node3D.new()
	n.position = c
	add_child(n)
	var hh: float = h.h
	_box(n, Vector3(w - 0.1, hh, d - 0.1), Vector3(0, hh / 2, 0), Env3D.mat(Color(h.wall), 0.0, 0.0, 0.8))
	var roof := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(d + 0.5, 1.1, w + 0.5)
	roof.mesh = pm
	roof.rotation.y = PI / 2
	roof.position.y = hh + 0.55
	roof.material_override = Env3D.mat(Color(h.roof), 0.0, 0.1, 0.6)
	n.add_child(roof)
	var dp := tw(h.door.x, h.door.y) - c
	_box(n, Vector3(0.6, 1.1, 0.08), Vector3(dp.x, 0.55, d / 2 - 0.02), Env3D.mat(Color("#6a4528"), 0.0, 0.0, 0.8))
	for k in [-1, 1]:
		_box(n, Vector3(0.5, 0.45, 0.06), Vector3(dp.x + k * 1.2, hh * 0.55, d / 2), Env3D.mat(Color("#ffe9a8"), 0.9))
	var lb := Env3D.label3d({"home": Game.L("Casa", "Home"), "lab": Game.L("Laboratório", "Lab"), "shop": Game.L("Loja", "Shop")}[h.id], 40, Color.WHITE, 10)
	lb.position = Vector3(dp.x, hh + 0.15, d / 2 + 0.1)
	n.add_child(lb)

func _sign(p: Vector3) -> void:
	var n := Node3D.new()
	n.position = p
	add_child(n)
	_box(n, Vector3(0.1, 0.8, 0.1), Vector3(0, 0.4, 0), Env3D.mat(Color("#7a5230"), 0.0, 0.0, 0.8))
	_box(n, Vector3(0.75, 0.42, 0.08), Vector3(0, 0.78, 0.04), Env3D.mat(Color("#c99a5e"), 0.0, 0.0, 0.8))

func _chest(x: int, y: int, p: Vector3) -> void:
	var n := Node3D.new()
	n.position = p
	add_child(n)
	var body := Env3D.mat(Color("#b8782f"), 0.0, 0.2, 0.6)
	var gold := Env3D.mat(Color("#ffd166"), 0.2, 0.8, 0.3)
	_box(n, Vector3(0.6, 0.36, 0.42), Vector3(0, 0.18, 0), body)
	_box(n, Vector3(0.64, 0.05, 0.46), Vector3(0, 0.36, 0), gold)
	var lid := Node3D.new()
	lid.position = Vector3(0, 0.38, -0.21)
	n.add_child(lid)
	_box(lid, Vector3(0.6, 0.16, 0.42), Vector3(0, 0.08, 0.21), body)
	_box(lid, Vector3(0.1, 0.12, 0.04), Vector3(0, 0.0, 0.43), gold)
	var key := "%d,%d" % [x, y]
	if S.chests.has(key):
		lid.rotation.x = -1.1
	chests[key] = lid

func _rift(p: Vector3) -> void:
	var r := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.75
	tm.outer_radius = 0.9
	r.mesh = tm
	r.rotation.x = PI / 2
	r.position = p + Vector3(0.5, 1.0, 0)
	r.material_override = Env3D.mat(Color("#b47bff"), 3.0)
	add_child(r)
	var g := Env3D.glow(Color("#b47bff"), 2.0, 0.5)
	g.position = r.position
	add_child(g)

# ================= personagens =================
func _spawn_all() -> void:
	for n in npcs:
		n.n.queue_free()
	npcs.clear()
	if pl and pl.n:
		pl.n.queue_free()
	var hb := Beast.hero(S.av, 1.1)
	add_child(hb)
	pl = {"n": hb, "x": int(S.x), "y": int(S.y), "f": str(S.f)}
	_place(pl)
	for d in NPC0:
		if d.get("rival", 0) and S.beaten.has("lyra"):
			continue
		var b := Beast.hero(cast[d.id], 1.1, "")
		add_child(b)
		var n := {"n": b, "x": int(d.x), "y": int(d.y), "f": str(d.f), "def": d}
		_place(n)
		if d.get("trainer", 0) and not S.beaten.has(d.id):
			var mk := Env3D.label3d("!", 64, UI.YEL, 14)
			mk.position.y = 1.55
			mk.visible = false
			b.add_child(mk)
			n.mark = mk
		npcs.append(n)
	_follower()
	_snap_cam()

func _place(c: Dictionary) -> void:
	c.n.position = tw(c.x, c.y)
	c.n.rotation.y = ROT[c.f]

func _follower() -> void:
	if fol and fol.n:
		fol.n.queue_free()
	fol = null
	if S.team.is_empty():
		return
	var b := Beast.creature(S.team[0], 0.75)
	add_child(b)
	var d: Vector2i = DIRS[pl.f]
	var fx: int = pl.x - d.x
	var fy: int = pl.y - d.y
	if SOLID.has(tile(fx, fy)):
		fx = pl.x
		fy = pl.y
	fol = {"n": b, "x": fx, "y": fy}
	b.position = tw(fx, fy)
	b.rotation.y = ROT[pl.f]
	b.play("idle")

func face_to(c: Dictionary, x: int, y: int) -> void:
	var dx: int = x - c.x
	var dy: int = y - c.y
	var d := ("right" if dx > 0 else "left") if absi(dx) > absi(dy) else ("down" if dy > 0 else "up")
	c.f = d
	c.n.rotation.y = ROT[d]

func _snap_cam() -> void:
	var p := tw(pl.x, pl.y)
	cam.position = p + CAM_OFF
	cam.look_at(p + Vector3(0, 0.4, 0))

# ================= laço =================
func _process(dt: float) -> void:
	t += dt
	if not on or pl.is_empty():
		return
	_step(dt)
	var goal: Vector3 = pl.n.position + CAM_OFF
	cam.position = cam.position.lerp(goal, minf(1.0, dt * 5.0))
	cam.look_at(cam.position - CAM_OFF + Vector3(0, 0.4, 0))
	for n in npcs:
		if n.has("mark") and is_instance_valid(n.mark):
			n.mark.visible = not S.beaten.has(n.def.id) and pl.n.position.distance_to(n.n.position) < 6.0
			n.mark.position.y = 1.55 + sin(t * 4.0) * 0.06

func _want_dir() -> String:
	if held != "":
		return held
	if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
		return "up"
	if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
		return "down"
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		return "left"
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		return "right"
	return ""

func _step(dt: float) -> void:
	if mv != null:
		mv.t += dt / STEP
		var p := minf(1.0, mv.t)
		pl.n.position = mv.a.lerp(mv.b, p)
		if fol and mv.has("fa"):
			fol.n.position = mv.fa.lerp(mv.fb, p)
		if p >= 1.0:
			mv = null
			_arrived()
		return
	var d := _want_dir()
	if busy or d == "":
		_anim(pl, "idle")
		if fol:
			_anim(fol, "idle")
		return
	if pl.f != d:
		pl.f = d
		pl.n.rotation.y = ROT[d]
		turn_t = 0.08
	if turn_t > 0:
		turn_t -= dt
		if turn_t > 0:
			return
	var v: Vector2i = DIRS[d]
	var nx: int = pl.x + v.x
	var ny: int = pl.y + v.y
	var swap: bool = fol != null and fol.x == nx and fol.y == ny
	if not swap and not walkable(nx, ny):
		_anim(pl, "idle")
		if t - bump_t > 0.4:
			bump_t = t
			Sfx.play("deny")
		return
	var a := tw(pl.x, pl.y)
	var b := tw(nx, ny)
	var m := {"a": a, "b": b, "t": 0.0}
	if fol:
		var fa := tw(fol.x, fol.y)
		m.fa = fa
		m.fb = a
		fol.x = pl.x
		fol.y = pl.y
		if fa.distance_to(a) > 0.01:
			fol.n.rotation.y = atan2(a.x - fa.x, a.z - fa.z)
		_anim(fol, "walk")
	pl.x = nx
	pl.y = ny
	mv = m
	_anim(pl, "walk")

func _anim(c: Dictionary, k: String) -> void:
	if c.get("anim", "") != k:
		c.anim = k
		c.n.play(k)

func _arrived() -> void:
	S.x = pl.x
	S.y = pl.y
	S.f = pl.f
	var reg := region(pl.y)
	if reg != last_reg:
		last_reg = reg
		_show_reg()
		save()
	if S.team.is_empty() and pl.y <= 34:
		await _guard_stop()
		return
	if await _check_sight():
		return
	if tile(pl.x, pl.y) == "\"" and S.team.size() and randf() < 0.1:
		await _wild()
		return
	if tile(pl.x, pl.y) == "D":
		await _door(pl.x, pl.y)

func _walk_char(c: Dictionary, path: Array) -> void:
	for d in path:
		c.f = d
		c.n.rotation.y = ROT[d]
		var a := tw(c.x, c.y)
		var v: Vector2i = DIRS[d]
		c.x += v.x
		c.y += v.y
		var b := tw(c.x, c.y)
		_anim(c, "walk")
		var tt := create_tween()
		tt.tween_property(c.n, "position", b, STEP * 1.2).from(a)
		await tt.finished
	_anim(c, "idle")

func _walk_player(d: String, k: int) -> void:
	for i in k:
		pl.f = d
		pl.n.rotation.y = ROT[d]
		var v: Vector2i = DIRS[d]
		if not walkable(pl.x + v.x, pl.y + v.y):
			break
		await _walk_char(pl, [d])
		S.x = pl.x
		S.y = pl.y
		if fol:
			fol.x = pl.x - v.x
			fol.y = pl.y - v.y
			fol.n.position = tw(fol.x, fol.y)

# ================= entrada =================
func _unhandled_input(e: InputEvent) -> void:
	if not on:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_SPACE, KEY_ENTER, KEY_Z, KEY_E]:
			press("a")
		elif e.keycode in [KEY_ESCAPE, KEY_X, KEY_M, KEY_TAB]:
			press("b")

func press(k: String) -> void:
	if dlg.visible:
		if not _dlg_wait_opts and k == "a":
			_adv.emit(null)
		return
	if panel_layer.get_child_count() > 0:
		if k == "b":
			_close_panel()
		return
	if busy or mv != null:
		return
	if k == "a":
		_interact()
	else:
		_open_menu()

func _interact() -> void:
	var v: Vector2i = DIRS[pl.f]
	var fx: int = pl.x + v.x
	var fy: int = pl.y + v.y
	var n = npc_at(fx, fy)
	if n != null:
		await _talk(n)
		return
	var ch := tile(fx, fy)
	busy = true
	match ch:
		"S":
			await say([L2(SIGNS.get("%d,%d" % [fx, fy], ["…", "…"]))])
		"c":
			await _open_chest(fx, fy)
		"D":
			await _door(fx, fy)
		"X":
			await say([Game.L("Um portal da Fenda brilha aqui. A trilha para o Pântano Nublado abre no Capítulo 2.", "A Rift portal glows here. The path to the Misty Swamp opens in Chapter 2.")])
		"H":
			for h in HOUSES:
				if h.door.x == fx and h.door.y == fy + 1:
					await _door(h.door.x, h.door.y)
		"W":
			await say([Game.L("A água é tão clara que dá para ver o fundo.", "The water is so clear you can see the bottom.")])
	busy = false

# ================= interações =================
func _door(x: int, y: int) -> void:
	var h: Dictionary = {}
	for o in HOUSES:
		if o.door.x == x and o.door.y == y:
			h = o
	if h.is_empty():
		return
	busy = true
	if h.id == "home":
		var r = await ask(Game.L("Sua casa. Descansar e salvar o progresso?", "Your home. Rest and save your progress?"), [[Game.L("Sim", "Yes"), 1], [Game.L("Não", "No"), 0]])
		if r == 1:
			await fade(true)
			save()
			await get_tree().create_timer(0.35).timeout
			await fade(false)
			Sfx.play("ach")
			await say([Game.L("Você descansou. Progresso salvo!", "You rested. Progress saved!")])
	elif h.id == "shop":
		await say([Game.L("Bem-vindo à Loja da Vila! Dê uma olhada.", "Welcome to the Village Shop! Take a look.")], {"name": Game.L("Lojista Bia", "Shopkeeper Bia"), "av": "iara"})
		_open_shop()
		return
	elif h.id == "lab":
		for n in npcs:
			if n.def.id == "oren":
				await _talk(n)
	busy = false

func _open_chest(x: int, y: int) -> void:
	var key := "%d,%d" % [x, y]
	if S.chests.has(key):
		await say([Game.L("O baú está vazio.", "The chest is empty.")])
		return
	S.chests[key] = 1
	if chests.has(key):
		create_tween().tween_property(chests[key], "rotation:x", -1.1, 0.4).set_trans(Tween.TRANS_BACK)
	Sfx.play("chopen")
	Env3D.burst(self, tw(x, y) + Vector3(0, 0.6, 0), UI.GOLD, 24, 2.5)
	var loot: Array = CHEST_LOOT.get(key, ["sphere", 1])
	if loot[0] == "coins":
		S.coins = int(S.coins) + int(loot[1])
		await say([Game.L("Você encontrou %d moedas!", "You found %d coins!") % int(loot[1])])
	else:
		S.items[loot[0]] = int(S.items.get(loot[0], 0)) + int(loot[1])
		await say([Game.L("Você encontrou %d× %s!", "You found %d× %s!") % [int(loot[1]), L2(ITEMS[loot[0]].n)]])
	save()
	_hud()

func _guard_stop() -> void:
	busy = true
	var z = null
	for n in npcs:
		if n.def.id == "zeca":
			z = n
	if z:
		face_to(z, pl.x, pl.y)
	await say([Game.L("Ei, espera! Sair da vila sem uma criatura é perigoso.", "Hey, wait! Leaving the village without a creature is dangerous."), Game.L("O Mestre Oren está na frente do laboratório, à direita. Fale com ele!", "Master Oren is in front of the lab, to the right. Talk to him!")], who(z))
	await _walk_player("down", 1)
	busy = false

func _talk(n: Dictionary) -> void:
	busy = true
	face_to(n, pl.x, pl.y)
	var d: Dictionary = n.def
	if d.get("role", "") == "mentor":
		await _mentor(n)
	elif d.get("role", "") == "guard":
		await say([Game.L("Boa sorte na trilha! Volte para descansar quando precisar.", "Good luck on the trail! Come back to rest when you need.") if S.team.size() else Game.L("Sem criatura, sem trilha. Fale com o Mestre Oren!", "No creature, no trail. Talk to Master Oren!")], who(n))
	elif d.get("trainer", 0):
		if S.beaten.has(d.id):
			if d.get("boss", 0):
				await say([Game.L("A Insígnia da Raiz é sua. A Fenda ainda tem cinco anéis… nos vemos no próximo capítulo.", "The Root Badge is yours. The Rift still has five rings… see you next chapter.")], who(n))
			else:
				await say(d.post.map(func(l): return L2(l)), who(n))
		else:
			await _challenge(n)
	elif d.has("talk"):
		await say(d.talk.map(func(l): return L2(l)), who(n))
	busy = false

func _mentor(n: Dictionary) -> void:
	var w := who(n)
	if S.team.is_empty():
		await say([Game.L("Ah, aí está você! A Fenda no céu está soltando criaturas instáveis pela floresta.", "Ah, there you are! The Rift in the sky is releasing unstable creatures into the forest."),
			Game.L("Só uma criatura vencida num Duelo de Portais se estabiliza e pode ser guardada numa Esfera.", "Only a creature defeated in a Portal Duel becomes stable and can be kept in a Sphere."),
			Game.L("Escolha sua primeira parceira. Cada uma tem um elemento diferente.", "Choose your first partner. Each has a different element.")], w)
		var cid: String = await _pick_starter()
		S.team = [cid]
		S.items.sphere = int(S.items.sphere) + 3
		save()
		_follower()
		_hud()
		Sfx.play("cheer")
		await say([Game.L("%s agora é sua parceira! Tome também 3 Esferas Vazias.", "%s is now your partner! Take these 3 Empty Spheres too.") % Data.cname(cid),
			Game.L("Minha aprendiz %s já foi para a trilha. Ela adora um desafio…", "My apprentice %s already left for the trail. She loves a challenge…") % Data.hero_name(cast.lyra).split(" ")[0],
			Game.L("No fim da trilha, o guardião %s protege a clareira. Vença-o e a Fenda perde força.", "At the end of the trail, guardian %s protects the clearing. Beat him and the Rift weakens.") % Data.hero_name(cast.bran).split(" ")[0],
			Game.L("Dica: aperte o botão Menu (ou Esc) para ver equipe, mochila e cartas.", "Tip: press Menu (or Esc) to see your team, bag and cards.")], w)
	elif int(S.badge):
		await say([Game.L("Você venceu o guardião! Estou orgulhoso. Descanse: o Capítulo 2 vem aí.", "You beat the guardian! I'm proud of you. Rest: Chapter 2 is coming.")], w)
	else:
		await say([Game.L("Lembre: mire no portal, solte a força na faixa certa e abra a esfera quando o anel tocar nela.", "Remember: aim at the portal, release power at the right spot and open the sphere when the ring touches it."),
			Game.L("Se a equipe estiver fraca, capture criaturas no mato alto ou compre Tônicos na loja.", "If your team is weak, catch creatures in tall grass or buy Tonics at the shop.")], w)

# ================= treinadores =================
func _check_sight() -> bool:
	for n in npcs:
		var d: Dictionary = n.def
		if not d.get("trainer", 0) or S.beaten.has(d.id) or n.get("gone", false):
			continue
		if d.get("boss", 0) and not S.beaten.has("lyra"):
			continue
		var f: Vector2i = DIRS[n.f]
		var dx: int = pl.x - n.x
		var dy: int = pl.y - n.y
		var along := dx * f.x + dy * f.y
		var lat := absi(dx * f.y - dy * f.x)
		if along >= 1 and along <= int(d.range) and lat <= 1:
			await _spotted(n)
			return true
	return false

func _spotted(n: Dictionary) -> void:
	busy = true
	Sfx.play("buzz")
	if n.has("mark"):
		n.mark.visible = true
		n.mark.modulate = Color("#ff5a6a")
	await get_tree().create_timer(0.7).timeout
	var path := []
	var x: int = n.x
	var y: int = n.y
	for i in 8:
		var dx: int = pl.x - x
		var dy: int = pl.y - y
		if absi(dx) + absi(dy) <= 1:
			break
		var d := ("right" if dx > 0 else "left") if absi(dx) > absi(dy) else ("down" if dy > 0 else "up")
		var v: Vector2i = DIRS[d]
		if SOLID.has(tile(x + v.x, y + v.y)) or (fol and fol.x == x + v.x and fol.y == y + v.y):
			break
		path.append(d)
		x += v.x
		y += v.y
	await _walk_char(n, path)
	face_to(n, pl.x, pl.y)
	face_to(pl, n.x, n.y)
	await _challenge(n)
	busy = false

func _challenge(n: Dictionary) -> void:
	var d: Dictionary = n.def
	var w := who(n)
	if d.get("rival", 0):
		var starter := ""
		for c in S.team + S.box:
			if STARTERS.has(c):
				starter = c
				break
		var pick: String = RIVAL_PICK.get(starter if starter != "" else S.team[0], "c12")
		await say([Game.L("Até que enfim! Eu sabia que o Mestre ia te mandar para cá.", "Finally! I knew the Master would send you here."), Game.L("Escolhi %s de propósito. Quero ver você virar esse duelo!", "I picked %s on purpose. Let's see you turn this duel around!") % Data.cname(pick)], w)
		var el: String = Data.els(pick)[0]
		var gate: String = {"terra": "l1", "fogo": "l2", "agua": "l3", "ar": "l4"}.get(el, "l10")
		_duel({"ai_team": [pick, "c6", "c10"], "ai_extra": d.extra, "ai_name": npc_name(d), "ai_hero": cast.lyra, "ai_gates": [gate, "l10", "l5"], "music": "boss", "title": Game.L("DUELO RIVAL!", "RIVAL DUEL!")}, {"k": "trainer", "id": d.id})
		return
	if d.get("boss", 0):
		if not S.beaten.has("lyra"):
			await say([Game.L("Volte quando tiver passado pela sua rival na entrada da clareira.", "Come back once you've beaten your rival at the clearing's entrance.")], w)
			return
		await say([Game.L("Eu sou %s, guardião desta floresta.", "I am %s, guardian of this forest.") % npc_name(d), Game.L("A Fenda deixou meu Bramblor gigante. Se conseguir vencê-lo, a Insígnia da Raiz é sua.", "The Rift made my Bramblor giant. Beat it and the Root Badge is yours.")], w)
		var ok = await ask(Game.L("Começar o duelo contra o guardião?", "Start the duel against the guardian?"), [[Game.L("Duelar!", "Duel!"), 1], [Game.L("Ainda não", "Not yet"), 0]], w)
		if ok != 1:
			return
		_duel({"ai_team": ["c1", "c3", "c4"], "ai_extra": d.extra, "ai_name": npc_name(d), "ai_hero": cast.bran, "ai_gates": ["l1", "l7", "l10"], "ai_habs": ["a13", "a16", "a6"], "ai_scale": 1.6, "boss_idx": 2, "music": "boss", "title": Game.L("GUARDIÃO DA FLORESTA", "FOREST GUARDIAN")}, {"k": "trainer", "id": d.id})
		return
	await say(d.pre.map(func(l): return L2(l)), w)
	_duel({"ai_team": d.team, "ai_extra": d.extra, "ai_name": npc_name(d), "ai_hero": cast[d.id]}, {"k": "trainer", "id": d.id})

# ================= duelos =================
func _duel(o: Dictionary, pending: Dictionary) -> void:
	busy = true
	on = false
	Sfx.play("riser")
	await fade(true)
	var extra := 40 if S.tonicOn else 0
	pending.tonic = S.tonicOn
	S.tonicOn = false
	S.pending = pending
	save()
	var c := {"story": true, "back": "story", "team": S.team.slice(0, 3), "gates": S.dG, "habs": S.dH, "hero": S.av, "extra": extra}
	c.merge(o, true)
	Game.mode = "story"
	Game.match_cfg = c
	Game.goto("arena")

func _after_duel() -> void:
	busy = true
	var P: Dictionary = S.pending
	S.pending = {}
	var R: Dictionary = Game.last_result
	Game.last_result = {}
	var win: bool = R.get("win", false)
	var quit: bool = R.get("quit", false) or R.is_empty()   # jogo fechado no meio do duelo
	if quit and P.get("tonic", false):
		S.tonicOn = true
	if win:
		S.wins = int(S.wins) + 1
	save()
	_hud()
	await fade(false)
	if P.get("k", "") == "wild":
		await _wild_after(str(P.cid), win, quit)
	elif P.get("k", "") == "trainer":
		var n = null
		for x in npcs:
			if x.def.id == P.id:
				n = x
		if n == null:
			busy = false
			return
		face_to(n, pl.x, pl.y)
		var d: Dictionary = n.def
		var w := who(n)
		if not win:
			await _lost(w)
		elif d.get("rival", 0):
			S.beaten.lyra = 1
			S.coins = int(S.coins) + int(d.coins)
			save()
			_hud()
			await say([Game.L("Tá bom, tá bom… você venceu. Toma %d moedas.", "Fine, fine… you won. Take %d coins.") % int(d.coins), Game.L("O guardião está na clareira. Não perca para ele, hein? Fica feio para nós dois.", "The guardian is in the clearing. Don't lose to him, ok? It'd look bad for both of us."), Game.L("(A Loja da Vila recebeu criaturas novas!)", "(The Village Shop got new creatures!)")], w)
			await _walk_char(n, ["left", "up", "up"])
			n.gone = true
			n.n.queue_free()
		elif d.get("boss", 0):
			S.beaten.bran = 1
			S.badge = 1
			S.done = true
			S.coins = int(S.coins) + int(d.coins)
			save()
			_hud()
			Sfx.play("win")
			await say([Game.L("Incrível… o Bramblor voltou ao tamanho normal. A Fenda perdeu um anel!", "Incredible… Bramblor is back to normal size. The Rift lost a ring!"), Game.L("Receba a Insígnia da Raiz e %d moedas.", "Take the Root Badge and %d coins.") % int(d.coins), Game.L("(A Loja da Vila recebeu criaturas raras!)", "(The Village Shop got rare creatures!)")], w)
			await _chapter_end()
		else:
			S.beaten[d.id] = 1
			S.coins = int(S.coins) + int(d.coins)
			save()
			_hud()
			await say(d.post.map(func(l): return L2(l)) + [Game.L("Você ganhou %d moedas.", "You earned %d coins.") % int(d.coins)], w)
	busy = false

func _lost(w: Dictionary) -> void:
	await say([Game.L("Você perdeu o duelo e voltou para casa para recuperar o fôlego.", "You lost the duel and went home to catch your breath.")])
	await fade(true)
	pl.x = 6
	pl.y = 45
	pl.f = "down"
	S.x = 6
	S.y = 45
	S.f = "down"
	_place(pl)
	_follower()
	last_reg = "vila"
	_snap_cam()
	save()
	await get_tree().create_timer(0.3).timeout
	await fade(false)
	_show_reg()

func _wild() -> void:
	busy = true
	var pool: Array = WILD_CLEAR if region(pl.y) == "clareira" else WILD
	var tot := 0
	for x in pool:
		tot += int(x[1])
	var r := randf() * tot
	var cid: String = pool[0][0]
	for x in pool:
		r -= int(x[1])
		if r <= 0:
			cid = x[0]
			break
	Sfx.play("buzz")
	await say([Game.L("Uma criatura selvagem pulou do mato: %s!", "A wild creature jumped out: %s!") % Data.cname(cid)])
	_duel({"ai_team": [cid], "ai_name": Game.L("Selvagem: ", "Wild: ") + Data.cname(cid), "ai_hero": null, "ai_extra": 20 if region(pl.y) == "clareira" else -30, "title": Game.L("%s SELVAGEM!", "WILD %s!") % Data.cname(cid).to_upper()}, {"k": "wild", "cid": cid})

func _wild_after(cid: String, win: bool, quit: bool) -> void:
	if quit:
		await say([Game.L("Você fugiu do duelo.", "You ran from the duel.")])
		return
	if not win:
		await say([Game.L("%s fugiu para o mato.", "%s fled into the grass.") % Data.cname(cid)])
		return
	S.coins = int(S.coins) + 45
	_hud()
	var have: bool = S.team.has(cid) or S.box.has(cid)
	if int(S.items.sphere) > 0:
		var q := Game.L("%s está estável. Usar uma Esfera Vazia para capturar? (%d na mochila)", "%s is stable. Use an Empty Sphere to catch it? (%d in bag)") % [Data.cname(cid), int(S.items.sphere)]
		if have:
			q += Game.L(" Você já tem uma.", " You already have one.")
		var ok = await ask(q, [[Game.L("Capturar", "Catch"), 1], [Game.L("Deixar ir", "Let go"), 0]], {"cid": cid})
		if ok == 1:
			S.items.sphere = int(S.items.sphere) - 1
			S.caught = int(S.caught) + 1
			Sfx.play("ach")
			Env3D.burst(self, pl.n.position + Vector3(0, 1, 0), Data.el_color(cid), 40, 3.0)
			if not have:
				if S.team.size() < 3:
					S.team.append(cid)
				else:
					S.box.append(cid)
				await say([Game.L("%s foi capturada! ", "%s was caught! ") % Data.cname(cid) + (Game.L("Ela entrou na sua equipe.", "It joined your team.") if S.team.has(cid) else Game.L("Ela foi para a reserva (Menu › Equipe).", "It went to storage (Menu › Team)."))])
			else:
				S.coins = int(S.coins) + 50
				await say([Game.L("Repetida! Você trocou a cópia por 50 moedas.", "Duplicate! You traded the copy for 50 coins.")])
			save()
			_hud()
	else:
		await say([Game.L("Você venceu e ganhou 45 moedas. Compre Esferas Vazias na loja para capturar.", "You won and earned 45 coins. Buy Empty Spheres at the shop to catch.")])
	save()

# ================= interface =================
func _build_ui() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)
	ui = Control.new()
	ui.theme = UI.theme()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(ui)
	# topo
	var top := UI.hbox(10)
	top.position = Vector2(14, 12)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(top)
	var mb := UI.button(Game.L("Menu", "Menu"), "blue", 18)
	mb.custom_minimum_size = Vector2(100, 46)
	mb.pressed.connect(func(): press("b"))
	top.add_child(mb)
	var cp := PanelContainer.new()
	var cs := UI.box(Color("#14215f"), UI.GOLD, 20, 2)
	cs.content_margin_left = 14
	cs.content_margin_right = 14
	cp.add_theme_stylebox_override("panel", cs)
	hud_coins = UI.label("", 18, UI.GOLD, "title", 4)
	cp.add_child(hud_coins)
	top.add_child(cp)
	hud_reg = UI.label("", 30, Color.WHITE, "title", 8)
	hud_reg.set_anchors_preset(Control.PRESET_CENTER_TOP)
	hud_reg.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hud_reg.offset_top = 70
	hud_reg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_reg.modulate.a = 0
	ui.add_child(hud_reg)
	# controles na tela (toque)
	var pad := Control.new()
	pad.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	pad.position = Vector2(20, -230)
	pad.size = Vector2(210, 210)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(pad)
	for d in [["up", Vector2(70, 0)], ["down", Vector2(70, 140)], ["left", Vector2(0, 70)], ["right", Vector2(140, 70)]]:
		var b := UI.button({"up": "▲", "down": "▼", "left": "◀", "right": "▶"}[d[0]], "navy", 24)
		b.position = d[1]
		b.size = Vector2(68, 68)
		b.modulate.a = 0.75
		var dir: String = d[0]
		b.button_down.connect(func(): held = dir)
		b.button_up.connect(func():
			if held == dir:
				held = "")
		pad.add_child(b)
	var ab := UI.button("A", "yellow", 30)
	ab.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ab.position = Vector2(-130, -150)
	ab.size = Vector2(96, 96)
	ab.modulate.a = 0.85
	ab.pressed.connect(func(): press("a"))
	ui.add_child(ab)
	# diálogo
	dlg = PanelContainer.new()
	var ds := UI.box(Color(0.05, 0.06, 0.2, 0.94), Color.WHITE, 18, 3, 5)
	ds.set_content_margin_all(14)
	dlg.add_theme_stylebox_override("panel", ds)
	dlg.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dlg.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dlg.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dlg.offset_left = -400
	dlg.offset_right = 400
	dlg.offset_bottom = -20
	dlg.custom_minimum_size = Vector2(800, 150)
	dlg.visible = false
	dlg.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			press("a"))
	var dh := UI.hbox(14)
	dlg_pic = UI.tex_rect(null, 110, 110)
	dh.add_child(dlg_pic)
	var dv := UI.vbox(6)
	dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dlg_name = UI.label("", 20, UI.YEL, "title", 4)
	dv.add_child(dlg_name)
	dlg_text = UI.label("", 19, Color.WHITE)
	dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dlg_text.custom_minimum_size.x = 620
	dv.add_child(dlg_text)
	dlg_opts = UI.hbox(10)
	dv.add_child(dlg_opts)
	dh.add_child(dv)
	dlg.add_child(dh)
	ui.add_child(dlg)
	panel_layer = Control.new()
	panel_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(panel_layer)
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fade_rect)
	_hud()

func _hud() -> void:
	hud_coins.text = Game.L("Moedas: %d", "Coins: %d") % int(S.coins)

func _show_reg() -> void:
	hud_reg.text = L2(REG[region(pl.y)])
	var tt := hud_reg.create_tween()
	tt.tween_property(hud_reg, "modulate:a", 1.0, 0.3)
	tt.tween_interval(1.6)
	tt.tween_property(hud_reg, "modulate:a", 0.0, 0.5)

func fade(v: bool) -> void:
	var tt := create_tween()
	tt.tween_property(fade_rect, "color:a", 1.0 if v else 0.0, 0.3)
	await tt.finished

func say(lines: Array, w: Dictionary = {}) -> void:
	await dialog(lines, w, [])

func ask(text: String, opts: Array, w: Dictionary = {}):
	return await dialog([text], w, opts)

func dialog(lines: Array, w: Dictionary, opts: Array):
	dlg.visible = true
	dlg_name.text = str(w.get("name", ""))
	var pic: Texture2D = null
	if w.has("av"):
		pic = Data.hero_portrait(w.av)
	elif w.has("cid"):
		pic = Data.portrait(w.cid)
	dlg_pic.texture = pic
	dlg_pic.visible = pic != null
	var res = null
	for i in lines.size():
		for c in dlg_opts.get_children():
			c.queue_free()
		dlg_text.text = str(lines[i])
		dlg_text.visible_ratio = 0.0
		var tt := dlg_text.create_tween()
		tt.tween_property(dlg_text, "visible_ratio", 1.0, clampf(str(lines[i]).length() * 0.018, 0.2, 1.2))
		if i == lines.size() - 1 and opts.size():
			_dlg_wait_opts = true
			for o in opts:
				var b := UI.button(str(o[0]), "green" if o == opts[0] else "navy", 18)
				var val = o[1]
				b.pressed.connect(func(): _adv.emit(val))
				dlg_opts.add_child(b)
			res = await _adv
			_dlg_wait_opts = false
		else:
			Sfx.play("tick")
			if Game.arg("shot") != "":
				get_tree().create_timer(1.2).timeout.connect(func(): _adv.emit(null), CONNECT_ONE_SHOT)
			await _adv
			if tt.is_running():
				tt.kill()
	for c in dlg_opts.get_children():
		c.queue_free()
	dlg.visible = false
	return res

# ---------- painéis ----------
func _panel(title: String, w: float = 760.0) -> VBoxContainer:
	_close_panel()
	busy = true
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.12, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	panel_layer.add_child(dim)
	var p := UI.panel(UI.NAVY, Color(1, 1, 1, 0.3), 22)
	p.custom_minimum_size = Vector2(w, 0)
	var v := UI.vbox(12)
	var th := UI.hbox(8)
	var tl := UI.title(title, 30)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(tl)
	v.add_child(th)
	v.set_meta("head", th)
	p.add_child(UI.margin(v, 20, 14, 20, 16))
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(p)
	dim.add_child(cc)
	return v

func _add_close(v: VBoxContainer) -> void:
	var x := UI.button("", "red", 18)
	x.custom_minimum_size = Vector2(44, 44)
	var xi := Icon.make("close", 22)
	xi.set_anchors_preset(Control.PRESET_FULL_RECT)
	x.add_child(xi)
	x.pressed.connect(_close_panel)
	(v.get_meta("head") as HBoxContainer).add_child(x)

func _close_panel() -> void:
	for c in panel_layer.get_children():
		c.queue_free()
	busy = false

# título
func _title() -> void:
	var v := _panel(Game.L("Modo História", "Story Mode"), 820)
	v.add_child(UI.label(Game.L("Capítulo 1 · A Floresta do Guardião", "Chapter 1 · The Guardian's Forest"), 22, UI.GOLD, "title", 5))
	var d := UI.label(Game.L("Uma fenda se abriu no céu e espalhou criaturas holográficas pelas regiões. Escolha quem vai viver essa jornada.", "A rift opened in the sky and scattered holographic creatures across the land. Choose who will live this journey."), 17, Color(1, 1, 1, 0.85))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size.x = 760
	v.add_child(d)
	var cur: String = S.av if S.av != "" else St.hero()
	var row := UI.hbox(10)
	var btns := []
	for a in Data.AVS:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(140, 170)
		var bv := UI.vbox(4)
		bv.set_anchors_preset(Control.PRESET_FULL_RECT)
		bv.offset_left = 6
		bv.offset_right = -6
		bv.offset_top = 6
		bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var im := UI.tex_rect(Data.hero_portrait(a.id), 128, 124)
		im.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(im)
		var nl := UI.label(str(a.n).split(" ")[0], 16, Color.WHITE, "title", 4)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(nl)
		b.add_child(bv)
		btns.append([b, a.id])
		row.add_child(b)
	var paint := func():
		for x in btns:
			for k in ["normal", "hover", "pressed"]:
				x[0].add_theme_stylebox_override(k, UI.box(Color("#1a2266"), UI.YEL if x[1] == cur else Color(1, 1, 1, 0.2), 14, 4 if x[1] == cur else 2, 4))
	for x in btns:
		var id: String = x[1]
		x[0].pressed.connect(func():
			cur = id
			paint.call())
	paint.call()
	v.add_child(row)
	var bh := UI.hbox(12)
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	if S.started:
		var cb := UI.button(Game.L("Continuar", "Continue"), "yellow", 24)
		cb.custom_minimum_size = Vector2(220, 60)
		cb.pressed.connect(func(): _begin(false, cur))
		bh.add_child(cb)
	var nb := UI.button(Game.L("Novo jogo", "New game") if S.started else Game.L("Começar", "Start"), "green" if S.started else "yellow", 22)
	nb.custom_minimum_size = Vector2(200, 60)
	nb.pressed.connect(func():
		if S.started:
			var W := _panel(Game.L("Começar de novo?", "Start over?"), 520)
			var l := UI.label(Game.L("O progresso da história será apagado.", "Your story progress will be erased."), 18, Color.WHITE)
			W.add_child(l)
			var h2 := UI.hbox(10)
			var y := UI.button(Game.L("Apagar e começar", "Erase and start"), "red", 20)
			y.pressed.connect(func(): _begin(true, cur))
			h2.add_child(y)
			var n := UI.button(Game.L("Voltar", "Back"), "navy", 20)
			n.pressed.connect(_title)
			h2.add_child(n)
			W.add_child(h2)
		else:
			_begin(true, cur))
	bh.add_child(nb)
	var mb := UI.button("Menu", "navy", 22)
	mb.custom_minimum_size = Vector2(140, 60)
	mb.pressed.connect(func(): Game.goto("menu"))
	bh.add_child(mb)
	v.add_child(bh)
	if Game.arg("do") == "start":
		await get_tree().create_timer(1.0).timeout
		_begin(not S.started, cur)

func _begin(fresh: bool, av: String) -> void:
	if fresh:
		S = _fresh()
	var tp := Game.arg("pos")   # teste: --pos=x,y já com criatura
	if tp != "":
		S.x = int(tp.split(",")[0])
		S.y = int(tp.split(",")[1])
		S.f = "up"
		if S.team.is_empty():
			S.team = ["c1"]
		fresh = false
	S.av = av
	S.started = true
	save()
	cast = _cast()
	_close_panel()
	_spawn_all()
	_hud()
	on = true
	last_reg = region(pl.y)
	_show_reg()
	if fresh:
		busy = true
		await say([Game.L("Bom dia! Hoje é o grande dia: o Mestre Oren prometeu sua primeira criatura.", "Good morning! Today's the big day: Master Oren promised you your first creature."), Game.L("O laboratório fica à direita da praça. Use as setas (ou WASD) para andar e A (ou Espaço) para falar.", "The lab is right of the square. Use arrows (or WASD) to walk and A (or Space) to talk.")])
		busy = false

func _pick_starter() -> String:
	var v := _panel(Game.L("Escolha sua parceira", "Choose your partner"), 760)
	var h := UI.hbox(14)
	var res := [""]
	for id in STARTERS:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(220, 260)
		var e: String = Data.els(id)[0]
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(k, UI.box(Color("#1a2266") if k != "hover" else Color("#243088"), Data.ELC[e], 16, 3, 5))
		var bv := UI.vbox(4)
		bv.set_anchors_preset(Control.PRESET_FULL_RECT)
		bv.offset_left = 8
		bv.offset_right = -8
		bv.offset_top = 8
		bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var im := UI.tex_rect(Data.portrait(id), 200, 190)
		im.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(im)
		var nl := UI.label(Data.cname(id), 20, Color.WHITE, "title", 4)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(nl)
		var sl := UI.label("%s · %d %s" % [Data.eln(e), Data.gpow(id), Game.L("Poder", "Power")], 14, Data.ELC[e])
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(sl)
		b.add_child(bv)
		var cid: String = id
		b.pressed.connect(func(): _adv.emit(cid))
		h.add_child(b)
	v.add_child(h)
	if Game.arg("shot") != "":
		get_tree().create_timer(1.5).timeout.connect(func(): _adv.emit(STARTERS[0]), CONNECT_ONE_SHOT)
	var r = await _adv
	_close_panel()
	busy = true
	return str(r)

func _chapter_end() -> void:
	Sfx.play("cheer")
	var v := _panel(Game.L("Capítulo 1 concluído!", "Chapter 1 complete!"), 640)
	v.add_child(UI.label(Game.L("A Floresta do Guardião", "The Guardian's Forest"), 22, UI.GOLD, "title", 5))
	var names := []
	for c in S.team:
		names.append(Data.cname(c))
	var l := UI.label(Game.L("Insígnia da Raiz conquistada. Equipe: %s · capturas: %d", "Root Badge earned. Team: %s · catches: %d") % [", ".join(names), int(S.caught)], 17, Color.WHITE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 590
	v.add_child(l)
	var l2 := UI.label(Game.L("O Capítulo 2 (Pântano Nublado) chega numa próxima versão. Você pode continuar explorando e capturando.", "Chapter 2 (Misty Swamp) arrives in a future version. You can keep exploring and catching."), 15, Color(1, 1, 1, 0.7))
	l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l2.custom_minimum_size.x = 590
	v.add_child(l2)
	var b := UI.button(Game.L("Continuar", "Continue"), "yellow", 22)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): _adv.emit(null))
	v.add_child(b)
	await _adv
	_close_panel()
	busy = true

# menu da história
var menu_tab := "team"
func _open_menu() -> void:
	var v := _panel("Menu", 820)
	_add_close(v)
	var th := UI.hbox(8)
	for k in [["team", Game.L("Equipe", "Team")], ["bag", Game.L("Mochila", "Bag")], ["cards", Game.L("Cartas", "Cards")]]:
		var b := UI.button(k[1], "yellow" if menu_tab == k[0] else "navy", 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var key: String = k[0]
		b.pressed.connect(func():
			menu_tab = key
			_open_menu())
		th.add_child(b)
	v.add_child(th)
	match menu_tab:
		"team":
			var all: Array = S.team + S.box
			if all.is_empty():
				v.add_child(UI.label(Game.L("Você ainda não tem criaturas. Fale com o Mestre Oren.", "You have no creatures yet. Talk to Master Oren."), 17, Color.WHITE))
			else:
				v.add_child(UI.label(Game.L("Até 3 na equipe. A primeira anda com você. Toque para trocar a líder, tirar ou colocar.", "Up to 3 in the team. The first walks with you. Tap to set lead, remove or add."), 15, Color(1, 1, 1, 0.75)))
				var g := GridContainer.new()
				g.columns = 5
				g.add_theme_constant_override("h_separation", 8)
				g.add_theme_constant_override("v_separation", 8)
				for id in all:
					var on_t: bool = S.team.has(id)
					var b := Button.new()
					b.focus_mode = Control.FOCUS_NONE
					b.custom_minimum_size = Vector2(140, 170)
					for k in ["normal", "hover", "pressed"]:
						b.add_theme_stylebox_override(k, UI.box(Color("#1a2266"), UI.YEL if on_t else Color(1, 1, 1, 0.2), 14, 3, 4))
					var bv := UI.vbox(2)
					bv.set_anchors_preset(Control.PRESET_FULL_RECT)
					bv.offset_left = 6
					bv.offset_right = -6
					bv.offset_top = 6
					bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
					var im := UI.tex_rect(Data.portrait(id), 128, 110)
					im.mouse_filter = Control.MOUSE_FILTER_IGNORE
					bv.add_child(im)
					var nl := UI.label(Data.cname(id), 15, Color.WHITE, "title", 3)
					nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
					nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
					bv.add_child(nl)
					var tag := Game.L("Líder", "Lead") if S.team.size() and S.team[0] == id else (Game.L("Equipe", "Team") if on_t else Game.L("Reserva", "Storage"))
					var tl := UI.label("%d · %s" % [Data.gpow(id), tag], 12, UI.YEL if on_t else Color(1, 1, 1, 0.6))
					tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
					tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
					bv.add_child(tl)
					b.add_child(bv)
					var cid: String = id
					b.pressed.connect(func(): _toggle_team(cid))
					g.add_child(b)
				v.add_child(g)
		"bag":
			for k in ["sphere", "tonic"]:
				var h := UI.hbox(10)
				var l := UI.label("%s × %d" % [L2(ITEMS[k].n), int(S.items.get(k, 0))], 19, Color.WHITE, "title", 4)
				l.custom_minimum_size.x = 300
				h.add_child(l)
				var dl := UI.label(L2(ITEMS[k].d), 14, Color(1, 1, 1, 0.7))
				dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				h.add_child(dl)
				if k == "tonic":
					if S.tonicOn:
						h.add_child(UI.chip(Game.L("Ativo", "Active"), UI.GREEN, 14))
					else:
						var ub := UI.button(Game.L("Usar", "Use"), "green", 16)
						ub.disabled = int(S.items.tonic) <= 0
						ub.pressed.connect(func():
							S.items.tonic = int(S.items.tonic) - 1
							S.tonicOn = true
							save()
							Sfx.play("ach")
							_open_menu())
						h.add_child(ub)
				v.add_child(h)
			v.add_child(UI.label(Game.L("Insígnias: %d/6 · Vitórias: %d · Capturas: %d", "Badges: %d/6 · Wins: %d · Catches: %d") % [int(S.badge), int(S.wins), int(S.caught)], 17, UI.GOLD, "title", 4))
		"cards":
			v.add_child(UI.label(Game.L("Escolha 3 portais e 3 habilidades para os duelos (%d/3 · %d/3).", "Pick 3 portals and 3 abilities for duels (%d/3 · %d/3).") % [S.dG.size(), S.dH.size()], 15, Color(1, 1, 1, 0.75)))
			for pair in [[S.gates, S.dG, true], [S.habs, S.dH, false]]:
				var fl := HFlowContainer.new()
				fl.add_theme_constant_override("h_separation", 8)
				fl.add_theme_constant_override("v_separation", 8)
				for id in pair[0]:
					var sel: bool = pair[1].has(id)
					var nm: String = Data.gate_name(id) if pair[2] else Data.hab_name(id)
					var col: Color = Data.gate_color(id) if pair[2] else Data.hab_color(id)
					var b := UI.button(nm, "yellow" if sel else "navy", 16)
					b.tooltip_text = Data.gate_text(id) if pair[2] else Data.hab_text(id)
					var st := b.get_theme_stylebox("normal") as StyleBoxFlat
					st.border_color = col
					var lst: Array = pair[1]
					var cid: String = id
					b.pressed.connect(func():
						var i := lst.find(cid)
						if i >= 0:
							if lst.size() <= 1:
								Sfx.play("deny")
								return
							lst.remove_at(i)
						elif lst.size() < 3:
							lst.append(cid)
						else:
							lst.pop_front()
							lst.append(cid)
						save()
						_open_menu())
					fl.add_child(b)
				v.add_child(fl)
	var bh := UI.hbox(10)
	var sb := UI.button(Game.L("Salvar", "Save"), "green", 18)
	sb.pressed.connect(func(): save(false))
	bh.add_child(sb)
	var qb := UI.button(Game.L("Sair para o menu", "Quit to menu"), "red", 18)
	qb.pressed.connect(func():
		save()
		Game.goto("menu"))
	bh.add_child(qb)
	v.add_child(bh)

func _toggle_team(id: String) -> void:
	var i: int = S.team.find(id)
	if i > 0:
		S.team.remove_at(i)
		S.team.push_front(id)
	elif i == 0:
		if S.team.size() <= 1:
			Sfx.play("deny")
			return
		S.team.pop_front()
		S.box.append(id)
	else:
		if S.team.size() >= 3:
			S.box.append(S.team.pop_back())
		S.box.erase(id)
		S.team.append(id)
	Sfx.play("click")
	save()
	_follower()
	_open_menu()

# loja da vila
var shop_tab := "itens"
func _shop_mons() -> Array:
	var out := []
	for m in SHOP_MON:
		if m[1] != "" and not S.beaten.has(m[1]):
			continue
		if m[0] == "starters":
			for id in STARTERS:
				if not out.has(id):
					out.append(id)
		elif not out.has(m[0]):
			out.append(m[0])
	return out

static func mon_price(id: String) -> int:
	return clampi(int(round(Data.gpow(id) * 1.25 / 50.0) * 50), 350, 900)

func _open_shop(msg: String = "") -> void:
	var v := _panel(Game.L("Loja da Vila", "Village Shop"), 780)
	_add_close(v)
	v.add_child(UI.label(Game.L("Suas moedas: %d", "Your coins: %d") % int(S.coins), 19, UI.GOLD, "title", 4))
	if msg != "":
		v.add_child(UI.label(msg, 17, Color("#7dffa8"), "title", 3))
	var th := UI.hbox(8)
	for k in [["itens", Game.L("Itens", "Items")], ["mons", Game.L("Criaturas", "Creatures")], ["balls", Game.L("Esferas", "Spheres")]]:
		var b := UI.button(k[1], "yellow" if shop_tab == k[0] else "navy", 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var key: String = k[0]
		b.pressed.connect(func():
			shop_tab = key
			_open_shop())
		th.add_child(b)
	v.add_child(th)
	var row := func(title: String, sub: String, price: int, dis: bool, cb: Callable, tag: String = ""):
		var h := UI.hbox(10)
		var tv := UI.vbox(0)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_child(UI.label(title, 18, Color.WHITE, "title", 4))
		tv.add_child(UI.label(sub, 13, Color(1, 1, 1, 0.7)))
		h.add_child(tv)
		if tag != "":
			h.add_child(UI.chip(tag, UI.GREEN, 14))
		else:
			var b := UI.button(Game.L("%d moedas", "%d coins") % price, "green" if not dis and int(S.coins) >= price else "gray", 16)
			b.disabled = dis or int(S.coins) < price
			b.pressed.connect(cb)
			h.add_child(b)
		v.add_child(h)
	match shop_tab:
		"itens":
			var ng := ""
			for id in Data.GATES:
				if not S.gates.has(id):
					ng = id
					break
			var nh := ""
			for id in Data.HABS:
				if not S.habs.has(id):
					nh = id
					break
			for k in ["sphere", "tonic", "gate", "hab"]:
				var sub: String = L2(ITEMS[k].d)
				var dis := false
				if k in ["sphere", "tonic"]:
					sub += Game.L(" · tem %d", " · have %d") % int(S.items.get(k, 0))
				elif k == "gate":
					dis = ng == ""
					sub += (Game.L(" · próxima: ", " · next: ") + Data.gate_name(ng)) if ng != "" else Game.L(" · esgotado", " · sold out")
				else:
					dis = nh == ""
					sub += (Game.L(" · próxima: ", " · next: ") + Data.hab_name(nh)) if nh != "" else Game.L(" · esgotado", " · sold out")
				var key: String = k
				row.call(L2(ITEMS[k].n), sub, int(ITEMS[k].price), dis, func(): _buy(key, ng, nh))
		"mons":
			var nx := ""
			if not S.beaten.has("lyra"):
				nx = Game.L("Vença a rival para liberar mais criaturas.", "Beat your rival to unlock more creatures.")
			elif not S.beaten.has("bran"):
				nx = Game.L("Vença o guardião para liberar mais criaturas.", "Beat the guardian to unlock more creatures.")
			v.add_child(UI.label(Game.L("Ganhe moedas vencendo treinadores e criaturas selvagens. ", "Earn coins by beating trainers and wild creatures. ") + nx, 14, Color(1, 1, 1, 0.75)))
			for id in _shop_mons():
				var have: bool = S.team.has(id) or S.box.has(id)
				var cid: String = id
				row.call(Data.cname(id), "%d %s · %s" % [Data.gpow(id), Game.L("Poder", "Power"), "/".join(Data.els(id).map(func(e): return Data.eln(e)))], mon_price(id), false, func(): _buy_mon(cid), Game.L("Já tem", "Owned") if have else "")
		"balls":
			v.add_child(UI.label(Game.L("Acabamentos especiais para a sua esfera. Também valem no Campo de Portais.", "Special finishes for your sphere. They also work on the Portal Field."), 14, Color(1, 1, 1, 0.75)))
			for bs in BALL_SHOP:
				var id: String = bs[0]
				var B: Dictionary = {}
				for x in Data.BALLS:
					if x.id == id:
						B = x
				var own: bool = St.ball().own.has(id)
				row.call(St.L(B.get("n", [id, id])), Game.L("Em uso", "In use") if St.ball().c == id else "", int(bs[1]), false, func(): _buy_ball(id, int(bs[1])), Game.L("Sua", "Yours") if own else "")

func _buy(k: String, ng: String, nh: String) -> void:
	var it: Dictionary = ITEMS[k]
	if int(S.coins) < int(it.price):
		Sfx.play("deny")
		return
	var msg := ""
	if k == "gate":
		S.gates.append(ng)
		msg = Game.L("Nova carta: ", "New card: ") + Data.gate_name(ng)
	elif k == "hab":
		S.habs.append(nh)
		msg = Game.L("Nova habilidade: ", "New ability: ") + Data.hab_name(nh)
	else:
		S.items[k] = int(S.items.get(k, 0)) + 1
		msg = Game.L("Comprou ", "Bought ") + L2(it.n) + "."
	S.coins = int(S.coins) - int(it.price)
	Sfx.play("coin")
	save()
	_hud()
	_open_shop(msg)

func _buy_mon(id: String) -> void:
	var pr := mon_price(id)
	if int(S.coins) < pr or S.team.has(id) or S.box.has(id):
		Sfx.play("deny")
		return
	S.coins = int(S.coins) - pr
	if S.team.size() < 3:
		S.team.append(id)
	else:
		S.box.append(id)
	Sfx.play("cheer")
	save()
	_hud()
	_follower()
	_open_shop(Data.cname(id) + (Game.L(" entrou na sua equipe!", " joined your team!") if S.team.has(id) else Game.L(" foi para a reserva (Menu › Equipe).", " went to storage (Menu › Team).")))

func _buy_ball(id: String, pr: int) -> void:
	var b := St.ball()
	if b.own.has(id):
		St.set_ball(id)
		_open_shop(Game.L("Esfera equipada!", "Sphere equipped!"))
		return
	if int(S.coins) < pr:
		Sfx.play("deny")
		return
	S.coins = int(S.coins) - pr
	b.own.append(id)
	b.c = id
	St.K["dh-ball"] = b
	save()
	_hud()
	Sfx.play("ach")
	_open_shop(Game.L("Esfera nova equipada!", "New sphere equipped!"))
