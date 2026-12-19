within SFR_Stirling.Fluid.Pipes.BaseClasses.HeatTransfer;
model core_Cell
  "体心堆芯棒束子通道传热模型（Westinghouse 关联式，采用平滑 Re 防零流 Pe^0.8 导数奇异）"
  import SI = Modelica.Units.SI;
  extends PartialCellHeatTransfer;

  parameter SI.Length Pitch(min = 1e-6) = 0.0074 "棒间中心距 P [m]"
    annotation(Dialog(tab = "棒束几何"));
  parameter SI.Length D_rod(min = 1e-6) = 0.006 "棒径 D [m]"
    annotation(Dialog(tab = "棒束几何"));

  SI.PecletNumber[Nw] Pe "佩克莱数 [-]";

equation
  for i in 1:Nw loop
    Pe[i] = Re[i] * Pr[i];
    Nu[i] = 4.0 + 0.33 * (Pitch / D_rod) ^ 3.8 * (Pe[i] / 100.0) ^ 0.8 + 0.16 * (Pitch / D_rod) ^ 5.0;
  end for;

  annotation(__MWORKS(version="26.1.3"));
end core_Cell;
