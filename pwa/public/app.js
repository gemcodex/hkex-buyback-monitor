(() => {
  const state = {
    dates: [],
    selectedDate: null,
    report: null,
    staticMode: false,
    tab: "amount", // "amount" | "mcap_pct" | "pct" | "raw"
    currency: "ALL",
    query: "",
    loading: false,
    quotes: {}, // code5 -> { price, prevClose, changePct, hkMktCapYi, totalMktCapYi, quoteCurrency, quoteTime }
    fxToHkd: { HKD: 1, RMB: 1.09, CNY: 1.09, USD: 7.78, GBP: 9.85, EUR: 8.35 },
    quoteUpdatedAt: null,
    autoQuote: true,
  };

  const els = {
    dateMeta: document.getElementById("date-meta"),
    customDate: document.getElementById("custom-date"),
    datePills: document.getElementById("date-pills"),
    liveDot: document.getElementById("live-dot"),
    liveStatusText: document.getElementById("live-status-text"),
    chkAutoQuote: document.getElementById("chk-auto-quote"),
    btnQuoteRefresh: document.getElementById("btn-quote-refresh"),
    hkdCount: document.getElementById("hkd-count"),
    hkdTotal: document.getElementById("hkd-total"),
    hkdShares: document.getElementById("hkd-shares"),
    rmbCount: document.getElementById("rmb-count"),
    rmbTotal: document.getElementById("rmb-total"),
    rmbShares: document.getElementById("rmb-shares"),
    targetDateBadge: document.getElementById("target-date-badge"),
    liveMcapSum: document.getElementById("live-mcap-sum"),
    uniqueCodes: document.getElementById("unique-codes"),
    qaCard: document.getElementById("qa-card"),
    qaDot: document.getElementById("qa-dot"),
    qaStatus: document.getElementById("qa-status"),
    lateCount: document.getElementById("late-count"),
    searchInput: document.getElementById("search-input"),
    searchClear: document.getElementById("search-clear"),
    currencyChips: document.getElementById("currency-chips"),
    resultCount: document.getElementById("result-count"),
    listContainer: document.getElementById("list-container"),
    btnExportXlsx: document.getElementById("btn-export-xlsx"),
    btnExportXls: document.getElementById("btn-export-xls"),
    btnRefresh: document.getElementById("btn-refresh"),
    btnQa: document.getElementById("btn-qa"),
    btnTheme: document.getElementById("btn-theme"),
    detailSheet: document.getElementById("detail-sheet"),
    detailTitle: document.getElementById("detail-title"),
    detailTable: document.getElementById("detail-table"),
    detailClose: document.getElementById("detail-close"),
    qaSheet: document.getElementById("qa-sheet"),
    qaTable: document.getElementById("qa-table"),
    qaClose: document.getElementById("qa-close"),
    toast: document.getElementById("toast"),
  };

  let toastTimer = null;
  function showToast(msg) {
    els.toast.textContent = msg;
    els.toast.classList.add("show");
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => els.toast.classList.remove("show"), 2600);
  }

  function unitLabel(curr) {
    switch ((curr || "").toUpperCase()) {
      case "HKD": return "港元";
      case "RMB":
      case "CNY": return "元人民幣";
      case "USD": return "美元";
      case "GBP": return "英鎊";
      case "EUR": return "歐元";
      default: return curr || "";
    }
  }

  function currSymbol(curr) {
    switch ((curr || "").toUpperCase()) {
      case "HKD": return "HK$";
      case "RMB":
      case "CNY": return "¥";
      case "USD": return "US$";
      case "GBP": return "£";
      default: return (curr || "") + " ";
    }
  }

  function formatCompactMoney(amount, curr) {
    if (amount == null || Number.isNaN(amount)) return "—";
    const unit = unitLabel(curr);
    if (amount >= 1e8) return `${(amount / 1e8).toFixed(2)} 億${unit}`;
    if (amount >= 1e4) return `${(amount / 1e4).toFixed(1)} 萬${unit}`;
    return `${Math.round(amount).toLocaleString("en-US")} ${unit}`;
  }

  function formatMktCapYi(yi, curr = "HKD") {
    if (yi == null || !Number.isFinite(yi) || yi <= 0) return "—";
    const unit = (curr || "HKD").toUpperCase() === "CNY" ? "億人民幣" : "億港元";
    if (yi >= 10000) return `${(yi / 10000).toFixed(2)} 萬${unit}`;
    if (yi >= 100) return `${yi.toFixed(1)} ${unit}`;
    return `${yi.toFixed(2)} ${unit}`;
  }

  function formatInt(n) {
    if (n == null || n === "") return "—";
    if (typeof n === "string") return n;
    return Math.round(n).toLocaleString("en-US");
  }

  function formatPrice(p) {
    if (p == null || !Number.isFinite(Number(p))) return "—";
    const v = Number(p);
    const digits = v < 1 ? 3 : 2;
    return v.toLocaleString("en-US", { minimumFractionDigits: digits, maximumFractionDigits: digits });
  }

  function formatPct(p) {
    if (p == null) return "未列明";
    return `${(p * 100).toFixed(4)}%`;
  }

  function currencyRank(curr) {
    const c = (curr || "").toUpperCase();
    if (c === "HKD") return 0;
    if (c === "RMB") return 1;
    return 2;
  }

  function escapeHtml(str) {
    return String(str ?? "")
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;");
  }

  function toHkd(amount, curr) {
    if (amount == null || !Number.isFinite(amount)) return null;
    const c = (curr || "HKD").toUpperCase();
    const rate = state.fxToHkd[c] ?? 1;
    return amount * rate;
  }

  function getBuybackToMcapRatio(rec) {
    const q = state.quotes[rec.code];
    if (!q || !q.totalMktCapYi || q.totalMktCapYi <= 0 || !rec.aggregate_price) return null;
    const mcapHkd = toHkd(q.totalMktCapYi * 1e8, q.quoteCurrency || "HKD");
    const buybackHkd = toHkd(rec.aggregate_price, rec.currency || "HKD");
    if (!mcapHkd || mcapHkd <= 0 || !buybackHkd) return null;
    return buybackHkd / mcapHkd;
  }

  async function fetchFxRates() {
    try {
      const res = await fetch("https://open.er-api.com/v6/latest/HKD", { cache: "no-store" });
      if (!res.ok) throw new Error("fx error");
      const data = await res.json();
      const rates = data?.rates || {};
      if (rates.CNY) {
        state.fxToHkd.CNY = 1 / rates.CNY;
        state.fxToHkd.RMB = 1 / rates.CNY;
      }
      if (rates.USD) state.fxToHkd.USD = 1 / rates.USD;
      if (rates.GBP) state.fxToHkd.GBP = 1 / rates.GBP;
      if (rates.EUR) state.fxToHkd.EUR = 1 / rates.EUR;
    } catch (_) {
      // Keep safe fallback FX rates
    }
  }

  async function fetchLiveQuotes(silent = false) {
    if (!state.report || !Array.isArray(state.report.records) || !state.report.records.length) return;
    const codes = [...new Set(state.report.records.map((r) => r.code).filter(Boolean))];
    if (!codes.length) return;

    if (!silent) {
      els.liveDot.className = "live-dot warn";
      els.liveStatusText.textContent = `正在更新 ${codes.length} 隻股份即時股價與市值…`;
    }

    const chunkSize = 40;
    let updatedCount = 0;
    try {
      await fetchFxRates();
      for (let i = 0; i < codes.length; i += chunkSize) {
        const batch = codes.slice(i, i + chunkSize).map((c) => `hk${c}`).join(",");
        const ctrl = new AbortController();
        const timer = setTimeout(() => ctrl.abort(), 7500);
        const res = await fetch(`https://qt.gtimg.cn/q=${batch}`, { signal: ctrl.signal, cache: "no-store" });
        clearTimeout(timer);
        if (!res.ok) continue;
        const buf = await res.arrayBuffer();
        let text = "";
        try {
          text = new TextDecoder("gbk").decode(buf);
        } catch (_) {
          text = new TextDecoder("utf-8").decode(buf);
        }
        const lines = text.split("\n");
        for (const line of lines) {
          const m = line.match(/v_hk(\d{5})="([^"]*)"/);
          if (!m) continue;
          const code = m[1];
          const parts = m[2].split("~");
          if (parts.length < 46) continue;
          const price = parseFloat(parts[3]);
          const prevClose = parseFloat(parts[4]);
          const changePct = parseFloat(parts[32]);
          const hkMktCapYi = parseFloat(parts[44]);
          const totalMktCapYi = parseFloat(parts[45]);
          const quoteTime = parts[30] || "";
          const quoteCurrency = parts[parts.length - 3] || "HKD";
          if (Number.isFinite(price) && price > 0) {
            state.quotes[code] = {
              price,
              prevClose: Number.isFinite(prevClose) ? prevClose : null,
              changePct: Number.isFinite(changePct) ? changePct : 0,
              hkMktCapYi: Number.isFinite(hkMktCapYi) ? hkMktCapYi : null,
              totalMktCapYi: Number.isFinite(totalMktCapYi) ? totalMktCapYi : (Number.isFinite(hkMktCapYi) ? hkMktCapYi : null),
              quoteCurrency,
              quoteTime,
            };
            updatedCount += 1;
          }
        }
      }

      if (updatedCount > 0) {
        const nowHkt = new Intl.DateTimeFormat("zh-HK", {
          timeZone: "Asia/Hong_Kong",
          hour: "2-digit",
          minute: "2-digit",
          second: "2-digit",
          hour12: false,
        }).format(new Date());
        state.quoteUpdatedAt = nowHkt;
        els.liveDot.className = "live-dot ok";
        els.liveStatusText.textContent = `即時股價・市值已更新（${updatedCount}/${codes.length} 隻 · ${nowHkt} HKT）`;
        renderSummary();
        renderList();
      } else {
        els.liveDot.className = "live-dot warn";
        els.liveStatusText.textContent = "即時報價暫時未能連線，請稍後重試";
      }
    } catch (_) {
      els.liveDot.className = "live-dot warn";
      els.liveStatusText.textContent = "即時報價連線逾時，保留現有數據";
    }
  }

  function renderDatePills() {
    els.datePills.innerHTML = state.dates
      .map((d) => {
        const short = d.slice(5);
        const active = d === state.selectedDate ? "active" : "";
        return `<button class="date-pill tabular ${active}" data-date="${d}" type="button">${short}</button>`;
      })
      .join("");
  }

  function renderSummary() {
    const r = state.report;
    if (!r) return;
    els.dateMeta.innerHTML = `登載日 <strong>${r.publish_date}</strong> · 目標交易日 <strong>${r.target_trading_date}</strong>`;
    els.customDate.value = r.publish_date;

    const hkd = r.currency_totals?.HKD;
    els.hkdCount.textContent = hkd ? `${hkd.count} 筆` : "0 筆";
    els.hkdTotal.textContent = hkd ? formatCompactMoney(hkd.total_amount, "HKD") : "0 港元";
    els.hkdShares.textContent = hkd ? `${formatInt(hkd.total_shares)} 股` : "0 股";

    const rmb = r.currency_totals?.RMB;
    els.rmbCount.textContent = rmb ? `${rmb.count} 筆` : "0 筆";
    els.rmbTotal.textContent = rmb ? formatCompactMoney(rmb.total_amount, "RMB") : "0 元人民幣";
    els.rmbShares.textContent = rmb ? `${formatInt(rmb.total_shares)} 股` : "0 股";

    els.targetDateBadge.textContent = `${r.target_count} 筆`;

    // Sum unique companies' live market cap in HKD Yi
    const seen = new Set();
    let totalMcapHkdYi = 0;
    let mcapCount = 0;
    for (const rec of r.records || []) {
      if (seen.has(rec.code)) continue;
      seen.add(rec.code);
      const q = state.quotes[rec.code];
      if (q && q.totalMktCapYi > 0) {
        const hkdYi = toHkd(q.totalMktCapYi, q.quoteCurrency || "HKD");
        if (hkdYi) {
          totalMcapHkdYi += hkdYi;
          mcapCount += 1;
        }
      }
    }
    els.liveMcapSum.textContent = mcapCount > 0 ? formatMktCapYi(totalMcapHkdYi, "HKD") : `${r.target_unique_codes} 隻股份`;
    els.uniqueCodes.textContent = `唯一股號 ${r.target_unique_codes} 隻 · 已取市值 ${mcapCount} 隻`;

    const hasWarn =
      r.qa.missing_zh_names > 0 ||
      r.qa.high_lt_low_errors > 0 ||
      r.qa.cancel_treasury_failed > 0 ||
      r.qa.pct_format_anomaly > 0 ||
      r.qa.vwap_exception_count > 0;
    els.qaDot.className = `qa-dot ${hasWarn ? "warn" : "ok"}`;
    els.qaStatus.textContent =
      r.qa.vwap_exception_count > 0
        ? `QA 例外 ${r.qa.vwap_exception_count} 筆`
        : "全部核對通過";
    els.lateCount.textContent = `補報 ${r.late_count} 筆 · 點按查看詳情`;

    const currencies = Object.keys(r.currency_totals || {});
    const extra = currencies.filter((c) => c !== "HKD" && c !== "RMB");
    const chipDefs = [
      { key: "ALL", label: "全部" },
      { key: "HKD", label: "HKD 港元" },
      { key: "RMB", label: "RMB 人民幣" },
      ...extra.map((c) => ({ key: c, label: `${c} ${unitLabel(c)}` })),
    ];
    if (!chipDefs.some((x) => x.key === state.currency)) state.currency = "ALL";
    els.currencyChips.innerHTML = chipDefs
      .map(
        (c) =>
          `<button class="chip ${state.currency === c.key ? "active" : ""}" data-curr="${c.key}" type="button">${c.label}</button>`
      )
      .join("");
  }

  function getFilteredSortedRecords() {
    if (!state.report) return [];
    let list = [...state.report.records];

    if (state.currency !== "ALL") {
      list = list.filter((r) => r.currency === state.currency);
    }

    const q = state.query.trim().toLowerCase();
    if (q) {
      const stripped = q.replace(/^0+/, "");
      list = list.filter(
        (r) =>
          r.code.includes(q) ||
          (stripped && r.code.replace(/^0+/, "").includes(stripped)) ||
          r.name_zh.toLowerCase().includes(q) ||
          r.company_en.toLowerCase().includes(q)
      );
    }

    if (state.tab === "mcap_pct") {
      list.sort((a, b) => {
        const ra = getBuybackToMcapRatio(a);
        const rb = getBuybackToMcapRatio(b);
        const aNull = ra == null ? 1 : 0;
        const bNull = rb == null ? 1 : 0;
        if (aNull !== bNull) return aNull - bNull;
        if ((rb ?? 0) !== (ra ?? 0)) return (rb ?? 0) - (ra ?? 0);
        return a.code.localeCompare(b.code);
      });
    } else if (state.tab === "pct") {
      list.sort((a, b) => {
        const aNull = a.cumulative_pct == null ? 1 : 0;
        const bNull = b.cumulative_pct == null ? 1 : 0;
        if (aNull !== bNull) return aNull - bNull;
        if ((b.cumulative_pct ?? 0) !== (a.cumulative_pct ?? 0)) {
          return (b.cumulative_pct ?? 0) - (a.cumulative_pct ?? 0);
        }
        return a.code.localeCompare(b.code);
      });
    } else if (state.tab === "amount") {
      list.sort((a, b) => {
        const ra = currencyRank(a.currency);
        const rb = currencyRank(b.currency);
        if (ra !== rb) return ra - rb;
        if (a.currency !== b.currency) return a.currency.localeCompare(b.currency);
        if ((b.aggregate_price ?? 0) !== (a.aggregate_price ?? 0)) {
          return (b.aggregate_price ?? 0) - (a.aggregate_price ?? 0);
        }
        return a.code.localeCompare(b.code);
      });
    }
    return list;
  }

  function renderList() {
    const rows = getFilteredSortedRecords();
    els.resultCount.textContent = `${rows.length} 筆`;

    if (!rows.length) {
      els.listContainer.innerHTML = `<div class="status-box">找不到符合條件的回購紀錄。</div>`;
      return;
    }

    els.listContainer.innerHTML = rows
      .map((r, idx) => {
        const currClass = r.currency === "RMB" ? "rmb" : "";
        const priceRange =
          r.high_price === r.low_price
            ? formatPrice(r.high_price)
            : `${formatPrice(r.low_price)} – ${formatPrice(r.high_price)}`;
        const disposeText =
          r.for_cancellation > 0 && r.for_treasury > 0
            ? "註銷+庫存"
            : r.for_cancellation > 0
            ? "擬註銷"
            : r.for_treasury > 0
            ? "庫存股"
            : "未列明";

        const q = state.quotes[r.code];
        let livePriceHtml = `<span class="chg-flat">載入中…</span>`;
        let liveMcapHtml = `<span class="chg-flat">—</span>`;
        let liveRatioHtml = `<span class="chg-flat">—</span>`;

        if (q) {
          const sym = currSymbol(q.quoteCurrency);
          const chg = q.changePct || 0;
          const chgCls = chg > 0 ? "chg-up" : chg < 0 ? "chg-down" : "chg-flat";
          const chgSign = chg > 0 ? "+" : "";
          livePriceHtml = `${sym}${formatPrice(q.price)} <span class="${chgCls}">(${chgSign}${chg.toFixed(2)}%)</span>`;
          liveMcapHtml = formatMktCapYi(q.totalMktCapYi, q.quoteCurrency);
          const ratio = getBuybackToMcapRatio(r);
          if (ratio != null) {
            const bps = ratio * 10000;
            liveRatioHtml = bps >= 100 ? `${(ratio * 100).toFixed(2)}%` : `${bps.toFixed(2)} bps`;
          }
        }

        return `
          <article class="stock-card" data-idx="${idx}">
            <div class="stock-top">
              <div class="stock-id">
                <div class="stock-name-line">
                  <span class="stock-code tabular">${escapeHtml(r.code)}</span>
                  <span class="stock-name">${escapeHtml(r.name_zh)}</span>
                </div>
                <div class="stock-sub">
                  <span class="tag-pill ${currClass}">${escapeHtml(r.currency)}</span>
                  <span class="tag-pill">${escapeHtml(r.sec_type)}</span>
                  <span>${disposeText}</span>
                </div>
              </div>
              <div class="stock-right">
                <div class="stock-amount tabular">${formatCompactMoney(r.aggregate_price, r.currency)}</div>
                <div class="stock-pct tabular">累計 ${formatPct(r.cumulative_pct)}</div>
              </div>
            </div>
            <div class="live-row">
              <div class="metric-item">
                <span class="metric-k">即時股價</span>
                <span class="metric-v tabular">${livePriceHtml}</span>
              </div>
              <div class="metric-item">
                <span class="metric-k">即時總市值</span>
                <span class="metric-v tabular">${liveMcapHtml}</span>
              </div>
              <div class="metric-item">
                <span class="metric-k">當日回購佔市值</span>
                <span class="metric-v tabular">${liveRatioHtml}</span>
              </div>
            </div>
            <div class="stock-metrics">
              <div class="metric-item">
                <span class="metric-k">回購股數</span>
                <span class="metric-v tabular">${formatInt(r.shares)} 股</span>
              </div>
              <div class="metric-item">
                <span class="metric-k">回購價格區間</span>
                <span class="metric-v tabular">${priceRange}</span>
              </div>
              <div class="metric-item">
                <span class="metric-k">原幣總代價</span>
                <span class="metric-v tabular">${formatInt(r.aggregate_price)}</span>
              </div>
            </div>
          </article>
        `;
      })
      .join("");

    els.listContainer.querySelectorAll(".stock-card").forEach((card) => {
      card.addEventListener("click", () => {
        const item = rows[Number(card.dataset.idx)];
        if (item) openDetailSheet(item);
      });
    });
  }

  function openDetailSheet(rec) {
    const unit = unitLabel(rec.currency);
    const q = state.quotes[rec.code];
    const ratio = getBuybackToMcapRatio(rec);
    els.detailTitle.textContent = `${rec.code} ${rec.name_zh}`;

    const livePairs = q
      ? [
          ["即時股價", `${currSymbol(q.quoteCurrency)}${formatPrice(q.price)} (${q.changePct >= 0 ? "+" : ""}${q.changePct.toFixed(2)}%)`],
          ["即時總市值", formatMktCapYi(q.totalMktCapYi, q.quoteCurrency)],
          [
            "港股流通市值",
            q.hkMktCapYi != null ? formatMktCapYi(q.hkMktCapYi, q.quoteCurrency) : "—",
          ],
          [
            "當日回購佔即時總市值",
            ratio != null ? `${(ratio * 10000).toFixed(2)} bps（${(ratio * 100).toFixed(4)}%）` : "—",
          ],
          [
            "回購均價 vs 即時現價",
            rec.vwap != null && q.price > 0 && (rec.currency === q.quoteCurrency || (rec.currency === "RMB" && q.quoteCurrency === "CNY"))
              ? `${(((rec.vwap - q.price) / q.price) * 100).toFixed(2)}%`
              : "跨幣種（見匯率折算）",
          ],
          ["報價時間", q.quoteTime || "即時"],
        ]
      : [["即時股價／市值", "連線讀取中…"]];

    const pairs = [
      ...livePairs,
      ["五位文字股號", rec.code],
      ["官方核實繁體中文名稱", rec.name_zh],
      ["官方英文名稱", rec.company_en],
      ["交易日期", rec.trading_date],
      ["證券類別", rec.sec_type],
      ["累計回購佔授權決議日股本比例", formatPct(rec.cumulative_pct)],
      ["回購總代價原幣（畫面整數）", `${formatInt(rec.aggregate_price)} ${unit}`],
      ["回購股數", `${formatInt(rec.shares)} 股`],
      ["最高價", `${formatPrice(rec.high_price)} ${unit}`],
      ["最低價", `${formatPrice(rec.low_price)} ${unit}`],
      ["推算均價 (VWAP)", rec.vwap != null ? `${rec.vwap.toFixed(4)} ${unit}` : "—"],
      ["幣種", rec.currency],
      ["回購方式", rec.method],
      ["擬註銷股數", formatInt(rec.for_cancellation)],
      ["庫存股數", formatInt(rec.for_treasury)],
      ["授權下累計回購股數", formatInt(rec.cumulative_shares)],
    ];
    els.detailTable.innerHTML = pairs
      .map(([k, v]) => `<tr><td>${escapeHtml(k)}</td><td class="tabular">${escapeHtml(v)}</td></tr>`)
      .join("");
    els.detailSheet.classList.add("open");
    els.detailSheet.setAttribute("aria-hidden", "false");
  }

  function openQaSheet() {
    const r = state.report;
    if (!r) return;
    const rows = [
      ["官方來源", `<a href="${escapeHtml(r.source_url)}" target="_blank" rel="noopener" style="color:var(--navy)">開啟 HKEX 原始連結</a>`],
      ["即時報價來源", "騰訊財經港股即時行情接口（qt.gtimg.cn）＋ 實時匯率接口"],
      ["登載日", r.publish_date],
      ["目標交易日", r.target_trading_date],
      ["匯出中文檔名", r.xlsx_filename],
      ["官方原始檔大小", `${formatInt(r.file_size_bytes)} bytes`],
      ["SHA256", r.sha256.slice(0, 20) + "…"],
      ["官方全部資料列", `${r.total_official_rows} 筆`],
      ["目標交易日紀錄", `${r.target_count} 筆（唯一股號 ${r.target_unique_codes} 隻）`],
      ["補報紀錄", `${r.late_count} 筆（完整保留於「官方原始欄位」）`],
      ["日期分布", JSON.stringify(r.date_distribution)],
      ["繁中名稱缺口", `${r.qa.missing_zh_names} 筆`],
      ["最高價 ≥ 最低價異常", `${r.qa.high_lt_low_errors} 筆`],
      ["VWAP 範圍例外", `${r.qa.vwap_exception_count} 筆`],
      ["VWAP 例外說明", r.qa.vwap_exception_notes],
      ["註銷＋庫存核對失敗", `${r.qa.cancel_treasury_failed} 筆（可核對 ${r.qa.cancel_treasury_checkable} / 空白 ${r.qa.cancel_treasury_blank}）`],
      ["百分比格式異常", `${r.qa.pct_format_anomaly} 筆`],
      ["Excel 結構", "6 分頁 · A:M 共 13 欄 · 原幣 #,##0 · 股價 #,##0.00"],
    ];
    els.qaTable.innerHTML = rows
      .map(([k, v]) => `<tr><td>${escapeHtml(k)}</td><td class="tabular">${k === "官方來源" ? v : escapeHtml(v)}</td></tr>`)
      .join("");
    els.qaSheet.classList.add("open");
    els.qaSheet.setAttribute("aria-hidden", "false");
  }

  function closeSheet(el) {
    el.classList.remove("open");
    el.setAttribute("aria-hidden", "true");
  }

  async function tryFetchJson(url) {
    const res = await fetch(url, { cache: "no-store" });
    const ct = res.headers.get("content-type") || "";
    if (!res.ok || !ct.includes("application/json")) {
      throw new Error(`HTTP ${res.status}`);
    }
    return res.json();
  }

  async function loadReport(publishDate = null) {
    state.loading = true;
    els.listContainer.innerHTML = `<div class="status-box">正在讀取港交所官方主板回購報告…</div>`;
    try {
      let data = null;
      if (!state.staticMode) {
        try {
          const qs = publishDate ? `?date=${encodeURIComponent(publishDate)}` : "";
          data = await tryFetchJson(`./api/report${qs}`);
        } catch (_) {
          state.staticMode = true;
        }
      }
      if (!data) {
        let targetDate = publishDate;
        if (!targetDate) {
          if (!state.dates.length) {
            const meta = await tryFetchJson("./data/dates.json");
            state.dates = meta.dates || [];
            targetDate = meta.latest || state.dates[0];
          } else {
            targetDate = state.dates[0];
          }
        }
        data = await tryFetchJson(`./data/reports/${encodeURIComponent(targetDate)}.json`).catch(() => {
          throw new Error(`靜態庫暫無 ${targetDate} 的報告，請由上方快速日期標籤選取已同步登載日。`);
        });
      }

      state.report = data;
      state.selectedDate = data.publish_date;
      if (!state.dates.includes(data.publish_date)) {
        state.dates = [data.publish_date, ...state.dates].sort().reverse();
      }
      renderDatePills();
      renderSummary();
      renderList();
      fetchLiveQuotes(false);
    } catch (err) {
      els.listContainer.innerHTML = `<div class="status-box">${escapeHtml(err.message)}</div>`;
      showToast(err.message);
    } finally {
      state.loading = false;
    }
  }

  async function exportFile(type) {
    if (!state.report) return;
    const isXlsx = type === "xlsx";
    const btn = isXlsx ? els.btnExportXlsx : els.btnExportXls;
    const origText = btn.textContent;
    btn.disabled = true;
    btn.textContent = isXlsx ? "正在準備中文 Excel…" : "下載中…";

    try {
      const pubDate = state.report.publish_date;
      let res = null;
      if (!state.staticMode) {
        res = await fetch(`./api/export/${type}?date=${encodeURIComponent(pubDate)}`);
      }
      if (!res || !res.ok) {
        res = await fetch(`./data/${type}/${encodeURIComponent(pubDate)}.${type}`);
      }
      if (!res.ok) {
        if (!isXlsx && state.report.source_url) {
          window.open(state.report.source_url, "_blank", "noopener");
          showToast("已開啟港交所官方原檔連結");
          return;
        }
        throw new Error("匯出失敗，請重試");
      }

      const blob = await res.blob();
      const filename = isXlsx ? state.report.xlsx_filename : state.report.xls_filename;
      const mime = isXlsx
        ? "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
        : "application/vnd.ms-excel";

      const file = new File([blob], filename, { type: mime });
      if (navigator.canShare && navigator.canShare({ files: [file] })) {
        try {
          await navigator.share({ files: [file], title: filename });
          showToast("已開啟 iOS 分享選單");
          return;
        } catch (shareErr) {
          if (shareErr && shareErr.name === "AbortError") return;
        }
      }

      const dlUrl = URL.createObjectURL(blob);
      const a = document.createElement("a");
      a.href = dlUrl;
      a.download = filename;
      document.body.appendChild(a);
      a.click();
      a.remove();
      setTimeout(() => URL.revokeObjectURL(dlUrl), 3000);
      showToast(`已下載：${filename}`);
    } catch (err) {
      showToast(err.message || "匯出失敗");
    } finally {
      btn.disabled = false;
      btn.textContent = origText;
    }
  }

  // Event bindings
  els.datePills.addEventListener("click", (e) => {
    const btn = e.target.closest(".date-pill");
    if (!btn) return;
    const d = btn.dataset.date;
    if (d && d !== state.selectedDate) loadReport(d);
  });

  els.customDate.addEventListener("change", () => {
    if (els.customDate.value) loadReport(els.customDate.value);
  });

  document.querySelectorAll(".seg-btn").forEach((btn) => {
    btn.addEventListener("click", () => {
      document.querySelectorAll(".seg-btn").forEach((b) => {
        b.classList.remove("active");
        b.setAttribute("aria-selected", "false");
      });
      btn.classList.add("active");
      btn.setAttribute("aria-selected", "true");
      state.tab = btn.dataset.tab;
      renderList();
    });
  });

  els.currencyChips.addEventListener("click", (e) => {
    const chip = e.target.closest(".chip");
    if (!chip) return;
    state.currency = chip.dataset.curr;
    els.currencyChips.querySelectorAll(".chip").forEach((c) => {
      c.classList.toggle("active", c.dataset.curr === state.currency);
    });
    renderList();
  });

  els.searchInput.addEventListener("input", () => {
    state.query = els.searchInput.value;
    els.searchClear.classList.toggle("visible", state.query.length > 0);
    renderList();
  });

  els.searchClear.addEventListener("click", () => {
    els.searchInput.value = "";
    state.query = "";
    els.searchClear.classList.remove("visible");
    renderList();
  });

  els.btnExportXlsx.addEventListener("click", () => exportFile("xlsx"));
  els.btnExportXls.addEventListener("click", () => exportFile("xls"));
  els.btnRefresh.addEventListener("click", () => {
    showToast("正在重新讀取回購資料與即時股價…");
    loadReport(state.selectedDate);
  });
  els.btnQuoteRefresh.addEventListener("click", () => {
    showToast("正在刷新即時股價與市值…");
    fetchLiveQuotes(false);
  });
  els.chkAutoQuote.addEventListener("change", () => {
    state.autoQuote = els.chkAutoQuote.checked;
    showToast(state.autoQuote ? "已開啟 60 秒自動刷新股價" : "已暫停自動刷新股價");
  });

  els.btnQa.addEventListener("click", openQaSheet);
  els.qaCard.addEventListener("click", openQaSheet);
  els.detailClose.addEventListener("click", () => closeSheet(els.detailSheet));
  els.qaClose.addEventListener("click", () => closeSheet(els.qaSheet));

  [els.detailSheet, els.qaSheet].forEach((backdrop) => {
    backdrop.addEventListener("click", (e) => {
      if (e.target === backdrop) closeSheet(backdrop);
    });
  });

  els.btnTheme.addEventListener("click", () => {
    const root = document.documentElement;
    const current = root.getAttribute("data-theme");
    const isDark =
      current === "dark" ||
      (!current && window.matchMedia("(prefers-color-scheme: dark)").matches);
    root.setAttribute("data-theme", isDark ? "light" : "dark");
    showToast(isDark ? "已切換為淺色外觀" : "已切換為深色外觀");
  });

  if ("serviceWorker" in navigator) {
    navigator.serviceWorker.register("./sw.js").catch(() => {});
  }

  // Auto-refresh live stock prices & market caps every 60s
  setInterval(() => {
    if (state.autoQuote && document.visibilityState === "visible" && !state.loading) {
      fetchLiveQuotes(true);
    }
  }, 60000);

  async function init() {
    try {
      const d = await tryFetchJson("./api/dates?limit=10");
      state.dates = d.dates || [];
      renderDatePills();
    } catch (_) {
      state.staticMode = true;
      try {
        const meta = await tryFetchJson("./data/dates.json");
        state.dates = meta.dates || [];
        renderDatePills();
      } catch (__) {}
    }
    await loadReport(null);
  }

  init();
})();
