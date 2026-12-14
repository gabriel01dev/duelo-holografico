class_name Migrate
extends RefCounted
## Traz o progresso da versão antiga (página dentro do app, WebView) para a versão nova.
## Lê o "localStorage" que o WebView/WebView2 guarda em arquivos LevelDB no próprio aparelho.

## pastas onde a versão antiga guardava os dados
static func dirs() -> Array:
	var out := []
	if OS.get_name() == "Android":
		var base := OS.get_user_data_dir().get_base_dir()   # /data/user/0/app.duelo.holografico
		for sub in ["app_webview/Default/Local Storage/leveldb", "app_webview/Local Storage/leveldb"]:
			out.append(base.path_join(sub))
	elif OS.get_name() == "Windows":
		var ad := OS.get_environment("APPDATA")
		if ad != "":
			out.append(ad.path_join("DueloHolografico/EBWebView/Default/Local Storage/leveldb"))
	var extra := OS.get_environment("HB_MIGRATE_DIR")   # testes
	if extra != "":
		out.append(extra)
	return out

## devolve {chave: texto} com as chaves "dh-*" mais novas encontradas
static func read_old() -> Dictionary:
	var best := {}   # chave -> [seq, valor ou null]
	for d in dirs():
		if not DirAccess.dir_exists_absolute(d):
			continue
		var da := DirAccess.open(d)
		if da == null:
			continue
		for f in da.get_files():
			var p: String = d.path_join(f)
			var data := FileAccess.get_file_as_bytes(p)
			if data.is_empty():
				continue
			if f.ends_with(".log"):
				_log(data, best)
			elif f.ends_with(".ldb") or f.ends_with(".sst"):
				_table(data, best)
	var out := {}
	for k in best:
		if best[k][1] != null:
			out[k] = best[k][1]
	return out

# ---------- registro (write-ahead log) ----------
static func _log(b: PackedByteArray, best: Dictionary) -> void:
	var rec := PackedByteArray()
	var pos := 0
	var n := b.size()
	while pos + 7 <= n:
		var left := 32768 - (pos % 32768)
		if left < 7:
			pos += left
			continue
		var ln := b[pos + 4] | (b[pos + 5] << 8)
		var typ := b[pos + 6]
		var s := pos + 7
		if typ == 0 and ln == 0:
			pos += left
			continue
		if s + ln > n:
			break
		var frag := b.slice(s, s + ln)
		pos = s + ln
		match typ:
			1:
				_batch(frag, best)
			2:
				rec = frag
			3:
				rec.append_array(frag)
			4:
				rec.append_array(frag)
				_batch(rec, best)
				rec = PackedByteArray()

static func _batch(w: PackedByteArray, best: Dictionary) -> void:
	if w.size() < 12:
		return
	var seq := w.decode_u64(0)
	var cnt := w.decode_u32(8)
	var p := [12]
	for i in cnt:
		if p[0] >= w.size():
			return
		var tag := w[p[0]]
		p[0] += 1
		var kl := _varint(w, p)
		var key := w.slice(p[0], p[0] + kl)
		p[0] += kl
		if tag == 1:
			var vl := _varint(w, p)
			var val := w.slice(p[0], p[0] + vl)
			p[0] += vl
			_put(key, val, seq + i, best)
		elif tag == 0:
			_put(key, null, seq + i, best)
		else:
			return

# ---------- tabela (.ldb) ----------
static func _table(b: PackedByteArray, best: Dictionary) -> void:
	var n := b.size()
	if n < 48:
		return
	var ft := n - 48
	var p := [ft]
	_varint(b, p)
	_varint(b, p)        # metaindex
	var io := _varint(b, p)
	var isz := _varint(b, p)
	var idx := _block(b, io, isz)
	for e in _entries(idx):
		var hp := [0]
		var off := _varint(e[1], hp)
		var sz := _varint(e[1], hp)
		var blk := _block(b, off, sz)
		for kv in _entries(blk):
			var ik: PackedByteArray = kv[0]
			if ik.size() < 8:
				continue
			var tail := ik.decode_u64(ik.size() - 8)
			var seq := tail >> 8
			var typ := tail & 0xff
			_put(ik.slice(0, ik.size() - 8), kv[1] if typ == 1 else null, seq, best)

static func _block(b: PackedByteArray, off: int, sz: int) -> PackedByteArray:
	if off < 0 or off + sz + 1 > b.size():
		return PackedByteArray()
	var raw := b.slice(off, off + sz)
	if b[off + sz] == 1:
		return _snappy(raw)
	return raw

static func _entries(blk: PackedByteArray) -> Array:
	var out := []
	var n := blk.size()
	if n < 4:
		return out
	var nr := blk.decode_u32(n - 4)
	var end := n - 4 - nr * 4
	if end < 0:
		return out
	var p := [0]
	var last := PackedByteArray()
	while p[0] < end:
		var sh := _varint(blk, p)
		var ns := _varint(blk, p)
		var vl := _varint(blk, p)
		if sh > last.size() or p[0] + ns + vl > end:
			break
		var key := last.slice(0, sh)
		key.append_array(blk.slice(p[0], p[0] + ns))
		p[0] += ns
		var val := blk.slice(p[0], p[0] + vl)
		p[0] += vl
		out.append([key, val])
		last = key
	return out

# ---------- chave/valor do Chromium ----------
## chave: "_" + origem + 0x00 + (0x01 latin-1 | 0x00 utf-16) + nome ; valor: 0x01 latin-1 | 0x00 utf-16
static func _put(key: PackedByteArray, val, seq: int, best: Dictionary) -> void:
	if key.size() < 4 or key[0] != 0x5f:
		return
	var z := key.find(0)
	if z < 0 or z + 1 >= key.size():
		return
	var name := _str(key.slice(z + 1))
	if not name.begins_with("dh-"):
		return
	if best.has(name) and int(best[name][0]) > seq:
		return
	best[name] = [seq, _str(val) if val != null else null]

static func _str(v: PackedByteArray) -> String:
	if v.is_empty():
		return ""
	var body := v.slice(1)
	if v[0] == 0:
		return body.get_string_from_utf16()
	# latin-1
	var s := ""
	var u8 := true
	for c in body:
		if c >= 0x80:
			u8 = false
			break
	if u8:
		return body.get_string_from_ascii()
	for c in body:
		s += char(c)
	return s

static func _varint(b: PackedByteArray, p: Array) -> int:
	var r := 0
	var sh := 0
	while p[0] < b.size():
		var c := b[p[0]]
		p[0] += 1
		r |= (c & 0x7f) << sh
		if c < 0x80:
			break
		sh += 7
	return r

static func _snappy(s: PackedByteArray) -> PackedByteArray:
	var p := [0]
	var n := _varint(s, p)
	var o := PackedByteArray()
	o.resize(n)
	var op := 0
	var i: int = p[0]
	while i < s.size() and op < n:
		var tag := s[i]
		i += 1
		var t := tag & 3
		if t == 0:
			var ln := (tag >> 2) + 1
			if ln > 60:
				var nb := ln - 60
				ln = 0
				for k in nb:
					ln |= s[i + k] << (8 * k)
				ln += 1
				i += nb
			for k in ln:
				if op >= n or i + k >= s.size():
					break
				o[op] = s[i + k]
				op += 1
			i += ln
		else:
			var ln := 0
			var off := 0
			if t == 1:
				ln = ((tag >> 2) & 7) + 4
				off = ((tag >> 5) << 8) | s[i]
				i += 1
			elif t == 2:
				ln = (tag >> 2) + 1
				off = s[i] | (s[i + 1] << 8)
				i += 2
			else:
				ln = (tag >> 2) + 1
				off = s.decode_u32(i)
				i += 4
			if off <= 0 or off > op:
				break
			for k in ln:
				if op >= n:
					break
				o[op] = o[op - off]
				op += 1
	return o
