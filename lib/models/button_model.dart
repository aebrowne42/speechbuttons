/// A speech button: the text it speaks plus an optional picture.
///
/// [imagePath] is either `icon:<name>` for a built-in icon (see
/// `IconLibrary`) or `file:<path>` for a photo stored on the device.
class ButtonModel {
  const ButtonModel({
    required this.id,
    required this.text,
    required this.gridPosition,
    required this.pageId,
    required this.createdAt,
    required this.updatedAt,
    this.imagePath,
  });

  final String id;
  final String text;
  final String? imagePath;
  final int gridPosition;
  final String pageId;
  final DateTime createdAt;
  final DateTime updatedAt;

  static const iconPrefix = 'icon:';
  static const filePrefix = 'file:';

  bool get hasIcon => imagePath?.startsWith(iconPrefix) ?? false;
  bool get hasPhoto => imagePath?.startsWith(filePrefix) ?? false;

  ButtonModel copyWith({
    String? id,
    String? text,
    String? imagePath,
    bool clearImage = false,
    int? gridPosition,
    String? pageId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ButtonModel(
      id: id ?? this.id,
      text: text ?? this.text,
      imagePath: clearImage ? null : (imagePath ?? this.imagePath),
      gridPosition: gridPosition ?? this.gridPosition,
      pageId: pageId ?? this.pageId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Row format used by the `buttons` table.
  Map<String, Object?> toDbMap() => {
        'id': id,
        'text': text,
        'image_path': imagePath,
        'grid_position': gridPosition,
        'page_id': pageId,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  factory ButtonModel.fromDbMap(Map<String, Object?> map) => ButtonModel(
        id: map['id'] as String,
        text: map['text'] as String,
        imagePath: map['image_path'] as String?,
        gridPosition: map['grid_position'] as int,
        pageId: map['page_id'] as String,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
        updatedAt:
            DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
      );

  @override
  bool operator ==(Object other) =>
      other is ButtonModel &&
      other.id == id &&
      other.text == text &&
      other.imagePath == imagePath &&
      other.gridPosition == gridPosition &&
      other.pageId == pageId &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
      id, text, imagePath, gridPosition, pageId, createdAt, updatedAt);

  @override
  String toString() =>
      'ButtonModel(id: $id, text: $text, imagePath: $imagePath, '
      'gridPosition: $gridPosition, pageId: $pageId, '
      'createdAt: $createdAt, updatedAt: $updatedAt)';
}
