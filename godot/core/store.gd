extends Node
const Avatar := preload("res://core/avatar.gd")
## Progresso do jogador, economia e conta — no mesmo formato do jogo HTML (chaves "dh-*"),
## para que o progresso salvo na nuvem funcione nas duas versões.

signal changed(what: String)
signal toast(msg: String)

const API := "https://holobeasts.pages.dev/api/v1"
const SAVE := "user://store.json"
const SYNC_KEYS := ["dh-col", "dh-cos", "dh-deck", "dh-decks", "dh-f6", "dh-friends", "dh-pass", "dh-prof", "dh-shop", "dh-tower", "dh-tut", "dh-daily"]
const LOCAL_KEYS := ["dh-cr", "dh-acc", "dh-pteam", "dh-ball"]

# ---------- tabelas (iguais às do jogo HTML) ----------
const RAR := {
	"c": {"n": ["Comum", "Common"], "c": Color("#b4c4cf"), "w": 60},
	"r": {"n": ["Raro", "Rare"], "c": Color("#4fa8ff"), "w": 28},
	"e": {"n": ["Épico", "Epic"], "c": Color("#c46bff"), "w": 10},
	"l": {"n": ["Lendário", "Legendary"], "c": Color("#ffb32e"), "w": 2},
	"m": {"n": ["Mítica", "Mythic"], "c": Color("#ff4fd8"), "w": 0},
}
const RORD := ["c", "r", "e", "l"]
const RTY := {"c1": "c", "c3": "c", "c7": "c", "c10": "c", "c12": "c", "c14": "c", "c2": "r", "c5": "r", "c9": "r", "c11": "r", "c15": "r", "c4": "e", "c6": "e", "c13": "e", "c8": "l", "c16": "l",
	"g1": "c", "g2": "c", "g3": "c", "g5": "c", "g7": "c", "g10": "c", "g4": "r", "g9": "r", "g6": "e", "g8": "l",
	"w1": "c", "w2": "c", "w3": "r", "w6": "r", "w4": "e", "w5": "l"}
const START := ["c1", "c3", "c7", "c10", "c12", "c14", "g1", "g2", "g3", "g5", "g7", "g10", "w1", "w2"]
const LVN := [0, 1, 3, 6, 11, 20]
const LVMAX := 5
const BOX := {
	"comum": {"n": ["Caixa Comum", "Common Box"], "k": 3, "w": {"c": 60, "r": 28, "e": 10, "l": 2}, "c": Color("#4fa8ff"), "min": ""},
	"rara": {"n": ["Caixa Rara", "Rare Box"], "k": 4, "w": {"c": 42, "r": 38, "e": 16, "l": 4}, "c": Color("#c46bff"), "min": "r"},
	"lendaria": {"n": ["Caixa Lendária", "Legendary Box"], "k": 5, "w": {"c": 30, "r": 40, "e": 22, "l": 8}, "c": Color("#ffb32e"), "min": "e"},
}
const SEASON := {"n": ["Temporada 1 · Despertar Holográfico", "Season 1 · Holo Awakening"], "end": "2027-01-31", "per": 100}
const PREW := [{}, {"box": "comum"}, {"cp": 2}, {"box": "rara"}, {"cp": 3}, {"it": "w3"}, {"box": "comum"}, {"cp": 3}, {"box": "rara"}, {"cp": 4}, {"it": "c13"},
	{"box": "comum"}, {"cp": 4}, {"box": "rara"}, {"cp": 5}, {"box": "rara"}, {"box": "comum"}, {"cp": 5}, {"box": "rara"}, {"cp": 6}, {"it": "w4"},
	{"box": "rara"}, {"cp": 6}, {"box": "lendaria"}, {"cp": 8}, {"box": "lendaria"}, {"box": "rara"}, {"cp": 8}, {"box": "lendaria"}, {"cp": 10}, {"it": "c16"}]
const PTIERS := 30
const HSPREM := ["rafa:glacial", "iara:cristal", "dante:magma", "yumi:eclipse", "kael:holo", "dante:ouro"]
const MPOOL := [
	{"id": "win", "n": ["Vença 1 partida", "Win 1 match"], "k": "win", "g": 1, "xp": 150},
	{"id": "play2", "n": ["Jogue 2 partidas", "Play 2 matches"], "k": "play", "g": 2, "xp": 100},
	{"id": "duel4", "n": ["Vença 4 duelos na arena", "Win 4 arena duels"], "k": "duel", "g": 4, "xp": 100},
	{"id": "dmg400", "n": ["Cause 400 de dano", "Deal 400 damage"], "k": "dmg", "g": 400, "xp": 100},
	{"id": "sup3", "n": ["Acerte 3 golpes super efetivos", "Land 3 super-effective hits"], "k": "sup", "g": 3, "xp": 90},
	{"id": "mg3", "n": ["Lance 3 magias", "Cast 3 spells"], "k": "mg", "g": 3, "xp": 80},
	{"id": "box1", "n": ["Abra 1 caixa", "Open 1 box"], "k": "box", "g": 1, "xp": 60},
	{"id": "duel8", "n": ["Vença 8 duelos na arena", "Win 8 arena duels"], "k": "duel", "g": 8, "xp": 160},
	{"id": "ult2", "n": ["Use 2 Golpes Supremos", "Use 2 Super Moves"], "k": "sup9", "g": 2, "xp": 110},
	{"id": "tw3", "n": ["Vença 3 andares da Torre", "Win 3 Tower floors"], "k": "tower", "g": 3, "xp": 130},
]
const SKINS := [
	{"id": "eclipse", "n": ["Eclipse", "Eclipse"], "r": "r", "q": {"clv": 2}},
	{"id": "glacial", "n": ["Glacial", "Glacial"], "r": "r", "q": {"clv": 3}},
	{"id": "magma", "n": ["Magma", "Magma"], "r": "e", "q": {"clv": 4}},
	{"id": "cristal", "n": ["Cristal", "Crystal"], "r": "e", "q": {"tw": 5}},
	{"id": "holo", "n": ["Holográfica", "Holographic"], "r": "l", "q": {"clv": 5}},
	{"id": "ouro", "n": ["Dourada", "Golden"], "r": "l", "q": {"tw": 10}},
]
const HSK := ["eclipse", "glacial", "magma", "cristal", "holo", "ouro"]
const MYK := ["inferno", "galaxia", "tempestade", "espectral", "sakura", "abissal", "solar", "glitch"]
const HSP := {"r": 250, "e": 450, "l": 750, "m": 900}
const CSP := {"r": 120, "e": 240, "l": 480, "m": 600}
const CHP := {"comum": 80, "rara": 200, "lendaria": 500}
const PR_PRICE := 500
const PACKS := [{"id": "p1", "cr": 100, "b": 0, "p": "4,90", "lv": 1, "tag": ""}, {"id": "p2", "cr": 500, "b": 50, "p": "24,90", "lv": 2, "tag": "Popular"}, {"id": "p3", "cr": 1000, "b": 200, "p": "49,90", "lv": 2, "tag": ""}, {"id": "p4", "cr": 2000, "b": 600, "p": "99,90", "lv": 3, "tag": "Melhor valor"}]
const BGS := [
	{"id": "saguao", "n": "Saguão Holográfico", "q": {}}, {"id": "floresta", "n": "Floresta Viva", "q": {}},
	{"id": "outono", "n": "Bosque de Outono", "q": {"lv": 2}}, {"id": "pantano", "n": "Pântano Nebuloso", "q": {"lv": 3}},
	{"id": "recife", "n": "Recife de Coral", "q": {"lv": 4}}, {"id": "pinhal", "n": "Pinhal Gelado", "q": {"lv": 5}},
	{"id": "cemiterio", "n": "Cemitério Antigo", "q": {"lv": 7}}, {"id": "masmorra", "n": "Masmorra", "q": {"wins": 10}},
	{"id": "cratera", "n": "Cratera Vulcânica", "q": {"tw": 5}}, {"id": "torres", "n": "Torres do Crepúsculo", "q": {"pass": 5}},
	{"id": "vitoria", "n": "Aurora da Vitória", "q": {"tw": 10}},
]
const DLY_R := ["comum", "comum", "rara", "comum", "rara", "comum", "lendaria"]
const LIGAS := [[0, "Bronze", Color("#d9935a")], [300, "Prata", Color("#cfdcec")], [700, "Ouro", Color("#ffc93c")], [1200, "Cristal", Color("#6fe3ff")], [2000, "Lenda", Color("#ff7ad9")]]
const AVC := [Color("#4ff0ff"), Color("#ff5c8a"), Color("#ffd166"), Color("#7dffa8"), Color("#b48cff"), Color("#ff9a4a")]

# ---------- estado (o mesmo de localStorage no HTML) ----------
var K := {}
var prof: Dictionary
var col: Dictionary
var cos: Dictionary
var pss: Dictionary
var shop: Dictionary
var cr: Dictionary
var acc: Dictionary
var dly: Dictionary
var twr: Dictionary
var aci := {"ok": false, "u": null, "g": false, "sts": 0, "gon": false}
var ws_ok := false
var offline := false   # testes automáticos: nada vai para o servidor

func _ready() -> void:
	offline = (Game.arg("auto") != "" or Game.arg("shot") != "" or Game.arg("offline") != "") and Game.arg("online") == "" or OS.get_environment("HB_OFFLINE") != ""
	toast.connect(Game.toast)
	_load()
	if K.is_empty():
		_migrate_old()
	_ensure()
	if not offline:
		_boot_sync.call_deferred()

# ================= armazenamento =================
func _load() -> void:
	var src := SAVE if FileAccess.file_exists(SAVE) else SAVE + ".tmp"
	if FileAccess.file_exists(src):
		var d = JSON.parse_string(FileAccess.get_file_as_string(src))
		if typeof(d) != TYPE_DICTIONARY:
			# arquivo estragado: guarda uma cópia antes de começar de novo
			DirAccess.copy_absolute(ProjectSettings.globalize_path(src), ProjectSettings.globalize_path("user://store.bad.json"))
		if typeof(d) == TYPE_DICTIONARY:
			for k in d:
				var v = JSON.parse_string(str(d[k])) if typeof(d[k]) == TYPE_STRING else d[k]
				if v != null:
					K[k] = _ints(v)

## primeira vez na versão nova: traz o progresso da versão antiga (página do app) deste aparelho
var migrated := 0
func _migrate_old() -> void:
	var old := {}
	if Game.arg("auto") == "" and Game.arg("shot") == "":
		old = Migrate.read_old()
	for k in old:
		var js := JSON.new()
		if js.parse(str(old[k])) == OK and js.data != null:
			K[k] = _ints(js.data)
		else:
			K[k] = str(old[k])
	migrated = old.size()
	if migrated:
		print("migração: ", migrated, " chaves da versão antiga")
		_write_now()

func _write_now() -> void:
	var out := {}
	for k in K:
		out[k] = JSON.stringify(K[k])
	_write(out)

## números inteiros do JSON voltam como int (JSON só tem float)
func _ints(v):
	if v is float and v == floor(v) and absf(v) < 1e15:
		return int(v)
	if v is Dictionary:
		for k in v:
			v[k] = _ints(v[k])
	elif v is Array:
		for i in v.size():
			v[i] = _ints(v[i])
	return v

func save() -> void:
	K["dh-prof"] = prof
	K["dh-col"] = col
	K["dh-cos"] = cos
	K["dh-pass"] = pss
	K["dh-shop"] = shop
	K["dh-cr"] = cr
	K["dh-acc"] = acc
	K["dh-daily"] = dly
	K["dh-tower"] = twr
	var out := {}
	for k in K:
		out[k] = JSON.stringify(K[k])
	_write(out)
	_push_later()

## grava num arquivo temporário e troca de uma vez (não corrompe se o jogo fechar no meio)
func _write(out: Dictionary) -> void:
	var tmp := SAVE + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(out))
	f.close()
	var d := DirAccess.open("user://")
	if d:
		if d.file_exists(SAVE.get_file()):
			d.remove(SAVE.get_file())
		d.rename(tmp.get_file(), SAVE.get_file())

func _dict(k: String) -> Dictionary:
	var v = K.get(k)
	return v if v is Dictionary else {}

func _ensure() -> void:
	prof = _dict("dh-prof")
	if not prof.has("code") or not str(prof.code).begins_with("DH-"):
		var c := _rand(6)
		var p0 := {"nick": "Duelista " + c.substr(0, 3), "col": 0, "xp": 0, "w": 0, "l": 0, "ow": 0, "ol": 0, "best": 0, "streak": 0, "tr": 0}
		p0.merge(prof, true)
		p0.code = "DH-" + c
		prof = p0
	for k in ["xp", "w", "l", "ow", "ol", "best", "streak", "tr", "col"]:
		prof[k] = int(prof.get(k, 0))
	col = _dict("dh-col")
	if not col.has("cards") or not (col.cards is Dictionary):
		col = {"v": 1, "cards": {}, "boxes": [], "tutBox": 0}
	for id in START:
		if int(col.cards.get(id, 0)) <= 0:
			col.cards[id] = 1
	if not (col.get("boxes") is Array):
		col.boxes = []
	cos = _dict("dh-cos")
	if not BGS.any(func(b): return b.id == cos.get("bg", "")):
		cos.bg = "saguao"
	for k in ["sk", "hs"]:
		if not (cos.get(k) is Dictionary):
			cos[k] = {}
	for k in ["hown", "cown"]:
		if not (cos.get(k) is Array):
			cos[k] = []
	# skin que estava no duelista antigo passa para o personagem
	if not cos.hs.has("me") and not cos.hs.is_empty():
		var old_av := str(_dict("dh-decks").get("list", [{}])[0].get("av", "")) if not _dict("dh-decks").get("list", []).is_empty() else ""
		cos.hs["me"] = cos.hs.get(old_av, cos.hs.values()[0])
	pss = _dict("dh-pass")
	if int(pss.get("v", 0)) != 1:
		pss = {"v": 1, "xp": 0, "got": [], "daily": null}
	if not (pss.get("got") is Array):
		pss.got = []
	if not (pss.get("pg") is Array):
		pss.pg = []
	shop = _dict("dh-shop")
	if not (shop.get("got") is Array):
		shop.got = []
	if not (shop.get("of") is Dictionary):
		shop.of = {}
	cr = _dict("dh-cr")
	cr.n = maxi(0, int(cr.get("n", 0)))
	if not (cr.get("paid") is Array):
		cr.paid = []
	if not (cr.get("q") is Array):
		cr.q = []
	cr.fw = str(cr.get("fw", ""))
	acc = _dict("dh-acc")
	if not (acc.get("k") is String) or str(acc.k).length() != 32:
		acc.k = _hex(16)
	dly = _dict("dh-daily")
	if not dly.has("d"):
		dly = {"d": "", "n": 0}
	twr = _dict("dh-tower")
	if not twr.has("best"):
		twr = {"best": 0, "done": []}
	# migra o perfil da primeira versão Godot (perfil.json)
	var old: Dictionary = Game.old_prof
	if not old.is_empty() and not prof.get("gmig", false):
		prof.gmig = true
		if str(old.get("nick", "")) != "":
			prof.nick = old.nick
		var t: Array = old.get("team", [])
		if t.size() == 3:
			set_team(t, old.get("gates", []), old.get("habs", []))
		if old.has("hero"):
			set_hero(str(old.hero))
	save()

func _rand(n: int) -> String:
	var ch := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var s := ""
	for i in n:
		s += ch[randi() % ch.length()]
	return s

func _hex(n: int) -> String:
	var b := Crypto.new().generate_random_bytes(n)
	return b.hex_encode()

func L(pair) -> String:
	if pair is Array:
		return pair[1] if Game.lang == "en" and pair.size() > 1 else pair[0]
	return str(pair)

static func today() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [d.year, d.month, d.day]

static func yesterday() -> String:
	var t: float = Time.get_unix_time_from_system() - 86400.0 + Time.get_time_zone_from_system().bias * 60.0
	var d := Time.get_date_dict_from_unix_time(int(t))
	return "%04d-%02d-%02d" % [d.year, d.month, d.day]

# ================= perfil =================
static func lv_of(xp: int) -> Dictionary:
	var lv := 1
	var need := 300
	while xp >= need:
		xp -= need
		lv += 1
		need = 300 * lv
	return {"lv": lv, "cur": xp, "need": need}

func level() -> int:
	return lv_of(int(prof.xp)).lv

static func liga_of(t: int) -> Array:
	var r: Array = LIGAS[0]
	for x in LIGAS:
		if t >= int(x[0]):
			r = x
	return r

func av_color() -> Color:
	return AVC[int(prof.get("col", 0)) % AVC.size()]

func set_nick(n: String) -> void:
	n = n.strip_edges().substr(0, 18)
	if n == "":
		return
	prof.nick = n
	save()
	changed.emit("prof")
	reg(true)

# ---------- personagem (duelista do jogador) ----------
func hero() -> String:
	return "me"

func has_avatar() -> bool:
	return str(prof.get("av", "")) != ""

func avatar() -> Dictionary:
	return Avatar.unpack(str(prof.get("av", ""))) if has_avatar() else Avatar.defaults()

func set_avatar(c: Dictionary) -> void:
	prof.av = Avatar.pack(c)
	save()
	changed.emit("hero")

## id para mandar ao rival (aparência + skin)
func hero_net() -> String:
	return Avatar.net_id(avatar(), hs_cur("me"))

func set_hero(av: String) -> void:
	if not Data.HERO_MDL.has(av):
		return
	var d := _dict("dh-decks")
	var lst: Array = d.get("list", [])
	var act := int(d.get("act", 0))
	if lst.is_empty():
		lst = [{"name": "Meu deck", "cri": [], "eq": [], "mug": [], "atq": [], "loc": [], "av": av, "wp": "w1"}]
		act = 0
	if act >= lst.size():
		act = 0
	lst[act].av = av
	d.list = lst
	d.act = act
	K["dh-decks"] = d
	save()
	changed.emit("hero")

func team() -> Dictionary:
	var t := _dict("dh-pteam")
	var tm: Array = t.get("team", [])
	var ok := tm.size() == 3
	for id in tm:
		if not Data.CARD.has(str(id)) or not str(id).begins_with("c"):
			ok = false
	if not ok:
		tm = ["c1", "c2", "c3"]
	return {"team": tm, "gates": Data.fix_gates(t.get("gates", []), tm), "habs": Data.fix_habs(t.get("habs", []), tm)}

func set_team(tm: Array, gates: Array, habs: Array) -> void:
	K["dh-pteam"] = {"team": tm.duplicate(), "gates": Data.fix_gates(gates, tm), "habs": Data.fix_habs(habs, tm)}
	save()
	changed.emit("team")

func team_power(tm: Array = []) -> int:
	if tm.is_empty():
		tm = team().team
	var s := 0
	for id in tm:
		s += Data.gpow(id)
	return s

func ball() -> Dictionary:
	var v := _dict("dh-ball")
	if not v.has("c"):
		v = {"c": "el", "own": []}
	if not (v.get("own") is Array):
		v.own = []
	return v

## esferas especiais: Dourada (nível 10), Arco-íris (20 vitórias), Galáxia (Passe nível 15)
func ball_req(id: String) -> String:
	var b := ball()
	if b.own.has(id):
		return ""
	match id:
		"ouro":
			return cos_req({"lv": 10})
		"arco":
			return cos_req({"wins": 20})
		"galaxia":
			return cos_req({"pass": 15})
	var B := Data.ball_def(id)
	if B.has("lv"):
		var r := cos_req({"lv": int(B.lv)})
		return r + (Game.L(" ou Loja", " or Shop") if r != "" else "")
	return ""

func set_ball(id: String) -> void:
	var v := ball()
	v.c = id
	K["dh-ball"] = v
	save()

# ================= coleção =================
func copies(id: String) -> int:
	return int(col.cards.get(id, 0))

func owned(id: String) -> bool:
	return not RTY.has(id) or copies(id) > 0

func card_lv(id: String) -> int:
	var n := copies(id)
	var l := 0
	for i in range(1, LVMAX + 1):
		if n >= LVN[i]:
			l = i
	return maxi(1, l)

func lv_prog(id: String) -> Dictionary:
	var l := card_lv(id)
	var n := copies(id)
	if l >= LVMAX:
		return {"l": l, "max": true, "cur": 1, "need": 1}
	return {"l": l, "max": false, "cur": n - LVN[l], "need": LVN[l + 1] - LVN[l]}

func rty(id: String) -> String:
	return RTY.get(id, "c")

func item_name(id: String) -> String:
	if Data.CARD.has(id):
		return str(Data.CARD[id].n)
	for w in Data.RAW.get("WEAP", []):
		if w.id == id:
			return str(w.n)
	for a in Data.AVS:
		if a.id == id:
			return str(a.n)
	return id

func item_kind(id: String) -> String:
	if Data.CARD.has(id):
		return Game.L("Criatura", "Creature") if Data.CARD[id].t == "cri" else Game.L("Equipamento", "Gear")
	for w in Data.RAW.get("WEAP", []):
		if w.id == id:
			return Game.L("Arma", "Weapon")
	return Game.L("Duelista", "Duelist")

func is_cri(id: String) -> bool:
	return Data.CARD.has(id) and Data.CARD[id].t == "cri"

func give_box(t: String, why: String = "") -> void:
	col.boxes.append({"t": t, "why": why})
	save()
	changed.emit("boxes")

func roll_rar(w: Dictionary, mn: String = "") -> String:
	var tot := 0.0
	for k in RORD:
		tot += float(w[k])
	var x := randf() * tot
	var r := "c"
	for k in RORD:
		if x < float(w[k]):
			r = k
			break
		x -= float(w[k])
	if mn != "" and RORD.find(r) < RORD.find(mn):
		r = mn
	return r

func roll_item(r: String) -> String:
	var cat := randf()
	var kind := "cri" if cat < 0.6 else "eq" if cat < 0.82 else "w"
	var pool := _pool(r, kind)
	if pool.is_empty():
		pool = _pool(r, "cri")
	return pool[randi() % pool.size()]

func _pool(r: String, kind: String) -> Array:
	var out := []
	for id in RTY:
		if RTY[id] != r:
			continue
		var k := "cri" if is_cri(id) else "eq" if Data.CARD.has(id) else "av" if Data.HERO_MDL.has(id) else "w"
		if k == kind:
			out.append(id)
	return out

## abre a primeira caixa: devolve [{id, r, isNew, lvUp, dup}]
func open_box() -> Array:
	if col.boxes.is_empty():
		return []
	var b: Dictionary = col.boxes.pop_front()
	var B: Dictionary = BOX.get(b.get("t", "comum"), BOX.comum)
	var fx: Array = b.get("fix", []) if b.get("fix") is Array else []
	var out := []
	var n: int = fx.size() if not fx.is_empty() else int(B.k)
	for i in n:
		var r: String = str(fx[i].r) if not fx.is_empty() else roll_rar(B.w, B.min if i == 0 else "")
		var id: String = str(fx[i].id) if not fx.is_empty() else roll_item(r)
		var had := copies(id)
		var lv0 := card_lv(id)
		if had == 0 or is_cri(id):
			col.cards[id] = had + 1
			out.append({"id": id, "r": r, "isNew": had == 0, "lvUp": is_cri(id) and card_lv(id) > lv0})
		else:
			var tg := _low_cri()
			var l0 := card_lv(tg)
			col.cards[tg] = copies(tg) + 2
			out.append({"id": id, "r": r, "dup": tg, "lvUp": card_lv(tg) > l0})
	pass_ev("box", 1)
	save()
	changed.emit("boxes")
	return out

## criatura do time com menor nível (recebe cópias repetidas)
func _low_cri() -> String:
	var tm: Array = team().team.duplicate()
	tm.sort_custom(func(a, b): return card_lv(a) < card_lv(b) or (card_lv(a) == card_lv(b) and copies(a) < copies(b)))
	for id in tm:
		if card_lv(id) < LVMAX:
			return id
	return tm[0]

static func box_for(lv: int) -> String:
	return "lendaria" if lv % 10 == 0 else "rara" if lv % 3 == 0 else "comum"

func free_box() -> void:
	var x := randf()
	var t := "lendaria" if x < 0.07 else "rara" if x < 0.35 else "comum"
	col.boxes.push_front({"t": t, "why": Game.L("Caixa grátis", "Free box")})
	save()
	changed.emit("boxes")

# ================= prêmio diário =================
func dly_due() -> bool:
	return str(dly.get("d", "")) != today()

func dly_next() -> int:
	return int(dly.get("n", 0)) + 1 if str(dly.get("d", "")) == yesterday() else 1

## resgata o prêmio do dia: devolve o tipo da caixa
func dly_get() -> String:
	if not dly_due():
		return ""
	var n := dly_next()
	var i := (n - 1) % 7
	dly = {"d": today(), "n": n}
	give_box(DLY_R[i], Game.L("Prêmio diário · dia %d", "Daily reward · day %d") % (i + 1))
	cr_add(10, "dly")
	save()
	return DLY_R[i]

# ================= passe =================
func pass_daily() -> Dictionary:
	var d := today()
	var dd = pss.get("daily")
	if not (dd is Dictionary) or str(dd.get("d", "")) != d:
		var h := 0
		for ch in d:
			h = (h * 31 + ch.unicode_at(0)) & 0xFFFFFFFF
		var pool := MPOOL.duplicate()
		var m := []
		while m.size() < 3:
			h = (h * 1103515245 + 12345) & 0xFFFFFFFF
			var x: Dictionary = pool[h % pool.size()]
			pool.erase(x)
			m.append({"id": x.id, "p": 0, "c": 0})
		pss.daily = {"d": d, "m": m}
		save()
	return pss.daily

func mission(id: String) -> Dictionary:
	for M in MPOOL:
		if M.id == id:
			return M
	return {}

func pass_tier() -> int:
	return mini(PTIERS, int(pss.xp) / int(SEASON.per))

func pass_ready() -> int:
	var n := 0
	for t in range(1, pass_tier() + 1):
		if not pss.got.has(t):
			n += 1
		if pss.get("pr", 0) and not pss.pg.has(t):
			n += 1
	for x in pass_daily().m:
		var M := mission(x.id)
		if not M.is_empty() and int(x.p) >= int(M.g) and not int(x.c):
			n += 1
	return n

func pass_add(xp: int) -> void:
	if xp <= 0:
		return
	var t0 := pass_tier()
	pss.xp = int(pss.xp) + xp
	save()
	if pass_tier() > t0:
		toast.emit(Game.L("Passe de Batalha: nível %d! Resgate sua recompensa.", "Battle Pass: tier %d! Claim your reward.") % pass_tier())
	changed.emit("pass")

func pass_ev(k: String, n: int) -> void:
	if n <= 0:
		return
	var D := pass_daily()
	var ch := false
	for x in D.m:
		var M := mission(x.id)
		if not M.is_empty() and M.k == k and int(x.p) < int(M.g):
			x.p = mini(int(M.g), int(x.p) + n)
			ch = true
			if int(x.p) >= int(M.g):
				toast.emit(Game.L("Missão completa: ", "Mission complete: ") + L(M.n))
	if ch:
		save()
		changed.emit("pass")

func mission_claim(id: String) -> bool:
	for x in pass_daily().m:
		var M := mission(x.id)
		if x.id == id and not M.is_empty() and int(x.p) >= int(M.g) and not int(x.c):
			x.c = 1
			save()
			pass_add(int(M.xp))
			cr_add(10, "mis")
			return true
	return false

func rw_txt(r: Dictionary) -> String:
	if r.has("box"):
		return L(BOX[r.box].n)
	if r.has("cp"):
		return Game.L("%d cópias de criatura", "%d creature copies") % int(r.cp)
	if r.has("it"):
		return "%s (%s)" % [item_name(r.it), item_kind(r.it)]
	return ""

func pass_claim(t: int) -> String:
	if t < 1 or t > pass_tier() or pss.got.has(t):
		return ""
	pss.got.append(t)
	var r: Dictionary = PREW[t]
	var m := ""
	if r.has("box"):
		give_box(r.box, Game.L("Recompensa do Passe", "Pass reward"))
		m = Game.L("%s adicionada às suas caixas", "%s added to your boxes") % L(BOX[r.box].n)
	elif r.has("it"):
		var id: String = r.it
		if not owned(id) or copies(id) == 0:
			col.cards[id] = 1
			m = Game.L("Desbloqueado: %s!", "Unlocked: %s!") % item_name(id)
		elif is_cri(id):
			col.cards[id] = copies(id) + 3
			m = Game.L("+3 cópias de %s", "+3 copies of %s") % item_name(id)
		else:
			give_box("rara", Game.L("Item repetido do Passe", "Duplicate Pass item"))
			m = Game.L("Item repetido: virou uma Caixa Rara", "Duplicate item: became a Rare Box")
	elif r.has("cp"):
		var tg := _low_cri()
		var l0 := card_lv(tg)
		col.cards[tg] = copies(tg) + int(r.cp)
		m = Game.L("+%d cópias de %s", "+%d copies of %s") % [int(r.cp), item_name(tg)]
		if card_lv(tg) > l0:
			m += Game.L(" — subiu para o nível %d!", " — reached level %d!") % card_lv(tg)
	save()
	changed.emit("pass")
	return m

static func prem(i: int) -> Dictionary:
	if i % 5 == 0:
		return {"hs": HSPREM[i / 5 - 1]}
	if i % 4 == 0:
		return {"box": "lendaria" if i >= 20 else "rara"}
	return {"cr": 30 if i < 10 else 40 if i < 20 else 50}

func prem_txt(r: Dictionary) -> String:
	if r.has("cr"):
		return Game.L("%d cristais", "%d crystals") % int(r.cr)
	if r.has("box"):
		return L(BOX[r.box].n)
	var p: PackedStringArray = str(r.hs).split(":")
	return "Skin %s" % skin_name(p[1])

## resgata recompensas do Passe Premium no servidor (vários níveis de uma vez)
func prem_claim(ts: Array) -> Array:
	var tl := []
	for t in ts:
		if int(pss.get("pr", 0)) and int(t) >= 1 and int(t) <= pass_tier() and not pss.pg.has(int(t)):
			tl.append(int(t))
	if tl.is_empty():
		return []
	if not await wal_ready():
		toast.emit(Game.L("Sem conexão: o resgate do Passe Premium precisa de internet.", "No connection: Premium Pass claims need internet."))
		return []
	var j := await api("/prem", {"ts": tl})
	if j.has("w"):
		wal_apply(j.w)
	if not j.get("ok", false):
		toast.emit(Game.L("Não deu para resgatar agora. Tente de novo.", "Couldn't claim now. Try again."))
		return []
	var ms := []
	for g in j.get("got", []):
		if g.has("box"):
			give_box(g.box, "Passe Premium")
			ms.append(L(BOX[g.box].n))
		elif g.has("hs"):
			ms.append(Game.L("Nova skin de personagem!", "New character skin!"))
		elif g.has("cr"):
			ms.append(Game.L("+%d cristais", "+%d crystals") % int(g.cr))
	changed.emit("pass")
	return ms

func season_days() -> int:
	var end := Time.get_unix_time_from_datetime_string(str(SEASON.end) + "T23:59:59")
	return maxi(0, int(ceil((end - Time.get_unix_time_from_system()) / 86400.0)))

# ================= partida =================
## fim de partida (igual ao proResult + passMatch do HTML). g = {net, bot, tut, quit, won, dmg, tower}
func match_end(g: Dictionary, win: bool) -> Dictionary:
	var before := level()
	var xp := 0
	if g.get("net", false) or g.get("bot", false):
		xp = 150 if win else (0 if g.get("quit", false) else 50)
	if g.get("tut", false) and not int(col.get("tutBox", 0)):
		col.tutBox = 1
		give_box("rara", Game.L("Presente de boas-vindas", "Welcome gift"))
	prof.xp = int(prof.xp) + xp
	var trd := 0
	if g.get("net", false):
		if win:
			prof.ow = int(prof.ow) + 1
		else:
			prof.ol = int(prof.ol) + 1
		var b := int(prof.tr)
		prof.tr = maxi(0, b + tr_delta(win, g.get("quit", false), int(g.get("rt", b))))
		trd = int(prof.tr) - b
	else:
		if win:
			prof.w = int(prof.w) + 1
		else:
			prof.l = int(prof.l) + 1
	prof.streak = int(prof.streak) + 1 if win else 0
	prof.best = maxi(int(prof.best), int(prof.streak))
	var after := lv_of(int(prof.xp))
	var nb := 0
	for l in range(before + 1, after.lv + 1):
		give_box(box_for(l), Game.L("Recompensa do nível %d", "Level %d reward") % l)
		cr_add(25, "lvl")
		nb += 1
	# passe e missões
	if win and cr.fw != today():
		cr.fw = today()
		cr_add(25, "win")
	pass_ev("play", 1)
	if win:
		pass_ev("win", 1)
	pass_ev("duel", int(g.get("won", 0)))
	pass_ev("dmg", int(g.get("dmg", 0)))
	pass_ev("sup", int(g.get("sup", 0)))
	pass_ev("sup9", int(g.get("sup9", 0)))
	pass_ev("mg", int(g.get("mg", 0)))
	var pxp := (120 if win else 50) + int(g.get("won", 0)) * 10
	# sequência de vitórias: bônus crescente no Passe
	var sb := 0
	if win and int(prof.streak) >= 2:
		sb = 15 * mini(int(prof.streak), 6)
		pxp += sb
	pass_add(pxp)
	save()
	changed.emit("prof")
	if not offline:
		reg.call_deferred(true)
	return {"xp": xp, "up": after.lv > before, "lv": after.lv, "L": after, "nb": nb, "pass": pxp, "trd": trd, "train": not g.get("net", false) and not g.get("bot", false), "streak": int(prof.streak) if win else 0, "sbonus": sb}

## fim de uma partida do modo Caos (casual, 4 jogadores): rank 0..3
func party_end(rank: int) -> Dictionary:
	var before := level()
	var xp: int = [90, 60, 40, 25][clampi(rank, 0, 3)]
	prof.xp = int(prof.xp) + xp
	col.party = int(col.get("party", 0)) + 1
	if rank == 0:
		col.party_w = int(col.get("party_w", 0)) + 1
	var after := lv_of(int(prof.xp))
	var nb := 0
	for l in range(before + 1, after.lv + 1):
		give_box(box_for(l), Game.L("Recompensa do nível %d", "Level %d reward") % l)
		cr_add(25, "lvl")
		nb += 1
	pass_ev("play", 1)
	pass_add(xp)
	save()
	changed.emit("prof")
	return {"xp": xp, "up": after.lv > before, "lv": after.lv, "nb": nb}

func tr_delta(win: bool, quit: bool, rt: int) -> int:
	var d := int(round((rt - int(prof.tr)) / 25.0))
	if win:
		return clampi(30 + d, 20, 40)
	return -clampi(20 - d + (5 if quit else 0), 10, 30)

# ================= Torre dos Desafios =================
func tower_cfg(i: int) -> Dictionary:
	var f: Dictionary = Data.RAW.TOWER[i]
	twr.runs = int(twr.get("runs", 0)) + 1
	save()
	var mine: Array = team().team
	var pool := []
	for id in Data.creatures():
		if (f.rv == "rand" or Data.tribe(id) == f.rv) and not mine.has(id):
			pool.append(id)
	if pool.size() < 3:
		pool = Data.creatures().filter(func(id): return not mine.has(id))
	pool.shuffle()
	var byp := func(l: Array) -> Array:
		var c := l.duplicate()
		c.sort_custom(func(a, b): return Data.gpow(a) < Data.gpow(b))
		return c
	var ai: Array
	if int(f.df) >= 2:
		ai = byp.call(pool).slice(-3)
	elif int(f.df) == 1:
		ai = pool.slice(0, 3)
	else:
		ai = byp.call(pool.slice(0, 6)).slice(0, 3)
	var c := {"tower": i, "ai_team": ai, "ai_name": f.n, "ai_hero": f.get("hero", Avatar.rival_id()),
		"ai_extra": int(f.df) * 15 + int(f.lv) * 20 + (40 if f.get("boss", 0) else 0),
		"title": Game.L("ANDAR %d", "FLOOR %d") % (i + 1)}
	if f.get("boss", 0):
		c.ai_scale = 1.3
		c.boss_idx = 0
		c.music = "boss"
	return c

## fim de um andar: XP do Passe, caixa na primeira vitória
func tower_end(i: int, win: bool) -> Dictionary:
	var f: Dictionary = Data.RAW.TOWER[i]
	var out := {}
	if win:
		twr.wins = int(twr.get("wins", 0)) + 1
		pass_ev("tower", 1)
		if i + 1 > int(twr.get("best", 0)):
			twr.best = i + 1
			pass_add(int(f.xp))
			give_box(f.box, Game.L("Torre: andar %d", "Tower: floor %d") % (i + 1))
			out.tw_msg = Game.L("Andar %d vencido! +%d XP do Passe e %s.", "Floor %d cleared! +%d Pass XP and %s.") % [i + 1, int(f.xp), L(BOX[f.box].n)]
			if i == Data.RAW.TOWER.size() - 1:
				out.tw_msg = Game.L("TORRE CONQUISTADA! Você derrotou %s.", "TOWER CONQUERED! You beat %s.") % f.n
		else:
			pass_add(int(round(int(f.xp) / 3.0)))
			out.tw_msg = Game.L("Andar já vencido antes: +%d XP do Passe.", "Floor already cleared: +%d Pass XP.") % int(round(int(f.xp) / 3.0))
	else:
		out.tw_msg = Game.L("%s venceu desta vez. Ajuste o time e tente de novo.", "%s won this time. Adjust your team and try again.") % f.n
	save()
	return out

# ================= visual (skins e fundos) =================
func skin_name(id: String) -> String:
	for s in SKINS:
		if s.id == id:
			return L(s.n)
	for m in Data.RAW.get("MYTH", []):
		if m.id == id:
			return str(m.n)
	if id == "fundador":
		return Game.L("Fundador", "Founder")
	return id

func skin_r(id: String) -> String:
	for s in SKINS:
		if s.id == id:
			return s.r
	if id in MYK:
		return "m"
	return "l"

func cos_req(q: Dictionary, cid: String = "") -> String:
	if q.get("buy", false):
		return Game.L("Mítica", "Mythic")
	var lv := level()
	var w := int(prof.w) + int(prof.ow)
	var tw := int(twr.get("best", 0))
	var ps := pass_tier()
	if q.has("lv") and lv < int(q.lv):
		return Game.L("Nível %d de jogador", "Player level %d") % int(q.lv)
	if q.has("wins") and w < int(q.wins):
		return Game.L("%d vitórias (%d/%d)", "%d wins (%d/%d)") % [int(q.wins), w, int(q.wins)]
	if q.has("tw") and tw < int(q.tw):
		return Game.L("Andar %d da Torre", "Tower floor %d") % int(q.tw)
	if q.has("pass") and ps < int(q.pass):
		return Game.L("Nível %d do Passe", "Pass tier %d") % int(q.pass)
	if q.has("clv") and cid != "" and (not owned(cid) or card_lv(cid) < int(q.clv)):
		return Game.L("Criatura no nível %d", "Creature level %d") % int(q.clv)
	return ""

func bg_ok(id: String) -> bool:
	for b in BGS:
		if b.id == id:
			return cos_req(b.q) == ""
	return false

func sk_ok(cid: String, sk: String) -> bool:
	if cos.cown.has(cid + ":" + sk):
		return true
	if sk in MYK:
		return false
	for s in SKINS:
		if s.id == sk:
			return owned(cid) and cos_req(s.q, cid) == ""
	return false

func cos_sk(cid: String) -> String:
	var s := str(cos.sk.get(cid, ""))
	return s if s != "" and sk_ok(cid, s) else ""

## skins de duelista valem para o personagem do jogador (inclusive as compradas para os duelistas antigos)
func hs_own(_av: String, sk: String) -> bool:
	if sk == "":
		return true
	if sk == "fundador":
		return acc.get("fd") != null and int(acc.get("fd", 0)) > 0
	for x in cos.hown:
		if str(x).ends_with(":" + sk):
			return true
	return false

func hs_cur(_av: String = "me") -> String:
	var s := str(cos.hs.get("me", ""))
	return s if s != "" and hs_own("me", s) else ""

func set_skin(cid: String, sk: String) -> void:
	if sk == "":
		cos.sk.erase(cid)
	else:
		cos.sk[cid] = sk
	save()
	changed.emit("cos")

func set_hskin(_av: String, sk: String) -> void:
	if sk == "":
		cos.hs.erase("me")
	else:
		cos.hs["me"] = sk
	save()
	changed.emit("cos")

func set_bg(id: String) -> void:
	if bg_ok(id):
		cos.bg = id
		save()
		changed.emit("cos")

# ================= loja =================
static func week_myth() -> String:
	var t := Time.get_unix_time_from_system()
	var d := int(floor((t - 3 * 3600.0) / 86400.0))
	return MYK[int(floor((d + 3) / 7.0)) % MYK.size()]

static func ds_price(p: int) -> int:
	return int(round(p * 0.7 / 10.0)) * 10

static func mw_price(p: int) -> int:
	return int(round(p * 0.75 / 10.0)) * 10

func shop_daily() -> Dictionary:
	var od = shop.get("ds")
	if od is String and od.contains(":") and not od.begins_with("me:"):
		shop.ds = "me:" + od.split(":")[1]
	var d := today()
	if str(shop.get("d", "")) != d or not shop.of.has("comum"):
		shop.d = d
		shop.got = []
		shop.of = {}
		for t in ["comum", "rara", "lendaria"]:
			var B: Dictionary = BOX[t]
			var arr := []
			for i in int(B.k):
				var r := roll_rar(B.w, B.min if i == 0 else "")
				arr.append({"r": r, "id": roll_item(r)})
			shop.of[t] = arr
		var pool := []
		for sk in HSK:
			if not hs_own("me", sk):
				pool.append("me:" + sk)
		shop.ds = pool[randi() % pool.size()] if not pool.is_empty() else null
		save()
	return shop

## item da loja: hs:av:sk | cs:cid:sk | ch:tipo | pr
func item_of(k: String) -> Dictionary:
	var p := k.split(":")
	var it := {}
	if p[0] == "hs" and p.size() == 3:
		var ds: bool = str(shop.get("d", "")) == today() and str(shop.get("ds", "")) == p[1] + ":" + p[2]
		var base: int = HSP[skin_r(p[2])]
		it = {"n": "Skin %s" % skin_name(p[2]), "sub": Game.L("Skin de personagem", "Character skin"), "p": ds_price(base) if ds else base, "owned": hs_own(p[1], p[2])}
	elif p[0] == "cs" and p.size() == 3:
		it = {"n": "%s · %s" % [Data.cname(p[1]), skin_name(p[2])], "sub": Game.L("Skin de criatura", "Creature skin"), "p": CSP[skin_r(p[2])], "owned": sk_ok(p[1], p[2])}
	elif p[0] == "ch":
		it = {"n": L(BOX[p[1]].n) + Game.L(" do dia", " of the day"), "sub": Game.L("Você já sabe o que vem dentro", "You already know what's inside"), "p": CHP[p[1]], "owned": str(shop.get("d", "")) == today() and shop.got.has(p[1])}
	elif p[0] == "pr":
		it = {"n": "Passe Premium", "sub": L(SEASON.n), "p": PR_PRICE, "owned": bool(int(pss.get("pr", 0)))}
	if not it.is_empty() and (p[0] == "hs" or p[0] == "cs") and p[2] == week_myth():
		it.p0 = it.p
		it.p = mw_price(it.p)
	return it

## compra com cristais (conferida no servidor). Devolve "" se deu certo ou o código do erro.
func buy(k: String) -> String:
	var it := item_of(k)
	if it.is_empty():
		return "item"
	if it.owned:
		return "tem"
	if int(cr.n) < int(it.p):
		return "cristais"
	if not await wal_ready():
		return "rede"
	var p := k.split(":")
	var ds: bool = p[0] == "hs" and str(shop.get("d", "")) == today() and str(shop.get("ds", "")) == p[1] + ":" + p[2]
	var j := await api("/buy", {"k": k, "ds": 1 if ds else 0})
	if j.has("w"):
		wal_apply(j.w)
	if not j.get("ok", false):
		var e := str(j.get("e", "erro"))
		if e == "hoje" and p[0] == "ch" and not shop.got.has(p[1]):
			shop.got.append(p[1])
			save()
		return e
	if p[0] == "hs":
		cos.hs["me"] = p[2]
	elif p[0] == "cs":
		cos.sk[p[1]] = p[2]
	elif p[0] == "ch":
		shop.got.append(p[1])
		var fx := []
		for x in shop.of[p[1]]:
			fx.append({"id": x.id, "r": x.r})
		col.boxes.push_front({"t": p[1], "why": Game.L("Loja · baú do dia", "Shop · daily chest"), "fix": fx})
	save()
	changed.emit("shop")
	return ""

## pacote de cristais com dinheiro: abre o pagamento no navegador
func cr_buy(pack: String) -> String:
	if not await reg():
		return "rede"
	var j := await api("/pay/new", {"pack": pack})
	if not j.get("ok", false) or not str(j.get("url", "")).begins_with("https://"):
		return str(j.get("e", "rede"))
	OS.shell_open(str(j.url))
	_pay_until = Time.get_unix_time_from_system() + 20 * 60
	_pay_poll()
	return ""

var _pay_until := 0.0
func _pay_poll() -> void:
	while Time.get_unix_time_from_system() < _pay_until:
		await get_tree().create_timer(8.0).timeout
		var t := await cr_claim(false)
		if t > 0:
			_pay_until = 0

## confere compras aprovadas; devolve os cristais novos
func cr_claim(manual: bool) -> int:
	if not await wal_ready():
		return 0
	var j := await api("/pay/claim", {})
	if not j.get("ok", false):
		return 0
	if j.has("w"):
		wal_apply(j.w)
	var t := 0
	var ids := []
	for x in j.get("items", []):
		var id := str(x.get("id", ""))
		if id != "" and not cr.paid.has(id):
			cr.paid.append(id)
			t += int(x.get("cr", 0))
			ids.append(id)
	if ids.size() > 0:
		save()
		api("/pay/ack", {"ids": ids})
		toast.emit(Game.L("Compra confirmada! +%d cristais", "Purchase confirmed! +%d crystals") % t)
		changed.emit("cr")
	elif manual:
		toast.emit(Game.L("Nenhuma compra nova encontrada.", "No new purchase found."))
	return t

# ================= cristais (carteira no servidor) =================
func cr_add(n: int, w: String) -> void:
	if n <= 0 or not ["dly", "mis", "lvl", "win"].has(w):
		return
	cr.n = int(cr.n) + n
	cr.q.append(w)
	if cr.q.size() > 30:
		cr.q = cr.q.slice(cr.q.size() - 30)
	save()
	changed.emit("cr")
	_earn_flush()

var _efb := false
func _earn_flush() -> void:
	if offline or _efb or not ws_ok or cr.q.is_empty():
		return
	_efb = true
	while not cr.q.is_empty():
		var j := await api("/earn", {"w": cr.q[0]})
		if not j.get("ok", false) and str(j.get("e", "")) in ["rede", "ocupado", "limite", "resposta", "erro"]:
			break
		cr.q.pop_front()
		save()
		if j.get("ok", false):
			wal_apply(j.w)
	_efb = false

func wal_apply(w) -> void:
	if not (w is Dictionary):
		return
	cr.n = int(w.get("cr", 0))
	cr.sv = 1
	if w.has("fp"):
		cr.fp = int(w.fp)
	cos.hown = (w.get("h", []) as Array).duplicate()
	cos.cown = (w.get("c", []) as Array).duplicate()
	pss.pr = 1 if int(w.get("pr", 0)) else 0
	pss.pg = (w.get("pg", []) as Array).duplicate()
	for i in pss.pg.size():
		pss.pg[i] = int(pss.pg[i])
	save()
	changed.emit("cr")

var _wsp := false
func wal_sync() -> bool:
	if offline:
		return false
	if _wsp:
		while _wsp:
			await get_tree().process_frame
		return ws_ok
	_wsp = true
	var ok := false
	if await reg():
		var body := {}
		if not int(cr.get("sv", 0)):
			body = {"mig": {"cr": int(cr.n), "h": cos.hown, "c": cos.cown, "pr": int(pss.get("pr", 0)), "pg": pss.pg, "fd": 0}}
		var j := await api("/wal", body)
		if j.get("ok", false):
			ws_ok = true
			wal_apply(j.w)
			_earn_flush()
			ok = true
	_wsp = false
	return ok

func wal_ready() -> bool:
	if ws_ok:
		return true
	return await wal_sync()

# ================= conta =================
func api(path: String, body = null, cred: Dictionary = {}, tmo: float = 15.0) -> Dictionary:
	if offline:
		return {"ok": false, "e": "rede"}
	var rq := HTTPRequest.new()
	rq.timeout = tmo
	add_child(rq)
	var h := PackedStringArray(["x-code: " + str(cred.get("code", prof.code)), "x-key: " + str(cred.get("k", acc.k))])
	var err: int
	if body != null:
		h.append("content-type: application/json")
		err = rq.request(API + path, h, HTTPClient.METHOD_POST, JSON.stringify(body))
	else:
		err = rq.request(API + path, h, HTTPClient.METHOD_GET)
	if err != OK:
		rq.queue_free()
		return {"ok": false, "e": "rede"}
	var res: Array = await rq.request_completed
	rq.queue_free()
	if int(res[0]) != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "e": "rede"}
	var d = JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8())
	if not (d is Dictionary):
		return {"ok": false, "e": "resposta"}
	return _ints(d)

var _reg_t := 0.0
var _reg_ok := false
var _reg_busy := false
## registra o aparelho no servidor (código + chave) e atualiza nick/nível/troféus
func reg(force: bool = false) -> bool:
	if offline:
		return false
	var now := Time.get_unix_time_from_system()
	if _reg_ok and not force and now - _reg_t < 240.0:
		return true
	while _reg_busy:
		await get_tree().process_frame
	_reg_busy = true
	var pm := int(prof.w) + int(prof.l) + int(prof.ow) + int(prof.ol)
	var body := {"nick": prof.nick, "col": int(prof.col), "lv": level(), "tr": int(prof.tr), "pm": pm}
	var j := await api("/reg", body)
	if not j.get("ok", false) and str(j.get("e", "")) == "codigo" and not int(acc.get("reg", 0)):
		prof.code = "DH-" + _rand(6)
		save()
		j = await api("/reg", body)
	_reg_busy = false
	if not j.get("ok", false):
		return false
	_reg_ok = true
	_reg_t = now
	acc.reg = 1
	acc.fd = j.get("fd")
	acc.clan = j.get("clan")
	acc.left = j.get("left", 0)
	if acc.get("fd") != null and int(acc.get("fd", 0)) > 0 and not int(acc.get("fdGot", 0)):
		acc.fdGot = 1
		give_box("lendaria", "Pacote Fundador")
		if not cos.hs.has("me"):
			cos.hs["me"] = "fundador"
		ws_ok = false
	save()
	return true

func _boot_sync() -> void:
	await get_tree().create_timer(1.5).timeout
	await wal_sync()
	await acc_sync()
	cr_claim(false)

func linked() -> bool:
	return aci.get("u") != null or bool(aci.get("g", false))

func acc_info() -> Dictionary:
	var j := await api("/acc/info", {})
	if j.get("ok", false):
		aci = {"ok": true, "u": j.get("u"), "g": bool(j.get("g", false)), "sts": int(j.get("sts", 0)), "gon": bool(j.get("gon", false))}
		acc.lnk = 1 if linked() else 0
		save()
		changed.emit("acc")
	return j

func acc_sync() -> void:
	var j := await acc_info()
	if not j.get("ok", false):
		return
	if int(acc.get("lnk", 0)):
		if int(aci.sts) > int(acc.get("sts", 0)) + 500:
			await cloud_pull()
		else:
			cloud_push(int(aci.sts) == 0)

func snap() -> String:
	var o := {}
	for k in SYNC_KEYS:
		if K.has(k):
			o[k] = JSON.stringify(K[k])
	return JSON.stringify(o)

var _snap_last := ""
var _sbusy := false
var _push_t := 0.0
func _push_later() -> void:
	if offline or not int(acc.get("lnk", 0)):
		return
	var t := Time.get_unix_time_from_system()
	_push_t = t
	await get_tree().create_timer(4.0).timeout
	if _push_t == t:
		cloud_push(false)

func cloud_push(force: bool) -> void:
	if offline or _sbusy or not int(acc.get("lnk", 0)):
		return
	var d := snap()
	if not force and d == _snap_last:
		return
	_sbusy = true
	var j := await api("/save/put", {"d": d, "base": int(acc.get("sts", 0))})
	_sbusy = false
	if j.get("ok", false):
		acc.sts = int(j.ts)
		_snap_last = d
		K["dh-acc"] = acc
		var out := {}
		for k in K:
			out[k] = JSON.stringify(K[k])
		_write(out)
	elif str(j.get("e", "")) == "conflito":
		await cloud_pull()

## baixa o progresso da conta e aplica (recarrega o menu)
func cloud_pull() -> bool:
	var j := await api("/save/get")
	if not j.get("ok", false) or j.get("d") == null:
		return false
	apply_save(str(j.d), str(prof.code))
	acc.sts = int(j.get("ts", 0))
	save()
	toast.emit(Game.L("Progresso da conta carregado.", "Account progress loaded."))
	changed.emit("all")
	return true

func apply_save(d: String, code: String) -> void:
	var o = JSON.parse_string(d)
	if not (o is Dictionary):
		return
	for k in SYNC_KEYS:
		if o.get(k) is String:
			var v = JSON.parse_string(o[k])
			if v != null:
				K[k] = _ints(v)
	var p := _dict("dh-prof")
	p.code = code
	K["dh-prof"] = p
	_ensure()

## hash da senha (PBKDF2-SHA256, 150 mil voltas — igual ao jogo HTML), feito numa thread
func pw_hash(u: String, pw: String) -> String:
	var th := Thread.new()
	th.start(_pbkdf2.bind(pw.to_utf8_buffer(), ("holobeasts:" + u).to_utf8_buffer(), 150000))
	while th.is_alive():
		await get_tree().process_frame
	return th.wait_to_finish()

static func _pbkdf2(pw: PackedByteArray, salt: PackedByteArray, it: int) -> String:
	var c := Crypto.new()
	var blk := salt.duplicate()
	blk.append_array(PackedByteArray([0, 0, 0, 1]))
	var u := c.hmac_digest(HashingContext.HASH_SHA256, pw, blk)
	var t := u.duplicate()
	for i in it - 1:
		u = c.hmac_digest(HashingContext.HASH_SHA256, pw, u)
		for k in 32:
			t[k] = t[k] ^ u[k]
	return t.hex_encode()

const ACERR := {"em-uso": ["Esse nome de usuário já existe. Escolha outro.", "That username is taken."], "usuario": ["Usuário inválido: use de 3 a 16 letras minúsculas, números, ponto ou _.", "Invalid username: 3-16 lowercase letters, numbers, dot or _."], "palavra": ["Esse nome tem palavras não permitidas.", "That name has blocked words."], "senha": ["Usuário ou senha incorretos.", "Wrong username or password."], "limite": ["Muitas tentativas. Espere alguns minutos.", "Too many attempts. Wait a few minutes."], "rede": ["Sem conexão. Tente de novo.", "No connection. Try again."], "desligado": ["Entrar com Google ainda não está disponível.", "Google sign-in is not available yet."]}
func acc_err(e: String) -> String:
	return L(ACERR.get(e, ["Não deu certo agora. Tente de novo.", "Something went wrong. Try again."]))

## cria/troca usuário e senha desta conta. Devolve "" ou erro.
func acc_user(u: String, pw: String) -> String:
	u = u.strip_edges().to_lower()
	if not RegEx.create_from_string("^[a-z0-9_.]{3,16}$").search(u):
		return acc_err("usuario")
	if pw.length() < 6:
		return Game.L("A senha precisa ter pelo menos 6 caracteres.", "Password needs at least 6 characters.")
	if not await reg():
		return acc_err("rede")
	var j := await api("/acc/user", {"u": u, "ph": await pw_hash(u, pw)})
	if not j.get("ok", false):
		return acc_err(str(j.get("e", "")))
	await acc_info()
	cloud_push(true)
	return ""

## entra em outra conta com usuário e senha (este aparelho passa a usar aquele progresso)
func acc_login(u: String, pw: String) -> String:
	u = u.strip_edges().to_lower()
	if not RegEx.create_from_string("^[a-z0-9_.]{3,16}$").search(u):
		return acc_err("usuario")
	var j := await api("/acc/login", {"u": u, "ph": await pw_hash(u, pw)})
	if not j.get("ok", false):
		return acc_err(str(j.get("e", "")))
	await acc_switch(str(j.code), str(j.k))
	return ""

func acc_switch(code: String, k: String) -> void:
	var j := await api("/save/get", null, {"code": code, "k": k})
	acc = {"k": k, "reg": 1, "fdGot": 1, "lnk": 1, "sts": int(j.get("ts", 0)) if j.get("ok", false) else 0}
	cr = {"n": 0, "paid": [], "fw": "", "sv": 1, "q": []}
	K["dh-acc"] = acc
	K["dh-cr"] = cr
	if j.get("ok", false) and j.get("d") != null:
		apply_save(str(j.d), code)
	else:
		prof.code = code
	ws_ok = false
	_reg_ok = false
	save()
	await wal_sync()
	await acc_info()
	changed.emit("all")

## login com Google: abre o navegador e espera a confirmação
var _gtok := ""
func acc_google() -> String:
	if not await wal_ready():
		return acc_err("rede")
	var j := await api("/acc/gstart", {})
	if not j.get("ok", false) or not str(j.get("url", "")).begins_with("https://"):
		return acc_err(str(j.get("e", "")))
	_gtok = str(j.tok)
	OS.shell_open(str(j.url))
	var until := Time.get_unix_time_from_system() + 15 * 60
	while Time.get_unix_time_from_system() < until and _gtok != "":
		await get_tree().create_timer(3.0).timeout
		var p := await api("/acc/gpoll", {"tok": _gtok})
		if not p.get("ok", false):
			if str(p.get("e", "")) == "expirou":
				_gtok = ""
				return Game.L("O login expirou. Tente de novo.", "Sign-in expired. Try again.")
			continue
		var st := str(p.get("st", ""))
		if st == "wait":
			continue
		_gtok = ""
		if st == "login":
			await acc_switch(str(p.code), str(p.k))
			return ""
		if st == "outra":
			return Game.L("Esta conta já está ligada a outro Google.", "This account is linked to another Google account.")
		await acc_info()
		cloud_push(true)
		return ""
	return Game.L("Login cancelado.", "Sign-in cancelled.")

func acc_google_cancel() -> void:
	_gtok = ""

func recovery_code() -> String:
	return "%s:%s" % [prof.code, acc.k]

## restaura com o código de recuperação "DH-XXXXXX:chave"
func acc_restore(s: String) -> String:
	var p := s.strip_edges().split(":")
	if p.size() != 2 or not RegEx.create_from_string("^DH-[A-Z0-9]{6}$").search(p[0]) or not RegEx.create_from_string("^[0-9a-f]{32}$").search(p[1]):
		return Game.L("Código inválido.", "Invalid code.")
	var j := await api("/acc/info", {}, {"code": p[0], "k": p[1]})
	if not j.get("ok", false):
		return Game.L("Código não encontrado.", "Code not found.")
	await acc_switch(p[0], p[1])
	return ""

func acc_delete() -> bool:
	var j := await api("/acc/del", {"ok": "APAGAR"})
	if not j.get("ok", false):
		return false
	# começa do zero neste aparelho
	K.clear()
	_ensure()
	ws_ok = false
	_reg_ok = false
	aci = {"ok": false, "u": null, "g": false, "sts": 0, "gon": false}
	save()
	changed.emit("all")
	return true
