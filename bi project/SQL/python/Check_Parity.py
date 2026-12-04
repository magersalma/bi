from pathlib import Path
import argparse
import os
import pandas as pd
from pandas.testing import assert_frame_equal

ROOT = Path(__file__).resolve().parent.parent
INPUT = ROOT / 'data' / 'Unmodeled_Dataset_2002_2016(1).xlsx'
REFERENCE = ROOT / 'reference' / 'Modeled_Dataset_2002_2016(1).xlsx'

stage = {
    'stg_HPI_PO_State': ('stg.HPI_PO_State', 'state yr qtr'),
    'stg_Mortgage_Performance': ('stg.Mortgage_Performance', 'GEOID MARKET SERIESID PERIOD'),
    'stg_Mortgage_Rates': ('stg.Mortgage_Rates', 'observation_date'),
}
model = {name: ('dbo.' + name, keys) for name, keys in [
    ('DimState', 'StateCode'), ('DimQuarter', 'PERIOD'),
    ('HPI_State', 'state PERIOD'), ('Mortgage_Risk', 'State PERIOD'),
    ('Rates_Weekly', 'observation_date'), ('Rates_Quarterly', 'PERIOD'),
    ('ML_State_Quarter', 'State PERIOD'),
]}


def connect():
    import pyodbc
    server = os.environ.get('BI_SQL_SERVER', 'localhost')
    return pyodbc.connect(
        f'DRIVER={{ODBC Driver 18 for SQL Server}};SERVER={server};'
        'DATABASE=US_Housing_DW;Trusted_Connection=yes;'
        'Encrypt=yes;TrustServerCertificate=yes;'
    )


def read_excel(path, sheet):
    return pd.read_excel(path, sheet_name=sheet, keep_default_na=False, na_values=[''])


def read_sql(db, obj, keys):
    order = ', '.join(f'[{key}]' for key in keys.split())
    cur = db.cursor().execute(f'SELECT * FROM {obj} ORDER BY {order}')
    headers = [d[0] for d in cur.description]
    return pd.DataFrame.from_records(map(tuple, cur.fetchall()), columns=headers)


def compare(got, expected, key_string, sheet):
    keys = key_string.split()
    if got.columns.tolist() != expected.columns.tolist():
        raise AssertionError(f'{sheet}: column names or order differ')
    got, expected = got.copy(), expected.copy()
    for frame in (got, expected):
        for col in frame.columns:
            if col in ('observation_date', 'QuarterStart', 'QuarterEnd'):
                frame[col] = pd.to_datetime(frame[col], errors='raise')
            elif pd.api.types.is_numeric_dtype(expected[col]):
                frame[col] = pd.to_numeric(frame[col], errors='raise')
        if frame[keys].isna().any().any() or frame.duplicated(keys).any():
            raise AssertionError(f'{sheet}: null or duplicate key')
    left = got.sort_values(keys).reset_index(drop=True)
    right = expected.sort_values(keys).reset_index(drop=True)
    if not left.isna().equals(right.isna()):
        raise AssertionError(f'{sheet}: row count or NULL positions differ')
    assert_frame_equal(left, right, check_dtype=False, check_exact=True, obj=sheet)


def main():
    parser = argparse.ArgumentParser(description='Validate SQL Server data against Excel.')
    parser.add_argument('layer', choices=['staging', 'model'], nargs='?', default='staging')
    layer = parser.parse_args().layer
    file, objects = (INPUT, stage) if layer == 'staging' else (REFERENCE, model)
    with connect() as db:
        for sheet, (obj, keys) in objects.items():
            got = read_sql(db, obj, keys)
            compare(got, read_excel(file, sheet), keys, sheet)
            print(f'PASS {sheet}: {len(got)} rows')


if __name__ == '__main__':
    main()
