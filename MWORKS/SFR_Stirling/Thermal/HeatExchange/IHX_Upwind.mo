within SFR_Stirling.Thermal.HeatExchange;
model IHX_Upwind
  "IHX 一阶迎风版快捷模型：与 IHX 同接口/图标/端口坐标，两侧流体通道预设为 UpwindPipeChannel（pipe_upwind 体心一阶迎风，低流量无奇偶振荡），默认方案 A 有效管长 L_total=4.65 m、N=40、沿轴线性初温剖面初始化"
  extends SFR_Stirling.Thermal.HeatExchange.IHX(
    redeclare model Channel_shell = SFR_Stirling.Thermal.HeatExchange.Channels.UpwindPipeChannel,
    redeclare model Channel_tube = SFR_Stirling.Thermal.HeatExchange.Channels.UpwindPipeChannel,
    N = 40,
    useFluidProfileInit = true);
  annotation(defaultComponentName="ihx",
    Documentation(info="<html>
<p>等价于 <code>IHX(redeclare model Channel_shell/Channel_tube = UpwindPipeChannel, N=40, useFluidProfileInit=true)</code>。默认继承方案 A 有效管长 <code>L_total=4.65 m</code>（参考张厚明 2014 图 4 有效高度 4.22 m 与 IAEA 快堆实机管长），在变物性钠 280.6/308.4 kg/s、IAEA 316 真实壁面与 CF=1.0 下，N=40 稳态达 442.3/527.5℃（40.20 MW），N=60 达 441.5/528.2℃，加密收敛至 439.9/529.7℃；1% 极低流量失流全时程严格单调无振荡。能量闭合诊断（焓差、流体储能、积分闭合）保持机器精度。</p>
</html>"));
end IHX_Upwind;
