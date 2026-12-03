import json
from pathlib import Path
from PIL import Image

root = Path(__file__).resolve().parents[1]
assets = root / "NextcloudTalk" / "Images.xcassets"

icon_set = assets / "AppIcon.appiconset"
icon_manifest = json.loads((icon_set / "Contents.json").read_text(encoding="utf-8"))
with Image.open(icon_set / icon_manifest["images"][0]["filename"]) as icon:
    assert icon.size == (1024, 1024), f"Unexpected AppIcon size: {icon.size}"
    assert icon.mode == "RGB", f"AppIcon must not contain an alpha channel: {icon.mode}"

project = (root / "NextcloudTalk.xcodeproj" / "project.pbxproj").read_text(encoding="utf-8")
assert "AppIcon.icon" not in project, "A second app icon overrides the branded asset catalog on iOS 26"

for scale, expected in ((1, 200), (2, 400), (3, 600)):
    suffix = "" if scale == 1 else f"@{scale}x"
    with Image.open(assets / "launchscreen.imageset" / f"launchscreen{suffix}.png") as image:
        assert image.size == (expected, expected), f"launchscreen{suffix}: {image.size} != {expected}"

for asset_name in ("loginLogo", "navigationLogo"):
    base = None
    for scale in (1, 2, 3):
        suffix = "" if scale == 1 else f"@{scale}x"
        with Image.open(assets / f"{asset_name}.imageset" / f"{asset_name}{suffix}.png") as image:
            if base is None:
                base = image.size
            assert image.size == (base[0] * scale, base[1] * scale), (
                f"{asset_name}{suffix}: incorrect scale {image.size}"
            )

print("Brand assets validated: AppIcon, launchscreen, loginLogo, navigationLogo")
