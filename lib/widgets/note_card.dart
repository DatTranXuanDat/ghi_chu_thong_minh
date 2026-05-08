// lib/widgets/note_card.dart

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../models/note_model.dart';

class NoteCard extends StatelessWidget {
  final NoteModel note;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final bool isSelected;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onAddDrawing;
  final VoidCallback? onRestore;
  final VoidCallback? onDeleteForever;

  const NoteCard({
    super.key,
    required this.note,
    required this.onTap,
    required this.onLongPress,
    this.isSelected = false,
    this.onEdit,
    this.onDelete,
    this.onAddDrawing,
    this.onRestore,
    this.onDeleteForever,
  });

  @override
  Widget build(BuildContext context) {
    final bg = Color(note.colorValue);
    final isLight = bg.computeLuminance() > 0.5;
    final textColor = isLight ? const Color(0xFF202124) : Colors.white;
    final subColor =
        isLight ? const Color(0xFF5F6368) : Colors.white.withOpacity(0.75);
    final hasMenu = !isSelected &&
        (onEdit != null ||
            onDelete != null ||
            onAddDrawing != null ||
            onRestore != null ||
            onDeleteForever != null);

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF202124)
                : (note.colorValue == 0xFFFFFFFF
                    ? const Color(0xFFDADCE0)
                    : Colors.transparent),
            width: isSelected ? 2.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (note.isPinned)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Icon(
                        Icons.push_pin_rounded,
                        size: 14,
                        color: subColor,
                      ),
                    ),
                  if (note.title.isNotEmpty) ...[
                    Text(
                      note.title,
                      style: GoogleFonts.nunito(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                  ],
                  if (note.content.isNotEmpty)
                    Text(
                      note.content,
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        color: subColor,
                        height: 1.5,
                      ),
                      maxLines: 8,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (note.drawingImage.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      height: 60,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        border: Border.all(color: subColor.withOpacity(0.3)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.memory(
                          base64Decode(note.drawingImage),
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) =>
                              const Center(
                            child: Icon(Icons.broken_image, color: Colors.grey),
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          DateFormat('dd/MM/yyyy HH:mm').format(note.updatedAt),
                          style: GoogleFonts.nunito(
                            fontSize: 11,
                            color: subColor.withOpacity(0.7),
                          ),
                        ),
                      ),
                      if (hasMenu)
                        PopupMenuButton<_NoteCardAction>(
                          tooltip: 'Tuy chon',
                          padding: EdgeInsets.zero,
                          icon: Icon(
                            Icons.more_vert_rounded,
                            size: 18,
                            color: subColor,
                          ),
                          onSelected: (action) {
                            switch (action) {
                              case _NoteCardAction.edit:
                                onEdit?.call();
                                break;
                              case _NoteCardAction.delete:
                                onDelete?.call();
                                break;
                              case _NoteCardAction.addDrawing:
                                onAddDrawing?.call();
                                break;
                              case _NoteCardAction.restore:
                                onRestore?.call();
                                break;
                              case _NoteCardAction.deleteForever:
                                onDeleteForever?.call();
                                break;
                            }
                          },
                          itemBuilder: (context) => [
                            if (onEdit != null)
                              const PopupMenuItem(
                                value: _NoteCardAction.edit,
                                child: Text('Chinh sua'),
                              ),
                            if (onDelete != null)
                              const PopupMenuItem(
                                value: _NoteCardAction.delete,
                                child: Text('Xoa'),
                              ),
                            if (onAddDrawing != null)
                              const PopupMenuItem(
                                value: _NoteCardAction.addDrawing,
                                child: Text('Them ban ve'),
                              ),
                            if (onRestore != null)
                              const PopupMenuItem(
                                value: _NoteCardAction.restore,
                                child: Text('Khoi phuc'),
                              ),
                            if (onDeleteForever != null)
                              const PopupMenuItem(
                                value: _NoteCardAction.deleteForever,
                                child: Text('Xoa vinh vien'),
                              ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (isSelected)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: Color(0xFF202124),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check, color: Colors.white, size: 14),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

enum _NoteCardAction {
  edit,
  delete,
  addDrawing,
  restore,
  deleteForever,
}
