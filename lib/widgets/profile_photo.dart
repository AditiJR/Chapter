import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// The user's own photo as a circle, or their initial when they have none.
class ProfilePhoto extends StatelessWidget {
  const ProfilePhoto({
    super.key,
    required this.initial,
    this.photo,
    this.size = 96,
  });

  final String initial;
  final Uint8List? photo;
  final double size;

  @override
  Widget build(BuildContext context) {
    final photo = this.photo;
    if (photo != null) {
      return ClipOval(
        child: Image.memory(
          photo,
          width: size,
          height: size,
          fit: BoxFit.cover,
          gaplessPlayback: true,
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: ChapterColors.primaryContainer,
        shape: BoxShape.circle,
      ),
      child: Text(
        initial,
        style: ChapterText.lora(
          26,
          34,
          FontWeight.w600,
          color: ChapterColors.onPrimaryContainer,
        ),
      ),
    );
  }
}
