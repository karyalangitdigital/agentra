@echo off
title Agentra AI - Full Stack Local Orchestrator
echo ===================================================================
echo               AGENTRA AI - FULL STACK LOCAL ORCHESTRATOR
echo ===================================================================
echo.

cd /d "%~dp0"

:: 1. Jalankan Database Infrastructure di Docker
echo [1/3] Menjalankan ScyllaDB, Redis 7, dan Apache Kafka...
docker compose up -d redis scylladb kafka
if errorlevel 1 (
    echo [ERROR] Gagal menjalankan Docker containers. Pastikan Docker Desktop aktif!
    pause
    exit /b 1
)

:: 2. Jalankan Backend Go Server di Window Terpisah
echo [2/3] Memulai Go Backend Server (Gin Framework) di Port 8080...
start "Agentra Backend API (Go)" cmd /k "cd /d %~dp0..\services\api && go run cmd/api/main.go"

:: 3. Health Check Polling
echo Menunggu Backend online di http://localhost:8080/health...
:wait_loop
curl -s -f http://localhost:8080/health >nul 2>&1
if errorlevel 1 (
    timeout /t 1 /nobreak >nul
    goto wait_loop
)

echo [OK] Backend API online dan siap!
echo.

:: 4. Jalankan Flutter Frontend
echo [3/3] Meluncurkan Flutter Frontend (Google Chrome)...
start "Agentra Flutter App" cmd /k "cd /d %~dp0 && flutter run -d chrome --web-port 3000"

echo ===================================================================
echo   SEMUA LAYANAN BERHASIL DIJALANKAN SECARA SINKRON!
echo   - Frontend Web : http://localhost:3000
echo   - Backend API  : http://localhost:8080 (Health: /health)
echo   - ScyllaDB     : localhost:9042
echo   - Redis Cache  : localhost:6379
echo   - Apache Kafka : localhost:9092
echo ===================================================================
echo.
pause
