import 'dart:typed_data';

class Shelf {
  final String id;
  final String name;

  /// Built-in shelves can't be deleted.
  final bool isDefault;

  /// Sort key: built-in shelves first (in fixed order), then by creation time.
  final int order;

  /// Custom cover picture (a small JPEG) set by a Premium user.
  final Uint8List? cover;

  const Shelf({
    required this.id,
    required this.name,
    this.isDefault = false,
    this.order = 1000,
    this.cover,
  });
}
