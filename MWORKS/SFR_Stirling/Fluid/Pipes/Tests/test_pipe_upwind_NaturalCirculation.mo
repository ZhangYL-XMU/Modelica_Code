within SFR_Stirling.Fluid.Pipes.Tests;
model test_pipe_upwind_NaturalCirculation
  "自然循环单测"
  import SI = Modelica.Units.SI;
  import Modelica.Constants;
  import Modelica.Fluid.Types.Dynamics;

  //===========================================================================
  // 可替换介质与运行工况参数
  //===========================================================================
  replaceable package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium
    constrainedby Modelica.Media.Interfaces.PartialMedium
    "环路工质（默认变物性液态钠 Sodium；可切换 Sodium_table 等变密度介质）"
    annotation(choicesAllMatching = true);

  // 环路几何（严格满足 H_heat + H_riser == H_cool + H_down，总高差闭合 Σheight_ab = 0）
  parameter Integer N_active(min = 2) = 11 "加热段与冷却段端面数（体心控制体 Nw = N_active - 1 = 10）"
    annotation(Dialog(group = "几何与网格"));
  parameter Integer N_adiab(min = 2) = 11 "绝热上升/下降段端面数（体心控制体 Nw = N_adiab - 1 = 10）"
    annotation(Dialog(group = "几何与网格"));
  final parameter Integer Nw_active = N_active - 1 "加热/冷却段体心控制体数";
  final parameter Integer Nw_adiab = N_adiab - 1 "绝热段体心控制体数";

  parameter SI.Length Dh(min = 1e-4) = 0.08 "圆管水力直径 [m]"
    annotation(Dialog(group = "几何与网格"));
  parameter SI.Length H_heat(min = 1e-3) = 2.0 "下部加热上升段高度 [m]"
    annotation(Dialog(group = "几何与网格"));
  parameter SI.Length H_riser(min = 0.0) = 4.0 "上部绝热上升热腿高度 [m]"
    annotation(Dialog(group = "几何与网格"));
  parameter SI.Length H_cool(min = 1e-3) = 2.0 "上部冷却下降段高度 [m]"
    annotation(Dialog(group = "几何与网格"));
  final parameter SI.Length H_loop = H_heat + H_riser "闭环总高度 [m]";
  final parameter SI.Length H_down = H_loop - H_cool "下部绝热下降冷腿高度（由几何闭合自动导出）[m]";
  final parameter SI.Length dH_center = (H_loop - 0.5 * H_cool) - 0.5 * H_heat
    "冷源与热源几何中心有效高差 z_c - z_h [m]";
  final parameter SI.Length L_loop = 2.0 * H_loop "闭环总沿程长度 [m]";
  parameter SI.Length roughness(min = 0.0) = 2.5e-5 "管壁绝对粗糙度 [m]"
    annotation(Dialog(group = "几何与网格"));

  // 热边界与启动方式（默认从零流静止等温态平滑加功率热虹吸自起动）
  parameter SI.HeatFlowRate Q_heat(min = 0.0) = 200.0e3 "加热段稳态总热功率 [W]"
    annotation(Dialog(group = "热边界与启动"));
  parameter SI.Time t_ramp(min = 0.0) = 10.0 "加热功率平滑斜坡启动时间（0=阶跃）[s]"
    annotation(Dialog(group = "热边界与启动"));
  parameter SI.Temperature T_sink = 673.15 "冷却段恒定外壁温（400 °C）[K]"
    annotation(Dialog(group = "热边界与启动"));
  parameter SI.Temperature T_start = 673.15 "初始全环等温静止温度（400 °C）[K]"
    annotation(Dialog(group = "初始化"));
  parameter SI.AbsolutePressure p_tank = 1.0e5 "膨胀箱覆盖气压力 [Pa]"
    annotation(Dialog(group = "初始化"));

  // 动量方程模式（单管动态惯性 + 其余稳态动量 = 严格 Index-1 且计入环路流体惯性）
  parameter Boolean useDynamicMomentum = true
    "true=冷下降段启用 DynamicFreeInitial 动量（单环 1 个公共惯性状态，严格 Index-1 防 6180）；false=全环 SteadyState 动量"
    annotation(Dialog(tab = "数值选项"));
  parameter Boolean useSmoothWeishach = true "透传给 pipe_upwind.useSmoothWeishach"
    annotation(Dialog(tab = "数值选项"));

  //===========================================================================
  // 系统环境与热源/冷源边界
  //===========================================================================
  inner Modelica.Fluid.System system(allowFlowReversal = true)
    annotation(Placement(transformation(origin = {-100, 80}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.RealExpression q_cell_cmd(
    y = (if t_ramp > 1e-6 then Q_heat * min(max(time / t_ramp, 0.0), 1.0) else Q_heat) / Nw_active)
    "单段加热功率指令（平滑斜坡起动）[W]"
    annotation(Placement(transformation(origin = {-105, -35}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow heatSrc[Nw_active]
    "下部加热段均布热流源"
    annotation(Placement(transformation(origin = {-75, -35}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldWall[Nw_active](
    each T = T_sink)
    "上部冷却段恒定壁温冷源"
    annotation(Placement(transformation(origin = {80, 35}, extent = {{10, -10}, {-10, 10}})));

  //===========================================================================
  // 四段闭合一阶迎风管道（左侧上升热支路 + 右侧下降冷支路，Σheight_ab = 0）
  //===========================================================================
  SFR_Stirling.Fluid.Pipes.pipe_upwind heater(
    redeclare package Medium = Medium,
    N = N_active,
    n_pipe = 1,
    L_total = H_heat,
    L_heat = H_heat,
    Dh = Dh,
    height_ab = -H_heat,
    roughness = roughness,
    wallHeatTransfer = true,
    useSmoothWeishach = useSmoothWeishach,
    allowFlowReversal = true,
    momentumDynamics = Dynamics.SteadyState,
    energyDynamics = Dynamics.FixedInitial,
    p_start = p_tank,
    initFromEnthalpy = false,
    T_start = T_start,
    T_wall_start = T_start,
    m_flow_start = 0.0)
    "下部加热上升段（z: 0 -> H_heat，height_ab = -H_heat < 0）"
    annotation(Placement(transformation(origin = {-45, -35}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  SFR_Stirling.Fluid.Pipes.pipe_upwind hotRiser(
    redeclare package Medium = Medium,
    N = N_adiab,
    n_pipe = 1,
    L_total = H_riser,
    Dh = Dh,
    height_ab = -H_riser,
    roughness = roughness,
    wallHeatTransfer = false,
    useSmoothWeishach = useSmoothWeishach,
    allowFlowReversal = true,
    momentumDynamics = Dynamics.SteadyState,
    energyDynamics = Dynamics.FixedInitial,
    p_start = p_tank,
    initFromEnthalpy = false,
    T_start = T_start,
    m_flow_start = 0.0)
    "上部绝热热上升腿（z: H_heat -> H_loop，height_ab = -H_riser < 0）"
    annotation(Placement(transformation(origin = {-45, 35}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  SFR_Stirling.Fluid.Pipes.pipe_upwind cooler(
    redeclare package Medium = Medium,
    N = N_active,
    n_pipe = 1,
    L_total = H_cool,
    L_heat = H_cool,
    Dh = Dh,
    height_ab = H_cool,
    roughness = roughness,
    wallHeatTransfer = true,
    useSmoothWeishach = useSmoothWeishach,
    allowFlowReversal = true,
    momentumDynamics = Dynamics.SteadyState,
    energyDynamics = Dynamics.FixedInitial,
    p_start = p_tank,
    initFromEnthalpy = false,
    T_start = T_start,
    T_wall_start = T_sink,
    m_flow_start = 0.0)
    "上部冷却下降段（z: H_loop -> H_down，height_ab = +H_cool > 0）"
    annotation(Placement(transformation(origin = {45, 35}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));

  SFR_Stirling.Fluid.Pipes.pipe_upwind coldDowncomer(
    redeclare package Medium = Medium,
    N = N_adiab,
    n_pipe = 1,
    L_total = H_down,
    Dh = Dh,
    height_ab = H_down,
    roughness = roughness,
    wallHeatTransfer = false,
    useSmoothWeishach = useSmoothWeishach,
    allowFlowReversal = true,
    momentumDynamics = if useDynamicMomentum then Dynamics.DynamicFreeInitial else Dynamics.SteadyState,
    energyDynamics = Dynamics.FixedInitial,
    p_start = p_tank,
    initFromEnthalpy = false,
    T_start = T_start,
    m_flow_start = 0.0)
    "下部绝热冷下降腿（z: H_down -> 0，height_ab = +H_down > 0）"
    annotation(Placement(transformation(origin = {45, -35}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));

  //===========================================================================
  // 底部冷端稳压膨胀箱（压力基准 + 吸收变密度热膨胀质量变化）
  //===========================================================================
  SFR_Stirling.Fluid.Vessels.ExpansionTank expansionTank(
    redeclare package Medium = Medium,
    A = 0.5,
    V0 = 0.01,
    level_start = 0.5,
    p_start = p_tank,
    h_start = Medium.specificEnthalpy_pTX(p_tank, T_start, Medium.reference_X))
    "定压膨胀箱"
    annotation(Placement(transformation(origin = {98, -42}, extent = {{-10, -10}, {10, 10}})));

  SFR_Stirling.Fluid.Vessels.SpecifiedResistance resTank(
    redeclare package Medium = Medium,
    R = 0.1)
    "膨胀箱支管阻尼"
    annotation(Placement(transformation(origin = {75, -65}, extent = {{-10, -10}, {10, 10}}, rotation = 180)));

  //===========================================================================
  // 实时物理诊断与解析对照指标
  //===========================================================================
  SI.MassFlowRate m_flow_loop "闭环自然循环质量流量（冷端入口）[kg/s]";
  SI.Temperature T_hot_C "热腿温度 heater.T_out [degC]";
  SI.Temperature T_cold_C "冷腿温度 cooler.T_out [degC]";
  SI.TemperatureDifference dT_loop "闭环冷热温差 T_hot - T_cold [K]";
  Real Re_avg "闭环长度加权平均雷诺数 [-]";

  SI.Pressure dp_buoy "全环实际重力浮升驱动压头 ΣDpele = g∮ρdz [Pa]";
  SI.Pressure dp_fric "全环实际沿程摩擦总压降 ΣDpf [Pa]";
  SI.Pressure dp_balance_err "稳态动量闭合残差 dp_buoy - dp_fric [Pa]";
  SI.Pressure dp_buoy_lin_theory "一维线性分布解析估算 g*(ρ_cold - ρ_hot)*dH_center [Pa]";
  Real dp_buoy_lin_ratio "实际浮升压头与线性估算之比 [-]";

  SI.Density rho_hot "热腿平均密度 [kg/m3]";
  SI.Density rho_cold "冷腿平均密度 [kg/m3]";
  SI.SpecificHeatCapacity cp_avg "全环平均比热容 [J/(kg.K)]";
  SI.MassFlowRate m_flow_energy_theory "稳态能量平衡解析流量 Q_heat/(cp_avg*dT_loop) [kg/s]";

  SI.HeatFlowRate Q_in_tot "实际输入总热功率 [W]";
  SI.HeatFlowRate Q_out_tot "实际冷却排热总功率（正=排热）[W]";
  SI.HeatFlowRate Q_storage_sum "全环储能率之和（4管+膨胀箱焓流）[W]";
  SI.HeatFlowRate Q_closure_err "全环瞬时能量守恒残差 [W]";
  Real Q_closure_rel "全环相对能量闭合残差 [-]";
  SI.MassFlowRate m_closure_err "全环瞬时质量守恒残差 [kg/s]";

equation
  assert(H_down > 1e-3, "test_pipe_upwind_NaturalCirculation：要求 H_heat + H_riser > H_cool 以保证环路闭合与冷热高差", level = AssertionLevel.error);

  // 加热功率指令与热端口连接
  for i in 1:Nw_active loop
    connect(q_cell_cmd.y, heatSrc[i].Q_flow)
      annotation(Line(points = {{-94, -35}, {-85, -35}}, color = {0, 0, 127}));
    connect(heatSrc[i].port, heater.wall[i])
      annotation(Line(points = {{-65, -35}, {-48.8, -35}}, color = {191, 0, 0}));
    connect(cooler.wall[i], coldWall[i].port)
      annotation(Line(points = {{48.8, 35}, {70, 35}}, color = {191, 0, 0}));
  end for;

  // 主自然循环闭环：heater -> hotRiser -> cooler -> coldDowncomer -> heater
  connect(heater.portB, hotRiser.portA)
    annotation(Line(points = {{-45, -25}, {-45, 25}}, color = {0, 127, 255}));
  connect(hotRiser.portB, cooler.portA)
    annotation(Line(points = {{-45, 45}, {-45, 65}, {45, 65}, {45, 45}}, color = {0, 127, 255}));
  connect(cooler.portB, coldDowncomer.portA)
    annotation(Line(points = {{45, 25}, {45, -25}}, color = {0, 127, 255}));
  connect(coldDowncomer.portB, heater.portA)
    annotation(Line(points = {{45, -45}, {45, -65}, {-45, -65}, {-45, -45}}, color = {0, 127, 255}));

  // 底部冷端挂接膨胀箱
  connect(expansionTank.port, resTank.port_a)
    annotation(Line(points = {{98, -52}, {98, -65}, {86, -65}}, color = {0, 127, 255}));
  connect(resTank.port_b, coldDowncomer.portB)
    annotation(Line(points = {{64, -65}, {45, -65}, {45, -45}}, color = {0, 127, 255}));

  // 实时诊断方程
  m_flow_loop = heater.portA.m_flow;
  T_hot_C = heater.T_out - 273.15;
  T_cold_C = cooler.T_out - 273.15;
  dT_loop = heater.T_out - cooler.T_out;
  Re_avg = (sum(heater.Re .* heater.L) + sum(hotRiser.Re .* hotRiser.L)
          + sum(cooler.Re .* cooler.L) + sum(coldDowncomer.Re .* coldDowncomer.L)) / L_loop;

  dp_buoy = sum(heater.friction.Dpele) + sum(hotRiser.friction.Dpele)
          + sum(cooler.friction.Dpele) + sum(coldDowncomer.friction.Dpele);
  dp_fric = sum(heater.friction.Dpf) + sum(hotRiser.friction.Dpf)
          + sum(cooler.friction.Dpf) + sum(coldDowncomer.friction.Dpf);
  dp_balance_err = dp_buoy - dp_fric;

  rho_hot = sum(hotRiser.rho) / Nw_adiab;
  rho_cold = sum(coldDowncomer.rho) / Nw_adiab;
  dp_buoy_lin_theory = Constants.g_n * (rho_cold - rho_hot) * dH_center;
  dp_buoy_lin_ratio = dp_buoy / max(abs(dp_buoy_lin_theory), 1.0e-6);

  cp_avg = 0.5 * (sum(heater.cp) / Nw_active + sum(cooler.cp) / Nw_active);
  m_flow_energy_theory = Q_in_tot / max(cp_avg * abs(dT_loop), 1.0e-3);

  Q_in_tot = sum(heater.Q);
  Q_out_tot = -sum(cooler.Q);
  Q_storage_sum = heater.Q_storage + hotRiser.Q_storage + cooler.Q_storage + coldDowncomer.Q_storage
                + expansionTank.port.m_flow * actualStream(expansionTank.port.h_outflow);
  Q_closure_err = (Q_in_tot - Q_out_tot) - Q_storage_sum;
  Q_closure_rel = Q_closure_err / max(abs(Q_in_tot), 1.0);

  m_closure_err = expansionTank.port.m_flow
                + (heater.portA.m_flow + heater.portB.m_flow)
                + (hotRiser.portA.m_flow + hotRiser.portB.m_flow)
                + (cooler.portA.m_flow + cooler.portB.m_flow)
                + (coldDowncomer.portA.m_flow + coldDowncomer.portB.m_flow);

  annotation(
    __MWORKS(version = "26.6.0"),
    experiment(
      Algorithm = Dassl,
      InlineIntegrator = false,
      InlineStepSize = false,
      Interval = 0.5,
      StartTime = 0,
      StopTime = 300,
      StoreEventValue = 0,
      Tolerance = 1e-6),
    Diagram(coordinateSystem(preserveAspectRatio = false, extent = {{-125, -90}, {120, 100}}, grid = {2, 2})));
end test_pipe_upwind_NaturalCirculation;
