extends SceneTree
## What one pony is made of: her descendants by class, and which process.
const Boot := preload("res://scenes/test/ps_boot.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var ranch: Node = await Boot.boot(self)
	await Boot.frames(self, 120)
	var p: Node = null
	for n in ranch.find_children("*", "CharacterBody3D", true, false):
		if n.has_method("set_stock"):
			p = n
			break
	var by := {}
	var procs := []
	for c in p.find_children("*", "", true, false):
		var k := c.get_class() + ("(" + (c.get_script() as Script).resource_path.get_file() + ")" if c.get_script() != null else "")
		by[k] = int(by.get(k, 0)) + 1
		if c.is_processing() or c.is_physics_processing() or c.is_processing_internal() or c.is_physics_processing_internal():
			procs.append("%s p=%s pp=%s ip=%s ipp=%s" % [k, c.is_processing(), c.is_physics_processing(), c.is_processing_internal(), c.is_physics_processing_internal()])
	for k in by:
		print("CENSUS ", k, " ", by[k])
	for s in procs:
		print("CENSUS_PROC ", s)
	print("CENSUS_DONE")
	quit(0)
