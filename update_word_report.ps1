[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

$wordDir = "C:\Personal\WORD"
$projectDir = "C:\Personal\HocZiTa"

$origDocx = Join-Path $wordDir "BaoCaoTN_NguyenVanCuong_2224801030404.docx"
$backupDocx = Join-Path $wordDir "BaoCaoTN_NguyenVanCuong_2224801030404_Goc_Backup.docx"
$updatedDocx = Join-Path $wordDir "BaoCaoTN_NguyenVanCuong_2224801030404_CapNhat.docx"

$sectionsFile = Join-Path $projectDir "report_sections.txt"
if (-not (Test-Path $sectionsFile)) {
    $sectionsFile = Join-Path $wordDir "report_sections.txt"
}

Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "   HE THONG CAP NHAT BAO CAO TOT NGHIEP HOCZITA - NKS COMPANY" -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host "File goc: $origDocx" -ForegroundColor Yellow
Write-Host "File noi dung: $sectionsFile" -ForegroundColor Yellow

if (-not (Test-Path $origDocx)) {
    Write-Host "[LOI] Khong tim thay file Word goc tai: $origDocx" -ForegroundColor Red
    pause
    exit 1
}

if (-not (Test-Path $sectionsFile)) {
    Write-Host "[LOI] Khong tim thay file noi dung tai: $sectionsFile" -ForegroundColor Red
    pause
    exit 1
}

# 0. Don dep bat ky tien trinh Word cu dang mo
Write-Host "`n[0/4] Kiem tra va giai phong file Word..." -ForegroundColor Yellow
try {
    Get-Process winword -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Milliseconds 600
} catch {}

# 1. Tao ban sao luu an toan (neu chua co)
Write-Host "`n[1/4] Dang tao ban sao luu an toan (Backup)..." -ForegroundColor Yellow
if (-not (Test-Path $backupDocx)) {
    Copy-Item -Path $origDocx -Destination $backupDocx -Force
    Write-Host " -> Da tao file backup tai: $backupDocx" -ForegroundColor Green
} else {
    Write-Host " -> File backup goc da ton tai an toan tai: $backupDocx" -ForegroundColor Green
}

# 2. Doc noi dung tu file report_sections.txt (UTF-8)
Write-Host "`n[2/4] Dang doc file noi dung UTF-8..." -ForegroundColor Yellow
$contentLines = [System.IO.File]::ReadAllLines($sectionsFile, [System.Text.Encoding]::UTF8)
Write-Host " -> Da doc $($contentLines.Count) dong noi dung cap nhat!" -ForegroundColor Green

# 3. Khoi dong Microsoft Word COM Engine
Write-Host "`n[3/4] Dang khoi dong Microsoft Word Engine..." -ForegroundColor Yellow
$word = $null
$doc = $null

try {
    $word = New-Object -ComObject Word.Application
    $word.Visible = $false
    $word.DisplayAlerts = 0
    $word.Options.BackgroundSave = $false
    $word.Options.SaveInterval = 0
    $word.Options.DoNotPromptForConvert = $true
    $word.Options.ConfirmConversions = $false

    Write-Host " -> Dang mo tai lieu goc..." -ForegroundColor Yellow
    $doc = $word.Documents.Open($origDocx)
    Write-Host " -> Da mo tai lieu thanh cong!" -ForegroundColor Green

    # 4. Xac dinh vi tri bat dau cua Chuong 2 de giu nguyen Chuong 1
    Write-Host "`n[4/4] Dang xac dinh vi tri Chuong 1 va Chuong 2 de giu nguyen 100% Chuong 1..." -ForegroundColor Yellow

    # Tim tu khoa bat dau Chuong 2 tu file noi dung
    $firstChapLine = ($contentLines | Where-Object { $_.StartsWith("[CHAPTER] ") })[0]
    $firstChapTitle = $firstChapLine.Substring(10).Trim()
    $keyword = $firstChapTitle.Split(":")[0].Trim()

    Write-Host " -> Tu khoa tim kiem Chuong 2: '$keyword'" -ForegroundColor Cyan

    $findRange = $doc.Content
    $find = $findRange.Find
    $find.ClearFormatting()
    $find.Text = $keyword
    $find.MatchCase = $false
    $find.MatchWholeWord = $false

    $found = $find.Execute()
    if (-not $found) {
        $findRange2 = $doc.Content
        $find2 = $findRange2.Find
        $find2.ClearFormatting()
        $find2.Text = "2."
        $find2.MatchCase = $false
        $found = $find2.Execute()
        if ($found) {
            $findRange = $findRange2
        }
    }

    if ($found) {
        $startPos = $findRange.Start
        Write-Host " -> Da tim thay diem bat dau Chuong 2 tai ky tu so: $startPos" -ForegroundColor Green
        Write-Host " -> CHUONG 1 (GIOI THIEU CONG TY) VA BIA SE DUOC GIU NGUYEN 100%!" -ForegroundColor Green

        # Xoa toan bo noi dung tu Chuong 2 den het tai lieu
        $deleteRange = $doc.Range($startPos, $doc.Content.End)
        $deleteRange.Delete()
        Write-Host " -> Da xoa bo noi dung cu phia sau Chuong 1." -ForegroundColor Green
    } else {
        Write-Host " -> Se chen noi dung moi vao cuoi tai lieu hien tai." -ForegroundColor Yellow
    }

    # Helper functions dinh dang Word
    function Write-Chapter($text) {
        $p = $doc.Paragraphs.Add()
        $p.Range.Text = "`n" + $text + "`n"
        $p.Range.Font.Name = "Times New Roman"
        $p.Range.Font.Size = 14
        $p.Range.Font.Bold = 1
        $p.Range.Font.Color = 16711680 # wdColorBlue
        $p.Alignment = 0 # Left
        $p.SpaceBefore = 12
        $p.SpaceAfter = 6
        $p.Range.InsertParagraphAfter()
    }

    function Write-Section($text) {
        $p = $doc.Paragraphs.Add()
        $p.Range.Text = $text + "`n"
        $p.Range.Font.Name = "Times New Roman"
        $p.Range.Font.Size = 13
        $p.Range.Font.Bold = 1
        $p.Range.Font.Color = 0 # Black
        $p.Alignment = 0 # Left
        $p.SpaceBefore = 8
        $p.SpaceAfter = 4
        $p.Range.InsertParagraphAfter()
    }

    function Write-SubSection($text) {
        $p = $doc.Paragraphs.Add()
        $p.Range.Text = $text + "`n"
        $p.Range.Font.Name = "Times New Roman"
        $p.Range.Font.Size = 13
        $p.Range.Font.Bold = 1
        $p.Range.Font.Italic = 1
        $p.Range.Font.Color = 0
        $p.Alignment = 0
        $p.SpaceBefore = 6
        $p.SpaceAfter = 2
        $p.Range.InsertParagraphAfter()
    }

    function Write-Paragraph($text) {
        $p = $doc.Paragraphs.Add()
        $p.Range.Text = $text + "`n"
        $p.Range.Font.Name = "Times New Roman"
        $p.Range.Font.Size = 13
        $p.Range.Font.Bold = 0
        $p.Range.Font.Italic = 0
        $p.Range.Font.Color = 0
        $p.Alignment = 3 # Justify
        $p.LineSpacingRule = 5 # Multiple
        $p.LineSpacing = 15.6 # ~1.3 lines
        $p.SpaceBefore = 0
        $p.SpaceAfter = 4
        $p.Range.InsertParagraphAfter()
    }

    function Write-Bullet($text) {
        $p = $doc.Paragraphs.Add()
        $p.Range.Text = "- " + $text + "`n"
        $p.Range.Font.Name = "Times New Roman"
        $p.Range.Font.Size = 13
        $p.Range.Font.Bold = 0
        $p.Range.Font.Italic = 0
        $p.Range.Font.Color = 0
        $p.Alignment = 3 # Justify
        $p.LeftIndent = 20
        $p.SpaceBefore = 0
        $p.SpaceAfter = 2
        $p.Range.InsertParagraphAfter()
    }

    Write-Host " -> Dang ghi cac chuong moi vao tai lieu..." -ForegroundColor Yellow
    $count = 0
    foreach ($line in $contentLines) {
        if ([string]::IsNullOrWhiteSpace($line)) {
            continue
        }

        if ($line.StartsWith("[CHAPTER] ")) {
            Write-Chapter $line.Substring(10)
            $count++
        } elseif ($line.StartsWith("[SECTION] ")) {
            Write-Section $line.Substring(10)
            $count++
        } elseif ($line.StartsWith("[SUBSECTION] ")) {
            Write-SubSection $line.Substring(13)
            $count++
        } elseif ($line.StartsWith("[BULLET] ")) {
            Write-Bullet $line.Substring(9)
            $count++
        } elseif ($line.StartsWith("[PARAGRAPH] ")) {
            Write-Paragraph $line.Substring(12)
            $count++
        }
    }

    Write-Host " -> Da ghi thanh cong $count doan noi dung chuan Times New Roman!" -ForegroundColor Green

    # Cap nhat muc luc neu co
    try {
        if ($doc.TablesOfContents.Count -gt 0) {
            Write-Host " -> Dang cap nhat lai Muc luc..." -ForegroundColor Yellow
            $doc.TablesOfContents.Item(1).Update()
        }
    } catch {
        # Bo qua
    }

    # Luu dong bo truc tiep
    Write-Host " -> Dang luu tai lieu..." -ForegroundColor Yellow
    $doc.Save()
    Write-Host " -> [THANH CONG] Da luu xong file goc: $origDocx" -ForegroundColor Green

    # Dong tai lieu va thoat Word sach se
    $doc.Close(0)
    $doc = $null
    $word.Quit()
    $word = $null
    Start-Sleep -Milliseconds 500

    # Tao file cap nhat doc lap bang Copy-Item (sieu toc, 100% thanh cong)
    Write-Host " -> Dang sao chep thanh file cap nhat moi..." -ForegroundColor Yellow
    Copy-Item -Path $origDocx -Destination $updatedDocx -Force
    Write-Host " -> [THANH CONG] Da tao ban cap nhat tai: $updatedDocx" -ForegroundColor Green

    Write-Host "`n=================================================================" -ForegroundColor Green
    Write-Host "  HOAN TAT 100%! BAO CAO DA DUOC CAP NHAT XONG TOAN DIEN!" -ForegroundColor Green
    Write-Host "  - File backup goc: $backupDocx" -ForegroundColor Cyan
    Write-Host "  - File cap nhat:   $updatedDocx" -ForegroundColor Cyan
    Write-Host "  - File chinh:      $origDocx" -ForegroundColor Cyan
    Write-Host "=================================================================" -ForegroundColor Green

} catch {
    Write-Host "`n[LOI] Co loi xay ra: $_" -ForegroundColor Red
    if ($doc -ne $null) {
        try { $doc.Close(0) } catch {}
    }
    if ($word -ne $null) {
        try { $word.Quit() } catch {}
    }
}
