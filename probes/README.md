# Native probes for the stock Flutter compatibility work

`corevideo_probe.m` exercises isim's CoreVideo `CVMetalTextureCache` (creation, nil-device errors, cache type ID,
BGRA pixel buffer → Metal texture, dimensions/format, pixel equality with a padded stride, invalid plane/size/format,
flush and release). It runs against the simulator SDK built with the fork:

```sh
SDK=<isim>/sdk
clang -target x86_64-apple-ios17.0-simulator -nostdlibinc -isystem "$SDK/usr/include" \
  -iframework "$SDK/System/Library/Frameworks" -fobjc-runtime=ios-17.0 -fobjc-arc \
  -c probes/corevideo_probe.m -o corevideo_probe.o
ld64.lld -arch x86_64 -platform_version ios-simulator 17.0 0 -execute -o corevideo_probe corevideo_probe.o \
  -syslibroot "$SDK" -L"$SDK/usr/lib" -F"$SDK/System/Library/Frameworks" -lSystem -lobjc \
  -framework Foundation -framework CoreVideo -framework Metal
ISIM_DATA=$(mktemp -d) <isim>/bin/isim-runtime --root "$SDK" ./corevideo_probe
```

It prints `PASS:` for each check and exits 0 when all pass.

## Regenerating the Flutter shader registry

With a stock Flutter 3.38.5 `Flutter.framework/Flutter` (x86_64 simulator slice) and the matching Flutter SDK
checkout (for its open-source Impeller shader inputs and cached `impellerc`):

```sh
python3 isim/tools/flutter_shader_registry.py \
  --flutter-root /path/to/flutter \
  --impellerc /path/to/flutter/bin/cache/artifacts/engine/linux-x64/impellerc \
  --framework /path/to/Runner.app/Frameworks/Flutter.framework/Flutter \
  --out isim/frameworks/Metal/FlutterShaderRegistry.inc
```

The script writes only the digests and generated source text, never the Apple library bytes.

`metal_registry_probe.m` checks that an unknown compiled `MTLB` passed to `newLibraryWithData:error:` fails with
`MTLLibraryErrorUnsupported` and a digest-bearing message, and that non-library data is rejected. Build it like the
CoreVideo probe, linking `-framework Dispatch` alternatives with `-lswiftDispatch`:
`-lswiftDispatch -framework Foundation -framework Metal`.

The stock Flutter counter run itself exercises the three registered libraries (entity, modern, framebuffer_blend),
real MSL compilation, pipelines, rasterization and presentation.
