// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:flutter_bloc/flutter_bloc.dart';

// Project imports:
import 'package:comics_db_app/core/app_colors.dart';
import 'package:comics_db_app/domain/blocs/auth/auth_view_cubit_state.dart';
import 'package:comics_db_app/ui/widgets/auth/auth_view_cubit.dart';

class GuestAuthButtonWidget extends StatelessWidget {
  const GuestAuthButtonWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<AuthViewCubit>();
    final isGuestAuthInProgress = cubit.state is AuthGuestProgressState;
    onPressed() {
      cubit.guestAuth();
    }

    final child = isGuestAuthInProgress
        ? const SizedBox(
            width: 15,
            height: 15,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Text('Guest login');
    return ElevatedButton(
      onPressed: isGuestAuthInProgress ? null : onPressed,
      style: ElevatedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: AppColors.buttonFont,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      child: child,
    );
  }
}
