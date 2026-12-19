within SFR_Stirling.Thermal.Wall.Materials;
package Steel316_IAEA
  "AISI 316 奥氏体不锈钢权威变物性（默认）：IAEA-THPH 2008 pp.168-169, Sec. 6.3.2.2, Eqs. 6.25-6.27（300-1700 K）"
  import SI = Modelica.Units.SI;
  extends PartialWallMaterial(
    T_min = 300.0,
    T_max = 1700.0,
    T_ref = 773.15,
    T_floor = 250.0,
    rho_ref = 7735.304,
    cp_ref = 565.602,
    k_ref = 21.394);

  redeclare function extends rho
    "密度 rho(T) = 8084 - 0.4209*Ts - 3.894e-5*Ts^2 [kg/m3]"
  protected
    SI.Temperature Ts;
  algorithm
    Ts := max(T, T_floor);
    d := 8084.0 - 0.4209*Ts - 3.894e-5*Ts*Ts;
    annotation(Inline=true, smoothOrder=0);
  end rho;

  redeclare function extends cp
    "定压比热 cp(T) = 462 + 0.134*Ts [J/(kg.K)]"
  protected
    SI.Temperature Ts;
  algorithm
    Ts := max(T, T_floor);
    c := 462.0 + 0.134*Ts;
    annotation(Inline=true, smoothOrder=0);
  end cp;

  redeclare function extends k
    "热导率 k(T) = 9.248 + 0.01571*Ts（T<T_floor 按 k(T_floor) 常值延拓）[W/(m.K)]"
  protected
    SI.Temperature Ts;
  algorithm
    Ts := max(T, T_floor);
    lambda := 9.248 + 0.01571*Ts;
    annotation(Inline=true, smoothOrder=0);
  end k;

  redeclare function extends Kint
    "积分热导率：T>=T_floor 为 9.248*T + 0.007855*T^2；T<T_floor 按 k(T_floor) 线性延拓，保证 dKint/dT == k(T) > 0 [W/m]"
  algorithm
    if T >= T_floor then
      val := 9.248*T + 0.007855*T*T;
    else
      val := (9.248*T_floor + 0.007855*T_floor*T_floor) + (9.248 + 0.01571*T_floor)*(T - T_floor);
    end if;
    annotation(Inline=true, smoothOrder=1);
  end Kint;

  redeclare function extends lambdaBar
    "积分平均热导率（严格与 Kint 积分自洽；T>=T_floor 走解析式无除零奇异）[W/(m.K)]"
  protected
    Real dT;
  algorithm
    if Ta >= T_floor and Tb >= T_floor then
      val := 9.248 + 0.007855*(Ta + Tb);
    else
      dT := Ta - Tb;
      if abs(dT) < 1e-4 then
        val := k(0.5*(Ta + Tb));
      else
        val := (Kint(Ta) - Kint(Tb))/dT;
      end if;
    end if;
    annotation(Inline=true, smoothOrder=0);
  end lambdaBar;

  annotation(
    __MWORKS(version="26.1.3"),
    Documentation(info="<html>
<h4>文献出处</h4>
<ul>
<li>热物性关联式：IAEA-TECDOC-1496 / IAEA-THPH (2008), <i>Thermophysical Properties of Materials for Nuclear Engineering</i>,
pp. 168–169, Section 6.3.2.2, Eqs. (6.25)–(6.27), Table 6.20（AISI 316 固相，300–1700 K）。</li>
<li>工程选用依据：IAEA-TECDOC-1531 (2006) Sec. 7.3（CEFR 中间热交换器管材采用奥氏体 316 系列不锈钢）。</li>
</ul>
<h4>关联式（T 单位 K，T_floor = 250 K 处 C<sup>1</sup> 连续常导热率下延拓）</h4>
<pre>
rho(T)       = 8084 - 0.4209*Ts - 3.894e-5*Ts^2   [kg/m3]
cp(T)        = 462 + 0.134*Ts                     [J/(kg.K)]
k(T)         = 9.248 + 0.01571*Ts                 [W/(m.K)]
Kint(T)      = 9.248*T + 0.007855*T^2 (T>=250 K)  [W/m]
lambdaBar    = 9.248 + 0.007855*(Ta + Tb)         [W/(m.K)]
</pre>
<p>参考点 500 ℃ (773.15 K)：rho = 7735.304 kg/m3，cp = 565.602 J/(kg.K)，k = 21.394 W/(m.K)。</p>
</html>"));
end Steel316_IAEA;
