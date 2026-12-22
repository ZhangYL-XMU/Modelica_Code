within SFR_Stirling.Nuclear.Tests;
model Test_FuelRodRadialUO2
  "燃料棒单测"
  import SI = Modelica.Units.SI;

  SFR_Stirling.Nuclear.FuelRodRadialUO2 rod(
    N = 10,
    nR_fuel = 8,
    nR_clad = 2,
    n_assy = 24,
    n_pins = 61,
    L_active = 1.1,
    D_rod = 0.006,
    t_clad = 0.0003,
    d_pel = 0.0053,
    h_gap = 5000.0,
    T_fuel_start = 920.0,
    T_clad_start = 790.0)
    annotation(Placement(transformation(origin = {0, 0}, extent = {{-24, -24}, {24, 24}})));

  Modelica.Blocks.Sources.Step Q_step(
    height = 0.763421e6,
    offset = 7.63421e6,
    startTime = 50.0)
    "第 8 圈 24 组总功率：50 s 时由 7.63421 MW 阶跃上升 +10%"
    annotation(Placement(transformation(origin = {-72, 0}, extent = {{-12, -12}, {12, 12}})));

  Modelica.Thermal.HeatTransfer.Sources.PrescribedTemperature T_outer_bc[10]
    "沿轴线性包壳外表面温度边界（442 -> 562 ℃）"
    annotation(Placement(transformation(origin = {68, 0}, extent = {{-12, -12}, {12, 12}})));

  Modelica.Blocks.Sources.Constant T_profile[10](
    k = {715.15 + 120.0 * (i - 0.5) / 10.0 for i in 1:10})
    annotation(Placement(transformation(origin = {112, 0}, extent = {{-10, -10}, {10, 10}})));

equation
  connect(Q_step.y, rod.Q_channel)
    annotation(Line(points = {{-58.8, 0}, {-26.4, 0}}, color = {0, 0, 127}));
  connect(rod.port_b, T_outer_bc.port)
    annotation(Line(points = {{24, 0}, {56, 0}}, color = {191, 0, 0}));
  connect(T_profile.y, T_outer_bc.T)
    annotation(Line(points = {{101, 0}, {80, 0}}, color = {0, 0, 127}));

  annotation(
    __MWORKS(version = "26.6.0"),
    Diagram(coordinateSystem(preserveAspectRatio = false, extent = {{-120, -80}, {140, 80}})),
    experiment(
      Algorithm = Dassl,
      InlineIntegrator = false,
      InlineStepSize = false,
      StartTime = 0.0,
      StopTime = 150.0,
      Interval = 0.5,
      StoreEventValue = 0,
      Tolerance = 1e-4));
end Test_FuelRodRadialUO2;
