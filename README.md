# ScreenControl – iPhone app Bruce-hoz

Igazi iPhone app (nem Safari), amivel WiFi-n irányítod a LilyGO CC1101 Plus-t, amin Bruce fut.
Látod a képernyőjét, és gombokkal vagy húzással irányíthatod.

**Mac nem kell.** A GitHub építi meg ingyen az appot a saját Mac szerverein, te csak telepíted.

---

## 1. Az app megépítése (GitHub, ingyenes)

1. Jelentkezz be a GitHubra, és hozz létre egy új repót: **New repository**, név: `ScreenControl`.
2. A repóban kattints az **uploading an existing file** linkre, és húzd be ennek a mappának a **teljes tartalmát**
   (`ScreenControl` mappa, `project.yml`, `README.md` és a `.github` mappa).
   - ⚠️ A `.github` mappa rejtett lehet. Windowsban: Nézet → Rejtett elemek bekapcsolása.
3. Nyomd meg a **Commit changes** gombot.
4. Menj az **Actions** fülre. A „Build iPhone app” automatikusan elindul (kb. 5 perc).
5. Ha zöld pipa lett, kattints rá, és lent az **Artifacts** résznél töltsd le a `ScreenControl-ipa` fájlt.
   Csomagold ki, benne lesz a `ScreenControl.ipa`.

## 2. Telepítés az iPhone-ra (Sideloadly, Windows)

1. Töltsd le a **Sideloadly** programot: https://sideloadly.io
   (kérhet iTunest és iCloudot is, a weboldaláról letölthetők).
2. Dugd be az iPhone-t USB-vel, és fogadd el a „Megbízol ebben a számítógépben?” kérdést.
3. Húzd be a `ScreenControl.ipa` fájlt a Sideloadlyba, írd be az Apple ID-det, és nyomd meg a **Start** gombot.
4. Az iPhone-on: **Beállítások → Általános → VPN és eszközkezelés** → koppints az Apple ID-dre → **Megbízom**.
5. iOS 16 vagy újabb rendszeren: **Beállítások → Adatvédelem és biztonság → Fejlesztői mód → BE** (újraindítás után).

⚠️ Ingyenes Apple ID-val az app **7 napig** működik, utána újra kell telepíteni a Sideloadlyval (az adatok megmaradnak).

## 3. Használat

1. A LilyGO-n indítsd el a **WebUI**-t a Bruce menüben. A kijelzőn megjelenik a cím és a belépési adatok.
2. Az iPhone legyen ugyanazon a WiFi-n, vagy csatlakozz a Bruce saját WiFi-jére.
3. Nyisd meg a ScreenControl appot, írd be a címet (pl. `bruce.local` vagy `192.168.4.1`), a felhasználónevet és a jelszót.
4. Ha az iOS rákérdez a **Helyi hálózat** hozzáférésre, engedélyezd.

| Mit csinálsz | Mi történik |
|---|---|
| Koppintás a képernyőn | OK |
| Húzás ← → | Forgatógomb (előző/következő) |
| Húzás ↑ ↓ | Fel / le |
| Nyomva tartás | Hosszú nyomás |
| Back gomb | Vissza |

## Korlátok (Bruce miatt)
- A játékok nem látszanak, mert spritokkal rajzolnak, amit a Bruce nem küld át.
- Ha egy képernyőn sok minden van, egyes részek hiányozhatnak, mert a Bruce csak az utolsó 64 rajzolási lépést tárolja.
- Az SD kártyán lévő képek nem jelennek meg.
