extends "res://code/brush.gd"

const LANDMARKS=[
	Vector2(238,856),Vector2(486,703),Vector2(868,842),Vector2(1292,736),
	Vector2(1101,514),Vector2(665,514),Vector2(300,397),Vector2(896,249)
]
const CAPTIONS=[
	["The bells along the shore still burn for those at sea.",
	"The high road once ran past the post office.",
	"Only the bells remember where the bridge stood."],
	["A wall of thorns grows around the sleeping court.",
	"Something runs beside you just beyond the trees.",
	"No one has ever seen how high the branches go."],
	["The lake turns the pages, one by one.",
	"Names come loose and swim between the shelves.",
	"The water has found a way inside."],
	["The foundry fires have burned for seven years.",
	"A chain draws the bronze up to the casting floor.",
	"Nine mouths feed a single flame."],
	["The morning comes in through a thousand panes.",
	"The choir has been holding its breath since midnight.",
	"The saints turn their faces to the light."],
	["The last clockmaker left the pendulum swinging.",
	"The machinery of a minute lies open to the sky.",
	"A tooth slips. A hand begins to move."],
	["Snow falls upward over the city.",
	"Every iron bird points towards the crown.",
	"An avalanche has broken loose above the rooftops."],
	["The first bell of the city lies under a red sea.",
	"All the names on the wall have been crossed out.",
	"One last crossing, and a rope to pull."]
]
var fade_left
var fade_below
var last_preview=""
var preview_age=0.0

func _ink_wash(reverse=false):
	var a=GradientTexture2D.new()
	var g=Gradient.new()
	g.offsets=PackedFloat32Array([0,.28,.5,.76,1])
	g.colors=PackedColorArray([Color("030812"),Color("040914f3"),Color("060b15de"),Color("060b1566"),Color("090e1b00")])
	a.gradient=g
	a.fill_from=Vector2(0,1) if reverse else Vector2.ZERO
	a.fill_to=Vector2.ZERO if reverse else Vector2.RIGHT
	a.width=256
	a.height=256
	return a

func _wash(left,below):
	if not fade_left:
		fade_left=_ink_wash()
		fade_below=_ink_wash(true)
	draw_texture_rect(fade_left,Rect2(0,0,left,900),false)
	draw_texture_rect(fade_below,Rect2(0,900-below,1600,below),false)
	for i in 54:
		var z=.29+fposmod(i*.787,1.0)
		var pos=Vector2(fposmod(i*231+t*18*z,1700.)-50,fposmod(i*329+cos(i+t*.71)*21-t*z*29,1000)-50)
		var alpha=.33+sin(i*33.4+t*2.)*.24
		glow(pos,9.*z,GOLD,alpha*.74)
		draw_circle(pos,1.29*z,Color(WHITE,alpha),true,-1,true)

func _star(at: Vector2,a=1.):
	for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		line(at+dir*16.,at+dir*32.,Color(GOLD,.79*a),1.1)
	jewel(at,13.,Color(GOLD,a))
	jewel(at,8.5,Color(INK,a))
	jewel(at,4.5,Color(WHITE,a))

func _route_keys(routes=false):
	var joy=root.pad_mode
	var action="A    Select        B    Back" if joy else "Enter    Select        Esc    Back"
	label(action,Vector2(77,850),23,Color(WHITE,.81),TEXT,0)
	if not root.practice():
		if routes:
			label("Starting here will move your checkpoint.",Vector2(1527,850),23,GOLD,IT,1)
		else:
			var count=0
			for j in 8:
				count+=1 if root.save.data.letters & (1<<j) else 0
			label("Letters found      "+str(count)+" of 8",Vector2(1527,850),24,GOLD,IT,1)
		return
	var base=Vector2(1342,850)
	label("Difficulty",base-Vector2(156,0),23,WHITE,IT,1)
	label(root.DIFFICULTIES[root.save.data.difficulty],base,24,GOLD,BIG)
	for d in [-1,1]:
		var x=base.x+d*143
		label("‹" if d<0 else "›",Vector2(x,base.y+2),39,GOLD,TEXT)
		root.targets.append([Rect2(x-43,base.y-47,86,73),root.focus,d])
	if routes and root.focus<4:
		var what="Second phase" if root.focus==3 else "Start at shrine"
		label(("Y" if joy else "F3")+"     "+what,Vector2(622,850),24,AQUA,TEXT)
		label(("X" if joy else "F4")+"     Watch",Vector2(927,850),24,AQUA,TEXT)
		root.targets.append([Rect2(478,804,276,74),root.focus,2])
		root.targets.append([Rect2(822,804,211,74),root.focus,3])
	elif not routes:
		label("Practice leaves your save untouched.",Vector2(768,850),23,WHITE,IT)

func _chart():
	var count=root.menu.size()-1
	var origin=Vector2(400,0)
	var scale_factor=.785
	draw_rect(FULL,Color("040914"))
	image("atlas",Rect2(origin,Vector2(1536,1024)*scale_factor),Color(1.,.99,.96))
	# Blend the edge of the illustrated chart into its surrounding dark paper.
	draw_texture_rect(fade_below if fade_below else _ink_wash(true),Rect2(400,685,1200,122),false)
	shade_edges(.93)
	_wash(862,183)
	var spots=LANDMARKS.map(func(p):return origin+p*scale_factor)
	for i in 7:
		var start=spots[i]
		var end=spots[i+1]
		var dir=(end-start).normalized()
		var length=start.distance_to(end)
		var amount=roundi(length/11.)
		for j in range(3,amount-2):
			var f=float(j)/amount
			var bend=sin(f*PI)*[42,-47,34,-34,-54,-42,-59][i]
			var pos=start.lerp(end,f)+dir.orthogonal()*bend
			var live=i+1<count
			var k=fposmod(.51*t-f,1.)
			draw_circle(pos,3.,Color(INK,.71))
			draw_circle(pos,1.72 if live else 1.25,Color(GOLD,.73 if live else .28),true,-1,true)
			if i+1==root.focus and live:
				glow(pos,13,AMBER,.91*pow(k,5))
	for i in 8:
		var p=spots[i]
		var on=root.focus==i and i<count
		var done=not root.practice() and root.save.data["clear"] & (1<<i)
		var ink=GOLD if i<count else Color("81786a")
		var radius=30 if on else 23
		if on:
			glow(p,136,AMBER,.62)
			for k in 8:
				var dir=Vector2.RIGHT.rotated(t*.42+k*PI/4.)
				line(p+dir*36,p+dir*(52 if k%2 else 65),Color(GOLD,.72),1.1)
			ring(p,39+sin(t*3.)*2.,Color(GOLD,.88),1.)
		glow(p,72,INK,.85)
		draw_circle(p,radius+3.,Color(INK,.94),true,-1,true)
		draw_circle(p,radius-3.,Color("8d2b20") if on else (Color("1c4543") if done else INK),true,-1,true)
		ring(p,radius,ink,1.85)
		ring(p,radius-4.,Color(ink,.55),1.)
		label(Book.NUMERALS[i],p+Vector2(0,7),21 if on else 18,WHITE if on else ink)
		if i<count:
			root.targets.append([Rect2(p-Vector2(67,55),Vector2(134,110)),i,0])
		if i<count and root.save.data.letters & (1<<i):
			relic(2,p+Vector2(22,21),22.)
	var title="Practice" if root.practice() else "Chapter select"
	label(title,Vector2(76,120),51,WHITE,BIG,0)
	line(Vector2(80,156),Vector2(479,156),Color(GOLD,.72))
	_star(Vector2(88,156))
	for j in root.menu.size():
		var y=235+62*j
		var hot=root.focus==j
		var col=GOLD if hot else WHITE
		if j<count:
			label(Book.NUMERALS[j],Vector2(102,y),22,col,BIG)
		if hot:
			glow(Vector2(205,y-10),241,AMBER,.127,.22)
			jewel(Vector2(59,y-10),8,GOLD)
			line(Vector2(135,y+12),Vector2(455,y+12),Color(GOLD,.51),1.)
		label(Book.REGIONS[j][0] if j<count else "Back",Vector2(151,y),31,col,TEXT,0)
		root.targets.append([Rect2(40,y-42,432,57),j,0])
	_route_keys()

func _panorama():
	var ch=root.chapter_choice
	var guide_mode=root.panel=="guides"
	var selected=root.guide.room%4 if guide_mode else mini(root.focus,root.menu.size()-2)
	var index=ch*4+selected
	var name=Book.backdrop(index)
	if name!=last_preview:
		if last_preview!="" and last_preview!="cover":
			textures.erase(last_preview)
		last_preview=name
		preview_age=0.
	preview_age+=get_process_delta_time()
	var art=tex(name)
	var sz=art.get_size()
	sz*=maxf(1600./sz.x,900./sz.y)*(1.012+.016*sin(.18*t))
	image(name,Rect2((Vector2(1600,900)-sz)*Vector2(.5,.4),sz))
	shade_edges(.96)
	_wash(1130,412)
	if not root.is_capture:
		draw_rect(FULL,Color(INK,maxf(0.,.37-preview_age*1.56)))
	var tag="Walkthroughs" if guide_mode else ("Practice" if root.practice() else "Chapter")
	label(tag+"      /      "+Book.NUMERALS[ch],Vector2(91,106),24,GOLD,BIG,0)
	label(Book.title(index) if guide_mode else Book.REGIONS[ch][0],Vector2(87,186),56,WHITE,BIG,0)
	line(Vector2(90,222),Vector2(562,222),Color(GOLD,.72))
	_star(Vector2(101,222))
	for j in root.menu.size():
		var y=315+j*68
		var hot=root.focus==j
		var back=j==root.menu.size()-1
		var c=GOLD if hot else WHITE
		if hot:
			jewel(Vector2(83,y-11),10,GOLD)
			glow(Vector2(230,y-10),294,AMBER,.16,.17)
		if not back:
			label("%02d"%(j+1),Vector2(129,y),21,c,BIG)
		label(root.menu[j],Vector2(179,y),33,c,TEXT,0)
		root.targets.append([Rect2(58,y-51,526,66),j,0])
	var tag2="Letter recovered" if root.save.data.letters & (1<<ch) else "A letter lies high above the second route."
	relic(2,Vector2(118,712),39)
	label(tag2,Vector2(166,721),24,GOLD,IT,0)
	if not guide_mode and selected < 3:
		var found = root.save.data.secrets & (1 << (ch + selected * 8))
		var clue = ["A font lies hidden here.", "Silver chimes hang over the high path.", "Look for a fracture in the stone."][selected]
		if found:
			_star(Vector2(118,766))
			clue = "Hidden font restored" if selected == 0 else "Echo recovered"
		label(clue,Vector2(166,775),24,AQUA,IT,0)
	var text=CAPTIONS[ch][selected] if selected<3 else Book.VERSES[ch]
	glow(Vector2(1156,712),556,INK,.82,.21)
	label(text,Vector2(1147,721),28,WHITE,IT)
	if guide_mode:
		label("A    Watch         B    Back" if root.pad_mode else "Enter    Watch         Esc    Back",Vector2(88,850),24,WHITE,TEXT,0)
		label("You can pause, rewind or take over at any point.",Vector2(1498,850),24,AQUA,IT,1.)
	else:
		_route_keys(true)

func _remap():
	draw_rect(FULL,Color(INK,.85 if root.state=="title" else .32))
	glow(Vector2(800,436),891,INK,.86,.72)
	label("Custom controls",Vector2(800,94),52)
	var map=root.save.bindings
	var cols=[570,767,961,1180,1371]
	for j in cols.size():
		label(map.COLUMNS[j],Vector2(cols[j],162),21,GOLD if j<3 else AQUA,BIG)
	line(Vector2(166,183),Vector2(1460,183),Color(GOLD,.61),1.4)
	for i in map.ACTIONS.size():
		var y=213+i*38
		var hot=root.focus==i
		if hot:
			draw_rect(Rect2(152,y-29,1310,37),Color(GOLD,.077))
			jewel(Vector2(164,y-9),7.5,GOLD)
		label(map.LABELS[i],Vector2(188,y),26,GOLD if hot else WHITE,TEXT,0)
		for j in cols.size():
			var sel=hot and j==root.binding_col
			var c=GOLD if j<3 else AQUA
			var key=map.text(i,j)
			if sel:
				draw_rect(Rect2(cols[j]-84,y-28,168,36),Color(c,.15))
				draw_rect(Rect2(cols[j]-84,y-28,168,36),Color(c,.85),false,1.2)
			if sel and root.listening:
				key="…"
			label(key,Vector2(cols[j],y),24 if key.length()<=10 else 19,c if sel else Color(WHITE,.44 if key=="—" else .95),TEXT)
			root.targets.append([Rect2(cols[j]-95,y-29,190,37),i,j])
	line(Vector2(166,657),Vector2(1460,657),Color(GOLD,.61),1.4)
	for i in range(map.ACTIONS.size(),root.menu.size()):
		var y=703+46*(i-map.ACTIONS.size())
		var hot=root.focus==i
		label(root.menu[i],Vector2(800,y),25,GOLD if hot else WHITE,BIG)
		root.targets.append([Rect2(549,y-34,502,44),i,-1])
	var msg=root.binding_prompt
	if msg=="":
		if root.listening:
			msg="Press a key to assign it. Esc cancels." if root.binding_col<3 else "Press a controller button. Esc cancels."
		else:
			msg="Enter or A to change    ·    Delete clears an alternate    ·    Esc or B to return"
	label(msg,Vector2(800,831),25,WHITE if not root.listening else AQUA,TEXT)

