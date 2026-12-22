within SFR_Stirling.Fluid.Pipes.Tests;
model test_Subchannel_Cells
  "子通道传热压降单测"
  import SI = Modelica.Units.SI;
  import Modelica.Constants;
  import Modelica.Fluid.Types.Dynamics;

  package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA;

  parameter Integer N = 11 "流体端面数（体心数 Nw = 10）";
  final parameter Integer Nw = N - 1;
  parameter Integer n_assy = 36 "并联燃料组件数";
  parameter SI.Length L_active = 1.1 "燃料活性区长度 [m]";
  parameter SI.Length Dh_bundle = 0.0026246 "61 棒束真实水力直径 [m]";
  parameter SI.Area A_flow_assy = 10.0537e-4 "单盒真实净流通面积（含螺旋绕丝倾角修正）[m2]";
  parameter SI.Length P_heat_assy = 1.14982 "单盒真实加热周长 61*pi*0.006 [m]";
  parameter SI.MassFlowRate m_flow_rated = 74.45 "额定通道总流量（约 2.068 kg/s/盒）[kg/s]";
  parameter SI.HeatFlowRate Q_rated = 9.61e6 "额定通道总加热功率 [W]";
  parameter SI.Temperature T_in = 713.15 "入口温度（440 ℃）[K]";
  parameter SI.AbsolutePressure p_out = 2.0e5 "出口背压 [Pa]";

  inner Modelica.Fluid.System system(allowFlowReversal = true)
    annotation(Placement(transformation(origin = {-80, 80}, extent = {{-10, -10}, {10, 10}})));

  // t=20~80 s 将流量由 100% 降至 5%，同步按比例降功率检验全流态单调性
  Modelica.Blocks.Sources.RealExpression m_flow_sig(
    y = if time < 20.0 then m_flow_rated
        elseif time < 80.0 then m_flow_rated * (1.0 - 0.95 * (time - 20.0) / 60.0)
        else 0.05 * m_flow_rated)
    annotation(Placement(transformation(origin = {-90, 20}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.RealExpression q_seg_sig(
    y = (if time < 20.0 then Q_rated
         elseif time < 80.0 then Q_rated * (1.0 - 0.95 * (time - 20.0) / 60.0)
         else 0.05 * Q_rated) / Nw)
    annotation(Placement(transformation(origin = {-90, -40}, extent = {{-10, -10}, {10, 10}})));

  // 支路 1：CTS（带单调过渡修正）+ Mikityuk
  Modelica.Fluid.Sources.MassFlowSource_T in_cts(
    redeclare package Medium = Medium, nPorts = 1, use_m_flow_in = true, T = T_in)
    annotation(Placement(transformation(origin = {-45, 30}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Fluid.Sources.Boundary_pT out_cts(
    redeclare package Medium = Medium, nPorts = 1, p = p_out, T = 823.15)
    annotation(Placement(transformation(origin = {55, 30}, extent = {{10, -10}, {-10, 10}})));
  SFR_Stirling.Fluid.Pipes.pipe_upwind pipe_cts(
    redeclare package Medium = Medium,
    redeclare model HeatTransfer = SFR_Stirling.Fluid.Pipes.BaseClasses.HeatTransfer.Mikityuk_Cell,
    redeclare model Friction = SFR_Stirling.Fluid.Pipes.BaseClasses.PressureDrop.CTS_Cell,
    N = N,
    n_pipe = n_assy,
    L_total = L_active,
    L_heat = L_active,
    Dh = Dh_bundle,
    A_cross = A_flow_assy,
    P_heat = P_heat_assy,
    height_ab = -L_active,
    wallHeatTransfer = true,
    momentumDynamics = Dynamics.SteadyState,
    energyDynamics = Dynamics.FixedInitial,
    initFromEnthalpy = false,
    T_start = 768.15,
    m_flow_start = m_flow_rated / n_assy)
    annotation(Placement(transformation(origin = {5, 30}, extent = {{-15, -10}, {15, 10}})));
  Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow heat_cts[Nw]
    annotation(Placement(transformation(origin = {5, 60}, extent = {{-6, -6}, {6, 6}})));

  // 支路 2：Rehme 全流态单式对照 + Mikityuk
  Modelica.Fluid.Sources.MassFlowSource_T in_rehme(
    redeclare package Medium = Medium, nPorts = 1, use_m_flow_in = true, T = T_in)
    annotation(Placement(transformation(origin = {-45, -30}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Fluid.Sources.Boundary_pT out_rehme(
    redeclare package Medium = Medium, nPorts = 1, p = p_out, T = 823.15)
    annotation(Placement(transformation(origin = {55, -30}, extent = {{10, -10}, {-10, 10}})));
  SFR_Stirling.Fluid.Pipes.pipe_upwind pipe_rehme(
    redeclare package Medium = Medium,
    redeclare model HeatTransfer = SFR_Stirling.Fluid.Pipes.BaseClasses.HeatTransfer.Mikityuk_Cell,
    redeclare model Friction = SFR_Stirling.Fluid.Pipes.BaseClasses.PressureDrop.CTS_Cell(useRehme = true),
    N = N,
    n_pipe = n_assy,
    L_total = L_active,
    L_heat = L_active,
    Dh = Dh_bundle,
    A_cross = A_flow_assy,
    P_heat = P_heat_assy,
    height_ab = -L_active,
    wallHeatTransfer = true,
    momentumDynamics = Dynamics.SteadyState,
    energyDynamics = Dynamics.FixedInitial,
    initFromEnthalpy = false,
    T_start = 768.15,
    m_flow_start = m_flow_rated / n_assy)
    annotation(Placement(transformation(origin = {5, -30}, extent = {{-15, -10}, {15, 10}})));
  Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow heat_rehme[Nw]
    annotation(Placement(transformation(origin = {5, -60}, extent = {{-6, -6}, {6, 6}})));

  // 关键诊断观测
  SI.Pressure dp_fric_cts "CTS 活性段总摩擦压降 [Pa]";
  SI.Pressure dp_fric_rehme "Rehme 活性段总摩擦压降 [Pa]";
  SI.Temperature dT_film_mid "中段对流膜温差 T_wall[5]-T[5] [K]";
  Real energy_closure_err "CTS 通道瞬时能量守恒相对残差 [-]";

equation
  connect(m_flow_sig.y, in_cts.m_flow_in);
  connect(m_flow_sig.y, in_rehme.m_flow_in);
  connect(in_cts.ports[1], pipe_cts.portA);
  connect(pipe_cts.portB, out_cts.ports[1]);
  connect(in_rehme.ports[1], pipe_rehme.portA);
  connect(pipe_rehme.portB, out_rehme.ports[1]);

  for i in 1:Nw loop
    connect(q_seg_sig.y, heat_cts[i].Q_flow);
    connect(heat_cts[i].port, pipe_cts.wall[i]);
    connect(q_seg_sig.y, heat_rehme[i].Q_flow);
    connect(heat_rehme[i].port, pipe_rehme.wall[i]);
  end for;

  dp_fric_cts = sum(pipe_cts.friction.Dpf);
  dp_fric_rehme = sum(pipe_rehme.friction.Dpf);
  dT_film_mid = pipe_cts.T_wall[5] - pipe_cts.T[5];
  energy_closure_err = (pipe_cts.H_flow_in - pipe_cts.H_flow_out + sum(pipe_cts.Q) - pipe_cts.Q_storage) / Q_rated;

  annotation(
    __MWORKS(version = "26.6.0"),
    Diagram(coordinateSystem(extent = {{-110, -90}, {90, 100}}, grid = {2, 2})),
    experiment(
      Algorithm = Dassl,
      InlineIntegrator = false,
      InlineStepSize = false,
      Interval = 0.5,
      StartTime = 0,
      StopTime = 100,
      StoreEventValue = 0,
      Tolerance = 0.0001));
end test_Subchannel_Cells;
