within SFR_Stirling.Thermal.HeatExchange;
model test_IHX_Steady
  "IHX 稳态验收台：两侧入口锁流量+温度（MassFlowSource_T），出口定压（Boundary_pT）；纯 MSL 边界。默认=新口径（IAEA 316 壁材、扣中心下降管、壳侧面积折算、CF=1.0、变物性钠、N=20）；老基准回归：deductDowncomer=false、correctShellArea=false、CF_HeatTransfer=1.086、WallMaterial=Steel316L；常物性钠：Medium_shell/Medium_tube 同时 redeclare 为 ConstantPropertyLiquidSodium"
  import SI = Modelica.Units.SI;
  import Modelica.Fluid.Types.Dynamics;
  annotation(__MWORKS(version="26.1.3"),
    experiment(Algorithm=Dassl, InlineIntegrator=false, InlineStepSize=false, Interval=0.1,
      StartTime=0, StopTime=100, StoreEventValue=0, Tolerance=0.0001),
    Diagram(coordinateSystem(extent={{-100,-100},{100,100}}, grid={2,2})),
    Documentation(info="<html>
<p>稳态验收台（动态松弛到稳态，StopTime=100 s；取末端值或 t=90~100 s 均值核查）。</p>
<ul>
<li>能量闭合：<code>net_imbalance_rel</code>（稳态焓差净不平衡 (Q_shell_h−Q_tube_h)/Q_tube_h，达稳后目标 &lt;1e-6）、<code>closure_rel</code>（扣除壁/流体贮能的瞬时残差，任意时刻应≈0）、<code>couple_err_rel</code>；</li>
<li>结果量：<code>T_shell_out_C</code>、<code>T_tube_out_C</code>、<code>Q_MW</code>；</li>
<li>UA 缺口：<code>UA_eff_MW_K</code>、<code>UA_req_MW_K</code>、<code>UA_series_MW_K</code>、<code>G_wall_limit_MW_K</code>、<code>R_wall_fraction</code>、<code>L_req_est</code>；</li>
<li>ε-NTU 解析近似偏差：<code>Q_NTU_dev_rel</code>；</li>
<li>参数覆盖：N=20/40/60/150、nR=1/3、energyDynamics=SteadyState、WallMaterial、介质、counterCurrent、includeWallConduction=false（对标 HE1 无壁阻）。</li>
</ul>
</html>"));

  //========= 可替换介质 / 壁材 =========
  replaceable package Medium_shell = SFR_Stirling.Media.Sodium.Sodium
    constrainedby Modelica.Media.Interfaces.PartialMedium "壳侧介质（默认变物性钠）"
    annotation(choicesAllMatching=true);
  replaceable package Medium_tube = SFR_Stirling.Media.Sodium.Sodium
    constrainedby Modelica.Media.Interfaces.PartialMedium "管侧介质（默认变物性钠）"
    annotation(choicesAllMatching=true);
  replaceable package WallMaterial = SFR_Stirling.Thermal.Wall.Materials.Steel316_IAEA
    constrainedby SFR_Stirling.Thermal.Wall.Materials.PartialWallMaterial "壁材包"
    annotation(choicesAllMatching=true);
  replaceable model Channel = SFR_Stirling.Thermal.HeatExchange.Channels.LegacyPipeChannel
    constrainedby SFR_Stirling.Thermal.HeatExchange.Channels.PartialIHXChannel "两侧流体通道（默认旧 pipe 适配 LegacyPipeChannel；redeclare 为 UpwindPipeChannel 即一阶迎风对照）"
    annotation(choicesAllMatching=true);

  //========= 可覆盖参数 =========
  parameter Integer N(min=2) = 20 "每侧节点数";
  parameter Integer nR(min=1) = 1 "壁面径向节点数";
  parameter SI.Length L_total(min=1e-6) = 4.65 "有效换热管长（方案 A 标定 4.65 m；回归表 4 概念尺寸可设 2.0）[m]";
  parameter Boolean useFluidProfileInit = false "流体沿轴线性初温剖面初始化（仅迎风通道生效）";
  parameter Boolean deductDowncomer = true "扣除中心下降管";
  parameter Boolean correctShellArea = true "壳侧面积折算";
  parameter Real CF_HeatTransfer = 1.0 "换热标定乘子";
  parameter Boolean counterCurrent = true "逆流";
  parameter Boolean includeWallConduction = true "含壁导热热阻";
  parameter Boolean useHomotopy = false "壁面同伦初始化";
  parameter Boolean useConstantProperties = false "壁面常物性";
  parameter Dynamics energyDynamics = Dynamics.FixedInitial "壁面能量方程形式";
  parameter SI.MassFlowRate m_flow_shell = 280.6 "壳侧总质量流量 [kg/s]";
  parameter SI.MassFlowRate m_flow_tube = 308.4 "管侧总质量流量 [kg/s]";
  parameter SI.Temperature T_shell_in = 823.15 "壳侧入口温度（550℃）[K]";
  parameter SI.Temperature T_tube_in = 703.15 "管侧入口温度（430℃）[K]";
  parameter SI.Pressure p_out = 1e5 "出口压力 [Pa]";
  parameter SI.HeatFlowRate Q_design = 40e6 "设计换热量 [W]";
  final parameter SI.ThermalConductance UA_req =
    Q_design/((550 - 530 - (440 - 430))/Modelica.Math.log((550 - 530)/(440 - 430)))
    "设计点所需 UA（550→440/430→530 逆流，LMTD=14.43 K）[W/K]";

  //========= 被测 IHX =========
  SFR_Stirling.Thermal.HeatExchange.IHX ihx(
    redeclare package Medium_shell = Medium_shell,
    redeclare package Medium_tube = Medium_tube,
    redeclare package WallMaterial = WallMaterial,
    redeclare model Channel_shell = Channel,
    redeclare model Channel_tube = Channel,
    useFluidProfileInit=useFluidProfileInit,
    N=N,
    nR=nR,
    L_total=L_total,
    deductDowncomer=deductDowncomer,
    correctShellArea=correctShellArea,
    CF_HeatTransfer=CF_HeatTransfer,
    counterCurrent=counterCurrent,
    includeWallConduction=includeWallConduction,
    useHomotopy=useHomotopy,
    useConstantProperties=useConstantProperties,
    energyDynamics=energyDynamics,
    m_flow_shell_design=m_flow_shell,
    m_flow_tube_design=m_flow_tube,
    T_shell_in_start=T_shell_in,
    T_tube_in_start=T_tube_in,
    p_start=p_out)
    "被测 IHX"
    annotation(Placement(transformation(extent={{-12,-11},{12,11}})));

  //========= 边界 =========
  Modelica.Fluid.Sources.MassFlowSource_T src_shell(
    nPorts=1,
    redeclare package Medium = Medium_shell,
    m_flow=m_flow_shell,
    T=T_shell_in)
    "壳侧入口：锁流量+温度"
    annotation(Placement(transformation(origin={-58,-6.82199}, extent={{-10,-10},{10,10}})));
  Modelica.Fluid.Sources.MassFlowSource_T src_tube(
    nPorts=1,
    redeclare package Medium = Medium_tube,
    m_flow=m_flow_tube,
    T=T_tube_in)
    "管侧入口：锁流量+温度"
    annotation(Placement(transformation(origin={34,36}, extent={{10,-10},{-10,10}})));
  Modelica.Fluid.Sources.Boundary_pT snk_shell(
    nPorts=1,
    redeclare package Medium = Medium_shell,
    p=p_out,
    T=T_shell_in - 100)
    "壳侧出口：定压"
    annotation(Placement(transformation(origin={52,-6.82199}, extent={{10,-10},{-10,10}})));
  Modelica.Fluid.Sources.Boundary_pT snk_tube(
    nPorts=1,
    redeclare package Medium = Medium_tube,
    p=p_out,
    T=T_tube_in + 100)
    "管侧出口：定压"
    annotation(Placement(transformation(origin={-44,40}, extent={{-10,-10},{10,10}})));

  //========= 验收量（便于 GetVarValueAt 直取） =========
  Real T_shell_out_C "壳侧出口温度 [degC]";
  Real T_tube_out_C "管侧出口温度 [degC]";
  Real Q_MW "两侧焓差功率均值 [MW]";
  Real closure_rel "焓差法瞬时闭合残差（扣除壁/流体贮能）[-]";
  Real net_imbalance_rel "稳态焓差净不平衡 (Q_shell_h−Q_tube_h)/Q_tube_h [-]（仅达稳态后有效，目标<1e-6）";
  Boolean lmtd_valid "LMTD 端差有效（无温度交叉）";
  Real couple_err_rel "壳侧 pipe–壁耦合相对残差 [-]";
  Real UA_eff_MW_K "有效 UA [MW/K]";
  Real UA_series_MW_K "串联热导和 UA_series [MW/K]";
  Real UA_req_MW_K "设计点所需 UA [MW/K]";
  Real G_wall_limit_MW_K "壁导热上限 [MW/K]";
  Real R_wall_fraction "壁热阻占比 [-]";
  Real UA_ratio "UA_eff/UA_req [-]";
  Real L_req_est "达到设计 UA 所需有效管长估算（UA∝L）[m]";
  Real Q_NTU_dev_rel "实测相对 ε-NTU 预测偏差 [-]";
  Real T_wall_avg_C "壁面平均温度 [degC]";

equation
  connect(src_shell.ports[1], ihx.shell_in)
    annotation(Line(points={{-48,-6.82199},{-12.24,-6.82199}}, color={0,127,255}));
  connect(ihx.shell_out, snk_shell.ports[1])
    annotation(Line(points={{12.24,-6.82199},{42,-6.82199}}, color={0,127,255}));
  connect(src_tube.ports[1], ihx.tube_in)
    annotation(Line(points={{24,36},{21,36},{21,6.59801},{12.24,6.59801}}, color={0,127,255}));
  connect(ihx.tube_out, snk_tube.ports[1])
    annotation(Line(points={{-12.24,6.59801},{-15.44,6.59801},{-15.44,40},{-34,40}}, color={0,127,255}));

  T_shell_out_C = ihx.T_shell_out - 273.15;
  T_tube_out_C = ihx.T_tube_out - 273.15;
  Q_MW = 0.5*(ihx.Q_shell_h + ihx.Q_tube_h)/1e6;
  closure_rel = ihx.Q_closure_rel;
  net_imbalance_rel = ihx.Q_net_rel;
  lmtd_valid = ihx.lmtd_valid;
  couple_err_rel = ihx.Q_couple_err/max(abs(ihx.Q_shell_h), 1);
  UA_eff_MW_K = ihx.UA_eff/1e6;
  UA_series_MW_K = ihx.UA_series/1e6;
  UA_req_MW_K = UA_req/1e6;
  G_wall_limit_MW_K = ihx.G_wall_limit/1e6;
  R_wall_fraction = ihx.R_wall_fraction;
  UA_ratio = ihx.UA_eff/UA_req;
  L_req_est = ihx.L_total*UA_req/max(ihx.UA_eff, 1);
  Q_NTU_dev_rel = ihx.Q_NTU_dev_rel;
  T_wall_avg_C = ihx.T_wall_avg - 273.15;
end test_IHX_Steady;
