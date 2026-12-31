extends SceneTree
func _initialize():
	go.call_deferred()
func go():
	change_scene_to_file("res://rebirth/night.tscn")
	await scene_changed
	var game=current_scene
	game.live_input=false
	var lab=game.lab
	lab.toggle()
	lab.preview.tilt=0
	var failures:=0
	for role in [0,1,5,2,6]:
		lab.select(role)
		var rig=lab.preview.models[lab.subject]
		var j=rig.joints
		var blade=role in [0,1,5]
		var item=j.Blade if blade else j.Gun
		var length=(66 if role==5 else 56) if blade else (52 if role==6 else 28)
		for move in 5:
			lab.change_move(move)
			var floor_y=INF
			var face_gap=INF
			var chest_gap=INF
			var braid_gap=INF
			var hands=INF
			var grip:=0.0
			for i in 88:
				lab.time=i/60.0
				lab.show_pose(.0167)
				for k in range(6,length+1,2):
					var pt=item.to_global(Vector3(0,3,k))
					var h=j.Head.to_local(pt)
					face_gap=minf(face_gap,h.distance_to(Vector3(0,10,1)))
					var torso=j.Torso.to_local(pt)
					chest_gap=minf(chest_gap,Vector3(torso.x*.72,clampf(torso.y,5,30)-torso.y,torso.z).length())
					floor_y=minf(floor_y,rig.to_local(pt).y)
				if not blade and lab.subject.stagger<=0:
					grip=maxf(grip,j.HandL.to_local(j.Gun.to_global(Vector3(-2,-2,6))).length())
				var hand=j.HandL.to_local(j.HandR.global_position)
				hands=minf(hands,hand.length())
				if role==0:
					for k in range(2,6):
						var pt=j.Torso.to_local(j["Braid"+str(k)].global_position)
						braid_gap=minf(braid_gap,-pt.z)
			print(role," ",move," ground %.1f head %.1f body %.1f hands %.1f braid %.1f grip %.1f"%[floor_y,face_gap,chest_gap,hands,braid_gap,grip])
			if floor_y<0 or face_gap<11 or chest_gap<9 or hands<5 or braid_gap<10 or grip>5:failures+=1
	print("clearance failures ",failures)
	quit(1 if failures>0 else 0)
