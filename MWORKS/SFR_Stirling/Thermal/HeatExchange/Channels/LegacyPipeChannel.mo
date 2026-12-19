within SFR_Stirling.Thermal.HeatExchange.Channels;
model LegacyPipeChannel
  "旧管道适配通道：原样实例化 SFR_Stirling.Fluid.Pipes.pipe（方程零改动，默认通道，保证老基准回归比特一致），仅按 PartialIHXChannel 契约汇总输出"
  import SI = Modelica.Units.SI;
  import Modelica.Constants.pi;
  extends SFR_Stirling.Thermal.HeatExchange.Channels.PartialIHXChannel(final supportsFlowReversal = false);

  final parameter Real CF_eff = CF_HeatTransfer*(P_heat_single/(pi*Dh))
    "传入旧 pipe 的等效传热乘子（旧 pipe 以 π·Dh 计换热周长，故以 P_heat_single/(π·Dh) 折算；与原 CF_shell_eff 数学一致）";

  SFR_Stirling.Fluid.Pipes.pipe fluidPipe(
    N=N,
    redeclare package Medium = Medium,
    L_total=L_total,
    Dh=Dh,
    n_pipe=n_pipe,
    initFromEnthalpy=true,
    h_start=h_start,
    p_start=p_start,
    T_start=T_start,
    T_wall_start=T_wall_start,
    m_flow_start=m_flow_start,
    CF_HeatTransfer=CF_eff,
    momentumDynamics=momentumDynamics)
    "旧版端面节点 pipe（N 个节点，Nw=N-1 个控制体）"
    annotation(Placement(transformation(extent={{-10,-10},{10,10}})));

equation
  connect(portA, fluidPipe.portA);
  connect(fluidPipe.portB, portB);
  connect(wall, fluidPipe.wall);

  // 面剖面：旧 pipe 的 N 个节点即端面
  T_face = fluidPipe.T;
  h_face = fluidPipe.h;
  // 体心场：旧 pipe 控制体取相邻节点平均
  for i in 1:Nw loop
    T_cell[i] = 0.5*(fluidPipe.T[i] + fluidPipe.T[i + 1]);
    UA_conv[i] = CF_eff*fluidPipe.heatTransfer.gamma[i]*n_pipe*pi*Dh*(L_total/Nw);
  end for;
  rho = fluidPipe.rho;
  IE = fluidPipe.IE;
  V = fluidPipe.V;
  Q = fluidPipe.Q;
  Re = fluidPipe.Re;
  u = fluidPipe.u;
  gamma_conv = fluidPipe.heatTransfer.gamma;

  // 端口焓流（与原 IHX 的 m_flow·h[1]、m_flow·h[N] 口径一致）
  H_flow_in = portA.m_flow*fluidPipe.h[1];
  H_flow_out = -portB.m_flow*fluidPipe.h[N];
  E_inv = sum(fluidPipe.rho .* fluidPipe.IE .* fluidPipe.V);
  Q_storage = der(E_inv);
  T_in = fluidPipe.T[1];
  T_out = fluidPipe.T[N];
  cp_in = Medium.specificHeatCapacityCp(fluidPipe.states[1]);
  cp_out = Medium.specificHeatCapacityCp(fluidPipe.states[N]);

  annotation(defaultComponentName="channel",
    Documentation(info="<html>
<p>旧管道适配：内部即 <code>SFR_Stirling.Fluid.Pipes.pipe</code>，方程不变；参数 <code>energyDynamics_fluid</code>、<code>allowFlowReversal</code>、<code>useInitialProfile</code>/<code>h_start_vec</code> 在本通道无效（旧 pipe 流体能量恒动态、仅正向流、标量初值）。
面剖面=pipe 端面节点，体心温度=相邻节点平均。旧 pipe 的流通面积恒为 π·Dh²/4，故 <code>A_flow_single</code> 在本通道无效；换热周长折算经 <code>CF_eff=CF·P_heat_single/(π·Dh)</code> 传入。</p>
</html>"));
end LegacyPipeChannel;
