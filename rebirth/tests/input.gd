extends "res://rebirth/tests/duel.gd"
var errors:=0
func verify(ok:bool,label:String):
	if ok:print("PASS ",label)
	else:
		push_error(label)
		errors+=1
func press(key):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.pressed=down
		e.keycode=key
		root.push_input(e,true)
	await process_frame
	await RenderingServer.frame_post_draw
func click(x,y):
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=Vector2(x,y)
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		root.push_input(e,true)
	await process_frame
	await RenderingServer.frame_post_draw
func go():
	change_scene_to_file("res://rebirth/night.tscn")
	await scene_changed
	game=current_scene
	game.quiet=true
	await photo("menu")
	await click(129,666)
	verify(game.lab.visible,"menu workshop")
	await click(92,495)
	verify(game.lab.roster.size()==8,"all eight models")
	await click(411,760)
	verify(game.lab.motion==3,"dash button")
	await click(359,761)
	verify(game.lab.motion==2,"attack button")
	await click(492,707)
	verify(game.lab.paused and game.lab.time>.7,"scrub")
	await click(803,47)
	await click(1437,122)
	verify(game.lab.enemy==6,"marksman settings")
	await click(1214,195)
	verify(game.modifiers[6].health!=2,"enemy slider")
	await click(1098,812)
	verify(game.modifiers[6].health==2 and not game.sandbox,"settings reset")
	await click(143,47)
	verify(game.lab.tab==7,"Director button")
	await click(1145,198)
	var tuned=game.rules.sight
	verify(tuned<190 and game.sandbox,"Director slider")
	await click(1151,677)
	await click(983,676)
	verify(game.rules.sight==392,"page reset")
	await click(1260,674)
	verify(game.rules.sight==tuned,"restore snapshot")
	await click(1456,679)
	verify(game.rules.intent==1,"AI overlay switch")
	await click(972,128)
	verify(game.lab.rule_page==game.lab.Rules.PAGES.size()-1,"previous page wraps")
	await click(1454,128)
	verify(game.lab.rule_page==0,"next page wraps")
	await photo("director")
	await click(341,44)
	await click(1023,615)
	verify(game.lab.tab==7 and game.lab.Rules.PAGES.keys()[game.lab.rule_page]=="Midnight Koi","Koi tuning shortcut")
	await click(931,44)
	await click(990,650)
	verify(game.lab.tab==7 and game.lab.Rules.PAGES.keys()[game.lab.rule_page]=="Night lighting","lighting shortcut")
	await photo("lighting")
	await click(1098,812)
	await click(1451,38)
	verify(not game.lab.visible,"close")
	await click(130,606)
	verify(game.hardcore,"one hit")
	await click(130,606)
	await click(145,553)
	verify(game.mode==game.PLAY,"start")
	await press(KEY_ESCAPE)
	verify(game.mode==game.PAUSE,"pause")
	await click(786,682)
	verify(game.economical and game.rules.lens==0 and game.rules.mirror==0,"light profile")
	await click(786,682)
	verify(not game.economical and game.rules.ao>0 and game.rules.lens>0,"full profile")
	await click(786,564)
	verify(not game.show_blood,"effects checkbox")
	await click(668,218)
	verify(game.mode==game.PLAY,"resume")
	await press(KEY_C)
	verify(game.sneaking,"C enters quietly")
	await press(KEY_F1)
	var before=game.elapsed
	await click(1103,40)
	await click(1079,399)
	verify(game.elapsed==before and game.prototype==2,"prototype and pause")
	await click(1237,47)
	await click(1381,198)
	verify(game.lab.preview_room==2,"practice room selector")
	await press(KEY_F1)
	verify(not game.lab.visible,"F1 returns to play")
	await press(KEY_R)
	await press(KEY_E)
	verify(game.breached and not game.sneaking,"R then E breach")
	await press(KEY_ESCAPE)
	await click(611,330)
	verify(game.mode==game.TITLE,"return to title")
	print("INPUT errors ",errors)
	quit(1 if errors else 0)
