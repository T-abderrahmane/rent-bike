from PIL import Image
import os

ROOT = os.path.dirname(os.path.dirname(__file__))
SRC = os.path.join(ROOT, 'assets', 'go_bike.png')

if not os.path.exists(SRC):
    raise SystemExit(f"Source image not found: {SRC}")

img = Image.open(SRC).convert('RGBA')

# Android mipmap sizes
mipmap_sizes = {
    'mipmap-mdpi': 48,
    'mipmap-hdpi': 72,
    'mipmap-xhdpi': 96,
    'mipmap-xxhdpi': 144,
    'mipmap-xxxhdpi': 192,
}

android_res = os.path.join(ROOT, 'android', 'app', 'src', 'main', 'res')
for folder, size in mipmap_sizes.items():
    out_dir = os.path.join(android_res, folder)
    os.makedirs(out_dir, exist_ok=True)
    out_path = os.path.join(out_dir, 'ic_launcher.png')
    resized = img.resize((size, size), Image.LANCZOS)
    resized.save(out_path)
    print('Wrote', out_path)

# Launch image (512)
launch_size = 512
out_dir = os.path.join(android_res, 'mipmap-xxxhdpi')
os.makedirs(out_dir, exist_ok=True)
out_path = os.path.join(out_dir, 'launch_image.png')
img.resize((launch_size, launch_size), Image.LANCZOS).save(out_path)
print('Wrote', out_path)

# Web favicons
web_dir = os.path.join(ROOT, 'web')
os.makedirs(web_dir, exist_ok=True)
fav_sizes = [16, 32, 96, 192, 512]
for s in fav_sizes:
    out_path = os.path.join(web_dir, f'favicon_{s}.png')
    img.resize((s, s), Image.LANCZOS).save(out_path)
    print('Wrote', out_path)

# Admin panel public
admin_public = os.path.join(ROOT, '..', 'adminpanal__-main', 'admin-panel', 'public')
if os.path.exists(admin_public):
    os.makedirs(admin_public, exist_ok=True)
    out_path = os.path.join(admin_public, 'gobike_logo.png')
    img.resize((192, 192), Image.LANCZOS).save(out_path)
    print('Wrote', out_path)
else:
    print('Admin public path does not exist, skipping admin copy:', admin_public)

# iOS AppIcon.appiconset (basic)
ios_appicon_dir = os.path.join(ROOT, 'ios', 'Runner', 'Assets.xcassets', 'AppIcon.appiconset')
ios_sizes = [20, 29, 40, 60, 76, 83.5, 1024]
ios_scales = [1, 2, 3]
if os.path.exists(os.path.dirname(ios_appicon_dir)):
    os.makedirs(ios_appicon_dir, exist_ok=True)
    for base in [20,29,40,60,76,83.5,1024]:
        for scale in ios_scales:
            size = int(round(base * scale))
            name = f"icon_{int(base)}@{scale}x.png"
            out_path = os.path.join(ios_appicon_dir, name)
            img.resize((size, size), Image.LANCZOS).save(out_path)
            print('Wrote', out_path)
    # write a minimal Contents.json
    contents = {
        "images": [],
        "info": {"version": 1, "author": "xcode"}
    }
    import json
    with open(os.path.join(ios_appicon_dir, 'Contents.json'), 'w') as f:
        json.dump(contents, f, indent=2)
    print('Wrote Contents.json (minimal)')
else:
    print('iOS assets path not found, skipping iOS icons')
