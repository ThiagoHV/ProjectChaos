extends Node2D
const Weapons=preload("res://scripts/weapon_presentation.gd")
const Data=preload("res://scripts/data.gd")
func _draw() -> void:
	draw_rect(Rect2(0,0,1280,720),Color("080e1b"))
	var font=ThemeDB.fallback_font
	draw_string(font,Vector2(60,55),"PROJECT CHAOS · ARSENAL",HORIZONTAL_ALIGNMENT_LEFT,-1,30,Data.CYAN)
	for index in 12:
		var p=Vector2(210+(index%4)*300,190+(index/4)*205)
		draw_rect(Rect2(p-Vector2(130,80),Vector2(270,170)),Color("101b2c"),true)
		draw_string(font,p+Vector2(-115,60),Data.WEAPONS[index].name,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color.WHITE)
		if index==3:
			draw_line(p-Vector2(70,0),p+Vector2(70,0),Color(Data.CYAN,0.13),18,true)
			draw_line(p-Vector2(70,0),p+Vector2(70,0),Data.CYAN,3,true)
		else:
			for shot in int(Data.WEAPONS[index].count):
				var offset=Vector2(0,(shot-(Data.WEAPONS[index].count-1)/2.0)*18)
				Weapons.draw(self,{"p":p+offset,"v":Vector2.RIGHT*Data.WEAPONS[index].speed,"weapon":index,"r":12 if index==6 else 4,"age":0.2})
