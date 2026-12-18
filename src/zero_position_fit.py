"""
Excel 零位数据线性拟合模块

读取 Excel 中的“转速”(x) 与“零位”(y) 两列数据，拟合线性模型 y = k*x + b，
输出斜率 k、截距 b 及 R^2、RMSE 等拟合优度指标（对应 MATLAB Curve Fitting App 的 poly1）。
同时提供面向流水线编排的 `run(config, context)` 入口与独立 CLI 入口。
"""

from __future__ import annotations

import argparse
import json
from dataclasses import dataclass
from pathlib import Path
from typing import Any, Iterable

import numpy as np
import openpyxl


@dataclass(frozen=True)
class LinearFitResult:
    """线性拟合结果 y = k * x + b。"""

    k: float
    b: float
    r_squared: float
    rmse: float
    sse: float
    max_abs_error: float
    count: int
    x: np.ndarray
    y: np.ndarray
    y_fit: np.ndarray
    residuals: np.ndarray


def _find_header_and_indices(
    rows: Iterable[tuple[object, ...]],
    x_col: str,
    y_col: str,
) -> tuple[int, int, int]:
    """在前几行中查找表头及目标列索引，返回 (header_row_idx_0based, x_idx, y_idx)。"""
    for row_idx, row in enumerate(rows):
        if row_idx > 10:
            break
        normalized = [str(cell).strip() if cell is not None else "" for cell in row]
        if x_col in normalized and y_col in normalized:
            return row_idx, normalized.index(x_col), normalized.index(y_col)
    raise ValueError(f"未在工作表前 10 行中找到表头列 '{x_col}' 和 '{y_col}'。")


def load_xy_from_excel(
    excel_path: Path,
    sheet_name: str = "零位",
    x_col: str = "转速",
    y_col: str = "零位",
) -> tuple[np.ndarray, np.ndarray]:
    """从 Excel 指定工作表读取 (x, y) 数值数据。"""
    if not excel_path.exists():
        raise FileNotFoundError(f"找不到 Excel 文件: {excel_path}")

    wb = openpyxl.load_workbook(excel_path, read_only=True, data_only=True)
    try:
        if sheet_name not in wb.sheetnames:
            raise ValueError(
                f"工作簿中不存在工作表 '{sheet_name}'，可用工作表: {wb.sheetnames}"
            )
        ws = wb[sheet_name]
        all_rows = list(ws.iter_rows(values_only=True))
    finally:
        wb.close()

    header_row_idx, x_idx, y_idx = _find_header_and_indices(all_rows, x_col, y_col)

    x_vals: list[float] = []
    y_vals: list[float] = []
    for row in all_rows[header_row_idx + 1 :]:
        if len(row) <= max(x_idx, y_idx):
            continue
        raw_x, raw_y = row[x_idx], row[y_idx]
        if raw_x is None or raw_y is None:
            continue
        try:
            x_num = float(raw_x)
            y_num = float(raw_y)
        except (TypeError, ValueError):
            continue
        if np.isnan(x_num) or np.isnan(y_num):
            continue
        x_vals.append(x_num)
        y_vals.append(y_num)

    if len(x_vals) < 2:
        raise ValueError(f"有效数据点不足 2 个（当前仅 {len(x_vals)} 个），无法进行线性拟合。")

    return np.asarray(x_vals, dtype=np.float64), np.asarray(y_vals, dtype=np.float64)


def fit_linear(x: np.ndarray, y: np.ndarray) -> LinearFitResult:
    """使用最小二乘法拟合 y = k*x + b。"""
    k, b = np.polyfit(x, y, 1)
    y_fit = k * x + b
    residuals = y - y_fit
    sse = float(np.sum(residuals**2))
    sst = float(np.sum((y - np.mean(y)) ** 2))
    r_squared = 1.0 - (sse / sst) if sst > 0 else 1.0
    rmse = float(np.sqrt(sse / len(x)))
    max_abs_error = float(np.max(np.abs(residuals)))

    return LinearFitResult(
        k=float(k),
        b=float(b),
        r_squared=float(r_squared),
        rmse=rmse,
        sse=sse,
        max_abs_error=max_abs_error,
        count=int(len(x)),
        x=x,
        y=y,
        y_fit=y_fit,
        residuals=residuals,
    )


def save_result_to_excel(
    output_path: Path,
    result: LinearFitResult,
    x_col: str,
    y_col: str,
) -> None:
    """将拟合参数与逐点残差导出到新的 Excel 文件。"""
    wb = openpyxl.Workbook()
    ws = wb.active
    ws.title = "零位拟合结果"

    ws.append([x_col, y_col, f"拟合{y_col}", "残差(实测-拟合)"])
    for xi, yi, yfi, ri in zip(result.x, result.y, result.y_fit, result.residuals):
        ws.append([float(xi), float(yi), float(yfi), float(ri)])

    ws.cell(row=1, column=6, value="拟合模型")
    ws.cell(row=1, column=7, value="y = k*x + b")
    ws.cell(row=2, column=6, value="斜率 k")
    ws.cell(row=2, column=7, value=result.k)
    ws.cell(row=3, column=6, value="截距 b")
    ws.cell(row=3, column=7, value=result.b)
    ws.cell(row=4, column=6, value="R^2")
    ws.cell(row=4, column=7, value=result.r_squared)
    ws.cell(row=5, column=6, value="RMSE")
    ws.cell(row=5, column=7, value=result.rmse)
    ws.cell(row=6, column=6, value="SSE")
    ws.cell(row=6, column=7, value=result.sse)
    ws.cell(row=7, column=6, value="最大绝对误差")
    ws.cell(row=7, column=7, value=result.max_abs_error)

    output_path.parent.mkdir(parents=True, exist_ok=True)
    wb.save(output_path)


def save_result_to_json(
    json_path: Path,
    result: LinearFitResult,
    input_path: Path,
    sheet_name: str,
    x_col: str,
    y_col: str,
) -> None:
    """将拟合结果写入标准 JSON 中间文件，供下游模块（如 .h 写入）读取。"""
    payload = {
        "source_excel": str(input_path),
        "sheet": sheet_name,
        "x_col": x_col,
        "y_col": y_col,
        "model": "y = k * x + b",
        "k": result.k,
        "b": result.b,
        "r_squared": result.r_squared,
        "rmse": result.rmse,
        "sse": result.sse,
        "max_abs_error": result.max_abs_error,
        "count": result.count,
    }
    json_path.parent.mkdir(parents=True, exist_ok=True)
    json_path.write_text(
        json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8"
    )


def run(config: dict[str, Any], context: dict[str, Any] | None = None) -> dict[str, Any]:
    """
    流水线标准入口。

    config 支持键：
      - input_excel: 输入 Excel 路径（也可从 context['input_excel'] 读取）
      - zero_position.sheet / sheet_name: 工作表名（默认 '零位'）
      - zero_position.x_col / x_col: X 列名（默认 '转速'）
      - zero_position.y_col / y_col: Y 列名（默认 '零位'）
      - work_dir: 中间产物目录（传入时写入 zero_position_fit.json）
      - output_excel: 可选，导出拟合结果 Excel 路径
    """
    ctx = context or {}
    sub_cfg = config.get("zero_position", {})

    input_raw = (
        sub_cfg.get("input_excel")
        or config.get("input_excel")
        or ctx.get("input_excel")
    )
    if not input_raw:
        raise ValueError("缺少必要配置: input_excel")

    input_path = Path(input_raw)
    sheet_name = sub_cfg.get("sheet", config.get("sheet_name", "零位"))
    x_col = sub_cfg.get("x_col", config.get("x_col", "转速"))
    y_col = sub_cfg.get("y_col", config.get("y_col", "零位"))

    x, y = load_xy_from_excel(
        input_path, sheet_name=sheet_name, x_col=x_col, y_col=y_col
    )
    result = fit_linear(x, y)

    artifacts: dict[str, str] = {}
    work_dir_raw = config.get("work_dir") or ctx.get("work_dir")
    if work_dir_raw:
        json_path = Path(work_dir_raw) / "zero_position_fit.json"
        save_result_to_json(json_path, result, input_path, sheet_name, x_col, y_col)
        artifacts["zero_position_json"] = str(json_path)

    output_excel_raw = sub_cfg.get("output_excel") or config.get("output_excel")
    if output_excel_raw:
        out_path = Path(output_excel_raw)
        save_result_to_excel(out_path, result, x_col=x_col, y_col=y_col)
        artifacts["zero_position_excel"] = str(out_path)

    return {
        "status": "ok",
        "k": result.k,
        "b": result.b,
        "r_squared": result.r_squared,
        "rmse": result.rmse,
        "sse": result.sse,
        "max_abs_error": result.max_abs_error,
        "count": result.count,
        "artifacts": artifacts,
    }


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="读取 Excel 零位数据（转速-零位），拟合 y = k*x + b。"
    )
    parser.add_argument(
        "input",
        nargs="?",
        default="15570kds.xlsx",
        help="输入 Excel 文件路径（默认: 15570kds.xlsx）",
    )
    parser.add_argument(
        "-s", "--sheet", default="零位", help="工作表名称（默认: 零位）"
    )
    parser.add_argument(
        "--x-col", default="转速", help="X 轴列名（默认: 转速）"
    )
    parser.add_argument(
        "--y-col", default="零位", help="Y 轴列名（默认: 零位）"
    )
    parser.add_argument(
        "-w", "--work-dir", default=None, help="可选：写入 zero_position_fit.json 的中间目录"
    )
    parser.add_argument(
        "-o", "--output", default=None, help="可选：导出拟合结果的 Excel 文件路径"
    )
    parser.add_argument(
        "--precision", type=int, default=6, help="数值显示小数位数（默认: 6）"
    )
    return parser


def main() -> None:
    args = build_parser().parse_args()
    summary = run(
        config={
            "input_excel": args.input,
            "sheet_name": args.sheet,
            "x_col": args.x_col,
            "y_col": args.y_col,
            "work_dir": args.work_dir,
            "output_excel": args.output,
        }
    )

    p = args.precision
    k = summary["k"]
    b = summary["b"]
    sign = "+" if b >= 0 else "-"
    print(f"文件: {args.input} (工作表: {args.sheet}, 有效点数: {summary['count']})")
    print(f"拟合公式: y = {k:.{p}f} * x {sign} {abs(b):.{p}f}")
    print(f"k (斜率) = {k:.{p}f}  (完整精度: {k!r})")
    print(f"b (截距) = {b:.{p}f}  (完整精度: {b!r})")
    print(
        f"拟合优度: R^2 = {summary['r_squared']:.6f}, RMSE = {summary['rmse']:.4f}, "
        f"SSE = {summary['sse']:.4f}, 最大绝对误差 = {summary['max_abs_error']:.4f}"
    )
    if summary["artifacts"]:
        for key, path_str in summary["artifacts"].items():
            print(f"产物 [{key}]: {path_str}")


if __name__ == "__main__":
    main()
