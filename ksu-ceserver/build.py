#!/usr/bin/env python3
"""Package the ARM64 module from an official CEServer 7.7 archive."""
import argparse, hashlib, pathlib, zipfile
ROOT = pathlib.Path(__file__).resolve().parent
ARCHIVE_SHA256 = '589a1c1bb44e6db6465a750d01a4ef1ec748bee5ca6e06e422c11d9a2ebf62fb'
MAPPING = {'ceserver_arm64':'ceserver','libceserver-extension_arm64.so':'libceserver-extension.so','libMonoDataCollector-aarch64.so':'libMonoDataCollector.so'}
FILES = ['SHA256SUMS','USAGE.txt','action.sh','control.sh','customize.sh','module.prop','uninstall.sh']
p = argparse.ArgumentParser(description=__doc__)
p.add_argument('archive', type=pathlib.Path)
p.add_argument('-o','--output',type=pathlib.Path,default=ROOT/'CEServer-KernelSU-7.7.2-arm64.zip')
a = p.parse_args()
if hashlib.sha256(a.archive.read_bytes()).hexdigest() != ARCHIVE_SHA256: p.error('Unexpected official archive checksum')
expected = dict((line.split()[1],line.split()[0]) for line in (ROOT/'SHA256SUMS').read_text().splitlines())
with zipfile.ZipFile(a.archive) as source, zipfile.ZipFile(a.output,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as out:
    for name in FILES: out.write(ROOT/name,name)
    for original, filename in MAPPING.items():
        data=source.read(original); dest='payload/'+filename
        if hashlib.sha256(data).hexdigest()!=expected[dest]: raise ValueError(f'Unexpected payload: {dest}')
        out.writestr(dest,data)
print(a.output, hashlib.sha256(a.output.read_bytes()).hexdigest())
