import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/authentication/authentication_bloc.dart';
import '../model/user_profile.dart';
import '../repositories/users/user_repository.dart';

/// Rebuilds with whether the signed-in user currently has Premium.
class PremiumBuilder extends StatelessWidget {
  const PremiumBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, bool premium) builder;

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthenticationBloc>().user;
    return StreamBuilder<UserProfile?>(
      stream: user == null
          ? null
          : context.read<UserRepository>().watchProfile(user.uid),
      builder: (context, snap) =>
          builder(context, snap.data?.isPremium ?? false),
    );
  }
}
