within SFR_Stirling.Media.Solids;
package UO2_IAEA
  "IAEA二氧化铀"
  import SI = Modelica.Units.SI;

  extends PartialWallMaterial(
    T_min = 300.0,
    T_max = 3120.0,
    T_ref = 1000.0,
    T_floor = 250.0,
    rho_ref = 10187.266,
    cp_ref = 311.706,
    k_ref = 3.4671);

  // 基准常量（Modelica package 内函数仅可引用 constant）
  constant Real td_fraction = 0.95 "芯块理论密度份额（95% TD）[-]";
  constant Real porosity_nom = 0.05 "标称孔隙率 (1 - td_fraction) [-]";
  constant SI.Density rho_TD_298 = 10960.0 "298 K 下 100% TD 理论密度 [kg/m3]";
  constant SI.MolarMass M_UO2 = 0.27003 "UO2 基准摩尔质量 [kg/mol]";
  constant SI.Temperature T_melt = 3120.0 "固相熔点 [K]";

  // 比热容物理常数
  constant Real C1_cp = 81.613 "声子贡献常数 [J/(mol.K)]";
  constant SI.Temperature theta_cp = 548.68 "爱因斯坦特征温度 [K]";
  constant Real C2_cp = 2.285e-3 "热膨胀贡献常数 [J/(mol.K^2)]";
  constant Real C3_cp = 2.360e7 "缺陷激发常数 [J/mol]";
  constant SI.Temperature Ea_cp = 18531.7 "缺陷激活温度 [K]";

  redeclare function extends rho
    "95% TD 固相 UO2 密度 rho(T)（含两段线性热膨胀系数，923 K 处用 noEvent 防事件抖动）[kg/m3]"
  protected
    SI.Temperature Ts;
    Real K_exp;
  algorithm
    Ts := max(T_floor, min(T_max, T));
    if noEvent(Ts <= 923.0) then
      K_exp := 0.99734 + 9.802e-6 * Ts - 2.705e-10 * Ts * Ts + 4.291e-13 * Ts * Ts * Ts;
    else
      K_exp := 0.99672 + 1.179e-5 * Ts - 2.429e-9 * Ts * Ts + 1.219e-12 * Ts * Ts * Ts;
    end if;
    d := td_fraction * rho_TD_298 / (K_exp * K_exp * K_exp);
    annotation(Inline = true, smoothOrder = 0);
  end rho;

  redeclare function extends cp
    "固相 UO2 定压比热容 cp(T) [J/(kg.K)]"
  protected
    SI.Temperature Ts;
    Real ex;
    Real denom;
    Real cp_mol;
  algorithm
    Ts := max(T_floor, min(T_max, T));
    ex := exp(theta_cp / Ts);
    denom := ex - 1.0;
    cp_mol := C1_cp * (theta_cp * theta_cp) * ex / (Ts * Ts * denom * denom)
              + 2.0 * C2_cp * Ts
              + (C3_cp * Ea_cp / (Ts * Ts)) * exp(-Ea_cp / Ts);
    c := cp_mol / M_UO2;
    annotation(Inline = true, smoothOrder = 0);
  end cp;

  redeclare function extends k
    "95% TD 未辐照 UO2 热导率 k(T)（T<T_floor 按 k(T_floor) 常值下延拓）[W/(m.K)]"
  protected
    SI.Temperature Ts;
    Real tau;
  algorithm
    Ts := max(T_floor, min(T_max, T));
    tau := Ts * 1.0e-3;
    lambda := 100.0 / (7.5408 + 17.692 * tau + 3.6142 * tau * tau)
              + (6400.0 / (tau * tau * sqrt(tau))) * exp(-16.35 / tau);
    annotation(Inline = true, smoothOrder = 0);
  end k;

  function k_porosity
    "任意孔隙率 p 下的 UO2 热导率（孔隙率修正辅助函数）[W/(m.K)]"
    extends Modelica.Icons.Function;
    input SI.Temperature T;
    input Real p_por(min = 0.0, max = 0.35) = 0.05 "孔隙率 [-]";
    output SI.ThermalConductivity lambda;
  protected
    SI.Temperature Ts;
    Real tau;
    Real alpha_p;
  algorithm
    Ts := max(T_floor, min(T_max, T));
    tau := Ts * 1.0e-3;
    alpha_p := 2.6 - 0.5 * tau;
    lambda := k(Ts) * (1.0 - alpha_p * p_por) / (1.0 - 0.05 * alpha_p);
    annotation(Inline = true);
  end k_porosity;

  function k_irradiated
    "含燃耗退化的 95% TD UO2 热导率（用于寿期敏感性分析，Bu 单位 GWd/tU）[W/(m.K)]"
    extends Modelica.Icons.Function;
    input SI.Temperature T;
    input Real Bu(min = 0.0) = 0.0 "燃耗 [GWd/tU]";
    output SI.ThermalConductivity lambda;
  protected
    SI.Temperature Ts;
    Real f_bu;
    Real g_bu;
    Real h_T;
  algorithm
    Ts := max(T_floor, min(T_max, T));
    f_bu := 0.00187 * Bu;
    g_bu := 0.00187 * (max(Bu, 0.0) ^ 0.28);
    h_T := 1.0 / (1.0 + 396.0 * exp(-6380.0 / Ts));
    lambda := 1.0 / (0.0452 + 2.46e-4 * Ts + f_bu + (1.0 - 0.9 * exp(-0.04 * Bu)) * g_bu * h_T)
              + (3.59e9 / (Ts * Ts)) * exp(-16361.0 / Ts);
    annotation(Inline = true);
  end k_irradiated;

  redeclare function extends Kint
    "积分热导率 Kint(T) = ∫_0^T k(T')dT'（T>=T_floor 显式展开 8 点 GL 求积，避开内联数组循环隐患）[W/m]"
  protected
    Real mid;
    Real half;
    Real acc;
    SI.ThermalConductivity k_fl;
  algorithm
    k_fl := k(T_floor);
    if T >= T_floor then
      mid := 0.5 * (T_floor + T);
      half := 0.5 * (T - T_floor);
      acc := 0.1012285362903763 * k(mid - 0.9602898564975363 * half)
           + 0.2223810344533745 * k(mid - 0.7966664774136267 * half)
           + 0.3137066458778873 * k(mid - 0.5255324099163290 * half)
           + 0.3626837833783620 * k(mid - 0.1834346424956498 * half)
           + 0.3626837833783620 * k(mid + 0.1834346424956498 * half)
           + 0.3137066458778873 * k(mid + 0.5255324099163290 * half)
           + 0.2223810344533745 * k(mid + 0.7966664774136267 * half)
           + 0.1012285362903763 * k(mid + 0.9602898564975363 * half);
      val := k_fl * T_floor + half * acc;
    else
      val := k_fl * T;
    end if;
    annotation(Inline = true, smoothOrder = 1);
  end Kint;

  redeclare function extends lambdaBar
    "积分平均热导率（显式展开 4 点 Gauss-Legendre 求积，无除零奇异，无数组循环）[W/(m.K)]"
  protected
    Real mid;
    Real half;
    Real acc;
  algorithm
    mid := 0.5 * (Ta + Tb);
    half := 0.5 * (Tb - Ta);
    acc := 0.3478548451374538 * k(mid - 0.8611363115940526 * half)
         + 0.6521451548625461 * k(mid - 0.3399810435848563 * half)
         + 0.6521451548625461 * k(mid + 0.3399810435848563 * half)
         + 0.3478548451374538 * k(mid + 0.8611363115940526 * half);
    val := 0.5 * acc;
    annotation(Inline = true, smoothOrder = 0);
  end lambdaBar;

  annotation(__MWORKS(version = "26.6.0"));
end UO2_IAEA;
