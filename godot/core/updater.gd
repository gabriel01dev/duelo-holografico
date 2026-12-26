class_name Updater
extends RefCounted
## Atualização automática.
## Baixa o pacote novo do jogo (.pck), confere o SHA-256 e guarda em user://upd.
## Na próxima abertura o autoload Patch carrega esse pacote antes do resto do jogo.
## PC reinicia sozinho; no Android o pacote entra quando o jogo for aberto de novo.
## Manifesto: {ver, base, notes:{pt:[...], en:[...]}, pck:{desktop:{url,sha,size}, android:{...}}, full:{desktop:url, android:url}}

const MANIFEST := "https://raw.githubusercontent.com/gabriel01dev/duelo-holografico/main/release/godot.json"
const DIR := "user://upd"

static var full_url := ""      # quando é preciso baixar um executável/APK novo
static var pending := 0        # pacote baixado que entra na próxima abertura (Android)
static var notes: Array = []       # novidades da versão do manifesto, no idioma do jogo
static var latest := 0             # versão do manifesto

static func desktop() -> bool:
	return OS.get_name() in ["Windows", "Linux", "macOS"] and not OS.has_feature("editor")

static func _rd(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {}
	var v = JSON.parse_string(FileAccess.get_file_as_string(p))
	return v if v is Dictionary else {}

static func _wr(p: String, d: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))

static func _restart(tree: SceneTree) -> bool:
	if OS.get_name() == "Android":
		return false
	if OS.create_process(OS.get_executable_path(), OS.get_cmdline_args()) > 0:
		tree.quit()
		return true
	return false

static func _platform() -> String:
	return "android" if OS.get_name() == "Android" else "desktop"

## chamado quando o menu abriu: o pacote atual funciona; apaga pacotes velhos
static func mark_ok() -> void:
	if OS.has_feature("editor"):
		return
	var st := _rd(DIR + "/state.json")
	if int(st.get("ok", 0)) != Game.VERSION:
		_wr(DIR + "/state.json", {"ok": Game.VERSION})
	# sobra da troca de executável feita pelo app antigo do Windows
	var old_exe := OS.get_executable_path() + ".old"
	if desktop() and FileAccess.file_exists(old_exe):
		DirAccess.remove_absolute(old_exe)
	var keep := str(_rd(DIR + "/ready.json").get("file", "")).get_file()
	var da := DirAccess.open(DIR)
	if da:
		for f in da.get_files():
			if f.begins_with("game-") and f != keep:
				da.remove(f)

## procura atualização; on_progress(texto, 0..1). Devolve true se o jogo vai reiniciar.
static func check(host: Node, on_progress: Callable) -> bool:
	if OS.has_feature("editor"):
		return false
	var mf := OS.get_environment("HB_MANIFEST")
	var j := {}
	for i in 3:   # internet instável: tenta de novo antes de desistir
		j = await _get_json(host, mf if mf != "" else MANIFEST)
		if not j.is_empty():
			break
		await host.get_tree().create_timer(1.0 + i).timeout
	if j.is_empty():
		return false
	var nt = j.get("notes", [])
	if nt is Dictionary:
		nt = nt.get(Game.lang, nt.get("pt", []))
	notes = nt if nt is Array else []
	latest = int(j.get("ver", 0))
	var ver := int(j.get("ver", 0))
	if ver <= Game.VERSION:
		return false
	var base_v: int = Patch.BASE
	var full = j.get("full", {})
	if int(j.get("base", 0)) > base_v:
		# a versão nova precisa de um executável/APK novo
		if full is Dictionary:
			full_url = str(full.get(_platform(), ""))
			# PC: baixa o executável novo e troca sozinho (se não der, o menu mostra o link)
			var fk := "linux" if OS.get_name() == "Linux" else ("desktop" if OS.get_name() == "Windows" else "")
			var fu := str(full.get(fk, "")) if fk != "" else ""
			var fs = j.get("full_sha", {})
			if fu != "" and desktop():
				if await _swap_exe(host, fu, str(fs.get(fk, "")) if fs is Dictionary else "", on_progress):
					return true
		return false
	var P = j.get("pck", {})
	P = P.get(_platform()) if P is Dictionary else null
	if not (P is Dictionary) or str(P.get("url", "")) == "":
		return false
	if int(_rd(DIR + "/state.json").get("bad", 0)) == ver:
		return false   # esse pacote já falhou neste aparelho
	var path := DIR + "/game-%d.pck" % ver
	DirAccess.make_dir_recursive_absolute(DIR)
	if not (FileAccess.file_exists(path) and _sha(path) == str(P.get("sha", ""))):
		on_progress.call(Game.L("Baixando atualização…", "Downloading update…"), 0.0)
		var ok := await _download(host, str(P.url), path + ".part", int(P.get("size", 0)), on_progress)
		if not ok or _sha(path + ".part") != str(P.get("sha", "")):
			DirAccess.remove_absolute(path + ".part")
			return false
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		DirAccess.rename_absolute(path + ".part", path)
	_wr(DIR + "/ready.json", {"ver": ver, "file": path, "base": int(j.get("base", 0))})
	_wr(DIR + "/state.json", {"ok": int(_rd(DIR + "/state.json").get("ok", 0))})
	pending = ver
	on_progress.call(Game.L("Atualização instalada. Reiniciando…", "Update installed. Restarting…"), 1.0)
	await host.get_tree().create_timer(0.6).timeout
	return _restart(host.get_tree())

## troca o próprio executável pelo novo e reabre o jogo. Falha sem estragar nada (pasta sem permissão, download ruim).
static func _swap_exe(host: Node, url: String, sha: String, on_progress: Callable) -> bool:
	var exe := OS.get_executable_path()
	var nw := exe + ".new"
	var old := exe + ".old"
	var t := FileAccess.open(nw, FileAccess.WRITE)
	if t == null:
		return false   # sem permissão de escrita na pasta do jogo
	t.close()
	on_progress.call(Game.L("Baixando versão nova…", "Downloading new version…"), 0.0)
	var ok := await _download(host, url, nw, 0, on_progress)
	var good := ok and FileAccess.file_exists(nw)
	if good:
		var f := FileAccess.open(nw, FileAccess.READ)
		good = f != null and f.get_length() > 20000000
		if good and OS.get_name() == "Windows":
			good = f.get_buffer(2).get_string_from_ascii() == "MZ"
		if f:
			f.close()
	if good and sha != "":
		good = _sha(nw) == sha
	if not good:
		DirAccess.remove_absolute(nw)
		return false
	if OS.get_name() != "Windows":
		OS.execute("chmod", ["+x", nw])
	if FileAccess.file_exists(old):
		DirAccess.remove_absolute(old)
	# o Windows deixa renomear o executável aberto; o .old é apagado na próxima abertura (mark_ok)
	if DirAccess.rename_absolute(exe, old) != OK:
		DirAccess.remove_absolute(nw)
		return false
	if DirAccess.rename_absolute(nw, exe) != OK:
		DirAccess.rename_absolute(old, exe)
		DirAccess.remove_absolute(nw)
		return false
	DirAccess.remove_absolute(DIR + "/ready.json")   # pacote antigo não vale para o executável novo
	full_url = ""
	on_progress.call(Game.L("Versão nova instalada. Reabrindo…", "New version installed. Reopening…"), 1.0)
	await host.get_tree().create_timer(0.6).timeout
	if OS.create_process(exe, OS.get_cmdline_args()) > 0:
		host.get_tree().quit()
		return true
	return false

static func _get_json(host: Node, url: String) -> Dictionary:
	var rq := HTTPRequest.new()
	rq.timeout = 10.0
	host.add_child(rq)
	if rq.request(url + "?t=%d" % Time.get_unix_time_from_system()) != OK:
		rq.queue_free()
		return {}
	var res: Array = await rq.request_completed
	rq.queue_free()
	if int(res[0]) != HTTPRequest.RESULT_SUCCESS or int(res[1]) != 200:
		return {}
	var v = JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8())
	return v if v is Dictionary else {}

static func _download(host: Node, url: String, to: String, size: int, on_progress: Callable) -> bool:
	var rq := HTTPRequest.new()
	rq.download_file = to
	rq.download_chunk_size = 262144
	rq.timeout = 0
	host.add_child(rq)
	if rq.request(url) != OK:
		rq.queue_free()
		return false
	var done := [false, 0, 0]
	rq.request_completed.connect(func(r, c, _h, _b):
		done[0] = true
		done[1] = r
		done[2] = c)
	while not done[0]:
		await host.get_tree().create_timer(0.2).timeout
		var tot := size if size > 0 else rq.get_body_size()
		if tot > 0:
			on_progress.call(Game.L("Baixando atualização… %d%%", "Downloading update… %d%%") % int(100.0 * rq.get_downloaded_bytes() / tot), float(rq.get_downloaded_bytes()) / tot)
	rq.queue_free()
	return int(done[1]) == HTTPRequest.RESULT_SUCCESS and int(done[2]) == 200

static func _sha(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	while not f.eof_reached():
		h.update(f.get_buffer(1 << 20))
	return h.finish().hex_encode()
