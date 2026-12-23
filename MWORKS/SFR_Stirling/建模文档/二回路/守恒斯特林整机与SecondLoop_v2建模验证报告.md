# 守恒斯特林整机（`DA_Engine_v2` / `DA_Engine_Avg`）与变物性物理耦合二回路（`SecondLoop.v2` / `v2_Detail`）建模与验证技术报告

> **文档状态**：定稿（2026-12-23，全部数据均核自磁盘 `.mo` 源码与 Sysplorer 2026b 一手实跑及终极回归日志）  
> **适用范围**：`SFR_Stirling` 自主变物性演进主线（与 `PrimaryLoop.v3` 物理深度完全对等，为全系统 `Closed.v5` 闭环总装奠定二回路与动力转换基准）  
> **冻结护盾**：大论文定稿白名单模型（`DA_Engine.mo`、`DA_Gas_Dynamic.mo`、`DA_Cylinder.mo`、`ModelConnectors_Forces.mo`、`SecondLoop/{v1,v1_ROM,v1_ROM1}.mo`、`Closed/v4/*`、`HE1.mo`、`pipe.mo` 等）**严格零改动**；所有新建 `.mo` 源码零文献引用、零商业库 `TY*`、零 `TRANSFORM`、零 `RealExpression` 暗读。  
> **权威文献与参数溯源专档**：所有文献题录与参数出处统一归档于 [SFR_Stirling参数基准与文献引用说明.md](../SFR_Stirling参数基准与文献引用说明.md) 第 7–8 章。

---

## 1. 现有 `DA_Engine` 与 `SecondLoop.v1` 核心物理缺陷诊断

对照第一建模基准尹凯等（2024a/2024b）与侯斌等（2018），对现行冻结基线 `DA_Engine` / `DA_Gas_Dynamic` / `SecondLoop.v1` 进行方程级与热工水力深度审计，检出五项根本性结构缺陷：

1. **第一定律 `14.97 MW` 能量黑洞（占 40 MW 热功率 `37.5%`）**：
   - `DA_Engine` 采用不对称端口缩放系数 **`heff_Na = 1.5140` vs `heff_water = 1.0`**。在 `SecondLoop.v1` 稳态（70–80 s 均值）中，钠侧放热 `39.960 MW`，但 40 组气体内核真实吸热仅 $39.960 / 1.5140 = 26.394\ \mathrm{MW}$（指示功 `10.008 MW`，内核效率高达 `37.92%`），额外强行从钠侧多抽走的 **`13.566 MW`** 凭空蒸发；
   - `DA_Gas_Dynamic` 回热器网阵方程叠加了静态剖面松弛项 `+(T_lin[k] - Tmat[i,k])/tau_r`（`T_lin` 锁死在常参数 `673.15 → 303.15 K`），在稳态额外充当 **`1.407 MW`** 非物理热汇（变工况下更把回热器温度剖面锁死），导致水侧仅收到 `14.979 MW`（较真实 `~30 MW` 废热少一半），掩盖了旧冷却水流量 `200 kg/s`（`20 → 37.90 ℃`）排热能力减半的矛盾。
2. **加热/冷却管束漏乘 `×4` 且误套氦气内径致水力压降虚爆**：
   - 侯斌表 7 给出的单缸（单循环）加热管 `80` 根（$\phi 4\times 500\ \mathrm{mm}$）、冷却管 `1750` 根（$\phi 1\times 120\ \mathrm{mm}$）属于**氦气侧**管内几何，且全厂 10 台 × 16 缸（40 组 × 4 缸）共 **160 缸**，真实总管数应为 **`12,800` 根加热管**与 **`280,000` 根冷却管**；
   - 旧 `SecondLoop.v1` 既漏乘了每组 4 缸的 `×4`（误填 `3200 / 70000`），又把氦气管内径直接套给液态钠和冷却水，导致 `Engine_pipe` 液钠流速飙至 **`9.17 m/s`**、老粗糙度压降高达 **`497.5 kPa`**（光滑管仍 `147.5 kPa`）；该缺陷此前被理想流量源泵 `TRANSFORM.Pump_SimpleMassFlow` 掩盖，接入真实 `ALIP` 电磁泵后会严重水力失真。
3. **3D MultiBody 刚体约束与高通求导导致严重数值刚性**：
   - 4 套 3D MultiBody `DA_Cylinder`（含 `RevolutePlanarLoopConstraint`）+ `tau_v = 1e-4 s` 一阶高通求导 + 80 个刚性回热器节点，导致全阶 `Closed.v4` 跑 4800 s 需 `11.4 h`；同时 `w(start=+100)` 与自然转向 `-155 rad/s` 反号、频率为 `25 Hz` 而非尹凯基准 `30 Hz`、缺乏机械×发电效率拆分。
4. **缺少真实壁面热容与标准热工接口**：
   - 旧 `v1` 采用 `RealExpression` 暗读管道节点 `T[1..4]/4`（漏 `T[5]`）并经 `PrescribedHeatFlow` 均分 `-Q_in/4`，违背“零暗读、纯显式连线”架构红线，无法表达沿程温降、真实热壁温（尹凯 `~440 ℃`）与冷壁温（`~50 ℃`）热惯性。
5. **外部依赖、零高程闭合与正压安全准则缺失**：
   - 仍依赖商业 `TYThermoFluidSys`（`HE1`）与 `TRANSFORM`；无独立热/冷段管道与立式 `IHX` 高程闭合；膨胀箱 `100 kPa` 未满足侯斌 §3.2“IHX 管侧压力高于壳侧压力以防放射性钠外逸”安全准则；水出口错填钠比焓 `h = 506655`。

---

## 2. 新版守恒斯特林双核架构与数学模型

为兼顾**30 Hz 逐转物理真值保真度**与**3600 s 小时级系统仿真效率**，在 `SFR_Stirling.Stirling` 中采用统一接口双核架构（`DA_Engine_v2` + `DA_Engine_Avg`），全部遵循严格热力学第一定律守恒。

### 2.1 新建 Modelica 资产清单（12 份 `.mo`）

| 序号 | 相对路径（`SFR_Stirling/` 下） | 顶行短描述 | 核心功能定位 |
|---|---|---|---|
| 1 | `Thermal/Wall/HeatPortManifold.mo` | `多段热口汇流器` | 将 `WallConduction` 的 `N=20` 段内壁热口等温、绝对守恒汇流至标量热口 |
| 2 | `Stirling/Interfaces/package.mo` | `动力转换标准接口包` | 动力转换抽象接口子包 |
| 3 | `Stirling/Interfaces/PartialPowerConversion.mo` | `动力转换标准接口` | 统一 `heatPort_h` / `heatPort_c` 与 `P_elec`/`Q_in`/`Q_out`/`omega_out`，支持逐转/均化/未来 ROM 一键替换 |
| 4 | `Stirling/Gas_Dynamic/DA_Gas_Dynamic_v2.mo` | `守恒多节点斯特林气动` | 田文静节点分析法守恒重写：直连 `s/v`、无静态锚定、逐节点本地物性流阻、四缸对称充气、真实热口 |
| 5 | `Stirling/Mechanical/CrankMechanism1D.mo` | `一维解析曲柄滑块机构` | 替代 4 套 3D MultiBody，虚功精确恒等、同步 PI 稳锁 `1800 rpm`、非负机发损耗热拆分 |
| 6 | `Stirling/StirlingEngine/DA_Engine_v2.mo` | `守恒一维斯特林整机` | 全阶 30 Hz 逐转物理真值整机（继承 `PartialPowerConversion`） |
| 7 | `Stirling/StirlingEngine/DA_Engine_Avg.mo` | `周期平均快算斯特林` | 基于 `DA_Engine_v2` 10 点温区矩阵标定的热力学周期平均快算核（单组缩放自洽） |
| 8 | `Stirling/Tests/package.mo` | `斯特林组件测试包` | 斯特林独立验证台架子包 |
| 9 | `Stirling/Tests/Test_DA_Engine_v2.mo` | `守恒斯特林整机单测` | 恒温壁单测与单周期第一定律积分核验 |
| 10 | `Stirling/Tests/Test_DA_Engine_Compare.mo` | `全阶与均化整机对标` | `DA_Engine_v2` 与 `DA_Engine_Avg` 并列精度对标台架 |
| 11 | `Structure/SecondLoop/v2.mo` | `变物性物理耦合二回路` | 全 `Sodium_IAEA` + 立式 `IHX` + 双联 `ALIP` + 真实壁面与壳程耦合二回路（默认 `DA_Engine_Avg`） |
| 12 | `Structure/SecondLoop/v2_Detail.mo` | `逐转斯特林耦合二回路` | 继承 `SecondLoop.v2` 并一键 `redeclare` 为全阶逐转 `DA_Engine_v2` |

### 2.2 `DA_Gas_Dynamic_v2` 守恒节点分析方程

1. **四缸双作用容积与精确速度输入**：直接接收 `CrankMechanism1D` 输出的精确活塞位移 $s_i$ 与速度 $v_i$（彻底消除 `tau_v` 一阶高通求导），对循环 $i \in \{1,2,3,4\}$（循环 $i$ = 缸 $i$ 上方热腔 + 缸 $i+1$ 下方冷腔，下标模 4）：
   $$V_{h,i} = V_{h0} + A_\mathrm{top}\left(s_\mathrm{ref} + \frac{S}{2} - s_i\right) + V_{hx}, \qquad \dot V_{h,i} = -A_\mathrm{top} v_i$$
   $$V_{c,i} = V_{c0} + A_\mathrm{bot}\left(s_{i+1} - s_\mathrm{ref} + \frac{S}{2}\right) + V_{cl}, \qquad \dot V_{c,i} = +A_\mathrm{bot} v_{i+1}$$
2. **四缸对称充气质量初始化**：按行程中点容积 $(V_{h,\mathrm{mid}}, V_{c,\mathrm{mid}})$ 与设定均压 $P_m$ 算出四缸完全一致的单循环对称充气质量：
   $$M_\mathrm{charge,nom} = P_m\left(\frac{V_{h,\mathrm{mid}}}{R_g T_{wh,0}} + \frac{V_{c,\mathrm{mid}}}{R_g T_{wc,0}} + \sum_{k=1}^{n_\mathrm{reg}}\frac{V_\mathrm{node}}{R_g T_{\mathrm{lin},0,k}}\right)$$
   并在 $t=0$ 按各缸真实瞬时相位容积 $(V_{h,i}(0), V_{c,i}(0))$ 反算初始等压静压 $p_{h,i}(0) = p_{c,i}(0) = p_{\mathrm{reg},i,k}(0)$ 与质量分布，彻底消除因相位容积不同造成的四缸充气不均、单缸 28 MPa 启动超压与转速脉动。
3. **逐节点本地物性流阻与质量守恒**：每个回热器节点 $k \in \{1,\dots,n_\mathrm{reg}\}$ 独立按自身密度 $\rho_{\mathrm{reg},i,k} = m_{\mathrm{reg},i,k}/V_\mathrm{node}$ 与局部动力粘度 $\mu_\mathrm{He}(T_{\mathrm{reg},i,k})$ 评估雷诺数、连续光滑摩擦因数 `CrefSmooth` 及节点流阻 $R_{\mathrm{reg},i,k}$；界面流阻取相邻半节点之和，压差驱动质量流量 $\dot m_{\mathrm{int},i,k} = \Delta p / R_{\mathrm{int},i,k}$，质量方程严格闭式守恒。
4. **纯守恒开口系能量与无锚定丝网热容方程**：彻底删除回热器外部温度松弛项，丝网温度仅受气体-丝网换热 $Q_{\mathrm{reg},i,k}$ 与可选相邻节点守恒轴向导热 $Q_{\mathrm{ax},i,k}$ 驱动：
   $$\frac{\mathrm{d}p_{h,i}}{\mathrm{d}t} = \frac{(\gamma-1)(Q_{h,i} - \dot m_{h,i} c_p T_{h,i}^*) - \gamma p_{h,i}\dot V_{h,i}}{V_{h,i}}, \qquad C_{\mathrm{mat},k}\frac{\mathrm{d}T_{\mathrm{mat},i,k}}{\mathrm{d}t} = -Q_{\mathrm{reg},i,k} + Q_{\mathrm{ax},i,k-1} - Q_{\mathrm{ax},i,k}$$
5. **真实热口耦合与第一定律精确恒等**：直接取 $T_{wh} = \text{heatPort\_h.T}$、$T_{wc} = \text{heatPort\_c.T}$，穿梭导热损失 $Q_{sh,i} = K_g \pi D S (T_{wh} - T_{wc})/(2\delta)$ 对称计入冷热双口：
   $$\text{heatPort\_h.Q\_flow} = n_\mathrm{groups}\sum_{i=1}^{4}(Q_{h,i} + Q_{sh,i}), \qquad \text{heatPort\_c.Q\_flow} = n_\mathrm{groups}\sum_{i=1}^{4}(Q_{c,i} - Q_{sh,i})$$
   定义沿 $+s$ 方向净气体力 $f_{\mathrm{gas},i} = p_{c,i-1}A_\mathrm{bot} - p_{h,i}A_\mathrm{top}$，则单组指示功率 $P_{\mathrm{ind},1} = \sum_{i=1}^4 f_{\mathrm{gas},i}v_i \equiv \sum_{i=1}^4(p_{h,i}\dot V_{h,i} + p_{c,i}\dot V_{c,i})$，整机瞬时第一定律恒等闭合：
   $$Q_{\mathrm{in,tot}} - Q_{\mathrm{out,cycle,tot}} - P_{\mathrm{ind,tot}} - \frac{\mathrm{d}(E_\mathrm{gas} + E_\mathrm{mat})}{\mathrm{d}t} \equiv 0$$

### 2.3 `CrankMechanism1D` 一维解析机构与发电损耗拆分

采用精确曲柄滑块解析几何（曲柄半径 $r=S/2=0.025\ \mathrm{m}$、连杆长 $L_\mathrm{rod}=0.20\ \mathrm{m}$、相位 $\phi_i = \theta + (i-1)\pi/2$）：

$$s_i(\theta) = r\cos\phi_i + \sqrt{L_\mathrm{rod}^2 - r^2\sin^2\phi_i} - L_\mathrm{rod}, \qquad \frac{\mathrm{d}s_i}{\mathrm{d}\theta} = -r\sin\phi_i - \frac{r^2\sin\phi_i\cos\phi_i}{\sqrt{L_\mathrm{rod}^2 - r^2\sin^2\phi_i}}, \qquad v_i = \frac{\mathrm{d}s_i}{\mathrm{d}\theta}\,\omega$$

广义气体驱动转矩 $\tau_\mathrm{gas} = \sum_{i=1}^4 f_{\mathrm{gas},i}\frac{\mathrm{d}s_i}{\mathrm{d}\theta}$，严格保证机械虚功恒等 $\tau_\mathrm{gas}\omega \equiv \sum_{i=1}^4 f_{\mathrm{gas},i}v_i$。默认 `loadMode = 1` 采用同步并网 PI 调速（$\omega_\mathrm{nom} = 2\pi\times 30 = 188.496\ \mathrm{rad/s}$ 对应 `1800 rpm`，同时兼容 `loadMode = 2` 被动阻尼与 `loadMode = 3` 理想恒速扫点）。综合机发效率取尹凯第一基准隐含值 $\eta_{mg} = 25.0 / 33.5 = \mathbf{0.7463}$，损耗热采用第二定律非负护栏：

$$P_{\mathrm{shaft,tot}} = n_\mathrm{groups}\,\tau_\mathrm{load}\,\omega, \qquad Q_{\mathrm{loss},mg} = (1-\eta_{mg})\,|P_{\mathrm{shaft,tot}}|, \qquad P_\mathrm{elec} = P_{\mathrm{shaft,tot}} - Q_{\mathrm{loss},mg}$$

默认 `frac_loss_to_water = 1.0` 将机发水冷/油冷损耗热经 `PrescribedHeatFlow` 汇入 `heatPort_c`，连同飞轮转动动能变化率 $\dot E_\mathrm{rot} = n_\mathrm{groups}J_\mathrm{eq}\omega\dot\omega$ 严格满足总账 $Q_\mathrm{in} - P_\mathrm{elec} - Q_\mathrm{out} - Q_\mathrm{amb} - (\dot E_\mathrm{gas}+\dot E_\mathrm{mat}+\dot E_\mathrm{rot}) \equiv 0$。

### 2.4 `DA_Engine_Avg` 周期平均快算核

基于 `DA_Engine_v2` 10 点全温区扫描真值（$T_{wh}\in[380,480]\ ^\circ\mathrm{C}$，$T_{wc}\in[30,70]\ ^\circ\mathrm{C}$）建立两节点热容周期平均热力学方程（单组有效热导与热容参数随 `n_groups` 一致线性缩放，特征功率尺标 $S_P = 4 n_\mathrm{groups} V_\mathrm{sw} P_m f_\mathrm{nom}$）：

$$P_{\mathrm{ind,tot}} = S_P\,\max(B(\tau, T_h), 0)\,\frac{1-\tau}{1+\tau}, \qquad Q_{\mathrm{cycle,in}} = \frac{P_{\mathrm{ind,tot}}}{C(\tau, T_h)(1-\tau)}, \qquad Q_{\mathrm{cycle,out}} = Q_{\mathrm{cycle,in}} - P_{\mathrm{ind,tot}}$$

$$C_{h,\mathrm{eff}}\frac{\mathrm{d}T_{h,\mathrm{gas}}}{\mathrm{d}t} = G_{h,\mathrm{eff}}(T_{wh}-T_{h,\mathrm{gas}}) - Q_{\mathrm{cycle,in}}, \qquad C_{c,\mathrm{eff}}\frac{\mathrm{d}T_{c,\mathrm{gas}}}{\mathrm{d}t} = Q_{\mathrm{cycle,out}} - G_{c,\mathrm{eff}}(T_{c,\mathrm{gas}}-T_{wc})$$

标定定稿参数：单组 $G_{h,\mathrm{group}} = 321\,679.6\ \mathrm{W/K}$、$G_{c,\mathrm{group}} = 1\,591\,502.325\ \mathrm{W/K}$、$C_{h,\mathrm{group}} = C_{c,\mathrm{group}} = 6000\ \mathrm{J/K}$；拟合系数 $b = [0.85154007, -0.61248989, 0.06683845, -0.25518615]$、$c = [1.16130088, -0.68108011, 0.08965542, -0.74754909]$（适用于 $T_{wh}\in[380,480]\ ^\circ\mathrm{C}$、$T_{wc}\in[30,70]\ ^\circ\mathrm{C}$ 及额定充压转速邻域）。

---

## 3. 变物性物理耦合二回路（`SecondLoop.v2`）水力、热容壁与高程设计

### 3.1 160 缸真实壳程几何解耦与壁面热容夹心层

- **加热器钠侧壳程（160 缸 × 80 根 = `12,800` 根 $\phi 4\times 6\ \mathrm{mm}\times 0.50\ \mathrm{m}$）**：
  - `wall_heater`（`WallConduction` + `Steel316_IAEA`，`N = 20`，`n_tubes = 12800`，$r_\mathrm{in}=2\ \mathrm{mm}, r_\mathrm{out}=3\ \mathrm{mm}$）：总外表面积 **`120.64 m²`**，整壁导热热导 `2.083 MW/K`（40 MW 下导热温差仅 `19.2 K`）；
  - `heater_Na`（`pipe_upwind`，`N = 21 [Nw = 20]`，`CF_HeatTransfer = 1.0`）：按三角形节径比 `P/D = 1.25` 解耦壳程 $A_\mathrm{cross}=2.0440\times 10^{-5}\ \mathrm{m^2}$（总面积 `0.2616 m²`）、$P_\mathrm{heat}=\pi\times 0.006 = 0.0188496\ \mathrm{m}$、$D_h=4.337\ \mathrm{mm}$，液钠流速 `1.41 m/s`、沿程摩阻仅 `3.37 kPa`，加热壁均温自然落在 **`439.14 ℃`**（精确对标尹凯 `440 ℃`）。
- **冷却器管外水侧 5 程折流壳程（160 缸 × 1750 根 = `280,000` 根 $\phi 1.0\times 1.6\ \mathrm{mm}\times 0.12\ \mathrm{m}$）**：
  - `wall_cooler`（`WallConduction` + `Steel316_IAEA`，`N = 20`，`n_tubes = 280000`，$r_\mathrm{in}=0.5\ \mathrm{mm}, r_\mathrm{out}=0.8\ \mathrm{mm}$）：总外表面积 **`168.89 m²`**；
  - `cooler_water`（`pipe_upwind`，`N = 21 [Nw = 20]`，默认 `m_flow = 400.0 kg/s`、`20 ℃` 进口）：若单程并联 `280,000` 根则 $Re \approx 1421$ 掉入层流导致水膜温差暴增；按真实环形冷却器 **5 程折流**建模（`n_pipe = 56,000`、`L = 5 × 0.12 = 0.60 m`、$A_\mathrm{cross} = 2.910\times 10^{-6}\ \mathrm{m^2}$、$P_\mathrm{heat} = 2\pi\times 0.0008 = 0.0050265\ \mathrm{m}$、$D_h = 4A/P = 2.316\ \mathrm{mm}$），严格保持总外换热面积 $56000\times 0.60\times 0.0050265 = \mathbf{168.89\ \mathrm{m^2}}$ 且全程处于稳定湍流 **`Re = 5684.83`**、压降 **`35.86 kPa`**。
- **消除 IEEE-754 双精度 ULP 残差墙**：将加热器/冷却器壁面与流体网格取 `Nw = 20`（`N = 21`），避免 `Nw = 4` 时单段 `~5 MW/K` 高热导斜率撞上双精度浮点间距残差壁，同时提升大温降迎风轴向精度。

### 3.2 二回路钠主回路立式高程闭合、流体惯量与安全压差包络

- **一次侧镜像边界**：`primary_in` 取 `PrimaryLoop.v3` 3600 s 验收态（`Sodium_IAEA`, `280.582 kg/s`, `555.07 ℃`），`primary_out` 取 `p = 142.22 kPa`, `442.19 ℃`；立式 `IHX` 取 `N = 40, L_total = 4.65 m, height_ab_shell = +4.65 m, height_ab_tube = -4.65 m, allowFlowReversal = true`。
- **二回路主泵与流体惯量**：采用双联 `ElectromagneticPump_ALIP`（`Sodium_IAEA`, `nParallel = 2, D_m = 0.360 m, L_hyd = 1.26 m, height_ab = 0.0 m, momentumDynamics = DynamicFreeInitial`，计入焦耳与摩阻入钠热），全回路总流体惯量 $I_\mathrm{loop2} = 193.46\ \mathrm{m^{-1}}$ 折算 `L_inertia = 8.752 m`；标定 `V_pump2_nom = 212.89 V`、`K_orifice_loop2 = 26.2`。
- **膨胀箱正压安全包络与正向自然循环高程闭合**（`pipe_upwind` 遵循 $height_{ab} = z_a - z_b$，`ALIP` 水平 `height_ab = 0.0 m`）：

| 二回路串联部件 | 入口标高 $z_a$ [m] | 出口标高 $z_b$ [m] | `height_ab` [m] | 3600 s 实跑压力区间 [kPa] | 工程校核 |
|---|---:|---:|---:|---|---|
| 膨胀箱 `expansionTank2`（接泵入口） | `2.35` | — | — | 基准 `220.0` | 定压参考点 |
| 双联 `ALIP pump2` | `2.35` | `2.35` | `0.00` | `228.32 → 318.53`（净压升 `90.21`） | 峰值 `< 500 kPa` 泵沟限压 ✅ |
| 立式 `IHX` 管侧（逆流自下而上） | `2.35` | `7.00` | **`-4.65`** | **`268.99 ~ 318.53`** | 全长高出壳侧（`108.01~142.22`）**`> +126 kPa`** ✅ |
| 热段 `pipe_hot2`（`2×DN300, 10 m`）+ `volume_buf`（`2 m³`） | `7.00` | `6.50` | **`+0.50`** | `~269` | 承接 532.7 ℃ 热钠输运延迟 |
| 加热器钠壳程 `heater_Na` + `orifice_loop2` | `6.50` | `6.00` | **`+0.50`** | — | 放热心 `6.25 m` > IHX 吸热心 `4.675 m`（**正向自然循环高差 `+1.575 m`**）✅ |
| 冷段 `pipe_cold2`（`2×DN300, 10 m`） | `6.00` | `2.35` | **`+3.65`** | 回到泵入口 `228.32` | **闭合 $\sum = 0.000\ \mathrm{m}$** ✅ |

---

## 4. Sysplorer 2026b 四项实跑验收数据与盲审闭环

全部 9 个可检模型经 `unload` → `load_file(package.mo, skip_if_unchanged=false)` → `CheckModel` **9/9 PASS（0 错 0 警）**。

### 4.1 验收项 1 & 2：`Test_DA_Engine_v2` 网格对比、10 点温区矩阵与 `Test_DA_Engine_Compare`

- **`n_reg = 10` vs `20` 网格收敛（`440/50 ℃, P_m = 14.80 MPa, 0→12 s`, 窗 `11–12 s`）**：
  - `n_reg = 10`：墙钟 `17.91 s`、`Q_in = 39.1078 MW`、`P_ind = 13.2669 MW (33.92%)`、`P_elec = 9.9011 MW`、`Q_out = 29.2136 MW`、`p_max = 19.813 MPa ≤ 20.0 MPa`、`1800.00 rpm`、单周期守恒残差 **`0.00032%`**；
  - `n_reg = 20`：墙钟 `36.69 s`、`P_ind = 13.2560 MW`（偏差仅 `0.08%`）、`p_max = 19.805 MPa`（偏差 `0.04%`）；选 `n_reg = 10` 兼顾 `2.05×` 提速与 `~33.9%` 指示效率。
- **10 点温区扫描与双核并列对标（`380 / 440 / 455 / 480 ℃ × 30 / 50 / 70 ℃`）**：
  - 全 10 点最高气体压力 $p_\mathrm{max} \in [19.717,\ 19.913]\ \mathrm{MPa} \le 20.0\ \mathrm{MPa}$，单周期守恒残差 `0.00001% ~ 0.00061%`；
  - `DA_Engine_Avg` 全 10 点拟合最大相对误差 **`0.074%`**，在 `Test_DA_Engine_Compare` 四工况并列实跑中最大相对误差仅 **`0.032%`**（远优于 `< 1.5%` 验收标准），`Avg` 瞬时守恒残差 `< 6e-9 W`。

### 4.2 验收项 3 & 4：`SecondLoop.v2`（3600 s 终极回归）与 `SecondLoop.v2_Detail`（20 s 逐转闭环）

| 验收指标 | `SecondLoop.v2`（`t = 3600 s`） | `3000 → 3600 s` 漂移 | `SecondLoop.v2_Detail`（`18–20 s` 均值） | `Detail` vs `v2` | 判据 |
|---|---:|---:|---:|---:|---|
| 仿真墙钟耗时 | **`29.34 s`** (`122.7×` 实时) | — | `11,097 s` (`0 → 20 s`) | 均化提速 **`68,080×`** | PASS |
| 二回路流量 `pump2.m_flow` | **`308.374 kg/s`** | `-1.79e-7 kg/s` | `308.119 kg/s` | `-0.083%` | `308.4 kg/s` PASS |
| ALIP 净压升 / 效率 / 入钠热 | **`90.213 kPa` / `31.442%` / `53.148 kW`** | `≤ 1.09e-4 Pa` | `90.049 kPa` / `31.413%` | `-0.182%` | `η > 30%`, `R_ms = 0.565` PASS |
| 泵出口峰值压 `p_max_channel` | **`318.526 kPa`** | `-1.01e-4 Pa` | — | — | `< 500 kPa` PASS |
| IHX 壳 / 管侧运行压力 | 壳 `108.01~142.22` / 管 `268.99~318.53 kPa` | `≤ 1.01e-4 Pa` | — | 管侧高出 **`> +126 kPa`** | 防放射性外逸 PASS |
| IHX 一次侧进 / 出口温度 | `555.070 / 443.398 ℃` | `+1.14e-6 K` | `555.070 / 445.027 ℃` | `+1.629 K` | 镜像 `PrimaryLoop.v3` PASS |
| IHX 二次侧进 / 出口温度 | **`431.338 / 532.740 ℃`** | **`4.83e-7 K`** | `432.588 / 533.631 ℃` | `+1.25 / +0.89 K` | 对标 `430 / 532.5 ℃` PASS |
| 加热壁均温 `wall_heater.T_wall_avg` | **`439.138 ℃`** | `+6.60e-7 K` | `440.343 ℃` | `+1.205 K` | 命中尹凯 `~440 ℃` PASS |
| 冷却水进 / 出温度 & `Re` / `dp` | **`20.000 → 37.667 ℃`**, `Re = 5684.83`, `35.86 kPa` | `+7.06e-9 K` | `20.000 → 37.702 ℃` | `+0.035 K` | 稳定湍流 & `20→38 ℃` PASS |
| IHX 壳 / 管传热 `Q_ihx` | `39.6157 / 39.6157 MW` | `-0.33 W` | `39.1802 / 39.3394 MW` | 20 s 趋稳中 | PASS |
| 加热器传热 / 整机吸热 `Q_in` | **`39.6688 / 39.6688 MW`** | `+0.018 W` | `39.7521 MW` | **`+0.210%`** | 含 `53.15 kW` 泵热 PASS |
| 指示功 `P_ind`（`η_th`） | **`13.5352 MW`** (`34.12%`) | `+0.019 W` | `13.5768 MW` (`34.15%`) | **`+0.307%`** | 对标 `33.5%` PASS |
| 净电功 `P_elec`（`η_net`） | **`10.1013 MW`** (`25.46%`) | `+0.014 W` | `10.1325 MW` (`25.49%`) | **`+0.309%`** | 对标 `10.0 MW / 25%` PASS |
| 排热 `Q_out` / 水吸热 `Q_water_abs` | **`29.5676 / 29.5676 MW`** | `+0.012 W` | `29.6373 / 29.6259 MW` | **`+0.236%`** | 消灭 `15 MW` 缺口 PASS |
| 轴转速 / 最高气体压力 `p_max` | `1800.00 rpm` / — | `0.0` | `1800.00 rpm` / **`19.945 MPa`** | `0.000%` | **`p_max ≤ 20.0 MPa` PASS** |
| 全系统 & 内部第一定律残差 | **`+0.070 W (1.76e-7%)`** / **`-1.86e-9 W`** | `-0.26 W` | 内部 **`max 1.10e-7 W`** | — | `< 0.05%` PASS |

### 4.3 跨池异构冷启动只读盲审（GPT-6.3 Astra）与闭环修复

完工后基于 12 份 `.mo` 纯净磁盘源码执行无前置开发上下文冷启动只读盲审，共检出并闭环修复 3 项有效改进，另通过独立复算澄清 2 项误判：
1. **已修复（`DA_Engine_Avg.mo`）**：将 40 组绝对值 `G_h_eff / G_c_eff / C_h_eff / C_c_eff` 改为单组物理参数 `G_h_group / G_c_group / C_h_group / C_c_group` 自动乘 `n_groups` 派生，保证未来拆分双环路（`n_groups = 20`）或单组测试（`n_groups = 1`）时换热与热容缩放 100% 物理自洽；
2. **已修复（`CrankMechanism1D.mo`）**：将损耗热改为 `Q_loss_mg = (1.0 - eta_mg) * abs(P_shaft_tot)` 与 `P_elec = P_shaft_tot - Q_loss_mg`，确保极端瞬态下耗散恒非负且严格满足 `P_elec + Q_loss_mg ≡ P_shaft_tot`；补充 `loadMode = 1/2/3` 文档说明；
3. **已修复（`Structure/SecondLoop/v2.mo`）**：统一修正 3 处残留“4程折流”注释为“5程折流管外水壳程”，补全外表面积基准与独立二回路高程闭合公式；
4. **终极回归**：修复后 9/9 `CheckModel` 0 错 0 警，`SecondLoop.v2`（3600 s）与 `Test_DA_Engine_v2`（1 s，3.59 s 墙钟，瞬时残差 `-1.30e-8 W`）实跑结果与上表 bit-for-bit 零回归；7 张原生 `ExportDiagram` / `ExportIcon` 导图多模态实看确认零文字重叠、零斜线、端口朝向正确。

---

## 5. 面向 `Closed.v5` 与未来降阶模型的接口约定

1. **无缝合装 `Closed.v5`**：`SecondLoop.v2` 一次侧边界已精确镜像 `PrimaryLoop.v3`（`280.582 kg/s`、`555.07 ℃`、`142.22 kPa`、`Sodium_IAEA`、立式 `IHX` 壳 `+4.65 m` / 管 `-4.65 m`），合装 `Closed.v5` 时仅需移除两端虚拟边界、复用同一 `IHX` 即可零稳态阶跃对接；
2. **可插拔动力转换与 ROM**：`SecondLoop.v2` 通过 `replaceable powerConversion constrainedby PartialPowerConversion` 隔离动力转换核，未来重新采集基于 `SecondLoop.v2`（真 30 MW 排热闭合）的训练数据构建守恒型 LSTM/BP ROM 后，仅需继承 `PartialPowerConversion` 即可一键 `redeclare` 接入；
3. **冷却水口径切换**：`SecondLoop.v2` 默认采用 W1 口径（`m_flow_water_nom = 400 kg/s`, `20 → 37.67 ℃`），顶层已暴露 `m_flow_water_nom` 与水壳程几何参数，按需可直接切换至尹凯表 1 闭式淡水 W2 口径（`834 kg/s`, `20 → 28.6 ℃`）。
