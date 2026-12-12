model Stimulate1
  components.Tank_with_levelout tank_with_levelout(nPorts=2, height=16, crossArea=50 / 16, level_start=4, redeclare package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater,use_portsData=true,portsData={vesselPortsData,vesselPortsData1}) 
    annotation (Placement(transformation(origin={30,28}, 
extent={{-20,-20},{20,20}})));
  Modelica.Fluid.Pipes.StaticPipe pipe(length=10,diameter=0.3,redeclare package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater,height_ab=-10) 
    annotation (Placement(transformation(origin={-22,-10}, 
extent={{-10,-10},{10,10}})));
  Modelica.Fluid.Pipes.StaticPipe pipe1(length=10,diameter=0.3,redeclare package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater) 
    annotation (Placement(transformation(origin={46,-38}, 
extent={{-10,-10},{10,10}})));
  Modelica.Fluid.Sources.Boundary_pT boundary(nPorts=1,redeclare package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater) 
    annotation (Placement(transformation(origin={-78,-10}, 
extent={{-10,-10},{10,10}})));
  Modelica.Blocks.Sources.Constant const(k=8) 
    annotation (Placement(transformation(origin={76,88}, 
extent={{10,-10},{-10,10}})));
  Modelica.Fluid.Valves.ValveIncompressible valveIncompressible(redeclare package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater,m_flow_nominal=200,dp_nominal=10000) 
    annotation (Placement(transformation(origin = {-50, -10}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Fluid.Sensors.MassFlowRate massFlowRate(redeclare package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater) 
    annotation (Placement(transformation(origin={6,-10}, 
extent={{-10,-10},{10,10}})));
  Modelica.Fluid.Valves.ValveIncompressible valveIncompressible1(m_flow_nominal=50,redeclare package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater,dp_nominal=10000) 
    annotation (Placement(transformation(origin={114,-38}, 
extent={{-10,-10},{10,10}})));
  Modelica.Fluid.Sensors.MassFlowRate massFlowRate1(redeclare package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater) 
    annotation (Placement(transformation(origin={76,-38}, 
extent={{-10,-10},{10,10}})));
  Modelica.Blocks.Sources.Constant const1(k=1) 
    annotation (Placement(transformation(origin={114,18}, 
extent={{10,-10},{-10,10}})));
  Modelica.Fluid.Sources.Boundary_pT boundary1(nPorts=1,redeclare package Medium = Modelica.Media.Water.ConstantPropertyLiquidWater) 
    annotation (Placement(transformation(origin={178,-38}, 
extent={{10,-10},{-10,10}})));
  Modelica.Blocks.Continuous.LimPID PID(yMin=0) 
    annotation (Placement(transformation(origin={20,88}, 
extent={{10,-10},{-10,10}})));
  Modelica.Fluid.Vessels.BaseClasses.VesselPortsData vesselPortsData(diameter=0.5,height=16) 
    annotation (Placement(transformation(origin={-158.73,78.5924}, 
extent={{-15.4634,-15.4634},{15.4634,15.4634}})));
  Modelica.Fluid.Vessels.BaseClasses.VesselPortsData vesselPortsData1(diameter=0.5) 
    annotation (Placement(transformation(origin={-150.146,32.9431}, 
extent={{-17.0569,-17.0569},{17.0569,17.0569}})));
  annotation(Diagram(coordinateSystem(extent={{-100,-100},{100,100}}, 
grid={2,2})));
equation
  connect(boundary.ports[1], valveIncompressible.port_a) 
  annotation(Line(origin={-64,-10}, 
  points={{-4,0},{4,0}}, 
  color={0,127,255}));
  connect(valveIncompressible.port_b, pipe.port_a) 
  annotation(Line(origin={-36,-10}, 
  points={{-4,0},{4,0}}, 
  color={0,127,255}));
  connect(pipe.port_b, massFlowRate.port_a) 
  annotation(Line(origin={-3,-7}, 
points={{-9,-3},{-1,-3}}, 
color={0,127,255}));
  connect(pipe1.port_b, massFlowRate1.port_a) 
  annotation(Line(origin={61,-38}, 
  points={{-5,0},{5,0}}, 
  color={0,127,255}));
  connect(massFlowRate1.port_b, valveIncompressible1.port_a) 
  annotation(Line(origin={111,-38}, 
points={{-25,0},{-7,0}}, 
color={0,127,255}));
  connect(const1.y, valveIncompressible1.opening) 
  annotation(Line(origin={107,-1}, 
points={{-4,19},{-4,-29},{7,-29}}, 
color={0,0,127}),__MWORKS(BlockSystem(NamedSignal)));
  connect(valveIncompressible1.port_b, boundary1.ports[1]) 
  annotation(Line(origin={146,-39}, 
points={{-22,1},{22,1}}, 
color={0,127,255}));
  connect(const.y, PID.u_s) 
  annotation(Line(origin={49,88}, 
points={{16,0},{-17,0}}, 
color={0,0,127}),__MWORKS(BlockSystem(NamedSignal)));
  connect(PID.u_m, tank_with_levelout.Tank_level) 
  annotation(Line(origin={-5,53}, 
  points={{25,23},{25,7},{-25,7},{-25,-23},{-1.4,-23}}, 
  color={0,0,127}));
  connect(PID.y, valveIncompressible.opening) 
  annotation(Line(origin={-20,43}, 
  points={{29,45},{-30,45},{-30,-45}}, 
  color={0,0,127}));
  connect(massFlowRate.port_b, tank_with_levelout.ports[1]) 
  annotation(Line(origin={23,-1}, 
  points={{-7,-9},{5.28986,-9},{5.28986,9},{7,9}}, 
  color={0,127,255}));
  connect(tank_with_levelout.ports[2], pipe1.port_a) 
  annotation(Line(origin={33,-15}, 
  points={{-3,23},{-3,-15.6087},{3,-15.6087},{3,-23}}, 
  color={0,127,255}));
  end Stimulate1;