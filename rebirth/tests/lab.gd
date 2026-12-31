extends "res://rebirth/tests/duel.gd"
func go():
	change_scene_to_file("res://rebirth/night.tscn")
	await scene_changed
	game=current_scene
	game.live_input=false
	var lab=game.lab
	lab.toggle()
	lab.paused=true
	for i in 8:
		lab.select(i)
		lab.spin=false
		for a in 8:
			lab.preview.turn=wrapf(-a*PI*.25,-PI,PI)
			lab.tab=i%7
			lab.change_move([0,2,1,2][a%4])
			lab.paused=true
			lab.time=[0.0,.62,.7,.5][a%4]
			await photo("actor%d_%d"%[i,a])
	lab.tab=0
	lab.select(1)
	lab.preview.turn=-.52
	lab.preview.tilt=.25
	lab.change_move(6)
	lab.paused=true
	await photo("keeper")
	lab.lineup()
	lab.paused=true
	lab.time=.59
	await photo("lineup")
	print("PASS roster")
	game.queue_free()
	for i in 6:await process_frame
	quit()
