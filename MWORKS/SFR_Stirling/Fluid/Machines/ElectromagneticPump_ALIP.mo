within SFR_Stirling.Fluid.Machines;
model ElectromagneticPump_ALIP
  "双联ALIP电磁泵"
  import SI = Modelica.Units.SI;
  import Modelica.Constants;
  import Modelica.Fluid.Types.Dynamics;
  import Modelica.Media.Interfaces.Choices.IndependentVariables;
  import SFR_Stirling.Fluid.Utilities.PressureDrop;

  //===========================================================================
  // 介质与状态变量自动分支（全兼容 Sodium_IAEA / Sodium / ConstantPropertyLiquidSodium / Sodium_table）
  //===========================================================================
  replaceable package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA
    constrainedby Modelica.Media.Interfaces.PartialMedium
    "液态金属介质（默认 IAEA 变物性液态钠 Sodium_IAEA）"
    annotation(choicesAllMatching = true);

  final parameter Boolean use_h_state =
    (Medium.ThermoStates == IndependentVariables.ph or
     Medium.ThermoStates == IndependentVariables.phX)
    "true=压焓介质(如 Sodium)以 h_cell 为状态；false=温压介质以 T_cell 为状态";

  //===========================================================================
  // 并联配置与几何参数（默认单台标定：452 m3/h @ 420 °C, 0.25 MPa）
  //===========================================================================
  parameter Integer nParallel(min = 1) = 1
    "并联相同电磁泵台数（1=单泵；2=一回路/双环路合并；4=四台一体化IHX集成泵合并）[-]"
    annotation(Dialog(tab = "几何参数", group = "并联配置"));
  parameter Integer m_ph(min = 1) = 3
    "定子相数（默认三相）[-]"
    annotation(Dialog(tab = "电磁参数", group = "绕组与磁路"));
  parameter Integer p(min = 1) = 4
    "极对数 [-]"
    annotation(Dialog(tab = "几何参数", group = "环形流道"));
  parameter SI.Length tau(min = 1e-3) = 0.120
    "极距 [m]"
    annotation(Dialog(tab = "几何参数", group = "环形流道"));
  parameter SI.Diameter D_m(min = 1e-3) = 0.250
    "环形钠通道平均直径 [m]"
    annotation(Dialog(tab = "几何参数", group = "环形流道"));
  parameter SI.Length delta_Na(min = 1e-4) = 0.020
    "环形液态钠通道径向厚度 [m]"
    annotation(Dialog(tab = "几何参数", group = "环形流道"));
  parameter SI.Length delta_w_in(min = 1e-4) = 0.0020
    "内泵沟 316L 不锈钢壁厚 [m]"
    annotation(Dialog(tab = "几何参数", group = "泵沟壁与气隙"));
  parameter SI.Length delta_w_out(min = 1e-4) = 0.0020
    "外泵沟 316L 不锈钢壁厚 [m]"
    annotation(Dialog(tab = "几何参数", group = "泵沟壁与气隙"));
  parameter SI.Length delta_ins(min = 0.0) = 0.0030
    "泵沟外壁至定子铁芯隔热/绝缘气隙厚度 [m]"
    annotation(Dialog(tab = "几何参数", group = "泵沟壁与气隙"));
  parameter SI.Length L_hyd(min = 1e-3) = 1.26
    "等效水力摩阻长度（含进出口整流段，应 >= L_active）[m]"
    annotation(Dialog(tab = "几何参数", group = "水力通道"));
  parameter SI.Length L_inertia(min = 1e-3) = L_hyd
    "等效流体动量惯性长度（默认等于 L_hyd；接入一回路闭环时可设为全回路折算惯性长度而不影响泵内沿程摩阻）[m]"
    annotation(Dialog(tab = "几何参数", group = "水力通道"));
  parameter SI.Length height_ab = 0.0
    "出口相对入口抬升高度 (z_b - z_a) [m]（遵循 MSL 惯例，>0 表示立式向上抽液、重力减小净压升；注意与同库 pipe_upwind 的 z_a - z_b 同名异号，立式闭环接入时请勿误填）"
    annotation(Dialog(tab = "几何参数", group = "水力通道"));
  parameter SI.Length eps_rough(min = 0.0) = 2.5e-5
    "泵沟不锈钢壁面绝对粗糙度 [m]"
    annotation(Dialog(tab = "水力参数", group = "流阻"));
  parameter Real K_local(min = 0.0) = 1.5
    "进出口集管、环形扩张/收缩及泵沟支撑肋总局部阻力系数 [-]"
    annotation(Dialog(tab = "水力参数", group = "流阻"));
  parameter Real CF_friction(min = 0.0) = 1.0
    "沿程摩擦压降修正乘子 [-]"
    annotation(Dialog(tab = "水力参数", group = "流阻"));

  //===========================================================================
  // 电磁与等效电路参数
  //===========================================================================
  parameter Real N1(min = 1.0) = 76.0
    "每相定子有效串联匝数 [-]"
    annotation(Dialog(tab = "电磁参数", group = "绕组与磁路"));
  parameter Real k_w(min = 0.1, max = 1.0) = 0.919
    "定子绕组基波分布短距系数 [-]"
    annotation(Dialog(tab = "电磁参数", group = "绕组与磁路"));
  parameter Real k_carter(min = 1.0) = 1.12
    "定子齿槽卡特（Carter）气隙系数 [-]"
    annotation(Dialog(tab = "电磁参数", group = "绕组与磁路"));
  parameter Real k_end(min = 0.1, max = 1.0) = 0.86
    "纵向端部效应等效系数（一致作用于次级液钠支路，严格保能量守恒）[-]"
    annotation(Dialog(tab = "电磁参数", group = "绕组与磁路"));
  parameter SI.Resistance R_1(min = 1e-6) = 0.060
    "每相定子绕组参考电阻（空冷绕组热态基准）[Ohm]"
    annotation(Dialog(tab = "电磁参数", group = "等效电路"));
  parameter Boolean use_coilTempCorrection = false
    "true=按 IEC 铜电阻温度系数修正 R_1；false=采用固定热态 R_1"
    annotation(Dialog(tab = "电磁参数", group = "等效电路"), choices(checkBox = true));
  parameter SI.Temperature T_coil = 473.15
    "定子铜绕组运行温度 [K]"
    annotation(Dialog(tab = "电磁参数", group = "等效电路", enable = use_coilTempCorrection));
  parameter SI.Temperature T_coil_ref = 473.15
    "R_1 标定参考铜温 [K]"
    annotation(Dialog(tab = "电磁参数", group = "等效电路", enable = use_coilTempCorrection));
  parameter SI.Inductance L_sigma1(min = 0.0) = 0.40e-3
    "每相定子漏电感 [H]"
    annotation(Dialog(tab = "电磁参数", group = "等效电路"));
  parameter SI.Inductance L_f_p(min = 0.0) = 0.0
    "折算至初级的次级液态钠漏电感（薄片近似默认 0）[H]"
    annotation(Dialog(tab = "电磁参数", group = "等效电路"));
  parameter Boolean use_coreLoss = true
    "true=计及定子铁芯励磁损耗并联支路 R_c；false=忽略铁损 (G_c=0)"
    annotation(Dialog(tab = "电磁参数", group = "等效电路"), choices(checkBox = true));
  parameter SI.Resistance R_c(min = 1e-3) = 90.0
    "每相定子铁芯损耗等效并联电阻（仅 use_coreLoss=true 生效）[Ohm]"
    annotation(Dialog(tab = "电磁参数", group = "等效电路", enable = use_coreLoss));

  //===========================================================================
  // 供电、变频控制与断电惰转参数
  //===========================================================================
  parameter SI.Voltage V_nom(min = 0.0) = 220.0
    "额定相电压有效值 RMS（三相 380 V 线电压对应 ~220 V）[V]"
    annotation(Dialog(tab = "供电与控制", group = "额定供电"));
  parameter SI.Frequency f_nom(min = 0.0) = 50.0
    "额定供电频率 [Hz]"
    annotation(Dialog(tab = "供电与控制", group = "额定供电"));
  parameter Boolean use_voltage_input = false
    "true=启用外部相电压输入端 u_V；false=使用 V_nom"
    annotation(Dialog(tab = "供电与控制", group = "外部控制接口"), choices(checkBox = true));
  parameter Boolean use_freq_input = false
    "true=启用外部频率输入端 u_f；false=使用 f_nom"
    annotation(Dialog(tab = "供电与控制", group = "外部控制接口"), choices(checkBox = true));
  parameter Boolean use_power_switch = false
    "true=启用断电开关 powerOn 与一阶供电包络惰转；false=常通电"
    annotation(Dialog(tab = "供电与控制", group = "外部控制接口"), choices(checkBox = true));
  parameter Boolean powerOn_start = true
    "断电开关启用时的初始供电状态（true=初始通电 v_scale=1；false=初始断电 v_scale=0）"
    annotation(Dialog(tab = "供电与控制", group = "断电惰转", enable = use_power_switch), choices(checkBox = true));
  parameter SI.Time tau_coastdown(min = 1e-4) = 5.0
    "断电后供电电压衰减时间常数（表征 MG 组/飞轮/电容储能惰转）[s]"
    annotation(Dialog(tab = "供电与控制", group = "断电惰转", enable = use_power_switch));
  parameter Boolean scaleFreqOnTrip = false
    "true=断电时频率随 v_scale 同步衰减（恒 V/f 惰转）；false=仅电压指数衰减"
    annotation(Dialog(tab = "供电与控制", group = "断电惰转", enable = use_power_switch), choices(checkBox = true));

  //===========================================================================
  // 热源耦合、动态选项与安全监测参数
  //===========================================================================
  parameter Boolean includeJouleHeating = true
    "true=将次级液钠焦耳热及部分泵沟壁涡流热注入液态钠控制体；false=绝热泵"
    annotation(Dialog(tab = "热工与动态", group = "热源耦合"), choices(checkBox = true));
  parameter Real f_wall_to_Na(min = 0.0, max = 1.0) = 0.5
    "泵沟 316L 壁面涡流焦耳热传入液态钠的份额（其余由外壁空冷带走）[-]"
    annotation(Dialog(tab = "热工与动态", group = "热源耦合", enable = includeJouleHeating));
  parameter Boolean includeFrictionHeating = true
    "true=将流体水力摩阻耗散功以热源形式回馈液态钠；false=忽略摩阻温升"
    annotation(Dialog(tab = "热工与动态", group = "热源耦合"), choices(checkBox = true));
  parameter Boolean allowFlowReversal = true
    "true=允许零流与倒流（semiLinear + inStream）；false=纯正向流"
    annotation(Dialog(tab = "热工与动态", group = "动态形式"), choices(checkBox = true));
  parameter Dynamics momentumDynamics = Dynamics.SteadyState
    "动量方程形式（默认 SteadyState 兼容 PrimaryLoop.v4；可选 DynamicFreeInitial 计流体惯性）"
    annotation(Dialog(tab = "热工与动态", group = "动态形式"));
  parameter Dynamics energyDynamics = Dynamics.FixedInitial
    "控制体能量方程形式（默认 FixedInitial，支持零流加热无奇异）"
    annotation(Dialog(tab = "热工与动态", group = "动态形式"));

  parameter SI.Pressure p_max_allow = 0.5e6
    "泵沟最高允许压力监测限值（500 °C 下 0.5 MPa）[Pa]"
    annotation(Dialog(tab = "热工与动态", group = "安全包络监测"));
  parameter Real dT_dt_max_allow(unit = "K/s", min = 1e-6) = 0.25
    "允许温升率限值（15 °C/min = 0.25 K/s）[K/s]"
    annotation(Dialog(tab = "热工与动态", group = "安全包络监测"));

  //===========================================================================
  // 初始化参数
  //===========================================================================
  parameter SI.Pressure p_start = 1.0e5
    "初始参考压力猜测值 [Pa]"
    annotation(Dialog(tab = "初始化", group = "压力与流量"));
  parameter SI.MassFlowRate m_flow_start = 107.4345 * nParallel
    "总质量流量初始猜测值（DynamicFreeInitial 模式下亦仅作初猜）[kg/s]"
    annotation(Dialog(tab = "初始化", group = "压力与流量"));
  parameter Boolean initFromEnthalpy = false
    "true=按比焓初始化；false=按温度初始化"
    annotation(Dialog(tab = "初始化", group = "温度与比焓"), choices(checkBox = true));
  parameter SI.Temperature T_start = 693.15
    "初始泵内液态钠温度（默认 420 °C）[K]"
    annotation(Dialog(tab = "初始化", group = "温度与比焓", enable = not initFromEnthalpy));
  parameter SI.SpecificEnthalpy h_start =
    Medium.specificEnthalpy_pTX(p_start, T_start, Medium.reference_X)
    "初始泵内液态钠比焓 [J/kg]"
    annotation(Dialog(tab = "初始化", group = "温度与比焓", enable = initFromEnthalpy));

  //===========================================================================
  // 派生几何与常数参数（编译期固化）
  //===========================================================================
  final parameter SI.Area A_f = Constants.pi * D_m * delta_Na
    "单泵环形钠流道流通截面积 [m2]";
  final parameter SI.Length D_h = 2.0 * delta_Na
    "单泵窄环形流道水力直径 [m]";
  final parameter SI.Length L_active = 2.0 * p * tau
    "单泵定子有效电磁铁芯长度 [m]";
  final parameter SI.Volume V_p = nParallel * A_f * L_active
    "泵内有效液态钠总容积（含 nParallel）[m3]";
  final parameter SI.Length delta_m = delta_Na + delta_w_in + delta_w_out + delta_ins
    "名义总磁气隙厚度 [m]";
  final parameter SI.Length g_e = k_carter * delta_m
    "计及卡特系数的等效磁气隙 [m]";
  final parameter SI.Diameter D_w_in = D_m - delta_Na - delta_w_in
    "内泵沟壁平均直径 [m]";
  final parameter SI.Diameter D_w_out = D_m + delta_Na + delta_w_out
    "外泵沟壁平均直径 [m]";
  final parameter Real N1_kw = N1 * k_w
    "每相定子有效基波匝数 N1*k_w [-]";
  final parameter SI.Inductance L_m =
    2.0 * m_ph * Constants.mu_0 * (N1_kw ^ 2) * D_m * tau / (Constants.pi * p * g_e)
    "每相折算激磁电感 [H]";
  final parameter SI.Resistance R_1_eff =
    if use_coilTempCorrection then
      R_1 * (234.5 + (T_coil - 273.15)) / (234.5 + (T_coil_ref - 273.15))
    else
      R_1
    "运行温度下的每相定子绕组有效电阻 [Ohm]";
  final parameter SI.Conductance G_c = if use_coreLoss then 1.0 / R_c else 0.0
    "每相定子铁损等效电导 [S]";
  final parameter SI.SpecificEnthalpy h_init =
    if initFromEnthalpy then h_start else Medium.specificEnthalpy_pTX(p_start, T_start, Medium.reference_X)
    "编译期预计算初始比焓 [J/kg]";
  final parameter SI.Temperature T_init =
    if initFromEnthalpy then Medium.temperature_phX(p_start, h_start, Medium.reference_X) else T_start
    "编译期预计算初始温度 [K]";

  //===========================================================================
  // 端口定义（流体端口位置与 Pump_SimpleMassFlow 精确一致）
  //===========================================================================
  SFR_Stirling.Fluid.Interfaces.FluidPort_Flow port_a(
    redeclare package Medium = Medium,
    m_flow(min = if allowFlowReversal then -Constants.inf else 0.0),
    h_outflow(start = h_init))
    "流体入口端口（正向流流入为正）"
    annotation(Placement(transformation(extent = {{-110, -10}, {-90, 10}})));

  SFR_Stirling.Fluid.Interfaces.FluidPort_Flow port_b(
    redeclare package Medium = Medium,
    m_flow(max = if allowFlowReversal then Constants.inf else 0.0),
    h_outflow(start = h_init))
    "流体出口端口（正向流流出为负）"
    annotation(Placement(transformation(extent = {{90, -10}, {110, 10}})));

  Modelica.Blocks.Interfaces.RealInput u_V(unit = "V") if use_voltage_input
    "外部相电压有效值给定 [V]"
    annotation(Placement(
      transformation(origin = {-40, 100}, extent = {{-15, -15}, {15, 15}}, rotation = 270),
      iconTransformation(origin = {-40, 95}, extent = {{-12, -12}, {12, 12}}, rotation = 270)));

  Modelica.Blocks.Interfaces.RealInput u_f(unit = "Hz") if use_freq_input
    "外部供电频率给定 [Hz]"
    annotation(Placement(
      transformation(origin = {0, 100}, extent = {{-15, -15}, {15, 15}}, rotation = 270),
      iconTransformation(origin = {0, 95}, extent = {{-12, -12}, {12, 12}}, rotation = 270)));

  Modelica.Blocks.Interfaces.BooleanInput powerOn if use_power_switch
    "供电通断控制开关（true=通电；false=断电触发惰转）"
    annotation(Placement(
      transformation(origin = {40, 100}, extent = {{-15, -15}, {15, 15}}, rotation = 270),
      iconTransformation(origin = {40, 95}, extent = {{-12, -12}, {12, 12}}, rotation = 270)));

  //===========================================================================
  // 控制体热工与流体状态变量
  //===========================================================================
  SI.MassFlowRate m_flow(start = m_flow_start) "泵组总质量流量（port_a→port_b 为正）[kg/s]";
  SI.MassFlowRate m_single(start = m_flow_start / nParallel) "单台泵质量流量 [kg/s]";
  SI.VolumeFlowRate Q_single "单台泵体积流量 [m3/s]";
  Real Q_single_m3h(unit = "m3/h") "单台泵体积流量 [m3/h]";
  SI.Velocity v "环形流道平均轴向流速 [m/s]";
  SI.Pressure p_cell(start = p_start, stateSelect = StateSelect.never) "泵内平均压力 [Pa]";
  Medium.ThermodynamicState state_cell "泵内流体热力学状态";
  SI.SpecificEnthalpy h_cell(
    start = h_init,
    stateSelect = if use_h_state then StateSelect.prefer else StateSelect.never)
    "泵内流体比焓 [J/kg]";
  SI.Temperature T_cell(
    start = T_init,
    stateSelect = if use_h_state then StateSelect.never else StateSelect.prefer)
    "泵内流体温度 [K]";
  SI.Density rho_cell(stateSelect = StateSelect.never) "泵内液态钠密度 [kg/m3]";
  Medium.DynamicViscosity mu_cell "泵内液态钠动力粘度 [Pa.s]";
  Medium.SpecificHeatCapacity cp_cell "泵内液态钠定压比热容 [J/(kg.K)]";
  SI.Mass M_p(stateSelect = StateSelect.never) "泵内液态钠总质量 [kg]";
  SI.EnthalpyFlowRate H_flow_a "port_a 端带符号焓流（流入为正）[W]";
  SI.EnthalpyFlowRate H_flow_b "port_b 端带符号焓流（流入为正）[W]";
  SI.HeatFlowRate Q_storage "泵内流体能量方程实际储能率 [W]";

  //===========================================================================
  // 变物性电导率与等效电路动态参数
  //===========================================================================
  SI.Temperature T_s_eff "液态钠电导率安全钳位温度 [K]";
  SI.Temperature T_w_eff "316L 壁面电阻率安全钳位温度 [K]";
  Real sigma_Na(unit = "S/m") "变物性液态钠电导率 [S/m]";
  Real rho_w(unit = "Ohm.m") "316L 泵沟壁电阻率 [Ohm.m]";
  Real sigma_w(unit = "S/m") "316L 泵沟壁电导率 [S/m]";
  SI.Resistance R_f_p "折算至初级的次级液态钠等效电阻 [Ohm]";
  SI.Resistance R_w_in_p "折算至初级的内 316L 泵沟壁等效电阻 [Ohm]";
  SI.Resistance R_w_out_p "折算至初级的外 316L 泵沟壁等效电阻 [Ohm]";

  //===========================================================================
  // 供电、相量求解与电磁推力变量（全局无 1/s、无 1/v_s 奇异）
  //===========================================================================
  SI.Voltage V_cmd "内部相电压指令 [V]";
  SI.Frequency f_cmd "内部供电频率指令 [Hz]";
  Real v_scale(start = if powerOn_start then 1.0 else 0.0) "供电惰转包络缩放因子 [-]";
  SI.Voltage V_eff "有效定子相电压 RMS [V]";
  SI.Frequency f_eff "有效定子供电频率 [Hz]";
  SI.Velocity v_s "同步行波速度 2*tau*f_eff [m/s]";
  SI.AngularVelocity omega_s "同步角频率 2*pi*f_eff [rad/s]";
  SI.AngularVelocity omega_sl "滑差角频率 omega_s - (pi/tau)*v [rad/s]";
  Real slip "滑差 s（仅作诊断输出，不参与主方程除法）[-]";

  Real G_stat(unit = "S") "静止并行支路总电导（铁损 + 内外壁）[S]";
  Real denom_f(unit = "Ohm2") "次级钠支路阻抗模方 R_f_p^2 + (omega_sl*L_f_p)^2 [Ohm2]";
  Real Y_re "总并联网孔导纳实部因子 (I1 = (Y_re + j*Y_im)*Psi_m) [1/H]";
  Real Y_im "总并联网孔导纳虚部因子 [1/s]";
  Real Z_re "定子电压-磁链等效传递实部 [1/s]";
  Real Z_im "定子电压-磁链等效传递虚部 [1/s]";
  Real Z_sq "定子传递模方 Z_re^2 + Z_im^2（全局严格 > 0）[1/s2]";
  Real psi_re(unit = "Wb") "气隙磁链相量实部 RMS [Wb]";
  Real psi_im(unit = "Wb") "气隙磁链相量虚部 RMS [Wb]";
  Real Psi_m_sq(unit = "Wb2") "气隙磁链相量模方 [Wb2]";
  SI.Current i1_re "定子相电流实部（同相有功分量）[A]";
  SI.Current i1_im "定子相电流虚部（正交无功分量）[A]";
  SI.Current I1 "定子相电流有效值 RMS [A]";

  SI.Force F_em "单泵电磁轴向推力 [N]";
  SI.Pressure dp_em "电磁压升 [Pa]";
  SI.ReynoldsNumber Re "窄环形流道平滑雷诺数 [-]";
  Real f_D "达西沿程摩擦系数（WeishachSmooth）[-]";
  SI.Velocity v_abs_smooth "与 Re 同尺度的零流光滑绝对流速 [m/s]";
  SI.Pressure dp_fric "泵内水力总摩擦与局部压损（正向流为正，倒流自动反号）[Pa]";
  SI.Pressure dp_grav "重力静压项 -rho*g*height_ab [Pa]";
  SI.Pressure dp_net "泵净压升 dp_em - dp_fric + dp_grav [Pa]";

  //===========================================================================
  // 功率守恒、效率与多物理诊断量
  //===========================================================================
  SI.Power P_in "单泵输入电有功功率 [W]";
  Real Q_react(unit = "var") "单泵输入无功功率 [VAr]";
  Real S_app(unit = "VA") "单泵视在功率 [VA]";
  Real cos_phi "定子输入功率因数 [-]";
  SI.Power P_Cu1 "单泵定子铜损（空冷散热，不入钠）[W]";
  SI.Power P_iron "单泵定子铁芯损耗（空冷散热，不入钠）[W]";
  SI.Power P_j_wall "单泵内外 316L 泵沟壁涡流焦耳热 [W]";
  SI.Power P_j_Na "单泵液态钠次级焦耳热 [W]";
  SI.Power P_em_mech "单泵电磁机械功率 F_em*v [W]";
  SI.Power P_hyd_single "单泵净水力输出功率 (dp_em - dp_fric)*Q_single [W]";
  SI.Power P_in_total "泵组总输入有功电功率 [W]";
  SI.Power P_hyd_total "泵组总净水力输出功率 [W]";
  Real eta "单泵/泵组有效总效率（非负裁剪）[-]";
  Real eta_raw "单泵原始带符号效率（P_in > 1 W 时为 P_hyd_single / P_in，否则为 0）[-]";
  SI.HeatFlowRate Q_to_Na_single "单泵注入液态钠总热功率（焦耳热 + 摩阻耗散）[W]";
  SI.HeatFlowRate Q_to_Na_total "泵组注入液态钠总热功率 [W]";
  SI.Power P_balance_err "单泵功率守恒闭合残差 P_in - (P_Cu1+P_iron+P_j_wall+P_j_Na+P_em_mech) [W]";
  SI.HeatFlowRate Q_energy_err "控制体能量方程闭合残差 [W]";

  SI.MagneticFluxDensity B_m "气隙基波磁感应强度幅值 [T]";
  Real R_ms_signed "带符号滑差磁雷诺数 [-]";
  Real R_ms "绝对滑差磁雷诺数（稳定运行判据 < 1）[-]";
  SI.Length delta_s "液态钠滑差电磁集肤深度 [m]";
  Real skin_ratio "钠层厚度与集肤深度之比 delta_Na / delta_s（薄片近似判据 < 1）[-]";

  Real dT_dt(unit = "K/s") "泵内钠温瞬时变化率（由主状态导数换算，防 Error 100）[K/s]";
  SI.Pressure p_max_channel "泵沟进/出口最高瞬时压力 [Pa]";
  SI.Pressure p_margin "相对最大允许压力 0.5 MPa 的安全裕度（>=0 安全）[Pa]";
  Real dT_dt_margin(unit = "K/s") "相对最大允许升温率 0.25 K/s 的安全裕度（>=0 安全）[K/s]";
  Boolean withinPressureLimit "是否满足泵沟最大允许压力包络";
  Boolean withinRampRateLimit "是否满足允许温升率包络";
  Boolean withinMHDStabilityLimit "是否满足 MHD 稳定性判据 (R_ms < 1)";

protected
  Boolean powerOn_internal;

initial equation
  if energyDynamics == Dynamics.FixedInitial then
    if use_h_state then
      h_cell = h_init;
    else
      T_cell = T_init;
    end if;
  elseif energyDynamics == Dynamics.SteadyStateInitial then
    Q_storage = 0.0;
  end if;

  if use_power_switch then
    v_scale = if powerOn_start then 1.0 else 0.0;
  end if;

equation
  // 参数合法性护栏
  assert(
    momentumDynamics == Dynamics.SteadyState or momentumDynamics == Dynamics.DynamicFreeInitial,
    "ElectromagneticPump_ALIP：momentumDynamics 仅支持 SteadyState 或 DynamicFreeInitial",
    level = AssertionLevel.error);
  assert(
    D_w_in > 0.0,
    "ElectromagneticPump_ALIP：几何参数非法，D_w_in = D_m - delta_Na - delta_w_in 必须 > 0",
    level = AssertionLevel.error);

  //---------------------------------------------------------------------------
  // 1. 外部控制信号与断电惰转包络
  //---------------------------------------------------------------------------
  if use_voltage_input then
    V_cmd = u_V;
  else
    V_cmd = V_nom;
  end if;

  if use_freq_input then
    f_cmd = u_f;
  else
    f_cmd = f_nom;
  end if;

  if use_power_switch then
    powerOn_internal = powerOn;
    der(v_scale) = ((if powerOn_internal then 1.0 else 0.0) - v_scale) / tau_coastdown;
  else
    powerOn_internal = true;
    v_scale = 1.0;
  end if;

  V_eff = max(V_cmd, 0.0) * v_scale;
  f_eff = max(f_cmd, 0.0) * (if scaleFreqOnTrip then v_scale else 1.0);

  //---------------------------------------------------------------------------
  // 2. 流体端口连接、质量守恒与单控制体热力学状态
  //---------------------------------------------------------------------------
  port_a.m_flow + port_b.m_flow = 0.0;
  m_flow = port_a.m_flow;
  m_single = m_flow / nParallel;

  port_a.h_outflow = h_cell;
  port_b.h_outflow = h_cell;
  port_a.Xi_outflow = inStream(port_b.Xi_outflow);
  port_b.Xi_outflow = inStream(port_a.Xi_outflow);
  port_a.C_outflow = inStream(port_b.C_outflow);
  port_b.C_outflow = inStream(port_a.C_outflow);

  p_cell = 0.5 * (port_a.p + port_b.p);
  if use_h_state then
    state_cell = Medium.setState_phX(p_cell, h_cell, Medium.reference_X);
    T_cell = Medium.temperature(state_cell);
  else
    state_cell = Medium.setState_pTX(p_cell, T_cell, Medium.reference_X);
    h_cell = Medium.specificEnthalpy(state_cell);
  end if;

  rho_cell = Medium.density(state_cell);
  mu_cell = Medium.dynamicViscosity(state_cell);
  cp_cell = Medium.specificHeatCapacityCp(state_cell);
  M_p = V_p * rho_cell;

  Q_single = m_single / rho_cell;
  Q_single_m3h = Q_single * 3600.0;
  v = Q_single / A_f;

  //---------------------------------------------------------------------------
  // 3. 变物性液态钠与 316L 泵沟壁电导率及折算电阻
  //---------------------------------------------------------------------------
  T_s_eff = max(T_cell, 371.0);
  sigma_Na = 4.9053e9 / T_s_eff - 2.7768e6 + 432.9 * T_s_eff;

  T_w_eff = min(max(T_cell, 300.0), 1250.0);
  rho_w = (0.624 + 7.951e-4 * T_w_eff - 2.61e-7 * T_w_eff * T_w_eff) * 1.0e-6;
  sigma_w = 1.0 / rho_w;

  R_f_p = 2.0 * m_ph * (N1_kw ^ 2) * Constants.pi * D_m / (p * tau * delta_Na * sigma_Na * k_end);
  R_w_in_p = 2.0 * m_ph * (N1_kw ^ 2) * Constants.pi * D_w_in / (p * tau * delta_w_in * sigma_w);
  R_w_out_p = 2.0 * m_ph * (N1_kw ^ 2) * Constants.pi * D_w_out / (p * tau * delta_w_out * sigma_w);

  //---------------------------------------------------------------------------
  // 4. 无奇异 5 支路 T 型等效电路解析相量解（以磁链 Psi_m 为中间量，零 1/s 与 1/v_s）
  //---------------------------------------------------------------------------
  v_s = 2.0 * tau * f_eff;
  omega_s = 2.0 * Constants.pi * f_eff;
  omega_sl = omega_s - (Constants.pi / tau) * v;
  slip = noEvent(if omega_s > 1.0e-6 then omega_sl / omega_s else 0.0);

  G_stat = G_c + 1.0 / R_w_in_p + 1.0 / R_w_out_p;
  denom_f = R_f_p * R_f_p + (omega_sl * L_f_p) ^ 2;

  Y_re = 1.0 / L_m + (omega_sl * omega_sl * L_f_p) / denom_f;
  Y_im = omega_s * G_stat + (omega_sl * R_f_p) / denom_f;

  Z_re = R_1_eff * Y_re - omega_s * L_sigma1 * Y_im;
  Z_im = R_1_eff * Y_im + omega_s * L_sigma1 * Y_re + omega_s;
  Z_sq = Z_re * Z_re + Z_im * Z_im;

  psi_re = V_eff * Z_re / Z_sq;
  psi_im = -V_eff * Z_im / Z_sq;
  Psi_m_sq = psi_re * psi_re + psi_im * psi_im;

  i1_re = Y_re * psi_re - Y_im * psi_im;
  i1_im = Y_re * psi_im + Y_im * psi_re;
  I1 = sqrt(i1_re * i1_re + i1_im * i1_im);

  F_em = m_ph * (Constants.pi / tau) * (R_f_p * omega_sl * Psi_m_sq) / denom_f;
  dp_em = F_em / A_f;

  //---------------------------------------------------------------------------
  // 5. 水力摩阻（零流解析还原层流 Hagen-Poiseuille 斜率）、重力与动量方程
  //---------------------------------------------------------------------------
  Re = sqrt((m_single * D_h / (A_f * mu_cell)) ^ 2 + 1.0);
  f_D = PressureDrop.WeishachSmooth(Re, eps_rough / D_h);
  v_abs_smooth = Re * mu_cell / (rho_cell * D_h);
  dp_fric = (CF_friction * f_D * (L_hyd / D_h) + K_local) * (0.5 * rho_cell * v * v_abs_smooth);
  dp_grav = -rho_cell * Constants.g_n * height_ab;
  dp_net = dp_em - dp_fric + dp_grav;

  if momentumDynamics == Dynamics.SteadyState then
    port_b.p - port_a.p = dp_net;
  else
    (L_inertia / (nParallel * A_f)) * der(m_flow) = (port_a.p - port_b.p) + dp_net;
  end if;

  //---------------------------------------------------------------------------
  // 6. 精确功率分项、焦耳热/摩阻热注入与控制体能量守恒
  //---------------------------------------------------------------------------
  P_in = m_ph * V_eff * i1_re;
  Q_react = -m_ph * V_eff * i1_im;
  S_app = m_ph * V_eff * I1;
  cos_phi = i1_re / max(I1, 1.0e-12);

  P_Cu1 = m_ph * (i1_re * i1_re + i1_im * i1_im) * R_1_eff;
  P_iron = m_ph * omega_s * omega_s * Psi_m_sq * G_c;
  P_j_wall = m_ph * omega_s * omega_s * Psi_m_sq * (1.0 / R_w_in_p + 1.0 / R_w_out_p);
  P_j_Na = m_ph * omega_sl * omega_sl * Psi_m_sq * R_f_p / denom_f;
  P_em_mech = dp_em * Q_single;
  P_hyd_single = (dp_em - dp_fric) * Q_single;

  P_in_total = nParallel * P_in;
  P_hyd_total = nParallel * P_hyd_single;
  eta = noEvent(if P_in > 1.0e-3 then max(P_hyd_single, 0.0) / P_in else 0.0);
  eta_raw = noEvent(if P_in > 1.0 then P_hyd_single / P_in else 0.0);

  Q_to_Na_single =
    (if includeJouleHeating then P_j_Na + f_wall_to_Na * P_j_wall else 0.0) +
    (if includeFrictionHeating then abs(dp_fric * Q_single) else 0.0);
  Q_to_Na_total = nParallel * Q_to_Na_single;

  if allowFlowReversal then
    H_flow_a = semiLinear(port_a.m_flow, inStream(port_a.h_outflow), h_cell);
    H_flow_b = semiLinear(port_b.m_flow, inStream(port_b.h_outflow), h_cell);
  else
    H_flow_a = port_a.m_flow * inStream(port_a.h_outflow);
    H_flow_b = port_b.m_flow * h_cell;
  end if;

  if energyDynamics == Dynamics.SteadyState then
    Q_storage = 0.0;
  else
    Q_storage = if use_h_state then M_p * der(h_cell) else M_p * cp_cell * der(T_cell);
  end if;
  Q_storage = H_flow_a + H_flow_b + Q_to_Na_total;

  //---------------------------------------------------------------------------
  // 7. 多物理场诊断与安全包络监测
  //---------------------------------------------------------------------------
  P_balance_err = P_in - (P_Cu1 + P_iron + P_j_wall + P_j_Na + P_em_mech);
  Q_energy_err = (H_flow_a + H_flow_b) + Q_to_Na_total - Q_storage;

  B_m = sqrt(Psi_m_sq) / (sqrt(2.0) * N1_kw * D_m * tau);
  R_ms_signed = (Constants.mu_0 * sigma_Na * omega_sl * tau * tau / (Constants.pi * Constants.pi)) * (delta_Na / g_e);
  R_ms = abs(R_ms_signed);
  delta_s = sqrt(2.0 / (Constants.mu_0 * sigma_Na * max(abs(omega_sl), 1.0e-6)));
  skin_ratio = delta_Na / delta_s;

  dT_dt = if energyDynamics == Dynamics.SteadyState then 0.0
          else (if use_h_state then der(h_cell) / max(cp_cell, 1.0) else der(T_cell));
  p_max_channel = max(port_a.p, port_b.p);
  p_margin = p_max_allow - p_max_channel;
  dT_dt_margin = dT_dt_max_allow - abs(dT_dt);
  withinPressureLimit = p_max_channel <= p_max_allow;
  withinRampRateLimit = abs(dT_dt) <= dT_dt_max_allow;
  withinMHDStabilityLimit = R_ms < 1.0;

  annotation(
    __MWORKS(version = "26.6.0"),
    defaultComponentName = "alip",
    Diagram(coordinateSystem(preserveAspectRatio = false, extent = {{-100, -100}, {100, 100}})),
    Icon(
      coordinateSystem(preserveAspectRatio = false, extent = {{-100, -100}, {100, 100}}),
      graphics = {
        // 泵沟外壁与环形液钠通道
        Rectangle(
          extent = {{-90, 24}, {90, -24}},
          lineColor = {60, 60, 60},
          lineThickness = 0.5,
          fillColor = {190, 190, 195},
          fillPattern = FillPattern.Solid),
        Rectangle(
          extent = {{-90, 18}, {90, -18}},
          lineColor = {0, 90, 180},
          lineThickness = 0.25,
          fillColor = {70, 165, 255},
          fillPattern = FillPattern.HorizontalCylinder),
        // 内铁芯示意
        Rectangle(
          extent = {{-66, 6}, {66, -6}},
          lineColor = {80, 80, 80},
          fillColor = {130, 130, 140},
          fillPattern = FillPattern.Solid),
        // 上侧定子铁芯与三相绕组线圈
        Rectangle(
          extent = {{-68, 56}, {68, 28}},
          lineColor = {90, 45, 0},
          fillColor = {215, 130, 50},
          fillPattern = FillPattern.Solid),
        Line(points = {{-45, 56}, {-45, 28}}, color = {90, 45, 0}, thickness = 0.5),
        Line(points = {{-15, 56}, {-15, 28}}, color = {90, 45, 0}, thickness = 0.5),
        Line(points = {{15, 56}, {15, 28}}, color = {90, 45, 0}, thickness = 0.5),
        Line(points = {{45, 56}, {45, 28}}, color = {90, 45, 0}, thickness = 0.5),
        // 下侧定子铁芯与三相绕组线圈
        Rectangle(
          extent = {{-68, -28}, {68, -56}},
          lineColor = {90, 45, 0},
          fillColor = {215, 130, 50},
          fillPattern = FillPattern.Solid),
        Line(points = {{-45, -28}, {-45, -56}}, color = {90, 45, 0}, thickness = 0.5),
        Line(points = {{-15, -28}, {-15, -56}}, color = {90, 45, 0}, thickness = 0.5),
        Line(points = {{15, -28}, {15, -56}}, color = {90, 45, 0}, thickness = 0.5),
        Line(points = {{45, -28}, {45, -56}}, color = {90, 45, 0}, thickness = 0.5),
        // 流动方向箭头
        Polygon(
          points = {{-18, 12}, {-18, -12}, {22, 0}, {-18, 12}},
          lineColor = {0, 0, 0},
          fillColor = {255, 255, 255},
          fillPattern = FillPattern.Solid),
        // 标签与实例名
        Text(
          extent = {{-90, -64}, {90, -90}},
          lineColor = {0, 0, 128},
          textString = "ALIP (%name)")}),
    Documentation(info = "<html>
<h4>模型定位</h4>
<p><code>SFR_Stirling.Fluid.Machines.ElectromagneticPump_ALIP</code> 为面向钠冷快堆（SFR）自主研发的
环形线性感应电磁泵（ALIP）系统级多物理场机理模型，严格实现零商业库（零 TYMedia/TYThermoFluidSys）与
零外部 <code>TRANSFORM</code> 运行时依赖。</p>
<h4>核心物理机制</h4>
<ul>
<li><b>无奇异 5 支路 T 型等效电路</b>：以气隙磁链相量 &Psi;<sub>m</sub> 与滑差角频率
&omega;<sub>sl</sub> = 2&pi;f<sub>eff</sub> &minus; (&pi;/&tau;)v 为核心变量，显式包含定子绕组阻抗
R<sub>1</sub>+j&omega;<sub>s</sub>L<sub>&sigma;1</sub>、激磁电感 L<sub>m</sub>、铁损电导 G<sub>c</sub>、
内外静止 316L 泵沟壁涡流支路 R<sub>w,in</sub>'/R<sub>w,out</sub>' 及运动液态钠次级支路 R<sub>f</sub>'（含端部效应修正 k<sub>end</sub>）。
方程全程不含 1/s、1/v<sub>s</sub> 或 P<sub>em</sub>/Q 除法，在堵转（v=0）、同步（s=0）、超同步制动（v&gt;v<sub>s</sub>）、
倒流（v&lt;0）及断电（V<sub>eff</sub>=0）全象限严格光滑可导，且解析满足功率守恒恒等式
P<sub>in</sub> &equiv; P<sub>Cu1</sub> + P<sub>iron</sub> + P<sub>j,wall</sub> + P<sub>j,Na</sub> + F<sub>em</sub>v。</li>
<li><b>变物性电导率实时耦合</b>：实时耦合高温液态钠电导率与 316L 不锈钢泵沟壁变物性电阻率关联式。</li>
<li><b>零流光滑水力压降与双向控制体</b>：沿程摩擦复用 <code>WeishachSmooth</code>，零流解析还原 Hagen-Poiseuille
层流斜率；泵内液钠采用单有限体积控制体（V<sub>p</sub> &gt; 0）与 <code>semiLinear</code>/<code>inStream</code> 双向焓流，
零流加热绝不出现比焓除零奇异。</li>
<li><b>默认标定基准</b>：默认标定至单台基准指标（420 &deg;C，452 m<sup>3</sup>/h = 107.4345 kg/s，
额定扬程 0.250 MPa，效率 40.44% &gt; 30%，R<sub>m,s</sub> = 0.585 &lt; 1）；支持通过 <code>nParallel</code>、<code>D_m</code>、
<code>V_nom</code>/<code>f_nom</code> 灵活配置一回路（280.6 kg/s）与二回路（308.4 kg/s，2 泵或 4 台一体化 IHX 集成泵）。</li>
</ul>
</html>"));
end ElectromagneticPump_ALIP;
