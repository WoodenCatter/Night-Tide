extends SceneTree

func _initialize():
	call_deferred("exercise")

func press(code: Key, down: bool):
	var key = InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = down
	Input.parse_input_event(key)
	Input.flush_buffered_events()

func exercise():
	var scene = load("res://shore/cove.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	assert(scene.get_node("Bay/Shingle").find_children("*","StaticBody3D",true,false).is_empty())
	assert(scene.get_node("Bay/Basalt").find_children("*","StaticBody3D",true,false).size()>0)
	for frame in 35: await physics_frame
	assert(scene.diver.is_on_floor())
	var start = scene.diver.position
	press(KEY_W,true)
	for frame in 30: await physics_frame
	press(KEY_W,false)
	print("walk ",start," -> ",scene.diver.position)
	assert(scene.diver.position.distance_to(start)>1.0)
	for k in [KEY_2,KEY_3,KEY_4,KEY_1]:
		press(k,true)
		press(k,false)
		for frame in 25: await physics_frame
		print("view ",k-KEY_1+1," feet ",scene.diver.position)
		assert(scene.diver.is_on_floor())
		assert(scene.diver.position.distance_to(scene.VIEWPOINTS[k-KEY_1][0])<1.)
	press(KEY_SPACE,true)
	press(KEY_SPACE,false)
	for frame in 15: await physics_frame
	assert(scene.diver.position.y>start.y+.48)
	for sprint in [false,true]:
		press(KEY_1,true)
		press(KEY_1,false)
		for frame in 25: await physics_frame
		press(KEY_SHIFT,sprint)
		press(KEY_W,true)
		for target in [Vector2(3.7,-3.7),Vector2(5.9,-7.1),Vector2(7.8,-12.06),Vector2(5.9,-7.1),Vector2(3.7,-3.7),Vector2(0.,1.25)]:
			var left := 150
			while left>0:
				var here: Vector3=scene.diver.position
				var offset: Vector2=target-Vector2(here.x,here.z)
				if offset.length()<.15: break
				scene.cam.rotation.y=atan2(-offset.x,-offset.y)
				await physics_frame
				left-=1
			print("sprint=",sprint," target=",target," reached=",scene.diver.position)
			assert(left>0,"Blocked on beach route")
		press(KEY_W,false)
		press(KEY_SHIFT,false)
	print("PASS")
	quit()
