extends "res://rebirth/tests/duel.gd"
## Play at different decision rates and steer using the same eight directions
## available to the keyboard. Leave the actual encounter and cooldowns alone.
func go():
	change_scene_to_file("res://rebirth/night.tscn")
	await scene_changed
	game=current_scene
	game.live_input=false
	game.quiet=true
	for period in ([13] if gpu else [4,6,9,13]):
		for ch in (1 if OS.get_cmdline_user_args().has("--koi-only") else 3):
			game.chapter=ch
			game.start()
			var move:=Vector2.ZERO
			var focus:=false
			var sight:Vector2=game.GATE
			var flips:=0
			var took:=false
			var last_shots:=0
			var escape:=0
			for i in 1450:
				if game.mode!=game.PLAY:break
				var p:Vector2=game.rin.p
				if i%period==0:
					move=Vector2.ZERO
					focus=false
					if not game.breached:
						if i>=24:game.interact=true
					elif game.remaining()>0:
						var target=null
						var best:=INF
						for foe in game.foes:
							if not foe.living():continue
							var cost:float=p.distance_to(foe.p)
							if game.blocked(p,foe.p,0,true):cost+=540
							if cost<best:
								best=cost
								target=foe
						if target:
							sight=target.p
							move=game._route(game.rin,sight)
							var danger:=false
							for b in game.shots:
								if b.friendly or b.v.dot(p-b.p)<0:continue
								if b.p.distance_to(p)<211 and absf((p-b.p).cross(b.v.normalized()))<56:
									danger=true
									focus=true
									if b.red or game.held>=0:
										move=b.v.normalized().orthogonal()
										game.pending_dash=.14
									else:
										sight=b.p
										game.pending_cut=.15
							if not danger:
								if target.riposte:
									move=target.p.direction_to(p)
									focus=target.wind<.36
									if target.wind<.15:game.pending_dash=.14
								elif game.nearby_weapon()>=0 and game.held<0:
									game.interact=true
									took=true
								elif flips==0 and game.nearby_table()>=0 and best>156:
									game.interact=true
									flips+=1
								elif game.held>=0 or best<154:game.pending_cut=.15
								elif best>255:
									if game.stars>0 and not game.blocked(p,sight,1,true):game.pending_star=.15
									if best>350 and not game.blocked(p,p+move*181,17):game.pending_dash=.14
					else:
						sight=game.witness.p if game.witness.caught and game.witness.living() else game.LIFT
						move=game._route(game.rin,sight)
						if p.distance_to(sight)<85:
							if not game.rescued or game.saved or not game.witness.living():game.interact=true
							else:move=Vector2.ZERO
					if not move.is_zero_approx():
						var angle:=snappedf((game.VIEW*move).angle(),PI/4)
						move=(game.VIEW.affine_inverse()*Vector2.from_angle(angle)).normalized()
					game.cursor=game.proj(sight,62)
				# Use shorter directional taps for precise turns beside cover.
				if game.combat_over and not game.rin.route.is_empty() and game.rin.p.distance_to(game.rin.route[0])<34 and i%period>1:
					move=Vector2.ZERO
				game.frame(1./60,move,focus)
				last_shots=maxi(last_shots,game.shots.size())
				escape=game.people.filter(func(u):return u.gone).size()
				if gpu and i%2==0:await capture()
				if i%30==0:await process_frame
			if game.mode==game.PLAY:failed=true
			print("FIELD ",period," room ",ch," outcome ",game.mode," time ",snapped(game.breaches,.01)," hits ",game.lives_lost," returned ",game.returns," perfect ",game.perfect_count," flipped ",flips," gun ",took," lost ",game.lost," escaped ",escape," rescue ",game.rescued," saved ",game.saved," witness ",game.witness.p," hp ",game.witness.hp," active ",game.remaining()," pos ",game.rin.p)
			if gpu:
				for t in 25:await capture()
	game.queue_free()
	for i in 14:await process_frame
	quit(int(failed))
