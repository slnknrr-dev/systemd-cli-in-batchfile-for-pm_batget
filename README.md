# systemd

systemctl and journalctl for Windows: services and event logs the way systemd shows them.

| field | value |
|---|---|
| kind | cli |
| version | 0.1.0 |
| category | system |
| bin | `journalctl` `systemctl` |
| depends | [argp][] |
| license | MIT |

```bat
systemctl status EventLog
systemctl list-units --failed
systemctl enable --now sshd
journalctl -u wuauserv -n 20
journalctl -p err -b
journalctl --since "1 hour ago" -o short-iso
```

A unit `NAME.service` is the Windows service `NAME`, and `.service` may be left out. Everything is read and changed through `sc.exe`, `reg.exe` and `wevtutil.exe`, which every Windows has.

A package of [banix](https://github.com/slnknrr-dev/banix-system-in-batchfile-for-sysadmin), a Unix-like userland for Windows written in batch.

## systemctl

| command | Windows |
|---|---|
| `list-units [PATTERN...]` | running and failed services; `--all` adds the stopped ones, `--state=STATE` and `--failed` filter |
| `list-unit-files [PATTERN...]` | every service with its start type |
| `status [UNIT...]` | display name, command line, start type, state and process; with no unit, a summary of the system |
| `show UNIT...` | `Id`, `Description`, `LoadState`, `ActiveState`, `SubState`, `UnitFileState`, `MainPID`, `ExecMainStatus`, `Result`, `User`, `ExecStart`; `-p NAME` and `--value` |
| `start`, `stop`, `restart` | `sc start` and `sc stop`, then wait up to 30 seconds for the new state; `--no-block` does not wait |
| `reload` | the control code `paramchange`, for services that accept it |
| `enable`, `disable`, `mask`, `unmask` | start type Automatic, Manual, Disabled, Manual; `--now` also starts or stops |
| `is-active`, `is-enabled`, `is-failed` | print the state; exit codes as in systemd |
| `daemon-reload` | accepted, does nothing |
| `reboot`, `poweroff`, `halt` | `shutdown /r` or `shutdown /s`, at once |

States: Running is `active (running)`, Stopped is `inactive (dead)`, Stopped with an exit code other than 0 and 1077 is `failed`, Start Pending is `activating`, Stop Pending is `deactivating`. Start types: Automatic is `enabled`, Manual is `disabled`, Disabled is `masked`, Boot and System are `static`.

Exit codes follow systemd: `status` gives 3 for a service that is not running and 4 for no such unit, `start` of an unknown unit gives 5. Changing services needs an elevated console; otherwise the error is `Access denied`.

## journalctl

Reads the System and Application logs, merged in time order, and prints them like the journal: `Dec 03 19:07:23 HOST Source[pid]: message`, in local time.

| option | Windows |
|---|---|
| `-u UNIT` | events of the service: those of its own event source and those the Service Control Manager writes about it |
| `-t SOURCE` | events of one event source (provider) |
| `-p PRIORITY` | Critical is `crit`, Error is `err`, Warning is `warning`, Information is `info`, Verbose is `debug`; ranges like `err..warning` |
| `-k`, `--system` | the System log only |
| `-b` | since the last start of Windows (Kernel-General event 12) |
| `-S`, `-U` | `--since` and `--until`: `YYYY-MM-DD [HH:MM[:SS]]`, `HH:MM`, `today`, `yesterday`, `-1h`, `"2 days ago"` |
| `-n N`, `-r`, `-e`, `-g PATTERN` | the last entries, newest first, the last 1000, messages matching a regular expression |
| `-o FORMAT` | `short`, `short-iso`, `short-precise`, `short-full`, `cat`, `json` (with `WINDOWS_EVENT_ID` and `WINDOWS_LOG`) |

Matches `_SYSTEMD_UNIT=`, `SYSLOG_IDENTIFIER=` and `PRIORITY=` work as `-u`, `-t` and `-p`.

## Limitations

- cmd splits arguments at `,` `;` `=`: `--state=failed` works, but `-p A,B` is two arguments; write `-p A -p B`.
- `list-unit-files` reads the start types of every driver and service from the registry and takes several seconds.
- `journalctl -f` (follow) and the boot list are not there. Characters the console code page cannot show print as `?`.
- journalctl is a batch file that runs its own JScript part with `cscript`.

## Install

```bat
batget install systemd
```

## Status

Works. Tests in `test/` run in CI against the modular commands and the built `.bat` files.

## License

MIT, see [LICENSE.md](LICENSE.md). По-русски: [README_RU.md](README_RU.md).

[argp]: https://github.com/slnknrr-dev/argp-lib-in-batchfile-for-pm_batget
