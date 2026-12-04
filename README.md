# 港股回購監察（HKEX 主板中文 iPhone App & PWA · 即時股價與市值升級版）

- **線上即開版（iPhone / iPad / 桌面免安裝）**：<https://gemcodex.github.io/hkex-buyback-monitor/>
- **油企研究模型總控台**：<https://gemcodex.github.io/oil-research/>
- **即時股價與市值更新**：自動連線即時行情接口，逐隻顯示回購股份之**即時股價、即日升跌 %、即時總市值／港股流通市值、當日回購佔即時總市值比例（bps / %）**，並支援「按佔市值比」排序與每 60 秒自動刷新。

專為香港投資者打造的中文 iPhone 應用程式與 PWA，自動連線港交所（HKEXnews）官方伺服器，找出每日主板股份購回報告（`SRRPTYYYYMMDD.xls`），對照港交所官方繁體中文證券名單進行翻譯、QA 核對，並一鍵匯出與現有每日監察完全一致的 **6 分頁中文 Excel（`.xlsx`）**。

---

## 一、匯出中文 Excel 標準格式（與現有監察 100% 一致）

1. **檔名格式**：`HKEX_股份回購分析_登載日_YYYY-MM-DD_交易日_YYYY-MM-DD.xlsx`
2. **六個標準工作表**：
   - `完整回購資料`：目標交易日紀錄（保留官方順序，凍結 `D6`，A:M 共 13 欄）
   - `按累計比例排序`：按「累計回購佔授權決議日已發行股本比例」由高至低排序（空白置後按股號升序）
   - `按原幣回購金額排序`：先按幣種分組（HKD 優先，再 RMB，其餘原幣在後），組內按原幣回購總代價由高至低排序
   - `官方原始欄位`：完整保留港交所 `.xls` 全部原始列（含補報紀錄、附註及免責聲明）
   - `欄位翻譯對照`：A 至 M 13 欄與官方欄位口徑對照表
   - `來源與說明`：官方來源 URL、檔案大小、SHA256、日期分布、分幣種回購總額及完整 QA 核對（繁中名稱缺口、最高價 ≥ 最低價、VWAP 範圍例外、註銷＋庫存核對、百分比異常）
3. **數字與版面規範（按 2026-11-29 最新標準）**：
   - **回購總代價原幣（D 欄）**：整數千位分隔 `#,##0`（底層保留完整小數精度）
   - **最高價／最低價（F、G 欄）**：固定顯示兩位小數 `#,##0.00`（底層保留完整精度）
   - **累計回購比例（A 欄）**：百分比四位小數 `0.0000%`
   - **五位文字股號（B 欄）**：固定五位文字格式 `@`

---

## 二、方案一：iPhone 私人密碼鎖 PWA 版（免 Mac、免 Xcode，Safari「加入主畫面」即用）

目錄：`pwa/`

### 1. 一鍵免費部署到 Vercel（3 分鐘完成、Keep GitHub Private）
1. 確保本儲存庫 `gemcodex/hkex-buyback-monitor` 保持 **Private**。
2. 以 GitHub 帳號登入免費的 [Vercel](https://vercel.com)，點選 **Add New Project** 並匯入此 Private 儲存庫。
3. **Root Directory** 選擇 `pwa`。
4. 在 **Environment Variables** 新增：
   - `ACCESS_PASSWORD`：`你自己設定的私人解鎖密碼`（必填；未設定前網頁與 `/api/*` 會自動鎖定並回傳 503）。
   - `MODELS_APP_URL`：*(選填)* 你部署好的私人 `stock-research-models` Vercel 網址，用於頁首「模型庫 ↗」一鍵跳轉。
5. 點選 **Deploy**。完成後在 **iPhone Safari** 開啟產生的 `https://你的專案.vercel.app` 網址並輸入密碼解鎖（記住此裝置 1 年，可用 Face ID／密碼儲存）。
6. 點擊底部中間的 **「分享」圖示** → 選擇 **「加入主畫面」** → 點按「新增」。
7. 桌面即會出現全螢幕「港股回購」App 圖示，可透過 iOS 原生分享選單將中文 `.xlsx` 直接儲存至「檔案」、AirDrop 或以 Excel／Numbers 開啟；點擊頁首 **「鎖定」** 即可即時登出。

### 2. 本機測試啟動
```bash
cd pwa/backend
pip install -r requirements.txt
uvicorn app:app --host 0.0.0.0 --port 8787
```
開啟 `http://localhost:8787` 即可操作；執行核對測試：
```bash
python3 pwa/tests/test_parity.py
```

---

## 三、方案二：原生 SwiftUI iPhone App（Xcode 專案，零後端直連港交所）

目錄：`ios/HKEXBuybackApp.xcodeproj`

### 核心技術特點
- **完全免後端伺服器**：iPhone 直接連線港交所 `www3.hkexnews.hk` 下載 `SRRPTYYYYMMDD.xls` 及 `www1.hkexnews.hk` 下載繁體中文證券名單 `activestock_sehk_c.json`。
- **零第三方套件依賴**：
  - `OLE2Reader.swift`＋`BIFF8XLSParser.swift`：純 Swift 解析港交所官方二進制 `.xls` 檔案。
  - `BuybackAnalyzer.swift`：內建完整繁中映射、雙排序與 QA 核對。
  - `XLSXExporter.swift`：純 Swift 產生標準 OOXML 6 分頁 `.xlsx` 並喚起 iOS 原生 `UIActivityViewController` 分享。

### 安裝至 iPhone 步驟
1. 在 Mac 上以 **Xcode 15 或以上** 雙擊開啟 `ios/HKEXBuybackApp.xcodeproj`。
2. 點選左側專案根節點 → **Signing & Capabilities** → 在 **Team** 選取你的 Apple ID（免費個人帳號亦可安裝自用），並可將 Bundle Identifier 改為專屬名稱（例如 `hk.yourname.HKEXBuybackMonitor`）。
3. 連接 iPhone（或選取 iPhone Simulator），按 **`Cmd + R`** 即可編譯並安裝到你的 iPhone。

---

## 四、官方資料來源

- 港交所每日主板股份購回報告：`https://www3.hkexnews.hk/reports/sharerepur/documents/SRRPTYYYYMMDD.xls`
- 港交所披露易活躍證券繁體中文名單：`https://www1.hkexnews.hk/ncms/script/eds/activestock_sehk_c.json`
- 港交所繁體中文證券名單（後備）：`https://www.hkex.com.hk/chi/services/trading/securities/securitieslists/ListOfSecurities_c.xlsx`
