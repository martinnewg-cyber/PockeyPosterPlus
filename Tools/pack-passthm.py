#!/usr/bin/env python3
"""Собрать .passthm — дескриптор код-пароля/кейпада для Pocket Poster+.

Внутри: ZIP store c manifest.json.

  python3 pack-passthm.py spec.json out.passthm

spec.json:
{
  "name": "my code",
  "passcode": {"length": 6, "alphanumeric": false},
  "keypad":   {"style": "dark", "tint": "#FF3B30"}
}

Честно: приложение этот пак только читает и валидирует.
Поставить код-пароль через hotd0g нельзя — Keychain эксплойт не отдаёт.
"""
import argparse
import json
import os
import sys
import zipfile


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("spec")
    ap.add_argument("out")
    args = ap.parse_args()

    with open(args.spec, "r", encoding="utf-8") as fh:
        manifest = json.load(fh)

    manifest["format"] = "passthm"
    manifest["version"] = 1

    with zipfile.ZipFile(args.out, "w", zipfile.ZIP_STORED) as zf:
        zf.writestr("manifest.json", json.dumps(manifest, ensure_ascii=False, indent=2))

    print(f"ok: {args.out} — {os.path.getsize(args.out)} байт")


if __name__ == "__main__":
    main()
