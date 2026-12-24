within SFR_Stirling.Structure.SecondLoop;
model v2 "变物性物理耦合二回路"
  import SI = Modelica.Units.SI;

  //===========================================================================
  // 顶层可调运行与水力/冷却水参数（支持一键切换冷却水工况与标定主泵）
  //===========================================================================
  parameter SI.Voltage V_pump2_nom(min = 0.0) = 214.15
    "二回路双联电磁泵额定相电压有效值 RMS [V]" 
    annotation(Dialog(tab = "主泵与水力", group = "二回路电磁泵"));
  parameter Real K_orifice_loop2(min = 0.0) = 26.2
    "加热器集管与折流管路等效局部阻力系数 [-]" 
    annotation(Dialog(tab = "主泵与水力", group = "回路阻力"));
  parameter SI.MassFlowRate m_flow_water_nom(min = 1.0) = 834.0
    "冷却水额定总质量流量 [kg/s]" 
    annotation(Dialog(tab = "冷却水侧", group = "运行工况"));
  parameter SI.Temperature T_water_in_nom = 293.15
    "冷却水进口额定温度 [K]" 
    annotation(Dialog(tab = "冷却水侧", group = "运行工况"));
  parameter SI.Pressure p_water_out_nom = 2.0e5
    "冷却水出口边界压力 [Pa]" 
    annotation(Dialog(tab = "冷却水侧", group = "运行工况"));
  parameter Integer n_pipe_water(min = 1) = 56000
    "冷却水侧折流单程并联通道数（5程等效对应280000根冷却管）[-]" 
    annotation(Dialog(tab = "冷却水侧", group = "冷却器壳程几何"));
  parameter SI.Length L_water_path(min = 1.0e-3) = 0.60
    "冷却水侧折流等效流程长度（5程 x 0.12 m）[m]" 
    annotation(Dialog(tab = "冷却水侧", group = "冷却器壳程几何"));
  parameter SI.Length Dh_water(min = 1.0e-5) = 0.002316
    "冷却水侧壳程当量水力直径 [m]" 
    annotation(Dialog(tab = "冷却水侧", group = "冷却器壳程几何"));
  parameter SI.Area A_cross_water(min = 1.0e-9) = 2.910e-6
    "冷却水侧单通道净流通面积 [m2]" 
    annotation(Dialog(tab = "冷却水侧", group = "冷却器壳程几何"));
  parameter SI.Length P_heat_water(min = 1.0e-5) = 0.0050265
    "冷却水侧单通道有效换热周长 [m]" 
    annotation(Dialog(tab = "冷却水侧", group = "冷却器壳程几何"));

  inner Modelica.Fluid.System system(allowFlowReversal = true) 
    annotation(Placement(transformation(origin = {-240, 185}, extent = {{-10, -10}, {10, 10}})));

  //===========================================================================
  // 一次侧边界（严格镜像变物性一回路稳态工况）与立式逆流 IHX
  //===========================================================================
  Modelica.Fluid.Sources.MassFlowSource_T primary_in(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    nPorts = 1,
    m_flow = 280.602672,
    T = 825.864603)
    "一次侧入口边界（552.71℃，280.603 kg/s）" 
    annotation(Placement(transformation(origin = {-230, 25.84}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Fluid.Sources.Boundary_pT primary_out(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    nPorts = 1,
    p = 149268.24,
    T = 713.015865)
    "一次侧出口压力边界（149.27 kPa，439.87℃）" 
    annotation(Placement(transformation(origin = {-230, -5.84}, extent = {{-10, -10}, {10, 10}})));

  SFR_Stirling.Thermal.HeatExchange.IHX ihx(
    redeclare package Medium_shell = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    redeclare package Medium_tube = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    N = 40,
    L_total = 5.62,
    height_ab_shell = 5.62,
    height_ab_tube = -5.62,
    allowFlowReversal = true,
    T_shell_in_start = 825.864603,
    T_shell_out_start = 713.0154760220317,
    T_tube_in_start = 703.1496721102108,
    T_tube_out_start = 805.643818825908,
    T_shell_start_vec = {
      821.7953960227928, 817.8040186140068, 813.8889564710053, 810.048721026988, 806.2818494288556,
      802.5869044756813, 798.9624745212639, 795.4071733440157, 791.9196399872253, 788.4985385725427,
      785.1425580893416, 781.8504121624327, 778.6208388004301, 775.4526001269143, 772.3444820963817,
      769.2952941968218, 766.3038691406332, 763.3690625454594, 760.4897526064022, 757.66483976096,
      754.8932463479354, 752.1739162614488, 749.5058146011094, 746.8879273193072, 744.3192608664993,
      741.798841835306, 739.325716604139, 736.8989509810394, 734.5176298483276, 732.1808568086142,
      729.8877538326745, 727.6374609096267, 725.4291356998244, 723.2619531908173, 721.1351053567066,
      719.0478008211745, 716.9992645244469, 714.9887373944028, 713.0154760220317},
    T_tube_start_vec = {
      704.9422772965573, 706.7687061622473, 708.6296331816823, 710.5257470798676, 712.4577511322799,
      714.426363469164, 716.4323173841229, 718.4763616468434, 720.5592608197668, 722.6817955784988,
      724.8447630357131, 727.0489770682752, 729.2952686472803, 731.5844861706586, 733.9174957979594,
      736.2951817868927, 738.7184468311387, 741.1882123989117, 743.7054190716863, 746.2710268824499,
      748.8860156527787, 751.5513853279617, 754.2681563093344, 757.0373697828948, 759.8600880432025,
      762.7373948114625, 765.6703955466065, 768.6602177480822, 771.7080112489506, 774.8149484977772,
      777.9822248276855, 781.2110587107976, 784.50269199617, 787.8583901291646, 791.2794423500563,
      794.7671618695074, 798.3228860183732, 801.9479763691137, 805.643818825908},
    T_wall_start_vec = {
      813.5941036662522, 809.7534642891501, 805.9862737794961, 802.2910978026666, 798.6665269344494,
      795.1111765897698, 791.6236869176357, 788.2027226653834, 784.8469730151169, 781.5551513950289,
      778.3259952681287, 775.1582659007115, 772.0507481127582, 769.002250012289, 766.0116027155558,
      763.0776600548156, 760.199298275302, 757.3754157228911, 754.6049325238372, 751.8867902578537,
      749.2199516257103, 746.603400112424, 744.0361396470316, 741.517194259854, 739.0456077380774,
      736.6204432804132, 734.240783151525, 731.9057283368518, 729.6143981983992, 727.3659301320129,
      725.1594792266028, 722.9942179257364, 720.8693356919795, 718.7840386743208, 716.7375493789792,
      714.7291063438639, 712.7579638169158, 710.8233914385402, 708.9246739283093})
    "立式逆流中间换热器" 
    annotation(Placement(transformation(origin = {-130, 10}, extent = {{-36, -36}, {36, 36}})));

  //===========================================================================
  // 二回路液态钠主回路（全 Sodium_IAEA，立式高程闭合 ΣΔz = 0.000 m）
  //===========================================================================
  SFR_Stirling.Fluid.Pipes.pipe_upwind pipe_hot2(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    N = 5,
    n_pipe = 2,
    L_total = 10.0,
    Dh = 0.30,
    height_ab = 0.50,
    wallHeatTransfer = false,
    allowFlowReversal = true,
    momentumDynamics = Modelica.Fluid.Types.Dynamics.SteadyState,
    initFromEnthalpy = false,
    p_start = 2.6e5,
    T_start = 805.6438187423901,
    useInitialProfile = true,
    T_start_vec = {
      805.6438187938302, 805.6438187604582, 805.6438187257243, 805.6438186895474},
    m_flow_start = 154.20035733947952)
    "二回路热段输钠管道" 
    annotation(Placement(transformation(origin = {-40, 140}, extent = {{-14, -14}, {14, 14}})));

  SFR_Stirling.Fluid.Vessels.MixingVolume volume_buf(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    nPorts_a = 1,
    nPorts_b = 2,
    V = 2.0,
    p_start = 2.6e5,
    T_start = 805.6438184141683)
    "热段液态钠缓冲罐" 
    annotation(Placement(transformation(origin = {30, 140}, extent = {{-12, -12}, {12, 12}})));

  Modelica.Fluid.Sensors.Temperature T_ihx_out(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA)
    "二回路热段钠温传感器" 
    annotation(Placement(transformation(origin = {30, 185}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));

  SFR_Stirling.Fluid.Pipes.pipe_upwind heater_Na(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    N = 21,
    n_pipe = 12800,
    L_total = 0.50,
    Dh = 0.004337,
    A_cross = 2.0440e-5,
    P_heat = 0.0188496,
    height_ab = 0.50,
    wallHeatTransfer = true,
    CF_HeatTransfer = 1.0,
    allowFlowReversal = true,
    momentumDynamics = Modelica.Fluid.Types.Dynamics.SteadyState,
    initFromEnthalpy = false,
    p_start = 2.5e5,
    T_start = 723.977034438562,
    useInitialProfile = true,
    T_start_vec = {
      786.2689840978867, 770.5508626945629, 757.7796608985906, 747.3890003530363, 738.9254873499519,
      732.0250295460714, 726.3943920232674, 721.7967885498826, 718.0405760313159, 714.9703409087413,
      712.4598373529919, 710.406366815184, 708.7262859185129, 707.3514026793883, 706.2260758630474,
      705.3048736325193, 704.550679041599, 703.9331539202951, 703.4274911815236, 703.0133999128694},
    T_wall_start = 720.7850485797065,
    m_flow_start = 0.024093805837199354)
    "斯特林加热器钠侧壳程通道（160缸12800根）" 
    annotation(Placement(transformation(origin = {120, 140}, extent = {{-14, 14}, {14, -14}})));

  SFR_Stirling.Fluid.Vessels.OrificeQuadratic orifice_loop2(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    K = K_orifice_loop2,
    A_ref = 0.0706858,
    n_parallel = 2)
    "加热器集管与管路等效节流孔" 
    annotation(Placement(transformation(origin = {205, 140}, extent = {{-12, -12}, {12, 12}})));

  SFR_Stirling.Fluid.Pipes.pipe_upwind pipe_cold2(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    N = 5,
    n_pipe = 2,
    L_total = 10.0,
    Dh = 0.30,
    height_ab = 4.62,
    wallHeatTransfer = false,
    allowFlowReversal = true,
    momentumDynamics = Modelica.Fluid.Types.Dynamics.SteadyState,
    initFromEnthalpy = false,
    p_start = 2.2e5,
    T_start = 703.013399788638,
    useInitialProfile = true,
    T_start_vec = {
      703.0133998656679, 703.0133998160352, 703.0133997638477, 703.0133997090016},
    m_flow_start = 154.20035735881422)
    "二回路冷段回流管道" 
    annotation(Placement(transformation(origin = {150, -175}, extent = {{14, -14}, {-14, 14}})));

  SFR_Stirling.Fluid.Machines.ElectromagneticPump_ALIP pump2(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    nParallel = 2,
    D_m = 0.360,
    L_hyd = 1.26,
    L_inertia = 8.752,
    V_nom = V_pump2_nom,
    height_ab = 0.0,
    allowFlowReversal = true,
    momentumDynamics = Modelica.Fluid.Types.Dynamics.DynamicFreeInitial,
    energyDynamics = Modelica.Fluid.Types.Dynamics.FixedInitial,
    initFromEnthalpy = false,
    p_start = 2.2e5,
    T_start = 703.1496721102108,
    m_flow_start = 308.4007146569116,
    includeJouleHeating = true,
    includeFrictionHeating = true)
    "二回路双联ALIP电磁泵" 
    annotation(Placement(transformation(origin = {-10, -175}, extent = {{14, -14}, {-14, 14}})));

  SFR_Stirling.Fluid.Vessels.ExpansionTank expansionTank2(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    A = 1.0,
    V0 = 0.001,
    level_start = 0.9973128854740893,
    p_start = 220000.0,
    h_start = 541503.7522207611)
    "二回路定压膨胀箱（220 kPa）" 
    annotation(Placement(transformation(origin = {60, -242}, extent = {{-12, -12}, {12, 12}})));

  SFR_Stirling.Fluid.Vessels.SpecifiedResistance resistance_exp2(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    R = 0.1)
    "膨胀箱连接阻力" 
    annotation(Placement(transformation(origin = {60, -200}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  Modelica.Fluid.Sensors.Temperature T_ihx_in(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA)
    "二回路冷段钠温传感器" 
    annotation(Placement(transformation(origin = {-65, -210}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  //===========================================================================
  // 加热壁/冷却壁夹心层与可替换动力转换核心
  //===========================================================================
  SFR_Stirling.Thermal.Wall.WallConduction wall_heater(
    redeclare package Material = SFR_Stirling.Media.Solids.Steel316_IAEA,
    N = 20,
    n_tubes = 12800,
    r_in = 0.002,
    r_out = 0.003,
    L_total = 0.50,
    T_start = 711.0381288593455,
    T_start_vec = {
      738.0944948741014, 731.2543939312322, 725.7011959682391, 721.1865768288669, 717.5118515335135,
      714.5176363501557, 712.0757314087584, 710.0827552171913, 708.455144775826, 707.1252157394637,
      706.0380456927488, 705.1489983769828, 704.4217491126064, 703.8267040167959, 703.3397301594651,
      702.9411324101676, 702.6148268769845, 702.3476716467682, 702.1289238412182, 701.9497984258257})
    "加热器圆柱管壁径向导热层" 
    annotation(Placement(transformation(origin = {120, 96}, extent = {{-12, -12}, {12, 12}}, rotation = 90)));

  SFR_Stirling.Thermal.Wall.HeatPortManifold manifold_h(n = 20)
    "加热器内壁多段热口汇流器" 
    annotation(Placement(transformation(origin = {120, 62}, extent = {{-12, -12}, {12, 12}}, rotation = -90)));

  replaceable SFR_Stirling.Stirling.StirlingEngine.DA_Engine_Avg powerConversion(
    P_m = 1.47894e7,
    T_wh_start = 701.1391435718543,
    T_wc_start = 306.1613835550514) 
    constrainedby SFR_Stirling.Stirling.Interfaces.PartialPowerConversion
    "可替换斯特林动力转换核心" 
    annotation(
      choicesAllMatching = true,
      Placement(transformation(origin={120,4},
extent={{-24,-24},{24,24}})));

  SFR_Stirling.Thermal.Wall.HeatPortManifold manifold_c(n = 20)
    "冷却器内壁多段热口汇流器" 
    annotation(Placement(transformation(origin = {120, -54}, extent = {{-12, -12}, {12, 12}}, rotation = 90)));

  SFR_Stirling.Thermal.Wall.WallConduction wall_cooler(
    redeclare package Material = SFR_Stirling.Media.Solids.Steel316_IAEA,
    N = 20,
    n_tubes = 280000,
    r_in = 0.0005,
    r_out = 0.0008,
    L_total = 0.12,
    T_start = 303.8055673318915,
    T_start_vec = {
      302.43749356524296, 302.62989601908487, 302.81238333404394, 302.9854638560331, 303.14962013499803,
      303.3053102065004, 303.4529688124906, 303.5930085638485, 303.72582104719714, 303.85177787841684,
      303.97123170520814, 304.08451716097375, 304.19195177220837, 304.2938368215078, 304.3904581682284,
      304.48208702875013, 304.56898071822144, 304.65138335558714, 304.7295265336268, 304.8036299556613})
    "冷却器圆柱管壁径向导热层" 
    annotation(Placement(transformation(origin = {120, -86}, extent = {{-12, -12}, {12, 12}}, rotation = -90)));

  //===========================================================================
  // 冷却水侧（默认 834 kg/s，20→28.5℃，5程折流管外水壳程稳定湍流）
  //===========================================================================
  Modelica.Fluid.Sources.MassFlowSource_T water_in(
    redeclare package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater,
    nPorts = 1,
    m_flow = m_flow_water_nom,
    T = T_water_in_nom)
    "冷却水进口质量流源" 
    annotation(Placement(transformation(origin = {25, -120}, extent = {{-10, -10}, {10, 10}})));

  SFR_Stirling.Fluid.Pipes.pipe_upwind cooler_water(
    redeclare package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater,
    N = 21,
    n_pipe = n_pipe_water,
    L_total = L_water_path,
    Dh = Dh_water,
    A_cross = A_cross_water,
    P_heat = P_heat_water,
    height_ab = 0.0,
    wallHeatTransfer = true,
    CF_HeatTransfer = 1.0,
    allowFlowReversal = true,
    momentumDynamics = Modelica.Fluid.Types.Dynamics.SteadyState,
    initFromEnthalpy = false,
    p_start = p_water_out_nom,
    T_start = 298.35659003758343,
    useInitialProfile = true,
    T_start_vec = {
      293.8224649524408, 294.46025431953586, 295.0651481322238, 295.63883585648693, 296.182920918782,
      296.69892501376967, 297.1882922039386, 297.65239282039175, 298.09252717373386, 298.509929083673,
      298.9057692356259, 299.2811583722966, 299.6371503278871, 299.97474491228974, 300.2948906523106,
      300.59848739668234, 300.8863887913386, 301.1594046311456, 301.41830309401934, 301.6638128630958},
    T_wall_start = 301.4429360359244,
    m_flow_start = m_flow_water_nom / (n_pipe_water * 1.0))
    "冷却器管外水侧5程折流壳程通道" 
    annotation(Placement(transformation(origin = {120, -120}, extent = {{-14, -14}, {14, 14}})));

  Modelica.Fluid.Sources.Boundary_pT water_out(
    redeclare package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater,
    nPorts = 1,
    p = p_water_out_nom,
    T = 301.65)
    "冷却水出口压力边界" 
    annotation(Placement(transformation(origin = {205, -120}, extent = {{10, -10}, {-10, 10}})));

  //===========================================================================
  // 系统级能量守恒观测变量
  //===========================================================================
  SI.HeatFlowRate Q_ihx_shell "一次侧通过IHX传出热功率 [W]";
  SI.HeatFlowRate Q_ihx_tube "二次侧通过IHX吸收热功率 [W]";
  SI.HeatFlowRate Q_heater_Na "加热器钠侧向壁面传热功率 [W]";
  SI.HeatFlowRate Q_water_abs "冷却水侧吸收排热功率 [W]";
  SI.Power Q_sys_balance_err "全系统稳态能量收支差值 [W]";

equation
  // 1. 一次侧边界连接
  connect(primary_in.ports[1], ihx.shell_in) 
    annotation(Line(points = {{-220, 25.84}, {-166, 25.84}}, color = {0, 127, 255}));
  connect(ihx.shell_out, primary_out.ports[1]) 
    annotation(Line(points = {{-166, -5.84}, {-220, -5.84}}, color = {0, 127, 255}));

  // 2. 二回路钠主回路闭环（逆流立式 IHX -> 热段 -> 缓冲罐 -> 加热器 -> 节流孔 -> 冷段 -> ALIP泵 -> IHX）
  connect(ihx.tube_out, pipe_hot2.portA) 
    annotation(Line(points = {{-130, 46}, {-130, 140}, {-54, 140}}, color = {0, 127, 255}));
  connect(pipe_hot2.portB, volume_buf.port_a[1]) 
    annotation(Line(points = {{-26, 140}, {18, 140}}, color = {0, 127, 255}));
  connect(volume_buf.port_b[1], heater_Na.portA) 
    annotation(Line(points = {{42, 140}, {106, 140}}, color = {0, 127, 255}));
  connect(volume_buf.port_b[2], T_ihx_out.port) 
    annotation(Line(points = {{42, 140}, {42, 165}, {30, 165}, {30, 175}}, color = {0, 127, 255}));
  connect(heater_Na.portB, orifice_loop2.port_a) 
    annotation(Line(points = {{134, 140}, {193, 140}}, color = {0, 127, 255}));
  connect(orifice_loop2.port_b, pipe_cold2.portA) 
    annotation(Line(points = {{217, 140}, {255, 140}, {255, -175}, {164, -175}}, color = {0, 127, 255}));
  connect(pipe_cold2.portB, pump2.port_a) 
    annotation(Line(points = {{136, -175}, {4, -175}}, color = {0, 127, 255}));
  connect(pump2.port_b, ihx.tube_in) 
    annotation(Line(points = {{-24, -175}, {-130, -175}, {-130, -26}}, color = {0, 127, 255}));
  connect(pump2.port_b, T_ihx_in.port) 
    annotation(Line(points = {{-65, -175}, {-65, -200}}, color = {0, 127, 255}));

  // 3. 膨胀箱定压支路（接于泵吸入端）
  connect(expansionTank2.port, resistance_exp2.port_a) 
    annotation(Line(points = {{60, -230}, {60, -210}}, color = {0, 127, 255}));
  connect(resistance_exp2.port_b, pump2.port_a) 
    annotation(Line(points = {{60, -190}, {60, -175}, {4, -175}}, color = {0, 127, 255}));

  // 4. 加热壁/动力转换/冷却壁垂直纯显式热传导链
  connect(heater_Na.wall, wall_heater.port_b) 
    annotation(Line(points = {{120, 134.7}, {120, 109.2}}, color = {191, 0, 0}));
  connect(wall_heater.port_a, manifold_h.port_a) 
    annotation(Line(points = {{120, 82.8}, {120, 74}}, color = {191, 0, 0}));
  connect(manifold_h.port_b, powerConversion.heatPort_h) 
    annotation(Line(origin={0,0},
points={{120,50},{120,28}},
color={191,0,0}));
  connect(powerConversion.heatPort_c, manifold_c.port_b) 
    annotation(Line(origin={0,0},
points={{120,-20},{120,-42}},
color={191,0,0}));
  connect(manifold_c.port_a, wall_cooler.port_a) 
    annotation(Line(points = {{120, -66}, {120, -72.8}}, color = {191, 0, 0}));
  connect(wall_cooler.port_b, cooler_water.wall) 
    annotation(Line(points = {{120, -99.2}, {120, -114.7}}, color = {191, 0, 0}));

  // 5. 冷却水侧流路
  connect(water_in.ports[1], cooler_water.portA) 
    annotation(Line(points = {{35, -120}, {106, -120}}, color = {0, 127, 255}));
  connect(cooler_water.portB, water_out.ports[1]) 
    annotation(Line(points = {{134, -120}, {195, -120}}, color = {0, 127, 255}));

  // 6. 系统能量监测
  Q_ihx_shell = ihx.Q_shell;
  Q_ihx_tube = ihx.Q_tube;
  Q_heater_Na = -sum(heater_Na.Q);
  Q_water_abs = sum(cooler_water.Q);
  Q_sys_balance_err = Q_ihx_tube + pump2.Q_to_Na_total - powerConversion.P_elec - Q_water_abs - powerConversion.Q_amb;

  annotation(
    __MWORKS(version = "26.6.0"),
    Diagram(coordinateSystem(extent = {{-270, -275}, {290, 220}}, grid = {2, 2})),
    experiment(
      Algorithm = Dassl,
      Interval = 1.0,
      StartTime = 0.0,
      StopTime = 3600.0,
      Tolerance = 1.0e-4),
    Documentation(info = "<html>
<h4>功能说明</h4>
<p>全变物性物理耦合二回路系统模型：一次侧镜像 3600 s 稳态边界（<code>280.603 kg/s</code>、<code>552.71 / 439.87 ℃</code>、<code>149.27 kPa</code>），
二回路独立钠环路（立式逆流 IHX 管程 <code>-5.62 m</code> + 热段 <code>+0.50 m</code> + 加热器钠壳程 <code>+0.50 m</code> + 冷段 <code>+4.62 m</code>
+ 双联 ALIP 泵 <code>0.00 m</code>）严格满足立式高程闭合 <code>0.000 m</code> 与正向自然循环高差 <code>+2.06 m</code>；
经双联 ALIP 电磁泵（<code>214.15 V</code>）驱动 <code>308.40 kg/s</code> 液态钠（<code>430.00 / 532.49 ℃</code>），
通过 160 缸加热壁（12800 根外表面积 <code>120.64 m²</code>）与 5 程折流管外水壳程冷却壁（280000 根外表面积 <code>168.89 m²</code>，
额定冷却水 <code>834.0 kg/s</code>、<code>20.0 → 28.5 ℃</code>）夹心层与可替换斯特林动力转换核心（默认 <code>DA_Engine_Avg</code>，
<code>P_m = 14.7894 MPa</code>）严格守恒耦合。</p>
</html>"));
end v2;