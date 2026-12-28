import SwiftUI

enum ProSearchNormalizer {
    private static let map: [Character: Character] = [
        "腾": "騰", "讯": "訊", "汇": "匯", "滙": "匯", "丰": "豐", "团": "團",
        "宁": "寧", "远": "遠", "矿": "礦", "业": "業", "药": "藥", "葯": "藥",
        "银": "銀", "产": "產", "东": "東", "动": "動", "华": "華", "国": "國",
        "际": "際", "电": "電", "车": "車", "联": "聯", "创": "創", "医": "醫",
        "软": "軟", "网": "網", "广": "廣", "兴": "興", "龙": "龍", "达": "達",
        "优": "優", "恒": "恆", "恆": "恆", "证": "證", "险": "險", "储": "儲",
        "邮": "郵", "铁": "鐵", "设": "設", "运": "運", "输": "輸", "贸": "貿",
        "资": "資", "钢": "鋼", "铜": "銅", "铝": "鋁", "气": "氣", "纸": "紙",
        "卫": "衛", "衞": "衛", "线": "線", "綫": "線", "启": "啟", "啓": "啟",
        "里": "裏", "裡": "裏", "台": "臺", "檯": "臺", "群": "群", "羣": "群",
        "峰": "峰", "峯": "峰", "着": "著", "迹": "跡", "蹟": "跡", "制": "製",
        "务": "務", "疗": "療", "风": "風", "发": "發", "杰": "傑", "伟": "偉",
        "顺": "順", "阳": "陽", "岛": "島", "湾": "灣", "蓝": "藍", "绿": "綠",
        "红": "紅", "黄": "黃", "宝": "寶", "凤": "鳳", "鹏": "鵬", "飞": "飛",
        "马": "馬", "迈": "邁", "凯": "凱", "诺": "諾", "赛": "賽", "亚": "亞",
        "欧": "歐", "爱": "愛", "诚": "誠", "泽": "澤", "润": "潤", "济": "濟",
        "丽": "麗", "荣": "榮", "满": "滿", "领": "領", "稳": "穩", "众": "眾",
        "财": "財", "经": "經", "营": "營", "维": "維", "护": "護", "构": "構",
        "筑": "築", "桥": "橋", "视": "視", "频": "頻", "声": "聲", "学": "學",
        "实": "實", "验": "驗", "计": "計", "农": "農", "场": "場", "厂": "廠",
        "关": "關", "门": "門", "园": "園", "书": "書", "录": "錄", "传": "傳",
        "记": "記", "语": "語", "云": "雲", "长": "長", "旧": "舊", "内": "內",
        "后": "後", "间": "間", "断": "斷", "结": "結", "归": "歸", "属": "屬",
        "税": "稅", "债": "債", "权": "權", "现": "現", "贷": "貸", "还": "還",
        "买": "買", "卖": "賣", "购": "購", "单": "單", "货": "貨", "价": "價",
        "数": "數", "总": "總", "并": "併", "独": "獨", "协": "協", "竞": "競",
        "胜": "勝", "强": "強", "开": "開", "对": "對", "净": "淨", "变": "變",
        "决": "決", "执": "執", "继": "繼", "续": "續", "终": "終", "准": "準",
        "报": "報", "处": "處", "注": "註", "议": "議", "监": "監", "办": "辦",
        "标": "標", "亿": "億", "万": "萬", "两": "兩", "个": "個", "体": "體",
        "无": "無", "极": "極", "为": "為", "这": "這", "双": "雙", "陆": "陸",
        "煤": "煤", "综": "綜", "尔": "爾", "康": "康", "携": "攜", "哔": "嗶"
    ]

    static func normalize(_ input: String) -> String {
        let low = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !low.isEmpty else { return "" }
        var out = ""
        out.reserveCapacity(low.count)
        for ch in low {
            out.append(map[ch] ?? ch)
        }
        return out
    }

    static func matches(query: String, code: String, nameZh: String, companyEn: String = "") -> Bool {
        let qNorm = normalize(query)
        guard !qNorm.isEmpty else { return true }
        if qNorm.allSatisfy({ $0.isNumber }) {
            if qNorm.count >= 5 { return code == qNorm }
            let strippedQ = qNorm.drop(while: { $0 == "0" })
            let strippedCode = code.drop(while: { $0 == "0" })
            if qNorm.hasPrefix("0") {
                return code.contains(qNorm) || (!strippedQ.isEmpty && strippedCode == strippedQ)
            }
            if !strippedQ.isEmpty && strippedCode == strippedQ { return true }
            return qNorm.count >= 2 && code.contains(qNorm)
        }
        if normalize(nameZh).contains(qNorm) { return true }
        if companyEn.lowercased().contains(qNorm) { return true }
        return false
    }
}

enum ProFormat {
    static func currencyCodePrefix(_ currency: String) -> String {
        let c = currency.uppercased()
        if c == "CNY" || c == "RMB" { return "RMB " }
        return "\(c) "
    }

    static func priceWithCode(_ value: Double?, currency: String) -> String {
        guard let value, value.isFinite else { return "—" }
        return "\(currencyCodePrefix(currency))\(BuybackFormatter.formatPrice(value))"
    }

    static func moneyYi(fromMillions value: Double?, unitSuffix: String = "億") -> String {
        guard let value, value.isFinite else { return "—" }
        let yi = value / 100.0
        let absYi = abs(yi)
        if absYi >= 1000 {
            let nf = NumberFormatter()
            nf.numberStyle = .decimal
            nf.maximumFractionDigits = 0
            nf.locale = Locale(identifier: "en_US_POSIX")
            return "\(nf.string(from: NSNumber(value: yi)) ?? String(format: "%.0f", yi)) \(unitSuffix)"
        } else if absYi >= 100 {
            return String(format: "%.1f %@", yi, unitSuffix)
        } else {
            return String(format: "%.2f %@", yi, unitSuffix)
        }
    }

    static func moneyMillions(_ value: Double?, currency: String) -> String {
        guard let value, value.isFinite else { return "—" }
        let unit = BuybackFormatter.currencyUnitZh(currency)
        let absVal = abs(value)
        let sign = value < 0 ? "-" : ""
        if absVal >= 100_000 {
            return String(format: "%@%.2f 千億%@", sign, absVal / 100_000.0, unit)
        } else if absVal >= 100 {
            return String(format: "%@%.1f 億%@", sign, absVal / 100.0, unit)
        } else {
            return String(format: "%@%.1f 百萬%@", sign, absVal, unit)
        }
    }

    static func moneyHKD(_ value: Double?) -> String {
        guard let value, value.isFinite else { return "—" }
        let absVal = abs(value)
        let sign = value < 0 ? "-" : ""
        if absVal >= 100_000_000 {
            return String(format: "%@%.2f 億港元", sign, absVal / 100_000_000.0)
        } else if absVal >= 10_000 {
            return String(format: "%@%.1f 萬港元", sign, absVal / 10_000.0)
        } else {
            return "\(sign)\(BuybackFormatter.formatInt(Int(absVal.rounded()))) 港元"
        }
    }

    static func priceHKD(_ value: Double?) -> String {
        guard let value, value.isFinite else { return "—" }
        return "\(BuybackFormatter.formatPrice(value)) 港元"
    }

    static func quotePrice(_ value: Double?, currency: String) -> String {
        guard let value, value.isFinite else { return "—" }
        let c = currency.uppercased()
        let prefix = (c == "CNY" || c == "RMB") ? "CNY " : "HKD "
        return "\(prefix)\(BuybackFormatter.formatPrice(value))"
    }

    static func pct(_ value: Double?, decimals: Int = 2, showSign: Bool = false) -> String {
        guard let value, value.isFinite else { return "—" }
        let sign = (showSign && value > 0) ? "+" : ""
        return "\(sign)\(String(format: "%.\(decimals)f%%", value))"
    }

    static func multiple(_ value: Double?) -> String {
        guard let value, value.isFinite, value > 0 else { return "—" }
        return String(format: "%.1fx", value)
    }

    static func ratioPct(_ ratio: Double?, decimals: Int = 2) -> String {
        guard let ratio, ratio.isFinite else { return "—" }
        return String(format: "%.\(decimals)f%%", ratio * 100.0)
    }

    static func hkexQuoteURL(code: String) -> URL {
        let sym = Int(code.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
        return URL(string: "https://www.hkex.com.hk/Market-Data/Securities-Prices/Equities/Equities-Quote?sym=\(sym)&sc_lang=zh-HK")!
    }

    static func hkexLatestSrrptURL(publishDate: String?) -> URL {
        let compact = (publishDate ?? "").replacingOccurrences(of: "-", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        if compact.count == 8, let url = URL(string: "https://www.hkexnews.hk/reports/sharerepur/SRRPT\(compact).xls") {
            return url
        }
        return URL(string: "https://www1.hkexnews.hk/search/titlesearch.xhtml?lang=zh")!
    }

    static func hkexSearchURL(code: String = "") -> URL {
        _ = code
        return URL(string: "https://www1.hkexnews.hk/search/titlesearch.xhtml?lang=zh")!
    }
}

struct MandateGaugeBar: View {
    let cumPct: Double?

    var body: some View {
        if let raw = cumPct, raw.isFinite, raw > 0 {
            let pct = raw * 100.0
            let frac = min(1.0, pct / 10.0)
            let barColor: Color = pct > 10.0 ? .red : (pct >= 8.5 ? .orange : Color("AccentColor"))
            let text = pct > 10.0 ? String(format: "%.2f%% (逾10%%)", pct) : String(format: "%.2f%% / 10%%", pct)
            HStack(spacing: 8) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color(.tertiarySystemGroupedBackground))
                        Capsule()
                            .fill(barColor)
                            .frame(width: max(4, geo.size.width * frac))
                    }
                }
                .frame(height: 6)
                Text(text)
                    .font(.caption2.weight(.bold).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .fixedSize()
            }
        }
    }
}

struct MarketScopeBadge: View {
    let marketScope: String
    var hasPriceBreak: Bool = false
    var isDelisted: Bool = false

    var body: some View {
        HStack(spacing: 4) {
            if marketScope == "A_ONLY" {
                TagPill(text: "僅A股回購", color: .orange)
            }
            if hasPriceBreak {
                TagPill(text: "疑似拆合股／除權斷層", color: .orange)
            }
            if isDelisted {
                TagPill(text: "已退市", color: .secondary)
            }
        }
    }
}

struct ProLockedBanner: View {
    let title: String
    let subtitle: String
    let onUpgrade: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "crown.fill")
                    .font(.headline)
                    .foregroundColor(.orange)
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.primary)
            }
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
            Button(action: onUpgrade) {
                Label("升級 Pro・每月 18 港元（7 日免費試用）", systemImage: "lock.open.fill")
                    .font(.caption.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(14)
        .background(Color.orange.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.orange.opacity(0.32), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct RedLineChip: View {
    let label: String

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 9))
            Text(label)
                .font(.caption2.weight(.semibold))
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(Color.red.opacity(0.12))
        .foregroundColor(.red)
        .clipShape(Capsule())
    }
}

struct TagPill: View {
    let text: String
    var color: Color = .secondary
    var filled: Bool = false

    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(filled ? color : color.opacity(0.14))
            .foregroundColor(filled ? .white : color)
            .clipShape(Capsule())
    }
}

struct CompactKVRow: View {
    let label: String
    let value: String
    var valueColor: Color = .primary

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer(minLength: 8)
            Text(value)
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundColor(valueColor)
                .multilineTextAlignment(.trailing)
        }
    }
}

struct DisclaimerFooterCard: View {
    var compact: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("數據來源及口徑聲明")
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)
            Text(compact
                 ? "回購明細源自港交所官方主板日報；5 年財務報表為 Tier-2 結構化財報，待核實港交所年報原件頁碼。股息稅率採香港直接持有口徑（港股 0%、H股及紅籌 10%），僅供研究參考。"
                 : "每日與歷史股份回購交易數據均採自港交所官方主板披露報表（SRRPT）。五年損益表、資產負債表及現金流量表屬 Tier-2 結構化財報，待核實港交所年報原件頁碼。所有金額均以港元或原幣文字單位標示，稅後股東回報按香港直接持有口徑計算（非 H 股 0%，H 股及紅籌股 10%）。本應用程式不構成任何投資建議。")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
