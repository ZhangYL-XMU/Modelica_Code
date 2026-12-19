within SFR_Stirling.Fluid.Pipes.BaseClasses.PressureDrop;
model Detail_Cell
  "体心详细压降模型（默认采用 C1 平滑 WeishachSmooth，可切换原 Weishach）"
  import SFR_Stirling.Fluid.Utilities.PressureDrop;
  extends PartialCellPressureDrop;

equation
  for i in 1:Nw loop
    f_W[i] = if useSmoothWeishach then
               PressureDrop.WeishachSmooth(Re[i], roughness / Dhyd[i])
             else
               PressureDrop.Weishach(Re[i], roughness / Dhyd[i]);
  end for;

  annotation(__MWORKS(version="26.1.3"));
end Detail_Cell;
