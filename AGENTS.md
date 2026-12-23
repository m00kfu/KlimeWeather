# AGENTS.md — KlimeWeather

A KDE Plasma 6 desktop weather widget (Plasmoid), forked from pku188/KlimeWeather
itself a fork of Bare Weather. QML-only widget; no compiled code.

## What this is

- Plasmoid id: `io.github.pku188.klimeweather` (see `metadata.json`).
- Runtime payload: `metadata.json` + `contents/` + `LICENSE` only
  (that is what `tools/build-plasmoid.py` zips into `KlimeWeather.plasmoid`).
- Data sources: MET Norway and Open-Meteo, resolved in `contents/ui/` QML
  (no network layer of its own beyond that).

## Repository layout

- `contents/ui/` — all widget code (49 QML files). Key files:
  - `main.qml` — weatherRoot: data model, config bindings, popup layout
    switching (`popupLayouts` = cards/graph/details), stale-data handling.
  - `FullView.qml` — the "Forecast" (cards) layout: hero header, daily tabs,
    hourly/daily card rows. Currently customized (see below).
  - `SimpleView.qml` — the "Graph" layout. `DetailedView.qml` — "Details".
  - `HeaderHero.qml`, `HeaderRightBlock.qml`, `LocationButton.qml`,
    `ProviderButton.qml`, `AlertIndicator.qml`, `PillRow.qml` — shared
    header components used by more than one layout.
  - `CompactView.qml` — the small desktop representation.
- `contents/config/` — main.xml (KConfig schema; settings live here).
- `contents/icons/` — meteocons, klime, alert SVGs.
- `po/` — translations. `tools/` — build-plasmoid.py, icon-pipeline.
- `docs/reference-header.png` — the reference image the user wants the
  Forecast-layout header to match (two-line header: location+alert left,
  source right; Weather Elements + Forecast/Graph/Details buttons on row 2).

## Deployment workflow (IMPORTANT)

The running widget does NOT read this repo. Live-install location:

    ~/.local/share/plasma/plasmoids/io.github.pku188.klimeweather/

After editing QML in `contents/ui/`, copy the changed file(s) there, then
restart the shell:

    kquitapp6 plasmashell; sleep 4
    nohup /usr/bin/plasmashell --no-respawn >/dev/null 2>&1 &

(Keep `--no-respawn` so a stray shell instance doesn't linger.)

To visually verify, take a screenshot and crop the widget region:

    spectacle -b -n -f --scaled -o /tmp/shot.png
    magick /tmp/shot.png -crop 620x700+940+100 +repage /tmp/crop.png

(The widget sits near the top-right of a 2560-wide screen; adjust the crop.)

## Git / commits

- Remote: github (m00kfu/KlimeWeather fork). Commits are authored as
  `m00kfu <m00kfu@users.noreply.github.com>` via `-c user.name=... -c user.email=...`.
- Commit style: short imperative subject, body explains *why*. Example subjects:
  "Forecast: tighten card margins and the gap between rows".
- Push to `origin main` after committing.

## User customizations already applied (Forecast/cards layout)

These are deliberate; don't "fix" them back to upstream:

- Widget box kept at the stock weather-widget size 448×432
  (stored in Plasma's desktopLayoutSizes config, not in the repo).
- Hourly cards: 7 per row, card background on daily tabs, hi/lo temps on two
  lines, wind-direction glyph dropped, smaller metric text, hour cards hug
  content height, tighter row/readout spacing, aligned with the daily tab row.
- Icons: bigger weather icons without bigger cards.
- Margins: `FullView.qml` `full.pad` = gridUnit*0.6; between-rows gap =
  `smallSpacing*2`.
- Header (commit 4c61fe8): `FullView.qml` no longer uses the shared
  `HeaderRightBlock`; it has a local two-line `headerArea` — line 1 location
  (pin) + `AlertIndicator` left, `ProviderButton` right (ends before the
  toolbar step/refresh buttons); line 2 `HeaderHero` + `PillRow` with
  Forecast/Graph/Details on ONE row (segmented, `wrapWidth: 0`).
  The stale-data Label moved to the location line.

## Constraints & gotchas

- Header geometry is shared across layouts via `WeatherToolbar.qml`
  (heroRowX/heroRowY/buttonsLeft/rightInset/capCenter, in view coordinates).
  Changing it affects the Graph and Details layouts — the user asked for
  Forecast-only changes, so keep shared files untouched unless asked.
- QML errors do not crash plasmashell; check with
  `qdbus6 org.kde.plasmashell /org/kde/plasmashell org.kde.KWin.ReportQinlog`
  or just look at the widget after a restart.
- Settings the user changed live in `~/.config/plasma-org.kde.plasma.desktop-appletsrc`
  and the plasmoid's KConfig — not in the repo.
- Locale/units: user's config shows °F and mph; don't hardcode units.