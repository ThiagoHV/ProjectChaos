extends Node2D
## Result-only animation: combat stays stopped and buttons remain usable.
var settings: Dictionary
var won=false
var age=0.0

func _process(dt: float) -> void:
	age+=dt
	queue_redraw()
	if age>=1.2: queue_free()

func _draw() -> void:
	var intensity=float(settings.get("transition_intensity",0.7))*float(settings.get("decorations",1))
	if intensity<=0: return
	var reduced=bool(settings.get("reduced_flash",false))
	var center=Vector2(770,390)
	var color=Color("52ede0") if won else Color("f06aa0")
	var alpha=(1-age/1.2)*intensity*(0.4 if reduced else 0.75)
	var count=maxi(4,int(24*float(settings.get("particles",0.7))))
	for i in count:
		var direction=Vector2.from_angle(i*TAU/count)
		var p=center+direction*(35+age*(70+i%5*17))
		var radius=(8+i%3*3)*(1-age/1.5)
		var points=PackedVector2Array()
		for corner in 3: points.append(p+Vector2.from_angle(corner*TAU/3+age+i)*radius)
		draw_colored_polygon(points,Color(color,alpha))
	if won: draw_arc(center,40+age*180,0,TAU,48,Color(color,alpha*0.5),2,true)
