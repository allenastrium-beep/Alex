# Alex · 远古猎人 — Unreal Engine 5.4+ C++20 3A 单机游戏制作流程

本项目采用 **Unreal Engine 5.4+ 原生 C++20** 作为最高性能核心语言（底层玩法、GAS 战斗属性、AI 状态机、投射物与关卡流全部 C++ 实现），蓝图仅用于轻量资产挂载与 UMG 视觉排版，配合 UE5 Editor Python 脚本实现资产自动化导入。

---

## 1. 技术栈与渲染管线（已预配置于 `Config/DefaultEngine.ini`）

| 模块 | 选型 | 说明 |
|------|------|------|
| 核心语言 | **C++20** | 零 GC 停顿、最高帧率；所有高频战斗与 AI Tick 逻辑在 C++ 层执行 |
| 技能与数值 | **Gameplay Ability System (GAS)** | `UAlexAttributeSet` 管理生命、体力、攻击力与暴击倍率，易扩展 Buff/异常状态 |
| 输入系统 | **Enhanced Input** | 支持键鼠与手柄无缝切换、长按冲刺与连击输入缓冲 |
| 全局光照与阴影 | **Lumen + Virtual Shadow Maps (VSM)** | 动态昼夜与篝火实时全局光照，无需烘焙 Lightmap |
| 场景几何体 | **Nanite + World Partition + PCG** | 百万面高精度岩石/冰柱/植被自动 LOD，PCG 程序化铺设四大生态 |
| 抗锯齿与超分 | **TSR（Temporal Super Resolution）** | 高画质 60fps 稳定输出 |
| 特效与音频 | **Niagara + MetaSounds** | GPU 粒子刀光/雪花/符文漩涡 + 程序化互动音效 |

---

## 2. 端到端 3D 美术与生产管线（5 步落地 3A 质感）

### 第一步：3D 高模与 PBR 贴图资产获取（零代码拼方块）
1. **写实环境资产（免费）**：在 UE5 内置 **Fab（Quixel Megascans）** 直接一键拖入 4K/8K 写实冰川岩石、雪松、热带雨林植被、营地篝火木桩与地面 PBR 材质（自动开启 Nanite）。
2. **主角与 8 种史前巨兽高模**：
   - 0 成本方案：从 Fab / Sketchfab (CC0) / Poly Haven 下载高模，在 Blender 中整理拓扑。
   - 快速定制方案：用 Meshy / Tripo3D / Rodin 生成高模 + 4K PBR 贴图（BaseColor / Normal / ORM），导出为 FBX/GLB。
3. **骨骼绑定与真实动捕动画**：
   - 人形主角 Alex：上传到 **Adobe Mixamo**（免费）或 **AccuRIG** 自动绑骨，下载待机、奔跑、冲刺、翻滚、3 段近战挥砍、投矛动画。
   - 8 种史前巨兽：在 Blender 用 Rigify（四足/熊/蜥蜴预设骨架）绑骨，并导出 `HeadSocket` 骨骼点用于弱点爆头判定。
4. 将导出文件放入目录：
   - `AlexUE5/RawAssets/Characters/`（角色与巨兽 FBX/GLB）
   - `AlexUE5/RawAssets/Environment/`（场景与道具 FBX/GLB）
   - `AlexUE5/RawAssets/Textures/`（`*_BaseColor` / `*_Normal` / `*_ORM`）

### 第二步：一键自动化导入 UE5
1. 在 Windows/Linux 安装 **Unreal Engine 5.4+** 与 Visual Studio 2022（勾选“使用 C++ 的游戏开发”）。
2. 右键 `AlexUE5/AlexHunter.uproject` -> **Generate Visual Studio project files** -> 用 IDE 编译 `Development Editor` 并打开编辑器。
3. 在 UE5 菜单执行 **Tools -> Execute Python Script -> `AlexUE5/Pipeline/import_assets.py`**：
   - 自动将 `Data/DT_Species.csv` 导入为 `/Game/Data/DT_Species`（8 种史前巨兽数值表）。
   - 自动批量导入骨骼网格体、开启 Nanite 的环境静态网格体、正确配置 sRGB/BC5/Masks 压缩格式的 PBR 贴图。

### 第三步：四大写实生态场景搭建（World Partition + Landscape + PCG）
依次创建 4 张地图（路径与 `AlexGameInstance.cpp` 对齐）：
- `/Game/Maps/L_01_BoneCamp`（骨屋营地 · 微风谷地）
- `/Game/Maps/L_02_PolarIce`（极地冰原 · 最后冰河纪）
- `/Game/Maps/L_03_MountainSnowline`（高山雪线 · 云巅圣脊）
- `/Game/Maps/L_04_EmeraldRainforest`（热带雨林 · 翡翠秘境）

每张地图按统一模板配置：
1. **Atmosphere**：`DirectionalLight` + `SkyAtmosphere` + `VolumetricCloud` + `ExponentialHeightFog`（开启 Volumetric Fog）。
2. **Landscape Auto-Material**：按坡度与高度自动混合草地/泥土/岩壁/积雪 PBR 材质，配 `NavMeshBoundsVolume` 供巨兽与灵魂狼寻路。
3. **PCG Graph**：用 PCG 按地形坡度自动散布 Nanite 树木、岩石、灌木与草丛，几分钟即可铺满写实开放猎场。
4. 在地图北侧放置 `BP_RunePortal`（继承 `AAlexRunePortal`），并绑定 Niagara 蓝色符文漩涡特效。

### 第四步：角色、巨兽、GameMode 与 UI 资产挂载（薄蓝图层）
1. 创建 `BP_AlexCharacter`（继承 `AAlexCharacter`）：指定骨骼网格体、`AnimBP`、Enhanced Input 资产（`IMC_Alex` + `IA_*`）、3 段连击/翻滚/投矛 `AnimMontage` 与 `BP_BoneSpear`。
2. 创建 `BP_BeastBase`（继承 `AAlexBeastCharacter`）：指定 `SpeciesDataTable = DT_Species`，按物种派生 8 个子蓝图（含 `BP_Wolf`，仅需改 `SpeciesRowName` 和对应骨骼网格体/动画蓝图）。
3. 创建 `BP_AlexGameMode`（继承 `AAlexGameMode`）：将 `DefaultPawnClass` 设为 `BP_AlexCharacter`、`WolfCompanionClass` 设为 `BP_Wolf`，并在 Project Settings -> Maps & Modes 中将 `Default GameMode` 切换为 `BP_AlexGameMode`。
4. 创建 `WBP_AlexHUD`（继承 `UAlexHUDWidget`）：用定制羊皮纸/骨雕 UI 贴图实现 `UpdatePlayerVitals`、`UpdateBossBar`、`UpdateObjective`、`ShowCombo` 与 `ShowToast`。

### 第五步：性能剖析与 Shipping 打包
1. 在编辑器按 `Ctrl + Shift + ,` 打开 GPU Visualizer，或运行 **Unreal Insights** 检查 GameThread / RenderThread 耗时，确保 1080p/1440p 稳 60fps。
2. 菜单 **Platforms -> Windows -> Package Project (Shipping)** 输出独立单机 `.exe` 安装包（已于 `DefaultGame.ini` 开启 IoStore 与着色器共享压缩）。
