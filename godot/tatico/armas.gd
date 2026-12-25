extends RefCounted
## Armas do modo tático: números, modelo 3D, som e posição na tela (1ª pessoa).
## Modelos: "Flat Guns West" (CC0, OpenGameArt). Sons: The Free Firearm Sound Library (CC0).

const DIR := "res://tatico/assets/armas/"

# slot 1 = principal, 2 = secundária
const GUNS := {
	"pistola": {"n": ["Pistola Faísca", "Spark Pistol"], "slot": 2, "price": 0, "model": "Pistol_Full_West.glb", "snd": "pistola", "pitch": 1.0,
		"dmg": 26, "head": 3.0, "rate": 0.17, "mag": 12, "reserve": 36, "reload": 1.5, "spread": 0.004, "move": 0.02, "recoil": 0.012, "auto": false, "pellets": 1, "range": 40.0,
		"vpos": Vector3(0.12, -0.115, -0.34), "slide": "Slide", "kick": 0.05, "zoom": 1.0},
	"smg": {"n": ["Submetralhadora Vespa", "Wasp SMG"], "slot": 1, "price": 1600, "model": "SMG_Full_West.glb", "snd": "fuzil2", "pitch": 1.25,
		"dmg": 22, "head": 2.5, "rate": 0.075, "mag": 30, "reserve": 90, "reload": 2.0, "spread": 0.012, "move": 0.012, "recoil": 0.005, "auto": true, "pellets": 1, "range": 25.0,
		"vpos": Vector3(0.15, -0.105, -0.40), "slide": "Bolt", "kick": 0.035, "zoom": 1.15},
	"escopeta": {"n": ["Escopeta Trovão", "Thunder Shotgun"], "slot": 1, "price": 1800, "model": "Shotgun_Pump_West.glb", "snd": "sniper", "pitch": 0.8,
		"dmg": 14, "head": 2.0, "rate": 0.85, "mag": 6, "reserve": 18, "reload": 2.6, "spread": 0.07, "move": 0.01, "recoil": 0.03, "auto": false, "pellets": 9, "range": 12.0,
		"vpos": Vector3(0.15, -0.1, -0.5), "slide": "Pump", "kick": 0.09, "zoom": 1.0},
	"fuzil": {"n": ["Fuzil Prisma", "Prism Rifle"], "slot": 1, "price": 2900, "model": "Rifle_Assault_West.glb", "snd": "fuzil", "pitch": 1.0,
		"dmg": 32, "head": 4.7, "rate": 0.1, "mag": 25, "reserve": 75, "reload": 2.3, "spread": 0.0025, "move": 0.06, "recoil": 0.0075, "auto": true, "pellets": 1, "range": 80.0,
		"vpos": Vector3(0.15, -0.105, -0.42), "slide": "Bolt", "kick": 0.045, "zoom": 1.25},
	"sniper": {"n": ["Rifle Ferrão", "Stinger Sniper"], "slot": 1, "price": 4500, "model": "Sniper_Rifle_West.glb", "snd": "sniper", "pitch": 1.0,
		"dmg": 150, "head": 1.7, "rate": 1.4, "mag": 5, "reserve": 15, "reload": 3.0, "spread": 0.0005, "move": 0.12, "recoil": 0.05, "auto": false, "pellets": 1, "range": 120.0,
		"vpos": Vector3(0.15, -0.095, -0.47), "slide": "Bolt", "kick": 0.11, "zoom": 3.5, "scoped": true, "unscoped": 0.06},
}
const SHIELDS := {"leve": {"n": ["Escudo leve", "Light shield"], "v": 25, "price": 400}, "pesado": {"n": ["Escudo pesado", "Heavy shield"], "v": 50, "price": 1000}}
const ORDER := ["pistola", "smg", "escopeta", "fuzil", "sniper"]

static var _cache := {}

static func scene(id: String) -> PackedScene:
	if not _cache.has(id):
		_cache[id] = load(DIR + GUNS[id].model)
	return _cache[id]

static var _snd := {}
static func sound(name: String) -> AudioStream:
	if not _snd.has(name):
		_snd[name] = load("res://tatico/assets/sons/%s.ogg" % name)
	return _snd[name]
