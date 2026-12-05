class_name DataCatalog
extends RefCounted

const ANIMALS := {
	"shiba": {
		"id": "shiba",
		"name": "暴躁柴犬 · 阿柴",
		"short_name": "阿柴",
		"role": "重锤裂地 & 保龄球撞击",
		"accent": Color("#F5A64A"),
		"bg_tint": Color("#FFF1DD"),
		"ratings": {"hp": 4, "spd": 3, "pwr": 5, "ctl": 5},
		"base_stats": {
			"max_hp": 125.0,
			"move_speed": 285.0,
			"damage": 1.12,
			"attack_speed": 1.0,
			"crit_chance": 0.12,
			"armor": 3.0,
			"pickup_range": 96.0,
			"skill_cd_mult": 0.80,
			"rage_gain": 1.15,
		},
		"primary_name": "气鼓鼓骨头重锤",
		"primary_desc": "挥出大范围骨头冲击波，每第 3 击砸出 360°「旺财裂地拍」震飞整片怪潮！",
		"skill_icon": "💨",
		"skill_name": "铁头翻滚撞",
		"skill_cd": 3.0,
		"skill_desc": "化身烈焰柴犬毛球无敌冲撞击晕大群敌人；撞飞单车/小黄车威力×2.5！",
		"ult_icon": "🌪️",
		"ult_name": "拆家超级龙卷风",
		"ult_desc": "变大刮起持续 5.2 秒的飞毛骨头飓风，疯狂吸卷并抛飞整片噪音怪潮！",
		"passive_desc": "撞碎城市物件或受击叠层「气鼓鼓」（最高 5 层，每层 +8% 攻速、+4% 移速）。",
		"pet_quips": ["嗷呜！别揉秃啦！", "走！撞飞整条街的喇叭！", "汪！我要冲向阳光大草地！", "摸摸头就不气了…才怪！"],
		"battle_quips": ["别按喇叭啦！", "全给我让开！", "一锤砸翻你们！", "好吵汪！"],
	},
	"cat": {
		"id": "cat",
		"name": "社恐橘猫 · 胖橘",
		"short_name": "胖橘",
		"role": "霓虹爪斩 & 鱼干轰炸",
		"accent": Color("#FF9E5E"),
		"bg_tint": Color("#FFF0E5"),
		"ratings": {"hp": 3, "spd": 4, "pwr": 5, "ctl": 4},
		"base_stats": {
			"max_hp": 110.0,
			"move_speed": 295.0,
			"damage": 1.08,
			"attack_speed": 1.12,
			"crit_chance": 0.18,
			"armor": 1.5,
			"pickup_range": 118.0,
			"skill_cd_mult": 0.90,
			"rage_gain": 1.05,
		},
		"primary_name": "霓虹猫爪弧光斩",
		"primary_desc": "高频甩出大扇形穿透爪波，每第 4 击扔出巨型「黄金大咸鱼回旋斩」来回割草！",
		"skill_icon": "📦",
		"skill_name": "钻快递箱奇袭",
		"skill_cd": 3.8,
		"skill_desc": "钻进纸箱无敌滑行令怪群失焦冒「?」；破箱瞬间甩出巨大暴击「猫爪三连斩」！",
		"ult_icon": "🐟",
		"ult_name": "全城鱼干流星雨",
		"ult_desc": "召唤 18 条巨型香煎鱼干流星轰炸视野怪群，落地变身回血与经验小鱼干！",
		"passive_desc": "打爆快递箱必掉双倍小鱼干；拾取范围超大，连击时暴击率飙升！",
		"pet_quips": ["呼噜呼噜…勉强给你摸一下", "有小鱼干我就冲出城市喵", "外面太吵我要钻纸箱！", "喵呜~ 下巴再挠挠"],
		"battle_quips": ["不要靠近社恐猫！", "吃我大咸鱼喵！", "躲进纸箱最安全~", "吵死喵了！"],
	},
	"hamster": {
		"id": "hamster",
		"name": "暴走仓鼠 · 团子",
		"short_name": "团子",
		"role": "瓜子风暴 & 彩虹弹珠",
		"accent": Color("#F6C36B"),
		"bg_tint": Color("#FFF8DE"),
		"ratings": {"hp": 3, "spd": 5, "pwr": 5, "ctl": 3},
		"base_stats": {
			"max_hp": 100.0,
			"move_speed": 320.0,
			"damage": 0.96,
			"attack_speed": 1.12,
			"crit_chance": 0.14,
			"armor": 1.0,
			"pickup_range": 104.0,
			"skill_cd_mult": 0.85,
			"rage_gain": 1.05,
		},
		"primary_name": "扇形瓜子风暴",
		"primary_desc": "高速连吐 3~5 颗扇形香脆瓜子弹幕，每第 5 轮喷出一颗爆裂「超级黄金坚果」！",
		"skill_icon": "🌈",
		"skill_name": "彩虹仓鼠球冲撞",
		"skill_cd": 3.3,
		"skill_desc": "套上彩虹仓鼠球高速撞穿怪潮并留下彩虹轨迹，撞击敌人和物件时四面爆射瓜子雨！",
		"ult_icon": "🌻",
		"ult_name": "颊囊加特林大倾泻",
		"ult_desc": "360° 狂暴旋转倾泻 4.5 秒彩虹瓜子洪流，强力清扫整片噪音怪潮！",
		"passive_desc": "每捡 20 个安静泡泡颊囊升级（最高 Lv.4），稳步提升瓜子数量与射速！",
		"pet_quips": ["吱吱！腮帮里全是瓜子！", "别捏脸颊会喷出来的！", "跑轮启动！吱吱冲出城！", "圆滚滚撞翻一切~"],
		"battle_quips": ["瓜子风暴全给你！", "弹弹弹！吱吱！", "腮帮塞爆啦！", "谁也追不上团子！"],
	},
	"capybara": {
		"id": "capybara",
		"name": "佛系水豚 · 豚豚",
		"short_name": "豚豚",
		"role": "弹射橘子 & 温泉清屏",
		"accent": Color("#C99667"),
		"bg_tint": Color("#F6EFE5"),
		"ratings": {"hp": 5, "spd": 3, "pwr": 4, "ctl": 5},
		"base_stats": {
			"max_hp": 145.0,
			"move_speed": 265.0,
			"damage": 1.06,
			"attack_speed": 1.02,
			"crit_chance": 0.10,
			"armor": 4.0,
			"pickup_range": 98.0,
			"skill_cd_mult": 0.95,
			"rage_gain": 1.2,
		},
		"primary_name": "禅意弹射小橘子",
		"primary_desc": "头顶小橘子持续发射在怪群间 3 连弹射的橘子球，每第 3 击震出环形静音禅波！",
		"skill_icon": "♨️",
		"skill_name": "泡澡静音温泉",
		"skill_cd": 4.4,
		"skill_desc": "铺开超大冒热气的橘子温泉（4.4秒），自身获护盾回血，入池怪群减速冒爱心狂掉血！",
		"ult_icon": "🍊",
		"ult_name": "头顶巨橘曼陀罗镇压",
		"ult_desc": "巨橘从天镇压，绽放覆盖全屏的禅意曼陀罗波——清空敌方弹幕、爆降分贝并重创眩晕！",
		"passive_desc": "高护甲稳如泰山；受击时头顶橘子「叮」地弹飞周围怪潮并狂降城市分贝。",
		"pet_quips": ["嗯…情绪非常稳定。", "头顶的橘子不能掉哦。", "泡个温泉吧，别急。", "远离喧嚣，去草地发呆…"],
		"battle_quips": ["请保持安静。", "橘子已就位。", "一起泡澡吧…", "心静自然凉。"],
	},
}

const ANIMAL_ORDER := ["shiba", "cat", "hamster", "capybara"]

# ==============================================================================
# OUR SIGNATURE SYSTEM: 6 BOUNCING STAMPEDE SQUAD BUDDIES (NO ORBITING WEAPONS!)
# ==============================================================================

const BUDDIES := {
	"hedgehog": {
		"id": "hedgehog",
		"name": "滚球小刺猬",
		"icon": "🦔",
		"color": Color("#C69B7B"),
		"accent": Color("#FFB703"),
		"role": "高速弹球连撞",
		"desc": "缩成金色尖刺球高速弹射穿行怪潮，连续撞飞并击晕大批噪音怪！",
		"awaken_desc": "★ 觉醒：双颗流星刺球联袂弹射，附加更强击晕与暴击！",
		"cooldown": 2.8,
		"damage": 22.0,
	},
	"frog": {
		"id": "frog",
		"name": "泡泡大眼蛙",
		"icon": "🐸",
		"color": Color("#7ED9B8"),
		"accent": Color("#7CC6FE"),
		"role": "泡泡禁锢连爆",
		"desc": "咕呱喷出一串彩虹大泡泡，炸裂产生范围冲击波并大幅减速整片怪群！",
		"awaken_desc": "★ 觉醒：喷出 4 颗大型彩虹泡泡矩阵，大幅扩大减速爆裂圈！",
		"cooldown": 3.0,
		"damage": 18.0,
	},
	"bunny": {
		"id": "bunny",
		"name": "空投胡萝卜兔",
		"icon": "🐰",
		"color": Color("#FFF5EC"),
		"accent": Color("#FF8C42"),
		"role": "定点密集轰炸",
		"desc": "锁定最密集的噪音怪堆，从天召唤爆裂大胡萝卜雨进行精准覆盖轰炸！",
		"awaken_desc": "★ 觉醒：4 枚巨型胡萝卜导弹齐射，附带广域眩晕冲击圈！",
		"cooldown": 3.3,
		"damage": 28.0,
	},
	"duck": {
		"id": "duck",
		"name": "嘎嘎降噪鸭",
		"icon": "🦆",
		"color": Color("#FFE082"),
		"accent": Color("#64C987"),
		"role": "飓风吹飞降噪",
		"desc": "扑腾翅膀掀起宽阔薄荷静音飓风，吹飞贴脸怪群并大幅压低城市分贝！",
		"awaken_desc": "★ 觉醒：双股薄荷静音风暴横扫控场，高效压低分贝助破基站护盾！",
		"cooldown": 3.0,
		"damage": 18.0,
	},
	"panda": {
		"id": "panda",
		"name": "滚滚太极熊猫",
		"icon": "🐼",
		"color": Color("#FFFDF8"),
		"accent": Color("#7ED9B8"),
		"role": "震地重砸回血",
		"desc": "抱头滚进怪堆砸出巨型震地波，重创眩晕怪群并有几率震出回血小点心！",
		"awaken_desc": "★ 觉醒：三连太极震地大波控场，每次必定震出回血零食！",
		"cooldown": 3.6,
		"damage": 32.0,
	},
	"fox": {
		"id": "fox",
		"name": "闪电奶茶狐",
		"icon": "🦊",
		"color": Color("#FF9E5E"),
		"accent": Color("#C5A3FF"),
		"role": "珍珠连锁闪电",
		"desc": "甩出在怪群间跳跃传导的全糖黑糖珍珠闪电链，一次电翻整片噪音怪！",
		"awaken_desc": "★ 觉醒：释放 8 连跳高压金雷闪电链，附带暴击与强力麻痹！",
		"cooldown": 2.8,
		"damage": 18.0,
	},
}

const BUDDY_IDS := ["hedgehog", "frog", "bunny", "duck", "panda", "fox"]

# ==============================================================================
# STAMPEDE SQUAD SYNERGY BONDS & THEMED DISTRICT NOISE TOWERS
# ==============================================================================

const SYNERGIES := [
	{
		"id": "bubble_zap",
		"icon": "⚡",
		"name": "泡泡雷暴矩阵",
		"req_buddies": ["frog", "fox"],
		"min_buddies": 0,
		"color": Color("#7CC6FE"),
		"desc": "泡泡蛙 + 闪电狐：泡泡炸裂引爆「立体雷暴新星」，向周围 5 敌传导金色连锁高压电弧并麻痹！",
	},
	{
		"id": "demo_crew",
		"icon": "💥",
		"name": "拆迁连锁空袭",
		"req_buddies": ["hedgehog", "bunny"],
		"min_buddies": 0,
		"color": Color("#FF8C42"),
		"desc": "滚球刺猬 + 胡萝卜兔：刺猬撞怪或你踢飞单车/小黄车时，自动呼叫「胡萝卜立体爆破空袭」连环炸场！",
	},
	{
		"id": "zen_spa",
		"icon": "🌸",
		"name": "莲华静音结界",
		"req_buddies": ["duck", "panda"],
		"min_buddies": 0,
		"color": Color("#64C987"),
		"desc": "降噪鸭 + 太极熊猫：每 9 秒联手展开「立体莲华结界」——吞噬所有敌方弹幕、震飞怪潮并持续回血！",
	},
	{
		"id": "full_parade",
		"icon": "🔥",
		"name": "暴走合体冲锋",
		"req_buddies": [],
		"min_buddies": 3,
		"color": Color("#FFB703"),
		"desc": "凑齐 3 位满编小伙伴：每次按 [Space] 主动技，全队按各自特性（感电/爆破/减速/降噪/回血/暴击）合体冲锋引爆协同冲击波！",
	},
]

const TOWER_PROFILES := [
	{"name": "📢 广场舞大喇叭塔", "guardian": "alarm", "guardian_name": "暴躁闹钟队长"},
	{"name": "🔔 早起连环催命塔", "guardian": "scooter", "guardian_name": "狂飙外卖头领"},
	{"name": "🚦 早高峰鸣笛中继站", "guardian": "drill", "guardian_name": "疯狂电钻工头"},
	{"name": "☕ 996 咖啡广播塔", "guardian": "coffee", "guardian_name": "重装特浓咖啡王"},
	{"name": "🎸 霓虹摇滚干扰塔", "guardian": "speaker", "guardian_name": "低音魔音领主"},
	{"name": "📻 终极静音前哨站", "guardian": "traffic", "guardian_name": "红绿灯交通总管"},
]

const HERO_ARCHETYPE := {
	"shiba": "blast",
	"cat": "rush",
	"hamster": "volt",
	"capybara": "zen",
}

const BUDDY_ARCHETYPE := {
	"fox": "volt",
	"frog": "volt",
	"bunny": "blast",
	"hedgehog": "rush",
	"duck": "zen",
	"panda": "zen",
}

const BD_ARCHETYPES := {
	"volt": {
		"id": "volt",
		"icon": "⚡",
		"name": "雷暴过载",
		"short": "雷暴",
		"color": Color("#5CAEFF"),
		"tier2_name": "连锁高压",
		"tier2_desc": "满 3 层「⚡感电」引爆伤害 +35% 并麻痹周围怪群",
		"tier4_name": "天降雷狱",
		"tier4_desc": "每引爆 3 次感电，立刻劈下「3D 高压天雷柱」轰穿整片怪潮！",
	},
	"blast": {
		"id": "blast",
		"icon": "💥",
		"name": "爆破拆迁",
		"short": "爆破",
		"color": Color("#FF8C42"),
		"tier2_name": "连锁引信",
		"tier2_desc": "命中带「💥爆破印记」敌人 2 次即可提前引爆范围轰炸",
		"tier4_name": "连环爆破潮",
		"tier4_desc": "印记引爆额外弹出 2 枚追击迷你爆弹，并对噪音基站额外重创！",
	},
	"zen": {
		"id": "zen",
		"icon": "🌸",
		"name": "静音禅意",
		"short": "静音",
		"color": Color("#64C987"),
		"tier2_name": "清风净噪",
		"tier2_desc": "带「🌸安抚」敌人阵亡额外降噪 -2.5 dB 并小幅回血",
		"tier4_name": "绝对静音域",
		"tier4_desc": "每 6 秒展开「3D 莲华静音阵」，清空弹幕、震飞怪潮并狂降分贝！",
	},
	"rush": {
		"id": "rush",
		"icon": "🔥",
		"name": "狂飙影袭",
		"short": "狂飙",
		"color": Color("#FF7AA2"),
		"tier2_name": "疾影连斩",
		"tier2_desc": "按 [Space] 主动技立刻爆发一记满暴击 3D 霓虹剑气",
		"tier4_name": "霓虹残影风暴",
		"tier4_desc": "按 [Space] 释放双道交叉「3D 十字绝影斩」撕裂整条街！",
	},
}

const ARCHETYPE_ORDER := ["volt", "blast", "zen", "rush"]

const DUO_FUSIONS := [
	{
		"id": "volt_blast",
		"req": ["volt", "blast"],
		"icon": "⚡💥",
		"name": "磁暴破城炮",
		"color": Color("#FFB703"),
		"desc": "雷暴≥2 + 爆破≥2：引爆带感电敌人的爆破印记时，降下「3D 电磁等离子天雷柱」，大范围轰杀并重创基站！",
	},
	{
		"id": "volt_zen",
		"req": ["volt", "zen"],
		"icon": "⚡🌸",
		"name": "雷樱静音穹顶",
		"color": Color("#7CC6FE"),
		"desc": "雷暴≥2 + 静音≥2：对安抚敌人触发感电引爆时，绽放「3D 樱花雷电穹顶」粉碎弹幕、降噪并麻痹全屏！",
	},
	{
		"id": "blast_rush",
		"req": ["blast", "rush"],
		"icon": "💥🔥",
		"name": "疾风连环轰",
		"color": Color("#FF7A6B"),
		"desc": "爆破≥2 + 狂飙≥2：高动能释放 [Space] 或极速走位暴击时，沿途布下 3 枚延时「3D 残影爆弹」连环炸翻追兵！",
	},
	{
		"id": "zen_rush",
		"req": ["zen", "rush"],
		"icon": "🌸🔥",
		"name": "花舞十字绝影",
		"color": Color("#FF8FAB"),
		"desc": "静音≥2 + 狂飙≥2：释放 [Space] 主动技同步斩出「3D 花舞十字绝影 + 樱花旋涡」，收割怪潮并瞬间回血降噪！",
	},
	{
		"id": "volt_rush",
		"req": ["volt", "rush"],
		"icon": "⚡🔥",
		"name": "极速雷影连闪",
		"color": Color("#7CC6FE"),
		"desc": "雷暴≥2 + 狂飙≥2：高动能触发感电引爆或释放 [Space] 主动技时，对周围 3 敌瞬发「3D 雷影十字斩」并返还 0.65 秒主动技冷却！",
	},
	{
		"id": "blast_zen",
		"req": ["blast", "zen"],
		"icon": "💥🌸",
		"name": "莲华震荡破城",
		"color": Color("#FFA552"),
		"desc": "爆破≥2 + 静音≥2：对带安抚敌人引爆爆破印记时，绽放「3D 莲华爆破阵」粉碎弹幕、狂降分贝并重创基站与怪潮！",
	},
]

const CARD_RARITIES := {
	1: {"tier": 1, "name": "普通", "badge": "1★ 普通", "mult": 1.00, "color": Color("#A89888"), "bg": Color("#FFFDF8")},
	2: {"tier": 2, "name": "精致", "badge": "2★ 精致", "mult": 1.25, "color": Color("#4FB894"), "bg": Color("#F1FCF5")},
	3: {"tier": 3, "name": "稀世", "badge": "3★ 稀世", "mult": 1.55, "color": Color("#4FA3E8"), "bg": Color("#EFF7FF")},
	4: {"tier": 4, "name": "传说", "badge": "4★ 传说", "mult": 1.90, "color": Color("#A26BFF"), "bg": Color("#F7F0FF")},
}

const HERO_UPGRADES := [
	# --- ⚡ 雷暴过载流 (Volt · 5 Cards) ---
	{"id": "bd_volt_claw", "archetype": "volt", "title": "高压感电爪套", "icon": "⚡", "color": Color("#5CAEFF"), "desc": "攻速 +12%；暴击与终结技挂「⚡感电」（随等级增叠层，上限 Lv.3）", "mods": {"attack_speed": 0.12}},
	{"id": "bd_volt_chain", "archetype": "volt", "title": "连锁高压导体", "icon": "🌩️", "color": Color("#7CC6FE"), "desc": "范围 +12%；终结技可挂「⚡感电」，满 3 层感电引爆「3D 雷暴新星」弹射 4 敌（上限 Lv.3）", "mods": {"area_mult": 0.12, "pickup_range": 14.0}},
	{"id": "bd_volt_overload", "archetype": "volt", "title": "静电过载增幅", "icon": "🔋", "color": Color("#9EC5FF"), "desc": "伤害 +12%、怒气 +18%；感电敌人承伤 +14%/24%/34%（上限 Lv.3）", "mods": {"damage": 0.12, "rage_gain": 0.18}},
	{"id": "bd_volt_arc", "archetype": "volt", "title": "特斯拉项圈", "icon": "🌀", "color": Color("#4FA3E8"), "desc": "暴击率 +6%、小队攻频 +12%；感电引爆范围扩大并充能大招（上限 Lv.3）", "mods": {"crit_chance": 0.06, "buddy_haste": 0.12}},
	{"id": "bd_volt_magnet", "archetype": "volt", "title": "电磁拾荒线圈", "icon": "🧲", "color": Color("#8ED6FF"), "desc": "拾取范围 +24、移速 +16、经验 +10%（上限 Lv.3）", "mods": {"pickup_range": 24.0, "move_speed": 16.0, "xp_mult": 0.10}},
	# --- 💥 爆破拆迁流 (Blast · 5 Cards) ---
	{"id": "bd_blast_sticker", "archetype": "blast", "title": "定时爆破贴纸", "icon": "💥", "color": Color("#FF8C42"), "desc": "伤害 +13%；终结技/技能/踢车挂「💥爆破印记」，命中 3 次或阵亡即引爆（Lv.2起暴击也能挂，爆破2件缩短为2击）", "mods": {"damage": 0.13}},
	{"id": "bd_blast_chain", "archetype": "blast", "title": "连锁殉爆引信", "icon": "🧨", "color": Color("#FF7A6B"), "desc": "最大生命 +22、护甲 +1.5；印记怪阵亡引爆「3D 爆破冲击」（上限 Lv.3）", "mods": {"max_hp": 22.0, "armor": 1.5, "instant_heal": 26.0}},
	{"id": "bd_blast_demo", "archetype": "blast", "title": "拆迁重炮增压", "icon": "🚧", "color": Color("#FFB703"), "desc": "范围 +14%、撞车威力 +45%；爆破对基站与 Boss 增伤 +22%/级（上限 Lv.3）", "mods": {"area_mult": 0.14, "prop_damage": 0.45}},
	{"id": "bd_blast_shrapnel", "archetype": "blast", "title": "糖衣破片礼炮", "icon": "🎆", "color": Color("#FFA552"), "desc": "伤害 +11%、暴击率 +6%、精英/Boss 伤害 +12%（上限 Lv.3）", "mods": {"damage": 0.11, "crit_chance": 0.06, "boss_dmg_mult": 0.12}},
	{"id": "bd_blast_bumper", "archetype": "blast", "title": "全钢防撞保险杠", "icon": "🚕", "color": Color("#FFD166"), "desc": "护甲 +2.2、撞车与机关威力 +38%、立刻回血 24（上限 Lv.3）", "mods": {"armor": 2.2, "prop_damage": 0.38, "instant_heal": 24.0}},
	# --- 🌸 静音禅意流 (Zen · 5 Cards) ---
	{"id": "bd_zen_breeze", "archetype": "zen", "title": "清风安抚花雨", "icon": "🌸", "color": Color("#64C987"), "desc": "回血 +1.2/秒；攻击高概率附加「🌸安抚」减速、敌噪减半并小幅降噪（随等级提概率与降噪，上限 Lv.3）", "mods": {"hp_regen": 1.2}},
	{"id": "bd_zen_lotus", "archetype": "zen", "title": "莲华回响绽放", "icon": "🪷", "color": Color("#7ED9B8"), "desc": "最大生命 +26、立刻回血 32；攻击有 18%~34% 概率附带「🌸安抚」，击杀安抚敌人绽放回血降噪花瓣波（上限 Lv.3）", "mods": {"max_hp": 26.0, "instant_heal": 32.0}},
	{"id": "bd_zen_calm", "archetype": "zen", "title": "禅意静音护盾", "icon": "🎐", "color": Color("#9AE5C8"), "desc": "护甲 +2、静音奖励 +40%；触发静音破防自动获 24~40 护盾（上限 Lv.3）", "mods": {"armor": 2.0, "silence_bonus": 0.40}},
	{"id": "bd_zen_earmuff", "archetype": "zen", "title": "绒毛隔音耳罩", "icon": "🎧", "color": Color("#5AC4A2"), "desc": "噪音抗性 +18%、最大生命 +20、范围 +10%（上限 Lv.3）", "mods": {"db_resist": 0.18, "max_hp": 20.0, "area_mult": 0.10}},
	{"id": "bd_zen_tea", "archetype": "zen", "title": "柚子清茶慢酌", "icon": "🍵", "color": Color("#A4E69E"), "desc": "回血 +1.0/秒、主动技冷却 -9%、经验 +12%（上限 Lv.3）", "mods": {"hp_regen": 1.0, "skill_cd_mult": -0.09, "xp_mult": 0.12}},
	# --- 🔥 狂飙影袭流 (Rush · 5 Cards) ---
	{"id": "bd_rush_blade", "archetype": "rush", "title": "霓虹影袭剑气", "icon": "🔥", "color": Color("#FF7AA2"), "desc": "暴击率 +7%、伤害 +10%；高动能暴击追加一道「3D 霓虹剑气」（上限 Lv.3）", "mods": {"crit_chance": 0.07, "damage": 0.10}},
	{"id": "bd_rush_tempo", "archetype": "rush", "title": "踩屎感极速连击", "icon": "👟", "color": Color("#FFD166"), "desc": "移速 +24、攻速 +12%；每 15 连击额外提供 +5%/级 暴击率（上限 Lv.3）", "mods": {"move_speed": 24.0, "attack_speed": 0.12}},
	{"id": "bd_rush_dash", "archetype": "rush", "title": "残影疾冲冷却", "icon": "💨", "color": Color("#FFA8C5"), "desc": "主动技冷却 -12%、小队频率 +12%；按 [Space] 留爆裂残影（上限 Lv.3）", "mods": {"skill_cd_mult": -0.12, "buddy_haste": 0.12}},
	{"id": "bd_rush_adrenaline", "archetype": "rush", "title": "全糖肾上腺素", "icon": "⚡", "color": Color("#FF6B8B"), "desc": "攻速 +15%、怒气获取 +20%、移速 +14（上限 Lv.3）", "mods": {"attack_speed": 0.15, "rage_gain": 0.20, "move_speed": 14.0}},
	{"id": "bd_rush_parade", "archetype": "rush", "title": "萌宠冲锋号角", "icon": "🎺", "color": Color("#FFB86C"), "desc": "小队攻频 +18%、暴击率 +6%、伤害 +9%（上限 Lv.3）", "mods": {"buddy_haste": 0.18, "crit_chance": 0.06, "damage": 0.09}},
	# --- 🎲 高风险高回报「变律遗物」 (Curse / Rule-Benders · 10 Cards, Max Lv.1) ---
	{"id": "curse_glass_cannon", "archetype": "curse", "max_rank": 1, "title": "玻璃大炮契约", "icon": "💎", "color": Color("#B983FF"), "desc": "【高风险遗物】全伤害 +32%、暴击率 +10%！代价：最大生命 -24（上限 Lv.1）", "mods": {"damage": 0.32, "crit_chance": 0.10, "max_hp": -24.0}},
	{"id": "curse_overdrive_db", "archetype": "curse", "max_rank": 1, "title": "超频暴走引擎", "icon": "🚨", "color": Color("#FF5964"), "desc": "【高风险遗物】怒气获取 +40%、移速 +26、攻速 +18%！代价：护甲 -2.0（上限 Lv.1）", "mods": {"rage_gain": 0.40, "move_speed": 26.0, "attack_speed": 0.18, "armor": -2.0}},
	{"id": "curse_berserk_magnet", "archetype": "curse", "max_rank": 1, "title": "贪婪磁暴核心", "icon": "🧲", "color": Color("#9B72FF"), "desc": "【高风险遗物】拾取范围 +55、经验 +28%、小队攻频 +20%！代价：自然回血 -0.6/秒（上限 Lv.1）", "mods": {"pickup_range": 55.0, "xp_mult": 0.28, "buddy_haste": 0.20, "hp_regen": -0.6}},
	{"id": "curse_boss_hunter", "archetype": "curse", "max_rank": 1, "title": "拆塔狂魔徽章", "icon": "👑", "color": Color("#F59E0B"), "desc": "【高风险遗物】对精英/基站/Boss 伤害 +35%、撞车威力 +55%！代价：主动技冷却 +12%（上限 Lv.1）", "mods": {"boss_dmg_mult": 0.35, "prop_damage": 0.55, "skill_cd_mult": 0.12}},
	{"id": "curse_lone_wolf", "archetype": "curse", "max_rank": 1, "title": "独行领袖协议", "icon": "🐺", "color": Color("#E86A8C"), "desc": "【高风险遗物】主角本体全面狂化：全伤害 +28%、攻速 +16%、主动冷却 -14%！代价：小队攻频 -32%（上限 Lv.1）", "mods": {"damage": 0.28, "attack_speed": 0.16, "skill_cd_mult": -0.14, "buddy_haste": -0.32}},
	{"id": "curse_blood_dash", "archetype": "curse", "max_rank": 1, "title": "燃血疾冲契约", "icon": "🩸", "color": Color("#FF5964"), "desc": "【高风险遗物】主动技冷却 -30%、全伤害 +18%！代价：每次按 [Space] 消耗 6 生命（不致死，上限 Lv.1）", "mods": {"skill_cd_mult": -0.30, "damage": 0.18}},
	{"id": "curse_loud_pride", "archetype": "curse", "max_rank": 1, "title": "摇滚分贝增幅器", "icon": "🎸", "color": Color("#FF8C42"), "desc": "【高风险遗物】暴击率 +14%、怒气获取 +35%、伤害 +16%！代价：噪音抗性 -25%（更易飙进高分贝，上限 Lv.1）", "mods": {"crit_chance": 0.14, "rage_gain": 0.35, "damage": 0.16, "db_resist": -0.25}},
	{"id": "curse_giant_claws", "archetype": "curse", "max_rank": 1, "title": "巨型毛爪增压", "icon": "🐾", "color": Color("#FFB703"), "desc": "【高风险遗物】攻击范围 +38%、伤害 +20%！代价：移速 -22（上限 Lv.1）", "mods": {"area_mult": 0.38, "damage": 0.20, "move_speed": -22.0}},
	{"id": "curse_coin_greed", "archetype": "curse", "max_rank": 1, "title": "黄金静音招财猫", "icon": "🪙", "color": Color("#FFD166"), "desc": "【高风险遗物】静音币掉落 +55%、经验 +18%、拾取范围 +36！代价：护甲 -2.2（上限 Lv.1）", "mods": {"coin_mult": 0.55, "xp_mult": 0.18, "pickup_range": 36.0, "armor": -2.2}},
	{"id": "curse_fragile_fury", "archetype": "curse", "max_rank": 1, "title": "狂暴连击核心", "icon": "⚔️", "color": Color("#FF7AA2"), "desc": "【高风险遗物】暴击率 +12%、攻速 +22%、精英/Boss 伤害 +25%！代价：最大生命 -28（上限 Lv.1）", "mods": {"crit_chance": 0.12, "attack_speed": 0.22, "boss_dmg_mult": 0.25, "max_hp": -28.0}},
]

# ==============================================================================
# ISOLATED HERO EVOLUTION POOL (3 TRANSFORMATIVE MECHANIC UPGRADES PER HERO!)
# Never dilutes normal BD card pool — offered at Lv.4 & Act 2 Completion!
# ==============================================================================

const HERO_EVOLUTIONS := {
	"shiba": [
		{
			"id": "evo_shiba_quake",
			"icon": "🌋",
			"title": "旺财双重裂地波",
			"color": Color("#FFB703"),
			"desc": "【形态质变】第 3 击「旺财裂地拍」范围 +28%，并在 0.26 秒后原地引爆第二道金色余震重击，大幅震晕怪潮！",
		},
		{
			"id": "evo_shiba_flame_roll",
			"icon": "🔥",
			"title": "烈焰保龄球轮滑",
			"color": Color("#FF7A6B"),
			"desc": "【形态质变】「铁头翻滚撞」持续时间延长 +0.18 秒，冲锋沿途自动布下 3 枚延时烈焰骨头爆弹炸翻追兵！",
		},
		{
			"id": "evo_shiba_vortex_pull",
			"icon": "🌪️",
			"title": "拆家超磁力飓风",
			"color": Color("#F5A64A"),
			"desc": "【形态质变】「拆家超级龙卷风」强力聚怪吸卷，伤害 +35% 并以 3 倍威力自动甩飞周围单车与小黄车！",
		},
	],
	"cat": [
		{
			"id": "evo_cat_twin_fish",
			"icon": "🐟",
			"title": "双鱼交叉回旋斩",
			"color": Color("#FFD166"),
			"desc": "【形态质变】第 4 击「黄金大咸鱼」同时甩出 2 条斜角巨型黄金咸鱼交叉往返割草，清潮效率翻倍！",
		},
		{
			"id": "evo_cat_box_bomb",
			"icon": "📦",
			"title": "诱饵金枪鱼炸弹箱",
			"color": Color("#FF8FAB"),
			"desc": "【形态质变】钻入快递箱瞬间在原地留下「诱饵炸弹箱」，1.1 秒后剧烈爆破重创失焦怪群并爆出回血小鱼干！",
		},
		{
			"id": "evo_cat_shadow_reset",
			"icon": "⚡",
			"title": "疾影破箱刷新术",
			"color": Color("#C5A3FF"),
			"desc": "【形态质变】破箱三连斩命中 ≥3 名敌人时立刻返还 40% 主动技冷却，并获 3 秒 +25% 暴击与移速爆发！",
		},
	],
	"hamster": [
		{
			"id": "evo_hamster_ricochet",
			"icon": "🌻",
			"title": "弹跳磁吸瓜子雨",
			"color": Color("#FFD166"),
			"desc": "【形态质变】普攻瓜子弹幕获得 +1 次自动寻敌弹射！密集怪潮中瓜子来回折射横扫整条街！",
		},
		{
			"id": "evo_hamster_mega_ball",
			"icon": "🌈",
			"title": "永动彩虹弹珠王",
			"color": Color("#7CC6FE"),
			"desc": "【形态质变】「彩虹仓鼠球」撞击伤害 +45%，每撞飞一名敌人延长球体时间 0.12 秒（单次最多 +0.8 秒）！",
		},
		{
			"id": "evo_hamster_auto_ring",
			"icon": "💥",
			"title": "颊囊自律环形炮",
			"color": Color("#FF9E5E"),
			"desc": "【形态质变】每第 3 轮普攻同步向四周 360° 自动喷射 8 颗香脆瓜子（颊囊 Lv.2+ 时升级为 12 颗）！",
		},
	],
	"capybara": [
		{
			"id": "evo_capy_mobile_onsen",
			"icon": "♨️",
			"title": "随身移动橘子温泉",
			"color": Color("#7ED9B8"),
			"desc": "【形态质变】「泡澡静音温泉」随水豚脚步实时移动跟随，持续时间 +1.5 秒，所到之处怪潮减速冒爱心狂掉血！",
		},
		{
			"id": "evo_capy_triple_yuzu",
			"icon": "🍊",
			"title": "三连禅意弹射橘",
			"color": Color("#FFA822"),
			"desc": "【形态质变】普攻齐射 3 颗弹射小橘子且弹跳次数 +2（共 5 连弹），每次弹射高概率附加「🌸安抚」降噪并传导感电！",
		},
		{
			"id": "evo_capy_zen_mirror",
			"icon": "🪷",
			"title": "绝对静音折反镜",
			"color": Color("#64C987"),
			"desc": "【形态质变】受击触发橘子「叮」或第 3 击禅波时，直接震碎范围内所有敌方噪音弹幕并立刻回血 +6！",
		},
	],
}

const ENEMY_GUIDE := [
	{"id": "alarm", "name": "叮铃小闹钟", "desc": "成群结队蜂拥而来的基础扰民怪，数量庞大、成片割草超解压！"},
	{"id": "scooter", "name": "滴滴外卖电驴怪", "desc": "高速蛇皮穿行并鸣笛「哔哔!」，成群冲锋威胁极高！"},
	{"id": "megaphone", "name": "暴躁大声公", "desc": "在怪群外围蓄力齐射珊瑚红噪音音波弹幕！"},
	{"id": "drill", "name": "施工小电钻", "desc": "拉出黄黑警戒线后高速突进，撞晕它能打断冲锋！"},
	{"id": "speaker", "name": "魔音蓝牙小音箱", "desc": "释放紫色低音光环给周围大片怪物加速并狂涨分贝！"},
	{"id": "traffic", "name": "暴躁红绿灯怪", "desc": "在逃跑路线上投下「🚫 红灯禁行区」定时轰炸，逼迫灵巧走位！"},
	{"id": "coffee", "name": "早高峰咖啡怪", "desc": "重装厚血怪，砸爆会分裂出小闹钟并爆出丰厚经验泡泡！"},
	{"id": "barrier", "name": "🚧 施工路障盾卫", "desc": "正面架起蓝光施工盾减伤 65%！绕背输出、打晕它或踢飞单车即可瞬间破防！"},
	{"id": "dancer_speaker", "name": "🪩 广场舞领舞音箱", "desc": "用霓虹声波连线增幅周围 3 只队友！优先秒杀它可将连线怪物全体震晕！"},
	{"id": "drone", "name": "🛸 霓虹航拍无人机", "desc": "高速游走并在锁定前拉出鲜红激光瞄准线，看清红线提前侧闪即可化解！"},
	{"id": "sprinkler", "name": "🚛 早高峰洒水车", "desc": "沿街道稳步推进的洒水重卡，砸爆它会迸发冰凉高压水浪帮玩家狂降 8 dB 并冻慢周围怪群！"},
	{"id": "boss_roller", "name": "🚜 暴躁压路机工头（中段Boss）", "desc": "第 2 幕结束现身的施工霸主！高速压路冲锋 + 地震冲击波，半血暴走后连续双冲锋！击败必爆史诗宝箱与静音币雨！"},
	{"id": "boss_crane", "name": "🏗️ 疯狂塔吊工长（中段Boss）", "desc": "第 2 幕轮换施工霸主！双臂旋转吊臂扫射铆钉 + 十字吊钩重锤坠落，半血狂暴双臂加速！击败必爆史诗宝箱与静音币雨！"},
	{"id": "boss_boombox", "name": "📻 广场舞低音炮之王", "desc": "砸毁 3 幕 6 座噪音基站后现身的终极追击 Boss！半血超频双螺旋弹幕，击溃即可冲向阳光大草地！"},
	{"id": "boss_subway", "name": "🚇 早高峰地铁狂飙号", "desc": "第 3 幕轮换终极 Boss！拉出鲜红轨道警戒线极速穿刺并召唤早高峰怪潮，善用冲刺切线反打！"},
]

const PROP_GUIDE := [
	{"id": "bike", "name": "【破盾爆发】共享单车 & 小黄车", "desc": "撞飞保龄球横扫怪潮！直接砸中「📢 噪音基站」可瞬间粉碎 70% 减伤护盾并轰掉 35% 血量，还能连锁引爆消防栓/快递箱！"},
	{"id": "hydrant", "name": "【控场降噪】红色消防栓", "desc": "打爆喷出高压水柱冲散怪潮、留减速水洼并狂降城市分贝；当分贝压至 ≤50 dB 时直接过载击碎附近基站护盾！"},
	{"id": "box", "name": "【攻坚目标】噪音基站 & 快递箱", "desc": "噪音基站初始自带「🛡️ 声波护盾(减伤70%)」，通过撞车/降噪≤50dB/击杀护卫破盾后全力拆毁！快递箱则爆回血与磁铁。"},
	{"id": "spring", "name": "【控场机动】弹簧井盖 & 樱花树", "desc": "踩弹簧井盖飞跃怪潮落地震晕；撞樱花树抖落花瓣雨魅惑怪群并大幅降噪助破基站护盾！"},
	{"id": "boba", "name": "【续航超频】网红奶茶摊", "desc": "喝下奶茶立刻回血并进入 6 秒全糖攻速超频爆发，配合满动能走位瞬间撕裂怪潮！"},
]

const COMIC_HIT_WORDS := ["啪!", "咚!", "嘘!", "安静!", "啵!", "闭嘴!", "静音!"]
const COMIC_CRIT_WORDS := ["超安静!!", "暴走重击!", "砸哑啦!!", "全屏静音!!"]

# ==============================================================================
# MILESTONE C2: 4 HERO ALTERNATE LOADOUTS (8 TOTAL PLAYSTYLES) & ASCENSION 0-5
# ==============================================================================

const HERO_LOADOUTS := {
	"shiba": {
		"default": {
			"id": "default", "icon": "🦴", "name": "旋风骨棒流 (默认)",
			"archetypes": ["blast", "rush"],
			"desc": "经典三连重锤骨棒 + 终结超大旋风斩，攻守兼备！",
			"mods": {},
		},
		"alt": {
			"id": "alt", "icon": "🔥", "name": "烈焰拆迁锤 (第二流派)",
			"archetypes": ["blast", "zen"],
			"desc": "【形态切换】攻击范围 +28%、伤害 +18%，每次终结技自动在目标脚下埋下一枚爆破贴纸炸弹！",
			"mods": {"damage": 0.18, "area_mult": 0.28},
		},
	},
	"cat": {
		"default": {
			"id": "default", "icon": "🐟", "name": "瞬影鱼干爪 (默认)",
			"archetypes": ["rush", "volt"],
			"desc": "四连高速猫爪 + 回旋金鱼干，极速游走连击！",
			"mods": {},
		},
		"alt": {
			"id": "alt", "icon": "⚡", "name": "疾雷居合猫 (第二流派)",
			"archetypes": ["volt", "rush"],
			"desc": "【形态切换】攻速 +16%、暴击 +10%，每第 2 击额外掷出穿透雷电鱼镖，终结技必劈溅射落雷！",
			"mods": {"attack_speed": 0.16, "crit_chance": 0.10},
		},
	},
	"hamster": {
		"default": {
			"id": "default", "icon": "🌻", "name": "瓜子机关枪 (默认)",
			"archetypes": ["volt", "blast"],
			"desc": "高射速瓜子扫射 + 第 5 击黄金巨坚果，火力压制！",
			"mods": {},
		},
		"alt": {
			"id": "alt", "icon": "💥", "name": "爆破坚果炮 (第二流派)",
			"archetypes": ["blast", "volt"],
			"desc": "【形态切换】伤害 +20%、机关威力 +15%，第 5 击齐射 3 发高爆烤栗子炮弹清场拆塔！",
			"mods": {"damage": 0.20, "prop_damage": 0.15},
		},
	},
	"capybara": {
		"default": {
			"id": "default", "icon": "🍊", "name": "禅意弹跳橘 (默认)",
			"archetypes": ["zen", "volt"],
			"desc": "弹跳柚子橘 + 第 3 击静音冲击波，稳健降噪控场！",
			"mods": {},
		},
		"alt": {
			"id": "alt", "icon": "♨️", "name": "蒸汽大温泉 (第二流派)",
			"archetypes": ["zen", "rush"],
			"desc": "【形态切换】生命 +25、回血 +1.2/s、静音收益 +20%，第 3 击禅波额外为自身回复 +5 生命并狂降分贝！",
			"mods": {"max_hp": 25.0, "hp_regen": 1.2, "silence_bonus": 0.20},
		},
	},
}

const ASCENSION_LEVELS := [
	{
		"level": 0, "icon": "🌿", "name": "Lv.0 宁静街区",
		"desc": "标准城市喧嚣度，体验原汁原味的毛绒大暴走！",
		"enemy_hp_mult": 1.00, "enemy_spd_mult": 1.00, "tower_hp_mult": 1.00,
		"db_drift": 0.0, "elite_bonus": 0.0, "sf_mult": 1.00, "color": Color("#7ED9B8"),
	},
	{
		"level": 1, "icon": "📢", "name": "Lv.1 早高峰加压",
		"desc": "怪血 +18% · 精英出没率 +35% · 🌻阳光花朵 ×1.20",
		"enemy_hp_mult": 1.18, "enemy_spd_mult": 1.04, "tower_hp_mult": 1.10,
		"db_drift": 0.35, "elite_bonus": 0.04, "sf_mult": 1.20, "color": Color("#7CC6FE"),
	},
	{
		"level": 2, "icon": "🚧", "name": "Lv.2 加固声波护盾",
		"desc": "基站血量 +28% · 怪移速 +9% · 🌻阳光花朵 ×1.40",
		"enemy_hp_mult": 1.28, "enemy_spd_mult": 1.09, "tower_hp_mult": 1.28,
		"db_drift": 0.70, "elite_bonus": 0.06, "sf_mult": 1.40, "color": Color("#FFD166"),
	},
	{
		"level": 3, "icon": "🔊", "name": "Lv.3 高频噪音漂移",
		"desc": "城市分贝持续自然上升 (+1.3/s) · 怪血 +36% · 🌻阳光花朵 ×1.65",
		"enemy_hp_mult": 1.36, "enemy_spd_mult": 1.12, "tower_hp_mult": 1.36,
		"db_drift": 1.30, "elite_bonus": 0.09, "sf_mult": 1.65, "color": Color("#FFA822"),
	},
	{
		"level": 4, "icon": "⚡", "name": "Lv.4 狂躁精英围城",
		"desc": "精英频出 (+12%) · Boss/怪群全面强化 · 🌻阳光花朵 ×1.95",
		"enemy_hp_mult": 1.48, "enemy_spd_mult": 1.16, "tower_hp_mult": 1.46,
		"db_drift": 1.65, "elite_bonus": 0.12, "sf_mult": 1.95, "color": Color("#FF7A6B"),
	},
	{
		"level": 5, "icon": "🔥", "name": "Lv.5 终极城市大暴走",
		"desc": "最高喧嚣挑战！怪血 +62% · 移速 +20% · 基站 +58% · 🌻阳光花朵 ×2.40",
		"enemy_hp_mult": 1.62, "enemy_spd_mult": 1.20, "tower_hp_mult": 1.58,
		"db_drift": 2.10, "elite_bonus": 0.15, "sf_mult": 2.40, "color": Color("#FF4D6D"),
	},
]


static func get_upgrade_max_rank(up_id: String) -> int:
	for up in HERO_UPGRADES:
		if String(up["id"]) == up_id:
			return int(up.get("max_rank", BalanceConfig.MAX_UPGRADE_RANK))
	return BalanceConfig.MAX_UPGRADE_RANK
