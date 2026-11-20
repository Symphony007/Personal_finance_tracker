import os
import subprocess
import time
from pathlib import Path

CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
DEST_DIR = Path(r"D:\Side project\Dev folders\Personal_finance\fintrack\screenshots")
DEST_DIR.mkdir(parents=True, exist_ok=True)
TEMP_DIR = Path(os.environ.get("TEMP", r"C:\Users\Deepmalya\AppData\Local\Temp"))

screens = [
    # Desktop (1280x900)
    {"name": "desktop_overview_light.png", "url": "http://127.0.0.1:5173/?theme=light", "w": 1280, "h": 900},
    {"name": "desktop_overview_dark.png", "url": "http://127.0.0.1:5173/?theme=dark", "w": 1280, "h": 900},
    {"name": "desktop_transactions_light.png", "url": "http://127.0.0.1:5173/transactions?theme=light", "w": 1280, "h": 900},
    {"name": "desktop_transactions_dark.png", "url": "http://127.0.0.1:5173/transactions?theme=dark", "w": 1280, "h": 900},
    {"name": "desktop_import_light.png", "url": "http://127.0.0.1:5173/import?theme=light", "w": 1280, "h": 900},
    {"name": "desktop_import_dark.png", "url": "http://127.0.0.1:5173/import?theme=dark", "w": 1280, "h": 900},
    {"name": "desktop_quick_add_light.png", "url": "http://127.0.0.1:5173/?theme=light&quickadd=true", "w": 1280, "h": 900},
    {"name": "desktop_quick_add_dark.png", "url": "http://127.0.0.1:5173/?theme=dark&quickadd=true", "w": 1280, "h": 900},

    # Mobile 375px
    {"name": "mobile_overview_light.png", "url": "http://127.0.0.1:5173/?theme=light", "w": 375, "h": 812},
    {"name": "mobile_overview_dark.png", "url": "http://127.0.0.1:5173/?theme=dark", "w": 375, "h": 812},
    {"name": "mobile_transactions_light.png", "url": "http://127.0.0.1:5173/transactions?theme=light", "w": 375, "h": 812},
    {"name": "mobile_transactions_dark.png", "url": "http://127.0.0.1:5173/transactions?theme=dark", "w": 375, "h": 812},
    {"name": "mobile_import_light.png", "url": "http://127.0.0.1:5173/import?theme=light", "w": 375, "h": 812},
    {"name": "mobile_import_dark.png", "url": "http://127.0.0.1:5173/import?theme=dark", "w": 375, "h": 812},
]

for idx, s in enumerate(screens):
    temp_img = TEMP_DIR / f"shot_{idx}_{s['name']}"
    if temp_img.exists():
        temp_img.unlink()

    profile_dir = TEMP_DIR / f"chrome_prof_{idx}"

    cmd = [
        CHROME,
        "--headless=new",
        f"--user-data-dir={profile_dir}",
        "--no-sandbox",
        f"--screenshot={temp_img}",
        f"--window-size={s['w']},{s['h']}",
        s["url"],
    ]

    subprocess.run(cmd, capture_output=True, timeout=15)

    dest_file = DEST_DIR / s["name"]
    if temp_img.exists() and temp_img.stat().st_size > 0:
        dest_file.write_bytes(temp_img.read_bytes())
        print(f"Captured: {s['name']} ({dest_file.stat().st_size} bytes)")
    else:
        print(f"FAILED: {s['name']}")
