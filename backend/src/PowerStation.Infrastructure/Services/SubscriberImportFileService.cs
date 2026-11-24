using System.Globalization;
using System.IO.Compression;
using System.Security;
using System.Text;
using System.Xml.Linq;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Application.Common.Utilities;

namespace PowerStation.Infrastructure.Services;

public sealed class SubscriberImportFileService :
    ISubscriberImportFileParser,
    ISubscriberImportTemplateGenerator
{
    private static readonly string[] TemplateHeaders =
    [
        "الاسم الكامل",
        "رقم الهاتف",
        "رقم العداد",
        "المنطقة",
        "خطة الاشتراك",
        "القراءة السابقة",
        "الرصيد الافتتاحي",
        "ترتيب المسار"
    ];

    private static readonly string[] ExampleRow =
    [
        "محمد أحمد الصلاحي",
        "771234567",
        "M-1001",
        "حارة السلام",
        "",
        "150",
        "4500",
        "1"
    ];

    public async Task<Result<IReadOnlyList<RawSubscriberImportRow>>> ParseAsync(
        Stream fileStream,
        string fileName,
        CancellationToken ct = default)
    {
        ArgumentNullException.ThrowIfNull(fileStream);

        using var memory = new MemoryStream();
        await fileStream.CopyToAsync(memory, ct);

        if (memory.Length == 0)
        {
            return Result<IReadOnlyList<RawSubscriberImportRow>>.Failure(
                ApplicationErrorCodes.ValidationFailed,
                "الملف المرفوع فارغ.");
        }

        string ext = Path.GetExtension(fileName ?? string.Empty).ToLowerInvariant();
        byte[] bytes = memory.ToArray();
        bool hasZipSignature = bytes.Length >= 4 &&
                               bytes[0] == 0x50 &&
                               bytes[1] == 0x4B &&
                               bytes[2] == 0x03 &&
                               bytes[3] == 0x04;

        try
        {
            List<(int RowNumber, IReadOnlyList<string> Cells)> grid;
            if (ext == ".xlsx" || hasZipSignature)
            {
                grid = ParseXlsxGrid(bytes);
            }
            else if (ext is ".csv" or ".txt" or "")
            {
                grid = ParseCsvGrid(bytes);
            }
            else
            {
                return Result<IReadOnlyList<RawSubscriberImportRow>>.Failure(
                    ApplicationErrorCodes.ValidationFailed,
                    "صيغة الملف غير مدعومة. يرجى رفع ملف Excel (.xlsx) أو ملف (.csv).");
            }

            var mapped = MapGridToImportRows(grid);
            return Result<IReadOnlyList<RawSubscriberImportRow>>.Success(mapped);
        }
        catch (InvalidDataException)
        {
            return Result<IReadOnlyList<RawSubscriberImportRow>>.Failure(
                ApplicationErrorCodes.ValidationFailed,
                "تعذر قراءة ملف Excel المرفوع. يرجى التأكد من أن الملف بصيغة (.xlsx) أو (.csv) سليمة.");
        }
        catch (Exception)
        {
            return Result<IReadOnlyList<RawSubscriberImportRow>>.Failure(
                ApplicationErrorCodes.ValidationFailed,
                "حدث خطأ أثناء قراءة محتوى الملف المرفوع. يرجى استخدام القالب الرسمي للمحطة.");
        }
    }

    public GeneratedImportTemplate GenerateExcelTemplate()
    {
        byte[] xlsxBytes = BuildOpenXmlWorkbook([TemplateHeaders, ExampleRow]);
        return new GeneratedImportTemplate(
            xlsxBytes,
            "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
            "PowerStation_Subscribers_Template.xlsx");
    }

    public GeneratedImportTemplate GenerateCsvTemplate()
    {
        var sb = new StringBuilder();
        sb.AppendLine(string.Join(",", TemplateHeaders.Select(EscapeCsvCell)));
        sb.AppendLine(string.Join(",", ExampleRow.Select(EscapeCsvCell)));

        byte[] preamble = Encoding.UTF8.GetPreamble();
        byte[] payload = Encoding.UTF8.GetBytes(sb.ToString());
        byte[] withBom = new byte[preamble.Length + payload.Length];
        Buffer.BlockCopy(preamble, 0, withBom, 0, preamble.Length);
        Buffer.BlockCopy(payload, 0, withBom, preamble.Length, payload.Length);

        return new GeneratedImportTemplate(
            withBom,
            "text/csv; charset=utf-8",
            "PowerStation_Subscribers_Template.csv");
    }

    public static byte[] BuildOpenXmlWorkbook(IReadOnlyList<IReadOnlyList<string>> rows)
    {
        using var stream = new MemoryStream();
        using (var archive = new ZipArchive(stream, ZipArchiveMode.Create, leaveOpen: true))
        {
            WriteZipEntry(archive, "[Content_Types].xml", """
                <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
                <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
                  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
                  <Default Extension="xml" ContentType="application/xml"/>
                  <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
                  <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
                </Types>
                """);

            WriteZipEntry(archive, "_rels/.rels", """
                <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
                <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
                  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
                </Relationships>
                """);

            WriteZipEntry(archive, "xl/workbook.xml", """
                <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
                <workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
                  <sheets>
                    <sheet name="المشتركون" sheetId="1" r:id="rId1"/>
                  </sheets>
                </workbook>
                """);

            WriteZipEntry(archive, "xl/_rels/workbook.xml.rels", """
                <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
                <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
                  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
                </Relationships>
                """);

            var sheetSb = new StringBuilder();
            sheetSb.Append("""
                <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
                <worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
                  <sheetViews>
                    <sheetView rightToLeft="1" workbookViewId="0"/>
                  </sheetViews>
                  <sheetData>
                """);

            for (int r = 0; r < rows.Count; r++)
            {
                int excelRow = r + 1;
                sheetSb.Append($"<row r=\"{excelRow}\">");
                var cells = rows[r];
                for (int c = 0; c < cells.Count; c++)
                {
                    string colRef = ToExcelColumnName(c) + excelRow.ToString(CultureInfo.InvariantCulture);
                    string escaped = SecurityElement.Escape(cells[c] ?? string.Empty) ?? string.Empty;
                    sheetSb.Append($"<c r=\"{colRef}\" t=\"inlineStr\"><is><t>{escaped}</t></is></c>");
                }

                sheetSb.Append("</row>");
            }

            sheetSb.Append("</sheetData></worksheet>");
            WriteZipEntry(archive, "xl/worksheets/sheet1.xml", sheetSb.ToString());
        }

        return stream.ToArray();
    }

    private static List<(int RowNumber, IReadOnlyList<string> Cells)> ParseXlsxGrid(byte[] bytes)
    {
        using var stream = new MemoryStream(bytes);
        using var archive = new ZipArchive(stream, ZipArchiveMode.Read);

        var sharedStrings = new List<string>();
        var sharedEntry = archive.Entries.FirstOrDefault(
            e => string.Equals(e.FullName.Replace('\\', '/'), "xl/sharedStrings.xml", StringComparison.OrdinalIgnoreCase));

        if (sharedEntry is not null)
        {
            using var ssStream = sharedEntry.Open();
            var ssDoc = XDocument.Load(ssStream);
            XNamespace ns = ssDoc.Root?.Name.Namespace ?? XNamespace.None;
            foreach (var si in ssDoc.Descendants(ns + "si"))
            {
                string combined = string.Concat(si.Descendants(ns + "t").Select(t => t.Value));
                sharedStrings.Add(combined);
            }
        }

        var sheetEntry = archive.Entries
            .Where(e =>
            {
                string path = e.FullName.Replace('\\', '/');
                return path.StartsWith("xl/worksheets/", StringComparison.OrdinalIgnoreCase) &&
                       path.EndsWith(".xml", StringComparison.OrdinalIgnoreCase);
            })
            .OrderBy(e => e.FullName, StringComparer.OrdinalIgnoreCase)
            .FirstOrDefault();

        if (sheetEntry is null)
        {
            throw new InvalidDataException("No worksheet found in XLSX archive.");
        }

        using var sheetStream = sheetEntry.Open();
        var sheetDoc = XDocument.Load(sheetStream);
        XNamespace sNs = sheetDoc.Root?.Name.Namespace ?? XNamespace.None;

        var rows = new List<(int RowNumber, IReadOnlyList<string> Cells)>();
        int autoRow = 0;

        foreach (var rowElem in sheetDoc.Descendants(sNs + "row"))
        {
            autoRow++;
            int rowNumber = int.TryParse(rowElem.Attribute("r")?.Value, NumberStyles.Integer, CultureInfo.InvariantCulture, out int parsedRow)
                ? parsedRow
                : autoRow;

            var cellMap = new Dictionary<int, string>();
            int maxCol = -1;
            int sequentialCol = 0;

            foreach (var cElem in rowElem.Elements(sNs + "c"))
            {
                int colIdx = ParseColumnIndexFromCellRef(cElem.Attribute("r")?.Value) ?? sequentialCol;
                sequentialCol = colIdx + 1;
                if (colIdx > maxCol)
                {
                    maxCol = colIdx;
                }

                string cellType = cElem.Attribute("t")?.Value ?? string.Empty;
                string cellValue = cellType switch
                {
                    "s" => int.TryParse(cElem.Element(sNs + "v")?.Value, NumberStyles.Integer, CultureInfo.InvariantCulture, out int ssIdx) &&
                           ssIdx >= 0 && ssIdx < sharedStrings.Count
                        ? sharedStrings[ssIdx]
                        : string.Empty,
                    "inlineStr" => string.Concat(cElem.Descendants(sNs + "t").Select(t => t.Value)),
                    _ => cElem.Element(sNs + "v")?.Value ?? string.Empty
                };

                cellMap[colIdx] = cellValue;
            }

            if (maxCol < 0)
            {
                continue;
            }

            var rowCells = new string[maxCol + 1];
            for (int i = 0; i <= maxCol; i++)
            {
                rowCells[i] = cellMap.TryGetValue(i, out string? v) ? v : string.Empty;
            }

            rows.Add((rowNumber, rowCells));
        }

        return rows;
    }

    private static List<(int RowNumber, IReadOnlyList<string> Cells)> ParseCsvGrid(byte[] bytes)
    {
        using var stream = new MemoryStream(bytes);
        using var reader = new StreamReader(stream, Encoding.UTF8, detectEncodingFromByteOrderMarks: true);
        string text = reader.ReadToEnd();

        var result = new List<(int RowNumber, IReadOnlyList<string> Cells)>();
        var currentRow = new List<string>();
        var currentCell = new StringBuilder();
        bool inQuotes = false;
        int rowNum = 1;

        for (int i = 0; i < text.Length; i++)
        {
            char ch = text[i];
            if (inQuotes)
            {
                if (ch == '"')
                {
                    if (i + 1 < text.Length && text[i + 1] == '"')
                    {
                        currentCell.Append('"');
                        i++;
                    }
                    else
                    {
                        inQuotes = false;
                    }
                }
                else
                {
                    currentCell.Append(ch);
                }

                continue;
            }

            if (ch == '"')
            {
                inQuotes = true;
            }
            else if (ch == ',')
            {
                currentRow.Add(currentCell.ToString());
                currentCell.Clear();
            }
            else if (ch is '\r' or '\n')
            {
                currentRow.Add(currentCell.ToString());
                currentCell.Clear();
                result.Add((rowNum, currentRow.ToArray()));
                currentRow.Clear();
                rowNum++;

                if (ch == '\r' && i + 1 < text.Length && text[i + 1] == '\n')
                {
                    i++;
                }
            }
            else
            {
                currentCell.Append(ch);
            }
        }

        if (currentCell.Length > 0 || currentRow.Count > 0)
        {
            currentRow.Add(currentCell.ToString());
            result.Add((rowNum, currentRow.ToArray()));
        }

        return result;
    }

    private static List<RawSubscriberImportRow> MapGridToImportRows(
        List<(int RowNumber, IReadOnlyList<string> Cells)> grid)
    {
        var nonEmpty = grid
            .Where(r => r.Cells.Any(c => !string.IsNullOrWhiteSpace(c)))
            .ToList();

        if (nonEmpty.Count == 0)
        {
            return [];
        }

        int nameIdx = 0;
        int phoneIdx = 1;
        int meterIdx = 2;
        int zoneIdx = 3;
        int planIdx = 4;
        int readingIdx = 5;
        int balanceIdx = 6;
        int routeIdx = 7;

        int startRowIndex = 0;
        var firstRow = nonEmpty[0].Cells;
        if (LooksLikeHeaderRow(firstRow))
        {
            startRowIndex = 1;
            nameIdx = FindHeaderIndex(firstRow, ["الاسم الكامل", "اسم المشترك", "الاسم", "fullname", "name"], 0);
            phoneIdx = FindHeaderIndex(firstRow, ["رقم الهاتف", "الهاتف", "الجوال", "phone", "mobile"], 1);
            meterIdx = FindHeaderIndex(firstRow, ["رقم العداد", "العداد", "meternumber", "meter"], 2);
            zoneIdx = FindHeaderIndex(firstRow, ["المنطقة", "الحارة", "المربع", "zone", "zonename"], 3);
            planIdx = FindHeaderIndex(firstRow, ["خطة الاشتراك", "التعرفة", "الخطة", "plan", "planname"], 4);
            readingIdx = FindHeaderIndex(firstRow, ["القراءة السابقة", "آخر قراءة", "القراءة", "lastmeterreading", "reading"], 5);
            balanceIdx = FindHeaderIndex(firstRow, ["الرصيد الافتتاحي", "المديونية السابقة", "الرصيد", "openingbalance", "balance"], 6);
            routeIdx = FindHeaderIndex(firstRow, ["ترتيب المسار", "التسلسل", "routesequence", "sequence"], 7);
        }

        var output = new List<RawSubscriberImportRow>(Math.Max(0, nonEmpty.Count - startRowIndex));
        for (int i = startRowIndex; i < nonEmpty.Count; i++)
        {
            var (rowNumber, cells) = nonEmpty[i];
            output.Add(new RawSubscriberImportRow(
                RowNumber: rowNumber,
                FullName: GetCell(cells, nameIdx),
                Phone: GetCell(cells, phoneIdx),
                MeterNumber: GetCell(cells, meterIdx),
                ZoneName: GetCell(cells, zoneIdx),
                PlanName: GetOptionalCell(cells, planIdx),
                LastMeterReadingRaw: GetCell(cells, readingIdx),
                OpeningBalanceRaw: GetCell(cells, balanceIdx),
                RouteSequenceRaw: GetOptionalCell(cells, routeIdx)));
        }

        return output;
    }

    private static bool LooksLikeHeaderRow(IReadOnlyList<string> cells)
    {
        foreach (string cell in cells)
        {
            string norm = YemeniDataNormalizer.NormalizeArabicText(cell).ToLowerInvariant();
            if (norm.Contains("اسم", StringComparison.Ordinal) ||
                norm.Contains("هاتف", StringComparison.Ordinal) ||
                norm.Contains("عداد", StringComparison.Ordinal) ||
                norm is "fullname" or "phone" or "meternumber")
            {
                return true;
            }
        }

        return false;
    }

    private static int FindHeaderIndex(IReadOnlyList<string> headers, ReadOnlySpan<string> candidates, int fallback)
    {
        for (int i = 0; i < headers.Count; i++)
        {
            string normalizedCell = YemeniDataNormalizer.NormalizeArabicText(headers[i])
                .Replace(" ", string.Empty, StringComparison.Ordinal)
                .ToLowerInvariant();

            foreach (string candidate in candidates)
            {
                string normalizedCandidate = YemeniDataNormalizer.NormalizeArabicText(candidate)
                    .Replace(" ", string.Empty, StringComparison.Ordinal)
                    .ToLowerInvariant();

                if (normalizedCell == normalizedCandidate)
                {
                    return i;
                }
            }
        }

        return fallback;
    }

    private static string GetCell(IReadOnlyList<string> cells, int index) =>
        index >= 0 && index < cells.Count ? cells[index] : string.Empty;

    private static string? GetOptionalCell(IReadOnlyList<string> cells, int index)
    {
        if (index < 0 || index >= cells.Count)
        {
            return null;
        }

        string val = cells[index];
        return string.IsNullOrWhiteSpace(val) ? null : val;
    }

    private static int? ParseColumnIndexFromCellRef(string? cellRef)
    {
        if (string.IsNullOrWhiteSpace(cellRef))
        {
            return null;
        }

        int col = 0;
        int letterCount = 0;
        foreach (char ch in cellRef)
        {
            if (ch is >= 'A' and <= 'Z')
            {
                col = (col * 26) + (ch - 'A' + 1);
                letterCount++;
            }
            else if (ch is >= 'a' and <= 'z')
            {
                col = (col * 26) + (ch - 'a' + 1);
                letterCount++;
            }
            else
            {
                break;
            }
        }

        return letterCount > 0 ? col - 1 : null;
    }

    private static string ToExcelColumnName(int zeroBasedIndex)
    {
        int dividend = zeroBasedIndex + 1;
        var sb = new StringBuilder();
        while (dividend > 0)
        {
            int modulo = (dividend - 1) % 26;
            sb.Insert(0, (char)('A' + modulo));
            dividend = (dividend - modulo) / 26;
        }

        return sb.ToString();
    }

    private static string EscapeCsvCell(string value)
    {
        if (value.Contains(',') || value.Contains('"') || value.Contains('\n'))
        {
            return $"\"{value.Replace("\"", "\"\"", StringComparison.Ordinal)}\"";
        }

        return value;
    }

    private static void WriteZipEntry(ZipArchive archive, string entryPath, string content)
    {
        var entry = archive.CreateEntry(entryPath, CompressionLevel.Fastest);
        using var writer = new StreamWriter(entry.Open(), new UTF8Encoding(encoderShouldEmitUTF8Identifier: false));
        writer.Write(content);
    }
}
