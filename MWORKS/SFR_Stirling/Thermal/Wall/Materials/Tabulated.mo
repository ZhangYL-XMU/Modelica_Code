within SFR_Stirling.Thermal.Wall.Materials;
package Tabulated
  "通用查表壁材基包：由 (T_table, k_table/rho_table/cp_table) 构造分段线性 k(T) 与 C1 连续分段二次 Kint(T)，正则化 lambdaBar 且无 print 刷屏"
  import SI = Modelica.Units.SI;
  extends PartialWallMaterial(
    T_min = 300.0,
    T_max = 1700.0,
    T_ref = 773.15,
    T_floor = 250.0,
    rho_ref = 7735.304,
    cp_ref = 565.602,
    k_ref = 21.394);

  // 默认采样表取 IAEA-THPH 2008 AISI 316（300-1700 K 每 200 K），可直接运行并与 Steel316_IAEA 校验；
  // 扩展自定义材料时在子类中 extends Tabulated(T_table=..., rho_table=..., cp_table=..., k_table=...) 即可。
  constant Real T_table[:] = {300.0, 500.0, 700.0, 900.0, 1100.0, 1300.0, 1500.0, 1700.0}
    "温度节点表（严格单调递增，至少 2 点）[K]";
  constant Real rho_table[:] = {7954.225, 7863.815, 7770.290, 7673.649, 7573.893, 7471.021, 7365.035, 7255.933}
    "对应密度表（正值）[kg/m3]";
  constant Real cp_table[:] = {502.2, 529.0, 555.8, 582.6, 609.4, 636.2, 663.0, 689.8}
    "对应定压比热表（正值）[J/(kg.K)]";
  constant Real k_table[:] = {13.961, 17.103, 20.245, 23.387, 26.529, 29.671, 32.813, 35.955}
    "对应热导率表（正值）[W/(m.K)]";

  function interpLinear "内部辅助：分段线性插值（C0 连续），表外按端点常值平滑夹持"
    input Real x;
    input Real xs[:];
    input Real ys[:];
    output Real y;
  protected
    Integer n;
    Integer i;
  algorithm
    n := size(xs, 1);
    assert(n >= 2 and size(ys, 1) == n, "Tabulated.interpLinear: 查表长度必须 >= 2 且一致");
    for m in 1:n - 1 loop
      assert(xs[m + 1] > xs[m], "Tabulated.interpLinear: T_table 必须严格单调递增");
    end for;
    if x <= xs[1] then
      y := ys[1];
    elseif x >= xs[n] then
      y := ys[n];
    else
      i := 1;
      while i < n - 1 and x > xs[i + 1] loop
        i := i + 1;
      end while;
      y := ys[i] + (ys[i + 1] - ys[i])*(x - xs[i])/(xs[i + 1] - xs[i]);
    end if;
    annotation(Inline=true, smoothOrder=0);
  end interpLinear;

  redeclare function extends rho
    "密度：分段线性插值（C0 连续），表外端点夹持 [kg/m3]"
  algorithm
    d := interpLinear(T, T_table, rho_table);
    annotation(Inline=true, smoothOrder=0);
  end rho;

  redeclare function extends cp
    "定压比热：分段线性插值（C0 连续），表外端点夹持 [J/(kg.K)]"
  algorithm
    c := interpLinear(T, T_table, cp_table);
    annotation(Inline=true, smoothOrder=0);
  end cp;

  redeclare function extends k
    "热导率：分段线性插值（C0 连续），表外按端点常值夹持，全实数域严格正定 [W/(m.K)]"
  algorithm
    lambda := interpLinear(T, T_table, k_table);
    annotation(Inline=true, smoothOrder=0);
  end k;

  redeclare function extends Kint
    "积分热导率：分段线性 k(T) 的精确分段二次积分（全实数域 C1 连续且严格满足 dKint/dT == k(T) > 0）[W/m]"
  protected
    Integer n;
    Integer i;
    Real acc;
    Real dT;
    Real slope;
  algorithm
    n := size(T_table, 1);
    assert(n >= 2 and size(k_table, 1) == n, "Tabulated.Kint: T_table 与 k_table 长度必须 >= 2 且一致");
    for m in 1:n - 1 loop
      assert(T_table[m + 1] > T_table[m], "Tabulated.Kint: T_table 必须严格单调递增");
    end for;
    for m in 1:n loop
      assert(k_table[m] > 0.0, "Tabulated.Kint: k_table 所有热导率必须大于 0");
    end for;
    if T <= T_table[1] then
      val := k_table[1]*T;
    else
      acc := k_table[1]*T_table[1];
      if T >= T_table[n] then
        for j in 1:n - 1 loop
          acc := acc + 0.5*(k_table[j] + k_table[j + 1])*(T_table[j + 1] - T_table[j]);
        end for;
        val := acc + k_table[n]*(T - T_table[n]);
      else
        i := 1;
        while i < n - 1 and T > T_table[i + 1] loop
          acc := acc + 0.5*(k_table[i] + k_table[i + 1])*(T_table[i + 1] - T_table[i]);
          i := i + 1;
        end while;
        dT := T - T_table[i];
        slope := (k_table[i + 1] - k_table[i])/(T_table[i + 1] - T_table[i]);
        val := acc + k_table[i]*dT + 0.5*slope*dT*dT;
      end if;
    end if;
    annotation(Inline=true, smoothOrder=1);
  end Kint;

  redeclare function extends lambdaBar
    "积分平均热导率 = (Kint(Ta)-Kint(Tb))/(Ta-Tb)；全实数域与 Kint 严格积分自洽且无除零奇异 [W/(m.K)]"
  protected
    Real dT;
  algorithm
    dT := Ta - Tb;
    if abs(dT) < 1e-4 then
      val := k(0.5*(Ta + Tb));
    else
      val := (Kint(Ta) - Kint(Tb))/dT;
    end if;
    annotation(Inline=true, smoothOrder=0);
  end lambdaBar;

  annotation(
    __MWORKS(version="26.1.3"),
    Documentation(info="<html>
<h4>功能与算法</h4>
<p>通用查表壁材基包：给定严格单调递增温度表 <code>T_table</code>（K）及对应正值 <code>rho_table</code>、<code>cp_table</code>、<code>k_table</code>，
自动以分段线性 <code>k(T)</code>（<code>smoothOrder=0</code>）精确解析积分出全实数域 C<sup>1</sup> 连续分段二次 <code>Kint(T)</code>（<code>smoothOrder=1</code>，表外按端点常值 k 线性延拓），
在 <code>|Ta - Tb| &lt; 1e-4 K</code> 处正则化退化至中点热导率 <code>k(0.5*(Ta+Tb))</code>（单区间内解析恒等，全实数域严格满足 dKint/dT = k(T) &gt; 0）。</p>
<p>表外不调用 <code>Streams.print</code>，避免牛顿试探步刷屏或中断内联。</p>
<h4>扩展自定义材料示例</h4>
<pre>
package MyAlloy
  extends SFR_Stirling.Thermal.Wall.Materials.Tabulated(
    T_min = 300.0, T_max = 1000.0, T_ref = 773.15,
    rho_ref = 7750.0, cp_ref = 580.0, k_ref = 28.0,
    T_table   = {300.0, 500.0, 700.0, 900.0},
    rho_table = {7770.0, 7760.0, 7750.0, 7735.0},
    cp_table  = {450.0, 520.0, 580.0, 660.0},
    k_table   = {26.0, 27.5, 28.5, 29.0});
end MyAlloy;
</pre>
</html>"));
end Tabulated;
