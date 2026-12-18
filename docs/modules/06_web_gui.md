# 模块 06（原型）：Web GUI 工作台 (`src/web`)

## 1. 模块职责与入口

- **职责**：提供基于浏览器的本地 Web GUI 工作台原型，通过本地 Python HTTP 服务调用各业务模块，当前已接入**模块 01（零位数据线性拟合）**，并为模块 02~05 预留了左侧导航与路由扩展槽位。
- **后端服务入口**：`src/web/server.py`（静态资源位于 `src/web/static/`）
- **核心函数**：
  ```python
  create_server(host: str = "127.0.0.1", port: int = 8765) -> ThreadingHTTPServer
  ```
- **一键启动脚本**：`start_gui.bat`（双击即可启动服务并自动打开浏览器）
- **命令行启动**：
  ```powershell
  D:\SoftwareInstallation\Python3147\python.exe src/web/server.py
  # 或指定端口且不自动拉起浏览器：
  D:\SoftwareInstallation\Python3147\python.exe -m src.web.server --port 8765 --no-browser
  ```

---

## 2. 输入契约

- **HTTP 接口**：
  - `GET /api/health`：健康检查。
  - `GET /api/modules`：返回已注册模块元数据列表。
  - `GET /api/files`：扫描项目根目录及 `work/uploads/` 下的 `.xlsx` 文件。
  - `GET /api/excel/metadata?path=<excel_path>&sheet=<optional_sheet>`：读取指定 Excel 的所有工作表名及目标工作表表头列名（用于前端下拉联动）。
  - `POST /api/upload`：接收 `{ filename, content_base64 }`，将 `.xlsx` 保存到 `work/uploads/`。
  - `POST /api/zero-position/fit`：接收 `{ input_excel, sheet_name, x_col, y_col, save_json }`，内部调用 `src/zero_position_fit.py` 执行计算。
  - `GET /api/download?path=<rel_path>`：下载 `work/` 或 `output/` 下的生成产物（禁止越权访问其他目录）。

---

## 3. 输出契约

- **前端交互展示**：
  - 拟合公式 `y = k * x + b`（支持一键复制 `公式` / `k` / `b`）。
  - 拟合优度指标卡片（`k`、`b`、`R^2`、`RMSE`、`SSE`、`最大绝对误差`、`有效点数`）。
  - 离线交互式 SVG 图表：**拟合曲线与实测散点图**、**残差分布图**（支持悬停提示）。
  - 逐点明细表与产物下载链接（`work/zero_position_fit.json`）。

---

## 4. 运行环境与依赖

- **Python 解释器**：`D:\SoftwareInstallation\Python3147\python.exe`（Python 3.14）
- **Web 框架依赖**：**零额外第三方 Web 框架依赖**，直接使用 Python 标准库 `http.server.ThreadingHTTPServer`；业务计算复用 `src/zero_position_fit.py`（依赖 `openpyxl`、`numpy`）。

---

## 5. 关键逻辑与可配置项

- **启动参数**：`--host`（默认 `127.0.0.1`）、`--port`（默认 `8765`）、`--no-browser`。
- **扩展方式**：新增模块时，在 `src/web/server.py` 的 `MODULES_META` 注册模块并在 `do_POST` 添加对应路由，同时在前端 `index.html` / `app.js` 增加对应视图即可；后续如需要异步任务队列或 WebSocket 实时日志，可平滑迁移至 FastAPI。

---

## 6. 验证记录与注意事项

- **验证方式**：使用 `D:\SoftwareInstallation\Python3147\python.exe` 启动 `create_server(port=0)`，对 `/`、`/api/health`、`/api/files`、`/api/zero-position/fit`（输入 `15570kds.xlsx`，开启 `save_json` 与 `save_excel`）及 `/api/download?path=work/zero_position_fit.json` 进行端到端请求校验。
- **验证结果**：全部返回 `200 OK`，拟合结果 `k = -0.030026`、`b = 2405.610526`、`R^2 = 0.999761`、`count = 20`，产物正常生成并可下载。
