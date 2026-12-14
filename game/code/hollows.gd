extends RefCounted

# Each rune is fixed to a safe, stationary perch on a district's first route.
# Negative IDs count from the end of the combined road and side platforms.
const RUNES = [[0, 0.36], [-2, 0.85], [7, 0.78], [-2, 0.19],
	[2, 0.24], [6, 0.8], [1, 0.74], [6, 0.65]]
const FRUIT_HEIGHT = 258.0
const TURN = 3.0
const NAMES = ["The Candle Crypt", "The Pear Bower", "The Ink Well", "The Casting Pit",
	"The Quiet Choir", "The Missing Hour", "The Feather Loft", "The First Bell",
	"The Fare Box", "Under the Trellis", "The Dry Shelf", "The Mould Room",
	"The Alto’s Gallery", "The Spring House", "The Empty Nest", "The Seamstress",
	"Low Water", "The Root Cellar", "The Floodgate", "The Cooling Floor",
	"The Organ Loft", "The Second Hand", "The Snow Blind", "The Bell Within"]
const VERSES = [
	"A candle burns here for every boat that came back empty.",
	"Sen’s initials have grown a little taller in the bark.",
	"In the margin, a small boat sails against the ink.",
	"Someone has cast a bell the size of a thimble.",
	"An empty pew. Two little shoes, keeping time.",
	"One tooth of the great wheel is made of ice.",
	"A red thread knots the flight feathers together.",
	"Under the bronze, two handprints. One fits yours.",
	"Two coins lie face to face. Both bear the date of the flood.",
	"A gardener has tied the vines into the shape of a ladder.",
	"Here, at least, the ink on Sen’s name is dry.",
	"A little wax bird bears the marks of his thumbs.",
	"Scratched into the rail are the words to a forbidden verse.",
	"The spring unwinds. A wooden boy bows to a wooden girl.",
	"Eight white eggs. From one comes the sound of the sea.",
	"Someone has let down the hem of your old red coat.",
	"A line on the wall marks the height of the lake before the city.",
	"On a bed of straw, the last pear of summer is still warm.",
	"One sluice was left open. A child could have slipped through.",
	"A trail of small bare feet crosses the cold ash.",
	"One pipe sings on its own whenever the lake breathes in.",
	"A second hand ticks here. Somewhere above, a minute passes.",
	"A red thread runs out into the snow and doubles back.",
	"Inside the great bell, a smaller one rings for the living."
]
# These short detours use the same physics as the road. A second arch
# beyond the font lets the player return without retracing a one-way jump.
const PATHS = [
	[[550,710,0,"light:12"],[344,600,110,"","wood"],[560,492,120,"font:38"]],
	[[510,710,0,""],[315,604,123,"","fall"],[336,481,134,"","fall"],[551,589,185,"font:38"]],
	[[520,681,0,""],[405,612,136,"","lift"],[668,675,164,"tide:47:136"],[556,551,128,"font:38"]],
	[[555,682,0,""],[410,570,118,"","grate"],[842,652,172,"jet:28:112 jet:72:112"],[378,536,116,"","fall"],[570,431,117,"font:38"]],
	[[533,698,0,""],[1350,625,155,"bell:18:140 bell:47:276 bell:76:176 vow:93"],[567,517,143,"font:38"]],
	[[558,690,0,""],[368,604,185,"","rail"],[790,656,168,"weight:50:153"],[405,561,147,"","lift"],[545,620,154,"font:38"]],
	[[578,663,0,""],[610,678,570,"bolt:62:96"],[375,565,115,"","fall"],[352,447,128,"","ledge"],[539,552,182,"font:38"]],
	[[554,683,0,""],[383,574,125,"","fall"],[391,475,142,"","grate"],[720,610,551,"ray:52:102"],[405,507,135,"","fall"],[570,603,258,"font:38"]],
	# Chimes on the upper paths. The echoes restore only this route’s resources.
	[[530,681,0,""],[326,566,177,"","wood"],[641,656,342,"thorns:51:96"],[540,537,144,"echo:38"]],
	[[529,700,0,""],[321,581,141,"","fall"],[315,467,136,"","fall"],[349,532,382,"","fall"],[560,646,339,"echo:36"]],
	[[572,677,0,""],[406,587,153,"","lift"],[790,660,202,"tide:28:119 tide:70:119"],[310,566,345,"","fall"],[553,468,172,"echo:40"]],
	[[560,670,0,""],[708,584,340,"jet:43:108"],[356,481,165,"","grate"],[855,623,405,"weight:47:169"],[541,502,149,"echo:37"]],
	[[531,695,0,""],[402,574,147,"","ledge"],[1410,663,553,"bell:22:294 bell:49:146 bell:75:318 vow:93 ray:36:79"],[533,565,354,"echo:36"]],
	[[541,665,0,""],[395,590,184,"","rail"],[748,678,193,"saw:36:54 saw:73:49"],[335,551,133,"","fall"],[338,472,339,"","grate"],[528,579,385,"echo:38"]],
	[[577,688,0,""],[326,585,164,"","fall"],[347,493,318,"","ledge"],[708,624,568,"bolt:35:91 bolt:69:81"],[306,514,161,"","fall"],[564,604,382,"echo:38"]],
	[[562,680,0,""],[318,569,160,"","fall"],[826,653,385,"tide:32:109 jet:68:99"],[399,548,141,"","grate"],[703,631,583,"ray:48:89"],[554,520,315,"echo:38"]],
	# Fractured stones on the roads to the wardens.
	[[553,689,0,""],[431,604,556,"","wood"],[319,489,157,"","fall"],[532,625,384,"echo:38"]],
	[[546,681,0,""],[731,656,362,"thorns:34:89 thorns:71:91"],[318,535,139,"","fall"],[414,462,332,"","wood"],[561,599,581,"echo:39"]],
	[[527,676,0,""],[743,601,563,"tide:54:119"],[344,500,146,"","fall"],[398,577,205,"","rail"],[791,675,203,"tide:26:114 tide:74:108"],[554,558,148,"echo:38"]],
	[[572,693,0,""],[319,568,145,"","fall"],[318,455,151,"","fall"],[915,598,562,"jet:23:84 jet:51:84 jet:79:84"],[393,537,174,"","lift"],[531,588,161,"echo:38"]],
	[[539,664,0,""],[1294,614,347,"bell:22:161 bell:48:307 bell:77:176 vow:94"],[317,504,149,"","fall"],[833,617,572,"ray:32:87 ray:71:87"],[557,510,340,"echo:38"]],
	[[537,672,0,""],[732,635,379,"weight:48:167"],[353,549,185,"","rail"],[347,492,183,"","fall"],[948,631,582,"saw:23:51 weight:53:145 saw:80:53"],[554,525,354,"echo:38"]],
	[[576,679,0,""],[353,572,164,"","ledge"],[341,513,558,"","fall"],[342,449,284,"","ledge"],[762,573,574,"bolt:44:94"],[335,468,152,"","fall"],[554,584,363,"echo:38"]],
	[[579,690,0,""],[320,574,148,"","fall"],[322,478,327,"","fall"],[890,606,599,"weight:35:144 ray:72:87"],[336,511,347,"","grate"],[319,422,313,"","fall"],[754,543,581,"bolt:35:93 jet:69:101"],[551,638,384,"echo:38"]]
]

# Save bits 0–7 still belong to the original fonts. Each further row
# of eight corresponds to the same route across all districts.
const STONES = [[4,0.78],[6,0.78],[8,0.35],[6,0.56],[10,0.78],[11,0.79],[10,0.32],[15,0.74]]
const CHIME_HEIGHT = 171.0

static func rune(w) -> Vector2:
	var spec = RUNES[w.chapter]
	match w.index % 4:
		1: spec = [w.road_count, 0.68]
		2: spec = STONES[w.chapter]
	var pad = w.pads[spec[0]]
	return Vector2(pad.x + pad.w * spec[1], pad.y)

static func exits(w) -> Array:
	return [Vector2(152, w.pads[0].y), Vector2(w.width - 112, w.pads[-1].y)]

# Only the two sustained interactions need a timer. It belongs to this
# traversal and resets as soon as Iria moves or breaks the pose.
var elapsed = 0.0

func opens(w, dt: float, cast: bool, peal: bool) -> bool:
	var offset = w.p - w.rune
	var here = w.foot >= 0 and absf(offset.y) < 2 and absf(offset.x) < 82
	match w.index % 4:
		1:
			return here and w.aim.y < -0.9 and w.striking() and w._in_line(w.rune - Vector2(0,CHIME_HEIGHT),23,27)
		2:
			return w.foot < 0 and w.aim.y > 0.6 and w.striking() and w._in_line(w.rune,42,8)
	match w.chapter:
		0: # Kneel at the grave.
			elapsed = elapsed + dt if here and w.duck and w.v.x == 0 else 0.0
			return elapsed >= 0.85
		1: # Reach the fruit above the canopy.
			return w.foot < 0 and (w.center() - w.rune + Vector2(0, FRUIT_HEIGHT)).length() < 54
		2: # Illuminate the dark shelf with Wicklight.
			return here and cast and w.magic.selected == w.magic.WISP
		3: # Break the forge plate from above.
			return w.foot < 0 and w.aim.y > 0.6 and w.striking() and w._in_line(w.rune, 42, 8)
		4: # Sound a full peal at the pipes.
			return here and peal
		5: # Let the clock make a full turn undisturbed.
			var still = here and w.v.x == 0 and not w.duck and w.strike <= 0 and w.ringing <= 0 and not cast
			elapsed = elapsed + dt if still else 0.0
			return elapsed >= TURN
		6: # Drop through the loft onto the lower road.
			return w.drop > 0 and absf(offset.x) < 95 and w.p.y < w.rune.y
		7: # Dash back through the hanging cord.
			return here and w.dash > 0 and w.dash_face < 0 and absf(offset.x) < 18
	return false
