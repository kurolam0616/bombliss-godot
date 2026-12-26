class_name DetRng
extends RefCounted
## Deterministic mulberry32 PRNG — bit-identical to pack/core/rng.ts.

var s: int = 0


func _init(seed_val: int = 1) -> void:
	s = seed_val & 0xFFFFFFFF


static func _imul32(a: int, b: int) -> int:
	var a32: int = a & 0xFFFFFFFF
	var b32: int = b & 0xFFFFFFFF
	var ah: int = (a32 >> 16) & 0xFFFF
	var al: int = a32 & 0xFFFF
	var bh: int = (b32 >> 16) & 0xFFFF
	var bl: int = b32 & 0xFFFF
	return (al * bl + (((ah * bl + al * bh) & 0xFFFF) << 16)) & 0xFFFFFFFF


func next() -> float:
	s = (s + 0x6D2B79F5) & 0xFFFFFFFF
	var t: int = s
	t = _imul32(t ^ (t >> 15), 1 | t)
	var u: int = (t + _imul32(t ^ (t >> 7), 61 | t)) & 0xFFFFFFFF
	t = (u ^ t) & 0xFFFFFFFF
	var out32: int = (t ^ (t >> 14)) & 0xFFFFFFFF
	return float(out32) / 4294967296.0


func random() -> float:
	return next()


func randrange(n: int) -> int:
	return int(floor(next() * float(n)))


func randint(a: int, b: int) -> int:
	return int(floor(next() * float(b - a + 1))) + a


func shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j: int = randrange(i + 1)
		var tmp = list[i]
		list[i] = list[j]
		list[j] = tmp


func choice(list: Array):
	return list[randrange(list.size())]
