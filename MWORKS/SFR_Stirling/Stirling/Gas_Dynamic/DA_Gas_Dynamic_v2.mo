within SFR_Stirling.Stirling.Gas_Dynamic;
model DA_Gas_Dynamic_v2 "守恒多节点斯特林气动"
  import SI = Modelica.Units.SI;

  // ================= 规模与缸体几何 =================
  parameter Integer n_groups(min = 1) = 40 "并联等效四缸热机组数 [-]"
    annotation(Dialog(tab = "结构参数", group = "装机规模"));
  parameter SI.Diameter D = 0.16 "缸径 [m]"
    annotation(Dialog(tab = "结构参数", group = "缸体"));
  parameter SI.Length S = 0.05 "活塞行程 [m]"
    annotation(Dialog(tab = "结构参数", group = "缸体"));
  parameter SI.Diameter d_rod = 0.0 "活塞杆直径 [m]"
    annotation(Dialog(tab = "结构参数", group = "缸体"));
  parameter SI.Length s_ref = 0.0 "活塞行程中点参考位移 [m]"
    annotation(Dialog(tab = "结构参数", group = "缸体"));
  parameter SI.Length clearance = 0.0005 "活塞余隙高度 [m]"
    annotation(Dialog(tab = "结构参数", group = "缸体"));

  protected
    final parameter SI.Area A_piston = Modelica.Constants.pi * D ^ 2 / 4.0 "活塞截面积 [m2]";
    final parameter SI.Area A_top = A_piston "热腔侧有效面积 [m2]";
    final parameter SI.Area A_bot = A_piston - Modelica.Constants.pi * d_rod ^ 2 / 4.0 "冷腔侧有效面积 [m2]";
    final parameter SI.Volume V_h0 = clearance * A_top "热腔余隙容积 [m3]";
    final parameter SI.Volume V_c0 = clearance * A_bot "冷腔余隙容积 [m3]";
  public

  // ================= 换热器与回热器几何 =================
  parameter SI.Length d_hx = 0.004 "加热管内径 [m]"
    annotation(Dialog(tab = "换热器几何", group = "加热器"));
  parameter Integer n_hx = 80 "单缸加热管根数 [-]"
    annotation(Dialog(tab = "换热器几何", group = "加热器"));
  parameter SI.Length L_hx = 0.50 "加热管有效长度 [m]"
    annotation(Dialog(tab = "换热器几何", group = "加热器"));
  parameter SI.Volume V_hx = n_hx * Modelica.Constants.pi / 4.0 * d_hx ^ 2 * L_hx "单循环加热器死容积 [m3]"
    annotation(Dialog(tab = "换热器几何", group = "加热器"));
  parameter SI.Area A_hx = n_hx * Modelica.Constants.pi / 4.0 * d_hx ^ 2 "单循环加热器流通面积 [m2]"
    annotation(Dialog(tab = "换热器几何", group = "加热器"));

  parameter SI.Length d_cx = 0.001 "冷却管内径 [m]"
    annotation(Dialog(tab = "换热器几何", group = "冷却器"));
  parameter Integer n_cx = 1750 "单缸冷却管根数 [-]"
    annotation(Dialog(tab = "换热器几何", group = "冷却器"));
  parameter SI.Length L_cx = 0.12 "冷却管有效高度 [m]"
    annotation(Dialog(tab = "换热器几何", group = "冷却器"));
  parameter SI.Volume V_cl = n_cx * Modelica.Constants.pi / 4.0 * d_cx ^ 2 * L_cx "单循环冷却器死容积 [m3]"
    annotation(Dialog(tab = "换热器几何", group = "冷却器"));
  parameter SI.Area A_cx = n_cx * Modelica.Constants.pi / 4.0 * d_cx ^ 2 "单循环冷却器流通面积 [m2]"
    annotation(Dialog(tab = "换热器几何", group = "冷却器"));

  parameter SI.Length D_reg_in = 0.165 "回热器环形内径 [m]"
    annotation(Dialog(tab = "换热器几何", group = "回热器"));
  parameter SI.Length D_reg_out = 0.255 "回热器环形外径 [m]"
    annotation(Dialog(tab = "换热器几何", group = "回热器"));
  parameter SI.Length L_reg = 0.09 "回热器高度 [m]"
    annotation(Dialog(tab = "换热器几何", group = "回热器"));
  parameter Real eps_por(min = 0.1, max = 0.98) = 0.50 "回热器丝网孔隙率 [-]"
    annotation(Dialog(tab = "换热器几何", group = "回热器"));
  parameter SI.Length d_wire = 1.0e-4 "回热器丝网丝径 [m]"
    annotation(Dialog(tab = "换热器几何", group = "回热器"));
  parameter SI.Volume V_reg = Modelica.Constants.pi / 4.0 * (D_reg_out ^ 2 - D_reg_in ^ 2) * L_reg * eps_por
    "单循环回热器气体总容积 [m3]"
    annotation(Dialog(tab = "换热器几何", group = "回热器"));
  parameter SI.Area A_rx = V_reg / L_reg "回热器有效流通面积 [m2]"
    annotation(Dialog(tab = "换热器几何", group = "回热器"));
  parameter SI.Length d_rx = eps_por * d_wire / (1.0 - eps_por) "回热器丝网水力直径 [m]"
    annotation(Dialog(tab = "换热器几何", group = "回热器"));
  parameter Integer n_reg(min = 3) = 10 "回热器轴向离散节点数 [-]"
    annotation(Dialog(tab = "换热器几何", group = "回热器"));

  protected
    final parameter SI.Volume V_node = V_reg / (n_reg * 1.0) "回热器单节点气体容积 [m3]";
    final parameter SI.Area A_mat_solid = Modelica.Constants.pi / 4.0 * (D_reg_out ^ 2 - D_reg_in ^ 2) * (1.0 - eps_por)
      "回热器丝网固体截面积 [m2]";
  public

  // ================= 工质与充气初态 =================
  parameter Real R_gas = 2077.0 "理想氦气气体常数 [J/(kg.K)]"
    annotation(Dialog(tab = "工质与工况", group = "工质物性"));
  parameter Real gamma = 1.667 "理想氦气比热比 [-]"
    annotation(Dialog(tab = "工质与工况", group = "工质物性"));
  parameter SI.Pressure P_m(min = 1.0e5) = 1.48e7 "循环平均充气压力 [Pa]"
    annotation(Dialog(tab = "工质与工况", group = "充气初态"));
  parameter SI.Temperature T_wh_start = 713.15 "热侧初始气体温度猜测值 [K]"
    annotation(Dialog(tab = "工质与工况", group = "充气初态"));
  parameter SI.Temperature T_wc_start = 323.15 "冷侧初始气体温度猜测值 [K]"
    annotation(Dialog(tab = "工质与工况", group = "充气初态"));

  protected
    final parameter Real cv = R_gas / (gamma - 1.0) "定容比热容 [J/(kg.K)]";
    final parameter Real cp = cv * gamma "定压比热容 [J/(kg.K)]";
    final parameter SI.Temperature T_lin_init[n_reg] =
      {T_wh_start - ((k * 1.0) - 0.5) / (n_reg * 1.0) * (T_wh_start - T_wc_start) for k in 1:n_reg}
      "回热器初始线性温度剖面 [K]";
    final parameter SI.Volume V_h_mid = V_h0 + 0.5 * A_top * S + V_hx "行程中点热侧容积 [m3]";
    final parameter SI.Volume V_c_mid = V_c0 + 0.5 * A_bot * S + V_cl "行程中点冷侧容积 [m3]";
    final parameter SI.Mass M_charge_nom = P_m * (
      V_h_mid / (R_gas * T_wh_start) +
      V_c_mid / (R_gas * T_wc_start) +
      sum(V_node / (R_gas * T_lin_init[k]) for k in 1:n_reg))
      "单循环对称充气总质量 [kg]";
  public

  // ================= 换热与丝网热容 =================
  parameter Real U_h(min = 1.0) = 8.0e4 "单循环热侧气体对流热导 [W/K]"
    annotation(Dialog(tab = "换热能力", group = "换热器"));
  parameter Real U_c(min = 1.0) = 4.0e5 "单循环冷侧气体对流热导 [W/K]"
    annotation(Dialog(tab = "换热能力", group = "换热器"));
  parameter Real U_reg(min = 1.0) = 2.6e5 "单循环回热器总对流热导 [W/K]"
    annotation(Dialog(tab = "换热能力", group = "回热器"));
  parameter SI.Mass m_reg_mat(min = 0.01) = 6.0 "单循环回热器丝网总质量 [kg]"
    annotation(Dialog(tab = "换热能力", group = "回热器"));
  parameter Real cp_reg_mat(min = 10.0) = 500.0 "回热器丝网比热容 [J/(kg.K)]"
    annotation(Dialog(tab = "换热能力", group = "回热器"));
  parameter Boolean enableRegAxialCond = false "是否启用丝网节点间守恒轴向导热"
    annotation(Dialog(tab = "换热能力", group = "回热器"));
  parameter SI.ThermalConductivity k_mat_eff = 2.0 "丝网有效轴向导热率 [W/(m.K)]"
    annotation(Dialog(tab = "换热能力", group = "回热器", enable = enableRegAxialCond));

  protected
    final parameter SI.HeatCapacity C_mat_node = (m_reg_mat / (n_reg * 1.0)) * cp_reg_mat "单节点丝网热容 [J/K]";
    final parameter SI.ThermalConductance G_ax_seg =
      if enableRegAxialCond then k_mat_eff * A_mat_solid / (L_reg / (n_reg * 1.0)) else 0.0
      "相邻丝网节点间轴向导热热导 [W/K]";
  public

  // ================= 流阻与穿梭损 =================
  parameter Boolean enableFlowLoss = true "是否启用粘性流动压降"
    annotation(Dialog(tab = "流阻与损失", group = "流阻"));
  parameter Real R_min(min = 1.0e-8) = 1.0e-4 "无流阻模式残余流阻下限 [Pa.s/kg]"
    annotation(Dialog(tab = "流阻与损失", group = "流阻"));
  parameter Real A_mu = 196.0 "氦气动力粘度拟合常数项 [1e-7 Pa.s]"
    annotation(Dialog(tab = "流阻与损失", group = "流阻"));
  parameter Real B_mu = 0.435 "氦气动力粘度温度斜率 [1e-7 Pa.s/K]"
    annotation(Dialog(tab = "流阻与损失", group = "流阻"));
  parameter Real C_mu = 0.0 "氦气动力粘度压力修正系数 [1e-7 Pa.s/MPa]"
    annotation(Dialog(tab = "流阻与损失", group = "流阻"));
  parameter SI.Time tau_delay(min = 1.0e-6) = 1.0e-4 "界面流量低通滤波时间常数 [s]"
    annotation(Dialog(tab = "流阻与损失", group = "流阻"));

  parameter Boolean enableShuttleLoss = true "是否启用活塞穿梭导热损失"
    annotation(Dialog(tab = "流阻与损失", group = "穿梭损"));
  parameter SI.Length delta_gap(min = 1.0e-5) = 4.5e-4 "活塞气缸径向间隙 [m]"
    annotation(Dialog(tab = "流阻与损失", group = "穿梭损"));
  parameter Real A_kg = -10.471 "氦气导热率对数拟合常数项 [-]"
    annotation(Dialog(tab = "流阻与损失", group = "穿梭损"));
  parameter Real B_kg = 0.70 "氦气导热率对数拟合温度指数 [-]"
    annotation(Dialog(tab = "流阻与损失", group = "穿梭损"));

  parameter SI.MassFlowRate m_upw(min = 1.0e-5) = 0.02 "迎风平滑过渡质量流量 [kg/s]"
    annotation(Dialog(tab = "数值参数", group = "数值稳定化"));

  // ================= 端口 =================
  Modelica.Blocks.Interfaces.RealInput s[4] "四缸活塞位移（正为向热腔移动）[m]"
    annotation(Placement(
      transformation(origin = {-110, 45}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {-110, 45}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Interfaces.RealInput v[4] "四缸活塞速度（正为向热腔移动）[m/s]"
    annotation(Placement(
      transformation(origin = {-110, -45}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {-110, -45}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPort_h
    "加热器内壁热口（流入为吸热）"
    annotation(Placement(
      transformation(origin = {0, 100}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {0, 100}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a heatPort_c
    "冷却器内壁热口（流出为排热）"
    annotation(Placement(
      transformation(origin = {0, -100}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {0, -100}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Interfaces.RealOutput f_gas[4] "四缸活塞净气体力（沿位移正方向）[N]"
    annotation(Placement(
      transformation(origin = {110, 45}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, 45}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Interfaces.RealOutput power_ind_single "单组四缸指示功率 [W]"
    annotation(Placement(
      transformation(origin = {110, -45}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, -45}, extent = {{-10, -10}, {10, 10}})));

  // ================= 腔室几何与热力状态 =================
  SI.Temperature T_wh "加热器内壁温度 [K]";
  SI.Temperature T_wc "冷却器内壁温度 [K]";
  SI.Temperature T_r_eff "回热器对数平均有效温度 [K]";
  SI.ThermalConductivity K_g "穿梭间隙工质导热率 [W/(m.K)]";

  SI.Volume Vh[4] "热侧控制体容积 [m3]";
  SI.Volume Vc[4] "冷侧控制体容积 [m3]";
  Real Vdot_h[4] "热侧容积变化率 [m3/s]";
  Real Vdot_c[4] "冷侧容积变化率 [m3/s]";

  SI.Pressure Ph[4](each start = P_m) "热侧气体压力 [Pa]";
  SI.Pressure Pc[4](each start = P_m) "冷侧气体压力 [Pa]";
  SI.Pressure Preg[4, n_reg](each start = P_m) "回热器各节点气体压力 [Pa]";
  SI.Temperature Th[4](each start = T_wh_start) "热侧气体温度 [K]";
  SI.Temperature Tc[4](each start = T_wc_start) "冷侧气体温度 [K]";
  SI.Temperature Treg[4, n_reg] "回热器各节点气体温度 [K]";
  SI.Temperature Tmat[4, n_reg] "回热器各节点丝网温度 [K]";

  SI.Mass mh[4] "热侧气体质量 [kg]";
  SI.Mass mreg[4, n_reg] "回热器各节点气体质量 [kg]";
  SI.Mass mc[4] "冷侧气体质量 [kg]";

  // ================= 界面质量流与局部流阻 =================
  SI.MassFlowRate mp_h[4] "热侧流出质量流量 [kg/s]";
  SI.MassFlowRate mp_c[4] "冷侧流入质量流量 [kg/s]";
  SI.MassFlowRate mp_int[4, n_reg + 1] "全链各界面质量流量 [kg/s]";
  SI.MassFlowRate mp_rx[4] "回热器平均质量流量 [kg/s]";
  SI.MassFlowRate mp_fh[4](each start = 0.0) "热侧低通滤波质量流量 [kg/s]";
  SI.MassFlowRate mp_fr[4](each start = 0.0) "回热器低通滤波质量流量 [kg/s]";
  SI.MassFlowRate mp_fc[4](each start = 0.0) "冷侧低通滤波质量流量 [kg/s]";

  SI.Density rho_h[4] "热侧气体密度 [kg/m3]";
  SI.Density rho_reg[4, n_reg] "回热器各节点气体密度 [kg/m3]";
  SI.Density rho_c[4] "冷侧气体密度 [kg/m3]";
  SI.DynamicViscosity mu_h[4] "热侧局部动力粘度 [Pa.s]";
  SI.DynamicViscosity mu_reg[4, n_reg] "回热器各节点局部动力粘度 [Pa.s]";
  SI.DynamicViscosity mu_c[4] "冷侧局部动力粘度 [Pa.s]";

  SI.Velocity u_hx[4] "加热器气体流速 [m/s]";
  SI.Velocity u_reg[4, n_reg] "回热器各节点气体流速 [m/s]";
  SI.Velocity u_cx[4] "冷却器气体流速 [m/s]";
  Real Re_hx[4] "加热器雷诺数 [-]";
  Real Re_reg[4, n_reg] "回热器各节点雷诺数 [-]";
  Real Re_cx[4] "冷却器雷诺数 [-]";
  Real Cref_hx[4] "加热器摩擦因数 [-]";
  Real Cref_reg[4, n_reg] "回热器各节点摩擦因数 [-]";
  Real Cref_cx[4] "冷却器摩擦因数 [-]";

  Real R_hx[4] "加热器流阻 [Pa.s/kg]";
  Real R_reg_node[4, n_reg] "回热器单节点局部流阻 [Pa.s/kg]";
  Real R_cx[4] "冷却器流阻 [Pa.s/kg]";
  Real R_int[4, n_reg + 1] "界面总流阻 [Pa.s/kg]";
  SI.Pressure dp_hx[4] "加热器压降 [Pa]";
  SI.Pressure dp_rx[4] "回热器总压降 [Pa]";
  SI.Pressure dp_cx[4] "冷却器压降 [Pa]";

  // ================= 换热、迎风与第一定律守恒监测 =================
  SI.HeatFlowRate Qh[4] "单循环热侧气体吸热 [W]";
  SI.HeatFlowRate Qc[4] "单循环冷侧气体换热（放热为负）[W]";
  SI.HeatFlowRate Qreg[4, n_reg] "回热器各节点丝网向气体换热 [W]";
  SI.HeatFlowRate Q_ax[4, n_reg - 1] "回热器相邻丝网节点轴向导热 [W]";
  SI.HeatFlowRate Q_sh[4] "单循环活塞穿梭热损失 [W]";

  Real th_h[4] "热侧界面迎风权重 [-]";
  Real th_c[4] "冷侧界面迎风权重 [-]";
  Real th_r[4, n_reg - 1] "回热器内部界面迎风权重 [-]";
  SI.Temperature T_h_out[4] "热侧界面迎风温度 [K]";
  SI.Temperature T_c_in[4] "冷侧界面迎风温度 [K]";
  SI.Temperature T_r_in[4, n_reg] "回热器节点入口迎风温度 [K]";
  SI.Temperature T_r_out[4, n_reg] "回热器节点出口迎风温度 [K]";

  SI.Mass M_tot[4] "单循环总工质质量 [kg]";
  SI.Pressure p_max_inst "四缸瞬时最高气体压力 [Pa]";
  SI.Pressure p_min_inst "四缸瞬时最低气体压力 [Pa]";
  SI.Energy E_gas_tot "全部机组工质总内能 [J]";
  SI.Energy E_mat_tot "全部机组回热器丝网总内能 [J]";
  SI.Power dE_gas_dt "全部机组工质内能变化率 [W]";
  SI.Power dE_mat_dt "全部机组回热器丝网内能变化率 [W]";
  SI.HeatFlowRate Q_in_tot "全部机组热口总吸热 [W]";
  SI.HeatFlowRate Q_out_cycle_tot "全部机组循环总排热（含穿梭损）[W]";
  SI.Power P_ind_tot "全部机组总指示功率 [W]";
  SI.Power Q_balance_err "气动模块第一定律瞬时残差 [W]";
  Real eta_ind "瞬时指示热效率 [-]";
  Real NTU[4] "回热器传热单元数 [-]";
  Real eps_eff[4] "回热器有效度 [-]";

  function CrefSmooth "分段光滑雷诺摩擦因数"
    input Real Re "雷诺数 [-]";
    output Real Cref "雷诺摩擦因数 [-]";
  protected
    Real Re_pos;
    Real fB;
    Real fC;
    Real t1;
    Real t2;
    Real w1;
    Real w2;
  algorithm
    Re_pos := max(Re, 1.0e-6);
    fB := 7.343e-4 * Re_pos ^ 1.3142;
    fC := 0.0791 * Re_pos ^ 0.75;
    t1 := if noEvent(Re_pos <= 1600.0) then 0.0 else if noEvent(Re_pos >= 2400.0) then 1.0 else (Re_pos - 1600.0) / 800.0;
    t2 := if noEvent(Re_pos <= 3600.0) then 0.0 else if noEvent(Re_pos >= 4400.0) then 1.0 else (Re_pos - 3600.0) / 800.0;
    w1 := t1 ^ 2 * (3.0 - 2.0 * t1);
    w2 := t2 ^ 2 * (3.0 - 2.0 * t2);
    Cref := 16.0 * (1.0 - w1) + fB * w1 * (1.0 - w2) + fC * w1 * w2;
  end CrefSmooth;

  function muHe "氦气局部动力粘度"
    input SI.Temperature T "局部气体温度 [K]";
    input Real A_c "粘度常数项";
    input Real B_c "粘度温度斜率";
    input Real C_c "粘度压力系数";
    input SI.Pressure P_ref "参考压力 [Pa]";
    output SI.DynamicViscosity mu "动力粘度 [Pa.s]";
  protected
    SI.Temperature T_safe;
  algorithm
    T_safe := max(T, 150.0);
    mu := (A_c + B_c * (T_safe - 293.0) + C_c * (P_ref / 1.0e6)) * 1.0e-7;
  end muHe;

equation
  T_wh = heatPort_h.T;
  T_wc = heatPort_c.T;
  T_r_eff = if noEvent(abs(T_wh - T_wc) > 1.0e-3) then
      (T_wh - T_wc) / Modelica.Math.log(max(T_wh, 200.0) / max(T_wc, 200.0))
    else
      0.5 * (T_wh + T_wc);
  K_g = 100.0 * Modelica.Math.exp(A_kg + B_kg * Modelica.Math.log(max(T_r_eff, 200.0)));

  for i in 1:4 loop
    // ---- 腔室容积与精确体积变化率 ----
    Vh[i] = V_h0 + A_top * (s_ref + 0.5 * S - s[i]) + V_hx;
    Vc[i] = V_c0 + A_bot * (s[mod(i, 4) + 1] - (s_ref - 0.5 * S)) + V_cl;
    Vdot_h[i] = -A_top * v[i];
    Vdot_c[i] = A_bot * v[mod(i, 4) + 1];

    // ---- 理想气体状态方程 ----
    Ph[i] * Vh[i] = mh[i] * R_gas * Th[i];
    Pc[i] * Vc[i] = mc[i] * R_gas * Tc[i];
    for k in 1:n_reg loop
      Treg[i, k] = Preg[i, k] * V_node / (mreg[i, k] * R_gas);
    end for;

    // ---- 逐节点本地密度、粘性与流阻 ----
    der(mp_fh[i]) = (mp_h[i] - mp_fh[i]) / tau_delay;
    der(mp_fr[i]) = (mp_rx[i] - mp_fr[i]) / tau_delay;
    der(mp_fc[i]) = (mp_c[i] - mp_fc[i]) / tau_delay;
    mp_rx[i] = 0.5 * (mp_h[i] + mp_c[i]);

    rho_h[i] = mh[i] / Vh[i];
    rho_c[i] = mc[i] / Vc[i];
    mu_h[i] = muHe(Ph[i] * Vh[i] / (mh[i] * R_gas), A_mu, B_mu, C_mu, P_m);
    mu_c[i] = muHe(Pc[i] * Vc[i] / (mc[i] * R_gas), A_mu, B_mu, C_mu, P_m);

    u_hx[i] = mp_fh[i] / (rho_h[i] * A_hx);
    u_cx[i] = mp_fc[i] / (rho_c[i] * A_cx);
    Re_hx[i] = rho_h[i] * abs(u_hx[i]) * d_hx / mu_h[i];
    Re_cx[i] = rho_c[i] * abs(u_cx[i]) * d_cx / mu_c[i];
    Cref_hx[i] = CrefSmooth(Re_hx[i]);
    Cref_cx[i] = CrefSmooth(Re_cx[i]);
    R_hx[i] = 2.0 * Cref_hx[i] * mu_h[i] * V_hx / (d_hx ^ 2 * A_hx ^ 2 * rho_h[i]);
    R_cx[i] = 2.0 * Cref_cx[i] * mu_c[i] * V_cl / (d_cx ^ 2 * A_cx ^ 2 * rho_c[i]);

    for k in 1:n_reg loop
      rho_reg[i, k] = mreg[i, k] / V_node;
      mu_reg[i, k] = muHe(Treg[i, k], A_mu, B_mu, C_mu, P_m);
      u_reg[i, k] = mp_fr[i] / (rho_reg[i, k] * A_rx);
      Re_reg[i, k] = rho_reg[i, k] * abs(u_reg[i, k]) * d_rx / mu_reg[i, k];
      Cref_reg[i, k] = CrefSmooth(Re_reg[i, k]);
      R_reg_node[i, k] = 2.0 * Cref_reg[i, k] * mu_reg[i, k] * V_node / (d_rx ^ 2 * A_rx ^ 2 * rho_reg[i, k]);
    end for;

    if enableFlowLoss then
      R_int[i, 1] = R_hx[i] + 0.5 * R_reg_node[i, 1];
      for k in 1:n_reg - 1 loop
        R_int[i, k + 1] = 0.5 * (R_reg_node[i, k] + R_reg_node[i, k + 1]);
      end for;
      R_int[i, n_reg + 1] = 0.5 * R_reg_node[i, n_reg] + R_cx[i];
    else
      for k in 1:n_reg + 1 loop
        R_int[i, k] = R_min;
      end for;
    end if;

    // ---- 压差驱动质量流量 ----
    mp_int[i, 1] = (Ph[i] - Preg[i, 1]) / R_int[i, 1];
    for k in 1:n_reg - 1 loop
      mp_int[i, k + 1] = (Preg[i, k] - Preg[i, k + 1]) / R_int[i, k + 1];
    end for;
    mp_int[i, n_reg + 1] = (Preg[i, n_reg] - Pc[i]) / R_int[i, n_reg + 1];
    mp_h[i] = mp_int[i, 1];
    mp_c[i] = mp_int[i, n_reg + 1];

    dp_hx[i] = -R_hx[i] * mp_h[i];
    dp_cx[i] = -R_cx[i] * mp_c[i];
    dp_rx[i] = -(Preg[i, 1] - Preg[i, n_reg]) - (R_int[i, 1] - R_hx[i]) * mp_h[i] - (R_int[i, n_reg + 1] - R_cx[i]) * mp_c[i];

    // ---- 质量守恒方程 ----
    der(mh[i]) = -mp_h[i];
    der(mreg[i, 1]) = mp_int[i, 1] - mp_int[i, 2];
    for k in 2:n_reg - 1 loop
      der(mreg[i, k]) = mp_int[i, k] - mp_int[i, k + 1];
    end for;
    der(mreg[i, n_reg]) = mp_int[i, n_reg] - mp_int[i, n_reg + 1];
    der(mc[i]) = mp_c[i];

    // ---- 壁面与回热器换热 ----
    Qh[i] = U_h * (T_wh - Ph[i] * Vh[i] / (mh[i] * R_gas));
    Qc[i] = U_c * (T_wc - Pc[i] * Vc[i] / (mc[i] * R_gas));
    for k in 1:n_reg loop
      Qreg[i, k] = (U_reg / (n_reg * 1.0)) * (Tmat[i, k] - Treg[i, k]);
    end for;

    // ---- 迎风焓流温度 ----
    th_h[i] = 0.5 * (1.0 + Modelica.Math.tanh(mp_fh[i] / m_upw));
    th_c[i] = 0.5 * (1.0 + Modelica.Math.tanh(mp_fc[i] / m_upw));
    T_h_out[i] = th_h[i] * (Ph[i] * Vh[i] / (mh[i] * R_gas)) + (1.0 - th_h[i]) * Treg[i, 1];
    T_c_in[i] = th_c[i] * Treg[i, n_reg] + (1.0 - th_c[i]) * (Pc[i] * Vc[i] / (mc[i] * R_gas));
    for k in 1:n_reg - 1 loop
      th_r[i, k] = 0.5 * (1.0 + Modelica.Math.tanh(mp_fr[i] / m_upw));
      T_r_out[i, k] = th_r[i, k] * Treg[i, k] + (1.0 - th_r[i, k]) * Treg[i, k + 1];
      T_r_in[i, k + 1] = T_r_out[i, k];
    end for;
    T_r_in[i, 1] = T_h_out[i];
    T_r_out[i, n_reg] = T_c_in[i];

    // ---- 开口系能量方程 ----
    der(Ph[i]) = ((gamma - 1.0) * (Qh[i] - mp_h[i] * cp * T_h_out[i]) - gamma * Ph[i] * Vdot_h[i]) / Vh[i];
    for k in 1:n_reg loop
      der(Preg[i, k]) = (gamma - 1.0) * (Qreg[i, k] + mp_int[i, k] * cp * T_r_in[i, k] - mp_int[i, k + 1] * cp * T_r_out[i, k]) / V_node;
    end for;
    der(Pc[i]) = ((gamma - 1.0) * (Qc[i] + mp_c[i] * cp * T_c_in[i]) - gamma * Pc[i] * Vdot_c[i]) / Vc[i];

    // ---- 纯守恒回热器丝网热容方程（无外部温度锚定项） ----
    for k in 1:n_reg - 1 loop
      Q_ax[i, k] = G_ax_seg * (Tmat[i, k] - Tmat[i, k + 1]);
    end for;
    C_mat_node * der(Tmat[i, 1]) = -Qreg[i, 1] - Q_ax[i, 1];
    for k in 2:n_reg - 1 loop
      C_mat_node * der(Tmat[i, k]) = -Qreg[i, k] + Q_ax[i, k - 1] - Q_ax[i, k];
    end for;
    C_mat_node * der(Tmat[i, n_reg]) = -Qreg[i, n_reg] + Q_ax[i, n_reg - 1];

    // ---- 活塞穿梭导热损失 ----
    Q_sh[i] = if enableShuttleLoss then
        K_g * Modelica.Constants.pi * D * S * (T_wh - T_wc) / (2.0 * delta_gap)
      else
        0.0;

    // ---- 活塞净气体力（沿 +s 方向：下方冷腔向上推，上方热腔向下压） ----
    f_gas[i] = Pc[if i == 1 then 4 else i - 1] * A_bot - Ph[i] * A_top;

    // ---- 单循环诊断量 ----
    M_tot[i] = mh[i] + sum(mreg[i, :]) + mc[i];
    NTU[i] = U_reg / (2.0 * cp * max(abs(mp_rx[i]), m_upw));
    eps_eff[i] = NTU[i] / (1.0 + NTU[i]);
  end for;

  // ================= 热口守恒与第一定律监测 =================
  heatPort_h.Q_flow = (n_groups * 1.0) * sum(Qh + Q_sh);
  heatPort_c.Q_flow = (n_groups * 1.0) * sum(Qc - Q_sh);

  power_ind_single = sum(f_gas .* v);
  P_ind_tot = (n_groups * 1.0) * power_ind_single;
  Q_in_tot = heatPort_h.Q_flow;
  Q_out_cycle_tot = -heatPort_c.Q_flow;
  eta_ind = P_ind_tot / max(Q_in_tot, 1.0);

  p_max_inst = max(max(Ph), max(Pc));
  p_min_inst = min(min(Ph), min(Pc));

  E_gas_tot = (n_groups * 1.0) / (gamma - 1.0) * sum(
    Ph[i] * Vh[i] + Pc[i] * Vc[i] + sum(Preg[i, k] * V_node for k in 1:n_reg) for i in 1:4);
  E_mat_tot = (n_groups * 1.0) * C_mat_node * sum(sum(Tmat[i, k] for k in 1:n_reg) for i in 1:4);
  dE_gas_dt = (n_groups * 1.0) / (gamma - 1.0) * sum(
    der(Ph[i]) * Vh[i] + Ph[i] * Vdot_h[i] + der(Pc[i]) * Vc[i] + Pc[i] * Vdot_c[i]
    + sum(der(Preg[i, k]) * V_node for k in 1:n_reg) for i in 1:4);
  dE_mat_dt = (n_groups * 1.0) * C_mat_node * sum(sum(der(Tmat[i, k]) for k in 1:n_reg) for i in 1:4);
  Q_balance_err = Q_in_tot - Q_out_cycle_tot - P_ind_tot - (dE_gas_dt + dE_mat_dt);

initial equation
  for i in 1:4 loop
    Ph[i] = M_charge_nom / (
      Vh[i] / (R_gas * T_wh_start) +
      Vc[i] / (R_gas * T_wc_start) +
      sum(V_node / (R_gas * T_lin_init[k]) for k in 1:n_reg));
    Pc[i] = Ph[i];
    mh[i] = Ph[i] * Vh[i] / (R_gas * T_wh_start);
    mc[i] = Pc[i] * Vc[i] / (R_gas * T_wc_start);
    mp_fh[i] = 0.0;
    mp_fr[i] = 0.0;
    mp_fc[i] = 0.0;
    for k in 1:n_reg loop
      Preg[i, k] = Ph[i];
      mreg[i, k] = Preg[i, k] * V_node / (R_gas * T_lin_init[k]);
      Tmat[i, k] = T_lin_init[k];
    end for;
  end for;

  annotation(
    __MWORKS(version = "26.6.0"),
    defaultComponentName = "gas",
    Icon(
      coordinateSystem(extent = {{-100, -100}, {100, 100}}, grid = {2, 2}),
      graphics = {
        Rectangle(
          extent = {{-96, 96}, {96, -96}},
          lineColor = {74, 85, 97},
          fillColor = {247, 250, 252},
          fillPattern = FillPattern.Solid,
          lineThickness = 1.0,
          radius = 8),
        Rectangle(
          extent = {{-72, 74}, {72, 34}},
          lineColor = {210, 70, 35},
          fillColor = {235, 110, 70},
          fillPattern = FillPattern.Solid,
          radius = 4),
        Rectangle(
          extent = {{-72, 22}, {72, -22}},
          lineColor = {110, 80, 150},
          fillColor = {170, 145, 205},
          fillPattern = FillPattern.Cross,
          radius = 4),
        Rectangle(
          extent = {{-72, -34}, {72, -74}},
          lineColor = {30, 110, 180},
          fillColor = {90, 165, 225},
          fillPattern = FillPattern.Solid,
          radius = 4),
        Text(
          origin = {0, 54},
          extent = {{-60, 12}, {60, -12}},
          lineColor = {255, 255, 255},
          textString = "Heater"),
        Text(
          origin = {0, 0},
          extent = {{-60, 12}, {60, -12}},
          lineColor = {44, 62, 80},
          textString = "Regen (%n_reg)"),
        Text(
          origin = {0, -54},
          extent = {{-60, 12}, {60, -12}},
          lineColor = {255, 255, 255},
          textString = "Cooler"),
        Text(
          origin = {-95, 118},
          extent = {{-90, 14}, {90, -14}},
          lineColor = {44, 62, 80},
          textString = "%name")}),
    Diagram(coordinateSystem(extent = {{-100, -100}, {100, 100}}, grid = {2, 2})),
    Documentation(info = "<html>
<h4>功能说明</h4>
<p>四缸双作用斯特林多节点气体动力学守恒模型：直接接收机械机构输出的精确活塞位移 <code>s[4]</code> 与速度 <code>v[4]</code>，
采用逐节点本地密度与动力粘度评估流阻，取消回热器外部温度松弛锚定项，并通过真实壁温热口 <code>heatPort_h</code> / <code>heatPort_c</code>
实现严格第一定律能量守恒。</p>
</html>"));
end DA_Gas_Dynamic_v2;
