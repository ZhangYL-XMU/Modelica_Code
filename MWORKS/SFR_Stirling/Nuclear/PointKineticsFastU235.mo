within SFR_Stirling.Nuclear;
model PointKineticsFastU235
  "快谱点堆模型"
  import SI = Modelica.Units.SI;

  //===========================================================================
  // 堆芯功率与多通道分配参数
  //===========================================================================
  parameter Integer nI(min = 1) = 6
    "缓发中子先驱核组数 [-]"
    annotation(Dialog(tab = "中子动力学", group = "先驱核"));
  parameter Integer nChannels(min = 1) = 4
    "发热通道数（5 通道堆芯为 4 条发热通道；3 通道堆芯为 2 条发热通道）[-]"
    annotation(Dialog(tab = "功率与通道", group = "多通道分配"));
  parameter SI.Power Q_nominal(min = 1.0) = 40.0e6
    "堆芯额定热功率 [W]"
    annotation(Dialog(tab = "功率与通道", group = "额定参数"));
  parameter Real powerFractions[nChannels] =
    {if nChannels == 4 then
       (if k == 1 then 0.2237 elseif k == 2 then 0.3452 elseif k == 3 then 0.2402 else 0.1909)
     else
       1.0 / nChannels
     for k in 1:nChannels}
    "各发热通道裂变功率归一化分配份额（所有元素之和必须等于 1）[-]"
    annotation(Dialog(tab = "功率与通道", group = "多通道分配"));

  //===========================================================================
  // 快谱高浓铀六组缓发中子动力学参数（支持参数表一键下拉切换与自定义）
  //===========================================================================
  parameter DelayedNeutronTable.Preset delayedNeutronSet =
    DelayedNeutronTable.Preset.FastU235_CoreEff
    "缓发中子参数预设（下拉一键切换高浓铀快堆有效版 / 纯U235快裂变物理版 / 自定义）"
    annotation(Dialog(tab = "中子动力学", group = "参数预设"));
  parameter Real beta_eff_nom(min = 1e-5) =
    if delayedNeutronSet == DelayedNeutronTable.Preset.FastU235_CoreEff then
      DelayedNeutronTable.FastU235_CoreEff.beta_total
    elseif delayedNeutronSet == DelayedNeutronTable.Preset.FastU235_Bare then
      DelayedNeutronTable.FastU235_Bare.beta_total
    else
      DelayedNeutronTable.FastU235_CoreEff.beta_total
    "总有效缓发中子份额（随预设自动切换，亦可手动覆盖）[-]"
    annotation(Dialog(tab = "中子动力学", group = "快谱参数"));
  parameter Real beta_i[nI] =
    {if nI == 6 then
       (if delayedNeutronSet == DelayedNeutronTable.Preset.FastU235_CoreEff then
          beta_eff_nom * DelayedNeutronTable.FastU235_CoreEff.a_i[min(k, 6)]
        elseif delayedNeutronSet == DelayedNeutronTable.Preset.FastU235_Bare then
          beta_eff_nom * DelayedNeutronTable.FastU235_Bare.a_i[min(k, 6)]
        else
          beta_eff_nom * DelayedNeutronTable.FastU235_CoreEff.a_i[min(k, 6)])
     else
       beta_eff_nom / nI
     for k in 1:nI}
    "各组有效缓发中子份额（预设自动查表，选 Custom 时可手填六组数组）[-]"
    annotation(Dialog(tab = "中子动力学", group = "快谱参数"));
  parameter Real lambda_i[nI](each unit = "1/s") =
    {if nI == 6 then
       (if delayedNeutronSet == DelayedNeutronTable.Preset.FastU235_CoreEff then
          DelayedNeutronTable.FastU235_CoreEff.lambda_i[min(k, 6)]
        elseif delayedNeutronSet == DelayedNeutronTable.Preset.FastU235_Bare then
          DelayedNeutronTable.FastU235_Bare.lambda_i[min(k, 6)]
        else
          DelayedNeutronTable.FastU235_CoreEff.lambda_i[min(k, 6)])
     else
       0.1
     for k in 1:nI}
    "各组缓发中子先驱核衰变常数（预设自动查表，选 Custom 时可手填六组数组）[1/s]"
    annotation(Dialog(tab = "中子动力学", group = "快谱参数"));
  parameter SI.Time Lambda(min = 1e-9) =
    if delayedNeutronSet == DelayedNeutronTable.Preset.FastU235_CoreEff then
      DelayedNeutronTable.FastU235_CoreEff.Lambda
    elseif delayedNeutronSet == DelayedNeutronTable.Preset.FastU235_Bare then
      DelayedNeutronTable.FastU235_Bare.Lambda
    else
      DelayedNeutronTable.FastU235_CoreEff.Lambda
    "快中子瞬发代时间（预设自动查表，亦可手动覆盖）[s]"
    annotation(Dialog(tab = "中子动力学", group = "快谱参数"));

  // 平均中子通量换算参数（仅作诊断输出，不影响功率动力学方程）
  parameter Real V_core_cm3(unit = "cm3", min = 1.0) = 552920.0
    "堆芯活性区等效体积（φ800×1100 mm）[cm3]"
    annotation(Dialog(tab = "中子动力学", group = "通量换算"));
  parameter Real Sigma_f(unit = "1/cm", min = 1e-9) = 3.613e-3
    "等效宏观裂变截面 [1/cm]"
    annotation(Dialog(tab = "中子动力学", group = "通量换算"));
  parameter Real E_fission_MeV(unit = "MeV", min = 1.0) = 200.0
    "单次裂变释放能量 [MeV]"
    annotation(Dialog(tab = "中子动力学", group = "通量换算"));

  //===========================================================================
  // 七分项物理独立反应性反馈系数与参考温度（零重复计数，全量参数化）
  //===========================================================================
  parameter Boolean useLocalReactivitySum = false
    "true=汇总各通道局部反应性矢量 rho_local_ch；false=由全局有效温度 T_fuel_eff/T_clad_eff/T_cool_eff 计算"
    annotation(Evaluate = true, Dialog(tab = "反应性反馈", group = "反馈模式"), choices(checkBox = true));
  parameter Real K_doppler = -0.0055
    "燃料多普勒对数常数（rho_D = K_doppler * ln(T_fuel / T_ref_fuel)，无量纲）[-]"
    annotation(Dialog(tab = "反应性反馈", group = "燃料反馈"));
  parameter Real alpha_fuel_ax(unit = "1/K") = -0.40e-5
    "燃料柱轴向热膨胀反馈系数 [1/K]"
    annotation(Dialog(tab = "反应性反馈", group = "燃料反馈"));
  parameter Real alpha_clad(unit = "1/K") = -0.15e-5
    "燃料包壳热膨胀与钠排挤反应性反馈系数 [1/K]"
    annotation(Dialog(tab = "反应性反馈", group = "燃料反馈"));
  parameter Real alpha_coolant(unit = "1/K") = -0.60e-5
    "冷却剂钠密度与能谱温度反馈系数 [1/K]"
    annotation(Dialog(tab = "反应性反馈", group = "冷却剂与结构反馈"));
  parameter Real alpha_grid(unit = "1/K") = -1.55e-5
    "下栅板联箱径向热膨胀反馈系数 [1/K]"
    annotation(Dialog(tab = "反应性反馈", group = "冷却剂与结构反馈"));
  parameter Real alpha_bow(unit = "1/K") = -0.40e-5
    "燃料组件盒轴向温升梯度驱动弯曲反馈系数（全堆等温升时贡献为 0）[1/K]"
    annotation(Dialog(tab = "反应性反馈", group = "冷却剂与结构反馈"));
  parameter Real alpha_CRDL(unit = "1/K") = -0.23e-5
    "控制棒驱动线相对热膨胀反馈系数 [1/K]"
    annotation(Dialog(tab = "反应性反馈", group = "冷却剂与结构反馈"));

  parameter SI.Time tau_grid(min = 1e-3) = 10.0
    "下栅板联箱热膨胀一阶惯性时间常数 [s]"
    annotation(Dialog(tab = "反应性反馈", group = "结构热惯性"));
  parameter SI.Time tau_CRDL(min = 1e-3) = 20.0
    "控制棒驱动线热膨胀一阶惯性时间常数 [s]"
    annotation(Dialog(tab = "反应性反馈", group = "结构热惯性"));

  parameter SI.Temperature T_ref_fuel(min = 250.0) = 1090.0
    "燃料额定参考有效温度 [K]"
    annotation(Dialog(tab = "反应性反馈", group = "参考温度"));
  parameter SI.Temperature T_ref_clad(min = 250.0) = 785.0
    "燃料包壳额定参考有效温度 [K]"
    annotation(Dialog(tab = "反应性反馈", group = "参考温度"));
  parameter SI.Temperature T_ref_coolant(min = 250.0) = 768.15
    "冷却剂额定参考有效温度（495 ℃）[K]"
    annotation(Dialog(tab = "反应性反馈", group = "参考温度"));
  parameter SI.Temperature T_ref_core_in(min = 250.0) = 713.15
    "堆芯入口额定参考钠温（440 ℃）[K]"
    annotation(Dialog(tab = "反应性反馈", group = "参考温度"));
  parameter SI.Temperature T_ref_core_out(min = 250.0) = 823.15
    "堆芯出口额定参考钠温（550 ℃）[K]"
    annotation(Dialog(tab = "反应性反馈", group = "参考温度"));

  //===========================================================================
  // 停堆衰变热参数（仅在 use_DecayHeat=true 且 time >= t_scram 后平滑激活）
  //===========================================================================
  parameter Boolean use_DecayHeat = false
    "true=启用停堆后衰变热；false=正常运行仅计裂变与外源功率"
    annotation(Dialog(tab = "衰变热", group = "控制"), choices(checkBox = true));
  parameter SI.Time t_scram = 1.0e9
    "紧急停堆起始时刻（time < t_scram 时衰变热严格为 0，杜绝初始功率偏置）[s]"
    annotation(Dialog(tab = "衰变热", group = "停堆参数", enable = use_DecayHeat));
  parameter SI.Time T_op(min = 1.0) = 3000.0 * 24.0 * 3600.0
    "停堆前等效满功率运行累计时间 [s]"
    annotation(Dialog(tab = "衰变热", group = "停堆参数", enable = use_DecayHeat));
  parameter SI.Time t_ramp_decay(min = 1e-3) = 1.0
    "停堆瞬间衰变热切入平滑过渡时间 [s]"
    annotation(Dialog(tab = "衰变热", group = "停堆参数", enable = use_DecayHeat));

  //===========================================================================
  // 派生初值与汇总常量
  //===========================================================================
  parameter SI.Power Q_fission_start(min = 0.0) = Q_nominal
    "裂变功率初始状态值 [W]"
    annotation(Dialog(tab = "功率与通道", group = "初始化"));
  parameter SI.Temperature T_grid_lag_start(min = 250.0) = T_ref_core_in
    "下栅板联箱一阶热滞后初始有效温度 [K]"
    annotation(Dialog(tab = "反应性反馈", group = "初始化"));
  parameter SI.Temperature T_CRDL_lag_start(min = 250.0) = T_ref_core_out
    "控制棒驱动线一阶热滞后初始有效温度 [K]"
    annotation(Dialog(tab = "反应性反馈", group = "初始化"));

  final parameter Real Beta = sum(beta_i) "总有效缓发中子份额 [-]";
  parameter Real C_i_start[nI] =
    {beta_i[i] / (lambda_i[i] * Lambda) * Q_fission_start for i in 1:nI}
    "稳态功率当量先驱核浓度初值 [W]"
    annotation(Dialog(tab = "中子动力学", group = "初始化"));
  final parameter Real alpha_iso_total_pcm =
    1.0e5 * (K_doppler / T_ref_fuel + alpha_fuel_ax + alpha_clad + alpha_coolant + alpha_grid + alpha_CRDL)
    "额定参考态下全堆均匀等温总温度反应性系数（不含轴向温升梯度驱动的组件弯曲项）[pcm/K]";
  final parameter Real Q_to_flux_coeff =
    1.0 / (Sigma_f * V_core_cm3 * E_fission_MeV * 1.602176634e-13)
    "裂变功率至平均中子通量换算系数 [1/(W.cm2.s)]";

  //===========================================================================
  // 显式输入端口（双模式条件切换，100% 向后兼容）
  //===========================================================================
  Modelica.Blocks.Interfaces.RealInput Reactivity_CR
    "控制棒引入反应性（Δk/k）[-]"
    annotation(Placement(
      transformation(origin = {-110, 80}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {-110, 80}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Blocks.Interfaces.RealInput Reactivity_Other
    "其他外部扰动引入反应性（Δk/k）[-]"
    annotation(Placement(
      transformation(origin = {-110, 54}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {-110, 54}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Blocks.Interfaces.RealInput Q_in(unit = "W")
    "外部中子源等效热功率 [W]"
    annotation(Placement(
      transformation(origin = {0, 110}, extent = {{-12, -12}, {12, 12}}, rotation = 270),
      iconTransformation(origin = {0, 110}, extent = {{-12, -12}, {12, 12}}, rotation = 270)));
  Modelica.Blocks.Interfaces.RealInput T_fuel_eff(unit = "K") if not useLocalReactivitySum
    "燃料价值加权有效平均温度 [K]"
    annotation(Placement(
      transformation(origin = {-110, 26}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {-110, 26}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Blocks.Interfaces.RealInput T_clad_eff(unit = "K") if not useLocalReactivitySum
    "燃料包壳价值加权有效平均温度 [K]"
    annotation(Placement(
      transformation(origin = {-110, 0}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {-110, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Blocks.Interfaces.RealInput T_cool_eff(unit = "K") if not useLocalReactivitySum
    "堆芯冷却剂价值加权有效平均温度 [K]"
    annotation(Placement(
      transformation(origin = {-110, -26}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {-110, -26}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Blocks.Interfaces.RealInput rho_local_ch[nChannels] if useLocalReactivitySum
    "各发热通道局部反应性贡献输入矢量（Δk/k）[-]"
    annotation(Placement(
      transformation(origin = {-110, 0}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {-110, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Blocks.Interfaces.RealInput T_core_in(unit = "K")
    "堆芯入口冷却剂温度 [K]"
    annotation(Placement(
      transformation(origin = {-110, -54}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {-110, -54}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Blocks.Interfaces.RealInput T_core_out(unit = "K")
    "堆芯出口冷却剂温度 [K]"
    annotation(Placement(
      transformation(origin = {-110, -80}, extent = {{-10, -10}, {10, 10}}),
      iconTransformation(origin = {-110, -80}, extent = {{-10, -10}, {10, 10}})));

  //===========================================================================
  // 显式输出端口（含多通道矢量热功率 Q_ch[nChannels]）
  //===========================================================================
  Modelica.Blocks.Interfaces.RealOutput Q_total(unit = "W", start = Q_nominal)
    "反应堆总输出热功率 [W]"
    annotation(Placement(
      transformation(origin = {110, 75}, extent = {{-12, -12}, {12, 12}}),
      iconTransformation(origin = {110, 75}, extent = {{-12, -12}, {12, 12}})));
  Modelica.Blocks.Interfaces.RealOutput Q_fission_out(unit = "W", start = Q_nominal)
    "反应堆裂变热功率输出 [W]"
    annotation(Placement(
      transformation(origin = {110, 45}, extent = {{-12, -12}, {12, 12}}),
      iconTransformation(origin = {110, 45}, extent = {{-12, -12}, {12, 12}})));
  Modelica.Blocks.Interfaces.RealOutput Q_decay_out(unit = "W", start = 0.0)
    "反应堆停堆衰变热功率输出 [W]"
    annotation(Placement(
      transformation(origin = {110, 15}, extent = {{-12, -12}, {12, 12}}),
      iconTransformation(origin = {110, 15}, extent = {{-12, -12}, {12, 12}})));
  Modelica.Blocks.Interfaces.RealOutput Q_ch[nChannels](each unit = "W")
    "各发热通道热功率矢量输出（显式连接各通道燃料棒 Q_channel）[W]"
    annotation(Placement(
      transformation(origin = {110, -20}, extent = {{-12, -12}, {12, 12}}),
      iconTransformation(origin = {110, -20}, extent = {{-12, -12}, {12, 12}})));
  Modelica.Blocks.Interfaces.RealOutput Reactivity_Total_out
    "反应堆净总反应性输出（Δk/k）[-]"
    annotation(Placement(
      transformation(origin = {110, -55}, extent = {{-12, -12}, {12, 12}}),
      iconTransformation(origin = {110, -55}, extent = {{-12, -12}, {12, 12}})));
  Modelica.Blocks.Interfaces.RealOutput flux_avg(unit = "1/(cm2.s)")
    "堆芯平均中子通量 [1/(cm2.s)]"
    annotation(Placement(
      transformation(origin = {110, -85}, extent = {{-12, -12}, {12, 12}}),
      iconTransformation(origin = {110, -85}, extent = {{-12, -12}, {12, 12}})));

  //===========================================================================
  // 动态状态变量与分项反馈诊断量
  //===========================================================================
  SI.Power Q_fission(start = Q_fission_start, fixed = true)
    "反应堆裂变功率主状态（fixed=true 防收敛至零解；闭环接入 PID 时须设 PID initType=NoInit）[W]";
  Real C_i[nI](start = C_i_start, each fixed = true)
    "各组功率当量缓发中子先驱核浓度 [W]";
  SI.Temperature T_grid_lag(start = T_grid_lag_start, fixed = true)
    "下栅板联箱一阶热滞后有效温度 [K]";
  SI.Temperature T_CRDL_lag(start = T_CRDL_lag_start, fixed = true)
    "控制棒驱动线一阶热滞后有效温度 [K]";

  SI.Power Q_decay "停堆衰变热功率 [W]";
  Real P_rel "归一化相对功率 Q_total / Q_nominal [-]";
  Real Reactivity_Doppler "燃料多普勒反应性反馈（Δk/k）[-]";
  Real Reactivity_FuelAx "燃料轴向膨胀反应性反馈（Δk/k）[-]";
  Real Reactivity_Clad "燃料包壳热膨胀与钠排挤反应性反馈（Δk/k）[-]";
  Real Reactivity_Coolant "冷却剂温度反应性反馈（Δk/k）[-]";
  Real Reactivity_LocalChannels "通道内燃料/包壳/冷却剂反应性反馈汇总（Δk/k）[-]";
  Real Reactivity_Grid "下栅板径向膨胀反应性反馈（Δk/k）[-]";
  Real Reactivity_Bow "组件弯曲径向膨胀反应性反馈（轴向温升梯度驱动，Δk/k）[-]";
  Real Reactivity_CRDL "控制棒驱动线膨胀反应性反馈（Δk/k）[-]";
  Real Reactivity_Feedback "七分项温度与结构反应性反馈总和（Δk/k）[-]";
  Real Reactivity_Total "总净反应性（Δk/k）[-]";
  Real Reactivity_Total_pcm "总净反应性 [pcm]";
  Real Reactivity_Total_dollar "总净反应性 [$]";

protected
  SI.Time t_after_scram "停堆后经过时间 [s]";
  Real w_scram "停堆衰变热平滑激活权重 [-]";
  Real f_decay_raw "停堆衰变热相对额定功率份额 [-]";

equation
  assert(abs(sum(powerFractions) - 1.0) < 1e-5,
    "PointKineticsFastU235: powerFractions 各通道功率份额之和必须等于 1",
    level = AssertionLevel.error);

  // 1. 结构热膨胀一阶惯性滞后
  der(T_grid_lag) = (T_core_in - T_grid_lag) / tau_grid;
  der(T_CRDL_lag) = (T_core_out - T_CRDL_lag) / tau_CRDL;

  // 2. 七分项物理独立反应性反馈计算（双模式零重复计数）
  if useLocalReactivitySum then
    Reactivity_Doppler = 0.0;
    Reactivity_FuelAx = 0.0;
    Reactivity_Clad = 0.0;
    Reactivity_Coolant = 0.0;
    Reactivity_LocalChannels = sum(rho_local_ch);
  else
    Reactivity_Doppler = K_doppler * Modelica.Math.log(max(T_fuel_eff, 250.0) / T_ref_fuel);
    Reactivity_FuelAx = alpha_fuel_ax * (T_fuel_eff - T_ref_fuel);
    Reactivity_Clad = alpha_clad * (T_clad_eff - T_ref_clad);
    Reactivity_Coolant = alpha_coolant * (T_cool_eff - T_ref_coolant);
    Reactivity_LocalChannels =
      Reactivity_Doppler + Reactivity_FuelAx + Reactivity_Clad + Reactivity_Coolant;
  end if;

  Reactivity_Grid = alpha_grid * (T_grid_lag - T_ref_core_in);
  Reactivity_Bow = alpha_bow * ((T_core_out - T_core_in) - (T_ref_core_out - T_ref_core_in));
  Reactivity_CRDL = alpha_CRDL * (T_CRDL_lag - T_ref_core_out);

  Reactivity_Feedback =
    Reactivity_LocalChannels + Reactivity_Grid + Reactivity_Bow + Reactivity_CRDL;
  Reactivity_Total = Reactivity_Feedback + Reactivity_CR + Reactivity_Other;
  Reactivity_Total_pcm = Reactivity_Total * 1.0e5;
  Reactivity_Total_dollar = Reactivity_Total / Beta;

  // 3. 六组缓发中子点堆动力学方程（功率当量形式）
  der(Q_fission) = ((Reactivity_Total - Beta) / Lambda) * Q_fission + sum(lambda_i .* C_i);
  for i in 1:nI loop
    der(C_i[i]) = (beta_i[i] / Lambda) * Q_fission - lambda_i[i] * C_i[i];
  end for;

  // 4. 停堆后衰变热（按 t - t_scram 平滑激活，杜绝正常运行 t=0 偏置）
  t_after_scram = noEvent(max(0.0, time - t_scram));
  w_scram = noEvent(min(1.0, max(0.0, (time - t_scram) / t_ramp_decay)));
  f_decay_raw = 0.1 * (
    (t_after_scram + 10.0) ^ (-0.2)
    - (t_after_scram + T_op + 10.0) ^ (-0.2)
    + 0.87 * (t_after_scram + T_op + 2.0e7) ^ (-0.2)
    - 0.87 * (t_after_scram + 2.0e7) ^ (-0.2));
  Q_decay = if use_DecayHeat then w_scram * max(f_decay_raw, 0.0) * Q_nominal else 0.0;

  // 5. 总功率、通量与多通道矢量功率输出
  Q_total = Q_fission + Q_decay + Q_in;
  Q_fission_out = Q_fission;
  Q_decay_out = Q_decay;
  Reactivity_Total_out = Reactivity_Total;
  P_rel = Q_total / Q_nominal;
  flux_avg = Q_fission * Q_to_flux_coeff;

  for k in 1:nChannels loop
    Q_ch[k] = Q_total * powerFractions[k];
  end for;

  annotation(
    __MWORKS(version = "26.6.0"),
    defaultComponentName = "pointKineticsFast",
    Diagram(coordinateSystem(preserveAspectRatio = false, extent = {{-100, -100}, {100, 100}})),
    Icon(
      coordinateSystem(preserveAspectRatio = false, extent = {{-100, -100}, {100, 100}}),
      graphics = {
        Rectangle(
          extent = {{-100, 100}, {100, -100}},
          lineColor = {0, 40, 120},
          lineThickness = 0.75,
          fillColor = {245, 249, 255},
          fillPattern = FillPattern.Solid),
        Ellipse(
          extent = {{-36, 36}, {36, -36}},
          lineColor = {0, 80, 180},
          fillColor = {220, 236, 255},
          fillPattern = FillPattern.Solid),
        Ellipse(
          extent = {{-12, 12}, {12, -12}},
          lineColor = {180, 30, 20},
          fillColor = {230, 80, 50},
          fillPattern = FillPattern.Solid),
        Text(
          extent = {{-96, 86}, {96, 62}},
          lineColor = {0, 40, 120},
          textString = "Fast PK U235"),
        Text(
          extent = {{-96, -64}, {96, -88}},
          lineColor = {0, 0, 128},
          textString = "%name")}),
    Documentation(info = "<html>
<h4>模型功能</h4>
<p>面向高浓铀氧化物小型钠冷快堆的六组缓发中子点堆动力学模型，集成七分项物理独立温度/结构膨胀反应性反馈、
任意多通道热功率矢量输出与修正后的停堆衰变热开关。</p>
<ul>
<li><b>快谱参数</b>：采用快裂变六组缓发中子参数与快中子瞬发代时间，避免热堆参数失真；</li>
<li><b>七分项独立反馈</b>：显式分解燃料对数多普勒、燃料轴向膨胀、燃料包壳热膨胀与钠排挤、冷却剂钠密度、下栅板径向膨胀（含热惯性滞后）、堆芯轴向温升梯度驱动的组件弯曲（等温升贡献为 0）及控制棒驱动线膨胀（含热惯性滞后），杜绝重复计数，全部系数可参数化；</li>
<li><b>衰变热与初始化安全</b>：仅在 <code>use_DecayHeat = true</code> 且 <code>time &gt;= t_scram</code> 后按 <code>time - t_scram</code> 平滑激活；<code>Q_fission</code> 固定额定初值，接入闭环控制器时须设置控制器 <code>initType = NoInit</code>。</li>
</ul>
</html>"));
end PointKineticsFastU235;
