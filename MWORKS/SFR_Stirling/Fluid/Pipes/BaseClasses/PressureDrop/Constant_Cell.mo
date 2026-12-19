within SFR_Stirling.Fluid.Pipes.BaseClasses.PressureDrop;
model Constant_Cell
  "体心常摩擦系数压降模型（f_const=0 时仅保留重力静压）"
  extends PartialCellPressureDrop;

  parameter Real f_const(min = 0.0) = 0.02 "常达西摩擦系数 [-]"
    annotation(Dialog(group = "流阻模型"));

equation
  for i in 1:Nw loop
    f_W[i] = f_const;
  end for;

  annotation(__MWORKS(version="26.1.3"));
end Constant_Cell;
