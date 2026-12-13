class_name Gen
extends RefCounted
## Everything that is drawn from a seed: eggs, offers, rivals, wild creatures and the day's map.
## A port of the generators in the prototype's game.js, with the same order of random draws.


## Stable sort, highest score first. items: [[score, thing], ...]. (Array.sort is not stable.)
static func _by_score_desc(items: Array) -> Array:
	var out: Array = []
	for it: Array in items:
		var i := out.size()
		while i > 0 and out[i - 1][0] < it[0]:
			i -= 1
		out.insert(i, it)
	return out


## Weighted pick: table is { key: weight }, keys in a fixed order.
static func weighted(rnd: Rng, table: Dictionary) -> String:
	var keys: Array = []
	var total := 0.0
	for k: String in table:
		if table[k] > 0:
			keys.append(k)
			total += table[k]
	var roll := rnd.f() * total
	for k: String in keys:
		roll -= table[k]
		if roll < 0:
			return k
	return keys[keys.size() - 1]


static func day_event(rnd: Rng) -> String:
	var table := {}
	for e: Dictionary in Rules.EVENTS:
		table[e.id] = e.weight
	return weighted(rnd, table)


## n eggs to choose from, with different bodies and different quirks.
static func egg_offer(rnd: Rng, n: int) -> Array:
	var bodies := Rng.shuffle(Rules.PARTS.filter(func(p: Dictionary) -> bool: return p.home == "core"), rnd)
	var quirks := Rng.shuffle(Rules.QUIRKS, rnd)
	var out: Array = []
	for i in mini(n, bodies.size()):
		out.append({"body": bodies[i].id, "quirk": quirks[i].id})
	return out


## n habitats to choose from, not the current one.
static func habitat_offer(rnd: Rng, n: int, current: Variant) -> Array:
	var list := Rng.shuffle(Rules.HABITATS.filter(func(h: Dictionary) -> bool: return h.id != current), rnd)
	return list.slice(0, n).map(func(h: Dictionary) -> String: return h.id)


static func _favoured(habitat: Variant) -> Array:
	return Rules.HABITAT_BY_ID[habitat].kinds if habitat != null and Rules.HABITAT_BY_ID.has(habitat) else []


## Parts in a random order in which a habitat's two kingdoms tend to come first.
static func _some(list: Array, rnd: Rng, kinds: Array) -> Array:
	var scored: Array = []
	for p: Dictionary in list:
		scored.append([pow(rnd.f(), 1.0 / (Rules.D.favour if kinds.has(p.kind) else 1.0)), p])
	return _by_score_desc(scored).map(func(x: Array) -> Dictionary: return x[1])


## Up to n parts the player does not own yet. owned: { part id: true }.
static func draft_offer(owned: Dictionary, rnd: Rng, n: int, habitat: Variant) -> Array:
	var list := Rules.PARTS.filter(func(p: Dictionary) -> bool: return not owned.has(p.id))
	return _some(list, rnd, _favoured(habitat)).slice(0, n)


## A random part that fits in each of the given open sockets; with k, only k of them are filled.
static func random_sel(rnd: Rng, k: int, open: Array) -> Dictionary:
	var sockets := open
	if k > 0 and k < sockets.size():
		# Every creature has a body; the other sockets are filled at random.
		var rest := Rng.shuffle(sockets.filter(func(id: String) -> bool: return id != "core"), rnd)
		sockets = (["core"] + rest.slice(0, k - 1)) if sockets.has("core") else rest.slice(0, k)
	var pool := Rng.shuffle(Rules.PARTS, rnd)
	var sel := {}
	for id: String in sockets:
		for i in pool.size():
			if Rules.fits(pool[i], id):
				sel[id] = pool[i].id
				pool.remove_at(i)
				break
	return sel


## The same parts with the limbs the other way round, where both pairs of legs are open.
static func limb_swap(sel: Dictionary, open: Array) -> Variant:
	if not (open.has("front") and open.has("hind")) or not (sel.has("front") or sel.has("hind")):
		return null
	var out := {}
	for k: String in sel:
		if k != "front" and k != "hind":
			out[k] = sel[k]
	if sel.has("front"):
		out["hind"] = sel.front
	if sel.has("hind"):
		out["front"] = sel.hind
	return out


## n random gene ids, from parts the build does not use.
static func random_genes(rnd: Rng, sel: Dictionary, n: int) -> Array:
	var used := sel.values()
	var list := Rng.shuffle(Rules.PARTS.filter(func(p: Dictionary) -> bool: return not used.has(p.id)), rnd)
	return list.slice(0, maxi(0, n)).map(func(p: Dictionary) -> String: return p.id)


## A rival's build at a life stage, by someone who understands feeding.
static func arranged_build(rnd: Rng, k: int, stage: int = Rules.ADULT, growth: float = 0.0) -> Dictionary:
	var open: Array = Rules.STAGES[stage].sockets
	var ring: Array = Rules.OUTER.filter(func(id: String) -> bool: return open.has(id))
	# Every rival hatched from an egg of its own.
	var quirk: String = Rules.QUIRKS[int(floor(rnd.f() * Rules.QUIRKS.size()))].id
	var slots := Rules.gene_slots(stage, quirk) - 1
	var best: Variant = null
	for i in int(Rules.D.rival_sets):
		var sel := random_sel(rnd, k, open)
		for way: Variant in [sel, limb_swap(sel, open)]:
			if way == null:
				continue
			var c := Rules.build(way, {"stage": stage, "quirk": quirk})
			if best == null or Rules.layout_score(c) > Rules.layout_score(best):
				best = c
	var outer: Array = ring.filter(func(id: String) -> bool: return best.sel.has(id))
	var apex: Variant = null
	if Rules.STAGES[stage].get("apex", false):
		apex = Rules.most_linked(best, outer)
		if apex == null:
			apex = "core"
	var genes: Array = []
	var i := 0
	while i < 8 and slots > 0:
		var c := Rules.build(best.sel, {"stage": stage, "quirk": quirk, "genes": random_genes(rnd, best.sel, slots)})
		if i == 0 or Rules.layout_score(c) > Rules.layout_score(best):
			best = c
			genes = c.genes.map(func(g: Dictionary) -> String: return g.id)
		i += 1
	var made := Rules.build(best.sel, {"stage": stage, "apex": apex, "genes": genes, "quirk": quirk})
	var level := Rules.level_of(growth, quirk == "quick")
	if level == 1:
		return made
	var linked := {}
	for res: String in Rules.RES_IDS:
		for l: Dictionary in made.flow[res].links:
			linked[l.from.part.id] = true
			linked[l.to.part.id] = true
	var levels := {}
	# Not every part grows in every fight, so about two in three of them have kept up.
	for p: Dictionary in made.at.values():
		if (p.rules.is_empty() or linked.has(p.id)) and rnd.f() < 0.67:
			levels[p.id] = level
	return Rules.build(best.sel, {"stage": stage, "apex": apex, "genes": genes, "levels": levels, "quirk": quirk})


## Share of fights won against n random builds of the creature's own life stage.
static func win_rate(creature: Dictionary, n: int, seed_value: int = 7, k: int = 0) -> float:
	var rnd := Rng.new(seed_value)
	var stage: int = creature.stage
	var open: Array = Rules.STAGES[stage].sockets
	var wins := 0.0
	for i in n:
		var sel := random_sel(rnd, k, open)
		var used := sel.keys()
		var apex: String = used[int(floor(rnd.f() * used.size()))]
		var genes := random_genes(rnd, sel, int(Rules.STAGES[stage].genes) - 1)
		var foe := Rules.build(sel, {"stage": stage, "apex": apex, "genes": genes, "habitat": creature.habitat})
		var r := Sim.simulate(creature, foe, 1000 + i, false)
		wins += 1.0 if r.winner == 0 else (0.5 if r.winner == -1 else 0.0)
	return wins / n


# ---------- the wild ----------

## A wild creature: natural (every part in its own socket) and put together by chance. An elder
## is full-grown and well arranged. args: kind, stage, k, habitat, growth, must, weather.
static func wild_build(rnd: Rng, args: Dictionary) -> Dictionary:
	var kind: String = args.kind
	var stage: int = int(args.stage)
	var k: int = int(args.k)
	var habitat: Variant = args.get("habitat")
	var growth: float = args.get("growth", 0.0)
	var must: Variant = args.get("must")
	var weather: Variant = args.get("weather")
	var w: Dictionary = Rules.D.wild[kind]
	var kinds := _favoured(habitat)
	var ring: Array = Rules.OUTER.filter(func(id: String) -> bool: return Rules.STAGES[stage].sockets.has(id))
	var level := Rules.level_of(growth)
	var best: Variant = null
	for i in int(w.tries):
		var sel := {"core": _some(Rules.PARTS.filter(func(p: Dictionary) -> bool: return p.home == "core"), rnd, kinds)[0].id}
		if must != null and ring.has(must):
			sel[must] = _some(Rules.PARTS.filter(func(p: Dictionary) -> bool: return p.home == must), rnd, kinds)[0].id
		for p: Dictionary in _some(Rules.PARTS.filter(func(q: Dictionary) -> bool: return ring.has(q.home)), rnd, kinds):
			if sel.size() > mini(k, ring.size()):
				break
			if not sel.has(p.home):
				sel[p.home] = p.id
		var levels := {}
		if level > 1:
			for id: String in sel.values():
				levels[id] = level
		var c := Rules.build(sel, {"stage": stage, "habitat": habitat, "levels": levels, "aim": w.aim, "weather": weather})
		if best == null or Rules.layout_score(c) > Rules.layout_score(best):
			best = c
	if kind == "elder" and Rules.STAGES[stage].get("apex", false):
		var apex: Variant = Rules.most_linked(best, ring.filter(func(id: String) -> bool: return best.sel.has(id)))
		best = Rules.rebuild(best, {"apex": apex if apex != null else "core"})
	var stats: Dictionary = best.stats.duplicate()
	stats["hp"] = Rules.jsround(stats.hp * w.hp)
	best["stats"] = stats
	best["wild"] = kind
	return best


static func land_of(habitat: Variant) -> Dictionary:
	return Rules.D.lands.get(habitat, Rules.D.lands.nest) if habitat != null else Rules.D.lands.nest


## The day's map: places at three distances from the den, joined by paths.
## args: stage, habitat, growth, parts, event.
## Returns { den: [ids next to the den], places: [{ id, kind, col, row, x, y, links, surprise, pack | parts }] }.
static func habitat_map(rnd: Rng, args: Dictionary) -> Dictionary:
	var stage: int = int(args.stage)
	var habitat: Variant = args.get("habitat")
	var growth: float = args.get("growth", 0.0)
	var n_parts: int = int(args.get("parts", 6))
	var event: Variant = args.get("event")
	var land := land_of(habitat)
	var open: Array = Rules.STAGES[stage].sockets
	var below := maxi(0, stage - 1)
	var ev: Dictionary = Rules.EVENT_BY_ID.get(event, {}) if event != null else {}
	var weather: Variant = event if ev.has("make") else null
	var D := Rules.D

	var young := func(must: Variant) -> Dictionary:
		return wild_build(rnd, {"kind": "young", "stage": below, "k": 2 if stage > 0 else 1, "habitat": habitat, "growth": maxf(0.0, growth - 1.0), "must": must, "weather": weather})
	var grown_one := func() -> Dictionary:
		return wild_build(rnd, {"kind": "grown", "stage": stage, "k": mini(open.size() - 1, 2 if stage < 2 else 3), "habitat": habitat, "growth": growth, "weather": weather})
	# The lone young near the den carry different kinds of part, so a body can always be completed.
	var kinds := Rng.shuffle(Rules.OUTER.filter(func(id: String) -> bool: return Rules.STAGES[below].sockets.has(id)), rnd)
	var lone := [0]
	var fill := func(what: String) -> Dictionary:
		match what:
			"prey":
				var must: String = kinds[lone[0] % kinds.size()]
				lone[0] += 1
				return {"pack": [young.call(must)]}
			"grown":
				return {"pack": [grown_one.call()]}
			"pack2":
				var a: Dictionary = young.call(null)
				var b: Dictionary = young.call(null)
				return {"pack": [a, b]}
			"pack3":
				var a: Dictionary = young.call(null)
				var b: Dictionary = young.call(null)
				var c: Dictionary = grown_one.call()
				return {"pack": [a, b, c]}
			"elder":
				return {"pack": [wild_build(rnd, {"kind": "elder", "stage": stage, "k": open.size() - 1, "habitat": habitat, "growth": growth, "weather": weather})]}
			"rival":
				# Another player's creature of the same night: a stand-in built the way rivals are.
				var c := arranged_build(rnd, n_parts, stage, growth)
				if habitat != null or weather != null:
					c = Rules.rebuild(c, {"habitat": habitat, "weather": weather})
				return {"pack": [c]}
			"carcass":
				var parts := draft_offer({}, rnd, Rules.PARTS.size(), habitat).filter(func(p: Dictionary) -> bool:
					return open.any(func(id: String) -> bool: return Rules.fits(p, id)))
				return {"parts": parts.slice(0, 3).map(func(p: Dictionary) -> String: return p.id)}
		return {}

	# What each place is: the sure ones, then draws, each a surprise now and then.
	var count := {}
	var favour: Dictionary = land.get("favour", {})
	var draw := func(col: int) -> Dictionary:
		var table := {}
		for key: String in D.draw[col]:
			var wgt: float = D.draw[col][key]
			var fav: float = favour.get(key, 1.0)
			var more: float = ev.packs if (ev.has("packs") and key.begins_with("pack")) else 1.0
			table[key] = 0.0 if count.get(key, 0) >= D.most.get(key, 99.0) else wgt * fav * more
		var what := weighted(rnd, table)
		if rnd.f() >= D.surprise:
			return {"what": what}
		if col < 2 and rnd.f() < 0.5:
			return {"what": "elder", "surprise": "wanderer"}
		return {"what": "carcass", "surprise": "golden"}

	# The shape changes every day: 3 or 4 layers out from the den, each with its own number of
	# places (now and then a narrow pass of one), scattered rather than in a grid. Every layer has
	# a band (near, further out, far) that decides what it tends to hold.
	var layers: int = 4 if rnd.f() < D.layers4 else 3
	var band_of := func(col: int) -> int: return int(Rules.jsround(float(col * 2) / float(layers - 1)))
	var sizes: Array = []
	for col in layers:
		var base: int = int(land.size[band_of.call(col)])
		if col > 0 and col < layers - 1 and rnd.f() < D.narrow:
			sizes.append(1)
			continue
		sizes.append(maxi(2, mini(4, base + int(floor(rnd.f() * 3.0)) - 1)))
	# Always more places than a day can cover, so choosing where to go matters.
	while true:
		var total := 0
		for n: int in sizes:
			total += n
		if total > int(D.moves) + 2:
			break
		var i := 0
		for k in sizes.size():
			if sizes[k] < sizes[i]:
				i = k
		sizes[i] = maxi(2, sizes[i] + 1)
	var sure: Array = []
	for col in layers:
		var list: Array = []
		if col == 0:
			list = [{"what": "prey"}, {"what": "prey"}]
		elif col == layers - 1:
			list = [{"what": "elder"}, {"what": "rival"}]
		sure.append(list)
		for x: Dictionary in list:
			count[x.what] = count.get(x.what, 0) + 1
	var plan: Array = []
	for col in layers:
		var list: Array = sure[col].duplicate()
		while list.size() < int(sizes[col]):
			var x: Dictionary = draw.call(band_of.call(col))
			count[x.what] = count.get(x.what, 0) + 1
			list.append(x)
		plan.append(Rng.shuffle(list, rnd))

	const KIND := {"prey": "prey", "grown": "prey", "pack2": "pack", "pack3": "pack"}
	var span: float = 0.68 / float(layers - 1)
	var tilt: float = (rnd.f() - 0.5) * 0.2
	var cols: Array = []
	for col in plan.size():
		var list: Array = plan[col]
		var places: Array = []
		var lift: float = (rnd.f() - 0.5) * 0.12 + tilt * (float(col) / float(layers - 1) - 0.5)
		for row in list.size():
			var what: String = list[row].what
			var x: float = 0.22 + col * span + (rnd.f() - 0.5) * span * 0.25
			var y: float = minf(0.94, maxf(0.06, float(row + 1) / float(list.size() + 1) + lift + (rnd.f() - 0.5) * (0.5 / float(list.size() + 1))))
			var p := {"id": "p%d%d" % [col, row], "kind": KIND.get(what, what), "what": what, "col": col, "band": band_of.call(col), "row": row, "x": x, "y": y, "links": []}
			if list[row].has("surprise"):
				p["surprise"] = list[row].surprise
			p.merge(fill.call(what))
			places.append(p)
		cols.append(places)

	var link := func(a: Dictionary, b: Dictionary) -> void:
		if not a.links.has(b.id):
			a.links.append(b.id)
			b.links.append(a.id)
	var near := func(row: int, from: Array, to: Array) -> int:
		return int(Rules.jsround((to.size() - 1) * (float(row) / float(from.size() - 1) if from.size() > 1 else 0.5)))
	for c in cols.size() - 1:
		var from: Array = cols[c]
		var to: Array = cols[c + 1]
		# Onward to the nearest place, sometimes to its neighbour too; nothing is left unreachable.
		for p: Dictionary in from:
			var n: int = near.call(p.row, from, to)
			link.call(p, to[n])
			var si: int = n + (1 if rnd.f() < 0.5 else -1)
			if si >= 0 and si < to.size() and rnd.f() < 0.5:
				link.call(p, to[si])
		for q: Dictionary in to:
			if not q.links.any(func(id: String) -> bool: return id[1] == str(c)):
				link.call(from[near.call(q.row, to, from)], q)
	for col: Array in cols:
		for r in col.size() - 1:
			if rnd.f() < land.links:
				link.call(col[r], col[r + 1])
	# Now and then a long path that skips a layer: a quicker way out, past what lies between.
	for c in cols.size() - 2:
		if rnd.f() < D.shortcut:
			var a: Dictionary = cols[c][int(floor(rnd.f() * cols[c].size()))]
			var b: Dictionary = cols[c + 2][int(floor(rnd.f() * cols[c + 2].size()))]
			link.call(a, b)
	var all: Array = []
	for col: Array in cols:
		all.append_array(col)
	return {"den": cols[0].map(func(p: Dictionary) -> String: return p.id), "places": all, "layers": layers}
