extends Resource
## Shared player/combat values editable in Godot; boss and weapon values live in their catalogs.
@export_category("Movimento")
@export var platform_speed=330.0
@export var arena_speed=350.0
@export var acceleration=2100.0
@export var friction=2400.0
@export var gravity=1200.0
@export var jump_speed=480.0
@export var jump_cut_speed=200.0
@export var jump_buffer=0.12
@export var coyote_time=0.1
@export_category("Dash e parry")
@export var dash_speed=900.0
@export var dash_duration=0.16
@export var upgraded_dash_duration=0.18
@export var dash_invulnerability=0.12
@export var improved_dash_invulnerability=0.16
@export var dash_recharge=1.2
@export var upgraded_dash_recharge=0.95
@export var parry_window=0.15
@export var improved_parry_window=0.22
@export var parry_recharge=0.6
@export var parry_hitstop=0.045
@export_category("Energia e especiais")
@export var energy_regeneration=3.0
@export var improved_energy_regeneration=5.0
@export var special_costs=PackedFloat32Array([40,45,50,50,35,70,45,60])
@export var special_recharge=0.6
@export var rupture_damage=140.0
@export var improved_rupture_damage=210.0
@export var rupture_invulnerability=0.8
@export_category("Simulação")
@export var projectile_limit=1400
@export var particle_limit=350
@export var minimum_attack_warning=0.65
@export var close_spawn_warning=0.45
