extends Node
## Gera os retratos das criaturas (assets/img/f/cN.png) a partir dos modelos 3D da Forja.

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/img/f"))
	var vp := SubViewport.new()
	vp.size = Vector2i(384, 384)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var w := Node3D.new()
	vp.add_child(w)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#8a90c8")
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.5
	env.environment = e
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -35, 0)
	sun.light_energy = 1.4
	w.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 150, 0)
	rim.light_energy = 1.2
	rim.light_color = Color("#9fd8ff")
	w.add_child(rim)
	var cam := Camera3D.new()
	cam.fov = 30
	w.add_child(cam)
	for i in 16:
		var id := "c%d" % (i + 1)
		var b := Beast.creature(id, 1.6, "")
		b.rotation_degrees.y = -28
		w.add_child(b)
		b.rig.set_process(false)
		b.rig.t = 0.6
		b.rig._pose(0.0)
		var box := b._aabb(b)
		var c := box.get_center()
		var ext: float = maxf(box.size.y, maxf(box.size.x, box.size.z) * 0.8)
		cam.position = c + Vector3(0, ext * 0.12, ext * 2.05)
		cam.look_at(c)
		for k in 4:
			await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.save_png("res://assets/img/f/%s.png" % id)
		print("RETRATO ", id)
		b.free()
	get_tree().quit()
