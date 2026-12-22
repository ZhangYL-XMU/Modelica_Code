within SFR_Stirling.Structure.PrimaryLoop;
model v3 "变物性迎风一回路v3"
  import SI = Modelica.Units.SI;

  //===========================================================================
  // 顶层可调标定参数（主泵额定相电压）
  //===========================================================================
  parameter SI.Voltage V_pump_nom(min = 0.0) = 205.90
    "一回路双联电磁泵额定相电压有效值 RMS（立式高程闭合配置，精确补偿浮升助推标定至 280.60 kg/s）[V]" 
    annotation(Dialog(tab = "主泵", group = "电磁泵供电"));

  inner Modelica.Fluid.System system(allowFlowReversal = true) 
    annotation(Placement(transformation(origin = {-300, 180}, extent = {{-10, -10}, {10, 10}})));

  //===========================================================================
  // 回路管段、上下腔室与标准温度传感器（全变物性 Sodium_IAEA + 稳态初值预对齐）
  //===========================================================================
  SFR_Stirling.Fluid.Pipes.pipe_upwind pipe_static1(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    N = 5,
    L_total = 10,
    Dh = 0.30,
    height_ab = -4.45 "热段自堆芯出口 2.55 m 升至 IHX 壳侧入口 7.00 m",
    wallHeatTransfer = false,
    momentumDynamics = Modelica.Fluid.Types.Dynamics.SteadyState,
    initFromEnthalpy = false,
    T_start = 828.22 "热段稳态初温 555.07℃",
    m_flow_start = 280.6) 
    annotation(Placement(transformation(origin = {190, 132}, extent = {{-12, -12}, {12, 12}})));

  SFR_Stirling.Fluid.Pipes.pipe_upwind pipe_static2(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    N = 5,
    L_total = 10,
    Dh = 0.30,
    height_ab = 2.35 "冷段自泵出口 2.35 m 降至下腔室 0.00 m，与堆芯/热段/IHX 严格闭合至 0.000 m",
    wallHeatTransfer = false,
    momentumDynamics = Modelica.Fluid.Types.Dynamics.SteadyState,
    initFromEnthalpy = false,
    T_start = 715.48 "冷段稳态初温 442.33℃",
    m_flow_start = 280.6) 
    annotation(Placement(transformation(origin = {184, -132}, extent = {{12, -12}, {-12, 12}})));

  SFR_Stirling.Fluid.Vessels.MixingVolume volume(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    nPorts_a = 5,
    nPorts_b = 2,
    V = 10,
    T_start = 828.22 "上腔室稳态混合初温 555.07℃") 
    annotation(Placement(transformation(origin = {10, 114}, extent = {{-12, -12}, {12, 12}}, rotation = 90)));

  SFR_Stirling.Fluid.Vessels.MixingVolume volume1(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    nPorts_a = 1,
    nPorts_b = 6,
    V = 10,
    T_start = 715.48 "下腔室稳态混合初温 442.33℃") 
    annotation(Placement(transformation(origin = {10, -114}, extent = {{-12, -12}, {12, 12}}, rotation = 90)));

  Modelica.Fluid.Sensors.Temperature T_sensor_in(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA)
    "下腔室堆芯入口混合温度传感器" 
    annotation(Placement(transformation(origin = {-46, -92}, extent = {{10, -10}, {-10, 10}})));

  Modelica.Fluid.Sensors.Temperature T_sensor_out(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA)
    "上腔室堆芯出口混合温度传感器" 
    annotation(Placement(transformation(origin = {-46, 134}, extent = {{10, -10}, {-10, 10}})));

  //===========================================================================
  // 平铺可见 5 通道堆芯并联子通道（4 燃料区 + 第 5 钢反射与控制棒旁流）
  //===========================================================================
  SFR_Stirling.Nuclear.CoreChannel ch1_inner(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    n_assy = 31,
    K_orifice = 9.08,
    importanceWeight = 0.2237,
    Q_init = 8.948e6,
    T_in_start = 715.48,
    T_out_start = 838.07,
    m_flow_start = 1.8629,
    T_ref_fuel = 882.59,
    T_ref_clad = 785.85,
    T_ref_coolant = 782.77)
    "内区燃料通道（第 1–4 圈，31 组）" 
    annotation(Placement(transformation(origin = {-102, 20}, extent = {{-14, -26}, {14, 26}})));

  SFR_Stirling.Nuclear.CoreChannel ch2_middle(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    n_assy = 48,
    K_orifice = 9.36,
    importanceWeight = 0.3439,
    Q_init = 13.808e6,
    T_in_start = 715.48,
    T_out_start = 838.07,
    m_flow_start = 1.8566,
    T_ref_fuel = 882.24,
    T_ref_clad = 785.84,
    T_ref_coolant = 782.77)
    "中区燃料通道（第 5–6 圈，48 组）" 
    annotation(Placement(transformation(origin = {-46, 20}, extent = {{-14, -26}, {14, 26}})));

  SFR_Stirling.Nuclear.CoreChannel ch3_outer7(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    n_assy = 36,
    K_orifice = 15.96,
    importanceWeight = 0.2221,
    Q_init = 9.608e6,
    T_in_start = 715.48,
    T_out_start = 837.93,
    m_flow_start = 1.7245,
    T_ref_fuel = 874.75,
    T_ref_clad = 785.54,
    T_ref_coolant = 782.69)
    "外区第 7 圈燃料通道（36 组）" 
    annotation(Placement(transformation(origin = {10, 20}, extent = {{-14, -26}, {14, 26}})));

  SFR_Stirling.Nuclear.CoreChannel ch4_ring8(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    n_assy = 24,
    K_orifice = 2.00,
    importanceWeight = 0.2103,
    Q_init = 7.636e6,
    T_in_start = 715.48,
    T_out_start = 838.30,
    m_flow_start = 2.0497,
    T_ref_fuel = 893.31,
    T_ref_clad = 786.27,
    T_ref_coolant = 782.89)
    "最外第 8 圈峰值热通道（24 组）" 
    annotation(Placement(transformation(origin = {66, 20}, extent = {{-14, -26}, {14, 26}})));

  SFR_Stirling.Fluid.Vessels.OrificeQuadratic ch5_bypass_orifice(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    K = 5124.87,
    A_ref = 10.0537e-4,
    n_parallel = 132)
    "第 5 钢反射与控制棒旁流入口节流孔板" 
    annotation(Placement(transformation(origin = {122, 2}, extent = {{-8, -8}, {8, 8}}, rotation = 90)));

  SFR_Stirling.Fluid.Pipes.pipe_upwind ch5_bypass_pipe(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    N = 2,
    n_pipe = 132,
    L_total = 2.55,
    Dh = 0.015,
    height_ab = -2.55,
    wallHeatTransfer = false,
    momentumDynamics = Modelica.Fluid.Types.Dynamics.SteadyState,
    initFromEnthalpy = false,
    T_start = 715.48,
    m_flow_start = 22.442 / 132.0)
    "第 5 非活性钢反射与控制棒绝热旁流管道（总高 2.55 m）" 
    annotation(Placement(transformation(origin = {122, 32}, extent = {{-14, -14}, {14, 14}}, rotation = 90)));

  //===========================================================================
  // 唯一全局高浓铀快谱点堆动力学与外部零扰动源
  //===========================================================================
  SFR_Stirling.Nuclear.PointKineticsFastU235 pointKinetics(
    useLocalReactivitySum = true,
    T_ref_fuel = 882.97 "燃料额定参考有效温度 [K]",
    T_ref_clad = 785.87 "包壳额定参考有效温度 [K]",
    T_ref_coolant = 782.78 "冷却剂额定参考有效温度 [K]",
    T_ref_core_in = 715.48 "堆芯入口额定参考钠温（442.33℃）[K]",
    T_ref_core_out = 828.22 "堆芯出口额定参考钠温（555.07℃）[K]") 
    annotation(Placement(transformation(origin = {-210, 20}, extent = {{-25, -30}, {25, 30}})));

  Modelica.Blocks.Sources.Constant constCR(k = 0) "无 PID：控制棒反应性恒为 0（自稳验证）" 
    annotation(Placement(transformation(origin = {-300, 74}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.Constant const1(k = 0) "其他外部反应性恒为 0" 
    annotation(Placement(transformation(origin = {-300, 30}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.Constant const3(k = 0) "外部中子源热功率恒为 0" 
    annotation(Placement(transformation(origin = {-210, 90}, extent = {{-10, -10}, {10, 10}}, rotation = 270)));

  //===========================================================================
  // 环形线性感应电磁泵（双联 ALIP）、膨胀箱、立式 IHX 与二次侧边界
  //===========================================================================
  SFR_Stirling.Fluid.Machines.ElectromagneticPump_ALIP pump1(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    nParallel = 2,
    D_m = 0.325,
    L_hyd = 1.26,
    L_inertia = 13.8131 "全回路真实流体惯性 I_loop_total=338.22 m^-1 折算长度 [m]",
    V_nom = V_pump_nom,
    momentumDynamics = Modelica.Fluid.Types.Dynamics.DynamicFreeInitial,
    energyDynamics = Modelica.Fluid.Types.Dynamics.FixedInitial,
    initFromEnthalpy = false,
    T_start = 715.48,
    m_flow_start = 280.6,
    height_ab = 0.0,
    includeJouleHeating = true,
    includeFrictionHeating = true) 
    annotation(Placement(transformation(origin = {246, -132}, extent = {{14, -14}, {-14, 14}})));

  SFR_Stirling.Fluid.Vessels.ExpansionTank expansionTank(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    A = 1,
    V0 = 0.001,
    level_start = 1,
    p_start = 100000.0,
    h_start = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA.specificEnthalpy_pTX(
      100000.0, 828.22, SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA.reference_X)
      "热段 555.07℃ 变物性精确比焓") 
    annotation(Placement(transformation(origin = {232, 190}, extent = {{-12, -12}, {12, 12}})));

  SFR_Stirling.Fluid.Vessels.SpecifiedResistance resistance_toBoundary(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    R = 0.1) 
    annotation(Placement(transformation(origin = {254, 156}, extent = {{-10, -10}, {10, 10}})));

  SFR_Stirling.Thermal.HeatExchange.IHX ihx(
    redeclare package Medium_shell = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    redeclare package Medium_tube = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    height_ab_shell = 4.65 "立式壳程自 7.00 m 下降至 2.35 m（逆流管程自动取 -4.65 m）",
    allowFlowReversal = true,
    T_shell_in_start = 828.22,
    T_shell_out_start = 715.34,
    T_tube_in_start = 703.15,
    T_tube_out_start = 805.64) 
    annotation(Placement(transformation(origin={332,11},
extent={{35,34},{-35,-34}},
rotation=90)));

  Modelica.Fluid.Sources.MassFlowSource_T boundary3(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    nPorts = 1,
    m_flow = 308.4,
    T(displayUnit = "degC") = 703.15) 
    annotation(Placement(transformation(origin = {420, -40}, extent = {{10, -10}, {-10, 10}})));

  Modelica.Fluid.Sources.Boundary_pT boundary2(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    nPorts = 1,
    p = 100000,
    T = 803.15) 
    annotation(Placement(transformation(origin = {420, 64}, extent = {{10, -10}, {-10, 10}})));

equation
  //---------------------------------------------------------------------------
  // 1. 堆芯 5 并联子通道与上下腔室、温度传感器流体连接
  //---------------------------------------------------------------------------
  connect(volume1.port_b[1], ch1_inner.port_a) 
    annotation(Line(points = {{10, -106.8}, {10, -76}, {-102, -76}, {-102, -6}}, color = {0, 127, 255}));
  connect(volume1.port_b[2], ch2_middle.port_a) 
    annotation(Line(points = {{10, -106.8}, {10, -76}, {-46, -76}, {-46, -6}}, color = {0, 127, 255}));
  connect(volume1.port_b[3], ch3_outer7.port_a) 
    annotation(Line(points = {{10, -106.8}, {10, -6}}, color = {0, 127, 255}));
  connect(volume1.port_b[4], ch4_ring8.port_a) 
    annotation(Line(points = {{10, -106.8}, {10, -76}, {66, -76}, {66, -6}}, color = {0, 127, 255}));
  connect(volume1.port_b[5], ch5_bypass_orifice.port_a) 
    annotation(Line(points = {{10, -106.8}, {10, -76}, {122, -76}, {122, -6}}, color = {0, 127, 255}));
  connect(ch5_bypass_orifice.port_b, ch5_bypass_pipe.portA) 
    annotation(Line(points = {{122, 10}, {122, 18}}, color = {0, 127, 255}));

  connect(ch1_inner.port_b, volume.port_a[1]) 
    annotation(Line(points = {{-102, 46}, {-102, 92}, {10, 92}, {10, 106.8}}, color = {0, 127, 255}));
  connect(ch2_middle.port_b, volume.port_a[2]) 
    annotation(Line(points = {{-46, 46}, {-46, 92}, {10, 92}, {10, 106.8}}, color = {0, 127, 255}));
  connect(ch3_outer7.port_b, volume.port_a[3]) 
    annotation(Line(points = {{10, 46}, {10, 106.8}}, color = {0, 127, 255}));
  connect(ch4_ring8.port_b, volume.port_a[4]) 
    annotation(Line(points = {{66, 46}, {66, 92}, {10, 92}, {10, 106.8}}, color = {0, 127, 255}));
  connect(ch5_bypass_pipe.portB, volume.port_a[5]) 
    annotation(Line(points = {{122, 46}, {122, 92}, {10, 92}, {10, 106.8}}, color = {0, 127, 255}));

  connect(volume1.port_b[6], T_sensor_in.port) 
    annotation(Line(points = {{10, -106.8}, {-46, -106.8}, {-46, -102}}, color = {0, 127, 255}));
  connect(volume.port_b[2], T_sensor_out.port) 
    annotation(Line(points = {{10, 121.2}, {-46, 121.2}, {-46, 124}}, color = {0, 127, 255}));

  //---------------------------------------------------------------------------
  // 2. 主回路热段、冷段、双联 ALIP 电磁泵、膨胀箱与立式 IHX 流体连接
  //---------------------------------------------------------------------------
  connect(volume.port_b[1], pipe_static1.portA) 
    annotation(Line(points = {{10, 121.2}, {10, 132}, {178, 132}}, color = {0, 127, 255}));
  connect(pipe_static1.portB, ihx.shell_in) 
    annotation(Line(origin={0,0},
points={{202.02664,131.978},{310.913846,131.978},{310.913846,46.7}},
color={0,127,255}));
  connect(ihx.shell_out, pump1.port_a) 
    annotation(Line(origin={0,0},
points={{310.913846,-24.7},{310.913846,-132},{260,-132}},
color={0,127,255}));
  connect(pump1.port_b, pipe_static2.portA) 
    annotation(Line(points = {{232, -132}, {196, -132}}, color = {0, 127, 255}));
  connect(pipe_static2.portB, volume1.port_a[1]) 
    annotation(Line(points = {{172, -132}, {10, -132}, {10, -121.2}}, color = {0, 127, 255}));
  connect(expansionTank.port, resistance_toBoundary.port_a) 
    annotation(Line(points = {{232, 180}, {232, 156}, {244, 156}}, color = {0, 127, 255}));
  connect(resistance_toBoundary.port_b, pipe_static1.portB) 
    annotation(Line(points = {{264, 156}, {274, 156}, {274, 132}, {202, 132}}, color = {0, 127, 255}));
  connect(boundary3.ports[1], ihx.tube_in) 
    annotation(Line(origin={0,0},
points={{410,-40},{352.393846,-40},{352.393846,-24.7}},
color={0,127,255}));
  connect(ihx.tube_out, boundary2.ports[1]) 
    annotation(Line(origin={0,0},
points={{352.393846,46.7},{352.393846,64},{410,64}},
color={0,127,255}));

  //---------------------------------------------------------------------------
  // 3. 唯一全局快谱点堆与 4 燃料通道、温度传感器纯显式信号连接（方案 B）
  //---------------------------------------------------------------------------
  connect(constCR.y, pointKinetics.Reactivity_CR) 
    annotation(Line(points = {{-289, 74}, {-280, 74}, {-280, 44}, {-237.5, 44}}, color = {0, 0, 127}));
  connect(const1.y, pointKinetics.Reactivity_Other) 
    annotation(Line(points = {{-289, 30}, {-276, 30}, {-276, 36.2}, {-237.5, 36.2}}, color = {0, 0, 127}));
  connect(const3.y, pointKinetics.Q_in) 
    annotation(Line(points = {{-210, 79}, {-210, 53}}, color = {0, 0, 127}));

  connect(pointKinetics.Q_ch[1], ch1_inner.Q_channel) 
    annotation(Line(points = {{-182.5, 14}, {-152, 14}, {-152, 20}, {-117.4, 20}}, color = {0, 0, 127}));
  connect(pointKinetics.Q_ch[2], ch2_middle.Q_channel) 
    annotation(Line(points = {{-182.5, 14}, {-152, 14}, {-152, 64}, {-72, 64}, {-72, 20}, {-61.4, 20}}, color = {0, 0, 127}));
  connect(pointKinetics.Q_ch[3], ch3_outer7.Q_channel) 
    annotation(Line(points = {{-182.5, 14}, {-152, 14}, {-152, 70}, {-16, 70}, {-16, 20}, {-5.4, 20}}, color = {0, 0, 127}));
  connect(pointKinetics.Q_ch[4], ch4_ring8.Q_channel) 
    annotation(Line(points = {{-182.5, 14}, {-152, 14}, {-152, 76}, {40, 76}, {40, 20}, {50.6, 20}}, color = {0, 0, 127}));

  connect(ch1_inner.rho_local, pointKinetics.rho_local_ch[1]) 
    annotation(Line(points = {{-117.4, 5.7}, {-132, 5.7}, {-132, -32}, {-254, -32}, {-254, 20}, {-237.5, 20}}, color = {0, 0, 127}));
  connect(ch2_middle.rho_local, pointKinetics.rho_local_ch[2]) 
    annotation(Line(points = {{-61.4, 5.7}, {-78, 5.7}, {-78, -38}, {-254, -38}, {-254, 20}, {-237.5, 20}}, color = {0, 0, 127}));
  connect(ch3_outer7.rho_local, pointKinetics.rho_local_ch[3]) 
    annotation(Line(points = {{-5.4, 5.7}, {-22, 5.7}, {-22, -44}, {-254, -44}, {-254, 20}, {-237.5, 20}}, color = {0, 0, 127}));
  connect(ch4_ring8.rho_local, pointKinetics.rho_local_ch[4]) 
    annotation(Line(points = {{50.6, 5.7}, {34, 5.7}, {34, -50}, {-254, -50}, {-254, 20}, {-237.5, 20}}, color = {0, 0, 127}));

  connect(T_sensor_in.T, pointKinetics.T_core_in) 
    annotation(Line(points = {{-53, -92}, {-262, -92}, {-262, 3.8}, {-237.5, 3.8}}, color = {0, 0, 127}));
  connect(T_sensor_out.T, pointKinetics.T_core_out) 
    annotation(Line(points = {{-53, 134}, {-270, 134}, {-270, -4}, {-237.5, -4}}, color = {0, 0, 127}));

  annotation(
    __MWORKS(
      version = "26.6.0",
      ContinueSimConfig(
        SaveContinueFile = "false",
        SaveBeforeStop = "false",
        NumberBeforeStop = 1,
        FixedContinueInterval = "false",
        ContinueIntervalLength = 100,
        ContinueTimeVector)),
    Diagram(coordinateSystem(extent = {{-340, -180}, {460, 220}}, grid = {2, 2})),
    experiment(
      Algorithm = Dassl,
      InlineIntegrator = false,
      InlineStepSize = false,
      Interval = 0.5,
      StartTime = 0,
      StopTime = 3600,
      StoreEventValue = 0,
      Tolerance = 0.0001));
end v3;