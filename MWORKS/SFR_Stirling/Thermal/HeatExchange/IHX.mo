within SFR_Stirling.Thermal.HeatExchange;
model IHX
  "立式逆流中间换热器"
  import SI = Modelica.Units.SI;
  import Modelica.Constants.pi;
  import Modelica.Fluid.Types.Dynamics;

  //========= 介质（壳/管可分设；默认采用全温域光滑变物性液态钠 Sodium_IAEA，异种/常物性请两侧同时 redeclare） =========
  replaceable package Medium_shell = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA 
    constrainedby Modelica.Media.Interfaces.PartialMedium
    "壳侧（一次侧）工作介质（默认新版全温域光滑变物性液态钠 Sodium_IAEA；快速试算可 redeclare 为 ConstantPropertyLiquidSodium）" 
    annotation(choicesAllMatching=true, Dialog(tab="介质"));
  replaceable package Medium_tube = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA 
    constrainedby Modelica.Media.Interfaces.PartialMedium
    "管侧（二次侧）工作介质（默认新版全温域光滑变物性液态钠 Sodium_IAEA；与壳侧同介质时请同步 redeclare）" 
    annotation(choicesAllMatching=true, Dialog(tab="介质"));

  //========= 壁材与壁面模型（可替换） =========
  replaceable package WallMaterial = SFR_Stirling.Media.Solids.Steel316_IAEA 
    constrainedby SFR_Stirling.Media.Solids.PartialWallMaterial
    "壁材包（默认 Steel316_IAEA 奥氏体不锈钢变物性 rho/cp/k(T)；可换 Steel316L 老基准、Steel316L_NIST、SS304_TRACE、HT9、Tabulated）" 
    annotation(choicesAllMatching=true, Dialog(tab="壁面", group="材料"));
  replaceable model Wall = SFR_Stirling.Thermal.Wall.WallConduction 
    constrainedby SFR_Stirling.Thermal.Wall.PartialRadialWall
    "径向壁面模型（默认积分热导率壁，可选 nR 分层）" 
    annotation(choicesAllMatching=true, Dialog(tab="壁面", group="模型"));

  //========= 网格（两侧强制采用新版一阶迎风管道 pipe_upwind） =========
  parameter Integer N(min=2) = 40 "每侧流体端面节点数（体心控制体/壁段数 Nw=N-1，一阶迎风默认 N=40 即 Nw=39，可配至 150）" 
    annotation(Dialog(group="网格"));
  final parameter Integer Nw = N - 1 "控制体/壁段数";

  //========= 几何 =========
  parameter Integer n_units(min=1) = 4 "合并等效的 IHX 台数（设计总流量为 n_units 台之和；单台等效取 1 并把流量除以台数）" 
    annotation(Dialog(group="几何"));
  parameter Integer n_tubes_unit(min=1) = 360 "每台换热管根数" 
    annotation(Dialog(group="几何"));
  final parameter Integer n_tubes = n_units*n_tubes_unit "并联管总数（pipe n_pipe，每管流量=总流量/n_tubes）";
  parameter SI.Length L_total(min=1e-6) = 5.62
    "换热管/壳程有效长度（保留真实 316 管壁径向导热阻力与 CF=1.0，按 440℃ 一次出口与 40 MW 额定换热量标定为 5.62 m；可按需设为 2.0 m 作短管对照）[m]" 
    annotation(Dialog(group="几何"));
  parameter SI.Length height_ab_shell = 0.0
    "壳侧（一次侧）高差 z_in - z_out [m]（>0 表示自上而下流、重力助推；默认 0.0 不计重力静压；启用全回路自然循环时按真实垂直安装高度填写，并须保证全回路 ΣΔz=0）" 
    annotation(Dialog(group="几何"));
  parameter SI.Length height_ab_tube = if counterCurrent then -height_ab_shell else height_ab_shell
    "管侧（二次侧）高差 z_in - z_out [m]（逆流默认取 -height_ab_shell 即自下而上流，并流默认同号；需要时可手动独立覆盖）" 
    annotation(Dialog(group="几何"));
  parameter SI.Length D_tube_out = 0.016 "换热管外径（φ16）[m]" annotation(Dialog(group="几何"));
  parameter SI.Length wall_thickness = 0.0012 "换热管壁厚（φ16×1.2）[m]" annotation(Dialog(group="几何"));
  parameter SI.Length D_shell_in = 0.45 "外套筒内径（450 mm）[m]" annotation(Dialog(group="几何"));
  parameter Boolean deductDowncomer = true
    "=true：壳侧流通面积扣除中心下降管并把其外壁计入湿周；=false：老基准（不扣下降管，Dh_shell≈0.01777 m）" 
    annotation(Dialog(group="几何"));
  parameter SI.Length D_downcomer_out = 0.110 "中心下降管外径（内径 100 mm + 5 mm 壁厚）[m]" 
    annotation(Dialog(group="几何", enable=deductDowncomer));

  parameter Boolean useTrueShellFlowArea = true
    "=true（默认）：壳侧 pipe_upwind 采用真实单管净流通面积 A_shell_free/n_tubes_unit；=false：按圆管 π·Dh_shell²/4 等效口径" 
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
    "=true：壳侧换热周长取管外周长 π·D_out（真实传热面）；=false：按当量直径周长 π·Dh_shell 计" 
    annotation(Dialog(tab="换热标定"));
  final parameter Real CF_shell_eff = if correctShellArea then CF_HeatTransfer*(D_tube_out/Dh_shell) else CF_HeatTransfer
    "壳侧等效传热乘子诊断量 CF·D_out/Dh_shell（只读观察，不再传入管道；pipe_upwind 直接接收纯 CF 与 P_heat 独立计面积）";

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
    "流体通道能量方程形式（透传两侧 pipe_upwind）" 
    annotation(Dialog(tab="动态"));
  parameter Boolean allowFlowReversal = false
    "=true 两侧 pipe_upwind 启用双向流 semiLinear/inStream" 
    annotation(Dialog(tab="动态"));
  parameter Dynamics energyDynamics = Dynamics.FixedInitial
    "壁面能量方程形式（FixedInitial=壁温按初始剖面固定，推荐；DynamicFreeInitial/SteadyStateInitial/SteadyState 可选）" 
    annotation(Dialog(tab="动态"));

  //========= 初始化 =========
  parameter SI.Temperature T_shell_in_start = 823.15 "壳侧进口温度初值（550℃）[K]" annotation(Dialog(tab="初始化"));
  parameter SI.Temperature T_shell_out_start = 713.15 "壳侧出口温度初值（440℃，设计值）[K]" annotation(Dialog(tab="初始化"));
  parameter SI.Temperature T_tube_in_start = 703.15 "管侧进口温度初值（430℃）[K]" annotation(Dialog(tab="初始化"));
  parameter SI.Temperature T_tube_out_start = 803.15 "管侧出口温度初值（530℃，设计值）[K]" annotation(Dialog(tab="初始化"));
  parameter SI.Pressure p_start = 1e5 "初始压力 [Pa]" annotation(Dialog(tab="初始化"));
  parameter Boolean useFluidProfileInit = true
    "=true（默认）：两侧 pipe_upwind 按进出口初温线性剖面初始化，有效稳健化变物性钠大 N 的 t=0 初始化" 
    annotation(Dialog(tab="初始化"));
  final parameter SI.Temperature T_shell_start = 0.5*(T_shell_in_start + T_shell_out_start)
    "壳侧流体均匀初温（useFluidProfileInit=false 时使用）[K]";
  final parameter SI.Temperature T_tube_start = 0.5*(T_tube_in_start + T_tube_out_start)
    "管侧流体均匀初温（useFluidProfileInit=false 时使用）[K]";
  final parameter SI.Temperature T_wall_start = 0.5*(T_shell_start + T_tube_start) "壁面平均初温 [K]";
  parameter SI.Temperature T_wall_start_vec[N - 1] =
    {0.5*((T_shell_in_start + (T_shell_out_start - T_shell_in_start)*(j - 0.5)/(N - 1))
      + (if counterCurrent then 
           T_tube_out_start + (T_tube_in_start - T_tube_out_start)*(j - 0.5)/(N - 1) 
         else 
           T_tube_in_start + (T_tube_out_start - T_tube_in_start)*(j - 0.5)/(N - 1))) for j in 1:N - 1}
    "壁面沿轴向（自壳程进口起）线性初温剖面，逆流/并流自动取向 [K]"
    annotation(Dialog(tab="初始化"));
  final parameter SI.MassFlowRate m_flow_shell_start = m_flow_shell_design/n_tubes "壳侧单管初始质量流量 [kg/s]";
  final parameter SI.MassFlowRate m_flow_tube_start = m_flow_tube_design/n_tubes "管侧单管初始质量流量 [kg/s]";
  parameter SI.Temperature T_shell_start_vec[N - 1] =
    {T_shell_in_start + (T_shell_out_start - T_shell_in_start)*(j - 0.5)/(N - 1) for j in 1:N - 1}
    "壳侧体心沿流向初始温度剖面（自壳程进口起，直接按温度初始化避免编译期焓反演） [K]"
    annotation(Dialog(tab="初始化"));
  parameter SI.Temperature T_tube_start_vec[N - 1] =
    {T_tube_in_start + (T_tube_out_start - T_tube_in_start)*(j - 0.5)/(N - 1) for j in 1:N - 1}
    "管侧体心沿流向初始温度剖面（自管程进口起） [K]"
    annotation(Dialog(tab="初始化"));

  //========= 四个 MSL 流体端口（原生立式固定管板管壳式：左壳侧上进下出、上下封头正中管侧底进顶出） =========
  Modelica.Fluid.Interfaces.FluidPort_a shell_in(redeclare package Medium = Medium_shell)
    "一次侧（壳程）进口：左上筒壁（紧贴上管板下方），550℃"
    annotation(Placement(
      transformation(origin={-100,44}, extent={{-10,-10},{10,10}}),
      iconTransformation(origin={-100,44}, extent={{-10,-10},{10,10}})));
  Modelica.Fluid.Interfaces.FluidPort_b shell_out(redeclare package Medium = Medium_shell)
    "一次侧（壳程）出口：左下筒壁（紧贴下管板上方），440℃"
    annotation(Placement(
      transformation(origin={-100,-44}, extent={{-10,-10},{10,10}}),
      iconTransformation(origin={-100,-44}, extent={{-10,-10},{10,10}})));
  Modelica.Fluid.Interfaces.FluidPort_a tube_in(redeclare package Medium = Medium_tube)
    "二次侧（管程）进口：下封头底端正中轴向进，430℃"
    annotation(Placement(
      transformation(origin={0,-100}, extent={{-10,-10},{10,10}}),
      iconTransformation(origin={0,-100}, extent={{-10,-10},{10,10}})));
  Modelica.Fluid.Interfaces.FluidPort_b tube_out(redeclare package Medium = Medium_tube)
    "二次侧（管程）出口：上封头顶端正中轴向出，530℃"
    annotation(Placement(
      transformation(origin={0,100}, extent={{-10,-10},{10,10}}),
      iconTransformation(origin={0,100}, extent={{-10,-10},{10,10}})));

  //========= 主体：壳侧 pipe_upwind（左↓）+ 径向壁（中）+ 索引配对 + 管侧 pipe_upwind（右↑） =========
  SFR_Stirling.Fluid.Pipes.pipe_upwind shell(
    N=N,
    redeclare package Medium = Medium_shell,
    L_total=L_total,
    height_ab=height_ab_shell,
    Dh(displayUnit="mm") = Dh_shell,
    A_cross=if useTrueShellFlowArea then A_shell_free/n_tubes_unit else pi*Dh_shell^2/4.0,
    P_heat=if correctShellArea then pi*D_tube_out else pi*Dh_shell,
    n_pipe=n_tubes,
    wallHeatTransfer=true,
    initFromEnthalpy=false,
    p_start=p_start,
    T_start=T_shell_start,
    useInitialProfile=useFluidProfileInit,
    T_start_vec=T_shell_start_vec,
    T_wall_start=T_wall_start,
    m_flow_start=m_flow_shell_start,
    CF_HeatTransfer=CF_HeatTransfer,
    momentumDynamics=momentumDynamics_shell,
    energyDynamics=energyDynamics_fluid,
    allowFlowReversal=allowFlowReversal)
    "一次侧壳程（一回路放射性钠，自上而下放热，新版一阶迎风 pipe_upwind）"
    annotation(Placement(transformation(origin={-56,0}, extent={{-12,-12},{12,12}}, rotation=-90)));

  SFR_Stirling.Fluid.Pipes.pipe_upwind tube(
    N=N,
    redeclare package Medium = Medium_tube,
    L_total=L_total,
    height_ab=height_ab_tube,
    Dh(displayUnit="mm") = Dh_tube,
    A_cross=pi*Dh_tube^2/4.0,
    P_heat=pi*Dh_tube,
    n_pipe=n_tubes,
    wallHeatTransfer=true,
    initFromEnthalpy=false,
    p_start=p_start,
    T_start=T_tube_start,
    useInitialProfile=useFluidProfileInit,
    T_start_vec=T_tube_start_vec,
    T_wall_start=T_wall_start,
    m_flow_start=m_flow_tube_start,
    CF_HeatTransfer=CF_HeatTransfer,
    momentumDynamics=momentumDynamics_tube,
    energyDynamics=energyDynamics_fluid,
    allowFlowReversal=allowFlowReversal)
    "二次侧管程（二回路中间钠，自下而上吸热，新版一阶迎风 pipe_upwind）"
    annotation(Placement(transformation(origin={56,0}, extent={{-12,-12},{12,12}}, rotation=90)));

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
    annotation(Placement(transformation(origin={-14,0}, extent={{-12,-12},{12,12}}, rotation=180)));

  SFR_Stirling.Thermal.HeatExchange.CounterFlowPair cf(
    n=N - 1,
    counterCurrent=counterCurrent)
    "索引配对（逆流时管侧第 i 段 ↔ 壁/壳侧第 n−(i−1) 段，保证同一轴向位置配对；并流为恒等）"
    annotation(Placement(transformation(origin={22,0}, extent={{-10,-10},{10,10}})));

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
  assert(abs(height_ab_shell) <= L_total + 1e-9 and abs(height_ab_tube) <= L_total + 1e-9, "IHX：高差绝对值 |height_ab| 不能大于管道总长 L_total", level=AssertionLevel.error);

  // -------- 四个 MSL 流体端口（原生立式 Diagram 正交连线） --------
  connect(shell.portA, shell_in)
    annotation(Line(points={{-56,12},{-56,44},{-100,44}}, color={0,127,255}));
  connect(shell.portB, shell_out)
    annotation(Line(points={{-56,-12},{-56,-44},{-100,-44}}, color={0,127,255}));
  connect(tube.portA, tube_in)
    annotation(Line(points={{56,-12},{56,-100},{0,-100}}, color={0,127,255}));
  connect(tube.portB, tube_out)
    annotation(Line(points={{56,12},{56,100},{0,100}}, color={0,127,255}));

  // -------- 热端口拓扑（port_a=管侧内表面，port_b=壳侧外表面） --------
  // 壳侧(左) → wall.port_b(左) — wall.port_a(右) → cf.port_a(左) — cf.port_b(右) → 管侧(右)
  connect(tube.wall, cf.port_b)
    annotation(Line(points={{51.44,0},{32,0}}, color={191,0,0}));
  connect(cf.port_a, wall.port_a)
    annotation(Line(points={{12,0},{-0.8,0}}, color={191,0,0}));
  connect(wall.port_b, shell.wall)
    annotation(Line(points={{-27.2,0},{-51.44,0}}, color={191,0,0}));

  // -------- 反向流预警（未启用 allowFlowReversal 时仅正向流有效） --------
  assert(allowFlowReversal or shell_in.m_flow > -1e-3*m_flow_shell_design, "IHX：壳侧出现反向流，当前未启用双向流（allowFlowReversal=false），结果可能无效", level=AssertionLevel.warning);
  assert(allowFlowReversal or tube_in.m_flow > -1e-3*m_flow_tube_design, "IHX：管侧出现反向流，当前未启用双向流（allowFlowReversal=false），结果可能无效", level=AssertionLevel.warning);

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
    Icon(coordinateSystem(preserveAspectRatio=false, extent={{-100,-100},{100,100}}, grid={2,2}), graphics={
      // 1. 管程顶/底轴向接管短节（tube_out 顶封头正中 {0,+100}，tube_in 底封头正中 {0,-100}）
      Rectangle(
        extent={{-11,100},{11,76}},
        lineColor={20,75,155},
        lineThickness=0.5,
        fillColor={96,178,246},
        fillPattern=FillPattern.VerticalCylinder),
      Rectangle(
        extent={{-11,-76},{11,-100}},
        lineColor={20,75,155},
        lineThickness=0.5,
        fillColor={48,142,232},
        fillPattern=FillPattern.VerticalCylinder),
      // 2. 壳程左侧壁进/出接管短节（shell_in {-100,+44}，shell_out {-100,-44}，位于上下全径管板之间）
      Rectangle(
        extent={{-100,53},{-60,35}},
        lineColor={135,35,20},
        lineThickness=0.5,
        fillColor={224,78,42},
        fillPattern=FillPattern.HorizontalCylinder),
      Rectangle(
        extent={{-100,-35},{-60,-53}},
        lineColor={135,35,20},
        lineThickness=0.5,
        fillColor={236,128,68},
        fillPattern=FillPattern.HorizontalCylinder),
      // 3. 立式不锈钢圆柱容器外壳（上下拱形封头 + 中间圆柱筒身）
      Rectangle(
        extent={{-68,86},{68,-86}},
        radius=26,
        lineColor={50,65,85},
        lineThickness=1.0,
        fillColor={165,178,194},
        fillPattern=FillPattern.Solid),
      // 4. 上/下封头蓝钠管箱（被上下全径管板与中间红钠壳腔彻底隔离）
      Rectangle(
        extent={{-60,80},{60,60}},
        radius=18,
        lineColor={25,85,165},
        lineThickness=0.35,
        fillColor={82,168,242},
        fillPattern=FillPattern.Solid),
      Rectangle(
        extent={{-60,-60},{60,-80}},
        radius=18,
        lineColor={25,85,165},
        lineThickness=0.35,
        fillColor={52,145,232},
        fillPattern=FillPattern.Solid),
      // 5. 中间暖红一次侧液钠壳腔（严密夹在上下全径管板 y=±58 之间，全方位包裹 4 根竖直管束）
      Rectangle(
        extent={{-62,58},{62,-58}},
        lineColor={145,45,25},
        lineThickness=0.45,
        fillColor={252,186,154},
        fillPattern=FillPattern.Solid),
      // 6. 三块水平交错弓形折流板（左-右-左，4 程壳侧横流，与壳程进出口严格匹配零穿板）
      Rectangle(
        extent={{-62,31},{34,27}},
        lineColor={75,90,108},
        lineThickness=0.25,
        fillColor={145,158,174},
        fillPattern=FillPattern.Solid),
      Rectangle(
        extent={{-34,2},{62,-2}},
        lineColor={75,90,108},
        lineThickness=0.25,
        fillColor={145,158,174},
        fillPattern=FillPattern.Solid),
      Rectangle(
        extent={{-62,-27},{34,-31}},
        lineColor={75,90,108},
        lineThickness=0.25,
        fillColor={145,158,174},
        fillPattern=FillPattern.Solid),
      // 7. 4 根贯穿上下管板的竖直 AISI 316 换热管束（灰钢管壁 + 内部蓝钠芯，被红钠壳腔包裹）
      Rectangle(extent={{-39,63},{-27,-63}}, lineColor={58,72,90}, lineThickness=0.4, fillColor={160,174,190}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-36,65},{-30,-65}}, lineColor={30,95,180}, lineThickness=0.25, fillColor={66,156,240}, fillPattern=FillPattern.VerticalCylinder),
      Rectangle(extent={{-17,63},{-5,-63}}, lineColor={58,72,90}, lineThickness=0.4, fillColor={160,174,190}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-14,65},{-8,-65}}, lineColor={30,95,180}, lineThickness=0.25, fillColor={66,156,240}, fillPattern=FillPattern.VerticalCylinder),
      Rectangle(extent={{5,63},{17,-63}}, lineColor={58,72,90}, lineThickness=0.4, fillColor={160,174,190}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{8,65},{14,-65}}, lineColor={30,95,180}, lineThickness=0.25, fillColor={66,156,240}, fillPattern=FillPattern.VerticalCylinder),
      Rectangle(extent={{27,63},{39,-63}}, lineColor={58,72,90}, lineThickness=0.4, fillColor={160,174,190}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{30,65},{36,-65}}, lineColor={30,95,180}, lineThickness=0.25, fillColor={66,156,240}, fillPattern=FillPattern.VerticalCylinder),
      // 8. 上/下两块全径不锈钢管板（焊满筒体全宽 x=-68..+68，严格隔绝壳程与管箱）
      Rectangle(
        extent={{-68,64},{68,58}},
        lineColor={45,60,80},
        lineThickness=0.5,
        fillColor={125,140,158},
        fillPattern=FillPattern.Solid),
      Rectangle(
        extent={{-68,-58},{68,-64}},
        lineColor={45,60,80},
        lineThickness=0.5,
        fillColor={125,140,158},
        fillPattern=FillPattern.Solid),
      // 9. 壳程 DashDot 蛇形流线（4 程严格走过折流板开口窗正中，零穿板）+ 精简进/出口红箭头
      Line(
        points={{-64,44},{48,44},{48,14.5},{-48,14.5},{-48,-14.5},{48,-14.5},{48,-44},{-64,-44}},
        color={190,38,18},
        pattern=LinePattern.DashDot,
        thickness=0.65),
      Polygon(
        points={{-71,44},{-85,50},{-85,38},{-71,44}},
        lineColor={135,25,10},
        fillColor={205,45,20},
        fillPattern=FillPattern.Solid),
      Polygon(
        points={{-85,-44},{-71,-38},{-71,-50},{-85,-44}},
        lineColor={135,25,10},
        fillColor={205,45,20},
        fillPattern=FillPattern.Solid),
      // 10. 管程精简白色向上逆流箭头（中间双管 + 顶/底管箱封头内正中，避开端口圆不遮挡）
      Polygon(
        points={{-11,24},{-17,10},{-13.5,10},{-13.5,-24},{-8.5,-24},{-8.5,10},{-5,10},{-11,24}},
        lineColor={15,55,115},
        lineThickness=0.25,
        fillColor={255,255,255},
        fillPattern=FillPattern.Solid),
      Polygon(
        points={{11,24},{5,10},{8.5,10},{8.5,-24},{13.5,-24},{13.5,10},{17,10},{11,24}},
        lineColor={15,55,115},
        lineThickness=0.25,
        fillColor={255,255,255},
        fillPattern=FillPattern.Solid),
      Polygon(
        points={{0,77},{-7,66},{7,66},{0,77}},
        lineColor={15,55,115},
        fillColor={255,255,255},
        fillPattern=FillPattern.Solid),
      Polygon(
        points={{0,-66},{-7,-77},{7,-77},{0,-66}},
        lineColor={15,55,115},
        fillColor={255,255,255},
        fillPattern=FillPattern.Solid),
      // 11. 右侧正立水平文字标注（rotation=0 永不歪倒，且右侧无接管不压线）
      Text(
        extent={{74,24},{150,2}},
        lineColor={0,0,128},
        textString="%name",
        textColor={0,0,128}),
      Text(
        extent={{74,-4},{150,-26}},
        lineColor={55,75,105},
        textString="IHX",
        textColor={55,75,105})}),
    Documentation(info="<html>
<h4>模型定位</h4>
<p>直管管壳式中间热交换器（IHX）分节段一维模型。一次侧（一回路放射性钠）走<b>壳程</b>放热，二次侧（二回路中间钠）走<b>管程</b>吸热；
默认逆流（<code>counterCurrent=true</code>），可切并流。两侧流体通道直接内置新版一阶迎风体心有限体积管道 <code>SFR_Stirling.Fluid.Pipes.pipe_upwind</code>（预设 N=40 即 Nw=39 个体心控制体、<code>useFluidProfileInit=true</code>，低流量无奇偶振荡、支持壳侧真实净流通面积解耦与双向流）。顶层参数 <code>energyDynamics_fluid</code>、<code>allowFlowReversal</code>、<code>useFluidProfileInit</code> 直接透传至两侧 <code>pipe_upwind</code>。
径向壁面为可替换的 <code>Wall</code>（默认 <code>WallConduction</code>：积分热导率 + 单节点集总热容，可选 <code>nR</code> 分层与污垢热阻），
壁材为可替换包 <code>WallMaterial</code>（默认 <code>Steel316_IAEA</code> 奥氏体不锈钢变物性）。零 TY 依赖。</p>

<h4>拓扑与端口连接（原生立式固定管板管壳式：左壳侧上进下出、上下封头正中管侧底进顶出）</h4>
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
<code>deductDowncomer=true</code> 时扣中心下降管（默认 0.110 m，Dh≈0.01554 m），<code>false</code> 回到老基准 Dh≈0.01777 m；</li>
<li>高差接口：<code>height_ab_shell</code>（壳侧 z_in − z_out，默认 0.0 m；立式自上而下取正）与 <code>height_ab_tube</code>（逆流默认取 −height_ab_shell，并流同号，可手动覆盖），满足 |height_ab| ≤ L_total，透传至两侧 <code>pipe_upwind</code>。启用非零高差时须保证所在闭合回路 ΣΔz = 0。</li>
</ul>

<h4>传热口径</h4>
<p>两侧 <code>pipe_upwind</code> 传热 Q = CF·γ·Nt·P_heat·L·ΔT，换热周长 <code>P_heat</code> 与流通截面积 <code>A_cross</code> 独立解耦：
<code>correctShellArea=true</code> 时壳侧取管外周长 π·D_out（真实传热面），管侧取 π·Dh_tube；两侧均传入纯 <code>CF_HeatTransfer</code>（默认 1.0）。
<code>useTrueShellFlowArea=true</code> 时壳侧采用真实单管净流通面积 A_shell_free/n_tubes_unit，流速、雷诺数与流体容积均为真实物理口径。</p>

<h4>初始化稳健化</h4>
<ul>
<li>壁能量默认 FixedInitial，壁温取沿轴线性剖面（T_wall_start_vec，逆流时自动反向），初始系统显式；</li>
<li>两侧 <code>pipe_upwind</code> 设 <code>initFromEnthalpy=false</code> 与 <code>useFluidProfileInit=true</code>，直接按沿轴线性温度剖面初始化，避开编译期变物性焓反演，大网格（含 N=100）t=0 秒级收敛。</li>
</ul>

<h4>诊断输出</h4>
<ul>
<li>焓差法功率 Q_shell_h / Q_tube_h；Q_net_h=Q_shell_h−Q_tube_h 仅在稳态下≈0（瞬态等于系统总贮能变化率，不是守恒误差），稳态验收用 Q_net_rel；
Q_closure_err=Q_net_h−Q_wall_storage−Q_fluid_storage 为任意时刻有效的瞬时残差（应≈0；Q_fluid_storage=各通道控制方程实际计入的储能率，E_fluid_inventory 仅作库存观察）；瞬态积分闭合用 Q_fluid_storage 与 Q_wall_storage 积分核查；UA_limit_configured 为含壁导热与污垢的配置总热导上限；Q_couple_err 为壳侧 pipe–壁耦合残差；</li>
<li>T_shell_profile / T_tube_profile / T_tube_aligned / T_wall_profile 轴向剖面；</li>
<li>LMTD（lmtd_valid=false 表示端差&lt;1e-3 K 或温度交叉，LMTD/UA_eff/ε 被钳位不可信）、UA_eff、ε、NTU_series、Q_NTU_pred / Q_NTU_dev_rel（ε-NTU 解析近似）；</li>
<li>UA_series（含污垢）、G_wall_limit；热阻占比 R_shell/R_tube/R_wall/R_foul_fraction（总量口径，分母=壳对流+管对流+壁金属+污垢四项之和，和为 1）、Re_shell_avg / Re_tube_avg。</li>
</ul>

<h4>设计口径说明（有效管长物理标定）</h4>
<p>在 550/440↔430/530℃（LMTD=14.43 K）小温差、40 MW 额定换热工况下，若取短管尺寸（φ16×1.2、L=2.0 m、n=1440），316 不锈钢管壁导热上限（2.36 MW/K）低于所需 UA（2.77 MW/K），仅调整对流换热乘子 CF 无法物理可达。
本模型保持真实 316 不锈钢径向壁阻与纯物理乘子 CF=1.0，将默认有效换热管长标定为 <code>L_total=5.62 m</code>（默认迎风通道 N=40 在 40 MW 闭合工况下精准对齐 440.00℃ 堆芯入口基准）；如需进行 L=2.0 m 短管对照，可在参数面板直接改回 <code>L_total=2.0</code>。</p>

<h4>使用说明</h4>
<p>两侧入口接 MassFlowSource_T（锁流量与入口温度），出口接 Boundary_pT（定压）；可用 <code>allowFlowReversal=true</code> 启用两侧 <code>pipe_upwind</code> 双向流（壁面配对仍按正向流设计）。
稳态可用 energyDynamics=SteadyState 或短时间动态松弛；瞬态用默认 FixedInitial。</p>
</html>"));
end IHX;