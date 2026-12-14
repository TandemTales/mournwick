extends "res://code/magic.gd"

const Stonework=preload("res://code/stonework.gd")
var origin = 0.0
var lit = Color.WHITE
var mist = Color.WHITE
var current = null
var veil = ShaderMaterial.new()
var plumes=[]
var plume_index=0
var surge=ColorRect.new()
var heroine=preload("res://code/courier_rig.gd").new()

var figures=preload("res://code/figures.gd").new()
var weather=preload("res://code/weather.gd").new()

func paint():
	queue_redraw()
	figures.queue_redraw()
	weather.queue_redraw()

func _ready():
	super()
	add_child(figures)
	add_child(weather)
	var noise=FastNoiseLite.new()
	noise.seed=631
	noise.frequency=0.009
	noise.fractal_octaves=5
	var texture=NoiseTexture2D.new()
	texture.noise=noise
	texture.seamless=true
	texture.width=512
	texture.height=512
	veil.shader=preload("res://shaders/veil.gdshader")
	veil.set_shader_parameter("cloud",texture)
	for i in 5:
		var plume=ColorRect.new()
		plume.material=ShaderMaterial.new()
		plume.material.shader=preload("res://shaders/eruption.gdshader")
		plume.material.set_shader_parameter("cloud",texture)
		plume.mouse_filter=Control.MOUSE_FILTER_IGNORE
		plume.hide()
		plumes.append(plume)
		add_child(plume)
	surge.size=Vector2(800,900)
	surge.material=ShaderMaterial.new()
	surge.material.shader=preload("res://shaders/surge.gdshader")
	surge.material.set_shader_parameter("cloud",texture)
	surge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	surge.hide()
	add_child(surge)
	prepare_beams(texture)
	var lens=ColorRect.new()
	lens.size=Vector2(1600,900)
	lens.mouse_filter=Control.MOUSE_FILTER_IGNORE
	lens.material=veil
	add_child(lens)

func _draw():
	w = root.game
	if w == null:
		return
	t = w.time
	chapter = w.chapter
	var data = Book.REGIONS[chapter]
	lit = Color(data[8])
	mist = Color(data[7])
	var x = clampf(w.p.x-593,0,w.width-1600)
	if current!=w or (w.fall_clock>3.02 and absf(origin-x)>579):
		current=w
		origin=x
	origin=lerpf(origin,x,1.0-exp(-get_process_delta_time()*10.5))
	var shake=w.shake * root.motion
	cam=Vector2(origin+sin(t*174)*shake,cos(t*152)*shake*0.66)
	veil.set_shader_parameter("clock",t)
	veil.set_shader_parameter("travel",origin)
	veil.set_shader_parameter("fog",mist)
	veil.set_shader_parameter("weight",0.18)
	veil.set_shader_parameter("horizon",0.887+0.004*sin(t*1.17))
	veil.set_shader_parameter("water",chapter in [0,2] or w.index in [15,28,31])
	veil.set_shader_parameter("furnace",chapter==3)
	veil.set_shader_parameter("strength",[.084,.158,.162,.042,.145,.081,.093,.073][chapter])
	veil.set_shader_parameter("tint",mist.lerp(lit,[.12,.59,.0,.83,.48,.69,.21,.79][chapter]))
	veil.set_shader_parameter("slant",[.36,-.31,.48,-.42,.32,-.52,.37,-.35][chapter])
	_background()
	if w.hidden_room:
		_rose_window()
	_decor()
	plume_index=0
	for f in w.pads:
		if f.x+f.w>cam.x-60 and f.x<cam.x+1660 and f.gone<=0:
			_platform(f)
	for h in w.hazards:
		if absf(h.at.x-cam.x-800)<1040:
			_hazard(h)
	for i in range(plume_index,plumes.size()):
		plumes[i].hide()
	_objects()

static func assets_for(run):
	# Upload the large atlases at the transition so first use of an attack,
	# encounter or gate never has to open a PNG from disk.
	var assets=["omens","perches","viaduct","tombs","courier","iria_rig","iria_silk","relics"]
	if not run.arena:
		assets.append("pilasters")
	if run.chapter in [0,1,2,4,7]:
		assets.append("eaves")
	assets.append(Book.backdrop(run.index))
	if run.arena:
		assets.append(Book.REGIONS[run.chapter][6])
	else:
		assets.append("gate")
	for a in run.actors:
		if a.kind in ["folio","gill"]:
			assets.append("folio")
		elif a.kind in ["scarab","gargoyle"]:
			assets.append("gargoyles")
		elif a.kind in ["moth","crow"]:
			assets.append("wings")
		elif a.kind in ["spider","cantor"]:
			assets.append("creatures")
		elif a.kind in ["wraith","knight"]:
			assets.append("guard")
		else:
			assets.append("hunger")
	if run.chapter in [0,1,6]:
		assets.append_array(["trees","reeds"])
	if run.chapter==2:
		assets.append("stacks")
	if run.chapter==6:
		assets.append("frost")
	if run.chapter==7:
		assets.append("machine")
	if run.chapter in [3,5]:
		assets.append_array(["machine","kiln"])
	if run.index in [1,9,17,29]:
		assets.append("cloister")
	if run.chapter>=2:
		assets.append("sanctum")
	return assets

func prepare(run):
	var assets=assets_for(run)
	for k in textures.keys():
		if k not in assets and k!="cover":
			textures.erase(k)
	for k in assets:
		tex(k)

func _background():
	var name=Book.backdrop(w.index)
	var k=clampf(origin/maxf(1,w.width-1600),0,1)
	if w.arena:
		k=0.50
	var scale_f = [1.0,1.21,1.10,1.04][w.index%4]
	if Book.PANORAMAS.has(w.index):
		scale_f=1.024
	var view=Vector2(2240,938)*scale_f
	var tint=[Color("d5dfe9"),Color("9eafc8"),Color("c4ced8"),Color("b4c9ea")][w.index%4]
	if Book.PANORAMAS.has(w.index):
		tint=Color("c9d8ea")
		if w.index in [5,6,7,13,17,18,19,21,25,26]:
			tint=Color("9db0cc")
		if w.index in [15,28,29,30]:
			tint=Color("c8b3bc")
	image(name,Rect2(Vector2(-(view.x-1600)*k,-(view.y-900)*0.41)-Vector2(12,12),view+Vector2(24,24)),tint)
	if w.index==2 and root.motion>0.5:
		var beat=fmod(t+2.4,8.3)
		var flash=maxf(0.0,0.37-beat*1.46)+maxf(0,0.21-absf(beat-0.34)*2.68)
		if flash>0:
			draw_rect(FULL,Color("b5ceff",flash))
	if w.index in [1,9,17,29]:
		for i in range(-1,8):
			var u=i*1540.0-origin*0.47
			if u>-1610 and u<1640:
				image("cloister",Rect2(u,-125,1588,1030),Color("708a9ec8") if chapter==0 else Color("514366b0"))
	for i in 8:
		var fx = fposmod(i*517.0-origin*0.23+t*15.0,2420.0)-410
		glow(Vector2(fx,609+sin(t*0.17+i*2)*104),652,mist,0.31,0.22)
	for i in 9:
		var z = 0.54 + 0.30*sin(i*8.7)
		var at = Vector2(fposmod(i*437-t*39*z-origin*0.14,2120)-253,144+sin(i*341.0)*80+sin(t+i)*21)
		if chapter in [0,1,6,7]:
			var lift = sin(t*6.6+i)*6*z
			var a=Color("0c1a2da1")
			line(at,at+Vector2(12*z,lift),a,1.8)
			line(at,at+Vector2(-10*z,lift),a,1.6)

func _decor():
	_layers()
	if w.index in [0,1,4,5,6,24]:
		for i in range(-1,12):
			var x = 171+i*706-cam.x*0.6 + sin(i*21)*125
			if x< -500 or x>2100:
				continue
			if i%3==1:
				_tomb(Vector2(x,958),627+sin(i*44)*139,2,Color("45547082"))
			else:
				_tree(Vector2(x,895),790+sin(i*43)*152,i,Color("485668b7"))
	for i in w.lights:
		if absf(i.x-cam.x-800)<1020:
			if chapter in [2,4,7]:
				_ornament(i-cam+Vector2(0,3),257,0,Color("babbcc"))
			else:
				_tomb(i-cam+Vector2(0,5),299,3,Color("bdc7d5"))
	for f in w.pads:
		if f.kind!="stone" or f.x+f.w<cam.x-250 or f.x>cam.x+1900:
			continue
		var base=Vector2(f.x,f.y)-cam
		if chapter in [2,3,4,5,7]:
			_ledge_decor(f,base)
			continue
		if w.arena:
			for s in [1,-1]:
				_tomb(base+Vector2(800+747*s,13),517,0,Color("617286"),-s)
			continue
		var j=int(f.id)
		if j==0:
			_tomb(base+Vector2(-7,5),524,0,Color("707d8c"))
			_tomb(base+Vector2(472,4),109,1,Color("727884"))
		elif j%2==1:
			_tomb(base+Vector2(f.w*0.52,5),258,0,Color("647082"),1 if j%3 else -1)
		else:
			_tomb(base+Vector2(f.w*0.24,3),128,1,Color("767989"))
	if w.hidden_room:
		for exit in w.exits:
			_arch(exit-cam)
	elif w.rune != Vector2.INF and absf(w.rune.x-cam.x-800)<1000:
		if w.revealed:
			_arch(w.rune-cam)
		else:
			_landmark(w.rune-cam)
	if not w.hidden_room and not w.arena and cam.x>w.width-2080:
		var p=Vector2(w.width-138,w.pads[w.road_count-1].y)-cam
		glow(p-Vector2(0,100),203,lit,0.35,1.51)
		image("gate",Rect2(p-Vector2(214,557),Vector2(428,564)))
		for d in [-1,1]:
			glow(p+Vector2(d*131,-248),124,AMBER,0.55)
		jewel(p-Vector2(0,149+8*sin(t*4)),14,GOLD)

func _landmark(base: Vector2):
	if w.index % 4 == 1:
		var top = base - Vector2(0,w.Hollows.CHIME_HEIGHT)
		line(Vector2(top.x,-5),top,Color("362a36"),3)
		line(top-Vector2(25,20),top+Vector2(25,-20),GOLD,3)
		for j in range(-1,2):
			var tip = top+Vector2(j*19,24-abs(j)*15+4*sin(t*2+j))
			line(top+Vector2(j*19,-20),tip,INK,8)
			line(top+Vector2(j*19,-20),tip,Color("bdd6df"),4)
			jewel(tip,6,GOLD)
		glow(top,71,AQUA,0.24+0.11*sin(t*3))
		return
	if w.index % 4 == 2:
		var edge = base - Vector2(0,7)
		line(edge-Vector2(55,0),edge+Vector2(55,0),INK,15)
		for side in [-1,1]:
			line(edge+Vector2(side*12,-5),edge+Vector2(side*52,-5),GOLD,2)
		var crack = PackedVector2Array([edge+Vector2(10,-17),edge+Vector2(-5,-6),edge+Vector2(4,-4),edge+Vector2(-9,6)])
		draw_polyline(crack,INK,8,true)
		draw_polyline(crack,AQUA,3,true)
		for j in 4:
			var f = fposmod(t*0.6+j*0.25,1.0)
			jewel(edge+Vector2(11*sin(j*5+t),-12-57*f),4*(1-f),GOLD)
		return
	# The grave on the Salt Road and the loft above the span are already
	# part of the scenery. Use local materials for the other districts.
	match chapter:
		1:
			var fruit = base - Vector2(0,w.Hollows.FRUIT_HEIGHT)
			var stem = fruit + Vector2(5,-22)
			line(Vector2(stem.x-18,-4),stem,Color("443331"),4)
			line(stem,fruit,Color("493630"),3)
			line(stem,stem+Vector2(13,6),Color("778251"),6)
			draw_circle(fruit-Vector2(0,6),7,Color("b99359"),true,-1,true)
			draw_circle(fruit+Vector2(0,3),11,Color("bf995e"),true,-1,true)
			draw_circle(fruit-Vector2(4,2),5,Color("e7c481"),true,-1,true)
		2:
			_shelf(base+Vector2(0,4),148,1,Color("798da6"))
			relic(3,base-Vector2(0,159),48,Color("66889f"))
		3:
			var edge = base-Vector2(0,8)
			line(edge-Vector2(47,0),edge+Vector2(47,0),Color("573835"),17)
			for side in [-1,1]:
				line(edge+Vector2(side*6,-7),edge+Vector2(side*46,-7),Color("bf8150"),2)
				draw_circle(edge+Vector2(side*38,0),3,Color("916449"))
			draw_polyline(PackedVector2Array([edge+Vector2(5,-9),edge-Vector2(4,0),edge+Vector2(2,7)]),INK,4,true)
		4:
			for i in range(-2,3):
				_ornament(base+Vector2(i*24,6),151-abs(i)*27,2,Color("877794"))
		5:
			var center = base-Vector2(0,73)
			_machine(0,center,158,t*0.13,Color("988879"))
			draw_circle(center,44,Color("211d24"),true,-1,true)
			ring(center,44,Color("bc9867"),2)
			for i in 12:
				var dir = Vector2.UP.rotated(i*TAU/12)
				line(center+dir*36,center+dir*41,GOLD,2)
			line(center,center+Vector2.UP.rotated(TAU*w.entrance.elapsed/w.Hollows.TURN)*34,GOLD,3)
		7:
			_chain(Vector2(base.x,-8),base-Vector2(0,115),9,Color("432e30"))
			relic(0,base-Vector2(0,101),62,Color("9a7278"),-0.12)

func _rose_window():
	# Use the district painting as the light behind a wheel of leaded glass.
	draw_rect(FULL,Color("090d29",0.48))
	var c = Vector2(800+(w.width*0.5-origin-800)*0.24,330)
	glow(c,550,AQUA,0.27)
	var rim = Color(GOLD,0.44)
	var count = 8+chapter*2+w.index%4
	for radius in [88,105,257,279,293]:
		ring(c,radius,Color(INK,0.75),8)
		ring(c,radius,rim,1.6)
	for j in count:
		var dir = Vector2.UP.rotated(TAU*j/count)
		var petal = PackedVector2Array()
		for i in 33:
			var a = TAU*i/32
			petal.append(c+dir*(181+76*cos(a))+dir.orthogonal()*sin(a)*412/count)
		draw_colored_polygon(petal, Color(mist if j%2 else lit,0.2))
		draw_polyline(petal,Color(INK,0.79),7,true)
		draw_polyline(petal,rim,1.4,true)
		jewel(c+dir*286,8,GOLD)
		glow(c+dir*181,62,lit,0.19)
	for j in 8:
		var at = c+Vector2.UP.rotated(TAU*j/8)*95
		var found = w.magic.secrets & (1 << (j + 8 * (w.index % 4)))
		jewel(at,10,AQUA if found else GOLD)
		if not found:
			jewel(at,7,INK)
	glow(c,132,INK,0.88)
	relic(0,c,106,Color("cddef4"),sin(t*1.3)*0.1)
	for j in 52:
		var at = c+Vector2(sin(j*74+t*0.51)*351,344-fposmod(t*58+j*139,678))
		jewel(at,2.8,Color(AQUA,0.65))
		glow(at,19,AQUA,0.36)

func _arch(base):
	if absf(base.x-800)>984:
		return
	var c = base-Vector2(0,93)
	glow(c,164,INK,0.95,1.5)
	image("gate",Rect2(base-Vector2(110,284),Vector2(220,290)),Color("b9c8e4"))
	glow(c,81,AQUA,0.48+sin(t*2)*0.09,1.65)
	for d in [-1,1]:
		var curve = PackedVector2Array([base+Vector2(d*42,0),c+Vector2(d*42,-6)])
		for j in 16:
			var a = j*PI/30
			curve.append(c+Vector2(d*42*cos(a),-6-72*sin(a)))
		draw_polyline(curve,Color(AQUA,0.83),1.8,true)
		jewel(c+Vector2(d*42,-6),6,GOLD)
	for i in 12:
		var u = fposmod(t*0.48+i*0.231,1.0)
		var p = base+Vector2(32*sin(i*12.5+t*2)*sin(u*PI),-154*u)
		jewel(p,4.5,Color(WHITE,sin(u*PI)))
		glow(p,22,AQUA,0.47)
	var tip = c-Vector2(0,95+sin(t*3)*4)
	jewel(tip,14,GOLD)
	jewel(tip,10,INK)
	jewel(tip,6,AQUA)

func _platform(f):
	var x=f.x-cam.x
	var y=f.y-cam.y
	if f.kind=="stone":
		var n=ceili(f.w/960.0)
		var span=f.w/n
		for i in n:
			var ht=clampf(span*0.51,320,540)
			var key="viaduct"
			var top=0.116
			var tint=Color("c8ced5")
			if chapter in [3,5]:
				key="kiln"
				top=0.226
				tint=Color("e9c4af") if chapter==3 else Color("d8ddee")
			elif chapter==6:
				key="frost"
				top=0.131
				tint=Color("dce7ff")
			var end=y+(1.0-top)*ht
			# The final straight sections of the piers continue down into fog.
			if end<914:
				piece(key,Rect2(0,809,1774,78),Vector2(x+i*span-1,end-1),Vector2(span+2,915-end),Vector2.ZERO,tint)
			image(key,Rect2(x+i*span-1,y-top*ht,span+2,ht),tint)
	else:
		var type = {"wood":2,"rail":3,"lift":3,"grate":3,"fall":0,"ledge":1}.get(f.kind,0)
		if f.kind in ["lift","rail"]:
			for a in [x+31,x+f.w-31]:
				_chain(Vector2(a,y+15),Vector2(a,-64),8,Color("221e22cb"))
				glow(Vector2(a,y+5),52,AMBER,0.59)
		var r=[Rect2(20,57,1214,333),Rect2(13,425,1227,221),Rect2(9,704,1236,243),Rect2(5,967,1243,215)][type]
		var a=[0.339,0.15,0.205,0.236][type]
		var sz=Vector2(f.w+6,clampf(f.w/1200.0,0.29,0.62)*r.size.y)
		piece("perches",r,Vector2(x-3,y),sz,Vector2(0,a))
		if f.kind=="fall":
			glow(Vector2(x+f.w/2,y),f.w*0.58,RED,0.18+minf(f.wait,0.5),0.11)
	Stonework.draw(self,f,x,y)
	line(Vector2(x+4,y),Vector2(x+f.w-4,y),Color("ebf9ff88"),1.65)
	Stonework.material(self,f,x,y)


func _objects():
	for seal in w.locks:
		_lock(seal)
	for i in w.items:
		var at=i.p-cam
		if at.x< -151 or at.x>1751:
			continue
		if i.kind=="rest":
			var col=AQUA if i.used else GOLD
			_tomb(at,153,2,Color("a1aebb"))
			glow(at-Vector2(0,86),164,col,0.6)
			relic(0,at-Vector2(0,81),69)
			continue
		if i.kind=="bell":
			var col=AQUA if i.used else GOLD
			var swing=sin((t-i.timer)*18)*exp(-2.3*(t-i.timer)) if i.used else 0.06*sin(t*2)
			_chain(at-Vector2(0,51),Vector2(at.x,-60),7,Color("130d20c4"))
			glow(at,117,col,0.59)
			ring(at,65+sin(t*3)*3,Color(col,0.75),1.6)
			relic(0,at,100,Color("8de4de") if i.used else Color.WHITE,swing)
			jewel(at+Vector2(0,69),10,col)
			continue
		if i.used:
			continue
		at.y += sin(t*3.4+i.phase)*7
		match i.kind:
			"echo":
				glow(at,156,GOLD,0.66)
				for j in 3:
					var phase = fposmod(t*0.56+j/3.0,1.0)
					ring(at,22+phase*54,Color(AQUA,1-phase),2)
				relic(0,at,53,WHITE,0.21*sin(t*3))
			"font":
				var peak = at-Vector2(0,32)
				_tomb(i.p-cam+Vector2(0,83),81,2,Color("c2dae8"))
				glow(peak,152,AQUA,0.78)
				for j in 3:
					var a = t*1.7+j*TAU/3
					draw_arc(peak,45,a,a+1.55,24,WHITE,1.9,true)
					jewel(peak+Vector2.RIGHT.rotated(a)*45,7,GOLD)
				jewel(peak,34,INK,0.54)
				jewel(peak,30,AQUA,0.54)
				jewel(peak,22,Color("4569be"),0.49)
				jewel(peak,15,WHITE,0.39)
			"letter":
				glow(at,102,GOLD,0.62)
				ring(at,41,Color(GOLD,0.69))
				relic(2,at,34,Color.WHITE,-0.19)
			"lamp":
				var mount=at-Vector2(0,33)
				line(mount,Vector2(mount.x,-10),Color("131523a6"),2.6)
				for j in 6:
					var join=mount-Vector2(0,j*9)
					line(join,join-Vector2(0,6),Color("967d59c8"),2.2)
				glow(at,128,AMBER,0.59)
				relic(3,at,78,Color.WHITE,0.11*sin(t*2.1))
				glow(at+Vector2(0,11),32,GOLD,0.54)
				glow(at+Vector2(0,120),94,AMBER,.23,.11)
			"heart":
				glow(at,94,RED,0.5)
				relic(1,at,60)
			_:
				glow(at,67,AQUA,0.75)
				jewel(at,18,AQUA)
				jewel(at,12,WHITE,0.5)
	for i in w.rings.size():
		var at=w.rings[i]-cam
		if absf(at.x-800)>1050:
			continue
		_chain(at,Vector2(at.x,-50),12,Color("2b2725"))
		var near=1.-smoothstep(260.,532.,w.p.distance_to(w.rings[i]))
		var linked=w.hook==i
		var color=AQUA if linked else GOLD
		glow(at,164,color,.35+.38*near)
		relic(0,at,104,Color.WHITE,w.bell_angle(i))
		ring(at+w.LOOP,w.LOOP_RADIUS,GOLD,5)
		glow(at+w.LOOP,56,color,0.85)
		if near>0:
			for j in 3:
				var alpha=t*1.3+TAU*j/3
				draw_arc(at+w.LOOP,44+7*sin(t*4),alpha,alpha+1.17,22,Color(color,.81*near),2,true)

func _hazard(h):
	var at = h.at-cam
	if h.kind in ["jet","tide"]:
		_jet(at,h)
	elif h.kind in ["ray","bolt"]:
		_beam(at,h)
	elif h.kind=="saw":
		var base=h.p-cam
		line(base,base-Vector2(0,292),INK,11)
		line(base,base-Vector2(0,292),Color("9f773e"),2)
		glow(at,136,RED,0.48)
		_machine(2,at,h.size*2.25,t*3.4)
	elif h.kind=="weight":
		var pivot = h.p-cam-Vector2(0,526)
		_chain(at,pivot,16,INK)
		draw_circle(pivot,18,INK,true,-1,true)
		_chain(pivot,pivot-Vector2(0,389),19,INK)
		glow(at,145,RED,0.62)
		_machine(1,at,153,(pivot-at).angle()+PI/2)
	if h.kind=="thorns":
		var count=int(h.size/15)
		for n in count:
			var a=at+Vector2(-h.size/2+n*15+7,1)
			draw_colored_polygon([a-Vector2(8,0),a+Vector2(8,0),a+Vector2(5,-45)],INK)
			line(a-Vector2(7,0),a+Vector2(5,-45),RED,2)
		glow(at,h.size*0.78,RED,0.45,0.39)

func _machine(index,at,size,rotation,tint=Color.WHITE):
	var region=[Rect2(0,0,625,604),Rect2(629,0,625,598),Rect2(0,602,628,645),Rect2(632,596,622,655)][index]
	piece("machine",region,at,Vector2(size,size),Vector2(0.5,0.5),tint,1,rotation)

func _chain(a: Vector2,b: Vector2,width: float,tint: Color):
	var span=a.distance_to(b)
	if span<2:
		return
	# Keep a constant link pitch on moving chains. Crop the last strip
	# rather than stretching all of the links as the platform rises.
	var chain=preload("res://art/links.svg")
	var start=a if a.y<=b.y else b
	var end=b if a.y<=b.y else a
	var scale_factor=chain.get_width()/width
	var height=chain.get_height()/scale_factor
	var shade_color=Color(.67+tint.r,.65+tint.g,.64+tint.b,tint.a)
	draw_set_transform(start,Vector2.DOWN.angle_to(end-start))
	var offset=0.0
	while offset<span:
		var part=minf(height,span-offset)
		draw_texture_rect_region(chain,Rect2(-width*.5,offset,width,part),Rect2(0.,0.,chain.get_width(),part*scale_factor),shade_color)
		offset+=part
	draw_set_transform(Vector2.ZERO)

func _lock(g):
	var at=g.p-cam
	if g.open or at.x< -200 or at.x>1750 or g.p.x<w.checkpoint.x:
		return
	var seal=at-Vector2(0,199)
	var color=GOLD if g.kind=="vow" else RED
	for d in [-1,1]:
		_chain(seal+Vector2(d*6,0),Vector2(at.x+d*72,-42),13,Color("201c2b"))
		_chain(seal,at+Vector2(d*57,0),13,Color("231b1b"))
	glow(seal,132,color,0.46,2.5)
	line(at,Vector2(at.x,-3),Color(color,0.57),2.1)
	line(at,Vector2(at.x,-3),Color(color,0.16),22)
	draw_circle(seal,42,Color("17101e"),true,-1,true)
	ring(seal,55,Color(color,0.73),1.6)
	ring(seal,43,color,2)
	for i in g.count:
		var a=(i-(g.count-1)*0.5)*20
		jewel(seal+Vector2(a,0),13.5,color)
		jewel(seal+Vector2(a,-1),6,WHITE,0.51)
	for i in 11:
		var spark=at-Vector2(sin(i*15.0+t*3.5)*28,fposmod(238*i+t*91,530))
		glow(spark,26,color,0.51)
		jewel(spark,4.8,color,0.38)

func _ornament(at,height,id,col):
	var region=[Rect2(0,0,426,887),Rect2(429,300,453,587),Rect2(890,0,416,887),Rect2(1308,0,466,887)][id]
	piece("sanctum",region,at,Vector2(height*region.size.x/region.size.y,height),Vector2(0.5,1),col)
	if id<=1:
		glow(at-Vector2(0,height*0.77),height*0.89,AMBER,0.27+0.05*sin(t*13.5+at.x*0.002))


func _shelf(at,height,id,col):
	var r=[Rect2(0,0,878,887),Rect2(884,0,890,887)][id]
	piece("stacks",r,at,Vector2(height*r.size.x/887,height),Vector2(0.5,1),col)

func _layers():
	# Columns, vaults and machines are in deeper planes than the walkable ledges.
	if chapter==2:
		for j in range(-1,12):
			var x=75+j*829.0-cam.x*0.64
			if w.index in [10,11]:
				continue
			if x> -534 and x<2160:
				_shelf(Vector2(x,949),720-283*(j%2)+85*sin(j),absi(j)%2,Color("324356ac"))
		for j in 20:
			var at=Vector2(fposmod(j*351.37-cam.x*0.58-t*56,1905)-120,fposmod(j*157.1+sin(t*0.75+j)*44+t*23,965)-42)
			draw_set_transform(at,sin(j+t*2.2)*0.87,Vector2(1,sin(0.7*t+j*3.0)))
			draw_colored_polygon([Vector2(-13,-11),Vector2(11,-7),Vector2(14,14),Vector2(-10,7)],Color("d1d2ac6f"))
			draw_set_transform(Vector2.ZERO)
	elif chapter in [3,5]:
		if w.index in [15,23]:
			return
		for j in range(-1,20):
			var x=(301 if chapter==3 else 134)+j*508.0-cam.x*0.49
			if x> -640 and x<2250:
				var y=136 if j%2==0 else 751
				var radius=717 if j%3==0 else 429
				var dir=1 if j%2==0 else -1
				if (chapter==5 and w.index!=21) or (j%3==0 and w.index!=13):
					_machine(3 if j%4==0 and chapter==5 else 0,Vector2(x,y),radius,t*0.089*dir,Color("62475899"))
					_machine(0,Vector2(x+radius*0.45,y+254*dir),296,t*-0.186*dir,Color("4c3c409e"))
				if w.index not in [13,21] or j%3==0:
					_chain(Vector2(x-114,988),Vector2(x-114,-66),25,Color("1c1520b1"))
				if w.index not in [21,22]:
					_chain(Vector2(x+176,974),Vector2(x+176,-63),12,Color("221723a8"))
	elif chapter in [4,7]:
		for j in range(-1,16):
			var x=79+j*716.0-cam.x*0.62
			if x> -354 and x<1955:
				if (w.arena and absf(x-800)<490) or w.index in [17,30]:
					continue
				if j%3==0:
					_ornament(Vector2(x,968),913,3,Color("704d60df"))
				else:
					_ornament(Vector2(x,371+84*sin(j)),568,2,Color("ab7c8cba"))

func _ledge_decor(f,base):
	var dir=1 if f.id%2 else -1
	if chapter==2:
		var position_x=0 if f.id==0 else 0.72*f.w
		_shelf(base+Vector2(position_x,9),382 if f.id%2==0 else 214,1,Color("59657a"))
		_ornament(base+Vector2(position_x+90,3),99,1,Color("d2e2e7"))
		if w.arena:
			_shelf(base+Vector2(f.w+72,20),606,0,Color("627170"))
	elif chapter in [3,5]:
		_machine(0,base+Vector2(f.w*0.33,71),259,t*0.45*dir,Color("846553"))
		_machine(0,base+Vector2(f.w*0.33+149,61),122,-t*1.12*dir,Color("693635"))
		_ornament(base+Vector2(f.w-124,4),82,1,Color("e3b093"))
	else:
		for j in 4:
			var height=97+22*sin(f.id*6+j*32)
			_ornament(base+Vector2(f.w*(0.09 if j<2 else 0.74)+j%2*74,3),height,1,Color("eac2a9"))
		if w.arena:
			for d in [-1,1]:
				_tomb(base+Vector2(800+760*d,13),566,0,Color("906473"),-d)
		elif f.id==0:
			_tomb(base+Vector2(18,7),445,0,Color("92677b"))
		elif f.id%3==0:
			_ornament(base+Vector2(f.w*0.35,5),250,0,Color("dfbaa8"))

func _jet(at,h):
	var ink=h.kind=="tide"
	var col=AQUA if ink else AMBER
	var r=h.size*0.5
	var power=h.warn
	line(at-Vector2(r+5,-1),at+Vector2(r+5,1),INK,10)
	line(at-Vector2(r,1),at+Vector2(r,1),col,2.7)
	if power<=0:
		return
	glow(at,h.size*1.6,col,0.59*power,0.51)
	if h.live:
		glow(at-Vector2(0,h.high/2),h.size*1.32,col,0.72,1.6)
	for i in 19:
		var k=(i-9)/9.0
		var l=Vector2(k*r,0)
		var off=sin(t*9.8+i*9)*16
		var b=at+l
		var tip=b-Vector2(off,fposmod(t*270+i*18,h.high*1.25)*power)
		line(tip,tip-Vector2(2,7),Color(WHITE,power*0.86),2.0)
	if plume_index<plumes.size():
		var plume=plumes[plume_index]
		plume_index+=1
		var ht=h.high*1.39 if h.live else 36*power
		plume.size=Vector2(h.size*1.49,ht)
		plume.position=at-Vector2(plume.size.x/2,ht)
		plume.material.set_shader_parameter("spring",ink)
		plume.material.set_shader_parameter("clock",t+h.clock)
		plume.show()

func _beam(at,h):
	var col=Color("ff8db1") if h.kind=="ray" else Color("8ccdfb")
	var hi=Vector2(at.x,-24)
	glow(at,85,col,0.47)
	jewel(at,12,col,2.4)
	if h.warn<=0:
		return
	line(at,hi,Color(col,h.warn*0.64),2)
	line(at,hi,Color(col,h.warn*0.19),h.size)
	for d in [-1,1]:
		line(at+Vector2(h.size*d*0.5,0),hi+Vector2(h.size*d*0.5,0),Color(col,0.62*h.warn),1.4)
	if h.live:
		if h.kind=="bolt":
			_lightning(at,hi,col)
		else:
			line(at,hi,Color(col,0.82),h.size*0.85)
			line(at,hi,WHITE,h.size*0.45)
		glow(hi.lerp(at,0.6),179,col,0.52,4.1)
		glow(at,180,WHITE,0.98)

func _lightning(a,b,col):
	for j in 3:
		var path=PackedVector2Array([a])
		for i in range(1,29):
			var v=a.lerp(b,i/29.0)
			var offset=sin(floor(t*16)*81.7+i*275.48+j*5.3)*28
			v.x+=offset*sin(i*0.71)
			if (i+j*11)%9==0:
				var fork=v+Vector2(offset*1.5,-36)
				draw_polyline([v,fork,fork+Vector2(offset*1.8,-7),fork+Vector2(offset*3,-85)],Color(col,0.8),1.5,true)
			path.append(v)
		path.append(b)
		draw_polyline(path,Color(col,0.18),32,true)
		draw_polyline(path,Color(col,0.72),9,true)
		draw_polyline(path,WHITE,3,true)




