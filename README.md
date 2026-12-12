# NoodleGPSSystems

<img width="541" height="368" alt="image" src="https://github.com/user-attachments/assets/2563b102-4b8a-4dbb-b4dd-0a5062f5ea5e" />
<img width="621" height="303" alt="image" src="https://github.com/user-attachments/assets/0fa345e9-031f-4d01-9d1c-ce3c4879d26a" />



One resource that replaces the need for 4 seperate resources **StreetLabel**, **speedlimit**, **postalcode (nearest-postal)** and **radar-while-driving**. + Player settings

| Feature | Key | Command (default) | Default |
|---|---|---|---|
| Street label (direction, street, area) | `streets` | `/gpsstreets` | on |
| Nearest postal | `postal` | `/gpspostal` | on |
| Minimap (GPS) on foot | `gps` | `/gps` | off |
| Speed limit sign | `speedlimit` | `/speedlimit` | on |

In a vehicle everything is always shown (except the speed sign in blacklisted classes). The toggles control what happens **on foot** (for the speed sign: whether it shows at all).
Each player's toggles are saved on their own PC and survive reconnects (`Config.SaveSettings`).

## Install

1. Put the `NoodleGPSSystems` folder in `resources/` and add `ensure NoodleGPSSystems`.
2. Edit `config.lua` (the only file you normally need to touch).

## Commands

- `/noodlegps` - shows the state of every feature
- `/noodlegps gps` - toggles it, `/noodlegps gps off` - sets it (`on`/`off`)
- `/postal 3001` - route to a postal code, `/postal` alone clears the route (removed automatically within `Blip.DeleteDistance`)
- The four per-feature commands above. Rename or disable any command in `config.lua` (`Command = false`).

## Exports

```lua
exports.NoodleGPSSystems:getPostal()                    -- client: '3001' | nil
exports.NoodleGPSSystems:getPostalServer(vector3(...))  -- server: { code = '3001', dist = 12.3 } | nil
exports.NoodleGPSSystems:GetFeature('gps')              -- client: boolean
exports.NoodleGPSSystems:SetFeature('speedlimit', false)       -- client: temporary (e.g. during a cutscene)
exports.NoodleGPSSystems:SetFeature('speedlimit', false, true) -- ...and save it to the player's settings
```

Old export names such as `exports['nearest-postal']:getPostal()` must be changed to `exports.NoodleGPSSystems:getPostal()`.

## Layout

```
config.lua            all settings
fxmanifest.lua
shared/postals.lua    postal lookup (client + server)
client/core.lua       toggles, saving, commands, notifications, exports
client/postal.lua     /postal route + blip
client/speedlimit.lua speed limit resolver
client/main.lua       the single loop + NUI updates
server/main.lua       getPostalServer export
data/speedlimits.lua  per-street limits (edit to tune roads)
data/postals/*.json   postal maps (delete the ones you do not use)
html/                 one NUI page: label, postal, speed sign
```

## Notes on how it works

- **One thread** (`Config.TickRate`, default 500 ms). It does nothing but read the player once, then update each feature. The old setup ran 7+ threads, one at `Wait(0)` for the postal text.
- The NUI is only messaged when a value **changes**. Standing still costs almost nothing.
- Postal text is rendered in the NUI instead of a per-frame native draw loop; the nearest-postal search uses flat arrays (no per-postal vectors).
- NUI text is only set via `textContent`; anything used as a CSS class or colour is validated; config values are type-checked and clamped; commands and exports validate their input; the postal file name must be a plain `*.json` name.
- Speed limit data is pre-processed once at start (node lists become sets, radii are squared), so lookups are plain table reads.

## Differences from the originals

- Toggle messages use the native feed notification instead of chat. The `~g~`/`~r~` colour codes did not render in chat. Texts are in `Config.Text` (Danish on/off as before); set `Config.Notify` to use ox_lib / QBCore.
- Postal distance is shown in whole metres (was `%.2f`).
- Postal position is one setting (`Config.Postal.Position`, in % of the screen) instead of with/without minimap.
- Speed sign: `Config.Speedlimits` is now `Config.SpeedLimit.Limits`; the label is also refreshed when two advisories share a limit; unknown-street console spam is gone (`Config.Debug`).
- Removed: nearest-postal's GitHub version check, `version.json`, dev tools (`cl_dev.lua`), the unused `vehicleCheck` option, jQuery.

## Credits
(MIT, see `LICENSE-nearest-postal.txt`).


## Name lock and escrow
- The folder must be named `NoodleGPSSystems`, otherwise the resource prints a message and does nothing.

## Theme
`Config.Theme` sets the accent colour, panel colour, opacity, corner radius and size of the street label and postal panels. The speed signs keep their real-world look.

## Settings menu
Players open it with `/gpssettings` or `/noodlegps` (no arguments) and switch each feature on or off. Choices are saved per player. Close it with ESC, Backspace or the X button.
`Config.Menu` has `Enabled`, `Command` and `Key` (leave `Key` empty for no key; players can rebind it in the FiveM key bindings). Labels are in `Config.Text.menuLabels`.



## POSTAL
to get postals go get them from this repo - all credits for the inpiration towards this resource goes to that creator <3
https://github.com/DevBlocky/nearest-postal
postal files 
- https://github.com/DevBlocky/nearest-postal/blob/master/old-postals.json
- https://github.com/DevBlocky/nearest-postal/blob/master/ocrp-postals.json
- https://github.com/DevBlocky/nearest-postal/blob/master/new-postals.json
drop them in Data/postals
