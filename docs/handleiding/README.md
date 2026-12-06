# Handleiding — bron en build

De uitgebreide handleiding staat als PDF in
[`../Simterlinux-handleiding.pdf`](../Simterlinux-handleiding.pdf).

De bron is [`handleiding.html`](handleiding.html). De PDF wordt met headless
Chrome gerenderd en daarna met pypdf voorzien van voetteksten, paginanummers
en PDF-bookmarks.

## Opnieuw bouwen

Nodig:

- `google-chrome` of Chromium;
- `pdftotext` uit `poppler-utils`;
- `pypdf` (bijvoorbeeld `python3-pypdf`).

```sh
cd ~/Projecten/simterlinux-desktop
python3 docs/handleiding/build.py
```

Het resultaat wordt standaard geschreven naar
`docs/Simterlinux-handleiding.pdf`. Met `--output` kies je een ander pad;
met `--keep-work` blijven de tijdelijke HTML- en PDF-bestanden staan.

De build leest de paginamarkeringen uit de eerste render, vult daarmee de
inhoudsopgave, rendert de definitieve PDF zonder markeringen en maakt daarna
de voetteksten en bookmarks. De nummers in de inhoudsopgave verwijzen naar de
PDF-pagina’s, inclusief omslag en colofon.
