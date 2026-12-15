extends RefCounted
## Personagem customizado do jogador (e dos rivais): monta cabeça, cabelo, roupa, chapéu e capa
## de modelos diferentes no mesmo esqueleto (todos usam o mesmo rig de 41 ossos e as mesmas animações)
## e recolore pele, cabelo e roupa com um shader que lê a "casa" da textura-paleta (grade 8×4).
## Sem class_name: use  const Avatar := preload("res://core/avatar.gd")  (pacotes de atualização não registram classes novas).

const BASE := "Rogue"                                   # modelo que fornece esqueleto e animações
const FACES := ["Rogue", "Knight", "Mage"]               # cabeça (rosto) sem o cabelo
const HAIRS := ["Rogue_Hooded", "Rogue", "Knight", "Mage"]   # Rogue_Hooded = só sobrancelhas (careca)
const BEARDS := ["", "Barbarian"]
const TOPS := ["Rogue", "Knight", "Mage", "Barbarian"]   # tronco + braços
const LEGS := ["Rogue", "Knight", "Mage", "Barbarian"]
const HATS := ["", "Mage", "Knight", "Barbarian", "Hood"]
const CAPES := ["", "Rogue", "Mage", "Knight", "Barbarian"]

const SKIN_C := [Color("#ffdbc2"), Color("#f2c19c"), Color("#d9a077"), Color("#b97c52"), Color("#8d5a3a"), Color("#5e3a25"), Color("#9fd8a8"), Color("#a9b8ff")]
const HAIR_C := [Color("#1d1a1f"), Color("#4a2f1f"), Color("#8a5a32"), Color("#d8a64b"), Color("#f0e1b5"), Color("#b8432f"), Color("#e8e8ee"), Color("#3a6cff"), Color("#ff4fa8"), Color("#3fd17a")]
## cor da roupa: 0 = original do modelo
const CLOTH_C := [Color(0, 0, 0, 0), Color("#2f6cc0"), Color("#c0392b"), Color("#27ae60"), Color("#8e44ad"), Color("#f39c12"), Color("#1abc9c"), Color("#e84393"), Color("#2d3436"), Color("#ecf0f1")]

const REF_H := 2.19   # altura do modelo base (sem chapéu), para encaixar na altura pedida

static var _src := {}        # nome -> instância modelo (só para copiar malhas)
static var _shader: Shader
static var _ports := {}      # retratos já gerados (chave = cfg em texto)
static var _flt := {}        # malhas já filtradas

static func defaults() -> Dictionary:
	return {"skin": 1, "face": 0, "hair": 1, "hairc": 1, "beard": 0, "h": 1.0, "top": 0, "legs": 0, "hat": 0, "cape": 0, "cloth": 0}

## garante todas as chaves e limites
static func fix(c) -> Dictionary:
	var d := defaults()
	if c is Dictionary:
		for k in d:
			if c.has(k):
				d[k] = c[k]
	var lim := {"skin": SKIN_C.size(), "face": FACES.size(), "hair": HAIRS.size(), "hairc": HAIR_C.size(), "beard": BEARDS.size(), "top": TOPS.size(), "legs": LEGS.size(), "hat": HATS.size(), "cape": CAPES.size(), "cloth": CLOTH_C.size()}
	for k in lim:
		d[k] = clampi(int(d[k]), 0, lim[k] - 1)
	d.h = clampf(float(d.h), 0.88, 1.12)
	return d

## personagem aleatório (rivais)
static func random(rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	return fix({"skin": rng.randi() % 6, "face": rng.randi() % FACES.size(), "hair": 1 + rng.randi() % (HAIRS.size() - 1),
		"hairc": rng.randi() % 7 if rng.randf() < 0.85 else rng.randi() % HAIR_C.size(), "beard": 1 if rng.randf() < 0.2 else 0, "h": rng.randf_range(0.92, 1.08), "top": rng.randi() % TOPS.size(), "legs": rng.randi() % LEGS.size(),
		"hat": rng.randi() % HATS.size() if rng.randf() < 0.45 else 0, "cape": rng.randi() % CAPES.size(), "cloth": rng.randi() % CLOTH_C.size()})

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

## cópia da malha só com os triângulos cujas "casas" da textura passam no filtro
static func _filter(mesh: Mesh, keep: Callable) -> ArrayMesh:
	var arr := mesh.surface_get_arrays(0)
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var vx: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var out := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		var u: Vector2 = (uv[idx[t]] + uv[idx[t + 1]] + uv[idx[t + 2]]) / 3.0
		var k := clampi(int(fposmod(u.y, 1.0) * 4), 0, 3) * 8 + clampi(int(fposmod(u.x, 1.0) * 8), 0, 7)
		if keep.call(k, (vx[idx[t]].y + vx[idx[t + 1]].y + vx[idx[t + 2]].y) / 3.0):
			out.append_array([idx[t], idx[t + 1], idx[t + 2]])
	arr[Mesh.ARRAY_INDEX] = out
	var am := ArrayMesh.new()
	if out.size() > 0:
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(0, mesh.surface_get_material(0))
	return am

static func _mat(src: Mesh, c: Dictionary, head: bool) -> ShaderMaterial:
	if _shader == null:
		_shader = load("res://core/avatar.gdshader")
	var sm := ShaderMaterial.new()
	sm.shader = _shader
	var bm: BaseMaterial3D = src.surface_get_material(0)
	sm.set_shader_parameter("tex", bm.albedo_texture if bm else null)
	sm.set_shader_parameter("skin_c", SKIN_C[c.skin])
	sm.set_shader_parameter("hair_c", HAIR_C[c.hairc])
	var cl: Color = CLOTH_C[c.cloth]
	sm.set_shader_parameter("cloth_c", cl)
	sm.set_shader_parameter("cloth_on", 0.0 if cl.a == 0.0 else 1.0)
	sm.set_shader_parameter("head", 1.0 if head else 0.0)
	return sm

## monta o personagem: devolve o nó do modelo (com Skeleton3D e AnimationPlayer)
static func build(cfg) -> Node3D:
	var c := fix(cfg)
	var ps: PackedScene = load("res://assets/models/%s.glb" % BASE)
	var root: Node3D = ps.instantiate()
	var sk: Skeleton3D = root.find_children("*", "Skeleton3D", true, false)[0]
	for ch in sk.get_children():
		sk.remove_child(ch)
		ch.free()
	# rosto: cabeça sem o cabelo (casa 1)
	_add_skinned(sk, FACES[c.face], FACES[c.face] + "_Head", func(k, _y): return k != 1, c, true, "face")
	# cabelo (com sobrancelhas)
	var hs: String = HAIRS[c.hair]
	_add_skinned(sk, hs, "Rogue_Head_Hooded" if hs == "Rogue_Hooded" else hs + "_Head", func(k, _y): return k == 1, c, true, "hair")
	# barba
	if BEARDS[c.beard] != "":
		_add_skinned(sk, "Barbarian", "Barbarian_Head", func(k, y): return k == 1 and y < 1.6, c, true, "beard")
	# roupa
	var tp: String = TOPS[c.top]
	for p in ["_Body", "_ArmLeft", "_ArmRight"]:
		_add_skinned(sk, tp, tp + p, Callable(), c, false)
	var lg: String = LEGS[c.legs]
	for p in ["_LegLeft", "_LegRight"]:
		_add_skinned(sk, lg, lg + p, Callable(), c, false)
	# chapéu
	match HATS[c.hat]:
		"Mage":
			_add_attached(sk, "head", "Mage", "Mage_Hat", c)
		"Knight":
			_add_attached(sk, "head", "Knight", "Knight_Helmet", c)
		"Barbarian":
			_add_attached(sk, "head", "Barbarian", "Barbarian_Hat", c)
		"Hood":
			_add_skinned(sk, "Rogue_Hooded", "Rogue_Head_Hooded", func(k, _y): return k != 0 and k != 1 and k != 2, c, false, "hood")
	# capa
	var cp: String = CAPES[c.cape]
	if cp != "":
		_add_attached(sk, "chest", cp, cp + "_Cape", c)
	root.set_meta("avatar", c)
	return root

static func _add_skinned(sk: Skeleton3D, model: String, part: String, keep: Callable, c: Dictionary, head: bool, tag: String = "") -> void:
	var src := _mesh(model, part)
	if src == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = part
	if keep.is_valid():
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
	mi.material_override = _mat(src.mesh, c, head)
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
	mi.material_override = _mat(src.mesh, c, false)
	ba.add_child(mi)

## texto curto para guardar/enviar (online, save)
static func pack(c: Dictionary) -> String:
	var d := fix(c)
	return "%d.%d.%d.%d.%d.%d.%d.%d.%d.%d.%d" % [d.skin, d.face, d.hair, d.hairc, roundi(d.h * 100), d.top, d.legs, d.hat, d.cape, d.cloth, d.beard]

static func unpack(s: String) -> Dictionary:
	var p := s.split(".")
	if p.size() < 11:
		return defaults()
	return fix({"skin": int(p[0]), "face": int(p[1]), "hair": int(p[2]), "hairc": int(p[3]), "h": int(p[4]) / 100.0, "top": int(p[5]), "legs": int(p[6]), "hat": int(p[7]), "cape": int(p[8]), "cloth": int(p[9]), "beard": int(p[10])})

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
	var top := 2.25 if c.hat in [1, 2, 3] else 2.05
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
