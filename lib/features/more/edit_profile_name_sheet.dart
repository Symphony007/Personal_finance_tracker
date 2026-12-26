import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the shared profile-name edit sheet and persists the trimmed name.
Future<void> showEditProfileNameSheet(
  BuildContext context,
  WidgetRef ref,
  String currentName,
) async {
  final updatedName = await showKoshyaSheet<String>(
    context,
    builder: (_) => _EditProfileNameSheet(initialName: currentName),
  );
  if (updatedName != null) {
    await ref.read(profileNameProvider.notifier).setName(updatedName);
  }
}

class _EditProfileNameSheet extends StatefulWidget {
  const _EditProfileNameSheet({required this.initialName});

  final String initialName;

  @override
  State<_EditProfileNameSheet> createState() => _EditProfileNameSheetState();
}

class _EditProfileNameSheetState extends State<_EditProfileNameSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final displayName = _controller.text.trim();
    return KSheet(
      onClose: () => Navigator.of(context).pop(),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            KSpace.xl,
            KSpace.xs,
            KSpace.xl,
            KSpace.xxl + viewInsetsBottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Your name',
                    style: KText.sectionTitle.copyWith(color: p.ink),
                  ),
                ),
                const SizedBox(height: KSpace.lg),
                Center(
                  child: KGlassAvatar(
                    name: displayName,
                    size: KGlassMetrics.avatarMore,
                  ),
                ),
                const SizedBox(height: KSpace.lg),
                KTextField(
                  label: 'Your name',
                  hintText: 'e.g. Aarav',
                  hideLabel: true,
                  controller: _controller,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _save(),
                ),
                const SizedBox(height: KSpace.lg),
                KButton(label: 'Save', fullWidth: true, onPressed: _save),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
