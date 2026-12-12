model Tank_with_levelout
  extends Modelica.Fluid.Vessels.OpenTank;
Modelica.Blocks.Interfaces.RealOutput Tank_level 
    annotation (Placement(transformation(origin={-182,10}, 
extent={{10,-10},{-10,10}})));

equation
   Tank_level=level;

end Tank_with_levelout;