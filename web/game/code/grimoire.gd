extends RefCounted

# The spell list is also the stable order of the equipped spell in saves.
enum { WISP, MEND, WARD, STARS, WINTER, ROSE }
const LEVELS = [0, 20, 80, 160, 270, 410, 580, 780, 1010, 1270]
const SPELLS = [
	{"title":"Wicklight", "cost":12, "level":1, "ink":"90d5ff",
	 "text":"Send a wisp after the nearest foe. It deals 4 damage and can turn in flight."},
	{"title":"Mend", "cost":30, "level":2, "ink":"99f7be",
	 "text":"Restore two hearts. The spell spends no mana if you are already well."},
	{"title":"Glass Ward", "cost":22, "level":4, "ink":"e6bdff",
	 "text":"For eight seconds, a glass shell turns aside one blow. It cannot save you from a fall."},
	{"title":"Starfall", "cost":36, "level":7, "ink":"ffcf7a",
	 "text":"Call down a star on each foe within half a screen. Each star deals 9 damage."},
	{"title":"Winterbind", "cost":20, "fonts":1, "ink":"98fff6",
	 "text":"Scatter nearby shots and deal 3 damage in a ring of frost. Lesser foes freeze for three seconds."},
	{"title":"Bloodrose", "cost":28, "fonts":4, "ink":"ff90a1",
	 "text":"Deal 6 damage to every nearby foe. Recover one heart per foe struck, up to two."}
]
var xp = 0
var secrets = 0
var selected = WISP
var mana = 36.0
var cooldown = 0.0
var ward = 0.0
var notice = ""
var notice_time = 0.0
var mana_bonus = 0
var gain = 0
var gain_time = 0.0
var feedback = ""
var feedback_time = 0.0
var earning = true

func restore(data):
	xp = data.xp
	secrets = data.secrets
	selected = data.spell if learned(data.spell) else WISP
	mana = capacity()

func level() -> int:
	var n = 1
	while n < LEVELS.size() and xp >= LEVELS[n]:
		n += 1
	return n

func fonts() -> int:
	var count = 0
	for i in 8:
		count += (secrets >> i) & 1
	return count

func echoes() -> int:
	var count = 0
	for i in range(8,24):
		count += (secrets >> i) & 1
	return count

func capacity() -> int:
	return 36 + 4 * (level() - 1) + 3 * fonts()

func learned(id: int) -> bool:
	if id < 0 or id >= SPELLS.size():
		return false
	var entry = SPELLS[id]
	return level() >= entry.get("level", 1) and fonts() >= entry.get("fonts", 0)

func requirement(id: int) -> String:
	var entry = SPELLS[id]
	if entry.has("level"):
		return "Level %d" % entry.level
	return "1 hidden font" if entry.fonts == 1 else "%d hidden fonts" % entry.fonts

func recover(amount: float):
	mana = minf(capacity(), mana + amount)

func tick(dt: float):
	cooldown = maxf(0, cooldown - dt)
	ward = maxf(0, ward - dt)
	notice_time -= dt
	feedback_time -= dt
	gain_time -= dt
	if cooldown <= 0:
		recover(dt * (2.5 if level() == LEVELS.size() else 1.5))

func award(w, amount: int, font = false):
	if not earning or (font and secrets & (1 << w.chapter)):
		return
	var old_level = level()
	var old_fonts = fonts()
	var old_capacity = capacity()
	if font:
		secrets |= 1 << w.chapter
	xp += amount
	gain = amount + (gain if gain_time > 0 else 0)
	gain_time = 1.25
	recover(4)
	if not font and old_level == level():
		return
	mana = capacity()
	mana_bonus = capacity() - old_capacity
	var lines = []
	if font:
		lines.append("Hidden font   %d / 8" % fonts())
	if old_level < level():
		lines.append("Level %d" % level())
	var new_spells = []
	for entry in SPELLS:
		var rank = entry.get("level", 0)
		var count = entry.get("fonts", 0)
		if (old_level < rank and rank <= level()) or (old_fonts < count and count <= fonts()):
			new_spells.append(entry.title)
	if not new_spells.is_empty():
		lines.append("Learned " + " & ".join(new_spells))
	notice = "    ·    ".join(lines)
	notice_time = 4.0
	w.sound("letter" if font else "votive2")
	w.wave(w.center(), w.GOLD, 160, 0.65)
	w.messages.append(["save"])

func inform(w, words: String):
	feedback = words
	feedback_time = 1.5
	w.sound("empty")

func cycle(w):
	for step in SPELLS.size():
		var id = (selected + step + 1) % SPELLS.size()
		if not learned(id):
			continue
		if id == selected:
			inform(w, "Learn Mend at level 2")
			return
		selected = id
		feedback_time = 0
		w.sound("hover")
		return

func block(w) -> bool:
	if ward <= 0:
		return false
	ward = 0
	w.inv = 0.8
	w.sound("glass")
	w.wave(w.center(), Color(SPELLS[WARD].ink), 147)
	w.spray(w.center(), Color(SPELLS[WARD].ink), 36, 310)
	return true

static func vulnerable(a):
	return a.hp > 0 and (a.kind != "gill" or a.state == "leap")

static func target(w, origin: Vector2, distance: float) -> Vector2:
	var point = Vector2.INF
	if w.arena and w.boss.hp > 0 and w.boss.state not in ["enter","change","veil"]:
		if origin.distance_to(w.boss.p) <= distance:
			point = w.boss.p
	for a in w.actors:
		if not vulnerable(a):
			continue
		var pos = w.point_of(a)
		if origin.distance_to(pos) < distance:
			distance = origin.distance_to(pos)
			point = pos
	return point

func cast(w):
	if not learned(selected) or cooldown > 0 or (w.arena and w.boss.hp <= 0):
		return
	var entry = SPELLS[selected]
	if w.arena and selected in [WISP, STARS, ROSE] and w.boss.state in ["enter","change","veil"]:
		inform(w, "Guardian protected")
		return
	if mana < entry.cost:
		inform(w, "Need %d mana" % entry.cost)
		return
	if selected == MEND and w.hp >= w.max_hp:
		inform(w, "Hearts full")
		return
	if selected == WARD and ward > 0:
		inform(w, "Already protected")
		return
	var at = w.center()
	var tint = Color(entry.ink)
	var radius = 820 if selected == STARS else 410
	if selected in [STARS, ROSE] and target(w, at, radius) == Vector2.INF:
		inform(w, "No foe in reach")
		return
	mana -= entry.cost
	cooldown = 0.55 if selected == WISP else 1.15
	feedback_time = 0
	w.wave(at, tint, 94, 0.32)
	w.spray(at, tint, 27, 236, Vector2.UP * 112, 0.5)
	match selected:
		WISP:
			var aim = target(w, at, 930)
			var dir = at.direction_to(aim) if aim != Vector2.INF else Vector2(w.face, 0)
			w.missile(at, dir * 810, 16, "wisp", 0, 0, 1.35)
			w.shots.back().friendly = true
			w.sound("draw")
		MEND:
			w.hp = mini(w.hp + 2, w.max_hp)
			w.sound("heal")
			w.wave(at, tint, 82, 0.78, "mend")
		WARD:
			ward = 8.0
			w.sound("prism")
		STARS, WINTER, ROSE:
			_burst(w, at, radius, tint)

func _burst(w, at: Vector2, radius: float, tint: Color):
	var amount = {STARS:9, WINTER:3, ROSE:6}[selected]
	var hits = 0
	if selected == WINTER:
		for s in w.shots:
			if not s.friendly and s.kind != "pillar" and at.distance_to(s.p) <= radius:
				s.life = 0
	if selected != STARS:
		w.wave(at, tint, radius, 0.53, "frost" if selected == WINTER else "bloom")
	w.sound({STARS:"thunder", WINTER:"prism", ROSE:"blaze"}[selected])
	for a in w.actors:
		var point = w.point_of(a)
		if not vulnerable(a) or at.distance_to(point) > radius:
			continue
		w._smite(a, amount, true, true)
		if selected == WINTER:
			a.stun = 3.0
		if selected == STARS:
			w.wave(point, tint, 64, 0.44, "star")
		hits += 1
	if w.arena and target(w, at, radius) != Vector2.INF:
		w._boss_hit(amount, true, true)
		if selected == STARS:
			w.wave(w.boss.p, tint, 96, 0.44, "star")
		hits += 1
	if selected == ROSE:
		w.hp = mini(w.max_hp, w.hp + mini(2, hits))
