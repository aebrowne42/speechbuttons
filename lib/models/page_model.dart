/// A page (category) that groups speech buttons, e.g. "Food" or "Feelings".
class PageModel {
  const PageModel({
    required this.id,
    required this.name,
    required this.displayOrder,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final int displayOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  PageModel copyWith({
    String? id,
    String? name,
    int? displayOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PageModel(
      id: id ?? this.id,
      name: name ?? this.name,
      displayOrder: displayOrder ?? this.displayOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Row format used by the `pages` table.
  Map<String, Object?> toDbMap() => {
        'id': id,
        'name': name,
        'display_order': displayOrder,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  factory PageModel.fromDbMap(Map<String, Object?> map) => PageModel(
        id: map['id'] as String,
        name: map['name'] as String,
        displayOrder: map['display_order'] as int,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
        updatedAt:
            DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
      );

  @override
  bool operator ==(Object other) =>
      other is PageModel &&
      other.id == id &&
      other.name == name &&
      other.displayOrder == displayOrder &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(id, name, displayOrder, createdAt, updatedAt);

  @override
  String toString() =>
      'PageModel(id: $id, name: $name, displayOrder: $displayOrder, '
      'createdAt: $createdAt, updatedAt: $updatedAt)';
}
