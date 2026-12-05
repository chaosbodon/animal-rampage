<div align="center">

<img src="assets/art/app_icon.png" alt="毛绒大暴走图标" width="110" />

# 毛绒大暴走：逃离喧嚣

**使用 Godot 4.7 打造的马卡龙绘本风俯视角动作肉鸽游戏**

[![在线游玩](https://img.shields.io/badge/%E6%B5%8F%E8%A7%88%E5%99%A8%E7%AB%8B%E5%8D%B3%E5%BC%80%E7%8E%A9-GitHub%20Pages-FFD166?style=for-the-badge&logo=githubpages&logoColor=4A3528)](https://chaosbodon.github.io/animal-rampage/?lang=zh)
[![直达游戏](https://img.shields.io/badge/%E7%9B%B4%E8%BE%BE%E7%BD%91%E9%A1%B5%E7%89%88-%E5%85%8D%E5%AE%89%E8%A3%85-7ED9B8?style=for-the-badge&logo=godotengine&logoColor=4A3528)](https://chaosbodon.github.io/animal-rampage/play/?lang=zh)
[![Deploy Web](https://github.com/chaosbodon/animal-rampage/actions/workflows/deploy-web.yml/badge.svg)](https://github.com/chaosbodon/animal-rampage/actions/workflows/deploy-web.yml)
![Godot 4.7](https://img.shields.io/badge/Engine-Godot%204.7-478CBF?style=flat-square&logo=godotengine&logoColor=white)

[English](README.md) | **简体中文**

<br />

<img src="assets/art/bg_title.png" alt="毛绒大暴走封面图" width="820" />

</div>

---

## 游戏简介

受够了早高峰电驴、广场舞大喇叭和 996 催命闹钟？
在 **《毛绒大暴走：逃离喧嚣》(Animal Rampage)** 中，扮演柴犬、橘猫、仓鼠或水豚，组建 3 席会弹跳的萌宠暴走小队，在无边界城市街道中撞飞共享单车、打爆消防栓压低分贝、拆毁 6 座噪音基站并击败终极 Boss，一路逃往**阳光大草地**！

- **游戏官网（支持中英文切换）**：https://chaosbodon.github.io/animal-rampage/?lang=zh
- **浏览器在线直玩（免下载）**：https://chaosbodon.github.io/animal-rampage/play/?lang=zh

---

## 4 位毛绒主角

每位主角都拥有独特的本体连招、无敌主动技、清屏暴走大招、可解锁的**第二流派**（共 8 种战斗形态）以及 **3 项形态质变进化**：

| 主角 | 定位 | 专属主动技 (`Space` / 右键) | 暴走大招 (`E`) | 第二流派 |
| :---: | :--- | :--- | :--- | :--- |
| <img src="assets/art/anim/hero_shiba_happy.png" width="56" alt="阿柴" /><br/>**暴躁柴犬 · 阿柴** | 重锤裂地 & 保龄球撞击 | **铁头翻滚撞** — 烈焰无敌冲撞，撞飞单车/小黄车威力 ×2.5 | **拆家超级龙卷风** — 巨型飞毛骨头飓风吸卷抛飞怪潮 | **烈焰拆迁锤** — 范围 +28%，终结技埋爆破炸弹 |
| <img src="assets/art/anim/hero_cat_happy.png" width="56" alt="胖橘" /><br/>**社恐橘猫 · 胖橘** | 霓虹爪斩 & 鱼干轰炸 | **钻快递箱奇袭** — 无敌钻箱迷惑怪群，破箱暴击三连斩 | **全城鱼干流星雨** — 18 条巨型鱼干轰炸并化作回血经验 | **疾雷居合猫** — 穿透雷电鱼镖 + 终结落雷 |
| <img src="assets/art/anim/hero_hamster_happy.png" width="56" alt="团子" /><br/>**暴走仓鼠 · 团子** | 瓜子风暴 & 彩虹弹珠 | **彩虹仓鼠球冲撞** — 高速撞穿怪潮并四面爆射瓜子雨 | **颊囊加特林大倾泻** — 360° 狂暴彩虹瓜子洪流 | **爆破坚果炮** — 齐射 3 发高爆烤栗子炮弹 |
| <img src="assets/art/anim/hero_capybara_happy.png" width="56" alt="豚豚" /><br/>**佛系水豚 · 豚豚** | 弹射橘子 & 温泉清屏 | **泡澡静音温泉** — 护盾回血，入池怪群减速冒爱心狂掉血 | **头顶巨橘曼陀罗镇压** — 清空弹幕、爆降分贝并全屏眩晕 | **蒸汽大温泉** — 禅波额外回血并狂降分贝 |

---

## 核心特色

- **3 幕无边界出城主线**：沿 **喧闹居民街区 → 早高峰商业大道 → 郊外樱花绿道** 一路突围，拆毁 6 座带护盾的噪音基站，迎战轮换中段 Boss 与终极 Boss，幕间偶遇**街头盲盒补给车**与**黑市神龛**。
- **破盾因果链 & 城市分贝（dB）系统**：
  - 3 种破盾策略：撞飞路边单车/小黄车砸碎基站护盾（直爆 35% 血量）、打爆消防栓/撞樱花树压低分贝至 `≤ 50 dB` 触发**静音破防**，或击杀基站旁的护卫精英。
  - 分贝飙至 `≥ 80 dB` 触发**噪音警报**——怪潮更猛，但主角获得 **暴击 +15% & 怒气获取 +40%**。
- **3 席战术暴走小队**：从 6 位小伙伴（**滚球小刺猬**、**泡泡大眼蛙**、**空投胡萝卜兔**、**嘎嘎降噪鸭**、**滚滚太极熊猫**、**闪电奶茶狐**）中精选 3 位并肩冲锋，Lv.5 解锁终极觉醒，凑齐组合触发 **4 种小队羁绊**。
- **深度肉鸽构筑**：4 大构筑流派（雷暴 / 爆破 / 静音 / 狂飙）、6 大跨流派双核融合技、12 项专属形态进化、10 张高风险高回报「变律遗物」、选卡刷新与禁用。
- **局外成长与高难模式**：阳光工坊永久强化、实时穿戴饰品、局前祝福、悬赏与 12 项成就、困难模式、无尽循环以及 5 阶城市喧嚣度挑战。
- **全套中英双语 & 全设备操作**：支持英文（默认）与简体中文一键实时切换，原生适配键鼠、自定义改键与手柄操作。

---

## 操作方式

| 操作 | 键盘 / 鼠标 | 手柄 |
| :--- | :--- | :--- |
| 移动 | `W` `A` `S` `D` / 方向键 | 左摇杆 / 十字键 |
| 专属主动技 | `Space` / 鼠标右键 | `A` / `RB` |
| 暴走大招 | `E` / `Q` | `Y` / `LB` |
| 切换自动 / 手动瞄准 | `Tab` | `X` / `Back` |
| 交互（补给车 / 神龛） | `F` | `Y` |
| 开关战术小地图 | `M` | — |
| 选卡 / 刷新 / 禁用 | `1` `2` `3` / `R` / `X` | 方向键 + `A` / `Y` / `X` |
| 暂停 / 设置 | `Esc` | `Start` |

---

## 本地运行与测试

需要 **[Godot 4.7.2](https://godotengine.org/download/)**（Standard / GDScript 版本）：

```bash
git clone https://github.com/chaosbodon/animal-rampage.git
cd animal-rampage

# 启动游戏
godot --path .

# 运行无头回归测试套件（450+ 项断言）
godot --headless --path . res://tests/run_tests.tscn

# 运行端到端测试
godot --headless --path . res://tests/e2e/run_e2e.tscn
```

---

## 自动部署与字体许可

- 每次推送到 `main` 分支后，[`.github/workflows/deploy-web.yml`](.github/workflows/deploy-web.yml) 会自动导出单线程 WebGL2 版本并连同官网（`site/`）一起部署到 GitHub Pages。
- 项目内打包的开源字体（Noto Sans SC、得意黑 Smiley Sans、Twemoji Mozilla 彩色矢量 Emoji 字体）许可信息详见 [`assets/fonts/OFL_LICENSE.txt`](assets/fonts/OFL_LICENSE.txt)。
