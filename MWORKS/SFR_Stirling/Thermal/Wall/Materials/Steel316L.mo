within SFR_Stirling.Thermal.Wall.Materials;
package Steel316L
  "316L 不锈钢工程近似（历史基准回归对照用）：k(T)=8.5+0.015*Ts，rho=7980，cp=500（300-1000 K）"
  import SI = Modelica.Units.SI;
  extends PartialWallMaterial(
    T_min = 300.0,
    T_max = 1000.0,
    T_ref = 773.15,
    T_floor = 250.0,
    rho_ref = 7980.0,
    cp_ref = 500.0,
    k_ref = 20.097);

  redeclare function extends rho
    "常密度 7980 [kg/m3]"
  algorithm
    d := 7980.0;
    annotation(Inline=true, smoothOrder=2);
  end rho;

  redeclare function extends cp
    "常定压比热 500 [J/(kg.K)]"
  algorithm
    c := 500.0;
    annotation(Inline=true, smoothOrder=2);
  end cp;

  redeclare function extends k
    "热导率 k(T) = 8.5 + 0.015*Ts（T<T_floor 按 k(T_floor) 常值延拓）[W/(m.K)]"
  protected
    SI.Temperature Ts;
  algorithm
    Ts := max(T, T_floor);
    lambda := 8.5 + 0.015*Ts;
    annotation(Inline=true, smoothOrder=0);
  end k;

  redeclare function extends Kint
    "积分热导率：T>=T_floor 为 8.5*T + 0.0075*T^2；T<T_floor 线性延拓保证 dKint/dT == k(T) [W/m]"
  algorithm
    if T >= T_floor then
      val := 8.5*T + 0.0075*T*T;
    else
      val := (8.5*T_floor + 0.0075*T_floor*T_floor) + (8.5 + 0.015*T_floor)*(T - T_floor);
    end if;
    annotation(Inline=true, smoothOrder=1);
  end Kint;

  redeclare function extends lambdaBar
    "积分平均热导率（严格与 Kint 积分自洽；T>=T_floor 走解析式）[W/(m.K)]"
  protected
    Real dT;
  algorithm
    if Ta >= T_floor and Tb >= T_floor then
      val := 8.5 + 0.0075*(Ta + Tb);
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
<p>保留原工程近似 316L 关联式并升级为 <code>package</code> 接口（内置 <code>T_floor=250 K</code> 处 C<sup>1</sup> 连续延拓保护），
用于与 2026-11-18 旧版 IHX 标定基准（454.86/515.84 ℃、35.45 MW）一键回归对照。</p>
<p>正式物理计算请优先采用默认材料 <code>Steel316_IAEA</code>（IAEA-THPH 2008）或 <code>Steel316L_NIST</code>。</p>
</html>"));
end Steel316L;
