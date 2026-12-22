# pak-2c steps on your side (C0 to C3)

**Stage:** [pak-2 Weapon config in our pak](pak-2-weapon-config-pak.md), sub-stage pak-2c Filled config, linked and equipped · **For:** iMean-iZac · **Versions:** as in the [pak-2b editor steps](pak-2b-editor-steps.md) (Unreal Editor 5.7.4, Visual Studio Community 2022), plus the test build `1.0.0+stage-pak-2c.r1`

This guide grew in two parts. ***C0 is done*** (iMean-iZac's dump, 2026-12-22 19:10 UTC: every value readable, the `Trails` tags included). ***C1 to C3 are ready:*** the script they run is built from that dump.

```mermaid
flowchart LR
  %% caption: pak-2c, your steps. Rounded diamond = done by iMean-iZac.
  S(("r1 dev zip ready")) --> C0{"C0 Short read, send the PrlgS dump"}
  C0 --> M("I build the script from your dump")
  M --> C1{"C1 Copy the editor files, build"}
  C1 --> C2{"C2 Run the new script"}
  C2 --> C3{"C3 Package, send the .utoc"}
  C3 --> E(("Round page"))
  class S,E done
  class C0,C1,C2,C3 you
```

## C0 Short read (about 5 minutes)

***Why:*** the new test build reads the PrlgS config one level deeper, so the tags inside `Trails` come out as real names (they printed as type text in pak-2b). The script copies every PrlgS value from this dump, those tags included.

***Rules for C0:*** never save, stay away from bell points and boss fights (both autosave). No weapon is given or touched. ***Nothing goes into `~mods`*** for C0: the pak is not needed (leave `~mods` as pak-2b L-3 left it, without `MoYuanSanguine_P.*`). The watch-log window is not needed either.

1. Game closed: put the ***safety copy*** of your save back (standing rule: every round starts on it).
2. In UEMM, install `mo-yuan-sanguine-1.0.0+stage-pak-2c.r1-dev.zip` over the installed build.
3. Start the game and load the ***Manual*** save. Wait ***30 s***.
4. Press ***Probe key+F8*** (Ctrl+F8 unless you chose another modifier in Mods Menu). Wait ***5 s***.
5. Quit the game (no save).
6. Open `<PBZ>\platform\steam\ue4ss\Mods\MoYuanSanguine\`. Check that `Weapon_Hun_HeiMoShang_Prologue.dump.json` has ***today's Modified time, just now*** (F8 writes it again over the pak-2b one).
7. ***Attach `Weapon_Hun_HeiMoShang_Prologue.dump.json` in the thread.*** The two other `.dump.json` files are not needed.

If the game crashes at any step: write when it happened and attach the newest `crash_*.dmp` in the thread.

## C1 to C3 (editor, about 45 minutes)

Done on the PC with the editor project `C:\UnrealEngine\ProjectPBZ` (pak-1, pak-2b). ***No game running, no game file touched.*** If a step shows something different from this guide, stop there and send a screenshot. Menu names are the English ones.

### What is in `pak-2c-editor-files.zip`

| Folder | What | New since pak-2b | Goes to |
| :--- | :--- | :--- | :--- |
| `Plugins/PBZCombatAsset/` | The C++ stand-ins (pak-2b) | ***Changed:*** the read-back helper now prints every value, defaults included (pak-2b finding E3) | `C:\UnrealEngine\ProjectPBZ\Plugins\PBZCombatAsset\` (replace the files) |
| `Plugins/PBZInput/` | Content-only plugin, so the editor has a `/PBZInput/` folder for the 2 input action stand-ins | ***New*** | `C:\UnrealEngine\ProjectPBZ\Plugins\PBZInput\` |
| `Plugins/HuaShira/` | Content-only plugin for the scabbard mesh stand-in (`/HuaShira/`) | ***New*** | `C:\UnrealEngine\ProjectPBZ\Plugins\HuaShira\` |
| `Plugins/PBZVFXPack/` | Content-only plugin for the 4 trail system stand-ins (`/PBZVFXPack/`) | ***New*** | `C:\UnrealEngine\ProjectPBZ\Plugins\PBZVFXPack\` |
| `Config/Tags/MoYuanSanguine.ini` | The ***20*** gameplay tags our config uses (pak-2b had 6) | ***Changed*** | `C:\UnrealEngine\ProjectPBZ\Config\Tags\` (replace) |
| `Python/make_full_config.py` | The C2 script | ***New*** | `C:\UnrealEngine\ProjectPBZ\Python\` |
| `Python/prlgs_values.json` | Your C0 dump: the PrlgS values the script copies. Game asset paths and values only. | ***New*** | ***Same folder as*** `make_full_config.py` |
| `Python/make_config.py` | The pak-2b script, unchanged. C2 does not run it again. | no | `C:\UnrealEngine\ProjectPBZ\Python\` |

The `/Wwise/` sound stand-ins need no plugin: the script puts them in the project's own `Content/Wwise/` folder, at the game's path `/Game/Wwise/...`. The same files are in the repo under `editor/` (text only, no `.uasset`).

### C1 Copy the files and build

1. ***Close the editor*** if it is open.
2. Unzip `pak-2c-editor-files.zip`. Copy its `Plugins`, `Config` and `Python` folders into `C:\UnrealEngine\ProjectPBZ\` (merge with the folders already there; when Windows asks, ***replace the files***).
3. Right-click `ProjectPBZ.uproject` → (Windows 11: Show more options) → ***Generate Visual Studio project files***.
4. Open `ProjectPBZ.sln`. In the top bar pick ***Development Editor*** and ***Win64***. Build → ***Build Solution***.
5. Wait for `Build succeeded` (or `========== Build: 1 succeeded`) at the bottom of the Output window.
6. If it shows ***errors***: View → Error List, select all lines, copy, and paste them in the thread. I send fixed files; repeat from step 4.
7. Close Visual Studio. Open `ProjectPBZ.uproject`.
8. Check: Edit → Plugins → search `Mo Yuan Sanguine` → ***four*** plugins are listed and ticked: ***PBZCombatAsset***, ***PBZInput***, ***HuaShira***, ***PBZVFXPack*** (each "(Mo Yuan Sanguine stand-ins)"). If one is not ticked: tick it and restart the editor when asked.

***Send:*** `Build succeeded` (or the errors from step 6), and whether the four plugins are ticked.

### C2 Run the script

1. Window → ***Output Log*** (keep it open).
2. Tools → ***Execute Python Script...*** → pick `C:\UnrealEngine\ProjectPBZ\Python\make_full_config.py`.
3. ***Wait.*** It makes 71 stand-ins, one by one, and the editor may look frozen for a few minutes. Don't click in the editor meanwhile.
4. The Output Log shows lines that start with `MYS make_full_config:`. The ***last*** one must be:
   `MYS make_full_config: done · 71 stand-ins (71 made, 0 found) · 31 fields set · 31 same, 0 differ · left on the class default: NativeClass, TriggerDeviceProperty`
   (If you run it a second time, it says `0 made, 71 found`: that is fine.)
5. Red lines (`differs ·` or `ERROR`) mean something did not go as planned: send them, don't go on to C3.
6. Check in the Content Browser (Settings → ***Show Plugin Content*** ✔): under ***Plugins → PBZCombatAsset Content → ActorData → Players → Hun → Abilities*** there are folders full of `GA_...` Blueprints. They are ***empty placeholders***: don't open, edit or move them, and don't add anything to the four plugins' folders by hand.

***What the script does, in everyday words:*** our config is a ***playlist*** that holds ***addresses*** of the game's files (moves, sounds, trails), not the files. The editor only saves an address if something sits at it, so the script puts an empty placeholder at each of the 71 addresses, then fills every box of our config like PrlgS and reads each box back (`same` or `differs`). Only our config goes into the pak; in the game, each address leads to the game's real file.

***Two fields are left on the class default on purpose:*** `NativeClass` (Unreal sets it to the asset's class by itself) and `TriggerDeviceProperty` (the game's own default is already PrlgS's value `DP_Resistance_HasBullet_Ultimate`, seen in your class-default dump, so the game keeps it and no placeholder is needed).

***Send:*** all the `MYS make_full_config:` lines (Output Log → filter box `MYS`, click in the log, Ctrl+A, Ctrl+C, paste in the thread). The lines hold only game paths and field names.

### C3 Package

Same as [pak-2b B4](pak-2b-editor-steps.md), written out again. One thing is new: ***`pakchunk0` now also holds the 71 placeholders***, so it must never go near the game.

1. Check, without changing anything if it is already so: Edit → Project Settings → ***Packaging***: ***Use Pak File*** ✔, ***Use Io Store*** ✔ (may sit under the advanced arrow ▾), ***Generate Chunks*** ✔, and under Advanced, ***Additional Asset Directories to Cook*** holds `/Game/Mods/MoYuanSanguine`.
2. Platforms → Packaging Settings: ***Full Rebuild*** ✔. File → ***Save All***.
3. Platforms → **Package Project** → **Windows** → ***Shipping*** → **Package Project** → the same output folder as before (pak-1 and pak-2b used `C:\UnrealEngine\out`). Wait for "Packaging complete". It takes longer than pak-2b: the 71 placeholders are cooked too (into `pakchunk0`).
4. In `<output>\Windows\ProjectPBZ\Content\Paks\` take the three ***`pakchunk1-Windows`*** files (`.pak`, `.ucas`, `.utoc`), check that their ***Modified*** time is the time of this packaging (not pak-2b's: that packaging finished on 2026-12-22 at 18:14 UTC, 19:14 your time), then copy them to the desktop and rename them `MoYuanSanguine_P.pak`, `MoYuanSanguine_P.ucas`, `MoYuanSanguine_P.utoc` (replace the pak-2b ones there).
5. ***Never copy `pakchunk0-*` or `global.*` anywhere.*** `pakchunk0` holds the placeholders, which would replace real game files.
6. ***Leave the three `MoYuanSanguine_P.*` files on the desktop and do not copy them into the game yet.*** Your only action: ***attach `MoYuanSanguine_P.utoc` in the thread***. I read the list of packages inside it: it must still hold ***exactly our config and the pak-1 test curve***, and ***no placeholder***. If a placeholder is in it, I fix the settings and you package again. If the list is right, the round page tells you when to copy the files.

***Send:*** `MoYuanSanguine_P.utoc` (attach it) and the three file sizes.

## Out

- Any game file changed or replaced: nothing in the game folder is touched in C1 to C3.
- Linking, giving and equipping: the pak-2c round, after my `.utoc` check (round page then).
- The `.uasset` files (our config, the placeholders) and the editor project folder go in no repo; only the text files of `editor/` do.
