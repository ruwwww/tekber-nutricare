// Dibuat oleh Fauzan Azura NRP 5026241161
import 'package:flutter/material.dart';

import '../../core/design_tokens.dart';

// Foto profil sementara (nanti diganti dengan profiles.foto_url).
const String avatarUser = 'assets/images/common/avatar_user.jpg';

class UserAvatar extends StatelessWidget {
  final VoidCallback? onTap;

  const UserAvatar({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: NutriCareColors.border.withValues(alpha: 0.6),
            width: 2,
          ),
          image: const DecorationImage(
            image: AssetImage(avatarUser),
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}
