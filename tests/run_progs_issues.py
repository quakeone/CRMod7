#!/usr/bin/env python3
"""Exercise the progs_dump entity fixes in a temporary QSS-M dedicated server.

Covers vials, shards, crate drops, func_laser, trigger_heal, Overload resets,
pause freezing and optional assets. The test mod ships one progs_dump asset
(progs/s_null.spr) and leaves the rest out, to check both paths.

Usage: python3 tests/run_progs_issues.py --engine /path/to/QSS-M --pak0 /path/to/id1/pak0.pak
"""
import argparse
from pathlib import Path
import re
import shutil
import struct
import subprocess
import tempfile


def null_sprite():
    """A valid one-pixel, fully transparent Quake sprite."""
    header = struct.pack("<4siifiiifi", b"IDSP", 1, 0, 1.0, 1, 1, 1, 0.0, 0)
    frame = struct.pack("<iiiii", 0, 0, 0, 1, 1) + bytes([255])
    return header + frame


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--engine", type=Path, required=True)
    parser.add_argument("--pak0", type=Path, required=True)
    parser.add_argument("--compiler", type=Path)
    args = parser.parse_args()
    repo = Path(__file__).resolve().parents[1]
    compiler = (args.compiler or repo / "src/fteqcc").resolve()

    with tempfile.TemporaryDirectory(prefix="crmod-progs-issues-") as work:
        root = Path(work)
        source = root / "src"
        mod = root / "testmod"
        source.mkdir()
        (mod / "maps").mkdir(parents=True)
        (mod / "progs").mkdir(parents=True)
        (mod / "configs/maps").mkdir(parents=True)
        (root / "id1").mkdir()
        (root / "id1/pak0.pak").symlink_to(args.pak0.resolve())
        pak1 = args.pak0.resolve().with_name("pak1.pak")
        if pak1.exists():
            (root / "id1/pak1.pak").symlink_to(pak1)
        engine = args.engine.resolve()
        # The macOS launcher changes cwd to its app's parent even with -basedir.
        # Copy the bundle so console logs also remain inside the temporary tree.
        bundle = next((p for p in engine.parents if p.suffix == ".app"), None)
        if bundle:
            shutil.copytree(bundle, root / bundle.name, symlinks=True)
            engine = root / bundle.name / engine.relative_to(bundle)
        for path in (repo / "src").iterdir():
            if path.suffix in {".qc", ".src"}:
                shutil.copy2(path, source / path.name)

        # Keep real BSP geometry but omit unrelated map entities and startup.
        with args.pak0.open("rb") as pak:
            magic, directory, size = struct.unpack("<4sii", pak.read(12))
            assert magic == b"PACK"
            pak.seek(directory)
            entries = list(struct.iter_unpack("<56sii", pak.read(size)))
            _, offset, length = next(e for e in entries if e[0].split(b"\0")[0] == b"maps/start.bsp")
            pak.seek(offset)
            bsp = bytearray(pak.read(length))
        entities = b'{\n"classname" "worldspawn"\n}\n\0'
        struct.pack_into("<ii", bsp, 4, len(bsp), len(entities))
        bsp.extend(entities)
        (mod / "maps/progs_issues_test.bsp").write_bytes(bsp)
        (mod / "progs/s_null.spr").write_bytes(null_sprite())
        (mod / "progs/pi_loose.spr").write_bytes(null_sprite())  # loose, not in any pak

        world = source / "world.qc"
        code, count = re.subn(r"(void\s*\(\s*\)\s*)worldspawn(\s*=)",
                              r"\1pi_original_worldspawn\2", world.read_text(encoding="latin1"))
        assert count == 1
        world.write_text(code, encoding="latin1")
        shutil.copy2(repo / "tests/progs_issues_override.qc", source / "progs_issues_override.qc")
        progs = source / "progs.src"
        progs.write_text(progs.read_text() + "\nprogs_issues_override.qc\n")
        build = subprocess.run([str(compiler), "-src", "."], cwd=source, capture_output=True, text=True)
        assert build.returncode == 0 and (source / "progs.dat").exists(), build.stdout + build.stderr
        print("Server QuakeC build passed")
        shutil.copy2(source / "progs.dat", mod / "progs.dat")

        (mod / "server.cfg").write_text("map progs_issues_test\n")
        for logfile in root.rglob("qconsole.log"):
            logfile.unlink()
        # Two client slots: pickups stuffcmd their toucher, which must be a client.
        result = subprocess.run(
            [str(engine), "-nolauncher", "-basedir", str(root), "-nohome",
             "-dedicated", "4", "-noudp", "-nocdaudio", "-nosound",
             "-condebug", "-game", "testmod"],
            cwd=root, capture_output=True, timeout=30)
        output = (result.stdout + result.stderr).decode("latin1")
        for logfile in root.rglob("qconsole.log"):
            output += logfile.read_text(encoding="latin1")
        passed = "PROGS ISSUES TEST PASSED:" in output and "PROGS ISSUES TEST FAILED:" not in output
        assert result.returncode == 0 and passed, f"Engine exit {result.returncode}:\n{output}"
        print(next(line for line in output.splitlines() if "PROGS ISSUES TEST PASSED:" in line))


if __name__ == "__main__":
    main()
