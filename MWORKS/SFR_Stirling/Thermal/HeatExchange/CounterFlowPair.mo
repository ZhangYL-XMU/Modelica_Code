within SFR_Stirling.Thermal.HeatExchange;
model CounterFlowPair
  "逆流配对器（交换两侧温度与热流向量顺序）"
  parameter Integer n=0 "连接的元件数";
  parameter Boolean counterCurrent=false "逆流时交换温度与热流向量顺序";
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port_a[n] "壁面侧热端口（索引按轴向位置；counterCurrent=true 时相对 port_b 反向）" annotation(Placement(transformation(extent={{-110,-10},{-90,10}})));
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b port_b[n] "管侧 pipe 壁热端口（索引按管侧流向）" annotation(Placement(transformation(extent={{90,-10},{110,10}})));
equation
  if not counterCurrent then
    for i in 1:n loop
      port_a[i].Q_flow + port_b[i].Q_flow = 0;
      port_a[i].T = port_b[i].T;
    end for;
  else
    for i in 1:n loop
      port_a[n - (i - 1)].Q_flow + port_b[i].Q_flow = 0;
      port_a[n - (i - 1)].T = port_b[i].T;
    end for;
  end if;
  annotation (defaultComponentName="counterFlow",
    Icon(coordinateSystem(preserveAspectRatio=false, extent={{-100,-100},{100,100}}), graphics={Rectangle(extent={{-100,60},{100,-60}}, lineColor={191,0,0}, fillColor={255,255,255}, fillPattern=FillPattern.Solid)}));
end CounterFlowPair;