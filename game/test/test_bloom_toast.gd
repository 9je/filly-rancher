extends GutTest
## Playtest 2026-12-07 item 16: "4 mares got marks and only got 1 notification". Blooms in one
## frame (a night's sleep ticks every pen at once) share one toast that names them all.
const RanchScript := preload("res://world/ranch.gd")


func test_one_bloom_reads_as_before() -> void:
	assert_eq(RanchScript.bloom_toast_text([["Daisy Drop", "Baking"]]), "Daisy Drop found her mark: Baking!")


func test_four_blooms_are_one_line_naming_all_four() -> void:
	var line := RanchScript.bloom_toast_text([["A", "x"], ["B", "x"], ["C", "x"], ["D", "x"]])
	assert_eq(line, "4 ponies found their marks: A, B, C and D!")
