within SFR_Stirling.Media.Fluids.Tests;
model test_Sodium_IAEA
  "IAEA物性单测"
  import SI = Modelica.Units.SI;
  package Na = SFR_Stirling.Media.Fluids.Sodium.Sodium_IAEA;
  package UO2 = SFR_Stirling.Media.Solids.UO2_IAEA;

  // 液钠扫温（300 -> 700 ℃）
  SI.Temperature T_Na "液钠扫温温度 [K]";
  SI.AbsolutePressure p_Na "参考压力 [Pa]";
  SI.SpecificEnthalpy h_Na "液钠比焓 [J/kg]";
  Na.ThermodynamicState state_Na "液钠轻量状态记录";
  SI.Temperature T_Na_inv "由比焓牛顿反演所得温度 [K]";
  Real T_inv_err "温度反演往返误差 [K]";
  SI.Density rho_Na "液钠密度 [kg/m3]";
  SI.SpecificHeatCapacity cp_Na "液钠定压比热容 [J/(kg.K)]";
  SI.ThermalConductivity k_Na "液钠热导率 [W/(m.K)]";
  SI.DynamicViscosity eta_Na "液钠动力粘度 [Pa.s]";
  SI.LinearExpansionCoefficient beta_Na "液钠体膨胀系数 [1/K]";
  SI.SpecificEntropy s_Na "液钠比熵 [J/(kg.K)]";
  SI.SpecificInternalEnergy u_Na "液钠比内能 [J/kg]";
  Real cp_from_dh "由时间导数反算 dh/dT [J/(kg.K)]";
  Real cp_closure_err "dh/dT 与 cp 闭合偏差 [J/(kg.K)]";

  // UO2 扫温（500 -> 2500 K）
  SI.Temperature T_UO2 "UO2 扫温温度 [K]";
  SI.Density rho_UO2 "95% TD UO2 密度 [kg/m3]";
  SI.SpecificHeatCapacity cp_UO2 "UO2 定压比热容 [J/(kg.K)]";
  SI.ThermalConductivity k_UO2 "95% TD UO2 热导率 [W/(m.K)]";
  SI.ThermalConductivity lambdaBar_UO2 "UO2 积分平均热导率（[T_UO2-100, T_UO2+100]）[W/(m.K)]";
  Real Kint_UO2 "UO2 积分热导率 [W/m]";

equation
  p_Na = 1.0e5;
  T_Na = 573.15 + 4.0 * time;
  h_Na = Na.specificEnthalpy_pTX(p_Na, T_Na, Na.reference_X);
  state_Na = Na.setState_phX(p_Na, h_Na, Na.reference_X);
  T_Na_inv = Na.temperature(state_Na);
  T_inv_err = T_Na_inv - T_Na;
  rho_Na = Na.density(state_Na);
  cp_Na = Na.specificHeatCapacityCp(state_Na);
  k_Na = Na.thermalConductivity(state_Na);
  eta_Na = Na.dynamicViscosity(state_Na);
  beta_Na = Na.isobaricExpansionCoefficient(state_Na);
  s_Na = Na.specificEntropy(state_Na);
  u_Na = Na.specificInternalEnergy(state_Na);
  cp_from_dh = der(h_Na) / 4.0;
  cp_closure_err = cp_from_dh - cp_Na;

  assert(abs(T_inv_err) < 1.0e-9, "test_Sodium_IAEA: 温度反演误差超限");
  assert(abs(cp_closure_err) < 1.0e-6, "test_Sodium_IAEA: dh/dT 与 cp 不闭合");

  T_UO2 = 500.0 + 20.0 * time;
  rho_UO2 = UO2.rho(T_UO2);
  cp_UO2 = UO2.cp(T_UO2);
  k_UO2 = UO2.k(T_UO2);
  lambdaBar_UO2 = UO2.lambdaBar(T_UO2 - 100.0, T_UO2 + 100.0);
  Kint_UO2 = UO2.Kint(T_UO2);

  annotation(
    __MWORKS(version = "26.6.0"),
    experiment(
      Algorithm = Dassl,
      InlineIntegrator = false,
      InlineStepSize = false,
      Interval = 0.5,
      StartTime = 0,
      StopTime = 100,
      StoreEventValue = 0,
      Tolerance = 0.0001));
end test_Sodium_IAEA;
