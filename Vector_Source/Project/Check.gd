extends SceneTree
var scene
var fail := 0
func _initialize():call_deferred("run")
func verify(ok: bool, test: String):
	print(("PASS " if ok else "FAIL ")+test)
	if not ok:fail+=1

func shot(n):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../v3"+n+".png"))

func run():
	scene=load("res://Arena.tscn").instantiate()
	scene.record_path="user://check_port_"+str(Time.get_ticks_usec())+".cfg"
	root.add_child(scene)
	await physics_frame
	await physics_frame
	await shot("portmenu")
	scene.reset(false)
	await physics_frame
	var player=scene.player
	verify(player.position.y>18,"Spawn")
	scene.cam.rotation.x=0.24
	player.rotation.y=0.28
	scene.attach(0)
	player.rotation.y=-0.28
	scene.cam.rotation.x=0.10
	scene.attach(1)
	print("Anchors ",player.Anchor(0),"  ",player.Anchor(1))
	verify(player.Attached(0) and player.Attached(1),"Two hits")
	verify(player.Anchor(0).x<0 and player.Anchor(1).x>0,"Independent points")
	verify(not player.Latched(0) and not player.Latched(1),"Hook travel")
	player.rotation.y=0
	scene.cam.rotation.x=0.03
	for i in 56:await physics_frame
	verify(player.Latched(0) and player.Latched(1),"Auto pull")
	verify(player.velocity.z<0 and player.velocity.y>0,"Lift")
	await shot("portdual")
	scene.release(0)
	verify(not player.Attached(0) and player.Attached(1),"Single release")
	scene.release(1)
	var velocity:Vector3=player.velocity
	await physics_frame
	verify(player.velocity.dot(velocity)>0,"Momentum")
	scene.switch(2)
	await shot("portpause")
	var pos:Vector3=player.position
	for i in 3:await physics_frame
	verify(pos==player.position,"Pause")
	scene.reset(true)
	await physics_frame
	await shot("portrace")
	scene.reset(false)
	player.Restart(Vector3(0,48,119))
	scene.cam.rotation.x=-0.33
	player.rotation.y=0.19
	await physics_frame
	await shot("porthigh")
	scene.debug=true
	await shot("portdebug")
	scene.debug=false
	scene.switch(2)
	var dt:=1.0/90
	player.Restart(Vector3(0,44,100))
	scene.cam.rotation.x=0
	for i in 25:
		await physics_frame
		player.Fly(dt,Vector2.UP*-1,false)
	verify(player.velocity.y<0 and player.position.y<44,"W without a hook cannot lift")
	for i in 40:
		await physics_frame
		player.Fly(dt,Vector2(0,-1),false)
	verify(player.velocity.y< -10,"S reverse down")
	for i in 20:
		await physics_frame
		player.Fly(dt,Vector2(1,0),false)
	verify(player.velocity.x>10,"Right input")
	for i in 35:
		await physics_frame
		player.Fly(dt,Vector2(-1,0),false)
	verify(player.velocity.x< -6,"Left reversal")
	player.Restart(scene.SPAWN)
	player.rotation.y=0.28
	scene.cam.rotation.x=0.24
	verify(player.Aim(0),"Anchor prior to occlusion")
	for i in 50:
		await physics_frame
		player.Fly(dt,Vector2.ZERO,false)
	player.position=Vector3(46,9,98)
	var q=PhysicsRayQueryParameters3D.create(player.position,player.Anchor(0))
	q.exclude=[player.get_rid()]
	var hit=player.get_world_3d().direct_space_state.intersect_ray(q)
	verify(not hit.is_empty() and hit.position.distance_to(player.Anchor(0))>1,"Obstruction is present")
	player.Fly(dt,Vector2.ZERO,false)
	verify(player.Attached(0),"Occlusion preserves anchor")
	player.Restart(Vector3(0,55,100))
	scene.cam.rotation.x=1.4
	for i in 90:
		await physics_frame
		player.Fly(dt,Vector2(0,1),i%2==0)
	verify(player.velocity.y<0 and player.Fuel()==100,"No free flight on repeated boosts")
	player.Restart(Vector3(0,70,100))
	player.rotation.y=PI/2
	scene.cam.rotation.x=-0.9
	verify(player.Aim(0) and player.Anchor(0).y<player.position.y,"Lower hook selected")
	for i in 36:
		await physics_frame
		player.Fly(dt,Vector2(0,1),true)
	verify(player.Latched(0) and player.velocity.y<0 and player.position.y<70,"W and gas cannot lift with lower hook")
	var heights=[]
	for mode in [0,1]:
		await physics_frame
		player.Restart(scene.SPAWN)
		player.rotation.y=0.28
		scene.cam.rotation.x=0.24
		player.Aim(0)
		for i in 60:
			await physics_frame
			player.Fly(dt,Vector2(0,mode),false)
		heights.append(player.position.y)
	print("Heights ",heights)
	verify(heights[1]>heights[0]+0.1,"W strengthens a high pull")
	var initial=player.velocity.length()
	for i in 18:
		await physics_frame
		player.Fly(dt,Vector2.ZERO,true)
	verify(player.velocity.length()>initial and abs(player.Fuel()-95)<0.02,"Held thrust 0.2 s")
	for i in 18:
		await physics_frame
		player.Fly(dt,Vector2.ZERO,true)
	verify(abs(player.Fuel()-90)<0.02,"Continuous fuel use")
	player.Fly(dt,Vector2.ZERO,false)
	verify(not player.GasOn() and abs(player.Fuel()-90)<0.02,"Release stops gas")
	player.Release(0)
	for i in 60:
		await physics_frame
		player.Fly(dt,Vector2.ZERO,false)
	verify(player.Fuel()>90 and player.velocity.length()<62.01,"Regeneration and limit")
	var ys=[]
	for mode in [-1,0,1]:
		player.Restart(scene.SPAWN)
		player.rotation.y=0.28
		scene.cam.rotation.x=0.24
		player.Aim(0)
		for i in 85:
			await physics_frame
			player.Fly(dt,Vector2(0,mode),true)
		ys.append(player.position.y)
	print("S neutral W ",ys)
	verify(ys[2]>ys[1]+2 and ys[1]>ys[0]+2,"Steering with held gas")
	verify(player.Crossed(Vector3(6.5,0,1),Vector3(6.5,0,-1),Vector3.ZERO),"Gate edge")
	verify(not player.Crossed(Vector3(6.51,0,1),Vector3(6.51,0,-1),Vector3.ZERO),"Gate miss")
	scene.reset(true)
	var assisted=false
	for n in 36:
		player.rotation.y=0.34+0.005*n
		scene.cam.rotation.x=0.35
		if player.Aim(-1) and player.Assisted():
			assisted=true
			break
	verify(assisted,"Aim assist corrects a miss")
	player.SetAssist(false)
	verify(not player.Aim(-1),"Manual aim mode")
	player.SetAssist(true)
	verify(scene.rig.voices.size()==7 and scene.rig.voices.fire.stream.data.size()>0,"Audio buffers")
	scene.reset(false)
	player.position=Vector3(0,-3,90)
	await physics_frame
	await physics_frame
	verify(player.position.distance_to(scene.SPAWN)<0.8,"Rescue from water")
	scene.reset(true)
	scene.elapsed=15.0
	for point in scene.ROUTE:
		scene.check_gate(point+Vector3.BACK,point+Vector3.FORWARD)
	verify(scene.state==3 and scene.gate==12,"Finish")
	var readback:=ConfigFile.new()
	verify(readback.load(scene.record_path)==OK and is_equal_approx(readback.get_value("race","best",0.0),scene.best),"Record")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scene.record_path))
	if DisplayServer.get_name()!="headless":
		scene.reset(false)
		scene.set_physics_process(false)
		player.Restart(Vector3(0,45,146))
		scene.cam.rotation.x=-0.2
		for debug in [false,true]:
			scene.debug=debug
			for i in 12:await process_frame
			for series in 3:
				var start=Time.get_ticks_usec()
				for i in 60:await process_frame
				print("BENCH ",root.size," ",debug," ",series+1," ",(Time.get_ticks_usec()-start)/60000.0)
	scene.rig.stop_all()
	await create_timer(0.21).timeout
	print("END failures=",fail)
	quit(fail)
