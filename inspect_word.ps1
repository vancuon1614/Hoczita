[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

$wordDir = "C:\Personal\WORD"
$projectDir = "C:\Personal\HocZiTa"
$summaryFile = Join-Path $projectDir "word_files_list.txt"
$contentFile = Join-Path $projectDir "current_doc_text.txt"
$rawXmlFile = Join-Path $projectDir "document_raw.xml"

Write-Host "========================================================" -ForegroundColor Cyan
Write-Host "  KIEM TRA VA TRICH XUAT TAI LIEU WORD (C:\Personal\WORD)" -ForegroundColor Cyan
Write-Host "========================================================" -ForegroundColor Cyan

$docxPath = Join-Path $wordDir "BaoCaoTN_NguyenVanCuong_2224801030404.docx"
if (-not (Test-Path $docxPath)) {
    $docxFiles = Get-ChildItem -Path $wordDir -Filter "*.docx"
    if ($docxFiles.Count -gt 0) {
        $docxPath = $docxFiles[0].FullName
    } else {
        Write-Host "[LOI] Khong tim thay file docx nao trong $wordDir" -ForegroundColor Red
        exit 1
    }
}

Write-Host "`nDang xu ly file: $docxPath" -ForegroundColor Yellow

Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [System.IO.Compression.ZipFile]::OpenRead($docxPath)
$entry = $zip.GetEntry("word/document.xml")
if ($entry) {
    $stream = $entry.Open()
    $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::UTF8)
    $xmlContent = $reader.ReadToEnd()
    $reader.Close()
    $stream.Close()

    # Luu file XML tho
    [System.IO.File]::WriteAllText($rawXmlFile, $xmlContent, [System.Text.Encoding]::UTF8)
    Write-Host "[OK] Da luu document_raw.xml" -ForegroundColor Green

    # Parse XML trich xuat text
    $xml = [xml]$xmlContent
    $ns = New-Object System.Xml.XmlNamespaceManager($xml.NameTable)
    $ns.AddNamespace("w", "http://schemas.openxmlformats.org/wordprocessingml/2006/main")

    $paragraphs = $xml.SelectNodes("//w:p", $ns)
    $lines = @()
    foreach ($p in $paragraphs) {
        $texts = $p.SelectNodes(".//w:t", $ns)
        if ($texts -and $texts.Count -gt 0) {
            $pText = ($texts | ForEach-Object { $_.InnerText }) -join ""
            $lines += $pText
        } else {
            $lines += ""
        }
    }

    [System.IO.File]::WriteAllLines($contentFile, $lines, [System.Text.Encoding]::UTF8)
    Write-Host "[OK] Da luu $($lines.Count) doan van ban vao: $contentFile" -ForegroundColor Green
} else {
    Write-Host "[LOI] Khong tim thay word/document.xml" -ForegroundColor Red
}
$zip.Dispose()

Write-Host "`n========================================================" -ForegroundColor Cyan
Write-Host "  TRICH XUAT THANH CONG! Nhan phim bat ky de dong." -ForegroundColor Cyan
Write-Host "========================================================" -ForegroundColor Cyan
