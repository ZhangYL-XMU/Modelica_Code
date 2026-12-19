within SFR_Stirling.Thermal.HeatExchange;
model IHX
  "直管逆流/并流管壳式中间热交换器：一次侧壳程（550→440℃）、二次侧管程（430→530℃）；分节段一维有限体积 + 可替换径向壁面（积分热导率、可选分层/污垢）；流体通道可替换（默认旧 pipe 适配 LegacyPipeChannel，可切一阶迎风 UpwindPipeChannel）；零 TY"
  import SI = Modelica.Units.SI;
  import Modelica.Constants.pi;
  import Modelica.Fluid.Types.Dynamics;

  //========= 介质（壳/管可分设；Medium_tube 默认独立取变物性钠，异种/常物性请两侧同时 redeclare） =========
  replaceable package Medium_shell = SFR_Stirling.Media.Sodium.Sodium
    constrainedby Modelica.Media.Interfaces.PartialMedium
    "壳侧（一次侧）工作介质（默认变物性液态钠；快速试算可 redeclare 为 ConstantPropertyLiquidSodium）"
    annotation(choicesAllMatching=true, Dialog(tab="介质"));
  replaceable package Medium_tube = SFR_Stirling.Media.Sodium.Sodium
    constrainedby Modelica.Media.Interfaces.PartialMedium
    "管侧（二次侧）工作介质（默认变物性液态钠；与壳侧同介质时请同步 redeclare）"
    annotation(choicesAllMatching=true, Dialog(tab="介质"));

  //========= 壁材与壁面模型（可替换） =========
  replaceable package WallMaterial = SFR_Stirling.Thermal.Wall.Materials.Steel316_IAEA
    constrainedby SFR_Stirling.Thermal.Wall.Materials.PartialWallMaterial
    "壁材包（默认 IAEA-THPH 2008 AISI 316 奥氏体不锈钢 rho/cp/k(T)；可换 Steel316L 老基准、Steel316L_NIST、SS304_TRACE、HT9、Tabulated）"
    annotation(choicesAllMatching=true, Dialog(tab="壁面", group="材料"));
  replaceable model Wall = SFR_Stirling.Thermal.Wall.WallConduction
    constrainedby SFR_Stirling.Thermal.Wall.PartialRadialWall
    "径向壁面模型（默认积分热导率壁，可选 nR 分层）"
    annotation(choicesAllMatching=true, Dialog(tab="壁面", group="模型"));

  //========= 流体通道（可替换：旧 pipe 适配 / 一阶迎风 pipe_upwind） =========
  replaceable model Channel_shell = SFR_Stirling.Thermal.HeatExchange.Channels.LegacyPipeChannel
    constrainedby SFR_Stirling.Thermal.HeatExchange.Channels.PartialIHXChannel
    "壳侧流体通道（默认 LegacyPipeChannel=原 pipe，回归比特一致；可换 UpwindPipeChannel=一阶迎风）"
    annotation(choicesAllMatching=true, Dialog(tab="离散", group="通道"));
  replaceable model Channel_tube = SFR_Stirling.Thermal.HeatExchange.Channels.LegacyPipeChannel
    constrainedby SFR_Stirling.Thermal.HeatExchange.Channels.PartialIHXChannel
    "管侧流体通道（默认 LegacyPipeChannel；可换 UpwindPipeChannel）"
    annotation(choicesAllMatching=true, Dialog(tab="离散", group="通道"));

  //========= 网格 =========
  parameter Integer N(min=2) = 20 "每侧流体节点数（控制体/壁段数 Nw=N-1，可配至 150）"
    annotation(Dialog(group="网格"));
  final parameter Integer Nw = N - 1 "控制体/壁段数";

  //========= 几何 =========
  parameter Integer n_units(min=1) = 4 "合并等效的 IHX 台数（设计总流量为 n_units 台之和；单台等效取 1 并把流量除以台数）"
    annotation(Dialog(group="几何"));
  parameter Integer n_tubes_unit(min=1) = 360 "每台换热管根数"
    annotation(Dialog(group="几何"));
  final parameter Integer n_tubes = n_units*n_tubes_unit "并联管总数（pipe n_pipe，每管流量=总流量/n_tubes）";
  parameter SI.Length L_total(min=1e-6) = 4.65
    "换热管/壳程有效长度（方案 A 纯物理对齐 440/530℃：依据张厚明 2014 图 4 有效高度 4.22 m 与 IAEA-TECDOC-1531 快堆 IHX 管长 3–6 m，保留真实 316 壁阻与 CF=1.0 标定为 4.65 m；回归侯斌表 4 概念长度可设 2.0）[m]"
    annotation(Dialog(group="几何"));
  parameter SI.Length D_tube_out = 0.016 "换热管外径（φ16）[m]" annotation(Dialog(group="几何"));
  parameter SI.Length wall_thickness = 0.0012 "换热管壁厚（φ16×1.2）[m]" annotation(Dialog(group="几何"));
  parameter SI.Length D_shell_in = 0.45 "外套筒内径（侯斌表 4：450 mm）[m]" annotation(Dialog(group="几何"));
  parameter Boolean deductDowncomer = true
    "=true：壳侧流通面积扣除中心下降管并把其外壁计入湿周；=false：老基准（不扣下降管，Dh_shell≈0.01777 m）"
    annotation(Dialog(group="几何"));
  parameter SI.Length D_downcomer_out = 0.110 "中心下降管外径（内径 100 mm + 5 mm 壁厚，侯斌表 4 仅给内径）[m]"
    annotation(Dialog(group="几何", enable=deductDowncomer));

  parameter Boolean useTrueShellFlowArea = true
    "=true：支持独立面积的通道（UpwindPipeChannel）壳侧采用真实单管净流通面积 A_shell_free/n_tubes_unit；=false：按圆管 π·Dh_shell²/4 等效口径（LegacyPipeChannel 恒沿用原圆管口径）"
    annotation(Dialog(group="几何"));

  final parameter SI.Length r_tube_out = D_tube_out/2 "管壁外半径（壳侧表面）[m]";
  final parameter SI.Length r_tube_in = r_tube_out - wall_thickness "管壁内半径（管侧表面）[m]";
  final parameter SI.Length Dh_tube = 2*r_tube_in "管侧水力直径（内径）[m]";
  final parameter SI.Area A_shell_free =
    pi/4*(D_shell_in^2 - (if deductDowncomer then D_downcomer_out^2 else 0) - n_tubes_unit*D_tube_out^2)
    "单台壳侧净流通面积 [m2]";
  final parameter SI.Length P_shell_wet =
    pi*(D_shell_in + (if deductDowncomer then D_downcomer_out else 0) + n_tubes_unit*D_tube_out)
    "单台壳侧湿周 [m]";
  parameter SI.Length Dh_shell(min=1e-6) = 4*A_shell_free/P_shell_wet
    "壳侧当量直径 4A/P [m]（默认由几何派生，需要时可手动覆盖）"
    annotation(Dialog(group="几何"));

  final parameter SI.ThermalResistance R_foul_seg =
    R_foul_in/(2*pi*r_tube_in*(L_total/(N - 1))*n_tubes) + R_foul_out/(2*pi*r_tube_out*(L_total/(N - 1))*n_tubes)
    "单轴向段污垢串联热阻（内+外，R_foul 为 m2.K/W 口径）[K/W]";

  //========= 设计流量（总量） =========
  parameter SI.MassFlowRate m_flow_shell_design(min=1e-6) = 280.6 "壳侧设计总质量流量 [kg/s]" annotation(Dialog(group="设计点"));
  parameter SI.MassFlowRate m_flow_tube_design(min=1e-6) = 308.4 "管侧设计总质量流量 [kg/s]" annotation(Dialog(group="设计点"));

  //========= 换热标定 =========
  parameter Real CF_HeatTransfer(min=0.0) = 1.0
    "换热系数标定乘子（纯物理基准=1.0；两侧 Lyon 关联式 γ 乘子。受物理壁阻上限约束，不可用于凑 440/530℃）"
    annotation(Dialog(tab="换热标定"));
  parameter Boolean correctShellArea = true
    "=true：壳侧传热面积由 pipe 的 π·Dh_shell·L 折算回管外表面 π·D_out·L（CF_shell=CF·D_out/Dh_shell）；=false：沿用老口径"
    annotation(Dialog(tab="换热标定"));
  final parameter Real CF_shell_eff = if correctShellArea then CF_HeatTransfer*(D_tube_out/Dh_shell) else CF_HeatTransfer
    "壳侧等效传热乘子诊断量 CF·D_out/Dh_shell（只读观察，不再传入通道；通道统一接收纯 CF 与 P_heat_single 自行折算，避免对迎风通道重复折算）";

  //========= 拓扑 =========
  parameter Boolean counterCurrent = true "=true 逆流（默认）；=false 并流（管侧第 i 段配壳侧第 i 段）"
    annotation(Dialog(group="拓扑"));

  //========= 壁面透传参数 =========
  parameter Integer nR(min=1) = 1 "壁面径向节点数（1=积分热导率解析双半热阻；>=2=几何中点分环）"
    annotation(Dialog(tab="壁面", group="径向离散"));
  parameter Boolean includeWallConduction = true "=true 含径向导热壁阻；=false 退化纯热容耦合（仅对照）"
    annotation(Dialog(tab="壁面", group="模型"));
  parameter Real R_foul_in(min=0.0) = 0 "管侧内表面污垢热阻（单位口径同所选 Wall 模型，默认 0）"
    annotation(Dialog(tab="壁面", group="污垢"));
  parameter Real R_foul_out(min=0.0) = 0 "壳侧外表面污垢热阻（单位口径同所选 Wall 模型，默认 0）"
    annotation(Dialog(tab="壁面", group="污垢"));
  parameter Boolean useHomotopy = false "壁面物性/热导是否使用同伦（初始化稳健化，透传 Wall）"
    annotation(Dialog(tab="壁面", group="初始化稳健化"));
  parameter Boolean useConstantProperties = false "壁面是否冻结为参考常物性（透传 Wall，仅作对照/快速初始化）"
    annotation(Dialog(tab="壁面", group="初始化稳健化"));

  //========= 动态 =========
  parameter Dynamics momentumDynamics_shell = Dynamics.SteadyState
    "壳侧动量方程形式（SteadyState=锁流量，避免无谓动态动量导致压力奇异）"
    annotation(Dialog(tab="动态"));
  parameter Dynamics momentumDynamics_tube = Dynamics.SteadyState
    "管侧动量方程形式（SteadyState=锁流量）"
    annotation(Dialog(tab="动态"));
  parameter Dynamics energyDynamics_fluid = Dynamics.FixedInitial
    "流体通道能量方程形式（仅 UpwindPipeChannel 生效；LegacyPipeChannel 恒为动态）"
    annotation(Dialog(tab="动态"));
  parameter Boolean allowFlowReversal = false
    "=true 流体通道启用双向流 semiLinear/inStream（仅 UpwindPipeChannel 生效；LegacyPipeChannel 仅正向流）"
    annotation(Dialog(tab="动态"));
  parameter Dynamics energyDynamics = Dynamics.FixedInitial
    "壁面能量方程形式（FixedInitial=壁温按初始剖面固定，推荐；DynamicFreeInitial/SteadyStateInitial/SteadyState 可选。注意 SFR pipe 的流体能量方程恒为动态）"
    annotation(Dialog(tab="动态"));

  //========= 初始化 =========
  parameter SI.Temperature T_shell_in_start = 823.15 "壳侧进口温度初值（550℃）[K]" annotation(Dialog(tab="初始化"));
  parameter SI.Temperature T_shell_out_start = 713.15 "壳侧出口温度初值（440℃，设计值）[K]" annotation(Dialog(tab="初始化"));
  parameter SI.Temperature T_tube_in_start = 703.15 "管侧进口温度初值（430℃）[K]" annotation(Dialog(tab="初始化"));
  parameter SI.Temperature T_tube_out_start = 803.15 "管侧出口温度初值（530℃，设计值）[K]" annotation(Dialog(tab="初始化"));
  parameter SI.Pressure p_start = 1e5 "初始压力 [Pa]" annotation(Dialog(tab="初始化"));
  parameter Boolean useFluidProfileInit = false
    "=true：流体按进出口初温线性剖面初始化（仅迎风通道生效，旧 pipe 仍用均匀初值；可缓解变物性钠大 N 的 t=0 初始化）"
    annotation(Dialog(tab="初始化"));
  final parameter SI.Temperature T_shell_start = 0.5*(T_shell_in_start + T_shell_out_start)
    "壳侧流体均匀初温（pipe 初值为标量，取进出口均值）[K]";
  final parameter SI.Temperature T_tube_start = 0.5*(T_tube_in_start + T_tube_out_start)
    "管侧流体均匀初温 [K]";
  final parameter SI.Temperature T_wall_start = 0.5*(T_shell_start + T_tube_start) "壁面平均初温 [K]";
  final parameter SI.Temperature T_wall_start_vec[N - 1] =
    {0.5*((T_shell_in_start + (T_shell_out_start - T_shell_in_start)*(j - 0.5)/(N - 1))
      + (if counterCurrent then
           T_tube_out_start + (T_tube_in_start - T_tube_out_start)*(j - 0.5)/(N - 1)
         else
           T_tube_in_start + (T_tube_out_start - T_tube_in_start)*(j - 0.5)/(N - 1))) for j in 1:N - 1}
    "壁面沿轴向（自壳程进口起）线性初温剖面，逆流/并流自动取向 [K]";
  final parameter SI.MassFlowRate m_flow_shell_start = m_flow_shell_design/n_tubes "壳侧单管初始质量流量 [kg/s]";
  final parameter SI.MassFlowRate m_flow_tube_start = m_flow_tube_design/n_tubes "管侧单管初始质量流量 [kg/s]";
  //  pipe 的 initial equation 使用 h_start（而非 T_start），故两侧初值统一由 T 换算为 h
  final parameter SI.SpecificEnthalpy h_shell_start =
    Medium_shell.specificEnthalpy_pTX(p_start, T_shell_start, Medium_shell.reference_X)
    "壳侧初始比焓（由 T_shell_start 换算）";
  final parameter SI.SpecificEnthalpy h_tube_start =
    Medium_tube.specificEnthalpy_pTX(p_start, T_tube_start, Medium_tube.reference_X)
    "管侧初始比焓（由 T_tube_start 换算）";
  final parameter SI.SpecificEnthalpy h_shell_start_vec[N - 1] =
    {Medium_shell.specificEnthalpy_pTX(p_start,
       T_shell_in_start + (T_shell_out_start - T_shell_in_start)*(j - 0.5)/(N - 1), Medium_shell.reference_X) for j in 1:N - 1}
    "壳侧体心沿流向初始比焓剖面（自壳程进口起）";
  final parameter SI.SpecificEnthalpy h_tube_start_vec[N - 1] =
    {Medium_tube.specificEnthalpy_pTX(p_start,
       T_tube_in_start + (T_tube_out_start - T_tube_in_start)*(j - 0.5)/(N - 1), Medium_tube.reference_X) for j in 1:N - 1}
    "管侧体心沿流向初始比焓剖面（自管程进口起）";
  final parameter SI.Temperature T_shell_start_vec[N - 1] =
    {T_shell_in_start + (T_shell_out_start - T_shell_in_start)*(j - 0.5)/(N - 1) for j in 1:N - 1}
    "壳侧体心沿流向初始温度剖面（自壳程进口起，迈风通道用温度初始化以避免编译期焦反演） [K]";
  final parameter SI.Temperature T_tube_start_vec[N - 1] =
    {T_tube_in_start + (T_tube_out_start - T_tube_in_start)*(j - 0.5)/(N - 1) for j in 1:N - 1}
    "管侧体心沿流向初始温度剖面（自管程进口起） [K]";

  //========= 四个 MSL 流体端口（一次侧=壳程 a/b，二次侧=管程 a/b） =========
  Modelica.Fluid.Interfaces.FluidPort_a shell_in(redeclare package Medium = Medium_shell)
    "一次侧（壳程）进口：550℃"
    annotation(Placement(transformation(origin={-102,-62.0181}, extent={{-10,-10},{10,10}})));
  Modelica.Fluid.Interfaces.FluidPort_b shell_out(redeclare package Medium = Medium_shell)
    "一次侧（壳程）出口：440℃（设计值；物理可达值见验证）"
    annotation(Placement(transformation(origin={102,-62.0181}, extent={{-10,-10},{10,10}})));
  Modelica.Fluid.Interfaces.FluidPort_a tube_in(redeclare package Medium = Medium_tube)
    "二次侧（管程）进口：430℃（+x 侧，逆流时与壳侧反向）"
    annotation(Placement(transformation(origin={102,59.9819}, extent={{-10,-10},{10,10}})));
  Modelica.Fluid.Interfaces.FluidPort_b tube_out(redeclare package Medium = Medium_tube)
    "二次侧（管程）出口：530℃（−x 侧）"
    annotation(Placement(transformation(origin={-102,59.9819}, extent={{-10,-10},{10,10}})));

  //========= 主体：壳侧 pipe + 管侧 pipe + 可替换径向壁 + 索引配对 =========
  Channel_shell shell(
    N=N,
    redeclare package Medium = Medium_shell,
    L_total=L_total,
    Dh(displayUnit="mm") = Dh_shell,
    A_flow_single=if useTrueShellFlowArea then A_shell_free/n_tubes_unit else pi*Dh_shell^2/4.0,
    P_heat_single=if correctShellArea then pi*D_tube_out else pi*Dh_shell,
    n_pipe=n_tubes,
    h_start=h_shell_start,
    p_start=p_start,
    T_start=T_shell_start,
    useInitialProfile=useFluidProfileInit,
    h_start_vec=h_shell_start_vec,
    T_start_vec=T_shell_start_vec,
    T_wall_start=T_wall_start,
    m_flow_start=m_flow_shell_start,
    CF_HeatTransfer=CF_HeatTransfer,
    momentumDynamics=momentumDynamics_shell,
    energyDynamics_fluid=energyDynamics_fluid,
    allowFlowReversal=allowFlowReversal)
    "一次侧壳程（一回路放射性钠，放热）"
    annotation(Placement(transformation(origin={0,-62}, extent={{-10,-10},{10,10}})));

  Channel_tube tube(
    N=N,
    redeclare package Medium = Medium_tube,
    L_total=L_total,
    Dh(displayUnit="mm") = Dh_tube,
    A_flow_single=pi*Dh_tube^2/4.0,
    P_heat_single=pi*Dh_tube,
    n_pipe=n_tubes,
    h_start=h_tube_start,
    p_start=p_start,
    T_start=T_tube_start,
    useInitialProfile=useFluidProfileInit,
    h_start_vec=h_tube_start_vec,
    T_start_vec=T_tube_start_vec,
    T_wall_start=T_wall_start,
    m_flow_start=m_flow_tube_start,
    CF_HeatTransfer=CF_HeatTransfer,
    momentumDynamics=momentumDynamics_tube,
    energyDynamics_fluid=energyDynamics_fluid,
    allowFlowReversal=allowFlowReversal)
    "二次侧管程（二回路中间钠，吸热）"
    annotation(Placement(transformation(origin={0,59.9819}, extent={{-10,-10},{10,10}}, rotation=180)));

  Wall wall(
    redeclare package Material = WallMaterial,
    N=N - 1,
    n_tubes=n_tubes,
    r_in=r_tube_in,
    r_out=r_tube_out,
    L_total=L_total,
    nR=nR,
    T_start=T_wall_start,
    T_start_vec=T_wall_start_vec,
    energyDynamics=energyDynamics,
    includeWallConduction=includeWallConduction,
    R_foul_in=R_foul_in,
    R_foul_out=R_foul_out,
    useHomotopy=useHomotopy,
    useConstantProperties=useConstantProperties)
    "径向壁：port_a=管侧内表面(r_in)，port_b=壳侧外表面(r_out)；壁段索引=自壳程进口起的轴向位置"
    annotation(Placement(transformation(origin={0,-8}, extent={{-10,-10},{10,10}}, rotation=270)));

  SFR_Stirling.Thermal.HeatExchange.CounterFlowPair cf(
    n=N - 1,
    counterCurrent=counterCurrent)
    "索引配对（逆流时管侧第 i 段 ↔ 壁/壳侧第 n−(i−1) 段，保证同一轴向位置配对；并流为恒等）"
    annotation(Placement(transformation(origin={0,29.4864}, extent={{-10,-10},{10,10}}, rotation=90)));

  //========= 结果观察（兼容旧变量名） =========
  SI.Temperature T_shell_out "壳侧出口流体温度 [K]";
  SI.Temperature T_tube_out "管侧出口流体温度 [K]";
  SI.HeatFlowRate Q_shell "壳侧流体放热（正=放热，pipe 壁热流之和）[W]";
  SI.HeatFlowRate Q_tube "管侧流体吸热（正=吸热，pipe 壁热流之和）[W]";
  SI.HeatFlowRate Q_wall_from_shell "壳侧流体经外表面传入壁的热流（正=流入壁）[W]";
  SI.HeatFlowRate Q_wall_to_tube "壁经内表面传给管侧流体的热流（正=从壁流出）[W]";
  SI.HeatFlowRate Q_balance "两侧壁热流不平衡 Q_shell−Q_tube（=壁贮热变化率，稳态应≈0）[W]";
  SI.Temperature T_wall_avg "壁面平均温度 [K]";

  //========= 诊断：端点与剖面 =========
  SI.Temperature T_shell_in "壳侧进口节点温度 [K]";
  SI.Temperature T_tube_in "管侧进口节点温度 [K]";
  SI.Temperature T_shell_profile[N] "壳侧节点温度（自壳程进口起）[K]";
  SI.Temperature T_tube_profile[N] "管侧节点温度（自管程进口起，逆流时与壳侧反向）[K]";
  SI.Temperature T_tube_aligned[N] "管侧节点温度重排到壳侧轴向索引（便于逐点对比）[K]";
  SI.Temperature T_wall_profile[N - 1] "壁段平均温度（索引=自壳程进口起的轴向位置）[K]";

  //========= 诊断：独立（焓差法）能量闭合 =========
  SI.HeatFlowRate Q_shell_h "壳侧焓差放热 Hin−Hout（端口量，正=放热）[W]";
  SI.HeatFlowRate Q_tube_h "管侧焓差吸热 Hout−Hin（端口量，正=吸热）[W]";
  SI.HeatFlowRate Q_net_h "进出口焓流净差 Q_shell_h−Q_tube_h [W]（仅稳态下≈0；瞬态=系统总贮能变化率，不是守恒误差）";
  Real Q_net_rel "相对净焓流差 Q_net_h/Q_tube_h [-]（稳态闭合验收量，同时标志是否已达稳态）";
  SI.HeatFlowRate Q_wall_storage "壁贮热变化率 Σ(Q_a+Q_b) [W]";
  SI.HeatFlowRate Q_fluid_storage "两侧流体贮能变化率（控制方程实际计入）shell.Q_storage+tube.Q_storage [W]";
  SI.HeatFlowRate Q_closure_err "瞬时能量闭合残差 Q_net_h−Q_wall_storage−Q_fluid_storage [W]（任意时刻有效，应≈0；瞬态以积分闭合为准）";
  Real Q_closure_rel "相对瞬时闭合残差 Q_closure_err/Q_tube_h [-]";
  SI.HeatFlowRate Q_couple_err "壳侧 pipe–壁耦合残差 Q_shell_h−Q_shell（稳态应≈0，瞬态含壳侧流体贮能）[W]";
  SI.Energy E_fluid_inventory "两侧流体能量库存 Σ rho·IE·V [J]（供瞬态积分闭合验收）";

  //========= 诊断：性能指标 =========
  SI.TemperatureDifference dT_hot_end "壳侧进口端端差 [K]";
  SI.TemperatureDifference dT_cold_end "壳侧出口端端差 [K]";
  Boolean lmtd_valid "两端端差均>0（=false 表示温度交叉，LMTD/UA_eff/ε 被钳位，不可信）";
  SI.TemperatureDifference LMTD "对数平均温差 [K]";
  SI.ThermalConductance UA_eff "有效总传热热导 Q/LMTD [W/K]";
  SI.ThermalConductance C_shell "壳侧流量热容率 m·cp [W/K]";
  SI.ThermalConductance C_tube "管侧流量热容率 m·cp [W/K]";
  SI.ThermalConductance C_min "较小流量热容率 [W/K]";
  Real Cr "热容率比 Cmin/Cmax [-]";
  Real epsilon "实测换热有效度 [-]";
  Real NTU_series "由 UA_series 折算的 NTU [-]";
  Real epsilon_NTU "ε-NTU 解析预测有效度（均匀 U、常 cp 近似）[-]";
  SI.HeatFlowRate Q_NTU_pred "ε-NTU 预测换热量 [W]";
  Real Q_NTU_dev_rel "实测相对 ε-NTU 预测的偏差 [-]";

  //========= 诊断：热阻分解 =========
  SI.ThermalConductance G_shell_conv[N - 1] "壳侧对流热导（含面积折算，按壁段/轴向位置）[W/K]";
  SI.ThermalConductance G_tube_conv[N - 1] "管侧对流热导（已重排到壳侧轴向位置）[W/K]";
  SI.ThermalConductance G_series[N - 1] "串联总热导（壳对流+壁+污垢+管对流）[W/K]";
  SI.ThermalConductance UA_series "Σ串联总热导 [W/K]";
  SI.ThermalConductance G_wall_limit "壁导热上限（对流无穷大时的 UA 上限）[W/K]";
  SI.ThermalConductance UA_limit_configured "含壁导热与污垢的配置总热导上限（对流无穷大、按分段串联）[W/K]";
  SI.ThermalResistance R_shell_total "壳侧对流总热阻 1/ΣG_shell_conv [K/W]";
  SI.ThermalResistance R_tube_total "管侧对流总热阻 1/ΣG_tube_conv [K/W]";
  SI.ThermalResistance R_wall_total "壁金属导热总热阻 1/G_wall_total [K/W]（includeWallConduction=false 时为 0）";
  SI.ThermalResistance R_foul_total "污垢总热阻 [K/W]（R_foul_in/out 折算，默认 0）";
  Real R_shell_fraction "壳侧对流热阻占比（总量口径，分母=四项之和）[-]";
  Real R_tube_fraction "管侧对流热阻占比 [-]";
  Real R_wall_fraction "壁金属热阻占比 [-]";
  Real R_foul_fraction "污垢热阻占比 [-]";
  Real Re_shell_avg "壳侧平均 Re（pipe 口径）[-]";
  Real Re_tube_avg "管侧平均 Re [-]";

equation
  // -------- 参数合法性 --------
  assert(Dh_shell > 0 and L_total > 0, "IHX：Dh_shell 与 L_total 必须 > 0", level=AssertionLevel.error);
  assert(A_shell_free > 0, "IHX：壳侧净流通面积 A_shell_free<=0，请检查 D_shell_in/D_downcomer_out/n_tubes_unit/D_tube_out", level=AssertionLevel.error);
  assert(r_tube_in > 0 and r_tube_out > r_tube_in, "IHX：管径/壁厚不合法（需 0<r_in<r_out）", level=AssertionLevel.error);

  // -------- 四个 MSL 流体端口 --------
  connect(shell.portA, shell_in)
    annotation(Line(points={{-9.9777,-62.0181},{-102,-62.0181}}, color={0,127,255}));
  connect(shell.portB, shell_out)
    annotation(Line(points={{10,-62},{102,-62.0181}}, color={0,127,255}));
  connect(tube.portA, tube_in)
    annotation(Line(points={{9.9777,59.9819},{102,59.9819}}, color={0,127,255}));
  connect(tube.portB, tube_out)
    annotation(Line(points={{-10,59.9819},{-102,59.9819}}, color={0,127,255}));

  // -------- 热端口拓扑（port_a=管侧内表面，port_b=壳侧外表面） --------
  // 管侧 pipe.wall → 索引配对 → wall.port_a（管侧内表面）；wall.port_b（壳侧外表面）→ 壳侧 pipe.wall
  connect(tube.wall, cf.port_b)
    annotation(Line(points={{0,56.2},{0,39.5}}, color={191,0,0}));
  connect(cf.port_a, wall.port_a)
    annotation(Line(points={{0,19.5},{0,3}}, color={191,0,0}));
  connect(wall.port_b, shell.wall)
    annotation(Line(points={{0,-19},{0,-58.2}}, color={191,0,0}));

  // -------- 反向流预警（未启用 allowFlowReversal 时仅正向流有效） --------
  assert((allowFlowReversal and shell.supportsFlowReversal) or shell_in.m_flow > -1e-3*m_flow_shell_design, "IHX：壳侧出现反向流，当前未启用双向流（allowFlowReversal=false），结果可能无效", level=AssertionLevel.warning);
  assert((allowFlowReversal and tube.supportsFlowReversal) or tube_in.m_flow > -1e-3*m_flow_tube_design, "IHX：管侧出现反向流，当前未启用双向流（allowFlowReversal=false），结果可能无效", level=AssertionLevel.warning);

  // -------- 旧版结果观察 --------
  T_shell_out = shell.T_out;
  T_tube_out = tube.T_out;
  Q_shell = -sum(shell.Q);
  Q_tube = sum(tube.Q);
  Q_wall_from_shell = wall.Q_b_total;
  Q_wall_to_tube = -wall.Q_a_total;
  Q_balance = Q_shell - Q_tube;
  T_wall_avg = wall.T_wall_avg;

  // -------- 端点/剖面 --------
  T_shell_in = shell.T_in;
  T_tube_in = tube.T_in;
  T_shell_profile = shell.T_face;
  T_tube_profile = tube.T_face;
  for k in 1:N loop
    T_tube_aligned[k] = if counterCurrent then tube.T_face[N - k + 1] else tube.T_face[k];
  end for;
  T_wall_profile = wall.T_m;

  // -------- 焓差法能量闭合（独立于壁/pipe 内部热流） --------
  Q_shell_h = shell.H_flow_in - shell.H_flow_out;
  Q_tube_h = tube.H_flow_out - tube.H_flow_in;
  Q_net_h = Q_shell_h - Q_tube_h;
  Q_net_rel = Q_net_h/max(abs(Q_tube_h), 1);
  Q_wall_storage = wall.Q_a_total + wall.Q_b_total;
  E_fluid_inventory = shell.E_inv + tube.E_inv;
  Q_fluid_storage = shell.Q_storage + tube.Q_storage;
  Q_closure_err = Q_net_h - Q_wall_storage - Q_fluid_storage;
  Q_closure_rel = Q_closure_err/max(abs(Q_tube_h), 1);
  Q_couple_err = Q_shell_h - Q_shell;

  // -------- 性能指标 --------
  dT_hot_end = if counterCurrent then shell.T_in - tube.T_out else shell.T_in - tube.T_in;
  dT_cold_end = if counterCurrent then shell.T_out - tube.T_in else shell.T_out - tube.T_out;
  lmtd_valid = dT_hot_end >= 1e-3 and dT_cold_end >= 1e-3;
  LMTD = if noEvent(abs(max(dT_hot_end, 1e-3) - max(dT_cold_end, 1e-3)) < 1e-4*(max(dT_hot_end, 1e-3) + max(dT_cold_end, 1e-3))) then
           0.5*(max(dT_hot_end, 1e-3) + max(dT_cold_end, 1e-3))
         else
           (max(dT_hot_end, 1e-3) - max(dT_cold_end, 1e-3))/log(max(dT_hot_end, 1e-3)/max(dT_cold_end, 1e-3));
  UA_eff = 0.5*(Q_shell_h + Q_tube_h)/max(LMTD, 1e-3);

  C_shell = max(abs(shell_in.m_flow), 1e-6)*0.5*(shell.cp_in + shell.cp_out);
  C_tube = max(abs(tube_in.m_flow), 1e-6)*0.5*(tube.cp_in + tube.cp_out);
  C_min = min(C_shell, C_tube);
  Cr = C_min/max(C_shell, C_tube);
  epsilon = 0.5*(Q_shell_h + Q_tube_h)/(C_min*max(T_shell_in - T_tube_in, 1e-3));
  NTU_series = UA_series/max(C_min, 1e-6);
  epsilon_NTU = if counterCurrent then
                  (if noEvent(abs(1 - Cr) < 1e-6) then NTU_series/(1 + NTU_series)
                   else (1 - exp(-NTU_series*(1 - Cr)))/(1 - Cr*exp(-NTU_series*(1 - Cr))))
                else
                  (1 - exp(-NTU_series*(1 + Cr)))/(1 + Cr);
  Q_NTU_pred = epsilon_NTU*C_min*(T_shell_in - T_tube_in);
  Q_NTU_dev_rel = (0.5*(Q_shell_h + Q_tube_h) - Q_NTU_pred)/max(abs(Q_NTU_pred), 1);

  // -------- 热阻分解（管侧第 i 段重排到壳侧轴向位置 j） --------
  for j in 1:N - 1 loop
    G_shell_conv[j] = shell.UA_conv[j];
    G_tube_conv[j] = if counterCurrent then tube.UA_conv[N - j] else tube.UA_conv[j];
    G_series[j] = 1/(1/max(G_shell_conv[j], 1e-9) + (if includeWallConduction then 1/max(wall.G_wall[j], 1e-9) else 0) + 1/max(G_tube_conv[j], 1e-9)
                     + R_foul_seg);
  end for;
  UA_series = sum(G_series);
  G_wall_limit = if includeWallConduction then wall.G_wall_total else 1e30;
  UA_limit_configured = sum({1.0/max((if includeWallConduction then 1.0/max(wall.G_wall[j], 1e-9) else 0.0) + R_foul_seg, 1e-30) for j in 1:N - 1});
  R_shell_total = 1/max(sum(G_shell_conv), 1e-9);
  R_tube_total = 1/max(sum(G_tube_conv), 1e-9);
  R_wall_total = if includeWallConduction then 1/max(wall.G_wall_total, 1e-9) else 0;
  R_foul_total = R_foul_seg/(N - 1);
  R_shell_fraction = R_shell_total/(R_shell_total + R_tube_total + R_wall_total + R_foul_total);
  R_tube_fraction = R_tube_total/(R_shell_total + R_tube_total + R_wall_total + R_foul_total);
  R_wall_fraction = R_wall_total/(R_shell_total + R_tube_total + R_wall_total + R_foul_total);
  R_foul_fraction = R_foul_total/(R_shell_total + R_tube_total + R_wall_total + R_foul_total);
  Re_shell_avg = sum(shell.Re)/(N - 1);
  Re_tube_avg = sum(tube.Re)/(N - 1);

  annotation(defaultComponentName="ihx", __MWORKS(version="26.1.3"),
    Diagram(coordinateSystem(extent={{-100,-100},{100,100}}, grid={2,2})),
    experiment(Algorithm=Dassl, InlineIntegrator=false, InlineStepSize=false, Interval=0.01,
      StartTime=0, StopTime=100, StoreEventValue=0, Tolerance=0.0001),
    Icon(coordinateSystem(extent={{-100,-100},{100,100}}, grid={2,2}), graphics={
      Rectangle(origin={0,0}, fillColor={255,255,255}, fillPattern=FillPattern.Solid,
        extent={{-100,100},{100,-100}}),
      Polygon(origin={73,-62.0181}, fillColor={170,0,0}, fillPattern=FillPattern.Solid,
        points={{-7,16},{7,0.0181},{-7,-16}}),
      Rectangle(origin={-7,-62.0181}, fillColor={170,0,0}, fillPattern=FillPattern.Solid,
        extent={{-73,6},{73,-6}}),
      Polygon(origin={-73,59.9819}, fillColor={170,0,255}, fillPattern=FillPattern.Solid,
        points={{7,16},{-7,0},{7,-16}}),
      Rectangle(origin={7,59.9819}, fillColor={170,0,255}, fillPattern=FillPattern.Solid,
        extent={{73,6},{-73,-6}}),
      Line(origin={-40,0}, points={{20,40},{-20,30},{20,20},{-20,10},{20,0},{-20,-10},{20,-20},{-20,-30},{20,-40}}),
      Line(origin={40,0}, points={{20,40},{-20,30},{20,20},{-20,10},{20,0},{-20,-10},{20,-20},{-20,-30},{20,-40}}),
      Text(extent={{-90,-72},{90,-88}}, lineColor={0,0,255}, textString="IHX"),
      Text(extent={{-90,84},{90,68}}, lineColor={0,0,255}, textString="N=%N, n_tubes=%n_tubes")}),
    Documentation(info="<html>
<h4>模型定位</h4>
<p>直管管壳式中间热交换器（IHX）分节段一维模型。一次侧（一回路放射性钠）走<b>壳程</b>放热，二次侧（二回路中间钠）走<b>管程</b>吸热；
默认逆流（<code>counterCurrent=true</code>），可切并流。两侧流体通道为可替换模型 <code>Channel_shell</code>/<code>Channel_tube</code>（Nw=N-1 个控制体）：默认 <code>LegacyPipeChannel</code>（原样包装 <code>SFR_Stirling.Fluid.Pipes.pipe</code>，方程零改动，老基准归一致），可切为 <code>UpwindPipeChannel</code>（包装 <code>pipe_upwind</code> 体心一阶迎风，低流量无奇偶振荡），或直接使用快捷模型 <code>IHX_Upwind</code>。顶层参数 <code>energyDynamics_fluid</code>、<code>allowFlowReversal</code> 透传通道（仅 UpwindPipeChannel 生效），<code>useFluidProfileInit</code> 控制沿轴初值剖面。
径向壁面为可替换的 <code>Wall</code>（默认 <code>WallConduction</code>：积分热导率 + 单节点集总热容，可选 <code>nR</code> 分层与污垢热阻），
壁材为可替换包 <code>WallMaterial</code>（默认 IAEA-THPH 2008 AISI 316）。零 TY 依赖，不修改 pipe。</p>

<h4>拓扑与端口连接（四个流体端口坐标与 HE1 一致，可原位替换）</h4>
<pre>
shell pipe(portA=shell_in, portB=shell_out)       // 一次侧壳程
tube  pipe(portA=tube_in,  portB=tube_out)        // 二次侧管程
connect(tube.wall, cf.port_b)                     // 管侧 → 索引配对
connect(cf.port_a, wall.port_a)                   // 配对 → 壁内表面(管侧 r_in)
connect(wall.port_b, shell.wall)                  // 壁外表面(壳侧 r_out) → 壳侧
</pre>
<p>壁段索引即自壳程进口起的轴向位置；逆流时管侧第 i 段配壁/壳侧第 n−(i−1) 段，并流时恒等配对。</p>

<h4>几何（顶层参数，自动派生）</h4>
<ul>
<li>n_tubes = n_units × n_tubes_unit（默认 4×360=1440 合并等效，流量口径为 n_units 台之和；单台等效取 n_units=1 并把设计流量除以 4）；</li>
<li>r_tube_out = D_tube_out/2，r_tube_in = r_tube_out − wall_thickness，Dh_tube = 2·r_tube_in（φ16×1.2 → 13.6 mm）；</li>
<li>壳侧：A_free = π/4·(D_shell_in² − [D_downcomer_out²] − n_tubes_unit·D_tube_out²)，P = π·(D_shell_in + [D_downcomer_out] + n_tubes_unit·D_tube_out)，Dh_shell = 4A/P；
<code>deductDowncomer=true</code> 时扣中心下降管（默认 0.110 m，Dh≈0.01554 m），<code>false</code> 回到老基准 Dh≈0.01777 m。</li>
</ul>

<h4>传热口径</h4>
<p>pipe 传热 Q = CF·γ·Nt·π·Dh·L·ΔT。壳侧 pipe 以 Dh_shell 计面积，而真实传热面为管外表面 π·D_out·L，
换热周长由通道契约参数 <code>P_heat_single</code> 独立给定：<code>correctShellArea=true</code> 时壳侧取管外周长 π·D_out（真实传热面），管侧取 π·Dh_tube；两侧都向通道传入纯 <code>CF_HeatTransfer</code>。
旧 <code>LegacyPipeChannel</code> 内部按 CF·P_heat_single/(π·Dh) 折算（与原 CF·D_out/Dh_shell 数学一致），流通面积恒由 Dh 反推（π·Dh²/4，壳侧 Re 与真实 4M/(P·μ) 相差约 10%）；
<code>UpwindPipeChannel</code> 在 <code>useTrueShellFlowArea=true</code> 时壳侧采用真实单管净流通面积 A_shell_free/n_tubes_unit，流速/Re/容积均为真实口径。
默认 CF_HeatTransfer=1.0（纯物理基准）；老基准回归：deductDowncomer=false、correctShellArea=false、CF_HeatTransfer=1.086、WallMaterial=Steel316L。</p>

<h4>初始化稳健化</h4>
<ul>
<li>壁能量默认 FixedInitial，壁温取沿轴线性剖面（T_wall_start_vec，逆流时自动反向），初始系统显式；</li>
<li>pipe 两侧 initFromEnthalpy=true，初值由 T 换算为 h_start（不同时固定 h 与 T）；</li>
<li>变物性钠 + 大 N 的 t=0 初始化较重：建议先以 ConstantPropertyLiquidSodium 求稳态，再做变物性瞬态；必要时用 useHomotopy / useConstantProperties 辅助壁面初始化。</li>
</ul>

<h4>诊断输出</h4>
<ul>
<li>焓差法功率 Q_shell_h / Q_tube_h；Q_net_h=Q_shell_h−Q_tube_h 仅在稳态下≈0（瞬态等于系统总贮能变化率，不是守恒误差），稳态验收用 Q_net_rel；
Q_closure_err=Q_net_h−Q_wall_storage−Q_fluid_storage 为任意时刻有效的瞬时残差（应≈0；Q_fluid_storage=各通道控制方程实际计入的储能率，E_fluid_inventory 仅作库存观察）；瞬态积分闭合用 Q_fluid_storage 与 Q_wall_storage 积分核查；UA_limit_configured 为含壁导热与污垢的配置总热导上限；Q_couple_err 为壳侧 pipe–壁耦合残差；</li>
<li>T_shell_profile / T_tube_profile / T_tube_aligned / T_wall_profile 轴向剖面；</li>
<li>LMTD（lmtd_valid=false 表示端差&lt;1e-3 K 或温度交叉，LMTD/UA_eff/ε 被钳位不可信）、UA_eff、ε、NTU_series、Q_NTU_pred / Q_NTU_dev_rel（ε-NTU 解析近似）；</li>
<li>UA_series（含污垢）、G_wall_limit；热阻占比 R_shell/R_tube/R_wall/R_foul_fraction（总量口径，分母=壳对流+管对流+壁金属+污垢四项之和，和为 1）、Re_shell_avg / Re_tube_avg。</li>
</ul>

<h4>设计口径说明（方案 A 纯物理有效管长对齐）</h4>
<p>侯斌（2018）表 4 概念尺寸（φ16×1.2、L=2 m、n=1440）原按 CEFR 大温差（516/353↔310/495℃，LMTD=30.7 K）拟定；在当前全系统 550/440↔430/530℃（LMTD=14.43 K）小温差工况下，L=2 m 时 316 不锈钢管壁导热上限（2.36 MW/K）低于所需 UA（2.77 MW/K），仅调 CF 无法物理可达。
本模型采取方案 A：忠实保留 IAEA 316 真实径向壁阻与 CF=1.0，参考张厚明（2014）图 4 有效高度（4.22 m）及 IAEA-TECDOC-1531 快堆 IHX 实机管长（3–6 m），将默认有效换热管长标定为 <code>L_total=4.65 m</code>（Legacy N=20 实测 439.93/529.74℃，一次同侧输运延迟 ~6 s 与文献吻合）；如需回归 L=2.0 m 概念尺寸对照，可在参数面板直接改回 <code>L_total=2.0</code>。</p>

<h4>使用说明</h4>
<p>两侧入口接 MassFlowSource_T（锁流量与入口温度），出口接 Boundary_pT（定压）；LegacyPipeChannel 仅支持正向流，UpwindPipeChannel 可用 <code>allowFlowReversal=true</code> 启用双向流（壁面配对仍按正向流设计）。
稳态可用 energyDynamics=SteadyState 或短时间动态松弛；瞬态用默认 FixedInitial。</p>
</html>"));
end IHX;
