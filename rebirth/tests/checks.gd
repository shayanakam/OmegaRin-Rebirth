extends "res://rebirth/tests/duel.gd"
var errors:=0
func verify(ok:bool,label:String):
	if ok:print("PASS ",label)
	else:
		push_error(label)
		errors+=1

func walk(to:Vector2):
	for i in 225:
		if game.rin.p.distance_to(to)<5:break
		game.frame(1.0/60,game.rin.p.direction_to(to),false)

func go():
	change_scene_to_file("res://rebirth/night.tscn")
	await scene_changed
	game=current_scene
	game.live_input=false
	game.quiet=true
	game.start()
	await photo("alley")
	var stage=game.get_node("World/Models")
	for point in [game.HOME,game.RELAY,Vector2(940,810),game.LIFT]:
		var aim=game.proj(point,62)
		verify(game.ground(aim,62).distance_to(point)<.002,"inverse aim")
		if gpu:verify(stage.cam.unproject_position(Vector3(point.x,62,point.y)).distance_to(aim)<1,"camera alignment")
	game.slip_requested=true
	game.frame(.016,Vector2.ZERO,false)
	await photo("quiet")
	walk(Vector2(394,111))
	walk(Vector2(699,111))
	game.interact=true
	game.frame(.016,Vector2.ZERO,false)
	verify(game.sneaking and game.alarm_off,"quiet approach")
	game.pending_star=.1
	game.cursor=game.proj(game.foes[0].p,62)
	game.frame(.016,Vector2.ZERO,true)
	verify(not game.sneaking and not game.alert_pending and game.slowed,"alarm cut and focus")
	game.start()
	game.interact=true
	game.frame(.017,Vector2.ZERO,false)
	game.frozen=true
	for i in 22:game.frame(.017,Vector2.ZERO,false)
	walk(Vector2(721,378))
	game.interact=true
	game.frame(.016,Vector2.ZERO,false)
	verify(game.furniture[0].flip==1,"flip through interaction")
	for i in 13:game.frame(.016,Vector2.ZERO,false)
	await photo("flipped")
	game.shots.clear()
	for i in 5:
		game._launch(Vector2(714,156),Vector2.DOWN,840,false,false)
		game._projectiles(.104)
		verify(game.shots.is_empty() and game.furniture[0].hp==4-i,"table absorbs shot "+str(i+1))
	verify(game._valid(Vector2(713,224)),"broken cover releases collision")
	game._launch(Vector2(1320,880),Vector2.DOWN,910,true,false)
	game._projectiles(.108)
	verify(game.shots.size()==1 and game.shots[0].bank and game.shots[0].v.y<0,"wall bank")
	game._projectiles(1.2)
	verify(game.shots.is_empty(),"no second bounce")
	var gunner=game.foes[1]
	game._hit(gunner,Vector2.LEFT,7,false)
	walk(gunner.p)
	verify(game.held<0 and game.nearby_weapon()>=0,"pickup stays manual")
	game.interact=true
	game.frame(.016,Vector2.ZERO,false)
	verify(game.held==2 and game.ammo==12,"manual gun")
	await photo("armed")
	for i in 110:
		if game.held<0:break
		game.pending_cut=.1
		game.frame(.017,Vector2.ZERO,false)
	verify(game.held<0 and game.ammo==0,"gun exhausted")
	verify(game.shots.any(func(b):return b.has("thrown")),"last shot throws gun")
	game.start()
	game.tuning.guards=0
	game._breach()
	game.frozen=true
	for i in 25:game.frame(.016,Vector2.ZERO,false)
	var target=game.foes[1]
	var mirrored=Vector2(target.p.x,18-target.p.y)
	game._launch(game.rin.p,game.rin.p.direction_to(mirrored),1000,true,false)
	for i in 80:game.frame(.016,Vector2.ZERO,false)
	verify(target.hp<=0,"banked shot kills a gunner")
	game.tuning.guards=2
	var lab=game.lab
	lab.toggle()
	lab.apply("guards",6,2)
	game.start()
	game._breach()
	game._alarm(9)
	verify(game.remaining()==10,"maximum reinforcements")
	lab.select(5)
	lab.apply("health",9,3)
	verify(game.modifiers[5].health==9 and game.sandbox,"tuning isolated from profile")
	lab.reset()
	verify(game.modifiers[5].health==7 and not game.sandbox,"reset clears tuning")
	lab.toggle()
	game.frozen=false
	game.start()
	game.slip_requested=true
	game.frame(.017,Vector2.ZERO,false)
	var guard=game.foes[0]
	guard.turn(guard.p.direction_to(game.rin.p))
	game.frame(.05,Vector2.ZERO,false)
	verify(guard.awareness>0 and game.foes[1].awareness==0,"separate suspicion")
	for i in 41:game.frame(.016,Vector2.ZERO,false)
	verify(not game.sneaking and game.alert_reason=="Spotted","sustained sight alerts room")
	game.start()
	game.interact=true
	game.frame(.016,Vector2.ZERO,false)
	verify(game.foes[0].react<game.foes[3].react and game.people[0].duck>0,"breach reaches nearer guards first")
	game.rules.intent=1
	game.rules.paths=1
	game.rules.memory_ui=1
	game.rules.profile=1
	for i in 52:game.frame(1./60,Vector2.RIGHT,false)
	await photo("intent")
	game.rules=game.Rules.standard()
	game.frozen=true
	game.alert_pending=false
	for u in game.foes:u.hp=0
	game._launch(Vector2(815,564),Vector2.RIGHT,200,true,false)
	game.freeze=0
	game.frame(.017,Vector2.ZERO,false)
	verify(game.combat_over and game.shots.is_empty(),"disarm lingering shots on clear")
	game.witness.caught=false
	game.rescued=true
	game._hit(game.witness,Vector2.RIGHT,5,false)
	verify(game.witness.hp==1,"rescue safety")
	game.rules.safety=0
	game._hit(game.witness,Vector2.RIGHT,5,false)
	verify(game.witness.hp<1,"friendly fire override")
	game.rules=game.Rules.standard()
	game.start()
	game._breach()
	game.freeze=0
	game.rin.slash=.195
	game.rin.turn(Vector2.RIGHT)
	game.dash_cd=.41
	game._launch(game.rin.p+Vector2(70,0),Vector2.LEFT,400,false,false)
	game._projectiles(.01)
	verify(game.perfect_count==1 and game.dash_cd==0,"perfect return resets dash")
	game.rules.render_size=2
	game._animate(.016)
	if gpu:verify(stage.to_screen(Vector3(665,62,414)).distance_to(game.proj(Vector2(665,414),62))<1,"1080p aim alignment")
	print("CHECKS errors ",errors)
	quit(1 if errors else 0)
