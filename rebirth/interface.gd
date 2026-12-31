extends "res://rebirth/ink.gd"
const MARK:=preload("res://icon.svg")
var game
var hot:Dictionary={}
var cursor:=Vector2.ZERO
var last_hover:=""
var over:=""
func pick(point:Vector2)->String:
	for id in hot:
		if hot[id].has_point(point):return id
	return ""
func _process(_dt:float)->void:
	if not game or game.lab.visible:return
	cursor=game.cursor if game.mode==game.PLAY else get_local_mouse_position()
	over=pick(cursor)
	if over!=last_hover and over!="":game.sound("click",-23,1.3)
	last_hover=over
	queue_redraw()

func button(id:String,x:float,y:float,w:float,text:String,strong:=false,key:="")->void:
	hot[id]=Rect2(x,y,w,47)
	var sel:=id==over
	var color:=ICE if sel else GOLD
	if strong or sel:
		poly([x,y,x+w,y,x+w,y+35,x+w-12,y+47,x,y+47],color)
	else:
		r(x,y,w,47,c("201e35",0.93))
		r(x,y+46,w,1,c("584962"))
	words(x+17,y+31,text,22,NIGHT if strong or sel else WHITE)
	if key!="":words(x+w-16,y+29,key,17,c("4b293f") if strong or sel else MUTE,mono,2)

func tm(t:float)->String:
	return "%02d:%05.2f"%[int(t/60),fmod(t,60.0)]

func _draw()->void:
	if not game or not game.layout:return
	hot.clear()
	match game.mode:
		game.TITLE:_title()
		game.PLAY:_live()
		game.DEAD,game.CLEAR,game.FINALE:_result()
		game.PAUSE:_pause()

func _title()->void:
	for x in range(0,926,4):
		r(x,0,4,864,c("070817",0.974*(1-smoothstep(358,914,x))))
	r(0,0,1536,18,NIGHT)
	r(0,815,1536,49,NIGHT)
	draw_texture_rect(MARK,Rect2(64,58,66,66),false)
	words(149,86,"O M E G A R I N",25,WHITE)
	words(149,112,"NIGHT DIVISION    /    00:17",16,ICE,mono)
	words(63,254,"REBIRTH",145,WHITE,title)
	r(75,278,85,5,RED)
	words(75,331,"0%d    /    "%(game.chapter+1)+game.layout.get_meta("name"),30,GOLD)
	var lines:String=game.layout.get_meta("brief")
	var y:=375
	for row in lines.split("|"):
		words(75,y,row,22,c("ded8e1"))
		y+=31
	if game.unlocked>0:
		button("left",75,461,184,"Previous",false,"<")
		button("right",269,461,190,"Next",false,">")
	else:words(75,490,"FIRST CONTRACT    /    01",16,MUTE,mono)
	button("play",75,528,384,"Enter the alley",true,"ENTER")
	button("hard",75,588,384,"One hit" if game.hardcore else "Three lives",false,"H   /   MODE")
	button("lab",75,648,247,"Workshop",false,"F1")
	button("exit",333,648,126,"Quit")
	if game.room_best>0:words(75,750,"BEST     "+tm(game.room_best),19,ICE,mono)
	words(75,845,"PARSA   /   MOHAMMAD SHAYAN   /   ARIANA",16,MUTE,mono)
	words(1462,845,"LAST CALL     +     GODOT 4.8",16,MUTE,mono,2)

func _live()->void:
	if game.flash>0:r(0,0,1536,864,Color(RED if game.rin.hurt>0 else WHITE,game.flash*0.23))
	if game.slowed:
		r(0,0,1536,864,c("384bd7",0.13))
		for y in [0,860]:r(0,y,1536,4,ICE)
	r(0,0,1536,81,c("070816",0.87))
	words(32,34,"RIN",23,WHITE)
	for i in (1 if game.hardcore else int(game.tuning.lives)):
		var x:=83+i*32
		poly([x,35,x+8,15,x+34,15,x+26,35],RED if i<game.rin.hp else c("59263f"))
	words(32,62,"FOCUS",16,ICE,mono)
	r(94,52,153,6,c("352e46"))
	r(94,52,153*game.focus,6,ICE)
	for i in 2:
		draw_set_transform(v(289+35*i,29),0.14)
		poly([0,-14,4,-3,14,0,3,4,0,14,-4,3,-14,0,-3,-4],WHITE if i<game.stars else c("4c4162"))
	draw_set_transform(Vector2.ZERO)
	words(281,62,"DASH",16,GOLD,mono)
	r(333,52,65,6,c("352e46"))
	r(333,52,65*(1-clampf(game.dash_cd/game.tuning.dash_recovery,0,1)),6,GOLD)
	words(768,34,game.layout.get_meta("name"),25,WHITE,face,1)
	var status:="SCOUTING" if game.scouting else "CHOOSE ENTRY" if not game.breached else "LIFT ONLINE" if game.combat_over else ("SUSPICIOUS" if game.suspicion>0 else "UNSEEN") if game.sneaking else "%d HOSTILE%s"%[game.remaining(),"" if game.remaining()==1 else "S"]
	words(768,60,status,17,ICE if game.combat_over else GOLD,mono,1)
	var sub:="WITNESS   /   SAFE" if game.saved else "WITNESS   /   LOST" if game.witness.hp<=0 else "WITNESS   /   FLEEING" if game.rescued else "WITNESS   /   BOUND"
	words(1288,48,sub,17,ICE if game.saved else GOLD,mono,2)
	words(1506,50,tm(game.breaches),32,WHITE,mono,2)
	r(0,788,1536,76,NIGHT)
	if game.sneaking:
		words(418,30,"Q   LURE" if game.lure_cd<=0 else "Q   %.1fs"%game.lure_cd,18,ICE if game.lure_cd<=0 else MUTE,mono)
	if game.held>=0:words(416,59,("RIFLE" if game.held==6 else "SMG")+"   %02d   X drop"%game.ammo,18,GOLD,mono)
	if game.sandbox:words(46,189,"SANDBOX",19,GOLD,mono)
	if game.rules.profile:
		r(36,207,324,74,c("080819",.89))
		words(50,236,"%d FPS   /   %dp   /   %d foes"%[Engine.get_frames_per_second(),game.get_node("World/Models").viewport.size.y,game.remaining()],17,ICE,mono)
		words(50,263,"%d calls    %dk primitives"%[Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)/1000],17,WHITE,mono)
	words(37,830,"WASD  Move     LMB  %s     RMB  Throw     SPACE  Dash     SHIFT  %s     E  Interact"%["Shoot" if game.held>=0 else "Cut / return","Scout" if not game.breached and game.rules.scout else "Focus"],19,c("e1d8dd"),mono)
	words(1497,830,"F1  Lab   R  Retry   ESC  Pause",18,MUTE,mono,2)
	if game.note_left>0:
		r(487,706,562,40,c("09081b",0.92))
		words(768,734,game.note,21,WHITE,face,1)
	elif not game.breached:
		r(414,697,708,48,c("080819",.87))
		var advice:="Cut blue attacks back. Dodge red. Protect the civilians."
		if game.rules.scout:advice="Hold SHIFT to scout   /   E break in   /   C slip inside"
		if game.scouting:advice="Amber shows sight. Cut the call, then free the witness."
		words(768,729,advice,22,WHITE,face,1)
	elif game.chapter==0 and game.breaches<4 and not game.sneaking and game.rules.crest and game.foes.any(func(u):return u.guarding and u.living()):
		r(500,706,536,40,c("09081b",.92))
		words(768,734,"Gold guard   /   Flank or bank a blade",21,GOLD,face,1)
	elif game.combo>1 and game.game_time-game.last_kill<1.85:
		words(43,142,"%d×"%game.combo,54,GOLD,title)
		words(115,137,"CHAIN",16,WHITE,mono)
	if game.state_age<.32 and game.attempts==1 and game.chapter>0:
		var shutter:=432*(1-smoothstep(0,.32,game.state_age))
		r(0,0,1536,shutter,NIGHT)
		r(0,864-shutter,1536,shutter,NIGHT)
	if game.scouting:return
	var p:=cursor
	ring(p.x,p.y,11,NIGHT,4)
	ring(p.x,p.y,10,ICE if game.cut_cd<=0 else GOLD,2)
	dot(p.x,p.y,2,WHITE)
	if game.cut_cd>0:draw_arc(p,16,-PI/2,-PI/2+TAU*(1-game.cut_cd/game.tuning.strike),24,GOLD,2,true)

func _pause()->void:
	r(0,0,1536,864,c("080817",0.79))
	r(469,67,598,730,c("110f22"))
	r(469,67,598,3,RED)
	words(525,155,"PAUSED",67,WHITE,title)
	button("resume",525,194,486,"Resume",true,"ESC")
	button("retry",525,253,486,"Restart room",false,"R")
	button("menu",525,312,486,"Main menu",false,"M")
	words(525,406,"SETTINGS",18,GOLD,mono)
	button("music",525,428,486,"Music",false,"%d%%"%roundi(game.music*100))
	button("sound",525,487,486,"Sound effects",false,"%d%%"%roundi(game.effects*100))
	button("blood",525,546,486,"Blood",false,"ON" if game.show_blood else "OFF")
	button("shake",525,605,486,"Camera shake",false,"ON" if game.shake_enabled else "OFF")
	button("performance",525,664,486,"Rendering",false,"LIGHT" if game.economical else "FULL")
	button("exit",525,730,486,"Quit to desktop")

func _result()->void:
	var dead:bool=game.mode==game.DEAD
	var col:=RED if dead else ICE
	r(0,0,1536,864,c("070819",0.78))
	r(286,170,964,533,c("121124",0.96))
	r(286,170,964,4,col)
	words(348,228,game.layout.get_meta("name")+"     /     TAKE %02d"%game.attempts,20,col,mono)
	words(345,332,"LINE CUT" if dead else "DAWN" if game.mode==game.FINALE else "ROOM CLEAR",96,WHITE,title)
	var line:String=game.death_cause+"   /   "+("Dash across the red sightline." if game.death_cause in ["Marksman","Warden"] else "Face the blue attack and cut just before impact.") if dead else game.result
	words(349,380,line,24,GOLD)
	for i in 4:
		var x:=349+i*221
		words(x,461,["TIME","BEST CHAIN","RETURNS","CIVILIANS LOST"][i],17,MUTE,mono)
		words(x,507,[tm(game.breaches),str(game.peak),str(game.returns),str(game.lost)][i],31,WHITE,mono)
	if not dead:
		var approach:="UNSEEN" if game.sneaking else "CALL CUT" if game.alarm_off else "BREACH"
		var disarms:="1 DISARM" if game.silent_count==1 else "%d DISARMS"%game.silent_count
		var returns:="1 PERFECT RETURN" if game.perfect_count==1 else "%d PERFECT RETURNS"%game.perfect_count
		words(350,550,"%s     /     %s     /     %s"%[approach,disarms,returns],18,ICE,mono)
	if game.mode==game.CLEAR:
		button("next",349,580,314,"Next room",true,"ENTER")
		button("retry",677,580,238,"Retry",false,"R")
		button("menu",927,580,243,"Menu",false,"M")
	else:
		button("retry",349,580,399,"Retry room",true,"R")
		button("menu",766,580,405,"Main menu",false,"M")
