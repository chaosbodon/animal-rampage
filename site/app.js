const HEROES = [
  {
    id: "shiba",
    name: "暴躁柴犬 · 阿柴",
    shortName: "阿柴",
    role: "重锤裂地 & 保龄球撞击",
    accent: "#F5A64A",
    tint: "#FFF1DD",
    idleImg: "./art/anim/hero_shiba_idle.png",
    happyImg: "./art/anim/hero_shiba_happy.png",
    ratings: { 生存: 4, 移速: 3, 爆发: 5, 控场: 5 },
    primary: {
      name: "气鼓鼓骨头重锤",
      desc: "挥出大范围骨头冲击波，每第 3 击砸出 360°「旺财裂地拍」震飞整片怪潮！"
    },
    skill: {
      name: "💨 铁头翻滚撞 (CD 3.0s)",
      desc: "化身烈焰柴犬毛球无敌冲撞击晕大群敌人；撞飞单车/小黄车威力 ×2.5！"
    },
    ult: {
      name: "🌪️ 拆家超级龙卷风",
      desc: "变大刮起持续 5.2 秒的飞毛骨头飓风，疯狂吸卷并抛飞整片噪音怪潮！"
    },
    passive: {
      name: "气鼓鼓叠层",
      desc: "撞碎城市物件或受击叠层「气鼓鼓」（最高 5 层，每层 +8% 攻速、+4% 移速）。"
    },
    loadouts: [
      { name: "🦴 旋风骨棒流（默认）", desc: "经典三连重锤骨棒 + 终结超大旋风斩，攻守兼备。" },
      { name: "🔥 烈焰拆迁锤（第二流派）", desc: "攻击范围 +28%、伤害 +18%，终结技在目标脚下埋下爆破贴纸炸弹！" }
    ],
    evolutions: [
      { name: "🌋 旺财双重裂地波", desc: "第 3 击范围 +28%，原地引爆第二道金色余震重击。" },
      { name: "🔥 烈焰保龄球轮滑", desc: "翻滚冲锋沿途布下 3 枚延时烈焰骨头爆弹。" },
      { name: "🌪️ 拆家超磁力飓风", desc: "龙卷风强力聚怪吸卷，3 倍威力自动甩飞单车！" }
    ],
    quips: ["嗷呜！别揉秃啦！", "走！撞飞整条街的喇叭！", "汪！我要冲向阳光大草地！", "摸摸头就不气了…才怪！"]
  },
  {
    id: "cat",
    name: "社恐橘猫 · 胖橘",
    shortName: "胖橘",
    role: "霓虹爪斩 & 鱼干轰炸",
    accent: "#FF9E5E",
    tint: "#FFF0E5",
    idleImg: "./art/anim/hero_cat_idle.png",
    happyImg: "./art/anim/hero_cat_happy.png",
    ratings: { 生存: 3, 移速: 4, 爆发: 5, 控场: 4 },
    primary: {
      name: "霓虹猫爪弧光斩",
      desc: "高频甩出大扇形穿透爪波，每第 4 击扔出巨型「黄金大咸鱼回旋斩」来回割草！"
    },
    skill: {
      name: "📦 钻快递箱奇袭 (CD 3.8s)",
      desc: "钻进纸箱无敌滑行令怪群失焦冒「?」；破箱瞬间甩出巨大暴击「猫爪三连斩」！"
    },
    ult: {
      name: "🐟 全城鱼干流星雨",
      desc: "召唤 18 条巨型香煎鱼干流星轰炸视野怪群，落地变身回血与经验小鱼干！"
    },
    passive: {
      name: "快递箱寻宝",
      desc: "打爆快递箱必掉双倍小鱼干；拾取范围超大，连击时暴击率飙升！"
    },
    loadouts: [
      { name: "🐟 瞬影鱼干爪（默认）", desc: "四连高速猫爪 + 回旋金鱼干，极速游走连击。" },
      { name: "⚡ 疾雷居合猫（第二流派）", desc: "攻速 +16%、暴击 +10%，每第 2 击额外掷出穿透雷电鱼镖！" }
    ],
    evolutions: [
      { name: "🐟 双鱼交叉回旋斩", desc: "第 4 击同时甩出 2 条斜角黄金大咸鱼交叉割草。" },
      { name: "📦 诱饵金枪鱼炸弹箱", desc: "钻箱原地留下炸弹箱，爆破重创失焦怪群并爆鱼干。" },
      { name: "⚡ 疾影破箱刷新术", desc: "破箱斩命中 ≥3 敌立刻返还 40% 冷却并获暴击移速爆发。" }
    ],
    quips: ["呼噜呼噜…勉强给你摸一下", "有小鱼干我就冲出城市喵", "外面太吵我要钻纸箱！", "喵呜~ 下巴再挠挠"]
  },
  {
    id: "hamster",
    name: "暴走仓鼠 · 团子",
    shortName: "团子",
    role: "瓜子风暴 & 彩虹弹珠",
    accent: "#F6C36B",
    tint: "#FFF8DE",
    idleImg: "./art/anim/hero_hamster_idle.png",
    happyImg: "./art/anim/hero_hamster_happy.png",
    ratings: { 生存: 3, 移速: 5, 爆发: 5, 控场: 3 },
    primary: {
      name: "扇形瓜子风暴",
      desc: "高速连吐 3~5 颗扇形香脆瓜子弹幕，每第 5 轮喷出一颗爆裂「超级黄金坚果」！"
    },
    skill: {
      name: "🌈 彩虹仓鼠球冲撞 (CD 3.3s)",
      desc: "套上彩虹仓鼠球高速撞穿怪潮并留下彩虹轨迹，撞击敌人和物件时四面爆射瓜子雨！"
    },
    ult: {
      name: "🌻 颊囊加特林大倾泻",
      desc: "360° 狂暴旋转倾泻 4.5 秒彩虹瓜子洪流，强力清扫整片噪音怪潮！"
    },
    passive: {
      name: "颊囊升级",
      desc: "每捡 20 个安静泡泡颊囊升级（最高 Lv.4），稳步提升瓜子数量与射速！"
    },
    loadouts: [
      { name: "🌻 瓜子机关枪（默认）", desc: "高射速瓜子扫射 + 第 5 击黄金巨坚果，火力压制。" },
      { name: "💥 爆破坚果炮（第二流派）", desc: "伤害 +20%、机关威力 +15%，第 5 击齐射 3 发高爆烤栗子炮弹！" }
    ],
    evolutions: [
      { name: "🌻 弹跳磁吸瓜子雨", desc: "普攻瓜子弹幕获得 +1 次自动寻敌弹射折射。" },
      { name: "🌈 永动彩虹弹珠王", desc: "仓鼠球伤害 +45%，每撞飞 1 名敌人延长球体持续时间。" },
      { name: "💥 颊囊自律环形炮", desc: "每第 3 轮普攻向四周 360° 喷射 8~12 颗香脆瓜子。" }
    ],
    quips: ["吱吱！腮帮里全是瓜子！", "别捏脸颊会喷出来的！", "跑轮启动！吱吱冲出城！", "圆滚滚撞翻一切~"]
  },
  {
    id: "capybara",
    name: "佛系水豚 · 豚豚",
    shortName: "豚豚",
    role: "弹射橘子 & 温泉清屏",
    accent: "#C99667",
    tint: "#F6EFE5",
    idleImg: "./art/anim/hero_capybara_idle.png",
    happyImg: "./art/anim/hero_capybara_happy.png",
    ratings: { 生存: 5, 移速: 3, 爆发: 4, 控场: 5 },
    primary: {
      name: "禅意弹射小橘子",
      desc: "头顶小橘子持续发射在怪群间 3 连弹射的橘子球，每第 3 击震出环形静音禅波！"
    },
    skill: {
      name: "♨️ 泡澡静音温泉 (CD 4.4s)",
      desc: "铺开超大冒热气的橘子温泉（4.4 秒），自身获护盾回血，入池怪群减速冒爱心狂掉血！"
    },
    ult: {
      name: "🍊 头顶巨橘曼陀罗镇压",
      desc: "巨橘从天镇压，绽放覆盖全屏的禅意曼陀罗波——清空敌方弹幕、爆降分贝并重创眩晕！"
    },
    passive: {
      name: "情绪非常稳定",
      desc: "高护甲稳如泰山；受击时头顶橘子「叮」地弹飞周围怪潮并狂降城市分贝。"
    },
    loadouts: [
      { name: "🍊 禅意弹跳橘（默认）", desc: "弹跳柚子橘 + 第 3 击静音冲击波，稳健降噪控场。" },
      { name: "♨️ 蒸汽大温泉（第二流派）", desc: "生命 +25、回血 +1.2/s、静音收益 +20%，第 3 击禅波额外回血！" }
    ],
    evolutions: [
      { name: "♨️ 随身移动橘子温泉", desc: "泡澡温泉随水豚脚步实时移动，持续时间 +1.5 秒。" },
      { name: "🍊 三连禅意弹射橘", desc: "普攻齐射 3 颗小橘子，共 5 连弹并高概率附加安抚。" },
      { name: "🪷 绝对静音折反镜", desc: "受击橘子「叮」或第 3 击禅波直接震碎敌方弹幕并回血。" }
    ],
    quips: ["嗯…情绪非常稳定。", "头顶的橘子不能掉哦。", "泡个温泉吧，别急。", "远离喧嚣，去草地发呆…"]
  }
];

const PROPS = [
  { img: "./art/prop_bike.svg", name: "共享单车 / 小黄车", desc: "撞飞当保龄球横扫怪潮！砸中噪音基站瞬间碎盾并轰掉 35% 血量。" },
  { img: "./art/prop_hydrant.svg", name: "红色消防栓", desc: "打爆喷出高压水柱冲散怪群、留减速水洼，狂降分贝助过载破盾。" },
  { img: "./art/prop_box.svg", name: "快递箱 & 噪音基站", desc: "拆毁带 70% 护盾的噪音基站推进主线；砸爆快递箱掉回血与磁铁。" },
  { img: "./art/prop_spring.svg", name: "弹簧井盖 & 樱花树", desc: "踩弹簧飞跃怪潮落地震晕；撞樱花树抖落花瓣雨魅惑怪群并降噪。" },
  { img: "./art/prop_boba.svg", name: "网红奶茶摊", desc: "喝下全糖奶茶立刻回血，进入 6 秒攻速超频爆发撕裂怪潮！" }
];

const ARCHETYPES = [
  { icon: "⚡", name: "雷暴过载", color: "#DDF0FF", t2: "满 3 层感电引爆增伤 +35% 并麻痹周围", t4: "每引爆 3 次感电劈下 3D 高压天雷柱" },
  { icon: "💥", name: "爆破拆迁", color: "#FFE8D6", t2: "爆破印记仅需 2 击即可提前范围轰炸", t4: "引爆弹出追击迷你爆弹，重创噪音基站" },
  { icon: "🌸", name: "静音禅意", color: "#DFF8EE", t2: "击杀安抚敌人额外降噪 -2.5 dB 并回血", t4: "每 6 秒展开 3D 莲华静音阵清空弹幕" },
  { icon: "🔥", name: "狂飙影袭", color: "#FFE3EC", t2: "按 [Space] 立刻爆发满暴击 3D 霓虹剑气", t4: "释放双道交叉 3D 十字绝影斩撕裂街道" }
];

const FUSIONS = [
  { name: "⚡💥 磁暴破城炮", desc: "雷暴≥2 + 爆破≥2：引爆感电敌人的爆破印记时降下电磁等离子天雷柱！" },
  { name: "⚡🌸 雷樱静音穹顶", desc: "雷暴≥2 + 静音≥2：绽放 3D 樱花雷电穹顶，粉碎弹幕、降噪并麻痹全屏！" },
  { name: "💥🔥 疾风连环轰", desc: "爆破≥2 + 狂飙≥2：高动能释放主动技沿途布下 3 枚延时残影爆弹！" },
  { name: "🌸🔥 花舞十字绝影", desc: "静音≥2 + 狂飙≥2：主动技同步斩出花舞十字绝影与樱花旋涡，回血降噪！" },
  { name: "⚡🔥 极速雷影连闪", desc: "雷暴≥2 + 狂飙≥2：瞬发雷影十字斩并返还 0.65 秒主动技冷却！" },
  { name: "💥🌸 莲华震荡破城", desc: "爆破≥2 + 静音≥2：绽放莲华爆破阵粉碎弹幕、狂降分贝并重创基站！" }
];

const BUDDIES = [
  { name: "滚球小刺猬", img: "./art/buddy_hedgehog.png", bg: "#F9EFE4", role: "高速弹球连撞", desc: "缩成金色尖刺球高速弹射穿行怪潮，连续撞飞并击晕大批噪音怪！", awaken: "★ 觉醒：双颗流星刺球联袂弹射，附加更强击晕与暴击" },
  { name: "泡泡大眼蛙", img: "./art/buddy_frog.png", bg: "#E5FAF2", role: "泡泡禁锢连爆", desc: "咕呱喷出一串彩虹大泡泡，炸裂产生范围冲击波并大幅减速整片怪群！", awaken: "★ 觉醒：喷出 4 颗大型彩虹泡泡矩阵，大幅扩大减速爆裂圈" },
  { name: "空投胡萝卜兔", img: "./art/buddy_bunny.png", bg: "#FFF1E6", role: "定点密集轰炸", desc: "锁定最密集的噪音怪堆，从天召唤爆裂大胡萝卜雨进行精准覆盖轰炸！", awaken: "★ 觉醒：4 枚巨型胡萝卜导弹齐射，附带广域眩晕冲击圈" },
  { name: "嘎嘎降噪鸭", img: "./art/buddy_duck.png", bg: "#FFF8DB", role: "飓风吹飞降噪", desc: "扑腾翅膀掀起宽阔薄荷静音飓风，吹飞贴脸怪群并大幅压低城市分贝！", awaken: "★ 觉醒：双股薄荷静音风暴横扫控场，高效压低分贝助破盾" },
  { name: "滚滚太极熊猫", img: "./art/buddy_panda.png", bg: "#EFFAF5", role: "震地重砸回血", desc: "抱头滚进怪堆砸出巨型震地波，重创眩晕怪群并有几率震出回血小点心！", awaken: "★ 觉醒：三连太极震地大波控场，每次必定震出回血零食" },
  { name: "闪电奶茶狐", img: "./art/buddy_fox.png", bg: "#F4ECFF", role: "珍珠连锁闪电", desc: "甩出在怪群间跳跃传导的全糖黑糖珍珠闪电链，一次电翻整片噪音怪！", awaken: "★ 觉醒：释放 8 连跳高压金雷闪电链，附带暴击与强力麻痹" }
];

const SYNERGIES = [
  { name: "⚡ 泡泡雷暴矩阵", desc: "泡泡蛙 + 闪电狐：泡泡炸裂引爆「立体雷暴新星」，向周围 5 敌传导金色连锁高压电弧并麻痹！" },
  { name: "💥 拆迁连锁空袭", desc: "滚球刺猬 + 胡萝卜兔：刺猬撞怪或踢飞单车时，自动呼叫「胡萝卜立体爆破空袭」连环炸场！" },
  { name: "🌸 莲华静音结界", desc: "降噪鸭 + 太极熊猫：每 9 秒联手展开「立体莲华结界」——吞噬敌方弹幕、震飞怪潮并回血！" },
  { name: "🔥 暴走合体冲锋", desc: "凑齐 3 位满编小伙伴：每次按 [Space] 主动技，全队按各自特性合体冲锋引爆协同冲击波！" }
];

const ENEMIES = [
  { type: "boss", name: "📻 广场舞低音炮之王", img: "./art/enemy_boss_boombox.png", desc: "砸毁 3 幕 6 座噪音基站后现身的终极追击 Boss！半血超频双螺旋弹幕，击溃即可冲向阳光大草地。" },
  { type: "boss", name: "🚇 早高峰地铁狂飙号", img: "./art/enemy_boss_subway.png", desc: "第 3 幕轮换终极 Boss！拉出鲜红轨道警戒线极速穿刺并召唤早高峰怪潮，善用冲刺切线反打。" },
  { type: "boss", name: "🚜 暴躁压路机工头", img: "./art/enemy_boss_roller.png", desc: "第 2 幕结束现身的施工霸主！高速压路冲锋 + 地震冲击波，半血暴走后连续双冲锋！" },
  { type: "mob", name: "叮铃小闹钟", img: "./art/enemy_alarm.png", desc: "成群结队蜂拥而来的基础扰民怪，数量庞大、成片割草超解压！" },
  { type: "mob", name: "滴滴外卖电驴怪", img: "./art/enemy_scooter.png", desc: "高速蛇皮穿行并鸣笛「哔哔!」，成群冲锋威胁极高！" },
  { type: "mob", name: "暴躁大声公", img: "./art/enemy_megaphone.png", desc: "在怪群外围蓄力齐射珊瑚红噪音音波弹幕！" },
  { type: "mob", name: "施工小电钻", img: "./art/enemy_drill.png", desc: "拉出黄黑警戒线后高速突进，撞晕它能打断冲锋！" },
  { type: "mob", name: "魔音蓝牙小音箱", img: "./art/enemy_speaker.png", desc: "释放紫色低音光环给周围大片怪物加速并狂涨分贝！" },
  { type: "mob", name: "暴躁红绿灯怪", img: "./art/enemy_traffic.png", desc: "在逃跑路线上投下「🚫 红灯禁行区」定时轰炸，逼迫灵巧走位！" },
  { type: "mob", name: "早高峰咖啡怪", img: "./art/enemy_coffee.png", desc: "重装厚血怪，砸爆会分裂出小闹钟并爆出丰厚经验泡泡！" },
  { type: "mob", name: "🚧 施工路障盾卫", img: "./art/enemy_barrier.png", desc: "正面架起蓝光施工盾减伤 65%！绕背、击晕或踢飞单车瞬间破防！" },
  { type: "mob", name: "🪩 广场舞领舞音箱", img: "./art/enemy_dancer_speaker.png", desc: "用霓虹声波连线增幅周围队友，优先秒杀可将连线怪全体震晕！" },
  { type: "mob", name: "🛸 霓虹航拍无人机", img: "./art/enemy_drone.png", desc: "高速游走并在锁定前拉出鲜红激光瞄准线，看清红线侧闪化解！" },
  { type: "mob", name: "🚛 早高峰洒水车", img: "./art/enemy_sprinkler.png", desc: "砸爆会迸发冰凉高压水浪，帮你狂降 8 dB 并冻慢周围怪群！" }
];

function createPetals() {
  const layer = document.getElementById("petalLayer");
  if (!layer) return;
  for (let i = 0; i < 16; i++) {
    const p = document.createElement("span");
    p.className = "petal";
    p.style.left = `${Math.random() * 100}%`;
    p.style.animationDuration = `${7 + Math.random() * 6}s`;
    p.style.animationDelay = `${-Math.random() * 10}s`;
    p.style.transform = `scale(${0.7 + Math.random() * 0.6})`;
    layer.appendChild(p);
  }
}

function renderParade() {
  const stage = document.getElementById("paradeStage");
  if (!stage) return;
  stage.innerHTML = "";

  HEROES.forEach((hero) => {
    const card = document.createElement("button");
    card.type = "button";
    card.className = "parade-pet";
    card.innerHTML = `
      <span class="speech-bubble"></span>
      <img class="parade-img" src="${hero.idleImg}" alt="${hero.name}" loading="lazy" />
      <span class="parade-name">${hero.shortName}</span>
      <span class="parade-role">${hero.role}</span>
    `;

    let quipIndex = 0;
    let timer = null;
    card.addEventListener("click", () => {
      const bubble = card.querySelector(".speech-bubble");
      const img = card.querySelector(".parade-img");
      bubble.textContent = hero.quips[quipIndex % hero.quips.length];
      quipIndex += 1;

      img.src = hero.happyImg;
      card.classList.remove("hopping");
      void card.offsetWidth;
      card.classList.add("hopping", "talking");

      if (timer) clearTimeout(timer);
      timer = setTimeout(() => {
        card.classList.remove("talking");
        img.src = hero.idleImg;
      }, 2200);
    });

    stage.appendChild(card);
  });
}

let activeHeroId = HEROES[0].id;

function renderHeroTabs() {
  const tabs = document.getElementById("heroTabs");
  if (!tabs) return;
  tabs.innerHTML = HEROES.map((h) => `
    <button
      type="button"
      class="hero-tab ${h.id === activeHeroId ? "active" : ""}"
      style="--tab-tint: ${h.tint}"
      data-hero="${h.id}"
      role="tab"
      aria-selected="${h.id === activeHeroId}"
    >
      <img src="${h.happyImg}" alt="${h.shortName}" />
      <div>
        <span class="hero-tab-title">${h.shortName}</span>
        <span class="hero-tab-sub">${h.role}</span>
      </div>
    </button>
  `).join("");

  tabs.querySelectorAll(".hero-tab").forEach((btn) => {
    btn.addEventListener("click", () => {
      activeHeroId = btn.dataset.hero;
      renderHeroTabs();
      renderHeroShowcase();
    });
  });
}

function renderHeroShowcase() {
  const box = document.getElementById("heroShowcase");
  if (!box) return;
  const h = HEROES.find((item) => item.id === activeHeroId) || HEROES[0];

  const ratingsHtml = Object.entries(h.ratings).map(([label, val]) => {
    const dots = Array.from({ length: 5 }, (_, idx) =>
      `<span class="rating-dot ${idx < val ? "filled" : ""}"></span>`
    ).join("");
    return `<div class="rating-row"><span>${label}</span><div class="rating-dots">${dots}</div></div>`;
  }).join("");

  box.innerHTML = `
    <div class="hero-detail-grid">
      <div class="hero-portrait-panel" style="--hero-tint: ${h.tint}; --hero-accent: ${h.accent}">
        <img
          class="hero-portrait-img"
          id="heroMainPortrait"
          src="${h.happyImg}"
          alt="${h.name}"
          title="点击切换表情"
        />
        <h3 class="hero-portrait-name">${h.name}</h3>
        <span class="hero-portrait-role">${h.role}</span>
        <div class="rating-list">${ratingsHtml}</div>
        <div class="hero-quote">“${h.quips[0]}”</div>
      </div>

      <div>
        <div class="skills-grid">
          <div class="skill-box">
            <div class="skill-head">
              <span class="skill-name">${h.primary.name}</span>
              <span class="skill-kind">普攻连招</span>
            </div>
            <p class="skill-desc">${h.primary.desc}</p>
          </div>
          <div class="skill-box">
            <div class="skill-head">
              <span class="skill-name">${h.skill.name}</span>
              <span class="skill-kind">Space 主动技</span>
            </div>
            <p class="skill-desc">${h.skill.desc}</p>
          </div>
          <div class="skill-box">
            <div class="skill-head">
              <span class="skill-name">${h.ult.name}</span>
              <span class="skill-kind">E 暴走大招</span>
            </div>
            <p class="skill-desc">${h.ult.desc}</p>
          </div>
          <div class="skill-box">
            <div class="skill-head">
              <span class="skill-name">${h.passive.name}</span>
              <span class="skill-kind">专属被动</span>
            </div>
            <p class="skill-desc">${h.passive.desc}</p>
          </div>
        </div>

        <div class="sub-block-title">🔄 双切换流派</div>
        <div class="loadout-row">
          ${h.loadouts.map((l) => `<div class="loadout-pill"><strong>${l.name}</strong><span>${l.desc}</span></div>`).join("")}
        </div>

        <div class="sub-block-title">✨ 形态质变进化池（3 选质变）</div>
        <div class="evo-row">
          ${h.evolutions.map((e) => `<div class="evo-pill"><strong>${e.name}</strong><span>${e.desc}</span></div>`).join("")}
        </div>
      </div>
    </div>
  `;

  const portrait = document.getElementById("heroMainPortrait");
  if (portrait) {
    let happy = true;
    portrait.addEventListener("click", () => {
      happy = !happy;
      portrait.src = happy ? h.happyImg : h.idleImg;
    });
  }
}

function renderStaticGrids() {
  const propsGrid = document.getElementById("propsGrid");
  if (propsGrid) {
    propsGrid.innerHTML = PROPS.map((p) => `
      <article class="prop-card">
        <img src="${p.img}" alt="${p.name}" loading="lazy" />
        <strong>${p.name}</strong>
        <p>${p.desc}</p>
      </article>
    `).join("");
  }

  const archGrid = document.getElementById("archetypeGrid");
  if (archGrid) {
    archGrid.innerHTML = ARCHETYPES.map((a) => `
      <article class="arch-card">
        <div class="arch-head">
          <span class="arch-icon" style="background: ${a.color}">${a.icon}</span>
          <h4>${a.name}</h4>
        </div>
        <p class="arch-tier"><strong>2 件：</strong>${a.t2}</p>
        <p class="arch-tier"><strong>4 件：</strong>${a.t4}</p>
      </article>
    `).join("");
  }

  const fusionGrid = document.getElementById("fusionGrid");
  if (fusionGrid) {
    fusionGrid.innerHTML = FUSIONS.map((f) => `
      <article class="fusion-card">
        <strong>${f.name}</strong>
        <p>${f.desc}</p>
      </article>
    `).join("");
  }

  const buddyGrid = document.getElementById("buddyGrid");
  if (buddyGrid) {
    buddyGrid.innerHTML = BUDDIES.map((b) => `
      <article class="buddy-card">
        <div class="buddy-top">
          <img class="buddy-avatar" style="background: ${b.bg}" src="${b.img}" alt="${b.name}" loading="lazy" />
          <div>
            <h4 class="buddy-name">${b.name}</h4>
            <span class="buddy-role">${b.role}</span>
          </div>
        </div>
        <p class="buddy-desc">${b.desc}</p>
        <div class="buddy-awaken">${b.awaken}</div>
      </article>
    `).join("");
  }

  const synergyGrid = document.getElementById("synergyGrid");
  if (synergyGrid) {
    synergyGrid.innerHTML = SYNERGIES.map((s) => `
      <article class="synergy-card">
        <strong>${s.name}</strong>
        <p>${s.desc}</p>
      </article>
    `).join("");
  }
}

function renderEnemies(filter = "boss") {
  const grid = document.getElementById("enemyGrid");
  if (!grid) return;
  const list = filter === "all" ? ENEMIES : ENEMIES.filter((e) => e.type === filter);
  grid.innerHTML = list.map((e) => `
    <article class="enemy-card ${e.type === "boss" ? "is-boss" : ""}">
      <img src="${e.img}" alt="${e.name}" loading="lazy" />
      <div>
        <h4>${e.name}</h4>
        <p>${e.desc}</p>
      </div>
    </article>
  `).join("");
}

function initEnemyFilter() {
  const bar = document.getElementById("enemyFilter");
  if (!bar) return;
  bar.querySelectorAll(".filter-btn").forEach((btn) => {
    btn.addEventListener("click", () => {
      bar.querySelectorAll(".filter-btn").forEach((b) => {
        b.classList.remove("active");
        b.setAttribute("aria-selected", "false");
      });
      btn.classList.add("active");
      btn.setAttribute("aria-selected", "true");
      renderEnemies(btn.dataset.filter);
    });
  });
}

document.addEventListener("DOMContentLoaded", () => {
  createPetals();
  renderParade();
  renderHeroTabs();
  renderHeroShowcase();
  renderStaticGrids();
  renderEnemies("boss");
  initEnemyFilter();
});
