@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0import-nflverse.ps1" %*
