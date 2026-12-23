# 建模文档索引（`SFR_Stirling`）

> **双轨基准说明（2026-12-23 更新）**：
> - **轨道 A（自主变物性演进主线，现行开发基线）**：`Sodium_IAEA` + `pipe_upwind` + 真实 316 壁面 `IHX` + `ElectromagneticPump_ALIP` + 平铺 5 通道 `PrimaryLoop.v3` + 守恒斯特林双核（`DA_Engine_v2` / `DA_Engine_Avg`）+ 物理耦合 `SecondLoop.v2` / `v2_Detail`（100% 零商业库 `TY*`、零 `TRANSFORM`、零源码引文）；
> - **轨道 B（硕士大论文定稿冻结白名单）**：`PrimaryLoop.v2`、`SecondLoop.v1`、`Closed.v4.Base`（及其 `PID`/`CR`/`flowDown`/`Sine`/`Trapezoid`/`ROM`/`Sine_ROM` 变体），对应全部 `.mo` 与文档均冻结保留作历史对照。

---

## 1 自主变物性演进主线（现行开发基线）

| 模型 / 模块 | 对应文档 | 核心内容 |
|---|---|---|
| **全库参数基准与文献总档** | [SFR_Stirling参数基准与文献引用说明.md](SFR_Stirling参数基准与文献引用说明.md) | 尹凯（2024a/b）第一基准、`Sodium_IAEA`/`UO2_IAEA`/绕丝传热压降/快谱点堆、`PrimaryLoop.v3` 方案 B、守恒斯特林双核与 `SecondLoop.v2` 验收总账及 36 条一手文献清单 |
| **一阶迎风管道与真实壁面 IHX** | [一阶迎风管道与IHX升级及PrimaryLoop_v4验证报告.md](一阶迎风管道与IHX升级及PrimaryLoop_v4验证报告.md)、[IHX与壁面_标定验证报告.md](IHX与壁面_标定验证报告.md) | `pipe_upwind`、`WeishachSmooth`、`WallConduction`（`Steel316_IAEA`）与 `IHX`（`L_total=4.65 m, N=40`）标定与低流消振验证 |
| **环形线性感应电磁泵 `ALIP`** | [ALIP电磁泵建模与验证报告.md](ALIP电磁泵建模与验证报告.md) | 等效电路 MHD 建模、`H-Q`/效率/温变/断电倒流 6 项单测与一/二回路双联配置选型 |
| **守恒斯特林双核与 `SecondLoop.v2`** | [守恒斯特林整机与SecondLoop_v2建模验证报告.md](二回路/守恒斯特林整机与SecondLoop_v2建模验证报告.md) | `DA_Gas_Dynamic_v2`、`CrankMechanism1D`、`PartialPowerConversion`、`DA_Engine_v2`/`DA_Engine_Avg`、`HeatPortManifold`、`SecondLoop.v2`/`v2_Detail` 实跑验收与冷启动盲审闭环 |

---

## 2 大论文定稿冻结基线（`Closed.v4.Base`）

| 冻结基线组件 | 对应文档 | 状态 |
|---|---|---|
| `Fluid.Pipes.pipe`、`HeatTransfer.core/circle` | [pipe组件说明.md](pipe组件说明.md) | 冻结基线 |
| `SpecifiedResistance` / `MixingVolume` / `ExpansionTank` / `HE1` / `PointKinetics` | [一回路标定与组件核对.md](一回路/一回路标定与组件核对.md)、[一回路工况与自稳.md](一回路/一回路工况与自稳.md) | 冻结基线 |
| `Stirling.StirlingEngine.DA_Engine`（含 `DA_Gas_Dynamic` + 4×`DA_Cylinder`） | [4缸双作用斯特林热机模型说明_DA_Engine_v3.md](二回路/4缸双作用斯特林热机模型说明_DA_Engine_v3.md)、[斯特林发动机标定记录.md](二回路/斯特林发动机标定记录.md) | 冻结基线 |
| 二回路 70% 流量工况 | [二回路工况_排热下降与流量70%.md](二回路/二回路工况_排热下降与流量70%.md) | 冻结基线 |
| 论文设计点 / 边界条件 / 差异口径 | [模型与论文口径对照.md](模型与论文口径对照.md) | 冻结参考 |

---

## 3 目录清单与归档说明

| 目录 | 定位 | 说明 |
|---|---|---|
| 根目录 | 全库权威基准与核心组件报告 | `README.md`、`SFR_Stirling参数基准与文献引用说明.md`、`一阶迎风管道与IHX升级及PrimaryLoop_v4验证报告.md`、`ALIP电磁泵建模与验证报告.md`、`IHX与壁面_标定验证报告.md`、`pipe组件说明.md`、`模型与论文口径对照.md` |
| `一回路/` | 冻结基线一回路验证档案 | `一回路标定与组件核对.md`、`一回路工况与自稳.md`、`点堆无PID自稳验证_20260907.png` |
| `二回路/` | 斯特林热机与二回路新/旧报告及结构图 | **新版**：`守恒斯特林整机与SecondLoop_v2建模验证报告.md`；**旧冻结**：`4缸双作用斯特林热机模型说明_DA_Engine_v3.md`、`斯特林发动机标定记录.md`、`二回路工况_排热下降与流量70%.md` 与结构示意图 |
| `_归档/` | 历史过程与早期审计文档 | 保存早期重构前的原始文档，供追溯旧数值，不删除亦不作为现行口径 |
| `../参考文献/` | 本地权威一手文献原文 | 尹凯×2、侯斌、田文静、张厚明、stirling-dymola×3、积分热导率摘录 |

## 4 维护约定

1. **源码零引文**：所有参考文献引用与依据统一归档至 `SFR_Stirling参数基准与文献引用说明.md`，严禁写入 `.mo` 代码与注释；
2. **双轨隔离**：严禁为演进新版本而改写冻结白名单模型及对应历史文档，新模型统一新建独立 `.mo` 与专章/专档；
3. **验证可追溯**：所有仿真验收数据须注明模型全名、仿真时长、取样区间与闭合误差，严禁保留过程脚本或临时文件于文档目录。
