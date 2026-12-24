within SFR_Stirling.Fluid.Machines.Tests;
model Test_ALIP_QH_Curve
  "ALIP扬程曲线单测"
  import SI = Modelica.Units.SI;
  import Modelica.Fluid.Types.Dynamics;

  package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA;

  parameter SI.Temperature T_in_nom = 693.15 "扫频基准温度（420 °C）[K]";
  parameter SI.Velocity v_min = -5.0 "扫描起始流速（反向倒流）[m/s]";
  parameter SI.Velocity v_max = 15.6 "扫描终止流速（1.3 * v_s = 15.6 m/s 超同步）[m/s]";
  parameter SI.Time t_sweep = 100.0 "线性扫描总时长 [s]";
  parameter SI.Density rho_ref = Medium.density(Medium.setState_pTX(2.0e5, T_in_nom, Medium.reference_X))
    "参考钠密度 [kg/m3]";

  inner Modelica.Fluid.System system(allowFlowReversal = true)
    annotation(Placement(transformation(origin = {-80, 80}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.RealExpression m_flow_sweep(
    y = rho_ref * alip.A_f * (v_min + (v_max - v_min) * min(max(time / t_sweep, 0.0), 1.0)))
    "全象限线性流速扫描对应质量流量 [kg/s]"
    annotation(Placement(transformation(origin = {-80, 0}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Fluid.Sources.MassFlowSource_T inlet(
    redeclare package Medium = Medium,
    nPorts = 1,
    use_m_flow_in = true,
    T = T_in_nom)
    "入口变流量源"
    annotation(Placement(transformation(origin = {-45, 0}, extent = {{-10, -10}, {10, 10}})));

  SFR_Stirling.Fluid.Machines.ElectromagneticPump_ALIP alip(
    redeclare package Medium = Medium,
    nParallel = 1,
    momentumDynamics = Dynamics.SteadyState,
    energyDynamics = Dynamics.FixedInitial,
    includeJouleHeating = false,
    includeFrictionHeating = false,
    p_start = 2.0e5,
    T_start = T_in_nom,
    m_flow_start = rho_ref * (Modelica.Constants.pi * 0.250 * 0.020) * v_min)
    "被测 ALIP（等温关闭自加热，获得严格等温 420 °C 全象限特性曲线）"
    annotation(Placement(transformation(origin = {5, 0}, extent = {{-15, -15}, {15, 15}})));

  Modelica.Fluid.Sources.Boundary_pT outlet(
    redeclare package Medium = Medium,
    nPorts = 1,
    p = 1.5e6,
    T = T_in_nom)
    "出口高压背压（保证全象限包括倒流/堵转入口均维持正压）"
    annotation(Placement(transformation(origin = {55, 0}, extent = {{10, -10}, {-10, 10}})));

  Real P_balance_rel_err "全象限功率守恒相对残差 [-]";

equation
  connect(m_flow_sweep.y, inlet.m_flow_in)
    annotation(Line(points = {{-69, 0}, {-57, 0}}, color = {0, 0, 127}));
  connect(inlet.ports[1], alip.port_a)
    annotation(Line(points = {{-35, 0}, {-10, 0}}, color = {0, 127, 255}));
  connect(alip.port_b, outlet.ports[1])
    annotation(Line(points = {{20, 0}, {45, 0}}, color = {0, 127, 255}));

  P_balance_rel_err = abs(alip.P_balance_err) / max(abs(alip.P_in), 1.0);

  annotation(
    __MWORKS(version = "26.6.0"),
    experiment(StopTime = 100.0, Interval = 0.2, Tolerance = 1e-6),
    Diagram(coordinateSystem(preserveAspectRatio = false, extent = {{-100, -100}, {100, 100}})));
end Test_ALIP_QH_Curve;
