extends Screen
## Clã: procurar/criar, membros, chat e desafios entre membros.

const EMB := ["shield", "swords", "star", "bolt", "gem", "trophy", "sphere", "target", "book", "tower", "cards", "palette", "people", "ticket", "box", "bag"]
const COLS := [Color("#ffc92e"), Color("#ff5a6a"), Color("#3fd46b"), Color("#5ef0ff"), Color("#8e5cff"), Color("#ff9d3b"), Color("#ff5c8a"), Color("#e8f0ff")]

var data := {}           # resposta de /clan
var list := []           # resultado da busca
var msgs := []
var after := 0
var loading := true
var err := ""
var q_in: LineEdit
var chat_box: VBoxContainer
var chat_sc: ScrollContainer
var msg_in: LineEdit
var _t := 0.0
var mode := ""           # "" | "create"

func _title() -> String:
	return Game.L("Clã", "Clan")

func _ready() -> void:
	super._ready()
	show_model(null)
	_load()

func _process(dt: float) -> void:
	super._process(dt)
	_t += dt
	if _t > 4.0 and data.get("clan") is Dictionary:
		_t = 0.0
		_poll()

func _load() -> void:
	loading = true
	refresh()
	if St.offline or not await St.reg():
		loading = false
		err = Game.L("Sem conexão com o servidor. O clã precisa de internet.", "No connection to the server. Clans need internet.")
		refresh()
		return
	var j := await St.api("/clan")
	if not is_inside_tree():
		return
	loading = false
	err = "" if j.get("ok", false) else Game.L("Não foi possível carregar o clã.", "Couldn't load the clan.")
	data = j
	msgs = j.get("msgs", []) if j.get("msgs") is Array else []
	after = int(msgs[-1].id) if msgs.size() else 0
	if not (data.get("clan") is Dictionary):
		await _search("")
		return
	refresh()

func _poll() -> void:
	var j := await St.api("/clan/msgs?after=%d" % after)
	if not is_inside_tree() or not j.get("ok", false):
		return
	if j.get("gone", 0):
		_load()
		return
	var nw: Array = j.get("msgs", [])
	var dl: Array = j.get("del", [])
	if nw.is_empty() and dl.is_empty():
		return
	for m in nw:
		after = maxi(after, int(m.id))
		msgs.append(m)
	msgs = msgs.filter(func(m): return not dl.has(int(m.id)))
	if msgs.size() > 80:
		msgs = msgs.slice(msgs.size() - 80)
	if nw.size():
		Sfx.play("tick")
	_fill_chat()

func _search(q: String) -> void:
	var j := await St.api("/clans?q=" + q.uri_encode())
	if not is_inside_tree():
		return
	list = j.get("clans", []) if j.get("ok", false) else []
	refresh()

func _build() -> void:
	var v := left_panel(980)
	if loading:
		v.add_child(UI.label(Game.L("Carregando…", "Loading…"), 20, Color.WHITE))
		return
	if err != "":
		var l := UI.label(err, 18, UI.GOLD)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
		var rb := UI.button(Game.L("Tentar de novo", "Try again"), "yellow", 18)
		rb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		rb.pressed.connect(_load)
		v.add_child(rb)
		return
	if data.get("clan") is Dictionary:
		_my_clan(v)
	elif mode == "create":
		_create(v)
	else:
		_browse(v)

# ---------- sem clã ----------
func _browse(v: VBoxContainer) -> void:
	var h := UI.hbox(8)
	q_in = LineEdit.new()
	q_in.placeholder_text = Game.L("Procurar clã pelo nome", "Search clan by name")
	q_in.custom_minimum_size = Vector2(360, 48)
	q_in.add_theme_font_size_override("font_size", 18)
	q_in.text_submitted.connect(func(t2): _search(t2))
	h.add_child(q_in)
	var sb := UI.button(Game.L("Procurar", "Search"), "blue", 18)
	sb.pressed.connect(func(): _search(q_in.text))
	h.add_child(sb)
	var cb := UI.button(Game.L("Criar clã", "Create clan"), "yellow", 18)
	cb.pressed.connect(func():
		mode = "create"
		refresh())
	h.add_child(cb)
	v.add_child(h)
	section(v, Game.L("Clãs", "Clans"))
	var sc := scroll(v)
	var c := UI.vbox(8)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(c)
	if list.is_empty():
		c.add_child(UI.label(Game.L("Nenhum clã encontrado. Que tal criar o seu?", "No clans found. How about creating yours?"), 17, Color(1, 1, 1, 0.75)))
	for k in list:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0.28), Color(1, 1, 1, 0.14), 14, 2))
		var r := UI.hbox(10)
		r.add_child(_emblem(int(k.get("emb", 0)), int(k.get("col", 0)), 46))
		var tv := UI.vbox(0)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_child(UI.label("%s [%s]" % [str(k.name), str(k.get("tag", ""))], 19, Color.WHITE, "title", 4))
		tv.add_child(UI.label("%d/30 %s · %d %s%s" % [int(k.get("n", 0)), Game.L("membros", "members"), int(k.get("tr", 0)), Game.L("troféus", "trophies"), (" · " + str(k.descr)) if str(k.get("descr", "")) != "" else ""], 14, Color(1, 1, 1, 0.65)))
		r.add_child(tv)
		var jb := UI.button(Game.L("Entrar", "Join"), "green", 16)
		jb.disabled = int(k.get("n", 0)) >= 30
		var id := str(k.id)
		jb.pressed.connect(func():
			jb.disabled = true
			var j := await St.api("/clan/join", {"id": id})
			if j.get("ok", false):
				Sfx.play("ach")
				_load()
			else:
				jb.disabled = false
				alert(Game.L("Não deu", "Couldn't join"), _err(str(j.get("e", "")))))
		r.add_child(jb)
		p.add_child(r)
		c.add_child(p)

func _create(v: VBoxContainer) -> void:
	var f := {"emb": 0, "col": 0}
	var nm := LineEdit.new()
	nm.placeholder_text = Game.L("Nome do clã (3 a 20 letras)", "Clan name (3 to 20 letters)")
	nm.max_length = 20
	nm.custom_minimum_size = Vector2(420, 48)
	nm.add_theme_font_size_override("font_size", 18)
	v.add_child(nm)
	var tg := LineEdit.new()
	tg.placeholder_text = Game.L("Sigla (2 a 4 letras/números)", "Tag (2 to 4 letters/numbers)")
	tg.max_length = 4
	tg.custom_minimum_size = Vector2(260, 48)
	tg.add_theme_font_size_override("font_size", 18)
	v.add_child(tg)
	var ds := LineEdit.new()
	ds.placeholder_text = Game.L("Descrição (opcional)", "Description (optional)")
	ds.max_length = 100
	ds.custom_minimum_size = Vector2(600, 48)
	ds.add_theme_font_size_override("font_size", 16)
	v.add_child(ds)
	section(v, Game.L("Emblema e cor", "Emblem and color"))
	var eg := GridContainer.new()
	eg.columns = 8
	eg.add_theme_constant_override("h_separation", 6)
	eg.add_theme_constant_override("v_separation", 6)
	v.add_child(eg)
	var cg := UI.hbox(6)
	v.add_child(cg)
	var paint := func(): pass
	paint = func():
		for ch in eg.get_children():
			ch.queue_free()
		for ch in cg.get_children():
			ch.queue_free()
		for i in EMB.size():
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(54, 54)
			var sel: bool = f.emb == i
			for k in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(k, UI.box(Color("#1a2266"), UI.YEL if sel else Color(1, 1, 1, 0.2), 10, 3 if sel else 1))
			var ic := Icon.make(EMB[i], 30, COLS[f.col])
			ic.set_anchors_preset(Control.PRESET_FULL_RECT)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(ic)
			var ii := i
			b.pressed.connect(func():
				f.emb = ii
				paint.call())
			eg.add_child(b)
		for i in COLS.size():
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(44, 44)
			for k in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(k, UI.box(COLS[i], Color.WHITE if f.col == i else Color(0, 0, 0, 0), 22, 3))
			var ii := i
			b.pressed.connect(func():
				f.col = ii
				paint.call())
			cg.add_child(b)
	paint.call()
	var bh := UI.hbox(10)
	var ok := UI.button(Game.L("Criar", "Create"), "yellow", 20)
	ok.pressed.connect(func():
		ok.disabled = true
		var j := await St.api("/clan/create", {"name": nm.text.strip_edges(), "tag": tg.text.strip_edges().to_upper(), "descr": ds.text.strip_edges(), "emb": f.emb, "col": f.col})
		if j.get("ok", false):
			Sfx.play("cheer")
			mode = ""
			_load()
		else:
			ok.disabled = false
			alert(Game.L("Não deu para criar", "Couldn't create"), _err(str(j.get("e", "")))))
	bh.add_child(ok)
	var bk := UI.button(Game.L("Voltar", "Back"), "navy", 20)
	bk.pressed.connect(func():
		mode = ""
		refresh())
	bh.add_child(bk)
	v.add_child(bh)

# ---------- meu clã ----------
func _my_clan(v: VBoxContainer) -> void:
	var C: Dictionary = data.clan
	var mem: Array = data.get("members", [])
	var lead: bool = str(C.get("owner", "")) == str(St.prof.code)
	var hd := UI.hbox(12)
	hd.add_child(_emblem(int(C.get("emb", 0)), int(C.get("col", 0)), 64))
	var tv := UI.vbox(0)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(UI.label("%s [%s]" % [str(C.name), str(C.get("tag", ""))], 28, Color.WHITE, "title", 5))
	tv.add_child(UI.label("%d/30 %s · %d %s%s" % [mem.size(), Game.L("membros", "members"), int(C.get("tr", 0)), Game.L("troféus", "trophies"), (" · " + str(C.descr)) if str(C.get("descr", "")) != "" else ""], 15, Color(1, 1, 1, 0.7)))
	hd.add_child(tv)
	var lv := UI.button(Game.L("Sair do clã", "Leave clan"), "red", 16)
	lv.pressed.connect(func():
		if await confirm(Game.L("Sair do clã?", "Leave the clan?"), Game.L("Você pode entrar de novo depois, se tiver vaga.", "You can join again later if there's room."), Game.L("Sair", "Leave")):
			await St.api("/clan/leave", {})
			data = {}
			_load())
	hd.add_child(lv)
	v.add_child(hd)
	var cols := UI.hbox(14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(cols)
	# membros
	var mv := UI.vbox(6)
	mv.custom_minimum_size.x = 400
	cols.add_child(mv)
	section(mv, Game.L("Membros", "Members"))
	var ms := scroll(mv)
	var mc := UI.vbox(6)
	mc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ms.add_child(mc)
	for m in mem:
		var r := UI.hbox(6)
		var dot := ColorRect.new()
		dot.color = UI.GREEN if m.get("on", false) else Color(0.45, 0.5, 0.65)
		dot.custom_minimum_size = Vector2(10, 10)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(dot)
		var nl := UI.label("%s%s" % [str(m.nick), "  ★" if m.code == C.get("owner") else ""], 16, UI.GOLD if m.code == C.get("owner") else Color.WHITE, "title", 3)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.clip_text = true
		r.add_child(nl)
		r.add_child(UI.label("%d" % int(m.get("tr", 0)), 14, UI.GOLD))
		if m.code != St.prof.code:
			var code := str(m.code)
			var nick := str(m.nick)
			if m.get("on", false):
				var db := UI.button(Game.L("Duelo", "Duel"), "yellow", 14)
				db.pressed.connect(func(): Net.send_invite(code, nick))
				r.add_child(db)
			if lead:
				var kb := UI.button(Game.L("Tirar", "Kick"), "red", 14)
				kb.pressed.connect(func():
					if await confirm(Game.L("Remover do clã?", "Remove from clan?"), nick, Game.L("Remover", "Remove")):
						await St.api("/clan/kick", {"code": code})
						_load())
				r.add_child(kb)
		mc.add_child(r)
	# chat
	var cv := UI.vbox(6)
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(cv)
	section(cv, Game.L("Chat do clã", "Clan chat"))
	chat_sc = scroll(cv)
	chat_box = UI.vbox(4)
	chat_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chat_sc.add_child(chat_box)
	var ih := UI.hbox(6)
	msg_in = LineEdit.new()
	msg_in.placeholder_text = Game.L("Escreva uma mensagem…", "Write a message…")
	msg_in.max_length = 200
	msg_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	msg_in.custom_minimum_size.y = 46
	msg_in.add_theme_font_size_override("font_size", 16)
	msg_in.text_submitted.connect(func(_t2): _send())
	ih.add_child(msg_in)
	var sb := UI.button(Game.L("Enviar", "Send"), "green", 16)
	sb.pressed.connect(_send)
	ih.add_child(sb)
	cv.add_child(ih)
	_fill_chat()

func _fill_chat() -> void:
	if chat_box == null or not is_instance_valid(chat_box):
		return
	for ch in chat_box.get_children():
		ch.queue_free()
	for m in msgs:
		var k := str(m.get("k", "txt"))
		var l: Label
		if k == "sys":
			l = UI.label("· " + str(m.t), 14, Color(1, 1, 1, 0.55))
		elif k == "duel":
			l = UI.label("%s %s" % [str(m.nick), Game.L("chamou alguém para um duelo!", "challenged someone to a duel!")], 14, UI.GOLD)
		else:
			var mine := str(m.get("code", "")) == str(St.prof.code)
			l = UI.label("%s: %s" % [str(m.nick), str(m.t)], 16, UI.CYAN if mine else Color.WHITE)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		chat_box.add_child(l)
	await get_tree().process_frame
	if is_instance_valid(chat_sc):
		chat_sc.scroll_vertical = int(chat_sc.get_v_scroll_bar().max_value)

func _send() -> void:
	var tx := msg_in.text.strip_edges()
	if tx == "":
		return
	msg_in.text = ""
	var j := await St.api("/clan/msg", {"k": "txt", "t": tx})
	if not j.get("ok", false):
		Game.toast(_err(str(j.get("e", ""))))
		msg_in.text = tx
		return
	_poll()

func _emblem(e: int, c: int, s: float) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color("#0d1240"), COLS[c % COLS.size()], int(s / 4), 3))
	p.custom_minimum_size = Vector2(s, s)
	var ic := Icon.make(EMB[e % EMB.size()], s * 0.6, COLS[c % COLS.size()])
	p.add_child(ic)
	return p

func _err(e: String) -> String:
	return {"nome": Game.L("Nome inválido (3 a 20 letras ou números).", "Invalid name (3 to 20 letters or numbers)."),
		"sigla": Game.L("Sigla inválida (2 a 4 letras ou números).", "Invalid tag (2 to 4 letters or numbers)."),
		"palavra": Game.L("Tem uma palavra proibida.", "It contains a forbidden word."),
		"nome-em-uso": Game.L("Já existe um clã com esse nome.", "A clan with that name already exists."),
		"limite": Game.L("Muitas tentativas. Espere um pouco.", "Too many tries. Wait a bit."),
		"cheio": Game.L("Esse clã está cheio.", "This clan is full."),
		"sem-cla": Game.L("Esse clã não existe mais.", "That clan no longer exists."),
		"ja-tem": Game.L("Você já está num clã.", "You're already in a clan."),
		"rapido": Game.L("Calma! Espere um segundo entre mensagens.", "Easy! Wait a second between messages."),
		"vazio": Game.L("Mensagem vazia.", "Empty message.")}.get(e, Game.L("Sem conexão com o servidor.", "No connection to the server."))
