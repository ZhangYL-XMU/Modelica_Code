within SFR_Stirling.Thermal.Wall;
model WallConduction
  "圆柱壁径向积分热导率传热模型（支持 nR=1 单节点半壁积分精确与 nR>=2 几何中点圆柱分层有限体积；区分污垢表面与金属表面温度；仅径向导热，零外部依赖）"
  import SI = Modelica.Units.SI;
  import Modelica.Constants;
  import Modelica.Fluid.Types.Dynamics;
  extends PartialRadialWall;

  //========= 径向离散派生几何参数（任意 nR>=1 严格满足对数热阻望远镜相消与体积/质量守恒） =========
  final parameter SI.Length dr_ring = (r_out - r_in)/nR "单环径向等厚度 [m]";
  final parameter SI.Length r_face[nR + 1] =
    {r_in + (j - 1)*dr_ring for j in 1:nR + 1}
    "各环界面半径（r_face[1]=r_in，r_face[nR+1]=r_out）[m]";
  final parameter SI.Length r_mid[nR] =
    {sqrt(r_face[j]*r_face[j + 1]) for j in 1:nR}
    "各环几何中点节点半径 sqrt(r_{j-1}*r_j)（使每环内外半层对数热阻精确相等）[m]";
  final parameter Real ln_r_ratio = Modelica.Math.log(r_out/r_in)
    "整壁径向对数比 ln(r_out/r_in)";
  final parameter Real ln_in_half = Modelica.Math.log(r_mid[1]/r_in)
    "内金属表面至第 1 节点径向对数比（nR=1 时精确等于 0.5*ln(r_out/r_in)）";
  final parameter Real ln_out_half = Modelica.Math.log(r_out/r_mid[nR])
    "第 nR 节点至外金属表面径向对数比（nR=1 时精确等于 0.5*ln(r_out/r_in)）";
  final parameter Real ln_mid_step[max(nR - 1, 1)] =
    if nR > 1 then
      {Modelica.Math.log(r_mid[min(j + 1, nR)]/r_mid[j]) for j in 1:max(nR - 1, 1)}
    else
      {1.0}
    "相邻径向节点间对数比（nR=1 时占位 {1.0} 避免空数组推导）";
  final parameter SI.Volume V_ring[nR] =
    {n_tubes*Constants.pi*(r_face[j + 1]^2 - r_face[j]^2)*(L_total/N) for j in 1:nR}
    "单轴向段各径向环总容积（含 n_tubes 缩放，和精确等于 V_wall[i]）[m3]";
  final parameter SI.Mass m_ring[nR] = V_ring*Material.rho_ref
    "单轴向段各径向环锁定参考质量（按 Material.rho_ref 固定，防变密度导致质量不守恒）[kg]";
  final parameter Real w_vol[nR] =
    {(r_face[j + 1]^2 - r_face[j]^2)/(r_out^2 - r_in^2) for j in 1:nR}
    "各径向环体积加权系数（和恒为 1）";
  final parameter SI.Area A_in_seg = 2*Constants.pi*r_in*(L_total/N)*n_tubes
    "单轴向段管侧内表面总面积 [m2]";
  final parameter SI.Area A_out_seg = 2*Constants.pi*r_out*(L_total/N)*n_tubes
    "单轴向段壳侧外表面总面积 [m2]";
  final parameter SI.ThermalResistance R_f_in_seg = R_foul_in/A_in_seg
    "单轴向段内壁污垢热阻 [K/W]";
  final parameter SI.ThermalResistance R_f_out_seg = R_foul_out/A_out_seg
    "单轴向段外壁污垢热阻 [K/W]";
  final parameter SI.Temperature T_nodes_start[N, nR] =
    {fill(T_start_vec[i], nR) for i in 1:N}
    "各轴向段各径向节点初始温度矩阵 [K]";

  //========= 金属表面温度与径向节点温度状态 =========
  SI.Temperature T_metal_a[N](start=T_start_vec)
    "管侧金属内表面温度（扣除内污垢热阻后；R_foul_in=0 时恒等于 port_a.T）[K]";
  SI.Temperature T_metal_b[N](start=T_start_vec)
    "壳侧金属外表面温度（扣除外污垢热阻后；R_foul_out=0 时恒等于 port_b.T）[K]";
  SI.Temperature T_nodes[N, nR](start=T_nodes_start, each stateSelect=StateSelect.prefer)
    "每轴向段径向节点温度（j=1 靠内表面 r_in，j=nR 靠外表面 r_out）[K]";

protected
  SI.HeatCapacity C_ring[N, nR] "各轴向段各径向环热容 [J/K]";
  SI.HeatFlowRate Q_net[N, nR] "各径向环净流入热流 [W]";
  SI.HeatFlowRate Q_rad[N, nR - 1] "相邻径向环间导热流（j -> j+1 为正）[W]";
  SI.ThermalConductivity lambda_bar_raw[N] "未经 homotopy 包装的金属整壁积分平均热导率 [W/(m.K)]";
  SI.Temperature T_node_max[N] "每轴向段径向节点最高温 [K]";

equation
  assert(r_out > r_in and r_in > 0,
    "WallConduction: 管壁半径必须满足 r_out > r_in > 0");
  assert(L_total > 0,
    "WallConduction: 壁总长度 L_total 必须大于 0");
  assert(includeWallConduction or nR == 1,
    "WallConduction: includeWallConduction=false 退化无壁阻模式仅支持 nR=1");

  for i in 1:N loop
    // 污垢层压降关系：严格区分流体侧端口表面温度（port_a/b.T）与金属表面温度（T_metal_a/b）
    // R_foul=0 时 R_f_*_seg=0，自动退化为 T_metal_a = port_a.T、T_metal_b = port_b.T
    port_a[i].T - T_metal_a[i] = R_f_in_seg*port_a[i].Q_flow;
    port_b[i].T - T_metal_b[i] = R_f_out_seg*port_b[i].Q_flow;

    // 金属整壁积分平均热导率与纯金属壁整壁导热热导（基于金属表面温度 T_metal_a/b）
    lambda_bar_raw[i] = if useConstantProperties then Material.k_ref
      else Material.lambdaBar(T_metal_a[i], T_metal_b[i]);
    lambda_bar[i] = if useConstantProperties then Material.k_ref
      elseif useHomotopy then
        homotopy(actual=lambda_bar_raw[i], simplified=Material.k(T_start_vec[i]))
      else lambda_bar_raw[i];
    G_wall[i] = 2*Constants.pi*L[i]*lambda_bar[i]*n_tubes/ln_r_ratio;

    // 金属内部径向导热方程（nR=1 与 nR>=2 均采用几何中点半壁/逐环积分热导率）
    if not includeWallConduction then
      // 退化模式：无金属导热热阻（仅支持 nR=1；保留外侧串联污垢热阻）
      T_metal_a[i] = T_nodes[i, 1];
      T_metal_b[i] = T_nodes[i, 1];
      Q_net[i, 1] = port_a[i].Q_flow + port_b[i].Q_flow;
    elseif nR == 1 then
      // 单节点精确模式：内外半壁各自采用局部积分平均热导率 lambdaBar(T_metal_a, T_m) 与 lambdaBar(T_metal_b, T_m)
      // 因 ln_in_half = ln_out_half = 0.5*ln(r_out/r_in)，稳态 Q_a = -Q_b 时 Kint(T_m) 严格相消，
      // 10^-16 精确还原圆柱径向变物性解析解，且瞬态两半壁变物性严格精确
      port_a[i].Q_flow = (2*Constants.pi*L[i]*n_tubes*(
        if useConstantProperties then Material.k_ref
        elseif useHomotopy then
          homotopy(actual=Material.lambdaBar(T_metal_a[i], T_nodes[i, 1]),
                   simplified=Material.k(T_start_vec[i]))
        else
          Material.lambdaBar(T_metal_a[i], T_nodes[i, 1]))/ln_in_half)
        *(T_metal_a[i] - T_nodes[i, 1]);
      port_b[i].Q_flow = (2*Constants.pi*L[i]*n_tubes*(
        if useConstantProperties then Material.k_ref
        elseif useHomotopy then
          homotopy(actual=Material.lambdaBar(T_metal_b[i], T_nodes[i, 1]),
                   simplified=Material.k(T_start_vec[i]))
        else
          Material.lambdaBar(T_metal_b[i], T_nodes[i, 1]))/ln_out_half)
        *(T_metal_b[i] - T_nodes[i, 1]);
      Q_net[i, 1] = port_a[i].Q_flow + port_b[i].Q_flow;
    else
      // 多节点圆柱有限体积模式（nR >= 2）：几何中点对数热阻 + 逐段积分热导率
      // 稳态全链对数项与 Kint(T) 严格望远镜相消，与 nR=1 解析解保持机器精度一致
      port_a[i].Q_flow = (2*Constants.pi*L[i]*n_tubes*(
        if useConstantProperties then Material.k_ref
        elseif useHomotopy then
          homotopy(actual=Material.lambdaBar(T_metal_a[i], T_nodes[i, 1]),
                   simplified=Material.k(T_start_vec[i]))
        else
          Material.lambdaBar(T_metal_a[i], T_nodes[i, 1]))/ln_in_half)
        *(T_metal_a[i] - T_nodes[i, 1]);
      port_b[i].Q_flow = (2*Constants.pi*L[i]*n_tubes*(
        if useConstantProperties then Material.k_ref
        elseif useHomotopy then
          homotopy(actual=Material.lambdaBar(T_metal_b[i], T_nodes[i, nR]),
                   simplified=Material.k(T_start_vec[i]))
        else
          Material.lambdaBar(T_metal_b[i], T_nodes[i, nR]))/ln_out_half)
        *(T_metal_b[i] - T_nodes[i, nR]);

      for j in 1:nR - 1 loop
        Q_rad[i, j] = (2*Constants.pi*L[i]*n_tubes*(
          if useConstantProperties then Material.k_ref
          elseif useHomotopy then
            homotopy(actual=Material.lambdaBar(T_nodes[i, j], T_nodes[i, j + 1]),
                     simplified=Material.k(T_start_vec[i]))
          else
            Material.lambdaBar(T_nodes[i, j], T_nodes[i, j + 1]))/ln_mid_step[j])
          *(T_nodes[i, j] - T_nodes[i, j + 1]);
      end for;

      Q_net[i, 1] = port_a[i].Q_flow - Q_rad[i, 1];
      for j in 2:nR - 1 loop
        Q_net[i, j] = Q_rad[i, j - 1] - Q_rad[i, j];
      end for;
      Q_net[i, nR] = Q_rad[i, nR - 1] + port_b[i].Q_flow;
    end if;

    // 逐环热容与能量守恒（锁定参考质量 m_ring，杜绝质量不守恒）
    for j in 1:nR loop
      C_ring[i, j] = m_ring[j]*(if useConstantProperties then Material.cp_ref else Material.cp(T_nodes[i, j]));
      if energyDynamics == Dynamics.SteadyState then
        0 = Q_net[i, j];
      else
        C_ring[i, j]*der(T_nodes[i, j]) = Q_net[i, j];
      end if;
    end for;

    // 每轴向段汇总观测
    C_wall[i] = sum(C_ring[i, :]);
    T_m[i] = sum(w_vol[j]*T_nodes[i, j] for j in 1:nR);
    T_a[i] = port_a[i].T;
    T_b[i] = port_b[i].T;
    Q_a[i] = port_a[i].Q_flow;
    Q_b[i] = port_b[i].Q_flow;
    T_node_max[i] = max(T_nodes[i, :]);
  end for;

  // 全壁标量诊断汇总
  G_wall_total = sum(G_wall);
  C_wall_total = sum(C_wall);
  Q_a_total = sum(Q_a);
  Q_b_total = sum(Q_b);
  T_wall_avg = sum(T_m)/N;
  T_wall_max = max(max(T_node_max), max(max(T_a), max(T_b)));

initial equation
  if energyDynamics == Dynamics.FixedInitial then
    for i in 1:N loop
      for j in 1:nR loop
        T_nodes[i, j] = T_start_vec[i];
      end for;
    end for;
  elseif energyDynamics == Dynamics.SteadyStateInitial then
    for i in 1:N loop
      for j in 1:nR loop
        der(T_nodes[i, j]) = 0;
      end for;
    end for;
  end if;

  annotation(
    __MWORKS(version="26.1.3"),
    defaultComponentName="wall",
    Icon(coordinateSystem(extent={{-100,-100},{100,100}}, grid={2,2}), graphics={
      Rectangle(extent={{-30,100},{30,-100}}, lineColor={0,0,0}, fillColor={192,192,192}, fillPattern=FillPattern.Solid),
      Rectangle(extent={{-20,100},{20,-100}}, lineColor={0,0,0}, fillColor={255,255,255}, fillPattern=FillPattern.HorizontalCylinder),
      Text(extent={{-150,-90},{150,-60}}, lineColor={0,0,255}, textString="%name"),
      Text(extent={{-90,60},{90,30}}, lineColor={0,0,255}, textString="WallConduction"),
      Text(extent={{-90,-30},{90,-60}}, lineColor={0,0,255}, textString="N=%N, nR=%nR, nt=%n_tubes")}),
    Documentation(info="<html>
<h4>功能与架构</h4>
<p>圆柱壁径向<b>积分热导率</b>传热组件（仅径向导热，不含轴向导热），继承自 <code>PartialRadialWall</code>，
零外部依赖（纯 MSL 4.0.0），默认壁材为 <code>Steel316_IAEA</code>（IAEA-THPH 2008 AISI 316）。</p>
<ul>
<li><b><code>nR = 1</code>（默认）</b>：内外半壁各自采用局部积分热导率 <code>lambdaBar(T_metal_a, T_m)</code> 与
<code>lambdaBar(T_metal_b, T_m)</code>，几何中点 <code>r_mid = sqrt(r_in*r_out)</code> 保证稳态 <code>Kint(T_m)</code> 精确相消，
同时瞬态两半壁变物性精确；</li>
<li><b><code>nR &gt;= 2</code></b>：等厚分环、节点取几何中点 <code>r_mid[j] = sqrt(r_{j-1}*r_j)</code>，
逐环对数热阻 + 逐段积分热导率 <code>lambdaBar</code>，稳态全链望远镜相消仍严格等于解析解；</li>
<li><b>污垢与金属表面温度解耦</b>：显式区分端口外表面温度 <code>port_a/b.T</code> 与金属表面温度 <code>T_metal_a/b</code>
（<code>port.T - T_metal = R_f_seg * port.Q_flow</code>），金属导热物性严格按 <code>T_metal_a/b</code> 计算；
即使 <code>includeWallConduction=false</code> 仍保留外侧污垢热阻串联；</li>
<li><b>质量与能量守恒</b>：各环质量锁定为 <code>V_ring[j]*Material.rho_ref</code>；<code>useConstantProperties=true</code>
同步冻结比热 <code>cp_ref</code> 与热导率 <code>k_ref</code>；</li>
<li><b>全 4 态初始化</b>：完整支持 <code>FixedInitial</code>、<code>SteadyStateInitial</code>、<code>DynamicFreeInitial</code>、<code>SteadyState</code>，
支持沿轴初值向量 <code>T_start_vec[N]</code> 与可选 <code>useHomotopy</code> 初始化辅助。</li>
</ul>
</html>"));
end WallConduction;
