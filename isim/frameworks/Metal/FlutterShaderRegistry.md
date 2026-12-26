# Flutter shader compatibility registry

`FlutterShaderRegistry.inc` maps the Apple-compiled Metal libraries embedded in the stock Flutter 3.38.5 iOS
simulator debug engine to matching Metal Shading Language sources generated from Flutter's open-source Impeller
shaders (BSD-3-Clause, see `FlutterShaders-LICENSE.txt`). It is an adapter for these exact libraries only; unknown
Apple-compiled libraries still fail with `MTLLibraryErrorUnsupported` and their SHA-256 digest.

- Flutter framework commit: `f6ff1529fd6d8af5f706051d9251ac9231c83407` (tag 3.38.5)
- Engine revision: `1527ae0ec577a4ef50e65f6fefcfc1326707d9bf`
- Artifact: x86_64 iOS simulator debug `Flutter.framework` from the stock macOS `flutter build ios --simulator`
  build (the `Flutter.framework` binary is not modified).

| Library | MTLB bytes | SHA-256 |
|---|---:|---|
| entity | 251746 | `2b395638c8446f95f23fc1e99cd610510165844e9fcf0efff26c835f4b174baa` |
| modern | 25567 | `9c959f8db2e5e0796b7f2022431dd4c71a51fc30384bafdc8ca26f0dd73f2c3a` |
| framebuffer_blend | 13794 | `fba2a84ca64e292355857ef7721cf5e183fa94e01db2e202c41aa63bebffa66f` |

Sources are generated for each entry of `impeller/entity/BUILD.gn`'s `entity_shaders`,
`modern_entity_shaders` and `framebuffer_blend_entity_shaders` lists with Flutter's `impellerc` from the same
3.38.5 SDK:

- all: `--metal-ios --metal-version=1.2 --include=<flutter>/engine/src/flutter/impeller/compiler/shader_lib
  --define=IMPELLER_TARGET_METAL --define=IMPELLER_TARGET_METAL_IOS`, per-source include directory and
  `--sl=<file>.metal --reflection-json=...`
- entity adds `--use-half-textures`; framebuffer_blend adds `--require-framebuffer-fetch`.

At runtime `MTLLibrary` hashes the bytes given to `newLibraryWithData:error:`, looks up the digest, and compiles the
registered MSL with isim's CPU Metal compiler. The generated MSL is a bundle compiled as separate translation units
(`mslc.py` splits on `// ISIM-MSL-UNIT` lines) and linked into one library, preserving function names and stages.
