class_name Rng
extends RefCounted
## The game's own random generator and seed hash, bit for bit the same as the prototype's
## (mulberry32 and an FNV-1a hash with a murmur finish), so a seed gives the same run everywhere.

const M := 0xFFFFFFFF

var a: int


func _init(seed_value: int = 1) -> void:
	a = seed_value & M


## 32-bit multiply, as JavaScript's Math.imul, on unsigned 32-bit patterns.
static func imul(x: int, y: int) -> int:
	x &= M
	y &= M
	return ((x & 0xFFFF) * y + ((((x >> 16) * y) & 0xFFFF) << 16)) & M


## The next number in [0, 1).
func f() -> float:
	a = (a + 0x6D2B79F5) & M
	var t := imul(a ^ (a >> 15), 1 | a)
	t = ((t + imul(t ^ (t >> 7), 61 | t)) & M) ^ t
	return float((t ^ (t >> 14)) & M) / 4294967296.0


## An index into a list of n items.
func pick(n: int) -> int:
	return int(floor(f() * n))


static func _text(key: Variant) -> String:
	if key is float and key == floor(key):
		return str(int(key))
	return str(key)


## Hash of the keys joined with '|', as an unsigned 32-bit number.
static func hash_seed(keys: Array) -> int:
	var parts: PackedStringArray = []
	for k: Variant in keys:
		parts.append(_text(k))
	return hash_text("|".join(parts))


static func hash_text(text: String) -> int:
	var h := 0x811C9DC5
	for i in text.length():
		h ^= text.unicode_at(i)
		h = imul(h, 0x01000193)
	h ^= h >> 16
	h = imul(h, 0x85EBCA6B)
	h ^= h >> 13
	h = imul(h, 0xC2B2AE35)
	h ^= h >> 16
	return h & M


## Every purpose draws from its own stream of the run's seed.
static func stream(keys: Array) -> Rng:
	return Rng.new(hash_seed(keys))


static func daily_seed() -> int:
	return hash_seed(["daily", Time.get_date_string_from_system(true)])


static func seed_text(seed_value: int) -> String:
	const DIGITS := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	var n := seed_value & M
	var s := ""
	while n > 0:
		s = DIGITS[n % 36] + s
		n /= 36
	return s.lpad(7, "0")


## The number a seed text stands for, or -1.
static func parse_seed(text: String) -> int:
	const DIGITS := "0123456789abcdefghijklmnopqrstuvwxyz"
	var t := text.strip_edges().to_lower()
	if t.length() < 1 or t.length() > 7:
		return -1
	var n := 0
	for i in t.length():
		var d := DIGITS.find(t[i])
		if d < 0:
			return -1
		n = n * 36 + d
	return n if n <= M else -1


## Fisher-Yates, in the prototype's order of draws.
static func shuffle(list: Array, rnd: Rng) -> Array:
	var out := list.duplicate()
	var i := out.size() - 1
	while i > 0:
		var j := int(floor(rnd.f() * (i + 1)))
		var tmp: Variant = out[i]
		out[i] = out[j]
		out[j] = tmp
		i -= 1
	return out
