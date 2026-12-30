# ascend-adminmenu

The admin menu of ascend-base, on ZexM: players, server, vehicles and tools for developers. It comes from qb-adminmenu.

## Needs

ascend-base, ox_lib, ox_inventory and oxmysql (zex_sql), started before it. With ascend-garage, a vehicle can become yours;
with zex_character, the clothes of a player can be opened.

## In game

`/admin` opens the menu.

| Command | What |
| --- | --- |
| `/noclip` | Fly: W A S D, Space up, Ctrl down, Shift faster. It ends on the ground below. |
| `/blips`, `/names` | The players on the map, and their names above their heads. |
| `/fix` | Repairs the vehicle you are in. |
| `/admincar` | The vehicle you are in becomes yours, with what is in its trunk. |
| `/setmodel <model> [id]` | Another character. A wrong name shows those close to it. |
| `/setammo <amount>` | Ammunition for the weapon in your hands. |
| `/showcoords`, `/vector2`, `/vector3`, `/vector4`, `/heading` | Where you are. A command can't always fill the clipboard: the text is in the F8 console too. |
| `/report <message>` | Everybody: a message to the staff. |
| `/reportr <id> <message>`, `/reporttoggle`, `/staffchat <message>` | The staff. |
| `/warn <id> <reason>`, `/checkwarns <id> [number]`, `/delwarn <id> <number>` | Warnings, kept in the table `player_warns`. |
| `/kickall <reason>` | Everybody leaves (god). |

`/car`, `/dv`, `/tp`, `/revive` and `/coords` are commands of ascend-base, `/announce` is one of the chat.

## Settings

`config.lua`: the rank each action asks for, the speed of noclip, the weathers, the lengths of the bans.

- A rank given in the menu lasts until the player leaves. For always, write it in `server.cfg`.
- `banCheaters`: a player whose game asks for an action of this menu without ever having had the right to it is banned.
- The texts are in `locales`. A text that a language doesn't have is shown in English.

## Not on ZexM

- Max car mods and `/setspeed`: the functions of the game they need are turned off on ZexM.
- `/givenuifocus`: a page can't be given the mouse from outside.
- The snow and Halloween weathers.
- The names of objects and characters in the entity view: `entityhashes/entity.lua` has those of GTA V and is not loaded. The
  vehicles have their names, the rest shows its number.

# License

    QBCore Framework
    Copyright (C) 2021 Joshua Eger

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with this program.  If not, see <https://www.gnu.org/licenses/>
