extends Node
## Progresso do jogador (só offline). Mesmo arquivo e formato de antes (chaves "dh-*" com valores em JSON),
## então o apelido salvo continua. O jogo tático guarda tudo em `col` (chave "dh-tat"):
## tat_agent, tat_sens2, tat_cross, tat_jogos, tat_vit, tat_abates.

signal changed(what: String)

const SAVE := "user://store.json"

var K := {}
var prof: Dictionary
var col: Dictionary

func _ready() -> void:
	_load()
	prof = _dict("dh-prof")
	if str(prof.get("nick", "")).begins_with("Duelista "):
		prof.nick = ""      # apelido automático do jogo antigo: usa "Você"
	col = _dict("dh-tat")

func _dict(k: String) -> Dictionary:
	var v = K.get(k, {})
	return v if v is Dictionary else {}

func _load() -> void:
	var src := SAVE if FileAccess.file_exists(SAVE) else SAVE + ".tmp"
	if not FileAccess.file_exists(src):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(src))
	if typeof(d) != TYPE_DICTIONARY:
		# arquivo estragado: guarda uma cópia antes de começar de novo
		DirAccess.copy_absolute(ProjectSettings.globalize_path(src), ProjectSettings.globalize_path("user://store.bad.json"))
		return
	for k in d:
		var v = JSON.parse_string(str(d[k])) if typeof(d[k]) == TYPE_STRING else d[k]
		if v != null:
			K[k] = _ints(v)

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
	K["dh-tat"] = col
	var out := {}
	for k in K:
		out[k] = JSON.stringify(K[k])
	var tmp := SAVE + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(out))
	f.close()
	var dir := DirAccess.open("user://")
	if dir:
		if dir.file_exists(SAVE.get_file()):
			dir.remove(SAVE.get_file())
		dir.rename(tmp.get_file(), SAVE.get_file())
	changed.emit("save")

## texto no idioma do jogo: [pt, en] → um dos dois
func L(pair) -> String:
	if pair is Array:
		return pair[1] if Game.lang == "en" and pair.size() > 1 else pair[0]
	return str(pair)
