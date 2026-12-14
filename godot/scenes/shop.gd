extends Screen
## Loja: baús do dia, skins (duelistas e criaturas), Passe Premium e pacotes de cristais.

var tab := 0
var focus_cid := ""
var busy := false

func _title() -> String:
	return Game.L("Loja", "Shop")

func _ready() -> void:
	tab = int(Game.nav.get("tab", Game.arg("tab", "0")))
	Game.nav = {}
	super._ready()

func _build() -> void:
	St.shop_daily()
	var v := left_panel(740)
	tabs(v, [Game.L("Ofertas", "Deals"), Game.L("Duelistas", "Duelists"), Game.L("Criaturas", "Creatures"), Game.L("Cristais", "Crystals")], tab, func(i):
		tab = i
		refresh())
	var sc := scroll(v)
	var c := UI.vbox(12)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(c)
	if tab == 0 and shown == null:
		_view_hero(St.hero(), St.hs_cur(St.hero()))
	match tab:
		0: _deals(c)
		1: _heroes(c)
		2: _creatures(c)
		3: _crystals(c)

func _row(parent: Control, pic: Control, title: String, sub: String, k: String, accent: Color = UI.CYAN, on_view: Callable = Callable()) -> void:
	var it := St.item_of(k)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0.28), accent, 14, 2))
	var h := UI.hbox(12)
	if pic:
		h.add_child(pic)
	var tv := UI.vbox(2)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(UI.label(title, 19, Color.WHITE, "title", 4))
	var sl := UI.label(sub, 14, Color(1, 1, 1, 0.72))
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(sl)
	if it.has("p0"):
		tv.add_child(UI.label(Game.L("De %d por %d!", "Was %d, now %d!") % [int(it.p0), int(it.p)], 14, UI.GOLD, "title", 3))
	h.add_child(tv)
	if on_view.is_valid():
		var vb := UI.button(Game.L("Ver", "View"), "blue", 17)
		vb.custom_minimum_size = Vector2(70, 44)
		vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		vb.pressed.connect(on_view)
		h.add_child(vb)
	if it.get("owned", false):
		var ol := UI.label(Game.L("Comprado", "Owned"), 17, Color("#7dffa8"), "title", 4)
		ol.custom_minimum_size.x = 130
		ol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ol)
	else:
		var b := price_btn(int(it.p), "green" if int(St.cr.n) >= int(it.p) else "gray")
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func(): _buy(k, it))
		h.add_child(b)
	p.add_child(UI.margin(h, 10, 8, 10, 8))
	parent.add_child(p)

func _buy(k: String, it: Dictionary) -> void:
	if busy:
		return
	if int(St.cr.n) < int(it.p):
		if await confirm(Game.L("Cristais insuficientes", "Not enough crystals"), Game.L("Faltam %d cristais. Quer ver os pacotes de cristais?", "You need %d more crystals. See crystal packs?") % (int(it.p) - int(St.cr.n)), Game.L("Ver pacotes", "See packs")):
			tab = 3
			refresh()
		return
	if not await confirm(Game.L("Confirmar compra", "Confirm purchase"), "%s\n%s" % [it.n, Game.L("por %d cristais?", "for %d crystals?") % int(it.p)], Game.L("Comprar", "Buy")):
		return
	busy = true
	var e := await St.buy(k)
	busy = false
	if e != "":
		alert(Game.L("Não foi possível", "Couldn't buy"), buy_err(e))
		return
	Sfx.play("coin")
	Sfx.play("ach")
	if k.begins_with("ch:"):
		Game.toast(Game.L("Baú comprado! Abra em Caixas.", "Chest bought! Open it in Boxes."))
	else:
		Game.toast(Game.L("Compra feita! Já está equipado.", "Purchased! It's equipped."))
	refresh()

func _pic(id: String, s: float = 64) -> Control:
	var tx: Texture2D = Data.hero_portrait(id) if Data.HERO_MDL.has(id) else Data.portrait(id)
	var p := PanelContainer.new()
	var ps := UI.box(Color("#1a2266"), Color(1, 1, 1, 0.2), 10, 1)
	ps.set_content_margin_all(0)
	p.add_theme_stylebox_override("panel", ps)
	p.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	p.add_child(UI.tex_rect(tx, s, s))
	return p

# ---------- ofertas ----------
func _deals(c: VBoxContainer) -> void:
	section(c, Game.L("Baús do dia — você já vê o que vem dentro", "Daily chests — see what's inside"))
	var gh := UI.hbox(10)
	for tp in ["comum", "rara", "lendaria"]:
		var k: String = "ch:" + tp
		var it := St.item_of(k)
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0.28), St.BOX[tp].c, 14, 2))
		var v := UI.vbox(6)
		var tl := UI.label(St.L(St.BOX[tp].n), 18, St.BOX[tp].c.lightened(0.35), "title", 4)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(tl)
		var im := UI.tex_rect(load("res://assets/img/bx-%s.webp" % tp), 110, 90)
		im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		v.add_child(im)
		var ih := HFlowContainer.new()
		ih.alignment = FlowContainer.ALIGNMENT_CENTER
		ih.add_theme_constant_override("h_separation", 4)
		for x in St.shop.of[tp]:
			var q := _pic(x.id, 40)
			(q.get_theme_stylebox("panel") as StyleBoxFlat).border_color = St.RAR[x.r].c
			(q.get_theme_stylebox("panel") as StyleBoxFlat).set_border_width_all(2)
			q.tooltip_text = St.item_name(x.id)
			ih.add_child(q)
		v.add_child(ih)
		if it.owned:
			var ol := UI.label(Game.L("Comprado", "Bought"), 17, Color("#7dffa8"), "title", 4)
			ol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(ol)
		else:
			var b := price_btn(int(it.p), "green" if int(St.cr.n) >= int(it.p) else "gray")
			b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			b.pressed.connect(func(): _buy(k, it))
			v.add_child(b)
		p.add_child(UI.margin(v, 8, 8, 8, 8))
		gh.add_child(p)
	c.add_child(gh)
	var ds = St.shop.get("ds")
	if ds is String and ds != "":
		section(c, Game.L("Skin do dia · 30% off", "Skin of the day · 30% off"), Color("#7dffa8"))
		var q: PackedStringArray = ds.split(":")
		_row(c, _pic(q[0]), St.item_of("hs:" + ds).n, Game.L("Skin de duelista — só hoje com desconto", "Duelist skin — discounted today only"), "hs:" + ds, Color("#7dffa8"), func(): _view_hero(q[0], q[1]))
	var wm := St.week_myth()
	var M: Dictionary = {}
	for m in Data.RAW.MYTH:
		if m.id == wm:
			M = m
	section(c, Game.L("Mítica da semana · 25% off", "Mythic of the week · 25% off"), Color("#ff4fd8"))
	var hid := St.hero()
	_row(c, _pic(hid), St.item_of("hs:%s:%s" % [hid, wm]).n, str(M.get("d", "")), "hs:%s:%s" % [hid, wm], Color("#ff4fd8"), func(): _view_hero(hid, wm))
	var lead: String = St.team().team[0]
	_row(c, _pic(lead), St.item_of("cs:%s:%s" % [lead, wm]).n, str(M.get("d", "")), "cs:%s:%s" % [lead, wm], Color("#ff4fd8"), func(): _view_cri(lead, wm))
	section(c, "Passe Premium", UI.GOLD)
	var pr := Icon.make("ticket", 54, UI.GOLD)
	_row(c, pr, "Passe Premium · " + St.L(St.SEASON.n), Game.L("Libera a trilha premium: skins de duelista, caixas raras e lendárias e cristais.", "Unlocks the premium track: duelist skins, rare and legendary boxes and crystals."), "pr", UI.GOLD)

func _view_hero(av: String, sk: String) -> void:
	show_model(Beast.hero(av, 1.8, sk), Forge.SKIN.get(sk, {}).get("e", UI.CYAN))

func _view_cri(cid: String, sk: String) -> void:
	show_model(Beast.creature(cid, 1.6, sk), Forge.SKIN.get(sk, {}).get("e", UI.CYAN))

# ---------- duelistas ----------
func _heroes(c: VBoxContainer) -> void:
	for a in Data.AVS:
		var av: String = a.id
		if not St.owned(av) or St.copies(av) == 0:
			continue
		section(c, St.item_name(av), UI.CYAN)
		for sk in St.HSK + [St.week_myth()]:
			var k := "hs:%s:%s" % [av, sk]
			var skid: String = sk
			_row(c, _pic(av, 56), St.skin_name(sk), St.L(St.RAR[St.skin_r(sk)].n), k, St.RAR[St.skin_r(sk)].c, func(): _view_hero(av, skid))
	if shown == null:
		_view_hero(St.hero(), "")

# ---------- criaturas ----------
func _creatures(c: VBoxContainer) -> void:
	if focus_cid == "":
		focus_cid = St.team().team[0]
	var l := UI.label(Game.L("Escolha a criatura:", "Pick a creature:"), 16, Color(1, 1, 1, 0.8))
	c.add_child(l)
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", 6)
	fl.add_theme_constant_override("v_separation", 6)
	for cid in Data.creatures():
		if St.copies(cid) == 0:
			continue
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(60, 60)
		var bs := UI.box(Color("#1a2266"), Color.WHITE if cid == focus_cid else Color(1, 1, 1, 0.2), 10, 3 if cid == focus_cid else 1)
		bs.set_content_margin_all(0)
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, bs)
		var tr := UI.tex_rect(Data.portrait(cid), 54, 54)
		tr.position = Vector2(3, 3)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tr)
		var id: String = cid
		b.pressed.connect(func():
			focus_cid = id
			refresh()
			_view_cri(id, ""))
		fl.add_child(b)
	c.add_child(fl)
	section(c, Game.L("Skins míticas de ", "Mythic skins for ") + Data.cname(focus_cid), Color("#ff4fd8"))
	for m in Data.RAW.MYTH:
		var k := "cs:%s:%s" % [focus_cid, m.id]
		var skid: String = m.id
		var sw := ColorRect.new()
		sw.color = Color(m.c)
		sw.custom_minimum_size = Vector2(48, 48)
		_row(c, sw, str(m.n), str(m.d), k, Color(m.c), func(): _view_cri(focus_cid, skid))
	if shown == null:
		_view_cri(focus_cid, "")

# ---------- cristais ----------
func _crystals(c: VBoxContainer) -> void:
	show_model(null)
	var fp := int(St.cr.get("fp", 0)) == 0
	if fp:
		var bl := UI.label(Game.L("Primeira compra: cristais em DOBRO!", "First purchase: DOUBLE crystals!"), 20, Color("#7dffa8"), "title", 5)
		c.add_child(bl)
	var g := grid(c, 2, 12)
	for P in St.PACKS:
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0.3), UI.CYAN, 16, 2))
		var v := UI.vbox(6)
		if P.tag != "":
			v.add_child(UI.chip(P.tag, UI.GOLD, 13))
		var h := UI.hbox(8)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		for i in int(P.lv):
			h.add_child(Icon.make("gem", 34 + i * 6, UI.CYAN))
		v.add_child(h)
		var tot: int = int(P.cr) + int(P.b)
		var nl := UI.label("%d" % (tot * (2 if fp else 1)), 30, Color.WHITE, "title", 6)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(nl)
		var sub := Game.L("cristais", "crystals")
		if int(P.b) > 0:
			sub += " (%d + %d bônus)" % [int(P.cr), int(P.b)]
		var sl := UI.label(sub, 14, Color(1, 1, 1, 0.7))
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(sl)
		var b := price_btn(0, "yellow", "R$ " + str(P.p))
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var pid: String = P.id
		b.pressed.connect(func(): _pay(pid))
		v.add_child(b)
		p.add_child(UI.margin(v, 10, 10, 10, 10))
		g.add_child(p)
	var info := UI.label(Game.L("O pagamento abre no navegador (Mercado Pago: Pix ou cartão). Quando for aprovado, os cristais chegam sozinhos.", "Payment opens in your browser (Mercado Pago). Once approved, crystals arrive automatically."), 14, Color(1, 1, 1, 0.7))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.add_child(info)
	var chk := UI.button(Game.L("Já paguei — verificar", "I already paid — check"), "blue", 18)
	chk.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	chk.pressed.connect(func():
		chk.disabled = true
		await St.cr_claim(true)
		if is_instance_valid(chk):
			chk.disabled = false)
	c.add_child(chk)

func _pay(pack: String) -> void:
	if busy:
		return
	busy = true
	Game.toast(Game.L("Abrindo o pagamento...", "Opening payment..."))
	var e := await St.cr_buy(pack)
	busy = false
	if e != "":
		alert(Game.L("Não foi possível", "Couldn't start payment"), buy_err(e))
	else:
		alert(Game.L("Pagamento aberto", "Payment opened"), Game.L("Termine o pagamento no navegador. Os cristais aparecem aqui assim que for aprovado.", "Finish paying in your browser. Crystals show up here once approved."))
