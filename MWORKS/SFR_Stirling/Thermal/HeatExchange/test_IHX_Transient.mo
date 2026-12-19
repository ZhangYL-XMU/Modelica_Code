within SFR_Stirling.Thermal.HeatExchange;
model test_IHX_Transient
  "IHX 瞬态验收台：t<t_step 稳态平台（松弛），t=t_step 起对流量/入口温度施加阶跃（t_ramp 极短斜坡）或一次侧流量指数衰减；含积分能量闭合；纯 MSL 边界。默认新口径+变物性钠"
  import SI = Modelica.Units.SI;
  import Modelica.Fluid.Types.Dynamics;
  annotation(__MWORKS(version="26.1.3"),
    experiment(Algorithm=Dassl, InlineIntegrator=false, InlineStepSize=false, Interval=0.1,
      StartTime=0, StopTime=420, StoreEventValue=0, Tolerance=0.0001),
    Diagram(coordinateSystem(extent={{-100,-100},{100,100}}, grid={2,2})),
    Documentation(info="<html>
<p>瞬态验收台。前 t_step=120 s 为稳态平台（自均匀初值松弛），之后施加扰动：</p>
<ul>
<li>流量阶跃：<code>dm_shell_frac</code>、<code>dm_tube_frac</code>（相对额定的分数，如 -0.05）；</li>
<li>入口温度阶跃：<code>dT_shell_in</code>、<code>dT_tube_in</code>（K，如 -39.4、-29.2）；</li>
<li>一次侧流量指数衰减：<code>shellFlowDecay=true</code>，<code>tau_decay</code>=15 s，下限 <code>flowFloor</code>=1%（pipe 仅支持正向流，禁止过零）；</li>
<li>慢斜坡准稳态对比：令 <code>t_ramp</code>=1000 并设 StopTime 覆盖；</li>
<li>积分能量闭合：<code>closure_rel_int</code> = [∫(Q_shell_h−Q_tube_h)dt − ∫Q_fluid_storage dt − ∫Q_wall_storage dt]/∫Q_tube_h dt，目标 &lt;1e-3（Tolerance=1e-4）。</li>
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
  parameter Dynamics energyDynamics_fluid = Dynamics.FixedInitial "流体通道能量方程形式（仅 UpwindPipeChannel 生效）";
  parameter SI.MassFlowRate m_flow_shell = 280.6 "壳侧额定总质量流量 [kg/s]";
  parameter SI.MassFlowRate m_flow_tube = 308.4 "管侧额定总质量流量 [kg/s]";
  parameter SI.Temperature T_shell_in = 823.15 "壳侧额定入口温度（550℃）[K]";
  parameter SI.Temperature T_tube_in = 703.15 "管侧额定入口温度（430℃）[K]";
  parameter SI.Pressure p_out = 1e5 "出口压力 [Pa]";

  //========= 激励参数 =========
  parameter SI.Time t_step = 120 "扰动起始时间 [s]（此前为稳态平台）";
  parameter SI.Time t_ramp = 0.1 "扰动斜坡时长 [s]（0.1=近似阶跃且保持连续；1000=慢斜坡）";
  parameter Real dm_shell_frac = 0 "壳侧流量阶跃分数（-0.05=−5%）";
  parameter Real dm_tube_frac = 0 "管侧流量阶跃分数";
  parameter SI.TemperatureDifference dT_shell_in = 0 "壳侧入口温度阶跃 [K]";
  parameter SI.TemperatureDifference dT_tube_in = 0 "管侧入口温度阶跃 [K]";
  parameter Boolean shellFlowDecay = false "壳侧流量按指数衰减（覆盖流量阶跃）";
  parameter SI.Time tau_decay = 15 "指数衰减时间常数 [s]";
  parameter Real flowFloor = 0.01 "衰减流量下限分数（禁止过零）";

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
    energyDynamics_fluid=energyDynamics_fluid,
    m_flow_shell_design=m_flow_shell,
    m_flow_tube_design=m_flow_tube,
    T_shell_in_start=T_shell_in,
    T_tube_in_start=T_tube_in,
    p_start=p_out)
    "被测 IHX"
    annotation(Placement(transformation(extent={{-12,-11},{12,11}})));

  //========= 边界（入口由激励驱动） =========
  Modelica.Fluid.Sources.MassFlowSource_T src_shell(
    nPorts=1,
    redeclare package Medium = Medium_shell,
    use_m_flow_in=true,
    use_T_in=true,
    m_flow=m_flow_shell,
    T=T_shell_in)
    "壳侧入口"
    annotation(Placement(transformation(origin={-58,-6.82199}, extent={{-10,-10},{10,10}})));
  Modelica.Fluid.Sources.MassFlowSource_T src_tube(
    nPorts=1,
    redeclare package Medium = Medium_tube,
    use_m_flow_in=true,
    use_T_in=true,
    m_flow=m_flow_tube,
    T=T_tube_in)
    "管侧入口"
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

  Modelica.Blocks.Sources.RealExpression m_shell_cmd(y=
    m_flow_shell*(if shellFlowDecay then max(flowFloor, exp(-max(time - t_step, 0)/tau_decay))
                  else 1 + dm_shell_frac*f_step))
    "壳侧流量指令" annotation(Placement(transformation(origin={-88,6}, extent={{-10,-10},{10,10}})));
  Modelica.Blocks.Sources.RealExpression T_shell_cmd(y=T_shell_in + dT_shell_in*f_step)
    "壳侧入口温度指令" annotation(Placement(transformation(origin={-88,-14}, extent={{-10,-10},{10,10}})));
  Modelica.Blocks.Sources.RealExpression m_tube_cmd(y=m_flow_tube*(1 + dm_tube_frac*f_step))
    "管侧流量指令" annotation(Placement(transformation(origin={72,50}, extent={{10,-10},{-10,10}})));
  Modelica.Blocks.Sources.RealExpression T_tube_cmd(y=T_tube_in + dT_tube_in*f_step)
    "管侧入口温度指令" annotation(Placement(transformation(origin={72,30}, extent={{10,-10},{-10,10}})));

  //========= 积分能量闭合 =========
  Modelica.Blocks.Sources.RealExpression qdiff_expr(y=ihx.Q_shell_h - ihx.Q_tube_h)
    annotation(Placement(transformation(origin={-60,-60}, extent={{-10,-10},{10,10}})));
  Modelica.Blocks.Sources.RealExpression qwall_expr(y=ihx.Q_wall_storage)
    annotation(Placement(transformation(origin={-60,-80}, extent={{-10,-10},{10,10}})));
  Modelica.Blocks.Sources.RealExpression qtube_expr(y=ihx.Q_tube_h)
    annotation(Placement(transformation(origin={-60,-100}, extent={{-10,-10},{10,10}})));
  Modelica.Blocks.Continuous.Integrator int_qdiff(initType=Modelica.Blocks.Types.Init.InitialState, y_start=0)
    annotation(Placement(transformation(origin={-30,-60}, extent={{-10,-10},{10,10}})));
  Modelica.Blocks.Continuous.Integrator int_qwall(initType=Modelica.Blocks.Types.Init.InitialState, y_start=0)
    annotation(Placement(transformation(origin={-30,-80}, extent={{-10,-10},{10,10}})));
  Modelica.Blocks.Continuous.Integrator int_qtube(initType=Modelica.Blocks.Types.Init.InitialState, y_start=0)
    annotation(Placement(transformation(origin={-30,-100}, extent={{-10,-10},{10,10}})));
  Modelica.Blocks.Sources.RealExpression qfluid_expr(y=ihx.Q_fluid_storage)
    "流体储能率（控制方程实际计入，兼容 energyDynamics_fluid=SteadyState）"
    annotation(Placement(transformation(origin={-60,-120}, extent={{-10,-10},{10,10}})));
  Modelica.Blocks.Continuous.Integrator int_qfluid(initType=Modelica.Blocks.Types.Init.InitialState, y_start=0)
    annotation(Placement(transformation(origin={-30,-120}, extent={{-10,-10},{10,10}})));

  //========= 验收量 =========
  Real f_step "扰动进度 0→1";
  Real T_shell_out_C "壳侧出口温度 [degC]";
  Real T_tube_out_C "管侧出口温度 [degC]";
  Real Q_MW "两侧焓差功率均值 [MW]";
  Real closure_rel "瞬时能量闭合残差（扣除壁/流体贮能，任意时刻应≈0）[-]";
  Real net_imbalance_rel "进出口焓流净差 (Q_shell_h−Q_tube_h)/Q_tube_h [-]（瞬态下=总贮能变化率，不是守恒误差）";
  Real closure_err_int "积分能量闭合误差 [J]";
  Real closure_rel_int "积分能量闭合相对误差 [-]";
  Real UA_eff_MW_K "有效 UA [MW/K]";

equation
  connect(src_shell.ports[1], ihx.shell_in)
    annotation(Line(points={{-48,-6.82199},{-12.24,-6.82199}}, color={0,127,255}));
  connect(ihx.shell_out, snk_shell.ports[1])
    annotation(Line(points={{12.24,-6.82199},{42,-6.82199}}, color={0,127,255}));
  connect(src_tube.ports[1], ihx.tube_in)
    annotation(Line(points={{24,36},{21,36},{21,6.59801},{12.24,6.59801}}, color={0,127,255}));
  connect(ihx.tube_out, snk_tube.ports[1])
    annotation(Line(points={{-12.24,6.59801},{-15.44,6.59801},{-15.44,40},{-34,40}}, color={0,127,255}));
  connect(m_shell_cmd.y, src_shell.m_flow_in)
    annotation(Line(points={{-77,6},{-72,6},{-72,1.17801},{-70,1.17801}}, color={0,0,127}));
  connect(T_shell_cmd.y, src_shell.T_in)
    annotation(Line(points={{-77,-14},{-72,-14},{-72,-2.82199},{-70,-2.82199}}, color={0,0,127}));
  connect(m_tube_cmd.y, src_tube.m_flow_in)
    annotation(Line(points={{61,50},{50,50},{50,44},{46,44}}, color={0,0,127}));
  connect(T_tube_cmd.y, src_tube.T_in)
    annotation(Line(points={{61,30},{50,30},{50,40},{46,40}}, color={0,0,127}));
  connect(qdiff_expr.y, int_qdiff.u) annotation(Line(points={{-49,-60},{-42,-60}}, color={0,0,127}));
  connect(qwall_expr.y, int_qwall.u) annotation(Line(points={{-49,-80},{-42,-80}}, color={0,0,127}));
  connect(qtube_expr.y, int_qtube.u) annotation(Line(points={{-49,-100},{-42,-100}}, color={0,0,127}));
  connect(qfluid_expr.y, int_qfluid.u) annotation(Line(points={{-49,-120},{-42,-120}}, color={0,0,127}));

  f_step = if time <= t_step then 0
           elseif time >= t_step + t_ramp then 1
           else (time - t_step)/t_ramp;

  T_shell_out_C = ihx.T_shell_out - 273.15;
  T_tube_out_C = ihx.T_tube_out - 273.15;
  Q_MW = 0.5*(ihx.Q_shell_h + ihx.Q_tube_h)/1e6;
  closure_rel = ihx.Q_closure_rel;
  net_imbalance_rel = ihx.Q_net_rel;
  closure_err_int = int_qdiff.y - int_qfluid.y - int_qwall.y;
  closure_rel_int = closure_err_int/max(abs(int_qtube.y), 1);
  UA_eff_MW_K = ihx.UA_eff/1e6;
end test_IHX_Transient;
