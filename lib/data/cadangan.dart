import 'dart:convert';
import 'dart:math';

import 'package:archive/archive.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

const _tanda = 'SOBATSETAPAK1';

Uint8List acak(int n) {
  final r = Random.secure();
  return Uint8List.fromList(List.generate(n, (_) => r.nextInt(256)));
}

Future<SecretKey> _kunci(String sandi, List<int> garam, {int putaran = 150000}) => Pbkdf2(
  macAlgorithm: Hmac.sha256(),
  iterations: putaran,
  bits: 256,
).deriveKeyFromPassword(password: sandi, nonce: garam);

/// Isi berkas: tanda, 16 byte garam, lalu hasil AES-GCM (nonce, isi, mac).
/// Dijalankan di isolate lain karena menurunkan kuncinya sengaja dibuat berat.
Future<Uint8List> kunciCadangan(Map<String, Object?> data, String sandi) =>
    compute(_kunciCadangan, (jsonEncode(data), sandi));

Future<Uint8List> _kunciCadangan((String, String) x) async {
  final garam = acak(16);
  final kotak = await AesGcm.with256bits().encrypt(
    GZipEncoder().encodeBytes(utf8.encode(x.$1)),
    secretKey: await _kunci(x.$2, garam),
  );
  return Uint8List.fromList([...ascii.encode(_tanda), ...garam, ...kotak.concatenation()]);
}

class SandiSalah implements Exception {}

/// Melempar [FormatException] kalau bukan berkas cadangan, [SandiSalah] kalau sandinya beda.
Future<Map<String, Object?>> bukaCadangan(Uint8List berkas, String sandi) async {
  final n = _tanda.length;
  if (berkas.length < n + 44 || String.fromCharCodes(berkas.sublist(0, n)) != _tanda) {
    throw const FormatException('Bukan berkas cadangan');
  }
  final s = await compute(_buka, (berkas, sandi));
  if (s == null) throw SandiSalah();
  return (jsonDecode(s) as Map).cast<String, Object?>();
}

Future<String?> _buka((Uint8List, String) x) async {
  final n = _tanda.length;
  final garam = x.$1.sublist(n, n + 16);
  try {
    final isi = await AesGcm.with256bits().decrypt(
      SecretBox.fromConcatenation(x.$1.sublist(n + 16), nonceLength: 12, macLength: 16),
      secretKey: await _kunci(x.$2, garam),
    );
    return utf8.decode(GZipDecoder().decodeBytes(isi));
  } on SecretBoxAuthenticationError {
    return null;
  }
}

/// PIN disimpan sebagai `garam:hasil`, bukan angkanya.
Future<String> hasilPin(String pin, [String? garam]) async {
  final g = garam ?? base64Encode(acak(16));
  final k = await compute(_pin, (pin, g));
  return '$g:$k';
}

Future<String> _pin((String, String) x) async =>
    base64Encode(await (await _kunci(x.$1, base64Decode(x.$2), putaran: 20000)).extractBytes());

Future<bool> pinCocok(String pin, String tersimpan) async =>
    await hasilPin(pin, tersimpan.split(':').first) == tersimpan;

/// Satu lembar Excel. Angka ditulis sebagai angka supaya bisa langsung dijumlah.
Uint8List buatXlsx(List<List<Object>> baris) {
  String esc(String s) =>
      const HtmlEscape(HtmlEscapeMode.element)
          .convert(s.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), ''));
  final b = StringBuffer();
  for (final r in baris) {
    b.write('<row>');
    for (final s in r) {
      b.write(
        s is num
            ? '<c><v>$s</v></c>'
            : '<c t="inlineStr"><is><t xml:space="preserve">${esc('$s')}</t></is></c>',
      );
    }
    b.write('</row>');
  }
  const x = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
  const ns = 'http://schemas.openxmlformats.org';
  final isi = {
    '[Content_Types].xml':
        '$x<Types xmlns="$ns/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/></Types>',
    '_rels/.rels':
        '$x<Relationships xmlns="$ns/package/2006/relationships"><Relationship Id="rId1" '
        'Type="$ns/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>',
    'xl/workbook.xml':
        '$x<workbook xmlns="$ns/spreadsheetml/2006/main" xmlns:r="$ns/officeDocument/2006/relationships">'
        '<sheets><sheet name="Transaksi" sheetId="1" r:id="rId1"/></sheets></workbook>',
    'xl/_rels/workbook.xml.rels':
        '$x<Relationships xmlns="$ns/package/2006/relationships"><Relationship Id="rId1" '
        'Type="$ns/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/></Relationships>',
    'xl/worksheets/sheet1.xml':
        '$x<worksheet xmlns="$ns/spreadsheetml/2006/main"><sheetData>$b</sheetData></worksheet>',
  };
  final a = Archive();
  for (final e in isi.entries) {
    a.addFile(ArchiveFile.bytes(e.key, utf8.encode(e.value)));
  }
  return ZipEncoder().encodeBytes(a);
}
