class_name BootClock
extends RefCounted
## WHERE A START'S SECONDS GO (lag 1A), with -- --boot-times: lap() adds up what each named part
## of the boot has cost, and report() prints them, dearest first. Without the flag it does nothing.
static var on := OS.get_cmdline_user_args().has("--boot-times")
static var _parts := {}


static func now() -> int:
	return Time.get_ticks_usec() if on else 0


## `since` (from now()) to here belongs to `part`. Returns the time, for the next lap.
static func lap(part: String, since: int) -> int:
	# The main thread's seconds only: bodies are also put together on workers (PonyVisuals.order).
	if not on or OS.get_thread_caller_id() != OS.get_main_thread_id():
		return 0
	var t := Time.get_ticks_usec()
	var had: Array = _parts.get(part, [0, 0])
	_parts[part] = [had[0] + t - since, had[1] + 1]
	return Time.get_ticks_usec()


static func report() -> void:
	if not on:
		return
	var names := _parts.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return _parts[a][0] > _parts[b][0])
	for n: String in names:
		print("BOOT_PART %-28s %6.0f ms  x%d" % [n, _parts[n][0] / 1000.0, _parts[n][1]])
	_parts.clear()


## The parts over 1 ms since the last take(), on one line (a probe asks once a frame).
static func take() -> String:
	var out: Array[String] = []
	for n: String in _parts:
		if _parts[n][0] > 1000:
			out.append("%s %.0f" % [n, _parts[n][0] / 1000.0])
	_parts.clear()
	return ", ".join(out)


## One line at once for a single thing that took over 30 ms.
static func big(what: String, since: int) -> void:
	if on and Time.get_ticks_usec() - since > 30000:
		# (Off the main thread nopony sees it.)
		print("BOOT_BIG %5.0f ms  %s%s" % [(Time.get_ticks_usec() - since) / 1000.0, what, "" if OS.get_thread_caller_id() == OS.get_main_thread_id() else "  (beside)"])
