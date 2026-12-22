---
name: sysplorer-modelica-workflow
description: >-
  Runbook and troubleshooting guide for MWORKS / Sysplorer 2026b Modelica development,
  long-running simulations, headless diagram/icon visual verification, solver C-code
  bottleneck forensics, and Sysplorer 2026b compiler pitfalls. Use when compiling,
  simulating, profiling, debugging stalls, or visually inspecting icons/diagrams in
  SFR_Stirling or any MWORKS Modelica library.
---

# Sysplorer 2026b Modelica 开发、长仿真与排障手册

## 1. 安全重载与批量校验流程
- 对含手调 GUI 布局的模型，**禁止**使用 `check_model(reload_mo_path=...)`（可能触发 `smart_layout` 破坏布局）。
- 标准三步：
  1. `session_manager(action="probe")` 复用已打开 GUI；
  2. `model_manager(action="unload", model_name="SFR_Stirling")` → `model_manager(action="load_file", file_path="E:\\Modelica Code\\MWORKS\\SFR_Stirling\\package.mo", skip_if_unchanged=false)`；
  3. `check_model(model_names=[...], stop_on_error=false)`（注：含 `PartialMedium` 的抽象组件不可单独 check，须通过具体测试模型或系统模型检查）。

## 2. 长仿真防超时丢数据模板（`SimulateModelEx`）
凡预估耗时超过 2 分钟的仿真（如 `PrimaryLoop.v3` 3600 s）：
1. **必须关闭全部 9 项 `debug*` 日志**，防止 GUI `Settings.xml` 狂写数百 MB `SimulationDebugInfo.log` 拖死 IO；
2. **严禁在脚本末尾调用 `mp.RemoveResults()`**（MCP 客户端 3 min 超时后，后台子进程仍会跑完，若末尾自删结果会导致 `Result.msr` 丢失）；
3. **必须将耗时与关键读数写入 `scratch/*.txt`** 并填入 `payload.output_paths`。

```python
opts = {
    'startTime': 0.0, 'stopTime': 3600.0, 'interval': 1.0,
    'algorithm': 'Dassl', 'tolerance': 1e-4, 'storeEvent': False,
    'debugLinearSolution': False, 'debugLoggingDynamicStateSelection': False,
    'debugLoggingEventsDuringSimulation': False, 'debugLoggingNormalWarningMessage': False,
    'debugLoggingUserDefinedMsg': False, 'debugMixedIteration': False,
    'debugNonlinearIteration': False, 'debugNonlinearSolution': False,
    'debugNonlinearStatistic': False, 'debugSingularLinearSolution': False,
}
# 跑完后用 mp.GetVarValueAt 采样并写入 scratch/*.txt；待核验后再单独调 result_manager(action="remove_results")
```

## 3. 启动停滞与低速排障（C 源码法医法）
遇到仿真长时间停在 `Result.msr = 1.5~1.7 MB` 时，**先判真假停滞，再查根因**：
1. **看进程推进**：查 `MWSolver` 的 `CPU` 与 `WorkingSet64`（内存）。`SaveRealToDouble=true` 时，Sysplorer 需在内存攒满约 `50 MB`（~900 点）才首次刷盘，磁盘大小不动不代表卡死；若 `CPU` 或内存持续增长则耐心等待，**仅连续 180 s 无任何推进或日志狂飙时才精准终止 `MWSolver` 子进程**。
2. **查编译 vs 求解耗时**：读 `E:\Users\Admin\Documents\MWORKS\Simulation\MwSolver_*\build.log` 与 `<模型名>\mw_run_simulation.log.sync`。
3. **查状态维数与超大非线性代数环**：用 Python 扫描最新 `MwSolver_*\momodel.c` / `momodel2.c`：
   - 统计 `MWS_DECL_STATE`（连续状态数）；
   - 统计 `BEGIN_NONLINEAR_BLOCK(N)` 与 `SOLVE_NOJAC_NONLINEAR`（如并联变密度管道默认 `massDynamics=FixedInitial` 会耦出超大无雅可比块；若用户要求不改方程，优先用稳态初温 + 燃料棒解析抛物线初温 `Q_init > 0` 削减启动刚性）。

## 4. 原生无头导图视觉自检
涉及 `Icon` / `Diagram` / 端口改动后，直接用原生 API 导出 PNG 到 `scratch/` 并用 `read_file` 逐图实看：

```python
import mworks.sysplorer as mp
mp.ExportDiagram("SFR_Stirling.Structure.PrimaryLoop.v3", r"<scratch>\v3_diagram.png", 2400, 1400)
mp.ExportIcon("SFR_Stirling.Nuclear.CoreChannel", r"<scratch>\corechannel_icon.png", 800, 800)
```

自检清单：无图标/文字标签重叠、无斜线、数组端口 `FluidPorts_a/b` 横排上下边须设 `rotation=-90`、单输出端口朝左须设 `rotation=180`。

## 5. Sysplorer 2026b 编译器与建模避坑速查
1. **`Inline=true` 函数禁循环索引 `constant` 数组**：会导致静默数值缩水（如高斯求积丢权重），须手写展开为标量字面量。
2. **变物性导数契约防 `6180`**：带 `max`/`min` 的物性函数（如 `d_T`/`density_phX`）须显式附带 `annotation(derivative = ...)`；主泵锁流闭环下，并联支路管须设 `momentumDynamics = Dynamics.SteadyState` 防高指数求导。
3. **防 `Error 3085/3082` 与 `Error 100`**：禁把 `Real(intExpr)` 当函数调用，改用 `(intExpr * 1.0)`；禁止对 `StateSelect.never` 派生量写 `der(...)`，`massDynamics=SteadyState` 时能量方程直写 `M[i]*der(h[i])` 或 `M[i]*cp[i]*der(T[i])`。
4. **`pipe_upwind(N)` 维度**：含 `Nw = N - 1` 个体心控制体（末体即出口），均值分母取 `N - 1`。
