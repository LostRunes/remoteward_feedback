import 'package:equatable/equatable.dart';

/// One CSV export, kept in the export history.
class ExportRecord extends Equatable {
  const ExportRecord({
    this.id,
    required this.fileName,
    required this.displayPath,
    required this.localPath,
    required this.entryCount,
    required this.filterLabel,
    required this.createdAt,
  });

  final int? id;
  final String fileName;

  /// Where the owner can find it, e.g. Download/RemoteWardFeedback/x.csv.
  final String displayPath;

  /// Private copy in the app's documents folder, used for sharing.
  final String localPath;
  final int entryCount;

  /// What was exported, e.g. `All entries` or `1 – 5 Dec · Crash`.
  final String filterLabel;
  final DateTime createdAt;

  ExportRecord withId(int id) => ExportRecord(
    id: id,
    fileName: fileName,
    displayPath: displayPath,
    localPath: localPath,
    entryCount: entryCount,
    filterLabel: filterLabel,
    createdAt: createdAt,
  );

  @override
  List<Object?> get props => [
    id,
    fileName,
    displayPath,
    localPath,
    entryCount,
    filterLabel,
    createdAt,
  ];
}
