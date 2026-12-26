extends GutTest
## Small updates (ui/small_update.gd): the new patch from the old one and the difference, and nothing from a damaged one.
## With real patches, server and all: tools/test_small_update.sh <from> <to>.

const Small := preload("res://ui/small_update.gd")
const OLD := "user://su_old.bin"
const DIFF := "user://su_diff.bin"
const OUT := "user://su_out.bin"


func _put(path: String, b: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(b)


## ops: [from (or -1: new bytes), length]
func _diff(total: int, ops: Array, fresh: PackedByteArray) -> PackedByteArray:
	var o := PackedByteArray()
	for op: Array in ops:
		var at := o.size()
		o.resize(at + 16)
		o.encode_s64(at, Small.NEW if op[0] < 0 else op[0])
		o.encode_s64(at + 8, op[1])
	var z := o.compress(FileAccess.COMPRESSION_ZSTD)
	var b := "FRD1".to_ascii_buffer()
	b.resize(20)
	b.encode_u64(4, total)
	b.encode_u32(12, ops.size())
	b.encode_u32(16, z.size())
	b.append_array(z)
	var c := fresh.compress(FileAccess.COMPRESSION_ZSTD)
	var head := PackedByteArray()
	head.resize(8)
	head.encode_u32(0, fresh.size())
	head.encode_u32(4, c.size())
	b.append_array(head)
	b.append_array(c)
	return b


func after_each() -> void:
	for p: String in [OLD, DIFF, OUT]:
		Small._drop(p)


func test_old_and_difference_make_the_new_one() -> void:
	_put(OLD, "Applejack bucks apples".to_ascii_buffer())
	_put(DIFF, _diff(24, [[0, 10], [-1, 4], [15, 7], [-1, 3]], "eats!!!".to_ascii_buffer()))
	assert_eq(Small.build(OLD, DIFF, OUT), "")
	assert_eq(FileAccess.get_file_as_string(OUT), "Applejack eats apples!!!")


func test_a_damaged_one_says_so() -> void:
	_put(OLD, "Applejack bucks apples".to_ascii_buffer())
	_put(DIFF, _diff(24, [[0, 10], [900, 14]], "x".to_ascii_buffer()))
	assert_ne(Small.build(OLD, DIFF, OUT), "", "past the end of the old one")
	_put(DIFF, _diff(24, [[-1, 24]], "short".to_ascii_buffer()))
	assert_ne(Small.build(OLD, DIFF, OUT), "", "not enough new bytes")
	_put(DIFF, _diff(30, [[0, 10]], "x".to_ascii_buffer()))
	assert_ne(Small.build(OLD, DIFF, OUT), "", "it stops too soon")
	_put(DIFF, "nonsense, and quite a lot of it".to_ascii_buffer())
	assert_ne(Small.build(OLD, DIFF, OUT), "")


func test_the_offer_is_for_the_version_that_runs() -> void:
	var info := {"small_" + OS.get_name().to_lower(): {"0.1.13": {"url": "u", "sha256": "s", "size": 5}, "0.1.12": {"url": ""}}}
	assert_eq(int(Small.offer(info, "0.1.13").get("size", 0)), 5)
	assert_true(Small.offer(info, "0.1.12").is_empty())
	assert_true(Small.offer(info, "0.1.3").is_empty())
	assert_true(Small.offer({}, "0.1.13").is_empty())
	assert_true(Small.offer({"small_" + OS.get_name().to_lower(): "?"}, "0.1.13").is_empty())
