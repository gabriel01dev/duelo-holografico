class_name Forge
## Forja das criaturas: monta em código as 16 feras de batalha blindadas (design próprio do Holobeasts),
## com placas metálicas, chifres e garras, núcleo elemental brilhante e olhos de energia.
## Frente = +Z, altura de referência ~1.6 (o Beast ajusta a escala final).

const PAL := {
	"fogo": {"a": Color("#c42a1a"), "b": Color("#ff7a1c"), "e": Color("#ffb03a")},
	"agua": {"a": Color("#1554c4"), "b": Color("#21bfd6"), "e": Color("#4ff0ff")},
	"ar": {"a": Color("#d9e6f4"), "b": Color("#5fbfff"), "e": Color("#a8f4ff")},
	"terra": {"a": Color("#6e4520"), "b": Color("#c98f33"), "e": Color("#ffcc44")},
	"luz": {"a": Color("#f2dc8c"), "b": Color("#fff6d6"), "e": Color("#fff1a0")},
	"trevas": {"a": Color("#33205e"), "b": Color("#8a48f0"), "e": Color("#c07bff")},
}
const UNDER := {"vale": Color("#1d2a22"), "sombra": Color("#1a1622"), "dunas": Color("#2c2318"), "abismo": Color("#101a2c"), "neutra": Color("#22262e")}

## skins: trocam o metal (a, b), o traje de baixo (u), o acabamento (t) e a energia (e)
const SKIN := {
	"eclipse": {"a": Color("#2a1850"), "b": Color("#5a32a8"), "u": Color("#0d0a18"), "t": Color("#b9a4ff"), "e": Color("#c07bff")},
	"glacial": {"a": Color("#bfe6ff"), "b": Color("#6fc8ff"), "u": Color("#1a3550"), "t": Color("#ffffff"), "e": Color("#a8f4ff"), "rough": 0.12},
	"magma": {"a": Color("#24120c"), "b": Color("#3a1c12"), "u": Color("#120806"), "t": Color("#ff8a2a"), "e": Color("#ff6a1a"), "vein": 1},
	"cristal": {"a": Color("#bff4ff"), "b": Color("#e8fdff"), "u": Color("#4a8fb0"), "t": Color("#ffffff"), "e": Color("#6fe3ff"), "glass": 1},
	"holo": {"a": Color("#e8e8ff"), "b": Color("#ffd8ff"), "u": Color("#30305a"), "t": Color("#ffffff"), "e": Color("#ff7ad9"), "irid": 1},
	"ouro": {"a": Color("#ffc23a"), "b": Color("#ffdf7a"), "u": Color("#3a2a10"), "t": Color("#fff4c8"), "e": Color("#fff1a0"), "metal": 0.55, "rough": 0.18},
	"fundador": {"a": Color("#20c9b2"), "b": Color("#7dffe8"), "u": Color("#0c2a2a"), "t": Color("#ffd166"), "e": Color("#5effd8")},
	"inferno": {"a": Color("#1a0c08"), "b": Color("#2c140c"), "u": Color("#0a0504"), "t": Color("#ffd34a"), "e": Color("#ff6a1a"), "vein": 1},
	"galaxia": {"a": Color("#1a1040"), "b": Color("#8a5cff"), "u": Color("#07061a"), "t": Color("#4fd8ff"), "e": Color("#4fd8ff"), "irid": 1},
	"tempestade": {"a": Color("#24406e"), "b": Color("#4fb8ff"), "u": Color("#0e1a30"), "t": Color("#e8f6ff"), "e": Color("#e8f6ff"), "vein": 1},
	"espectral": {"a": Color("#3dffc8"), "b": Color("#c8fff0"), "u": Color("#0c3a30"), "t": Color("#ffffff"), "e": Color("#3dffc8"), "glass": 1},
	"sakura": {"a": Color("#fff2f6"), "b": Color("#ff8fc0"), "u": Color("#4a2236"), "t": Color("#ffd27a"), "e": Color("#ff8fc0"), "rough": 0.3},
	"abissal": {"a": Color("#0a2a40"), "b": Color("#14d8e8"), "u": Color("#04121c"), "t": Color("#7cffb0"), "e": Color("#7cffb0"), "vein": 1},
	"solar": {"a": Color("#ffc23a"), "b": Color("#fff4c8"), "u": Color("#5a3a10"), "t": Color("#ffffff"), "e": Color("#fff4c8"), "metal": 0.5, "rough": 0.18},
	"glitch": {"a": Color("#141428"), "b": Color("#ff3ad9"), "u": Color("#05050c"), "t": Color("#3af0ff"), "e": Color("#3af0ff"), "irid": 1},
}

var R: BeastRig
var M := {}
var cid := ""
var skin := ""
var head_k := 1.0

static func build(id: String, sk: String = "") -> BeastRig:
	var f := Forge.new()
	f.skin = sk if SKIN.has(sk) else ""
	return f._make(id)

func _make(id: String) -> BeastRig:
	cid = id
	R = BeastRig.new()
	R.name = "Rig"
	_mats()
	match id:
		"c1": _barkling()
		"c2": _buzzle()
		"c3": _sporo()
		"c4": _bramblor()
		"c5": _ashskull()
		"c6": _duskhood()
		"c7": _gnawbone()
		"c8": _hexie()
		"c9": _flitwing()
		"c10": _stingeye()
		"c11": _dunehorn()
		"c12": _chilimp()
		"c13": _dewby()
		"c14": _snapclaw()
		"c15": _voltfin()
		"c16": _inkmaw()
		_: _chilimp()
	R.finish()
	return R

# ================= materiais =================
func _mats() -> void:
	var els: Array = Data.els(cid)
	var e0: String = els[0] if els.size() > 0 else "fogo"
	var e1: String = els[1] if els.size() > 1 else e0
	var P0: Dictionary = PAL.get(e0, PAL.fogo)
	var P1: Dictionary = PAL.get(e1, P0)
	var tribe := Data.tribe(cid)
	M.a = _metal(P0.a, 0.55, 0.3)
	M.b = _metal(P1.b if e1 != e0 else P0.b, 0.6, 0.26)
	M.u = _metal(UNDER.get(tribe, UNDER.neutra), 0.85, 0.42)
	var gold := e0 in ["fogo", "terra", "luz"]
	M.t = _metal(Color("#e8b54a") if gold else Color("#cdd8e8"), 1.0, 0.2)
	M.bone = _metal(Color("#efe4cc"), 0.15, 0.45)
	var ge: Color = P0.e
	var ge2: Color = P1.e
	if skin != "":
		var S: Dictionary = SKIN[skin]
		var mt: float = S.get("metal", 0.7)
		var rg: float = S.get("rough", 0.22)
		M.a = _metal(S.a, mt, rg)
		M.b = _metal(S.b, mt, rg)
		M.u = _metal(S.u, 0.85, 0.4)
		M.t = _metal(S.t, 1.0, 0.15)
		ge = S.e
		ge2 = S.e.lerp(S.t, 0.3)
		if S.get("glass", 0):
			for k in ["a", "b"]:
				var m: StandardMaterial3D = M[k]
				m.albedo_color.a = 0.55
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.emission_enabled = true
				m.emission = S.e
				m.emission_energy_multiplier = 0.25
				m.metallic = 0.1
				m.roughness = 0.05
				R.glows.append({"m": m, "e": 0.25})
		if S.get("vein", 0):
			for k in ["a", "b"]:
				_veins(M[k], S.e)
		if S.get("irid", 0):
			for k in ["a", "b"]:
				_irid(M[k], S.e, S.b)
	M.g = _glow(ge, 1.25)
	M.g2 = _glow(ge2, 1.0)
	M.eye = _glow(Color("#fff6c8").lerp(ge, 0.5), 1.5)
	R.eyes.append(M.eye)
	var mem := StandardMaterial3D.new()
	mem.albedo_color = Color(P1.b.r, P1.b.g, P1.b.b, 0.55)
	mem.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mem.cull_mode = BaseMaterial3D.CULL_DISABLED
	mem.emission_enabled = true
	mem.emission = P1.e
	mem.emission_energy_multiplier = 0.35
	mem.roughness = 0.35
	mem.metallic = 0.2
	M.mem = mem
	R.glows.append({"m": mem, "e": 0.35})

## rachaduras de energia (magma, inferno, tempestade, abissal)
static var _vein_tex: NoiseTexture2D
func _veins(m: StandardMaterial3D, c: Color) -> void:
	if _vein_tex == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_CELLULAR
		n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		n.frequency = 0.04
		_vein_tex = NoiseTexture2D.new()
		_vein_tex.noise = n
		_vein_tex.seamless = true
		_vein_tex.width = 256
		_vein_tex.height = 256
		var g := Gradient.new()
		g.set_offset(0, 0.0)
		g.set_color(0, Color.WHITE)
		g.set_offset(1, 0.11)
		g.set_color(1, Color.BLACK)
		_vein_tex.color_ramp = g
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 4.0
	m.emission_texture = _vein_tex
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.45
	R.glows.append({"m": m, "e": 4.0})

## brilho furta-cor (holográfica, galáxia, glitch)
func _irid(m: StandardMaterial3D, c: Color, c2: Color) -> void:
	m.rim = 1.0
	m.rim_tint = 0.0
	m.emission_enabled = true
	m.emission = c.lerp(c2, 0.5)
	m.emission_energy_multiplier = 0.3
	m.clearcoat = 1.0
	R.glows.append({"m": m, "e": 0.3})

func _metal(c: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	m.metallic_specular = 0.7
	m.clearcoat_enabled = true
	m.clearcoat = 0.7
	m.clearcoat_roughness = 0.12
	m.rim_enabled = true
	m.rim = 0.25
	m.rim_tint = 0.6
	return m

func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	m.roughness = 0.2
	R.glows.append({"m": m, "e": e})
	return m

# ================= ajudantes =================
func piv(parent: Node3D, pos: Vector3, nm: String = "", rot: Vector3 = Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees = rot
	parent.add_child(n)
	if nm != "":
		n.name = nm
		R.reg(nm, n)
	return n

func mi(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.rotation_degrees = rot
	m.scale = scl
	parent.add_child(m)
	return m

## tubo afinando ao longo de -Y (membros)
func limb(len: float, r0: float, r1: float, segs: int = 6) -> ArrayMesh:
	return MK.lathe([Vector2(r1 * 0.6, -len - r1 * 0.3), Vector2(r1, -len), Vector2((r0 + r1) * 0.55, -len * 0.5), Vector2(r0, -r0 * 0.2), Vector2(r0 * 0.55, r0 * 0.5)], segs)

## corpo alongado em Z: perfil [(raio, z)] ; sv = achatamento vertical
func hull(prof: Array, segs: int = 8, sv: float = 0.85) -> ArrayMesh:
	return MK.lathe(prof, segs, 1.0, sv, [], PI / segs)

func put_hull(parent: Node3D, prof: Array, mat: Material, pos: Vector3 = Vector3.ZERO, segs: int = 8, sv: float = 0.85, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	# lathe em Y girado para Z (Y -> Z)
	var m := mi(parent, hull(prof, segs, sv), mat, pos, Vector3(90, 0, 0) + rot)
	return m

## núcleo elemental no peito (com aro)
func core(parent: Node3D, pos: Vector3, r: float, rot: Vector3 = Vector3.ZERO) -> void:
	var c := piv(parent, pos, "core", rot)
	mi(c, MK.gem(r, r, r * 0.6, 6, 2), M.g)
	mi(c, MK.ring(r * 1.25, r * 0.22, 12, 4), M.t, Vector3.ZERO, Vector3(90, 0, 0))

## olhos com sobrancelha de armadura
func eyes(head: Node3D, x: float, y: float, z: float, s: float, angry: float = 18.0, brow: bool = true) -> void:
	for sd in [-1, 1]:
		mi(head, MK.gem(s * 1.25, s * 0.55, s * 0.6, 6, 2), M.eye, Vector3(x * sd, y, z), Vector3(0, sd * 22, -sd * angry))
		if brow:
			mi(head, MK.slab(s * 3.0, s * 0.9, s * 0.8), M.b, Vector3(x * sd, y + s * 0.85, z - s * 0.1), Vector3(-15, sd * 20, -sd * (angry + 6)))

## fileira de placas/espinhos nas costas (de `a` até `b`)
func plates(parent: Node3D, a: Vector3, b: Vector3, n: int, size: float, mat: Material = null, lean: float = -25.0) -> void:
	if mat == null:
		mat = M.b
	for i in n:
		var t := float(i) / maxf(1.0, n - 1)
		var s := size * (1.0 - absf(t - 0.4) * 0.6)
		var poly := PackedVector2Array([Vector2(0, 0), Vector2(s * 0.45, s * 0.25), Vector2(s * 0.1, s * 1.1), Vector2(-s * 0.45, s * 0.2)])
		mi(parent, MK.blade(poly, s * 0.16), mat if i % 2 == 0 else M.t, a.lerp(b, t), Vector3(lean, 90, 0))

## perna com coxa, joelho, canela e pé com garras
func leg(parent: Node3D, at: Vector3, side: int, l1: float, l2: float, r: float, phase: float, hip_rx: float = 0.0, knee_rx: float = 0.0, armor: bool = true) -> void:
	var hip := Node3D.new()
	hip.position = at
	hip.rotation.x = hip_rx
	parent.add_child(hip)
	mi(hip, limb(l1, r, r * 0.75), M.u)
	if armor:
		mi(hip, MK.gem(r * 1.55, r * 1.2, r * 1.45, 7, 3), M.a, Vector3(side * r * 0.2, -r * 0.2, 0), Vector3(0, 0, side * 15))
		mi(hip, MK.slab(r * 1.8, l1 * 0.55, r * 0.5), M.b, Vector3(side * r * 0.35, -l1 * 0.45, r * 0.55), Vector3(-8, 0, 0))
	var knee := Node3D.new()
	knee.position = Vector3(0, -l1, 0)
	knee.rotation.x = knee_rx
	hip.add_child(knee)
	mi(knee, MK.gem(r * 0.85, r * 0.85, r * 0.85, 6, 2), M.t)
	mi(knee, limb(l2, r * 0.8, r * 0.55), M.a)
	mi(knee, MK.slab(r * 1.3, l2 * 0.6, r * 0.4), M.b, Vector3(0, -l2 * 0.45, r * 0.55))
	var foot := Node3D.new()
	foot.position = Vector3(0, -l2, 0)
	foot.rotation.x = -(hip_rx + knee_rx)
	knee.add_child(foot)
	mi(foot, MK.slab(r * 1.6, r * 0.6, r * 2.2), M.u, Vector3(0, -r * 0.25, r * 0.5), Vector3(90, 0, 0))
	for k in [-1, 0, 1]:
		mi(foot, MK.horn(r * 1.1, r * 0.28, Vector3(0, -0.25, 1), Vector3(0, -r * 0.4, 0), 4, 3), M.bone, Vector3(k * r * 0.5, -r * 0.3, r * 1.4))
	R.legs.append({"hip": hip, "knee": knee, "side": side, "phase": phase})

## braço: "claw" | "fist" | "blade" | "orb"
func arm(parent: Node3D, at: Vector3, side: int, l1: float, l2: float, r: float, kind: String = "claw", spikes: int = 1) -> void:
	var sh := Node3D.new()
	sh.position = at
	sh.rotation.z = side * 0.22
	parent.add_child(sh)
	# ombreira
	mi(sh, MK.gem(r * 2.0, r * 1.5, r * 1.8, 7, 3), M.a, Vector3(side * r * 0.3, r * 0.2, 0), Vector3(0, 0, side * 20))
	mi(sh, MK.ring(r * 1.5, r * 0.18, 10, 4), M.t, Vector3(side * r * 0.2, -r * 0.4, 0), Vector3(0, 0, side * 20))
	for k in spikes:
		mi(sh, MK.horn(r * 2.0, r * 0.45, Vector3(side * 0.6, 1, -0.3 + k * 0.4), Vector3.ZERO, 5, 4), M.t if k % 2 == 0 else M.bone, Vector3(side * r * 0.8, r * 0.8, -r * 0.3 + k * r * 0.6))
	mi(sh, limb(l1, r, r * 0.75), M.u)
	var el := Node3D.new()
	el.position = Vector3(0, -l1, 0)
	el.rotation.x = -0.35
	sh.add_child(el)
	mi(el, MK.gem(r * 0.8, r * 0.8, r * 0.8, 6, 2), M.t)
	# manopla
	mi(el, MK.lathe([Vector2(r * 0.9, -l2), Vector2(r * 1.25, -l2 * 0.7), Vector2(r * 1.05, -l2 * 0.15), Vector2(r * 0.7, 0)], 7), M.a)
	mi(el, MK.ring(r * 1.1, r * 0.15, 10, 4), M.g2, Vector3(0, -l2 * 0.55, 0))
	var hand := piv(el, Vector3(0, -l2, 0))
	match kind:
		"fist":
			mi(hand, MK.gem(r * 1.3, r * 1.2, r * 1.2, 7, 3), M.b, Vector3(0, -r * 0.9, 0))
			for k in [-1, 0, 1]:
				mi(hand, MK.horn(r * 0.7, r * 0.25, Vector3(0, 0, 1), Vector3.ZERO, 4, 2), M.t, Vector3(k * r * 0.5, -r * 0.7, r * 1.0))
		"blade":
			var poly := PackedVector2Array([Vector2(-r * 0.4, 0), Vector2(r * 0.5, 0), Vector2(r * 0.3, -l2 * 1.6), Vector2(0, -l2 * 2.1)])
			mi(hand, MK.blade(poly, r * 0.25), M.g, Vector3(0, r * 0.6, r * 0.2), Vector3(0, 90, 0))
			mi(hand, MK.gem(r * 0.9, r * 0.9, r * 0.9, 6, 2), M.b, Vector3(0, -r * 0.6, 0))
		"orb":
			mi(hand, MK.gem(r * 0.9, r * 0.9, r * 0.9, 6, 2), M.b, Vector3(0, -r * 0.6, 0))
			mi(hand, MK.gem(r * 0.95, r * 0.95, r * 0.95, 8, 4), M.g, Vector3(0, -r * 2.0, r * 0.4))
		_:
			mi(hand, MK.gem(r * 1.0, r * 0.8, r * 1.0, 6, 2), M.b, Vector3(0, -r * 0.6, 0))
			for k in [-1, 0, 1]:
				mi(hand, MK.horn(r * 1.4, r * 0.3, Vector3(k * 0.3, -1, 0.6), Vector3(0, 0, r * 0.6), 4, 4), M.bone, Vector3(k * r * 0.5, -r * 1.0, r * 0.3))
	R.arms.append({"sh": sh, "el": el, "side": side})

## cauda em corrente
func tail_chain(parent: Node3D, at: Vector3, n: int, seg: float, r: float, down: float = 0.25, up_end: float = 0.0, tip: String = "spike") -> Node3D:
	var cur := parent
	var pos := at
	var last: Node3D = null
	for i in n:
		var s := Node3D.new()
		s.position = pos
		s.rotation.x = down if i == 0 else (up_end if up_end != 0.0 else 0.06)
		cur.add_child(s)
		var rr := r * (1.0 - float(i) / (n + 1))
		# segmento ao longo de -Z
		mi(s, MK.lathe([Vector2(rr * 0.7, 0), Vector2(rr, seg * 0.35), Vector2(rr * 0.8, seg)], 6, 1.0, 0.85), M.a if i % 2 == 0 else M.b, Vector3.ZERO, Vector3(-90, 0, 0))
		mi(s, MK.horn(rr * 1.4, rr * 0.4, Vector3(0, 1, -0.4), Vector3.ZERO, 4, 3), M.t, Vector3(0, rr * 0.7, -seg * 0.4))
		R.tail.append(s)
		cur = s
		pos = Vector3(0, 0, -seg)
		last = s
	var tp := piv(last, Vector3(0, 0, -seg))
	match tip:
		"blade":
			var poly := PackedVector2Array([Vector2(0, -r), Vector2(r * 1.6, 0), Vector2(0, r), Vector2(-r * 3.2, 0)])
			mi(tp, MK.blade(poly, r * 0.25), M.g, Vector3.ZERO, Vector3(0, 90, 90))
		"fin":
			var poly2 := PackedVector2Array([Vector2(0, 0), Vector2(r * 2.5, r * 2.2), Vector2(r * 1.2, 0), Vector2(r * 2.5, -r * 2.2)])
			mi(tp, MK.blade(poly2, r * 0.2), M.mem, Vector3.ZERO, Vector3(0, 90, 0))
		"sting":
			R.reg("sting", tp)
			mi(tp, MK.gem(r * 1.3, r * 1.3, r * 1.6, 7, 3), M.b)
			mi(tp, MK.horn(r * 3.0, r * 0.6, Vector3(0, -0.6, 1), Vector3(0, -r, 0), 6, 5), M.g, Vector3(0, 0, r * 0.6))
		"club":
			mi(tp, MK.gem(r * 1.6, r * 1.4, r * 1.8, 7, 3), M.t)
			for k in 4:
				var a := TAU * k / 4.0
				mi(tp, MK.horn(r * 1.4, r * 0.35, Vector3(cos(a), sin(a), -0.3), Vector3.ZERO, 4, 3), M.bone)
		_:
			mi(tp, MK.horn(r * 2.4, r * 0.6, Vector3(0, 0, -1), Vector3(0, r * 0.8, 0), 6, 5), M.t)
	return last

## asa de membrana (dragão/morcego) presa em `at`
func wing_membrane(parent: Node3D, at: Vector3, side: int, span: float, amp: float = 1.0) -> void:
	var w := piv(parent, at, "", Vector3(0, 0, side * 25))
	var tips := []
	for k in 4:
		var a := deg_to_rad(10.0 + k * 28.0)
		tips.append(Vector3(side * cos(a) * span, sin(a) * span * 0.55 - span * 0.25 * k / 3.0, -span * 0.35 * k / 3.0))
	# ossos
	var arm_m := MK.horn(span * 0.55, span * 0.05, Vector3(side, 0.35, 0), Vector3(0, span * 0.08, 0), 5, 4)
	mi(w, arm_m, M.u)
	var jn := Vector3(side * span * 0.5, span * 0.22, 0)
	mi(w, MK.gem(span * 0.06, span * 0.06, span * 0.06, 6, 2), M.t, jn)
	var flat_tips := []
	for tp in tips:
		var v: Vector3 = tp
		mi(w, MK.horn(jn.distance_to(v), span * 0.03, (v - jn).normalized(), Vector3.ZERO, 4, 3), M.u, jn)
		mi(w, MK.horn(span * 0.12, span * 0.025, (v - jn).normalized(), Vector3.ZERO, 4, 2), M.t, v)
		flat_tips.append(Vector3(v.x, v.y, 0))
	# membrana no plano XY (cada dedo vira uma ponta do leque a partir do ombro)
	var mem := mi(w, MK.membrane([Vector3(side * span * 0.15, span * 0.05, 0)] + flat_tips + [Vector3(side * span * 0.1, -span * 0.2, 0)], 0.008), M.mem)
	mem.rotation_degrees = Vector3(0, 0, 0)
	R.wings.append({"n": w, "side": side, "amp": amp})

## asa de cristal (inseto / vento)
func wing_blade(parent: Node3D, at: Vector3, side: int, span: float, tilt: float, amp: float = 1.0) -> void:
	var w := piv(parent, at, "", Vector3(0, 0, side * tilt))
	var poly := PackedVector2Array([Vector2(0, 0), Vector2(span * 0.35, span * 0.12), Vector2(span, span * 0.05), Vector2(span * 0.9, -span * 0.1), Vector2(span * 0.3, -span * 0.12)])
	if side < 0:
		for i in poly.size():
			poly[i].x = -poly[i].x
	mi(w, MK.blade(poly, span * 0.02, 0.2), M.mem, Vector3.ZERO, Vector3(80, 0, 0))
	R.wings.append({"n": w, "side": side, "amp": amp})

## cabeça de fera: devolve o nó da cabeça (com "jaw")
func beast_head(parent: Node3D, at: Vector3, w: float, h: float, snout: float, teeth: bool = true, jaw_mat: Material = null) -> Node3D:
	var hd := piv(parent, at, "head")
	hd.scale = Vector3.ONE * head_k
	# crânio
	mi(hd, MK.gem(w, h, w * 0.95, 8, 4), M.a)
	mi(hd, MK.slab(w * 1.5, h * 0.5, w * 0.9), M.b, Vector3(0, h * 0.62, -w * 0.05), Vector3(-10, 0, 0))
	# focinho superior
	mi(hd, MK.lathe([Vector2(w * 0.78, 0), Vector2(w * 0.68, snout * 0.5), Vector2(w * 0.38, snout), Vector2(w * 0.1, snout * 1.08)], 6, 1.0, 0.55), M.a, Vector3(0, h * 0.05, w * 0.4), Vector3(90, 0, 0))
	mi(hd, MK.slab(w * 0.75, snout * 0.9, h * 0.22), M.b, Vector3(0, h * 0.32, w * 0.4 + snout * 0.5), Vector3(90, 0, 0))
	# mandíbula
	var jaw := piv(hd, Vector3(0, -h * 0.32, -w * 0.15), "jaw")
	mi(jaw, MK.lathe([Vector2(w * 0.62, 0), Vector2(w * 0.55, snout * 0.55), Vector2(w * 0.28, snout * 1.05), Vector2(w * 0.06, snout * 1.1)], 6, 1.0, 0.38), jaw_mat if jaw_mat else M.u, Vector3(0, 0, w * 0.45), Vector3(90, 0, 0))
	if teeth:
		for sd in [-1, 1]:
			for k in 3:
				var z := w * 0.55 + snout * (0.25 + k * 0.28)
				mi(jaw, MK.horn(h * 0.22, h * 0.07, Vector3.UP, Vector3.ZERO, 4, 2), M.bone, Vector3(sd * w * (0.45 - k * 0.1), h * 0.1, z))
				mi(hd, MK.horn(h * 0.2, h * 0.07, Vector3.DOWN, Vector3.ZERO, 4, 2), M.bone, Vector3(sd * w * (0.48 - k * 0.1), -h * 0.15, z + snout * 0.1))
	return hd

# ================= criaturas =================

## base quadrúpede: devolve {hips, chest, head}
func quad(hip_h: float, body_l: float, body_r: float, l1: float, l2: float, leg_r: float, neck_l: float, neck_up: float) -> Dictionary:
	head_k = 1.4
	body_r *= 1.12
	leg_r *= 1.35
	hip_h *= 0.92
	l1 *= 0.92
	l2 *= 0.92
	var hips := piv(R, Vector3(0, hip_h, 0), "hips")
	var body := piv(hips, Vector3.ZERO, "body")
	put_hull(body, [Vector2(body_r * 0.45, -body_l * 0.55), Vector2(body_r * 0.9, -body_l * 0.35), Vector2(body_r, 0), Vector2(body_r * 1.05, body_l * 0.3), Vector2(body_r * 0.7, body_l * 0.55)], M.u)
	# carapaça
	put_hull(body, [Vector2(body_r * 0.5, -body_l * 0.5), Vector2(body_r * 1.0, -body_l * 0.3), Vector2(body_r * 1.12, body_l * 0.05), Vector2(body_r * 1.05, body_l * 0.35), Vector2(body_r * 0.55, body_l * 0.52)], M.a, Vector3(0, body_r * 0.22, 0), 7, 0.78)
	mi(body, MK.ring(body_r * 1.02, body_r * 0.08, 14, 4), M.t, Vector3(0, body_r * 0.05, -body_l * 0.12), Vector3(90, 0, 0), Vector3(1, 1, 0.85))
	var chest := piv(body, Vector3(0, 0, body_l * 0.35), "chest")
	core(chest, Vector3(0, -body_r * 0.15, body_r * 0.75), body_r * 0.32, Vector3(-60, 0, 0))
	var neck := piv(chest, Vector3(0, body_r * 0.35, body_r * 0.3), "neck")
	mi(neck, MK.lathe([Vector2(body_r * 0.55, 0), Vector2(body_r * 0.45, neck_l * 0.6), Vector2(body_r * 0.4, neck_l)], 6), M.u, Vector3.ZERO, Vector3(rad_to_deg(atan2(1.0, neck_up)) * 0.0 + 90 - neck_up * 60, 0, 0))
	for k in 2:
		mi(neck, MK.slab(body_r * 0.8, neck_l * 0.45, body_r * 0.2), M.a, Vector3(0, body_r * 0.35 + k * neck_l * 0.25 * neck_up, body_r * 0.15 + k * neck_l * 0.38), Vector3(-60 + neck_up * 20, 0, 0))
	var hd_at := Vector3(0, neck_l * neck_up, neck_l * (1.0 - neck_up * 0.4))
	leg(chest, Vector3(-body_r * 0.75, -body_r * 0.2, 0), -1, l1, l2, leg_r, 0.0, 0.1, -0.25)
	leg(chest, Vector3(body_r * 0.75, -body_r * 0.2, 0), 1, l1, l2, leg_r, PI, 0.1, -0.25)
	leg(body, Vector3(-body_r * 0.75, -body_r * 0.15, -body_l * 0.32), -1, l1 * 1.05, l2, leg_r * 1.1, PI, -0.3, 0.55)
	leg(body, Vector3(body_r * 0.75, -body_r * 0.15, -body_l * 0.32), 1, l1 * 1.05, l2, leg_r * 1.1, 0.0, -0.3, 0.55)
	return {"hips": hips, "body": body, "chest": chest, "neck": neck, "hd": hd_at}

## base bípede: devolve {hips, chest}
func biped(hip_h: float, l1: float, l2: float, leg_r: float, torso_h: float, chest_w: float, lean: float) -> Dictionary:
	head_k = 1.25
	leg_r *= 1.3
	chest_w *= 1.12
	var hips := piv(R, Vector3(0, hip_h, 0), "hips")
	mi(hips, MK.gem(chest_w * 0.62, chest_w * 0.35, chest_w * 0.45, 8, 3), M.u)
	mi(hips, MK.slab(chest_w * 0.9, chest_w * 0.3, chest_w * 0.12), M.a, Vector3(0, -chest_w * 0.2, chest_w * 0.4), Vector3(-10, 0, 0))
	leg(hips, Vector3(-chest_w * 0.42, -chest_w * 0.1, 0), -1, l1, l2, leg_r, 0.0, -0.35, 0.65)
	leg(hips, Vector3(chest_w * 0.42, -chest_w * 0.1, 0), 1, l1, l2, leg_r, PI, -0.35, 0.65)
	var chest := piv(hips, Vector3(0, chest_w * 0.2, 0), "chest", Vector3(lean, 0, 0))
	# tronco em V
	mi(chest, MK.lathe([Vector2(chest_w * 0.42, 0), Vector2(chest_w * 0.5, torso_h * 0.35), Vector2(chest_w * 0.68, torso_h * 0.75), Vector2(chest_w * 0.5, torso_h), Vector2(chest_w * 0.25, torso_h * 1.08)], 8, 1.0, 0.72, [], PI / 8), M.u)
	# peitoral
	mi(chest, MK.lathe([Vector2(chest_w * 0.35, torso_h * 0.3), Vector2(chest_w * 0.62, torso_h * 0.72), Vector2(chest_w * 0.45, torso_h * 1.0)], 6, 1.0, 0.75, [], PI / 6), M.a, Vector3(0, 0, chest_w * 0.06))
	for k in 3:
		mi(chest, MK.slab(chest_w * (0.55 - k * 0.08), torso_h * 0.13, chest_w * 0.1), M.b if k % 2 == 0 else M.t, Vector3(0, torso_h * (0.12 + k * 0.12), chest_w * 0.3), Vector3(-6, 0, 0))
	core(chest, Vector3(0, torso_h * 0.62, chest_w * 0.5), chest_w * 0.18)
	return {"hips": hips, "chest": chest}

# ---------- c1 Barkling: lobo de casca blindada com galhadas ----------
func _barkling() -> void:
	var q := quad(0.62, 0.95, 0.26, 0.3, 0.3, 0.075, 0.32, 0.75)
	plates(q.body, Vector3(0, 0.3, 0.3), Vector3(0, 0.25, -0.45), 6, 0.2)
	var hd := beast_head(q.neck, q.hd, 0.17, 0.15, 0.26)
	eyes(hd, 0.1, 0.05, 0.13, 0.035)
	for sd in [-1, 1]:
		# galhadas de casca
		var base := Vector3(sd * 0.09, 0.15, -0.05)
		mi(hd, MK.horn(0.42, 0.045, Vector3(sd * 0.5, 1, -0.4), Vector3(sd * 0.1, 0, -0.1), 6, 6), M.b, base)
		mi(hd, MK.horn(0.2, 0.025, Vector3(sd * 0.2, 1, 0.5), Vector3.ZERO, 5, 4), M.t, base + Vector3(sd * 0.08, 0.17, -0.06))
		mi(hd, MK.horn(0.16, 0.022, Vector3(sd * 1.0, 0.6, 0), Vector3.ZERO, 5, 4), M.t, base + Vector3(sd * 0.14, 0.3, -0.13))
		# orelhas-lâmina
		mi(hd, MK.blade(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0.03), Vector2(0.02, 0.17), Vector2(-0.04, 0.02)]), 0.02), M.a, Vector3(sd * 0.14, 0.08, -0.08), Vector3(0, sd * 60, sd * -35))
	tail_chain(q.body, Vector3(0, 0.1, -0.48), 4, 0.13, 0.08, -0.5, 0.15, "blade")

# ---------- c2 Buzzle: vespa-guerreira de cristal ----------
func _buzzle() -> void:
	R.floating = true
	R.flyer = true
	var hips := piv(R, Vector3(0, 0.85, 0), "hips")
	var chest := piv(hips, Vector3.ZERO, "chest")
	mi(chest, MK.gem(0.2, 0.22, 0.2, 8, 4), M.a)
	mi(chest, MK.ring(0.19, 0.03, 12, 4), M.t, Vector3(0, 0.02, 0))
	core(chest, Vector3(0, 0.02, 0.17), 0.06)
	# abdômen com faixas e ferrão
	var ab := piv(chest, Vector3(0, -0.12, -0.12), "", Vector3(-40, 0, 0))
	for k in 4:
		mi(ab, MK.gem(0.17 - k * 0.025, 0.08, 0.17 - k * 0.025, 8, 3), M.a if k % 2 == 0 else M.b, Vector3(0, -0.06 - k * 0.11, 0))
	mi(ab, MK.horn(0.25, 0.05, Vector3.DOWN, Vector3(0, 0, 0.05), 6, 5), M.t, Vector3(0, -0.48, 0))
	# cabeça com olhos compostos e mandíbulas
	var hd := piv(chest, Vector3(0, 0.2, 0.12), "head")
	mi(hd, MK.gem(0.13, 0.12, 0.13, 8, 3), M.a)
	for sd in [-1, 1]:
		mi(hd, MK.gem(0.07, 0.09, 0.06, 8, 3), M.b, Vector3(sd * 0.09, 0.03, 0.07), Vector3(0, sd * 30, 0))
		mi(hd, MK.gem(0.025, 0.035, 0.02, 6, 2), M.eye, Vector3(sd * 0.1, 0.04, 0.12), Vector3(0, sd * 30, 0))
		mi(hd, MK.horn(0.3, 0.012, Vector3(sd * 0.4, 1, 0.5), Vector3(sd * 0.05, -0.05, 0.1), 4, 6), M.u, Vector3(sd * 0.04, 0.1, 0.08))
	var jaw := piv(hd, Vector3(0, -0.06, 0.08), "jaw")
	for sd in [-1, 1]:
		mi(jaw, MK.horn(0.12, 0.025, Vector3(-sd * 0.6, -0.3, 1), Vector3(-sd * 0.03, 0, 0), 4, 4), M.t, Vector3(sd * 0.05, 0, 0))
	# braços-lâmina e perninhas
	arm(chest, Vector3(-0.17, 0.08, 0.05), -1, 0.16, 0.16, 0.045, "blade", 0)
	arm(chest, Vector3(0.17, 0.08, 0.05), 1, 0.16, 0.16, 0.045, "blade", 0)
	for sd in [-1, 1]:
		for k in 2:
			var lg := piv(chest, Vector3(sd * 0.1, -0.14, 0.05 - k * 0.1), "", Vector3(20, 0, sd * 25))
			mi(lg, limb(0.22, 0.025, 0.015, 5), M.u)
	# 4 asas de cristal
	for sd in [-1, 1]:
		wing_blade(chest, Vector3(sd * 0.08, 0.15, -0.08), sd, 0.62, 18, 1.0)
		wing_blade(chest, Vector3(sd * 0.08, 0.1, -0.12), sd, 0.45, -10, 0.8)

# ---------- c3 Sporo: tartaruga-sapo com carapaça de cogumelos ----------
func _sporo() -> void:
	var q := quad(0.38, 0.75, 0.3, 0.18, 0.18, 0.08, 0.12, 0.35)
	R.gait = 6.0
	# carapaça em domo com cogumelos de cristal
	var sh := piv(q.body, Vector3(0, 0.18, -0.02))
	mi(sh, MK.lathe([Vector2(0.48, 0), Vector2(0.46, 0.12), Vector2(0.36, 0.26), Vector2(0.18, 0.36), Vector2(0.0, 0.38)], 9, 1.0, 1.15, [], 0.2), M.a)
	mi(sh, MK.ring(0.47, 0.035, 18, 4), M.t, Vector3(0, 0.01, 0), Vector3.ZERO, Vector3(1, 1, 1.15))
	for i in 7:
		var a := TAU * i / 7.0
		var p := Vector3(cos(a) * 0.3, 0.27, sin(a) * 0.34)
		var cap := piv(sh, p, "", Vector3(sin(a) * 25, 0, -cos(a) * 25))
		mi(cap, MK.lathe([Vector2(0.03, 0), Vector2(0.03, 0.06)], 5), M.u)
		mi(cap, MK.gem(0.08, 0.045, 0.08, 7, 2), M.g2 if i % 2 == 0 else M.b, Vector3(0, 0.08, 0))
	mi(sh, MK.gem(0.12, 0.08, 0.12, 7, 3), M.g, Vector3(0, 0.38, 0))
	var hd := beast_head(q.neck, q.hd, 0.22, 0.12, 0.1, false)
	eyes(hd, 0.15, 0.08, 0.08, 0.04, 8.0)
	for sd in [-1, 1]:
		mi(hd, MK.gem(0.06, 0.05, 0.06, 6, 2), M.b, Vector3(sd * 0.16, 0.12, 0.02))

# ---------- c4 Bramblor: golem de espinhos ----------
func _bramblor() -> void:
	var b := biped(0.55, 0.28, 0.28, 0.09, 0.6, 0.56, 8)
	var chest: Node3D = b.chest
	arm(chest, Vector3(-0.42, 0.5, 0), -1, 0.3, 0.3, 0.095, "fist", 3)
	arm(chest, Vector3(0.42, 0.5, 0), 1, 0.3, 0.3, 0.095, "fist", 3)
	# espinhos nas costas
	for i in 9:
		var a := -0.9 + i * 0.22
		mi(chest, MK.horn(0.22 + (i % 3) * 0.06, 0.04, Vector3(sin(a) * 0.8, 0.6, -1), Vector3(0, 0.05, 0), 5, 4), M.bone if i % 2 == 0 else M.t, Vector3(sin(a) * 0.25, 0.3 + (i % 3) * 0.12, -0.2))
	var hd := piv(chest, Vector3(0, 0.66, 0.06), "head")
	mi(hd, MK.gem(0.15, 0.14, 0.15, 7, 3), M.a)
	mi(hd, MK.slab(0.28, 0.07, 0.08), M.b, Vector3(0, 0.04, 0.12), Vector3(-5, 0, 0))
	var jaw := piv(hd, Vector3(0, -0.06, 0.02), "jaw")
	mi(jaw, MK.slab(0.2, 0.08, 0.16), M.u, Vector3(0, -0.04, 0.06))
	for sd in [-1, 1]:
		mi(hd, MK.gem(0.035, 0.018, 0.02, 6, 2), M.eye, Vector3(sd * 0.065, 0.0, 0.14), Vector3(0, 0, -sd * 12))
	mi(hd, MK.horn(0.3, 0.05, Vector3(0, 1, 0.5), Vector3(0, 0, -0.05), 6, 5), M.t, Vector3(0, 0.1, 0.05))

# ---------- c5 Ashskull: dino de crânio blindado ----------
func _ashskull() -> void:
	var b := biped(0.62, 0.3, 0.3, 0.085, 0.5, 0.48, 42)
	var chest: Node3D = b.chest
	arm(chest, Vector3(-0.36, 0.38, 0.02), -1, 0.2, 0.2, 0.06, "claw", 1)
	arm(chest, Vector3(0.36, 0.38, 0.02), 1, 0.2, 0.2, 0.06, "claw", 1)
	plates(chest, Vector3(0, 0.55, -0.15), Vector3(0, 0.05, -0.25), 5, 0.2)
	var neck := piv(chest, Vector3(0, 0.52, 0.08), "neck", Vector3(-30, 0, 0))
	mi(neck, MK.lathe([Vector2(0.12, 0), Vector2(0.1, 0.18)], 6), M.u)
	var hd := beast_head(neck, Vector3(0, 0.2, 0.06), 0.18, 0.16, 0.32, true, M.u)
	hd.rotation_degrees.x = 25
	# máscara de osso
	mi(hd, MK.gem(0.2, 0.15, 0.17, 7, 3), M.bone, Vector3(0, 0.05, 0.08))
	eyes(hd, 0.1, 0.06, 0.2, 0.03, 22.0)
	for sd in [-1, 1]:
		mi(hd, MK.horn(0.38, 0.055, Vector3(sd * 0.6, 0.5, 0.6), Vector3(0, 0.12, 0.05), 6, 6), M.t, Vector3(sd * 0.13, 0.12, 0.02))
	mi(hd, MK.horn(0.16, 0.04, Vector3(0, 1, 0.3), Vector3.ZERO, 5, 4), M.bone, Vector3(0, 0.12, 0.38))
	tail_chain(b.hips, Vector3(0, 0.0, -0.18), 6, 0.15, 0.1, 0.35, -0.05, "club")

# ---------- c6 Duskhood: raptor-ninja de capuz ----------
func _duskhood() -> void:
	var b := biped(0.62, 0.3, 0.32, 0.065, 0.48, 0.42, 22)
	var chest: Node3D = b.chest
	arm(chest, Vector3(-0.31, 0.4, 0), -1, 0.22, 0.22, 0.05, "blade", 1)
	arm(chest, Vector3(0.31, 0.4, 0), 1, 0.22, 0.22, 0.05, "blade", 1)
	# cachecol/capa de lâminas
	for sd in [-1, 1]:
		mi(chest, MK.blade(PackedVector2Array([Vector2(0, 0), Vector2(0.1, -0.05), Vector2(0.05, -0.5), Vector2(-0.03, -0.42)]), 0.02), M.mem, Vector3(sd * 0.12, 0.45, -0.2), Vector3(15, sd * 20, 0))
	var neck := piv(chest, Vector3(0, 0.5, 0.05), "neck", Vector3(-15, 0, 0))
	var hd := beast_head(neck, Vector3(0, 0.12, 0.04), 0.13, 0.12, 0.24, true)
	hd.rotation_degrees.x = 12
	eyes(hd, 0.075, 0.04, 0.14, 0.03, 26.0)
	# capuz com crista em lâmina
	mi(hd, MK.lathe([Vector2(0.17, -0.05), Vector2(0.2, 0.08), Vector2(0.14, 0.2), Vector2(0.0, 0.25)], 7, 1.0, 1.25, [], 0.2), M.b, Vector3(0, 0.02, -0.06), Vector3(-25, 0, 0))
	mi(hd, MK.blade(PackedVector2Array([Vector2(0, 0), Vector2(0.06, 0.02), Vector2(-0.45, 0.22), Vector2(-0.1, 0.05)]), 0.02), M.g, Vector3(0, 0.16, -0.05), Vector3(0, 90, 0))
	tail_chain(b.hips, Vector3(0, 0, -0.15), 6, 0.14, 0.06, 0.2, 0.02, "blade")

# ---------- c7 Gnawbone: hiena de ossos com mandíbula enorme ----------
func _gnawbone() -> void:
	var q := quad(0.6, 0.85, 0.27, 0.32, 0.3, 0.075, 0.25, 0.55)
	(q.body as Node3D).rotation_degrees.x = -10
	plates(q.body, Vector3(0, 0.3, 0.32), Vector3(0, 0.22, -0.4), 7, 0.17, M.bone, -35)
	# costelas de osso
	for k in 3:
		for sd in [-1, 1]:
			mi(q.body, MK.horn(0.2, 0.025, Vector3(sd, -0.4, 0), Vector3(0, -0.06, 0), 4, 4), M.bone, Vector3(sd * 0.22, 0.12, 0.15 - k * 0.15))
	var hd := beast_head(q.neck, q.hd, 0.2, 0.17, 0.24, true, M.bone)
	mi(hd, MK.gem(0.17, 0.12, 0.16, 7, 3), M.bone, Vector3(0, 0.08, 0.02))
	eyes(hd, 0.12, 0.06, 0.14, 0.035, 24.0)
	for sd in [-1, 1]:
		mi(hd, MK.horn(0.24, 0.05, Vector3(sd * 0.7, 0.6, -0.6), Vector3(0, 0.05, 0), 5, 5), M.bone, Vector3(sd * 0.13, 0.1, -0.06))
	tail_chain(q.body, Vector3(0, 0.12, -0.45), 3, 0.11, 0.07, -0.3, 0.1, "spike")

# ---------- c8 Hexie: serpente-feiticeira flutuante ----------
func _hexie() -> void:
	R.floating = true
	var hips := piv(R, Vector3(0, 0.75, 0), "hips")
	# cauda em espiral descendo
	var cur: Node3D = hips
	for i in 7:
		var s := piv(cur, Vector3(0, -0.09, -0.02) if i > 0 else Vector3.ZERO, "", Vector3(-14, 34, 0))
		var rr := 0.13 * (1.0 - i * 0.11)
		mi(s, MK.gem(rr, 0.08, rr, 7, 3), M.a if i % 2 == 0 else M.b)
		mi(s, MK.ring(rr * 0.95, 0.018, 10, 4), M.t)
		R.tail.append(s)
		cur = s
	mi(cur, MK.horn(0.2, 0.05, Vector3.DOWN, Vector3(0, 0, 0.08), 5, 4), M.g, Vector3(0, -0.05, 0))
	var chest := piv(hips, Vector3(0, 0.02, 0), "chest")
	mi(chest, MK.lathe([Vector2(0.12, 0), Vector2(0.16, 0.18), Vector2(0.18, 0.32), Vector2(0.1, 0.42)], 8, 1.0, 0.75), M.a)
	core(chest, Vector3(0, 0.25, 0.12), 0.055)
	arm(chest, Vector3(-0.19, 0.32, 0), -1, 0.16, 0.16, 0.045, "orb", 1)
	arm(chest, Vector3(0.19, 0.32, 0), 1, 0.16, 0.16, 0.045, "orb", 1)
	var neck := piv(chest, Vector3(0, 0.42, 0), "neck")
	var hd := beast_head(neck, Vector3(0, 0.08, 0.03), 0.12, 0.1, 0.18, true)
	eyes(hd, 0.07, 0.04, 0.11, 0.028, 20.0)
	# capuz de cobra com runas
	for k in 7:
		var a := -1.2 + k * 0.4
		var poly := PackedVector2Array([Vector2(0, 0), Vector2(0.06, 0.04), Vector2(0.02, 0.34), Vector2(-0.05, 0.05)])
		mi(neck, MK.blade(poly, 0.015), M.mem if k % 2 == 0 else M.b, Vector3(0, 0.02, -0.06), Vector3(-15, 0, rad_to_deg(a)))
	mi(hd, MK.horn(0.22, 0.03, Vector3(0, 0.7, -1), Vector3.ZERO, 5, 4), M.t, Vector3(0, 0.08, -0.04))
	# anéis de feitiço orbitando
	var orb := piv(hips, Vector3(0, 0.1, 0), "")
	mi(orb, MK.ring(0.38, 0.012, 24, 3), M.g2, Vector3.ZERO, Vector3(12, 0, 8))

# ---------- c9 Flitwing: morcego-dragão ----------
func _flitwing() -> void:
	R.floating = true
	R.flyer = true
	var hips := piv(R, Vector3(0, 0.8, 0), "hips")
	var chest := piv(hips, Vector3.ZERO, "chest")
	mi(chest, MK.gem(0.17, 0.22, 0.15, 8, 4), M.a)
	mi(chest, MK.slab(0.22, 0.2, 0.05), M.b, Vector3(0, 0.0, 0.12), Vector3(-5, 0, 0))
	core(chest, Vector3(0, 0.02, 0.15), 0.05)
	for sd in [-1, 1]:
		var lg := piv(chest, Vector3(sd * 0.08, -0.18, 0), "", Vector3(20, 0, sd * 8))
		mi(lg, limb(0.2, 0.035, 0.025, 5), M.u)
		for k in [-1, 1]:
			mi(lg, MK.horn(0.08, 0.015, Vector3(k * 0.4, -0.3, 1), Vector3.ZERO, 4, 2), M.bone, Vector3(k * 0.02, -0.21, 0))
		wing_membrane(chest, Vector3(sd * 0.12, 0.12, -0.02), sd, 0.85, 1.0)
	var hd := beast_head(chest, Vector3(0, 0.27, 0.05), 0.14, 0.12, 0.12, true)
	eyes(hd, 0.08, 0.04, 0.11, 0.032, 22.0)
	for sd in [-1, 1]:
		mi(hd, MK.blade(PackedVector2Array([Vector2(0, 0), Vector2(0.08, 0.03), Vector2(0.03, 0.3), Vector2(-0.05, 0.05)]), 0.02), M.a, Vector3(sd * 0.09, 0.08, -0.02), Vector3(0, sd * 50, sd * -25))
		mi(hd, MK.horn(0.1, 0.02, Vector3.DOWN, Vector3.ZERO, 4, 3), M.bone, Vector3(sd * 0.04, -0.12, 0.16))
	tail_chain(chest, Vector3(0, -0.15, -0.08), 3, 0.1, 0.04, 0.6, 0.1, "blade")

# ---------- c10 Stingeye: escorpião de olho único ----------
func _stingeye() -> void:
	var hips := piv(R, Vector3(0, 0.3, 0), "hips")
	var chest := piv(hips, Vector3(0, 0, 0.12), "chest")
	put_hull(chest, [Vector2(0.12, -0.25), Vector2(0.26, -0.1), Vector2(0.28, 0.12), Vector2(0.16, 0.3)], M.u, Vector3.ZERO, 8, 0.55)
	put_hull(chest, [Vector2(0.14, -0.24), Vector2(0.28, -0.08), Vector2(0.3, 0.12), Vector2(0.16, 0.28)], M.a, Vector3(0, 0.06, 0), 7, 0.45)
	var hd := piv(chest, Vector3(0, 0.1, 0.24), "head")
	mi(hd, MK.gem(0.055, 0.055, 0.035, 10, 4), M.eye, Vector3(0, 0.03, 0.05))
	mi(hd, MK.ring(0.07, 0.018, 14, 4), M.t, Vector3(0, 0.03, 0.04), Vector3(90, 0, 0))
	mi(hd, MK.slab(0.26, 0.06, 0.08), M.b, Vector3(0, 0.12, 0.02), Vector3(-15, 0, 0))
	var jaw := piv(hd, Vector3(0, -0.05, 0.05), "jaw")
	for sd in [-1, 1]:
		mi(jaw, MK.horn(0.09, 0.02, Vector3(-sd * 0.4, 0, 1), Vector3.ZERO, 4, 3), M.bone, Vector3(sd * 0.05, 0, 0))
	# pinças
	for sd in [-1, 1]:
		var sh := Node3D.new()
		sh.position = Vector3(sd * 0.22, 0.0, 0.2)
		sh.rotation = Vector3(0, -sd * 0.5, 0)
		chest.add_child(sh)
		mi(sh, MK.lathe([Vector2(0.04, 0), Vector2(0.05, 0.22)], 6), M.u, Vector3.ZERO, Vector3(90, 0, 0))
		var cl := piv(sh, Vector3(0, 0, 0.24), "", Vector3(0, sd * 50, 0))
		mi(cl, MK.gem(0.08, 0.06, 0.12, 7, 3), M.a, Vector3(0, 0, 0.08))
		mi(cl, MK.horn(0.2, 0.05, Vector3(sd * 0.25, 0, 1), Vector3(-sd * 0.05, 0, 0), 5, 4), M.b, Vector3(sd * 0.03, 0, 0.15))
		var mv := piv(cl, Vector3(-sd * 0.04, 0, 0.13))
		mi(mv, MK.horn(0.17, 0.04, Vector3(-sd * 0.25, 0, 1), Vector3(sd * 0.04, 0, 0), 5, 4), M.t)
		R.pincers.append({"n": mv, "side": sd})
	for sd in [-1, 1]:
		for k in 3:
			var at := Vector3(sd * 0.22, -0.02, 0.06 - k * 0.14)
			var hip := Node3D.new()
			hip.position = at
			hip.rotation = Vector3(0, 0, sd * 1.1)
			chest.add_child(hip)
			mi(hip, limb(0.2, 0.03, 0.025, 5), M.a)
			var knee := Node3D.new()
			knee.position = Vector3(0, -0.2, 0)
			knee.rotation.z = -sd * 1.6
			hip.add_child(knee)
			mi(knee, MK.horn(0.24, 0.025, Vector3.DOWN, Vector3.ZERO, 4, 3), M.u)
			R.legs.append({"hip": hip, "knee": knee, "side": sd, "phase": k * 2.0 + (0.0 if sd > 0 else PI)})
	# cauda curvada com ferrão
	tail_chain(chest, Vector3(0, 0.08, -0.26), 6, 0.11, 0.075, 0.85, 0.42, "sting")
	R.gait = 12.0

# ---------- c11 Dunehorn: rinoceronte-carneiro blindado ----------
func _dunehorn() -> void:
	var q := quad(0.6, 1.0, 0.32, 0.28, 0.3, 0.095, 0.18, 0.45)
	plates(q.body, Vector3(0, 0.36, 0.25), Vector3(0, 0.3, -0.4), 5, 0.16, M.t, -40)
	for sd in [-1, 1]:
		mi(q.body, MK.slab(0.55, 0.22, 0.05), M.b, Vector3(sd * 0.32, 0.05, 0.0), Vector3(0, 90, sd * 8))
	var hd := beast_head(q.neck, q.hd, 0.22, 0.18, 0.22, false)
	eyes(hd, 0.14, 0.06, 0.14, 0.035, 14.0)
	mi(hd, MK.horn(0.42, 0.08, Vector3(0, 1, 0.55), Vector3(0, 0, -0.08), 7, 6), M.t, Vector3(0, 0.12, 0.3))
	mi(hd, MK.horn(0.18, 0.05, Vector3(0, 1, 0.2), Vector3.ZERO, 6, 4), M.bone, Vector3(0, 0.16, 0.12))
	for sd in [-1, 1]:
		mi(hd, MK.horn(0.36, 0.06, Vector3(sd * 0.8, 0.3, -0.6), Vector3(sd * 0.0, -0.15, 0.18), 6, 7), M.b, Vector3(sd * 0.16, 0.1, -0.06))
	tail_chain(q.body, Vector3(0, 0.12, -0.5), 2, 0.1, 0.07, -0.6, 0.1, "club")

# ---------- c12 Chilimp: dragão de fogo alado ----------
func _chilimp() -> void:
	var q := quad(0.62, 0.95, 0.27, 0.3, 0.3, 0.08, 0.38, 0.85)
	plates(q.body, Vector3(0, 0.32, 0.3), Vector3(0, 0.25, -0.45), 6, 0.2)
	for sd in [-1, 1]:
		wing_membrane(q.body, Vector3(sd * 0.18, 0.28, 0.12), sd, 0.85, 0.6)
	var hd := beast_head(q.neck, q.hd, 0.17, 0.15, 0.3)
	eyes(hd, 0.1, 0.05, 0.14, 0.033, 22.0)
	for sd in [-1, 1]:
		mi(hd, MK.horn(0.34, 0.05, Vector3(sd * 0.35, 0.55, -1), Vector3(0, 0.12, 0), 6, 6), M.t, Vector3(sd * 0.08, 0.12, -0.08))
		mi(hd, MK.horn(0.14, 0.03, Vector3(sd * 1, 0.2, -0.5), Vector3.ZERO, 5, 4), M.b, Vector3(sd * 0.15, 0.0, -0.02))
	mi(hd, MK.blade(PackedVector2Array([Vector2(0.2, 0), Vector2(0.15, 0.08), Vector2(-0.2, 0.06), Vector2(-0.3, -0.02)]), 0.02), M.g, Vector3(0, 0.17, 0.0), Vector3(0, 90, 0))
	tail_chain(q.body, Vector3(0, 0.1, -0.48), 6, 0.13, 0.085, -0.25, 0.08, "blade")

# ---------- c13 Dewby: cavaleiro aquático de barbatanas ----------
func _dewby() -> void:
	var b := biped(0.62, 0.3, 0.3, 0.07, 0.5, 0.44, 6)
	var chest: Node3D = b.chest
	arm(chest, Vector3(-0.33, 0.42, 0), -1, 0.22, 0.22, 0.055, "claw", 0)
	arm(chest, Vector3(0.33, 0.42, 0), 1, 0.22, 0.22, 0.055, "claw", 0)
	# barbatanas dos antebraços e costas
	for d in R.arms:
		var poly := PackedVector2Array([Vector2(0, 0), Vector2(0.1, 0.02), Vector2(0.03, -0.3), Vector2(-0.02, -0.2)])
		mi(d.el, MK.blade(poly, 0.015), M.mem, Vector3(d.side * 0.05, -0.05, -0.04), Vector3(0, 90 + d.side * 20, 0))
	for k in 3:
		mi(chest, MK.blade(PackedVector2Array([Vector2(0, 0), Vector2(0.08, 0), Vector2(-0.05, 0.25), Vector2(-0.08, 0.05)]), 0.015), M.mem, Vector3(0, 0.25 + k * 0.13, -0.18), Vector3(0, 90, 20))
	var neck := piv(chest, Vector3(0, 0.52, 0.04), "neck")
	var hd := beast_head(neck, Vector3(0, 0.12, 0.02), 0.14, 0.13, 0.18, true)
	eyes(hd, 0.085, 0.04, 0.12, 0.032, 16.0)
	mi(hd, MK.blade(PackedVector2Array([Vector2(0.12, 0), Vector2(0.05, 0.08), Vector2(-0.32, 0.22), Vector2(-0.15, 0.0)]), 0.02), M.mem, Vector3(0, 0.12, 0.0), Vector3(0, 90, 0))
	for sd in [-1, 1]:
		mi(hd, MK.blade(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0.02), Vector2(-0.1, 0.18), Vector2(-0.05, 0.0)]), 0.015), M.b, Vector3(sd * 0.13, 0.0, -0.04), Vector3(0, sd * 70, sd * -30))
	tail_chain(b.hips, Vector3(0, 0, -0.15), 4, 0.13, 0.07, 0.4, 0.05, "fin")

# ---------- c14 Snapclaw: caranguejo-tanque ----------
func _snapclaw() -> void:
	var hips := piv(R, Vector3(0, 0.36, 0), "hips")
	var chest := piv(hips, Vector3.ZERO, "chest")
	mi(chest, MK.gem(0.42, 0.18, 0.34, 9, 3), M.u)
	mi(chest, MK.lathe([Vector2(0.44, 0), Vector2(0.4, 0.1), Vector2(0.25, 0.18), Vector2(0.0, 0.2)], 9, 1.0, 0.8, [], 0.2), M.a, Vector3(0, 0.04, 0))
	mi(chest, MK.ring(0.43, 0.03, 18, 4), M.t, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
	for k in 5:
		var a := -0.8 + k * 0.4
		mi(chest, MK.horn(0.14, 0.04, Vector3(sin(a), 0.8, -0.4), Vector3.ZERO, 5, 3), M.b, Vector3(sin(a) * 0.3, 0.17, -0.12 + cos(a) * 0.05))
	core(chest, Vector3(0, 0.08, 0.32), 0.06)
	var hd := piv(chest, Vector3(0, 0.15, 0.26), "head")
	for sd in [-1, 1]:
		var st := piv(hd, Vector3(sd * 0.08, 0, 0), "", Vector3(-10, 0, sd * 12))
		mi(st, MK.lathe([Vector2(0.018, 0), Vector2(0.015, 0.14)], 5), M.u)
		mi(st, MK.gem(0.028, 0.032, 0.028, 7, 3), M.eye, Vector3(0, 0.16, 0))
	var jaw := piv(hd, Vector3(0, -0.08, 0.04), "jaw")
	mi(jaw, MK.slab(0.14, 0.05, 0.05), M.t)
	# garras gigantes
	for sd in [-1, 1]:
		var sh := Node3D.new()
		sh.position = Vector3(sd * 0.38, 0.05, 0.18)
		sh.rotation = Vector3(-0.2, -sd * 0.6, 0)
		chest.add_child(sh)
		mi(sh, MK.lathe([Vector2(0.05, 0), Vector2(0.06, 0.2)], 6), M.u, Vector3.ZERO, Vector3(90, 0, 0))
		var cl := piv(sh, Vector3(0, 0.02, 0.24), "", Vector3(0, sd * 35, 0))
		mi(cl, MK.gem(0.13, 0.1, 0.17, 8, 3), M.a, Vector3(0, 0, 0.1))
		mi(cl, MK.ring(0.11, 0.02, 12, 4), M.t, Vector3(0, 0, 0.02), Vector3(90, 0, 0))
		mi(cl, MK.horn(0.24, 0.07, Vector3(sd * 0.2, 0.15, 1), Vector3(-sd * 0.05, 0, 0), 6, 4), M.b, Vector3(0, 0.03, 0.22))
		var mv := piv(cl, Vector3(0, -0.05, 0.2))
		mi(mv, MK.horn(0.2, 0.055, Vector3(-sd * 0.1, -0.2, 1), Vector3(0, 0.04, 0), 6, 4), M.t)
		R.pincers.append({"n": mv, "side": sd})
		R.arms.append({"sh": sh, "el": null, "side": sd})
	for sd in [-1, 1]:
		for k in 3:
			var hip := Node3D.new()
			hip.position = Vector3(sd * 0.36, -0.02, 0.05 - k * 0.13)
			hip.rotation = Vector3(0, sd * (0.4 - k * 0.3), sd * 1.0)
			chest.add_child(hip)
			mi(hip, limb(0.22, 0.035, 0.03, 5), M.a)
			var knee := Node3D.new()
			knee.position = Vector3(0, -0.22, 0)
			knee.rotation.z = -sd * 1.5
			hip.add_child(knee)
			mi(knee, MK.horn(0.26, 0.03, Vector3.DOWN, Vector3.ZERO, 4, 3), M.b)
			R.legs.append({"hip": hip, "knee": knee, "side": sd, "phase": k * 2.0 + (0.0 if sd > 0 else PI)})
	R.gait = 12.0

# ---------- c15 Voltfin: tubarão-arraia elétrico ----------
func _voltfin() -> void:
	R.floating = true
	var hips := piv(R, Vector3(0, 0.8, 0), "hips")
	var chest := piv(hips, Vector3.ZERO, "chest")
	put_hull(chest, [Vector2(0.03, -0.6), Vector2(0.1, -0.4), Vector2(0.2, -0.1), Vector2(0.22, 0.12), Vector2(0.16, 0.32), Vector2(0.04, 0.45)], M.a, Vector3.ZERO, 8, 0.75)
	put_hull(chest, [Vector2(0.04, -0.4), Vector2(0.15, -0.1), Vector2(0.17, 0.15), Vector2(0.1, 0.34)], M.u, Vector3(0, -0.06, 0), 7, 0.6)
	# listras elétricas
	for k in 4:
		mi(chest, MK.ring(0.2 - k * 0.03, 0.012, 14, 3), M.g, Vector3(0, 0.0, 0.1 - k * 0.15), Vector3(90, 0, 0), Vector3(1, 1, 0.75))
	core(chest, Vector3(0, -0.12, 0.15), 0.05, Vector3(70, 0, 0))
	var hd := piv(chest, Vector3(0, 0.02, 0.3), "head")
	eyes(hd, 0.12, 0.03, 0.06, 0.032, 18.0, true)
	var jaw := piv(hd, Vector3(0, -0.07, 0.02), "jaw")
	mi(jaw, MK.lathe([Vector2(0.12, 0), Vector2(0.06, 0.12)], 6, 1.0, 0.35), M.u, Vector3(0, 0, 0), Vector3(90, 0, 0))
	for k in 4:
		mi(jaw, MK.horn(0.05, 0.015, Vector3.UP, Vector3.ZERO, 4, 2), M.bone, Vector3(-0.06 + k * 0.04, 0.02, 0.06))
	# barbatanas-asas peitorais
	for sd in [-1, 1]:
		var w := piv(chest, Vector3(sd * 0.15, -0.02, 0.05), "", Vector3(0, 0, sd * 5))
		var poly := PackedVector2Array([Vector2(0, 0.15), Vector2(0.7, -0.05), Vector2(0.62, -0.15), Vector2(0, -0.2)])
		if sd < 0:
			for i in poly.size():
				poly[i].x = -poly[i].x
		mi(w, MK.blade(poly, 0.03, 0.4), M.b, Vector3.ZERO, Vector3(90, 0, 0))
		mi(w, MK.horn(0.6, 0.012, Vector3(sd, 0, -0.2), Vector3.ZERO, 3, 3), M.g)
		R.wings.append({"n": w, "side": sd, "amp": 0.7})
	mi(chest, MK.blade(PackedVector2Array([Vector2(0.1, 0), Vector2(-0.02, 0.2), Vector2(-0.16, 0.18), Vector2(-0.15, 0)]), 0.025), M.b, Vector3(0, 0.12, -0.05), Vector3(0, 90, 0))
	tail_chain(chest, Vector3(0, 0, -0.55), 2, 0.1, 0.05, 0.0, 0.0, "fin")

# ---------- c16 Inkmaw: kraken lendário ----------
func _inkmaw() -> void:
	R.floating = true
	var hips := piv(R, Vector3(0, 0.62, 0), "hips")
	var chest := piv(hips, Vector3.ZERO, "chest")
	# cabeça-manto blindada
	mi(chest, MK.lathe([Vector2(0.2, -0.1), Vector2(0.32, 0.05), Vector2(0.34, 0.3), Vector2(0.26, 0.55), Vector2(0.1, 0.72), Vector2(0.0, 0.76)], 9, 1.0, 1.0, [], 0.2), M.a)
	for k in 4:
		mi(chest, MK.ring(0.33 - k * 0.04, 0.02, 18, 4), M.t if k % 2 == 0 else M.b, Vector3(0, 0.12 + k * 0.14, 0))
	for k in 6:
		var a := TAU * k / 6.0
		mi(chest, MK.horn(0.3, 0.05, Vector3(cos(a) * 0.4, 1, sin(a) * 0.4), Vector3(0, 0, 0), 5, 5), M.t if k % 2 == 0 else M.bone, Vector3(cos(a) * 0.17, 0.58, sin(a) * 0.17))
	core(chest, Vector3(0, 0.42, 0.25), 0.07, Vector3(20, 0, 0))
	var hd := piv(chest, Vector3(0, 0.0, 0.2), "head")
	eyes(hd, 0.18, 0.2, 0.1, 0.045, 20.0)
	for sd in [-1, 1]:
		mi(hd, MK.gem(0.03, 0.03, 0.02, 6, 2), M.eye, Vector3(sd * 0.25, 0.3, 0.0))
	# boca enorme
	var jaw := piv(hd, Vector3(0, -0.02, 0.0), "jaw")
	mi(jaw, MK.lathe([Vector2(0.24, 0), Vector2(0.2, 0.1), Vector2(0.08, 0.16)], 8, 1.0, 0.5), M.u, Vector3(0, 0, 0.02), Vector3(90, 0, 0))
	for k in 6:
		var a := -1.1 + k * 0.44
		mi(jaw, MK.horn(0.09, 0.025, Vector3.UP, Vector3.ZERO, 4, 2), M.bone, Vector3(sin(a) * 0.17, 0.03, cos(a) * 0.12))
		mi(hd, MK.horn(0.09, 0.025, Vector3.DOWN, Vector3.ZERO, 4, 2), M.bone, Vector3(sin(a) * 0.18, 0.04, cos(a) * 0.12 + 0.02))
	# tentáculos
	for k in 8:
		var a := TAU * k / 8.0 + 0.2
		var ch := []
		var cur := piv(chest, Vector3(cos(a) * 0.2, -0.08, sin(a) * 0.2), "", Vector3(sin(a) * 30, 0, -cos(a) * 30))
		for i in 6:
			var s := piv(cur, Vector3(0, -0.11 if i > 0 else 0.0, 0))
			var rr := 0.06 * (1.0 - i * 0.13)
			mi(s, MK.lathe([Vector2(rr, -0.12), Vector2(rr * 1.05, -0.04), Vector2(rr * 0.9, 0)], 6), M.a if i % 2 == 0 else M.b)
			mi(s, MK.gem(rr * 0.4, rr * 0.4, rr * 0.4, 5, 2), M.g, Vector3(0, -0.06, rr * 0.9))
			ch.append(s)
			cur = s
		mi(cur, MK.horn(0.12, 0.03, Vector3.DOWN, Vector3(0, 0, 0.04), 5, 3), M.t, Vector3(0, -0.12, 0))
		R.tents.append(ch)
