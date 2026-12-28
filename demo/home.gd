extends Node3D

const LOT:=Rect2(-23.5,-15.,35.,30.)
const NAMES:=["居住舱","床","储藏箱","落地灯","小烤炉","观赏鱼缸","制饵机","木椅","圆桌","灯果盆栽","渔获展架","岸防炮台"]
const PRICES:=[30,9,4,5,8,16,13,4,6,3,10,18]
const CABIN_PRICES:=[PRICES[0],40,50,65,80,100,120,135,150]
const SIZE:=[Vector2(4,4),Vector2(1.15,2),Vector2(1.15,.7),Vector2(.4,.4),Vector2(.84,.72),Vector2(1.46,.69),Vector2(.86,.67),Vector2(.76,.8),Vector2(1.,1.),Vector2(.86,.86),Vector2(1.46,.54),Vector2(1.12,1.12)]
const HEIGHT:=[3.36,.75,.77,1.8,.91,1.46,.96,.92,.81,1.44,2.15,1.54]
const Furnishings=preload("res://demo/furnishings.gd")
const FINISHES=Furnishings.FINISHES
const FURNITURE_REACH:=4.8
const CHAIR:=7
const TABLE:=8
const RACK:=10
const TURRET:=11
const Rules=preload("res://demo/raid_rules.gd")
const COLLAPSE_FACES:=2
var table_id:=-1
var designs=Furnishings.new()
var finish:=0
var flooring:=ShaderMaterial.new()
var contact:=ShaderMaterial.new()
var shade:=StandardMaterial3D.new()
const CREAM:="f4ead2"
const INK:="334859"
const WOOD:="b86943"
const GOLD:="fbb144"
const MINT:="48d8c4"
var g
const TOOLS:=["墙","门","窗","联通","修补套件"]
const REPAIR:=4
var tool:=-1
var outline:Node3D
var mark_mat:=StandardMaterial3D.new()
var tracing:=Node3D.new()
var wash:=StandardMaterial3D.new()
var salvage:=Node3D.new()
var chosen:=-1
var held:=-1
const Placement=preload("res://demo/placement.gd")
var support:=-1
var snap_hint:=""
var cargo:=[]
const Footprint=preload("res://demo/footprint.gd")
var turn:=0
var fine:=0
var free_place:=false

func rotate_furniture(step:int):
	if chosen<=0:return
	if table_id>=0:
		g.note("按 X 解除桌边对齐后可微调角度")
		return
	var angle:=posmod(turn*90+fine+step,360)
	turn=floori(angle/90.)
	fine=angle%90
	update_ghost()

var preview:Node3D
var ghost_mat:=StandardMaterial3D.new()
var aim:=Vector2.ZERO
var why:=""
var objects:={}
var syncer=preload("res://demo/build_sync.gd").new()
var tank_fish:=[]
var tank=preload("res://demo/aquarium.gd").new()
var candidate:=[]
var history=preload("res://demo/build_history.gd").new()
const AUTO_CLOSE:=4.0
var doors:=[]
var snapped_room:=false
var moving_ids:={}
var moving_rooms:=0
var auto_open:=false
var grab_origin:=Vector2.ZERO
var grab_offset:=Vector2.ZERO
var anchored:=false
const LayoutIndex=preload("res://demo/layout_index.gd")
var base_index:LayoutIndex
var base_valid:=false
var pose_key:=[]
var inspected:LayoutIndex
var inspected_ids:={}
var debug_build:=false
var last_us:=0
var reused:=false
var local_check:=false

func setup(game) -> void:
	g=game
	add_child(salvage)
	mark_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	outline=Node3D.new()
	add_child(outline)
	outline.hide()
	outline.add_child(tracing)
	wash.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	wash.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	wash.albedo_color=Color("4ae4c128")
	for x in [-1.,1.]:
		for y in [-1.,1.]:
			for vertical in [true,false]:
				var line=box(outline,Vector3(x*(.49 if vertical else .429),y*(.425 if vertical else .49),0),Vector3(.009,.14,.012) if vertical else Vector3(.13,.011,.012),MINT)
				line.material_override=mark_mat
				line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flooring.shader=preload("res://demo/oak.gdshader")
	contact.shader=preload("res://demo/contact.gdshader")
	shade.emission_enabled=true
	shade.emission=Color("ffdf9d")
	shade.emission_energy_multiplier=1.5
	shade.albedo_color=Color("ffe5a1")
	if not g.s.has("wall_version"):
		for item in g.s.homes:
			if item.k==TURRET and item.has("dents"):
				# Preserve the old disabled state (6/6) and remaining proportion.
				item.dents=ceili(item.dents*Rules.TOWER_HP/(6.*Rules.DAMAGE))
			if item.k==0 and item.scratched and not item.has("wear"):
				item.wear={item.get("claw",0):5}
		g.s.wall_version=1
	reconcile(g.s.homes,true)
	ghost_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	render_all()

func module_price(kind:int)->int:
	if kind!=0:return PRICES[kind]
	# The starter cabin is issued separately. Packing and moving keep ownership.
	var owned:int=g.s.kit[0]
	for item in g.s.homes:
		if item.k==0:owned+=1
	return CABIN_PRICES[clampi(owned-1,0,CABIN_PRICES.size()-1)]

func first(k:int):
	for item in g.s.homes:
		if item.k==k:return item
	return null

func find_id(id:int):
	for item in g.s.homes:
		if item.id==id:return item
	return null

func dimensions(item:Dictionary)->Vector2:
	return SIZE[item.k]*Placement.factor(item)

func rect(item:Dictionary) -> Rect2:
	var d:=dimensions(item)
	if item.get("fine",0):return Footprint.new(item,d).bounds
	if item.r%2:d=Vector2(d.y,d.x)
	return Rect2(item.p-d*.5,d)

# Only full edges join buildings. Include furniture spanning an open seam once.
func building(root:Dictionary)->Dictionary:
	var members:={root.id:true}
	var queue:=[root]
	while not queue.is_empty():
		var room=queue.pop_back()
		for i in 4:
			var other=neighbor(room,i,g.s.homes)
			if other and not members.has(other.id):
				members[other.id]=true
				queue.append(other)
		var floor_area:=rect(room)
		for item in g.s.homes:
			if item.k!=0 and floor_area.has_point(item.p):members[item.id]=true
	return members

func intersects_area(item:Dictionary,area:Rect2)->bool:
	if not item.get("fine",0):return rect(item).intersects(area)
	return Footprint.new(item,dimensions(item)).hits_box(area)

func door_clear(center:Vector2,plan:Array)->bool:
	var space:=Rect2(center-Vector2(.69,.69),Vector2(1.38,1.38))
	for it in plan:
		if it.k!=0 and intersects_area(it,space):return false
	return true

func pieces(k:int,point:Vector2,rot:int,move:int) -> Array:
	var plan:Array=g.s.homes.duplicate(true)
	if move<0:
		plan.append({"k":k,"p":point,"r":rot,"id":g.s.next,"stored":[],"walls":[1,2,0,2],"scratched":false})
	else:
		var old=find_id(move)
		var members:Dictionary=building(old) if k==0 else {move:true}
		for it in plan:
			if not members.has(it.id):continue
			var shift:Vector2=it.p-old.p
			# Exact quarter turns preserve off-grid furniture through whole-house moves.
			for i in posmod(rot-old.r,4):shift=Vector2(shift.y,-shift.x)
			it.p=point+shift
			it.r=posmod(it.r+rot-old.r,4)
	if k==0:
		reconcile(plan)
		if move<0:ensure_entrance(plan)
	return plan

# Check the new cabin's own connected area, never an unrelated house's door.
func ensure_entrance(plan:Array):
	var fresh=plan.back()
	var queue:=[fresh]
	var visited:={}
	while not queue.is_empty():
		var room=queue.pop_back()
		if visited.has(room.id):continue
		visited[room.id]=true
		for i in 4:
			if wall_at(room,i,plan) not in [1,3]:continue
			var other=neighbor(room,i,plan)
			if not other:return
			queue.append(other)
	for i in [2,1,3]:
		if not neighbor(fresh,i,plan) and door_clear(fresh.p+side(fresh,i)*2.,plan):
			fresh.walls[i]=1
			return

func side(room:Dictionary,index:int) -> Vector2:
	return Vector2.DOWN.rotated(-PI*.5*(room.r+index)).round()

func neighbor(room:Dictionary,index:int,plan:Array):
	for other in plan:
		if other.k==0 and other.id!=room.id and other.p==room.p+side(room,index)*4.:return other
	return null

# Lower serial owns the partition. Outer faces stay with the room.
func reconcile(plan:Array,legacy:=false):
	var centers:={}
	for it in plan:
		if it.k==0:centers[it.p]=it
	for room in plan:
		if room.k!=0:continue
		var links:={}
		var opened:Dictionary=room.get("opened",{}).duplicate()
		for key in opened.keys():
			if key.begins_with("pair"):opened.erase(key)
		for i in 4:
			var other=centers.get(room.p+side(room,i)*4.)
			if other==null or other.id<room.id:continue
			var style:int=room.walls[i] if legacy and not room.has("links") else 1
			# Existing partitions are never rewritten when moving a building.
			if not legacy and not room.get("links",{}).has(other.id) and not door_clear(room.p+side(room,i)*2.,plan):
				style=3
			links[other.id]=room.get("links",{}).get(other.id,style)
			var key:="pair%d"%other.id
			if room.get("opened",{}).get(key,false):opened[key]=true
		room.links=links
		room.opened=opened


func wall_at(room:Dictionary,index:int,plan:Array) -> int:
	return partition(room,index,neighbor(room,index,plan))

func partition(room:Dictionary,index:int,near) -> int:
	if near==null:return 3 if broken(room,index) else room.walls[index]
	var owner=room if room.id<near.id else near
	return owner.get("links",{}).get(maxi(near.id,room.id),1)

func validate(plan:Array,changed:int,player:Vector2) -> String:
	return LayoutIndex.new(self,plan).validate(changed,player)

func invalidate_preview():
	base_index=null
	inspected=null
	inspected_ids.clear()
	pose_key.clear()
	reused=false

func preview_furniture(id:int,player:Vector2):
	# Static pairs and the room graph cannot change during a furniture drag.
	# An already invalid layout (e.g. after destruction) needs a full check.
	if not base_index:
		base_index=LayoutIndex.new(self,g.s.homes)
		base_valid=base_index.validate(-1,player).is_empty()
		candidate=g.s.homes.duplicate()
		if held<0:
			candidate.append({"k":chosen,"p":aim,"r":turn,"id":id,"stored":[],"walls":[1,2,0,2],"scratched":false})
		else:
			var n:int=base_index.by_id[held]
			candidate[n]=candidate[n].duplicate(true)
	var item=candidate.back() if held<0 else candidate[base_index.by_id[held]]
	item.p=aim
	item.r=turn
	Footprint.set_fine(item,fine)
	Placement.set_support(item,support)
	item.finish=finish
	local_check=base_valid
	if not local_check:
		inspect_full(id,player)
		return
	inspected=base_index
	var box_area:=rect(item)
	var near:=base_index.nearby(box_area,id)
	for n in near:inspected_ids[base_index.plan[n].id]=true
	why=base_index.check_item(item,box_area,near,id,player)

func inspect_full(id:int,player:Vector2):
	inspected=LayoutIndex.new(self,candidate)
	why=inspected.validate(id,player)
	var area:=inspected.bounds[inspected.by_id[id]]
	for n in inspected.nearby(area,id):inspected_ids[candidate[n].id]=true

func select_target():
	var item=focus()
	if not item:
		g.note("瞄准家具或舱壁选择   ·   Z 打印目录")
	else:
		begin(item.k,item.id)
		g.tone(584,.08)

func begin(k:int,id:=-1) -> void:
	cancel()
	if id<0 and g.s.kit[k]<1:return
	chosen=k
	held=id
	turn=int(find_id(id).r) if id>=0 else 0
	fine=find_id(id).get("fine",0) if id>=0 else 0
	if k==0 and id<0 and not first(0) and g.day()==1:
		# Show the entry facing the player when placing the first cabin.
		turn=posmod(roundi(g.eyes.rotation.y/(PI*.5)),4)
	finish=find_id(id).get("finish",0) if id>=0 else 0
	preview=Node3D.new()
	add_child(preview)
	g.message_timer=0.
	if k==0:
		if held<0:
			room_preview(Vector2.ZERO,0,[0],[1,3])
		else:
			var root=find_id(held)
			moving_ids=building(root)
			grab_origin=project_ground()
			anchored=true
			for it in g.s.homes:
				if not moving_ids.has(it.id):continue
				if objects.has(it.id):objects[it.id].hide()
				var offset:Vector2=(it.p-root.p).rotated(root.r*PI*.5)
				if it.k==0:
					moving_rooms+=1
					var entries:=[]
					var windows:=[]
					for face in 4:
						if neighbor(it,face,g.s.homes):continue
						if it.walls[face]==1:entries.append(face)
						if it.walls[face]==2:windows.append(face)
					room_preview(offset,it.r-root.r,entries,windows)
				else:
					var d:=dimensions(it)
					var height:float=HEIGHT[it.k]*Placement.factor(it)
					var lift:=Placement.TOP if it.has("support") else 0.
					var silhouette=box(preview,Vector3(offset.x,lift+height*.5,offset.y),Vector3(d.x,height,d.y),CREAM)
					silhouette.rotation.y=deg_to_rad(Footprint.degrees(it)-root.r*90)
					silhouette.material_override=ghost_mat
					silhouette.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		if k==TABLE and held>=0:
			for it in g.s.homes:
				if it.get("support",-1)!=held:continue
				cargo.append(it)
				objects[it.id].hide()
		build_preview()
		if held>=0:
			objects[id].hide()
			grab_origin=project_ground()
			anchored=true
	update_ghost()

func room_preview(offset:Vector2,rotation:int,entries:Array,windows:Array):
	var part:=Node3D.new()
	preview.add_child(part)
	part.position=Vector3(offset.x,0.,offset.y)
	part.rotation.y=rotation*PI*.5
	var main=box(part,Vector3(0,1.68,0),Vector3(3.97,3.36,3.97),CREAM)
	main.material_override=ghost_mat
	main.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if held>=0:
		for side_x in [-1,1]:
			for side_z in [-1,1]:
				var corner=box(part,Vector3(1.98*side_x,1.68,1.98*side_z),Vector3(.057,3.38,.057),CREAM)
				corner.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for face in windows:
		var window:=Node3D.new()
		part.add_child(window)
		window.rotation.y=face*PI*.5
		for s in [-1.,1.]:
			box(window,Vector3(s*1.12,1.65,2.02),Vector3(.05,1.06,.045),"88d6ff")
			box(window,Vector3(0,1.65+s*.53,2.02),Vector3(2.29,.05,.045),"88d6ff")
	for face in entries:
		var frame:=Node3D.new()
		part.add_child(frame)
		frame.rotation.y=face*PI*.5
		for sign_x in [-1,1]:
			box(frame,Vector3(.74*sign_x,1.34,2.02),Vector3(.07,2.68,.06),GOLD)
		box(frame,Vector3(0,2.68,2.02),Vector3(1.55,.09,.06),GOLD)
		box(frame,Vector3(0,.04,2.12),Vector3(1.5,.08,.23),GOLD)

func confirming_finish()->bool:
	if not anchored or held<0:return false
	var original=find_id(held)
	return original and Footprint.degrees(original)==turn*90+fine and original.get("finish",0)!=finish

func cycle_finish():
	if chosen<=0:return
	finish=(finish+1)%FINISHES.size()
	for child in preview.get_children():
		preview.remove_child(child)
		child.queue_free()
	build_preview()
	update_ghost()
	g.tone(522.+finish*65.,.055)

func build_preview():
	var d:Vector2=SIZE[chosen]
	var draft={"k":chosen,"stored":[]} if held<0 else find_id(held).duplicate()
	draft.finish=finish
	furniture(preview,draft,true)
	for child in cargo:
		var parent_item=find_id(held)
		var local:Vector2=(child.p-parent_item.p).rotated(deg_to_rad(Footprint.degrees(parent_item)))
		var model:=MeshInstance3D.new()
		model.mesh=designs.model(child.k,child.get("finish",0),child.get("lit",true))
		model.position=Vector3(local.x,Placement.TOP,local.y)
		model.scale=Vector3.ONE*Placement.factor(child)
		model.rotation.y=deg_to_rad(Footprint.degrees(child)-Footprint.degrees(parent_item))
		preview.add_child(model)
	for child in preview.get_children():
		if child is GeometryInstance3D:child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for sign_x in [-1,1]:
		for sign_z in [-1,1]:
			for shape in [Vector2(.19,.025),Vector2(.025,.19)]:
				var corner:=Vector3((d.x+.08-shape.x)*sign_x*.5,.045,(d.y+.08-shape.y)*sign_z*.5)
				box(preview,corner,Vector3(shape.x,.06,shape.y),MINT).material_override=ghost_mat
	# Front edge of the footprint, visible even when looking down.
	box(preview,Vector3(0,.048,d.y*.5+.042),Vector3(.18,.04,.055),GOLD)

func original_marker(enabled:bool):
	# Keep the reserved footprint visible when the preview moves away.
	var original=objects[held]
	original.visible=not enabled or not anchored
	for child in original.get_children():
		if child is MeshInstance3D:child.transparency=.67 if enabled else 0.
		elif child is Node3D:child.visible=not enabled

func cancel() -> void:
	invalidate_preview()
	candidate=[]
	tool=-1
	moving_rooms=0
	for id in moving_ids:
		if objects.has(id):objects[id].show()
	moving_ids.clear()
	auto_open=false
	outline.hide()
	if is_instance_valid(preview):
		preview.hide()
		preview.queue_free()
	preview=null
	for child in cargo:
		if objects.has(child.id):objects[child.id].show()
	cargo.clear()
	support=-1
	snap_hint=""
	if held>=0 and chosen>0 and objects.has(held):original_marker(false)
	anchored=false
	grab_offset=Vector2.ZERO
	table_id=-1
	snapped_room=false
	fine=0
	chosen=-1
	held=-1

func project_ground() -> Vector2:
	var d:Vector3=-g.eyes.global_basis.z
	var center:Vector3=g.eyes.global_position
	var len_max:=8. if chosen==0 else FURNITURE_REACH
	var t:=clampf((center.y-4.)/maxf(-d.y,.01),.5,len_max)
	return Vector2(center.x+d.x*t,center.z+d.z*t)

# Each rotation defines both a seat location and its direction towards the table.
func chair_position(table,rotation:int)->Vector2:
	return table.p-Vector2.DOWN.rotated(-rotation*PI*.5).round()

func align_chair(cycle:=false):
	if chosen!=CHAIR:return
	if table_id>=0 and not cycle:
		table_id=-1
		update_ghost()
		return
	var table=find_id(table_id)
	var best:=2.25
	if not table:
		for item in g.s.homes:
			if item.k!=TABLE:continue
			var distance:float=item.p.distance_to(aim)
			if distance<best:
				table=item
				best=distance
	if not table:
		g.note("把椅子移到圆桌附近，再按 X 对齐")
		return
	var selected:=-1
	var score:=INF
	for j in 4:
		var rotation:=(turn+j+1)%4
		var p:=chair_position(table,rotation)
		var plan:=pieces(CHAIR,p,rotation,held)
		if validate(plan,held if held>=0 else g.s.next,g.xy())!="":continue
		var distance:float=p.distance_to(aim)
		if cycle or distance<score:
			selected=rotation
			score=distance
			if cycle:break
	if selected<0:
		g.note("桌边没有空位，请让开一点或挪开家具")
		return
	if cycle and selected==turn:
		g.note("其他三侧没有空位")
		return
	if anchored:
		anchored=false
		original_marker(true)
	grab_offset=Vector2.ZERO
	table_id=table.id
	turn=selected
	fine=0
	update_ghost()
	g.tone(542.,.06)

func update_ghost(commit:=false) -> void:
	if tool>=0:
		update_tool()
		return
	if chosen<0:return
	var started:=Time.get_ticks_usec()
	aim=project_ground()
	var free_drag:=chosen>0 and free_place and held>=0
	if anchored and aim.distance_to(grab_origin)>(.002 if free_drag else .22):
		# Keep the grabbed point under the cursor even when the original
		# ray hit the top of a tall prop far above its floor footprint.
		if free_drag and not find_id(held).has("support"):grab_offset=find_id(held).p-grab_origin
		anchored=false
		if chosen!=0:original_marker(true)
	if free_drag and not anchored:
		var player_pos:Vector2=g.xy()
		aim=player_pos+(aim+grab_offset-player_pos).limit_length(FURNITURE_REACH)
	else:grab_offset=Vector2.ZERO
	var snap:=.5 if chosen==0 else .1
	if chosen==0 or not free_place:aim=aim.snapped(Vector2(snap,snap))
	if table_id>=0 and not find_id(table_id):table_id=-1
	if table_id>=0:
		aim=chair_position(find_id(table_id),turn)
	elif anchored:
		aim=find_id(held).p
	elif chosen==1 and not free_place:
		for room in g.s.homes:
			if room.k==0 and rect(room).has_point(aim):
				var extent:Vector2=Vector2(1.2,.8) if turn%2==0 else Vector2(.8,1.2)
				if fine:
					var half:=rect({"k":chosen,"p":Vector2.ZERO,"r":turn,"fine":fine}).size*.5
					extent=((Vector2.ONE*1.8-half)*10.).floor()*.1
				var lo:Vector2=room.p-extent
				var hi:Vector2=room.p+extent
				for face in 4:
					if wall_at(room,face,g.s.homes)==3:
						var dir:=side(room,face)
						lo+=dir.min(Vector2.ZERO)*2.
						hi+=dir.max(Vector2.ZERO)*2.
				aim=aim.clamp(lo,hi)
				break
	support=-1
	snap_hint=""
	if Placement.MINI.has(chosen):
		support=find_id(held).get("support",-1) if anchored else Placement.tabletop(self)
		if support>=0:snap_hint="桌面"
	if not free_place and not anchored and chosen in [2,4,5,6,10]:
		snap_hint=Placement.align(self)
	snapped_room=false
	if chosen==0 and not anchored:
		var best:=2.65
		for room in g.s.homes:
			if room.k!=0 or moving_ids.has(room.id):continue
			for dir in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
				var adj:Vector2=room.p+dir*4.
				var dist:=adj.distance_to(aim)
				if dist<best:
					var footprint:=Rect2(adj-Vector2(2,2),Vector2(4,4))
					if not LOT.encloses(footprint):continue
					var occupied_slot:=false
					for it in g.s.homes:
						if it.k==0 and not moving_ids.has(it.id) and rect(it).intersects(footprint):
							occupied_slot=true
							break
					if occupied_slot:continue
					best=dist
					snapped_room=true
					preview.set_meta("snap",adj)
		if snapped_room:aim=preview.get_meta("snap")
	var id:int=held if held>=0 else g.s.next
	var player:Vector2=g.xy()
	var key:=[chosen,held,id,aim,turn,fine,free_place,support,finish,player,snapped_room,g.s.taught]
	if base_index and (not is_same(base_index.plan,g.s.homes) or base_index.bounds.size()!=g.s.homes.size()):
		invalidate_preview()
	reused=not commit and pose_key==key
	if reused:return
	pose_key=[] if commit else key
	inspected_ids.clear()
	local_check=false
	auto_open=false
	if chosen>0 and not commit and cargo.is_empty():
		preview_furniture(id,player)
	else:
		# Always re-read live contents and door states at commit, even on a cache hit.
		candidate=pieces(chosen,aim,turn,held)
		if chosen>0:
			for item in candidate:
				if item.id==id:
					item.finish=finish
					Footprint.set_fine(item,fine)
					Placement.set_support(item,support)
			if not cargo.is_empty():Placement.carry(self,candidate)
		inspect_full(id,player)
	if chosen==0 and held<0 and snapped_room:
		for i in 4:
			if neighbor(candidate.back(),i,candidate) and wall_at(candidate.back(),i,candidate)==3:auto_open=true
	last_us=Time.get_ticks_usec()-started
	preview.position=Vector3(aim.x,4.017+Placement.TOP if support>=0 else 4.05,aim.y)
	preview.scale=Vector3.ONE*(Placement.MINI[chosen] if support>=0 else 1.)
	preview.rotation.y=deg_to_rad(turn*90+fine)
	var opacity:=.18 if moving_rooms>0 else (.53 if chosen>0 else .34)
	ghost_mat.albedo_color=Color(.13,1.,.79,opacity) if why=="" else Color(1.,.17,.13,.23 if moving_rooms>0 else .43)
	if chosen>0:
		for child in preview.get_children():
			if child is MeshInstance3D and child.material_override!=ghost_mat:child.material_overlay=null if why=="" else ghost_mat

func undo():
	replay(false)

func redo():
	replay(true)

func replay(forward:bool):
	if g.life.raid>=0.:
		g.note("潮鸣结束后可以编辑建筑")
		return
	if g.sea.state.afloat or g.sea.far_island():
		g.note("仅限双鳍岛住宅区")
		return
	var problem:String=history.step(self,forward)
	if problem!="":g.note(problem)

func place(join:=false) -> void:
	if chosen<0:return
	update_ghost(true)
	if join and chosen==0 and snapped_room:
		var id:int=held if held>=0 else g.s.next
		for room in candidate:
			if room.id!=id:continue
			for i in 4:
				var other=neighbor(room,i,candidate)
				if other and not moving_ids.has(other.id):
					var owner=room if room.id<other.id else other
					owner.links[maxi(room.id,other.id)]=3
		why=validate(candidate,id,g.xy())
	if why!="":
		g.note(why)
		return
	var changed_finish:=confirming_finish()
	var label:String=("放置" if held<0 else "移动")+NAMES[chosen]
	if anchored and held>=0 and turn*90+fine!=Footprint.degrees(find_id(held)):label="旋转"+NAMES[chosen]
	if moving_rooms>0:label=("旋转 %d 间舱" if anchored else "搬迁 %d 间舱")%moving_rooms
	if join and held<0:label="扩建并联通"
	if changed_finish:label=NAMES[chosen]+"换色"
	if not history.commit(self,candidate,label):
		if held>=0:cancel()
		g.note("没有可提交的变化")
		return
	var text:String="已连接 · Z 可调整共享墙" if snapped_room else NAMES[chosen]+"已就位"
	if auto_open:text="家具靠近门口，已自动联通"
	if moving_rooms>0:text=("已旋转 %d 间舱及舱内家具" if anchored else "已移动 %d 间舱及舱内家具")%moving_rooms
	if support>=0:text="已放上圆桌"
	if not cargo.is_empty():text="圆桌与桌上物品已一起移动"
	if changed_finish:text=NAMES[chosen]+"已换成"+FINISHES[finish]
	if join:text="已联通相邻居住舱"
	var repeat:bool=held<0 and g.s.kit[chosen]>0
	if not repeat:cancel()
	apply_changes()
	if repeat:
		table_id=-1
		update_ghost()
	g.changed(text)

func pack_problem(it:Dictionary)->String:
	if it.k==TABLE:
		for child in g.s.homes:
			if child.get("support",-1)==it.id:return "先移走桌上物品，或直接移动整张桌子"
	if it.k==TURRET and it.get("dents",0)>0:return "先用修补套件修复炮台，或直接移动"
	if not it.stored.is_empty():return "先取出里面的鱼，或直接移动"
	if it.k==0:
		if rect(it).grow(.3).has_point(g.xy()):return "请先走出舱门"
		for child in g.s.homes:
			if child.k!=0 and intersects_area(child,rect(it)):
				return "先收回舱内家具，或直接整舱移动"
		if it.scratched or it.has("claw") and not g.s.taught:return "先查看爪印并修补外墙"
	return ""

func pack(id:int):
	var it=find_id(id)
	if it==null:return
	var blocked:=pack_problem(it)
	if blocked!="":
		g.note(blocked)
		return
	var plan:Array=g.s.homes.duplicate(true)
	plan.erase(it)
	reconcile(plan)
	var err:=validate(plan,-1,g.xy())
	if err!="":
		g.note(err)
		return
	if not history.commit(self,plan,"收回"+NAMES[it.k]):return
	if held==id:cancel()
	apply_changes()
	g.changed("已收回 "+NAMES[it.k])

func near_face(room:Dictionary,index:int)->bool:
	var normal:=side(room,index)
	var offset:Vector2=g.xy()-room.p
	return absf(offset.dot(normal)-2.)<.43 and absf(offset.dot(normal.orthogonal()))<2.34

func change_wall(id:int,index:int,style:int) -> void:
	var plan:Array=g.s.homes.duplicate(true)
	for room in plan:
		if room.id!=id:continue
		if style!=3 and near_face(room,index):
			g.note("请离开门框后再改墙")
			return
		var other=neighbor(room,index,plan)
		if not other and broken(room,index):
			g.note("这面外墙已破损，请先用修补套件恢复")
			return
		if other==null and style==3:
			g.note("联通需要两间相邻的居住舱")
			return
		if style==wall_at(room,index,plan):
			g.note("这面已经是"+TOOLS[style])
			return
		if other:
			var owner=room if room.id<other.id else other
			var key:=maxi(room.id,other.id)
			owner.links[key]=style
			owner.opened.erase("pair%d"%key)
		else:
			room.walls[index]=style
			room.opened.erase("outer%d"%index)
	var err:=validate(plan,-1,g.xy())
	if err!="":
		g.note(err)
		return
	if not history.commit(self,plan,"改墙 · "+TOOLS[style]):return
	apply_changes()
	g.changed("已更新舱壁")

func focus(generous:=false):
	var a:Vector3=g.eyes.global_position
	var ray:=PhysicsRayQueryParameters3D.create(a,a-g.eyes.global_basis.z*5.,3,[g.body.get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	if hit and hit.collider.has_meta("serial"):
		return find_id(hit.collider.get_meta("serial"))
	# Only widen a near miss against bare ground. Walls and other furniture
	# keep priority, and the printer always uses the exact center ray.
	if generous and (not hit or hit.normal.y>.85) and g.eyes.global_basis.z.y>.08:
		for axis in [g.eyes.global_basis.x,g.eyes.global_basis.y]:
			for side in [-.036,.036]:
				ray.to=a+(-g.eyes.global_basis.z+axis*side)*3.2
				var edge:=get_world_3d().direct_space_state.intersect_ray(ray)
				if edge and edge.collider.has_meta("serial"):
					var near=find_id(edge.collider.get_meta("serial"))
					if near and near.k in [1,CHAIR]:return near
	if hit and absf(hit.position.y-4.)<.12:
		for item in g.s.homes:
			if item.k==0 and rect(item).has_point(Vector2(hit.position.x,hit.position.z)):return item
	return null


func box(parent,p:Vector3,size:Vector3,color:String,solid:=false):
	var node=g.decor.box(parent,p,size,color)
	if solid:
		var proxy:=CollisionShape3D.new()
		var shape:=BoxShape3D.new()
		shape.size=size
		proxy.shape=shape
		proxy.position=p
		parent.add_child(proxy)
	return node

func light(parent,p:Vector3,tone:String,power:float):
	var bulb:=OmniLight3D.new()
	bulb.position=p
	bulb.light_color=Color(tone)
	bulb.light_energy=power
	bulb.omni_range=3.95
	parent.add_child(bulb)

func solid_node(parent,id:int):
	var root:=StaticBody3D.new()
	root.collision_layer=3
	root.set_meta("serial",id)
	parent.add_child(root)
	return root

func cabin(node,it):
	box(node,Vector3(0,.005,0),Vector3(4.,.06,4.),"b57850").material_override=flooring
	box(node,Vector3(0,3.22,0),Vector3(3.99,.22,3.99),CREAM,true)
	box(node,Vector3(0,3.37,0),Vector3(3.76,.1,3.76),INK)
	box(node,Vector3(0,3.09,0),Vector3(1.4,.06,.46),GOLD)
	light(node,Vector3(0,2.25,0),"ffad62",1.74)

func build_wall(node,it,i:int,other,style:int):
	var wall=solid_node(node,it.id)
	wall.name="Wall%d"%i
	wall.set_meta("face",i)
	wall.rotation.y=i*PI*.5
	if other:wall.position=wall.basis.z*.06
	box(wall,Vector3(0,3.022,1.868),Vector3(4.,.139,.055),INK)
	box(wall,Vector3(0,2.937,1.867),Vector3(4.,.032,.046),WOOD)
	for s in [-1.,1.]:
		var width:=1.23 if style==1 else 2.
		var offset:float=s*(2.-width*.5)
		box(wall,Vector3(offset,.108,1.863),Vector3(width,.157,.051),"824631")
		box(wall,Vector3(offset,.204,1.86),Vector3(width,.037,.057),WOOD)
		box(wall,Vector3(s*1.832,1.566,1.868),Vector3(.098,2.727,.046),"bc805f")
	var cut:float=[0.,1.48,3.32][style]
	for sign_x in [-1,1]:
		var w:float=(4.-cut)*.5
		var x:float=(2.-w*.5)*sign_x
		box(wall,Vector3(x,1.55,1.94),Vector3(w,3.16,.118),CREAM,true)
		box(wall,Vector3(x,.78,2.005),Vector3(w,.092,.018),GOLD)
		box(wall,Vector3(1.87*sign_x,1.56,2.008),Vector3(.086,3.12,.022),INK)
		if cut:
			box(wall,Vector3(sign_x*cut*.5,1.52,1.94),Vector3(.074,3.,.17),INK)
	if cut:
		box(wall,Vector3(0,2.94,1.94),Vector3(cut,.43,.13),CREAM,true)
		box(wall,Vector3(0,2.72,1.94),Vector3(cut,.09,.16),INK)
	if style==2:
		wall.set_meta("window",true)
		box(wall,Vector3(0,.33,1.94),Vector3(cut,.66,.15),CREAM,true)
		box(wall,Vector3(0,.67,1.94),Vector3(cut,.095,.19),INK)
		var pane=box(wall,Vector3(0,1.68,1.94),Vector3(cut,2.,.025),INK,true)
		var mat:=StandardMaterial3D.new()
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color=Color(.5,.88,.97,.105)
		mat.roughness=.16
		pane.material_override=mat
	if style==1:
		slider(wall,it,i,other)
		box(wall,Vector3(0,2.89,2.02),Vector3(.82,.08,.025),MINT)
	wall.set_meta("style",style)
	wall.set_meta("neighbor",other.id if other else -1)
	return wall

# Only add cosmetic marks. Rebuilding the collision bodies during a raid
# would momentarily remove cover and reset turret tracking.
func scuff(node:Node3D,i:int):
	var wall:=node.get_node_or_null("Wall%d"%i)
	if not wall or wall.has_meta("scuffed"):return
	wall.set_meta("scuffed",true)
	var marks:=Node3D.new()
	marks.name="Scuffs"
	wall.add_child(marks)
	var center:=scratch_point(wall)
	for k in 3:
		var length:float=[.56,.71,.49][k]
		for layer in 2:
			var strip:=SurfaceTool.new()
			strip.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
			for j in 13:
				var t:=j/12.
				var x:float=(k-1)*.122+.21*t-.135+.033*sin(t*PI)+sin(j*3.1+k)*.004
				var y:float=(t-.5)*length+.025*(k-1)
				var width:float=(.026 if layer==0 else .016)*pow(sin(PI*t),.64)
				for side_x in [1.,-1.]:
					strip.set_normal(Vector3.BACK)
					strip.add_vertex(center+Vector3(x+width*side_x,y,layer*.002))
			var scratch:=MeshInstance3D.new()
			scratch.mesh=strip.commit()
			var mat:=StandardMaterial3D.new()
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			mat.albedo_color=Color("db9963" if layer==0 else "532f2c")
			scratch.material_override=mat
			scratch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			marks.add_child(scratch)

func scratch_point(wall)->Vector3:
	if wall.get_meta("window",false):return Vector3(.77,.37,2.024)
	return Vector3(1.19,1.42,2.015)

func furniture(n,it,ghost:=false):
	var d:Vector2=SIZE[it.k]
	var h:float=HEIGHT[it.k]
	if not ghost:
		var proxy:=CollisionShape3D.new()
		var shape:=BoxShape3D.new()
		shape.size=Vector3(d.x,h,d.y)
		proxy.shape=shape
		proxy.position.y=h*.5
		n.add_child(proxy)
		var shadow:=MeshInstance3D.new()
		var plane:=PlaneMesh.new()
		plane.size=d*1.32+Vector2(.145,.145)
		shadow.mesh=plane
		shadow.material_override=contact
		shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shadow.position.y=.023
		shadow.set_meta("contact",true)
		n.add_child(shadow)
	furniture_visuals(n,it,ghost)

func furniture_visuals(n,it,ghost:=false):
	if it.k==TURRET:
		preload("res://demo/sentry.gd").build(n,it)
		return
	if it.k==5:
		tank.build(self,n,it,ghost)
		return
	var lit:bool=it.get("lit",true)
	var model:=MeshInstance3D.new()
	model.mesh=designs.model(it.k,it.get("finish",0),lit)
	n.add_child(model)
	match it.k:
		2:
			# A row of five indicators shows how much room remains at a glance.
			for j in 5:
				var full:bool=it.stored.size()>j*6
				box(n,Vector3((j-2)*.061,.211,.338),Vector3(.045,.029,.012),MINT if full else INK)
		3:
			if lit and not ghost:
				var shade_mesh:=CylinderMesh.new()
				shade_mesh.top_radius=.131
				shade_mesh.bottom_radius=.2
				shade_mesh.height=.292
				shade_mesh.radial_segments=24
				g.decor.piece(n,shade_mesh,Vector3(0,1.59,0),CREAM).material_override=shade
				light(n,Vector3(0,1.44,0),"ffcc86",2.1)
		RACK:
			populate_rack(n,it)

func rack_slot(item)->int:
	var node:Node3D=objects[item.id]
	var start:=node.to_local(g.eyes.global_position)
	var ray:Vector3=node.global_basis.inverse()*-g.eyes.global_basis.z
	# Project the crosshair onto the shelf, accounting for the furniture rotation.
	var point:=start+ray*maxf(0.,(.07-start.z)/ray.z) if absf(ray.z)>.01 else start
	var slot:=2 if point.x<0. else 3
	if point.y>1.776:slot=5 if point.x<0. else 6
	elif point.y>1.176:slot=0 if point.x<0. else 1
	elif absf(point.x)<.216:slot=4
	var first:int=item.get("rack_page",0)*Furnishings.RACK_X.size()
	return first+slot if first+slot<g.school.FISH.size() else first

func rack_pages()->int:
	return ceili(float(g.school.FISH.size())/Furnishings.RACK_X.size())

func cycle_rack(item):
	item.rack_page=(item.get("rack_page",0)+1)%rack_pages()
	refresh_racks()
	g.tone(576.,.055)
	g.save_game()

func populate_rack(n:Node3D,item):
	var display:=Node3D.new()
	display.name="Trophies"
	n.add_child(display)
	for i in Furnishings.RACK_X.size():
		var k:int=i+item.get("rack_page",0)*Furnishings.RACK_X.size()
		if k>=g.s.best.size():continue
		var cm:float=g.s.best[k]
		var x:float=Furnishings.RACK_X[i]
		var y:=Furnishings.rack_base(i)
		var label:=Label3D.new()
		label.text="%.1f cm"%cm if cm>0. else "—"
		label.font=g.font
		label.font_size=42
		label.pixel_size=.00105
		label.modulate=Color("ffde93" if cm>0. else "82a3ab")
		label.outline_size=0
		label.position=Vector3(x,y+.039,.196)
		display.add_child(label)
		if cm<=0.:continue
		var fish:MeshInstance3D=g.school.model(k)
		fish.position=Vector3(x-.022,y+.266,0)
		fish.scale=Vector3.ONE*(.80 if i<2 else (.64 if i>=5 else .51))
		if k in [8,9,14,15]:fish.scale=Vector3.ONE*(.59 if i<2 else .49)
		fish.set_instance_shader_parameter("gilded",g.s.gold_count.get(k,0)>0)
		display.add_child(fish)

func refresh_racks():
	for item in g.s.homes:
		if item.k!=RACK or not objects.has(item.id):continue
		var n:Node3D=objects[item.id]
		var old:=n.get_node("Trophies")
		n.remove_child(old)
		old.queue_free()
		populate_rack(n,item)

# Keep a cold rebuild for startup, save restores and comparison tests.
func render_all():
	apply_changes(true)

func apply_changes(full:=false):
	invalidate_preview()
	g.sensor=0.
	g.door_hint=null
	g.target_item=null
	syncer.apply(self,full)

func refresh_furniture(item):
	syncer.refresh(self,item)

func swim(t:float):
	tank.animate(t)
	for row in tank_fish:
		var phase:float=t*(.64+row[1]*.048)+row[1]*1.9
		if row[2]==8:phase=phase*.35
		if row[2]==9:phase=phase*.63+.17*sin(t*2.2)
		if row[2]==14:phase=phase*.17
		if row[2]==15:phase=phase*.59+.19*sin(t*2.2)
		if row[2]==16:phase*=.58
		if row[2]==17:phase=phase*1.42+.16*sin(t*2.3)
		if row[2]==18:
			phase=t*TAU/5.58
			phase=phase-.28*sin(phase*3.)+row[1]*1.9
		if row[2]==19:phase=phase*.68+.2*sin(t*1.8)
		var body:MeshInstance3D=row[0]
		# Leave turning room near the end panes, especially for longer specimens.
		var z_width:=.145
		body.rotation.y=atan2(z_width*cos(phase),.422*sin(phase))
		var reach:float=body.scale.x*(.43*absf(sin(body.rotation.y))+.105*absf(cos(body.rotation.y)))
		var turn_room:=clampf(.28-reach,.038,z_width)
		body.position=Vector3(cos(phase)*.422,.864+row[1]*.116+.029*sin(phase*3),sin(phase)*turn_room)
		if row[2]==8:row[0].position.y+=.032*sin(t*2.35)
		if row[2]==14:row[0].position.y=.816+.076*maxf(0.,sin(t*2.24+row[1]*.64))
		if row[2]==16:
			row[0].position.y=.867+.017*sin(phase*4.)
			row[0].rotation.z=.34*maxf(0.,sin(phase*4.))
		row[0].set_instance_shader_parameter("beat",t*5.6+row[1]*1.6)


# The two leaves slide into pockets inside the fixed side panels.
func slider(frame,room:Dictionary,i:int,near):
	var key:="pair%d"%near.id if near else "outer%d"%i
	var open:bool=room.opened.get(key,false)
	var rail:=Node3D.new()
	frame.add_child(rail)
	rail.position=Vector3(0,0,1.94)
	var block:=CollisionShape3D.new()
	var slab:=BoxShape3D.new()
	slab.size=Vector3(1.46,2.69,.08)
	block.shape=slab
	block.position=Vector3(0,1.36,1.94)
	block.disabled=open
	frame.add_child(block)
	var leaves:=[]
	for s in [-1,1]:
		var leaf:=Node3D.new()
		rail.add_child(leaf)
		leaf.position.x=s*(1.116 if open else .37)
		box(leaf,Vector3(0,1.36,0),Vector3(.74,2.66,.048),INK)
		box(leaf,Vector3(.022*s,1.37,0),Vector3(.648,2.51,.062),"c3d0cb")
		box(leaf,Vector3(.022*s,1.81,0),Vector3(.658,.57,.076),"254957")
		box(leaf,Vector3(.022*s,1.47,0),Vector3(.661,.056,.077),GOLD)
		box(leaf,Vector3(-.29*s,1.17,0),Vector3(.042,.34,.079),MINT)
		for y in [.28,.35,.42]:box(leaf,Vector3(.1*s,y,0),Vector3(.32,.026,.076),INK)
		leaves.append(leaf)
	doors.append({"id":room.id,"face":i,"key":key,"rail":rail,"block":block,"leaves":leaves,"open":open,"countdown":AUTO_CLOSE,"shared":near!=null,"slide":1. if open else 0.})

func aim_door():
	var best= null
	var distance:=3.6
	var a:Vector3=g.eyes.global_position
	var dir:Vector3=-g.eyes.global_basis.z
	var hit:=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,a+dir*distance,3,[g.body.get_rid()]))
	if hit:distance=a.distance_to(hit.position)+.13
	for d in doors:
		var origin:Vector3=d.rail.to_local(a)
		var ray:Vector3=d.rail.global_basis.inverse()*dir
		if absf(ray.z)<.01:continue
		var t:float=-origin.z/ray.z
		if t<(-.38 if d.open and occupied(d) else 0.) or t>distance:continue
		var p:=origin+t*ray
		if absf(p.x)<.846 and p.y>.0 and p.y<2.85:
			best=d
			distance=t
	return best

func occupied(d:Dictionary)->bool:
	var local:Vector3=d.rail.to_local(g.body.global_position)
	return absf(local.z)<.49 and absf(local.x)<1.08 and local.y<2.76

func toggle_door(d:Dictionary):
	if d.open and occupied(d):
		g.note("请先离开门口")
		return
	d.open=not d.open
	d.countdown=AUTO_CLOSE
	find_id(d.id).opened[d.key]=d.open
	g.tone(342 if d.open else 244,.21)
	g.save_game()

func slide(delta:float):
	for d in doors:
		if d.open:
			if occupied(d):d.countdown=AUTO_CLOSE
			elif d.slide>=1.:
				d.countdown-=delta
				if d.countdown<=0.:toggle_door(d)
		elif d.slide>0. and occupied(d):
			toggle_door(d)
		var end:=1. if d.open else 0.
		if d.slide==end:continue
		d.slide=move_toward(d.slide,end,delta*2.9)
		var gap:=smoothstep(0.,1.,d.slide)
		d.leaves[0].position.x=-.37-.746*gap
		d.leaves[1].position.x=.37+.746*gap
		d.block.disabled=gap>.82

# Project the ray through empty partitions too. A solid hit caps the distance so
# the printer cannot edit behind a window, a cabinet or another wall.
func surface()->Dictionary:
	var eye:Vector3=g.eyes.global_position
	var dir:Vector3=-g.eyes.global_basis.z
	var ray:=PhysicsRayQueryParameters3D.create(eye,eye+dir*5.,3,[g.body.get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	var best:={}
	var distance:=5.
	if hit:
		distance=eye.distance_to(hit.position)
		if hit.collider.has_meta("face"):
			best={"room":find_id(hit.collider.get_meta("serial")),"face":hit.collider.get_meta("face")}
	for room in g.s.homes:
		if room.k!=0:continue
		for i in 4:
			var n:=side(room,i)
			var d:=Vector3(n.x,0,n.y)
			var cosine:=dir.dot(d)
			if absf(cosine)<.01:continue
			var center:=Vector3(room.p.x,4.,room.p.y)+d*2.
			var t:float=(center-eye).dot(d)/cosine
			if t<.03 or t>=distance:continue
			var delta:=eye+dir*t-center
			if delta.y<0. or delta.y>3.12 or absf(delta.x*n.y-delta.z*n.x)>2.:continue
			if wall_at(room,i,g.s.homes)!=3 and not opening(room,i):continue
			distance=t
			best={"room":room,"face":i}
	return best

func opening(room,i:int)->bool:
	for door in doors:
		if door.id==room.id and door.face==i:return door.open
	return false

# Preserve the designed wall (including windows and doors) beneath damage.
# Editing or undoing the layout never clears the simulation's wear data.
func broken(room,i:int)->bool:
	return room.get("wear",{}).get(i,0)>=Rules.WALL_HP

func weakest(room)->int:
	var worst:=-1
	for i in room.get("wear",{}):
		if worst<0 or room.wear[i]>room.wear[worst]:worst=i
	return worst

func condition(it,face:=-1)->String:
	if it.k==TURRET:return "炮台耐久  %d / %d"%[Rules.TOWER_HP-loss(it),Rules.TOWER_HP]
	if face<0:face=weakest(it)
	var damage:int=it.get("wear",{}).get(face,0)
	if damage>=Rules.WALL_HP:return "外墙已破  0 / %d    ·    结构受损"%Rules.WALL_HP
	return "舱壁耐久  %d / %d"%[Rules.WALL_HP-damage,Rules.WALL_HP]

func loss(it)->int:
	if it.k==TURRET:return it.get("dents",0)*Rules.DAMAGE
	var total:=0
	for value in it.get("wear",{}).values():total+=value
	return total

func repair(it,face:=-1):
	if not it or it.k not in [0,TURRET] or g.life.raid>=0.:return
	if it.k==0 and face<0:face=weakest(it)
	if loss(it)==0 or (it.k==0 and not it.wear.has(face)):
		g.note("状态完好，无需修补")
		return
	if g.s.patches<=0:
		g.note("修补套件已用完，补给站可以领取或购买")
		return
	if it.k==0:
		var rebuild:=broken(it,face) and not neighbor(it,face,g.s.homes)
		if rebuild and near_face(it,face):
			g.note("请先离开缺口，再修复外墙")
			return
		var amount=it.wear[face]
		it.wear.erase(face)
		if rebuild:
			var reason:=validate(g.s.homes,-1,g.xy())
			if reason!="":
				it.wear[face]=amount
				g.note(reason)
				return
		it.scratched=not it.wear.is_empty()
		if not it.scratched:it.erase("wear")
		apply_changes()
	else:
		it.dents=0
		refresh_furniture(it)
	g.s.patches-=1
	g.changed(("舱壁" if it.k==0 else "炮台")+"已修复    ·    剩余 %d 份套件"%g.s.patches)

func begin_tool(style:int):
	cancel()
	if g.life.raid>=0. or not g.s.issued:return
	tool=style
	draw_style()
	g.message_timer=0.
	update_tool()

func trace_box(x:float,y:float,w:float,h:float,fill:=false):
	var line=box(tracing,Vector3(x,y,0),Vector3(w,h,.005 if fill else .012),MINT)
	line.material_override=wash if fill else mark_mat
	line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func draw_style():
	for line in tracing.get_children():
		tracing.remove_child(line)
		line.queue_free()
	trace_box(0,0,.98,.98,true)
	match tool:
		1,2:
			var w:=.20 if tool==1 else .44
			var top:=.39
			var base:=-.49 if tool==1 else -.29
			for sign_x in [-1,1]:trace_box(sign_x*w,(base+top)*.5,.006,top-base)
			for y in [top,base]:trace_box(0,y,w*2.,.008)
			if tool==1:
				trace_box(0,-.05,.004,.88)
				for x in [-.026,.026]:trace_box(x,-.09,.009,.12)
			else:
				for x in [-.16,-.10,.10,.16]:trace_box(x,.05,.006,.11)
		0,3,REPAIR:
			for x in [-1.,1.]:
				for y in [-1.,1.]:
					trace_box(x*.19,y*.145,.008,.09)
					trace_box(x*.154,y*.19,.08,.009)
			if tool==3:
				for x in [-1.,1.]:
					for y in [-1.,1.]:
						trace_box(.108*x,y*.024,.06,.009)
						tracing.get_child(-1).rotation.z=-x*y*.74

func update_tool():
	outline.hide()
	var face:=surface()
	var it=face.room if face else (focus() if tool==REPAIR else null)
	var index:int=face.get("face",-1)
	why="对准受损的居住舱或炮台" if tool==REPAIR else "对准舱壁或联通处"
	if not it or it.k not in [0,TURRET]:return
	var valid:=true
	if tool==REPAIR:
		why=condition(it,index)
		if loss(it)==0 or (it.k==0 and index>=0 and not it.get("wear",{}).has(index)):why+="    ·    无需修补";valid=false
		elif g.s.patches<=0:why+="    ·    套件不足";valid=false
		else:why+="    ·    左键修补  ×1"
	else:
		var shared:bool=neighbor(it,face.face,g.s.homes)!=null
		var current:=wall_at(it,face.face,g.s.homes)
		var name_text:String="缺口" if current==3 and not shared else TOOLS[current]
		why=condition(it,index)+"    ·    "+name_text+"  →  "+TOOLS[tool]
		if not shared and broken(it,index):why="外墙已破    ·    Z 选择修补套件";valid=false
		elif tool==3 and not shared:why="联通需要两间相邻的居住舱";valid=false
		elif tool==current:why=condition(it,index)+"    ·    已是"+name_text;valid=false
	mark_mat.albedo_color=Color(MINT if valid else GOLD)
	wash.albedo_color=Color("4ae4c128" if valid else "ffae4824")
	if it.k==TURRET:
		outline.rotation.y=g.eyes.rotation.y
		outline.position=Vector3(it.p.x,4.84,it.p.y)+outline.basis.z.normalized()*.64
		outline.scale=Vector3(1.33,1.62,1.)
	elif face and face.room.id==it.id:
		var n:=side(it,face.face)
		var offset:=2.11 if n.dot(g.xy()-it.p)>2. else 1.81
		outline.position=Vector3(it.p.x+n.x*offset,5.57,it.p.y+n.y*offset)
		outline.rotation.y=atan2(n.x,n.y)
		outline.scale=Vector3(3.73,2.96,1.)
	else:return
	outline.show()

func apply_tool():
	if tool<0 or g.life.raid>=0.:return
	if tool==REPAIR:
		var target:=surface()
		if target:repair(target.room,target.face)
		else:repair(focus())
	else:
		var face:=surface()
		if not face.is_empty():change_wall(face.room.id,face.face,tool)

# Only the connected living area containing the selected bed needs sealing.
func unsafe(p:Vector2)->bool:
	var queue:=[]
	for it in g.s.homes:
		if it.k==0 and rect(it).has_point(p):queue.append(it)
	var seen:={}
	while not queue.is_empty():
		var room=queue.pop_back()
		if seen.has(room.id):continue
		seen[room.id]=true
		for i in 4:
			var style:=wall_at(room,i,g.s.homes)
			if style not in [1,3]:continue
			var other=neighbor(room,i,g.s.homes)
			if other:queue.append(other)
			elif style==3:return true
	return false

func hit_wall(room,i:int,damage:int)->bool:
	if damage<=0 or not find_id(room.id) or neighbor(room,i,g.s.homes) or partition(room,i,null)==3:return false
	var wear:Dictionary=room.get("wear",{})
	wear[i]=mini(Rules.WALL_HP,wear.get(i,0)+damage)
	room.wear=wear
	g.life.routes.planner.wear_version+=1
	room.scratched=true
	if not broken(room,i):
		scuff(objects[room.id],i)
		return true
	room.opened.erase("outer%d"%i)
	fracture(room,i)
	var lost:=0
	for amount in wear.values():
		if amount>=Rules.WALL_HP:lost+=1
	if lost>=COLLAPSE_FACES:
		destroy_room(room)
	else:
		apply_changes()
		g.note("舱壁破裂   ·   再破一面将坍塌")
		g.tone(86.,.32)
	return true

func fracture(room,i:int):
	var normal:=side(room,i)
	var n:=Vector3(normal.x,0.,normal.y)
	var axis:=n.cross(Vector3.UP)
	var center:=Vector3(room.p.x,4.08,room.p.y)+n*1.94
	for j in 16:
		var x:float=j%4-1.5+.3*sin(j*7.7)
		var start:=center+axis*(x*.88)+Vector3.UP*(.38+floorf(j/4.)*.71+.26*cos(j*2.35))
		var chip=box(self,start,Vector3(.27+.13*cos(j),.21,.075),[CREAM,INK,GOLD,CREAM][j%4])
		chip.rotation=Vector3(sin(j*5.3),atan2(n.x,n.z),j*2.21)
		var end:=center+axis*(x*1.13)+n*sin(j*4.5)*1.15
		var duration:=.32+.10*floorf(j/4.)
		var tween:Tween=chip.create_tween()
		tween.set_parallel()
		tween.tween_property(chip,"position",end,duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(chip,"rotation:x",j*1.73,duration)
		tween.tween_property(chip,"scale",Vector3.ZERO,.22).set_delay(duration)
		tween.chain().tween_callback(chip.queue_free)

func destroy_room(room):
	cancel()
	history.clear()
	var footprint:=rect(room)
	var survivors:=[]
	var amount:=0
	var fallen_tables:={}
	for it in g.s.homes:
		if it.k==TABLE and intersects_area(it,footprint):fallen_tables[it.id]=true
	for it in g.s.homes:
		if it.id==room.id:continue
		if it.k!=0 and (intersects_area(it,footprint) or fallen_tables.has(it.get("support",-1))):
			g.s.drops.append({"k":it.k,"p":it.p})
			add_drop(g.s.drops.back())
			amount+=1
			continue
		if it.k==0:
			for i in 4:
				if it.p+side(it,i)*4.!=room.p:continue
				# A shared opening survives as an exterior breach, even on reload.
				it.walls[i]=wall_at(it,i,g.s.homes)
				it.opened.erase("outer%d"%i)
		survivors.append(it)
	g.s.homes=survivors
	reconcile(survivors)
	apply_changes()
	g.note("居住舱损毁   ·   %d 个家具模块落地，容器内物品已遗失"%amount)
	g.tone(62,.45)

func render_drops():
	for old in salvage.get_children():
		salvage.remove_child(old)
		old.queue_free()
	for drop in g.s.drops:add_drop(drop)

func add_drop(drop):
	var pack_node:=Node3D.new()
	salvage.add_child(pack_node)
	pack_node.position=Vector3(drop.p.x,4.15,drop.p.y)
	box(pack_node,Vector3.ZERO,Vector3(.42,.21,.31),INK)
	box(pack_node,Vector3.UP*.108,Vector3(.42,.042,.31),CREAM)
	for x in [-.14,.14]:
		box(pack_node,Vector3(x,0,0),Vector3(.046,.27,.325),GOLD)
	box(pack_node,Vector3.UP*.135,Vector3(.12,.018,.058),MINT)
	box(pack_node,Vector3.UP*.43,Vector3(.11,.11,.11),MINT).rotation.z=PI*.25

func collect_drops():
	if g.s.drops.is_empty():return
	var picked:=false
	# Salvage children follow the saved drop order. Remove from the end
	# so earlier indices stay valid even for stacked identical modules.
	for i in range(g.s.drops.size()-1,-1,-1):
		var drop=g.s.drops[i]
		if g.xy().distance_to(drop.p)>1.32:continue
		var ray:=PhysicsRayQueryParameters3D.create(g.eyes.global_position,Vector3(drop.p.x,4.22,drop.p.y),3,[g.body.get_rid()])
		if get_world_3d().direct_space_state.intersect_ray(ray):continue
		g.s.drops.remove_at(i)
		syncer.detach(salvage.get_child(i))
		g.s.kit[drop.k]+=1
		g.receipts.gain("kit"+str(drop.k),NAMES[drop.k]+"模块")
		picked=true
	if picked:g.save_game()

func mark_exterior():
	var best:=INF
	var selected
	var index:=0
	for room in g.s.homes:
		if room.k!=0:continue
		for i in 4:
			if neighbor(room,i,g.s.homes) or broken(room,i) or room.walls[i]==3:continue
			var n:=side(room,i)
			var d:float=(room.p+n*3.).distance_to(g.land.PORT)
			if room.walls[i]==2:d+=10.
			if d<best:
				selected=room
				index=i
				best=d
	if selected:
		if not g.s.taught:selected.claw=index
		hit_wall(selected,index,5)

func claw_mark()->Dictionary:
	for room in g.s.homes:
		if not room.has("claw"):continue
		var i:int=room.claw
		if neighbor(room,i,g.s.homes):continue
		var wall=objects[room.id].get_node_or_null("Wall%d"%i)
		if not wall:continue
		return {"point":wall.to_global(scratch_point(wall)+Vector3.BACK*.035),"normal":wall.global_basis.z,"wall":wall}
	return {}

var observing_mark:=false

func inspect_claws():
	if g.s.taught or g.day()==1 or g.s.claim!=g.day() or g.school.state or g.hands.consuming or g.seat.active or tool>=0 or chosen>=0:return
	var mark:=claw_mark()
	if mark.is_empty():return
	var to:Vector3=mark.point-g.eyes.global_position
	if to.length()>3.6 or to.dot(mark.normal)>-.18 or -g.eyes.global_basis.z.dot(to.normalized())<.80:
		observing_mark=false
		return
	if observing_mark:return
	var ray:=PhysicsRayQueryParameters3D.create(g.eyes.global_position,mark.point,3,[g.body.get_rid()])
	if get_world_3d().direct_space_state.intersect_ray(ray):return
	observing_mark=true
	g.dialogue.start(mark.wall,{"name":"居住舱外墙","mark":mark.point,"normal":mark.normal,"start":"claw",
		"pages":{"claw":["（房间外墙上有几个爪印）",[["……","observed"]]]}})
