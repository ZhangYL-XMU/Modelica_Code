within SFR_Stirling.Thermal.HeatExchange.Channels;
partial model PartialIHXChannel
  "IHX 单侧流体通道统一契约（端口 portA/portB/wall[Nw] + 面剖面/体心场/端口焓流/储能/对流热导诊断量），供 IHX 以 replaceable model 在旧 pipe 与一阶迎风 pipe_upwind 间切换"
  import SI = Modelica.Units.SI;
  import Modelica.Fluid.Types.Dynamics;

  replaceable package Medium = Modelica.Media.Interfaces.PartialMedium
    "通道工作介质"
    annotation(choicesAllMatching=true);

  //========= 几何与离散 =========
  parameter Integer N(min=2) = 20 "流体端面数（体/壁段数 Nw=N-1）"
    annotation(Dialog(group="几何"));
  final parameter Integer Nw = N - 1 "控制体数量";
  parameter Integer n_pipe(min=1) = 1 "并联管数" annotation(Dialog(group="几何"));
  parameter SI.Length L_total(min=1e-6) = 2 "通道总长 [m]" annotation(Dialog(group="几何"));
  parameter SI.Length Dh(min=1e-6) = 0.0136 "单管水力直径（定义 Re/Nu 特征尺度；默认同时定义流通面积 π·Dh²/4）[m]" annotation(Dialog(group="几何"));
  parameter SI.Area A_flow_single(min=1e-12) = Modelica.Constants.pi*Dh^2/4.0
    "单管等效流通截面积 [m2]（仅迎风通道使用，默认圆管；旧 pipe 恒按 π·Dh²/4）" annotation(Dialog(group="几何"));
  parameter SI.Length P_heat_single(min=0.0) = Modelica.Constants.pi*Dh
    "单管有效换热周长 [m]（默认 π·Dh；壳侧取 π·D_out 即真实传热面）" annotation(Dialog(group="几何"));
  parameter Real CF_HeatTransfer(min=0.0) = 1.0 "传热乘子（纯物理标定乘子，几何折算由 P_heat_single 承担）" annotation(Dialog(group="传热"));
  parameter Boolean supportsFlowReversal = false "该通道是否支持双向流（Legacy 固定 false，Upwind 固定 true）" annotation(Dialog(tab="动态"));

  //========= 动态与流向 =========
  parameter Dynamics momentumDynamics = Dynamics.SteadyState "动量方程形式" annotation(Dialog(tab="动态"));
  parameter Dynamics energyDynamics_fluid = Dynamics.FixedInitial
    "流体能量方程形式（仅迎风通道使用；旧 pipe 恒为动态）" annotation(Dialog(tab="动态"));
  parameter Boolean allowFlowReversal = false
    "=true 迎风通道启用 semiLinear/inStream 双向流（仅迎风通道使用；旧 pipe 仅正向流）" annotation(Dialog(tab="动态"));

  //========= 初始化 =========
  parameter SI.Pressure p_start = 1e5 "初始压力 [Pa]" annotation(Dialog(tab="初始化"));
  parameter SI.Temperature T_start = 750 "流体均匀初温 [K]" annotation(Dialog(tab="初始化"));
  parameter SI.SpecificEnthalpy h_start =
    Medium.specificEnthalpy_pTX(p_start, T_start, Medium.reference_X)
    "流体均匀初始比焓 [J/kg]" annotation(Dialog(tab="初始化"));
  parameter Boolean useInitialProfile = false "=true 使用沿轴初始剖面 T_start_vec（仅迎风通道使用）" annotation(Dialog(tab="初始化"));
  parameter SI.SpecificEnthalpy h_start_vec[Nw] = fill(h_start, Nw) "沿流向体心初始比焓剖面 [J/kg]" annotation(Dialog(tab="初始化"));
  parameter SI.Temperature T_start_vec[Nw] = fill(T_start, Nw) "沿流向体心初始温度剖面 [K]（迎风通道以温度初始化，避免编译期焦反演）" annotation(Dialog(tab="初始化"));
  parameter SI.Temperature T_wall_start = T_start "壁面初温猜测 [K]" annotation(Dialog(tab="初始化"));
  parameter SI.MassFlowRate m_flow_start = 0.1 "单管初始质量流量 [kg/s]" annotation(Dialog(tab="初始化"));

  //========= 端口 =========
  Modelica.Fluid.Interfaces.FluidPort_a portA(redeclare package Medium = Medium) "通道入口"
    annotation(Placement(transformation(origin={-99.7774,-0.180755}, extent={{-10,-10},{10,10}})));
  Modelica.Fluid.Interfaces.FluidPort_b portB(redeclare package Medium = Medium) "通道出口"
    annotation(Placement(transformation(origin={100,0}, extent={{10,-10},{-10,10}}),
      iconTransformation(origin={100.222,-0.180755}, extent={{10,-10},{-10,10}})));
  Modelica.Fluid.Interfaces.HeatPorts_a[Nw] wall "壁热端口（Q_flow 流入流体为正，索引=沿流向第 i 段）"
    annotation(Placement(transformation(origin={0,38}, extent={{-40,-10},{40,10}})));

  //========= 契约输出：端面剖面（长度 N，face1=入口，face N=出口） =========
  SI.Temperature T_face[N] "端面温度剖面 [K]";
  SI.SpecificEnthalpy h_face[N] "端面比焓剖面 [J/kg]";

  //========= 契约输出：体心场（长度 Nw） =========
  SI.Temperature T_cell[Nw] "体心温度 [K]";
  SI.Density rho[Nw] "体心密度 [kg/m3]";
  Medium.SpecificInternalEnergy IE[Nw] "体心比内能 [J/kg]";
  SI.Volume V[Nw] "体心总容积（含 n_pipe）[m3]";
  SI.HeatFlowRate Q[Nw] "壁面流入流体热流量（含 n_pipe）[W]";
  SI.ReynoldsNumber Re[Nw] "体心雷诺数 [-]";
  SI.Velocity u[Nw] "体心流速 [m/s]";
  SI.CoefficientOfHeatTransfer gamma_conv[Nw] "体心对流传热系数 [W/(m2.K)]";
  SI.ThermalConductance UA_conv[Nw] "体心对流总热导 CF·γ·n_pipe·π·Dh·L [W/K]";

  //========= 契约输出：端口/聚合量 =========
  SI.EnthalpyFlowRate H_flow_in "portA 总焓流（流入通道为正）[W]";
  SI.EnthalpyFlowRate H_flow_out "portB 总焓流（流出通道为正）[W]";
  SI.Energy E_inv "流体内能库存 Σ rho·IE·V [J]";
  SI.HeatFlowRate Q_storage "控制方程实际计入的流体总储能率 [W]";
  SI.Temperature T_in "入口温度 [K]";
  SI.Temperature T_out "出口温度 [K]";
  Medium.SpecificHeatCapacity cp_in "入口比热 [J/(kg.K)]";
  Medium.SpecificHeatCapacity cp_out "出口比热 [J/(kg.K)]";

  annotation(Icon(coordinateSystem(extent={{-100,-100},{100,100}}, grid={2,2}), graphics={
      Rectangle(extent={{-100,38.5},{100,-38.5}}, lineColor={0,0,128}, fillColor={170,213,255},
        fillPattern=FillPattern.HorizontalCylinder),
      Text(extent={{-80,-45},{80,-75}}, lineColor={0,0,128}, textString="%name")}));
end PartialIHXChannel;
