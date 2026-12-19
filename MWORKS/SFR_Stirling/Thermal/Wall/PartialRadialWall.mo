within SFR_Stirling.Thermal.Wall;
partial model PartialRadialWall
  "圆柱壁径向传热统一接口基类（供 IHX 等换热器以 replaceable model Wall 复用）：port_a=管侧内表面 r_in，port_b=壳侧外表面 r_out"
  import SI = Modelica.Units.SI;
  import Modelica.Constants;
  import Modelica.Fluid.Types.Dynamics;
  import Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a;
  import Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b;

  //========= 壁材（可替换包，零外部依赖） =========
  replaceable package Material = SFR_Stirling.Thermal.Wall.Materials.Steel316_IAEA
    constrainedby SFR_Stirling.Thermal.Wall.Materials.PartialWallMaterial
    "壁材物性包（默认 IAEA-THPH 2008 AISI 316；可换 Steel316L / Steel316L_NIST / SS304_TRACE / HT9 / Tabulated）"
    annotation(choicesAllMatching=true, Dialog(tab="材料"));

  //========= 几何与离散 =========
  parameter Integer N(min=1) = 19 "轴向分段数（= 相连 pipe 的 Nw = pipe.N - 1）"
    annotation(Dialog(tab="几何"));
  parameter Integer n_tubes(min=1) = 1 "并联管数（热导、热容与端口热流均按总管束口径缩放）"
    annotation(Dialog(tab="几何"));
  parameter SI.Length r_in = 0.0068 "管壁内半径（m，管侧表面 port_a）"
    annotation(Dialog(tab="几何"));
  parameter SI.Length r_out = 0.008 "管壁外半径（m，壳侧表面 port_b）"
    annotation(Dialog(tab="几何"));
  parameter SI.Length L_total = 2.0 "壁总有效长度（m）"
    annotation(Dialog(tab="几何"));
  parameter Integer nR(min=1) = 1 "径向节点数（1=积分热导率单节点精确解析；>=2=几何中点圆柱分层有限体积）"
    annotation(Dialog(tab="几何"));

  //========= 初始化与动态 =========
  parameter SI.Temperature T_start = 763.15 "壁面标量默认初始温度 [K]"
    annotation(Dialog(tab="初始化"));
  parameter SI.Temperature T_start_vec[N] = fill(T_start, N)
    "每轴向段壁面初始温度分布向量 [K]（默认全段取 T_start，可由 IHX 传入沿轴线性分布）"
    annotation(Dialog(tab="初始化"));
  parameter Dynamics energyDynamics = Dynamics.FixedInitial
    "壁面能量平衡与初始化形式（支持 FixedInitial / SteadyStateInitial / DynamicFreeInitial / SteadyState）"
    annotation(Dialog(tab="初始化"));
  parameter Boolean useHomotopy = false
    "=true：在非线性初始化中启用 homotopy(actual=lambdaBar, simplified=k(T_start_vec)) 辅助收敛"
    annotation(Dialog(tab="初始化"));

  //========= 模型结构与扩展选项 =========
  parameter Boolean includeWallConduction = true
    "=true：含径向积分热导率壁阻；=false：退化纯热容耦合（仅支持 nR=1，两侧同温）"
    annotation(Dialog(tab="模型结构"));
  parameter Boolean useConstantProperties = false
    "=true：比热与导热率均冻结为参考常值 Material.cp_ref / Material.k_ref；=false：变物性 Material.cp(T) 与 Material.lambdaBar（质量始终按 rho_ref 锁定守恒）"
    annotation(Dialog(tab="模型结构"));
  parameter Real R_foul_in(unit="m2.K/W", min=0) = 0.0
    "管侧内表面污垢热阻 [m2.K/W]（洁净钠默认 0）"
    annotation(Dialog(tab="模型结构"));
  parameter Real R_foul_out(unit="m2.K/W", min=0) = 0.0
    "壳侧外表面污垢热阻 [m2.K/W]（洁净钠默认 0）"
    annotation(Dialog(tab="模型结构"));

  //========= 热端口（带显式温度 start 初值） =========
  HeatPort_a port_a[N](T(start=T_start_vec)) "管侧内表面（r_in）热端口，热流流入壁为正"
    annotation(Placement(transformation(origin={-110,0}, extent={{-10,-10},{10,10}}),
      iconTransformation(origin={-110,0}, extent={{-10,-10},{10,10}})));
  HeatPort_b port_b[N](T(start=T_start_vec)) "壳侧外表面（r_out）热端口，热流流入壁为正"
    annotation(Placement(transformation(origin={110,0}, extent={{10,-10},{-10,10}}),
      iconTransformation(origin={110,0}, extent={{10,-10},{-10,10}})));

  //========= 派生几何参数 =========
  final parameter SI.Length L[N] = fill(L_total/N, N) "每轴向段长度 [m]";
  final parameter SI.Volume V_wall[N] = fill(n_tubes*Constants.pi*(r_out^2 - r_in^2)*(L_total/N), N)
    "每轴向段壁体总容积（含 n_tubes 缩放）[m3]";

  //========= 统一观测变量 =========
  SI.Temperature T_m[N](start=T_start_vec) "每轴向段体积加权平均壁温（nR=1 时即中央壁温节点）[K]";
  SI.Temperature T_a[N](start=T_start_vec) "管侧内表面壁温（= port_a.T）[K]";
  SI.Temperature T_b[N](start=T_start_vec) "壳侧外表面壁温（= port_b.T）[K]";
  SI.ThermalConductivity lambda_bar[N] "每段整壁积分平均热导率 [W/(m.K)]";
  SI.ThermalConductance G_wall[N] "每段纯金属壁整壁导热热导（含 n_tubes）[W/K]";
  SI.HeatCapacity C_wall[N] "每段壁体总热容（含 n_tubes）[J/K]";
  SI.HeatFlowRate Q_a[N] "port_a 侧流入壁的热流（流入为正）[W]";
  SI.HeatFlowRate Q_b[N] "port_b 侧流入壁的热流（流入为正）[W]";
  SI.ThermalConductance G_wall_total "全长纯金属壁总导热热导 [W/K]";
  SI.HeatCapacity C_wall_total "全长壁体总热容 [J/K]";
  SI.HeatFlowRate Q_a_total "管侧总入壁热流 [W]";
  SI.HeatFlowRate Q_b_total "壳侧总入壁热流 [W]";
  SI.Temperature T_wall_avg "全壁平均温度 [K]";
  SI.Temperature T_wall_max "全壁最高温度（含内外表面与径向节点）[K]";

  annotation(
    __MWORKS(version="26.1.3"),
    Icon(coordinateSystem(extent={{-100,-100},{100,100}}, grid={2,2}), graphics={
      Rectangle(extent={{-30,100},{30,-100}}, lineColor={0,0,0}, fillColor={192,192,192}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-20,100},{20,-100}}, lineColor={0,0,0}, fillColor={255,255,255}, fillPattern=FillPattern.HorizontalCylinder),
      Text(extent={{-150,-90},{150,-60}}, lineColor={0,0,255}, textString="%name")}),
    Documentation(info="<html>
<p>径向圆柱壁面传热组件的统一抽象基类，定义了端口（<code>port_a</code>=管侧内表面 <code>r_in</code>，
<code>port_b</code>=壳侧外表面 <code>r_out</code>）、几何/初始化参数、可替换材料包 <code>Material</code>
以及标准观测变量，供 <code>IHX</code> 等换热器顶层以 <code>replaceable model Wall constrainedby PartialRadialWall</code> 复用。</p>
</html>"));
end PartialRadialWall;
