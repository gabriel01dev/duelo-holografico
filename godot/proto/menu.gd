extends Node3D
## Tela dos protótipos de mecânica nova (só offline). Escolha um, jogue e compare.

const MODES := [
	["proto_defesa", ["Defesa de Portais", "Portal Defense"], ["Ondas de criaturas marcham até os seus 3 portais. Arremesse esferas em tempo real; as capturadas viram defensoras. Escolha melhorias a cada 2 ondas.", "Waves of creatures march to your 3 portals. Throw spheres in real time; captured ones become defenders. Pick upgrades every 2 waves."], "proto_def", ["Recorde: %d ondas", "Best: %d waves"], Color("#38d6ff")],
	["proto_time", ["Batalha de Time", "Team Battle"], ["Compre criaturas, posicione no tabuleiro e aperte Lutar: a batalha é automática. 3 iguais viram ★2. Vença 10 rodadas com 3 vidas.", "Buy creatures, place them on the board and press Fight: the battle is automatic. 3 alike become ★2. Win 10 rounds with 3 lives."], "proto_time", ["Recorde: %d rodadas", "Best: %d rounds"], Color("#ffd23f")],
	["proto_corrida", ["Corrida de Esferas", "Sphere Race"], ["Você é a esfera! 7 voltas em volta da ilha contra 3 rivais. Turbos, rampas, pinos e cristais de impulso.", "You are the sphere! 7 laps around the island against 3 rivals. Turbos, ramps, bumpers and boost crystals."], "proto_race", ["Melhor tempo: %.1f s", "Best time: %.1f s"], Color("#ff4f7b")],
]

func _ready() -> void:
	add_child(Env3D.environment("lobby"))
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2, 6)
	add_child(cam)
	var cl := CanvasLayer.new()
	add_child(cl)
	var ui := Control.new()
	ui.theme = UI.theme()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(ui)
	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ui.add_child(sc)
	var v := UI.vbox(16)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(UI.margin(v, 24, 80 if Game.portrait else 20, 24, 24))
	var top := UI.hbox(14)
	var back := UI.button("←", "navy", 26)
	back.custom_minimum_size = Vector2(56, 56)
	back.pressed.connect(func(): Game.goto("menu"))
	top.add_child(back)
	var tl := UI.label(Game.L("Novos modos (teste)", "New modes (test)"), 34, UI.YEL, "title", 4)
	top.add_child(tl)
	v.add_child(top)
	var sub := UI.label(Game.L("Protótipos de uma mecânica nova, só offline. Jogue os três e diga qual é mais divertido.", "Prototypes of a new core mechanic, offline only. Play all three and say which is most fun."), 17, Color(1, 1, 1, 0.8))
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sub)
	var g := GridContainer.new()
	g.columns = 1 if Game.portrait else 3
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 16)
	v.add_child(g)
	for M in MODES:
		var col: Color = M[5]
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", UI.box(Color("#1a2266"), col, 18, 3, 5))
		pc.custom_minimum_size = Vector2(0 if Game.portrait else 380, 0)
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cv := UI.vbox(10)
		pc.add_child(UI.margin(cv, 18, 16, 18, 16))
		cv.add_child(UI.label(St.L(M[1]), 28, col, "title", 3))
		var d := UI.label(St.L(M[2]), 16, Color(1, 1, 1, 0.85))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size.y = 90 if not Game.portrait else 0
		cv.add_child(d)
		var rec = St.col.get(M[3], 0)
		if float(rec) > 0:
			cv.add_child(UI.label(St.L(M[4]) % rec, 15, UI.YEL))
		var b := UI.button(Game.L("Jogar", "Play"), "green", 22)
		var scene: String = M[0]
		b.pressed.connect(func(): Game.goto(scene))
		cv.add_child(b)
		g.add_child(pc)
