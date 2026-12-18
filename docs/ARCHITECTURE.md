# AutoProcess 项目架构与开发约定

> 本文档为 `AutoProcess`（电机标定数据自动化处理流水线）的全局架构与跨会话协作约定。所有新开会话在开发或修改任何模块前，应先阅读本文档及 [INTEGRATION_CHECKLIST.md](./INTEGRATION_CHECKLIST.md)。

---

## 1. 总体架构

本项目采用 **“Python 主控编排 + MATLAB 专项数值计算”** 的分阶段管线（Pipeline）架构：

1. **分模块独立开发与验证**：每个功能模块先独立开发、测试并对齐手工结果。
2. **最终统一集成**：各模块通过标准化的中间数据格式与统一入口（CLI + 配置文件，后续按需封装轻量 GUI）串联。
3. **规则配置化**：路径、表格映射、`.h` 变量名与替换标记统一收敛到配置文件，避免硬编码。

```text
原始 Excel (.xlsx)
   │
   ├──▶ [模块 01: Python] Excel 零位数据线性拟合
   │
   ▼  [模块 02: Python] Excel 标定数据清洗与整理
   │
   ▼  [模块 03: MATLAB -batch] 曲线拟合 + Id/Iq 电流表计算
   │
   ├──▶ [模块 04: Python] 绘图（MAP 图 / 特性曲线等）
   │
   └──▶ [模块 05: Python] 更新目标 .h 头文件数组与配置宏
```

---

## 2. 推荐目录结构

```text
AutoProcess/
├── AGENTS.md                        # 项目级会话约定（新会话自动感知）
├── config.yaml                      # 全局配置文件（最终集成时统一收口）
├── docs/
│   ├── ARCHITECTURE.md              # 本文档：全局架构与约定
│   ├── INTEGRATION_CHECKLIST.md     # 模块开发与集成进度追踪表
│   └── modules/                     # 各模块独立说明文档
│       ├── 01_zero_position_fit.md
│       ├── 02_excel_clean.md
│       ├── 03_matlab_calc.md
│       ├── 04_python_plot.md
│       ├── 05_header_update.md
│       └── 06_web_gui.md
├── src/                             # Python 源码（按模块划分）
├── matlab/                          # MATLAB .m 算法脚本
├── work/                            # 运行期中间产物（CSV / MAT / JSON 等，按需清理）
└── output/                          # 最终输出（整理后 Excel / 图表 / 生成片段等）
```

---

## 3. 运行环境约定

- **Python 解释器（含 `pandas` / `openpyxl` / `numpy`）**：
  `D:\SoftwareInstallation\Python3147\python.exe`
  > 注意：系统默认 `PATH` 中的 `python` 可能指向 MSYS2 环境，运行项目脚本时请显式使用上述路径或项目虚拟环境。
- **MATLAB**：
  `E:\MATLAB\R2024b\bin\matlab.exe`（集成时通过 `matlab -batch "..."` 无头调用）

---

## 4. 模块接口与文档约定

### 4.1 代码接口约定
- 每个 Python 模块尽量提供清晰的主函数入口（如 `run(config: dict, context: dict) -> dict`）以及可独立运行的 `if __name__ == "__main__":` / CLI 入口，方便单模块测试与后期编排。
- MATLAB 脚本应做到**输入输出与 Excel/C 头文件格式解耦**：仅接收标准中间文件（如 `.csv` / `.mat`）和参数，输出标准结果文件（`.csv` / `.mat` / `.json`）。

### 4.2 模块说明文档模板（强制）
每完成或更新一个模块，必须在 `docs/modules/xx_<name>.md` 中记录以下 6 项内容，并同步更新 `docs/INTEGRATION_CHECKLIST.md`：

1. **模块职责与入口**：脚本路径、主函数签名、命令行调用方式及参数说明。
2. **输入契约**：依赖的文件路径、工作表/列名、数据类型、单位与前置条件。
3. **输出契约**：产物路径、数据格式、字段定义与返回状态。
4. **运行环境与依赖**：Python/MATLAB 版本及所需第三方包/工具箱。
5. **关键逻辑与可配置项**：核心算法/清洗规则、需要收敛到 `config.yaml` 的参数清单。
6. **验证记录与注意事项**：测试样本、验证结果、已知边界情况与待联调项。
