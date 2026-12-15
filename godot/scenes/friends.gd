extends Screen
## Amigos: seu código, adicionar por código, quem está online e convite para duelo.

var info := {}          # code -> {nick, lv, tr, on, col}
var code_in: LineEdit
var note: Label
var _t_ref := 0.0

func _title() -> String:
	return Game.L("Amigos", "Friends")

func _ready() -> void:
	p_stage = 0.22
	super._ready()
	show_model(Beast.hero(St.hero(), 2.0), UI.CYAN)
	_reload()

func _process(dt: float) -> void:
	super._process(dt)
	_t_ref += dt
	if _t_ref > 20.0:
		_t_ref = 0.0
		_reload()

func _reload() -> void:
	var codes := Net.friends().map(func(f): return str(f.code))
	if codes.is_empty():
		return
	var l := await Net.who(codes)
	if not is_inside_tree():
		return
	for x in l:
		info[str(x.code)] = x
	# guarda nome e nível novos na lista salva
	var fl := Net.friends()
	var ch := false
	for f in fl:
		var x = info.get(f.code)
		if x and (str(f.get("n", "")) != str(x.nick) or int(f.get("lv", 0)) != int(x.lv)):
			f.n = str(x.nick)
			f.lv = int(x.lv)
			f.col = int(x.col)
			ch = true
	if ch:
		Net.save_friends(fl)
	refresh()

func _build() -> void:
	var v := left_panel(780)
	# meu código + adicionar
	var top := UI.hbox(10)
	var mc := PanelContainer.new()
	mc.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0.3), UI.CYAN, 14, 2))
	var mh := UI.hbox(8)
	mh.add_child(UI.label(Game.L("Seu código:", "Your code:"), 16, Color(1, 1, 1, 0.75)))
	mh.add_child(UI.label(str(St.prof.code), 22, UI.CYAN, "title", 4))
	var cp := UI.button(Game.L("Copiar", "Copy"), "navy", 15)
	cp.pressed.connect(func():
		DisplayServer.clipboard_set(str(St.prof.code))
		Game.toast(Game.L("Código copiado!", "Code copied!")))
	mh.add_child(cp)
	mc.add_child(mh)
	top.add_child(mc)
	v.add_child(top)
	var ah := UI.hbox(8)
	code_in = LineEdit.new()
	code_in.placeholder_text = Game.L("Código do amigo (DH-XXXXXX)", "Friend's code (DH-XXXXXX)")
	code_in.max_length = 9
	code_in.custom_minimum_size = Vector2(320, 48)
	code_in.add_theme_font_size_override("font_size", 18)
	ah.add_child(code_in)
	var ab := UI.button(Game.L("Adicionar", "Add"), "green", 18)
	ab.pressed.connect(_add)
	code_in.text_submitted.connect(func(_t): _add())
	ah.add_child(ab)
	v.add_child(ah)
	note = UI.label("", 15, UI.GOLD)
	v.add_child(note)
	var fl := Net.friends()
	section(v, Game.L("Seus amigos (%d)", "Your friends (%d)") % fl.size())
	var sc := scroll(v)
	var c := UI.vbox(8)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(c)
	if fl.is_empty():
		var e := UI.label(Game.L("Ainda não tem amigos. Mande seu código para alguém e adicione o código dele aqui!", "No friends yet. Send your code to someone and add theirs here!"), 17, Color(1, 1, 1, 0.75))
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		c.add_child(e)
		return
	# online primeiro
	fl.sort_custom(func(a, b): return bool(info.get(a.code, {}).get("on", false)) and not bool(info.get(b.code, {}).get("on", false)))
	for f in fl:
		c.add_child(_row(f))

func _row(f: Dictionary) -> Control:
	var x: Dictionary = info.get(f.code, {})
	var on: bool = x.get("on", false)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0.28), Color(0.4, 1, 0.6, 0.6) if on else Color(1, 1, 1, 0.12), 14, 2))
	var h := UI.hbox(10)
	# avatar: círculo na cor do jogador com a inicial do apelido
	var nm0 := str(x.get("nick", f.get("n", ""))).strip_edges()
	var avc: Color = St.AVC[int(x.get("col", f.get("col", 0))) % St.AVC.size()]
	var av := PanelContainer.new()
	av.add_theme_stylebox_override("panel", UI.box(avc.darkened(0.15), avc.lightened(0.45), 22, 3))
	av.custom_minimum_size = Vector2(44, 44)
	var ini := UI.label(nm0.substr(0, 1).to_upper() if nm0 != "" else "?", 22, Color.WHITE, "title", 4)
	ini.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ini.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	av.add_child(ini)
	h.add_child(av)
	var tv := UI.vbox(0)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(UI.label(str(x.get("nick", f.get("n", "")) if str(x.get("nick", f.get("n", ""))) != "" else f.code), 19, Color.WHITE, "title", 4))
	var sub := "%s · %s %d" % [f.code, Game.L("nível", "level"), int(x.get("lv", f.get("lv", 1)))]
	if x.has("tr"):
		sub += " · %d %s" % [int(x.tr), Game.L("troféus", "trophies")]
	tv.add_child(UI.label(sub, 14, Color(1, 1, 1, 0.65)))
	h.add_child(tv)
	h.add_child(UI.chip(Game.L("Online", "Online") if on else Game.L("Offline", "Offline"), UI.GREEN if on else Color(0.5, 0.55, 0.7), 14))
	var inv := UI.button(Game.L("Desafiar", "Challenge"), "yellow" if on else "navy", 16)
	inv.disabled = not on
	var code: String = f.code
	var nm: String = str(x.get("nick", f.get("n", code)))
	inv.pressed.connect(func(): Net.send_invite(code, nm))
	h.add_child(inv)
	var rm := UI.button("", "red", 16)
	rm.custom_minimum_size = Vector2(44, 44)
	var ri := Icon.make("close", 20)
	ri.set_anchors_preset(Control.PRESET_FULL_RECT)
	rm.add_child(ri)
	rm.tooltip_text = Game.L("Remover", "Remove")
	rm.pressed.connect(func():
		if await confirm(Game.L("Remover amigo?", "Remove friend?"), nm, Game.L("Remover", "Remove")):
			Net.remove_friend(code)
			refresh())
	h.add_child(rm)
	p.add_child(h)
	return p

func _add() -> void:
	var c := code_in.text
	if c.strip_edges() == "":
		return
	note.text = Game.L("Procurando…", "Searching…")
	var e := await Net.add_friend(c)
	if not is_inside_tree():
		return
	if e != "":
		note.text = e
		Sfx.play("deny")
		return
	Sfx.play("ach")
	Game.toast(Game.L("Amigo adicionado!", "Friend added!"))
	_reload()
	refresh()
