within SFR_Stirling.Fluid.Machines.Tests;
model Test_ALIP_Coastdown_Reversal
  "ALIP惰转倒流单测"
  import SI = Modelica.Units.SI;
  import Modelica.Fluid.Types.Dynamics;

  package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA;

  parameter SI.Temperature T_cold = 693.15 "入口冷钠温度（420 °C）[K]";
  parameter SI.Temperature T_hot_rev = 723.15 "出口侧倒流热钠温度（450 °C）[K]";
  parameter SI.Pressure p_inlet = 1.0e5 "入口压力 [Pa]";
  parameter SI.Pressure p_outlet = 1.05e5 "出口背压（比入口高 5 kPa，断电后驱动自然倒流）[Pa]";
  parameter Real R_loop = 2327.0 "等效回路流阻 [Pa.s/kg]";
  parameter SI.Time t_trip = 15.0 "断电跳闸时刻 [s]";

  inner Modelica.Fluid.System system(allowFlowReversal = true)
    annotation(Placement(transformation(origin = {-80, 80}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.BooleanStep tripSignal(
    startTime = t_trip,
    startValue = true)
    "供电通断信号（t=15 s 由 true 翻转为 false 触发断电惰转）"
    annotation(Placement(transformation(origin = {10, 65}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Fluid.Sources.Boundary_pT inlet(
    redeclare package Medium = Medium,
    nPorts = 1,
    p = p_inlet,
    T = T_cold)
    "入口定压边界"
    annotation(Placement(transformation(origin = {-65, 0}, extent = {{-10, -10}, {10, 10}})));

  SFR_Stirling.Fluid.Machines.ElectromagneticPump_ALIP alip(
    redeclare package Medium = Medium,
    nParallel = 1,
    use_power_switch = true,
    powerOn_start = true,
    tau_coastdown = 5.0,
    scaleFreqOnTrip = false,
    allowFlowReversal = true,
    momentumDynamics = Dynamics.DynamicFreeInitial,
    energyDynamics = Dynamics.FixedInitial,
    p_start = p_inlet,
    T_start = T_cold,
    m_flow_start = 105.0)
    "被测 ALIP（启用断电包络惰转与流体惯性）"
    annotation(Placement(transformation(origin = {-10, 0}, extent = {{-15, -15}, {15, 15}})));

  SFR_Stirling.Fluid.Vessels.SpecifiedResistance loopRes(
    redeclare package Medium = Medium,
    R = R_loop)
    "等效回路流阻"
    annotation(Placement(transformation(origin = {35, 0}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Fluid.Sources.Boundary_pT outlet(
    redeclare package Medium = Medium,
    nPorts = 1,
    p = p_outlet,
    T = T_hot_rev)
    "出口定压边界（带 +5 kPa 反向压头）"
    annotation(Placement(transformation(origin = {75, 0}, extent = {{10, -10}, {-10, 10}})));

equation
  connect(tripSignal.y, alip.powerOn)
    annotation(Line(points = {{21, 65}, {25, 65}, {25, 35}, {-4, 35}, {-4, 15}}, color = {255, 0, 255}));
  connect(inlet.ports[1], alip.port_a)
    annotation(Line(points = {{-55, 0}, {-25, 0}}, color = {0, 127, 255}));
  connect(alip.port_b, loopRes.port_a)
    annotation(Line(points = {{5, 0}, {25, 0}}, color = {0, 127, 255}));
  connect(loopRes.port_b, outlet.ports[1])
    annotation(Line(points = {{45, 0}, {65, 0}}, color = {0, 127, 255}));

  annotation(
    __MWORKS(version = "26.6.0"),
    experiment(StopTime = 60.0, Interval = 0.1, Tolerance = 1e-6),
    Diagram(coordinateSystem(preserveAspectRatio = false, extent = {{-100, -100}, {100, 100}})));
end Test_ALIP_Coastdown_Reversal;
