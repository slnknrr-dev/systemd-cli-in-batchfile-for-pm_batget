# systemd

systemctl и journalctl для Windows: службы и журналы событий так, как их показывает systemd.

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

Юнит `NAME.service` — это служба Windows `NAME`, `.service` можно не писать. Всё читается и меняется через `sc.exe`, `reg.exe` и `wevtutil.exe`, которые есть в любой Windows.

Пакет [banix](https://github.com/slnknrr-dev/banix-system-in-batchfile-for-sysadmin) — Unix-подобного окружения для Windows на batch.

## systemctl

| команда | Windows |
|---|---|
| `list-units [ШАБЛОН...]` | работающие и упавшие службы; `--all` добавляет остановленные, `--state=СОСТОЯНИЕ` и `--failed` фильтруют |
| `list-unit-files [ШАБЛОН...]` | все службы с типом запуска |
| `status [ЮНИТ...]` | отображаемое имя, командная строка, тип запуска, состояние и процесс; без юнита — сводка по системе |
| `show ЮНИТ...` | `Id`, `Description`, `LoadState`, `ActiveState`, `SubState`, `UnitFileState`, `MainPID`, `ExecMainStatus`, `Result`, `User`, `ExecStart`; `-p ИМЯ` и `--value` |
| `start`, `stop`, `restart` | `sc start` и `sc stop`, затем до 30 секунд ожидания нового состояния; `--no-block` не ждёт |
| `reload` | управляющий код `paramchange`, для служб, которые его принимают |
| `enable`, `disable`, `mask`, `unmask` | тип запуска «Автоматически», «Вручную», «Отключена», «Вручную»; `--now` ещё и запускает или останавливает |
| `is-active`, `is-enabled`, `is-failed` | печатают состояние; коды выхода как в systemd |
| `daemon-reload` | принимается, ничего не делает |
| `reboot`, `poweroff`, `halt` | `shutdown /r` или `shutdown /s`, сразу |

Состояния: «Работает» — `active (running)`, «Остановлена» — `inactive (dead)`, «Остановлена» с кодом выхода не 0 и не 1077 — `failed`, запуск — `activating`, остановка — `deactivating`. Типы запуска: «Автоматически» — `enabled`, «Вручную» — `disabled`, «Отключена» — `masked`, Boot и System — `static`.

Коды выхода как в systemd: `status` даёт 3 для неработающей службы и 4 для несуществующей, `start` неизвестного юнита — 5. Чтобы менять службы, нужна консоль с правами администратора; иначе ошибка `Access denied`.

## journalctl

Читает журналы System и Application, сливает их по времени и печатает как journal: `Dec 03 19:07:23 HOST Source[pid]: сообщение`, в местном времени.

| опция | Windows |
|---|---|
| `-u ЮНИТ` | события службы: её собственного источника и те, что о ней пишет диспетчер служб |
| `-t ИСТОЧНИК` | события одного источника (провайдера) |
| `-p ПРИОРИТЕТ` | Critical — `crit`, Error — `err`, Warning — `warning`, Information — `info`, Verbose — `debug`; диапазоны вида `err..warning` |
| `-k`, `--system` | только журнал System |
| `-b` | с последнего запуска Windows (событие 12 Kernel-General) |
| `-S`, `-U` | `--since` и `--until`: `ГГГГ-ММ-ДД [ЧЧ:ММ[:СС]]`, `ЧЧ:ММ`, `today`, `yesterday`, `-1h`, `"2 days ago"` |
| `-n N`, `-r`, `-e`, `-g ШАБЛОН` | последние записи, новые сначала, последние 1000, сообщения по регулярному выражению |
| `-o ФОРМАТ` | `short`, `short-iso`, `short-precise`, `short-full`, `cat`, `json` (с `WINDOWS_EVENT_ID` и `WINDOWS_LOG`) |

Условия `_SYSTEMD_UNIT=`, `SYSLOG_IDENTIFIER=` и `PRIORITY=` работают как `-u`, `-t` и `-p`.

## Ограничения

- cmd делит аргументы по `,` `;` `=`: `--state=failed` работает, а `-p A,B` — это два аргумента; пишите `-p A -p B`.
- `list-unit-files` читает типы запуска всех драйверов и служб из реестра и работает несколько секунд.
- Нет `journalctl -f` (слежения) и списка загрузок. Символы, которых нет в кодовой странице консоли, печатаются как `?`.
- journalctl — batch-файл, который запускает свою часть на JScript через `cscript`.

## Установка

```bat
batget install systemd
```

## Состояние

Работает. Тесты из `test/` гоняются в CI на модульных командах и на собранных `.bat`.

## Лицензия

MIT, см. [LICENSE.md](LICENSE.md). English: [README.md](README.md).

[argp]: https://github.com/slnknrr-dev/argp-lib-in-batchfile-for-pm_batget
