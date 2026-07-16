#!/usr/bin/env python3
"""Build portable SVG wordmarks from the approved Montserrat OTF sources.

The selected Sketch document contains the symbol only. This script preserves that
source and replaces live SVG text in the current lockups with Montserrat outlines,
including the deliberately small, raised registered mark after ERAS. Fontconfig is
required and verified explicitly so Pango cannot silently substitute a fallback.
"""

from __future__ import annotations

import hashlib
import html
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import xml.etree.ElementTree as ET


ROOT = Path(__file__).resolve().parents[4]
BRAND = ROOT / "docs/design/brand"
FONT_ROOT = Path.home() / "Library/Fonts"
FONTS = {
    "Montserrat-Bold.otf": "4a320e0b179884161789a0f1fa9aa017176a1385fc3bbebd9c9b3e896940a15f",
    "Montserrat-SemiBold.otf": "2ad662b83c167a1c796b9ec2acfbc45b39f35911c169439bfa5db2d8fb080209",
    "Montserrat-ExtraBold.otf": "0add8df78df0bcd1049ebdac012bbbb9e0048eff2f48ec1628332aee3a3ecb69",
}
FONT_STYLES = {
    "Montserrat-Bold.otf": "Bold",
    "Montserrat-SemiBold.otf": "SemiBold",
    "Montserrat-ExtraBold.otf": "ExtraBold",
}
XLINK_HREF = "{http://www.w3.org/1999/xlink}href"
SVG_NS = "{http://www.w3.org/2000/svg}"
BEGIN = "  <!-- BEGIN GENERATED MONTSERRAT WORDMARK -->"
END = "  <!-- END GENERATED MONTSERRAT WORDMARK -->"


def verify_inputs() -> None:
    if shutil.which("pango-view") is None:
        raise SystemExit("pango-view is required to outline the Montserrat wordmark")
    if shutil.which("fc-match") is None:
        raise SystemExit("fc-match is required to verify the selected Montserrat faces")
    for filename, expected in FONTS.items():
        path = FONT_ROOT / filename
        if not path.is_file():
            raise SystemExit(f"Missing approved font source: {path}")
        actual = hashlib.sha256(path.read_bytes()).hexdigest()
        if actual != expected:
            raise SystemExit(f"Unexpected SHA-256 for {path}: {actual}")

    with tempfile.TemporaryDirectory(prefix="eras-fontconfig-") as cache_dir:
        env = os.environ.copy()
        env["XDG_CACHE_HOME"] = cache_dir
        env["PANGOCAIRO_BACKEND"] = "fc"
        for filename, style in FONT_STYLES.items():
            expected_path = (FONT_ROOT / filename).resolve()
            result = subprocess.run(
                ["fc-match", "-f", "%{file}\n", f"Montserrat:style={style}"],
                check=True,
                env=env,
                capture_output=True,
                text=True,
            )
            selected = result.stdout.strip().splitlines()
            if len(selected) != 1 or Path(selected[0]).resolve() != expected_path:
                selected_label = selected[0] if selected else "no face"
                raise SystemExit(
                    f"Fontconfig selected {selected_label!r} for Montserrat {style}; "
                    f"expected {expected_path}"
                )


def pango_outline(
    markup: str, font: str, color: str
) -> tuple[int, int, float, list[dict[str, str]]]:
    with tempfile.TemporaryDirectory(prefix="eras-wordmark-") as temp_dir:
        output = Path(temp_dir) / "outlined.svg"
        env = os.environ.copy()
        env["XDG_CACHE_HOME"] = temp_dir
        env["PANGOCAIRO_BACKEND"] = "fc"
        subprocess.run(
            [
                "pango-view",
                "--no-display",
                "--pixels",
                "--margin=0",
                "--background=transparent",
                f"--foreground={color}",
                f"--font={font}",
                "--markup",
                f"--text={markup}",
                f"--output={output}",
            ],
            check=True,
            env=env,
            stdout=subprocess.DEVNULL,
        )
        root = ET.parse(output).getroot()

    width = int(root.attrib["width"])
    height = int(root.attrib["height"])
    glyphs = {
        element.attrib["id"]: element
        for element in root.findall(f".//*[@id]")
        if element.tag == f"{SVG_NS}g"
    }
    paths: list[dict[str, str]] = []
    baseline: float | None = None
    for group in root.findall(f"{SVG_NS}g"):
        for use in group.findall(f"{SVG_NS}use"):
            glyph = glyphs[use.attrib[XLINK_HREF].lstrip("#")]
            x = use.attrib.get("x", "0")
            y = use.attrib.get("y", "0")
            if baseline is None:
                baseline = float(y)
            for element in glyph:
                if element.tag != f"{SVG_NS}path":
                    continue
                transform = f"translate({x} {y})"
                if element.attrib.get("transform"):
                    transform += " " + element.attrib["transform"]
                paths.append({"d": element.attrib["d"], "transform": transform})
    if not paths or baseline is None:
        raise SystemExit("pango-view returned no outline paths")
    return width, height, baseline, paths


def path_group(paths: list[dict[str, str]], *, x: float, y: float, fill: str, role: str) -> str:
    lines = [
        f'  <g class="brand-wordmark-{role}" fill="{fill}" transform="translate({x:g} {y:g})"',
        '     data-font-family="Montserrat" data-font-source="outlined">',
    ]
    for path in paths:
        lines.append(
            f'    <path transform="{html.escape(path["transform"], quote=True)}" '
            f'd="{html.escape(path["d"], quote=True)}"/>'
        )
    lines.append("  </g>")
    return "\n".join(lines)


def generated_block(
    primary_paths: list[dict[str, str]],
    secondary_paths: list[dict[str, str]],
    *,
    primary_x: float,
    primary_y: float,
    secondary_x: float,
    secondary_y: float,
    primary_fill: str,
    secondary_fill: str,
) -> str:
    return "\n".join(
        [
            BEGIN,
            path_group(primary_paths, x=primary_x, y=primary_y, fill=primary_fill, role="primary"),
            path_group(secondary_paths, x=secondary_x, y=secondary_y, fill=secondary_fill, role="secondary"),
            END,
        ]
    )


def replace_wordmark(path: Path, block: str) -> None:
    content = path.read_text(encoding="utf-8")
    content = content.replace("ERAS Society Pediatrics", "ERAS® Society Pediatrics")
    generated_pattern = re.compile(
        r"^(?P<indent>[ \t]*)<!-- BEGIN GENERATED MONTSERRAT WORDMARK -->.*?"
        r"^(?P=indent)<!-- END GENERATED MONTSERRAT WORDMARK -->",
        re.DOTALL | re.MULTILINE,
    )
    generated_match = generated_pattern.search(content)
    if generated_match:
        indent = generated_match.group("indent")
        replacement = "\n".join(indent + line[2:] for line in block.splitlines())
        content = generated_pattern.sub(replacement, content, count=1)
    else:
        live_text_pattern = re.compile(
            r'^(?P<indent>[ \t]*)<text[^>]*>ERAS Society</text>\n'
            r'(?P=indent)<text[^>]*>PEDIATRICS</text>',
            re.MULTILINE,
        )
        live_text_match = live_text_pattern.search(content)
        if live_text_match is None:
            raise SystemExit(f"Could not locate the live wordmark in {path}")
        indent = live_text_match.group("indent")
        replacement = "\n".join(indent + line[2:] for line in block.splitlines())
        content = live_text_pattern.sub(replacement, content, count=1)
    path.write_text(content, encoding="utf-8")


def main() -> None:
    verify_inputs()

    primary_markup = (
        '<span font_desc="Montserrat Bold 27">ERAS</span>'
        '<span font_desc="Montserrat SemiBold 9" rise="12000">®</span>'
        '<span font_desc="Montserrat Bold 27"> Society</span>'
    )
    secondary_markup = (
        '<span font_desc="Montserrat ExtraBold 18" letter_spacing="3482">PEDIATRICS</span>'
    )
    primary_width, _, primary_baseline, primary_paths = pango_outline(
        primary_markup, "Montserrat Bold 27", "#0B2F5B"
    )
    secondary_width, _, secondary_baseline, secondary_paths = pango_outline(
        secondary_markup, "Montserrat ExtraBold 18", "#155EEF"
    )

    horizontal = generated_block(
        primary_paths,
        secondary_paths,
        primary_x=98,
        primary_y=43 - primary_baseline,
        secondary_x=99,
        secondary_y=70 - secondary_baseline,
        primary_fill="#0B2F5B",
        secondary_fill="#155EEF",
    )
    horizontal_reversed = generated_block(
        primary_paths,
        secondary_paths,
        primary_x=98,
        primary_y=43 - primary_baseline,
        secondary_x=99,
        secondary_y=70 - secondary_baseline,
        primary_fill="#FFFFFF",
        secondary_fill="#FFFFFF",
    )
    stacked = generated_block(
        primary_paths,
        secondary_paths,
        primary_x=(300 - primary_width) / 2,
        primary_y=111 - primary_baseline,
        secondary_x=(300 - secondary_width) / 2,
        secondary_y=143 - secondary_baseline,
        primary_fill="#0B2F5B",
        secondary_fill="#155EEF",
    )
    stacked_reversed = generated_block(
        primary_paths,
        secondary_paths,
        primary_x=(300 - primary_width) / 2,
        primary_y=111 - primary_baseline,
        secondary_x=(300 - secondary_width) / 2,
        secondary_y=143 - secondary_baseline,
        primary_fill="#FFFFFF",
        secondary_fill="#FFFFFF",
    )

    replace_wordmark(BRAND / "eras-pediatrics-lockup-horizontal.svg", horizontal)
    replace_wordmark(BRAND / "eras-pediatrics-lockup-horizontal-reversed.svg", horizontal_reversed)
    replace_wordmark(BRAND / "eras-pediatrics-lockup-stacked.svg", stacked)
    replace_wordmark(BRAND / "eras-pediatrics-lockup-stacked-reversed.svg", stacked_reversed)
    replace_wordmark(BRAND / "forward-path-size-variant-comparison.svg", horizontal)

    social_primary_markup = (
        '<span font_desc="Montserrat Bold 40">ERAS</span>'
        '<span font_desc="Montserrat SemiBold 13" rise="18000">®</span>'
        '<span font_desc="Montserrat Bold 40"> Society</span>'
    )
    social_secondary_markup = (
        '<span font_desc="Montserrat ExtraBold 24" letter_spacing="5120">PEDIATRICS</span>'
    )
    _, _, social_primary_baseline, social_primary_paths = pango_outline(
        social_primary_markup, "Montserrat Bold 40", "#FFFFFF"
    )
    _, _, social_secondary_baseline, social_secondary_paths = pango_outline(
        social_secondary_markup, "Montserrat ExtraBold 24", "#FFFFFF"
    )
    social = generated_block(
        social_primary_paths,
        social_secondary_paths,
        primary_x=205,
        primary_y=127 - social_primary_baseline,
        secondary_x=207,
        secondary_y=170 - social_secondary_baseline,
        primary_fill="#FFFFFF",
        secondary_fill="#FFFFFF",
    )
    replace_wordmark(BRAND / "social/eras-pediatrics-social-default.svg", social)
    replace_wordmark(BRAND / "social/eras-pediatrics-social-card-template.svg", social)

    print("Built Montserrat outline wordmarks from verified Fontconfig-selected sources.")


if __name__ == "__main__":
    main()
