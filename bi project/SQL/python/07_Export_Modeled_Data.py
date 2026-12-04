from datetime import date, datetime, timezone
from decimal import Decimal
import os
import pandas as pd
from openpyxl import Workbook
from openpyxl.styles import Alignment, Font, PatternFill
from openpyxl.worksheet.table import Table, TableStyleInfo
from openpyxl.utils import get_column_letter
from Check_Parity import ROOT, REFERENCE, model, connect, read_sql, read_excel, compare

OUTPUT = ROOT / 'outputs' / 'sql_modeled_dataset.xlsx'
REPORT = ROOT / 'outputs' / 'sql_modeled_validation.txt'


def excel_value(value):
    if pd.isna(value):
        return None
    if isinstance(value, Decimal):
        return float(value)
    if hasattr(value, 'item'):
        return value.item()
    return value


def add_table(workbook, name, headers, rows):
    ws = workbook.create_sheet(name)
    ws.append(list(headers))
    for row in rows:
        ws.append([excel_value(value) for value in row])
    ws.freeze_panes = 'A2'
    ws.sheet_view.showGridLines = False
    ws.sheet_properties.tabColor = '245787'
    ws.row_dimensions[1].height = 30
    for col, header in enumerate(headers, 1):
        cell = ws.cell(1, col)
        cell.font = Font(name='Calibri', bold=True, color='FFFFFF')
        cell.fill = PatternFill('solid', fgColor='17365D')
        cell.alignment = Alignment(vertical='center', wrap_text=True)
        max_length = max([len(str(header))] + [len(str(ws.cell(r, col).value or '')) for r in range(2, ws.max_row + 1)])
        width = min(58, max(14, len(str(header)) + 5, max_length + 3))
        ws.column_dimensions[get_column_letter(col)].width = width
        for r in range(2, ws.max_row + 1):
            cell = ws.cell(r, col)
            cell.alignment = Alignment(vertical='center', wrap_text=header in ('Warning', 'Source', 'Relationships / Inputs', 'Definition'))
            if isinstance(cell.value, (date, datetime)):
                cell.number_format = 'yyyy-mm-dd'
            elif isinstance(cell.value, float):
                cell.number_format = '0.00'
    if ws.max_row > 1:
        table = Table(displayName='tbl_' + name, ref=ws.dimensions)
        table.tableStyleInfo = TableStyleInfo(name='TableStyleMedium2', showFirstColumn=False, showLastColumn=False, showRowStripes=True, showColumnStripes=False)
        ws.add_table(table)
    return ws


def write_workbook(frames, output):
    # All data sheets are built from the SQL query results, never the reference.
    wb = Workbook()
    wb.remove(wb.active)
    for name, frame in frames.items():
        add_table(wb, name, frame.columns, frame.itertuples(index=False, name=None))
    temp = output.with_name(output.stem + '.tmp.xlsx')
    wb.save(temp)
    temp.replace(output)


def main():
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    lines = [f'Run UTC: {datetime.now(timezone.utc).isoformat()}',
             f'Server: {os.environ.get("BI_SQL_SERVER", "localhost")}',
             'Database: US_Housing_DW', f'Output: {OUTPUT.name}',
             f'Reference: {REFERENCE.name}', '']
    success = False
    try:
        frames = {}
        with connect() as db:
            for name, (obj, keys) in model.items():
                frames[name] = read_sql(db, obj, keys)
                print(f'EXPORTED {obj}: {len(frames[name]):,} rows')
        write_workbook(frames, OUTPUT)
        print(f'Workbook saved: {OUTPUT}')
        # Compare the actual saved file, not just the in-memory SQL result.
        failures = 0
        for name, (_, keys) in model.items():
            try:
                got = read_excel(OUTPUT, name)
                expected = read_excel(REFERENCE, name)
                compare(got, expected, keys, name)
                result = f'PASS {name}: {len(got):,} rows | all columns, keys and values match'
            except Exception as exc:
                failures += 1
                result = f'FAIL {name}: {exc}'
            print(result)
            lines.append(result)
        success = failures == 0
        lines.append(f'\nOVERALL: {"PASS" if success else "FAIL"} ({len(model)-failures}/{len(model)} data sheets matched)')
    except Exception as exc:
        lines.append(f'\nOVERALL: ERROR — {exc}')
        lines.append('An existing workbook may belong to an earlier run; check the timestamp and rerun.')
        print(f'ERROR: {exc}')
    finally:
        REPORT.write_text('\n'.join(lines) + '\n', encoding='utf-8')
        print(f'Validation report saved: {REPORT}')
    return 0 if success else 1


if __name__ == '__main__':
    raise SystemExit(main())
