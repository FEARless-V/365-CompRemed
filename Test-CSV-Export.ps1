# Test Script for CSV Export Functionality
# Tests the investigation CSV export features added in Sprint 4+

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "CSV Export Test Script" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Test Configuration
$testEmail = Read-Host "Enter test user email address"
$reportsPath = ".\Reports"

# Check if Reports directory exists
if (-not (Test-Path $reportsPath)) {
    Write-Host "[FAIL] Reports directory does not exist: $reportsPath" -ForegroundColor Red
    exit 1
}

Write-Host "[INFO] Testing CSV export functionality..." -ForegroundColor Yellow
Write-Host ""

# Function to check file existence and properties
function Test-ExportedFile {
    param(
        [string]$FilePath,
        [string]$FileType,
        [int]$MinimumSize = 0
    )
    
    if (Test-Path $FilePath) {
        $fileInfo = Get-Item $FilePath
        $fileSizeMB = [math]::Round($fileInfo.Length / 1MB, 2)
        
        Write-Host "  [OK] $FileType found: $(Split-Path $FilePath -Leaf)" -ForegroundColor Green
        Write-Host "       Size: $fileSizeMB MB" -ForegroundColor Gray
        
        # Check if file was compressed
        if ($FilePath -match '\.zip$') {
            Write-Host "       [COMPRESSED] File was automatically compressed" -ForegroundColor Cyan
        }
        
        # Validate minimum size if specified
        if ($MinimumSize -gt 0 -and $fileInfo.Length -lt $MinimumSize) {
            Write-Host "       [WARN] File size is smaller than expected ($MinimumSize bytes)" -ForegroundColor Yellow
        }
        
        return $true
    } else {
        # Check if compressed version exists
        $zipPath = $FilePath -replace '\.csv$', '.zip'
        if (Test-Path $zipPath) {
            $fileInfo = Get-Item $zipPath
            $fileSizeMB = [math]::Round($fileInfo.Length / 1MB, 2)
            Write-Host "  [OK] $FileType found (compressed): $(Split-Path $zipPath -Leaf)" -ForegroundColor Green
            Write-Host "       Size: $fileSizeMB MB" -ForegroundColor Gray
            return $true
        }
        
        Write-Host "  [SKIP] $FileType not found (may have no data)" -ForegroundColor Yellow
        return $false
    }
}

# Find the most recent investigation report for the test user
$cleanEmail = $testEmail.Replace('@', '_')
$reportFiles = Get-ChildItem -Path $reportsPath -Filter "Investigation_$cleanEmail`_*.json" | 
               Sort-Object LastWriteTime -Descending

if ($reportFiles.Count -eq 0) {
    Write-Host "[FAIL] No investigation reports found for user: $testEmail" -ForegroundColor Red
    Write-Host "[INFO] Please run a full investigation first." -ForegroundColor Yellow
    exit 1
}

$latestReport = $reportFiles[0]
$reportBaseName = $latestReport.BaseName
$reportTimestamp = $latestReport.LastWriteTime

Write-Host "[INFO] Testing most recent report:" -ForegroundColor Cyan
Write-Host "       Report: $($latestReport.Name)" -ForegroundColor Gray
Write-Host "       Created: $reportTimestamp" -ForegroundColor Gray
Write-Host ""

# Test 1: JSON Report
Write-Host "[TEST 1] JSON Summary Report" -ForegroundColor Cyan
$jsonFile = Join-Path $reportsPath "$reportBaseName.json"
if (Test-ExportedFile -FilePath $jsonFile -FileType "JSON Report" -MinimumSize 100) {
    try {
        $jsonContent = Get-Content $jsonFile -Raw | ConvertFrom-Json
        Write-Host "       JSON is valid and parseable" -ForegroundColor Green
    } catch {
        Write-Host "       [FAIL] JSON is malformed: $($_.Exception.Message)" -ForegroundColor Red
    }
}
Write-Host ""

# Test 2: Text Summary Report
Write-Host "[TEST 2] Text Summary Report" -ForegroundColor Cyan
$txtFile = Join-Path $reportsPath "$reportBaseName.txt"
Test-ExportedFile -FilePath $txtFile -FileType "Text Report" -MinimumSize 100 | Out-Null
Write-Host ""

# Test 3: Sign-In Logs CSV
Write-Host "[TEST 3] Sign-In Logs CSV (30 days)" -ForegroundColor Cyan
$signInCsv = Join-Path $reportsPath "$reportBaseName`_SignInLogs.csv"
if (Test-ExportedFile -FilePath $signInCsv -FileType "Sign-In Logs") {
    # Validate CSV structure
    $csvPath = if (Test-Path $signInCsv) { $signInCsv } else { $signInCsv -replace '\.csv$', '.zip' }
    if ($csvPath -match '\.csv$') {
        $csvContent = Import-Csv $csvPath
        Write-Host "       Records: $($csvContent.Count)" -ForegroundColor Gray
        Write-Host "       Columns: $($csvContent[0].PSObject.Properties.Name -join ', ')" -ForegroundColor Gray
    }
}
Write-Host ""

# Test 4: Risky Sign-Ins CSV
Write-Host "[TEST 4] Risky Sign-Ins CSV" -ForegroundColor Cyan
$riskyCsv = Join-Path $reportsPath "$reportBaseName`_RiskySignIns.csv"
Test-ExportedFile -FilePath $riskyCsv -FileType "Risky Sign-Ins" | Out-Null
Write-Host ""

# Test 5: Failed Sign-Ins CSV
Write-Host "[TEST 5] Failed Sign-Ins CSV" -ForegroundColor Cyan
$failedCsv = Join-Path $reportsPath "$reportBaseName`_FailedSignIns.csv"
Test-ExportedFile -FilePath $failedCsv -FileType "Failed Sign-Ins" | Out-Null
Write-Host ""

# Test 6: Audit Logs CSV (30 days)
Write-Host "[TEST 6] Audit Logs CSV (30 days)" -ForegroundColor Cyan
$auditCsv = Join-Path $reportsPath "$reportBaseName`_AuditLogs.csv"
Test-ExportedFile -FilePath $auditCsv -FileType "Audit Logs" | Out-Null
Write-Host ""

# Test 7: Inbox Rules CSV
Write-Host "[TEST 7] Inbox Rules CSV" -ForegroundColor Cyan
$rulesCsv = Join-Path $reportsPath "$reportBaseName`_InboxRules.csv"
Test-ExportedFile -FilePath $rulesCsv -FileType "Inbox Rules" | Out-Null
Write-Host ""

# Test 8: Delegations CSV
Write-Host "[TEST 8] Delegations CSV" -ForegroundColor Cyan
$delegationsCsv = Join-Path $reportsPath "$reportBaseName`_Delegations.csv"
Test-ExportedFile -FilePath $delegationsCsv -FileType "Delegations" | Out-Null
Write-Host ""

# Test 9: Console Log File
Write-Host "[TEST 9] Console Log File" -ForegroundColor Cyan
$consoleLogFile = Join-Path $reportsPath "$reportBaseName`_Console.log"
if (Test-ExportedFile -FilePath $consoleLogFile -FileType "Console Log") {
    $logContent = Get-Content $consoleLogFile -Raw
    $logLines = (Get-Content $consoleLogFile).Count
    Write-Host "       Lines: $logLines" -ForegroundColor Gray
    
    # Check for key log markers
    if ($logContent -match "FULL INVESTIGATION STARTED") {
        Write-Host "       [OK] Contains investigation start marker" -ForegroundColor Green
    }
}
Write-Host ""

# Test 10: Message Trace CSV (7 days)
Write-Host "[TEST 10] Message Trace CSV (7 days)" -ForegroundColor Cyan
$messagesCsv = Join-Path $reportsPath "$reportBaseName`_MessageTrace.csv"
if (Test-ExportedFile -FilePath $messagesCsv -FileType "Message Trace") {
    $csvPath = if (Test-Path $messagesCsv) { $messagesCsv } else { $messagesCsv -replace '\.csv$', '.zip' }
    if ($csvPath -match '\.csv$') {
        $csvContent = Import-Csv $csvPath
        Write-Host "       Records: $($csvContent.Count)" -ForegroundColor Gray
        
        # Verify date range is 7 days or less
        if ($csvContent.Count -gt 0) {
            $oldestDate = ($csvContent | Select-Object -ExpandProperty Received | Sort-Object | Select-Object -First 1)
            $newestDate = ($csvContent | Select-Object -ExpandProperty Received | Sort-Object -Descending | Select-Object -First 1)
            $daysDiff = ([datetime]$newestDate - [datetime]$oldestDate).Days
            Write-Host "       Date Range: $daysDiff days (should be ≤7)" -ForegroundColor Gray
            
            if ($daysDiff -gt 7) {
                Write-Host "       [WARN] Message trace exceeds 7 days!" -ForegroundColor Yellow
            }
        }
    }
}
Write-Host ""

# Test 11: Compression Test
Write-Host "[TEST 11] Compression Functionality" -ForegroundColor Cyan
$allFiles = Get-ChildItem -Path $reportsPath -Filter "$reportBaseName`_*.csv"
$zipFiles = Get-ChildItem -Path $reportsPath -Filter "$reportBaseName`_*.zip"

if ($zipFiles.Count -gt 0) {
    Write-Host "  [OK] Found $($zipFiles.Count) compressed file(s)" -ForegroundColor Green
    foreach ($zip in $zipFiles) {
        $originalName = $zip.Name -replace '\.zip$', '.csv'
        $zipSizeMB = [math]::Round($zip.Length / 1MB, 2)
        Write-Host "       - $originalName -> $($zip.Name) ($zipSizeMB MB)" -ForegroundColor Gray
    }
} else {
    Write-Host "  [INFO] No files required compression (<1MB each)" -ForegroundColor Yellow
}
Write-Host ""

# Summary
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "TEST SUMMARY" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

$allReportFiles = Get-ChildItem -Path $reportsPath -Filter "$reportBaseName*.*" | 
                  Where-Object { $_.Extension -in @('.json', '.txt', '.csv', '.zip', '.log') }

Write-Host "Total files exported: $($allReportFiles.Count)" -ForegroundColor Green
Write-Host ""

$csvCount = ($allReportFiles | Where-Object { $_.Extension -eq '.csv' }).Count
$zipCount = ($allReportFiles | Where-Object { $_.Extension -eq '.zip' }).Count
$logCount = ($allReportFiles | Where-Object { $_.Extension -eq '.log' }).Count

Write-Host "File breakdown:" -ForegroundColor Cyan
Write-Host "  - JSON Reports: 1" -ForegroundColor Gray
Write-Host "  - Text Reports: 1" -ForegroundColor Gray
Write-Host "  - Console Logs: $logCount" -ForegroundColor Gray
Write-Host "  - CSV Files: $csvCount" -ForegroundColor Gray
Write-Host "  - Compressed (ZIP): $zipCount" -ForegroundColor Gray
Write-Host ""

$totalSizeMB = [math]::Round(($allReportFiles | Measure-Object -Property Length -Sum).Sum / 1MB, 2)
Write-Host "Total size: $totalSizeMB MB" -ForegroundColor Cyan
Write-Host ""

Write-Host "[SUCCESS] CSV export test completed!" -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "  1. Review exported CSV files in Excel or other CSV viewer" -ForegroundColor Gray
Write-Host "  2. Verify data accuracy and completeness" -ForegroundColor Gray
Write-Host "  3. Test with different user accounts to validate edge cases" -ForegroundColor Gray
Write-Host "  4. Verify compressed files can be extracted and opened" -ForegroundColor Gray
