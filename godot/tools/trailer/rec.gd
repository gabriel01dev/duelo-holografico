extends Node
## Grava um trecho do trailer. Uso (Movie Maker):
##   godot --path . --write-movie out.avi --fixed-fps 30 res://tools/trailer/rec.tscn -- --take=menu --noupd --offline
## Cada "take" abre uma tela e a dirige sozinha por alguns segundos.

const Avatar := preload("res://core/avatar.gd")
const HERO := {"skin": 2, "face": 0, "hair": 2, "hairc": 1, "beard": 0, "h": 1.0, "top": 1, "legs": 1, "hat": 0, "cape": 3, "cloth": 1}

var take := ""
var scn: Node:
	get: return get_tree().current_scene

func _ready() -> void:
	take = Game.arg("take", "menu")
	Game.lang = Game.arg("lang", "pt")
	St.prof.nick = "Lia"
	St.set_avatar(HERO)
	St.dly.d = St.today()
	for cid in Data.creatures():
		St.col.cards[cid] = maxi(int(St.col.cards.get(cid, 0)), 3)
	St.K["dh-seen-ver"] = Game.VERSION
	St.save()
	var d := Node.new()
	d.set_script(get_script())
	d.set_meta("driver", true)
	if not has_meta("driver"):
		get_tree().root.add_child.call_deferred(d)
		return
	_run()

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _run() -> void:
	match take:
		"menu":
			Game.goto("menu")
			await _wait(6.5)
		"creator":
			Game.goto("creator")
			await _wait(1.2)
			var looks := [HERO,
				{"skin": 0, "face": 2, "hair": 12, "hairc": 8, "h": 0.94, "top": 2, "legs": 2, "ear": 2, "eyek": 2, "neck": 4, "cloth": 4, "pat": 10},
				{"skin": 6, "face": 5, "h": 1.04, "top": 4, "legs": 4, "neck": 1, "cloth": 6, "pat": 8, "back": 5},
				{"skin": 4, "face": 0, "hair": 18, "hairc": 0, "h": 1.06, "top": 3, "legs": 3, "ear": 7, "hat": 15, "cloth": 2, "pat": 9},
				{"skin": 1, "face": 1, "hair": 16, "hairc": 9, "h": 0.92, "top": 0, "legs": 0, "ear": 4, "eyek": 4, "eyec": 9, "cloth": 7, "pat": 6, "back": 4},
				{"skin": 7, "face": 4, "h": 1.0, "top": 6, "legs": 6, "hat": 17, "eyek": 1, "eyec": 7, "neck": 5, "cape": 5},
				{"skin": 3, "face": 2, "hair": 14, "hairc": 11, "h": 0.98, "top": 1, "legs": 1, "ear": 5, "eyek": 3, "hat": 14, "neck": 2, "cloth": 9, "pat": 1}]
			for i in looks.size():
				var s = scn
				s.tab = [0, 1, 1, 2, 1, 4, 3][i]
				s.cfg = Avatar.fix(looks[i])
				s.rot = -0.35
				s._preview()
				s.refresh()
				await _wait(1.0)
		"arena":
			Game.goto("arena")
			await _wait(float(Game.arg("dur", "40")))
		"story":
			Game.goto("story")
			await _wait(3.0)
			for b in scn.find_children("*", "Button", true, false):
				if b.text in ["▲", "▼", "◀", "▶", "A"]:
					b.visible = false
			await _wait(1.0)
			for st in [["down", 2.4], ["left", 1.6]]:
				if scn and "held" in scn:
					scn.held = st[0]
				await _wait(st[1])
			if scn and "held" in scn:
				scn.held = ""
			await _wait(1.0)
		"boxes":
			Game.goto("boxes")
			await _wait(7.0)
		"collection":
			Game.goto("collection")
			await _wait(1.0)
			for cid in ["c16", "c8", "c12", "c4", "c13"]:
				var s = scn
				s.sel = cid
				s.refresh()
				await _wait(1.3)
		"tower":
			Game.goto("tower")
			await _wait(4.0)
		_:
			await _wait(3.0)
	get_tree().quit()
