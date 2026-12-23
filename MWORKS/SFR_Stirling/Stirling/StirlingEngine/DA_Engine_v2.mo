within SFR_Stirling.Stirling.StirlingEngine;
model DA_Engine_v2 "守恒一维斯特林整机"
  import SI = Modelica.Units.SI;
  extends SFR_Stirling.Stirling.Interfaces.PartialPowerConversion;

  // ================= 气动与几何透传参数 =================
  parameter SI.Pressure P_m(min = 1.0e5) = 1.48e7 "循环平均充气压力 [Pa]"
    annotation(Dialog(tab = "气动参数", group = "充气与初态"));
  parameter Real eps_por(min = 0.3, max = 0.95) = 0.50 "回热器丝网孔隙率 [-]"
    annotation(Dialog(tab = "气动参数", group = "充气与初态"));
  parameter SI.Temperature T_wh_start = 713.15 "热侧初始气体温度 [K]"
    annotation(Dialog(tab = "气动参数", group = "充气与初态"));
  parameter SI.Temperature T_wc_start = 323.15 "冷侧初始气体温度 [K]"
    annotation(Dialog(tab = "气动参数", group = "充气与初态"));
  parameter Integer n_reg(min = 3) = 10 "回热器轴向离散节点数 [-]"
    annotation(Dialog(tab = "气动参数", group = "换热能力"));
  parameter Real U_h(min = 1.0) = 8.0e4 "单循环热侧气体对流热导 [W/K]"
    annotation(Dialog(tab = "气动参数", group = "换热能力"));
  parameter Real U_c(min = 1.0) = 4.0e5 "单循环冷侧气体对流热导 [W/K]"
    annotation(Dialog(tab = "气动参数", group = "换热能力"));
  parameter Real U_reg(min = 1.0) = 2.6e5 "单循环回热器总对流热导 [W/K]"
    annotation(Dialog(tab = "气动参数", group = "换热能力"));
  parameter Boolean enableFlowLoss = true "是否启用粘性流动压降"
    annotation(Dialog(tab = "气动参数", group = "损失选项"));
  parameter Boolean enableShuttleLoss = true "是否启用活塞穿梭导热损失"
    annotation(Dialog(tab = "气动参数", group = "损失选项"));
  parameter Boolean enableRegAxialCond = false "是否启用丝网节点间轴向导热"
    annotation(Dialog(tab = "气动参数", group = "损失选项"));

  // ================= 机械与负载透传参数 =================
  parameter Integer loadMode(min = 1, max = 3) = 1 "负载模式（1=同步PI调速，2=被动阻尼，3=恒速）"
    annotation(Dialog(tab = "运行工况", group = "负载"));
  parameter SI.Inertia J_eq(min = 1.0e-4) = 2.0 "单组折算曲轴飞轮惯量 [kg.m2]"
    annotation(Dialog(tab = "运行工况", group = "负载"));
  parameter SI.Torque tau_load_start = 1777.0 "同步调速积分器初始转矩猜测值（单组）[N.m]"
    annotation(Dialog(tab = "运行工况", group = "负载"));
  parameter Real K_sync_p(min = 0.0) = 800.0 "同步调速比例刚度（单组）[N.m.s/rad]"
    annotation(Dialog(tab = "运行工况", group = "负载"));
  parameter Real K_sync_i(min = 0.0) = 4000.0 "同步调速积分增益（单组）[N.m/rad]"
    annotation(Dialog(tab = "运行工况", group = "负载"));
  parameter SI.RotationalDampingConstant d_load(min = 0.0) = 10.0 "被动阻尼负载系数（单组）[N.m.s/rad]"
    annotation(Dialog(tab = "运行工况", group = "负载"));

  // ================= 子组件 =================
  SFR_Stirling.Stirling.Gas_Dynamic.DA_Gas_Dynamic_v2 gas(
    n_groups = n_groups,
    P_m = P_m,
    eps_por = eps_por,
    T_wh_start = T_wh_start,
    T_wc_start = T_wc_start,
    n_reg = n_reg,
    U_h = U_h,
    U_c = U_c,
    U_reg = U_reg,
    enableFlowLoss = enableFlowLoss,
    enableShuttleLoss = enableShuttleLoss,
    enableRegAxialCond = enableRegAxialCond)
    "守恒多节点气体动力学模块"
    annotation(Placement(transformation(origin = {-46, 12}, extent = {{-24, -24}, {24, 24}})));

  SFR_Stirling.Stirling.Mechanical.CrankMechanism1D crank(
    n_groups = n_groups,
    loadMode = loadMode,
    omega_nom = omega_nom,
    J_eq = J_eq,
    tau_load_start = tau_load_start,
    K_sync_p = K_sync_p,
    K_sync_i = K_sync_i,
    d_load = d_load,
    eta_mg = eta_mg,
    frac_loss_to_water = frac_loss_to_water)
    "一维解析曲柄滑块与发电负载模块"
    annotation(Placement(transformation(origin = {42, 12}, extent = {{-24, -24}, {24, 24}})));

  Modelica.Thermal.HeatTransfer.Sources.PrescribedHeatFlow lossToWater
    "机发水冷损耗热注入冷口"
    annotation(Placement(transformation(origin = {42, -56}, extent = {{10, -10}, {-10, 10}})));

  SI.Pressure p_max_inst "四缸瞬时最高气体压力 [Pa]";
  SI.Power dE_tot_dt "工质与丝网及飞轮总储能变化率 [W]";
  Real rpm "轴转速 [r/min]";

equation
  // 纯显式端口连接
  connect(gas.heatPort_h, heatPort_h)
    annotation(Line(points = {{-46, 36}, {-46, 80}, {0, 80}, {0, 100}}, color = {191, 0, 0}));
  connect(gas.heatPort_c, heatPort_c)
    annotation(Line(points = {{-46, -12}, {-46, -80}, {0, -80}, {0, -100}}, color = {191, 0, 0}));
  connect(crank.Q_loss_to_water, lossToWater.Q_flow)
    annotation(Line(points = {{68.4, -2.4}, {82, -2.4}, {82, -56}, {54, -56}}, color = {0, 0, 127}));
  connect(lossToWater.port, heatPort_c)
    annotation(Line(points = {{32, -56}, {0, -56}, {0, -100}}, color = {191, 0, 0}));

  connect(gas.f_gas, crank.f_gas)
    annotation(Line(points = {{-19.6, 22.8}, {15.6, 22.8}}, color = {0, 0, 127}));
  connect(crank.s, gas.s)
    annotation(Line(points = {{68.4, 26.4}, {76, 26.4}, {76, 56}, {-82, 56}, {-82, 22.8}, {-72.4, 22.8}}, color = {0, 0, 127}));
  connect(crank.v, gas.v)
    annotation(Line(points = {{68.4, 16.8}, {82, 16.8}, {82, 66}, {-90, 66}, {-90, 1.2}, {-72.4, 1.2}}, color = {0, 0, 127}));

  connect(crank.P_elec, P_elec)
    annotation(Line(points = {{68.4, 7.2}, {96, 7.2}, {96, 60}, {110, 60}}, color = {0, 0, 127}));
  connect(crank.omega_out, omega_out)
    annotation(Line(points = {{42, -14.4}, {42, -32}, {96, -32}, {96, -60}, {110, -60}}, color = {0, 0, 127}));

  // 统一标量观测与第一定律总账
  Q_in = heatPort_h.Q_flow;
  Q_out = -heatPort_c.Q_flow;
  P_ind_tot = gas.P_ind_tot;
  Q_loss_mg = crank.Q_loss_mg;
  Q_amb = crank.Q_amb;
  eta_th = P_ind_tot / max(Q_in, 1.0);
  eta_net = P_elec / max(Q_in, 1.0);
  p_max_inst = gas.p_max_inst;
  rpm = crank.rpm;
  dE_tot_dt = gas.dE_gas_dt + gas.dE_mat_dt + crank.dE_rot_dt;
  Q_balance_err = Q_in - P_elec - Q_out - Q_amb - dE_tot_dt;

  annotation(
    __MWORKS(version = "26.6.0"),
    defaultComponentName = "engine",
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
          extent = {{-72, 74}, {72, 42}},
          lineColor = {210, 70, 35},
          fillColor = {235, 110, 70},
          fillPattern = FillPattern.Solid,
          radius = 4),
        Rectangle(
          extent = {{-72, 34}, {72, 2}},
          lineColor = {110, 80, 150},
          fillColor = {170, 145, 205},
          fillPattern = FillPattern.Cross,
          radius = 4),
        Rectangle(
          extent = {{-72, -6}, {72, -38}},
          lineColor = {30, 110, 180},
          fillColor = {90, 165, 225},
          fillPattern = FillPattern.Solid,
          radius = 4),
        Line(points = {{-54, -64}, {54, -64}}, color = {74, 85, 97}, thickness = 4.0),
        Ellipse(
          origin = {-36, -64},
          extent = {{-12, -12}, {12, 12}},
          lineColor = {74, 85, 97},
          fillColor = {225, 232, 240},
          fillPattern = FillPattern.Solid),
        Ellipse(
          origin = {0, -64},
          extent = {{-12, -12}, {12, 12}},
          lineColor = {74, 85, 97},
          fillColor = {225, 232, 240},
          fillPattern = FillPattern.Solid),
        Ellipse(
          origin = {36, -64},
          extent = {{-12, -12}, {12, 12}},
          lineColor = {74, 85, 97},
          fillColor = {225, 232, 240},
          fillPattern = FillPattern.Solid),
        Text(
          origin = {0, 58},
          extent = {{-66, 12}, {66, -12}},
          lineColor = {255, 255, 255},
          textString = "Stirling 1D v2"),
        Text(
          origin = {0, -22},
          extent = {{-66, 12}, {66, -12}},
          lineColor = {255, 255, 255},
          textString = "30Hz / %n_groups grp")}),
    Diagram(coordinateSystem(extent = {{-120, -120}, {130, 120}}, grid = {2, 2})),
    Documentation(info = "<html>
<h4>功能说明</h4>
<p>基于守恒多节点气体动力学模块（<code>DA_Gas_Dynamic_v2</code>）与一维解析曲柄滑块发电模块（<code>CrankMechanism1D</code>）
组装而成的全阶逐转斯特林整机，继承统一动力转换接口 <code>PartialPowerConversion</code>，瞬时与周期平均第一定律严格闭合。</p>
</html>"));
end DA_Engine_v2;
