extends Node2D

const Book = preload("res://code/chronicle.gd")
const WHITE = Color("fff3d6")
const GOLD = Color("e9c387")
const AMBER = Color("ff9f46")
const AQUA = Color("94f4ed")
const INK = Color("070d18")
const RED = Color("ff5735")
const FULL = Rect2(0,0,1600,900)
const BIG = preload("res://type/Cinzel.ttf")
const TEXT = preload("res://type/Spectral-Regular.ttf")
const IT = preload("res://type/Spectral-Italic.ttf")
static var textures = {}
static var aura
static var shade
var root
var t = 0.0

func _ready():
	root = get_parent()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if aura == null:
		aura = gradient([1.0,0.52,0.19,0.046,0.0])
		shade = gradient([0.0,0.0,0.045,0.33,0.97])

func gradient(alphas: Array):
	var tex = GradientTexture2D.new()
	tex.width = 384
	tex.height = 384
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5,0.5)
	tex.fill_to = Vector2(1.0,0.5)
	var g = Gradient.new()
	g.offsets=PackedFloat32Array([0,0.18,0.42,0.73,1])
	g.colors=PackedColorArray(alphas.map(func(a):return Color(1,1,1,a)))
	tex.gradient=g
	return tex

func tex(key: String):
	if not textures.has(key):
		textures[key] = load("res://art/"+key+".png")
	return textures[key]

func image(key: String, dest: Rect2, color: Color=Color.WHITE) -> void:
	draw_texture_rect(tex(key),dest,false,color)

func piece(key: String, region: Rect2, at: Vector2, size: Vector2, pivot: Vector2, tint: Color=Color.WHITE, face: float=1.0, angle: float=0) -> void:
	draw_set_transform(at,angle,Vector2(face,1))
	draw_texture_rect_region(tex(key),Rect2(-pivot*size,size),region,tint,false,true)
	draw_set_transform(Vector2.ZERO)

func relic(n: int, at: Vector2, height: float, tint: Color=Color.WHITE, angle: float=0.0) -> void:
	var r=[Rect2(109,1,416,624),Rect2(646,2,584,615),Rect2(18,711,602,445),Rect2(784,627,311,627)][n]
	piece("relics",r,at,r.size*height/r.size.y,Vector2(0.5,0.5),tint,1,angle)

func glow(at: Vector2, radius: float, color: Color, power: float=1, aspect: float=1.0) -> void:
	var sz = Vector2(radius,radius*aspect)
	draw_texture_rect(aura,Rect2(at-sz,sz*2),false,Color(color,power))

func line(a: Vector2,b: Vector2,col: Color,w: float=1.0):
	draw_line(a,b,col,w,true)

func ring(at: Vector2,r: float,col: Color,w: float=1.0):
	draw_arc(at,r,0,TAU,80,col,w,true)

func jewel(at: Vector2, r: float, col: Color, wide: float=0.7):
	var pts=PackedVector2Array([at+Vector2(0,r),at+Vector2(r*wide,0),at-Vector2(0,r),at-Vector2(r*wide,0)])
	draw_colored_polygon(pts,col)
	pts.append(pts[0])
	draw_polyline(pts,Color(col,col.a*0.65),1.1,true)

func label(message: String, point: Vector2, size: int=28, color: Color=WHITE, font: Font=BIG, alignment: float=0.5, shadow: bool=true):
	var x = font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var a = (point-Vector2(x*alignment,0)).round()
	if shadow:
		draw_string_outline(font,a+Vector2(0,1),message,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color(INK,0.52*color.a))
	draw_string(font,a,message,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func shade_edges(amount: float=0.82):
	draw_texture_rect(shade,Rect2(-303,-206,2206,1312),false,Color(INK,amount))

