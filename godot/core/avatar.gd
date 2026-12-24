extends RefCounted
## Personagem customizado do jogador (e dos rivais): monta cabeça, cabelo, roupa, chapéu e capa
## de modelos diferentes no mesmo esqueleto (todos usam o mesmo rig de 41 ossos e as mesmas animações)
## e recolore pele, cabelo e roupa com um shader que lê a "casa" da textura-paleta (grade 8×4).
## Sem class_name: use  const Avatar := preload("res://core/avatar.gd")  (pacotes de atualização não registram classes novas).

const Parts := preload("res://core/avatar_parts.gd")

const BASE := "Rogue"                                   # modelo que fornece esqueleto e animações
const FACES := ["Rogue", "Knight", "Mage", "Barbarian", "Skeleton_Minion", "robot"]  # cabeça (rosto) sem o cabelo; 4 = caveira, 5 = robô (em código)
## cabelos: os 4 primeiros vêm dos modelos (Rogue_Hooded = só sobrancelhas, careca); os outros são feitos em código
const HAIRS := ["Rogue_Hooded", "Rogue", "Knight", "Mage", "buzz", "mohawk", "afro", "bun", "pony", "pigtails", "spiky", "curly",
	"long", "bob", "braid", "topknot", "twinbuns", "wavy", "dreads", "fringe"]
const BEARDS := ["", "Barbarian"]
const TOPS := ["Rogue", "Knight", "Mage", "Barbarian", "Skeleton_Warrior", "Skeleton_Rogue", "Skeleton_Mage", "Skeleton_Minion"]   # tronco + braços
const LEGS := ["Rogue", "Knight", "Mage", "Barbarian", "Skeleton_Warrior", "Skeleton_Rogue", "Skeleton_Mage", "Skeleton_Minion"]
const HATS := ["", "Mage", "Knight", "Barbarian", "Hood", "cap", "beanie", "crown", "cat", "horns", "halo", "Skeleton_Warrior", "Skeleton_Rogue", "Skeleton_Mage", "tophat", "headband", "flower", "antenna"]
const CAPES := ["", "Rogue", "Mage", "Knight", "Barbarian", "Skeleton_Rogue"]
const ACCS := ["", "glasses", "shades", "visor", "patch", "bandana", "phones", "stache"]   # rosto
const BACKS := ["", "bag", "quiver", "shield", "wings", "jet"]                         # costas
const MARKS := ["", "freckles", "blush", "paint", "scar", "holo", "eyemask"]           # pintura no rosto (shader)
const PATS := ["", "stripes", "check", "camo", "fade", "diamond", "dots", "zigzag", "hex", "flames", "stars"]  # estampa da roupa (shader)
const EARS := ["", "elf", "longelf", "round", "fox", "bunny", "bat", "fin", "robot", "bear"]     # orelhas
const NECKS := ["", "scarf", "bowtie", "tie", "necklace", "chain", "collar"]               # pescoço
const EYEK := ["", "glow", "lashes", "cyber", "star", "sleepy"]                         # estilo dos olhos

const SKIN_C := [Color("#ffdbc2"), Color("#f2c19c"), Color("#d9a077"), Color("#b97c52"), Color("#8d5a3a"), Color("#5e3a25"), Color("#9fd8a8"), Color("#a9b8ff"),
	Color("#fbe3d3"), Color("#c8935f"), Color("#3f271a"), Color("#d6b0ff")]
const HAIR_C := [Color("#1d1a1f"), Color("#4a2f1f"), Color("#8a5a32"), Color("#d8a64b"), Color("#f0e1b5"), Color("#b8432f"), Color("#e8e8ee"), Color("#3a6cff"), Color("#ff4fa8"), Color("#3fd17a"),
	Color("#a3a3ad"), Color("#ff8c1a"), Color("#8e44ad"), Color("#16a7c9")]
## cor da roupa: 0 = original do modelo
const CLOTH_C := [Color(0, 0, 0, 0), Color("#2f6cc0"), Color("#c0392b"), Color("#27ae60"), Color("#8e44ad"), Color("#f39c12"), Color("#1abc9c"), Color("#e84393"), Color("#2d3436"), Color("#ecf0f1"),
	Color("#f1c40f"), Color("#7f5539"), Color("#ff7675"), Color("#1e3a5f")]
## cor dos olhos: 0 = original
const EYE_C := [Color(0, 0, 0, 0), Color("#5a3418"), Color("#2e86de"), Color("#27ae60"), Color("#c08a2e"), Color("#8e44ad"), Color("#e74c3c"), Color("#5ff2ff"),
	Color("#ffd23f"), Color("#ff5ec8"), Color("#9aa4b5"), Color("#7dffa8")]

const REF_H := 2.19   # altura do modelo base (sem chapéu), para encaixar na altura pedida

static var _src := {}        # nome -> instância modelo (só para copiar malhas)
static var _shader: Shader
static var _ports := {}      # retratos já gerados (chave = cfg em texto)
static var _flt := {}        # malhas já filtradas

static func defaults() -> Dictionary:
	return {"skin": 1, "face": 0, "hair": 1, "hairc": 1, "beard": 0, "h": 1.0, "top": 0, "legs": 0, "hat": 0, "cape": 0, "cloth": 0,
		"eyec": 0, "mark": 0, "acc": 0, "back": 0, "legc": 0, "pat": 0, "ear": 0, "neck": 0, "eyek": 0}

## garante todas as chaves e limites
static func fix(c) -> Dictionary:
	var d := defaults()
	if c is Dictionary:
		for k in d:
			if c.has(k):
				d[k] = c[k]
	var lim := {"skin": SKIN_C.size(), "face": FACES.size(), "hair": HAIRS.size(), "hairc": HAIR_C.size(), "beard": BEARDS.size(), "top": TOPS.size(), "legs": LEGS.size(), "hat": HATS.size(), "cape": CAPES.size(), "cloth": CLOTH_C.size(),
		"eyec": EYE_C.size(), "mark": MARKS.size(), "acc": ACCS.size(), "back": BACKS.size(), "legc": CLOTH_C.size(), "pat": PATS.size(), "ear": EARS.size(), "neck": NECKS.size(), "eyek": EYEK.size()}
	for k in lim:
		d[k] = clampi(int(d[k]), 0, lim[k] - 1)
	d.h = clampf(float(d.h), 0.88, 1.12)
	return d

## personagem aleatório (rivais)
static func random(rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var natural := [0, 1, 2, 3, 4, 5, 6, 10, 11]
	return fix({"skin": [0, 1, 2, 3, 4, 5, 8, 9, 10][rng.randi() % 9], "face": rng.randi() % 4 if rng.randf() < 0.93 else 4 + rng.randi() % 2, "hair": 1 + rng.randi() % (HAIRS.size() - 1),
		"hairc": natural[rng.randi() % natural.size()] if rng.randf() < 0.85 else rng.randi() % HAIR_C.size(), "beard": 1 if rng.randf() < 0.2 else 0, "h": rng.randf_range(0.92, 1.08), "top": rng.randi() % TOPS.size(), "legs": rng.randi() % LEGS.size(),
		"hat": rng.randi() % HATS.size() if rng.randf() < 0.4 else 0, "cape": rng.randi() % CAPES.size() if rng.randf() < 0.6 else 0, "cloth": rng.randi() % CLOTH_C.size(),
		"eyec": rng.randi() % 5 if rng.randf() < 0.5 else 0, "mark": rng.randi() % MARKS.size() if rng.randf() < 0.3 else 0, "acc": rng.randi() % ACCS.size() if rng.randf() < 0.3 else 0,
		"back": rng.randi() % BACKS.size() if rng.randf() < 0.3 else 0, "legc": rng.randi() % CLOTH_C.size() if rng.randf() < 0.4 else 0, "pat": rng.randi() % PATS.size() if rng.randf() < 0.3 else 0,
		"ear": rng.randi() % EARS.size() if rng.randf() < 0.25 else 0, "neck": rng.randi() % NECKS.size() if rng.randf() < 0.3 else 0, "eyek": rng.randi() % EYEK.size() if rng.randf() < 0.25 else 0})

static func _model(name: String) -> Node3D:
	if not _src.has(name):
		var ps: PackedScene = load("res://assets/models/%s.glb" % name)
		_src[name] = ps.instantiate() if ps else null
	return _src[name]

static func _mesh(model: String, part: String) -> MeshInstance3D:
	var m := _model(model)
	if m == null:
		return null
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if str(mi.name) == part:
			return mi
	return null

## cópia da malha só com os triângulos cujas "casas" da textura passam no filtro (keep inválido = todos),
## guardando a posição de repouso de cada vértice em CUSTOM0 (o shader desenha pinturas e estampas com ela)
static func _filter(mesh: Mesh, keep: Callable) -> ArrayMesh:
	var arr := mesh.surface_get_arrays(0)
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var vx: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var out := PackedInt32Array()
	if keep.is_valid():
		for t in range(0, idx.size(), 3):
			var u: Vector2 = (uv[idx[t]] + uv[idx[t + 1]] + uv[idx[t + 2]]) / 3.0
			var k := clampi(int(fposmod(u.y, 1.0) * 4), 0, 3) * 8 + clampi(int(fposmod(u.x, 1.0) * 8), 0, 7)
			if keep.call(k, (vx[idx[t]] + vx[idx[t + 1]] + vx[idx[t + 2]]) / 3.0):
				out.append_array([idx[t], idx[t + 1], idx[t + 2]])
	else:
		out = idx
	arr[Mesh.ARRAY_INDEX] = out
	var rest := PackedFloat32Array()
	rest.resize(vx.size() * 4)
	for i in vx.size():
		rest[i * 4] = vx[i].x
		rest[i * 4 + 1] = vx[i].y
		rest[i * 4 + 2] = vx[i].z
		rest[i * 4 + 3] = 1.0
	arr[Mesh.ARRAY_CUSTOM0] = rest
	var fl := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if mesh.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS:
		fl |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	var am := ArrayMesh.new()
	if out.size() > 0:
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fl)
		am.surface_set_material(0, mesh.surface_get_material(0))
	return am

## role: "head" (rosto/cabelo: pele, cabelo, olhos e pintura), "top" (roupa de cima + estampa), "legs" (calça), "" (resto)
static func _mat(src: Mesh, c: Dictionary, role: String) -> ShaderMaterial:
	if _shader == null:
		_shader = load("res://core/avatar.gdshader")
	var sm := ShaderMaterial.new()
	sm.shader = _shader
	var bm: BaseMaterial3D = src.surface_get_material(0)
	sm.set_shader_parameter("tex", bm.albedo_texture if bm else null)
	sm.set_shader_parameter("skin_c", SKIN_C[c.skin])
	sm.set_shader_parameter("hair_c", HAIR_C[c.hairc])
	var cl: Color = CLOTH_C[c.cloth]
	if role == "legs" and int(c.legc) > 0:
		cl = CLOTH_C[c.legc]
	sm.set_shader_parameter("cloth_c", cl)
	sm.set_shader_parameter("cloth_on", 0.0 if cl.a == 0.0 else 1.0)
	sm.set_shader_parameter("head", 1.0 if role == "head" else 0.0)
	if role == "head":
		var ec: Color = EYE_C[c.eyec]
		sm.set_shader_parameter("eye_c", ec)
		sm.set_shader_parameter("eye_on", 0.0 if ec.a == 0.0 else 1.0)
		sm.set_shader_parameter("mark", int(c.mark))
		sm.set_shader_parameter("eye_glow", 1.0 if EYEK[c.eyek] == "glow" else 0.0)
	if role == "top":
		sm.set_shader_parameter("pat", int(c.pat))
	return sm

## cor "de destaque" para peças feitas em código (boné, mochila...): a cor da roupa, ou uma cor do modelo
static func _accent(c: Dictionary) -> Color:
	var cl: Color = CLOTH_C[c.cloth]
	if cl.a > 0:
		return cl
	return [Color("#2e8b57"), Color("#2f6cc0"), Color("#7d3cb5"), Color("#b5432f")][int(c.top) % 4]

## monta o personagem: devolve o nó do modelo (com Skeleton3D e AnimationPlayer)
static func build(cfg) -> Node3D:
	var c := fix(cfg)
	var ps: PackedScene = load("res://assets/models/%s.glb" % BASE)
	var root: Node3D = ps.instantiate()
	var sk: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0]
	for ch in sk.get_children():
		sk.remove_child(ch)
		ch.free()
	var acc := _accent(c)
	var fc: String = FACES[c.face]
	var special: bool = int(c.face) >= 4
	# rosto: cabeça sem o cabelo (casa 1)
	if fc == "robot":
		_add_parts(sk, "head", Parts.robot_head(acc, SKIN_C[c.skin]))
	elif fc == "Skeleton_Minion":
		for p in ["_Head", "_Jaw", "_Eyes"]:
			_add_skinned(sk, fc, fc + p, Callable(), c, "", "")
	else:
		_add_skinned(sk, fc, fc + "_Head", func(k, _p): return k != 1 and k != 9, c, "head", "face")
	# cabelo (com sobrancelhas)
	var hs: String = HAIRS[c.hair]
	if special:
		pass   # caveira e robô não usam cabelo
	elif c.hair < 4:
		_add_skinned(sk, hs, "Rogue_Head_Hooded" if hs == "Rogue_Hooded" else hs + "_Head", func(k, _p): return k == 1 or (k == 9 and hs == "Mage"), c, "head", "hair")
	else:
		_add_skinned(sk, "Rogue_Hooded", "Rogue_Head_Hooded", func(k, _p): return k == 1, c, "head", "hair")
	if not special and (c.hair == 0 or hs == "mohawk") and c.face != 3:
		# careca: topo e nuca da cabeça do bárbaro (mesmo formato de crânio dos outros rostos)
		var fz := 0.1 if c.face == 1 else 0.28
		var fy := 1.98 if c.face == 1 else 1.66
		_add_skinned(sk, "Barbarian", "Barbarian_Head", func(k, p): return k == 0 and not (p.z > fz and p.y < fy), c, "head", "skull%d" % c.face)
	if c.hair >= 4 and not special:
		_add_parts(sk, "head", [Parts.hair(hs, HAIR_C[c.hairc], SKIN_C[c.skin])])
	# orelhas e olhos
	if EARS[c.ear] != "" and fc != "robot":
		_add_parts(sk, "head", Parts.ears(EARS[c.ear], SKIN_C[c.skin], HAIR_C[c.hairc], acc))
	if EYEK[c.eyek] in ["lashes", "cyber", "star", "sleepy"] and not special:
		var ec: Color = EYE_C[c.eyec]
		_add_parts(sk, "head", Parts.eyes(EYEK[c.eyek], ec if ec.a > 0 else Color("#5ff2ff"), SKIN_C[c.skin], HAIR_C[c.hairc]))
	# barba
	if BEARDS[c.beard] != "" and not special:
		_add_skinned(sk, "Barbarian", "Barbarian_Head", func(k, p): return k == 1 and p.y < 1.6, c, "head", "beard")
	# roupa
	var tp: String = TOPS[c.top]
	for p in ["_Body", "_ArmLeft", "_ArmRight"]:
		_add_skinned(sk, tp, tp + p, Callable(), c, "top", "all")
	var lg: String = LEGS[c.legs]
	for p in ["_LegLeft", "_LegRight"]:
		_add_skinned(sk, lg, lg + p, Callable(), c, "legs", "all")
	# chapéu
	var ht: String = HATS[c.hat]
	match ht:
		"":
			pass
		"Mage":
			_add_attached(sk, "head", "Mage", "Mage_Hat", c)
		"Knight":
			_add_attached(sk, "head", "Knight", "Knight_Helmet", c)
		"Barbarian":
			_add_attached(sk, "head", "Barbarian", "Barbarian_Hat", c)
		"Hood":
			_add_skinned(sk, "Rogue_Hooded", "Rogue_Head_Hooded", func(k, _p): return k != 0 and k != 1 and k != 2, c, "", "hood")
		"Skeleton_Warrior":
			_add_attached(sk, "head", ht, ht + "_Helmet", c)
		"Skeleton_Rogue":
			_add_attached(sk, "head", ht, ht + "_Hood", c)
		"Skeleton_Mage":
			_add_attached(sk, "head", ht, ht + "_Hat", c)
		_:
			_add_parts(sk, "head", Parts.hat(ht, acc, HAIR_C[c.hairc]))
	# pescoço, rosto e costas
	if NECKS[c.neck] != "":
		_add_parts(sk, "chest", Parts.neck(NECKS[c.neck], CLOTH_C[c.cloth] if CLOTH_C[c.cloth].a > 0 else acc))
	if ACCS[c.acc] != "":
		_add_parts(sk, "head", Parts.face_acc(ACCS[c.acc], acc, HAIR_C[c.hairc]))
	match BACKS[c.back]:
		"":
			pass
		"quiver":
			_add_gear(sk, "quiver", Transform3D(Basis(Vector3.BACK, deg_to_rad(-30)) * Basis(Vector3.RIGHT, deg_to_rad(8)), Vector3(0.05, 0.02, -0.4)), 1.1)
		"shield":
			_add_gear(sk, "shield_round", Transform3D(Basis(Vector3.UP, PI), Vector3(0, -0.12, -0.42)), 0.95)
		_:
			_add_parts(sk, "chest", Parts.back(BACKS[c.back], acc))
	# capa
	var cp: String = CAPES[c.cape]
	if cp != "":
		_add_attached(sk, "chest", cp, cp + "_Cape", c)
	root.set_meta("avatar", c)
	return root

static func _add_skinned(sk: Skeleton3D, model: String, part: String, keep: Callable, c: Dictionary, role: String, tag: String = "") -> void:
	var src := _mesh(model, part)
	if src == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = part
	if tag != "":
		var key := part + "/" + tag
		if not _flt.has(key):
			_flt[key] = _filter(src.mesh, keep)
		mi.mesh = _flt[key]
	else:
		mi.mesh = src.mesh
	if mi.mesh.get_surface_count() == 0:
		mi.free()
		return
	mi.skin = src.skin
	mi.transform = src.transform
	mi.material_override = _mat(src.mesh, c, role)
	sk.add_child(mi)
	mi.skeleton = NodePath("..")

static func _add_attached(sk: Skeleton3D, bone: String, model: String, part: String, c: Dictionary) -> void:
	var src := _mesh(model, part)
	if src == null:
		return
	var ba := BoneAttachment3D.new()
	ba.bone_name = bone
	sk.add_child(ba)
	var mi := MeshInstance3D.new()
	mi.name = part
	mi.mesh = src.mesh
	mi.transform = src.transform
	mi.material_override = _mat(src.mesh, c, "")
	ba.add_child(mi)

## peças feitas em código: lista de [malha, material], presas ao osso
static func _add_parts(sk: Skeleton3D, bone: String, parts: Array) -> void:
	var ba: BoneAttachment3D = null
	for pm in parts:
		if pm[0] == null:
			continue
		if ba == null:
			ba = BoneAttachment3D.new()
			ba.bone_name = bone
			sk.add_child(ba)
		var mi := MeshInstance3D.new()
		mi.mesh = pm[0]
		mi.material_override = pm[1]
		ba.add_child(mi)

## item do pacote de equipamentos (aljava, escudo) preso nas costas
static func _add_gear(sk: Skeleton3D, part: String, xf: Transform3D, sc: float) -> void:
	var src := _mesh("gear", part)
	if src == null:
		return
	var ba := BoneAttachment3D.new()
	ba.bone_name = "chest"
	sk.add_child(ba)
	var mi := MeshInstance3D.new()
	mi.mesh = src.mesh
	mi.transform = xf.scaled_local(Vector3.ONE * sc)
	ba.add_child(mi)

## texto curto para guardar/enviar (online, save)
static func pack(c: Dictionary) -> String:
	var d := fix(c)
	return "%d.%d.%d.%d.%d.%d.%d.%d.%d.%d.%d.%d.%d.%d.%d.%d.%d.%d.%d.%d" % [d.skin, d.face, d.hair, d.hairc, roundi(d.h * 100), d.top, d.legs, d.hat, d.cape, d.cloth, d.beard,
		d.eyec, d.mark, d.acc, d.back, d.legc, d.pat, d.ear, d.neck, d.eyek]

static func unpack(s: String) -> Dictionary:
	var p := s.split(".")
	if p.size() < 11:
		return defaults()
	var d := {"skin": int(p[0]), "face": int(p[1]), "hair": int(p[2]), "hairc": int(p[3]), "h": int(p[4]) / 100.0, "top": int(p[5]), "legs": int(p[6]), "hat": int(p[7]), "cape": int(p[8]), "cloth": int(p[9]), "beard": int(p[10])}
	var ext := ["eyec", "mark", "acc", "back", "legc", "pat", "ear", "neck", "eyek"]
	for i in ext.size():
		if p.size() > 11 + i:
			d[ext[i]] = int(p[11 + i])
	return fix(d)

# ---------- ids de personagem ----------
## "me" = o jogador · "@<código>~<skin>" = outro jogador ou rival gerado · outro texto = aparência fixa (NPC)
static func of(id) -> Dictionary:
	var s := str(id)
	if s == "" or s == "me":
		return St.avatar()
	if s.begins_with("@"):
		return unpack(s.substr(1).split("~")[0])
	return preset(s)

static func skin_of(id) -> String:
	var s := str(id)
	if s == "me":
		return St.hs_cur("me")
	if s.begins_with("@") and s.contains("~"):
		return s.split("~")[1]
	return ""

static func net_id(c: Dictionary, sk: String = "") -> String:
	return "@" + pack(c) + ("~" + sk if sk != "" else "")

static func preset(id: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("hb-npc-" + id)
	return random(rng)

## rival com aparência nova a cada partida
static func rival_id() -> String:
	return net_id(random())

# ---------- skins de duelista ----------
static func apply_skin(root: Node, T: Array) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var sm = mi.material_override
		if not (sm is ShaderMaterial):
			continue
		sm.set_shader_parameter("cloth_c", T[0])
		sm.set_shader_parameter("cloth_on", 1.0)
		sm.set_shader_parameter("tint_amt", float(T[1]) * 0.55)
		if T.size() > 2:
			var g: Color = T[2]
			g.a = 0.22
			sm.set_shader_parameter("glow_c", g)

# ---------- retrato ----------
## devolve na hora uma textura que é preenchida quando o retrato fica pronto
static func portrait(id) -> Texture2D:
	var c := of(id)
	var key := pack(c) + "~" + skin_of(id)
	if _ports.has(key):
		return _ports[key]
	var tex := ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
	_ports[key] = tex
	_render(c, skin_of(id), tex)
	return tex

static func _render(c: Dictionary, sk: String, tex: ImageTexture) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or DisplayServer.get_name() == "headless":
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(192, 192)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var m := build(c)
	var T = Beast.HSKIN.get(sk)
	if T:
		apply_skin(m, T)
	m.rotation_degrees.y = 18
	vp.add_child(m)
	var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	if ap.has_animation("Idle"):
		ap.play("Idle")
		ap.seek(0.4, true)
		ap.pause()
	var cam := Camera3D.new()
	cam.fov = 30
	var top := 2.25 if c.hat in [1, 2, 3, 7, 9, 11, 12, 13, 14, 17] or c.hair in [5, 6, 10, 15, 16] or c.ear in [2, 4, 5, 6] else 2.05
	var cp := Vector3(0, 1.62 + (top - 2.05) * 0.5, 3.7 + (top - 2.05) * 1.6)
	cam.transform = Transform3D(Basis.looking_at(Vector3(0, 1.5 + (top - 2.05) * 0.5, 0) - cp), cp)
	vp.add_child(cam)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-30, 35, 0)
	l.light_energy = 1.1
	vp.add_child(l)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_CLEAR_COLOR
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.75
	vp.add_child(we)
	tree.root.add_child.call_deferred(vp)
	await tree.process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if is_instance_valid(vp):
		var img := vp.get_texture().get_image()
		if img:
			tex.set_image(img)
		vp.queue_free()
