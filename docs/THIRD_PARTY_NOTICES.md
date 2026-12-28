# Third-Party-Hinweise

## UIverse Main HUD Kit (Free)

- **Asset:** [UIverse Main HUD Kit (Free)](https://create.roblox.com/store/asset/111515176976335/UIverse-Main-HUD-Kit-Free)
- **Asset-ID:** `111515176976335`
- **Ersteller laut Roblox-Seite:** `@BeePlayz000` / UIverse
- **Rechtehinweis auf der Asset-Seite:** Public Domain; „Free to use, credit appreciated“.
- **Öffentliche Beschreibung:** animiertes Main-HUD mit linkem Menü, Angeboten, Coin-Anzeige, Shop, Einstellungen und Toasts.

### Verwendung in diesem Projekt

`src/client/GameHudClient.lua` und `src/client/HudShellClient.lua` sind **eigenständige Luau-Umsetzungen**, die von der öffentlichen Produktbeschreibung und allgemeinen HUD-/Navigationsideen inspiriert sind. Es wurden **keine Originaldateien, Modelle, Texturen oder Skripte des Kits kopiert oder importiert**. Die sieben im Asset genannten Skripte, `HUDConfig`, Produkt-/Game-Pass-IDs und die fremde automatische Datenspeicherung werden nicht verwendet.

Übernommen als eigenständige Implementierung sind lediglich allgemeine UI-Ideen: Main-HUD, Coin-Anzeige, Boss-HP, linke Navigation, Toolbar, Shop-Darstellung, Einstellungen, Animationen und Toasts. Vorteilskarten sind nicht Bestandteil der Standardansicht. Lucky Wheel, Daily Rewards, Playtime Rewards, Group Rewards, Codes und Gifting sind nicht Bestandteil dieser Umsetzung; die neuen Quest-Tabs sind ausdrücklich deaktivierte Platzhalter und keine Übernahme fremder Reward-Systeme.

Alle Spielwerte, Käufe, Upgrades, Pets und Belohnungen bleiben über die vorhandenen server-autoritären Remotes und DataManager-Logik dieses Repositories abgesichert.

**Credit:** UIverse Main HUD Kit (Free) by **BeePlayz000 / UIverse**. Das HUD-Design ist inspiriert vom genannten Kit; die Implementierung in diesem Repository ist eigenständig.

## Simulator GUI Pack – ausschließlich öffentliche Stilreferenz

- **Asset:** [Simulator GUI Pack](https://create.roblox.com/store/asset/139192084980379/Simulator-GUI-Pack)
- **Asset-ID der Quellenreferenz:** `139192084980379`
- **Ersteller laut Roblox-Seite:** `@Vexyron_PluginDev`
- **Öffentlich sichtbare Referenzen:** Store-Beschreibung („clean and modern“) und öffentlich eingebettetes Vorschaubild.

### Abgrenzung und Verwendung

Für die Main-HUD- und Menü-Stilphasen wurden nur allgemeine, öffentlich sichtbare Merkmale betrachtet: kräftige Cartoon-Farben, dunkle Konturen, farbige Verläufe, große Icons, Tabs und Karten-Raster. Die Umsetzungen in `src/client/GameHudClient.lua`, `src/client/HudShellClient.lua`, `src/client/InventoryClient.lua`, `src/client/PetIndexClient.lua` und `src/client/UIStyleClient.lua` verwenden eine eigene COLOSSUS-HATCH-Palette, prozedurale Text-Icons und eigene Roblox-UI-Instanzen.

Es wurden **keine kostenpflichtigen Pack-Dateien geladen oder kopiert**. Ebenso werden keine Original-Skripte, Decals, Icons, exakten Panel-Layouts, Texturen oder Runtime-Asset-IDs aus diesem Pack verwendet. Die oben genannte Asset-ID dokumentiert ausschließlich die Quelle der Stilreferenz und ist nicht Teil der Laufzeit. Inventar, Marktplatz, Fusion, Rebirth, Collection, Quests, Tooltips, Turret-HUD und F3-Debug verwenden denselben eigenständigen Stil; keine Pack-Dateien oder Runtime-Asset-IDs werden dafür geladen.

**Credit:** Simulator GUI Pack by **Vexyron_PluginDev** als Stilreferenz; die Implementierung in diesem Repository ist eigenständig.
