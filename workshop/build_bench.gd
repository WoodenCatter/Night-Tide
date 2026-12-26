extends SceneTree

# Use the real preview path, replacing only the camera ray and the player.
# This script also runs unchanged on the initial bdae3e9 revision.
class BenchHome extends "res://demo/home.gd":
	var target:=Vector2.ZERO
	func project_ground()->Vector2:
		return target

class Player:
	var s:={"homes":[],"next":1,"taught":true}
	var pos:=Vector2(10,14)
	func xy()->Vector2:
		return pos

var h:=BenchHome.new()
var samples:=21
var errors:=0

func fixture(count:int):
	var plan:=[]
	for i in count:
		var center:=Vector2(-20+4*(i%6),-12+4*floori(i/6.))
		for offset in [Vector2.ZERO,Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
			plan.append({"id":plan.size()+1,"p":center+offset,"k":0 if offset==Vector2.ZERO else 3,
				"r":0,"walls":[1,2,0,2],"stored":[],"scratched":false})
	h.reconcile(plan)
	h.g.s.homes=plan
	h.g.s.next=plan.size()+1

func measure(count:int,kind:int,stationary:bool):
	h.chosen=kind
	h.candidate=[]
	if h.has_method("invalidate_preview"):h.call("invalidate_preview")
	var times:Array[int]=[]
	for i in range(-3,samples):
		var alternate:=not stationary and i%2!=0
		# Furniture inside an occupied cabin. The extra room snaps to the
		# right end of row one or the bottom of column one.
		h.target=Vector2(-20,-11.8 if alternate else -12.)
		if kind==0:
			h.target=Vector2(-20,-12+4*ceili(count/6.)) if alternate else Vector2(-20+4*mini(count,6),-12)
		var t:=Time.get_ticks_usec()
		h.update_ghost()
		var elapsed:=Time.get_ticks_usec()-t
		if h.why!="" or h.candidate.size()!=count*5+1 or h.candidate.back().p!=h.aim or h.candidate.back().k!=kind or (kind==0 and not h.snapped_room):
			printerr("INVALID FIXTURE ",count," ",h.why)
			errors+=1
			return
		if i>=0:times.append(elapsed)
	times.sort()
	print("BENCH rooms=%d items=%d kind=%s pose=%s n=%d p50_us=%d p95_us=%d"%[
		count,count*5,"room" if kind==0 else "lamp","fixed" if stationary else "move",
		samples,times[floori(samples*.5)],times[ceili(samples*.95)-1]])

func _initialize():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--samples="):samples=clampi(arg.get_slice("=",1).to_int(),1,1001)
	h.g=Player.new()
	h.preview=Node3D.new()
	h.add_child(h.preview)
	h.add_child(h.tracing)
	h.add_child(h.salvage)
	for count in [1,6,16,30]:
		fixture(count)
		measure(count,3,false)
		measure(count,0,false)
		measure(count,3,true)
	h.free()
	print("TEST ERRORS ",errors)
	quit(1 if errors else 0)
