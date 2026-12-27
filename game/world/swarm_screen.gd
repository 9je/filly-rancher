extends Control
## What is on the glass of SWARM (world/vegas_machine.gd, swarm_game.gd): 160 by 128 dots, four to each, all of it drawn
## here out of rows of letters.
const Game := preload("res://world/swarm_game.gd")
const DOT := 4.0
const INK := {"k": Color("1a1430"), "w": Color("fff8ee"), "p": Color("ff9fd2"), "P": Color("ee4a9c"), "y": Color("ffd84a"), "Y": Color("d8942a"), "r": Color("f0424a"), "g": Color("5cd05a"),
	"b": Color("58b8ff"), "s": Color("d8d2f0"), "o": Color("ff9238"), "v": Color("a878f0")}
const BUG := [".www...www.", "wwwwwAwwwww", ".wwAAAAAww.", "...AwAwA...", "...AkAkA...", "...AAAAA...", "....AkA....", "...k...k..."]
const BUG_2 := [".....A.....", "...AAAAA...", ".wwAwAwAww.", "wwwAkAkAwww", "ww.AAAAA.ww", "....AkA....", "...k...k...", "..........."]
const COATS: Array[Color] = [Color("5fb8f0"), Color("f0a03c"), Color("8ed04a"), Color("e86a9c"), Color("a880e8")]
const PINKIE := ["....PPP.........", "...PPPPP...yyyy.", "..PPpppP..yYYYYy", "..PpppkpP.yYkkYy", "..Pppppp...yYYy.", "...ppppk....yy..", "PP..ppppppyyyy..", "PPPppppppy..y...", ".PPpppbbpyyyy...", "...ppppppp......", "...p.p.p.p......", "...p.p.p.p......"]
const APPLE := ["...g...", ".rrgrr.", "rrwrrrr", "rwrrrrr", "rrrrrrr", ".rrrrr.", "..r.r.."]
const NOTE := ["..yyy", "..y.y", "..y..", "yyy..", "yyy.."]
## Three across, five down.
const FONT := {"A": "010101111101101", "B": "110101110101110", "C": "011100100100011", "D": "110101101101110", "E": "111100110100111", "F": "111100110100100", "G": "011100101101011", "H": "101101111101101",
	"I": "111010010010111", "J": "001001001101010", "K": "101101110101101", "L": "100100100100111", "M": "101111111101101", "N": "111101101101101", "O": "010101101101010", "P": "110101110100100", "Q": "010101101111011",
	"R": "110101110101101", "S": "011100010001110", "T": "111010010010010", "U": "101101101101111", "V": "101101101101010", "W": "101101111111101", "X": "101101010101101", "Y": "101101010010010", "Z": "111001010100111",
	"0": "111101101101111", "1": "010110010010111", "2": "110001010100111", "3": "110001010001110", "4": "101101111001001", "5": "111100110001110", "6": "011100111101111", "7": "111001010010010", "8": "111101111101111",
	"9": "111101111001110", "'": "010010000000000", "!": "010010010000010", ".": "000000000000010", "-": "000000111000000", ":": "000010000010000", "+": "000010111010000", "_": "000000000000111", "?": "110001010000010"}

var game: Game
## "", "play" or "board".
var on_it := "ask"
var board: Array = []
var yours := -1
var _t := 0.0
var _bumps: Array[Dictionary] = []


func _init() -> void:
	size = Vector2(Game.W, Game.H) * DOT
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_t += delta
	for i in range(_bumps.size() - 1, -1, -1):
		_bumps[i].t += delta
		if _bumps[i].t > 0.5:
			_bumps.remove_at(i)
	queue_redraw()


func pop_at(x: float, y: float, words: String) -> void:
	_bumps.append({"x": x, "y": y, "w": words, "t": 0.0})


func _dot(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(floorf(x) * DOT, floorf(y) * DOT, w * DOT, h * DOT), c)


func _art(rows: Array, x: float, y: float, coat := Color.WHITE, flip := false) -> void:
	var wide := String(rows[0]).length()
	for r in rows.size():
		var line: String = rows[r]
		var c := 0
		while c < wide:
			var ch := line[c]
			var n := 1
			while c + n < wide and line[c + n] == ch:
				n += 1
			if ch != ".":
				_dot(x + (wide - c - n if flip else c), y + r, n, 1, coat if ch == "A" else INK[ch])
			c += n


func _write(text: String, x: float, y: float, c: Color, big := 1.0, middle := false) -> void:
	var at := x - (text.length() * 4.0 - 1.0) * big * 0.5 if middle else x
	for ch in text:
		var bits: String = FONT.get(ch, "")
		for i in bits.length():
			if bits[i] == "1":
				_dot(at + (i % 3) * big, y + (i / 3) * big, big, big, c)
		at += 4.0 * big


func _draw() -> void:
	_dot(0, 0, Game.W, Game.H, Color("191338"))
	_dot(0, 60, Game.W, 40, Color("221a4c"))
	for i in 26:
		var tw := 0.35 + 0.35 * sin(_t * 2.0 + i * 1.7)
		_dot(float((i * 61) % 160), float((i * 37) % 80) + 8.0, 1, 1, Color(1, 1, 0.9, tw))
	for i in 160 / 4:
		var h := 6.0 + 5.0 * sin(i * 0.31) + 3.0 * sin(i * 0.83)
		_dot(i * 4, 100.0 - h, 4, h + 2.0, Color("2c3f6a"))
	_dot(0, 101, Game.W, 27, Color("2f7a4a"))
	_dot(0, 101, Game.W, 1, Color("5cb860"))
	match on_it:
		"play":
			_play()
		"board":
			_board()
		_:
			_ask()
	# The glass has lines in it.
	for y in int(Game.H / 2):
		draw_rect(Rect2(0, y * 2 * DOT, size.x, DOT * 0.5), Color(0, 0, 0, 0.13))


func _ask() -> void:
	_write("SWARM", 80, 20, INK.k, 5.0, true)
	_write("SWARM", 80, 18, Color("ffd84a"), 5.0, true)
	for i in 5:
		_art(BUG if int(_t * 7.0 + i) % 2 else BUG_2, 20 + i * 27, 52 + 3.0 * sin(_t * 3.0 + i), COATS[i])
	_art(PINKIE, 72, 92)
	if fmod(_t, 1.0) < 0.65:
		_write("2 BITS", 80, 74, INK.w, 2.0, true)


func _play() -> void:
	var g := game
	for i in Game.LIVES:
		if g.food[i]:
			if g.words():
				_write(Game.WORD[i], Game.food_x(i) - 3.0, Game.FOOD_Y - 6.0, INK.w, 2.0)
			else:
				_art(APPLE, Game.food_x(i) - 3.0, Game.FOOD_Y - 3.0)
	var many := mini(g.parade.size(), 26)
	for i in range(many - 1, -1, -1):
		var hop := absf(sin(_t * 8.0 + i * 0.8)) * 2.0
		_art(BUG if int(_t * 8.0 + i) % 2 else BUG_2, g.follower(i + 1) - 5.0, Game.YOU_Y - 5.0 - hop, COATS[g.parade[g.parade.size() - 1 - i]].darkened(0.12))
	for n in g.notes:
		_art(NOTE, n.x - 2.0, n.y - 2.0)
	for b in g.bugs:
		_art(BUG if int(_t * 9.0 + b.n) % 2 else BUG_2, b.x - 5.0, b.y - 4.0, COATS[b.k])
		if b.dive:
			# Hungry: a mouth.
			_dot(b.x - 1.0, b.y + 1.0, 3, 2, INK.k)
	_art(PINKIE, g.x - 8.0, Game.YOU_Y - 8.0 - (1.0 if int(_t * 8.0) % 2 else 0.0))
	for b in _bumps:
		_write(b.w, b.x, b.y - 14.0 * b.t, Color(1, 0.9, 0.4, 1.0 - b.t * 1.6), 1.0, true)
	# (Once they eat words it is nothing but a number.)
	_write(("" if g.words() else "SCORE ") + str(g.points), 3, 3, INK.w)
	var said := "PARADE %d" % g.parade.size()
	_write(said, Game.W - 3 - said.length() * 4, 3, Color("ff9fd2"))
	if g.says_t > 0.0:
		var lines := g.says.split("/")
		for i in lines.size():
			var y := 50.0 + i * 13.0
			_dot(80 - lines[i].length() * 4 - 4, y - 2, lines[i].length() * 8 + 7, 14, Color(0.1, 0.08, 0.2, 0.8))
			_write(lines[i], 80, y, Color("ffd84a"), 2.0, true)


func _board() -> void:
	_write("BEST BANDS", 80, 8, Color("ffd84a"), 2.0, true)
	for i in board.size():
		var c: Color = INK.w
		if i == yours:
			c = Color("ffd84a") if fmod(_t, 0.5) < 0.3 else Color("ff9fd2")
		_write("%d" % (i + 1), 24, 28 + i * 12, c, 2.0)
		_write(String(board[i][0]), 42, 28 + i * 12, c, 2.0)
		var n := str(board[i][1])
		_write(n, 140 - n.length() * 8, 28 + i * 12, c, 2.0)
