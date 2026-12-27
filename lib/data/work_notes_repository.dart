import 'package:sqflite/sqflite.dart';

import '../models/attachment.dart';
import '../models/date_range.dart';
import '../models/local_date.dart';
import '../utils/ids.dart';
import 'attachment_repository.dart';
import 'range_query.dart';

class WorkNote {
  const WorkNote(this.id, this.body, this.photoCount, {this.firstPath});

  WorkNote.fromRow(Map<String, Object?> row)
    : this(
        row['id']! as String,
        row['body']! as String,
        row['photo_count']! as int,
        firstPath: row['first_path'] as String?,
      );

  final String id;
  final String body;
  final int photoCount;

  /// The first photo's stored path, for the row's thumbnail.
  final String? firstPath;
}

/// The photo count and first photo path of the note aliased [alias].
String _photoColumns(String alias) => """
  (SELECT COUNT(*) FROM attachments WHERE owner_type = ? AND owner_id = $alias.id) AS photo_count,
  (SELECT file_path FROM attachments WHERE owner_type = ? AND owner_id = $alias.id
    ORDER BY page_order LIMIT 1) AS first_path""";

/// A [WorkNote] with the site and date it belongs to.
typedef DatedWorkNote = ({String siteId, LocalDate date, WorkNote note});

class WorkNotesRepository {
  WorkNotesRepository(this._db);

  final Database _db;
  static const _day = 'site_id = ? AND log_date = ?';

  Future<WorkNote?> forDay(String siteId, LocalDate date) async {
    final rows = await _db.rawQuery(
      '''
      SELECT id, body, ${_photoColumns('work_notes')}
      FROM work_notes WHERE $_day
    ''',
      [AttachmentOwner.workNote.type, AttachmentOwner.workNote.type, siteId, '$date'],
    );
    if (rows.isEmpty) return null;
    final row = rows.single;
    return WorkNote.fromRow(row);
  }

  /// Notes dated in [range], on [siteId] or every site, by date.
  Future<List<DatedWorkNote>> inRange(DateRange range, {String? siteId}) async {
    final (where, args) = rangeWhere('n', range, siteId);
    final rows = await _db.rawQuery(
      '''
      SELECT n.*, ${_photoColumns('n')}
      FROM work_notes n WHERE $where ORDER BY n.log_date
    ''',
      [AttachmentOwner.workNote.type, AttachmentOwner.workNote.type, ...args],
    );
    return [
      for (final row in rows)
        (
          siteId: row['site_id']! as String,
          date: LocalDate.parse(row['log_date']! as String),
          note: WorkNote.fromRow(row),
        ),
    ];
  }

  /// Editing by id also handles a change of site or date.
  Future<String> save(
    String siteId,
    LocalDate date,
    String body, {
    String? editingId,
    AttachmentRepository? attachments,
    List<String> photos = const [],
    Set<String> removed = const {},
  }) async {
    Future<String> saveNote(Transaction transaction) async {
      if (body.trim().isEmpty && photos.isEmpty) {
        final remaining = await transaction.query(
          'attachments',
          columns: ['id'],
          where: 'owner_type = ? AND owner_id = ?',
          whereArgs: [AttachmentOwner.workNote.type, editingId],
        );
        if (!remaining.any((row) => !removed.contains(row['id']))) {
          throw ArgumentError('A note needs text or photos');
        }
      }
      final rows = await transaction.query('work_notes', where: _day, whereArgs: [siteId, '$date']);
      final target = rows.singleOrNull;
      final targetId = target?['id'] as String?;
      final now = DateTime.now().millisecondsSinceEpoch;
      final merging = editingId != null && targetId != null && editingId != targetId;
      final text = [
        if (merging && target!['body'] != '') target['body'],
        if (body.trim().isNotEmpty) body.trim(),
      ].join('\n');
      final values = {'site_id': siteId, 'log_date': '$date', 'body': text, 'updated_at': now};
      final id = targetId ?? editingId;
      if (id == null) {
        final newNoteId = newId();
        await transaction.insert('work_notes', {'id': newNoteId, ...values, 'created_at': now});
        return newNoteId;
      }
      final updated = await transaction.update('work_notes', values, where: 'id = ?', whereArgs: [id]);
      if (updated == 0) throw StateError('Missing work note $id');
      if (merging) {
        await _mergePhotos(transaction, editingId, id);
        final deleted = await transaction.delete('work_notes', where: 'id = ?', whereArgs: [editingId]);
        if (deleted == 0) throw StateError('Missing work note $editingId');
      }
      return id;
    }

    if (photos.isEmpty && removed.isEmpty) return _db.transaction(saveNote);
    if (attachments == null) throw ArgumentError('Missing attachment repository');
    return attachments.saveWithPhotos(
      AttachmentOwner.workNote,
      date.toString().substring(0, 7),
      photos,
      saveNote,
      removed: removed,
    );
  }

  Future<void> _mergePhotos(Transaction transaction, String source, String target) async {
    final owner = AttachmentOwner.workNote.type;
    final rows = await transaction.rawQuery(
      'SELECT MAX(page_order) FROM attachments WHERE owner_type = ? AND owner_id = ?',
      [owner, target],
    );
    final offset = (Sqflite.firstIntValue(rows) ?? -1) + 1;
    await transaction.rawUpdate(
      'UPDATE attachments SET owner_id = ?, page_order = page_order + ? WHERE owner_type = ? AND owner_id = ?',
      [target, offset, owner, source],
    );
  }
}
