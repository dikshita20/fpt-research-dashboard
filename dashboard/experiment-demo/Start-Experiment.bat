@echo off
cd /d "%~dp0"
title FPT experiment
python -c "print(1)" >nul 2>nul && (python serve.py %* & goto end)
py -3 -c "print(1)" >nul 2>nul && (py -3 serve.py %* & goto end)
node -v >nul 2>nul && (start "" http://127.0.0.1:3850/tasks.html & node tests\serve.mjs . 3850 & goto end)
echo This needs Python 3 (python.org) or Node.js (nodejs.org). Neither was found.
echo If you have the FPT Research dashboard, start that instead: it also serves this experiment.
:end
pause
