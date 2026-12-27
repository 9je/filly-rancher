extends "res://scenes/test/cine_ingame.gd"
## The canon scenes of cine_ingame.gd with every voice written down (voice_watch.gd): is one line said over another?
##   real clock, headless is enough   -- --out=<abs> --voices [--only=mayor]


func _initialize() -> void:
	(load("res://scenes/test/voice_watch.gd") as Script).call("on", self)
	super()
