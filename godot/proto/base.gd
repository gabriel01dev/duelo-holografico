extends Node3D
## Base dos protótipos de mecânica nova (só offline).
## Cada protótipo faz:  extends "res://proto/base.gd"  (sem class_name, funciona em pacote de atualização).

var W: ArenaWorld
var cam: Camera3D
var hud: CanvasLayer
var root: Control
var t := 0.0
var auto := false
var over := false
var h_banner: Label
var shake_t := 0.0
var shake_a := 0.0
var cam_base := Vector3.ZERO
var cam_look := Vector3.ZERO

func base_ready(world := true) -> void:
	auto = Game.arg("auto") != ""
	if auto:
		Engine.time_scale = float(Game.arg("ts", "3"))
	if world:
		W = ArenaWorld.new()
		add_child(W)
		W.build(true)
		W.aim_marker.visible = false
	cam = Camera3D.new()
	cam.far = 300
	add_child(cam)
	hud = CanvasLayer.new()
	add_child(hud)
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UI.theme()
	hud.add_child(root)
	h_banner = UI.label("", 60, UI.YEL, "title", 10)
	h_banner.set_anchors_preset(Control.PRESET_CENTER)
	h_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	h_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	h_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_banner.modulate.a = 0
	h_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(h_banner)
	var x := UI.button("✕", "navy", 22)
	x.custom_minimum_size = Vector2(48, 48)
	x.position = Vector2(12, 12)
	x.pressed.connect(func(): Game.goto("proto"))
	root.add_child(x)

func set_cam(pos: Vector3, look: Vector3, fov: float) -> void:
	cam_base = pos
	cam_look = look
	cam.fov = fov
	cam.position = pos
	cam.look_at(look)

func cam_frame(dt: float) -> void:
	shake_t = maxf(0.0, shake_t - dt)
	if shake_t <= 0:
		shake_a = 0.0
	cam.position = cam_base + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake_a

func shake(a: float, d: float) -> void:
	shake_a = maxf(shake_a, a)
	shake_t = maxf(shake_t, d)

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func banner(s: String, col: Color = UI.YEL, hold: float = 0.9) -> void:
	h_banner.text = s
	h_banner.add_theme_color_override("font_color", col)
	h_banner.pivot_offset = h_banner.size / 2
	h_banner.scale = Vector2(0.5, 0.5)
	h_banner.modulate.a = 0
	var tt := h_banner.create_tween()
	tt.set_parallel(true)
	tt.tween_property(h_banner, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tt.tween_property(h_banner, "modulate:a", 1.0, 0.15)
	tt.chain().tween_interval(hold)
	tt.chain().tween_property(h_banner, "modulate:a", 0.0, 0.3)

func pop3d(s: String, at: Vector3, col: Color, size: float = 0.01) -> void:
	var l := Env3D.label3d(s, 52, col, 12)
	l.pixel_size = size
	l.position = at
	add_child(l)
	var tt := l.create_tween().set_parallel(true)
	tt.tween_property(l, "position:y", at.y + 1.4, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tt.tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.5)
	tt.chain().tween_callback(l.queue_free)

## ponto do chão (y = 0) sob a posição da tela
func ground_pt(sp: Vector2):
	var o := cam.project_ray_origin(sp)
	var d := cam.project_ray_normal(sp)
	if abs(d.y) < 1e-4:
		return null
	var k := -o.y / d.y
	if k < 0:
		return null
	var p := o + d * k
	return Vector2(p.x, p.z)

func label_box(text: String, size: int, col: Color = Color.WHITE) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.05, 0.2, 0.85), Color(1, 1, 1, 0.25), 12, 2, 3))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UI.label(text, size, col, "title", 3)
	l.name = "L"
	pc.add_child(UI.margin(l, 12, 4, 12, 4))
	return pc

## tela final do protótipo, com "jogar de novo"
func end_panel(title: String, lines: Array, scene: String) -> void:
	over = true
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.12, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(dim)
	var pc := UI.panel()
	pc.set_anchors_preset(Control.PRESET_CENTER)
	pc.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	pc.custom_minimum_size = Vector2(560, 0)
	hud.add_child(pc)
	var v := UI.vbox(10)
	pc.add_child(UI.margin(v, 24, 20, 24, 20))
	var tl := UI.label(title, 34, UI.YEL, "title", 4)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tl)
	for s in lines:
		var l := UI.label(str(s), 20, Color.WHITE, "body", 3)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var bh := UI.hbox(12)
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	var again := UI.button(Game.L("Jogar de novo", "Play again"), "green", 20)
	again.pressed.connect(func(): Game.goto(scene))
	bh.add_child(again)
	var back := UI.button(Game.L("Protótipos", "Prototypes"), "blue", 20)
	back.pressed.connect(func(): Game.goto("proto"))
	bh.add_child(back)
	v.add_child(bh)
	UI.pop_in(pc)
	print("PROTO FIM %s | %s" % [scene, " | ".join(lines)])
	if auto and Game.arg("shot") == "":
		await wait(1.5)
		get_tree().quit()
