extends RefCounted
const Forecast=preload("res://scripts/forecast.gd")
var tracks: Array=[]
var limited=false
var next_refresh=-1.0
var battle_id=0

func refresh(b) -> void:
	if battle_id!=b.get_instance_id() or b.elapsed<next_refresh-0.2:
		next_refresh=-1
		battle_id=b.get_instance_id()
	if b.elapsed<next_refresh: return
	next_refresh=b.elapsed+0.15
	tracks.clear()
	limited=false
	var candidates=b.bullets.duplicate()
	candidates.sort_custom(func(a,c): return a.p.distance_squared_to(b.player.p)<c.p.distance_squared_to(b.player.p))
	if candidates.size()>12: limited=true; candidates.resize(12)
	for shot in candidates:
		var prediction=Forecast.trace(shot,b,1.0,true,12)
		limited=limited or not prediction.complete
		for track in prediction.tracks:
			if tracks.size()>=64: limited=true; return
			if track.points.size()>1: tracks.append(track.points)
