extends GutTest
## THE KEY (world/job_key.gd): what the Mayor notices.

const Job := preload("res://world/job_key.gd")


class FakeCab:
	extends Node3D
	func _p(at: Vector2, up := 0.0) -> Vector3:
		return Vector3(at.x, up, at.y)


class FakePlayer:
	extends CharacterBody3D
	var soft := false
	func is_sneaking() -> bool:
		return soft


var job: Node3D
var her: FakePlayer


func before_each() -> void:
	var cab := FakeCab.new()
	add_child_autofree(cab)
	her = FakePlayer.new()
	add_child_autofree(her)
	job = Job.new()
	add_child_autofree(job)
	job.set("cab", cab)
	job.set("player", her)


func _at(p: Vector2, speed := 0.0) -> void:
	her.global_position = Vector3(p.x, 0, p.y)
	her.velocity = Vector3(0, 0, -speed)


func test_standing_still_is_only_a_pony_at_a_show() -> void:
	_at(Vector2(1.4, 10.0))
	assert_false(job.call("seen"))
	_at(Vector2(1.4, 10.0), 1.5)
	assert_true(job.call("seen"), "moving, even on tiptoe")
	_at(Job.KEYS + Vector2(0, 1.0))
	assert_true(job.call("seen"), "right behind her")


func test_the_hedge_hides_you_even_on_the_move() -> void:
	var behind: Vector2 = Job.HEDGE + (Job.HEDGE - Job.HERS).normalized() * 1.3
	_at(behind, 1.5)
	assert_true(job.call("hidden"))
	assert_false(job.call("seen"))


func test_only_running_is_loud() -> void:
	_at(Vector2(0.6, 9.0), 8.0)
	assert_true(job.call("_fast"))
	_at(Vector2(0.6, 9.0), 2.4)
	assert_false(job.call("_fast"), "letting go of tiptoe while you stop")
	her.soft = true
	_at(Vector2(0.6, 9.0), 8.0)
	assert_false(job.call("_fast"))
