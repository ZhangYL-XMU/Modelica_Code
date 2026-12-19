within SFR_Stirling.Thermal.Wall.Materials;
package Steel316L_NIST
  "316L 奥氏体不锈钢 NIST SRM 实测变物性（Pichler 2020/2022，500-1250 K）"
  import SI = Modelica.Units.SI;
  extends PartialWallMaterial(
    T_min = 500.0,
    T_max = 1250.0,
    T_ref = 773.15,
    T_floor = 250.0,
    rho_ref = 7615.943,
    cp_ref = 569.715,
    k_ref = 20.222);

  constant SI.Temperature T_ceil = 3000.0 "二次 k(T) 防高温下折上限保护温度 [K]";

  redeclare function extends rho
    "密度 rho(T) = 8052 - 0.564*Ts [kg/m3]"
  protected
    SI.Temperature Ts;
  algorithm
    Ts := min(max(T, T_floor), T_ceil);
    d := 8052.0 - 0.564*Ts;
    annotation(Inline=true, smoothOrder=0);
  end rho;

  redeclare function extends cp
    "定压比热 cp(T) = 459 + 0.1432*Ts [J/(kg.K)]"
  protected
    SI.Temperature Ts;
  algorithm
    Ts := max(T, T_floor);
    c := 459.0 + 0.1432*Ts;
    annotation(Inline=true, smoothOrder=0);
  end cp;

  redeclare function extends k
    "热导率 k(T) = 8.98 + 0.0157*Ts - 1.5e-6*Ts^2（[T_floor, T_ceil] 外常值延拓）[W/(m.K)]"
  protected
    SI.Temperature Ts;
  algorithm
    Ts := min(max(T, T_floor), T_ceil);
    lambda := 8.98 + 0.0157*Ts - 1.5e-6*Ts*Ts;
    annotation(Inline=true, smoothOrder=0);
  end k;

  redeclare function extends Kint
    "积分热导率（[T_floor, T_ceil] 内解析三次多项式，区间外按端点 k 线性延拓，保证 dKint/dT == k(T) > 0）[W/m]"
  algorithm
    if T < T_floor then
      val := (8.98*T_floor + 0.00785*T_floor*T_floor - 0.5e-6*T_floor*T_floor*T_floor)
           + (8.98 + 0.0157*T_floor - 1.5e-6*T_floor*T_floor)*(T - T_floor);
    elseif T > T_ceil then
      val := (8.98*T_ceil + 0.00785*T_ceil*T_ceil - 0.5e-6*T_ceil*T_ceil*T_ceil)
           + (8.98 + 0.0157*T_ceil - 1.5e-6*T_ceil*T_ceil)*(T - T_ceil);
    else
      val := 8.98*T + 0.00785*T*T - 0.5e-6*T*T*T;
    end if;
    annotation(Inline=true, smoothOrder=1);
  end Kint;

  redeclare function extends lambdaBar
    "积分平均热导率（严格与 Kint 积分自洽；[T_floor, T_ceil] 内走解析化简无除零奇异）[W/(m.K)]"
  protected
    Real dT;
  algorithm
    if Ta >= T_floor and Ta <= T_ceil and Tb >= T_floor and Tb <= T_ceil then
      val := 8.98 + 0.00785*(Ta + Tb) - 0.5e-6*(Ta*Ta + Ta*Tb + Tb*Tb);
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
<p>Pichler et al. (2020/2022), NIST SRM 316L 奥氏体不锈钢高温热物性实测拟合（有效温区 500–1250 K）。</p>
<pre>
rho(T)    = 8052 - 0.564*Ts                                     [kg/m3]
cp(T)     = 459 + 0.1432*Ts                                     [J/(kg.K)]
k(T)      = 8.98 + 0.0157*Ts - 1.5e-6*Ts^2                      [W/(m.K)]
Kint(T)   = 8.98*T + 0.00785*T^2 - 0.5e-6*T^3                   [W/m]
lambdaBar = 8.98 + 0.00785*(Ta+Tb) - 0.5e-6*(Ta^2+Ta*Tb+Tb^2)   [W/(m.K)]
</pre>
<p>参考点 500 ℃ (773.15 K)：rho = 7615.943 kg/m3，cp = 569.715 J/(kg.K)，k = 20.222 W/(m.K)。</p>
</html>"));
end Steel316L_NIST;
