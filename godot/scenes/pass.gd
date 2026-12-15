extends Screen
## Passe de Batalha: missões diárias, trilha grátis e trilha Premium (30 níveis).

var busy := false
var track_scroll := 0

func _title() -> String:
	return Game.L("Passe de Batalha", "Battle Pass")

func _build() -> void:
	show_model(null)
	var v := left_panel(1248)
	# cabeçalho da temporada
	var top: BoxContainer = UI.vbox(8) if Game.portrait else UI.hbox(16)
	var btns: BoxContainer = UI.hbox(10) if Game.portrait else top
	var tv := UI.vbox(2)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(UI.label(St.L(St.SEASON.n), 24, UI.GOLD, "title", 5))
	var tier := St.pass_tier()
	var into := int(St.pss.xp) - tier * int(St.SEASON.per)
	tv.add_child(UI.label(Game.L("Nível %d de %d · termina em %d dias", "Tier %d of %d · ends in %d days") % [tier, St.PTIERS, St.season_days()], 15, Color(1, 1, 1, 0.8)))
	var xb := ProgressBar.new()
	xb.custom_minimum_size = Vector2(0 if Game.portrait else 420, 16)
	xb.show_percentage = false
	xb.max_value = int(St.SEASON.per)
	xb.value = into if tier < St.PTIERS else int(St.SEASON.per)
	xb.add_theme_stylebox_override("background", UI.box(Color(0, 0, 0, 0.35), Color(0, 0, 0, 0), 8))
	xb.add_theme_stylebox_override("fill", UI.box(UI.GOLD, Color(0, 0, 0, 0), 8))
	tv.add_child(xb)
	var xl := UI.label(Game.L("%d/%d XP para o próximo nível — ganhe XP jogando partidas e completando missões", "%d/%d XP to next tier — earn XP by playing matches and completing missions") % [into, int(St.SEASON.per)], 13, Color(1, 1, 1, 0.65))
	xl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(xl)
	top.add_child(tv)
	var pr := int(St.pss.get("pr", 0)) == 1
	if pr:
		top.add_child(UI.chip("PREMIUM", UI.GOLD, 18))
	else:
		var pb := UI.button(Game.L("Liberar Premium", "Unlock Premium"), "yellow", 20)
		pb.custom_minimum_size = Vector2(220, 52)
		pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pb.pressed.connect(_buy_premium)
		btns.add_child(pb)
	if St.pass_ready() > 0:
		var all := UI.button(Game.L("Resgatar tudo (%d)", "Claim all (%d)") % St.pass_ready(), "green", 20)
		all.custom_minimum_size = Vector2(200, 52)
		all.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		all.pressed.connect(_claim_all)
		btns.add_child(all)
	if btns != top and btns.get_child_count() > 0:
		top.add_child(btns)
	v.add_child(top)
	# missões
	section(v, Game.L("Missões de hoje", "Today's missions"))
	var mh: BoxContainer = UI.vbox(6) if Game.portrait else UI.hbox(10)
	for x in St.pass_daily().m:
		var M := St.mission(x.id)
		if M.is_empty():
			continue
		var done := int(x.p) >= int(M.g)
		var p := PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0.28), Color("#7dffa8") if done and not int(x.c) else Color(1, 1, 1, 0.12), 14, 2))
		var mv := UI.vbox(4)
		mv.add_child(UI.label(St.L(M.n), 17, Color.WHITE, "title", 4))
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0 if Game.portrait else 200, 12)
		bar.show_percentage = false
		bar.max_value = int(M.g)
		bar.value = int(x.p)
		bar.add_theme_stylebox_override("background", UI.box(Color(0, 0, 0, 0.35), Color(0, 0, 0, 0), 6))
		bar.add_theme_stylebox_override("fill", UI.box(Color("#7dffa8"), Color(0, 0, 0, 0), 6))
		mv.add_child(bar)
		var bh := UI.hbox(8)
		var rl := UI.label(Game.L("%d/%d · +%d XP · +10 cristais", "%d/%d · +%d XP · +10 crystals") % [int(x.p), int(M.g), int(M.xp)], 14, Color(1, 1, 1, 0.75))
		rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bh.add_child(rl)
		if int(x.c):
			bh.add_child(UI.label(Game.L("Pego", "Done"), 16, Color("#7dffa8"), "title", 4))
		elif done:
			var cb := UI.button(Game.L("Pegar", "Claim"), "green", 16)
			var mid: String = x.id
			cb.pressed.connect(func():
				if St.mission_claim(mid):
					Sfx.play("coin")
					refresh())
			bh.add_child(cb)
		mv.add_child(bh)
		p.add_child(UI.margin(mv, 10, 8, 10, 8))
		mh.add_child(p)
	v.add_child(mh)
	# trilha
	section(v, Game.L("Recompensas", "Rewards"))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var row := UI.hbox(8)
	sc.add_child(row)
	var labels := UI.vbox(8)
	labels.add_child(_cell_lbl(""))
	labels.add_child(_cell_lbl(Game.L("Grátis", "Free"), Color("#7dffa8")))
	labels.add_child(_cell_lbl("Premium", UI.GOLD))
	row.add_child(labels)
	for t in range(1, St.PTIERS + 1):
		var col := UI.vbox(8)
		var reached := t <= tier
		var nl := UI.label(str(t), 20, UI.GOLD if reached else Color(1, 1, 1, 0.5), "title", 4)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.custom_minimum_size = Vector2(118, 26)
		col.add_child(nl)
		col.add_child(_cell(t, false, reached, St.pss.got.has(t)))
		col.add_child(_cell(t, true, reached and pr, St.pss.pg.has(t)))
		row.add_child(col)
	sc.ready.connect(func():
		await get_tree().process_frame
		sc.scroll_horizontal = maxi(0, (tier - 2) * 126))

func _cell_lbl(t: String, c: Color = Color.WHITE) -> Label:
	var l := UI.label(t, 16, c, "title", 4)
	l.custom_minimum_size = Vector2(80, 26 if t == "" else 124)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

func _cell(t: int, prem: bool, ready: bool, got: bool) -> PanelContainer:
	var r: Dictionary = St.prem(t) if prem else St.PREW[t]
	var acc: Color = UI.GOLD if prem else Color("#7dffa8")
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(118, 124)
	var bg := Color("#2a1d6e") if ready else Color(0, 0, 0, 0.3)
	p.add_theme_stylebox_override("panel", UI.box(bg, acc if ready and not got else Color(1, 1, 1, 0.1), 14, 2))
	var v := UI.vbox(4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var ic: Control
	if r.has("box"):
		ic = UI.tex_rect(load("res://assets/img/bx-%s.webp" % r.box), 60, 46)
		(ic as TextureRect).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	elif r.has("it"):
		ic = UI.tex_rect(Data.hero_portrait(r.it) if Data.HERO_MDL.has(r.it) else Data.portrait(r.it), 50, 50)
	elif r.has("hs"):
		ic = UI.tex_rect(Data.hero_portrait("me"), 50, 50)
	elif r.has("cr"):
		ic = Icon.make("gem", 40, UI.CYAN)
	else:
		ic = Icon.make("cards", 40, Color("#c59bff"))
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if not ready:
		ic.modulate = Color(0.6, 0.6, 0.7)
	v.add_child(ic)
	var txt := St.prem_txt(r) if prem else St.rw_txt(r)
	var l := UI.label(txt, 12, Color.WHITE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 106
	v.add_child(l)
	if got:
		var gl := UI.label(Game.L("Pego", "Done"), 16, Color("#7dffa8"), "title", 4)
		gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(gl)
	elif ready:
		var b := UI.button(Game.L("Pegar", "Claim"), "green", 15)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func(): _claim(t, prem))
		v.add_child(b)
	else:
		var lk := Icon.make("lock", 20, Color(1, 1, 1, 0.5))
		lk.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(lk)
	p.add_child(UI.margin(v, 6, 6, 6, 6))
	return p

func _claim(t: int, prem: bool) -> void:
	if busy:
		return
	busy = true
	if prem:
		var ms := await St.prem_claim([t])
		if ms.size():
			Sfx.play("ach")
			Game.toast(", ".join(ms))
	else:
		var m := St.pass_claim(t)
		if m != "":
			Sfx.play("coin")
			Game.toast(m)
	busy = false
	refresh()

func _claim_all() -> void:
	if busy:
		return
	busy = true
	var n := 0
	for t in range(1, St.pass_tier() + 1):
		if not St.pss.got.has(t):
			St.pass_claim(t)
			n += 1
	for x in St.pass_daily().m:
		if St.mission_claim(x.id):
			n += 1
	if int(St.pss.get("pr", 0)):
		var ts := []
		for t in range(1, St.pass_tier() + 1):
			if not St.pss.pg.has(t):
				ts.append(t)
		if ts.size():
			n += (await St.prem_claim(ts)).size()
	busy = false
	Sfx.play("ach")
	Game.toast(Game.L("%d recompensas resgatadas!", "%d rewards claimed!") % n)
	refresh()

func _buy_premium() -> void:
	var it := St.item_of("pr")
	if int(St.cr.n) < int(it.p):
		if await confirm("Passe Premium", Game.L("O Passe Premium custa %d cristais. Você tem %d. Quer comprar cristais?", "The Premium Pass costs %d crystals. You have %d. Buy crystals?") % [int(it.p), int(St.cr.n)], Game.L("Ver pacotes", "See packs")):
			Game.nav = {"tab": 3}
			Game.goto("shop")
		return
	if not await confirm("Passe Premium", Game.L("Liberar o Passe Premium por %d cristais?", "Unlock the Premium Pass for %d crystals?") % int(it.p), Game.L("Liberar", "Unlock")):
		return
	busy = true
	var e := await St.buy("pr")
	busy = false
	if e != "":
		alert(Game.L("Não foi possível", "Couldn't buy"), buy_err(e))
		return
	Sfx.play("ach")
	Game.toast(Game.L("Passe Premium liberado!", "Premium Pass unlocked!"))
	refresh()
