#!/usr/bin/env python3
"""Measure Quake maps and write configs/mapsizes.cfg for the CRMod7 vote menu.

For every map in a game directory (loose maps/*.bsp and maps inside *.pak
files) this reads, without loading the map in an engine:

  * spawn points: info_player_deathmatch, plus CTF team spawns, honouring
    maps/<name>.ent entity overrides the same way QSS-M does;
  * spawn spread: the mean distance between those spawn points, in feet;
  * floor area: the world model's floor faces in square feet, using the same
    rules as QSS-M's `mapsize` command (Mod_CalcBSPFileSurfaceAreas in
    Quake/gl_model.c). Keep TOOL_TEXTURES and MIN_FLOOR_NORMAL in step with it.

Usage:
  python3 tools/mapsizes.py /path/to/id1                  # table of measurements
  python3 tools/mapsizes.py /path/to/id1 --cfg out.cfg    # write mapsizes.cfg
  python3 tools/mapsizes.py /path/to/id1 --cfg out.cfg --only configs/warp.cfg

--only limits the cfg to maps named in a warp.cfg (other maps are ignored by
CRMod7 anyway). Hand-tuned lines in an existing cfg are kept when they end in
a "// manual" comment; every other line is regenerated.

Standard library only; no engine needed.
"""
import argparse
import math
import os
import re
import struct
import sys

MIN_FLOOR_NORMAL = 0.7  # QSS-M: matches MIN_STEP_NORMAL in pmove.c
TOOL_TEXTURES = ("trigger", "clip", "skip", "hint", "null", "nodraw", "playerclip", "monsterclip")
PLAYER_HEIGHT_QU = 56.0
HUMAN_HEIGHT_FT = 5.75
QU2_PER_SQFT = (PLAYER_HEIGHT_QU / HUMAN_HEIGHT_FT) ** 2

BSP29, BSP2_2PSB, BSP2 = 29, b"2PSB", b"BSP2"
LUMP_ENTITIES, LUMP_PLANES, LUMP_TEXTURES, LUMP_VERTEXES = 0, 1, 2, 3
LUMP_TEXINFO, LUMP_FACES, LUMP_EDGES, LUMP_SURFEDGES, LUMP_MODELS = 6, 7, 12, 13, 14

DM_SPAWN = "info_player_deathmatch"
TEAM_SPAWNS = ("info_player_team1", "info_player_team2")


# ---------------------------------------------------------------- sources

def scan_gamedir(gamedir):
    """Return {mapname: (source label, bsp bytes loader, ent text or None)}.

    QSS-M mounts the directory first and packs over it, numbered pakN.pak in
    order and then other *.pak alphabetically, so later packs win and any
    pack beats a loose file. .ent overrides are looked up the same way.
    """
    loose_maps, loose_ents = {}, {}
    maps_dir = os.path.join(gamedir, "maps")
    if os.path.isdir(maps_dir):
        for fn in os.listdir(maps_dir):
            path = os.path.join(maps_dir, fn)
            name, ext = os.path.splitext(fn)
            if not os.path.isfile(path):
                continue
            if ext.lower() == ".bsp":
                loose_maps[name.lower()] = ("maps/" + fn, _file_loader(path))
            elif ext.lower() == ".ent":
                loose_ents[name.lower()] = path

    maps = dict(loose_maps)
    ents = {k: _read_text(v) for k, v in loose_ents.items()}

    for pak in _pak_mount_order(gamedir):
        for entry, offset, length in _pak_entries(pak):
            m = re.fullmatch(r"maps/([^/]+)\.(bsp|ent)", entry, re.I)
            if not m:
                continue
            name, ext = m.group(1).lower(), m.group(2).lower()
            label = "%s:%s" % (os.path.basename(pak), entry)
            if ext == "bsp":
                maps[name] = (label, _pak_loader(pak, offset, length))
            else:
                ents[name] = _pak_loader(pak, offset, length)().decode("latin1")

    return {name: (label, loader, ents.get(name)) for name, (label, loader) in maps.items()}


def _pak_mount_order(gamedir):
    paks = [f for f in os.listdir(gamedir) if f.lower().endswith(".pak")]
    numbered = sorted((f for f in paks if re.fullmatch(r"pak\d+\.pak", f, re.I)),
                      key=lambda f: int(re.findall(r"\d+", f)[0]))
    named = sorted(f for f in paks if f not in numbered)
    return [os.path.join(gamedir, f) for f in numbered + named]


def _pak_entries(path):
    with open(path, "rb") as f:
        magic, diroff, dirlen = struct.unpack("<4sii", f.read(12))
        if magic != b"PACK":
            return []
        f.seek(diroff)
        data = f.read(dirlen)
    out = []
    for name, offset, length in struct.iter_unpack("<56sii", data[: dirlen - dirlen % 64]):
        out.append((name.split(b"\0")[0].decode("latin1"), offset, length))
    return out


def _file_loader(path):
    def load():
        with open(path, "rb") as f:
            return f.read()
    return load


def _pak_loader(path, offset, length):
    def load():
        with open(path, "rb") as f:
            f.seek(offset)
            return f.read(length)
    return load


def _read_text(path):
    with open(path, "rb") as f:
        return f.read().decode("latin1")


# ---------------------------------------------------------------- measuring

def measure(bsp, ent_override=None):
    """Return dict(dm_spawns, team_spawns, spread_ft, floor_sqft) or raise ValueError."""
    if len(bsp) < 4 + 15 * 8:
        raise ValueError("too short")
    ident = bsp[:4]
    version = struct.unpack_from("<i", bsp, 0)[0]
    if version == BSP29:
        bsp2 = False
    elif ident in (BSP2, BSP2_2PSB):
        bsp2 = True
    else:
        raise ValueError("not a Quake 1 BSP (version %r)" % ident)

    lumps = [struct.unpack_from("<ii", bsp, 4 + i * 8) for i in range(15)]

    def lump(i):
        ofs, length = lumps[i]
        if ofs < 0 or length < 0 or ofs + length > len(bsp):
            raise ValueError("bad lump %d" % i)
        return ofs, length

    if ent_override is not None:
        entities = ent_override
    else:
        ofs, length = lump(LUMP_ENTITIES)
        entities = bsp[ofs: ofs + length].split(b"\0")[0].decode("latin1")
    dm_points, team_points = [], []
    for ent in _entities(entities):
        cls = ent.get("classname", "").lower()
        if cls == DM_SPAWN:
            dm_points.append(_origin(ent))
        elif cls in TEAM_SPAWNS:
            team_points.append(_origin(ent))
    dm_spawns, team_spawns = len(dm_points), len(team_points)

    return {"dm_spawns": dm_spawns, "team_spawns": team_spawns,
            "spread_ft": spawn_spread(dm_points or team_points),
            "floor_sqft": _floor_area(bsp, lump, bsp2) / QU2_PER_SQFT}


def _entities(text):
    """Yield each {key: value} block of an entity lump or .ent file."""
    for block in re.findall(r"\{([^{}]*)\}", text):
        yield {k.lower(): v for k, v in re.findall(r'"([^"]*)"\s+"([^"]*)"', block)}


def _origin(ent):
    try:
        x, y, z = (float(v) for v in ent.get("origin", "0 0 0").split()[:3])
    except ValueError:
        return None
    return x, y, z


def spawn_spread(points):
    """Mean distance between spawn points, in feet (0 for fewer than two).

    A rough measure of how much of the map play actually covers: maps whose
    floor area is mostly unreachable or decorative have tightly packed spawns,
    while sprawling maps spread their spawns out.
    """
    pts = [p for p in points if p is not None]
    if len(pts) < 2:
        return 0.0
    total, pairs = 0.0, 0
    for i in range(len(pts)):
        for j in range(i + 1, len(pts)):
            total += math.dist(pts[i], pts[j])
            pairs += 1
    return total / pairs / (PLAYER_HEIGHT_QU / HUMAN_HEIGHT_FT)


def _floor_area(bsp, lump, bsp2):
    m_ofs, m_len = lump(LUMP_MODELS)
    # dmodel_t: mins[3] maxs[3] origin[3] headnode[4] visleafs firstface numfaces
    firstface, numfaces = struct.unpack_from("<ii", bsp, m_ofs + 9 * 4 + 4 * 4 + 4)

    p_ofs, p_len = lump(LUMP_PLANES)
    planes = [struct.unpack_from("<4fi", bsp, p_ofs + i * 20) for i in range(p_len // 20)]
    v_ofs, v_len = lump(LUMP_VERTEXES)
    verts = list(struct.iter_unpack("<3f", bsp[v_ofs: v_ofs + v_len - v_len % 12]))
    e_ofs, e_len = lump(LUMP_EDGES)
    esz, efmt = (8, "<2I") if bsp2 else (4, "<2H")
    edges = list(struct.iter_unpack(efmt, bsp[e_ofs: e_ofs + e_len - e_len % esz]))
    s_ofs, s_len = lump(LUMP_SURFEDGES)
    surfedges = list(struct.iter_unpack("<i", bsp[s_ofs: s_ofs + s_len - s_len % 4]))
    t_ofs, t_len = lump(LUMP_TEXINFO)
    texinfo_miptex = [struct.unpack_from("<ii", bsp, t_ofs + i * 40 + 32) for i in range(t_len // 40)]
    texnames = _texture_names(bsp, lump)

    f_ofs, f_len = lump(LUMP_FACES)
    fsz, ffmt = (28, "<iiiiiBBBBi") if bsp2 else (20, "<hhihhBBBBi")
    numfaces_total = f_len // fsz
    if firstface < 0 or numfaces < 0 or firstface + numfaces > numfaces_total:
        raise ValueError("bad world model faces")

    def vertex(surfedge_index):
        if not 0 <= surfedge_index < len(surfedges):
            return None
        e = surfedges[surfedge_index][0]
        idx, slot = (e, 0) if e >= 0 else (-e, 1)
        if idx >= len(edges):
            return None
        vi = edges[idx][slot]
        return verts[vi] if vi < len(verts) else None

    floor = 0.0
    for i in range(firstface, firstface + numfaces):
        planenum, side, firstedge, nedges, texinfo = struct.unpack_from(ffmt, bsp, f_ofs + i * fsz)[:5]
        if not 0 <= planenum < len(planes) or not 0 <= texinfo < len(texinfo_miptex):
            continue
        if firstedge < 0 or nedges < 3 or firstedge + nedges > len(surfedges):
            continue
        miptex, flags = texinfo_miptex[texinfo]
        name = texnames.get(miptex)
        if name is None:
            name = "notexture2" if flags & 1 else "notexture"
        lname = name.lower()
        if lname.startswith("sky") or lname.startswith(TOOL_TEXTURES):
            continue

        nz = planes[planenum][2]
        if side:
            nz = -nz
        if nz <= MIN_FLOOR_NORMAL:
            continue  # wall or ceiling
        v0 = vertex(firstedge)
        if v0 is None:
            continue
        sx = sy = sz = 0.0
        ok = True
        for k in range(1, nedges - 1):
            v1, v2 = vertex(firstedge + k), vertex(firstedge + k + 1)
            if v1 is None or v2 is None:
                ok = False
                break
            ax, ay, az = v1[0] - v0[0], v1[1] - v0[1], v1[2] - v0[2]
            bx, by, bz = v2[0] - v0[0], v2[1] - v0[1], v2[2] - v0[2]
            sx += ay * bz - az * by
            sy += az * bx - ax * bz
            sz += ax * by - ay * bx
        if ok:
            floor += 0.5 * math.sqrt(sx * sx + sy * sy + sz * sz)
    return floor


def _texture_names(bsp, lump):
    ofs, length = lump(LUMP_TEXTURES)
    if length < 4:
        return {}
    count = struct.unpack_from("<i", bsp, ofs)[0]
    if count <= 0 or count > (length - 4) // 4:
        return {}
    names = {}
    table = 4 + count * 4
    for i in range(count):
        dataofs = struct.unpack_from("<i", bsp, ofs + 4 + i * 4)[0]
        if dataofs < table or dataofs + 16 > length:
            continue
        names[i] = bsp[ofs + dataofs: ofs + dataofs + 16].split(b"\0")[0].decode("latin1")
    return names


# ---------------------------------------------------------------- ranges

# Size combines floor area with spawn spread. Floor area alone overrates maps
# with lots of decorative or unreachable floor (chokerb1: 89k sq ft, but its
# spawns sit as close together as aerowalk's) and underrates tall, spread-out
# ones. effective_sqft is the geometric mean of floor area and an area built
# from spread: SPREAD_K * spread^2, where SPREAD_K makes the two agree at the
# median of the denver -dm- rotation (Dec 2026: 28,320 sq ft, 98 ft).
SPREAD_K = 2.95

# Bands on effective_sqft. Cut points keep the same number of denver -dm-
# rotation maps per band as the original floor-only bands (11/16/11/11/2),
# so spread changes which maps land where, not how many. A starting point:
# tune any map with a "// manual" line.
BANDS = (
    (22000, 0, 6),    # tiny: aerowalk, ztndm3, edc, utressor
    (28000, 0, 8),    # small: dm4, dm6, skull, bravado
    (37000, 3, 10),   # medium: ultrav, nova, tox, blizz2
    (47000, 4, 0),    # large: dm2, castlev2, bombsite_b1, chokerb1
    (None, 6, 0),     # huge: dm3, e1m2, sanctum, pocket
)


def effective_sqft(m):
    if m["spread_ft"] <= 0:
        return m["floor_sqft"]  # fewer than two spawns: floor area only
    return math.sqrt(m["floor_sqft"] * SPREAD_K * m["spread_ft"] ** 2)


def player_range(m):
    size = effective_sqft(m)
    for limit, lo, hi in BANDS:
        if limit is None or size < limit:
            break
    spawns = m["dm_spawns"] or m["team_spawns"]
    if 0 < spawns <= 4:
        lo, hi = 0, 4
    return lo, hi


# ---------------------------------------------------------------- output

def warp_names(path):
    names = []
    with open(path, "rb") as f:
        lines = f.read().decode("latin1").splitlines()
    i = 0
    while i < len(lines):
        tok = lines[i].split()
        if not tok or tok[0].startswith("//") or tok[0] == "#":
            i += 1
            continue
        if tok[0] == "****":
            i += 1
            continue
        names.append(tok[0].lower())
        i += 3  # name, title, author
    return names


def manual_lines(path):
    keep = {}
    if path and os.path.exists(path):
        with open(path) as f:
            for line in f:
                tok = line.split()
                if len(tok) >= 3 and not tok[0].startswith("//") and "// manual" in line:
                    keep[tok[0].lower()] = line.rstrip("\n")
    return keep


HEADER = """// ================================================================================================
//
//  M A P S I Z E S . C F G  -  Player Ranges for the Next-Map Vote
//
//  Generated by tools/mapsizes.py from each map's spawn points and floor area.
//  When intermission starts the vote menu counts the players in the game that
//  just ended (spectators and AFK players excluded) and prefers maps whose
//  range fits: first maps inside their range, then maps within 2 players of
//  it, then any map in the rotation.
//
//  Recently played maps are skipped first, so a small pool doesn't repeat.
//  cr_vote_recent_count (default 8, 0 = off) sets how many maps it remembers;
//  cr_vote_recent_maps holds the list.
//
//  Slot 5 is a wildcard one size up: a map whose minimum is 1-2 players above
//  the current count, for servers that are filling up. If none qualifies it
//  is an ordinary fitting map. cr_vote_wildcard 0 turns it off.
//
//  One map per line: <bsp name> <min players> <max players>   (0 = no bound)
//  Maps not listed are never filtered. Lines ending in "// manual" are kept
//  when the file is regenerated; edit those freely.
//
//  Columns after // are the measurements: spawns, spawn spread (mean distance
//  between spawns), floor area, and the effective size the range comes from.
//
// ================================================================================================

"""


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("gamedir", help="game directory holding maps/ and *.pak (e.g. id1)")
    ap.add_argument("--cfg", help="write a mapsizes.cfg here (keeps // manual lines)")
    ap.add_argument("--only", help="limit to maps named in this warp.cfg")
    args = ap.parse_args()

    sources = scan_gamedir(args.gamedir)
    wanted = None
    if args.only:
        wanted = warp_names(args.only)
        missing = [n for n in wanted if n not in sources]
        if missing:
            print("warp.cfg maps not found in %s: %s" % (args.gamedir, " ".join(sorted(set(missing)))), file=sys.stderr)

    results = {}
    for name in sorted(sources):
        if wanted is not None and name not in wanted:
            continue
        label, loader, ent = sources[name]
        try:
            results[name] = measure(loader(), ent)
        except (ValueError, struct.error, IndexError) as exc:
            print("skip %s (%s): %s" % (name, label, exc), file=sys.stderr)

    if not args.cfg:
        print("%-24s %6s %6s %9s %9s  %s" % ("map", "dm", "team", "spread_ft", "floor_ft2", "range"))
        for name, m in results.items():
            lo, hi = player_range(m)
            print("%-24s %6d %6d %9.0f %9.0f  %d-%s" % (name, m["dm_spawns"], m["team_spawns"], m["spread_ft"],
                                                     m["floor_sqft"], lo, hi or "+"))
        return

    keep = manual_lines(args.cfg)
    width = max([len(n) for n in results] + [12])
    out = [HEADER]
    for name, m in results.items():
        if name in keep:
            out.append(keep[name] + "\n")
            continue
        lo, hi = player_range(m)
        spawns = m["dm_spawns"] or m["team_spawns"]
        out.append("%-*s %3d %3d    // %3d spawns %4.0f ft apart %7.0f sq ft floor %7.0f effective\n"
                   % (width, name, lo, hi, spawns, m["spread_ft"], m["floor_sqft"], effective_sqft(m)))
    with open(args.cfg, "w") as f:
        f.writelines(out)
    print("wrote %d maps to %s (%d manual lines kept)" % (len(results), args.cfg, len([n for n in results if n in keep])))


if __name__ == "__main__":
    main()
