extends "res://rebirth/ink.gd"
## Local joints are in side elevation. p is the foot position in simulation space.
@export_enum("Rin","Blade","Gunner","Chef","Witness","Warden","Marksman","Guest") var role:=0
@export var start:=Vector2.ZERO
var p:=Vector2.ZERO
var vel:=Vector2.ZERO
var aim:=Vector2.RIGHT
var face_dir:=1
var phase:=0.0
var hp:=1
var life:=0.0
var wait:=0.0
var tele:=0.0
var wind:=0.0
var locked:=Vector2.ZERO
var shove:=Vector2.ZERO
var stagger:=0.0
var dash:=0.0
var slash:=0.0
var blade_side:=1
var fire:=0.0
var hurt:=0.0
var immunity:=0.0
var fall:=0.0
var caught:=false
var gone:=false
var alert:=false
var burst:=0
var step_no:=0
var target:=Vector2.ZERO
var pathpoint:=Vector2.ZERO
var trailing:=0.0
var look:=0.0
var ghost:=false
var elite:=false

func setup()->void:
	p=start
	hp=[3,1,2,1,1,4,2,1][role]
	caught=role==4
	phase=sin(start.x)*PI
	pose(0)

func hostile()->bool: return role in [1,2,5,6]
func civilian()->bool: return role in [3,4,7]
func living()->bool: return hp>0 and not gone
func turn(dir:Vector2)->void:
	if dir.length_squared()<0.01: return
	aim=dir.normalized()
	if absf(aim.x)>0.05: face_dir=1 if aim.x>0 else -1

func pose(dt:float)->void:
	life+=dt
	position=proj(p)
	phase+=vel.length()*dt*0.044
	trailing=lerpf(trailing,clampf(-vel.x/380.0,-1.5,1.5),1-exp(-11*dt))
	if hp<=0: fall=minf(1,fall+dt*4.8)
	var size:float=1.22 if role==5 else 1.0
	scale=v(size,size)
	visible=not gone
	queue_redraw()

var held:=-1
var riposte:=false
var countered:=false
var spin_cut:=0.0

var awareness:=0.0
var investigate:=0.0
var react:=0.0
var startle:=0.0
var duck:=0.0
var sneak:=0.0
var last_known:=Vector2.ZERO
var memory:=0.0
var intent:=""
var route:Array[Vector2]=[]
var destination:=Vector2.ZERO
var path_revision:=-1
var watch_angle:=1.34
var reach:=0.0
var keeper:=false
var guarding:=false
var brace_time:=0.0
var guard_cd:=0.0
var delivery:=Vector2.ZERO
var carrying:=false
