within SFR_Stirling.Structure.SecondLoop;
model v2_Detail "逐转斯特林耦合二回路"
  extends SFR_Stirling.Structure.SecondLoop.v2(
    redeclare SFR_Stirling.Stirling.StirlingEngine.DA_Engine_v2 powerConversion(
      P_m = 1.47894e7,
      T_wh_start = 701.1391435718543,
      T_wc_start = 306.1613835550514,
      tau_load_start = 1847.445424));

  annotation(
    __MWORKS(version = "26.6.0"),
    experiment(
      Algorithm = Dassl,
      Interval = 0.005,
      StartTime = 0.0,
      StopTime = 20.0,
      Tolerance = 1.0e-4),
    Documentation(info = "<html>
<h4>功能说明</h4>
<p>继承 <code>SecondLoop.v2</code> 完整热工水力回路，将动力转换核心一键替换为全阶 30 Hz 逐转守恒斯特林整机
（<code>DA_Engine_v2</code>），用于开展逐转精细耦合闭环验证与均化模型一致性核对。</p>
</html>"));
end v2_Detail;
