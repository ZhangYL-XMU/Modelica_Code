within SFR_Stirling.Fluid.Utilities.PressureDrop;
function WeishachSmooth
  "达西公式摩擦系数（Re ∈ [2000, 3000] 采用 C1 三次 Hermite 平滑过渡，消除 Re=2300 硬跳变）"
  extends Modelica.Icons.Function;

  input Real Re "雷诺数 [-]";
  input Real e "相对粗糙度 roughness/Dh [-]";
  output Real f "达西摩擦系数 [-]";

protected
  constant Real Re_lam = 2000.0 "层流过渡下界 [-]";
  constant Real Re_turb = 3000.0 "湍流过渡上界 [-]";
  constant Real dRe = Re_turb - Re_lam "过渡区宽度 [-]";
  Real Re_eff "防除零有效雷诺数";
  Real e_eff "非负相对粗糙度";
  Real f1 "层流右端点值";
  Real df1 "层流右端点导数 df/dRe";
  Real g2 "湍流左端点内项";
  Real f2 "湍流左端点值";
  Real df2 "湍流左端点导数 df/dRe";
  Real s "归一化坐标 (Re - Re_lam)/dRe";
  Real h00;
  Real h10;
  Real h01;
  Real h11;

algorithm
  Re_eff := max(Re, 1.0);
  e_eff := max(e, 0.0);

  if noEvent(Re_eff <= Re_lam) then
    f := 64.0 / Re_eff;
  elseif noEvent(Re_eff >= Re_turb) then
    f := 0.0055 * (1.0 + (20000.0 * e_eff + 1.0e6 / Re_eff) ^ (1.0 / 3.0));
  else
    // 左端点（层流 Re = Re_lam）函数值与一阶导数
    f1 := 64.0 / Re_lam;
    df1 := -64.0 / (Re_lam * Re_lam);

    // 右端点（湍流 Weishach Re = Re_turb）函数值与一阶导数
    g2 := 20000.0 * e_eff + 1.0e6 / Re_turb;
    f2 := 0.0055 * (1.0 + g2 ^ (1.0 / 3.0));
    df2 := 0.0055 * (1.0 / 3.0) * (g2 ^ (-2.0 / 3.0)) * (-1.0e6 / (Re_turb * Re_turb));

    // C1 三次 Hermite 插值
    s := (Re_eff - Re_lam) / dRe;
    h00 := (1.0 + 2.0 * s) * (1.0 - s) * (1.0 - s);
    h10 := s * (1.0 - s) * (1.0 - s);
    h01 := s * s * (3.0 - 2.0 * s);
    h11 := s * s * (s - 1.0);

    f := h00 * f1 + h10 * dRe * df1 + h01 * f2 + h11 * dRe * df2;
  end if;

  annotation(
    __MWORKS(version="26.1.3"),
    Documentation(info="<html>
<p>达西摩擦系数光滑版本：层流段（Re &le; 2000）取 <code>64/max(Re,1)</code>，
湍流段（Re &ge; 3000）取原 Weishach 关联式 <code>0.0055*(1+(20000*e+1e6/Re)^(1/3))</code>，
过渡区 <code>Re &isin; (2000, 3000)</code> 采用三次 Hermite 插值实现 C<sup>1</sup> 连续衔接。</p>
</html>"));
end WeishachSmooth;
