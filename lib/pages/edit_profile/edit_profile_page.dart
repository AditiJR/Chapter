import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../blocs/authentication/authentication_bloc.dart';
import '../../model/user_profile.dart';
import '../../repositories/authentication/authentication_repository.dart';
import '../../repositories/users/user_repository.dart';
import '../../theme/theme.dart';
import '../../utilities/guarded.dart';
import '../../widgets/chapter_button.dart';
import '../../widgets/chapter_text_field.dart';
import '../../widgets/chapter_top_bar.dart';
import '../../widgets/profile_photo.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _bio = TextEditingController();

  UserProfile? _profile;
  Uint8List? _photo;
  bool _loading = true;
  bool _saving = false;
  bool _photoBusy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final user = context.read<AuthenticationBloc>().user!;
    UserProfile? profile;
    try {
      profile = await context.read<UserRepository>().getProfile(user.uid);
    } catch (_) {}
    profile ??= UserProfile.fromUser(user);
    if (!mounted) return;
    _profile = profile;
    _photo = profile.photo;
    _name.text = profile.displayName;
    _username.text = profile.username;
    _bio.text = profile.bio;
    setState(() => _loading = false);
  }

  /// Opens Android's photo picker (it hands the app only the chosen photo, so
  /// no gallery permission is needed) and saves a small copy as the photo.
  Future<void> _pickPhoto() async {
    if (_photoBusy) return;
    final users = context.read<UserRepository>();
    final uid = context.read<AuthenticationBloc>().user!.uid;
    setState(() => _photoBusy = true);
    await guarded(context, () async {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 320,
        maxHeight: 320,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (mounted) setState(() => _photo = bytes);
      await users.setPhoto(uid, bytes);
    });
    if (mounted) setState(() => _photoBusy = false);
  }

  Future<void> _removePhoto() async {
    if (_photoBusy) return;
    final users = context.read<UserRepository>();
    final uid = context.read<AuthenticationBloc>().user!.uid;
    setState(() {
      _photoBusy = true;
      _photo = null;
    });
    await guarded(context, () => users.setPhoto(uid, null));
    if (mounted) setState(() => _photoBusy = false);
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final username = _username.text
        .trim()
        .replaceAll('@', '')
        .replaceAll(' ', '')
        .toLowerCase();
    if (name.isEmpty || username.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name and username cannot be empty.')),
      );
      return;
    }
    final users = context.read<UserRepository>();
    final auth = context.read<AuthenticationRepository>();
    final router = GoRouter.of(context);
    setState(() => _saving = true);
    var saved = false;
    await guarded(context, () async {
      await users.updateProfile(
        _profile!.copyWith(
          displayName: name,
          username: username,
          bio: _bio.text.trim(),
        ),
      );
      await auth.updateDisplayName(name);
      saved = true;
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved) router.pop();
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _bio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const ChapterTopBar(title: 'Edit profile'),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap: _photoBusy ? null : _pickPhoto,
                            child: SizedBox(
                              width: 96,
                              height: 96,
                              child: Stack(
                                children: [
                                  ProfilePhoto(
                                    initial: _profile?.initial ?? '?',
                                    photo: _photo,
                                  ),
                                  Positioned(
                                    right: 0,
                                    bottom: 0,
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: const BoxDecoration(
                                        color: ChapterColors.primary,
                                        shape: BoxShape.circle,
                                      ),
                                      child: _photoBusy
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: ChapterColors.onPrimary,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.photo_camera,
                                              size: 16,
                                              color: ChapterColors.onPrimary,
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              TextButton(
                                onPressed: _photoBusy ? null : _pickPhoto,
                                child: Text(
                                  _photo == null ? 'Add photo' : 'Change photo',
                                ),
                              ),
                              if (_photo != null)
                                TextButton(
                                  onPressed: _photoBusy ? null : _removePhoto,
                                  child: const Text('Remove'),
                                ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          ChapterTextField(
                            label: 'Display name',
                            controller: _name,
                          ),
                          const SizedBox(height: 14),
                          ChapterTextField(
                            label: 'Username',
                            controller: _username,
                          ),
                          const SizedBox(height: 14),
                          ChapterTextField(label: 'Bio', controller: _bio),
                        ],
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: ChapterButton(
                label: _saving ? 'Saving…' : 'Save changes',
                onPressed: _loading || _saving ? null : _save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
