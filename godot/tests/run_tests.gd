extends SceneTree
## Checks the Godot rules against results exported from the prototype (tests/golden.json,
## written by tools/export_data.js). Run from the project folder:
##   godot --headless --path godot --script res://tests/run_tests.gd
## Exits 1 if anything differs.

var failed := 0
var checked := 0


func _init() -> void:
	var g: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/golden.json"))
	_rng(g)
	_builds(g)
	_fights(g)
	_wild(g)
	_maps(g)
	_offers(g)
	_special(g)
	_run()
	print("%d checks, %d failed" % [checked, failed])
	quit(1 if failed > 0 else 0)


func check(what: String, ok: bool, detail: String = "") -> void:
	checked += 1
	if not ok:
		failed += 1
		if failed <= 25:
			print("FAIL %s %s" % [what, detail])


## Deep comparison: numbers within a hair, null the same as missing, dictionary order ignored.
func diff(a: Variant, b: Variant, path: String = "") -> String:
	if a == null and b == null:
		return ""
	if (a is float or a is int) and (b is float or b is int):
		return "" if absf(float(a) - float(b)) <= 1e-9 * maxf(1.0, absf(float(a))) else "%s: %s != %s" % [path, a, b]
	if a is bool and b is bool or a is String and b is String:
		return "" if a == b else "%s: %s != %s" % [path, a, b]
	if a is Array and b is Array:
		if a.size() != b.size():
			return "%s: size %d != %d (%s | %s)" % [path, a.size(), b.size(), str(a).left(120), str(b).left(120)]
		for i in a.size():
			var d := diff(a[i], b[i], "%s[%d]" % [path, i])
			if d != "":
				return d
		return ""
	if a is Dictionary and b is Dictionary:
		var keys := {}
		for k: Variant in a:
			keys[k] = true
		for k: Variant in b:
			keys[k] = true
		for k: Variant in keys:
			var d := diff(a.get(k), b.get(k), "%s.%s" % [path, k])
			if d != "":
				return d
		return ""
	return "%s: %s != %s" % [path, str(a).left(80), str(b).left(80)]


func shape(c: Dictionary) -> Dictionary:
	var flow := {}
	for r: String in Rules.RES_IDS:
		flow[r] = {"status": c.flow[r].status, "makes": c.flow[r].makes, "eats": c.flow[r].eats, "links": c.flow[r].links.size()}
	return {
		"sel": c.sel, "opts": {"stage": c.stage, "apex": c.apex, "genes": c.opts.genes, "levels": c.opts.levels, "quirk": c.quirk},
		"aim": c.aim, "habitat": c.habitat, "weather": c.weather, "wild": c.get("wild"), "stats": c.stats, "cap": c.cap,
		"limb": c.limb, "worth": c.worth, "flow": flow, "spill": c.spill, "rules": c.rules.size(),
		"strain": c.strain, "chargeRoom": c.charge_room,
	}


func sig(events: Array) -> int:
	var bits: PackedStringArray = []
	for e: Dictionary in events:
		var where: Variant = e.get("socket") if e.get("socket") != null else e.get("at")
		bits.append(",".join([e.type, _t(e.get("who")), _t(e.get("dmg")), _t(where), str(int(Rules.jsround(e.t * 100.0)))]))
	return Rng.hash_text(";".join(bits))


func _t(v: Variant) -> String:
	return "" if v == null else Rng._text(v)


func fed_sorted(list: Array) -> Array:
	var out: Array = list.map(func(x: Dictionary) -> Array: return [x.part, x.times, x.tried])
	out.sort()
	return out


func fight_diff(r: Dictionary, want: Dictionary) -> String:
	var got := {"winner": r.winner, "time": r.time, "hp": r.hp, "limb": r.limb, "severed": r.severed, "grew": r.grew, "spilled": r.spilled, "out": r.out, "n": r.events.size(), "sig": sig(r.events)}
	var exp := {}
	for k: String in got:
		exp[k] = want[k]
	var d := diff(got, exp)
	if d != "":
		return d
	return diff([fed_sorted(r.fed[0]), fed_sorted(r.fed[1])], [fed_sorted(want.fed[0]), fed_sorted(want.fed[1])], "fed")


func _rng(g: Dictionary) -> void:
	for e: Dictionary in g.rng:
		var r := Rng.new(int(e.seed))
		var out: Array = []
		for i in 6:
			out.append(floor(r.f() * 4294967296.0))
		check("rng %d" % int(e.seed), diff(out, e.out) == "", diff(out, e.out))
	for e: Dictionary in g.hash:
		check("hash %s" % str(e.keys), Rng.hash_seed(e.keys) == int(e.h), "%d != %d" % [Rng.hash_seed(e.keys), int(e.h)])
	for e: Array in g.seedtext:
		check("seed text", Rng.seed_text(int(e[0])) == e[1] and Rng.parse_seed(e[1]) == int(e[0]), Rng.seed_text(int(e[0])))
	check("bad seeds are refused", Rng.parse_seed("zzzzzzzz") == -1 and Rng.parse_seed("") == -1)


func _made(b: Dictionary) -> Dictionary:
	var opts: Dictionary = b.c.opts.duplicate()
	opts.merge({"habitat": b.c.habitat, "weather": b.c.weather, "aim": b.c.aim}, true)
	return Rules.build(b.c.sel, opts)


func _builds(g: Dictionary) -> void:
	for b: Dictionary in g.builds:
		var c := Gen.arranged_build(Rng.new(int(b.seed)), int(b.k), int(b.stage), b.growth)
		c = Rules.rebuild(c, b.over)
		var d := diff(shape(c), b.c)
		check("arranged build %d" % int(b.seed), d == "", d)
		d = diff(shape(_made(b)), b.c)
		check("rebuilt from its record %d" % int(b.seed), d == "", d)


func _fights(g: Dictionary) -> void:
	for i in g.fights.size():
		var want: Dictionary = g.fights[i]
		var a := _made(g.builds[int(want.a)])
		var b := Rules.rebuild(_made(g.builds[int(want.b)]), {"habitat": a.habitat, "weather": a.weather})
		var start: Array = want.start if want.get("start") != null else []
		var r := Sim.simulate(a, b, int(want.seed), true, start)
		var d := fight_diff(r, want)
		check("fight %d" % i, d == "", d)
		if d != "" and want.get("head") != null:
			for k in mini(r.events.size(), want.head.size()):
				var e: Dictionary = r.events[k]
				var where: Variant = e.get("socket") if e.get("socket") != null else e.get("at")
				var line := ",".join([e.type, _t(e.get("who")), _t(e.get("dmg")), _t(where), str(int(Rules.jsround(e.t * 100.0)))])
				if line != want.head[k]:
					print("   first difference at event %d: got %s, want %s" % [k, line, want.head[k]])
					break


func _wild(g: Dictionary) -> void:
	for w: Dictionary in g.wild:
		var c := Gen.wild_build(Rng.new(int(w.seed)), w.args)
		var d := diff(shape(c), w.c)
		check("wild %d" % int(w.seed), d == "", d)


func _maps(g: Dictionary) -> void:
	for m: Dictionary in g.maps:
		var land := Gen.habitat_map(Rng.stream([int(m.seed), "map", int(m.day)]), m.args)
		var places: Array = []
		for p: Dictionary in land.places:
			places.append({"id": p.id, "kind": p.kind, "col": p.col, "x": p.x, "y": p.y, "links": p.links, "surprise": p.get("surprise"),
				"parts": p.get("parts"), "pack": p.pack.map(shape) if p.has("pack") else null})
		var d := diff({"den": land.den, "places": places}, {"den": m.den, "places": m.places})
		check("map %d" % int(m.seed), d == "", d)
		var h: Dictionary = m.hunt
		var spec: Array = Rules.D.ladder[[0, 3, 6, 9][int(m.args.stage)]]
		var ev: Dictionary = Rules.EVENT_BY_ID.get(m.args.event, {}) if m.args.event != null else {}
		var me := Rules.rebuild(Gen.arranged_build(Rng.new(int(m.seed) + 5), int(spec[0]), int(m.args.stage), spec[3] if spec.size() > 3 else 0.0),
			{"habitat": m.args.habitat, "weather": m.args.event if ev.has("make") else null})
		d = diff(shape(me), h.me)
		check("hunter %d" % int(m.seed), d == "", d)
		var place: Dictionary = land.places.filter(func(p: Dictionary) -> bool: return p.id == h.place)[0]
		var res := Sim.hunt(me, place.pack, Rng.hash_seed([int(m.seed), "hunt", 1, place.id]), h.from, true)
		var fights: Array = res.fights.map(func(r: Dictionary) -> Dictionary: return {"winner": r.winner, "time": r.time, "hp": r.hp, "n": r.events.size(), "sig": sig(r.events)})
		d = diff({"won": res.won, "cut": res.cut, "wounded": res.wounded, "fights": fights}, {"won": h.won, "cut": h.cut, "wounded": h.wounded, "fights": h.fights})
		check("hunt %d" % int(m.seed), d == "", d)


func _offers(g: Dictionary) -> void:
	for o: Dictionary in g.offers:
		var s := int(o.seed)
		var events: Array = []
		for day in 10:
			events.append(Gen.day_event(Rng.stream([s, "event", day + 1])))
		var got := {
			"seed": o.seed,
			"eggs": Gen.egg_offer(Rng.stream([s, "eggs"]), 3),
			"habitats": Gen.habitat_offer(Rng.stream([s, "habitat", 1]), 2, "reef"),
			"events": events,
			"draft": Gen.draft_offer({"wolf_head": true, "bear_body": true}, Rng.stream([s, "trader", 3]), Rules.PARTS.size(), "swamp").map(func(p: Dictionary) -> String: return p.id),
			"shuffle": Rng.shuffle(Rules.SOCKET_IDS, Rng.stream([s, "x"])),
			"winrate": Gen.win_rate(Gen.arranged_build(Rng.new(s), 4, 1, 1.0), 12, 99, 4),
		}
		var d := diff(got, o)
		check("offers %d" % s, d == "", d)


func _special(g: Dictionary) -> void:
	var made: Array = []
	for s: Dictionary in g.special:
		var c := Rules.build(s.sel, s.opts)
		made.append(c)
		var d := diff(shape(c), s.c)
		check("hybrids, genes and levels", d == "", d)
	for want: Dictionary in g.special_fights:
		var a: Dictionary = made[int(want.a)]
		var b0: Dictionary = g.special[int(want.b)]
		var opts: Dictionary = b0.opts.duplicate()
		opts.merge({"habitat": a.habitat, "weather": a.weather}, true)
		var r := Sim.simulate(a, Rules.build(b0.sel, opts), int(want.seed), true)
		var d := fight_diff(r, want)
		check("special fight %d-%d" % [int(want.a), int(want.b)], d == "", d)


## The run itself: a bot plays whole runs through the same calls the screens make.
func _run() -> void:
	if not ClassDB.class_exists("RefCounted") or not ResourceLoader.exists("res://core/run.gd"):
		return
	var script: GDScript = load("res://core/run.gd")
	for s in 12:
		var run: Variant = script.new()
		var problem: String = run.bot_play(1000 + s)
		check("bot run %d" % (1000 + s), problem == "", problem)
