"""
AutoProcess Web GUI 原型服务（基于 Python 标准库 ThreadingHTTPServer）。

启动方式：
  D:\\SoftwareInstallation\\Python3147\\python.exe src/web/server.py
  或
  D:\\SoftwareInstallation\\Python3147\\python.exe -m src.web.server --port 8000
"""

from __future__ import annotations

import argparse
import base64
import json
import mimetypes
import sys
import threading
import webbrowser
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Any
from urllib.parse import parse_qs, urlparse

import openpyxl

PROJECT_ROOT = Path(__file__).resolve().parents[2]
if str(PROJECT_ROOT) not in sys.path:
    sys.path.insert(0, str(PROJECT_ROOT))

from src.zero_position_fit import (  # noqa: E402
    fit_linear,
    load_xy_from_excel,
    save_result_to_json,
)

STATIC_DIR = Path(__file__).resolve().parent / "static"
WORK_DIR = PROJECT_ROOT / "work"
OUTPUT_DIR = PROJECT_ROOT / "output"
UPLOAD_DIR = WORK_DIR / "uploads"

MODULES_META = [
    {
        "id": "01",
        "name": "零位数据线性拟合",
        "status": "ready",
        "desc": "读取 Excel 零位表（转速-零位），拟合 y = k*x + b 并输出拟合优度与残差。",
    },
    {
        "id": "02",
        "name": "Excel 标定数据整理",
        "status": "planned",
        "desc": "原始标定 Excel 清洗与标准中间表生成（待开发）。",
    },
    {
        "id": "03",
        "name": "MATLAB 曲线拟合与 Id/Iq 计算",
        "status": "planned",
        "desc": "无头调用 MATLAB -batch 执行拟合与电流表计算（待开发）。",
    },
    {
        "id": "04",
        "name": "Python 自动画图",
        "status": "planned",
        "desc": "生成 MAP 图与特性曲线（待开发）。",
    },
    {
        "id": "05",
        "name": ".h 头文件更新",
        "status": "planned",
        "desc": "回写数组与配置宏到目标 C 头文件（待开发）。",
    },
]


def _resolve_workspace_path(raw_path: str) -> Path:
    """解析路径，相对路径默认基于项目根目录。"""
    p = Path(raw_path)
    if not p.is_absolute():
        p = PROJECT_ROOT / p
    return p.resolve()


def _is_within(path: Path, parent: Path) -> bool:
    try:
        path.relative_to(parent.resolve())
        return True
    except ValueError:
        return False


def _list_excel_files() -> list[str]:
    """扫描项目根目录及 work/uploads 下的 .xlsx 文件。"""
    candidates: list[Path] = []
    for folder in (PROJECT_ROOT, UPLOAD_DIR):
        if folder.exists():
            for item in sorted(folder.glob("*.xlsx")):
                if item.name.startswith("~$"):
                    continue
                candidates.append(item)
    return [str(p.relative_to(PROJECT_ROOT)).replace("\\", "/") for p in candidates]


def _extract_sheet_columns(ws: Any) -> list[str]:
    """从工作表前 10 行中提取最可能的表头列名列表（保持列顺序并去重）。"""
    best_row: list[str] = []
    best_score = -1
    for row_idx, row in enumerate(ws.iter_rows(values_only=True)):
        if row_idx > 10:
            break
        cells = [str(c).strip() if c is not None else "" for c in row]
        non_empty = [c for c in cells if c]
        if not non_empty:
            continue
        # 优先选择包含更多非纯数字文本单元格的行作为表头
        text_count = sum(1 for c in non_empty if not _is_number(c))
        score = text_count * 10 + len(non_empty)
        if score > best_score:
            best_score = score
            best_row = non_empty

    seen: set[str] = set()
    unique_cols: list[str] = []
    for col in best_row:
        if col not in seen:
            seen.add(col)
            unique_cols.append(col)
    return unique_cols


def _is_number(text: str) -> bool:
    try:
        float(text)
        return True
    except ValueError:
        return False


def _inspect_excel_metadata(
    excel_path: Path, requested_sheet: str | None = None
) -> dict[str, Any]:
    """读取 Excel 工作簿的所有工作表名称及目标工作表的列名。"""
    if not excel_path.exists():
        raise FileNotFoundError(f"找不到 Excel 文件: {excel_path}")

    wb = openpyxl.load_workbook(excel_path, read_only=True, data_only=True)
    try:
        sheets = list(wb.sheetnames)
        if not sheets:
            return {"sheets": [], "active_sheet": "", "columns": []}
        if requested_sheet and requested_sheet in sheets:
            active_sheet = requested_sheet
        elif "零位" in sheets:
            active_sheet = "零位"
        else:
            active_sheet = sheets[0]
        columns = _extract_sheet_columns(wb[active_sheet])
        return {
            "sheets": sheets,
            "active_sheet": active_sheet,
            "columns": columns,
        }
    finally:
        wb.close()


class AutoProcessHandler(BaseHTTPRequestHandler):
    """处理静态资源与模块 API 请求。"""

    server_version = "AutoProcessWeb/0.1"

    def log_message(self, format: str, *args: Any) -> None:
        # 保留简洁请求日志
        print(f"[Web] {self.address_string()} - {format % args}")

    def _send_json(self, data: Any, status: int = HTTPStatus.OK) -> None:
        body = json.dumps(data, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def _send_error_json(self, message: str, status: int = HTTPStatus.BAD_REQUEST) -> None:
        self._send_json({"status": "error", "message": message}, status=status)

    def _read_json_body(self) -> dict[str, Any]:
        length = int(self.headers.get("Content-Length", "0"))
        if length <= 0:
            return {}
        raw = self.rfile.read(length)
        return json.loads(raw.decode("utf-8"))

    def _serve_file(self, file_path: Path, as_attachment: bool = False) -> None:
        if not file_path.exists() or not file_path.is_file():
            self._send_error_json(f"文件不存在: {file_path}", HTTPStatus.NOT_FOUND)
            return
        mime_type, _ = mimetypes.guess_type(str(file_path))
        content = file_path.read_bytes()
        self.send_response(HTTPStatus.OK)
        self.send_header(
            "Content-Type",
            mime_type or "application/octet-stream",
        )
        self.send_header("Content-Length", str(len(content)))
        if as_attachment:
            self.send_header(
                "Content-Disposition",
                f'attachment; filename="{file_path.name}"',
            )
        self.end_headers()
        self.wfile.write(content)

    def do_GET(self) -> None:  # noqa: N802
        parsed = urlparse(self.path)
        path = parsed.path

        if path == "/api/health":
            self._send_json({"status": "ok", "project_root": str(PROJECT_ROOT)})
            return

        if path == "/api/modules":
            self._send_json({"status": "ok", "modules": MODULES_META})
            return

        if path == "/api/files":
            self._send_json({"status": "ok", "excel_files": _list_excel_files()})
            return

        if path == "/api/excel/metadata":
            qs = parse_qs(parsed.query)
            raw_path = qs.get("path", [""])[0].strip()
            req_sheet = qs.get("sheet", [""])[0].strip() or None
            if not raw_path:
                self._send_error_json("缺少 path 参数")
                return
            try:
                target = _resolve_workspace_path(raw_path)
                meta = _inspect_excel_metadata(target, requested_sheet=req_sheet)
                self._send_json({"status": "ok", "path": raw_path, **meta})
            except Exception as exc:
                self._send_error_json(str(exc), HTTPStatus.BAD_REQUEST)
            return

        if path == "/api/download":
            qs = parse_qs(parsed.query)
            raw_rel = qs.get("path", [""])[0]
            if not raw_rel:
                self._send_error_json("缺少 path 参数")
                return
            target = _resolve_workspace_path(raw_rel)
            if not (_is_within(target, WORK_DIR) or _is_within(target, OUTPUT_DIR)):
                self._send_error_json("仅允许下载 work/ 或 output/ 目录下的产物", HTTPStatus.FORBIDDEN)
                return
            self._serve_file(target, as_attachment=True)
            return

        # 静态资源路由
        if path == "/":
            self._serve_file(STATIC_DIR / "index.html")
            return

        rel_static = path.lstrip("/")
        candidate = (STATIC_DIR / rel_static).resolve()
        if _is_within(candidate, STATIC_DIR) and candidate.is_file():
            self._serve_file(candidate)
            return

        self._send_error_json(f"未找到资源: {path}", HTTPStatus.NOT_FOUND)

    def do_POST(self) -> None:  # noqa: N802
        parsed = urlparse(self.path)
        path = parsed.path

        try:
            payload = self._read_json_body()
        except Exception as exc:
            self._send_error_json(f"请求 JSON 解析失败: {exc}")
            return

        if path == "/api/upload":
            self._handle_upload(payload)
            return

        if path == "/api/zero-position/fit":
            self._handle_zero_position_fit(payload)
            return

        self._send_error_json(f"未知接口: {path}", HTTPStatus.NOT_FOUND)

    def _handle_upload(self, payload: dict[str, Any]) -> None:
        filename = Path(str(payload.get("filename", ""))).name
        content_b64 = payload.get("content_base64", "")
        if not filename or not filename.lower().endswith(".xlsx"):
            self._send_error_json("仅支持上传 .xlsx 文件")
            return
        if not content_b64:
            self._send_error_json("文件内容为空")
            return

        try:
            raw_bytes = base64.b64decode(content_b64)
        except Exception as exc:
            self._send_error_json(f"Base64 解码失败: {exc}")
            return

        UPLOAD_DIR.mkdir(parents=True, exist_ok=True)
        dest = UPLOAD_DIR / filename
        dest.write_bytes(raw_bytes)
        rel_path = str(dest.relative_to(PROJECT_ROOT)).replace("\\", "/")
        self._send_json({"status": "ok", "path": rel_path})

    def _handle_zero_position_fit(self, payload: dict[str, Any]) -> None:
        input_raw = str(payload.get("input_excel") or "15570kds.xlsx").strip()
        sheet_name = str(payload.get("sheet_name") or "零位").strip()
        x_col = str(payload.get("x_col") or "转速").strip()
        y_col = str(payload.get("y_col") or "零位").strip()
        save_json = bool(payload.get("save_json", True))

        try:
            input_path = _resolve_workspace_path(input_raw)
            x, y = load_xy_from_excel(
                input_path, sheet_name=sheet_name, x_col=x_col, y_col=y_col
            )
            result = fit_linear(x, y)

            artifacts: dict[str, str] = {}
            if save_json:
                json_path = WORK_DIR / "zero_position_fit.json"
                save_result_to_json(
                    json_path, result, input_path, sheet_name, x_col, y_col
                )
                artifacts["zero_position_json"] = str(
                    json_path.relative_to(PROJECT_ROOT)
                ).replace("\\", "/")

            points = [
                {
                    "index": idx + 1,
                    "x": float(xi),
                    "y": float(yi),
                    "y_fit": float(yfi),
                    "residual": float(ri),
                }
                for idx, (xi, yi, yfi, ri) in enumerate(
                    zip(result.x, result.y, result.y_fit, result.residuals)
                )
            ]

            self._send_json(
                {
                    "status": "ok",
                    "source": input_raw,
                    "sheet_name": sheet_name,
                    "x_col": x_col,
                    "y_col": y_col,
                    "k": result.k,
                    "b": result.b,
                    "r_squared": result.r_squared,
                    "rmse": result.rmse,
                    "sse": result.sse,
                    "max_abs_error": result.max_abs_error,
                    "count": result.count,
                    "artifacts": artifacts,
                    "points": points,
                }
            )
        except Exception as exc:
            self._send_error_json(str(exc), HTTPStatus.BAD_REQUEST)


def create_server(host: str = "127.0.0.1", port: int = 8765) -> ThreadingHTTPServer:
    return ThreadingHTTPServer((host, port), AutoProcessHandler)


def main() -> None:
    parser = argparse.ArgumentParser(description="启动 AutoProcess Web GUI 原型服务")
    parser.add_argument("--host", default="127.0.0.1", help="监听地址（默认 127.0.0.1）")
    parser.add_argument("--port", type=int, default=8765, help="监听端口（默认 8765）")
    parser.add_argument(
        "--no-browser", action="store_true", help="启动后不自动打开浏览器"
    )
    args = parser.parse_args()

    server = create_server(host=args.host, port=args.port)
    url = f"http://{args.host}:{args.port}"
    print(f"AutoProcess Web GUI 已启动: {url}")
    print("按 Ctrl+C 停止服务。")

    if not args.no_browser:
        threading.Timer(0.6, lambda: webbrowser.open(url)).start()

    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\n正在关闭 Web 服务...")
    finally:
        server.server_close()


if __name__ == "__main__":
    main()
