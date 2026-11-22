extends RefCounted
const Data=preload("res://scripts/data.gd")
const Challenge=preload("res://scripts/challenge.gd")
const Tutorial=preload("res://scripts/tutorial.gd")
var app
var rush_list: Array=[]
const LORE=["A forma foi a primeira linguagem da Grid. AXIOM dividiu o vazio em três princípios: origem, limite e encontro.","ORBIT descobriu que nenhuma regra é estática. Seus satélites guardam a memória das primeiras órbitas.","SHIFT abriu espaço entre as linhas. O chão deixou de ser certeza e passou a depender do observador.","PRISM fragmentou a primeira luz para revelar caminhos que a ordem escondia.","TEMPO mediu a mudança. Quando CHAOS rompeu a sequência, guardou os segundos que ninguém viveu.","VECTOR deu direção ao movimento. Sua força pode aprisionar, mas também permite escolher um caminho.","GLITCH nasceu quando duas regras tentaram ocupar o mesmo lugar. O erro trouxe uma possibilidade nova.","FRACTAL encontrou o universo dentro de um fragmento. Cada divisão preserva a memória do todo.","NULL protege aquilo que ainda não existe. A ausência é o espaço necessário para a próxima criação.","ECLIPSE separou luz e sombra para descobrir que ambas sustentavam o mesmo núcleo.","ENTROPY devolve espaço ao que ainda pode nascer. Destruir também é uma forma de transformação.","CHAOS criou os Arquitetos para manter a ordem. NEX surgiu para ensinar à ordem como mudar."]
const SKINS=["Ciano original","Âmbar de TEMPO","Violeta de SHIFT","Branco de NEX PRIME","Rosa de TRUE CHAOS","Jade da reconstrução","Aurora da nova Grid","Dourado da origem","Obsidiana impossível"]
const COLORS=["52ede0","f4ca66","b184fa","e3e9ff","f0a5ff","68efb0","9facff","ffd982","ffffff"]

static func skin_conditions(p: Dictionary) -> Array:
	return [true,4 in p.cores,2 in p.cores,13 in p.secret_wins,12 in p.secret_wins,"normal" in p.endings,"true" in p.endings,"secret" in p.endings,40 in p.achievement_ids]

func tutorial_menu() -> void:
	app.clear_battle()
	app.screen="tutorial_menu"
	app.ui.clear()
	app.ui.header("APRENDA A DOMINAR A GRID","Onze exercícios práticos. Comece do início, repita um exercício ou pule para a campanha.")
	var v=app.ui.scroll(Vector2(60,170),Vector2(610,420))
	for i in 11:
		app.ui.button(v,"%02d  ·  %s" % [i+1,Tutorial.TITLES[i]],func():
			app.mode="training"
			app.begin(0,{"training":true,"tutorial":i,"hp_scale":100,"lock_phase":true}))
	var r=app.ui.box(Vector2(750,190),450)
	app.ui.label(r,"PRATIQUE NO SEU RITMO",22,Data.CYAN)
	app.ui.label(r,"Os exercícios usam seus controles atuais.\n\nVocê não perde vida nem progresso.\nA marca indica a próxima ação.\n\nPausar: %s\nReiniciar repete o exercício escolhido." % app.input.label("pause"),17)
	app.ui.button(r,"IR PARA A CAMPANHA",func(): app.mode="campaign"; app.show_bosses())
	app.ui.button(r,"← JOGAR",app.show_play)

func custom_advanced() -> void:
	app.screen="custom_advanced"
	app.ui.clear()
	app.ui.header("REGRAS DO SEU DESAFIO","Modificadores não concedem progresso de campanha. Os avisos de ataques permanecem ativos.")
	var c=app.custom_extra
	var left=app.ui.scroll(Vector2(60,165),Vector2(550,420))
	var right=app.ui.scroll(Vector2(650,165),Vector2(570,420))
	for entry in [["damage","Dano causado",0.25,2.0],["frequency","Frequência de ataques",0.5,2.0],["density","Densidade dos padrões",0.5,2.0],["gravity_scale","Força da gravidade",0.25,2.0]]:
		app.ui.slider(left,entry[1],c[entry[0]],entry[2],entry[3],0.25,func(v): c[entry[0]]=v)
	for entry in [["energy","Energia inicial"],["rupture","Ruptura inicial"]]:
		app.ui.select(left,entry[1],["0","25","50","75","100"],int(c[entry[0]])/25,func(i): c[entry[0]]=i*25.0)
	app.ui.select(left,"Cargas de dash",["1","2","3","4"],int(c.dashes)-1,func(i): c.dashes=i+1)
	app.ui.select(left,"Tempo máximo",["Sem limite","30s","60s","120s","300s"],maxi(0,[0,30,60,120,300].find(int(c.time_limit))),func(i): c.time_limit=[0,30,60,120,300][i])
	app.ui.select(right,"Arena",["Completa","Estreita","Compacta"],int(c.arena),func(i): c.arena=i)
	app.ui.select(right,"Movimento",["Original do boss","Plataforma","Livre"],int(c.movement),func(i): c.movement=i)
	for entry in [["inverted_gravity","Gravidade invertida"],["no_parry","Sem parry"],["no_rupture","Sem Ruptura"],["slow_dash","Recarga de dash mais lenta"],["alternate","Alternar modo a cada 10s"],["extra_patterns","Anel adicional por ataque"],["hitboxes","Mostrar hitboxes"]]:
		app.ui.check(right,entry[1],c[entry[0]],func(v): c[entry[0]]=v)
	app.ui.label(right,"ATAQUES HABILITADOS",18,Data.CYAN)
	for attack in app.Library.for_phase(app.custom_boss,app.custom_phase):
		app.ui.check(right,attack.display_name,attack.identifier not in c.disabled_attacks,func(on):
			if on: c.disabled_attacks.erase(attack.identifier)
			elif attack.identifier not in c.disabled_attacks: c.disabled_attacks.append(attack.identifier))
	app.ui.label(right,"Se todos forem desativados, nenhum ataque será lançado.",12)
	var row=app.ui.row(app.ui.box(Vector2(60,620),1160))
	app.ui.primary(row,"VOLTAR AO DESAFIO",func(): app.show_custom(app.mode=="training"))
	app.ui.button(row,"RESTAURAR REGRAS",func(): app.custom_extra=Challenge.defaults(); custom_advanced())
	app.ui.button(row,"EQUIPAMENTOS",app.show_collection)

func rush_editor() -> void:
	app.screen="rush_editor"
	app.ui.clear()
	app.ui.header("MONTE SEU BOSS RUSH","Adicione bosses na ordem desejada. Máximo de 20 confrontos; secretos exigem desbloqueio.")
	var left=app.ui.scroll(Vector2(60,170),Vector2(530,420))
	for i in 15:
		if app.Progression.unlocked(app.state.profile(),i):
			app.ui.button(left,"+  "+Data.BOSSES[i].name,func():
				if rush_list.size()<20: rush_list.append(i)
				rush_editor())
	var right=app.ui.scroll(Vector2(650,170),Vector2(570,420))
	for i in rush_list.size():
		var row=app.ui.row(right)
		app.ui.button(row,"%02d  %s" % [i+1,Data.BOSSES[rush_list[i]].name],func(): rush_list.remove_at(i); rush_editor())
	app.ui.label(right,"Clique em um confronto para removê-lo.",14)
	var bottom=app.ui.row(app.ui.box(Vector2(60,620),1160))
	app.ui.primary(bottom,"INICIAR SEQUÊNCIA",func(): app.start_rush(rush_list),rush_list.is_empty())
	app.ui.button(bottom,"EMBARALHAR",func(): rush_list.shuffle(); rush_editor(),rush_list.is_empty())
	app.ui.button(bottom,"LIMPAR",func(): rush_list.clear(); rush_editor())
	app.ui.button(bottom,"← VOLTAR",app.show_rush)

func encyclopedia(category: int=0) -> void:
	app.clear_battle()
	app.screen="encyclopedia"
	app.ui.clear()
	app.ui.header("ARQUIVO DOS ARQUITETOS","Recupere núcleos para revelar registros e aparências. Recompensas visuais não alteram o combate.")
	var tabs=app.ui.row(app.ui.box(Vector2(60,155),1160))
	var names=["BOSSES","NÚCLEOS","ARMAS","EQUIPAMENTOS","REGISTROS","CONQUISTAS","FINAIS"]
	for i in names.size(): app.ui.tab(tabs,names[i],func(): encyclopedia(i),category==i)
	var left=app.ui.scroll(Vector2(60,215),Vector2(550,370))
	var p=app.state.profile()
	if category>0:
		archive_category(category,left,p)
		app.ui.button(app.ui.box(Vector2(60,620),450),"← LABORATÓRIO",app.show_collection)
		return
	for i in 15:
		var known=app.Progression.unlocked(p,i)
		app.ui.button(left,Data.BOSSES[i].name if known else "SINAL DESCONHECIDO",func(): boss_page(i),not known)
	var right=app.ui.scroll(Vector2(650,215),Vector2(570,370))
	app.ui.label(right,"APARÊNCIA DE NEX",20,Data.CYAN)
	var skins=app.ui.select(right,"Cor do núcleo",SKINS,int(p.get("skin",0)),func(i): p.skin=i; app.state.save_campaign())
	var conditions=skin_conditions(p)
	for i in SKINS.size():
		skins.set_item_disabled(i,not conditions[i])
		if not conditions[i]: skins.set_item_text(i,"Aparência não descoberta")
	app.ui.label(right,"Âmbar: TEMPO · Violeta: SHIFT\nBranco / Rosa: guardiões ocultos\nJade / Aurora / Dourado: finais normal / verdadeiro / secreto\nObsidiana: vencer no modo ???",14)
	app.ui.label(right,"REGISTROS RECUPERADOS",20,Data.CYAN)
	for i in 12:
		if i in p.cores:
			app.ui.label(right,Data.BOSSES[i].element.to_upper(),16,Data.CYAN)
			var paragraph=app.ui.label(right,LORE[i],15)
			paragraph.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var row=app.ui.row(app.ui.box(Vector2(60,620),1160))
	app.ui.button(row,"← LABORATÓRIO",app.show_collection)
	app.ui.button(row,"ÁRVORES DE HABILIDADES",skill_tree)
	app.ui.button(row,"CONQUISTAS",app.show_stats)
	app.ui.button(row,"FINAIS & HISTÓRICO",app.show_history)

func boss_page(index: int) -> void:
	app.screen="encyclopedia_boss"
	app.ui.clear()
	var d=Data.BOSSES[index]
	var p=app.state.profile()
	app.ui.header(d.name,d.title+" · "+d.element)
	var left=app.ui.scroll(Vector2(60,170),Vector2(620,420))
	var paragraph=app.ui.label(left,LORE[index] if index<12 else d.quote,19,Color(d.color))
	paragraph.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	for a in app.Library.ATTACKS[index]: app.ui.label(left,"FASE %d · %s" % [a.phase,a.display_name],15)
	var portrait=preload("res://scripts/boss_portrait.gd").new()
	portrait.boss_index=index
	portrait.position=Vector2(965,230)
	app.ui.host.add_child(portrait)
	var right=app.ui.scroll(Vector2(750,320),Vector2(450,275))
	app.ui.label(right,"RECORDE POR DIFICULDADE",18,Data.CYAN)
	for difficulty in 6:
		var key="%d_%d_0" % [index,difficulty]
		var assist_key="%d_%d_1" % [index,difficulty]
		var record=p.records.get(key,p.records.get(assist_key,{}))
		app.ui.label(right,Data.DIFFICULTIES[difficulty].name+": "+("não vencido" if record.is_empty() else "%.1fs · %s%s" % [record.time,app.Progression.RANKS[int(p.best_ranks.get(key,p.best_ranks.get(assist_key,0)))]," · assistido" if not p.records.has(key) else ""]),16)
		for record_key in [key,assist_key]:
			if p.records.has(record_key):
				app.ui.label(right,"  %s · dano mínimo %d · combo máximo %d" % ["Assistido" if record_key==assist_key else "Padrão",p.best_damage.get(record_key,0),p.best_combo.get(record_key,0)],12)
	app.ui.label(right,"\n"+("Núcleo recuperado" if index in p.cores else "Memória recuperada" if index in p.secret_wins else "Confronto ainda não vencido"),17,Data.GOLD)
	app.ui.label(right,"RECOMPENSA · "+("150 fragmentos + núcleo de "+d.element+" · "+Data.CORE_REWARDS[index] if index<12 else "Memória secreta + aparência exclusiva" if index in [12,13] else "Memória do observador"),14,Data.GOLD)
	app.ui.button(app.ui.box(Vector2(750,620),450),"← ARQUIVO",encyclopedia)

func skill_tree() -> void:
	app.clear_battle()
	app.screen="skill_tree"
	app.ui.clear()
	var p=app.state.profile()
	app.ui.header("EVOLUÇÃO DE NEX","%d fragmentos · Cada ligação indica uma melhoria necessária. Compras valem para este slot." % p.fragments)
	for branch in 3:
		var v=app.ui.scroll(Vector2(60+branch*390,170),Vector2(370,430))
		app.ui.label(v,["ATAQUE","MOBILIDADE","SOBREVIVÊNCIA"][branch],22,Data.CYAN)
		for i in range([0,6,12][branch],[6,12,17][branch]):
			var u=Data.UPGRADES[i]
			var owned=u[0] in p.upgrades
			app.ui.label(v,preload("res://scripts/upgrade_preview.gd").describe(u[0],owned),12,Data.CYAN)
			var ready=(u[3].is_empty() or u[3] in p.upgrades) and (u[0]!="dash" or 1 in p.cores)
			if u[0]=="dash" and 1 not in p.cores: app.ui.label(v,"↑ derrote ORBIT",12)
			if not u[3].is_empty(): app.ui.label(v,"↑ requer "+upgrade_name(u[3]),12,Data.CYAN if ready else Color("8298b1"))
			var title=u[1].split(" · ")[1]+("  ✓" if owned else "\n%d fragmentos" % u[2])
			app.ui.button(v,title,func():
				var purchased=false
				if p.fragments>=u[2] and u[0] not in p.upgrades:
					p.fragments-=u[2]
					p.upgrades.append(u[0])
					app.Progression.refresh(p)
					app.state.save_campaign()
					purchased=true
				skill_tree()
				if purchased: app.ui.unlock_notice(u[1]),owned or not ready or p.fragments<u[2])
	app.ui.button(app.ui.box(Vector2(60,620),400),"← LABORATÓRIO",app.show_collection)

func upgrade_name(key: String) -> String:
	for u in Data.UPGRADES:
		if u[0]==key: return u[1].split(" · ")[1]
	return key

func archive_category(category: int,left: Node,p: Dictionary) -> void:
	var right=app.ui.scroll(Vector2(650,215),Vector2(570,370))
	match category:
		1:
			for i in 12:
				app.ui.label(left,(Data.BOSSES[i].element+" · "+Data.BOSSES[i].name) if i in p.cores else "NÚCLEO NÃO RECUPERADO",18,Data.CYAN if i in p.cores else Color("8298b1"))
				if i in p.cores:
					var paragraph=app.ui.label(right,LORE[i],15)
					paragraph.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		2:
			for i in Data.WEAPONS.size():
				var w=Data.WEAPONS[i]
				app.ui.label(left,w.name+(" · adquirida" if i in p.weapons else " · bloqueada"),18,Data.CYAN)
				app.ui.label(left,preload("res://scripts/weapon_presentation.gd").details(i),12)
				app.ui.label(left,preload("res://scripts/upgrade_preview.gd").weapon_compare(Data.WEAPONS[p.weapon],Data.WEAPONS[i]),12)
			app.ui.button(right,"ABRIR ARSENAL",app.show_collection)
		3:
			for i in Data.SPECIALS.size(): app.ui.label(left,Data.SPECIALS[i]+" · "+("liberado" if p.cores.size()>=Data.SPECIAL_REQUIREMENTS[i] else "%d núcleos" % Data.SPECIAL_REQUIREMENTS[i]),15)
			for i in Data.PASSIVES.size(): app.ui.label(right,Data.PASSIVES[i]+" · "+("liberada" if p.cores.size()>=Data.PASSIVE_REQUIREMENTS[i] else "%d núcleos" % Data.PASSIVE_REQUIREMENTS[i]),15)
		4:
			app.ui.label(left,"TEMPO, NOTA, DANO E COMBO",22,Data.CYAN)
			app.ui.label(left,"Cada boss mantém recordes independentes.
Abra a página do boss para consultar as dificuldades.
A assistência tem sua própria categoria.",16)
			for i in 15:
				if app.Progression.unlocked(p,i): app.ui.button(right,Data.BOSSES[i].name,func(): boss_page(i))
			app.ui.button(left,"HISTÓRICO DE BATALHAS",app.show_history)
		5:
			for i in 60:
				var secret=i in [33,34,35,36,37] and i not in p.achievement_ids
				var panel=left if i<30 else right
				app.ui.label(panel,("◆ " if i in p.achievement_ids else "◇ ")+("Conquista secreta" if secret else app.Progression.NAMES[i]),16)
				app.ui.label(panel,"Explore a Grid." if secret else app.Progression.REQUIREMENTS[i],12)
		6:
			for kind in ["normal","true","secret"]:
				if kind in p.endings: app.ui.button(left,"REVER FINAL · "+kind.to_upper(),func(): app.ending_kind=kind; app.play_ending())
				else: app.ui.label(left,"FINAL NÃO REVELADO",18)
			app.ui.label(right,"As escolhas da nova Grid ficam registradas neste slot.
Os finais desbloqueiam aparências para NEX.",16)
