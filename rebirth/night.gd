extends "res://rebirth/ink.gd"
const Person:=preload("res://rebirth/person.gd")
const PERSON:=preload("res://rebirth/person.tscn")
enum {TITLE,PLAY,DEAD,CLEAR,PAUSE,FINALE}
const LIFT:=Vector2(1400,77)
const GATE:=Vector2(326,475)
const HOME:=Vector2(145,475)
const FILE:="user://last_call.cfg"
const CLIPS:={
	"cut":preload("res://rebirth/audio/cut.wav"),"draw":preload("res://rebirth/audio/draw.wav"),
	"hurt":preload("res://rebirth/audio/fx_hurt.ogg"),"dash":preload("res://rebirth/audio/fx_dash.ogg"),
	"bank":preload("res://rebirth/audio/fx_bank.ogg"),"shot":preload("res://rebirth/audio/fx_auto.ogg"),
	"rift":preload("res://rebirth/audio/fx_split.ogg"),"breach":preload("res://rebirth/audio/fx_blast.ogg"),
	"star":preload("res://rebirth/audio/fx_star.ogg"),"ring":preload("res://rebirth/audio/fx_seal.ogg"),
	"click":preload("res://rebirth/audio/tap.wav"),"metal":preload("res://rebirth/audio/fx_impact.ogg")}
const MUSIC:=[
	[preload("res://rebirth/audio/market_air.ogg"),preload("res://rebirth/audio/market_pulse.ogg"),preload("res://rebirth/audio/market_iron.ogg")],
	[preload("res://rebirth/audio/records_air.ogg"),preload("res://rebirth/audio/records_pulse.ogg"),preload("res://rebirth/audio/records_iron.ogg")],
	[preload("res://rebirth/audio/assembly_air.ogg"),preload("res://rebirth/audio/assembly_pulse.ogg"),preload("res://rebirth/audio/assembly_iron.ogg")]]
@export var rooms:Array[PackedScene]
@export var cast_scene:PackedScene=PERSON
@export var run_speed:=346.0
@export var blade_reach:=166.0
@export var dash_speed:=1140.0
@export var show_blood:=true
var mode:=TITLE
var furniture:Array[Dictionary]=[]
var loot:Array[Dictionary]=[]
var held:=-1
var ammo:=0
var shot_cd:=0.0
var cam_zoom:=1.16
var chapter:=0
var unlocked:=0
var hardcore:=false
var records:Dictionary={}
var game_time:=0.0
var elapsed:=0.0
var world_clock:=0.0
var tick:=0.0
var state_age:=0.0
var breached:=false
const Rules:=preload("res://rebirth/rules.gd")
var rules:=Rules.standard()
var economical:=false
const LIGHTWEIGHT:={"render_size":0.0,"ao":0.0,"bloom":0.0,"lens":0.0,"bounce_light":0.0,"mirror":0.0,"flies":0.0,"prints":0.0,"transmit":0.0}
var nav:=AStar2D.new()
var revision:=0
var lure_cd:=0.0
var lure_at:=Vector2.ZERO
var lure_age:=99.0
var lure_from:=Vector2.ZERO
var request_lure:=false
var silent_count:=0
var perfect_count:=0
var perfect_count_time:=0.0
var alert_reason:=""
var callouts:Array[Dictionary]=[]
var sneaking:=false
var slip_requested:=false
var suspicion:=0.0
var breaches:=0.0
var invincible:=false
var frozen:=false
var sandbox:=false
var tuning:= {"time":1.0,"dash_length":0.157,"dash_recovery":0.59,"strike":0.305,"parry":96.0,"speed":1070.0,"refill":2.15,"focus":0.30,"grace":0.76,"focus_pool":2.0,"damage":2.0,"star_damage":1.0,"lives":3.0,"gore":1.0,"force":1.0,"sparks":1.0,"alarm":3.1,"guards":2.0}
var modifiers:Dictionary={}
var prototype:=0
var phantom:Array[Dictionary]=[]
var lives_lost:=0
var waves:=0
var alert_clock:=0.0
var alert_pending:=false
var safehouse:=false
var clean_bonus:=0.0
var alarm_off:=false
var last_table:=-1
var cover_grace:=0.0
var check_at:=-1.0
var scouting:=false
var scars:Array[Vector2]=[]
var style:=0
var reaction:=""

var shots:Array[Dictionary]=[]
var bits:Array[Dictionary]=[]
var marks:Array[Dictionary]=[]
var trails:Array[Dictionary]=[]
var foes:Array[Person]=[]
var people:Array[Person]=[]
var rin:Person
var witness:Person
var walls:Array[Rect2]=[]
var layout:Node2D
var cursor:=Vector2(550,530)
var goal:=GATE
var dash_dir:=Vector2.RIGHT
var attack_dir:=Vector2.RIGHT
var combo:=0
var peak:=0
var returns:=0
var lost:=0
var saved:=false
var rescued:=false
var finish_time:=0.0
var last_kill:=-10.0
var stars:=2
var recharge:=0.0
var focus:=1.0
var slowed:=false
var dash_cd:=0.0
var cut_cd:=0.0
var throw_cd:=0.0
var freeze:=0.0
var shake:=0.0
var shake_enabled:=true
var blood_time:=0.0
var note:=""
var note_left:=0.0
var death_cause:=""
var pending_cut:=0.0
var pending_dash:=0.0
var pending_star:=0.0
var strike_due:=false
var strike_swept:=false
var can_save:=true
@onready var lab=$Workshop
var training:=false
var attempts:=1
var music:=0.62
var effects:=0.78
var voices:Array[AudioStreamPlayer]=[]
var voice_index:=0
var live_input:=true
var mouse_held:=false
var at_exit:=false
var interact:=false
var advance:=false
var unlocked_now:=false
var quiet:=false
var heart:=0.0
var aimed:=false
var combat_over:=false
var result:=""
var hover:=""
var flash:=0.0
var room_best:=0.0
var last_window:=false
var intro_skip:=false
@onready var actors:Node2D=$World/Actors
@onready var hud:Node2D=$Interface
@onready var stage:Node2D=$World

func _ready()->void:
	can_save=not (OS.get_cmdline_args().has("--script") or OS.get_cmdline_args().has("-s"))
	var cfg:=ConfigFile.new()
	if can_save and cfg.load(FILE)==OK:
		unlocked=clampi(cfg.get_value("save","chapter",0),0,rooms.size()-1)
		records=cfg.get_value("save","best",{})
		show_blood=cfg.get_value("settings","blood",true)
		shake_enabled=cfg.get_value("settings","shake",true)
		set_performance(cfg.get_value("settings","economical",false))
		music=cfg.get_value("settings","music",music)
		effects=cfg.get_value("settings","effects",effects)
	for i in 12:
		var s:=AudioStreamPlayer.new()
		$Audio.add_child(s)
		voices.append(s)
	for n in [$World/Effects,$Interface,$World/Models]:
		n.game=self
	for id in [1,2,5,6]:
		modifiers[id]={"health":float([0,1,2,0,0,7,2][id]),"speed":1.0,"turn":1.0,"tell":1.0,"velocity":1.0,"recovery":1.0,"burst":3.0,"damage":1.0,"range":1.0}
	lab.bind(self)
	randomize()
	rebuild()
	get_window().focus_exited.connect(_focus_lost)
	if OS.get_cmdline_user_args().has("--breach"): start()

func _exit_tree()->void:
	for player in voices:player.stop()
	for player in $Music.get_children():player.stop()

func _focus_lost()->void:
	if can_save and live_input and mode==PLAY and not lab.visible: pause_game()

func set_performance(enabled:bool)->void:
	economical=enabled
	var original:=Rules.standard()
	for key in LIGHTWEIGHT:
		rules[key]=LIGHTWEIGHT[key] if enabled else original[key]

func save_profile()->void:
	if not can_save or sandbox: return
	var cfg:=ConfigFile.new()
	cfg.set_value("save","chapter",unlocked)
	cfg.set_value("save","best",records)
	cfg.set_value("settings","economical",economical)
	cfg.set_value("settings","blood",show_blood)
	cfg.set_value("settings","shake",shake_enabled)
	cfg.set_value("settings","music",music)
	cfg.set_value("settings","effects",effects)
	if cfg.save(FILE)!=OK: push_warning("Unable to save record")

func _key()->String: return str(chapter)+("x" if hardcore else "")
func sound(key:String,db:float=-7,pitch:float=1)->void:
	if effects<=0 or quiet or DisplayServer.get_name()=="headless": return
	voice_index=(voice_index+1)%voices.size()
	var s:=voices[voice_index]
	s.stream=CLIPS[key]
	s.pitch_scale=pitch
	s.volume_db=db+linear_to_db(effects)
	s.play()

func score()->void:
	if DisplayServer.get_name()=="headless": return
	for i in 3:
		var player:AudioStreamPlayer=$Music.get_child(i)
		if player.stream==MUSIC[chapter][i] and player.playing: continue
		var song:AudioStreamOggVorbis=MUSIC[chapter][i]
		song.loop=true
		player.stream=song
		player.volume_db=-65
		player.play()

func _mix(dt:float)->void:
	if DisplayServer.get_name()=="headless": return
	var active:=breached and not sneaking and mode==PLAY and not combat_over
	var vol:=[0.6,0.64 if active else 0.1,0.48 if active else 0.0]
	for i in 3:
		var s:AudioStreamPlayer=$Music.get_child(i)
		var rate:=music*float(vol[i])*(0.39 if mode in [DEAD,PAUSE] else 1.0)
		s.volume_linear=lerpf(s.volume_linear,rate,1-exp(-6*dt))
		s.pitch_scale=lerpf(s.pitch_scale,0.78 if slowed else 1.0,1-exp(-6*dt))

func _actor(id:int,at:Vector2)->Person:
	var unit:Person=cast_scene.instantiate()
	unit.role=id
	unit.start=at
	actors.add_child(unit)
	unit.setup()
	if unit.hostile():unit.hp=int(modifiers[id].health)
	$World/Models.add_unit(unit)
	return unit

func rebuild()->void:
	$World/Models.clear()
	for child in actors.get_children():
		actors.remove_child(child)
		child.queue_free()
	if layout: layout.queue_free()
	layout=rooms[chapter].instantiate()
	$Layout.add_child(layout)

	foes.clear()
	people.clear()
	walls.clear()
	furniture.clear()
	loot.clear()
	held=-1
	ammo=0
	shot_cd=0
	for node in layout.get_node("Cover").get_children():
		var surface:=Rect2(node.position,node.size)
		walls.append(surface)
		furniture.append({"rect":surface,"hp":int(rules.durability),"flip":0})
	revision+=1
	nav.clear()
	rin=_actor(0,HOME)
	rin.hp=1 if hardcore else int(tuning.lives)
	for marker in layout.get_node("Cast").get_children():
		var unit:=_actor(int(marker.get_meta("role")),marker.position)
		unit.face_dir=-1 if marker.position.x>750 else 1
		unit.wait=float(marker.get_meta("delay",0.48))
		unit.step_no=foes.size()
		unit.delivery=marker.get_meta("delivery",Vector2.ZERO)
		unit.keeper=unit.role==1 and marker.get_meta("keeper",false)
		if unit.keeper and rules.keeper:unit.hp+=int(rules.keeper_hp)
		unit.watch_angle=deg_to_rad(marker.get_meta("watch_angle",rad_to_deg(1.34+unit.step_no*.91)))
		unit.turn(Vector2.from_angle(unit.watch_angle))
		if unit.hostile():
			if marker.get_meta("sentry",false):
				unit.elite=true
				unit.hp+=int(rules.sentry)
			foes.append(unit)
		else:
			people.append(unit)
			if unit.role==4:witness=unit
	shots.clear()
	phantom.clear()
	scars.clear()
	alert_clock=tuning.alarm
	alarm_off=false
	check_at=-1
	last_table=-1
	cover_grace=0
	scouting=false
	waves=0
	lives_lost=0
	alert_pending=false
	safehouse=false
	style=0
	reaction=""
	trails.clear()
	marks.clear()
	bits.clear()
	pending_cut=0
	pending_dash=0
	pending_star=0
	interact=false
	mouse_held=false
	strike_due=false
	breached=false
	sneaking=false
	slip_requested=false
	suspicion=0
	lure_cd=0
	lure_age=99
	request_lure=false
	silent_count=0
	perfect_count=0
	perfect_count_time=0
	alert_reason=""
	callouts.clear()
	saved=false
	rescued=false
	at_exit=false
	combat_over=false
	death_cause=""
	elapsed=0
	game_time=0
	world_clock=0
	breaches=0
	blood_time=0
	flash=0
	shake=0
	freeze=0
	focus=1
	slowed=false
	cut_cd=0
	throw_cd=0
	dash_cd=0
	note_left=0
	peak=0
	combo=0
	returns=0
	lost=0
	last_kill=-10
	stars=2
	recharge=0
	state_age=0
	stage.position=Vector2.ZERO
	room_best=records.get(_key(),0.0)
	track=Vector2(696,421) if mode==TITLE else Vector2(394,463)
	mag=0.88 if mode==TITLE else 1.16
	$World/Models.build_room(self)
	score()

func start()->void:
	mode=PLAY
	rebuild()
	Input.mouse_mode=Input.MOUSE_MODE_HIDDEN
	sound("draw",-8)
	cursor=get_local_mouse_position()

func pause_game()->void:
	mode=PAUSE
	slowed=false
	mouse_held=false
	pending_cut=0
	pending_dash=0
	pending_star=0
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	stage.position=Vector2.ZERO

func action(id:String)->void:
	sound("click",-12)
	match id:
		"lab":lab.toggle()
		"play","retry":
			attempts+=int(mode!=TITLE)
			start()
		"resume":
			mode=PLAY
			Input.mouse_mode=Input.MOUSE_MODE_HIDDEN
		"menu":
			chapter=mini(chapter,unlocked)
			mode=TITLE
			attempts=1
			Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
			rebuild()
		"next":
			chapter+=1
			attempts=1
			start()
		"hard":
			hardcore=not hardcore
			rebuild()
		"left","right":
			chapter=posmod(chapter+(1 if id=="right" else -1),unlocked+1)
			rebuild()
		"exit":get_tree().quit()
		"blood":show_blood=not show_blood
		"shake":shake_enabled=not shake_enabled
		"performance":set_performance(not economical)
		"music":music=fposmod(roundf(music*5.0)+1,6.0)/5
		"sound":effects=fposmod(roundf(effects*5.0)+1,6.0)/5
	if id in ["blood","shake","music","sound","performance"]:save_profile()

func _input(e:InputEvent)->void:
	if not live_input:return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F1:
		lab.toggle()
		get_viewport().set_input_as_handled()
		return
	if lab.visible:return
	if e is InputEventMouse:
		cursor=make_input_local(e).position
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:mouse_held=false
		if not e.pressed:return
		if mode!=PLAY:
			if e.button_index==MOUSE_BUTTON_LEFT:
				var chosen:String=hud.pick(cursor)
				if chosen!="" and (mode not in [DEAD,CLEAR,FINALE] or state_age>0.18): action(chosen)
			return
		if e.button_index==MOUSE_BUTTON_LEFT:
			mouse_held=true
			pending_cut=rules.cut_buffer
		elif e.button_index==MOUSE_BUTTON_RIGHT:pending_star=rules.throw_buffer
	if e is InputEventKey and e.pressed and not e.echo:
		var key:Key=e.keycode
		match mode:
			TITLE:
				if key in [KEY_ENTER,KEY_SPACE]:action("play")
				elif key==KEY_H:action("hard")
				elif key==KEY_LEFT:action("left")
				elif key==KEY_RIGHT:action("right")
				elif key==KEY_ESCAPE:action("exit")
			PLAY:
				if key==KEY_ESCAPE:pause_game()
				elif key==KEY_R:action("retry")
				elif key==KEY_SPACE:pending_dash=rules.dash_buffer
				elif key==KEY_E:interact=true
				elif key==KEY_Q and sneaking:request_lure=true
				elif key==KEY_C and not breached:slip_requested=true
				elif key==KEY_X:held=-1
			PAUSE:
				if key in [KEY_ESCAPE,KEY_ENTER]:action("resume")
				elif key==KEY_R:action("retry")
				elif key==KEY_M:action("menu")
			DEAD,CLEAR,FINALE:
				if key==KEY_R:action("retry")
				elif key==KEY_ENTER:action("next" if mode==CLEAR else "menu" if mode==FINALE else "retry")
				elif key in [KEY_ESCAPE,KEY_M]:action("menu")

func _physics_process(dt:float)->void:
	if not live_input or lab.visible:return
	var move:=v(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))).normalized()
	cursor=get_local_mouse_position()
	if mode==PLAY and mouse_held and (shot_cd<0.08 if held>=0 else cut_cd<0.08):pending_cut=0.10
	frame(dt,(VIEW.affine_inverse()*move).normalized(),Input.is_key_pressed(KEY_SHIFT))

func frame(dt:float,move:Vector2,hold:bool)->void:
	dt*=float(tuning.time)
	state_age+=dt
	_mix(dt)
	if mode==PAUSE:return
	tick+=dt
	if mode in [DEAD,CLEAR,FINALE]:
		if state_age<0.6: _animate(dt*0.55)
		return
	if freeze>0 and rules.hit_pause>0:
		freeze-=dt/rules.hit_pause
		return
	scouting=mode==PLAY and not breached and hold and rules.scout>0
	slowed=mode==PLAY and hold and not scouting and focus>0.002
	if slowed:focus=maxf(0,focus-dt/float(tuning.focus_pool))
	elif not hold:focus=minf(1,focus+dt*0.13)
	var d:=dt*(float(tuning.focus) if slowed else 1.0)
	world_clock+=d
	if mode==PLAY:
		elapsed+=dt
		game_time+=d
		if breached:breaches+=dt
		_player(d,move)
		if mode!=PLAY:return
	for unit in foes:
		if not unit.living(): continue
		if breached and not sneaking and not frozen:_think(unit,d)
		elif not breached or sneaking:_idle(unit,d)
		if mode==DEAD:break
	if mode!=DEAD:
		for unit in people:
			if unit.living():_civilian(unit,d)
		_projectiles(d)
		_alarm(d)
		if breached and not alert_pending and not combat_over and mode==PLAY and (remaining()==0 or (sneaking and saved and alarm_off and rules.ghost>0)):
			combat_over=true
			notify_player("Unseen   /   Reach the lift" if sneaking else "All clear   /   Lift online",1.3)
			sound("ring",-11)
			shots.clear()
			phantom.clear()
			pending_cut=0
			pending_star=0
			strike_due=false
			mouse_held=false
	_animate(d)

func _animate(d:float)->void:
	if mode==PLAY:
		var lookahead:Vector2=rin.p+rin.aim*rules.lead
		var goal_center:=v(clampf(lookahead.x,389,1193),clampf(lookahead.y,245,701))
		if breached:scouting=false
		if scouting:goal_center=v(822,412)
		track=track.lerp(goal_center,1-exp(-(rules.glide if scouting else rules.follow)*d))
		mag=lerpf(mag,rules.survey if scouting else cam_zoom,1-exp(-(rules.glide if scouting else 5.0)*d))
	rin.held=held
	$World/Models.sync(self,d)
	for unit in actors.get_children():
		if not unit.living():unit.hurt=0
		unit.pose(d)
		$World/Models.pose(unit,d)
	for arr in [bits,trails,callouts]:
		for i in range(arr.size()-1,-1,-1):
			var b:Dictionary=arr[i]
			b.time-=d
			if b.time<=0:arr.remove_at(i)
			elif b.has("vel"):
				b.p+=b.vel*d
				b.vel.y+=b.gravity*d
				b.spin+=d*9
	shake=move_toward(shake,0,45*d)
	flash=move_toward(flash,0,5*d)
	stage.position=Vector2(randf_range(-shake,shake),randf_range(-shake,shake)) if shake_enabled and mode==PLAY else Vector2.ZERO
	note_left-=d
	rin.sneak=move_toward(rin.sneak,float(sneaking),d*7)

func remaining()->int:
	var count:=0
	for f in foes:
		if f.living():count+=1
	return count

func notify_player(text:String,duration:=1.3)->void:
	note=text
	note_left=duration

func blocked(a:Vector2,b:Vector2,padding:=0.0,gunline:=false)->bool:
	if (a.x-326)*(b.x-326)<0:
		var crossing:=lerpf(a.y,b.y,(326-a.x)/(b.x-a.x))
		if not breached or absf(crossing-475)>97-padding:return true
	for i in walls.size():
		if gunline and not furniture[i].flip:continue
		var rect:=walls[i]
		var area:=rect.grow(padding)
		if area.has_point(a) or area.has_point(b):return true
		var u:=v(area.end.x,area.position.y)
		var z:=v(area.position.x,area.end.y)
		for edge in [area.position,u,area.end,z]:
			var other:=area.end if edge==u or edge==z else z
			if edge==area.position:other=u
			if edge==z:other=area.position
			if Geometry2D.segment_intersects_segment(a,b,edge,other)!=null:return true
	return false

func _valid(p:Vector2)->bool:
	if p.x<35 or p.x>1490 or p.y<39 or p.y>936:return false
	if p.y<99 and (absf(p.x-476)<111 or absf(p.x-1185)<111):return false
	if p.y<79 and absf(p.x-706)<41:return false
	if absf(p.x-326)<31 and (not breached or absf(p.y-475)>97): return false
	for rect in walls:
		if rect.grow(16).has_point(p): return false
	return true

func slide(unit:Person,by:Vector2)->void:
	var next:=unit.p+v(by.x,0)
	if _valid(next):unit.p=next
	elif unit==rin and absf(by.x)>1 and absf(by.y)<.2:
		_slide_corner(unit,by.x*Vector2.RIGHT)
	next=unit.p+v(0,by.y)
	if _valid(next):unit.p=next
	elif unit==rin and absf(by.y)>1 and absf(by.x)<.2:
		_slide_corner(unit,by.y*Vector2.DOWN)

func _slide_corner(unit:Person,step:Vector2)->void:
	var side:=step.normalized().orthogonal()
	for k in range(1,int(rules.corner)+1):
		for sign_dir in [-1,1]:
			var offset:Vector2=side*k*sign_dir
			if _valid(unit.p+offset) and _valid(unit.p+step+offset):
				unit.p+=step+offset
				return

func _advance(unit:Person)->void:
	if unit==rin: return
	for peer in foes:
		if peer!=unit and peer.living() and peer.p.distance_to(unit.p)<rules.space:
			slide(unit,unit.p.direction_to(peer.p)*-1.6)

func _aim()->Vector2:
	var raw:=ground(cursor-stage.position,62)
	var best:float=rules.assist
	if alert_pending and cursor.distance_to(proj(RELAY,60))<51:return rin.p.direction_to(RELAY)
	for unit in foes:
		if not unit.living():continue
		var dist:=cursor.distance_to(proj(unit.p,62))
		if dist<best:
			raw=unit.p
			best=dist
	return rin.p.direction_to(raw) if raw.distance_to(rin.p)>1 else rin.aim

func _cool(unit:Person,d:float)->void:
	unit.hurt=maxf(0,unit.hurt-d)
	unit.stagger=maxf(0,unit.stagger-d)
	unit.fire=maxf(0,unit.fire-d)
	unit.reach=maxf(0,unit.reach-d)
	unit.immunity=maxf(0,unit.immunity-d)
	unit.slash=maxf(0,unit.slash-d)
	unit.dash=maxf(0,unit.dash-d)
	unit.spin_cut=maxf(0,unit.spin_cut-d)
	if unit.shove.length_squared()>4:
		slide(unit,unit.shove*d)
		unit.shove*=exp(-15*d)

func _player(d:float,move:Vector2)->void:
	_cool(rin,d)
	# A last step past a table should not eat an E press. Revalidate
	# the same table and hand reach before honoring this short grace.
	cover_grace=maxf(0,cover_grace-d)
	var adjacent:=_adjacent_table()
	if adjacent>=0:
		last_table=adjacent
		cover_grace=rules.cover_grace
	perfect_count_time=maxf(0,perfect_count_time-d)
	dash_cd-=d
	cut_cd-=d
	throw_cd-=d
	shot_cd-=d
	if stars<2:
		recharge-=d
		if recharge<=0:
			stars+=1
			recharge=tuning.refill
	var dir:=_aim()
	if rin.slash<=0.06 and rin.dash<=0 and rin.reach<=0:rin.turn(dir)
	if slip_requested:
		slip_requested=false
		if not breached and rin.p.distance_to(GATE)<maxf(190,blade_reach+22):
			breached=true
			sneaking=true
			rin.p=GATE+v(48,0)
			sound("draw",-14,.64)
			notify_player("Q   Throw a lure      E   Disarm from behind",2.4)
			return
	if sneaking:
		if pending_cut>0 or pending_star>0 or pending_dash>0:_alert("Weapon drawn")
		else:_infiltrate(d)
	request_lure=false
	if not breached and rin.p.distance_to(GATE)<maxf(190,blade_reach+22) and (interact or pending_cut>0 or pending_dash>0):
		_breach()
		pending_cut=0
		pending_dash=0
		interact=false
		return
	if not breached:
		pending_star=0
		if interact:notify_player("Move closer to the paper screen.")

	if interact:
		if sneaking and not alarm_off and rin.p.distance_to(RELAY)<93:
			alarm_off=true
			if rules.check_line and rules.keeper and foes.any(func(u):return u.keeper and u.living()):
				check_at=game_time+rules.check_delay
				notify_player("Line cut   /   Q   Lure the keeper away",2.3)
			else:
				notify_player("Line cut   /   Free the witness without being seen." if rules.ghost else "Line cut   /   Backup disabled",2.3)
			sound("rift")
		elif can_release():
			witness.caught=false
			rescued=true
			witness.alert=true
			focus=1
			notify_player("Keep the way to the lift clear.")
			sound("ring",-9,1.3)
		elif sneak_target():
			_disarm(sneak_target())
		elif nearby_weapon()>=0:
			var drop:Dictionary=loot.pop_at(nearby_weapon())
			held=drop.id
			ammo=int(rules.rifle_ammo if held==6 else rules.smg_ammo)
			sound("draw",-8)
		elif nearby_table()>=0:
			if sneaking:_alert()
			flip_table(nearby_table())
		elif breached and rin.p.distance_to(LIFT)<112:
			if combat_over:
				_finish()
				return
			else: notify_player("Lift locked   /   Guards remain")
	interact=false
	if pending_dash>0 and dash_cd<=0 and not strike_due:
		pending_dash=0
		dash_dir=move if move.length()>0 else dir
		rin.dash=tuning.dash_length
		rin.immunity=maxf(rin.immunity,rules.dash_safe)
		rin.turn(dash_dir)
		dash_cd=tuning.dash_recovery
		sound("dash",-9)
		if prototype==1:phantom.append({"p":rin.p,"time":0.44})
		if prototype==3 and stars==0 and focus>0.3:
			focus-=0.3
			stars=2
	if held>=0 and pending_cut>0 and shot_cd<=0:
		pending_cut=0
		shot_cd=rules.rifle_cd if held==6 else rules.smg_cd
		_launch(rin.p,dir,1510,true,false)
		shots.back().gun=true
		shots.back().damage=rules.rifle_power if held==6 else rules.smg_power
		ammo-=1
		if ammo<=0:
			shots.back().thrown=held
			shots.back().v=dir*889
			held=-1
			shots.back().damage=rules.throw_power
		rin.fire=0.12
		sound("shot",-6)
	elif pending_cut>0 and cut_cd<=0 and held<0:
		pending_cut=0
		rin.turn(dir)
		attack_dir=dir
		rin.slash=0.24
		rin.blade_side*=-1
		strike_due=true
		strike_swept=false
		cut_cd=tuning.strike
		sound("cut",-11,1.15 if rin.blade_side>0 else 1.0)
	elif pending_star>0 and throw_cd<=0 and stars>0 and rin.slash<0.12:
		pending_star=0
		if stars==2:recharge=tuning.refill
		stars-=1
		throw_cd=0.30
		rin.fire=0.18
		rin.turn(dir)
		sound("star",-7)
		_launch(rin.p,dir,tuning.speed,true,false)
	pending_cut-=d
	pending_dash-=d
	pending_star-=d
	var speed:float=run_speed*(rules.creep if sneaking else 1.0)*(0.8 if rin.slash>0.10 else 1.0)
	rin.vel=move*speed
	if rin.dash>0:rin.vel=dash_dir*dash_speed
	elif rin.slash>0.13:rin.vel+=attack_dir*rules.step_in
	if rin.dash>0 or rin.slash>0.14:
		trails.append({"p":rin.p,"time":0.16,"dir":rin.face_dir,"color":ICE})
	slide(rin,rin.vel*d)
	if strike_due and rin.slash<=0.19:
		_sweep()
		if rin.slash<0.105:strike_due=false
	at_exit=breached and combat_over and rin.p.distance_to(LIFT)<112

func _alert(reason:="Noise")->void:
	sneaking=false
	combat_over=false
	alert_reason=reason
	alert_pending=not alarm_off and int(tuning.guards)>0
	for unit in people+foes:
		if not unit.living():continue
		unit.alert=true
		if unit.carrying:
			unit.carrying=false
			_spark(unit.p,GOLD,8)
			sound("metal",-17,1.45)
		unit.last_known=rin.p
		unit.investigate=0
		unit.awareness=0
		unit.vel=Vector2.ZERO
		var distance:float=unit.p.distance_to(rin.p)
		unit.react=rules.reaction+rules.propagate*minf(1,distance/1140.0)
		unit.startle=rules.recoil
		if unit.hostile():
			unit.wait=maxf(.02,unit.wait-unit.react*.75)
			unit.memory=rules.memory
		elif not unit.caught:
			unit.wait=unit.react
			unit.duck=rules.duck
	if reason!="Breach":notify_player(reason+"   /   Guards alerted",1.0)
	sound("click",-8,0.65)

func _breach()->void:
	breached=true
	_alert("Breach")
	freeze=0.064
	shake=9
	flash=0.44
	rin.p=GATE-v(20,0)
	rin.turn(Vector2.RIGHT)
	rin.dash=rules.breach_time
	dash_dir=Vector2.RIGHT
	rin.immunity=rules.door_grace
	rin.slash=0.24
	attack_dir=Vector2.RIGHT
	strike_due=true
	strike_swept=false
	cut_cd=0.25
	sound("breach",-5)
	sound("cut",-5)
	for j in int(rules.splinters):
		var b:=proj(GATE)+v(randf_range(-17,5),randf_range(-158,34))
		_piece(b,v(randf_range(105,706),randf_range(-320,88)),[GOLD,c("b56046"),WHITE][j%3],randf_range(3,14),0.62,950,"wood")

func _sweep()->void:
	for list in [foes,people]:
		for unit in list:
			if not unit.living() or unit.immunity>0 or unit.caught: continue
			var offset:Vector2=unit.p-rin.p
			if offset.length()>blade_reach or (offset.length()>52 and offset.normalized().dot(attack_dir)<0.26): continue
			if blocked(rin.p,unit.p):continue
			_hit(unit,attack_dir,int(tuning.damage) if unit.stagger>0 or unit.role!=5 else 1,true)
			strike_swept=true

func _hit(unit:Person,dir:Vector2,damage:int,cut:bool,pierce:=false)->void:
	if not unit.living() or unit.immunity>0:return
	if unit.civilian() and rules.safety and (combat_over or (rescued and unit==witness)):return
	# Only ordinary frontal hits meet steel. A bank, return or flank
	# beats the stance. The answering cut commits like an ordinary lunge.
	if unit.guarding and rules.keeper and unit.stagger<=0 and not pierce and unit.aim.dot(-dir)>=cos(deg_to_rad(rules.guard_arc*.5)):
		unit.guarding=false
		unit.guard_cd=rules.guard_cd
		unit.brace_time=0
		unit.immunity=.16
		unit.vel=Vector2.ZERO
		unit.tele=rules.answer*modifiers[1].tell
		unit.wind=unit.tele
		unit.turn(-dir)
		if cut:rin.shove=-dir*rules.repel
		_spark(unit.p,GOLD,12)
		callout(unit,"PARRY",GOLD,.38)
		sound("metal",-6,.85)
		freeze=.046
		return
	unit.guarding=false
	unit.react=0
	unit.startle=0
	if unit.role==5 and (unit.riposte or (unit.stagger<=0 and unit.wait<0.18 and unit.wind<=0 and not cut and unit.aim.dot(dir)<-0.42)):
		_spark(unit.p,GOLD,14)
		sound("metal")
		return
	if unit.elite and unit.aim.dot(dir)>.45:damage+=int(rules.rear_bonus)
	unit.hp-=damage
	var counter:bool=unit.role==5 and not unit.countered and unit.hp>0 and unit.hp<=ceilf(float(modifiers[5].health)*.5)
	unit.immunity=0.155
	unit.stagger=rules.stun
	unit.dash=0
	unit.wind=0
	unit.burst=0
	unit.wait=0.19
	unit.shove=dir*365
	unit.hurt=0.14
	unit.vel=Vector2.ZERO
	if counter:
		unit.riposte=true
		unit.countered=true
		unit.tele=rules.counter*modifiers[5].tell
		unit.wind=unit.tele
		unit.stagger=0
		unit.shove=Vector2.ZERO
		notify_player("Iron sweep   /   Dash through the ring",.8)
		sound("rift",-7,.7)
	_spark(unit.p,WHITE,6)
	sound("metal",-10)
	if unit.hp<=0:
		if unit.role in [2,6]:loot.append({"p":unit.p,"id":unit.role})
		if unit.civilian():
			lost+=1
			notify_player("Civilian killed",1.5)
		else:
			combo=combo+1 if game_time-last_kill<1.85 else 1
			peak=maxi(combo,peak)
			last_kill=game_time
			focus=minf(1,focus+0.29)
			dash_cd=minf(dash_cd,rules.kill_recovery)
		_spill(unit.p,dir)
		shake=5*tuning.force
		freeze=0.052
	else:freeze=0.025

func _damage(source:String,dir:Vector2)->void:
	if rin.immunity>0 or mode!=PLAY or invincible:return
	lives_lost+=1
	rin.hp-=int(modifiers[{"Warden":5,"Blade":1,"Marksman":6,"Burst fire":2}[source]].damage)
	rin.hurt=0.18
	rin.immunity=tuning.grace
	rin.shove=dir*341
	combo=0
	shake=7
	flash=0.68
	freeze=0.067
	sound("hurt",-6)
	_spark(rin.p,RED,13)
	if rin.hp<=0:
		mode=DEAD
		state_age=0
		death_cause=source
		slowed=false
		_spill(rin.p,dir)
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		stage.position=Vector2.ZERO

func _finish()->void:
	state_age=0
	mode=CLEAR if chapter<rooms.size()-1 else FINALE
	slowed=false
	finish_time=breaches
	if not sandbox:unlocked=maxi(unlocked,mini(rooms.size()-1,chapter+1))
	if not sandbox and (room_best<=0 or finish_time<room_best):records[_key()]=finish_time
	result="A civilian died in the crossfire." if lost else ("Everyone made it out." if saved else "You left the line open.")
	if saved:
		result=["“Your sister called from the archive. They kept the tape.”","“They’re sending her last call to the furnace. Go.”","“Rin? It’s me. You can put the sword down now.”"][chapter]
	save_profile()
	sound("ring",-5)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	stage.position=Vector2.ZERO

func can_release()->bool:
	return breached and witness.living() and witness.caught and rin.p.distance_to(witness.p)<105 and not blocked(rin.p,witness.p)

func sneak_target()->Person:
	if not sneaking or rules.disarm<=0:return null
	var found:Person
	var radius:float=rules.disarm
	for u in foes:
		if not u.living() or u.role==5 or u.aim.dot(u.p.direction_to(rin.p))>-.26:continue
		var dist:=rin.p.distance_to(u.p)
		if dist<radius and not blocked(rin.p,u.p):
			found=u
			radius=dist
	return found

func callout(u:Person,line:String,col:Color,duration:=.72)->void:
	if rules.calls and callouts.size()<4:
		callouts.append({"owner":u,"text":line,"col":col,"time":duration})

func _disarm(u:Person)->void:
	rin.turn(rin.p.direction_to(u.p))
	rin.fire=.18
	rin.reach=.23
	# A quiet takedown has no active blade hitbox, blood or collateral damage.
	u.hp=0
	u.vel=Vector2.ZERO
	if u.role in [2,6]:loot.append({"p":u.p,"id":u.role})
	silent_count+=1
	sound("draw",-8,.68)
	_spark(u.p,ICE,5)
	callout(rin,"DISARM",ICE)
	for guard in foes:
		if guard.living() and sees(guard,u.p):
			guard.awareness=maxf(guard.awareness,.76)
			_investigate(guard,u.p)

func sees(u:Person,point:Vector2)->bool:
	var distance:=u.p.distance_to(point)
	var in_cone:bool=distance<rules.sight and u.aim.dot(u.p.direction_to(point))>cos(deg_to_rad(rules.cone*.5))
	return (distance<rules.touch or in_cone) and not blocked(u.p,point)

func _investigate(u:Person,at:Vector2)->void:
	u.target=at
	u.investigate=rules.inspect
	u.intent="CHECK"

func lure_point()->Vector2:
	var raw:=ground(cursor-stage.position)
	return (rin.p+(raw-rin.p).limit_length(rules.lure_range)).clamp(v(370,100),v(1460,910))

func can_lure(point:Vector2)->bool:
	return _valid(point) and not blocked(rin.p,point,0,true) and point.distance_to(rin.p)<=rules.lure_range+1

func listener(point:Vector2)->Person:
	var best:float=rules.hearing
	var nearest:Person
	for u in foes:
		if not u.living():continue
		var distance:=u.p.distance_to(point)
		if distance<best:
			best=distance
			nearest=u
	return nearest

func _infiltrate(d:float)->void:
	if check_at>=0 and game_time>=check_at:
		check_at=-1
		for keeper in foes:
			if keeper.keeper and keeper.living() and keeper.investigate<=0:
				_investigate(keeper,RELAY+v(0,73))
				callout(keeper,"The line?",GOLD,.8)
	lure_cd=maxf(0,lure_cd-d)
	var previous:=lure_age
	lure_age+=d
	if request_lure and lure_cd<=0 and rules.lure_range>0:
		lure_from=rin.p
		lure_at=lure_point()
		if can_lure(lure_at):
			rin.turn(lure_at-rin.p)
			rin.fire=.18
			lure_age=0
			lure_cd=rules.lure_cd
			sound("star",-15,.82)
		else:notify_player("Aim at open floor within reach.")
	if previous<.28 and lure_age>=.28:
		sound("bank",-6,.72)
		var nearest:=listener(lure_at)
		if nearest:
			_investigate(nearest,lure_at)
			if nearest.keeper and alarm_off and not rescued:
				notify_player("Keeper distracted   /   Cross to the witness",1.3)
			callout(nearest,"?",GOLD)
	suspicion=0
	for u in foes:
		if not u.living():continue
		var visible_target:=sees(u,rin.p)
		var point:=rin.p
		if rescued and witness.living() and sees(u,witness.p):
			visible_target=true
			point=witness.p
		if visible_target:
			if u.awareness<=0:callout(u,"?",GOLD,.35)
			u.awareness=minf(1,u.awareness+d/rules.spot)
			_investigate(u,point)
		else:u.awareness=maxf(0,u.awareness-d/rules.forget)
		suspicion=maxf(suspicion,u.awareness)
		if u.awareness>=1:
			_alert("Spotted")
			return

func _idle(u:Person,d:float)->void:
	var path:=v(sin(world_clock*.94+u.step_no)*59,cos(world_clock*.69+u.step_no*3)*19)
	var direction:=Vector2.from_angle(u.watch_angle+rules.scan*sin(world_clock*.82+u.step_no))
	var patrol:bool=u.role==1 and u.step_no>0 and not (u.keeper and rules.keeper)
	var home:=u.start+path if patrol else u.start
	u.vel=Vector2.ZERO
	u.intent="PATROL"
	if u.investigate>0:
		u.investigate-=d
		u.intent="CHECK"
		direction=u.p.direction_to(u.target)
		if u.p.distance_to(u.target)>57 and u.awareness<.1:
			u.vel=_route(u,u.target)*rules.search
	elif patrol or u.p.distance_to(home)>8:
		u.vel=_route(u,home)*minf(rules.patrol,u.p.distance_to(home)*2)
		if u.vel.length()>5:direction=u.vel.normalized()
	if direction!=Vector2.ZERO:
		u.turn(Vector2.from_angle(rotate_toward(u.aim.angle(),direction.angle(),rules.look*d)) if sneaking else direction)
	slide(u,u.vel*d)

func _civilian(u:Person,d:float)->void:
	u.vel=Vector2.ZERO
	if not u.alert and u.delivery!=Vector2.ZERO:
		u.carrying=rules.serve>0
		if u.carrying:
			var period:float=u.start.distance_to(u.delivery)/rules.serve+1.15
			var outward:=fmod(world_clock,period*2)<period
			var goal:=u.delivery if outward else u.start
			if u.p.distance_to(goal)>3:
				u.intent="SERVE"
				u.vel=_route(u,goal)*minf(rules.serve,u.p.distance_to(goal)/maxf(d,.001))
				u.turn(u.vel)
				slide(u,u.vel*d)
			else:
				u.intent="PLATE"
				u.turn(Vector2.RIGHT if outward else Vector2.UP)
		return
	if u.caught or not breached or (sneaking and u.role!=4):return
	if u.wait>0:
		u.wait-=d
		if u.wait<=0:
			u.turn(u.p.direction_to(GATE))
			callout(u,"Get down!" if u.role==3 else "Run!",WHITE)
		return
	u.startle=maxf(0,u.startle-d)
	if u.duck>0:
		u.duck=maxf(0,u.duck-d)
		u.intent="DUCK"
		return
	var dest:=LIFT if u.role==4 else v(65,475)
	if u.p.distance_to(dest)<37:
		u.gone=true
		if u.role==4:
			saved=true
			notify_player("Witness safe   /   +%d life"%int(rules.rescue_hp) if not hardcore and rin.hp<int(tuning.lives) and rules.rescue_hp else "Witness safe")
			rin.hp=mini(1 if hardcore else int(tuning.lives),rin.hp+int(rules.rescue_hp))
		return
	u.intent="FLEE"
	var dir:=_route(u,dest)
	if u.role!=4 and u.p.x>465 and u.p.distance_to(rin.p)<rules.avoid:
		var away:=rin.p.direction_to(u.p)
		var side:=dir.orthogonal()
		var dodge:=dir+side*signf(side.dot(away))*1.15
		if _valid(u.p+dodge*33):dir=dodge.normalized()
	u.vel=dir*rules.flee
	u.turn(dir)
	slide(u,u.vel*d)

# Visibility graph over the table corners. Points 0 and 1 are temporary
# endpoints. A flip or destruction invalidates cached paths for every actor.
func _nav_point(id:int,at:Vector2)->void:
	nav.add_point(id,at)
	for other in nav.get_point_ids():
		if id!=other and not blocked(at,nav.get_point_position(other),15.9):
			nav.connect_points(id,other)

func _build_nav()->void:
	var id:=2
	for wall in walls:
		if not wall.has_area():continue
		var area:=wall.grow(31)
		for p in [area.position,area.end,v(area.end.x,area.position.y),v(area.position.x,area.end.y)]:
			if _valid(p):
				_nav_point(id,p)
				id+=1
	for p in [v(394,475),v(240,475),v(390,118),v(698,112),v(1318,115)]:
		_nav_point(id,p)
		id+=1

func _route(u:Person,dest:Vector2)->Vector2:
	if not blocked(u.p,dest,15.9):
		u.route.clear()
		return u.p.direction_to(dest)
	if nav.get_point_count()==0:_build_nav()
	if u.path_revision!=revision or u.destination.distance_to(dest)>50 or u.route.is_empty() or blocked(u.p,u.route.front(),15.9):
		u.path_revision=revision
		u.destination=dest
		u.route.clear()
		_nav_point(0,u.p)
		_nav_point(1,dest)
		var path:=nav.get_point_path(0,1)
		for i in range(1,path.size()):u.route.append(path[i])
		nav.remove_point(0)
		nav.remove_point(1)
	while u.route.size()>1 and not blocked(u.p,u.route[1],15.9):u.route.pop_front()
	return u.p.direction_to(u.route[0] if not u.route.is_empty() else dest)

func _think(u:Person,d:float)->void:
	_cool(u,d)
	u.guard_cd=maxf(0,u.guard_cd-d)
	u.guarding=false
	if u.react>0:
		u.react=maxf(0,u.react-d)
		u.intent="REACT"
		if u.react<=0:
			u.turn(u.p.direction_to(u.last_known))
			if u.step_no in [1,3]:callout(u,"Contact!" if u.step_no==1 else "On it!",GOLD,.56)
		return
	u.startle=maxf(0,u.startle-d*1.6)
	if u.stagger>0 or u.spin_cut>0:return
	if u.riposte:
		u.vel=Vector2.ZERO
		u.wind-=d
		if u.wind<=0:
			u.riposte=false
			u.slash=.24
			u.spin_cut=.24
			u.wait=.97
			sound("cut",-5,.68)
			_spark(u.p,GOLD,27)
			if u.p.distance_to(rin.p)<rules.sweep and not blocked(u.p,rin.p,0,true):
				_damage("Warden",u.p.direction_to(rin.p))
			for j in int(rules.fan):
				_launch(u.p,Vector2.from_angle(j*TAU/rules.fan+.25),402*modifiers[5].velocity,false,false)
		return
	var contact:=not blocked(u.p,rin.p,1,true)
	if contact:
		u.last_known=rin.p
		u.memory=rules.memory
	else:u.memory=maxf(0,u.memory-d)
	var gap:=u.p.distance_to(u.last_known)
	var dir:=u.p.direction_to(u.last_known)
	u.intent="PURSUE" if contact else "SEARCH"
	var melee:=u.role in [1,5]
	var red:=u.role in [5,6]
	var mod:Dictionary=modifiers[u.role]
	var tempo:float=(1.16 if hardcore else 1.0)*(1.0+rules.tempo*chapter)
	var speed:float=tempo/mod.recovery
	if u.dash>0:
		u.vel=u.aim*rules.lunge
		slide(u,u.vel*d)
		if u.p.distance_to(rin.p)<74 and not blocked(u.p,rin.p):
			if rules.blue and not red and rin.slash>0.075 and rin.aim.dot(-u.aim)>-0.1:
				_hit(u,-u.aim,2,true)
				sound("bank")
				returns+=1
			else:_damage("Warden" if red else "Blade",u.aim)
			u.dash=0
		return
	u.vel=Vector2.ZERO
	if u.wind>0:
		u.intent="AIM"
		u.wind-=d
		if u.wind>rules.lock and contact:
			var rate:float=2.1 if melee else 1.06 if red else 1.34
			var lead:float=0 if melee else (rules.lead_sniper if red else rules.lead_smg)
			var prediction:=rin.p+rin.vel.limit_length(run_speed)*minf(lead,gap/1200)
			if not melee and not blocked(u.p,prediction,1,true):
				dir=u.p.direction_to(prediction)
			var angle:=rotate_toward(u.aim.angle(),dir.angle(),rate*d*speed*mod.turn)
			u.turn(Vector2.from_angle(angle))
		if u.wind<=0:
			if melee:
				u.dash=0.235 if red else 0.192
				u.slash=0.24
				u.wait=0.82
				sound("cut",-11,0.82)
			else:
				u.burst=1 if red else (int(mod.burst)+int(hardcore))
				u.wait=0
		return
	u.wait-=d*speed
	if u.burst>0:
		if u.wait<=0:
			var order:=0 if red else int(mod.burst)+int(hardcore)-u.burst
			var offset:float=0 if order==0 else deg_to_rad(rules.spread)*(1 if order%2 else -1)
			_launch(u.p,u.aim.rotated(offset),(1140 if red else 615)*mod.velocity,false,red)
			u.fire=0.14
			u.burst-=1
			u.wait=rules.burst_gap if u.burst else 0.93 if red else 1.09
			sound("shot",-8,0.75 if red else 1.13)
		return
	u.turn(dir)
	var clear:=contact and (not melee or not blocked(u.p,rin.p,4))
	var keeper:bool=u.keeper and rules.keeper>0
	if keeper:
		u.guarding=u.guard_cd<=0 and u.wait<.45 and u.slash<=0
		if alert_pending and gap>rules.defend:
			u.intent="HOLD"
			if u.p.distance_to(u.start)>10:
				u.vel=_route(u,u.start)*minf(171,u.p.distance_to(u.start)*4)
				slide(u,u.vel*d)
			return
	var reach:float=(245 if melee else 1230)*mod.range
	if keeper and u.guarding and clear and gap<=reach and u.brace_time<rules.brace:
		u.intent="BRACE"
		u.brace_time+=d
		return
	if gap<=reach and clear and u.wait<=0:
		u.brace_time=0
		u.guarding=false
		u.tele=(0.61 if red else 0.44 if melee else 0.62)*mod.tell/tempo
		u.wind=u.tele
		sound("click",-16,0.75 if red else 1.15)
		return
	var target:=u.last_known
	var side:=1 if u.step_no%2==0 else -1
	if not contact:
		if u.memory<=0 or gap<64:
			# Sweep to the opposite end of the last known lane instead of
			# continuing to track a hidden player through furniture.
			if u.memory<=0 or gap<40:
				u.last_known=v(465 if u.p.x>880 else 1350,209 if u.p.y>459 else 785)
				u.memory=rules.memory+1
			target=u.last_known
		elif not melee and side<0 and u.wait<=0:
			# Only the suppressor spends one burst breaking the cover.
			u.tele=.55*mod.tell
			u.wind=u.tele
			u.intent="SUPPRESS"
			return
	elif melee and gap>281 and u.step_no>0 and not keeper:
		var flank:Vector2=target+dir.orthogonal()*rules.flank*side
		if _valid(flank):
			target=flank
			u.intent="FLANK"
	var walk:=_route(u,target)
	if clear:
		if melee and gap<124:walk=Vector2.ZERO
		elif not melee and gap<241:walk=-dir
		elif not melee and gap<725:walk=dir.orthogonal()*(0.39 if (u.step_no%2)==0 else -0.39)
	if melee and u.wait>0.62 and u.slash>0:walk=Vector2.ZERO
	if walk.length()>0 and not _valid(u.p+walk*17) and clear and not melee:walk=dir.orthogonal()*(-side)
	u.vel=walk*(235 if melee else 191)*mod.speed*rules.advance*(1.16 if hardcore else 1.0)
	slide(u,u.vel*d)
	_advance(u)

func _launch(p:Vector2,dir:Vector2,speed:float,friendly:bool,red:bool)->void:
	shots.append({"p":p,"v":dir*speed,"friendly":friendly,"red":red,"bank":false,"returned":false,"range":1420.0,"dead":false})

func nearby_weapon()->int:
	for i in loot.size():
		if rin.p.distance_to(loot[i].p)<85 and not blocked(rin.p,loot[i].p):return i
	return -1

func nearby_table()->int:
	var current:=_adjacent_table()
	if current>=0:return current
	if cover_grace>0 and last_table>=0 and last_table<furniture.size():
		var tab:Dictionary=furniture[last_table]
		if tab.hp>0 and tab.flip==0 and tab.rect.grow(104).has_point(rin.p) and rin.dash<=0:return last_table
	return -1

func _adjacent_table()->int:
	for i in furniture.size():
		var tab:=furniture[i]
		if tab.hp>0 and tab.flip==0 and tab.rect.grow(77).has_point(rin.p):return i
	return -1

func flip_table(index:int)->void:
	var tab:=furniture[index]
	var surface:Rect2=tab.rect
	tab.flip=1 if rin.p.y>=surface.get_center().y else -1
	for j in 17:
		_piece(proj(surface.get_center(),39),v(randf_range(-253,253),randf_range(-390,-120)),[WHITE,GOLD,ICE][j%3],randf_range(3,8),.54,925,"wood")
	revision+=1
	nav.clear()
	walls[index]=Rect2(surface.position.x,(surface.position.y if tab.flip>0 else surface.end.y)-10,surface.size.x,20)
	sound("breach",-12,1.34)
	shake=4
	for u in foes:
		if u.living() and not u.riposte and surface.grow(66).has_point(u.p):
			u.guarding=false
			u.stagger=rules.flip_stun
			u.wind=0
			u.shove=v(0,-tab.flip*479)
			if not _valid(u.p):
				u.p.y=clampf(walls[index].get_center().y-40*tab.flip,30,930)
	_spark(surface.get_center(),GOLD,10)

func cover_index(p:Vector2)->int:
	for i in walls.size():
		if furniture[i].flip!=0 and walls[i].has_point(p):return i
	return -1

func _solid(p:Vector2,projectile:=false)->bool:
	if p.x<26 or p.x>1507 or p.y<9 or p.y>950:return true
	if absf(p.x-326)<16 and (not breached or absf(p.y-475)>102):return true
	if projectile:return cover_index(p)>=0
	for wall in walls:
		if wall.has_point(p):return true
	return false

func bank_guide()->PackedVector2Array:
	var pts:=PackedVector2Array([rin.p])
	var point:=rin.p
	var dir:=_aim()
	var banked:=false
	for i in int(rules.guide_range/5):
		var next:=point+dir*5
		if _solid(next,true):
			if banked:break
			pts.append(point)
			banked=true
			if cover_index(next)<0 and _solid(v(next.x,point.y),true):dir.x*=-1
			else:dir.y*=-1
			continue
		point=next
		for unit in foes+people:
			if unit.living() and not unit.caught and point.distance_to(unit.p)<30:
				pts.append(point)
				return pts
	pts.append(point)
	return pts

func _projectiles(d:float)->void:
	for i in range(shots.size()-1,-1,-1):
		var b:=shots[i]
		var count:=maxi(1,ceili(b.v.length()*d/6.0))
		for j in count:
			if b.dead:break
			var next:Vector2=b.p+b.v*d/count
			b.range-=b.p.distance_to(next)
			var hit_cover:=cover_index(next)
			if _solid(next,true):
				if hit_cover>=0:
					furniture[hit_cover].hp-=1
					if furniture[hit_cover].hp==0:
						walls[hit_cover]=Rect2(-1000,-1000,0,0)
						revision+=1
						nav.clear()
						sound("breach",-13)
						_spark(next,GOLD,16)
				if b.friendly and not b.bank and not b.get("gun",false):
					if prototype==2:
						var landing:Vector2=b.p-b.v.normalized()*32
						if _valid(landing):
							rin.p=landing
							rin.immunity=0.18
							_spark(rin.p,ICE,12)
					b.bank=true
					if hit_cover<0 and _solid(v(next.x,b.p.y),true):b.v.x*=-1
					else: b.v.y*=-1
					sound("bank",-8)
					_spark(b.p,ICE,9)
					continue
				_spark(b.p,GOLD,4)
				b.dead=true
				break
			b.p=next
			if b.friendly:
				if alert_pending and next.distance_to(RELAY)<49:
					alert_pending=false
					alarm_off=true
					b.dead=true
					notify_player("Call cut   /   Backup diverted")
					sound("rift")
					_spark(RELAY,GOLD,14)
					continue
				for unit in foes+people:
					if unit.living() and not unit.caught and unit.p.distance_to(next)<30 and (unit.immunity<=0 or b.get("gun",false)):
						if b.get("gun",false):unit.immunity=0
						_hit(unit,b.v.normalized(),int(b.get("damage",rules.return_power if b.returned else rules.bank_power if b.bank else int(tuning.star_damage))),false,b.bank or b.returned or b.has("thrown"))
						b.dead=true
						break
			else:
				var distance:=rin.p.distance_to(next)
				if rules.blue and not b.red and distance<tuning.parry and rin.slash>0.065 and rin.slash<0.223 and rin.aim.dot(-b.v.normalized())>0.08:
					b.friendly=true
					b.returned=true
					if rin.slash>.223-rules.perfect and perfect_count_time<=0:
						perfect_count+=1
						perfect_count_time=.25
						dash_cd*=1-rules.refund
						callout(rin,"PERFECT",ICE,.48)
					var chosen:=rin.aim
					var best:=0.55
					for foe in foes:
						if not foe.living() or blocked(next,foe.p):continue
						var dir:=next.direction_to(foe.p)
						var score_angle:=rin.aim.dot(dir)
						if score_angle>best:
							best=score_angle
							chosen=dir
					b.v=chosen*rules.reflect_speed
					b.range=1450
					focus=minf(1,focus+rules.focus_gain)
					sound("bank",-5,1.3)
					returns+=1
					freeze=0.048
					_spark(next,ICE,14)
				elif distance<28 and rin.immunity<=0:
					_damage("Marksman" if b.red else "Burst fire",b.v.normalized())
					b.dead=true
		if b.dead or b.range<=0:shots.remove_at(i)

func _piece(p:Vector2,velocity:Vector2,col:Color,size:float,duration:float,gravity:float,kind:String)->void:
	bits.append({"p":p,"camera":track,"vel":velocity,"col":col,"size":size,"time":duration,"max":duration,"gravity":gravity,"kind":kind,"spin":randf()*TAU})

func _spark(p:Vector2,col:Color,n:int)->void:
	for i in int(n*tuning.sparks):
		_piece(proj(p)-v(0,59),Vector2.from_angle(randf()*TAU)*randf_range(70,490),col,randf_range(1,3),randf_range(0.13,0.36),380,"spark")

func _spill(p:Vector2,dir:Vector2)->void:
	var color:=c("ec123d") if show_blood else c("84eee6")
	for i in int(26*tuning.gore):
		var spread:=dir.rotated(randf_range(-1.0,1.0))
		_piece(proj(p)-v(0,61),v(spread.x,0.6*spread.y)*randf_range(120,617)-v(0,randf_range(5,174)),color,randf_range(1,4),randf_range(0.24,0.54),640,"drop")
	if not show_blood:return
	var point:=p
	var on_wall:=p.y<169
	if on_wall: point=v(clampf(p.x+dir.x*86,352,1492),28)
	for i in int(24*tuning.gore):
		var at:=point+v(randfn(0,28),randfn(0,12))+v(dir.x*randf_range(0,70),0)
		if on_wall:at.y=28
		marks.append({"p":at,"h":randf_range(23,84) if on_wall else 0.0,"size":randf_range(1.0,6.6),"wall":on_wall,"dark":randf_range(0.07,0.47)})

const BACKUP:=[Vector2(401,475),Vector2(1432,126),Vector2(1430,843),Vector2(424,135),Vector2(416,839),Vector2(1410,449)]
const RELAY:=Vector2(706,48)

func _alarm(d:float)->void:
	for item in phantom.duplicate():
		item.time-=d
		if item.time>0:continue
		_spark(item.p,ICE,13)
		for f in foes:
			if f.living() and f.p.distance_to(item.p)<135 and not blocked(f.p,item.p):_hit(f,item.p.direction_to(f.p),1,true)
		phantom.erase(item)
	if not alert_pending:return
	alert_clock-=d
	if alert_clock>0:return
	alert_pending=false
	waves+=1
	for i in int(tuning.guards):
		var role:int=[[1,2,6,1],[2,1,6,2],[5,6,2,1]][chapter][i%4]
		var enemy:=spawn_enemy(role,BACKUP[i])
		enemy.wait=rules.reinforce+0.12*i
	sound("rift",-10)
	notify_player("Backup   /   Watch both doors")

func spawn_enemy(id:int,p:Vector2)->Person:
	var unit:=_actor(id,p)
	unit.alert=true
	unit.last_known=rin.p
	unit.memory=rules.memory
	unit.wait=0.63
	unit.step_no=foes.size()
	foes.append(unit)
	combat_over=false
	unit.turn(p.direction_to(rin.p))
	_spark(p,RED,12)
	return unit
