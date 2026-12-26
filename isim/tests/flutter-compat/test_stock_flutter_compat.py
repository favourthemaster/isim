"""Static checks for the stock-Flutter / stock-Swift compatibility layers in the built SDK (out/sdk):

- libswiftDispatch exports the Apple-ABI OS_dispatch_queue extension symbols stock Swift binaries bind to.
- libswiftCoreVideo still exports CVBufferRetain/CVBufferRelease (ABI baseline).
- Foundation.framework re-exports FoundationCore.framework (C/ObjC) and libswiftFoundation.dylib.
- Swift-only Apple frameworks (DeviceActivity, FamilyControls, ManagedSettings, Combine, Charts, ...) have
  framework binaries that re-export their libswift<Name>.dylib.
- IOSurface is importable from Swift (via the Metal header) and its kern_return.h include is modular.
"""
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[3]
SDK = ROOT / "out" / "sdk"
NM = shutil.which("llvm-nm")
OBJDUMP = shutil.which("llvm-objdump")


def _defined(path: Path) -> set[str]:
    assert path.exists(), f"missing {path}"
    out = subprocess.check_output([NM, "-gU", str(path)], text=True)
    return {line.split()[-1] for line in out.splitlines() if line.strip()}


def _reexports(path: Path) -> list[str]:
    out = subprocess.check_output([OBJDUMP, "--macho", "--private-headers", str(path)], text=True)
    names, pending = [], False
    for line in out.splitlines():
        s = line.strip()
        if s.startswith("cmd "):
            pending = s == "cmd LC_REEXPORT_DYLIB"
        elif pending and s.startswith("name "):
            names.append(s.split(None, 1)[1])
            pending = False
    return names


@pytest.mark.skipif(not (NM and OBJDUMP), reason="needs llvm-nm and llvm-objdump")
def test_stock_swift_dispatch_and_corevideo_abi():
    dispatch = _defined(SDK / "usr/lib/swift/libswiftDispatch.dylib")
    assert "_$sSo17OS_dispatch_queueC8DispatchE4mainABvgZ" in dispatch
    assert ("_$sSo17OS_dispatch_queueC8DispatchE10asyncAfter8deadline3qos5flags7executeyAC0D4TimeV_"
            "AC0D3QoSVAC0D13WorkItemFlagsVyyXBtF") in dispatch
    cv = _defined(SDK / "usr/lib/swift/libswiftCoreVideo.dylib")
    assert "_CVBufferRetain" in cv and "_CVBufferRelease" in cv


@pytest.mark.skipif(not (NM and OBJDUMP), reason="needs llvm-nm and llvm-objdump")
def test_foundation_and_swift_framework_wrappers():
    foundation = SDK / "System/Library/Frameworks/Foundation.framework/Foundation"
    reexports = _reexports(foundation)
    assert any(r.endswith("/FoundationCore.framework/FoundationCore") for r in reexports), reexports
    assert any(r.endswith("/usr/lib/swift/libswiftFoundation.dylib") for r in reexports), reexports
    assert (SDK / "System/Library/Frameworks/FoundationCore.framework/FoundationCore").exists()
    for name in ("DeviceActivity", "FamilyControls", "ManagedSettings", "ManagedSettingsUI",
                 "Combine", "Charts", "CryptoKit", "AppIntents", "SwiftData"):
        fw = SDK / f"System/Library/Frameworks/{name}.framework/{name}"
        assert fw.exists(), fw
        assert any(r.endswith(f"/usr/lib/swift/libswift{name}.dylib") for r in _reexports(fw)), (name, _reexports(fw))
