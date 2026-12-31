extends "res://rebirth/ink.gd"
@export_enum("Ambient","Furniture","Impact") var layer:=0
var game
func _process(_dt:float)->void:
	if game:queue_redraw()
func _draw()->void:
	if not game or not game.rin:return
	_effects()

func _steam()->void:
	if game.chapter!=0 or game.rules.steam<=0:return
	for tab in game.furniture:
		if tab.flip!=0 or tab.hp<=0:continue
		for side in [-1,1]:
			var at:Vector2=tab.rect.get_center()+v(side*tab.rect.size.x*.28,0)
			if at.distance_to(game.rin.p)<95:continue
			for i in 2:
				var age:=fposmod(game.world_clock*.54+i*.5+at.x*.005,1.0)
				var puff:=PackedVector2Array()
				for j in 8:
					var f:=age+j*.025
					puff.append(proj(at+v(sin(f*9+side*3)*6,0),58+f*49))
				draw_polyline(puff,Color(WHITE,sin(PI*age)*.32*game.rules.steam),2.7,true)

func _effects()->void:
	_steam()
	if game.rules.intent or game.rules.paths or game.rules.memory_ui:
		for u in game.foes+game.people:
			if not u.living():continue
			var anchor:=proj(u.p,170)
			if game.rules.intent:
				var desc:String=u.intent if u.intent!="" else "IDLE"
				if game.sneaking and u.hostile():desc+="  %d%%"%int(u.awareness*100)
				tag(anchor.x,anchor.y,desc,MUTE)
			if game.rules.memory_ui and u.hostile() and (u.alert or u.investigate>0):
				var at:=proj(u.last_known if u.alert else u.target)
				draw_dashed_line(proj(u.p),at,Color(GOLD,.65),1.5,6)
				ring(at.x,at.y,8,GOLD,2)
			if game.rules.paths:
				var start:=proj(u.p)
				for node in u.route:
					var dest:=proj(node)
					draw_line(start,dest,ICE,2)
					draw_circle(dest,4,WHITE)
					start=dest
	for line in game.callouts:
		if not line.owner.living() or game.rules.intent:continue
		var point:=proj(line.owner.p,166)
		if Rect2(85,118,1366,627).has_point(point):
			var alpha:=clampf(line.time*5,0,1)
			words(point.x+2,point.y+2,line.text,21,Color(NIGHT,alpha),face,1)
			words(point.x,point.y,line.text,21,Color(line.col,alpha),face,1)
	if game.sneaking or game.scouting or game.rules.vision:
		if game.sneaking and game.lure_cd<=0 and game.rules.lure_range>0:
			var target:Vector2=game.lure_point()
			var pt:=proj(target)
			var legal:bool=game.can_lure(target)
			var near=game.listener(target) if legal else null
			var color:=GOLD if near else MUTE if legal else RED
			draw_arc(pt,19,0,TAU,28,Color(color,.9),1.8,true)
			if not legal:draw_line(pt-v(13,13),pt+v(13,13),RED,2)
			if near:
				var at:=proj(near.p)
				draw_dashed_line(pt,at,Color(color,.6),1.4,6)
				draw_arc(at,22,.12,PI-.12,22,GOLD,2.4,true)
		if game.lure_age<.28:
			var t:float=game.lure_age/.28
			var coin:=proj(game.lure_from.lerp(game.lure_at,t),65*(1-t)+sin(PI*t)*84)
			shine(coin.x,coin.y,7,GOLD)
		elif game.lure_age<1.1:
			var t:float=(game.lure_age-.28)/.82
			var arc:=PackedVector2Array()
			for i in 45:arc.append(proj(game.lure_at+Vector2.from_angle(i*TAU/44)*game.rules.hearing*t))
			draw_polyline(arc,Color(GOLD,.72*(1-t)),2,true)
		var mark=game.sneak_target()
		if mark and not game.can_release():
			var head:=proj(mark.p,158)
			tag(head.x,head.y,"E   DISARM",ICE)
		for guard in game.foes:
			if not guard.living() or (not game.rules.show_cones and not game.rules.vision):continue
			var origin:Vector2=guard.p
			var fan:=PackedVector2Array([proj(origin)])
			for i in 25:
				var ray:Vector2=guard.aim.rotated((i-12)*deg_to_rad(game.rules.cone)/24)
				var endpoint:=origin
				for j in range(10,int(game.rules.sight)+1,10):
					var sample:=origin+ray*j
					if game._solid(sample):break
					endpoint=sample
				fan.append(proj(endpoint))
			var hue:=GOLD.lerp(RED,guard.awareness)
			if Geometry2D.triangulate_polygon(fan).size()>0:draw_colored_polygon(fan,Color(hue,game.rules.fan_fill+.12*guard.awareness))
			draw_polyline(fan,Color(hue,.48),1.6,true)
			if guard.awareness>0:
				var pos:=proj(origin,146)
				draw_arc(pos,14,-PI/2,-PI/2+TAU*guard.awareness,28,hue,4,true)
		var pin:=proj(game.rin.p,150)
		if game.suspicion>0:draw_arc(pin,17,-PI*.5,TAU*game.suspicion-PI*.5,32,RED,4,true)
		if game.sneaking and not game.alarm_off:
			var terminal:=proj(game.RELAY,120)
			tag(terminal.x,terminal.y,"E  /  CUT CALL",GOLD)
	for m in game.marks:
		var p:=proj(m.p,m.h)
		if p.distance_to(proj(game.rin.p,39))>49:
			oval(p,v(m.size,m.size*(1 if m.wall else 0.6)),c("ca1c39",0.79).darkened(m.dark))
	for u in game.foes:
		if not u.living():continue
		if u.guarding and game.rules.crest:
			var fan:=PackedVector2Array()
			for i in 19:
				var aim_dir:Vector2=u.aim.rotated(deg_to_rad(game.rules.guard_arc)*(i/18.0-.5))
				fan.append(proj(u.p+aim_dir*51,6))
			draw_polyline(fan,Color(NIGHT,.8),7,true)
			draw_polyline(fan,GOLD,3,true)
			draw_circle(fan[9],5,GOLD)
		if u.elite and u.hp>game.modifiers[u.role].health:
			var crest:=proj(u.p,139)
			draw_polyline(PackedVector2Array([crest+v(-8,-4),crest+v(0,2),crest+v(8,-4)]),GOLD,3,true)
		if u.wind<=0:continue
		if u.riposte:
			for rad in [game.rules.sweep,game.rules.sweep*(1-u.wind/u.tele)]:
				var arc:=PackedVector2Array()
				for i in 65:arc.append(proj(u.p+Vector2.from_angle(i*TAU/64)*rad,4))
				draw_polyline(arc,Color(RED,.89),3,true)
			for i in int(game.rules.fan):
				var ray:=Vector2.from_angle(i*TAU/game.rules.fan+.25)
				draw_line(proj(u.p+ray*game.rules.sweep),proj(u.p+ray*(game.rules.sweep+50)),ICE,3,true)
			continue
		var ranged:bool=u.role in [2,6]
		var col:=RED if u.role in [5,6] else ICE
		var h:=59 if ranged else 4
		var last:Vector2=u.p
		for i in range(10,1750 if ranged else (226 if u.role==5 else 187),10):
			var at:Vector2=u.p+u.aim*i
			if game._solid(at,ranged):break
			last=at
		var a:=proj(u.p,h)
		var b:=proj(last,h)
		if ranged:
			draw_line(a,b,Color(col,0.2),6,true)
			draw_dashed_line(a,b,Color(col,.8),1.6,9)
		else:
			var radius:float=u.p.distance_to(last)
			var points:=PackedVector2Array([a])
			for i in 17:points.append(proj(u.p+u.aim.rotated((i-8)*.075)*radius,h))
			if radius>1:
				draw_colored_polygon(points,Color(col,.11))
				draw_polyline(points,Color(col,.6),2,true)
		draw_line(a,a.lerp(b,1-u.wind/u.tele),col,2,true)
	for i in range(1,game.trails.size()):
		var tail:Dictionary=game.trails[i-1]
		var head:Dictionary=game.trails[i]
		var t:float=head.time/.16
		if head.p.distance_to(tail.p)>65:continue
		for h in [42,79]:
			var a:=proj(tail.p,h)
			var b:=proj(head.p,h)
			draw_line(a,b,Color(RED if h==79 else ICE,.46*t),5*t+1,true)
	for b in game.shots:
		if b.dead:continue
		var p:=proj(b.p,60)
		var color:=GOLD if b.friendly else RED if b.red else ICE
		var tail:Vector2=(VIEW*b.v).normalized()
		draw_line(p,p-tail*46,Color(color,0.22),7,true)
		draw_line(p,p-tail*26,color,2.4,true)
		glow(p.x,p.y,31,30,Color(color,0.65))
		if b.has("thrown"):continue
		if b.friendly and not b.get("gun",false):
			draw_set_transform(p,game.world_clock*23)
			for j in 4:
				draw_set_transform(p,game.world_clock*23+j*PI/2)
				poly([-2,0,0,-13,4,-3,8,0],WHITE)
			dot(0,0,3,NIGHT)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_line(p,p-tail*10,WHITE,4,true)
			ring(p.x,p.y,8,color,2)
	for b in game.bits:
		var pos:Vector2=b.p+VIEW*(b.camera-track)*mag
		var col:=Color(b.col,minf(1,2.0*b.time/b.max))
		if b.kind=="wood":
			draw_set_transform(pos,b.spin)
			r(-b.size,-b.size*0.28,b.size*2,b.size*0.56,col)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_line(pos,pos-b.vel*0.027,col,b.size,true)
	if game.rin.immunity>0 and game.rin.hurt>0:
		var p:=proj(game.rin.p)
		glow(p.x,p.y-56,87,100,c("ff2547",0.42))
	if game.mode!=game.PLAY:return
	var p:=proj(game.rin.p)
	var a:Vector2=(VIEW*game.rin.aim).normalized()
	draw_arc(p,24,-0.05,PI+0.05,24,Color(ICE,0.83),2,true)
	draw_line(p,p+a*26,ICE,2,true)
	for echo in game.phantom:
		var at:=proj(echo.p)
		ring(at.x,at.y-53,135*(1-echo.time/0.44),ICE,2)
	if game.breached and game.slowed and game.rules.guide and game.stars>0 and not game.sneaking:
		var course:PackedVector2Array=game.bank_guide()
		for i in range(1,course.size()):
			var start:=proj(course[i-1],60)
			var end:=proj(course[i],60)
			draw_dashed_line(start,end,Color(GOLD if i==2 else WHITE,.58),1.6,7)
			if i==1 and course.size()>2:shine(end.x,end.y,8,GOLD)
	if game.alert_pending:
		if game.alert_clock<game.rules.arrival:
			for i in int(game.tuning.guards):
				var point:=proj(game.BACKUP[i])
				var radius:float=11+31*game.alert_clock/game.rules.arrival
				ring(point.x,point.y,radius,RED,2)
				words(point.x,point.y+6,"!",23,GOLD,face,1)
		var alarm:=proj(game.RELAY,60)
		r(alarm.x-17,alarm.y-17,34,34,NIGHT)
		ring(alarm.x,alarm.y,15,RED,3)
		shine(alarm.x,alarm.y,8,RED)
		tag(alarm.x,alarm.y-34,"RMB   /   SILENCE   %.1f"%game.alert_clock,GOLD)
	for i in game.loot.size():
		var drop:=proj(game.loot[i].p,33)
		shine(drop.x,drop.y,6+sin(game.tick*5)*2,GOLD)
		if not game.can_release() and i==game.nearby_weapon():tag(drop.x,drop.y-12,"E   /   TAKE "+("RIFLE" if game.loot[i].id==6 else "SMG"),GOLD)
	if not game.can_release() and game.nearby_weapon()<0 and game.nearby_table()>=0:
		var table:=proj(game.furniture[game.nearby_table()].rect.get_center(),72)
		tag(table.x,table.y,"E   /   FLIP",ICE)
	if not game.breached:
		var door:=proj(game.GATE,177)
		if game.scouting and game.rules.tags:
			var phone:=proj(game.RELAY,120)
			var captive:=proj(game.witness.p,134)
			var exit_pt:=proj(game.LIFT,194)
			tag(phone.x,phone.y,"01   CALL BOX",GOLD)
			tag(captive.x,captive.y,"02   WITNESS",ICE)
			tag(exit_pt.x,exit_pt.y,"03   LIFT",WHITE)
		else:tag(door.x,door.y,"E   BREACH     C   SLIP IN",GOLD)
	elif game.witness.living() and game.witness.caught:
		var wp:=proj(game.witness.p)
		tag(wp.x,wp.y-123,"E   /   FREE" if game.rin.p.distance_to(game.witness.p)<105 else "WITNESS",GOLD)
	if game.combat_over:
		var lift:=proj(game.LIFT,153)
		tag(lift.x,lift.y,"E   /   LEAVE" if game.at_exit else "LIFT OPEN",ICE)

func tag(x:float,y:float,s:String,col:Color)->void:
	var width:=mono.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+26
	x=clampf(x,width/2+12,1524-width/2)
	y=clampf(y,114,773)
	r(x-width/2,y-22,width,30,c("0a0918",0.89))
	r(x-width/2,y+7,width,2,col)
	words(x,y,s,17,col,mono,1)
