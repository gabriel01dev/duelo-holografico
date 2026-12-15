extends Node3D
## Folha de teste do personagem: --cfgs="hair=4;hair=5,hairc=3;..." --zoom=head|full --out=x.png --ry=0
const Avatar := preload("res://core/avatar.gd")
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var o := {}
	for s in a:
		if s.begins_with("--") and s.contains("="):
			o[s.substr(2).split("=")[0]] = s.substr(s.find("=") + 1)
	var cf: Array = str(o.get("cfgs", "")).split(";")
	var head := str(o.get("zoom", "head")) == "head"
	var ry := float(o.get("ry", "0"))
	var n := cf.size()
	var sp := 1.5
	for i in n:
		var c := Avatar.defaults()
		for kv in str(cf[i]).split(","):
			if kv.contains("="):
				var p := kv.split("=")
				c[p[0]] = float(p[1]) if p[0] == "h" else int(p[1])
		var m := Avatar.build(c)
		m.position.x = (i - (n - 1) / 2.0) * sp
		m.rotation_degrees.y = ry
		add_child(m)
		var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
		if ap.has_animation("Idle"):
			ap.play("Idle")
			ap.seek(0.4, true)
			ap.pause()
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var w := n * sp
	cam.size = maxf(1.4 if head else 2.8, w * 720.0 / 2400.0)
	get_window().size = Vector2i(int(clampf(w / cam.size * 720, 400, 2400)), 720)
	cam.position = Vector3(0, 1.75 if head else 1.3, 6)
	add_child(cam)
	cam.current = true
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-35, 30, 0)
	add_child(l)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("#2a2f5a")
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.6
	add_child(we)
	for k in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(o.get("out", "/tmp/sheet.png")))
	get_tree().quit()
