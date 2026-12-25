extends RefCounted
## Armas do modo tático: números, modelo 3D, som e posição na tela (1ª pessoa).
## Modelos: "Flat Guns West" (CC0, OpenGameArt). Sons: The Free Firearm Sound Library (CC0) + efeitos sintetizados.

const DIR := "res://tatico/assets/armas/"

# slot 1 = principal, 2 = secundária
# first = espalhamento do 1º tiro parado; bloom = quanto cresce por tiro seguido (até bmax); move = espalhamento correndo
# rk = recuo vertical por tiro; rh = balanço lateral; zoom = aproximação da mira (botão direito)
const GUNS := {
	"pistola": {"n": ["Pistola Faísca", "Spark Pistol"], "slot": 2, "price": 0, "model": "Pistol_Full_West.glb",
		"dmg": 26, "head": 3.0, "rate": 0.16, "mag": 12, "reserve": 36, "reload": 1.5, "auto": false, "pellets": 1, "range": 40.0,
		"first": 0.003, "bloom": 0.006, "bmax": 0.03, "move": 0.03, "rk": 0.013, "rh": 0.003,
		"vpos": Vector3(0.13, -0.13, -0.36), "slide": "Slide", "kick": 0.05, "zoom": 1.0,
		"rsnd": [[0.1, "mec_pente_sai"], [0.55, "mec_pente_entra"], [0.85, "mec_ferrolho_solta"]]},
	"smg": {"n": ["Submetralhadora Vespa", "Wasp SMG"], "slot": 1, "price": 1600, "model": "SMG_Full_West.glb",
		"dmg": 22, "head": 2.5, "rate": 0.075, "mag": 30, "reserve": 90, "reload": 2.0, "auto": true, "pellets": 1, "range": 25.0,
		"first": 0.008, "bloom": 0.0028, "bmax": 0.035, "move": 0.014, "rk": 0.0055, "rh": 0.004,
		"vpos": Vector3(0.16, -0.125, -0.43), "slide": "Bolt", "kick": 0.035, "zoom": 1.15, "holo": true,
		"rsnd": [[0.12, "mec_pente_sai"], [0.55, "mec_pente_entra"], [0.8, "mec_ferrolho_puxa"]]},
	"escopeta": {"n": ["Escopeta Trovão", "Thunder Shotgun"], "slot": 1, "price": 1800, "model": "Shotgun_Pump_West.glb",
		"dmg": 14, "head": 2.0, "rate": 0.85, "mag": 6, "reserve": 18, "reload": 2.6, "auto": false, "pellets": 9, "range": 12.0,
		"first": 0.065, "bloom": 0.0, "bmax": 0.0, "move": 0.012, "rk": 0.035, "rh": 0.006,
		"vpos": Vector3(0.16, -0.12, -0.52), "slide": "Pump", "kick": 0.09, "zoom": 1.0, "pump": true,
		"rsnd": [[0.2, "mec_cartucho"], [0.38, "mec_cartucho"], [0.56, "mec_cartucho"], [0.85, "mec_bomba"]]},
	"fuzil": {"n": ["Fuzil Prisma", "Prism Rifle"], "slot": 1, "price": 2900, "model": "Rifle_Assault_West.glb",
		"dmg": 32, "head": 4.7, "rate": 0.1, "mag": 25, "reserve": 75, "reload": 2.3, "auto": true, "pellets": 1, "range": 80.0,
		"first": 0.0018, "bloom": 0.0035, "bmax": 0.04, "move": 0.075, "rk": 0.0095, "rh": 0.0055,
		"vpos": Vector3(0.165, -0.125, -0.45), "slide": "Bolt", "kick": 0.045, "zoom": 1.25, "holo": true,
		"rsnd": [[0.1, "mec_pente_sai"], [0.55, "mec_pente_entra"], [0.8, "mec_ferrolho_puxa"], [0.88, "mec_ferrolho_solta"]]},
	"sniper": {"n": ["Rifle Ferrão", "Stinger Sniper"], "slot": 1, "price": 4500, "model": "Sniper_Rifle_West.glb",
		"dmg": 150, "head": 1.7, "rate": 1.4, "mag": 5, "reserve": 15, "reload": 3.0, "auto": false, "pellets": 1, "range": 120.0,
		"first": 0.0003, "bloom": 0.0, "bmax": 0.0, "move": 0.16, "rk": 0.05, "rh": 0.004,
		"vpos": Vector3(0.16, -0.115, -0.5), "slide": "Bolt", "kick": 0.11, "zoom": 3.5, "scoped": true, "unscoped": 0.055, "bolt": true,
		"rsnd": [[0.12, "mec_pente_sai"], [0.55, "mec_pente_entra"], [0.78, "mec_ferrolho_puxa"], [0.9, "mec_ferrolho_solta"]]},
}
const SHIELDS := {"leve": {"n": ["Escudo leve", "Light shield"], "v": 25, "price": 400}, "pesado": {"n": ["Escudo pesado", "Heavy shield"], "v": 50, "price": 1000}}
const ORDER := ["pistola", "smg", "escopeta", "fuzil", "sniper"]

static var _cache := {}

static func scene(id: String) -> PackedScene:
	if not _cache.has(id):
		_cache[id] = load(DIR + GUNS[id].model)
	return _cache[id]
