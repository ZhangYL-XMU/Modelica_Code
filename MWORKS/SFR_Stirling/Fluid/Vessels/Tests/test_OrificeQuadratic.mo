within SFR_Stirling.Fluid.Vessels.Tests;
model test_OrificeQuadratic
  "二次律节流孔单测"
  import SI = Modelica.Units.SI;
  import Modelica.Constants;

  package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA;

  parameter Real K_test = 9.08 "测试阻力系数 K [-]";
  parameter SI.Area A_test = 10.0537e-4 "单盒参考流通面积 [m2]";
  parameter Integer n_par = 31 "并联组件数";
  parameter SI.MassFlowRate m_nom = 64.0 "名义总质量流量 [kg/s]";

  inner Modelica.Fluid.System system(allowFlowReversal = true)
    annotation(Placement(transformation(origin = {-80, 60}, extent = {{-10, -10}, {10, 10}})));

  // t=10~50 s 由 +m_nom 光滑余弦过零反转至 -m_nom
  Modelica.Blocks.Sources.RealExpression m_flow_sig(
    y = if time < 10.0 then m_nom
        elseif time < 50.0 then m_nom * cos(Constants.pi * (time - 10.0) / 40.0)
        else -m_nom)
    annotation(Placement(transformation(origin = {-80, 0}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Fluid.Sources.MassFlowSource_T src(
    redeclare package Medium = Medium,
    nPorts = 1,
    use_m_flow_in = true,
    T = 713.15)
    annotation(Placement(transformation(origin = {-40, 0}, extent = {{-10, -10}, {10, 10}})));

  SFR_Stirling.Fluid.Vessels.OrificeQuadratic orifice(
    redeclare package Medium = Medium,
    K = K_test,
    A_ref = A_test,
    n_parallel = n_par)
    annotation(Placement(transformation(origin = {0, 0}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Fluid.Sources.Boundary_pT sink(
    redeclare package Medium = Medium,
    nPorts = 1,
    p = 2.0e5,
    T = 763.15)
    annotation(Placement(transformation(origin = {50, 0}, extent = {{10, -10}, {-10, 10}})));

  SI.Pressure dp_analytic "无正则化理论二次压降 [Pa]";
  SI.Pressure dp_err "压降绝对误差 [Pa]";

equation
  connect(m_flow_sig.y, src.m_flow_in);
  connect(src.ports[1], orifice.port_a);
  connect(orifice.port_b, sink.ports[1]);

  dp_analytic = (K_test / (2.0 * orifice.rho_in * A_test * A_test))
                * orifice.m_flow_single * abs(orifice.m_flow_single);
  dp_err = orifice.dp - dp_analytic;

  annotation(
    __MWORKS(version = "26.6.0"),
    Diagram(coordinateSystem(extent = {{-100, -60}, {80, 80}}, grid = {2, 2})),
    experiment(
      Algorithm = Dassl,
      InlineIntegrator = false,
      InlineStepSize = false,
      Interval = 0.2,
      StartTime = 0,
      StopTime = 60,
      StoreEventValue = 0,
      Tolerance = 0.0001));
end test_OrificeQuadratic;
