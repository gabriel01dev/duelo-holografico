extends Node3D
const Avatar := preload("res://core/avatar.gd")
func cells(model: String, part: String) -> void:
	var m := Avatar._mesh(model, part)
	var arr := m.mesh.surface_get_arrays(0)
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var vx: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bb := {}
	for i in vx.size():
		var u := uv[i]
		var k := clampi(int(fposmod(u.y, 1.0) * 4), 0, 3) * 8 + clampi(int(fposmod(u.x, 1.0) * 8), 0, 7)
		var p: Vector3 = m.transform * vx[i]
		if not bb.has(k):
			bb[k] = AABB(p, Vector3.ZERO)
		else:
			bb[k] = bb[k].expand(p)
	for k in bb:
		print(part, " cell ", k, " ", bb[k].position, " .. ", bb[k].end)
func _ready() -> void:
	for f in ["Rogue", "Knight", "Mage", "Barbarian"]:
		cells(f, f + "_Head")
	cells("Rogue_Hooded", "Rogue_Head_Hooded")
	cells("Rogue", "Rogue_Body")
	get_tree().quit()
