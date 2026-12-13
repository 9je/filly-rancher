extends SceneTree
## Measures how often two different seeds give the same-looking Drifter (OVERHAUL M1 audit).
## Same look = same race, donor body, foal, coat, mane, mane2, tail and eyes.
## godot --headless --path game -s res://scenes/test/dup_probe.gd

const Gen := preload("res://systems/pony_generator.gd")

func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	for n in [50, 100, 200, 400]:
		var seen := {}
		var dups := 0
		var name_dups := 0
		var names := {}
		for i in range(n):
			var s := rng.randi()
			var l: PonyLook = Gen.generate(s, {"foal": rng.randf() < 0.12})
			var key := "%s|%s|%s|%s|%s|%s|%s|%s" % [l.race, l.donor, l.foal, l.coat.to_html(), l.mane.to_html(), l.mane2.to_html(), l.tail.to_html(), l.eyes.to_html()]
			var coarse := "%s|%s|%s|%s" % [l.donor, l.coat.to_html(), l.mane.to_html(), l.foal]
			if seen.has(coarse):
				dups += 1
			seen[coarse] = true
			var nm := Gen.make_name(s)
			if names.has(nm):
				name_dups += 1
			names[nm] = true
		print("DUP_PROBE n=%d same body+coat+mane: %d   same name: %d   distinct looks: %d" % [n, dups, name_dups, seen.size()])
	quit()
