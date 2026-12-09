class_name ProjectileConfig
extends Resource

@export_range(100.0, 2000.0, 10.0)
var speed: float = 760.0

@export_range(0.1, 10.0, 0.1)
var lifetime: float = 2.2

@export_range(2.0, 16.0, 0.5)
var collision_radius: float = 8.0

@export_range(0.0, 80.0, 0.5)
var spawn_offset: float = 48.0

@export_range(0, 6, 1)
var max_bounces: int = 3

## Per-shot item modifiers, derived by BallLauncher from RunBuild.
var return_speed_multiplier: float = 1.0
var environmental_bounce_speed_bonus_per_bounce: float = 0.0
var max_environmental_bounce_speed_multiplier: float = 1.0
var parry_speed_bonus_per_success: float = 0.0
var max_parry_speed_multiplier: float = 1.0

@export_range(1, 100, 1)
var damage: int = 1

@export_range(0, 100, 1)
var parry_damage_bonus: int = 1

## Preparação tipada para a fase C; a etapa A não executa a carga.
@export var reactive_charge_enabled: bool = false
@export_range(0, 100, 1)
var charged_damage_bonus: int = 0

## Rank data is filled into each launch snapshot by BallLauncher.
var impact_rank: int = 0
var charge_rank: int = 0
var pressure_rank: int = 0
var heat_rank: int = 0
var magnet_rank: int = 0
var has_forge: bool = false
var splits_on_wall: bool = false
var is_fragment: bool = false
var heat_duration_bonus: float = 0.0
var heat_trail_damage: int = 1
var fragment_half_angle: float = 0.4
var fragment_damage: int = 1
var fragments_leave_heat: bool = false

## World (1), Damageable (8), and Destructible (32).
@export_flags_2d_physics
var collision_mask: int = 41

@export_range(0.0, 4.0, 0.1)
var collision_skin: float = 1.0

@export_range(0.01, 0.5, 0.01)
var collision_safe_margin: float = 0.08

@export_range(1, 4, 1)
var max_collisions_per_tick: int = 2
