within SFR_Stirling.Stirling.Mechanical;
model CrankMechanism1D "一维解析曲柄滑块机构"
  import SI = Modelica.Units.SI;

  // ================= 机构与规模参数 =================
  parameter SI.Length S(min = 1.0e-4) = 0.05 "活塞行程 [m]"
    annotation(Dialog(tab = "机构参数", group = "曲柄连杆"));
  parameter SI.Length L_rod(min = 1.0e-3) = 0.20 "连杆长度 [m]"
    annotation(Dialog(tab = "机构参数", group = "曲柄连杆"));
  parameter SI.Angle theta_start = 0.0 "初始曲柄转角 [rad]"
    annotation(Dialog(tab = "机构参数", group = "初始状态"));
  parameter SI.Inertia J_eq(min = 1.0e-4) = 2.0 "单组等效曲轴飞轮转动惯量 [kg.m2]"
    annotation(Dialog(tab = "机构参数", group = "惯量"));
  parameter Integer n_groups(min = 1) = 40 "并联等效四缸热机组数 [-]"
    annotation(Dialog(tab = "负载与效率", group = "规模"));

  // ================= 调速与发电负载参数 =================
  parameter Integer loadMode(min = 1, max = 3) = 1
    "负载模式（1=同步发电恒速PI调速，2=被动粘性阻尼，3=恒定给定转速）"
    annotation(Dialog(tab = "负载与效率", group = "负载模式"));
  parameter SI.AngularVelocity omega_nom(min = 1.0) = 2.0 * Modelica.Constants.pi * 30.0
    "额定轴角速度 [rad/s]"
    annotation(Dialog(tab = "负载与效率", group = "转速与调速"));
  parameter SI.Torque tau_load_start = 1777.0 "同步调速积分器初始负载转矩猜测值（单组）[N.m]"
    annotation(Dialog(tab = "负载与效率", group = "转速与调速"));
  parameter Real K_sync_p(min = 0.0) = 800.0 "同步调速比例刚度（单组）[N.m.s/rad]"
    annotation(Dialog(tab = "负载与效率", group = "转速与调速"));
  parameter Real K_sync_i(min = 0.0) = 4000.0 "同步调速积分增益（单组）[N.m/rad]"
    annotation(Dialog(tab = "负载与效率", group = "转速与调速"));
  parameter SI.RotationalDampingConstant d_load(min = 0.0) = 10.0 "被动阻尼模式负载系数（单组）[N.m.s/rad]"
    annotation(Dialog(tab = "负载与效率", group = "转速与调速"));
  parameter Boolean useOmegaInput = false "是否启用外部转速指令输入端"
    annotation(Dialog(tab = "负载与效率", group = "外部控制"));

  parameter Real eta_mg(min = 0.05, max = 1.0) = 0.7463 "机械与发电综合效率 [-]"
    annotation(Dialog(tab = "负载与效率", group = "损耗拆分"));
  parameter Real frac_loss_to_water(min = 0.0, max = 1.0) = 1.0 "机发损耗热排入冷却水份额 [-]"
    annotation(Dialog(tab = "负载与效率", group = "损耗拆分"));

  protected
    final parameter SI.Length r = 0.5 * S "曲柄半径 [m]";
  public

  // ================= 端口 =================
  Modelica.Blocks.Interfaces.RealInput f_gas[4] "四缸活塞净气体力（沿位移正方向）[N]"
    annotation(Placement(
      transformation(origin = {-110, 45}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {-110, 45}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Interfaces.RealInput omega_in if useOmegaInput "外部转速指令 [rad/s]"
    annotation(Placement(
      transformation(origin = {-110, -45}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {-110, -45}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Interfaces.RealOutput s[4] "四缸活塞位移（居中坐标系）[m]"
    annotation(Placement(
      transformation(origin = {110, 60}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, 60}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Interfaces.RealOutput v[4] "四缸活塞速度 [m/s]"
    annotation(Placement(
      transformation(origin = {110, 20}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, 20}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Interfaces.RealOutput P_elec "全部机组净电功率 [W]"
    annotation(Placement(
      transformation(origin = {110, -20}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, -20}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Interfaces.RealOutput Q_loss_to_water "全部机组排入冷却水的机发损耗热 [W]"
    annotation(Placement(
      transformation(origin = {110, -60}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, -60}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Interfaces.RealOutput omega_out "轴角速度 [rad/s]"
    annotation(Placement(
      transformation(origin = {0, -110}, extent = {{-10, -10}, {10, 10}}, rotation = -90),
      iconTransformation(origin = {0, -110}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));

  // ================= 内部状态与诊断量 =================
  SI.Angle theta(start = theta_start, fixed = true) "主曲柄转角 [rad]";
  SI.AngularVelocity omega(start = omega_nom, fixed = (loadMode <> 3)) "轴角速度 [rad/s]";
  SI.AngularVelocity omega_target "目标转速 [rad/s]";
  SI.Torque tau_sync_int(start = tau_load_start, fixed = true) "同步调速积分转矩（单组）[N.m]";
  SI.Angle phi[4] "四缸瞬时曲柄相位角 [rad]";
  Real ds_dtheta[4] "活塞位移对曲柄转角精确导数 [m/rad]";
  SI.Torque tau_gas "单组气体虚功驱动转矩 [N.m]";
  SI.Torque tau_load "单组电磁或阻尼负载转矩 [N.m]";
  SI.Power P_ind_single "单组机械侧指示功率 [W]";
  SI.Power P_ind_tot "全部机组指示功率 [W]";
  SI.Power P_shaft_tot "全部机组轴输出机械功率 [W]";
  SI.HeatFlowRate Q_loss_mg "全部机组机发总损耗热 [W]";
  SI.HeatFlowRate Q_amb "全部机组散失环境热功率 [W]";
  SI.Power dE_rot_dt "全部机组飞轮转动动能变化率 [W]";
  Real rpm "轴转速 [r/min]";

  protected
    Modelica.Blocks.Interfaces.RealInput omega_in_internal "内部转速指令信号";
    Real sq_term[4] "连杆根号几何项 [m]";
  public

equation
  assert(L_rod > r, "CrankMechanism1D: 连杆长度 L_rod 必须严格大于曲柄半径 S/2");

  if useOmegaInput then
    connect(omega_in, omega_in_internal);
  else
    omega_in_internal = omega_nom;
  end if;
  omega_target = omega_in_internal;

  der(theta) = omega;

  for i in 1:4 loop
    phi[i] = theta + ((i - 1) * 1.0) * 0.5 * Modelica.Constants.pi;
    sq_term[i] = sqrt(L_rod ^ 2 - (r * sin(phi[i])) ^ 2);
    s[i] = r * cos(phi[i]) + sq_term[i] - L_rod;
    ds_dtheta[i] = -r * sin(phi[i]) - (r ^ 2 * sin(phi[i]) * cos(phi[i])) / sq_term[i];
    v[i] = ds_dtheta[i] * omega;
  end for;

  tau_gas = sum(f_gas .* ds_dtheta);

  if loadMode == 1 then
    der(tau_sync_int) = K_sync_i * (omega - omega_target);
    tau_load = K_sync_p * (omega - omega_target) + tau_sync_int;
    J_eq * der(omega) = tau_gas - tau_load;
    dE_rot_dt = (n_groups * 1.0) * J_eq * omega * der(omega);
  elseif loadMode == 2 then
    der(tau_sync_int) = 0.0;
    tau_load = d_load * omega;
    J_eq * der(omega) = tau_gas - tau_load;
    dE_rot_dt = (n_groups * 1.0) * J_eq * omega * der(omega);
  else
    omega = omega_target;
    der(tau_sync_int) = 0.0;
    tau_load = tau_gas;
    dE_rot_dt = 0.0;
  end if;

  P_ind_single = tau_gas * omega;
  P_ind_tot = (n_groups * 1.0) * P_ind_single;
  P_shaft_tot = (n_groups * 1.0) * (tau_load * omega);
  Q_loss_mg = (1.0 - eta_mg) * abs(P_shaft_tot);
  P_elec = P_shaft_tot - Q_loss_mg;
  Q_loss_to_water = frac_loss_to_water * Q_loss_mg;
  Q_amb = (1.0 - frac_loss_to_water) * Q_loss_mg;
  omega_out = omega;
  rpm = omega * 30.0 / Modelica.Constants.pi;

  annotation(
    __MWORKS(version = "26.6.0"),
    defaultComponentName = "crank",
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
        Ellipse(
          origin = {-18, -12},
          extent = {{-36, -36}, {36, 36}},
          lineColor = {50, 70, 95},
          fillColor = {225, 232, 240},
          fillPattern = FillPattern.Solid,
          lineThickness = 2.0),
        Line(points = {{-18, -12}, {6, 16}}, color = {50, 70, 95}, thickness = 3.0),
        Line(points = {{6, 16}, {54, 16}}, color = {30, 110, 180}, thickness = 2.5),
        Rectangle(
          extent = {{46, 36}, {74, -4}},
          lineColor = {50, 70, 95},
          fillColor = {170, 185, 200},
          fillPattern = FillPattern.Solid,
          radius = 3),
        Text(
          origin = {0, 68},
          extent = {{-80, 14}, {80, -14}},
          lineColor = {44, 62, 80},
          textString = "1D Crank + Gen"),
        Text(
          origin = {0, -72},
          extent = {{-80, 14}, {80, -14}},
          lineColor = {44, 62, 80},
          textString = "eta_mg=%eta_mg"),
        Text(
          origin = {0, 118},
          extent = {{-120, 14}, {120, -14}},
          lineColor = {44, 62, 80},
          textString = "%name")}),
    Diagram(coordinateSystem(extent = {{-100, -100}, {100, 100}}, grid = {2, 2})),
    Documentation(info = "<html>
<h4>功能说明</h4>
<p>四缸双作用一维解析曲柄滑块机构与同步发电负载模型：严格满足虚功恒等式
<code>tau_gas * omega = sum(f_gas .* v)</code>，支持同步并网恒速 PI 调速（<code>loadMode=1</code>，计入飞轮转动惯性）、
被动阻尼（<code>loadMode=2</code>，计入飞轮转动惯性）与理想恒速源（<code>loadMode=3</code>，强制 <code>omega=omega_target</code>，
仅用于固定转速基准扫点）三种负载模式；机发损耗热按 <code>(1 - eta_mg) * abs(P_shaft_tot)</code> 恒非负计算且
<code>P_elec + Q_loss_mg = P_shaft_tot</code> 严格保第一定律闭合。</p>
</html>"));
end CrankMechanism1D;
