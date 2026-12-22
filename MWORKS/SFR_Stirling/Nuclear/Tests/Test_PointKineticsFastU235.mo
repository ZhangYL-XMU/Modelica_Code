within SFR_Stirling.Nuclear.Tests;
model Test_PointKineticsFastU235
  "快谱点堆单测"
  import SI = Modelica.Units.SI;

  SFR_Stirling.Nuclear.PointKineticsFastU235 pk(
    nChannels = 4,
    Q_nominal = 40.0e6,
    use_DecayHeat = false)
    annotation(Placement(transformation(origin = {0, 0}, extent = {{-28, -28}, {28, 28}})));

  // t=50 s 起 160 s 内线性引入 +0.00171 反应性（验证 0~50 s 零漂移稳态与 50~500 s 负反馈自稳）
  Modelica.Blocks.Sources.Ramp rho_CR_ramp(
    height = 0.00171,
    duration = 160.0,
    offset = 0.0,
    startTime = 50.0)
    annotation(Placement(transformation(origin = {-100, 60}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.Constant rho_other_zero(k = 0.0)
    annotation(Placement(transformation(origin = {-100, 30}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.Constant Q_src_zero(k = 0.0)
    annotation(Placement(transformation(origin = {0, 68}, extent = {{-10, -10}, {10, 10}})));

  // 最小等效一阶热反馈网络（纯标准块图，无手写方程：模拟相对功率增量引起的燃料/冷却剂/进出口温升）
  Modelica.Blocks.Math.Gain gain_dP(k = 1.0 / 40.0e6)
    annotation(Placement(transformation(origin = {74, 42}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Blocks.Sources.Constant one_const(k = 1.0)
    annotation(Placement(transformation(origin = {74, 72}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Blocks.Math.Add dP_rel(k1 = 1.0, k2 = -1.0)
    annotation(Placement(transformation(origin = {104, 42}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Continuous.FirstOrder lag_fuel(
    k = 650.0,
    T = 4.0,
    initType = Modelica.Blocks.Types.Init.SteadyState)
    "等效燃料相对温升（+10% 功率约 +65 K）"
    annotation(Placement(transformation(origin = {60, -56}, extent = {{10, -10}, {-10, 10}})));
  Modelica.Blocks.Continuous.FirstOrder lag_clad(
    k = 440.0,
    T = 6.0,
    initType = Modelica.Blocks.Types.Init.SteadyState)
    "等效包壳相对温升（+10% 功率约 +44 K）"
    annotation(Placement(transformation(origin = {60, -86}, extent = {{10, -10}, {-10, 10}})));
  Modelica.Blocks.Continuous.FirstOrder lag_cool(
    k = 420.0,
    T = 15.0,
    initType = Modelica.Blocks.Types.Init.SteadyState)
    "等效冷却剂相对均温升（+10% 功率约 +42 K）"
    annotation(Placement(transformation(origin = {60, -116}, extent = {{10, -10}, {-10, 10}})));
  Modelica.Blocks.Continuous.FirstOrder lag_in(
    k = 365.0,
    T = 22.0,
    initType = Modelica.Blocks.Types.Init.SteadyState)
    "等效堆芯入口温升（+10% 功率约 +36.5 K）"
    annotation(Placement(transformation(origin = {60, -146}, extent = {{10, -10}, {-10, 10}})));
  Modelica.Blocks.Continuous.FirstOrder lag_out(
    k = 475.0,
    T = 12.0,
    initType = Modelica.Blocks.Types.Init.SteadyState)
    "等效堆芯出口温升（+10% 功率约 +47.5 K）"
    annotation(Placement(transformation(origin = {60, -176}, extent = {{10, -10}, {-10, 10}})));

  Modelica.Blocks.Sources.Constant Tref_f(k = 1090.0)
    annotation(Placement(transformation(origin = {-12, -56}, extent = {{10, -10}, {-10, 10}})));
  Modelica.Blocks.Sources.Constant Tref_clad(k = 785.0)
    annotation(Placement(transformation(origin = {-12, -86}, extent = {{10, -10}, {-10, 10}})));
  Modelica.Blocks.Sources.Constant Tref_c(k = 768.15)
    annotation(Placement(transformation(origin = {-12, -116}, extent = {{10, -10}, {-10, 10}})));
  Modelica.Blocks.Sources.Constant Tref_i(k = 713.15)
    annotation(Placement(transformation(origin = {-12, -146}, extent = {{10, -10}, {-10, 10}})));
  Modelica.Blocks.Sources.Constant Tref_o(k = 823.15)
    annotation(Placement(transformation(origin = {-12, -176}, extent = {{10, -10}, {-10, 10}})));

  Modelica.Blocks.Math.Add add_Tf
    annotation(Placement(transformation(origin = {-56, -56}, extent = {{10, -10}, {-10, 10}})));
  Modelica.Blocks.Math.Add add_Tclad
    annotation(Placement(transformation(origin = {-56, -86}, extent = {{10, -10}, {-10, 10}})));
  Modelica.Blocks.Math.Add add_Tc
    annotation(Placement(transformation(origin = {-56, -116}, extent = {{10, -10}, {-10, 10}})));
  Modelica.Blocks.Math.Add add_Ti
    annotation(Placement(transformation(origin = {-56, -146}, extent = {{10, -10}, {-10, 10}})));
  Modelica.Blocks.Math.Add add_To
    annotation(Placement(transformation(origin = {-56, -176}, extent = {{10, -10}, {-10, 10}})));

  SI.Power Q_ch_sum "四发热通道功率之和（能量守恒验收）";

equation
  Q_ch_sum = sum(pk.Q_ch);

  connect(rho_CR_ramp.y, pk.Reactivity_CR)
    annotation(Line(points = {{-89, 60}, {-60, 60}, {-60, 22.4}, {-30.8, 22.4}}, color = {0, 0, 127}));
  connect(rho_other_zero.y, pk.Reactivity_Other)
    annotation(Line(points = {{-89, 30}, {-68, 30}, {-68, 15.1}, {-30.8, 15.1}}, color = {0, 0, 127}));
  connect(Q_src_zero.y, pk.Q_in)
    annotation(Line(points = {{11, 68}, {18, 68}, {18, 42}, {0, 42}, {0, 30.8}}, color = {0, 0, 127}));

  connect(pk.Q_total, gain_dP.u)
    annotation(Line(points = {{30.8, 21}, {52, 21}, {52, 42}, {62, 42}}, color = {0, 0, 127}));
  connect(gain_dP.y, dP_rel.u1)
    annotation(Line(points = {{85, 42}, {92, 42}}, color = {0, 0, 127}));
  connect(one_const.y, dP_rel.u2)
    annotation(Line(points = {{85, 72}, {88, 72}, {88, 36}, {92, 36}}, color = {0, 0, 127}));

  connect(dP_rel.y, lag_fuel.u)
    annotation(Line(points = {{115, 42}, {124, 42}, {124, -56}, {72, -56}}, color = {0, 0, 127}));
  connect(dP_rel.y, lag_clad.u)
    annotation(Line(points = {{115, 42}, {124, 42}, {124, -86}, {72, -86}}, color = {0, 0, 127}));
  connect(dP_rel.y, lag_cool.u)
    annotation(Line(points = {{115, 42}, {124, 42}, {124, -116}, {72, -116}}, color = {0, 0, 127}));
  connect(dP_rel.y, lag_in.u)
    annotation(Line(points = {{115, 42}, {124, 42}, {124, -146}, {72, -146}}, color = {0, 0, 127}));
  connect(dP_rel.y, lag_out.u)
    annotation(Line(points = {{115, 42}, {124, 42}, {124, -176}, {72, -176}}, color = {0, 0, 127}));

  connect(lag_fuel.y, add_Tf.u1)
    annotation(Line(points = {{49, -56}, {20, -56}, {20, -44}, {-38, -44}, {-38, -50}, {-44, -50}}, color = {0, 0, 127}));
  connect(Tref_f.y, add_Tf.u2)
    annotation(Line(points = {{-23, -56}, {-44, -62}}, color = {0, 0, 127}));
  connect(lag_clad.y, add_Tclad.u1)
    annotation(Line(points = {{49, -86}, {20, -86}, {20, -74}, {-38, -74}, {-38, -80}, {-44, -80}}, color = {0, 0, 127}));
  connect(Tref_clad.y, add_Tclad.u2)
    annotation(Line(points = {{-23, -86}, {-44, -92}}, color = {0, 0, 127}));
  connect(lag_cool.y, add_Tc.u1)
    annotation(Line(points = {{49, -116}, {20, -116}, {20, -104}, {-38, -104}, {-38, -110}, {-44, -110}}, color = {0, 0, 127}));
  connect(Tref_c.y, add_Tc.u2)
    annotation(Line(points = {{-23, -116}, {-44, -122}}, color = {0, 0, 127}));
  connect(lag_in.y, add_Ti.u1)
    annotation(Line(points = {{49, -146}, {20, -146}, {20, -134}, {-38, -134}, {-38, -140}, {-44, -140}}, color = {0, 0, 127}));
  connect(Tref_i.y, add_Ti.u2)
    annotation(Line(points = {{-23, -146}, {-44, -152}}, color = {0, 0, 127}));
  connect(lag_out.y, add_To.u1)
    annotation(Line(points = {{49, -176}, {20, -176}, {20, -164}, {-38, -164}, {-38, -170}, {-44, -170}}, color = {0, 0, 127}));
  connect(Tref_o.y, add_To.u2)
    annotation(Line(points = {{-23, -176}, {-44, -182}}, color = {0, 0, 127}));

  connect(add_Tf.y, pk.T_fuel_eff)
    annotation(Line(points = {{-67, -56}, {-76, -56}, {-76, 7.3}, {-30.8, 7.3}}, color = {0, 0, 127}));
  connect(add_Tclad.y, pk.T_clad_eff)
    annotation(Line(points = {{-67, -86}, {-82, -86}, {-82, 0.0}, {-30.8, 0.0}}, color = {0, 0, 127}));
  connect(add_Tc.y, pk.T_cool_eff)
    annotation(Line(points = {{-67, -116}, {-88, -116}, {-88, -7.3}, {-30.8, -7.3}}, color = {0, 0, 127}));
  connect(add_Ti.y, pk.T_core_in)
    annotation(Line(points = {{-67, -146}, {-94, -146}, {-94, -15.1}, {-30.8, -15.1}}, color = {0, 0, 127}));
  connect(add_To.y, pk.T_core_out)
    annotation(Line(points = {{-67, -176}, {-100, -176}, {-100, -22.4}, {-30.8, -22.4}}, color = {0, 0, 127}));

  annotation(
    __MWORKS(version = "26.6.0"),
    Diagram(coordinateSystem(preserveAspectRatio = false, extent = {{-130, -200}, {140, 100}})),
    experiment(
      Algorithm = Dassl,
      InlineIntegrator = false,
      InlineStepSize = false,
      StartTime = 0.0,
      StopTime = 500.0,
      Interval = 0.5,
      StoreEventValue = 0,
      Tolerance = 1e-4));
end Test_PointKineticsFastU235;
