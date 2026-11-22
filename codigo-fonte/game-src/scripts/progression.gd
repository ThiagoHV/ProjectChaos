extends RefCounted
const Data=preload("res://scripts/data.gd")
const NAMES=["Primeiro Contato","Movimento Perfeito","Dimensão Instável","Luz Fragmentada","Último Segundo","Direção Impossível","Erro Corrigido","Infinito Superado","Nada é Eterno","Eclipse Encerrado","Entropia Controlada","Domine o Impossível","Intocável","Reflexos Perfeitos","Mestre do Parry","Sem Ruptura","Apenas o Básico","Velocidade Absoluta","Primeiro S","Perfeição","Primeiro Capítulo","Distorção Superada","Corrupção Eliminada","Fim do Caos","Sobrevivente","Persistência","Especialista","Mestre da Arena","Mestre das Plataformas","Híbrido Perfeito","Colecionador","Arsenal Completo","Núcleos Reunidos","Guardião da Ordem","Verdade Revelada","Observador Observado","Reflexo Superior","Caos Verdadeiro","Veterano","Lenda","Impossível?","Além do Limite","Sobrevivência Avançada","Infinito Profundo","Reflexo Instantâneo","Dança Geométrica","Sem Descanso","Construção Perfeita","Primeiro Upgrade","Laboratório Completo","Ruptura Absoluta","Contra-Ataque","Precisão Suprema","Sem Erros","Geometria Dominada","Tempo Dominado","Corrupção Dominada","Colapso Dominado","Lenda do Chaos","Domínio Absoluto"]
const REQUIREMENTS=["Derrotar AXIOM","Derrotar ORBIT","Derrotar SHIFT","Derrotar PRISM","Derrotar TEMPO","Derrotar VECTOR","Derrotar GLITCH","Derrotar FRACTAL","Derrotar NULL","Derrotar ECLIPSE","Derrotar ENTROPY","Derrotar CHAOS","Vencer sem dano","10 Perfect Dodges em uma batalha","20 parries em uma batalha","Vencer sem Ruptura","Vencer com arma padrão","Vencer antes do tempo-alvo do boss","Nota S ou S+","Nota S+","Concluir Capítulo I","Concluir Capítulo II","Concluir Capítulo III","Concluir Capítulo IV","Concluir Boss Rush de 12","Iniciar 50 batalhas","5 bosses diferentes sem dano","ORBIT sem dano","AXIOM sem dano","SHIFT sem dano","Ter 12 armas","Liberar 8 especiais","12 núcleos","Assistir final normal","Assistir final verdadeiro","Derrotar THE OBSERVER","Derrotar NEX PRIME","Derrotar TRUE CHAOS","12 bosses no Difícil ou acima","12 bosses no Mestre ou acima","Vencer no modo ???","Completar 10 ondas","Completar 20 ondas","Completar 50 ondas","5 parries consecutivos sem falhar","10 Perfect Dodges sem dano","Vencer 3 bosses em um Rush","Arma alternativa + especial + 2 passivas","Comprar uma melhoria","Comprar as 17 melhorias","Usar 5 Rupturas em batalhas válidas","Golpe final com projétil refletido","Vencer com precisão de 80% e 20 tiros","Concluir um capítulo sem derrotas registradas","S em todos do Capítulo I","S em todos do Capítulo II","S em todos do Capítulo III","S em todos do Capítulo IV","Todos os 12 no Mestre","Obter as outras 59 conquistas"]
const RANKS=["D","C","B","A","S","S+"]

static func completion(p: Dictionary) -> int:
	var count=p.cores.size()+p.secret_wins.size()+p.weapons.size()+p.upgrades.size()+p.achievement_ids.size()+p.endings.size()
	for requirement in Data.SPECIAL_REQUIREMENTS: count+=int(p.cores.size()>=requirement)
	for requirement in Data.PASSIVE_REQUIREMENTS: count+=int(p.cores.size()>=requirement)
	var total=15+Data.WEAPONS.size()+Data.UPGRADES.size()+NAMES.size()+3+Data.SPECIALS.size()+Data.PASSIVES.size()
	return clampi(roundi(count*100.0/total),0,100)

static func secret_requirement(index: int) -> String:
	return {12:"CHAOS no Mestre + vencer os dois guardiões ocultos",13:"3 núcleos + 20 parries acumulados",14:"9 núcleos + 30 Perfect Dodges acumulados"}.get(index,"")

static func unlocked(p: Dictionary,index: int) -> bool:
	if index<12: return index<=int(p.unlocked)
	if index==13: return p.cores.size()>=3 and p.stats.parries>=20
	if index==14: return p.cores.size()>=9 and p.stats.dodges>=30
	return 11 in p.master_bosses and 13 in p.secret_wins and 14 in p.secret_wins

static func award(p: Dictionary,id: int) -> void:
	if id not in p.achievement_ids:
		p.achievement_ids.append(id)
		p.fragments+=15
		if NAMES[id] not in p.achievements: p.achievements.append(NAMES[id])

static func record(p: Dictionary,b,mode: String,won: bool,rank: String) -> void:
	var counts=boss_stats(p,b.index)
	counts["wins" if won else "losses"]+=1
	var assisted=b.is_assisted()
	var entry={"boss":b.index,"difficulty":b.state.difficulty,"assisted":assisted,"won":won,"rank":rank,"time":b.elapsed,"damage":b.stats.damage,"combo":b.stats.max_combo,"precision":minf(1,float(b.stats.hits)/maxf(1,b.stats.shots)),"parries":b.stats.parries,"dodges":b.stats.dodges,"date":Time.get_datetime_string_from_system()}
	entry["precision_sources"]={}
	for category in ["projectile","laser","special"]:
		entry.precision_sources[category]={"shots":b.stats.get(category+"_shots",0),"hits":b.stats.get(category+"_hits",0)}
	entry["reflected_hits"]=b.stats.get("reflected_hits",0)
	p.history.append(entry)
	if p.history.size()>100: p.history.pop_front()
	var attempt_key="%d_%d_%d" % [b.index,b.state.difficulty,int(assisted)]
	if mode!="infinite":
		var left=b.boss_hp/b.boss_max if not won else 0.0
		if not p.best_attempts.has(attempt_key) or left<float(p.best_attempts[attempt_key].hp):
			p.best_attempts[attempt_key]={"hp":left,"phase":b.phase,"time":b.elapsed}
	var chapter=str(mini(3,b.index/3))
	if not won and b.index<12 and mode!="infinite": p.chapter_failures[chapter]=p.chapter_failures.get(chapter,0)+1
	if won and mode!="infinite":
		if b.index>=12 and b.index not in p.secret_wins: p.secret_wins.append(b.index)
		if b.stats.damage==0 and b.index not in p.perfect_bosses: p.perfect_bosses.append(b.index)
		if b.state.difficulty>=2 and b.index<12 and b.index not in p.hard_bosses: p.hard_bosses.append(b.index)
		if b.state.difficulty>=4 and b.index<12 and b.index not in p.master_bosses: p.master_bosses.append(b.index)
		var key="%d_%d_%d" % [b.index,b.state.difficulty,int(assisted)]
		p.best_damage[key]=minf(float(p.best_damage.get(key,INF)),b.stats.damage)
		p.best_combo[key]=maxi(int(p.best_combo.get(key,0)),b.stats.max_combo)
		var old_rank=int(p.best_ranks.get(key,0))
		var next_rank=RANKS.find(rank)
		if next_rank>old_rank: p.fragments+=(next_rank-old_rank)*20
		p.best_ranks[key]=maxi(int(p.best_ranks.get(key,0)),RANKS.find(rank))
		if b.stats.damage==0: award(p,12)
		if b.stats.ruptures==0: award(p,15)
		if p.weapon==0: award(p,16)
		if b.elapsed<preload("res://scripts/scoring.gd").target_time(b.index,b.state.difficulty): award(p,17)
		if RANKS.find(rank)>=4: award(p,18)
		if rank=="S+": award(p,19)
		if b.state.difficulty==5: award(p,40)
		if b.last_hit_reflected: award(p,51)
		if entry.precision>=0.8 and b.stats.shots>=20: award(p,52)
	if b.stats.dodges>=10: award(p,13)
	if b.stats.parries>=20: award(p,14)
	if b.stats.get("max_parry_streak",0)>=5: award(p,44)
	if b.stats.get("max_dodge_streak",0)>=10: award(p,45)
	refresh(p)

static func refresh(p: Dictionary) -> void:
	for core in p.cores:
		if core<12: award(p,int(core))
	for chapter in 4:
		var completed=true
		var ranked=true
		for i in range(chapter*3,chapter*3+3):
			completed=completed and i in p.cores
			var has_s=false
			for key in p.best_ranks:
				if key.begins_with(str(i)+"_") and p.best_ranks[key]>=4: has_s=true
			ranked=ranked and has_s
		if completed:
			if 20+chapter not in p.achievement_ids: p.fragments+=150
			award(p,20+chapter)
			if p.chapter_failures.get(str(chapter),0)==0: award(p,53)
		if ranked: award(p,54+chapter)
	for condition in [[p.stats.attempts>=50,25],[p.perfect_bosses.size()>=5,26],[1 in p.perfect_bosses,27],[0 in p.perfect_bosses,28],[2 in p.perfect_bosses,29],[p.weapons.size()>=12,30],[p.cores.size()>=12,31],[p.cores.size()>=12,32],["normal" in p.endings,33],["true" in p.endings,34],[14 in p.secret_wins,35],[13 in p.secret_wins,36],[12 in p.secret_wins,37],[p.hard_bosses.size()>=12,38],[p.master_bosses.size()>=12,39],[p.infinite>=10,41],[p.infinite>=20,42],[p.infinite>=50,43],[p.weapon!=0 and p.passives.size()==2,47],[p.upgrades.size()>0,48],[p.upgrades.size()>=Data.UPGRADES.size(),49],[p.stats.ruptures>=5,50],[p.master_bosses.size()>=12,58]]:
		if condition[0]: award(p,condition[1])
	if p.achievement_ids.size()>=59: award(p,59)

static func boss_stats(profile: Dictionary,index: int) -> Dictionary:
	var key=str(index)
	if not profile.boss_stats.has(key): profile.boss_stats[key]={"attempts":0,"wins":0,"losses":0}
	return profile.boss_stats[key]

static func note_attempt(profile: Dictionary,index: int) -> void:
	boss_stats(profile,index).attempts+=1
