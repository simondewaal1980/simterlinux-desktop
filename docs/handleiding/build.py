#!/usr/bin/env python3
"""Bouw de Simterlinux-handleiding als PDF.

Werkwijze:
  1. lees handleiding.html en injecteer onzichtbare paginamarkeringen;
  2. render de body met headless Chrome;
  3. lees per pagina de markeringen met pdftotext en vul de inhoudsopgave;
  4. render opnieuw, maak een overlay met voetteksten en paginanummers;
  5. voeg body en overlay samen met pypdf en schrijf de PDF-bookmarks.

Gebruik:
    python3 docs/handleiding/build.py
    python3 docs/handleiding/build.py --output docs/Simterlinux-handleiding.pdf

Vereisten: google-chrome, pdftotext (poppler-utils), pypdf.
"""

from __future__ import annotations

import argparse
import html
import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

try:
    from pypdf import PdfReader, PdfWriter
except ImportError:  # pragma: no cover - duidelijke melding voor de gebruiker
    sys.exit(
        "pypdf ontbreekt. Installeer python3-pypdf of zet de module in PYTHONPATH."
    )

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "docs" / "handleiding" / "handleiding.html"
DEFAULT_OUTPUT = ROOT / "docs" / "Simterlinux-handleiding.pdf"

PARTS = {
    "part1": ("Deel I", "Aan de slag"),
    "part2": ("Deel II", "Dagelijks gebruik"),
    "part3": ("Deel III", "Uiterlijk en instellingen"),
    "part4": ("Deel IV", "Beheer en techniek"),
}

CHAPTERS = {
    "ch01": ("01", "Wat is Simterlinux?"),
    "ch02": ("02", "Vereisten en voorbereiding"),
    "ch03": ("03", "Installatie"),
    "ch04": ("04", "Sessies en de eerste login"),
    "ch05": ("05", "De balk"),
    "ch06": ("06", "Werkbladen en vensters"),
    "ch07": ("07", "Sneltoetsen"),
    "ch08": ("08", "Rofi-menu’s"),
    "ch09": ("09", "Toepassingen en terminal"),
    "ch10": ("10", "Thema, wallpaper en palet"),
    "ch11": ("11", "De instellingenwidget"),
    "ch12": ("12", "Bestanden, paden en logs"),
    "ch13": ("13", "Scripts en opdrachten"),
    "ch14": ("14", "Architectuur"),
    "ch15": ("15", "Onderhoud en updates"),
    "ch16": ("16", "Probleemoplossing"),
    "ch17": ("17", "Terugdraaien en herstel"),
    "ch18": ("18", "Ontwikkelen en testen"),
}

APPENDICES = {
    "appA": ("Bijlage A", "Pakketten"),
    "appB": ("Bijlage B", "settings.json en keybinds.json"),
    "appC": ("Bijlage C", "Sneltoetsen en commando’s op één pagina"),
    "appD": ("Bijlage D", "Verklarende woordenlijst"),
    "appE": ("Bijlage E", "Checklists"),
}

PART_CHAPTERS = {
    "part1": ["ch01", "ch02", "ch03", "ch04"],
    "part2": ["ch05", "ch06", "ch07", "ch08", "ch09"],
    "part3": ["ch10", "ch11"],
    "part4": ["ch12", "ch13", "ch14", "ch15", "ch16", "ch17", "ch18"],
}

FOOTER_LABELS = {"toc": "Inhoud"}
for key, (num, title) in PARTS.items():
    FOOTER_LABELS[key] = f"{num} · {title}"
for key, (num, title) in CHAPTERS.items():
    FOOTER_LABELS[key] = f"{num} · {title}"
for key, (num, title) in APPENDICES.items():
    FOOTER_LABELS[key] = f"{num} · {title}"

ALL_TARGETS = set(PARTS) | set(CHAPTERS) | set(APPENDICES) | {"toc"}

MARKER_CSS = """
<style id="simter-build-markers">
.pagemark {
    font-family: "DejaVu Sans", sans-serif;
    font-size: 0.1pt;
    line-height: 0;
    color: #ffffff;
    letter-spacing: 0;
}
</style>
"""


def run(command: list[str], *, cwd: Path | None = None) -> None:
    result = subprocess.run(
        command,
        cwd=cwd,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.PIPE,
        text=True,
    )
    if result.returncode != 0:
        sys.stderr.write(result.stderr)
        raise SystemExit(f"Opdracht mislukt: {' '.join(command)}")


def chrome_binary() -> str:
    for name in ("google-chrome", "google-chrome-stable", "chromium", "chromium-browser"):
        found = shutil.which(name)
        if found:
            return found
    raise SystemExit("Geen Chrome of Chromium gevonden.")


def normalise(text: str) -> str:
    return re.sub(r"\s+", "", text).lower()


def inject_markers(source: str) -> str:
    source = source.replace("</head>", MARKER_CSS + "</head>")

    def add_marker(match: re.Match[str]) -> str:
        tag, ident = match.group(1), match.group(2)
        return f'{tag}<span class="pagemark">ZZ{ident}</span>'

    return re.sub(
        r'(<section\b[^>]*\bid="([A-Za-z0-9_-]+)"[^>]*>)',
        add_marker,
        source,
    )


def render_pdf(chrome: str, html_path: Path, pdf_path: Path, work: Path) -> None:
    profile = work / "chrome-profile"
    command = [
        chrome,
        "--headless",
        "--disable-gpu",
        "--no-sandbox",
        "--disable-dev-shm-usage",
        "--no-first-run",
        "--no-default-browser-check",
        f"--user-data-dir={profile}",
        "--no-pdf-header-footer",
        "--generate-tagged-pdf",
        "--virtual-time-budget=2000",
        f"--print-to-pdf={pdf_path}",
        html_path.resolve().as_uri(),
    ]
    run(command)


def page_count(pdf_path: Path) -> int:
    return len(PdfReader(str(pdf_path)).pages)


def page_text(pdf_path: Path, number: int) -> str:
    result = subprocess.run(
        ["pdftotext", "-f", str(number), "-l", str(number), "-layout", str(pdf_path), "-"],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )
    if result.returncode != 0:
        sys.stderr.write(result.stderr)
        raise SystemExit("pdftotext mislukte.")
    return result.stdout


def find_markers(pdf_path: Path) -> dict[str, int]:
    found: dict[str, int] = {}
    for number in range(1, page_count(pdf_path) + 1):
        text = normalise(page_text(pdf_path, number))
        for ident in ALL_TARGETS:
            if f"zz{ident}".lower() in text and ident not in found:
                found[ident] = number
    return found


def toc_numbers(source: str, pages: dict[str, int]) -> str:
    def replace(match: re.Match[str]) -> str:
        prefix, target, suffix = match.group(1), match.group(2), match.group(3)
        lookup = "appA" if target == "appendices" else target
        if lookup not in pages:
            raise SystemExit(f"Geen paginanummer gevonden voor TOC-doel {target}.")
        return f"{prefix}{pages[lookup]}{suffix}"

    return re.sub(
        r'(<span class="toc-page" data-target="([^"]+)">)[^<]*(</span>)',
        replace,
        source,
    )


def build_overlay(
    width_pages: int,
    labels: dict[int, str],
    title: str,
    work: Path,
    chrome: str,
) -> Path:
    sheets = []
    for number in range(1, width_pages + 1):
        if number == 1:
            sheets.append('<div class="sheet"></div>')
            continue

        label = html.escape(labels.get(number, title))
        sheets.append(
            f"""
<div class="sheet">
  <div class="footer">
    <div class="left"><span class="mark"></span>SIMTERLINUX <span class="sep">·</span> HANDLEIDING</div>
    <div class="center">{label}</div>
    <div class="right"><span class="num">{number}</span><span class="of"> / {width_pages}</span></div>
  </div>
</div>""".strip()
        )

    document = """<!doctype html>
<html lang="nl">
<head>
<meta charset="utf-8">
<style>
@page { size: A4; margin: 0; }
html, body { margin: 0; padding: 0; background: transparent; }
body { font-family: "DejaVu Sans", sans-serif; }
.sheet {
    width: 210mm;
    height: 296.8mm;
    position: relative;
    page-break-after: always;
    background: transparent;
}
.sheet:last-child { page-break-after: auto; }
.footer {
    position: absolute;
    left: 17mm;
    right: 17mm;
    bottom: 8mm;
    display: flex;
    align-items: center;
    gap: 4mm;
    padding-top: 2.2mm;
    border-top: 0.25mm solid #d8e3ea;
    color: #7a8b98;
    font-size: 7.1pt;
    letter-spacing: 0.02em;
}
.left {
    width: 50mm;
    white-space: nowrap;
    font-size: 6.8pt;
    letter-spacing: 0.12em;
}
.left .mark {
    display: inline-block;
    width: 2.2mm;
    height: 2.2mm;
    margin-right: 1.6mm;
    border-radius: 0.5mm;
    background: #3c8ce6;
    vertical-align: -0.25mm;
}
.left .sep { color: #b1c0ca; }
.center {
    flex: 1;
    text-align: center;
    color: #53697a;
    font-size: 7.1pt;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
}
.right {
    width: 24mm;
    text-align: right;
    white-space: nowrap;
}
.right .num {
    color: #2f6fa8;
    font-weight: bold;
    font-size: 8pt;
}
.right .of { color: #9aaab5; }
</style>
</head>
<body>
""" + "\n".join(sheets) + """
</body>
</html>
"""
    path = work / "overlay.html"
    path.write_text(document, encoding="utf-8")
    pdf = work / "overlay.pdf"
    render_pdf(chrome, path, pdf, work)
    if page_count(pdf) != width_pages:
        raise SystemExit(
            f"Overlay heeft {page_count(pdf)} pagina’s, verwacht {width_pages}."
        )
    return pdf


def outline(writer: PdfWriter, pages: dict[str, int]) -> None:
    writer.add_outline_item(title="Omslag", page_number=0)
    writer.add_outline_item(title="Over deze handleiding", page_number=1)
    writer.add_outline_item(title="Inhoud", page_number=pages["toc"] - 1)

    for part, chapters in PART_CHAPTERS.items():
        num, title = PARTS[part]
        parent = writer.add_outline_item(
            title=f"{num} — {title}", page_number=pages[part] - 1
        )
        for chapter in chapters:
            number, chapter_title = CHAPTERS[chapter]
            writer.add_outline_item(
                title=f"{number}. {chapter_title}",
                page_number=pages[chapter] - 1,
                parent=parent,
            )

    parent = writer.add_outline_item(
        title="Bijlagen", page_number=pages["appA"] - 1
    )
    for appendix, (num, title) in APPENDICES.items():
        writer.add_outline_item(
            title=f"{num} — {title}",
            page_number=pages[appendix] - 1,
            parent=parent,
        )


def main() -> None:
    parser = argparse.ArgumentParser(description="Bouw de Simterlinux-handleiding.")
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT)
    parser.add_argument("--keep-work", action="store_true", help="tijdelijke bestanden bewaren")
    args = parser.parse_args()

    if not SOURCE.is_file():
        raise SystemExit(f"Bron ontbreekt: {SOURCE}")

    chrome = chrome_binary()
    if not shutil.which("pdftotext"):
        raise SystemExit("pdftotext ontbreekt (installeer poppler-utils).")

    temp = Path(tempfile.mkdtemp(prefix="simterlinux-handleiding-"))
    try:
        source = SOURCE.read_text(encoding="utf-8")
        marked = inject_markers(source)
        body_html = temp / "body.html"
        body_html.write_text(marked, encoding="utf-8")

        body_pdf = temp / "body.pdf"
        render_pdf(chrome, body_html, body_pdf, temp)
        pages = find_markers(body_pdf)
        missing = ALL_TARGETS - set(pages)
        if missing:
            raise SystemExit(f"Paginamarkeringen niet gevonden: {sorted(missing)}")

        final_source = toc_numbers(marked, pages)
        final_html = temp / "body-final.html"
        final_html.write_text(final_source, encoding="utf-8")
        final_pdf = temp / "body-final.pdf"
        render_pdf(chrome, final_html, final_pdf, temp)

        final_pages = find_markers(final_pdf)
        if final_pages != pages:
            # Vul de TOC opnieuw met de definitieve paginanummers.
            pages = final_pages
            final_source = toc_numbers(marked, pages)
            final_html.write_text(final_source, encoding="utf-8")
            render_pdf(chrome, final_html, final_pdf, temp)
            final_pages = find_markers(final_pdf)
            if final_pages != pages:
                raise SystemExit("Paginering is niet stabiel tussen de twee runs.")
        pages = final_pages
        marked_total = page_count(final_pdf)

        # De markeringen zijn alleen voor de paginameting. Render de definitieve
        # PDF zonder de onzichtbare markertekst, zodat zoeken en kopiëren schoon
        # blijven.
        clean_source = re.sub(
            r'<span class="pagemark">ZZ[^<]*</span>', "", final_source
        )
        clean_source = clean_source.replace(MARKER_CSS, "")
        final_html.write_text(clean_source, encoding="utf-8")
        clean_pdf = temp / "body-clean.pdf"
        render_pdf(chrome, final_html, clean_pdf, temp)
        if page_count(clean_pdf) != marked_total:
            raise SystemExit(
                "De schone PDF heeft een andere paginering dan de meetversie."
            )
        final_pdf = clean_pdf

        total = page_count(final_pdf)
        labels: dict[int, str] = {}
        for number in range(2, pages["toc"]):
            labels[number] = "Over deze handleiding"
        for number in range(pages["toc"], pages["part1"]):
            labels[number] = "Inhoud"

        by_page = {number: ident for ident, number in pages.items()}
        current = ""
        for number in range(pages["part1"], total + 1):
            if number in by_page:
                current = FOOTER_LABELS[by_page[number]]
            labels[number] = current

        overlay_pdf = build_overlay(total, labels, "Simterlinux — Handleiding", temp, chrome)

        writer = PdfWriter(clone_from=str(final_pdf))
        overlay = PdfReader(str(overlay_pdf))
        for index, page in enumerate(writer.pages):
            if index < len(overlay.pages):
                page.merge_page(overlay.pages[index])

        writer.add_metadata(
            {
                "/Title": "Simterlinux — Handleiding",
                "/Author": "Simterlinux-project",
                "/Subject": "Uitgebreide handleiding voor de Simterlinux-desktop",
                "/Keywords": "Simterlinux, Debian sid, LXQt, BSPWM, Hyprland, Quickshell, Rofi",
                "/Creator": "Simterlinux documentatie",
            }
        )
        outline(writer, pages)
        writer.page_mode = "/UseOutlines"

        args.output.parent.mkdir(parents=True, exist_ok=True)
        with args.output.open("wb") as handle:
            writer.write(handle)

        print(f"PDF geschreven: {args.output}")
        print(f"Pagina’s: {total}")
        print(
            "Inhoudsopgave: "
            + ", ".join(f"{key}={pages[key]}" for key in ("part1", "ch01", "ch05", "ch10", "ch12", "appA"))
        )
        if args.keep_work:
            print(f"Tijdelijke bestanden: {temp}")
    finally:
        if not args.keep_work:
            shutil.rmtree(temp, ignore_errors=True)


if __name__ == "__main__":
    main()
