// lib/services/local_storage_service.dart

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/note_model.dart';
import '../models/user_model.dart';

class LocalStorageService {
  static const String _notesKey = 'cached_notes';
  static const String _userKey = 'cached_user';
  static const String _lastSyncKey = 'last_sync';
  static const String _viewModeKey = 'view_mode';
  static const String _themeModeKey = 'theme_mode';

  // ─── Notes ───────────────────────────────────────────────

  /// Save notes to SharedPreferences (per userId)
  Future<void> saveNotes(String userId, List<NoteModel> notes) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = notes.map((n) => n.toJson()).toList();
    await prefs.setString('${_notesKey}_$userId', jsonEncode(jsonList));
    await prefs.setString(
        '${_lastSyncKey}_$userId', DateTime.now().toIso8601String());
  }

  /// Load notes from SharedPreferences (per userId)
  Future<List<NoteModel>> loadNotes(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('${_notesKey}_$userId');
    if (raw == null) return [];
    try {
      final List<dynamic> jsonList = jsonDecode(raw);
      return jsonList.map((j) => NoteModel.fromJson(j)).toList();
    } catch (_) {
      return [];
    }
  }

  /// Clear cached notes for a user
  Future<void> clearNotes(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('${_notesKey}_$userId');
  }

  // ─── User ─────────────────────────────────────────────────

  Future<void> saveUser(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
  }

  Future<UserModel?> loadUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userKey);
    if (raw == null) return null;
    try {
      return UserModel.fromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  Future<void> clearUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
  }

  // ─── Last sync ────────────────────────────────────────────

  Future<DateTime?> getLastSync(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('${_lastSyncKey}_$userId');
    return raw != null ? DateTime.tryParse(raw) : null;
  }

  // ─── View mode ────────────────────────────────────────────

  Future<void> saveViewMode(bool isGrid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_viewModeKey, isGrid);
  }

  Future<bool> loadViewMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_viewModeKey) ?? true; // default: grid
  }

  Future<void> saveThemeMode(String themeMode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeModeKey, themeMode);
  }

  Future<String> loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_themeModeKey) ?? 'system';
  }

  // ─── Clear all ───────────────────────────────────────────

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
