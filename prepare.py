# I only use Python to convert the Excel sheet to a tab separated file.
from openpyxl import load_workbook
from pathlib import Path
from zipfile import ZipFile
from urllib.request import urlretrieve

folder = Path('data')
folder.mkdir(exist_ok=True)
file = folder / 'Online Retail.xlsx'
if not file.exists():
    urlretrieve('https://archive.ics.uci.edu/static/public/352/online+retail.zip',folder/'retail.zip')
    with ZipFile(folder/'retail.zip') as z:
        z.extract('Online Retail.xlsx',folder)

book = load_workbook(file,read_only=True,data_only=True)
rows = book.active.values
with open(folder/'sales.tsv','w',encoding='utf8',newline='') as f:
    for row in rows:
        values = ['' if x is None else str(x) for x in row]
        values = [x.replace('\t',' ').replace('\n',' ').replace('\r',' ') for x in values]
        f.write('\t'.join(values)+'\n')
book.close()
