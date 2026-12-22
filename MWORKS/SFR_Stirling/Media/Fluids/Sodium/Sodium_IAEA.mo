within SFR_Stirling.Media.Fluids.Sodium;
package Sodium_IAEA
  "IAEA变物性钠"
  extends Modelica.Media.Interfaces.PartialPureSubstance(
    final ThermoStates = Modelica.Media.Interfaces.Choices.IndependentVariables.ph,
    final singleState = true,
    mediumName = "LiquidSodium_IAEA");

  //-------------------------------------------------------------------------
  // 液态钠基本物理常数与多项式系数
  //-------------------------------------------------------------------------
  constant Modelica.Units.SI.MolarMass MM_const = 0.02299 "钠摩尔质量 [kg/mol]";
  constant Integer atomicNumber = 11 "原子序数";
  constant Modelica.Units.SI.Temperature meltingPoint = 371.0 "常压熔点 [K]";
  constant Modelica.Units.SI.Temperature normalBoilingPoint = 1154.55 "常压沸点 [K]";
  constant Modelica.Units.SI.VelocityOfSound a_const = 2400.0 "液态钠声速近似常值 [m/s]";
  constant Modelica.Units.SI.Temperature T_min = 371.15 "介质有效温度下限 [K]";
  constant Modelica.Units.SI.Temperature T_max = 1573.15 "介质有效温度上限 [K]";
  constant Modelica.Units.SI.Temperature T0 = 298.15 "比焓与比熵零点参考温度 [K]";

  // 定压比热容多项式系数：cp(T) = c0 + cm2*T^-2 + c1*T + c2*T^2 [J/(kg.K)]
  constant Real c0 = 38120.0 / 22.99 "比热容常数项 [J/(kg.K)]";
  constant Real cm2 = -69.0e6 / 22.99 "比热容 T^-2 项系数 [J.K/kg]";
  constant Real c1 = -19.493 / 22.99 "比热容 T 项系数 [J/(kg.K^2)]";
  constant Real c2 = 0.01024 / 22.99 "比热容 T^2 项系数 [J/(kg.K^3)]";

  // 参考温度 T0 处的解析原函数零位偏移
  constant Real ln_T0 = 5.6975967155691150 "ln(298.15)";
  constant Real F_T0 = c0 * T0 - cm2 / T0 + 0.5 * c1 * T0 * T0 + (c2 / 3.0) * T0 * T0 * T0
    "比焓原函数在 T0 处的零位偏移 [J/kg]";
  constant Real G_T0 = c0 * ln_T0 - 0.5 * cm2 / (T0 * T0) + c1 * T0 + 0.5 * c2 * T0 * T0
    "比熵原函数在 T0 处的零位偏移 [J/(kg.K)]";

  constant Modelica.Media.Interfaces.Types.Basic.FluidConstants[nS] fluidConstants = {
    FluidConstants(
      chemicalFormula = "Na",
      structureFormula = "Na",
      casRegistryNumber = "7440-23-5",
      iupacName = "sodium",
      molarMass = 0.02299)};

  //-------------------------------------------------------------------------
  // 单字段轻量热力学状态记录 {h}（避免多字段记录函数返回值在符号展开中卡死）
  //-------------------------------------------------------------------------
  redeclare record extends ThermodynamicState "Thermodynamic state"
    SpecificEnthalpy h(stateSelect = StateSelect.never) "Specific enthalpy of medium";
  end ThermodynamicState;

  //-------------------------------------------------------------------------
  // 内部光滑物性纯函数（全温域单段 C∞，温度输入均钳位至 [T_min, T_max]）
  //-------------------------------------------------------------------------
  function d_T "液态钠密度 rho(T) [kg/m3]"
    extends Modelica.Icons.Function;
    input Temperature T;
    output Density d;
  protected
    Temperature Ts;
    Real tau;
  algorithm
    Ts := max(T_min, min(T_max, T));
    tau := Ts * 1.0e-3;
    d := 1000.0 * (0.89660679 + tau * (0.5161343 + tau * (-1.8297218
         + tau * (2.2016247 + tau * (-1.3975634 + tau * (0.44866894 - 0.057963628 * tau))))));
    annotation(Inline = true, derivative = d_T_der);
  end d_T;

  function d_T_der "d_T 对时间的解析导数 drho/dt = (drho/dT)*dT/dt"
    extends Modelica.Icons.Function;
    input Temperature T;
    input Real T_der "dT/dt";
    output Real d_der "drho/dt";
  algorithm
    d_der := dd_dT(T) * T_der;
    annotation(Inline = true);
  end d_T_der;

  function dd_dT "密度对温度的解析偏导 drho/dT [kg/(m3.K)]"
    extends Modelica.Icons.Function;
    input Temperature T;
    output Real ddTp;
  protected
    Temperature Ts;
    Real tau;
  algorithm
    Ts := max(T_min, min(T_max, T));
    tau := Ts * 1.0e-3;
    ddTp := 0.5161343 + tau * (-3.6594436 + tau * (6.6048741
            + tau * (-5.5902536 + tau * (2.2433447 - 0.347781768 * tau))));
    annotation(Inline = true);
  end dd_dT;

  function cp_T "液态钠定压比热容 cp(T) [J/(kg.K)]"
    extends Modelica.Icons.Function;
    input Temperature T;
    output SpecificHeatCapacity cp;
  protected
    Temperature Ts;
  algorithm
    Ts := max(T_min, min(T_max, T));
    cp := c0 + cm2 / (Ts * Ts) + c1 * Ts + c2 * Ts * Ts;
    annotation(Inline = true);
  end cp_T;

  function h_T "液态钠解析比焓 h(T) = ∫_{T0}^{T} cp(u)du [J/kg]"
    extends Modelica.Icons.Function;
    input Temperature T;
    output SpecificEnthalpy h;
  protected
    Temperature Ts;
  algorithm
    Ts := max(T_min, min(T_max, T));
    h := (c0 * Ts - cm2 / Ts + 0.5 * c1 * Ts * Ts + (c2 / 3.0) * Ts * Ts * Ts) - F_T0;
    annotation(Inline = true, derivative = h_T_der);
  end h_T;

  function h_T_der "比焓对时间的解析导数 dh/dt = cp(T)*dT/dt"
    extends Modelica.Icons.Function;
    input Temperature T;
    input Real T_der;
    output Real h_der;
  algorithm
    h_der := cp_T(T) * T_der;
    annotation(Inline = true);
  end h_T_der;

  function lambda_T "液态钠热导率 lambda(T) [W/(m.K)]"
    extends Modelica.Icons.Function;
    input Temperature T;
    output ThermalConductivity lambda;
  protected
    Temperature Ts;
  algorithm
    Ts := max(T_min, min(T_max, T));
    lambda := 99.5 - 0.0391 * Ts;
    annotation(Inline = true);
  end lambda_T;

  function eta_T "液态钠动力粘度 mu(T) [Pa.s]"
    extends Modelica.Icons.Function;
    input Temperature T;
    output DynamicViscosity eta;
  protected
    Temperature Ts;
  algorithm
    Ts := max(T_min, min(T_max, T));
    eta := exp(-6.4406 - 0.39580 * Modelica.Math.log(Ts) + 556.8 / Ts);
    annotation(Inline = true);
  end eta_T;

  function beta_T "液态钠体膨胀系数 beta(T) = -(1/rho)*drho/dT [1/K]"
    extends Modelica.Icons.Function;
    input Temperature T;
    output Modelica.Units.SI.LinearExpansionCoefficient beta;
  protected
    Temperature Ts;
  algorithm
    Ts := max(T_min, min(T_max, T));
    beta := -dd_dT(Ts) / d_T(Ts);
    annotation(Inline = true);
  end beta_T;

  function s_T "液态钠解析比熵 s(T) = ∫_{T0}^{T} (cp(u)/u)du [J/(kg.K)]"
    extends Modelica.Icons.Function;
    input Temperature T;
    output SpecificEntropy s;
  protected
    Temperature Ts;
  algorithm
    Ts := max(T_min, min(T_max, T));
    s := (c0 * Modelica.Math.log(Ts) - 0.5 * cm2 / (Ts * Ts) + c1 * Ts + 0.5 * c2 * Ts * Ts) - G_T0;
    annotation(Inline = true);
  end s_T;

  function sigma_T "液态钠表面张力 sigma(T) [N/m]"
    extends Modelica.Icons.Function;
    input Temperature T;
    output Modelica.Units.SI.SurfaceTension sigma;
  protected
    Temperature Ts;
  algorithm
    Ts := max(T_min, min(T_max, T));
    sigma := 1.0e-3 * (247.00 - 0.1423 * Ts + 5.033e-5 * Ts * Ts - 1.662e-8 * Ts * Ts * Ts);
    annotation(Inline = true);
  end sigma_T;

  //-------------------------------------------------------------------------
  // BaseProperties
  //-------------------------------------------------------------------------
  redeclare replaceable model extends BaseProperties(
    p(stateSelect = if preferredMediumStates then StateSelect.prefer else StateSelect.default),
    T(stateSelect = StateSelect.never))
    "Base properties of liquid sodium"
  equation
    assert(T >= T_min and T <= T_max,
      "Sodium_IAEA: 温度 T (= " + String(T) + " K) 超出有效范围 [" + String(T_min) + ", " + String(T_max) + "] K");
    T = temperature_phX(p, h, X);
    d = density_pTX(p, T, X);
    u = specificInternalEnergy(state);
    R_s = 0;
    MM = MM_const;
    state.h = h;
  end BaseProperties;

  //-------------------------------------------------------------------------
  // setState 函数族
  //-------------------------------------------------------------------------
  redeclare function setState_pTX "Return thermodynamic state from p, T, and X"
    extends Modelica.Icons.Function;
    input AbsolutePressure p;
    input Temperature T;
    input MassFraction X[:] = reference_X;
    output ThermodynamicState state;
  algorithm
    state := ThermodynamicState(h = h_T(T));
    annotation(Inline = true);
  end setState_pTX;

  redeclare function setState_phX "Return thermodynamic state from p, h, and X"
    extends Modelica.Icons.Function;
    input AbsolutePressure p;
    input SpecificEnthalpy h;
    input MassFraction X[:] = reference_X;
    output ThermodynamicState state;
  algorithm
    state := ThermodynamicState(h = h);
    annotation(Inline = true);
  end setState_phX;

  redeclare function setState_psX "Return thermodynamic state from p, s, and X"
    extends Modelica.Icons.Function;
    input AbsolutePressure p;
    input SpecificEntropy s;
    input MassFraction X[:] = reference_X;
    output ThermodynamicState state;
  algorithm
    state := ThermodynamicState(h = h_T(T_ps(s)));
    annotation(Inline = true);
  end setState_psX;

  redeclare function setState_dTX "Unsupported for incompressible fluid"
    extends Modelica.Icons.Function;
    input Density d;
    input Temperature T;
    input MassFraction X[:] = reference_X;
    output ThermodynamicState state;
  algorithm
    assert(false, "Sodium_IAEA: 不可压缩流体不支持由 (d, T) 反求状态");
  end setState_dTX;

  redeclare function extends setSmoothState "Smoothly blend state_a and state_b"
  algorithm
    state := ThermodynamicState(h = Modelica.Media.Common.smoothStep(
      x, state_a.h, state_b.h, x_small));
  end setSmoothState;

  //-------------------------------------------------------------------------
  // 状态温度反演与全部属性函数（严格解析求导契约）
  //-------------------------------------------------------------------------
  function T_state "由轻量状态记录 {h} 反演温度"
    extends Modelica.Icons.Function;
    input ThermodynamicState state;
    output Temperature T;
  algorithm
    T := temperature_phX(reference_p, state.h, reference_X);
    annotation(Inline = true, derivative = T_state_der);
  end T_state;

  function T_state_der "T_state 解析时间导数 dT/dt = (dh/dt)/cp(T)"
    extends Modelica.Icons.Function;
    input ThermodynamicState state;
    input ThermodynamicState state_der;
    output Real T_der;
  algorithm
    T_der := state_der.h / max(cp_T(temperature_phX(reference_p, state.h, reference_X)), 1.0);
    annotation(Inline = true);
  end T_state_der;

  redeclare function extends dynamicViscosity "Return dynamic viscosity"
  algorithm
    eta := eta_T(T_state(state));
    annotation(Inline = true);
  end dynamicViscosity;

  redeclare function extends thermalConductivity "Return thermal conductivity"
  algorithm
    lambda := lambda_T(T_state(state));
    annotation(Inline = true);
  end thermalConductivity;

  redeclare function extends pressure "Return reference pressure (incompressible {h} record)"
  algorithm
    p := reference_p;
    annotation(Inline = true);
  end pressure;

  redeclare function extends temperature "Return temperature"
  algorithm
    T := T_state(state);
    annotation(Inline = true);
  end temperature;

  redeclare function extends density "Return density"
  algorithm
    d := d_T(T_state(state));
    annotation(Inline = true, derivative = density_der);
  end density;

  function density_der "密度解析时间导数 drho/dt = (drho/dT)*(dh/dt)/cp"
    extends Modelica.Icons.Function;
    input ThermodynamicState state;
    input ThermodynamicState state_der;
    output Real d_der;
  protected
    Temperature T;
  algorithm
    T := T_state(state);
    d_der := dd_dT(T) * state_der.h / max(cp_T(T), 1.0);
    annotation(Inline = true);
  end density_der;

  redeclare function extends specificEnthalpy "Return specific enthalpy"
  algorithm
    h := state.h;
    annotation(Inline = true);
  end specificEnthalpy;

  redeclare function extends specificInternalEnergy "Return specific internal energy u = h - p_ref/rho"
  protected
    Temperature T;
  algorithm
    T := T_state(state);
    u := state.h - reference_p / d_T(T);
    annotation(Inline = true, derivative = specificInternalEnergy_der);
  end specificInternalEnergy;

  function specificInternalEnergy_der "比内能解析时间导数"
    extends Modelica.Icons.Function;
    input ThermodynamicState state;
    input ThermodynamicState state_der;
    output Real u_der;
  protected
    Temperature T;
    Density d;
    SpecificHeatCapacity cp;
  algorithm
    T := T_state(state);
    d := d_T(T);
    cp := cp_T(T);
    u_der := state_der.h * (1.0 + reference_p * dd_dT(T) / (d * d * max(cp, 1.0)));
    annotation(Inline = true);
  end specificInternalEnergy_der;

  redeclare function extends specificHeatCapacityCp "Return cp"
  algorithm
    cp := cp_T(T_state(state));
    annotation(Inline = true);
  end specificHeatCapacityCp;

  redeclare function extends specificHeatCapacityCv "Return cv (incompressible limit: cv = cp)"
  algorithm
    cv := cp_T(T_state(state));
    annotation(Inline = true);
  end specificHeatCapacityCv;

  redeclare function extends isentropicExponent "Return isentropic exponent"
  algorithm
    gamma := 1.0;
  end isentropicExponent;

  redeclare function extends velocityOfSound "Return velocity of sound"
  algorithm
    a := a_const;
  end velocityOfSound;

  redeclare function extends specificEntropy "Return specific entropy"
  algorithm
    s := s_T(T_state(state));
    annotation(Inline = true);
  end specificEntropy;

  redeclare function extends specificGibbsEnergy "Return specific Gibbs energy"
  algorithm
    g := state.h - T_state(state) * s_T(T_state(state));
  end specificGibbsEnergy;

  redeclare function extends specificHelmholtzEnergy "Return specific Helmholtz energy"
  algorithm
    f := specificInternalEnergy(state) - T_state(state) * s_T(T_state(state));
  end specificHelmholtzEnergy;

  redeclare function extends isentropicEnthalpy "Return isentropic enthalpy"
  algorithm
    h_is := refState.h;
  end isentropicEnthalpy;

  redeclare function extends isobaricExpansionCoefficient "Return isobaric thermal expansion coefficient beta"
  algorithm
    beta := beta_T(T_state(state));
    annotation(Inline = true);
  end isobaricExpansionCoefficient;

  redeclare function extends isothermalCompressibility "Return isothermal compressibility (0 for incompressible)"
  algorithm
    kappa := 0.0;
  end isothermalCompressibility;

  redeclare function extends density_derp_T "Partial derivative drho/dp at const T"
  algorithm
    ddpT := 0.0;
  end density_derp_T;

  redeclare function extends density_derT_p "Partial derivative drho/dT at const p"
  algorithm
    ddTp := dd_dT(T_state(state));
    annotation(Inline = true);
  end density_derT_p;

  redeclare function extends density_derp_h "Partial derivative drho/dp at const h"
  algorithm
    ddph := 0.0;
  end density_derp_h;

  redeclare function extends density_derh_p "Partial derivative drho/dh at const p"
  protected
    Temperature T;
  algorithm
    T := T_state(state);
    ddhp := dd_dT(T) / max(cp_T(T), 1.0);
    annotation(Inline = true);
  end density_derh_p;

  redeclare function extends density_derX "Partial derivative drho/dX"
  algorithm
    dddX := fill(0.0, nX);
  end density_derX;

  redeclare function extends molarMass "Return molar mass"
  algorithm
    MM := MM_const;
  end molarMass;

  redeclare function specificEnthalpy_pTX "Return specific enthalpy from p, T, X"
    extends Modelica.Icons.Function;
    input AbsolutePressure p;
    input Temperature T;
    input MassFraction X[nX] = reference_X;
    output SpecificEnthalpy h;
  algorithm
    h := h_T(T);
    annotation(Inline = true, inverse(T = temperature_phX(p, h, X)));
  end specificEnthalpy_pTX;

  redeclare function temperature_phX
    "由比焓 h 经固定迭代牛顿法反演温度 T（显式黑盒导数标注，避免对迭代循环符号求导触发 6180）"
    extends Modelica.Icons.Function;
    input AbsolutePressure p;
    input SpecificEnthalpy h;
    input MassFraction X[nX] = reference_X;
    output Temperature T;
  protected
    Real dT;
  algorithm
    T := max(T_min, min(T_max, T0 + h / 1280.0));
    for i in 1:12 loop
      dT := (h_T(T) - h) / max(cp_T(T), 1.0);
      T := max(T_min, min(T_max, T - dT));
    end for;
    annotation(Inline = false, derivative = temperature_phX_der);
  end temperature_phX;

  function temperature_phX_der "temperature_phX 解析时间导数 dT/dt = (dh/dt)/cp(T)"
    extends Modelica.Icons.Function;
    input AbsolutePressure p;
    input SpecificEnthalpy h;
    input MassFraction X[nX];
    input Real p_der;
    input Real h_der;
    input Real X_der[nX];
    output Real T_der;
  protected
    Temperature T;
  algorithm
    T := temperature_phX(p, h, X);
    T_der := h_der / max(cp_T(T), 1.0);
    annotation(Inline = true);
  end temperature_phX_der;

  redeclare function density_phX "Return density from p, h, X"
    extends Modelica.Icons.Function;
    input AbsolutePressure p;
    input SpecificEnthalpy h;
    input MassFraction X[nX] = reference_X;
    output Density d;
  algorithm
    d := d_T(temperature_phX(p, h, X));
    annotation(Inline = true, derivative = density_phX_der);
  end density_phX;

  function density_phX_der "density_phX 对时间的解析导数 drho/dt = (drho/dT)*(dh/dt)/cp(T)"
    extends Modelica.Icons.Function;
    input AbsolutePressure p;
    input SpecificEnthalpy h;
    input MassFraction X[nX];
    input Real p_der;
    input Real h_der;
    input Real X_der[nX];
    output Real d_der;
  protected
    Temperature T;
  algorithm
    T := temperature_phX(p, h, X);
    d_der := dd_dT(T) * h_der / max(cp_T(T), 1.0);
    annotation(Inline = true);
  end density_phX_der;

  function T_ps "由比熵 s 经牛顿迭代反求温度 T"
    extends Modelica.Icons.Function;
    input SpecificEntropy s;
    output Temperature T;
  protected
    Real dT;
  algorithm
    T := max(T_min, min(T_max, T_min + (s - s_T(T_min)) * T_min / max(cp_T(T_min), 1.0)));
    for i in 1:15 loop
      dT := (s_T(T) - s) * T / max(cp_T(T), 1.0);
      T := max(T_min, min(T_max, T - dT));
    end for;
    annotation(Inline = false);
  end T_ps;

  annotation(__MWORKS(version = "26.6.0"));
end Sodium_IAEA;
