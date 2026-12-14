extends "res://code/atlas.gd"

const CUES = {
	"leap":"Jump from the edge, then dash in midair",
	"wind":"The wind carries you in the air    ·    Watch the snow",
	"bolt":"When the blue light gathers, dash across",
	"snow":"Stay ahead of the storm",
	"wake":"Run ahead of the red tide",
	"last":"Pull the rope the other way",
	"tide":"The flood surges in bursts    ·    Leap above it",
	"lift":"Ride the lift to its highest point",
	"seal":"Defeat the marked guards to break the seal",
	"rail":"Time the jump as the platform approaches",
	"flood":"Keep ahead of the flood",
	"jet":"Dash across the flames or wait for them to die",
	"knight":"A downward strike deals extra damage",
	"weight":"Dash through the swinging weight",
	"saw":"Time your leap as the wheel drops",
	"ray":"Wait for the shaft of light to fade, or dash through",
	"vow":"Strike the three gold bells to open the way",
	"fall":"Cracked stone gives way beneath your feet",
	"reflect":"Strike sparks with a gold ring to send them back",
	"chase":"The thorns are closing in    ·    Keep moving",
	"move":"A  D    or    ←  →     Move",
	"attack":"Stop and hold {down} + {strike} to whip the hound",
	"spider":"Hold {down} + {strike} to hit spiders low, or jump and strike down",
	"jump":"Hold  Space  to leap",
	"aim":"Strike the lantern   ·   Aim with movement",
	"air":"Jump and strike   ·   Hold a direction to aim",
	"rest":"Pass a shrine bell to rest",
	"dash":"Shift   ·   Dash on the ground or in the air",
	"pulse":"V   ·   Spend three sparks to sound the peal",
	"letter":"Look for a letter above the broken arches",
	"thorn":"Jump over the thorns or dash through",
	"hook":"Hold Space to jump, then aim up and forward + {strike} to whip the bell",
	"hook2":"Whip the bell in midair   ·   Hold Space through the swing",
	"swing_help":"Hold Space and hit the bell with {strike}   ·   Aim diagonally up near the top of your jump",
	"high_jump":"Run to the edge and hold Space for a higher jump",
	"grate":"Jump left from this grate to reach the heart",
	"boss":"The Ferryman waits beyond the gate"
}

func _draw():
	t=root.elapsed
	var w=root.game
	root.targets.clear()
	if root.state=="title":
		if root.panel=="chapters":
			_chart()
			return
		if root.panel in ["routes","guides"]:
			_panorama()
			return
		_backdrop()
		_menu()
		return
	if root.state=="intro":
		_story(false)
		return
	if root.state=="epilogue":
		_story(true)
		return
	if root.state in ["end","vigil_done","credits"]:
		_results()
		return
	if root.state=="letter":
		if w==null:
			_backdrop()
		_letter()
		return
	if root.state=="pause":
		draw_rect(FULL,Color(INK,0.77))
		_menu()
		return
	if root.state=="passage":
		_passage()
		return
	if root.hidden_hud or w==null:
		return
	glow(Vector2(158,79),440,INK,0.94,0.53)
	relic(1,Vector2(72,65),67)
	for i in w.max_hp:
		var p=Vector2(124+i*23,56)
		jewel(p,15,GOLD,0.68)
		jewel(p,13,INK,0.64)
		if i<w.hp:
			jewel(p,11,Color("d8392e"),0.58)
			jewel(p-Vector2(1,3),5,Color("ff9772"),0.51)
	for i in 6:
		var p=Vector2(114+i*26+int(i/3)*7,85)
		line(p,p+Vector2(21,0),INK,8)
		line(p,p+Vector2(21,0),AQUA if i<w.charge else Color("546373"),4)
		if i<w.charge:
			glow(p+Vector2(10,0),28,AQUA,0.48,0.35)
	if w.dash_cd>0 or (w.foot<0 and not w.air_dash):
		draw_arc(Vector2(72,65),38,-PI/2,-PI/2+TAU*maxf(.01,1-w.dash_cd/.56),52,AQUA,2.0,true)
	elif w.charge>=3:
		glow(Vector2(70,65),61,AQUA,0.17+0.06*sin(t*4))
	if w.chain>=3:
		label(str(w.chain)+"   hits",Vector2(303,91),20,Color(GOLD,minf(1,w.combo*1.6)),IT,0)
	if root.state!="watch":
		_magic_status(w)
	if not w.arena:
		glow(Vector2(1425,42),334,INK,0.60,0.45)
		label(w.Hollows.NAMES[w.secret_id] if w.hidden_room else Book.title(w.index),Vector2(1540,64),29,WHITE,BIG,1.0)
		label("Hidden room" if w.hidden_room else Book.REGIONS[w.chapter][0],Vector2(1540,94),22,GOLD,IT,1.0)
	elif root.vigil and root.guide.suspended.is_empty():
		label("The Vigil     "+str(w.chapter+1)+" / 8",Vector2(1540,64),28,WHITE,BIG,1.0)
		label(root.formatted_time(root.vigil_seconds),Vector2(1540,96),24,GOLD,TEXT,1.0)
	if not w.boss.is_empty():
		var b=w.boss
		var from=Vector2(393,845)
		glow(Vector2(800,822),593,INK,0.91,0.19)
		label(Book.title(w.index),Vector2(800,822),26)
		line(from,from+Vector2(814,0),GOLD,14)
		line(from,from+Vector2(814,0),INK,12)
		line(from,from+Vector2(814.0*b.hp/b.max,0),Color("ac2f28"),8)
		for i in [0,1,2]:
			var mark=from+Vector2(i*407,0)
			jewel(mark,14,GOLD)
			jewel(mark,10,INK)
			jewel(mark,6,RED if 2.0*b.hp/b.max>=i else Color("564150"))
		if b.state=="change":
			var a=sin(PI*b.age/b.duration)
			var titles=["Lantern Procession","Wild Hunt","Whirlpool","Molten Rain",
				"The Narrow Aisle","Solstice","A Murder of Crows","Total Eclipse"]
			glow(Vector2(800,180),531,INK,.74*a,.24)
			_filigree(Vector2(800,143),162,a)
			label(titles[w.chapter],Vector2(800,204),41,Color(WHITE,a))
		if b.state=="fallen" and b.timer>0.0:
			var a=clampf(minf(2.65-b.timer,b.timer)*2.65,0.,1.)
			glow(Vector2(800,220),487,INK,.83*a,.29)
			_filigree(Vector2(800,172),171,a)
			label("The bell is silent",Vector2(800,237),42,Color(WHITE,a))
			if w.hurt_count==0:
				label("Untouched",Vector2(800,285),29,Color(GOLD,a),IT)
		if w.time<2.8:
			var alpha=clampf(2.5*(2.8-w.time),0,1)
			glow(Vector2(800,235),611,INK,0.88*alpha,0.22)
			label(Book.VERSES[w.chapter],Vector2(800,255),37,Color(WHITE,alpha),IT)
	else:
		var hint=""
		for c in w.cues:
			if w.p.x>=c[0] and w.p.x<c[1]:
				hint=CUES.get(c[2],"")
		if w.index==12 and w.foot==1:
			for item in w.items:
				if item.pad==w.road_count and not item.used:
					hint=CUES.grate
		if w.fall_clock>0 and w.fall_advice!="":
			hint=CUES.get(w.fall_advice,hint)
		var map=root.save.bindings
		var pad=root.pad_mode
		var move=map.button_name(0,pad)+"  "+map.button_name(1,pad)
		hint=hint.replace("A  D    or    ←  →",move)
		hint=hint.replace("{strike}",map.button_name(5,pad))
		hint=hint.replace("{down}",map.button_name(3,pad))
		hint=hint.replace("Space",map.button_name(4,pad)).replace("Shift",map.button_name(6,pad))
		hint=hint.replace("V   ·",map.button_name(7,pad)+"   ·")
		if not root.save.options.hints:
			hint=""
		for gate in w.locks:
			if not gate.open and w.p.x>gate.left-70 and gate.p.x>w.checkpoint.x:
				var subject="Bells to ring" if gate.kind=="vow" else "Guards left"
				if w.p.x>gate.left+380 or not root.save.options.hints:
					hint=subject+"     ·     "+str(gate.count)
				else:
					hint=CUES[gate.kind]
		if root.toast_time>0:
			hint=root.toast
		if w.hidden_room and hint=="":
			hint=w.Hollows.VERSES[w.secret_id] if w.has_secret() else ("Seek the hidden font" if w.secret_id < 8 else "Follow the echo")
		if w.near_arch():
			hint=map.button_name(2,pad)+"    "+("Return to "+Book.title(w.index) if w.hidden_room else "Enter hidden room")
		if hint!="" and root.state not in ["watch","trial"]:
			glow(Vector2(800,823),594,INK,0.99,0.15)
			label(hint,Vector2(800,832),28,WHITE,TEXT)
	if root.state=="watch":
		_guide()
		return
	if root.state=="trial":
		var y=756 if w.arena else 826
		var repeat=root.save.bindings.button_name(8,root.pad_mode)
		var leave=root.save.bindings.button_name(9,true) if root.pad_mode else "Esc"
		var caption="Practice" if w.result=="" else ("Try again" if w.result=="dead" else "Complete")
		glow(Vector2(800,y-10),794,INK,.99,.136)
		glow(Vector2(800,y-15),754,INK,.87,.11)
		label(caption,Vector2(800,y-21),24,AQUA)
		label(repeat+"    Retry here            "+leave+"    Return to your game",Vector2(800,y+14),24,WHITE,TEXT)
		return
	if root.practice():
		label("Practice",Vector2(1543,852),22,Color(WHITE,0.85),IT,1)
	elif root.checkpoint_flash>0.0 and w.time>2:
		var c=clampf(root.checkpoint_flash*2,0,1)
		label("Saved" if not root.save.error else "Save failed",Vector2(1543,852),22,Color(GOLD,c),IT,1)
	if root.state=="play":
		return
	if root.state=="clear":
		draw_rect(FULL,Color(INK,minf(1,root.age/0.6)))
		return
	draw_rect(FULL,Color(INK,0.79))
	label("Lost to the lake",Vector2(800,362),62)
	var n="Return to the bell" if not root.vigil else "Restart the Vigil   ·   "+str(root.vigil_kills)+" of 8 defeated"
	label(n,Vector2(800,468),33,WHITE,IT)
	label("A    Continue       B    Main menu" if root.pad_mode else "Enter    Continue       Esc    Main menu",Vector2(800,627),23,GOLD)


func _magic_status(w):
	var m = w.magic
	var entry = m.SPELLS[m.selected]
	var blue = Color("9ecbff")
	var keys = root.save.bindings
	var cast_key = keys.button_name(10, root.pad_mode)
	var ready = m.mana >= entry.cost and m.cooldown <= 0
	var tint = Color(entry.ink) if ready else Color("959bad")
	var icon = Vector2(72, 133)
	glow(icon, 62, tint, 0.21 if ready else 0.06)
	ring(icon, 24, Color(tint, 0.61), 1.5)
	_sigil(m.selected, icon, 16, tint)
	if m.cooldown > 0:
		draw_arc(icon, 27, -PI/2, -PI/2+TAU*m.cooldown/(0.55 if m.selected==m.WISP else 1.15), 48, WHITE, 2.2, true)
	var line_from = Vector2(114,110)
	var length = 158.0
	line(line_from, line_from+Vector2.RIGHT*length, INK, 11)
	line(line_from, line_from+Vector2.RIGHT*length, Color("334160"), 7)
	var end = line_from + Vector2.RIGHT * length * m.mana / m.capacity()
	line(line_from, end, Color("6095ef"), 7)
	line(line_from-Vector2(0,2), end-Vector2(0,2), blue, 2)
	jewel(end, 6, blue)
	label("%d / %d MP" % [int(m.mana),m.capacity()], Vector2(287,117), 20, blue, TEXT, 0)
	label("%s     %s   ·   %d MP" % [cast_key,entry.title,entry.cost], Vector2(114,145), 22, tint, TEXT, 0)
	var lv = m.level()
	var xp = "%d / %d XP" % [m.xp,m.LEVELS[lv]] if lv < m.LEVELS.size() else "%d XP   ·   MAX" % m.xp
	label("Lv %d     %s" % [lv,xp], Vector2(114,174), 20, GOLD, TEXT, 0)
	if m.gain_time > 0:
		label("+%d XP" % m.gain, Vector2(345,174-8*(1.25-m.gain_time)), 21, Color(WHITE,minf(1,m.gain_time*3)), IT, 0)
	if m.feedback_time > 0:
		label(m.feedback, Vector2(114,203), 22, WHITE, IT, 0)
	if m.notice_time > 0 and root.state=="play":
		var a = minf(1, m.notice_time*2)
		glow(Vector2(800,74), 415, INK, 0.91*a, 0.25)
		var size = 25 if TEXT.get_string_size(m.notice,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x < 755 else 21
		label(m.notice, Vector2(800,66), size, Color(GOLD,a), TEXT)
		var bonus = "+%d max mana" % m.mana_bonus
		if lv == m.LEVELS.size() and m.mana_bonus >= 4:
			bonus += "   ·   Faster recovery"
		label(bonus+"       "+keys.button_name(11,root.pad_mode)+"    Next spell", Vector2(800,98), 21, Color(WHITE,a), IT)

func _backdrop():
	var a=0.5+0.5*sin(t*0.12)
	image("cover",Rect2(-7-a*11,-5-a*4,1620+a*14,912+a*8))
	glow(Vector2(1230,556+sin(t)*2),122,Color("ffaf57"),0.2+0.067*sin(t*5))
	for i in 87:
		var z=0.36+fposmod(i*4.897,1.2)
		var pos=Vector2(fposmod(i*819.6+t*23*z,1800.0)-100,fposmod(i*319.3+sin(t*0.75+i)*19-t*25*z,990)-30)
		var alpha=0.47+sin(i*524.5+t*1.8)*0.31
		if pos.x<655:
			alpha*=0.29
		glow(pos,10*z,GOLD,alpha*0.64)
		draw_circle(pos,1.5*z,Color(WHITE,alpha),true,-1,true)
	shade_edges(0.85)

func _filigree(at: Vector2, wide: float, a=1.0):
	var c=Color(GOLD,a*0.8)
	for d in [-1,1]:
		line(at+Vector2(d*20,0),at+Vector2(wide*d,0),c)
		line(at+Vector2(d*31,4),at+Vector2(wide*0.62*d,4),Color(c,a*0.33))
		jewel(at+Vector2(wide*d,0),3.5,c,1.5)
		jewel(at+Vector2(d*14,0),4,c)
	jewel(at,10,c,0.55)
	jewel(at,6,INK,0.54)

func _menu():
	var p=root.panel
	if p=="spellbook":
		_spellbook()
		return
	if p=="bindings":
		_remap()
		return
	var main=p=="title"
	var cx=377.0 if main else 800.0
	var first_y=417.0
	var spacing=56
	var face=BIG
	var size=29
	var column=false
	if main:
		var dense=root.menu.size()>5
		var y=254 if dense else 318
		glow(Vector2(cx,y+120),507,INK,0.53,1.33)
		# Fine rings echo the cut into the courier's bell.
		var seal=Vector2(cx,y-125)
		for radius in [37,48,52]:
			ring(seal,radius,Color(GOLD,0.38),1.0)
		line(seal-Vector2(0,66),seal+Vector2(0,66),Color(GOLD,0.65))
		for d in [-1,1]:
			line(seal+Vector2(35*d,0),seal+Vector2(83*d,0),Color(GOLD,0.61))
			jewel(seal+Vector2(59*d,0),5,GOLD)
		relic(0,seal,61)
		glow(seal+Vector2(0,20),45,AMBER,0.44)
		label("MOURNWICK",Vector2(cx,y),87,WHITE)
		_filigree(Vector2(cx,y+34),222)
		first_y=y+125
		spacing=52 if dense else 59
		if root.menu.size()>7:
			first_y=y+89
			spacing=47
			size=27
		label("F11    Fullscreen       F2    Practice" if not root.pad_mode else "A    Select       View    Practice",Vector2(51,859),20,Color(WHITE,0.74),TEXT,0)
		label("Mournwick     /     "+root.BUILD,Vector2(1548,858),18,Color(WHITE,0.77),BIG,1)
		if root.save.data.started and root.focus==0 and root.menu[0]=="Continue":
			label(Book.title(mini(root.save.data.room,root.LIMIT-1)),Vector2(cx,first_y+spacing*root.menu.size()+6),24,GOLD,IT)
	else:
		if root.state=="title":
			draw_rect(FULL,Color(INK,0.75))
		glow(Vector2(800,450),701,INK,0.94,1.18)
		var titles={"pause":"Paused","guides":"Walkthroughs","difficulty":"Choose a path","options":"Options","controls":"How to play",
			"chapters":"Chapter select","letters":"The lost letters","confirm":"Start a new journey?",
			"routes":Book.REGIONS[root.chapter_choice][0],"vigil":"The Vigil"}
		if root.practice():
			titles.chapters="Practice"
		label(titles.get(p,""),Vector2(cx,157),54)
		_filigree(Vector2(cx,204),244)
		first_y=296
		spacing=65
		if p=="options":
			column=true
			face=TEXT
			size=30
			first_y=276
			spacing=62
		elif p=="controls":
			_controls()
			first_y=746
			size=25
			spacing=47
		elif p=="difficulty":
			first_y=311
			var notes=["Eleven hearts, longer warnings and extra healing.","Seven hearts and the standard combat rhythm.","Five hearts, faster guardians and hardier enemies."]
			if root.focus<3:
				label(notes[root.focus],Vector2(800,637),28,GOLD,IT)
		elif p=="confirm":
			label("Your current journey and the letters you found will be replaced.",Vector2(800,339),28,WHITE,TEXT)
			first_y=476
		elif p=="vigil":
			_text_flow("Eight guardians. One life. The bell restores two hearts after each victory. Your journey stays where you left it.",Vector2(800,302),760,IT,32,44)
			first_y=534
			if root.save.data.vigil_time>0:
				label("Best time     "+root.formatted_time(root.save.data.vigil_time),Vector2(800,718),25,GOLD)
		elif p=="letters":
			first_y=269
			spacing=54
			face=TEXT
			label("Find a pair of letters to gain a heart.",Vector2(800,789),24,GOLD,IT)
		elif p=="pause":
			if root.focus_pause:
				label("The game window lost focus",Vector2(800,242),25,AQUA,IT)
			spacing=50 if root.practice() else 57
			var place=root.game.Hollows.NAMES[root.game.secret_id] if root.game.hidden_room else Book.title(root.game.index)
			label(place+"     ·     "+root.DIFFICULTIES[root.save.data.difficulty],Vector2(800,761),25,GOLD,IT)
		elif p=="guides":
			first_y=344
			spacing=61
			face=TEXT
			size=33
			label(Book.title(root.game.index),Vector2(800,267),29,GOLD,IT)
			label("Watch a route or practice a section. Your game stays paused here.",Vector2(800,746),26,AQUA,IT)
		label("A    Select       B    Back" if root.pad_mode else "Enter    Select        Esc    Back",Vector2(800,850),21,Color(WHITE,0.71),TEXT)
	for i in root.menu.size():
		var item=root.menu[i]
		var y=first_y+i*spacing
		var hot=i==root.focus
		var color=GOLD if hot else Color("e0dfd8")
		var width=face.get_string_size(item,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		if item=="—":
			color=Color("8a8375")
		if column and i<root.SETTINGS.size():
			label(item,Vector2(543,y),size,color,face,0)
			var k=root.SETTINGS[i]
			var v=root.save.options[k]
			var s=(str(v)+"%") if i<3 else ("On" if v else "Off")
			label(s,Vector2(983,y),27,color,BIG)
			for d in [-1,1]:
				var x=983+d*93
				label("‹" if d==-1 else "›",Vector2(x,y-1),35,color,TEXT)
				root.targets.append([Rect2(x-50,y-40,100,56),i,d])
			root.targets.append([Rect2(498,y-43,380,56),i,0])
			if hot:
				jewel(Vector2(508,y-11),11,GOLD,0.65)
		else:
			root.targets.append([Rect2(cx-maxf(width/2+55,146),y-37,maxf(width+110,292),spacing-3),i,0])
			if hot:
				for d in [-1,1]:
					var at=Vector2(cx+d*(width*0.5+31+sin(t*3.1)*3),y-size*0.34)
					glow(at,39,AMBER,0.32)
					jewel(at,8,GOLD)
					line(at+Vector2(d*9,0),at+Vector2(d*37,0),Color(GOLD,0.68))
			label(item,Vector2(cx,y),size,color,face)
	if root.save.error:
		label("Could not save progress",Vector2(800,816),21,RED,TEXT)

func _sigil(id, at, r, color):
	var m = root.game.magic
	var width = maxf(1.6, r*0.075)
	match id:
		m.WISP:
			jewel(at, r*0.86, color, 0.46)
			jewel(at, r*0.51, INK, 0.4)
			for j in 2:
				draw_arc(at,r,PI*j+0.12,PI*j+1.97,22,color,width,true)
		m.MEND:
			for i in 4:
				var dir = Vector2.UP.rotated(i*PI/2)
				line(at,at+dir*r,color,width*1.5)
				jewel(at+dir*r*0.72,r*0.25,color,1.0)
			jewel(at, r*0.28, WHITE)
		m.WARD:
			var path = PackedVector2Array()
			for p in [Vector2(0,-1),Vector2(0.85,-0.55),Vector2(0.66,0.4),Vector2(0,1),Vector2(-0.66,0.4),Vector2(-0.85,-0.55),Vector2(0,-1)]:
				path.append(at+p*r)
			draw_polyline(path,color,width,true)
			jewel(at,r*0.55,color)
		m.STARS:
			jewel(at,r,color,0.27)
			jewel(at,r*0.23,color,4.4)
			for d in [-1,1]:
				jewel(at+Vector2(d,-1)*r*0.65,r*0.21,color)
		m.WINTER:
			for j in 6:
				var dir=Vector2.UP.rotated(j*PI/3)
				line(at,at+dir*r,color,width)
				for d in [-1,1]:
					line(at+dir*r*0.48,at+dir.rotated(d*0.35)*r*0.76,color,width*0.75)
		m.ROSE:
			for j in 5:
				var dir=Vector2.UP.rotated(j*TAU/5)
				ring(at+dir*r*0.55,r*0.42,color,width*0.85)
			jewel(at,r*0.36,color)

func _spellbook():
	var w = root.game
	var m = w.magic
	var keys = root.save.bindings
	var pad = root.pad_mode
	var focus = root.focus
	var id = focus if focus < m.SPELLS.size() else m.selected
	var entry = m.SPELLS[id]
	var tint = Color(entry.ink)
	var seal = Vector2(1060,310)
	draw_rect(FULL, Color(INK,0.73))
	glow(seal, 578, tint, 0.12, 0.96)
	label("Spellbook",Vector2(800,99),54)
	_filigree(Vector2(800,137),268)
	label("Level %d      ·      %d XP      ·      Mana %d / %d      ·      Hidden fonts %d / 8      ·      Echoes %d / 16" % [m.level(),m.xp,int(m.mana),m.capacity(),m.fonts(),m.echoes()], Vector2(800,193),26,GOLD,TEXT)
	line(Vector2(742,232),Vector2(742,643),Color(GOLD,0.42))
	for i in m.SPELLS.size():
		var pos = Vector2(255,263+69*i)
		var known = m.learned(i)
		var color = GOLD if focus==i else (WHITE if known else Color("969ca9"))
		if focus==i:
			glow(pos+Vector2(193,0),309,AMBER,0.2,0.2)
			jewel(pos-Vector2(59,0),9,GOLD)
		var ink = Color(m.SPELLS[i].ink) if known else color
		ring(pos,24,Color(ink,0.59))
		_sigil(i,pos,16,ink)
		label(root.menu[i],pos+Vector2(45,10),30,color,TEXT,0)
		var status = "Equipped" if i==m.selected else ("Learned" if known else m.requirement(i))
		label(status,pos+Vector2(432,8),22,AQUA if i==m.selected else color,IT,1)
		root.targets.append([Rect2(pos-Vector2(75,33),Vector2(527,66)),i,0])
	for radius in [55,70,75]:
		ring(seal,radius,Color(tint,0.44))
	for i in 12:
		var axis=Vector2.UP.rotated(i*TAU/12+t*0.12)
		jewel(seal+axis*70,5.8 if i%3==0 else 2.7,tint)
	_sigil(id,seal,39,tint)
	label(entry.title,Vector2(1060,448),39,WHITE)
	var detail = "Learned" if m.learned(id) else "Requires "+m.requirement(id)
	label("%d MP     ·     %s" % [entry.cost,detail],Vector2(1060,490),24,tint,TEXT)
	_text_flow(entry.text,Vector2(1060,542),531,IT,26,35)
	_filigree(Vector2(800,659),411)
	if w.has_secret():
		label(w.Hollows.NAMES[w.secret_id]+("   ·   Font restored" if w.secret_id < 8 else "   ·   Echo recovered"),Vector2(800,706),25,AQUA,IT)
	var detail_line = w.Hollows.VERSES[w.secret_id] if w.has_secret() else "Defeat foes for XP. Mana returns over time, from lanterns and at shrines."
	label(detail_line,Vector2(800,747),23,WHITE,TEXT)
	var back = focus == m.SPELLS.size()
	label("Back",Vector2(800,804),26,GOLD if back else WHITE)
	if back:
		jewel(Vector2(729,795),8,GOLD)
	root.targets.append([Rect2(670,768,260,51),m.SPELLS.size(),0])
	var equip = "A    Equip" if pad else "Enter    Equip"
	label(equip+"          "+keys.button_name(10,pad)+"    Cast          "+keys.button_name(11,pad)+"    Next spell          "+("B" if pad else "Esc")+"    Back",Vector2(800,863),22,GOLD,TEXT)

func _controls():
	var map=root.save.bindings
	var movement=""
	for i in [2,0,3,1]:
		movement+=map.text(i,0)+" "
	if movement=="W A S D " and map.codes.slice(0,4)==map.DEFAULT.slice(0,4):
		movement="WASD  or  arrows"
	var rows=[
		["Run and aim",movement,"Left stick or D-pad"],
		["Jump  ·  Hold through a swing",map.list(4,false),map.list(4,true)],
		["Strike  ·  Whip a bell to swing",map.list(5,false),map.list(5,true)+"  or  right stick"],
		["Dash through danger",map.list(6,false),map.list(6,true)],
		["Peal  ·  Spend three sparks",map.list(7,false),map.list(7,true)],
		["Cast spell",map.list(10,false),map.list(10,true)],
		["Next spell",map.list(11,false),map.list(11,true)],
		["Drop from a side path","Down + Jump","Down + Jump"],
		["Return to the last bell",map.list(8,false),map.list(8,true)],
		["Pause","Esc  /  "+map.list(9,false),map.list(9,true)]
	]
	for i in rows.size():
		var y=255+i*41
		label(rows[i][0],Vector2(295,y),25,WHITE,TEXT,0)
		label(rows[i][1],Vector2(905,y),25 if rows[i][1].length()<20 else 18,GOLD,TEXT)
		label(rows[i][2],Vector2(1238,y),25 if rows[i][2].length()<22 else 19,AQUA,TEXT)
	label("Strike lanterns for sparks and mana. Return gold-ringed orbs. Aim down in the air to bounce.",Vector2(800,672),23,WHITE,IT)
	label("Open the Spellbook from the pause menu to equip a learned spell.",Vector2(800,705),23,AQUA,IT)

func _text_flow(msg: String,point: Vector2,width=910,font=TEXT,pt=31,step=48):
	var y=point.y
	for para in msg.split("\n"):
		var row=""
		for word in para.split(" "):
			var next=row+" "+word if row!="" else word
			if font.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>width and row!="":
				label(row,Vector2(point.x,y),pt,WHITE,font)
				row=word
				y+=step
			else:
				row=next
		label(row,Vector2(point.x,y),pt,WHITE,font)
		y+=step

func _letter():
	draw_rect(FULL,Color(INK,0.85))
	var j=root.page
	relic(2,Vector2(800,150),82)
	label(Book.LETTER_TITLES[j],Vector2(800,276),48)
	_filigree(Vector2(800,317),248)
	_text_flow(Book.LETTERS[j],Vector2(800,422),931,IT,33,46)
	label("A    Close" if root.pad_mode else "Enter    Close",Vector2(800,789),22,GOLD)

func _story(finale: bool):
	var j=root.page
	var whole=root.save.data.letters==255
	var key=["tocsin","drowned","post","cover"][j]
	if finale:
		key=["unbarred","shore","steps" if whole else "lastferry","summer" if whole else "whistle"][j]
	var tex_size=tex(key).get_size()
	var size=tex_size*maxf(1600/tex_size.x,900/tex_size.y)
	var drift=0.5-0.5*cos(root.age*0.17)
	var scale_f=1.016+0.053*drift
	size*=scale_f
	var gap=Vector2(1600,900)-size
	image(key,Rect2(gap*Vector2(0.44+drift*0.2,.16 if key=="steps" else .42),size),Color("faf1e7") if finale else Color("cbd5ed"))
	draw_rect(FULL,Color(INK,0.12))
	glow(Vector2(800,621),1154,INK,.68,.159)
	glow(Vector2(800,731),1369,INK,0.98,0.33)
	glow(Vector2(800,881),1458,INK,0.82,0.24)
	for i in 61:
		var q=Vector2(fposmod(i*435.84+t*(31.0 if finale else -25.0),1700)-50, fposmod(i*251.77-t*27+sin(i+t)*17,980)-65)
		var alpha=0.17+0.13*sin(i+t*2)
		draw_circle(q,1.6,Color(WHITE,alpha))
		glow(q,13,GOLD,alpha*0.61)
	shade_edges()
	_filigree(Vector2(800,542),170)
	_text_flow(root.tales[j] if finale else Book.OPENING[j],Vector2(800,609),1110,IT,34,44)
	for i in 4:
		jewel(Vector2(746+i*36,777),8,GOLD if i==j else Color(GOLD,0.33))
	label("A    Next        B    Skip" if root.pad_mode else "Enter    Next         Esc    Skip",Vector2(800,849),21,WHITE,TEXT)
	draw_rect(FULL,Color(INK,maxf(0,1-root.age*3.8)))

func _results():
	var d=root.save.data
	var complete=d.letters==255
	var vigil=root.state=="vigil_done"
	image("shore",Rect2(-263+36*sin(root.age*0.15),-5,2182,914))
	draw_rect(FULL,Color(INK,0.57))
	glow(Vector2(800,473),927,INK,0.76,0.74)
	shade_edges()
	if root.state=="credits":
		relic(0,Vector2(800,128),92,Color.WHITE,0.11*sin(root.age*1.5))
		label("Mournwick",Vector2(800,268),73)
		_filigree(Vector2(800,320),231)
		label("An original tale of Iria and Sen",Vector2(800,402),34,WHITE,IT)
		label("Game, writing, score and sound design     ·     Codex",Vector2(800,480),25,GOLD,TEXT)
		label("Illustrations and character art     ·     OpenAI Image Generation",Vector2(800,527),25,GOLD,TEXT)
		label("Cinzel by Natanael Gama     ·     Spectral by Production Type",Vector2(800,574),25,GOLD,TEXT)
		label("Made with Godot Engine     ·     godotengine.org/license",Vector2(800,621),25,GOLD,TEXT)
		label("Thank you for listening.",Vector2(800,735),29,WHITE,IT)
		label("A    Main menu" if root.pad_mode else "Enter    Main menu",Vector2(800,840),21,GOLD)
	else:
		relic(0 if vigil else 2,Vector2(800,157),81)
		label("The Vigil" if vigil else ("A summer on the lake" if complete else "The city wakes"),Vector2(800,294),61)
		_filigree(Vector2(800,343),251)
		if vigil:
			label("Eight guardians defeated",Vector2(800,448),34,WHITE,IT)
			label(root.formatted_time(root.vigil_seconds),Vector2(800,549),52,GOLD)
			label("A new best time" if root.vigil_best else "Best     "+root.formatted_time(d.vigil_time),Vector2(800,639),27,WHITE,IT)
			label("A    Main menu" if root.pad_mode else "Enter    Main menu",Vector2(800,822),22,GOLD)
		else:
			var n=0
			for i in 8:
				if d.letters & (1<<i):
					n+=1
			var columns=[["Journey",root.formatted_time(d.seconds)],["Letters",str(n)+" / 8"],["Enemies",str(d.kills)],["Deaths",str(d.defeats)]]
			for i in 4:
				var x=423+252*i
				label(columns[i][0],Vector2(x,437),23,GOLD)
				label(columns[i][1],Vector2(x,502),41,WHITE,TEXT)
			var m=preload("res://code/grimoire.gd").new()
			m.restore(d)
			label("Level %d      ·      %d XP      ·      Hidden fonts   %d / 8      ·      Echoes   %d / 16" % [m.level(),m.xp,m.fonts(),m.echoes()],Vector2(800,567),26,AQUA,TEXT)
			label("Practice complete. Your save is unchanged." if root.practice() else "The Vigil is open. Face all eight guardians in a single run.",Vector2(800,635),30,WHITE,IT)
			if not complete and not root.practice():
				label("Return through Chapter select to find the other letters.",Vector2(800,692),24,GOLD,TEXT)
			label("A    Credits        B    Main menu" if root.pad_mode else "Enter    Credits        Esc    Main menu",Vector2(800,822),22,GOLD)
	draw_rect(FULL,Color(INK,maxf(0,1.0-root.age*2.1)))


func _passage():
	var chapter=root.game.chapter
	var key=Book.KEEPSAKES[chapter]
	var size=tex(key).get_size()
	var amount=(1.-exp(-root.age*.16))*root.motion
	size*=maxf(1600./size.x,900./size.y)*(1.008+.047*amount)
	var corner=(Vector2(1600,900)-size)*Vector2(.69,.48)
	image(key,Rect2(corner,size))
	shade_edges(.64)
	_wash(1068,134)
	var x=388.
	var lift=14.*maxf(0.,1.-root.age*1.4)*root.motion
	var tag=Book.NUMERALS[chapter]+"     /     "+Book.REGIONS[chapter][0]
	relic(0,Vector2(x,143),92,WHITE,sin(root.age*2.)*.05)
	label(tag,Vector2(x,243),22,GOLD)
	var name=Book.REGIONS[chapter][4]
	var sz=51
	while BIG.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>630:
		sz-=1
	label(name,Vector2(x,326),sz)
	_filigree(Vector2(x,375),219)
	glow(Vector2(x,508),534,INK,.5,.44)
	_text_flow(Book.PARTING[chapter],Vector2(x,464+lift),601,IT,34,48)
	if root.game.letters & (1<<chapter):
		relic(2,Vector2(x-150,690),39)
		label("Letter recovered",Vector2(x+23,698),23,GOLD)
	label("A    Continue" if root.pad_mode else "Enter    Continue",Vector2(x,818),24,WHITE,TEXT)
	draw_rect(FULL,Color(INK,maxf(0,1.0-root.age*2.1)))


func _guide():
	var g=root.guide
	var c=g.current
	var pad=root.pad_mode
	var fg=Color("e6e7e5")
	glow(Vector2(800,50),538,INK,.92,.31)
	glow(Vector2(800,68),520,INK,.85,.29)
	var title="Complete" if g.finished else ("Paused" if g.paused else ("Half speed" if g.half else "Walkthrough"))
	label(title+"    /    "+g.caption,Vector2(800,46),24,GOLD,BIG)
	var cursor=Vector2(602,93)
	var dir=Vector2(c.get("x",0),c.get("y",0)).normalized()
	ring(cursor,24,Color(WHITE,.45),1.4)
	if dir.length_squared()>.1:
		var tip=cursor+dir*18
		line(cursor-dir*12,tip,AQUA,3.)
		for d in [1,-1]:
			line(tip,tip-dir.rotated(d*.66)*14,AQUA,2.5)
	else:
		jewel(cursor,5,WHITE)
	for i in 4:
		var on=g.pressed[i]>0.
		var pos=Vector2(678+i*89,99)
		if on:
			glow(pos-Vector2(0,8),56,AQUA,.44,.51)
		label(["Jump","Strike","Dash","Peal"][i],pos,23,AQUA if on else Color(fg,.7),TEXT)
	var y=g.baseline()
	glow(Vector2(800,y),1144,INK,.96,.091)
	glow(Vector2(800,y),1063,INK,.74,.126)
	var f=float(g.position)/g.clip.size()
	var line_y=y-38
	line(Vector2(231,line_y),Vector2(1369,line_y),Color(WHITE,.35),2.)
	line(Vector2(231,line_y),Vector2(231+1138*f,line_y),AQUA,3.)
	for start in g.jumps:
		var point=Vector2(231+1138.*start/g.clip.size(),line_y)
		line(point-Vector2(0,5),point+Vector2(0,5),Color(WHITE,.81),2.)
	jewel(Vector2(231+1138*f,line_y),8,GOLD)
	label(g.clock(g.position),Vector2(209,line_y+7),21,WHITE,TEXT,1.)
	label(g.clock(g.clip.size()),Vector2(1391,line_y+7),21,WHITE,TEXT,0.)
	var verb="Replay" if g.finished else ("Play" if g.paused else "Pause")
	var takeover="Take over" if not g.finished else "Try the finish"
	if not g.suspended.is_empty():
		takeover="Practice"
	var keys=["X","LB","RB","Y","A","B"] if pad else ["Space","Left","Right","S","Enter","Esc"]
	var words=[verb,"−3s","+3s","1×" if g.half else "½×",takeover,"Back"]
	for i in keys.size():
		var col=AQUA if not pad and g.button_box(i).has_point(get_local_mouse_position()) else WHITE
		label(keys[i]+"   "+words[i],Vector2(g.CENTERS[i],y+6),23,col,TEXT)

