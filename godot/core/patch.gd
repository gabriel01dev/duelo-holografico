extends Node
## Primeiro autoload: carrega o pacote de atualização baixado (user://upd/game-N.pck)
## ANTES de qualquer outro script do jogo, trocando os arquivos do pacote de fábrica.
## Não use class_name nem outros autoloads aqui: este script precisa compilar sozinho.
## Limites de um pacote de atualização: não pode criar class_name novo nem mudar o project.godot
## (autoloads, entradas). Para isso, publique um executável/APK novo e suba BASE.

const BASE := 100          # versão do jogo embutida neste executável/APK
const DIR := "user://upd"

var loaded := 0            # versão do pacote carregado (0 = de fábrica)

static func rd(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {}
	var v = JSON.parse_string(FileAccess.get_file_as_string(p))
	return v if v is Dictionary else {}

static func wr(p: String, d: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))

func _init() -> void:
	if OS.has_feature("editor") or OS.get_environment("HB_NOPATCH") != "":
		return
	var r := rd(DIR + "/ready.json")
	var ver := int(r.get("ver", 0))
	var file := str(r.get("file", ""))
	if ver <= BASE or int(r.get("base", 0)) > BASE or file == "" or not FileAccess.file_exists(file):
		return
	var st := rd(DIR + "/state.json")
	if int(st.get("ok", 0)) != ver:
		# o pacote ainda não abriu o menu: depois de 2 tentativas sem sucesso volta para a versão de fábrica
		var boots := int(st.get("boots", 0)) if int(st.get("trying", 0)) == ver else 0
		if boots >= 2:
			DirAccess.remove_absolute(file)
			DirAccess.remove_absolute(DIR + "/ready.json")
			wr(DIR + "/state.json", {"bad": ver})
			return
		wr(DIR + "/state.json", {"trying": ver, "boots": boots + 1, "ok": int(st.get("ok", 0))})
	if ProjectSettings.load_resource_pack(file, true):
		loaded = ver
