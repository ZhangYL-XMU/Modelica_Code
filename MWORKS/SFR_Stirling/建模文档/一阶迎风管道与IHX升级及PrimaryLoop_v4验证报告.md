# 一阶迎风管道、带真实壁面 IHX 升级重构及 `PrimaryLoop.v4` 验证技术报告

> [!NOTE]
> **版本演进注记（2026-12-21 ~ 2026-12-22）**：本报告正文完整保留作为阶段 0 里程碑（`pipe_upwind`、真实壁面 `IHX`、`Sodium.mo` 及原 `PrimaryLoop.v4`）的历史验证存证。此后模型库已完成两项正式演进：① **2026-12-21**，`Thermal.HeatExchange.IHX` 移除了冗余的 `Channels/` 切换包与 `IHX_Upwind` 别名，强制直连新版一阶迎风管道 `pipe_upwind`；② **2026-12-22**，清理了临时过渡模型 `PrimaryLoop/{v3, v3_Beta}.mo`，将原 `Structure/PrimaryLoop/v4.mo` 顺延更名为 **`Structure/PrimaryLoop/v3.mo`** 并完成阶段 2 / 2b / 方案 B 全面升级（全回路切换 `Sodium_IAEA`、顶层平铺 5 条可见并联子通道 + `FuelRodRadialUO2` 解析抛物线径向初温 + 各通道局部反应性 `rho_local` 汇入唯一全局快谱点堆 `PointKineticsFastU235(useLocalReactivitySum=true)` + MSL 标准温度传感器 `T_sensor_in/out` + 双联 `ElectromagneticPump_ALIP` 配置 B3 集成全回路总惯量 `L_inertia=13.8131 m` + 全回路真实立式高程闭合 `-2.55/-4.45/+4.65/0/+2.35 = 0.000 m`，同时保留 `CoreSubchannel` 于 `Nuclear/` 备用；已通过 Sysplorer 2026b `0 → 3600 s` 无 PID 长时自稳验收，详参 `SFR_Stirling参数基准与文献引用说明.md` 第 6.3–6.4 节与 `ALIP电磁泵建模与验证报告.md`）。

> **文档状态**：全篇定稿（第 1–6 章全部依据磁盘源码、本地权威文献及 Sysplorer 2026b 官方 `ModelingPy.OpenResult + GetVarValueAt` 一手实测数据核校完稿）  
> **适用对象**：课题组会技术汇报、硕士学位论文核心建模与验证章节素材归档  
> **工程库路径**：`E:\Modelica Code\MWORKS\SFR_Stirling`（管道/IHX 基线提交 `abd37c8` + `Structure/PrimaryLoop/v4.mo` 定稿）  
> **仿真与审校环境**：MWORKS / Sysplorer 2026b，Modelica Standard Library (MSL) 4.0.0，DASSL 求解器；外部异构代码独立盲审引擎 **GPT-6.3 Astra (`high`)**

---

## 核心结论摘要

针对钠冷快堆耦合斯特林热机系统（40 MWth / 10 MWe）既有热工水力模型中存在的四大工程痛点——① 原生产管道 `pipe.mo` 空间中心差分在 1% 极低流量下发生奇偶空间振荡（出口下冲至 $429.24\ ^\circ\mathrm{C}$）、② 原换热器 `HE1.mo` 依赖商业库 `TYThermoFluidSys.Thermal.TubeWall` 且采用零径向导热壁阻假设、③ 变物性钠 `Sodium.mo` 在动态动量与查表钠 `Sodium_table.mo` 反演中触发编译器 `6180` 报错、④ 原一回路主泵仍存在 `TRANSFORM` 运行时依赖——本项目在不改动任何既有生产文件的前提下，完成了纯 MSL 零商业依赖的**一阶迎风体心有限体积管道 `pipe_upwind`**、**IAEA-THPH 2008 AISI 316 径向积分热导率壁面 `WallConduction`**、**通道可替换带壁面中间热交换器 `IHX` / `IHX_Upwind`** 及全变物性一回路 **`PrimaryLoop.v4`** 的体系化升级。

核心实证结论汇总如下：

| 验证维度 | 关键对象与工况 | 实测结论与量化指标 | 验收判定 |
|---|---|---|---|
| **向后兼容护盾** | 原生产 `pipe.mo` / `pipe_Base.mo` / `circle.mo` / `core.mo` / `Detail.mo` / `Constant.mo` / `Weishach.mo` / `HE1.mo` | 8 个核心生产文件**零字节改动**；`IHX` 默认 `LegacyPipeChannel` 与改动前基线**比特零回归**（$L=2.0\ \mathrm{m}$ 基准：$454.630/516.049\ ^\circ\mathrm{C}$，$35.534\ \mathrm{MW}$） | 通过 |
| **光滑摩擦系数** | `WeishachSmooth`（$Re\in[2000,3000]$ 三次 Hermite） | 消除 $Re=2300$ 处 $1.73\times\sim 2.83\times$ 硬跳变；光滑管下界 $\min f=0.031026$（严格正定）；端点连续误差 $C^0=3.2\times 10^{-14}$、$C^1=1.8\times 10^{-11}$ | 通过 |
| **单管 `pipe_upwind`** | 15+ 项单管矩阵（三纯 MSL 钠、动态动量、倒流、零流层流、1% 衰减） | 三钠（`Sodium`/`ConstantPropertyLiquidSodium`/`Sodium_table`）均零 `6180` 跑通（能量闭合 $10^{-17}\sim 10^{-15}$）；零流层流压降相对 Hagen–Poiseuille 解析误差 **$3.67\times 10^{-8}$**；双向 $C^1$ 余弦倒流过零积分闭合 **$4.46\times 10^{-7}\sim 1.36\times 10^{-6}$**；三钠动态动量零 `6180`/零 Error 100；1% 低流全时程严格单调 | 通过 |
| **真实壁阻与方案 A** | `WallConduction`（IAEA 316）+ `IHX` / `IHX_Upwind` | 定量证明 $L=2.0\ \mathrm{m}$ 下 316 管壁导热上限 $G_\mathrm{wall}=2.356 < \mathrm{UA}_\mathrm{req}=2.773\ \mathrm{MW/K}$ 存在物理天花板；按方案 A 锁定 $\mathrm{CF}=1.0$、真实壁阻并标定 $L_\mathrm{total}=4.65\ \mathrm{m}$ 后，稳态达 **$439.93/529.74\ ^\circ\mathrm{C}$**（`IHX_Upwind` 加密收敛至 $439.9/529.7\ ^\circ\mathrm{C}$），一次同侧延迟 **$6.6\ \mathrm{s}$** 与张厚明（2014）$6.0\ \mathrm{s}$ 吻合 | 通过 |
| **IHX 低流消振与闭合** | `IHX_Upwind`（420 s 1% 失流衰减 + 阶跃 + 稳态流体） | 1% 失流衰减全时程严格满足 $[430.0, 550.0]\ ^\circ\mathrm{C}$（**彻底消除中心差分 $429.24\ ^\circ\mathrm{C}$ 奇偶下冲**，积分闭合 $-1.08\times 10^{-6}$）；`SteadyState` 流体瞬态积分闭合 **$4.98\times 10^{-16}$**；壳侧真实净流通面积消除 **$-11.46\%$ 容积**与 **$+12.94\%$ 流速**偏差 | 通过 |
| **独立盲审闭环** | 外部异构 GPT-6.3 Astra (`high`) 双轮冷启动盲审 | 累计揪出并闭环修复全部 P0/P1（含两轮盲审共 8 项首轮 P1 与层流零流压降 P2-01）；二次冷启动盲审（`sa_6e246a33` + `sa_6cb1652f`）确认全部真缺陷清零 | 通过 |
| **全回路 `PrimaryLoop.v4`** | 全变物性 `Sodium` + 9 段 `pipe_upwind`（严格 Index-1）+ `IHX_Upwind`（$N=40,\ N_w=39$）+ 自研主泵 + `v2` 同构显式点堆图形连线 | `CheckModel` 0.68 s、`TranslateModel` 一次通过（根除 `v3` `6180`）；3600 s 无 PID 自稳达 **$40.0011\ \mathrm{MW}$**（$+0.0028\%$，IHX 闭合 `0.0`，316 壁阻占比 $51.74\%$），三通道配流 **$62.76/217.34/0.5003\ \mathrm{kg/s}$**，堆芯进/出口 $442.25/549.40\ ^\circ\mathrm{C}$、二次出口 $527.02\ ^\circ\mathrm{C}$，1000–3600 s 温度漂移 $\le 2.4\times 10^{-5}\ \mathrm{K}$；70% 排热流量下降无 PID 自动稳定于 **$29.5355\ \mathrm{MW}$**（73.84% Pn），堆芯混合出口峰值 $552.41\ ^\circ\mathrm{C}$（$+3.00\ ^\circ\mathrm{C}$），全时程 IHX 闭合 $\le 5.4\times 10^{-15}$ 且全节点 100% 单调 | 通过 |

---

## 第 1 章 任务背景与升级总览

### 1.1 既有模型架构与四大工程痛点

在课题前期完成的常物性定稿基线（`PrimaryLoop.v2`、`SecondLoop.v1`、`Closed.v4`）及第一轮变物性探索（`Sodium.mo`、`PrimaryLoop.v3`）中，系统在额定工况与常规负荷跟踪（80%–120% Pn）下运行良好。但当模型向**全变物性液态钠**、**事故极低流量/自然循环倒流**以及**零商业库自主可控部署**推进时，既有架构暴露出四类结构性瓶颈：

1. **端面中心差分管道在极低流量下产生非物理奇偶振荡**  
   原有生产管道 `SFR_Stirling.Fluid.Pipes.pipe`（被全库 34 个既有模型直接引用）将热力学状态布置在 $N$ 个端面节点上，控制体平均流体温度与物性取相邻两节点的算术平均（等价于空间中心差分格式），并直接以正向端面焓差写能量方程。在液态钠强传热特性（Lyon 关联式下限 $\mathrm{Nu}\ge 5.5$）叠加事故 1% 极低流量工况下，单控制体传热单元数 $\mathrm{NTU}_\mathrm{cell} > 2$，触发经典中心差分奇偶空间振荡——在 420 s 1% 失流衰减测试中，壳侧温度最低跌至 **$429.24\ ^\circ\mathrm{C}$**（低于冷端入口边界 $430.0\ ^\circ\mathrm{C}$，违背热力学第二定律极值原理）。此外，`pipe.mo` 还存在 `CF_PressureLoss` 未接线、默认粗糙度 $0.0015\ \mathrm{m}$ 偏大（较不锈钢管典型值偏大 60 倍）、`Weishach.mo` 在 $Re=2300$ 处存在 $1.73\times\sim 2.83\times$ 硬跳变、`portA.h_outflow` 自引用不支持倒流、`core.mo` 零流 $Pe^{0.8}$ 导数奇异等历史遗留问题。
2. **既有 `HE1.mo` 依赖商业库且缺失真实金属管壁导热阻力**  
   既有基准模型使用的中间热交换器 `Thermal/HeatExchange/HE1.mo` 内部调用商业组件 `TYThermoFluidSys.Thermal.TubeWall`，且将其配置为 `exposeState_a=true, exposeState_b=true`（仅计入单节点集总壁热容，**管壁内外表面直接等温、径向导热热阻为零**），同时写死常物性钠 `ConstantPropertyLiquidSodium`。一方面违背“零 TY 商业库”自主化要求，另一方面完全忽略了在液态钠–钠中间热交换器中占总热阻 $40\%\sim 55\%$ 的不锈钢管壁径向导热热阻（张厚明等，2014），导致其能够在概念管长 $L=2.0\ \mathrm{m}$ 下仅凭微调对流乘子 $\mathrm{CF}=1.086$ 强行拟合 $440/530\ ^\circ\mathrm{C}$ 设计点，掩盖了真实物理传热面积不足的客观事实。
3. **变物性钠在动态动量与查表反演中频繁触发编译器 `6180` 报错**  
   在 `PrimaryLoop.v3` 尝试将全回路替换为变物性钠 `Sodium.mo` 时，原 `pipe.mo` 第 132 行的动态动量方程 `der(rho[i]*u[i])*L[i] = dp` 结合端面平均密度，在 Sysplorer 2026b 符号降阶时触发 **`编译器错误(6180): 表达式求导失败: der(innerCore_in.rho[1])`**；此外，对基于 MSL `Incompressible.TableBased` 的查表钠 `Sodium_table.mo`，原管道固定以比焓 $h$ 调 `setState_phX` 触发黑盒 `temperature_phX` 反演求导，同样诱发 `6180` 编译失败。
4. **系统层仍存在外部商业/第三方库耦合残余**  
   除 `HE1.mo` 依赖 `TYThermoFluidSys` 外，`PrimaryLoop.v2`/`v3` 的主泵仍引用外部开源库 `TRANSFORM.Fluid.Machines.Pump_SimpleMassFlow`，未切换至本库已移植纯化的自研组件 `SFR_Stirling.Fluid.Machines.Pump_SimpleMassFlow`。

### 1.2 架构演进路线总览

为一次性根除上述瓶颈并严格保护前期大论文基准资产，本次升级采用**“底层纯化 → 契约隔离 → 无损替换 → 系统收口”**的四阶段演进路线：

```mermaid
flowchart LR
    S0["既有基准 (只读冻结)<br/>pipe.mo 中心差分 + HE1.mo TY零壁阻<br/>ConstantPropertyLiquidSodium<br/>PrimaryLoop.v2 / Closed.v4"]
    S1["阶段 1: 真实壁面与权威壁材<br/>PartialWallMaterial + Steel316_IAEA<br/>WallConduction 积分热导率/nR分层<br/>IHX 扣除下降管/CF=1.0/零TY"]
    S2["阶段 2: 一阶迎风管道体系<br/>WeishachSmooth C1平滑<br/>PartialCellHeatTransfer/PressureDrop<br/>pipe_upwind 体心FVM/双向流/防6180"]
    S3["阶段 3: IHX 通道契约与方案A<br/>Channels 契约层 Legacy/Upwind切换<br/>IHX_Upwind 薄壳 + L_total=4.65 m<br/>真实壳侧净面积 A_cross/P_heat 解耦"]
    S4["阶段 4: 全变物性一回路集成<br/>PrimaryLoop.v4 全Sodium变物性<br/>9段 pipe_upwind + IHX_Upwind<br/>自研 Pump_SimpleMassFlow 零外部依赖"]

    S0 --> S1 --> S2 --> S3 --> S4
```

各演进层级的核心替换关系如表 1-1 所示：

**表 1-1 核心子系统升级前后架构对照**

| 子系统模块 | 既有基准实现 | 升级后新实现 | 核心能力跃升 |
|---|---|---|---|
| **管道流体离散** | `Fluid.Pipes.pipe`（端面中心差分，仅正向流） | `Fluid.Pipes.pipe_upwind`（体心一阶迎风 FVM） | 满足离散极值原理（1% 低流零振荡）；支持 `semiLinear`/`inStream` 双向倒流；三钠自动分支零 `6180`；独立 `A_cross`/`P_heat`/`L_heat` 解耦 |
| **传热与压降子模型** | `circle`/`core`/`Detail`/`Weishach`（端面均值，`CF_PressureLoss` 断链，`Re=2300` 硬跳变） | `circle_Cell`/`core_Cell`/`Detail_Cell`/`Constant_Cell` + `WeishachSmooth` | 体心直接求值；$C^1$ 三次 Hermite 光滑摩擦系数；零流精确 Hagen–Poiseuille 压降；$C^\infty$ 平滑 $Re$ 根治动态动量与 `core` 零流奇异；`CF_PressureLoss` 全链路接线 |
| **管壁导热与材料** | `TYThermoFluidSys.Thermal.TubeWall`（商业库、零导热壁阻） | `Thermal.Wall.WallConduction` + `Materials.Steel316_IAEA` 等 6 种材料包 | 纯 MSL 零商业依赖；IAEA-THPH 2008 AISI 316 变物性；积分热导率解析精确（支持 $n_R$ 径向分层与污垢表面温度解耦） |
| **中间热交换器** | `Thermal.HeatExchange.HE1`（$L=2.0\ \mathrm{m}$、写死常物性、$\mathrm{CF}=1.086$） | `Thermal.HeatExchange.IHX`（可替换通道）+ `IHX_Upwind`（$L=4.65\ \mathrm{m}$、$\mathrm{CF}=1.0$） | 保留 4 端口精确坐标可原位替换；默认 `LegacyPipeChannel` 比特零回归；`UpwindPipeChannel` 消除低流振荡并还原真实壳侧净流通面积 |
| **一回路系统总装** | `Structure.PrimaryLoop.v2`（常物性、TY/TRANSFORM 混用） / `v3`（`6180` 阻塞） | `Structure.PrimaryLoop.v4`（全变物性 `Sodium` + 9 段 `pipe_upwind` + `IHX_Upwind` + 自研主泵） | 100% 零 TY、零 `TRANSFORM` 运行时依赖；贯通全回路变物性钠 + 堆芯三并联支路严格 Index-1 浮升力配流双守恒 + 真实壁面 IHX |

### 1.3 向后兼容护盾与零商业依赖资产边界

为确保前期已完成的大论文全部基准模型（`PrimaryLoop.v2`、`SecondLoop.v1`、`Closed.v4` 及其全部变体，合计 34 个引用 `pipe.mo` 的模型）**零回归、零破坏**，本次工程严格执行以下文件边界护盾：

1. **零改动生产文件清单（经 `git diff` 核验字节级未变）**：
   - 管道与压降/传热基线：`Fluid/Pipes/pipe.mo`、`Fluid/Pipes/BaseClasses/pipe_Base.mo`、`Fluid/Pipes/BaseClasses/HeatTransfer/{circle.mo, core.mo}`、`Fluid/Pipes/BaseClasses/PressureDrop/{Detail.mo, Constant.mo}`、`Fluid/Utilities/PressureDrop/Weishach.mo`；
   - 换热器基线：`Thermal/HeatExchange/HE1.mo`（及 `CounterFlowPair.mo` 外部端口、参数与方程零变更）；
   - 一回路基线：`Structure/PrimaryLoop/{v1.mo, v1_fixed.mo, v2.mo, v2_flowDown.mo, v3.mo, v3_Beta.mo}`。
2. **新增与升级资产清单（提交 `abd37c8` 覆盖 38 个文件，净增 2,747 行；叠加 `PrimaryLoop.v4` 集成新增 2 个文件）**：
   - **流体与迎风管道体系（14 个文件）**：`WeishachSmooth.mo`、`PartialCellHeatTransfer.mo`、`circle_Cell.mo`、`core_Cell.mo`、`PartialCellPressureDrop.mo`、`Detail_Cell.mo`、`Constant_Cell.mo`、`pipe_upwind.mo`、`test_pipe_upwind.mo` 及对应 5 份 `package.order`。
   - **壁面与多材料包体系（12 个文件）**：`PartialRadialWall.mo`、`WallConduction.mo`、`Materials/{PartialWallMaterial, Steel316_IAEA, Steel316L, Steel316L_NIST, SS304_TRACE, HT9, Tabulated}.mo` 及 `package.mo`/`package.order`。
   - **IHX 通道契约与测试台体系（12 个文件）**：`Channels/{PartialIHXChannel, LegacyPipeChannel, UpwindPipeChannel, package}.mo`、`IHX.mo`、`IHX_Upwind.mo`、`test_IHX_Steady.mo`、`test_IHX_Transient.mo` 及 `package.order`。
   - **全变物性一回路总装（2 个文件）**：`Structure/PrimaryLoop/v4.mo`（430 行，100% 纯组件显式 `connect` 图形连线）及 `Structure/PrimaryLoop/package.order` 追加 `v4`。
3. **零外部依赖声明**：全部新增与重构路径严格基于 **MSL 4.0.0** 纯标准库，严禁任何 `TYMedia`、`TYThermoFluidSys`、`TRANSFORM` 运行时调用及 `Modelica.Utilities.Streams.print` 调试输出。

---

## 第 2 章 参考依据与权威文献对照表

本次升级的每一项数学方程改造、物性关联式选取与几何尺寸标定均有明确的一手国际标准、开源核工库代码或同行评议文献支撑，绝不凭空假设或拼凑参数。

### 2.1 开源库与国际建模标准

1. **Modelica Standard Library (MSL) 4.0.0**（本机路径：`E:\Sysplorer 2026b\Library\Modelica 4.0`）
   - **`Modelica.Fluid` 流连接器与可逆流规范**：借鉴 `Modelica.Fluid.Pipes.DynamicPipe` 的体心有限体积控制体组织方式、不锈钢管道默认粗糙度 $2.5\times 10^{-5}\ \mathrm{m}$、标准 `semiLinear(m_flow, h_in, h_out)` 双向流迎风焓流算子与 `inStream()` 端口语义（修正旧 `pipe.mo` 端口自引用代数环）。
   - **`Modelica.Fluid.Types.Dynamics` 与 `IndependentVariables` 枚举**：完整实现 `FixedInitial` / `SteadyStateInitial` / `DynamicFreeInitial` / `SteadyState` 四态初始化与动态切换；依据 `Medium.ThermoStates`（`ph`/`phX` vs `pT`/`T`）自动分支选择主微分状态，实现与 `PartialPureSubstance`、`PartialSimpleMedium`、`Incompressible.TableBased` 三类标准介质框架的原生兼容。
2. **ORNL `TRANSFORM-Library`**（橡树岭国家实验室核能热工水力开源库，本机核对路径：`E:\Modelica Code\Dymola\TRANSFORM-Library`）
   - **多传热面体心管道与分布式换热器范式**：参考 `TRANSFORM/Fluid/Pipes/GenericPipe_MultiTransferSurface.mo` 与 `TRANSFORM/HeatExchangers/GenericDistributed_HX.mo` 的体心控制体状态传递、传热/流阻子模型解耦以及 `nParallel` 并联管束缩放模式。
   - **无过约束圆柱壁面与防伪根保护**：参考 `TRANSFORM/HeatAndMassTransfer/Volumes/SimpleWall_Cylinder.mo` 的径向对数热阻建模及端口无过约束契约；吸收 `TRANSFORM/Media/Solids/SS316` 揭示的数值经验——线性拟合 $k(T)$ 在负温试探区过零会诱发求解器陷入“零导热伪稳态解”，因此在全部自研壁材包中内置 $T_\mathrm{floor}=250\ \mathrm{K}$ 下限钳位与 $C^1$ 线性延拓保护。
   - **逆流配对与主泵脱耦移植**：`Thermal/HeatExchange/CounterFlowPair.mo` 移植自 `TRANSFORM/HeatAndMassTransfer/BoundaryConditions/Heat/CounterFlow.mo`（为规避 Sysplorer 简单类名全局冲突而独立命名）；一回路主泵采用已零依赖移植入本库的 `SFR_Stirling.Fluid.Machines.Pump_SimpleMassFlow`（原设计溯源 Francesco Casella / `TRANSFORM/Fluid/Machines/Pump_SimpleMassFlow.mo`），彻底消除运行时对外部 `TRANSFORM` 库的加载依赖。
   - **固体参考材料关联式**：`SS304_TRACE` 与 `HT9` 备选壁材包零依赖移植了 `TRANSFORM/Media/Solids/{SS304_TRACE, HT9}` 的权威关联式（仅移植公式，不产生任何运行时库依赖）。

### 2.2 核工程物性手册与快堆实机参数权威标准

1. **IAEA-THPH (2008)**（IAEA-TECDOC-1496, *Thermophysical Properties of Materials for Nuclear Engineering: A Tutorial and Collection of Data*, Vienna: IAEA, 2008, Section 6.3.2.2, pp. 168–169, Eqs. 6.25–6.27, Table 6.20）
   - 作为默认主壁材 `Steel316_IAEA` 的权威物性来源，给出固相 AISI 316 奥氏体不锈钢在 $300\text{–}1700\ \mathrm{K}$ 宽温区内的密度 $\rho(T)$、定压比热容 $c_p(T)$ 与热导率 $k(T)$ 推荐关联式（详细公式见第 4.2 节表 4-2）。
2. **IAEA-TECDOC-1531 (2006)**（*Fast Reactor Database 2006 Update*, Vienna: IAEA, 2006, Section 7.3）
   - 明确记载中国实验快堆（CEFR）及全球 10 余座钠冷快堆（如 PHÉNIX、SUPERPHÉNIX、MONJU、BN-600、PFBR、FFTF、CRBRP 等）中间热交换器（IHX）均普遍采用奥氏体 **316 系列不锈钢**换热管，且实机直管逆流 IHX 有效换热管长集中在 **$3\text{–}8\ \mathrm{m}$** 区间，为本课题壁材牌号选型及方案 A 有效管长物理标定（$4.65\ \mathrm{m}$）提供了直接国际实机依据。
3. **补充备选壁材一手出处**（用于材料敏感性与历史回归对照）：
   - **Pichler et al. (2020/2022)**：NIST SRM 316L 奥氏体不锈钢高温实测拟合（$500\text{–}1250\ \mathrm{K}$），落地为 `Steel316L_NIST`；
   - **HEDL TID-26666 (1976)**（J. C. Spanner Ed., *Nuclear Systems Materials Handbook — Vol. 1 Design Data*）：AISI 304 固相变物性（与 TRACE 规范一致），落地为 `SS304_TRACE`；
   - **ANL Golden & Tokar 液态钠物性关联式**：构成库内变物性主工质 `SFR_Stirling.Media.Sodium.Sodium`（熔点 $370.97\ \mathrm{K}$、常压沸点 $1154.55\ \mathrm{K}$ [$881.4\ ^\circ\mathrm{C}$]，适用温区 $371.15\text{–}1400\ \mathrm{K}$）。

### 2.3 中文课题与传热机理核心文献

1. **张厚明, 段天英, 王刚, 刘勇, 熊文彬, 刘兆阳 (2014)**，《中间热交换器建模仿真研究》，*核科学与工程*，34(1): 107–115（本地核对路径：`SFR_Stirling/参考文献/中间热交换器建模仿真研究_张厚明/中间热交换器建模仿真研究_张厚明.md`）
   - 明确示范与大型快堆主流采用**直换热管、逆流管壳式 IHX**（一回路热钠走壳侧自上而下，二回路冷钠经中心下降管到底部反转后走管内自下而上），并给出“忽略流体与管壁轴向导热”的经典一维建模假设；
   - 给出管壁径向导热采用**积分平均热导率** $\bar{\lambda}_{m,i} = \frac{1}{T_{m,\mathrm{out},i}-T_{m,\mathrm{in},i}}\int_{T_{m,\mathrm{in},i}}^{T_{m,\mathrm{out},i}} \lambda(T)\,\mathrm{d}T$（原文式 (2)），并量化了钠–钠 IHX 热阻分配规律：**管内对流热阻 $15\%\sim 20\%$、壳侧对流热阻 $30\%\sim 40\%$、管壁导热热阻高达 $40\%\sim 55\%$**——直接证实忽略壁阻（旧 `HE1`）将引入根本性物理失真；
   - 综述 Gunby 与 Tzanos 结论指出：采用等节距固定网格且以空间中心差分（$\zeta=0.5$）求解瞬态方程时，为抑制大扰动下的内部温度振荡，**轴向节段数至少需取 100–150 段**（原文取 150 段）——从机理上印证了本项目研发体心一阶迎风管道 `pipe_upwind` 的必要性；
   - 给出直管逆流 IHX 稳态图 4 有效换热高度 **$4.22\ \mathrm{m}$**，以及 100% 功率下 5% 阶跃瞬态基准与一回路流量 $\tau=15\ \mathrm{s}$ 指数衰减工况（图 6–图 8）：**一次侧入口至出口同侧流通延迟约 $6.0\ \mathrm{s}$**（引用 CEFR 最终安全分析报告为 $5.8\ \mathrm{s}$）、**二次侧同侧延迟约 $2.9\ \mathrm{s}$**；二次入口温度阶跃降低 $29.2\ \mathrm{K}$ 时一次出口降低约 $23.5\ \mathrm{K}$；一次入口温度阶跃降低 $39.4\ \mathrm{K}$ 时二次出口降低约 $36.5\ \mathrm{K}$。
2. **侯斌, 吕田, 周科源, 余华金, 周培德 (2018)**，《用于海上钻井平台的小型钠冷快堆核电源概念设计方案》，*原子能科学技术*，52(3): 494–501（本地核对路径：`SFR_Stirling/参考文献/用于海上钻井平台的小型钠冷快堆核电源概念设计方案_侯斌/`）
   - 表 4 提供本课题 40 MWth 一体化 IHX 基础结构概念尺寸：**4 台**（单台 $10\ \mathrm{MW}$）、换热管 **$\phi 16\times 1.2\ \mathrm{mm}$**、单台 **360 根**（合并等效 $n_\mathrm{tubes}=1440$ 根）、外套筒内径 **$450\ \mathrm{mm}$**、中心下降管内径 **$100\ \mathrm{mm}$**、概念管长 **$2\ \mathrm{m}$**；同时表 4 显式列明该 $2\ \mathrm{m}$ 尺寸系按 CEFR 风格大温差边界（一次侧 $516/353\ ^\circ\mathrm{C}$、二次侧 $310/495\ ^\circ\mathrm{C}$，$\mathrm{LMTD}=30.70\ \mathrm{K}$）拟定，且未给出管材牌号与中心下降管壁厚。
3. **尹凯, 段天英, 乔鹏瑞, 侯斌, 戴饶棋 (2024)**，《小型钠冷快堆电源建模及安全特性研究》，*电子技术应用*，50(S1): 243–251（本地核对路径：`SFR_Stirling/参考文献/小型钠冷快堆电源建模及安全特性研究_尹凯/`）
   - 表 1 与表 3 确立本课题全系统热工水力额定边界口径：热功率 **$40\ \mathrm{MW}$**、电功率 **$10\ \mathrm{MW}$**、堆芯/IHX 一次侧 **$440/550\ ^\circ\mathrm{C}\ @\ 280.6\ \mathrm{kg/s}$**、IHX 二次侧 **$430/530\ ^\circ\mathrm{C}\ @\ 308.4\ \mathrm{kg/s}$**；同时第 4.2 节给出**无保护一二回路排热能力下降（流量降至 70%）**事故瞬态响应基准（核功率稳态回落至原值 $0.989$ 倍，堆芯出口升至 $573.5\ ^\circ\mathrm{C}$，堆芯温升由 $110\ ^\circ\mathrm{C}$ 增至 $153.2\ ^\circ\mathrm{C}$），作为第 6 章 `PrimaryLoop.v4` 瞬态验证的核心对照标尺。
4. **积分热导率经典理论**（本地核对路径：`SFR_Stirling/参考文献/积分热导率/积分热导率.md`）
   - 确立圆柱径向变热导率导热的积分变换方法 $K_\mathrm{int}(T)=\int_0^T k(T')\,\mathrm{d}T'$ 及 $\mathrm{UO}_2$ 表 5-1 独立校验算例（前期单元校核中 `WallConduction` 对线性圆柱解析相对误差达 $1.25\times 10^{-16}$）。

### 2.4 权威文献—工程决策—源码落地全景对照总表

**表 2-1 参考依据与本次升级设计决策及代码路径对照表**

| 类别 | 权威出处 / 开源库 | 关键提取机理或定量参数 | 指导的工程决策 | 磁盘落地源码路径 |
|---|---|---|---|---|
| **国际标准** | MSL 4.0.0 (`Fluid.Pipes` / `Fluid.Types.Dynamics` / `Media.Interfaces`) | `semiLinear`、`inStream`、体心 FVM、粗糙度 $2.5\times 10^{-5}\ \mathrm{m}$、`ThermoStates` 枚举、4 态 `Dynamics` | 体心迎风可逆流架构、三钠自动分支选状态、零商业库纯标准实现 | `Fluid/Pipes/pipe_upwind.mo` |
| **开源核工库** | ORNL `TRANSFORM-Library` (`GenericDistributed_HX`, `GenericPipe_MultiTransferSurface`, `SimpleWall_Cylinder`, `CounterFlow`, `Pump_SimpleMassFlow`, `SS304_TRACE`/`HT9`) | 体心多传热面解耦、无过约束柱壁热端口、$k(T)$ 负温钳位防伪根、逆流配对器、流量主泵与备选壁材式 | `PartialCell*` 解耦、`T_floor=250 K` 保护、备选材料包零依赖移植、`PrimaryLoop.v4` 主泵脱耦 | `Fluid/Pipes/BaseClasses/*`、`Thermal/Wall/*`、`Thermal/HeatExchange/CounterFlowPair.mo`、`Fluid/Machines/Pump_SimpleMassFlow.mo` |
| **核材料手册** | IAEA-THPH (2008) Sec. 6.3.2.2, pp. 168–169, Eqs. (6.25)–(6.27), Table 6.20 | AISI 316 固相（300–1700 K）：$\rho(T)$、$c_p(T)$、$k(T)$ 推荐关联式（500 °C 下 $k=21.394\ \mathrm{W/(m\cdot K)}$） | 替换旧无出处工程近似 `Steel316L`，确立 `Steel316_IAEA` 为默认主壁材 | `Thermal/Wall/Materials/Steel316_IAEA.mo` |
| **快堆数据库** | IAEA-TECDOC-1531 (2006) Sec. 7.3 | CEFR 及全球 10 余座快堆 IHX 管材用 316 系不锈钢，直管有效管长 $3\text{–}8\ \mathrm{m}$ | 拍板 316 管材牌号与方案 A 有效管长 $4.65\ \mathrm{m}$ 合理性边界 | `Thermal/HeatExchange/IHX.mo`、`IHX_Upwind.mo` |
| **机理文献** | 张厚明等 (2014)《核科学与工程》34(1):107–115 | 直管逆流、积分平均热导率、壁阻占 $40\%\text{–}55\%$、中心差分需 100–150 段防振、图 4 有效高 $4.22\ \mathrm{m}$、同侧延迟 $6.0\ \mathrm{s}/2.9\ \mathrm{s}$、$\tau=15\ \mathrm{s}$ 失流 | 研发一阶迎风消振、构建积分热导率径向壁、方案 A 标定 $L=4.65\ \mathrm{m}$ 并复现 $6.6\ \mathrm{s}$ 同侧延迟 | `WallConduction.mo`、`IHX.mo`、`test_IHX_Transient.mo` |
| **概念设计** | 侯斌等 (2018)《原子能科学技术》52(3):494–501 表 4 | 4 台×360 根、$\phi 16\times 1.2\ \mathrm{mm}$、外套筒 $450\ \mathrm{mm}$、中心下降管内径 $100\ \mathrm{mm}$、CEFR 温差（$516/353\leftrightarrow 310/495\ ^\circ\mathrm{C}$）下管长 $2\ \mathrm{m}$ | 继承精确管束/套筒/下降管几何（补取 5 mm 壁厚得外径 $110\ \mathrm{mm}$ 扣面积），揭示 $L=2\ \mathrm{m}$ 在小温差下的壁阻天花板 | `Thermal/HeatExchange/IHX.mo` |
| **系统边界** | 尹凯等 (2024)《电子技术应用》50(S1):243–251 表 1、表 3、§4.2 | 40 MW、一次侧 $440/550\ ^\circ\mathrm{C}@280.6\ \mathrm{kg/s}$、二次侧 $430/530\ ^\circ\mathrm{C}@308.4\ \mathrm{kg/s}$、70% 流量排热下降事故基准 | 统一 IHX 额定点边界、标定 `PrimaryLoop.v4` 稳态与 70% 流量下降瞬态验收标尺 | `test_IHX_Steady.mo`、`Structure/PrimaryLoop/v4.mo` |

---

## 第 3 章 一阶迎风管道 `pipe_upwind` 核心机理与改造明细

### 3.1 数值机理：中心差分奇偶振荡 vs 体心一阶迎风离散极值原理

#### 1. 原生产管道 `pipe.mo` 低流量振荡的数学根因

在原 `pipe.mo`（L86–L136）与 `circle.mo`（L51）中，热力学状态定义在 $N$ 个端面上，第 $i$ 个控制体（$i=1,\dots,N_w,\ N_w=N-1$）的对流换热流体温度取相邻两节点算术平均 $T_{f,i}=\frac{1}{2}(T_i+T_{i+1})$，稳态正向流能量方程可写为：

$$
\dot{m} c_p (T_{i+1} - T_i) = (\mathrm{UA})_i \left(T_{w,i} - \frac{T_i + T_{i+1}}{2}\right)
$$

定义单控制体传热单元数 $\mathrm{NTU}_i = \frac{(\mathrm{UA})_i}{\dot{m} c_p}$，解出节点温度传递关系：

$$
T_{i+1} - T_{w,i} = \underbrace{\frac{1 - \mathrm{NTU}_i / 2}{1 + \mathrm{NTU}_i / 2}}_{\Lambda_\mathrm{CD}} (T_i - T_{w,i})
$$

对于液态金属钠，因极高热导率（$k\approx 65\text{–}71\ \mathrm{W/(m\cdot K)}$），圆管 Lyon 关联式 $\mathrm{Nu}=5.5+0.025(\mathrm{Re}\cdot\mathrm{Pr})^{0.8}$ 即使在流量趋近于零时仍保持 $\mathrm{Nu}\ge 5.5$，对流热导 $(\mathrm{UA})_i$ 不随流量归零。当一回路流量衰减至 1%（$\dot{m}c_p$ 降至原值 1%）时，单段 $\mathrm{NTU}_i$ 远大于临界值 $2$（可达数十），导致中心差分放大因子：

$$
\Lambda_\mathrm{CD} = \frac{1 - \mathrm{NTU}_i/2}{1 + \mathrm{NTU}_i/2} < 0 \quad (\mathrm{NTU}_i \gg 2 \text{ 时 } \Lambda_\mathrm{CD} \to -1)
$$

温度误差在相邻节点间交替反号放大，必然引发剧烈的**奇偶锯齿振荡**并突破物理边界极值（这正是此前 `IHX` 1% 失流衰减测试中出现 $429.24\ ^\circ\mathrm{C} < 430.0\ ^\circ\mathrm{C}$ 下冲的数学本质，亦与张厚明 [2014] 指出中心差分须 100–150 段方能抑制振荡的结论完全一致）。

#### 2. 体心一阶迎风有限体积（`pipe_upwind.mo`）的单调性与通量守恒

`pipe_upwind.mo` 保留外部网格参数口径 `N(min=2)` 与 `final Nw = N - 1`（实现与原 `pipe.mo`、`IHX.mo` 维度同构），将热力学状态与物性严格布置在 $N_w$ 个**体心控制体**中，端面 $j=1,\dots,N$ 仅布置压力 $p_j$、单管质量流 $\dot{m}_j$ 与一阶迎风焓流 $\dot{H}_j$。正向流稳态下第 $i$ 控制体能量方程为：

$$
\dot{m} c_p (T_i - T_{i-1}) = (\mathrm{UA})_i (T_{w,i} - T_i)
$$

其体心温度传递关系为：

$$
T_i - T_{w,i} = \underbrace{\frac{1}{1 + \mathrm{NTU}_i}}_{\Lambda_\mathrm{UP}} (T_{i-1} - T_{w,i})
$$

显然，对**任意**流量（包括 $\dot{m}\to 0^+$ 的极低流量自然循环工况，任意 $\mathrm{NTU}_i \in [0,\infty)$），均有：

$$
0 < \Lambda_\mathrm{UP} = \frac{1}{1 + \mathrm{NTU}_i} \le 1
$$

因此该格式**无条件满足离散极值原理（Discrete Maximum Principle, DMP）**：所有控制体温度严格有界于入口流体温度与壁面温度构成的凸包之内，彻底杜绝奇偶振荡与非物理过冷/过热下冲。同时，全管 $N_w$ 个控制体的内部端面通量 $\dot{H}_2,\dots,\dot{H}_{N_w}$ 在有限体积求和时严格两两抵消（望远镜相消），全管瞬时及积分能量守恒恒达**机器精度**（$10^{-17}\sim 10^{-15}$）。需要客观说明的是，一阶迎风格式因出口取末体体心值（存在半格偏移），在粗网格下存在 $O(1/N_w)$ 的一阶空间数值扩散误差，通过适当加密（如 `IHX_Upwind` 默认取端面数 $N=40$，对应体心控制体数 $N_w=N-1=39$）即可兼顾高精度与绝对单调稳定性。

### 3.2 六大核心工程改造与控制方程实现

#### 改造一：双向流 `semiLinear`/`inStream` 与端口语义修正

`pipe_upwind.mo`（L133–L151, L337–L348）彻底修正了原 `pipe.mo` L12 `portA.h_outflow = inStream(portA.h_outflow)` 在倒流时的自引用代数环，直接令端口流出比焓等于相邻体心比焓：

$$
\mathrm{portA.h\_outflow} = h_1, \qquad \mathrm{portB.h\_outflow} = h_{N_w}
$$

引入结构参数 `allowFlowReversal`（默认 `true`），采用 Modelica 4.0 标准算子 `semiLinear` 构造全部 $N$ 个端面的一阶迎风焓流：

$$
\begin{aligned}
\dot{H}_1 &= \mathrm{semiLinear}\!\left(\dot{m}_1,\ \mathrm{inStream}(\mathrm{portA.h\_outflow}),\ h_1\right), \\
\dot{H}_j &= \mathrm{semiLinear}\!\left(\dot{m}_j,\ h_{j-1},\ h_j\right) \quad (j = 2,\dots,N_w), \\
\dot{H}_N &= \mathrm{semiLinear}\!\left(\dot{m}_N,\ h_{N_w},\ \mathrm{inStream}(\mathrm{portB.h\_outflow})\right)
\end{aligned}
$$

该构造在零流量处焓流连续（分段导数无跳变），支持流量从正向光滑反转至负向；当明确仅需正向流时，可将 `allowFlowReversal` 设为 `false` 切入纯正向轻量化模式，并由内置 warning 断言监测非法负流量。

#### 改造二：三纯 MSL 钠工质按 `Medium.ThermoStates` 自动分支（攻克 `Sodium_table` 反演 `6180`）

核查库内全部 3 种纯 MSL 零外部依赖钠工质（表 3-1）发现，各介质的主独立变量 `Medium.ThermoStates` 与有效温区存在本质差异：

**表 3-1 库内三种纯 MSL 钠工质特性与自动分支策略**

| 介质包名 | 基类与 `ThermoStates` | 有效温区 | 既有 `pipe.mo` 兼容痛点 | `pipe_upwind.mo` 自动适配策略 |
|---|---|---|---|---|
| `Sodium` | `PartialPureSubstance` (`ph`)，单字段轻量记录 `{h}` | $371.15\text{–}1400\ \mathrm{K}$（$98\text{–}1126.85\ ^\circ\mathrm{C}$） | `pressure(state)` 恒返回 `reference_p`；旧动态动量 `der(rho)` 报 `6180` | `use_h_state=true`：以 `h[Nw]` 为主状态（`StateSelect.prefer`），调 `setState_phX(p_vol, h)`，不访问 `pressure(state)` |
| `ConstantPropertyLiquidSodium` | `PartialSimpleMedium` (`pT`) | $273.15\text{–}1400\ \mathrm{K}$ | 仅 `h` 初始化忽略 `T_start` | `use_h_state=false`：以 `T[Nw]` 为主状态，调 `setState_pTX(p_vol, T)`，编译期直用 `T_init` |
| `Sodium_table` | `Incompressible.TableBased` (`T`) | $473.15\text{–}923.15\ \mathrm{K}$（$200\text{–}650\ ^\circ\mathrm{C}$） | 旧 `pipe` 默认 $T_\mathrm{start}=298.15\ \mathrm{K}$ 直接越界；调 `setState_phX` 触发黑盒 `T_ph` 反演报 `6180` | `use_h_state=false`：默认 $T_\mathrm{start}=750\ \mathrm{K}$ 安全居中；以 `T[Nw]` 为主状态直接调 `setState_pTX`，**彻底绕开黑盒反演求导** |

（注：库内另存 `Sodium_simpleLinear.mo` 强依赖外部 `TRANSFORM` 库，不在纯 MSL 零依赖支持路径内。）

`pipe_upwind.mo`（L15–L18, L315–L321）在编译期通过布尔结构常量：

```modelica
final parameter Boolean use_h_state =
  (Medium.ThermoStates == IndependentVariables.ph or
   Medium.ThermoStates == IndependentVariables.phX);
```

自动分派主状态与 `setState_*` 调用，且绝不调用 `Medium.pressure(state)` 或直读记录内部私有字段，从机制上实现三纯 MSL 钠工质 100% 零 `6180` 兼容。

#### 改造三：动态动量去 `der(rho)` 与无质量贮存主状态显热方程（攻克 `6180` 与编译器 Error 100）

围绕动态动量下的符号求导难题，本次完成了三层协同攻关（`pipe_upwind.mo` L72–L81, L329, L353–L377）：

1. **动量方程消去 `der(rho)`**：利用精确代数恒等式 $\rho_i u_i \equiv \frac{\dot{m}_{\mathrm{avg},i}}{A_i}$，将原 `pipe.mo` L132 的 `der(rho[i]*u[i])*L[i]` 严格改写为：
   $$
   \frac{L_i}{A_i}\frac{\mathrm{d}\dot{m}_{\mathrm{avg},i}}{\mathrm{d}t} = p_i - p_{i+1} - \Delta p_i \quad (\text{动态动量}); \qquad 0 = p_i - p_{i+1} - \Delta p_i \quad (\text{稳态动量})
   $$
   同时将 `Re[i]` 替换为 $C^\infty$ 无穷阶可导纯内联式 $\mathrm{Re}_i = \sqrt{\left(\frac{\dot{m}_{\mathrm{avg},i} D_{h,i}}{A_i \mu_i}\right)^2 + 1}$（移除了含 `noEvent(abs)` 与 `assert` 的外部 `reynoldsNumberSmooth` 函数调用），彻底消除动态动量降阶对 `Re` 求导触发的 `6180`。
2. **Index-1 质量动态联动保护**：当变物性不可压缩钠（$\partial \rho / \partial p = 0$）同时开启 `momentumDynamics=DynamicFreeInitial` 与 `massDynamics=FixedInitial` 时，Sysplorer 符号降阶会产生 $\mathrm{der}(\dot{m}_{\mathrm{avg}}) \to \mathrm{der}(\mathrm{der}(\rho)) \to \mathrm{der}(Q) \to \mathrm{der}(\mu)$ 的二阶导数级联并报错 `6180`。通过将默认质量动态设为：
   ```modelica
   parameter Dynamics massDynamics =
     if momentumDynamics == Dynamics.SteadyState then energyDynamics else Dynamics.SteadyState;
   ```
   稳态动量下保留完整热膨胀质量贮存 $\mathrm{der}(M_i)=(\dot{m}_i-\dot{m}_{i+1})n_\mathrm{pipe}$；动态动量下自动切换 `massDynamics=SteadyState` 切断高阶导数链，且严禁对 `m_flow` 施加 `FixedInitial` 硬初值以防 Index-2 过约束。
3. **主状态定压显热演化方程（攻克 Error 100 并消除虚假源项）**：当 `massDynamics == SteadyState`（无质量贮存，$\dot{m}_i = \dot{m}_{i+1}$）时，若能量方程仍保留 $\frac{\mathrm{d}(\rho_i u_i V_i)}{\mathrm{d}t} = M_i\dot{u}_i + u_i V_i\dot{\rho}_i$，会在变密度下凭空引入虚假质量变化源项 $u_i V_i\dot{\rho}_i$ 并导致结果依赖参考焓零点（首轮盲审管道 P1-01）；而若改写为对标有 `StateSelect.never` 的 `IE[i]` 求导 `M[i]*der(IE[i])`，在 `VP2_DynMom` 实测中触发 Sysplorer 2026b 编译器内部错误 `(100)`。最终采用直接对 `StateSelect.prefer` 主状态求导的三分支严格一致储能表达：
   $$
   Q_{\mathrm{storage},i} = \begin{cases}
   0, & \text{energyDynamics} = \text{SteadyState} \\
   M_i \dfrac{\mathrm{d}h_i}{\mathrm{d}t} \ (\text{use\_h\_state}) \ \text{或}\ M_i c_{p,i} \dfrac{\mathrm{d}T_i}{\mathrm{d}t}, & \text{massDynamics} = \text{SteadyState} \\
   \dfrac{\mathrm{d}(\rho_i u_i V_i)}{\mathrm{d}t}, & \text{动态质量模式}
   \end{cases}
   $$
   $$
   Q_{\mathrm{storage},i} = (\dot{H}_i - \dot{H}_{i+1})n_\mathrm{pipe} + Q_i
   $$
   数学上，对不可压缩钠 $u_i = h_i - p_\mathrm{ref}/\rho_i$ 满足 $\frac{\mathrm{d}(M_i h_i - p_\mathrm{ref}V_i)}{\mathrm{d}t} - h_i\frac{\mathrm{d}M_i}{\mathrm{d}t} \equiv M_i\dot{h}_i$，对温压/查表钠满足 $\dot{h}_i \equiv c_{p,i}\dot{T}_i$，100% 消除了虚假 $h\dot{\rho}V$ 源项与焓零点依赖，同时彻底绕开编译器 Error 100 与 `6180`，并通过 `Q_storage = sum(Q_storage_cell)` 向外统一暴露控制方程实际计入的储能率。

#### 改造四：$C^1$ 光滑 `WeishachSmooth` 与零流精确 Hagen–Poiseuille 压降对齐

1. **消除 `Re=2300` 硬跳变**：新建 `Fluid/Utilities/PressureDrop/WeishachSmooth.mo`，保留原层流段（$Re \le 2000$，$f = 64/\max(Re,1)$）与湍流 Weishach 段（$Re \ge 3000$，$f = 0.0055\big[1+(20000e+10^6/Re)^{1/3}\big]$），在过渡区 $Re \in (2000, 3000)$ 引入归一化坐标 $s=(Re-2000)/1000$ 的**三次 Hermite 插值**：
   $$
   f(Re) = h_{00}(s)f_1 + h_{10}(s)\Delta Re\,f'_1 + h_{01}(s)f_2 + h_{11}(s)\Delta Re\,f'_2
   $$
   其中 $h_{00}=(1+2s)(1-s)^2$、$h_{10}=s(1-s)^2$、$h_{01}=s^2(3-2s)$、$h_{11}=s^2(s-1)$，在两端点同时严格匹配函数值与一阶导数，彻底消除原 `Weishach.mo` 在 $Re=2300$ 处 $1.73\times$（$e=1.6\times 10^{-3}$）至 $2.83\times$（$e=0.0965$）的剧烈跳变。
2. **零流层流精确 Hagen–Poiseuille 压降对齐**：在 `PartialCellPressureDrop.mo`（L31, L44–L46）中，针对首轮盲审指出的“常规 $\sqrt{u^2+10^{-12}}$ 正则化在极低雷诺数下与 `Re` 正则尺度不匹配”问题，创新构造与平滑雷诺数同尺度的光滑速度幅值：
   $$
   u_{\mathrm{abs,smooth},i} = \frac{\mathrm{Re}_i\,\mu_i}{\rho_i D_{h,i}}, \qquad \Delta p_{f,i} = \mathrm{CF}_\mathrm{dp}\,f_{W,i}\frac{L_i}{D_{h,i}}\frac{\rho_i u_i u_{\mathrm{abs,smooth},i}}{2}
   $$
   当处于层流区 $f_{W,i}=64/\mathrm{Re}_i$ 时，分子分母中的平滑 $\mathrm{Re}_i$ **精确代数抵消**：
   $$
   \Delta p_{f,i} = \mathrm{CF}_\mathrm{dp}\cdot\frac{64}{\mathrm{Re}_i}\cdot\frac{L_i}{D_{h,i}}\cdot\frac{\rho_i u_i}{2}\cdot\frac{\mathrm{Re}_i\mu_i}{\rho_i D_{h,i}} = \mathrm{CF}_\mathrm{dp}\cdot\frac{32\mu_i L_i}{D_{h,i}^2}u_i
   $$
   在任意近零流量下严格还原经典圆管层流 **Hagen–Poiseuille 解析斜率**，而在高雷诺数湍流区 $u_{\mathrm{abs,smooth},i}\to|u_i|$ 自动过渡为带符号双向摩擦压降，同时完整接线了 `CF_PressureLoss` 并将默认绝对粗糙度由 $0.0015\ \mathrm{m}$ 修正为不锈钢管典型值 $2.5\times 10^{-5}\ \mathrm{m}$。

#### 改造五：体心传热/压降子模型体系与几何参数解耦

为保持原 `circle.mo`/`core.mo`/`Detail.mo` 零改动，同时消除体心管道与端面子模型的接口冗余，新建了全套带 `constrainedby` 契约的体心子模型家族：
- **传热子包**（`Fluid/Pipes/BaseClasses/HeatTransfer/`）：`PartialCellHeatTransfer` 基类 + `circle_Cell`（Lyon 式 $\mathrm{Nu}=5.5+0.025(\mathrm{Re}\cdot\mathrm{Pr})^{0.8}$）+ `core_Cell`（Westinghouse 棒束式 $\mathrm{Nu}=4.0+0.33(P/D)^{3.8}(\mathrm{Pe}/100)^{0.8}+0.16(P/D)^5$，继承 $C^\infty$ 平滑 $\mathrm{Re}$ 修复原 `core.mo` 零流 $\mathrm{Pe}^{0.8}$ 导数奇异）。
- **压降子包**（`Fluid/Pipes/BaseClasses/PressureDrop/`）：`PartialCellPressureDrop` 基类 + `Detail_Cell`（默认 `WeishachSmooth`，可通过 `useSmoothWeishach=false` 切回原 `Weishach`）+ `Constant_Cell`（常摩擦系数 `f_const=0.02`，补全原空壳 `Constant.mo`）。
- **独立几何参数解耦**：将 `A_cross` 由 `final parameter` 提升为可覆盖 `parameter`（默认 $\pi D_h^2/4$），并新增 `P_heat`（默认 $\pi D_h$）与有效接入的 `L_heat_cell = fill(L_heat/Nw, Nw)`，使对流总热导严格按 $\mathrm{UA}_{\mathrm{conv},i} = \mathrm{CF}\cdot\gamma_i\cdot N_t\cdot P_{\mathrm{heat},i}\cdot L_{\mathrm{heat,cell},i}$ 计算，流阻与控制体容积按真实 `A_cross` 和 `L` 计算，从而在 IHX 壳侧等非圆管束通道中彻底解耦水力直径、真实净流通截面积与有效换热周长。

#### 改造六：编译期初值剖面、条件组件规范与安全护栏

- **编译期预计算沿轴初值**：支持 `initFromEnthalpy`（默认 `false`）、`useInitialProfile` 与向量 `T_start_vec[Nw]` / `h_start_vec[Nw]`，在参数期一次性完成初值换算，使 `initial equation` 退化为纯线性显式约束，极大加速大网格变物性钠 $t=0$ 初始化收敛。
- **严守 Modelica 4.0 条件组件规范**：仅当 `wallHeatTransfer=true` 时连接 `wall` 端口，`heatTransfer` 非条件实例化，绝热时自动得 `Q=0, T_wall=T`。
- **安全护栏**：修复 `X_start = Medium.reference_X[1:Medium.nXi]` 零维切片安全；补齐几何与系数 `min` 约束；内置 3 条运行断言（限制 `momentumDynamics` 仅取 `SteadyState` 或 `DynamicFreeInitial`；禁止 `wallHeatTransfer=true` 且 `L_heat<=0`；`allowFlowReversal=false` 下出现负流量预警）。

### 3.3 新旧管道核心特性逐项对照

**表 3-2 原生产管道 `pipe.mo` 与新迎风管道 `pipe_upwind.mo` 全维度改造明细**

| 维度 | 原生产管道 `pipe.mo`（冻结保护） | 新迎风管道 `pipe_upwind.mo` |
|---|---|---|
| **空间离散格式** | $N$ 端面节点算术平均（中心差分），$\mathrm{NTU}_i>2$ 必奇偶振荡 | $N_w=N-1$ 体心一阶迎风 FVM，无条件满足 DMP（零振荡） |
| **流向与可逆流** | 仅正向流；`portA.h_outflow` 自引用环；压降 $u^2$ 不变号 | 默认 `allowFlowReversal=true`（`semiLinear`/`inStream` + $u\cdot u_\mathrm{abs,smooth}$ 双向压降） |
| **工质兼容性** | 固定 `setState_phX`；`Sodium_table` 报 `6180` 且默认 $298.15\ \mathrm{K}$ 越界 | 按 `Medium.ThermoStates` 自动分支（`h` 或 `T` 主状态），默认 $T_\mathrm{start}=750\ \mathrm{K}$ 全覆盖三纯 MSL 钠 |
| **动态动量与守恒** | `der(rho*u)*L` 触发 `6180`；无质量-能量解耦机制 | `der(m_flow_avg)*L/A` 消去 `der(rho)` + 动态动量自动配 `massDynamics=SteadyState` + 主状态显热方程（零 `6180`、零 Error 100、无虚假源项） |
| **摩擦系数与零流压降** | `Weishach`（$Re=2300$ 硬跳变 $1.73\text{–}2.83\times$）；`CF_PressureLoss` 断链；默认粗糙度 $0.0015\ \mathrm{m}$ | `WeishachSmooth`（$C^1$ 三次 Hermite 平滑）；零流精确还原 Hagen–Poiseuille 解析斜率；`CF_PressureLoss` 接线；默认粗糙度 $2.5\times 10^{-5}\ \mathrm{m}$ |
| **非圆几何解耦** | `A_cross` 锁死 $\pi D_h^2/4$，换热周长锁死 $\pi D_h$，`L_heat` 未接 | `A_cross`、`P_heat`、`L_heat` 独立可配且默认圆管向后兼容 |
| **初始化与观测接口** | 仅标量 `h_start` 生效（`T_start` 失效）；缺统一聚合诊断 | 支持 `T_start`/`h_start` 及沿轴向量剖面；完整暴露 `H_flow_in/out`、`E_inv`、`Q_storage`、`UA_conv`、`T_face[N]` 等契约诊断量 |

---

## 第 4 章 带真实壁面 IHX 与方案 A 物理对齐

### 4.1 物理壁阻天花板机理：为何 $L=2.0\ \mathrm{m}$ 无法物理达成 $440/530\ ^\circ\mathrm{C}$

在前期建模中，旧 `HE1.mo` 采用侯斌（2018）表 4 概念管长 $L=2.0\ \mathrm{m}$、$n_\mathrm{tubes}=1440$（4 台×360 根）、换热管 $\phi 16\times 1.2\ \mathrm{mm}$ 时，仅设 $\mathrm{CF}=1.086$ 即可命中 $440/530\ ^\circ\mathrm{C}$ @ $40\ \mathrm{MW}$ 设计点；但将其商业零壁阻组件 `TYThermoFluidSys.Thermal.TubeWall` 替换为真实的 AISI 316 径向导热壁面后，换热量骤降至约 $35.5\ \mathrm{MW}$（出口 $454.6/516.0\ ^\circ\mathrm{C}$）。其背后的第一性原理定量解释如下：

1. **设计工况对数平均温差（LMTD）与总传热热导需求**：  
   在尹凯（2024）小温差设计边界下（一次侧 $550\to 440\ ^\circ\mathrm{C}$、二次侧 $430\to 530\ ^\circ\mathrm{C}$、$Q_\mathrm{des}=40\ \mathrm{MW}$），逆流热端端差 $\Delta T_\mathrm{hot}=550-530=20\ \mathrm{K}$，冷端端差 $\Delta T_\mathrm{cold}=440-430=10\ \mathrm{K}$：
   $$
   \mathrm{LMTD}_\mathrm{des} = \frac{20 - 10}{\ln(20/10)} = 14.427\ \mathrm{K}, \qquad \mathrm{UA}_\mathrm{req} = \frac{Q_\mathrm{des}}{\mathrm{LMTD}_\mathrm{des}} = \frac{40\ \mathrm{MW}}{14.427\ \mathrm{K}} = 2.773\ \mathrm{MW/K}
   $$
2. **侯斌（2018）表 4 概念管长 $L=2.0\ \mathrm{m}$ 的原始温差错配**：  
   核对侯斌（2018）表 4 可见，其 $L=2.0\ \mathrm{m}$ 系针对 CEFR 风格大温差工况（一次侧 $516\to 353\ ^\circ\mathrm{C}$、二次侧 $310\to 495\ ^\circ\mathrm{C}$）拟定，该工况热端端差 $21\ \mathrm{K}$、冷端端差 $43\ \mathrm{K}$，$\mathrm{LMTD}_\mathrm{HB} = (43-21)/\ln(43/21) = 30.70\ \mathrm{K}$，40 MW 仅需 $\mathrm{UA}_\mathrm{HB} = 1.303\ \mathrm{MW/K}$（不足本课题所需 $\mathrm{UA}_\mathrm{req}$ 的一半！）。
3. **AISI 316 金属管壁导热上限（物理天花板）**：  
   对 $\phi 16\times 1.2\ \mathrm{mm}$（$r_\mathrm{out}=8.0\ \mathrm{mm},\ r_\mathrm{in}=6.8\ \mathrm{mm}$）、$n_\mathrm{tubes}=1440$、$L=2.0\ \mathrm{m}$ 的 AISI 316 管束（IAEA-THPH 2008，在典型平均壁温 $485\ ^\circ\mathrm{C}=758.15\ \mathrm{K}$ 下 $k=21.159\ \mathrm{W/(m\cdot K)}$），纯金属圆柱壁的径向导热热导上限为：
   $$
   G_\mathrm{wall,max} = \frac{2\pi L\,n_\mathrm{tubes}\,\bar{\lambda}}{\ln(r_\mathrm{out}/r_\mathrm{in})} = \frac{2\pi \times 2.0 \times 1440 \times 21.159}{\ln(8.0/6.8)} = \mathbf{2.356\ \mathrm{MW/K}} < \mathrm{UA}_\mathrm{req} = \mathbf{2.773\ \mathrm{MW/K}}
   $$
   （即便取 $500\ ^\circ\mathrm{C}$ 参考点 $k=21.394\ \mathrm{W/(m\cdot K)}$，上限亦仅 $2.382\ \mathrm{MW/K}$；若取旧工程近似 `Steel316L` 则仅 $2.21\text{–}2.23\ \mathrm{MW/K}$）。由于总传热热阻为壳侧对流、管壁导热与管侧对流三者串联：
   $$
   \frac{1}{\mathrm{UA}} = \frac{1}{G_\mathrm{shell}} + \frac{1}{G_\mathrm{wall}} + \frac{1}{G_\mathrm{tube}} \implies \mathrm{UA} < G_\mathrm{wall,max} < \mathrm{UA}_\mathrm{req}
   $$
   因此，在 $L=2.0\ \mathrm{m}$ 几何下，**无论将两侧对流换热系数乘子 `CF_HeatTransfer` 调至多大（甚至趋于无穷大），系统总热导永远无法突破 $2.356\ \mathrm{MW/K}$ 的物理壁阻天花板**（实测 `CF` 从 $1.0$ 提高 $50\%$ 至 $1.5$，总换热量仅增 $4.1\%$ 至 $36.55\ \mathrm{MW}$）。旧 `HE1` 之所以能凑到 $440/530\ ^\circ\mathrm{C}$，纯粹是因为商业组件 `TubeWall` 设置了 `exposeState_a=true, exposeState_b=true`（$1/G_\mathrm{wall}\equiv 0$），抹去了占比约 $40\%\text{–}55\%$ 的管壁主热阻。

### 4.2 径向积分热导率壁面 `WallConduction` 与多材料包体系

为在纯 MSL 环境下精确刻画液态钠 IHX 管壁径向导热与蓄热特性，新建统一基类 `Thermal/Wall/PartialRadialWall.mo` 并升级重构 `Thermal/Wall/WallConduction.mo`（仅保留径向导热，不加轴向导热）：

1. **单节点精确积分与 $n_R\ge 2$ 几何中点圆柱分层**：
   - 将径向等厚划分为 $n_R$ 环（界面半径 $r_j = r_\mathrm{in} + j\frac{r_\mathrm{out}-r_\mathrm{in}}{n_R}$），节点半径取**几何中点** $r_{\mathrm{mid},j} = \sqrt{r_{j-1}r_j}$。
   - 对 $n_R=1$（默认）：$r_{\mathrm{mid},1}=\sqrt{r_\mathrm{in}r_\mathrm{out}}$ 满足 $\ln(r_{\mathrm{mid},1}/r_\mathrm{in})=\ln(r_\mathrm{out}/r_{\mathrm{mid},1})=\frac{1}{2}\ln(r_\mathrm{out}/r_\mathrm{in})$，内外半壁分别采用局部积分平均热导率 $\bar{\lambda}(T_{\mathrm{metal},a}, T_m)$ 与 $\bar{\lambda}(T_{\mathrm{metal},b}, T_m)$：
     $$
     Q_a = \frac{2\pi L_i n_\mathrm{tubes}\,\bar{\lambda}(T_{\mathrm{metal},a}, T_m)}{\ln(r_{\mathrm{mid},1}/r_\mathrm{in})}(T_{\mathrm{metal},a} - T_m), \qquad
     Q_b = \frac{2\pi L_i n_\mathrm{tubes}\,\bar{\lambda}(T_{\mathrm{metal},b}, T_m)}{\ln(r_\mathrm{out}/r_{\mathrm{mid},1})}(T_{\mathrm{metal},b} - T_m)
     $$
     稳态 $Q_a = -Q_b$ 时中间项 $K_\mathrm{int}(T_m)$ 严格望远镜相消，以 $10^{-16}$ 机器精度还原变热导率圆柱径向解析解，且瞬态内外半壁变物性严格精确。
   - 对 $n_R\ge 2$：各环体积 $V_{i,j}=\pi(r_j^2-r_{j-1}^2)L_i n_\mathrm{tubes}$，各环质量锁定参考密度 $m_{i,j}=V_{i,j}\rho_\mathrm{ref}$（杜绝变密度引起壁体质量不守恒），逐环能量方程 $m_{i,j}c_p(T_{i,j})\dot{T}_{i,j}=Q_{\mathrm{net},i,j}$，且稳态全链对数热阻与 $K_\mathrm{int}$ 依然严格望远镜相消等同解析解。
2. **污垢外表面与金属表面温度解耦**：显式引入金属表面温度 $T_{\mathrm{metal},a}, T_{\mathrm{metal},b}$，建立污垢串联温降方程 $T_{\mathrm{port},a} - T_{\mathrm{metal},a} = R_{f,\mathrm{in,seg}} Q_a$（外侧同理），金属内部 $\bar{\lambda}$ 严格按 $T_{\mathrm{metal},a/b}$ 计算；当 $R_\mathrm{foul}=0$ 时恒等退化，当 `includeWallConduction=false` 时仍保留外侧污垢热阻串联。
3. **全 4 态初始化与稳健化**：支持 `FixedInitial`/`SteadyStateInitial`/`DynamicFreeInitial`/`SteadyState`，支持沿轴初温向量 `T_start_vec[N]`、可选 `useHomotopy` 同伦及 `useConstantProperties`（同步冻结 `cp_ref` 与 `k_ref`）。
4. **零依赖 `replaceable package` 多材料库（`Thermal/Wall/Materials/`）**：全部继承 `PartialWallMaterial`，内置 $T_\mathrm{floor}=250\ \mathrm{K}$ 处 $C^1$ 连续常导热率线性延拓（严格满足全实数域 $\mathrm{d}K_\mathrm{int}/\mathrm{d}T \equiv k(T) > 0$，杜绝负温零导热伪根），汇总如表 4-1：

**表 4-1 `Thermal/Wall/Materials/` 内置零外部依赖壁材物性包一览**

| 材料包名 | 文献出处与适用温区 | $\rho(T)\ [\mathrm{kg/m^3}]$ | $c_p(T)\ [\mathrm{J/(kg\cdot K)}]$ | $k(T)\ [\mathrm{W/(m\cdot K)}]$ | $500\ ^\circ\mathrm{C}$ 参考值 ($\rho / c_p / k$) | 用途定位 |
|---|---|---|---|---|---|---|
| **`Steel316_IAEA`**（默认） | IAEA-THPH (2008) Eqs. 6.25–6.27, $300\text{–}1700\ \mathrm{K}$ | $8084 - 0.4209T - 3.894\times 10^{-5}T^2$ | $462 + 0.134T$ | $9.248 + 0.01571T$ | $7735.3 / 565.6 / 21.394$ | **全系统默认主材** |
| `Steel316L` | 既有工程近似, $300\text{–}1000\ \mathrm{K}$ | $7980$ | $500$ | $8.5 + 0.015T$ | $7980.0 / 500.0 / 20.097$ | 老报告基准一键回归 |
| `Steel316L_NIST` | Pichler (2020/2022) NIST SRM, $500\text{–}1250\ \mathrm{K}$ | $8052 - 0.564T$ | $459 + 0.1432T$ | $8.98 + 0.0157T - 1.5\times 10^{-6}T^2$ | $7615.9 / 569.7 / 20.222$ | 316L 实测对照 |
| `SS304_TRACE` | HEDL TID-26666 (1976), $300\text{–}1700\ \mathrm{K}$ | $7984 - 0.2651T - 1.158\times 10^{-4}T^2$ | 4 阶多项式 | $8.116 + 0.01618T$ | $7709.8 / 552.5 / 20.626$ | 304 对比（零依赖移植） |
| `HT9` | 400 系铁素体钢, $300\text{–}1500\ \mathrm{K}$ | $7470$ | $460$ | $17.622 + 0.02428T - 1.696\times 10^{-5}T^2$ | $7470.0 / 460.0 / 26.256$ | 高导热对比材料 |
| `Tabulated` | 通用分段表基包（默认 IAEA 316 采样） | 分段线性插值 | 分段线性插值 | 分段线性 $k\to C^1$ 分段二次 $K_\mathrm{int}$ | 可按任意表扩展 | 用户自定义合金扩展接口 |

### 4.3 方案 A 纯物理对齐与壳侧真实几何还原

#### 1. 方案 A 有效换热管长纯物理标定（$L_\mathrm{total}=4.65\ \mathrm{m},\ \mathrm{CF}=1.0$）

面对 $L=2.0\ \mathrm{m}$ 的物理天花板，本工程坚决否决“削弱壁阻”或“人为放大 CF”的伪标定做法，严格执行**方案 A（物理优先对齐）**：
- 完整保留 `Steel316_IAEA` 真实径向导热壁阻；
- 锁定对流传热修正乘子 $\mathrm{CF\_HeatTransfer}=1.0$（纯物理 Lyon 基准）；
- 参照张厚明（2014）图 4 给出的直管逆流快堆 IHX 有效换热高度 **$4.22\ \mathrm{m}$**，以及 IAEA-TECDOC-1531（2006）全球快堆 IHX 有效管长区间 **$3\text{–}8\ \mathrm{m}$**，将 `IHX.mo` 默认有效换热管长标定为 **$L_\mathrm{total}=4.65\ \mathrm{m}$**（此时管壁导热上限提升至 $G_\mathrm{wall}\approx 5.54\ \mathrm{MW/K}$，留足与两侧液钠对流串联达成 $\mathrm{UA}_\mathrm{req}=2.773\ \mathrm{MW/K}$ 的物理裕度；需要与侯斌表 4 概念尺寸对比时可在参数面板一键改回 $L_\mathrm{total}=2.0\ \mathrm{m}$）。

#### 2. 扣除中心下降管与壳侧真实净流通面积解耦

旧 `HE1.mo` 计算壳侧几何时既未扣除侯斌表 4 规定的中心下降管（内径 $100\ \mathrm{mm}$），又受限于旧 `pipe.mo` 用圆管面积 $\pi D_{h,\mathrm{shell}}^2/4$ 代替真实壳侧流道面积的隐性近似。本次在 `IHX.mo` 与 `UpwindPipeChannel` 中实现了两步精确还原（表 4-2）：

1. **扣除中心下降管**（默认 `deductDowncomer=true`，取工程壁厚 $5\ \mathrm{mm}$ 得 $D_\mathrm{downcomer,out}=0.110\ \mathrm{m}$）：
   $$
   A_\mathrm{shell,free} = \frac{\pi}{4}\left(D_\mathrm{shell,in}^2 - D_\mathrm{downcomer,out}^2 - n_\mathrm{tubes,unit} D_\mathrm{tube,out}^2\right) = 0.077158\ \mathrm{m}^2
   $$
   $$
   P_\mathrm{shell,wet} = \pi\left(D_\mathrm{shell,in} + D_\mathrm{downcomer,out} + n_\mathrm{tubes,unit} D_\mathrm{tube,out}\right) = 19.8549\ \mathrm{m}, \qquad D_{h,\mathrm{shell}} = \frac{4A_\mathrm{shell,free}}{P_\mathrm{shell,wet}} = 0.015544\ \mathrm{m}
   $$
2. **独立解耦壳侧真实单管净流通面积与管外换热周长**（`useTrueShellFlowArea=true`, `correctShellArea=true`）：  
   - **真实净流通面积**：单管分摊壳侧净流通面积 $A_\mathrm{flow,single} = A_\mathrm{shell,free}/360 = 2.14326\times 10^{-4}\ \mathrm{m}^2$；若沿用旧圆管近似 $\pi D_{h,\mathrm{shell}}^2/4 = 1.89772\times 10^{-4}\ \mathrm{m}^2$，将导致 **$-11.46\%$ 的壳侧流体容积与滞留时间低估**，以及 **$+12.94\%$ 的壳侧流速高估**！借助 `pipe_upwind` 独立参数 `A_cross`，`UpwindPipeChannel` 在 $L=2.0\ \mathrm{m}$ 时全壳侧净容积精确等于 $4\times A_\mathrm{shell,free}\times 2.0 = \mathbf{0.61726\ \mathrm{m}^3}$（$L=4.65\ \mathrm{m}$ 时为 $\mathbf{1.43513\ \mathrm{m}^3}$），彻底消除该几何失真。
   - **真实换热周长**：壳侧传热有效周长仅为管外表面周长 $P_\mathrm{heat,single}=\pi D_\mathrm{tube,out}$（外套筒内壁与下降管外壁不参与管内外换热）。`IHX.mo` 统一向两侧通道传入纯 `CF_HeatTransfer=1.0` 与 `P_heat_single`：`UpwindPipeChannel` 直接透传至 `pipe_upwind.P_heat`（零重复折算），而 `LegacyPipeChannel` 内部按 $\mathrm{CF}_\mathrm{eff}=\mathrm{CF}\cdot P_\mathrm{heat,single}/(\pi D_h)$ 等效折算后传给原 `pipe.mo`，兼顾精确性与老基准零回归。

**表 4-2 IHX 壳侧几何与面积/容积口径演进定量对比**

| 几何物理量 | 老基准（不扣下降管 + 圆管等效） | 过渡口径（扣下降管 + 圆管等效） | 新终态口径（扣下降管 + `UpwindPipeChannel` 真实净面积） |
|---|---|---|---|
| 单台壳侧净流通面积 $A_\mathrm{shell,free}\ [\mathrm{m}^2]$ | $0.086661$ | $0.077158$ | $0.077158$ |
| 单台壳侧湿周 $P_\mathrm{shell,wet}\ [\mathrm{m}]$ | $19.5093$ | $19.8549$ | $19.8549$ |
| 壳侧水力直径 $D_{h,\mathrm{shell}}\ [\mathrm{mm}]$ | $17.768$（旧 `HE1` 取 $17.8$） | $15.544$ | $15.544$ |
| 模型单管流通面积 $[\mathrm{m}^2]$ | $2.4795\times 10^{-4}$（$\pi D_h^2/4$） | $1.8977\times 10^{-4}$（$\pi D_h^2/4$） | **$2.1433\times 10^{-4}$（$A_\mathrm{shell,free}/360$）** |
| 相对真实几何的容积 / 流速偏差 | 不扣下降管（含中心管占用区） | **容积 $-11.46\%$ / 流速 $+12.94\%$** | **容积 $0.00\%$ / 流速 $0.00\%$** |
| 全壳侧流体容积（$L=2.0\ \mathrm{m}$ / $4.65\ \mathrm{m}$）$[\mathrm{m}^3]$ | $0.71410$ / $1.66028$ | $0.54654$ / $1.27071$ | **$0.61726$ / $1.43513$** |

### 4.4 通道契约层 `Channels` 无损切换与完整诊断架构

为避免在 `IHX.mo` 中复制两套 500 行代码或侵入旧 `pipe.mo`，在 `Thermal/HeatExchange/Channels/` 下设计了面向契约的**可替换通道架构**：
- **`PartialIHXChannel`**：冻结统一端口（`portA`、`portB`、`wall[Nw]`）、能力参数 `supportsFlowReversal`、独立几何参数 `A_flow_single`/`P_heat_single` 及全部统一诊断输出（`T_face[N]`、`h_face[N]`、`T_cell[Nw]`、`H_flow_in/out`、`E_inv`、`Q_storage`、`UA_conv[Nw]`、`gamma_conv[Nw]`、`T_in/out`、`cp_in/out`）。
- **`LegacyPipeChannel`**：`final supportsFlowReversal=false`，原样封装 `SFR_Stirling.Fluid.Pipes.pipe`（方程零改动），作为 `IHX.mo` 默认通道以保障既有基线 100% 比特零回归。
- **`UpwindPipeChannel`**：`final supportsFlowReversal=true`，封装 `SFR_Stirling.Fluid.Pipes.pipe_upwind`，以 `initFromEnthalpy=false` + `T_start_vec` 初始化规避 `Sodium_table` 编译期反演，并直接透传真实 `A_cross`、`P_heat`、`energyDynamics_fluid` 与 `allowFlowReversal`。
- **`IHX_Upwind.mo` 薄壳快捷模型**：13 行代码继承 `IHX` 并将壳/管两侧 `redeclare` 为 `UpwindPipeChannel`，预设端面数 $N=40$（体心控制体与壁段数 $N_w=39$）、`useFluidProfileInit=true`、方案 A 管长 $L_\mathrm{total}=4.65\ \mathrm{m}$，保留完全一致的图标与 4 个流体端口坐标，支持 GUI 直接拖拽原位替换 `HE1`。
- **完整热力学诊断闭环**：`IHX.mo` 统一经通道契约计算独立焓差功率 `Q_shell_h`/`Q_tube_h`、稳态净不平衡 `Q_net_rel`、扣除壁与流体真实储能率（`Q_wall_storage + shell.Q_storage + tube.Q_storage`）的任意时刻瞬时闭合残差 `Q_closure_err`、同分母四项热阻分解（`R_shell/R_tube/R_wall/R_foul_fraction`，和恒为 1）、温度交叉保护标志 `lmtd_valid = (dT_hot_end >= 1e-3 and dT_cold_end >= 1e-3)` 及含污垢配置总热导上限 `UA_limit_configured`。

---

## 第 5 章 全量实证验收与双轮冷启动独立盲审闭环

本章汇集全部经 Sysplorer 2026b 实际编译仿真提取的量化证据，以及两轮外部异构 **GPT-6.3 Astra (`high`)** 冷启动纯盲审的发现与闭环整改对照。所有 6 个核心生产/测试模型静态 `CheckModel` 在 **1.63 s** 内 100% 全绿通过。

### 5.1 底层光滑摩擦函数 `WeishachSmooth` 扫点实证

对 `SFR_Stirling.Fluid.Utilities.PressureDrop.WeishachSmooth` 在全雷诺数区间（重点加密扫描 $Re\in[2000,3000]$ 及端点左右邻域）进行高精度数值扫点校验，结果如下：

- **光滑正定性**：在绝对光滑管下界（$e=0$）整个过渡区内取得严格正极小值 **$\min f = 0.031026$**（在典型不锈钢管相对粗糙度 $e=2.5\times 10^{-5}/0.02=1.25\times 10^{-3}$ 下 $\min f = 0.031063$），无任何下冲或负阻区；
- **端点连续性**：在 $Re=2000$ 与 $Re=3000$ 衔接处实测函数值跳变误差 **$C^0 = 3.2\times 10^{-14}$**，一阶导数 $\mathrm{d}f/\mathrm{d}Re$ 连续误差 **$C^1 = 1.8\times 10^{-11}$**（均为双精度机器舍入量级），彻底消除了原 `Weishach.mo` 在 $Re=2300$ 处高达 $1.73\times\sim 2.83\times$ 的事件跳变。

### 5.2 单管 `pipe_upwind` 15 项 Sysplorer 2026b 实测验收矩阵

基于纯 MSL 独立测试台 `Fluid/Pipes/test/test_pipe_upwind.mo`（基准工况：$N=21\ [N_w=20]$、$n_\mathrm{pipe}=5$、$L=4.0\ \mathrm{m}$、$D_h=0.02\ \mathrm{m}$、$\dot{m}_\mathrm{nom}=10.0\ \mathrm{kg/s}$、$T_\mathrm{in}=450\ ^\circ\mathrm{C}$、$p_\mathrm{out}=3.0\ \mathrm{bar}$、$Q_\mathrm{total}=600\ \mathrm{kW}$），两阶段累计执行 15+ 项覆盖全工质、全子模型、极端流况与守恒边界的实测验收，全部一次通过（表 5-1）：

**表 5-1 `pipe_upwind` 单管核心实测验收汇总表**

| 序号 | 算例标识 | 测试配置与考察目标 | 关键实测指标 | 验收判定 |
|---|---|---|---|---|
| 1 | `VP_Sodium` | 变物性钠 `Sodium`（`{h}` 自动分支），$600\ \mathrm{kW}$ 稳态加热 | $450.00 \to 494.81\ ^\circ\mathrm{C}$，瞬时能量闭合残差 $-4.38\times 10^{-17}$ | 通过 |
| 2 | `VP_CPLS` | 常物性钠 `ConstantPropertyLiquidSodium`（`{p,T}` 自动分支） | $450.00 \to 496.30\ ^\circ\mathrm{C}$，瞬时能量闭合残差 $7.09\times 10^{-16}$ | 通过 |
| 3 | `VP_Table` | 查表钠 `Sodium_table`（`{T}` 自动分支，原 `pipe` 报 `6180`） | **零 `6180` 一次通过**；$450.00 \to 497.40\ ^\circ\mathrm{C}$，闭合残差 $9.71\times 10^{-15}$ | 通过 |
| 4 | `VP_CoreConst` | 堆芯棒束 `core_Cell` + 常摩擦 `Constant_Cell` | $450.00 \to 494.81\ ^\circ\mathrm{C}$，闭合残差 $-2.07\times 10^{-15}$ | 通过 |
| 5 | `VP_CFdp2` | 摩擦修正乘子 `CF_PressureLoss = 2.0` 接线核验 | 摩擦压降 $\Delta p_f$ 严格加倍（2.000×），修复原 `pipe.mo` 断链 | 通过 |
| 6 | `VP2_PartHeat` | 有效加热长度 `L_heat = 0.5*L_total` 独立解耦校验 | 体心对流热导 `UA_conv` 精确减半（0.500×），流阻压降不变 | 通过 |
| 7 | `VP2_LaminarZero` | 极低雷诺数/近零流层流压降对齐校验 | 相对经典圆管 **Hagen–Poiseuille 解析压降误差仅 $3.67\times 10^{-8}$** | 通过 |
| 8 | `VP_LowFlow` | 1% 极低流量指数衰减（$t=20\ \mathrm{s}$ 起，$\tau=10\ \mathrm{s}$，降功率防超温） | 全管体心温度严格单调落在 $[453.41, 491.89]\ ^\circ\mathrm{C}$ 零振荡，闭合 $1.36\times 10^{-15}$ | 通过 |
| 9 | `VP_Reversal` | `Sodium` 双向倒流过零（$t=20\text{–}40\ \mathrm{s}$ $C^1$ 余弦 $+10\to 0\to -10\ \mathrm{kg/s}$） | 平滑跨过零流点（$t=30\ \mathrm{s},\ \dot{m}=-6.1\times 10^{-16}$），全时程正压、压降反号、DASSL 积分能量闭合 **$4.46\times 10^{-7}\sim 1.36\times 10^{-6}$** | 通过 |
| 10 | `VP2_Reversal_Table` | 查表钠 `Sodium_table` 双向 $C^1$ 余弦倒流过零（$0.25 Q_\mathrm{total}$ 保护） | $6.97\ \mathrm{s}$ 一次跑通，过零峰值 **$816.3\ \mathrm{K}$** 安全落于 $\le 923.15\ \mathrm{K}$ 有效温区内 | 通过 |
| 11–13 | `VP2_DynMom`（三钠） | `Sodium` / `CPLS` / `Sodium_table` 动态动量 `DynamicFreeInitial` | 三种纯 MSL 钠均**零 `6180`、零 Error 100** 通过（验证去 `der(rho)` + 自动 `massDynamics=SteadyState` + 主状态显热方程闭环） | 通过 |
| 14 | `VP2_DynMom_FreeAccel` | 定压差驱动动态动量自由加速瞬态 | 流量自静止按物理惯性平稳加速收敛，零数值异常 | 通过 |
| 15 | `VP_Adiabatic` | 绝热管道模式（`wallHeatTransfer=false`） | 严守 Modelica 4.0 条件端口规范，无悬空方程报错，$Q\equiv 0$ | 通过 |

### 5.3 `IHX` / `IHX_Upwind` 全矩阵实测与张厚明同工况对照

基于纯 MSL 稳态验收台 `test_IHX_Steady.mo` 与瞬态验收台 `test_IHX_Transient.mo` 完成 12+ 项核心矩阵（叠加扩展整改共 24 项联合验证全部通过），核心实测结论分为四组列述：

#### 1. `LegacyPipeChannel` 零回归与 `UpwindPipeChannel` 网格收敛（含方案 A $L=4.65\ \mathrm{m}$ 标定）

**表 5-2 `IHX` 与 `IHX_Upwind` 稳态精度、网格收敛及几何口径实测汇总**

| 算例类别 | 通道与关键参数配置 | 一次侧出口 ($^\circ\mathrm{C}$) | 二次侧出口 ($^\circ\mathrm{C}$) | 换热量 $Q$ (MW) | 核心结论与验证点 |
|---|---|---|---|---|---|
| **老报告历史对照** | `Legacy`, $L=2.0\ \mathrm{m}$, `Steel316L`, 不扣下降管, 不折面积, $\mathrm{CF}=1.086$ | $454.86$ | $515.84$ | $35.45$ | 与 2026-11-18 原验证报告精确一致 |
| **IAEA 新口径回归** | `Legacy`, $L=2.0\ \mathrm{m}$, `Steel316_IAEA`, 扣下降管, 折面积, $\mathrm{CF}=1.0$, $N=20$ | **$454.630$** | **$516.049$** | **$35.534$** | 契约层重构后与改动前基线**比特零回归** |
| **方案 A 标定基准** | `Legacy`, **$L=4.65\ \mathrm{m}$**, `Steel316_IAEA`, $\mathrm{CF}=1.0$, $N=20\ (N_w=19)$, 变物性钠 | **$439.93$** | **$529.74$** | $\approx 40.0$ | **纯物理精准对齐设计点 $440/530\ ^\circ\mathrm{C}$** |
| **`IHX_Upwind` $N=40$** | `Upwind`, **$L=4.65\ \mathrm{m}$**, `Steel316_IAEA`, $\mathrm{CF}=1.0$, $N=40\ (N_w=39)$, 真实净面积 | **$442.3$** | **$527.5$** | **$40.20$** | `IHX_Upwind` 默认配置；半格偏移呈一阶 $O(1/N_w)$ 特性 |
| **`IHX_Upwind` $N=60$** | `Upwind`, **$L=4.65\ \mathrm{m}$**, `Steel316_IAEA`, $\mathrm{CF}=1.0$, $N=60\ (N_w=59)$, 真实净面积 | **$441.5$** | **$528.2$** | 趋近 $40.0$ | 随 $N_w$ 加密严格按 $O(1/N_w)$ 单调收敛 |
| **`IHX_Upwind` 加密极限** | `Upwind`, **$L=4.65\ \mathrm{m}$**, $N=20/40/60/100\ (N_w=19/39/59/99)$ 网格序列 | 收敛至 **$439.9$** | 收敛至 **$529.7$** | 收敛至 $40.0$ | 精确 $O(1/N_w)$ 收敛至真解；**$N=100\ (N_w=99)$ 变物性钠零挂起**（攻克旧 R3 痛点） |

#### 2. 多工质、壳侧真实面积、混合通道与污垢上限专项验收

- **全纯 MSL 钠与异质工质组合**：壳/管侧分别采用 `Sodium`、`ConstantPropertyLiquidSodium`、`Sodium_table` 同质及异质组合（如壳侧变物性 `Sodium` + 管侧常物性 `CPLS`）全绿通过，无编译或初始化失败；
- **壳侧真实净流通面积验证**（`VI2_Upw`）：`useTrueShellFlowArea=true` 下 $L=2.0\ \mathrm{m}$ 全壳侧净容积精确等于 **$0.61726\ \mathrm{m}^3$**（消除 $-11.46\%$ 容积与 $+12.94\%$ 流速误差），且置 `false` 可一键回切旧圆管等效口径；
- **稳态流体瞬态闭合验证**（`VI2_Upw_SSFluid_StepT`）：令流体通道 `energyDynamics_fluid=SteadyState` 叠加壁面动态与入口温度阶跃，采用 `int_qfluid` 积分 `ihx.Q_fluid_storage` 后，瞬态积分能量闭合相对误差低至 **$4.98\times 10^{-16}$**；
- **混合通道与污垢热导上限验证**（`VI2_Mixed_Channel`、`VI2_Upw_FoulingLimit`）：验证壳/管分设 `LegacyPipeChannel` 与 `UpwindPipeChannel` 时的分侧 `supportsFlowReversal` 断言判定逻辑，以及非零 `R_foul_in/out` 下 `UA_limit_configured` 分段串联热导上限与四项热阻占比（和恒等于 1）精确闭合。

#### 3. 1% 极低流量失流衰减消振与阶跃瞬态对照

**表 5-3 `IHX` 瞬态核心验收与张厚明（2014）文献基准对照**

| 瞬态工况 | 测试对象与配置 | 实测核心结果 | 对照基准 / 验收判据 | 判定 |
|---|---|---|---|---|
| **420 s 1% 失流衰减**（`shellFlowDecay=true`, $\tau=15\ \mathrm{s}$, 下限 1%） | 旧中心差分 `LegacyPipeChannel` | 壳侧局部出现奇偶振荡，下冲至 **$429.24\ ^\circ\mathrm{C}$**（低于 $430.0\ ^\circ\mathrm{C}$ 冷端入口） | 违背物理极值原理 | 旧格式缺陷定位 |
| **420 s 1% 失流衰减**（同工况） | 新一阶迎风 `UpwindPipeChannel`（`VI2_Upw_Decay`） | 全时程、全节点温度严格落在 **$[430.0,\ 550.0]\ ^\circ\mathrm{C}$**，零振荡零下冲；积分能量闭合 **$-1.08\times 10^{-6}$** | 严格满足 DMP，积分闭合 $<10^{-3}$ | **彻底消振通过** |
| **一次入口温度大阶跃**（$-35.15\ \mathrm{K}$） | `IHX_Upwind` | 曲线平滑单调无振荡，瞬态积分能量闭合 **$-9.91\times 10^{-8}$** | 积分闭合 $<10^{-3}$ | 通过 |
| **张厚明同工况一次侧入口温度阶跃延迟** | 旧 $L=2.0\ \mathrm{m}$ 基准 | 一次侧同侧延迟仅 **$2.5\ \mathrm{s}$**（管长偏短约 $2.4\times$） | 张厚明（2014）**$6.0\ \mathrm{s}$** / CEFR FSAR $5.8\ \mathrm{s}$ | 证实 $2.0\ \mathrm{m}$ 输运偏短 |
| **张厚明同工况一次侧入口温度阶跃延迟** | 方案 A **$L=4.65\ \mathrm{m}$** 标定基准 | 一次侧同侧延迟提升至 **$6.6\ \mathrm{s}$** | 张厚明（2014）**$6.0\ \mathrm{s}$**（吻合度大幅改善） | **通过** |

### 5.4 外部异构 GPT-6.3 Astra (`high`) 双轮冷启动独立盲审闭环

为杜绝“自审自签”盲区，本项目在关键里程碑均将完整磁盘源码交付外部异构推理模型 **GPT-6.3 Astra (`reasoningEffort="high"`)** 执行严格只读的独立代码审查（含**双轮无前置上下文冷启动纯盲审**），所有被揪出的真缺陷均已在源码级闭环修复并通过二次盲审与 Sysplorer 实测复验。

**表 5-4 外部异构 GPT-6.3 Astra (`high`) 全阶段审查与双轮冷启动盲审整改闭环对照表**

| 盲审阶段 | 缺陷等级与编号 | 盲审精准发现的问题 | 根因定位与闭环修复措施 | 复验与关闭状态 |
|---|---|---|---|---|
| **阶段 0：IHX 与壁面重构终审** (`sa_ca079142`) | P1-2 (`WallConduction`) | $n_R=1$ 时内外半壁共用整壁 $\bar{\lambda}(T_a,T_b)$，瞬态不对称传热时局部变物性不精确 | 改用半壁局部积分热导率 $\bar{\lambda}(T_{\mathrm{metal},a},T_m)$ 与 $\bar{\lambda}(T_{\mathrm{metal},b},T_m)$；稳态 $K_\mathrm{int}(T_m)$ 仍严格相消 | 已关闭（二次复签 PASS） |
| 阶段 0 | P1-3 (`WallConduction`) | 污垢热阻与金属表面温度未解耦，含污垢时金属物性误用流体侧端口温 | 引入显式金属表面温度 $T_{\mathrm{metal},a/b}$ 并串联污垢温降方程；`includeWallConduction=false` 仍保污垢串联 | 已关闭（PASS） |
| 阶段 0 | P1-4 (`WallConduction`) | `useConstantProperties=true` 仅冻结 $c_p$ 未同步冻结 $k$ | `useConstantProperties=true` 同步将比热与导热率锁定为 `cp_ref` 与 `k_ref` | 已关闭（PASS） |
| 阶段 0 | P1-5 (`Tabulated` 等) | 分段线性函数 `smoothOrder` 虚标过高；缺 `T_table` 严格递增断言 | 校正分段函数 `smoothOrder=0`（$K_\mathrm{int}$ 为 `1`），增补 `T_table` 递增与 $k>0$ 断言 | 已关闭（已记注 `k()` 绕过提示） |
| 阶段 0 | P1-6 / P2-1 / P2-2 (`IHX`) | 瞬态焓差净值误标为守恒误差；缺温度交叉标志；热阻分母漏计污垢 | 严格区分 `Q_net_h` 与瞬时残差 `Q_closure_err`；新增 `lmtd_valid` 与同分母四项热阻分解 | 已关闭（PASS） |
| **阶段 1：迎风管道终审与首轮双路冷启动盲审** (`sa_9a05cf33` + 双路盲审) | **Astra P0** (`pipe_upwind`) | `X_start = Medium.reference_X` 对纯物质 $n_{Xi}=0$ 与 $n_X=1$ 存在维度不匹配风险 | 改为零维安全切片 `Medium.reference_X[1:Medium.nXi]` | 已关闭（PASS） |
| 阶段 1（管道） | **P1-01** (`pipe_upwind`) | `massDynamics=SteadyState` 时能量方程仍写 `der(rho*IE*V)`，引入变密度虚假 $u\dot{\rho}V$ 源项且依赖焓零点 | 改为主状态定压显热方程 $M\dot{h}$ / $M c_p\dot{T}$ 并输出 `Q_storage`（同时根治 Sysplorer Error 100） | 已关闭（实测 + 二次盲审关闭） |
| 阶段 1（管道） | **P1-02 / P1-05 / P2-02** (`pipe_upwind`) | 未显式拦截非法 `momentumDynamics`、未拦截 `wallHeatTransfer=true` 且 `L_heat<=0`、`allowFlowReversal=false` 缺负流预警 | 补齐 3 条参数/流向护栏 `assert` 及所有几何与系数 `min` 物理下界约束 | 已关闭 |
| 阶段 1（管道） | **P1-03** (`pipe_upwind` / `HeatTransfer`) | `L_heat` 参数声明后未实际接入 `heatTransfer`，且无法独立覆盖非圆通道换热周长 | 新增 `L_heat_cell` 与 `P_heat` 接线入 `UA_conv`，并经 `VP2_PartHeat` 实测 `UA_conv` 精确减半 | 已关闭 |
| 阶段 1（管道） | **P1-04 / P2-06** (`test_pipe_upwind`) | `testReversal` 与 `testLowFlowDecay` 缺互斥检查；倒流功率过高致 `Sodium_table` 超 $650\ ^\circ\mathrm{C}$；缺独立质量闭合观测 | 增补互斥与流向断言；倒流功率降至 $0.25Q_\mathrm{total}$（峰值 $816.3\ \mathrm{K}$ 安全）；新增 `m_closure_err` 且 `StopTime=100` | 已关闭 |
| 阶段 1（管道） | **P2-01 / P2-03** (`PressureDrop`) | `u*sqrt(u^2+1e-12)` 与 `Re` 正则尺度不匹配致近零流层流压降斜率偏移；`roughness` 缺 SI 单位 | 引入 `u_abs_smooth = Re*mu/(rho*Dhyd)` 精确消去 `Re`（实测层流零流相对误差 **$3.67\times 10^{-8}$**）；`roughness` 改为 `SI.Length` | 已关闭 |
| 阶段 1（IHX） | **IHX P1-01** (`IHX` / `Channels`) | 壳侧流通面积沿用等效圆管 $\pi D_h^2/4$，导致 $-11.46\%$ 容积低估与 $+12.94\%$ 流速高估 | 契约层新增 `A_flow_single`/`P_heat_single` 与 `useTrueShellFlowArea=true`，`UpwindPipeChannel` 透传真实净面积，`Legacy` 内部折算零回归 | 已关闭（实测容积 $0.61726\ \mathrm{m}^3$） |
| 阶段 1（IHX） | **IHX P1-02** (`IHX` / `test_IHX_Transient`) | `energyDynamics_fluid=SteadyState` 时 `IHX` 仍按 `der(E_fluid_inventory)` 扣储能，导致稳态流体瞬态闭合误报 | `IHX` 改用 `Q_fluid_storage = shell.Q_storage + tube.Q_storage`，瞬态台改用 `int_qfluid` 积分（实测闭合 **$4.98\times 10^{-16}$**） | 已关闭 |
| 阶段 1（IHX） | **IHX P1-03 / P2-01 / P2-03 / P2-06** | 混合通道反向流断言未分侧判能力；`lmtd_valid` 临界零宽；缺含污垢总热导上限；部分参数缺 `min` | 新增 `supportsFlowReversal` 分侧断言、`lmtd_valid >= 1e-3`、分段串联 `UA_limit_configured` 及参数 `min` 约束 | 已关闭 |
| **阶段 2：二次双路冷启动纯盲审复签** (`sa_6e246a33` + `sa_6cb1652f`) | 全量回归复核 | 独立复核全部 8 项首轮 P1 与 P2-01 均已彻底关闭；注：B 路（A2）报告 `Sodium_table.mo` 4 行内容异常，经直接读取磁盘原文核实为上游代理网关脱敏假阳性，文件实际完好无损 | 无新增真 P0/P1 缺陷；24 项 Sysplorer 扩展矩阵全绿收口 | **双路盲审正式关闭（PASS）** |
| **阶段 3：`PrimaryLoop.v4` 与本报告冷启动独立盲审** (`sa_7f2eb0ba`) | **0 P0 / 0 P1**；2 项轻微 P2 建议（Diagram 框体 `extent` 小于组件外包络；模型描述字符串含 `TRANSFORM` 字样） | A/B/C 三维度（`v2` 同构点堆显式连线、零手写方程、`/10` 体心均值、零 TY/TRANSFORM 依赖、全变物性统一、源码与报告参数及热平衡 $c_p\approx 1.330\ \mathrm{kJ/(kg\cdot K)}$ 自洽）全部核验通过 | 采纳全部 2 项 P2：将 `v4.mo` 的 `Diagram` 框体扩至 `{{-260,-150},{370,200}}`、将模型描述字符串改为“零外部热工库运行时依赖”并通过 `CheckModel` 复核 | **正式关闭（PASS WITH MINOR NOTES → P2 全闭环）** |

---

## 第 6 章 `PrimaryLoop.v4` 全变物性一回路集成与标定验证

本章完整记录全变物性一回路模型 `SFR_Stirling.Structure.PrimaryLoop.v4`（430 行）的系统集成架构、三轮配流与点堆参考温度迭代标定、**3600 s 无 PID 额定自稳验收**以及**70% 排热流量下降无 PID 瞬态验收（`V4_FlowDown70`）**。本章所有仿真指标均直接提取自 Sysplorer 2026b 官方接口 `ModelingPy.OpenResult + GetVarValueAt`。

### 6.1 `PrimaryLoop.v4` 架构设计与核心升级要点

`SFR_Stirling.Structure.PrimaryLoop.v4` 基于常物性无 PID 自稳基准 `PrimaryLoop.v2` 的成熟拓扑（三并联堆芯支路：内堆芯 37 组件 / 外堆芯 114 组件 / 屏蔽反射层 54 组件 + 上下混合腔室 + 热段膨胀箱 + IHX + 主泵），严格遵循图形化组件建模规范，落地以下核心架构与物理升级：

1. **100% 纯组件 + 纯显式 `connect` 图形连线（零手写底层方程）**：严格参照 `PrimaryLoop.v2` 的可视化建模方式，点堆 `pointKinetics` 的内/外堆芯输出端口通过增益模块 `gain2(k=1/10)`、`gain3(k=1/10)` 显式图形连线至 10 段内/外堆芯热流源（`pointKinetics.Q_innerCore` 接 `gain2.u`、`gain2.y` 逐节连接 `prescribedHeatFlow_inner[1..10].Q_flow`；`pointKinetics.Q_outerCore` 接 `gain3.u`、`gain3.y` 逐节连接 `prescribedHeatFlow_outer[1..10].Q_flow`）；左侧 5 条反应性与温度反馈端口（`constCR`、`const1`、`const3`、`realExpression1`、`realExpression4`）全部保持显式连线。整个 `v4.mo` 的 `equation` 块（L253–L424）**100% 仅由 `connect(...)` 语句组成，无任何底层手写代数方程**，完整保障了 GUI 图形视图可读性与可维护性。
2. **全回路统一变物性液态钠**：全部管道、上下腔室（`volume`/`volume1`）、膨胀箱（`expansionTank`）、分配阻力件、主泵、IHX 壳/管侧及二次侧边界（`boundary2`/`boundary3`）统一采用 `SFR_Stirling.Media.Sodium.Sodium`，顶层补齐 `inner Modelica.Fluid.System system(allowFlowReversal = true)` 消除 `outer system` 警告；上下腔室与膨胀箱弃用旧常物性手算比焓常量（`656775`/`519165`），改按 `Sodium` 介质精确温度/比焓函数计算 $550\ ^\circ\mathrm{C}$ 与 $440\ ^\circ\mathrm{C}$ 初态。
3. **全回路 9 段管道升级为 `pipe_upwind`（严格 Index-1 质量-能量双守恒构型）**：涵盖主回路热冷段 `pipe_static1`/`pipe_static2`（$N=5,\ N_w=4$）及三并联堆芯支路 7 段管（`innerCore_in`/`innerCore`/`innerCore_out`、`outerCore_in`/`outerCore`/`outerCore_out`、`shieldReflector`，堆芯加热段取 $N=11,\ N_w=10$ 并配 `core_Cell` 棒束传热）。联调实测揭示了一项关键的 DAE 指标机理：在主泵锁流量叠加变密度冷段 `pipe_static2` 热膨胀质量贮存（`der(M)`）的闭环拓扑下，下游 7 段堆芯管若采用 `DynamicFreeInitial` 动量，流出下腔室的总质量流含 `der(h)`，导致 Pantelides 降阶对上游 `pipe_static2.IE[1]` 求二阶导并触发 `6180`；将全部 9 段管统一设为 `momentumDynamics = Dynamics.SteadyState` 后，全回路一举降至严格 Index-1，彻底消除 `v3` 与高指数 `6180` 阻塞，同时完整保留三并联支路自然循环浮升力（`height_ab`）与阻力配流，且全部管道自动运行完整变密度质量守恒 `der(M)` 与守恒型内能 `der(U_int)`，实现全一回路严格质量-能量双守恒。
4. **原位替换为真实壁面 `IHX_Upwind` 与自研主泵（100% 零外部库依赖）**：换热器在原坐标处替换为 `SFR_Stirling.Thermal.HeatExchange.IHX_Upwind`（默认方案 A 有效管长 $L_\mathrm{total}=4.65\ \mathrm{m}$、端面数 $N=40$ 即体心控制体数 $N_w=39$、`CF_HeatTransfer=1.0`、IAEA-THPH 2008 AISI 316 真实径向壁阻、扣除 $110\ \mathrm{mm}$ 中心下降管与真实壳侧净流通面积、`useFluidProfileInit=true`）；主泵由 `TRANSFORM.Fluid.Machines.Pump_SimpleMassFlow` 替换为本库自研 `SFR_Stirling.Fluid.Machines.Pump_SimpleMassFlow`（`m_flow_nominal=280.6 kg/s`, `use_input=false`），全回路达成 **100% 零 TY 商业库、零 `TRANSFORM` 运行时依赖**。
5. **体心离散反馈均值修正**：由于 `pipe_upwind(N=11)` 的体心温度数组 `T` 长度为 $N_w=10$（末体即出口，区别于旧 `pipe` 的 11 个端面节点），冷却剂体积加权有效温度 `realExpression1` 分母由 `v2` 的 `/ 11` 修正为 `/ 10`，即 `(sum(innerCore.T)/10)*0.2237 + (sum(outerCore.T)/10)*0.7763`。体心算术均值相比端面算术均值天然高出半个控制体温升（约 $+5.5\ \mathrm{K}$），据此对点堆参考温度进行了同步物理重标定。

### 6.2 三轮迭代标定与 3600 s 无 PID 额定自稳验收

#### 1. 三轮配流阻力与点堆参考温度标定历程

`PrimaryLoop.v4` 通过三轮物理反算快速收敛至额定工作点：
- **首轮诊断（沿用 `v2` 参数 `R=22.1/4.20/6400`，`Teffref=885.5/768.28511 K`）**：`TranslateModel` 一次通过、1000 s 稳态自稳跑通（耗时 $79.7\ \mathrm{s}$），证实全回路无 `6180` 阻塞；实测 $Q_\mathrm{core}=Q_\mathrm{IHX}=36.670\ \mathrm{MW}$（闭合 `0.0`），三支路流量 $57.379/222.961/0.260\ \mathrm{kg/s}$，冷却剂有效温度 $768.286\ \mathrm{K}$、燃料有效温度 $878.079\ \mathrm{K}$。功率偏低源于 `pipe_upwind` 10 体心均值比旧 11 端面均值高出半格（约 $+5.5\ \mathrm{K}$），原参考温度触发了负反应性压低功率；三支路流量偏移源于变物性密度差及新粗糙度/平滑摩阻下的支路压降变化。
- **二轮解析反算（`R=17.17/4.20/3118`，`Teffref=894.0/774.2 K`）**：依据首轮读取的支路精确压降（含摩擦与变密度静水压）解析反算阻力，1000 s 实测功率达 $40.0166\ \mathrm{MW}$，三支路流量逼近 $62.82/217.28/0.508\ \mathrm{kg/s}$。
- **末轮精确微调（定稿参数）**：微调阻力与参考温度，使额定 40 MW 下燃料与冷却剂两项反应性同步归零，并将 `experiment` 默认步长间隔 `Interval` 设为 `0.5 s`（兼顾曲线分辨率与长时 3600 s 仿真磁盘占用）。最终定稿参数汇总如表 6-1：

**表 6-1 `PrimaryLoop.v4` 最终标定参数与 `v2` 基准对照**

| 参数路径 | `PrimaryLoop.v2` 定稿值 | `PrimaryLoop.v4` 标定定稿值 | 物理调整依据 |
|---|---|---|---|
| `resistance_inner.R` | `22.1` | **`17.22`** | 变物性钠 + 平滑摩阻下精准对齐内堆芯 $62.70\ \mathrm{kg/s}$ 配流 |
| `resistance_outer.R` | `4.20` | **`4.20`** | 保持基准，对齐外堆芯 $217.40\ \mathrm{kg/s}$ 配流 |
| `resistance_shield.R` | `6400` | **`3166`** | 计入变密度静压差下对齐屏蔽反射层 $0.500\ \mathrm{kg/s}$ 配流 |
| `pointKinetics.Teffref_coolant` | `768.28511 K` | **`774.1706 K`** | 对应 `pipe_upwind` 10 体心满功率均温（半格偏移 $+5.89\ \mathrm{K}$），精准锁定 $40.000\ \mathrm{MW}$ |
| `pointKinetics.Teffref_fuel` | `885.5 K` | **`894.40 K`** | 额定 $40.000\ \mathrm{MW}$ 下 10 节点体心燃料有效壁温，使 `Reactivity_Fuel` 与 `Reactivity_Coolant` 双归零 |
| 求解器配置 | `Dassl`, `Tol=1e-4`, `Interval=0.01 s`, `3600 s` | `Dassl`, `Tol=1e-4`, `Interval=0.5 s`, `3600 s` | 保持高精度积分，避免长时仿真生成过大数据文件 |

#### 2. 3600 s 无 PID 额定自稳实测结果（来源 `v4-3`，$t=3590\text{–}3600\ \mathrm{s}$ 10 s 均值）

模型静态 `CheckModel` 耗时 **0.68 s** 通过，`TranslateModel` 一次通过，3600 s 全时程无控稳定运行，实测验收指标如表 6-2 所示：

**表 6-2 `PrimaryLoop.v4` 3600 s 无 PID 额定稳态验收汇总表（$t=3590\text{–}3600\ \mathrm{s}$ 10 s 均值）**

| 验收指标 | 设计值（尹凯 2024） | `PrimaryLoop.v2`（常物性基准） | `PrimaryLoop.v4`（全变物性实测） | 相对设计值偏差与物理说明 |
|---|---|---|---|---|
| 堆芯总核功率 $Q_\mathrm{core}\ [\mathrm{MW}]$ | $40.00$ | $40.00$ | **$40.0011$** | $+0.0028\%$（内堆芯 $8.9482\ \mathrm{MW}$ / $0.8948\ \mathrm{MW/节}$，外堆芯 $31.0529\ \mathrm{MW}$ / $3.1053\ \mathrm{MW/节}$） |
| IHX 壳/管侧换热量 $Q_\mathrm{IHX}\ [\mathrm{MW}]$ | $40.00$ | $40.00$ | **$40.0011$ / $40.0011$** | IHX 相对能量闭合误差 **`0.0`**（浮点级闭合）；IAEA 316 壁阻占比 **`51.74%`** |
| 堆芯入口 / IHX 一次出口 $T_\mathrm{core,in}\ [^\circ\mathrm{C}]$ | $440.00$ | $440.04$ | **$442.25$** | $+2.25\ \mathrm{K}$（$L=4.65\ \mathrm{m}$ 真实 316 壁阻 + 变物性钠 + $N=40\ [N_w=39]$ 迎风半格离散的客观物理平衡点） |
| 堆芯混合出口 / IHX 一次入口 $T_\mathrm{core,out}\ [^\circ\mathrm{C}]$ | $550.00$ | $550.03$ | **$549.40$** | $-0.60\ \mathrm{K}$（内/外堆芯出口分别 $549.42\ ^\circ\mathrm{C}$ / $549.65\ ^\circ\mathrm{C}$） |
| IHX 二次侧出口温度 $T_\mathrm{tu,out}\ [^\circ\mathrm{C}]$ | $530.00$ | — | **$527.02$** | $-2.98\ \mathrm{K}$（二次进口锁定 $430.00\ ^\circ\mathrm{C}$，与 `IHX_Upwind` $N=40$ 独立台 $527.5\ ^\circ\mathrm{C}$ 高度一致） |
| 内堆芯 / 外堆芯 / 屏蔽流量 $[\mathrm{kg/s}]$ | $62.70 / 217.40 / 0.50$ | $62.7 / 217.4 / 0.5$ | **$62.76 / 217.34 / 0.5003$** | 偏差 $+0.06 / -0.06 / +0.0003\ \mathrm{kg/s}$，三支路总流量精确守恒 **$280.60\ \mathrm{kg/s}$** |
| IHX 壳程 / 管程压降 $[\mathrm{kPa}]$ | — | — | **$3.784$ / $11.310$** | 真实净流通面积与 $2.5\times 10^{-5}\ \mathrm{m}$ 不锈钢粗糙度下的物理流阻 |
| 主泵总压升 / 膨胀箱液位 | — | — | **$25.565\ \mathrm{kPa}$ / $1.0028\ \mathrm{m}$** | 膨胀箱液位稳定于额定 $1.0\ \mathrm{m}$ 附近 |
| 有效燃料 / 冷却剂温度及反应性 | — | $885.50 / 768.29\ \mathrm{K}$ | **$894.401 / 774.171\ \mathrm{K}$** | 总反应性、燃料多普勒、冷却剂三项反馈精准归零（**$0.000\ \mathrm{pcm}$**） |

**长时稳定性与全节点空间单调性核验**：
- **长时零漂移自稳**：从 $t=1000\ \mathrm{s}$ 至 $t=3600\ \mathrm{s}$ 的 2600 s 长时程内，关键温度最大漂移 **$\le 2.4\times 10^{-5}\ \mathrm{K}$**，核功率漂移仅 **$-4\times 10^{-6}\ \mathrm{MW}$**，证明系统在无 PID 干预下具备严格的长期固有自稳特性。
- **全回路空间单调性**：稳态下全部体心控制体温度分布均严格单调无振荡——内堆芯 10 个体心由 $452.81\ ^\circ\mathrm{C}$ 单调递增至 $549.42\ ^\circ\mathrm{C}$，外堆芯 10 个体心由 $452.84\ ^\circ\mathrm{C}$ 单调递增至 $549.65\ ^\circ\mathrm{C}$；IHX 壳程 39 个体心（$N=40,\ N_w=39$）由 $545.71\ ^\circ\mathrm{C}$ 单调递减至 $442.25\ ^\circ\mathrm{C}$，管程 39 个体心由 $431.80\ ^\circ\mathrm{C}$ 单调递增至 $527.02\ ^\circ\mathrm{C}$。

### 6.3 70% 排热流量下降无 PID 瞬态验证（`V4_FlowDown70`）

#### 1. 瞬态工况定义与关键历程

为考核 `PrimaryLoop.v4` 在大扰动变流量工况下的固有负反馈响应、变密度自然循环配流演变与空间单调稳定性，设置无保护排热流量下降算例 **`V4_FlowDown70`**（控制棒全程固定，无 PID）：
- $t=0\text{–}600\ \mathrm{s}$：维持 100% 额定稳态；
- $t=600\text{–}660\ \mathrm{s}$：经 **60 s 线性斜坡**（与论文排热下降斜坡口径一致）将一回路主泵流量由 $280.60\ \mathrm{kg/s}$ 降至 $196.42\ \mathrm{kg/s}$（70%），同步将 IHX 二次侧入口流量由 $308.40\ \mathrm{kg/s}$ 降至 $215.88\ \mathrm{kg/s}$（70%），二次侧入口温度保持边界设定 $430.00\ ^\circ\mathrm{C}$；
- $t=660\text{–}1500\ \mathrm{s}$：维持 70% 流量，观察系统靠固有负温度反馈自主过渡并稳定至新平衡点（`Dassl`, `Interval=1.0 s`, `Tolerance=1e-4`）。

关键时间节点与瞬态极值实测汇总如表 6-3 所示：

**表 6-3 `PrimaryLoop.v4` 70% 排热流量下降无 PID 瞬态关键时序与极值实测表（`V4_FlowDown70`）**

| 时刻 / 阶段 | 一/二次流量 $[\mathrm{kg/s}]$ | 核功率 $Q_\mathrm{core}\ [\mathrm{MW}]$ | 堆芯入口 $T_\mathrm{in}\ [^\circ\mathrm{C}]$ | 堆芯混合出口 $T_\mathrm{out}\ [^\circ\mathrm{C}]$ | 内/外堆芯出口 $[^\circ\mathrm{C}]$ | IHX 二次出口 $[^\circ\mathrm{C}]$ | 总反应性 $[\mathrm{pcm}]$ | 关键事件与特征说明 |
|---|---|---|---|---|---|---|---|---|
| $t=600\ \mathrm{s}$（扰动前） | $280.60 / 308.40$ | $40.001$ | $442.25$ | $549.40$ | $549.42 / 549.65$ | $527.02$ | $0.000$ | 100% 额定稳态基准 |
| $t=630\ \mathrm{s}$（斜坡中点） | $238.51 / 262.14$ | $34.950$ | — | $550.41$ | — | — | $-25.373$ | 流量下降触发负温度反馈，功率迅速跟降 |
| $t=660\ \mathrm{s}$（斜坡终点） | $196.42 / 215.88$ | $29.560$ | — | — | **$556.05 / 553.79$** | — | **$-39.522$** | **净负反应性峰值**；**内/外堆芯出口瞬态峰值**；膨胀箱液位峰值 $1.0046\ \mathrm{m}$ |
| $t=680\ \mathrm{s}$ | $196.42 / 215.88$ | **$29.343$** | — | — | — | — | 回升 | **核功率最小下冲点**（较新稳态仅下冲 $0.19\ \mathrm{MW}$） |
| $t=692\ \mathrm{s}$ | $196.42 / 215.88$ | — | — | **$552.41$** | — | — | 回升 | **上腔室混合出口峰值**（较额定 $549.40\ ^\circ\mathrm{C}$ 仅抬升 $+3.00\ ^\circ\mathrm{C}$） |
| $t=700\ \mathrm{s}$ | $196.42 / 215.88$ | — | — | — | — | **$532.67$** | 回升 | **IHX 二次侧出口瞬态峰值** |
| **$t=1490\text{–}1500\ \mathrm{s}$**（新稳态 10 s 均值） | **$196.42 / 215.88$** | **$29.5355$**（73.84% Pn） | **$439.07$** | **$552.09$** | **$554.03 / 551.75$** | **$532.41$** | **$0.000$** | 自主归稳；IHX 换热量 $29.5356\ \mathrm{MW}$；液位回落至 $1.0000\ \mathrm{m}$ |

#### 2. 物理机制解析、变密度自然循环效应与边界差异辨析

1. **全时程能量守恒与空间单调性**：在整个 1500 s 大扰动变流量瞬态中，IHX 相对能量闭合误差全程 **$\le 5.4\times 10^{-15}$**（新稳态 $Q_\mathrm{IHX,tube}=Q_\mathrm{IHX,shell}=29.5356\ \mathrm{MW}$ 与 $Q_\mathrm{core}=29.5355\ \mathrm{MW}$ 严格平衡），IAEA 316 壁面热阻占比由额定的 $51.74\%$ 随对流热阻增大而自然微降至 **$49.69\%$**。在 $t=600 / 630 / 660 / 700 / 1500\ \mathrm{s}$ 全部 5 个关键瞬态快照时刻，内/外堆芯 10 个体心节点及 IHX 壳/管侧 39 个体心节点均保持 **100% 严格单调、零奇偶振荡**。
2. **变密度浮升力驱动的三支路配流自然演变**：新稳态下三并联通道流量分别为内堆芯 **$43.21\ \mathrm{kg/s}$**、外堆芯 **$152.93\ \mathrm{kg/s}$**、屏蔽反射层 **$0.2834\ \mathrm{kg/s}$**（合计 $196.42\ \mathrm{kg/s}$）。对比额定分流比可见，屏蔽反射层占比由额定的 $0.178\%$（$0.5003/280.60$）自然微降至 $0.144\%$（$0.2834/196.42$），物理原因在于 70% 流量下堆芯进出口温升由 $107.15\ \mathrm{K}$ 增至 $113.02\ \mathrm{K}$、热钠密度进一步降低，导致加热堆芯通道与等温屏蔽通道之间的变密度浮升力差增大，驱动更多冷却剂优先流向加热堆芯区——这正是变物性钠 + Index-1 静水压保留构型所带来的真实自然循环有利特征。
3. **与尹凯（2024）§4.2 全闭环工况的边界条件差异辨析**：实测中独立一回路 `PrimaryLoop.v4` 自主稳态停在 **$73.84\%\ \mathrm{Pn}$**（$29.54\ \mathrm{MW}$）、堆芯出口仅抬升 $+3.00\ ^\circ\mathrm{C}$，而尹凯（2024）§4.2 报出全系统稳态核功率为 $0.989\ \mathrm{Pn}$、堆芯出口升至 $573.5\ ^\circ\mathrm{C}$（温升 $153.2\ ^\circ\mathrm{C}$）。这一差异完全源于**二次侧入口冷源边界条件的不同**：
   - 本算例为**独立一回路验收台**，IHX 二次侧入口温度由 `boundary3` 恒定锁定于 $430.00\ ^\circ\mathrm{C}$；当一/二次流量降至 70% 时，若功率不变则堆芯与 IHX 温度将大幅攀升，堆芯负温度反馈迅速引入 $-39.522\ \mathrm{pcm}$ 负反应性，自动将核功率压低至与 70% 流量排热能力相匹配的 $73.84\%\ \mathrm{Pn}$（因低流下 IHX 换热有效度略升故稳态功率略高于 70%），从而将堆芯出口安全钳制在 $552.09\ ^\circ\mathrm{C}$ 附近；
   - 而在尹凯（2024）全系统闭环模型中，二回路冷端耦合了斯特林热机冷却器与恒温热阱，流量下降时二回路冷钠入口温度同步大幅下降约 $25\ ^\circ\mathrm{C}$ 形成更深冷阱，强迫堆芯进出口温差拉大至 $153.2\ ^\circ\mathrm{C}$ 而维持平均冷却剂温度仅升高 $1.9\ ^\circ\mathrm{C}$，故闭环核功率仅下降约 $1.1\%$。该对比明确界定了独立一回路测试与全系统闭环测试的物理边界，为下一步 `Closed.v5` 闭环耦合提供了精确的机理参照。

### 6.4 全篇总结与后续路线

#### 1. 核心问题闭环回应

回顾本轮升级的三大核心关切，全部形成了可追溯、可复现的工程实证闭环：
- **参考了哪些文献与开源库**：严格立足 MSL 4.0.0 标准流体/介质规范与 ORNL `TRANSFORM-Library` 核工建模范式，采用 `IAEA-THPH (2008)` 权威 AISI 316 变物性关联式与 `IAEA-TECDOC-1531 (2006)` 快堆实机数据库，并全面对标张厚明等（2014）、侯斌等（2018）与尹凯等（2024）三篇核心中文文献的结构尺寸、热阻分配、输运延迟与额定/瞬态边界口径。
- **为什么这样改**：针对旧中心差分 `pipe.mo` 在 $\mathrm{NTU}_\mathrm{cell}>2$ 下必然诱发奇偶振荡、旧 `HE1.mo` 依赖 TY 商业库且抹除 $40\%\text{–}55\%$ 管壁热阻、旧 `PrimaryLoop.v3` 变物性动态动量触发 `6180` 阻塞以及 `TRANSFORM` 主泵耦合残留四大结构性根因，在不触碰任何既有生产文件的前提下，通过体心一阶迎风 FVM、三纯 MSL 钠自动分支、`WeishachSmooth` + 零流精确 Hagen–Poiseuille 压降、IAEA 316 径向积分热导率壁面、壳侧真实净面积解耦与方案 A 有效管长 $L_\mathrm{total}=4.65\ \mathrm{m}$ 纯物理对齐，完成了从元件到一回路的底层自主重构。
- **定量证明了哪些结论**：
  1. **向后兼容**：8 个核心生产文件与全部既有 `PrimaryLoop.v1`–`v3` 零字节改动，`IHX` 默认 `LegacyPipeChannel` 比特零回归；
  2. **数值与物理精度**：`WeishachSmooth` 实现 $C^0=3.2\times 10^{-14}$ / $C^1=1.8\times 10^{-11}$ 连续；单管 `pipe_upwind` 15 项全绿（三钠零 `6180`、零流层流压降相对误差 $3.67\times 10^{-8}$、双向倒流积分闭合 $4.46\times 10^{-7}\sim 1.36\times 10^{-6}$）；`IHX`/`IHX_Upwind` 24 项联合验证彻底消除 1% 失流 $429.24\ ^\circ\mathrm{C}$ 下冲、还原壳侧净容积（消除 $-11.46\%$ 容积与 $+12.94\%$ 流速误差）、$N=100\ (N_w=99)$ 变物性零挂起、`SteadyState` 流体瞬态闭合达 $4.98\times 10^{-16}$，且方案 A $L=4.65\ \mathrm{m}$ 将一次同侧输运延迟由 $2.5\ \mathrm{s}$ 校正至 $6.6\ \mathrm{s}$（与张厚明 $6.0\ \mathrm{s}$ 吻合）；
  3. **独立盲审与系统级验证**：经外部异构 GPT-6.3 Astra (`high`) 三阶段冷启动独立盲审（元件与 IHX 双轮冷启动盲审 + `PrimaryLoop.v4` 与本报告终审 `sa_7f2eb0ba`）全部 P0/P1 零遗留关闭（含 2 项轻微 P2 立即收口）；全变物性纯图形连线一回路 `PrimaryLoop.v4` 实现 100% 零 TY、零 `TRANSFORM` 依赖，3600 s 无 PID 额定自稳达 $40.0011\ \mathrm{MW}$（长时温度漂移 $\le 2.4\times 10^{-5}\ \mathrm{K}$、IHX 闭合 `0.0`），70% 排热流量下降瞬态平稳收敛至 $29.5355\ \mathrm{MW}$ 且全时程全节点 100% 严格单调无振荡。

#### 2. 后续工程路线

1. **全系统变物性自主总装 `Closed.v5`**：基于已定稿验收的 `PrimaryLoop.v4`（全变物性 `Sodium` + `pipe_upwind` + `IHX_Upwind` + 自研主泵），将二回路管道同步升级为变物性钠与 `pipe_upwind`，与 `DA_Engine_v3` 斯特林发电系统完成闭环总装，实质性替换当前起壳状态的 `Closed.v5/Base`，形成 100% 零商业库、零第三方运行时依赖的下一代全系统仿真基线。
2. **闭环全工况事故复核与高精降阶数据支撑**：在 `Closed.v5` 全系统闭环上系统复现 80%–120% Pn 变负荷、无保护反应性引入及 70% 排热流量下降（含二回路冷端温度反馈）完整工况，与尹凯（2024）全闭环结果逐项对标，并为后续宽工况变物性 LSTM 降阶训练提供高保真、全工况无振荡的样本数据源。
