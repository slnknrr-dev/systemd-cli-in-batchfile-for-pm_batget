# systemd

systemctl для Windows: службы так, как их показывает systemd, на batch.

| field | value |
|---|---|
| kind | cli |
| version | 0.2.0 |
| category | system |
| bin | `systemctl` |
| depends | [argp][] |
| license | MIT |

```bat
systemctl status EventLog
systemctl list-units --failed
systemctl enable --now sshd
```

Юнит `NAME.service` — это служба Windows `NAME`, `.service` можно не писать. Всё читается и меняется через `sc.exe` и `reg.exe`, которые есть в любой Windows. Журналы событий — это `journalctl` из [journald][], на JScript; до 0.1.0 он входил в этот пакет.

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

## Ограничения

- cmd делит аргументы по `,` `;` `=`: `--state=failed` работает, а `-p A,B` — это два аргумента; пишите `-p A -p B`.
- `list-unit-files` читает типы запуска всех драйверов и служб из реестра и работает несколько секунд.

## Установка

```bat
batget install systemd
```

## Состояние

Работает. Тесты из `test/` гоняются в CI на модульных командах и на собранных `.bat`.

## Лицензия

MIT, см. [LICENSE.md](LICENSE.md). English: [README.md](README.md).

[argp]: https://github.com/slnknrr-dev/argp-lib-in-batchfile-for-pm_batget
[journald]: https://github.com/slnknrr-dev/journald-cli-in-jscript-for-pm_batget
