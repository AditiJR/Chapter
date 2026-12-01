import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../blocs/authentication/authentication_bloc.dart';
import '../../blocs/library/library_cubit.dart';
import '../../navigation/book_navigation.dart';

import '../../navigation/my_navigator_route.dart';
import '../../model/book.dart';
import '../../model/user_profile.dart';
import '../../repositories/social/social_repository.dart';
import '../../repositories/users/user_repository.dart';
import '../../theme/theme.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/chapter_button.dart';
import '../../widgets/circle_icon_button.dart';
import '../../widgets/premium_badge.dart';
import '../../widgets/premium_builder.dart';
import '../../widgets/profile_photo.dart';
import '../../widgets/section_header.dart';
import '../../widgets/shelf_card.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthenticationBloc>().user;
    final library = context.watch<LibraryCubit>().state;
    final books = library is LibraryLoaded ? library.books.length : 0;
    final topFive = library is LibraryLoaded ? library.topFive : const <Book>[];
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Profile', style: ChapterText.headlineMedium),
                ),
                CircleIconButton(
                  icon: 'assets/icons/settings.svg',
                  onTap: () => context.push(MyNavigatorRoute.settings.path),
                ),
              ],
            ),
            const SizedBox(height: 14),
            StreamBuilder<UserProfile?>(
              stream: user == null
                  ? null
                  : context.read<UserRepository>().watchProfile(user.uid),
              builder: (context, snap) {
                final profile = snap.data;
                final name = (profile?.displayName.trim().isNotEmpty ?? false)
                    ? profile!.displayName.split(' ').first
                    : (user?.firstName ?? '');
                final handle = profile?.handle ?? user?.handle ?? '';
                return Column(
                  children: [
                    ProfilePhoto(
                      initial: profile?.initial ?? user?.initial ?? '?',
                      photo: profile?.photo,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(name, style: ChapterText.headlineMedium),
                        if (profile?.isPremium ?? false) ...[
                          const SizedBox(width: 8),
                          const PremiumBadge(size: 24),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$handle · reading since Oct 2026',
                      style: ChapterText.bodyMedium,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  _Stat(value: '$books', label: 'Books'),
                  StreamBuilder<Set<String>>(
                    stream: user == null
                        ? null
                        : context.read<SocialRepository>().watchFollowers(
                            user.uid,
                          ),
                    builder: (context, s) => _Stat(
                      value: '${(s.data ?? const {}).length}',
                      label: 'Followers',
                    ),
                  ),
                  StreamBuilder<Set<String>>(
                    stream: user == null
                        ? null
                        : context.read<SocialRepository>().watchFollowing(
                            user.uid,
                          ),
                    builder: (context, s) => _Stat(
                      value: '${(s.data ?? const {}).length}',
                      label: 'Following',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ChapterButton(
              label: 'Edit profile',
              type: ChapterButtonType.tonal,
              onPressed: () => context.push(MyNavigatorRoute.editProfile.path),
            ),
            const SizedBox(height: 14),
            PremiumBuilder(
              builder: (context, premium) {
                // Two rows of five once the list goes past five (Premium).
                final slots = premium || topFive.length > 5 ? 10 : 5;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHeader(
                      title: 'Top $slots',
                      action: 'Edit',
                      onAction: () =>
                          context.push(MyNavigatorRoute.editTopFive.path),
                    ),
                    const SizedBox(height: 14),
                    for (var r = 0; r < slots; r += 5) ...[
                      if (r > 0) const SizedBox(height: 8),
                      Row(
                        children: [
                          for (var i = r; i < r + 5; i++) ...[
                            if (i > r) const SizedBox(width: 8),
                            Expanded(
                              child: AspectRatio(
                                aspectRatio: 61 / 92,
                                child: i < topFive.length
                                    ? GestureDetector(
                                        onTap: () =>
                                            context.openBook(topFive[i]),
                                        child: LayoutBuilder(
                                          builder: (context, c) => BookCover(
                                            color: topFive[i].coverColor,
                                            imageUrl: topFive[i].coverUrl,
                                            width: c.maxWidth,
                                            height: c.maxHeight,
                                          ),
                                        ),
                                      )
                                    : DecoratedBox(
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                            color: ChapterColors.outlineVariant,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                );
              },
            ),
            if (library is LibraryLoaded) ...[
              const SizedBox(height: 18),
              SectionHeader(
                title: 'Shelves',
                onAction: () => context.go(MyNavigatorRoute.library.path),
              ),
              const SizedBox(height: 14),
              for (var i = 0; i < library.shelves.length; i += 2) ...[
                Row(
                  children: [
                    for (var j = i; j < i + 2; j++) ...[
                      if (j > i) const SizedBox(width: 12),
                      Expanded(
                        child: j < library.shelves.length
                            ? ShelfCard(
                                name: library.shelves[j].name,
                                cover: library.shelves[j].cover,
                                count:
                                    '${library.booksOn(library.shelves[j].id).length} ${library.booksOn(library.shelves[j].id).length == 1 ? 'book' : 'books'}',
                                onTap: () => context.go(
                                  '${MyNavigatorRoute.library.path}/shelf/${Uri.encodeComponent(library.shelves[j].id)}',
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
              ],
            ],
            const SizedBox(height: 14),
            PremiumBuilder(
              builder: (context, premium) => Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: ChapterColors.tertiaryContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    SvgPicture.asset(
                      'assets/icons/crown_banner.svg',
                      width: 28,
                      height: 28,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Chapter Premium',
                            style: ChapterText.titleMedium.copyWith(
                              color: ChapterColors.onTertiaryContainer,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            premium
                                ? 'Premium is active'
                                : 'Custom covers, unlimited shelves, Top 10',
                            style: ChapterText.bodySmall.copyWith(
                              color: ChapterColors.onTertiaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!premium) ...[
                      const SizedBox(width: 14),
                      Material(
                        color: ChapterColors.tertiary,
                        borderRadius: BorderRadius.circular(18),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () =>
                              context.push(MyNavigatorRoute.premium.path),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            child: Text(
                              'Upgrade',
                              style: ChapterText.labelLarge.copyWith(
                                color: ChapterColors.onPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: ChapterText.titleLarge),
          Text(label, style: ChapterText.bodySmall),
        ],
      ),
    );
  }
}
