extends RefCounted
## Boundary/event regression, not a claim of sixty human achievement playthroughs.
func run(app,suite,b) -> void:
	var P=app.Progression
	for id in 12:
		var profile=app.State.fresh()
		P.refresh(profile)
		suite.check(id not in profile.achievement_ids,"Núcleo não obtido não concede conquista "+str(id))
		profile.cores=[id]
		P.refresh(profile)
		suite.check(id in profile.achievement_ids,"Evento de núcleo concede conquista "+str(id))
		var reward=profile.fragments
		P.refresh(profile)
		suite.check(profile.fragments==reward,"Recarregar conquista não duplica recompensa "+str(id))
	var thresholds=[
		["attempts",50,25],["perfect_bosses",5,26],["weapons",12,30],
		["cores",12,31],["cores",12,32],["hard_bosses",12,38],["master_bosses",12,39],
		["infinite",10,41],["infinite",20,42],["infinite",50,43],
		["upgrades",1,48],["upgrades",17,49],["ruptures",5,50],["master_bosses",12,58]]
	for spec in thresholds:
		var profile=app.State.fresh()
		for value in [spec[1]-1,spec[1]]:
			if spec[0] in ["attempts","ruptures"]: profile.stats[spec[0]]=value
			elif spec[0] in ["infinite"]: profile[spec[0]]=value
			elif spec[0]=="upgrades": profile.upgrades=app.Data.UPGRADES.slice(0,value).map(func(u): return u[0])
			else: profile[spec[0]]=range(value)
			P.refresh(profile)
			suite.check((spec[2] in profile.achievement_ids)==(value==spec[1]),"Limite da conquista %d / %d" % [spec[2],value])
		var reward=profile.fragments
		P.refresh(profile)
		suite.check(profile.fragments==reward,"Prêmio único no limite "+str(spec[2]))
	for spec in [["perfect_bosses",1,27],["perfect_bosses",0,28],["perfect_bosses",2,29],["endings","normal",33],["endings","true",34],["secret_wins",14,35],["secret_wins",13,36],["secret_wins",12,37]]:
		var profile=app.State.fresh()
		P.refresh(profile)
		suite.check(spec[2] not in profile.achievement_ids,"Evento ausente "+str(spec[2]))
		profile[spec[0]]=[spec[1]]
		P.refresh(profile)
		suite.check(spec[2] in profile.achievement_ids,"Evento presente "+str(spec[2]))
	for chapter in 4:
		var profile=app.State.fresh()
		profile.cores=range(chapter*3,chapter*3+2)
		P.refresh(profile)
		suite.check(20+chapter not in profile.achievement_ids,"Capítulo incompleto "+str(chapter))
		profile.cores.append(chapter*3+2)
		P.refresh(profile)
		suite.check(20+chapter in profile.achievement_ids and 53 in profile.achievement_ids,"Capítulo completo sem derrotas "+str(chapter))
		for boss in profile.cores: profile.best_ranks[str(boss)+"_1_0"]=3
		P.refresh(profile)
		suite.check(54+chapter not in profile.achievement_ids,"Notas A não concedem domínio "+str(chapter))
		for key in profile.best_ranks: profile.best_ranks[key]=4
		P.refresh(profile)
		suite.check(54+chapter in profile.achievement_ids,"Notas S concedem domínio "+str(chapter))
	# Fight-dependent achievements exercise the result handler with a real Battle state.
	for spec in [["dodges",10,13],["parries",20,14],["max_parry_streak",5,44],["max_dodge_streak",10,45]]:
		for value in [spec[1]-1,spec[1]]:
			app.state.slots=[app.State.fresh(),{},{}]
			b.start(0,{"training":true})
			b.stats[spec[0]]=value
			P.record(app.state.profile(),b,"single",false,"D")
			suite.check((spec[2] in app.state.profile().achievement_ids)==(value==spec[1]),"Resultado aplica limite %d / %d" % [spec[2],value])
	for spec in [[12,"damage",0,1],[15,"ruptures",0,1],[16,"weapon",0,1],[17,"elapsed",90,1000],[18,"rank","S","A"],[19,"rank","S+","S"],[40,"difficulty",5,4],[51,"reflected",true,false],[52,"precision",0.8,0.79]]:
		for accepted in [false,true]:
			app.state.slots=[app.State.fresh(),{},{}]
			app.state.difficulty=1
			b.start(0,{"training":true})
			var value=spec[2] if accepted else spec[3]
			var rank="B"
			match spec[1]:
				"weapon": app.state.profile().weapon=value
				"elapsed": b.elapsed=value
				"rank": rank=value
				"difficulty": app.state.difficulty=value
				"reflected": b.last_hit_reflected=value
				"precision": b.stats.shots=100; b.stats.hits=int(round(value*100))
				_: b.stats[spec[1]]=value
			P.record(app.state.profile(),b,"single",true,rank)
			suite.check((spec[0] in app.state.profile().achievement_ids)==accepted,"Conquista de vitória %d / %s" % [spec[0],accepted])
	var profile=app.State.fresh()
	profile.weapon=1
	profile.passives=[0]
	P.refresh(profile)
	suite.check(47 not in profile.achievement_ids,"Build incompleta não concede Construção Perfeita")
	profile.passives.append(1)
	P.refresh(profile)
	suite.check(47 in profile.achievement_ids,"Arma, especial padrão e duas passivas completam build")
	profile=app.State.fresh()
	profile.achievement_ids=range(58)
	P.refresh(profile)
	suite.check(59 not in profile.achievement_ids,"Meta-conquista exige 59 condições")
	profile.achievement_ids.append(58)
	P.refresh(profile)
	suite.check(59 in profile.achievement_ids,"Meta-conquista concede o sexagésimo ID")
	app.state.difficulty=1
	# Both menu purchase and results must use the same achievement registry.
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.profile().cores=range(12)
	app.state.profile().fragments=500
	for count in [3,12]:
		app.start_rush(range(count))
		for boss in count:
			app.battle.set_physics_process(false)
			app.battle.intro=0
			# Result/UI integration fixture, including independent Eclipse cores.
			for hit in 12:
				if app.battle.ended: break
				app.battle.transition=0
				app.battle.damage_boss(999999)
			await app.get_tree().process_frame
			await app.get_tree().process_frame
			if boss<count-1:
				var next=find_button(app.host,"PRÓXIMO DO RUSH")
				suite.check(next!=null,"Rush oferece próximo confronto")
				if next!=null: next.pressed.emit()
		suite.check((24 in app.state.profile().achievement_ids)==(count==12),"Sobrevivente exige doze bosses principais")
		suite.check(46 in app.state.profile().achievement_ids,"Três vitórias de Rush concedem Sem Descanso")
	app.clear_battle()

func find_button(node: Node,text: String):
	if node is Button and text in node.text: return node
	for child in node.get_children():
		var found=find_button(child,text)
		if found!=null: return found
	return null
