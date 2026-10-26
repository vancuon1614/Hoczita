@echo off
chcp 65001 >nul
title HocZiTa - Cap Nhat Bao Cao Tot Nghiep Word
cd /d "C:\Personal\HocZiTa"

echo ================================================================
echo   BAT DAU CAP NHAT BAO CAO WORD (C:\Personal\WORD)
echo ================================================================
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Personal\HocZiTa\update_word_report.ps1"

echo.
echo ================================================================
pause
