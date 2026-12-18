# AutoProcess 模块开发与集成追踪表

> 每次完成新模块或修改模块接口后，请同步更新本表状态与接口摘要，方便最终集成会话一次性串联。

## 模块状态总览

| 编号 | 模块名称 | 状态 | 入口脚本 | 说明文档 | 关键输入 | 关键输出 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 01 | Excel 标定数据整理 | 待开始 | - | [01_excel_clean.md](./modules/01_excel_clean.md)（待建） | 原始标定 Excel | 整理后 Excel / 中间表 |
| 02 | MATLAB 曲线拟合与 Id/Iq 计算 | 待开始 | - | [02_matlab_calc.md](./modules/02_matlab_calc.md)（待建） | 整理后标定数据 | 拟合参数 & Id/Iq 电流表 |
| 03 | Python 自动画图 | 待开始 | - | [03_python_plot.md](./modules/03_python_plot.md)（待建） | MAP / 整理后数据 | 图表文件（及可选回写） |
| 04 | `.h` 文件写入与配置修改 | 待开始 | - | [04_header_update.md](./modules/04_header_update.md)（待建） | 计算结果 & 配置 | 更新后的 `.h` 文件 |
| 05 | 总控流水线集成（+ 可选 GUI） | 原型中（Web 已接入 06） | `src/web/server.py` | [05_web_gui.md](./modules/05_web_gui.md) | `config.yaml` / `.xlsx` | Web 工作台（已接 06，待接 01~04） |
| 06 | Excel 零位数据线性拟合 | 已完成 | `src/zero_position_fit.py` | [06_zero_position_fit.md](./modules/06_zero_position_fit.md) | Excel `零位` 表（`转速`, `零位`） | `k`, `b`, 拟合优度 & `work/zero_position_fit.json` |

---

## 集成联调待办记录

- [ ] 确认各模块间中间文件目录（`work/`）与命名规范
- [ ] 确认全局配置文件 `config.yaml` 字段清单
- [ ] 端到端全流程回归验证（以基准数据验证最终 `.h` 与图表输出）
