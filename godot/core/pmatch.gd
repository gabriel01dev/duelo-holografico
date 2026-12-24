class_name PMatch
extends RefCounted
## Regras e física do Campo de Portais (lógica pura, sem gráficos).
## Portado fielmente da versão web: mesmas constantes, mesma física e mesma IA.

# ---------- geometria da arena ----------
## v111: arena 1,6× maior (as criaturas e os portais continuam do mesmo tamanho)
const S := 1.6
const PV := 2                                # versão da física/arena: o online só junta jogadores com a mesma
const RA := 12.5 * S
const WALL := RA * 0.9238795325 - 0.55      # RA*cos(pi/8) - 0.55
const BR := 0.34
const CW := 2.7
const CD := 3.4
const BASE_DEC := 5.0
const DMAX := 24.0 * S
# atrito em duas fases: forte em alta velocidade, bem suave no fim (a esfera desliza antes de parar)
const DEC_LO := 0.5
const DEC_HI := 1.2
const DEC_VK := 12.0
const CURV := 3.0
const MAG_V := 2.1
const MAG_W := 7.0
const STEER := 2.3
const SPIN := 2.0                            # energia de controle (segundos de WASD / analógico)
const BOOST_A := 7.0                         # W: acelera
const BRAKE_A := 10.0                        # S: freia
const CLOCK := 15.0
const GEM_V := 10
const GEM_MAX := 6
const SHARD_V := 3                           # cristal das trilhas
const TRAIL_V := 10                          # trilha completa
const RAMP_H := 0.38
const JUMP_MIN := 3.0
const JUMP_V := 15
const TURBO_DV := 5.5
const TURBO_V := 5
const BUMP_V := 5
const HIT_MAX := 120
# esferas com mecânica própria (Data.FX_BALLS)
const QUICA_WALL := 0.97                     # Quicante: guarda quase toda a velocidade na parede (normal 0.68)
const QUICA_BUMP := 1.18                     # Quicante: ricochete mais forte nos pinos
const PESADA_PUSH := 1.1                     # Pesada: empurrão máximo na criatura rival (m)
const PESADA_DMG := 1.25                     # Pesada: batida direta mais forte
const ZAP_R := 1.6                           # Elétrica: distância extra até a criatura aliada
const ZAP_V := 10                            # Elétrica: Poder ganho por criatura aliada

static var SLOTS: Array[Vector2] = []
const DUEL := {"p": Vector2(-0.9, 12.6 * S), "a": Vector2(0.9, -12.6 * S)}
const START := {"p": Vector2(-0.6, 10.5 * S), "a": Vector2(0.6, -10.5 * S)}
const RAMPS := [Vector2(-1.45 * S, 7.0 * S), Vector2(1.05 * S, 7.0 * S), Vector2(1.45 * S, -7.0 * S), Vector2(-1.05 * S, -7.0 * S),
	Vector2(-8.3 * S, 3.2 * S), Vector2(8.3 * S, -3.2 * S)]
const RAMP_W := 0.5
const RAMP_L := 0.7
const TURBOS := [Vector2(7.9 * S, 0.6 * S), Vector2(-7.9 * S, -0.6 * S), Vector2(4.1 * S, 6.3 * S), Vector2(-4.1 * S, -6.3 * S)]
const TURBO_W := 1.15
const TURBO_L := 0.6
const BUMPS := [Vector2(6.6 * S, 5.6 * S), Vector2(-6.6 * S, -5.6 * S), Vector2(-6.6 * S, 5.6 * S), Vector2(6.6 * S, -5.6 * S)]
const BUMP_R := 0.55
const GEM_SPOTS := [[-2.05, -2.1], [2.05, -2.1], [-2.05, 2.1], [2.05, 2.1], [-2.05, 0], [2.05, 0], [0, -2.1], [0, 2.1], [-6.4, 0], [6.4, 0],
	[-6.4, -4.2], [6.4, -4.2], [-6.4, 4.2], [6.4, 4.2], [-4.6, 7.4], [4.9, -7.4], [0, 6.5], [0, -6.5], [-2.05, 4.6], [2.05, -4.6]]
# trilhas de cristais: arcos curtos entre os portais; pegar todos numa jogada dá bônus
const TRAILS := [
	[Vector2(-2.05, 3.0), Vector2(-2.05, 1.0), Vector2(-2.05, -1.0), Vector2(-2.05, -3.0)],
	[Vector2(2.05, 3.0), Vector2(2.05, 1.0), Vector2(2.05, -1.0), Vector2(2.05, -3.0)],
	[Vector2(-5.2, 6.4), Vector2(-3.4, 6.9), Vector2(-1.6, 7.6), Vector2(0.2, 8.1)],
	[Vector2(5.2, -6.4), Vector2(3.4, -6.9), Vector2(1.6, -7.6), Vector2(-0.2, -8.1)],
	[Vector2(-6.2, -1.4), Vector2(-4.8, -2.1), Vector2(-3.4, -2.1), Vector2(-1.4, -2.1)],
	[Vector2(6.2, 1.4), Vector2(4.8, 2.1), Vector2(3.4, 2.1), Vector2(1.4, 2.1)],
	[Vector2(-7.4, 5.6), Vector2(-7.9, 3.6), Vector2(-8.0, 1.6), Vector2(-7.8, -0.4)],
	[Vector2(7.4, -5.6), Vector2(7.9, -3.6), Vector2(8.0, -1.6), Vector2(7.8, 0.4)],
]
const TRAIL_MAX := 2
# Dragão Titã: arco na lateral esquerda; a esfera sobe nas costas e sai pela cabeça
const TIT_GZ := 0.0
const TIT_GW := 1.6
const TIT_L := Vector2(-6.4 * S, -6.6 * S)
const TIT_RT := 1.45
const TIT_DUR := 4.0
const TIT_JUMP := GEM_V * 2
const TIT_PTS := [Vector3(-WALL - 0.25, -0.45, 0), Vector3(-14.4 * S, 0.15, 0.7 * S), Vector3(-18.4 * S, 2.2, -0.9 * S), Vector3(-20.3 * S, 4.6, -6.2 * S), Vector3(-18.7 * S, 6.4, -11.9 * S), Vector3(-14.4 * S, 7.2, -15.4 * S), Vector3(-11.0 * S, 7.0, -16.0 * S)]
static var TIT_AIM := Vector2(-(WALL - 0.55), 0)
static var TSG := 1.0      # -1: online como convidado (o Titã fica do outro lado, igual ao do anfitrião)

static func set_flip(f: bool) -> void:
	TSG = -1.0 if f else 1.0
	TIT_AIM = Vector2(-(WALL - 0.55) * TSG, 0)

## saída do Titã (espelhada no convidado)
static func tl() -> Vector2:
	return TIT_L * TSG

## posições das gemas e das trilhas já na escala da arena
static func gem_spots() -> Array:
	return GEM_SPOTS.map(func(q): return [float(q[0]) * S, float(q[1]) * S])

static func trail_pts(i: int) -> Array:
	return (TRAILS[i] as Array).map(func(v): return v * S)

# ---------- atrito em duas fases ----------
static func decel(dec: float, v: float) -> float:
	return dec * (DEC_LO + (DEC_HI - DEC_LO) * minf(1.0, v / DEC_VK))

## distância que a esfera percorre até parar, saindo com velocidade v (sem obstáculos)
static func stop_dist(dec: float, v: float) -> float:
	var K := (DEC_HI - DEC_LO) / DEC_VK
	var x := minf(v, DEC_VK)
	var d := (x / K - DEC_LO / (K * K) * log(1.0 + K * x / DEC_LO)) / dec
	if v > DEC_VK:
		d += (v * v - DEC_VK * DEC_VK) / (2.0 * dec * DEC_HI)
	return d

## tempo até parar
static func stop_time(dec: float, v: float) -> float:
	var K := (DEC_HI - DEC_LO) / DEC_VK
	var x := minf(v, DEC_VK)
	var tt := log(1.0 + K * x / DEC_LO) / (dec * K)
	if v > DEC_VK:
		tt += (v - DEC_VK) / (dec * DEC_HI)
	return tt

## velocidade de saída para parar a uma distância d
static func v_for(dec: float, d: float) -> float:
	var lo := 0.0
	var hi := 60.0
	for i in 40:
		var m := (lo + hi) * 0.5
		if stop_dist(dec, m) < d:
			lo = m
		else:
			hi = m
	return lo

const SHOTS := [
	{"id": "normal", "n": ["Normal", "Normal"], "d": ["Equilibrado e fácil de acertar", "Balanced and easy to land"], "per": 1.75, "zw": 0.065, "vm": 1.0, "dk": 1.0, "curve": 0, "impact": false},
	{"id": "forte", "n": ["Forte", "Power"], "d": ["Medidor rápido; ao abrir ganha Poder extra", "Fast meter; bonus Power when it opens"], "per": 1.05, "zw": 0.05, "vm": 1.14, "dk": 1.3, "curve": 0, "impact": true},
	{"id": "curvaE", "n": ["Curva ←", "Curve ←"], "d": ["Faz a curva para a esquerda", "Bends left around creatures"], "per": 1.5, "zw": 0.06, "vm": 1.0, "dk": 1.0, "curve": -1, "impact": false},
	{"id": "curvaD", "n": ["Curva →", "Curve →"], "d": ["Faz a curva para a direita", "Bends right around creatures"], "per": 1.5, "zw": 0.06, "vm": 1.0, "dk": 1.0, "curve": 1, "impact": false},
]

static func _static_init() -> void:
	for r in 3:
		for c in 3:
			SLOTS.append(Vector2((c - 1) * 4.1 * S, (r - 1) * 4.2 * S))

# ---------- estado da partida ----------
var units := {"p": [], "a": []}      # Array de Dictionary
var hand := {"p": [], "a": []}       # cartas portal na mão
var habs := {"p": [], "a": []}       # [{id, used}]
var field: Array = []                # 9 casas: null ou {gid, owner, open}
var caps := {"p": [], "a": []}
var heroes := {"p": "rafa", "a": "dante"}
var turn := "p"
var round_n := 0
var winner := ""
var dmg_d := {"p": 0, "a": 0}

func _init() -> void:
	field.resize(9)

static func other(s: String) -> String:
	return "a" if s == "p" else "p"

func setup(team_p: Array, team_a: Array, gates_p: Array, gates_a: Array, habs_p: Array, habs_a: Array) -> void:
	units = {"p": [], "a": []}
	for i in team_p.size():
		units.p.append(_mk_u("p", team_p[i], i))
	for i in team_a.size():
		units.a.append(_mk_u("a", team_a[i], i))
	hand = {"p": gates_p.duplicate(), "a": gates_a.duplicate()}
	habs = {"p": [], "a": []}
	for id in habs_p:
		habs.p.append({"id": id, "used": false})
	for id in habs_a:
		habs.a.append({"id": id, "used": false})
	field = []
	field.resize(9)
	caps = {"p": [], "a": []}
	turn = "p"
	round_n = 0
	winner = ""
	dmg_d = {"p": 0, "a": 0}

func _mk_u(side: String, cid: String, i: int) -> Dictionary:
	return {"side": side, "cid": cid, "i": i, "state": "tray", "slot": -1, "pos": null, "bonus": 0, "extra": 0, "dmg": 0, "scale": 1.0, "node": null}

# ---------- consultas ----------
func tray(s: String) -> Array:
	return units[s].filter(func(u): return u.state == "tray")

func on_slot(slot: int, s: String) -> Array:
	return units[s].filter(func(u): return u.state == "field" and u.slot == slot)

func field_slots() -> Array:
	var o := []
	for i in 9:
		if field[i] != null:
			o.append(i)
	return o

func empty_slots() -> Array:
	var o := []
	for i in 9:
		if field[i] == null:
			o.append(i)
	return o

static func uG(u: Dictionary) -> int:
	return max(1, Data.gpow(u.cid) + int(u.bonus) + int(u.extra) - int(u.dmg))

static func uMax(u: Dictionary) -> int:
	return Data.gpow(u.cid) + int(u.bonus) + int(u.extra)

func slot_at(x: float, z: float, pad: float = 0.15) -> int:
	var best := -1
	var bd := 1e9
	for i in 9:
		if field[i] == null:
			continue
		var s: Vector2 = SLOTS[i]
		var dx: float = abs(x - s.x)
		var dz: float = abs(z - s.y)
		if dx <= CW / 2 + pad and dz <= CD / 2 + pad:
			var d := dx + dz
			if d < bd:
				bd = d
				best = i
	return best

## centro da casa i (o modo Caos tem outro campo)
func slot_pos(i: int) -> Vector2:
	return SLOTS[i]

func can_throw(s: String) -> bool:
	return tray(s).size() > 0 and (field_slots().size() > 0 or (hand[s].size() > 0 and empty_slots().size() > 0))

func check_over() -> String:
	if caps.p.size() >= 3:
		return "p"
	if caps.a.size() >= 3:
		return "a"
	return ""

# ---------- física da esfera ----------
class Ball:
	var x := 0.0
	var z := 0.0
	var vx := 0.0
	var vz := 0.0
	var dec := 5.0
	var vmax := 15.0
	var curve := 0.0
	var bounce := 0.6
	var st := {}
	var stop := false
	var air := 0.0
	var air_t := 0.0
	var air_h := 0.0
	var side := ""
	var steer := 0.0
	var thr := 0.0                 # -1 freia, +1 acelera (WASD / analógico)
	var ev: Array = []
	var jumps := 0
	var jb := 0
	var tb := 0
	var turbos := 0
	var bb := 0
	var rode := false
	var no_ride := false
	var ride_hit := false
	var hit := 0
	var hit_u: Array = []
	var fx := ""                   # mecânica da esfera: quica, pesada, fantasma, eletrica
	var ghost := 1                 # Fantasma: atravessa 1 obstáculo
	var ghost_o := ""              # obstáculo que está sendo atravessado
	var ghost_in := false
	var zap: Array = []            # Elétrica: criaturas aliadas que já deram Poder

	func speed() -> float:
		return sqrt(vx * vx + vz * vz)

static func kin(cid: String, shot: Dictionary) -> Dictionary:
	var st: Dictionary = Data.bstats(cid)
	var dec: float = BASE_DEC * (1.12 - 0.04 * st.res) * shot.dk
	return {"dec": dec, "vmax": v_for(dec, DMAX) * shot.vm, "curve": float(shot.curve), "bounce": 0.78 - 0.07 * st.def, "st": st}

static func mk_ball(k: Dictionary, start: Vector2, th: float, v: float, side: String = "") -> Ball:
	var b := Ball.new()
	b.x = start.x
	b.z = start.y
	b.vx = sin(th) * v
	b.vz = cos(th) * v
	b.dec = k.dec
	b.vmax = k.vmax
	b.curve = k.curve
	b.bounce = k.bounce
	b.st = k.st
	b.side = side
	b.fx = str(k.get("fx", ""))
	return b

static func wrap_a(a: float) -> float:
	while a > PI:
		a -= TAU
	while a < -PI:
		a += TAU
	return a

static func ramp_h(x: float, z: float) -> float:
	for R in RAMPS:
		var u: float = z - R.y
		var v: float = x - R.x
		if abs(v) < RAMP_W and abs(u) < RAMP_L:
			var q: float = u / RAMP_L
			return RAMP_H * (1 - q * q)
	return 0.0

static func ball_lift(b: Ball) -> float:
	if b.air > 0:
		var q := 1.0 - b.air / b.air_t
		return RAMP_H * (1 - q) + 4 * b.air_h * q * (1 - q)
	return ramp_h(b.x, b.z)

## obstáculos: criaturas em campo
func obstacles() -> Array:
	var o := []
	for s in ["p", "a"]:
		for u in units[s]:
			if u.state == "field" and u.pos != null:
				o.append({"x": u.pos.x, "z": u.pos.y, "r": 0.55 * float(u.scale), "u": u, "k": "%s%d" % [s, units[s].find(u)]})
	return o

func titan_exit(b: Ball) -> void:
	var best := -1
	var bd := 1e9
	for i in field_slots():
		var d: float = SLOTS[i].distance_to(tl())
		if d < bd:
			bd = d
			best = i
	var T: Vector2 = SLOTS[best] if best >= 0 else Vector2.ZERO
	var d2: float = max(0.5, T.distance_to(tl()))
	b.curve = 0
	var v := v_for(b.dec, d2)
	b.x = tl().x
	b.z = tl().y
	b.vx = (T.x - tl().x) / d2 * v
	b.vz = (T.y - tl().y) / d2 * v
	b.rode = true
	b.ride_hit = true

## Fantasma: true = esta colisão é ignorada (atravessa o primeiro obstáculo)
static func _ghost_pass(b: Ball, key: String) -> bool:
	if b.fx != "fantasma":
		return false
	if b.ghost_o == key:
		b.ghost_in = true
		return true
	if b.ghost > 0:
		b.ghost = 0
		b.ghost_o = key
		b.ghost_in = true
		b.ev.append({"t": "ghost", "k": key})
		return true
	return false

func step_ball(b: Ball, dt: float, obs: Array) -> void:
	b.ghost_in = false
	_step(b, dt, obs)
	if not b.ghost_in:
		b.ghost_o = ""

func _step(b: Ball, dt: float, obs: Array) -> void:
	var sp := b.speed()
	if sp < 0.04:
		b.vx = 0
		b.vz = 0
		b.stop = true
		return
	if b.curve != 0:
		var w: float = min(3.6, CURV / max(sp, 0.45)) * b.curve * dt
		var c := cos(w)
		var s := sin(w)
		var nvx := b.vx * c - b.vz * s
		var nvz := b.vx * s + b.vz * c
		b.vx = nvx
		b.vz = nvz
	if b.steer != 0:
		var w2 := b.steer * dt
		var c2 := cos(w2)
		var s2 := sin(w2)
		var mvx := b.vx * c2 - b.vz * s2
		var mvz := b.vx * s2 + b.vz * c2
		b.vx = mvx
		b.vz = mvz
	var in_air := b.air > 0
	# atração do portal: esfera lenta em cima de uma carta é puxada para o centro dela
	if sp < MAG_V and not in_air:
		var si := slot_at(b.x, b.z, 0.0)
		if si >= 0:
			var S: Vector2 = slot_pos(si)
			var tx := S.x - b.x
			var tz := S.y - b.z
			if tx * tx + tz * tz > 0.01:
				var cur := atan2(b.vx, b.vz)
				var want := atan2(tx, tz)
				var na: float = cur + clampf(wrap_a(want - cur), -1.0, 1.0) * MAG_W * (1 - sp / MAG_V) * dt
				b.vx = sin(na) * sp
				b.vz = cos(na) * sp
	var acc := decel(b.dec, sp) * (0.15 if in_air else 1.0)
	if b.thr > 0 and not in_air:
		acc -= b.thr * BOOST_A * clampf(1.0 - sp / (b.vmax * 0.95), 0.0, 1.0) + decel(b.dec, sp) * b.thr * 0.8
	elif b.thr < 0 and not in_air:
		acc += -b.thr * BRAKE_A
	var ns: float = max(0.0, sp - acc * dt)
	b.vx *= ns / sp
	b.vz *= ns / sp
	b.x += b.vx * dt
	b.z += b.vz * dt
	if in_air:
		b.air -= dt
		if b.air <= 0:
			b.air = 0
			b.ev.append({"t": "land", "h": b.air_h})
	elif ns > 0.3:
		# rampas: cruzar a crista com velocidade lança a esfera
		for i in RAMPS.size():
			var R: Vector2 = RAMPS[i]
			var u1 := b.z - R.y
			var v1 := b.x - R.x
			if abs(v1) > RAMP_W or abs(u1) > RAMP_L:
				continue
			var vu := b.vz
			var u0 := u1 - vu * dt
			if (u0 < 0) == (u1 < 0) or ns < JUMP_MIN or abs(vu) < 0.5 * ns:
				continue
			b.air = clamp(0.2 + ns * 0.045, 0.4, 0.85)
			b.air_t = b.air
			b.air_h = minf(1.9, 0.35 + ns * 0.08)
			b.jumps += 1
			var first := not (b.jb & (1 << i))
			b.jb |= (1 << i)
			b.ev.append({"t": "jump", "i": i, "first": first})
			break
		# anéis turbo: aceleram uma vez por arremesso
		for i in TURBOS.size():
			if b.tb & (1 << i):
				continue
			var R: Vector2 = TURBOS[i]
			var u1 := b.z - R.y
			var v1 := b.x - R.x
			if abs(v1) > TURBO_W or abs(u1) > TURBO_L:
				continue
			var u0 := u1 - b.vz * dt
			if (u0 < 0) == (u1 < 0):
				continue
			var s3: float = min(ns + TURBO_DV, b.vmax * 1.15)
			b.vx *= s3 / ns
			b.vz *= s3 / ns
			b.tb |= (1 << i)
			b.turbos += 1
			b.ev.append({"t": "turbo", "i": i})
	if not in_air:
		for i in BUMPS.size():
			var B: Vector2 = BUMPS[i]
			var dx := b.x - B.x
			var dz := b.z - B.y
			var d := sqrt(dx * dx + dz * dz)
			var rr := BUMP_R + BR
			if d >= rr or d < 1e-4:
				continue
			if _ghost_pass(b, "b%d" % i):
				continue
			var nx := dx / d
			var nz := dz / d
			var vn := b.vx * nx + b.vz * nz
			b.x = B.x + nx * rr
			b.z = B.y + nz * rr
			if vn >= 0:
				continue
			b.vx -= 2 * vn * nx
			b.vz -= 2 * vn * nz
			var s0: float = max(0.0001, b.speed())
			var s4: float = min(max(s0 * 1.08, s0 + 1.6), b.vmax)
			if b.fx == "quica":
				s4 = min(s4 * QUICA_BUMP, b.vmax * 1.1)
			b.vx *= s4 / s0
			b.vz *= s4 / s0
			var first2 := not (b.bb & (1 << i))
			b.bb |= (1 << i)
			b.ev.append({"t": "bump", "i": i, "first": first2})
	var r := sqrt(b.x * b.x + b.z * b.z)
	if not in_air and not b.rode and not b.no_ride and r > WALL - 0.08 and b.x * TSG < 0 and abs(b.z - TIT_GZ) < TIT_GW and sp > 0.5:
		titan_exit(b)
		return
	if r > WALL:
		var nx2 := b.x / r
		var nz2 := b.z / r
		var dd := b.vx * nx2 + b.vz * nz2
		if dd > 0:
			b.vx -= 2 * dd * nx2
			b.vz -= 2 * dd * nz2
			var keep := QUICA_WALL if b.fx == "quica" else 0.68
			b.vx *= keep
			b.vz *= keep
			b.hit += 1
			if b.fx == "quica":
				b.ev.append({"t": "wall", "v": b.speed()})
		b.x = nx2 * WALL
		b.z = nz2 * WALL
	if not in_air:
		for o in obs:
			var dx3: float = b.x - o.x
			var dz3: float = b.z - o.z
			var d3 := sqrt(dx3 * dx3 + dz3 * dz3)
			var mn: float = o.r + BR
			# Elétrica: passar perto de uma criatura aliada dá Poder (uma vez por criatura)
			if b.fx == "eletrica" and b.side != "" and o.u.side == b.side and d3 < mn + ZAP_R:
				var zk: String = str(o.get("k", ""))
				if not b.zap.has(zk):
					b.zap.append(zk)
					b.ev.append({"t": "zap", "u": o.u})
			if d3 < mn and d3 > 1e-4 and _ghost_pass(b, str(o.get("k", "o"))):
				continue
			if d3 < mn and d3 > 1e-4:
				var nx3 := dx3 / d3
				var nz3 := dz3 / d3
				b.x = o.x + nx3 * mn
				b.z = o.z + nz3 * mn
				var vn3 := b.vx * nx3 + b.vz * nz3
				if vn3 < 0:
					var ou: Dictionary = o.u
					var heavy := b.fx == "pesada"
					if b.side != "" and ou.side != b.side and -vn3 > 1.0 and not b.hit_u.any(func(h): return h.u == ou):
						b.hit_u.append({"u": ou, "v": -vn3})
						var he := {"t": "hit", "u": ou, "v": -vn3}
						if heavy:
							# Pesada: empurra a criatura rival na direção do choque
							var pm: float = clampf(-vn3 * 0.14, 0.3, PESADA_PUSH)
							he.push = Vector2(-nx3, -nz3) * pm
						b.ev.append(he)
					var bnc: float = b.bounce * (0.35 if heavy else (1.15 if b.fx == "quica" else 1.0))
					b.vx -= (1 + bnc) * vn3 * nx3
					b.vz -= (1 + bnc) * vn3 * nz3
					var kp := 0.93 if heavy else 0.85
					b.vx *= kp
					b.vz *= kp
					b.hit += 1

func simulate(k: Dictionary, start: Vector2, th: float, v: float, obs: Array, pts = null, no_ride: bool = false, side: String = "") -> Ball:
	var b := mk_ball(k, start, th, v, side)
	b.no_ride = no_ride
	var i := 0
	while i < 1800 and not b.stop:
		step_ball(b, 1.0 / 90.0, obs)
		b.ev.clear()
		if pts != null and (i % 4 == 0 or b.air > 0) and not b.rode:
			pts.append(Vector3(b.x, ball_lift(b), b.z))
		i += 1
	if pts != null and not b.rode:
		pts.append(Vector3(b.x, ball_lift(b), b.z))
	return b

## resolve ângulo e força para parar no alvo
func solve(cid: String, shot: Dictionary, start: Vector2, target: Vector2, ride: bool = false) -> Dictionary:
	var k := kin(cid, shot)
	var ta := atan2(target.x - start.x, target.y - start.y)
	var dist := start.distance_to(target)
	var th: float = ta - (k.curve * 0.35 if k.curve != 0 else 0.0)
	var v := v_for(k.dec, dist)
	var n := 12 if k.curve != 0 else 5
	for i in n:
		var e := simulate(k, start, th, v, [], null, true)
		var ea := atan2(e.x - start.x, e.z - start.y)
		th += wrap_a(ta - ea) * 0.9
		var de := Vector2(e.x, e.z).distance_to(start)
		v *= pow(dist / max(0.2, de), 0.6)
	if ride:
		v = sqrt(v * v + 3.4 * 3.4)
	return {"th": th, "p": clamp(v / k.vmax, 0.05, 1.0), "k": k}

static func assist_pow(cid: String, shot: Dictionary, sol_p: float, p: float) -> Dictionary:
	var zw: float = shot.zw * (0.8 + 0.08 * Data.bstats(cid).ctl)
	var err: float = abs(p - sol_p)
	return {"pf": sol_p + (p - sol_p) * 0.25 if err <= zw else p, "err": err, "zw": zw}

static func ring_win(st: Dictionary) -> float:
	return 0.16 + 0.025 * float(st.pre)

## empurrão da Esfera Pesada: a criatura anda até PESADA_PUSH, sem sair da própria carta portal
static func push_to(u: Dictionary, push: Vector2) -> Vector2:
	var p: Vector2 = u.pos + push
	var si := int(u.get("slot", -1))
	if si >= 0 and si < SLOTS.size():
		var S2: Vector2 = SLOTS[si]
		p.x = clampf(p.x, S2.x - CW * 0.5, S2.x + CW * 0.5)
		p.y = clampf(p.y, S2.y - CD * 0.5, S2.y + CD * 0.5)
	return p

static func hit_damage(u: Dictionary, v: float, vel: int) -> int:
	var floor_v := roundi(Data.gpow(u.cid) * 0.3)
	var dmg := roundi((30 + v * 7 + 4 * vel) / 5.0) * 5
	return max(0, min(dmg, HIT_MAX, uMax(u) - int(u.dmg) - floor_v))

# ---------- batalha ----------
## B = {slot, gate:{gid, owner}, att, acts:[], u:{p:[], a:[]}}
func totals(B: Dictionary, extra = null) -> Dictionary:
	var acts: Array = B.acts.duplicate()
	if extra != null:
		acts.append(extra)
	var base := {"p": 0, "a": 0}
	var g := {"p": 0, "a": 0}
	for s in ["p", "a"]:
		for u in B.u[s]:
			base[s] += Data.gpow(u.cid)
			g[s] += uG(u)
	var gate_off := acts.any(func(a): return not a.get("x", false) and Data.HABS[a.id].fx == "nogate")
	var G: Dictionary = Data.GATES.get(B.gate.gid, {})
	var gl := {"p": 0, "a": 0}
	if not gate_off:
		for s in ["p", "a"]:
			for u in B.u[s]:
				gl[s] += Data.elbon(B.gate.gid, u.cid)
		if G.get("fx") == "tr":
			for s in ["p", "a"]:
				for u in B.u[s]:
					if Data.CARD[u.cid].tr == G.tr:
						gl[s] += int(G.v)
		if G.get("fx") == "owner":
			gl[B.gate.owner] += int(G.v)
		if G.get("fx") == "under":
			if base.p < base.a:
				gl.p += int(G.v)
			elif base.a < base.p:
				gl.a += int(G.v)
		g.p += gl.p
		g.a += gl.a
		if G.get("fx") == "swap":
			var t: int = g.p
			g.p = g.a
			g.a = t
	var pg := g.duplicate()
	for a in acts:
		if a.get("x", false):
			continue
		var h: Dictionary = Data.HABS[a.id]
		var s: String = a.s
		var o := other(s)
		match h.fx:
			"elb":
				var has := false
				for u in B.u[s]:
					if h.el in Data.els(u.cid):
						has = true
				g[s] += 100 if has else 40
			"sap":
				g[o] -= (0 if gate_off else gl[o]) + 40
				gl[o] = 0
			"deb":
				g[o] -= int(h.v)
			"drain":
				g[s] += int(h.v)
				g[o] -= int(h.v)
			"charge":
				g[s] += 120 if B.att == s else 60
			"cancel":
				if a.get("fb", false):
					g[o] -= 50
			"nogate":
				g[s] += 30
			"swap":
				var t2: int = g.p
				g.p = g.a
				g.a = t2
		g.p = max(0, g.p)
		g.a = max(0, g.a)
	g.p = max(0, g.p)
	g.a = max(0, g.a)
	return {"g": g, "gl": gl, "gate_off": gate_off, "pg": pg}

func apply_hab(B: Dictionary, s: String, id: String) -> Dictionary:
	var a := {"s": s, "id": id}
	if Data.HABS[id].fx == "cancel":
		var prev = null
		for i in range(B.acts.size() - 1, -1, -1):
			var x: Dictionary = B.acts[i]
			if x.s != s and not x.get("x", false):
				prev = x
				break
		if prev != null:
			prev.x = true
			a.hit = prev.id
		else:
			a.fb = true
	B.acts.append(a)
	for h in habs[s]:
		if h.id == id and not h.used:
			h.used = true
			break
	return a

## prévia do placar se a habilidade for usada
func preview_hab(B: Dictionary, s: String, id: String) -> Dictionary:
	if Data.HABS[id].fx == "cancel":
		var prev = null
		for i in range(B.acts.size() - 1, -1, -1):
			var x: Dictionary = B.acts[i]
			if x.s != s and not x.get("x", false):
				prev = x
				break
		if prev != null:
			prev.x = true
			var g: Dictionary = totals(B).g
			prev.x = false
			return g
		return totals(B, {"s": s, "id": id, "fb": true}).g
	return totals(B, {"s": s, "id": id}).g

func ai_pick_hab(B: Dictionary, s: String):
	var opts: Array = habs[s].filter(func(h): return not h.used)
	if opts.is_empty():
		return null
	var o := other(s)
	var cur: Dictionary = totals(B).g
	var m0: int = cur[s] - cur[o]
	var best = null
	var bm := m0
	for h in opts:
		var g := preview_hab(B, s, h.id)
		var m: int = g[s] - g[o]
		if m > bm:
			bm = m
			best = h.id
	if best == null:
		return null
	if m0 > 0 or (m0 == 0 and B.att != s):
		return null
	if bm <= 0 and randf() < 0.5:
		return null
	return best

# ---------- IA ----------
func ai_gate_choice(side: String) -> Dictionary:
	var pool: Array = tray(side) if tray(side).size() > 0 else units[side]
	var best = null
	for u in pool:
		if best == null or Data.gpow(u.cid) > Data.gpow(best.cid):
			best = u
	var c: Dictionary = Data.CARD[best.cid] if best != null else {}
	var gi := 0
	var gs := -1.0
	for i in hand[side].size():
		var gid: String = hand[side][i]
		var G: Dictionary = Data.GATES[gid]
		var v := randf()
		if best != null:
			v += Data.elbon(gid, best.cid) / 20.0
		if c.size() and G.get("fx") == "tr" and c.tr == G.tr:
			v += 5
		if G.get("fx") == "owner":
			v += 3
		if v > gs:
			gs = v
			gi = i
	var es := empty_slots()
	var sgn := 1.0 if side == "a" else -1.0
	var key := {}
	for e in es:
		key[e] = sgn * SLOTS[e].y + (randf() - 0.5) * 3
	es.sort_custom(func(a, b): return key[a] < key[b])
	return {"slot": es[0], "hi": gi, "best": best}

func eval_target(slot: int, u: Dictionary, side: String = "a") -> float:
	var o := other(side)
	var foes := on_slot(slot, o)
	var mine := on_slot(slot, side)
	var f: Dictionary = field[slot]
	var sc := 0.0
	if foes.size():
		var pg := 0
		for x in foes:
			pg += uG(x)
		var ag := Data.gpow(u.cid) + 25
		for x in mine:
			ag += uG(x)
		if f.owner == side:
			var G: Dictionary = Data.GATES[f.gid]
			var c: Dictionary = Data.CARD[u.cid]
			ag += Data.elbon(f.gid, u.cid)
			if G.get("fx") == "tr" and c.tr == G.tr:
				ag += int(G.v)
			if G.get("fx") == "owner":
				ag += int(G.v)
		sc = 40 + (ag - pg) * 0.6
		if caps[o].size() >= 2:
			sc += 25
	elif mine.is_empty():
		sc = 18
		if f.owner == side:
			var G2: Dictionary = Data.GATES[f.gid]
			var c2: Dictionary = Data.CARD[u.cid]
			if Data.elbon(f.gid, u.cid) >= 80 or (G2.get("fx") == "tr" and c2.tr == G2.tr) or G2.get("fx") == "owner":
				sc += 30
	else:
		sc = 70 + (40 if caps[side].size() >= 2 else 0)
	var S: Vector2 = SLOTS[slot]
	return sc - S.distance_to(START[side]) * 0.6 + randf() * 8

func ai_best_plan(side: String) -> Dictionary:
	var plan := {}
	for slot in field_slots():
		for u in tray(side):
			var s := eval_target(slot, u, side)
			if plan.is_empty() or s > plan.s:
				plan = {"s": s, "slot": slot, "u": u}
	return plan

func ai_jump_plan(u: Dictionary, slot: int, side: String) -> Dictionary:
	var k := kin(u.cid, SHOTS[0])
	var st: Vector2 = START[side]
	var obs := obstacles()
	var best := {}
	var rs: Array = RAMPS.duplicate()
	rs.sort_custom(func(p, q): return p.distance_to(st) < q.distance_to(st))
	for R in rs.slice(0, 3):
		for off in [-0.45, 0.0, 0.45]:
			var ax: float = R.x + off
			var az: float = R.y
			var th := atan2(ax - st.x, az - st.y)
			var ok := []
			var f := 0.34
			while f <= 1.0001:
				var e := simulate(k, st, th, f * k.vmax, obs, null, true, side)
				f += 0.04
				if e.jumps == 0:
					ok.append(null)
					continue
				var sl := slot_at(e.x, e.z)
				if sl < 0:
					ok.append(null)
					continue
				ok.append({"f": f - 0.04, "sl": sl, "j": e.jumps})
			for i in range(1, ok.size() - 1):
				var a = ok[i - 1]
				var c = ok[i]
				var d = ok[i + 1]
				if a == null or c == null or d == null or a.sl != c.sl or d.sl != c.sl:
					continue
				var sc := eval_target(c.sl, u, side) + (6 if c.sl == slot else 0) + 10 + JUMP_V * 0.6
				if best.is_empty() or sc > best.s:
					best = {"s": sc, "th": th, "p": clamp(c.f, 0.05, 1.0), "aim": Vector2(ax, az), "kind": "jump", "slot": c.sl}
	return best

func ai_hit_plan(u: Dictionary, side: String) -> Dictionary:
	var k := kin(u.cid, SHOTS[0])
	var st: Vector2 = START[side]
	var obs := obstacles()
	var best := {}
	for foe in units[other(side)]:
		if foe.state != "field" or foe.pos == null:
			continue
		var base := atan2(foe.pos.x - st.x, foe.pos.y - st.y)
		for da in [0.0, -0.012, 0.012]:
			for f in [0.62, 0.72, 0.82, 0.92]:
				var th: float = base + da
				var e := simulate(k, st, th, f * k.vmax, obs, null, true, side)
				var h = null
				for x in e.hit_u:
					if x.u == foe:
						h = x
				if h == null:
					continue
				var e2 := simulate(k, st, th + 0.01, f * k.vmax, obs, null, true, side)
				var e3 := simulate(k, st, th - 0.01, f * k.vmax, obs, null, true, side)
				if not e2.hit_u.any(func(x): return x.u == foe) or not e3.hit_u.any(func(x): return x.u == foe):
					continue
				var sl := slot_at(e.x, e.z)
				var sc: float = min(HIT_MAX, 30 + h.v * 7) * 0.5 + uG(foe) * 0.04 + (eval_target(sl, u, side) * 0.6 if sl >= 0 else -12.0)
				if best.is_empty() or sc > best.s:
					best = {"s": sc, "th": th, "p": f, "aim": foe.pos, "kind": "hit", "foe": foe}
	return best

## escolhe o tipo de arremesso (curva se houver criatura no caminho)
func ai_pick_shot(u: Dictionary, slot: int, side: String) -> Dictionary:
	var S: Vector2 = SLOTS[slot]
	var st: Vector2 = START[side]
	var obs := obstacles()
	var sol := solve(u.cid, SHOTS[0], st, S)
	var e := simulate(sol.k, st, sol.th, sol.p * sol.k.vmax, obs)
	if slot_at(e.x, e.z) == slot:
		return SHOTS[1] if randf() < 0.25 else SHOTS[0]
	for sh in [SHOTS[2], SHOTS[3]]:
		var so := solve(u.cid, sh, st, S)
		var ee := simulate(so.k, st, so.th, so.p * so.k.vmax, obs)
		if slot_at(ee.x, ee.z) == slot:
			return sh
	return SHOTS[1]

## sugestão de times de IA
static func random_team(exclude: Array) -> Array:
	var ids: Array = []
	for c in Data.creatures():
		if not (c in exclude):
			ids.append(c)
	ids.shuffle()
	return ids.slice(0, 3)
