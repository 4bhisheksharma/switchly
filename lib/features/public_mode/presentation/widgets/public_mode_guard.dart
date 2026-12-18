// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../bloc/public_mode_bloc.dart';

/// Whether Public Mode currently hides the tool [tileId]. Rebuilds [context] when it changes.
bool isHiddenByPublicMode(BuildContext context, String tileId) => context.select(
      (PublicModeBloc b) => b.state.active && b.state.config.hiddenTiles.contains(tileId),
    );

/// Replaces [child] with a short notice while Public Mode hides the tool [tileId].
class PublicModeGuard extends StatelessWidget {
  const PublicModeGuard({super.key, required this.tileId, required this.child});

  final String tileId;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!isHiddenByPublicMode(context, tileId)) return child;

    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Symbols.shield_person_rounded, size: 48, color: theme.colorScheme.primary),
              const SizedBox(height: 16),
              Text('Hidden by Public Mode', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                'End Public Mode to open this again.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
