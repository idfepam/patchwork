class_name Run
extends RefCounted
## One run, from the egg to the last night: everything that is not drawing or input.
## A port of the run logic in the prototype's page (index.html). The screens call these methods
## and read these fields; nothing here knows about the screens.
##
## Texts for the player use BBCode ([b], [color]).

const START_LIVES := 3
const START_FOOD := 4.0
const DAY_FOOD := 1.0
const FED_CAP := 3
const CUT_CAP := 3
const COST := {"splice": 3.0, "nurse": 2.0, "mend": 2.0, "remains": 1.0}
const ELDER_GROWTH := 2.0
const PRIZE_FOOD := 3.0
const DIST: Array = ["Near", "Further out", "Far"]
## Distance names for a map of 3 or 4 layers.
const DIST4: Array = ["Near", "Further out", "Deeper", "Far"]
const PLACE := {"prey": "Prey", "pack": "Pack", "elder": "Elder's lair", "carcass": "Carcass", "rest": "Shelter", "rival": "A rival's ground"}
const GO := {"prey": "Hunt", "pack": "Hunt", "elder": "Hunt", "carcass": "Go there", "rest": "Rest there", "rival": "Challenge"}
const WILD_NAME := {"young": "Wild · young", "grown": "Wild · grown", "elder": "Wild · elder"}
const SPOIL := {"new": "new", "grow": "yours grows", "have": "you have it", "used": "used up"}
const BAD := "#ff7b7b"
const GOOD := "#a6d854"
const GOLD := "#f5b942"

static var _library: Array = []

var seed_value := 0
var seed_kind := "random"  # random | daily | entered
var day := 0
var fights := 0
var rank := 0              # tonight's night, 0-based
var lives := START_LIVES
var stage := 0
var sel := {}              # socket -> part id
var owned := {}            # part id -> true
var spent := {}            # parts used up by splicing
var growth := {}           # part id -> growth points
var genes: Array = []
var genes_locked := 0
var base: Variant = null   # the layout that last fought at this stage (grown in), or null
var apex: Variant = null
var quirk: Variant = null
var habitat: Variant = null
var food := 0.0
var income := ""
var land: Variant = null   # today's map
var today: Variant = null  # today's event
var at := "den"
var moves := 0
var visited: Array = []
var steps: Array = ["den"]
var hunt_over := false
var wounds: Array = []     # ids of your parts that were cut off on the map today
var remains_used := false
var trader_used := false
var spoils := ""           # what the last step on the map brought
var results: Array = []    # one entry per night fought, true for a win
var remains: Array = []    # parts of the rival you beat last night
var nursed := {}
var phase := "egg"         # egg | habitat | day | fighting | won | lost | champion | over
var eggs: Array = []
var hab_offer: Array = []
var offer: Array = []      # parts on offer right now (dictionaries)
var keep_left := 0
var offer_title := ""
var offer_grown := false   # what is taken from this offer comes already grown
var morphed := false
var aim := "auto"
var note := ""
var grew_line := ""
var last_fight: Variant = null
var me: Dictionary = {}    # the creature as built from the fields above (see refresh)
var rival: Dictionary = {} # tonight's rival


static func library() -> Array:
	if _library.is_empty():
		_library = JSON.parse_string(FileAccess.get_file_as_string("res://data/rivals.json")).nights
	return _library


func rng(purpose: Array) -> Rng:
	return Rng.stream([seed_value] + purpose)


func nights() -> int:
	return Rules.D.ladder.size()


func stage_of(night: int) -> int:
	return int(Rules.D.ladder[night][2])


func is_open(socket: String) -> bool:
	return Rules.STAGES[stage].sockets.has(socket)


func level_of_part(id: String) -> int:
	return Rules.level_of(growth.get(id, 0.0), quirk == "quick")


func levels() -> Dictionary:
	var out := {}
	for id: String in growth:
		out[id] = level_of_part(id)
	return out


func taken() -> Dictionary:
	var t := owned.duplicate()
	t.merge(spent)
	return t


func wins() -> int:
	return results.count(true)


func weather() -> Variant:
	return today.id if land != null and today != null and today.has("make") else null


func nurse_cost() -> float:
	return today.nurse if land != null and today != null and today.has("nurse") else COST.nurse


# ---------- grafts ----------

func graft_limit() -> int:
	return 2 if quirk == "supple" else 1


## A graft is one socket whose content differs from the grown-in layout.
func grafts(layout: Dictionary) -> int:
	if base == null:
		return 0
	var n := 0
	for s: String in Rules.SOCKET_IDS:
		if layout.get(s, "") != base.get(s, ""):
			n += 1
	return n


func allowed(layout: Dictionary) -> bool:
	return grafts(layout) <= graft_limit()


func graft_note() -> String:
	var two := graft_limit() > 1
	return "[b]Only %s per fight.[/b] Your parts are grown in: you can change %s, not move parts around. Everything comes loose at your next life stage." % ["two grafts" if two else "one graft", "two sockets" if two else "one socket"]


# ---------- starting ----------

func new_run(new_seed: int = -1, kind: String = "random") -> void:
	seed_value = new_seed if new_seed >= 0 else (randi() & 0xFFFFFFFF)
	seed_kind = kind
	day = 0
	fights = 0
	rank = 0
	lives = START_LIVES
	stage = stage_of(0)
	sel = {}
	owned = {}
	spent = {}
	growth = {}
	genes = []
	genes_locked = 0
	base = null
	apex = null
	quirk = null
	habitat = null
	food = START_FOOD
	income = ""
	land = null
	today = null
	at = "den"
	moves = 0
	visited = []
	steps = ["den"]
	hunt_over = false
	wounds = []
	remains_used = false
	trader_used = false
	spoils = ""
	results = []
	remains = []
	nursed = {}
	offer = []
	keep_left = 0
	morphed = false
	aim = "auto"
	note = ""
	grew_line = ""
	last_fight = null
	eggs = Gen.egg_offer(rng(["eggs"]), 3)
	phase = "egg"
	refresh()


## The egg gives the body and the quirk.
func pick_egg(i: int) -> void:
	var egg: Dictionary = eggs[i]
	quirk = egg.quirk
	owned[egg.body] = true
	sel["core"] = egg.body
	start_day()


## Moving to a habitat: from now on the fights happen there.
func pick_habitat(id: String) -> void:
	habitat = id
	start_day()


func start_day() -> void:
	nursed = {}
	phase = "day"
	day += 1
	at = "den"
	moves = int(Rules.D.moves)
	visited = []
	steps = ["den"]
	trader_used = false
	hunt_over = false
	remains_used = false
	spoils = ""
	wounds = []  # a night's rest heals them
	offer = []
	keep_left = 0
	build_land()
	refresh()


## Today's map and tonight's rival. They follow from the seed, the day and where you live.
func build_land() -> void:
	var spec: Array = Rules.D.ladder[rank]
	today = Rules.EVENT_BY_ID[Gen.day_event(rng(["event", day]))]
	land = Gen.habitat_map(rng(["map", day]), {"stage": stage, "habitat": habitat, "growth": spec[3] if spec.size() > 3 else 0.0, "parts": spec[0], "event": today.id})
	for p: Dictionary in land.places:
		if p.kind == "rival":
			p.pack[0]["holder"] = true
	# Tonight's rival: another player's saved creature of the same night. Until the game is
	# online it comes from the library that ships with the game.
	var pool: Array = library()[rank]
	var pick: Dictionary = pool[rng(["rival", rank]).pick(pool.size())]
	var opts: Dictionary = pick.opts.duplicate()
	opts.merge({"habitat": habitat, "weather": weather()}, true)
	rival = Rules.build(pick.sel, opts)


## Brings the built creature in line with the run's fields. Call after any change.
func refresh() -> void:
	wounds = wounds.filter(func(id: String) -> bool: return owned.has(id))
	me = Rules.build(sel, {"aim": aim, "stage": stage, "apex": apex, "genes": genes, "levels": levels(), "quirk": quirk, "habitat": habitat, "weather": weather()})
	apex = me.apex
	sel = me.sel.duplicate()


# ---------- the map ----------

func place_of(id: Variant) -> Variant:
	if land == null or id == null:
		return null
	for p: Dictionary in land.places:
		if p.id == id:
			return p
	return null


## The den is on the map too: the places next to it lead back to it.
func links_of(id: String) -> Array:
	if land == null:
		return []
	if id == "den":
		return land.den
	var p: Variant = place_of(id)
	if p == null:
		return []
	return (p.links + ["den"]) if land.den.has(id) else p.links


## You know what a place holds once you have stood next to it.
func in_sight(id: String) -> bool:
	if today != null and today.get("clear", false):
		return true
	if visited.has(id) or links_of("den").has(id):
		return true
	return visited.any(func(v: String) -> bool: return links_of(v).has(id))


func can_go(id: Variant) -> bool:
	return id != null and phase == "day" and not hunt_over and moves > 0 and id != at and links_of(at).has(id) and offer.is_empty()


func place_name(p: Dictionary) -> String:
	if p.get("surprise") == "golden":
		return "Golden carcass"
	if p.get("surprise") == "wanderer":
		return "Wandering elder"
	return PLACE[p.kind]


func pack_title(pack: Array) -> String:
	return "Pack of %d" % pack.size() if pack.size() > 1 else Rules.name_of(pack[0])


## Your sockets whose part is wounded, as the part health they start a fight with.
func wound_limb() -> Dictionary:
	var out := {}
	for s: String in Rules.OUTER:
		if me.sel.has(s) and wounds.has(me.sel[s]):
			out[s] = 0.0
	return out


## What cutting a part off a wild creature would give you: new | grow | have | used.
func spoil_of(id: String) -> String:
	if spent.has(id):
		return "used"  # spliced away earlier: gone for this run
	if not owned.has(id):
		return "new"
	var worn: bool = sel.values().has(id) or genes.has(id)
	return "grow" if worn and not nursed.has(id) and level_of_part(id) < 3 else "have"


## A rival's parts you could take, its body included.
func takeable(pack: Array) -> Array:
	var t := taken()
	var out: Array = []
	for s: String in Rules.SOCKET_IDS:
		if pack[0].at.has(s):
			var p: Dictionary = pack[0].at[s]
			if not t.has(p.id) and not p.id.contains("+"):
				out.append(Rules.part(p.id))
	return out


func open_offer(parts: Array, keep: int, title: String, grown: bool = false) -> void:
	offer = parts
	keep_left = mini(keep, parts.size())
	offer_title = title
	offer_grown = grown


## Step onto a place with no fight (a carcass or a shelter), or one you have already been to.
func walk_to(id: String) -> void:
	var fresh := not visited.has(id)
	moves -= 1
	at = id
	steps.append(id)
	if id == "den":
		spoils = "You walked back to your den."
		return
	var p: Dictionary = place_of(id)
	if not fresh:
		spoils = "You walked back to the %s. Nothing is left there." % place_name(p).to_lower()
		return
	visited.append(id)
	if p.kind == "rest":
		if wounds.is_empty():
			spoils = "[b]You rested in the shelter.[/b] You had no wounds to heal."
		else:
			spoils = "[b]You rested in the shelter.[/b] Whole again: %s." % ", ".join(wounds.map(func(w: String) -> String: return Rules.part(w).name))
		wounds = []
		refresh()
		return
	var t := taken()
	var fresh_parts: Array = []
	for pid: String in p.get("parts", []):
		if not t.has(pid):
			fresh_parts.append(Rules.part(pid))
	var gold: bool = p.get("surprise") == "golden"
	var keep: int = 2 if gold else int(today.get("carcass", 1.0))
	if fresh_parts.is_empty():
		spoils = "[b]The %s[/b] holds nothing you do not already have." % place_name(p).to_lower()
		return
	spoils = ""
	if gold:
		open_offer(fresh_parts, keep, "The golden carcass: keep %d parts, already grown" % keep, true)
	else:
		open_offer(fresh_parts, keep, "The carcass: keep %s" % ("a part" if keep == 1 else "%d parts" % keep))


## A hunt, decided in full by the seed before it is shown. Returns what Sim.hunt returns.
func start_hunt(goal: String) -> Dictionary:
	var place: Dictionary = place_of(goal)
	var h := Sim.hunt(me, place.pack, Rng.hash_seed([seed_value, "hunt", day, place.id]), wound_limb(), true)
	moves -= 1
	phase = "fighting"
	return h


func end_hunt(goal: String, h: Dictionary) -> void:
	var place: Dictionary = place_of(goal)
	var pack: Array = place.pack
	var held: bool = place.kind == "rival"
	var got: PackedStringArray = []
	var grew: PackedStringArray = []
	var none: PackedStringArray = []
	# From wild creatures you keep what you cut off. A rival's parts are won, not cut.
	if not held:
		for k in h.cut.size():
			for id: String in h.cut[k]:
				var p: Dictionary = Rules.part(id)
				var what := spoil_of(id)
				var elder: bool = pack[k].get("wild") == "elder"
				if what == "new":
					var to: Variant = free_socket(p)
					owned[id] = true
					if to != null:
						sel[to] = id
					if elder:
						growth[id] = maxf(growth.get(id, 0.0), ELDER_GROWTH)
					got.append("[b]%s[/b] (%s%s)" % [p.name, ("in your %s socket" % Rules.SOCKET_NAME[to].to_lower()) if to != null else "in your reserve", ", already grown" if elder else ""])
				elif what == "grow":
					growth[id] = growth.get(id, 0.0) + 1.0
					nursed[id] = true
					grew.append(p.name)
				else:
					none.append(p.name)
	var hurt: Array = []
	for sk: String in h.wounded:
		if me.sel.has(sk) and not hurt.has(me.sel[sk]):
			hurt.append(me.sel[sk])
	wounds = hurt
	visited.append(place.id)
	if h.won:
		at = place.id
		steps.append(at)
	else:
		hunt_over = true
		at = "den"
	var prize: Array = takeable(pack) if held and h.won else []
	if held and h.won and prize.is_empty():
		food += PRIZE_FOOD
	var who: String = "the pack" if pack.size() > 1 else "the " + Rules.name_of(pack[0])
	var lines: PackedStringArray = []
	if h.won:
		lines.append("[b]You %s %s.[/b]" % ["drove off" if held else "brought down", who])
	else:
		lines.append("[b]You were beaten by the %s and limped home: no more travelling today.[/b]" % Rules.name_of(pack[h.fights.size() - 1]))
	if held:
		if h.won and prize.is_empty():
			lines.append("It carries nothing you do not already have, so you ate well instead: [color=%s]food +%d[/color]." % [GOLD, int(PRIZE_FOOD)])
	elif not got.is_empty():
		lines.append("Cut off and kept: %s." % ", ".join(got))
	elif grew.is_empty():
		lines.append("[color=%s]You cut nothing off, so you bring nothing home.[/color]" % BAD)
	if not grew.is_empty():
		lines.append("You ate what you already have, and yours grew: %s (+1 growth)." % ", ".join(grew))
	if not none.is_empty():
		lines.append("Cut off, but no use to you: %s." % ", ".join(none))
	if not hurt.is_empty():
		lines.append("[color=%s]Wounded: %s. %s tonight's fight cut off unless you mend or rest.[/color]" % [BAD, ", ".join(hurt.map(func(id: String) -> String: return Rules.part(id).name)), "They start" if hurt.size() > 1 else "It starts"])
	spoils = " ".join(lines)
	phase = "day"
	aim = "auto"
	if not prize.is_empty():
		open_offer(prize, 1, "You hold the ground: take one of the %s's parts, already grown" % Rules.name_of(pack[0]), true)
	refresh()


# ---------- at the den ----------

func remains_left() -> Array:
	if remains_used:
		return []
	var t := taken()
	return remains.filter(func(id: String) -> bool: return not t.has(id))


func visit_remains() -> void:
	var left := remains_left()
	remains_used = true
	food -= COST.remains
	open_offer(left.slice(0, 3).map(func(id: String) -> Dictionary: return Rules.part(id)), 1, "The rival's remains: pick a part to keep")


func mend() -> void:
	food -= COST.mend
	wounds = []
	refresh()


## The wandering trader (on its day): three parts you do not have, that fit a socket you have open.
func trader_stock() -> Array:
	var list := Gen.draft_offer(taken(), rng(["trader", day]), Rules.PARTS.size(), habitat)
	return list.filter(func(p: Dictionary) -> bool:
		return Rules.STAGES[stage].sockets.any(func(s: String) -> bool: return Rules.fits(p, s))).slice(0, 3)


func visit_trader() -> void:
	trader_used = true
	food -= today.trader
	open_offer(trader_stock(), 1, "The wandering trader: pick a part")


## Parts on the body or in the genome that can still grow, each once a day.
func nurseable() -> Array:
	return (sel.values() + genes).filter(func(id: String) -> bool: return not nursed.has(id) and level_of_part(id) < 3)


func nurse(id: String) -> void:
	food -= nurse_cost()
	growth[id] = growth.get(id, 0.0) + 1.0
	nursed[id] = true
	refresh()


## Any two plain parts you hold, on the body or in reserve.
func spliceable() -> Array:
	return owned.keys().filter(func(id: String) -> bool: return not genes.has(id) and not Rules.part(id).has("hybrid"))


func do_splice(a: String, b: String) -> void:
	var id := a + "+" + b
	var hybrid: Dictionary = Rules.part(id)
	var sa: Variant = sel.find_key(a)
	var sb: Variant = sel.find_key(b)
	# The hybrid stays where its body was; failing that it takes the ability part's socket if it fits.
	var to: Variant = sa if sa != null else (sb if sb != null and Rules.fits(hybrid, sb) else null)
	for pair: Array in [[a, sa], [b, sb]]:
		if pair[1] == null:
			continue
		sel.erase(pair[1])
		if base != null and base.get(pair[1]) == pair[0]:
			base.erase(pair[1])
	if to != null:
		sel[to] = id
		if base != null and not base.has(to):
			base[to] = id  # already grown in: not a graft
	growth[id] = maxf(growth.get(a, 0.0), growth.get(b, 0.0))
	for x: String in [a, b]:
		owned.erase(x)
		growth.erase(x)
		spent[x] = true
	wounds = wounds.filter(func(x: String) -> bool: return x != a and x != b)  # the hybrid is new tissue
	owned[id] = true
	food -= COST.splice
	refresh()


## Where a newly won part goes: its own socket if that is open, empty and within the graft
## limit, else another socket it fits. null: it stays in reserve.
func free_socket(p: Dictionary) -> Variant:
	var ok := func(id: String) -> bool:
		if not is_open(id) or sel.has(id) or not Rules.fits(p, id):
			return false
		var next := sel.duplicate()
		next[id] = p.id
		return allowed(next)
	if ok.call(p.home):
		return p.home
	for id: String in Rules.SOCKET_IDS:
		if ok.call(id):
			return id
	return null


## Keep a part from the offer that is open.
func pick(id: String) -> void:
	var p: Dictionary = Rules.part(id)
	var to: Variant = free_socket(p)
	owned[id] = true
	if to != null:
		sel[to] = id
	if offer_grown:
		growth[id] = maxf(growth.get(id, 0.0), ELDER_GROWTH)
	offer = offer.filter(func(o: Dictionary) -> bool: return o.id != id)
	keep_left -= 1
	if keep_left <= 0 or offer.is_empty():
		offer = []
		keep_left = 0
	refresh()


func leave_offer() -> void:
	offer = []
	keep_left = 0


func opens_at(socket: String) -> String:
	for st: Dictionary in Rules.STAGES:
		if st.sockets.has(socket):
			return st.name
	return ""


## Put a part into a socket where it grows, move a limb to the other pair of legs, or take the
## part off if it is already there. active: the socket the player has selected, or "".
## Returns false, with a note, when it is refused.
func place_part(id: String, active: String = "") -> bool:
	var p: Dictionary = Rules.part(id)
	if genes.has(id):
		note = "[b]%s is in your genome.[/b] %s" % [p.name, "It was absorbed for good." if genes.find(id) < genes_locked else "Release it from the genome first."]
		return false
	var from: Variant = sel.find_key(id)
	var homes: Array = Rules.SOCKET_IDS.filter(func(s: String) -> bool: return Rules.fits(p, s))
	var free: Array = homes.filter(func(s: String) -> bool: return is_open(s) and not sel.has(s))
	var to: String
	if active != "" and Rules.fits(p, active):
		to = active
	elif from != null:
		to = from
	elif not free.is_empty():
		to = free[0]
	else:
		var open_homes: Array = homes.filter(is_open)
		to = open_homes[0] if not open_homes.is_empty() else p.home
	if not is_open(to):
		note = "[b]%s grows only on the %s, and that socket opens when you become %s.[/b] Until then you can keep it in reserve or absorb it into your genome." % [p.name, Rules.SOCKET_NAME[to].to_lower(), opens_at(to)]
		return false
	var next := sel.duplicate()
	if from == to:
		next.erase(to)
	else:
		var displaced: Variant = next.get(to)
		next[to] = id
		if from != null and displaced != null:
			next[from] = displaced  # swap places
		elif from != null:
			next.erase(from)
	if not allowed(next):
		note = graft_note()
		return false
	note = ""
	sel = next
	refresh()
	return true


## Absorb a part into the genome (taking it off the body first), or release it again if it has
## not fought as a gene yet.
func absorb(id: String) -> bool:
	var p: Dictionary = Rules.part(id)
	var slots := Rules.gene_slots(stage, quirk)
	if genes.has(id):
		return release(id)
	if genes.size() >= slots:
		note = "[b]Your genome is full.[/b] It holds %d gene%s at this stage." % [slots, "s" if slots > 1 else ""]
		return false
	var next := sel.duplicate()
	var from: Variant = sel.find_key(id)
	if from != null:
		next.erase(from)
	if not allowed(next):
		note = graft_note()
		return false
	note = ""
	sel = next
	genes.append(id)
	refresh()
	return p != null


func release(id: String) -> bool:
	var i := genes.find(id)
	if i < genes_locked:
		note = "[b]%s was absorbed for good.[/b] A gene is permanent once you have fought with it." % Rules.part(id).name
		return false
	genes.remove_at(i)
	note = ""
	refresh()
	return true


func set_apex(socket: Variant) -> void:
	apex = socket
	refresh()


func set_aim(a: String) -> void:
	aim = a
	refresh()


# ---------- the night ----------

## Tonight's fight, decided by the seed. The day ends when you fight.
func start_night() -> Dictionary:
	aim = "auto" if aim != "auto" and not (rival.limb.get(aim, 0.0) > 0) else aim
	refresh()
	var res := Sim.simulate(me, rival, Rng.hash_seed([seed_value, "fight", fights]), true, [{"limb": wound_limb()}])
	fights += 1
	phase = "fighting"
	return res


func end_night(res: Dictionary) -> void:
	var from := wound_limb()
	# The layout that fought is now grown in until the next life stage.
	base = me.sel.duplicate()
	genes_locked = genes.size()
	morphed = false
	note = ""
	_after_fight(res)
	if results.size() <= rank:
		results.resize(rank + 1)
	results[rank] = res.winner == 0
	land = null  # the day is over
	# Every night moves the run on, won or lost: everyone gets the same days.
	var last := rank == nights() - 1
	if res.winner == 0:
		phase = "champion" if last else "won"
	else:
		lives -= 1
		phase = "over" if lives <= 0 else ("champion" if last else "lost")
	var lost: Array = []
	for sk: String in from.keys() + res.severed[0]:
		var n: String = me.at[sk].name
		if not lost.has(n):
			lost.append(n)
	last_fight = {"rival": Rules.name_of(rival), "time": res.time, "spilled": res.spilled[0], "hp": me.stats.hp, "lost": lost, "won": res.winner == 0, "draw": res.winner == -1}
	refresh()


## Growth and food after a night fight; after a win, the rival's remains are set aside.
func _after_fight(res: Dictionary) -> void:
	var before := levels()
	for s: String in res.grew[0]:
		growth[me.sel[s]] = growth.get(me.sel[s], 0.0) + 1.0
	var kept: Array = me.sel.values() + genes
	for id: String in growth:
		if not kept.has(id):
			growth[id] = 0.0
	var names: PackedStringArray = []
	for s: String in res.grew[0]:
		var id: String = me.sel[s]
		var lvl := level_of_part(id)
		var n: String = Rules.part(id).name
		names.append("[b]%s reached level %d[/b]" % [n, lvl] if lvl > before.get(id, 1) else n)
	grew_line = ("[color=%s]grew: %s[/color]" % [GOOD, ", ".join(names)]) if not names.is_empty() else "[color=%s]nothing grew[/color]" % BAD
	var cut_sockets: Array = []
	for s: String in res.severed[1]:
		if not cut_sockets.has(s):
			cut_sockets.append(s)
	var fed_n := mini(FED_CAP, res.grew[0].size())
	var cut_n := mini(CUT_CAP, cut_sockets.size())
	food += DAY_FOOD + fed_n + cut_n
	income = "[color=%s]food +%d[/color] (%d for the day, %d for parts fed well, %d for parts cut off)" % [GOLD, int(DAY_FOOD) + fed_n + cut_n, int(DAY_FOOD), fed_n, cut_n]
	remains = []
	if res.winner != 0:
		return
	var t := taken()
	var free := func(id: String) -> bool: return not t.has(id) and not id.contains("+")
	var cut: Array = cut_sockets.map(func(s: String) -> String: return rival.at[s].id).filter(free)
	var rest: Array = rival.sel.values().filter(func(id: String) -> bool: return free.call(id) and not cut.has(id))
	remains = cut + Rng.shuffle(rest, rng(["remains", fights]))


## After a night: the next day, or a metamorphosis and a new habitat first.
func next_day() -> void:
	if phase != "won" and phase != "lost":
		return
	rank += 1
	aim = "auto"
	if stage_of(rank) != stage:
		# Metamorphosis: a bigger body, everything comes loose, and a new habitat.
		stage = stage_of(rank)
		base = null
		morphed = true
		note = ""
		hab_offer = Gen.habitat_offer(rng(["habitat", stage]), 2, habitat)
		phase = "habitat"
		land = null
		refresh()
		return
	start_day()


# ---------- checks ----------

## Every part must be in exactly one place. Returns what is wrong, if anything.
func check() -> PackedStringArray:
	var on := sel.values()
	var bad: PackedStringArray = []
	for id: String in on:
		if on.count(id) > 1:
			bad.append("a part sits in two sockets")
	for id: String in on + genes:
		if not owned.has(id):
			bad.append(id + " is used but not held")
	for id: String in genes:
		if on.has(id):
			bad.append(id + " is on the body and in the genome")
	for id: String in owned:
		if spent.has(id):
			bad.append(id + " is held and used up")
	for socket: String in sel:
		if not Rules.fits(Rules.part(sel[socket]), socket):
			bad.append(sel[socket] + " cannot grow on the " + socket)
		if not is_open(socket):
			bad.append(socket + " is used before it is open")
	if food < 0:
		bad.append("food is below zero")
	for id: String in wounds:
		if not owned.has(id):
			bad.append(id + " is wounded but not held")
	if moves < 0 or moves > int(Rules.D.moves):
		bad.append("the moves left are out of range")
	if land != null and at != "den" and place_of(at) == null:
		bad.append("standing on a place that is not on the map")
	if results.size() > rank + 1:
		bad.append("more nights fought than days lived")
	if not allowed(sel):
		bad.append("more grafts than allowed")
	return bad


## A simple bot plays a whole run through the same calls the screens make. Used by the tests.
## Returns what went wrong, or "".
func bot_play(run_seed: int) -> String:
	new_run(run_seed, "entered")
	pick_egg(0)
	var guard := 0
	while phase != "champion" and phase != "over":
		guard += 1
		if guard > 400:
			return "the run did not end"
		var bad := check()
		if not bad.is_empty():
			return "day %d: %s" % [day, "; ".join(bad)]
		if phase == "habitat":
			pick_habitat(hab_offer[0])
		elif phase == "won" or phase == "lost":
			next_day()
		elif phase == "day":
			if not offer.is_empty():
				pick(offer[0].id)
				continue
			var goals: Array = links_of(at).filter(func(id: String) -> bool: return id != "den" and can_go(id) and not visited.has(id))
			if not goals.is_empty():
				var p: Dictionary = place_of(goals[0])
				if p.has("pack"):
					end_hunt(p.id, start_hunt(p.id))
				else:
					walk_to(p.id)
				continue
			if not wounds.is_empty() and food >= COST.mend:
				mend()
			if not remains_left().is_empty() and food >= COST.remains:
				visit_remains()
				continue
			if not nurseable().is_empty() and food >= nurse_cost():
				nurse(nurseable()[0])
			end_night(start_night())
		else:
			return "stuck in phase " + phase
	if results.size() != rank + 1:
		return "%d results after %d nights" % [results.size(), rank + 1]
	return ""


## How far out a place is, in words, for the day's map.
func dist_of(p: Dictionary) -> String:
	var layers: int = int(land.get("layers", 3)) if land != null else 3
	return (DIST4 if layers == 4 else DIST)[int(p.col)]
