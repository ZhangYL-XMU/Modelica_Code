within SFR_Stirling.Thermal.Wall.Materials;
package HT9
  "HT9 铁素体-马氏体耐热钢（400 系高导热对比材料，参考 TRANSFORM HT9，300-1500 K）"
  import SI = Modelica.Units.SI;
  extends PartialWallMaterial(
    T_min = 300.0,
    T_max = 1500.0,
    T_ref = 773.15,
    T_floor = 250.0,
    rho_ref = 7470.0,
    cp_ref = 460.0,
    k_ref = 26.256);

  redeclare function extends rho
    "常密度 7470 [kg/m3]"
  algorithm
    d := 7470.0;
    annotation(Inline=true, smoothOrder=2);
  end rho;

  redeclare function extends cp
    "常定压比热 460 [J/(kg.K)]"
  algorithm
    c := 460.0;
    annotation(Inline=true, smoothOrder=2);
  end cp;

  redeclare function extends k
    "热导率 k(T) = 17.622 + 0.02428*Ts - 1.696e-5*Ts^2（[T_floor, T_max] 外常值延拓）[W/(m.K)]"
  protected
    SI.Temperature Ts;
  algorithm
    Ts := min(max(T, T_floor), T_max);
    lambda := 17.622 + 0.02428*Ts - 1.696e-5*Ts*Ts;
    annotation(Inline=true, smoothOrder=0);
  end k;

  redeclare function extends Kint
    "积分热导率（[T_floor, T_max] 内解析三次多项式，区间外按端点 k 线性延拓，保证 dKint/dT == k(T) > 0）[W/m]"
  algorithm
    if T < T_floor then
      val := (17.622*T_floor + 0.01214*T_floor*T_floor - (1.696e-5/3.0)*T_floor*T_floor*T_floor)
           + (17.622 + 0.02428*T_floor - 1.696e-5*T_floor*T_floor)*(T - T_floor);
    elseif T > T_max then
      val := (17.622*T_max + 0.01214*T_max*T_max - (1.696e-5/3.0)*T_max*T_max*T_max)
           + (17.622 + 0.02428*T_max - 1.696e-5*T_max*T_max)*(T - T_max);
    else
      val := 17.622*T + 0.01214*T*T - (1.696e-5/3.0)*T*T*T;
    end if;
    annotation(Inline=true, smoothOrder=1);
  end Kint;

  redeclare function extends lambdaBar
    "积分平均热导率（严格与 Kint 积分自洽；[T_floor, T_max] 内走解析化简无除零奇异）[W/(m.K)]"
  protected
    Real dT;
  algorithm
    if Ta >= T_floor and Ta <= T_max and Tb >= T_floor and Tb <= T_max then
      val := 17.622 + 0.01214*(Ta + Tb) - (1.696e-5/3.0)*(Ta*Ta + Ta*Tb + Tb*Tb);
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
<p>400 系列铁素体-马氏体耐热钢 HT9 近似物性，零依赖移植自 TRANSFORM <code>Media.Solids.HT9</code>（aksteel.com 400 系拟合，有效温区 300–1500 K）。</p>
<p>参考点 500 ℃ (773.15 K)：rho = 7470 kg/m3，cp = 460 J/(kg.K)，k = 26.256 W/(m.K)（较 316 不锈钢高约 23%）。</p>
</html>"));
end HT9;
