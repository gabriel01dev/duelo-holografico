extends Node
func _ready() -> void:
	await get_tree().process_frame
	print("MIG2 migrated=", St.migrated, " code=", St.prof.code, " nick=", St.prof.nick, " tr=", St.prof.tr, " col=", St.col, " acc.k=", St.acc.get("k"))
	get_tree().quit()
