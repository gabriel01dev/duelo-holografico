extends Node
## Online: presença, convites, fila de partidas e troca de jogadas pela API (consulta longa).
## Cada jogada é uma lista curta, ex.: ["g", gid, casa], ["t", {...}], ["h", id], ["ff"].

signal invited(inv)          # {room, code, nick, col, lv}
signal status_changed

var room := ""
var host := false
var foe := {}                # {code, nick, col, lv, tr}
var me_hi := {}              # o que eu mandei no "hi"
var foe_hi := {}             # o que o rival mandou no "hi"
var closed := false          # sala fechada pelo rival / caiu
var last_rx := 0.0
var _after := 0
var _q: Array = []
var _polling := false
var _gen := 0
signal _got
var _seen_inv := {}
var _hi_t := -100.0
var busy := false            # já está numa partida (não mostra convites)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	dbg = Game.arg("netlog") != ""
	invited.connect(show_invite)

func _process(_dt: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if St.offline or busy or room != "":
		return
	if now - _hi_t > 25.0:
		_hi_t = now
		_hello()

func _hello() -> void:
	if not await St.reg():
		return
	var j := await St.api("/net/hi", {})
	if not j.get("ok", false):
		return
	for inv in j.get("inv", []):
		if not _seen_inv.has(inv.room):
			_seen_inv[inv.room] = true
			invited.emit(inv)

## pede a presença agora (ex.: ao abrir a tela de amigos)
func poke() -> void:
	_hi_t = -100.0

# ---------- amigos ----------
func friends() -> Array:
	var v = St.K.get("dh-friends")
	return (v as Array).filter(func(f): return f is Dictionary and str(f.get("code", "")).begins_with("DH-")) if v is Array else []

func save_friends(l: Array) -> void:
	St.K["dh-friends"] = l
	St.save()

func who(codes: Array) -> Array:
	if codes.is_empty() or not await St.reg():
		return []
	var j := await St.api("/net/who", {"codes": codes})
	return j.get("list", []) if j.get("ok", false) else []

func add_friend(code: String) -> String:
	code = code.strip_edges().to_upper()
	if not code.begins_with("DH-"):
		code = "DH-" + code
	if not RegEx.create_from_string("^DH-[A-Z0-9]{6}$").search(code):
		return Game.L("Código inválido. Ex.: DH-AB12CD", "Invalid code. E.g. DH-AB12CD")
	if code == str(St.prof.code):
		return Game.L("Esse é o seu código.", "That's your own code.")
	var l := friends()
	if l.any(func(f): return f.code == code):
		return Game.L("Já está na sua lista.", "Already on your list.")
	var r := await who([code])
	if r.is_empty():
		return Game.L("Ninguém com esse código (ou sem internet).", "No one with that code (or no internet).")
	l.append({"code": code, "n": str(r[0].nick), "col": int(r[0].col), "lv": int(r[0].lv)})
	save_friends(l)
	return ""

func remove_friend(code: String) -> void:
	save_friends(friends().filter(func(f): return f.code != code))

# ---------- fila ----------
## chama em laço até achar (devolve {room, host, foe}) ou cancelar
func find_step() -> Dictionary:
	if not await St.reg():
		return {"ok": false, "e": "rede"}
	return await St.api("/net/find", {"tr": int(St.prof.tr), "pv": PMatch.PV})

func cancel_find() -> void:
	St.api("/net/cancel", {})

# ---------- convites ----------
func invite(code: String) -> Dictionary:
	if not await St.reg():
		return {"ok": false, "e": "rede"}
	return await St.api("/net/inv", {"to": code})

func invite_status(r: String) -> int:
	var j := await St.api("/net/st", {"room": r})
	return int(j.get("st", -1)) if j.get("ok", false) else -1

func answer(r: String, ok: bool) -> Dictionary:
	if not await St.reg():
		return {"ok": false}
	return await St.api("/net/ans", {"room": r, "ok": ok})

# ---------- sala ----------
func join(r: String, is_host: bool, f: Dictionary) -> void:
	leave_quiet()
	room = r
	host = is_host
	foe = f
	foe_hi = {}
	closed = false
	_after = 0
	_q.clear()
	busy = true
	last_rx = Time.get_ticks_msec() / 1000.0
	_gen += 1
	_poll(_gen)

func leave_quiet() -> void:
	_gen += 1
	room = ""
	_q.clear()
	busy = false

func leave() -> void:
	if room != "":
		St.api("/net/bye", {"room": room})
	leave_quiet()

var dbg := false

## envia uma jogada; as mensagens saem uma de cada vez, na ordem em que foram feitas
var _out: Array = []        # [[sala, jogada], ...]
var _sending := false

func send(a: Array) -> void:
	if room == "":
		return
	_out.append([room, a])
	if _sending:
		return
	_sending = true
	while _out.size():
		var it: Array = _out.pop_front()
		for i in 4:
			var j := await St.api("/net/tx", {"room": it[0], "a": it[1]})
			if dbg:
				print("NET tx ", str(it[1]).substr(0, 80), " -> ", j)
			if j.get("ok", false) or j.get("e", "") in ["fechada", "sala", "grande"]:
				break
			await get_tree().create_timer(0.6 * (i + 1)).timeout
	_sending = false

func _poll(g: int) -> void:
	var fails := 0
	while g == _gen and room != "":
		var j := await St.api("/net/rx", {"room": room, "after": _after, "w": 15}, {}, 25.0)
		if g != _gen:
			return
		if not j.get("ok", false):
			if dbg:
				print("NET rx fail ", j)
			fails += 1
			if fails > 12:
				closed = true
				_got.emit()
				return
			await get_tree().create_timer(minf(4.0, 0.5 * fails)).timeout
			continue
		fails = 0
		if dbg and j.get("msgs", []).size():
			print("NET rx ", str(j).substr(0, 120))
		for m in j.get("msgs", []):
			_after = maxi(_after, int(m.id))
			if m.a is Array:
				_q.append(m.a)
				last_rx = Time.get_ticks_msec() / 1000.0
		if int(j.get("st", 1)) >= 2:
			closed = true
		if _q.size() or closed:
			_got.emit()
		if closed and _q.is_empty():
			return

## próxima jogada do rival (ou ["bye"] se a sala fechou / caiu, ou ["late"] se demorou demais)
func next(timeout: float = 120.0) -> Array:
	var t0 := Time.get_ticks_msec() / 1000.0
	while room != "":
		if _q.size():
			return _q.pop_front()
		if closed:
			return ["bye"]
		var tm := get_tree().create_timer(1.0)
		await tm.timeout
		if Time.get_ticks_msec() / 1000.0 - t0 > timeout:
			return ["late"]
	return ["bye"]

## espera uma jogada de um tipo (as outras ficam na fila)
func expect(kind: String, timeout: float = 60.0) -> Array:
	var t0 := Time.get_ticks_msec() / 1000.0
	while room != "":
		for i in _q.size():
			if _q[i].size() and _q[i][0] == kind:
				var a: Array = _q[i]
				_q.remove_at(i)
				return a
		if closed:
			return ["bye"]
		await get_tree().create_timer(0.25).timeout
		if Time.get_ticks_msec() / 1000.0 - t0 > timeout:
			return ["late"]
	return ["bye"]

# ---------- começar o duelo (as duas pontas trocam o time) ----------
func start_match(r: String, is_host: bool, f: Dictionary) -> bool:
	join(r, is_host, f)
	var tm := St.team()
	var seed := randi() & 0x3fffffff
	me_hi = {"team": tm.team, "gates": tm.gates, "habs": tm.habs, "hero": St.hero_net(), "ball": str(St.ball().c), "seed": seed, "nick": str(St.prof.nick), "tr": int(St.prof.tr), "v": Game.VERSION, "pv": PMatch.PV}
	send(["hi", me_hi])
	var a := await expect("hi", 40.0)
	if a.size() < 2 or not (a[1] is Dictionary):
		leave()
		return false
	foe_hi = a[1]
	# física diferente (arena/esfera de outra versão): a partida sairia dessincronizada
	if int(foe_hi.get("pv", 1)) != PMatch.PV:
		leave()
		Game.toast(Game.L("O outro jogador está com outra versão do jogo. Atualizem os dois para jogar juntos.", "The other player has a different game version. Both need to update to play together."))
		return false
	var ft: Array = (foe_hi.get("team", []) as Array).filter(func(c): return Data.CARD.has(str(c)))
	if ft.size() != 3:
		leave()
		return false
	var fh := str(foe_hi.get("hero", ""))
	Game.mode = "net"
	Game.match_cfg = {"net": true, "team": tm.team, "gates": tm.gates, "habs": tm.habs, "hero": me_hi.hero, "ai_team": ft, "ai_gates": foe_hi.get("gates", []), "ai_habs": foe_hi.get("habs", []),
		"ai_hero": fh if fh.begins_with("@") or Data.HERO_MDL.has(fh) else Beast.Avatar.rival_id(), "ai_name": str(foe_hi.get("nick", foe.get("nick", "Rival"))).substr(0, 18),
		"title": Game.L("DUELO ONLINE!", "ONLINE DUEL!"), "seed": (seed ^ int(foe_hi.get("seed", 0))) & 0x3fffffff,
		"first": "p" if is_host else "a", "foe_ball": str(foe_hi.get("ball", "el")), "rt": int(foe_hi.get("tr", foe.get("tr", 0)))}
	Game.goto("arena")
	return true

# ---------- janelas de convite (por cima de qualquer tela) ----------
var _layer: CanvasLayer
var _box: Control

func _ui() -> Control:
	if _layer == null:
		_layer = CanvasLayer.new()
		_layer.layer = 90
		add_child(_layer)
	if _box and is_instance_valid(_box):
		_box.queue_free()
	var dim := ColorRect.new()
	dim.theme = UI.theme()
	dim.color = Color(0.03, 0.02, 0.12, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(dim)
	_box = dim
	return dim

func _panel(dim: Control, title: String) -> VBoxContainer:
	var p := UI.panel(UI.NAVY, UI.YEL, 22)
	p.custom_minimum_size = Vector2(480, 0)
	var v := UI.vbox(12)
	var tl := UI.title(title, 28)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tl)
	p.add_child(UI.margin(v, 18, 14, 18, 12))
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.add_child(p)
	dim.add_child(cc)
	return v

func close_ui() -> void:
	if _box and is_instance_valid(_box):
		_box.queue_free()
	_box = null

## alguém me convidou
func show_invite(inv: Dictionary) -> void:
	var sc := get_tree().current_scene
	if busy or (sc and (sc.scene_file_path.contains("arena") or sc.scene_file_path.contains("story"))):
		return
	Sfx.play("ach")
	var dim := _ui()
	var v := _panel(dim, Game.L("Convite para duelo!", "Duel invite!"))
	var l := UI.label(Game.L("%s (nível %d) chamou você para um Duelo de Portais.", "%s (level %d) challenged you to a Portal Duel.") % [str(inv.nick), int(inv.get("lv", 1))], 18, Color.WHITE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 440
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var h := UI.hbox(10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var ok := UI.button(Game.L("Aceitar", "Accept"), "green", 20)
	var no := UI.button(Game.L("Recusar", "Decline"), "red", 20)
	h.add_child(ok)
	h.add_child(no)
	v.add_child(h)
	var done := [false]
	no.pressed.connect(func():
		done[0] = true
		close_ui()
		answer(str(inv.room), false))
	ok.pressed.connect(func():
		done[0] = true
		ok.disabled = true
		no.disabled = true
		l.text = Game.L("Conectando…", "Connecting…")
		var j := await answer(str(inv.room), true)
		if int(j.get("st", 0)) == 1:
			l.text = Game.L("Trocando os times…", "Exchanging teams…")
			if await start_match(str(inv.room), false, j.get("foe", {"code": inv.code, "nick": inv.nick})):
				close_ui()
				return
		l.text = Game.L("O convite expirou ou o rival saiu.", "The invite expired or the rival left.")
		await get_tree().create_timer(2.0).timeout
		close_ui())
	if Game.arg("autoaccept") != "":
		await get_tree().create_timer(1.0).timeout
		ok.pressed.emit()   # teste automático
	await get_tree().create_timer(30.0).timeout
	if not done[0] and _box == dim:
		close_ui()

## eu convidei alguém: espera a resposta
func send_invite(code: String, nick: String) -> void:
	if busy:
		return
	var dim := _ui()
	var v := _panel(dim, Game.L("Convite enviado", "Invite sent"))
	var l := UI.label(Game.L("Esperando %s aceitar…", "Waiting for %s to accept…") % nick, 18, Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 440
	v.add_child(l)
	var cancel := UI.button(Game.L("Cancelar", "Cancel"), "red", 20)
	cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(cancel)
	var alive := [true]
	var rid := [""]
	cancel.pressed.connect(func():
		alive[0] = false
		if rid[0] != "":
			St.api("/net/bye", {"room": rid[0]})
		close_ui())
	var j := await invite(code)
	if not j.get("ok", false):
		l.text = Game.L("Não deu para convidar agora (sem internet ou muitos convites).", "Couldn't invite now (no internet or too many invites).")
		return
	rid[0] = str(j.room)
	var t0 := Time.get_ticks_msec()
	while alive[0] and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().create_timer(2.0).timeout
		if not alive[0]:
			return
		var st := await invite_status(rid[0])
		if st == 1:
			l.text = Game.L("Aceitou! Trocando os times…", "Accepted! Exchanging teams…")
			cancel.disabled = true
			if await start_match(rid[0], true, j.get("foe", {"code": code, "nick": nick})):
				close_ui()
				return
			l.text = Game.L("A conexão caiu. Tente de novo.", "Connection dropped. Try again.")
			return
		if st >= 2:
			l.text = Game.L("%s recusou o convite.", "%s declined the invite.") % nick
			return
	if alive[0]:
		l.text = Game.L("%s não respondeu.", "%s didn't answer.") % nick
		St.api("/net/bye", {"room": rid[0]})
