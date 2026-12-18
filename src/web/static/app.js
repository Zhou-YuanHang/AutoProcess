const state = {
  modules: [],
  activeModule: "01",
  lastResult: null,
};

const $ = (id) => document.getElementById(id);

function showToast(msg) {
  const el = $("toast");
  el.textContent = msg;
  el.classList.remove("hidden");
  clearTimeout(showToast._timer);
  showToast._timer = setTimeout(() => el.classList.add("hidden"), 2200);
}

async function copyText(text, label = "内容") {
  try {
    await navigator.clipboard.writeText(text);
    showToast(`已复制${label}`);
  } catch {
    showToast("复制失败，请手动选中复制");
  }
}

async function apiJson(url, options = {}) {
  const res = await fetch(url, {
    headers: { "Content-Type": "application/json" },
    ...options,
  });
  const data = await res.json();
  if (!res.ok || data.status === "error") {
    throw new Error(data.message || `请求失败 (${res.status})`);
  }
  return data;
}

function renderNav() {
  const nav = $("module-nav");
  nav.innerHTML = "";
  for (const m of state.modules) {
    const btn = document.createElement("button");
    btn.className = `nav-item ${m.id === state.activeModule ? "active" : ""}`;
    btn.innerHTML = `
      <span>${m.id} · ${m.name}</span>
      <span class="nav-tag ${m.status === "ready" ? "tag-ready" : "tag-planned"}">
        ${m.status === "ready" ? "可用" : "待开发"}
      </span>
    `;
    btn.addEventListener("click", () => switchModule(m.id));
    nav.appendChild(btn);
  }
}

function switchModule(moduleId) {
  state.activeModule = moduleId;
  renderNav();

  const view01 = $("view-module-01");
  const viewPlanned = $("view-module-planned");
  const mod = state.modules.find((m) => m.id === moduleId);

  if (moduleId === "01") {
    view01.classList.remove("hidden");
    viewPlanned.classList.add("hidden");
  } else if (mod) {
    view01.classList.add("hidden");
    viewPlanned.classList.remove("hidden");
    $("planned-title").textContent = `${mod.id} · ${mod.name}`;
    $("planned-desc").textContent = mod.desc;
  }
}

async function loadFiles(preferPath = null) {
  const data = await apiJson("/api/files");
  const select = $("excel-select");
  select.innerHTML = "";

  if (data.excel_files.length === 0) {
    const opt = document.createElement("option");
    opt.value = "";
    opt.textContent = "未发现 .xlsx 文件（可上传或手填路径）";
    select.appendChild(opt);
  } else {
    for (const f of data.excel_files) {
      const opt = document.createElement("option");
      opt.value = f;
      opt.textContent = f;
      select.appendChild(opt);
    }
    if (preferPath && data.excel_files.includes(preferPath)) {
      select.value = preferPath;
    } else if (data.excel_files.includes("15570kds.xlsx")) {
      select.value = "15570kds.xlsx";
    }
  }
}

function populateSelect(selectEl, items, preferredList = [], emptyLabel = "无可用选项") {
  const prev = selectEl.value;
  selectEl.innerHTML = "";
  if (!items || items.length === 0) {
    const opt = document.createElement("option");
    opt.value = "";
    opt.textContent = emptyLabel;
    selectEl.appendChild(opt);
    return;
  }
  for (const item of items) {
    const opt = document.createElement("option");
    opt.value = item;
    opt.textContent = item;
    selectEl.appendChild(opt);
  }
  const candidates = [...preferredList, prev].filter(Boolean);
  const matched = candidates.find((c) => items.includes(c));
  selectEl.value = matched || items[0];
}

async function loadExcelMetadata(requestedSheet = null) {
  const excelPath = getSelectedExcelPath();
  const sheetEl = $("sheet-name");
  const xEl = $("x-col");
  const yEl = $("y-col");

  if (!excelPath) {
    populateSelect(sheetEl, [], [], "请先选择 Excel");
    populateSelect(xEl, [], [], "请先选择工作表");
    populateSelect(yEl, [], [], "请先选择工作表");
    return false;
  }

  try {
    const params = new URLSearchParams({ path: excelPath });
    if (requestedSheet) params.set("sheet", requestedSheet);
    const meta = await apiJson(`/api/excel/metadata?${params.toString()}`);

    populateSelect(sheetEl, meta.sheets, [meta.active_sheet, "零位"], "无工作表");
    const cols = meta.columns || [];
    populateSelect(xEl, cols, ["转速"], "未识别到列名");
    const fallbackY = cols.length > 1 ? cols[1] : cols[0];
    populateSelect(yEl, cols, ["零位", fallbackY], "未识别到列名");
    showError("");
    return true;
  } catch (err) {
    populateSelect(sheetEl, [], [], "读取失败");
    populateSelect(xEl, [], [], "读取失败");
    populateSelect(yEl, [], [], "读取失败");
    showError(`读取 Excel 元数据失败：${err.message}`);
    return false;
  }
}

function showError(msg) {
  const banner = $("error-banner");
  if (!msg) {
    banner.classList.add("hidden");
    banner.textContent = "";
  } else {
    banner.textContent = msg;
    banner.classList.remove("hidden");
  }
}

function getSelectedExcelPath() {
  const custom = $("excel-custom").value.trim();
  if (custom) return custom;
  return $("excel-select").value.trim();
}

async function runZeroPositionFit() {
  const btn = $("btn-run-fit");
  const inputExcel = getSelectedExcelPath();
  if (!inputExcel) {
    showError("请先选择或输入 Excel 文件路径。");
    return;
  }

  showError("");
  btn.disabled = true;
  btn.textContent = "计算中...";

  try {
    const payload = {
      input_excel: inputExcel,
      sheet_name: $("sheet-name").value.trim() || "零位",
      x_col: $("x-col").value.trim() || "转速",
      y_col: $("y-col").value.trim() || "零位",
      save_json: $("opt-save-json").checked,
    };
    const res = await apiJson("/api/zero-position/fit", {
      method: "POST",
      body: JSON.stringify(payload),
    });
    state.lastResult = res;
    renderResult(res);
  } catch (err) {
    showError(`拟合失败：${err.message}`);
  } finally {
    btn.disabled = false;
    btn.textContent = "执行线性拟合";
  }
}

function renderResult(res) {
  const p = Math.max(2, Math.min(12, Number($("precision").value) || 6));
  const sign = res.b >= 0 ? "+" : "-";
  const formula = `y = ${res.k.toFixed(p)} * x ${sign} ${Math.abs(res.b).toFixed(p)}`;

  $("result-area").classList.remove("hidden");
  $("formula-text").textContent = formula;

  $("kpi-k").textContent = res.k.toFixed(p);
  $("kpi-k-full").textContent = `完整精度: ${res.k}`;
  $("kpi-b").textContent = res.b.toFixed(p);
  $("kpi-b-full").textContent = `完整精度: ${res.b}`;
  $("kpi-r2").textContent = res.r_squared.toFixed(6);
  $("kpi-count").textContent = `有效点数: ${res.count}`;
  $("kpi-rmse").textContent = res.rmse.toFixed(4);
  $("kpi-sse").textContent = `SSE: ${res.sse.toFixed(4)}`;
  $("kpi-max-err").textContent = res.max_abs_error.toFixed(4);

  $("th-x").textContent = res.x_col;
  $("th-y").textContent = res.y_col;
  $("th-yfit").textContent = `拟合${res.y_col}`;

  renderArtifacts(res.artifacts || {});
  renderTable(res.points || []);
  renderFitChart(res);
  renderResidualChart(res);
}

function renderArtifacts(artifacts) {
  const bar = $("artifacts-bar");
  bar.innerHTML = "";
  const entries = Object.entries(artifacts);
  if (entries.length === 0) {
    bar.innerHTML = `<span style="color:var(--text-muted);font-size:12px;">未勾选落盘产物</span>`;
    return;
  }
  const labels = {
    zero_position_json: "下载 JSON",
  };
  for (const [key, relPath] of entries) {
    const a = document.createElement("a");
    a.className = "btn btn-secondary btn-sm";
    a.href = `/api/download?path=${encodeURIComponent(relPath)}`;
    a.textContent = `${labels[key] || key} (${relPath})`;
    bar.appendChild(a);
  }
}

function renderTable(points) {
  const tbody = $("points-tbody");
  tbody.innerHTML = "";
  for (const pt of points) {
    const tr = document.createElement("tr");
    const cls = pt.residual >= 0 ? "res-pos" : "res-neg";
    tr.innerHTML = `
      <td>${pt.index}</td>
      <td>${pt.x.toFixed(2)}</td>
      <td>${pt.y.toFixed(4)}</td>
      <td>${pt.y_fit.toFixed(4)}</td>
      <td class="${cls}">${pt.residual >= 0 ? "+" : ""}${pt.residual.toFixed(4)}</td>
    `;
    tbody.appendChild(tr);
  }
}

function makeTicks(minVal, maxVal, count = 5) {
  if (minVal === maxVal) return [minVal - 1, minVal, minVal + 1];
  const step = (maxVal - minVal) / (count - 1);
  return Array.from({ length: count }, (_, i) => minVal + i * step);
}

function bindTooltip(el, html) {
  const tip = $("chart-tooltip");
  el.addEventListener("mouseenter", (e) => {
    tip.innerHTML = html;
    tip.classList.remove("hidden");
    tip.style.left = `${e.clientX + 12}px`;
    tip.style.top = `${e.clientY + 12}px`;
  });
  el.addEventListener("mousemove", (e) => {
    tip.style.left = `${e.clientX + 12}px`;
    tip.style.top = `${e.clientY + 12}px`;
  });
  el.addEventListener("mouseleave", () => tip.classList.add("hidden"));
}

function renderFitChart(res) {
  const box = $("chart-fit");
  box.innerHTML = "";
  const pts = res.points;
  if (!pts.length) return;

  const W = 560, H = 300;
  const pad = { l: 58, r: 20, t: 18, b: 36 };
  const pw = W - pad.l - pad.r;
  const ph = H - pad.t - pad.b;

  const xs = pts.map((p) => p.x);
  const ys = pts.flatMap((p) => [p.y, p.y_fit]);
  const xMin = Math.min(...xs), xMax = Math.max(...xs);
  const yMinRaw = Math.min(...ys), yMaxRaw = Math.max(...ys);
  const yPad = (yMaxRaw - yMinRaw || 1) * 0.1;
  const yMin = yMinRaw - yPad, yMax = yMaxRaw + yPad;

  const sx = (v) => pad.l + ((v - xMin) / (xMax - xMin || 1)) * pw;
  const sy = (v) => pad.t + ph - ((v - yMin) / (yMax - yMin || 1)) * ph;

  const svgNS = "http://www.w3.org/2000/svg";
  const svg = document.createElementNS(svgNS, "svg");
  svg.setAttribute("viewBox", `0 0 ${W} ${H}`);

  // 网格与 Y 轴刻度
  for (const tv of makeTicks(yMin, yMax, 5)) {
    const py = sy(tv);
    const line = document.createElementNS(svgNS, "line");
    line.setAttribute("x1", pad.l);
    line.setAttribute("x2", W - pad.r);
    line.setAttribute("y1", py);
    line.setAttribute("y2", py);
    line.setAttribute("stroke", "#e2e8f0");
    svg.appendChild(line);

    const lbl = document.createElementNS(svgNS, "text");
    lbl.setAttribute("x", pad.l - 8);
    lbl.setAttribute("y", py + 4);
    lbl.setAttribute("text-anchor", "end");
    lbl.setAttribute("font-size", "11");
    lbl.setAttribute("fill", "#64748b");
    lbl.textContent = tv.toFixed(1);
    svg.appendChild(lbl);
  }

  // X 轴刻度
  for (const tv of makeTicks(xMin, xMax, 5)) {
    const px = sx(tv);
    const lbl = document.createElementNS(svgNS, "text");
    lbl.setAttribute("x", px);
    lbl.setAttribute("y", H - 12);
    lbl.setAttribute("text-anchor", "middle");
    lbl.setAttribute("font-size", "11");
    lbl.setAttribute("fill", "#64748b");
    lbl.textContent = Math.round(tv);
    svg.appendChild(lbl);
  }

  // 拟合直线
  const x1 = xMin, x2 = xMax;
  const y1 = res.k * x1 + res.b;
  const y2 = res.k * x2 + res.b;
  const fitLine = document.createElementNS(svgNS, "line");
  fitLine.setAttribute("x1", sx(x1));
  fitLine.setAttribute("y1", sy(y1));
  fitLine.setAttribute("x2", sx(x2));
  fitLine.setAttribute("y2", sy(y2));
  fitLine.setAttribute("stroke", "#dc2626");
  fitLine.setAttribute("stroke-width", "2.2");
  svg.appendChild(fitLine);

  // 实测散点
  for (const pt of pts) {
    const c = document.createElementNS(svgNS, "circle");
    c.setAttribute("cx", sx(pt.x));
    c.setAttribute("cy", sy(pt.y));
    c.setAttribute("r", "4.5");
    c.setAttribute("fill", "#2563eb");
    c.setAttribute("stroke", "#ffffff");
    c.setAttribute("stroke-width", "1.5");
    c.style.cursor = "pointer";
    bindTooltip(
      c,
      `<div><strong>#${pt.index}</strong></div>
       <div>${res.x_col}: ${pt.x}</div>
       <div>${res.y_col}: ${pt.y.toFixed(3)}</div>
       <div>拟合: ${pt.y_fit.toFixed(3)}</div>
       <div>残差: ${pt.residual >= 0 ? "+" : ""}${pt.residual.toFixed(4)}</div>`
    );
    svg.appendChild(c);
  }

  box.appendChild(svg);
}

function renderResidualChart(res) {
  const box = $("chart-residual");
  box.innerHTML = "";
  const pts = res.points;
  if (!pts.length) return;

  const W = 560, H = 300;
  const pad = { l: 58, r: 20, t: 18, b: 36 };
  const pw = W - pad.l - pad.r;
  const ph = H - pad.t - pad.b;

  const xs = pts.map((p) => p.x);
  const rs = pts.map((p) => p.residual);
  const xMin = Math.min(...xs), xMax = Math.max(...xs);
  const maxAbs = Math.max(...rs.map(Math.abs), 0.1) * 1.15;

  const sx = (v) => pad.l + ((v - xMin) / (xMax - xMin || 1)) * pw;
  const sy = (v) => pad.t + ph - ((v + maxAbs) / (2 * maxAbs)) * ph;

  const svgNS = "http://www.w3.org/2000/svg";
  const svg = document.createElementNS(svgNS, "svg");
  svg.setAttribute("viewBox", `0 0 ${W} ${H}`);

  for (const tv of makeTicks(-maxAbs, maxAbs, 5)) {
    const py = sy(tv);
    const line = document.createElementNS(svgNS, "line");
    line.setAttribute("x1", pad.l);
    line.setAttribute("x2", W - pad.r);
    line.setAttribute("y1", py);
    line.setAttribute("y2", py);
    line.setAttribute("stroke", Math.abs(tv) < 1e-9 ? "#94a3b8" : "#e2e8f0");
    if (Math.abs(tv) < 1e-9) line.setAttribute("stroke-dasharray", "4 3");
    svg.appendChild(line);

    const lbl = document.createElementNS(svgNS, "text");
    lbl.setAttribute("x", pad.l - 8);
    lbl.setAttribute("y", py + 4);
    lbl.setAttribute("text-anchor", "end");
    lbl.setAttribute("font-size", "11");
    lbl.setAttribute("fill", "#64748b");
    lbl.textContent = tv.toFixed(2);
    svg.appendChild(lbl);
  }

  for (const tv of makeTicks(xMin, xMax, 5)) {
    const px = sx(tv);
    const lbl = document.createElementNS(svgNS, "text");
    lbl.setAttribute("x", px);
    lbl.setAttribute("y", H - 12);
    lbl.setAttribute("text-anchor", "middle");
    lbl.setAttribute("font-size", "11");
    lbl.setAttribute("fill", "#64748b");
    lbl.textContent = Math.round(tv);
    svg.appendChild(lbl);
  }

  const zeroY = sy(0);
  for (const pt of pts) {
    const px = sx(pt.x);
    const py = sy(pt.residual);
    const color = pt.residual >= 0 ? "#16a34a" : "#ef4444";

    const stem = document.createElementNS(svgNS, "line");
    stem.setAttribute("x1", px);
    stem.setAttribute("x2", px);
    stem.setAttribute("y1", zeroY);
    stem.setAttribute("y2", py);
    stem.setAttribute("stroke", color);
    stem.setAttribute("stroke-width", "2");
    stem.setAttribute("opacity", "0.7");
    svg.appendChild(stem);

    const dot = document.createElementNS(svgNS, "circle");
    dot.setAttribute("cx", px);
    dot.setAttribute("cy", py);
    dot.setAttribute("r", "4.2");
    dot.setAttribute("fill", color);
    dot.style.cursor = "pointer";
    bindTooltip(
      dot,
      `<div><strong>#${pt.index}</strong></div>
       <div>${res.x_col}: ${pt.x}</div>
       <div>残差: ${pt.residual >= 0 ? "+" : ""}${pt.residual.toFixed(4)}</div>`
    );
    svg.appendChild(dot);
  }

  box.appendChild(svg);
}

async function handleFileUpload(file) {
  if (!file) return;
  const buf = await file.arrayBuffer();
  const bytes = new Uint8Array(buf);
  let binary = "";
  const chunkSize = 0x8000;
  for (let i = 0; i < bytes.length; i += chunkSize) {
    binary += String.fromCharCode(...bytes.subarray(i, i + chunkSize));
  }
  const b64 = btoa(binary);

  try {
    const res = await apiJson("/api/upload", {
      method: "POST",
      body: JSON.stringify({ filename: file.name, content_base64: b64 }),
    });
    $("excel-custom").value = "";
    await loadFiles(res.path);
    await loadExcelMetadata();
    showToast(`已上传: ${res.path}`);
  } catch (err) {
    showError(`上传失败：${err.message}`);
  }
}

async function init() {
  try {
    const [health, mods] = await Promise.all([
      apiJson("/api/health"),
      apiJson("/api/modules"),
    ]);
    $("health-text").textContent = "本地服务已就绪";
    state.modules = mods.modules || [];
    renderNav();
    switchModule("01");
    await loadFiles();
    const ok = await loadExcelMetadata();

    // 若默认存在 15570kds.xlsx，启动后自动运行一次展示效果
    if (ok && $("excel-select").value === "15570kds.xlsx") {
      await runZeroPositionFit();
    }
  } catch (err) {
    $("health-text").textContent = "服务连接失败";
    showError(`初始化失败：${err.message}`);
  }
}

$("btn-run-fit").addEventListener("click", runZeroPositionFit);
$("excel-select").addEventListener("change", async () => {
  $("excel-custom").value = "";
  await loadExcelMetadata();
});
$("excel-custom").addEventListener("change", async () => {
  await loadExcelMetadata();
});
$("sheet-name").addEventListener("change", async (e) => {
  await loadExcelMetadata(e.target.value);
});
$("excel-upload").addEventListener("change", (e) => {
  const file = e.target.files?.[0];
  if (file) handleFileUpload(file);
  e.target.value = "";
});
document.querySelectorAll("[data-copy-target]").forEach((btn) => {
  btn.addEventListener("click", () => {
    const el = $(btn.dataset.copyTarget);
    copyText(el.textContent, "公式");
  });
});
$("btn-copy-k").addEventListener("click", () => {
  if (state.lastResult) copyText(String(state.lastResult.k), "斜率 k");
});
$("btn-copy-b").addEventListener("click", () => {
  if (state.lastResult) copyText(String(state.lastResult.b), "截距 b");
});
$("precision").addEventListener("change", () => {
  if (state.lastResult) renderResult(state.lastResult);
});

init();
