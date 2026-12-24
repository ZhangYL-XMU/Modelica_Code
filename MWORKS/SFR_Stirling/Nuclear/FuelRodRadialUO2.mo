within SFR_Stirling.Nuclear;
model FuelRodRadialUO2
  "燃料棒径向导热"
  import SI = Modelica.Units.SI;
  import Modelica.Constants;
  import Modelica.Fluid.Types.Dynamics;

  //===========================================================================
  // 可替换固体材料包（严格遵循 PartialWallMaterial 契约）
  //===========================================================================
  replaceable package FuelMaterial = SFR_Stirling.Media.Solids.UO2_IAEA
    constrainedby SFR_Stirling.Media.Solids.PartialWallMaterial
    "燃料芯块固体变物性材料包（默认 95% 理论密度固相二氧化铀）"
    annotation(choicesAllMatching = true, Dialog(tab = "材料"));

  replaceable package CladMaterial = SFR_Stirling.Media.Solids.Steel316_IAEA
    constrainedby SFR_Stirling.Media.Solids.PartialWallMaterial
    "燃料包壳固体变物性材料包（默认奥氏体不锈钢）"
    annotation(choicesAllMatching = true, Dialog(tab = "材料"));

  //===========================================================================
  // 几何与离散参数（默认取 61 棒紧致定位绕丝燃料组件标准尺寸）
  //===========================================================================
  parameter Integer N(min = 1) = 10
    "轴向分段数（与活性段一阶迎风管道体心数 Nw = N_pipe - 1 严格对齐）[-]"
    annotation(Dialog(tab = "几何与离散", group = "离散"));
  parameter Integer nR_fuel(min = 2) = 8
    "燃料芯块径向等面积环数 [-]"
    annotation(Dialog(tab = "几何与离散", group = "离散"));
  parameter Integer nR_clad(min = 1) = 2
    "包壳径向等厚环数 [-]"
    annotation(Dialog(tab = "几何与离散", group = "离散"));

  parameter Integer n_assy(min = 1) = 1
    "本通道并联燃料组件数 [-]"
    annotation(Dialog(tab = "几何与离散", group = "并联规模"));
  parameter Integer n_pins(min = 1) = 61
    "单燃料组件内燃料棒根数 [-]"
    annotation(Dialog(tab = "几何与离散", group = "并联规模"));
  final parameter Integer n_rods = n_assy * n_pins
    "本通道等效并联燃料棒总根数 [-]";

  parameter SI.Length L_active(min = 1e-6) = 1.1
    "燃料活性区总长度 [m]"
    annotation(Dialog(tab = "几何与离散", group = "棒体尺寸"));
  parameter SI.Diameter D_rod(min = 1e-5) = 0.006
    "燃料棒外径（包壳外径）[m]"
    annotation(Dialog(tab = "几何与离散", group = "棒体尺寸"));
  parameter SI.Length t_clad(min = 1e-6) = 0.0003
    "包壳壁厚 [m]"
    annotation(Dialog(tab = "几何与离散", group = "棒体尺寸"));
  parameter SI.Diameter d_pel(min = 1e-5) = 0.0053
    "燃料芯块外径 [m]"
    annotation(Dialog(tab = "几何与离散", group = "棒体尺寸"));
  parameter SI.Diameter d_pel_in(min = 0.0) = 0.0
    "燃料芯块中心孔径（0 表示实心芯块；>0 表示环形芯块）[m]"
    annotation(Dialog(tab = "几何与离散", group = "棒体尺寸"));
  parameter SI.CoefficientOfHeatTransfer h_gap(min = 1.0) = 5000.0
    "芯块外表面至包壳内表面气隙等效传热系数 [W/(m2.K)]"
    annotation(Dialog(tab = "几何与离散", group = "气隙换热"));

  //===========================================================================
  // 轴向功率分布、动态形式与初始化参数
  //===========================================================================
  parameter Real axialShape[N] = fill(1.0 / N, N)
    "各轴向段功率归一化分配份额（所有元素之和必须等于 1）[-]"
    annotation(Dialog(tab = "功率与初始化", group = "轴向分布"));
  parameter Dynamics energyDynamics = Dynamics.FixedInitial
    "固体温度场能量方程动态与初始化形式"
    annotation(Dialog(tab = "功率与初始化", group = "动态"));
  parameter Boolean useConstantProperties = false
    "true=冻结为参考温度常物性（仅作对照或快速试算）；false=采用全变物性"
    annotation(Dialog(tab = "功率与初始化", group = "物性开关"), choices(checkBox = true));
  parameter Boolean useHomotopy = false
    "true=在导热系数求值中使用 homotopy 辅助稳态初始化；false=直接求值"
    annotation(Dialog(tab = "功率与初始化", group = "物性开关"), choices(checkBox = true));

  parameter SI.Temperature T_fuel_start = 950.0
    "芯块标称初始温度 [K]"
    annotation(Dialog(tab = "功率与初始化", group = "初值"));
  parameter SI.Temperature T_clad_start = 800.0
    "包壳标称初始温度 [K]"
    annotation(Dialog(tab = "功率与初始化", group = "初值"));
  parameter SI.Temperature T_fuel_start_vec[N] = fill(T_fuel_start, N)
    "各轴向段燃料芯块初始温度向量 [K]"
    annotation(Dialog(tab = "功率与初始化", group = "初值"));
  parameter SI.Temperature T_clad_start_vec[N] = fill(T_clad_start, N)
    "各轴向段包壳初始温度向量 [K]"
    annotation(Dialog(tab = "功率与初始化", group = "初值"));
  parameter SI.Power Q_init(min = 0.0) = 0.0
    "初始化用通道额定热功率（>0 启用解析抛物线径向初温；=0 沿用均匀初温）[W]"
    annotation(Dialog(tab = "功率与初始化", group = "初值"));
  parameter SI.CoefficientOfHeatTransfer h_cool_init(min = 1.0) = 1.85e5
    "初始化用包壳外对流换热系数估算值 [W/(m2.K)]"
    annotation(Dialog(tab = "功率与初始化", group = "初值"));
  parameter SI.Temperature T_cool_start_vec[N] = T_clad_start_vec
    "各轴向段冷却剂参考初温向量 [K]"
    annotation(Dialog(tab = "功率与初始化", group = "初值"));
  parameter Boolean useCustomNodeStart = false
    "true=使用外部给定的精确节点初温矩阵；false=使用内部解析径向初温"
    annotation(Evaluate = true, Dialog(tab = "功率与初始化", group = "初值"), choices(checkBox = true));
  parameter SI.Temperature T_fuel_custom_start[N, nR_fuel] = fill(T_fuel_start, N, nR_fuel)
    "外部给定的燃料节点初始温度矩阵 [K]"
    annotation(Dialog(tab = "功率与初始化", group = "初值", enable = useCustomNodeStart));
  parameter SI.Temperature T_clad_custom_start[N, nR_clad] = fill(T_clad_start, N, nR_clad)
    "外部给定的包壳节点初始温度矩阵 [K]"
    annotation(Dialog(tab = "功率与初始化", group = "初值", enable = useCustomNodeStart));

  //===========================================================================
  // 编译期派生几何、热阻因子与锁定参考质量（杜绝变密度质量不守恒）
  //===========================================================================
  final parameter SI.Length L_seg = L_active / N "单轴向段长度 [m]";
  final parameter SI.Length r_clad_out = 0.5 * D_rod "包壳外半径 [m]";
  final parameter SI.Length r_clad_in = r_clad_out - t_clad "包壳内半径 [m]";
  final parameter SI.Length r_pel_out = 0.5 * d_pel "芯块外半径 [m]";
  final parameter SI.Length r_pel_in = 0.5 * d_pel_in "芯块中心孔半径 [m]";
  final parameter SI.Length r_gap = 0.5 * (r_pel_out + r_clad_in) "气隙平均半径 [m]";
  final parameter Boolean isSolidPellet = r_pel_in <= 1e-12 "true=实心圆柱芯块；false=环形空心芯块";
  final parameter SI.Length r_pel_in_safe = max(r_pel_in, 1e-12) "环形分支对数安全半径下限 [m]";

  // 芯块径向等面积分环界面与面积中点半径
  final parameter SI.Length r_f_face[nR_fuel + 1] =
    {sqrt(r_pel_in * r_pel_in + ((j - 1.0) / (nR_fuel * 1.0)) * (r_pel_out * r_pel_out - r_pel_in * r_pel_in))
     for j in 1:nR_fuel + 1}
    "芯块各等面积环界面半径 [m]";
  final parameter SI.Length r_f_mid[nR_fuel] =
    {sqrt(0.5 * (r_f_face[j] * r_f_face[j] + r_f_face[j + 1] * r_f_face[j + 1]))
     for j in 1:nR_fuel}
    "芯块各等面积环面积中点半径 [m]";

  // 芯块无量纲径向导热几何系数（实心圆柱采用精确等面积解 4*pi*j 与 8*pi*nR，环形采用对数径向解）
  final parameter Real geom_f_step[nR_fuel - 1] =
    {if isSolidPellet then
       4.0 * Constants.pi * j
     else
       2.0 * Constants.pi / Modelica.Math.log(r_f_mid[j + 1] / r_f_mid[j])
     for j in 1:nR_fuel - 1}
    "芯块相邻环间无量纲导热几何因子 [-]";
  final parameter Real geom_f_surf =
    if isSolidPellet then
      8.0 * Constants.pi * nR_fuel
    else
      2.0 * Constants.pi / Modelica.Math.log(r_pel_out / r_f_mid[nR_fuel])
    "芯块最外环至芯块外表面无量纲导热几何因子 [-]";
  final parameter Real center_corr_coeff =
    if isSolidPellet then
      1.0 / (8.0 * Constants.pi)
    else
      (1.0 / (4.0 * Constants.pi)) * (
        (r_f_mid[1] * r_f_mid[1] - r_pel_in_safe * r_pel_in_safe)
        / max(r_f_face[2] * r_f_face[2] - r_pel_in_safe * r_pel_in_safe, 1e-18)
        - (2.0 * r_pel_in_safe * r_pel_in_safe
           / max(r_f_face[2] * r_f_face[2] - r_pel_in_safe * r_pel_in_safe, 1e-18))
          * Modelica.Math.log(r_f_mid[1] / r_pel_in_safe))
    "最内环体积均温复原中心（或内孔壁）峰值温度的无量纲几何系数 [-]";

  final parameter SI.Volume V_fuel_ring =
    n_rods * Constants.pi * (r_pel_out * r_pel_out - r_pel_in * r_pel_in) * L_seg / nR_fuel
    "单轴向段单燃料环总体积（等面积环各环相等）[m3]";
  final parameter SI.Mass m_fuel_ring = V_fuel_ring * FuelMaterial.rho_ref
    "单轴向段单燃料环锁定参考质量 [kg]";
  final parameter SI.Area A_gap_seg = 2.0 * Constants.pi * r_gap * L_seg * n_rods
    "单轴向段气隙等效换热面积 [m2]";

  // 包壳径向等厚分环与几何中点对数热阻（任意 nR_clad >= 1 严格望远镜相消）
  final parameter SI.Length dr_clad = (r_clad_out - r_clad_in) / nR_clad "单包壳环厚度 [m]";
  final parameter SI.Length r_c_face[nR_clad + 1] =
    {r_clad_in + (k - 1) * dr_clad for k in 1:nR_clad + 1}
    "包壳各环界面半径 [m]";
  final parameter SI.Length r_c_mid[nR_clad] =
    {sqrt(r_c_face[k] * r_c_face[k + 1]) for k in 1:nR_clad}
    "包壳各环几何中点半径 [m]";
  final parameter Real ln_c_in_half = Modelica.Math.log(r_c_mid[1] / r_clad_in)
    "包壳内表面至第 1 包壳节点径向对数比 [-]";
  final parameter Real ln_c_out_half = Modelica.Math.log(r_clad_out / r_c_mid[nR_clad])
    "第 nR_clad 包壳节点至外表面径向对数比 [-]";
  final parameter Real ln_c_step[max(nR_clad - 1, 1)] =
    if nR_clad > 1 then
      {Modelica.Math.log(r_c_mid[min(k + 1, nR_clad)] / r_c_mid[k]) for k in 1:max(nR_clad - 1, 1)}
    else
      {1.0}
    "相邻包壳环间径向对数比（nR_clad=1 占位 {1.0}）[-]";
  final parameter SI.Volume V_clad_ring[nR_clad] =
    {n_rods * Constants.pi * (r_c_face[k + 1] * r_c_face[k + 1] - r_c_face[k] * r_c_face[k]) * L_seg
     for k in 1:nR_clad}
    "单轴向段各包壳环总体积 [m3]";
  final parameter SI.Mass m_clad_ring[nR_clad] = V_clad_ring * CladMaterial.rho_ref
    "单轴向段各包壳环锁定参考质量 [kg]";
  final parameter Real w_clad_vol[nR_clad] =
    {(r_c_face[k + 1] * r_c_face[k + 1] - r_c_face[k] * r_c_face[k])
     / (r_clad_out * r_clad_out - r_clad_in * r_clad_in)
     for k in 1:nR_clad}
    "各包壳环体积加权份额（和恒为 1）[-]";

  // 解析稳态径向初温预计算（Q_init > 0 启用抛物线/对数径向分布；Q_init = 0 退回均匀初温向量）
  final parameter Real q_lin_init[N](each unit = "W/m") =
    {(Q_init * axialShape[i]) / (n_rods * L_seg) for i in 1:N}
    "各轴向段单棒初始化线功率 [W/m]";
  final parameter SI.Temperature T_co_init[N] =
    {if Q_init > 0.0 then
       T_cool_start_vec[i] + q_lin_init[i] / (2.0 * Constants.pi * r_clad_out * h_cool_init)
     else
       T_clad_start_vec[i]
     for i in 1:N}
    "各轴向段包壳外表面初始温度 [K]";
  final parameter SI.ThermalConductivity k_c_init1[N] =
    {if useConstantProperties then CladMaterial.k_ref else CladMaterial.k(T_co_init[i])
     for i in 1:N}
    "各轴向段包壳初始导热系数第 1 步估算值 [W/(m.K)]";
  final parameter SI.Temperature T_ci_est[N] =
    {if Q_init > 0.0 then
       T_co_init[i] + q_lin_init[i] * Modelica.Math.log(r_clad_out / r_clad_in)
         / (2.0 * Constants.pi * k_c_init1[i])
     else
       T_clad_start_vec[i]
     for i in 1:N}
    "各轴向段包壳内表面初温第 1 步估算值 [K]";
  final parameter SI.ThermalConductivity k_c_init[N] =
    {if useConstantProperties then CladMaterial.k_ref
     else CladMaterial.k(0.5 * (T_co_init[i] + T_ci_est[i]))
     for i in 1:N}
    "各轴向段包壳初始导热系数第 2 步精算值 [W/(m.K)]";
  final parameter SI.Temperature T_ci_init[N] =
    {if Q_init > 0.0 then
       T_co_init[i] + q_lin_init[i] * Modelica.Math.log(r_clad_out / r_clad_in)
         / (2.0 * Constants.pi * k_c_init[i])
     else
       T_clad_start_vec[i]
     for i in 1:N}
    "各轴向段包壳内表面初始温度 [K]";
  final parameter SI.Temperature T_ps_init[N] =
    {if Q_init > 0.0 then
       T_ci_init[i] + q_lin_init[i] / (2.0 * Constants.pi * r_gap * h_gap)
     else
       T_fuel_start_vec[i]
     for i in 1:N}
    "各轴向段燃料芯块外表面初始温度 [K]";

  final parameter Real phi_f_init[nR_fuel] =
    {if isSolidPellet then
       1.0 - (r_f_mid[j] / r_pel_out) ^ 2
     else
       ((r_pel_out * r_pel_out - r_f_mid[j] * r_f_mid[j])
        - 2.0 * r_pel_in_safe * r_pel_in_safe * Modelica.Math.log(r_pel_out / r_f_mid[j]))
       / max(r_pel_out * r_pel_out - r_pel_in_safe * r_pel_in_safe, 1e-18)
     for j in 1:nR_fuel}
    "芯块各等面积环稳态径向温升无量纲形状因子 [-]";
  final parameter Real phi_f_center_init =
    if isSolidPellet then
      1.0
    else
      ((r_pel_out * r_pel_out - r_pel_in_safe * r_pel_in_safe)
       - 2.0 * r_pel_in_safe * r_pel_in_safe * Modelica.Math.log(r_pel_out / r_pel_in_safe))
      / max(r_pel_out * r_pel_out - r_pel_in_safe * r_pel_in_safe, 1e-18)
    "芯块中心（或内孔壁）稳态径向温升无量纲形状因子 [-]";
  final parameter Real phi_f_mean_init = sum(phi_f_init) / (nR_fuel * 1.0)
    "芯块径向体积平均温升无量纲形状因子（实心圆柱严格等于 0.5）[-]";

  final parameter SI.ThermalConductivity k_f_init1[N] =
    {if useConstantProperties then FuelMaterial.k_ref else FuelMaterial.k(T_ps_init[i])
     for i in 1:N}
    "各轴向段燃料芯块初始导热系数第 1 步估算值 [W/(m.K)]";
  final parameter SI.Temperature T_f_avg_est[N] =
    {if Q_init > 0.0 then
       T_ps_init[i] + (q_lin_init[i] / (4.0 * Constants.pi * k_f_init1[i])) * phi_f_mean_init
     else
       T_fuel_start_vec[i]
     for i in 1:N}
    "各轴向段燃料芯块体积均温第 1 步估算值 [K]";
  final parameter SI.ThermalConductivity k_f_init[N] =
    {if useConstantProperties then FuelMaterial.k_ref else FuelMaterial.k(T_f_avg_est[i])
     for i in 1:N}
    "各轴向段燃料芯块初始导热系数第 2 步精算值 [W/(m.K)]";
  final parameter SI.Temperature T_fc_init[N] =
    {if Q_init > 0.0 then
       T_ps_init[i] + (q_lin_init[i] / (4.0 * Constants.pi * k_f_init[i])) * phi_f_center_init
     else
       T_fuel_start_vec[i]
     for i in 1:N}
    "各轴向段燃料中心（或内孔壁）初始温度 [K]";

  final parameter SI.Temperature T_fuel_nodes_start[N, nR_fuel] =
    if useCustomNodeStart then
      T_fuel_custom_start
    else
      {{if Q_init > 0.0 then
          T_ps_init[i] + (q_lin_init[i] / (4.0 * Constants.pi * k_f_init[i])) * phi_f_init[j]
        else
          T_fuel_start_vec[i]
        for j in 1:nR_fuel} for i in 1:N}
    "燃料节点初始温度矩阵 [K]";
  final parameter SI.Temperature T_clad_nodes_start[N, nR_clad] =
    if useCustomNodeStart then
      T_clad_custom_start
    else
      {{if Q_init > 0.0 then
          T_co_init[i] + q_lin_init[i] * Modelica.Math.log(r_clad_out / r_c_mid[k])
            / (2.0 * Constants.pi * k_c_init[i])
        else
          T_clad_start_vec[i]
        for k in 1:nR_clad} for i in 1:N}
    "包壳节点初始温度矩阵 [K]";

  //===========================================================================
  // 显式信号与热端口接口（严禁顶层 RealExpression 跨组件读取）
  //===========================================================================
  Modelica.Blocks.Interfaces.RealInput Q_channel(unit = "W")
    "本通道输入总裂变释热功率 [W]"
    annotation(Placement(
      transformation(origin = {-110, 0}, extent = {{-15, -15}, {15, 15}}),
      iconTransformation(origin = {-110, 0}, extent = {{-15, -15}, {15, 15}})));

  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port_b[N]
    "包壳外表面轴向热端口数组（直连活性段一阶迎风管道 wall）"
    annotation(Placement(
      transformation(origin = {100, 0}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {100, 0}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Interfaces.RealOutput T_fuel_avg(unit = "K")
    "全通道燃料芯块体积加权平均温度 [K]"
    annotation(Placement(
      transformation(origin = {-60, 110}, extent = {{-12, -12}, {12, 12}}, rotation = 90),
      iconTransformation(origin = {-60, 108}, extent = {{-12, -12}, {12, 12}}, rotation = 90)));

  Modelica.Blocks.Interfaces.RealOutput T_fuel_max(unit = "K")
    "全通道燃料中心（或内孔壁）最高温度 [K]"
    annotation(Placement(
      transformation(origin = {-20, 110}, extent = {{-12, -12}, {12, 12}}, rotation = 90),
      iconTransformation(origin = {-20, 108}, extent = {{-12, -12}, {12, 12}}, rotation = 90)));

  Modelica.Blocks.Interfaces.RealOutput T_clad_avg(unit = "K")
    "全通道包壳体积加权平均温度 [K]"
    annotation(Placement(
      transformation(origin = {20, 110}, extent = {{-12, -12}, {12, 12}}, rotation = 90),
      iconTransformation(origin = {20, 108}, extent = {{-12, -12}, {12, 12}}, rotation = 90)));

  Modelica.Blocks.Interfaces.RealOutput T_clad_out_max(unit = "K")
    "全通道包壳外表面最高温度 [K]"
    annotation(Placement(
      transformation(origin = {60, 110}, extent = {{-12, -12}, {12, 12}}, rotation = 90),
      iconTransformation(origin = {60, 108}, extent = {{-12, -12}, {12, 12}}, rotation = 90)));

  //===========================================================================
  // 状态变量与物理诊断量
  //===========================================================================
  SI.Temperature T_fuel[N, nR_fuel](start = T_fuel_nodes_start, each stateSelect = StateSelect.prefer)
    "各轴向段芯块径向等面积环温度（j=1 靠中心，j=nR_fuel 靠外表面）[K]";
  SI.Temperature T_clad[N, nR_clad](start = T_clad_nodes_start, each stateSelect = StateSelect.prefer)
    "各轴向段包壳径向等厚环温度（k=1 靠内表面，k=nR_clad 靠外表面）[K]";

  SI.Temperature T_fuel_center[N](start = T_fc_init)
    "各轴向段燃料中心（或内孔壁）复原温度 [K]";
  SI.Temperature T_pel_surf[N](start = T_ps_init)
    "各轴向段燃料芯块外表面温度 [K]";
  SI.Temperature T_clad_in[N](start = T_ci_init)
    "各轴向段包壳内表面温度 [K]";
  SI.Temperature T_clad_out[N](start = T_co_init)
    "各轴向段包壳外表面温度（等于 port_b.T）[K]";
  SI.Temperature T_fuel_seg_avg[N] "各轴向段芯块体积平均温度 [K]";
  SI.Temperature T_clad_seg_avg[N] "各轴向段包壳体积平均温度 [K]";

  SI.HeatFlowRate Q_to_coolant "通道传给冷却剂的总热流（正=向外放热）[W]";
  SI.HeatFlowRate Q_storage "通道燃料与包壳总蓄热变化率 [W]";
  SI.HeatFlowRate Q_balance_err "瞬时能量守恒残差 Q_channel - Q_to_coolant - Q_storage [W]";

protected
  SI.HeatFlowRate Q_ring_gen[N] "单轴向段单燃料环内热源功率 [W]";
  SI.HeatFlowRate Q_rad_f[N, nR_fuel - 1] "芯块相邻环间径向导热流（j -> j+1 为正）[W]";
  SI.HeatFlowRate Q_pel_surf[N] "芯块最外环至外表面导热流 [W]";
  SI.HeatFlowRate Q_gap[N] "跨越气隙传至包壳内表面热流 [W]";
  SI.HeatFlowRate Q_clad_in[N] "包壳内表面传入第 1 包壳环热流 [W]";
  SI.HeatFlowRate Q_rad_c[N, max(nR_clad - 1, 1)] "包壳相邻环间径向导热流（k -> k+1 为正）[W]";
  SI.HeatFlowRate Q_net_f[N, nR_fuel] "各芯块环净流入热流 [W]";
  SI.HeatFlowRate Q_net_c[N, nR_clad] "各包壳环净流入热流 [W]";
  SI.HeatCapacity C_fuel[N, nR_fuel] "各芯块环热容 [J/K]";
  SI.HeatCapacity C_clad[N, nR_clad] "各包壳环热容 [J/K]";
  SI.ThermalConductivity k_f_center[N] "最内燃料环热导率 [W/(m.K)]";

initial equation
  if energyDynamics == Dynamics.FixedInitial then
    for i in 1:N loop
      for j in 1:nR_fuel loop
        T_fuel[i, j] = T_fuel_nodes_start[i, j];
      end for;
      for k in 1:nR_clad loop
        T_clad[i, k] = T_clad_nodes_start[i, k];
      end for;
    end for;
  elseif energyDynamics == Dynamics.SteadyStateInitial then
    for i in 1:N loop
      for j in 1:nR_fuel loop
        der(T_fuel[i, j]) = 0.0;
      end for;
      for k in 1:nR_clad loop
        der(T_clad[i, k]) = 0.0;
      end for;
    end for;
  end if;

equation
  // 参数物理合法性护栏
  assert(r_pel_out > r_pel_in and r_clad_in >= r_pel_out and r_clad_out > r_clad_in,
    "FuelRodRadialUO2: 径向几何非法，必须满足 r_clad_out > r_clad_in >= r_pel_out > r_pel_in >= 0",
    level = AssertionLevel.error);
  assert(abs(sum(axialShape) - 1.0) < 1e-5,
    "FuelRodRadialUO2: axialShape 各轴向段功率份额之和必须等于 1",
    level = AssertionLevel.error);

  for i in 1:N loop
    // 1. 芯块径向导热（等面积环均分内热源 + 积分平均热导率 lambdaBar）
    Q_ring_gen[i] = Q_channel * axialShape[i] / nR_fuel;

    for j in 1:nR_fuel - 1 loop
      Q_rad_f[i, j] = geom_f_step[j] * L_seg * n_rods * (
        if useConstantProperties then FuelMaterial.k_ref
        elseif useHomotopy then
          homotopy(actual = FuelMaterial.lambdaBar(T_fuel[i, j], T_fuel[i, j + 1]),
                   simplified = FuelMaterial.k(T_fuel_start_vec[i]))
        else
          FuelMaterial.lambdaBar(T_fuel[i, j], T_fuel[i, j + 1]))
        * (T_fuel[i, j] - T_fuel[i, j + 1]);
    end for;

    Q_pel_surf[i] = geom_f_surf * L_seg * n_rods * (
      if useConstantProperties then FuelMaterial.k_ref
      elseif useHomotopy then
        homotopy(actual = FuelMaterial.lambdaBar(T_fuel[i, nR_fuel], T_pel_surf[i]),
                 simplified = FuelMaterial.k(T_fuel_start_vec[i]))
      else
        FuelMaterial.lambdaBar(T_fuel[i, nR_fuel], T_pel_surf[i]))
      * (T_fuel[i, nR_fuel] - T_pel_surf[i]);

    Q_net_f[i, 1] = Q_ring_gen[i] - Q_rad_f[i, 1];
    for j in 2:nR_fuel - 1 loop
      Q_net_f[i, j] = Q_ring_gen[i] + Q_rad_f[i, j - 1] - Q_rad_f[i, j];
    end for;
    Q_net_f[i, nR_fuel] = Q_ring_gen[i] + Q_rad_f[i, nR_fuel - 1] - Q_pel_surf[i];

    for j in 1:nR_fuel loop
      C_fuel[i, j] = m_fuel_ring * (if useConstantProperties then FuelMaterial.cp_ref else FuelMaterial.cp(T_fuel[i, j]));
      if energyDynamics == Dynamics.SteadyState then
        0.0 = Q_net_f[i, j];
      else
        C_fuel[i, j] * der(T_fuel[i, j]) = Q_net_f[i, j];
      end if;
    end for;

    // 芯块中心（或内孔壁）峰值温度代数复原（不引入额外微分状态）
    k_f_center[i] = if useConstantProperties then FuelMaterial.k_ref else FuelMaterial.k(T_fuel[i, 1]);
    T_fuel_center[i] = T_fuel[i, 1] + center_corr_coeff * Q_ring_gen[i] / (L_seg * n_rods * k_f_center[i]);

    // 2. 气隙串联传热（零热容界面流平衡）
    Q_gap[i] = h_gap * A_gap_seg * (T_pel_surf[i] - T_clad_in[i]);
    Q_pel_surf[i] = Q_gap[i];
    Q_clad_in[i] = Q_gap[i];

    // 3. 包壳径向导热（几何中点对数热阻 + 积分平均热导率）
    Q_clad_in[i] = (2.0 * Constants.pi * L_seg * n_rods * (
      if useConstantProperties then CladMaterial.k_ref
      elseif useHomotopy then
        homotopy(actual = CladMaterial.lambdaBar(T_clad_in[i], T_clad[i, 1]),
                 simplified = CladMaterial.k(T_clad_start_vec[i]))
      else
        CladMaterial.lambdaBar(T_clad_in[i], T_clad[i, 1])) / ln_c_in_half)
      * (T_clad_in[i] - T_clad[i, 1]);

    // port_b[i].Q_flow 遵循热端口流入组件为正约定（正常向外散热时为负值）
    port_b[i].Q_flow = (2.0 * Constants.pi * L_seg * n_rods * (
      if useConstantProperties then CladMaterial.k_ref
      elseif useHomotopy then
        homotopy(actual = CladMaterial.lambdaBar(port_b[i].T, T_clad[i, nR_clad]),
                 simplified = CladMaterial.k(T_clad_start_vec[i]))
      else
        CladMaterial.lambdaBar(port_b[i].T, T_clad[i, nR_clad])) / ln_c_out_half)
      * (port_b[i].T - T_clad[i, nR_clad]);

    if nR_clad == 1 then
      Q_rad_c[i, 1] = 0.0;
      Q_net_c[i, 1] = Q_clad_in[i] + port_b[i].Q_flow;
    else
      for k in 1:nR_clad - 1 loop
        Q_rad_c[i, k] = (2.0 * Constants.pi * L_seg * n_rods * (
          if useConstantProperties then CladMaterial.k_ref
          elseif useHomotopy then
            homotopy(actual = CladMaterial.lambdaBar(T_clad[i, k], T_clad[i, k + 1]),
                     simplified = CladMaterial.k(T_clad_start_vec[i]))
          else
            CladMaterial.lambdaBar(T_clad[i, k], T_clad[i, k + 1])) / ln_c_step[k])
          * (T_clad[i, k] - T_clad[i, k + 1]);
      end for;
      Q_net_c[i, 1] = Q_clad_in[i] - Q_rad_c[i, 1];
      for k in 2:nR_clad - 1 loop
        Q_net_c[i, k] = Q_rad_c[i, k - 1] - Q_rad_c[i, k];
      end for;
      Q_net_c[i, nR_clad] = Q_rad_c[i, nR_clad - 1] + port_b[i].Q_flow;
    end if;

    for k in 1:nR_clad loop
      C_clad[i, k] = m_clad_ring[k] * (if useConstantProperties then CladMaterial.cp_ref else CladMaterial.cp(T_clad[i, k]));
      if energyDynamics == Dynamics.SteadyState then
        0.0 = Q_net_c[i, k];
      else
        C_clad[i, k] * der(T_clad[i, k]) = Q_net_c[i, k];
      end if;
    end for;

    // 4. 分段观测汇总
    T_clad_out[i] = port_b[i].T;
    T_fuel_seg_avg[i] = sum(T_fuel[i, :]) / nR_fuel;
    T_clad_seg_avg[i] = sum(w_clad_vol[k] * T_clad[i, k] for k in 1:nR_clad);
  end for;

  // 5. 全通道标量输出与瞬时能量闭合监测
  T_fuel_avg = sum(T_fuel_seg_avg) / N;
  T_fuel_max = max(T_fuel_center);
  T_clad_avg = sum(T_clad_seg_avg) / N;
  T_clad_out_max = max(T_clad_out);

  Q_to_coolant = -sum(port_b.Q_flow);
  Q_storage = sum(sum(Q_net_f[i, :]) for i in 1:N) + sum(sum(Q_net_c[i, :]) for i in 1:N);
  Q_balance_err = Q_channel - Q_to_coolant - Q_storage;

  annotation(
    __MWORKS(version = "26.6.0"),
    defaultComponentName = "fuelRod",
    Diagram(coordinateSystem(preserveAspectRatio = false, extent = {{-100, -100}, {100, 100}})),
    Icon(
      coordinateSystem(preserveAspectRatio = false, extent = {{-100, -100}, {100, 100}}),
      graphics = {
        Rectangle(
          extent = {{-90, 90}, {90, -90}},
          lineColor = {90, 40, 20},
          lineThickness = 0.75,
          fillColor = {252, 246, 240},
          fillPattern = FillPattern.Solid),
        Rectangle(
          extent = {{-42, 70}, {42, -70}},
          lineColor = {100, 100, 110},
          fillColor = {190, 195, 205},
          fillPattern = FillPattern.Solid),
        Rectangle(
          extent = {{-30, 64}, {30, -64}},
          lineColor = {150, 40, 10},
          fillColor = {225, 110, 50},
          fillPattern = FillPattern.HorizontalCylinder),
        Text(
          extent = {{-88, -72}, {88, -90}},
          lineColor = {0, 0, 128},
          textString = "%name"),
        Text(
          extent = {{-88, 88}, {88, 70}},
          lineColor = {140, 30, 10},
          textString = "UO2 Rod N=%N")}),
    Documentation(info = "<html>
<h4>模型功能</h4>
<p>圆柱二氧化铀燃料棒一维径向变物性导热与热容蓄热模型，按轴向 <code>N</code> 段并联缩放 <code>n_rods = n_assy * n_pins</code> 根燃料棒，
外表面热端口 <code>port_b[N]</code> 可直接连接一阶迎风管道 <code>pipe_upwind.wall</code>。</p>
<ul>
<li><b>等面积芯块环</b>：实心圆柱采用精确等面积导热热阻，消除中心奇异并高精度复原芯块中心峰值温度；支持设置 <code>d_pel_in &gt; 0</code> 扩展至环形芯块；</li>
<li><b>气隙与包壳分层</b>：显式计入气隙等效传热系数 <code>h_gap</code> 与几何中点对数热阻包壳环，支持 <code>nR_clad &gt;= 1</code>；</li>
<li><b>严格守恒与防编译器报错</b>：各环质量锁定为参考密度乘以体积，仅对声明为 <code>StateSelect.prefer</code> 的节点温度求导，内置 <code>Q_balance_err</code> 实时校验瞬时能量闭合。</li>
</ul>
</html>"));
end FuelRodRadialUO2;
