"""pak-2c: makes every asset our config points at as an empty stand-in, then fills our config like PrlgS.

Run in the editor: Tools > Execute Python Script > this file. Needs prlgs_values.json in the same folder and
our config from pak-2b (make_config.py). Safe to run again: it reuses the stand-ins that exist and sets the
same values. Every line it prints starts with "MYS make_full_config:" in the Output Log; the last one is
"done ..." or "ERROR ...". Run outside the editor (python3 make_full_config.py) it only checks itself.

- prlgs_values.json is iMean-iZac's C0 dump of the game's PrlgS config (2026-12-22, test build pak-2c.r1).
- Each asset the dump points at gets an EMPTY stand-in at the game's exact path, so the editor can save the
  address (71: 55 ability Blueprints, the weapon actor Blueprint, the soft collision config, 2 input bindings,
  2 input actions, the scabbard mesh, 5 Wwise sound events, 4 Niagara trail systems). The stand-ins stay in
  the editor: the pak holds only our config, and in the game each address leads to the game's real asset.
- Every field of our config is then set from the dump, read back and logged "same" or "differs".
- Left on the class default, not set: NativeClass (Unreal sets it to the asset's class) and
  TriggerDeviceProperty (the game's class default is already PrlgS's DP_Resistance_HasBullet_Ultimate,
  C0 class-default dump, so the game keeps it; no stand-in needed).
"""
import json
import os
import re

try:
    import unreal
except ImportError:  # outside the editor: self-check only
    unreal = None

CONFIG = "/Game/Mods/MoYuanSanguine/Weapon_Hun_MoYuanSanguine"
LABEL = "/Game/Mods/MoYuanSanguine/MYS_Label"
VALUES = "prlgs_values.json"
SKIP = ("NativeClass", "TriggerDeviceProperty")
SUFFIX = re.compile(r"_\d+_[0-9A-F]{32}$")  # Blueprint struct field code: FromAvatar_27_2709... -> FromAvatar
# Dump class of an address -> kind of stand-in (Class = our C++ native stand-in, only checked).
KINDS = {
    "LegoAbilityBlueprintGeneratedClass": "ability Blueprint",
    "BlueprintGeneratedClass": "actor Blueprint",
    "WeaponSoftCollisionConfig": "data asset",
    "InputActionBinding": "data asset",
    "AkAudioEvent": "data asset",
    "InputAction": "data asset",
    "NiagaraSystem": "Niagara system",
    "SkeletalMesh": "mesh copy",
    "Class": "native class",
}
ENGINE_MESH = "/Engine/EngineMeshes/SkeletalCube"


def is_ref(v):
    return isinstance(v, dict) and set(v) == {"class", "path"}


def cpp_name(name, types):
    """Dump field name -> C++ field name in PBZStandIns.h ("Unarm Shown" -> bUnarmShown)."""
    n = name.replace(" ", "")
    return "b" + n if types[name]["type"] == "Bool" and not n.startswith("b") else n


def text(v, kind=None):
    """Dump value -> Unreal text form (as copy and paste in the Details panel)."""
    if isinstance(v, bool):
        return "True" if v else "False"
    if isinstance(v, (int, float)):
        return repr(v)
    if isinstance(v, str):
        return '"' + v + '"'
    if isinstance(v, list):
        if not v and kind in ("Object", "Class"):
            return "None"
        if v and isinstance(v[0], dict) and set(v[0]) == {"key", "value"}:
            return "(" + ",".join("(%s, %s)" % (text(e["key"]), text(e["value"])) for e in v) + ")"
        return "(" + ",".join(text(e) for e in v) + ")"
    if is_ref(v):
        return '"' + v["path"] + '"'
    if v.get("$struct") == "GameplayTag":
        return "()" if v["TagName"] == "None" else '(TagName="%s")' % v["TagName"]
    parts = []
    for k, x in v.items():
        # Left out, so they stay at the new entry's default: empty lists, null addresses, empty tags, the
        # derived ParentTags, empty tag queries.
        if k in ("$struct", "ParentTags") or x == [] or (isinstance(x, dict) and x.get("TagName") == "None"):
            continue
        if isinstance(x, dict) and x.get("$struct") == "GameplayTagQuery" and not x["QueryTokenStream"]:
            continue
        parts.append(SUFFIX.sub("", k) + "=" + text(x))
    return "(" + ",".join(parts) + ")"


def tokens(s):
    i = 0
    while i < len(s):
        c = s[i]
        if c in "(),=":
            yield c
            i += 1
        elif c.isspace():
            i += 1
        elif c == '"':
            j, buf = i + 1, []
            while s[j] != '"':
                if s[j] == "\\":
                    j += 1
                buf.append(s[j])
                j += 1
            yield ("s", "".join(buf))
            i = j + 1
        else:
            j = i
            while j < len(s) and s[j] not in "(),=" and not s[j].isspace():
                j = s.index("'", j + 1) + 1 if s[j] == "'" else j + 1  # Class'"/Path.Obj"' in one word
            yield ("w", s[i:j])
            i = j


def scalar(t):
    kind, w = t
    if "'" in w:  # Class'/Path.Obj': bare at the top, in quotes inside lists and structs (C2 run 1)
        return w.split("'")[1].strip('"')
    if kind == "s":
        return w
    if w in ("True", "False"):
        return w == "True"
    try:
        return float(w)
    except ValueError:
        return w


def parse(s):
    """Unreal text form -> lists, dicts and plain values (for the read-back compare)."""
    toks, pos = list(tokens(s)), [0]

    def peek(k=0):
        return toks[pos[0] + k] if pos[0] + k < len(toks) else ")"

    def value():
        t = peek()
        if t == "(":
            pos[0] += 1
            items, named = [], {}
            while peek() != ")":
                if isinstance(peek(), tuple) and peek(1) == "=":
                    k = peek()[1]
                    pos[0] += 2
                    named[k] = value()
                else:
                    items.append(value())
                if peek() == ",":
                    pos[0] += 1
            pos[0] += 1
            return named or items
        if t in (",", ")"):
            return None
        pos[0] += 1
        return scalar(t)

    return value()


def from_dump(v):
    """Dump value -> the shape parse() gives."""
    if is_ref(v):
        return v["path"]
    if isinstance(v, list):
        if v and isinstance(v[0], dict) and set(v[0]) == {"key", "value"}:
            return [[from_dump(e["key"]), from_dump(e["value"])] for e in v]
        return [from_dump(e) for e in v]
    if isinstance(v, dict):
        return {SUFFIX.sub("", k): from_dump(x) for k, x in v.items() if k != "$struct"}
    return v


def canon(v):
    """Same shape for both sides: empty, False and 0 dropped, tags as names, case and float noise ignored."""
    if isinstance(v, dict):
        if set(v) == {"TagName"}:
            return canon(v["TagName"])
        d = {k: canon(x) for k, x in v.items() if k != "ParentTags"}
        d = {k: x for k, x in d.items() if x is not None}
        if "TokenStreamVersion" in d and "QueryTokenStream" not in d:
            return None  # an empty tag query
        return d or None
    if isinstance(v, list):
        return [canon(x) for x in v] or None
    # False and 0 count as empty: inside lists the editor leaves out values equal to the default (C2 run 2).
    if isinstance(v, bool):
        return v or None
    if isinstance(v, (int, float)):
        return round(float(v), 4) or None
    if isinstance(v, str):
        return None if v.lower() in ("", "none") else v.lower()
    return v


def tags_in(v, out):
    """Every tag name the values use (ParentTags left out: the editor derives them)."""
    if isinstance(v, dict):
        if v.get("$struct") == "GameplayTag" and v["TagName"] != "None":
            out.add(v["TagName"])
        for k, x in v.items():
            if k != "ParentTags":
                tags_in(x, out)
    elif isinstance(v, list):
        for x in v:
            tags_in(x, out)
    return out


def refs_in(v, out):
    """Every address the values point at, in dump order: path -> dump class."""
    if is_ref(v):
        out.setdefault(v["path"], v["class"])
    elif isinstance(v, dict):
        for x in v.values():
            refs_in(x, out)
    elif isinstance(v, list):
        for x in v:
            refs_in(x, out)
    return out


def load_values(folder):
    with open(os.path.join(folder, VALUES), encoding="utf-8") as f:
        dump = json.load(f)
    fields = {k: v for k, v in dump["fields"].items() if k not in SKIP}
    return dump, fields, refs_in(fields, {})


# ---- In the editor ----

def log(msg):
    unreal.log("MYS make_full_config: " + msg)


def fail(msg):
    unreal.log_error("MYS make_full_config: ERROR " + msg)
    raise RuntimeError(msg)


def engine_mesh(assets):
    if assets.does_asset_exist(ENGINE_MESH):
        return ENGINE_MESH
    reg = unreal.AssetRegistryHelpers.get_asset_registry()
    found = reg.get_assets(unreal.ARFilter(
        class_paths=[unreal.TopLevelAssetPath(package_name="/Script/Engine", asset_name="SkeletalMesh")],
        package_paths=["/Engine"], recursive_paths=True))
    if not found:
        fail("no engine skeletal mesh to copy for the scabbard stand-in")
    return str(found[0].package_name)


def stand_in(path, cls_name, assets, tools):
    """Makes (or finds) the empty stand-in for one address. Returns "made" or "found"."""
    kind = KINDS.get(cls_name)
    if kind is None:
        fail("no stand-in kind for class " + cls_name + " (" + path + ")")
    if kind == "native class":
        if unreal.load_class(None, path) is None:
            fail("native stand-in class missing: " + path + " (is the PBZCombatAsset plugin built?)")
        return "native"
    pkg, obj = path.split(".")
    folder, name = pkg.rsplit("/", 1)
    if assets.does_asset_exist(pkg):
        asset = assets.load_asset(pkg)
        if kind.endswith("Blueprint"):
            cls = unreal.BlueprintEditorLibrary.generated_class(asset)
            got = cls.get_name() if cls else "none"
        else:
            got = asset.get_name()
        if got != obj:
            fail("stand-in at " + pkg + " is " + got + ", expected " + obj)
        return "found"
    if kind.endswith("Blueprint"):
        factory = unreal.BlueprintFactory()
        factory.set_editor_property("parent_class",
                                    unreal.GameplayAbility if kind == "ability Blueprint" else unreal.Actor)
        asset = tools.create_asset(name, folder, unreal.Blueprint, factory)
        if asset:
            unreal.BlueprintEditorLibrary.compile_blueprint(asset)
    elif kind == "data asset":
        cls = getattr(unreal, cls_name)
        factory = unreal.DataAssetFactory()
        factory.set_editor_property("data_asset_class", cls)
        asset = tools.create_asset(name, folder, cls, factory)
    elif kind == "Niagara system":
        asset = tools.create_asset(name, folder, unreal.NiagaraSystem, unreal.NiagaraSystemFactoryNew())
    else:  # mesh copy
        asset = assets.duplicate_asset(engine_mesh(assets), pkg)
    if asset is None:
        fail("stand-in not made at " + pkg + " (is the plugin for /" + pkg.split("/")[1] + "/ in Plugins and ticked?)")
    assets.save_loaded_asset(asset, False)
    log("made " + kind + " · " + path)
    return "made"


def main():
    assets = unreal.get_editor_subsystem(unreal.EditorAssetSubsystem)
    tools = unreal.AssetToolsHelpers.get_asset_tools()
    pak = unreal.MYS_PakTools
    try:
        here = os.path.dirname(os.path.abspath(__file__))
    except NameError:
        here = os.path.join(unreal.Paths.project_dir(), "Python")
    dump, fields, refs = load_values(here)
    log("values · %s · %d fields · %d addresses · dumped by %s" % (VALUES, len(dump["fields"]), len(refs),
                                                                dump.get("dumpedBy", "?")))

    missing = sorted(t for t in tags_in(fields, set()) if not pak.is_tag_known(t))
    if missing:
        fail("tags unknown: " + ", ".join(missing) + " (is Config/Tags/MoYuanSanguine.ini the pak-2c one?)")

    counts = {"made": 0, "found": 0, "native": 0}
    for path, cls_name in refs.items():
        counts[stand_in(path, cls_name, assets, tools)] += 1
    total = counts["made"] + counts["found"]

    if not assets.does_asset_exist(CONFIG):
        fail("our config is missing at " + CONFIG + ": run make_config.py first (pak-2b B3)")
    cfg = assets.load_asset(CONFIG)

    types = dump["types"]
    for name, v in fields.items():
        if not pak.set_field_from_text(cfg, cpp_name(name, types), text(v, types[name]["type"])):
            fail("field " + name + " not set (Output Log lines above say why)")
    assets.save_loaded_asset(cfg, False)

    differ = []
    for name, v in fields.items():
        got = pak.get_field_text(cfg, cpp_name(name, types))
        if canon(parse(got)) == canon(from_dump(v)):
            log("same · " + name)
        else:
            differ.append(name)
            unreal.log_error("MYS make_full_config: differs · " + name + " · editor " + got[:800])

    if assets.does_asset_exist(LABEL):
        label = assets.load_asset(LABEL)
        if not pak.set_field_from_text(label, "Rules", "(bApplyRecursively=False)"):
            fail("MYS_Label: Apply Recursively not set; untick it by hand in MYS_Label")
        assets.save_loaded_asset(label, False)
        log("MYS_Label Rules = " + pak.get_field_text(label, "Rules"))
    else:
        fail("MYS_Label not found at " + LABEL + ": without it our config is not in chunk 1")

    log("done · %d stand-ins (%d made, %d found) · %d fields set · %d same, %d differ%s · left on the class "
        "default: %s" % (total, counts["made"], counts["found"], len(fields), len(fields) - len(differ), len(differ),
                         (" (" + ", ".join(differ) + ")") if differ else "", ", ".join(SKIP)))


def self_check():
    """Outside the editor: the text form and the read-back compare agree on every field of the dump."""
    here = os.path.dirname(os.path.abspath(__file__))
    dump, fields, refs = load_values(here)
    types = dump["types"]
    header = os.path.join(here, "..", "Plugins", "PBZCombatAsset", "Source", "PBZCombatAsset", "Public",
                          "PBZStandIns.h")
    src = open(header, encoding="utf-8").read() if os.path.exists(header) else None
    for name, v in fields.items():
        t = text(v, types[name]["type"])
        assert canon(parse(t)) == canon(from_dump(v)), name
        assert src is None or re.search(r"\s%s( = [^;]+)?;" % cpp_name(name, types), src), "no C++ field for " + name
    assert all(c in KINDS for c in refs.values()), refs
    assert sum(1 for c in refs.values() if c != "Class") == 71, len(refs)
    got = canon(parse('(A=(TagName="X"),B=,C=BlueprintGeneratedClass\'"/P/Q.Q_C"\',D=1.620000)'))
    assert got == {"A": "x", "C": "/p/q.q_c", "D": 1.62}, got
    # C2 run 2 editor text (first entries, as pasted by iMean-iZac): same as the dump.
    ed = ('((Channel="Execution",ExecutionType=(TagName="Execution.Type.Combat"),ExecutionAbility="/Script/Engine.'
          'BlueprintGeneratedClass\'/PBZCombatAsset/ActorData/Players/Hun/Abilities/HeiMoShang/ExE/GA_Hun_BEx_HeiMoShang_'
          'M_01.GA_Hun_BEx_HeiMoShang_M_01_C\'",ExecutedAbility="/Script/Engine.BlueprintGeneratedClass\'/PBZCombatAsset/'
          'ActorData/Players/Hun/Abilities/HeiMoShang/ExE/GA_Hun_BEd_HeiMoShang_M_01.GA_Hun_BEd_HeiMoShang_M_01_C\'",'
          'bRequiresEquippedWeapon=True))')
    assert canon(parse(ed)) == canon(from_dump(fields["ExecutionAnims"][:1])), canon(parse(ed))
    ed = ('(((TagName="Weapon.Sound.Stab.Heavy"), (Sound="/Script/PBZCombatAsset.AkAudioEvent\'/Game/Wwise/Events/SFX/'
          'Combat/Special/Hero_Special/Hun/Common/Wave_Stab_BaDao/SFX_Combat_Hun_TangBlade_Stab_Heavy.SFX_Combat_Hun_'
          'TangBlade_Stab_Heavy\'")))')
    assert canon(parse(ed)) == canon(from_dump(fields["Sounds"][:1])), canon(parse(ed))
    ed = ('(((TagName="Weapon.Trail.Normal.A"), (OnWeapon=True,Slot="TrailStart2",Scale=(X=1.000000,Y=1.000000,'
          'Z=1.000000),TagRequirementTrails=((OnWeapon=True,Slot="TrailStart2",Particle="/Script/Niagara.NiagaraSystem\''
          '/PBZVFXPack/VFX/BattleFX/MoYuan/NS_MoYuan_Trail_Basic_001.NS_MoYuan_Trail_Basic_001\'",Scale=(X=1.000000,'
          'Y=1.000000,Z=1.000000),TagRequirements=(IgnoreTags=(GameplayTags=((TagName="CharacterState.AbilityState.'
          'HeiMoShang.Buff"))))),(OnWeapon=True,Slot="TrailStart2",Particle="/Script/Niagara.NiagaraSystem\'/PBZVFXPack/'
          'VFX/BattleFX/MoYuan/NS_MoYuan_Trail_Charged_001.NS_MoYuan_Trail_Charged_001\'",Scale=(X=1.000000,Y=1.000000,'
          'Z=1.000000),TagRequirements=(RequireTags=(GameplayTags=((TagName="CharacterState.AbilityState.HeiMoShang.'
          'Buff")))))))))')
    assert canon(parse(ed)) == canon(from_dump(fields["Trails"][:1])), canon(parse(ed))
    got = canon(parse('("/Script/Engine.BlueprintGeneratedClass\'/P/Q.Q_C\'",(M="/Script/Engine.SkeletalMesh\'/H/S.S\'"))'))
    assert got == ["/p/q.q_c", {"M": "/h/s.s"}], got
    print("make_full_config self-check ok · %d fields · %d addresses" % (len(fields), len(refs)))


if unreal:
    main()
else:
    self_check()
