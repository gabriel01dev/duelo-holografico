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
			var looks := [HERO, {"skin": 4, "face": 1, "hair": 3, "hairc": 3, "beard": 1, "h": 1.08, "top": 3, "legs": 3, "hat": 0, "cape": 4, "cloth": 0},
				{"skin": 0, "face": 2, "hair": 1, "hairc": 8, "h": 0.94, "top": 2, "legs": 2, "hat": 1, "cape": 2, "cloth": 4},
				{"skin": 5, "face": 0, "hair": 2, "hairc": 6, "h": 1.0, "top": 0, "legs": 0, "hat": 4, "cape": 1, "cloth": 3},
				{"skin": 1, "face": 1, "hair": 3, "hairc": 5, "beard": 1, "h": 1.1, "top": 1, "legs": 1, "hat": 2, "cape": 3, "cloth": 2},
				{"skin": 3, "face": 2, "hair": 1, "hairc": 7, "h": 0.9, "top": 2, "legs": 0, "hat": 0, "cape": 0, "cloth": 6}]
			for i in looks.size():
				var s = scn
				s.tab = [0, 2, 3, 1, 3, 2][i]
				s.cfg = Avatar.fix(looks[i])
				s.rot = -0.35
				s._preview()
				s.refresh()
				await _wait(1.1)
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
