"""pak-2b: makes the stand-in Blueprint PBZ_MainWeaponConfig and our config Weapon_Hun_MoYuanSanguine.

Run in the editor: Tools > Execute Python Script > this file. Safe to run again: it reuses what exists and
sets the same values. Every line it prints starts with "MYS make_config:" in the Output Log; the last one is
"done" or "ERROR ...".

- The stand-in Blueprint goes to /PBZCombatAsset/Prototypes/Config/ (the game's path), with the C++ class
  MYS_MainWeaponConfigFields as parent. It is never cooked into the mod's pak.
- Our config goes to /Game/Mods/MoYuanSanguine/ and gets the PrlgS values that point at no other asset
  (pak-2a value dump, 2026-12-22). Fields that point at abilities, meshes and so on stay empty until pak-2c.
- MYS_Label (pak-1) gets "Apply Recursively" off, so the stand-ins our config points at stay out of chunk 1.
"""
import unreal

BP_DIR, BP_NAME = "/PBZCombatAsset/Prototypes/Config", "PBZ_MainWeaponConfig"
CONFIG_DIR, CONFIG_NAME = "/Game/Mods/MoYuanSanguine", "Weapon_Hun_MoYuanSanguine"
LABEL = "/Game/Mods/MoYuanSanguine/MYS_Label"

MULTIPLIERS = ('(((TagName="Damage.Attack.Target.PhysicalDamage"), 1.620000),'
               '((TagName="Damage.Attack.Target.DeflectAngerDamage"), 0.000000),'
               '((TagName="Damage.Attack.Target.AngerDamage"), 1.200000))')
# C++ field name (editor/Plugins/PBZCombatAsset/.../PBZStandIns.h) -> value in Unreal's text form.
FIELDS = [
    ("QualityMultiplier", "1.000000"),
    ("ShachiQualityMultiplier", "1.000000"),
    ("WeaponEquipTags", '(GameplayTags=((TagName="Weapon.Type.HeiMoShang"),'
                        '(TagName="Bullet.Tag.Feature.ShieldBreakLevel.Normal"),'
                        '(TagName="Weapon.Type.Global.SingleHanded")))'),
    ("ChangeWeaponCooldown", "15.000000"),
    ("DeflectAttachSockets", '("hand_r")'),
    ("WeaponAttackMultipliers", MULTIPLIERS),
    ("WeaponAttackMultipliersNormalized", MULTIPLIERS),
    ("bUnarmShown", "True"),
    ("bUnequipShown", "False"),
]
TAGS = ["Weapon.Type.HeiMoShang", "Bullet.Tag.Feature.ShieldBreakLevel.Normal", "Weapon.Type.Global.SingleHanded",
        "Damage.Attack.Target.PhysicalDamage", "Damage.Attack.Target.DeflectAngerDamage",
        "Damage.Attack.Target.AngerDamage"]


def log(msg):
    unreal.log("MYS make_config: " + msg)


def fail(msg):
    unreal.log_error("MYS make_config: ERROR " + msg)
    raise RuntimeError(msg)


def main():
    assets = unreal.get_editor_subsystem(unreal.EditorAssetSubsystem)
    tools = unreal.AssetToolsHelpers.get_asset_tools()
    pak = unreal.MYS_PakTools

    missing = [t for t in TAGS if not pak.is_tag_known(t)]
    if missing:
        fail("tags unknown: " + ", ".join(missing) + " (is Config/Tags/MoYuanSanguine.ini in the project?)")

    bp_path = BP_DIR + "/" + BP_NAME
    if assets.does_asset_exist(bp_path):
        bp = assets.load_asset(bp_path)
        log("stand-in Blueprint found · " + bp_path)
    else:
        factory = unreal.BlueprintFactory()
        factory.set_editor_property("parent_class", unreal.MYS_MainWeaponConfigFields)
        bp = tools.create_asset(BP_NAME, BP_DIR, unreal.Blueprint, factory)
        if bp is None:
            fail("stand-in Blueprint not made at " + bp_path + " (is the PBZCombatAsset plugin enabled?)")
        log("stand-in Blueprint made · " + bp_path)
    unreal.BlueprintEditorLibrary.compile_blueprint(bp)
    assets.save_loaded_asset(bp, False)
    cls = unreal.BlueprintEditorLibrary.generated_class(bp)
    if cls is None or cls.get_name() != BP_NAME + "_C":
        fail("stand-in class is " + (cls.get_name() if cls else "missing") + ", expected " + BP_NAME + "_C")

    cfg_path = CONFIG_DIR + "/" + CONFIG_NAME
    if assets.does_asset_exist(cfg_path):
        cfg = assets.load_asset(cfg_path)
        log("config found · " + cfg_path)
    else:
        factory = unreal.DataAssetFactory()
        factory.set_editor_property("data_asset_class", cls)
        cfg = tools.create_asset(CONFIG_NAME, CONFIG_DIR, cls, factory)
        if cfg is None:
            fail("config not made at " + cfg_path)
        log("config made · " + cfg_path)
    if cfg.get_class().get_name() != BP_NAME + "_C":
        fail("config class is " + cfg.get_class().get_name() + ", expected " + BP_NAME + "_C")

    for name, text in FIELDS:
        if not pak.set_field_from_text(cfg, name, text):
            fail("field " + name + " not set from " + text)
        log("set " + name + " = " + pak.get_field_text(cfg, name))
    assets.save_loaded_asset(cfg, False)

    if assets.does_asset_exist(LABEL):
        label = assets.load_asset(LABEL)
        if not pak.set_field_from_text(label, "Rules", "(bApplyRecursively=False)"):
            fail("MYS_Label: Apply Recursively not set; untick it by hand in MYS_Label")
        assets.save_loaded_asset(label, False)
        log("MYS_Label Rules = " + pak.get_field_text(label, "Rules"))
    else:
        log("MYS_Label not found at " + LABEL + ": untick Apply Recursively by hand in your label")

    log("done · " + str(len(FIELDS)) + " fields set · class " + cls.get_name())


main()
