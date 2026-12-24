within SFR_Stirling.Fluid.Machines.Tests;
model Test_ALIP_RatedPoint
  "ALIP额定点单测"
  import SI = Modelica.Units.SI;
  import Modelica.Fluid.Types.Dynamics;

  package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA;

  parameter SI.Temperature T_in_nom = 693.15 "额定钠温（420 °C）[K]";
  parameter SI.MassFlowRate m_flow_nom = 107.4345 "额定质量流量（452 m3/h @ 420 °C）[kg/s]";
  parameter SI.Pressure p_out_nom = 3.5e5 "出口背压（使入口约 1.0 bar、最高压 3.5 bar <= 5 bar）[Pa]";

  inner Modelica.Fluid.System system(allowFlowReversal = true)
    annotation(Placement(transformation(origin = {-80, 80}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Fluid.Sources.MassFlowSource_T inlet(
    redeclare package Medium = Medium,
    nPorts = 1,
    m_flow = m_flow_nom,
    T = T_in_nom)
    "入口定质量流量源"
    annotation(Placement(transformation(origin = {-55, 0}, extent = {{-10, -10}, {10, 10}})));

  SFR_Stirling.Fluid.Machines.ElectromagneticPump_ALIP alip(
    redeclare package Medium = Medium,
    nParallel = 1,
    momentumDynamics = Dynamics.SteadyState,
    energyDynamics = Dynamics.FixedInitial,
    p_start = 1.0e5,
    T_start = T_in_nom,
    m_flow_start = m_flow_nom)
    "被测 ALIP 电磁泵（默认单台标定参数）"
    annotation(Placement(transformation(origin = {0, 0}, extent = {{-15, -15}, {15, 15}})));

  Modelica.Fluid.Sources.Boundary_pT outlet(
    redeclare package Medium = Medium,
    nPorts = 1,
    p = p_out_nom,
    T = T_in_nom)
    "出口定压边界"
    annotation(Placement(transformation(origin = {55, 0}, extent = {{10, -10}, {-10, 10}})));

  // 关键验证观测变量
  SI.Pressure dp_net_err "净压升相对 0.25 MPa 偏差 [Pa]";
  Real dp_net_rel_err "净压升相对 0.25 MPa 相对误差 [-]";
  Real P_balance_rel_err "电-磁-机械功率守恒相对残差 [-]";
  SI.TemperatureDifference dT_pump "泵内焦耳+摩阻温升 T_cell - T_in_nom [K]";

equation
  connect(inlet.ports[1], alip.port_a)
    annotation(Line(points = {{-45, 0}, {-15, 0}}, color = {0, 127, 255}));
  connect(alip.port_b, outlet.ports[1])
    annotation(Line(points = {{15, 0}, {45, 0}}, color = {0, 127, 255}));

  dp_net_err = alip.dp_net - 2.5e5;
  dp_net_rel_err = dp_net_err / 2.5e5;
  P_balance_rel_err = abs(alip.P_balance_err) / max(abs(alip.P_in), 1.0);
  dT_pump = alip.T_cell - T_in_nom;

  annotation(
    __MWORKS(version = "26.6.0"),
    experiment(StopTime = 20.0, Interval = 0.2, Tolerance = 1e-6),
    Diagram(coordinateSystem(preserveAspectRatio = false, extent = {{-100, -100}, {100, 100}})));
end Test_ALIP_RatedPoint;
