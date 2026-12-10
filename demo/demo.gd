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
var _knight: Sprite2D
var _lunge_t := -10.0      # when the last sword blow started
var _lunge_power := 0.0
var _bg: Sprite2D
var _t := 0.0
var _help: Label
var _caption: Label
var _call: Label
var _auto := true        # the tour plays on its own until a key is pressed
var _idle := 0.0
var _cap_t := -10.0      # when the caption was set: it fades out after a while
var _auto_i := 0
var _auto_t := 0.0
var _fx: _Fx            # what causes each shake: sparks, dust, a blast
var _hop := {}           # sprite -> [start time, height, from above]


func _ready() -> void:
	var bg := Sprite2D.new()
	bg.texture = load("res://demo/assets/backdrop.png")
	bg.centered = false
	# the backdrop is larger than the screen, so shaking never shows its edge
	bg.position = Vector2(W - bg.texture.get_width(), H - bg.texture.get_height()) * 0.5
	add_child(bg)
	_bg = bg
	_knight = _sprite("res://demo/assets/knight.png", Vector2(470, 700))
	# the golem picture faces left: right of the knight, it faces him as drawn
	golem = _sprite("res://demo/assets/golem.png", Vector2(830, 700))

	_fx = _Fx.new()
	add_child(_fx)

	cam = Camera2D.new()
	cam.position = Vector2(W, H) * 0.5
	cam.ignore_rotation = false
	add_child(cam)
	shaker = ScreenShake.new()
	cam.add_child(shaker)

	var ui := CanvasLayer.new()
	add_child(ui)
	# the keys on two lines, half of the moves on each
	var lines := ["SCREEN SHAKE  ", "P: play them all   click: a hit  "]
	for i in MOVES.size():
		lines[0 if i < 6 else 1] += "  %s %s" % [OS.get_keycode_string(MOVES[i][0]), MOVES[i][1]]
	_help = _label(ui, Vector2(24, 14), 18, Color(1, 1, 1, 0.92))
	_help.text = lines[0] + "\n" + lines[1]
	# the name of the shake and its call, in the empty sky
	_caption = _label(ui, Vector2(0, 110), 44, Color(1, 1, 1))
	_caption.size = Vector2(W, 56)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_call = _label(ui, Vector2(0, 168), 26, Color(1.0, 0.82, 0.45))
	# the code line on a translucent pill: thin yellow text on the bright sky was hard to read
	var pill := StyleBoxFlat.new()
	pill.bg_color = Color(0.04, 0.05, 0.1, 0.6)
	pill.set_corner_radius_all(10)
	pill.content_margin_left = 14
	pill.content_margin_right = 14
	pill.content_margin_top = 2
	pill.content_margin_bottom = 4
	_call.add_theme_stylebox_override("normal", pill)
	# a wide window shows more of the scene instead of black bars
	get_viewport().size_changed.connect(_layout)
	_layout.call_deferred()


# the camera stays on the middle of the scene; the backdrop grows to cover a wider window
# (with room left for the shake) and the captions stay centred on it
func _layout() -> void:
	var w := get_viewport_rect().size.x
	var k := maxf((w + 160.0) / float(_bg.texture.get_width()), 1.0)
	_bg.scale = Vector2(k, k)
	# it grows downwards from a fixed top, so the sun near the top stays whole in a wide window
	_bg.position = Vector2(W * 0.5 - _bg.texture.get_width() * k * 0.5, (H - _bg.texture.get_height()) * 0.5)
	_caption.size.x = w
	_place_call()


# the code line fits its text (its pill too), centred in the window
func _place_call() -> void:
	_call.size = Vector2.ZERO
	_call.reset_size()
	_call.position.x = (get_viewport_rect().size.x - _call.size.x) * 0.5


func _sprite(path: String, feet: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.centered = false
	s.scale = Vector2(0.7, 0.7)
	# the feet are 56 texture pixels above the bottom of the picture
	s.position = feet - Vector2(s.texture.get_width() * 0.5, s.texture.get_height() - 56.0) * s.scale
	# a soft contact shadow under the feet
	var sh := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		pts.append(feet + Vector2(cos(a) * 95.0, sin(a) * 16.0))
	sh.polygon = pts
	sh.color = Color(0, 0, 0, 0.28)
	add_child(sh)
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
	_cap_t = _t
	_call.text = "$Camera2D/ScreenShake." + m[2]
	_place_call()
	# the event on screen that the shake answers
	var meet := Vector2(650, 500)
	match i:
		0, 1, 4:
			# a sword blow: the knight lunges, the sparks fly where the blade meets the golem,
			# and the golem gives a little (the shake follows on the same frame)
			_lunge_t = _t
			_lunge_power = 1.0 if i == 1 else 0.6
			_fx.add("sparks", Vector2(740, 470 + (-20 if i == 0 else 10)), 1.0 if i == 1 else 0.6)
		2:
			_fx.add("dust", Vector2(830, 700), 1.0)
			_fx.add("dust", Vector2(470, 700), 0.7)
		3, 6:
			_hop[golem] = [_t, 90.0 if i == 3 else 40.0, false]
		5:
			_fx.add("swirl", meet, 1.0)
		7:
			_fx.add("lines", meet, 1.0)
			_fx.add("sparks", meet, 1.2)
		8:
			_fx.add("pebbles", Vector2(640, 0), 1.0)
		9:
			_fx.add("haze", meet, 1.0)
		10:
			_fx.add("blast", Vector2(650, 640), 1.0)
		11:
			_hop[_knight] = [_t, 420.0, true]
	match i:
		0: shaker.shake(0.3)
		1: shaker.shake(0.7)
		2: shaker.shake_horizontal(0.6)
		4: shaker.shake_along(0.6, Vector2.RIGHT)
		5: shaker.shake_rotation(0.7)
		7: shaker.zoom_punch(0.6)
		8: shaker.rumble(0.45, 1.5)
		9: shaker.sway(0.8, 2.5)
		10: shaker.preset("explosion")


func _unhandled_input(event: InputEvent) -> void:
	# a click is a blow where the pointer is: sparks there, and the shake goes the way the
	# blow travels, from the knight towards the point
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_idle = 0.0
		_auto = false
		var at := get_global_mouse_position()
		_fx.add("sparks", at, 0.8)
		var dir := at - (_knight.position + Vector2(0, -120))
		shaker.shake_along(0.5, dir.normalized() if dir.length() > 1.0 else Vector2.RIGHT)
		_caption.text = "CLICK HIT"
		_cap_t = _t
		_call.text = "$Camera2D/ScreenShake.shake_along(0.5, direction)"
		_place_call()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_idle = 0.0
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
	# both characters breathe, out of step, from their feet
	_t += delta
	for e in [[_knight, 0.0], [golem, 1.7]]:
		var s: Sprite2D = e[0]
		var b := sin(_t * 2.0 + e[1]) * 0.012
		var base := s.get_meta("base", s.position) as Vector2
		s.set_meta("base", base)
		s.scale = Vector2(0.7 - b * 0.5, 0.7 + b)
		s.position = base + Vector2(s.texture.get_width() * b * 0.25, -(s.texture.get_height() - 56.0) * b)
		s.position.y -= _hop_height(s)
	# the blow: the knight steps in and back over 0.35 s, the golem is pushed back a little
	var lk := clampf((_t - _lunge_t) / 0.35, 0.0, 1.0)
	var push := sin(lk * PI) * _lunge_power
	_knight.position.x += 120.0 * push
	_knight.rotation = 0.12 * push
	golem.position.x += 18.0 * sin(clampf((_t - _lunge_t) / 0.3, 0.0, 1.0) * PI) * _lunge_power
	# the caption stays 2.5 s, then fades
	_caption.modulate.a = clampf(1.0 - (_t - _cap_t - 2.5) / 0.5, 0.0, 1.0)
	# the tour comes back after 8 s without a key
	_idle += delta
	if not _auto and _idle > 8.0:
		_auto = true
		_auto_t = 0.0
	if not _auto:
		return
	_auto_t -= delta
	if _auto_t <= 0.0 and not shaker.is_shaking():
		play(_auto_i)
		_auto_i = (_auto_i + 1) % MOVES.size()
		_auto_t = 1.4


# a jump (up and down, recoil) or a fall from above (landing); the shake starts when the
# feet touch the ground, with a ring of dust
func _hop_height(s: Sprite2D) -> float:
	if not _hop.has(s):
		return 0.0
	var h: Array = _hop[s]
	var k: float = (_t - h[0]) / 0.42
	var feet := Vector2(470.0 if s == _knight else 830.0, 700.0)
	if k >= 1.0:
		_hop.erase(s)
		_fx.add("dust", feet, 1.2 if h[2] else 0.9)
		if s == _knight:
			shaker.preset("landing")
		elif h[1] > 60.0:
			shaker.shake_vertical(0.6)
		else:
			shaker.kick(Vector2.DOWN, 0.7)
		return 0.0
	if h[2]:
		return h[1] * (1.0 - k * k)
	return h[1] * sin(k * PI)


class _Fx extends Node2D:
	# short procedural events, each [kind, position, strength, age]
	var _list: Array = []
	var _rng := RandomNumberGenerator.new()
	var _soft: Texture2D
	func _init() -> void:
		# a round puff with a soft edge, for fire, smoke and dust
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
				var a := clampf(1.0 - d, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a * a * (3.0 - 2.0 * a)))
		_soft = ImageTexture.create_from_image(img)
		# the light of a blast, added on top of the scene so the knight, the golem and the grass
		# near it light up warm, fading smoothly with distance
		_glow = Node2D.new()
		var add_mat := CanvasItemMaterial.new()
		add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_glow.material = add_mat
		_glow.draw.connect(_draw_glow)
		add_child(_glow)
	var _glow: Node2D
	func _draw_glow() -> void:
		for e in _list:
			if e[0] != "blast":
				continue
			var t: float = e[3]
			var a := clampf(1.0 - t / 0.5, 0.0, 1.0)
			a = a * a
			if a <= 0.0:
				continue
			var at: Vector2 = e[1]
			_glow.draw_texture_rect(_soft, Rect2(at - Vector2(700, 520), Vector2(1400, 1040)), false, Color(0.36, 0.21, 0.08, a))
			_glow.draw_texture_rect(_soft, Rect2(at - Vector2(300, 260), Vector2(600, 520)), false, Color(0.4, 0.3, 0.16, a))
	func _puff(c: Vector2, r: float, col: Color) -> void:
		draw_texture_rect(_soft, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, col)
	func add(kind: String, at: Vector2, strength: float) -> void:
		_list.append([kind, at, strength, 0.0, randi()])
	func _process(d: float) -> void:
		for e in _list:
			e[3] += d
		_list = _list.filter(func(e): return e[3] < 1.6)
		queue_redraw()
		_glow.queue_redraw()
	func _draw() -> void:
		for e in _list:
			var at: Vector2 = e[1]
			var k: float = e[2]
			var t: float = e[3]
			_rng.seed = e[4]   # the same random layout every frame of one event
			match e[0]:
				"sparks":
					# white-hot streaks flying out from the blow, cooling to orange
					if t < 0.35:
						var a := 1.0 - t / 0.35
						_puff(at, 90.0 * k * a, Color(1, 0.95, 0.8, 0.9 * a))
						for i in int(20 * k):
							var dir := Vector2.RIGHT.rotated(_rng.randf() * TAU)
							var r0 := 14.0 + t * 700.0 * _rng.randf_range(0.6, 1.0) * k
							draw_line(at + dir * r0, at + dir * (r0 + 34.0 * a), Color(1, 0.85 - t, 0.45 - t, a), 4.0)
				"dust":
					# a low ring of dust that spreads along the ground and thins out
					var a := clampf(1.0 - t / 1.1, 0.0, 1.0)
					for i in 14:
						var side := -1.0 if i % 2 == 0 else 1.0
						var x := side * (30.0 + t * 260.0 * _rng.randf_range(0.5, 1.0)) * k
						var y := -t * 60.0 * _rng.randf_range(0.2, 1.0)
						_puff(at + Vector2(x, y), (28.0 + t * 70.0) * _rng.randf_range(0.6, 1.0) * k, Color(0.62, 0.56, 0.46, 0.8 * a))
				"swirl":
					var a := clampf(1.0 - t / 0.9, 0.0, 1.0)
					for i in 3:
						draw_arc(at, 60.0 + i * 40.0 + t * 80.0, t * 9.0 + i, t * 9.0 + i + 2.2, 24, Color(0.8, 0.9, 1.0, 0.5 * a), 3.0, true)
				"lines":
					# speed lines around the blow, like a manga impact frame
					# each one a thin wedge: wide at the screen edge, pointed and faded towards the
					# middle, stopping well before the characters
					var a := clampf(1.0 - t / 0.7, 0.0, 1.0)
					for i in 28:
						var ang := i * TAU / 28.0 + _rng.randf() * 0.1
						var dir := Vector2.RIGHT.rotated(ang)
						var side := dir.orthogonal()
						var inner := _rng.randf_range(300.0, 400.0) + 60.0 * (1.0 - a)
						var mid := inner + 140.0
						var w := _rng.randf_range(4.0, 9.0)
						var col := Color(1, 1, 1, 0.6 * a)
						var pts := PackedVector2Array([at + dir * inner, at + dir * mid + side * w * 0.45,
								at + dir * 1100.0 + side * w, at + dir * 1100.0 - side * w, at + dir * mid - side * w * 0.45])
						var cols := PackedColorArray([Color(1, 1, 1, 0.0), col, col, col, col])
						draw_polygon(pts, cols)
				"pebbles":
					# the ground trembles: dust rises along it and small stones hop and fall back
					var ground := 700.0
					for i in 12:
						var x := _rng.randf_range(60.0, 1220.0)
						var t0 := _rng.randf() * 0.9
						var q := clampf((t - t0) / 0.7, 0.0, 1.0)
						if q > 0.0 and q < 1.0:
							_puff(Vector2(x, ground - 10.0 - 30.0 * q), 22.0 + 40.0 * q,
								Color(0.66, 0.58, 0.46, 0.38 * sin(q * PI)))
					for i in 26:
						var x := _rng.randf_range(80.0, 1200.0)
						var t0 := _rng.randf() * 1.1
						var v := _rng.randf_range(260.0, 420.0)
						var r := _rng.randf_range(3.5, 7.0)
						var drift := _rng.randf() - 0.5
						var tt := t - t0
						var y := ground - (v * tt - 700.0 * tt * tt)
						if tt > 0.0 and y < ground:
							var c := Vector2(x + 40.0 * tt * drift, y)
							draw_circle(c + Vector2(0.0, 1.0), r + 1.0, Color(0.24, 0.2, 0.17))
							draw_circle(c, r, Color(0.48, 0.42, 0.36))
							draw_circle(c - Vector2(r, r) * 0.3, r * 0.45, Color(0.66, 0.6, 0.52))
				"haze":
					# a green sickly haze drifting over the scene
					var a := sin(clampf(t / 1.6, 0.0, 1.0) * PI)
					for i in 10:
						var p := Vector2(_rng.randf_range(150, 1130), _rng.randf_range(250, 650))
						p.x += sin(t * 2.0 + i) * 40.0
						_puff(p, _rng.randf_range(90, 170), Color(0.45, 0.75, 0.3, 0.2 * a))
				"blast":
					# a flash, a fireball that rises into smoke, and flying debris
					var flash := clampf(1.0 - t / 0.15, 0.0, 1.0)
					_puff(at, 420.0, Color(1, 0.95, 0.8, 0.8 * flash))
					var fire := clampf(1.0 - t / 0.6, 0.0, 1.0)
					var smoke := clampf(1.0 - absf(t - 0.7) / 0.9, 0.0, 1.0)
					# smoke: soft puffs, darker below, lit on top, rising and growing
					for i in 16:
						var o := Vector2(_rng.randf_range(-130, 130), _rng.randf_range(-150, -10) - t * 130.0)
						var r := (60.0 + t * 90.0) * _rng.randf_range(0.7, 1.2)
						var g := _rng.randf_range(0.3, 0.42)
						_puff(at + o, r, Color(g * 0.8, g * 0.78, g * 0.76, 0.55 * smoke))
						_puff(at + o + Vector2(-r * 0.15, -r * 0.25), r * 0.6, Color(g * 1.6, g * 1.55, g * 1.5, 0.3 * smoke))
					# the fireball: red outside, orange, a yellow-white core, shrinking as it rises
					for i in 9:
						var o := Vector2(_rng.randf_range(-70, 70), _rng.randf_range(-60, 10) - t * 90.0)
						var r := (100.0 + t * 90.0) * _rng.randf_range(0.7, 1.1) * (0.4 + 0.6 * fire)
						_puff(at + o, r, Color(0.9, 0.3, 0.08, 0.7 * fire))
						_puff(at + o, r * 0.65, Color(1.0, 0.6, 0.18, 0.85 * fire))
						_puff(at + o + Vector2(0, r * 0.1), r * 0.35, Color(1.0, 0.95, 0.7, fire))
					# small flame tongues licking out of the fireball break its round edge
					for i in 14:
						var dir := Vector2.UP.rotated(_rng.randf_range(-1.9, 1.9))
						var reach := (120.0 + 160.0 * t) * _rng.randf_range(0.6, 1.1)
						var c := at + Vector2(0, -40.0 - t * 90.0) + dir * reach * (0.5 + 0.5 * fire)
						_puff(c, 46.0 * fire * _rng.randf_range(0.5, 1.0), Color(1.0, 0.5, 0.12, 0.6 * fire))
					# debris: chips of rock that tumble, with a short dusty streak behind them
					for i in 12:
						var v := Vector2(_rng.randf_range(-520, 520), _rng.randf_range(-700, -300))
						var p := at + v * t + Vector2(0, 900.0 * t * t)
						if p.y >= 720.0:
							continue
						var vel := v + Vector2(0, 1800.0 * t)
						var trail := p - vel.normalized() * minf(vel.length() * 0.05, 40.0)
						draw_line(trail, p, Color(0.45, 0.4, 0.34, 0.45), 3.0, true)
						var spin := t * _rng.randf_range(8.0, 16.0) * (1.0 if i % 2 == 0 else -1.0)
						var size := _rng.randf_range(5.0, 10.0)
						var pts := PackedVector2Array()
						for j in 4:
							var ang := spin + j * TAU / 4.0 + _rng.randf_range(-0.4, 0.4)
							pts.append(p + Vector2.RIGHT.rotated(ang) * size * _rng.randf_range(0.6, 1.0))
						draw_colored_polygon(pts, Color(0.3, 0.25, 0.2))
						draw_line(pts[0], pts[1], Color(0.62, 0.55, 0.46), 1.5, true)
