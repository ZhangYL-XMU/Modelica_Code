within SFR_Stirling.Fluid.Machines.Tests;
model Test_ALIP_HighTemp
  "ALIP高温工况单测"
  import SI = Modelica.Units.SI;
  import Modelica.Fluid.Types.Dynamics;

  package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA;

  parameter SI.MassFlowRate m_flow_nom = 107.4345 "恒定额定质量流量 [kg/s]";
  parameter SI.Pressure p_out_nom = 3.5e5 "出口背压 [Pa]";

  inner Modelica.Fluid.System system(allowFlowReversal = true)
    annotation(Placement(transformation(origin = {-85, 85}, extent = {{-10, -10}, {10, 10}})));

  // 支路1：420 °C (693.15 K)
  Modelica.Fluid.Sources.MassFlowSource_T in_420(redeclare package Medium = Medium, nPorts = 1, m_flow = m_flow_nom, T = 693.15)
    annotation(Placement(transformation(origin = {-55, 50}, extent = {{-10, -10}, {10, 10}})));
  SFR_Stirling.Fluid.Machines.ElectromagneticPump_ALIP alip_420(
    redeclare package Medium = Medium, T_start = 693.15, p_start = 1.0e5, m_flow_start = m_flow_nom)
    annotation(Placement(transformation(origin = {0, 50}, extent = {{-15, -15}, {15, 15}})));
  Modelica.Fluid.Sources.Boundary_pT out_420(redeclare package Medium = Medium, nPorts = 1, p = p_out_nom, T = 693.15)
    annotation(Placement(transformation(origin = {55, 50}, extent = {{10, -10}, {-10, 10}})));

  // 支路2：500 °C (773.15 K，介质设计温度)
  Modelica.Fluid.Sources.MassFlowSource_T in_500(redeclare package Medium = Medium, nPorts = 1, m_flow = m_flow_nom, T = 773.15)
    annotation(Placement(transformation(origin = {-55, 0}, extent = {{-10, -10}, {10, 10}})));
  SFR_Stirling.Fluid.Machines.ElectromagneticPump_ALIP alip_500(
    redeclare package Medium = Medium, T_start = 773.15, p_start = 1.0e5, m_flow_start = m_flow_nom)
    annotation(Placement(transformation(origin = {0, 0}, extent = {{-15, -15}, {15, 15}})));
  Modelica.Fluid.Sources.Boundary_pT out_500(redeclare package Medium = Medium, nPorts = 1, p = p_out_nom, T = 773.15)
    annotation(Placement(transformation(origin = {55, 0}, extent = {{10, -10}, {-10, 10}})));

  // 支路3：550 °C (823.15 K，额定压力下最高唧送温度)
  Modelica.Fluid.Sources.MassFlowSource_T in_550(redeclare package Medium = Medium, nPorts = 1, m_flow = m_flow_nom, T = 823.15)
    annotation(Placement(transformation(origin = {-55, -50}, extent = {{-10, -10}, {10, 10}})));
  SFR_Stirling.Fluid.Machines.ElectromagneticPump_ALIP alip_550(
    redeclare package Medium = Medium, T_start = 823.15, p_start = 1.0e5, m_flow_start = m_flow_nom)
    annotation(Placement(transformation(origin = {0, -50}, extent = {{-15, -15}, {15, 15}})));
  Modelica.Fluid.Sources.Boundary_pT out_550(redeclare package Medium = Medium, nPorts = 1, p = p_out_nom, T = 823.15)
    annotation(Placement(transformation(origin = {55, -50}, extent = {{10, -10}, {-10, 10}})));

  // 相对 420 °C 的压升衰减率诊断
  Real dp_ratio_500 "500 °C / 420 °C 净压升比 [-]";
  Real dp_ratio_550 "550 °C / 420 °C 净压升比 [-]";

equation
  connect(in_420.ports[1], alip_420.port_a)
    annotation(Line(points = {{-45, 50}, {-15, 50}}, color = {0, 127, 255}));
  connect(alip_420.port_b, out_420.ports[1])
    annotation(Line(points = {{15, 50}, {45, 50}}, color = {0, 127, 255}));

  connect(in_500.ports[1], alip_500.port_a)
    annotation(Line(points = {{-45, 0}, {-15, 0}}, color = {0, 127, 255}));
  connect(alip_500.port_b, out_500.ports[1])
    annotation(Line(points = {{15, 0}, {45, 0}}, color = {0, 127, 255}));

  connect(in_550.ports[1], alip_550.port_a)
    annotation(Line(points = {{-45, -50}, {-15, -50}}, color = {0, 127, 255}));
  connect(alip_550.port_b, out_550.ports[1])
    annotation(Line(points = {{15, -50}, {45, -50}}, color = {0, 127, 255}));

  dp_ratio_500 = alip_500.dp_net / max(alip_420.dp_net, 1.0);
  dp_ratio_550 = alip_550.dp_net / max(alip_420.dp_net, 1.0);

  annotation(
    __MWORKS(version = "26.6.0"),
    experiment(StopTime = 20.0, Interval = 0.5, Tolerance = 1e-6),
    Diagram(coordinateSystem(preserveAspectRatio = false, extent = {{-100, -100}, {100, 100}})));
end Test_ALIP_HighTemp;
