within SFR_Stirling.Fluid.Pipes.BaseClasses.PressureDrop;
model CTS_Cell
  "CTS绕丝压降"
  import SI = Modelica.Units.SI;
  import Modelica.Constants;
  extends PartialCellPressureDrop;

  parameter Integer n_pins(min = 7) = 61 "单组件燃料棒数量 [-]"
    annotation(Dialog(tab = "棒束几何"));
  parameter SI.Length Pitch(min = 1e-6) = 0.00695 "燃料棒中心距 P [m]"
    annotation(Dialog(tab = "棒束几何"));
  parameter SI.Length D_rod(min = 1e-6) = 0.006 "燃料棒包壳外径 D [m]"
    annotation(Dialog(tab = "棒束几何"));
  parameter SI.Length D_wire(min = 0.0) = 0.00095 "定位绕丝直径 Dw [m]"
    annotation(Dialog(tab = "棒束几何"));
  parameter SI.Length H_wire(min = 1e-6) = 0.100 "定位绕丝螺距 H [m]"
    annotation(Dialog(tab = "棒束几何"));
  parameter SI.Length width_FtoF_in(min = 1e-6) = 0.0566 "六角盒内对边距（仅对照单式计算湿周比用）[m]"
    annotation(Dialog(tab = "棒束几何"));

  parameter Boolean useMonotonicTransition = true
    "true=过渡区启用 (1 - psi^7) 单调性修正（消除反压降）；false=原始过渡区混合式"
    annotation(Dialog(group = "流阻模型"));
  parameter Boolean useRehme = false
    "false=简化三区绕丝棒束关联式（默认）；true=全流态单式绕丝关联式（独立对照）"
    annotation(Dialog(group = "流阻模型"));

  // 无量纲几何与关联式预计算常量
  final parameter Real x_PD = Pitch / D_rod "节径比 P/D [-]";
  final parameter Real x_HD = H_wire / D_rod "绕丝螺距比 H/D [-]";
  final parameter Real lg_HD = Modelica.Math.log10(x_HD) "log10(H/D) [-]";

  final parameter Real Re_bL = 300.0 * (10.0 ^ (1.7 * (x_PD - 1.0))) "层流/过渡区界限雷诺数 [-]";
  final parameter Real Re_bT = 10000.0 * (10.0 ^ (0.7 * (x_PD - 1.0))) "过渡/湍流区界限雷诺数 [-]";
  final parameter Real log_Re_span = Modelica.Math.log10(Re_bT / Re_bL) "过渡区对数宽度 [-]";

  final parameter Real C_fL =
    (-974.6 + 1612.0 * x_PD - 598.5 * x_PD * x_PD) * (x_HD ^ (0.06 - 0.085 * x_PD))
    "层流摩阻常数 C_fL [-]";
  final parameter Real C_fT =
    (0.8063 - 0.9022 * lg_HD + 0.3526 * lg_HD * lg_HD) * (x_PD ^ 9.7) * (x_HD ^ (1.78 - 2.0 * x_PD))
    "湍流摩阻常数 C_fT [-]";

  // 对照单式预计算几何因子（完整括号形式）
  final parameter Real F_Rehme =
    sqrt(x_PD) + (7.6 * (D_rod + D_wire) / H_wire * x_PD * x_PD) ^ 2.16
    "对照单式绕丝几何强化因子 F [-]";
  final parameter SI.Length P_hex_in = 6.0 * width_FtoF_in / sqrt(3.0) "六角盒内壁周长 [m]";
  final parameter SI.Length P_rod_wire = n_pins * Constants.pi * (D_rod + D_wire) "棒与绕丝总湿周 [m]";
  final parameter Real P_ratio_Rehme = P_rod_wire / (P_hex_in + P_rod_wire) "棒束湿周占比 [-]";

protected
  function f_bundle_CTS
    "简化三区绕丝棒束 Darcy 摩擦系数（端点光滑正则化，避免 psi^(1/3) 导数奇异）"
    extends Modelica.Icons.Function;
    input Real Re_in;
    input Real ReL;
    input Real ReT;
    input Real log_span;
    input Real CfL;
    input Real CfT;
    input Boolean monotonic;
    output Real f_val;
  protected
    constant Real eps = 1.0e-6 "端点正则化小量（eps^(1/3)=0.01，保持有限导数与 <0.25% 精度）";
    constant Real eps2 = eps * eps;
    constant Real eps_cbrt = 0.01;
    constant Real denom = (1.0 + eps2) ^ (1.0 / 6.0) - eps_cbrt;
    Real Re_eff;
    Real fL;
    Real fT;
    Real psi;
    Real om;
    Real psi_p;
    Real om_p;
  algorithm
    Re_eff := max(Re_in, 1.0);
    if noEvent(Re_eff <= ReL) then
      f_val := CfL / Re_eff;
    elseif noEvent(Re_eff >= ReT) then
      f_val := CfT / (Re_eff ^ 0.18);
    else
      psi := Modelica.Math.log10(Re_eff / ReL) / log_span;
      om := 1.0 - psi;
      fL := CfL / Re_eff;
      fT := CfT / (Re_eff ^ 0.18);
      psi_p := ((psi * psi + eps2) ^ (1.0 / 6.0) - eps_cbrt) / denom;
      om_p := ((om * om + eps2) ^ (1.0 / 6.0) - eps_cbrt) / denom;
      if monotonic then
        f_val := fL * om_p * (1.0 - psi ^ 7) + fT * psi_p;
      else
        f_val := fL * om_p + fT * psi_p;
      end if;
    end if;
    annotation(Inline = true, smoothOrder = 0);
  end f_bundle_CTS;

equation
  assert(
    x_PD >= 1.0 and x_PD <= 1.42 and x_HD >= 4.0 and x_HD <= 52.0,
    "CTS_Cell: 棒束几何 P/D 或 H/D 超出推荐适用区间",
    level = AssertionLevel.warning);

  for i in 1:Nw loop
    if useRehme then
      f_W[i] = (64.0 / Re[i] * sqrt(F_Rehme) + 0.0816 / (Re[i] ^ 0.133) * (F_Rehme ^ 0.9335)) * P_ratio_Rehme;
    else
      f_W[i] = f_bundle_CTS(Re[i], Re_bL, Re_bT, log_Re_span, C_fL, C_fT, useMonotonicTransition);
    end if;
  end for;

  annotation(__MWORKS(version = "26.6.0"));
end CTS_Cell;
