# Lindenkai · два берега

Дом и школа стоят в глубине Липового двора. На востоке за северным мостом открываются стеклянная оранжерея и пекарня. От них ремесленная улица ведёт к лавке и столярной. Выйти к морю можно вдоль канала или вокруг квартала через западный переулок. Второй мост у рынка сокращает дорогу к кафе, таможне и собственному делу у причала. У главных улиц есть поперечные связи. Маяк отмечает юг.

Характер города — балтийский порт в конце лета. Ориентиры для масштаба и ритма фасадов — [набережная Люнебурга](https://commons.wikimedia.org/wiki/Category:Alter_Hafen_(L%C3%BCneburg)) и [ганзейские фронтоны Любека](https://commons.wikimedia.org/wiki/Category:Buildings_in_L%C3%BCbeck). Используем собственные силуэты. Кирпич, тёплая штукатурка, черепица, сланец и медь, блики на канале, тёмные рамы и светлые откосы. Ищем мягкие тени и небольшие цветовые контрасты рядом с лицами. На улице важнее силуэт и характер входа, в помещении — свет из окон, форма рабочего места и предметы на расстоянии вытянутой руки.

Для меню и карты — чернила, бумага, эмалевые акценты вывесок, морская навигация. Служебные сведения убираем из поля зрения. Прежняя версия выдавала весь маршрут с одной площади, почти все здания имели одинаковый открытый фасад, у школы подсказка загораживала стол, постоянный список клавиш отвлекал от мира. Отдельно проверяем ракурс с порога, вид через канал, тёмную часть помещения, порт на закате и поведение вблизи собеседника.

## Материалы и происхождение

Собственная архитектура, масштаб в метрах. Из каталога варианта запустить `TMPDIR="$PWD/.local/tmp" tools/blender -b -t 2 --python-exit-code 1 -P tools/architecture.py`. Вход — размеры из `data/atlas.gd`, выход — 11 отдельных GLB в `art/`. Фасады собраны вручную из общих модулей, палитра записана в вершинах. Процедурные материалы фасадов, мощения, настилов и воды лежат в `visual/`. Сцена и мини-карта используют одни координаты. Публикация этих исходников допустима.

Реквизит в `art/props` — выборка моделей **Kenney**, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). [Зеркало файлов](https://github.com/Hidencod/tge-assets/tree/910146fb1a9e598f9eafd3bf0fa6ef8294d5f693/packs), имена по источнику. `*_colormap.png` извлечены импортёром Godot из самих GLB. Для повторного импорта оставлены настройки импорта. Масштаб, ориентация и цвет применяются при расстановке. Наборы и файлы приведены ниже.

- [furniture](https://kenney.nl/assets/furniture-kit) — bedsingle, bench, benchcushion, bookcaseopen, bookcaseclosedwide, books, cabinetbeddrawer, chair, chaircushion, coatrackstanding, desk, kitchencabinet, kitchencabinetupper, kitchencoffeemachine, kitchensink, lamproundfloor, lamproundtable, loungechair, loungesofa, pottedplant, rugrectangle, sidetabledrawers, table, tablecoffee, tableround, tablecloth.
- [food](https://kenney.nl/assets/food-kit) — apple, barrel, bag, bowl, cake, cheese, croissant, cup-coffee, cutting-board, egg, fish, honey, loaf, loaf-round, loaf-baguette, mug, pie, pear, plate-dinner, cooking-spoon.
- [nature](https://kenney.nl/assets/nature-kit) — tree-detailed, tree-detailed-fall, tree-oak, tree-oak-dark, tree-pinerounda, rock-largea, rock-largec, grass-leafs, flower-reda, flower-purplea, flower-yellowb, crops-wheatstageb.
- [fantasy-town](https://kenney.nl/assets/fantasy-town-kit) — cart-high, fountain-round-detail, hedge, lantern.
- [watercraft](https://kenney.nl/assets/watercraft-kit) — boat-fishing-small, boat-sail-a, boat-sail-b, boat-row-large, buoy.
- [survival](https://kenney.nl/assets/survival-kit) — barrel-open, box, box-open, chest, tool-axe, tool-hammer, tool-shovel, tree-log.

## Личные профили

Связь между жителем и профилем задаётся в `data/town.gd`. Роли, инвентарь и сохранение не используют пути к аватарам. Исходные A (Ida), C (Ben), личная B (Nika) — образцы VRoid Studio от pixiv из предыдущей поставки. Для остальных используются [образцы VRoid Studio Beta](https://github.com/madjin/vrm-samples/tree/e16eb187100149a315ad92c3c9968f1d5baa6c7d/vroid/beta). [Условия использования образцов](https://vroid.pixiv.help/hc/en-us/articles/4402614652569-Do-VRoid-Studio-s-sample-models-come-with-conditions-of-use). Для пяти дополнительных файлов поля VRM указывают Everyone и CC0, поле индивидуального автора пустое. В этом варианте все дополнительные модели, B, контроллеры, изображения с ними и персональный экспорт имеют режим **local_only**. Не публиковать. В репозитории хранятся лишь привязки и адаптеры.

| Житель | Файл в игнорируемом local_models |
| --- | --- |
| Leni | HairSample_Female.vrm |
| Tom | HairSample_Male.vrm |
| Mila | Victoria_Rubin.vrm |
| Pia | Sendagaya_Shino.vrm |
| Otto | Sakurada_Fumiriya.vrm |
| Nika | b.vrm |

При замене совместимой VRM 0 проверить метаданные и набор каналов, переимпортировать и пересобрать локальный кеш по инструкции подготовки. Не переносить цветовые и мимические индексы автоматически на неизвестный профиль. Отсутствующий файл использует C. Контрольная сборка `tools/build --fallback` намеренно не включает личные профили. Движения из общей библиотеки Motifect, явный список в `tools/build`. `tools/engine --path ../.. --script res://implementations/town_sandbox/tools/cast.gd` пишет ряд без подписей и фазы движений в существующий каталог `.local/review`. В самой игре проверять с порога, на подходе, рядом с предметами и в разговоре.
