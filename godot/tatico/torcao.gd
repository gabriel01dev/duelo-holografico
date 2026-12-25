extends SkeletonModifier3D
## Gira o tronco do agente ao contrário do quadril: as pernas seguem o movimento e o peito continua mirando.

var owner_agent: Node

func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or owner_agent == null:
		return
	var tw: float = owner_agent.twist
	if absf(tw) < 0.001:
		return
	var a := -tw / 3.0
	for b in owner_agent._spine:
		var par := sk.get_bone_parent(b)
		var pg := sk.get_bone_global_pose(par).basis.orthonormalized()
		var local := Basis(sk.get_bone_pose_rotation(b))
		var nl := pg.inverse() * Basis(Vector3.UP, a) * pg * local
		sk.set_bone_pose_rotation(b, nl.get_rotation_quaternion())
