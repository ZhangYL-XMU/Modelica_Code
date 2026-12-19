within SFR_Stirling.Thermal.Wall.Materials;
partial package PartialWallMaterial
  "壁材物性接口（可替换包，零外部依赖）：提供温区/参考常量及 rho(T)、cp(T)、k(T)、Kint(T)、lambdaBar(Ta,Tb) 五个纯净内联函数"
  import SI = Modelica.Units.SI;

  //========= 有效温区与参考物性常量（子类用字面值覆写，保障 Sysplorer 编译期常量求值） =========
  constant SI.Temperature T_min = 300.0 "有效温度下限 [K]";
  constant SI.Temperature T_max = 1700.0 "有效温度上限 [K]";
  constant SI.Temperature T_ref = 773.15 "参考温度（用于固定质量参考密度与常物性模式，默认 500℃）[K]";
  constant SI.Temperature T_floor = 250.0 "负温/低温防零导热率伪根钳位下限 [K]";
  constant SI.Density rho_ref = 7735.304 "参考温度 T_ref 下的密度（字面常量）[kg/m3]";
  constant SI.SpecificHeatCapacity cp_ref = 565.602 "参考温度 T_ref 下的定压比热（字面常量）[J/(kg.K)]";
  constant SI.ThermalConductivity k_ref = 21.394 "参考温度 T_ref 下的热导率（字面常量）[W/(m.K)]";

  //========= 物性函数接口（严禁在函数体内调用 Streams.print） =========
  replaceable partial function rho
    "壁材密度 rho(T) [kg/m3]，T 单位 K"
    input SI.Temperature T;
    output SI.Density d;
  end rho;

  replaceable partial function cp
    "壁材定压比热容 cp(T) [J/(kg.K)]，T 单位 K"
    input SI.Temperature T;
    output SI.SpecificHeatCapacity c;
  end cp;

  replaceable partial function k
    "热导率 k(T) [W/(m.K)]，T 单位 K"
    input SI.Temperature T;
    output SI.ThermalConductivity lambda;
  end k;

  replaceable partial function Kint
    "积分热导率 Kint(T) = ∫_0^T k(T')dT' [W/m]，T 单位 K"
    input SI.Temperature T;
    output Real val(unit="W/m");
  end Kint;

  replaceable partial function lambdaBar
    "积分平均热导率 lambdaBar(Ta,Tb) = (Kint(Ta)-Kint(Tb))/(Ta-Tb) [W/(m.K)]，无除零奇异"
    input SI.Temperature Ta;
    input SI.Temperature Tb;
    output SI.ThermalConductivity val;
  end lambdaBar;

  annotation(
    __MWORKS(version="26.1.3"),
    Documentation(info="<html>
<h4>接口契约</h4>
<p>供 <code>SFR_Stirling.Thermal.Wall.PartialRadialWall</code> 及 <code>WallConduction</code> 的
<code>replaceable package Material</code> 使用，零外部库依赖（纯 MSL 4.0.0）。</p>
<ul>
<li>温度一律采用国际单位 <b>K</b>；</li>
<li><code>Kint(T) = ∫_0^T k(T') dT'</code>（W/m）；</li>
<li><code>lambdaBar(Ta, Tb) = (Kint(Ta) - Kint(Tb)) / (Ta - Tb)</code>（W/(m.K)），在 Ta=Tb 处解析光滑无除零奇异；</li>
<li>所有物性函数内置 <code>Ts = max(T, T_floor)</code> 下限钳位，防止初始化牛顿试探步落入负温区诱发零导热率伪根；</li>
<li>严禁在函数体内调用 <code>Modelica.Utilities.Streams.print</code>，保证符号求导与内联稳定。</li>
</ul>
</html>"));
end PartialWallMaterial;
