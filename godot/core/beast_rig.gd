class_name BeastRig
extends Node3D
## Esqueleto procedural das criaturas blindadas: guarda as juntas e anima tudo por código
## (respiração, passos, asas, cauda, tentáculos e golpes), sem depender de arquivos de animação.

var H := 1.6                 # altura de referência do modelo (antes da escala)
var floating := false        # flutua (sem pernas no chão)
var flyer := false           # bate asas rápido
var parts := {}              # nome -> Node3D
var rest := {}               # nome -> Transform3D
var legs := []               # {hip, knee, side, phase}
var arms := []               # {sh, el, side}
var wings := []              # {n, side, amp}
var tail := []               # [Node3D] da base para a ponta
var tents := []              # [[Node3D...], ...]
var pincers := []            # {n, side}
var glows := []              # [{m, e}]
var eyes := []               # materiais dos olhos
var gait := 8.0              # velocidade dos passos

var t := 0.0
var base := "idle"
var act := ""
var act_t := 0.0
var act_len := 1.0
var _hold := false           # morreu: fica caído

const LEN := {"attack": 0.95, "hit": 0.55, "die": 1.3, "win": 1.5, "dance": 1.8, "cast": 1.15, "raise": 1.1, "no": 0.9, "roar": 1.2}

func reg(name: String, n: Node3D) -> Node3D:
	parts[name] = n
	return n

func finish() -> void:
	for k in parts:
		rest[k] = (parts[k] as Node3D).transform
	for a in [legs, arms, wings, pincers]:
		for d in a:
			for key in ["hip", "knee", "sh", "el", "n"]:
				if d.has(key) and d[key] != null:
					rest[_id(d[key])] = (d[key] as Node3D).transform
	for n in tail:
		rest[_id(n)] = (n as Node3D).transform
	for ch in tents:
		for n in ch:
			rest[_id(n)] = (n as Node3D).transform
	set_process(true)
	_pose(0.0)

func _id(n: Node) -> String:
	return str(n.get_instance_id())

func _reset(n: Node3D) -> void:
	var k := _id(n)
	if rest.has(k):
		n.transform = rest[k]

func play(a: String) -> void:
	if _hold and a != "idle":
		return
	_hold = false
	base = a
	if a == "idle" or a == "walk":
		act = ""

func once(a: String, speed: float = 1.0) -> float:
	if a == "dance" and not LEN.has(a):
		a = "win"
	if not LEN.has(a):
		a = "attack" if a == "throw" else "raise"
	act = a
	act_t = 0.0
	act_len = LEN[a] / maxf(0.05, speed)
	_hold = a == "die"
	return act_len

func _process(delta: float) -> void:
	t += delta
	if act != "":
		act_t += delta
		if act_t >= act_len:
			if _hold:
				act_t = act_len
			else:
				act = ""
	_pose(delta)

static func sm(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)

func _pose(_dt: float) -> void:
	for k in parts:
		(parts[k] as Node3D).transform = rest[k]
	for d in legs:
		_reset(d.hip)
		_reset(d.knee)
	for d in arms:
		_reset(d.sh)
		if d.el:
			_reset(d.el)
	for d in wings:
		_reset(d.n)
	for d in pincers:
		_reset(d.n)
	for n in tail:
		_reset(n)
	for ch in tents:
		for n in ch:
			_reset(n)
	var hips: Node3D = parts.get("hips")
	var chest: Node3D = parts.get("chest")
	var neck: Node3D = parts.get("neck")
	var head: Node3D = parts.get("head")
	var jaw: Node3D = parts.get("jaw")
	var core: Node3D = parts.get("core")
	var tt := t
	var br := sin(tt * 2.3)
	# ---------- parado ----------
	if hips:
		if floating:
			hips.position.y += sin(tt * 1.7) * 0.05 * H
			hips.rotation.z += sin(tt * 1.1) * 0.04
		else:
			hips.position.y += br * 0.012 * H
	if chest:
		chest.rotation.x += br * 0.035
		chest.scale *= 1.0 + br * 0.012
	if neck:
		neck.rotation.x += sin(tt * 1.3) * 0.05
	if head:
		head.rotation.y += sin(tt * 0.7) * 0.14
		head.rotation.x += sin(tt * 1.1 + 1.0) * 0.05
	if jaw:
		jaw.rotation.x += maxf(0.0, sin(tt * 0.9)) * 0.06
	for i in tail.size():
		var n: Node3D = tail[i]
		n.rotation.y += sin(tt * 2.0 - i * 0.7) * 0.11
		n.rotation.x += sin(tt * 1.4 - i * 0.5) * 0.04
	for k in tents.size():
		var ch: Array = tents[k]
		for i in ch.size():
			var n: Node3D = ch[i]
			n.rotation.x += sin(tt * 2.1 - i * 0.8 + k * 1.3) * 0.2
			n.rotation.z += cos(tt * 1.7 - i * 0.6 + k) * 0.12
	for d in wings:
		var amp: float = d.get("amp", 1.0)
		var f := sin(tt * 10.0) * 0.6 if flyer else sin(tt * 1.6) * 0.09
		(d.n as Node3D).rotation.z += d.side * f * amp
	for d in arms:
		(d.sh as Node3D).rotation.x += sin(tt * 1.6 + d.side) * 0.06
	for d in pincers:
		(d.n as Node3D).rotation.y += d.side * maxf(0.0, sin(tt * 1.3 + d.side)) * 0.18
	var walk := base == "walk"
	for d in legs:
		var ph: float = d.phase
		if walk:
			var s := sin(tt * gait + ph)
			(d.hip as Node3D).rotation.x += s * 0.5
			(d.knee as Node3D).rotation.x += maxf(0.0, -cos(tt * gait + ph)) * 0.7
		else:
			(d.hip as Node3D).rotation.x += sin(tt * 1.2 + ph) * 0.02
	if walk and hips:
		hips.position.y += absf(sin(tt * gait)) * 0.03 * H
	# brilho que pulsa
	for g in glows:
		(g.m as StandardMaterial3D).emission_energy_multiplier = g.e * (0.85 + 0.2 * sin(tt * 3.0 + g.e))
	if act == "":
		return
	# ---------- golpes ----------
	var p := clampf(act_t / act_len, 0.0, 1.0)
	match act:
		"attack":
			var wind := sm(0.0, 0.32, p) * (1.0 - sm(0.32, 0.46, p))
			var hit := sm(0.32, 0.46, p) * (1.0 - sm(0.62, 1.0, p))
			if hips:
				hips.position.z += (-0.1 * wind + 0.32 * hit) * H
				hips.rotation.x += 0.1 * hit - 0.08 * wind
			if chest:
				chest.rotation.x += -0.3 * wind + 0.4 * hit
			if neck:
				neck.rotation.x += -0.3 * wind + 0.35 * hit
			if head:
				head.rotation.x += -0.35 * wind + 0.45 * hit
			if jaw:
				jaw.rotation.x += 0.25 * wind + 0.75 * hit
			for d in arms:
				(d.sh as Node3D).rotation.x += -1.9 * wind + 1.5 * hit
				if d.el:
					(d.el as Node3D).rotation.x += -0.7 * wind + 0.3 * hit
			for d in pincers:
				(d.n as Node3D).rotation.y += d.side * (0.6 * wind - 0.2 * hit)
			for i in tail.size():
				(tail[i] as Node3D).rotation.x += (-0.25 * wind + 0.55 * hit) * (1.0 if parts.has("sting") else 0.3)
			for d in wings:
				(d.n as Node3D).rotation.z += d.side * (0.5 * wind - 0.4 * hit)
			for k in tents.size():
				for i in tents[k].size():
					(tents[k][i] as Node3D).rotation.x += (-0.3 * wind + 0.5 * hit)
			_glow_boost(1.0 + hit * 0.6)
		"hit":
			var k := sin(p * PI) * (1.0 - p * 0.4)
			if hips:
				hips.position.z -= 0.16 * k * H
				hips.rotation.z += 0.12 * k
			if chest:
				chest.rotation.x -= 0.35 * k
			if head:
				head.rotation.z += 0.35 * k
				head.rotation.x -= 0.25 * k
			if jaw:
				jaw.rotation.x += 0.5 * k
			for d in wings:
				(d.n as Node3D).rotation.z -= d.side * 0.5 * k
		"die":
			var e := sm(0.0, 0.85, p)
			if hips:
				hips.rotation.z += 1.35 * e
				hips.position.y -= (0.25 * H if not floating else 0.5 * H) * e
				hips.position.x += 0.25 * H * e
			if head:
				head.rotation.x += 0.4 * e
			if jaw:
				jaw.rotation.x += 0.6 * e
			for d in legs:
				(d.knee as Node3D).rotation.x += 0.6 * e
			for d in wings:
				(d.n as Node3D).rotation.z -= d.side * 0.9 * e
			for m in eyes:
				(m as StandardMaterial3D).emission_energy_multiplier = lerpf(4.0, 0.2, e)
			_glow_boost(1.0 - 0.8 * e)
		"win", "dance", "roar":
			var j := sin(clampf(p * 1.6, 0.0, 1.0) * PI)
			var spin := act == "dance"
			if hips:
				hips.position.y += j * 0.28 * H
				if spin:
					hips.rotation.y += sm(0.0, 0.7, p) * TAU
			var up := sm(0.0, 0.25, p) * (1.0 - sm(0.8, 1.0, p))
			if chest:
				chest.rotation.x -= 0.35 * up
			if neck:
				neck.rotation.x -= 0.35 * up
			if head:
				head.rotation.x -= 0.5 * up
			if jaw:
				jaw.rotation.x += 0.8 * up
			for d in arms:
				(d.sh as Node3D).rotation.x -= 2.5 * up
				(d.sh as Node3D).rotation.z += d.side * 0.4 * up
			for d in wings:
				(d.n as Node3D).rotation.z += d.side * (0.7 * up + sin(t * 14.0) * 0.3 * up)
			for d in pincers:
				(d.n as Node3D).rotation.y += d.side * 0.5 * up
			_glow_boost(1.0 + 0.5 * up)
		"cast", "raise":
			var up := sm(0.0, 0.35, p) * (1.0 - sm(0.75, 1.0, p))
			if hips:
				hips.position.y += up * 0.08 * H
				hips.rotation.x -= 0.18 * up
			if chest:
				chest.rotation.x -= 0.4 * up
			if head:
				head.rotation.x -= 0.45 * up
			if jaw:
				jaw.rotation.x += 0.6 * up
			for d in arms:
				(d.sh as Node3D).rotation.x -= 2.2 * up
			for d in wings:
				(d.n as Node3D).rotation.z += d.side * 0.8 * up
			for k in tents.size():
				for i in tents[k].size():
					(tents[k][i] as Node3D).rotation.x -= 0.35 * up
			_glow_boost(1.0 + 1.1 * up)
			if core:
				core.scale *= 1.0 + 0.6 * up
		"no":
			if head:
				head.rotation.y += sin(p * TAU * 3.0) * 0.45 * (1.0 - p)

func _glow_boost(k: float) -> void:
	for g in glows:
		(g.m as StandardMaterial3D).emission_energy_multiplier *= k
