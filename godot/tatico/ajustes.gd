extends RefCounted
## Painel de ajustes (pausa e menu): sensibilidade, mira, gráficos, quadros, volume e idioma.
## A mira fica em St.col.tat_cross; sensibilidade em St.col.tat_sens2; o resto em Game.cfg.

const Grafico = preload("res://tatico/grafico.gd")

const SENS_DEF := 0.0007
const SENS_UNIT := 0.0012217
const CROSS_COLS := [Color("#7dffd0"), Color("#ffffff"), Color("#ffe14d"), Color("#ff4dd8"), Color("#4dff6a"), Color("#4dc3ff")]
const CROSS_DEF := {"c": 0, "st": 0, "len": 5.0, "gap": 3.0, "th": 2.0, "dot": false, "erro": false}

static func cross() -> Dictionary:
	var d: Dictionary = CROSS_DEF.duplicate()
	var s = St.col.get("tat_cross", {})
	if s is Dictionary:
		for k in s:
			d[k] = s[k]
	return d

static func _set_cross(k: String, v) -> void:
	var d := cross()
	d[k] = v
	St.col.tat_cross = d
	St.save()

## desenha a mira em qualquer Control (centro em c)
static func draw_cross(cv: CanvasItem, c: Vector2, extra_gap: float = 0.0) -> void:
	var d := cross()
	var col: Color = CROSS_COLS[clampi(int(d.c), 0, CROSS_COLS.size() - 1)]
	var th: float = d.th
	var gap: float = d.gap + extra_gap
	var ln: float = d.len
	var ol := Color(0, 0, 0, 0.7)
	if int(d.st) != 1:
		for v in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var a: Vector2 = c + v * gap
			var b: Vector2 = c + v * (gap + ln)
			var r := Rect2(a.min(b), (b - a).abs())
			if v.x == 0:
				r = Rect2(Vector2(c.x - th * 0.5, r.position.y), Vector2(th, ln))
			else:
				r = Rect2(Vector2(r.position.x, c.y - th * 0.5), Vector2(ln, th))
			r.position = r.position.round()
			cv.draw_rect(r.grow(1.0), ol)
			cv.draw_rect(r, col)
	if int(d.st) >= 1 or bool(d.dot):
		var ds := maxf(2.0, th)
		var dr := Rect2((c - Vector2(ds, ds) * 0.5).round(), Vector2(ds, ds))
		cv.draw_rect(dr.grow(1.0), ol)
		cv.draw_rect(dr, col)

static func _lbl(t: String, size: int = 16, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l

static func _row(v: VBoxContainer, title: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var l := _lbl(title, 15, Color(1, 1, 1, 0.8))
	l.custom_minimum_size.x = 200
	h.add_child(l)
	v.add_child(h)
	return h

static func _choice(h: HBoxContainer, opts: Array, cur: int, on: Callable) -> void:
	var btns: Array = []
	for i in opts.size():
		var b := Button.new()
		b.text = St.L(opts[i]) if opts[i] is Array else str(opts[i])
		b.toggle_mode = true
		b.button_pressed = i == cur
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(74, 32)
		btns.append(b)
		h.add_child(b)
	for i in btns.size():
		var ii := i
		btns[i].pressed.connect(func():
			for k in btns.size():
				btns[k].set_pressed_no_signal(k == ii)
			on.call(ii))

static func _slider(h: HBoxContainer, lo: float, hi: float, step: float, cur: float, fmt: String, on: Callable) -> void:
	var sl := HSlider.new()
	sl.min_value = lo
	sl.max_value = hi
	sl.step = step
	sl.value = cur
	sl.custom_minimum_size = Vector2(240, 26)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.focus_mode = Control.FOCUS_NONE
	var val := _lbl(fmt % cur, 15)
	val.custom_minimum_size.x = 56
	sl.value_changed.connect(func(x: float):
		val.text = fmt % x
		on.call(x))
	h.add_child(sl)
	h.add_child(val)

## monta o painel. on_gfx é chamado quando a qualidade muda; on_sens quando a sensibilidade muda
static func build(on_gfx: Callable = Callable(), on_sens: Callable = Callable()) -> Control:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(700, 470)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	v.add_child(_lbl(Game.L("CONTROLES", "CONTROLS"), 13, Color("#7dffd0")))
	var sens: float = float(St.col.get("tat_sens2", SENS_DEF))
	_slider(_row(v, Game.L("Sensibilidade", "Sensitivity")), 0.1, 3.0, 0.01, sens / SENS_UNIT, "%.2f", func(x: float):
		St.col.tat_sens2 = x * SENS_UNIT
		St.save()
		if on_sens.is_valid():
			on_sens.call(x * SENS_UNIT))
	v.add_child(_lbl(Game.L("MIRA", "CROSSHAIR"), 13, Color("#7dffd0")))
	var d := cross()
	var prev := Control.new()
	prev.custom_minimum_size = Vector2(90, 70)
	prev.draw.connect(func():
		prev.draw_rect(Rect2(Vector2.ZERO, prev.size), Color(0.35, 0.4, 0.45))
		draw_cross(prev, prev.size * 0.5))
	var hp := _row(v, Game.L("Prévia", "Preview"))
	hp.add_child(prev)
	var redraw := func(): prev.queue_redraw()
	var hc := _row(v, Game.L("Cor", "Color"))
	var cbtns: Array = []
	for i in CROSS_COLS.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(32, 32)
		b.focus_mode = Control.FOCUS_NONE
		var sb := StyleBoxFlat.new()
		sb.bg_color = CROSS_COLS[i]
		sb.set_corner_radius_all(4)
		sb.border_color = Color.WHITE
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		var ii := i
		b.pressed.connect(func():
			_set_cross("c", ii)
			for k in cbtns.size():
				(cbtns[k].get_theme_stylebox("normal") as StyleBoxFlat).set_border_width_all(3 if k == ii else 0)
			redraw.call())
		sb.set_border_width_all(3 if i == int(d.c) else 0)
		cbtns.append(b)
		hc.add_child(b)
	_choice(_row(v, Game.L("Estilo", "Style")), [["Cruz", "Cross"], ["Ponto", "Dot"], ["Cruz + ponto", "Cross + dot"]], int(d.st), func(i: int):
		_set_cross("st", i)
		redraw.call())
	_slider(_row(v, Game.L("Comprimento", "Length")), 1, 14, 1, d.len, "%.0f", func(x: float):
		_set_cross("len", x)
		redraw.call())
	_slider(_row(v, Game.L("Espaço central", "Center gap")), 0, 12, 1, d.gap, "%.0f", func(x: float):
		_set_cross("gap", x)
		redraw.call())
	_slider(_row(v, Game.L("Espessura", "Thickness")), 1, 5, 1, d.th, "%.0f", func(x: float):
		_set_cross("th", x)
		redraw.call())
	_choice(_row(v, Game.L("Abrir ao atirar", "Firing error")), [["Não", "Off"], ["Sim", "On"]], 1 if d.erro else 0, func(i: int): _set_cross("erro", i == 1))
	v.add_child(_lbl(Game.L("VÍDEO", "VIDEO"), 13, Color("#7dffd0")))
	_choice(_row(v, Game.L("Qualidade", "Quality")), Grafico.NAMES, Grafico.level(), func(i: int):
		Game.cfg.tgfx = i
		Game.save_prof()
		if on_gfx.is_valid():
			on_gfx.call(i))
	var fps_i: int = maxi(0, Grafico.FPS_OPTS.find(int(Game.cfg.get("fps_max", 0))))
	_choice(_row(v, Game.L("Limite de quadros", "Frame limit")), [["Livre", "Unlimited"], "60", "144", "240"], fps_i, func(i: int):
		Game.cfg.fps_max = Grafico.FPS_OPTS[i]
		Game.save_prof()
		Grafico.apply_frame_limits())
	_choice(_row(v, "VSync"), [["Não", "Off"], ["Sim", "On"]], 1 if Game.cfg.get("vsync", false) else 0, func(i: int):
		Game.cfg.vsync = i == 1
		Game.save_prof()
		Grafico.apply_frame_limits())
	_choice(_row(v, Game.L("Mostrar FPS", "Show FPS")), [["Não", "Off"], ["Sim", "On"]], 1 if Game.cfg.get("show_fps", false) else 0, func(i: int):
		Game.cfg.show_fps = i == 1
		Game.save_prof())
	v.add_child(_lbl(Game.L("ÁUDIO", "AUDIO"), 13, Color("#7dffd0")))
	_slider(_row(v, Game.L("Efeitos", "Effects")), 0, 100, 1, float(Game.cfg.sfx) * 100.0, "%.0f", func(x: float):
		Game.cfg.sfx = x / 100.0
		Game.save_prof())
	_slider(_row(v, Game.L("Música", "Music")), 0, 100, 1, float(Game.cfg.music) * 100.0, "%.0f", func(x: float):
		Game.cfg.music = x / 100.0
		Game.save_prof()
		Sfx.apply_volume())
	v.add_child(_lbl(Game.L("IDIOMA", "LANGUAGE"), 13, Color("#7dffd0")))
	_choice(_row(v, Game.L("Idioma", "Language")), ["Português", "English"], 0 if Game.lang == "pt" else 1, func(i: int):
		Game.set_lang("pt" if i == 0 else "en"))
	return sc
