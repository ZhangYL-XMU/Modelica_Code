within SFR_Stirling.Thermal.Wall;
model HeatPortManifold "多段热口汇流器"
  import SI = Modelica.Units.SI;

  parameter Integer n(min = 1) = 4 "并联热口段数"
    annotation(Dialog(group = "结构参数"));

  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port_a[n]
    "多段并联壁面热口"
    annotation(Placement(
      transformation(origin = {-100, 0}, extent = {{-10, -40}, {10, 40}}),
      iconTransformation(origin = {-100, 0}, extent = {{-10, -40}, {10, 40}})));

  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port_b
    "单口汇流热口"
    annotation(Placement(
      transformation(origin = {100, 0}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {100, 0}, extent = {{-10, -10}, {10, 10}})));

  SI.Temperature T "公共汇流壁温 [K]";
  SI.HeatFlowRate Q_flow_total "自多段端口汇流至单口的总热流量 [W]";

equation
  T = port_b.T;
  for i in 1:n loop
    port_a[i].T = port_b.T;
  end for;
  sum(port_a.Q_flow) + port_b.Q_flow = 0.0;
  Q_flow_total = sum(port_a.Q_flow);

  annotation(
    __MWORKS(version = "26.6.0"),
    defaultComponentName = "manifold",
    Icon(
      coordinateSystem(extent = {{-100, -100}, {100, 100}}, grid = {2, 2}),
      graphics = {
        Rectangle(
          extent = {{-70, 70}, {70, -70}},
          lineColor = {170, 50, 30},
          fillColor = {255, 245, 240},
          fillPattern = FillPattern.Solid,
          lineThickness = 1.0,
          radius = 8),
        Line(points = {{-90, 40}, {-35, 40}}, color = {191, 0, 0}, thickness = 2.0),
        Line(points = {{-90, 14}, {-35, 14}}, color = {191, 0, 0}, thickness = 2.0),
        Line(points = {{-90, -14}, {-35, -14}}, color = {191, 0, 0}, thickness = 2.0),
        Line(points = {{-90, -40}, {-35, -40}}, color = {191, 0, 0}, thickness = 2.0),
        Line(points = {{-35, 40}, {-35, -40}}, color = {191, 0, 0}, thickness = 3.0),
        Line(points = {{-35, 0}, {90, 0}}, color = {191, 0, 0}, thickness = 3.0),
        Text(
          origin = {0, -90},
          extent = {{-100, 14}, {100, -14}},
          lineColor = {44, 62, 80},
          textString = "%name")}),
    Diagram(coordinateSystem(extent = {{-100, -100}, {100, 100}}, grid = {2, 2})),
    Documentation(info = "<html>
<h4>功能说明</h4>
<p>将 <code>n</code> 个并联热端口（如分段圆柱壁面导热组件的内壁端口）以等温、绝对热流守恒的方式汇流至单个标量热端口。</p>
<ul>
<li>等温条件：<code>port_a[i].T = port_b.T</code>（<code>i = 1..n</code>）；</li>
<li>能量守恒：<code>sum(port_a.Q_flow) + port_b.Q_flow = 0</code>。</li>
</ul>
</html>"));
end HeatPortManifold;
