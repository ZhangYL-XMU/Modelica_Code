model pid_control1
  Modelica.Blocks.Interfaces.RealInput u_s 
    annotation (Placement(transformation(origin={-120,0},extent={{-20,-20},{20,20}})));
  Modelica.Blocks.Interfaces.RealOutput y 
    annotation (Placement(transformation(origin={110,0}, extent={{-10,-10},{10,10}})));
  Modelica.Blocks.Interfaces.RealInput u_m 
    annotation (Placement(transformation(origin={0,-120}, extent={{-20,-20},{20,20}}, rotation=90)));
  parameter Real Kp;
  parameter Real Ti(unit="s");
  parameter Real Td(unit="s");
  Real error;
  Real a;
  Real b;
equation
  error=u_s-u_m;
  der(a)=error/Ti;
  b=Td*der(error);
  y=Kp*(error+a+b);

end pid_control1;