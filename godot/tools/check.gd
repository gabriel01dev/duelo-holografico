extends Node
## Carrega todos os scripts para encontrar erros de compilação.
func _ready() -> void:
	var bad := 0
	for p in _walk("res://"):
		var s = load(p)
		if s == null or (s is GDScript and not s.can_instantiate()):
			print("FALHOU ", p)
			bad += 1
	print("CHECK OK" if bad == 0 else "CHECK ERROS: %d" % bad)
	get_tree().quit()

func _walk(d: String) -> Array:
	var out := []
	var da := DirAccess.open(d)
	for f in da.get_files():
		if f.ends_with(".gd"):
			out.append(d.path_join(f))
	for sd in da.get_directories():
		if not sd.begins_with("."):
			out += _walk(d.path_join(sd))
	return out
