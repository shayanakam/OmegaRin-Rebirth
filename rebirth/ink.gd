extends Node2D
## Shared paint vocabulary for the stage, actors and interface. Units are design pixels.
const NIGHT := Color("0a0918")
const WHITE := Color("fff3d4")
const GOLD := Color("ffc477")
const RED := Color("ff395e")
const ICE := Color("69faf5")
const BLUE := Color("69bfff")
const MUTE := Color("aaa6c1")
static var face: SystemFont
static var title: SystemFont
static var jp: SystemFont
static var mono: SystemFont
static var pool: GradientTexture2D
var dice := RandomNumberGenerator.new()

func _init() -> void:
	if face: return
	face=SystemFont.new()
	face.font_names=["Bahnschrift","Segoe UI","DejaVu Sans"]
	face.font_weight=600
	title=SystemFont.new()
	title.font_names=["Impact","Arial Narrow","DejaVu Sans"]
	title.font_weight=800
	jp=SystemFont.new()
	jp.font_names=["Yu Gothic","Microsoft YaHei","Noto Sans CJK JP"]
	jp.font_weight=700
	mono=SystemFont.new()
	mono.font_names=["Consolas","DejaVu Sans Mono"]
	pool=GradientTexture2D.new()
	pool.width=192
	pool.height=192
	pool.fill=GradientTexture2D.FILL_RADIAL
	pool.fill_from=Vector2(0.5,0.5)
	pool.fill_to=Vector2(1,0.5)
	var g:=Gradient.new()
	g.offsets=PackedFloat32Array([0,0.13,0.4,0.72,1])
	g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0.72),Color(1,1,1,0.32),Color(1,1,1,0.065),Color(1,1,1,0)])
	pool.gradient=g

func v(x:float,y:float)->Vector2: return Vector2(x,y)
func c(s:String,a:=1.0)->Color: return Color(Color(s),a)
func r(x:float,y:float,w:float,h:float,col:Color)->void:
	draw_rect(Rect2(x,y,w,h),col)
func l(x:float,y:float,u:float,z:float,col:Color,width:=1.0)->void:
	draw_line(v(x,y),v(u,z),col,width,true)
func dot(x:float,y:float,radius:float,col:Color)->void:
	draw_circle(v(x,y),radius,col,true,-1,true)
func ring(x:float,y:float,radius:float,col:Color,width:=1.0)->void:
	draw_arc(v(x,y),radius,0,TAU,48,col,width,true)
func oval(pos:Vector2,rad:Vector2,col:Color)->void:
	if rad.x<0.7 or rad.y<0.25:return
	var pts:=PackedVector2Array()
	for i in 28: pts.append(pos+Vector2.from_angle(i*TAU/28)*rad)
	draw_colored_polygon(pts,col)
func poly(a:Array,col:Color)->void:
	var pts:=PackedVector2Array()
	for i in range(0,a.size(),2): pts.append(v(a[i],a[i+1]))
	draw_colored_polygon(pts,col)
func glow(x:float,y:float,w:float,h:float,col:Color)->void:
	draw_texture_rect(pool,Rect2(x-w,y-h,w*2,h*2),false,col)
func words(x:float,y:float,txt:String,sz:int,col:Color,style:Font=null,align:=0)->void:
	var font:Font=face if not style else style
	if align: x-=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*(0.5 if align==1 else 1.0)
	draw_string(font,v(roundf(x),roundf(y)),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)
func shine(x:float,y:float,radius:float,col:Color)->void:
	glow(x,y,radius*4,radius*3,Color(col,0.5))
	poly([x-radius*1.6,y,x-2,y-2,x,y-radius,x+2,y-2,x+radius*1.6,y,x+2,y+2,x,y+radius,x-2,y+2],col)
const VIEW:=Transform2D(Vector2(0.8660254,0.335),Vector2(-0.5,0.580237),Vector2.ZERO)
static var track:=Vector2(760,457)
static var mag:=1.26
func proj(p:Vector2,height:=0.0)->Vector2:
	return v(768,432)+(VIEW*(p-track)-v(0,0.74236*height))*mag
func ground(p:Vector2,height:=0.0)->Vector2:
	return track+VIEW.affine_inverse()*((p-v(768,432))/mag+v(0,0.74236*height))
