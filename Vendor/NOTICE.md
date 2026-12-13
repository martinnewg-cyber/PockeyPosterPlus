# Vendor

`Hotd0gShim.h` / `Hotd0gShim.m` — из репозитория
[lostfnm/hotd0g](https://github.com/lostfnm/hotd0g), каталог `poc/hotd0g/`.

- Автор: Simon Münch (lostfnm), Discord `@lostfnm`
- Лицензия: GNU GPL-3.0 (полный текст — `../LICENSE`)
- Файлы не изменялись. Любые правки шима делайте отдельным патчем, чтобы обновление
  с апстрима оставалось возможным.

Что даёт шим (публичный API из `Hotd0gShim.h`):

```objc
void hd_set_logger(void (^log)(NSString *line));
NSDictionary *hd_connect(void);
NSDictionary *hd_grant(NSString *path);
NSDictionary *hd_status(NSString *path);
NSDictionary *hd_list(NSString *path);
NSDictionary *hd_read(NSString *path, unsigned long long offset, unsigned long long maxBytes);
NSDictionary *hd_identity(void);
NSDictionary *hd_fid_grant(NSString *path);     // маршрут LocalStorage, fid=<inode>
NSDictionary *hd_photos_grant(NSString *path);  // маршрут PhotosFileProvider, обход по ../
```

Функции записи в шиме нет намеренно: PoC только доказывает право записи через
`access(W_OK)`. Запись в Pocket Poster+ сделана своей обёрткой `FileBridge.write` —
POSIX `open/write/rename` после того, как scope законсьюмлен внутри шима.

Границы, заявленные автором: `/private/var/mobile/Containers`,
`/private/var/mobile/Media`, `/private/var/mobile/Library`.
Keychain, TCC и живой Health — **нет**.
