within SFR_Stirling.Fluid.Pipes.BaseClasses.HeatTransfer;
model circle_Cell
  "体心圆管液态金属传热模型（Lyon 关联式，与原 circle.mo 方程 100% 一致）"
  import SI = Modelica.Units.SI;
  extends PartialCellHeatTransfer;

equation
  for i in 1:Nw loop
    Nu[i] = 5.5 + 0.025 * (Re[i] * Pr[i]) ^ 0.8;
  end for;

  annotation(__MWORKS(version="26.1.3"));
end circle_Cell;
