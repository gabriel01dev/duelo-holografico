extends "res://proto/base.gd"
## PROTÓTIPO 2 — Batalha automática de time (offline)
## Compre criaturas na loja, posicione no seu lado do tabuleiro e aperte Lutar: a batalha é automática.
## Três cópias iguais viram ★2 (mais forte). Vantagem de elemento dá +50% de dano. 3 vidas; vença 10 rodadas.

const COLS := 6
const ROWS := 3
const CELL := 2.7
const PRICE := 3
const REROLL := 1
const WIN_AT := 10
const BEATS := {"fogo": "ar", "ar": "terra", "terra": "agua", "agua": "fogo", "luz": "trevas", "trevas": "luz"}

var round_i := 0
var lives := 3
var coins := 10
var streak := 0
var mine: Array = []          # {cid, star, cell}
var units: Array = []         # em campo durante a batalha
var shop: Array = []
var fighting := false
var sel := -1                 # índice em mine selecionado para mover
var cells: Array = []         # quads do seu lado
var h_top: Label
var h_shop: GridContainer
var h_fight: Button
var h_tip: Label
var pool: Array = []

func _ready() -> void:
	base_ready()
	pool = Data.creatures().duplicate()
	if Game.portrait:
		set_cam(Vector3(0, 22, 13), Vector3(0, 0, 2.2), 62)
	else:
		set_cam(Vector3(0, 14.5, 13.0), Vector3(0, 0, 1.0), 52)
	_build()
	_hud()
	Sfx.music("arena")
	_next_round()

static func cell_pos(c: int, side: String = "p") -> Vector2:
	var col := c % COLS
	var row := c / COLS
	var x := (col - (COLS - 1) * 0.5) * CELL
	var z := 1.9 + row * CELL
	return Vector2(x, z if side == "p" else -z)

func _build() -> void:
	for c in COLS * ROWS:
		for side in ["p", "a"]:
			var P2 := cell_pos(c, side)
			var q := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(CELL * 0.92, CELL * 0.92)
			q.mesh = pm
			var m := Env3D.unlit(UI.CYAN if side == "p" else UI.ROSE, true, 0.12)
			q.material_override = m
			q.position = Vector3(P2.x, 0.03, P2.y)
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(q)
			if side == "p":
				cells.append(m)

func _hud() -> void:
	var tb := label_box("", 22, UI.YEL)
	tb.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tb.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tb.position.y = 12 if not Game.portrait else 70
	root.add_child(tb)
	h_top = tb.find_child("L", true, false)
	var bot := UI.vbox(8)
	bot.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bot.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bot.position.y = -16
	root.add_child(bot)
	h_tip = UI.label("", 15, Color(1, 1, 1, 0.85), "body", 4)
	h_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bot.add_child(h_tip)
	var row := UI.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	bot.add_child(row)
	h_shop = GridContainer.new()
	h_shop.columns = 2 if Game.portrait else 4
	h_shop.add_theme_constant_override("h_separation", 8)
	h_shop.add_theme_constant_override("v_separation", 8)
	row.add_child(h_shop)
	var side := UI.vbox(8)
	row.add_child(side)
	var rr := UI.button(Game.L("Trocar (%d)", "Reroll (%d)") % REROLL, "navy", 17)
	rr.pressed.connect(_reroll)
	side.add_child(rr)
	h_fight = UI.button(Game.L("LUTAR!", "FIGHT!"), "green", 24)
	h_fight.custom_minimum_size = Vector2(150, 64)
	h_fight.pressed.connect(_fight)
	side.add_child(h_fight)

func cap() -> int:
	return mini(8, 2 + (round_i + 1) / 2)

func _hud_upd() -> void:
	h_top.text = Game.L("Rodada %d/%d  ·  ♥ %d  ·  🪙 %d  ·  Time %d/%d", "Round %d/%d  ·  ♥ %d  ·  🪙 %d  ·  Team %d/%d") % [round_i, WIN_AT, lives, coins, mine.size(), cap()]
	h_tip.text = "" if fighting else (Game.L("Toque numa criatura sua e depois numa casa para mover · 3 iguais = ★2", "Tap your creature, then a cell to move it · 3 alike = ★2"))
	h_fight.disabled = fighting or mine.is_empty()
	for i in mini(h_shop.get_child_count(), shop.size()):
		var b: Button = h_shop.get_child(i)
		b.disabled = fighting or coins < PRICE or shop[i] == "" or (mine.size() >= cap() and not _can_merge(shop[i]))
	for c in cells.size():
		var m: StandardMaterial3D = cells[c]
		var on := sel >= 0 and int(mine[sel].cell) == c
		m.albedo_color = Color(UI.YEL.r, UI.YEL.g, UI.YEL.b, 0.45) if on else Color(UI.CYAN.r, UI.CYAN.g, UI.CYAN.b, 0.12 if not fighting else 0.05)

func _can_merge(cid: String) -> bool:
	return mine.filter(func(u): return u.cid == cid and u.star == 1).size() >= 2

# ---------- loja ----------
func _roll_shop() -> void:
	shop = []
	for i in 4:
		shop.append(pool[randi() % pool.size()])
	for ch in h_shop.get_children():
		h_shop.remove_child(ch)
		ch.queue_free()
	for i in 4:
		var cid: String = shop[i]
		var b := Button.new()
		b.custom_minimum_size = Vector2(150, 64) if not Game.portrait else Vector2(220, 60)
		var col := Data.el_color(cid)
		for k in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(k, UI.box(Color("#1a2266") if k != "disabled" else Color("#14183d"), col if k != "disabled" else Color(1, 1, 1, 0.15), 12, 3, 3))
		var v := UI.vbox(0)
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var nl := UI.label(Data.cname(cid), 17, Color.WHITE, "title", 3)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(nl)
		var el: String = Data.els(cid)[0]
		var dl := UI.label("%s · %s · 🪙%d" % [Data.eln(el), Game.L("longe", "ranged") if _ranged(cid) else Game.L("perto", "melee"), PRICE], 13, col)
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(dl)
		b.add_child(v)
		var ii := i
		b.pressed.connect(func(): _buy(ii))
		h_shop.add_child(b)
	_hud_upd()

func _reroll() -> void:
	if fighting or coins < REROLL:
		return
	coins -= REROLL
	Sfx.play("flip")
	_roll_shop()

func _buy(i: int) -> void:
	var cid: String = shop[i]
	if fighting or cid == "" or coins < PRICE:
		return
	var same: Array = mine.filter(func(u): return u.cid == cid and u.star == 1)
	if same.size() >= 2:
		# 3 iguais: viram uma ★2 (fica na casa da primeira)
		coins -= PRICE
		var keep: Dictionary = same[0]
		mine.erase(same[1])
		keep.star = 2
		Sfx.play("ach")
		banner(Data.cname(cid) + " ★2!", UI.YEL, 0.6)
	elif mine.size() < cap():
		coins -= PRICE
		mine.append({"cid": cid, "star": 1, "cell": _free_cell()})
		Sfx.play("coin")
	else:
		return
	shop[i] = ""
	(h_shop.get_child(i) as Button).modulate.a = 0.3
	_place_all()
	_hud_upd()

func _free_cell() -> int:
	for c in COLS * ROWS:
		if not mine.any(func(u): return int(u.cell) == c):
			return c
	return 0

# ---------- tabuleiro ----------
static func _ranged(cid: String) -> bool:
	return Data.els(cid)[0] in ["luz", "ar", "agua"]

func _mk_unit(cid: String, star: int, side: String, cell: int) -> Dictionary:
	var g := Data.gpow(cid) * (1.0 if star == 1 else 1.9)
	var n := Beast.creature(cid, 1.75 + 0.3 * (star - 1))
	var P2 := cell_pos(cell, side)
	n.position = Vector3(P2.x, 0, P2.y)
	n.rotation.y = PI if side == "p" else 0.0
	add_child(n)
	var bar := Env3D.label3d("", 34, UI.CYAN if side == "p" else Color("#ff5a7a"), 8)
	bar.pixel_size = 0.008
	bar.position.y = 2.2 + 0.35 * (star - 1)
	n.add_child(bar)
	if star > 1:
		var sl := Env3D.label3d("★".repeat(star), 40, UI.YEL, 8)
		sl.pixel_size = 0.01
		sl.position.y = 2.6 + 0.35 * (star - 1)
		n.add_child(sl)
	var u := {"cid": cid, "star": star, "side": side, "n": n, "bar": bar, "x": P2.x, "z": P2.y, "hp": g, "max": g,
		"atk": g * 0.11, "rng": 6.0 if _ranged(cid) else 1.7, "cd": randf_range(0.2, 0.8), "dead": false, "el": Data.els(cid)[0], "sp": 2.4}
	_bar(u)
	return u

func _bar(u: Dictionary) -> void:
	var full := clampi(int(ceil(8.0 * u.hp / u.max)), 0, 8)
	u.bar.text = "▮".repeat(full) + "▯".repeat(8 - full)

func _clear_units() -> void:
	for u in units:
		if is_instance_valid(u.n):
			u.n.queue_free()
	units = []

func _place_all() -> void:
	_clear_units()
	for m in mine:
		units.append(_mk_unit(m.cid, m.star, "p", m.cell))

func _unhandled_input(e: InputEvent) -> void:
	if auto or over or fighting:
		return
	var pos = null
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		pos = e.position
	elif e is InputEventScreenTouch and e.pressed:
		pos = e.position
	if pos == null:
		return
	var g = ground_pt(pos)
	if g == null:
		return
	var best := -1
	var bd := CELL * 0.6
	for c in COLS * ROWS:
		var d: float = cell_pos(c).distance_to(g)
		if d < bd:
			bd = d
			best = c
	if best < 0:
		sel = -1
		_hud_upd()
		return
	var who := -1
	for i in mine.size():
		if int(mine[i].cell) == best:
			who = i
	if sel < 0:
		sel = who
	else:
		if who >= 0:
			mine[who].cell = mine[sel].cell
		mine[sel].cell = best
		sel = -1
		Sfx.play("click")
		_place_all()
	_hud_upd()

# ---------- rodadas ----------
func _next_round() -> void:
	round_i += 1
	fighting = false
	sel = -1
	_place_all()
	_roll_shop()
	banner(Game.L("RODADA %d", "ROUND %d") % round_i, UI.YEL, 0.6)
	_hud_upd()
	if auto:
		_auto_shop()

func _auto_shop() -> void:
	await wait(0.6)
	for k in 3:
		for i in 4:
			if shop[i] != "" and coins >= PRICE and (mine.size() < cap() or _can_merge(shop[i])):
				_buy(i)
				await wait(0.15)
		if coins >= PRICE + REROLL and mine.size() < cap():
			_reroll()
	await wait(0.5)
	_fight()

func _enemy_team() -> Array:
	var n := cap() - (1 if round_i <= 2 else 0)
	var out := []
	var cs := COLS * ROWS
	var used := []
	for i in n:
		var c := randi() % cs
		while used.has(c):
			c = randi() % cs
		used.append(c)
		var star := 2 if randf() < clampf((round_i - 3) * 0.12, 0.0, 0.8) else 1
		out.append({"cid": pool[randi() % pool.size()], "star": star, "cell": c})
	return out

func _fight() -> void:
	if fighting or mine.is_empty():
		return
	fighting = true
	sel = -1
	_place_all()
	for e in _enemy_team():
		units.append(_mk_unit(e.cid, e.star, "a", e.cell))
	_hud_upd()
	banner(Game.L("LUTEM!", "FIGHT!"), Color("#7dff8a"), 0.5)
	Sfx.play("gong")
	var tm := 0.0
	while is_inside_tree():
		await get_tree().process_frame
		tm += get_process_delta_time()
		var lp := units.filter(func(u): return u.side == "p" and not u.dead).size()
		var la := units.filter(func(u): return u.side == "a" and not u.dead).size()
		if lp == 0 or la == 0 or tm > 35.0:
			var won := la == 0 and lp > 0
			await wait(0.8)
			_round_end(won, la)
			return

func _round_end(won: bool, left: int) -> void:
	if won:
		streak += 1
		Sfx.play("ach")
		banner(Game.L("VITÓRIA!", "VICTORY!"), Color("#7dff8a"), 0.7)
	else:
		streak = 0
		lives -= 1
		Sfx.play("lose")
		banner(Game.L("DERROTA  ♥ −1", "DEFEAT  ♥ −1"), Color("#ff5a7a"), 0.7)
	if auto:
		print("RODADA %d %s vidas=%d time=%d" % [round_i, "V" if won else "D", lives, mine.size()])
	coins += 5 + mini(streak, 3)
	_hud_upd()
	await wait(1.3)
	if lives <= 0:
		_finish(false)
	elif won and round_i >= WIN_AT:
		_finish(true)
	else:
		_next_round()

func _finish(win: bool) -> void:
	var best := int(St.col.get("proto_time", 0))
	var got := round_i if win else round_i - 1
	if got > best:
		St.col.proto_time = got
		St.save()
	end_panel(Game.L("CAMPEÃO!", "CHAMPION!") if win else Game.L("Fim de jogo", "Game over"), [
		Game.L("Rodadas: %d/%d", "Rounds: %d/%d") % [got, WIN_AT],
		Game.L("Time final: %d criaturas", "Final team: %d creatures") % mine.size(),
		Game.L("Recorde: %d", "Best: %d") % maxi(best, got)], "proto_time")

# ---------- batalha automática ----------
func _process(dt: float) -> void:
	t += dt
	cam_frame(dt)
	if not fighting:
		return
	for u in units:
		if u.dead:
			continue
		var best = null
		var bd := 1e9
		for o in units:
			if o.dead or o.side == u.side:
				continue
			var d := Vector2(o.x - u.x, o.z - u.z).length()
			if d < bd:
				bd = d
				best = o
		if best == null:
			continue
		var n: Beast = u.n
		var to := Vector2(best.x - u.x, best.z - u.z)
		n.rotation.y = atan2(to.x, to.y)
		if bd > u.rng:
			u.x += to.x / bd * u.sp * dt
			u.z += to.y / bd * u.sp * dt
			n.position = Vector3(u.x, 0, u.z)
			if n._base != "walk":
				n.play("walk")
			continue
		if n._base != "idle":
			n.play("idle")
		u.cd -= dt
		if u.cd > 0:
			continue
		u.cd = 1.0
		n.once("attack", 1.5, "idle")
		var mult := 1.5 if BEATS.get(u.el, "") == best.el else 1.0
		var dmg: float = u.atk * mult * randf_range(0.85, 1.15)
		best.hp -= dmg
		_bar(best)
		var col := Data.el_color(u.cid)
		if u.rng > 2.0:
			Env3D.bolt(self, Vector3(u.x, 1.0, u.z), Vector3(best.x, 0.8, best.z), col, 0.18)
		else:
			Env3D.burst(self, Vector3(best.x, 0.9, best.z), col, 8, 2.0)
		pop3d(("%d" % dmg) + (" !" if mult > 1 else ""), Vector3(best.x, 2.0, best.z), UI.YEL if mult > 1 else Color.WHITE, 0.008)
		Sfx.play("hit")
		if best.hp <= 0:
			best.dead = true
			var bn: Beast = best.n
			bn.once("die", 1.0)
			Env3D.burst(self, Vector3(best.x, 0.8, best.z), Data.el_color(best.cid), 20, 3.0)
			var tt := bn.create_tween()
			tt.tween_interval(0.6)
			tt.tween_property(bn, "scale", Vector3.ONE * 0.01, 0.3)
