within SFR_Stirling.Nuclear;
model CoreSubchannel
  "5通道堆芯模型"
  import SI = Modelica.Units.SI;
  import Modelica.Fluid.Types.Dynamics;

  //===========================================================================
  // 冻结公开契约参数
  //===========================================================================
  replaceable package Medium = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA 
    constrainedby Modelica.Media.Interfaces.PartialMedium
    "液态钠介质" 
    annotation(choicesAllMatching = true, Dialog(tab = "介质"));

  parameter SI.MassFlowRate m_flow_nom(min = 1e-3) = 280.6
    "堆芯额定总质量流量 [kg/s]" 
    annotation(Dialog(tab = "配流与反馈", group = "流量与旁流"));
  parameter Real bypassFraction(min = 0.001, max = 0.5) = 0.08
    "额定非活性区（控制棒+钢反射层）旁流目标份额（用于初值估计与诊断参考）[-]" 
    annotation(Dialog(tab = "配流与反馈", group = "流量与旁流"));
  parameter Real K_orifice[4](each min = 0.0) = {9.08, 9.36, 15.96, 2.00}
    "4 燃料区入口二次律节流孔板阻力系数（1=内31, 2=中48, 3=圈7:36, 4=圈8热通道:24）[-]" 
    annotation(Dialog(tab = "配流与反馈", group = "节流孔板"));
  parameter Real K_bypass(min = 0.0) = 5124.87
    "第 5 旁流通道入口二次律节流孔板阻力系数（含 2.55 m 变密度浮升力差精标至额定 8.00% 旁流）[-]" 
    annotation(Dialog(tab = "配流与反馈", group = "节流孔板"));
  parameter Real feedbackWeights[4] = {0.2237, 0.3439, 0.2221, 0.2103}
    "4 燃料区反应性反馈价值加权系数（和必须等于 1）[-]" 
    annotation(Dialog(tab = "配流与反馈", group = "反馈权重"));

  parameter SI.Temperature T_in_start = 715.48
    "堆芯入口初始温度（442.33 ℃）[K]" 
    annotation(Dialog(tab = "初始化", group = "初值"));
  parameter SI.Temperature T_out_start = 828.22
    "堆芯混合出口初始参考温度（555.07 ℃）[K]" 
    annotation(Dialog(tab = "初始化", group = "初值"));
  parameter SI.Pressure p_start = 1.0e5
    "堆芯初始压力猜测值 [Pa]" 
    annotation(Dialog(tab = "初始化", group = "初值"));
  parameter SI.Power Q_init_total(min = 0.0) = 40.0e6
    "初始化用全堆芯额定热功率（>0 启用各通道燃料棒解析抛物线径向初温）[W]" 
    annotation(Dialog(tab = "初始化", group = "初值"));

  // 派生初值（燃料通道等温升出口近似值、各通道单盒流量初猜与零流兜底参考比焓）
  final parameter SI.Temperature T_fuel_out_start =
    T_in_start + (T_out_start - T_in_start) / (1.0 - bypassFraction)
    "燃料通道初始出口温度估计值 [K]";
  final parameter SI.MassFlowRate m_fuel_nom = m_flow_nom * (1.0 - bypassFraction)
    "燃料区额定总流量估计值 [kg/s]";
  final parameter SI.SpecificEnthalpy h_in_ref =
    Medium.specificEnthalpy_pTX(p_start, T_in_start, Medium.reference_X)
    "零流平滑兜底入口参考比焓 [J/kg]";
  final parameter SI.SpecificEnthalpy h_out_ref =
    Medium.specificEnthalpy_pTX(p_start, T_out_start, Medium.reference_X)
    "零流平滑兜底出口参考比焓 [J/kg]";

  //===========================================================================
  // 冻结公开流体与信号端口
  //===========================================================================
  Modelica.Fluid.Interfaces.FluidPorts_a ports_a[5](redeclare each package Medium = Medium)
    "5 通道底部入口流体端口矢量（1=内31, 2=中48, 3=圈7:36, 4=圈8热通道:24, 5=钢反射旁流）" 
    annotation(Placement(transformation(origin={2,-178.25},
extent={{-10.25,-38},{10.25,38}},
rotation=90),
iconTransformation(origin={6,-107},
extent={{-14,-58},{14,58}},
rotation=-90)));

  Modelica.Fluid.Interfaces.FluidPorts_b ports_b[5](redeclare each package Medium = Medium)
    "5 通道顶部出口流体端口矢量（1=内31, 2=中48, 3=圈7:36, 4=圈8热通道:24, 5=钢反射旁流）" 
    annotation(Placement(transformation(origin={0,171.5},
extent={{-15.5,-53},{15.5,53}},
rotation=-90),
iconTransformation(origin={-3.55271e-15,106.5},
extent={{-13.5,-53},{13.5,53}},
rotation=-90)));

  Modelica.Blocks.Interfaces.RealInput Q_ch[4](each unit = "W")
    "4 燃料通道裂变热功率输入矢量 [W]" 
    annotation(Placement(
      transformation(origin = {-170, 0}, extent = {{-15, -15}, {15, 15}}),
      iconTransformation(origin = {-110, 0}, extent = {{-15, -15}, {15, 15}})));

  Modelica.Blocks.Interfaces.RealOutput T_fuel_eff(unit = "K")
    "堆芯价值加权有效燃料温度 [K]" 
    annotation(Placement(
      transformation(origin = {175, 125}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, 91}, extent = {{-6, -6}, {6, 6}})));

  Modelica.Blocks.Interfaces.RealOutput T_clad_eff(unit = "K")
    "堆芯价值加权有效包壳温度 [K]" 
    annotation(Placement(
      transformation(origin = {175, 100}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, 77}, extent = {{-6, -6}, {6, 6}})));

  Modelica.Blocks.Interfaces.RealOutput T_cool_eff(unit = "K")
    "堆芯价值加权有效冷却剂温度 [K]" 
    annotation(Placement(
      transformation(origin = {175, 75}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, 63}, extent = {{-6, -6}, {6, 6}})));

  Modelica.Blocks.Interfaces.RealOutput T_fuel_max(unit = "K")
    "全堆芯燃料中心最高温度 [K]" 
    annotation(Placement(
      transformation(origin = {175, 50}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, 49}, extent = {{-6, -6}, {6, 6}})));

  Modelica.Blocks.Interfaces.RealOutput T_clad_out_max(unit = "K")
    "全堆芯包壳外表面最高温度 [K]" 
    annotation(Placement(
      transformation(origin = {175, 30}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, 35}, extent = {{-6, -6}, {6, 6}})));

  Modelica.Blocks.Interfaces.RealOutput T_core_in_mix(unit = "K")
    "5 通道方向一致双向流比焓加权混合入口温度 [K]" 
    annotation(Placement(
      transformation(origin = {175, 10}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, 21}, extent = {{-6, -6}, {6, 6}})));

  Modelica.Blocks.Interfaces.RealOutput T_core_out_mix(unit = "K")
    "5 通道方向一致双向流比焓加权混合出口温度 [K]" 
    annotation(Placement(
      transformation(origin = {175, -10}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, 7}, extent = {{-6, -6}, {6, 6}})));

  Modelica.Blocks.Interfaces.RealOutput m_flow_ch[5](each unit = "kg/s")
    "5 通道各自质量流量输出矢量 [kg/s]" 
    annotation(Placement(
      transformation(origin = {175, -30}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, -7}, extent = {{-6, -6}, {6, 6}})));

  Modelica.Blocks.Interfaces.RealOutput T_ch_out[5](each unit = "K")
    "5 通道各自出口温度输出矢量 [K]" 
    annotation(Placement(
      transformation(origin = {175, -50}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, -21}, extent = {{-6, -6}, {6, 6}})));

  Modelica.Blocks.Interfaces.RealOutput dp_core(unit = "Pa")
    "堆芯代表总压降（热通道 p_a - p_b，保持向后兼容）[Pa]" 
    annotation(Placement(
      transformation(origin = {175, -70}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, -35}, extent = {{-6, -6}, {6, 6}})));

  Modelica.Blocks.Interfaces.RealOutput dp_ch[5](each unit = "Pa")
    "5 通道各自总压降 p_a - p_b（含入口节流、沿程摩阻与重力静压）[Pa]" 
    annotation(Placement(
      transformation(origin = {175, -90}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, -49}, extent = {{-6, -6}, {6, 6}})));

  Modelica.Blocks.Interfaces.RealOutput m_flow_pos[5](each unit = "kg/s")
    "5 通道正向质量流量分量 max(m_flow_ch, 0) [kg/s]" 
    annotation(Placement(
      transformation(origin = {175, -110}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, -63}, extent = {{-6, -6}, {6, 6}})));

  Modelica.Blocks.Interfaces.RealOutput m_flow_neg[5](each unit = "kg/s")
    "5 通道反向质量流量分量 max(-m_flow_ch, 0) [kg/s]" 
    annotation(Placement(
      transformation(origin = {175, -130}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, -77}, extent = {{-6, -6}, {6, 6}})));

  Modelica.Blocks.Interfaces.RealOutput n_rev_ch
    "发生倒流（m_flow_ch < -1e-4 kg/s）的通道计数 [-]" 
    annotation(Placement(
      transformation(origin = {175, -150}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, -91}, extent = {{-6, -6}, {6, 6}})));

  // 辅助诊断输出
  SI.MassFlowRate m_flow_total "5 通道总质量流量之和 [kg/s]";
  Real bypass_ratio_actual "实时非活性旁流占比 m_flow_ch[5] / m_flow_total [-]";

  //===========================================================================
  // 5 通道并行子组件 + 3 组价值加权反馈合成器
  //===========================================================================
  SFR_Stirling.Nuclear.CoreChannel ch1_inner(
    redeclare package Medium = Medium,
    n_assy = 31,
    K_orifice = K_orifice[1],
    importanceWeight = feedbackWeights[1],
    Q_init = 0.2237 * Q_init_total,
    p_start = p_start,
    T_in_start = T_in_start,
    T_out_start = T_fuel_out_start,
    m_flow_start = m_fuel_nom * 0.2237 / 31.0)
    "第 1 通道：内区燃料（第 1–4 圈，31 组）" 
    annotation(Placement(transformation(origin = {-110, 0}, extent = {{-18, -36}, {18, 36}})));

  SFR_Stirling.Nuclear.CoreChannel ch2_middle(
    redeclare package Medium = Medium,
    n_assy = 48,
    K_orifice = K_orifice[2],
    importanceWeight = feedbackWeights[2],
    Q_init = 0.3452 * Q_init_total,
    p_start = p_start,
    T_in_start = T_in_start,
    T_out_start = T_fuel_out_start,
    m_flow_start = m_fuel_nom * 0.3452 / 48.0)
    "第 2 通道：中区燃料（第 5–6 圈，48 组）" 
    annotation(Placement(transformation(origin = {-55, 0}, extent = {{-18, -36}, {18, 36}})));

  SFR_Stirling.Nuclear.CoreChannel ch3_outer7(
    redeclare package Medium = Medium,
    n_assy = 36,
    K_orifice = K_orifice[3],
    importanceWeight = feedbackWeights[3],
    Q_init = 0.2402 * Q_init_total,
    p_start = p_start,
    T_in_start = T_in_start,
    T_out_start = T_fuel_out_start,
    m_flow_start = m_fuel_nom * 0.2402 / 36.0)
    "第 3 通道：外区第 7 圈燃料（36 组）" 
    annotation(Placement(transformation(origin = {0, 0}, extent = {{-18, -36}, {18, 36}})));

  SFR_Stirling.Nuclear.CoreChannel ch4_ring8(
    redeclare package Medium = Medium,
    n_assy = 24,
    K_orifice = K_orifice[4],
    importanceWeight = feedbackWeights[4],
    Q_init = 0.1909 * Q_init_total,
    p_start = p_start,
    T_in_start = T_in_start,
    T_out_start = T_fuel_out_start,
    m_flow_start = m_fuel_nom * 0.1909 / 24.0)
    "第 4 通道：最外第 8 圈峰值热通道（24 组）" 
    annotation(Placement(transformation(origin = {55, 0}, extent = {{-18, -36}, {18, 36}})));

  SFR_Stirling.Fluid.Vessels.OrificeQuadratic ch5_bypass_orifice(
    redeclare package Medium = Medium,
    K = K_bypass,
    A_ref = 10.0537e-4,
    n_parallel = 132)
    "第 5 通道（14 控制棒 + 118 钢反射层）入口节流孔板" 
    annotation(Placement(transformation(origin = {110, -40}, extent = {{-12, -12}, {12, 12}}, rotation = 90)));

  SFR_Stirling.Fluid.Pipes.pipe_upwind ch5_bypass_pipe(
    redeclare package Medium = Medium,
    N = 2,
    n_pipe = 132,
    L_total = 2.55,
    Dh = 0.015,
    height_ab = -2.55,
    wallHeatTransfer = false,
    momentumDynamics = Dynamics.SteadyState,
    initFromEnthalpy = false,
    p_start = p_start,
    T_start = T_in_start,
    m_flow_start = m_flow_nom * bypassFraction / 132.0)
    "第 5 通道：非活性钢反射层与控制棒绝热旁流管道（总高 2.55 m）" 
    annotation(Placement(transformation(origin = {110, 16}, extent = {{-16, -16}, {16, 16}}, rotation = 90)));

  SFR_Stirling.Nuclear.CoreFeedbackWeights wFuel(
    n = 4,
    w = feedbackWeights)
    "燃料温度反应性反馈价值加权合成器" 
    annotation(Placement(transformation(origin = {110, 125}, extent = {{-14, -10}, {14, 10}})));

  SFR_Stirling.Nuclear.CoreFeedbackWeights wClad(
    n = 4,
    w = feedbackWeights)
    "燃料包壳温度反应性反馈价值加权合成器" 
    annotation(Placement(transformation(origin = {110, 100}, extent = {{-14, -10}, {14, 10}})));

  SFR_Stirling.Nuclear.CoreFeedbackWeights wCool(
    n = 4,
    w = feedbackWeights)
    "冷却剂温度反应性反馈价值加权合成器" 
    annotation(Placement(transformation(origin = {110, 75}, extent = {{-14, -10}, {14, 10}})));

protected
  constant SI.MassFlowRate eps_m = 1.0e-6 "双向混温防除零小流量平滑阈值 [kg/s]";
  constant SI.MassFlowRate m_rev_eps = 1.0e-4 "倒流通道计数判定阈值 [kg/s]";
  SI.MassFlowRate m_flow_abs[5] "各通道绝对质量流量 |m_flow_ch| [kg/s]";
  SI.MassFlowRate m_flow_abs_sum "5 通道绝对质量流量总和 [kg/s]";
  SI.SpecificEnthalpy h_ch_in[5](each stateSelect = StateSelect.never) "各通道底部端面实际流比焓 [J/kg]";
  SI.SpecificEnthalpy h_ch_out[5](each stateSelect = StateSelect.never) "各通道顶部端面实际流比焓 [J/kg]";
  SI.SpecificEnthalpy h_ch_up[5](each stateSelect = StateSelect.never) "各通道方向一致上游（进流）比焓 [J/kg]";
  SI.SpecificEnthalpy h_ch_down[5](each stateSelect = StateSelect.never) "各通道方向一致下游（出流）比焓 [J/kg]";
  SI.SpecificEnthalpy h_core_in_mix(stateSelect = StateSelect.never) "5 通道方向一致双向流混合入口比焓 [J/kg]";
  SI.SpecificEnthalpy h_core_out_mix(stateSelect = StateSelect.never) "5 通道方向一致双向流混合出口比焓 [J/kg]";
  Real rev_flag[5] "各通道倒流判定标志（1.0=倒流，0.0=非倒流）[-]";

equation
  // 1. 5 通道底部入口与顶部出口流体显式连接
  connect(ports_a[1], ch1_inner.port_a) 
    annotation(Line(origin={0,0},
points={{2,-178.25},{-110,-178.25},{-110,-36}},
color={0,127,255}));
  connect(ports_a[2], ch2_middle.port_a) 
    annotation(Line(origin={0,0},
points={{2,-178.25},{-55,-178.25},{-55,-36}},
color={0,127,255}));
  connect(ports_a[3], ch3_outer7.port_a) 
    annotation(Line(origin={0,0},
points={{2,-178.25},{2,-41.6},{0,-41.6},{0,-36}},
color={0,127,255}));
  connect(ports_a[4], ch4_ring8.port_a) 
    annotation(Line(origin={0,0},
points={{2,-178.25},{55,-178.25},{55,-36}},
color={0,127,255}));
  connect(ports_a[5], ch5_bypass_orifice.port_a) 
    annotation(Line(origin={0,0},
points={{2,-178.25},{110,-178.25},{110,-52}},
color={0,127,255}));
  connect(ch5_bypass_orifice.port_b, ch5_bypass_pipe.portA) 
    annotation(Line(points = {{110, -28}, {110, 0}}, color = {0, 127, 255}));

  connect(ch1_inner.port_b, ports_b[1]) 
    annotation(Line(origin={0,0},
points={{-110,36},{-110,171.5},{0,171.5}},
color={0,127,255}));
  connect(ch2_middle.port_b, ports_b[2]) 
    annotation(Line(origin={0,0},
points={{-55,36},{-55,171.5},{0,171.5}},
color={0,127,255}));
  connect(ch3_outer7.port_b, ports_b[3]) 
    annotation(Line(origin={0,0},
points={{0,36},{0,171.5}},
color={0,127,255}));
  connect(ch4_ring8.port_b, ports_b[4]) 
    annotation(Line(origin={0,0},
points={{55,36},{55,171.5},{0,171.5}},
color={0,127,255}));
  connect(ch5_bypass_pipe.portB, ports_b[5]) 
    annotation(Line(origin={0,0},
points={{110.029,32.03552},{110.029,63},{0,63},{0,171.5}},
color={0,127,255}));

  // 2. 4 燃料区核热功率输入显式连接
  connect(Q_ch[1], ch1_inner.Q_channel) 
    annotation(Line(points = {{-170, 0}, {-130, 0}}, color = {0, 0, 127}));
  connect(Q_ch[2], ch2_middle.Q_channel) 
    annotation(Line(points = {{-170, 0}, {-140, 0}, {-140, -68}, {-80, -68}, {-80, 0}, {-75, 0}}, color = {0, 0, 127}));
  connect(Q_ch[3], ch3_outer7.Q_channel) 
    annotation(Line(points = {{-170, 0}, {-145, 0}, {-145, -78}, {-25, -78}, {-25, 0}, {-20, 0}}, color = {0, 0, 127}));
  connect(Q_ch[4], ch4_ring8.Q_channel) 
    annotation(Line(points = {{-170, 0}, {-150, 0}, {-150, -88}, {30, -88}, {30, 0}, {35, 0}}, color = {0, 0, 127}));

  // 3. 燃料、包壳与冷却剂有效温度价值加权反馈显式连接
  connect(ch1_inner.T_fuel_avg, wFuel.u[1]) 
    annotation(Line(points = {{-90.2, 22.7}, {-90.2, 125}, {94.6, 125}}, color = {0, 0, 127}));
  connect(ch2_middle.T_fuel_avg, wFuel.u[2]) 
    annotation(Line(points = {{-35.2, 22.7}, {-35.2, 125}, {94.6, 125}}, color = {0, 0, 127}));
  connect(ch3_outer7.T_fuel_avg, wFuel.u[3]) 
    annotation(Line(points = {{19.8, 22.7}, {19.8, 125}, {94.6, 125}}, color = {0, 0, 127}));
  connect(ch4_ring8.T_fuel_avg, wFuel.u[4]) 
    annotation(Line(points = {{74.8, 22.7}, {74.8, 125}, {94.6, 125}}, color = {0, 0, 127}));
  connect(wFuel.y, T_fuel_eff) 
    annotation(Line(points = {{125.4, 125}, {175, 125}}, color = {0, 0, 127}));

  connect(ch1_inner.T_clad_avg, wClad.u[1]) 
    annotation(Line(points = {{-90.2, 7.6}, {-84, 7.6}, {-84, 100}, {94.6, 100}}, color = {0, 0, 127}));
  connect(ch2_middle.T_clad_avg, wClad.u[2]) 
    annotation(Line(points = {{-35.2, 7.6}, {-29, 7.6}, {-29, 100}, {94.6, 100}}, color = {0, 0, 127}));
  connect(ch3_outer7.T_clad_avg, wClad.u[3]) 
    annotation(Line(points = {{19.8, 7.6}, {26, 7.6}, {26, 100}, {94.6, 100}}, color = {0, 0, 127}));
  connect(ch4_ring8.T_clad_avg, wClad.u[4]) 
    annotation(Line(points = {{74.8, 7.6}, {81, 7.6}, {81, 100}, {94.6, 100}}, color = {0, 0, 127}));
  connect(wClad.y, T_clad_eff) 
    annotation(Line(points = {{125.4, 100}, {175, 100}}, color = {0, 0, 127}));

  connect(ch1_inner.T_cool_avg, wCool.u[1]) 
    annotation(Line(points = {{-90.2, 30.2}, {-90.2, 75}, {94.6, 75}}, color = {0, 0, 127}));
  connect(ch2_middle.T_cool_avg, wCool.u[2]) 
    annotation(Line(points = {{-35.2, 30.2}, {-35.2, 75}, {94.6, 75}}, color = {0, 0, 127}));
  connect(ch3_outer7.T_cool_avg, wCool.u[3]) 
    annotation(Line(points = {{19.8, 30.2}, {19.8, 75}, {94.6, 75}}, color = {0, 0, 127}));
  connect(ch4_ring8.T_cool_avg, wCool.u[4]) 
    annotation(Line(points = {{74.8, 30.2}, {74.8, 75}, {94.6, 75}}, color = {0, 0, 127}));
  connect(wCool.y, T_cool_eff) 
    annotation(Line(points = {{125.4, 75}, {175, 75}}, color = {0, 0, 127}));

  // 4. 5 通道流量、温度、压降、包络峰值与方向一致双向流混合进/出口温度汇总
  m_flow_ch[1] = ch1_inner.m_flow_out;
  m_flow_ch[2] = ch2_middle.m_flow_out;
  m_flow_ch[3] = ch3_outer7.m_flow_out;
  m_flow_ch[4] = ch4_ring8.m_flow_out;
  m_flow_ch[5] = ports_a[5].m_flow;
  m_flow_total = sum(m_flow_ch);
  bypass_ratio_actual = m_flow_ch[5] / noEvent(max(abs(m_flow_total), 1e-6));

  T_ch_out[1] = ch1_inner.T_out;
  T_ch_out[2] = ch2_middle.T_out;
  T_ch_out[3] = ch3_outer7.T_out;
  T_ch_out[4] = ch4_ring8.T_out;
  T_ch_out[5] = ch5_bypass_pipe.T_out;

  h_ch_in[1] = ch1_inner.h_in;
  h_ch_in[2] = ch2_middle.h_in;
  h_ch_in[3] = ch3_outer7.h_in;
  h_ch_in[4] = ch4_ring8.h_in;
  h_ch_in[5] = ch5_bypass_pipe.h_in;

  h_ch_out[1] = ch1_inner.h_out;
  h_ch_out[2] = ch2_middle.h_out;
  h_ch_out[3] = ch3_outer7.h_out;
  h_ch_out[4] = ch4_ring8.h_out;
  h_ch_out[5] = ch5_bypass_pipe.h_out;

  for i in 1:5 loop
    m_flow_pos[i] = noEvent(max(m_flow_ch[i], 0.0));
    m_flow_neg[i] = noEvent(max(-m_flow_ch[i], 0.0));
    m_flow_abs[i] = m_flow_pos[i] + m_flow_neg[i];
    h_ch_up[i] = (m_flow_pos[i] * h_ch_in[i] + m_flow_neg[i] * h_ch_out[i] + eps_m * h_in_ref)
      / (m_flow_abs[i] + eps_m);
    h_ch_down[i] = (m_flow_pos[i] * h_ch_out[i] + m_flow_neg[i] * h_ch_in[i] + eps_m * h_out_ref)
      / (m_flow_abs[i] + eps_m);
    rev_flag[i] = noEvent(if m_flow_ch[i] < -m_rev_eps then 1.0 else 0.0);
  end for;
  m_flow_abs_sum = sum(m_flow_abs);
  n_rev_ch = sum(rev_flag);

  h_core_in_mix = (sum(m_flow_abs[i] * h_ch_up[i] for i in 1:5) + eps_m * h_in_ref)
    / (m_flow_abs_sum + eps_m);
  h_core_out_mix = (sum(m_flow_abs[i] * h_ch_down[i] for i in 1:5) + eps_m * h_out_ref)
    / (m_flow_abs_sum + eps_m);
  T_core_in_mix = Medium.temperature(Medium.setState_phX(Medium.p_default, h_core_in_mix, Medium.X_default));
  T_core_out_mix = Medium.temperature(Medium.setState_phX(Medium.p_default, h_core_out_mix, Medium.X_default));

  T_fuel_max = noEvent(max(max(ch1_inner.T_fuel_max, ch2_middle.T_fuel_max),
                           max(ch3_outer7.T_fuel_max, ch4_ring8.T_fuel_max)));
  T_clad_out_max = noEvent(max(max(ch1_inner.T_clad_out_max, ch2_middle.T_clad_out_max),
                               max(ch3_outer7.T_clad_out_max, ch4_ring8.T_clad_out_max)));

  dp_ch[1] = ch1_inner.dp_total;
  dp_ch[2] = ch2_middle.dp_total;
  dp_ch[3] = ch3_outer7.dp_total;
  dp_ch[4] = ch4_ring8.dp_total;
  dp_ch[5] = ports_a[5].p - ports_b[5].p;
  dp_core = ch4_ring8.dp_total;

  annotation(
    __MWORKS(version = "26.6.0"),
    defaultComponentName = "core",
    Diagram(coordinateSystem(preserveAspectRatio = false, extent = {{-190, -180}, {210, 180}})),
    Icon(
      coordinateSystem(preserveAspectRatio = false, extent = {{-100, -100}, {100, 100}}),
      graphics = {
        Rectangle(
          extent = {{-92, 92}, {92, -92}},
          lineColor = {20, 50, 120},
          lineThickness = 1.0,
          fillColor = {246, 250, 255},
          fillPattern = FillPattern.Solid),
        Rectangle(
          extent = {{-70, 55}, {-48, -55}},
          lineColor = {150, 40, 10},
          fillColor = {235, 130, 60},
          fillPattern = FillPattern.Solid),
        Rectangle(
          extent = {{-40, 55}, {-18, -55}},
          lineColor = {150, 40, 10},
          fillColor = {235, 130, 60},
          fillPattern = FillPattern.Solid),
        Rectangle(
          extent = {{-10, 55}, {12, -55}},
          lineColor = {150, 40, 10},
          fillColor = {235, 130, 60},
          fillPattern = FillPattern.Solid),
        Rectangle(
          extent = {{20, 55}, {42, -55}},
          lineColor = {180, 20, 10},
          fillColor = {230, 80, 40},
          fillPattern = FillPattern.Solid),
        Rectangle(
          extent = {{50, 55}, {70, -55}},
          lineColor = {60, 110, 180},
          fillColor = {150, 205, 250},
          fillPattern = FillPattern.Solid),
        Text(
          extent = {{-88, 86}, {88, 62}},
          lineColor = {20, 50, 120},
          textString = "5-Ch SFR Core"),
        Text(
          extent = {{-88, -62}, {88, -86}},
          lineColor = {0, 0, 128},
          textString = "%name")}),
    Documentation(info = "<html>
<h4>模型功能</h4>
<p>5 通道钠冷快堆堆芯多物理子系统，集成 4 条燃料区通道（内区 31 组、中区 48 组、外区第 7 圈 36 组、最外第 8 圈峰值热通道 24 组）与
第 5 条非活性钢反射层及控制棒绝热旁流通道，内置 3 组价值加权反馈合成器（燃料、包壳、冷却剂）及方向一致双向流混温与倒流诊断，全量采用显式流体与信号端口连接。</p>
</html>"));
end CoreSubchannel;