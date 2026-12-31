extends "res://rebirth/ink.gd"
## The showroom runs a separate copy of the gameplay rig. The match stays paused.
const Person:=preload("res://rebirth/person.gd")
const NAMES:=["Rin","Blade","Gunner","Chef","Witness","Warden","Marksman","Guest"]
const TABS:=["Motion","Rin","Combat","Enemies","Light","Trials","Field"]
const MOVES:=["Idle","Run","Attack","Dash","Impact"]
const TRIALS:=["Off","Afterimage","Bank shift","Emergency steel"]
const NOTES:=["Standard rules","A dash leaves a delayed cutting echo.","Blink to your first shuriken ricochet.","Dash with no stars to trade 30% focus for two."]
const SETTINGS:=[
[["Pace","rate",.05,2,.05],["Orbit","turn",-3.14,3.14,.01],["Elevation","tilt",-.65,1.52,.01],["Magnification","zoom",.55,2.4,.01],["Height","zoom_offset",-420,420,1]],
[["Run speed","run_speed",120,690,5],["Blade reach","blade_reach",75,260,1],["Dash speed","dash_speed",400,1900,10],["Dash time","dash_length",.06,.29,.001],["Recovery","dash_recovery",.15,1.4,.01],["Swing interval","strike",.18,.7,.005],["Parry reach","parry",30,180,1],["Slash power","damage",1,7,1],["Lives on retry","lives",1,6,1],["Hit grace","grace",.1,2,.01]],
[["World speed","time",.2,1.6,.01],["Focus speed","focus",.08,.8,.01],["Focus seconds","focus_pool",.4,6,.1],["Star velocity","speed",420,1750,10],["Star damage","star_damage",1,6,1],["Star refill","refill",.3,5,.05],["Alarm time","alarm",1,7,.1],["Reinforcements","guards",0,6,1],["Game zoom","cam_zoom",.8,1.6,.01]],
[["Spawn health","health",1,12,1],["Move factor","speed",.4,2.2,.05],["Aim tracking","turn",0,3,.05],["Windup time","tell",.4,2,.05],["Shot speed","velocity",.5,2,.05],["Recovery","recovery",.3,2,.05],["Burst count","burst",1,8,1],["Hit power","damage",1,5,1],["Range factor","range",.5,1.8,.05]],
[["Exposure","exposure",.35,2.2,.05],["Rim light","rim",0,1.4,.01],["Fabric grain","texture_weight",0,2,.05],["Cloth motion","looseness",0,1.8,.05],["Slash width","path_width",.2,2,.05],["Cast size","size_multiplier",.75,1.4,.01],["Blood spray","gore",0,2,.05],["Hit sparks","sparks",0,2,.05],["Camera kick","force",0,1.5,.05]]]
@onready var preview=$Turntable
var game
var subject:Person
var role:=0
var enemy:=1
const Rules:=preload("res://rebirth/rules.gd")
var tab:=0
var rule_page:=0
var preset_status:=""
var stored:Dictionary={}

var motion:=0
var time:=0.0
var rate:=1.0
var paused:=false
var spin:=false
var hitboxes:Array=[]
var drag:Variant=null
var defaults:Dictionary={}
var opinions:Dictionary={}
var gear:=-1
var preview_room:=0
var roster:Array[Person]=[]

func bind(host)->void:
	game=host
	preview.studio=true
	preview.game=host
	preview.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	for i in SETTINGS.size():
		for row in SETTINGS[i]:defaults[row[1]]=read_value(row[1],i)
	defaults["enemies"]=game.modifiers.duplicate(true)
	var cfg:=ConfigFile.new()
	if game.can_save and cfg.load("user://trials.cfg")==OK:opinions=cfg.get_value("votes","items",{})
func remember()->void:
	stored={"settings":{},"rules":game.rules.duplicate(),"guards":game.modifiers.duplicate(true),"prototype":game.prototype,"economical":game.economical}
	for i in [1,2,4]:
		for row in SETTINGS[i]:stored.settings[row[1]]=read_value(row[1],i)
	preset_status="Snapshot saved for this session"

func restore()->void:
	if stored.is_empty():
		preset_status="Save a snapshot first"
		return
	game.rules=stored.rules.duplicate()
	game.modifiers=stored.guards.duplicate(true)
	game.prototype=stored.prototype
	game.economical=stored.economical
	for i in [1,2,4]:
		for row in SETTINGS[i]:apply(row[1],stored.settings[row[1]],i)
	preset_status="Loaded. Restart to apply spawn stats."

func toggle()->void:
	visible=not visible
	game.mouse_held=false
	game.interact=false
	game.pending_cut=0
	game.pending_dash=0
	game.pending_star=0
	drag=null
	Input.mouse_mode=Input.MOUSE_MODE_HIDDEN if not visible and game.mode==game.PLAY else Input.MOUSE_MODE_VISIBLE
	preview.viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED
	if visible:
		preview_room=game.chapter
		if not subject:select(0)
		show_pose(0)
		queue_redraw()

func select(id:int)->void:
	preview.clear()
	for item in roster:item.free()
	roster.clear()
	preview.lineup=false
	role=id
	if id in [1,2,5,6]:enemy=id
	subject=Person.new()
	subject.role=id
	subject.setup()
	roster.append(subject)
	preview.add_unit(subject)
	change_move(motion)

func lineup()->void:
	if preview.lineup:
		select(role)
		return
	preview.lineup=true
	preview.turn=-.44
	preview.tilt=.29
	preview.zoom=1
	for id in 8:
		if id==role:continue
		var item:=Person.new()
		item.role=id
		item.setup()
		roster.append(item)
		preview.add_unit(item)
	change_move(2)

func _exit_tree()->void:
	for item in roster:item.free()

func change_move(id:int)->void:
	motion=id
	time=0
	paused=false
	for item in roster:preview.models[item].arcs.clear()
	show_pose(0)

func show_pose(dt:float)->void:
	for item in roster:animate(item,dt)

func animate(u:Person,dt:float)->void:
	var id:=u.role
	u.life=time
	u.alert=motion!=0
	u.keeper=id==1
	u.guarding=id==1 and motion==6
	u.carrying=id==3 and motion==0
	if u.carrying:u.alert=false
	u.sneak=1.0 if motion==5 and id==0 else 0.0
	u.duck=.25 if motion==5 and u.civilian() else 0.0
	u.startle=maxf(0,.45-time) if motion==5 else 0.0
	u.caught=id==4 and motion==0
	u.held=gear if id==0 else -1
	u.aim=Vector2.DOWN
	var active:=motion==2
	u.vel=Vector2.DOWN*300 if motion==1 or (active and u.civilian()) else Vector2.ZERO
	u.phase=time*13.2
	u.tele=.55
	u.wind=maxf(0,.55-time) if active and u.hostile() else 0
	var gun:=id in [2,6] or (id==0 and gear>=0)
	var beat:=fmod(time-.55,.145) if id==2 and time<.98 else time-.55
	u.fire=maxf(0,.14-beat) if active and gun and beat>=0 else 0
	u.spin_cut=maxf(0,.79-time) if active and id==5 and time>=.55 else 0
	u.slash=maxf(0,.79-time) if active and not gun and not u.civilian() and time>=.55 else 0
	u.dash=.15 if motion==3 and time>.28 and time<.58 else 0
	u.stagger=.2 if motion==4 and time>.26 and time<.61 else 0
	u.hurt=.1 if motion==4 and time>.26 and time<.32 else 0
	preview.pose(u,dt)
func _process(d:float)->void:
	if not visible:return
	preview.lighting(game.rules)
	if not paused:time=fposmod(time+d*rate,1.44)
	if spin:preview.turn=wrapf(preview.turn+d*.72,-PI,PI)
	show_pose(d*rate if not paused else 0)
	queue_redraw()

func read_value(key:String,page:int)->float:
	if page==7:return game.rules[key]
	if key=="rate":return rate
	if page==0:return preview.get(key)
	if page==3:return game.modifiers[enemy][key]
	if game.tuning.has(key):return game.tuning[key]
	if page==4:return game.get_node("World/Models").get(key)
	return game.get(key)

func apply(key:String,value:float,page:int)->void:
	if page==7:
		game.rules[key]=value
		if key not in ["render_size","shadows","key_energy","fill","backlight","profile","sky_energy","softness","ao","relief","transmit","bloom","tone","saturation","lens","wave","sunlace","foam","mirror","flies","water","reeds","prints","dry","haze","breeze","bounce_light","alley"]:game.sandbox=true
		return
	if page in [1,2,3]:
		game.sandbox=true
	if key=="rate":rate=value
	elif page==0:preview.set(key,value)
	elif page==3:game.modifiers[enemy][key]=value
	elif game.tuning.has(key):game.tuning[key]=value
	elif page==4:
		preview.set(key,value)
		game.get_node("World/Models").set(key,value)
	else:game.set(key,value)

func reset()->void:
	preset_status=""
	for i in SETTINGS.size():
		for row in SETTINGS[i]:apply(row[1],defaults[row[1]],i)
	game.rules=Rules.standard()
	game.set_performance(game.economical)
	game.modifiers=defaults.enemies.duplicate(true)
	game.invincible=false
	game.frozen=false
	game.prototype=0
	game.sandbox=false
	game.chapter=mini(game.chapter,game.unlocked)
	if game.mode!=game.TITLE:game.start()
	else:game.rebuild()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func scrub(at:Vector2)->void:
	if drag is Array:
		var ratio:=clampf((at.x-1128)/295.0,0,1)
		apply(drag[1],clampf(snappedf(lerpf(drag[2],drag[3],ratio),drag[4]),drag[2],drag[3]),tab)
	elif drag=="time":
		paused=true
		time=clampf((at.x-68)/787,0,1)*1.44
		for item in roster:preview.models[item].arcs.clear()
func _input(e:InputEvent)->void:
	if not visible:return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:toggle()
		elif e.keycode==KEY_SPACE:paused=not paused
		else:return
		get_viewport().set_input_as_handled()
	if e is InputEventMouseMotion:
		if drag=="orbit":
			preview.turn=wrapf(preview.turn+e.relative.x*.012,-PI,PI)
			preview.tilt=clampf(preview.tilt+e.relative.y*.008,-.65,1.52)
		elif drag!=null:scrub(make_input_local(e).position)
	if not e is InputEventMouseButton:return
	if not e.pressed:
		drag=null
		return
	if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		preview.zoom=clampf(preview.zoom+(.1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -.1),.55,2.4)
		return
	var pt:Vector2=make_input_local(e).position
	for pair in hitboxes:
		if pair[0].has_point(pt):
			get_viewport().set_input_as_handled()
			if pair[1] is Callable:pair[1].call()
			else:
				drag=pair[1]
				scrub(pt)
			return
	if pt.x<910:drag="orbit"
func button(x:float,y:float,w:float,text:String,fn:Callable,active:=false,h:=44.0)->void:
	var area:=Rect2(x,y,w,h)
	hitboxes.append([area,fn])
	var hot:=area.has_point(get_local_mouse_position())
	draw_rect(area,ICE if active else GOLD if hot else c("24223c"))
	words(x+w*.5,y+h*.5+7,text,19,NIGHT if hot or active else WHITE,face,1)
func slider(i:int,row:Array)->void:
	var y:=196.0+i*51
	var value:=read_value(row[1],tab)
	var px:=1128+295*inverse_lerp(row[2],row[3],value)
	words(947,y+6,row[0],19,WHITE)
	l(1128,y,1423,y,c("342d4b"),5)
	l(1128,y,px,y,ICE,4)
	dot(px,y,7,GOLD)
	var label:=str(snappedf(value,.001))
	if row[1]=="render_size":label=["720p","864p","1080p","1440p"][int(value)]
	elif row[2]==0 and row[3]==1 and row[4]==1:label="On" if value>0 else "Off"
	words(1505,y+6,label,17,GOLD,mono,2)
	hitboxes.append([Rect2(1115,y-21,320,42),row])
func vote(value:String)->void:
	opinions[game.prototype]=value
	if game.can_save:
		var cfg:=ConfigFile.new()
		cfg.set_value("votes","items",opinions)
		cfg.save("user://trials.cfg")
func practice()->void:
	game.sandbox=true
	game.chapter=preview_room
	toggle()
	game.start()
func spawn()->void:
	game.sandbox=true
	for i in 16:
		var pos:Vector2=game.rin.p+Vector2.from_angle(i*TAU/16)*352
		if pos.x>400 and game._valid(pos):
			game.spawn_enemy(enemy,pos)
			game.combat_over=false
			toggle()
			return
func _draw()->void:
	if not visible or not subject:return
	hitboxes.clear()
	r(0,0,1536,92,NIGHT)
	button(29,24,239,"Director   /   Rules",func():tab=7,tab==7)
	for i in TABS.size():
		button(290+i*147,24,140,TABS[i],func():tab=i,tab==i)
	button(1352,24,150,"F1   Close",toggle)
	r(914,92,622,772,c("141327"))
	r(0,729,914,135,NIGHT)
	if preview.lineup:
		for i in 8:
			words(281+i%4*188,385+floori(i/4.0)*256,NAMES[i],18,ICE,mono,1)
	words(44,144,"CAST    /    %02d   +   08"%(role+1),17,ICE,mono)
	words(42,204,"CAST" if preview.lineup else NAMES[role].to_upper(),47,WHITE,title)
	words(42,242,"Drag to orbit",18,MUTE,mono)
	words(42,266,"Wheel to zoom",18,MUTE,mono)
	button(42,319,139,"Auto orbit",func():spin=not spin,spin)
	button(42,371,139,"Front",func():preview.turn=0;preview.tilt=.08;preview.zoom=1;preview.zoom_offset=0;spin=false)
	button(42,423,139,"Game angle",func():preview.turn=-.524;preview.tilt=.734;preview.zoom=1;preview.zoom_offset=0;spin=false)
	button(42,583,139,"React" if role else "Sneak",func():change_move(5),motion==5)
	button(42,475,139,"Solo" if preview.lineup else "All models",lineup,preview.lineup)
	if role==1:button(42,528,139,"Guard",func():change_move(6),motion==6)
	if role==0:button(42,528,139,{-1:"Sword",2:"SMG",6:"Rifle"}[gear],func():gear={-1:2,2:6,6:-1}[gear])
	r(0,661,914,69,c("0f0d20",.94))
	words(65,687,"FRAME   %02d"%roundi(time*60),16,MUTE,mono)
	words(858,687,"SPACE   /   "+("PLAY" if paused else "PAUSE"),16,ICE,mono,2)
	l(68,707,855,707,c("403c5a"),4)
	l(68,707,68+787*time/1.44,707,GOLD,4)
	dot(68+787*time/1.44,707,7,GOLD)
	hitboxes.append([Rect2(47,691,830,36),"time"])
	for i in MOVES.size():
		var label:String="Flee" if i==2 and subject.civilian() and not preview.lineup else MOVES[i]
		button(33+i*122,738,116,label,func():change_move(i),i==motion)
	button(644,738,100,"Play" if paused else "Pause",func():paused=not paused)
	for i in [-1,1]:
		button(786+i*34,738,61,"-1" if i<0 else "+1",func():time=wrapf(time+i/60.0,0,1.44);paused=true)
	for i in NAMES.size():button(32+107*i,796,102,NAMES[i],func():select(i),role==i)
	if tab==7:
		var pages:=Rules.PAGES.keys()
		button(947,108,68,"<",func():rule_page=posmod(rule_page-1,pages.size()))
		button(1430,108,68,">",func():rule_page=(rule_page+1)%pages.size())
		words(1220,140,"%02d / %02d    %s"%[rule_page+1,pages.size(),pages[rule_page]],22,GOLD,face,1)
		var rows:Array=Rules.PAGES[pages[rule_page]]
		for i in rows.size():slider(i,rows[i])
		button(947,652,126,"Reset page",func():
			for row in rows:apply(row[1],row[5],7))
		button(1080,652,131,"Save setup",remember)
		button(1219,652,134,"Load setup",restore)
		button(1360,652,139,"AI intent",func():apply("intent",1-game.rules.intent,7),game.rules.intent>0)
		words(947,728,preset_status if preset_status!="" else "Gameplay edits disable records until reset.",17,MUTE,mono)
	elif tab<5:
		if tab==3:
			for i in 4:
				var id:int=[1,2,5,6][i]
				button(945+i*141,108,134,NAMES[id],func():select(id);change_move(2),id==enemy)
		else:words(947,142,["INSPECT THE RIG","PLAYER MOVEMENT","ENCOUNTER RULES","","SURFACE & MOTION"][tab],22,GOLD,mono)
		for i in SETTINGS[tab].size():
			var row:Array=SETTINGS[tab][i]
			if tab==3 and ((row[1]=="burst" and enemy!=2) or (row[1]=="velocity" and enemy in [1,5])):continue
			slider(i,row)
		if tab==0:
			words(947,493,"Guard previews the relay keeper’s stance." if role==1 else "Attack uses the combat rig and blade trail.",21,WHITE)
			words(947,527,"Drag the gold line to inspect a pose.",21,WHITE)
			words(947,561,"Civilians demonstrate their escape instead.",21,MUTE)
			for i in 3:
				var page:String=["Midnight Koi","Footwork","Scouting"][i]
				button(947+187*i,597,180,page,func():tab=7;rule_page=Rules.PAGES.keys().find(page))
		if tab==4:
			for i in 3:
				var page:String=["Night lighting","Garden","Response"][i]
				button(947+149*i,632,144,page,func():tab=7;rule_page=Rules.PAGES.keys().find(page))
			button(1394,632,109,"Light" if game.economical else "Full",func():game.set_performance(not game.economical))
		words(947,719,"Gameplay edits turn off records until reset.",19,MUTE)
	elif tab==5:
		words(947,157,"WHICH EXPERIMENT SHOULD STAY?",23,GOLD,mono)
		for i in TRIALS.size():
			button(947,192+i*90,205,TRIALS[i],func():game.prototype=i;game.sandbox=true,i==game.prototype)
			words(947,263+i*90,NOTES[i],20,WHITE)
			if opinions.has(i):words(1191,221+i*90,opinions[i],19,ICE,mono)
		if game.prototype>0:
			button(947,575,183,"Keep",func():vote("Keep"))
			button(1141,575,183,"Skip",func():vote("Skip"))
		words(947,688,"Votes stay on this computer. Test in Field.",20,MUTE)
	else:
		words(947,153,"LIVE PRACTICE",24,GOLD,mono)
		for i in game.rooms.size():button(947+i*187,184,179,"Room 0"+str(i+1),func():preview_room=i,preview_room==i)
		button(947,247,551,"Start sandbox",practice)
		button(947,321,265,"Invincible",func():game.invincible=not game.invincible;game.sandbox=true,game.invincible)
		button(1233,321,265,"Freeze guards",func():game.frozen=not game.frozen;game.sandbox=true,game.frozen)
		if game.mode==game.PLAY:
			button(947,389,551,"Restore health, stars and focus",func():game.sandbox=true;game.rin.hp=int(game.tuning.lives);game.stars=2;game.focus=1)
			if game.breached:button(947,456,551,"Spawn "+NAMES[enemy],spawn)
			for i in 3:
				var id:int=[-1,2,6][i]
				button(947+i*187,525,179,["Sword","SMG","Rifle"][i],func():game.sandbox=true;game.held=id;game.ammo=int(game.rules.rifle_ammo if id==6 else game.rules.smg_ammo),game.held==id)
		words(947,621,"Pick a guard on the Enemies tab.",19,MUTE)
		words(947,656,"Breach the entrance to enable spawning.",19,MUTE)
	l(947,751,1500,751,c("413c52"),1)
	button(947,782,273,"Reset & restart",reset)
	button(1232,782,268,"Return",toggle)
