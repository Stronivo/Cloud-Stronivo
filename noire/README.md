# NOIRÉ Beauty Studio

Strona fikcyjnego salonu kosmetycznego w Katowicach. Projekt do portfolio: marka, adres, telefon, e-mail, ceny i opinie są demonstracyjne.

Czysty HTML, CSS i JavaScript. Bez bibliotek i bez kroku budowania, folder można wgrać na dowolny hosting. Nie jest połączony ze stroną Stronivo z tego repozytorium.

## Uruchomienie

```bash
cd noire
python3 -m http.server 8000   # http://localhost:8000
```

## Wdrożenie na Vercel

Nowy projekt z tego samego repozytorium, **Root Directory: `noire`**. Reszta ustawień jest w `noire/vercel.json`.

Adres w `index.html` (canonical, Open Graph, dane strukturalne), `robots.txt` i `sitemap.xml` to `https://noire.stronivo.com`. Jeśli strona stanie pod innym adresem, trzeba go tam podmienić.

## Struktura

```
index.html            cała treść
assets/css/style.css  kolory i kroje na górze pliku, dalej sekcje w kolejności strony
assets/js/main.js     przewijanie, galeria, formularz, kursor
assets/js/gold.js     płynne złoto (shader WebGL)
assets/img/           zdjęcia w AVIF i WebP, po kilka szerokości
assets/fonts/         Forum i Hanken Grotesk (OFL)
```

## Warto wiedzieć

- **Zdjęcia** to osobne kadry wycięte z moodboardów i powiększone 4× modelem Real-ESRGAN. Nie przedstawiają prawdziwego salonu ani prawdziwych osób.
- **Tło strony** zmienia się razem z sekcją: atrybut `data-tone-set` (`cream`, `white`, `brown`).
- **Cennik w formularzu** to stała `PRICES` w `main.js`. Zmieniając cenę w HTML, zmień ją też tam.
- **Formularz** sprawdza dane, ale niczego nie wysyła. Miejsce na wysyłkę: funkcja `submit` w `main.js`.
- **Mapa Google** ładuje się dopiero po kliknięciu. Domyślnie widać schemat narysowany w SVG.
- **Ograniczone animacje** (`prefers-reduced-motion`): bez przypinania galerii, paralaksy i kursora, złoto jest nieruchome.
