extends Screen
## Criação do personagem: pele, altura, rosto, cabelo e roupas, com prévia 3D.

const Avatar := preload("res://core/avatar.gd")

const TAB_N := [["Corpo", "Body"], ["Rosto", "Face"], ["Cabelo", "Hair"], ["Roupas", "Outfit"], ["Acessórios", "Extras"]]
const FACE_N := [["Rosto 1", "Face 1"], ["Rosto 2", "Face 2"], ["Rosto 3", "Face 3"], ["Rosto 4", "Face 4"], ["Caveira", "Skull"], ["Robô", "Robot"]]
const EAR_N := [["Normais", "Normal"], ["Élficas", "Elf"], ["Élficas longas", "Long elf"], ["Redondas", "Round"], ["Raposa", "Fox"], ["Coelho", "Bunny"], ["Morcego", "Bat"], ["Barbatanas", "Fins"], ["Robóticas", "Robotic"], ["Urso", "Bear"]]
const EYEK_N := [["Normais", "Normal"], ["Brilhantes", "Glowing"], ["Cílios", "Lashes"], ["Olho biônico", "Cyber eye"], ["Estrelas", "Stars"], ["Sonolentos", "Sleepy"]]
const NECK_N := [["Nada", "None"], ["Cachecol", "Scarf"], ["Gravata-borboleta", "Bow tie"], ["Gravata", "Tie"], ["Colar holo", "Holo necklace"], ["Corrente", "Chain"], ["Gola", "Collar"]]
const BEARD_N := [["Sem barba", "No beard"], ["Barba", "Beard"]]
const MARK_N := [["Nenhuma", "None"], ["Sardas", "Freckles"], ["Bochechas", "Blush"], ["Pintura", "War paint"], ["Cicatriz", "Scar"], ["Holográfica", "Holo lines"], ["Máscara", "Eye mask"]]
const HAIR_N := [["Careca", "Bald"], ["Longo", "Long"], ["Topete", "Quiff"], ["Médio", "Medium"], ["Raspado", "Buzz cut"], ["Moicano", "Mohawk"], ["Black power", "Afro"],
	["Coque", "Bun"], ["Rabo de cavalo", "Ponytail"], ["Maria-chiquinha", "Pigtails"], ["Espetado", "Spiky"], ["Cacheado", "Curly"],
	["Liso longo", "Long"], ["Chanel", "Bob"], ["Trança", "Braid"], ["Coque samurai", "Top knot"], ["Dois coques", "Space buns"], ["Ondulado", "Wavy"], ["Dreads", "Dreads"], ["Franja", "Fringe"]]
const OUT_N := [["Explorador", "Explorer"], ["Cavaleiro", "Knight"], ["Mago", "Mage"], ["Bárbaro", "Barbarian"], ["Guerreiro ósseo", "Bone warrior"], ["Ladino sombrio", "Shadow rogue"], ["Necromante", "Necromancer"], ["Lacaio", "Minion"]]
const PAT_N := [["Lisa", "Plain"], ["Listras", "Stripes"], ["Xadrez", "Checks"], ["Camuflada", "Camo"], ["Degradê", "Fade"], ["Losangos", "Diamonds"], ["Bolinhas", "Dots"], ["Zigue-zague", "Zigzag"], ["Colmeia holo", "Holo hex"], ["Chamas", "Flames"], ["Estrelas", "Stars"]]
const HAT_N := [["Nenhum", "None"], ["Chapéu de mago", "Wizard hat"], ["Elmo", "Helmet"], ["Gorro de pele", "Fur hat"], ["Capuz", "Hood"], ["Boné", "Cap"], ["Gorro", "Beanie"],
	["Coroa", "Crown"], ["Orelhas de gato", "Cat ears"], ["Chifres", "Horns"], ["Auréola", "Halo"], ["Elmo viking", "Viking helm"], ["Capuz sombrio", "Shadow hood"], ["Chapéu pontudo", "Pointed hat"], ["Cartola", "Top hat"], ["Faixa ninja", "Headband"], ["Flor", "Flower"], ["Antenas", "Antennae"]]
const ACC_N := [["Nenhum", "None"], ["Óculos", "Glasses"], ["Óculos escuros", "Sunglasses"], ["Visor holográfico", "Holo visor"], ["Tapa-olho", "Eye patch"], ["Lenço", "Bandana"], ["Fones", "Headphones"], ["Bigode", "Mustache"]]
const BACK_N := [["Nada", "None"], ["Mochila", "Backpack"], ["Aljava", "Quiver"], ["Escudo", "Shield"], ["Asas holográficas", "Holo wings"], ["Propulsor", "Jetpack"]]
const CAPE_N := [["Nenhuma", "None"], ["Explorador", "Explorer"], ["Mago", "Mage"], ["Cavaleiro", "Knight"], ["Bárbaro", "Barbarian"], ["Sombria", "Shadow"]]

var cfg := {}
var tab := 0
var first := false
var back_to := "menu"
var drag := false
var rot := 0.0
var _sc: ScrollContainer
var _scroll := 0

func _title() -> String:
	return Game.L("Crie seu personagem", "Create your character") if first else Game.L("Personagem", "Character")

func _ready() -> void:
	first = not St.has_avatar() or Game.arg("first", "") != ""
	tab = int(Game.arg("tab", "0"))
	back_to = str(Game.nav.get("back", "menu"))
	Game.nav = {}
	cfg = St.avatar()
	spin = false
	p_stage = 0.34
	super._ready()
	_preview()

func _back() -> void:
	if first:
		St.set_avatar(cfg)
	Game.goto(back_to)

func _process(dt: float) -> void:
	t += dt
	if shown and is_instance_valid(shown) and not drag:
		rot += dt * 0.35
	if shown and is_instance_valid(shown):
		shown.rotation.y = rot

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		drag = e.pressed
	elif e is InputEventScreenTouch:
		drag = e.pressed
	elif (e is InputEventMouseMotion or e is InputEventScreenDrag) and drag:
		rot += e.relative.x * 0.012
	else:
		super._unhandled_input(e)

func _preview() -> void:
	if shown and is_instance_valid(shown):
		shown.queue_free()
	var b := Beast.hero(Avatar.net_id(cfg, St.hs_cur()), 1.6)
	b.position = Vector3(0, 0.3, 0)
	b.rotation.y = rot
	stage.add_child(b)
	stage.visible = true
	shown = b

func _pick(k: String, v) -> void:
	cfg[k] = v
	cfg = Avatar.fix(cfg)
	Sfx.play("click")
	_preview()
	if _sc:
		_scroll = _sc.scroll_vertical
	refresh()

func _build() -> void:
	var v := left_panel(640)
	if first:
		var hl := UI.label(Game.L("Escolha a aparência do seu duelista. Você pode alterar depois no menu.", "Choose how your duelist looks. You can change it later from the menu."), 16, Color(1, 1, 1, 0.8))
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(hl)
	var names := []
	for n in TAB_N:
		names.append(Game.L(n[0], n[1]))
	tabs(v, names, tab, func(i):
		tab = i
		_sc = null
		refresh())
	var sc := scroll(v)
	_sc = sc
	var keep := _scroll
	_scroll = 0
	(func(): sc.scroll_vertical = keep).call_deferred()
	var c := UI.vbox(10)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(c)
	match tab:
		0:
			_colors(c, Game.L("Tom de pele", "Skin tone"), "skin", Avatar.SKIN_C)
			section(c, Game.L("Altura", "Height"), UI.GOLD)
			var hs := HSlider.new()
			hs.min_value = 0.88
			hs.max_value = 1.12
			hs.step = 0.02
			hs.value = float(cfg.h)
			hs.custom_minimum_size = Vector2(560, 36)
			hs.drag_ended.connect(func(_ch): _pick("h", hs.value))
			c.add_child(hs)
			var hl := UI.hbox(0)
			for tx in [Game.L("Baixo", "Short"), Game.L("Alto", "Tall")]:
				var l := UI.label(tx, 15, Color(1, 1, 1, 0.7))
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				if hl.get_child_count() > 0:
					l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				hl.add_child(l)
			hl.custom_minimum_size.x = 560
			c.add_child(hl)
		1:
			_opts(c, Game.L("Cabeça", "Head"), "face", FACE_N)
			_opts(c, Game.L("Olhos", "Eyes"), "eyek", EYEK_N)
			_colors(c, Game.L("Cor dos olhos", "Eye color"), "eyec", Avatar.EYE_C)
			_opts(c, Game.L("Orelhas", "Ears"), "ear", EAR_N)
			_opts(c, Game.L("Pintura", "Face paint"), "mark", MARK_N)
			_opts(c, Game.L("Barba", "Beard"), "beard", BEARD_N)
		2:
			_opts(c, Game.L("Estilo", "Style"), "hair", HAIR_N)
			_colors(c, Game.L("Cor do cabelo", "Hair color"), "hairc", Avatar.HAIR_C)
		3:
			_opts(c, Game.L("Parte de cima", "Top"), "top", OUT_N)
			_opts(c, Game.L("Calça", "Pants"), "legs", OUT_N)
			_colors(c, Game.L("Cor da roupa", "Outfit color"), "cloth", Avatar.CLOTH_C)
			_colors(c, Game.L("Cor da calça", "Pants color"), "legc", Avatar.CLOTH_C, Game.L("Igual", "Same"))
			_opts(c, Game.L("Estampa", "Pattern"), "pat", PAT_N)
		4:
			_opts(c, Game.L("Cabeça", "Headwear"), "hat", HAT_N)
			_opts(c, Game.L("Rosto", "Face"), "acc", ACC_N)
			_opts(c, Game.L("Pescoço", "Neck"), "neck", NECK_N)
			_opts(c, Game.L("Costas", "Back"), "back", BACK_N)
			_opts(c, Game.L("Capa", "Cape"), "cape", CAPE_N)
	var bh := UI.hbox(10)
	var rb := UI.button(Game.L("Aleatório", "Random"), "blue", 18)
	rb.custom_minimum_size = Vector2(170, 54)
	rb.pressed.connect(func():
		cfg = Avatar.random()
		Sfx.play("click")
		_preview()
		refresh())
	bh.add_child(rb)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bh.add_child(sp)
	var ok := UI.button(Game.L("Confirmar", "Confirm") if first else Game.L("Salvar", "Save"), "green", 20)
	ok.custom_minimum_size = Vector2(200, 54)
	ok.pressed.connect(func():
		St.set_avatar(cfg)
		Sfx.play("ach")
		Game.toast(Game.L("Personagem salvo.", "Character saved."))
		Game.goto(back_to))
	bh.add_child(ok)
	v.add_child(bh)

func _opts(c: Control, title: String, k: String, names: Array) -> void:
	section(c, title, UI.GOLD)
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", 8)
	fl.add_theme_constant_override("v_separation", 8)
	for i in names.size():
		var b := UI.button(Game.L(names[i][0], names[i][1]), "yellow" if int(cfg[k]) == i else "navy", 16)
		b.custom_minimum_size = Vector2(112, 44)
		var idx := i
		b.pressed.connect(func(): _pick(k, idx))
		fl.add_child(b)
	c.add_child(fl)

func _colors(c: Control, title: String, k: String, cols: Array, zero := "") -> void:
	section(c, title, UI.GOLD)
	var fl := HFlowContainer.new()
	fl.add_theme_constant_override("h_separation", 8)
	fl.add_theme_constant_override("v_separation", 8)
	for i in cols.size():
		var col: Color = cols[i]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(48, 48)
		var sel := int(cfg[k]) == i
		var bg := col if col.a > 0 else Color("#2a2f5a")
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, UI.box(bg, Color.WHITE if sel else Color(1, 1, 1, 0.25), 24, 4 if sel else 2))
		if col.a == 0:
			b.text = zero if zero != "" else Game.L("Orig.", "Orig.")
			b.add_theme_font_size_override("font_size", 12)
		b.tooltip_text = title
		var idx := i
		b.pressed.connect(func(): _pick(k, idx))
		fl.add_child(b)
	c.add_child(fl)
