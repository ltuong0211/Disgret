"""Packs the dashboard, its data and its fonts into one HTML file that opens offline (spec 039).

    python3 tool/eval/export_html.py <out.html>
"""
import base64
import re
import sys
from pathlib import Path

folder = Path(__file__).resolve().parents[2] / 'tools' / 'eval_dashboard'
html = (folder / 'index.html').read_text()
data = (folder / 'cohort.js').read_text().replace('</', '<\\/')
tag = '<script src="cohort.js"></script>'
assert tag in html
html = html.replace(tag, f'<script>\n{data}</script>')


def inline(match):
    font = base64.b64encode((folder / match.group(1)).read_bytes()).decode()
    return f'url("data:font/ttf;base64,{font}")'


html = re.sub(r'url\("(\.\./[^"]+\.ttf)"\)', inline, html)
Path(sys.argv[1]).write_text(html)
