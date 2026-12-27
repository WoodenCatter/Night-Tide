extends RefCounted

const Placement=preload("res://demo/placement.gd")
const Footprint=preload("res://demo/footprint.gd")

# A gesture is one command, even when it changes many stable IDs. Only the
# structural fields of surviving objects belong to the editor. Contents,
# combat damage, switches and live door timers stay with the simulation.
const LIMIT:=64
class Command:
	var label:String
	var before:={}
	var after:={}
	# Placement / packing adds or removes exactly one empty module. Neighbours
	# whose shared walls change are ordinary entries in before and after.
	var part:={}
	var slot:=-1
	var direction:=0 # +1 creates a module in the world; -1 returns it

var past:Array[Command]=[]
var future:Array[Command]=[]

func clear():
	past.clear()
	future.clear()

func same_pose(a:Dictionary,b:Dictionary)->bool:
	if a.k!=b.k or a.p!=b.p or Footprint.degrees(a)!=Footprint.degrees(b):return false
	if a.k==0:return a.walls==b.walls and a.get("links",{})==b.get("links",{})
	return a.get("finish",0)==b.get("finish",0) and a.get("support",-1)==b.get("support",-1)

func pose(it:Dictionary)->Dictionary:
	var data:={"k":it.k,"p":it.p,"r":it.r}
	if it.k==0:
		data.walls=it.walls.duplicate()
		data.links=it.get("links",{}).duplicate()
	else:
		data.finish=it.get("finish",0)
		Footprint.set_fine(data,it.get("fine",0))
		Placement.set_support(data,it.get("support",-1))
	return data

# Called only after the editor has validated the proposed layout.
func commit(home,plan:Array,label:String)->bool:
	var s=home.g.s
	var cmd:=Command.new()
	cmd.label=label
	var old:={}
	for i in s.homes.size():old[s.homes[i].id]=i
	for i in plan.size():
		var item=plan[i]
		if not old.has(item.id):
			if cmd.direction!=0 or item.id!=s.next or s.kit[item.k]<1:return false
			cmd.part=item.duplicate(true)
			cmd.slot=i
			cmd.direction=1
			continue
		var prior=s.homes[old[item.id]]
		old.erase(item.id)
		if same_pose(prior,item):continue
		cmd.before[item.id]=pose(prior)
		cmd.after[item.id]=pose(item)
	if not old.is_empty():
		if old.size()!=1 or cmd.direction!=0:return false
		cmd.slot=old.values()[0]
		cmd.part=s.homes[cmd.slot].duplicate(true)
		cmd.direction=-1
	if cmd.direction==0 and cmd.before.is_empty():return false
	if cmd.direction!=0:s.kit[cmd.part.k]-=cmd.direction
	if cmd.direction>0:s.next+=1
	s.homes=plan
	past.append(cmd)
	if past.size()>LIMIT:past.pop_front()
	future.clear()
	return true

func restore_pose(item:Dictionary,target:Dictionary):
	item.p=target.p
	item.r=target.r
	if item.k!=0:
		item.finish=target.finish
		Footprint.set_fine(item,target.get("fine",0))
		Placement.set_support(item,target.get("support",-1))
		return
	# Only invalidate changed door identities. Unrelated doors may have been
	# opened since the original edit and must keep their live state.
	for side in 4:
		if item.walls[side]!=target.walls[side]:item.opened.erase("outer%d"%side)
	for id in item.links:
		if item.links[id]!=target.links.get(id,-1):item.opened.erase("pair%d"%id)
	item.walls=target.walls.duplicate()
	item.links=target.links.duplicate()

func step(home,forward:bool)->String:
	var source:=future if forward else past
	var dest:=past if forward else future
	if source.is_empty():return "没有可重做的建造操作" if forward else "没有可撤销的建造操作"
	var cmd:Command=source.back()
	var expected:=cmd.before if forward else cmd.after
	var target:=cmd.after if forward else cmd.before
	var change:=cmd.direction if forward else -cmd.direction
	var s=home.g.s
	var player:Vector2=home.g.xy()
	# Copy the list of references and detach only records being edited.
	# Untouched inventories can be large, and validation only reads them.
	var plan:Array=s.homes.duplicate()
	var items:={}
	for i in plan.size():
		if target.has(plan[i].id):
			plan[i]=plan[i].duplicate()
			if plan[i].k==0:plan[i].opened=plan[i].opened.duplicate()
		items[plan[i].id]=plan[i]
	var mismatch:="建筑状态已改变，无法执行这一步"
	var removed:={}
	var relocated:={}
	if change>0:
		if items.has(cmd.part.id):return mismatch
		if s.kit[cmd.part.k]<1:return "缺少"+home.NAMES[cmd.part.k]+"模块"
		plan.insert(mini(cmd.slot,plan.size()),cmd.part.duplicate(true))
		relocated[cmd.part.id]=true
	elif change<0:
		if not items.has(cmd.part.id):return mismatch
		removed=items[cmd.part.id]
		if not same_pose(removed,cmd.part):return mismatch
		var blocked:String=home.pack_problem(removed)
		if blocked!="":return blocked
		plan.erase(removed)
	for id in target:
		if not items.has(id) or not same_pose(items[id],expected[id]):return mismatch
		var item=items[id]
		if item.p!=target[id].p or item.get("support",-1)!=target[id].get("support",-1) or Footprint.degrees(item)!=Footprint.degrees(target[id]):
			if item.k==0 and home.rect(item).grow(.3).has_point(player):return "请先走出舱门"
			relocated[id]=true
		restore_pose(item,target[id])
	for item in plan:
		if item.k!=0 or not target.has(item.id) or relocated.has(item.id):continue
		for side in 4:
			var style:int=home.wall_at(item,side,plan)
			if style==3 or style==home.wall_at(home.find_id(item.id),side,s.homes):continue
			if home.near_face(item,side):return "请离开门框后再改墙"
	# Validate against the player and the replayed transforms, never against
	# whichever unrelated object the printer currently previews.
	var error:String=home.LayoutIndex.new(home,plan).validate(-1,player,relocated)
	if error!="":return error
	# No live state or stack is changed before every check has succeeded.
	home.cancel()
	if change<0:cmd.part=removed.duplicate(true)
	if change!=0:s.kit[cmd.part.k]-=change
	s.homes=plan
	source.pop_back()
	dest.append(cmd)
	home.apply_changes()
	home.g.changed(("已重做 · " if forward else "已撤销 · ")+cmd.label)
	return ""
