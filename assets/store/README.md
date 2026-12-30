# Store-Artwork

Dieser Ordner enthält **noch nicht freigegebene Drafts** für die RobloxStore-Präsenz. Die Bilder werden ausschließlich mit der Python-Standardbibliothek aus eigenen geometrischen Formen und einem eigenen Bitmap-Font erzeugt. Es werden keine Pack-Screenshots, fremden Logos oder dritten Bild-Assets übernommen.

| Datei | Abmessungen | Zweck |
| --- | --- | --- |
| `icon-draft.png` | 512 × 512 | Quadratischer Icon-Entwurf |
| `thumbnail-draft.png` | 1920 × 1080 | Breiter Thumbnail-Entwurf |

Beide Dateien tragen eine sichtbare **DRAFT**-Kennzeichnung. Sie sind keine finale Store-Freigabe und kein Ersatz für die Roblox-Studio-/Geräte-QA. Vor dem Upload muss der Owner sie freigeben oder durch finale Screenshots des tatsächlich getesteten Spiels ersetzen. Die aktuell im Roblox Creator Dashboard verlangten Formate und Abmessungen sind dort erneut zu prüfen.

Neu erzeugen:

```bash
python3 assets/store/create_store_artwork.py
```

Die generierten PNG-Dateien nicht manuell bearbeiten. Wiederholte Läufe müssen byteidentisch sein. Texte, Upload-Hinweise und Promo-Entwürfe stehen in [`docs/store_presence_v1.md`](../../docs/store_presence_v1.md); die verbindliche Freigabe läuft über [`docs/release_readiness_v1.md`](../../docs/release_readiness_v1.md).
