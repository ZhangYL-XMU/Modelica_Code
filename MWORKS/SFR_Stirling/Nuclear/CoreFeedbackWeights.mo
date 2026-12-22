within SFR_Stirling.Nuclear;
model CoreFeedbackWeights
  "堆芯反馈加权"

  parameter Integer n(min = 1) = 4
    "输入通道数 [-]"
    annotation(Dialog(group = "权重参数"));
  parameter Real w[n] =
    {if n == 4 then
       (if k == 1 then 0.2237 elseif k == 2 then 0.3439 elseif k == 3 then 0.2221 else 0.2103)
     else
       1.0 / (n * 1.0)
     for k in 1:n}
    "各通道归一化反应性反馈价值权重（所有元素之和必须等于 1）[-]"
    annotation(Dialog(group = "权重参数"));

  Modelica.Blocks.Interfaces.RealInput u[n]
    "各发热通道温度信号输入矢量"
    annotation(Placement(
      transformation(origin = {-110, 0}, extent = {{-15, -15}, {15, 15}}),
      iconTransformation(origin = {-110, 0}, extent = {{-15, -15}, {15, 15}})));

  Modelica.Blocks.Interfaces.RealOutput y
    "价值加权合成有效温度标量输出"
    annotation(Placement(
      transformation(origin = {110, 0}, extent = {{-15, -15}, {15, 15}}),
      iconTransformation(origin = {110, 0}, extent = {{-15, -15}, {15, 15}})));

equation
  assert(abs(sum(w) - 1.0) < 1e-5,
    "CoreFeedbackWeights: 权重向量 w 所有元素之和必须等于 1",
    level = AssertionLevel.error);

  y = sum(w[i] * u[i] for i in 1:n);

  annotation(
    __MWORKS(version = "26.6.0"),
    defaultComponentName = "feedbackWeights",
    Diagram(coordinateSystem(preserveAspectRatio = false, extent = {{-100, -100}, {100, 100}})),
    Icon(
      coordinateSystem(preserveAspectRatio = false, extent = {{-100, -100}, {100, 100}}),
      graphics = {
        Rectangle(
          extent = {{-90, 80}, {90, -80}},
          lineColor = {0, 60, 140},
          lineThickness = 0.75,
          fillColor = {245, 250, 255},
          fillPattern = FillPattern.Solid),
        Text(
          extent = {{-80, 45}, {80, -15}},
          lineColor = {0, 60, 140},
          textString = "Sum(w*u)"),
        Text(
          extent = {{-80, -30}, {80, -68}},
          lineColor = {0, 0, 128},
          textString = "%name")}),
    Documentation(info = "<html>
<h4>模型功能</h4>
<p>标准多通道价值加权合成模块，计算 <code>y = sum(w[i] * u[i])</code>，用于在系统模型中通过显式信号连线合成堆芯有效燃料温度与冷却剂温度，
替代非规范跨组件表达式读取。</p>
</html>"));
end CoreFeedbackWeights;
