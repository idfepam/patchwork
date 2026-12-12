class_name Sim
extends RefCounted
## One fight, decided in full before it is shown. A port of simulate() and hunt() in the
## prototype's game.js: the same seed and the same two creatures give the same events.


static func _empty_store() -> Dictionary:
	var st := {}
	for id: String in Rules.SOCKET_IDS:
		st[id] = {"blood": 0.0, "toxin": 0.0, "charge": 0.0}
	return st


## Returns { winner: 0 | 1 | -1, time, events, fed, spilled, severed, grew, hp, limb, out }.
## events, fed and grew are filled only when record is true.
## start: per side, the state a fighter enters in: { hp, limb: { socket: part health } }.
static func simulate(ca: Dictionary, cb: Dictionary, seed_value: int, record: bool = false, start: Array = []) -> Dictionary:
	var s := _Fight.new()
	return s.run(ca, cb, seed_value, record, start)


## One hunt: your creature against each member of the pack in turn, with no rest between.
## from: your part health on the way in ({ socket: 0 } for a wounded part).
static func hunt(me: Dictionary, pack: Array, seed_value: int, from: Dictionary, record: bool = false) -> Dictionary:
	var fights: Array = []
	var state := {"limb": from}
	for k in pack.size():
		var res := simulate(me, pack[k], Rng.hash_seed([seed_value, k]), record, [state])
		fights.append(res)
		state = {"hp": res.hp[0], "limb": res.limb[0]}
		if res.winner != 0:
			break
	var last: Dictionary = fights[fights.size() - 1]
	var cut: Array = []
	for k in fights.size():
		var ids: Array = []
		var seen := {}
		for sk: String in fights[k].severed[1]:
			if not seen.has(sk):
				seen[sk] = true
				ids.append(pack[k].at[sk].id)
		cut.append(ids)
	return {"fights": fights, "won": fights.size() == pack.size() and last.winner == 0, "cut": cut, "wounded": last.out[0]}


class _Fight:
	var rnd: Rng
	var f: Array = []
	var events: Array = []
	var t := 0.0
	var record := false
	var spilled: Array = [0.0, 0.0]
	var output: Array = [{}, {}]   # per fighter: making rule idx -> how much it made
	var eaten: Array = []          # per fighter: what was eaten out of each socket
	var turns: Array = [{}, {}]    # gene rules fire every second time their trigger comes up
	var fed: Array = [{}, {}]      # per fighter: eating rule idx -> [times fed, times it tried]
	var severed: Array = [[], []]
	var D: Dictionary

	func mk(c: Dictionary) -> Dictionary:
		var store := Sim._empty_store()
		if c.quirk == "yolk":
			store["core"] = {"blood": D.yolk, "toxin": D.yolk, "charge": D.yolk}
		return {
			"c": c, "s": c.stats,
			"by": {"sec": c.by.sec, "attack": c.by.attack, "hit": c.by.hit, "hurt": c.by.hurt},
			"parts": c.parts, "gone": {}, "regrow": [],
			"limb": c.limb.duplicate(), "hp": c.stats.hp, "max": c.stats.hp,
			"progress": 0.0, "stun": 0.0, "haste": 0.0, "store": store,
		}

	func snapshot(x: Dictionary) -> Dictionary:
		var o := {}
		for id: String in Rules.SOCKET_IDS:
			o[id] = x.store[id].duplicate()
		return o

	func log_event(e: Dictionary) -> void:
		if not record:
			return
		e["t"] = t
		e["hp"] = [maxf(0.0, f[0].hp), maxf(0.0, f[1].hp)]
		e["store"] = [snapshot(f[0]), snapshot(f[1])]
		e["limb"] = [f[0].limb.duplicate(), f[1].limb.duplicate()]
		events.append(e)

	## The kingdom trait of the part in a socket, while it is still attached.
	func kin(x: Dictionary, socket: String, kind: String) -> bool:
		return not x.gone.has(socket) and x.c.kin[socket].has(kind)

	func add_res(i: int, socket: String, res: String, n: float) -> float:
		var x: Dictionary = f[i]
		var st: Dictionary = x.store[socket]
		var cap: float = x.s.cap * (D.bladder if kin(x, socket, "Sea") else 1.0)
		st[res] += n
		var over: float = st[res] - cap
		if over <= 0:
			return 0.0
		st[res] = cap
		if kin(x, socket, "Machine"):
			return over  # Vents: overflow is lost harmlessly
		x.hp -= over * x.c.spill
		spilled[i] += over * x.c.spill
		log_event({"type": "spill", "who": i, "socket": socket, "res": res, "dmg": over * x.c.spill})
		return over

	func due(i: int, r: Dictionary) -> bool:
		if not r.has("every"):
			return true
		var n: int = turns[i].get(r.idx, 0) + 1
		turns[i][r.idx] = n
		return n % int(r.every) == 0

	func pay(i: int, r: Dictionary) -> bool:
		if not r.has("eat"):
			return true
		var res: String = r.eat[0]
		var n: float = r.eat[1]
		var st: Dictionary = f[i].store
		var have := 0.0
		for sk: String in r.near:
			have += st[sk][res]
		var ok := have >= n
		if ok:
			var need := n
			for sk: String in r.near:
				var take: float = minf(need, st[sk][res])
				st[sk][res] -= take
				if record:
					eaten[i][sk][res] += take
				need -= take
				if need == 0:
					break
		if record:
			var count: Array = fed[i].get(r.idx, [0, 0])
			count[1] += 1
			if ok:
				count[0] += 1
			fed[i][r.idx] = count
		return ok

	## Effects that work the same on every trigger.
	func apply(i: int, r: Dictionary) -> void:
		if r.has("make"):
			if record:
				output[i][r.idx] = output[i].get(r.idx, 0.0) + r.make[1]
			add_res(i, r.at, r.make[0], r.make[1])
		if r.has("inject"):
			add_res(1 - i, "core", r.inject[0], r.inject[1])
		if r.has("drain"):
			var res: String = r.drain[0]
			var theirs: Dictionary = f[1 - i].store
			var from := "core"
			for id: String in Rules.SOCKET_IDS:
				if theirs[id][res] > theirs[from][res]:
					from = id
			var got: float = minf(r.drain[1], theirs[from][res])
			theirs[from][res] -= got
			if got != 0:
				add_res(i, r.at, res, got)
		if Rules.truthy(r.get("heal")):
			f[i].hp = minf(f[i].max, f[i].hp + r.heal)
		if Rules.truthy(r.get("haste")):
			f[i].haste += r.haste

	## The outer socket a hit from fighter i lands on. null once nothing is left to cut off.
	func target(i: int) -> Variant:
		var a: Dictionary = f[i]
		var d: Dictionary = f[1 - i]
		var left: Array = Rules.OUTER.filter(func(sk: String) -> bool: return d.limb.get(sk, 0.0) > 0)
		if a.c.aim == "random":
			return left[int(floor(rnd.f() * left.size()))] if not left.is_empty() else null
		return a.c.aim if left.has(a.c.aim) else Rules.most_linked(d.c, left)

	## After a part is lost or grows back: what still works, and the stats that go with it.
	func refresh(x: Dictionary) -> void:
		var lost: Array = []
		for sk: String in x.gone:
			lost.append(x.c.at[sk])
		var parts: Array = []
		for p: Dictionary in x.c.parts:
			var is_lost := false
			for l: Dictionary in lost:
				if is_same(l, p):
					is_lost = true
			if not is_lost:
				parts.append(p)
		x.parts = parts
		var s := Rules.stats_of(parts)
		s["hp"] = x.max
		s["cap"] += x.c.cap_bonus
		x.s = s
		for k: String in x.by:
			x.by[k] = x.c.by[k].filter(func(r: Dictionary) -> bool: return not x.gone.has(r.at))

	func wound(i: int, socket: String, dmg: float) -> void:
		var x: Dictionary = f[i]
		if kin(x, socket, "Bug"):
			dmg = ceil(dmg * D.shell)  # Shell
		x.limb[socket] -= dmg
		if x.limb[socket] > 0:
			return
		# Severed: the part stops working, drops what it held and takes its bonuses with it.
		var regrows := kin(x, socket, "Cold-blood")
		x.limb[socket] = 0.0
		x.gone[socket] = true
		refresh(x)
		x.store[socket] = {"blood": 0.0, "toxin": 0.0, "charge": 0.0}
		severed[i].append(socket)
		if regrows:
			x.regrow.append({"socket": socket, "at": t + D.regrow})
		log_event({"type": "sever", "who": i, "socket": socket, "part": x.c.at[socket].name, "regrows": regrows})

	## Regrowth: a severed Cold-blood part is back, at full part health, once its time is up.
	func regrow(i: int) -> void:
		var x: Dictionary = f[i]
		var ready: Array = x.regrow.filter(func(g: Dictionary) -> bool: return t >= g.at - 1e-9)
		for g: Dictionary in ready:
			x.regrow = x.regrow.filter(func(o: Dictionary) -> bool: return not is_same(o, g))
			x.gone.erase(g.socket)
			x.limb[g.socket] = x.c.limb[g.socket]
			refresh(x)
			log_event({"type": "regrow", "who": i, "socket": g.socket, "part": x.c.at[g.socket].name})

	func dead() -> bool:
		return f[0].hp <= 0 or f[1].hp <= 0

	func attack(i: int) -> void:
		var a: Dictionary = f[i]
		var d: Dictionary = f[1 - i]
		var bonus := 0.0
		var pierce := 0.0
		var stun := 0.0
		var paid: Array = []
		for r: Dictionary in a.by.attack:
			if not due(i, r) or not pay(i, r):
				continue
			paid.append(r)
			bonus += r.get("dmg", 0.0)
			pierce += r.get("pierce", 0.0)
			stun = maxf(stun, r.get("stun", 0.0))
		if rnd.f() * 100.0 < d.s.dodge:
			log_event({"type": "miss", "who": i})
			return
		var dmg: float = a.s.atk + bonus
		var crit: bool = rnd.f() * 100.0 < a.s.crit
		if crit:
			dmg *= 2.0
		# Armor is flat, but a hit always does a quarter of its damage.
		dmg = Rules.jsround(maxf(dmg * 0.25, dmg - d.s.armor)) + pierce
		for r: Dictionary in d.by.hurt:
			if Rules.truthy(r.get("guard")) and due(1 - i, r) and pay(1 - i, r):
				dmg = Rules.jsround(dmg * (1.0 - r.guard / 100.0))
		d.hp -= dmg
		if stun != 0:
			d.stun = maxf(d.stun, stun)
		var at: Variant = target(i)
		log_event({"type": "hit", "who": i, "dmg": dmg, "crit": crit, "stun": stun > 0, "fed": paid.size(), "at": at})
		# Rend: every Beast part the attacker still has makes the wound worse.
		if at != null:
			var beasts := 0
			for sk: String in Rules.SOCKET_IDS:
				if kin(a, sk, "Beast"):
					beasts += 1
			wound(1 - i, at, Rules.jsround(dmg * (1.0 + D.rend * beasts)))
		for r: Dictionary in paid:
			apply(i, r)
		for r: Dictionary in a.by.hit:
			if due(i, r) and pay(i, r):
				apply(i, r)
		for r: Dictionary in d.by.hurt:
			if not Rules.truthy(r.get("reflect")) or not due(1 - i, r) or not pay(1 - i, r):
				continue
			a.hp -= r.reflect
			log_event({"type": "reflect", "who": i, "dmg": r.reflect})

	func run(ca: Dictionary, cb: Dictionary, seed_value: int, rec: bool, start: Array) -> Dictionary:
		D = Rules.D
		record = rec
		rnd = Rng.new(seed_value if seed_value != 0 else 1)
		f = [mk(ca), mk(cb)]
		eaten = [Sim._empty_store(), Sim._empty_store()]
		var regrow_s: float = D.regrow
		for i in start.size():
			var st: Variant = start[i]
			if st == null:
				continue
			var x: Dictionary = f[i]
			if st.get("hp") != null:
				x.hp = minf(x.max, maxf(1.0, st.hp))
			var from: Dictionary = st.get("limb", {}) if st.get("limb") != null else {}
			for sk: String in Rules.OUTER:
				if not (x.c.limb.get(sk, 0.0) > 0) or from.get(sk) == null:
					continue
				x.limb[sk] = minf(x.c.limb[sk], maxf(0.0, from[sk]))
				if x.limb[sk] > 0:
					continue
				x.gone[sk] = true
				if x.c.kin[sk].has("Cold-blood"):
					x.regrow.append({"socket": sk, "at": regrow_s})
			if not x.gone.is_empty():
				refresh(x)

		var dt: float = D.dt
		var max_time: float = D.max_time
		var fatigue_at: float = D.fatigue_at
		var next_second := 1.0
		while t < max_time and not dead():
			t += dt
			var ready: Array = []
			for i in 2:
				var a: Dictionary = f[i]
				if a.stun > 0:
					a.stun -= dt
					continue
				a.progress += dt * a.s.spd * (1.0 + a.haste / 100.0)
				if a.progress >= 1:
					a.progress -= 1.0
					ready.append(i)
			if ready.size() == 2 and rnd.f() < 0.5:
				ready.reverse()
			for i: int in ready:
				if not dead():
					attack(i)
			if t >= next_second - 1e-9 and not dead():
				next_second += 1.0
				for i in 2:
					regrow(i)
					f[i].haste = 0.0  # haste lasts until the next second, when it must be fed again
					# Eaters first, then makers: what is made this second is on offer to per-attack
					# eaters until the next second, and per-second eaters take what is left.
					for r: Dictionary in f[i].by.sec:
						if r.has("eat") and due(i, r) and pay(i, r):
							apply(i, r)
					for r: Dictionary in f[i].by.sec:
						if not r.has("eat") and due(i, r):
							apply(i, r)
					if t >= fatigue_at:
						var dmg: float = Rules.jsround((t - fatigue_at + 1.0) * 2.0)
						f[i].hp -= dmg
						log_event({"type": "fatigue", "who": i, "dmg": dmg})
				log_event({"type": "tick"})

		var r0: float = f[0].hp / f[0].max
		var r1: float = f[1].hp / f[1].max
		var winner := -1 if r0 == r1 else (0 if r0 > r1 else 1)
		log_event({"type": "end", "winner": winner})
		# Per part, not per rule: an apex part has each of its rules twice.
		var fed_list: Array = []
		for i in 2:
			var by_part := {}
			for r: Dictionary in f[i].c.rules:
				if not fed[i].has(r.idx):
					continue
				var count: Array = fed[i][r.idx]
				if not by_part.has(r.pi):
					by_part[r.pi] = {"part": r.part.name, "times": 0, "tried": 0, "at": r.at}
				by_part[r.pi].times += count[0]
				by_part[r.pi].tried += count[1]
			fed_list.append(by_part.values())
		# Which attached parts grow from this fight, as sockets. Needs record.
		var grew: Array = [[], []]
		if record:
			for i in 2:
				for sk: String in Rules.SOCKET_IDS:
					if _grows(i, sk):
						grew[i].append(sk)
		var out: Array = []
		for x: Dictionary in f:
			out.append(x.gone.keys().filter(func(sk: String) -> bool:
				return not x.regrow.any(func(g: Dictionary) -> bool: return g.socket == sk)))
		return {
			"winner": winner, "time": t, "events": events, "fed": fed_list, "spilled": spilled, "severed": severed, "grew": grew,
			"hp": [f[0].hp, f[1].hp], "limb": [f[0].limb.duplicate(), f[1].limb.duplicate()], "out": out,
		}

	func _grows(i: int, sk: String) -> bool:
		var c: Dictionary = f[i].c
		if not c.at.has(sk):
			return false
		var p: Dictionary = c.at[sk]
		var rules: Array = c.rules.filter(func(r: Dictionary) -> bool: return is_same(r.part, p))
		if rules.is_empty():
			return not severed[i].has(sk)
		var eats: Array = rules.filter(func(r: Dictionary) -> bool: return r.has("eat"))
		if not eats.is_empty():
			var times := 0
			var tried := 0
			for r: Dictionary in eats:
				if fed[i].has(r.idx):
					times += fed[i][r.idx][0]
					tried += fed[i][r.idx][1]
			return tried > 0 and float(times) / tried >= D.grow_at
		# A maker: what was eaten out of its socket, as a share of what it made there.
		var made := 0.0
		var res_seen := {}
		for r: Dictionary in rules:
			made += output[i].get(r.idx, 0.0)
			res_seen[r.make[0]] = true
		var used := 0.0
		for res: String in res_seen:
			used += eaten[i][sk][res]
		return made > 0 and minf(made, used) / made >= D.grow_at
