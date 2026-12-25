extends Node
## Sons do modo tático: canais com eco curto (tiros e mundo), reprodutores reaproveitados (sem criar um por som)
## e variações de cada tiro. Tiros distantes ficam abafados (filtro por distância).

const DIR := "res://tatico/assets/sons/"
const SHOTS := {"pistola": 4, "smg": 4, "fuzil": 4, "escopeta": 3, "sniper": 3}

static var _cache := {}
var _p2: Array[AudioStreamPlayer] = []
var _p3: Array[AudioStreamPlayer3D] = []
var _i2 := 0
var _i3 := 0

static func stream(name: String) -> AudioStream:
	if not _cache.has(name):
		var p := DIR + name + ".ogg"
		_cache[name] = load(p) if ResourceLoader.exists(p) else null
	return _cache[name]

## cria os canais uma vez: Tiro (compressor + eco curto) e Mundo (eco), ambos indo para o Master com limitador
static func ensure_buses() -> void:
	if AudioServer.get_bus_index("Tiro") != -1:
		return
	var m := AudioServer.get_bus_index("Master")
	if AudioServer.get_bus_effect_count(m) == 0:
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -0.5
		AudioServer.add_bus_effect(m, lim)
	for b in [["Tiro", 0.16, 0.5], ["Mundo", 0.22, 0.6], ["Iface", 0.0, 0.0]]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, b[0])
		AudioServer.set_bus_send(i, "Master")
		if b[0] == "Tiro":
			var c := AudioEffectCompressor.new()
			c.threshold = -14.0
			c.ratio = 3.0
			c.attack_us = 200.0
			c.release_ms = 120.0
			AudioServer.add_bus_effect(i, c)
		if b[1] > 0.0:
			var r := AudioEffectReverb.new()
			r.room_size = b[2]
			r.damping = 0.55
			r.wet = b[1]
			r.dry = 1.0
			r.spread = 0.8
			r.predelay_msec = 25.0
			AudioServer.add_bus_effect(i, r)

func _ready() -> void:
	ensure_buses()
	for i in 16:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_p2.append(p)
	for i in 28:
		var q := AudioStreamPlayer3D.new()
		q.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		q.attenuation_filter_db = -18.0
		q.attenuation_filter_cutoff_hz = 9000.0
		q.max_polyphony = 1
		add_child(q)
		_p3.append(q)

func _vol(db: float) -> float:
	return db + linear_to_db(maxf(0.001, float(Game.cfg.get("sfx", 0.9))))

## som "na cabeça" (do próprio jogador ou da interface)
func play(name: String, db: float = 0.0, pitch: float = 1.0, bus: String = "Iface") -> void:
	var s := stream(name)
	if s == null:
		return
	var p: AudioStreamPlayer = null
	for k in _p2.size():
		var c: AudioStreamPlayer = _p2[(_i2 + k) % _p2.size()]
		if not c.playing:
			p = c
			_i2 = (_i2 + k + 1) % _p2.size()
			break
	if p == null:
		p = _p2[_i2]
		_i2 = (_i2 + 1) % _p2.size()
	p.stream = s
	p.bus = bus
	p.volume_db = _vol(db)
	p.pitch_scale = pitch * randf_range(0.97, 1.03)
	p.play()

## som no mundo 3D (passos, tiros dos outros, poderes)
func play3(name: String, at: Vector3, db: float = 0.0, pitch: float = 1.0, size: float = 8.0, maxd: float = 80.0, bus: String = "Mundo") -> void:
	var s := stream(name)
	if s == null:
		return
	var p: AudioStreamPlayer3D = null
	for k in _p3.size():
		var c: AudioStreamPlayer3D = _p3[(_i3 + k) % _p3.size()]
		if not c.playing:
			p = c
			_i3 = (_i3 + k + 1) % _p3.size()
			break
	if p == null:
		p = _p3[_i3]
		_i3 = (_i3 + 1) % _p3.size()
	p.stream = s
	p.bus = bus
	p.global_position = at
	p.unit_size = size
	p.max_distance = maxd
	p.volume_db = _vol(db)
	p.pitch_scale = pitch * randf_range(0.96, 1.04)
	p.play()

func shot_name(gun: String) -> String:
	return "tiro_%s_%d" % [gun, randi_range(1, int(SHOTS.get(gun, 1)))]

## tiro do jogador: forte e com um pouco de eco
func shot(gun: String) -> void:
	play(shot_name(gun), -2.0, 1.0, "Tiro")

## tiro de outro combatente: 3D, abafado de longe
func shot3(gun: String, at: Vector3) -> void:
	play3(shot_name(gun), at, 3.0, 1.0, 16.0, 120.0, "Tiro")
