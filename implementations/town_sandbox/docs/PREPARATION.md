# Подготовка Town Sandbox для Linux x86-64

Рабочий каталог для всех команд — `implementations/town_sandbox` от корня репозитория. Этот документ описывает подготовку. Для игры см. [запуск Lindenkai](../README.md).

## Зафиксированное окружение

Arch Linux rolling, ядро 7.3.6-arch1-1, Ryzen 7 4700U, встроенная AMD Renoir, amdgpu, Mesa 26.3.3, OpenGL 4.6 Compatibility. Hyprland / Wayland, дисплей 1920×1080, графические проверки Godot через XWayland. При аудите доступно около 2,7 ГиБ из 14 ГиБ RAM и 293 ГиБ на разделе, swap почти полон. Запускать тяжёлые проверки по очереди. Системный Godot 4.8 не заменяется. Используются Python 3.14.10, uv 0.12.5, Git 2.98.0, gh 2.108.0, Codex CLI 0.180.0. Системные программы в `/usr/bin`, uv в `~/.local/bin`. Для установки также нужны Bash, curl, tar с xz, unzip и sha256sum.

| Архив | Источник и независимая сверка | SHA-256 |
| --- | --- | --- |
| [Godot_v4.7.1-stable_linux.x86_64.zip](https://github.com/godotengine/godot-builds/releases/download/4.7.1-stable/Godot_v4.7.1-stable_linux.x86_64.zip) | [Godot Standard 4.7.1, a13da4feb](https://godotengine.org/download/archive/4.7.1-stable/), [digest релиза](https://api.github.com/repos/godotengine/godot-builds/releases/tags/4.7.1-stable) | `c7ff14fd28472c8d4f193043de30278dcf7e5241a1dcf7566b02e27addaa33ba` |
| [Godot_v4.7.1-stable_export_templates.tpz](https://github.com/godotengine/godot-builds/releases/download/4.7.1-stable/Godot_v4.7.1-stable_export_templates.tpz) | [digest релиза](https://api.github.com/repos/godotengine/godot-builds/releases/tags/4.7.1-stable), только Linux x86-64 Standard | `86409db6200b6f8fd3230989c2d2002851f3dd18acf11d7bdbafddf5a0dd0f72` |
| [blender-4.5.18-linux-x64.tar.xz](https://download.blender.org/release/Blender4.5/blender-4.5.18-linux-x64.tar.xz) | [Blender 4.5.18 LTS, 4b433dc91dcc](https://download.blender.org/release/Blender4.5/blender-4.5.18.sha256) | `1109ac2261edee8d1074283ddefc6f150a7590e1d6c73ac00144ce64cc81ffad` |

Загрузки находятся в `.local/tools/`. Исполняемые файлы — `.local/tools/Godot_v4.7.1-stable_linux.x86_64` и `.local/tools/blender-4.5.18-linux-x64/blender`. Можно задать `TOWN_GODOT` и `TOWN_BLENDER` абсолютными путями. Шаблоны в `.local/data/godot/export_templates/4.7.1.stable/`. Лаунчер задаёт отдельные каталоги данных, настроек и кеша Godot. Исходный F5 остаётся за общежитием.

## Подключение

На подготовленном ноутбуке из этого каталога запустить `./town serve` в отдельном терминале, если сервис ещё не работает. Для проверки готовности выполнить **одну команду** `./town preflight`. Она расходует один запрос выбранной модели. Требуется строка `PASS preflight`. Остановить сервис можно Ctrl+C в его терминале. Обычный перезапуск не требует входа.

Для чистой установки сначала выполнить следующие команды.

```bash
python3 -m venv --without-pip .local/venv
uv pip sync --only-binary :all: --python .local/venv/bin/python bridge/requirements.txt
./town login
./town serve
```

Войти самостоятельно в системном браузере и разрешить ChatGPT plan usage. Во втором терминале открыть тот же каталог и выбрать точный slug из текущего каталога. Ниже выбран вариант, проверенный при подготовке.

```bash
./town models
./town select gpt-6.3-astra
./town status
./town preflight
./town probes
```

`probes` — четыре дополнительных проверки ролей, отрицания и количества. Для регулярного preflight они не нужны. Сервис принимает короткий немецкий текст, проверяет схему и терминальное событие. Нет доступа к инструментам, игровым эффектам, произвольным инструкциям или другому провайдеру. Смысловая схема ограничена диагностикой этапа A. Данные профиля в `~/.config/language-life-sim-town/` (0700, файлы 0600) общие для checkout одного пользователя. Godot читает только `session.json` с адресом loopback и временным ключом. Не выводить содержимое файлов. Регистрация независима от Codex и Reader. Токены защищены правами Linux, не шифруются отдельным паролем.

Согласован разумный расход действующей подписки без числового лимита со стороны клиента. Нет покупок, настройки расходов, повторной отправки игрового текста или перехода на платный API. Каталог допускает один повтор через секунду при временном сбое. `./town cancel` отменяет текущую пробу на клиенте при обработке потока, уже отправленный запрос может учитываться. После лимита или отказа в доступе проверить [управление использованием ChatGPT](https://chatgpt.com/settings/usage). Остановить сервис перед `./town resume` после устранения ограничения, `./town login` при необходимости повторного согласия либо `./town disconnect` для отзыва сеанса. Если удалённый отзыв не подтверждён, отключить приложение в настройках ChatGPT. Не запускать повторные входы автоматически.

Обновление выполняется по запросу в последние пять минут срока действия, с соблюдением earliest_refresh_at. Файловая блокировка не допускает второй процесс, замена профиля атомарна. Если исход запроса обновления неизвестен, повторное использование прежнего refresh token заблокировано. `./town refresh` предназначен только для явной диагностики в разрешённое провайдером время. Проверки без интернета — `.local/venv/bin/python bridge/test_service.py`.

Независимая реализация по публичным контрактам [регистрации](https://developers.openai.com/siwc/token-sharing-open-source/sign-in), [сессий](https://developers.openai.com/siwc/token-sharing-open-source/profiles-and-sessions), [inference](https://developers.openai.com/siwc/token-sharing-open-source/models-and-inference) и [ошибок](https://developers.openai.com/siwc/token-sharing-open-source/errors-and-recovery). Для сравнения поведения проверена ревизия Lesefluss `e4ffc4f6240a4560363ba8b0c5eb7558e7795c02`. Приватный код и данные не включены.

## Графическая диагностика

После проверки подключения на чистой установке выполнить `tools/prepare`. Этот скрипт устанавливает инструменты в пользовательскую папку и воспроизводит `.local/probe.blend` и `.local/probe.glb` по [исходнику](../tools/object.py). Повторное создание объекта — `tools/blender --background --python-exit-code 1 --python tools/object.py`. Открыть в Blender — `tools/blender .local/probe.blend`.

```bash
tools/engine --headless --path ../.. --import
tools/engine --headless --path ../.. --script res://implementations/town_sandbox/tools/springs.gd
tools/engine --display-driver x11 --path ../.. --script res://implementations/town_sandbox/tools/visual_check.gd
tools/engine --display-driver x11 --path ../.. res://implementations/town_sandbox/diagnostic/probe.tscn
tools/export-diagnostic
.local/export/probe.x86_64 --display-driver x11 -- --live
```

Флаг `-- --live` расходует один запрос, без него отображается только объект. Для автоматического завершения с кадром задать абсолютный путь PNG в `TOWN_CAPTURE` и добавить `--check` после разделителя `--`. Экспорт идёт из временной папки с разрешённым списком из одной сцены, её скрипта и GLB. Для проверки резервных моделей добавить `-- --fallback` к visual_check. Редактор открывается через `tools/engine --display-driver x11 --editor --path ../..`. Импорт может локально переписать пути кеша в пяти файлах .import общежития, редактор также убирает пустую строку project.godot. Проверять diff и не включать эти изменения в коммит варианта.

## Ресурсы

- База `c2b2b8e5c716bfec1591746edf41a27f357acda8`. [Происхождение](../../../assets/PROVENANCE.md) и [лицензия A](../../../assets/characters/ANNA_LICENSE.md). VRoid Project, VRM 0.0, AvatarSample_A (`assets/characters/anna.vrm`) и AvatarSample_C (`assets/characters/fallback.vrm`) — общие разрешённые модели. Сохранять метаданные. C служит заменой при отсутствии запрошенного файла.
- Дополнительный [AvatarSample_B](https://hub.vroid.com/en/characters/7939147878897061040/models/2292219474373673889), VRoid Project, VRM 0.0, профиль B — `local_models/b.vrm`, **local_only** в этом варианте. Источник копии — [PR #63, модель и условия](https://github.com/ExecBit/language-life-sim/blob/9974b96929ce2de633f43e2a3914bb574a9d7fc9/implementations/communication_lab/assets/characters/AVATAR_SAMPLE_B_LICENSE.md). [Условия VRoid](https://vroid.pixiv.help/hc/en-us/articles/4402394424089-VRoidPreset-A-Z). Для чистого checkout достаточно A и C. Визуальный профиль не содержит игровых данных.
- Анимации Motifect, [Locomotion](https://motifect.itch.io/motifect-locomotion-motion-pack), [Daily Life](https://motifect.itch.io/motifect-daily-life-motion-pack), [Emotes & Social](https://motifect.itch.io/motifect-emotes-social-motion-pack). Используются внутри проекта, без отдельной раздачи сырого набора. Общий риг drink_from_cup, idle_neutral, walk_forward, wave_hello, talk_animate_hands, point_at_opponent, bow_greeting. [Локальные контрольные суммы файлов](resources.sha256) проверяются из корня репозитория через `sha256sum -c implementations/town_sandbox/docs/resources.sha256`. Это идентификация файлов из Git.
- Адаптированы отдельные файлы того же проекта `game/characters/{lab_npc_visual,lab_mirror_retarget,semantic_bone_resolver}.gd` из Communication Lab `9974b96929ce2de633f43e2a3914bb574a9d7fc9`. Импорта других реализаций во время работы нет. Для VRM 0, импортированных без контроллера волос, штатный парсер VRM 2.5.9 готовит отдельный локальный кеш по SHA-256. Повторить springs.gd после замены моделей. Импорты, производные, снимки, сборка и журналы остаются вне Git. Проверка не даёт разрешения публиковать личную сборку.

## Состав Lindenkai до перепланировки

Историческая запись для 4d0272b. Обновлённый [состав двубережного города](ART.md) включает личные профили, лицензии и исходники архитектуры.

| Составляющая | Происхождение и режим |
| --- | --- |
| `visual/quay.gd`, `game/plan.gd`, текст, задания и короткие звуки действий | Оригинальные материалы варианта, публикуется исходный код. Здания, мебель, товары, головные уборы и гавань заданы в 3D из примитивов Godot. Музыки нет |
| Игрок, raycast, BasicInteraction и слоты предметов | Общее дерево Cogito 533e773e, MIT и отдельные уведомления поставщиков в addons. Не менялось |
| Composer и адаптер персонажей | Внутрипроектная адаптация из PR #63, 9974b969. Сохраняются условия исходного проекта и авторство. Отдельная лицензия на внешнее переиздание не предоставляется. Код, лексика и состояние корабля во время игры не загружаются |
| Модель, схема и Python-клиент | Игровая реализация в этом варианте. Lesefluss не входит в поставку. В PCK нет клиента Python, профиля или токенов |
| Персонажи и анимация | Профили A/C и Motifect из общих assets по условиям выше. B опционален и local_only. Привязка в Quay.PROFILES. В экспорт идут idle, риг, приветствие, разговор и благодарность. Ходьба и указание проверялись отдельно в A |
| Личные файлы | `local_models/`, `.local/`, сценовые кеши волос, сборки и отчёты запуска исключены из Git. В репозитории нет нового бинарного пакета |

В сборке используются только отслеживаемые Git файлы addons, перечисленные модели и клипы, настройки проекта, игровой код и изолированная проверка запуска. Три иконки редактора VRM в этой ревизии являются указателями LFS. Для них только во временном проекте создаются простые геометрические значки. Экспорт не является публичным релизом.
