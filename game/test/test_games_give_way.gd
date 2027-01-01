extends GutTest
## WHAT A GAME SETS DOWN NEVER PUSHES YOU THROUGH THE GROUND (Rainbow Dash's tent did, 2026-12-31: the engine takes the
## shortest way out, the ground only holds from above, and you fell for good). Every solid thing a game makes goes through
## solid() or gives_way(): it is solid once you are out of it.

## These can not push you down, or see to it themselves: what each is, and how many.
const FINE := {
	"applejack.gd": 0, "braeburn.gd": 0, "limestonepie.gd": 0, "minuette.gd": 0, "pinkamena.gd": 0,
	"lotusblossom.gd": 1, # her pipes: 0.35 high, you are set on top
	"scootaloo.gd": 1, # her ramp: a plank to gallop up
	"vinylscratch.gd": 1, # the record you stand on
	"char_game.gd": 1, # the seat under a test's stand-in (solid()'s own body asks look_here itself)
}

const LookHere := preload("res://world/look_here.gd")


class You extends CharacterBody3D:
	pass


class Game extends Node3D:
	var player: Node3D


func test_every_solid_thing_a_game_makes_gives_way() -> void:
	for f in DirAccess.get_files_at("res://char_games"):
		if not f.ends_with(".gd"):
			continue
		var code := FileAccess.get_file_as_string("res://char_games/" + f)
		var made := code.count("StaticBody3D.new()") + code.count("AnimatableBody3D.new()")
		var asks := code.count("gives_way(body)") + code.count("give_way(self, body)")
		assert_eq(made - asks, int(FINE.get(f, 0)), "%s sets something solid down without gives_way()" % f)


func test_each_shape_set_down_over_you_waits_till_you_are_out() -> void:
	var floor_body := StaticBody3D.new()
	var fs := CollisionShape3D.new()
	var tri := ConcavePolygonShape3D.new()
	tri.set_faces(PackedVector3Array([Vector3(-40, 0, -40), Vector3(40, 0, -40), Vector3(40, 0, 40), Vector3(-40, 0, -40), Vector3(40, 0, 40), Vector3(-40, 0, 40)]))
	fs.shape = tri
	floor_body.add_child(fs)
	add_child_autofree(floor_body)
	var tub := CylinderShape3D.new()
	tub.radius = 0.95
	tub.height = 3.0
	var ball := SphereShape3D.new()
	ball.radius = 1.0
	var box := BoxShape3D.new()
	box.size = Vector3(3.6, 1.4, 3.4)
	for shape: Shape3D in [tub, ball, box]:
		for off: float in [0.0, 0.5, 1.1]:
			var you := You.new()
			var cs := CollisionShape3D.new()
			var cap := CapsuleShape3D.new()
			cap.radius = 0.42
			cap.height = 1.3
			cs.shape = cap
			cs.position.y = 0.65
			you.add_child(cs)
			you.collision_mask = 15
			add_child(you)
			you.global_position = Vector3(0, 0.02, 0)
			var g := Game.new()
			g.player = you
			add_child(g)
			var body := StaticBody3D.new()
			body.collision_layer = 1
			var bs := CollisionShape3D.new()
			bs.shape = shape
			body.add_child(bs)
			for i in 90:
				if i == 6:
					g.add_child(body)
					body.global_position = Vector3(off, 0.7, 0)
					LookHere.give_way(g, body)
				await get_tree().physics_frame
				you.velocity = Vector3(-5.0 if i > 20 else 0.0, you.velocity.y - 0.16, 0)
				you.move_and_slide()
			assert_gt(you.global_position.y, -0.2, "%s set down %.1f m from you: under the ground" % [shape.get_class(), off])
			assert_eq(body.collision_layer, 1, "%s is solid again once you are out" % shape.get_class())
			g.free()
			you.free()
