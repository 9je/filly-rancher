class_name Alive
## THE ONE SAFE WAY TO CAST SOMETHING THAT MAY HAVE BEEN FREED (playtest 2026-12-07, the release
## crashes). `value as Node3D` on a freed object is caught by a debug build ("Trying to cast a
## freed object") but a release build has that check compiled out: it reads the freed object's
## class and crashes, silently, on Windows and Linux alike. A freed object can be passed around
## as a plain Variant safely; this hands it back only while it is alive, so the cast that
## follows sees null instead:  `Alive.or_null(dict.get("node")) as Node3D`.


static func or_null(value: Variant) -> Variant:
	return value if is_instance_valid(value) else null
