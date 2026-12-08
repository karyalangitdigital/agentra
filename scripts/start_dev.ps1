# Agentra AI - Full Stack Local Orchestrator (PowerShell)
Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host "          AGENTRA AI - FULL STACK LOCAL ORCHESTRATOR" -ForegroundColor Cyan
Write-Host "===================================================================" -ForegroundColor Cyan

Set-Location $PSScriptRoot

# 1. Start Docker Containers
Write-Host "`n[1/3] Menjalankan ScyllaDB, Redis 7, dan Apache Kafka..." -ForegroundColor Yellow
docker compose up -d redis scylladb kafka
if ($LASTEXITCODE -ne 0) {
    Write-Host "[ERROR] Gagal menjalankan Docker containers. Pastikan Docker Desktop aktif!" -ForegroundColor Red
    exit 1
}

# 2. Start Go Backend
Write-Host "[2/3] Memulai Go Backend Server di Port 8080..." -ForegroundColor Yellow
Start-Process powershell -ArgumentList "-NoExit", "-Command", "Set-Location '$PSScriptRoot\..\services\api'; go run cmd/api/main.go"

# 3. Health Check Polling
Write-Host "Menunggu Backend online di http://localhost:8080/health..." -ForegroundColor Yellow
$healthy = $false
while (-not $healthy) {
    try {
        $res = Invoke-RestMethod -Uri "http://localhost:8080/health" -TimeoutSec 2 -ErrorAction Stop
        if ($res.status -eq "ok") {
            $healthy = $true
        }
    } catch {
        Start-Sleep -Seconds 1
    }
}
Write-Host "[OK] Backend API online dan siap!" -ForegroundColor Green

# 4. Start Flutter Frontend
Write-Host "`n[3/3] Meluncurkan Flutter Frontend..." -ForegroundColor Yellow
Start-Process powershell -ArgumentList "-NoExit", "-Command", "Set-Location '$PSScriptRoot'; flutter run -d chrome --web-port 3000"

Write-Host "`n===================================================================" -ForegroundColor Green
Write-Host "  SEMUA LAYANAN BERHASIL DIJALANKAN SECARA SINKRON!" -ForegroundColor Green
Write-Host "  - Frontend Web : http://localhost:3000" -ForegroundColor White
Write-Host "  - Backend API  : http://localhost:8080" -ForegroundColor White
Write-Host "  - ScyllaDB     : localhost:9042" -ForegroundColor White
Write-Host "  - Redis Cache  : localhost:6379" -ForegroundColor White
Write-Host "  - Apache Kafka : localhost:9092" -ForegroundColor White
Write-Host "===================================================================" -ForegroundColor Green
