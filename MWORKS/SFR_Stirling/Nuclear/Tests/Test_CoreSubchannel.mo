within SFR_Stirling.Nuclear.Tests;
model Test_CoreSubchannel
  "5通道堆芯单测"
  import SI = Modelica.Units.SI;

  inner Modelica.Fluid.System system(allowFlowReversal = true)
    annotation(Placement(transformation(origin = {-130, 100}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Fluid.Sources.MassFlowSource_T inletSource(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    nPorts = 1,
    m_flow = 280.6,
    T = 713.15)
    "额定堆芯入口边界（280.6 kg/s, 440 ℃）"
    annotation(Placement(transformation(origin = {-100, -90}, extent = {{-12, -12}, {12, 12}})));

  SFR_Stirling.Fluid.Vessels.MixingVolume lowerPlenum(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    nPorts_a = 1,
    nPorts_b = 5,
    V = 0.5,
    T_start = 713.15)
    "下腔室联箱（小容积快速达稳）"
    annotation(Placement(transformation(origin = {0, -90}, extent = {{-14, -14}, {14, 14}}, rotation = 90)));

  SFR_Stirling.Nuclear.CoreSubchannel core(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    m_flow_nom = 280.6,
    bypassFraction = 0.08,
    T_in_start = 713.15,
    T_out_start = 825.86)
    "5 通道钠冷快堆堆芯子系统"
    annotation(Placement(transformation(origin = {0, 0}, extent = {{-32, -32}, {32, 32}})));

  SFR_Stirling.Fluid.Vessels.MixingVolume upperPlenum(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    nPorts_a = 5,
    nPorts_b = 1,
    V = 0.5,
    T_start = 825.86)
    "上腔室混合联箱（小容积快速达稳）"
    annotation(Placement(transformation(origin = {0, 90}, extent = {{-14, -14}, {14, 14}}, rotation = 90)));

  Modelica.Fluid.Sources.Boundary_pT outletSink(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    nPorts = 1,
    p = 1.0e5,
    T = 825.86)
    "堆芯出口定压边界（0.1 MPa）"
    annotation(Placement(transformation(origin = {100, 90}, extent = {{12, -12}, {-12, 12}})));

  Modelica.Blocks.Sources.Constant Q_ch_const[4](
    k = {40.0e6 * 0.2237, 40.0e6 * 0.3452, 40.0e6 * 0.2402, 40.0e6 * 0.1909})
    "4 燃料区额定 40 MW 功率分配输入"
    annotation(Placement(transformation(origin = {-100, 0}, extent = {{-12, -12}, {12, 12}})));

  // 稳态验收诊断量
  SI.MassFlowRate m_flow_sum "5 通道质量流量总和 [kg/s]";
  Real bypass_pct "旁流流量百分比 [%]";
  SI.Temperature T_plenum_out_C "上腔室混合出口温度 [degC]";
  SI.Temperature T_mix_out_C "堆芯出口流量加权混合温度 [degC]";
  SI.Temperature T_fuel_max_C "全堆芯燃料中心最高温度 [degC]";
  SI.Temperature T_clad_eff_C "堆芯价值加权有效包壳温度 [degC]";
  SI.Temperature T_clad_out_max_C "全堆芯包壳外表面最高温度 [degC]";
  Real dp_ch_kPa[5](each unit = "kPa") "5 通道各自总压降 [kPa]";
  Real n_rev_ch_obs "发生倒流的通道计数 [-]";

equation
  connect(inletSource.ports[1], lowerPlenum.port_a[1])
    annotation(Line(points = {{-88, -90}, {0, -90}, {0, -98.4}}, color = {0, 127, 255}));

  connect(lowerPlenum.port_b[1], core.ports_a[1])
    annotation(Line(points = {{0, -81.6}, {0, -64}, {-12, -64}, {-12, -32.6}}, color = {0, 127, 255}));
  connect(lowerPlenum.port_b[2], core.ports_a[2])
    annotation(Line(points = {{0, -81.6}, {0, -58}, {-6, -58}, {-6, -32.6}}, color = {0, 127, 255}));
  connect(lowerPlenum.port_b[3], core.ports_a[3])
    annotation(Line(points = {{0, -81.6}, {0, -32.6}}, color = {0, 127, 255}));
  connect(lowerPlenum.port_b[4], core.ports_a[4])
    annotation(Line(points = {{0, -81.6}, {0, -58}, {6, -58}, {6, -32.6}}, color = {0, 127, 255}));
  connect(lowerPlenum.port_b[5], core.ports_a[5])
    annotation(Line(points = {{0, -81.6}, {0, -64}, {12, -64}, {12, -32.6}}, color = {0, 127, 255}));

  connect(core.ports_b[1], upperPlenum.port_a[1])
    annotation(Line(points = {{-12, 32.6}, {-12, 64}, {0, 64}, {0, 81.6}}, color = {0, 127, 255}));
  connect(core.ports_b[2], upperPlenum.port_a[2])
    annotation(Line(points = {{-6, 32.6}, {-6, 58}, {0, 58}, {0, 81.6}}, color = {0, 127, 255}));
  connect(core.ports_b[3], upperPlenum.port_a[3])
    annotation(Line(points = {{0, 32.6}, {0, 81.6}}, color = {0, 127, 255}));
  connect(core.ports_b[4], upperPlenum.port_a[4])
    annotation(Line(points = {{6, 32.6}, {6, 58}, {0, 58}, {0, 81.6}}, color = {0, 127, 255}));
  connect(core.ports_b[5], upperPlenum.port_a[5])
    annotation(Line(points = {{12, 32.6}, {12, 64}, {0, 64}, {0, 81.6}}, color = {0, 127, 255}));

  connect(upperPlenum.port_b[1], outletSink.ports[1])
    annotation(Line(points = {{0, 98.4}, {0, 90}, {88, 90}}, color = {0, 127, 255}));

  connect(Q_ch_const.y, core.Q_ch)
    annotation(Line(points = {{-86.8, 0}, {-35.2, 0}}, color = {0, 0, 127}));

  m_flow_sum = sum(core.m_flow_ch);
  bypass_pct = 100.0 * core.m_flow_ch[5] / noEvent(max(m_flow_sum, 1e-6));
  T_plenum_out_C = upperPlenum.T - 273.15;
  T_mix_out_C = core.T_core_out_mix - 273.15;
  T_fuel_max_C = core.T_fuel_max - 273.15;
  T_clad_eff_C = core.T_clad_eff - 273.15;
  T_clad_out_max_C = core.T_clad_out_max - 273.15;
  dp_ch_kPa = core.dp_ch * 1.0e-3;
  n_rev_ch_obs = core.n_rev_ch;

  annotation(
    __MWORKS(version = "26.6.0"),
    Diagram(coordinateSystem(preserveAspectRatio = false, extent = {{-150, -125}, {140, 125}})),
    experiment(
      Algorithm = Dassl,
      InlineIntegrator = false,
      InlineStepSize = false,
      StartTime = 0.0,
      StopTime = 120.0,
      Interval = 0.5,
      StoreEventValue = 0,
      Tolerance = 1e-4));
end Test_CoreSubchannel;
