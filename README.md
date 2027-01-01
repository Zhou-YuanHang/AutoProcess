# IdqTableMaker.m 说明文档

[`IdqTableMaker.m`](./IdqTableMaker.m) 是一个基于 MATLAB 的电机台架标定数据处理脚本，用于读取 Excel 标定数据、执行零位拟合与摩擦扭矩补偿、校验并插值生成规则网格的 Id/Iq 查表，并导出为 C 数组格式的文本文件（`IdqTable_Output.txt`）。

## 运行环境

- MATLAB（仅使用基础函数：`readtable`、`detectImportOptions`、`polyfit`、`interp1`、`accumarray`、`listdlg`、`uigetfile` 等，无需额外工具箱）

## 使用步骤

1. 将待处理的 Excel 文件（`.xlsx` / `.xls`）放在脚本所在目录（或任意可通过弹窗选择的位置）。
2. 在 MATLAB 中运行 `IdqTableMaker.m`。
3. 在文件选择弹窗中选取目标 Excel 文件（默认定位到目录下首个非临时锁文件 `~$` 的 `.xlsx`）。
4. 在工作表多选弹窗中选择需要读取的 Sheet（默认预选索引为 `[4, 8]`，更换不同工作表顺序的文件时请手动确认）。
5. 查看命令行输出的零位拟合指标、摩擦扭矩、校验结果与维度摘要，并在脚本目录获取生成的 `IdqTable_Output.txt`。

## 参数配置

脚本顶部可按电机规格修改以下参数：

```matlab
powerSet = 21;                          % 额定/目标功率 (kW)
torqueSet = 87;                         % 目标最大扭矩 (Nm)
torqueStep = 2;                         % 扭矩查表步长 (Nm)
speedStep = 400;                        % 转速查表步长 (rpm)
speedSet = 8000;                        % 目标最高转速 (rpm)
torqueCompensate = 1;                   % 默认摩擦扭矩补偿值 (Nm)
useInitialTorqueCompensate = false;     % false：使用反电动势数据计算；true：使用上面默认值
outPutFileName = "IdqTable_Output.txt"; % 输出文件名（保存在脚本同级目录）
```

Excel 标定表名称匹配列表：

```matlab
calibrationSheet = ["标定数据整理", "Map数据整理", "MAP数据整理"];
```

## 输入 Sheet 要求

| Sheet 名称 | 是否必选 | 数据格式要求 |
| --- | --- | --- |
| `标定数据整理` / `Map数据整理` / `MAP数据整理` | **必选** | 需包含 `电机转速`、`Id`、`Iq`、`AVL扭矩` 列，不允许存在空行或 `NaN`。脚本内部将转速按 `100 rpm` 取整，`Id`/`Iq` 取绝对值并 `÷ 10`，`AVL扭矩` `÷ 10` |
| `反电动势` | 可选 | 第 1 行为列名（需包含 `SPEED`、`TORQUE`），第 2 行为单位，第 3 行起为数据；用于计算 `torqueCompensate` 及输出 `cogging_torque` 表 |
| `零位` | 可选 | 需包含 `转速`、`零位` 列；用于一阶线性拟合与绘图 |

## 处理流程

1. **定位脚本与输出路径**：获取脚本所在目录并切换工作目录，设置输出文件路径。
2. **零位线性拟合**（可选）：若选中 `零位` Sheet，过滤 `NaN` 后做一阶 `polyfit` 线性拟合，在命令行打印拟合公式、`R^2` 与 `RMSE`，并绘制实测散点与拟合直线。
3. **摩擦扭矩提取与补偿计算**（可选）：若选中 `反电动势` Sheet，读取 `SPEED` 与 `abs(TORQUE)`（`|SPEED| < 50` 视为 `0 rpm`），过滤 `NaN` 后对齐打印；当 `useInitialTorqueCompensate == false` 时，按 `round((max + min) / 2)` 更新 `torqueCompensate`。
4. **标定数据校验**：
   - 检查空行或 `NaN` 缺失值，发现则打印行号并结束。
   - 按转速分组，使用 `unique` + `accumarray` 检测原始 `AVL扭矩` 重复值；若存在重复，打印对应 **Excel 行号** 并报错中止。
5. **首点覆盖与扭矩补偿**：将 `400:speedStep:speedSet` 各转速阶梯首次出现的 `AVL扭矩` 置为 `-torqueCompensate`，再整体加上 `torqueCompensate`。
6. **网格插值与外特性限幅**：
   - `torqueGridMax = floor(torqueSet / torqueStep) * torqueStep`（例如 `torqueSet=87, torqueStep=2` 时为 `86 Nm`，共 44 列；代码中保留了切换为 `ceil` 的分支）。
   - 逐转速计算功率限幅 `powerSet * 9550 / curSpeed` 与 `torqueSet` 的最小值作为最大有效扭矩 `torqueMax`。
   - 对每档转速执行 `interp1(..., 'linear', 'extrap')` 插值到 `0:torqueStep:torqueEnd`，超出部分保持末值填充至 `torqueGridMax`。
7. **末档转速线性外推对齐**：若最高转速不是 `speedStep` 的整数倍且至少有 2 档数据，则按最后两档的真实间隔 `deltaSpeed` 线性外推对齐到下一规则转速点。
8. **缩放取整与导出**：
   - `idTableOut = ceil(idTable .* 10)`（向上取整）
   - `iqTableOut = floor(iqTable .* 10)`（向下取整）
   - `extraCharTableOut = floor(extraCharTable .* 10)`（向下取整）
   - 以覆盖模式（`'w'`）写入 `IdqTable_Output.txt`。

## 输出内容（`IdqTable_Output.txt`）

采用 C 语言数组初始化格式输出以下内容：

- `//iq_table`：q 轴电流二维表（×10，低速缺失前导档位用最低实测档填充）
- `//id_table`：d 轴电流二维表（×10，结构同上）
- `//speed_table` / `//max_torque_table`：`0:speedStep:speedTable(end)` 对应的外特性最大扭矩表（×10，四舍五入）
- `//cogging_torque_speed` / `//cogging_torque`：摩擦/拖拽扭矩表（×10，四舍五入；仅在读取 `反电动势` Sheet 时输出）
- 末尾输出 `转速数组数` 与 `转矩数组数` 维度摘要
