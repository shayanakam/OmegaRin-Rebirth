extends Node3D
## Pivots authored in rebirth/source/cast.py. Positive local Z points forward.
const MODELS: Array[PackedScene]=[
	preload("res://rebirth/models/rin.glb"),preload("res://rebirth/models/blade.glb"),
	preload("res://rebirth/models/gunner.glb"),preload("res://rebirth/models/chef.glb"),
	preload("res://rebirth/models/witness.glb"),preload("res://rebirth/models/warden.glb"),
	preload("res://rebirth/models/marksman.glb"),preload("res://rebirth/models/guest.glb")]
const Person:=preload("res://rebirth/person.gd")
const NAMES:=["Rin","Koi blade","Collector","Chef","Witness","Iron Warden","Marksman","Regular"]
var joints:Dictionary={}
var cloth:ShaderMaterial
var facing:=0.0
var sway:=0.0
var momentum:=0.0
var swinging:=false
var blade_angle:=0.0
var subject:Node3D
var last_motion:=0.0
var arcs:Array[Vector3]=[]
var last_pos:=Vector2.ZERO
var gait:=0.0
var gait_dir:=Vector2.DOWN
var carry_turn:=0.0
var posture:=0.0
var role:int
var detail:=Vector2(-1,-1)
var finish:=Vector3(-1,-1,-1)

func build(id:int,custom:PackedScene=null)->void:
	role=id
	subject=(custom if custom else MODELS[id]).instantiate()
	add_child(subject)
	cloth=ShaderMaterial.new()
	cloth.shader=preload("res://rebirth/fabric.gdshader")
	cloth.set_shader_parameter("relief",preload("res://rebirth/models/silk_normal.png"))
	cloth.set_shader_parameter("grain",preload("res://rebirth/models/fiber.png"))
	for n in subject.find_children("*","Node3D",true,false):
		if n is MeshInstance3D:n.material_override=cloth
		else:joints[String(n.name)]=n
	if subject.name=="Hips":joints.Hips=subject

func rot(id:String,x:float,y:=0.0,z:=0.0)->void:
	joints[id].rotation=Vector3(x,y,z)

func pose(u:Person,d:float,studio:=false,looseness:=1.0,options:Dictionary={})->void:
	visible=not u.gone
	if not visible:return
	var hero:=role==0
	var chief:=role==5
	var gun:bool=role in [2,6] or (hero and u.held>=0)
	if hero:
		joints.Gun.visible=gun

		joints.Blade.visible=not gun
	var travel:=u.p-last_pos
	last_pos=u.p
	var feet:bool=hero or role==1
	var pace:=u.vel.length()
	if feet and not studio and d>0:pace=minf(pace,travel.length()/d)
	var speed:=minf(1.0,pace/275)
	if joints.has("Crest"):joints.Crest.visible=u.keeper
	if joints.has("Tray"):joints.Tray.visible=u.carrying
	var guard:=u.guarding and u.living()
	posture=move_toward(posture,1.0 if guard else 0.0,d*10) if d>0 else float(guard)
	var stride:float=u.phase/options.get("stride",1.0)
	var strafe:=clampf(u.vel.dot(u.aim.orthogonal())/305.0,-1,1)
	var shock:=smoothstep(0,.28,u.startle) if u.react<=0 else 0.
	var duck:=smoothstep(0,.18,u.duck) if u.wait<=0 else 0.
	var crouching:float=u.sneak*options.get("stance",1.0)
	var dash:=u.dash>0
	var strike:=u.slash>0
	var panic:=u.civilian() and u.alert and not u.caught and u.wait<=0
	var breathe:=sin(u.life*3.1+role)*0.024
	var heavy:=smoothstep(0,0.64,u.fall)
	var q:=clampf(1-u.slash/0.24,0,1)
	var anticipation:=smoothstep(0.0,0.84,1-u.wind/maxf(0.01,u.tele)) if u.wind>0 else 0.0
	var swing:=smoothstep(0.13,0.63,q)
	var power:=sin(PI*q)
	var side:=u.blade_side
	var t:=u.life
	var forward:=clampf(u.vel.dot(u.aim)/280.0,-1.0,1.0)
	var back:=forward< -0.15
	var yaw:=0.0 if studio else atan2(u.aim.x,u.aim.y)
	if not studio and absf(u.aim.x)<0.02 and u.aim.y<0:yaw=PI
	if not studio and u.civilian() and not u.alert:yaw=PI if role==3 else u.face_dir*0.96
	if d<=0:facing=yaw
	else:facing=lerp_angle(facing,yaw,1-exp(-d*(48 if strike or dash else 19)*options.get("response",1.0)))
	var lateral:=u.vel.dot(u.aim.orthogonal())/355.0
	carry_turn=lerpf(carry_turn,clampf(lateral,-1,1),1-exp(-8*d))
	subject.rotation.y=facing+TAU*smoothstep(0,.24,.24-u.spin_cut) if u.spin_cut>0 else facing
	var squeeze:float=options.get("flex",0.0)*(.075*smoothstep(.03,.13,u.hurt)+.038*sin(PI*q))
	subject.scale=Vector3(1+squeeze*.45,1-squeeze,1+squeeze*.55)
	var reach:=sin(u.reach*PI/.23)
	var lean:=.32*reach+0.042+breathe+forward*(0.39 if hero else 0.24)
	lean+=.31*crouching+.6*duck-.24*shock
	if dash: lean=0.86 if forward>0 else 0.49
	if strike:lean+=0.30*power
	if u.stagger>0:lean=-0.36
	if role==3 and not u.alert and not u.carrying:lean+=.2+.067*sin(u.life*8)
	if role==7 and not u.alert:lean+=.16
	if u.carrying:lean=.04
	if u.caught: lean=0.48
	if u.wind>0 and not gun:lean-=0.26*anticipation
	var twist:=sin(stride)*0.18*speed
	if hero:twist-=0.21
	if gun and u.alert:twist=-0.37
	if strike:twist=lerpf(0.62*side,-0.87*side,swing)
	if u.wind>0 and not gun:twist+=0.68*anticipation
	var crouch:=30.0 if u.caught else 16.0 if dash else 7.0 if strike else 0.0
	crouch+=crouching*6+duck*14+shock*3
	var weight:float=options.get("plant",1.0) if feet and not dash and not strike and u.fall<=0 else 0.0
	var span:float=options.get("span",33.0)*options.get("stride",1.0)
	var unit_size:=maxf(scale.x,.01)
	if studio:
		gait=fposmod(u.phase/(PI*2),1)
		gait_dir=Vector2.DOWN
	elif weight>0 and travel.length()<50 and speed>.02:
		gait=fposmod(gait+travel.length()/(2*span*unit_size),1)
		gait_dir=travel.normalized()
	else:gait=0.0
	var offset:=speed*(4.4-absf(cos(stride))*3.8)
	var settle:float=options.get("settle",2.25)
	offset=lerpf(offset,1.6+speed*(1.9+settle*pow(cos(gait*TAU),2)),weight)
	crouch+=posture*4.5
	joints.Hips.position=Vector3(0,lerpf(54-crouch-offset+breathe*22,9,heavy),reach*8)
	var pelvis:=strafe*.79 if not dash and not strike else 0.0
	rot("Hips",-1.56*heavy,-pelvis,0.065*sin(stride)*speed)
	twist+=pelvis
	rot("Torso",lean,twist,0.045*sin(t*2.15)+strafe*.16*options.get("bank_lean",1.0))
	rot("Head",-lean*0.76+0.07*sin(t*1.6)+0.3*float(u.caught),-twist*0.73+sin(t*1.3)*0.14,0.04*cos(t*2))
	for s in [-1,1]:
		var suffix:="L" if s<0 else "R"
		var beat:=stride+(PI if s<0 else 0.0)
		var walk:=sin(beat)*(-1 if back else 1)
		var lift:=maxf(0,cos(beat))*speed
		var knee:=0.22+lift*0.98+0.11*speed
		var thigh:float=-0.13+s*0.09-0.64*speed*walk-0.48*lift
		var bend:=crouching*.55+duck*.92+shock*.25
		knee+=bend
		thigh-=bend*.53
		if dash or (strike and not u.civilian()):
			thigh=-1.24 if s==side else 0.44
			knee=1.35 if s==side else 0.39
		if u.caught:
			thigh=-1.54
			knee=2.41
		if u.fall>0:
			thigh=0.14+s*0.14
			knee=0.22
		rot("Thigh"+suffix,thigh,s*0.08,s*(0.07+0.13*power))
		rot("Shin"+suffix,knee)
		rot("Foot"+suffix,-thigh-knee+lift*0.72)
		if weight>0:
			var cycle:=fposmod(gait+(.5 if s<0 else 0.0),1.0)
			var phase2:=cycle*2
			var foot_slide:float=.5-phase2 if phase2<1 else smoothstep(1,2,phase2)-.5
			var height:float=sin(PI*(phase2-1))*options.get("lift",8.0) if phase2>1 else 0.0
			var move_local:=gait_dir.rotated(facing) if not studio else Vector2.DOWN
			var stroke:=minf(span,36)*foot_slide*smoothstep(0,.35,speed)
			var anchor:=Vector3(s*(options.get("spacing",7.0)+posture*2.7),6.2+height*speed,s*posture*6)
			anchor+=Vector3(move_local.x,0,move_local.y)*stroke
			_plant(suffix,anchor,weight)
		var shoulder:=0.23+walk*speed*0.79
		var elbow:=-0.49-speed*0.66
		var spread:float=s*0.19
		var across:float=-s*0.07
		if hero:
			shoulder=0.19-lean*0.75 if s>0 else -0.03-lean*0.4
			elbow=-1.06 if s>0 else -1.88
			spread=s*0.27
			across=-s*0.31
			if u.reach>0 and s<0:
				shoulder=lerpf(shoulder,-1.47,reach)
				elbow=lerpf(elbow,-.14,reach)
			elif u.fire>0 and s<0:
				shoulder=-1.36
				elbow=-0.24
			if dash and not strike:
				shoulder=0.67
				elbow=-0.38
		if gun:
			var ready:=1.0 if u.fire>0 or u.burst>0 else smoothstep(0,0.3,anticipation)
			shoulder=lerpf(0.25,-0.79,ready)-u.fire*1.1
			elbow=lerpf(-1.51,-1.15,ready)
			across=-s*0.61
			spread=-s*0.10
			if s<0:shoulder-=0.33
		if u.caught:
			shoulder=-0.16
			elbow=-1.16
			spread=-s*0.34
		elif panic:
			shoulder=-1.62+0.23*walk
			elbow=-1.75
			spread=s*0.55
		elif role==3:
			shoulder=-0.36
			elbow=-1.12+0.31*sin(t*8+s)
		elif role==7:
			shoulder=-0.48
			elbow=-1.74
		if u.carrying:
			shoulder=-.59
			elbow=-1.05
			across=0
			spread=-s*.10
		if (strike or (u.wind>0 and not gun)) and s>0:
			shoulder=lerpf(-2.44,-0.77,swing) if strike else -0.28-2.16*anticipation
			elbow=-0.61+power*0.43
			spread=(.89 if chief else .59)+0.41*power
			across=-0.35*power
		if panic:
			shoulder+=.47*duck
			spread+=.15*s*shock
		elif not gun and not strike:
			shoulder-=shock*.46
			spread+=shock*.17*s
		if u.stagger>0 or u.fall>0:
			shoulder=0.68
			spread=s*0.49
			elbow=-0.36
		rot("Upper"+suffix,shoulder,across,spread)
		rot("Lower"+suffix,elbow,0,-0.18*s)
		if role in [1,3]:joints["Hand"+suffix].basis=Basis.IDENTITY
	if u.carrying:
		for palm_side in [-1,1]:
			_hands("L" if palm_side<0 else "R",Vector3(14*palm_side,10,23))
	if guard:
		_hands("R",Vector3(1,20,24))
		_hands("L",Vector3(7,14,21))
	if gun:
		joints.Gun.visible=u.living()
		var high:=u.wind>0 or u.fire>0 or u.burst>0
		var target:=0.7 if not high else -u.fire*1.25
		joints.Gun.basis=joints.HandR.global_basis.inverse()*subject.global_basis*Basis(Vector3.RIGHT,target).scaled_local(Vector3(1,1,1.67 if hero and u.held==6 else 1))
		if u.stagger<=0 and u.fall<=0:
			_support_grip()
	if joints.has("Blade"):
		blade_angle=2.83 if hero else .73 if chief else .89
		if u.wind>0:blade_angle=lerpf(.73 if chief else .89,-2.16,anticipation)
		if dash:blade_angle=2.96
		if strike: blade_angle=lerpf(-2.24,0.89,swing) if side>0 else lerpf(1.17,-1.93,swing)
		var blade:Node3D=joints.Blade
		blade.basis=joints.HandR.global_basis.inverse()*subject.global_basis*Basis(Vector3.UP,0.27 if strike or u.wind>0 else 0.0)*Basis(Vector3.RIGHT,blade_angle)
		if guard:
			var hand:Node3D=joints.HandR
			var hilt:Vector3=joints.HandL.to_global(Vector3(0,-3,0))
			var direction:=hilt.direction_to(blade.global_position)
			blade.basis=hand.global_basis.inverse()*Basis(Quaternion(Vector3.BACK,direction)).scaled(Vector3.ONE*hand.global_basis.get_scale().x)
		if strike and options.get("arc",1.0)>0:
			arcs.append(blade.to_global(Vector3(0,3,65 if chief else 55)))
			while arcs.size()>maxi(2,roundi(7*options.get("arc",1.0))):arcs.pop_front()
		else:arcs.clear()
	if hero:
		var wanted:float=(0.24+maxf(0,forward)*0.86+power*0.53)*looseness
		var delta:=minf(0.035,d)
		momentum+=(wanted-sway)*delta*143
		momentum*=exp(-delta*14)
		sway+=momentum*delta
		for i in 6:
			rot("Braid"+str(i),(0.81+sway*0.38-lean*0.23) if i==0 else (-0.098+sin(t*5-i*0.67)*0.09*looseness),0,0.035*cos(t*4.4+i*0.26)*looseness+(.21 if i==0 else .058)*carry_turn*options.get("inertia",1.0))
		for j in 2:
			for i in 4:
				rot("Silk"+str(j)+str(i),1.2+sway*0.32-j*0.14 if not i else -0.10+0.16*looseness*sin(t*6-j*0.83-i),0,-0.36+j*0.52 if not i else 0.06*sin(t*4+i))
	cloth.set_shader_parameter("impact",0.58 if u.hurt>0.065 else 0.0)

# Place the off hand under the receiver. Solve in parent space so preview
# magnification and character orientation do not alter the two arm lengths.
func _support_grip()->void:
	var upper:Node3D=joints.UpperL
	var lower:Node3D=joints.LowerL
	var torso:Node3D=joints.Torso
	var goal:=torso.to_local(joints.Gun.to_global(Vector3(-2,-2,6)))
	var delta:=goal-upper.position
	var direction:=delta.normalized()
	var half:=clampf(delta.length()*.5,.1,15.95)
	var pole:=Vector3(-.72,-1,.0).slide(direction).normalized()
	var elbow:=upper.position+direction*half+pole*sqrt(256.0-half*half)
	upper.basis=Basis(Quaternion(Vector3.DOWN,upper.position.direction_to(elbow)))
	lower.basis=upper.basis.inverse()*Basis(Quaternion(Vector3.DOWN,elbow.direction_to(goal)))

# Foot targets travel backwards by the distance the root covered during
# stance. Solve the 22 / 23 unit segments in the rotating pelvis frame.
func _plant(suffix:String,anchor:Vector3,weight:float)->void:
	var thigh:Node3D=joints["Thigh"+suffix]
	var shin:Node3D=joints["Shin"+suffix]
	var ankle:Node3D=joints["Foot"+suffix]
	var hip:Node3D=joints.Hips
	var goal:=hip.transform.affine_inverse()*anchor-thigh.position
	var length:=clampf(goal.length(),1.1,44.98)
	var axis:=goal.normalized()
	var along:=(length*length+22*22-23*23)/(2*length)
	var front:=Vector3.BACK.slide(axis).normalized()
	var knee:=axis*along+front*sqrt(maxf(0,22*22-along*along))
	var upper:=Basis(Quaternion(Vector3.DOWN,knee.normalized()))
	var lower:=Basis(Quaternion(Vector3.DOWN,(axis*length-knee).normalized()))
	thigh.basis=thigh.basis.slerp(upper,weight)
	shin.basis=shin.basis.slerp(upper.inverse()*lower,weight)
	ankle.basis=ankle.basis.slerp(lower.inverse()*hip.basis.inverse(),weight)

# Reach from the shoulder to the palm in local torso space. Keep the
# elbows on opposite sides of the chest when both hands share the hilt.
func _hands(side:String,palm:Vector3)->void:
	var upper:Node3D=joints["Upper"+side]
	var lower:Node3D=joints["Lower"+side]
	var hand:Node3D=joints["Hand"+side]
	var target:=palm+Vector3.UP*3-upper.position
	var axis:=target.normalized()
	var offset:=clampf(target.length()*.5,.1,15.98)
	var pole:=Vector3(-1 if side=="L" else 1,-1,0).slide(axis).normalized()
	var elbow:=axis*offset+pole*sqrt(256-offset*offset)
	upper.basis=Basis(Quaternion(Vector3.DOWN,elbow.normalized()))
	lower.basis=upper.basis.inverse()*Basis(Quaternion(Vector3.DOWN,elbow.direction_to(target)))
	hand.basis=(upper.basis*lower.basis).inverse()
