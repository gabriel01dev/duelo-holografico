extends Control
## Analógico virtual (celular): arraste o botão de dentro; solta e ele volta ao centro.
## Sem class_name: use  const Joy := preload("res://core/joy.gd")  (pacotes de atualização não registram classes novas).
## moved(v): x de −1 (esquerda) a 1 (direita), y de −1 (cima) a 1 (baixo).

signal moved(v: Vector2)

var v := Vector2.ZERO
var _idx := -1
var _t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func _process(dt: float) -> void:
	_t += dt
	queue_redraw()

func _rad() -> float:
	return min(size.x, size.y) * 0.5 - 6.0

func _set_from(p: Vector2) -> void:
	var c := size * 0.5
	var d := (p - c) / _rad()
	if d.length() > 1.0:
		d = d.normalized()
	# zona morta pequena
	v = d if d.length() > 0.12 else Vector2.ZERO
	moved.emit(v)

func _release() -> void:
	_idx = -1
	v = Vector2.ZERO
	moved.emit(v)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and _idx < 0:
			_idx = e.index
			_set_from(e.position)
		elif not e.pressed and e.index == _idx:
			_release()
		accept_event()
	elif e is InputEventScreenDrag and e.index == _idx:
		_set_from(e.position)
		accept_event()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_idx = 0
			_set_from(e.position)
		else:
			_release()
		accept_event()
	elif e is InputEventMouseMotion and _idx == 0 and (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_set_from(e.position)
		accept_event()

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_release()

func _draw() -> void:
	var c := size * 0.5
	var r := _rad()
	draw_circle(c, r, Color(0.05, 0.04, 0.2, 0.55))
	draw_arc(c, r, 0, TAU, 64, Color(0.37, 0.94, 1.0, 0.75), 3.0, true)
	# setas: cima acelera, baixo freia
	var f := ThemeDB.fallback_font
	draw_string(f, c + Vector2(-9, -r + 26), "▲", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#7dffd6"))
	draw_string(f, c + Vector2(-9, r - 10), "▼", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#ffb547"))
	draw_string(f, c + Vector2(-r + 10, 7), "◀", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.7))
	draw_string(f, c + Vector2(r - 28, 7), "▶", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.7))
	var k := c + v * r * 0.78
	var pulse := 1.0 + sin(_t * 5.0) * 0.04 * (1.0 if v == Vector2.ZERO else 0.0)
	draw_circle(k, r * 0.36 * pulse, Color(0.37, 0.94, 1.0, 0.9 if _idx >= 0 else 0.65))
	draw_circle(k, r * 0.24 * pulse, Color(1, 1, 1, 0.85))
