import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../blocs/authentication/authentication_bloc.dart';
import '../blocs/library/library_cubit.dart';
import '../navigation/my_navigator_route.dart';
import '../repositories/users/user_repository.dart';

/// Free accounts can make this many custom shelves; Premium has no limit.
const freeCustomShelves = 5;

/// How many books a Top list can hold.
const freeTopBooks = 5;
const premiumTopBooks = 10;

/// Whether the signed-in user currently has Premium (false if unknown).
Future<bool> isPremiumNow(BuildContext context) async {
  final uid = context.read<AuthenticationBloc>().user?.uid;
  if (uid == null) return false;
  try {
    return (await context.read<UserRepository>().getProfile(uid))?.isPremium ??
        false;
  } catch (_) {
    return false;
  }
}

/// Size of the user's Top list: 5 for free, 10 for Premium.
Future<int> topLimitNow(BuildContext context) async =>
    await isPremiumNow(context) ? premiumTopBooks : freeTopBooks;

/// Snackbar with an Upgrade button that opens the Premium page.
void showUpgradePrompt(BuildContext context, String message) {
  final router = GoRouter.of(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        action: SnackBarAction(
          label: 'Upgrade',
          onPressed: () => router.push(MyNavigatorRoute.premium.path),
        ),
      ),
    );
}

/// True if the user may create another shelf. Otherwise tells them about
/// Premium and returns false.
Future<bool> canCreateShelf(BuildContext context) async {
  final state = context.read<LibraryCubit>().state;
  if (state is! LibraryLoaded) return false;
  final custom = state.shelves.where((s) => !s.isDefault).length;
  if (custom < freeCustomShelves) return true;
  if (await isPremiumNow(context)) return true;
  if (!context.mounted) return false;
  showUpgradePrompt(
    context,
    'Free accounts can have $freeCustomShelves custom shelves. '
    'Premium has no limit.',
  );
  return false;
}
