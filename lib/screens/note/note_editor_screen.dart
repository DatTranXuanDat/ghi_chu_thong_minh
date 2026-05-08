// lib/screens/note/note_editor_screen.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/note_model.dart';
import '../../services/note_service.dart';
import '../../widgets/color_picker_sheet.dart';
import '../../widgets/drawing_widget.dart';

class NoteEditorScreen extends StatefulWidget {
  final NoteModel? note;
  final String userId;
  final bool startInDrawingMode;

  const NoteEditorScreen({
    super.key,
    this.note,
    required this.userId,
    this.startInDrawingMode = false,
  });

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late TextEditingController _titleCtrl;
  late TextEditingController _contentCtrl;
  final _noteService = NoteService();
  late int _colorValue;
  late bool _isPinned;
  NoteModel? _note;
  bool _hasChanges = false;
  bool _saving = false;
  bool _isDrawing = false;
  String _drawingImage = '';
  Timer? _saveTimer;

  @override
  void initState() {
    super.initState();
    _note = widget.note;
    _titleCtrl = TextEditingController(text: _note?.title ?? '');
    _contentCtrl = TextEditingController(text: _note?.content ?? '');
    _colorValue = _note?.colorValue ?? 0xFFFFFFFF;
    _isPinned = _note?.isPinned ?? false;
    _drawingImage = _note?.drawingImage ?? '';
    _isDrawing = widget.startInDrawingMode;

    _titleCtrl.addListener(() {
      if (!_hasChanges) setState(() => _hasChanges = true);
    });
    _contentCtrl.addListener(() {
      if (!_hasChanges) setState(() => _hasChanges = true);
    });
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    _saveTimer?.cancel();
    super.dispose();
  }

  Future<bool> _persistNote({bool popAfter = false}) async {
    FocusScope.of(context).unfocus();
    if (_saving) return false;
    final title = _titleCtrl.text.trim();
    final content = _contentCtrl.text.trim();
    final hasDrawing = _drawingImage.isNotEmpty;

    if (title.isEmpty && content.isEmpty && !hasDrawing) {
      if (popAfter && mounted) Navigator.pop(context);
      return false;
    }

    setState(() => _saving = true);
    try {
      if (_note == null) {
        _note = await _noteService.createNote(
          userId: widget.userId,
          title: title,
          content: content,
          colorValue: _colorValue,
          drawingImage: _drawingImage,
        );
        if (_isPinned) {
          _note = await _noteService.updateNote(
            _note!.copyWith(isPinned: true),
          );
        }
      } else {
        final updatedNote = _note!.copyWith(
          title: title,
          content: content,
          colorValue: _colorValue,
          isPinned: _isPinned,
          drawingImage: _drawingImage,
        );
        _note = await _noteService.updateNote(updatedNote);
      }
      if (mounted) {
        setState(() => _hasChanges = false);
      }
      if (mounted && !popAfter) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã lưu ghi chú.')),
        );
      }
      if (popAfter && mounted) Navigator.pop(context);
      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Lưu thất bại. Thử lại.')));
      }
      return false;
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _save() async {
    _saveTimer?.cancel();
    await _persistNote(popAfter: true);
  }

  Future<void> _saveDraft() async {
    await _persistNote(popAfter: false);
  }

  Future<void> _delete() async {
    if (_saving) return;
    if (_note == null) {
      Navigator.pop(context);
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Xóa ghi chú?',
            style: GoogleFonts.nunito(fontWeight: FontWeight.w700)),
        content: Text('Ghi chú sẽ được chuyển vào thùng rác.',
            style: GoogleFonts.nunito()),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Hủy')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Xóa', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm == true && _note != null) {
      await _noteService.softDelete(_note!);
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _archive() async {
    if (_saving) return;

    if (_note == null || _hasChanges) {
      final saved = await _persistNote(popAfter: false);
      if (!saved || _note == null) return;
    }

    _saveTimer?.cancel();
    _note = await _noteService.updateNote(
      _note!.copyWith(isArchived: !_note!.isArchived),
    );

    if (mounted) {
      Navigator.pop(context);
    }
  }

  void _onColorChanged(int color) {
    setState(() {
      _colorValue = color;
      _hasChanges = true;
    });
    if (_note != null) {
      _noteService.changeColor(_note!, color);
    }
  }

  Future<bool> _onWillPop() async {
    _saveTimer?.cancel();
    await _persistNote(popAfter: true);
    return false; // We handle navigation in _persistNote
  }

  @override
  Widget build(BuildContext context) {
    final bg = Color(_colorValue);
    final isLight = bg.computeLuminance() > 0.5;
    final textColor = isLight ? const Color(0xFF202124) : Colors.white;
    final hintColor = isLight
        ? const Color(0xFF5F6368)
        : Colors.white.withOpacity(0.6);

    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: bg,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, color: textColor),
            onPressed: _save,
          ),
          actions: [
            IconButton(
              icon: Icon(
                _isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                color: textColor,
              ),
              onPressed: () {
                setState(() {
                  _isPinned = !_isPinned;
                  _hasChanges = true;
                });
              },
              tooltip: _isPinned ? 'Bỏ ghim' : 'Ghim',
            ),
            IconButton(
              icon: Icon(Icons.save,
                  color: _hasChanges
                      ? textColor
                      : textColor.withOpacity(0.4)),
              onPressed: _hasChanges ? _save : null,
              tooltip: 'Lưu',
            ),
            if (_saving)
              const Padding(
                padding: EdgeInsets.only(right: 16),
                child: Center(
                    child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))),
              ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: _isDrawing
                  ? DrawingWidget(
                      initialImage: _drawingImage,
                      onImageCaptured: (image) {
                        setState(() {
                          _drawingImage = image;
                          _hasChanges = true;
                        });
                        _saveTimer?.cancel();
                        _saveTimer = Timer(const Duration(seconds: 1), () {
                          _saveDraft();
                        });
                      },
                    )
                  : SingleChildScrollView(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      child: Column(
                        children: [
                          TextField(
                            controller: _titleCtrl,
                            style: GoogleFonts.nunito(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: textColor,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Tiêu đề',
                              hintStyle: GoogleFonts.nunito(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: hintColor,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              fillColor: Colors.transparent,
                              filled: false,
                            ),
                            maxLines: null,
                            textCapitalization: TextCapitalization.sentences,
                          ),
                          TextField(
                            controller: _contentCtrl,
                            style: GoogleFonts.nunito(
                              fontSize: 16,
                              color: textColor,
                              height: 1.6,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Ghi chú...',
                              hintStyle: GoogleFonts.nunito(
                                fontSize: 16,
                                color: hintColor,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              fillColor: Colors.transparent,
                              filled: false,
                            ),
                            maxLines: null,
                            keyboardType: TextInputType.multiline,
                            textCapitalization: TextCapitalization.sentences,
                          ),
                        ],
                      ),
                    ),
            ),
            // Bottom toolbar
            Container(
              decoration: BoxDecoration(
                color: bg,
                border: Border(
                    top: BorderSide(
                        color: hintColor.withOpacity(0.2), width: 0.5)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.palette_outlined, color: textColor),
                    onPressed: () => ColorPickerSheet.show(
                      context,
                      currentColor: _colorValue,
                      onColorSelected: _onColorChanged,
                    ),
                    tooltip: 'Đổi màu',
                  ),
                  IconButton(
                    icon:
                        Icon(Icons.archive_outlined, color: textColor),
                    onPressed: _archive,
                    tooltip: 'Lưu trữ',
                  ),
                  IconButton(
                    icon: Icon(Icons.delete_outline_rounded, color: textColor),
                    onPressed: _delete,
                    tooltip: 'Xóa',
                  ),
                  IconButton(
                    icon: Icon(_isDrawing ? Icons.text_fields : Icons.brush, color: textColor),
                    onPressed: () {
                      if (!_isDrawing) {
                        FocusScope.of(context).unfocus();
                      }
                      setState(() {
                        _isDrawing = !_isDrawing;
                      });
                    },
                    tooltip: _isDrawing ? 'Chỉnh sửa văn bản' : 'Vẽ',
                  ),
                  const Spacer(),
                  if (_note != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(
                        'Sửa lúc ${DateFormat('dd/MM HH:mm').format(_note!.updatedAt)}',
                        style: GoogleFonts.nunito(
                            fontSize: 11, color: hintColor),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
