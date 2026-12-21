within SFR_Stirling.Structure.PrimaryLoop;
model v4 "变物性迎风一回路"
  inner Modelica.Fluid.System system(allowFlowReversal = true)
    annotation(Placement(transformation(origin = {-238, 152}, extent = {{-10, -10}, {10, 10}})));

  //===========================================================================
  // 回路管段与腔室（全变物性钠 + 一阶迎风管道）
  //===========================================================================
  SFR_Stirling.Fluid.Pipes.pipe_upwind pipe_static1(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium,
    N = 5,
    L_total = 10,
    Dh = 0.30,
    wallHeatTransfer = false,
    momentumDynamics = Modelica.Fluid.Types.Dynamics.SteadyState,
    initFromEnthalpy = false,
    T_start = 823.15 "热段 550℃",
    m_flow_start = 280.6)
    annotation(Placement(transformation(origin = {121.994, 111.009}, extent = {{-10, -10}, {10, 10}})));

  SFR_Stirling.Fluid.Pipes.pipe_upwind pipe_static2(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium,
    N = 5,
    L_total = 10,
    Dh = 0.30,
    wallHeatTransfer = false,
    momentumDynamics = Modelica.Fluid.Types.Dynamics.SteadyState,
    initFromEnthalpy = false,
    T_start = 713.15 "冷段 440℃",
    m_flow_start = 280.6)
    annotation(Placement(transformation(origin = {102.994, -112.991}, extent = {{10, -10}, {-10, 10}})));

  SFR_Stirling.Fluid.Vessels.MixingVolume volume(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium,
    nPorts_a = 3,
    nPorts_b = 1,
    V = 10,
    T_start = 823.15 "上腔室 550℃（自动按变物性 Sodium 计算比焓）")
    annotation(Placement(transformation(origin = {4.99444, 89.009}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  SFR_Stirling.Fluid.Vessels.MixingVolume volume1(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium,
    nPorts_a = 1,
    nPorts_b = 3,
    V = 10,
    T_start = 713.15 "下腔室 440℃（自动按变物性 Sodium 计算比焓）")
    annotation(Placement(transformation(origin = {4.99444, -106.991}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  //===========================================================================
  // 点堆与无 PID 反馈回路
  //===========================================================================
  SFR_Stirling.Nuclear.PointKinetics pointKinetics(
    Teffref_fuel = 894.40 "燃料参考温度（v4 末轮精确标定：额定 40.000 MW 下 Reactivity_Fuel≈0）",
    Teffref_coolant(displayUnit = "K") = 774.1706 "冷却剂参考温度（v4 末轮精确标定：额定 40.000 MW 下 Reactivity_Coolant≈0）")
    annotation(Placement(transformation(origin = {-160, 72}, extent = {{-18, -20.5}, {18, 20.5}})));

  Modelica.Blocks.Sources.Constant constCR(k = 0) "无 PID：控制棒反应性恒为 0（自稳验证）"
    annotation(Placement(transformation(origin = {-238, 116}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.Constant const1(k = 0) "其他外部反应性恒为 0"
    annotation(Placement(transformation(origin = {-238, 84.309}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.Constant const3(k = 0) "外部中子源热功率恒为 0"
    annotation(Placement(transformation(origin = {-200, 144}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.RealExpression realExpression1(
    y = (sum(innerCore.T) / 10) * 0.2237 + (sum(outerCore.T) / 10) * 0.7763 "coolant eff. T: pipe_upwind(N=11) 共 10 个体心节点体积加权平均")
    annotation(Placement(transformation(origin = {-200, 47.4799}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.RealExpression realExpression4(
    y = (sum(innerCore.T_wall) / 10) * 0.2237 + (sum(outerCore.T_wall) / 10) * 0.7763 "fuel eff. T: 全 10 个壁面节点体积加权平均")
    annotation(Placement(transformation(origin = {-230, 57.627}, extent = {{-10, -10}, {10, 10}})));

  //===========================================================================
  // 自研主泵、膨胀箱、IHX_Upwind 与二次侧边界
  //===========================================================================
  SFR_Stirling.Fluid.Machines.Pump_SimpleMassFlow pump1(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium,
    m_flow_nominal = 280.6,
    use_input = false)
    annotation(Placement(transformation(origin = {148.994435, -113.009}, extent = {{10, -10}, {-10, 10}})));

  SFR_Stirling.Fluid.Vessels.ExpansionTank expansionTank(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium,
    A = 1,
    V0 = 0.001,
    level_start = 1,
    p_start = 100000.0,
    h_start = SFR_Stirling.Media.Fluids.Sodium.Sodium.specificEnthalpy_pTX(100000.0, 823.15, SFR_Stirling.Media.Fluids.Sodium.Sodium.reference_X) "热段 550℃ 变物性精确比焓")
    annotation(Placement(transformation(origin = {152.994435, 173.009}, extent = {{-10, -10}, {10, 10}})));

  SFR_Stirling.Fluid.Vessels.SpecifiedResistance resistance_toBoundary(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium,
    R = 0.1)
    annotation(Placement(transformation(origin = {170.994435, 137.009}, extent = {{-10, -10}, {10, 10}})));

  SFR_Stirling.Thermal.HeatExchange.IHX_Upwind ihx(
    redeclare package Medium_shell = SFR_Stirling.Media.Fluids.Sodium.Sodium,
    redeclare package Medium_tube = SFR_Stirling.Media.Fluids.Sodium.Sodium)
    annotation(Placement(transformation(origin = {255.005565, 21.018}, extent = {{10, 10}, {-10, -10}}, rotation = 90)));

  Modelica.Fluid.Sources.MassFlowSource_T boundary3(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium,
    nPorts = 1,
    m_flow = 308.4,
    T(displayUnit = "degC") = 703.15)
    annotation(Placement(transformation(origin = {341.005565, -40.982}, extent = {{10, -10}, {-10, 10}})));

  Modelica.Fluid.Sources.Boundary_pT boundary2(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium,
    nPorts = 1,
    p = 100000,
    T = 803.15)
    annotation(Placement(transformation(origin = {324.994435, 63.009}, extent = {{10, -10}, {-10, 10}})));

  //===========================================================================
  // 堆芯三并联通道（内堆芯 / 外堆芯 / 屏蔽反射层）与配流阻力
  //===========================================================================
  SFR_Stirling.Fluid.Pipes.pipe_upwind shieldReflector(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium,
    N = 2,
    n_pipe = 54,
    L_total = 1.5,
    Dh = 0.0415,
    height_ab = -1.5,
    wallHeatTransfer = false,
    momentumDynamics = Modelica.Fluid.Types.Dynamics.SteadyState,
    initFromEnthalpy = false,
    T_start = 713.15,
    m_flow_start = 0.00926 "单管 0.5/54")
    annotation(Placement(transformation(origin = {76.9764, 13.009}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  SFR_Stirling.Fluid.Pipes.pipe_upwind innerCore_in(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium,
    N = 2,
    n_pipe = 37,
    L_total = 0.25,
    Dh = 0.0415,
    height_ab = -0.25,
    wallHeatTransfer = false,
    momentumDynamics = Modelica.Fluid.Types.Dynamics.SteadyState,
    initFromEnthalpy = false,
    T_start = 713.15,
    m_flow_start = 1.695 "单管 62.7/37")
    annotation(Placement(transformation(origin = {-81.0056, -10.991}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  SFR_Stirling.Fluid.Pipes.pipe_upwind innerCore(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium,
    N = 11,
    n_pipe = 37,
    L_total = 1.1,
    L_heat = 1.1,
    Dh = 0.0415,
    height_ab = -1.1,
    wallHeatTransfer = true,
    redeclare model HeatTransfer = SFR_Stirling.Fluid.Pipes.BaseClasses.HeatTransfer.core_Cell,
    CF_HeatTransfer = 1.0,
    momentumDynamics = Modelica.Fluid.Types.Dynamics.SteadyState,
    initFromEnthalpy = false,
    T_start = 768.15,
    m_flow_start = 1.695 "单管 62.7/37")
    annotation(Placement(transformation(origin = {-81.0056, 13.009}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  SFR_Stirling.Fluid.Pipes.pipe_upwind innerCore_out(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium,
    N = 2,
    n_pipe = 37,
    L_total = 0.15,
    Dh = 0.0415,
    height_ab = -0.15,
    wallHeatTransfer = false,
    momentumDynamics = Modelica.Fluid.Types.Dynamics.SteadyState,
    initFromEnthalpy = false,
    T_start = 823.15,
    m_flow_start = 1.695 "单管 62.7/37")
    annotation(Placement(transformation(origin = {-81.0056, 37.009}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  SFR_Stirling.Fluid.Pipes.pipe_upwind outerCore_in(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium,
    N = 2,
    n_pipe = 114,
    L_total = 0.25,
    Dh = 0.0415,
    height_ab = -0.25,
    wallHeatTransfer = false,
    momentumDynamics = Modelica.Fluid.Types.Dynamics.SteadyState,
    initFromEnthalpy = false,
    T_start = 713.15,
    m_flow_start = 1.907 "单管 217.4/114")
    annotation(Placement(transformation(origin = {4.99444, -10.991}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  SFR_Stirling.Fluid.Pipes.pipe_upwind outerCore(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium,
    N = 11,
    n_pipe = 114,
    L_total = 1.1,
    L_heat = 1.1,
    Dh = 0.0415,
    height_ab = -1.1,
    wallHeatTransfer = true,
    redeclare model HeatTransfer = SFR_Stirling.Fluid.Pipes.BaseClasses.HeatTransfer.core_Cell,
    CF_HeatTransfer = 1.0,
    momentumDynamics = Modelica.Fluid.Types.Dynamics.SteadyState,
    initFromEnthalpy = false,
    T_start = 768.15,
    m_flow_start = 1.907 "单管 217.4/114")
    annotation(Placement(transformation(origin = {4.99444, 13.009}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  SFR_Stirling.Fluid.Pipes.pipe_upwind outerCore_out(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium,
    N = 2,
    n_pipe = 114,
    L_total = 0.15,
    Dh = 0.0415,
    height_ab = -0.15,
    wallHeatTransfer = false,
    momentumDynamics = Modelica.Fluid.Types.Dynamics.SteadyState,
    initFromEnthalpy = false,
    T_start = 823.15,
    m_flow_start = 1.907 "单管 217.4/114")
    annotation(Placement(transformation(origin = {4.99444, 37.009}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  SFR_Stirling.Fluid.Vessels.SpecifiedResistance resistance_shield(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium,
    R = 3166 "屏蔽+反射等温流道 0.500 kg/s（v4 末轮配流标定）")
    annotation(Placement(transformation(origin = {76.9944, -48.991}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  SFR_Stirling.Fluid.Vessels.SpecifiedResistance resistance_outer(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium,
    R = 4.20 "外堆芯 217.40 kg/s（v4 末轮配流标定）")
    annotation(Placement(transformation(origin = {4.99444, -48.991}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  SFR_Stirling.Fluid.Vessels.SpecifiedResistance resistance_inner(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium,
    R = 17.22 "内堆芯 62.70 kg/s（v4 末轮配流标定）")
    annotation(Placement(transformation(origin = {-80.9875, -48.991}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  //===========================================================================
  // 堆芯 10 段热流源接线（参照 v2：由点堆 Q_innerCore / Q_outerCore 经 gain2 / gain3 显式连线）
  //===========================================================================
  Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow prescribedHeatFlow_inner[10]
    annotation(Placement(transformation(origin = {-106, 13.009}, extent = {{-6, -6}, {6, 6}})));

  Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow prescribedHeatFlow_outer[10]
    annotation(Placement(transformation(origin = {-10, 13.009}, extent = {{-6, -6}, {6, 6}})));

  Modelica.Blocks.Math.Gain gain2(k = 1 / 10)
    annotation(Placement(transformation(origin = {-136, 13.009}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Math.Gain gain3(k = 1 / 10)
    annotation(Placement(transformation(origin = {-43.5028, 13.009}, extent = {{-10, -10}, {10, 10}})));

equation
  // 堆芯三并联通道与上下腔室流体连接
  connect(innerCore_out.portB, volume.port_a[1])
    annotation(Line(origin = {-1.00556, 19.009},
    points = {{-79.9819, 28.0222}, {-79.9819, 48}, {6, 48}, {6, 64}},
    color = {0, 127, 255}));
  connect(outerCore_out.portB, volume.port_a[2])
    annotation(Line(origin = {-26.0056, 19.009},
    points = {{31.0181, 28.0222}, {31, 64}},
    color = {0, 127, 255}));
  connect(shieldReflector.portB, volume.port_a[3])
    annotation(Line(origin = {-1.00556, 19.009},
    points = {{78, 4.0222}, {78, 48}, {6, 48}, {6, 64}},
    color = {0, 127, 255}));
  connect(innerCore_out.portA, innerCore.portB)
    annotation(Line(origin = {-61.0056, 19.009},
    points = {{-19.9819, 8.02226}, {-19.9819, 4.0222}},
    color = {0, 127, 255}));
  connect(innerCore.portA, innerCore_in.portB)
    annotation(Line(origin = {-61.0056, 19.009},
    points = {{-19.9819, -15.97774}, {-19.9819, -19.9778}},
    color = {0, 127, 255}));
  connect(outerCore_out.portA, outerCore.portB)
    annotation(Line(origin = {-72.0056, 19.009},
    points = {{77.0180755, 8.02226}, {77.0180755, 4.0222}},
    color = {0, 127, 255}));
  connect(outerCore.portA, outerCore_in.portB)
    annotation(Line(origin = {-72.0056, 19.009},
    points = {{77.0180755, -15.97774}, {77.0180755, -19.9778}},
    color = {0, 127, 255}));
  connect(innerCore_in.portA, resistance_inner.port_b)
    annotation(Line(origin = {-1.00556, 19.009},
    points = {{-79.9819, -39.97774}, {-79.9819, -58}},
    color = {0, 127, 255}));
  connect(outerCore_in.portA, resistance_outer.port_b)
    annotation(Line(origin = {-1.00556, 19.009},
    points = {{6.0180755, -39.97774}, {6, -58}},
    color = {0, 127, 255}));
  connect(shieldReflector.portA, resistance_shield.port_b)
    annotation(Line(origin = {-1.00556, 19.009},
    points = {{78, -15.97774}, {78, -58}},
    color = {0, 127, 255}));
  connect(volume1.port_b[1], resistance_shield.port_a)
    annotation(Line(origin = {-1.00556, 19.009},
    points = {{6, -120}, {6, -100}, {78, -100}, {78, -78}},
    color = {0, 127, 255}));
  connect(volume1.port_b[2], resistance_inner.port_a)
    annotation(Line(origin = {-1.00556, 19.009},
    points = {{6, -120}, {6, -100}, {-79.9819, -100}, {-79.9819, -78}},
    color = {0, 127, 255}));
  connect(volume1.port_b[3], resistance_outer.port_a)
    annotation(Line(origin = {-1.00556, 19.009},
    points = {{6, -120}, {6, -78}},
    color = {0, 127, 255}));

  // 点堆反应性与反馈信号连接（严格对齐 v2 坐标）
  connect(const1.y, pointKinetics.Reactivity_Other)
    annotation(Line(origin = {9.0004, 63.525},
    points = {{-236.0004, 20.784}, {-209.0004, 20.784}, {-209.0004, 13.24125}, {-188.7554, 13.24125}},
    color = {0, 0, 127}));
  connect(realExpression1.y, pointKinetics.Teff_coolant)
    annotation(Line(origin = {9.0004, 63.525},
    points = {{-198.0004, -16.0451}, {-192.5104, -16.0451}, {-192.5104, -7.05375}, {-188.7554, -7.05375}},
    color = {0, 0, 127}));
  connect(const3.y, pointKinetics.Q_in)
    annotation(Line(origin = {9.0004, 63.525},
    points = {{-198.0004, 80.475}, {-169.3154, 80.475}, {-169.3154, 31.0763}},
    color = {0, 0, 127}));
  connect(realExpression4.y, pointKinetics.Teff_fuel)
    annotation(Line(origin = {9.0004, 63.525},
    points = {{-228.0004, -5.898}, {-192.5104, -5.898}, {-192.5104, 3.09375}, {-188.7554, 3.09375}},
    color = {0, 0, 127}));
  connect(constCR.y, pointKinetics.Reactivity_CR)
    annotation(Line(origin = {9.0004, 63.525},
    points = {{-236.0004, 52.475}, {-201.0004, 52.475}, {-201.0004, 22.8763}, {-188.7554, 22.8763}},
    color = {0, 0, 127}));

  // 主回路热段、冷段、主泵、膨胀箱与 IHX 连接
  connect(volume.port_b[1], pipe_static1.portA)
    annotation(Line(origin = {-1.00556, 19.009},
    points = {{6, 76}, {6, 91.9819245}, {113.02226, 91.9819245}},
    color = {0, 127, 255}));
  connect(volume1.port_a[1], pipe_static2.portB)
    annotation(Line(origin = {-1.00556, 19.009},
    points = {{6, -132}, {93.9778, -132.018}},
    color = {0, 127, 255}));
  connect(pipe_static2.portA, pump1.port_b)
    annotation(Line(origin = {-1.00556, 19.009},
    points = {{113.97774, -132.018}, {140, -132.018}},
    color = {0, 178, 226}));
  connect(expansionTank.port, resistance_toBoundary.port_a)
    annotation(Line(origin = {-1.00556, 19.009},
    points = {{154, 145.6}, {154, 118}, {162, 118}},
    color = {0, 127, 255}));
  connect(resistance_toBoundary.port_b, pipe_static1.portB)
    annotation(Line(origin = {-1.00556, 19.009},
    points = {{182, 118}, {185, 118}, {185, 91.9819245}, {133.0222, 91.9819245}},
    color = {0, 127, 255}));
  connect(ihx.shell_out, pump1.port_a)
    annotation(Line(origin = {-1.00556, 19.009},
    points = {{249.809, -8.191}, {249.809, -132.018}, {160, -132.018}},
    color = {0, 127, 255}));
  connect(ihx.shell_in, pipe_static1.portB)
    annotation(Line(origin = {-1.00556, 19.009},
    points = {{249.809, 12.209}, {249.809, 91.9819245}, {133.0222, 91.9819245}},
    color = {0, 127, 255}));
  connect(ihx.tube_in, boundary3.ports[1])
    annotation(Line(origin = {-1.00556, 19.009},
    points = {{262.00932, -8.191}, {262.00932, -59.991}, {332.01113, -59.991}},
    color = {0, 127, 255}));
  connect(boundary2.ports[1], ihx.tube_out)
    annotation(Line(origin = {-1.00556, 19.009},
    points = {{316, 44}, {262.00932, 44}, {262.00932, 12.209}},
    color = {0, 127, 255}));

  // 堆芯 10 段热流源显式图形连接（参照 v2：pointKinetics -> gain2/gain3 -> prescribedHeatFlow -> core.wall）
  connect(outerCore.wall, prescribedHeatFlow_outer.port)
    annotation(Line(origin = {-17, 13},
    points = {{18.19444, 0.009}, {13, 0.009}},
    color = {127, 0, 0}));
  connect(prescribedHeatFlow_inner.port, innerCore.wall)
    annotation(Line(origin = {-106, 13},
    points = {{6, 0.009}, {21.1944, 0.009}},
    color = {191, 0, 0}));
  connect(pointKinetics.Q_innerCore, gain2.u)
    annotation(Line(origin = {-140, 42},
    points = {{0.115, 24.5163}, {11.87, 24.51625}, {11.87, 1.009}, {-12, 1.009}, {-12, -28.991}, {-8, -28.991}},
    color = {0, 0, 127}));
  connect(pointKinetics.Q_outerCore, gain3.u)
    annotation(Line(origin = {-98, 45},
    points = {{-41.885, 31.56125}, {36, 31.56125}, {36, -31.991}, {42.4972, -31.991}},
    color = {0, 0, 127}));
  connect(gain2.y, prescribedHeatFlow_inner[1].Q_flow)
    annotation(Line(points = {{-125, 13.009}, {-112, 13.009}}, color = {0, 0, 127}));
  connect(gain2.y, prescribedHeatFlow_inner[2].Q_flow)
    annotation(Line(points = {{-125, 13.009}, {-112, 13.009}}, color = {0, 0, 127}));
  connect(gain2.y, prescribedHeatFlow_inner[3].Q_flow)
    annotation(Line(points = {{-125, 13.009}, {-112, 13.009}}, color = {0, 0, 127}));
  connect(gain2.y, prescribedHeatFlow_inner[4].Q_flow)
    annotation(Line(points = {{-125, 13.009}, {-112, 13.009}}, color = {0, 0, 127}));
  connect(gain2.y, prescribedHeatFlow_inner[5].Q_flow)
    annotation(Line(points = {{-125, 13.009}, {-112, 13.009}}, color = {0, 0, 127}));
  connect(gain2.y, prescribedHeatFlow_inner[6].Q_flow)
    annotation(Line(points = {{-125, 13.009}, {-112, 13.009}}, color = {0, 0, 127}));
  connect(gain2.y, prescribedHeatFlow_inner[7].Q_flow)
    annotation(Line(points = {{-125, 13.009}, {-112, 13.009}}, color = {0, 0, 127}));
  connect(gain2.y, prescribedHeatFlow_inner[8].Q_flow)
    annotation(Line(points = {{-125, 13.009}, {-112, 13.009}}, color = {0, 0, 127}));
  connect(gain2.y, prescribedHeatFlow_inner[9].Q_flow)
    annotation(Line(points = {{-125, 13.009}, {-112, 13.009}}, color = {0, 0, 127}));
  connect(gain2.y, prescribedHeatFlow_inner[10].Q_flow)
    annotation(Line(points = {{-125, 13.009}, {-112, 13.009}}, color = {0, 0, 127}));
  connect(gain3.y, prescribedHeatFlow_outer[1].Q_flow)
    annotation(Line(points = {{-32.5028, 13.009}, {-16, 13.009}}, color = {0, 0, 127}));
  connect(gain3.y, prescribedHeatFlow_outer[2].Q_flow)
    annotation(Line(points = {{-32.5028, 13.009}, {-16, 13.009}}, color = {0, 0, 127}));
  connect(gain3.y, prescribedHeatFlow_outer[3].Q_flow)
    annotation(Line(points = {{-32.5028, 13.009}, {-16, 13.009}}, color = {0, 0, 127}));
  connect(gain3.y, prescribedHeatFlow_outer[4].Q_flow)
    annotation(Line(points = {{-32.5028, 13.009}, {-16, 13.009}}, color = {0, 0, 127}));
  connect(gain3.y, prescribedHeatFlow_outer[5].Q_flow)
    annotation(Line(points = {{-32.5028, 13.009}, {-16, 13.009}}, color = {0, 0, 127}));
  connect(gain3.y, prescribedHeatFlow_outer[6].Q_flow)
    annotation(Line(points = {{-32.5028, 13.009}, {-16, 13.009}}, color = {0, 0, 127}));
  connect(gain3.y, prescribedHeatFlow_outer[7].Q_flow)
    annotation(Line(points = {{-32.5028, 13.009}, {-16, 13.009}}, color = {0, 0, 127}));
  connect(gain3.y, prescribedHeatFlow_outer[8].Q_flow)
    annotation(Line(points = {{-32.5028, 13.009}, {-16, 13.009}}, color = {0, 0, 127}));
  connect(gain3.y, prescribedHeatFlow_outer[9].Q_flow)
    annotation(Line(points = {{-32.5028, 13.009}, {-16, 13.009}}, color = {0, 0, 127}));
  connect(gain3.y, prescribedHeatFlow_outer[10].Q_flow)
    annotation(Line(points = {{-32.5028, 13.009}, {-16, 13.009}}, color = {0, 0, 127}));

  annotation(
    __MWORKS(version = "26.6.0", ContinueSimConfig(SaveContinueFile = "false", SaveBeforeStop = "false", NumberBeforeStop = 1, FixedContinueInterval = "false", ContinueIntervalLength = 100, ContinueTimeVector)),
    Diagram(coordinateSystem(extent = {{-260, -150}, {370, 200}}, grid = {2, 2})),
    experiment(Algorithm = Dassl, InlineIntegrator = false, InlineStepSize = false, Interval = 0.5, StartTime = 0, StopTime = 3600, StoreEventValue = 0, Tolerance = 0.0001));
end v4;
