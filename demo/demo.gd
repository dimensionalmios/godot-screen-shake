extends Node2D

# Screen Shake demo. Every kind of shake on its own key, the exact call shown on
# screen. The interface stays still: it is on a CanvasLayer, the camera only
# moves the world. Press P to let the demo play every shake in turn.

const W := 1280.0
const H := 720.0
# key, label, what the demo calls
const MOVES := [
	[KEY_1, "light hit", "shake(0.3)"],
	[KEY_2, "heavy hit", "shake(0.7)"],
	[KEY_3, "left and right", "shake_horizontal(0.6)"],
	[KEY_4, "up and down", "shake_vertical(0.6)"],
	[KEY_5, "along a blow", "shake_along(0.6, Vector2.RIGHT)"],
	[KEY_6, "twist", "shake_rotation(0.7)"],
	[KEY_7, "recoil", "kick(Vector2.DOWN, 0.7)"],
	[KEY_8, "zoom punch", "zoom_punch(0.6)"],
	[KEY_9, "rumble", "rumble(0.45, 1.5)"],
	[KEY_0, "nausea", "sway(0.8, 2.5)"],
	[KEY_E, "explosion", "preset(\"explosion\")"],
	[KEY_L, "landing", "preset(\"landing\")"],
]

var cam: Camera2D
var shaker: ScreenShake
var golem: Sprite2D
var _help: Label
var _caption: Label
var _call: Label
var _auto := false
var _auto_i := 0
var _auto_t := 0.0


func _ready() -> void:
	var bg := Sprite2D.new()
	bg.texture = load("res://demo/assets/backdrop.png")
	bg.centered = false
	# the backdrop is larger than the screen, so shaking never shows its edge
	bg.position = Vector2(W - bg.texture.get_width(), H - bg.texture.get_height()) * 0.5
	add_child(bg)
	_sprite("res://demo/assets/knight.png", Vector2(470, 700))
	golem = _sprite("res://demo/assets/golem.png", Vector2(830, 700))
	golem.flip_h = true

	cam = Camera2D.new()
	cam.position = Vector2(W, H) * 0.5
	cam.ignore_rotation = false
	add_child(cam)
	shaker = ScreenShake.new()
	cam.add_child(shaker)

	var ui := CanvasLayer.new()
	add_child(ui)
	# the keys on two lines, half of the moves on each
	var lines := ["SCREEN SHAKE  ", "P: play them all  "]
	for i in MOVES.size():
		lines[0 if i < 6 else 1] += "  %s %s" % [OS.get_keycode_string(MOVES[i][0]), MOVES[i][1]]
	_help = _label(ui, Vector2(24, 14), 18, Color(1, 1, 1, 0.92))
	_help.text = lines[0] + "\n" + lines[1]
	# the name of the shake and its call, in the empty sky
	_caption = _label(ui, Vector2(0, 110), 44, Color(1, 1, 1))
	_caption.size = Vector2(W, 56)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_call = _label(ui, Vector2(0, 168), 26, Color(1.0, 0.82, 0.45))
	_call.size = Vector2(W, 40)
	_call.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _sprite(path: String, feet: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.centered = false
	s.scale = Vector2(0.7, 0.7)
	# the feet are 56 texture pixels above the bottom of the picture
	s.position = feet - Vector2(s.texture.get_width() * 0.5, s.texture.get_height() - 56.0) * s.scale
	add_child(s)
	return s


func _label(parent: Node, pos: Vector2, size: int, col: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 8)
	parent.add_child(l)
	return l


## Plays one of MOVES and shows its call.
func play(i: int) -> void:
	var m: Array = MOVES[i]
	_caption.text = m[1].to_upper()
	_call.text = "$Camera2D/ScreenShake." + m[2]
	match i:
		0: shaker.shake(0.3)
		1: shaker.shake(0.7)
		2: shaker.shake_horizontal(0.6)
		3: shaker.shake_vertical(0.6)
		4: shaker.shake_along(0.6, Vector2.RIGHT)
		5: shaker.shake_rotation(0.7)
		6: shaker.kick(Vector2.DOWN, 0.7)
		7: shaker.zoom_punch(0.6)
		8: shaker.rumble(0.45, 1.5)
		9: shaker.sway(0.8, 2.5)
		10: shaker.preset("explosion")
		11: shaker.preset("landing")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode if event.physical_keycode >= KEY_0 and event.physical_keycode <= KEY_9 else event.keycode  # digits by their place on the keyboard (on AZERTY they are typed with Shift), letters by their label
		if key == KEY_P:
			_auto = not _auto
			_auto_i = 0
			_auto_t = 0.0
			return
		for i in MOVES.size():
			if MOVES[i][0] == key:
				_auto = false
				play(i)


func _process(delta: float) -> void:
	if not _auto:
		return
	_auto_t -= delta
	if _auto_t <= 0.0 and not shaker.is_shaking():
		play(_auto_i)
		_auto_i = (_auto_i + 1) % MOVES.size()
		_auto_t = 1.4
