within SFR_Stirling.Stirling.Tests;
model Test_DA_Engine_v2 "守恒斯特林整机单测"
  import SI = Modelica.Units.SI;

  parameter SI.Temperature T_wh_set = 713.15 "加热器内壁设定温度 [K]"
    annotation(Dialog(group = "边界条件"));
  parameter SI.Temperature T_wc_set = 323.15 "冷却器内壁设定温度 [K]"
    annotation(Dialog(group = "边界条件"));
  parameter SI.Pressure P_m = 1.48e7 "平均充气压力 [Pa]"
    annotation(Dialog(group = "机组装机"));
  parameter Real eps_por = 0.50 "回热器丝网孔隙率 [-]"
    annotation(Dialog(group = "机组装机"));
  parameter Integer n_reg = 10 "回热器节点数 [-]"
    annotation(Dialog(group = "机组装机"));
  parameter Real U_h = 8.0e4 "单循环热侧换热导纳 [W/K]"
    annotation(Dialog(group = "机组装机"));
  parameter Real U_c = 4.0e5 "单循环冷侧换热导纳 [W/K]"
    annotation(Dialog(group = "机组装机"));
  parameter Real U_reg = 2.6e5 "单循环回热器总换热导纳 [W/K]"
    annotation(Dialog(group = "机组装机"));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotWall(T = T_wh_set)
    "恒温热壁边界"
    annotation(Placement(transformation(origin = {0, 80}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldWall(T = T_wc_set)
    "恒温冷壁边界"
    annotation(Placement(transformation(origin = {0, -80}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  SFR_Stirling.Stirling.StirlingEngine.DA_Engine_v2 engine(
    P_m = P_m,
    eps_por = eps_por,
    T_wh_start = T_wh_set,
    T_wc_start = T_wc_set,
    n_reg = n_reg,
    U_h = U_h,
    U_c = U_c,
    U_reg = U_reg)
    "待测守恒一维斯特林整机"
    annotation(Placement(transformation(origin = {0, 0}, extent = {{-28, -28}, {28, 28}})));

  // 单周期积分累计量（用于任意时段第一定律守恒核验）
  SI.Energy E_in_cum(start = 0.0, fixed = true) "累计吸热量 [J]";
  SI.Energy E_out_cum(start = 0.0, fixed = true) "累计排热量 [J]";
  SI.Energy E_elec_cum(start = 0.0, fixed = true) "累计发电量 [J]";
  SI.Energy E_ind_cum(start = 0.0, fixed = true) "累计指示功 [J]";
  SI.Energy E_amb_cum(start = 0.0, fixed = true) "累计环境散热 [J]";

equation
  connect(hotWall.port, engine.heatPort_h)
    annotation(Line(points = {{0, 70}, {0, 28}}, color = {191, 0, 0}));
  connect(coldWall.port, engine.heatPort_c)
    annotation(Line(points = {{0, -70}, {0, -28}}, color = {191, 0, 0}));

  der(E_in_cum) = engine.Q_in;
  der(E_out_cum) = engine.Q_out;
  der(E_elec_cum) = engine.P_elec;
  der(E_ind_cum) = engine.P_ind_tot;
  der(E_amb_cum) = engine.Q_amb;

  annotation(
    __MWORKS(version = "26.6.0"),
    Diagram(coordinateSystem(extent = {{-120, -110}, {120, 110}}, grid = {2, 2})),
    experiment(
      Algorithm = Dassl,
      Interval = 0.001,
      StartTime = 0.0,
      StopTime = 1.0,
      Tolerance = 1.0e-5),
    Documentation(info = "<html>
<h4>功能说明</h4>
<p>固定热冷壁温条件下测试 <code>DA_Engine_v2</code> 的稳态功率、效率、峰值压力、轴转速与第一定律守恒精度。</p>
</html>"));
end Test_DA_Engine_v2;
