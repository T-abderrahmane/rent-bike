import json
import urllib.request
import os

with open(r'C:\Users\LENOVO\.gemini\antigravity\brain\5bc576f0-6227-4879-b668-fcfe6ee92b93\.system_generated\steps\45\output.txt', 'r', encoding='utf-8') as f:
    data = json.load(f)

os.makedirs('stitch_assets/images', exist_ok=True)
os.makedirs('stitch_assets/html', exist_ok=True)

for screen in data['screens']:
    title = screen['title'].replace(' ', '_').replace('&', 'and').replace('/', '_')
    img_url = screen['screenshot']['downloadUrl']
    html_url = screen['htmlCode']['downloadUrl']
    
    print(f"Downloading {title}...")
    try:
        urllib.request.urlretrieve(img_url, f"stitch_assets/images/{title}.png")
        req = urllib.request.Request(html_url, headers={'User-Agent': 'Mozilla/5.0'})
        with urllib.request.urlopen(req) as response:
            with open(f"stitch_assets/html/{title}.html", 'wb') as out_file:
                out_file.write(response.read())
    except Exception as e:
        print(f"Failed to download {title}: {e}")

print("Done!")
