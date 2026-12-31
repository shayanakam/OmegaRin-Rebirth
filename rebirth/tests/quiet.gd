extends "res://rebirth/tests/duel.gd"
var frame_idx:=0
var peak:=0.0
var heard:=false
func tick(move:=Vector2.ZERO):
	game.frame(1./60,move,false)
	if game.suspicion>.7 and peak<.7:
		for u in game.foes:
			if u.awareness>.7:print("SEEN ",u.step_no," ",u.p," rin ",game.rin.p," gaze ",u.aim)
	peak=maxf(peak,game.suspicion)
	for u in game.foes:
		if u.awareness>=1 and game.alert_reason=="" and u.living():print("SPOT ",u.name,u.step_no,u.p,game.rin.p)
		if u.investigate>0 and u.awareness==0:heard=true
	if gpu and frame_idx%2==0:await capture()
	frame_idx+=1
	if not gpu and frame_idx%24==0:await process_frame

func walk(to:Vector2):
	for i in 200:
		if not game.sneaking or game.rin.p.distance_to(to)<5:return
		game.cursor=game.proj(to,62)
		await tick(game.rin.p.direction_to(to))

func use():
	game.interact=true
	await tick()

func go():
	change_scene_to_file("res://rebirth/night.tscn")
	await scene_changed
	game=current_scene
	game.live_input=false
	game.quiet=true
	for ch in (1 if OS.get_cmdline_user_args().has("--koi-only") else 3):
		game.chapter=ch
		game.start()
		peak=0
		heard=false
		game.cursor=game.proj(game.GATE,62)
		# The listening room sentry scans across the entrance. Wait
		# outside until the cone turns away from the screen.
		if ch==0:
			for i in 90:
				game.frame(1./60,Vector2.ZERO,true)
				if gpu and i%2==0:await capture()
		for i in 30:await tick()
		if ch==1:
			for i in 260:
				if game.foes[1].aim.x>.58:break
				await tick()
		game.slip_requested=true
		await tick()
		if ch==0:
			await walk(Vector2(512,404))
			await use()
		if ch==1:
			game.cursor=game.proj(Vector2(638,276))
			game.request_lure=true
			for i in 8:await tick()
		await walk(Vector2(400,110))
		if ch==2:
			game.cursor=game.proj(Vector2(800,263))
			game.request_lure=true
			for i in 44:await tick()
		if ch==1:
			await walk(Vector2(620,148))
			await use()
		await walk(Vector2(706,107))
		await use()
		if ch==0:
			game.cursor=game.proj(Vector2(878,310),62)
			game.request_lure=true
			for i in 28:await tick()
			var keeper=game.foes.filter(func(u):return u.keeper)[0]
			if keeper.target.distance_to(game.lure_at)>3:failed=true
		if ch==1:
			await walk(Vector2(1020,124))
			while game.lure_cd>0 and game.sneaking:await tick()
			game.cursor=game.proj(Vector2(1430,410))
			game.request_lure=true
			for i in 45:await tick()
		await walk(game.witness.p+Vector2(-67,0))
		await use()
		await walk(game.LIFT)
		for i in 67:
			if game.combat_over:break
			await tick()
		await use()
		print("QUIET ",ch," pos ",game.rin.p," saved ",game.saved," silent ",game.silent_count," peak ",peak," lure ",heard," alerted ",game.alert_reason," mode ",game.mode)
		if not game.sneaking or not game.saved or (ch<2 and game.silent_count!=1) or not heard or game.mode not in [game.CLEAR,game.FINALE]:failed=true
		if gpu:
			await photo("stealth%d"%ch)
			for i in 34:await capture()
	game.queue_free()
	for i in 14:await process_frame
	quit(int(failed))
