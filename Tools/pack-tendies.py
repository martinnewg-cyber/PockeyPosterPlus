#!/usr/bin/env python3
"""Собрать .tendies — пак обоев для Pocket Poster+.

Формат: ZIP без сжатия (store), внутри:
  manifest.json
  images/<файлы>

Использование:
  python3 pack-tendies.py pack.json out.tendies
  python3 pack-tendies.py --from-dir ./pics out.tendies --name "Neon"

pack.json:
{
  "name": "Neon pack",
  "author": "me",
  "items": [
    {"id": "01", "slot": "home", "file": "images/01.jpg", "label": "Дом"},
    {"id": "02", "slot": "lock", "file": "images/02.jpg", "label": "Лок"}
  ]
}

--from-dir раскладывает файлы по имени: home.* -> слот home, lock.* -> lock, остальное -> both.
"""
import argparse
import json
import os
import sys
import zipfile

VALID_SLOTS = ("home", "lock", "both")


def build_manifest_from_dir(directory, name):
    items = []
    n = 0
    for entry in sorted(os.listdir(directory)):
        if entry.startswith("."):
            continue
        ext = os.path.splitext(entry)[1].lower()
        if ext not in (".jpg", ".jpeg", ".png", ".heic"):
            continue
        n += 1
        low = entry.lower()
        if low.startswith("home"):
            slot = "home"
        elif low.startswith("lock"):
            slot = "lock"
        else:
            slot = "both"
        items.append({
            "id": f"{n:02d}",
            "slot": slot,
            "file": f"images/{entry}",
            "label": os.path.splitext(entry)[0],
        })
    return {"name": name, "author": "", "items": items}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("source", help="pack.json или каталог с картинками")
    ap.add_argument("out", help="выходной .tendies")
    ap.add_argument("--from-dir", action="store_true", help="считать source каталогом картинок")
    ap.add_argument("--name", default="Wallpaper pack")
    args = ap.parse_args()

    if args.from_dir:
        manifest = build_manifest_from_dir(args.source, args.name)
        base = args.source
    else:
        with open(args.source, "r", encoding="utf-8") as fh:
            manifest = json.load(fh)
        base = os.path.dirname(os.path.abspath(args.source))

    items = manifest.get("items") or []
    if not items:
        sys.exit("нет ни одного item")

    for item in items:
        for key in ("id", "slot", "file"):
            if key not in item:
                sys.exit(f"item без поля {key}: {item}")
        if item["slot"] not in VALID_SLOTS:
            sys.exit(f"слот {item['slot']} не из {VALID_SLOTS}")

    manifest["format"] = "tendies"
    manifest["version"] = 1

    with zipfile.ZipFile(args.out, "w", zipfile.ZIP_STORED) as zf:
        zf.writestr("manifest.json", json.dumps(manifest, ensure_ascii=False, indent=2))
        for item in items:
            name = os.path.basename(item["file"])
            path = os.path.join(base, name) if args.from_dir else os.path.join(base, item["file"])
            if not os.path.isfile(path):
                sys.exit(f"нет файла {path}")
            zf.write(path, item["file"])

    size = os.path.getsize(args.out)
    print(f"ok: {args.out} — {len(items)} обоев, {size} байт")


if __name__ == "__main__":
    main()
