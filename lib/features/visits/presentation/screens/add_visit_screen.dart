import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/adaptive_loading_indicator.dart';
import '../../domain/entities/visit.dart';
import '../bloc/visit_bloc.dart';
import '../bloc/visit_event.dart';
import '../bloc/visit_state.dart';
import '../shared/visit_outcome_selector.dart';

class AddVisitScreen extends StatefulWidget {
  const AddVisitScreen({super.key});

  @override
  State<AddVisitScreen> createState() => _AddVisitScreenState();
}

class _AddVisitScreenState extends State<AddVisitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shopNameController = TextEditingController();
  final _noteController = TextEditingController();
  VisitOutcome? _selectedOutcome;
  String? _photoPath;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<VisitBloc>().add(const VisitMessagesCleared());
    });
  }

  @override
  void dispose() {
    _shopNameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
      preferredCameraDevice: CameraDevice.rear,
    );
    if (picked != null && mounted) {
      setState(() => _photoPath = picked.path);
    }
  }

  void _removePhoto() => setState(() => _photoPath = null);

  @override
  Widget build(BuildContext context) {
    return BlocListener<VisitBloc, VisitState>(
      listenWhen: (previous, current) =>
          previous.saveCompleted != current.saveCompleted ||
          previous.errorMessage != current.errorMessage,
      listener: (context, state) {
        if (state.saveCompleted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(const SnackBar(
                content: Text(
                    'Visit saved locally. Sync will continue in the background.')));
          context.pop();
        } else if (state.errorMessage != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.errorMessage!)));
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Add visit')),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(AppDimensions.paddingMedium),
              children: [
                Text('Record a shop visit', style: AppTextStyles.heading),
                const SizedBox(height: 8),
                Text(
                  'Your visit is saved on this device first. You can sync it whenever a connection is available.',
                  style: AppTextStyles.body.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 28),
                const _FieldLabel('Shop name', required: true),
                TextFormField(
                  controller: _shopNameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: 'Enter shop name',
                    prefixIcon: Icon(Icons.storefront_outlined),
                  ),
                  validator: (value) =>
                      (value == null || value.trim().isEmpty)
                          ? 'Shop name is required'
                          : null,
                ),
                const SizedBox(height: 22),
                const _FieldLabel('Visit outcome', required: true),
                VisitOutcomeSelector(
                  value: _selectedOutcome,
                  onChanged: (value) =>
                      setState(() => _selectedOutcome = value),
                  validator: (value) =>
                      value == null ? 'Select an outcome' : null,
                ),
                const SizedBox(height: 22),
                const _FieldLabel('Note'),
                TextFormField(
                  controller: _noteController,
                  minLines: 3,
                  maxLines: 5,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Add any useful details (optional)',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 22),
                const _FieldLabel('Shop photo', required: true),
                _PhotoPicker(
                  photoPath: _photoPath,
                  onTake: _pickPhoto,
                  onRemove: _removePhoto,
                ),
                const SizedBox(height: 30),
                BlocBuilder<VisitBloc, VisitState>(
                  buildWhen: (p, c) => p.isSaving != c.isSaving,
                  builder: (context, state) => FilledButton.icon(
                    onPressed: state.isSaving ? null : _saveVisit,
                    icon: state.isSaving
                        ? const AdaptiveLoadingIndicator(size: 18)
                        : const Icon(Icons.save_outlined),
                    label: Text(
                        state.isSaving ? 'Saving locally…' : 'Save visit'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _saveVisit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (_photoPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please take a photo of the shop.')),
      );
      return;
    }
    final outcome = _selectedOutcome;
    if (outcome == null) return;
    context.read<VisitBloc>().add(
          CreateVisitRequested(
            shopName: _shopNameController.text.trim(),
            outcome: outcome,
            note: _noteController.text.trim(),
            photoPath: _photoPath,
          ),
        );
  }
}

// ---------------------------------------------------------------------------
// EditVisitScreen reuses the same photo picker
// ---------------------------------------------------------------------------

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label, {this.required = false});
  final String label;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(label, style: AppTextStyles.bodyEmphasis),
          if (required) ...[
            const SizedBox(width: 3),
            Text('*',
                style: AppTextStyles.bodyEmphasis
                    .copyWith(color: Theme.of(context).colorScheme.error)),
          ],
        ],
      ),
    );
  }
}

// Reusable photo picker widget

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({
    required this.photoPath,
    required this.onTake,
    required this.onRemove,
  });

  final String? photoPath;
  final VoidCallback onTake;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (photoPath == null) {
      return OutlinedButton.icon(
        onPressed: onTake,
        icon: const Icon(Icons.camera_alt_outlined),
        label: const Text('Take photo'),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, 52),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          child: Image.file(
            File(photoPath!),
            width: double.infinity,
            height: 220,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onTake,
                icon: const Icon(Icons.camera_alt_outlined, size: 18),
                label: const Text('Retake'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onRemove,
                icon: Icon(Icons.delete_outline,
                    size: 18, color: colorScheme.error),
                label:
                    Text('Remove', style: TextStyle(color: colorScheme.error)),
                style: OutlinedButton.styleFrom(
                    side: BorderSide(color: colorScheme.error)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
