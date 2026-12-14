extends SceneTree
func _init() -> void:
	var d := Migrate.read_old()
	var keys := d.keys()
	keys.sort()
	for k in keys:
		print("MIG ", k, " = ", str(d[k]).substr(0, 70), " (", str(d[k]).length(), ")")
	quit()
