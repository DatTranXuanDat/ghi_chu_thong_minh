import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/auth_service.dart';
import '../../main.dart';
import '../../models/note_model.dart';
import '../../services/local_storage_service.dart';
import '../../services/note_service.dart';
import '../../widgets/note_card.dart';
import '../auth/login_screen.dart';
import '../note/note_editor_screen.dart';
import 'about_screen.dart';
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
  bool _isMenuOpen = false;
  bool _isSelecting = false;
  bool _loadingCache = true;
  final Set<String> _selectedIds = {};
  List<NoteModel> _allNotes = [];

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
    if (mounted) {
      setState(() => _isGridView = grid);
    }
  }

  Future<void> _loadCacheFirst() async {
    final cached = await _noteService.loadCachedNotes(_userId);
    if (!mounted) return;
    setState(() {
      _allNotes = cached
          .where((note) =>
              !note.isDeleted &&
              (note.title.isNotEmpty ||
                  note.content.isNotEmpty ||
                  note.drawingImage.isNotEmpty))
          .toList();
      _loadingCache = false;
    });
  }

  void _onNotesUpdated(List<NoteModel> notes) {
    _allNotes = notes
        .where((note) =>
            !note.isDeleted &&
            (note.title.isNotEmpty ||
                note.content.isNotEmpty ||
                note.drawingImage.isNotEmpty))
        .toList();
  }

  List<NoteModel> get _pinnedNotes =>
      _allNotes
          .where((n) => n.isPinned && !n.isArchived && !n.isDeleted)
          .toList();

  List<NoteModel> get _otherNotes =>
      _allNotes
          .where((n) => !n.isPinned && !n.isArchived && !n.isDeleted)
          .toList();

  Future<void> _toggleViewMode() async {
    final newValue = !_isGridView;
    setState(() => _isGridView = newValue);
    await _local.saveViewMode(newValue);
  }

  void _toggleMenu() {
    setState(() => _isMenuOpen = !_isMenuOpen);
  }

  void _closeMenu() {
    if (!_isMenuOpen) return;
    setState(() => _isMenuOpen = false);
  }

  void _startSelecting(String id) {
    _closeMenu();
    setState(() {
      _isSelecting = true;
      _selectedIds.add(id);
    });
  }

  void _toggleSelect(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
        if (_selectedIds.isEmpty) {
          _isSelecting = false;
        }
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
    _closeMenu();
    await _authService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _refreshNotes() async {
    final notes = await _noteService.fetchNotes(_userId);
    if (!mounted) return;
    setState(() {
      _allNotes = notes
          .where((note) =>
              !note.isDeleted &&
              (note.title.isNotEmpty ||
                  note.content.isNotEmpty ||
                  note.drawingImage.isNotEmpty))
          .toList();
    });
  }

  Future<void> _openNote(NoteModel note) async {
    _closeMenu();
    await _openNoteEditor(note: note);
  }

  Future<void> _openNoteEditor({
    NoteModel? note,
    bool startInDrawingMode = false,
  }) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(
          note: note,
          userId: _userId,
          startInDrawingMode: startInDrawingMode,
        ),
      ),
    );
    await _refreshNotes();
  }

  Future<void> _newNote() async {
    _closeMenu();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(userId: _userId),
      ),
    );
    await _refreshNotes();
  }

  Future<void> _deleteNote(NoteModel note) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
          'Xóa ghi chú?',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Ghi chú sẽ được chuyển vào thùng rác.',
          style: GoogleFonts.nunito(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _noteService.softDelete(note);
      await _refreshNotes();
    }
  }

  double _menuWidth(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    return screenWidth < 720 ? screenWidth * 0.78 : 320;
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: _isSelecting ? _selectionAppBar() : _normalAppBar(),
      body: Row(
        children: [
          if (!_isSelecting)
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: _isMenuOpen ? _menuWidth(context) : 0,
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.centerLeft,
                  minWidth: _menuWidth(context),
                  maxWidth: _menuWidth(context),
                  child: _buildDrawer(user),
                ),
              ),
            ),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _isMenuOpen ? _closeMenu : null,
              child: _buildNotesBody(),
            ),
          ),
        ],
      ),
      floatingActionButton: _buildFAB(),
    );
  }

  Widget _buildNotesBody() {
    return StreamBuilder<List<NoteModel>>(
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
                    child: Text(
                      'ĐÃ GHIM',
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF5F6368),
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
                _buildNoteGrid(_pinnedNotes),
                if (_otherNotes.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Text(
                        'KHÁC',
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF5F6368),
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),
              ],
              _buildNoteGrid(_otherNotes),
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
        );
      },
    );
  }

  AppBar _normalAppBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppBar(
      automaticallyImplyLeading: false,
      leading: IconButton(
        icon: Icon(_isMenuOpen ? Icons.close_rounded : Icons.menu_rounded),
        tooltip: _isMenuOpen ? 'Đóng menu' : 'Mở menu',
        onPressed: _toggleMenu,
      ),
      title: Text(
        'Ghi chú',
        style: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 22),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.search_rounded),
          onPressed: () {
            _closeMenu();
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SearchScreen(userId: _userId),
              ),
            );
          },
        ),
        IconButton(
          icon: Icon(
            isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          ),
          tooltip: isDark ? 'Chế độ sáng' : 'Chế độ tối',
          onPressed: () => NoteApp.of(context)?.toggleThemeMode(),
        ),
        IconButton(
          icon: Icon(
            _isGridView ? Icons.view_agenda_outlined : Icons.grid_view_rounded,
          ),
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
      title: Text(
        '${_selectedIds.length} đã chọn',
        style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
      ),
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final drawerHeaderColor = theme.brightness == Brightness.dark
        ? colorScheme.surface
        : colorScheme.surfaceContainerHighest;
    final selectedTileColor = colorScheme.secondary.withOpacity(0.15);
    final logoutColor = colorScheme.error;

    return Material(
      color: theme.scaffoldBackgroundColor,
      elevation: 6,
      child: SizedBox(
        width: _menuWidth(context),
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              decoration: BoxDecoration(color: drawerHeaderColor),
              accountName: Text(
                user?.displayName ?? 'Người dùng',
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
              ),
              accountEmail: Text(
                user?.email ?? '',
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              currentAccountPicture: CircleAvatar(
                backgroundColor: const Color(0xFFFBBC04),
                child: Text(
                  (user?.displayName ?? 'U').substring(0, 1).toUpperCase(),
                  style: GoogleFonts.nunito(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF202124),
                  ),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.lightbulb_outline_rounded),
              title: Text(
                'Ghi chú',
                style: GoogleFonts.nunito(fontWeight: FontWeight.w600),
              ),
              selected: true,
              selectedTileColor: selectedTileColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(40),
              ),
              onTap: _closeMenu,
            ),
            ListTile(
              leading: const Icon(Icons.archive_outlined),
              title: Text(
                'Lưu trữ',
                style: GoogleFonts.nunito(fontWeight: FontWeight.w600),
              ),
              onTap: () {
                _closeMenu();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ArchiveScreen(userId: _userId),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: Text(
                'Thùng rác',
                style: GoogleFonts.nunito(fontWeight: FontWeight.w600),
              ),
              onTap: () {
                _closeMenu();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TrashScreen(userId: _userId),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: Text(
                'About',
                style: GoogleFonts.nunito(fontWeight: FontWeight.w600),
              ),
              onTap: () {
                _closeMenu();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AboutScreen(),
                  ),
                );
              },
            ),
            const Spacer(),
            Divider(color: colorScheme.outlineVariant),
            ListTile(
              leading: Icon(Icons.logout_rounded, color: logoutColor),
              title: Text(
                'Đăng xuất',
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w600,
                  color: logoutColor,
                ),
              ),
              onTap: _logout,
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildNoteGrid(List<NoteModel> notes) {
    if (notes.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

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
      onEdit: () => _openNote(note),
      onDelete: () => _deleteNote(note),
      onAddDrawing: () => _openNoteEditor(
        note: note,
        startInDrawingMode: true,
      ),
      onTap: () {
        if (_isSelecting) {
          _toggleSelect(note.id);
        } else {
          _openNote(note);
        }
      },
      onLongPress: () {
        if (!_isSelecting) {
          _startSelecting(note.id);
        }
      },
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.lightbulb_outline_rounded,
            size: 80,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 16),
          Text(
            'Ghi chú của bạn sẽ hiển thị ở đây',
            style: GoogleFonts.nunito(
              color: Colors.grey.shade400,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFAB() {
    return FloatingActionButton.extended(
      onPressed: _newNote,
      icon: const Icon(Icons.add_rounded),
      label: Text(
        'Ghi chú mới',
        style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
      ),
      backgroundColor: const Color(0xFFF8F9FA),
      foregroundColor: const Color(0xFF202124),
      elevation: 4,
    );
  }
}

class ArchiveScreen extends StatefulWidget {
  final String userId;

  const ArchiveScreen({super.key, required this.userId});

  @override
  State<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends State<ArchiveScreen> {
  final NoteService _svc = NoteService();
  late Future<List<NoteModel>> _archivedFuture;

  @override
  void initState() {
    super.initState();
    _archivedFuture = _svc.fetchArchived(widget.userId);
  }

  Future<void> _refreshArchived() async {
    final notes = await _svc.fetchArchived(widget.userId);
    if (!mounted) return;
    setState(() {
      _archivedFuture = Future.value(notes);
    });
  }

  Future<void> _openArchivedNote(NoteModel note) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorScreen(
          note: note,
          userId: widget.userId,
        ),
      ),
    );
    await _refreshArchived();
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(title: const Text('Lưu trữ')),
      body: FutureBuilder<List<NoteModel>>(
        future: _archivedFuture,
        builder: (_, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final notes = snap.data ?? [];

          if (notes.isEmpty) {
            return Center(
              child: Text(
                'Không có ghi chú nào được lưu trữ',
                style: GoogleFonts.nunito(color: Colors.grey),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refreshArchived,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: notes.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => NoteCard(
                note: notes[i],
                onTap: () => _openArchivedNote(notes[i]),
                onLongPress: () {},
              ),
            ),
          );
        },
      ),
    );
  }
}

class TrashScreen extends StatefulWidget {
  final String userId;

  const TrashScreen({super.key, required this.userId});

  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends State<TrashScreen> {
  final NoteService _svc = NoteService();
  late Future<List<NoteModel>> _trashFuture;

  @override
  void initState() {
    super.initState();
    _trashFuture = _svc.fetchTrash(widget.userId);
  }

  Future<void> _refreshTrash() async {
    final notes = await _svc.fetchTrash(widget.userId);
    if (!mounted) return;
    setState(() {
      _trashFuture = Future.value(notes);
    });
  }

  Future<void> _restoreNote(NoteModel note) async {
    await _svc.restore(note);
    await _refreshTrash();
  }

  Future<bool> _deleteForever(NoteModel note) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
          'Xóa vĩnh viễn?',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Ghi chú này sẽ bị xóa vĩnh viễn và không thể khôi phục.',
          style: GoogleFonts.nunito(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Xóa vĩnh viễn',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) {
      return false;
    }

    await _svc.hardDelete(note);
    await _refreshTrash();
    return true;
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(title: const Text('Thùng rác')),
      body: FutureBuilder<List<NoteModel>>(
        future: _trashFuture,
        builder: (_, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final notes = snap.data ?? [];

          if (notes.isEmpty) {
            return Center(
              child: Text(
                'Thùng rác trống',
                style: GoogleFonts.nunito(color: Colors.grey),
              ),
            );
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
                onRestore: () => _restoreNote(note),
                onDeleteForever: () => _deleteForever(note),
              ).also(
                (card) => Dismissible(
                  key: Key(note.id),
                  background: Container(
                    color: Colors.red,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 20),
                    child: const Icon(
                      Icons.delete_forever,
                      color: Colors.white,
                    ),
                  ),
                  secondaryBackground: Container(
                    color: Colors.green,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    child: const Icon(Icons.restore, color: Colors.white),
                  ),
                  confirmDismiss: (dir) async {
                    if (dir == DismissDirection.startToEnd) {
                      return await _deleteForever(note);
                    }

                    await _restoreNote(note);
                    return true;
                  },
                  child: card,
                ),
              );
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
