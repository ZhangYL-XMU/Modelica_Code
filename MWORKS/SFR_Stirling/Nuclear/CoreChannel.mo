within SFR_Stirling.Nuclear;
model CoreChannel
  "单区堆芯通道"
  import SI = Modelica.Units.SI;
  import Modelica.Fluid.Types.Dynamics;

  //===========================================================================
  // 工作介质与可替换传热/流阻子模型
  //===========================================================================
  replaceable package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA
    constrainedby Modelica.Media.Interfaces.PartialMedium
    "液态钠介质"
    annotation(choicesAllMatching = true, Dialog(tab = "介质"));

  //===========================================================================
  // 几何与节流配流参数（默认紧致 61 棒定位绕丝组件口径）
  //===========================================================================
  parameter Integer n_assy(min = 1) = 31
    "本通道并联燃料组件数 [-]"
    annotation(Dialog(tab = "几何与配流", group = "通道规模"));
  parameter Integer n_pins(min = 1) = 61
    "单组件燃料棒根数 [-]"
    annotation(Dialog(tab = "几何与配流", group = "通道规模"));
  parameter Real K_orifice(min = 0.0) = 9.08
    "入口节流孔板局部阻力系数 K [-]"
    annotation(Dialog(tab = "几何与配流", group = "入口节流"));

  parameter SI.Length Dh(min = 1e-6) = 0.0026246
    "棒束子通道真实水力直径 [m]"
    annotation(Dialog(tab = "几何与配流", group = "棒束通道"));
  parameter SI.Area A_cross(min = 1e-12) = 10.0537e-4
    "单组件含螺旋倾角修正净流通截面积 [m2]"
    annotation(Dialog(tab = "几何与配流", group = "棒束通道"));
  parameter SI.Length P_heat(min = 0.0) = 1.14982
    "单组件棒束总加热周长 [m]"
    annotation(Dialog(tab = "几何与配流", group = "棒束通道"));

  parameter SI.Length L_lower(min = 1e-6) = 0.20
    "下反射层及入口非发热绕丝段长度 [m]"
    annotation(Dialog(tab = "几何与配流", group = "轴向分段"));
  parameter SI.Length L_active(min = 1e-6) = 1.10
    "堆芯燃料活性区长度 [m]"
    annotation(Dialog(tab = "几何与配流", group = "轴向分段"));
  parameter SI.Length L_upper(min = 1e-6) = 1.25
    "上反射层及裂变气体腔非发热绕丝段长度 [m]"
    annotation(Dialog(tab = "几何与配流", group = "轴向分段"));
  parameter Integer N_active(min = 2) = 11
    "活性段一阶迎风管道端面节点数（体心与燃料轴向段数 Nw_active = N_active - 1）[-]"
    annotation(Dialog(tab = "几何与配流", group = "轴向分段"));
  final parameter Integer Nw_active = N_active - 1
    "活性段体心控制体数与燃料棒轴向分段数 [-]";
  parameter Integer nR_fuel(min = 2) = 8
    "燃料芯块径向等面积环数 [-]"
    annotation(Dialog(tab = "几何与配流", group = "轴向分段"));
  parameter Integer nR_clad(min = 1) = 2
    "包壳径向等厚环数 [-]"
    annotation(Dialog(tab = "几何与配流", group = "轴向分段"));

  parameter Real axialShape[Nw_active] = fill(1.0 / (Nw_active * 1.0), Nw_active)
    "活性段轴向功率归一化分布（和为 1）[-]"
    annotation(Dialog(tab = "热工与初始化", group = "功率分布"));

  //===========================================================================
  // 初始化参数
  //===========================================================================
  parameter SI.Pressure p_start = 1.0e5
    "初始压力猜测值 [Pa]"
    annotation(Dialog(tab = "热工与初始化", group = "初值"));
  parameter SI.Temperature T_in_start = 713.15
    "通道入口初始钠温 [K]"
    annotation(Dialog(tab = "热工与初始化", group = "初值"));
  parameter SI.Temperature T_out_start = 835.72
    "通道出口初始钠温 [K]"
    annotation(Dialog(tab = "热工与初始化", group = "初值"));
  parameter SI.MassFlowRate m_flow_start = 1.85
    "单组件初始质量流量猜测值 [kg/s]"
    annotation(Dialog(tab = "热工与初始化", group = "初值"));
  parameter SI.Power Q_init(min = 0.0) = 0.0
    "初始化用通道额定热功率（>0 启用燃料棒解析抛物线径向初温；=0 沿用均匀初温）[W]"
    annotation(Dialog(tab = "热工与初始化", group = "初值"));
  parameter SI.Temperature T_active_init_vec[Nw_active] =
    {T_in_start + (T_out_start - T_in_start) * ((j * 1.0) / (Nw_active * 1.0))
     for j in 1:Nw_active}
    "活性段一阶迎风体心沿轴初始温度剖面 [K]"
    annotation(Dialog(tab = "热工与初始化", group = "初值"));
  parameter Boolean useExactNodeInit = false
    "true=使用外部给定的精确燃料与包壳节点初温矩阵；false=使用解析初温"
    annotation(Evaluate = true, Dialog(tab = "热工与初始化", group = "初值"), choices(checkBox = true));
  parameter SI.Temperature T_fuel_init_mat[Nw_active, nR_fuel] =
    fill(0.5 * (T_in_start + T_out_start) + 100.0, Nw_active, nR_fuel)
    "外部给定的燃料节点初始温度矩阵 [K]"
    annotation(Dialog(tab = "热工与初始化", group = "初值", enable = useExactNodeInit));
  parameter SI.Temperature T_clad_init_mat[Nw_active, nR_clad] =
    fill(0.5 * (T_in_start + T_out_start) + 2.0, Nw_active, nR_clad)
    "外部给定的包壳节点初始温度矩阵 [K]"
    annotation(Dialog(tab = "热工与初始化", group = "初值", enable = useExactNodeInit));

  //===========================================================================
  // 局部反应性反馈参数（供全局点堆汇总模式使用）
  //===========================================================================
  parameter Real importanceWeight(min = 0.0) = 0.2237
    "本通道中子价值加权份额 [-]"
    annotation(Dialog(tab = "局部反应性反馈", group = "反馈系数"));
  parameter Real K_doppler = -0.0055
    "燃料多普勒对数常数 [-]"
    annotation(Dialog(tab = "局部反应性反馈", group = "反馈系数"));
  parameter Real alpha_fuel_ax(unit = "1/K") = -0.40e-5
    "燃料柱轴向热膨胀反馈系数 [1/K]"
    annotation(Dialog(tab = "局部反应性反馈", group = "反馈系数"));
  parameter Real alpha_clad(unit = "1/K") = -0.15e-5
    "燃料包壳热膨胀与钠排挤反馈系数 [1/K]"
    annotation(Dialog(tab = "局部反应性反馈", group = "反馈系数"));
  parameter Real alpha_coolant(unit = "1/K") = -0.60e-5
    "冷却剂钠密度与能谱温度反馈系数 [1/K]"
    annotation(Dialog(tab = "局部反应性反馈", group = "反馈系数"));
  parameter SI.Temperature T_ref_fuel(min = 250.0) = 882.97
    "本通道燃料额定参考有效温度 [K]"
    annotation(Dialog(tab = "局部反应性反馈", group = "参考温度"));
  parameter SI.Temperature T_ref_clad(min = 250.0) = 785.87
    "本通道包壳额定参考有效温度 [K]"
    annotation(Dialog(tab = "局部反应性反馈", group = "参考温度"));
  parameter SI.Temperature T_ref_coolant(min = 250.0) = 782.78
    "本通道冷却剂额定参考有效温度 [K]"
    annotation(Dialog(tab = "局部反应性反馈", group = "参考温度"));

  final parameter SI.Temperature T_fuel_init_vec[Nw_active] =
    {T_active_init_vec[j] + 100.0 for j in 1:Nw_active}
    "燃料芯块沿轴线性初始温度剖面 [K]";
  final parameter SI.Temperature T_clad_init_vec[Nw_active] =
    {T_active_init_vec[j] + 2.0 for j in 1:Nw_active}
    "包壳沿轴线性初始温度剖面 [K]";

  //===========================================================================
  // 显式流体与信号端口
  //===========================================================================
  Modelica.Fluid.Interfaces.FluidPort_a port_a(redeclare package Medium = Medium)
    "通道底部流体入口（接下腔室）"
    annotation(Placement(
      transformation(origin = {0, -100}, extent = {{-10, -10}, {10, 10}}, rotation = 90),
      iconTransformation(origin = {0, -100}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  Modelica.Fluid.Interfaces.FluidPort_b port_b(redeclare package Medium = Medium)
    "通道顶部流体出口（接上腔室）"
    annotation(Placement(
      transformation(origin = {0, 100}, extent = {{-10, -10}, {10, 10}}, rotation = 90),
      iconTransformation(origin = {0, 100}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  Modelica.Blocks.Interfaces.RealInput Q_channel(unit = "W")
    "通道裂变热功率输入 [W]"
    annotation(Placement(
      transformation(origin = {-110, 0}, extent = {{-14, -14}, {14, 14}}),
      iconTransformation(origin = {-110, 0}, extent = {{-14, -14}, {14, 14}})));

  Modelica.Blocks.Interfaces.RealOutput rho_local
    "本通道加权局部反应性反馈贡献（Δk/k）[-]"
    annotation(Placement(
      transformation(origin = {-110, -55}, extent = {{-12, -12}, {12, 12}}, rotation = 180),
      iconTransformation(origin = {-110, -55}, extent = {{-12, -12}, {12, 12}}, rotation = 180)));

  Modelica.Blocks.Interfaces.RealOutput T_cool_avg(unit = "K")
    "活性段冷却剂体积平均温度 [K]"
    annotation(Placement(
      transformation(origin = {110, 84}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, 84}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Interfaces.RealOutput T_fuel_avg(unit = "K")
    "燃料芯块体积平均温度 [K]"
    annotation(Placement(
      transformation(origin = {110, 63}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, 63}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Interfaces.RealOutput T_fuel_max(unit = "K")
    "燃料芯块中心最高温度 [K]"
    annotation(Placement(
      transformation(origin = {110, 42}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, 42}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Interfaces.RealOutput T_clad_avg(unit = "K")
    "燃料包壳体积平均温度 [K]"
    annotation(Placement(
      transformation(origin = {110, 21}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, 21}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Interfaces.RealOutput T_clad_out_max(unit = "K")
    "燃料包壳外表面最高温度 [K]"
    annotation(Placement(
      transformation(origin = {110, 0}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, 0}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Interfaces.RealOutput T_in(unit = "K")
    "通道入口实际流体温度 [K]"
    annotation(Placement(
      transformation(origin = {110, -21}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, -21}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Interfaces.RealOutput T_out(unit = "K")
    "通道出口实际流体温度 [K]"
    annotation(Placement(
      transformation(origin = {110, -42}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, -42}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Interfaces.RealOutput m_flow_out(unit = "kg/s")
    "通道总质量流量（正向为自下而上）[kg/s]"
    annotation(Placement(
      transformation(origin = {110, -63}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, -63}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Interfaces.RealOutput dp_total(unit = "Pa")
    "通道总压降 p_a - p_b（含节流孔板、沿程摩阻与重力静压）[Pa]"
    annotation(Placement(
      transformation(origin = {110, -84}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, -84}, extent = {{-10, -10}, {10, 10}})));

  // 辅助热力学与局部反应性诊断量
  SI.SpecificEnthalpy h_in(stateSelect = StateSelect.never) "通道入口实际流体比焓 [J/kg]";
  SI.SpecificEnthalpy h_out(stateSelect = StateSelect.never) "通道出口实际流体比焓 [J/kg]";
  Real rho_doppler_local "本通道燃料多普勒加权反应性贡献（Δk/k）[-]";
  Real rho_fuel_ax_local "本通道燃料轴向膨胀加权反应性贡献（Δk/k）[-]";
  Real rho_clad_local "本通道包壳膨胀与钠排挤加权反应性贡献（Δk/k）[-]";
  Real rho_coolant_local "本通道冷却剂温度加权反应性贡献（Δk/k）[-]";

  //===========================================================================
  // 内部物理子组件（全段稳态动量防高指数求导，显式图形连线）
  //===========================================================================
  SFR_Stirling.Fluid.Vessels.OrificeQuadratic orifice(
    redeclare package Medium = Medium,
    K = K_orifice,
    A_ref = A_cross,
    n_parallel = n_assy)
    "入口二次律节流孔板"
    annotation(Placement(transformation(origin = {0, -66}, extent = {{-12, -12}, {12, 12}}, rotation = 90)));

  SFR_Stirling.Fluid.Pipes.pipe_upwind lowerPipe(
    redeclare package Medium = Medium,
    redeclare model Friction = SFR_Stirling.Fluid.Pipes.BaseClasses.PressureDrop.CTS_Cell,
    N = 2,
    n_pipe = n_assy,
    L_total = L_lower,
    Dh = Dh,
    A_cross = A_cross,
    P_heat = P_heat,
    height_ab = -L_lower,
    wallHeatTransfer = false,
    momentumDynamics = Dynamics.SteadyState,
    initFromEnthalpy = false,
    p_start = p_start,
    T_start = T_in_start,
    m_flow_start = m_flow_start)
    "下反射层绝热绕丝通道段"
    annotation(Placement(transformation(origin = {0, -34}, extent = {{-12, -12}, {12, 12}}, rotation = 90)));

  SFR_Stirling.Fluid.Pipes.pipe_upwind activePipe(
    redeclare package Medium = Medium,
    redeclare model Friction = SFR_Stirling.Fluid.Pipes.BaseClasses.PressureDrop.CTS_Cell,
    redeclare model HeatTransfer = SFR_Stirling.Fluid.Pipes.BaseClasses.HeatTransfer.Mikityuk_Cell,
    N = N_active,
    n_pipe = n_assy,
    L_total = L_active,
    L_heat = L_active,
    Dh = Dh,
    A_cross = A_cross,
    P_heat = P_heat,
    height_ab = -L_active,
    wallHeatTransfer = true,
    CF_HeatTransfer = 1.0,
    momentumDynamics = Dynamics.SteadyState,
    initFromEnthalpy = false,
    p_start = p_start,
    T_start = 0.5 * (T_in_start + T_out_start),
    useInitialProfile = true,
    T_start_vec = T_active_init_vec,
    T_wall_start = 0.5 * (T_in_start + T_out_start) + 2.0,
    m_flow_start = m_flow_start)
    "活性段一阶迎风绕丝冷却剂流道"
    annotation(Placement(transformation(origin = {0, 8}, extent = {{-16, -16}, {16, 16}}, rotation = 90)));

  SFR_Stirling.Fluid.Pipes.pipe_upwind upperPipe(
    redeclare package Medium = Medium,
    redeclare model Friction = SFR_Stirling.Fluid.Pipes.BaseClasses.PressureDrop.CTS_Cell,
    N = 3,
    n_pipe = n_assy,
    L_total = L_upper,
    Dh = Dh,
    A_cross = A_cross,
    P_heat = P_heat,
    height_ab = -L_upper,
    wallHeatTransfer = false,
    momentumDynamics = Dynamics.SteadyState,
    initFromEnthalpy = false,
    p_start = p_start,
    T_start = T_out_start,
    m_flow_start = m_flow_start)
    "上反射层与裂变气腔绝热绕丝通道段"
    annotation(Placement(transformation(origin = {0, 56}, extent = {{-12, -12}, {12, 12}}, rotation = 90)));

  SFR_Stirling.Nuclear.FuelRodRadialUO2 fuelRod(
    N = Nw_active,
    nR_fuel = nR_fuel,
    nR_clad = nR_clad,
    n_assy = n_assy,
    n_pins = n_pins,
    L_active = L_active,
    axialShape = axialShape,
    Q_init = Q_init,
    T_cool_start_vec = T_active_init_vec,
    T_fuel_start = 0.5 * (T_in_start + T_out_start) + 100.0,
    T_clad_start = 0.5 * (T_in_start + T_out_start) + 2.0,
    T_fuel_start_vec = T_fuel_init_vec,
    T_clad_start_vec = T_clad_init_vec,
    useCustomNodeStart = useExactNodeInit,
    T_fuel_custom_start = T_fuel_init_mat,
    T_clad_custom_start = T_clad_init_mat)
    "活性段一维径向二氧化铀燃料棒组"
    annotation(Placement(transformation(origin = {-56, 8}, extent = {{-18, -18}, {18, 18}})));

equation
  // 流体串联路径（自下而上）
  connect(port_a, orifice.port_a)
    annotation(Line(points = {{0, -100}, {0, -78}}, color = {0, 127, 255}));
  connect(orifice.port_b, lowerPipe.portA)
    annotation(Line(points = {{0, -54}, {0, -46}}, color = {0, 127, 255}));
  connect(lowerPipe.portB, activePipe.portA)
    annotation(Line(points = {{0, -22}, {0, -8}}, color = {0, 127, 255}));
  connect(activePipe.portB, upperPipe.portA)
    annotation(Line(points = {{0, 24}, {0, 44}}, color = {0, 127, 255}));
  connect(upperPipe.portB, port_b)
    annotation(Line(points = {{0, 68}, {0, 100}}, color = {0, 127, 255}));

  // 核热输入与径向导热—对流显式连接
  connect(Q_channel, fuelRod.Q_channel)
    annotation(Line(points = {{-110, 0}, {-92, 0}, {-92, 8}, {-75.8, 8}}, color = {0, 0, 127}));
  connect(fuelRod.port_b, activePipe.wall)
    annotation(Line(points = {{-38, 8}, {-6.1, 8}}, color = {191, 0, 0}));

  // 燃料棒观测信号显式透传至外部端口
  connect(fuelRod.T_fuel_avg, T_fuel_avg)
    annotation(Line(points = {{-66.8, 27.4}, {-66.8, 63}, {110, 63}}, color = {0, 0, 127}));
  connect(fuelRod.T_fuel_max, T_fuel_max)
    annotation(Line(points = {{-59.6, 27.4}, {-59.6, 42}, {110, 42}}, color = {0, 0, 127}));
  connect(fuelRod.T_clad_avg, T_clad_avg)
    annotation(Line(points = {{-52.4, 27.4}, {-52.4, 34}, {36, 34}, {36, 21}, {110, 21}}, color = {0, 0, 127}));
  connect(fuelRod.T_clad_out_max, T_clad_out_max)
    annotation(Line(points = {{-45.2, 27.4}, {-45.2, 28}, {48, 28}, {48, 0}, {110, 0}}, color = {0, 0, 127}));

  // 冷却剂与压降显式观测方程（组件内部直接映射，杜绝顶层跨组件暗读）
  T_cool_avg = sum(activePipe.T) / (Nw_active * 1.0);
  T_in = lowerPipe.T_in;
  T_out = upperPipe.T_out;
  h_in = lowerPipe.h_in;
  h_out = upperPipe.h_out;
  m_flow_out = port_a.m_flow;
  dp_total = port_a.p - port_b.p;

  // 局部反应性反馈加权贡献（供全局点堆汇总模式使用，参考态严格归零）
  rho_doppler_local = importanceWeight * K_doppler * Modelica.Math.log(max(T_fuel_avg, 250.0) / T_ref_fuel);
  rho_fuel_ax_local = importanceWeight * alpha_fuel_ax * (T_fuel_avg - T_ref_fuel);
  rho_clad_local = importanceWeight * alpha_clad * (T_clad_avg - T_ref_clad);
  rho_coolant_local = importanceWeight * alpha_coolant * (T_cool_avg - T_ref_coolant);
  rho_local = rho_doppler_local + rho_fuel_ax_local + rho_clad_local + rho_coolant_local;

  annotation(
    __MWORKS(version = "26.6.0"),
    defaultComponentName = "coreChannel",
    Diagram(coordinateSystem(preserveAspectRatio = false, extent = {{-130, -120}, {130, 120}})),
    Icon(
      coordinateSystem(preserveAspectRatio = false, extent = {{-100, -100}, {100, 100}}),
      graphics = {
        Rectangle(
          extent = {{-85, 92}, {85, -92}},
          lineColor = {30, 70, 140},
          lineThickness = 0.75,
          fillColor = {244, 249, 255},
          fillPattern = FillPattern.Solid),
        Rectangle(
          extent = {{-32, 68}, {32, -68}},
          lineColor = {160, 50, 20},
          fillColor = {235, 130, 65},
          fillPattern = FillPattern.HorizontalCylinder),
        Line(
          points = {{0, -90}, {0, 90}},
          color = {0, 110, 220},
          thickness = 1.5),
        Text(
          extent = {{-82, 88}, {82, 70}},
          lineColor = {30, 70, 140},
          textString = "CoreCh n=%n_assy"),
        Text(
          extent = {{-82, -70}, {82, -88}},
          lineColor = {0, 0, 128},
          textString = "%name")}),
    Documentation(info = "<html>
<h4>模型功能</h4>
<p>单燃料区完整热工—导热耦合子通道组件，由入口二次律节流孔板 <code>OrificeQuadratic</code>、下反射绝热段、活性段一阶迎风管道
<code>pipe_upwind</code>（内置棒束换热与绕丝摩阻）、径向变物性二氧化铀燃料棒 <code>FuelRodRadialUO2</code> 及上反射气腔段串联而成。</p>
<p>全段管道均采用稳态动量与一阶迎风有限体积守恒，对外暴露显式流体端口与热工/温度反馈信号端口。</p>
</html>"));
end CoreChannel;
