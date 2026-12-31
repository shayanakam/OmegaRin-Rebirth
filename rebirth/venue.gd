extends Node3D
## Static architectural details are instanced by shape and finish.
const DARK:=Color("100e22")
const BLUE:=Color("233152")
const INK:=Color("19152d")
const GOLD:=Color("db965d")
const BRASS:=Color("f8c575")
const COAL:=Color("322439")
const PAPER:=Color("ffe2ac")
const JADE:=Color("68dacc")
const LACQUER:=Color("8f233e")
const CRIMSON:=Color("fa4651")
const CORAL:=Color("ed603c")
const LIGHT:=Color("ffd491")
var group:Dictionary={}
var rand:=RandomNumberGenerator.new()
var surfaces:Array[ShaderMaterial]=[]
const Garden:=preload("res://rebirth/garden.gd")
var garden:Garden
var region:=0
var leaves:Array[Node3D]=[]
var quiet_entry:=false
var opened:=false
var entry_time:=0.0
var alley_lamp:OmniLight3D
var lift:Node3D
var relay:Node3D
var tables:Array[Node3D]=[]
var settings:Array[Node3D]=[]
var hues:Color
var shade:Color
var lamp:Color
var table_angles:Array[float]=[]
var roots:Dictionary={}
var drops:Dictionary={}
var thrown:Array[Node3D]=[]
var puddle:Texture2D
var dark_pad:Texture2D
var mats:Dictionary={}
var steps:Array[Decal]=[]
var next_step:=0
var walked:=0.0
var last_step:=Vector2.ZERO
var last_detail:=Vector2(-1,-1)
var last_haze:=-1.0

func _init()->void:
	for i in 6:
		var s:=ShaderMaterial.new()
		s.shader=preload("res://rebirth/lacquer.gdshader")
		s.set_shader_parameter("relief",preload("res://rebirth/models/cedar_normal.png"))
		s.set_shader_parameter("grain",preload("res://rebirth/models/fiber.png"))
		s.set_shader_parameter("style",i)
		s.set_shader_parameter("emission",1.3 if i==3 else 0.52 if i==4 else 0.0)
		surfaces.append(s)

func pt(x:float,y:float,z:float)->Vector3:return Vector3(x,y,z)
func pivot(pos:Vector3,label:String,angle:=0.0)->Node3D:
	var g:=Node3D.new()
	add_child(g)
	g.name=label
	g.position=pos
	g.rotation.y=angle
	return g
func add_shape(kind:int,g:Node3D,pos:Vector3,dims:Vector3,color:Color,style:=0,rot:=Vector3.ZERO)->void:
	var key:=Vector3i(g.get_index()+1 if g!=self else 0,style,kind)
	if not group.has(key):group[key]=[g,[]]
	group[key][1].append([Transform3D(Basis.from_euler(rot).scaled_local(dims),pos),color])

func box(g:Node3D,x:float,y:float,z:float,w:float,h:float,d:float,color:Color,style:=0,rot:=Vector3.ZERO)->void:
	add_shape(0,g,pt(x,y,z),pt(w,h,d),color,style,rot)
func barrel(g:Node3D,x:float,y:float,z:float,rad:float,h:float,col:Color,style:=0,rot:=Vector3.ZERO)->void:
	add_shape(1,g,pt(x,y,z),pt(rad,h,rad),col,style,rot)
func bulb(g:Node3D,pos:Vector3,dims:Vector3,col:Color,style:=0)->void:
	add_shape(2,g,pos,dims,col,style)
func rod(g:Node3D,a:Vector3,b:Vector3,radius:float,col:Color,style:=0)->void:
	var vec:=b-a
	var rot:=Basis(Quaternion(Vector3.UP,vec.normalized())).get_euler()
	add_shape(1,g,(a+b)*0.5,pt(radius,vec.length(),radius),col,style,rot)

func flush()->void:
	for k in group:
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		var mesh:PrimitiveMesh
		match k.z:
			0:mesh=BoxMesh.new()
			1:
				var cyl:=CylinderMesh.new()
				cyl.radial_segments=16
				cyl.top_radius=1
				cyl.bottom_radius=1
				cyl.height=1
				mesh=cyl
			2:
				var sphere:=SphereMesh.new()
				sphere.radial_segments=7
				sphere.rings=2
				mesh=sphere
		mesh.material=surfaces[k.y]
		mm.mesh=mesh
		var shapes:Array=group[k][1]
		mm.instance_count=shapes.size()
		for i in shapes.size():
			mm.set_instance_transform(i,shapes[i][0])
			mm.set_instance_color(i,shapes[i][1])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		if k.y==5:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group[k][0].add_child(node)
	group.clear()

func light(g:Node3D,pos:Vector3,color:Color,power:float,reach:float)->OmniLight3D:
	var b:=OmniLight3D.new()
	b.position=pos
	b.light_color=color
	b.light_energy=power
	b.omni_range=reach
	b.omni_attenuation=1.65
	g.add_child(b)
	return b

func label(g:Node3D,pos:Vector3,txt:String,col:Color,height:float,font:Font,flat:=false)->void:
	var n:=Label3D.new()
	n.text=txt
	n.font=font
	n.font_size=58
	n.pixel_size=height/58
	n.outline_size=3
	n.outline_modulate=DARK
	n.modulate=col
	n.position=pos
	n.double_sided=false
	if flat:n.rotation.x=-PI/2
	g.add_child(n)

func ring(g:Node3D,x:float,y:float,z:float,radius:float,width:float,col:Color,count:=72)->void:
	for i in count:
		var a:=TAU*i/count
		box(g,x+cos(a)*radius,y,z+sin(a)*radius,width,0.42,TAU*radius/count*1.03,col,2,pt(0,-a,0))

func build(game)->void:
	region=game.chapter
	rand.seed=3933+region
	hues=[Color("ad3344"),Color("257b88"),Color("bd542c")][region]
	shade=[Color("433249"),Color("243349"),Color("443044")][region]
	lamp=[Color("ff825d"),Color("62dcd9"),Color("ffb649")][region]
	_city()
	_deck(game)
	# Opposite walls stay low on the near side of the orthographic cutaway.
	for k in [0,1]:
		var north:=pivot(pt(910,0,4 if k==0 else 965),"North" if k==0 else "South",PI*k)
		_wall(north,1200,k==0,game)
		var side:=pivot(pt(1518 if k else 325,0,480),"East" if k else "West",-PI/2 if k else PI/2)
		if k==1:_wall(side,972,false,game)
		else:
			for z in [-1,1]:
				var s:=pivot(pt(325,0,480+z*297),"Partition",PI/2)
				_wall(s,372,true,game)
	for z in [0,965]:
		box(self,153,19,z,318,38,19,INK)
		box(self,153,41,z,318,5,21,GOLD,2)
	for x in [9,305]:
		for z in range(10,970,120):
			box(self,x,23,z,16,46,16,BLUE)
			box(self,x,49,z,19,5,19,GOLD,2)
	for y in [10,33]:
		box(self,8,y,480,12,8,961,COAL)
	# Paper gate in its own moving assembly.
	alley_lamp=light(self,pt(195,194,365),Color("8fc8ff"),game.rules.alley,360)
	for j in [-1,1]:
		var door:=pivot(pt(326,0,475),"PaperScreen",PI/2)
		leaves.append(door)
		box(door,54*j,72,0,106,144,14,COAL)
		box(door,54*j,83,0,94,105,16,lamp,4)
		for y in range(32,144,21): box(door,54*j,y,0,105,4,19,LACQUER,1)
		for x in [12,39,66,93]:box(door,j*x,84,0,3,111,21,LACQUER,1)
		box(door,j*12,56,-12,7,24,4,BRASS,2)
	for z in [364,586]:
		box(self,325,87,z,42,174,42,hues,1)
		for y in [8,144,170]:box(self,325,y,z,52,10,52,GOLD,2)
		_lantern(self,pt(289,109,z))
	box(self,324,169,475,29,18,276,COAL,1)
	box(self,324,180,475,33,5,287,GOLD,2)
	lift=pivot(pt(1400,0,21),"Lift")
	for i in [-1,1]:
		box(lift,i*47,80,0,91,157,31,Color("3c374f"),2)
		for j in range(4):box(lift,i*(13+j*20),97,17,5,96,4,DARK)
		box(lift,i*48,65,21,89,6,6,GOLD,2)
	for i in [-1,1]:box(self,1400+i*98,85,21,13,170,54,GOLD,2)
	box(self,1400,162,20,220,24,52,DARK)
	label(self,pt(1400,166,49),"L I F T",PAPER,16,game.mono)
	relay=pivot(pt(706,0,40),"Alarm")
	box(relay,0,59,0,47,82,30,INK,2)
	box(relay,0,62,18,41,61,9,hues)
	barrel(relay,0,71,26,15,7,CRIMSON,3,pt(PI/2,0,0))
	for wall in game.walls:_table(wall)
	_signs(game)
	flush()
	if region==0:
		garden=Garden.new()
		garden.name="KoiCanal"
		add_child(garden)

func _deck(game)->void:
	box(self,758,-42,480,1520,76,980,DARK)
	for x in range(0,320,64):
		for z in range(0,960,64):
			box(self,x+32,-3,z+32,63,6,63,BLUE.lightened(rand.randf_range(0,0.08)),2)
	if region>0:
		_industrial_deck(game)
		return
	for i in range(0,960,32):
		var x:=321
		while x<1515:
			var width:=mini(1515-x,rand.randi_range(112,270))
			if width<3:break
			var dye:=shade.lightened(rand.randf_range(0.026,0.127))
			box(self,x+width/2.0,-3,i+16,width-1.0,6,31.4,dye,1)
			x+=width
	for x in [355,374,1463,1482]:box(self,x,0.44,480,3,0.8,929,GOLD.darkened(.24),2)
	for z in [33,52,906,925]:box(self,918,0.41,z,1125,0.76,3,GOLD.darkened(.24),2)
	var medal:=pivot(pt(928,0,476),"Seal")
	var metal:=GOLD.darkened(0.21)
	for radius in [186,192,218]:
		ring(medal,0,0.6,0,radius,2.4,metal)
	for j in 24:
		var a:=TAU*j/24
		box(medal,205*cos(a),0.75,205*sin(a),17 if j%3==0 else 7,1,6 if j%3==0 else 2,metal,2,pt(0,-a,0))
	for side in [-1,1]:
		for j in 34:
			var a:=j*0.074+0.2
			var rad:=122-j*0.63
			var width:=7+sin(j*PI/35)*40
			box(medal,side*rad*cos(a),0.72,side*rad*sin(a),width,0.5,11,hues.lerp(GOLD,j/89.0),2,pt(0,-a,0))
		barrel(medal,-94*side,1.15,61*side,6,0.5,BRASS,2)
	label(medal,pt(0,1.6,0),["鯉","録","炎"][region],metal,115,game.jp,true)
	for j in 290:
		var x:=rand.randf_range(40,1500)
		var z:=rand.randf_range(30,938)
		if x>420 and x<1380 and z>138 and z<840 and j%6:continue
		box(self,x,1,z,rand.randf_range(4,11),0.55,rand.randf_range(2,5),[LACQUER,Color("ee6b7c"),GOLD,COAL][j%4],0,pt(0,rand.randf()*TAU,0))

func _lantern(g:Node3D,pos:Vector3)->void:
	var x:=pos.x
	var z:=pos.z
	for k in range(-4,5):
		barrel(g,x,pos.y+k*5,z,16-k*k*0.39,4.7,lamp.lightened(0.22),3)
	for s in [-1,1]:barrel(g,x,pos.y+s*24,z,11,4,COAL,2)
	rod(g,pos-pt(0,25,0),pos-pt(0,39,0),2.6,CRIMSON)
	rod(g,pos+pt(0,25,0),pos+pt(0,47,0),1.6,DARK)
	light(g,pos,lamp,1.65,202)

func _wall(g:Node3D,length:float,high:bool,game)->void:
	var h:=144 if high else 41
	box(g,0,h/2.0,0,length,h,27,COAL,1)
	box(g,0,7,0,length+9,13,45,BLUE)
	for i in [h-7,h+5]:
		box(g,0,i,0,length+26,7,42 if i<h else 53,hues if i<h else INK,1)
	box(g,0,h+9,0,length+26,2,49,GOLD,2)
	var count:=roundi(length/197)
	var width:=length/count
	for j in count:
		var x:float=-length/2+(j+0.5)*width
		if high:
			box(g,x,85,14,width-20,86,6,shade.lightened(0.04))
			if region>0:
				for k in range(5):
					box(g,x-66+k*33,81,18,26,93,9,INK,2)
					for y in range(51,126,17):
						box(g,x-66+k*33,y,25,18,3,7,lamp if k%2 else BRASS,4 if k%2 else 1)
				box(g,x,140,21,width-31,6,9,lamp,3)
				continue
			for k in range(10):
				var u:=x-width*.5+16+k*(width-25)*.1
				box(g,u,86,19,3,90,8,hues.darkened(.42),1)
			for y in [33,64,126]:
				box(g,x,y,18,width,5,8,GOLD.darkened(0.32),1)
			for k in 14:
				var a:=x-width*.5+k*width/14
				rod(g,pt(a,h+16,-22),pt(a,h+13,33),8,BLUE)
			if not (region==1):
				_lantern(g,pt(x-61,95,52))
		else:
			for k in 11:box(g,x-width*.5+18+k*15,h/2,14,5,h-10,6,hues,1)
	for i in count+1:
		var x:float=-length/2+i*width
		box(g,x,h/2,0,27,h+8,40,hues,1)
		for y in [10,h+7]:
			box(g,x,y,0,37,8,50,GOLD,2)
			box(g,x,y+7,0,28,8,42,INK)
		if high and i%2==0 and region==0:
			box(g,x,76,27,48,104,4,hues)
			box(g,x,32,31,48,5,4,BRASS)
			label(g,pt(x,83,31),["鯉","録","炎"][region],PAPER,33,game.jp)
func _signs(game)->void:
	var texts:=["夜 食 堂","記 録 室","鋳 造 所"]
	box(self,953,171,18,346,75,38,DARK,1)
	box(self,953,171,38,331,60,6,hues.darkened(.54))
	for y in [139,202]:box(self,953,y,41,344,4,7,GOLD,2)
	label(self,pt(953,171,45),texts[region],lamp.lightened(.55),49,game.jp)
	for i in [0,1]:
		var x:int=476+i*709
		if region==0:
			box(self,x,37,48,180,73,71,COAL,1)
			box(self,x,76,48,194,8,78,GOLD,1)
			for j in 9:
				var u:=x-78+19*j
				var col:Color=[Color("32646c"),Color("963633"),Color("236753")][j%3]
				barrel(self,u,91,53,6,22,col,2)
				barrel(self,u,105,53,3,7,col,2)
				barrel(self,u,91,53,6.1,7,PAPER)
		if region==1:
			for z in [23,73]:
				for y in [34,76,118]:
					box(self,x,y,z,168,41,41,INK,2)
					for j in 4:
						barrel(self,x-63+42*j,y,z+22,16,6,GOLD,2,pt(PI/2,0,0))
						barrel(self,x-63+42*j,y,z+26,6,4,DARK,0,pt(PI/2,0,0))
		if region==2:
			for j in 6:
				var u:=x-75+29*j
				barrel(self,u,67,48,13,134,INK,2)
				for y in [23,65,123]:barrel(self,u,y,48,15,7,BRASS,2)
				barrel(self,u,104,48,14,14,CORAL,3)
	light(self,pt(952,119,111),lamp,1.9,325)
	light(self,pt(104,129,484),Color("799dfe"),2.8,392)

func _table(rect:Rect2)->void:
	var g:=pivot(pt(rect.get_center().x,36,rect.get_center().y-rect.size.y/2),"Table")
	tables.append(g)
	table_angles.append(0)
	var w:=rect.size.x
	var d:=rect.size.y
	for i in [-1,1]:
		for z in [10,d-10]:
			box(g,i*(w/2-13),-18,z,11,36,11,COAL,1)
			box(g,i*(w/2-13),-28,z,13,6,13,BRASS,2)
	box(g,0,-1,d*.5,w,13,d,INK,1)
	for j in 5:box(g,0,7,(j+.5)*d/5,w-1,6,d/5-1,Color("9b5143") if region==0 else shade.lightened(.15),1)
	for i in [-1,1]:
		box(g,i*(w/2-5),8,d*.5,6,7,d+2,BRASS,2)
	var dishes:=pivot(g.position,"PlaceSetting")
	settings.append(dishes)
	for i in [-1,1]:
		if region==0:
			var x:float=i*w*.28
			barrel(dishes,x,14,d*.5,14,7,DARK)
			barrel(dishes,x,19,d*.5,19,6,WHITE_TEA)
			barrel(dishes,x,22.5,d*.5,15,1,Color("a64325"))
			for j in 2:rod(dishes,pt(x+j*5-9,24,44),pt(x+j*4+10,29,66),1.4,GOLD)
		else:
			if region==1:
				box(dishes,i*w*.23,18,d*.5,52,15,37,INK)
				box(dishes,i*w*.23,28,d*.5,45,3,29,JADE,4)
				for k in 5:box(dishes,i*w*.23-17+k*8,31,d*.5,3,2,17 if k%2 else 12,PAPER,2)
			else:
				for k in 3:
					var z:=d*.5+(k%2)*5
					barrel(dishes,i*w*.25,19+k*10,z,21,9,BRASS,2)
					barrel(dishes,i*w*.25,24+k*10,z,17,1,CORAL,3)
	if region:return
	barrel(dishes,0,23,d*.5,7,27,Color("214d59"),2)
	barrel(dishes,0,40,d*.5,3.8,11,GOLD,2)
	barrel(dishes,0,21,d*.5,7.3,9,WHITE_TEA)

const WHITE_TEA:=Color("eac492")
func _city()->void:
	box(self,761,-497,469,8000,4,8000,Color("0c0e22"))
	for i in 145:
		var x:=rand.randf_range(-1450,2870)
		var z:=rand.randf_range(-1370,2300)
		if x> -225 and x<1730 and z> -212 and z<1170:continue
		var h:=rand.randf_range(-405,-132)
		var w:=rand.randf_range(112,271)
		var tone:=BLUE.darkened(rand.randf_range(0.27,0.64))
		box(self,x,h-180,z,w,360,w*.78,tone)
		box(self,x,h,z,w+7,11,w*.82,tone.lightened(.07))
		box(self,x,h+16,z,w*.5,25,w*.42,tone)
		for a in 6:
			for j in 5:
				if rand.randf()>.4:continue
				box(self,x-0.4*w+w*0.16*j,h-36-a*41,z+w*0.4,w*.11,16,3,[BLUE,Color("35537c"),Color("725467")][(j+a)%3],4)
	if region:return
	# Lower roof silhouettes and utility structures frame the survey view.
	for i in 8:
		var x:=float(i*243-130)
		var z:=1194.0+sin(i*4.3)*87
		var h:=-243.0+sin(i*2.14)*62
		box(self,x,h-147,z,219,294,183,DARK)
		box(self,x,h,z,226,9,188,BLUE)
		for j in [-1,1]:
			box(self,x,h+9,z+j*91,223,13,5,COAL)
			box(self,x+j*109,h+9,z,5,13,178,COAL)
		for j in 3:
			box(self,x-51+j*45,h+19,z-17,38,33,49,INK)
			barrel(self,x-51+j*45,h+36,z-17,14,2,DARK)
		if i%2==0:
			rod(self,pt(x-74,h,z+38),pt(x-74,h+120,z+38),2,COAL)
			barrel(self,x-74,h+120,z+38,3,7,CRIMSON,4)
	for side in [0,1]:
		var x:float=-147 if not side else 1748
		for z in [64,831]:
			_tree(x,z)
	for j in 2:
		var a:=pt(-37,235+j*26,-260)
		for i in 18:
			var b:=pt(-37,235+j*26-sin((i+1)*PI/18)*144,-260+100*(i+1))
			rod(self,a,b,2.4,DARK)
			if not j and i%2==1:_lantern(self,b-pt(0,43,0))
			a=b

func _tree(x:float,z:float)->void:
	var base:=pt(x,-52,z)
	var top:=pt(x,133,z)
	if x>1518 or x<0:
		box(self,x,-294,z,282,455,242,DARK)
		box(self,x,-66,z,298,11,259,BLUE)
		for edge in [-1,1]:
			box(self,x+edge*145,-52,z,9,23,260,COAL)
			box(self,x,-52,z+edge*124,289,23,9,COAL)
		for k in 6:
			for level in 4:
				box(self,x-112+45*k,-106-64*level,z+122,23,27,3,BLUE if (k+level)%3 else BRASS.darkened(.5),4)
	barrel(self,x,base.y+9,z,62,28,INK,1)
	barrel(self,x,base.y+22,z,64,5,BRASS,2)
	barrel(self,x,base.y+25,z,56,4,COAL)
	rod(self,base,top,19,COAL)
	for i in 11:
		var a:=rand.randf_range(0,TAU)
		var endpoint:=top+pt(cos(a)*106,rand.randf_range(0,105),sin(a)*94)
		rod(self,top-pt(0,63,0),endpoint,6,COAL)
		for j in 8:
			var q:=endpoint+pt(rand.randfn(0,32),rand.randfn(0,14),rand.randfn(0,30))
			var dye:=hues.lerp(Color("eb546b") if region!=1 else JADE,rand.randf()).darkened(rand.randf_range(0,.41))
			var tint:=dye.lerp(Color("673255"),.51)
			add_shape(2,self,q,pt(78,26,64),tint,5,pt(.22,a,.12))
			for k in 5:
				var yaw:=rand.randf()*TAU
				var leaf:=q+pt(22*cos(yaw),10+rand.randf_range(-4,6),24*sin(yaw))
				add_shape(2,self,leaf,pt(35,10,19),tint.lightened(rand.randf_range(.04,.21)),5,pt(.47,-yaw,.33))

func _damp_steps(game,d:float)->void:
	if RenderingServer.get_current_rendering_method()!="forward_plus" or DisplayServer.get_name()=="headless":return
	var delta:Vector2=game.rin.p-last_step
	last_step=game.rin.p
	for mark in steps:
		mark.modulate.a=maxf(0,mark.modulate.a-.46*d/game.rules.dry)
		mark.visible=game.rules.prints>0 and mark.modulate.a>.01
	if not game.rules.prints or delta.length()>42 or game.rin.dash>0:return
	walked+=delta.length()
	if walked<39:return
	walked=0
	if steps.is_empty():
		var print_shape:=GradientTexture2D.new()
		print_shape.width=24
		print_shape.height=48
		print_shape.fill=GradientTexture2D.FILL_RADIAL
		print_shape.fill_from=Vector2(.5,.5)
		print_shape.fill_to=Vector2(.5,0)
		print_shape.gradient=Gradient.new()
		print_shape.gradient.colors=PackedColorArray([Color.WHITE,Color.WHITE,Color.TRANSPARENT])
		print_shape.gradient.offsets=PackedFloat32Array([0,.66,1])
		for i in 12:
			var mark:=Decal.new()
			mark.texture_albedo=print_shape
			mark.size=Vector3(10,4,19)
			mark.visible=false
			mark.modulate=Color(0,0,0,0)
			add_child(mark)
			steps.append(mark)
	var trail:=steps[next_step]
	var p:=last_step+delta.normalized().orthogonal()*(7 if next_step%2 else -7)
	trail.position=pt(p.x,.4,p.y)
	trail.rotation.y=atan2(delta.x,delta.y)
	trail.modulate=Color(.075,.105,.23,.46)
	trail.visible=true
	next_step=(next_step+1)%steps.size()

func sync(game,d:float)->void:
	if region==0:_damp_steps(game,d)
	if garden:garden.sync(game.world_clock,game.rules)
	if last_detail!=Vector2(game.rules.relief,game.rules.transmit):
		last_detail=Vector2(game.rules.relief,game.rules.transmit)
		for surface in surfaces:
			surface.set_shader_parameter("strength",last_detail.x)
			surface.set_shader_parameter("transmit",last_detail.y)
	if last_haze!=game.rules.haze:
		last_haze=game.rules.haze
		for surface in surfaces:surface.set_shader_parameter("haze",last_haze)
	if region==0:
		surfaces[5].set_shader_parameter("clock",game.world_clock)
		surfaces[5].set_shader_parameter("breeze",game.rules.breeze)
	alley_lamp.light_energy=game.rules.alley
	if game.breached:
		if not opened:
			opened=true
			quiet_entry=game.sneaking
		entry_time+=d
		var duration:float=game.rules.slide_time if quiet_entry else game.rules.burst_time
		var t:=clampf(entry_time/duration,0,1)
		for i in 2:
			var leaf:=leaves[i]
			var side:=1 if i==0 else -1
			if quiet_entry:
				leaf.position.z=475+side*111*(1-pow(1-t,3))
			else:
				# Separate under the strike, pitch forward, then sink as debris.
				leaf.position=pt(326+39*t, -152*t*t,475+side*79*(1-pow(1-t,3)))
				leaf.rotation=pt(1.17*t,PI/2+.63*side*t,side*.37*t)
			leaf.visible=t<1
	relay.visible=not game.alarm_off
	lift.position.y=move_toward(lift.position.y,-171 if game.combat_over else 0,d*252)
	for i in tables.size():
		var tab:Node3D=tables[i]
		var state:Dictionary=game.furniture[i]
		var amount:=float(state.flip)
		var a:=move_toward(table_angles[i],amount,d*5.8)
		table_angles[i]=a
		tab.rotation.x=-a*PI/2
		tab.position.y=lerpf(36,9,absf(a))+maxf(0,-a)*state.rect.size.y
		tab.position.z=state.rect.position.y+maxf(0,-a)*state.rect.size.y
		tab.visible=state.hp>0
		settings[i].visible=state.flip==0

	for item in game.loot:
		if drops.has(item.p):continue
		var weapon:=_weapon(item.id)
		weapon.position=pt(item.p.x,5,item.p.y)
		drops[item.p]=weapon
	for shot in game.shots:
		if not shot.has("thrown"):continue
		if not shot.has("model"):
			shot.model=_weapon(shot.thrown)
			thrown.append(shot.model)
		var model:Node3D=shot.model
		model.position=pt(shot.p.x,60,shot.p.y)
		model.rotation.y+=d*28
	for model in thrown.duplicate():
		var exists:=false
		for shot in game.shots:
			if shot.get("model")==model:exists=true
		if not exists:
			thrown.erase(model)
			model.queue_free()
	for key in drops.keys():
		var present:=false
		for item in game.loot:
			if item.p==key:present=true
		if not present:
			drops[key].queue_free()
			drops.erase(key)

func _industrial_deck(game)->void:
	var archive:=region==1
	for i in 10:
		for j in 8:
			var x:=380+i*120
			var z:=60+j*120
			var color:=shade.lightened(rand.randf_range(.04,.1))
			box(self,x,-3,z,119,6,119,color,2)
			for k in [-1,1]:
				for side in [-1,1]:barrel(self,x+49*k,.1,z+49*side,2,.48,BRASS,2)
			if not archive and (i==1 or i==8):
				box(self,x,.2,z,55,.6,116,COAL,1)
				for k in range(11):box(self,x,.7,z-50+k*10,48,.5,4,CORAL if k%4==0 else BLUE,4 if k%4==0 else 2)
	if archive:
		for z in [80,441,885]:
			for i in [-1,1]:
				box(self,918,.2,z+i*6,1105,.6,2,lamp,4)
			for x in range(391,1480,26):
				box(self,x,.45,z,3,.6,8,BRASS,2)
		for j in range(88):
			var x:=421+j*12
			var size:=7+absf(sin(.097*j)*cos(.7*j))*161
			box(self,x,.3,784,5,.65,size,JADE.darkened(.28),2)
		for i in 5:
			var g:=pivot(pt(430+i*230,0,17),"PatchBay")
			for k in 4:
				box(g,0,17+k*22,4,125,18,34,COAL,2)
				for j in 7:box(g,-53+j*15,17+k*22,23,10,3,5,JADE if (j+k)%3 else GOLD,4)
		light(self,pt(691,246,411),JADE,2.1,482)
	else:
		var wheel:=pivot(pt(918,0,480),"Transmission")
		for rad in [82,94,172,190]:ring(wheel,0,1.3,0,rad,5,BRASS)
		for j in 24:
			var angle:=j*TAU/24
			box(wheel,cos(angle)*200,1.3,sin(angle)*200,32,.6,20,GOLD,2,pt(0,-angle,0))
			box(wheel,cos(angle)*137,1.25,sin(angle)*137,55,.6,4,CORAL,2,pt(0,-angle,0))
		label(wheel,pt(0,1.9,0),"炎",BRASS,83,game.jp,true)
		for x in [548,1351]:
			for z in [114,859]:
				light(self,pt(x,83,z),CORAL,2.0,307)
		for x in range(361,1377,89):
			for z in [42,917]:box(self,x,1,z,41,1,7,GOLD,2,pt(0,.69,0))
	for x in range(389,1510,181):
		var g:=pivot(pt(x,-14,-115),"Reel" if archive else "Smelter")
		if archive:
			box(g,0,115,0,162,244,86,INK,2)
			for z in [-1,1]:
				barrel(g,38*z,186,46,34,11,BRASS,2,pt(PI/2,0,0))
				barrel(g,38*z,186,53,22,10,COAL,2,pt(PI/2,0,0))
				barrel(g,38*z,186,61,7,9,JADE,4,pt(PI/2,0,0))
		else:
			barrel(g,100,173,0,66,356,COAL,2)
			for y in [35,74,201,232,341]:
				barrel(g,100,y,0,70,13,BRASS,2)
				barrel(g,100,y+12,0,64,7,CORAL,3)

func _weapon(id:int)->Node3D:
	var g:=pivot(Vector3.ZERO,"Sidearm",.25)
	var length:=41 if id==6 else 20
	box(g,0,0,0,28,8,11,INK,2)
	box(g,-5,4,0,24,2,7,GOLD,2)
	box(g,-8,0,10,7,6,13,DARK,2)
	box(g,7,0,9,6,6,10,COAL,2)
	box(g,14+length*.5,0,0,length,5,4,BRASS,2)
	box(g,14+length,0,0,7,6,7,COAL,2)
	flush()
	return g
