extends PMatch
## Modo Caos (casual): PMatch com N lados num campo de 12 portais.
## Todos arremessam ao mesmo tempo em rodadas de 20 s; quem tiver mais portais após 5 rodadas vence.
## (sem class_name: use preload("res://core/party_match.gd"))

const N := 4
const SIDES := ["p", "b", "c", "d"]
const ROUNDS := 5
const ROUND_T := 20.0
const COOLDOWN := 1.5                  # tempo entre arremessos de um mesmo jogador
const NSLOT := 12
const BB_R := BR                       # raio para choque entre esferas
const TAKE_V := 0.9                    # esfera parada (ou quase) num portal toma posse
const SIDE_COL := {"p": Color("#38d6ff"), "b": Color("#ff4f7b"), "c": Color("#ffd23f"), "d": Color("#7dff8a")}

static var SLOTS12: Array[Vector2] = []

static func _static_init() -> void:
	var a := 2.3 * S
	var b := 5.6 * S
	for v in [Vector2(-a, -a), Vector2(a, -a), Vector2(-a, a), Vector2(a, a),
			Vector2(-b, -a), Vector2(-b, a), Vector2(b, -a), Vector2(b, a),
			Vector2(-a, -b), Vector2(a, -b), Vector2(-a, b), Vector2(a, b)]:
		SLOTS12.append(v)

## direção de cada lado (p embaixo, depois sentido anti-horário visto de cima)
static func side_dir(s: String) -> Vector2:
	match s:
		"b":
			return Vector2(1, 0)
		"c":
			return Vector2(0, -1)
		"d":
			return Vector2(-1, 0)
	return Vector2(0, 1)

static func start_of(s: String) -> Vector2:
	return side_dir(s) * 10.2 * S

static func duel_of(s: String) -> Vector2:
	return side_dir(s) * 12.6 * S

# ---------- estado ----------
var names := {}
var cids := {}                          # criatura (cor/elemento da esfera) de cada lado
var balls_of := {}                      # esfera escolhida de cada lado (Data.BALLS)
var owner: Array = []                   # 12 portais: "" ou lado
var locked: Array = []                  # portal defendido nesta rodada (o dono caiu nele de novo)
var round_i := 0
var stats := {}                         # por lado: {th: arremessos, tk: tomadas, df: defesas}

func _init() -> void:
	super._init()
	owner.resize(NSLOT)
	owner.fill("")
	locked.resize(NSLOT)
	locked.fill(false)
	for s in SIDES:
		stats[s] = {"th": 0, "tk": 0, "df": 0}

## o campo do Caos tem 12 portais sempre presentes
func slot_at(x: float, z: float, pad: float = 0.15) -> int:
	var best := -1
	var bd := 1e9
	for i in NSLOT:
		var s: Vector2 = SLOTS12[i]
		var dx: float = abs(x - s.x)
		var dz: float = abs(z - s.y)
		if dx <= CW / 2 + pad and dz <= CD / 2 + pad:
			var d := dx + dz
			if d < bd:
				bd = d
				best = i
	return best

func slot_pos(i: int) -> Vector2:
	return SLOTS12[i]

func obstacles() -> Array:
	return []

func count(s: String) -> int:
	return owner.count(s)

func scores() -> Dictionary:
	var o := {}
	for s in SIDES:
		o[s] = count(s)
	return o

## classificação: mais portais; empate → mais tomadas
func ranking() -> Array:
	var r: Array = SIDES.duplicate()
	r.sort_custom(func(x, y):
		if count(x) != count(y):
			return count(x) > count(y)
		return int(stats[x].tk) > int(stats[y].tk))
	return r

## a esfera de "s" parou no portal i. Devolve "take", "def", "blocked" ou ""
func claim(i: int, s: String) -> String:
	if i < 0:
		return ""
	if owner[i] == s:
		if locked[i]:
			return ""
		locked[i] = true
		stats[s].df += 1
		return "def"
	if locked[i]:
		return "blocked"
	owner[i] = s
	stats[s].tk += 1
	return "take"

func new_round() -> void:
	round_i += 1
	locked.fill(false)

## esfera do Caos: sem Dragão Titã
func party_ball(s: String, th: float, p: float) -> Ball:
	var k := kin(str(cids[s]), SHOTS[0])
	k.fx = Data.ball_fx(str(balls_of.get(s, "el")))
	var b := mk_ball(k, start_of(s), th, p * k.vmax, s)
	b.no_ride = true
	return b

## mira para parar no ponto T: ângulo e força (0..1)
func aim_for(s: String, T: Vector2) -> Dictionary:
	var k := kin(str(cids[s]), SHOTS[0])
	var st := start_of(s)
	var d := maxf(0.5, st.distance_to(T))
	var v := v_for(k.dec, d)
	return {"th": atan2(T.x - st.x, T.y - st.y), "p": clampf(v / k.vmax, 0.05, 1.0)}

## IA: escolhe o portal (livre > do líder > de outro rival > reforçar o próprio)
func ai_target(s: String) -> int:
	var lead := ""
	var lc := -1
	for o in SIDES:
		if o != s and count(o) > lc:
			lc = count(o)
			lead = o
	var best := -1
	var bv := -1e9
	var st := start_of(s)
	for i in NSLOT:
		var v := 0.0
		if owner[i] == "":
			v = 3.0
		elif owner[i] == s:
			v = 0.0 if locked[i] else 0.8
		elif locked[i]:
			v = -5.0
		else:
			v = 2.4 if owner[i] == lead else 1.8
		v -= st.distance_to(SLOTS12[i]) * 0.06
		v += randf() * 1.4
		if v > bv:
			bv = v
			best = i
	return best
