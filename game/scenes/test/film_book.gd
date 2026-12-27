extends SceneTree
## EVERY FILM AS IT IS WRITTEN (nothing is played): when it cuts, when each line with a take begins and ends, and the silence between.
##   FILM world/x.gd:120 _hello  cuts 0 2.4 5.4  end 8.8
##     1.50..3.20  gap 1.30  trixie/ta_da
## headless   -- [--gap=1.5: only films with a silence that long, or 3 cuts in 5 s]


func _initialize() -> void:
	var over := 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--gap="):
			over = a.substr(6).to_float()
	var t: Object = (load("res://test/test_voice_timing.gd") as GDScript).new()
	t.before_all()
	var gaps: Array = []
	for dir: String in t.DIRS:
		for f in DirAccess.get_files_at(dir):
			if f.get_extension() != "gd":
				continue
			var src := FileAccess.get_file_as_string(dir + "/" + f)
			for film: Dictionary in t.films(src):
				var rows: Array = []
				var worst := 0.0
				var last := -1.0
				for l: Array in film.lines:
					var gap := float(l[0]) - last if last >= 0.0 else 0.0
					rows.append("    %6.2f..%5.2f  gap %5.2f  %s" % [l[0], float(l[0]) + t._seconds(l[1]), gap, l[1]])
					if last >= 0.0 and gap > -0.5:
						worst = maxf(worst, gap)
						gaps.append(gap)
					last = float(l[0]) + t._seconds(l[1])
				var tail := float(film.end) - last if last >= 0.0 else 0.0
				if worst >= over or film.busy >= 3:
					print("FILM %s/%s:%d %s  cuts %s  end %.1f  tail %.2f%s" % [dir.trim_prefix("res://"), f, film.row, film.of, " ".join(film.cuts.map(func(c: float) -> String: return "%.1f" % c)), film.end, tail, "  BUSY %d" % film.busy if film.busy >= 3 else ""])
					for r: String in rows:
						print(r)
	gaps.sort()
	print("FILM_BOOK %d silences, median %.2f, 90%% %.2f, over 1.5 s %d, over 2.6 s %d" % [gaps.size(), gaps[gaps.size() / 2], gaps[int(gaps.size() * 0.9)], gaps.filter(func(g: float) -> bool: return g > 1.5).size(), gaps.filter(func(g: float) -> bool: return g > 2.6).size()])
	t.free()
	quit()
