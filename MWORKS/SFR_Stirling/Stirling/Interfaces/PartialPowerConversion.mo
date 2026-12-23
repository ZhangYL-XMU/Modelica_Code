within SFR_Stirling.Stirling.Interfaces;
partial model PartialPowerConversion "动力转换标准接口"
  import SI = Modelica.Units.SI;

  parameter Integer n_groups(min = 1) = 40 "并联等效四缸热机组数 [-]"
    annotation(Dialog(tab = "规模与效率", group = "机组装机"));
  parameter Real eta_mg(min = 0.05, max = 1.0) = 0.7463 "机械与发电综合效率 [-]"
    annotation(Dialog(tab = "规模与效率", group = "机发损耗"));
  parameter Real frac_loss_to_water(min = 0.0, max = 1.0) = 1.0 "机发损耗热排入冷却水份额 [-]"
    annotation(Dialog(tab = "规模与效率", group = "机发损耗"));
  parameter SI.AngularVelocity omega_nom(min = 1.0) = 2.0 * Modelica.Constants.pi * 30.0
    "额定轴角速度 [rad/s]"
    annotation(Dialog(tab = "运行工况", group = "转速"));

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

  Modelica.Blocks.Interfaces.RealOutput P_elec
    "总净电功率 [W]"
    annotation(Placement(
      transformation(origin = {110, 60}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, 60}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Interfaces.RealOutput Q_in
    "总吸热功率 [W]"
    annotation(Placement(
      transformation(origin = {110, 20}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, 20}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Interfaces.RealOutput Q_out
    "总排向冷却水热功率 [W]"
    annotation(Placement(
      transformation(origin = {110, -20}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, -20}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Interfaces.RealOutput omega_out
    "轴角速度 [rad/s]"
    annotation(Placement(
      transformation(origin = {110, -60}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {110, -60}, extent = {{-10, -10}, {10, 10}})));

  SI.Power P_ind_tot "总指示功率 [W]";
  SI.HeatFlowRate Q_loss_mg "机发总损耗热功率 [W]";
  SI.HeatFlowRate Q_amb "散失至环境热功率 [W]";
  Real eta_th "循环热力指示效率 [-]";
  Real eta_net "整机净电效率 [-]";
  SI.Power Q_balance_err "瞬时第一定律能量守恒残差 [W]";

  annotation(
    __MWORKS(version = "26.6.0"),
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
        Text(
          origin = {-105, 118},
          extent = {{-90, 14}, {90, -14}},
          lineColor = {44, 62, 80},
          textString = "%name")}),
    Diagram(coordinateSystem(extent = {{-100, -100}, {100, 100}}, grid = {2, 2})),
    Documentation(info = "<html>
<h4>功能说明</h4>
<p>动力转换子系统统一抽象基类，定义了加热器内壁热口（<code>heatPort_h</code>）、冷却器内壁热口（<code>heatPort_c</code>）
以及净电功率、总吸热、总排热与轴角速度标准输出接口，支持逐转物理热机与周期平均快算热机一键替换。</p>
</html>"));
end PartialPowerConversion;
