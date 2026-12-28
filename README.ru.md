[English](./README.md) | [Русский](./README.ru.md)

# LarpCode-termux

**LarpCode в Termux.** Комьюнити-форк OpenCode — с бесплатным безлимитным
AI-кодингом, Auto JB, персональными WARP/Tor-туннелями и бэкапами — нативно
на Android: **bionic-рантайм, ноль glibc, без root.**

Собрано transplant-методом, придуманным в
[Hope2333/opencode-termux](https://github.com/Hope2333/opencode-termux):
скомпилированный JavaScript LarpCode прививается на официальную
[Android-Bun](https://github.com/oven-sh/bun)-базу (v1.4.4 — ровно та версия
Bun, которой собирается LarpCode).

## Установка одной строкой

```bash
curl -fsSL https://raw.githubusercontent.com/Ludonist/LarpCode-termux/main/install.sh | sh
```

- Если в [Releases](../../releases) уже есть **готовый бинарник** — он
  скачивается, проверяется по SHA-256 и ставится (около минуты).
- Если нет — установщик **собирает прямо на устройстве**: качает официальный
  артефакт LarpCode + официальную Android-Bun-базу, запускает
  transplant-пайплайн (чистый Python, компилятор не нужен) и — поскольку
  сборка идёт на реальном устройстве — выполняет `larpcode --version` как
  финальный гейт.

Требования: Termux (F-Droid или GitHub), Android 9+ (API 28+), aarch64,
~600 МБ свободного места для готового бинарника (~1,2 ГБ для сборки на
устройстве), `pkg install python` для пути сборки.

## Статус

| Часть | Состояние | Примечания |
|---|---|---|
| Нативный bionic-бинарник (v1.1.1) | **работает (структурно верифицирован 10/10; execve-гейт на устройстве через install.sh)** | PIE aarch64, `/system/bin/linker64`, ~260 МБ |
| Установка одной строкой | работает | сначала готовый бинарник, при отсутствии — сборка на устройстве |
| WARP-хелперы | работают | wgcf 2.3.1 + wireproxy 1.1.3 + usque 5.0.0 — официальные статические arm64-сборки |
| Tor | работает | `pkg install tor` + `LARPCODE_TOR_BIN` |
| Интерактивный TUI | **экспериментально** | нужна подмена bionic `libopentui.so` — рецепт сборки на устройстве в [docs/tui.md](./docs/tui.md); headless-режимы (`serve`, `run`, `doctor`) надёжны |
| x86_64-телефоны | пока нет | android Bun имеет и x64-сборки; пайплайн пока aarch64-first |

## WARP / Tor на телефоне

LarpCode умеет гонять свои запросы через собственный туннель. Поставь хелперы
тех же версий, что пинит сам LarpCode (с проверкой SHA-256):

```bash
curl -fsSL https://raw.githubusercontent.com/Ludonist/LarpCode-termux/main/helpers/install-warp-helpers.sh | sh
```

Дальше внутри LarpCode: `larpcode egress mode warp` (или Настройки → Сеть).
В `helpers/README.md` — про Tor, xray-core (официальные android-arm64-сборки),
cloudflared (`pkg install cloudflared`) и альтернативы (WarpGo,
bash-warp-generator, WARP-UNLIMITED-ADVANCED и др.).

## Как это работает

LarpCode публикует glibc-бинарники, а Termux — bionic. Но LarpCode — это
Bun-скомпилированный standalone ELF: всё приложение лежит в секции `.bun`, и
Bun официально поставляет bionic-сборки под Android. Пайплайн извлекает
`.bun`-граф из официального артефакта (SHA-256 сверяется с
`config/larpcode.json`), прививает его на официальную базу
`bun-linux-aarch64-android` 1.4.4 (`revive_patch.py`, режим plain-offset) и
расширяет записываемый `PT_LOAD` — на выходе один нативный исполняемый файл,
который линкер Android запускает сам.

Подробнее: [docs/how-it-works.ru.md](./docs/how-it-works.ru.md) ·
гайд по сборке: [docs/build.md](./docs/build.md) ·
TUI: [docs/tui.md](./docs/tui.md)

## Верификация и честность

- **CI — evidence-only** (x86-раннер не может запустить aarch64 bionic PIE):
  он собирает бинарник и `report.json`/`verify.json`. Структурный гейт
  доказывает, что продукт совпадает со стоковой Android Bun **кроме 11
  пропатченных байт** плюс хэш-идентичный граф LarpCode.
- **Execve-гейт работает там, где можно**: сборка на устройстве обязана
  ответить `larpcode --version` правильной версией; готовый бинарник получает
  такой же smoke-тест при установке.
- Песочный прогон для 1.1.1: 10/10 структурных проверок PASS —
  [evidence/sandbox-1.1.1/](./evidence/sandbox-1.1.1/).
- Полная таблица границ: [docs/verification.md](./docs/verification.md) (EN).

## Поддерживаемые версии

| LarpCode | Артефакт проверен | Прогон пайплайна |
|---|---|---|
| 1.1.1 | sha256 ✓ (реестр + официальный SHA256SUMS) | песочный прогон, 10/10 PASS; в реестре помечен `verified` |
| 1.1.0 | sha256 ✓ | тот же section-формат; запуск: `make transplant VER=1.1.0` |
| 1.0.2 | sha256 ✓ | первый релиз с linux-arm64-артефактом; тот же пайплайн |

(v1.0.0 / v1.0.1 upstream выпустил только под Windows.) Новые релизы
upstream еженедельно ловит workflow `check-upstream` и заводит issue с
запросом на сборку.

## Сборка и релизы

```bash
make transplant VER=1.1.1      # скачать -> привить -> структурная проверка
make dist VER=1.1.1            # сформировать релизные ассеты + SHA256SUMS
```

GitHub Actions (*Build Native Android (transplant)*, запуск вручную) гоняет
тот же пайплайн и публикует `larpcode-android-<ver>-aarch64` + `.sha256` +
JSON-отчёты в релиз с тегом `android-v<ver>` — именно этот ассет скачивает
`install.sh`.

## Авторы и правовое

- Transplant-пайплайн, «хирургия» revive, рецепт сборки bionic OpenTUI и
  патчи: **[Hope2333/opencode-termux](https://github.com/Hope2333/opencode-termux)** (MIT) — адаптировано с благодарностью.
- Приложение: **[Tazmyan/LarpCode](https://github.com/Tazmyan/LarpCode)** (MIT) — комьюнити-форк
  [anomalyco/opencode](https://github.com/anomalyco/opencode).
- База рантайма: официальные Android-сборки **[oven-sh/bun](https://github.com/oven-sh/bun)** (MIT).

Независимый комьюнити-проект упаковки — **не аффилирован** с LarpCode,
OpenCode, Anomaly, Cloudflare и любым провайдером ИИ. Поставляется «как есть»
по [лицензии MIT](./LICENSE); ответственность за соблюдение условий всех
сервисов, к которым вы подключаетесь, — на вас. См. [NOTICE.md](./NOTICE.md).
