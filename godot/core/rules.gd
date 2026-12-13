class_name Rules
extends RefCounted
## Parts, feeding rules and how a creature is put together. A port of the prototype's game.js;
## tests/run_tests.gd checks it against results exported from that file.
##
## Every table and number comes from data/rules.json (written by tools/export_data.js).
## Numbers are floats throughout, as in the prototype, so the arithmetic is the same.

const SOCKET_IDS: Array = ["head", "core", "front", "back", "hind", "tail"]
const OUTER: Array = ["head", "back", "tail", "hind", "front"]  # in ring order
const LIMBS: Array = ["front", "hind"]
const RES_IDS: Array = ["blood", "toxin", "charge"]
const RES := {"blood": "Blood", "toxin": "Toxin", "charge": "Charge"}
const SOCKET_NAME := {"head": "Head", "core": "Core", "front": "Front", "back": "Back", "hind": "Hind", "tail": "Tail"}
const ADULT := 2

static var D: Dictionary = {}
static var PARTS: Array = []
static var BASE_BY_ID: Dictionary = {}
static var STAGES: Array = []
static var KINGDOMS: Array = []
static var QUIRKS: Array = []
static var HABITATS: Array = []
static var EVENTS: Array = []
static var KINGDOM_BY_ID: Dictionary = {}
static var QUIRK_BY_ID: Dictionary = {}
static var HABITAT_BY_ID: Dictionary = {}
static var EVENT_BY_ID: Dictionary = {}
static var TOUCH: Dictionary = {}
static var ARCHETYPES: Array = []
static var ARCH_IDS: Array = []
static var ARCH_BY_ID: Dictionary = {}
static var _hybrids: Dictionary = {}


static func _static_init() -> void:
	var text := FileAccess.get_file_as_string("res://data/rules.json")
	D = JSON.parse_string(text)
	STAGES = D.stages
	KINGDOMS = D.kingdoms
	QUIRKS = D.quirks
	HABITATS = D.habitats
	EVENTS = D.events
	for p: Dictionary in D.parts:
		p["kinds"] = [p.kind]
		PARTS.append(p)
		BASE_BY_ID[p.id] = p
	for k: Dictionary in KINGDOMS:
		KINGDOM_BY_ID[k.id] = k
	for q: Dictionary in QUIRKS:
		QUIRK_BY_ID[q.id] = q
	for h: Dictionary in HABITATS:
		HABITAT_BY_ID[h.id] = h
	for e: Dictionary in EVENTS:
		EVENT_BY_ID[e.id] = e
	ARCHETYPES = D.archetypes
	for a: Dictionary in ARCHETYPES:
		ARCH_IDS.append(a.id)
		ARCH_BY_ID[a.id] = a
	# The core touches every socket; each outer socket also touches its two ring neighbours.
	TOUCH["core"] = OUTER.duplicate()
	for i in OUTER.size():
		TOUCH[OUTER[i]] = ["core", OUTER[(i + 4) % 5], OUTER[(i + 1) % 5]]


## Math.round: halves go up.
static func jsround(x: float) -> float:
	return floor(x + 0.5)


static func truthy(v: Variant) -> bool:
	if v == null:
		return false
	if v is bool:
		return v
	if v is float or v is int:
		return v != 0
	if v is String:
		return v != ""
	return true


## A part grows only where that organ belongs; limbs fit either pair of legs.
static func fits(part: Dictionary, socket: String) -> bool:
	return part.home == socket or (LIMBS.has(part.home) and LIMBS.has(socket))


static func level_of(growth: float, quick: bool = false) -> int:
	var n := 1
	for at: float in D.level_at:
		if growth >= at - (1.0 if quick else 0.0):
			n += 1
	return n


static func gene_slots(stage: int, quirk: Variant) -> int:
	return int(STAGES[stage].genes) + (1 if quirk == "genome" else 0)


## Looks up plain parts and, by their id, hybrids (made on first use). null when unknown.
static func part(id: Variant) -> Variant:
	if not (id is String):
		return null
	if not id.contains("+"):
		return BASE_BY_ID.get(id)
	if not _hybrids.has(id):
		var ids: PackedStringArray = id.split("+")
		var a: Variant = BASE_BY_ID.get(ids[0])
		var b: Variant = BASE_BY_ID.get(ids[1]) if ids.size() > 1 else null
		if can_splice(a, b):
			_hybrids[id] = splice(a, b)
	return _hybrids.get(id)


static func can_splice(a: Variant, b: Variant) -> bool:
	return a != null and b != null and not is_same(a, b) and not a.has("hybrid") and not b.has("hybrid") and b.rules.size() > 0


static func short_name(p: Dictionary) -> String:
	var words: PackedStringArray = p.name.split(" ")
	if words.size() < 2:
		return p.name
	words.remove_at(words.size() - 1)
	return " ".join(words)


## Two parts fused: the first one's body, the second one's ability, both kingdoms' traits.
static func splice(a: Dictionary, b: Dictionary) -> Dictionary:
	var kinds: Array = [a.kind]
	if b.kind != a.kind:
		kinds.append(b.kind)
	return {
		"id": a.id + "+" + b.id, "hybrid": [a.id, b.id], "look": a.id, "home": a.home,
		"name": "%s-%s" % [short_name(b), a.name], "kind": a.kind, "kinds": kinds,
		"stats": a.stats, "rules": b.rules, "pas": b.get("pas", {}), "arch": b.get("arch", []),
	}


## A part whose rules make res makes 1 more of it.
static func boosted(p: Dictionary, res: Variant) -> Dictionary:
	if not truthy(res):
		return p
	var any := false
	for r: Dictionary in p.rules:
		if r.has("make") and r.make[0] == res:
			any = true
	if not any:
		return p
	var o := p.duplicate()
	var rules: Array = []
	for r: Dictionary in p.rules:
		if r.has("make") and r.make[0] == res:
			var r2 := r.duplicate()
			r2["make"] = [res, r.make[1] + 1.0]
			rules.append(r2)
		else:
			rules.append(r)
	o["rules"] = rules
	return o


## A part as it works in a habitat.
static func settled(p: Dictionary, habitat: Variant) -> Dictionary:
	var h: Variant = HABITAT_BY_ID.get(habitat) if habitat != null else null
	return boosted(p, h.get("make") if h != null else null)


## A part at a level: what it makes, what its ability does and its positive stat bonuses are
## multiplied. What it eats stays the same.
static func grown(p: Dictionary, level: Variant) -> Dictionary:
	if level == null or not (level > 1):
		return p
	var lv: int = mini(3, int(level))
	var m: float = D.level_mult[lv]
	var o := p.duplicate()
	o["level"] = lv
	var stats := {}
	for k: String in p.stats:
		var v: float = p.stats[k]
		stats[k] = jsround(v * m) if v > 0 else v
	o["stats"] = stats
	var rules: Array = []
	for r: Dictionary in p.rules:
		var q := r.duplicate()
		for k: String in ["make", "inject", "drain"]:
			if r.has(k):
				q[k] = [r[k][0], jsround(r[k][1] * m)]
		for k: String in ["dmg", "pierce", "heal", "haste", "reflect", "bleed", "lash"]:
			if truthy(r.get(k)):
				q[k] = jsround(r[k] * m)
		if truthy(r.get("guard")):
			q["guard"] = minf(80.0, jsround(r.guard * m))
		if truthy(r.get("stun")):
			q["stun"] = jsround(r.stun * m * 10.0) / 10.0
		rules.append(q)
	o["rules"] = rules
	return o


## The apex form of a part: its ability fires twice.
static func apex_form(p: Dictionary) -> Dictionary:
	var o := p.duplicate()
	o["apex"] = true
	o["rules"] = p.rules + p.rules
	return o


static func is_kind(p: Variant, kind: String) -> bool:
	return p != null and p.kinds.has(kind)


## What is left of a part absorbed into the genome: its ability at half pace and none of its
## stats. A part with no ability passes on half its stat bonuses. Plant genes keep the full pace.
static func gene_form(p: Dictionary) -> Dictionary:
	var stats := {}
	if p.rules.is_empty():
		for k: String in p.stats:
			stats[k] = jsround(p.stats[k] / 2.0)
	var rules: Array = []
	for r: Dictionary in p.rules:
		var q := r.duplicate()
		if not is_kind(p, "Plant"):
			q["every"] = 2.0
		rules.append(q)
	return {"id": p.id, "gene": true, "kind": p.kind, "kinds": p.kinds, "name": p.name + " gene", "home": "core", "stats": stats, "rules": rules, "level": p.get("level", 1), "pas": p.get("pas", {}), "arch": p.get("arch", [])}


static func stats_of(parts: Array) -> Dictionary:
	var b: Dictionary = D.base
	var s := {"hp": b.hp, "atk": b.atk, "crit": b.crit, "cap": b.cap, "spd": 0.0, "armor": 0.0, "dodge": 0.0}
	for p: Dictionary in parts:
		for k: String in p.stats:
			s[k] += p.stats[k]
	s["spd"] = maxf(0.4, 1.0 + s.spd / 100.0)  # attacks per second
	s["dodge"] = minf(60.0, s.dodge)
	s["crit"] = minf(100.0, s.crit)
	return s


## Build-time picture of each resource: who makes it, who eats it, and which of them touch.
## status: none | spill | starved | apart | surplus | short | balanced
static func metabolism(c: Dictionary) -> Dictionary:
	var per := {"sec": 1.0, "attack": c.stats.spd, "hit": c.stats.spd, "hurt": 1.0, "sever": 0.0, "regrow": 0.0}
	var flow := {}
	for res: String in RES_IDS:
		var makers: Array = []
		var eaters: Array = []
		for r: Dictionary in c.rules:
			if r.has("make") and r.make[0] == res:
				makers.append(r)
			if r.has("eat") and r.eat[0] == res:
				eaters.append(r)
		var links: Array = []
		var fed := {}
		var used := {}
		for m: Dictionary in makers:
			for e: Dictionary in eaters:
				if e.idx != m.idx and e.near.has(m.at):
					links.append({"from": m, "to": e})
					fed[e.idx] = true
					used[m.idx] = true
		var makes := 0.0
		for r: Dictionary in makers:
			makes += (r.make[1] * per[r.on]) / r.get("every", 1.0)
		var eats := 0.0
		for r: Dictionary in eaters:
			eats += (r.eat[1] * per[r.on]) / r.get("every", 1.0)
		var f := {
			"makes": makes, "eats": eats, "links": links,
			"orphans": makers.filter(func(m: Dictionary) -> bool: return not used.has(m.idx)),
			"hungry": eaters.filter(func(e: Dictionary) -> bool: return not fed.has(e.idx)),
		}
		if makers.is_empty() and eaters.is_empty():
			f["status"] = "none"
		elif eaters.is_empty():
			f["status"] = "spill"
		elif makers.is_empty():
			f["status"] = "starved"
		elif links.is_empty():
			f["status"] = "apart"
		elif makes > eats * 1.2:
			f["status"] = "surplus"
		elif makes < eats * 0.8:
			f["status"] = "short"
		else:
			f["status"] = "balanced"
		flow[res] = f
	return flow


## Of the given outer sockets, the one whose part takes part in the most feeds (first on a tie).
static func most_linked(c: Dictionary, sockets: Array) -> Variant:
	if sockets.is_empty():
		return null
	var best: String = sockets[0]
	for s: String in sockets:
		if c.worth[s] > c.worth[best]:
			best = s
	return best


## Where an attacker with no aim of its own strikes this creature first.
static func auto_aim(c: Dictionary) -> Variant:
	return most_linked(c, OUTER.filter(func(s: String) -> bool: return c.limb.get(s, 0.0) > 0))


## sel: { socket: part id }. opts: stage, apex, genes, levels, quirk, habitat, weather, aim.
## See the prototype's build() for what each means.
static func build(sel: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var aim: String = opts.get("aim", "auto") if opts.get("aim") != null else "auto"
	var stage: int = int(opts.get("stage", ADULT)) if opts.get("stage") != null else ADULT
	var apex: Variant = opts.get("apex")
	var gene_ids: Array = opts.get("genes", []) if opts.get("genes") != null else []
	var levels: Dictionary = opts.get("levels", {}) if opts.get("levels") != null else {}
	var quirk: Variant = opts.get("quirk")
	var habitat: Variant = opts.get("habitat")
	var weather: Variant = opts.get("weather")
	var hab: Dictionary = HABITAT_BY_ID.get(habitat, {}) if habitat != null else {}
	var ev: Dictionary = EVENT_BY_ID.get(weather, {}) if weather != null else {}
	var form := func(p: Dictionary) -> Dictionary:
		return boosted(settled(grown(p, levels.get(p.id)), habitat), ev.get("make"))

	var at := {}
	for id: String in STAGES[stage].sockets:
		var p: Variant = part(sel.get(id))
		if p != null and fits(p, id):
			at[id] = form.call(p)
	var apex_at: Variant = apex if (STAGES[stage].get("apex", false) and apex != null and at.has(apex)) else null
	if apex_at != null:
		at[apex_at] = apex_form(at[apex_at])
	var attached := {}
	for p: Dictionary in at.values():
		attached[p.id] = true
	var genes: Array = []
	var seen := {}
	var slots := gene_slots(stage, quirk)
	for id: Variant in gene_ids:
		if seen.has(id):
			continue
		seen[id] = true
		if part(id) == null or attached.has(id):
			continue
		if genes.size() >= slots:
			break
		genes.append(gene_form(form.call(part(id))))
	var parts: Array = []
	var part_index := {}
	for id: String in SOCKET_IDS:
		if at.has(id):
			part_index[id] = parts.size()
			parts.append(at[id])
	var first_gene := parts.size()
	parts.append_array(genes)
	var stats := stats_of(parts)
	var cap_bonus: float = D.deep if quirk == "deep" else 0.0
	stats["cap"] += cap_bonus
	# The kingdoms whose traits each socket's part has (a hybrid can have two).
	var kin := {}
	for id: String in SOCKET_IDS:
		kin[id] = at[id].kinds.duplicate() if at.has(id) else []
	# Which sockets each socket is linked to. Mycelium: a Fungus part is linked to every socket.
	var touch := {}
	for id: String in SOCKET_IDS:
		var list: Array = TOUCH[id].duplicate()
		for s: String in SOCKET_IDS:
			if s != id and not TOUCH[id].has(s) and (hab.get("linked", false) or kin[id].has("Fungus") or kin[s].has("Fungus")):
				list.append(s)
		touch[id] = list
	# Rules run in socket order (head first), gene rules right after the core's own.
	var rules: Array = []
	var add_rules := func(p: Dictionary, id: String, pi: int) -> void:
		for r: Dictionary in p.rules:
			var q := r.duplicate()
			q["part"] = p
			q["pi"] = pi
			q["at"] = id
			q["near"] = [id] + touch[id]
			q["idx"] = rules.size()
			rules.append(q)
	for id: String in SOCKET_IDS:
		if at.has(id):
			add_rules.call(at[id], id, part_index[id])
		if id == "core":
			for g in genes.size():
				add_rules.call(genes[g], "core", first_gene + g)
	var by := {"sec": [], "attack": [], "hit": [], "hurt": [], "sever": [], "regrow": []}
	for r: Dictionary in rules:
		by[r.on].append(r)
	var clean := {}
	for id: String in SOCKET_IDS:
		if at.has(id):
			clean[id] = at[id].id
	var gene_list: Array = genes.map(func(g: Dictionary) -> String: return g.id)
	var strain := strains(at, genes, touch)
	var armor_bonus: float = jsround(D.strain_power.bulwark * [0.0, 2.0, 3.0][strain.bulwark.tier])
	stats["armor"] += armor_bonus
	# Focus pays: a strain of 3 gives 1 share of extra health, a full strain of 5 gives 3.
	var shares := 0.0
	for a: String in ARCH_IDS:
		shares += [0.0, 1.0, 3.0][strain[a].tier]
	stats["hp"] = jsround(stats.hp * (1.0 + D.strain_power.health * shares))
	var c := {
		"sel": clean, "at": at, "parts": parts, "genes": genes, "stats": stats, "rules": rules, "by": by,
		"aim": aim, "stage": stage, "apex": apex_at, "kin": kin, "touch": touch, "quirk": quirk,
		"habitat": habitat, "weather": weather, "cap_bonus": cap_bonus, "strain": strain, "armor_bonus": armor_bonus,
		"opts": {"aim": aim, "stage": stage, "apex": apex_at, "genes": gene_list, "levels": levels, "quirk": quirk, "habitat": habitat, "weather": weather},
	}
	c["spill"] = D.spill_dmg * hab.get("spill", 1.0)  # damage per point that does not fit
	var cap := {}
	for id: String in SOCKET_IDS:
		cap[id] = stats.cap * (D.bladder if kin[id].has("Sea") else 1.0)
	c["cap"] = cap
	# Storm strain: room for more Charge in every socket.
	c["charge_room"] = jsround(D.strain_power.storm * [0.0, 2.0, 4.0][strain.storm.tier])
	c["flow"] = metabolism(c)
	var chains := 0
	for res: String in RES_IDS:
		if not c.flow[res].links.is_empty():
			chains += 1
	c["chains"] = chains
	# Part health of each attached outer part. The core cannot be severed.
	var limb_bonus: float = (D.hide if quirk == "hide" else 0.0) + hab.get("limb", 0.0)
	var limb := {}
	for id: String in OUTER:
		if at.has(id):
			# Elephant Legs and the like: more part health for every other outer part.
			var aura := 0.0
			for s: String in OUTER:
				if s != id and at.has(s):
					aura += float(at[s].get("pas", {}).get("limbAura", 0.0))
			limb[id] = D.limb_hp + limb_bonus + at[id].stats.get("hp", 0.0) + aura
	c["limb"] = limb
	# How many feeds each outer socket takes part in, as maker or eater.
	var worth := {}
	for id: String in OUTER:
		var n := 0
		for res: String in RES_IDS:
			for l: Dictionary in c.flow[res].links:
				if l.from.at == id or l.to.at == id:
					n += 1
		worth[id] = n
	c["worth"] = worth
	return c


## The archetypes a part belongs to (without the maker / payoff mark).
static func arch_of(p: Dictionary) -> Array:
	return p.get("arch", []).map(func(a: String) -> String: return a.trim_suffix("+").trim_suffix("*"))


## Parts of one archetype that touch each other form a strain; genes join the strain through the
## core. Returns { archetype: { size, tier } }.
static func strains(at: Dictionary, genes: Array, touch: Dictionary) -> Dictionary:
	var out := {}
	for a: String in ARCH_IDS:
		var has := func(id: String) -> bool: return at.has(id) and arch_of(at[id]).has(a)
		var seen := {}
		var best := 0
		for start: String in SOCKET_IDS:
			if not has.call(start) or seen.has(start):
				continue
			var group: Array = [start]
			seen[start] = true
			var k := 0
			while k < group.size():
				for n: String in touch[group[k]]:
					if has.call(n) and not seen.has(n):
						seen[n] = true
						group.append(n)
				k += 1
			var size := group.size()
			if group.has("core"):
				for g: Dictionary in genes:
					if arch_of(g).has(a):
						size += 1
			best = maxi(best, size)
		var tier := 0
		for n: float in D.strain_at:
			if best >= n:
				tier += 1
		out[a] = {"size": best, "tier": tier}
	return out


## The same creature with some options changed, for example in another habitat.
static func rebuild(c: Dictionary, over: Dictionary) -> Dictionary:
	var opts: Dictionary = c.opts.duplicate()
	opts.merge(over, true)
	return build(c.sel, opts)


## How well a layout feeds itself: eaters with a maker in reach plus makers with an eater in reach.
static func layout_score(c: Dictionary) -> int:
	var n := 0
	for res: String in RES_IDS:
		var to := {}
		var from := {}
		for l: Dictionary in c.flow[res].links:
			to[l.to.idx] = true
			from[l.from.idx] = true
		n += to.size() + from.size()
	return n


# ---------- words ----------

static func _sign(v: float) -> String:
	return ("+%d" % int(v)) if v > 0 else ("%d" % int(v))


static func describe(stats: Dictionary) -> String:
	var bits: PackedStringArray = []
	for k: String in stats:
		var v: float = stats[k]
		match k:
			"hp": bits.append("%s health" % _sign(v))
			"atk": bits.append("%s attack" % _sign(v))
			"spd": bits.append("%s%% attack speed" % _sign(v))
			"armor": bits.append("%s armor" % _sign(v))
			"dodge": bits.append("%s%% dodge" % _sign(v))
			"crit": bits.append("%s%% crit chance" % _sign(v))
			"cap": bits.append("every socket holds %s" % _sign(v))
	return ", ".join(bits)


static func num(v: float) -> String:
	return str(int(v)) if v == floor(v) else str(snappedf(v, 0.1))


static func rule_text(r: Dictionary) -> String:
	const WHEN := {"sec": "every second", "attack": "per attack", "hit": "when it hits", "hurt": "when attacked", "sever": "when you cut off an enemy part", "regrow": "when a part of yours grows back"}
	const WHEN_SLOW := {"sec": "every 2 seconds", "attack": "every 2nd attack", "hit": "every 2nd hit", "hurt": "every 2nd time attacked", "sever": "every 2nd enemy part you cut off", "regrow": "every 2nd part that grows back"}
	var fx: PackedStringArray = []
	if r.has("make"): fx.append("makes %s %s" % [num(r.make[1]), RES[r.make[0]]])
	if r.has("drain"): fx.append("drains %s %s from the enemy" % [num(r.drain[1]), RES[r.drain[0]]])
	if r.has("inject"): fx.append("puts %s %s into the enemy's core" % [num(r.inject[1]), RES[r.inject[0]]])
	if truthy(r.get("dmg")): fx.append("+%s damage" % num(r.dmg))
	if truthy(r.get("pierce")): fx.append("+%s damage that ignores armor" % num(r.pierce))
	if truthy(r.get("stun")): fx.append("stuns for %ss" % num(r.stun))
	if truthy(r.get("heal")): fx.append("heals %s" % num(r.heal))
	if truthy(r.get("haste")): fx.append("+%s%% attack speed" % num(r.haste))
	if truthy(r.get("guard")): fx.append("the hit does %s%% less damage" % num(r.guard))
	if truthy(r.get("reflect")): fx.append("attacker takes %s damage" % num(r.reflect))
	if truthy(r.get("bleed")): fx.append("%s Bleed on the enemy" % num(r.bleed))
	if truthy(r.get("lash")): fx.append("the enemy takes %s damage" % num(r.lash))
	if truthy(r.get("perBleed")): fx.append("+%s more for each Bleed on the enemy (up to +%s)" % [num(r.perBleed), num(r.get("perBleedMax", 99.0))])
	if truthy(r.get("perToxin")): fx.append("+%s more for each Toxin in the enemy's core" % num(r.perToxin))
	var text := ", ".join(fx)
	var when: String = (WHEN_SLOW if r.has("every") else WHEN)[r.on]
	if r.has("eat"):
		return "Eats %s %s %s: %s" % [num(r.eat[1]), RES[r.eat[0]], when, text]
	return text[0].to_upper() + text.substr(1) + " " + when


## What a part's passive signature does, in words (one line each).
static func pas_lines(p: Dictionary) -> Array:
	var out: Array = []
	for k: String in p.get("pas", {}):
		var v: Variant = p.pas[k]
		match k:
			"lure": out.append("Its lure draws the enemy's hits: with no aim of their own, they land on it")
			"limbAura": out.append("Your other outer parts have %s more part health" % num(v))
			"dodgeCrit": out.append("Each time you dodge, your next hit is a critical hit")
			"silk": out.append("Enemy parts you cut off are wrapped in silk and never grow back")
			"thorns": out.append("Every attacker takes damage equal to half your armor")
			"rot": out.append("Rot: while the enemy's core holds Toxin, its healing is cut by a third")
			"shock": out.append("Shock: the enemy loses %s health a second for each Charge in its core" % num(v))
			"hurtToxin": out.append("Every second time you are hit, %s Toxin goes into the attacker's core" % num(v))
			"rage": out.append("Below half health it makes twice as much")
			"discharge": out.append("When it is cut off, each Charge in its socket hits the enemy for %s" % num(v))
			"hasteBleed": out.append("While you are sped up, your hits put %s Bleed on the enemy" % num(v))
			"venomStun": out.append("While the enemy's core is full of Toxin, your hits stun for %ss" % num(v))
			"slow": out.append("Its roar: the enemy attacks %s%% slower" % num(v))
			"spillToEnemy": out.append("What overflows its socket sprays into the enemy's core instead of hurting you")
			"regrows": out.append("Grows back 4 seconds after it is cut off")
	return out


## A short made-up name from the head and the body.
static func name_of(c: Dictionary) -> String:
	var a: String = c.at.head.name.split(" ")[0] if c.at.has("head") else ""
	var b: String = c.at.core.name.split(" ")[0] if c.at.has("core") else ""
	if a == "" and b == "":
		return "Blank" if c.parts.is_empty() else "Scrap"
	if a == "" or b == "":
		return (a if a != "" else b) + "ling"
	return a.substr(0, int(ceil(a.length() / 2.0))) + b.to_lower().substr(int(floor(b.length() / 2.0)))
