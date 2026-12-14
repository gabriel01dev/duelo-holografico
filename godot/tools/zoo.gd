extends Node3D
## Vitrine de teste: as 16 criaturas lado a lado (--only=c5 mostra uma só, de perto; --act=attack)

func _ready() -> void:
	add_child(Env3D.environment("menu"))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, 150, 0)
	fill.light_energy = 0.5
	fill.light_color = Color("#9ab8ff")
	fill.light_specular = 0.3
	add_child(fill)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	fl.mesh = pm
	fl.material_override = Env3D.mat(Color("#2a2060"), 0.0, 0.2, 0.6)
	add_child(fl)
	var only := Game.arg("only")
	var ids: Array = []
	for i in 16:
		ids.append("c%d" % (i + 1))
	if only != "":
		ids = [only]
	var cam := Camera3D.new()
	add_child(cam)
	if ids.size() == 1:
		var b := Beast.creature(ids[0], 1.6, Game.arg("skin"))
		b.rotation_degrees.y = float(Game.arg("ry", "-30"))
		add_child(b)
		cam.position = Vector3(0, 1.25, 4.2)
		cam.fov = 34
		cam.look_at(Vector3(0, 0.8, 0))
		var ps := Game.arg("pose")
		if ps != "":
			var q := ps.split(":")
			b.rig.once(q[0])
			b.rig.act_t = float(q[1]) * b.rig.act_len
			b.rig.set_process(false)
			b.rig._pose(0.0)
			return
		var a := Game.arg("act")
		if a != "":
			await get_tree().create_timer(float(Game.arg("at", "0.5"))).timeout
			b.once(a)
		return
	for i in ids.size():
		var b := Beast.creature(ids[i], 1.3, Game.arg("skin"))
		var col := i % 8
		var row := i / 8
		b.position = Vector3((col - 3.5) * 1.75, 0, -row * 2.6)
		b.rotation_degrees.y = -25
		add_child(b)
		var l := Env3D.label3d(Data.cname(ids[i]), 40)
		l.position = b.position + Vector3(0, -0.2, 0.7)
		add_child(l)
	cam.position = Vector3(0, 4.2, 9.2)
	cam.look_at(Vector3(0, 0.6, -1.3))
	cam.fov = 52
