within SFR_Stirling.Fluid.Pipes.BaseClasses.HeatTransfer;
model Mikityuk_Cell
  "Mikityuk棒束传热"
  import SI = Modelica.Units.SI;
  extends PartialCellHeatTransfer;

  parameter SI.Length Pitch(min = 1e-6) = 0.00695 "棒间中心距 P [m]"
    annotation(Dialog(tab = "棒束几何"));
  parameter SI.Length D_rod(min = 1e-6) = 0.006 "燃料棒包壳外径 D [m]"
    annotation(Dialog(tab = "棒束几何"));

  final parameter Real x_PD = Pitch / D_rod "棒束节径比 P/D [-]";
  final parameter Real geom_factor = 0.047 * (1.0 - exp(-3.8 * (x_PD - 1.0))) "棒束几何系数 [-]";

  SI.PecletNumber[Nw] Pe "体心佩克莱数 [-]";

equation
  assert(
    x_PD >= 1.1 and x_PD <= 1.95,
    "Mikityuk_Cell: 棒束节径比 P/D 超出推荐适用区间 [1.1, 1.95]",
    level = AssertionLevel.warning);

  for i in 1:Nw loop
    Pe[i] = Re[i] * Pr[i];
    Nu[i] = geom_factor * (Pe[i] ^ 0.77 + 250.0);
  end for;

  annotation(__MWORKS(version = "26.6.0"));
end Mikityuk_Cell;
