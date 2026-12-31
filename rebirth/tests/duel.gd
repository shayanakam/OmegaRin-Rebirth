extends SceneTree
var game
var film:=false
var serial:=0
var failed:=false
func review_root()->String:
	var folder:=OS.get_environment("REBIRTH_REVIEW")
	if folder.is_empty():folder=ProjectSettings.globalize_path("user://reviews")
	DirAccess.make_dir_recursive_absolute(folder+"/Frames")
	return folder
func capture():
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	pic.resize(1280,720)
	pic.save_jpg(review_root()+"/Frames/play%05d.jpg"%serial,.905)
	serial+=1
var gpu:=false
func _initialize():
	gpu=DisplayServer.get_name()!="headless"
	go.call_deferred()

func photo(label):
	if not gpu:return
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(review_root()+"/"+label+".png")

func go():
	change_scene_to_file("res://rebirth/night.tscn")
	await scene_changed
	game=current_scene
	game.live_input=false
	game.quiet=true
	await photo("title")
	for ch in game.rooms.size():
		game.chapter=ch
		for strategy in ([2] if film else [0,1,2]):
			if film and ch>0 and game.mode==game.CLEAR:
				game.chapter=ch-1
				game.action("next")
			else:game.start()
			if film:
				for t in 36:
					game.cursor=game.proj(game.GATE,62)
					game.frame(1.0/60,Vector2.ZERO,false)
					if t%2==0:await capture()
			var last=0
			var goal=Vector2.ZERO
			for i in 2600:
				if game.mode!=game.PLAY:break
				var move=Vector2.ZERO
				var p=game.rin.p
				var target=null
				var best=INF
				for foe in game.foes:
					if foe.living() and foe.p.distance_to(p)<best:
						target=foe
						best=foe.p.distance_to(p)
				if not game.breached:
					game.pending_cut=0.1
					game.cursor=game.proj(game.GATE,62)
					move=Vector2.RIGHT
				elif strategy!=0:
					if target:
						game.cursor=game.proj(target.p,62)
						move=game._route(game.rin,target.p)
						var danger=false
						for b in game.shots:
							if not b.friendly and b.p.distance_to(p)<145 and b.v.dot(p-b.p)>0:
								if b.red:
									move=Vector2.UP if p.y>460 else Vector2.DOWN
									game.pending_dash=0.1
								else:
									danger=true
									game.cursor=game.proj(b.p,62)
						if best<149 or danger:game.pending_cut=0.1
						if strategy==2 and target.riposte:
							game.pending_cut=0
							move=target.p.direction_to(p)
							if target.wind<.17:game.pending_dash=.1
						if strategy==2 and best>220 and not danger:
							if game.stars>0 and not game.blocked(p,target.p):game.pending_star=0.10
							if best>=310 and not game.blocked(p,p+move*188,17):game.pending_dash=0.1
					else:
						goal=game.witness.p if game.witness.caught and game.witness.living() and strategy==2 else game.LIFT
						move=game._route(game.rin,goal)
						if p.distance_to(goal)<77 and (not game.rescued or game.saved or not game.witness.living()):game.interact=true
				game.frame(1.0/60,move,false)
				if film and i%2==0:await capture()
				if gpu and not film and strategy==2 and i in [0,11,26,53,85,118,180]:
					await photo("room%d_%d"%[ch,i])
				if game.remaining()!=last:
					last=game.remaining()
					print(" tick ",i," left ",last," hp ",game.rin.hp," p ",game.rin.p)
				if i%30==0:await process_frame
			print("RESULT ",ch," strat ",strategy," t ",snapped(game.breaches,0.01)," mode ",game.mode," hp ",game.rin.hp," lost ",game.lost," saved ",game.saved," left ",game.remaining()," pos ",game.rin.p," parries ",game.returns)
			if (strategy==0 and game.mode!=game.DEAD) or (strategy>0 and game.mode not in [game.CLEAR,game.FINALE]) or (strategy==2 and not game.saved):
				failed=true
			if gpu and strategy==2:await photo("end%d"%ch)
			if film:
				for t in 32:await capture()
	game.queue_free()
	for j in 6:await process_frame
	quit(1 if failed else 0)
