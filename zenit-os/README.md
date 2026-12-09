# Zenit OS

Zenit OS to system operacyjny na komputery i laptopy. Działa na jądrze Linux (Ubuntu 24.04 LTS, wsparcie do 2029 roku), ma własny wygląd i aplikacje. Domyślnie jest po polsku.

## Co jest w środku

| | |
|---|---|
| Pulpit | KDE Plasma: pasek zadań na środku jak w Windows 11, menu Start, ciemny motyw, tapeta Zenit |
| Przeglądarka | Falkon (Firefox i Chrome instalujesz jednym kliknięciem w „Witaj w Zenit OS”) |
| Biuro | LibreOffice: Writer (dokumenty), Calc (arkusze), Impress (prezentacje); otwiera pliki Word, Excel i PowerPoint |
| Multimedia | VLC (filmy i muzyka), Gwenview (zdjęcia), Okular (PDF) |
| Narzędzia | Dolphin (pliki), Kate (notatnik), Konsole (terminal), Spectacle (zrzuty ekranu), KCalc, Ark (ZIP/RAR/7z), Menedżer partycji |
| Sklep z aplikacjami | Discover (tysiące darmowych programów z Ubuntu i Flathub) |
| Sprzęt | Sterowniki Wi‑Fi, Bluetooth, grafiki (Intel/AMD), drukarek; mikrokod Intel i AMD |
| Instalator | Calamares po polsku: instalacja obok Windowsa albo na cały dysk, szyfrowanie dysku |
| Secure Boot | Działa (podpisany GRUB i shim) |

## Jak zainstalować na laptopie

1. Pobierz plik `zenit-os-1.0-amd64.iso`.
2. Nagraj go na pendrive (min. 8 GB, wszystko na nim zostanie skasowane):
   - na Windowsie: program **Rufus** (rufus.ie), wybierz ISO, kliknij Start (tryb „ISO”),
   - albo **balenaEtcher** (Windows, macOS, Linux).
3. Włóż pendrive do laptopa i uruchom go z pendrive'a. Zaraz po włączeniu naciśnij klawisz menu startowego: najczęściej **F12**, **F11**, **F9**, **Esc** albo **F2**, zależnie od producenta.
4. Wybierz „Uruchom Zenit OS”. System uruchomi się z pendrive'a, bez zmian na dysku. Możesz go wypróbować.
5. Kliknij na pulpicie **„Zainstaluj Zenit OS”** i przejdź przez kreator (język, strefa czasowa, dysk, użytkownik). Instalacja trwa ok. 10–20 minut.

Wymagania: procesor 64‑bitowy, 4 GB RAM (zalecane 8 GB), 25 GB miejsca na dysku.

> Przed instalacją zrób kopię ważnych plików. Wybór „Wymaż dysk” w instalatorze usuwa wszystko z dysku. Opcja „Zainstaluj obok” zachowuje Windowsa.

## Budowanie obrazu ISO samodzielnie

Na komputerze z Ubuntu 24.04 (root, ok. 25 GB wolnego miejsca, internet):

```bash
sudo apt install debootstrap squashfs-tools xorriso grub-common grub-pc-bin grub-efi-amd64-bin mtools dosfstools
sudo ./build.sh all                     # wynik: /root/zenit/zenit-os-1.0-amd64.iso (ok. 2 GB, 1–2 godz.)
```

Gotowe grafiki (logo, tapety) są w `assets/art/`. Aby je wygenerować od nowa z `assets/logo.svg`:
`npx playwright install chromium && node assets/render.cjs assets/art`.

Etapy można uruchamiać osobno: `bootstrap`, `packages`, `customize`, `iso`.

## Struktura

- `build.sh`: cały proces budowania
- `packages.txt`: lista pakietów systemu
- `overlay/`: pliki kopiowane do systemu (konfiguracja, instalator, programy Zenit)
- `plasma/`: układ pulpitu (pasek zadań, menu Start, tapeta)
- `assets/`: logo i generator grafik
- `overlay/usr/bin/zenit-welcome`: „Witaj w Zenit OS”, czyli pierwsze kroki i instalacja popularnych aplikacji
- `overlay/usr/bin/zenit-install`: uruchamia instalator
