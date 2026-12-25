extends Node
## Estado global: perfil do jogador, configurações e navegação entre telas.

const SAVE := "user://perfil.json"
const VERSION := 130  # versão do jogo no Godot

var lang := "pt"
var old_prof := {}   # perfil da primeira versão Godot (migrado para St)
var cfg := {"music": 0.7, "sfx": 0.9, "gfx": 2, "speed": 1.0, "lang": ""}
var mode := "train"          # modo da próxima partida
var match_cfg := {}          # configuração extra (torre, história, online)
var last_result := {}
var nav := {}               # parâmetros para a próxima tela (ex.: aba da loja)

var portrait := false        # celular: tela em pé (720 de largura lógica); PC: deitada (1280×720)
var touch := false           # tela de toque (celular): analógico na tela; no PC o mouse fica preso na arena

func _ready() -> void:
	_orientation()
	load_prof()
	if cfg.lang == "":
		lang = "en" if not OS.get_locale_language().begins_with("pt") else "pt"
	else:
		lang = cfg.lang
	if arg("shot") != "":
		_auto_shot()

## No celular o jogo fica em pé: base lógica 720×1280 (a altura cresce com a proporção da tela).
## No PC continua deitado em 1280×720. --portrait simula o celular no PC (testes).
func _orientation() -> void:
	portrait = OS.has_feature("mobile") or arg("portrait") != ""
	touch = OS.has_feature("mobile") or arg("touch") != "" or arg("portrait") != ""
	if portrait:
		get_window().content_scale_size = Vector2i(720, 1280)
	# celular sempre em pé: também vale para APKs antigos que receberam o jogo por pacote de atualização
	# (o pacote não muda o project.godot, então a orientação é travada aqui em código)
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)

## tamanho lógico atual da tela
func view() -> Vector2:
	return get_viewport().get_visible_rect().size

## versão para mostrar ao jogador: 100 -> "2.0", 101 -> "2.0.1", 110 -> "2.1", 111 -> "2.1.1"
static func vname(v: int = VERSION) -> String:
	if v >= 130:   # 3.0 = jogo tático
		var m := v - 130
		return "3.%d" % (m / 10) if m % 10 == 0 else "3.%d.%d" % [m / 10, m % 10]
	var n := maxi(0, v - 100)
	return "2.%d" % (n / 10) if n % 10 == 0 else "2.%d.%d" % [n / 10, n % 10]

func L(pt: String, en: String) -> String:
	return en if lang == "en" else pt

func _rand_code(n: int) -> String:
	var ch := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var s := ""
	for i in n:
		s += ch[randi() % ch.length()]
	return s

func load_prof() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var f := FileAccess.open(SAVE, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return
	if d.get("prof") is Dictionary and not d.get("mig", false):
		old_prof = d.prof
	for k in d.get("cfg", {}):
		cfg[k] = d.cfg[k]

func save_prof() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(JSON.stringify({"cfg": cfg, "mig": true}))

func set_lang(l: String) -> void:
	lang = l
	cfg.lang = l
	save_prof()

# ---------- navegação ----------
var _fade: ColorRect

func goto(scene: String) -> void:
	var path := "res://scenes/%s.tscn" % scene
	if not _fade:
		var cl := CanvasLayer.new()
		cl.layer = 100
		add_child(cl)
		_fade = ColorRect.new()
		_fade.color = Color(0.05, 0.04, 0.16, 1)
		_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
		_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# transição holográfica: faixas diagonais com borda brilhante
		var sh := Shader.new()
		sh.code = """
shader_type canvas_item;
uniform float p = 0.0;
void fragment(){
	vec2 uv = UV;
	float d = uv.x * 0.7 + uv.y * 0.3 + floor(uv.y * 14.0) * 0.012;
	float edge = p * 1.4 - 0.2;
	float a = smoothstep(edge + 0.02, edge - 0.02, d);
	float glow = smoothstep(0.06, 0.0, abs(d - edge)) * (1.0 - step(0.999, p));
	vec3 base = vec3(0.05, 0.04, 0.16) + vec3(0.25, 0.1, 0.45) * (0.5 + 0.5 * sin(uv.y * 160.0)) * 0.12;
	vec3 c = mix(base, vec3(0.37, 0.94, 1.0), glow);
	COLOR = vec4(c, max(a, glow));
}
"""
		var sm := ShaderMaterial.new()
		sm.shader = sh
		_fade.material = sm
		cl.add_child(_fade)
	var m: ShaderMaterial = _fade.material
	var tw := create_tween()
	tw.tween_method(func(v): m.set_shader_parameter("p", v), 0.0, 1.0, 0.24)
	await tw.finished
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_method(func(v): m.set_shader_parameter("p", v), 1.0, 0.0, 0.3)

# argumentos de teste automático (ex.: --auto=arena)
func arg(name: String, def: String = "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.split("=", true, 1)[1]
		if a == "--" + name:
			return "1"
	return def

# teste automático: --shot=arquivo.png --wait=segundos → salva a tela e fecha
func _auto_shot() -> void:
	var paths := arg("shot").split(",")
	var waits := arg("wait", "10").split(",")
	for i in paths.size():
		var w := float(waits[min(i, waits.size() - 1)])
		await get_tree().create_timer(w, true, false, true).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(paths[i])
		print("SHOT ", paths[i])
	get_tree().quit()

# ---------- avisos rápidos (toast) ----------
var _toast_box: VBoxContainer

func toast(msg: String) -> void:
	if not _toast_box:
		var cl := CanvasLayer.new()
		cl.layer = 95
		add_child(cl)
		_toast_box = VBoxContainer.new()
		_toast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_toast_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_toast_box.offset_top = 84
		_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_toast_box.add_theme_constant_override("separation", 6)
		cl.add_child(_toast_box)
	var p := PanelContainer.new()
	var s := UI.box(Color("#14215f"), UI.YEL, 16, 3, 4)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 8
	s.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.theme = UI.theme()
	var l := UI.label(msg, 18, Color.WHITE, "title", 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	_toast_box.add_child(p)
	p.modulate.a = 0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.tween_interval(2.8)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)
	Sfx.play("click")
