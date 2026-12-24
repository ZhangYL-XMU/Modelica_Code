within SFR_Stirling.Fluid.Machines.Tests;
model Test_ALIP_VFD_Control
  "ALIP变频调速单测"
  import SI = Modelica.Units.SI;
  import Modelica.Fluid.Types.Dynamics;

  package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA;

  parameter SI.Temperature T_in_nom = 693.15 "入口钠温（420 °C）[K]";
  parameter SI.Pressure p_base = 1.0e5 "基准压力 [Pa]";
  parameter Real R_loop = 2327.0 "等效回路线性流阻（使额定 0.25 MPa 对应 107.43 kg/s）[Pa.s/kg]";

  inner Modelica.Fluid.System system(allowFlowReversal = true)
    annotation(Placement(transformation(origin = {-80, 80}, extent = {{-10, -10}, {10, 10}})));

  // 变频与调压指令：0~10s 50Hz/220V；10~30s 恒V/f降至 30Hz/132V；30~50s 稳态；50~70s 独立调压至 160V；70~90s 稳态
  Modelica.Blocks.Sources.RealExpression freq_cmd(
    y = if time < 10.0 then 50.0
        elseif time < 30.0 then 50.0 - 20.0 * (time - 10.0) / 20.0
        else 30.0)
    "供电频率指令 [Hz]"
    annotation(Placement(transformation(origin = {0, 65}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.RealExpression volt_cmd(
    y = if time < 10.0 then 220.0
        elseif time < 30.0 then 220.0 - 88.0 * (time - 10.0) / 20.0
        elseif time < 50.0 then 132.0
        elseif time < 70.0 then 132.0 + 28.0 * (time - 50.0) / 20.0
        else 160.0)
    "相电压有效值指令 [V]"
    annotation(Placement(transformation(origin = {-35, 65}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Fluid.Sources.Boundary_pT inlet(
    redeclare package Medium = Medium,
    nPorts = 1,
    p = p_base,
    T = T_in_nom)
    "入口定压源"
    annotation(Placement(transformation(origin = {-65, 0}, extent = {{-10, -10}, {10, 10}})));

  SFR_Stirling.Fluid.Machines.ElectromagneticPump_ALIP alip(
    redeclare package Medium = Medium,
    nParallel = 1,
    use_voltage_input = true,
    use_freq_input = true,
    momentumDynamics = Dynamics.DynamicFreeInitial,
    energyDynamics = Dynamics.FixedInitial,
    p_start = p_base,
    T_start = T_in_nom,
    m_flow_start = 107.4345)
    "被测 ALIP（开启外部 V/f 控制与动态动量）"
    annotation(Placement(transformation(origin = {-10, 0}, extent = {{-15, -15}, {15, 15}})));

  SFR_Stirling.Fluid.Vessels.SpecifiedResistance loopRes(
    redeclare package Medium = Medium,
    R = R_loop)
    "等效回路流阻"
    annotation(Placement(transformation(origin = {35, 0}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Fluid.Sources.Boundary_pT outlet(
    redeclare package Medium = Medium,
    nPorts = 1,
    p = p_base,
    T = T_in_nom)
    "出口定压汇"
    annotation(Placement(transformation(origin = {75, 0}, extent = {{10, -10}, {-10, 10}})));

equation
  connect(volt_cmd.y, alip.u_V)
    annotation(Line(points = {{-24, 65}, {-16, 65}, {-16, 15}}, color = {0, 0, 127}));
  connect(freq_cmd.y, alip.u_f)
    annotation(Line(points = {{0, 54}, {0, 35}, {-10, 35}, {-10, 15}}, color = {0, 0, 127}));
  connect(inlet.ports[1], alip.port_a)
    annotation(Line(points = {{-55, 0}, {-25, 0}}, color = {0, 127, 255}));
  connect(alip.port_b, loopRes.port_a)
    annotation(Line(points = {{5, 0}, {25, 0}}, color = {0, 127, 255}));
  connect(loopRes.port_b, outlet.ports[1])
    annotation(Line(points = {{45, 0}, {65, 0}}, color = {0, 127, 255}));

  annotation(
    __MWORKS(version = "26.6.0"),
    experiment(StopTime = 90.0, Interval = 0.2, Tolerance = 1e-6),
    Diagram(coordinateSystem(preserveAspectRatio = false, extent = {{-100, -100}, {100, 100}})));
end Test_ALIP_VFD_Control;
