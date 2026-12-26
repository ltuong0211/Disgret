"""Writes the evaluation workbook from the dashboard data (spec 039). Needs openpyxl.

    python3 tool/eval/export_xlsx.py tools/eval_dashboard/cohort.js <out.xlsx>

The second half stores each formula's result next to it, for viewers that do not calculate.
"""
import json, sys
from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side
from openpyxl.utils import get_column_letter as L
from openpyxl.comments import Comment
from openpyxl.worksheet.properties import PageSetupProperties

src, out = sys.argv[1], sys.argv[2]
raw = open(src).read()
C = json.loads(raw[raw.index('{'):raw.rindex('}')+1])
R = C['sim']; rules = C['rules']
F = 'Arial'
def font(**k):
    k.setdefault('color', '16213F')
    return Font(name=F, **k)
NAVY, INK, MUTED, LINE = '1D2D5F', '16213F', '5C6784', 'DDE4EF'
def solid(c): return PatternFill('solid', fgColor=c)
head_fill, band, warn = solid(NAVY), solid('EEF2F8'), solid('FFD166')
thin = Border(bottom=Side(style='thin', color=LINE))
MID = Alignment(vertical='center')
CENTER = Alignment(horizontal='center', vertical='center', wrap_text=True)
SIM_NOTE = f'DỮ LIỆU MÔ PHỎNG. {R["participantCount"]} người dùng này do chương trình sinh ra để chạy thử hệ thống đo, không phải người thật. Các con số chưa nói lên hiệu quả của DisGret.'
def title(ws, first, last, text, sub):
    """Navy band across the sheet: title, then one line of explanation."""
    for r, h in ((1, 34), (2, 24)):
        ws.row_dimensions[r].height = h
        for i in range(first, last + 1): ws.cell(r, i).fill = head_fill
    ws.cell(1, first, text).font = font(bold=True, size=18, color='FFFFFF')
    ws.cell(2, first, sub).font = font(size=10.5, color='C3CDEA')
    for r in (1, 2): ws.cell(r, first).alignment = Alignment(vertical='center', indent=1)
    ws.sheet_view.showGridLines = False
def header(cells):
    for x in cells:
        x.font = font(bold=True, color='FFFFFF'); x.fill = head_fill; x.alignment = CENTER
wb = Workbook()

# ---- Ghi chú
g = wb.active; g.title = 'Ghi chú'
lines = [
 ('Các sheet', font(bold=True)),
 ('Tổng hợp: từng tiêu chí so với mục tiêu trong báo cáo, tính bằng công thức từ sheet Từng người.', font()),
 ('Từng người: số đếm của mỗi người; tỉ lệ và Đạt/Chưa đạt là công thức theo ngưỡng ở sheet Quy tắc.', font()),
 ('Quy tắc: các ngưỡng. Ô chữ xanh là ô có thể sửa; Tổng hợp và Từng người tự tính lại.', font()),
 ('Phân bố: điểm 1–5 trước/sau clip, lựa chọn trên màn Dizzy, thời gian rời tab.', font()),
 ('', font()),
 ('Cách tính trên bản web', font(bold=True)),
 ('R1: màn Dizzy hiện khi quay lại tab Focus sau hơn 20 giây. Đạt khi chọn “Quay lại học” ở ≥ 50% số lần (cần ≥ 2 lần).', font()),
 ('R2.1: điểm “muốn học cỡ nào” 1–5 trước và sau clip; trung bình theo người rồi trung bình cả nhóm. Đạt khi tăng ≥ 0,5.', font()),
 ('R2.2: giờ bắt đầu của thói quen có giờ cố định, chỉ những ngày có học; đáp ứng khi có phiên bắt đầu từ 5 phút trước đến 10 phút sau. Đạt khi ≥ 50% giờ hẹn (cần ≥ 3).', font()),
 ('R3.1: lần rời tab có Dizzy hiện; đạt khi quay lại trong 5 phút ở ≥ 50% số lần (cần ≥ 2).', font()),
 ('R3.2: mỗi lần “Tạm dừng” là một lần nghỉ; đúng hẹn khi tiếp tục trong 5 phút. Đạt khi ≥ 70% số lần nghỉ (cần ≥ 2).', font()),
 ('R4.1: phiên hoàn thành khi chạy đủ số phút đã đặt (lệch ≤ 5 giây). Đạt khi ≥ 60% số phiên (cần ≥ 3).', font()),
 ('R4.2: người tham gia từ 14 ngày; đạt khi phút 7 ngày gần nhất ≥ phút 7 ngày đầu.', font()),
]
title(g, 1, 1, 'Ghi chú', f'Số liệu gom ngày {C["generatedAt"][:10]}')
g.cell(4, 1, SIM_NOTE).fill = warn; g.cell(4, 1).font = font(bold=True, color=NAVY)
g.cell(4, 1).alignment = Alignment(wrap_text=True, vertical='center', indent=1); g.row_dimensions[4].height = 40
for i,(t,f) in enumerate(lines,6):
    c = g.cell(i,1,t); c.font = f; c.alignment = Alignment(wrap_text=True, vertical='center', indent=1); g.row_dimensions[i].height = 34 if len(t) > 105 else 21
g.column_dimensions['A'].width = 120

# ---- Quy tắc
q = wb.create_sheet('Quy tắc')
title(q, 1, 3, 'Quy tắc', 'Sửa ô chữ xanh, các sheet khác tự tính lại')
for i, x in enumerate(['Tham số', 'Giá trị', 'Ghi chú'], 1): q.cell(4, i, x)
header(q[4]); q.row_dimensions[4].height = 24
rows = [
 ('R1 tỉ lệ chọn học cần đạt', rules['r1StudyShare'], '%'), ('R1 số màn tối thiểu', 2, ''),
 ('R1 mục tiêu (tỉ lệ người đạt)', .30, '%'),
 ('R2.1 mức tăng tối thiểu', rules['r21MinRise'], ''),
 ('R2.2 tỉ lệ giờ hẹn cần đáp ứng', rules['r22SlotShare'], '%'), ('R2.2 số giờ hẹn tối thiểu', 3, ''),
 ('R2.2 mục tiêu', .40, '%'),
 ('R3.1 tỉ lệ quay lại ≤ 5 phút cần đạt', rules['r31ReturnShare'], '%'), ('R3.1 số lần rời tab tối thiểu', 2, ''),
 ('R3.1 mục tiêu', .40, '%'),
 ('R3.2 tỉ lệ nghỉ đúng hẹn cần đạt', rules['r32OnTimeShare'], '%'), ('R3.2 số lần nghỉ tối thiểu', 2, ''),
 ('R3.2 mục tiêu', .60, '%'),
 ('R4.1 tỉ lệ phiên hoàn thành cần đạt', rules['r41CompleteShare'], '%'), ('R4.1 số phiên tối thiểu', 3, ''),
 ('R4.1 mục tiêu', .50, '%'),
 ('R4.2 số ngày tối thiểu', rules['r42MinDays'], ''), ('R4.2 mục tiêu', .60, '%'),
]
for r in rows: q.append([r[0], r[1], 'Mục tiêu lấy từ báo cáo (slide 9–12)' if 'mục tiêu' in r[0] else 'Ngưỡng của spec 039'])
ref = {}
for i,r in enumerate(rows, 5):
    q.row_dimensions[i].height = 21
    for x in q[i]: x.font = font(); x.border = thin; x.alignment = MID
    ref[r[0]] = f"'Quy tắc'!$B${i}"
    c = q.cell(i,2); c.font = font(color='0000FF', bold=True); c.fill = solid('FFF6DC'); c.alignment = CENTER
    c.number_format = '0%' if r[2]=='%' else '0.0' if isinstance(r[1], float) else '0'
q.column_dimensions['A'].width = 42; q.column_dimensions['B'].width = 10; q.column_dimensions['C'].width = 40

# ---- Từng người
p = wb.create_sheet('Từng người')
groups = [('Người tham gia',8),('R1 · màn Dizzy',4),('R2.1 · điểm 1–5',3),('R2.2 · giờ hẹn',4),
          ('R3.1 · rời tab',4),('R3.2 · nghỉ',4),('R4.1 · phiên',4),('R4.2 · phút',3)]
heads = ['Mã','Nguồn','Tên mô phỏng','Cấp học','Kiểu người dùng','Số ngày','Số phiên','Phút tập trung',
 'Số lần hiện','Chọn học','Tỉ lệ','Kết quả',
 'Số cặp','TB trước','TB sau',
 'Giờ hẹn','Đáp ứng','Tỉ lệ','Kết quả',
 'Lần rời tab','Quay lại ≤ 5 phút','Tỉ lệ','Kết quả',
 'Lần nghỉ','Đúng hẹn','Tỉ lệ','Kết quả',
 'Số phiên','Hoàn thành','Tỉ lệ','Kết quả',
 'Tuần đầu','7 ngày cuối','Kết quả']
col = 1
for name, n in groups:
    p.merge_cells(start_row=1, start_column=col, end_row=1, end_column=col+n-1)
    c = p.cell(1, col, name); c.font = font(bold=True, color='FFFFFF'); c.fill = head_fill
    c.alignment = Alignment(horizontal='center')
    col += n
for i,h in enumerate(heads,1):
    c = p.cell(2,i,h); c.font = font(bold=True, size=10, color=MUTED); c.fill = band
    c.alignment = Alignment(wrap_text=True, vertical='center', horizontal='center'); c.border = thin
def cnt(chk): return 0 if chk['rate'] is None else round(chk['rate']*chk['n'])
def verdict(n, k, rate, need, minn):
    return f'=IF({n}{k}<{minn},"–",IF({rate}{k}>={need},"Đạt","Chưa đạt"))'
people = sorted(R['participants'], key=lambda x: x['participant'])
for k, m in enumerate(people, 3):
    ps = m.get('persona') or {}
    vals = [m['participant'], 'Mô phỏng' if m['source']=='sim' else 'Thật', ps.get('alias',''), ps.get('level',''), ps.get('archetype',''),
            m['days'], m['sessions'], m['focusMinutes'],
            m['r1']['n'], cnt(m['r1']), None, None,
            m['r21']['pairs'], m['r21']['before'], m['r21']['after'],
            m['r22']['n'], cnt(m['r22']), None, None,
            m['r31']['n'], cnt(m['r31']), None, None,
            m['r32']['n'], cnt(m['r32']), None, None,
            m['r41']['n'], cnt(m['r41']), None, None,
            m['r42']['firstWeek'], m['r42']['lastWeek'], None]
    for i,v in enumerate(vals,1):
        c = p.cell(k,i,v); c.font = font(bold=i in (1,), size=10.5)
    for rc, nc, pc, vc, need, minn in [('K','I','J','L','R1 tỉ lệ chọn học cần đạt','R1 số màn tối thiểu'),
        ('R','P','Q','S','R2.2 tỉ lệ giờ hẹn cần đáp ứng','R2.2 số giờ hẹn tối thiểu'),
        ('V','T','U','W','R3.1 tỉ lệ quay lại ≤ 5 phút cần đạt','R3.1 số lần rời tab tối thiểu'),
        ('Z','X','Y','AA','R3.2 tỉ lệ nghỉ đúng hẹn cần đạt','R3.2 số lần nghỉ tối thiểu'),
        ('AD','AB','AC','AE','R4.1 tỉ lệ phiên hoàn thành cần đạt','R4.1 số phiên tối thiểu')]:
        p[f'{rc}{k}'] = f'=IF({nc}{k}=0,"",{pc}{k}/{nc}{k})'; p[f'{rc}{k}'].number_format = '0%'; p[f'{rc}{k}'].font = font()
        p[f'{vc}{k}'] = verdict(nc, k, rc, ref[need], ref[minn]); p[f'{vc}{k}'].font = font()
    p[f'AH{k}'] = f'=IF(F{k}<{ref["R4.2 số ngày tối thiểu"]},"–",IF(AND(AG{k}>=AF{k},AG{k}>0),"Đạt","Chưa đạt"))'
    p[f'AH{k}'].font = font()
    for c in ('N','O'):
        p[f'{c}{k}'].number_format = '0.00'
    if ps.get('about'): p[f'E{k}'].comment = Comment(ps['about'], 'DisGret')
last = 2 + len(people)
widths = [10,11,11,13,21,8,8,10] + [10] * 26
for i,w in enumerate(widths,1): p.column_dimensions[L(i)].width = w
RESULT = ['L','S','W','AA','AE','AH']
for c in RESULT: p.column_dimensions[c].width = 12
# Raw counts sit in collapsed groups: the + above the columns opens them.
for c in ['I','J','M','P','Q','T','U','X','Y','AB','AC']:
    p.column_dimensions[c].outlineLevel = 1; p.column_dimensions[c].hidden = True
p.sheet_properties.outlinePr.summaryRight = True
starts = set(); n0 = 1
for _, n in groups: starts.add(n0); n0 += n
for k in range(1, last + 1):
    p.row_dimensions[k].height = 24 if k == 1 else 34 if k == 2 else 21
    for i in range(1, 35):
        c = p.cell(k, i)
        c.border = Border(bottom=Side(style='thin', color=LINE), left=Side(style='medium', color='FFFFFF' if k == 1 else 'B9C3D6') if i in starts and i > 1 else None)
        if k > 2:
            c.alignment = Alignment(horizontal='left' if i <= 5 else 'center', vertical='center')
            if i == 2: c.font = font(size=10.5, color=MUTED)
p.sheet_view.showGridLines = False
p.freeze_panes = 'C3'
from openpyxl.formatting.rule import CellIsRule
for c in ['L','S','W','AA','AE','AH']:
    rng = f'{c}3:{c}{last}'
    p.conditional_formatting.add(rng, CellIsRule(operator='equal', formula=['"Đạt"'], font=Font(name=F, color='0B6B2C', bold=True), fill=PatternFill(bgColor='E0F5E6')))
    p.conditional_formatting.add(rng, CellIsRule(operator='equal', formula=['"Chưa đạt"'], font=Font(name=F, color='B3282D', bold=True), fill=PatternFill(bgColor='FDE8E7')))
for c in RESULT:
    p.conditional_formatting.add(f'{c}3:{c}{last}', CellIsRule(operator='equal', formula=['"–"'], font=Font(name=F, color=MUTED), fill=PatternFill(bgColor='FFFFFF')))
p.auto_filter.ref = f'A2:AH{last}'

# ---- Tổng hợp
t = wb.create_sheet('Tổng hợp', 0)
title(t, 1, 7, 'Bảng đánh giá DisGret', f'Bốn mục tiêu R1–R4, đo trên bản web · số liệu gom ngày {C["generatedAt"][:10]}')
t.merge_cells('A3:G3'); t['A3'] = SIM_NOTE; t['A3'].fill = warn; t['A3'].font = font(bold=True, color=NAVY, size=10.5)
t['A3'].alignment = Alignment(wrap_text=True, vertical='center', indent=1); t.row_dimensions[3].height = 38
P = "'Từng người'"
for rng, v, lab, fmt in [('A{0}:B{0}', f'=COUNTA({P}!$A$3:$A${last})', 'người tham gia', '0'),
        ('C{0}:D{0}', f'=SUM({P}!$G$3:$G${last})', 'phiên Focus đã lưu', '#,##0'),
        ('E{0}:F{0}', f'=SUM({P}!$H$3:$H${last})/60', 'giờ tập trung', '#,##0'),
        ('G{0}:G{0}', '=COUNTIF(G9:G15,"Đạt")&"/7"', 'tiêu chí đạt', '@')]:
    for r, val, fo in ((5, v, font(bold=True, size=24, color=NAVY)), (6, lab, font(size=10.5, color=MUTED))):
        a = rng.format(r)
        for row in t[a] if ':' in a else []:
            for x in row: x.fill = band
        if a.split(':')[0] != a.split(':')[1]: t.merge_cells(a)
        x = t[a.split(':')[0]]; x.value = val; x.font = fo; x.alignment = CENTER
        if r == 5: x.number_format = fmt
t.row_dimensions[5].height = 42; t.row_dimensions[6].height = 24
for i, x in enumerate(['Mã', 'Tiêu chí', 'Đủ dữ liệu', 'Đạt', 'Kết quả đo', 'Mục tiêu', 'Đánh giá'], 1): t.cell(8, i, x)
header(t[8]); t.row_dimensions[8].height = 28; t['B8'].alignment = MID
crit = [('R1','Chọn quay lại học khi Dizzy hiện','L','R1 mục tiêu (tỉ lệ người đạt)'),
        ('R2.1','Điểm muốn học tăng sau clip (thang 1–5)',None,'R2.1 mức tăng tối thiểu'),
        ('R2.2','Bắt đầu học trong 10 phút quanh giờ hẹn','S','R2.2 mục tiêu'),
        ('R3.1','Rời tab, quay lại trong 5 phút','W','R3.1 mục tiêu'),
        ('R3.2','Nghỉ xong quay lại đúng hẹn','AA','R3.2 mục tiêu'),
        ('R4.1','Chạy hết giờ ở ≥ 60% số phiên','AE','R4.1 mục tiêu'),
        ('R4.2','Tuần gần nhất bằng hoặc hơn tuần đầu','AH','R4.2 mục tiêu')]
for i,(code,name,c,tg) in enumerate(crit,9):
    t[f'A{i}'] = code; t[f'B{i}'] = name; t[f'F{i}'] = f'={ref[tg]}'
    if c:
        rng = f'{P}!${c}$3:${c}${last}'
        t[f'C{i}'] = f'=COUNTIF({rng},"Đạt")+COUNTIF({rng},"Chưa đạt")'
        t[f'D{i}'] = f'=COUNTIF({rng},"Đạt")'
        t[f'E{i}'] = f'=IF(C{i}=0,"",D{i}/C{i})'; t[f'E{i}'].number_format = '0%'; t[f'F{i}'].number_format = '"≥ "0%'
    else:
        t[f'C{i}'] = f'=COUNTIF({P}!$M$3:$M${last},">0")'; t[f'D{i}'] = '–'
        t[f'E{i}'] = '=E20-E19'; t[f'E{i}'].number_format = '+0.00'; t[f'F{i}'].number_format = '"≥ +"0.0'
    t[f'G{i}'] = f'=IF(C{i}=0,"Chưa đủ dữ liệu",IF(E{i}>=F{i},"Đạt","Chưa đạt"))'
    t.row_dimensions[i].height = 27
    for x in t[i][:7]:
        x.font = font(bold=x.column in (1, 5)); x.border = thin; x.alignment = MID if x.column == 2 else CENTER
t['A17'] = 'Điểm muốn học trước và sau clip (R2.1)'; t['A17'].font = font(bold=True, size=13, color=NAVY); t.row_dimensions[17].height = 26
for i,(lab,c) in enumerate([('Trước clip','N'),('Sau clip','O')],19):
    t[f'B{i}'] = lab; t[f'E{i}'] = f'=AVERAGEIF({P}!$M$3:$M${last},">0",{P}!${c}$3:${c}${last})'; t[f'E{i}'].number_format = '0.00'
    t.row_dimensions[i].height = 22
    for x in t[i][:7]: x.border = thin; x.alignment = MID if x.column == 2 else CENTER; x.font = font(bold=x.column == 5)
t['E18'] = 'Trung bình'; t['E18'].font = font(size=10.5, color=MUTED); t['E18'].alignment = CENTER
t.conditional_formatting.add('G9:G15', CellIsRule(operator='equal', formula=['"Đạt"'], font=Font(name=F, color='0B6B2C', bold=True), fill=PatternFill(bgColor='E0F5E6')))
t.conditional_formatting.add('G9:G15', CellIsRule(operator='equal', formula=['"Chưa đạt"'], font=Font(name=F, color='B3282D', bold=True), fill=PatternFill(bgColor='FDE8E7')))
for c, w in zip('ABCDEFG', [9, 44, 13, 11, 15, 13, 18]): t.column_dimensions[c].width = w

# ---- Phân bố
d = wb.create_sheet('Phân bố')
title(d, 1, 3, 'Phân bố', 'Đếm theo từng lần trả lời, từng lần rời tab')
def block(top, name, heads, rows, total=False):
    d.cell(top, 1, name).font = font(bold=True, size=12, color=NAVY); d.row_dimensions[top].height = 26
    d.cell(top, 1).alignment = MID
    for i, x in enumerate(heads, 1): d.cell(top + 1, i, x)
    header(d[top + 1]); d.row_dimensions[top + 1].height = 24
    for j, r in enumerate(rows, top + 2):
        d.row_dimensions[j].height = 21
        for i, x in enumerate(r, 1):
            c = d.cell(j, i, x); c.border = thin; c.alignment = CENTER; c.font = font(bold=total and j == top + 1 + len(rows))
ch = R['choices']
share = lambda j, a, b: f'=B{j}/SUM($B${a}:$B${b})'
block(4, 'R2.1 · Số câu trả lời theo mức', ['Mức', 'Trước clip', 'Sau clip'],
      [[f'Mức {i + 1}', R['r21']['beforeHistogram'][i], R['r21']['afterHistogram'][i]] for i in range(5)] + [['Tổng', '=SUM(B6:B10)', '=SUM(C6:C10)']], True)
block(13, 'R1 · Khi Dizzy hiện, chọn gì', ['Lựa chọn', 'Số lần', 'Tỉ lệ'],
      [[l, ch[k], share(j, 15, 17)] for j, (l, k) in enumerate([('Quay lại học', 'study'), ('Xem 1 clip', 'reel'), ('Không chọn', 'none')], 15)])
block(19, 'R3.1 · Rời tab bao lâu thì quay lại', ['Thời gian vắng', 'Số lần', 'Tỉ lệ'],
      [[l, v, share(j, 21, 24)] for j, (l, v) in enumerate(zip(['Dưới 1 phút', '1–5 phút', '5–15 phút', 'Trên 15 phút'], R['returnBuckets']), 21)])
for j in [*range(15, 18), *range(21, 25)]: d[f'C{j}'].number_format = '0%'
for c, w in zip('ABC', [38, 14, 14]): d.column_dimensions[c].width = w

# Bars drawn as text in cells: native charts come out empty in Numbers.
BAR = 24
def bar_cell(ws, at, source, lo, hi, color):
    ws[at] = f'=REPT("█",ROUND({source}/MAX({lo}:{hi})*{BAR},0))'
    ws[at].font = Font(name=F, size=10, color=color); ws[at].alignment = MID; ws[at].border = thin
for top, last_row, heads in [(5, 10, ['Trước clip', 'Sau clip']), (14, 17, ['Biểu đồ', '']), (20, 24, ['Biểu đồ', ''])]:
    for c, x in zip('DE', heads): d[f'{c}{top}'] = x
    header([d[f'D{top}'], d[f'E{top}']])
    for j in range(top + 1, last_row + 1):
        lo, hi = ('$B$6', '$C$10') if top == 5 else (f'$B${top + 1}', f'$B${last_row}')
        bar_cell(d, f'D{j}', f'B{j}', lo, hi, '257DE0')
        if top == 5: bar_cell(d, f'E{j}', f'C{j}', lo, hi, 'F47230')
        else: d[f'E{j}'].border = thin
for r in (1, 2):
    for c in 'DE': d[f'{c}{r}'].fill = head_fill
d.column_dimensions['A'].width = 24
for c in 'DE': d.column_dimensions[c].width = 38

wb._sheets = [wb[n] for n in ['Tổng hợp', 'Từng người', 'Phân bố', 'Quy tắc', 'Ghi chú']]
wb.active = 0
for ws, col in zip(wb, ['F4C34F', NAVY, '257DE0', '5C6784', '5C6784']):
    ws.sheet_properties.tabColor = col; ws.sheet_view.tabSelected = ws.title == 'Tổng hợp'
    ws.page_setup.orientation = 'landscape'; ws.page_setup.fitToWidth = 1; ws.page_setup.fitToHeight = 0
    ws.sheet_properties.pageSetUpPr = PageSetupProperties(fitToPage=True)
wb.calculation.fullCalcOnLoad = True
wb.save(out)


# Adds cached results to every formula cell, so viewers that do not calculate still show numbers.
import sys, re, zipfile, shutil
from xml.sax.saxutils import escape

path = out
p, t, d, q = wb['Từng người'], wb['Tổng hợp'], wb['Phân bố'], wb['Quy tắc']
rule = {q.cell(r,1).value: q.cell(r,2).value for r in range(5, q.max_row+1)}
vals = {}  # (sheet title, coord) -> value
last = p.max_row
pv = lambda c, r: p[f'{c}{r}'].value
def ver(n, rate, need, minn):
    if n < rule[minn]: return '–'
    return 'Đạt' if rate >= rule[need] else 'Chưa đạt'
specs = [('K','I','J','L','R1 tỉ lệ chọn học cần đạt','R1 số màn tối thiểu'),
 ('R','P','Q','S','R2.2 tỉ lệ giờ hẹn cần đáp ứng','R2.2 số giờ hẹn tối thiểu'),
 ('V','T','U','W','R3.1 tỉ lệ quay lại ≤ 5 phút cần đạt','R3.1 số lần rời tab tối thiểu'),
 ('Z','X','Y','AA','R3.2 tỉ lệ nghỉ đúng hẹn cần đạt','R3.2 số lần nghỉ tối thiểu'),
 ('AD','AB','AC','AE','R4.1 tỉ lệ phiên hoàn thành cần đạt','R4.1 số phiên tối thiểu')]
col = {}
for r in range(3, last+1):
    for rc, nc, pc, vc, need, minn in specs:
        n, k = pv(nc, r), pv(pc, r)
        rate = '' if n == 0 else k / n
        vals[('Từng người', f'{rc}{r}')] = rate
        v = ver(n, rate if rate != '' else 0, need, minn)
        vals[('Từng người', f'{vc}{r}')] = v
        col.setdefault(vc, []).append(v)
    v = '–' if pv('F', r) < rule['R4.2 số ngày tối thiểu'] else ('Đạt' if pv('AG', r) >= pv('AF', r) and pv('AG', r) > 0 else 'Chưa đạt')
    vals[('Từng người', f'AH{r}')] = v
    col.setdefault('AH', []).append(v)

targets = ['R1 mục tiêu (tỉ lệ người đạt)','R2.2 mục tiêu','R3.1 mục tiêu','R3.2 mục tiêu','R4.1 mục tiêu','R4.2 mục tiêu']
results = {}
for i, col_, tg in zip([9, 11, 12, 13, 14, 15], ['L','S','W','AA','AE','AH'], targets):
    passed = col[col_].count('Đạt'); elig = passed + col[col_].count('Chưa đạt')
    share = '' if elig == 0 else passed / elig
    results[i] = 'Chưa đủ dữ liệu' if elig == 0 else ('Đạt' if share >= rule[tg] else 'Chưa đạt')
    for k, v in zip('CDEFG', [elig, passed, share, rule[tg], results[i]]): vals[('Tổng hợp', f'{k}{i}')] = v
rows = [r for r in range(3, last+1) if pv('M', r) > 0]
b, a = (sum(pv(x, r) for r in rows) / len(rows) for x in 'NO')
need = rule['R2.1 mức tăng tối thiểu']
results[10] = 'Đạt' if a - b >= need else 'Chưa đạt'
for k, v in {'C10': len(rows), 'E10': a - b, 'F10': need, 'G10': results[10], 'E19': b, 'E20': a, 'A5': last - 2,
        'C5': sum(pv('G', r) for r in range(3, last+1)), 'E5': sum(pv('H', r) for r in range(3, last+1)) / 60,
        'G5': f'{list(results.values()).count("Đạt")}/7'}.items(): vals[('Tổng hợp', k)] = v
for x in 'BC': vals[('Phân bố', f'{x}11')] = sum(d[f'{x}{r}'].value for r in range(6, 11))
for lo, hi in ((15, 17), (21, 24)):
    tot = sum(d[f'B{r}'].value for r in range(lo, hi + 1))
    for r in range(lo, hi + 1): vals[('Phân bố', f'C{r}')] = d[f'B{r}'].value / tot

for (lo, hi, col_, src) in [(6, 10, 'D', 'B'), (6, 10, 'E', 'C'), (15, 17, 'D', 'B'), (21, 24, 'D', 'B')]:
    top_ = max(d[f'{x}{r}'].value for r in range(lo, hi + 1) for x in ('BC' if lo == 6 else 'B'))
    for r in range(lo, hi + 1): vals[('Phân bố', f'{col_}{r}')] = '█' * int(d[f'{src}{r}'].value / top_ * BAR + .5)

# Colour the verdicts now as well: some viewers ignore conditional formatting. The rules above
# still repaint them in Excel when a threshold changes.
for (sheet, at), v in vals.items():
    if v in ('Đạt', 'Chưa đạt'):
        x = wb[sheet][at]
        x.font = font(bold=True, size=10.5, color='0B6B2C' if v == 'Đạt' else 'B3282D')
        x.fill = solid('E0F5E6' if v == 'Đạt' else 'FDE8E7')
wb.save(path)

# Every formula cell must have a value.
missing = [(ws.title, c.coordinate) for ws in wb for row in ws.iter_rows() for c in row
           if isinstance(c.value, str) and c.value.startswith('=') and (ws.title, c.coordinate) not in vals]
assert not missing, missing

# Sheet XML files by title.
z = zipfile.ZipFile(path)
wbxml = z.read('xl/workbook.xml').decode()
rels = z.read('xl/_rels/workbook.xml.rels').decode()
rid_target = dict(re.findall(r'Id="(rId\d+)"[^>]*Target="/?(?:xl/)?([^"]+)"', rels))
rid_target.update({a: b for b, a in re.findall(r'Target="/?(?:xl/)?([^"]+)"[^>]*Id="(rId\d+)"', rels)})
sheets = {name: 'xl/' + rid_target[rid] for name, rid in re.findall(r'<sheet[^>]*name="([^"]+)"[^>]*r:id="(rId\d+)"', wbxml)}
files = {n: z.read(n) for n in z.namelist()}
z.close()
count = 0
for title, part in sheets.items():
    xml = files[part].decode()
    def fill(m):
        global count
        attrs, formula = m.group(1), m.group(2)
        coord = re.search(r'r="([A-Z]+\d+)"', attrs).group(1)
        v = vals[(title, coord)]
        attrs = re.sub(r'\st="[^"]*"', '', attrs)
        count += 1
        if isinstance(v, str):
            return f'<c{attrs} t="str"><f>{formula}</f><v>{escape(v)}</v></c>'
        return f'<c{attrs}><f>{formula}</f><v>{repr(float(v)) if isinstance(v, float) else v}</v></c>'
    xml = re.sub(r'<c([^>]*)><f>(.*?)</f>(?:<v>.*?</v>|<v\s*/>)?</c>', fill, xml)
    files[part] = xml.encode()
tmp = path + '.tmp'
with zipfile.ZipFile(tmp, 'w', zipfile.ZIP_DEFLATED) as out:
    for n, data in files.items(): out.writestr(n, data)
shutil.move(tmp, path)
print('cached', count, 'formula cells;', results)
