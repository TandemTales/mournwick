extends RefCounted

const Roads = preload("res://code/roads.gd")

# Book order also defines the bit order in the save file.
const REGIONS = [
	["Widow’s Reach", "The Salt Road", "The Toll Keep", "Gallows Sound", "The Ferryman", "mere", "ferryman", "548da4", "ffb16b"],
	["The Briar Court", "The Orchard Wall", "The Wolf Run", "A Canopy of Thorns", "The Last Hart", "orchard", "hart", "839c89", "ffa482"],
	["The Sunken Archive", "The Stacks", "Ink Channels", "The Sluice", "Mother of Eels", "archive", "siren", "559d9f", "80fbe0"],
	["The Saintworks", "The Great Flue", "The Chain Foundry", "Nine Furnaces", "The Wax Giant", "forge", "giant", "ba7860", "ffaf54"],
	["The Painted Nave", "Aisle of Glass", "A Choir in Flight", "The Rose Window", "Seraph of Glass", "nave", "seraph", "9782aa", "ffb5b4"],
	["The Clock Garden", "The Pendulum", "The Escapement", "The Thirteenth Hour", "The Astronomer", "clock", "orrery", "998677", "ffd586"],
	["The Pale Ascent", "The High Aqueduct", "The Weather Vanes", "A Stair of Wings", "Queen of Crows", "winter", "queen", "8ca9c6", "afe5ff"],
	["Crown of the Lake", "The Red Wake", "The Names of the Dead", "The Last Rope", "The Regent", "eclipse", "regent", "a76a78", "ff9261"],
]
const NUMERALS = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"]
const PANORAMAS = {
	1:"toll",2:"sound",3:"quay",
	5:"wold",6:"canopy",7:"heartwood",
	9:"channels",10:"sluice",11:"pool",
	13:"foundry",14:"smelters",15:"wax",
	17:"choir",18:"rose",19:"halo",
	21:"escapement",22:"thirteen",23:"orrery_hall",
	25:"vanes",26:"wings_stair",27:"roost",
	28:"wake",29:"names",30:"rope"
}

static func backdrop(index: int) -> String:
	return PANORAMAS.get(index,REGIONS[index/4][5])

const LETTER_TITLES = [
	"To the keeper of the ferry", "To the gardener", "To the keeper of names",
	"To my apprentice", "To the choir", "To the maker of hours",
	"To the birds", "To my sister"
]
const LETTERS = [
	"The boy paid for a return crossing. He has a way of counting his coins twice. Keep a seat for him, will you?\n\n— Iria, on the day of the flood",
	"Your trees are growing under the water. I watched a bee go into a pear blossom. It came out eight times.\n\n— Sen",
	"At the stroke of midnight I go back to the ferry. Today I had the wit to carve my name into its rail. When I woke, the whole boat was covered in names.\n\n— Sen",
	"The Regent wants a bell that can hold a minute still. I have given him one. Pray he understands which minute he is buying.\n\n— Olan, founder",
	"He says we shall sing the same note until the city is rebuilt. I can hear a boy in the stalls humming a different tune. Thank heaven.\n\n— The alto",
	"Every time the bell rings I lose a little of my sister’s face. Today I remembered her laugh. Can you make a clock that keeps that?\n\n— Sen",
	"I tied a ribbon to the tallest branch. Follow it down through the water. Find the girl with the red cape and give her this letter.\n\n— Sen",
	"Iria, I lied. I never did learn to swim. You sat on the bank for a whole summer and I was too proud to ask. I would like another lesson.\n\n— Sen"
]
const OPENING = [
	"On the night the lake broke its banks, the Regent rang the great bell.",
	"Mournwick sank. Inside its walls, the last minute before the flood began again.",
	"Seven years later, a letter floated to the shore. The ink was still wet.",
	"“Iria. When you hear the bell, pull the rope the other way.”\n\n— Sen, your little brother"
]
const KEEPSAKES=["token","blossom","ledger","imprint","choristers","snowglass","thread","bellrope"]
const PARTING = [
	"The Ferryman presses a return token\ninto your palm. It still holds the\nwarmth of a boy’s hand.",
	"Where the hart falls, a path of white pear blossoms opens through the thorn.",
	"A ledger floats to the surface. Your brother’s name fills seven years of pages.",
	"The founder’s seal is still soft. Inside it, a fingernail has traced the shape of the bell.",
	"The singers take a breath. Somewhere above them, a boy whistles the next note.",
	"The minute hand slips past twelve.\nFor the first time in seven years,\na snowflake reaches the ground.",
	"The birds fly out across the lake. A single red thread leads up into the tower.",
	"The Regent lets go of the rope. You take it in both hands and pull."
]
const VERSES = [
	"“A fare for every crossing.”", "“Leave the sleeping ground alone.”", "“I keep what the water takes.”",
	"“I cast the bell. It cast me back.”", "“You are a little out of tune.”",
	"“One more minute. Just one.”", "“There is nothing for you up there.”", "“I gave them all the time I had.”"
]

static func ending(whole: bool) -> Array:
	var lines = ["The bell sounds once, backwards.\nEvery door in Mournwick opens at the same time.",
		"All through the city, people breathe out.\nThe lake draws back from the steps."]
	if whole:
		lines.append("Eight letters in your satchel. Eight names the bell could not take.\nOn the last step, a boy is sitting with his shoes in his hands.")
		lines.append("By the end of that summer, Sen could swim all the way to the ferry.")
	else:
		lines.append("The last ferry is empty. As it touches the shore,\nyou hear a familiar whistle from the crowd.")
		lines.append("Somewhere in the waking city, the rest of the letters are waiting.")
	return lines

static func title(index: int) -> String:
	return REGIONS[index / 4][index % 4 + 1]

# The spine is [width, elevation, preceding gap, encounters, optional material].
# Object positions are percentages along a span. A second number is height above it.
# The side paths use absolute coordinates [left, elevation, width, contents, material].
static func score(index: int) -> Dictionary:
	if index % 4 == 3:
		return {"road":[[1600,711,0,"","stone"]], "side":[], "cues":[]}
	var road = []
	var side = []
	var cues = []
	match index:
		0:
			road = [
				[1340,692,0,"light:8 light:62 hound:80"],
				[820,685,128,"light:11 lamp:18 sailor:70 thorns:31:76"],
				[500,568,100,"ember:22 crow:68:201","wood"],
				[940,696,150,"rest:18 light:23 hound:70 crow:86:185"],
				[410,595,162,"lamp:43","wood"],
				[420,488,133,"crow:68:154","fall"],
				[372,556,360,"ember:49","wood"],
				[1450,670,324,"sailor:24 light:56 hound:66 lamp:76 seal:92 thorns:46:82"]
			]
			side = [[3110,491,290,"ember:50"],[3480,387,285,"heart:50"]]
			cues = [[0,510,"move"],[510,1110,"attack"],[1110,1510,"jump"],
				[1510,1660,"aim"],[1660,1940,"thorn"],[2430,3070,"air"],[3250,3870,"rest"],[4080,4740,"dash"],[4780,5330,"leap"]]
		1:
			road = [
				[750,679,0,"light:12 lamp:64"],
				[365,542,130,"ember:47","ledge"],
				[1030,665,180,"sailor:34 light:57 hound:81"],
				[315,552,110,"lamp:56","ledge"],
				[320,454,138,"crow:73:200","ledge"],
				[980,690,155,"rest:20 thorns:57:112 light:82"],
				[360,601,316,"ember:40","fall"],
				[370,473,136,"lamp:64","fall"],
				[990,610,330,"sailor:24 sailor:68 gill:108 light:81 thorns:46:97"],
				[308,519,352,"","fall"],
				[342,481,277,"ember:56","wood"],
				[785,690,165,"seal:92 hound:27 crow:72:175"]
			]
			side = [[2335,422,340,"ember:31"],[1935,302,325,"letter:35"],
				[3855,531,300,"heart:50"],[5809,451,390,"lamp:76"]]
			cues = [[150,790,"pulse"],[2350,2950,"letter"],[3490,3950,"thorn"]]
		2:
			road = [
				[1060,678,0,"light:13 crow:54:218 lamp:77"],
				[500,645,550,"ember:29 light:74 thorns:51:75","wood"],
				[440,541,135,"sailor:74 gill:128","wood"],
				[755,660,244,"light:13 hound:43 lamp:80"],
				[480,565,545,"rest:40"],
				[350,432,135,"crow:40:160","fall"],
				[400,537,320,"lamp:62","fall"],
				[408,583,392,"","wood"],
				[1220,680,630,"hound:22 sailor:56 light:68 heart:80 seal:92 thorns:39:85"]
			]
			side = [[2700,391,260,"ember:54"],[3005,290,280,"heart:55"]]
			cues = [[400,1540,"hook"],[2840,3800,"hook2"],[7240,8060,"boss"]]
		_:
			road = later(index)
			var detail = extras(index)
			side = detail.get("side", [])
			cues = detail.get("cues", [])
	return {"road":road, "side":side, "cues":cues}

static func later(index: int) -> Array:
	match index:
		4:
			return [
				[1130,672,0,"light:11 spider:69 lamp:85"],
				[475,565,176,"moth:73:174","wood"],
				[325,444,139,"ember:36","fall"],
				[620,552,296,"spider:76 thorns:35:95"],
				[385,656,190,"lamp:31","fall"],
				[980,705,219,"rest:14 light:27 hound:69 thorns:83:94 moth:42:166"],
				[371,594,119,"ember:52","fall"],
				[321,472,110,"","fall"],
				[580,557,180,"moth:35:178 lamp:67","wood"],
				[802,687,343,"spider:33 spider:73 thorns:52:96"],
				[349,566,327,"","fall"],
				[316,486,342,"ember:44","fall"],
				[938,612,115,"light:16 cantor:62 seal:91 hound:36"]
			]
		5:
			return [
				[1030,691,0,"light:11 hound:65 lamp:85"],
				[920,612,171,"thorns:32:90 hound:76 seal:91"],
				[360,504,104,"ember:37","wood"],
				[885,634,328,"cantor:55 light:82 thorns:29:107"],
				[434,529,157,"lamp:33","wood"],
				[795,650,168,"rest:18 hound:78 moth:54:151"],
				[400,538,138,"","fall"],
				[340,431,127,"moth:82:185","ledge"],
				[365,520,207,"lamp:35","fall"],
				[337,584,358,"","fall"],
				[712,656,388,"thorns:51:126","wood"],
				[1350,665,550,"hound:22 light:50 spider:72 seal:94 thorns:43:109 cantor:60"]
			]
		6:
			return [
				[920,690,0,"light:20 lamp:61"],
				[470,618,565,"ember:44 thorns:72:92","wood"],
				[404,503,145,"","fall"],
				[663,574,182,"spider:70 thorns:33:105"],
				[361,658,170,"lamp:50","fall"],
				[773,690,213,"rest:15 light:35 moth:64:162 thorns:48:94"],
				[427,655,627,"ember:42","wood"],
				[355,524,126,"","fall"],
				[459,430,137,"lamp:57","fall"],
				[324,543,208,"","fall"],
				[320,571,368,"","fall"],
				[364,473,314,"ember:43","wood"],
				[320,547,555,"","fall"],
				[1132,674,364,"cantor:54 light:71 heart:79 hound:26 thorns:66:88"]
			]
	return Roads.road(index)

static func extras(index: int) -> Dictionary:
	match index:
		4: return {"side":[[1660,320,248,"heart:50"],[5773,335,248,"ember:41"]],"cues":[[0,850,"spider"],[1090,2060,"fall"]]}
		5: return {"side":[[1900,378,282,"ember:56"],[1440,264,306,"letter:50"],[5886,337,242,"heart:46"]],"cues":[[410,1390,"reflect"],[2090,2740,"letter"]]}
		6: return {"side":[[2760,365,267,"heart:42"]],"cues":[[0,1080,"chase"],[1680,2590,"fall"]]}
	return Roads.extras(index)



