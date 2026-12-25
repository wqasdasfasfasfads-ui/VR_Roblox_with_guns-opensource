# VR Kit (Roblox)

VR-набір для Roblox: зброя з перезарядкою, гранати, хапання предметів і NPC.

## Що тут є
- `model/vrkit.rbxm` — модель для Roblox Studio (скрипти, зброя, деталі)
- `src/` — код скриптів окремими файлами
- `structure.txt` — дерево об'єктів

## Як встановити
1. У Roblox Studio: правою кнопкою по Workspace → Insert from File → `model/vrkit.rbxm`.
2. Перенесіть вміст папок із `VRKIT` у відповідні сервіси:

| Папка в моделі | Куди |
|---|---|
| Workspace | Workspace |
| ReplicationStorage | ReplicatedStorage |
| Serverscriptservice | ServerScriptService |
| ServerStorage | ServerStorage |
| StarterPlayer/StarterPlayerScripts | StarterPlayer > StarterPlayerScripts |

Потрібна точка появи `SpawnLocation` у Workspace.
