extends Node
## Estado global: perfil do jogador, configurações e navegação entre telas.

const SAVE := "user://perfil.json"
const VERSION := 100  # versão do jogo no Godot

var lang := "pt"
var prof := {
	"nick": "",
	"xp": 0,
	"cr": 0,          # cristais
	"tr": 0,          # troféus
	"hero": "rafa",
	"team": ["c1", "c2", "c3"],
	"gates": [],
	"habs": [],
	"ball": "el",
	"own": ["c1", "c2", "c3", "c4", "c5", "c6", "c7", "c8", "c9", "c10", "c11", "c12", "c13", "c14", "c15", "c16"],
	"wins": 0,
	"games": 0,
	"pass_xp": 0,
	"boxes": 1,
}
var cfg := {"music": 0.7, "sfx": 0.9, "gfx": 2, "speed": 1.0, "lang": ""}
var mode := "train"          # modo da próxima partida
var match_cfg := {}          # configuração extra (torre, história, online)
var last_result := {}

func _ready() -> void:
	load_prof()
	if cfg.lang == "":
		lang = "en" if not OS.get_locale_language().begins_with("pt") else "pt"
	else:
		lang = cfg.lang
	if arg("shot") != "":
		_auto_shot()
	if prof.nick == "":
		prof.nick = "Duelista " + _rand_code(3)
	if prof.gates.size() != 3:
		prof.gates = Data.fix_gates(prof.gates, prof.team)
	if prof.habs.size() != 3:
		prof.habs = Data.fix_habs(prof.habs, prof.team)
	save_prof()

func L(pt: String, en: String) -> String:
	return en if lang == "en" else pt

func _rand_code(n: int) -> String:
	var ch := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var s := ""
	for i in n:
		s += ch[randi() % ch.length()]
	return s

func load_prof() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var f := FileAccess.open(SAVE, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return
	for k in d.get("prof", {}):
		var v = d.prof[k]
		if v is float and v == floor(v):
			v = int(v)
		prof[k] = v
	for k in d.get("cfg", {}):
		cfg[k] = d.cfg[k]

func save_prof() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(JSON.stringify({"prof": prof, "cfg": cfg}))

func set_lang(l: String) -> void:
	lang = l
	cfg.lang = l
	save_prof()

# nível: cada nível pede um pouco mais de XP
func level_of(xp: int) -> Dictionary:
	var lv := 1
	var need := 100
	var rest := xp
	while rest >= need:
		rest -= need
		lv += 1
		need = 100 + (lv - 1) * 40
	return {"lv": lv, "cur": rest, "need": need}

func team_power(team: Array = []) -> int:
	if team.is_empty():
		team = prof.team
	var t := 0
	for cid in team:
		t += Data.gpow(cid)
	return t

func add_xp(v: int) -> void:
	prof.xp += v
	prof.pass_xp += v
	save_prof()

# ---------- navegação ----------
var _fade: ColorRect

func goto(scene: String) -> void:
	var path := "res://scenes/%s.tscn" % scene
	if not _fade:
		var cl := CanvasLayer.new()
		cl.layer = 100
		add_child(cl)
		_fade = ColorRect.new()
		_fade.color = Color(0.05, 0.04, 0.16, 0)
		_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
		_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cl.add_child(_fade)
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.18)
	await tw.finished
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_property(_fade, "color:a", 0.0, 0.25)

# argumentos de teste automático (ex.: --auto=arena)
func arg(name: String, def: String = "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.split("=", true, 1)[1]
		if a == "--" + name:
			return "1"
	return def

# teste automático: --shot=arquivo.png --wait=segundos → salva a tela e fecha
func _auto_shot() -> void:
	var paths := arg("shot").split(",")
	var waits := arg("wait", "10").split(",")
	for i in paths.size():
		var w := float(waits[min(i, waits.size() - 1)])
		await get_tree().create_timer(w, true, false, true).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(paths[i])
		print("SHOT ", paths[i])
	get_tree().quit()
