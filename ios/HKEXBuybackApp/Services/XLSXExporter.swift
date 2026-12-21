import Foundation

/// Pure Swift OOXML (.xlsx) generator producing the 3-sheet HKEX Chinese buyback workbook with AutoFilter sorting.
/// Zero external dependencies; opens natively in Microsoft Excel, Apple Numbers, and Google Sheets.
enum XLSXExporter {
    private static let analysisHeaders = [
        "累計回購佔授權決議日已發行股本比例",
        "五位文字股號",
        "官方核實繁體中文公司名稱",
        "回購總代價原幣",
        "回購股數",
        "最高價",
        "最低價",
        "幣種",
        "方式",
        "擬註銷",
        "庫存股",
        "授權下累計回購股數",
        "證券類別",
    ]

    private static let analysisColWidths: [Double] = [
        18, 12, 24, 16, 16, 11, 11, 9, 14, 16, 16, 16, 12
    ]

    // Cell style indices matching stylesXML() below:
    // 0: Default
    // 1: Title (Arial 14 bold #1F1F1F)
    // 2: Subtitle (Arial 10 #666666)
    // 3: Header Navy Centered Wrap (Arial 10 bold #FFFFFF, fill #1F4E78)
    // 4: Percent 0.0000% right + thin gray top/bottom
    // 5: Text @ center + thin gray top/bottom
    // 6: Text General left + thin gray top/bottom
    // 7: Integer #,##0 right + thin gray top/bottom
    // 8: Price #,##0.00 right + thin gray top/bottom
    // 9: Text General center + thin gray top/bottom

    static func export(report: BuybackReportResult) -> Data {
        let sheet1 = buildAnalysisSheetXML(
            title: "HKEX主板股份回購｜完整回購資料",
            report: report,
            records: report.targetRecords
        )
        let sheet2 = buildAnalysisSheetXML(
            title: "HKEX主板股份回購｜按累計回購比例排序",
            report: report,
            records: report.sortedByPct
        )
        let sheet3 = buildAnalysisSheetXML(
            title: "HKEX主板股份回購｜按原幣回購金額排序",
            report: report,
            records: report.sortedByAmount
        )

        let entries: [(String, Data)] = [
            ("[Content_Types].xml", Data(contentTypesXML().utf8)),
            ("_rels/.rels", Data(rootRelsXML().utf8)),
            ("xl/workbook.xml", Data(workbookXML().utf8)),
            ("xl/_rels/workbook.xml.rels", Data(workbookRelsXML().utf8)),
            ("xl/styles.xml", Data(stylesXML().utf8)),
            ("xl/worksheets/sheet1.xml", Data(sheet1.utf8)),
            ("xl/worksheets/sheet2.xml", Data(sheet2.utf8)),
            ("xl/worksheets/sheet3.xml", Data(sheet3.utf8)),
        ]
        return SimpleZipWriter.archive(entries: entries)
    }

    static func exportToTemporaryFile(report: BuybackReportResult) throws -> URL {
        let data = export(report: report)
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("HKEXBuybackExports", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent(report.xlsxFilename)
        try data.write(to: url, options: .atomic)
        return url
    }

    // MARK: - Worksheet XML Builders

    private static func buildAnalysisSheetXML(
        title: String,
        report: BuybackReportResult,
        records: [BuybackRecord]
    ) -> String {
        var xml = """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
        <sheetViews>
          <sheetView showGridLines="0" workbookViewId="0">
            <pane xSplit="3" ySplit="5" topLeftCell="D6" activePane="bottomRight" state="frozen"/>
          </sheetView>
        </sheetViews>
        <cols>
        """
        for (i, w) in analysisColWidths.enumerated() {
            xml += "<col min=\"\(i + 1)\" max=\"\(i + 1)\" width=\"\(w)\" customWidth=\"1\"/>"
        }
        xml += "</cols><sheetData>"

        // Row 2: Title
        xml += "<row r=\"2\">\(strCell("A2", title, style: 1))</row>"
        // Row 3: Subtitle
        let subtitle = "登載日：\(report.publishDate)\u{3000}目標交易日：\(report.targetTradingDate)\u{3000}紀錄：\(records.count)筆"
        xml += "<row r=\"3\">\(strCell("A3", subtitle, style: 2))</row>"

        // Row 5: Header
        xml += "<row r=\"5\" ht=\"44\" customHeight=\"1\">"
        for (i, h) in analysisHeaders.enumerated() {
            xml += strCell("\(colLetter(i + 1))5", h, style: 3)
        }
        xml += "</row>"

        // Row 6+: Data rows
        for (offset, rec) in records.enumerated() {
            let r = 6 + offset
            xml += "<row r=\"\(r)\">"
            if let pct = rec.cumulativePct {
                xml += numCell("A\(r)", pct, style: 4)
            } else {
                xml += emptyCell("A\(r)", style: 4)
            }
            xml += strCell("B\(r)", rec.code, style: 5)
            xml += strCell("C\(r)", rec.nameZh, style: 6)
            if let agg = rec.aggregatePrice {
                xml += numCell("D\(r)", agg, style: 7)
            } else {
                xml += emptyCell("D\(r)", style: 7)
            }
            if let sh = rec.shares {
                xml += numCell("E\(r)", Double(sh), style: 7)
            } else {
                xml += emptyCell("E\(r)", style: 7)
            }
            if let hi = rec.highPrice {
                xml += numCell("F\(r)", hi, style: 8)
            } else {
                xml += emptyCell("F\(r)", style: 8)
            }
            if let lo = rec.lowPrice {
                xml += numCell("G\(r)", lo, style: 8)
            } else {
                xml += emptyCell("G\(r)", style: 8)
            }
            xml += strCell("H\(r)", rec.currency, style: 9)
            xml += strCell("I\(r)", rec.method, style: 9)
            if let c = rec.forCancellation {
                xml += numCell("J\(r)", Double(c), style: 7)
            } else {
                xml += emptyCell("J\(r)", style: 7)
            }
            if let t = rec.forTreasury {
                xml += numCell("K\(r)", Double(t), style: 7)
            } else {
                xml += emptyCell("K\(r)", style: 7)
            }
            if let cumInt = rec.cumulativeSharesInt {
                xml += numCell("L\(r)", Double(cumInt), style: 7)
            } else if let cumTxt = rec.cumulativeSharesText {
                xml += strCell("L\(r)", cumTxt, style: 9)
            } else {
                xml += emptyCell("L\(r)", style: 7)
            }
            xml += strCell("M\(r)", rec.secType, style: 9)
            xml += "</row>"
        }

        let lastRow = max(5, 5 + records.count)
        let lastCol = colLetter(analysisHeaders.count)
        xml += "</sheetData><autoFilter ref=\"A5:\(lastCol)\(lastRow)\"/></worksheet>"
        return xml
    }

    // MARK: - OOXML Boilerplate

    private static func contentTypesXML() -> String {
        """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
          <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
          <Default Extension="xml" ContentType="application/xml"/>
          <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
          <Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
          <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
          <Override PartName="/xl/worksheets/sheet2.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
          <Override PartName="/xl/worksheets/sheet3.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
        </Types>
        """
    }

    private static func rootRelsXML() -> String {
        """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
          <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
        </Relationships>
        """
    }

    private static func workbookXML() -> String {
        """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
          <sheets>
            <sheet name="完整回購資料" sheetId="1" r:id="rId1"/>
            <sheet name="按累計比例排序" sheetId="2" r:id="rId2"/>
            <sheet name="按原幣回購金額排序" sheetId="3" r:id="rId3"/>
          </sheets>
        </workbook>
        """
    }

    private static func workbookRelsXML() -> String {
        """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
          <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
          <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet2.xml"/>
          <Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet3.xml"/>
          <Relationship Id="rId4" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
        </Relationships>
        """
    }

    private static func stylesXML() -> String {
        """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
          <numFmts count="3">
            <numFmt numFmtId="164" formatCode="0.0000%"/>
            <numFmt numFmtId="165" formatCode="#,##0"/>
            <numFmt numFmtId="166" formatCode="#,##0.00"/>
          </numFmts>
          <fonts count="6">
            <font><sz val="10"/><color rgb="FF1F1F1F"/><name val="Arial"/></font>
            <font><b/><sz val="14"/><color rgb="FF1F1F1F"/><name val="Arial"/></font>
            <font><sz val="10"/><color rgb="FF666666"/><name val="Arial"/></font>
            <font><b/><sz val="10"/><color rgb="FFFFFFFF"/><name val="Arial"/></font>
            <font><b/><sz val="9"/><color rgb="FFFFFFFF"/><name val="Arial"/></font>
            <font><sz val="9"/><color rgb="FF1F1F1F"/><name val="Arial"/></font>
          </fonts>
          <fills count="3">
            <fill><patternFill patternType="none"/></fill>
            <fill><patternFill patternType="gray125"/></fill>
            <fill><patternFill patternType="solid"><fgColor rgb="FF1F4E78"/><bgColor rgb="FF1F4E78"/></patternFill></fill>
          </fills>
          <borders count="3">
            <border><left/><right/><top/><bottom/><diagonal/></border>
            <border>
              <left/><right/>
              <top style="thin"><color rgb="FFD9D9D9"/></top>
              <bottom style="thin"><color rgb="FFD9D9D9"/></bottom>
              <diagonal/>
            </border>
            <border>
              <left/><right/>
              <top style="thin"><color rgb="FF1F4E78"/></top>
              <bottom style="thin"><color rgb="FF1F4E78"/></bottom>
              <diagonal/>
            </border>
          </borders>
          <cellStyleXfs count="1">
            <xf numFmtId="0" fontId="0" fillId="0" borderId="0"/>
          </cellStyleXfs>
          <cellXfs count="15">
            <xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>
            <xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/>
            <xf numFmtId="0" fontId="2" fillId="0" borderId="0" xfId="0" applyFont="1"/>
            <xf numFmtId="0" fontId="3" fillId="2" borderId="2" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center" wrapText="1"/></xf>
            <xf numFmtId="164" fontId="0" fillId="0" borderId="1" xfId="0" applyNumberFormat="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="right" vertical="center"/></xf>
            <xf numFmtId="49" fontId="0" fillId="0" borderId="1" xfId="0" applyNumberFormat="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
            <xf numFmtId="0" fontId="0" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1"><alignment vertical="center"/></xf>
            <xf numFmtId="165" fontId="0" fillId="0" borderId="1" xfId="0" applyNumberFormat="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="right" vertical="center"/></xf>
            <xf numFmtId="166" fontId="0" fillId="0" borderId="1" xfId="0" applyNumberFormat="1" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="right" vertical="center"/></xf>
            <xf numFmtId="0" fontId="0" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1"><alignment horizontal="center" vertical="center"/></xf>
            <xf numFmtId="0" fontId="4" fillId="2" borderId="0" xfId="0" applyFont="1" applyFill="1" applyAlignment="1"><alignment horizontal="center" vertical="center" wrapText="1"/></xf>
            <xf numFmtId="0" fontId="5" fillId="0" borderId="0" xfId="0" applyFont="1"/>
            <xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0" applyFont="1" applyAlignment="1"><alignment horizontal="center"/></xf>
            <xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0" applyFont="1" applyAlignment="1"><alignment wrapText="1"/></xf>
            <xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0" applyFont="1"/>
          </cellXfs>
        </styleSheet>
        """
    }

    // MARK: - Cell Helpers

    private static func colLetter(_ index: Int) -> String {
        var n = index
        var out = ""
        while n > 0 {
            let rem = (n - 1) % 26
            out = String(UnicodeScalar(65 + rem)!) + out
            n = (n - 1) / 26
        }
        return out
    }

    private static func strCell(_ ref: String, _ text: String, style: Int) -> String {
        "<c r=\"\(ref)\" s=\"\(style)\" t=\"inlineStr\"><is><t xml:space=\"preserve\">\(escapeXML(text))</t></is></c>"
    }

    private static func numCell(_ ref: String, _ value: Double, style: Int) -> String {
        let formatted: String
        if value.rounded() == value && abs(value) < 1e15 {
            formatted = String(Int64(value.rounded()))
        } else {
            formatted = String(value)
        }
        return "<c r=\"\(ref)\" s=\"\(style)\"><v>\(formatted)</v></c>"
    }

    private static func emptyCell(_ ref: String, style: Int) -> String {
        "<c r=\"\(ref)\" s=\"\(style)\"/>"
    }

    private static func escapeXML(_ text: String) -> String {
        var out = ""
        out.reserveCapacity(text.count)
        for ch in text.unicodeScalars {
            switch ch.value {
            case 0x26: out += "&amp;"
            case 0x3C: out += "&lt;"
            case 0x3E: out += "&gt;"
            case 0x22: out += "&quot;"
            case 0x27: out += "&apos;"
            case 0x09, 0x0A, 0x0D: out.unicodeScalars.append(ch)
            case 0x00...0x1F: continue // Strip invalid XML 1.0 control chars
            default: out.unicodeScalars.append(ch)
            }
        }
        return out
    }
}

/// Minimal standards-compliant PKZIP Store writer (method 0 + IEEE CRC32 + UTF-8 flag).
private enum SimpleZipWriter {
    private static let crcTable: [UInt32] = {
        (0..<256).map { i -> UInt32 in
            var c = UInt32(i)
            for _ in 0..<8 {
                c = (c & 1) != 0 ? (0xEDB88320 ^ (c >> 1)) : (c >> 1)
            }
            return c
        }
    }()

    private static func crc32(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFFFFFF
        for byte in data {
            let idx = Int((crc ^ UInt32(byte)) & 0xFF)
            crc = crcTable[idx] ^ (crc >> 8)
        }
        return crc ^ 0xFFFFFFFF
    }

    static func archive(entries: [(String, Data)]) -> Data {
        var body = Data()
        var centralDir = Data()
        var offsets: [UInt32] = []

        for (name, content) in entries {
            let nameData = Data(name.utf8)
            let crc = crc32(content)
            let size = UInt32(content.count)
            offsets.append(UInt32(body.count))

            // Local File Header
            body.appendLE(UInt32(0x04034B50))
            body.appendLE(UInt16(20))       // version needed
            body.appendLE(UInt16(0x0800))   // UTF-8 filename flag
            body.appendLE(UInt16(0))        // method: Store
            body.appendLE(UInt16(0))        // mod time
            body.appendLE(UInt16(0x5421))   // mod date
            body.appendLE(crc)
            body.appendLE(size)
            body.appendLE(size)
            body.appendLE(UInt16(nameData.count))
            body.appendLE(UInt16(0))
            body.append(nameData)
            body.append(content)
        }

        let cdOffset = UInt32(body.count)
        for (i, (name, content)) in entries.enumerated() {
            let nameData = Data(name.utf8)
            let crc = crc32(content)
            let size = UInt32(content.count)

            // Central Directory Header
            centralDir.appendLE(UInt32(0x02014B50))
            centralDir.appendLE(UInt16(20))
            centralDir.appendLE(UInt16(20))
            centralDir.appendLE(UInt16(0x0800))
            centralDir.appendLE(UInt16(0))
            centralDir.appendLE(UInt16(0))
            centralDir.appendLE(UInt16(0x5421))
            centralDir.appendLE(crc)
            centralDir.appendLE(size)
            centralDir.appendLE(size)
            centralDir.appendLE(UInt16(nameData.count))
            centralDir.appendLE(UInt16(0))
            centralDir.appendLE(UInt16(0))
            centralDir.appendLE(UInt16(0))
            centralDir.appendLE(UInt16(0))
            centralDir.appendLE(UInt32(0))
            centralDir.appendLE(offsets[i])
            centralDir.append(nameData)
        }

        var result = Data()
        result.append(body)
        result.append(centralDir)

        // End of Central Directory Record
        result.appendLE(UInt32(0x06054B50))
        result.appendLE(UInt16(0))
        result.appendLE(UInt16(0))
        result.appendLE(UInt16(entries.count))
        result.appendLE(UInt16(entries.count))
        result.appendLE(UInt32(centralDir.count))
        result.appendLE(cdOffset)
        result.appendLE(UInt16(0))
        return result
    }
}

private extension Data {
    mutating func appendLE(_ value: UInt16) {
        var v = value.littleEndian
        Swift.withUnsafeBytes(of: &v) { append(contentsOf: $0) }
    }

    mutating func appendLE(_ value: UInt32) {
        var v = value.littleEndian
        Swift.withUnsafeBytes(of: &v) { append(contentsOf: $0) }
    }
}
