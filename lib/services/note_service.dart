// lib/services/note_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/note_model.dart';
import 'local_storage_service.dart';

class NoteService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final LocalStorageService _local = LocalStorageService();
  final _uuid = const Uuid();

  CollectionReference _userNotes(String userId) =>
      _db.collection('users').doc(userId).collection('notes');

  // ─── Fetch all notes (Firestore + cache) ───────────────────
  Future<List<NoteModel>> fetchNotes(String userId) async {
    try {
      final snapshot = await _userNotes(userId)
          .where('isDeleted', isEqualTo: false)
          .orderBy('updatedAt', descending: true)
          .get();

      final notes =
          snapshot.docs.map((d) => NoteModel.fromFirestore(d)).toList();

      // Save to local cache
      await _local.saveNotes(userId, notes);
      return notes;
    } catch (_) {
      // Offline: return cached notes
      return await _local.loadNotes(userId);
    }
  }

  /// Load from cache immediately (for fast initial render)
  Future<List<NoteModel>> loadCachedNotes(String userId) =>
      _local.loadNotes(userId);

  // ─── Realtime stream ───────────────────────────────────────
  Stream<List<NoteModel>> notesStream(String userId) {
    return _userNotes(userId)
        .where('isDeleted', isEqualTo: false)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snap) {
      final notes = snap.docs.map((d) => NoteModel.fromFirestore(d)).toList();
      // Background cache update
      _local.saveNotes(userId, notes);
      return notes;
    });
  }

  // ─── Create ────────────────────────────────────────────────
  Future<NoteModel> createNote({
    required String userId,
    String title = '',
    String content = '',
    int colorValue = 0xFFFFFFFF,
    String drawingImage = '',
  }) async {
    final id = _uuid.v4();
    final now = DateTime.now();

    final note = NoteModel(
      id: id,
      userId: userId,
      title: title,
      content: content,
      colorValue: colorValue,
      drawingImage: drawingImage,
      createdAt: now,
      updatedAt: now,
    );

    await _userNotes(userId).doc(id).set(note.toFirestore());

    // Update cache
    final cached = await _local.loadNotes(userId);
    cached.insert(0, note);
    await _local.saveNotes(userId, cached);

    return note;
  }

  // ─── Update ────────────────────────────────────────────────
  Future<void> updateNote(NoteModel note) async {
    final updated = note.copyWith(updatedAt: DateTime.now());
    await _userNotes(note.userId).doc(note.id).update(updated.toFirestore());

    // Update cache
    final cached = await _local.loadNotes(note.userId);
    final idx = cached.indexWhere((n) => n.id == note.id);
    if (idx != -1) {
      cached[idx] = updated;
      await _local.saveNotes(note.userId, cached);
    }
  }

  // ─── Pin / Unpin ───────────────────────────────────────────
  Future<void> togglePin(NoteModel note) async {
    await updateNote(note.copyWith(isPinned: !note.isPinned));
  }

  // ─── Archive ───────────────────────────────────────────────
  Future<void> toggleArchive(NoteModel note) async {
    await updateNote(note.copyWith(isArchived: !note.isArchived));
  }

  // ─── Soft delete ───────────────────────────────────────────
  Future<void> softDelete(NoteModel note) async {
    await updateNote(note.copyWith(isDeleted: true, isPinned: false));
  }

  // ─── Restore ───────────────────────────────────────────────
  Future<void> restore(NoteModel note) async {
    await updateNote(note.copyWith(isDeleted: false));
  }

  // ─── Hard delete ───────────────────────────────────────────
  Future<void> hardDelete(NoteModel note) async {
    await _userNotes(note.userId).doc(note.id).delete();
    final cached = await _local.loadNotes(note.userId);
    cached.removeWhere((n) => n.id == note.id);
    await _local.saveNotes(note.userId, cached);
  }

  // ─── Get trash ─────────────────────────────────────────────
  Future<List<NoteModel>> fetchTrash(String userId) async {
    try {
      final snapshot = await _userNotes(userId)
          .where('isDeleted', isEqualTo: true)
          .orderBy('updatedAt', descending: true)
          .get();
      return snapshot.docs.map((d) => NoteModel.fromFirestore(d)).toList();
    } catch (_) {
      final cached = await _local.loadNotes(userId);
      return cached.where((n) => n.isDeleted).toList();
    }
  }

  // ─── Search ────────────────────────────────────────────────
  Future<List<NoteModel>> searchNotes(String userId, String query) async {
    final notes = await loadCachedNotes(userId);
    final q = query.toLowerCase();
    return notes
        .where((n) =>
            !n.isDeleted &&
            (n.title.toLowerCase().contains(q) ||
                n.content.toLowerCase().contains(q)))
        .toList();
  }

  // ─── Change color ──────────────────────────────────────────
  Future<void> changeColor(NoteModel note, int colorValue) async {
    await updateNote(note.copyWith(colorValue: colorValue));
  }
}