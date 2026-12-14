extends Node
## Sons e músicas. Cada efeito pode ter várias variações (x_hit1, x_hit2…).

var _cache := {}
var _vars := {}
var _pool: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _music2: AudioStreamPlayer
var _cur_music := ""

const MUS := {"menu": "mus_menu", "arena": ["mus_battle1", "mus_battle2", "mus_battle3", "mus_battle4", "mus_battle5"], "boss": "mus_boss", "victory": "mus_victory", "coll": "mus_coll", "hero": "mus_hero", "winter": "mus_winter"}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var d := DirAccess.open("res://assets/audio")
	if d:
		for f in d.get_files():
			var n := f.trim_suffix(".import")
			if not n.ends_with(".mp3"):
				continue
			n = n.trim_suffix(".mp3")
			var base := n.rstrip("0123456789")
			if not _vars.has(base):
				_vars[base] = []
			if not _vars[base].has(n):
				_vars[base].append(n)
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	_music2 = AudioStreamPlayer.new()
	add_child(_music)
	add_child(_music2)

func _stream(name: String) -> AudioStream:
	if _cache.has(name):
		return _cache[name]
	var p := "res://assets/audio/%s.mp3" % name
	var s: AudioStream = load(p) if ResourceLoader.exists(p) else null
	_cache[name] = s
	return s

func samp(k: String, v: float = 1.0, delay: float = 0.0, rate: float = 1.0) -> void:
	var list: Array = _vars.get("x_" + k, [])
	if list.is_empty():
		return
	var s := _stream(list[randi() % list.size()])
	if not s:
		return
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	var pl: AudioStreamPlayer = null
	for p in _pool:
		if not p.playing:
			pl = p
			break
	if pl == null:
		pl = _pool[randi() % _pool.size()]
	pl.stream = s
	pl.volume_db = linear_to_db(max(0.001, v * float(Game.cfg.sfx)))
	pl.pitch_scale = rate * randf_range(0.96, 1.04)
	pl.play()

func play(n: String) -> void:
	match n:
		"click": samp("click", 0.8)
		"hover": samp("hover", 0.3)
		"move": samp("move"); samp("whoosh", 0.3, 0.04)
		"scan": samp("shimmer", 0.7); samp("whoosh", 0.35)
		"flip": samp("flip")
		"draw": samp("draw")
		"hit": samp("hit", 0.95)
		"holo", "slash": samp("slash"); samp("whoosh", 0.45)
		"fogo", "agua", "terra": samp(n)
		"ar": samp("ar"); samp("whoosh", 0.7, 0.07)
		"mugic": samp("spell", 0.9); samp("shimmer", 0.45, 0.12)
		"ko": samp("die"); samp("boom", 0.75, 0.15)
		"deny": samp("deny", 0.75)
		"turn": samp("turn", 0.7)
		"riser": samp("riser", 0.8)
		"buzz":
			for i in 4:
				samp("buzz", 0.45, i * 0.09, 1.2)
		"win": samp("jwin", 0.9); samp("cheer", 0.5, 0.4)
		"lose": samp("jlose", 0.9)
		"ach": samp("jach", 0.9)
		"cheer": samp("cheer", 0.6)
		"launch": samp("whoosh", 1.0); samp("boom", 0.4, 0.0, 1.3)
		"clash": samp("gong", 0.6); samp("boom", 0.55, 0.05); samp("roar", 0.45, 0.12)
		"tick": samp("click", 0.75, 0.0, 1.6)
		"supercut": samp("super", 0.9); samp("whoosh", 0.6)
		"roar": samp("roar", 0.7)
		"coin": samp("coin", 0.8)
		"gem": samp("gem", 0.8)
		"gong": samp("gong", 0.8)
		"zap": samp("zap", 0.8)
		"boom": samp("boom", 0.8)
		_: samp(n)

func music(key: String) -> void:
	var v = MUS.get(key, key)
	var name: String = v[randi() % v.size()] if v is Array else str(v)
	if name == _cur_music:
		return
	_cur_music = name
	var s := _stream(name)
	if not s:
		return
	if s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = true
	var old := _music
	_music = _music2
	_music2 = old
	_music.stream = s
	_music.volume_db = -40
	_music.play()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_music, "volume_db", linear_to_db(max(0.001, float(Game.cfg.music) * 0.55)), 1.2)
	tw.tween_property(_music2, "volume_db", -60.0, 1.0)
	tw.chain().tween_callback(_music2.stop)

func stop_music() -> void:
	_cur_music = ""
	var tw := create_tween()
	tw.tween_property(_music, "volume_db", -60.0, 0.6)
	tw.tween_callback(_music.stop)

func apply_volume() -> void:
	if _music.playing:
		_music.volume_db = linear_to_db(max(0.001, float(Game.cfg.music) * 0.55))
