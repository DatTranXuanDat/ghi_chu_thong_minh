// lib/screens/home/home_screen.dart

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/note_model.dart';
import '../../services/note_service.dart';
import '../../services/auth_service.dart';
import '../../services/local_storage_service.dart';
import '../../widgets/note_card.dart';
import '../note/note_editor_screen.dart';
import '../auth/login_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _noteService = NoteService();
  final _authService = AuthService();
  final _local = LocalStorageService();

  bool _isGridView = true;
  bool _isSelecting = false;
  final Set<String> _selectedIds = {};
  List<NoteModel> _allNotes = [];
  bool _loadingCache = true;

  late String _userId;
  late Stream<List<NoteModel>> _notesStream;

  @override
  void initState() {
    super.initState();
    _userId = FirebaseAuth.instance.currentUser!.uid;
    _initViewMode();
    _loadCacheFirst();
    _notesStream = _noteService.notesStream(_userId);
  }

  Future<void> _initViewMode() async {
    final grid = await _local.loadViewMode();
    if (mounted) setState(() => _isGridView = grid);
  }

  Future<void> _loadCacheFirst() async {
    final cached = await _noteService.loadCachedNotes(_userId);
    if (mounted) {
      setState(() {
        _allNotes = cached;
        _loadingCache = false;
      });
    }
  }

  void _onNotesUpdated(List<NoteModel> notes) {
    _allNotes = notes.where((note) =>
        note.title.isNotEmpty ||
        note.content.isNotEmpty ||
        note.drawingImage.isNotEmpty).toList();
  }

  List<NoteModel> get _pinnedNotes =>
      _allNotes.where((n) => n.isPinned && !n.isArchived).toList();
  List<NoteModel> get _otherNotes =>
      _allNotes.where((n) => !n.isPinned && !n.isArchived).toList();

  Future<void> _toggleViewMode() async {
    final newVal = !_isGridView;
    setState(() => _isGridView = newVal);
    await _local.saveViewMode(newVal);
  }

  void _startSelecting(String id) {
    setState(() {
      _isSelecting = true;
      _selectedIds.add(id);
    });
  }

  void _toggleSelect(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
        if (_selectedIds.isEmpty) _isSelecting = false;
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _cancelSelecting() {
    setState(() {
      _isSelecting = false;
      _selectedIds.clear();
    });
  }

  Future<void> _deleteSelected() async {
    final toDelete = _allNotes.where((n) => _selectedIds.contains(n.id));
    for (final note in toDelete) {
      await _noteService.softDelete(note);
    }
    _cancelSelecting();
  }

  Future<void> _archiveSelected() async {
    final toArchive = _allNotes.where((n) => _selectedIds.contains(n.id));
    for (final note in toArchive) {
      await _noteService.toggleArchive(note);
    }
    _cancelSelecting();
  }

  Future<void> _logout() async {
    await _authService.logout();
    if (mounted) {
      Navigator.pushAndRemoveUntil(context,
          MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
    }
  }

  Future<void> _refreshNotes() async {
    final notes = await _noteService.fetchNotes(_userId);
    if (mounted) {
      setState(() {
        _allNotes = notes.where((note) =>
            note.title.isNotEmpty ||
            note.content.isNotEmpty ||
            note.drawingImage.isNotEmpty).toList();
      });
    }
  }

  Future<void> _openNote(NoteModel note) async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => NoteEditorScreen(note: note, userId: _userId)));
    await _refreshNotes();
  }

  Future<void> _newNote() async {
    await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => NoteEditorScreen(userId: _userId)));
    await _refreshNotes();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: _isSelecting ? _selectionAppBar() : _normalAppBar(user),
      drawer: _isSelecting ? null : _buildDrawer(user),
      body: StreamBuilder<List<NoteModel>>(
        stream: _notesStream,
        builder: (context, snap) {
          if (snap.hasData) {
            _onNotesUpdated(snap.data!);
          }

          if (_loadingCache && !snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (_allNotes.isEmpty) {
            return _emptyState();
          }

          return RefreshIndicator(
            onRefresh: () async {
              await _noteService.fetchNotes(_userId);
            },
            child: CustomScrollView(
              slivers: [
                if (_pinnedNotes.isNotEmpty) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Text('ĐÃ GHIM',
                          style: GoogleFonts.nunito(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF5F6368),
                              letterSpacing: 1.2)),
                    ),
                  ),
                  _buildNoteGrid(_pinnedNotes),
                  if (_otherNotes.isNotEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Text('KHÁC',
                            style: GoogleFonts.nunito(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF5F6368),
                                letterSpacing: 1.2)),
                      ),
                    ),
                ],
                _buildNoteGrid(_otherNotes),
                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            ),
          );
        },
      ),
      floatingActionButton: _buildFAB(),
    );
  }

  AppBar _normalAppBar(User? user) {
    return AppBar(
      title: Text(
        'Ghi chú',
        style: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 22),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.search_rounded),
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => SearchScreen(userId: _userId))),
        ),
        IconButton(
          icon: Icon(_isGridView
              ? Icons.view_agenda_outlined
              : Icons.grid_view_rounded),
          onPressed: _toggleViewMode,
        ),
      ],
    );
  }

  AppBar _selectionAppBar() {
    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.close_rounded),
        onPressed: _cancelSelecting,
      ),
      title: Text('${_selectedIds.length} đã chọn',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
      actions: [
        IconButton(
          icon: const Icon(Icons.archive_outlined),
          onPressed: _archiveSelected,
          tooltip: 'Lưu trữ',
        ),
        IconButton(
          icon: const Icon(Icons.delete_outline_rounded),
          onPressed: _deleteSelected,
          tooltip: 'Xóa',
        ),
      ],
    );
  }

  Widget _buildDrawer(User? user) {
    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(color: Color(0xFF202124)),
            accountName: Text(
                user?.displayName ?? 'Người dùng',
                style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
            accountEmail: Text(user?.email ?? '',
                style: GoogleFonts.nunito(fontSize: 13)),
            currentAccountPicture: CircleAvatar(
              backgroundColor: const Color(0xFFFBBC04),
              child: Text(
                (user?.displayName ?? 'U').substring(0, 1).toUpperCase(),
                style: GoogleFonts.nunito(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF202124)),
              ),
            ),
          ),
          ListTile(
            leading:
                const Icon(Icons.lightbulb_outline_rounded),
            title: Text('Ghi chú',
                style: GoogleFonts.nunito(fontWeight: FontWeight.w600)),
            selected: true,
            selectedTileColor:
                const Color(0xFFFBBC04).withOpacity(0.15),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(40)),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.archive_outlined),
            title: Text('Lưu trữ',
                style: GoogleFonts.nunito(fontWeight: FontWeight.w600)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => ArchiveScreen(userId: _userId)));
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline_rounded),
            title: Text('Thùng rác',
                style: GoogleFonts.nunito(fontWeight: FontWeight.w600)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => TrashScreen(userId: _userId)));
            },
          ),
          const Spacer(),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: Colors.red),
            title: Text('Đăng xuất',
                style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w600, color: Colors.red)),
            onTap: _logout,
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildNoteGrid(List<NoteModel> notes) {
    if (notes.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      sliver: _isGridView
          ? SliverMasonryGrid.count(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childCount: notes.length,
              itemBuilder: (_, i) => _noteCard(notes[i]),
            )
          : SliverList(
              delegate: SliverChildBuilderDelegate(
                (_, i) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _noteCard(notes[i]),
                ),
                childCount: notes.length,
              ),
            ),
    );
  }

  Widget _noteCard(NoteModel note) {
    return NoteCard(
      note: note,
      isSelected: _selectedIds.contains(note.id),
      onTap: () {
        if (_isSelecting) {
          _toggleSelect(note.id);
        } else {
          _openNote(note);
        }
      },
      onLongPress: () {
        if (!_isSelecting) _startSelecting(note.id);
      },
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lightbulb_outline_rounded,
              size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text('Ghi chú của bạn sẽ hiển thị ở đây',
              style: GoogleFonts.nunito(
                  color: Colors.grey.shade400, fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildFAB() {
    return FloatingActionButton.extended(
      onPressed: _newNote,
      icon: const Icon(Icons.add_rounded),
      label: Text('Ghi chú mới',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
      backgroundColor: const Color(0xFFF8F9FA),
      foregroundColor: const Color(0xFF202124),
      elevation: 4,
    );
  }
}

// ── Archive screen ────────────────────────────────────────────────────────────
class ArchiveScreen extends StatelessWidget {
  final String userId;
  const ArchiveScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    final svc = NoteService();
    return Scaffold(
      appBar: AppBar(title: const Text('Lưu trữ')),
      body: StreamBuilder<List<NoteModel>>(
        stream: svc.notesStream(userId),
        builder: (_, snap) {
          final notes =
              (snap.data ?? []).where((n) => n.isArchived && !n.isDeleted).toList();
          if (notes.isEmpty) {
            return Center(
                child: Text('Không có ghi chú nào được lưu trữ',
                    style: GoogleFonts.nunito(color: Colors.grey)));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: notes.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (ctx, i) => NoteCard(
              note: notes[i],
              onTap: () => Navigator.push(
                  ctx,
                  MaterialPageRoute(
                      builder: (_) =>
                          NoteEditorScreen(note: notes[i], userId: userId))),
              onLongPress: () {},
            ),
          );
        },
      ),
    );
  }
}

// ── Trash screen ──────────────────────────────────────────────────────────────
class TrashScreen extends StatelessWidget {
  final String userId;
  const TrashScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    final svc = NoteService();
    return Scaffold(
      appBar: AppBar(title: const Text('Thùng rác')),
      body: FutureBuilder<List<NoteModel>>(
        future: svc.fetchTrash(userId),
        builder: (_, snap) {
          final notes = snap.data ?? [];
          if (notes.isEmpty) {
            return Center(
                child: Text('Thùng rác trống',
                    style: GoogleFonts.nunito(color: Colors.grey)));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: notes.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (ctx, i) {
              final note = notes[i];
              return NoteCard(
                note: note,
                onTap: () {},
                onLongPress: () {},
              ).also((card) => Dismissible(
                    key: Key(note.id),
                    background: Container(
                        color: Colors.red,
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.only(left: 20),
                        child:
                            const Icon(Icons.delete_forever, color: Colors.white)),
                    secondaryBackground: Container(
                        color: Colors.green,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        child: const Icon(Icons.restore, color: Colors.white)),
                    onDismissed: (dir) {
                      if (dir == DismissDirection.startToEnd) {
                        svc.hardDelete(note);
                      } else {
                        svc.restore(note);
                      }
                    },
                    child: card,
                  ));
            },
          );
        },
      ),
    );
  }
}

extension on Widget {
  Widget also(Widget Function(Widget) fn) => fn(this);
}