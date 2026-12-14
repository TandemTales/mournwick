extends "res://code/magic.gd"

var stage
var surge
var lit

func _ready():
	super()
	stage=get_parent()
	root=stage.root
	surge=stage.surge
	beams=stage.beams

func _draw():
	w=root.game
	if w==null:
		return
	t=w.time
	cam=stage.cam
	chapter=w.chapter
	lit=stage.lit
	_effects()
	_near()
	shade_edges(0.91)
	if w.hurt>0:
		draw_texture_rect(shade,Rect2(-265,-127,2130,1154),false,Color(RED,w.hurt))
	if w.flash>0:
		draw_rect(FULL,Color(WHITE,w.flash*root.motion))

func _effects():
	_cast_light()
	if w.magic.ward>0:
		var center=w.center()-cam
		var tint=Color("e6bdff")
		var a=minf(1.0,w.magic.ward*2)
		glow(center,107,tint,0.11*a)
		ring(center,79,Color(tint,0.32*a),1.4)
		draw_arc(center,84,-PI/2,-PI/2+TAU*w.magic.ward/8,64,Color(tint,0.91*a),2.7,true)
		for j in 8:
			var angle=j*TAU/8+t*0.7
			var point=center+Vector2.RIGHT.rotated(angle)*79
			jewel(point,7,Color(WHITE,a))
			draw_arc(center,74,angle+0.08,angle+0.68,12,Color(tint,0.6*a),1.5,true)
			glow(point,32,tint,0.4*a)
	if w.ringing>.11 and w.ringing<.594:
		var f=clampf((.61-w.ringing)/.5,0.,1.)
		var center=w.center()-cam
		var opacity=sin(f*PI)
		var radius=515*(1.-pow(1.-f,2))
		for j in 36:
			var angle=TAU*j/36.+.41*f
			var normal=Vector2.RIGHT.rotated(angle)
			var point=center+normal*radius
			line(point,point-normal*(36. if j%3 else 86.),Color(AQUA,opacity*.56),1.6)
			if j%3==0:
				jewel(point,9.*opacity,Color(WHITE,opacity))
				draw_arc(center,radius-21.,angle+.031,angle+PI/6.-.035,26,Color(AQUA,opacity*.54),2.3,true)
				glow(point,93,AQUA,.48*opacity)
		glow(center,359,AQUA,.19*opacity)
	for q in w.effects:
		var f=q.age/q.duration
		var at=q.p-cam
		match q.kind:
			"star":
				var alpha=1.0-f
				line(Vector2(at.x,0),at,Color(q.color,0.28*alpha),q.size*0.93*alpha)
				line(Vector2(at.x,0),at,Color(WHITE,alpha),q.size*0.19*alpha)
				glow(at,198,q.color,alpha)
				jewel(at,110*alpha,WHITE,0.19)
				jewel(at,14*alpha,WHITE,5.1)
			"mend":
				for i in 7:
					var point=at+Vector2(sin(i*5.1+f*3)*61,67-155*f+i*4)
					line(point-Vector2(0,10),point+Vector2(0,10),Color(q.color,1-f),3.5)
					line(point-Vector2(7,0),point+Vector2(7,0),Color(q.color,1-f),3.5)
					glow(point,47,q.color,0.69*(1-f))
			"frost","bloom":
				var bloom=q.kind=="bloom"
				var radius=q.size*(1.0-f if bloom else 1.-pow(1.-f,3))
				for i in 32:
					var angle=TAU*i/32.+f*0.7
					var ray=Vector2.RIGHT.rotated(angle)
					var point=at+ray*radius
					var col=Color(q.color,sin(PI*f))
					line(point,point-ray*46,col,2.5)
					for d in [-1,1]:
						line(point-ray*29,point-ray.rotated(d*1.22)*16,col,2.1)
					glow(point,81,q.color,0.31*col.a)
					if bloom:
						draw_arc(point,31,angle-PI/2,angle+PI/2,14,col,2.4,true)
			"spark":
				glow(at,q.size*5,q.color,(1.0-f)*0.42)
				line(at,at-q.v*0.038,Color(q.color,1-f),q.size)
			"wave":
				ring(at,q.size*(1.0-(1.0-f)*(1.0-f)),Color(q.color,(1-f)*0.86),1+(1-f)*3)
			"slash":
				for angle in [0.8,2.25]:
					var off=Vector2.RIGHT.rotated(angle)*q.size*(1.0-f)
					line(at-off,at+off,Color(q.color,1.0-f),4*(1.0-f)+0.5)
				glow(at,103,GOLD,(1-f)*0.94)

func _near():
	_underbrush()
	if chapter==6:
		_snow()
	surge.hide()
	if w.chase>-990:
		var edge=w.chase-cam.x
		if edge> -364:
			if chapter==1:
				for j in 3:
					_tree(Vector2(edge-392,1080-j*310),875,j,Color("160f1c"))
			surge.position.x=edge-600
			surge.material.set_shader_parameter("clock",t)
			surge.material.set_shader_parameter("frost",1.0 if chapter==6 else 0.0)
			surge.material.set_shader_parameter("density",0.54 if chapter==1 else 1.0)
			surge.material.set_shader_parameter("depths",Color({1:"152018",2:"0e3448",6:"748ead",7:"440719"}[chapter]))
			surge.material.set_shader_parameter("tint",Color({1:"648651",2:"acefe8",6:"f0f8ff",7:"ee4423"}[chapter]))
			surge.show()
			glow(Vector2(edge-66,510),221,lit,0.39,4.61)
	if chapter==1:
		for j in 78:
			var u=Vector2(fposmod(j*513.35+sin(t+j)*46-t*60-cam.x*1.16,1730)-80,fposmod(j*819.76+t*43,963)-31)
			var petal=Vector2.RIGHT.rotated(t*1.7+j)*3.3
			line(u-petal,u+petal,Color("ffe6dda5"),2+sin(t*5+j))
	for i in 86:
		var z=0.62+fposmod(i*4.897,1.0)
		var a=Vector2(fposmod(i*718.36-cam.x*z+t*24*z,1820.0)-92,fposmod(i*319.3+sin(t+i)*14-t*24*z,980)-30)
		var alpha=(0.44+sin(i+t*1.8)*0.28)
		glow(a,9*z,lit,alpha*0.65)
		draw_circle(a,1.24*z,Color(WHITE,alpha))
	if chapter==3:
		for i in 126:
			var rise=fposmod(t*134+i*883.53,950)
			var a=Vector2(fposmod(i*819.94-cam.x*0.9+t*61+30*sin(t*3+i),1710)-73,918-rise)
			var energy=1.0-rise/965
			glow(a,27,AMBER,0.32*energy)
			line(a,a+Vector2(-4,8),Color(GOLD,energy),1.8)
	if chapter==0:
		for i in 210:
			var vel=1.0+fposmod(i*29.53,1.0)
			var a=Vector2(fposmod(i*935.877-cam.x*vel-t*175*vel,1770)-71,fposmod(i*724.18+t*651*vel,1050)-82)
			line(a,a+Vector2(-5,19)*vel,Color(0.77,0.87,0.98,0.043*vel),0.81)
	if w.arena or chapter not in [0,1,6]:
		return
	for i in range(-1,10):
		var x=i*1541-cam.x*1.19-276
		if x> -600 and x<2200:
			if i%2==0:
				var alpha=.17+.66*smoothstep(174.,622.,absf(x+64.-(w.p.x-cam.x)))
				_tree(Vector2(x,1277),859,i,Color(Color("101222"),alpha))
			else:
				_tomb(Vector2(x,1002),261,1,Color("191b29"))

func _snow():
	var drift= -103*cos(t*1.3)
	for i in 219:
		var z=0.41+fposmod(32.971*i,1.36)
		var a=Vector2(fposmod(i*563.39-cam.x*z+drift*z+23*sin(t+i*2.1),1790)-93,
			fposmod(i*213.97+t*101*z+17*sin(t*1.2+i),1040)-74)
		var alpha=(0.19+0.23*z)*(0.78+0.18*sin(t*3+i))
		line(a,a+Vector2(w.wind*0.077,3.72)*z,Color("ebf5ff",alpha),1.6*z)
		if i%4==0:
			glow(a,7*z,WHITE,alpha)
	for j in 7:
		var peak=0.26*absf(w.wind)/56.0
		glow(Vector2(fposmod(j*724+drift*3-cam.x*0.42,2500)-425,129+j*116+17*sin(j+t)),651,lit,peak,0.086)


func _underbrush():
	if chapter not in [0,1]:
		return
	var x=fposmod(-cam.x*1.29,1000)-1000
	for j in 3:
		var r=Rect2(0,0 if chapter==0 else 455,1774,421)
		piece("reeds",r,Vector2(x+1000*j,987),Vector2(1040,192+sin(j*3.2+cam.x*0.002)*17),Vector2(0,1),Color("23334ad6"))


