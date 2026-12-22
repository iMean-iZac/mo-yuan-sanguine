# pak-2c steps on your side (C0 to C3)

**Stage:** [pak-2 Weapon config in our pak](pak-2-weapon-config-pak.md), sub-stage pak-2c Filled config, linked and equipped · **For:** iMean-iZac · **Versions:** as in the [pak-2b editor steps](pak-2b-editor-steps.md) (Unreal Editor 5.7.4, Visual Studio Community 2022), plus the test build `1.0.0+stage-pak-2c.r1`

This guide grows in two parts. ***C0 is ready now.*** C1 to C3 (editor) are written after your C0 dump, because the script they run is built from it.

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

## C1 to C3 (editor)

Written after your C0 dump: copy the new editor files and build (C1), run `make_full_config.py` (C2), package and send the `.utoc` (C3, as pak-2b B4).
