extends SceneTree
## HOW MUCH OF A FIELD IS GROUND FOR A PONY'S GAME: share of points in a spot with 3 m of room.  -- x,z,r x,z,r ...
const Ground := preload("res://world/open_ground.gd")
func _initialize() -> void:
	RnlLayout.active = true
	for a in OS.get_cmdline_user_args():
		var q := a.split_floats(",")
		var n := 0
		var three := 0
		var six := 0
		for i in range(-12, 13):
			for j in range(-12, 13):
				var d := Vector2(i, j) * (q[2] / 12.0)
				if d.length() > q[2]:
					continue
				n += 1
				var r := Ground.room(q[0] + d.x, q[1] + d.y)
				three += int(r >= 3.0)
				six += int(r >= 6.0)
		print("FIELD %s: 3 m %d%%, 6 m %d%%" % [a, 100 * three / n, 100 * six / n])
	quit()
