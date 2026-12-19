within SFR_Stirling.Fluid.Pipes.test;
model test_pipe_upwind
  "pipe_upwind 独立综合测试台（纯 MSL 边界）：支持 3 种纯 MSL 钠工质切换、稳态/动态动量、1% 极低流量衰减消振与双向倒流平滑验证"
  import SI = Modelica.Units.SI;
  import Modelica.Constants;
  import Modelica.Fluid.Types.Dynamics;

  replaceable package Medium = SFR_Stirling.Media.Sodium.Sodium
    constrainedby Modelica.Media.Interfaces.PartialMedium
    "被测工质（默认变物性 Sodium；可 redeclare 为 ConstantPropertyLiquidSodium 或 Sodium_table）"
    annotation(choicesAllMatching = true);

  replaceable model HeatTransfer =
    SFR_Stirling.Fluid.Pipes.BaseClasses.HeatTransfer.circle_Cell
    constrainedby SFR_Stirling.Fluid.Pipes.BaseClasses.HeatTransfer.PartialCellHeatTransfer
    "壁面传热模型（circle_Cell / core_Cell）";

  replaceable model Friction =
    SFR_Stirling.Fluid.Pipes.BaseClasses.PressureDrop.Detail_Cell
    constrainedby SFR_Stirling.Fluid.Pipes.BaseClasses.PressureDrop.PartialCellPressureDrop
    "流阻压降模型（Detail_Cell / Constant_Cell）";

  // 工况配置
  parameter Integer N(min = 2) = 21 "端面数（控制体数 Nw = N - 1 = 20）";
  final parameter Integer Nw = N - 1 "控制体数";
  parameter Integer n_pipe(min = 1) = 5 "并联管数";
  parameter SI.Length L_total = 4.0 "管道总长 [m]";
  parameter SI.Length Dh = 0.02 "单管水力直径 [m]";
  parameter SI.MassFlowRate m_flow_nom = 10.0 "名义总入口质量流量 [kg/s]";
  parameter SI.Temperature T_in_nom = 723.15 "端口 A 入口温度（450 °C，安全落在 3 种钠介质温区内）[K]";
  parameter SI.Temperature T_rev_nom = 753.15 "端口 B 倒流回流温度（480 °C，避开 Sodium 粘度 773 K 贴边点）[K]";
  parameter SI.AbsolutePressure p_out = 3.0e5 "出口压力（3 bar，留足倒流全流压降正压裕度）[Pa]";
  parameter SI.HeatFlowRate Q_total = 6.0e5 "恒定总加热功率（使名义温升约 46 K，处于 450~496 °C 区间）[W]";

  // 测试模式开关
  parameter Boolean testLowFlowDecay = false "true=流量在 t=20s 起指数衰减至 1%（验证低流零振荡）";
  parameter Boolean testReversal = false "true=流量在 t=20~40s 从 +m_flow_nom 经 C1 光滑余弦反转至 -m_flow_nom（验证双向倒流与过零平滑）";
  parameter Boolean allowFlowReversal = true "透传给 pipe_upwind.allowFlowReversal";
  parameter Boolean useSmoothWeishach = true "透传给 pipe_upwind.useSmoothWeishach";
  parameter Dynamics momentumDynamics = Dynamics.SteadyState "透传给 pipe_upwind.momentumDynamics";
  parameter Dynamics energyDynamics = Dynamics.FixedInitial "透传给 pipe_upwind.energyDynamics";

  // MSL 系统环境（消除 outer system 警告）
  inner Modelica.Fluid.System system(allowFlowReversal = allowFlowReversal)
    annotation(Placement(transformation(origin = {-80, 80}, extent = {{-10, -10}, {10, 10}})));

  // 质量流量激励曲线（倒流采用 C1 光滑余弦过渡，消除 t=20/40 s 导数跳变）
  Modelica.Blocks.Sources.RealExpression m_flow_signal(
    y = if testReversal then
          (if time < 20.0 then m_flow_nom
           elseif time < 40.0 then m_flow_nom * cos(Constants.pi * (time - 20.0) / 20.0)
           else -m_flow_nom)
        elseif testLowFlowDecay then
          (if time < 20.0 then m_flow_nom
           else m_flow_nom * (0.01 + 0.99 * exp(-(time - 20.0) / 10.0)))
        else
          m_flow_nom)
    "入口总质量流量时程 [kg/s]"
    annotation(Placement(transformation(origin = {-80, 0}, extent = {{-10, -10}, {10, 10}})));

  // 纯 MSL 流体边界
  Modelica.Fluid.Sources.MassFlowSource_T inlet(
    redeclare package Medium = Medium,
    nPorts = 1,
    use_m_flow_in = true,
    T = T_in_nom)
    "入口（端口 A）：给定时变总流量与恒定入口温度"
    annotation(Placement(transformation(origin = {-45, 0}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Fluid.Sources.Boundary_pT outlet(
    redeclare package Medium = Medium,
    nPorts = 1,
    p = p_out,
    T = T_rev_nom)
    "出口（端口 B）：给定背压与倒流回流温度"
    annotation(Placement(transformation(origin = {55, 0}, extent = {{10, -10}, {-10, 10}})));

  // 被测组件：一阶迎风管道
  SFR_Stirling.Fluid.Pipes.pipe_upwind pipe1(
    redeclare package Medium = Medium,
    redeclare model HeatTransfer = HeatTransfer,
    redeclare model Friction = Friction,
    N = N,
    n_pipe = n_pipe,
    L_total = L_total,
    Dh = Dh,
    height_ab = 0.0,
    wallHeatTransfer = true,
    allowFlowReversal = allowFlowReversal,
    useSmoothWeishach = useSmoothWeishach,
    momentumDynamics = momentumDynamics,
    energyDynamics = energyDynamics,
    p_start = p_out,
    initFromEnthalpy = false,
    T_start = T_in_nom,
    T_wall_start = T_in_nom,
    m_flow_start = m_flow_nom / n_pipe)
    "被测一阶迎风体心管道"
    annotation(Placement(transformation(origin = {5, 0}, extent = {{-10, -10}, {10, 10}})));

  // 均布恒定壁面加热（在倒流或极低流测试中同步缩减功率防超温，保证过零峰值落在 Sodium_table <= 923.15 K 温区内）
  Modelica.Thermal.HeatTransfer.Sources.FixedHeatFlow heat[Nw](
    each Q_flow = (if testLowFlowDecay then 0.02 * Q_total elseif testReversal then 0.25 * Q_total else Q_total) / Nw)
    "均布壁面加热源"
    annotation(Placement(transformation(origin = {5, 45}, extent = {{-10, -10}, {10, 10}})));

  // 实时诊断量
  SI.HeatFlowRate Q_wall_tot "实际壁面输入总热流 [W]";
  SI.HeatFlowRate Q_h_net "出口-入口净焓流差 H_flow_out - H_flow_in [W]";
  SI.HeatFlowRate Q_storage "管道控制方程实际计入的流体总储能率 [W]";
  SI.HeatFlowRate Q_closure_err "瞬时能量闭合残差 Q_wall_tot - Q_h_net - Q_storage [W]";
  Real Q_closure_rel "相对瞬时能量闭合残差 [-]";
  SI.MassFlowRate m_closure_err "瞬时质量守恒闭合残差（净流入管道质量流 - 质量贮存率）[kg/s]";
  SI.Temperature T_cell_min "全管体心最低温度 [K]";
  SI.Temperature T_cell_max "全管体心最高温度 [K]";
  SI.Pressure dp_total "全管总压降 p[1] - p[N] [Pa]";
  Real Re_avg "全管平均雷诺数 [-]";

equation
  assert(
    not (testReversal and testLowFlowDecay),
    "test_pipe_upwind：testReversal 与 testLowFlowDecay 不可同时为 true",
    level = AssertionLevel.error);
  assert(
    not testReversal or allowFlowReversal,
    "test_pipe_upwind：testReversal=true 时必须开启 allowFlowReversal=true",
    level = AssertionLevel.error);

  connect(m_flow_signal.y, inlet.m_flow_in)
    annotation(Line(points = {{-69, 0}, {-57, 0}}, color = {0, 0, 127}));
  connect(inlet.ports[1], pipe1.portA)
    annotation(Line(points = {{-35, 0}, {-5, 0}}, color = {0, 127, 255}));
  connect(pipe1.portB, outlet.ports[1])
    annotation(Line(points = {{15, 0}, {45, 0}}, color = {0, 127, 255}));
  for i in 1:Nw loop
    connect(heat[i].port, pipe1.wall[i])
      annotation(Line(points = {{5, 35}, {5, 10}}, color = {191, 0, 0}));
  end for;

  Q_wall_tot = sum(pipe1.Q);
  Q_h_net = pipe1.H_flow_out - pipe1.H_flow_in;
  Q_storage = pipe1.Q_storage;
  Q_closure_err = Q_wall_tot - Q_h_net - Q_storage;
  Q_closure_rel = Q_closure_err / max(abs(Q_wall_tot), 1.0);
  m_closure_err = -(inlet.ports[1].m_flow + outlet.ports[1].m_flow)
    - (if pipe1.massDynamics == Dynamics.SteadyState then 0.0 else der(sum(pipe1.M)));
  T_cell_min = min(pipe1.T);
  T_cell_max = max(pipe1.T);
  dp_total = pipe1.p[1] - pipe1.p[N];
  Re_avg = sum(pipe1.Re) / Nw;

  annotation(
    __MWORKS(version="26.1.3"),
    experiment(
      Algorithm = Dassl,
      InlineIntegrator = false,
      InlineStepSize = false,
      Interval = 0.1,
      StartTime = 0,
      StopTime = 100,
      StoreEventValue = 0,
      Tolerance = 1e-5),
    Diagram(coordinateSystem(extent = {{-100, -100}, {100, 100}}, grid = {2, 2})));
end test_pipe_upwind;
