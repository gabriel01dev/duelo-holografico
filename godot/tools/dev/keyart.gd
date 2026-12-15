extends Node3D
## Gera a arte da tela de carregamento com os modelos do jogo.
## godot --path . res://tools/dev/keyart.tscn -- --mode=w|t --out=arquivo.png
const Avatar := preload("res://core/avatar.gd")

func _o(k: String, d: String) -> String:
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--" + k + "="):
			return s.substr(s.find("=") + 1)
	return d

func _hero(c: Dictionary, pos: Vector3, ry: float, h := 1.9) -> Beast:
	var b := Beast.new()
	b.cid = "me"
	b._setup_avatar(Avatar.fix(c), h)
	b.position = pos
	b.rotation_degrees.y = ry
	add_child(b)
	b.play("idle")
	return b

func _cri(id: String, pos: Vector3, ry: float, h: float, act := "idle") -> Beast:
	if id in _o("skip", "").split(","):
		return null
	var b := Beast.creature(id, h)
	b.position = pos
	b.rotation_degrees.y = ry
	add_child(b)
	b.play("idle")
	if act != "idle" and _o("act", "1") == "1":
		b.once(act, 0.6)
	return b

func _ready() -> void:
	var tall := _o("mode", "w") == "t"
	get_window().size = Vector2i(1080, 1920) if tall else Vector2i(1920, 1080)
	add_child(Env3D.environment("lobby"))
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#efe2ff")
	sun.light_energy = 1.25
	sun.light_specular = 0.4
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-38, 24, 0)
	add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color("#6fe3ff")
	rim.light_energy = 1.1
	rim.light_specular = 0.0
	rim.rotation_degrees = Vector3(-20, 160, 0)
	add_child(rim)
	for l in [[Vector3(-5, 4, -2.5), Color("#5ef0ff"), 8.0], [Vector3(5, 4, -2.5), Color("#ff5cd6"), 8.0], [Vector3(0, 6, -6), Color("#8e5cff"), 12.0]]:
		var o := OmniLight3D.new()
		o.position = l[0]
		o.light_color = l[1]
		o.light_specular = 0.2
		o.light_energy = 2.0
		o.omni_range = l[2]
		add_child(o)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	fl.mesh = pm
	fl.material_override = Env3D.floor_mat(9.0)
	add_child(fl)
	for r in [[3.2, UI.CYAN, 3.0], [5.6, Color("#ff5cd6"), 2.2]]:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r[0]
		tm.outer_radius = r[0] + 0.07
		tm.rings = 96
		ring.mesh = tm
		ring.position.y = 0.04
		ring.material_override = Env3D.mat(r[1], r[2])
		add_child(ring)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 9:
		var a := -1.1 + k * 0.275
		var cr := Env3D.crystal([UI.CYAN, Color("#ff7ad9"), Color("#b18cff")][k % 3], rng.randf_range(1.4, 3.2), 0.4, 2.0)
		cr.position = Vector3(sin(a) * 12.0, rng.randf_range(0.5, 3.5), -cos(a) * 8.0 - 3.0)
		add_child(cr)
	# criaturas atrás
	_cri("c12", Vector3(0, 0, -3.4), 0, 4.0 if not tall else 4.2, "win")
	_cri("c6", Vector3(-3.6, 0, -2.2), 28, 3.0, "attack")
	_cri("c13", Vector3(3.7, 0, -2.0), -28, 3.1, "win")
	if not tall:
		_cri("c2", Vector3(-6.3, 1.2, -3.4), 35, 2.2)
		_cri("c14", Vector3(6.4, 0, -3.2), -38, 2.4)
	# personagens na frente
	_hero({"skin": 2, "face": 0, "hair": 10, "hairc": 7, "top": 1, "legs": 1, "cloth": 6, "back": 4, "acc": 1, "pat": 0, "eyec": 3}, Vector3(0, 0, 0.9), 0, 2.0)
	_hero({"skin": 0, "face": 2, "hair": 9, "hairc": 8, "top": 2, "legs": 2, "cloth": 9, "hat": 8, "acc": 6, "pat": 1}, Vector3(-1.75, 0, 0.5), 18, 1.85)
	_hero({"skin": 4, "face": 3, "hair": 6, "hairc": 1, "top": 0, "legs": 0, "cloth": 3, "cape": 2, "back": int(_o("b3", "2")), "mark": 3}, Vector3(1.75, 0, 0.5), -18, 1.95)
	var cam := Camera3D.new()
	add_child(cam)
	if tall:
		cam.keep_aspect = Camera3D.KEEP_WIDTH
		cam.fov = 50
		cam.position = Vector3(0, 2.2, 8.8)
		cam.look_at(Vector3(0, 2.6, -1))
	else:
		cam.fov = 42
		cam.position = Vector3(0, 3.0, 11.5)
		cam.look_at(Vector3(0, 2.35, -1))
	cam.current = true
	await get_tree().create_timer(float(_o("t", "1.2"))).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_o("out", "/tmp/key.png"))
	get_tree().quit()
