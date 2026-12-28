# 港股回購監察 Pro（HKEX 主板 2024 至今全量庫・五年三表 IFRS・iPhone App & PWA）

**線上即開版（iPhone / iPad / 桌面免安裝）**：https://gemcodex.github.io/hkex-buyback-monitor/

**股票研究模型總控台**：https://gemcodex.github.io/stock-research-models/

專為香港投資者打造的港交所主板股份回購監察與基本面估值平台，涵蓋 **2024 年 1 月 2 日至今**全部官方回購紀錄（現已收錄 **42,488 筆**、**614 間公司**、**738 個港股交易日**、**611 間五年三表財報（99.5%）**），提供任意交易日新加入／暫停回購異動對比、自選觀察雷達、全市場回購脈搏、五年三表 IFRS 財務與估值模型、即時股價與 A+H 總市值計算，以及月費 **18 港元** 原生 SwiftUI iPhone App（StoreKit 2）與每日自動更新資料庫。

---

## 一、核心功能（v2.1 市場痛點升級版）

**1、2024-01-01 至今全量官方回購資料庫、自選雷達與全市場脈搏**
由 GitHub Actions 於每個香港工作日（08:35、10:05、12:40、18:30 HKT）自動執行 `scripts/sync_static_data.py`，從港交所官方伺服器抓取 `SRRPTYYYYMMDD.xls` 並同步增量更新年度分片（`history_2024.json`、`history_2025.json`、`history_2026.json` 及動態支援 2027+ 年份）、公司匯總庫與最近 30 個交易日 3 分頁標準中文 Excel（`.xlsx`，附 AutoFilter 篩選排序）。v2.1 新增 **自選股觀察雷達**（`★` 收藏跨分頁同步）、**2024–2026 全市場回購脈搏**（36 個月走勢圖與 Top 12 回購王）、多幣種全折合港元總額 KPI（涵蓋 HKD／RMB／GBP／USD／EUR／MYR），以及卡片／表格雙檢視切換。

**2、交易日異動對比引擎（新加入 vs 暫停回購）**
支援對比最新交易日與上一交易日，或任選 2024 年至今任意兩個交易日，自動將公司拆分為五大互不重疊狀態：**新加入回購**（60 日首購／2024 以來首購／新授權週期）、**休整後重啟**（停手 5 至 59 日重啟）、**持續及加碼**（附連續回購天數及按日金額增減 %）、**較對比日停手**（短暫停 1 至 4 日），以及**正式暫停回購**（活躍回購股連續停手達 5 日以上）。自選雙日 A vs B 時自動切換動態標籤並嚴格區分 A 股／港股 VWAP 原幣口徑。

**3、全能回購篩選器、授權進度條與香港異體繁簡搜尋**
支援股號、英文及香港異體繁簡中文（如 `滙豐`/`匯豐`、`恒生`/`恆生`）即時搜尋，提供時間窗切換（近 5 日／近 20 日／近 60 日／2026 至今／2025 全年／2024 全年／2024 至今全量）、四大機構預設策略（僅採計純港股回購且剔除拆合股斷層之均價折讓、稅後總股東回報 >= 8%、嚴格淨現金 + 正嚴格 FCF、逼近 10% 授權上限進度條）、自選與市值門檻（預設 >= 20 億港元）及一鍵匯出篩選結果 CSV。

**4、五年三表 IFRS 財務數據、紅線體檢、REIT 中性口徑與估值**
整合近 5 個完整年度（FY2021–FY2025）及最新 2026 中期／三季報之損益表、資產負債表與現金流量表（611／614 間覆蓋），統一以 **億港元** 預設顯示並可切換至財報原幣口徑，嚴格拆解**嚴格淨現金**（剔除受限制現金並扣減有息負債及租賃負債）、**嚴格自由現金流**（`CFO − 現金 Capex`）、4 項財務紅線警示、A+H 實算總市值、香港／離岸稅後股息率（非 H 股 0%，H 股及紅籌股 10% 預扣稅，不扣 20% 港股通稅）加 TTM 回購率、互動式三情景估值滑桿（附一鍵重設），以及 REIT（如 00823／00435／01426）中性提示卡與 3 個已驗證港交所官方連結。

**5、月費 18 港元原生 SwiftUI iPhone App（StoreKit 2）**
位於 `ios/HKEXBuybackApp/`，採用 iOS 17+ 原生 SwiftUI 與 `Charts` 框架，內建 StoreKit 2 訂閱管理（`hk.gemcodex.buyback.pro.monthly` 每月 18 港元含 7 日免費試用、`hk.gemcodex.buyback.pro.yearly` 每年 180 港元）、`HKEXBuybackPro.storekit` 本地測試配置、離線快取同步，以及純 Swift 港交所 `.xls` 解析與 3 分頁 `.xlsx` 匯出引擎。

---

## 二、本地運行與 QA 驗收

**1、執行全量 QA 測試**
```bash
pip install -r pwa/backend/requirements.txt
python3 pwa/tests/test_parity.py
python3 pwa/tests/test_pro_features.py
```

**2、啟動本地 FastAPI 後端與 PWA**
```bash
cd pwa/backend
uvicorn app:app --host 0.0.0.0 --port 8787
```

**3、Xcode 打開原生 iPhone App**
以 Xcode 15 或以上開啟 `ios/HKEXBuybackApp.xcodeproj`，於 Scheme 選擇 `HKEXBuybackPro.storekit` 即可在 Simulator 直接測試每月 18 港元訂閱流程。

---

## 三、官方與結構化資料來源

1、港交所每日主板股份購回報告：`https://www3.hkexnews.hk/reports/sharerepur/documents/SRRPTYYYYMMDD.xls`
2、港交所披露易活躍證券繁體中文名單：`https://www1.hkexnews.hk/ncms/script/eds/activestock_sehk_c.json`
3、港交所繁體中文證券名單（後備）：`https://www.hkex.com.hk/chi/services/trading/securities/securitieslists/ListOfSecurities_c.xlsx`
4、即時報價與匯率接口：騰訊港股行情接口（`qt.gtimg.cn`）及 Open ER-API（`open.er-api.com`）
5、五年三表結構化數據（Tier-2 財務數據，待核實港交所官方年報原件頁碼）：東方財富港股 F10 數據中心接口
