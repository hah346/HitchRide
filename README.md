# HitchRide · Passenger Mode

**0.1.0 preview · GTA VI single-player · VODKA / VISE 0.6.0 · English + Русский**

Ride with an NPC driver. Mark a road on the map to request a destination, or clear the waypoint for a free cruise. You can update the route, change pace and request a temporary stop from the passenger seat.

> Experimental. Compiled and tested with 25 simulated cases. No in-game test yet. NPC behavior, route following, input conflicts and HUD rendering remain unverified.

## Install

1. Close the game. This preview targets [VISE](https://github.com/letilav0/VISE) 0.6.0 with Luau enabled on game build 1.0.2.1.
2. [Download the installation ZIP](./HitchRide-0.1.0.zip). Put **only HitchRide.luau** into the scripts folder next to vise_core.dll. Keep tests.luau out of the game.
3. In free roam, stand within 5.5 m of a stopped civilian car with a driver. Put a waypoint on a nearby road. Press H once. The script checks the closest car and up to three passenger seats.
4. To uninstall, close the game and remove HitchRide.luau.

| Action | Keyboard | Xbox / Moonlight |
| --- | --- | --- |
| Board or refresh route | H | Hold L3 + D-pad Right |
| Request a temporary stop | J | L3 + Down |
| Cycle Relaxed / Normal / Fast | K | L3 + Up |
| Switch English / Russian | F7 | L3 + Left |

Russian is the default. Set local russian = false near the top of the script for English on startup. Wait until fully stopped and use the game's normal exit control. Original game bindings stay active.

## Limits and feedback

The script stops sending commands when it detects a mission, driver change or player exit. A previously issued NPC task may continue. Changing the marker requires pressing H again. The mod does not guarantee that drivers will wait or follow a route.

For bug reports, include the game, VODKA and VISE versions, input device, whether a waypoint was active and the relevant [HitchRide] lines from vise.log. Remove personal paths before sharing.

## Offline tests

Install the Luau CLI (tested with 0.750) and put luau, luau-compile and luau-analyze on PATH. Run check.ps1 from PowerShell. The test suite injects the script into a mock VISE runtime. It never starts the game.

## Русский
# HitchRide 0.1.0 · прототип для VISE 0.6.0
Только одиночный свободный режим, сборка 1.0.2.1. В игре пока не проверено.

Скопируй только HitchRide.luau в scripts рядом с vise_core.dll (файл должен оказаться в scripts/HitchRide.luau). Для удаления при закрытой игре вынеси этот файл из scripts. Русский включён по умолчанию, для английского поставь local russian = false.

Поставь метку на ближайшей дороге и встань у пассажирской двери остановившейся гражданской машины с водителем. Без метки запрашивается прогулка. Скрипт рассматривает только ближайшее авто и первые три пассажирских места. Если рядом пустая машина, перейди ближе к другой.

| Действие | Клавиша | Геймпад / Moonlight |
|---|---|---|
| Сесть или обновить маршрут | H | Зажать левый стик как кнопку (L3) и нажать вправо на крестовине |
| Попросить остановиться | J | L3 + вниз |
| Сменить заданную скорость | K | L3 + вверх |

Дождись полной остановки и выйди штатной кнопкой игры. Остановка временная. Смена метки сама по себе не меняет задание, нажми H. Мод не блокирует штатную реакцию на кнопки. Если водитель уехал или игра отменила посадку, попробуй другую машину. После посадки проверяются водитель и место пассажира. При обнаружении миссии скрипт перестаёт посылать команды, уже выданную задачу NPC не отменяет.

Для диагностики ищи [HitchRide] в vise.log. Автономные тесты моделируют VISE и не проверяют поведение NPC, маршрутизацию, фактическую раскладку или отображение шрифта в игре.

F7 или L3 + влево переключает язык до перезагрузки скрипта.


