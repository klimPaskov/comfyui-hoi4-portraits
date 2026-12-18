#!/usr/bin/env python3
"""Install the workflows and sample inputs into an existing ComfyUI."""

from __future__ import annotations

import argparse
import json
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
WORKFLOW_FILENAMES = (
    "hoi4_portrait_source.json",
    "hoi4_portrait_text_to_image.json",
    "hoi4_portrait_batch.json",
    "hoi4_portrait_processing_only.json",
)


def _copy(source: Path, destination: Path) -> None:
    destination.parent.mkdir(parents=True, exist_ok=True)
    if destination.is_file() and destination.read_bytes() == source.read_bytes():
        return
    shutil.copy2(source, destination)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--comfyui-root", required=True, type=Path)
    args = parser.parse_args(argv)
    comfy_root = args.comfyui_root.expanduser().resolve()
    if not (comfy_root / "main.py").is_file():
        parser.error("--comfyui-root must point to a ComfyUI checkout containing main.py")
    workflow_destination = comfy_root / "user" / "default" / "workflows" / "hoi4_portraits"
    workflow_destination.mkdir(parents=True, exist_ok=True)
    api_names = [
        name[: -len(".json")] + ".api.json"
        for name in WORKFLOW_FILENAMES
        if (ROOT / "workflows" / (name[: -len(".json")] + ".api.json")).is_file()
    ]
    desired_names = set(WORKFLOW_FILENAMES) | set(api_names)
    removed = []
    for stale in sorted(workflow_destination.iterdir()):
        if stale.is_file() and stale.name not in desired_names:
            stale.unlink()
            removed.append(str(stale))
    installed = []
    for source_name in WORKFLOW_FILENAMES:
        source = ROOT / "workflows" / source_name
        if not source.is_file():
            parser.error(f"packaged workflow file not found: {source}")
        destination = workflow_destination / source.name
        _copy(source, destination)
        installed.append(str(destination))
    for api_name in api_names:
        destination = workflow_destination / api_name
        _copy(ROOT / "workflows" / api_name, destination)
        installed.append(str(destination))
    for background in sorted((ROOT / "backgrounds").glob("*.png")):
        _copy(background, comfy_root / "input" / background.name)
    sample_source = ROOT / "source_portrait.jpg"
    if not sample_source.is_file():
        sample_source = ROOT / "docs" / "assets" / "examples" / "source_portrait.jpg"
    _copy(sample_source, comfy_root / "input" / "source_portrait.jpg")
    (comfy_root / "input" / "hoi4_portraits_batch").mkdir(parents=True, exist_ok=True)
    for relative in ("1024x1365", "1024x1365/processed", "1024x1365/restored", "156x210", "156x210/dds"):
        (comfy_root / "output" / "hoi4_portraits" / relative).mkdir(parents=True, exist_ok=True)
    custom_node_source = ROOT / "custom_nodes" / "hoi4_portraits"
    custom_node_destination = comfy_root / "custom_nodes" / "hoi4_portraits"
    legacy_custom_node = comfy_root / "custom_nodes" / "adaptive_portrait_crop"
    if legacy_custom_node.is_dir():
        shutil.rmtree(legacy_custom_node)
    for source in sorted(custom_node_source.rglob("*")):
        if source.is_file() and "__pycache__" not in source.parts and source.name != ".DS_Store" and source.suffix != ".pyc":
            _copy(source, custom_node_destination / source.relative_to(custom_node_source))
    print(
        json.dumps(
            {
                "status": "PASS",
                "workflows": installed,
                "stale_workflows_removed": removed,
                "custom_nodes_installed": [str(custom_node_destination)],
            },
            indent=2,
        )
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
