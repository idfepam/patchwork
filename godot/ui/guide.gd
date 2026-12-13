class_name Guide
extends RefCounted
## First-run guidance: a short tip the first time each screen or feature appears, and the Help
## glossary (H) that explains every word the game uses. What has been seen is kept in
## user://settings.cfg, so tips show once; Settings can show them again.

const PATH := "user://settings.cfg"

## Off while the game drives itself (tours, reference pictures, input checks).
static var enabled := true
## False for pictures that show the tips: nothing seen is remembered or saved.
static var persist := true
static var _seen := {}
static var _read := false
static var _box: Control = null


static func _load() -> void:
	if _read or not persist:
		return
	_read = true
	var f := ConfigFile.new()
	if f.load(PATH) == OK:
		for k: String in f.get_value("tips", "seen", []):
			_seen[k] = true


static func _save() -> void:
	if not persist:
		return
	var f := ConfigFile.new()
	f.load(PATH)
	f.set_value("tips", "seen", _seen.keys())
	f.save(PATH)


static func seen(key: String) -> bool:
	_load()
	return _seen.has(key)


static func reset() -> void:
	_load()
	_seen.clear()
	_save()


static func hide_all() -> void:
	_load()
	for key: String in TIPS:
		_seen[key] = true
	_save()


## The tips: [title, text]. Text is BBCode; keep each to a few short lines.
const TIPS := {
	"egg": ["Choose an egg", "Your egg becomes your creature's [b]body[/b] (its core) and gives it one [color=#f5b942]quirk[/color] for the whole run.\nOver the run you will grow parts onto this body: a head, legs, a tail and a back."],
	"day": ["A day out", "Each day you get [b]4 moves[/b] on this map. Click a glowing place next to you to look at it.\n[b]Hunting[/b] is how you get parts: every part you [b]cut off[/b] a creature is yours to keep.\nAt night you fight another player's creature. Press [b]Space[/b] when you are ready. [b]H[/b] opens Help any time."],
	"place": ["Looking at a place", "A hunt is a fight on its own. Your creature fights by itself; you choose where its hits go with [b]Aim your hits at[/b].\nEvery part you cut off is yours. A part you already wear [b]grows[/b] instead (it levels up and gets stronger)."],
	"battle": ["The fight", "Bars over each part show its [b]part health[/b]: at zero the part is cut off and stops working.\nThe little counters are the [color=#ff7b7b]Blood[/color], [color=#a6d854]Toxin[/color] and [color=#ffe04d]Charge[/color] each socket holds. Too much and it [b]spills[/b], hurting its owner.\n[b]1[/b] / [b]3[/b] change the speed, [b]Esc[/b] skips to the result."],
	"offer": ["Keep a part", "Choose the part to keep. It goes straight onto a free socket where it can grow, or into your [b]reserve[/b] if that socket is taken.\nYou can move parts around any time in [b]Your creature[/b] (C)."],
	"builder": ["Your creature", "Click a ring to pick a socket, then a part from your reserve to put it on.\n[b]Feeding:[/b] some parts [i]make[/i] Blood, Toxin or Charge, others [i]eat[/i] it to use their ability. A part can only eat from its own socket and sockets it [b]touches[/b] (the dashed lines).\n[b]Strains:[/b] parts of one archetype (Bleed, Venom, Storm, Bulwark, Endure, Swarm) that touch each other give a bonus at 3 and a bigger one at 5. The panel on the right shows them."],
	"night": ["Tonight's rival", "Another player's saved creature from the same night. Look at its parts: aim at the one that feeds the most, or the one you fear.\nWin or lose, the run goes on. Three lost nights end it."],
	"nurse": ["Nursing", "Nursing gives a part +1 growth for food. At 2 growth a part reaches level 2, at 5 level 3: everything it makes and does is stronger.\nParts also grow by themselves when they are fed well in a fight."],
	"splice": ["Splicing", "Fuse two parts into one: the hybrid keeps the [b]first[/b] part's body (where it grows, its stats, its look) and the [b]second[/b] part's ability, and has both kingdoms' traits."],
	"genome": ["The genome", "Absorbing a part into the genome removes it as a part, but its ability keeps working from the core at half pace, where nothing can cut it off. Genes also count toward the strain that runs through your core."],
	"habitat": ["Metamorphosis", "Your creature grows into its next life stage: a bigger body and new sockets. Choose where it lives now: the habitat changes your fights and what you find on the map."],
}


## Shows the tip for key over parent once (the first time ever). Returns true if it showed.
static func tip(parent: Control, key: String) -> bool:
	if not enabled or seen(key) or not TIPS.has(key):
		return false
	_seen[key] = true
	_save()
	if is_instance_valid(_box):
		_box.queue_free()
	var t: Array = TIPS[key]
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Kit.tooltip())
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.custom_minimum_size = Vector2(640, 0)
	var v := UI.vbox(10)
	panel.add_child(v)
	var head := UI.hbox(10)
	head.add_child(Icons.rect("seed", 30, UI.GOLD))
	head.add_child(UI.strong(t[0], 26, UI.CREAM))
	v.add_child(head)
	var body := UI.rich(t[1], 19, UI.TEXT)
	body.custom_minimum_size = Vector2(600, 0)
	v.add_child(body)
	var row := UI.hbox(12)
	row.add_child(UI.spacer())
	var off := UI.button("No more tips", false, 16)
	off.pressed.connect(func() -> void:
		hide_all()
		panel.queue_free())
	row.add_child(off)
	var ok := UI.button("Got it", true, 18)
	ok.custom_minimum_size = Vector2(140, 44)
	ok.pressed.connect(func() -> void: panel.queue_free())
	row.add_child(ok)
	v.add_child(row)
	parent.add_child(panel)
	panel.reset_size()
	panel.position = Vector2((1920.0 - panel.size.x) / 2.0, 1080.0 - panel.size.y - 130.0)
	_box = panel
	return true


## True while a tip is on screen (keys like Space should close it first).
static func showing() -> bool:
	return is_instance_valid(_box) and _box.is_inside_tree()


static func close() -> void:
	if showing():
		_box.queue_free()


# ---------- Help ----------

const HELP := [
	["The run", [
		["Days and nights", "A run is 10 days. By day you travel the map and work on your creature; each night it fights another player's creature. Three lost nights end the run."],
		["Moves", "Every step on the day's map costs one move; you get 4 a day."],
		["Food", "Pays for what you do at your den: mending, nursing, splicing, the rival's remains, traders. You earn it from fights."],
		["Life stages", "Hatchling, Juvenile, Adult, Apex. Each new stage opens more sockets and gene slots; every part comes loose so you can rearrange freely."],
	]],
	["Your creature", [
		["Sockets", "Head, core (the body), front legs, hind legs, tail and back. A part only grows where that organ belongs; legs fit either pair."],
		["Reserve", "Parts you own that are not attached. Attach them in Your creature (C)."],
		["Grafts", "Once your parts have grown in, you can only change a few sockets before each fight."],
		["Levels", "Parts grow: level 2 at 2 growth, level 3 at 5. Everything a part makes and does gets stronger."],
		["Splice", "Fuse two parts: the first one's body and stats, the second one's ability."],
		["Genome", "An absorbed part's ability runs from the core at half pace and cannot be cut off."],
		["Apex", "At the last stage one part becomes your apex part: its ability fires twice."],
	]],
	["Stats", [
		["Health", "When it reaches zero you lose. At the end of a fight, more health left (as a share) wins."],
		["Attack", "Damage of each hit, before armor."],
		["Attacks a second", "How often your creature strikes."],
		["Armor", "Takes this much off every hit (a hit always does at least a quarter). Also holds back a Bleed stack per point."],
		["Dodge", "Chance that an enemy hit misses."],
		["Crit", "Chance that a hit does double damage."],
		["Part health", "How much wounding an outer part takes before it is cut off. A cut-off part stops working; Cold-blood parts grow back after 4 seconds."],
		["Socket holds", "How much Blood, Toxin or Charge each socket can store before it spills."],
	]],
	["Feeding", [
		["Blood, Toxin, Charge", "The three fluids. Some parts make them, others eat them to use their ability."],
		["Touching sockets", "A part eats only from its own socket and the sockets it touches: the core touches everything; each outer socket touches its two neighbours."],
		["Spills", "A fluid that is made but not eaten fills its socket and spills, hurting its owner. Machine sockets vent harmlessly instead."],
		["Starved", "An eater with nothing to eat in reach never uses its ability."],
	]],
	["Archetypes and strains", [
		["Archetypes", "Every part belongs to one or two archetypes, as a maker (it produces the thing) or a payoff (it gets stronger with it): Bleed, Venom, Storm, Bulwark, Endure, Swarm."],
		["Strains", "Parts of one archetype that touch each other form a strain. 3 in a strain give a bonus, 5 a bigger one, and every bonus adds health. Genes join the strain that runs through the core."],
		["Bleed", "Stacks on the enemy; each costs 1 health a second. Healing clears it; armor holds it back."],
		["Venom", "Toxin put into the enemy's core spills and hurts it. Rot cuts its healing."],
		["Storm", "Charge powers stuns and armor-piercing hits; Shock makes Charge in the enemy's core hurt."],
		["Bulwark", "Armor, thorns and tough parts. Strong against many small hits."],
		["Endure", "Healing, regrowth and eating Toxin. Outlasts Bleed."],
		["Swarm", "Speed and dodging: many fast hits."],
	]],
	["Kingdoms", [
		["Beast", "Rend: your hits wound enemy parts harder for each Beast part you have."],
		["Cold-blood", "Regrowth: grows back 4 seconds after it is cut off."],
		["Sea", "Bladder: its socket holds twice as much."],
		["Bug", "Shell: wounds to it are cut to 70%."],
		["Machine", "Vents: its socket never spills."],
		["Fungus", "Mycelium: touches every socket, not only its neighbours."],
		["Plant", "Seed: as a gene it runs at full pace."],
	]],
]


## Opens the Help window over parent. Returns its box (close it with W.close).
static func help(parent: Control) -> VBoxContainer:
	var win := W.window(parent, "Help", 1100.0)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1040, 640)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	win.add_child(scroll)
	var v := UI.vbox(6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	for section: Array in HELP:
		v.add_child(UI.spacer(false, Vector2(0, 6)))
		v.add_child(UI.strong(section[0], 24, UI.GOLD))
		for entry: Array in section[1]:
			var row := UI.hbox(16)
			var term := UI.strong(entry[0], 18, UI.CREAM)
			term.custom_minimum_size = Vector2(210, 0)
			term.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			row.add_child(term)
			var text := UI.wrap(entry[1], 17, UI.TEXT)
			text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(text)
			v.add_child(row)
	var close_b := UI.button("Close  [Esc]", true, 20)
	close_b.custom_minimum_size = Vector2(0, 52)
	close_b.pressed.connect(func() -> void: W.close(win))
	win.add_child(close_b)
	return win
