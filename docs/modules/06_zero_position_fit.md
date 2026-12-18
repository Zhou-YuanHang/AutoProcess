# 模块 06：Excel 零位数据线性拟合 (`zero_position_fit`)

## 1. 模块职责与入口

- **职责**：读取原始标定 Excel 中的零位数据表（`转速` 作为 $x$、`零位` 作为 $y$），使用最小二乘法拟合一阶线性模型 $y = kx + b$（等效于 MATLAB Curve Fitting App 中的 `Poly1`），输出斜率 `k`、截距 `b` 及拟合优度指标，并按需导出 JSON 中间文件或 Excel 残差表。
- **脚本路径**：`src/zero_position_fit.py`
- **主函数入口**：
  ```python
  run(config: dict[str, Any], context: dict[str, Any] | None = None) -> dict[str, Any]
  ```
- **命令行调用**：
  ```powershell
  # 仅在终端输出 k 和 b
  D:\SoftwareInstallation\Python3147\python.exe src/zero_position_fit.py 15570kds.xlsx

  # 同时输出中间 JSON（供下游模块消费）与 Excel 残差表
  D:\SoftwareInstallation\Python3147\python.exe src/zero_position_fit.py 15570kds.xlsx -w work -o output/zero_fit_result.xlsx
  ```
  - 位置参数 `input`：输入 Excel 路径（默认 `15570kds.xlsx`）
  - `-s, --sheet`：工作表名称（默认 `零位`）
  - `--x-col` / `--y-col`：X/Y 列名（默认 `转速` / `零位`）
  - `-w, --work-dir`：可选，输出 `zero_position_fit.json` 的目录
  - `-o, --output`：可选，导出拟合结果及逐点残差的 `.xlsx` 路径
  - `--precision`：终端显示小数位数（默认 `6`）

---

## 2. 输入契约

- **文件格式**：`.xlsx` Excel 工作簿（只读模式读取计算值 `data_only=True`）。
- **工作表与列**：
  - 默认工作表：`零位`
  - 必填列（在前 10 行表头中按名称自动定位，忽略首尾空白）：
    - `转速`（数值型，单位 `rpm`，作为自变量 $x$）
    - `零位`（数值型，编码器零位值，作为因变量 $y$）
- **前置条件**：过滤空行与非数值行后，有效 `(x, y)` 数据点不少于 2 个。

---

## 3. 输出契约

- **`run()` 返回字典**：
  ```json
  {
    "status": "ok",
    "k": -0.03002631578947386,
    "b": 2405.6105263157897,
    "r_squared": 0.9997610622527178,
    "rmse": 1.070661379463065,
    "sse": 22.92631578947508,
    "max_abs_error": 3.600000000000364,
    "count": 20,
    "artifacts": {
      "zero_position_json": "work/zero_position_fit.json",
      "zero_position_excel": "output/zero_fit_result.xlsx"
    }
  }
  ```
- **中间产物（当传入 `work_dir` 时）**：`<work_dir>/zero_position_fit.json`，包含来源信息、`k`、`b`、`r_squared`、`rmse`、`sse`、`max_abs_error`、`count`，供后续 `.h` 写入等模块使用。
- **可选导出表（当传入 `output_excel` 时）**：工作表 `零位拟合结果`，包含逐点 `转速`、`零位`、`拟合零位`、`残差(实测-拟合)` 及右侧拟合汇总参数。

---

## 4. 运行环境与依赖

- **Python 解释器**：`D:\SoftwareInstallation\Python3147\python.exe`（Python 3.14）
- **第三方依赖**：
  - `openpyxl`（已安装 `3.1.5`）
  - `numpy`（已安装 `2.5.4`）

---

## 5. 关键逻辑与可配置项

- **核心算法**：使用 `numpy.polyfit(x, y, 1)` 执行最小二乘一阶多项式拟合 $y = kx + b$，并计算 $R^2 = 1 - \text{SSE}/\text{SST}$、$\text{RMSE} = \sqrt{\text{SSE}/N}$ 与最大绝对误差。
- **需要收敛到 `config.yaml` 的配置项**：
  ```yaml
  zero_position:
    sheet: "零位"
    x_col: "转速"
    y_col: "零位"
    # output_excel: "output/zero_fit_result.xlsx"  # 可选
  ```
  以及全局公共配置 `input_excel`、`work_dir`。

---

## 6. 验证记录与注意事项

- **测试样本**：`15570kds.xlsx`（工作表 `零位`，共 20 个有效数据点，转速 `400 ~ 8000 rpm`）。
- **验证结果**：
  - `k = -0.03002631578947386`
  - `b = 2405.6105263157897`
  - `R^2 = 0.999761`、`RMSE = 1.0707`、`SSE = 22.9263`、`最大绝对误差 = 3.6000`
- **注意事项**：
  - 使用 `read_only=True` 读取原始 Excel，即使 Excel 当前在桌面端被打开也不会写入冲突。
  - 若未来需要直接将 `k`、`b` 写入目标 `.h` 头文件，可在总控集成阶段由模块 04 读取 `work/zero_position_fit.json`。
