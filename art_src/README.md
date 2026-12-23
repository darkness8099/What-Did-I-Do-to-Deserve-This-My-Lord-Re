# 预渲染素材的源文件

这里放用 [SpriteKiln](https://github.com/LucasJRamos/spritekiln)（MIT）渲染的魔物模型规格。Godot 不导入本目录（`.gdignore`）；渲染结果导出到 `res://assets/spritekiln/`，播放节点是 `res://addons/spritekiln/`（工具导出时自动装入的第三方插件，MIT，不需要在项目设置里启用）。

## 目录

- `spritekiln.toml`：工具的项目设置。
- `specs/characters/<名字>/<名字>.yaml`：一个模型一份规格。
- `specs/characters/*/out/`：渲染输出与缓存，不入库（见根目录 `.gitignore`）。
- `gen/<名字>/`：规格里由脚本写出来的部分（现在只有三级魔物的鳞甲）。

## 约定

- 每格 64 像素，帧尺寸 64。取景比例 `camera.scale` 决定魔物在帧里多大：苔是 0.036（一格一只），蚂蚁是 0.056（一格两只）。
- 侧视的模型用 `view: topdown` 加 `camera.pitch: 0`、`shadow: null`。不要写 `view: side`：它把方向限制为左右两个。
- 贴地爬的魔物分两份规格：`<名字>` 是 0° 侧视，只导出 `e`、`w`；`<名字>_top` 继承前者，只改相机为 90° 俯视，方向 `n`、`s`。两份共用骨骼和动作。
- 直立或不分腹背的魔物（如苔）只用一份规格，四个方向 `e, s, w, n` 都是 0° 侧视。固定不动的阶段（花苞、花）单独一份规格，只导出 `s`。
- 渲染时总是用 `--dirs` 写明方向；规格里的 `directions` 列表不一定生效。
- 颜色按材质固定，不能在一段动作里变色。发黄、闪白、消散这类效果在引擎里用 `scripts/fx/sprite_fx.gdshader` 做。
- 阶段转换不要求一个模型变成另一个：前一个模型演到交接姿势，后一个模型从同样的轮廓开始（苔的 `root_in` 接 `moss_plant` 的 `root`）。
- 食物、菌团等先不做进模型。

## 角色素材的做法

新美术采用 H 二维像素直绘。按 [项目分工](../AGENTS.md#长期分工和圆桌讨论)，由 Codex 出设计图并制作素材，用户分阶段审核，Claude 负责游戏接入和运行验证。下文保留给原有 SpriteKiln 素材维护使用。

### 原预渲染流程（2026-12-07）

1. 先出设计图，用户确认可以后，才进生成管线。没有确认过的设计图，不搭模型。
2. 进管线时把图里的元素融进像素造型：
   - 大的色块要分得清，位置和图上大致对应（哪里是铠甲、披风、袖子、裤子，各是什么颜色）。
   - 太细的花纹和小部件有个大致的样子就行，不追求逐一还原。
   - 姿势按游戏里的需要重新摆。立绘里武器、盾的位置和朝向不要照搬：照搬以后走路时朝向不对。
3. 工具的参考图步骤可以用：`spritekiln ref prep <图>` 抠主体、取色、量比例；`spritekiln ref compare <规格> <图> --dir s --no-pitch-correction` 叠轮廓比对（工具的标准是 0.65 以上合格）。侧视不做俯角修正，所以加 `--no-pitch-correction`。
4. 规格和审阅图在用户认可造型之前放在项目外，认可后再搬进本目录并导出。

5. 勇者的身材（2026-12-07 用户定）：一格内的 Q 版，两头身到两个半头身。设计图也按这个身材出。取景比例和帧的大小写在共用身体 `specs/characters/hero_base/hero_base.yaml` 里，所有勇者用同一个值。先用的是 0.040、帧 64（剑士站立高约 45 像素），放进场景后用户说在一格里太小、比苔还小；2026-12-07 改成 0.031、帧 96（站立高约 57 像素，从地面到一格的顶；帧比一格大，挥砍和倒下会伸出格子）。用户说这个高度可以，横向不足。同日量了原作单位的身形（记录在项目外），用户定了照原作的做法改：头不放大，躯干加宽，腿只留几个像素、两脚分开；身形和出手可以伸出格子，出手要伸进面前那一格。共用身体按这个改了（取景 0.0288、帧 160，站立高仍约 57 像素；出手是从上往下的一劈，刀光伸进面前一格约半格）。剑、盾怎么拿不照原作，按我们自己看着协调的来（用户 2026-12-07）。武器在手里的倾角用共用的 `weapon_pitch`，各职业的武器配件把它接到自己的 `pitch` 上。出手有三段（2026-12-08）：`attack` 打左右，`attack_down` 打正下方那格（正面看，朝下刺），`attack_up` 打正上方那格（背面看，跳起上挑）；同一段动作换个方向看，朝上、朝下是看不出伸进邻格的，所以另做。试验里由 `hero.gd` 按出手方向选用。

这套做法来自 `ART-009` 的两次试验（四个职业的两头身造型；照一张立绘做的骑士）。

## 重新渲染并导出

需要 Python 3.10 以上。工具装在任意虚拟环境里即可，不入库：

```powershell
python -m venv .venv; .venv\Scripts\pip install "spritekiln[fast]"
```

在本目录下执行（把 `..` 换成项目根目录的绝对路径也可以）：

```powershell
.venv\Scripts\spritekiln render specs/characters/ant/ant.yaml --dirs e,w
```

```powershell
.venv\Scripts\spritekiln render specs/characters/ant_top/ant_top.yaml
```

```powershell
.venv\Scripts\spritekiln godot specs/characters/ant/ant.yaml --project .. --dest assets/spritekiln
```

```powershell
.venv\Scripts\spritekiln godot specs/characters/ant_top/ant_top.yaml --project .. --dest assets/spritekiln
```

苔的两份规格：

```powershell
.venv\Scripts\spritekiln render specs/characters/moss/moss.yaml --dirs e,s,w,n
```

```powershell
.venv\Scripts\spritekiln render specs/characters/moss_plant/moss_plant.yaml --dirs s
```

导出命令与蚂蚁相同，把规格路径换掉即可。

勇者（各职业的规格都继承共用身体 `hero_base`，它自己不单独渲染）：

```powershell
.venv\Scripts\spritekiln render specs/characters/swordsman/swordsman.yaml --dirs e,s,w,n
```

```powershell
.venv\Scripts\spritekiln godot specs/characters/swordsman/swordsman.yaml --project .. --dest assets/spritekiln
```

战士同样两条，把 `swordsman` 换成 `warrior`：

```powershell
.venv\Scripts\spritekiln render specs/characters/warrior/warrior.yaml --dirs e,s,w,n
```

```powershell
.venv\Scripts\spritekiln godot specs/characters/warrior/warrior.yaml --project .. --dest assets/spritekiln
```

猎人同样两条，把 `warrior` 换成 `hunter`。猎人放的两种陷阱（`trap_stakes`、`trap_jaw`）是单方向的小物件，和猎人同一个相机比例：

```powershell
.venv\Scripts\spritekiln render specs/characters/trap_jaw/trap_jaw.yaml --dirs s
```

```powershell
.venv\Scripts\spritekiln godot specs/characters/trap_jaw/trap_jaw.yaml --project .. --dest assets/spritekiln
```

魔法师同样两条，把 `warrior` 换成 `mage`。勇者放在地上的火把和桶（`torch`、`barrel`）和陷阱一样是单方向的小物件，照陷阱那两条把名字换掉；各只有一段循环（`burn`、`fuse`）。

各职业自己的拿法和动作（共用身体不为某个职业改）：

- 武器怎么拿写在职业规格里武器配件的 `pitch` 上。战士的斧在 `weapon_pitch` 接近 0 时（站、走）按方向另加倾角：侧面看和剑一样斜向前，正面、背面看时立起来、刃面转向镜头（`pulse(yaw*sx, …)`）；出手时 `weapon_pitch` 的绝对值超过 0.5，就只跟共用动作走。武器指着镜头时是一团暗色，换材质没有用。
- 共用的某段动作不合适时，在职业规格的 `animations` 里把那一段整段重写（剑士的 `down`、战士的 `cast`）。举手的位置要在头的宽度以外（x 约 0.55），不然会被头挡住。

- 职业自己才有的动作另起名字加在职业规格里。猎人的 `place`、`place_stakes`、`place_jaw` 是把木桶、一捆木桩、折起的兽夹放到脚前：手里的东西是规格里按通道 `prop` 显示的部件；事件 `place` 落在东西离手后的第一帧，从这一帧起由游戏画它自己的物件（`hero.gd` 的 `PLACE_CLIPS`、`place_delay`）。
- 魔法师的杖另用一根不跟前臂转的骨头定方向（职业规格里重写配件的 `staff` 骨头，`inherit_rot: false`）：`weapon_pitch` 是向前倾多少，`staff_side` 是向侧面倾多少。她的出手三段、放技能、倒下都整段重写：不挥砍，杖头指向目标、光球闪一下（部件 `flare`，按通道 `flare` 显示），魔法弹由游戏画；事件和时间跟共用的出手一样。站和走只改了拿杖那只手的位置（在 `animations` 里只写要改的通道就行）。
- 猎人的 `down` 是朝前趴下（把共用那段前后反过来），背上的木桶才不会戳进地面。

勇者的换色和档的记号（`ART-010`）：一个职业只有一套图，每个勇者的主色和表示档的那一小块是游戏里换色换出来的。

- 要换色的部位在规格里各有自己的色带，颜色不能和别的部位共用：剑士的 `tunic`、`cape`（主色）和 `tier`、`tier_hem`（肩甲、披风下摆的边），战士的 `tunic` 和 `plume`（鬃冠），魔法师的 `tunic`、`hat`、`pants` 和 `gold`（全部饰边），猎人的 `hood`、`pants` 和 `tier`（短披肩）。
- 换成什么颜色写在 `hero_colors.py` 里（各职业五个主色、四个档的颜色）。改了它或改了规格里这些色带之后，在本目录运行下面一条，重新写出 `scripts/hero/hero_colors.gd`；色带改了的职业还要重新渲染、导出。

```powershell
.venv\Scripts\python.exe hero_colors.py
```

- 战士鬃冠的大小也跟着档，这是形状，所以另有两套图：`warrior_t0`（没有鬃冠）、`warrior_t1`（矮），规格继承 `warrior`、只改鬃冠高度；`warrior` 自己是二档的。改了 `warrior` 之后这两套也要照战士那两条重新渲染、导出（把名字换掉）。

三级魔物（`ART-012`；成体 `burrower`，幼体 `burrower_young` 继承成体的骨架和动作）：

- 帧 128 像素，比一格大：探头和出手要伸进面前那一格。成体取景 0.0325（站着 64×47 像素，一格宽），幼体 0.045（约七成）。
- 成体的规格是生成的，不要直接改：圆顶上的鳞甲是一层一片画上去的，位置由 `gen/burrower/plates.py` 算；`gen/burrower/build.py` 把它填进模板 `gen/burrower/burrower.tpl.yaml`，写出 `specs/characters/burrower/burrower.yaml`。改成体就改模板或 `plates.py`，再运行：

```powershell
.venv\Scripts\python.exe gen/burrower/build.py
```

- 成体改了以后幼体也要重新渲染、导出。两只各两条：

```powershell
.venv\Scripts\spritekiln render specs/characters/burrower/burrower.yaml --dirs e,s,w,n
```

```powershell
.venv\Scripts\spritekiln godot specs/characters/burrower/burrower.yaml --project .. --dest assets/spritekiln
```

- 动作：`idle`、`walk`（一圈走四分之一格）、`attack`（挥爪）、`strike`（冲出墙的一击）、`peek`（探头等）、`bite`（从土里咬）、`down`。`attack`、`strike`、`bite` 有事件 `hit`，游戏拿它对时刻（`scripts/eco/burrower.gd` 的 `_paced`）。
- 探头、钻进钻出时土块里的那一半是游戏切掉的，模型里照整只做。墙在上下时游戏把朝右的那张图转四分之一圈，所以 `peek`、`bite` 朝右的那一份要经得起转着看。

改造型时先用 `spritekiln pose <规格> --dirs e,w` 看单帧，不到一秒出图。
