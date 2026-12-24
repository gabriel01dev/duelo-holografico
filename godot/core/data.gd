extends Node
const Avatar := preload("res://core/avatar.gd")
## Dados do jogo: criaturas, portais, habilidades, esferas e textos.
## Os números vêm da versão anterior (data/game.json) para manter as mesmas regras.

var CARD: Dictionary = {}
var AVS: Array = []
var RAW: Dictionary = {}

const ELS := ["fogo", "agua", "ar", "terra", "luz", "trevas"]
const ELC := {"fogo": Color("#ff5a36"), "agua": Color("#3b9dff"), "ar": Color("#d8f6ff"), "terra": Color("#d0954f"), "luz": Color("#fff1a6"), "trevas": Color("#9b6bff")}
const ELN := {"fogo": ["Fogo", "Fire"], "agua": ["Água", "Water"], "ar": ["Ar", "Air"], "terra": ["Terra", "Earth"], "luz": ["Luz", "Light"], "trevas": ["Trevas", "Dusk"]}
const EL_X := {"c5": "trevas", "c6": "trevas", "c7": "trevas", "c8": "trevas", "c2": "luz", "c9": "luz", "c13": "luz", "c15": "luz"}
const TRC := {"vale": Color("#74e08f"), "sombra": Color("#b98cff"), "dunas": Color("#ffb547"), "abismo": Color("#33d6cb"), "neutra": Color("#cfdbe6")}
const TRN := {"vale": ["Guardiões do Vale", "Vale Guardians"], "sombra": ["Legião das Sombras", "Shadow Legion"], "dunas": ["Nômades das Dunas", "Dune Nomads"], "abismo": ["Clã das Profundezas", "Deep Clan"], "neutra": ["Neutra", "Neutral"]}

const MON_MDL := {"c1": "M_Tree", "c2": "M_Bee", "c3": "M_Mushroom", "c4": "M_Cactus", "c5": "Skeleton_Warrior", "c6": "Skeleton_Rogue", "c7": "Skeleton_Minion", "c8": "Skeleton_Mage", "c9": "M_Bat", "c10": "M_Cyclops", "c11": "M_Deer", "c12": "M_YellowDragon", "c13": "M_Alien_Tall", "c14": "M_Crab", "c15": "M_Alien", "c16": "M_Cthulhu"}
const HERO_MDL := {"rafa": "Barbarian", "iara": "Mage", "dante": "Knight", "yumi": "Rogue", "kael": "Rogue_Hooded"}
const FLY := ["M_Bee", "M_Bat", "M_YellowDragon", "M_Cthulhu"]

# Cartas Portal
var GATES := {
	"l1": {"en": "Valley of a Thousand Roots", "fx": "el", "el": "terra", "v": 100},
	"l2": {"en": "Crimson Crater", "fx": "el", "el": "fogo", "v": 100},
	"l3": {"en": "Coral Garden", "fx": "el", "el": "agua", "v": 100},
	"l4": {"en": "Windy Peak", "fx": "el", "el": "ar", "v": 100},
	"l5": {"en": "Shadow Citadel", "fx": "tr", "tr": "sombra", "v": 100},
	"l6": {"en": "Forgotten Oasis", "fx": "tr", "tr": "dunas", "v": 100},
	"l7": {"en": "Moss Sanctuary", "fx": "tr", "tr": "vale", "v": 100},
	"l8": {"en": "Abyssal Trench", "fx": "tr", "tr": "abismo", "v": 100},
	"l9": {"en": "Floating Market", "fx": "swap"},
	"l10": {"en": "Broken Arena", "fx": "owner", "v": 80},
	"l11": {"en": "Chamber of Silence", "fx": "silence"},
	"l12": {"en": "Stormy Ruins", "fx": "under", "v": 120},
}
const GB := {
	"l1": [20, 60, 10, 100, 40, 30], "l2": [100, 0, 50, 40, 30, 60], "l3": [10, 100, 40, 30, 60, 20], "l4": [50, 30, 100, 10, 60, 20],
	"l5": [30, 20, 10, 40, 0, 80], "l6": [60, 0, 40, 50, 50, 10], "l7": [10, 50, 30, 60, 40, 0], "l8": [0, 70, 20, 30, 10, 50],
	"l9": [40, 40, 40, 40, 80, 40], "l10": [30, 30, 60, 30, 50, 40], "l11": [40, 40, 40, 40, 40, 90], "l12": [60, 20, 40, 50, 30, 30],
}
const TIERS := ["bronze", "prata", "ouro"]
const TIERN := {"bronze": ["Bronze", "Bronze"], "prata": ["Prata", "Silver"], "ouro": ["Ouro", "Gold"]}
const TIERC := {"bronze": Color("#e0915a"), "prata": Color("#cfe3f2"), "ouro": Color("#ffd166")}

# Habilidades
var HABS := {
	"a11": {"en": "Eruption", "fx": "elb", "el": "fogo"},
	"a12": {"en": "Tsunami", "fx": "elb", "el": "agua"},
	"a13": {"en": "Avalanche", "fx": "elb", "el": "terra"},
	"a10": {"en": "Cyclone", "fx": "elb", "el": "ar"},
	"a16": {"en": "Intimidating Roar", "fx": "deb", "v": 100},
	"a15": {"en": "Draining Touch", "fx": "drain", "v": 60},
	"a6": {"en": "Fierce Charge", "fx": "charge"},
	"a17": {"en": "Mind Maze", "fx": "cancel"},
	"a19": {"en": "Phantom Blade", "fx": "nogate"},
	"a20": {"en": "Convergence", "fx": "swap"},
	"x1": {"en": "Solar Flare", "pt": "Clarão Solar", "fx": "elb", "el": "luz"},
	"x2": {"en": "Eclipse Fang", "pt": "Presa do Eclipse", "fx": "elb", "el": "trevas"},
	"x3": {"en": "Frost Chains", "pt": "Correntes de Gelo", "fx": "sap"},
}
const HCOLS := ["verm", "azul", "verde"]
const HCN := {"verm": ["Vermelha", "Red"], "azul": ["Azul", "Blue"], "verde": ["Verde", "Green"]}
const HCC := {"verm": Color("#ff5a5a"), "azul": Color("#4aa8ff"), "verde": Color("#5ee08f")}

# Tipos de arremesso
const SHOTS := [
	{"id": "normal", "n": ["Normal", "Normal"], "d": ["Equilibrado e fácil de acertar", "Balanced and easy to land"], "per": 1.75, "zw": 0.065, "vm": 1.0, "dk": 1.0, "curve": 0},
	{"id": "forte", "n": ["Forte", "Power"], "d": ["Medidor rápido; ao abrir ganha Poder extra", "Fast meter; bonus Power when it opens"], "per": 1.05, "zw": 0.05, "vm": 1.14, "dk": 1.3, "curve": 0, "impact": 1},
	{"id": "curvaE", "n": ["Curva ←", "Curve ←"], "d": ["Faz a curva para a esquerda e desvia de criaturas", "Bends left around creatures"], "per": 1.5, "zw": 0.06, "vm": 1.0, "dk": 1.0, "curve": -1},
	{"id": "curvaD", "n": ["Curva →", "Curve →"], "d": ["Faz a curva para a direita e desvia de criaturas", "Bends right around creatures"], "per": 1.5, "zw": 0.06, "vm": 1.0, "dk": 1.0, "curve": 1},
]
var BALLS: Array = []
var SUPER: Dictionary = {}
# Esferas com mecânica própria (entram na mesma lista de BALLS / St.ball()).
# fx: efeito na física (PMatch.step_ball); lv: libera no nível de jogador; price: preço na Loja.
const FX_BALLS := [
	{"id": "quica", "fx": "quica", "c": "#2fe3c0", "lv": 4, "price": 350, "n": ["Quicante", "Bouncy"],
		"d": ["Ricocheteia muito mais nas paredes", "Bounces much more off the walls"]},
	{"id": "pesada", "fx": "pesada", "c": "#8d97ad", "lv": 8, "price": 400, "n": ["Pesada", "Heavy"],
		"d": ["Empurra as criaturas rivais no choque", "Pushes rival creatures on impact"]},
	{"id": "fantasma", "fx": "fantasma", "c": "#b7a6ff", "lv": 12, "price": 500, "n": ["Fantasma", "Ghost"],
		"d": ["Atravessa o primeiro obstáculo", "Passes through the first obstacle"]},
	{"id": "eletrica", "fx": "eletrica", "c": "#ffd92e", "lv": 16, "price": 550, "n": ["Elétrica", "Electric"],
		"d": ["+10 de Poder ao passar perto de uma criatura aliada", "+10 Power when passing near an allied creature"]},
]

## dados de uma esfera (cor/acabamento ou mecânica) pelo id
func ball_def(id: String) -> Dictionary:
	for x in BALLS:
		if x.id == id:
			return x
	return {}

## mecânica da esfera ("" = nenhuma)
func ball_fx(id: String) -> String:
	return str(ball_def(id).get("fx", ""))
const STAT_N := {"vel": ["Velocidade", "Speed"], "def": ["Defesa", "Defense"], "ctl": ["Controle", "Control"], "res": ["Resistência", "Endurance"], "pre": ["Precisão", "Precision"]}

func _ready() -> void:
	var f := FileAccess.open("res://data/game.json", FileAccess.READ)
	RAW = JSON.parse_string(f.get_as_text())
	CARD = RAW["CARD"]
	AVS = RAW["AVS"]
	BALLS = RAW["BALLS"]
	for x in FX_BALLS:
		BALLS.append(x.duplicate(true))
	SUPER = RAW["SUPER"]
	for id in GB:
		var b := {}
		for i in ELS.size():
			b[ELS[i]] = GB[id][i]
		GATES[id]["b"] = b

func L(pt: String, en: String) -> String:
	return en if Game.lang == "en" else pt

func Lp(pair) -> String:
	return L(pair[0], pair[1])

# ---------- criaturas ----------
func creatures() -> Array:
	var out := []
	for i in range(1, 17):
		out.append("c%d" % i)
	return out

func cname(cid: String) -> String:
	return str(CARD.get(cid, {}).get("n", cid))

func gpow(cid: String) -> int:
	var c: Dictionary = CARD.get(cid, {})
	if c.is_empty():
		return 300
	var s: float = c.pod * 1.5 + c.cor + c.sab * 0.5 + c.vel * 0.5 + c.e
	return int(round((s * 1.6 - 30.0) / 10.0) * 10)

func bstats(cid: String) -> Dictionary:
	var c: Dictionary = CARD.get(cid, {"vel": 50, "cor": 50, "pod": 50, "e": 50, "sab": 50})
	var q := func(v): return clampi(int(round((v - 20.0) / 15.0)), 1, 5)
	return {"vel": q.call(c.vel), "def": q.call(c.cor), "ctl": q.call(c.pod), "res": q.call(c.e + 15), "pre": q.call(c.sab)}

func els(cid: String) -> Array:
	var e: Array = CARD.get(cid, {}).get("el", []).duplicate()
	if EL_X.has(cid) and not e.has(EL_X[cid]):
		e.append(EL_X[cid])
	return e

func el_color(cid: String) -> Color:
	var e := els(cid)
	return ELC.get(e[0], Color("#5ef0ff")) if e.size() else Color("#5ef0ff")

func eln(e: String) -> String:
	return Lp(ELN.get(e, [e, e]))

func trn(t: String) -> String:
	return Lp(TRN.get(t, [t, t]))

func tribe(cid: String) -> String:
	return str(CARD.get(cid, {}).get("tr", "neutra"))

# ---------- portais ----------
func gtier(id: String) -> String:
	var n := int(id.substr(1))
	return "bronze" if n <= 4 else ("prata" if n <= 8 else "ouro")

func tiern(t: String) -> String:
	return Lp(TIERN.get(t, [t, t]))

func elbon(gid: String, cid: String) -> int:
	var G: Dictionary = GATES.get(gid, {})
	if not G.has("b"):
		return 0
	var v := 0
	for e in els(cid):
		v = max(v, int(G.b.get(e, 0)))
	return v

func gate_name(id: String) -> String:
	if Game.lang == "en":
		return GATES[id].en
	return str(CARD.get(id, {}).get("n", id))

func gate_text(id: String) -> String:
	var g: Dictionary = GATES.get(id, {})
	match g.get("fx", ""):
		"el": return L("Afinidade com %s (+%d)" % [eln(g.el), g.b[g.el]], "%s affinity (+%d)" % [eln(g.el), g.b[g.el]])
		"tr": return "%s +%d" % [trn(g.tr), g.v]
		"swap": return L("Troca o Poder das duas criaturas", "Swaps both creatures' Power")
		"owner": return L("Dono do portal +%d" % g.v, "Portal owner +%d" % g.v)
		"silence": return L("Ninguém usa habilidades aqui", "No abilities can be used here")
		"under": return L("Quem tem menos Poder base +%d" % g.v, "Lower base Power +%d" % g.v)
	return ""

func gate_short(id: String) -> String:
	var g: Dictionary = GATES.get(id, {})
	match g.get("fx", ""):
		"el": return "%s +%d" % [eln(g.el), g.b[g.el]]
		"tr": return "%s +%d" % [trn(g.tr).split(" ")[-1], g.v]
		"swap": return L("Troca", "Swap")
		"owner": return L("Dono", "Owner") + " +%d" % g.v
		"silence": return L("Silêncio", "Silence")
		"under": return L("Azarão", "Underdog") + " +%d" % g.v
	return ""

func gate_color(id: String) -> Color:
	var g: Dictionary = GATES.get(id, {})
	match g.get("fx", ""):
		"el": return ELC[g.el]
		"tr": return TRC[g.tr]
		"swap": return Color("#ffd166")
		"owner": return Color("#ff8a5c")
		"silence": return Color("#9aa7ff")
		"under": return Color("#ff6fb1")
	return Color("#99eeff")

# ---------- habilidades ----------
func hcor(id: String) -> String:
	var f: String = HABS.get(id, {}).get("fx", "")
	if f == "elb" or f == "charge":
		return "verm"
	if f == "deb" or f == "drain" or f == "sap":
		return "azul"
	return "verde"

func hab_name(id: String) -> String:
	if Game.lang == "en":
		return HABS[id].en
	if CARD.has(id):
		return str(CARD[id].n)
	return str(HABS[id].get("pt", id))

func hab_text(id: String) -> String:
	var h: Dictionary = HABS.get(id, {})
	match h.get("fx", ""):
		"elb": return L("+100 se a criatura for de %s (senão +40)" % eln(h.el), "+100 if the creature is %s (else +40)" % eln(h.el))
		"deb": return L("Rival −100", "Rival −100")
		"drain": return L("Rouba 60 de Poder do rival", "Steals 60 Power from the rival")
		"charge": return L("+60, ou +120 se foi você quem arremessou", "+60, or +120 if you threw last")
		"cancel": return L("Anula a habilidade do rival (sem ela: rival −50)", "Cancels the rival's ability (if none: rival −50)")
		"nogate": return L("Anula o efeito do portal e +30", "Cancels the portal effect and +30")
		"swap": return L("Troca o Poder atual das duas criaturas", "Swaps both creatures' current Power")
		"sap": return L("O rival perde o bônus do portal e −40", "The rival loses its portal bonus and −40")
	return ""

func hab_color(id: String) -> Color:
	var h: Dictionary = HABS.get(id, {})
	if h.get("fx", "") == "elb":
		return ELC[h.el]
	return {"deb": Color("#ff6f8a"), "drain": Color("#b98cff"), "charge": Color("#ffb547"), "cancel": Color("#9aa7ff"), "nogate": Color("#7dffd6"), "swap": Color("#ffd166"), "sap": Color("#8fe3ff")}.get(h.get("fx", ""), Color("#99eeff"))

# ---------- sugestões de deck ----------
func suggest_gates(team: Array) -> Array:
	var sc := {}
	for id in GATES:
		var g: Dictionary = GATES[id]
		var v := 0.0
		for cid in team:
			v += elbon(id, cid) / 40.0
			if g.fx == "tr" and tribe(cid) == g.tr:
				v += 2.5
		if g.fx == "owner": v += 2.5
		if g.fx == "under": v += 1.0
		sc[id] = v + randf() * 0.8
	var out := []
	for t in TIERS:
		var ids := GATES.keys().filter(func(i): return gtier(i) == t)
		ids.sort_custom(func(a, b): return sc[a] > sc[b])
		out.append(ids[0])
	return out

func suggest_habs(team: Array) -> Array:
	var sc := {}
	for id in HABS:
		var h: Dictionary = HABS[id]
		var v := 1.0
		match h.fx:
			"elb": v = 3.2 if team.any(func(cid): return els(cid).has(h.el)) else 0.2
			"deb": v = 2.6
			"drain": v = 2.4
			"charge": v = 2.2
			"sap": v = 2.3
			"cancel": v = 1.6
			"swap": v = 1.2
			"nogate": v = 1.4
		sc[id] = v + randf() * 0.8
	var out := []
	for k in HCOLS:
		var ids := HABS.keys().filter(func(i): return hcor(i) == k)
		ids.sort_custom(func(a, b): return sc[a] > sc[b])
		out.append(ids[0])
	return out

func fix_gates(l: Array, team: Array) -> Array:
	var sg := suggest_gates(team)
	var out := []
	for i in TIERS.size():
		var found = null
		for id in l:
			if GATES.has(id) and gtier(id) == TIERS[i]:
				found = id
				break
		out.append(found if found != null else sg[i])
	return out

func fix_habs(l: Array, team: Array) -> Array:
	var sh := suggest_habs(team)
	var out := []
	for i in HCOLS.size():
		var found = null
		for id in l:
			if HABS.has(id) and hcor(id) == HCOLS[i]:
				found = id
				break
		out.append(found if found != null else sh[i])
	return out

func super_name(cid: String) -> String:
	if SUPER.has(cid):
		return Lp(SUPER[cid].n)
	return ""

# ---------- imagens ----------
func portrait(id: String) -> Texture2D:
	for p in ["res://assets/img/f/%s.png" % id, "res://assets/img/k/%s.webp" % id, "res://assets/img/p/%s.webp" % id]:
		if ResourceLoader.exists(p):
			return load(p)
	return null

## retrato do duelista (gerado a partir do personagem)
func hero_portrait(id: String) -> Texture2D:
	return Avatar.portrait(id)

func hero_name(id: String) -> String:
	for a in AVS:
		if a.id == id:
			return str(a.n)
	return id
