# 钠冷快堆环形线性感应电磁泵（ALIP）建模、参数事实溯源与 Sysplorer 2026b 验证报告

> **结论摘要**：针对 40 MWt 钠冷快堆耦合斯特林热机系统，在 `SFR_Stirling.Fluid.Machines` 包下自主开发并验证了面向系统级热工水力仿真的环形线性感应电磁泵组件 `ElectromagneticPump_ALIP` 及 6 项完整单元测试套件（`Fluid.Machines.Tests`）。组件采用**无奇异 5 支路 T 型等效电路**（以气隙磁链相量 $\dot{\Psi}_m$ 与滑差角频率 $\omega_{sl}$ 消去全部 $1/s$、$1/v_s$、$P_\mathrm{em}/Q$ 奇异项），实时耦合 `IAEA-THPH (2008)` 液态钠电导率与 `Pichler (2020) NIST SRM 1155a` 316L 泵沟壁电阻率，集成零流解析光滑水力摩阻与双向迎风单控制体能量方程，严格实现**零商业库（零 TYMedia/TYThermoFluidSys）与零外部 `TRANSFORM` 运行时依赖**。
>
> **学术引用与参数溯源说明**：本报告配套支撑学位论文使用，代码 `.mo` 文件内不堆砌文献引用，**所有参数的事实属性分级、一手文献出处（含表号/页码/式号）、真实钠冷快堆 ALIP 实机横向对标及完整参考文献表（19 条，全部经本地原版 PDF / Crossref API / 机构库核验）统一归档于本文档**。其中 `IAEA-THPH (2008)` 已按本地 PDF 版权页勘误为官方报告号 `IAEA-THPH`（`ISBN 978-92-0-106508-7`，非 `IAEA-TECDOC-1496`）。
>
> 在 MWORKS / Sysplorer 2026b（`26.6.1.2855`）实机验证中，核心组件及全部 6 个测试模型 `CheckModel` 均 **0 错误**，6 项 DASSL 仿真 **100% 一次通过**（零 `6180` 高指数求导报错、零 `Error 100`）：
> 1. **侯斌 (2018) 表 5 额定工况**（$420\ ^\circ\mathrm{C}$，$452\ \mathrm{m^3/h} = 107.4345\ \mathrm{kg/s}$，三相 $380\ \mathrm{V}$ 标称配电即相电压 $220.00\ \mathrm{V}$ / $50\ \mathrm{Hz}$）：计入泵内焦耳+摩阻温升（$+0.21\ \mathrm{K}$）后实测净压升 **`249.86 kPa`**（相对 $0.250\ \mathrm{MPa}$ 偏差 **`-0.055%`**，等温校核 `250.02 kPa` / `+0.0095%`），总效率 **`40.44%`**（满足 $>30\%$），滑差磁雷诺数 $R_{m,s} = 0.585 < 1$（满足 Araseki 稳定性判据），集肤深度比 $\delta_\mathrm{Na}/\delta_s = 0.348 < 1$，气隙磁密 $B_m = 0.201\ \mathrm{T}$；
> 2. **全象限与极限瞬态验证**：全象限流速扫描（$-5.0 \to 0 \to 7.99 \to 12.0 \to 15.6\ \mathrm{m/s}$）全程 $C^\infty$ 光滑单调，电-磁-机功率守恒相对残差 $\le 4.57\times 10^{-15}$；VVVF 变频调压（$50 \to 30\ \mathrm{Hz}$ 恒 $V/f$ + 独立升压）保持磁密恒定与高效率运行；断电惰转在 $+5\ \mathrm{kPa}$ 反向背压下无奇异过零并平稳建立倒流；
> 3. **变物性液态钠闭环集成**：双泵并联扩径 ALIP（动态动量 `DynamicFreeInitial`）与 `pipe_upwind`（`SteadyState` 动量）、`ExpansionTank`、`SpecifiedResistance` 及 $10\ \mathrm{MW}$ 加热/冷却构成闭环并执行 $50 \to 35\ \mathrm{Hz}$ 变频降载，全时程严格 Index-1，电功率守恒相对残差 $\le 2.19\times 10^{-16}$，控制方程代数闭合残差（质量 `0.0 kg/s`、总能量 $\le 1.90\times 10^{-7}\ \mathrm{W}$）达双精度浮点极限。

---

## 1. 工程背景与设计基准定量对账

本课题 40 MWt 钠冷快堆概念设计源自侯斌等 (2018) `[1]`，系统热工第一基准采用尹凯、侯斌等 (2024) `[2]`，其一回路与二回路主循环泵均采用无轴封全密封立式**环形线性感应电磁泵（ALIP）**，结构包含内铁芯、内外 316L 奥氏体不锈钢泵沟壁、环形液态钠流道、外部三相定子铁芯/感应绕组及空气自然冷却护罩。前期冻结基准模型（`PrimaryLoop.v2`、`SecondLoop.v1` 及早期迎风过渡版原 `PrimaryLoop.v4`）采用理想定质量流量源 `Pump_SimpleMassFlow`，无法反映变频调速、温度引起电导率漂移、断电惰转及向自然循环的物理过渡；**2026-12-22 阶段 2–2B 已将本组件正式实装接入升级版 `Structure.PrimaryLoop.v3`（含新增向后兼容全回路惯量参数 `L_inertia` 与真实立式高程闭合），并完成 `0 → 3600 s` 全回路长时自稳验收（详见 §2.4、§3.3 与 §4.4）**。

结合 `Sodium.mo`（ANL Golden & Tokar 变物性关联式：$\rho(420\ ^\circ\mathrm{C})=855.673\ \mathrm{kg/m^3}$、$\rho(430\ ^\circ\mathrm{C})=853.58\ \mathrm{kg/m^3}$、$\rho(440\ ^\circ\mathrm{C})=851.50\ \mathrm{kg/m^3}$），对侯斌 (2018) 表 5 原文指标与学位论文 / `SFR_Stirling` 现行边界作定量对账：

| 对账项目 | 侯斌等 (2018) `[1]` 表 5 / §3.2–3.3 | 论文与 `SFR_Stirling` 现行模型 `[2]` | 工程换算与建模适配策略 |
|---|---|---|---|
| 单泵额定流量 | $452\ \mathrm{m^3/h}$（$420\ ^\circ\mathrm{C}$）$= 0.12556\ \mathrm{m^3/s}$ | 一回路总流量 $280.6\ \mathrm{kg/s}$（$440\ ^\circ\mathrm{C}$）；二回路 $308.4\ \mathrm{kg/s}$（$430\ ^\circ\mathrm{C}$） | $452\ \mathrm{m^3/h} = 107.4345\ \mathrm{kg/s}$；2 台并联 $= 214.87\ \mathrm{kg/s}$ 吻合侯斌表 2 的 $210.6\ \mathrm{kg/s}$；论文升级流量需通过 `nParallel`（1/2/4）与变频/扩径适配 |
| 额定扬程与压力 | 额定扬程 $0.25\ \mathrm{MPa}$；$500\ ^\circ\mathrm{C}$ 泵沟最大允许压力 $0.5\ \mathrm{MPa}$ | 膨胀箱定压 $0.1\ \mathrm{MPa}$；现行直管与配流总压降仅 $\sim 10^4\ \mathrm{Pa}$ 量级 | 组件内置 `p_max_channel <= 0.5 MPa` 监测；接入现行低压降回路时需匹配等效局部流阻或降压运行 |
| 温度与升温速率 | 标定点 $420\ ^\circ\mathrm{C}$；设计介质温度 $500\ ^\circ\mathrm{C}$；最高唧送温度 $550\ ^\circ\mathrm{C}$；升温速率 $15\ ^\circ\mathrm{C/min}$ | 一回路冷段 $440\ ^\circ\mathrm{C}$（`PrimaryLoop.v3` 阶段 2B 实装稳态入口 $442.19\ ^\circ\mathrm{C}$ / 泵出口 $442.33\ ^\circ\mathrm{C}$）；二回路冷段 $430\ ^\circ\mathrm{C}$ | 实时耦合 $\sigma_\mathrm{Na}(T)$ 与 $\sigma_w(T)$；内置 `abs(dT_dt) <= 0.25 K/s` 安全包络监测 |
| 效率与冷却方式 | 效率 $\eta > 30\%$；外部空气自然冷却 | 未计泵电耗与焦耳热 | 定子铜损/铁损排向外部空冷，仅次级液钠焦耳热、部分壁面涡流热及水力摩阻耗散可选注入液钠 |
| 二回路泵台数歧义 | §2.2 称“2 环路各 1 台泵”；§3.2/表 4/图 9 称“4 台一体化 IHX 顶部集成二回路泵” | `SecondLoop.v1` 合并为 1 台等效泵 | 通过 `nParallel` 参数化同时给出 **2 泵** 与 **4 台一体化 IHX 集成泵** 两套标定配置 |

---

## 2. 数学物理模型与数值防奇异架构

### 2.1 权威变物性电导率关联式

为保证高温全工况下电导率漂移的物理保真度，采用以下两项与本库材料体系同源的权威关联式（温度 $T$ 单位为 $\mathrm{K}$）：

1. **液态钠电导率**（`IAEA-THPH 2008` `[3]`，ISBN `978-92-0-106508-7`，Sec. 3.4.2.2, p. 85, Eq. (3.14)；物性表见 Table 3.14, pp. 95–97；适用 $373\text{–}1503\ \mathrm{K}$，钳位 $T_s = \max(T_\mathrm{cell}, 371.0)$）：
   $$\sigma_\mathrm{Na}(T_s) = \frac{4.9053\times 10^9}{T_s} - 2.7768\times 10^6 + 432.9\,T_s \quad [\mathrm{S/m}]$$
2. **316L 不锈钢泵沟壁电阻率**（Pichler et al. 2020 `[4]`，NIST SRM 1155a Table 3，初始几何口径，与库内 `Steel316L_NIST` 同源，适用 $500\text{–}1250\ \mathrm{K}$，钳位 $T_w = \min(\max(T_\mathrm{cell}, 300.0), 1250.0)$）：
   $$\rho_w(T_w) = \left(0.624 + 7.951\times 10^{-4}\,T_w - 2.61\times 10^{-7}\,T_w^2\right)\times 10^{-6} \quad [\Omega\cdot\mathrm{m}], \qquad \sigma_w = \frac{1}{\rho_w}$$

### 2.2 几何派生与 5 支路 T 型等效电路参数

对于 $n_\mathrm{parallel} \ge 1$ 台相同 ALIP 并联组成的泵组，单台泵环形流道截面积 $A_f = \pi D_m \delta_\mathrm{Na}$，窄缝水力直径 $D_h = 2\delta_\mathrm{Na}$，有效铁芯长 $L_\mathrm{active} = 2p\tau$，总流体容积 $V_p = n_\mathrm{parallel} A_f L_\mathrm{active}$。总磁气隙 $\delta_m = \delta_\mathrm{Na} + \delta_{w,\mathrm{in}} + \delta_{w,\mathrm{out}} + \delta_\mathrm{ins}$，有效磁气隙 $g_e = k_\mathrm{carter}\delta_m$。由麦克斯韦方程与电磁储能折算至初级每相的 5 支路等效电路参数 `[5][6][7]` 如下：

$$L_m = \frac{2 m_\mathrm{ph} \mu_0 (N_1 k_w)^2 D_m \tau}{\pi p g_e}, \qquad R_f' = \frac{2 m_\mathrm{ph} (N_1 k_w)^2 \pi D_m}{p \tau \delta_\mathrm{Na} \sigma_\mathrm{Na} k_\mathrm{end}}$$

$$R_{w,\mathrm{in}}' = \frac{2 m_\mathrm{ph} (N_1 k_w)^2 \pi D_{w,\mathrm{in}}}{p \tau \delta_{w,\mathrm{in}} \sigma_w}, \qquad R_{w,\mathrm{out}}' = \frac{2 m_\mathrm{ph} (N_1 k_w)^2 \pi D_{w,\mathrm{out}}}{p \tau \delta_{w,\mathrm{out}} \sigma_w}$$

其中 $D_{w,\mathrm{in}} = D_m - \delta_\mathrm{Na} - \delta_{w,\mathrm{in}}$、$D_{w,\mathrm{out}} = D_m + \delta_\mathrm{Na} + \delta_{w,\mathrm{out}}$；内外静止泵沟壁支路与铁损电导 $G_c = 1/R_c$ 并联于气隙支路两端（滑差恒为 1，不产生推力）。定子绕组电阻 $R_1$ 支持按 IEC 铜温公式 $R_{1,\mathrm{eff}} = R_1\frac{234.5 + t_\mathrm{coil}}{234.5 + t_\mathrm{coil,ref}}$ 可选温度修正。

> **常值端部效应因子 $k_\mathrm{end}$ 的物理适用边界说明**：本模型将常值纵向端部效应因子 $k_\mathrm{end} \in (0, 1]$（默认 `0.86`）一致置入次级液态钠电阻 $R_f'$ 分母，等效于对次级有效电导率作集总折减。该处理在额定及常规运行滑差区（$s \approx 0.25\text{–}0.45$）具有良好工程精度，且严格保持全象限无源正定与功率守恒闭合；但需注意其未独立刻画有限长铁芯在零滑差同步点 $v = v_s$（$s = 0$）附近因进出口磁场突变引起的非零动态端部制动压降 `[8][9]`（本模型在 $v = v_s$ 处 $\Delta p_\mathrm{em} \equiv 0$）。对于系统级热工瞬态仿真，该简化兼具稳健性与可解释性。

### 2.3 全局无奇异磁链相量解与严格功率守恒

面向快堆系统瞬态分析的准稳态 ALIP 等效电路 `[10][11]` 若按传统形式裸写次级阻抗 $R_f'/s$ 与推力 $P_\mathrm{em}/v_s$，在同步点（$s=0$）、零频（$f=0$）或零流（$Q=0$）处存在 $0/0$ 除零奇异。本模型引入同步角频率 $\omega_s = 2\pi f_\mathrm{eff}$、**滑差角频率** $\omega_{sl} = \omega_s - (\pi/\tau)v$（对任意 $v \in (-\infty, +\infty)$ 与 $f_\mathrm{eff} \ge 0$ 恒有限）及**气隙磁链相量** $\dot{\Psi}_m = \psi_\mathrm{re} + j\psi_\mathrm{im}$（气隙感应电势 $\dot{U}_g = j\omega_s\dot{\Psi}_m$）：

$$D_f = (R_f')^2 + (\omega_{sl} L_f')^2 > 0, \qquad G_\mathrm{stat} = G_c + \frac{1}{R_{w,\mathrm{in}}'} + \frac{1}{R_{w,\mathrm{out}}'}$$

$$Y_\mathrm{re} = \frac{1}{L_m} + \frac{\omega_{sl}^2 L_f'}{D_f} > 0, \qquad Y_\mathrm{im} = \omega_s G_\mathrm{stat} + \frac{\omega_{sl} R_f'}{D_f}$$

取相电压基准 $\dot{U}_1 = V_\mathrm{eff} + j0$，由定子端电压方程 $\dot{U}_1 = [(R_1 + j\omega_s L_{\sigma 1})(Y_\mathrm{re}+jY_\mathrm{im}) + j\omega_s]\dot{\Psi}_m = (Z_\mathrm{re} + jZ_\mathrm{im})\dot{\Psi}_m$，显式展开为：

$$Z_\mathrm{re} = R_1 Y_\mathrm{re} - \omega_s L_{\sigma 1} Y_\mathrm{im}, \qquad Z_\mathrm{im} = R_1 Y_\mathrm{im} + \omega_s L_{\sigma 1} Y_\mathrm{re} + \omega_s$$

**全局非奇异性定理**：对任意 $R_1 > 0$、$L_m > 0$、$L_{\sigma 1} \ge 0$、$\omega_s \ge 0$ 与 $v \in \mathbb{R}$，必有 $Z_\mathrm{sq} = Z_\mathrm{re}^2 + Z_\mathrm{im}^2 > 0$。证明：若 $Y_\mathrm{im} \ge 0$，则 $\omega_s > 0$ 时 $Z_\mathrm{im} \ge \omega_s > 0$，$\omega_s = 0$ 时 $Z_\mathrm{re} = R_1 Y_\mathrm{re} > 0$；若 $Y_\mathrm{im} < 0$，则 $Z_\mathrm{re} \ge R_1 Y_\mathrm{re} > 0$。故实部/虚部闭式解在全象限处处 $C^\infty$ 光滑无奇异：

$$\psi_\mathrm{re} = \frac{V_\mathrm{eff} Z_\mathrm{re}}{Z_\mathrm{sq}}, \quad \psi_\mathrm{im} = -\frac{V_\mathrm{eff} Z_\mathrm{im}}{Z_\mathrm{sq}}, \quad i_{1,\mathrm{re}} = Y_\mathrm{re}\psi_\mathrm{re} - Y_\mathrm{im}\psi_\mathrm{im}, \quad i_{1,\mathrm{im}} = Y_\mathrm{re}\psi_\mathrm{im} + Y_\mathrm{im}\psi_\mathrm{re}$$

电磁推力、压升与各分项功率表达式如下：

$$F_\mathrm{em} = m_\mathrm{ph}\frac{\pi}{\tau}\frac{R_f'\,\omega_{sl}\,|\dot{\Psi}_m|^2}{D_f}, \qquad \Delta p_\mathrm{em} = \frac{F_\mathrm{em}}{A_f}, \qquad B_m = \frac{|\dot{\Psi}_m|}{\sqrt{2} N_1 k_w D_m \tau}$$

$$P_\mathrm{in} = m_\mathrm{ph} V_\mathrm{eff} i_{1,\mathrm{re}} \equiv \underbrace{m_\mathrm{ph}|\dot{I}_1|^2 R_1}_{P_{\mathrm{Cu}1}} + \underbrace{m_\mathrm{ph}\omega_s^2|\dot{\Psi}_m|^2 G_c}_{P_\mathrm{iron}} + \underbrace{m_\mathrm{ph}\omega_s^2|\dot{\Psi}_m|^2\left(\frac{1}{R_{w,\mathrm{in}}'}+\frac{1}{R_{w,\mathrm{out}}'}\right)}_{P_{j,\mathrm{wall}}} + \underbrace{m_\mathrm{ph}\omega_{sl}^2|\dot{\Psi}_m|^2\frac{R_f'}{D_f}}_{P_{j,\mathrm{Na}}} + \underbrace{F_\mathrm{em} v}_{P_\mathrm{em,mech}}$$

同时实时计算 Araseki et al. (2004) `[12]` 滑差磁雷诺数 $R_{m,s} = \frac{\mu_0 \sigma_\mathrm{Na} |\omega_{sl}| \tau^2}{\pi^2}\frac{\delta_\mathrm{Na}}{g_e}$（稳定性判据 $R_{m,s} < 1$）与电磁集肤深度 $\delta_s = \sqrt{\frac{2}{\mu_0 \sigma_\mathrm{Na} \max(|\omega_{sl}|, 10^{-6})}}$。

### 2.4 水力压降、动量方程与双向控制体防奇异设计

沿程摩阻参考 SFR 电磁泵水力压降扣除方法 `[13]` 并复用库内 $C^1$ 平滑关联式 `WeishachSmooth`，结合正则化雷诺数 $Re = \sqrt{(\dot{m}_\mathrm{single} D_h / (A_f \mu))^2 + 1}$ 与光滑绝对流速 $v_{\mathrm{abs,sm}} = Re\,\mu/(\rho D_h)$：

$$\Delta p_\mathrm{fric} = \left(C_{F,\mathrm{fric}} f_D \frac{L_\mathrm{hyd}}{D_h} + K_\mathrm{local}\right)\cdot \frac{1}{2}\rho v\,v_{\mathrm{abs,sm}}$$

当 $Re \le 2000$ 时 $f_D = 64/Re$，与 $v_{\mathrm{abs,sm}}$ 中的 $Re$ 及 $\rho$ 精确解析消去，严格还原层流 Hagen-Poiseuille 解析斜率 $32\mu L_\mathrm{hyd} v/D_h^2$，过零处光滑可导且自动随倒流反号。动量方程提供 `SteadyState`（默认）与 `DynamicFreeInitial` 两种模式；阶段 2B 为精确刻画主环路串联管段处于 `SteadyState` 动量时的全回路流道惰转惯性，新增向后兼容流体惯量参数 **`L_inertia`（默认 `= L_hyd`）**，使 `DynamicFreeInitial` 动量方程写为 $\frac{L_\mathrm{inertia}}{n_\mathrm{parallel}A_f}\frac{\mathrm{d}\dot{m}}{\mathrm{d}t} = (p_a - p_b) + \Delta p_\mathrm{em} - \Delta p_\mathrm{fric} - \rho g h_{ab}$，而沿程摩阻 $\Delta p_\mathrm{fric}$、局部阻力与电磁压升仍严格保持使用 `L_hyd` 与原有公式不变（保证既有单泵测试 100% 零变化）。在 `PrimaryLoop.v3` 闭环实装中，设 `L_hyd = 1.26 m`、`L_inertia = 13.8131 m`，精确映射全回路总流体惯量 $I_\mathrm{loop,total} = 338.22\ \mathrm{m}^{-1}$（较单泵自身惯性 $30.85\ \mathrm{m}^{-1}$ 提升 `10.96×`），既物理切开多通道代数环又还原真实回路水力惯性；同时支持基于一阶供电电压衰减时间常数 $\tau_\mathrm{coastdown}$ 的失电惰转包络建模 `[11][14]`。

控制体热工方程与 `pipe_upwind` 保持严格一致：根据 `Medium.ThermoStates` 自动分支（`Sodium` 以 $h_\mathrm{cell}$ 为主状态，绝不对非状态 $T_\mathrm{cell}$ 或 $IE$ 求导，规避 Sysplorer `Error 100`）；流道质量采用准稳态连续性（`port_a.m_flow + port_b.m_flow = 0`），避免动态动量串联时触发 `6180` 高指数求导；焦耳热与摩阻耗散以正热源项 $Q_{\to\mathrm{Na}} = n_\mathrm{parallel}[P_{j,\mathrm{Na}} + f_{w\to\mathrm{Na}} P_{j,\mathrm{wall}} + |\Delta p_\mathrm{fric} Q_\mathrm{single}|]$ 注入有限体积 $V_p > 0$，配合 `semiLinear`/`inStream` 确保零流与倒流加热绝无除零奇异。需注意，温升率诊断量 `dT_dt` 在默认动态能量模式（`energyDynamics = FixedInitial / DynamicFreeInitial / SteadyStateInitial`）下由主状态导数精确换算；若人为切换为稳态能量模式 `energyDynamics = SteadyState`，方程不含能量状态时间导数，故 `dT_dt` 恒输出 `0.0`（此时不触发变入口温下的温升率告警，默认模式不受影响）。

---

## 3. 参数事实溯源、真实钠堆实机对标与三工况配置表

### 3.1 基准单泵参数事实分级与来源清单（`HouBin2018_Single`）

严格遵循学位论文“**有文献出处给原值与出处、未公布内部结构如实标注‘模型取值，文献未给出’并附公开实机区间佐证**”的学术规范，将默认参数分为三类：
- **A 类 `[设计基准原值]`**：直接来自本课题目标钠冷快堆总体方案侯斌等 (2018) `[1]` 表 5 与系统热工边界尹凯等 (2024) `[2]` 表 1；
- **B 类 `[权威标准/物性原值]`**：直接来自国际手册、标准库规范与已发表同行评议实测拟合；
- **C 类 `[模型取值，文献未给出]`**：由于侯斌 (2018) `[1]` 未公开电磁泵内部铁芯、槽数、匝数与泵沟壁厚图纸，按 ANL `SAS4A/SASSYS-1` 同源理念 `[11]`（缺乏详细图纸时由额定工况反演等效电路参数），结合公开钠冷快堆实机文献（详见 §3.2 横向对标）给定并严格反演标定至 `[1]` 表 5 额定指标。

| 参数符号 | 物理含义 | 取值 | 单位 | 事实分级 | 出处核验与工程依据 |
|---|---|---|---|---|---|
| `nParallel` | 并联泵台数 | `1` | — | A 类 `[设计基准原值]` | 侯斌 `[1]` 表 5 单台性能标定（回路总台数见 §1） |
| `p_max_allow` | 泵沟最大允许压力 | `0.5` | $\mathrm{MPa}$ | A 类 `[设计基准原值]` | 侯斌 `[1]` 表 5：介质 500 ℃ 时泵沟最大允许压力 0.5 MPa |
| `dT_dt_max_allow` | 允许升温速率限值 | `0.25` | $\mathrm{K/s}$ | A 类 `[设计基准原值]` | 侯斌 `[1]` 表 5：15 ℃/min 换算为 $0.25\ \mathrm{K/s}$ |
| 标定目标 `Q_nom`, `dp_nom`, `eta_min` | 额定流量、扬程、效率 | `452 m³/h`, `0.25 MPa`, `>30%` | — | A 类 `[设计基准原值]` | 侯斌 `[1]` 表 5（420 ℃，按 `Sodium.mo` 密度折算 $107.4345\ \mathrm{kg/s}$） |
| 液钠电导率 $\sigma_\mathrm{Na}(T)$ | 变物性钠电导率 | Eq. (3.14) | $\mathrm{S/m}$ | B 类 `[权威标准/物性原值]` | `IAEA-THPH (2008)` `[3]` Sec. 3.4.2.2, p. 85, Table 3.14 |
| 316L 电阻率 $\rho_w(T)$ | 变物性泵沟壁电阻率 | Table 3 | $\Omega\cdot\mathrm{m}$ | B 类 `[权威标准/物性原值]` | Pichler et al. (2020) `[4]` NIST SRM 1155a（500–1250 K） |
| `m_ph` | 定子相数 | `3` | — | B 类 `[权威标准/物性原值]` | 标准三相交流行波供电，与 `[11][14][15][16][17]` 一致 |
| `V_nom`, `f_nom` | 额定相电压 RMS / 频率 | `220.00` / `50.0` | $\mathrm{V}$ / $\mathrm{Hz}$ | B 类 `[权威标准/物性原值]` | 工业三相 380 V/50 Hz 配电相电压（对比 PFBR `[16]` 为 360 V L-L / 50 Hz） |
| `eps_rough` | 壁面绝对粗糙度 | `2.5e-5` | $\mathrm{m}$ | B 类 `[权威标准/物性原值]` | 沿用 Modelica 标准库 MSL 4.0.0 不锈钢管默认值 |
| `L_f_p` | 次级液钠漏电感 | `0.0` | $\mathrm{H}$ | B 类 `[权威标准/物性原值]` | 薄层液态金属感应近似 `[5][10]`（$\delta_\mathrm{Na}/\delta_s=0.348<1$） |
| `p`, `tau` | 极对数 / 极距 | `4` / `0.120` | — / $\mathrm{m}$ | C 类 `[模型取值，文献未给出]` | $L_\mathrm{active}=2p\tau=0.960\ \mathrm{m}$，$v_s=12.0\ \mathrm{m/s}$ @ 50 Hz；对标实机见 §3.2 |
| `D_m`, `delta_Na` | 通道平均直径 / 钠隙厚 | `0.250` / `0.020` | $\mathrm{m}$ | C 类 `[模型取值，文献未给出]` | $A_f=0.015708\ \mathrm{m^2}$，$D_h=40\ \mathrm{mm}$；对标 `[14][16]` 介于 10.5–68 mm |
| `delta_w_in`, `delta_w_out` | 内/外 316L 泵沟壁厚 | `0.0020`, `0.0020` | $\mathrm{m}$ | C 类 `[模型取值，文献未给出]` | 环向应力 @0.5 MPa 仅 `36.8 MPa`（316L 许用充足）；对标 `[17]` 1.65 mm |
| `delta_ins` | 外壁隔热/绝缘气隙 | `0.0030` | $\mathrm{m}$ | C 类 `[模型取值，文献未给出]` | 空气自然冷却高温隔热间隙 `[6][15]`（对标 `[17]` 0.5 mm 绝缘 + 装配间隙） |
| `L_hyd`, `K_local` | 等效水力摩阻长 / 局部阻力 | `1.26` / `1.5` | $\mathrm{m}$ / — | C 类 `[模型取值，文献未给出]` | 含进出口集管与支撑肋（$L_\mathrm{active}+0.30\ \mathrm{m}$）；对齐表 5 净压升 |
| `L_inertia` | 等效流体动量惯性长度 | `= L_hyd` *(默认)* | $\mathrm{m}$ | C 类 `[向后兼容折算接口]` | 仅进入 `DynamicFreeInitial` 惯性项、不改变摩擦与压升；`PrimaryLoop.v3` 设 `13.8131 m` 映射全回路总惯量 $I_\mathrm{loop,total} = 338.22\ \mathrm{m}^{-1}$ |
| `k_carter`, `k_end` | 卡特系数 / 端部效应因子 | `1.12` / `0.86` | — | C 类 `[模型取值，文献未给出]` | `[5][8][18]`；`[17]` 实测/计算端部效应推力损失约 10%（对应 `0.90`） |
| `N1`, `k_w` | 每相串联匝数 / 绕组系数 | `76.0` / `0.919` | — | C 类 `[模型取值，文献未给出]` | 按 $q=2$ 每极每相槽数、$y/\tau=4/5$ 得 $k_d k_p = 0.9659\times 0.9511 = 0.9187$ |
| `R_1`, `L_sigma1`, `R_c` | 热态相电阻 / 漏感 / 铁损 | `0.060` $\Omega$ / `0.40` mH / `90.0` $\Omega$ | — | C 类 `[模型取值，文献未给出]` | 按 PFBR `[16]` 铜线截面 $2.8\times 14.2=39.76\ \mathrm{mm^2}$ 及 IEC 60028 200 ℃ 铜阻校核得 $R_1\approx 0.0636\ \Omega$ |
| `f_wall_to_Na` | 壁面涡流热入钠份额 | `0.5` | — | C 类 `[模型取值，文献未给出]` | 近似内壁入钠、外壁空冷分流（与 `[11]` 参数 `f_OD` 与 `[19]` 入钠论述一致） |

> **派生电路参数核对（$420\ ^\circ\mathrm{C}$）**：$L_m = 2.9037\ \mathrm{mH}$（$X_m = 0.9122\ \Omega$），$X_1 = 0.1257\ \Omega$，$R_f' = 0.6053\ \Omega$，$R_{w,\mathrm{in}}' = 22.924\ \Omega$，$R_{w,\mathrm{out}}' = 27.348\ \Omega$。
>
> **学位论文写作衔接建议**：将本模型写入学位论文第 2/3 章时，表 5 指标（流量、扬程、温度、0.5 MPa、15 ℃/min、>30%）与钠/316L 电导率按 **A/B 类**直接引用 `[1][3][4]`；内部电磁与几何参数（`p`、`tau`、`D_m`、`delta_Na`、`N1`、`k_w`、`R_1` 等）必须按论文规范标注为“**模型取值，文献未给出**”，并引用下节真实钠冷快堆实机文献区间佐证合理性。

### 3.2 与公开真实钠冷快堆 ALIP 实机文献横向对标（事实区间校验）

为验证上述 C 类未公开内部参数均符合真实钠冷快堆工程规律、绝非任意凑数，表 3-2 汇总了 6 项经核验的真实钠冷快堆 / 核级钠回路 ALIP 公开设计及试验数据与本模型默认值的逐项对照：

| 对标指标 | PFBR SSFDC<br>Sharma et al. (2011) `[16]` Table 1 | PGSFR 实验回路<br>Kwak & Kim (2020) `[17]` Table 2 | JAEA JSFR 模块<br>Aizawa et al. (2011) `[14]` Table 3 | ETEC 大型钠泵<br>O'Grady et al. (2021) `[11]` Table 3 | ASTRID 主泵<br>Suzuki et al. (2017) `[19]` Tables 1–2 | 国内试验样机<br>石建业等 (2026) `[6]` Table 1 | **本模型默认** (`HouBin2018_Single`) |
|---|---|---|---|---|---|---|---|
| 额定流量 / 压升 | $170\ \mathrm{m^3/h}$ / $0.39\ \mathrm{MPa}$ | $6\ \mathrm{m^3/h}$ / $0.076\ \mathrm{MPa}$ | $126\ \mathrm{m^3/min}$/台 / $0.55\ \mathrm{MPa}$ | $1333\ \mathrm{kg/s}$ / $0.21\ \mathrm{MPa}$ | $1.98\ \mathrm{m^3/s}$ / $0.50\ \mathrm{MPa}$ | $1.6\ \mathrm{m^3/h}$ / $0.052\ \mathrm{MPa}$ | **$452\ \mathrm{m^3/h}$ / $0.25\ \mathrm{MPa}$** |
| 频率 / 电压 | $50\ \mathrm{Hz}$ / $360\ \mathrm{V}$(线) | — / $30\ \mathrm{V}$ | $27.7\ \mathrm{Hz}$ / $1230\ \mathrm{V}$(相) | $12\ \mathrm{Hz}$ / $510\ \mathrm{V}$(相) | $18.3\ \mathrm{Hz}$ / $1780\ \mathrm{V}$ | $50\ \mathrm{Hz}$ / $75\ \mathrm{V}$ | **$50\ \mathrm{Hz}$ / $220\ \mathrm{V}$(相)** |
| 极对数 $p$ / 极距 $\tau$ | $3$ / — | $2$ / $97.4\ \mathrm{mm}$ | $16$ / $312\ \mathrm{mm}$ | — | $8$ / — | $1.5$ / $117.6\ \mathrm{mm}$ | **$4$ / $120\ \mathrm{mm}$** |
| 钠隙厚 $\delta_\mathrm{Na}$ | $10.5\ \mathrm{mm}$ | $3.15\ \mathrm{mm}$ | $68\ \mathrm{mm}$ | — | $65\ \mathrm{mm}$ | $2.5\ \mathrm{mm}$ | **$20\ \mathrm{mm}$** |
| 泵沟壁材 / 壁厚 | SS 316L / — | $1.65 / 1.65\ \mathrm{mm}$ | — | — | SS 316 | 316 不锈钢 | **SS 316L / $2.0 / 2.0\ \mathrm{mm}$** |
| 钠流速 $v$ / 滑差 $s$ | — / $0.42$ | $7.15\ \mathrm{m/s}$ / $0.388$ | $15.1\ \mathrm{m/s}$ / — | — / $0.21$（Case B $0.42$） | — | — | **$7.99\ \mathrm{m/s}$ / $0.334$** |
| 磁密 $B_m$ / $R_{m,s}$ | 齿磁密 $0.61\ \mathrm{T}$ | — | 气隙 $\sim 0.15\ \mathrm{T}$ / $0.99$ | — | — | — | **$0.201\ \mathrm{T}$ / $0.585$** |
| 效率 $\eta$ / $\cos\varphi$ | $18\%\text{–}19.3\%$ / $0.48\text{–}0.50$ | — / $0.441$ | $>40\%$（160 m³/min 原型） | $43\%$（Case B $28\%$） | $36\%\text{–}40\%$ | — | **$40.44\%$ / $0.495$** |

> 注：由表可见，本模型默认参数在极距、钠隙、壁厚、流速、滑差、气隙磁密、滑差磁雷诺数、效率与功率因数全部 9 个无量纲/关键设计维度上，均精确落入公开钠冷快堆实机/试验 ALIP 的真实工程区间内。

### 3.3 三组系统工程配置匹配与缩放表

针对本课题的三个目标应用场景（基准单泵、一回路 `PrimaryLoop.v3`〔原 `v4` 升级版，含 0.25 MPa 名义扬程缩放与 99.96 kPa 真实 5 通道立式闭合实装配置 2c/B3〕、二回路 `SecondLoop_v1` 2 泵及 4 台一体化 IHX 集成泵），给出经校验的精确参数匹配方案（相电压 $V_\mathrm{ph}$ 保留 2 位小数以保证低压差工况正向代入偏差 $< 0.05\%$）：

| 配置编号与场景 | `nParallel` | 总流量 / 单泵流量 | 温度 ($^\circ\mathrm{C}$) | `D_m` (m) | $f$ (Hz) / $V_\mathrm{ph}$ (V) | 净压升 $\Delta p_\mathrm{net}$ (kPa) | 流速 $v$ (m/s) / 滑差 $s$ | 效率 $\eta$ (%) | $B_m$ (T) / $R_{m,s}$ | 泵组总电耗 $P_\mathrm{in,tot}$ (kW) |
|---|---|---|---|---|---|---|---|---|---|---|
| **1. `HouBin2018_Single`**（基准单泵） | 1 | 107.4 / 107.4 kg/s ($452.0\ \mathrm{m^3/h}$) | 420 | 0.250 | 50 / 220.00 | **250.02** | 7.99 / 0.334 | **40.44** | 0.201 / 0.585 | 77.62 |
| **2a. `PrimaryLoop.v3`**（同泵变频 60 Hz，0.25 MPa 参考） | 2 | 280.6 / 140.3 kg/s ($593.2\ \mathrm{m^3/h}$) | 440 | 0.250 | 60 / 288.61 | **250.00** | 10.49 / 0.272 | **38.38** | 0.221 / 0.548 | 214.64 |
| **2b. `PrimaryLoop.v3`**（扩径 50 Hz，0.25 MPa 参考） | 2 | 280.6 / 140.3 kg/s ($593.2\ \mathrm{m^3/h}$) | 440 | **0.325** | 50 / 284.68 | **250.00** | 8.07 / 0.328 | **41.34** | 0.207 / 0.550 | 199.26 |
| **2c. `PrimaryLoop.v3`（阶段 2B 最终实装・配置 B3，`L_inertia=13.8131 m`）** | **2** | **280.58 / 140.29 kg/s** | **442.3** | **0.325** | **50 / 205.90** | **99.96** | **8.12 / 0.323** | **32.27** | **0.150 / 0.543** | **102.8** *(入钠热 **50.37 kW**)* |
| **3a. `SecondLoop_v1`**（2 泵扩径 50 Hz） | 2 | 308.4 / 154.2 kg/s ($650.3\ \mathrm{m^3/h}$) | 430 | **0.360** | 50 / 305.04 | **250.00** | 7.99 / 0.334 | **41.71** | 0.203 / 0.574 | 216.56 |
| **3b. `SecondLoop_v1`**（4 集成泵同几何 40 Hz） | 4 | 308.4 / 77.1 kg/s ($325.2\ \mathrm{m^3/h}$) | 430 | 0.250 | 40 / 173.98 | **250.00** | 5.75 / 0.401 | **39.27** | 0.198 / 0.550 | 230.04 |
| **3c. `SecondLoop_v1`**（4 集成泵紧凑 50 Hz） | 4 | 308.4 / 77.1 kg/s ($325.2\ \mathrm{m^3/h}$) | 430 | **0.185** | 50 / 167.87 | **250.00** | 7.77 / 0.352 | **38.40** | 0.197 / 0.605 | 235.25 |

> **工程实装定论（2026-12-22 阶段 2B 方案 B 定稿）**：随着一回路堆芯升级为平铺可见真实 CEFR 61 棒绕丝 5 通道（方案 B：`4 CoreChannel + 旁流` + 稳态初值预对齐，`CTS_Cell` + `OrificeQuadratic` 总摩擦/节流压降 `89.6 kPa`）并叠加 IHX 壳侧与热冷段摩擦阻力、同时完成全回路真实立式高程闭合（堆芯 `-2.55 m` / 热段 `-4.45 m` / 立式 IHX 壳侧 `+4.65 m` / 主泵 `0.0 m` / 冷段 `+2.35 m`，总和 `0.000 m`），冷热中心高差增至 **`3.925 m`**、自然循环热浮升头显著增强，使双联主泵额定净压升较阶段 2 首版（`100.653 kPa`）相应降低 **`0.70 kPa`** 至 **`99.957 kPa`**。在此真实回路阻力下，采用扩径 50 Hz **配置 2c（B3：`D_m=0.325 m, V_nom=205.90 V, L_hyd=1.26 m, L_inertia=13.8131 m`）** 无需人为附加虚构阻力即可满足全部设计判据（$\eta = 32.27\% > 30\%$、$p_\mathrm{max}=242.18\ \mathrm{kPa} < 500\ \mathrm{kPa}$、$R_{m,s}=0.543 < 1$），并已于 `PrimaryLoop.v3` 方案 B 3600 s 联跑验收通过（墙钟耗时 `10.59 min`，提速 `28.2%`）。

---

## 4. Sysplorer 2026b 实机编译检查与 6 项仿真验证

验证环境为 MWORKS / Sysplorer 2026b（内核版本 `26.6.1.2855`），DASSL 变步长求解器（`Tolerance = 1e-6`，双精度结果存储），全部数值经官方 `OpenResult` + `GetVarValueAt` / `GetVarValues` 提取，无 `6180` 与 `Error 100`。

### 4.1 `CheckModel` 与 6 项仿真验证总表

| 序号 | 测试模型名称（`SFR_Stirling.Fluid.Machines.Tests.*`） | `CheckModel` | 仿真耗时 (s) | 核心实测结果与守恒精度 | 验收结论 |
|---|---|---|---|---|---|
| 0 | `ElectromagneticPump_ALIP`（核心组件） | 0 错 (0.09 s) | — | 端口坐标与 `Pump_SimpleMassFlow` 严格一致 | **通过** |
| 1 | `Test_ALIP_RatedPoint`（420 ℃ 额定工况） | 0 错 (0.17 s) | 1.81 | $\Delta p_\mathrm{net}=249.86\ \mathrm{kPa}$（偏差 $-0.055\%$），$\eta=40.44\%$，$R_{m,s}=0.585$，$\delta_\mathrm{Na}/\delta_s=0.348$，$B_m=0.201\ \mathrm{T}$，$P_\mathrm{in}=77.59\ \mathrm{kW}$，泵温升 $+0.210\ \mathrm{K}$，$P_\mathrm{err,rel}=9.38\times 10^{-17}$，$Q_\mathrm{err}=0$ | **通过** |
| 2 | `Test_ALIP_QH_Curve`（全象限特性扫描） | 0 错 (0.19 s) | 1.85 | 流速 $-5.0\to 15.6\ \mathrm{m/s}$ 全程单调光滑：倒流 $-5\ \mathrm{m/s}$ 时 $\Delta p_\mathrm{net}=+1079.6\ \mathrm{kPa}$；近堵转 $0\ \mathrm{m/s}$ 时 $+812.2\ \mathrm{kPa}$；同步 $12\ \mathrm{m/s}$ 时 $\Delta p_\mathrm{em}\approx 0$；超同步 $15.6\ \mathrm{m/s}$ 时发电制动 $\Delta p_\mathrm{net}=-521.2\ \mathrm{kPa}$、$P_\mathrm{in}=-37.35\ \mathrm{kW}$；全时程 $\max P_\mathrm{err,rel}=4.57\times 10^{-15}$ | **通过** |
| 3 | `Test_ALIP_VFD_Control`（VVVF 变频调压） | 0 错 (0.18 s) | 1.84 | 开启动态动量与外阻 $2327\ \mathrm{Pa\cdot s/kg}$：$50\ \mathrm{Hz}/220\ \mathrm{V}$ 稳态 $107.42\ \mathrm{kg/s}$、$249.96\ \mathrm{kPa}$、$\eta=40.44\%$；恒 $V/f$ 降至 $30\ \mathrm{Hz}/132\ \mathrm{V}$ 后 $B_m$ 恒定 $0.2009\ \mathrm{T}$，流量 $66.03\ \mathrm{kg/s}$、$\eta=37.41\%$；升压至 $160\ \mathrm{V}$ 后流量精准回升至 $73.45\ \mathrm{kg/s}$、$170.93\ \mathrm{kPa}$ | **通过** |
| 4 | `Test_ALIP_HighTemp`（420 / 500 / 550 ℃ 对比） | 0 错 (0.33 s) | 2.15 | 定流量 $107.43\ \mathrm{kg/s}$ 下：420 ℃ $\Delta p_\mathrm{net}=249.86\ \mathrm{kPa}$ ($\eta=40.44\%$)，500 ℃ 降至 $194.84\ \mathrm{kPa}$ ($77.98\%$，$\eta=37.45\%$)，550 ℃ 降至 $166.12\ \mathrm{kPa}$ ($66.48\%$，$\eta=35.32\% > 30\%$)，准确复现高温钠电导率下降引起的扬程衰减规律 | **通过** |
| 5 | `Test_ALIP_Coastdown_Reversal`（断电惰转倒流） | 0 错 (0.17 s) | 1.80 | $t=15\ \mathrm{s}$ 断电（$\tau=5\ \mathrm{s}$），$V_\mathrm{eff}$ 与 $\Delta p_\mathrm{em}$ 指数衰减至 $0.012\ \mathrm{Pa}$，流量自 $+106.85\ \mathrm{kg/s}$ 无奇异平滑过零，在 $+5\ \mathrm{kPa}$ 反向压差下平稳建立 $-2.138\ \mathrm{kg/s}$ 倒流；出口 $450\ ^\circ\mathrm{C}$ 热钠经 `semiLinear` 倒灌使泵内温度平滑升至 $449.79\ ^\circ\mathrm{C}$ | **通过** |
| 6 | `Test_ALIP_ClosedLoop_Sodium`（变物性钠闭环） | 0 错 (0.23 s) | 9.28 | 2 台扩径 ALIP（`DynamicFreeInitial`）+ 2 段 10 节点 `pipe_upwind`（`SteadyState`）+ `ExpansionTank` + $10\ \mathrm{MW}$ 加热/冷却：$50\ \mathrm{Hz}$ 稳态 $278.89\ \mathrm{kg/s}$、$250.50\ \mathrm{kPa}$、$\eta=41.25\%$；$60\text{–}90\ \mathrm{s}$ 降频至 $35\ \mathrm{Hz}$ 后平稳至 $199.22\ \mathrm{kg/s}$、$\eta=40.52\%$，加热段温升由 $26.56\ \mathrm{K}$ 升至 $37.31\ \mathrm{K}$；电功率残差 $\le 2.19\times 10^{-16}$，控制方程代数闭合残差（质量 `0.0 kg/s`、能量 $\le 1.90\times 10^{-7}\ \mathrm{W}$） | **通过** |

> **守恒残差物理口径说明**：上述诊断量中，`P_balance_err` 检验独立计算的输入相量有功功率 $m_\mathrm{ph} V_\mathrm{eff} i_{1,\mathrm{re}}$ 与五项分路损耗及电磁机械推力功之和的恒等性，属**非平凡物理守恒校验**（全象限相对误差 $\le 4.57\times 10^{-15}$）；而组件内部 `Q_energy_err` 与闭环 `m_loop_err`、`Q_loop_err` 反映控制体守恒方程及端口连接器流平衡在求解器迭代后的**代数闭合精度与双精度浮点舍入误差**（其中 ALIP 采用准稳态连续性 `port_a.m_flow + port_b.m_flow = 0` 以切断变密度二阶求导防 `6180`，在变温瞬态下忽略微小泵容积热膨胀质量项 $V_p\dot{\rho}_\mathrm{cell}$，其量级仅 $\sim 10^{-3}\ \mathrm{kg}$，对系统热工水力无影响）。

### 4.2 额定工况损耗分配与高温变物性定量明细

1. **额定点能量分项闭合（`Test_ALIP_RatedPoint`，420 ℃，$t=20\ \mathrm{s}$）**：
   - 输入有功电功率 $P_\mathrm{in} = 77.589\ \mathrm{kW}$（无功 $136.30\ \mathrm{kVAr}$，相电流 $237.63\ \mathrm{A}$，$\cos\varphi = 0.4947$）；
   - 定子铜损 $P_{\mathrm{Cu}1} = 10.165\ \mathrm{kW}$（$13.10\%$，排向空冷）；定子铁损 $P_\mathrm{iron} = 1.166\ \mathrm{kW}$（$1.50\%$，排向空冷）；
   - 316L 泵沟壁涡流热 $P_{j,\mathrm{wall}} = 8.412\ \mathrm{kW}$（$10.84\%$，默认 $50\%$ 入钠）；液态钠次级焦耳热 $P_{j,\mathrm{Na}} = 19.313\ \mathrm{kW}$（$24.89\%$，全额入钠）；
   - 电磁机械功率 $P_\mathrm{em,mech} = 38.533\ \mathrm{kW}$（其中水力摩阻耗散 $7.160\ \mathrm{kW}$ 回馈液钠，有效净水力输出 $P_\mathrm{hyd} = 31.373\ \mathrm{kW}$，总效率 $\eta = 40.44\%$）；
   - 注入液钠总热功率 $Q_{\to\mathrm{Na}} = 30.679\ \mathrm{kW}$，对应额定钠流量温升仅 $+0.210\ \mathrm{K}$，最高通道压 $0.35\ \mathrm{MPa}$（相对 $0.5\ \mathrm{MPa}$ 限值留有 $0.15\ \mathrm{MPa}$ 安全裕度）。

2. **高温变物性对比明细（`Test_ALIP_HighTemp`，$t=20\ \mathrm{s}$）**：

| 入口钠温 ($^\circ\mathrm{C}$) | $\rho_\mathrm{Na}$ ($\mathrm{kg/m^3}$) | $\sigma_\mathrm{Na}$ ($\mathrm{MS/m}$) | $\sigma_w$ ($\mathrm{MS/m}$) | 流速 $v$ ($\mathrm{m/s}$) | 滑差 $s$ | 净压升 $\Delta p_\mathrm{net}$ ($\mathrm{kPa}$) | 压升保持率 | 效率 $\eta$ (%) | $R_{m,s}$ | 输入功率 $P_\mathrm{in}$ ($\mathrm{kW}$) |
|---|---|---|---|---|---|---|---|---|---|---|
| 420 | 855.63 | 4.598 | 0.9525 | 7.994 | 0.3339 | 249.86 | 100.0% | 40.44 | 0.5848 | 77.59 |
| 500 | 839.25 | 3.901 | 0.9235 | 8.150 | 0.3209 | 194.84 | 77.98% | 37.45 | 0.4768 | 66.59 |
| 550 | 829.47 | 3.538 | 0.9077 | 8.246 | 0.3129 | 166.12 | 66.48% | 35.32 | 0.4216 | 60.92 |

### 4.3 Sysplorer 实测特性与瞬态验证曲线

下图由上述 4 项动态/扫频实测结果（`Test_ALIP_QH_Curve`、`Test_ALIP_VFD_Control`、`Test_ALIP_Coastdown_Reversal`、`Test_ALIP_ClosedLoop_Sodium`）直接绘制，直观展示全象限特性、VVVF 动态响应、断电惰转过零倒流及全变物性闭环降载表现：

![ALIP 电磁泵特性与瞬态验证曲线](./ALIP特性与瞬态验证曲线.png)

### 4.4 `PrimaryLoop.v3` 阶段 2B（方案 B 平铺 5 通道 + 稳态初值对齐）全回路实装验收（`0 → 3600 s` 无 PID 长时自稳）

2026-12-22 阶段 2B 将双联 `ElectromagneticPump_ALIP`（采用 §3.3 配置 **2c / B3**：`nParallel=2, D_m=0.325 m, V_pump_nom=205.90 V, f_nom=50 Hz, L_hyd=1.26 m, L_inertia=13.8131 m, height_ab=0.0, includeJouleHeating=true, includeFrictionHeating=true, momentumDynamics=DynamicFreeInitial`）接入升级至**方案 B 平铺可见 5 通道与全回路稳态初值预对齐版**的全变物性一回路 `Structure.PrimaryLoop.v3`（`Sodium_IAEA` + 平铺 4 燃料 `CoreChannel` 与第 5 旁流 + 唯一全局 7 项独立反馈 `PointKineticsFastU235(useLocalReactivitySum=true)` + 立式迎风 `IHX` `height_ab_shell=+4.65 m, allowFlowReversal=true` + 全回路真实立式高程闭合 `-2.55 / -4.45 / +4.65 / 0 / +2.35 = 0.000 m`），在 Sysplorer 2026b 中完成 `0 → 3600 s` 无 PID 长时自稳仿真（墙钟耗时 `10.59 min`，较未预对齐前提速 `28.2%`），实测关键工作点如下：

| 实装验收指标（`PrimaryLoop.v3` 方案 B, $t=3600\ \mathrm{s}$） | 实测值 | 判据与物理闭合校验 |
|---|---|---|
| 泵组总质量流量 `pump1.m_flow` | **`280.582 kg/s`** | 精准对齐尹凯 `[2]` 额定流量 `280.6 kg/s`（`-0.006%`） |
| 泵净压升 `pump1.dp_net` | **`99.957 kPa`** | 因 IHX 真实立式高程闭合使冷热中心高差增至 **`3.925 m`**、自然循环热浮升头显著增强，泵净压升较首版（`100.653 kPa`）降低 **`0.70 kPa`** |
| 泵组总效率 `pump1.eta` | **`32.27%`** | 满足侯斌 `[1]` 表 5 效率 **`> 30%`** 要求 |
| 泵沟吸入口 → 排出口绝对压力 | **`142.22 → 242.18 kPa`** | 位于低位 $z=2.35\ \mathrm{m}$ 叠加立式冷钠静压头，吸入正压防汽蚀裕度加大；最高压远低于 **`500 kPa`** 泵沟允许限值（裕度 `257.8 kPa`） |
| 泵注入液钠总热功率与冷段温升 | **`50.369 kW`**（`+0.14 K`，`442.19 → 442.33 ℃`） | IHX 稳态放热 `40.047834 MW` 减核功率 `39.997464 MW` 精确等于 **`50.369 kW`**，全回路热平衡完全闭合（IHX 残差 `0.00019 W`） |
| 全回路流体惯量映射配置 | `L_hyd = 1.26 m` / **`L_inertia = 13.8131 m`** | 映射全回路总惯量 $I_\mathrm{loop,total} = 338.22\ \mathrm{m}^{-1}$（为单泵自身惯性 `10.96×`），沿程摩阻与压升公式 100% 不变 |
| 全系统稳态自稳精度（`3000 → 3600 s`） | 核功率 `39.9975 MW`（漂移 **`-0.014 W`**），全节点温度漂移 **`≤ 1.24e-7 K`** | 零 `6180`、零 `Error 100`，`DynamicFreeInitial` 成功切开全回路多通道非线性代数环 |

---

## 5. 交付文件清单与使用建议

- **核心物理组件**：`E:\Modelica Code\MWORKS\SFR_Stirling\Fluid\Machines\ElectromagneticPump_ALIP.mo`（已在 `Fluid\Machines\package.order` 注册；阶段 2B 仅新增向后兼容流体惯量参数 `L_inertia = L_hyd`，沿程摩阻/电磁压升及既有 6 项单泵测试 100% 零变化）；
- **单元测试套件**：`E:\Modelica Code\MWORKS\SFR_Stirling\Fluid\Machines\Tests\`（含 `package.mo`、`package.order` 及上述 6 个独立 `.mo` 算例）；
- **系统级实装模型**：`E:\Modelica Code\MWORKS\SFR_Stirling\Structure\PrimaryLoop\v3.mo`（已通过 3600 s 无 PID 长时自稳验收）；
- **技术报告与高清图表**：`E:\Modelica Code\MWORKS\SFR_Stirling\建模文档\ALIP电磁泵建模与验证报告.md` 与 `./ALIP特性与瞬态验证曲线.png`。
- **后续系统总装接入建议**：
  1. 端口坐标与 `Pump_SimpleMassFlow` 完全对齐，一回路已于 `PrimaryLoop.v3` 完成实装，后续阶段 3 `Closed.v5` 二回路可按 §3.3 配置 **3a / 3b / 3c** 原位替换；
  2. 实证最优求解配置：保持并联支路 `pipe_upwind` 动量为 `SteadyState`、仅 ALIP 开启 `DynamicFreeInitial` 动量以物理切开多通道代数环并维持严格 Index-1；
  3. **高差参数符号提醒**：本组件遵循 Modelica 标准库（MSL）惯例定义 `height_ab = z_b - z_a`（`>0` 表示立式向上抽液、重力减小净压升），与同库 `pipe_upwind`（定义 `height_ab = z_a - z_b`，`>0` 表示向下流）**同名异号**，在带位差立式自然循环闭环接入时请务必按各自符号约定核对高差，切勿直接照搬正负号。

---

## 6. 参考文献

1. 侯斌, 吕田, 周科源, 等. 用于海上钻井平台的小型钠冷快堆核电源概念设计方案[J]. 原子能科学技术, 2018, 52(3): 494-501. DOI: 10.7538/yzk.2017.youxian.0337.
2. 尹凯, 段天英, 乔鹏瑞, 等. 小型钠冷快堆电源建模及安全特性研究[J]. 电子技术应用, 2024, 50(S1): 243-251. DOI: 10.16157/j.issn.0258-7998.2024.S1.044.
3. INTERNATIONAL ATOMIC ENERGY AGENCY. Thermophysical properties of materials for nuclear engineering: a tutorial and collection of data: IAEA-THPH[R]. Vienna: IAEA, 2008. ISBN 978-92-0-106508-7.（本地 PDF 版权页及 Sec. 3.4.2.2, p. 85, Eq. (3.14), Table 3.14, pp. 95–97 核验；**勘误说明**：非 `IAEA-TECDOC-1496`。）
4. PICHLER P, SIMONDS B J, SOWARDS J W, et al. Measurements of thermophysical properties of solid and liquid NIST SRM 316L stainless steel[J]. Journal of Materials Science, 2020, 55(9): 4081-4093. DOI: 10.1007/s10853-019-04261-6.
5. BAKER R S, TESSIER M J. Handbook of electromagnetic pump technology[M]. New York: Elsevier Science Publishing, 1987.
6. 石建业, 柯佳良, 张戈, 等. 环形线性感应电磁泵损耗功率模型及绕组等效热导率研究[J]. 原子能科学技术, 2026, 60(5): 1112-1122. DOI: 10.7538/yzk.2025.youxian.0506.
7. 白一帆, 阎鑫, 毕可明, 等. 考虑端部效应的平面线性感应电磁泵等效电路模型研究[J]. 原子能科学技术, 2024, 58(11): 2345-2354. DOI: 10.7538/yzk.2023.youxian.0883.
8. LO PINTO E, DEFRASNE P, REY F, et al. Performance evaluation of a high flow rate annular linear induction pump using a simple equivalent circuit model taking into account dynamic end effects[J]. Annals of Nuclear Energy, 2023, 194: 110121. DOI: 10.1016/j.anucene.2023.110121.
9. ZHANG Z, LIU H, SONG T, et al. One dimensional analytical model considering end effects for analysis of electromagnetic pressure characteristics of annular linear induction electromagnetic pump[J]. Annals of Nuclear Energy, 2022, 165: 108766. DOI: 10.1016/j.anucene.2021.108766.
10. MOMOZAKI Y. A model of annular linear induction pumps: ANL-16/20[R]. Argonne, IL: Argonne National Laboratory, 2016.
11. O'GRADY D J, KECKLER C, FANNING T H. Status of EM pump modeling capability for VTR: ANL-VTR-87 (Rev. 1)[R/OL]. Argonne, IL: Argonne National Laboratory, 2021. DOI: 10.2172/1841187.
12. ARASEKI H, KIRILLOV I R, PRESLITSKY G V, et al. Magnetohydrodynamic instability in annular linear induction pump: Part I. Experiment and numerical analysis[J]. Nuclear Engineering and Design, 2004, 227(1): 29-50. DOI: 10.1016/j.nucengdes.2003.07.001.
13. KIM H R, KWAK J S. MHD design analysis of an annular linear induction electromagnetic pump for SFR thermal hydraulic experimental loop[J]. Annals of Nuclear Energy, 2016, 92: 127-135. DOI: 10.1016/j.anucene.2016.01.035.
14. AIZAWA K, CHIKAZAWA Y, KOTAKE S, et al. Electromagnetic pumps for main cooling systems of commercialized sodium-cooled fast reactor[J]. Journal of Nuclear Science and Technology, 2011, 48(3): 344-352. DOI: 10.1080/18811248.2011.9711709.
15. NASHINE B K, RAO B P C. Design, in-sodium testing and performance evaluation of annular linear induction pump for a sodium cooled fast reactor[J]. Annals of Nuclear Energy, 2014, 73: 527-536. DOI: 10.1016/j.anucene.2014.07.026.
16. SHARMA P, SIVAKUMAR L S, PRASAD R R, et al. Design, development and testing of a large capacity annular linear induction pump[J]. Energy Procedia, 2011, 7: 622-629. DOI: 10.1016/j.egypro.2011.06.083.（Crossref API 核验，PFBR 170 m³/h SSFDC 实测 ALIP。）
17. KWAK J, KIM H R. Optimization of outer core to reduce end effect of annular linear induction electromagnetic pump in prototype Generation-IV sodium-cooled fast reactor[J]. Nuclear Engineering and Technology, 2020, 52(7): 1380-1385. DOI: 10.1016/j.net.2019.12.006.（Crossref API 核验，PGSFR 实验回路实测 ALIP。）
18. ZHANG Z, LIU H, SONG T, et al. The improved equivalent circuit models considering end effects of annular linear induction electromagnetic pump for space nuclear power supply[J]. IEEE Access, 2021, 9: 121493-121506. DOI: 10.1109/access.2021.3108663.
19. SUZUKI T, AIZAWA R, WAKASAKI S, et al. Development of electro-magnetic pump for the ASTRID sodium-cooled fast reactor[C]//Proceedings of ICAPP 2017. Fukui and Kyoto, Japan, 2017: Paper a90573. https://cea.hal.science/cea-02435101.（CEA HAL 官方仓库核验，ASTRID 主泵 SS 316 双定子 ALIP。）
