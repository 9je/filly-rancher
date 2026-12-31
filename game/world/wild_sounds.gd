extends RefCounted
## The sounds of the pieces of 12-30 (hydra, organ, boulder, turtles), read on a worker before they are wanted and kept: the first roar
## came off the disk in the frame it was heard in.

const ReaderScript := preload("res://systems/reader.gd")
const PATH := "res://assets/audio/scenes/%s.wav"

var _want: PackedStringArray = []
var _held: Array[Resource] = []


## `who`: whoever will stand there, too (a pony's own page off the disk was 10 ms in the frame she was first thought of).
func ask(ids: String, who: Array[StringName] = []) -> void:
	for id in ids.split(" "):
		_want.append(PATH % id)
	for id in who:
		_want.append("res://data/ponies/%s.tres" % id)
	for path in _want:
		ReaderScript.ask(path)


## Whatever has come in since; call it now and then.
func hold() -> void:
	if _want.is_empty() or ReaderScript.status(_want[-1]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	_held.append(ReaderScript.take(_want[-1]))
	_want.remove_at(_want.size() - 1)
