(() => {
  "use strict";

  // ==================== CONSTANTS & S2T SEARCH MAP ====================
  const PRO_STORAGE_KEY = "hkex_pro_preview_v1";
  const THEME_STORAGE_KEY = "color-scheme";
  const WATCHLIST_STORAGE_KEY = "hkex_buyback_watchlist_v1";
  const DEFAULT_FX = { HKD: 1, RMB: 1.1727, CNY: 1.1727, USD: 7.8382, GBP: 10.0242, EUR: 8.3853, MYR: 1.76 };

  // Lightweight Simplified & HK-Variant -> Canonical Traditional map for omnibox search
  const S2T_MAP = {
    腾:"騰",讯:"訊",汇:"匯",滙:"匯",丰:"豐",团:"團",宁:"寧",远:"遠",矿:"礦",业:"業",药:"藥",葯:"藥",
    银:"銀",产:"產",东:"東",动:"動",华:"華",国:"國",际:"際",电:"電",车:"車",联:"聯",
    创:"創",医:"醫",软:"軟",网:"網",广:"廣",兴:"興",龙:"龍",达:"達",优:"優",恒:"恆",恆:"恆",
    证:"證",险:"險",储:"儲",邮:"郵",铁:"鐵",设:"設",运:"運",输:"輸",贸:"貿",资:"資",
    钢:"鋼",铜:"銅",铝:"鋁",气:"氣",纸:"紙",纤:"纖",饮:"飲",环:"環",卫:"衛",衞:"衛",洁:"潔",
    脑:"腦",机:"機",线:"線",綫:"線",缆:"纜",镜:"鏡",灯:"燈",乐:"樂",顺:"順",庆:"慶",阳:"陽",
    苏:"蘇",鲁:"魯",沪:"滬",陕:"陝",汉:"漢",厦:"廈",岛:"島",湾:"灣",蓝:"藍",绿:"綠",
    红:"紅",黄:"黃",锦:"錦",宝:"寶",凤:"鳳",鹏:"鵬",飞:"飛",马:"馬",迈:"邁",凯:"凱",
    莱:"萊",诺:"諾",赛:"賽",亚:"亞",欧:"歐",爱:"愛",杰:"傑",伟:"偉",锋:"鋒",锐:"銳",
    骏:"駿",驰:"馳",鸿:"鴻",诚:"誠",义:"義",礼:"禮",灵:"靈",梦:"夢",泽:"澤",涛:"濤",
    润:"潤",滨:"濱",济:"濟",赣:"贛",齐:"齊",丽:"麗",荣:"榮",誉:"譽",满:"滿",跃:"躍",
    领:"領",稳:"穩",众:"眾",畅:"暢",观:"觀",听:"聽",读:"讀",写:"寫",账:"賬",财:"財",
    经:"經",销:"銷",钻:"鑽",采:"採",选:"選",营:"營",维:"維",护:"護",构:"構",筑:"築",
    桥:"橋",仓:"倉",库:"庫",视:"視",频:"頻",声:"聲",响:"響",游:"遊",饭:"飯",馆:"館",
    疗:"療",养:"養",儿:"兒",学:"學",师:"師",范:"範",实:"實",验:"驗",测:"測",试:"試",
    审:"審",计:"計",务:"務",顾:"顧",问:"問",评:"評",咨:"諮",询:"詢",发:"發",装:"裝",
    饰:"飾",胶:"膠",农:"農",渔:"漁",粮:"糧",鱼:"魚",虫:"蟲",兽:"獸",贝:"貝",壳:"殼",
    锡:"錫",铅:"鉛",锌:"鋅",镍:"鎳",铬:"鉻",钨:"鎢",钛:"鈦",钴:"鈷",锂:"鋰",钾:"鉀",
    钠:"鈉",镁:"鎂",钙:"鈣",氢:"氫",场:"場",厂:"廠",岸:"岸",洲:"洲",关:"關",岭:"嶺",
    峡:"峽",庙:"廟",宫:"宮",厅:"廳",园:"園",门:"門",户:"戶",墙:"牆",顶:"頂",锁:"鎖",
    钟:"鐘",柜:"櫃",锅:"鍋",书:"書",画:"畫",简:"簡",册:"冊",录:"錄",传:"傳",记:"記",
    节:"節",词:"詞",语:"語",话:"話",韵:"韻",昼:"晝",风:"風",雾:"霧",云:"雲",热:"熱",
    温:"溫",干:"乾",湿:"濕",废:"廢",长:"長",浅:"淺",宽:"寬",轻:"輕",缓:"緩",旧:"舊",
    内:"內",后:"後",边:"邊",侧:"側",间:"間",断:"斷",弯:"彎",圆:"圓",结:"結",虚:"虛",
    余:"餘",归:"歸",属:"屬",损:"損",税:"稅",费:"費",债:"債",权:"權",现:"現",流:"流",
    贷:"貸",还:"還",赔:"賠",偿:"償",赚:"賺",亏:"虧",涨:"漲",增:"增",减:"減",扩:"擴",
    缩:"縮",买:"買",卖:"賣",购:"購",订:"訂",单:"單",货:"貨",价:"價",数:"數",总:"總",
    并:"併",独:"獨",协:"協",竞:"競",争:"爭",胜:"勝",负:"負",强:"強",开:"開",启:"啟",啓:"啟",
    闭:"閉",对:"對",错:"錯",恶:"惡",净:"淨",变:"變",划:"劃",决:"決",执:"執",继:"繼",
    续:"續",终:"終",准:"準",与:"與",报:"報",处:"處",注:"註",授:"授",议:"議",董:"董",
    监:"監",办:"辦",术:"術",导:"導",队:"隊",员:"員",应:"應",伙:"夥",头:"頭",标:"標",
    筹:"籌",亿:"億",万:"萬",两:"兩",个:"個",体:"體",半:"半",芯:"芯",片:"片",
    无:"無",极:"極",为:"為",这:"這",里:"裏",裡:"裏",么:"麼",双:"雙",千:"千",
    陆:"陸",港:"港",台:"臺",檯:"臺",澳:"澳",美:"美",中:"中",海:"海",油:"油",
    群:"群",羣:"群",峰:"峰",峯:"峰",着:"著",迹:"跡",蹟:"跡",制:"製",
    煤:"煤",神:"神",能:"能",源:"源",空:"空",航:"航",船:"船",物:"物",递:"遞",餐:"餐",
    娱:"娛",戏:"戲",媒:"媒",教:"教",培:"培",训:"訓",地:"地",纺:"紡",
    织:"織",印:"印",包:"包",饲:"飼",肥:"肥",仪:"儀",络:"絡",算:"算",据:"據",
    智:"智",互:"互",租:"租",赁:"賃",综:"綜",水:"水",燃:"燃",暖:"暖",弃:"棄",
    康:"康",百:"百",威:"威",招:"招",平:"平",安:"安",信:"信",工:"工",
    建:"建",交:"交",民:"民",浦:"浦",光:"光",太:"太",新:"新",寿:"壽",
    邦:"邦",友:"友",携:"攜",程:"程",易:"易",快:"快",手:"手",哔:"嗶",哩:"哩",
    想:"想",小:"小",米:"米",理:"理",蔚:"蔚",比:"比",迪:"迪",吉:"吉",利:"利",
    踏:"踏",李:"李",申:"申",牛:"牛",夫:"夫",泉:"泉",
    雪:"雪",啤:"啤",青:"青",底:"底",捞:"撈",
    科:"科",碧:"碧",桂:"桂",湖:"湖",基:"基",
    古:"古",展:"展",昆:"昆",仑:"崙",紫:"紫",金:"金",洛:"洛",钼:"鉬",兖:"兗",
    控:"控",明:"明",德:"德",生:"生",翰:"翰",森:"森",
    石:"石",四:"四",瑞:"瑞",舜:"舜",宇:"宇",技:"技",虹:"虹",
    维:"維",尔:"爾",家:"家",南:"南",泰:"泰",所:"所",渣:"渣",打:"打",香:"香",
    大:"大",商:"商",通:"通",越:"越",秀:"秀",京:"京",方:"方",精:"精",
    耐:"耐",世:"世",特:"特",拓:"拓",璞:"璞",布:"布",可:"可",酷:"酷",派:"派"
  };

  function normalizeSearchText(str) {
    if (!str) return "";
    let out = "";
    const low = String(str).toLowerCase();
    for (let i = 0; i < low.length; i++) {
      const ch = low[i];
      out += S2T_MAP[ch] || ch;
    }
    return out;
  }

  function matchesQuery(qNorm, code, nameZh, companyEn) {
    if (!qNorm) return true;
    const c = String(code || "");
    if (/^\d+$/.test(qNorm)) {
      if (qNorm.length >= 5) return c === qNorm;
      const stripped = qNorm.replace(/^0+/, "");
      const codeStripped = c.replace(/^0+/, "");
      if (qNorm.startsWith("0")) {
        return c.includes(qNorm) || (!!stripped && codeStripped === stripped);
      }
      if (stripped && codeStripped === stripped) return true;
      return qNorm.length >= 2 && c.includes(qNorm);
    }
    if (normalizeSearchText(nameZh).includes(qNorm)) return true;
    if (String(companyEn || "").toLowerCase().includes(qNorm)) return true;
    return false;
  }

  // ==================== STATE ====================
  const state = {
    page: "daily", // daily | changes | screener | financials | pro
    proPreview: true,
    staticMode: false,

    // Watchlist (persisted locally)
    watchlist: new Set(),

    // Core datasets
    dates: [],
    datesMeta: null,
    historyIndex: null,
    companiesSummary: null,
    summaryByCode: {},
    dailyChanges: null,
    financials: null,
    qaOutliers: null,
    historyShards: {}, // year -> parsed shard JSON
    historyByDate: {}, // trading_date -> rows[]
    historyLoading: {},

    // Live quotes & FX
    fxToHkd: { ...DEFAULT_FX },
    fxSource: "預設基準",
    quotes: {}, // code5 -> { price, prevClose, changePct, hkMktCapYi, totalMktCapYi, peTtm, pb, divYield, issuedShares, quoteCurrency, quoteTime }
    quoteUpdatedAt: null,
    autoQuote: true,
    liveFetching: false,

    // Tab 1: Daily
    dailyDate: null, // publish_date OR trading_date when historical
    dailyIsHistorical: false,
    dailyReport: null,
    dailySort: "amount",
    dailyCurr: "ALL",
    dailyQuery: "",
    dailyViewMode: "auto", // auto | cards | table

    // Tab 2: Changes
    chgTargetDate: null,
    chgBaseDate: null,
    chgGap: 1,
    chgBucket: "newly_initiated",
    chgQuery: "",
    chgWatchOnly: false,
    chgData: null,

    // Tab 3: Screener
    scrWindow: "2026",
    scrPreset: null,
    scrQuery: "",
    scrSort: "amount",
    scrWatchOnly: false,
    scrMinMcapYi: 0,
    scrCustomRows: null,
    scrStartDate: "2026-01-01",
    scrEndDate: null,
    scrLastFiltered: [],

    // Tab 4: Financials
    finQuery: "",
    finOrg: "ALL",
    finWatchOnly: false,
    finMinMcapYi: 20, // default >= 20億港元
    finOnlyClean: false,
    finOnlyNetCash: false,
    finSort: "total_yield",

    // Company Deep-Dive Dialog
    activeCode: null,
    activeDetailTab: "timeline",
    timelineRange: "all", // 90d | 2026 | all
    finUnitMode: "hkd", // default 億港元 (hkd | orig)
    scenarioState: { bearMult: 10, baseMult: 12, bullMult: 15, baseFactor: 1.0 },
    lastChartPoints: [],
  };

  try {
    const savedPro = localStorage.getItem(PRO_STORAGE_KEY);
    if (savedPro === "0" || savedPro === "false") state.proPreview = false;
  } catch (_) {}

  function loadWatchlist() {
    try {
      const raw = localStorage.getItem(WATCHLIST_STORAGE_KEY);
      if (raw) {
        const arr = JSON.parse(raw);
        if (Array.isArray(arr)) {
          state.watchlist = new Set(arr.filter((x) => /^\d{5}$/.test(String(x))));
        }
      }
    } catch (_) {}
  }

  function saveWatchlist() {
    try {
      localStorage.setItem(WATCHLIST_STORAGE_KEY, JSON.stringify([...state.watchlist]));
    } catch (_) {}
  }

  loadWatchlist();

  // ==================== DOM HELPERS ====================
  const $ = (id) => document.getElementById(id);

  function escapeHtml(str) {
    return String(str ?? "")
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;")
      .replace(/'/g, "&#39;");
  }

  let toastTimer = null;
  function showToast(msg) {
    const el = $("toast");
    if (!el) return;
    el.textContent = msg;
    el.classList.add("show");
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => el.classList.remove("show"), 2600);
  }

  function unitLabel(curr) {
    switch ((curr || "").toUpperCase()) {
      case "HKD": return "港元";
      case "RMB":
      case "CNY": return "元人民幣";
      case "USD": return "美元";
      case "GBP": return "英鎊";
      case "EUR": return "歐元";
      case "MYR": return "馬幣";
      default: return curr || "";
    }
  }

  function isAShareRow(r) {
    if (!r) return false;
    const sec = String(r.sec_type || "").toUpperCase();
    const m = String(r.method || "").toLowerCase();
    return (
      sec.includes("A SHARE") ||
      sec.includes("DOMESTIC") ||
      m.includes("shanghai") ||
      m.includes("shenzhen") ||
      m.includes("chinext") ||
      m.includes("star market")
    );
  }

  function fmtYiFromMillions(valMillions) {
    if (valMillions == null || !Number.isFinite(Number(valMillions))) return "—";
    const yi = Number(valMillions) / 100;
    const abs = Math.abs(yi);
    if (abs >= 1000) return yi.toLocaleString("en-US", { maximumFractionDigits: 0 });
    if (abs >= 100) return yi.toLocaleString("en-US", { minimumFractionDigits: 1, maximumFractionDigits: 1 });
    return yi.toLocaleString("en-US", { minimumFractionDigits: 2, maximumFractionDigits: 2 });
  }

  function currCodePrefix(curr) {
    const c = (curr || "HKD").toUpperCase();
    if (c === "CNY" || c === "RMB") return "RMB ";
    return `${c} `;
  }

  function fmtCompactMoney(amount, curr = "HKD") {
    if (amount == null || !Number.isFinite(Number(amount))) return "—";
    const v = Number(amount);
    const sign = v < 0 ? "-" : "";
    const abs = Math.abs(v);
    const unit = unitLabel(curr);
    if (abs >= 1e8) return `${sign}${(abs / 1e8).toLocaleString("en-US", { minimumFractionDigits: 2, maximumFractionDigits: 2 })} 億${unit}`;
    if (abs >= 1e4) {
      const wan = abs / 1e4;
      const digits = wan >= 100 ? 0 : 1;
      return `${sign}${wan.toLocaleString("en-US", { minimumFractionDigits: digits, maximumFractionDigits: digits })} 萬${unit}`;
    }
    return `${sign}${Math.round(abs).toLocaleString("en-US")} ${unit}`;
  }

  function fmtShortHkd(amount) {
    if (amount == null || !Number.isFinite(Number(amount))) return "—";
    const v = Number(amount);
    const sign = v < 0 ? "-" : "";
    const abs = Math.abs(v);
    if (abs >= 1e12) return `${sign}${(abs / 1e12).toFixed(2)} 萬億港元`;
    if (abs >= 1e8) {
      const yi = abs / 1e8;
      const digits = yi >= 100 ? 1 : 2;
      return `${sign}${yi.toLocaleString("en-US", { minimumFractionDigits: digits, maximumFractionDigits: digits })} 億港元`;
    }
    if (abs >= 1e4) {
      const wan = abs / 1e4;
      const digits = wan >= 100 ? 0 : 1;
      return `${sign}${wan.toLocaleString("en-US", { minimumFractionDigits: digits, maximumFractionDigits: digits })} 萬港元`;
    }
    return `${sign}${Math.round(abs).toLocaleString("en-US")} 港元`;
  }

  function fmtMillions(val, curr = "HKD") {
    if (val == null || !Number.isFinite(Number(val))) return "—";
    const v = Number(val);
    const abs = Math.abs(v);
    const sign = v < 0 ? "-" : "";
    if (abs >= 100000) return `${sign}${(abs / 100).toFixed(0)} 億`;
    if (abs >= 1000) return `${sign}${Math.round(abs).toLocaleString("en-US")}`;
    return `${sign}${abs.toFixed(1)}`;
  }

  function fmtMcapYi(yi, curr = "HKD") {
    if (yi == null || !Number.isFinite(Number(yi)) || Number(yi) <= 0) return "—";
    const v = Number(yi);
    const unit = (curr || "HKD").toUpperCase() === "CNY" ? "億人民幣" : "億港元";
    if (v >= 10000) return `${(v / 10000).toFixed(2)} 萬${unit}`;
    if (v >= 100) return `${v.toLocaleString("en-US", { minimumFractionDigits: 1, maximumFractionDigits: 1 })} ${unit}`;
    return `${v.toFixed(2)} ${unit}`;
  }

  function fmtInt(n) {
    if (n == null || n === "") return "—";
    const num = Number(n);
    if (!Number.isFinite(num)) return String(n);
    return Math.round(num).toLocaleString("en-US");
  }

  function fmtPrice(p) {
    if (p == null || !Number.isFinite(Number(p))) return "—";
    const v = Number(p);
    const digits = Math.abs(v) < 1 ? 3 : 2;
    return v.toLocaleString("en-US", { minimumFractionDigits: digits, maximumFractionDigits: digits });
  }

  function fmtRatioPct(p, digits = 4) {
    if (p == null || !Number.isFinite(Number(p))) return "—";
    return `${(Number(p) * 100).toFixed(digits)}%`;
  }

  function fmtPctVal(p, digits = 2, showSign = false) {
    if (p == null || !Number.isFinite(Number(p))) return "—";
    const v = Number(p);
    const sign = showSign && v > 0 ? "+" : "";
    return `${sign}${v.toFixed(digits)}%`;
  }

  function fmtNum(v, digits = 2) {
    if (v == null || !Number.isFinite(Number(v))) return "—";
    return Number(v).toFixed(digits);
  }

  function toHkd(amount, curr) {
    if (amount == null || !Number.isFinite(Number(amount))) return null;
    const c = (curr || "HKD").toUpperCase();
    const rate = state.fxToHkd[c] ?? DEFAULT_FX[c] ?? 1;
    return Number(amount) * rate;
  }

  function currencyRank(curr) {
    const c = (curr || "").toUpperCase();
    if (c === "HKD") return 0;
    if (c === "RMB" || c === "CNY") return 1;
    if (c === "USD") return 2;
    return 3;
  }

  function getStockName(code, fallbackZh, fallbackEn) {
    const s = state.summaryByCode[code];
    const f = state.financials?.companies?.[code];
    return {
      zh: fallbackZh || s?.name_zh || f?.name_zh || code,
      en: fallbackEn || s?.company_en || "",
    };
  }

  function getEffectiveQuote(code) {
    const live = state.quotes[code];
    if (live && live.price > 0) return live;
    const fin = state.financials?.companies?.[code]?.val;
    if (fin && fin.price_hkd > 0) {
      return {
        price: fin.price_hkd,
        prevClose: null,
        changePct: fin.change_pct ?? 0,
        hkMktCapYi: fin.hk_mcap_hkd ? fin.hk_mcap_hkd / 1e8 : null,
        totalMktCapYi: fin.ah_mcap_hkd ? fin.ah_mcap_hkd / 1e8 : null,
        peTtm: fin.pe_ttm ?? null,
        pb: fin.pb ?? null,
        divYield: fin.div_yield_pretax ?? null,
        issuedShares: fin.issued_shares ?? null,
        quoteCurrency: "HKD",
        quoteTime: "財報快照",
        isSnapshot: true,
      };
    }
    return null;
  }

  function getLiveAhMcapHkd(code) {
    const q = getEffectiveQuote(code);
    if (!q || !q.totalMktCapYi || q.totalMktCapYi <= 0) return null;
    return toHkd(q.totalMktCapYi * 1e8, q.quoteCurrency || "HKD");
  }

  function getLivePriceHkd(code) {
    const q = getEffectiveQuote(code);
    if (!q || !q.price || q.price <= 0) return null;
    return toHkd(q.price, q.quoteCurrency || "HKD");
  }

  function getBuybackToMcapRatio(rec) {
    const mcapHkd = getLiveAhMcapHkd(rec.code);
    const bbHkd = toHkd(rec.aggregate_price, rec.currency || "HKD");
    if (!mcapHkd || mcapHkd <= 0 || !bbHkd || bbHkd <= 0) return null;
    return bbHkd / mcapHkd;
  }

  function isProUnlocked() {
    return Boolean(state.proPreview);
  }

  function isFreeDemoStock(code) {
    return code === "00700" || code === "00883";
  }

  function mandateGaugeHtml(cumPct) {
    if (cumPct == null || !Number.isFinite(Number(cumPct)) || Number(cumPct) <= 0) return "";
    const pct = Number(cumPct) * 100;
    const width = Math.min(100, (pct / 10) * 100);
    const cls = pct > 10 ? "danger" : pct >= 8.5 ? "warn" : "";
    const label = pct > 10 ? `${pct.toFixed(2)}% (逾10%)` : `${pct.toFixed(2)}% / 10%`;
    return `
      <div class="mandate-gauge-wrap" title="授權回購額度消耗進度（一般上限為總股本 10%）">
        <div class="mandate-gauge-track"><div class="mandate-gauge-fill ${cls}" style="width:${width.toFixed(1)}%"></div></div>
        <span class="mandate-gauge-text tabular">${label}</span>
      </div>`;
  }

  function starBtnHtml(code) {
    const active = state.watchlist.has(code);
    return `<button type="button" class="watch-star-btn ${active ? "active" : ""}" data-watch-code="${escapeHtml(code)}" aria-label="${active ? "移除自選" : "加入自選"}" aria-pressed="${active ? "true" : "false"}">${active ? "★" : "☆"}</button>`;
  }

  function syncWatchButtons() {
    document.querySelectorAll("[data-watch-code]").forEach((btn) => {
      const code = btn.dataset.watchCode;
      const active = state.watchlist.has(code);
      btn.classList.toggle("active", active);
      btn.textContent = active ? "★" : "☆";
      btn.setAttribute("aria-pressed", active ? "true" : "false");
    });
    const dBtn = $("detail-watch-btn");
    if (dBtn && state.activeCode) {
      const active = state.watchlist.has(state.activeCode);
      dBtn.classList.toggle("active", active);
      dBtn.textContent = active ? "★ 已自選" : "☆ 自選";
      dBtn.setAttribute("aria-pressed", active ? "true" : "false");
    }
    const watchChip = document.querySelector('#daily-currency-chips button[data-curr="WATCH"]');
    if (watchChip) {
      watchChip.textContent = `★ 自選${state.watchlist.size ? ` (${state.watchlist.size})` : ""}`;
    }
  }

  function toggleWatchlist(code) {
    if (!/^\d{5}$/.test(String(code || ""))) return;
    const info = getStockName(code);
    if (state.watchlist.has(code)) {
      state.watchlist.delete(code);
      showToast(`已移出自選：${code} ${info.zh}`);
    } else {
      state.watchlist.add(code);
      showToast(`已加入自選追蹤：${code} ${info.zh}`);
    }
    saveWatchlist();
    syncWatchButtons();
    renderWatchlistRadar();
    if (state.page === "daily" && state.dailyCurr === "WATCH") renderDailyList();
    if (state.page === "changes" && state.chgWatchOnly) renderChangesList();
    if (state.page === "screener" && state.scrWatchOnly) renderScreenerPage();
    if (state.page === "financials" && state.finWatchOnly) renderFinancialsPage();
  }

  function renderWatchlistRadar() {
    const strip = $("watchlist-radar-strip");
    if (!strip) return;
    if (!state.watchlist.size) {
      strip.hidden = true;
      strip.innerHTML = "";
      return;
    }
    const codes = [...state.watchlist];
    const dailyRecs = new Set((state.dailyReport?.records || []).map((r) => r.code));
    let activeToday = 0;
    let newly = 0, resumed = 0, stopped = 0, nearCap = 0, belowVwap = 0;

    const latestDt = state.dailyChanges?.dates?.[0];
    const dc = latestDt ? state.dailyChanges?.by_date?.[latestDt] : null;
    const newSet = new Set((dc?.newly_initiated || []).map((r) => r.code));
    const resSet = new Set((dc?.resumed || []).map((r) => r.code));
    const stopSet = new Set((dc?.stopped_1d || []).map((r) => r.code));

    for (const c of codes) {
      if (dailyRecs.has(c)) activeToday += 1;
      if (newSet.has(c)) newly += 1;
      if (resSet.has(c)) resumed += 1;
      if (stopSet.has(c)) stopped += 1;
      const s = state.summaryByCode[c];
      if (s?.latest_cum_pct != null && s.latest_cum_pct >= 0.085) nearCap += 1;
      const p = getLivePriceHkd(c);
      if (s && s.market_scope !== "A_ONLY" && !s.has_price_break && s.hk_vwap_2026_hkd && p && p < s.hk_vwap_2026_hkd) {
        belowVwap += 1;
      }
    }
    strip.hidden = false;
    strip.innerHTML = `
      <div><strong>★ 自選雷達（${codes.length} 隻）</strong>：當日回購 ${activeToday} · 新進場 ${newly} · 重啟 ${resumed} · 停手 ${stopped} · 逼近上限 ${nearCap} · 低於港股均價 ${belowVwap}</div>
      <button type="button" class="mini-btn" id="btn-radar-filter">篩選自選</button>`;
    $("btn-radar-filter")?.addEventListener("click", () => {
      state.dailyCurr = "WATCH";
      renderDailySummary();
      renderDailyList();
      document.getElementById("daily-currency-chips")?.scrollIntoView({ behavior: "smooth", block: "center" });
    });
  }

  function renderMarketPulse() {
    const body = $("market-pulse-body");
    const mp = state.historyIndex?.market_pulse;
    if (!body) return;
    if (!mp || !(mp.yearly_totals || []).length) {
      body.innerHTML = `<div class="panel-footnote">暫無全市場脈搏統計。</div>`;
      return;
    }
    const yearsHtml = (mp.yearly_totals || []).map((y) => `
      <div class="pulse-year-card">
        <div class="pulse-year-label">${escapeHtml(y.year)} 年</div>
        <div class="pulse-year-val tabular">${fmtShortHkd(y.amount_hkd).replace("港元", "")}</div>
        <div class="pulse-year-sub tabular">${y.companies} 間 · ${y.trading_days} 日</div>
      </div>`).join("");

    const months = mp.monthly_totals || [];
    const maxM = Math.max(...months.map((m) => m.amount_hkd || 0), 1);
    const W = 540, H = 132, pl = 44, pr = 8, pt = 12, pb = 24;
    const cw = W - pl - pr, ch = H - pt - pb;
    const step = cw / Math.max(months.length, 1);
    const bw = Math.max(4, step * 0.72);
    const bars = months.map((m, idx) => {
      const h = Math.max(2, ((m.amount_hkd || 0) / maxM) * ch);
      const x = pl + idx * step + (step - bw) / 2;
      const y = pt + ch - h;
      const is26 = String(m.month).startsWith("2026");
      const is25 = String(m.month).startsWith("2025");
      const fill = is26 ? "var(--brass)" : is25 ? "var(--navy)" : "var(--text-muted)";
      const labelTick = idx === 0 || idx === months.length - 1 || String(m.month).endsWith("-01");
      return `
        <rect x="${x.toFixed(1)}" y="${y.toFixed(1)}" width="${bw.toFixed(1)}" height="${h.toFixed(1)}" rx="1.5" fill="${fill}">
          <title>${escapeHtml(m.month)}：${fmtShortHkd(m.amount_hkd)}（${m.companies} 間公司）</title>
        </rect>
        ${labelTick ? `<text x="${(x + bw / 2).toFixed(1)}" y="${H - 7}" font-size="9.5" fill="var(--text-muted)" text-anchor="middle">${escapeHtml(String(m.month).slice(2))}</text>` : ""}`;
    }).join("");

    const kingsHtml = (mp.top_2026 || []).slice(0, 12).map((k) =>
      `<button type="button" class="chip" data-open-code="${escapeHtml(k.code)}">${escapeHtml(k.code)} ${escapeHtml(k.name_zh)} <span class="tabular">(${fmtShortHkd(k.amount_hkd).replace("港元", "")})</span></button>`
    ).join("");

    body.innerHTML = `
      <div class="pulse-years-row">${yearsHtml}</div>
      <div class="svg-chart-wrap">
        <svg viewBox="0 0 ${W} ${H}" role="img" aria-label="過去36個月全市場回購金額柱狀圖">
          <line x1="${pl}" y1="${pt + ch}" x2="${W - pr}" y2="${pt + ch}" stroke="var(--border-strong)" stroke-width="1"/>
          <text x="${pl - 5}" y="${pt + 7}" font-size="9.5" fill="var(--text-muted)" text-anchor="end">${fmtShortHkd(maxM).replace("港元", "")}</text>
          <text x="${pl - 5}" y="${pt + ch + 3}" font-size="9.5" fill="var(--text-muted)" text-anchor="end">0</text>
          ${bars}
        </svg>
      </div>
      <div>
        <div class="pulse-kings-label">2026 回購王快選 Top 12（點擊即開研究抽屜）</div>
        <div class="chip-group scroller-x">${kingsHtml}</div>
      </div>`;
  }

  // ==================== THEME TOGGLE (MWG dark-mode-toggle) ====================
  function getOsDark() {
    return window.matchMedia("(prefers-color-scheme: dark)").matches;
  }

  function getMetaScheme() {
    const meta = document.querySelector('meta[name="color-scheme"]');
    return meta ? meta.content : "light dark";
  }

  function setSchemePreference(pref) {
    const meta = document.querySelector('meta[name="color-scheme"]');
    if (!meta) return;
    if (pref === "light" || pref === "dark") {
      meta.content = pref;
      try { localStorage.setItem(THEME_STORAGE_KEY, pref); } catch (_) {}
    } else {
      meta.content = "light dark";
      try { localStorage.removeItem(THEME_STORAGE_KEY); } catch (_) {}
    }
    syncThemeSettingsUi();
    // Redraw canvas chart if open
    if ($("company-dialog").open && state.activeDetailTab === "timeline") {
      renderCompanyTimelineChart();
    }
  }

  function toggleTwoStateTheme() {
    const osDark = getOsDark();
    const curMeta = getMetaScheme();
    const currentlyDark = curMeta === "dark" || (curMeta !== "light" && osDark);
    const target = currentlyDark ? "light" : "dark";
    const osTheme = osDark ? "dark" : "light";
    if (target === osTheme) {
      setSchemePreference("system");
      showToast("已恢復跟隨系統外觀");
    } else {
      setSchemePreference(target);
      showToast(target === "dark" ? "已切換為深色外觀" : "已切換為淺色外觀");
    }
  }

  function syncThemeSettingsUi() {
    const cur = getMetaScheme();
    const pref = cur === "light" || cur === "dark" ? cur : "system";
    document.querySelectorAll("[data-theme-pref]").forEach((btn) => {
      btn.classList.toggle("active", btn.dataset.themePref === pref);
    });
  }

  window.addEventListener("storage", (e) => {
    if (e.key === THEME_STORAGE_KEY) {
      const meta = document.querySelector('meta[name="color-scheme"]');
      if (meta) {
        meta.content = e.newValue === "light" || e.newValue === "dark" ? e.newValue : "light dark";
      }
      syncThemeSettingsUi();
    }
  });

  // ==================== DIALOG LIGHT-DISMISS FALLBACK (MWG) ====================
  function setupDialog(dialogEl, closeBtnEl) {
    if (!dialogEl) return;
    if (closeBtnEl) {
      closeBtnEl.addEventListener("click", () => dialogEl.close());
    }
    // Mandatory Safari fallback when closedby isn't supported
    if (!("closedBy" in HTMLDialogElement.prototype)) {
      dialogEl.addEventListener("click", (event) => {
        if (event.target !== dialogEl) return;
        const rect = dialogEl.getBoundingClientRect();
        const inside =
          rect.top <= event.clientY &&
          event.clientY <= rect.top + rect.height &&
          rect.left <= event.clientX &&
          event.clientX <= rect.left + rect.width;
        if (!inside) dialogEl.close();
      });
    }
  }

  // ==================== DATA LOADING ====================
  async function tryFetchJson(url) {
    const res = await fetch(url, { cache: "no-store" });
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    const ct = res.headers.get("content-type") || "";
    if (!ct.includes("json")) {
      const txt = await res.text();
      return JSON.parse(txt);
    }
    return res.json();
  }

  async function fetchFxRates() {
    try {
      const ctrl = new AbortController();
      const t = setTimeout(() => ctrl.abort(), 5000);
      const res = await fetch("https://open.er-api.com/v6/latest/HKD", { signal: ctrl.signal, cache: "no-store" });
      clearTimeout(t);
      if (!res.ok) throw new Error("FX HTTP");
      const data = await res.json();
      const rates = data?.rates || {};
      if (rates.CNY) {
        state.fxToHkd.CNY = 1 / rates.CNY;
        state.fxToHkd.RMB = 1 / rates.CNY;
      }
      if (rates.USD) state.fxToHkd.USD = 1 / rates.USD;
      if (rates.GBP) state.fxToHkd.GBP = 1 / rates.GBP;
      if (rates.EUR) state.fxToHkd.EUR = 1 / rates.EUR;
      state.fxSource = "open.er-api.com 即時";
    } catch (_) {
      // Fallback to history_index / default
    }
  }

  async function loadCoreMetadata() {
    const results = await Promise.allSettled([
      tryFetchJson("./data/dates.json"),
      tryFetchJson("./data/history_index.json"),
      tryFetchJson("./data/companies_summary.json"),
      tryFetchJson("./data/daily_changes.json"),
      tryFetchJson("./data/qa_outliers.json"),
    ]);

    if (results[0].status === "fulfilled") {
      state.datesMeta = results[0].value;
      state.dates = results[0].value.dates || [];
    }
    if (results[1].status === "fulfilled") {
      state.historyIndex = results[1].value;
      if (state.historyIndex.fx_to_hkd) {
        state.fxToHkd = { ...state.fxToHkd, ...state.historyIndex.fx_to_hkd };
        state.fxSource = "資料庫同步匯率";
      }
      state.scrEndDate = state.historyIndex.max_trading_date || null;
      if ($("scr-end-date") && state.scrEndDate) {
        $("scr-end-date").value = state.scrEndDate;
      }
    }
    if (results[2].status === "fulfilled") {
      state.companiesSummary = results[2].value;
      state.summaryByCode = {};
      for (const c of state.companiesSummary.companies || []) {
        state.summaryByCode[c.code] = c;
      }
    }
    if (results[3].status === "fulfilled") {
      state.dailyChanges = results[3].value;
    }
    if (results[4].status === "fulfilled") {
      state.qaOutliers = results[4].value;
    }

    renderDatePills();
    updateHistoryKpi();
    renderMarketPulse();
    renderWatchlistRadar();
    populateChangeDateSelectors();
    renderSyncCenter();
  }

  let financialsPromise = null;
  async function ensureFinancialsLoaded() {
    if (state.financials) return state.financials;
    if (financialsPromise) return financialsPromise;
    financialsPromise = tryFetchJson("./data/financials_5y.json")
      .then((data) => {
        state.financials = data;
        if (state.page === "daily") {
          renderDailySummary();
          renderDailyList();
        }
        if (state.page === "financials") renderFinancialsPage();
        if (state.page === "screener") renderScreenerPage();
        if ($("company-dialog").open && state.activeCode) renderCompanyDialogContent();
        renderWatchlistRadar();
        renderSyncCenter();
        return data;
      })
      .catch(() => {
        financialsPromise = null;
        return null;
      });
    return financialsPromise;
  }

  async function ensureHistoryYearLoaded(year) {
    const y = Number(year);
    if (!Number.isFinite(y)) return null;
    if (state.historyShards[y]) return state.historyShards[y];
    if (state.historyLoading[y]) return state.historyLoading[y];

    const p = tryFetchJson(`./data/history_${y}.json`)
      .then((shard) => {
        state.historyShards[y] = shard;
        // Index rows by trading_date for fast lookup
        for (const row of shard.rows || []) {
          const td = row[0];
          if (!state.historyByDate[td]) state.historyByDate[td] = [];
          state.historyByDate[td].push({ shard, row });
        }
        return shard;
      })
      .finally(() => {
        delete state.historyLoading[y];
      });
    state.historyLoading[y] = p;
    return p;
  }

  async function ensureAllHistoryLoaded() {
    const years = (state.historyIndex?.shards || []).map((s) => s.year);
    const fallback = [2024, 2025, 2026];
    const targetYears = years.length ? years : fallback;
    await Promise.allSettled(targetYears.map((y) => ensureHistoryYearLoaded(y)));
  }

  // ==================== LIVE QUOTES (qt.gtimg.cn GBK) ====================
  async function fetchLiveQuotesForCodes(codes, silent = false) {
    const uniq = [...new Set(codes.filter((c) => /^\d{5}$/.test(String(c))))];
    if (!uniq.length || state.liveFetching) return;
    state.liveFetching = true;

    if (!silent) {
      $("live-dot").className = "live-dot warn";
      $("live-status-text").textContent = `正在更新 ${uniq.length} 隻即時報價與市值…`;
    }

    let updated = 0;
    const batchSize = 50;
    try {
      await fetchFxRates();
      for (let i = 0; i < uniq.length; i += batchSize) {
        const batch = uniq.slice(i, i + batchSize).map((c) => `hk${c}`).join(",");
        const ctrl = new AbortController();
        const timer = setTimeout(() => ctrl.abort(), 7500);
        try {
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
          for (const line of text.split("\n")) {
            const m = line.match(/v_hk(\d{5})="([^"]*)"/);
            if (!m) continue;
            const code = m[1];
            const parts = m[2].split("~");
            if (parts.length < 46) continue;
            const price = parseFloat(parts[3]);
            if (!Number.isFinite(price) || price <= 0) continue;
            const prevClose = parseFloat(parts[4]);
            const changePct = parseFloat(parts[32]);
            const peStatic = parseFloat(parts[39]);
            const hkMcapYi = parseFloat(parts[44]);
            const totalMcapYi = parseFloat(parts[45]);
            const divYield = parseFloat(parts[47]);
            const peTtm = parseFloat(parts[57]);
            const pb = parseFloat(parts[58]);
            const issuedShares = parseFloat(parts[69]);
            const qCurrRaw = parts[parts.length - 3];
            const quoteCurrency = ["HKD", "CNY", "RMB", "USD"].includes(qCurrRaw) ? qCurrRaw : "HKD";
            state.quotes[code] = {
              price,
              prevClose: Number.isFinite(prevClose) ? prevClose : null,
              changePct: Number.isFinite(changePct) ? changePct : 0,
              hkMktCapYi: Number.isFinite(hkMcapYi) && hkMcapYi > 0 ? hkMcapYi : null,
              totalMktCapYi: Number.isFinite(totalMcapYi) && totalMcapYi > 0 ? totalMcapYi : (Number.isFinite(hkMcapYi) && hkMcapYi > 0 ? hkMcapYi : null),
              peTtm: Number.isFinite(peTtm) && peTtm > 0 ? peTtm : (Number.isFinite(peStatic) && peStatic > 0 ? peStatic : null),
              pb: Number.isFinite(pb) && pb > 0 ? pb : null,
              divYield: Number.isFinite(divYield) ? divYield : null,
              issuedShares: Number.isFinite(issuedShares) && issuedShares > 0 ? issuedShares : null,
              quoteCurrency,
              quoteTime: parts[30] || "",
              isSnapshot: false,
            };
            updated += 1;
          }
        } catch (_) {
          clearTimeout(timer);
        }
      }

      if (updated > 0) {
        const nowHkt = new Intl.DateTimeFormat("zh-HK", {
          timeZone: "Asia/Hong_Kong",
          hour: "2-digit",
          minute: "2-digit",
          second: "2-digit",
          hour12: false,
        }).format(new Date());
        state.quoteUpdatedAt = nowHkt;
        $("live-dot").className = "live-dot ok";
        $("live-status-text").textContent = `即時報價已更新（${updated}/${uniq.length} 隻・${nowHkt} HKT）`;
        if (state.page === "daily") {
          renderDailySummary();
          renderDailyList();
        } else if (state.page === "changes") {
          renderChangesList();
        } else if (state.page === "screener") {
          renderScreenerPage();
        } else if (state.page === "financials") {
          renderFinancialsPage();
        }
        if ($("company-dialog").open && state.activeCode) {
          renderCompanyDialogContent();
        }
        renderWatchlistRadar();
      } else {
        $("live-dot").className = "live-dot warn";
        $("live-status-text").textContent = "即時報價暫未連線，改以最新財報快照明細顯示";
      }
    } finally {
      state.liveFetching = false;
    }
  }

  // ==================== CSV EXPORT HELPER (UTF-8 BOM) ====================
  async function exportCsvFile(filename, headers, rows) {
    const esc = (val) => {
      if (val == null) return "";
      const s = String(val);
      if (/[",\n\r]/.test(s)) return `"${s.replace(/"/g, '""')}"`;
      return s;
    };
    const lines = [headers.map(esc).join(",")];
    for (const r of rows) {
      lines.push(r.map(esc).join(","));
    }
    const bom = "\uFEFF";
    const blob = new Blob([bom + lines.join("\r\n")], { type: "text/csv;charset=utf-8;" });
    try {
      const file = new File([blob], filename, { type: "text/csv" });
      if (navigator.canShare && navigator.canShare({ files: [file] })) {
        await navigator.share({ files: [file], title: filename });
        showToast("已開啟分享選單");
        return;
      }
    } catch (e) {
      if (e && e.name === "AbortError") return;
    }
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = filename;
    document.body.appendChild(a);
    a.click();
    a.remove();
    setTimeout(() => URL.revokeObjectURL(url), 3000);
    showToast(`已匯出：${filename}`);
  }

  // ==================== TAB 1: DAILY PULSE ====================
  function isAllowedFreeDate(dateStr, forceHistorical = false) {
    if (!dateStr) return true;
    const freePubs = state.dates.slice(0, 3);
    if (!forceHistorical && freePubs.includes(dateStr)) return true;
    if (state.dailyReport?.target_trading_date && freePubs.includes(state.dailyReport.publish_date) && dateStr === state.dailyReport.target_trading_date) return true;
    return false;
  }

  function renderDatePills() {
    const container = $("daily-date-pills");
    if (!container) return;
    const recent = state.dates.slice(0, 18);
    const unlocked = isProUnlocked();
    container.innerHTML = recent
      .map((d, idx) => {
        const active = !state.dailyIsHistorical && d === state.dailyDate ? "active" : "";
        const locked = !unlocked && idx >= 3;
        return `<button class="date-pill tabular ${active}" data-date="${escapeHtml(d)}" type="button" ${locked ? 'title="Pro 專屬歷史日期"' : ""}>${escapeHtml(d.slice(5))}${locked ? " 🔒" : ""}</button>`;
      })
      .join("");
  }

  function updateHistoryKpi() {
    const idx = state.historyIndex;
    const meta = state.datesMeta;
    const totalRec = idx?.total_records ?? meta?.total_records_since_2024;
    const totalCo = idx?.total_companies ?? meta?.total_companies_since_2024;
    if (totalRec) {
      $("kpi-hist-total").textContent = `${fmtInt(totalRec)} 筆`;
      $("kpi-hist-sub").textContent = `2024 至今・${totalCo ?? "—"} 間公司`;
    }
  }

  function buildHistoricalDailyReport(tradingDate) {
    const items = state.historyByDate[tradingDate] || [];
    const currencyTotals = {};
    const records = [];
    let totalShares = 0;
    let totalCancel = 0;
    const codeSet = new Set();

    for (const { shard, row } of items) {
      const [td, pd, code, shares, high, low, amount, currIdx, methodIdx, cancel, treasury, cumShares, cumPct, secIdx] = row;
      const curr = shard.currencies?.[currIdx] || "HKD";
      const method = shard.methods?.[methodIdx] || "Exchange";
      const secType = shard.sec_types?.[secIdx] || "ORD";
      const info = shard.companies?.[code] || [code, ""];
      const highVal = high != null ? Number(high) : null;
      const lowVal = low != null ? Number(low) : highVal;
      const vwap = shares > 0 && amount > 0 ? amount / shares : null;
      codeSet.add(code);
      totalShares += Number(shares) || 0;
      totalCancel += Number(cancel) || 0;

      if (!currencyTotals[curr]) currencyTotals[curr] = { count: 0, total_amount: 0, total_shares: 0 };
      currencyTotals[curr].count += 1;
      currencyTotals[curr].total_amount += Number(amount) || 0;
      currencyTotals[curr].total_shares += Number(shares) || 0;

      records.push({
        code,
        name_zh: info[0] || code,
        company_en: info[1] || "",
        sec_type: secType,
        trading_date: td,
        publish_date: pd,
        shares: Number(shares) || 0,
        high_price: highVal,
        low_price: lowVal,
        vwap,
        aggregate_price: Number(amount) || 0,
        currency: curr,
        method,
        for_cancellation: Number(cancel) || 0,
        for_treasury: Number(treasury) || 0,
        cumulative_shares: Number(cumShares) || 0,
        cumulative_pct: cumPct != null ? Number(cumPct) : null,
      });
    }

    return {
      publish_date: records[0]?.publish_date || tradingDate,
      target_trading_date: tradingDate,
      is_historical: true,
      total_official_rows: records.length,
      target_count: records.length,
      target_unique_codes: codeSet.size,
      late_count: 0,
      currency_totals: currencyTotals,
      cancel_ratio: totalShares > 0 ? totalCancel / totalShares : null,
      qa: {
        missing_zh_names: 0,
        high_lt_low_errors: 0,
        vwap_exception_count: 0,
        cancel_treasury_failed: 0,
        pct_format_anomaly: 0,
      },
      records,
    };
  }

  async function loadDailyByDate(dateStr, forceHistorical = false) {
    if (!isProUnlocked() && dateStr && !isAllowedFreeDate(dateStr, forceHistorical)) {
      $("paywall-dialog").showModal();
      showToast("免費版開放最新 3 個登載日，升級 Pro 解鎖 2024 至今全庫回溯");
      return;
    }

    $("daily-list").innerHTML = `<div class="status-box">正在讀取 ${escapeHtml(dateStr || "最新")} 回購報告…</div>`;
    $("daily-mode-notice").hidden = true;
    try {
      let data = null;
      let isHist = false;

      if (!forceHistorical) {
        const targetPub = dateStr || state.datesMeta?.latest || state.dates[0];
        if (targetPub && state.dates.includes(targetPub)) {
          try {
            data = await tryFetchJson(`./data/reports/${encodeURIComponent(targetPub)}.json`);
            state.staticMode = true;
          } catch (_) {}
        }
        if (!data && !state.staticMode) {
          try {
            const qs = dateStr ? `?date=${encodeURIComponent(dateStr)}` : "";
            data = await tryFetchJson(`./api/report${qs}`);
          } catch (_) {
            state.staticMode = true;
          }
        }
      }

      if (!data && dateStr) {
        const year = Number(dateStr.slice(0, 4));
        if (year >= 2024) {
          await ensureHistoryYearLoaded(year);
          let td = dateStr;
          if (!state.historyByDate[td]) {
            const allDates = state.historyIndex?.all_trading_dates || [];
            const prior = [...allDates].reverse().find((d) => d <= dateStr);
            if (prior) {
              td = prior;
              const py = Number(td.slice(0, 4));
              if (py !== year) await ensureHistoryYearLoaded(py);
            }
          }
          if (state.historyByDate[td]?.length) {
            data = buildHistoricalDailyReport(td);
            isHist = true;
            $("daily-mode-notice").hidden = false;
            $("daily-mode-notice").textContent =
              td !== dateStr
                ? `${dateStr} 非港股交易日，已自動顯示前一交易日 ${td}（由歷史庫還原，比率欄採「佔現時市值」口徑，匯出提供 UTF-8 CSV）。`
                : `已從 2024 至今歷史庫還原交易日 ${td} 完整回購紀錄（比率欄採「佔現時市值」口徑，匯出提供 UTF-8 CSV）。`;
          }
        }
      }

      if (!data) throw new Error(`找不到 ${dateStr || "最新"} 的回購報告，請確認日期是否為港股交易日。`);

      state.dailyReport = data;
      state.dailyIsHistorical = isHist;
      state.dailyDate = isHist ? data.target_trading_date : data.publish_date;
      renderDatePills();
      renderDailySummary();
      renderDailyList();
      renderWatchlistRadar();
      $("btn-export-daily").textContent = isHist ? "匯出 CSV" : "匯出 Excel";

      const codes = (data.records || []).map((r) => r.code);
      fetchLiveQuotesForCodes(codes, false);
    } catch (err) {
      $("daily-list").innerHTML = `<div class="status-box">${escapeHtml(err.message)}</div>`;
      showToast(err.message);
    }
  }

  function stepDailyDate(dir) {
    if (!isProUnlocked() && dir < 0) {
      const idxCur = state.dates.indexOf(state.dailyReport?.publish_date || state.dailyDate);
      if (idxCur >= 2 || state.dailyIsHistorical) {
        $("paywall-dialog").showModal();
        showToast("免費版開放最新 3 個登載日，升級 Pro 可前後瀏覽全量歷史");
        return;
      }
      if (idxCur !== -1 && idxCur + 1 < 3) {
        loadDailyByDate(state.dates[idxCur + 1], false);
        return;
      }
    }
    const allDates = state.historyIndex?.all_trading_dates || [];
    if (!allDates.length || !state.dailyReport) return;
    const curTd = state.dailyReport.target_trading_date;
    const idx = allDates.indexOf(curTd);
    if (idx === -1) return;
    const nextTd = allDates[idx + dir];
    if (!nextTd) {
      showToast(dir > 0 ? "已是最新交易日" : "已達最早紀錄 2024-01-02");
      return;
    }
    loadDailyByDate(nextTd, true);
  }

  function renderDailySummary() {
    const r = state.dailyReport;
    if (!r) return;
    $("daily-date-meta").innerHTML = state.dailyIsHistorical
      ? `交易日 <strong>${escapeHtml(r.target_trading_date)}</strong>（歷史庫還原）`
      : `登載日 <strong>${escapeHtml(r.publish_date)}</strong> · 交易日 <strong>${escapeHtml(r.target_trading_date)}</strong>`;
    $("daily-custom-date").value = r.target_trading_date || r.publish_date;

    const ct = r.currency_totals || {};
    let grandTotalHkd = 0;
    let totalRows = 0;
    for (const [curr, info] of Object.entries(ct)) {
      grandTotalHkd += toHkd(info.total_amount || 0, curr) || 0;
      totalRows += info.count || 0;
    }
    const hkd = ct.HKD;
    $("kpi-hkd-count").textContent = `${totalRows} 筆`;
    $("kpi-hkd-total").textContent = fmtShortHkd(grandTotalHkd);
    $("kpi-hkd-shares").textContent = hkd
      ? `本幣 HKD：${fmtCompactMoney(hkd.total_amount, "HKD")}`
      : "當日無港幣申報";

    const nonHkdEntries = Object.entries(ct)
      .filter(([k]) => k !== "HKD")
      .sort((a, b) => currencyRank(a[0]) - currencyRank(b[0]));
    const otherCurrCount = nonHkdEntries.reduce((acc, [, v]) => acc + (v.count || 0), 0);
    $("kpi-fx-count").textContent = `${otherCurrCount} 筆`;

    const rmb = ct.RMB || ct.CNY;
    if (rmb) {
      $("kpi-rmb-total").textContent = fmtCompactMoney(rmb.total_amount, "RMB");
      const rest = nonHkdEntries
        .filter(([k]) => k !== "RMB" && k !== "CNY")
        .map(([k, v]) => `${k} ${fmtCompactMoney(v.total_amount, k)}`);
      $("kpi-other-total").textContent = rest.length ? rest.join(" · ") : "無其他外幣";
    } else if (nonHkdEntries.length) {
      const [firstK, firstV] = nonHkdEntries[0];
      $("kpi-rmb-total").textContent = fmtCompactMoney(firstV.total_amount, firstK);
      const rest = nonHkdEntries
        .slice(1)
        .map(([k, v]) => `${k} ${fmtCompactMoney(v.total_amount, k)}`);
      $("kpi-other-total").textContent = rest.length ? rest.join(" · ") : `${firstK}（無 RMB）`;
    } else {
      $("kpi-rmb-total").textContent = "0 元人民幣";
      $("kpi-other-total").textContent = "當日無外幣回購";
    }

    let totalShares = 0;
    let totalCancel = 0;
    const seen = new Set();
    let totalMcapHkdYi = 0;
    let mcapCnt = 0;
    for (const rec of r.records || []) {
      totalShares += Number(rec.shares) || 0;
      totalCancel += Number(rec.for_cancellation) || 0;
      if (seen.has(rec.code)) continue;
      seen.add(rec.code);
      const mcapHkd = getLiveAhMcapHkd(rec.code);
      if (mcapHkd) {
        totalMcapHkdYi += mcapHkd / 1e8;
        mcapCnt += 1;
      }
    }
    const cancelPct = totalShares > 0 ? (totalCancel / totalShares) * 100 : null;
    $("kpi-cancel-badge").textContent = cancelPct != null ? `註銷 ${cancelPct.toFixed(0)}%` : "—";
    $("kpi-company-count").textContent = `${r.target_unique_codes} 間`;
    $("kpi-mcap-sum").textContent = mcapCnt > 0 ? `總市值 ${fmtMcapYi(totalMcapHkdYi, "HKD")}` : `${r.target_count} 筆回購`;

    const qa = r.qa || {};
    const warn =
      (qa.missing_zh_names || 0) > 0 ||
      (qa.high_lt_low_errors || 0) > 0 ||
      (qa.cancel_treasury_failed || 0) > 0 ||
      (qa.pct_format_anomaly || 0) > 0 ||
      (qa.vwap_exception_count || 0) > 0;
    $("kpi-qa-dot").className = `qa-dot ${warn ? "warn" : "ok"}`;

    // Build currency + watchlist chips
    const currs = Object.keys(ct).sort((a, b) => currencyRank(a) - currencyRank(b) || a.localeCompare(b));
    const chipDefs = [
      { k: "ALL", l: "全部" },
      { k: "WATCH", l: `★ 自選${state.watchlist.size ? ` (${state.watchlist.size})` : ""}` },
      ...currs.map((c) => ({ k: c, l: `${c} ${unitLabel(c)}` })),
    ];
    if (!chipDefs.some((x) => x.k === state.dailyCurr)) state.dailyCurr = "ALL";
    $("daily-currency-chips").innerHTML = chipDefs
      .map((c) => `<button class="chip ${state.dailyCurr === c.k ? "active" : ""}" data-curr="${escapeHtml(c.k)}" type="button">${escapeHtml(c.l)}</button>`)
      .join("");
  }

  function getDailyFilteredRecords() {
    if (!state.dailyReport) return [];
    let list = [...(state.dailyReport.records || [])];
    if (state.dailyCurr === "WATCH") {
      list = list.filter((r) => state.watchlist.has(r.code));
    } else if (state.dailyCurr !== "ALL") {
      list = list.filter((r) => r.currency === state.dailyCurr);
    }
    const qNorm = normalizeSearchText(state.dailyQuery.trim());
    if (qNorm) list = list.filter((r) => matchesQuery(qNorm, r.code, r.name_zh, r.company_en));

    if (state.dailySort === "mcap_pct") {
      list.sort((a, b) => {
        const ra = getBuybackToMcapRatio(a) ?? -1;
        const rb = getBuybackToMcapRatio(b) ?? -1;
        return rb - ra || a.code.localeCompare(b.code);
      });
    } else if (state.dailySort === "pct") {
      list.sort((a, b) => (b.cumulative_pct ?? -1) - (a.cumulative_pct ?? -1) || a.code.localeCompare(b.code));
    } else {
      list.sort((a, b) => {
        const ha = toHkd(a.aggregate_price ?? 0, a.currency) || 0;
        const hb = toHkd(b.aggregate_price ?? 0, b.currency) || 0;
        if (state.dailySort === "raw") {
          const ra = currencyRank(a.currency);
          const rb = currencyRank(b.currency);
          if (ra !== rb) return ra - rb;
          return (b.aggregate_price ?? 0) - (a.aggregate_price ?? 0) || a.code.localeCompare(b.code);
        }
        return hb - ha || a.code.localeCompare(b.code);
      });
    }
    return list;
  }

  function renderDailyList() {
    const rows = getDailyFilteredRecords();
    $("daily-result-count").textContent = `${rows.length} 筆`;
    const container = $("daily-list");
    container.classList.toggle("force-table", state.dailyViewMode === "table");
    container.classList.toggle("force-cards", state.dailyViewMode === "cards");
    $("daily-view-mode")?.querySelectorAll("button").forEach((b) => {
      b.classList.toggle("active", b.dataset.view === (state.dailyViewMode === "auto" ? (window.innerWidth >= 900 ? "table" : "cards") : state.dailyViewMode));
    });

    if (!rows.length) {
      const msg = state.dailyCurr === "WATCH" && !state.watchlist.size
        ? "尚未加入自選追蹤股份，點按任意公司卡片旁的 ☆ 即可加入。"
        : "找不到符合條件的回購紀錄。";
      container.innerHTML = `<div class="status-box">${msg}</div>`;
      return;
    }

    const ratioHeader = state.dailyIsHistorical ? "佔現時市值" : "回購佔市值";
    const cardsHtml = rows.map((r) => {
      const f = state.financials?.companies?.[r.code];
      const isDelisted = Boolean(f?.is_delisted);
      const q = getEffectiveQuote(r.code);
      const ratio = isDelisted ? null : getBuybackToMcapRatio(r);
      const ratioStr = isDelisted
        ? "已退市"
        : ratio != null
        ? (ratio * 10000 >= 100 ? `${(ratio * 100).toFixed(2)}%` : `${(ratio * 10000).toFixed(2)} bps`)
        : "—";
      const chg = q?.changePct ?? 0;
      const chgCls = chg > 0 ? "val-pos" : chg < 0 ? "val-neg" : "val-muted";
      const priceHtml = isDelisted
        ? `<span class="val-muted">已退市</span>`
        : q
        ? `${currCodePrefix(q.quoteCurrency)}${fmtPrice(q.price)} <span class="${chgCls}">${fmtPctVal(chg, 2, true)}</span>`
        : "—";
      const mcapStr = isDelisted ? "—" : q?.totalMktCapYi ? fmtMcapYi(q.totalMktCapYi, q.quoteCurrency) : "—";
      const dispose =
        r.for_cancellation > 0 && r.for_treasury > 0 ? "註銷+庫存" : r.for_cancellation > 0 ? "擬註銷" : r.for_treasury > 0 ? "庫存股" : "未列明";
      const lowP = r.low_price ?? r.high_price;
      const highP = r.high_price ?? r.low_price;
      const pfx = currCodePrefix(r.currency);
      const rangeStr = highP != null && lowP != null
        ? (highP === lowP ? `${pfx}${fmtPrice(highP)}` : `${pfx}${fmtPrice(lowP)}–${fmtPrice(highP)}`)
        : "—";
      const aBadge = isAShareRow(r) ? `<span class="pill brass">A股</span>` : "";

      return `
        <div role="button" tabindex="0" class="data-card" data-open-code="${escapeHtml(r.code)}">
          <div class="card-top">
            <div class="card-id">
              <div class="card-name-row">
                ${starBtnHtml(r.code)}
                <span class="stock-code tabular">${escapeHtml(r.code)}</span>
                <span class="stock-name">${escapeHtml(r.name_zh)}</span>
              </div>
              <div class="card-tags">
                ${aBadge}
                <span class="pill ${r.currency === "RMB" ? "brass" : r.currency === "HKD" ? "navy" : "warn"}">${escapeHtml(r.currency)}</span>
                <span class="pill">${escapeHtml(r.sec_type || "ORD")}</span>
                <span>${dispose}</span>
              </div>
            </div>
            <div class="card-right">
              <div class="card-primary tabular">${fmtCompactMoney(r.aggregate_price, r.currency)}</div>
              <div class="card-secondary tabular">累計 ${fmtRatioPct(r.cumulative_pct, 4)}</div>
            </div>
          </div>
          <div class="card-metrics-strip">
            <div class="m-cell"><span class="m-k">${isDelisted ? "狀態" : "即時股價"}</span><span class="m-v tabular">${priceHtml}</span></div>
            <div class="m-cell"><span class="m-k">A+H 總市值</span><span class="m-v tabular">${mcapStr}</span></div>
            <div class="m-cell"><span class="m-k">${ratioHeader}</span><span class="m-v tabular">${ratioStr}</span></div>
          </div>
          <div class="card-metrics-row">
            <div class="m-cell"><span class="m-k">回購股數</span><span class="m-v tabular">${fmtInt(r.shares)} 股</span></div>
            <div class="m-cell"><span class="m-k">原幣區間</span><span class="m-v tabular">${rangeStr}</span></div>
            <div class="m-cell"><span class="m-k">原幣總代價</span><span class="m-v tabular">${fmtInt(r.aggregate_price)}</span></div>
          </div>
        </div>`;
    }).join("");

    const trHtml = rows.map((r) => {
      const f = state.financials?.companies?.[r.code];
      const isDelisted = Boolean(f?.is_delisted);
      const q = getEffectiveQuote(r.code);
      const ratio = isDelisted ? null : getBuybackToMcapRatio(r);
      const ratioStr = isDelisted
        ? "已退市"
        : ratio != null
        ? (ratio * 10000 >= 100 ? `${(ratio * 100).toFixed(2)}%` : `${(ratio * 10000).toFixed(2)} bps`)
        : "—";
      const chg = q?.changePct ?? 0;
      const chgCls = chg > 0 ? "val-pos" : chg < 0 ? "val-neg" : "val-muted";
      const dispose = r.for_cancellation > 0 && r.for_treasury > 0 ? "註銷+庫存" : r.for_cancellation > 0 ? "擬註銷" : r.for_treasury > 0 ? "庫存股" : "未列明";
      const lowP = r.low_price ?? r.high_price;
      const highP = r.high_price ?? r.low_price;
      const pfx = currCodePrefix(r.currency);
      const rangeStr = highP != null && lowP != null
        ? (highP === lowP ? `${pfx}${fmtPrice(highP)}` : `${pfx}${fmtPrice(lowP)}–${fmtPrice(highP)}`)
        : "—";
      const aBadge = isAShareRow(r) ? `<span class="pill brass">A股</span> ` : "";
      return `
        <tr data-open-code="${escapeHtml(r.code)}">
          <th>${starBtnHtml(r.code)} <span class="stock-code tabular">${escapeHtml(r.code)}</span> ${escapeHtml(r.name_zh)}</th>
          <td>${aBadge}<span class="pill ${r.currency === "RMB" ? "brass" : r.currency === "HKD" ? "navy" : "warn"}">${escapeHtml(r.currency)}</span></td>
          <td class="tabular">${fmtInt(r.aggregate_price)}</td>
          <td class="tabular">${fmtInt(r.shares)}</td>
          <td class="tabular">${rangeStr}</td>
          <td class="tabular">${fmtRatioPct(r.cumulative_pct, 4)}</td>
          <td class="tabular">${isDelisted ? "已退市" : q ? `${currCodePrefix(q.quoteCurrency)}${fmtPrice(q.price)}` : "—"}</td>
          <td class="tabular ${chgCls}">${isDelisted ? "—" : q ? fmtPctVal(chg, 2, true) : "—"}</td>
          <td class="tabular">${isDelisted ? "—" : q?.totalMktCapYi ? fmtMcapYi(q.totalMktCapYi, q.quoteCurrency) : "—"}</td>
          <td class="tabular">${ratioStr}</td>
          <td>${dispose}</td>
        </tr>`;
    }).join("");

    container.innerHTML = `
      <div class="card-list">${cardsHtml}</div>
      <div class="desktop-table-wrap">
        <div class="table-wrapper" role="region" aria-label="當日回購完整列表" tabindex="0">
          <table class="dense-table">
            <thead>
              <tr>
                <th>公司</th><th>幣種</th><th>原幣總代價</th><th>回購股數</th><th>原幣區間</th>
                <th>累計比例</th><th>現價</th><th>升跌</th><th>A+H 總市值</th><th>${ratioHeader}</th><th>處置</th>
              </tr>
            </thead>
            <tbody>${trHtml}</tbody>
          </table>
        </div>
      </div>`;
  }

  async function exportDailyFile() {
    if (!state.dailyReport) return;
    if (!isProUnlocked() && !isAllowedFreeDate(state.dailyDate, state.dailyIsHistorical)) {
      $("paywall-dialog").showModal();
      return;
    }
    if (state.dailyIsHistorical) {
      if (!isProUnlocked()) {
        $("paywall-dialog").showModal();
        showToast("歷史 CSV 匯出為 Pro 專屬功能");
        return;
      }
      const rows = getDailyFilteredRecords();
      await exportCsvFile(
        `HKEX回購_${state.dailyReport.target_trading_date}.csv`,
        ["交易日", "登載日", "股號", "公司名稱", "英文名稱", "證券類別", "幣種", "原幣總代價", "回購股數", "最高價", "最低價", "推算均價", "擬註銷", "庫存股", "累計股數", "累計比例%"],
        rows.map((r) => [
          r.trading_date, r.publish_date, r.code, r.name_zh, r.company_en, r.sec_type, r.currency,
          r.aggregate_price, r.shares, r.high_price, r.low_price ?? r.high_price, r.vwap != null ? r.vwap.toFixed(4) : "",
          r.for_cancellation, r.for_treasury, r.cumulative_shares, r.cumulative_pct != null ? (r.cumulative_pct * 100).toFixed(4) : ""
        ])
      );
      return;
    }

    const btn = $("btn-export-daily");
    const orig = btn.textContent;
    btn.disabled = true;
    btn.textContent = "準備中…";
    try {
      const pubDate = state.dailyReport.publish_date;
      let res = null;
      if (!state.staticMode) {
        res = await fetch(`./api/export/xlsx?date=${encodeURIComponent(pubDate)}`);
      }
      if (!res || !res.ok) res = await fetch(`./data/xlsx/${encodeURIComponent(pubDate)}.xlsx`);
      if (!res.ok) throw new Error("此日期暫無預先產生的 Excel，請嘗試歷史 CSV");
      const blob = await res.blob();
      const filename = state.dailyReport.xlsx_filename || `HKEX主板回購_${pubDate}.xlsx`;
      const mime = "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet";
      try {
        const file = new File([blob], filename, { type: mime });
        if (navigator.canShare && navigator.canShare({ files: [file] })) {
          await navigator.share({ files: [file], title: filename });
          showToast("已開啟分享選單");
          return;
        }
      } catch (se) {
        if (se && se.name === "AbortError") return;
      }
      const url = URL.createObjectURL(blob);
      const a = document.createElement("a");
      a.href = url;
      a.download = filename;
      document.body.appendChild(a);
      a.click();
      a.remove();
      setTimeout(() => URL.revokeObjectURL(url), 3000);
      showToast(`已下載：${filename}`);
    } catch (err) {
      showToast(err.message || "匯出失敗");
    } finally {
      btn.disabled = false;
      btn.textContent = orig;
    }
  }

  // ==================== TAB 2: TRADING-DAY COMPARISON ====================
  function populateChangeDateSelectors() {
    const allDates = [...(state.historyIndex?.all_trading_dates || state.dailyChanges?.dates || [])].reverse();
    if (!allDates.length) return;
    const tSel = $("chg-target-date");
    const bSel = $("chg-base-date");
    const opts = allDates.map((d) => `<option value="${escapeHtml(d)}">${escapeHtml(d)}</option>`).join("");
    tSel.innerHTML = opts;
    bSel.innerHTML = opts;

    state.chgTargetDate = state.dailyChanges?.dates?.[0] || allDates[0];
    state.chgBaseDate = allDates[allDates.indexOf(state.chgTargetDate) + 1] || allDates[1] || allDates[0];
    tSel.value = state.chgTargetDate;
    bSel.value = state.chgBaseDate;
  }

  async function computeClientSideChanges(targetDate, baseDate) {
    await ensureAllHistoryLoaded();
    const allDates = state.historyIndex?.all_trading_dates || [];
    const tIdx = allDates.indexOf(targetDate);
    const bIdx = allDates.indexOf(baseDate);
    if (tIdx === -1) return null;

    // Aggregate buybacks per code per date
    const byDateCode = new Map();
    const firstDateByCode = new Map();
    const codeMeta = {};

    const years = Object.keys(state.historyShards).map(Number).sort();
    for (const y of years) {
      const shard = state.historyShards[y];
      const fxMap = state.fxToHkd;
      for (const [code, info] of Object.entries(shard.companies || {})) {
        if (!codeMeta[code]) codeMeta[code] = { name_zh: info[0] || code, company_en: info[1] || "" };
      }
      for (const row of shard.rows || []) {
        const [td, , code, shares, high, low, amount, currIdx, methodIdx, , , , cumPct, secIdx] = row;
        if (td > targetDate) continue;
        if (!firstDateByCode.has(code) || td < firstDateByCode.get(code)) firstDateByCode.set(code, td);
        const curr = shard.currencies?.[currIdx] || "HKD";
        const method = shard.methods?.[methodIdx] || "";
        const secType = shard.sec_types?.[secIdx] || "ORD";
        const aShare = isAShareRow({ sec_type: secType, method });
        let effAmt = Number(amount) || 0;
        const sh = Number(shares) || 0;
        const highV = high != null ? Number(high) : null;
        const lowV = low != null ? Number(low) : highV;
        const mid = highV && lowV ? (highV + lowV) / 2 : Number(highV || lowV || 0);
        if (sh > 0 && mid > 0) {
          if (effAmt <= 0) {
            effAmt = sh * mid;
          } else {
            const ratio = effAmt / sh / mid;
            if (ratio > 2.5 || ratio < 0.05 || (curr === "HKD" && ratio < 0.25)) {
              effAmt = sh * mid;
            }
          }
        }
        const amtHkd = effAmt * (fxMap[curr] ?? DEFAULT_FX[curr] ?? 1);
        const key = `${td}|${code}`;
        let agg = byDateCode.get(key);
        if (!agg) {
          agg = {
            amount_hkd: 0, shares: 0, native_amt: 0, native_shares: 0,
            hk_amount_hkd: 0, hk_shares: 0, has_a: false, has_non_a: false,
            high: highV, low: lowV, curr, cum_pct: cumPct ?? null,
          };
          byDateCode.set(key, agg);
        }
        agg.amount_hkd += amtHkd;
        agg.shares += sh;
        if (agg.curr === curr) {
          agg.native_amt += effAmt;
          agg.native_shares += sh;
        }
        if (aShare) {
          agg.has_a = true;
        } else {
          agg.has_non_a = true;
          agg.hk_amount_hkd += amtHkd;
          agg.hk_shares += sh;
        }
        if (highV != null && (agg.high == null || highV > agg.high)) agg.high = highV;
        if (lowV != null && (agg.low == null || lowV < agg.low)) agg.low = lowV;
        if (cumPct != null) agg.cum_pct = cumPct;
      }
    }

    const activeOnDate = (td) => {
      const m = new Map();
      const prefix = `${td}|`;
      for (const [k, v] of byDateCode.entries()) {
        if (k.startsWith(prefix)) m.set(k.slice(prefix.length), v);
      }
      return m;
    };

    const tMap = activeOnDate(targetDate);
    const bMap = baseDate ? activeOnDate(baseDate) : new Map();

    const codeDatesMap = new Map();
    for (const k of byDateCode.keys()) {
      const [td, code] = k.split("|");
      const di = allDates.indexOf(td);
      if (di === -1 || di > tIdx) continue;
      if (!codeDatesMap.has(code)) codeDatesMap.set(code, []);
      codeDatesMap.get(code).push(di);
    }
    for (const arr of codeDatesMap.values()) arr.sort((a, b) => a - b);

    const isDefaultPrev = bIdx === tIdx - 1;
    const newly_initiated = [];
    const resumed = [];
    const continuing = [];
    const stopped_1d = [];
    const paused_regular = [];

    for (const [code, cur] of tMap.entries()) {
      const dis = (codeDatesMap.get(code) || []).filter((d) => d < tIdx);
      const lastPrevIdx = dis.length ? dis[dis.length - 1] : -1;
      const gap = lastPrevIdx >= 0 ? tIdx - lastPrevIdx : 9999;
      const meta = codeMeta[code] || getStockName(code);
      const isAOnly = Boolean(cur.has_a && !cur.has_non_a);
      const vwapNative = cur.native_shares > 0 ? cur.native_amt / cur.native_shares : null;
      const vwapHkd = !isAOnly && cur.hk_shares > 0 ? cur.hk_amount_hkd / cur.hk_shares : null;
      const baseRec = bMap.get(code);

      if (!isDefaultPrev) {
        if (!baseRec) {
          if (gap >= 60) {
            newly_initiated.push({
              code, name_zh: meta.name_zh, company_en: meta.company_en,
              is_first_since_2024: lastPrevIdx === -1,
              is_new_mandate: false,
              is_a_only: isAOnly,
              amount_hkd: cur.amount_hkd, shares: cur.shares, vwap: vwapNative, vwap_hkd: vwapHkd,
              high: cur.high, low: cur.low, curr: cur.curr, cum_pct: cur.cum_pct,
            });
          } else {
            resumed.push({
              code, name_zh: meta.name_zh, company_en: meta.company_en,
              gap_days: gap, last_prev_date: lastPrevIdx >= 0 ? allDates[lastPrevIdx] : "",
              is_a_only: isAOnly,
              amount_hkd: cur.amount_hkd, shares: cur.shares, vwap: vwapNative, vwap_hkd: vwapHkd,
              high: cur.high, low: cur.low, curr: cur.curr, cum_pct: cur.cum_pct,
            });
          }
        } else {
          const chgPct = baseRec.amount_hkd > 0 ? ((cur.amount_hkd - baseRec.amount_hkd) / baseRec.amount_hkd) * 100 : null;
          const shChgPct = baseRec.shares > 0 ? ((cur.shares - baseRec.shares) / baseRec.shares) * 100 : null;
          let streak = 1;
          for (let k = dis.length - 1; k >= 0; k--) {
            if (dis[k] === tIdx - streak) streak += 1;
            else break;
          }
          continuing.push({
            code, name_zh: meta.name_zh, company_en: meta.company_en,
            prev_date: baseDate, amount_hkd: cur.amount_hkd, prev_amount_hkd: baseRec.amount_hkd,
            amount_chg_pct: chgPct, shares: cur.shares, shares_chg_pct: shChgPct,
            is_a_only: isAOnly,
            vwap: vwapNative, vwap_hkd: vwapHkd, high: cur.high, low: cur.low, streak, curr: cur.curr, cum_pct: cur.cum_pct,
            is_accelerating: chgPct != null && chgPct >= 20,
          });
        }
        continue;
      }

      if (gap >= 60) {
        const prevRec = lastPrevIdx >= 0 ? byDateCode.get(`${allDates[lastPrevIdx]}|${code}`) : null;
        newly_initiated.push({
          code, name_zh: meta.name_zh, company_en: meta.company_en,
          is_first_since_2024: lastPrevIdx === -1,
          is_new_mandate: Boolean(prevRec && cur.cum_pct != null && prevRec.cum_pct != null && cur.cum_pct < prevRec.cum_pct),
          is_a_only: isAOnly,
          amount_hkd: cur.amount_hkd, shares: cur.shares, vwap: vwapNative, vwap_hkd: vwapHkd,
          high: cur.high, low: cur.low, curr: cur.curr, cum_pct: cur.cum_pct,
        });
      } else if (gap >= 5) {
        resumed.push({
          code, name_zh: meta.name_zh, company_en: meta.company_en,
          gap_days: gap, last_prev_date: allDates[lastPrevIdx],
          is_a_only: isAOnly,
          amount_hkd: cur.amount_hkd, shares: cur.shares, vwap: vwapNative, vwap_hkd: vwapHkd,
          high: cur.high, low: cur.low, curr: cur.curr, cum_pct: cur.cum_pct,
        });
      } else {
        const prevRec = byDateCode.get(`${allDates[lastPrevIdx]}|${code}`);
        const chgPct = prevRec && prevRec.amount_hkd > 0 ? ((cur.amount_hkd - prevRec.amount_hkd) / prevRec.amount_hkd) * 100 : null;
        const shChgPct = prevRec && prevRec.shares > 0 ? ((cur.shares - prevRec.shares) / prevRec.shares) * 100 : null;
        let streak = 1;
        for (let k = dis.length - 1; k >= 0; k--) {
          if (dis[k] === tIdx - streak) streak += 1;
          else break;
        }
        continuing.push({
          code, name_zh: meta.name_zh, company_en: meta.company_en,
          prev_date: allDates[lastPrevIdx], amount_hkd: cur.amount_hkd, prev_amount_hkd: prevRec?.amount_hkd ?? null,
          amount_chg_pct: chgPct, shares: cur.shares, shares_chg_pct: shChgPct,
          is_a_only: isAOnly,
          vwap: vwapNative, vwap_hkd: vwapHkd, high: cur.high, low: cur.low, streak, curr: cur.curr, cum_pct: cur.cum_pct,
          is_accelerating: chgPct != null && chgPct >= 20,
        });
      }
    }

    for (const [code, prev] of bMap.entries()) {
      if (tMap.has(code)) continue;
      const meta = codeMeta[code] || getStockName(code);
      const isAOnly = Boolean(prev.has_a && !prev.has_non_a);
      const dis = (codeDatesMap.get(code) || []).filter((d) => d <= bIdx);
      let streakBefore = 0;
      for (let k = dis.length - 1; k >= 0; k--) {
        if (dis[k] === bIdx - streakBefore) streakBefore += 1;
        else break;
      }
      stopped_1d.push({
        code, name_zh: meta.name_zh, company_en: meta.company_en,
        is_a_only: isAOnly,
        prev_date: baseDate, prev_amount_hkd: prev.amount_hkd, prev_shares: prev.shares,
        prev_high: prev.high, prev_low: prev.low, curr: prev.curr, cum_pct: prev.cum_pct,
        streak_before: streakBefore, reason_tag: isDefaultPrev ? "較上一交易日停手" : `較 ${baseDate} 退場`,
      });
    }

    for (const [code, dis] of codeDatesMap.entries()) {
      if (tMap.has(code) || bMap.has(code)) continue;
      if (!dis.length) continue;
      const lastDi = dis[dis.length - 1];
      const daysPaused = tIdx - lastDi;
      if (daysPaused < 5 || daysPaused > 45) continue;
      const rec30 = dis.filter((d) => d >= lastDi - 29 && d <= lastDi).length;
      if (rec30 < 3) continue;
      const lastRec = byDateCode.get(`${allDates[lastDi]}|${code}`);
      const meta = codeMeta[code] || getStockName(code);
      const isAOnly = Boolean(lastRec?.has_a && !lastRec?.has_non_a);
      const reason = lastRec?.cum_pct >= 0.085
        ? "授權額度逼近 10% 上限"
        : `連續停手 ${daysPaused} 個交易日（留意業績靜默期／價格溢價）`;
      paused_regular.push({
        code, name_zh: meta.name_zh, company_en: meta.company_en,
        is_a_only: isAOnly,
        last_date: allDates[lastDi], days_paused: daysPaused, recent_30d_days: rec30,
        last_amount_hkd: lastRec?.amount_hkd ?? null, last_high: lastRec?.high ?? null, last_low: lastRec?.low ?? null,
        curr: lastRec?.curr || "HKD", latest_cum_pct: lastRec?.cum_pct ?? null, reason_tag: reason,
      });
    }

    const byAmtDesc = (a, b) => (b.amount_hkd ?? b.prev_amount_hkd ?? b.last_amount_hkd ?? 0) - (a.amount_hkd ?? a.prev_amount_hkd ?? a.last_amount_hkd ?? 0);
    newly_initiated.sort(byAmtDesc);
    resumed.sort(byAmtDesc);
    continuing.sort(byAmtDesc);
    stopped_1d.sort(byAmtDesc);
    paused_regular.sort((a, b) => b.days_paused - a.days_paused || byAmtDesc(a, b));

    return {
      trading_date: targetDate,
      prev_trading_date: baseDate,
      is_custom: !isDefaultPrev,
      newly_initiated, resumed, continuing, stopped_1d, paused_regular,
    };
  }

  async function loadChangesComparison() {
    let tDate = state.chgTargetDate;
    let bDate = state.chgBaseDate;
    if (!tDate) return;

    const latestDt = state.dailyChanges?.dates?.[0];
    const latestPre = latestDt ? state.dailyChanges?.by_date?.[latestDt] : null;
    if (!isProUnlocked() && latestPre) {
      tDate = latestPre.trading_date;
      bDate = latestPre.prev_trading_date;
      state.chgTargetDate = tDate;
      state.chgBaseDate = bDate;
      state.chgGap = 1;
      $("chg-target-date").value = tDate;
      $("chg-base-date").value = bDate;
      $("chg-gap-presets")?.querySelectorAll(".chip").forEach((x) => x.classList.toggle("active", x.dataset.gap === "1"));
    }

    $("chg-list").innerHTML = `<div class="status-box">正在計算 ${escapeHtml(tDate)} vs ${escapeHtml(bDate || "—")} 異動信號…</div>`;

    const pre = state.dailyChanges?.by_date?.[tDate];
    if (pre && (!bDate || bDate === pre.prev_trading_date)) {
      state.chgData = { ...pre, is_custom: false };
      $("chg-meta-note").textContent = `已即時載入預計算對比：${pre.trading_date} vs 上一交易日 ${pre.prev_trading_date}`;
    } else {
      state.chgData = await computeClientSideChanges(tDate, bDate);
      $("chg-meta-note").textContent = state.chgData
        ? `即時前端計算：${tDate} vs 基準日 ${bDate}（自訂雙日集合對比）`
        : "無法計算該組日期，請確認選擇有效交易日";
    }
    renderChangesCounts();
    renderChangesList();
  }

  function renderChangesCounts() {
    const d = state.chgData;
    $("cnt-newly").textContent = d?.newly_initiated?.length ?? 0;
    $("cnt-resumed").textContent = d?.resumed?.length ?? 0;
    $("cnt-cont").textContent = d?.continuing?.length ?? 0;
    $("cnt-stop").textContent = d?.stopped_1d?.length ?? 0;
    $("cnt-paused").textContent = d?.paused_regular?.length ?? 0;
  }

  function inferLivePauseReason(item) {
    if (item.latest_cum_pct != null && item.latest_cum_pct >= 0.085) {
      return { text: "逼近 10% 授權上限", cls: "warn" };
    }
    const q = getEffectiveQuote(item.code);
    if (q?.price && item.last_high && item.curr === "HKD" && !item.is_a_only) {
      const diffPct = ((q.price - item.last_high) / item.last_high) * 100;
      if (diffPct >= 5) {
        return { text: `現價較前高溢價 ${diffPct.toFixed(1)}%`, cls: "navy" };
      }
    }
    return { text: item.reason_tag || `停手 ${item.days_paused} 日（留意靜默期）`, cls: "" };
  }

  function getFilteredChangesRows() {
    const d = state.chgData;
    if (!d) return [];
    let rows = [...(d[state.chgBucket] || [])];
    if (state.chgWatchOnly) rows = rows.filter((r) => state.watchlist.has(r.code));
    const qNorm = normalizeSearchText(state.chgQuery.trim());
    if (qNorm) rows = rows.filter((r) => matchesQuery(qNorm, r.code, r.name_zh, r.company_en));
    return rows;
  }

  function renderChangesList() {
    const isCustom = Boolean(state.chgData?.is_custom);
    const lblNewly = $("lbl-bk-newly"), lblRes = $("lbl-bk-resumed"), lblCont = $("lbl-bk-cont"), lblStop = $("lbl-bk-stop"), lblPaused = $("lbl-bk-paused");
    if (lblNewly) lblNewly.textContent = isCustom ? "較基準日新進場" : "新加入回購";
    if (lblRes) lblRes.textContent = isCustom ? "較基準日回歸回購" : "休整後重啟";
    if (lblCont) lblCont.textContent = isCustom ? "兩日均回購" : "持續及加碼";
    if (lblStop) lblStop.textContent = isCustom ? "較基準日退場" : "較前日停手";
    if (lblPaused) lblPaused.textContent = isCustom ? "常規買家近期暫停" : "常規買家暫停";

    const bucketDesc = isCustom
      ? {
          newly_initiated: "目標日有回購、基準日無回購，且過去 60 個交易日無紀錄",
          resumed: "目標日有回購、基準日無回購，且停手 5–59 個交易日後回歸",
          continuing: "目標日與所選基準日均有回購紀錄（對比金額變化）",
          stopped_1d: "基準日有回購、但目標日未見回購申報（退場名單）",
          paused_regular: "過去 30 日回購 ≥3 次的常規買家，截至目標日連續停手 5–45 日",
        }
      : {
          newly_initiated: "目標日回購、且過去 60 個交易日無紀錄（全新或新授權啟動）",
          resumed: "停手 5–59 個交易日後於目標日重啟回購",
          continuing: "連續活躍回購公司，追蹤連購天數與單日增減碼",
          stopped_1d: "上一交易日有回購、目標日未見回購申報",
          paused_regular: "過去 30 日回購 ≥3 次的常規買家，已連續停手 5–45 個交易日",
        };
    $("chg-bucket-desc").textContent = bucketDesc[state.chgBucket] || "";

    const bannerEl = $("chg-pro-banner");
    if (!isProUnlocked()) {
      bannerEl.innerHTML = `<div class="pro-lock-banner"><span><strong>免費版預覽：</strong>僅開放最新 T vs T-1 並顯示每類前 3 筆，升級 Pro（每月 18 港元）解鎖自訂日期與全量。</span><button type="button" class="mini-btn" data-open-paywall="1">解鎖 Pro</button></div>`;
    } else {
      bannerEl.innerHTML = "";
    }

    const fullRows = getFilteredChangesRows();
    const rows = isProUnlocked() ? fullRows : fullRows.slice(0, 3);
    if (!rows.length) {
      $("chg-list").innerHTML = `<div class="status-box">${state.chgWatchOnly ? "自選名單在此分類暫無異動。" : "此分類暫無符合條件的公司。"}</div>`;
      return;
    }

    const bk = state.chgBucket;
    const cardsHtml = rows.map((r) => {
      const badges = [];
      if (r.is_a_only) badges.push(`<span class="pill brass">A股</span>`);
      const pfx = currCodePrefix(r.curr);
      let primary = "—";
      let secondary = "";
      let m1 = ["—", "—"], m2 = ["—", "—"], m3 = ["—", "—"];

      if (bk === "newly_initiated") {
        if (r.is_first_since_2024) badges.push(`<span class="pill pos">2024後首次</span>`);
        if (r.is_new_mandate) badges.push(`<span class="pill brass">新授權週期</span>`);
        primary = fmtShortHkd(r.amount_hkd);
        secondary = `累計 ${fmtRatioPct(r.cum_pct, 3)}`;
        m1 = ["股數", `${fmtInt(r.shares)} 股`];
        m2 = ["原幣均價", r.vwap ? `${pfx}${fmtPrice(r.vwap)}` : "—"];
        m3 = ["幣種", r.curr || "HKD"];
      } else if (bk === "resumed") {
        badges.push(`<span class="pill navy">${isCustom ? `回歸(隔${r.gap_days}日)` : `停手 ${r.gap_days} 日重啟`}</span>`);
        primary = fmtShortHkd(r.amount_hkd);
        secondary = `上次 ${r.last_prev_date || "—"}`;
        m1 = ["股數", `${fmtInt(r.shares)} 股`];
        m2 = ["原幣均價", r.vwap ? `${pfx}${fmtPrice(r.vwap)}` : "—"];
        m3 = ["累計", fmtRatioPct(r.cum_pct, 3)];
      } else if (bk === "continuing") {
        badges.push(`<span class="pill navy">連購 ${r.streak || 1} 日</span>`);
        if (r.is_accelerating) badges.push(`<span class="pill pos">加碼 ≥20%</span>`);
        primary = fmtShortHkd(r.amount_hkd);
        const chg = r.amount_chg_pct;
        const cls = chg > 0 ? "val-pos" : chg < 0 ? "val-neg" : "val-muted";
        secondary = chg != null ? `<span class="${cls}">較對比日 ${fmtPctVal(chg, 1, true)}</span>` : "—";
        m1 = ["對比日金額", fmtShortHkd(r.prev_amount_hkd)];
        m2 = ["股數", `${fmtInt(r.shares)} 股`];
        m3 = ["累計", fmtRatioPct(r.cum_pct, 3)];
      } else if (bk === "stopped_1d") {
        badges.push(`<span class="pill warn">${escapeHtml(isCustom ? `較 ${state.chgBaseDate} 退場` : (r.reason_tag || "停手"))}</span>`);
        if (r.streak_before > 1) badges.push(`<span class="pill">停前連購 ${r.streak_before} 日</span>`);
        primary = `基準日 ${fmtShortHkd(r.prev_amount_hkd)}`;
        secondary = `累計 ${fmtRatioPct(r.cum_pct, 3)}`;
        const pLo = r.prev_low ?? r.prev_high;
        const pHi = r.prev_high ?? r.prev_low;
        m1 = ["基準股數", `${fmtInt(r.prev_shares)} 股`];
        m2 = ["原幣區間", pLo != null && pHi != null ? (pLo === pHi ? `${pfx}${fmtPrice(pHi)}` : `${pfx}${fmtPrice(pLo)}–${fmtPrice(pHi)}`) : "—"];
        m3 = ["幣種", r.curr || "HKD"];
      } else {
        const reason = inferLivePauseReason(r);
        badges.push(`<span class="pill ${reason.cls}">${escapeHtml(reason.text)}</span>`);
        primary = `已停手 ${r.days_paused} 日`;
        secondary = `前次 ${r.last_date || "—"}`;
        m1 = ["前30日活躍", `${r.recent_30d_days} 次`];
        m2 = ["末次金額", fmtShortHkd(r.last_amount_hkd)];
        m3 = ["累計", fmtRatioPct(r.latest_cum_pct, 3)];
      }

      return `
        <div role="button" tabindex="0" class="data-card" data-open-code="${escapeHtml(r.code)}">
          <div class="card-top">
            <div class="card-id">
              <div class="card-name-row">
                ${starBtnHtml(r.code)}
                <span class="stock-code tabular">${escapeHtml(r.code)}</span>
                <span class="stock-name">${escapeHtml(r.name_zh || r.code)}</span>
              </div>
              <div class="card-tags">${badges.join("")}</div>
            </div>
            <div class="card-right">
              <div class="card-primary tabular">${primary}</div>
              <div class="card-secondary tabular">${secondary}</div>
            </div>
          </div>
          <div class="card-metrics-row">
            <div class="m-cell"><span class="m-k">${m1[0]}</span><span class="m-v tabular">${m1[1]}</span></div>
            <div class="m-cell"><span class="m-k">${m2[0]}</span><span class="m-v tabular">${m2[1]}</span></div>
            <div class="m-cell"><span class="m-k">${m3[0]}</span><span class="m-v tabular">${m3[1]}</span></div>
          </div>
        </div>`;
    }).join("");

    const trHtml = rows.map((r) => {
      let col3 = "—", col4 = "—", col5 = "—", tag = "—";
      if (bk === "newly_initiated") {
        col3 = fmtShortHkd(r.amount_hkd);
        col4 = fmtInt(r.shares);
        col5 = fmtRatioPct(r.cum_pct, 3);
        tag = r.is_first_since_2024 ? "2024後首次" : r.is_new_mandate ? "新授權週期" : "60日+啟動";
      } else if (bk === "resumed") {
        col3 = fmtShortHkd(r.amount_hkd);
        col4 = `停手 ${r.gap_days} 日`;
        col5 = r.last_prev_date || "—";
        tag = isCustom ? "回歸" : "重啟";
      } else if (bk === "continuing") {
        col3 = fmtShortHkd(r.amount_hkd);
        col4 = r.amount_chg_pct != null ? fmtPctVal(r.amount_chg_pct, 1, true) : "—";
        col5 = `連購 ${r.streak || 1} 日`;
        tag = r.is_accelerating ? "加碼 ≥20%" : "持續";
      } else if (bk === "stopped_1d") {
        col3 = fmtShortHkd(r.prev_amount_hkd);
        col4 = fmtInt(r.prev_shares);
        col5 = fmtRatioPct(r.cum_pct, 3);
        tag = isCustom ? `較 ${state.chgBaseDate} 退場` : (r.reason_tag || "停手");
      } else {
        col3 = fmtShortHkd(r.last_amount_hkd);
        col4 = `${r.days_paused} 日`;
        col5 = `${r.recent_30d_days} 次/30d`;
        tag = inferLivePauseReason(r).text;
      }
      const aBadge = r.is_a_only ? `<span class="pill brass">A股</span> ` : "";
      return `
        <tr data-open-code="${escapeHtml(r.code)}">
          <th>${starBtnHtml(r.code)} <span class="stock-code tabular">${escapeHtml(r.code)}</span> ${escapeHtml(r.name_zh || r.code)}</th>
          <td class="tabular">${col3}</td>
          <td class="tabular">${col4}</td>
          <td class="tabular">${col5}</td>
          <td>${aBadge}${escapeHtml(tag)}</td>
        </tr>`;
    }).join("");

    const colHeaders = bk === "paused_regular"
      ? ["公司", "末次金額(HKD)", "停手天數", "前30日次數", "推論原因"]
      : bk === "continuing"
      ? ["公司", "當日金額(HKD)", "金額變動", "連購天數", "狀態"]
      : bk === "stopped_1d"
      ? ["公司", isCustom ? "基準日金額(HKD)" : "前日金額(HKD)", "基準股數", "累計比例", "狀態"]
      : ["公司", "當日金額(HKD)", bk === "resumed" ? "停手間隔" : "回購股數", bk === "resumed" ? "上次日期" : "累計比例", "標籤"];

    $("chg-list").innerHTML = `
      <div class="card-list">${cardsHtml}</div>
      <div class="desktop-table-wrap">
        <div class="table-wrapper" role="region" aria-label="異動對比列表" tabindex="0">
          <table class="dense-table">
            <thead><tr>${colHeaders.map((h) => `<th>${h}</th>`).join("")}</tr></thead>
            <tbody>${trHtml}</tbody>
          </table>
        </div>
      </div>`;
  }

  // ==================== TAB 3: SCREENER ====================
  async function computeCustomWindowSummary(startDate, endDate) {
    await ensureAllHistoryLoaded();
    const map = new Map();
    const years = Object.keys(state.historyShards).map(Number).sort();
    for (const y of years) {
      const shard = state.historyShards[y];
      for (const row of shard.rows || []) {
        const [td, , code, shares, high, low, amount, currIdx, methodIdx, cancel, treasury, , cumPct, secIdx] = row;
        if (td < startDate || td > endDate) continue;
        const curr = shard.currencies?.[currIdx] || "HKD";
        const method = shard.methods?.[methodIdx] || "";
        const secType = shard.sec_types?.[secIdx] || "ORD";
        const aShare = isAShareRow({ sec_type: secType, method });
        let effAmt = Number(amount) || 0;
        const sh = Number(shares) || 0;
        const highV = high != null ? Number(high) : null;
        const lowV = low != null ? Number(low) : highV;
        const mid = highV && lowV ? (highV + lowV) / 2 : Number(highV || lowV || 0);
        if (sh > 0 && mid > 0) {
          if (effAmt <= 0) effAmt = sh * mid;
          else {
            const r = effAmt / sh / mid;
            if (r > 2.5 || r < 0.05 || (curr === "HKD" && r < 0.25)) effAmt = sh * mid;
          }
        }
        const amtHkd = effAmt * (state.fxToHkd[curr] ?? DEFAULT_FX[curr] ?? 1);
        let item = map.get(code);
        if (!item) {
          const meta = state.summaryByCode[code] || {};
          const info = shard.companies?.[code] || [meta.name_zh || code, meta.company_en || ""];
          item = {
            code,
            name_zh: info[0] || code,
            company_en: info[1] || "",
            amount_win: 0,
            days_win: new Set(),
            hk_days_win: new Set(),
            hk_amount_win: 0,
            hk_shares_win: 0,
            shares_win: 0,
            cancel_win: 0,
            has_a: false,
            has_non_a: false,
            latest_cum_pct: meta.latest_cum_pct ?? cumPct,
            last_date: td,
          };
          map.set(code, item);
        }
        item.amount_win += amtHkd;
        item.days_win.add(td);
        item.shares_win += sh;
        item.cancel_win += Number(cancel) || 0;
        if (aShare) {
          item.has_a = true;
        } else {
          item.has_non_a = true;
          item.hk_days_win.add(td);
          item.hk_amount_win += amtHkd;
          item.hk_shares_win += sh;
        }
        if (td >= item.last_date) {
          item.last_date = td;
          if (cumPct != null) item.latest_cum_pct = cumPct;
        }
      }
    }
    return [...map.values()].map((it) => ({
      ...it,
      days_win: it.days_win.size,
      hk_days_win: it.hk_days_win.size,
      vwap_win: it.hk_shares_win > 0 ? it.hk_amount_win / it.hk_shares_win : null,
      market_scope_win: it.has_a && !it.has_non_a ? "A_ONLY" : it.has_a ? "AH_BOTH" : "HK_ONLY",
      cancel_ratio: it.shares_win > 0 ? it.cancel_win / it.shares_win : 0,
    }));
  }

  function getScreenerWindowRow(c) {
    switch (state.scrWindow) {
      case "5d":
        return {
          amount: c.amount_5d_hkd || 0,
          days: c.days_5d ?? 0,
          hkDays: c.hk_days_5d ?? 0,
          vwap: c.hk_vwap_60d_hkd ?? c.hk_vwap_2026_hkd ?? c.hk_vwap_all_hkd ?? null,
        };
      case "20d":
        return {
          amount: c.amount_20d_hkd || 0,
          days: c.days_20d ?? 0,
          hkDays: c.hk_days_20d ?? 0,
          vwap: c.hk_vwap_60d_hkd ?? c.hk_vwap_2026_hkd ?? c.hk_vwap_all_hkd ?? null,
        };
      case "60d":
        return {
          amount: c.amount_60d_hkd || 0,
          days: c.days_60d ?? 0,
          hkDays: c.hk_days_60d ?? 0,
          vwap: c.hk_vwap_60d_hkd ?? null,
        };
      case "2026":
        return {
          amount: c.amount_2026_hkd || 0,
          days: c.days_2026 ?? 0,
          hkDays: c.hk_days_2026 ?? 0,
          vwap: c.hk_vwap_2026_hkd ?? null,
        };
      case "2025":
        return {
          amount: c.amount_2025_hkd || 0,
          days: c.days_2025 ?? 0,
          hkDays: c.hk_days_2025 ?? 0,
          vwap: c.hk_vwap_2025_hkd ?? null,
        };
      case "2024":
        return {
          amount: c.amount_2024_hkd || 0,
          days: c.days_2024 ?? 0,
          hkDays: c.hk_days_2024 ?? 0,
          vwap: c.hk_vwap_2024_hkd ?? null,
        };
      default:
        return {
          amount: c.amount_all_hkd || 0,
          days: c.days_all ?? 0,
          hkDays: c.hk_days_all ?? 0,
          vwap: c.hk_vwap_all_hkd ?? null,
        };
    }
  }

  function buildScreenerJoinedList() {
    let baseRows;
    if (state.scrWindow === "custom" && state.scrCustomRows) {
      baseRows = state.scrCustomRows.map((x) => {
        const s = state.summaryByCode[x.code] || {};
        return {
          code: x.code,
          name_zh: x.name_zh || s.name_zh || x.code,
          company_en: x.company_en || s.company_en || "",
          amount_win: x.amount_win,
          days_win: x.days_win,
          hkDaysWin: x.hk_days_win ?? 0,
          vwap_ref: x.market_scope_win === "A_ONLY" ? null : x.vwap_win,
          marketScope: x.market_scope_win || s.market_scope || "HK_ONLY",
          hasPriceBreak: Boolean(s.has_price_break),
          cancel_ratio: x.cancel_ratio ?? s.cancel_ratio ?? 0,
          latest_cum_pct: x.latest_cum_pct ?? s.latest_cum_pct ?? null,
          amount_ttm_hkd: s.amount_ttm_hkd || 0,
          active_streak: s.active_streak || 0,
          last_date: x.last_date || s.last_date,
        };
      });
    } else {
      baseRows = (state.companiesSummary?.companies || []).map((c) => {
        const w = getScreenerWindowRow(c);
        return {
          code: c.code,
          name_zh: c.name_zh,
          company_en: c.company_en,
          amount_win: w.amount,
          days_win: w.days,
          hkDaysWin: w.hkDays,
          vwap_ref: c.market_scope === "A_ONLY" ? null : w.vwap,
          marketScope: c.market_scope || "HK_ONLY",
          hasPriceBreak: Boolean(c.has_price_break),
          cancel_ratio: c.cancel_ratio ?? 0,
          latest_cum_pct: c.latest_cum_pct ?? null,
          amount_ttm_hkd: c.amount_ttm_hkd || 0,
          active_streak: c.active_streak || 0,
          last_date: c.last_date,
        };
      });
    }

    return baseRows.map((row) => {
      const f = state.financials?.companies?.[row.code];
      const val = f?.val || {};
      const isDelisted = Boolean(f?.is_delisted);
      const mcapHkd = getLiveAhMcapHkd(row.code) || val.ah_mcap_hkd || null;
      const priceHkd = isDelisted ? null : (getLivePriceHkd(row.code) || val.price_hkd || null);
      const buybackYield = mcapHkd && mcapHkd > 0 && row.amount_ttm_hkd > 0
        ? (row.amount_ttm_hkd / mcapHkd) * 100
        : (val.buyback_yield_ttm ?? 0);
      const divAfterTax = val.div_yield_aftertax ?? 0;
      const totalYield = divAfterTax + buybackYield;
      const validVwapCompare = row.marketScope !== "A_ONLY" && !row.hasPriceBreak && !isDelisted && priceHkd && row.vwap_ref && row.vwap_ref > 0;
      const vwapDiffPct = validVwapCompare ? ((priceHkd - row.vwap_ref) / row.vwap_ref) * 100 : null;
      const pe = getEffectiveQuote(row.code)?.peTtm ?? val.pe_ttm ?? null;
      const pb = getEffectiveQuote(row.code)?.pb ?? val.pb ?? null;
      const redLines = f?.red_lines || [];
      return {
        ...row,
        fin: f,
        isDelisted,
        hasStatements: Boolean(f?.has_statements),
        mcapHkd,
        priceHkd,
        buybackYield,
        divAfterTax,
        totalYield,
        vwapDiffPct,
        pe,
        pb,
        fcfYield: val.fcf_yield_pct ?? null,
        isExtremeFcf: Boolean(val.is_extreme_fcf_outlier),
        isSpecialDiv: Boolean(val.is_special_div_suspect),
        strictFcfHkd: val.strict_fcf_hkd ?? null,
        strictNetCashHkd: val.strict_net_cash_hkd ?? null,
        netCashPct: val.net_cash_mcap_pct ?? null,
        isFinancial: Boolean(f?.is_financial),
        redLines,
      };
    });
  }

  function renderScreenerPage() {
    if (!state.companiesSummary) return;
    ensureFinancialsLoaded();
    const bannerEl = $("scr-pro-banner");
    if (!isProUnlocked()) {
      bannerEl.innerHTML = `<div class="pro-lock-banner"><span><strong>免費版預覽：</strong>僅顯示前 8 筆結果；策略預設、自訂區間、進階條件與 CSV 匯出屬 Pro（每月 18 港元）。</span><button type="button" class="mini-btn" data-open-paywall="1">解鎖 Pro</button></div>`;
    } else {
      bannerEl.innerHTML = "";
    }

    $("scr-watch-only")?.classList.toggle("active", state.scrWatchOnly);
    $("scr-quick-flags")?.querySelectorAll("[data-scr-mcap]").forEach((b) => {
      b.classList.toggle("active", Number(b.dataset.scrMcap) === state.scrMinMcapYi);
    });

    const qNorm = normalizeSearchText(state.scrQuery.trim());
    const minAmt = (parseFloat($("scr-min-amt").value) || 0) * 1e4;
    const minDays = parseInt($("scr-min-days").value, 10) || 0;
    const minByield = parseFloat($("scr-min-byield").value) || 0;
    const maxPe = parseFloat($("scr-max-pe").value) || 0;
    const maxPb = parseFloat($("scr-max-pb").value) || 0;
    const onlyCancel = $("scr-only-cancel").checked;
    const onlyFcf = $("scr-only-fcf").checked;
    const noRedline = $("scr-no-redline").checked;
    const minMcapHkd = !qNorm && state.scrMinMcapYi > 0 ? state.scrMinMcapYi * 1e8 : 0;

    let list = buildScreenerJoinedList().filter((r) => {
      if (state.scrWindow !== "all" && r.amount_win <= 0) return false;
      if (state.scrWatchOnly && !state.watchlist.has(r.code)) return false;
      if (qNorm && !matchesQuery(qNorm, r.code, r.name_zh, r.company_en)) return false;
      if (minMcapHkd > 0 && (!r.mcapHkd || r.mcapHkd < minMcapHkd)) return false;
      if (minAmt > 0 && r.amount_win < minAmt) return false;
      if (minDays > 0 && r.days_win < minDays) return false;
      if (minByield > 0 && r.buybackYield < minByield) return false;
      if (maxPe > 0 && (r.pe == null || r.pe <= 0 || r.pe > maxPe)) return false;
      if (maxPb > 0 && (r.pb == null || r.pb <= 0 || r.pb > maxPb)) return false;
      if (onlyCancel && r.cancel_ratio < 0.9) return false;
      if (onlyFcf && (r.isFinancial || !r.hasStatements || r.strictFcfHkd == null || r.strictFcfHkd <= 0)) return false;
      if (noRedline && (!r.hasStatements || r.redLines.length > 0)) return false;

      if (state.scrPreset === "discount_vwap") {
        if (r.marketScope === "A_ONLY" || r.hasPriceBreak || r.hkDaysWin < 2) return false;
        if (r.vwapDiffPct == null || r.vwapDiffPct >= 0 || r.vwapDiffPct < -45) return false;
      } else if (state.scrPreset === "high_total_yield") {
        if (r.isDelisted || r.totalYield < 8 || r.buybackYield < 0.5) return false;
      } else if (state.scrPreset === "net_cash_fcf") {
        if (r.isFinancial || !r.hasStatements || r.strictNetCashHkd == null || r.strictNetCashHkd <= 0 || r.strictFcfHkd == null || r.strictFcfHkd <= 0 || r.redLines.length > 0) return false;
      } else if (state.scrPreset === "near_10pct_cap") {
        if ((r.latest_cum_pct ?? 0) < 0.05 || r.cancel_ratio < 0.95) return false;
      }
      return true;
    });

    const sortKey = state.scrSort;
    list.sort((a, b) => {
      if (sortKey === "buyback_yield") return (b.buybackYield ?? -999) - (a.buybackYield ?? -999);
      if (sortKey === "total_yield") {
        const aZero = a.buybackYield <= 0 ? 1 : 0;
        const bZero = b.buybackYield <= 0 ? 1 : 0;
        if (aZero !== bZero) return aZero - bZero;
        return (b.totalYield ?? -999) - (a.totalYield ?? -999);
      }
      if (sortKey === "vwap_discount") {
        const va = a.vwapDiffPct == null ? 999 : a.vwapDiffPct;
        const vb = b.vwapDiffPct == null ? 999 : b.vwapDiffPct;
        return va - vb;
      }
      if (sortKey === "fcf_yield") {
        const aOut = a.isExtremeFcf ? 1 : 0;
        const bOut = b.isExtremeFcf ? 1 : 0;
        if (aOut !== bOut) return aOut - bOut;
        return (b.fcfYield ?? -999) - (a.fcfYield ?? -999);
      }
      if (sortKey === "days") return (b.days_win ?? 0) - (a.days_win ?? 0);
      if (sortKey === "cum_pct") return (b.latest_cum_pct ?? -1) - (a.latest_cum_pct ?? -1);
      return (b.amount_win ?? 0) - (a.amount_win ?? 0);
    });

    state.scrLastFiltered = list;
    $("scr-result-count").textContent = `符合 ${list.length} 間公司`;

    const shown = isProUnlocked() ? list.slice(0, 120) : list.slice(0, 8);
    if (!shown.length) {
      $("scr-list").innerHTML = `<div class="status-box">${state.scrWatchOnly ? "自選名單中暫無符合當前窗口的股份。" : "找不到符合篩選條件的股份，可嘗試放寬條件或重設策略。"}</div>`;
      return;
    }

    const cardsHtml = shown.map((r) => {
      const diffCls = r.vwapDiffPct != null ? (r.vwapDiffPct < 0 ? "val-pos" : "val-neg") : "val-muted";
      const diffStr = r.marketScope === "A_ONLY"
        ? "僅A股"
        : r.hasPriceBreak
        ? "價差斷層"
        : r.vwapDiffPct != null
        ? fmtPctVal(r.vwapDiffPct, 1, true)
        : "—";
      const extraTags = [];
      if (r.marketScope === "A_ONLY") extraTags.push(`<span class="pill brass">僅A股回購</span>`);
      if (r.hasPriceBreak) extraTags.push(`<span class="pill warn">疑似拆合股／除權斷層</span>`);
      if (r.isDelisted) extraTags.push(`<span class="pill">已退市</span>`);
      const rlTags = r.redLines.slice(0, 2).map((fl) => `<span class="pill neg">${escapeHtml(fl)}</span>`).join("");

      return `
        <div role="button" tabindex="0" class="data-card" data-open-code="${escapeHtml(r.code)}">
          <div class="card-top">
            <div class="card-id">
              <div class="card-name-row">
                ${starBtnHtml(r.code)}
                <span class="stock-code tabular">${escapeHtml(r.code)}</span>
                <span class="stock-name">${escapeHtml(r.name_zh)}</span>
              </div>
              <div class="card-tags">
                <span class="pill navy">${r.days_win} 日</span>
                <span class="pill">${r.cancel_ratio >= 0.9 ? "擬註銷" : `註銷 ${(r.cancel_ratio * 100).toFixed(0)}%`}</span>
                ${extraTags.join("")}
                ${rlTags}
              </div>
            </div>
            <div class="card-right">
              <div class="card-primary tabular">${fmtShortHkd(r.amount_win)}</div>
              <div class="card-secondary tabular">累計 ${fmtRatioPct(r.latest_cum_pct, 2)}</div>
            </div>
          </div>
          ${mandateGaugeHtml(r.latest_cum_pct)}
          <div class="card-metrics-strip">
            <div class="m-cell"><span class="m-k">較港股均價</span><span class="m-v tabular ${diffCls}">${diffStr}</span></div>
            <div class="m-cell"><span class="m-k">TTM 回購率</span><span class="m-v tabular">${fmtPctVal(r.buybackYield, 2)}</span></div>
            <div class="m-cell"><span class="m-k">稅後總回報</span><span class="m-v tabular">${fmtPctVal(r.totalYield, 2)}</span></div>
          </div>
          <div class="card-metrics-row">
            <div class="m-cell"><span class="m-k">PE (TTM)</span><span class="m-v tabular">${r.pe ? fmtNum(r.pe, 1) : "—"}</span></div>
            <div class="m-cell"><span class="m-k">PB</span><span class="m-v tabular">${r.pb ? fmtNum(r.pb, 2) : "—"}</span></div>
            <div class="m-cell"><span class="m-k">嚴格FCF率</span><span class="m-v tabular">${r.isFinancial ? "金融不適用" : !r.hasStatements ? "無三表" : r.fcfYield != null ? fmtPctVal(r.fcfYield, 1) : "—"}</span></div>
          </div>
        </div>`;
    }).join("");

    const trHtml = shown.map((r) => {
      const diffCls = r.vwapDiffPct != null ? (r.vwapDiffPct < 0 ? "val-pos" : "val-neg") : "val-muted";
      const diffStr = r.marketScope === "A_ONLY" ? "僅A股" : r.hasPriceBreak ? "斷層" : r.vwapDiffPct != null ? fmtPctVal(r.vwapDiffPct, 1, true) : "—";
      const rlCell = !r.hasStatements
        ? `<span class="pill">無三表</span>`
        : r.redLines.length
        ? `<span class="pill neg">${r.redLines.length} 項</span>`
        : `<span class="pill pos">清潔</span>`;
      return `
        <tr data-open-code="${escapeHtml(r.code)}">
          <th>${starBtnHtml(r.code)} <span class="stock-code tabular">${escapeHtml(r.code)}</span> ${escapeHtml(r.name_zh)}</th>
          <td class="tabular">${fmtShortHkd(r.amount_win)}</td>
          <td class="tabular">${r.days_win}</td>
          <td class="tabular">${r.marketScope === "A_ONLY" ? "A股RMB" : fmtPrice(r.vwap_ref)}</td>
          <td class="tabular ${diffCls}">${diffStr}</td>
          <td class="tabular">${fmtPctVal(r.buybackYield, 2)}</td>
          <td class="tabular">${fmtPctVal(r.totalYield, 2)}</td>
          <td class="tabular">${r.isFinancial ? "不適用" : !r.hasStatements ? "—" : r.fcfYield != null ? fmtPctVal(r.fcfYield, 1) : "—"}</td>
          <td class="tabular">${r.pe ? fmtNum(r.pe, 1) : "—"}</td>
          <td class="tabular">${r.pb ? fmtNum(r.pb, 2) : "—"}</td>
          <td class="tabular">${fmtRatioPct(r.latest_cum_pct, 2)}</td>
          <td>${rlCell}</td>
        </tr>`;
    }).join("");

    const moreNote = list.length > shown.length && isProUnlocked()
      ? `<div class="panel-footnote" style="text-align:center">畫面顯示前 120 間公司，點按「匯出 CSV」可下載全部 ${list.length} 筆結果。</div>`
      : "";

    $("scr-list").innerHTML = `
      <div class="card-list">${cardsHtml}</div>
      <div class="desktop-table-wrap">
        <div class="table-wrapper" role="region" aria-label="篩選結果列表" tabindex="0">
          <table class="dense-table">
            <thead>
              <tr>
                <th>公司</th><th>期內金額(HKD)</th><th>天數</th><th>港股均價(HKD)</th><th>折溢價</th>
                <th>回購率</th><th>稅後總回報</th><th>FCF率</th><th>PE</th><th>PB</th><th>累計%</th><th>紅線</th>
              </tr>
            </thead>
            <tbody>${trHtml}</tbody>
          </table>
        </div>
      </div>${moreNote}`;
  }

  // ==================== TAB 4: FINANCIALS & VALUATION ====================
  async function renderFinancialsPage() {
    const data = await ensureFinancialsLoaded();
    if (!data) {
      $("fin-list").innerHTML = `<div class="status-box">五年三表資料庫暫時未能載入，請稍後再試或檢查網路連線。</div>`;
      return;
    }

    const bannerEl = $("fin-pro-banner");
    if (bannerEl) {
      if (!isProUnlocked()) {
        bannerEl.innerHTML = `<div class="pro-lock-banner"><span><strong>免費版預覽：</strong>僅顯示前 6 筆摘要，深度三表與估值滑桿開放 <strong>00700／00883</strong> 免費體驗。</span><button type="button" class="mini-btn" data-open-paywall="1">解鎖 Pro</button></div>`;
      } else {
        bannerEl.innerHTML = "";
      }
    }

    const entries = Object.values(data.companies || {});
    const withStmt = entries.filter((e) => e.has_statements !== false && (e.i?.length || e.b?.length || e.c?.length));
    const posFcf = withStmt.filter((e) => !e.is_financial && e.val?.strict_fcf_hkd > 0).length;
    const cleanCnt = withStmt.filter((e) => !(e.red_lines?.length)).length;

    $("fin-kpi-total").textContent = `${withStmt.length} 間`;
    $("fin-kpi-pct").textContent = `覆蓋率 ${data.coverage?.stmt_pct ?? "—"}%`;
    $("fin-kpi-posfcf").textContent = `${posFcf} 間`;
    $("fin-kpi-clean").textContent = `${cleanCnt} 間`;

    $("fin-watch-only")?.classList.toggle("active", state.finWatchOnly);
    $("fin-mcap-chips")?.querySelectorAll("[data-mcap]").forEach((b) => {
      b.classList.toggle("active", Number(b.dataset.mcap) === state.finMinMcapYi);
    });

    const qNorm = normalizeSearchText(state.finQuery.trim());
    const minMcapHkd = !qNorm && state.finMinMcapYi > 0 ? state.finMinMcapYi * 1e8 : 0;
    const noteEl = $("fin-mcap-note");
    if (noteEl) {
      noteEl.textContent = qNorm
        ? "搜尋模式：已自動略過市值門檻，查詢全量資料庫"
        : state.finMinMcapYi > 0
        ? `已套用市值門檻 ≥${state.finMinMcapYi} 億港元（排除微盤極端值干擾）`
        : "目前顯示全部市值（含 <20 億微盤股與極端值）";
    }

    let list = entries.filter((e) => {
      const mcapHkd = getLiveAhMcapHkd(e.code) || e.val?.ah_mcap_hkd || 0;
      if (state.finWatchOnly && !state.watchlist.has(e.code)) return false;
      if (state.finOrg !== "ALL" && e.org_type !== state.finOrg) return false;
      if (minMcapHkd > 0 && (!mcapHkd || mcapHkd < minMcapHkd)) return false;
      if (state.finOnlyClean && (e.has_statements === false || e.red_lines?.length)) return false;
      if (state.finOnlyNetCash && (e.is_financial || e.has_statements === false || !(e.val?.strict_net_cash_hkd > 0))) return false;
      if (qNorm) {
        const s = state.summaryByCode[e.code];
        if (!matchesQuery(qNorm, e.code, e.name_zh, s?.company_en)) return false;
      }
      return true;
    });

    const sk = state.finSort;
    list.sort((a, b) => {
      const va = a.val || {}, vb = b.val || {};
      if (sk === "fcf_yield") {
        const ao = va.is_extreme_fcf_outlier ? 1 : 0;
        const bo = vb.is_extreme_fcf_outlier ? 1 : 0;
        if (ao !== bo) return ao - bo;
        return (vb.fcf_yield_pct ?? -999) - (va.fcf_yield_pct ?? -999);
      }
      if (sk === "net_cash_pct") return (vb.net_cash_mcap_pct ?? -999) - (va.net_cash_mcap_pct ?? -999);
      if (sk === "low_pb") return (va.pb > 0 ? va.pb : 999) - (vb.pb > 0 ? vb.pb : 999);
      if (sk === "low_pe") return (va.pe_ttm > 0 ? va.pe_ttm : 999) - (vb.pe_ttm > 0 ? vb.pe_ttm : 999);
      if (sk === "buyback_yield") return (vb.buyback_yield_ttm ?? -999) - (va.buyback_yield_ttm ?? -999);
      // total_yield: deprioritize zero-buyback stocks so active buybacks lead
      const az = (va.buyback_yield_ttm ?? 0) <= 0 ? 1 : 0;
      const bz = (vb.buyback_yield_ttm ?? 0) <= 0 ? 1 : 0;
      if (az !== bz) return az - bz;
      return (vb.total_yield_aftertax ?? -999) - (va.total_yield_aftertax ?? -999);
    });

    $("fin-result-count").textContent = `符合 ${list.length} 間`;
    const shown = isProUnlocked() ? list.slice(0, 120) : list.slice(0, 6);
    if (!shown.length) {
      $("fin-list").innerHTML = `<div class="status-box">${state.finWatchOnly ? "自選名單中暫無符合條件的公司。" : "找不到符合條件的公司財報。"}</div>`;
      return;
    }

    const cardsHtml = shown.map((e) => {
      const v = e.val || {};
      const hasStmt = e.has_statements !== false && (e.i?.length || e.b?.length || e.c?.length);
      const rlHtml = hasStmt ? (e.red_lines || []).map((r) => `<span class="pill neg">${escapeHtml(r)}</span>`).join("") : `<span class="pill">REIT/無三表</span>`;
      const extraTags = [];
      if (e.is_delisted) extraTags.push(`<span class="pill">已退市</span>`);
      if (v.is_special_div_suspect) extraTags.push(`<span class="pill warn">疑含特別息</span>`);
      if (v.is_extreme_fcf_outlier) extraTags.push(`<span class="pill warn">極端值待核</span>`);
      const bbY = v.buyback_yield_ttm ?? 0;
      if (!e.is_delisted && bbY <= 0) extraTags.push(`<span class="pill">近12月零回購</span>`);
      const divAT = v.div_yield_aftertax ?? 0;
      const totY = v.total_yield_aftertax ?? (divAT + bbY);
      const ncStr = e.is_financial ? "金融不適用" : !hasStmt ? "無三表" : v.net_cash_mcap_pct != null ? fmtPctVal(v.net_cash_mcap_pct, 1) : "—";
      const fcfStr = e.is_financial ? "金融不適用" : !hasStmt ? "無三表" : v.fcf_yield_pct != null ? fmtPctVal(v.fcf_yield_pct, 1) : "—";

      let primaryVal = totY > 0 ? fmtPctVal(totY, 2) : "—";
      let primaryLbl = "稅後總回報";
      if (sk === "buyback_yield") {
        primaryVal = fmtPctVal(bbY, 2);
        primaryLbl = "TTM 回購率";
      } else if (sk === "fcf_yield") {
        primaryVal = fcfStr;
        primaryLbl = "嚴格FCF率";
      } else if (sk === "net_cash_pct") {
        primaryVal = ncStr;
        primaryLbl = "淨現金/市值";
      } else if (sk === "low_pb") {
        primaryVal = v.pb ? `${fmtNum(v.pb, 2)}x` : "—";
        primaryLbl = "市淨率 PB";
      } else if (sk === "low_pe") {
        primaryVal = v.pe_ttm ? `${fmtNum(v.pe_ttm, 1)}x` : "—";
        primaryLbl = "PE (TTM)";
      }

      return `
        <div role="button" tabindex="0" class="data-card" data-open-code="${escapeHtml(e.code)}" data-open-tab="financials">
          <div class="card-top">
            <div class="card-id">
              <div class="card-name-row">
                ${starBtnHtml(e.code)}
                <span class="stock-code tabular">${escapeHtml(e.code)}</span>
                <span class="stock-name">${escapeHtml(e.name_zh)}</span>
              </div>
              <div class="card-tags">
                <span class="pill navy">${escapeHtml(e.org_type || "一般企業")}</span>
                <span class="pill">${escapeHtml(e.sec_type_zh || "非H股")} 稅${Math.round((e.div_tax_rate || 0) * 100)}%</span>
                ${extraTags.join("")}
                ${rlHtml}
              </div>
            </div>
            <div class="card-right">
              <div class="card-primary tabular">${primaryVal}</div>
              <div class="card-secondary">${primaryLbl}</div>
            </div>
          </div>
          <div class="card-metrics-strip">
            <div class="m-cell"><span class="m-k">稅後股息+回購</span><span class="m-v tabular">${fmtNum(divAT, 1)}% + ${fmtNum(bbY, 1)}%</span></div>
            <div class="m-cell"><span class="m-k">PE (TTM) / PB</span><span class="m-v tabular">${v.pe_ttm ? fmtNum(v.pe_ttm, 1) : "—"} / ${v.pb ? fmtNum(v.pb, 2) : "—"}</span></div>
            <div class="m-cell"><span class="m-k">A+H 總市值</span><span class="m-v tabular">${e.is_delisted ? "已退市" : v.ah_mcap_hkd ? fmtShortHkd(v.ah_mcap_hkd) : "—"}</span></div>
          </div>
          <div class="card-metrics-row">
            <div class="m-cell"><span class="m-k">嚴格FCF率</span><span class="m-v tabular">${fcfStr}</span></div>
            <div class="m-cell"><span class="m-k">淨現金/市值</span><span class="m-v tabular">${ncStr}</span></div>
            <div class="m-cell"><span class="m-k">財報口徑</span><span class="m-v">${escapeHtml(e.curr_label || e.curr || "HKD")}</span></div>
          </div>
        </div>`;
    }).join("");

    const trHtml = shown.map((e) => {
      const v = e.val || {};
      const hasStmt = e.has_statements !== false && (e.i?.length || e.b?.length || e.c?.length);
      const bbY = v.buyback_yield_ttm ?? 0;
      const divAT = v.div_yield_aftertax ?? 0;
      const totY = v.total_yield_aftertax ?? (divAT + bbY);
      const rlCell = !hasStmt
        ? `<span class="pill">無三表</span>`
        : e.red_lines?.length
        ? `<span class="pill neg">${escapeHtml(e.red_lines.join("、"))}</span>`
        : `<span class="pill pos">清潔</span>`;
      return `
        <tr data-open-code="${escapeHtml(e.code)}" data-open-tab="financials">
          <th>${starBtnHtml(e.code)} <span class="stock-code tabular">${escapeHtml(e.code)}</span> ${escapeHtml(e.name_zh)}</th>
          <td>${escapeHtml(e.org_type || "—")}</td>
          <td class="tabular">${v.pe_ttm ? fmtNum(v.pe_ttm, 1) : "—"}</td>
          <td class="tabular">${v.pb ? fmtNum(v.pb, 2) : "—"}</td>
          <td class="tabular">${e.is_financial ? "不適用" : !hasStmt ? "—" : v.fcf_yield_pct != null ? fmtPctVal(v.fcf_yield_pct, 1) : "—"}${v.is_extreme_fcf_outlier ? " ⚠" : ""}</td>
          <td class="tabular">${e.is_financial ? "不適用" : !hasStmt ? "—" : v.net_cash_mcap_pct != null ? fmtPctVal(v.net_cash_mcap_pct, 1) : "—"}</td>
          <td class="tabular">${fmtPctVal(divAT, 2)}${v.is_special_div_suspect ? " ⚠" : ""}</td>
          <td class="tabular">${fmtPctVal(bbY, 2)}</td>
          <td class="tabular val-pos">${fmtPctVal(totY, 2)}</td>
          <td>${rlCell}</td>
        </tr>`;
    }).join("");

    $("fin-list").innerHTML = `
      <div class="card-list">${cardsHtml}</div>
      <div class="desktop-table-wrap">
        <div class="table-wrapper" role="region" aria-label="五年三表估值列表" tabindex="0">
          <table class="dense-table">
            <thead>
              <tr>
                <th>公司</th><th>行業</th><th>PE(TTM)</th><th>PB</th><th>嚴格FCF率</th>
                <th>淨現金/市值</th><th>稅後股息</th><th>TTM回購</th><th>綜合回報</th><th>紅線</th>
              </tr>
            </thead>
            <tbody>${trHtml}</tbody>
          </table>
        </div>
      </div>`;
  }

  // ==================== COMPANY DEEP-DIVE <dialog> ====================
  function getCompanyHistoryRows(code) {
    const rows = [];
    const years = Object.keys(state.historyShards).map(Number).sort();
    for (const y of years) {
      const shard = state.historyShards[y];
      for (const r of shard.rows || []) {
        if (r[2] !== code) continue;
        const curr = shard.currencies?.[r[7]] || "HKD";
        const method = shard.methods?.[r[8]] || "Exchange";
        const secType = shard.sec_types?.[r[13]] || "ORD";
        const aShare = isAShareRow({ sec_type: secType, method });
        const sh = Number(r[3]) || 0;
        const rawAmt = Number(r[6]) || 0;
        const high = r[4] != null ? Number(r[4]) : null;
        const low = r[5] != null ? Number(r[5]) : high;
        const mid = high && low ? (high + low) / 2 : Number(high || low || 0);
        const isOutlier = sh > 0 && mid > 0 && rawAmt > 0 && (rawAmt / sh / mid > 2.5 || rawAmt / sh / mid < 0.05 || (curr === "HKD" && rawAmt / sh / mid < 0.25));
        const effAmt = isOutlier || (rawAmt <= 0 && sh > 0 && mid > 0) ? sh * mid : rawAmt;
        const amtHkd = effAmt * (state.fxToHkd[curr] ?? DEFAULT_FX[curr] ?? 1);
        const vwapHkd = sh > 0 ? amtHkd / sh : null;
        rows.push({
          trading_date: r[0],
          publish_date: r[1],
          shares: sh,
          high,
          low,
          raw_amount: rawAmt,
          eff_amount_hkd: amtHkd,
          vwap_hkd: vwapHkd,
          curr,
          method,
          sec_type: secType,
          is_a_share: aShare,
          cancel: Number(r[9]) || 0,
          treasury: Number(r[10]) || 0,
          cum_shares: Number(r[11]) || 0,
          cum_pct: r[12] != null ? Number(r[12]) : null,
          is_outlier: isOutlier,
        });
      }
    }
    rows.sort((a, b) => a.trading_date.localeCompare(b.trading_date));
    return rows;
  }

  async function openCompanyDialog(code, initialTab = "timeline") {
    state.activeCode = code;
    state.activeDetailTab = initialTab;
    const info = getStockName(code);
    const f = state.financials?.companies?.[code];
    const q = getEffectiveQuote(code);
    $("detail-title").textContent = `${code} ${info.zh}`;
    $("detail-subtitle").textContent = f?.is_delisted
      ? `${info.en ? info.en + " · " : ""}已退市／私有化`
      : info.en
      ? `${info.en}${q ? ` · ${currCodePrefix(q.quoteCurrency)}${fmtPrice(q.price)} (${fmtPctVal(q.changePct, 2, true)})` : ""}`
      : (q ? `${currCodePrefix(q.quoteCurrency)}${fmtPrice(q.price)} (${fmtPctVal(q.changePct, 2, true)})` : "HKEX 主板");
    syncWatchButtons();

    selectDetailTab(initialTab);
    const dlg = $("company-dialog");
    if (!dlg.open) dlg.showModal();

    $("detail-timeline-content").innerHTML = `<div class="status-box">正在載入 2024 至今完整回購時間軸…</div>`;
    $("detail-financials-content").innerHTML = `<div class="status-box">正在載入五年 IFRS 三表…</div>`;
    renderCompanyFilingsTab(code);

    await Promise.all([ensureAllHistoryLoaded(), ensureFinancialsLoaded()]);
    if (state.activeCode !== code) return;

    const sc = state.financials?.companies?.[code]?.val?.scenarios;
    state.scenarioState = {
      bearMult: sc?.bear_mult ?? 10,
      baseMult: sc?.base_mult ?? 12,
      bullMult: sc?.bull_mult ?? 15,
      baseFactor: 1.0,
    };

    renderCompanyDialogContent();
    if (!state.quotes[code] && !state.financials?.companies?.[code]?.is_delisted) {
      fetchLiveQuotesForCodes([code], true);
    }
  }

  function selectDetailTab(tabKey) {
    state.activeDetailTab = tabKey;
    const tabs = [...$("detail-tabs").querySelectorAll('[role="tab"]')];
    for (const t of tabs) {
      const sel = t.dataset.ctab === tabKey;
      t.ariaSelected = String(sel);
      if (sel) t.scrollIntoView({ block: "nearest", inline: "nearest" });
    }
    const map = {
      timeline: "cpanel-timeline",
      financials: "cpanel-financials",
      valuation: "cpanel-valuation",
      filings: "cpanel-filings",
    };
    for (const [k, pid] of Object.entries(map)) {
      const p = $(pid);
      if (!p) continue;
      if (k === tabKey) {
        p.hidden = false;
        p.setAttribute("tabindex", "0");
      } else {
        p.hidden = "until-found";
        p.removeAttribute("tabindex");
      }
    }
    if (tabKey === "timeline" && $("company-dialog").open) {
      requestAnimationFrame(() => renderCompanyTimelineChart());
    }
  }

  function renderCompanyDialogContent() {
    const code = state.activeCode;
    if (!code) return;
    syncWatchButtons();
    renderCompanyTimelineTab(code);
    renderCompanyFinancialsTab(code);
    renderCompanyValuationTab(code);
    renderCompanyFilingsTab(code);
  }

  function renderCompanyTimelineTab(code) {
    const s = state.summaryByCode[code] || {};
    const f = state.financials?.companies?.[code];
    const isDelisted = Boolean(f?.is_delisted);
    const rows = getCompanyHistoryRows(code);
    const livePrice = isDelisted ? null : getLivePriceHkd(code);
    const isAOnly = s.market_scope === "A_ONLY";
    const hasBreak = Boolean(s.has_price_break);
    const hkVwap26 = s.hk_vwap_2026_hkd ?? null;
    const hkVwapAll = s.hk_vwap_all_hkd ?? null;
    const refVwap = isAOnly ? null : (hkVwap26 ?? hkVwapAll);
    const discountPct = !isAOnly && !hasBreak && livePrice && refVwap ? ((livePrice - refVwap) / refVwap) * 100 : null;
    const outlierCnt = rows.filter((r) => r.is_outlier).length;

    let vwapLabel = "2026 港股均價 (HKD)";
    let vwapValStr = hkVwap26 ? `HKD ${fmtPrice(hkVwap26)}` : "—";
    let vwapSubStr = `全期港股均價：${hkVwapAll ? "HKD " + fmtPrice(hkVwapAll) : "—"}`;
    if (isAOnly) {
      vwapLabel = "A股回購均價 (RMB)";
      vwapValStr = s.a_vwap_rmb ? `RMB ${fmtPrice(s.a_vwap_rmb)}` : "—";
      vwapSubStr = "僅 A 股回購（獨立計價）";
    } else if (!hkVwap26 && hkVwapAll) {
      vwapLabel = "歷年港股均價 (HKD)";
      vwapValStr = `HKD ${fmtPrice(hkVwapAll)}`;
      vwapSubStr = "2026 年暫無港股回購";
    }

    const discValStr = isAOnly
      ? "僅A股"
      : hasBreak
      ? "疑似斷層"
      : isDelisted
      ? "已退市"
      : discountPct != null
      ? fmtPctVal(discountPct, 2, true)
      : "—";
    const discSubStr = isAOnly
      ? "免跨市場價差誤判"
      : hasBreak
      ? "疑似拆合股／大除權"
      : s.active_streak > 0
      ? `連購 ${s.active_streak} 日`
      : `距上次 ${s.days_since_last ?? "—"} 個交易日`;

    const kpiHtml = `
      <div class="kpi-grid">
        <div class="kpi-card">
          <div class="kpi-label"><span>2024至今總額</span></div>
          <div class="kpi-value tabular">${fmtShortHkd(s.amount_all_hkd)}</div>
          <div class="kpi-sub tabular">2026年：${fmtShortHkd(s.amount_2026_hkd)}</div>
        </div>
        <div class="kpi-card">
          <div class="kpi-label"><span>回購天數 / 擬註銷</span></div>
          <div class="kpi-value tabular">${s.days_all ?? rows.length} 日</div>
          <div class="kpi-sub tabular">註銷佔比 ${s.cancel_ratio != null ? `${(s.cancel_ratio * 100).toFixed(1)}%` : "—"}</div>
        </div>
        <div class="kpi-card">
          <div class="kpi-label"><span>${vwapLabel}</span></div>
          <div class="kpi-value tabular">${vwapValStr}</div>
          <div class="kpi-sub tabular">${vwapSubStr}</div>
        </div>
        <div class="kpi-card">
          <div class="kpi-label"><span>現價較均價折溢</span></div>
          <div class="kpi-value tabular ${discountPct != null ? (discountPct < 0 ? "val-pos" : "val-neg") : ""}">${discValStr}</div>
          <div class="kpi-sub tabular">${discSubStr}</div>
        </div>
      </div>`;

    const gaugeBlock = s.latest_cum_pct > 0
      ? `<div class="section-panel" style="padding:9px 11px">
          <div style="font-size:12px;font-weight:700;color:var(--text-secondary)">授權回購額度進度（一般 10% 上限）</div>
          ${mandateGaugeHtml(s.latest_cum_pct)}
          ${s.latest_cum_pct > 0.10 ? `<div class="panel-footnote" style="color:var(--warn);margin-top:4px">累計比例超過 10%，通常反映跨股東週年大會 (AGM) 新舊授權年度交替，或港交所累計欄位未重設，建議於「官方披露」開啟翌日披露報表核實。</div>` : ""}
        </div>`
      : "";

    const outlierNote = outlierCnt > 0
      ? `<div class="notice-banner">偵測到 ${outlierCnt} 筆港交所原始 XLS 總代價輸入異常（均價偏離高低價逾 2.5x），圖表與統計已改以「股數×均價」校正，下方明細保留官方原值以供核對。</div>`
      : "";
    const breakNote = hasBreak
      ? `<div class="notice-banner">偵測到歷史回購價與近期市價／相鄰回購價出現逾 3.2x 跳變（可能涉及拆合股、大額派息或供股），系統已停用均價折溢價比較。</div>`
      : "";

    const rangeBtns = [
      ["90d", "近 90 筆"],
      ["2026", "2026 至今"],
      ["all", "2024 至今"],
    ].map(([k, lbl]) => `<button type="button" class="chip ${state.timelineRange === k ? "active" : ""}" data-trange="${k}">${lbl}</button>`).join("");

    const revRows = [...rows].reverse();
    const tableRows = revRows.slice(0, 120).map((r) => {
      const pfx = currCodePrefix(r.curr);
      const lo = r.low ?? r.high;
      const hi = r.high ?? r.low;
      const rangeStr = lo != null && hi != null
        ? (lo === hi ? `${pfx}${fmtPrice(hi)}` : `${pfx}${fmtPrice(lo)}–${fmtPrice(hi)}`)
        : "—";
      const aTag = r.is_a_share ? ` <span class="pill brass">A股</span>` : "";
      return `
      <tr>
        <th class="tabular">${escapeHtml(r.trading_date)}${aTag}${r.is_outlier ? ` <span class="pill warn">QA異常</span>` : ""}</th>
        <td class="tabular">${fmtShortHkd(r.eff_amount_hkd)}</td>
        <td class="tabular">${fmtInt(r.shares)}</td>
        <td class="tabular">${rangeStr}</td>
        <td class="tabular">${fmtRatioPct(r.cum_pct, 4)}</td>
        <td>${r.cancel > 0 && r.treasury > 0 ? "註銷+庫存" : r.cancel > 0 ? "擬註銷" : "庫存股"}</td>
      </tr>`;
    }).join("");

    $("detail-timeline-content").innerHTML = `
      ${kpiHtml}
      ${gaugeBlock}
      ${outlierNote}
      ${breakNote}
      <div class="chart-card">
        <div class="chart-header">
          <div class="chart-title">回購金額 (HKD) 與${isAOnly ? "A股折算" : "港股"}推算均價走勢</div>
          <div class="chip-group">${rangeBtns}</div>
        </div>
        <div class="chart-legend" style="margin-bottom:6px">
          <span><span class="legend-dot" style="background:var(--navy)"></span>回購金額</span>
          <span><span class="legend-dot" style="background:var(--brass)"></span>${isAOnly ? "A股均價(折合HKD)" : "港股均價(HKD)"}</span>
          ${!isAOnly && !hasBreak && livePrice ? `<span><span class="legend-dot" style="background:var(--pos)"></span>現價 HKD ${fmtPrice(livePrice)}</span>` : ""}
        </div>
        <div class="chart-canvas-wrap">
          <canvas id="timeline-canvas"></canvas>
          <div class="chart-tooltip tabular" id="timeline-tooltip" hidden></div>
        </div>
      </div>
      <div class="sub-title-sm"><span>回購交易明細（共 ${rows.length} 筆，顯示最新 120 筆）</span></div>
      <div class="fin-matrix-wrap" role="region" aria-label="公司回購歷史明細" tabindex="0" style="max-height:260px">
        <table class="fin-matrix">
          <thead><tr><th>交易日</th><th>港元等值</th><th>股數</th><th>原幣區間</th><th>累計比例</th><th>處置</th></tr></thead>
          <tbody>${tableRows || `<tr><td colspan="6" style="text-align:center">暫無紀錄</td></tr>`}</tbody>
        </table>
      </div>`;

    requestAnimationFrame(() => renderCompanyTimelineChart());
  }

  function renderCompanyTimelineChart() {
    const canvas = $("timeline-canvas");
    if (!canvas || !state.activeCode) return;
    const s = state.summaryByCode[state.activeCode] || {};
    const isAOnly = s.market_scope === "A_ONLY";
    const hasBreak = Boolean(s.has_price_break);
    let raw = getCompanyHistoryRows(state.activeCode);
    if (state.timelineRange === "2026") {
      raw = raw.filter((r) => r.trading_date >= "2026-01-01");
    } else if (state.timelineRange === "90d") {
      raw = raw.slice(-90);
    }

    const grouped = new Map();
    for (const r of raw) {
      const bucketKey = raw.length > 140 ? r.trading_date.slice(0, 7) : r.trading_date;
      let g = grouped.get(bucketKey);
      if (!g) {
        g = { label: bucketKey, amt: 0, shares: 0, hkAmt: 0, hkShares: 0, cumPct: r.cum_pct };
        grouped.set(bucketKey, g);
      }
      g.amt += r.eff_amount_hkd;
      g.shares += r.shares;
      if (isAOnly || !r.is_a_share) {
        g.hkAmt += r.eff_amount_hkd;
        g.hkShares += r.shares;
      }
      g.cumPct = r.cum_pct;
    }
    const pts = [...grouped.values()].map((g) => ({
      ...g,
      vwap: g.hkShares > 0 ? g.hkAmt / g.hkShares : null,
    }));
    state.lastChartPoints = pts;

    const wrap = canvas.parentElement;
    const width = Math.max(260, wrap.clientWidth || 320);
    const height = 220;
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    canvas.width = width * dpr;
    canvas.height = height * dpr;
    canvas.style.width = `${width}px`;
    canvas.style.height = `${height}px`;

    const ctx = canvas.getContext("2d");
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, width, height);

    const metaScheme = getMetaScheme();
    const isDark = metaScheme === "dark" || (metaScheme !== "light" && getOsDark());
    const colNavy = isDark ? "#5aa0e6" : "#163a5f";
    const colBrass = isDark ? "#e2b34c" : "#b48327";
    const colPos = isDark ? "#42c987" : "#0e7a4a";
    const colMuted = isDark ? "#8d9eb5" : "#5b6778";
    const colGrid = isDark ? "rgba(226,232,240,0.13)" : "rgba(15,23,42,0.1)";

    if (!pts.length) {
      ctx.fillStyle = colMuted;
      ctx.font = "13px -apple-system, sans-serif";
      ctx.textAlign = "center";
      ctx.fillText("此時間範圍內暫無回購數據", width / 2, height / 2);
      return;
    }

    const pad = { l: 44, r: 48, t: 16, b: 26 };
    const cw = width - pad.l - pad.r;
    const ch = height - pad.t - pad.b;

    const maxAmt = Math.max(...pts.map((p) => p.amt), 1);
    const livePrice = !isAOnly && !hasBreak ? getLivePriceHkd(state.activeCode) : null;
    const vwapVals = pts.map((p) => p.vwap).filter((v) => v != null && v > 0);
    if (livePrice) vwapVals.push(livePrice);
    const minP = vwapVals.length ? Math.min(...vwapVals) * 0.92 : 0;
    const maxP = vwapVals.length ? Math.max(...vwapVals) * 1.06 : 1;
    const pSpan = Math.max(maxP - minP, 0.01);

    ctx.strokeStyle = colGrid;
    ctx.lineWidth = 1;
    for (let i = 0; i <= 3; i++) {
      const y = pad.t + (ch / 3) * i;
      ctx.beginPath();
      ctx.moveTo(pad.l, y);
      ctx.lineTo(pad.l + cw, y);
      ctx.stroke();

      const pv = maxP - (pSpan / 3) * i;
      ctx.fillStyle = colMuted;
      ctx.font = "10px -apple-system, sans-serif";
      ctx.textAlign = "left";
      const pLabel = pv >= 100 ? pv.toFixed(0) : pv >= 10 ? pv.toFixed(1) : pv >= 1 ? pv.toFixed(2) : pv.toFixed(3);
      ctx.fillText(pLabel, pad.l + cw + 4, y + 3);

      const av = maxAmt * (1 - i / 3);
      ctx.textAlign = "right";
      ctx.fillText(av === 0 ? "0" : av >= 1e8 ? `${(av / 1e8).toFixed(1)}億` : `${Math.round(av / 1e4).toLocaleString("en-US")}萬`, pad.l - 4, y + 3);
    }

    const step = cw / pts.length;
    const barW = Math.max(2, Math.min(18, step * 0.66));
    ctx.fillStyle = colNavy;
    ctx.globalAlpha = 0.65;
    pts.forEach((p, idx) => {
      const bh = (p.amt / maxAmt) * ch;
      const x = pad.l + step * idx + (step - barW) / 2;
      ctx.fillRect(x, pad.t + ch - bh, barW, bh);
    });
    ctx.globalAlpha = 1;

    ctx.strokeStyle = colBrass;
    ctx.lineWidth = 2;
    ctx.beginPath();
    let started = false;
    pts.forEach((p, idx) => {
      if (p.vwap == null) return;
      const x = pad.l + step * idx + step / 2;
      const y = pad.t + ((maxP - p.vwap) / pSpan) * ch;
      if (!started) { ctx.moveTo(x, y); started = true; }
      else ctx.lineTo(x, y);
    });
    ctx.stroke();

    if (livePrice && livePrice >= minP && livePrice <= maxP) {
      const ly = pad.t + ((maxP - livePrice) / pSpan) * ch;
      ctx.save();
      ctx.setLineDash([4, 3]);
      ctx.strokeStyle = colPos;
      ctx.lineWidth = 1.5;
      ctx.beginPath();
      ctx.moveTo(pad.l, ly);
      ctx.lineTo(pad.l + cw, ly);
      ctx.stroke();
      ctx.restore();
    }

    ctx.fillStyle = colMuted;
    ctx.font = "10px -apple-system, sans-serif";
    ctx.textAlign = "left";
    ctx.fillText(pts[0].label, pad.l, height - 8);
    if (pts.length > 1) {
      ctx.textAlign = "right";
      ctx.fillText(pts[pts.length - 1].label, pad.l + cw, height - 8);
    }

    const tip = $("timeline-tooltip");
    const onMove = (evt) => {
      const rect = canvas.getBoundingClientRect();
      const clientX = evt.touches ? evt.touches[0].clientX : evt.clientX;
      const mx = clientX - rect.left;
      const idx = Math.floor((mx - pad.l) / step);
      if (idx < 0 || idx >= pts.length) {
        tip.hidden = true;
        return;
      }
      const p = pts[idx];
      tip.hidden = false;
      tip.innerHTML = `<strong>${escapeHtml(p.label)}</strong><br/>金額：${fmtShortHkd(p.amt)}<br/>均價：${p.vwap ? "HKD " + fmtPrice(p.vwap) : "—"} · 累計 ${fmtRatioPct(p.cumPct, 2)}`;
    };
    canvas.onmousemove = onMove;
    canvas.ontouchmove = onMove;
    canvas.onmouseleave = () => { tip.hidden = true; };
  }

  function render5YSvgChart(entry, mult) {
    const periods = [...new Set([...(entry.i || []).map((x) => x.period), ...(entry.c || []).map((x) => x.period)])];
    const iMap = Object.fromEntries((entry.i || []).map((x) => [x.period, x]));
    const cMap = Object.fromEntries((entry.c || []).map((x) => [x.period, x]));
    const data = periods.slice(-6).map((p) => ({
      p,
      isPartial: p.length > 4,
      rev: iMap[p]?.rev != null ? iMap[p].rev * mult : null,
      np: iMap[p]?.np != null ? iMap[p].np * mult : null,
      fcf: !entry.is_financial && cMap[p]?.strict_fcf != null ? cMap[p].strict_fcf * mult : null,
    }));
    if (!data.length) return "";

    const vals = [];
    for (const d of data) {
      if (d.rev != null) vals.push(d.rev);
      if (d.np != null) vals.push(d.np);
      if (d.fcf != null) vals.push(d.fcf);
    }
    const maxV = Math.max(...vals, 1);
    const minV = Math.min(...vals, 0);
    const span = Math.max(maxV - minV, 1);
    const W = 520, H = 175, pl = 48, pr = 12, pt = 14, pb = 28;
    const cw = W - pl - pr, ch = H - pt - pb;
    const yPos = (v) => pt + ((maxV - v) / span) * ch;
    const zeroY = yPos(0);
    const gStep = cw / data.length;
    const bw = Math.min(18, (gStep - 12) / (entry.is_financial ? 2 : 3));

    let bars = "";
    data.forEach((d, idx) => {
      const gx = pl + idx * gStep + (gStep - bw * (entry.is_financial ? 2 : 3)) / 2;
      const series = entry.is_financial
        ? [[d.rev, "var(--navy)"], [d.np, "var(--brass)"]]
        : [[d.rev, "var(--navy)"], [d.np, "var(--brass)"], [d.fcf, "var(--pos)"]];
      series.forEach(([v, color], si) => {
        if (v == null) return;
        const y = Math.min(yPos(v), zeroY);
        const h = Math.max(1.5, Math.abs(yPos(v) - zeroY));
        const x = gx + si * (bw + 1);
        const stroke = d.isPartial ? `stroke="${color}" stroke-dasharray="3 2" fill-opacity="0.55"` : "";
        bars += `<rect x="${x.toFixed(1)}" y="${y.toFixed(1)}" width="${bw.toFixed(1)}" height="${h.toFixed(1)}" rx="2" fill="${color}" ${stroke}><title>${escapeHtml(d.p)}: ${fmtYiFromMillions(v)} 億</title></rect>`;
      });
      bars += `<text x="${(pl + idx * gStep + gStep / 2).toFixed(1)}" y="${H - 8}" font-size="10.5" fill="var(--text-muted)" text-anchor="middle">${escapeHtml(d.p)}</text>`;
    });

    return `
      <div class="svg-chart-wrap">
        <svg viewBox="0 0 ${W} ${H}" role="img" aria-label="五年營收淨利與嚴格自由現金流圖表">
          <line x1="${pl}" y1="${zeroY.toFixed(1)}" x2="${W - pr}" y2="${zeroY.toFixed(1)}" stroke="var(--border-strong)" stroke-width="1"/>
          <text x="${pl - 5}" y="${pt + 8}" font-size="10" fill="var(--text-muted)" text-anchor="end">${fmtYiFromMillions(maxV)}億</text>
          ${minV >= 0 || (H - pb - zeroY) > 16 ? `<text x="${pl - 5}" y="${(zeroY + 3).toFixed(1)}" font-size="10" fill="var(--text-muted)" text-anchor="end">0</text>` : ""}
          ${minV < 0 ? `<text x="${pl - 5}" y="${(H - pb + 4).toFixed(1)}" font-size="10" fill="var(--text-muted)" text-anchor="end">${fmtYiFromMillions(minV)}億</text>` : ""}
          ${bars}
        </svg>
      </div>`;
  }

  function buildStatementTable(title, rows, spec, mult, unitHeaderLabel) {
    if (!rows?.length) {
      return `<div class="sub-title-sm"><span>${escapeHtml(title)}</span></div><div class="panel-footnote">暫無資料</div>`;
    }
    const periods = rows.map((r) => r.period);
    const body = spec.map(([key, label, cls, isEps]) => {
      const tds = rows.map((r) => {
        const raw = r[key];
        if (raw == null) return `<td class="tabular">—</td>`;
        const val = Number(raw) * mult;
        const txt = isEps ? val.toFixed(3) : fmtYiFromMillions(val);
        return `<td class="tabular">${txt}</td>`;
      }).join("");
      return `<tr class="${cls || ""}"><th>${escapeHtml(label)}</th>${tds}</tr>`;
    }).join("");

    return `
      <div class="sub-title-sm"><span>${escapeHtml(title)}</span><span class="pill">${escapeHtml(unitHeaderLabel)}</span></div>
      <div class="fin-matrix-wrap" role="region" aria-label="${escapeHtml(title)}" tabindex="0">
        <table class="fin-matrix">
          <thead><tr><th>項目（${escapeHtml(unitHeaderLabel)}）</th>${periods.map((p) => `<th class="tabular">${escapeHtml(p)}</th>`).join("")}</tr></thead>
          <tbody>${body}</tbody>
        </table>
      </div>`;
  }

  function freeTabPaywallHtml(code, featureName) {
    return `
      <div class="section-panel" style="text-align:center;padding:24px 16px">
        <div style="font-size:15px;font-weight:700;margin-bottom:6px">Pro 專屬：${escapeHtml(featureName)}</div>
        <p class="panel-footnote" style="margin-bottom:14px">免費版已開放 <strong>00700 騰訊控股</strong> 與 <strong>00883 中國海洋石油</strong> 完整五年三表與互動估值滑桿供體驗。升級 Pro（每月 18 港元／年費 180 港元）即解鎖全部 600+ 間上市公司。</p>
        <div style="display:flex;gap:8px;justify-content:center;flex-wrap:wrap">
          <button type="button" class="btn-primary-full" style="max-width:220px" data-open-paywall="1">解鎖 Pro（7日免費試用）</button>
          <button type="button" class="mini-btn" data-open-code="00700" data-open-tab="financials">體驗 00700 示範</button>
        </div>
      </div>`;
  }

  function renderCompanyFinancialsTab(code) {
    if (!isProUnlocked() && !isFreeDemoStock(code)) {
      $("detail-financials-content").innerHTML = freeTabPaywallHtml(code, "五年 IFRS 三表與紅線核查");
      return;
    }
    const entry = state.financials?.companies?.[code];
    const hasStmt = Boolean(entry && entry.has_statements !== false && (entry.i?.length || entry.b?.length || entry.c?.length));
    if (!entry || !hasStmt) {
      const msg = entry?.is_reit
        ? "此標的屬房地產投資信託基金（REIT），其分派及會計結構（如物業公允值重估與可分派收入）異於一般工商企業標準三表，目前標準財報源未提供五年 IFRS 三表，亦不適用嚴格淨現金／FCF 紅線檢測。"
        : "此公司目前暫無標準五年三表結構化數據，建議點擊「官方披露」直接查閱 HKEXnews 官方年報原件。";
      $("detail-financials-content").innerHTML = `
        <div class="reit-neutral-card">
          <strong>${entry?.is_reit ? "REIT 特殊會計口徑說明（暫無標準三表）" : "暫無標準五年三表數據"}</strong>
          ${msg}
        </div>
        <div class="panel-footnote">數據狀態：不適用（無假綠燈紅線警示）</div>`;
      return;
    }

    const origCurr = entry.curr || "HKD";
    const origCurrLabel = entry.curr_label || (origCurr === "RMB" ? "人民幣 (RMB)" : origCurr === "HKD" ? "港元 (HKD)" : origCurr);
    const fx = state.financials?.fx_to_hkd?.[origCurr] ?? state.fxToHkd[origCurr] ?? 1;
    const isHkdMode = state.finUnitMode === "hkd";
    const mult = isHkdMode ? fx : 1;
    const unitHeader = isHkdMode ? "億港元" : origCurr === "RMB" || origCurr === "CNY" ? `億元・${origCurrLabel}` : `億${unitLabel(origCurr)}`;

    const finNotice = entry.is_financial
      ? `<div class="notice-banner">本司屬於「${escapeHtml(entry.org_type)}」金融機構，依 IFRS 專業慣例<strong>不適用非金融企業嚴格淨現金及嚴格 FCF 口徑</strong>。</div>`
      : "";

    const redLineSet = new Set(entry.red_lines || []);
    const auditChecks = [
      ["受限現金>30%", redLineSet.has("受限現金>30%"), "受限制存款佔總現金比例"],
      ["存貸雙高", redLineSet.has("存貸雙高"), "高現金(>20%資產)兼高負債(>40%權益)"],
      ["少數股東>30%", redLineSet.has("少數股東>30%"), "少數股東權益佔總權益比例"],
      ["負FCF回購", redLineSet.has("負FCF回購"), "最新年度嚴格 FCF < 0"],
      ["供股／合股／核數師", null, "需於 HKEXnews 原件逐項核實"],
      ["關聯應收>25%", null, "需查年報附註關聯方披露"],
    ].map(([label, hit, sub]) => {
      const cls = hit === true ? "flag-hit" : hit === false ? "flag-ok" : "";
      const st = hit === true ? "觸發警示" : hit === false ? "未觸發" : "待人工核實原件";
      return `<div class="audit-item ${cls}"><div class="audit-item-title">${escapeHtml(label)}</div><div class="audit-item-status">${st}・${escapeHtml(sub)}</div></div>`;
    }).join("");

    const incSpec = [
      ["rev", "營業收入", ""],
      ["gp", "毛利", ""],
      ["op", "經營溢利 (EBIT)", ""],
      ["fin_cost", "融資成本", "subnote"],
      ["pbt", "除稅前溢利", ""],
      ["tax", "所得稅", "subnote"],
      ["np", "股東應占溢利", "highlight"],
      ["eps", "基本每股盈利 (元)", "subnote", true],
    ];
    const bsSpec = [
      ["cash", "現金及短存（不含受限）", ""],
      ["restricted_cash", "受限制現金（另列）", "subnote"],
      ["liquid_inv", "流動金融投資", "subnote"],
      ["st_debt", "短期有息借款", ""],
      ["lt_debt", "長期有息借款", ""],
      ["lease_debt", "租賃負債", "subnote"],
      ["notes_debt", "應付票據（另列核對）", "subnote"],
      ["total_assets", "總資產", ""],
      ["total_liab", "總負債", ""],
      ["mi", "少數股東權益", "subnote"],
      ["equity", "歸母股東權益", ""],
      ["strict_net_cash", entry.is_financial ? "嚴格淨現金（不適用）" : "嚴格淨現金", "highlight"],
    ];
    const cfSpec = [
      ["cfo", "經營現金流 (CFO)", ""],
      ["capex", "資本開支 (Capex，正值)", ""],
      ["strict_fcf", entry.is_financial ? "嚴格 FCF（不適用）" : "嚴格 FCF (CFO−Capex)", "highlight"],
      ["cfi", "投資現金流 (CFI)", "subnote"],
      ["cff", "融資現金流 (CFF)", "subnote"],
      ["div_paid", "已付股息（正值）", "subnote"],
    ];

    $("detail-financials-content").innerHTML = `
      <div class="toolbar-row compact-bar">
        <span class="pill navy">${escapeHtml(entry.org_type || "一般企業")} · ${escapeHtml(origCurrLabel)}</span>
        <div class="chip-group">
          <button type="button" class="chip ${isHkdMode ? "active" : ""}" data-finunit="hkd">億港元 (HKD)</button>
          <button type="button" class="chip ${!isHkdMode ? "active" : ""}" data-finunit="orig">${escapeHtml(origCurrLabel)}</button>
        </div>
      </div>
      ${finNotice}
      <div class="chart-card">
        <div class="chart-header">
          <div class="chart-title">五年營收／歸母淨利${entry.is_financial ? "" : "／嚴格FCF"}（單位：億元，虛線為中期）</div>
          <div class="chart-legend">
            <span><span class="legend-dot" style="background:var(--navy)"></span>營收</span>
            <span><span class="legend-dot" style="background:var(--brass)"></span>淨利</span>
            ${entry.is_financial ? "" : `<span><span class="legend-dot" style="background:var(--pos)"></span>嚴格FCF</span>`}
          </div>
        </div>
        ${render5YSvgChart(entry, mult)}
      </div>
      ${buildStatementTable("損益表 (Income Statement)", entry.i, incSpec, mult, unitHeader)}
      ${buildStatementTable("資產負債表與嚴格淨現金 (Balance Sheet)", entry.b, bsSpec, mult, unitHeader)}
      ${buildStatementTable("現金流量表與嚴格 FCF (Cash Flow)", entry.c, cfSpec, mult, unitHeader)}
      <div class="sub-title-sm"><span>6 道財務紅線核查清單</span></div>
      <div class="audit-grid">${auditChecks}</div>
      <div class="panel-footnote">數據來源標記：${escapeHtml(state.financials?.provenance || "Tier-2 結構化財報數據（待核實港交所官方年報原件頁碼）")}</div>`;
  }

  function renderCompanyValuationTab(code) {
    if (!isProUnlocked() && !isFreeDemoStock(code)) {
      $("detail-valuation-content").innerHTML = freeTabPaywallHtml(code, "估值指標與熊／基／牛情景滑桿");
      return;
    }
    const entry = state.financials?.companies?.[code];
    const v = entry?.val || {};
    const liveQ = getEffectiveQuote(code);
    const isDelisted = Boolean(entry?.is_delisted);
    const livePrice = isDelisted ? null : (liveQ?.price ?? v.price_hkd ?? null);
    const ahMcap = isDelisted ? null : (getLiveAhMcapHkd(code) || v.ah_mcap_hkd || null);
    const hkMcap = isDelisted ? null : (liveQ?.hkMktCapYi ? toHkd(liveQ.hkMktCapYi * 1e8, liveQ.quoteCurrency) : (v.hk_mcap_hkd || null));
    const s = state.summaryByCode[code] || {};
    const ttmBb = s.amount_ttm_hkd || 0;
    const bbYield = ahMcap && ahMcap > 0 && ttmBb > 0 ? (ttmBb / ahMcap) * 100 : (v.buyback_yield_ttm ?? 0);
    const divTaxRate = v.div_tax_rate ?? entry?.div_tax_rate ?? 0;
    const divPre = liveQ?.divYield ?? v.div_yield_pretax ?? 0;
    const divAT = divPre * (1 - divTaxRate);
    const totalYieldAT = divAT + bbYield;

    const sc = v.scenarios || {};
    const defaultSc = {
      bearMult: sc.bear_mult ?? 10,
      baseMult: sc.base_mult ?? 12,
      bullMult: sc.bull_mult ?? 15,
      baseFactor: 1.0,
    };
    const hasSc = Boolean(sc.anchor_val_hkd && sc.issued_shares);

    const calcSc = () => {
      if (!hasSc) return null;
      const ncAdd = entry?.is_financial ? 0 : (sc.net_cash_hkd || 0);
      const { bearMult, baseMult, bullMult, baseFactor } = state.scenarioState;
      const bear = Math.max(0, (sc.anchor_val_hkd * (baseFactor * 0.8) * bearMult + ncAdd) / sc.issued_shares);
      const base = Math.max(0, (sc.anchor_val_hkd * baseFactor * baseMult + ncAdd) / sc.issued_shares);
      const bull = Math.max(0, (sc.anchor_val_hkd * (baseFactor * 1.2) * bullMult + ncAdd) / sc.issued_shares);
      return { bear, base, bull };
    };

    const res = calcSc();
    const ups = (tgt) => (livePrice && livePrice > 0 ? ((tgt - livePrice) / livePrice) * 100 : null);
    const pctPos = (tgt, minV, maxV) => Math.max(0, Math.min(100, ((tgt - minV) / Math.max(maxV - minV, 0.01)) * 100));

    let scHtml = `<div class="panel-footnote">${entry?.is_reit ? "REIT 建議採每基金單位可分派收入 (DPU) 及賬面資產淨值折讓估值，不適用標準倍數情景模型。" : "暫無足夠正數 FCF 或淨利基數以建立情景估值模型。"}</div>`;
    if (res) {
      const lo = Math.min(res.bear, livePrice || res.bear) * 0.92;
      const hi = Math.max(res.bull, livePrice || res.bull) * 1.08;
      const barLeft = pctPos(res.bear, lo, hi);
      const barRight = pctPos(res.bull, lo, hi);
      const markerX = livePrice ? pctPos(livePrice, lo, hi) : null;
      const fmtUps = (t) => {
        const u = ups(t);
        if (u == null) return "—";
        return `<span class="${u >= 0 ? "val-pos" : "val-neg"}">${fmtPctVal(u, 1, true)}</span>`;
      };
      scHtml = `
        <div class="scenario-cards" id="sc-cards">
          <div class="scenario-box">
            <div class="sc-label" id="sc-bear-lbl">悲觀 (${state.scenarioState.bearMult}x)</div>
            <div class="sc-price tabular" id="sc-bear-p">${fmtPrice(res.bear)} 港元</div>
            <div class="sc-upside tabular" id="sc-bear-u">${fmtUps(res.bear)}</div>
          </div>
          <div class="scenario-box base">
            <div class="sc-label" id="sc-base-lbl">基準 (${state.scenarioState.baseMult}x)</div>
            <div class="sc-price tabular" id="sc-base-p">${fmtPrice(res.base)} 港元</div>
            <div class="sc-upside tabular" id="sc-base-u">${fmtUps(res.base)}</div>
          </div>
          <div class="scenario-box">
            <div class="sc-label" id="sc-bull-lbl">樂觀 (${state.scenarioState.bullMult}x)</div>
            <div class="sc-price tabular" id="sc-bull-p">${fmtPrice(res.bull)} 港元</div>
            <div class="sc-upside tabular" id="sc-bull-u">${fmtUps(res.bull)}</div>
          </div>
        </div>
        <div class="range-bar-wrap" aria-hidden="true">
          <div class="range-bar-fill" id="sc-bar-fill" style="left:${barLeft}%;width:${Math.max(2, barRight - barLeft)}%"></div>
          ${markerX != null ? `<div class="range-marker" id="sc-bar-marker" style="left:${markerX}%"></div>` : ""}
        </div>
        <div class="panel-footnote tabular">基數：${escapeHtml(sc.anchor_metric || "—")} ${fmtShortHkd(sc.anchor_val_hkd)} · ${entry?.is_financial ? "金融機構不加回淨現金" : `加回嚴格淨現金 ${fmtShortHkd(sc.net_cash_hkd || 0)}`} · 總股本 ${fmtInt(sc.issued_shares)} 股</div>
        <div class="slider-row">
          <div class="slider-head"><span>悲觀倍數</span><span class="tabular" id="lbl-bear-m">${state.scenarioState.bearMult}x</span></div>
          <input type="range" min="3" max="30" step="0.5" value="${state.scenarioState.bearMult}" id="sld-bear-m" />
        </div>
        <div class="slider-row">
          <div class="slider-head"><span>基準倍數</span><span class="tabular" id="lbl-base-m">${state.scenarioState.baseMult}x</span></div>
          <input type="range" min="4" max="35" step="0.5" value="${state.scenarioState.baseMult}" id="sld-base-m" />
        </div>
        <div class="slider-row">
          <div class="slider-head"><span>樂觀倍數</span><span class="tabular" id="lbl-bull-m">${state.scenarioState.bullMult}x</span></div>
          <input type="range" min="5" max="45" step="0.5" value="${state.scenarioState.bullMult}" id="sld-bull-m" />
        </div>
        <div class="slider-row">
          <div class="slider-head"><span>基準盈利／FCF 壓力調整</span><span class="tabular" id="lbl-base-f">${fmtPctVal((state.scenarioState.baseFactor - 1) * 100, 0, true)}</span></div>
          <input type="range" min="0.7" max="1.3" step="0.05" value="${state.scenarioState.baseFactor}" id="sld-base-f" />
        </div>`;
    }

    $("detail-valuation-content").innerHTML = `
      <table class="kv-table">
        <tbody>
          <tr><td>A+H 實算總市值（估值分母）</td><td class="tabular">${isDelisted ? "已退市" : ahMcap ? fmtShortHkd(ahMcap) : "—"}</td></tr>
          <tr><td>H 股流通市值</td><td class="tabular">${isDelisted ? "已退市" : hkMcap ? fmtShortHkd(hkMcap) : "—"}</td></tr>
          <tr><td>企業價值 (EV)</td><td class="tabular">${v.ev_hkd ? fmtShortHkd(v.ev_hkd) : "—"}</td></tr>
          <tr><td>EV / EBIT</td><td class="tabular">${v.ev_ebit ? `${fmtNum(v.ev_ebit, 2)}x` : "—"}</td></tr>
          <tr><td>PE (TTM) / PB</td><td class="tabular">${liveQ?.peTtm || v.pe_ttm ? `${fmtNum(liveQ?.peTtm ?? v.pe_ttm, 2)}x` : "—"} / ${liveQ?.pb || v.pb ? `${fmtNum(liveQ?.pb ?? v.pb, 2)}x` : "—"}</td></tr>
          <tr><td>嚴格 FCF 收益率</td><td class="tabular">${entry?.is_financial ? "金融機構不適用" : entry?.is_reit ? "REIT 不適用" : v.fcf_yield_pct != null ? fmtPctVal(v.fcf_yield_pct, 2) + (v.is_extreme_fcf_outlier ? " ⚠" : "") : "—"}</td></tr>
          <tr><td>嚴格淨現金佔市值比例</td><td class="tabular">${entry?.is_financial ? "金融機構不適用" : entry?.is_reit ? "REIT 不適用" : v.net_cash_mcap_pct != null ? fmtPctVal(v.net_cash_mcap_pct, 2) : "—"}</td></tr>
          <tr><td>稅前股息率</td><td class="tabular">${fmtPctVal(divPre, 2)}${v.is_special_div_suspect ? "（疑含特別息）" : ""}</td></tr>
          <tr><td>香港／離岸預扣稅口徑</td><td>${escapeHtml(v.sec_type_zh || entry?.sec_type_zh || "非H股")}（${Math.round(divTaxRate * 100)}%，不扣 20% 港股通稅）</td></tr>
          <tr><td>稅後股息率</td><td class="tabular">${fmtPctVal(divAT, 2)}</td></tr>
          <tr><td>TTM 回購收益率</td><td class="tabular">${fmtPctVal(bbYield, 2)}</td></tr>
          <tr><td><strong>稅後綜合股東回報率</strong></td><td class="tabular val-pos"><strong>${fmtPctVal(totalYieldAT, 2)}</strong></td></tr>
        </tbody>
      </table>
      <div class="sub-title-sm">
        <span>互動熊／基／牛估值情景滑桿</span>
        ${res ? `<button type="button" class="mini-btn" id="btn-reset-sliders">重設預設倍數</button>` : ""}
      </div>
      <div class="chart-card">${scHtml}</div>`;

    if (res) {
      const updateScenarioDisplay = () => {
        $("lbl-bear-m").textContent = `${state.scenarioState.bearMult}x`;
        $("lbl-base-m").textContent = `${state.scenarioState.baseMult}x`;
        $("lbl-bull-m").textContent = `${state.scenarioState.bullMult}x`;
        $("lbl-base-f").textContent = fmtPctVal((state.scenarioState.baseFactor - 1) * 100, 0, true);
        const bearLbl = $("sc-bear-lbl"), baseLbl = $("sc-base-lbl"), bullLbl = $("sc-bull-lbl");
        if (bearLbl) bearLbl.textContent = `悲觀 (${state.scenarioState.bearMult}x)`;
        if (baseLbl) baseLbl.textContent = `基準 (${state.scenarioState.baseMult}x)`;
        if (bullLbl) bullLbl.textContent = `樂觀 (${state.scenarioState.bullMult}x)`;
        const nr = calcSc();
        if (!nr) return;
        $("sc-bear-p").textContent = `${fmtPrice(nr.bear)} 港元`;
        $("sc-base-p").textContent = `${fmtPrice(nr.base)} 港元`;
        $("sc-bull-p").textContent = `${fmtPrice(nr.bull)} 港元`;
        const setU = (uid, t) => {
          const u = ups(t);
          const node = $(uid);
          if (!node) return;
          node.textContent = u != null ? fmtPctVal(u, 1, true) : "—";
          node.className = `sc-upside tabular ${u != null ? (u >= 0 ? "val-pos" : "val-neg") : ""}`;
        };
        setU("sc-bear-u", nr.bear);
        setU("sc-base-u", nr.base);
        setU("sc-bull-u", nr.bull);
        const lo2 = Math.min(nr.bear, livePrice || nr.bear) * 0.92;
        const hi2 = Math.max(nr.bull, livePrice || nr.bull) * 1.08;
        const fill = $("sc-bar-fill");
        const mk = $("sc-bar-marker");
        if (fill) {
          const l = pctPos(nr.bear, lo2, hi2);
          const r = pctPos(nr.bull, lo2, hi2);
          fill.style.left = `${l}%`;
          fill.style.width = `${Math.max(2, r - l)}%`;
        }
        if (mk && livePrice) mk.style.left = `${pctPos(livePrice, lo2, hi2)}%`;
      };

      const bindSlider = (id, key) => {
        const el = $(id);
        if (!el) return;
        el.addEventListener("input", () => {
          state.scenarioState[key] = parseFloat(el.value);
          updateScenarioDisplay();
        });
      };
      bindSlider("sld-bear-m", "bearMult");
      bindSlider("sld-base-m", "baseMult");
      bindSlider("sld-bull-m", "bullMult");
      bindSlider("sld-base-f", "baseFactor");

      $("btn-reset-sliders")?.addEventListener("click", () => {
        state.scenarioState = { ...defaultSc };
        $("sld-bear-m").value = defaultSc.bearMult;
        $("sld-base-m").value = defaultSc.baseMult;
        $("sld-bull-m").value = defaultSc.bullMult;
        $("sld-base-f").value = defaultSc.baseFactor;
        updateScenarioDisplay();
        showToast("已重設為預設估值倍數");
      });
    }
  }

  function renderCompanyFilingsTab(code) {
    const info = getStockName(code);
    const s = state.summaryByCode[code] || {};
    const latestPub = state.datesMeta?.latest || state.dates[0] || "";
    const latestPubCompact = latestPub.replace(/-/g, "");
    const hasRecentXlsx = state.dailyReport && !state.dailyIsHistorical && state.dailyReport.records?.some((r) => r.code === code);
    const symNum = parseInt(code, 10);
    const hkexQuoteUrl = `https://www.hkex.com.hk/Market-Data/Securities-Prices/Equities/Equities-Quote?sym=${encodeURIComponent(symNum)}&sc_lang=zh-HK`;
    const hkexLatestXls = latestPubCompact
      ? `https://www.hkexnews.hk/reports/sharerepur/SRRPT${encodeURIComponent(latestPubCompact)}.xls`
      : `https://www1.hkexnews.hk/search/titlesearch.xhtml?lang=zh`;
    const hkexTitleSearch = `https://www1.hkexnews.hk/search/titlesearch.xhtml?lang=zh`;
    const aastocksUrl = `https://www.aastocks.com/tc/stocks/quote/quickquote.aspx?symbol=${encodeURIComponent(code)}`;

    $("detail-filings-content").innerHTML = `
      <a class="filing-link-card" href="${hkexQuoteUrl}" target="_blank" rel="noopener noreferrer">
        <div>
          <div class="filing-link-title">港交所官網股份報價頁（${escapeHtml(code)}）</div>
          <div class="filing-link-sub">直連 HKEX 官方市場數據與發行股本資料</div>
        </div>
        <span aria-hidden="true">↗</span>
      </a>
      <a class="filing-link-card" href="${hkexLatestXls}" target="_blank" rel="noopener noreferrer">
        <div>
          <div class="filing-link-title">下載最新官方原始回購報表（SRRPT ${escapeHtml(latestPub)}）</div>
          <div class="filing-link-sub">港交所一級原始 Excel (.xls) 直連下載</div>
        </div>
        <span aria-hidden="true">↓</span>
      </a>
      <a class="filing-link-card" href="${hkexTitleSearch}" target="_blank" rel="noopener noreferrer">
        <div>
          <div class="filing-link-title">HKEXnews 披露易公告檢索</div>
          <div class="filing-link-sub">輸入股號 ${escapeHtml(code)} 查閱年報、中報及翌日披露報表</div>
        </div>
        <span aria-hidden="true">↗</span>
      </a>
      <button type="button" class="btn-primary-full" id="btn-copy-open-hkex">一鍵複製股號 ${escapeHtml(code)} 並開啟披露易搜尋</button>
      <a class="filing-link-card" href="${aastocksUrl}" target="_blank" rel="noopener noreferrer">
        <div>
          <div class="filing-link-title">AASTOCKS 即時報價與派息紀錄</div>
          <div class="filing-link-sub">二級行情交叉核對（股份代號 ${escapeHtml(code)}）</div>
        </div>
        <span aria-hidden="true">↗</span>
      </a>
      ${hasRecentXlsx && latestPub ? `
      <a class="filing-link-card" href="./data/xlsx/${encodeURIComponent(latestPub)}.xlsx" download>
        <div>
          <div class="filing-link-title">下載核對版中文 Excel（${escapeHtml(latestPub)}）</div>
          <div class="filing-link-sub">含全部排序分頁與原幣精度格式</div>
        </div>
        <span aria-hidden="true">↓</span>
      </a>` : ""}
      <button type="button" class="btn-secondary-full" id="btn-copy-summary">複製研究摘要（不含任何金錢符號）</button>
      <p class="disclaimer-note">提示：凡涉及股權變動、回購註銷及財務原數之正式研究結論，必須開啟 HKEXnews 官方公告原件核實頁碼。</p>`;

    $("btn-copy-open-hkex")?.addEventListener("click", async () => {
      try {
        await navigator.clipboard.writeText(code);
        showToast(`已複製股號 ${code}，請貼上至披露易搜尋欄`);
      } catch (_) {
        showToast(`即將開啟披露易（股號 ${code}）`);
      }
      window.open(hkexTitleSearch, "_blank", "noopener,noreferrer");
    });

    $("btn-copy-summary")?.addEventListener("click", async () => {
      const f = state.financials?.companies?.[code]?.val || {};
      const vwapStr = s.market_scope === "A_ONLY"
        ? `A股均價 ${s.a_vwap_rmb ? "RMB " + fmtPrice(s.a_vwap_rmb) : "—"}`
        : s.hk_vwap_2026_hkd
        ? `2026港股均價 HKD ${fmtPrice(s.hk_vwap_2026_hkd)}`
        : `歷年港股均價 ${s.hk_vwap_all_hkd ? "HKD " + fmtPrice(s.hk_vwap_all_hkd) : "—"}`;
      const txt = `${code} ${info.zh}｜2024至今累計回購 ${fmtShortHkd(s.amount_all_hkd)}（${s.days_all ?? "—"}日，註銷率${s.cancel_ratio != null ? (s.cancel_ratio * 100).toFixed(1) : "—"}%）｜${vwapStr}｜PE(TTM) ${f.pe_ttm ?? "—"} / PB ${f.pb ?? "—"} / 稅後綜合股東回報 ${f.total_yield_aftertax != null ? f.total_yield_aftertax.toFixed(2) + "%" : "—"}`;
      try {
        await navigator.clipboard.writeText(txt);
        showToast("已複製公司摘要");
      } catch (_) {
        showToast("未能存取剪貼簿");
      }
    });
  }

  // ==================== QA DIALOG & SYNC CENTER ====================
  function openQaDialog() {
    const r = state.dailyReport;
    const rows = [];
    if (r) {
      rows.push(
        ["報告模式", state.dailyIsHistorical ? "歷史庫還原（2024至今）" : "官方每日報告"],
        ["登載日 / 交易日", `${r.publish_date} / ${r.target_trading_date}`],
        ["當日回購紀錄", `${r.target_count} 筆（唯一股號 ${r.target_unique_codes} 隻）`],
        ["繁中名稱缺口", `${r.qa?.missing_zh_names ?? 0} 筆`],
        ["VWAP 例外數", `${r.qa?.vwap_exception_count ?? 0} 筆`],
        ["註銷＋庫存核對失敗", `${r.qa?.cancel_treasury_failed ?? 0} 筆`],
        ["SHA256", r.sha256 ? `${r.sha256.slice(0, 20)}…` : "歷史分片索引"],
      );
    }
    const outliers = state.qaOutliers?.outliers || state.qaOutliers || [];
    let outlierHtml = "";
    if (Array.isArray(outliers) && outliers.length) {
      const items = outliers.slice(0, 15).map((o) =>
        `<tr><td class="tabular">${escapeHtml(o.trading_date)} ${escapeHtml(o.code)}</td><td class="tabular">${escapeHtml(o.name_zh || "")}（原始 ${fmtInt(o.raw_amount)}）</td></tr>`
      ).join("");
      outlierHtml = `<div class="sub-title-sm"><span>港交所官方 XLS 異常輸入偵測（${outliers.length} 筆）</span></div><table class="kv-table"><tbody>${items}</tbody></table>`;
    }

    $("qa-content").innerHTML = `
      <table class="kv-table">
        <tbody>
          ${rows.map(([k, v]) => `<tr><td>${escapeHtml(k)}</td><td class="tabular">${escapeHtml(v)}</td></tr>`).join("")}
          <tr><td>全庫覆蓋範圍</td><td class="tabular">${escapeHtml(state.historyIndex?.min_trading_date || "2024-01-02")} 至 ${escapeHtml(state.historyIndex?.max_trading_date || "—")}</td></tr>
          <tr><td>全庫總筆數 / 公司數</td><td class="tabular">${fmtInt(state.historyIndex?.total_records)} 筆 / ${fmtInt(state.historyIndex?.total_companies)} 間</td></tr>
          <tr><td>即時報價與匯率來源</td><td>騰訊港股即時行情 + ${escapeHtml(state.fxSource)}</td></tr>
          <tr><td>五年三表口徑</td><td>Tier-2 結構化財報（待核實港交所年報原件頁碼）</td></tr>
        </tbody>
      </table>
      ${outlierHtml}
      ${r?.source_url ? `<a class="filing-link-card" href="${escapeHtml(r.source_url)}" target="_blank" rel="noopener noreferrer"><div><div class="filing-link-title">開啟港交所當日原始 XLS 連結</div><div class="filing-link-sub">${escapeHtml(r.xls_filename || "SRRPT")}</div></div><span>↗</span></a>` : ""}`;
    $("qa-dialog").showModal();
  }

  function renderSyncCenter() {
    const idx = state.historyIndex;
    const fx = state.fxToHkd;
    const tbl = $("sync-status-table");
    if (!tbl) return;
    const cov = state.financials?.coverage;
    tbl.innerHTML = `<tbody>
      <tr><td>回購庫存覆蓋日期</td><td class="tabular">${escapeHtml(idx?.min_trading_date || "2024-01-02")} 至 ${escapeHtml(idx?.max_trading_date || "—")}</td></tr>
      <tr><td>累計回購紀錄總數</td><td class="tabular">${fmtInt(idx?.total_records)} 筆（${fmtInt(idx?.total_trading_dates)} 個交易日）</td></tr>
      <tr><td>唯一回購公司數</td><td class="tabular">${fmtInt(idx?.total_companies)} 間</td></tr>
      <tr><td>五年 IFRS 三表覆蓋</td><td class="tabular">${cov ? `${cov.with_statements}/${cov.total_codes} 間（${cov.stmt_pct}%）` : "按需載入"}</td></tr>
      <tr><td>FX 折算港元匯率</td><td class="tabular">RMB ${Number(fx.RMB || 1).toFixed(4)} · USD ${Number(fx.USD || 7.8).toFixed(4)}</td></tr>
      <tr><td>最近同步時間 (HKT)</td><td class="tabular">${escapeHtml(idx?.updated_at_hkt || state.datesMeta?.updated_at_hkt || "—")}</td></tr>
      <tr><td>異常輸入審計檔</td><td class="tabular">${state.qaOutliers ? `已偵測 ${Array.isArray(state.qaOutliers) ? state.qaOutliers.length : (state.qaOutliers.outliers?.length ?? 0)} 筆` : "無額外例外檔"}</td></tr>
    </tbody>`;
    syncProUi();
    syncThemeSettingsUi();
  }

  function syncProUi() {
    const unlocked = isProUnlocked();
    $("chk-pro-preview").checked = unlocked;
    const pill = $("pro-status-pill");
    pill.textContent = unlocked ? "試用預覽中" : "免費版模式";
    pill.classList.toggle("free", !unlocked);
    const hTag = $("header-pro-tag");
    hTag.textContent = unlocked ? "Pro" : "Free";
    hTag.classList.toggle("free-mode", !unlocked);
  }

  // ==================== NAVIGATION ====================
  function navigateTo(pageKey) {
    state.page = pageKey;
    document.querySelectorAll(".page-view").forEach((sec) => {
      sec.hidden = sec.dataset.pageView !== pageKey;
    });
    document.querySelectorAll("#main-nav .nav-item").forEach((btn) => {
      if (btn.dataset.page === pageKey) btn.setAttribute("aria-current", "page");
      else btn.removeAttribute("aria-current");
    });
    window.scrollTo({ top: 0, behavior: "instant" });

    if (pageKey === "changes") {
      if (!state.chgData) loadChangesComparison();
    } else if (pageKey === "screener") {
      renderScreenerPage();
      // Gently warm live quotes for top 100 companies if not yet loaded
      const topCodes = (state.companiesSummary?.companies || []).slice(0, 100).map((c) => c.code);
      if (topCodes.some((c) => !state.quotes[c])) fetchLiveQuotesForCodes(topCodes, true);
    } else if (pageKey === "financials") {
      renderFinancialsPage();
    } else if (pageKey === "pro") {
      renderSyncCenter();
    }
  }

  // ==================== EVENT WIRING ====================
  function wireEvents() {
    // Bottom/Top Navigation
    $("main-nav").addEventListener("click", (e) => {
      const btn = e.target.closest("[data-page]");
      if (!btn) return;
      navigateTo(btn.dataset.page);
    });

    // Global delegated clicks for watchlist stars, Paywall, and Company Deep-Dive
    document.body.addEventListener("click", (e) => {
      const watchBtn = e.target.closest("[data-watch-code]");
      if (watchBtn) {
        e.stopPropagation();
        toggleWatchlist(watchBtn.dataset.watchCode);
        return;
      }
      const pay = e.target.closest("[data-open-paywall]");
      if (pay) {
        $("paywall-dialog").showModal();
        return;
      }
      const card = e.target.closest("[data-open-code]");
      if (card) {
        openCompanyDialog(card.dataset.openCode, card.dataset.openTab || "timeline");
        return;
      }
    });
    document.body.addEventListener("keydown", (e) => {
      if (e.key !== "Enter" && e.key !== " ") return;
      if (e.target.closest("[data-watch-code]")) return;
      const card = e.target.closest('[role="button"][data-open-code]');
      if (card && e.target === card) {
        e.preventDefault();
        openCompanyDialog(card.dataset.openCode, card.dataset.openTab || "timeline");
      }
    });

    // Header actions
    $("btn-theme").addEventListener("click", toggleTwoStateTheme);
    $("btn-qa").addEventListener("click", openQaDialog);
    $("daily-qa-card").addEventListener("click", openQaDialog);
    $("detail-watch-btn")?.addEventListener("click", () => {
      if (state.activeCode) toggleWatchlist(state.activeCode);
    });
    $("btn-refresh").addEventListener("click", async () => {
      showToast("正在同步最新回購與即時報價…");
      await loadCoreMetadata();
      await loadDailyByDate(null, false);
    });

    // Native Dialogs setup (with Safari light-dismiss fallback)
    setupDialog($("company-dialog"), $("detail-close"));
    setupDialog($("qa-dialog"), $("qa-close"));
    setupDialog($("paywall-dialog"), $("paywall-close"));

    // Tab 1 controls
    $("daily-date-pills").addEventListener("click", (e) => {
      const p = e.target.closest(".date-pill");
      if (p) loadDailyByDate(p.dataset.date, false);
    });
    $("daily-custom-date").addEventListener("change", () => {
      const v = $("daily-custom-date").value;
      if (!v) return;
      if (!isProUnlocked() && !isAllowedFreeDate(v, !state.dates.includes(v))) {
        $("daily-custom-date").value = state.dailyReport?.target_trading_date || state.dailyDate || "";
        $("paywall-dialog").showModal();
        showToast("免費版開放最新 3 個登載日，升級 Pro 解鎖全歷史查詢");
        return;
      }
      loadDailyByDate(v, !state.dates.includes(v));
    });
    $("daily-prev-btn").addEventListener("click", () => stepDailyDate(-1));
    $("daily-next-btn").addEventListener("click", () => stepDailyDate(1));
    $("btn-quote-refresh").addEventListener("click", () => {
      const codes = (state.dailyReport?.records || []).map((r) => r.code);
      fetchLiveQuotesForCodes(codes, false);
    });
    $("chk-auto-quote").addEventListener("change", () => {
      state.autoQuote = $("chk-auto-quote").checked;
      showToast(state.autoQuote ? "已開啟 60 秒自動刷新報價" : "已暫停自動刷新");
    });
    $("daily-sort-tabs").addEventListener("click", (e) => {
      const t = e.target.closest('[role="tab"]');
      if (!t) return;
      $("daily-sort-tabs").querySelectorAll('[role="tab"]').forEach((x) => {
        x.ariaSelected = String(x === t);
      });
      state.dailySort = t.dataset.sort;
      if (t.dataset.sort === "raw") {
        state.dailyViewMode = "table";
      }
      renderDailyList();
    });
    $("daily-view-mode")?.addEventListener("click", (e) => {
      const b = e.target.closest("button[data-view]");
      if (!b) return;
      state.dailyViewMode = b.dataset.view;
      renderDailyList();
    });
    $("daily-currency-chips").addEventListener("click", (e) => {
      const c = e.target.closest(".chip");
      if (!c) return;
      state.dailyCurr = c.dataset.curr;
      $("daily-currency-chips").querySelectorAll(".chip").forEach((x) => x.classList.toggle("active", x === c));
      renderDailyList();
    });
    $("daily-search").addEventListener("input", () => {
      state.dailyQuery = $("daily-search").value;
      $("daily-search-clear").classList.toggle("visible", state.dailyQuery.length > 0);
      renderDailyList();
    });
    $("daily-search-clear").addEventListener("click", () => {
      $("daily-search").value = "";
      state.dailyQuery = "";
      $("daily-search-clear").classList.remove("visible");
      renderDailyList();
    });
    $("btn-export-daily").addEventListener("click", exportDailyFile);

    // Tab 2: Changes controls
    $("chg-target-date").addEventListener("change", () => {
      if (!isProUnlocked()) {
        const latestDt = state.dailyChanges?.dates?.[0];
        if (latestDt) $("chg-target-date").value = latestDt;
        $("paywall-dialog").showModal();
        showToast("自訂異動目標日屬 Pro 專屬功能");
        return;
      }
      state.chgTargetDate = $("chg-target-date").value;
      const all = state.historyIndex?.all_trading_dates || [];
      const idx = all.indexOf(state.chgTargetDate);
      if (idx > 0) {
        state.chgBaseDate = all[Math.max(0, idx - state.chgGap)];
        $("chg-base-date").value = state.chgBaseDate;
      }
      loadChangesComparison();
    });
    $("chg-base-date").addEventListener("change", () => {
      if (!isProUnlocked()) {
        const latestDt = state.dailyChanges?.dates?.[0];
        const prev = latestDt ? state.dailyChanges?.by_date?.[latestDt]?.prev_trading_date : null;
        if (prev) $("chg-base-date").value = prev;
        $("paywall-dialog").showModal();
        showToast("自訂對比基準日屬 Pro 專屬功能");
        return;
      }
      state.chgBaseDate = $("chg-base-date").value;
      $("chg-gap-presets").querySelectorAll(".chip").forEach((x) => x.classList.remove("active"));
      loadChangesComparison();
    });
    $("chg-gap-presets").addEventListener("click", (e) => {
      const c = e.target.closest(".chip");
      if (!c) return;
      const gap = parseInt(c.dataset.gap, 10) || 1;
      if (!isProUnlocked() && gap !== 1) {
        $("paywall-dialog").showModal();
        showToast("跨日異動對比（5/20/60 日）屬 Pro 專屬功能");
        return;
      }
      state.chgGap = gap;
      $("chg-gap-presets").querySelectorAll(".chip").forEach((x) => x.classList.toggle("active", x === c));
      const all = state.historyIndex?.all_trading_dates || [];
      const idx = all.indexOf(state.chgTargetDate);
      if (idx > 0) {
        state.chgBaseDate = all[Math.max(0, idx - state.chgGap)];
        $("chg-base-date").value = state.chgBaseDate;
      }
      loadChangesComparison();
    });
    $("chg-buckets").addEventListener("click", (e) => {
      const b = e.target.closest(".bucket-btn");
      if (!b) return;
      state.chgBucket = b.dataset.bucket;
      $("chg-buckets").querySelectorAll(".bucket-btn").forEach((x) => { x.ariaSelected = String(x === b); });
      renderChangesList();
    });
    $("chg-watch-only")?.addEventListener("click", () => {
      state.chgWatchOnly = !state.chgWatchOnly;
      $("chg-watch-only").classList.toggle("active", state.chgWatchOnly);
      renderChangesList();
    });
    $("chg-search").addEventListener("input", () => {
      state.chgQuery = $("chg-search").value;
      $("chg-search-clear").classList.toggle("visible", state.chgQuery.length > 0);
      renderChangesList();
    });
    $("chg-search-clear").addEventListener("click", () => {
      $("chg-search").value = "";
      state.chgQuery = "";
      $("chg-search-clear").classList.remove("visible");
      renderChangesList();
    });
    $("chg-export-csv").addEventListener("click", async () => {
      if (!isProUnlocked()) { $("paywall-dialog").showModal(); return; }
      const rows = getFilteredChangesRows();
      await exportCsvFile(
        `HKEX異動_${state.chgTargetDate}_${state.chgBucket}.csv`,
        ["分類", "股號", "公司名稱", "英文名稱", "幣種", "金額_HKD", "股數", "累計比例%", "附註"],
        rows.map((r) => [
          state.chgBucket, r.code, r.name_zh, r.company_en, r.curr || "HKD",
          Math.round(r.amount_hkd ?? r.prev_amount_hkd ?? r.last_amount_hkd ?? 0),
          r.shares ?? r.prev_shares ?? "",
          (r.cum_pct ?? r.latest_cum_pct) != null ? ((r.cum_pct ?? r.latest_cum_pct) * 100).toFixed(4) : "",
          r.reason_tag || (r.streak ? `連購${r.streak}日` : "")
        ])
      );
    });

    // Tab 3: Screener controls
    $("scr-search").addEventListener("input", () => {
      state.scrQuery = $("scr-search").value;
      $("scr-search-clear").classList.toggle("visible", state.scrQuery.length > 0);
      renderScreenerPage();
    });
    $("scr-search-clear").addEventListener("click", () => {
      $("scr-search").value = "";
      state.scrQuery = "";
      $("scr-search-clear").classList.remove("visible");
      renderScreenerPage();
    });
    $("scr-windows").addEventListener("click", async (e) => {
      const c = e.target.closest(".chip");
      if (!c) return;
      if (c.dataset.win === "custom" && !isProUnlocked()) {
        $("paywall-dialog").showModal();
        showToast("自訂區間篩選屬 Pro 專屬功能");
        return;
      }
      state.scrWindow = c.dataset.win;
      $("scr-windows").querySelectorAll(".chip").forEach((x) => x.classList.toggle("active", x === c));
      $("scr-custom-range").hidden = state.scrWindow !== "custom";
      if (state.scrWindow === "custom") {
        $("scr-list").innerHTML = `<div class="status-box">正在讀取自訂區間歷史分片…</div>`;
        state.scrCustomRows = await computeCustomWindowSummary($("scr-start-date").value, $("scr-end-date").value || "2099-12-31");
      }
      renderScreenerPage();
    });
    const runCustomRange = async () => {
      if (state.scrWindow !== "custom") return;
      state.scrCustomRows = await computeCustomWindowSummary($("scr-start-date").value, $("scr-end-date").value || "2099-12-31");
      renderScreenerPage();
    };
    $("scr-start-date").addEventListener("change", runCustomRange);
    $("scr-end-date").addEventListener("change", runCustomRange);

    $("scr-quick-flags")?.addEventListener("click", (e) => {
      const wBtn = e.target.closest("#scr-watch-only");
      if (wBtn) {
        state.scrWatchOnly = !state.scrWatchOnly;
        renderScreenerPage();
        return;
      }
      const mBtn = e.target.closest("[data-scr-mcap]");
      if (mBtn) {
        state.scrMinMcapYi = Number(mBtn.dataset.scrMcap) || 0;
        renderScreenerPage();
      }
    });

    $("scr-presets").addEventListener("click", (e) => {
      const p = e.target.closest(".preset-chip");
      if (!p) return;
      if (!isProUnlocked()) {
        $("paywall-dialog").showModal();
        showToast("大師預設策略屬 Pro 專屬功能");
        return;
      }
      const key = p.dataset.preset;
      state.scrPreset = state.scrPreset === key ? null : key;
      $("scr-presets").querySelectorAll(".preset-chip").forEach((x) => x.classList.toggle("active", x.dataset.preset === state.scrPreset));
      if (state.scrPreset === "discount_vwap") state.scrSort = "vwap_discount";
      else if (state.scrPreset === "high_total_yield") state.scrSort = "total_yield";
      else if (state.scrPreset === "net_cash_fcf") state.scrSort = "fcf_yield";
      else if (state.scrPreset === "near_10pct_cap") state.scrSort = "cum_pct";
      else state.scrSort = "amount";
      $("scr-sort-quick").value = state.scrSort;
      renderScreenerPage();
    });

    $("scr-adv-details")?.addEventListener("toggle", () => {
      const det = $("scr-adv-details");
      if (det && det.open && !isProUnlocked()) {
        det.open = false;
        $("paywall-dialog").showModal();
        showToast("進階財務篩選條件屬 Pro 專屬功能");
      }
    });

    ["scr-min-amt", "scr-min-days", "scr-min-byield", "scr-max-pe", "scr-max-pb", "scr-only-cancel", "scr-only-fcf", "scr-no-redline"].forEach((id) => {
      $(id).addEventListener("input", renderScreenerPage);
      $(id).addEventListener("change", renderScreenerPage);
    });
    const syncScrSort = (val) => {
      state.scrSort = val;
      $("scr-sort-quick").value = val;
      renderScreenerPage();
    };
    $("scr-sort-quick").addEventListener("change", (e) => syncScrSort(e.target.value));
    $("scr-reset-btn").addEventListener("click", () => {
      state.scrPreset = null;
      state.scrQuery = "";
      state.scrWatchOnly = false;
      state.scrMinMcapYi = 0;
      $("scr-search").value = "";
      $("scr-search-clear").classList.remove("visible");
      ["scr-min-amt", "scr-min-days", "scr-min-byield", "scr-max-pe", "scr-max-pb"].forEach((id) => { $(id).value = ""; });
      ["scr-only-cancel", "scr-only-fcf", "scr-no-redline"].forEach((id) => { $(id).checked = false; });
      $("scr-presets").querySelectorAll(".preset-chip").forEach((x) => x.classList.remove("active"));
      syncScrSort("amount");
    });
    $("scr-export-csv").addEventListener("click", async () => {
      if (!isProUnlocked()) { $("paywall-dialog").showModal(); return; }
      const list = state.scrLastFiltered;
      await exportCsvFile(
        `HKEX回購篩選_${state.scrWindow}_${new Date().toISOString().slice(0, 10)}.csv`,
        ["股號", "公司名稱", "英文名稱", "市場範圍", "期內回購額_HKD", "回購天數", "港股均價_HKD", "現價_HKD", "較均價折溢%", "擬註銷比例%", "累計比例%", "PE_TTM", "PB", "嚴格FCF收益率%", "TTM回購率%", "稅後股息率%", "稅後總回報%", "財務紅線"],
        list.map((r) => [
          r.code, r.name_zh, r.company_en, r.marketScope, Math.round(r.amount_win || 0), r.days_win,
          r.vwap_ref ? r.vwap_ref.toFixed(3) : "", r.priceHkd ? r.priceHkd.toFixed(3) : "",
          r.vwapDiffPct != null ? r.vwapDiffPct.toFixed(2) : "", (r.cancel_ratio * 100).toFixed(1),
          r.latest_cum_pct != null ? (r.latest_cum_pct * 100).toFixed(4) : "",
          r.pe ?? "", r.pb ?? "", r.fcfYield ?? "", r.buybackYield.toFixed(2), r.divAfterTax.toFixed(2), r.totalYield.toFixed(2),
          r.redLines.join("|")
        ])
      );
    });

    // Tab 4: Financials controls
    $("fin-search").addEventListener("input", () => {
      state.finQuery = $("fin-search").value;
      $("fin-search-clear").classList.toggle("visible", state.finQuery.length > 0);
      renderFinancialsPage();
    });
    $("fin-search-clear").addEventListener("click", () => {
      $("fin-search").value = "";
      state.finQuery = "";
      $("fin-search-clear").classList.remove("visible");
      renderFinancialsPage();
    });
    $("fin-org-chips").addEventListener("click", (e) => {
      const c = e.target.closest(".chip");
      if (!c) return;
      state.finOrg = c.dataset.org;
      $("fin-org-chips").querySelectorAll(".chip").forEach((x) => x.classList.toggle("active", x === c));
      renderFinancialsPage();
    });
    $("fin-mcap-chips")?.addEventListener("click", (e) => {
      const wBtn = e.target.closest("#fin-watch-only");
      if (wBtn) {
        state.finWatchOnly = !state.finWatchOnly;
        renderFinancialsPage();
        return;
      }
      const mBtn = e.target.closest("[data-mcap]");
      if (mBtn) {
        state.finMinMcapYi = Number(mBtn.dataset.mcap) || 0;
        renderFinancialsPage();
      }
    });
    $("fin-only-clean").addEventListener("change", () => {
      state.finOnlyClean = $("fin-only-clean").checked;
      renderFinancialsPage();
    });
    $("fin-only-netcash").addEventListener("change", () => {
      state.finOnlyNetCash = $("fin-only-netcash").checked;
      renderFinancialsPage();
    });
    $("fin-sort-chips").addEventListener("click", (e) => {
      const c = e.target.closest(".chip");
      if (!c) return;
      state.finSort = c.dataset.sort;
      $("fin-sort-chips").querySelectorAll(".chip").forEach((x) => x.classList.toggle("active", x === c));
      renderFinancialsPage();
    });

    const refreshAfterProToggle = () => {
      syncProUi();
      renderDatePills();
      if (!isProUnlocked() && !isAllowedFreeDate(state.dailyDate, state.dailyIsHistorical) && state.dates[0]) {
        loadDailyByDate(state.dates[0], false);
      } else {
        renderDailyList();
      }
      if (state.chgData) loadChangesComparison();
      if (state.page === "screener") {
        if (!isProUnlocked() && state.scrWindow === "custom") {
          state.scrWindow = "2026";
          $("scr-custom-range").hidden = true;
        }
        if (!isProUnlocked() && state.scrPreset) {
          state.scrPreset = null;
          $("scr-presets").querySelectorAll(".preset-chip").forEach((x) => x.classList.remove("active"));
        }
        renderScreenerPage();
      }
      if (state.page === "financials") renderFinancialsPage();
      if ($("company-dialog").open && state.activeCode) renderCompanyDialogContent();
    };

    // Tab 5: Pro & Settings controls
    $("chk-pro-preview").addEventListener("change", () => {
      state.proPreview = $("chk-pro-preview").checked;
      try { localStorage.setItem(PRO_STORAGE_KEY, state.proPreview ? "1" : "0"); } catch (_) {}
      refreshAfterProToggle();
      showToast(state.proPreview ? "已啟用 Pro 試用預覽模式" : "已切換至免費版體驗模式");
    });
    $("btn-activate-trial").addEventListener("click", () => {
      state.proPreview = true;
      try { localStorage.setItem(PRO_STORAGE_KEY, "1"); } catch (_) {}
      $("paywall-dialog").close();
      refreshAfterProToggle();
      showToast("已啟用 7 日免費試用／研究員預覽");
    });
    $("btn-goto-pro-tab").addEventListener("click", () => {
      $("paywall-dialog").close();
      navigateTo("pro");
    });
    $("settings-theme-group").addEventListener("click", (e) => {
      const b = e.target.closest("[data-theme-pref]");
      if (!b) return;
      setSchemePreference(b.dataset.themePref);
    });
    $("btn-clear-cache").addEventListener("click", async () => {
      showToast("正在清除快取並重新同步…");
      try {
        if ("caches" in window) {
          const keys = await caches.keys();
          await Promise.all(keys.map((k) => caches.delete(k)));
        }
        if (navigator.serviceWorker?.controller) {
          navigator.serviceWorker.controller.postMessage({ type: "CLEAR_CACHE" });
        }
      } catch (_) {}
      window.location.reload();
    });

    // Company Deep-Dive sub-tabs & inner interactions
    $("detail-tabs").addEventListener("click", (e) => {
      const t = e.target.closest('[role="tab"]');
      if (!t) return;
      selectDetailTab(t.dataset.ctab);
    });
    $("detail-tabs").addEventListener("keydown", (e) => {
      if (e.key !== "ArrowLeft" && e.key !== "ArrowRight") return;
      const tabs = [...$("detail-tabs").querySelectorAll('[role="tab"]')];
      const curIdx = tabs.findIndex((t) => t.ariaSelected === "true");
      if (curIdx === -1) return;
      const nextIdx = (curIdx + (e.key === "ArrowRight" ? 1 : -1) + tabs.length) % tabs.length;
      tabs[nextIdx].focus();
      selectDetailTab(tabs[nextIdx].dataset.ctab);
    });
    ["cpanel-timeline", "cpanel-financials", "cpanel-valuation", "cpanel-filings"].forEach((pid) => {
      $(pid)?.addEventListener("beforematch", () => {
        selectDetailTab(pid.replace("cpanel-", ""));
      });
    });

    $("detail-body").addEventListener("click", (e) => {
      const trBtn = e.target.closest("[data-trange]");
      if (trBtn) {
        state.timelineRange = trBtn.dataset.trange;
        renderCompanyTimelineTab(state.activeCode);
        return;
      }
      const fuBtn = e.target.closest("[data-finunit]");
      if (fuBtn) {
        state.finUnitMode = fuBtn.dataset.finunit;
        renderCompanyFinancialsTab(state.activeCode);
      }
    });

    window.addEventListener("resize", () => {
      if ($("company-dialog").open && state.activeDetailTab === "timeline") {
        renderCompanyTimelineChart();
      }
    });
  }

  // ==================== INIT ====================
  async function init() {
    loadWatchlist();
    syncProUi();
    syncThemeSettingsUi();
    wireEvents();

    if ("serviceWorker" in navigator) {
      navigator.serviceWorker.register("./sw.js").catch(() => {});
    }

    await loadCoreMetadata();
    await loadDailyByDate(null, false);

    // Pre-warm financials in background after initial paint
    setTimeout(() => { ensureFinancialsLoaded(); }, 800);

    // Auto-refresh live quotes every 60s when visible
    setInterval(() => {
      if (state.autoQuote && document.visibilityState === "visible" && state.dailyReport?.records?.length) {
        fetchLiveQuotesForCodes(state.dailyReport.records.map((r) => r.code), true);
      }
    }, 60000);
  }

  init();
})();
