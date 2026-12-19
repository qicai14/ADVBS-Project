#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.10"
# dependencies = ["python-docx"]
# ///
"""Build the group report (one APU-formatted .docx) from report/*.md.

Usage: scripts/build-report.sh [--text] [--strict]

Reads the section files in the order of report/order.txt, expands the directives
below, and runs pandoc with a reference docx made from the submission scaffold
(Times New Roman 12 pt, 1.5 line spacing). Output goes to build/ (gitignored):
  build/GSHG-report.docx         the report, ready to paste into the OneDrive master
  build/reflection-M#.docx       one per report/reflections/M#-reflection.md

Directives (each alone on its line in a report/*.md file):
  {{shot:M1-q1|Figure: caption}}   the IDE screenshot report/figures/results/M1-q1.png,
                                   captured by scripts/capture-results.sh from the
                                   region "q1" of the slot's .sql files.
  {{result:M1-q1}}                 the text output M1_*/results/M1-q1.txt of that same run.
Figures from design/diagrams/export/ and report/figures/ use plain Markdown image
syntax with repo-root paths, e.g. ![Figure 1: ...](design/diagrams/export/erd-1-conceptual.png).

Code is never pasted by hand. In the submission build a shot is the screenshot
(the lecturer wants code and results as IDE screenshots, docs/documentation-style.md).
With --text a shot expands to the SQL text of its region plus its results/*.txt
output instead: a draft for reading and review, not for submission.
--strict exits 1 on a missing screenshot, region or result, a [CITE Cn] slot,
or a TODO line.
"""
import pathlib, re, shutil, subprocess, sys, tempfile

import docx
from docx.shared import Pt

ROOT = pathlib.Path(__file__).resolve().parent.parent
REPORT = ROOT / "report"
BUILD = ROOT / "build"
SCAFFOLD = ROOT / "submissions" / "ADVBS Group Assignment - Documentation.docx"
SHOT_RE = re.compile(r"^\{\{shot:(M\d)-([\w-]+)\|(.*?)\}\}\s*$")
RESULT_RE = re.compile(r"^\{\{result:(M\d)-([\w-]+)\}\}\s*$")
PAGE_BREAK = '```{=openxml}\n<w:p><w:r><w:br w:type="page"/></w:r></w:p>\n```\n'
TOC = ('```{=openxml}\n<w:p><w:pPr><w:pStyle w:val="TOCHeading"/></w:pPr><w:r><w:t>Table of Contents</w:t></w:r></w:p>'
       '<w:p><w:r><w:fldChar w:fldCharType="begin" w:dirty="true"/></w:r><w:r><w:instrText xml:space="preserve"> TOC \\o "1-3" \\h \\z \\u </w:instrText></w:r>'
       '<w:r><w:fldChar w:fldCharType="separate"/></w:r><w:r><w:t>Right-click and choose Update Field to build the table of contents.</w:t></w:r>'
       '<w:r><w:fldChar w:fldCharType="end"/></w:r></w:p>\n```\n')

problems: list[str] = []


def slot_dir(slot: str) -> pathlib.Path:
    hits = sorted(ROOT.glob(f"{slot}_*/"))
    if not hits:
        raise SystemExit(f"no folder for slot {slot}")
    return hits[0]


def region(slot: str, item: str) -> str | None:
    """Text between '-- region: item' and '-- endregion: item' in the slot's .sql files."""
    pat = re.compile(rf"^--\s*region:\s*{re.escape(item)}\s*$(.*?)^--\s*endregion:\s*{re.escape(item)}\s*$", re.M | re.S)
    for f in sorted(slot_dir(slot).glob("*.sql")):
        m = pat.search(f.read_text(encoding="utf-8"))
        if m:
            return m.group(1).strip("\n")
    return None


def result_file(slot: str, item: str) -> pathlib.Path:
    return slot_dir(slot) / "results" / f"{slot}-{item}.txt"


def fence(text: str, lang: str = "") -> str:
    return f"```{lang}\n{text.rstrip()}\n```\n"


def expand(md: str, src: str, text_mode: bool) -> str:
    out = []
    for line in md.splitlines():
        m = SHOT_RE.match(line)
        if m:
            slot, item, cap = m.groups()
            if text_mode:
                code = region(slot, item)
                if code is None:
                    problems.append(f"{src}: no SQL region '{item}' in {slot}")
                    code = f"-- region {item} not found"
                res = result_file(slot, item)
                out.append(f"*{cap}*\n\n" + fence(code, "sql") + "\n" + (fence(res.read_text(encoding='utf-8')) if res.exists() else ""))
            else:
                png = REPORT / "figures" / "results" / f"{slot}-{item}.png"
                if png.exists():
                    out.append(f"![{cap}]({png.relative_to(ROOT).as_posix()})")
                else:
                    problems.append(f"{src}: screenshot missing {png.relative_to(ROOT)}")
                    out.append(f"**[SCREENSHOT MISSING: {slot}-{item}. {cap}]**")
            continue
        m = RESULT_RE.match(line)
        if m:
            slot, item = m.groups()
            res = result_file(slot, item)
            if res.exists():
                out.append(fence(res.read_text(encoding="utf-8")))
            else:
                problems.append(f"{src}: result missing {res.relative_to(ROOT)}")
                out.append(f"**[RESULT MISSING: {slot}-{item}]**")
            continue
        if "[CITE " in line:
            problems.append(f"{src}: open citation slot: {line.strip()[:80]}")
        if re.match(r"^\s*TODO\b", line):
            problems.append(f"{src}: {line.strip()[:80]}")
        for img in re.findall(r"!\[[^\]]*\]\(([^)\s]+)\)", line):
            if not (ROOT / img).exists():
                problems.append(f"{src}: figure missing {img}")
        out.append(line)
    return "\n".join(out) + "\n"


def reference_docx(tmp: pathlib.Path) -> pathlib.Path:
    """The scaffold's styles, with APU body text enforced on the styles pandoc uses."""
    ref = tmp / "reference.docx"
    shutil.copy(SCAFFOLD, ref)
    d = docx.Document(str(ref))
    names = {s.name for s in d.styles}
    for name in ("Normal", "Body Text", "First Paragraph", "Compact", "Caption", "Image Caption", "Table Caption",
                 "Heading 1", "Heading 2", "Heading 3", "Heading 4", "Title", "TOC Heading"):
        if name not in names:
            continue
        st = d.styles[name]
        st.font.name = "Times New Roman"
        if name in ("Normal", "Body Text", "First Paragraph", "Compact"):
            st.font.size = Pt(12)
            st.paragraph_format.line_spacing = 1.5
    d.save(str(ref))
    return ref


def pandoc(md: pathlib.Path, ref: pathlib.Path, out: pathlib.Path) -> None:
    cmd = ["pandoc", str(md), "--from", "markdown+raw_attribute-implicit_figures", "--reference-doc", str(ref),
           "--resource-path", str(ROOT), "-o", str(out)]
    # implicit_figures off keeps our own "Figure n:" captions as written; turn it on if Word captions are wanted.
    r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    if r.returncode:
        raise SystemExit("pandoc failed:\n" + r.stderr)
    if r.stderr.strip():
        print("pandoc warnings:\n" + r.stderr.strip())
    # Source Code and table text in Times New Roman would break alignment; everything else is TNR.
    d = docx.Document(str(out))
    for p in d.paragraphs:
        if p.style.name not in ("Source Code",):
            for run in p.runs:
                if run.style is None or run.style.name != "Verbatim Char":
                    run.font.name = "Times New Roman"
    d.save(str(out))


def main() -> int:
    text_mode = "--text" in sys.argv
    strict = "--strict" in sys.argv
    if not shutil.which("pandoc"):
        raise SystemExit("pandoc not found (brew install pandoc / winget install JohnMacFarlane.Pandoc)")
    order = [l.split("#", 1)[0].strip() for l in (REPORT / "order.txt").read_text(encoding="utf-8").splitlines()]
    order = [o for o in order if o]
    BUILD.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory() as t:
        tmp = pathlib.Path(t)
        ref = reference_docx(tmp)
        parts = []
        for i, name in enumerate(order):
            f = REPORT / name
            if not f.exists():
                problems.append(f"order.txt: missing file report/{name}")
                continue
            parts.append(expand(f.read_text(encoding="utf-8"), f"report/{name}", text_mode))
            if i == 0:  # after the cover: page break, table of contents, page break
                parts.append(PAGE_BREAK + TOC + PAGE_BREAK)
        md = tmp / "report.md"
        md.write_text("\n\n".join(parts), encoding="utf-8")
        suffix = "-text" if text_mode else ""
        out = BUILD / f"GSHG-report{suffix}.docx"
        pandoc(md, ref, out)
        print(f"built {out.relative_to(ROOT)}")
        for refl in sorted((REPORT / "reflections").glob("M*-reflection.md")):
            rmd = tmp / refl.name
            rmd.write_text(expand(refl.read_text(encoding="utf-8"), f"report/reflections/{refl.name}", text_mode), encoding="utf-8")
            rout = BUILD / f"reflection-{refl.name.split('-')[0]}{suffix}.docx"
            pandoc(rmd, ref, rout)
            print(f"built {rout.relative_to(ROOT)}")
    if problems:
        print(f"\n{len(problems)} open item(s):")
        for p in problems:
            print("  - " + p)
    return 1 if (strict and problems) else 0


if __name__ == "__main__":
    sys.exit(main())
