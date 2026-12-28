# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), with versions numbered
`<major>.<minor>` and a two-digit minor (v1.00, v1.01 ... v1.10) to match the release names.
The same list is in the app under **Settings → Version history**.

## [Unreleased]

## [1.14] - 2026-12-28

### Changed
- Behind the scenes: each place that quietly steps past a small problem now says what it was (shown with -Verbose). Nothing works differently.

## [1.13] - 2026-12-27

### Changed
- **Help** has a new look, like Download Queue Board's: buttons along the top for each topic (Getting started, Films, People and awards, Tonight's pick, Stats, Radarr, Health, Settings, Utilities and More), a big title for the page, headings in the app's colour, and lists with bullets and numbers so the steps are easier to follow. The wording is the same, just grouped into pages.

## [1.12] - 2026-12-26

### Changed
- Easier-to-see scrollbars in the light look: the scrollbar handle is darker, so it stands out from the page. The dark look is unchanged.

## [1.11] - 2026-12-26

### Changed
- Small problems that used to pass without a word, such as a picture that won't load, Radarr not answering the extra questions in **Test**, an IMDb id that couldn't be looked up in **Fix match**, or the people index not saving on close, are now written to the log (**Utilities → Open the log**). Nothing new pops up, and the app carries on as before.
- Behind the scenes, the script is split into parts (`src\parts`, `parts\` in the release), loaded in order when Picture House starts. Nothing changes in how it looks or works.

## [1.10] - 2026-12-25

### Added
- **Clear** button beside the main search box, the People search box and the Fix match search box (Esc does the same in the main and People boxes).

### Fixed
- The version in the script's header notes said 1.01; it now matches the app.

## [1.09] - 2026-12-25

### Changed
- **Help** now names every button: the library filters (Unwatched, Favourites, Watchlist, Missing info, the genre, decade and quality boxes, Clear filters), Tonight's Pick length, era and from buttons, People, Upgrades, Health, Stats and Utilities buttons, and a new Settings part for the folder, player and TMDb buttons and tick boxes.

## [1.08] - 2026-12-25

### Added
- **About** has a **Picture House on GitHub** button, beside TMDb and Wikidata, that opens the app's GitHub page.

## [1.07] - 2026-12-13

### Changed
- Choosing a folder now opens Windows' own Explorer-style folder window (Quick access, search, New folder and a Select Folder button) instead of the old "Browse For Folder" tree. It still opens on the folder already set, or the nearest one above it that still exists.

## [1.06] - 2026-12-01
### Changed
- **Help** has a Look section, and Getting started now covers the film info language and Folders to ignore
  (that line had ended up under Coming soon).
- **About** lists what's new in 1.04, 1.05 and 1.06 (it stopped at 1.03).

## [1.05] - 2026-11-23
### Changed
- **Folders to ignore** starts blank on a new install (it used to list Intros and Seerr). Settings already saved
  keep their list.

## [1.04] - 2026-11-21

### Changed
- **Film info in your own language to begin with.** A new install takes the language and region for
  TMDb from Windows' own settings instead of English (UK). Both can still be changed in Settings, and
  existing settings are kept.

## [1.03] - 2026-11-19

### Added
- **A dark look.** Settings has a new **Look** card: **Light** (the cream look, as before, and the
  default), **Dark**, or **Follow Windows**. In the dark look the paper, cards, lines and text go
  dark in every window, chart and dialog, with a dark title bar; the teal header bands, the red
  buttons, the cream text on them and the shelf colours stay the same. The look is chosen when
  Picture House starts, so a change shows the next time it starts. Exports (web catalogue,
  reports, printable list) keep the cream look.

### Changed
- Tick boxes, option buttons, lists, tables and the Settings fields take their text colour from the
  look instead of Windows' default black.
- Version history (Settings) notes what's new in 1.03.

## [1.02] - 2026-11-18

### Changed
- **Messages and questions in Picture House's own look.** Every message and Yes/No question
  (about 100 of them) used Windows' plain grey message box. They now open in a Picture House
  window: cream background, teal header band, a coloured badge (teal for information, amber for a
  warning, dark teal for a question) and the app's red and cream pill buttons. Enter presses the
  red button and Esc the other one.
- They open over whichever Picture House window is in front (for example **Fix match** or
  **Choose a copy**), not always over the main window, and the text can be selected and copied.
- **Clear all data** asks about a backup with plain buttons (**Back up, then clear**,
  **Clear without a backup**, **Don't clear anything**) instead of Yes / No / Cancel.
- **Web catalogue** asks **Put posters in the file** or **Load posters from TMDb** instead of
  Yes / No, and has a **Cancel** button.
- The one-time warning if moving your old `Data` folder fails uses the same window.

Kept as they were: Windows' own Open, Save and folder pickers, and the plain box that says
Picture House couldn't open (it has to work even when the window can't be built).

## [1.01] - 2026-11-16

### Changed
- **No exe any more.** Antivirus programs (ESET among them) kept flagging the PS2EXE exe as a
  generic trojan by mistake, so Picture House now ships as its script, like the other Home tools.
  The release is `Picture-House-v1.01.zip`: unzip it and double-click **Picture House.cmd**, which
  makes a **Picture House** shortcut in that folder and in the Start menu and starts Picture House
  without a console window. `"Picture House.cmd" debug` starts it in a console to show any errors.
- **Build.cmd** replaces `Build-Exe.cmd` and `Build-Exe.ps1`. It checks the scripts and the
  version, runs PSScriptAnalyzer, makes `..\Builds\Picture House v<version>\` and its zip, refreshes
  `..\Builds\Picture House.lnk` for the Home Launcher and scans the build with ESET.
  `build.json` lists the release files.
- The window and taskbar icon come from `assets\Picture-House.ico` (sharp at every size), and
  Picture House sets its own taskbar ID, so its taskbar button shows its icon and pinning it pins
  Picture House rather than PowerShell. If the icon file is missing it's drawn as before.
- Restart after **Restore from backup** or **Bring in…** uses the Picture House shortcut, and no
  longer looks for an exe.

### Removed
- The exe-only code (finding the folder and restarting from the exe).

Your data stays in `%APPDATA%\Picture House\`; nothing moves.

## [1.00] - 2026-11-07
First release in the house style. Version numbers restart here; the history before this
(1.0.0 to 1.3.1) is kept in [docs/HISTORY-before-1.00.md](docs/HISTORY-before-1.00.md).

### Changed
- **Your data has moved** to `%APPDATA%\Picture House\` (settings and API keys, the film list,
  watched history, ratings, notes, the artwork cache, logs, exports and backups). The first
  time 1.00 starts it copies the old `Data` folder from beside the script or exe, then renames
  that folder `Data (moved to AppData)`. Nothing is deleted. Keeping the data out of the repo
  folder means it can never be committed, and rebuilding or updating can't touch it.
- **New repo layout.** The script is now `src/Picture-House.ps1`, the icon is
  `assets/Picture-House.ico`, and the old history is in `docs/`. Builds go to the project's
  `Builds\` folder, outside the repo.
- **Exe name.** Builds are now named `Picture House v<version>.exe`, e.g.
  `Picture House v1.00.exe`, and older builds stay alongside. `Build-Exe.cmd` replaces
  `Build-PictureHouseExe.cmd`. It also checks that `CHANGELOG.md` has an entry for the version
  being built, and it only redraws the icon when you ask (`-RedrawIcon`). It stays until the
  shared build script (`build.json`) takes over.
- The launchers (`Start-PictureHouse.cmd`, `Start-PictureHouse-Debug.cmd`) write their logs to
  `%APPDATA%\Picture House\`.
- **About window** shows the copyright and MIT licence. Version history in the app now starts
  at 1.00.
- Messages and help say where the data folder is, instead of `Data\…`. Help lists both
  default ignored folders (Intros and Seerr).

### Fixed
- **Move to shelf** with a loose file could take another film with it. A film named without
  a year (e.g. `Airplane.mkv`) treated `Airplane.II.1982.mkv` as one of its extras. Only
  non-video extras (subtitles, `.nfo`, artwork) now move with a film. If a move fails part-way,
  the files that had already moved are put back.
- Restarting after **Restore from backup** or **Bring in…** now finds `Start-PictureHouse.cmd`
  in the new layout.
- The debug launcher failed on a first run, before the `Data` folder existed, so it couldn't
  show why Picture House wasn't starting. It now creates the folder first and writes
  `console-debug.log`.
- Picture House no longer writes `Picture House.ico` into its own folder (which would have
  appeared as a new file in the repo). The shortcut copy is saved in the data folder.
