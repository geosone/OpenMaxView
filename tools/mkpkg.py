#!/usr/bin/env python3
"""Open MaxView installation package for the forked installer (installer/):

    mkpkg.py OUTDIR PACKAGE_DIR INSTALLER_DIR [HELP_FILE]

PACKAGE_DIR is build/OpenMaxView (make package), INSTALLER_DIR holds the
SETUP.EXE of `make installer`.  OUTDIR gets SETUP.EXE, SETUP.HLP, SETUP.CFG,
LICENSE.TXT and the archive MAXVIEW.1 (all the files of PACKAGE_DIR, product
id 1; in extents for 1.44 MB disks when it does not fit one).  The archive
writer is tools/qpack.py (from Open 386MAX).
"""
import os
import shutil
import sys

out, pkg, inst = sys.argv[1:4]
helpfile = sys.argv[4] if len(sys.argv) > 4 else os.path.join(inst, 'SETUP.HLP')
here = os.path.dirname(os.path.abspath(__file__))
sys.argv = ['qpack']
src = open(os.path.join(here, 'qpack.py')).read().replace('\nmain()\n', '\n')
qp = {}
exec(src, qp)

os.makedirs(out, exist_ok=True)
for f in os.listdir(out):
    os.remove(os.path.join(out, f))

# the archive:  everything of the package except the old SETUP.EXE
items = []
for name in sorted(os.listdir(pkg)):
    if name.upper() in ('SETUP.EXE',):
        continue
    items.append((os.path.join(pkg, name), 1))

files = {'SETUP.EXE': os.path.join(inst, 'SETUP.EXE'),
         'SETUP.HLP': helpfile,
         'SETUP.CFG': os.path.join(here, '..', 'installer', 'SETUP.CFG'),
         'LICENSE.TXT': os.path.join(pkg, 'LICENSE.TXT')}
for name, path in files.items():
    shutil.copy2(path, os.path.join(out, name))

FLOPPY = 2847 * 512                      # 1.44 MB, FAT12 clusters of 512
clus = lambda n: (n + 511) // 512 * 512
first = FLOPPY - sum(clus(os.path.getsize(os.path.join(out, n))) for n in files) - 4096
qp['write_archive'](os.path.join(out, 'MAXVIEW'), items, [first, FLOPPY - 4096])
print('%s: %s' % (out, ' '.join(sorted(os.listdir(out)))))
