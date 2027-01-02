# Release checklist

Planet Lumos is meant for public release, so do this before every upload to the mod portal.
It is not needed for everyday changes: for those, load the mod once with your normal mod list.

The process comes from our armor-adventure mod. Its 0.5.0 release crashed on load for anyone
without Panglia, and nobody saw it because every test ran with the full mod list.

## Set up before the first release

None of this exists in this repo yet:

- **The check script.** Copy `../armor-adventure/tools/release-check.ps1` to `tools/`. In it,
  change `$ModName` and the default `$WorkDir` to `planet-lumos`. Don't put it in `scripts/`:
  git ignores that folder.
- **A `.luacheckrc`.** The script passes the repo's own file to luacheck. Start from
  armor-adventure's.
- **A build script.** Start from `../armor-adventure/build.sh` and change `MOD_NAME`. It builds
  the zip from git `HEAD` and refuses to build from any branch but `main`.
- **A `.gitattributes`** marking `docs/`, `tools/`, `build.sh`, `.gitignore`, `.gitattributes`,
  `.luacheckrc` and `terrain-primer.md` as `export-ignore`, so they stay out of the zip. The mod
  portal rejects zips that contain scripts such as `.ps1` or `.sh`.
- **The portal details** in `info.json`: `contact` and `homepage` are empty. The mod also needs a
  `thumbnail.png` and a real `README.md`.

## Steps

1. Bump the version in `info.json` and `changelog.txt`, then commit. The check tests `HEAD`, which
   is what gets built.
2. Run the check. The game can stay open.

   ```
   powershell -ExecutionPolicy Bypass -File tools\release-check.ps1
   ```

3. It must end with `RELEASE CHECK PASSED`. Fix any failure, commit and rerun.
4. Do the manual checks below.
5. Tag the commit (`git tag v<version>`), build the zip and upload it.

| Option | Use |
|---|---|
| `-Source worktree` | Test uncommitted changes |
| `-Source dist\planet-lumos_X.zip` | Test the exact zip you're about to upload |
| `-Quick` | Only the "no optional mods" and "full mod list" setups |
| `-Ticks N` | Run each map for N ticks instead of 600 |

It takes about a minute per setup with a large mod list. Armor-adventure's 20 setups took 16
minutes; Lumos has only two optional dependencies, so it should have far fewer.

## What the script checks

- **luacheck:** undefined or misspelled globals fail the check.
- **Every optional-dependency setup:** for each `?` dependency in `info.json` that is enabled in
  your mod list, it runs with only that one on (`only-X`) and with only that one off (`without-X`),
  plus `none` and `full`. Mods that require a disabled mod, and libraries only it needed, are
  turned off too.
- **Loading and a short run:** each setup creates a new map, then runs 600 ticks.

Your mods folder, mod list and settings are not changed. Logs are in the script's work folder,
under `logs`.

## What to check by hand

The script has no player and starts a new map every time, so it can't see these:

- **Playing it:** discovering Lumos, landing, going into the microverse and back, GUIs and
  shortcuts. Do this with only Space Age and Lumos enabled.
- **Updating a save:** load a save made with the last released version. Players will have old
  saves, so changes to stored data or renamed prototypes need a migration.
- **Multiplayer:** at least host a game and have a second player join.
- **Optional mods you don't have installed:** the script lists them as `Not tested`.
- **Other mod settings:** the script only uses your current ones.
- **Every technology can be researched:** some lab must take all of its science packs, and those
  packs must be able to reach that lab. Another mod's pack may be too heavy for rockets, or only
  work in a lab that can be built in one place. Cerys does both.

## Writing code that loads without optional mods

- Put anything that names another mod's prototype (prerequisites, ingredients, unlock effects and
  so on) inside `if mods["X"]`.
- In control code, check `script.active_mods["X"]` or `prototypes.<type>[name]` before any call
  that takes that prototype's name.
