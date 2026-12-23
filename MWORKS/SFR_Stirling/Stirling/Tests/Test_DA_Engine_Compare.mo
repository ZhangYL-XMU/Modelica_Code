within SFR_Stirling.Stirling.Tests;
model Test_DA_Engine_Compare "全阶与均化整机对标"
  import SI = Modelica.Units.SI;

  parameter SI.Temperature T_wh_set = 713.15 "加热器内壁设定温度 [K]"
    annotation(Dialog(group = "边界条件"));
  parameter SI.Temperature T_wc_set = 323.15 "冷却器内壁设定温度 [K]"
    annotation(Dialog(group = "边界条件"));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotWall_v2(T = T_wh_set)
    "全阶模型恒温热壁"
    annotation(Placement(transformation(origin = {-56, 80}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldWall_v2(T = T_wc_set)
    "全阶模型恒温冷壁"
    annotation(Placement(transformation(origin = {-56, -80}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  SFR_Stirling.Stirling.StirlingEngine.DA_Engine_v2 engine_v2(
    T_wh_start = T_wh_set,
    T_wc_start = T_wc_set)
    "全阶守恒逐转斯特林整机"
    annotation(Placement(transformation(origin = {-56, 0}, extent = {{-24, -24}, {24, 24}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotWall_avg(T = T_wh_set)
    "均化模型恒温热壁"
    annotation(Placement(transformation(origin = {56, 80}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldWall_avg(T = T_wc_set)
    "均化模型恒温冷壁"
    annotation(Placement(transformation(origin = {56, -80}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));

  SFR_Stirling.Stirling.StirlingEngine.DA_Engine_Avg engine_avg(
    T_wh_start = T_wh_set,
    T_wc_start = T_wc_set)
    "周期平均快算斯特林整机"
    annotation(Placement(transformation(origin = {56, 0}, extent = {{-24, -24}, {24, 24}})));

  SI.Energy E_in_v2(start = 0.0, fixed = true) "全阶累计吸热 [J]";
  SI.Energy E_out_v2(start = 0.0, fixed = true) "全阶累计排热 [J]";
  SI.Energy E_elec_v2(start = 0.0, fixed = true) "全阶累计发电 [J]";
  SI.Energy E_ind_v2(start = 0.0, fixed = true) "全阶累计指示功 [J]";

equation
  connect(hotWall_v2.port, engine_v2.heatPort_h)
    annotation(Line(points = {{-56, 70}, {-56, 24}}, color = {191, 0, 0}));
  connect(coldWall_v2.port, engine_v2.heatPort_c)
    annotation(Line(points = {{-56, -70}, {-56, -24}}, color = {191, 0, 0}));

  connect(hotWall_avg.port, engine_avg.heatPort_h)
    annotation(Line(points = {{56, 70}, {56, 24}}, color = {191, 0, 0}));
  connect(coldWall_avg.port, engine_avg.heatPort_c)
    annotation(Line(points = {{56, -70}, {56, -24}}, color = {191, 0, 0}));

  der(E_in_v2) = engine_v2.Q_in;
  der(E_out_v2) = engine_v2.Q_out;
  der(E_elec_v2) = engine_v2.P_elec;
  der(E_ind_v2) = engine_v2.P_ind_tot;

  annotation(
    __MWORKS(version = "26.6.0"),
    Diagram(coordinateSystem(extent = {{-120, -110}, {120, 110}}, grid = {2, 2})),
    experiment(
      Algorithm = Dassl,
      Interval = 0.002,
      StartTime = 0.0,
      StopTime = 12.0,
      Tolerance = 1.0e-5),
    Documentation(info = "<html>
<h4>功能说明</h4>
<p>在相同恒温热冷壁边界下并列对比全阶守恒整机（<code>DA_Engine_v2</code>）与周期平均快算整机（<code>DA_Engine_Avg</code>）
的吸热功率、指示功率、净电功率、排热功率及第一定律守恒精度。</p>
</html>"));
end Test_DA_Engine_Compare;
