@echo off
chcp 65001 >nul
cd /d "C:\Personal\HocZiTa"

echo Dang chay kiem tra... > "C:\Personal\HocZiTa\inspect_log.txt"

powershell -NoProfile -ExecutionPolicy Bypass -Command "& { try { $src = 'C:\Personal\WORD\BaoCaoTN_NguyenVanCuong_2224801030404.docx'; $dst = 'C:\Personal\HocZiTa\temp_doc.zip'; $inStream = [System.IO.File]::Open($src, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite); $outStream = [System.IO.File]::Create($dst); $inStream.CopyTo($outStream); $inStream.Close(); $outStream.Close(); Add-Type -AssemblyName System.IO.Compression.FileSystem; $zip = [System.IO.Compression.ZipFile]::OpenRead($dst); $entry = $zip.GetEntry('word/document.xml'); $stream = $entry.Open(); $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::UTF8); $xml = [xml]$reader.ReadToEnd(); $reader.Close(); $stream.Close(); $zip.Dispose(); Remove-Item $dst -Force; $ns = New-Object System.Xml.XmlNamespaceManager($xml.NameTable); $ns.AddNamespace('w', 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'); $nodes = $xml.SelectNodes('//w:p', $ns); $lines = @(); foreach ($p in $nodes) { $t = ($p.SelectNodes('.//w:t', $ns) | ForEach-Object { $_.InnerText }) -join ''; if ($t.Trim().Length -gt 0) { $lines += $t } }; [System.IO.File]::WriteAllLines('C:\Personal\HocZiTa\current_doc_text.txt', $lines, [System.Text.Encoding]::UTF8); Add-Content 'C:\Personal\HocZiTa\inspect_log.txt' ('SUCCESS: Extracted ' + $lines.Count + ' lines'); } catch { Add-Content 'C:\Personal\HocZiTa\inspect_log.txt' ('ERROR: ' + $_.Exception.ToString()); } }" >> "C:\Personal\HocZiTa\inspect_log.txt" 2>&1

echo Hoan tat! Xem file inspect_log.txt
type "C:\Personal\HocZiTa\inspect_log.txt"
pause
