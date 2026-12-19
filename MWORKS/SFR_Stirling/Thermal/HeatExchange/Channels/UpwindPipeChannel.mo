within SFR_Stirling.Thermal.HeatExchange.Channels;
model UpwindPipeChannel
  "一阶迎风适配通道：包装 SFR_Stirling.Fluid.Pipes.pipe_upwind（体心有限体积，Nw=N-1，面剖面 face1=入口、faceN=出口=末体体心值），消除低流量奇偶振荡"
  import SI = Modelica.Units.SI;
  extends SFR_Stirling.Thermal.HeatExchange.Channels.PartialIHXChannel(final supportsFlowReversal = true);

  SFR_Stirling.Fluid.Pipes.pipe_upwind fluidPipe(
    N=N,
    redeclare package Medium = Medium,
    L_total=L_total,
    Dh=Dh,
    A_cross=A_flow_single,
    P_heat=P_heat_single,
    n_pipe=n_pipe,
    initFromEnthalpy=false,
    T_start=T_start,
    p_start=p_start,
    useInitialProfile=useInitialProfile,
    T_start_vec=T_start_vec,
    T_wall_start=T_wall_start,
    m_flow_start=m_flow_start,
    CF_HeatTransfer=CF_HeatTransfer,
    momentumDynamics=momentumDynamics,
    energyDynamics=energyDynamics_fluid,
    allowFlowReversal=allowFlowReversal)
    "一阶迎风体心 pipe_upwind"
    annotation(Placement(transformation(extent={{-10,-10},{10,10}})));

equation
  connect(portA, fluidPipe.portA);
  connect(fluidPipe.portB, portB);
  connect(wall, fluidPipe.wall);

  T_face = fluidPipe.T_face;
  h_face = fluidPipe.h_face;
  T_cell = fluidPipe.T;
  rho = fluidPipe.rho;
  IE = fluidPipe.IE;
  V = fluidPipe.V;
  Q = fluidPipe.Q;
  Re = fluidPipe.Re;
  u = fluidPipe.u;
  gamma_conv = fluidPipe.gamma_conv;
  UA_conv = fluidPipe.UA_conv;

  H_flow_in = fluidPipe.H_flow_in;
  H_flow_out = fluidPipe.H_flow_out;
  E_inv = fluidPipe.E_inv;
  Q_storage = fluidPipe.Q_storage;
  T_in = fluidPipe.T_in;
  T_out = fluidPipe.T_out;
  cp_in = fluidPipe.cp_in;
  cp_out = fluidPipe.cp_out;

  annotation(defaultComponentName="channel",
    Documentation(info="<html>
<p>一阶迎风适配：内部为 <code>pipe_upwind</code>，Nw=N-1 个体心控制体，单调有界（离散极值原理），1% 极低流量无奇偶振荡。
出口温度取末体体心值（半格偏移，一阶 O(1/Nw) 数值扩散，随网格加密收敛）；能量闭合（焓差/储能/积分）为机器精度。
流量过零请置 <code>allowFlowReversal=true</code>（IHX 壁面配对仍按正向流设计）。</p>
</html>"));
end UpwindPipeChannel;
