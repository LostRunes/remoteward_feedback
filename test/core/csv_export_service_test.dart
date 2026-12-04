import 'package:csv/csv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remoteward_feedback/core/services/csv_export_service.dart';
import 'package:remoteward_feedback/data/models/device_owner.dart';
import 'package:remoteward_feedback/data/models/feedback_models.dart';

void main() {
  final service = CsvExportService();
  const owner = DeviceOwner(
    uid: 'u1',
    email: 'owner@gmail.com',
    displayName: 'Yogisha',
  );

  FeedbackEntry entry({
    String title = 'Crash on save',
    String description = 'Tapped save, "boom", it closed.',
    String name = 'Priya Shetty',
  }) => FeedbackEntry(
    id: 1,
    ownerUid: 'u1',
    userName: name,
    userEmail: 'priya@example.com',
    userPhone: '9876543210',
    tags: const ['Crash'],
    title: title,
    description: description,
    device: const DeviceDetails(
      model: 'Vivo Y28s',
      osVersion: 'Android 14 (SDK 34)',
      appVersion: '0.1.0+1',
    ),
    createdAt: DateTime(2026, 12, 5, 9, 30),
    media: const [
      MediaAttachment(
        type: MediaType.image,
        uri: 'content://media/1',
        displayPath: 'Download/RemoteWardFeedback/media/fb_1.jpg',
        fileName: 'fb_1.jpg',
        sizeBytes: 100,
      ),
    ],
  );

  List<List<dynamic>> parse(String csv) =>
      Csv().decode(csv.replaceFirst('﻿', ''));

  test('starts with a BOM and has the five required columns', () {
    final csv = service.build(owner, [entry()]);
    expect(csv.startsWith('﻿'), isTrue);
    expect(parse(csv).first, CsvExportService.headers);
  });

  test('round-trips commas, quotes and newlines', () {
    const tricky = 'Line one, with comma\nLine "two"';
    final rows = parse(service.build(owner, [entry(description: tricky)]));
    final cell = rows[1][4] as String;
    expect(cell, startsWith(tricky));
    expect(cell, contains('Download/RemoteWardFeedback/media/fb_1.jpg'));
    expect(cell, contains('Submitted: 5 Dec 2026, 09:30'));
  });

  test('fills owner, user and device columns', () {
    final row = parse(service.build(owner, [entry()]))[1];
    expect(row[0], 'Yogisha\nowner@gmail.com');
    expect(row[1], contains('Phone: 9876543210'));
    expect(row[2], '[Crash] Crash on save');
    expect(row[3], contains('Android 14'));
  });

  group('sanitize blocks formula injection', () {
    for (final risky in ['=1+1', '+SUM(A1)', '-2', '@cmd', '\tx']) {
      test(risky.replaceAll('\t', r'\t'), () {
        expect(CsvExportService.sanitize(risky), "'$risky");
      });
    }

    test('leaves normal text alone', () {
      expect(CsvExportService.sanitize('Hello = world'), 'Hello = world');
      expect(CsvExportService.sanitize(''), '');
    });

    test('applies to user-entered cells', () {
      final row = parse(service.build(owner, [entry(name: '=HYPERLINK()')]))[1];
      expect(row[1], startsWith('Name: =HYPERLINK()'));
      final row2 = parse(service.build(owner, [entry(title: 'x')]))[1];
      expect(row2[2], '[Crash] x');
      final row3 = parse(
        service.build(owner, [entry(description: '=cmd|calc')]),
      )[1];
      expect(row3[4], startsWith("'=cmd|calc"));
    });
  });

  test('file name has a sortable timestamp', () {
    expect(
      CsvExportService.fileName(DateTime(2026, 12, 5, 9, 3, 7)),
      'feedback_export_20261205_090307.csv',
    );
  });
}
