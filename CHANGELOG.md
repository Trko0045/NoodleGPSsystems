# Changelog

## 1.0
First release as NoodleGPSSystems

- Street label HUD, nearest postal, minimap (GPS) on foot and speed limit signs in a single resource and a single update loop.
- NUI reworked UI to look (dark glass panels, accent edge). Colours, opacity, corner radius and size are set in `Config.Theme`.
- Name lock: the resource only starts when its folder is named `NoodleGPSSystems`.
- Every feature has its own config switch (`Enabled`), a default state and a chat command; players can toggle them and the choice is saved.
- In-game settings menu (`/gpssettings`, or `/noodlegps` with no arguments, optional rebindable key): one switch per feature, saved per player. Only features enabled in the config are listed. No thread runs while it is closed, and NUI focus is only held while it is open.
- Master command `/noodlegps [feature] [on|off]`.
- Exports: `getPostal`, `getPostalServer`, `GetFeature`, `SetFeature`.
- Input checks on all commands, exports, config values, postal file names and NUI messages.
