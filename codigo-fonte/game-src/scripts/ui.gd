extends RefCounted
const Data = preload("res://scripts/data.gd")
var host: Control
var audio
var fade=1.0
var first: Control
var focus_history: Dictionary={}
var page_key=""

func style(bg: Color, border: Color, width: int = 1) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(3)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s

func theme() -> Theme:
	var t = Theme.new()
	t.default_font_size = 16
	t.set_stylebox("normal","Button",style(Color("111f30"),Color("263b4e")))
	t.set_stylebox("hover","Button",style(Color("183b48"),Data.CYAN))
	t.set_stylebox("pressed","Button",style(Color("245563"),Data.CYAN))
	t.set_stylebox("focus","Button",style(Color(0,0,0,0),Data.CYAN,2))
	t.set_stylebox("disabled","Button",style(Color("101722"),Color("1b2839")))
	t.set_color("font_color","Button",Color("dfebf7"))
	t.set_color("font_hover_color","Button",Color.WHITE)
	t.set_color("font_disabled_color","Button",Color("53677d"))
	t.set_color("font_color","Label",Color("dce7f5"))
	t.set_stylebox("normal","OptionButton",style(Color("152638"),Color("335065")))
	t.set_stylebox("hover","OptionButton",style(Color("1e3b48"),Data.CYAN))
	t.set_stylebox("panel","PopupMenu",style(Color("101d2c"),Color("446276")))
	t.set_stylebox("panel","PanelContainer",style(Color("0e1a2a"),Color("263b4e")))
	t.set_constant("separation","VBoxContainer",10)
	t.set_constant("separation","HBoxContainer",14)
	return t

func clear() -> void:
	var focused=host.get_viewport().gui_get_focus_owner()
	if focused is Button and host.is_ancestor_of(focused) and not page_key.is_empty(): focus_history[page_key]=focused.text
	if audio: page_key=str(audio.get_parent().screen)
	navigation_action=""
	var factor=float(audio.state.settings.get("ui_scale",1.0)) if audio else 1.0
	host.scale=Vector2.ONE*factor
	host.position=Vector2(640,360)*(1-factor)
	for c in host.get_children():
		host.remove_child(c)
		c.queue_free()
	first = null
	fade=1-float(audio.state.settings.transition_intensity) if audio else 1.0
	host.modulate.a=fade
	if host.get_meta("shade",false):
		var overlay=ColorRect.new()
		overlay.position=-host.position/factor
		overlay.size=Vector2(1280,720)/factor
		overlay.color=Color(0.025,0.045,0.08,0.97)
		host.add_child(overlay)

func label(parent: Node, value: String, size: int = 16, color: Color = Color("dce7f5")) -> Label:
	var l = Label.new()
	l.text = value
	if parent is Container: l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var factor=float(audio.state.settings.get("text_scale",1.0)) if audio else 1.0
	l.add_theme_font_size_override("font_size",int(size*factor))
	l.add_theme_color_override("font_color",color)
	parent.add_child(l)
	return l

func placed(value: String, at: Vector2, size: int = 16, color: Color = Color("dce7f5")) -> Label:
	var l = label(host,value,size,color)
	l.position = at
	l.size.x=1220-at.x
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return l

func box(at: Vector2, width: float) -> VBoxContainer:
	var v = VBoxContainer.new()
	v.position = at
	v.size.x = width
	host.add_child(v)
	return v

func row(parent: Node) -> HBoxContainer:
	var h = HBoxContainer.new()
	parent.add_child(h)
	return h

func button(parent: Node, value: String, action: Callable, disabled: bool = false) -> Button:
	var b = Button.new()
	b.text = value
	if audio: b.add_theme_font_size_override("font_size",int(16*audio.state.settings.text_scale))
	b.custom_minimum_size = Vector2(0,42)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	b.disabled = disabled
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(b)
	b.pressed.connect(func():
		if audio: audio.cue("ui")
		action.call())
	b.mouse_entered.connect(func():
		if audio and not b.disabled: audio.cue("ui"))
	if not disabled and (first==null or focus_history.get(page_key,"")==value):
		first = b
		(func():
			if is_instance_valid(b) and b.is_inside_tree(): b.grab_focus()).call_deferred()
	return b

func primary(parent: Node, value: String, action: Callable, disabled: bool = false) -> Button:
	var b = button(parent,value,action,disabled)
	b.add_theme_stylebox_override("normal",style(Data.CYAN,Data.CYAN))
	b.add_theme_color_override("font_color",Color("0b202b"))
	b.add_theme_color_override("font_focus_color",Color("0b202b"))
	b.add_theme_color_override("font_hover_color",Color.WHITE)
	return b

func header(title: String, subtitle: String = "") -> void:
	placed("PROJECT CHAOS   /   THE GRID",Vector2(60,26),12,Data.CYAN)
	placed(title,Vector2(60,65),34)
	if not subtitle.is_empty(): placed(subtitle,Vector2(62,113),14,Color("8298b1"))

func footer(value: String = "ALPHA 0.6  •  PT-BR") -> void:
	placed(value,Vector2(60,681),12,Color("7189a1"))

func scroll(at: Vector2, size: Vector2) -> VBoxContainer:
	var s = ScrollContainer.new()
	s.position = at
	s.size = size
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.follow_focus=true
	s.focus_mode=Control.FOCUS_ALL
	host.add_child(s)
	var v = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(v)
	return v

func check(parent: Node, value: String, enabled: bool, changed: Callable) -> CheckButton:
	var c = CheckButton.new()
	c.text = value
	if audio: c.add_theme_font_size_override("font_size",int(16*audio.state.settings.text_scale))
	c.button_pressed = enabled
	c.custom_minimum_size.y = 34
	c.toggled.connect(changed)
	parent.add_child(c)
	return c

func select(parent: Node, title: String, choices: Array, selected: int, changed: Callable) -> OptionButton:
	label(parent,title,13,Color("8298b1"))
	var o = OptionButton.new()
	if audio: o.add_theme_font_size_override("font_size",int(16*audio.state.settings.text_scale))
	for item in choices: o.add_item(str(item))
	o.selected = selected
	o.custom_minimum_size.y = 38
	o.item_selected.connect(changed)
	parent.add_child(o)
	return o

func slider(parent: Node, title: String, value: float, lo: float, hi: float, step: float, changed: Callable) -> HSlider:
	var l = label(parent,title+"  ·  "+str(snappedf(value*100,1))+"%",13,Color("8298b1"))
	var s = HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = value
	s.custom_minimum_size.y = 20
	s.value_changed.connect(func(v):
		l.text = title+"  ·  "+str(snappedf(v*100,1))+"%"
		changed.call(v))
	parent.add_child(s)
	return s

func tab(parent: Node,value: String,action: Callable,active: bool) -> Button:
	var b=button(parent,value,action,active)
	b.autowrap_mode=TextServer.AUTOWRAP_OFF
	b.add_theme_font_size_override("font_size",roundi(12*(audio.state.settings.text_scale if audio else 1.0)))
	var panel=style(Color("183b48") if active else Color("111f30"),Data.CYAN if active else Color("263b4e"))
	panel.content_margin_left=9
	panel.content_margin_right=9
	b.add_theme_stylebox_override("normal",panel)
	b.add_theme_stylebox_override("disabled",panel)
	b.add_theme_color_override("font_disabled_color",Data.CYAN)
	return b

func update(dt: float) -> void:
	fade=minf(1,fade+dt*4)
	host.modulate.a=fade

func unlock_notice(value: String) -> void:
	var panel=PanelContainer.new()
	panel.position=Vector2(690,85)
	panel.size=Vector2(530,85)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	host.add_child(panel)
	var message=label(panel,"◆ DESBLOQUEADO\n"+value,15,Data.GOLD)
	message.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var intensity=float(audio.state.settings.transition_intensity) if audio else 0.0
	panel.modulate.a=0 if intensity>0 else 1
	var tween=panel.create_tween()
	if intensity>0: tween.tween_property(panel,"modulate:a",1.0,0.3*intensity)
	tween.tween_interval(2.5)
	if intensity>0: tween.tween_property(panel,"modulate:a",0.0,0.3*intensity)
	tween.tween_callback(panel.queue_free)
	if audio: audio.cue("unlock")

# Navigation repetition is independent of OS keyboard repeat and works with joypads.
var navigation_action=""
var navigation_wait=0.0

func navigation_event(event: InputEvent) -> bool:
	var focused=host.get_viewport().gui_get_focus_owner()
	if focused==null or not host.is_ancestor_of(focused): return false
	if host.get_tree().root.has_focus()==false: return false
	for action in ["ui_left","ui_right","ui_up","ui_down"]:
		if event.is_action_pressed(action,true):
			if event is InputEventKey and event.echo: return true
			if navigation_action!=action:
				navigation_action=action
				navigation_wait=float(audio.state.settings.menu_delay)
				navigate(action)
			return true
		if event.is_action_released(action) and navigation_action==action:
			navigation_action=""
	return false

func navigation_update(dt: float,enabled: bool) -> void:
	if not enabled:
		navigation_action=""
		return
	if navigation_action.is_empty(): return
	if not Input.is_action_pressed(navigation_action):
		navigation_action=""
		return
	navigation_wait-=dt
	if navigation_wait<=0:
		navigation_wait+=float(audio.state.settings.menu_interval)
		navigate(navigation_action)

func navigate(action: String) -> void:
	var focused=host.get_viewport().gui_get_focus_owner()
	if not is_instance_valid(focused) or not host.is_ancestor_of(focused): return
	if focused is ScrollContainer and action in ["ui_up","ui_down"]:
		var previous=focused.scroll_vertical
		focused.scroll_vertical+=48*(-1 if action=="ui_up" else 1)
		if previous!=focused.scroll_vertical: return
	if focused is HSlider and action in ["ui_left","ui_right"]:
		focused.value+=focused.step*(-1 if action=="ui_left" else 1)
		return
	var side={"ui_left":SIDE_LEFT,"ui_right":SIDE_RIGHT,"ui_up":SIDE_TOP,"ui_down":SIDE_BOTTOM}[action]
	var next=focused.find_valid_focus_neighbor(side)
	if next!=null: next.grab_focus()
