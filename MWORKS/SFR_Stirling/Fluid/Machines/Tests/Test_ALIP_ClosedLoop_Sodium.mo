within SFR_Stirling.Fluid.Machines.Tests;
model Test_ALIP_ClosedLoop_Sodium
  "ALIP闭环钠冷单测"
  import SI = Modelica.Units.SI;
  import Modelica.Fluid.Types.Dynamics;

  package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA;

  parameter SI.Temperature T_cold_start = 713.15 "冷段初始温度（440 °C）[K]";
  parameter SI.Temperature T_hot_start = 741.15 "热段初始温度（468 °C，对应 10 MW / 280.6 kg/s）[K]";
  parameter SI.HeatFlowRate Q_heater = 10.0e6 "加热段恒定热功率 [W]";
  parameter SI.HeatFlowRate Q_cooler = 10.0e6 "冷却段恒定排热功率 [W]";
  parameter Real R_loop = 882.0 "回路等效局部阻力（280.6 kg/s 下约 247.5 kPa，与管路摩阻合计匹配 0.25 MPa）[Pa.s/kg]";

  inner Modelica.Fluid.System system(allowFlowReversal = true)
    annotation(Placement(transformation(origin = {-85, 85}, extent = {{-10, -10}, {10, 10}})));

  // 变频降载指令：0~60 s 额定 50 Hz / 284.7 V；60~90 s 恒 V/f 降至 35 Hz / 199.3 V；90~150 s 保持
  Modelica.Blocks.Sources.RealExpression freq_cmd(
    y = if time < 60.0 then 50.0
        elseif time < 90.0 then 50.0 - 15.0 * (time - 60.0) / 30.0
        else 35.0)
    "闭环泵变频指令 [Hz]"
    annotation(Placement(transformation(origin = {-40, -80}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.RealExpression volt_cmd(
    y = if time < 60.0 then 284.7
        elseif time < 90.0 then 284.7 - 85.4 * (time - 60.0) / 30.0
        else 199.3)
    "闭环泵调压指令 [V]"
    annotation(Placement(transformation(origin = {-75, -80}, extent = {{-10, -10}, {10, 10}})));

  // 2台并联扩径 ALIP 主泵（对应 PrimaryLoop_v4 280.6 kg/s @ 440 °C, 0.25 MPa）
  SFR_Stirling.Fluid.Machines.ElectromagneticPump_ALIP alip(
    redeclare package Medium = Medium,
    nParallel = 2,
    D_m = 0.325,
    V_nom = 284.7,
    f_nom = 50.0,
    use_voltage_input = true,
    use_freq_input = true,
    momentumDynamics = Dynamics.DynamicFreeInitial,
    energyDynamics = Dynamics.FixedInitial,
    p_start = 1.0e5,
    T_start = T_cold_start,
    m_flow_start = 280.6)
    "双泵并联 ALIP（动态动量，与 SteadyState 迎风管耦合保持严格 Index-1）"
    annotation(Placement(transformation(origin = {-40, -40}, extent = {{-15, -15}, {15, 15}})));

  // 加热段一阶迎风管道（N=11 => Nw=10 体心控制体，SteadyState 动量防 6180）
  SFR_Stirling.Fluid.Pipes.pipe_upwind hotPipe(
    redeclare package Medium = Medium,
    N = 11,
    L_total = 6.0,
    Dh = 0.30,
    wallHeatTransfer = true,
    momentumDynamics = Dynamics.SteadyState,
    energyDynamics = Dynamics.FixedInitial,
    p_start = 3.5e5,
    T_start = T_cold_start,
    m_flow_start = 280.6)
    "加热段迎风管道"
    annotation(Placement(transformation(origin = {25, 35}, extent = {{-15, -15}, {15, 15}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedHeatFlow heater[10](each Q_flow = Q_heater / 10.0)
    "加热段均布热源（总功率 10 MW）"
    annotation(Placement(transformation(origin = {25, 75}, extent = {{-10, -10}, {10, 10}})));

  // 回路等效总流阻（表征堆芯配流 + IHX 局部阻力）
  SFR_Stirling.Fluid.Vessels.SpecifiedResistance loopRes(
    redeclare package Medium = Medium,
    R = R_loop)
    "回路等效局部阻力"
    annotation(Placement(transformation(origin = {70, 0}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));

  // 冷却段一阶迎风管道
  SFR_Stirling.Fluid.Pipes.pipe_upwind coldPipe(
    redeclare package Medium = Medium,
    N = 11,
    L_total = 6.0,
    Dh = 0.30,
    wallHeatTransfer = true,
    momentumDynamics = Dynamics.SteadyState,
    energyDynamics = Dynamics.FixedInitial,
    p_start = 1.0e5,
    T_start = T_hot_start,
    m_flow_start = 280.6)
    "冷却段迎风管道"
    annotation(Placement(transformation(origin = {25, -40}, extent = {{15, -15}, {-15, 15}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedHeatFlow cooler[10](each Q_flow = -Q_cooler / 10.0)
    "冷却段均布排热（总功率 -10 MW）"
    annotation(Placement(transformation(origin = {25, -80}, extent = {{-10, -10}, {10, 10}})));

  // 泵入口侧膨胀箱（定压 0.1 MPa 并吸收变物性液态钠热膨胀质量变化）
  SFR_Stirling.Fluid.Vessels.ExpansionTank expansionTank(
    redeclare package Medium = Medium,
    A = 1.0,
    V0 = 0.01,
    level_start = 1.0,
    p_start = 1.0e5,
    h_start = Medium.specificEnthalpy_pTX(1.0e5, T_cold_start, Medium.reference_X))
    "定压膨胀箱"
    annotation(Placement(transformation(origin = {-75, 40}, extent = {{-10, -10}, {10, 10}})));

  SFR_Stirling.Fluid.Vessels.SpecifiedResistance resTank(
    redeclare package Medium = Medium,
    R = 0.1)
    "膨胀箱支管阻力"
    annotation(Placement(transformation(origin = {-75, 5}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));

  // 系统级守恒与闭环诊断量
  SI.Power P_elec_err_rel "泵电-磁-机功率守恒相对残差 [-]";
  SI.HeatFlowRate Q_loop_net_in "全闭环净热输入 Q_heater - Q_cooler + alip.Q_to_Na_total [W]";
  SI.HeatFlowRate Q_loop_storage_sum "各流体控制体储能率之和（含泵、两管道、膨胀箱）[W]";
  SI.HeatFlowRate Q_loop_err "全闭环总能量守恒残差 [W]";
  SI.MassFlowRate m_loop_err "全闭环质量守恒残差（各管与膨胀箱质量变化之和）[kg/s]";
  SI.TemperatureDifference dT_hotPipe "加热段进出口温升 [K]";

equation
  connect(volt_cmd.y, alip.u_V)
    annotation(Line(points = {{-64, -80}, {-50, -80}, {-50, -25}}, color = {0, 0, 127}));
  connect(freq_cmd.y, alip.u_f)
    annotation(Line(points = {{-29, -80}, {-40, -80}, {-40, -25}}, color = {0, 0, 127}));

  // 主流体闭环：alip -> hotPipe -> loopRes -> coldPipe -> alip
  connect(alip.port_b, hotPipe.portA)
    annotation(Line(points = {{-25, -40}, {-10, -40}, {-10, 35}, {10, 35}}, color = {0, 127, 255}));
  connect(hotPipe.portB, loopRes.port_a)
    annotation(Line(points = {{40, 35}, {70, 35}, {70, 10}}, color = {0, 127, 255}));
  connect(loopRes.port_b, coldPipe.portA)
    annotation(Line(points = {{70, -10}, {70, -40}, {40, -40}}, color = {0, 127, 255}));
  connect(coldPipe.portB, alip.port_a)
    annotation(Line(points = {{10, -40}, {-55, -40}}, color = {0, 127, 255}));

  // 膨胀箱接入泵入口冷端
  connect(expansionTank.port, resTank.port_a)
    annotation(Line(points = {{-75, 30}, {-75, 15}}, color = {0, 127, 255}));
  connect(resTank.port_b, alip.port_a)
    annotation(Line(points = {{-75, -5}, {-75, -40}, {-55, -40}}, color = {0, 127, 255}));

  // 热端连接
  connect(heater.port, hotPipe.wall)
    annotation(Line(points = {{25, 65}, {25, 42}}, color = {191, 0, 0}));
  connect(cooler.port, coldPipe.wall)
    annotation(Line(points = {{25, -70}, {25, -47}}, color = {191, 0, 0}));

  // 诊断方程（不引用子模型内部 der() 防 Error 100）
  P_elec_err_rel = abs(alip.P_balance_err) / max(abs(alip.P_in), 1.0);
  Q_loop_net_in = Q_heater - Q_cooler + alip.Q_to_Na_total;
  Q_loop_storage_sum = alip.Q_storage + hotPipe.Q_storage + coldPipe.Q_storage
                     + expansionTank.port.m_flow * actualStream(expansionTank.port.h_outflow);
  Q_loop_err = Q_loop_net_in - Q_loop_storage_sum;
  m_loop_err = expansionTank.port.m_flow
             + (hotPipe.portA.m_flow + hotPipe.portB.m_flow)
             + (coldPipe.portA.m_flow + coldPipe.portB.m_flow);
  dT_hotPipe = hotPipe.T_out - hotPipe.T_in;

  annotation(
    __MWORKS(version = "26.6.0"),
    experiment(StopTime = 150.0, Interval = 0.5, Tolerance = 1e-6),
    Diagram(coordinateSystem(preserveAspectRatio = false, extent = {{-100, -100}, {100, 100}})));
end Test_ALIP_ClosedLoop_Sodium;
