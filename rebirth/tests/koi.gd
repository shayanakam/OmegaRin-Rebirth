extends "res://rebirth/tests/checks.gd"
## Deterministic encounter checks, independent of the full scripted clears.

func go():
	change_scene_to_file("res://rebirth/night.tscn")
	await scene_changed
	game=current_scene
	game.live_input=false
	game.quiet=true
	game.start()
	var stage=game.get_node("World/Models")
	var chef=game.people[0]
	var pond=stage.venue.garden
	verify(pond!=null and pond.blades.multimesh.instance_count>400 and pond.surface.visible,"instanced canal garden")
	verify(stage.cam.environment.sky.sky_material.panorama!=null,"panoramic lighting")
	if gpu:
		game.rin.p=Vector2(638,854)
		for i in 45:game.frame(1./60,Vector2.ZERO,false)
		await photo("canal")
		game.start()
		chef=game.people[0]
	var keeper=game.foes.filter(func(u):return u.keeper)[0]
	for i in 64:game.frame(1./60,Vector2.ZERO,true)
	verify(game.scouting and not game.slowed and game.focus==1 and not game.breached,"scout without spending focus")
	await photo("scout")
	for i in 30:game.frame(1./60,Vector2.ZERO,false)
	verify(chef.carrying and chef.p.distance_to(chef.start)>65,"kitchen delivery")
	verify(stage.models[chef].joints.Tray.visible,"bowls carried")
	await photo("service")
	game.interact=true
	for i in 12:game.frame(1./60,Vector2.RIGHT,false)
	verify(not chef.carrying and not stage.models[chef].joints.Tray.visible,"drop tray on breach")
	verify(not stage.venue.quiet_entry and stage.venue.leaves[0].position.x>326,"broken door")
	await photo("breach")
	for i in 28:game.frame(1./60,Vector2.ZERO,false)
	verify(keeper.guarding and keeper.intent=="HOLD","keeper stays on line")
	await photo("hold")
	var hp=keeper.hp
	game._hit(keeper,-keeper.aim,3,true)
	verify(keeper.hp==hp and keeper.guard_cd>0 and keeper.wind>0,"block and answer")
	verify(game.rin.shove.length()>300,"pushback")
	game._cool(keeper,.18)
	game._hit(keeper,-keeper.aim,2,true)
	verify(keeper.hp==hp-2 and keeper.wind==0,"punish recovery")
	for style in ["bank","returned","flank"]:
		game.start()
		game._breach()
		keeper=game.foes.filter(func(u):return u.keeper)[0]
		keeper.guarding=true
		keeper.turn(Vector2.RIGHT)
		if style=="flank":game._hit(keeper,Vector2.RIGHT,3,true)
		else:
			game._launch(keeper.p+Vector2.RIGHT*44,Vector2.LEFT,1000,true,false)
			game.shots.back()[style]=true
			game._projectiles(.045)
		verify(not keeper.living(),style+" beats guard")
	game.start()
	game.slip_requested=true
	for i in 5:game.frame(1./60,Vector2.ZERO,false)
	verify(stage.venue.quiet_entry and stage.venue.leaves[0].position.z>493,"quiet door slides")
	game.rin.p=game.RELAY+Vector2(0,65)
	game.interact=true
	for i in 26:game.frame(1./60,Vector2.ZERO,false)
	keeper=game.foes.filter(func(u):return u.keeper)[0]
	verify(game.alarm_off and keeper.investigate>0 and keeper.target.distance_to(game.RELAY)<90,"keeper checks disconnected phone")
	game.start()
	var rig=stage.models[game.rin]
	var foot=rig.joints.FootR
	var peak:=0.0
	var ground:=0.0
	for dir in [Vector2.RIGHT,Vector2.UP,Vector2.LEFT,Vector2.DOWN]:
		game.rin.turn(Vector2.DOWN)
		game.rin.vel=dir*320
		var previous:Vector3=foot.global_position
		var planted:=false
		for i in 90:
			game.rin.p+=game.rin.vel/60
			stage.pose(game.rin,1./60)
			var pos:Vector3=foot.global_position
			var contact:bool=rig.gait<.5
			if i>18 and contact and planted:
				peak=maxf(peak,previous.distance_to(pos))
				ground=maxf(ground,absf(pos.y/rig.scale.y-6.2))
			previous=pos
			planted=contact
	print("FOOT drift per tick ",peak," height error ",ground)
	verify(peak<.25 and ground<.25,"planted foot stays on floor during four straight runs")
	game.start()
	game._breach()
	game.freeze=0
	game.rin.dash=0
	game.rin.slash=0
	game.strike_due=false
	game.rin.p=Vector2(723,391)
	game.frame(.016,Vector2.DOWN,false)
	game.rin.p=Vector2(723,406)
	verify(game.nearby_table()==0,"input grace just beyond the table")
	for i in 7:game.frame(.016,Vector2.ZERO,false)
	verify(game.nearby_table()==-1,"grace expires")
	if gpu and RenderingServer.get_current_rendering_method()=="forward_plus":
		verify(stage.cam.environment.ssao_enabled and stage.cam.environment.glow_enabled and not stage.viewport.transparent_bg,"opaque forward lighting")
		game.rin.p=Vector2(465,495)
		for i in 22:game.frame(.016,Vector2.RIGHT,false)
		verify(stage.venue.steps.any(func(mark):return mark.visible),"wet steps on deck")
	print("KOI errors ",errors)
	game.queue_free()
	for i in 6:await process_frame
	quit(1 if errors else 0)
