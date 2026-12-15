extends Screen
## Coleção: criaturas (nível por cópias, skins), personagem (aparência e skins), equipamentos e armas.

const CATS := [["cri", "Criaturas", "Creatures"], ["av", "Personagem", "Character"], ["eq", "Equipamentos", "Gear"], ["w", "Armas", "Weapons"]]
var cat := 0
var sel := ""
var _pv: VBoxContainer
var info: VBoxContainer

func _title() -> String:
	return Game.L("Coleção", "Collection")

func _ready() -> void:
	var c := str(Game.nav.get("cat", Game.arg("cat")))
	Game.nav = {}
	for i in CATS.size():
		if CATS[i][0] == c:
			cat = i
	p_stage = 0.3
	super._ready()

func _ids() -> Array:
	var k: String = CATS[cat][0]
	var out := []
	if k == "cri":
		out = Data.creatures()
	elif k == "av":
		out = ["me"]
	elif k == "eq":
		for id in St.RTY:
			if id.begins_with("g"):
				out.append(id)
	else:
		for w in Data.RAW.WEAP:
			out.append(w.id)
	var ro := {"c": 0, "r": 1, "e": 2, "l": 3}
	out.sort_custom(func(a, b):
		var oa: int = 0 if St.owned(a) and St.copies(a) > 0 else 1
		var ob: int = 0 if St.owned(b) and St.copies(b) > 0 else 1
		if oa != ob:
			return oa < ob
		if ro[St.rty(a)] != ro[St.rty(b)]:
			return ro[St.rty(a)] > ro[St.rty(b)]
		return a.naturalnocasecmp_to(b) < 0)
	return out

func _build() -> void:
	var v := left_panel(700)
	_pv = v
	var names := []
	for c in CATS:
		names.append(Game.L(c[1], c[2]))
	tabs(v, names, cat, func(i):
		cat = i
		sel = ""
		refresh())
	if CATS[cat][0] == "av":
		_char(v)
		return
	var ids := _ids()
	var have := 0
	for id in ids:
		if St.copies(id) > 0:
			have += 1
	var hl := UI.label(Game.L("Você tem %d de %d", "You own %d of %d") % [have, ids.size()], 16, Color(1, 1, 1, 0.75))
	v.add_child(hl)
	var sc := scroll(v)
	var g := grid(sc, 6, 10)
	if sel == "" or not ids.has(sel):
		sel = St.hero() if CATS[cat][0] == "av" else ids[0]
	for id in ids:
		var own := St.copies(id) > 0
		var sub := ""
		if own and St.is_cri(id):
			sub = Game.L("Nível %d", "Level %d") % St.card_lv(id)
		elif CATS[cat][0] == "av" and id == St.hero():
			sub = Game.L("Em uso", "In use")
		var b := item_card(id, 104 if not Game.portrait else floorf((pw(700) - 78) / 6.0), id == sel, not own, sub)
		var cid: String = id
		b.pressed.connect(func():
			sel = cid
			refresh())
		g.add_child(b)
	_info()

func _info() -> void:
	var p := PanelContainer.new()
	var s := UI.box(Color(0.06, 0.06, 0.24, 0.88), Color(1, 1, 1, 0.16), 18, 2)
	s.set_content_margin_all(14)
	p.add_theme_stylebox_override("panel", s)
	if Game.portrait and _pv:
		s.bg_color = Color(1, 1, 1, 0.05)
		s.set_content_margin_all(10)
		_pv.add_child(p)
		_pv.move_child(p, _pv.get_child_count() - 2)
	else:
		p.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		p.offset_left = -520
		p.offset_right = -16
		p.offset_bottom = -16
		p.grow_vertical = Control.GROW_DIRECTION_BEGIN
		body.add_child(p)
	info = UI.vbox(8)
	p.add_child(info)
	var id := sel
	var r: String = St.rty(id)
	var own := St.copies(id) > 0
	var h := UI.hbox(10)
	h.add_child(UI.label(str(St.prof.nick) if id == "me" else St.item_name(id), 24, Color.WHITE, "title", 5))
	if id != "me":
		h.add_child(UI.chip(St.L(St.RAR[r].n), St.RAR[r].c, 14))
	info.add_child(h)
	match CATS[cat][0]:
		"cri":
			_cri_info(id, own)
		"av":
			_hero_info(id, own)
		_:
			_gear_info(id, own)

func _bar(txt: String, val: float, mx: float, c: Color) -> HBoxContainer:
	var h := UI.hbox(8)
	var l := UI.label(txt, 15, Color(1, 1, 1, 0.85))
	l.custom_minimum_size.x = 120
	h.add_child(l)
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(300, 14)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.show_percentage = false
	b.max_value = mx
	b.value = val
	b.add_theme_stylebox_override("background", UI.box(Color(0, 0, 0, 0.35), Color(0, 0, 0, 0), 7))
	b.add_theme_stylebox_override("fill", UI.box(c, Color(0, 0, 0, 0), 7))
	h.add_child(b)
	return h

func _cri_info(id: String, own: bool) -> void:
	show_model(Beast.creature(id, 1.3), Data.el_color(id))
	var eh := UI.hbox(6)
	for e in Data.els(id):
		eh.add_child(UI.el_icon(e, 20))
		eh.add_child(UI.label(Data.eln(e), 15, Data.ELC[e]))
	eh.add_child(UI.label("· " + Data.trn(Data.tribe(id)), 15, Data.TRC.get(Data.tribe(id), Color.WHITE)))
	eh.add_child(UI.label("· " + Game.L("Poder ", "Power ") + str(Data.gpow(id)), 15, UI.GOLD))
	info.add_child(eh)
	var st := Data.bstats(id)
	for k in ["vel", "def", "ctl", "res", "pre"]:
		info.add_child(_bar(St.L(Data.STAT_N[k]), st[k], 5, UI.CYAN))
	if own:
		var lp := St.lv_prog(id)
		var lt := Game.L("Nível %d — máximo!", "Level %d — max!") % lp.l if lp.max else Game.L("Nível %d · %d/%d cópias para o próximo", "Level %d · %d/%d copies to next") % [lp.l, lp.cur, lp.need]
		info.add_child(_bar(lt, lp.cur, lp.need, UI.GOLD))
	else:
		info.add_child(UI.label(Game.L("Ainda não é sua — ganhe em caixas e no Passe. (No Campo de Portais você já pode usar todas.)", "Not yours yet — get it from boxes and the Pass. (You can already use all of them on the Portal Field.)"), 14, Color(1, 1, 1, 0.7)))
	# skins
	info.add_child(UI.label(Game.L("Skins", "Skins"), 18, UI.GOLD, "title", 4))
	var sh := HFlowContainer.new()
	sh.add_theme_constant_override("h_separation", 6)
	sh.add_theme_constant_override("v_separation", 6)
	var cur := St.cos_sk(id)
	var list: Array = [""]
	for sk in St.SKINS:
		list.append(sk.id)
	for m in St.MYK:
		if St.cos.cown.has(id + ":" + m):
			list.append(m)
	for sk in list:
		var ok: bool = sk == "" or St.sk_ok(id, sk)
		var nm: String = Game.L("Normal", "Default") if sk == "" else St.skin_name(sk)
		var b := UI.button(nm, ("yellow" if sk == cur else "blue") if ok else "gray", 15)
		b.custom_minimum_size = Vector2(0, 36)
		var skid: String = sk
		if ok:
			b.pressed.connect(func():
				St.set_skin(id, skid)
				refresh())
		else:
			var q: Dictionary = {}
			for S in St.SKINS:
				if S.id == sk:
					q = S.q
			b.tooltip_text = Game.L("Libera com: ", "Unlock: ") + St.cos_req(q, id)
			b.pressed.connect(func():
				show_model(Beast.creature(id, 1.3, skid), Forge.SKIN[skid].e)
				Game.toast(nm + " — " + Game.L("libera com: ", "unlock: ") + St.cos_req(q, id)))
		sh.add_child(b)
	info.add_child(sh)

func _char(v: VBoxContainer) -> void:
	sel = "me"
	var h := UI.hbox(16)
	var pf := PanelContainer.new()
	var ps := UI.box(Color("#1a2266"), UI.CYAN, 14, 3)
	ps.set_content_margin_all(0)
	pf.add_theme_stylebox_override("panel", ps)
	pf.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	pf.add_child(UI.tex_rect(Data.hero_portrait("me"), 150, 150))
	h.add_child(pf)
	var rv := UI.vbox(8)
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_child(UI.label(str(St.prof.nick), 26, Color.WHITE, "title", 5))
	var eb := UI.button(Game.L("Editar personagem", "Edit character"), "green", 20)
	eb.custom_minimum_size = Vector2(240, 54)
	eb.pressed.connect(func():
		Game.nav = {"back": "collection"}
		Game.goto("creator"))
	rv.add_child(eb)
	h.add_child(rv)
	v.add_child(h)
	_info()

func _hero_info(id: String, _own: bool) -> void:
	show_model(Beast.hero(id, 1.8), UI.CYAN)
	info.add_child(UI.label(Game.L("Skins", "Skins"), 18, UI.GOLD, "title", 4))
	var sh := HFlowContainer.new()
	sh.add_theme_constant_override("h_separation", 6)
	sh.add_theme_constant_override("v_separation", 6)
	var cur := St.hs_cur(id)
	var list: Array = [""]
	for sk in St.HSK + St.MYK + ["fundador"]:
		if St.hs_own(id, sk):
			list.append(sk)
	for sk in list:
		var nm: String = Game.L("Normal", "Default") if sk == "" else St.skin_name(sk)
		var b := UI.button(nm, "yellow" if sk == cur else "blue", 15)
		b.custom_minimum_size = Vector2(0, 36)
		var skid: String = sk
		b.pressed.connect(func():
			St.set_hskin(id, skid)
			refresh())
		sh.add_child(b)
	if list.size() == 1:
		var l := UI.label(Game.L("Compre skins na Loja ou ganhe no Passe Premium.", "Buy skins in the Shop or earn them in the Premium Pass."), 14, Color(1, 1, 1, 0.7))
		sh.add_child(l)
	info.add_child(sh)

func _gear_info(id: String, own: bool) -> void:
	show_model(null)
	var d := ""
	if Data.CARD.has(id):
		var fx: Dictionary = Data.CARD[id].get("fx", {})
		var parts := []
		for k in fx:
			parts.append("%s %+d" % [{"atk": Game.L("Ataque", "Attack"), "armor": Game.L("Armadura", "Armor"), "e": Game.L("Energia", "Energy"), "vel": Game.L("Velocidade", "Speed"), "spl": Game.L("Magia", "Spell"), "heal": Game.L("Cura", "Heal")}.get(k, k), int(fx[k])])
		d = ", ".join(parts)
	else:
		for w in Data.RAW.WEAP:
			if w.id == id:
				d = str(w.get("d", ""))
	var l := UI.label(d, 16, Color(1, 1, 1, 0.9))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 480
	info.add_child(l)
	info.add_child(UI.label((Game.L("Você tem este item.", "You own this item.") if own else Game.L("Ganhe em caixas. Itens repetidos viram cópias para as suas criaturas.", "Get it from boxes. Duplicates become copies for your creatures.")), 14, Color(1, 1, 1, 0.7)))
