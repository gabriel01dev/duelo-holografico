extends Node
func _ready() -> void:
	var m := PMatch.new()
	m.setup(["c1","c2","c3"], ["c4","c5","c6"], ["l1","l5","l9"], ["l2","l6","l10"], ["a11","a16","a17"], ["a12","a15","a20"])
	for i in 9:
		m.field[i] = {"gid": "l1", "owner": "p", "open": false}
	var ok := 0
	var tot := 0
	var t0 := Time.get_ticks_msec()
	for cid in ["c1", "c4", "c12"]:
		for sh in PMatch.SHOTS:
			for i in 9:
				var sol := m.solve(cid, sh, PMatch.START.p, PMatch.SLOTS[i])
				var e := m.simulate(sol.k, PMatch.START.p, sol.th, sol.p * sol.k.vmax, [])
				tot += 1
				if m.slot_at(e.x, e.z) == i:
					ok += 1
				else:
					print("miss ", cid, " ", sh.id, " slot ", i, " -> ", m.slot_at(e.x, e.z), " ", Vector2(e.x, e.z))
	print("solve hits %d/%d in %d ms" % [ok, tot, Time.get_ticks_msec() - t0])
	# titã
	var so := m.solve("c1", PMatch.SHOTS[0], PMatch.START.p, PMatch.TIT_AIM, true)
	var e2 := m.simulate(so.k, PMatch.START.p, so.th, so.p * so.k.vmax, [])
	print("titan ride: ", e2.rode, " end ", Vector2(e2.x, e2.z), " slot ", m.slot_at(e2.x, e2.z))
	t0 = Time.get_ticks_msec()
	m.units.p[0].state = "field"; m.units.p[0].slot = 4; m.units.p[0].pos = PMatch.SLOTS[4]
	var jp := m.ai_jump_plan(m.units.a[0], 4, "a")
	print("jump plan ", jp.get("slot"), " ", jp.get("p"), " in ", Time.get_ticks_msec() - t0, " ms")
	t0 = Time.get_ticks_msec()
	var hp := m.ai_hit_plan(m.units.a[0], "a")
	print("hit plan ", hp.get("kind"), " ", hp.get("p"), " in ", Time.get_ticks_msec() - t0, " ms")
	var B := {"slot": 4, "gate": {"gid": "l1", "owner": "p"}, "att": "a", "acts": [], "u": {"p": [m.units.p[0]], "a": [m.units.a[0]]}}
	print("totals ", m.totals(B).g, " ai hab ", m.ai_pick_hab(B, "a"))
	get_tree().quit()
