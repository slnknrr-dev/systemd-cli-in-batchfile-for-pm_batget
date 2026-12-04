@rem systemctl([OPTION]... [COMMAND] [UNIT]...): N in env:ERRORLEVEL
@rem   controlWindowsServicesLikeSystemd(command, units)
:systemctl
@set ".argp.code=1"
@for %%V in (all q nol now st ty nb props val) do @set ".sy.%%V="
@goto .argp.parse

@rem arg: -a --all
:arg[-a][--all]
@set ".sy.all=1"&@goto .argp.next

@rem arg: -q --quiet
:arg[-q][--quiet]
@set ".sy.q=1"&@goto .argp.next

@rem arg: --no-legend
:arg[--no-legend]
@set ".sy.nol=1"&@goto .argp.next

@rem arg: --no-pager --plain -l --full --no-ask-password --system
:arg[--no-pager][--plain][-l][--full][--no-ask-password][--system]
@goto .argp.next

@rem arg: --now
:arg[--now]
@set ".sy.now=1"&@goto .argp.next

@rem arg: --no-block
:arg[--no-block]
@set ".sy.nb=1"&@goto .argp.next

@rem arg: --value
:arg[--value]
@set ".sy.val=1"&@goto .argp.next

@rem arg: --failed
:arg[--failed]
@set ".sy.st=%.sy.st% failed"&@goto .argp.next

@rem arg: --state
:arg[--state]
@set ".argp.ret=sy.state.opt"&@goto .argp.take
  :sy.state.opt
  @if defined .argp.end (@goto .argp.need)
@set .sy.st=%.sy.st% %.argp.e:,= %
@goto .argp.next

@rem arg: -t --type
:arg[-t][--type]
@set ".argp.ret=sy.type.opt"&@goto .argp.take
  :sy.type.opt
  @if defined .argp.end (@goto .argp.need)
@set .sy.ty=%.sy.ty% %.argp.e:,= %
@goto .argp.next

@rem arg: -p --property
:arg[-p][--property]
@set ".argp.ret=sy.prop.opt"&@goto .argp.take
  :sy.prop.opt
  @if defined .argp.end (@goto .argp.need)
@set .sy.props=%.sy.props% %.argp.e:,= %
@goto .argp.next

@rem arg: -h --help
:arg[-h][--help]
@echo %~n0 [OPTIONS...] COMMAND [UNIT...]
@echo(
@echo Query or send control commands to Windows services, the way systemd does.
@echo A unit NAME.service is the service NAME; .service may be left out.
@echo(
@echo Unit Commands:
@echo   list-units [PATTERN...]       List running and failed services
@echo   list-unit-files [PATTERN...]  List installed services and their start types
@echo   status [UNIT...]              Show runtime status of services, or of the system
@echo   show [UNIT...]                Show properties of services
@echo   start UNIT...                 Start services
@echo   stop UNIT...                  Stop services
@echo   restart UNIT...               Stop, then start services
@echo   reload UNIT...                Ask services to reload their configuration
@echo   is-active UNIT...             Check whether services are active
@echo   is-failed UNIT...             Check whether services have failed
@echo(
@echo Unit File Commands:
@echo   enable UNIT...                Start at boot (start type Automatic)
@echo   disable UNIT...               Do not start at boot (Manual)
@echo   mask UNIT...                  Forbid starting (Disabled)
@echo   unmask UNIT...                Allow starting again (Manual)
@echo   is-enabled UNIT...            Print the start type of services
@echo(
@echo System Commands:
@echo   daemon-reload                 Accepted for scripts; does nothing
@echo   reboot                        Restart the computer now
@echo   poweroff, halt                Shut down the computer now
@echo(
@echo Options:
@echo   -a --all             Show inactive services too
@echo      --state=STATE     Show services in this ACTIVE or SUB state
@echo      --failed          Same as --state=failed
@echo   -t --type=TYPE       Only the type 'service' has units
@echo   -p --property=NAME   Show only this property
@echo      --value           Show only property values
@echo      --now             Also start (enable) or stop (disable, mask)
@echo      --no-block        Do not wait until a start or stop is done
@echo   -q --quiet           Suppress output
@echo      --no-legend       Do not print the header and the footer
@echo      --no-pager        Accepted; there is no pager
@echo   -h --help            Show this help
@echo      --version         Show package version
@call :.sy.clean&@goto .argp.stop

@rem arg: --version
:arg[--version]
@echo %~n0 (banix) 0.2.0
@call :.sy.clean&@goto .argp.stop

@rem main(): N in env:ERRORLEVEL
@rem   runCommandOnUnits()
:main
@set "ERRORLEVEL="&@set ".sy.rc=0"&@set ".sy.cmd=list-units"&@set ".sy.units="&@set ".sy.i=1"
  @if defined argv[1] (@set ".sy.cmd=%argv[1]%"&@set ".sy.i=2")
@set ".sy.tmp=%TEMP%\systemctl.%RANDOM%%RANDOM%"
  :main.units
@set ".sy.w="
@for /f "tokens=1* delims==" %%A in ('@set argv[%.sy.i%] 2^>NUL') do @if "%%A" == "argv[%.sy.i%]" @set ".sy.w=%%B"
  @if NOT defined .sy.w (@goto main.run)
@set ".sy.bad="
@for /f "delims=abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.-@$*?[]" %%X in ("%.sy.w%") do @set ".sy.bad=1"
  @if defined .sy.bad (@set ".sy.err=Invalid unit name: %.sy.w%"&@goto main.fail)
@set ".sy.units=%.sy.units% %.sy.w%"&@set /a ".sy.i+=1"
@goto main.units
  :main.run
@for %%C in (list-units list-unit-files status show start stop restart reload enable disable mask unmask is-active is-enabled is-failed daemon-reload daemon-reexec reboot poweroff halt) do @if /i "%.sy.cmd%" == "%%C" @goto main.%%C
@set ".sy.err=Unknown command verb '%.sy.cmd%'."&@goto main.fail
  :main.list-units
@call :.sy.lu
@goto main.end
  :main.list-unit-files
@call :.sy.luf
@goto main.end
  :main.status
  @if NOT defined .sy.units (@call :.sy.sys&@goto main.end)
@set ".sy.first=1"
@for %%U in (%.sy.units%) do @call :.sy.status %%U
@goto main.end
  :main.show
  @if NOT defined .sy.units (@set ".sy.err=show needs a unit"&@goto main.fail)
@set ".sy.first=1"
@for %%U in (%.sy.units%) do @call :.sy.show %%U
@goto main.end
  :main.start
  :main.stop
  :main.restart
  :main.reload
  @if NOT defined .sy.units (@set ".sy.err=Too few arguments."&@goto main.fail)
@for %%U in (%.sy.units%) do @call :.sy.op %.sy.cmd% %%U
@goto main.end
  :main.enable
  :main.disable
  :main.mask
  :main.unmask
  @if NOT defined .sy.units (@set ".sy.err=Too few arguments."&@goto main.fail)
@for %%U in (%.sy.units%) do @call :.sy.cfgset %.sy.cmd% %%U
@goto main.end
  :main.is-active
  :main.is-failed
  :main.is-enabled
  @if NOT defined .sy.units (@set ".sy.err=Too few arguments."&@goto main.fail)
@set ".sy.rc=1"
  @if /i "%.sy.cmd%" == "is-active" (@set ".sy.rc=3")
@for %%U in (%.sy.units%) do @call :.sy.is %.sy.cmd% %%U
@goto main.end
  :main.daemon-reload
  :main.daemon-reexec
@goto main.end
  :main.reboot
@"%SystemRoot%\System32\shutdown.exe" /r /t 0
@set ".sy.rc=%ERRORLEVEL%"
@goto main.end
  :main.poweroff
  :main.halt
@"%SystemRoot%\System32\shutdown.exe" /s /t 0
@set ".sy.rc=%ERRORLEVEL%"
@goto main.end
  :main.fail
@for /f "tokens=1* delims==" %%A in ('@set .sy.err 2^>NUL') do @if "%%A" == ".sy.err" @echo(%%B>&2
@set ".sy.rc=1"
  :main.end
@del "%.sy.tmp%.*" >NUL 2>NUL
@set "ERRORLEVEL=%.sy.rc%"
@call :.sy.clean&@goto .std.err.out

@rem sy.norm(word): S in env:.sy.n .sy.u
@rem   serviceNameAndUnitNameOfWord(word)
:.sy.norm
@set ".sy.n=%~1"
  @if /i "%.sy.n:~-8%" == ".service" (@set ".sy.n=%.sy.n:~0,-8%")
@set ".sy.u=%.sy.n%.service"
@goto :eof

@rem sy.query(): void in env:.sy.found .sy.sc .sy.ex .sy.pid .sy.a .sy.s
@rem   readRuntimeStateOfService(nameIn.sy.n)
:.sy.query
@set ".sy.found="&@set ".sy.sc="&@set ".sy.ex=0"&@set ".sy.pid=0"
@for /f "tokens=1,2 delims=: " %%A in ('@call "%SystemRoot%\System32\sc.exe" queryex "%.sy.n%" 2^>NUL') do @if "%%A" == "SERVICE_NAME" (@set ".sy.found=1") else if "%%A" == "STATE" (@set ".sy.sc=%%B") else if "%%A" == "WIN32_EXIT_CODE" (@set ".sy.ex=%%B") else if "%%A" == "PID" (@set ".sy.pid=%%B")
@goto .sy.state

@rem sy.state(): S in env:.sy.a .sy.s
@rem   activeAndSubStateOfServiceState(stateIn.sy.sc, exitCodeIn.sy.ex)
:.sy.state
@set ".sy.a=inactive"&@set ".sy.s=dead"
  @if NOT defined .sy.found (@goto :eof)
  @if "%.sy.sc%" == "1" @if NOT "%.sy.ex%" == "0" @if NOT "%.sy.ex%" == "1077" (@set ".sy.a=failed"&@set ".sy.s=failed")
  @if "%.sy.sc%" == "2" (@set ".sy.a=activating"&@set ".sy.s=start")
  @if "%.sy.sc%" == "3" (@set ".sy.a=deactivating"&@set ".sy.s=stop")
  @if "%.sy.sc%" == "4" (@set ".sy.a=active"&@set ".sy.s=running")
  @if "%.sy.sc%" == "5" (@set ".sy.a=activating"&@set ".sy.s=start")
  @if "%.sy.sc%" == "6" (@set ".sy.a=active"&@set ".sy.s=running")
  @if "%.sy.sc%" == "7" (@set ".sy.a=active"&@set ".sy.s=paused")
@goto :eof

@rem sy.cfg(): void in env:.sy.start .sy.bin .sy.dn .sy.user .sy.f
@rem   readConfigurationOfService(nameIn.sy.n)
:.sy.cfg
@for %%V in (start bin dn user) do @set ".sy.%%V="
@for /f "tokens=1* delims=:" %%A in ('@call "%SystemRoot%\System32\sc.exe" qc "%.sy.n%" 8192 2^>NUL') do @for /f "tokens=1" %%K in ("%%A") do @if "%%K" == "START_TYPE" (@for /f "tokens=1" %%S in ("%%B") do @set ".sy.start=%%S") else if "%%K" == "BINARY_PATH_NAME" (@set ".sy.bin=%%B") else if "%%K" == "DISPLAY_NAME" (@set ".sy.dn=%%B") else if "%%K" == "SERVICE_START_NAME" (@set ".sy.user=%%B")
  @if defined .sy.bin (@set ".sy.bin=%.sy.bin:~1%")
  @if defined .sy.dn (@set ".sy.dn=%.sy.dn:~1%")
  @if defined .sy.user (@set ".sy.user=%.sy.user:~1%")
  @if NOT defined .sy.dn (@set ".sy.dn=%.sy.n%")
  :.sy.ufs
@set ".sy.f=static"
  @if "%.sy.start%" == "2" (@set ".sy.f=enabled")
  @if "%.sy.start%" == "3" (@set ".sy.f=disabled")
  @if "%.sy.start%" == "4" (@set ".sy.f=masked")
@goto :eof

@rem sy.types(): B in env:.sy.skip
@rem   whetherTypeFilterExcludesServices()
:.sy.types
@set ".sy.skip="
  @if NOT defined .sy.ty (@goto :eof)
@set ".sy.skip=1"
@for %%T in (%.sy.ty%) do @if /i "%%T" == "service" @set ".sy.skip="
@goto :eof

@rem sy.pats(): void in env:.sy.patf
@rem   writeFindstrExpressionsOfUnitPatterns(unitsIn.sy.units)
:.sy.pats
@set ".sy.patf="
  @if NOT defined .sy.units (@goto :eof)
@set ".sy.patf=%.sy.tmp%.pat"&@type NUL >"%.sy.tmp%.pat"&@set ".sy.t2=%.sy.units%"
  :.sy.pats.next
@set ".sy.w1="
@for /f "tokens=1*" %%A in ("%.sy.t2%") do @set ".sy.w1=%%A"&@set ".sy.t2=%%B"
  @if NOT defined .sy.w1 (@goto :eof)
@call :.sy.pat %.sy.w1%
@goto .sy.pats.next
  :.sy.pat
@set ".sy.r="&@set ".sy.t=%~1"
  :.sy.pat.next
  @if NOT defined .sy.t (@goto .sy.pat.put)
@set ".sy.c=%.sy.t:~0,1%"&@set ".sy.t=%.sy.t:~1%"
  @if "%.sy.c%" == "*" (@set ".sy.r=%.sy.r%[^^#]*"&@goto .sy.pat.next)
  @if "%.sy.c%" == "?" (@set ".sy.r=%.sy.r%[^^#]"&@goto .sy.pat.next)
  @if "%.sy.c%" == "." (@set ".sy.r=%.sy.r%\."&@goto .sy.pat.next)
  @if "%.sy.c%" == "$" (@set ".sy.r=%.sy.r%\$"&@goto .sy.pat.next)
@set ".sy.r=%.sy.r%%.sy.c%"&@goto .sy.pat.next
  :.sy.pat.put
@>>"%.sy.patf%" echo(^^%.sy.r%#
@set ".sy.t=%~1"
  @if /i NOT "%.sy.t:~-8%" == ".service" (@>>"%.sy.patf%" echo(^^%.sy.r%\.service#)
@goto :eof

@rem sy.scan(): void
@rem   writeNameActiveSubAndDescriptionOfEveryService(fileIn.sy.tmp.lst)
:.sy.scan
@type NUL >"%.sy.tmp%.lst"
@setlocal EnableDelayedExpansion
@for /f "tokens=1* delims=:" %%A in ('@call "%SystemRoot%\System32\sc.exe" queryex type^= service state^= all 2^>NUL ^| "%SystemRoot%\System32\findstr.exe" /r /c:"^SERVICE_NAME:" /c:"^DISPLAY_NAME:" /c:"^ *STATE " /c:"^ *WIN32_EXIT_CODE "') do @for /f "tokens=1" %%K in ("%%A") do @(
  if "%%K" == "SERVICE_NAME" for /f "tokens=1" %%V in ("%%B") do @(set ".n=%%V"&set ".dn= %%V")
  if "%%K" == "DISPLAY_NAME" set ".dn=%%B"
  if "%%K" == "STATE" for /f "tokens=1" %%V in ("%%B") do @set ".sc=%%V"
  if "%%K" == "WIN32_EXIT_CODE" for /f "tokens=1" %%V in ("%%B") do @(
    set ".a=inactive"&set ".s=dead"
    if "!.sc!" == "1" if NOT "%%V" == "0" if NOT "%%V" == "1077" (set ".a=failed"&set ".s=failed")
    if "!.sc!" == "2" (set ".a=activating"&set ".s=start")
    if "!.sc!" == "3" (set ".a=deactivating"&set ".s=stop")
    if "!.sc!" == "4" (set ".a=active"&set ".s=running")
    if "!.sc!" == "5" (set ".a=activating"&set ".s=start")
    if "!.sc!" == "6" (set ".a=active"&set ".s=running")
    if "!.sc!" == "7" (set ".a=active"&set ".s=paused")
    >>"%.sy.tmp%.lst" echo(!.n!.service#!.a!#!.s!#!.dn!
  )
)
@endlocal
@goto :eof

@rem sy.filter(): void in env:.sy.cnt .sy.w .sy.wa .sy.ws
@rem   keepRowsOfWantedStatesAndPatternsThenMeasureColumns(rowsIn.sy.tmp.lst)
:.sy.filter
@set ".sy.in=%.sy.tmp%.lst"
  @if defined .sy.st (@goto .sy.filter.st)
  @if defined .sy.all (@goto .sy.filter.pat)
@"%SystemRoot%\System32\findstr.exe" /v /c:"#inactive#" "%.sy.in%" >"%.sy.tmp%.st" 2>NUL
@set ".sy.in=%.sy.tmp%.st"&@goto .sy.filter.pat
  :.sy.filter.st
@type NUL >"%.sy.tmp%.sts"
@for %%S in (%.sy.st%) do @>>"%.sy.tmp%.sts" echo(#%%S#
@"%SystemRoot%\System32\findstr.exe" /i /r /g:"%.sy.tmp%.sts" "%.sy.in%" >"%.sy.tmp%.st" 2>NUL
@set ".sy.in=%.sy.tmp%.st"
  :.sy.filter.pat
@call :.sy.pats
  @if defined .sy.patf ("%SystemRoot%\System32\findstr.exe" /i /r /g:"%.sy.patf%" "%.sy.in%" >"%.sy.tmp%.out" 2>NUL) else (@copy /y "%.sy.in%" "%.sy.tmp%.out" >NUL)
@setlocal EnableDelayedExpansion
@set ".c=0"&@set ".w=%.sy.w%"&@set ".wa=6"&@set ".ws=3"&@set ".m.w=1"&@set ".m.wa=%.sy.mf%"&@set ".m.ws=%.sy.mf%"
@for /f "usebackq tokens=1-3 delims=#" %%A in ("%.sy.tmp%.out") do @(
  set /a ".c+=1"
  for %%F in ("w:%%A" "wa:%%B" "ws:%%C") do @for /f "tokens=1* delims=:" %%X in ("%%~F") do @if defined .m.%%X @(
    set ".t=%%Y"&set ".l=0"
    if defined .t (
      set ".l=1"
      for %%P in (64 32 16 8 4 2 1) do @if NOT "!.t:~%%P,1!" == "" (set /a ".l+=%%P"&set ".t=!.t:~%%P!")
    )
    if !.l! GTR !.%%X! set ".%%X=!.l!"
  )
)
@endlocal&@set ".sy.cnt=%.c%"&@set ".sy.w=%.w%"&@set ".sy.wa=%.wa%"&@set ".sy.ws=%.ws%"
@goto :eof

@rem sy.lu(): void
@rem   listLoadedServices(patternsIn.sy.units)
:.sy.lu
@set ".sy.mf=1"&@set ".sy.w=4"&@type NUL >"%.sy.tmp%.lst"
@call :.sy.types
  @if NOT defined .sy.skip (@call :.sy.scan)
@call :.sy.filter
  @if "%.sy.cnt%" == "0" (@goto .sy.lu.foot)
  @if defined .sy.nol (@goto .sy.lu.rows)
@set ".sy.u=UNIT"&@set ".sy.a=ACTIVE"&@set ".sy.s=SUB"
@call :.sy.pad .sy.u %.sy.w% .sy.pu
@call :.sy.pad .sy.a %.sy.wa% .sy.pa
@call :.sy.pad .sy.s %.sy.ws% .sy.ps
@echo(  %.sy.pu% LOAD   %.sy.pa% %.sy.ps% DESCRIPTION
  :.sy.lu.rows
@setlocal EnableDelayedExpansion
@set ".sp=                                                                                "
@for /f "usebackq tokens=1-3* delims=#" %%A in ("%.sy.tmp%.out") do @(
  set ".u=%%A!.sp!"&set ".a=%%B!.sp!"&set ".s=%%C!.sp!"&set ".mk= "
  if "%%B" == "failed" set ".mk=*"
  echo(!.mk! !.u:~0,%.sy.w%! loaded !.a:~0,%.sy.wa%! !.s:~0,%.sy.ws%!%%D
)
@endlocal
  :.sy.lu.foot
  @if defined .sy.nol (@goto :eof)
  @if "%.sy.cnt%" == "0" (@goto .sy.lu.count)
@echo(
@echo LOAD   = Reflects whether the unit definition was properly loaded.
@echo ACTIVE = The high-level unit activation state, i.e. generalization of SUB.
@echo SUB    = The low-level unit activation state, values depend on unit type.
@echo(
  :.sy.lu.count
  @if defined .sy.all (@echo %.sy.cnt% loaded units listed.) else (@echo %.sy.cnt% loaded units listed. Pass --all to see loaded but inactive units, too.)
@echo To show all installed unit files use 'systemctl list-unit-files'.
@goto :eof

@rem sy.luf(): void
@rem   listServicesWithStartTypes(patternsIn.sy.units)
:.sy.luf
@set ".sy.mf="&@set ".sy.w=9"&@type NUL >"%.sy.tmp%.lst"
@call :.sy.types
  @if defined .sy.skip (@goto .sy.luf.out)
@setlocal EnableDelayedExpansion
@for /f "tokens=1,2" %%A in ('@call "%SystemRoot%\System32\sc.exe" query type^= service state^= all 2^>NUL ^| "%SystemRoot%\System32\findstr.exe" /b /c:"SERVICE_NAME:"') do @set ".svc.%%B=1"
@for /f "tokens=1,2,3" %%A in ('@call "%SystemRoot%\System32\reg.exe" query HKLM\SYSTEM\CurrentControlSet\Services /s /v Start 2^>NUL') do @(
  if "%%B" == "" (set ".k=%%A") else if "%%A" == "Start" (
    set ".n=!.k:*\Services\=!"&set /a ".v=%%C"&set ".f=static"
    if "!.v!" == "2" set ".f=enabled"
    if "!.v!" == "3" set ".f=disabled"
    if "!.v!" == "4" set ".f=masked"
    for /f "delims=" %%N in ("!.n!") do @if defined .svc.%%N >>"%.sy.tmp%.lst" echo(%%N.service#!.f!#
  )
)
@endlocal
  :.sy.luf.out
@call :.sy.filter
  @if "%.sy.cnt%" == "0" (@goto .sy.luf.foot)
  @if defined .sy.nol (@goto .sy.luf.rows)
@set ".sy.u=UNIT FILE"&@call :.sy.pad .sy.u %.sy.w% .sy.pu
@echo(%.sy.pu% STATE
  :.sy.luf.rows
@setlocal EnableDelayedExpansion
@set ".sp=                                                                                "
@for /f "usebackq tokens=1,2 delims=#" %%A in ("%.sy.tmp%.out") do @(set ".u=%%A!.sp!"&echo(!.u:~0,%.sy.w%! %%B)
@endlocal
  :.sy.luf.foot
  @if defined .sy.nol (@goto :eof)
  @if NOT "%.sy.cnt%" == "0" (@echo()
@echo %.sy.cnt% unit files listed.
@goto :eof

@rem sy.sys(): void
@rem   printStateOfTheSystem()
:.sy.sys
@call :.sy.scan
@set ".sy.cnt=0"&@set ".sy.run=0"&@set ".sy.bad=0"
@for /f %%N in ('@call "%SystemRoot%\System32\find.exe" /c /v "" ^<"%.sy.tmp%.lst"') do @set ".sy.cnt=%%N"
@for /f %%N in ('@call "%SystemRoot%\System32\find.exe" /c "#active#" ^<"%.sy.tmp%.lst"') do @set ".sy.run=%%N"
@for /f %%N in ('@call "%SystemRoot%\System32\find.exe" /c "#failed#failed#" ^<"%.sy.tmp%.lst"') do @set ".sy.bad=%%N"
@set ".sy.t=running"
  @if NOT "%.sy.bad%" == "0" (@set ".sy.t=degraded")
@echo(* %COMPUTERNAME%
@echo(    State: %.sy.t%
@echo(    Units: %.sy.cnt% loaded (%.sy.run% active)
@echo(     Jobs: 0 queued
@echo(   Failed: %.sy.bad% units
@goto :eof

@rem sy.status(word): void in env:.sy.rc
@rem   printStatusOfService(unitWord)
:.sy.status
  @if NOT defined .sy.first (@echo()
@set ".sy.first="
@call :.sy.norm %1
@call :.sy.query
  @if NOT defined .sy.found (@echo(Unit %.sy.u% could not be found.>&2&@set ".sy.rc=4"&@goto :eof)
@call :.sy.cfg
@set ".sy.mk=*"
  @if "%.sy.a%" == "failed" (@set ".sy.mk=x")
@for /f "tokens=1* delims==" %%A in ('@set .sy.dn 2^>NUL') do @if "%%A" == ".sy.dn" @echo(%.sy.mk% %.sy.u% - %%B
@for /f "tokens=1* delims==" %%A in ('@set .sy.bin 2^>NUL') do @if "%%A" == ".sy.bin" @echo(     Loaded: loaded (%%B; %.sy.f%; preset: n/a)
  @if NOT defined .sy.bin (@echo(     Loaded: loaded ^(%.sy.f%; preset: n/a^))
  @if "%.sy.a%" == "failed" (@echo(     Active: failed ^(Result: exit-code^)) else (@echo(     Active: %.sy.a% ^(%.sy.s%^))
  @if "%.sy.a%" == "failed" (@echo(   Main PID: ^(code=exited, status=%.sy.ex%^))
  @if "%.sy.pid%" == "0" (@goto .sy.status.rc)
@set ".sy.img=?"
@for /f "tokens=1 delims=," %%P in ('@call "%SystemRoot%\System32\tasklist.exe" /fi "PID eq %.sy.pid%" /fo csv /nh 2^>NUL') do @set ".sy.img=%%~P"
@echo(   Main PID: %.sy.pid% (%.sy.img%)
  :.sy.status.rc
  @if NOT "%.sy.a%" == "active" @if NOT "%.sy.rc%" == "4" (@set ".sy.rc=3")
@goto :eof

@rem sy.show(word): void
@rem   printPropertiesOfService(unitWord)
:.sy.show
  @if NOT defined .sy.first @if NOT defined .sy.val (@echo()
@set ".sy.first="
@for /f "delims==" %%V in ('@set .sy.P. 2^>NUL') do @set "%%V="
@call :.sy.norm %1
@call :.sy.query
@set ".sy.P.Id=%.sy.u%"&@set ".sy.P.Names=%.sy.u%"&@set ".sy.P.LoadState=not-found"
@set ".sy.P.ActiveState=%.sy.a%"&@set ".sy.P.SubState=%.sy.s%"
  @if NOT defined .sy.found (@goto .sy.show.out)
@call :.sy.cfg
@set ".sy.P.LoadState=loaded"&@set ".sy.P.UnitFileState=%.sy.f%"&@set ".sy.P.MainPID=%.sy.pid%"
@set ".sy.P.ExecMainStatus=%.sy.ex%"&@set ".sy.P.Result=success"
  @if "%.sy.a%" == "failed" (@set ".sy.P.Result=exit-code")
@for %%V in (dn:Description bin:ExecStart user:User) do @for /f "tokens=1,2 delims=:" %%A in ("%%V") do @for /f "tokens=1* delims==" %%X in ('@set .sy.%%A 2^>NUL') do @if "%%X" == ".sy.%%A" @set ".sy.P.%%B=%%Y"
  :.sy.show.out
@set ".sy.t=%.sy.props%"
  @if NOT defined .sy.t (@set ".sy.t=Id Names Description LoadState ActiveState SubState UnitFileState MainPID ExecMainStatus Result User ExecStart")
@for %%P in (%.sy.t%) do @call :.sy.prop %%P
@goto :eof
  :.sy.prop
@set ".sy.hit="
@for /f "tokens=1* delims==" %%A in ('@set .sy.P.%~1 2^>NUL') do @if /i "%%A" == ".sy.P.%~1" @set ".sy.hit=1"&@if defined .sy.val (@echo(%%B) else (@echo(%~1=%%B)
  @if defined .sy.hit (@goto :eof)
  @if defined .sy.val (@echo() else (@echo(%~1=)
@goto :eof

@rem sy.op(op, word): void in env:.sy.rc
@rem   startStopRestartOrReloadService(operation, unitWord)
:.sy.op
@set ".sy.op=%~1"
@call :.sy.norm %2
  @if /i "%~1" == "reload" (@goto .sy.op.reload)
  @if /i "%~1" == "start" (@goto .sy.op.start)
@"%SystemRoot%\System32\sc.exe" stop "%.sy.n%" >NUL 2>NUL
@set ".sy.e=%ERRORLEVEL%"
  @if "%.sy.e%" == "1062" (@set ".sy.e=0")
  @if NOT "%.sy.e%" == "0" (@goto .sy.op.fail)
@set ".sy.want=inactive"&@call :.sy.wait
  @if /i "%~1" == "stop" (@goto :eof)
  :.sy.op.start
@"%SystemRoot%\System32\sc.exe" start "%.sy.n%" >NUL 2>NUL
@set ".sy.e=%ERRORLEVEL%"
  @if "%.sy.e%" == "1056" (@set ".sy.e=0")
  @if NOT "%.sy.e%" == "0" (@set ".sy.op=start"&@goto .sy.op.fail)
@set ".sy.want=active"&@call :.sy.wait
  @if defined .sy.nb (@goto :eof)
  @if "%.sy.a%" == "active" (@goto :eof)
@echo(Job for %.sy.u% failed because the control process exited with error code.>&2
@echo(See "systemctl status %.sy.u%" and "journalctl -xeu %.sy.u%" for details.>&2
@set ".sy.rc=1"
@goto :eof
  :.sy.op.reload
@"%SystemRoot%\System32\sc.exe" control "%.sy.n%" paramchange >NUL 2>NUL
@set ".sy.e=%ERRORLEVEL%"
  @if "%.sy.e%" == "0" (@goto :eof)
  @if "%.sy.e%" == "1052" (@echo(Failed to reload %.sy.u%: Job type reload is not applicable for unit %.sy.u%.>&2&@set ".sy.rc=1"&@goto :eof)
  :.sy.op.fail
@call :.sy.why
@echo(Failed to %.sy.op% %.sy.u%: %.sy.m%>&2
  @if "%.sy.e%" == "1060" (@set ".sy.rc=5"&@goto :eof)
  @if NOT "%.sy.op%" == "start" (@set ".sy.rc=1"&@goto :eof)
@echo(See system logs and 'systemctl status %.sy.u%' for details.>&2
@set ".sy.rc=1"
@goto :eof

@rem sy.wait(): void in env:.sy.a .sy.s
@rem   pollStateUntilWantedOrThirtySeconds(stateIn.sy.want)
:.sy.wait
@set ".sy.k=0"
  :.sy.wait.next
@call :.sy.query
  @if defined .sy.nb (@goto :eof)
  @if "%.sy.a%" == "%.sy.want%" (@goto :eof)
  @if "%.sy.a%" == "failed" (@goto :eof)
  @if "%.sy.want%" == "active" @if "%.sy.a%" == "inactive" @if NOT "%.sy.k%" == "0" (@goto :eof)
  @if %.sy.k% GEQ 30 (@goto :eof)
@set /a ".sy.k+=1"
@"%SystemRoot%\System32\ping.exe" -n 2 127.0.0.1 >NUL 2>NUL
@goto .sy.wait.next

@rem sy.why(): S in env:.sy.m
@rem   reasonForServiceControlError(errorIn.sy.e)
:.sy.why
@set ".sy.m="
  @if "%.sy.e%" == "5" (@set ".sy.m=Access denied"&@goto :eof)
  @if "%.sy.e%" == "1060" (@set ".sy.m=Unit %.sy.u% not found."&@goto :eof)
  @if "%.sy.e%" == "1058" (@set ".sy.m=Unit %.sy.u% is masked."&@goto :eof)
@for /f "delims=" %%M in ('@call "%SystemRoot%\System32\net.exe" helpmsg %.sy.e% 2^>NUL') do @if NOT defined .sy.m @set ".sy.m=%%M"
  @if NOT defined .sy.m (@set ".sy.m=error %.sy.e%")
@goto :eof

@rem sy.cfgset(op, word): void in env:.sy.rc
@rem   changeStartTypeOfService(operation, unitWord)
:.sy.cfgset
@call :.sy.norm %2
@set ".sy.t=demand"
  @if /i "%~1" == "enable" (@set ".sy.t=auto")
  @if /i "%~1" == "mask" (@set ".sy.t=disabled")
@"%SystemRoot%\System32\sc.exe" config "%.sy.n%" start= %.sy.t% >NUL 2>NUL
@set ".sy.e=%ERRORLEVEL%"
  @if "%.sy.e%" == "0" (@goto .sy.cfgset.now)
@call :.sy.why
  @if "%.sy.e%" == "1060" (@set ".sy.m=Unit file %.sy.u% does not exist.")
@echo(Failed to %~1 unit: %.sy.m%>&2
@set ".sy.rc=1"
@goto :eof
  :.sy.cfgset.now
  @if NOT defined .sy.now (@goto :eof)
  @if /i "%~1" == "enable" (@call :.sy.op start %2&@goto :eof)
  @if /i "%~1" == "unmask" (@goto :eof)
@call :.sy.op stop %2
@goto :eof

@rem sy.is(op, word): void in env:.sy.rc
@rem   printAndTestStateOfService(isActiveIsFailedOrIsEnabled, unitWord)
:.sy.is
@call :.sy.norm %2
@call :.sy.query
  @if /i "%~1" == "is-enabled" (@goto .sy.is.enabled)
  @if NOT defined .sy.q (@echo(%.sy.a%)
  @if /i "%~1" == "is-active" @if "%.sy.a%" == "active" (@set ".sy.rc=0")
  @if /i "%~1" == "is-failed" @if "%.sy.a%" == "failed" (@set ".sy.rc=0")
@goto :eof
  :.sy.is.enabled
  @if NOT defined .sy.found (@echo(Failed to get unit file state for %.sy.u%: No such file or directory>&2&@goto :eof)
@call :.sy.cfg
  @if NOT defined .sy.q (@echo(%.sy.f%)
  @if "%.sy.f%" == "enabled" (@set ".sy.rc=0")
  @if "%.sy.f%" == "static" (@set ".sy.rc=0")
@goto :eof

@rem sy.pad(var, width, out): S in env:<out>
@rem   variablePaddedWithSpacesToWidth(variableName, width, outputName)
:.sy.pad
@call set "%~3=%%%~1%%                                                                                "
@call set "%~3=%%%~3:~0,%~2%%%"
@goto :eof

@rem sy.clean(): void
@rem   removeCommandVariables()
:.sy.clean
@for %%P in (.sy. argv[ argk[) do @for /f "delims==" %%V in ('@set %%P 2^>NUL') do @set "%%V="
@set "argc="
@goto :eof

@rem argp.parse(args...): goto main
@rem   parseCommandLineArgumentsInCallerFrame(commandLine)
:.argp.parse
@set ".argp.src=%~f0"&@set ".argp.name=%~n0"&@set ".argp.cli="
  @if NOT exist "%~f0" (@for %%E in (.cmd .bat) do @if exist "%~f0%%E" @set ".argp.src=%~f0%%E")
  :.argp.parse.init
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.begin
  @if defined .argp.err (@goto .argp.parse.fail)
  :.argp.parse.cap
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.cap.pre
@(
  @echo on
  @for %%# in (%%#) do rem # %1 #
) >"%.argp.tmp%"
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.cap.post
  @if defined .argp.end (@goto .argp.parse.run)
@shift /1
@goto .argp.parse.cap
  :.argp.parse.run
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.step
  @if defined .argp.err (@goto .argp.parse.fail)
  @if defined .argp.done (@goto .argp.parse.done)
@call :%.argp.hit%
  @if defined .argp.halt (@set ".argp.halt="&@goto .std.err.out)
@goto .argp.parse.run
  :.argp.parse.done
  @if defined .argp.cli (@echo(argc=%argc%&@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.clean&@set "ERRORLEVEL=0"&@goto .std.err.out)
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.clean
@goto main
  :.argp.parse.fail
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.fail.out
@goto .std.err.out

@rem argp.next(): void
@rem   returnFromHandlerToParser()
:.argp.next
@goto :eof

@rem argp.stop(): void in env:.argp.halt
@rem   endProgramFromHandler()
:.argp.stop
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.clean all
@set ".argp.halt=1"&@goto :eof

@rem argp.take(): goto .argp.ret
@rem   takeValueForHandler()
:.argp.take
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.pop
@goto %.argp.ret%

@rem argp.peek(): goto .argp.ret
@rem   lookAtNextWordForHandler()
:.argp.peek
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.look
@goto %.argp.ret%

@rem argp.need(): void in env:.argp.halt ERRORLEVEL
@rem   failForMissingValue()
:.argp.need
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.need.err
  :.argp.fail
@call "%~dp0..\..\.balib\argp\argp.cmd" :.argp.fail.out
@set ".argp.halt=1"&@goto :eof

@rem std.errOut(): N in env:ERRORLEVEL
@rem   returnFrozenErrorLevel()
:.std.err.out
  @set "ERRORLEVEL="&@call "%WinDir%\System32\cmd.exe" /D /K @exit /B %ERRORLEVEL%
