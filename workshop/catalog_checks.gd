extends "res://workshop/playthrough.gd"

# Exports the live tables without creating a world or touching a save.
const Rod=preload("res://demo/school.gd")
const Eco=preload("res://demo/ecology.gd")
const Feeding=preload("res://demo/feeding.gd")
const Sea=preload("res://island/regions.gd")
const PATH:="res://docs/11-实机海洋生物表.md"

func inventory_ok(k:int)->bool:
	for mask in 1<<Eco.BAITS.size():
		var bag:=[]
		var any:=false
		for b in Eco.BAITS.size():
			var n:int=(mask>>b)&1
			bag.append(n)
			if n>0 and Eco.possible(k,b):any=true
		var tip:=Eco.bait_for(k,bag)
		if not Eco.possible(k,tip) or (bag[tip]>0)!=any:return false
	return true

func run():
	var report:="# 实机海洋生物表\n\n由 workshop/catalog_checks.gd 读取游戏数据生成。编号沿用背包与存档。过境率表示在合适时段，每 20 游戏分钟一个周期的到访机会。常驻种沿用觅食、受惊与补充规则。实际咬钩还取决于路线、水层、投饵和操作。\n\n"
	report+="## 觅食点\n\n| 片区 | 岛 | 生物 | 稀有度 | 出没时间 | 过境率 | 水层 | 感知半径 m | 现象 |\n|---|---|---|---|---|---|---|---|---|\n"
	var covered:={}
	for site in Feeding.PATCHES:
		var k:int=site[1]
		var p:int=Sea.local_port(site[0])
		check(p>=0,"shore "+str(site[0]))
		covered[k]=true
		var how:="常驻"
		if site.size()>3:how="%.2f%%"% (100.*Eco.visit_chance(k,site[3]))
		elif k==Eco.KELP:how="东池带毒" if Eco.red_pool(site[0]) else "西池可食"
		var line="| %s | %s | %s | %s | %s | %s | %s | %.1f | %s |\n"%[Sea.REACHES[Sea.REGION_ID[p]],Sea.PLACE[p],Rod.FISH[k],Eco.rarity(k),Rod.HOURS[k],how,Eco.LAYER_NAME[Eco.LAYERS[k]],Eco.DISTANCE[k],Eco.CUES[k]]
		if report.find(line)<0:report+=line
	report+="\n## 选饵\n\n括号内是基础兴趣分。喜食与可用都能静等，轻带需要按一下 X，迎面要抛在它的前进路线上。空格表示忽略。\n\n| 生物 | "+" | ".join(Eco.BAITS)+" |\n|---|"+"---|".repeat(Eco.BAITS.size())+"\n"
	var uses:="\n## 食物网、体型与用途\n\n体长和质量按标准体型列出，实际个体会浮动。基价不含体长等奖励。带毒个体禁制饵，收购价为零。\n\n| 编号 | 生物 | 类群 | 近岸食物网 | cm | kg | 冲刺间隔 / 时长 s | 制饵 | 基价 CR |\n|---|---|---|---|---|---|---|---|---|\n"
	for k in Rod.FISH.size():
		check(covered.has(k),"has habitat "+str(k))
		check(inventory_ok(k),"all stock combinations "+str(k))
		check(Eco.is_echo(k)==(Rod.VALUE[k]>=15) and Eco.is_echo(k)==(Eco.RECIPE[k]<0),"echo premium "+str(k))
		report+="| "+Rod.FISH[k]+" |"
		for b in Eco.BAITS.size():
			report+=(" %s（%d） |"%[Eco.bait_response(k,b),Eco.INTEREST[k][b]]) if Eco.possible(k,b) else "  |"
		report+="\n"
		var recipe:="不可制饵" if Eco.RECIPE[k]<0 else "%s ×%d"%[Eco.BAITS[Eco.RECIPE[k]],Eco.YIELD[k]]
		uses+="| %d | %s | %s | %s | %d | %.2f | %.2f / %.2f | %s | %d |\n"%[k,Rod.FISH[k],Eco.TYPE[k]," → ".join(Eco.PLATES[k]),Eco.SIZE_CM[k],Eco.mass(k,Eco.SIZE_CM[k],1.),Rod.RUN_INTERVAL[k],Rod.RUN_DURATION[k],recipe,Rod.VALUE[k]]
	if "--catalog" in OS.get_cmdline_user_args() and errors==0:
		var out:=FileAccess.open(PATH,FileAccess.WRITE)
		out.store_string(report+uses)
		out.close()
	print("TEST ERRORS ",errors)
	quit(errors)
