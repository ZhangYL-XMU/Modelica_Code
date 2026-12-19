within SFR_Stirling.Fluid.Pipes;
model pipe_upwind
  "一阶迎风体心有限体积液态金属管道：Nw=N-1 个体心控制体、支持双向流 semiLinear/inStream、按 Medium.ThermoStates 自动分支适配全钠工质、去 der(rho) 动态动量防 6180、零 TY/外部依赖"
  import SI = Modelica.Units.SI;
  import Modelica.Constants;
  import Modelica.Fluid.Types.Dynamics;
  import Modelica.Media.Interfaces.Choices.IndependentVariables;

  //===========================================================================
  // 介质与状态变量自动分支
  //===========================================================================
  replaceable package Medium = Modelica.Media.Interfaces.PartialMedium
    annotation(choicesAllMatching = true);

  final parameter Boolean use_h_state =
    (Medium.ThermoStates == IndependentVariables.ph or
     Medium.ThermoStates == IndependentVariables.phX)
    "true=压焓介质(如 Sodium)以 h 为状态并调 setState_phX；false=温压/单温介质(如 CPLS/Sodium_table)以 T 为状态并调 setState_pTX";

  //===========================================================================
  // 几何参数（默认向后兼容圆管口径，支持独立覆盖 A_cross 与 P_heat 解耦非圆/壳侧几何）
  //===========================================================================
  parameter Integer N(min = 2) = 2 "流体端面数（体心控制体数 Nw = N - 1）"
    annotation(Dialog(group = "几何参数"));
  final parameter Integer Nw = N - 1 "体心控制体数量";
  parameter Integer n_pipe(min = 1) = 1 "并联管数量"
    annotation(Dialog(group = "几何参数"));
  final parameter Integer[Nw] n_channels(each min = 1) = fill(n_pipe, Nw) "各段并联管数量";
  parameter SI.Length L_total(min = 1e-6) = 10.0 "管道总长 [m]"
    annotation(Dialog(group = "几何参数"));
  parameter SI.Length L_heat(min = 0.0) = L_total "有效加热段长度 [m]"
    annotation(Dialog(group = "几何参数"));
  parameter SI.Length Dh(min = 1e-6) = 0.05 "单管道水力直径 [m]"
    annotation(Dialog(group = "几何参数"));
  parameter SI.Area A_cross(min = 1e-12) = Constants.pi * Dh ^ 2 / 4.0
    "单管道横截面积（默认圆管 pi*Dh^2/4；壳侧等非圆通道可独立覆盖）[m2]"
    annotation(Dialog(group = "几何参数"));
  parameter SI.Length P_heat(min = 0.0) = Constants.pi * Dh
    "单通道有效换热周长（默认圆管 pi*Dh；壳侧等非圆通道可独立覆盖）[m]"
    annotation(Dialog(group = "几何参数"));
  parameter SI.Length height_ab = 0.0 "高度差 (z_a - z_b) [m]（>0 表示 portA 高于 portB，正向流向下）"
    annotation(Dialog(group = "几何参数"));
  parameter SI.Length roughness(min = 0.0) = 2.5e-5 "管壁绝对粗糙度 [m]（光滑不锈钢管典型值 2.5e-5）"
    annotation(Dialog(group = "几何参数"));

  final parameter SI.PerUnit e = roughness / Dh "相对粗糙度 [-]";
  final parameter SI.Length[Nw] L = fill(L_total / Nw, Nw) "单控制体长度 [m]";
  final parameter SI.Length[Nw] L_heat_cell = fill(L_heat / Nw, Nw) "单控制体有效加热长度 [m]";
  final parameter SI.Length[Nw] Dhyd = fill(Dh, Nw) "单控制体水力直径（单管）[m]";
  final parameter SI.Height[Nw] height = fill(height_ab / Nw, Nw) "单控制体高度差 (z_a - z_b) [m]";
  final parameter SI.Area[Nw] A = fill(A_cross, Nw) "单控制体横截面积（单管）[m2]";
  final parameter SI.Volume[Nw] V = n_channels .* A .* L "单控制体总容积（含 n_pipe）[m3]";
  final parameter SI.Volume V_tot = sum(V) "管道总容积 [m3]";
  final parameter SI.Area A_mean = sum(A) / Nw "平均横截面积（单管）[m2]";
  final parameter SI.Area[Nw] A_heat = fill(P_heat * L_heat / Nw, Nw) "单控制体有效换热面积（单管）[m2]";

  //===========================================================================
  // 物理模型与动态选项
  //===========================================================================
  parameter Boolean wallHeatTransfer = true "是否考虑壁面换热"
    annotation(Dialog(group = "壁面传热"));
  parameter Real CF_HeatTransfer(min = 0.0) = 1.0 "换热系数修正乘子 [-]"
    annotation(Dialog(group = "壁面传热", enable = wallHeatTransfer));
  parameter Real CF_PressureLoss(min = 0.0) = 1.0 "摩擦压降修正系数 [-]"
    annotation(Dialog(group = "流阻模型"));
  parameter Boolean useSmoothWeishach = true
    "true=使用 Re∈[2000,3000] 平滑过渡 WeishachSmooth；false=原 Weishach"
    annotation(Dialog(group = "流阻模型"));
  parameter Boolean allowFlowReversal = true
    "true=支持双向流/倒流（semiLinear + inStream）；false=纯正向流轻量化"
    annotation(Dialog(group = "离散与流向"));
  parameter Dynamics momentumDynamics = Dynamics.SteadyState
    "动量方程形式（默认 SteadyState=Index-1 稳态压降；动态模式采用去 der(rho) 的 L/A*der(m_flow_avg)）"
    annotation(Dialog(tab = "动态"));
  parameter Dynamics energyDynamics = Dynamics.FixedInitial
    "能量方程动态形式（默认 FixedInitial；可选 DynamicFreeInitial/SteadyStateInitial/SteadyState）"
    annotation(Dialog(tab = "动态"));
  parameter Dynamics massDynamics =
    if momentumDynamics == Dynamics.SteadyState then energyDynamics else Dynamics.SteadyState
    "质量方程动态形式（Index-1 保护：稳态动量时跟随 energyDynamics 保留热膨胀贮存；动态动量时默认 SteadyState 切断 der(m_flow_avg)->der(der(rho))->der(mu) 二阶导数链防 6180）"
    annotation(Dialog(tab = "动态"));

  //===========================================================================
  // 初始化参数（默认 T_start=750 K 安全覆盖 3 种纯 MSL 钠介质有效温区）
  //===========================================================================
  parameter SI.Pressure p_start = 1e5 "初始压力 [Pa]"
    annotation(Dialog(tab = "初始化", group = "压力"));
  parameter Boolean initFromEnthalpy = false "true=使用比焓初始化；false=使用温度初始化"
    annotation(Dialog(tab = "初始化", group = "能量"));
  parameter SI.Temperature T_start = 750.0 "流体初始温度（默认 750 K，覆盖 Sodium/CPLS/Sodium_table）[K]"
    annotation(Dialog(enable = not initFromEnthalpy, tab = "初始化", group = "能量"));
  parameter SI.SpecificEnthalpy h_start =
    Medium.specificEnthalpy_pTX(p_start, T_start, Medium.reference_X)
    "流体初始比焓 [J/kg]"
    annotation(Dialog(enable = initFromEnthalpy, tab = "初始化", group = "能量"));
  parameter Boolean useInitialProfile = false "true=使用沿轴初值向量 T_start_vec/h_start_vec"
    annotation(Dialog(tab = "初始化", group = "沿轴剖面"));
  parameter SI.Temperature[Nw] T_start_vec = fill(T_start, Nw) "沿轴初始温度剖面 [K]"
    annotation(Dialog(enable = useInitialProfile and not initFromEnthalpy, tab = "初始化", group = "沿轴剖面"));
  parameter SI.SpecificEnthalpy[Nw] h_start_vec = fill(h_start, Nw) "沿轴初始比焓剖面 [J/kg]"
    annotation(Dialog(enable = useInitialProfile and initFromEnthalpy, tab = "初始化", group = "沿轴剖面"));
  parameter SI.Temperature T_wall_start = T_start "壁面初始温度猜测值 [K]"
    annotation(Dialog(tab = "初始化", group = "壁面"));
  parameter SI.MassFlowRate m_flow_start = 0.1 "单管初始质量流量猜测值（不施加硬初始约束）[kg/s]"
    annotation(Dialog(tab = "初始化", group = "质量流量"));
  parameter SI.MassFraction[Medium.nXi] X_start = Medium.reference_X[1:Medium.nXi] "初始组分（纯物质 nXi=0 切片安全）"
    annotation(Dialog(tab = "初始化", group = "组分"));

  // 编译期一次性预计算体心初值（避免 t=0 初始化阶段触发非线性温度反演）
  final parameter SI.SpecificEnthalpy[Nw] h_init =
    if initFromEnthalpy then
      (if useInitialProfile then h_start_vec else fill(h_start, Nw))
    else
      {Medium.specificEnthalpy_pTX(
         p_start,
         if useInitialProfile then T_start_vec[i] else T_start,
         Medium.reference_X) for i in 1:Nw}
    "编译期预计算的体心初始比焓 [J/kg]";

  final parameter SI.Temperature[Nw] T_init =
    if initFromEnthalpy then
      {Medium.temperature_phX(
         p_start,
         if useInitialProfile then h_start_vec[i] else h_start,
         Medium.reference_X) for i in 1:Nw}
    else
      (if useInitialProfile then T_start_vec else fill(T_start, Nw))
    "编译期预计算的体心初始温度 [K]";

  //===========================================================================
  // 端口（与原 pipe.mo 同名、同类型、同精确图形坐标）
  //===========================================================================
  Modelica.Fluid.Interfaces.FluidPort_a portA(
    redeclare package Medium = Medium,
    m_flow = m_flow[1] * n_pipe,
    p = p[1],
    h_outflow(start = h_init[1]) = h[1])
    "流体端口 A（正向入口）"
    annotation(Placement(transformation(
      origin = {-99.7774, -0.180755},
      extent = {{-10, -10}, {10, 10}})));

  Modelica.Fluid.Interfaces.FluidPort_b portB(
    redeclare package Medium = Medium,
    m_flow = -m_flow[N] * n_pipe,
    p = p[N],
    h_outflow(start = h_init[Nw]) = h[Nw])
    "流体端口 B（正向出口）"
    annotation(Placement(
      transformation(origin = {100, 0}, extent = {{10, -10}, {-10, 10}}),
      iconTransformation(origin = {100.222, -0.180755}, extent = {{10, -10}, {-10, 10}})));

  Modelica.Fluid.Interfaces.HeatPorts_a[Nw] wall if wallHeatTransfer
    "壁面热流接口（仅 wallHeatTransfer=true 时激活）"
    annotation(Placement(transformation(origin = {0, 38}, extent = {{-40, -10}, {40, 10}})));

  //===========================================================================
  // 可替换体心流阻与传热子模型
  //===========================================================================
  replaceable model Friction =
    SFR_Stirling.Fluid.Pipes.BaseClasses.PressureDrop.Detail_Cell
    constrainedby SFR_Stirling.Fluid.Pipes.BaseClasses.PressureDrop.PartialCellPressureDrop
    "体心流阻压降模型"
    annotation(
      choices(
        choice(redeclare model Friction = SFR_Stirling.Fluid.Pipes.BaseClasses.PressureDrop.Detail_Cell "详细压降（Weishach/WeishachSmooth）"),
        choice(redeclare model Friction = SFR_Stirling.Fluid.Pipes.BaseClasses.PressureDrop.Constant_Cell "常摩擦系数压降")),
      Dialog(group = "流阻模型"));

  Friction friction(
    redeclare package Medium = Medium,
    Nw = Nw,
    L = L,
    Dhyd = Dhyd,
    A = A,
    height = height,
    roughness = roughness,
    CF_PressureLoss = CF_PressureLoss,
    useSmoothWeishach = useSmoothWeishach,
    states = states,
    m_flow = m_flow_avg)
    "体心流阻子模型";

  replaceable model HeatTransfer =
    SFR_Stirling.Fluid.Pipes.BaseClasses.HeatTransfer.circle_Cell
    constrainedby SFR_Stirling.Fluid.Pipes.BaseClasses.HeatTransfer.PartialCellHeatTransfer
    "体心壁面传热模型"
    annotation(
      choices(
        choice(redeclare model HeatTransfer = SFR_Stirling.Fluid.Pipes.BaseClasses.HeatTransfer.circle_Cell "圆管 Lyon 换热"),
        choice(redeclare model HeatTransfer = SFR_Stirling.Fluid.Pipes.BaseClasses.HeatTransfer.core_Cell "棒束 Westinghouse 换热")),
      Dialog(group = "壁面传热", enable = wallHeatTransfer));

  HeatTransfer heatTransfer(
    redeclare package Medium = Medium,
    Nw = Nw,
    Nt = n_pipe,
    L = L,
    Dhyd = Dhyd,
    A = A,
    P_heat = if wallHeatTransfer then fill(P_heat, Nw) else Constants.pi * Dhyd,
    L_heat_cell = if wallHeatTransfer then L_heat_cell else L,
    states = states,
    CF = if wallHeatTransfer then CF_HeatTransfer else 1.0,
    m_flow = m_flow_avg)
    "体心壁面传热子模型（非条件实例化以严守 Modelica 4.0 条件组件规范；wallHeatTransfer=false 时 wall 悬空自动得 Q=0、Tw=Tf）";

  //===========================================================================
  // 端面变量（长度 N = Nw + 1）
  //===========================================================================
  SI.Pressure[N] p(each start = p_start) "端面流体压力 [Pa]";
  Medium.MassFlowRate[N] m_flow(each start = m_flow_start) "单管端面质量流量（A→B 为正）[kg/s]";
  SI.EnthalpyFlowRate[N] H_flow "单管端面一阶迎风焓流（A→B 为正）[W]";
  SI.Temperature[N] T_face(each stateSelect = StateSelect.never) "端面迎风温度剖面（正向时 face[1]=T_in, face[k]=T[k-1], face[N]=T[Nw]）[K]";
  SI.SpecificEnthalpy[N] h_face(each stateSelect = StateSelect.never) "端面迎风比焓剖面 [J/kg]";

  //===========================================================================
  // 体心控制体变量（长度 Nw）
  //===========================================================================
  SI.Pressure[Nw] p_vol(each start = p_start, each stateSelect = StateSelect.never) "体心平均压力 [Pa]";
  Medium.ThermodynamicState[Nw] states "体心热力学状态";
  SI.Temperature[Nw] T(
    start = T_init,
    each stateSelect = if use_h_state then StateSelect.never else StateSelect.prefer)
    "体心流体温度 [K]";
  SI.SpecificEnthalpy[Nw] h(
    start = h_init,
    each stateSelect = if use_h_state then StateSelect.prefer else StateSelect.never)
    "体心流体比焓 [J/kg]";
  SI.Density[Nw] rho(each stateSelect = StateSelect.never) "体心流体密度 [kg/m3]";
  Medium.SpecificInternalEnergy[Nw] IE(each stateSelect = StateSelect.never) "体心比内能 [J/kg]";
  Medium.DynamicViscosity[Nw] mu "体心动力粘度 [Pa.s]";
  Medium.SpecificHeatCapacity[Nw] cp "体心定压比热容 [J/(kg.K)]";
  Medium.MassFlowRate[Nw] m_flow_avg(each start = m_flow_start) "体心平均单管质量流量 [kg/s]";
  SI.Velocity[Nw] u "体心流速 [m/s]";
  SI.ReynoldsNumber[Nw] Re "体心平滑雷诺数 [-]";
  SI.Mass[Nw] M(each stateSelect = StateSelect.never) "控制体总流体质量（含 n_pipe）[kg]";
  SI.Energy[Nw] U_int(each stateSelect = StateSelect.never) "控制体总流体内能（含 n_pipe）[J]";
  SI.HeatFlowRate[Nw] Q_storage_cell "各控制体方程实际计入的流体储能率 [W]";
  SI.Temperature[Nw] T_wall(each start = T_wall_start) "壁面温度 [K]";
  SI.HeatFlowRate[Nw] Q "壁面流入流体的热流量（含 n_pipe）[W]";
  SI.CoefficientOfHeatTransfer[Nw] gamma_conv "体心对流传热系数 [W/(m2.K)]";
  SI.ThermalConductance[Nw] UA_conv "体心总对流热导 CF*gamma*n_pipe*P_heat*L_heat_cell [W/K]";

  //===========================================================================
  // 端口与聚合诊断变量（与 UpwindPipeChannel / IHX 契约精确对齐）
  //===========================================================================
  SI.EnthalpyFlowRate H_flow_in "portA 总焓流（进入管道为正，= H_flow[1]*n_pipe）[W]";
  SI.EnthalpyFlowRate H_flow_out "portB 总焓流（流出管道为正，= H_flow[N]*n_pipe）[W]";
  SI.Energy E_inv "全管流体总内能库存 Σ(rho*IE*V) [J]";
  SI.HeatFlowRate Q_storage "控制方程实际计入的流体总储能率 [W]";
  SI.SpecificEnthalpy h_in(stateSelect = StateSelect.never) "portA 端面实际流比焓 [J/kg]";
  SI.SpecificEnthalpy h_out(stateSelect = StateSelect.never) "portB 端面实际流比焓 [J/kg]";
  SI.Temperature T_in(stateSelect = StateSelect.never) "portA 端面实际流温度 [K]";
  SI.Temperature T_out(stateSelect = StateSelect.never) "portB 端面实际流温度 [K]";
  Medium.SpecificHeatCapacity cp_in "portA 端面实际流定压比热容 [J/(kg.K)]";
  Medium.SpecificHeatCapacity cp_out "portB 端面实际流定压比热容 [J/(kg.K)]";

initial equation
  // 仅对能量状态施加初始约束；严禁对动态动量 m_flow 施加 FixedInitial 防止 Index-2 过约束
  if energyDynamics == Dynamics.FixedInitial then
    if use_h_state then
      h = h_init;
    else
      T = T_init;
    end if;
  elseif energyDynamics == Dynamics.SteadyStateInitial then
    for i in 1:Nw loop
      Q_storage_cell[i] = 0.0;
    end for;
  end if;

equation
  // 参数与流向合法性护栏
  assert(
    momentumDynamics == Dynamics.SteadyState or momentumDynamics == Dynamics.DynamicFreeInitial,
    "pipe_upwind：momentumDynamics 当前仅支持 SteadyState 或 DynamicFreeInitial",
    level = AssertionLevel.error);
  assert(
    not wallHeatTransfer or L_heat > 0.0,
    "pipe_upwind：wallHeatTransfer=true 时 L_heat 必须 > 0；绝热请设 wallHeatTransfer=false",
    level = AssertionLevel.error);
  assert(
    allowFlowReversal or (m_flow[1] >= -1e-4 and m_flow[N] >= -1e-4),
    "pipe_upwind：allowFlowReversal=false 时检测到负向流量，结果无效",
    level = AssertionLevel.warning);

  //---------------------------------------------------------------------------
  // 1. 组分/示踪透传与条件热端口连接
  //---------------------------------------------------------------------------
  portA.Xi_outflow = inStream(portB.Xi_outflow);
  portB.Xi_outflow = inStream(portA.Xi_outflow);
  portA.C_outflow = inStream(portB.C_outflow);
  portB.C_outflow = inStream(portA.C_outflow);

  if wallHeatTransfer then
    connect(wall, heatTransfer.wall);
    Q = heatTransfer.Q;
    T_wall = heatTransfer.Tw;
    gamma_conv = heatTransfer.gamma;
    UA_conv = heatTransfer.UA_conv;
  else
    Q = zeros(Nw);
    T_wall = T;
    gamma_conv = zeros(Nw);
    UA_conv = zeros(Nw);
  end if;

  //---------------------------------------------------------------------------
  // 2. 体心热力学状态与物性（按 Medium.ThermoStates 自动分支，零跨界求导）
  //---------------------------------------------------------------------------
  for i in 1:Nw loop
    p_vol[i] = 0.5 * (p[i] + p[i + 1]);

    if use_h_state then
      states[i] = Medium.setState_phX(p_vol[i], h[i]);
      T[i] = Medium.temperature(states[i]);
    else
      states[i] = Medium.setState_pTX(p_vol[i], T[i]);
      h[i] = Medium.specificEnthalpy(states[i]);
    end if;

    rho[i] = Medium.density(states[i]);
    IE[i] = Medium.specificInternalEnergy(states[i]);
    mu[i] = Medium.dynamicViscosity(states[i]);
    cp[i] = Medium.specificHeatCapacityCp(states[i]);
    m_flow_avg[i] = 0.5 * (m_flow[i] + m_flow[i + 1]);
    u[i] = m_flow_avg[i] / (rho[i] * A[i]);
    Re[i] = sqrt((m_flow_avg[i] * Dhyd[i] / (A[i] * mu[i])) ^ 2 + 1.0);
    M[i] = rho[i] * V[i];
    U_int[i] = rho[i] * IE[i] * V[i];
  end for;

  //---------------------------------------------------------------------------
  // 3. 一阶迎风端面焓流（支持双向流 semiLinear 或纯正向流）
  //---------------------------------------------------------------------------
  if allowFlowReversal then
    H_flow[1] = semiLinear(m_flow[1], inStream(portA.h_outflow), h[1]);
    for j in 2:Nw loop
      H_flow[j] = semiLinear(m_flow[j], h[j - 1], h[j]);
    end for;
    H_flow[N] = semiLinear(m_flow[N], h[Nw], inStream(portB.h_outflow));
  else
    H_flow[1] = m_flow[1] * inStream(portA.h_outflow);
    for j in 2:N loop
      H_flow[j] = m_flow[j] * h[j - 1];
    end for;
  end if;

  //---------------------------------------------------------------------------
  // 4. 控制体质量、动量、能量守恒方程
  //---------------------------------------------------------------------------
  for i in 1:Nw loop
    // 质量守恒
    if massDynamics == Dynamics.SteadyState then
      0.0 = (m_flow[i] - m_flow[i + 1]) * n_pipe;
    else
      der(M[i]) = (m_flow[i] - m_flow[i + 1]) * n_pipe;
    end if;

    // 动量守恒（动态模式采用严格恒等式 rho*u == m_flow_avg/A，彻底消除 der(rho) 防 6180）
    if momentumDynamics == Dynamics.SteadyState then
      0.0 = p[i] - p[i + 1] - friction.dp[i];
    else
      der(m_flow_avg[i]) * L[i] / A[i] = p[i] - p[i + 1] - friction.dp[i];
    end if;

    // 能量守恒（严格有限体积通量差分；massDynamics=SteadyState 时直接对主状态求导采用定压不可压缩焓演化，消除虚假 h*der(rho)*V 源项与 Error 100）
    if energyDynamics == Dynamics.SteadyState then
      Q_storage_cell[i] = 0.0;
    elseif massDynamics == Dynamics.SteadyState then
      Q_storage_cell[i] = if use_h_state then M[i] * der(h[i]) else M[i] * cp[i] * der(T[i]);
    else
      Q_storage_cell[i] = der(U_int[i]);
    end if;
    Q_storage_cell[i] = (H_flow[i] - H_flow[i + 1]) * n_pipe + Q[i];
  end for;

  //---------------------------------------------------------------------------
  // 5. 端口与端面剖面诊断量（纯代数，不参与任何微分方程）
  //---------------------------------------------------------------------------
  H_flow_in = H_flow[1] * n_pipe;
  H_flow_out = H_flow[N] * n_pipe;
  E_inv = sum(U_int);
  Q_storage = sum(Q_storage_cell);

  if allowFlowReversal then
    h_in = noEvent(if m_flow[1] >= 0.0 then inStream(portA.h_outflow) else h[1]);
    h_out = noEvent(if m_flow[N] >= 0.0 then h[Nw] else inStream(portB.h_outflow));
    T_in = noEvent(if m_flow[1] >= 0.0 then
                     (if use_h_state then
                        Medium.temperature(Medium.setState_phX(p[1], inStream(portA.h_outflow)))
                      else
                        Medium.temperature_phX(p[1], inStream(portA.h_outflow), Medium.reference_X))
                   else
                     T[1]);
    T_out = noEvent(if m_flow[N] >= 0.0 then
                      T[Nw]
                    else
                      (if use_h_state then
                         Medium.temperature(Medium.setState_phX(p[N], inStream(portB.h_outflow)))
                       else
                         Medium.temperature_phX(p[N], inStream(portB.h_outflow), Medium.reference_X)));
    cp_in = noEvent(if m_flow[1] >= 0.0 then
                      (if use_h_state then
                         Medium.specificHeatCapacityCp(Medium.setState_phX(p[1], inStream(portA.h_outflow)))
                       else
                         Medium.specificHeatCapacityCp(Medium.setState_pTX(p[1], T_in)))
                    else
                      cp[1]);
    cp_out = noEvent(if m_flow[N] >= 0.0 then
                       cp[Nw]
                     else
                       (if use_h_state then
                          Medium.specificHeatCapacityCp(Medium.setState_phX(p[N], inStream(portB.h_outflow)))
                        else
                          Medium.specificHeatCapacityCp(Medium.setState_pTX(p[N], T_out))));

    h_face[1] = h_in;
    T_face[1] = T_in;
    for k in 2:Nw loop
      h_face[k] = noEvent(if m_flow[k] >= 0.0 then h[k - 1] else h[k]);
      T_face[k] = noEvent(if m_flow[k] >= 0.0 then T[k - 1] else T[k]);
    end for;
    h_face[N] = h_out;
    T_face[N] = T_out;
  else
    h_in = inStream(portA.h_outflow);
    h_out = h[Nw];
    T_in = if use_h_state then
             Medium.temperature(Medium.setState_phX(p[1], h_in))
           else
             Medium.temperature_phX(p[1], h_in, Medium.reference_X);
    T_out = T[Nw];
    cp_in = if use_h_state then
              Medium.specificHeatCapacityCp(Medium.setState_phX(p[1], h_in))
            else
              Medium.specificHeatCapacityCp(Medium.setState_pTX(p[1], T_in));
    cp_out = cp[Nw];

    h_face[1] = h_in;
    T_face[1] = T_in;
    for k in 2:Nw loop
      h_face[k] = h[k - 1];
      T_face[k] = T[k - 1];
    end for;
    h_face[N] = h_out;
    T_face[N] = T_out;
  end if;

  annotation(
    __MWORKS(version="26.1.3"),
    Diagram(coordinateSystem(extent = {{-100, -100}, {100, 100}}, grid = {2, 2})),
    Icon(
      coordinateSystem(extent = {{-100, -100}, {100, 100}}, grid = {2, 2}),
      graphics = {
        Rectangle(
          origin = {0, 0},
          lineColor = {0, 0, 128},
          fillColor = {85, 170, 255},
          fillPattern = FillPattern.HorizontalCylinder,
          extent = {{-100, 38.5}, {100, -38.5}},
          radius = 4.5),
        Line(
          origin = {-2, 0},
          points = {{-40, 0}, {40, 0}, {20, 10}, {40, 0}, {20, -10}},
          color = {0, 0, 0},
          thickness = 1),
        Text(
          extent = {{-80, -45}, {80, -75}},
          lineColor = {0, 0, 128},
          textString = "Upwind N=%N")}),
    Documentation(info="<html>
<h4>模型定位</h4>
<p><code>SFR_Stirling.Fluid.Pipes.pipe_upwind</code> 为一阶迎风体心有限体积液态金属管道模型，
与原生产管道 <code>pipe.mo</code> 完全独立（零修改既有文件），采用 <code>Nw = N - 1</code> 个体心控制体与
<code>N</code> 个端面通量，满足离散极值原理（DMP），彻底消除极低流量（如 1% 失流）下的奇偶空间振荡。</p>
<h4>关键设计</h4>
<ul>
<li><b>一阶迎风焓流</b>：默认 <code>allowFlowReversal=true</code> 使用 Modelica 标准 <code>semiLinear</code> + <code>inStream</code> 支持双向流，过零点焓流连续（分段导数，无跳变）；可置 <code>false</code> 切回纯正向轻量化模式（反向流触发预警）。注意 <code>energyDynamics=SteadyState</code> 不可用于零流非绝热工况。</li>
<li><b>全钠工质自动分支</b>：按 <code>Medium.ThermoStates</code> 自动判定——压焓介质（<code>Sodium</code>）以 <code>h</code> 为状态调 <code>setState_phX</code>；温压/查表介质（<code>ConstantPropertyLiquidSodium</code>、<code>Sodium_table</code>）以 <code>T</code> 为状态调 <code>setState_pTX</code>，彻底规避查表反演触发 <code>6180</code> 报错。</li>
<li><b>动量防 6180 与质量-能量守恒一致性</b>：<code>momentumDynamics</code> 支持 <code>SteadyState</code>（默认，Index-1）与 <code>DynamicFreeInitial</code>；动态动量采用恒等式 <code>der(m_flow_avg)*L/A = dp_net</code> 消去 <code>der(rho)</code>，默认搭配 <code>massDynamics=SteadyState</code> 切断二阶导数级联，同时能量方程直接对主状态求导切换为定压不可压缩焓演化（<code>M*der(h)</code> 或 <code>M*cp*der(T)</code>，消除变密度虚假 <code>h*der(rho)*V</code> 源项及参考焓零点依赖，并规避非状态求导编译器异常），统一由 <code>Q_storage</code> 输出方程实际储能率。</li>
<li><b>几何解耦、传热与流阻</b>：支持独立覆盖 <code>A_cross</code>、<code>P_heat</code> 与有效加热长度 <code>L_heat</code>（默认圆管向后兼容）；可替换体心子模型 <code>HeatTransfer</code>（<code>circle_Cell</code> / <code>core_Cell</code>）与 <code>Friction</code>（<code>Detail_Cell</code> 默认 C<sup>1</sup> 光滑 <code>WeishachSmooth</code> / <code>Constant_Cell</code>），零流摩擦压降采用 <code>u*u_abs_smooth</code> 严格还原 Hagen-Poiseuille 解析斜率，已接线 <code>CF_PressureLoss</code>，默认粗糙度 <code>2.5e-5 m</code>。</li>
</ul>
</html>"));
end pipe_upwind;
