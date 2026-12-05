# Independent Verification Rubrics (`animal-rampage`)

All criteria below are **opaque-box, binary (PASS/FAIL)**, and independent of internal code style. Every dimension specifies what must be true, explicit pass/fail thresholds, and observable verification evidence (automated E2E modules + runtime metrics).

---

## Part A — Roguelike Completeness & Playability Rubric

### Dimension 1: Core Loop Closure (核心循环闭环)
- **What Must Be True**:
  1. A complete standard run transitions cleanly: `TitleScreen` → `TitleSelectScreen` → `BattleArena` (Act 1 Towers 1–2 → Act 1 Supply Van → Act 2 Towers 3–4 + Evo Draft → Mid-Boss → Act 2 Supply Van → Act 3 Towers 5–6 → **Act 3 Pre-Boss Supply Van** → Final Boss → **Sunny Meadow Extraction Gate**) → `ResultScreen` → Retry / Change Hero / Title.
  2. Defeat/loss transitions cleanly to `ResultScreen`, persists meta-progress (`runs_played`, `sunflowers`, `hero_bond_xp`, `run_history`), and leaves no pause/input deadlock (`B08`).
  3. Unspent `quiet_coins` at run end convert into bonus Sunflowers (`coin_sunflower_bonus > 0` when `quiet_coins > 0`) displayed on `ResultScreen`.
- **Pass / Fail Criteria**:
  - **PASS**: Both Victory and Defeat runs complete end-to-end without script errors or crashes (`SaveManager.total_runs`, `player.combo_step`); Act 1, Act 2, and Act 3 Supply Vans spawn; Final Boss spawns a Sunny Meadow Extraction Gate before ending the run; unspent `quiet_coins > 0` produce `coin_sunflower_bonus > 0`; Retry starts a fresh run with zero orphan leaks.
  - **FAIL**: Any crash on Final Boss or Cat Alt Loadout; missing Act 3 Pre-Boss Supply Van; run auto-ends immediately on Boss kill without Extraction Gate; unspent `quiet_coins` yield `0` Sunflower bonus; or input/pause lock on `ResultScreen`.
- **Observable Verification Evidence**:
  - `tier1_boot_heroes_combat.gd` (`F1`), `tier1_builds_world_economy.gd` (`F7`), `tier4_scenarios.gd` Scenario 1 (3-Act Victory) & Scenario 2 (Defeat Meta-Loop).

---

### Dimension 2: Build & Strategy Variety (构筑与策略变化)
- **What Must Be True**:
  1. Orthogonal build axes compose cleanly: `4` Heroes × `2` Loadouts (`default`, `alt`) × `12` Hero Evolutions (isolated from normal BD pool) × `6` Buddies (`4` Synergies) × `4` BD Archetypes (`2pc`/`4pc` resonances) × `6` Duo Fusions × `10` Curse Relics.
  2. Every Lv.1 BD card (`bd_blast_sticker`, `bd_zen_lotus`, etc.) triggers reliably across all 4 heroes without requiring specific prior cards to function.
  3. Drafts never permanently hard-lock Slot 1 Buddy or starve BD variety; Curse Relics reside in dedicated Risk Shrines / Black-Market encounters with genuine tradeoffs (including `curse_loud_pride` negative `db_resist`); `full_parade` synergy delivers a distinct mechanical effect; `StreetShopModal` Slots A–D deduplicate against `shop_locked_items`.
- **Pass / Fail Criteria**:
  - **PASS**: All 6 Duo Fusions and 4 Archetype 2pc/4pc resonances activate with `is_proc = true` (0 infinite proc loops); `bd_blast_sticker` and `bd_zen_lotus` produce measurable combat triggers at Lv.1 on all 4 heroes; `curse_loud_pride` reduces `db_resist` below `0` (not clamped to `>= 0`); Risk Shrines offer Curse choices independently of normal level-up drafts; Shop Slot A–D never emits duplicate IDs when items are locked.
  - **FAIL**: Any Fusion unreachable, any Lv.1 BD card inert on a hero, `curse_loud_pride` drawback negated by clamping, duplicate shop items across locked slots, or `full_parade` indistinguishable from generic pulse.
- **Observable Verification Evidence**:
  - `tier1_builds_world_economy.gd` (`F4`, `F5`), `tier2_boundaries.gd` (soft caps, crit overflow, banish exhaustion), `tier3_pairwise.gd` (Hero × Loadout × Archetype × Fusion), `tier4_scenarios.gd` Scenario 3.

---

### Dimension 3: In-Run & Meta Feedback / Juice (局内外反馈)
- **What Must Be True**:
  1. `BattleHUD` clearly communicates City dB state (`<= 50` Quiet / `>= 80` Alarm), active temporary/passive buff stacks (`shiba_anger_stacks`, `hamster_cheek_puff`, `boba_buff_timer`, `hydrant_buff_timer`, `cat_shadow_buff_timer`), squad synergies, and objectives without overlapping panels or clipped labels.
  2. `ResultScreen` presents complete damage attribution (`hero`, `fusions`, `props`, `buddies`, `total`), Sunflower breakdown (including coin conversion), completed Bounties, newly unlocked Achievements, and Hero Bond progression.
  3. Meta screens (Workshop Upgrades, Wardrobe, Bounties, Codex, History) reflect completed runs accurately and expose post-cap Sunflower sinks.
- **Pass / Fail Criteria**:
  - **PASS**: `BattleHUD` renders active buff indicators when buffs are active (`get_hud_buffs()` / visible buff pills); `ResultScreen` displays non-zero multi-bucket damage breakdown and `coin_sunflower_bonus`; Codex records `enemy_kills_by_type`, `discovered_fusions`, `discovered_evolutions`, and `run_history` (capped at `10`); repeatable post-cap Sunflower sinks remain purchasable after maxing 6 upgrades & 6 accessories.
  - **FAIL**: Active buffs invisible on HUD; `ResultScreen` omits damage attribution or coin conversion; Codex fails to record discoveries; or maxed Workshop leaves Sunflowers permanently unspendable.
- **Observable Verification Evidence**:
  - `tier1_meta_controls_stability.gd` (`F8`, `F9`), `tier4_scenarios.gd` Scenario 2 & Scenario 5.

---

### Dimension 4: Pacing & Numerical Balance (节奏与数值平衡)
- **What Must Be True**:
  1. Regular `SwarmDirector` pack spawns and surges pause/suppress during active Mid-Boss and Final Boss encounters so boss mechanics remain readable; at least 2 distinct Mid-Boss variants exist.
  2. All 4 Heroes maintain competitive DPS parity (Capybara vs melee Shiba/Cat, Hamster Ult vs peers), while hero damage remains the primary contributor (`hero` > individual buddy).
  3. Biome transitions at `1650px` (`commercial`) and `3250px` (`greenway`) enforce `150px` hysteresis; `SwarmDirector` street events & Risk Shrines are randomized across runs rather than strictly fixed `idx % 4`; soft caps (`MAX_DAMAGE_MULT = 2.45`, `MAX_CRIT_CHANCE = 0.62` -> 1:2 crit dmg, `get_combined_difficulty_mults()`) enforce bounded scaling.
- **Pass / Fail Criteria**:
  - **PASS**: While a Mid-Boss or Final Boss is active, `SwarmDirector` spawns `0` regular packs/surges; oscillating player position across `1650px ± 50px` triggers at most `1` biome transition; street event sequence varies across distinct seeds/runs; Hard+Asc5 combined enemy multipliers stay bounded within `[1.0..2.05]` HP / `[1.0..1.28]` speed; all 4 heroes achieve competitive baseline DPS (`min_hero_dps / max_hero_dps >= 0.50` across all 4 heroes under equal build/gear conditions).
  - **FAIL**: Regular waves/surges spawn during Boss fights; straddling `1650px` spams biome banners; event order is strictly deterministic `0->1->2->3`; or `min_hero_dps / max_hero_dps < 0.50` across all 4 heroes under equal build/gear conditions.
- **Observable Verification Evidence**:
  - `tier1_boot_heroes_combat.gd` (`F2`), `tier1_builds_world_economy.gd` (`F6`, `F7`), `tier2_boundaries.gd` (biome hysteresis, boss spawn suppression, soft-cap/difficulty bounds), `tier4_scenarios.gd` Scenario 1 & Scenario 4.

---

### Dimension 5: Replayability (重玩价值)
- **What Must Be True**:
  1. Ascension `0..5` unlocks sequentially starting from `max_ascension_unlocked == 0` (beating Lv.0 unlocks Lv.1, up to Lv.5) and scales enemy HP/speed, tower HP, dB drift, elite rate, and Sunflower rewards.
  2. `3` Game Modes (`normal`, `hard`, `endless` with rotating bosses & loop scaling), `8` Hero Loadouts, rolling `Bounties` (11), `Achievements` (12), and `Codex` sustain multi-run progression.
  3. Post-cap repeatable Sunflower sinks (Starter Boon / Voucher / Overclock Blessing) grant tangible run value, and `TitleScreen` meadow petting Bond XP is capped against screen-reopen farming.
- **Pass / Fail Criteria**:
  - **PASS**: Fresh clean save starts with `max_ascension_unlocked == 0`; winning at Ascension `N` unlocks `N + 1` (returns `"ascension_unlocked": true`); `endless` mode increments `endless_loops` and rotates bosses without ending; repeatable post-cap Sunflower sinks deduct Sunflowers and apply starting run perks; reopening `TitleScreen` repeatedly cannot grant unbounded Bond XP.
  - **FAIL**: Clean save skips Lv.0 (`max_ascension_unlocked == 1` initially) or fails to unlock Lv.1 on Lv.0 win; `TitleScreen` revisit allows infinite Bond XP farming; or maxed Workshop has no repeatable spend option.
- **Observable Verification Evidence**:
  - `tier1_meta_controls_stability.gd` (`F8`), `tier2_boundaries.gd` (Ascension 0->1->5, Bond XP reopen cap), `tier3_pairwise.gd` (Mode × Ascension × Loadout), `tier4_scenarios.gd` Scenario 2.

---

## Part B — Controls & UX Rubric

### Dimension 1: Global UI Focus & Keyboard / Gamepad / Steam Deck Navigation
- **What Must Be True**:
  - `UITheme.style_button()` configures `Control.FOCUS_ALL` and a visible non-empty `"focus"` StyleBox (never `FOCUS_NONE` / `StyleBoxEmpty`).
  - Every interactive screen and modal (`TitleScreen`, `TitleSelectScreen`, `DraftModal`, `StreetShopModal`, `PauseModal`, `SettingsModal`, `ResultScreen`) supports full Keyboard (`Tab` / `Shift+Tab` / Arrow keys / `Enter` / `ESC`, plus Banish shortcut in `DraftModal`) and Gamepad (`D-Pad` / `A` / `B` / `X` / `Y` / `Start`) navigation without deadlocks.
- **Pass / Fail Criteria**:
  - **PASS**: All visible enabled `Button`s report `focus_mode == Control.FOCUS_ALL` and a non-`StyleBoxEmpty` `"focus"` override; pressing `ui_focus_next` / `KEY_TAB` / `JOY_BUTTON_DPAD_*` moves `Viewport.gui_get_focus_owner()` cleanly across buttons; `ui_accept` / `KEY_ENTER` / `JOY_BUTTON_A` activates the focused control; `B` / `ESC` closes active modals or backs out cleanly.
  - **FAIL**: Any interactive button has `FOCUS_NONE`, focus escapes behind an open modal, or any menu/modal cannot be operated end-to-end with keyboard-only or gamepad-only input.
- **Observable Verification Evidence**:
  - `tier1_meta_controls_stability.gd` (`F9`), `tier3_pairwise.gd`, `tier4_scenarios.gd` Scenario 5.

---

### Dimension 2: Keybinding Integrity & `physical_keycode` IME Safety
- **What Must Be True**:
  - All UI screens and `BattleArena` read `physical_keycode` (falling back safely if needed) so non-Latin / macOS IME input states never drop shortcuts.
  - `SettingsModal` rejects binding any action to `RESERVED_KEYS` or a key already bound to another action, displaying a clear conflict warning without mutating `SaveManager`.
  - `GameState.apply_custom_keybinds()` preserves multi-key defaults (`[KEY_E, KEY_Q]` for `ultimate_skill`) when an action is unmodified.
- **Pass / Fail Criteria**:
  - **PASS**: Injecting `InputEventKey` with `keycode = 0` and `physical_keycode = KEY_*` works across `TitleScreen`, `TitleSelectScreen`, `DraftModal`, `StreetShopModal`, `ResultScreen`, and `BattleArena`; attempting duplicate binding in `SettingsModal` fails cleanly and leaves prior bindings intact; default `ultimate_skill` retains both `KEY_E` and `KEY_Q`.
  - **FAIL**: `physical_keycode`-only events are ignored on any screen; two actions can be bound to the same physical key; or saving unrelated settings erases `KEY_Q` from `ultimate_skill`.
- **Observable Verification Evidence**:
  - `tier1_meta_controls_stability.gd` (`F9`), `tier2_boundaries.gd` (IME `keycode = 0`, duplicate keybind rejection, reserved keys).

---

### Dimension 3: Dynamic Key Prompts
- **What Must Be True**:
  - All visible key hints (`BattleHUD` skill/ult/aim buttons and tutorial prompts, `TitleSelectScreen` skill/ult/aim labels, `PauseModal` hints) query `GameState.get_action_key_label(...)` (supporting Keyboard, Mouse, and Gamepad formatting) rather than hardcoding `[Space]` / `[E]`.
- **Pass / Fail Criteria**:
  - **PASS**: After rebinding `active_skill` (e.g., to `KEY_F`) or `ultimate_skill` (e.g., to `KEY_C`), `TitleSelectScreen`, `BattleHUD` buttons & tutorial hints, and `PauseModal` hints immediately display `[F]` / `[C]` instead of stale `[Space]` / `[E]`.
  - **FAIL**: Any visible button or hint continues showing `[Space]` or `[E]` after rebinding.
- **Observable Verification Evidence**:
  - `tier1_meta_controls_stability.gd` (`F9`), `tier4_scenarios.gd` Scenario 5.

---

### Dimension 4: Manual Aim vs Auto Aim & Multi-Joypad R-Stick Intuition
- **What Must Be True**:
  - Under `manual_aim == true`, the player never auto-fires primary attacks when neither `MOUSE_BUTTON_LEFT` nor Right Stick (`> 0.25`) is active, even when enemies or breakable props are inside attack range.
  - Active skills (`trigger_active_skill`) aim toward cursor world position or Right Stick direction even while the player is moving.
  - Right Stick polling supports any connected/active joypad device (not hardcoded exclusively to device `0`), and the manual aim reticle is hidden whenever `_paused`, `_draft_open`, `_shop_open`, or `_run_ended`.
  - *(Headless Test Note)*: Under Godot `--headless`, synthetic `InputEventJoypadMotion` updates `Input.get_joy_axis(device, axis)` while `Input.get_connected_joypads()` returns `[]`. Multi-joypad R-stick polling must track active joypad devices from `InputEventJoypadMotion` or poll devices `0..3` as fallback rather than relying solely on `Input.get_connected_joypads()`.
- **Pass / Fail Criteria**:
  - **PASS**: With `manual_aim == true` and an enemy within primary range, zero primary projectiles/swings fire when LMB is unpressed and R-stick is centered; holding LMB or tilting R-stick `> 0.25` fires toward the aim vector; triggering `active_skill` while moving dashes along the mouse/R-stick aim vector; reticle is hidden while `StreetShopModal`, `DraftModal`, or `PauseModal` is open.
  - **FAIL**: Idle hero auto-fires in Manual Aim, active skill ignores mouse aim during movement, device `1` R-stick is ignored, or manual reticle remains visible over `StreetShopModal`.
- **Observable Verification Evidence**:
  - `tier1_boot_heroes_combat.gd` (`F3`), `tier2_boundaries.gd` (R-stick deadzone `0.25`, multi-device joypad, reticle visibility in shop), `tier3_pairwise.gd`, `tier4_scenarios.gd` Scenario 5.

---

### Dimension 5: Skill / Ult Re-Entry Guards & `0.15s` Input Buffering
- **What Must Be True**:
  - `trigger_active_skill()` cannot re-enter while an active skill stance (`shiba_roll_timer > 0`, `cat_box_timer > 0`, `hamster_ball_timer > 0`, `spring_air_timer > 0`) is already running.
  - Pressing `active_skill` or `ultimate_skill` within `0.15s` before cooldown/stance completes buffers the input and fires automatically on the first ready frame.
- **Pass / Fail Criteria**:
  - **PASS**: Triggering `active_skill` mid-stance does not reset timers or grant infinite invulnerability; pressing `active_skill` or `ultimate_skill` ~`0.08s` before ready triggers the ability automatically once cooldown expires without requiring a second press.
  - **FAIL**: Re-entry occurs mid-stance, or pre-ready press within `0.15s` is silently dropped.
- **Observable Verification Evidence**:
  - `tier1_boot_heroes_combat.gd` (`F3`), `tier2_boundaries.gd` (`0.15s` buffer edge vs `>0.20s` outside buffer window).

---

### Dimension 6: Modal Safety & Anti-Misclick Guards
- **What Must Be True**:
  - Clicking the backdrop outside the modal card on `PauseModal` or `SettingsModal` does **not** accidentally dismiss the modal (explicit Close/Resume button, `ESC`, or `JOY_BUTTON_B` required).
  - `DraftModal` and `StreetShopModal` enforce `_open_guard` (`0.25s`) on **both** keyboard/gamepad shortcuts AND `Button.pressed` mouse clicks so pop-in frames cannot trigger accidental buys/picks.
  - Supply Van proximity does not abruptly hijack gameplay mid-dodge without safe interaction / guard; locked `alt` loadout button in `TitleSelectScreen` has `disabled == true`.
- **Pass / Fail Criteria**:
  - **PASS**: Left-clicking outside `_card` on `PauseModal` or `SettingsModal` leaves the modal visible; clicking `DraftModal` pick/banish/reroll or `StreetShopModal` buy/lock/reroll/go within `< 0.25s` of opening has no effect (purchase/pick only succeeds after `>= 0.25s`); locked `alt` loadout button reports `btn.disabled == true`; Supply Van requires safe interaction or non-jarring entry.
  - **FAIL**: Backdrop click closes `PauseModal` or `SettingsModal`; immediate button click during modal pop-in buys or picks an item; or locked `alt` button reports `disabled == false`.
- **Observable Verification Evidence**:
  - `tier1_meta_controls_stability.gd` (`F9`), `tier2_boundaries.gd` (`_open_guard` <0.25s vs >=0.25s), `tier4_scenarios.gd` Scenario 5.

---

### Dimension 7: HUD Clarity, Mouse Filters & Non-Overlap at `1280x720`
- **What Must Be True**:
  - Non-interactive HUD layers (`BattleHUD` root, `_compass_overlay`, toast/tutorial containers) use `Control.MOUSE_FILTER_IGNORE` so they never swallow combat mouse aim/clicks.
  - At `1280x720`, active HUD elements (`_boss_panel`, `_toast_panel`, `_tutorial_panel`, corner HUD panels, action buttons) stay inside `(0, 0, 1280, 720)` with zero unintended `Rect2` overlap or clipped narrow labels.
- **Pass / Fail Criteria**:
  - **PASS**: Non-interactive HUD overlays report `mouse_filter == Control.MOUSE_FILTER_IGNORE`; when `_boss_panel` and `_toast_panel` or `_tutorial_panel` are simultaneously visible at `1280x720`, their `get_global_rect()` bounds do not intersect and stay within `Rect2(0, 0, 1280, 720)`.
  - **FAIL**: Any HUD overlay blocks left-click aiming (`MOUSE_FILTER_STOP`), any visible HUD panel clips outside `1280x720`, or `_toast_panel`/`_tutorial_panel` overlaps `_boss_panel`.
- **Observable Verification Evidence**:
  - `tier1_meta_controls_stability.gd` (`F9`), `tier4_scenarios.gd` Scenario 5.
