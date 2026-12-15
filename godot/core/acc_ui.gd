class_name AccUI
extends RefCounted
## Janelas de Perfil e Conta (usadas no lobby): estatísticas, código de amigo, login com usuário/senha,
## Google, código de recuperação e apagar conta.

static func window(layer: Control, title: String, w: float = 600.0) -> Array:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.12, 0.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)
	dim.create_tween().tween_property(dim, "color:a", 0.66, 0.2)
	var p := UI.panel(UI.NAVY, Color(1, 1, 1, 0.3), 22)
	p.custom_minimum_size = Vector2(w, 0)
	var v := UI.vbox(12)
	var th := UI.hbox(8)
	var tl := UI.title(title, 30)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(tl)
	var x := UI.button("", "red", 18)
	x.custom_minimum_size = Vector2(44, 44)
	var xi := Icon.make("close", 22)
	xi.set_anchors_preset(Control.PRESET_FULL_RECT)
	x.add_child(xi)
	x.pressed.connect(dim.queue_free)
	th.add_child(x)
	v.add_child(th)
	p.add_child(UI.margin(v, 20, 14, 20, 16))
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(p)
	dim.add_child(cc)
	UI.pop_in(p)
	return [dim, v]

static func text(t: String, size: int = 16, c: Color = Color(1, 1, 1, 0.8), w: float = 540) -> Label:
	var l := UI.label(t, size, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = w
	return l

# ================= perfil =================
static func profile(layer: Control) -> void:
	var W := window(layer, Game.L("Perfil", "Profile"), 640)
	var v: VBoxContainer = W[1]
	var P: Dictionary = St.prof
	var L := St.lv_of(int(P.xp))
	var h := UI.hbox(14)
	var av := PanelContainer.new()
	var avs := UI.box(St.av_color().darkened(0.3), St.av_color(), 40, 4)
	avs.set_content_margin_all(0)
	av.add_theme_stylebox_override("panel", avs)
	av.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	av.add_child(UI.tex_rect(Data.hero_portrait(St.hero()), 84, 84))
	h.add_child(av)
	var nv := UI.vbox(4)
	nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nh := UI.hbox(8)
	nh.add_child(UI.label(str(P.nick), 28, Color.WHITE, "title", 6))
	if St.acc.get("fd") != null and int(St.acc.get("fd", 0)) > 0:
		nh.add_child(UI.chip(Game.L("Fundador #%d", "Founder #%d") % int(St.acc.fd), Color("#20c9b2"), 13))
	nv.add_child(nh)
	nv.add_child(UI.label(Game.L("Nível %d · %d / %d XP", "Level %d · %d / %d XP") % [L.lv, L.cur, L.need], 15, UI.CYAN))
	var xb := ProgressBar.new()
	xb.custom_minimum_size = Vector2(300, 12)
	xb.show_percentage = false
	xb.max_value = L.need
	xb.value = L.cur
	xb.add_theme_stylebox_override("background", UI.box(Color(0, 0, 0, 0.35), Color(0, 0, 0, 0), 6))
	xb.add_theme_stylebox_override("fill", UI.box(UI.CYAN, Color(0, 0, 0, 0), 6))
	nv.add_child(xb)
	var eb := UI.button(Game.L("Editar personagem", "Edit character"), "blue", 16)
	eb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	eb.custom_minimum_size = Vector2(200, 40)
	eb.pressed.connect(func():
		Game.nav = {"back": "menu"}
		Game.goto("creator"))
	nv.add_child(eb)
	h.add_child(nv)
	v.add_child(h)
	# estatísticas
	var tot := int(P.w) + int(P.l)
	var otot := int(P.ow) + int(P.ol)
	var lg := St.liga_of(int(P.tr))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	for s in [[str(P.w), Game.L("vitórias contra a IA", "wins vs AI")], ["%d%%" % (round(float(P.w) / tot * 100) if tot else 0), Game.L("taxa de vitória", "win rate")],
			[str(P.ow), Game.L("vitórias online", "online wins")], ["%d%%" % (round(float(P.ow) / otot * 100) if otot else 0), Game.L("taxa online", "online rate")],
			[str(P.best), Game.L("maior sequência", "best streak")], [str(P.tr), Game.L("troféus · liga ", "trophies · league ") + str(lg[1])]]:
		var c := PanelContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0.28), Color(1, 1, 1, 0.1), 12, 1))
		var cv := UI.vbox(0)
		var b := UI.label(s[0], 24, UI.GOLD, "title", 4)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(b)
		var sl := UI.label(s[1], 13, Color(1, 1, 1, 0.7))
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(sl)
		c.add_child(UI.margin(cv, 6, 6, 6, 6))
		g.add_child(c)
	v.add_child(g)
	# código de amigo
	var ch := UI.hbox(10)
	ch.add_child(UI.label(Game.L("Seu código de amigo:", "Your friend code:"), 16, Color(1, 1, 1, 0.8)))
	ch.add_child(UI.label(str(P.code), 22, UI.CYAN, "title", 4))
	var cp := UI.button(Game.L("Copiar", "Copy"), "blue", 16)
	cp.pressed.connect(func():
		DisplayServer.clipboard_set(str(P.code))
		Game.toast(Game.L("Código copiado!", "Code copied!")))
	ch.add_child(cp)
	v.add_child(ch)
	# cor do avatar
	var ah := UI.hbox(8)
	ah.add_child(UI.label(Game.L("Cor:", "Color:"), 16, Color(1, 1, 1, 0.8)))
	for i in St.AVC.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(34, 34)
		var cur := int(P.col) == i
		for k in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(k, UI.box(St.AVC[i], Color.WHITE if cur else UI.INK, 17, 3))
		var idx := i
		b.pressed.connect(func():
			St.prof.col = idx
			St.save()
			W[0].queue_free()
			profile(layer))
		ah.add_child(b)
	v.add_child(ah)
	var bh := UI.hbox(10)
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	var ab := UI.button(Game.L("Conta e progresso", "Account & progress"), "purple", 19)
	ab.pressed.connect(func():
		W[0].queue_free()
		account(layer))
	bh.add_child(ab)
	var ok := UI.button("OK", "yellow", 19)
	ok.custom_minimum_size.x = 120
	ok.pressed.connect(W[0].queue_free)
	bh.add_child(ok)
	v.add_child(bh)

# ================= conta =================
static func account(layer: Control) -> void:
	var W := window(layer, Game.L("Conta", "Account"), 620)
	var v: VBoxContainer = W[1]
	var st := UI.label(Game.L("Conectando à conta...", "Connecting to account..."), 18, Color(1, 1, 1, 0.7), "title", 4)
	v.add_child(st)
	var box := UI.vbox(10)
	v.add_child(box)
	if not St.aci.ok:
		await St.acc_info()
	if not is_instance_valid(box):
		return
	_account_fill(layer, W, st, box)

static func _account_fill(layer: Control, W: Array, st: Label, box: VBoxContainer) -> void:
	if not St.aci.ok:
		st.text = Game.L("Sem conexão com o servidor agora.", "No connection to the server right now.")
		st.add_theme_color_override("font_color", UI.ROSE)
		box.add_child(text(Game.L("Seu progresso continua salvo neste aparelho. Tente de novo quando tiver internet.", "Your progress is still saved on this device. Try again when online.")))
		return
	if St.linked():
		var t := Game.L("Progresso salvo na sua conta", "Progress saved to your account")
		if St.aci.g:
			t += " · Google"
		if St.aci.u != null:
			t += Game.L(" · usuário ", " · user ") + str(St.aci.u)
		st.text = t
		st.add_theme_color_override("font_color", Color("#7dffa8"))
		box.add_child(text(Game.L("Coleção, nível, passe, cristais e skins ficam guardados. Em outro aparelho, é só entrar na mesma conta.", "Collection, level, pass, crystals and skins are kept. On another device, just sign in to the same account.")))
	else:
		st.text = Game.L("Conta de convidado", "Guest account")
		st.add_theme_color_override("font_color", UI.GOLD)
		box.add_child(text(Game.L("Seu progresso está só neste aparelho. Crie um usuário e senha%s para não perder nada e jogar em outros aparelhos." % (" ou entre com o Google" if St.aci.gon else ""), "Your progress is only on this device. Create a username and password%s to keep it and play on other devices." % (" or sign in with Google" if St.aci.gon else ""))))
	var bh := HFlowContainer.new()
	bh.add_theme_constant_override("h_separation", 8)
	bh.add_theme_constant_override("v_separation", 8)
	if St.aci.gon and not St.aci.g:
		var gb := UI.button(Game.L("Ligar ao Google", "Link Google") if St.linked() else Game.L("Entrar com Google", "Sign in with Google"), "red", 18)
		gb.pressed.connect(func(): _google(layer, W))
		bh.add_child(gb)
	var ub := UI.button(Game.L("Trocar usuário ou senha", "Change username or password") if St.aci.u != null else Game.L("Criar usuário e senha", "Create username and password"), "green", 18)
	ub.pressed.connect(func(): _user_form(layer, W, false))
	bh.add_child(ub)
	var lb := UI.button(Game.L("Já tenho conta: entrar", "I have an account: sign in"), "blue", 18)
	lb.pressed.connect(func(): _user_form(layer, W, true))
	bh.add_child(lb)
	box.add_child(bh)
	box.add_child(HSeparator.new())
	box.add_child(UI.label(Game.L("Opções avançadas", "Advanced options"), 17, UI.GOLD, "title", 4))
	box.add_child(text(Game.L("O código de recuperação também traz a conta de volta. Não mostre para ninguém.", "The recovery code also restores the account. Don't show it to anyone."), 14))
	var ah := UI.hbox(8)
	var sc := UI.button(Game.L("Ver código", "Show code"), "navy", 16)
	sc.pressed.connect(func():
		var W2 := window(layer, Game.L("Código de recuperação", "Recovery code"), 560)
		var e := LineEdit.new()
		e.text = St.recovery_code()
		e.editable = false
		e.custom_minimum_size.x = 500
		W2[1].add_child(e)
		var cb := UI.button(Game.L("Copiar", "Copy"), "blue", 18)
		cb.pressed.connect(func():
			DisplayServer.clipboard_set(St.recovery_code())
			Game.toast(Game.L("Copiado! Guarde em lugar seguro.", "Copied! Keep it safe.")))
		W2[1].add_child(cb))
	ah.add_child(sc)
	var rs := UI.button(Game.L("Restaurar com código", "Restore with code"), "navy", 16)
	rs.pressed.connect(func(): _restore(layer, W))
	ah.add_child(rs)
	var del := UI.button(Game.L("Apagar minha conta", "Delete my account"), "red", 16)
	del.pressed.connect(func(): _delete(layer, W))
	ah.add_child(del)
	box.add_child(ah)

static func _user_form(layer: Control, parent: Array, login: bool) -> void:
	var W := window(layer, Game.L("Entrar na conta", "Sign in") if login else Game.L("Usuário e senha", "Username and password"), 520)
	var v: VBoxContainer = W[1]
	if login:
		v.add_child(text(Game.L("O progresso deste aparelho será trocado pelo progresso da conta.", "This device's progress will be replaced by the account's progress."), 15, UI.GOLD, 470))
	var u := LineEdit.new()
	u.placeholder_text = Game.L("usuário (3 a 16 letras minúsculas, números, . ou _)", "username (3-16 lowercase letters, numbers, . or _)")
	u.max_length = 16
	u.custom_minimum_size = Vector2(470, 44)
	if St.aci.u != null and not login:
		u.text = str(St.aci.u)
	v.add_child(u)
	var p := LineEdit.new()
	p.placeholder_text = Game.L("senha (mínimo 6)", "password (min 6)")
	p.secret = true
	p.custom_minimum_size = Vector2(470, 44)
	v.add_child(p)
	var msg := UI.label("", 15, UI.ROSE)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.custom_minimum_size.x = 470
	v.add_child(msg)
	var ok := UI.button(Game.L("Entrar", "Sign in") if login else Game.L("Salvar", "Save"), "green", 20)
	ok.custom_minimum_size = Vector2(200, 50)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(func():
		ok.disabled = true
		msg.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
		msg.text = Game.L("Aguarde...", "Please wait...")
		var e := ""
		if login:
			e = await St.acc_login(u.text, p.text)
		else:
			e = await St.acc_user(u.text, p.text)
		if not is_instance_valid(ok):
			return
		ok.disabled = false
		if e != "":
			msg.add_theme_color_override("font_color", UI.ROSE)
			msg.text = e
			return
		W[0].queue_free()
		if is_instance_valid(parent[0]):
			parent[0].queue_free()
		Game.toast(Game.L("Conta conectada!", "Account connected!") if login else Game.L("Usuário e senha salvos!", "Username and password saved!"))
		if login:
			Game.goto("menu"))
	v.add_child(ok)

static func _google(layer: Control, parent: Array) -> void:
	var W := window(layer, "Google", 520)
	var v: VBoxContainer = W[1]
	var l := text(Game.L("Abrimos o navegador. Entre com sua conta Google lá e volte para o jogo.", "We opened your browser. Sign in with Google there and come back to the game."), 16, Color(1, 1, 1, 0.85), 470)
	v.add_child(l)
	var c := UI.button(Game.L("Cancelar", "Cancel"), "navy", 18)
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.pressed.connect(func():
		St.acc_google_cancel()
		W[0].queue_free())
	v.add_child(c)
	var e := await St.acc_google()
	if not is_instance_valid(l):
		return
	if e != "":
		l.text = e
		return
	W[0].queue_free()
	if is_instance_valid(parent[0]):
		parent[0].queue_free()
	Game.toast(Game.L("Google conectado!", "Google connected!"))
	Game.goto("menu")

static func _restore(layer: Control, parent: Array) -> void:
	var W := window(layer, Game.L("Restaurar conta", "Restore account"), 560)
	var v: VBoxContainer = W[1]
	v.add_child(text(Game.L("Cole o código de recuperação (DH-XXXXXX:...). O progresso deste aparelho será trocado.", "Paste the recovery code (DH-XXXXXX:...). This device's progress will be replaced."), 15, UI.GOLD, 500))
	var e := LineEdit.new()
	e.custom_minimum_size = Vector2(500, 44)
	v.add_child(e)
	var msg := UI.label("", 15, UI.ROSE)
	v.add_child(msg)
	var ok := UI.button(Game.L("Restaurar", "Restore"), "green", 20)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(func():
		ok.disabled = true
		var r := await St.acc_restore(e.text)
		if not is_instance_valid(ok):
			return
		ok.disabled = false
		if r != "":
			msg.text = r
			return
		W[0].queue_free()
		if is_instance_valid(parent[0]):
			parent[0].queue_free()
		Game.toast(Game.L("Conta restaurada!", "Account restored!"))
		Game.goto("menu"))
	v.add_child(ok)

static func _delete(layer: Control, parent: Array) -> void:
	var W := window(layer, Game.L("Apagar conta", "Delete account"), 560)
	var v: VBoxContainer = W[1]
	v.add_child(text(Game.L("Isso apaga do servidor seu progresso, cristais, compras e clã, e começa do zero neste aparelho. Não dá para desfazer. Digite APAGAR para confirmar.", "This deletes your progress, crystals, purchases and clan from the server and starts over on this device. It can't be undone. Type APAGAR to confirm."), 15, UI.ROSE, 500))
	var e := LineEdit.new()
	e.custom_minimum_size = Vector2(500, 44)
	v.add_child(e)
	var ok := UI.button(Game.L("Apagar tudo", "Delete everything"), "red", 20)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(func():
		if e.text.strip_edges().to_upper() != "APAGAR":
			Game.toast(Game.L("Digite APAGAR para confirmar.", "Type APAGAR to confirm."))
			return
		ok.disabled = true
		var r := await St.acc_delete()
		if not is_instance_valid(ok):
			return
		if not r:
			ok.disabled = false
			Game.toast(Game.L("Não deu certo agora. Tente de novo.", "Something went wrong. Try again."))
			return
		W[0].queue_free()
		if is_instance_valid(parent[0]):
			parent[0].queue_free()
		Game.toast(Game.L("Conta apagada.", "Account deleted."))
		Game.goto("menu"))
	v.add_child(ok)
