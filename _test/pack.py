# encoding: UTF-8
# Paket .rbz (zip) untuk Chiisa Check Valve.
import os
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.dirname(HERE)
DST = os.path.join(os.path.dirname(SRC), 'chiisa_checkvalve_v0.2.0.rbz')

FILES = ['chiisa_checkvalve.rb',
         'chiisa_checkvalve/main.rb', 'chiisa_checkvalve/data.rb',
         'chiisa_checkvalve/plate_data.rb', 'chiisa_checkvalve/geom.rb',
         'chiisa_checkvalve/builder.rb', 'chiisa_checkvalve/dialog.rb',
         'chiisa_checkvalve/icons/checkvalve24.png',
         'chiisa_checkvalve/icons/checkvalve32.png',
         'chiisa_checkvalve/README.txt']

with zipfile.ZipFile(DST, 'w', zipfile.ZIP_DEFLATED) as z:
    for rel in FILES:
        z.write(os.path.join(SRC, rel.replace('/', os.sep)), rel)

print(DST, round(os.path.getsize(DST) / 1024.0, 1), 'KB')
with zipfile.ZipFile(DST) as z:
    for n in z.namelist():
        print('  ', n, z.getinfo(n).file_size)
