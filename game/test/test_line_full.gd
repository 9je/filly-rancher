extends GutTest
## "Your line is full" (actors/player/hunt.gd): once for each pony you walk up to, and never two close together.
const HuntScript := preload("res://actors/player/hunt.gd")


func test_said_once_for_each_and_not_in_a_row() -> void:
	var h: Node = autofree(HuntScript.new())
	var said: Array[String] = []
	h.set("say", func(t: String) -> void: said.append(t))
	var a: Node3D = autofree(Node3D.new())
	var b: Node3D = autofree(Node3D.new())
	for i in 50:
		h.call("_say_full", a)
	assert_eq(said.size(), 1, "she is told once, not every tick")
	h.call("_say_full", b)
	assert_eq(said.size(), 1, "and the next pony along says nothing for half a minute")
	h.set("_full_at", Time.get_ticks_msec() - HuntScript.FULL_REST_MS - 1)
	h.call("_say_full", a)
	assert_eq(said.size(), 1, "never twice for the same one")
	h.call("_say_full", b)
	assert_eq(said.size(), 2)
