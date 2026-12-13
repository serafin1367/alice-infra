#!/usr/bin/env python3
"""Create a NEW, synthetic BOOK acceptance directory; never overwrite existing files."""
import argparse
import hashlib
import io
import json
from pathlib import Path
import zipfile
import struct
import zlib


def pdf():
    objects = [b'<< /Type /Catalog /Pages 2 0 R /Lang (pl) >>',
               b'<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
               b'<< /Type /Page /Parent 2 0 R /MediaBox [0 0 300 400] >>',
               b'<< /Title (Alice fixture) /Author (Test Author) /ISBN (9780132350884) /PublicationYear (2020) >>']
    data = bytearray(b'%PDF-1.4\n')
    offsets = [0]
    for i, obj in enumerate(objects, 1):
        offsets.append(len(data))
        data.extend(f'{i} 0 obj\n'.encode() + obj + b'\nendobj\n')
    xref = len(data)
    data.extend(b'xref\n0 5\n0000000000 65535 f \n')
    for offset in offsets[1:]:
        data.extend(f'{offset:010d} 00000 n \n'.encode())
    data.extend(f'trailer\n<< /Size 5 /Root 1 0 R /Info 4 0 R >>\nstartxref\n{xref}\n%%EOF\n'.encode())
    return bytes(data)


def archive(entries):
    result = io.BytesIO()
    with zipfile.ZipFile(result, 'w') as z:
        for name, data in entries:
            z.writestr(zipfile.ZipInfo(name, (2020, 1, 1, 0, 0, 0)), data)
    return result.getvalue()


def png():
    def chunk(tag, data):
        return struct.pack('>I', len(data)) + tag + data + struct.pack('>I', zlib.crc32(tag + data))
    return (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', 1, 1, 8, 2, 0, 0, 0))
            + chunk(b'IDAT', zlib.compress(b'\x00\x40\x80\xc0')) + chunk(b'IEND', b''))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('directory', type=Path, help='New directory; its parent must exist')
    root = parser.parse_args().directory.absolute()
    root.mkdir(exist_ok=False)
    container = b'<container xmlns="urn:oasis:names:tc:opendocument:xmlns:container"><rootfiles><rootfile full-path="OPS/book.opf" media-type="application/oebps-package+xml"/></rootfiles></container>'
    opf = b'<package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="id" xmlns:dc="http://purl.org/dc/elements/1.1/"><metadata><dc:identifier id="id">urn:isbn:9780132350884</dc:identifier><dc:title>Alice fixture</dc:title><dc:creator>Test Author</dc:creator><dc:language>pl</dc:language><meta property="dcterms:modified">2020-01-01T00:00:00Z</meta></metadata><manifest><item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" properties="nav"/><item id="body" href="body.xhtml" media-type="application/xhtml+xml"/></manifest><spine><itemref idref="body"/></spine></package>'
    nav = b'<html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops"><head><title>Contents</title></head><body><nav epub:type="toc"><ol><li><a href="body.xhtml">Fixture</a></li></ol></nav></body></html>'
    body = b'<html xmlns="http://www.w3.org/1999/xhtml"><head><title>Fixture</title></head><body><p>Synthetic text.</p></body></html>'
    entries = [
        ('Informatyka/Żółć..tom.pdf', pdf(), 'PRIMARY'),
        ('Informatyka/Alice.epub', archive([('mimetype', b'application/epub+zip'), ('META-INF/container.xml', container), ('OPS/book.opf', opf), ('OPS/nav.xhtml', nav), ('OPS/body.xhtml', body)]), 'PRIMARY'),
        ('Informatyka/Tekst.txt', 'Przykładowy tekst.\n'.encode(), 'PRIMARY'),
        ('Informatyka/book.json', json.dumps({'schemaVersion': 1, 'title': 'Alice fixture', 'authors': ['Test Author'], 'isbn': '9780132350884'}, ensure_ascii=False).encode(), 'DESCRIPTION'),
        ('Informatyka/okładka.png', png(), 'COVER'),
        ('Informatyka/Materiały.zip', archive([('example.txt', b'Fixture')]), 'ARCHIVE'),
        ('Informatyka/Zapisana strona.html', b'<p>Fixture</p>', 'ATTACHMENT'),
        ('Uszkodzony.pdf', b'not a PDF', 'PRIMARY'),
        ('ignore.exe', b'not an executable', None),
        ('.hidden/Hidden.pdf', pdf(), None),
    ]
    expected = []
    for relative, data, role in entries:
        path = root / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        with path.open('xb') as f:
            f.write(data)
        if role:
            expected.append({'relativePath': relative, 'sha256': hashlib.sha256(data).hexdigest(), 'size': len(data), 'roleHint': role})
    print(json.dumps({'root': str(root), 'expectedCount': len(expected), 'files': sorted(expected, key=lambda x: x['relativePath'])}, ensure_ascii=False, indent=2))


if __name__ == '__main__':
    main()
