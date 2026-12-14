extends Node
## teste do St: caixas, partida, passe, loja, hash da senha
func _ready() -> void:
	var ok := true
	var h := St._pbkdf2("password".to_utf8_buffer(), "salt".to_utf8_buffer(), 4096)
	print("PBKDF2 ", h == "c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a")
	ok = ok and h == "c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a"
	print("code ", St.prof.code, " lv ", St.level(), " hero ", St.hero(), " team ", St.team())
	St.give_box("lendaria")
	var got := St.open_box()
	print("caixa ", got)
	ok = ok and got.size() == 5
	var r := St.match_end({"bot": true, "won": 3, "dmg": 200, "mg": 2}, true)
	print("partida ", r, " xp ", St.prof.xp, " passe ", St.pss.xp, " cr ", St.cr.n)
	print("missões ", St.pass_daily())
	for i in 4:
		St.match_end({"bot": true, "won": 2}, true)
	print("tier ", St.pass_tier(), " -> ", St.pass_claim(1), " | ", St.pass_claim(2))
	var sd := St.shop_daily()
	print("loja ", sd.of.keys(), " ds ", sd.get("ds"))
	print("item ", St.item_of("ch:rara"), St.item_of("hs:rafa:glacial"), St.item_of("pr"))
	print("diário ", St.dly_due(), " ", St.dly_get(), " ", St.dly_due())
	print("snap ", St.snap().length())
	print("STORE ", "OK" if ok else "FALHOU")
	get_tree().quit()
