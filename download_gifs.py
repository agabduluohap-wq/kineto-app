import os
import re
import io
import requests
from PIL import Image

LIB_PATH = os.path.join("lib", "models", "exercise_library.dart")
OUT_DIR = os.path.join("assets", "exercises")
os.makedirs(OUT_DIR, exist_ok=True)

DB_URL = "https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/dist/exercises.json"
IMG_BASE = "https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/exercises/"

KEYWORD_MAP = [
    ("отжимания на брусьях", "dips"),
    ("алмазные отжимания", "close-grip push-up"),
    ("отжимания «уголком»", "pike push"),
    ("отжимания", "push-up"),
    ("болгарские", "single-leg squat"),
    ("приседания со штангой", "barbell squat"),
    ("гоблет-приседания", "goblet squat"),
    ("прыжковые приседания", "jump squat"),
    ("приседания сумо", "sumo squat"),
    ("приседания", "bodyweight squat"),
    ("присед", "bodyweight squat"),
    ("выпады", "lunge"),
    ("выпад", "lunge"),
    ("становая тяга", "deadlift"),
    ("румынская тяга", "romanian deadlift"),
    ("жим штанги лёжа", "barbell bench press"),
    ("жим гантелей сидя", "dumbbell shoulder press"),
    ("тяга верхнего блока", "lat pulldown"),
    ("тяга штанги", "bent over barbell row"),
    ("подтягивания", "pullups"),
    ("бицепс", "bicep curl"),
    ("трицепс", "tricep dip"),
    ("ягодичный мост", "butt lift"),
    ("ягодичный мостик", "butt lift"),
    ("боковая планка", "side bridge"),
    ("планка", "plank"),
    ("скалолаз", "mountain climbers"),
    ("бёрпи", "burpee"),
    ("джампинг-джекс", "jumping jacks"),
    ("скакалка", "rope jumping"),
    ("велосипед", "air bike"),
    ("скручивания", "crunch"),
    ("сит-апы", "sit-up"),
    ("подъём прямых ног", "leg raise"),
    ("ножницы", "scissor kick"),
    ("супермен", "superman"),
    ("лодочка", "superman"),
    ("птица-собака", "bird dog"),
    ("мёртвый жук", "dead bug"),
    ("турецкий подъём", "kettlebell turkish get-up"),
    ("махи гирей", "kettlebell swing"),
    ("прогулка фермера", "farmer's walk"),
    ("подъёмы на носки", "calf raise"),
    ("подъём на носки", "calf raise"),
    ("бег с высоким", "high knees"),
    ("кошка-корова", "cat stretch"),
    ("поза ребёнка", "child's pose"),
    ("поза кобры", "cobra"),
    ("растяжка груд", "chest stretch"),
    ("растяжка икр", "calf stretch"),
    ("растяжка квадрицепса", "quad stretch"),
    ("растяжка задней поверхности", "hamstring stretch"),
    ("растяжка ягодиц", "glute stretch"),
    ("растяжка плеч", "shoulder stretch"),
    ("шпагат", "split"),
    ("растяжка", "stretch"),
    ("канаты", "battling ropes"),
    ("гребной", "rowing"),
]

print("Загружаем базу free-exercise-db...")
db = requests.get(DB_URL, timeout=20).json()
print(f"В базе найдено {len(db)} упражнений.")

def find_in_db(ru_name: str):
    low = ru_name.lower()
    for ru_key, en_query in KEYWORD_MAP:
        if ru_key in low:
            for item in db:
                if en_query in item["name"].lower() and len(item.get("images", [])) >= 2:
                    return item
    return None

def make_animated_webp(img_paths, out_file):
    frames = []
    for p in img_paths[:2]:
        r = requests.get(IMG_BASE + p, timeout=15)
        if r.status_code == 200:
            im = Image.open(io.BytesIO(r.content)).convert("RGB")
            im.thumbnail((480, 480))
            frames.append(im)
    if len(frames) >= 2:
        frames[0].save(
            out_file,
            save_all=True,
            append_images=frames[1:],
            duration=650,
            loop=0,
            quality=78,
        )
        return True
    return False

with open(LIB_PATH, "r", encoding="utf-8") as f:
    text = f.read()

pattern = re.compile(r"_BaseSpec\('([^']+)',\s*'([^']+)',\s*[^,]+,\s*[^,]+,\s*'([^']+)'")
matches = pattern.findall(text)
print(f"Найдено {len(matches)} базовых упражнений в Kineto.")

saved = 0
for idx, (sport, prefix, ru_name) in enumerate(matches, start=1):
    out_file = os.path.join(OUT_DIR, f"{prefix}_{idx}.webp")
    if os.path.exists(out_file):
        continue
    match = find_in_db(ru_name)
    if match:
        if make_animated_webp(match["images"], out_file):
            saved += 1
            print(f"[{saved}] OK: {prefix}_{idx}.webp <- {match['name']}")

print(f"\nГотово! Создано {saved} анимированных WebP в {OUT_DIR}")
