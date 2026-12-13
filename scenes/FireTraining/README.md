# Пожаротушение, кабинет 105

Руки и текстура кожи взяты из [fps arms (rigged only)](https://opengameart.org/content/fps-arms-rigged-only), автор para, CC0.
Из правой руки создан отдельный меш с фиксированным хватом. Для левой используется отражение.
Для повторной подготовки распакуйте FPS ARMS RIG 1.blend и new_diff.png в .godot.
Из корня проекта запустите Blender 5.3 с аргументами
`-b --factory-startup --disable-autoexec ".godot/FPS ARMS RIG 1.blend" --python tools/pose_grip.py`.

Кабинет использует исходную карту cabinet_2.lmbake без привязки к подвижной двери.
Для повторного расчёта освещения коридора выполните из корня проекта
`godot --headless --script tools/bake_training.gd` и затем `godot --headless --import`.
Скрипт строит UV2 из floor.res, вычисляет прямой свет и затенение по геометрии этажа.
Файлы floor_lit.res, light.res и corridor.exr образуют единый комплект.
После переработки геометрии здания сначала выполните tools/build_training_floor.gd.
Проверка сценария запускается командой `godot --headless --script tools/test_fire.gd`.
