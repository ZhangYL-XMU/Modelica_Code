within SFR_Stirling.Fluid.Pipes.BaseClasses.HeatTransfer;
partial model PartialCellHeatTransfer
  "体心控制体壁面传热抽象基类（接收 Nw 个体心 states，采用 C∞ 光滑 Re 防零流奇异，支持独立换热周长 P_heat 与加热长度 L_heat_cell）"
  import SI = Modelica.Units.SI;
  import Modelica.Constants;

  replaceable package Medium = Modelica.Media.Interfaces.PartialMedium
    annotation(choicesAllMatching = true);

  parameter Integer Nw(min = 1) = 1 "体心控制体数量";
  parameter Integer Nt(min = 1) = 1 "并联管数量";

  // 几何参数（支持独立有效换热周长与有效加热长度，默认向后兼容圆管）
  parameter SI.Length[Nw] L(each min = 1e-6) "单控制体长度 [m]";
  parameter SI.Length[Nw] Dhyd(each min = 1e-6) "单管道水力直径 [m]";
  parameter SI.Area[Nw] A(each min = 1e-12) "单管道横截面积 [m2]";
  parameter SI.Length[Nw] P_heat(each min = 0.0) = Constants.pi * Dhyd "单通道有效换热周长 [m]";
  parameter SI.Length[Nw] L_heat_cell(each min = 0.0) = L "单控制体有效加热长度 [m]";

  // 状态与流况输入
  input Medium.ThermodynamicState[Nw] states "体心热力学状态";
  input Real CF(min = 0.0) = 1.0 "换热能力修正系数 [-]";
  input Medium.MassFlowRate[Nw] m_flow "单管平均质量流量 [kg/s]";

  // 体心热力学与无量纲数
  Medium.Temperature[Nw] Tf "体心流体温度 [K]";
  SI.ReynoldsNumber[Nw] Re "单控制体平滑雷诺数 [-]";
  Medium.DynamicViscosity[Nw] mu "动力粘度 [Pa.s]";
  Medium.ThermalConductivity[Nw] k "热导率 [W/(m.K)]";
  Medium.SpecificHeatCapacity[Nw] cp "定压比热容 [J/(kg.K)]";
  SI.PrandtlNumber[Nw] Pr "普朗特数 [-]";
  SI.NusseltNumber[Nw] Nu "努塞尔数（由具体子模型给出关联式）[-]";

  // 传热系数与热导
  SI.CoefficientOfHeatTransfer[Nw] gamma "对流传热系数 [W/(m2.K)]";
  SI.ThermalConductance[Nw] UA_conv "单控制体对流总热导 CF*gamma*Nt*P_heat*L_heat_cell [W/K]";

  // 功率与壁温
  SI.HeatFlowRate[Nw] Q "壁面流入流体的热流量 [W]";
  SI.Temperature[Nw] Tw "壁面温度 [K]";

  Modelica.Fluid.Interfaces.HeatPorts_a[Nw] wall
    "壁面热流接口"
    annotation(Placement(transformation(extent = {{-40, 20}, {40, 40}}, rotation = 0)));

equation
  Q = wall.Q_flow;
  Tw = wall.T;

  for i in 1:Nw loop
    Tf[i] = Medium.temperature(states[i]);
    mu[i] = Medium.dynamicViscosity(states[i]);
    k[i] = Medium.thermalConductivity(states[i]);
    cp[i] = Medium.specificHeatCapacityCp(states[i]);
    Re[i] = sqrt((m_flow[i] * Dhyd[i] / (A[i] * mu[i])) ^ 2 + 1.0);
    Pr[i] = cp[i] * mu[i] / k[i];
    gamma[i] = Nu[i] * k[i] / Dhyd[i];
    UA_conv[i] = CF * gamma[i] * Nt * P_heat[i] * L_heat_cell[i];
    Q[i] = UA_conv[i] * (Tw[i] - Tf[i]);
  end for;

  annotation(__MWORKS(version="26.1.3"));
end PartialCellHeatTransfer;
