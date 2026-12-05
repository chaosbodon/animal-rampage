class_name BalanceConfig
extends RefCounted

# ==============================================================================
# SINGLE SOURCE OF TRUTH FOR ALL COMBAT, ECONOMY, WORLD & PERFORMANCE NUMBERS
# ==============================================================================
# DESIGN CONTRACT (4 CORE RULES):
# 1. Mainline Escape Axis: Downtown -> Commercial -> Cherry Greenway -> Boss Exit
#    with ground wayfinding chevrons always pointing to the active objective.
# 2. Tactical Tower Sonic Shield (70% DR): Break via (a) Kicking Bike/Taxi into
#    tower (shatters shield + 35% max HP blast), (b) Lowering City dB <= 50 via
#    Hydrant/Cherry Tree, or (c) Defeating the Tower's Elite Guardian.
# 3. Coherent City dB Risk/Reward:
#    - High dB (>= 80): Noise Alarm! Enemies +15% speed, Player +15% Crit & +40% Rage.
#    - Low  dB (<= 50): Quiet Breakthrough! Breaks nearby Tower Shield + Heal/XP Breeze.
# 4. Hero-First DPS Ratio: Hero deals ~60-65% DPS, 3-Buddy Squad deals ~35-40% DPS
#    (scaled 35%..100% by active Kinetic Momentum).
# ==============================================================================

# --- World & Spatial Progression (3-Act Radial Districts: 2 Towers per Act = 6 Towers -> Boss!) ---
const TILE_PX := 256.0
const BIOME_COMMERCIAL_RADIUS := 1650.0 # Act 1 Downtown Residential -> Act 2 Commercial Crossroads
const BIOME_GREENWAY_RADIUS := 3250.0   # Act 2 Commercial Crossroads -> Act 3 Suburban Cherry Greenway
const BIOME_HYSTERESIS_PX := 150.0      # Inward retreat buffer preventing 1px biome oscillation banners
const TARGET_TOWERS := 6
const TOWERS_PER_ACT := 2
const TOWER_DISTANCES := [850.0, 1420.0, 2050.0, 2750.0, 3450.0, 4150.0]
const EVO_DRAFT_LEVEL := 4              # Lv.4 grants isolated Hero Evolution 3-choice draft!
const EVO_DRAFT_TOWER_MILESTONE := 4    # Completing Act 2 (4th tower) grants 2nd Hero Evolution draft!

# --- Commercial Wide-Angle Dynamic Camera ---
const CAM_ZOOM_DEFAULT := 0.78          # +64% wider battlefield view (~1641x923 world px at 1280x720!)
const CAM_ZOOM_ULT := 0.74              # Smooth zoom-out during Ult / high-speed dash
const CAM_ZOOM_BOSS := 0.70             # Wide tactical Boss Arena framing
const CAM_LOOKAHEAD_PX := 18.0          # Subtle crisp forward sightline (never rubber-bands behind hero!)

# --- BD Build Archetype & Status Engine Limits ---
const MAX_SHOCK_STACKS := 3
const RESONANCE_TIER_1 := 2             # 2 archetype points -> Tier 1 Resonance
const RESONANCE_TIER_2 := 4             # 4 archetype points -> Tier 2 Keystone Resonance
const FUSION_REQ_POINTS := 2            # >= 2 points in TWO archetypes -> Cross-Archetype Duo Fusion!

# --- Noise Tower Sonic Shield Rules ---
const TOWER_SHIELD_DR := 0.70           # 70% damage reduction while Sonic Shield is intact
const TOWER_VEHICLE_BREAK_HP_PCT := 0.35 # Smashing a Bike/Taxi into a tower blasts 35% max HP + shatters shield!
const TOWER_QUIET_BREAK_RANGE := 540.0  # Lowering City dB <= 50 within 540px overloads & shatters shield!

# --- Active Play, Squad & Soft-Cap Scaling ---
const MAX_SQUAD_BUDDIES := 3            # Focused 3-buddy tactical team
const MAX_UPGRADE_RANK := 3             # Hard cap per hero upgrade card
const BASE_DRAFT_REROLLS := 3
const BASE_DRAFT_BANISHES := 2
const MAX_DAMAGE_MULT := 2.45           # Soft cap (overflow scales at 40% up to HARD_CAP, +endless overclock!)
const HARD_MAX_DAMAGE_MULT := 4.50
const MAX_ATTACK_SPEED := 2.15          # Soft cap (overflow scales at 35% up to HARD_CAP)
const HARD_MAX_ATTACK_SPEED := 3.10
const MAX_CRIT_CHANCE := 0.62           # Excess crit chance converts 1:2 into bonus crit damage multiplier!
const CRIT_OVERFLOW_TO_DMG_RATIO := 2.0
const MAX_PICKUP_RANGE := 215.0         # Soft cap (overflow scales at 35% up to 310px)
const HARD_MAX_PICKUP_RANGE := 310.0
const MAX_AREA_MULT := 1.75             # Soft cap (overflow scales at 35% up to 2.25)
const HARD_MAX_AREA_MULT := 2.25
const MAX_BUDDY_HASTE := 1.80           # Soft cap (overflow scales at 35% up to 2.45)
const HARD_MAX_BUDDY_HASTE := 2.45
const AFK_WARN_SECONDS := 2.8           # Standing still >2.8s drops Momentum & summons Red-Light Warning Strikes!

# --- Crisp Ultimate & Rage Economy (~20-25s real cycle, rewarding active play!) ---
const MAX_RAGE := 100.0
const ULT_HARD_COOLDOWN := 6.0          # Short 6s post-Ult breather before Rage charges again
const RAGE_PER_NORMAL_KILL := 1.8       # Ult kills give 0.0 rage
const RAGE_PER_PROP_BREAK := 7.0        # Rewarding active city prop smashing
const RAGE_PER_SHIELD_BREAK := 18.0     # Huge payoff for breaking a Tower Sonic Shield!
const RAGE_ON_DAMAGE_TAKEN := 10.0
const RAGE_PER_SEC_HIGH_DB := 1.4
const MAX_RAGE_PER_SEC_FROM_KILLS := 7.5

# --- Smooth 3-Act 7-9 Minute Leveling Curve (~12-15 drafts per run, ZERO popup spam!) ---
const XP_TABLE := [
	45.0,   # Lv 1 -> 2
	105.0,  # Lv 2 -> 3
	190.0,  # Lv 3 -> 4 (Triggers 1st Hero Evolution!)
	300.0,  # Lv 4 -> 5
	440.0,  # Lv 5 -> 6
	610.0,  # Lv 6 -> 7
	810.0,  # Lv 7 -> 8
	1040.0, # Lv 8 -> 9
	1300.0, # Lv 9 -> 10
	1600.0, # Lv 10 -> 11
	1940.0, # Lv 11 -> 12
	2320.0, # Lv 12 -> 13
]
const DRAFT_GRACE_SECONDS := 4.5        # Breather between queued drafts (never discards queued drafts!)
const MAX_GROUND_PICKUPS := 55

# --- High-Density Swarm & Performance Budgets (SpatialGrid + Dynamic QuadBatcher -> Locked 60 FPS!) ---
const BASE_MAX_ENEMIES := 40
const CAP_MAX_ENEMIES := 115
const SURGE_INTERVAL := 30.0
const MAX_VFX_TEXTS := 18
const MAX_VFX_PARTICLES := 125
const MAX_VFX_RINGS := 18
const MAX_VFX_SPRITES := 34
const MAX_VFX_AFTERIMAGES := 12

# --- Coherent City Decibel Thresholds (Logarithmic curve stays dynamic even with 100+ enemies!) ---
const DB_MIN := 30.0
const DB_MAX := 120.0
const DB_QUIET_THRESHOLD := 50.0        # Quiet Breakthrough: breaks nearby Tower Shield + Heal/XP Breeze
const DB_FEVER_THRESHOLD := 80.0        # Noise Alarm (High Risk / High Reward): Enemies +15% spd, Player +15% crit & +40% rage
const SILENCE_REWARD_COOLDOWN := 14.0


static func compute_target_db(active_noise: float) -> float:
	# Logarithmic saturation curve:
	# - 0 noise -> 42 dB
	# - 15 noise (sparse) -> ~66 dB
	# - 45 noise (medium swarm) -> ~83 dB
	# - 110 noise (100+ fodder horde) -> ~102 dB (Hydrant -18 / Cherry Tree -24 can STILL break <=50 dB!)
	if active_noise <= 0.0:
		return 42.0
	return clampf(42.0 + log(1.0 + active_noise * 0.16) * 20.5, DB_MIN, DB_MAX)


static func get_xp_for_level(lv: int) -> float:
	var idx := maxi(0, lv - 1)
	if idx < XP_TABLE.size():
		return XP_TABLE[idx]
	var extra := idx - XP_TABLE.size() + 1
	return XP_TABLE[XP_TABLE.size() - 1] + float(extra) * 320.0


static func apply_soft_cap(raw: float, soft_cap: float, hard_cap: float, overflow_ratio: float = 0.35) -> float:
	if raw <= soft_cap:
		return raw
	return minf(hard_cap, soft_cap + (raw - soft_cap) * overflow_ratio)


static func get_biome_at_pos(world_pos: Vector2) -> int:
	var r := world_pos.length()
	if r >= BIOME_GREENWAY_RADIUS:
		return 2
	elif r >= BIOME_COMMERCIAL_RADIUS:
		return 1
	return 0


static func get_biome_with_hysteresis(world_pos: Vector2, current_biome: int) -> int:
	var r := world_pos.length()
	if current_biome >= 2:
		if r < BIOME_COMMERCIAL_RADIUS - BIOME_HYSTERESIS_PX:
			return 0
		if r < BIOME_GREENWAY_RADIUS - BIOME_HYSTERESIS_PX:
			return 1
		return 2
	elif current_biome == 1:
		if r >= BIOME_GREENWAY_RADIUS:
			return 2
		if r < BIOME_COMMERCIAL_RADIUS - BIOME_HYSTERESIS_PX:
			return 0
		return 1
	return get_biome_at_pos(world_pos)


static func get_biome_name(biome: int) -> String:
	match biome:
		0: return I18n.t("喧闹居民街区", "Noisy Suburbs")
		1: return I18n.t("早高峰商业大道", "Rush-Hour Boulevard")
		_: return I18n.t("郊外樱花绿道", "Sakura Greenway")
