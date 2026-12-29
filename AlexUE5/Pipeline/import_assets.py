"""Unreal Engine 5 Editor Python Asset Import Pipeline for AlexHunter.

Run inside UE5 Editor:
    Tools -> Execute Python Script -> AlexUE5/Pipeline/import_assets.py

Automates:
  1. Importing DT_Species.csv into /Game/Data/DT_Species (FAlexSpeciesRow)
  2. Batch-importing Skeletal Meshes (Characters/Beasts FBX/GLB) into /Game/Characters/
  3. Batch-importing Static Meshes (Props/Foliage FBX/GLB) with Nanite enabled into /Game/Environment/
  4. Batch-importing PBR Textures (BaseColor sRGB, Normal BC5, ORM Linear) into /Game/Textures/
"""

from pathlib import Path
import unreal


PROJECT_ROOT = Path(unreal.Paths.project_dir()).resolve()
RAW_ASSETS_DIR = PROJECT_ROOT / "RawAssets"
SPECIES_CSV = PROJECT_ROOT / "Data" / "DT_Species.csv"


def _build_task(filename: Path, dest_path: str, options=None) -> unreal.AssetImportTask:
    task = unreal.AssetImportTask()
    task.filename = str(filename)
    task.destination_path = dest_path
    task.automated = True
    task.replace_existing = True
    task.save = True
    if options is not None:
        task.options = options
    return task


def import_species_datatable() -> None:
    if not SPECIES_CSV.exists():
        unreal.log_warning(f"Species CSV not found: {SPECIES_CSV}")
        return

    factory = unreal.CSVImportFactory()
    factory.automated_import_settings.import_row_struct = unreal.load_object(
        None, "/Script/AlexHunter.AlexSpeciesRow"
    )
    task = _build_task(SPECIES_CSV, "/Game/Data")
    task.destination_name = "DT_Species"
    task.factory = factory
    unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks([task])
    unreal.log("Imported /Game/Data/DT_Species")


def _dest_subpath(base_dir: Path, file_path: Path, root_game_path: str, include_stem: bool = False) -> str:
    rel_parent = file_path.parent.relative_to(base_dir).as_posix()
    parts = [root_game_path.rstrip("/")]
    if rel_parent and rel_parent != ".":
        parts.append(rel_parent)
    if include_stem:
        parts.append(file_path.stem)
    return "/".join(parts)


def import_skeletal_meshes() -> None:
    char_dir = RAW_ASSETS_DIR / "Characters"
    if not char_dir.exists():
        return

    tasks = []
    for ext in ("*.fbx", "*.glb"):
        for f in char_dir.rglob(ext):
            opts = unreal.FbxImportUI()
            opts.import_mesh = True
            opts.import_as_skeletal = True
            opts.import_animations = True
            opts.import_materials = True
            opts.import_textures = True
            opts.mesh_type_to_import = unreal.FBXImportType.FBXIT_SKELETAL_MESH
            dest = _dest_subpath(char_dir, f, "/Game/Characters", include_stem=True)
            tasks.append(_build_task(f, dest, opts))

    if tasks:
        unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks(tasks)
        unreal.log(f"Imported {len(tasks)} skeletal mesh asset(s)")


def import_nanite_static_meshes() -> None:
    env_dir = RAW_ASSETS_DIR / "Environment"
    if not env_dir.exists():
        return

    tasks = []
    for ext in ("*.fbx", "*.glb"):
        for f in env_dir.rglob(ext):
            opts = unreal.FbxImportUI()
            opts.import_mesh = True
            opts.import_as_skeletal = False
            opts.static_mesh_import_data.combine_meshes = True
            opts.static_mesh_import_data.build_nanite = True
            dest = _dest_subpath(env_dir, f, "/Game/Environment")
            tasks.append(_build_task(f, dest, opts))

    if tasks:
        unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks(tasks)
        unreal.log(f"Imported {len(tasks)} Nanite static mesh asset(s)")


def import_pbr_textures() -> None:
    tex_dir = RAW_ASSETS_DIR / "Textures"
    if not tex_dir.exists():
        return

    tasks = []
    for ext in ("*.png", "*.tga", "*.exr"):
        for f in tex_dir.rglob(ext):
            dest = _dest_subpath(tex_dir, f, "/Game/Textures")
            tasks.append(_build_task(f, dest))

    if not tasks:
        return

    unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks(tasks)
    for task in tasks:
        for asset_path in task.imported_object_paths:
            tex = unreal.EditorAssetLibrary.load_asset(asset_path)
            if not isinstance(tex, unreal.Texture2D):
                continue
            name = tex.get_name().lower()
            if "normal" in name or name.endswith("_n"):
                tex.compression_settings = unreal.TextureCompressionSettings.TC_NORMALMAP
                tex.srgb = False
            elif any(k in name for k in ("orm", "rough", "metal", "ao")):
                tex.compression_settings = unreal.TextureCompressionSettings.TC_MASKS
                tex.srgb = False
            else:
                tex.srgb = True
            unreal.EditorAssetLibrary.save_loaded_asset(tex)
    unreal.log(f"Imported and configured {len(tasks)} PBR texture(s)")


def run_all() -> None:
    import_species_datatable()
    import_skeletal_meshes()
    import_nanite_static_meshes()
    import_pbr_textures()
    unreal.log("AlexHunter UE5 asset import pipeline finished.")


if __name__ == "__main__":
    run_all()
