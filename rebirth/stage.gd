extends "res://rebirth/ink.gd"
const Venue:=preload("res://rebirth/venue.gd")
var venue:Venue
var game
@onready var cam:Camera3D=$Stage/Camera
const Rig:=preload("res://rebirth/puppet.gd")
@export var variants:Dictionary[int,PackedScene]={}
@onready var space:Node3D=$Stage/Cast
@onready var viewport:SubViewport=$Stage
var models:Dictionary={}
var exposure:=1.0
var rim:=0.43
var looseness:=1.0
var texture_weight:=1.0
var zoom:=1.0
var motion_scale:=1.0
var size_multiplier:=1.0
var studio:=false
var lineup:=false
var turn:=0.0
var tilt:=0.13
var last_grade:=PackedFloat32Array()
var last_lighting:=Vector4(-1,-1,-1,-1)
const RESOLUTIONS:=[Vector2i(1280,720),Vector2i(1536,864),Vector2i(1920,1080),Vector2i(2560,1440)]
var path_width:=1.0
var zoom_offset:=0.0

func build_room(host)->void:
	game=host
	if venue:
		$Stage.remove_child(venue)
		venue.queue_free()
	venue=Venue.new()
	$Stage.add_child(venue)
	venue.build(host)
	sync(host,0)

func lighting(values:Dictionary)->void:
	var size:Vector2i=RESOLUTIONS[int(values.render_size)]
	if viewport.size!=size:viewport.size=size
	var grade:=PackedFloat32Array([values.sky_energy,values.softness,values.ao,values.bloom,values.tone,values.saturation,values.lens,values.bounce_light])
	if grade!=last_grade:
		last_grade=grade
		var env:=cam.environment
		var advanced:=RenderingServer.get_current_rendering_method()=="forward_plus" and DisplayServer.get_name()!="headless"
		$Stage/Key.shadow_blur=values.softness
		env.ambient_light_energy=values.sky_energy
		env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY if values.sky_energy>0 else Environment.REFLECTION_SOURCE_DISABLED
		if advanced:
			env.ssil_enabled=values.bounce_light>0
			env.ssil_radius=28
			env.ssao_enabled=values.ao>0
			env.ssao_intensity=values.ao
			var lens:=cam.attributes as CameraAttributesPractical
			lens.dof_blur_far_enabled=values.lens>0 and not studio
			lens.dof_blur_amount=values.lens
		env.glow_enabled=values.bloom>0 and advanced
		env.glow_intensity=values.bloom
		env.tonemap_exposure=values.tone
		env.adjustment_saturation=values.saturation
	var settings:=Vector4(values.shadows,values.key_energy,values.fill,values.backlight)
	if settings==last_lighting:return
	last_lighting=settings
	$Stage/Key.shadow_enabled=values.shadows>0
	$Stage/Key.light_energy=values.key_energy
	$Stage/Fill.light_energy=values.fill
	$Stage/Kicker.light_energy=values.backlight

func sync(host,d:float)->void:
	if studio:return
	lighting(host.rules)
	cam.size=864.0/mag
	var center:=Vector3(track.x,0,track.y)
	cam.position=center+Vector3(0.37118,0.67,0.64298).normalized()*2310
	cam.look_at(center)
	venue.sync(host,d)
	queue_redraw()

func clear()->void:
	for model in models.values():
		space.remove_child(model)
		model.queue_free()
	models.clear()

func add_unit(u)->void:
	var model:=Rig.new()
	space.add_child(model)
	model.build(u.role,variants.get(u.role))
	models[u]=model
	pose(u,0.0)

func pose(u,d:float)->void:
	var model:Rig=models[u]
	var pos:Vector2=u.p
	var size:float=u.scale.x*1.12*size_multiplier
	model.position=Vector3(pos.x,0,pos.y)
	model.rotation=Vector3.ZERO
	model.scale=Vector3.ONE*size
	if studio:
		model.rotation=Vector3(tilt,turn,0)
		model.scale=Vector3.ONE*(3.77 if u.role!=5 else 3.33)*zoom
		model.position=Vector3(-223,zoom_offset+47,0)-model.basis*Vector3(0,59,0)
	if studio and lineup:
		model.scale=Vector3.ONE*1.48*clampf(zoom,.7,1.15)*u.scale.x
		model.position=Vector3(-487+188*(u.role%4),165-256*floori(u.role/4.0),0)-model.basis*Vector3(0,59,0)
	var params:=Vector3(texture_weight,rim,exposure)
	if model.finish!=params:
		model.finish=params
		model.cloth.set_shader_parameter("texture_weight",texture_weight)
		model.cloth.set_shader_parameter("edge",rim)
		model.cloth.set_shader_parameter("exposure",exposure)
	if model.detail!=Vector2(game.rules.relief,game.rules.transmit):
		model.detail=Vector2(game.rules.relief,game.rules.transmit)
		model.cloth.set_shader_parameter("strength",model.detail.x)
		model.cloth.set_shader_parameter("transmit",model.detail.y)
	model.pose(u,d,studio,looseness,game.rules if game else {})
	queue_redraw()

func to_screen(pt:Vector3)->Vector2:
	return cam.unproject_position(pt)*Vector2(1536,864)/Vector2(viewport.size)

func _draw()->void:
	draw_texture_rect(viewport.get_texture(),Rect2(0,0,1536,864),false)
	if not studio:
		for u in models:
			var rig:Rig=models[u]
			if u.gone or u.fall>0.38:continue
			var col:=Color("ff414f") if u.role in [5,6] else Color("69faf5")
			if u.wind>0:
				var p:Vector2=proj(u.p,159*u.scale.y)
				var amount:float=1.0-u.wind/u.tele
				draw_arc(p,12,0,TAU,32,Color("14142a"),6,true)
				draw_arc(p,12,-PI/2,-PI/2+amount*TAU,32,col,3,true)
				draw_circle(p,4,col)
			if u.hp>1 and u.hostile():
				for i in u.hp:
					draw_rect(Rect2(proj(u.p)+Vector2(-u.hp*5+i*10,3),Vector2(8,3)),Color("ffbb68"))
	for u in models:
		var model:Rig=models[u]
		if not u.living(): continue
		var col:=Color("62eee7") if u.role in [0,1] else Color("fd3e43")
		if model.arcs.size()>1:
			var base:=to_screen(model.joints.HandR.global_position)
			for i in range(1,model.arcs.size()):
				var a:=to_screen(model.arcs[i-1])
				var b:=to_screen(model.arcs[i])
				if a.distance_to(b)<0.2: continue
				var strength:=lerpf(1.0,float(i)/model.arcs.size(),game.rules.taper)
				var inset:=strength*.32
				var inner_a:=a.lerp(base,inset)
				var inner_b:=b.lerp(base,inset)
				if absf((b-a).cross(base-a))>1:
					draw_colored_polygon(PackedVector2Array([a,b,inner_b,inner_a]),Color(col,strength*.34))
				draw_line(a,b,Color(col,strength),path_width*(13 if studio else 5)*strength,true)
				draw_line(a.lerp(base,0.09),b.lerp(base,0.09),Color(col,strength*0.36),path_width*(31 if studio else 13),true)
				draw_line(a,b,Color(Color.WHITE,strength),path_width*(5 if studio else 2),true)
		if u.fire>0.08 and model.joints.has("Gun") and model.joints.Gun.visible:
			var pt:=to_screen(model.joints.Gun.to_global(Vector3(0,4,56 if u.role==6 else 31)))
			var length:=1.0 if not studio else 1.15 if lineup else 2.45
			var axis:Vector2=(pt-to_screen(model.joints.HandR.global_position)).normalized()
			if axis.is_zero_approx():axis=Vector2.RIGHT
			var perp:=axis.orthogonal()
			glow(pt.x,pt.y,length*26,length*26,c("ff8133",.65))
			for j in 3:
				var tip:=pt+axis*length*(26 if j==1 else 13)+perp*length*(j-1)*11
				draw_colored_polygon(PackedVector2Array([pt-perp*length*3,tip,pt+perp*length*3]),GOLD)
			draw_line(pt-axis*2,pt+axis*length*16,WHITE,3*length,true)
