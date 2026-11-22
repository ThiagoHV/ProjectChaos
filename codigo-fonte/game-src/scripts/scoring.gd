extends RefCounted
const TARGETS=[120.0,150.0,165.0,180.0,180.0,210.0,210.0,240.0,240.0,270.0,300.0,360.0,420.0,240.0,240.0]
const DIFFICULTY_TIME=[0.85,1.0,1.1,1.2,1.35,1.5]

static func target_time(index: int,difficulty: int) -> float:
	return TARGETS[clampi(index,0,14)]*DIFFICULTY_TIME[clampi(difficulty,0,5)]

static func assessment(b,won: bool) -> Dictionary:
	var target=target_time(b.index,b.state.difficulty)
	var precision=clampf(float(b.stats.hits)/maxf(1,b.stats.shots),0,1)
	var survival=30*clampf(1-float(b.stats.damage)/maxf(1,b.player.max_hp),0,1)
	var pace=15*clampf(2-b.elapsed/target,0,1)
	# Equivalent mastery paths; none of parry, perfect dodge or a weapon is mandatory.
	var mastery=maxf(precision*10,maxf(minf(10,b.stats.max_combo/15.0),minf(10,b.stats.parries+b.stats.dodges)))
	var score=clampf(45+survival+pace+mastery-maxf(0,b.elapsed/target-2)*12,0,100)
	var grade="D"
	if won:
		if score>=98: grade="S+"
		elif score>=90: grade="S"
		elif score>=78: grade="A"
		elif score>=62: grade="B"
		elif score>=40: grade="C"
	return {"rank":grade,"score":score,"target":target,"survival":survival,"pace":pace,"mastery":mastery}

static func points(b) -> int:
	return maxi(0,roundi(b.stats.dealt*2+b.stats.max_combo*10+b.stats.parries*25+b.stats.dodges*15-b.stats.damage*8-b.elapsed*2+(500 if b.ended and b.stage=="victory" else 0)))
