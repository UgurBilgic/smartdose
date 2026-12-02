"""tools/build_drug_catalog.py

TİTCK'nın yayımladığı ilaç listesini (Excel) uygulamanın ilaç kataloğuna
(assets/data/drug_catalog.json) çevirir.

Kullanım:
    python tools/build_drug_catalog.py <liste.xlsx> [cikti.json] [--date YYYY-MM-DD]

Girdi: "Ruhsatlı Beşeri Tıbbi Ürünler Listesi" ya da "İlaç Fiyat Listesi"
Excel dosyası. Başlık satırı ilk 15 satırda aranır; barkod sütunu adında
"BARKOD", ürün adı sütunu "ÜRÜN ADI" / "İLAÇ ADI", etken madde sütunu
"ETKEN" / "ETKİN" geçen sütundur. Yalnızca 13 haneli barkodlu satırlar alınır.

Çıktı biçimi:
    {"source": "...", "updated": "YYYY-MM-DD",
     "items": {"8699999999999": ["ÜRÜN ADI", "ETKEN MADDE"], ...}}

Gerekli paket: openpyxl (pip install openpyxl).
"""

import argparse
import datetime
import json
import re
import sys
from pathlib import Path

from openpyxl import load_workbook

DEFAULT_OUTPUT = Path(__file__).resolve().parent.parent / "assets" / "data" / "drug_catalog.json"
BARCODE = re.compile(r"^\d{13}$")


def _normalize(header):
    """Başlığı karşılaştırma için büyük harfe ve tek boşluğa indirger."""
    text = str(header or "").replace("i", "İ").replace("ı", "I").upper()
    return " ".join(text.split())


def _find_columns(rows):
    """İlk 15 satırda başlık satırını ve sütun indekslerini bulur."""
    for index, row in enumerate(rows[:15]):
        headers = [_normalize(cell) for cell in row]
        barcode = next((i for i, h in enumerate(headers) if "BARKOD" in h), None)
        name = next(
            (i for i, h in enumerate(headers)
             if "ÜRÜN ADI" in h or "İLAÇ ADI" in h or h in ("ÜRÜN", "İLAÇ")),
            None,
        )
        ingredient = next(
            (i for i, h in enumerate(headers) if "ETKEN" in h or "ETKİN" in h),
            None,
        )
        if barcode is not None and name is not None:
            return index, barcode, name, ingredient
    raise SystemExit("Başlık satırı bulunamadı (BARKOD ve ÜRÜN/İLAÇ ADI sütunları gerekli).")


def _barcode(value):
    """Hücredeki barkodu 13 haneli metne çevirir; uygun değilse None."""
    if value is None:
        return None
    if isinstance(value, float):
        value = int(value)
    text = str(value).strip()
    return text if BARCODE.match(text) else None


def build(source, output, updated):
    workbook = load_workbook(source, read_only=True, data_only=True)
    sheet = workbook.worksheets[0]
    rows = [list(row) for row in sheet.iter_rows(values_only=True)]
    header_row, barcode_col, name_col, ingredient_col = _find_columns(rows)

    items = {}
    for row in rows[header_row + 1:]:
        if barcode_col >= len(row) or name_col >= len(row):
            continue
        barcode = _barcode(row[barcode_col])
        name = str(row[name_col] or "").strip()
        if barcode is None or not name:
            continue
        ingredient = ""
        if ingredient_col is not None and ingredient_col < len(row):
            ingredient = str(row[ingredient_col] or "").strip()
        # Aynı barkod birden çok kez geçerse ilk kayıt korunur.
        items.setdefault(barcode, [name, ingredient])

    catalog = {
        "source": f"TİTCK – {Path(source).name}",
        "updated": updated,
        "items": dict(sorted(items.items())),
    }
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(
        json.dumps(catalog, ensure_ascii=False, separators=(",", ":")),
        encoding="utf-8",
    )
    print(f"{len(items)} ilaç yazıldı: {output}")


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[2])
    parser.add_argument("source", type=Path, help="TİTCK Excel dosyası (.xlsx)")
    parser.add_argument("output", type=Path, nargs="?", default=DEFAULT_OUTPUT)
    parser.add_argument("--date", default=datetime.date.today().isoformat(),
                        help="Listenin yayın tarihi (YYYY-MM-DD)")
    args = parser.parse_args()
    if not args.source.exists():
        sys.exit(f"Dosya bulunamadı: {args.source}")
    build(args.source, args.output, args.date)


if __name__ == "__main__":
    main()
