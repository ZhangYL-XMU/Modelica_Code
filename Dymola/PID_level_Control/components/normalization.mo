model normalization
  Tank_with_levelout tank_with_levelout(height=16,crossArea=50/16,redeclare package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater,nPorts=1,use_portsData=false,level_start=5) 
    annotation (Placement(transformation(origin={42,4}, 
extent={{-20,-20},{20,20}})));
  pid_control1 pid_control1_1(Kp=300,Ti=10,Td=10) 
    annotation (Placement(transformation(origin={-40,38}, 
extent={{10,-10},{-10,10}})));
  Modelica.Fluid.Sources.MassFlowSource_T boundary(use_m_flow_in=true,redeclare package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater,nPorts=1) 
    annotation (Placement(transformation(origin={-60,-44}, 
extent={{-10,-10},{10,10}})));
  Modelica.Blocks.Sources.Constant const(k=8) 
    annotation (Placement(transformation(origin={-60,70}, 
extent={{-10,-10},{10,10}})));
  Modelica.Fluid.Pipes.StaticPipe pipe(length=10,diameter=0.3,redeclare package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater) 
    annotation (Placement(transformation(origin={-8,-44}, 
extent={{-10,-10},{10,10}})));
equation
  connect(boundary.ports[1], pipe.port_a) 
  annotation(Line(origin={-35,-44}, 
points={{-15,0},{17,0}}, 
color={0,127,255}));
  connect(pipe.port_b, tank_with_levelout.ports[1]) 
  annotation(Line(origin={21,-30}, 
points={{-19,-14},{21,-14},{21,14}}, 
color={0,127,255}));
  connect(pid_control1_1.y, boundary.m_flow_in) 
  annotation(Line(origin={-70,1}, 
points={{19,37},{-20,37},{-20,-37},{0,-37}}, 
color={0,0,127}),__MWORKS(BlockSystem(NamedSignal)));
  connect(const.y, pid_control1_1.u_s) 
  annotation(Line(origin={-29,54}, 
  points={{-20,16},{19,16},{19,-16},{1,-16}}, 
  color={0,0,127}));
  connect(tank_with_levelout.Tank_level, pid_control1_1.u_m) 
  annotation(Line(origin={-17,16}, 
points={{22.6,-10},{-23,-10},{-23,10}}, 
color={0,0,127}),__MWORKS(BlockSystem(NamedSignal)));
  end normalization;