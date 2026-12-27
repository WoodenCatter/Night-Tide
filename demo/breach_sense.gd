extends RefCounted

# A witness points nearby swimmers to one specific breach. Listeners
# remember the location but cannot relay the same call across the island.
const REACH:=9.
const SCENT:=5.9
const MEMORY:=10.
var calls:={}
const DURATION:=2.4
var reports:=0
var answers:=0
var cry:AudioStreamWAV
var now:=0.

func reset():
	calls.clear()
	reports=0
	answers=0
	now=0.

# One short raspy call, pitched up for a single acknowledgment. Keep the
# sound at the location where the call went out, even as the pack moves.
func voice(life,at:Vector2,reply:bool):
	if not life or life.g.mute or at.distance_squared_to(life.g.xy())>24.*24.:return
	if not cry:
		cry=AudioStreamWAV.new()
		cry.mix_rate=22050
		cry.format=AudioStreamWAV.FORMAT_16_BITS
		var rng:=RandomNumberGenerator.new()
		rng.seed=8017
		var samples:=PackedByteArray()
		var count:=8600
		samples.resize(count*2)
		var phase:=0.
		for i in count:
			var u:=float(i)/count
			phase+=TAU*(310.-166.*u+25.*sin(u*16.))/cry.mix_rate
			var throat:=sin(phase)+.42*sin(phase*2.06)+.16*rng.randf_range(-1.,1.)
			var envelope:=smoothstep(0.,.06,u)*(1.-smoothstep(.53,1.,u))*(.72+.28*sin(87.*u))
			samples.encode_s16(2*i,int(throat*envelope*11200.))
		cry.data=samples
	var sound:=AudioStreamPlayer3D.new()
	sound.stream=cry
	sound.pitch_scale=1.45 if reply else 1.
	sound.volume_db=-4. if reply else 0.
	sound.unit_size=6.
	sound.max_distance=24.
	life.add_child(sound)
	sound.global_position=life.shore_position(at,.96)
	sound.finished.connect(sound.queue_free)
	sound.play()

func tick(paths,dt:float,life=null):
	now+=dt
	for entry in calls.keys():
		var call=calls[entry]
		if call.until<=now or not paths.exits.has(entry):
			calls.erase(entry)
			continue
		if call.reply_at<=now and not call.answered:
			var listener=call.listener
			if not is_instance_valid(listener.node) or listener.node.is_queued_for_deletion() or listener.leaving:
				call.reply_at=INF
				call.listener=null
				continue
			call.answered=true
			call.reply=listener.p
			call.listener=null
			answers+=1
			voice(life,call.reply,true)

func detect(f,paths,occupied:Dictionary,life=null)->Vector2:
	var remembered:Vector2=f.entry
	if f.entry_until>f.age and paths.exits.has(remembered) and occupied.has(paths.exits[remembered].room):
		return remembered
	f.entry=Vector2.INF
	var best:=INF
	var witness:=false
	var received:=false
	for pos in paths.exits:
		var door=paths.exits[pos]
		if not occupied.has(door.room):continue
		var d:float=f.p.distance_to(pos)
		if d>=best:continue
		var visible:bool=d<=12. and (f.p-pos).dot(door.normal)>0. and paths.direct(f.p,pos)
		var call=calls.get(pos)
		var heard:bool=call!=null and f.p.distance_to(call.at)<=REACH
		if not visible and not heard and d>SCENT:continue
		best=d
		f.entry=pos
		witness=visible
		received=heard and not visible
	if f.entry.is_finite():
		f.entry_until=f.age+MEMORY
		if witness and not calls.has(f.entry):
			calls[f.entry]={"at":f.p,"until":now+DURATION,"reply_at":INF,"answered":false,"listener":null}
			reports+=1
			voice(life,f.p,false)
		elif received:
			var call=calls[f.entry]
			if not call.answered and call.listener==null and call.until-now>.35:
				call.listener=f
				call.reply_at=now+.32
	return f.entry
