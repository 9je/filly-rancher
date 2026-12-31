extends "res://scenes/test/home_film.gd"
## THE SLUMBER PARTY, to be measured and not looked at: home_film.gd's own, without the pictures (each one stops a frame).
##   tools/hitch_run.sh cold slumber slumber_lag --people --part=slumber0     HOMEFILM_DONE


func _snap(_id: String) -> void:
	await process_frame
	n += 1
