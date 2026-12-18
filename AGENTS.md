# AutoProcess 项目级会话约定

本项目采用**分模块独立开发、最终统一集成**的推进方式（每个功能模块可能在不同会话中完成）。

## 所有会话必须遵守的规则

1. **先读上下文**：在开始开发、修改或集成任何模块前，先阅读 `docs/ARCHITECTURE.md` 和 `docs/INTEGRATION_CHECKLIST.md`（以及已有的 `docs/modules/*.md`）。
2. **固定运行环境**：
   - Python 使用 `D:\SoftwareInstallation\Python3147\python.exe`（已安装 `pandas`、`openpyxl`、`numpy`）。
   - MATLAB 使用 `E:\MATLAB\R2024b\bin\matlab.exe`。
3. **模块文档与过程记录（必须）**：
   - 每完成一个功能模块，必须在 `docs/modules/xx_<module_name>.md` 创建或更新对应的模块说明文档（包含：职责与入口、输入契约、输出契约、环境依赖、关键逻辑与配置项、验证记录）。
   - 同步更新 `docs/INTEGRATION_CHECKLIST.md` 中的模块状态、入口路径与输入输出摘要。
4. **保持可集成性**：模块间通过清晰的函数接口和标准中间文件（`work/`）解耦，避免把路径和业务参数写死在逻辑内部。
