@echo off
setlocal
title FPT Research
cd /d "%~dp0"

rem Find R: newest folder in Program Files, then the per-user folder, then PATH.
set "RS="
for /f "delims=" %%D in ('dir /b /ad /on "%ProgramFiles%\R\R-*" 2^>nul') do if exist "%ProgramFiles%\R\%%D\bin\Rscript.exe" set "RS=%ProgramFiles%\R\%%D\bin\Rscript.exe"
if not defined RS for /f "delims=" %%D in ('dir /b /ad /on "%LOCALAPPDATA%\Programs\R\R-*" 2^>nul') do if exist "%LOCALAPPDATA%\Programs\R\%%D\bin\Rscript.exe" set "RS=%LOCALAPPDATA%\Programs\R\%%D\bin\Rscript.exe"
if not defined RS for /f "delims=" %%P in ('where Rscript.exe 2^>nul') do if not defined RS set "RS=%%P"
if not defined RS (
  echo R was not found. Install R 4.6 from https://cran.r-project.org/bin/windows/base/ and try again.
  pause
  exit /b 1
)

"%RS%" "%~dp0run.R" %*
if errorlevel 1 (
  echo.
  echo The dashboard stopped with a problem. The message above explains why.
  pause
  exit /b 1
)
