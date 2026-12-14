extends Node
## teste de conexão com o servidor (registro, carteira, conta) — sem compras
func _ready() -> void:
	await get_tree().create_timer(0.5).timeout
	var r := await St.reg(true)
	print("REG ", r, " code ", St.prof.code, " fd ", St.acc.get("fd"))
	var w := await St.wal_sync()
	print("WAL ", w, " cr ", St.cr.n, " pr ", St.pss.get("pr"))
	var a := await St.acc_info()
	print("ACC ", a.get("ok"), " ", St.aci)
	get_tree().quit()
