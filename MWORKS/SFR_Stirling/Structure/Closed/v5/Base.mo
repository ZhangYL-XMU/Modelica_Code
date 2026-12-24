within SFR_Stirling.Structure.Closed.v5;
model Base "变物性全系统闭环基准"
  import SI = Modelica.Units.SI;

  //===========================================================================
  // 顶层可调运行与水力/冷却水参数（统一覆盖一二回路主泵与二回路排热工况）
  //===========================================================================
  parameter SI.Voltage V_pump1_nom(min = 0.0) = 205.68
    "一回路双联电磁泵额定相电压有效值 RMS [V]"
    annotation(Dialog(tab = "主泵与水力", group = "一回路电磁泵"));
  parameter SI.Voltage V_pump2_nom(min = 0.0) = 214.15
    "二回路双联电磁泵额定相电压有效值 RMS [V]"
    annotation(Dialog(tab = "主泵与水力", group = "二回路电磁泵"));
  parameter Real K_orifice_loop2(min = 0.0) = 26.2
    "二回路加热器集管与折流管路等效局部阻力系数 [-]"
    annotation(Dialog(tab = "主泵与水力", group = "二回路阻力"));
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
    annotation(Placement(transformation(origin = {-300, 180}, extent = {{-10, -10}, {10, 10}})));

  //===========================================================================
  // 一、一次侧主回路（全变物性 Sodium_IAEA，稳态初值精确对齐，立式高程闭合 ΣΔz = 0.000 m）
  //===========================================================================
  SFR_Stirling.Fluid.Pipes.pipe_upwind pipe_static1(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    N = 5,
    L_total = 10,
    Dh = 0.30,
    height_ab = -5.42 "热段自堆芯出口 2.55 m 升至 IHX 壳侧入口 7.97 m",
    wallHeatTransfer = false,
    momentumDynamics = Modelica.Fluid.Types.Dynamics.SteadyState,
    initFromEnthalpy = false,
    T_start = 825.8647589833968 "热段稳态初温 552.71℃",
    m_flow_start = 280.6028205988104)
    "一回路热段管道（自 2.55 m 升至 7.97 m）"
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
    T_start = 713.1568895071038 "冷段稳态初温 440.01℃",
    m_flow_start = 280.6028205988104)
    "一回路冷段管道（自 2.35 m 降至 0.00 m）"
    annotation(Placement(transformation(origin = {184, -132}, extent = {{12, -12}, {-12, 12}})));

  SFR_Stirling.Fluid.Vessels.MixingVolume volume(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    nPorts_a = 5,
    nPorts_b = 2,
    V = 10,
    T_start = 825.8647589833968 "上腔室稳态混合初温 552.71℃")
    "反应堆上腔室混合容积"
    annotation(Placement(transformation(origin = {10, 114}, extent = {{-12, -12}, {12, 12}}, rotation = 90)));

  SFR_Stirling.Fluid.Vessels.MixingVolume volume1(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    nPorts_a = 1,
    nPorts_b = 6,
    V = 10,
    T_start = 713.1568895071038 "下腔室稳态混合初温 440.01℃")
    "反应堆下腔室混合容积"
    annotation(Placement(transformation(origin = {10, -104}, extent = {{-12, -12}, {12, 12}}, rotation = 90)));

  Modelica.Fluid.Sensors.Temperature T_sensor_in(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA)
    "下腔室堆芯入口混合温度传感器"
    annotation(Placement(transformation(origin = {-300, -66}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Fluid.Sensors.Temperature T_sensor_out(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA)
    "上腔室堆芯出口混合温度传感器"
    annotation(Placement(transformation(origin = {-338, -4}, extent = {{-10, -10}, {10, 10}})));

  //---------------------------------------------------------------------------
  // 平铺可见 5 通道堆芯并联子通道（4 燃料区精确稳态节点初值 + 第 5 钢反射旁流）
  //---------------------------------------------------------------------------
  SFR_Stirling.Nuclear.CoreChannel ch1_inner(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    n_assy = 31,
    K_orifice = 9.08,
    importanceWeight = 0.2237,
    Q_init = 8.948e6,
    T_in_start = 713.1568895071038,
    T_out_start = 835.7184438523433,
    m_flow_start = 1.8630185675364588,
    T_active_init_vec = {
      725.3287119818185, 737.5222397883076, 749.7364023713667, 761.9701042095974, 774.2222259753132,
      786.491625726743, 798.7771401347096, 811.0775857436126, 823.3917602660406, 835.7184439099606},
    useExactNodeInit = true,
    T_fuel_init_mat = {
      {859.9902562406592, 849.1648830260659, 838.4493034473421, 827.842057341139, 817.3417090096768, 806.946846845728, 796.6560829434532, 786.4680526988096},
      {873.120827753992, 862.1618190029245, 851.3143878191368, 840.5770442295816, 829.9483231517679, 819.4267840414548, 809.0110105209498, 798.6996099924495},
      {886.278169633838, 875.1847371817234, 864.2046838186906, 853.3364896007154, 842.5786598602851, 831.9297248838063, 821.3882395634744, 810.9527830288439},
      {899.4610998734432, 888.2324670722849, 877.1190320265529, 866.1192447224772, 855.2315807610437, 844.4545410731494, 833.786651602077, 823.226462959434},
      {912.6684073446723, 901.3038100261136, 890.0562457456756, 878.9241343931687, 867.9059217539893, 857.0000792711681, 846.2051037664951, 835.5195171278802},
      {925.8988526719985, 914.3975401746897, 903.0151119953749, 891.7499579832865, 880.6004940958704, 869.5651622180744, 858.6424299312655, 847.8307902400595},
      {939.1511691135595, 927.5124053798512, 915.994392522006, 904.5954904982794, 893.31408550765, 882.1485898779821, 871.0974418930532, 860.1591055679728},
      {952.4240634493059, 940.6471281961392, 928.9928248261172, 917.459483661945, 906.0454613063589, 894.7491406121642, 883.5689305789513, 872.5032661873755},
      {965.716216875841, 953.8004068444899, 942.0091232053279, 930.3406670196254, 918.793365560505, 907.3655723793047, 896.0556672848933, 884.8620562483176},
      {979.0262859080119, 966.9709161970056, 955.0419798124053, 943.2377490604836, 931.5565222681894, 919.9966239618049, 908.5564049431881, 897.2342422775912}},
    T_clad_init_mat = {
      {729.3305833712028, 727.587552806054},
      {741.5092364447908, 739.7821834682856},
      {753.7090341208469, 751.9976952775959},
      {765.9288748335674, 764.2329916862956},
      {778.1676334231091, 776.4869524167997},
      {790.4241623188349, 788.7584346508862},
      {802.69729275755, 801.046274253639},
      {814.985836036536, 813.34928703189},
      {827.2885848006769, 825.6662700264809},
      {839.6043143626106, 837.9960028372872}},
    T_ref_fuel = 880.1602,
    T_ref_clad = 783.5054,
    T_ref_coolant = 780.4236)
    "内区燃料通道（第 1–4 圈，31 组）"
    annotation(Placement(transformation(origin = {-102, 20}, extent = {{-14, -26}, {14, 26}})));

  SFR_Stirling.Nuclear.CoreChannel ch2_middle(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    n_assy = 48,
    K_orifice = 9.36,
    importanceWeight = 0.3439,
    Q_init = 13.808e6,
    T_in_start = 713.1568895071038,
    T_out_start = 835.7192253291362,
    m_flow_start = 1.856691249771125,
    T_active_init_vec = {
      725.3287891811256, 737.5223944552554, 749.7366347537007, 761.9704145338522, 774.2226144462353,
      786.4920925267414, 798.7776854233554, 811.0782096571797, 823.3924629170863, 835.7192253869483},
    useExactNodeInit = true,
    T_fuel_init_mat = {
      {859.5091676581995, 848.725176016731, 838.0501751654338, 827.4827206952875, 817.0213923192421, 806.6647935029416, 796.4115510817207, 786.2603148674896},
      {872.6364314751561, 861.7193067158636, 850.9129437442165, 840.2158686536328, 829.6266320797827, 819.1438088534483, 808.7659976345371, 798.4918205315616},
      {885.7904435783187, 874.7394006166217, 863.800907913017, 852.9734619019971, 842.2555839423433, 831.6458199989763, 821.1427402999664, 810.7449389738008},
      {898.9700223068455, 887.7842875166643, 876.712908487682, 865.7543518956575, 854.9071096759044, 844.1696987419946, 833.5406606726548, 823.0185613728344},
      {912.1739569076847, 900.8527690781692, 889.647759023862, 878.5573636329952, 867.5800453323108, 856.7142918515749, 845.9586159482417, 835.311555099232},
      {925.4010084118211, 913.9436197678674, 902.6042468122876, 891.381296698283, 880.2732023296093, 869.2784221810333, 858.395440069721, 847.6227648856108},
      {938.6499105178543, 927.0555878094017, 915.5811338909547, 904.2249263255676, 892.985368560268, 881.8608898138529, 870.8499449051089, 859.9510140307208},
      {951.9193704826896, 940.187396147648, 928.57715807378, 917.0870044831694, 905.7153095238045, 894.460473237449, 883.3209214560402, 872.2951056372033},
      {965.2080700190809, 953.3377434245272, 941.5910339950989, 929.9662609780784, 918.4617694830457, 907.0759305439848, 895.8071410965141, 884.6538238822847},
      {978.5146661999961, 966.5053049659491, 954.6214541694052, 942.8614045794602, 931.223472643112, 919.7060006572509, 908.3073568407624, 897.0259353203679}},
    T_clad_init_mat = {
      {729.3175185698141, 727.5803834603322},
      {741.4963030792778, 739.7750917739498},
      {753.6962308259732, 751.9906807502302},
      {765.9162002454498, 764.2260538262518},
      {778.1550861779915, 776.4800907084127},
      {790.4117410519187, 788.7516485617296},
      {802.6849961019061, 801.0395632338406},
      {814.9736626220816, 813.3426505134963},
      {827.276533253218, 825.659707422871},
      {839.5923833029527, 837.9895135426378}},
    T_ref_fuel = 879.8109,
    T_ref_clad = 783.4958,
    T_ref_coolant = 780.4241)
    "中区燃料通道（第 5–6 圈，48 组）"
    annotation(Placement(transformation(origin = {-46, 20}, extent = {{-14, -26}, {14, 26}})));

  SFR_Stirling.Nuclear.CoreChannel ch3_outer7(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    n_assy = 36,
    K_orifice = 15.96,
    importanceWeight = 0.2221,
    Q_init = 9.608e6,
    T_in_start = 713.1568895071038,
    T_out_start = 835.5726240199028,
    m_flow_start = 1.7246350645314736,
    T_active_init_vec = {
      725.3143069148651, 737.4933796080292, 749.6930408693373, 761.9121991303575, 774.1497391245991,
      786.4045230725494, 798.6753919009321, 810.9611664960308, 823.2606489904238, 835.5726240820493},
    useExactNodeInit = true,
    T_fuel_init_mat = {
      {849.3176482044562, 839.4045180205361, 829.5841164574559, 819.8553061652505, 810.216967448277, 800.6679980038558, 791.2073126538764, 781.8338430713043},
      {862.3576979673209, 852.3221818729139, 842.3809011039918, 832.5326949639584, 822.7764207363983, 813.110953436226, 803.5351855508617, 794.0480267737406},
      {875.4239629922063, 865.2653425852739, 855.2024792242026, 845.2341887099615, 835.3593051251967, 825.5766806021638, 815.8851850772227, 806.2837060346328},
      {888.5152735246224, 878.2328406384718, 868.0477012003201, 857.9586473966845, 847.9644899671288, 838.0640579938982, 828.2561986740711, 818.5397770774576},
      {901.6304314559666, 891.2234889846779, 880.9153906476389, 870.704904955642, 860.5908192072964, 850.5719393059853, 840.6470895546593, 830.8151124322357},
      {914.7682112403138, 904.236074017249, 893.8043454306172, 883.4717703125461, 873.2371124739269, 863.0991545550809, 853.0566978488725, 843.1085621006476},
      {927.9273608212646, 917.2693565550707, 906.7133386975064, 896.2580284656473, 885.9021661944515, 875.6445112283394, 865.483841779061, 855.4189547548962},
      {941.1066025685411, 930.3220728409789, 919.6411199330761, 909.0624415858731, 898.5847547367648, 888.2067954600717, 877.9273188669, 867.745098970076},
      {954.3046342239078, 943.3929355536845, 932.5864160287555, 921.8837501380215, 911.2836315748984, 900.7847732358897, 890.3859071705376, 880.0857844893561},
      {967.5201298559293, 956.480634832486, 945.5479323693091, 934.7206740220059, 923.9975304780259, 913.3771916232195, 902.8583665508926, 892.4397835208467}},
    T_clad_init_mat = {
      {729.0232952467397, 727.4113476132604},
      {741.1887046384062, 739.5915190582385},
      {753.3751751437358, 751.7925083977741},
      {765.5816096699039, 764.0132231697023},
      {777.8068876227363, 776.2525472851705},
      {790.0498660835198, 788.5093422109916},
      {802.3093810205028, 800.7824481864059},
      {814.5842485349184, 813.0706854740904},
      {826.8732661408428, 825.3728556447521},
      {839.1752140777982, 837.6877428942223}},
    T_ref_fuel = 872.3213,
    T_ref_clad = 783.2022,
    T_ref_coolant = 780.3437)
    "外区第 7 圈燃料通道（36 组）"
    annotation(Placement(transformation(origin = {10, 20}, extent = {{-14, -26}, {14, 26}})));

  SFR_Stirling.Nuclear.CoreChannel ch4_ring8(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    n_assy = 24,
    K_orifice = 2.00,
    importanceWeight = 0.2103,
    Q_init = 7.636e6,
    T_in_start = 713.1568895071038,
    T_out_start = 835.9499785714663,
    m_flow_start = 2.0497127053328748,
    T_active_init_vec = {
      725.351584287047, 737.5680639741663, 749.8052519003555, 762.062046247825, 774.3373212199024,
      786.629928244701, 798.9386972136497, 811.2624377547147, 823.5999405396167, 835.9499786239702},
    useExactNodeInit = true,
    T_fuel_init_mat = {
      {874.6159943308462, 862.5256469078232, 850.5709292595074, 838.7498464776183, 827.0604403626963, 815.5007888469779, 804.0690053838633, 792.7632383124806},
      {887.8745374618873, 875.6349139492552, 863.5331241357921, 851.5671327312531, 839.7349417303396, 828.0345898830562, 816.4641521208111, 805.0217389483357},
      {901.1606304184841, 888.7708449896754, 876.5211185342281, 864.4093752409614, 852.4335770892349, 840.5917233798381, 828.8818502089986, 817.3020298973439},
      {914.4730727656818, 901.9322530722275, 889.5337383292356, 877.2754121638578, 865.1551964143137, 853.1710507362042, 841.320972137347, 829.6029944549414},
      {927.8106337629465, 915.1179221159011, 902.5697813380366, 890.1640545667234, 877.8986234696903, 865.7714079436296, 853.7803657245668, 841.9234919259925},
      {941.1720531715033, 928.3266078050511, 915.6280182807991, 903.07408744639, 890.662656879989, 878.3916067001728, 866.2588552684634, 854.2623588029319},
      {954.5560420645738, 941.5570384876906, 928.7071937549695, 916.0042707692467, 903.4460712252517, 891.0304355520327, 878.7552427263469, 866.6184099781065},
      {967.9612836408244, 954.8079160826101, 941.8060272236621, 928.9533405296309, 916.2476181591353, 903.6866610623775, 891.2683089262705, 878.9904399900971},
      {981.3864340412473, 968.0779169951828, 954.9232140177091, 941.9200098265235, 929.0660275497073, 916.3590290066925, 903.796814808334, 891.3772243032722},
      {994.8301231697824, 981.365693041707, 968.0574263508639, 954.9029699577893, 941.9000086418936, 929.0462655935861, 916.3395026949271, 903.7775206194295}},
    T_clad_init_mat = {
      {729.7491295739289, 727.8283093361341},
      {741.9490684528851, 740.0458828073262},
      {754.1702761355112, 752.2844339126713},
      {766.4116440361246, 764.5428596172001},
      {778.6720398237314, 776.8200329902726},
      {790.9503086157266, 789.114804405943},
      {803.2452742070293, 801.4260027784173},
      {815.5557403344535, 813.7524368324175},
      {827.8804919755951, 826.0928964077594},
      {840.2182966811339, 838.4461537970515}},
    T_ref_fuel = 890.8824,
    T_ref_clad = 783.9335,
    T_ref_coolant = 780.5505)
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
    T_start = 713.1568895071038,
    m_flow_start = 0.17006134633970177)
    "第 5 非活性钢反射与控制棒绝热旁流管道"
    annotation(Placement(transformation(origin = {122, 32}, extent = {{-14, -14}, {14, 14}}, rotation = 90)));

  //---------------------------------------------------------------------------
  // 唯一全局快谱点堆动力学与无 PID 零扰动输入源
  //---------------------------------------------------------------------------
  SFR_Stirling.Nuclear.PointKineticsFastU235 pointKinetics(
    useLocalReactivitySum = true,
    T_ref_fuel = 880.5539 "燃料额定参考有效温度 [K]",
    T_ref_clad = 783.5248 "包壳额定参考有效温度 [K]",
    T_ref_coolant = 780.4327 "冷却剂额定参考有效温度 [K]",
    T_ref_core_in = 713.1569 "堆芯入口额定参考钠温（440.01℃）[K]",
    T_ref_core_out = 825.8648 "堆芯出口额定参考钠温（552.71℃）[K]",
    Q_fission_start = 40000000.0,
    C_i_start = {
      3303305856143.626, 7418043822184.502, 1804799981843.0117,
      1444784561103.3499, 100937142786.09785, 7417054261.694126},
    T_grid_lag_start = 713.1568895071038,
    T_CRDL_lag_start = 825.8647589833968)
    "唯一全局高浓铀快谱点堆动力学"
    annotation(Placement(transformation(origin = {-210, 20}, extent = {{-25, -30}, {25, 30}})));

  Modelica.Blocks.Sources.Constant constCR(k = 0)
    "无 PID：控制棒反应性恒为 0"
    annotation(Placement(transformation(origin = {-300, 74}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.Constant const1(k = 0)
    "其他外部反应性恒为 0"
    annotation(Placement(transformation(origin = {-300, 30}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.Constant const3(k = 0)
    "外部中子源热功率恒为 0"
    annotation(Placement(transformation(origin = {-210, 90}, extent = {{-10, -10}, {10, 10}}, rotation = 270)));

  //---------------------------------------------------------------------------
  // 一回路双联 ALIP 电磁泵与定压膨胀箱
  //---------------------------------------------------------------------------
  SFR_Stirling.Fluid.Machines.ElectromagneticPump_ALIP pump1(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    nParallel = 2,
    D_m = 0.325,
    L_hyd = 1.26,
    L_inertia = 13.8131 "全回路真实流体惯性 I_loop_total=338.22 m^-1 折算长度 [m]",
    V_nom = V_pump1_nom,
    momentumDynamics = Modelica.Fluid.Types.Dynamics.DynamicFreeInitial,
    energyDynamics = Modelica.Fluid.Types.Dynamics.FixedInitial,
    initFromEnthalpy = false,
    T_start = 713.1568895071038,
    m_flow_start = 280.6028205988104,
    height_ab = 0.0,
    includeJouleHeating = true,
    includeFrictionHeating = true)
    "一回路双联 ALIP 电磁泵"
    annotation(Placement(transformation(origin = {246, -132}, extent = {{14, -14}, {-14, 14}})));

  SFR_Stirling.Fluid.Vessels.ExpansionTank expansionTank(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    A = 1,
    V0 = 0.001,
    level_start = 0.9800453811782344,
    p_start = 100000.0,
    h_start = 696806.879237708
      "热段 552.71℃ 稳态精确比焓")
    "一回路定压膨胀箱（100 kPa）"
    annotation(Placement(transformation(origin = {232, 190}, extent = {{-12, -12}, {12, 12}})));

  SFR_Stirling.Fluid.Vessels.SpecifiedResistance resistance_toBoundary(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    R = 0.1)
    "一回路膨胀箱连接阻力"
    annotation(Placement(transformation(origin = {254, 156}, extent = {{-10, -10}, {10, 10}})));

  //===========================================================================
  // 二、共享立式逆流中间换热器（原生立式无旋转图标 + 二回路耦合稳态精确初温剖面）
  //===========================================================================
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
    annotation(Placement(transformation(origin = {332, 10}, extent = {{-36, -36}, {36, 36}})));

  //===========================================================================
  // 三、二回路液态钠主回路（全 Sodium_IAEA，精确稳态初值，立式高程闭合 ΣΔz = 0.000 m）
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
    annotation(Placement(transformation(origin = {422, 140}, extent = {{-14, -14}, {14, 14}})));

  SFR_Stirling.Fluid.Vessels.MixingVolume volume_buf(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    nPorts_a = 1,
    nPorts_b = 2,
    V = 2.0,
    p_start = 2.6e5,
    T_start = 805.6438184141683)
    "二回路热段液态钠缓冲罐"
    annotation(Placement(transformation(origin = {492, 140}, extent = {{-12, -12}, {12, 12}})));

  Modelica.Fluid.Sensors.Temperature T_ihx_out(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA)
    "二回路热段钠温传感器"
    annotation(Placement(transformation(origin = {492, 185}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));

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
    annotation(Placement(transformation(origin = {582, 140}, extent = {{-14, 14}, {14, -14}})));

  SFR_Stirling.Fluid.Vessels.OrificeQuadratic orifice_loop2(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    K = K_orifice_loop2,
    A_ref = 0.0706858,
    n_parallel = 2)
    "加热器集管与管路等效节流孔"
    annotation(Placement(transformation(origin = {667, 140}, extent = {{-12, -12}, {12, 12}})));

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
    annotation(Placement(transformation(origin = {612, -175}, extent = {{14, -14}, {-14, 14}})));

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
    "二回路双联 ALIP 电磁泵"
    annotation(Placement(transformation(origin = {452, -175}, extent = {{14, -14}, {-14, 14}})));

  SFR_Stirling.Fluid.Vessels.ExpansionTank expansionTank2(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    A = 1.0,
    V0 = 0.001,
    level_start = 0.9973128854740893,
    p_start = 220000.0,
    h_start = 541503.7522207611)
    "二回路定压膨胀箱（220 kPa）"
    annotation(Placement(transformation(origin = {522, -242}, extent = {{-12, -12}, {12, 12}})));

  SFR_Stirling.Fluid.Vessels.SpecifiedResistance resistance_exp2(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA,
    R = 0.1)
    "二回路膨胀箱连接阻力"
    annotation(Placement(transformation(origin = {522, -200}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  Modelica.Fluid.Sensors.Temperature T_ihx_in(
    redeclare package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA)
    "二回路冷段钠温传感器"
    annotation(Placement(transformation(origin = {397, -210}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  //===========================================================================
  // 四、加热壁/冷却壁夹心层、可替换守恒斯特林核心与冷却水侧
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
    annotation(Placement(transformation(origin = {582, 96}, extent = {{-12, -12}, {12, 12}}, rotation = 90)));

  SFR_Stirling.Thermal.Wall.HeatPortManifold manifold_h(n = 20)
    "加热器内壁多段热口汇流器"
    annotation(Placement(transformation(origin = {582, 62}, extent = {{-12, -12}, {12, 12}}, rotation = -90)));

  replaceable SFR_Stirling.Stirling.StirlingEngine.DA_Engine_Avg powerConversion(
    P_m = 1.47894e7,
    T_wh_start = 701.1391435718543,
    T_wc_start = 306.1613835550514)
    constrainedby SFR_Stirling.Stirling.Interfaces.PartialPowerConversion
    "可替换斯特林动力转换核心"
    annotation(
      choicesAllMatching = true,
      Placement(transformation(origin = {582, 4}, extent = {{-24, -24}, {24, 24}})));

  SFR_Stirling.Thermal.Wall.HeatPortManifold manifold_c(n = 20)
    "冷却器内壁多段热口汇流器"
    annotation(Placement(transformation(origin = {582, -54}, extent = {{-12, -12}, {12, 12}}, rotation = 90)));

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
    annotation(Placement(transformation(origin = {582, -86}, extent = {{-12, -12}, {12, 12}}, rotation = -90)));

  Modelica.Fluid.Sources.MassFlowSource_T water_in(
    redeclare package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater,
    nPorts = 1,
    m_flow = m_flow_water_nom,
    T = T_water_in_nom)
    "冷却水进口质量流源"
    annotation(Placement(transformation(origin = {487, -120}, extent = {{-10, -10}, {10, 10}})));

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
    annotation(Placement(transformation(origin = {582, -120}, extent = {{-14, -14}, {14, 14}})));

  Modelica.Fluid.Sources.Boundary_pT water_out(
    redeclare package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater,
    nPorts = 1,
    p = p_water_out_nom,
    T = 301.65)
    "冷却水出口压力边界"
    annotation(Placement(transformation(origin = {667, -120}, extent = {{10, -10}, {-10, 10}})));

  //===========================================================================
  // 系统级能量守恒观测变量（只读监测，不引入额外反馈）
  //===========================================================================
  SI.Power Q_core "反应堆总输出核功率 [W]";
  SI.HeatFlowRate Q_ihx_shell "一次侧通过 IHX 传出热功率 [W]";
  SI.HeatFlowRate Q_ihx_tube "二次侧通过 IHX 吸收热功率 [W]";
  SI.HeatFlowRate Q_heater_Na "加热器钠侧向壁面传热功率 [W]";
  SI.HeatFlowRate Q_water_abs "冷却水侧吸收排热功率 [W]";
  SI.Power P_elec "斯特林整机总净电功率 [W]";
  SI.Power Q_primary_balance_err "一回路稳态能量收支差值 [W]";
  SI.Power Q_secondary_balance_err "二回路稳态能量收支差值 [W]";
  SI.Power Q_sys_balance_err "全系统稳态总能量收支差值 [W]";

equation
  //---------------------------------------------------------------------------
  // 1. 堆芯 5 并联子通道与上下腔室、温度传感器流体连接
  //---------------------------------------------------------------------------
  connect(volume1.port_b[1], ch1_inner.port_a)
    annotation(Line(points = {{10, -96.8}, {10, -76}, {-102, -76}, {-102, -6}}, color = {0, 127, 255}));
  connect(volume1.port_b[2], ch2_middle.port_a)
    annotation(Line(points = {{10, -96.8}, {10, -76}, {-46, -76}, {-46, -6}}, color = {0, 127, 255}));
  connect(volume1.port_b[3], ch3_outer7.port_a)
    annotation(Line(points = {{10, -96.8}, {10, -6}}, color = {0, 127, 255}));
  connect(volume1.port_b[4], ch4_ring8.port_a)
    annotation(Line(points = {{10, -96.8}, {10, -76}, {66, -76}, {66, -6}}, color = {0, 127, 255}));
  connect(volume1.port_b[5], ch5_bypass_orifice.port_a)
    annotation(Line(points = {{10, -96.8}, {10, -76}, {122, -76}, {122, -6}}, color = {0, 127, 255}));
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
    annotation(Line(points = {{10, -96.8}, {-300, -96.8}, {-300, -76}}, color = {0, 127, 255}));
  connect(volume.port_b[2], T_sensor_out.port)
    annotation(Line(points = {{10, 121.2}, {-350, 121.2}, {-350, -17}, {-338, -17}, {-338, -14}}, color = {0, 127, 255}));

  //---------------------------------------------------------------------------
  // 2. 一回路主回路（热段、原生立式 IHX 壳侧、双联 ALIP 泵、冷段与定压膨胀箱）
  //---------------------------------------------------------------------------
  connect(volume.port_b[1], pipe_static1.portA)
    annotation(Line(points = {{10, 121.2}, {10, 132}, {178, 132}}, color = {0, 127, 255}));
  connect(pipe_static1.portB, ihx.shell_in)
    annotation(Line(points = {{202, 132}, {284, 132}, {284, 25.84}, {296, 25.84}}, color = {0, 127, 255}));
  connect(ihx.shell_out, pump1.port_a)
    annotation(Line(points = {{296, -5.84}, {284, -5.84}, {284, -132}, {260, -132}}, color = {0, 127, 255}));
  connect(pump1.port_b, pipe_static2.portA)
    annotation(Line(points = {{232, -132}, {196, -132}}, color = {0, 127, 255}));
  connect(pipe_static2.portB, volume1.port_a[1])
    annotation(Line(points = {{172, -132}, {10, -132}, {10, -111.2}}, color = {0, 127, 255}));
  connect(expansionTank.port, resistance_toBoundary.port_a)
    annotation(Line(points = {{232, 180}, {232, 156}, {244, 156}}, color = {0, 127, 255}));
  connect(resistance_toBoundary.port_b, pipe_static1.portB)
    annotation(Line(points = {{264, 156}, {274, 156}, {274, 132}, {202, 132}}, color = {0, 127, 255}));

  //---------------------------------------------------------------------------
  // 3. 唯一全局快谱点堆与 4 燃料通道、温度传感器纯显式信号连接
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
    annotation(Line(points = {{-293, -66}, {-274, -66}, {-274, 3.8}, {-237.5, 3.8}}, color = {0, 0, 127}));
  connect(T_sensor_out.T, pointKinetics.T_core_out)
    annotation(Line(points = {{-331, -4}, {-237.5, -4}}, color = {0, 0, 127}));

  //---------------------------------------------------------------------------
  // 4. 二回路钠主回路闭环与定压膨胀箱支路
  //---------------------------------------------------------------------------
  connect(ihx.tube_out, pipe_hot2.portA)
    annotation(Line(points = {{332, 46}, {332, 140}, {408, 140}}, color = {0, 127, 255}));
  connect(pipe_hot2.portB, volume_buf.port_a[1])
    annotation(Line(points = {{436, 140}, {480, 140}}, color = {0, 127, 255}));
  connect(volume_buf.port_b[1], heater_Na.portA)
    annotation(Line(points = {{504, 140}, {568, 140}}, color = {0, 127, 255}));
  connect(volume_buf.port_b[2], T_ihx_out.port)
    annotation(Line(points = {{504, 140}, {504, 165}, {492, 165}, {492, 175}}, color = {0, 127, 255}));
  connect(heater_Na.portB, orifice_loop2.port_a)
    annotation(Line(points = {{596, 140}, {655, 140}}, color = {0, 127, 255}));
  connect(orifice_loop2.port_b, pipe_cold2.portA)
    annotation(Line(points = {{679, 140}, {717, 140}, {717, -175}, {626, -175}}, color = {0, 127, 255}));
  connect(pipe_cold2.portB, pump2.port_a)
    annotation(Line(points = {{598, -175}, {466, -175}}, color = {0, 127, 255}));
  connect(pump2.port_b, ihx.tube_in)
    annotation(Line(points = {{438, -175}, {332, -175}, {332, -26}}, color = {0, 127, 255}));
  connect(pump2.port_b, T_ihx_in.port)
    annotation(Line(points = {{397, -175}, {397, -200}}, color = {0, 127, 255}));

  connect(expansionTank2.port, resistance_exp2.port_a)
    annotation(Line(points = {{522, -230}, {522, -210}}, color = {0, 127, 255}));
  connect(resistance_exp2.port_b, pump2.port_a)
    annotation(Line(points = {{522, -190}, {522, -175}, {466, -175}}, color = {0, 127, 255}));

  //---------------------------------------------------------------------------
  // 5. 加热壁/动力转换/冷却壁垂直纯显式热传导链与冷却水侧流路
  //---------------------------------------------------------------------------
  connect(heater_Na.wall, wall_heater.port_b)
    annotation(Line(points = {{582, 134.7}, {582, 109.2}}, color = {191, 0, 0}));
  connect(wall_heater.port_a, manifold_h.port_a)
    annotation(Line(points = {{582, 82.8}, {582, 74}}, color = {191, 0, 0}));
  connect(manifold_h.port_b, powerConversion.heatPort_h)
    annotation(Line(points = {{582, 50}, {582, 28}}, color = {191, 0, 0}));
  connect(powerConversion.heatPort_c, manifold_c.port_b)
    annotation(Line(points = {{582, -20}, {582, -42}}, color = {191, 0, 0}));
  connect(manifold_c.port_a, wall_cooler.port_a)
    annotation(Line(points = {{582, -66}, {582, -72.8}}, color = {191, 0, 0}));
  connect(wall_cooler.port_b, cooler_water.wall)
    annotation(Line(points = {{582, -99.2}, {582, -114.7}}, color = {191, 0, 0}));

  connect(water_in.ports[1], cooler_water.portA)
    annotation(Line(points = {{497, -120}, {568, -120}}, color = {0, 127, 255}));
  connect(cooler_water.portB, water_out.ports[1])
    annotation(Line(points = {{596, -120}, {657, -120}}, color = {0, 127, 255}));

  //---------------------------------------------------------------------------
  // 6. 全系统能量守恒监测方程
  //---------------------------------------------------------------------------
  Q_core = pointKinetics.Q_total;
  Q_ihx_shell = ihx.Q_shell;
  Q_ihx_tube = ihx.Q_tube;
  Q_heater_Na = -sum(heater_Na.Q);
  Q_water_abs = sum(cooler_water.Q);
  P_elec = powerConversion.P_elec;
  Q_primary_balance_err = Q_core + pump1.Q_to_Na_total - Q_ihx_shell;
  Q_secondary_balance_err = Q_ihx_tube + pump2.Q_to_Na_total - P_elec - Q_water_abs - powerConversion.Q_amb;
  Q_sys_balance_err = Q_core + pump1.Q_to_Na_total + pump2.Q_to_Na_total - P_elec - Q_water_abs - powerConversion.Q_amb;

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
    Diagram(coordinateSystem(extent = {{-370, -275}, {760, 225}}, grid = {2, 2})),
    experiment(
      Algorithm = Dassl,
      InlineIntegrator = false,
      InlineStepSize = false,
      Interval = 1.0,
      StartTime = 0.0,
      StopTime = 3600.0,
      StoreEventValue = 0,
      Tolerance = 1.0e-4),
    Documentation(info = "<html>
<h4>功能说明</h4>
<p>全变物性物理耦合钠冷快堆—斯特林全系统无 PID 闭环基准模型，由已验收的一回路
<code>PrimaryLoop.v3</code> 与二回路 <code>SecondLoop.v2</code> 经共享原生立式逆流
<code>IHX</code>（有效管长 <code>5.62 m</code>，壳侧 <code>+5.62 m</code>、管侧 <code>-5.62 m</code>）直接无缝合装而成，并全面同步精确稳态初值。</p>
<ul>
<li>一回路：全温域光滑变物性液态钠 <code>Sodium_IAEA</code>、平铺 5 通道堆芯（4 燃料区精确节点初温矩阵 + 第 5 钢反射/控制棒旁流）、
唯一全局快谱点堆 <code>PointKineticsFastU235</code>、双联 <code>ALIP</code> 电磁泵（<code>205.68 V</code>，<code>280.60 kg/s</code>）与 100 kPa 定压膨胀箱，立式高程严格闭合
<code>0.000 m</code>（<code>440.00 / 552.71 ℃</code>）。</li>
<li>二回路：全 <code>Sodium_IAEA</code> 中间钠环路、双联 <code>ALIP</code> 电磁泵（<code>214.15 V</code>，<code>308.40 kg/s</code>）、220 kPa 正压膨胀箱防放射性外逸、
160 缸加热壁与 5 程折流管外水壳程冷却壁夹心层（冷却水 <code>834.0 kg/s</code>，<code>20.0 → 28.5 ℃</code>）、可替换守恒斯特林动力转换核心（默认 <code>DA_Engine_Avg</code>，
<code>P_m = 14.7894 MPa</code>），立式高程严格闭合 <code>0.000 m</code>（<code>430.00 / 532.49 ℃</code>）。</li>
</ul>
</html>"));
end Base;
