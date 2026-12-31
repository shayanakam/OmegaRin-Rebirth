extends SceneTree
# Run uncapped without recording. This is a stress scenario, not a balance test.
func _initialize():
	go.call_deferred()

func go():
	change_scene_to_file("res://rebirth/night.tscn")
	await scene_changed
	var game=current_scene
	game.live_input=false
	game.quiet=true
	game.rules.render_size=2 if OS.get_cmdline_user_args().has("--native") else 1
	game.get_node("World/Models").lighting(game.rules)
	game.invincible=true
	game.tuning.guards=0
	print("DEVICE ",RenderingServer.get_video_adapter_name()," output ",root.size," viewport ",game.get_node("World/Models/Stage").size)
	for count in [1,5,10,20]:
		game.chapter=0 if OS.get_cmdline_user_args().has("--garden") else 2
		game.start()
		game._breach()
		game.strike_due=false
		while game.foes.size()>count:
			var extra=game.foes.pop_back()
			extra.hp=0
			extra.gone=true
		var original_count:int=game.foes.size()
		while game.foes.size()<count:
			var k=game.foes.size()-original_count
			game.spawn_enemy([1,2,6][k%3],Vector2(490+200*(k%5),[155,457,833,718][k/5]))
		var prev=0
		var samples:Array[float]=[]
		var cpu:Array[float]=[]
		var calls=0
		var tris=0
		for i in 220:
			await process_frame
			var start=Time.get_ticks_usec()
			game.cursor=game.proj(Vector2(930,377),62)
			game.frame(1./60,Vector2.from_angle(1.7*sin(i*.046)) if i<108 else Vector2.LEFT,false)
			if i>=40:
				samples.append((start-prev)*.001)
				cpu.append((Time.get_ticks_usec()-start)*.001)
				calls=maxi(calls,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
				tris=maxi(tris,int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
			prev=start
		samples.sort()
		print("PROFILE guards=%d avg_fps=%.1f median_ms=%.2f p99_ms=%.2f sim_ms=%.2f calls_max=%d primitives_max=%d video_MB=%.1f"%[count,1000/samples.reduce(func(a,b):return a+b)/1.*samples.size(),samples[90],samples[178],cpu.reduce(func(a,b):return a+b)/cpu.size(),calls,tris,Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1e6])
	game.queue_free()
	for i in 6:await process_frame
	quit()
