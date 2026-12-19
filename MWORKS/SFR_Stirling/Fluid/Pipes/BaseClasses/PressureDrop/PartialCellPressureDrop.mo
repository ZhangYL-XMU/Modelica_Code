within SFR_Stirling.Fluid.Pipes.BaseClasses.PressureDrop;
partial model PartialCellPressureDrop
  "体心控制体压降抽象基类（支持双向流符号压降、CF_PressureLoss 接线、统一 height = z_a - z_b 口径）"
  import SI = Modelica.Units.SI;
  import Modelica.Constants;

  replaceable package Medium = Modelica.Media.Interfaces.PartialMedium
    annotation(choicesAllMatching = true);

  // 几何与修正参数
  parameter Integer Nw(min = 1) = 1 "体心控制体数量";
  parameter SI.Length[Nw] L(each min = 1e-6) "单控制体长度 [m]";
  parameter SI.Length[Nw] Dhyd(each min = 1e-6) "单管道水力直径 [m]";
  parameter SI.Area[Nw] A(each min = 1e-12) "单管道横截面积 [m2]";
  parameter SI.Length[Nw] height "单控制体高度差 (z_a - z_b) [m]";
  parameter SI.Length roughness(min = 0.0) = 2.5e-5 "管壁绝对粗糙度 [m]";
  parameter Real CF_PressureLoss(min = 0.0) = 1.0 "摩擦压降修正系数 [-]";
  parameter Boolean useSmoothWeishach = true
    "true=使用 Re∈[2000,3000] 平滑过渡 WeishachSmooth；false=使用原 Weishach（仅对支持平滑关联式的子类生效）"
    annotation(Dialog(group = "流阻模型"));

  // 输入变量
  input Medium.ThermodynamicState[Nw] states "体心热力学状态";
  input Medium.MassFlowRate[Nw] m_flow "单管平均质量流量 [kg/s]";

  // 流体物性与流况
  Medium.DynamicViscosity[Nw] mu "动力粘度 [Pa.s]";
  SI.Density[Nw] rho "体心流体密度 [kg/m3]";
  SI.ReynoldsNumber[Nw] Re "单控制体平滑雷诺数 [-]";
  SI.Velocity[Nw] u "体心流速 [m/s]";
  SI.Velocity[Nw] u_abs_smooth "与 Re 同正则化尺度的光滑速度绝对值（零流层流精确消去 Re 还原 Hagen-Poiseuille 斜率）[m/s]";

  // 压降输出
  Real[Nw] f_W "达西摩擦系数（由具体子模型给出）[-]";
  output SI.Pressure[Nw] dp "单控制体总压降 p[i] - p[i+1] [Pa]";
  SI.Pressure[Nw] Dpf "摩擦压降（正向流为正，倒流自动反号）[Pa]";
  SI.Pressure[Nw] Dpele "重力静压项 g*height*rho（z_a - z_b > 0 向下流时助推）[Pa]";

equation
  for i in 1:Nw loop
    rho[i] = Medium.density(states[i]);
    mu[i] = Medium.dynamicViscosity(states[i]);
    u[i] = m_flow[i] / (rho[i] * A[i]);
    Re[i] = sqrt((m_flow[i] * Dhyd[i] / (A[i] * mu[i])) ^ 2 + 1.0);
    u_abs_smooth[i] = Re[i] * mu[i] / (rho[i] * Dhyd[i]);
    Dpf[i] = CF_PressureLoss * f_W[i] * (L[i] / Dhyd[i]) * (rho[i] * u[i] * u_abs_smooth[i] / 2.0);
    Dpele[i] = Constants.g_n * height[i] * rho[i];
    dp[i] = Dpf[i] - Dpele[i];
  end for;

  annotation(__MWORKS(version="26.1.3"));
end PartialCellPressureDrop;
