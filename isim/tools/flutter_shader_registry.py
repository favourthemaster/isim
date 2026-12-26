#!/usr/bin/env python3
"""Generate isim/frameworks/Metal/FlutterShaderRegistry.inc from a stock Flutter 3.38.5 simulator Flutter.framework.

The framework embeds Apple-compiled Metal libraries (MTLB). This script, run on Linux with Flutter's own impellerc
(already in the Flutter SDK cache), regenerates the matching Metal Shading Language sources from Flutter's
open-source Impeller shaders and records only the SHA-256 digests and lengths of the Apple libraries. No Apple
binary bytes are written to the registry.

Usage:
  flutter_shader_registry.py --flutter-root /path/to/flutter --impellerc /path/to/impellerc \
      --framework /path/to/Runner.app/Frameworks/Flutter.framework/Flutter --out FlutterShaderRegistry.inc
"""
import argparse
import hashlib
import json
import os
import re
import struct
import subprocess
import sys
import tempfile

LIBS = [("entity", "entity_shaders", ["--use-half-textures"]),
        ("modern", "modern_entity_shaders", []),
        ("framebuffer_blend", "framebuffer_blend_entity_shaders", ["--require-framebuffer-fetch"])]


def shader_list(build_gn, target):
    m = re.search(r'impeller_shaders\("%s"\) \{(.*?)\n\}' % target, build_gn, re.S)
    if not m:
        raise SystemExit(f"no impeller_shaders({target}) in BUILD.gn")
    block = re.search(r"shaders = \[(.*?)\]", m.group(1), re.S)
    return re.findall(r'"([^"]+)"', block.group(1))


def extract_libraries(framework, workdir):
    data = open(framework, "rb").read()
    slice_off = 0
    if data[:4] == b"\xca\xfe\xba\xbe":
        n = struct.unpack_from(">I", data, 4)[0]
        for i in range(n):
            cpu, sub, off, size, align = struct.unpack_from(">iiIII", data, 8 + i * 20)
            if cpu == 0x01000007:  # CPU_TYPE_X86_64
                slice_off = off
                break
        else:
            raise SystemExit("framework has no x86_64 slice")
    nm = os.environ.get("LLVM_NM", "llvm-nm")
    syms = {}
    for line in subprocess.check_output([nm, framework], text=True).splitlines():
        parts = line.split()
        if len(parts) >= 3 and parts[2].startswith("_impeller_") and parts[2].endswith(("_data", "_length")):
            syms[parts[2]] = int(parts[0], 16)
    out = {}
    for lib, _, _ in LIBS:
        data_addr = syms[f"_impeller_{lib}_shaders_data"] + slice_off
        len_addr = syms[f"_impeller_{lib}_shaders_length"] + slice_off
        length = struct.unpack_from("<Q", data, len_addr)[0]
        blob = data[data_addr:data_addr + length]
        if blob[:4] != b"MTLB":
            raise SystemExit(f"embedded {lib} shader library is not MTLB")
        path = os.path.join(workdir, f"{lib}.mtlb")
        open(path, "wb").write(blob)
        out[lib] = blob
    return out


def generate_inc(libs, flutter_root, impellerc, out_path, workdir):
    eng = os.path.join(flutter_root, "engine/src/flutter")
    shader_lib = os.path.join(eng, "impeller/compiler/shader_lib")
    build_gn = open(os.path.join(eng, "impeller/entity/BUILD.gn"), encoding="utf-8").read()
    def c_escape(s):
        return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\r", "\\r").replace("\t", "\\t")
    parts = ["""/* Generated registry: identifies the Apple-compiled Metal libraries embedded in the stock Flutter 3.38.5
 * engine (x86_64 iOS simulator debug Flutter.framework, engine 1527ae0ec577a4ef50e65f6fefcfc1326707d9bf) by
 * SHA-256 and supplies the matching Metal Shading Language sources generated from Flutter's open-source Impeller
 * shaders (BSD-3-Clause, see FlutterShaders-LICENSE.txt). Do not edit by hand: regenerate with
 * isim/tools/flutter_shader_registry.py. */"""]
    entries = []
    for lib, target, extra in LIBS:
        libdir = os.path.join(workdir, lib)
        os.makedirs(libdir, exist_ok=True)
        units = []
        for rel in shader_list(build_gn, target):
            src = os.path.join(eng, "impeller/entity", rel)
            base = rel.replace("/", "__")
            sl = os.path.join(libdir, base + ".metal")
            rj = os.path.join(libdir, base + ".json")
            subprocess.run([impellerc, "--metal-ios", "--metal-version=1.2", *extra,
                            f"--include={shader_lib}", f"--include={os.path.dirname(src)}",
                            "--define=IMPELLER_TARGET_METAL", "--define=IMPELLER_TARGET_METAL_IOS",
                            f"--input={src}", f"--sl={sl}", f"--spirv={libdir}/{base}.spirv",
                            f"--reflection-json={rj}", f"--reflection-header={libdir}/{base}.h",
                            f"--reflection-cc={libdir}/{base}.cc"], check=True)
            units.append("// shader: %s\n%s" % (rel, open(sl, encoding="utf-8").read()))
        combined = "// ISIM-MSL-BUNDLE 1\n" + "\n// ISIM-MSL-UNIT\n".join(units)
        blob = libs[lib]
        digest = hashlib.sha256(blob).digest()
        var = f"isim_flutter_{lib}_msl"
        parts.append(f'static const char {var}[] = "{c_escape(combined)}";')
        entries.append((digest, len(blob), lib, var))
    parts.append("""typedef struct {
    uint8_t digest[32];
    size_t length;
    const char *library;
    const char *source;
} isim_flutter_shader_entry;
static const isim_flutter_shader_entry isim_flutter_shaders[] = {""")
    for digest, length, lib, var in entries:
        arr = ", ".join(f"0x{x:02x}" for x in digest)
        parts.append(f'    {{ {{ {arr} }}, {length}, "{lib}", {var} }},')
    parts.append("    { { 0 }, 0, NULL, NULL }\n};")
    open(out_path, "w", encoding="utf-8").write("\n".join(parts) + "\n")
    return entries


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--flutter-root", required=True)
    ap.add_argument("--impellerc", required=True)
    ap.add_argument("--framework", required=True, help="stock Flutter.framework/Flutter binary (x86_64 simulator slice)")
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    with tempfile.TemporaryDirectory(prefix="isim-flutter-shaders-") as work:
        libs = extract_libraries(a.framework, work)
        entries = generate_inc(libs, a.flutter_root, a.impellerc, a.out, work)
    for digest, length, lib, _ in entries:
        print(f"{lib}: {length} bytes, sha256 {digest.hex()}")
    print("wrote", a.out)


if __name__ == "__main__":
    sys.exit(main())
