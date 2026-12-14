extends RefCounted

# Physical keyboard and standardized joypad buttons. Menu controls stay
# independent so the player can always back out of a binding change.
const ACTIONS=["left","right","up","down","jump","attack","dash","pulse","retry","pause","cast","cycle"]
const LABELS=["Move left","Move right","Aim up / Enter arch","Aim down","Jump","Strike","Dash","Peal","Return to bell","Pause","Cast spell","Next spell"]
const COLUMNS=["Key","Alternate","Extra","Button","Alternate"]
const BUTTONS=["A","B","X","Y","View","Guide","Menu","LS","RS","LB","RB","D-pad up","D-pad down","D-pad left","D-pad right","Share","Paddle 1","Paddle 2","Paddle 3","Paddle 4","Touchpad"]
const DEFAULT=[
	[KEY_A,KEY_LEFT,-1,JOY_BUTTON_DPAD_LEFT,-1],
	[KEY_D,KEY_RIGHT,-1,JOY_BUTTON_DPAD_RIGHT,-1],
	[KEY_W,KEY_UP,-1,JOY_BUTTON_DPAD_UP,-1],
	[KEY_S,KEY_DOWN,-1,JOY_BUTTON_DPAD_DOWN,-1],
	[KEY_SPACE,KEY_Z,-1,JOY_BUTTON_A,-1],
	[KEY_J,-1,-1,JOY_BUTTON_X,-1],
	[KEY_SHIFT,KEY_C,KEY_K,JOY_BUTTON_B,JOY_BUTTON_RIGHT_SHOULDER],
	[KEY_V,KEY_L,-1,JOY_BUTTON_Y,-1],
	[KEY_R,-1,-1,JOY_BUTTON_BACK,-1],
	[KEY_P,-1,-1,JOY_BUTTON_START,-1],
	[KEY_F,-1,-1,JOY_BUTTON_LEFT_SHOULDER,-1],
	[KEY_Q,-1,-1,JOY_BUTTON_RIGHT_STICK,-1]
]
const FORBIDDEN=[KEY_ESCAPE,KEY_F11,KEY_F2,KEY_F3,KEY_ENTER,KEY_KP_ENTER,KEY_META,KEY_ALT,KEY_TAB,KEY_UNKNOWN]
var codes=DEFAULT.duplicate(true)
var keyboard={}
var buttons={}

func _init():
	reindex()

func reindex():
	keyboard.clear()
	buttons.clear()
	for i in codes.size():
		for j in COLUMNS.size():
			var code=codes[i][j]
			if code<0:
				continue
			if j<3:
				keyboard[code]=ACTIONS[i]
			else:
				buttons[code]=ACTIONS[i]

func store(cfg: ConfigFile):
	for i in ACTIONS.size():
		cfg.set_value("bindings",ACTIONS[i],codes[i])

func read(cfg: ConfigFile):
	var next=[]
	var assigned=[{},{}]
	for i in ACTIONS.size():
		var row=cfg.get_value("bindings",ACTIONS[i],DEFAULT[i])
		# A custom mapping from before spellcasting may already use F or LB.
		if i>=10 and not cfg.has_section_key("bindings",ACTIONS[i]):
			row=DEFAULT[i].duplicate()
			for j in [0,3]:
				var used=assigned[0 if j==0 else 1]
				if not used.has(row[j]):
					continue
				var choices=range(KEY_A,KEY_Z+1) if j==0 else range(JOY_BUTTON_MAX)
				for code in choices:
					if allowed(j,code) and not used.has(code):
						row[j]=code
						break
		if not row is Array or row.size()!=COLUMNS.size():
			return
		for j in COLUMNS.size():
			var k=row[j]
			if typeof(k)!=TYPE_INT or k< -1 or k>=0x1000000:
				return
			if k==-1:
				if j==0 or j==3:
					return
				continue
			var group=0 if j<3 else 1
			if not allowed(j,k) or assigned[group].has(k):
				return
			assigned[group][k]=true
		next.append(row.duplicate())
	# Profiles store even the old defaults. Retire keyboard X without
	# disturbing other actions, custom strikes or the controller buttons.
	var strike=next[ACTIONS.find("attack")]
	for j in 3:
		if strike[j]==KEY_X:
			strike[j]=-1
	if strike[0]==-1:
		for j in [1,2]:
			if strike[j]!=-1:
				strike[0]=strike[j]
				strike[j]=-1
				break
		if strike[0]==-1:
			for key in [KEY_J]+range(KEY_A,KEY_Z+1)+range(KEY_0,KEY_9+1):
				if not assigned[0].has(key):
					strike[0]=key
					break
	codes=next
	reindex()

func defaults():
	codes=DEFAULT.duplicate(true)
	reindex()

func allowed(column: int,id: int) -> bool:
	return (id>0 and id not in FORBIDDEN) if column<3 else (id>=0 and id!=JOY_BUTTON_GUIDE and id<JOY_BUTTON_MAX)

func assign(row: int,column: int,id: int) -> String:
	var old=codes[row][column]
	var pad=column>=3
	if id==-1 and column not in [0,3]:
		codes[row][column]=-1
		reindex()
		return ""
	if not allowed(column,id):
		return "That input is reserved. Choose another."
	var map=buttons if pad else keyboard
	if not pad and ((ACTIONS[row]=="attack" and id==KEY_X) or (old==KEY_X and map.get(id)=="attack")):
		return "Choose a different key for Strike."
	if map.has(id):
		var previous=ACTIONS.find(map[id])
		for j in (range(3,5) if pad else range(3)):
			if codes[previous][j]==id:
				if old<0 and j in [0,3]:
					return "Used by "+LABELS[previous]+". Choose another or swap primary controls."
				codes[previous][j]=old
				break
	codes[row][column]=id
	reindex()
	return ""

func text(row: int,column: int) -> String:
	var code=codes[row][column]
	if code==-1:
		return "—"
	if column>=3:
		return BUTTONS[code] if code<BUTTONS.size() else "Button "+str(code)
	return OS.get_keycode_string(code)

func active(row: int,device: int) -> bool:
	for j in COLUMNS.size():
		var code=codes[row][j]
		if code<0:
			continue
		if j<3:
			if Input.is_physical_key_pressed(code) or (code in [KEY_CTRL,KEY_SHIFT] and Input.is_key_pressed(code)):
				return true
		elif device>=0 and Input.is_joy_button_pressed(device,code):
			return true
	return false

func button_name(row: int,pad: bool) -> String:
	return text(row,3 if pad else 0)

func list(row: int,pad: bool) -> String:
	var names=[]
	for j in (range(3,5) if pad else range(3)):
		if codes[row][j]>=0:
			names.append(text(row,j))
	return " / ".join(names)

