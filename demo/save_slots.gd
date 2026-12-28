extends RefCounted

# A slot's identity is its path. Player-facing names never enter a path.
# The original save is also a slot, so upgrading never needs a destructive move.
const LEGACY:="user://night-tide-01.save"
const FOLDER:="user://night-tide-slots"
const SESSION:=&"night_tide_session"
const MODES:=["休闲","战斗"]
const TITLE:="res://demo/title.tscn"
const GAME:="res://demo/night_tide.tscn"
const SUFFIXES:=["",".bak",".tmp"]
const Tackle=preload("res://demo/tackle.gd")
const Laser=preload("res://demo/laser_tuning.gd")
var folder:=FOLDER
var legacy:=LEGACY

func _init():
	if "--demo-test" in OS.get_cmdline_user_args() or "--demo-proof" in OS.get_cmdline_user_args():
		folder="user://night-tide-test-slots"
		legacy=folder+"/legacy.save"

func allocate()->String:
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:return ""
	var path:String
	while true:
		path=folder.path_join("%d-%08x.save"%[Time.get_unix_time_from_system(),randi()])
		if not exists(path):return path
	return ""

static func exists(path:String)->bool:
	for suffix in SUFFIXES:
		if FileAccess.file_exists(path+suffix):return true
	return false

static func valid_voyage(ship:Dictionary)->bool:
	# Missing fields use navigation defaults. Reject broken rigs before choosing
	# a primary save over a playable backup, including an empty berth at sea.
	for key in ["tier","port","waypoint","visited"]:
		if ship.has(key) and not ship[key] is int:return false
	for key in ["afloat","seen"]:
		if ship.has(key) and not ship[key] is bool:return false
	for key in ["hp","yaw","attack"]:
		if ship.has(key) and (typeof(ship[key]) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(ship[key])):return false
	if ship.has("p") and (not ship.p is Vector2 or not ship.p.is_finite()):return false
	var tier:int=ship.get("tier",0)
	return tier in [0,1,2] and (tier>0 or not ship.get("afloat",false))

static func read_file(path:String)->Dictionary:
	if not FileAccess.file_exists(path):return {}
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<8:return {}
	var bytes:=f.get_32()
	if bytes!=f.get_length()-4:return {}
	var data=bytes_to_var(f.get_buffer(bytes))
	if not data is Dictionary or data.get("version")!=1:return {}
	if typeof(data.get("clock")) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(data.clock):return {}
	if not data.get("slot_name","") is String or not data.get("calm",false) is bool:return {}
	for key in ["mode","market_seed","saved_at","caught","money"]:
		if data.has(key) and not data[key] is int:return {}
	if data.get("mode",0) not in [0,1]:return {}
	if not data.get("rod",false) is bool:return {}
	if not data.has("rod_tier"):data.rod_tier=0
	if not data.rod_tier is int or data.rod_tier<0 or data.rod_tier>Tackle.PRICES.size():return {}
	if data.rod_tier>0 and not data.get("rod",false):return {}
	if not data.has("laser_tier"):data.laser_tier=0
	if not data.has("tag_day"):data.tag_day=0
	if not data.tag_day is int or (data.tag_day!=0 and data.tag_day<3):return {}
	if not data.has("gull_optics"):data.gull_optics=false
	if not data.gull_optics is bool:return {}
	if not data.laser_tier is int or data.laser_tier<0 or data.laser_tier>Laser.PRICES.size():return {}
	# Combat saves from the first menu build could still have peace enabled.
	if data.get("mode",0)==1:data.calm=false
	for key in ["homes","bag","kit","supply","records","best","drops","mods"]:
		if data.has(key) and not data[key] is Array:return {}
	for key in ["voyage","assault","wild_taken","pool_entries","sightings","echo_stock","echo_returns"]:
		if data.has(key) and not data[key] is Dictionary:return {}
	if data.has("voyage") and not valid_voyage(data.voyage):return {}
	for key in ["echo_stock","echo_returns"]:
		for deadline in data.get(key,{}).values():
			if typeof(deadline) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(deadline):return {}
	if data.has("remnants"):
		if not data.remnants is Array or data.remnants.size()!=3:return {}
		for amount in data.remnants:
			if not amount is int or amount<0:return {}
	if data.has("shore_finds"):
		if not data.shore_finds is Array:return {}
		for item in data.shore_finds:
			if not item is Dictionary or not item.get("at") is Vector3 or not item.at.is_finite():return {}
			if not item.get("kind") is int or item.kind<0 or item.kind>=3:return {}
			if not item.get("amount") is int or item.amount<=0:return {}
			if not item.get("port") is int or item.port<0 or item.port>=7:return {}
	return data

static func read(path:String)->Dictionary:
	for suffix in SUFFIXES:
		var data:=read_file(path+suffix)
		if not data.is_empty():return data
	return {}

static func write(path:String,data:Dictionary)->bool:
	var dir:=DirAccess.open(path.get_base_dir())
	if not dir:return false
	var base:=path.get_file()
	var temp:=base+".tmp"
	var backup:=base+".bak"
	# A recovered temp may be the only intact copy. Promote it before reuse.
	if dir.file_exists(temp) and read_file(path).is_empty() and read_file(path+".bak").is_empty():
		if not read_file(path+".tmp").is_empty():
			if dir.file_exists(base) and dir.remove(base)!=OK:return false
			if dir.rename(temp,base)!=OK:return false
	var f:=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not f:return false
	f.store_var(data)
	f.flush()
	var ok:=f.get_error()==OK
	f.close()
	if not ok or read_file(path+".tmp").is_empty():return false
	if dir.file_exists(base):
		if read_file(path).is_empty():
			# Never rotate an unreadable primary over a working backup.
			if dir.remove(base)!=OK:return false
		else:
			if dir.file_exists(backup) and dir.remove(backup)!=OK:return false
			if dir.rename(base,backup)!=OK:return false
	if dir.rename(temp,base)==OK:return true
	if dir.file_exists(backup):dir.rename(backup,base)
	return false

static func erase(path:String)->bool:
	for suffix in [".tmp",".bak",""]:
		if FileAccess.file_exists(path+suffix) and DirAccess.remove_absolute(path+suffix)!=OK:return false
	return true

func entries()->Array:
	var paths:={}
	if exists(legacy):paths[legacy]=true
	if DirAccess.dir_exists_absolute(folder):
		for file in DirAccess.get_files_at(folder):
			var base:=file.trim_suffix(".bak").trim_suffix(".tmp")
			if base.ends_with(".save"):paths[folder.path_join(base)]=true
	var rows:=[]
	for path in paths:
		var data:={}
		var source:String=path
		for suffix in SUFFIXES:
			source=path+suffix
			data=read_file(source)
			if not data.is_empty():break
		var stamp:=FileAccess.get_modified_time(source) if not data.is_empty() else 0
		rows.append({"path":path,"valid":not data.is_empty(),"recovered":source!=path,
			"name":data.get("slot_name","原有存档" if path==legacy else path.get_file().get_basename()),
			"mode":data.get("mode",0),"clock":data.get("clock",0.),"calm":data.get("calm",false),
			"seed":data.get("market_seed",null),"caught":data.get("caught",0),"money":data.get("money",0),
			"stamp":data.get("saved_at",stamp)})
	rows.sort_custom(func(a,b):return a.stamp>b.stamp if a.stamp!=b.stamp else a.path>b.path)
	return rows

static func initial_state()->Dictionary:
	return {
		"mods":[false,false,false],"laser_tier":0,"market_seed":Time.get_ticks_usec(),"market_day":2,
		"version":1,"clock":900.,"hp":100.,"food":88.,"fatigue":30.,"money":6,
		"meals":2,"med":1,"bag":[],"homes":[],"kit":[1,1,1,1,1,0,0,0,0],
		"drops":[],"patches":1,"next":1,"supply":[1,12,0,0],"bait":1,"caught":0,"best":[0.,0.,0.,0.],
		"remnants":[0,0,0],"shore_finds":[],"tag_day":0,"gull_optics":false,
		"pool_entries":{},"pool_offset":0.,"wild_taken":{},"echo_stock":{},"echo_returns":{},"gold_windows":{},"gold_count":{},"sightings":{},"records":[{},{},{},{}],"tracked":-1,
		"claim":0,"taught":false,"last_tide":1,"alarm":-1.,"rod":false,"rod_tier":0,"capacity":24,"calm":false
	}
