#!/usr/bin/env python3
"""Create a Friends Valley iOS template from the Godot 4.7.2 iOS template."""

import argparse
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile

SHIM = """
// Godot 4.7.2 links SDL's controller code without its UIKit device helpers.
// https://github.com/godotengine/godot/issues/122549
#import <UIKit/UIKit.h>

extern "C" bool SDL_IsIPad(void) {
    return UIDevice.currentDevice.userInterfaceIdiom == UIUserInterfaceIdiomPad;
}

extern "C" bool SDL_IsAppleTV(void) {
    return false;
}
"""

CPP_TYPE = "lastKnownFileType = sourcecode.cpp.cpp; path = dummy.cpp;"
OBJCXX_TYPE = "explicitFileType = sourcecode.cpp.objcpp; path = dummy.cpp;"


def create_template(source: Path, output: Path) -> None:
    output.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=output.parent) as temp_dir:
        temporary_zip = Path(temp_dir) / "ios.zip"
        with ZipFile(source) as original, ZipFile(temporary_zip, "w") as patched:
            for entry in original.infolist():
                data = original.read(entry)
                if entry.filename == "godot_apple_embedded/dummy.cpp":
                    data += SHIM.encode()
                elif entry.filename == "godot_apple_embedded.xcodeproj/project.pbxproj":
                    if data.count(CPP_TYPE.encode()) != 1:
                        raise ValueError("Unexpected Godot iOS Xcode template layout")
                    data = data.replace(CPP_TYPE.encode(), OBJCXX_TYPE.encode())
                patched.writestr(entry, data)
        temporary_zip.replace(output)


if __name__ == "__main__":
    project = Path(__file__).resolve().parents[2]
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=Path.home() /
                        "Library/Application Support/Godot/export_templates/4.7.2.stable/ios.zip")
    parser.add_argument("--output", type=Path,
                        default=project / "build-staging/ios-4.7.2-friends-valley.zip")
    args = parser.parse_args()
    create_template(args.source, args.output)
