#!/usr/bin/env python3
"""Create Godot-compatible copies of selected source GLBs without changing originals."""
# Includes the B17 office-floor-shell source asset.
from __future__ import annotations

import hashlib
import json
import os
import pathlib
import struct
import subprocess
import tempfile

ROOT = pathlib.Path(".").resolve()
GLTFPACK = os.environ.get("GLTFPACK", "").strip()
INPUTS = [
    ROOT / "assets/tevy/city/mixed-tenant-block-v1-lod1.glb",
    ROOT / "assets/tevy/city/korean-villa-block-v1-lod1.glb",
    ROOT / "assets/tevy/city/red-cottage-v2-lod1.glb",
    ROOT / "assets/tevy/city/parking-garage-v2-lod0.glb",
    ROOT / "assets/tevy/city/village-shop-v2-lod0.glb",
    ROOT / "assets/tevy/city/pencil-building-v1-lod0.glb",
    ROOT / "assets/tevy/city/karaoke-building-v1-lod1.glb",
    ROOT / "assets/tevy/city/supermarket-shell-v2-lod0.glb",
    ROOT / "assets/tevy/city/village-house-v2-lod0.glb",
    ROOT / "assets/tevy/city/office-floor-shell-v2-lod1.glb",
    ROOT / "assets/tevy/city/concrete-frame-build-v1-lod1.glb",
    ROOT / "assets/tevy/city/izakaya-front-v1-lod1.glb",
    ROOT / "assets/tevy/city/noodle-kiosk-v1-lod1.glb",
    ROOT / "assets/tevy/city/noodle-shop-v1-lod1.glb",
    ROOT / "assets/tevy/city/roadside-diner-v2-lod1.glb",
    ROOT / "assets/tevy/vehicles/pit-garage-v1-lod0.glb",
    ROOT / "assets/tevy/vehicles/supercar-v2-lod0 (2).glb",
]
UNSUPPORTED = {"EXT_meshopt_compression", "KHR_mesh_quantization"}


def sha256(path: pathlib.Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def inspect_glb(path: pathlib.Path) -> dict:
    data = path.read_bytes()
    if len(data) < 20 or data[:4] != b"glTF":
        raise RuntimeError(f"Invalid GLB header: {path}")
    version, declared_length = struct.unpack_from("<II", data, 4)
    if version != 2 or declared_length != len(data):
        raise RuntimeError(f"Invalid GLB version/length: {path}")
    offset = 12
    document = None
    while offset + 8 <= len(data):
        chunk_length, chunk_type = struct.unpack_from("<I4s", data, offset)
        offset += 8
        chunk = data[offset:offset + chunk_length]
        if len(chunk) != chunk_length:
            raise RuntimeError(f"Truncated GLB chunk: {path}")
        offset += chunk_length
        if chunk_type == b"JSON":
            document = json.loads(chunk.rstrip(b" \\t\\r\\n\\0"))
            break
    if document is None:
        raise RuntimeError(f"Missing GLB JSON chunk: {path}")
    return {
        "bytes": len(data),
        "sha256": sha256(path),
        "nodes": len(document.get("nodes", [])),
        "meshes": len(document.get("meshes", [])),
        "materials": len(document.get("materials", [])),
        "extensions_used": sorted(document.get("extensionsUsed", [])),
        "extensions_required": sorted(document.get("extensionsRequired", [])),
    }


def main() -> None:
    if not GLTFPACK or not pathlib.Path(GLTFPACK).is_file():
        raise SystemExit("GLTFPACK must point to the downloaded gltfpack executable.")
    report = []
    for source in INPUTS:
        if not source.is_file():
            raise SystemExit(f"Required source model is missing: {source.relative_to(ROOT)}")
        source_info = inspect_glb(source)
        target = source.with_name(source.stem + ".godot.glb")
        with tempfile.TemporaryDirectory(prefix="mika-gltf-") as temp_dir:
            temporary_output = pathlib.Path(temp_dir) / target.name
            subprocess.run(
                [GLTFPACK, "-i", str(source), "-o", str(temporary_output), "-noq", "-kn", "-km"],
                check=True,
                timeout=300,
            )
            if not temporary_output.is_file() or temporary_output.stat().st_size == 0:
                raise RuntimeError(f"gltfpack produced no output for {source.name}")
            converted_info = inspect_glb(temporary_output)
            remaining = UNSUPPORTED.intersection(converted_info["extensions_required"])
            if remaining:
                raise RuntimeError(
                    f"Unsupported required extensions remain in {target.name}: {sorted(remaining)}"
                )
            if converted_info["nodes"] == 0 or converted_info["meshes"] == 0:
                raise RuntimeError(f"Converted model has no renderable node/mesh: {target.name}")
            target.write_bytes(temporary_output.read_bytes())
        report.append({
            "source": str(source.relative_to(ROOT)),
            "converted_copy": str(target.relative_to(ROOT)),
            "source_report": source_info,
            "converted_report": inspect_glb(target),
            "source_preserved": source.is_file() and sha256(source) == source_info["sha256"],
            "conversion": "gltfpack -noq -kn -km; no decimation or scale operation requested",
        })
        if not report[-1]["source_preserved"]:
            raise RuntimeError(f"Source file changed during conversion: {source}")
        print(
            f"Converted {source.name}: {source_info['bytes']:,} -> "
            f"{report[-1]['converted_report']['bytes']:,} bytes; "
            f"required extensions={report[-1]['converted_report']['extensions_required']}"
        )
    report_path = ROOT / "assets/tevy/converted-models-report.json"
    report_path.parent.mkdir(parents=True, exist_ok=True)
    report_path.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote conversion report: {report_path.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
