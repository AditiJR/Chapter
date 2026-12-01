import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/theme.dart';

/// Small gold crown shown next to the name of a Premium reader.
class PremiumBadge extends StatelessWidget {
  const PremiumBadge({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.2),
      decoration: const BoxDecoration(
        color: ChapterColors.tertiaryContainer,
        shape: BoxShape.circle,
      ),
      child: SvgPicture.asset('assets/icons/crown.svg'),
    );
  }
}
