extends GutTest
## Owner, 2026-12-24: "places we can get into early before buying"; "having to do cmc games again when
## they hop the fence is annoying".
const FenceScript := preload("res://world/region_fence.gd")
const VeilScript := preload("res://world/region_veil.gd")
const RegionScript := preload("res://systems/region_data.gd")


func _veil() -> Array:
	var r: RegionData = RegionScript.new()
	r.id = &"orchard"
	r.centre = Vector2(-52, 44)
	r.radius = 22.0
	r.permit_cost = 175
	var flat := func(_x: float, _z: float) -> float: return 0.0
	var f: RegionFence = FenceScript.new()
	add_child_autofree(f)
	f.configure(r, flat)
	f.build()
	var v := VeilScript.new()
	add_child_autofree(v)
	v.setup(f, flat)
	var her := CharacterBody3D.new()
	add_child_autofree(her)
	return [f, v, her]


func _d(her: Node3D) -> float:
	return Vector2(her.global_position.x + 52, her.global_position.z - 44).length()


func test_a_gallop_from_any_side_never_gets_in() -> void:
	var a := _veil()
	var v: Node = a[1]
	var her: CharacterBody3D = a[2]
	for k in 36:
		var way := Vector3(cos(TAU * k / 36.0), 0, sin(TAU * k / 36.0))
		her.global_position = Vector3(-52, 0, 44) + way * 26.0
		for i in 240:
			her.global_position -= way * 14.0 / 60.0
			v.hold(her, false)
		assert_gt(_d(her), 20.9, "from side %d" % k)


func test_bought_it_lets_her_in_and_unbought_puts_her_out() -> void:
	var a := _veil()
	var her: CharacterBody3D = a[2]
	her.global_position = Vector3(-52, 0, 44)
	a[1].hold(her, true)
	assert_lt(_d(her), 1.0, "a scene is not interrupted")
	a[1].hold(her, false)
	assert_gt(_d(her), 22.0, "found in the middle: out by the arch")
	a[0].set_open(true)
	her.global_position = Vector3(-52, 0, 44)
	assert_false(a[1].hold(her, false))
	assert_lt(_d(her), 1.0)


func test_derpys_sign_and_the_market_lawn_stay_open() -> void:
	assert_gt(Vector2(-59.0 + 52, 23.6 - 44).length(), 22.0 - VeilScript.INSET)
