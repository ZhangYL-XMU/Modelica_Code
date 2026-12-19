within SFR_Stirling.Thermal.Wall.Materials;
package SS304_TRACE
  "AISI 304 奥氏体不锈钢变物性：HEDL TID-26666 (1976) / TRACE（300-1700 K）"
  import SI = Modelica.Units.SI;
  extends PartialWallMaterial(
    T_min = 300.0,
    T_max = 1700.0,
    T_ref = 773.15,
    T_floor = 250.0,
    rho_ref = 7709.817,
    cp_ref = 552.531,
    k_ref = 20.626);

  redeclare function extends rho
    "密度 rho(T) = 7984 - 0.2651*Ts - 1.158e-4*Ts^2 [kg/m3]"
  protected
    SI.Temperature Ts;
  algorithm
    Ts := min(max(T, T_floor), T_max);
    d := 7984.0 - 0.2651*Ts - 1.158e-4*Ts*Ts;
    annotation(Inline=true, smoothOrder=0);
  end rho;

  redeclare function extends cp
    "定压比热四阶多项式（TRACE / ANL 固相 304/316）[J/(kg.K)]"
  protected
    SI.Temperature Ts;
    Real Ts2;
  algorithm
    Ts := min(max(T, T_floor), T_max);
    Ts2 := Ts*Ts;
    c := 426.17 + 0.43816*Ts - 6.3759e-4*Ts2 + 4.4803e-7*Ts2*Ts - 1.0729e-10*Ts2*Ts2;
    annotation(Inline=true, smoothOrder=0);
  end cp;

  redeclare function extends k
    "热导率 k(T) = 8.116 + 0.01618*Ts（T<T_floor 常值延拓）[W/(m.K)]"
  protected
    SI.Temperature Ts;
  algorithm
    Ts := max(T, T_floor);
    lambda := 8.116 + 0.01618*Ts;
    annotation(Inline=true, smoothOrder=0);
  end k;

  redeclare function extends Kint
    "积分热导率：T>=T_floor 为 8.116*T + 0.00809*T^2；T<T_floor 线性延拓保证 dKint/dT == k(T) [W/m]"
  algorithm
    if T >= T_floor then
      val := 8.116*T + 0.00809*T*T;
    else
      val := (8.116*T_floor + 0.00809*T_floor*T_floor) + (8.116 + 0.01618*T_floor)*(T - T_floor);
    end if;
    annotation(Inline=true, smoothOrder=1);
  end Kint;

  redeclare function extends lambdaBar
    "积分平均热导率（严格与 Kint 积分自洽；T>=T_floor 走解析式）[W/(m.K)]"
  protected
    Real dT;
  algorithm
    if Ta >= T_floor and Tb >= T_floor then
      val := 8.116 + 0.00809*(Ta + Tb);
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
<p>J. C. Spanner (Ed.), <i>Nuclear Systems Materials Handbook — Vol. 1 Design Data</i>,
HEDL report TID-26666 (1976)，与 TRANSFORM <code>Media.Solids.SS304_TRACE</code> 关联式一致（零运行时依赖移植）。</p>
<p>参考点 500 ℃ (773.15 K)：rho = 7709.817 kg/m3，cp = 552.531 J/(kg.K)，k = 20.626 W/(m.K)。</p>
</html>"));
end SS304_TRACE;
