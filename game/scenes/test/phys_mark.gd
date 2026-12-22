extends Node
## Probe helper: timestamps the start or end of the scripts in each physics tick.
var first := true
var stats: Dictionary
func _physics_process(_d: float) -> void:
	var now := Time.get_ticks_usec()
	if first:
		if stats.get("last_end", 0) > 0:
			stats.engine += now - stats.last_end
		stats.cur_start = now
		stats.ticks += 1
	else:
		stats.scripts += now - stats.cur_start
		stats.max_scripts = maxi(stats.max_scripts, now - stats.cur_start)
		stats.last_end = now
		_flushed.call_deferred()


func _flushed() -> void:
	stats.flush_at = Time.get_ticks_usec()
