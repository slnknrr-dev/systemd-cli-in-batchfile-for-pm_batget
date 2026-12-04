@echo off
rem systemctl against what every Windows has: the service EventLog runs and starts at boot.
setlocal
set "T=%TEMP%\systemd-test.%RANDOM%.txt"
call "%BIN%\systemctl" is-active EventLog
echo is-active EventLog: %errorlevel%
call "%BIN%\systemctl" is-active banixnosuch
echo is-active banixnosuch: %errorlevel%
call "%BIN%\systemctl" is-enabled eventlog.service
echo is-enabled eventlog.service: %errorlevel%
call "%BIN%\systemctl" is-enabled banixnosuch 2>&1
echo is-enabled banixnosuch: %errorlevel%
call "%BIN%\systemctl" is-failed EventLog
echo is-failed EventLog: %errorlevel%
call "%BIN%\systemctl" show -p ActiveState -p LoadState -p Id EventLog
call "%BIN%\systemctl" show -p LoadState banixnosuch
call "%BIN%\systemctl" show --value -p UnitFileState EventLog
call "%BIN%\systemctl" status banixnosuch 2>&1
echo status banixnosuch: %errorlevel%
call "%BIN%\systemctl" status EventLog >"%T%"
echo status EventLog: %errorlevel%
findstr /b /c:"     Active: active (running)" "%T%"
findstr /b /c:"* EventLog.service - " "%T%" >NUL && echo ok status heading
call "%BIN%\systemctl" list-units --no-legend "EventLo?" >"%T%"
findstr /r /c:"^  EventLog\.service loaded active running " "%T%" >NUL && echo ok list-units pattern
call "%BIN%\systemctl" list-units --no-legend --state=failed "EventLog*"
call "%BIN%\systemctl" list-unit-files --no-legend EventLog
call "%BIN%\systemctl" list-units --type=socket
call "%BIN%\systemctl" frobnicate 2>&1
echo frobnicate: %errorlevel%
call "%BIN%\systemctl" start 2>&1
echo start without unit: %errorlevel%
call "%BIN%\systemctl" start banixnosuch 2>&1
echo start banixnosuch: %errorlevel%
del "%T%" >NUL 2>&1
