within SFR_Stirling.Stirling.StirlingEngine;
model DA_Engine_Avg "周期平均快算斯特林"
  import SI = Modelica.Units.SI;
  extends SFR_Stirling.Stirling.Interfaces.PartialPowerConversion;

  // ================= 物理几何与充气工况参数 =================
  parameter SI.Diameter D = 0.16 "缸径 [m]"
    annotation(Dialog(tab = "气动参数", group = "几何与充气"));
  parameter SI.Length S = 0.05 "活塞行程 [m]"
    annotation(Dialog(tab = "气动参数", group = "几何与充气"));
  parameter SI.Pressure P_m(min = 1.0e5) = 1.48e7 "循环平均充气压力 [Pa]"
    annotation(Dialog(tab = "气动参数", group = "几何与充气"));
  parameter SI.Temperature T_wh_start = 728.15 "热壁初始参考温度 [K]"
    annotation(Dialog(tab = "初始化", group = "壁温初态"));
  parameter SI.Temperature T_wc_start = 318.15 "冷壁初始参考温度 [K]"
    annotation(Dialog(tab = "初始化", group = "壁温初态"));
  parameter Boolean steadyStateInitial = true "初始工质温度是否采用热平衡初态"
    annotation(Dialog(tab = "初始化", group = "壁温初态"));

  // ================= 换热导纳与热容惯性参数（按单组4缸口径定义，自动随 n_groups 线性缩放） =================
  parameter Real G_h_group(min = 1.0) = 321679.6 "单组热壁至热腔工质有效热导 [W/K]"
    annotation(Dialog(tab = "气动参数", group = "换热与热容"));
  parameter Real G_c_group(min = 1.0) = 1591502.325 "单组冷腔工质至冷壁有效热导 [W/K]"
    annotation(Dialog(tab = "气动参数", group = "换热与热容"));
  parameter SI.HeatCapacity C_h_group(min = 1.0) = 6000.0 "单组热端等效工质与丝网热容 [J/K]"
    annotation(Dialog(tab = "气动参数", group = "换热与热容"));
  parameter SI.HeatCapacity C_c_group(min = 1.0) = 6000.0 "单组冷端等效工质与丝网热容 [J/K]"
    annotation(Dialog(tab = "气动参数", group = "换热与热容"));

  protected
    final parameter Real G_h_eff = (n_groups * 1.0) * G_h_group "全部机组热壁至热腔有效热导 [W/K]";
    final parameter Real G_c_eff = (n_groups * 1.0) * G_c_group "全部机组冷腔至冷壁有效热导 [W/K]";
    final parameter SI.HeatCapacity C_h_eff = (n_groups * 1.0) * C_h_group "全部机组热端等效热容 [J/K]";
    final parameter SI.HeatCapacity C_c_eff = (n_groups * 1.0) * C_c_group "全部机组冷端等效热容 [J/K]";
  public

  // ================= 穿梭导热损失参数 =================
  parameter Boolean enableShuttleLoss = true "是否计入活塞穿梭导热损失"
    annotation(Dialog(tab = "气动参数", group = "穿梭损"));
  parameter SI.Length delta_gap(min = 1.0e-5) = 4.5e-4 "活塞气缸径向间隙 [m]"
    annotation(Dialog(tab = "气动参数", group = "穿梭损"));
  parameter Real A_kg = -10.471 "氦气导热率对数拟合常数项 [-]"
    annotation(Dialog(tab = "气动参数", group = "穿梭损"));
  parameter Real B_kg = 0.70 "氦气导热率对数拟合温度指数 [-]"
    annotation(Dialog(tab = "气动参数", group = "穿梭损"));

  // ================= 热力学周期平均标定系数 =================
  parameter SI.Temperature T_h_ref = 713.15 "标定参考热腔温度 [K]"
    annotation(Dialog(tab = "标定系数", group = "功率与效率"));
  parameter Real b0 = 0.85154007 "有效指示功系数常数项 [-]"
    annotation(Dialog(tab = "标定系数", group = "功率与效率"));
  parameter Real b1 = -0.61248989 "有效指示功温比一次项 [-]"
    annotation(Dialog(tab = "标定系数", group = "功率与效率"));
  parameter Real b2 = 0.06683845 "有效指示功热温修正项 [-]"
    annotation(Dialog(tab = "标定系数", group = "功率与效率"));
  parameter Real b3 = -0.25518615 "有效指示功温差二次项 [-]"
    annotation(Dialog(tab = "标定系数", group = "功率与效率"));
  parameter Real c0 = 1.16130088 "相对卡诺效率系数常数项 [-]"
    annotation(Dialog(tab = "标定系数", group = "功率与效率"));
  parameter Real c1 = -0.68108011 "相对卡诺效率温比一次项 [-]"
    annotation(Dialog(tab = "标定系数", group = "功率与效率"));
  parameter Real c2 = 0.08965542 "相对卡诺效率热温修正项 [-]"
    annotation(Dialog(tab = "标定系数", group = "功率与效率"));
  parameter Real c3 = -0.74754909 "相对卡诺效率温差二次项 [-]"
    annotation(Dialog(tab = "标定系数", group = "功率与效率"));

  protected
    final parameter SI.Volume V_sw = Modelica.Constants.pi * D ^ 2 / 4.0 * S "单缸扫气容积 [m3]";
    final parameter SI.Frequency f_nom = omega_nom / (2.0 * Modelica.Constants.pi) "额定工作频率 [Hz]";
    final parameter SI.Power scale_P = (n_groups * 1.0) * 4.0 * V_sw * P_m * f_nom "周期平均特征功率尺标 [W]";
  public

  // ================= 内部状态与观测变量 =================
  SI.Temperature T_wh "加热器内壁温度 [K]";
  SI.Temperature T_wc "冷却器内壁温度 [K]";
  SI.Temperature T_h_gas(start = T_wh_start - 3.0) "热腔工质周期平均温度 [K]";
  SI.Temperature T_c_gas(start = T_wc_start + 0.5) "冷腔工质周期平均温度 [K]";
  SI.Temperature T_r_eff "穿梭间隙对数平均温度 [K]";
  SI.ThermalConductivity K_g "穿梭间隙工质导热率 [W/(m.K)]";

  Real tau "冷热腔气体绝对温度比 [-]";
  Real d_tau "卡诺温差比 1 - tau [-]";
  Real B_num "无量纲有效指示功因子 [-]";
  Real C_num "相对卡诺指示效率因子 [-]";
  Real eta_cyc "纯气动循环指示效率 [-]";
  SI.HeatFlowRate Q_h_wall "热壁传入热腔工质热功率 [W]";
  SI.HeatFlowRate Q_c_wall "冷腔工质排向冷壁热功率 [W]";
  SI.HeatFlowRate Q_cycle_in "内部循环等效吸热功率 [W]";
  SI.HeatFlowRate Q_cycle_out "内部循环等效排热功率 [W]";
  SI.HeatFlowRate Q_sh_tot "全部机组活塞穿梭导热损失 [W]";
  SI.HeatFlowRate Q_loss_to_water "排入冷却水的机发损耗热 [W]";
  SI.Power dE_tot_dt "工质与丝网总储能变化率 [W]";
  Real rpm "轴转速 [r/min]";

equation
  T_wh = heatPort_h.T;
  T_wc = heatPort_c.T;

  T_r_eff = if noEvent(abs(T_wh - T_wc) > 1.0e-3) then
      (T_wh - T_wc) / Modelica.Math.log(max(T_wh, 200.0) / max(T_wc, 200.0))
    else
      0.5 * (T_wh + T_wc);
  K_g = 100.0 * Modelica.Math.exp(A_kg + B_kg * Modelica.Math.log(max(T_r_eff, 200.0)));
  Q_sh_tot = if enableShuttleLoss then
      (n_groups * 1.0) * 4.0 * K_g * Modelica.Constants.pi * D * S * (T_wh - T_wc) / (2.0 * delta_gap)
    else
      0.0;

  // 壁面与工质对流传热
  Q_h_wall = G_h_eff * (T_wh - T_h_gas);
  Q_c_wall = G_c_eff * (T_c_gas - T_wc);

  // 物理热力学周期平均功与热转换
  tau = max(T_c_gas, 200.0) / max(T_h_gas, 250.0);
  d_tau = max(1.0 - tau, 0.0);
  B_num = b0 + b1 * tau + b2 * (T_h_gas / T_h_ref - 1.0) + b3 * (1.0 - tau) ^ 2;
  C_num = max(c0 + c1 * tau + c2 * (T_h_gas / T_h_ref - 1.0) + c3 * (1.0 - tau) ^ 2, 0.05);

  P_ind_tot = scale_P * max(B_num, 0.0) * d_tau / (1.0 + tau);
  eta_cyc = C_num * d_tau;
  Q_cycle_in = scale_P * max(B_num, 0.0) / (C_num * (1.0 + tau))
    * (if noEvent(d_tau > 1.0e-3) then 1.0 else d_tau / 1.0e-3);
  Q_cycle_out = Q_cycle_in - P_ind_tot;

  // 两节点热容储能方程（严格保证瞬时第一定律闭合）
  C_h_eff * der(T_h_gas) = Q_h_wall - Q_cycle_in;
  C_c_eff * der(T_c_gas) = Q_cycle_out - Q_c_wall;

  // 机发损耗与热口严格守恒分配
  P_elec = eta_mg * P_ind_tot;
  Q_loss_mg = (1.0 - eta_mg) * P_ind_tot;
  Q_loss_to_water = frac_loss_to_water * Q_loss_mg;
  Q_amb = (1.0 - frac_loss_to_water) * Q_loss_mg;

  heatPort_h.Q_flow = Q_h_wall + Q_sh_tot;
  heatPort_c.Q_flow = -(Q_c_wall + Q_sh_tot + Q_loss_to_water);

  // 统一输出与第一定律监测
  Q_in = heatPort_h.Q_flow;
  Q_out = -heatPort_c.Q_flow;
  omega_out = omega_nom;
  rpm = omega_out * 30.0 / Modelica.Constants.pi;
  eta_th = P_ind_tot / max(Q_in, 1.0);
  eta_net = P_elec / max(Q_in, 1.0);
  dE_tot_dt = C_h_eff * der(T_h_gas) + C_c_eff * der(T_c_gas);
  Q_balance_err = Q_in - P_elec - Q_out - Q_amb - dE_tot_dt;

initial equation
  if steadyStateInitial then
    der(T_h_gas) = 0.0;
    der(T_c_gas) = 0.0;
  else
    T_h_gas = T_wh_start - 3.0;
    T_c_gas = T_wc_start + 0.5;
  end if;

  annotation(
    __MWORKS(version = "26.6.0"),
    defaultComponentName = "engineAvg",
    Icon(
      coordinateSystem(extent = {{-100, -100}, {100, 100}}, grid = {2, 2}),
      graphics = {
        Rectangle(
          extent = {{-96, 96}, {96, -96}},
          lineColor = {45, 95, 130},
          fillColor = {244, 249, 253},
          fillPattern = FillPattern.Solid,
          lineThickness = 1.0,
          radius = 8),
        Rectangle(
          extent = {{-72, 74}, {72, 42}},
          lineColor = {210, 70, 35},
          fillColor = {235, 110, 70},
          fillPattern = FillPattern.Solid,
          radius = 4),
        Rectangle(
          extent = {{-72, 30}, {72, -30}},
          lineColor = {45, 95, 130},
          fillColor = {225, 238, 248},
          fillPattern = FillPattern.Solid,
          radius = 6),
        Rectangle(
          extent = {{-72, -42}, {72, -74}},
          lineColor = {30, 110, 180},
          fillColor = {90, 165, 225},
          fillPattern = FillPattern.Solid,
          radius = 4),
        Text(
          origin = {0, 58},
          extent = {{-66, 12}, {66, -12}},
          lineColor = {255, 255, 255},
          textString = "Hot Wall"),
        Text(
          origin = {0, 8},
          extent = {{-66, 14}, {66, -14}},
          lineColor = {30, 60, 90},
          textString = "Stirling Avg"),
        Text(
          origin = {0, -14},
          extent = {{-66, 12}, {66, -12}},
          lineColor = {60, 85, 110},
          textString = "Cycle-Averaged"),
        Text(
          origin = {0, -58},
          extent = {{-66, 12}, {66, -12}},
          lineColor = {255, 255, 255},
          textString = "Cold Wall")}),
    Diagram(coordinateSystem(extent = {{-100, -100}, {100, 100}}, grid = {2, 2})),
    Documentation(info = "<html>
<h4>功能说明</h4>
<p>基于全阶守恒逐转模型（<code>DA_Engine_v2</code>）多壁温工况精确标定的物理热力学周期平均快算模型：
消除高频往复振荡，保留热/冷端等效工质热容惯性、穿梭导热损失与机发损耗分配，瞬时与稳态第一定律严格闭合，
且换热导纳与热容按单组参数随 <code>n_groups</code> 一致线性缩放，与 <code>DA_Engine_v2</code> 共享 <code>PartialPowerConversion</code>
标准接口并支持一键替换（标定系数适用于 <code>T_wh ∈ [380, 480] ℃</code>、<code>T_wc ∈ [30, 70] ℃</code> 及额定充压与转速邻域）。</p>
</html>"));
end DA_Engine_Avg;
