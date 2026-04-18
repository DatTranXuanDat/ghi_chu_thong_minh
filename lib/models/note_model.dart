// lib/models/note_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class NoteModel {
  final String id;
  final String userId;
  String title;
  String content;
  int colorValue;
  bool isPinned;
  bool isArchived;
  bool isDeleted;
  List<String> labels;
  DateTime createdAt;
  DateTime updatedAt;
  String drawingImage;

  NoteModel({
    required this.id,
    required this.userId,
    this.title = '',
    this.content = '',
    this.colorValue = 0xFFFFFFFF,
    this.isPinned = false,
    this.isArchived = false,
    this.isDeleted = false,
    this.labels = const [],
    required this.createdAt,
    required this.updatedAt,
    this.drawingImage = '',
  });

  factory NoteModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NoteModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      content: data['content'] ?? '',
      colorValue: data['colorValue'] ?? 0xFFFFFFFF,
      isPinned: data['isPinned'] ?? false,
      isArchived: data['isArchived'] ?? false,
      isDeleted: data['isDeleted'] ?? false,
      labels: List<String>.from(data['labels'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      drawingImage: data['drawingImage'] ?? '',
    );
  }

  factory NoteModel.fromJson(Map<String, dynamic> data) {
    return NoteModel(
      id: data['id'] ?? '',
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      content: data['content'] ?? '',
      colorValue: data['colorValue'] ?? 0xFFFFFFFF,
      isPinned: data['isPinned'] ?? false,
      isArchived: data['isArchived'] ?? false,
      isDeleted: data['isDeleted'] ?? false,
      labels: List<String>.from(data['labels'] ?? []),
      createdAt: DateTime.tryParse(data['createdAt'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(data['updatedAt'] ?? '') ?? DateTime.now(),
      drawingImage: data['drawingImage'] ?? '',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'title': title,
      'content': content,
      'colorValue': colorValue,
      'isPinned': isPinned,
      'isArchived': isArchived,
      'isDeleted': isDeleted,
      'labels': labels,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'drawingImage': drawingImage,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'content': content,
      'colorValue': colorValue,
      'isPinned': isPinned,
      'isArchived': isArchived,
      'isDeleted': isDeleted,
      'labels': labels,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'drawingImage': drawingImage,
    };
  }

  NoteModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? content,
    int? colorValue,
    bool? isPinned,
    bool? isArchived,
    bool? isDeleted,
    List<String>? labels,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? drawingImage,
  }) {
    return NoteModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      content: content ?? this.content,
      colorValue: colorValue ?? this.colorValue,
      isPinned: isPinned ?? this.isPinned,
      isArchived: isArchived ?? this.isArchived,
      isDeleted: isDeleted ?? this.isDeleted,
      labels: labels ?? this.labels,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      drawingImage: drawingImage ?? this.drawingImage,
    );
  }
}