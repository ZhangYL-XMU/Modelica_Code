within SFR_Stirling.Fluid.Vessels;
model OrificeQuadratic
  "二次律节流孔"
  import SI = Modelica.Units.SI;

  replaceable package Medium = Modelica.Media.Interfaces.PartialMedium
    annotation(choicesAllMatching = true);

  Modelica.Fluid.Interfaces.FluidPort_a port_a(redeclare package Medium = Medium)
    "流体入口端口"
    annotation(Placement(transformation(extent = {{-110, -10}, {-90, 10}})));
  Modelica.Fluid.Interfaces.FluidPort_b port_b(redeclare package Medium = Medium)
    "流体出口端口"
    annotation(Placement(transformation(extent = {{90, -10}, {110, 10}})));

  parameter Real K(min = 0.0) = 1.0 "局部节流阻力系数 K [-]"
    annotation(Dialog(group = "流阻参数"));
  parameter SI.Area A_ref(min = 1e-12) = 10.0537e-4 "单组件参考流通截面积 [m2]"
    annotation(Dialog(group = "流阻参数"));
  parameter Integer n_parallel(min = 1) = 1 "并联组件数（单盒流量 = port_a.m_flow / n_parallel）"
    annotation(Dialog(group = "流阻参数"));
  parameter SI.MassFlowRate m_flow_small(min = 1e-9) = 1.0e-4 "零流光滑正则化单盒小流量阈值 [kg/s]"
    annotation(Dialog(tab = "高级", group = "数值正则化"));

  SI.MassFlowRate m_flow_single "单组件质量流量 [kg/s]";
  SI.SpecificEnthalpy h_up(stateSelect = StateSelect.never) "迎风入口比焓 [J/kg]";
  SI.Density rho_in(stateSelect = StateSelect.never) "入口流体密度 [kg/m3]";
  SI.Velocity u_ref "参考流速 [m/s]";
  SI.Pressure dp "孔板压降 p_a - p_b [Pa]";

equation
  port_a.m_flow + port_b.m_flow = 0.0;
  m_flow_single = port_a.m_flow / n_parallel;

  // 迎风比焓与不可压缩密度查询（采用 Medium.p_default 避免压力代数环）
  h_up = noEvent(if port_a.m_flow >= 0.0 then inStream(port_a.h_outflow) else inStream(port_b.h_outflow));
  rho_in = Medium.density(Medium.setState_phX(Medium.p_default, h_up));
  u_ref = m_flow_single / (rho_in * A_ref);

  // 光滑双向二次律压降（零流处严格正定导数，杜绝奇异雅可比）
  dp = port_a.p - port_b.p;
  dp = (K / (2.0 * rho_in * A_ref * A_ref)) * m_flow_single * sqrt(m_flow_single * m_flow_single + m_flow_small * m_flow_small);

  // 流变量交叉透传
  port_a.h_outflow = inStream(port_b.h_outflow);
  port_b.h_outflow = inStream(port_a.h_outflow);
  port_a.Xi_outflow = inStream(port_b.Xi_outflow);
  port_b.Xi_outflow = inStream(port_a.Xi_outflow);
  port_a.C_outflow = inStream(port_b.C_outflow);
  port_b.C_outflow = inStream(port_a.C_outflow);

  annotation(
    __MWORKS(version = "26.6.0"),
    defaultComponentName = "orifice",
    Icon(
      coordinateSystem(extent = {{-100, -100}, {100, 100}}, grid = {2, 2}),
      graphics = {
        Line(points = {{-80, 0}, {-25, 0}}, color = {0, 0, 255}, thickness = 2),
        Line(points = {{25, 0}, {80, 0}}, color = {0, 0, 255}, thickness = 2),
        Polygon(
          points = {{-25, 45}, {0, 12}, {25, 45}, {-25, 45}},
          lineColor = {0, 0, 255},
          fillColor = {170, 213, 255},
          fillPattern = FillPattern.Solid),
        Polygon(
          points = {{-25, -45}, {0, -12}, {25, -45}, {-25, -45}},
          lineColor = {0, 0, 255},
          fillColor = {170, 213, 255},
          fillPattern = FillPattern.Solid),
        Text(
          origin = {0, -80},
          extent = {{-150, 20}, {150, -20}},
          lineColor = {0, 0, 255},
          textString = "%name")}),
    Diagram(coordinateSystem(preserveAspectRatio = false)));
end OrificeQuadratic;
