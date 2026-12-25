extends RefCounted
## HOW FAST A PLACE GOES UP (lag 1A, 2026-12-23). The beach, the wood, the caves, Cloudsdale and Appleloosa
## put up a piece a physics tick while you come to them. After one long frame the engine runs up to eight
## ticks in the next, so eight pieces went up in it and made it long as well, and so on: a slow PC never got
## out of it. Now all of them together get this much of a drawn frame; one piece always goes.
static var ms := 6.0
static var _frame := -1
static var _spent := 0.0


static func may() -> bool:
	return _frame != Engine.get_process_frames() or _spent < ms


## A piece begun at `t0` (Time.get_ticks_usec()) is up.
static func took(t0: int, what := Callable()) -> void:
	if BootClock.on and what.is_valid():
		BootClock.lap("piece %s%s" % [what.get_method(), str(what.get_bound_arguments()).left(30)], t0)
	if _frame != Engine.get_process_frames():
		_frame = Engine.get_process_frames()
		_spent = 0.0
	_spent += (Time.get_ticks_usec() - t0) / 1000.0
