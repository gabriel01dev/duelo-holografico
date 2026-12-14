class_name UI
extends RefCounted
## Tema colorido (azul, amarelo, roxo) e peças de interface reutilizáveis.

const BLUE := Color("#2f6be8")
const BLUE_D := Color("#1c3f9e")
const NAVY := Color("#1a2266")
const NAVY_D := Color("#0d1240")
const INK := Color("#0b1032")
const YEL := Color("#ffc92e")
const YEL_D := Color("#c46d0a")
const GREEN := Color("#3fd46b")
const GREEN_D := Color("#1d8a3c")
const RED := Color("#ff5a6a")
const RED_D := Color("#a8203a")
const PURP := Color("#8e5cff")
const PURP_D := Color("#4a2a9e")
const CYAN := Color("#5ef0ff")
const ROSE := Color("#ff5c8a")
const GOLD := Color("#ffd166")
const WHITE := Color("#ffffff")

static var _fonts := {}
static var _theme: Theme

static func font(kind: String) -> Font:
	if _fonts.has(kind):
		return _fonts[kind]
	var files: Array = {
		"title": ["lilita.woff2", "lilita-ext.woff2"],
		"body": ["nunito.woff2", "nunito-ext.woff2"],
		"tech": ["chakra-bold.woff2", "chakra-bold-ext.woff2"],
	}[kind]
	# fontes importadas (funciona no jogo exportado, onde o .woff2 bruto não existe)
	var main: FontFile = (load("res://assets/fonts/" + files[0]) as FontFile).duplicate()
	var ext: FontFile = load("res://assets/fonts/" + files[1])
	main.fallbacks = [ext]
	var f: Font = main
	if kind == "body":
		var fv := FontVariation.new()
		fv.base_font = main
		fv.variation_embolden = 0.6
		f = fv
	_fonts[kind] = f
	return f

static func box(bg: Color, border: Color = Color(0, 0, 0, 0), radius: int = 14, bw: int = 0, bottom: int = 0, bottom_col: Color = Color(0, 0, 0, 0.35)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(bw)
	if bottom > 0:
		s.border_width_bottom = bottom
		if bw == 0:
			s.border_color = bottom_col
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8 + bottom
	s.anti_aliasing = true
	return s

static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font("body")
	t.default_font_size = 18
	# botões azuis com "degrau" escuro embaixo
	t.set_stylebox("normal", "Button", box(BLUE, INK, 14, 3, 6))
	t.set_stylebox("hover", "Button", box(BLUE.lightened(0.12), INK, 14, 3, 6))
	t.set_stylebox("pressed", "Button", box(BLUE_D, INK, 14, 3, 2))
	t.set_stylebox("disabled", "Button", box(Color("#5a6386"), INK, 14, 3, 6))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_font("font", "Button", font("title"))
	t.set_font_size("font_size", "Button", 20)
	t.set_color("font_color", "Button", WHITE)
	t.set_color("font_hover_color", "Button", WHITE)
	t.set_color("font_pressed_color", "Button", Color(1, 1, 1, 0.85))
	t.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.5))
	t.set_color("font_outline_color", "Button", INK)
	t.set_constant("outline_size", "Button", 6)
	t.set_color("font_color", "Label", WHITE)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.55))
	t.set_stylebox("panel", "PanelContainer", box(NAVY, Color(1, 1, 1, 0.22), 18, 2))
	t.set_stylebox("panel", "Panel", box(NAVY, Color(1, 1, 1, 0.22), 18, 2))
	t.set_stylebox("normal", "LineEdit", box(NAVY_D, Color(1, 1, 1, 0.3), 10, 2))
	t.set_stylebox("focus", "LineEdit", box(NAVY_D, CYAN, 10, 2))
	t.set_stylebox("panel", "TooltipPanel", box(NAVY_D, Color(1, 1, 1, 0.3), 8, 1))
	# barra de rolagem fina
	var sb := box(Color(1, 1, 1, 0.08), Color(0, 0, 0, 0), 4)
	sb.content_margin_left = 3
	sb.content_margin_right = 3
	var gr := box(Color(1, 1, 1, 0.45), Color(0, 0, 0, 0), 4)
	gr.content_margin_left = 3
	gr.content_margin_right = 3
	for k in ["VScrollBar"]:
		t.set_stylebox("scroll", k, sb)
		t.set_stylebox("grabber", k, gr)
		t.set_stylebox("grabber_highlight", k, gr)
		t.set_stylebox("grabber_pressed", k, gr)
	_theme = t
	return t

## botão colorido: kind = blue | yellow | green | red | purple | navy
static func button(text: String, kind: String = "blue", size: int = 20) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	style_button(b, kind)
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(func(): Sfx.play("click"))
	return b

static func style_button(b: Button, kind: String) -> void:
	var c: Color = {"blue": BLUE, "yellow": YEL, "green": GREEN, "red": RED, "purple": PURP, "navy": NAVY, "gray": Color("#5a6386")}.get(kind, BLUE)
	b.add_theme_stylebox_override("normal", box(c, INK, 16, 3, 6))
	b.add_theme_stylebox_override("hover", box(c.lightened(0.12), INK, 16, 3, 6))
	b.add_theme_stylebox_override("pressed", box(c.darkened(0.12), INK, 16, 3, 2))
	b.add_theme_stylebox_override("disabled", box(Color("#5a6386"), INK, 16, 3, 6))
	if kind == "yellow":
		b.add_theme_color_override("font_color", Color("#4a2a00"))
		b.add_theme_color_override("font_hover_color", Color("#4a2a00"))
		b.add_theme_color_override("font_pressed_color", Color("#4a2a00"))
		b.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.6))
		b.add_theme_constant_override("outline_size", 4)

static func label(text: String, size: int = 18, col: Color = WHITE, kind: String = "body", outline: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", INK)
	return l

static func title(text: String, size: int = 40) -> Label:
	var l := label(text, size, WHITE, "title", 10)
	l.add_theme_constant_override("shadow_offset_y", 4)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	return l

static func panel(bg: Color = NAVY, border: Color = Color(1, 1, 1, 0.22), radius: int = 18) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(bg, border, radius, 2)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 10
	s.shadow_offset = Vector2(0, 5)
	p.add_theme_stylebox_override("panel", s)
	return p

static func chip(text: String, col: Color, size: int = 14) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(Color(col.r, col.g, col.b, 0.28), col, 10, 2)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", s)
	var l := label(text, size, Color.WHITE, "body")
	p.add_child(l)
	return p

static func tex_rect(t: Texture2D, w: float, h: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.custom_minimum_size = Vector2(w, h)
	return r

static func hbox(sep: int = 8) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	return b

static func vbox(sep: int = 8) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	return b

static func margin(c: Control, l: int, t: int, r: int, b: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", l)
	m.add_theme_constant_override("margin_top", t)
	m.add_theme_constant_override("margin_right", r)
	m.add_theme_constant_override("margin_bottom", b)
	m.add_child(c)
	return m

## animação de "pulo" ao aparecer
static func pop_in(c: Control, delay: float = 0.0) -> void:
	c.pivot_offset = c.size / 2
	c.scale = Vector2(0.6, 0.6)
	c.modulate.a = 0
	var tw := c.create_tween().set_parallel(true)
	tw.tween_property(c, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay)
	tw.tween_property(c, "modulate:a", 1.0, 0.2).set_delay(delay)

## ícone desenhado (elementos e símbolos) — sem depender de imagens
static func el_icon(e: String, size: float = 22.0) -> Control:
	var c := ElIcon.new()
	c.el = e
	c.custom_minimum_size = Vector2(size, size)
	return c
