import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/adaptive_dialog.dart';
import '../../domain/entities/visit.dart';
import '../bloc/visit_bloc.dart';
import '../bloc/visit_event.dart';
import 'sync_status_indicator.dart';

class VisitCard extends StatefulWidget {
  const VisitCard({super.key, required this.visit});
  final Visit visit;

  @override
  State<VisitCard> createState() => _VisitCardState();
}

class _VisitCardState extends State<VisitCard> {
  @override
  Widget build(BuildContext context) {
    final time = DateFormat('h:mm a').format(widget.visit.createdAt.toLocal());
    final date = DateFormat('d MMM yyyy').format(widget.visit.createdAt.toLocal());
    final colorScheme = Theme.of(context).colorScheme;
    final note = widget.visit.note;
    final hasNote = note != null && note.isNotEmpty;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppDimensions.paddingMedium,
          AppDimensions.paddingMedium,
          8,
          AppDimensions.paddingMedium,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            //  Shop name + action buttons 
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    widget.visit.shopName,
                    style: AppTextStyles.title.copyWith(color: colorScheme.onSurface),
                  ),
                ),
                SyncStatusIndicator(status: widget.visit.syncStatus),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  tooltip: 'Edit visit',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => context.push('/edit-visit', extra: widget.visit),
                ),
                IconButton(
                  icon: Icon(Icons.delete_outline,
                      size: 18, color: colorScheme.error),
                  tooltip: 'Delete visit',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _confirmDelete(context),
                ),
              ],
            ),
            const SizedBox(height: 9),

            // Outcome 
            Row(
              children: [
                Icon(Icons.flag_outlined, size: 15, color: colorScheme.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(widget.visit.outcome.label,
                      style: AppTextStyles.bodyEmphasis),
                ),
              ],
            ),

            // Note with expand/collapse 
            if (hasNote) ...[
              const SizedBox(height: 9),
              _ExpandableNote(note: note, colorScheme: colorScheme),
            ],

            //  Shop photo 
            if (widget.visit.photoPath != null) ...[
              const SizedBox(height: 10),
              _ExpandablePhoto(photoPath: widget.visit.photoPath!),
            ],

            const SizedBox(height: 12),

            //  Timestamp 
            Row(
              children: [
                Icon(Icons.schedule_outlined,
                    size: 14, color: colorScheme.onSurfaceVariant),
                const SizedBox(width: 5),
                Text(
                  '$time · $date',
                  style: AppTextStyles.caption
                      .copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showAdaptiveConfirm(
      context,
      title: 'Delete visit',
      message:
          'Remove the visit to "${widget.visit.shopName}"? This cannot be undone.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (confirmed && context.mounted) {
      context.read<VisitBloc>().add(DeleteVisitRequested(widget.visit.id));
    }
  }
}

// Expandable note widget


class _ExpandableNote extends StatefulWidget {
  const _ExpandableNote({required this.note, required this.colorScheme});
  final String note;
  final ColorScheme colorScheme;

  @override
  State<_ExpandableNote> createState() => _ExpandableNoteState();
}

class _ExpandableNoteState extends State<_ExpandableNote> {
  bool _expanded = false;
  // Tri-state: null = not yet determined, false = fits, true = overflows
  bool? _overflows;

  TextStyle get _noteStyle =>
      AppTextStyles.body.copyWith(color: widget.colorScheme.onSurfaceVariant);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: _expanded
              //  Expanded: full text
              ? Text(widget.note, style: _noteStyle)
              // Collapsed: 2-line clamp with overflow detection 
              : _OverflowDetector(
                  maxLines: 2,
                  style: _noteStyle,
                  text: widget.note,
                  onOverflowDetermined: (overflows) {
                    if (_overflows != overflows) {
                      // Schedule after build so we don't setState mid-build
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) setState(() => _overflows = overflows);
                      });
                    }
                  },
                ),
        ),
        // Show the toggle only when overflow is confirmed
        if (_overflows == true) ...[
          const SizedBox(height: 4),
          GestureDetector(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Text(
              _expanded ? 'Show less' : 'Show more',
              style: AppTextStyles.caption.copyWith(
                color: widget.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// Overflow detector  renders clamped text and reports whether it clipped


class _OverflowDetector extends SingleChildRenderObjectWidget {
  const _OverflowDetector({
    required this.text,
    required this.style,
    required this.maxLines,
    required this.onOverflowDetermined,
  });

  final String text;
  final TextStyle style;
  final int maxLines;
  final void Function(bool overflows) onOverflowDetermined;

  @override
  RenderObject createRenderObject(BuildContext context) {
   
    final dir = Directionality.of(context);
    return _RenderOverflowDetector(
      text: text,
      style: style,
      maxLines: maxLines,
      textDirection: dir,
      onOverflowDetermined: onOverflowDetermined,
    );
  }

  @override
  void updateRenderObject(
      BuildContext context, _RenderOverflowDetector renderObject) {
    renderObject
      ..text = text
      ..style = style
      ..maxLines = maxLines
      ..onOverflowDetermined = onOverflowDetermined;
  }
}

class _RenderOverflowDetector extends RenderBox {
  _RenderOverflowDetector({
    required String text,
    required TextStyle style,
    required int maxLines,
    required TextDirection textDirection,
    required void Function(bool) onOverflowDetermined,
  })  : _onOverflowDetermined = onOverflowDetermined,
        _painter = TextPainter(
          textDirection: textDirection,
          maxLines: maxLines,
        ) {
    _painter.text = TextSpan(text: text, style: style);
  }

  final TextPainter _painter;
  void Function(bool) _onOverflowDetermined;

  set text(String value) {
    if (_painter.text?.toPlainText() == value) return;
    _painter.text = TextSpan(
        text: value, style: (_painter.text as TextSpan?)?.style);
    markNeedsLayout();
  }

  set style(TextStyle value) {
    final current = (_painter.text as TextSpan?)?.style;
    if (current == value) return;
    _painter.text = TextSpan(
        text: (_painter.text as TextSpan?)?.text, style: value);
    markNeedsLayout();
  }

  set maxLines(int value) {
    if (_painter.maxLines == value) return;
    _painter.maxLines = value;
    markNeedsLayout();
  }

  set onOverflowDetermined(void Function(bool) value) {
    _onOverflowDetermined = value;
  }

  @override
  void performLayout() {
    _painter.layout(maxWidth: constraints.maxWidth);
    final didOverflow = _painter.didExceedMaxLines;
    size = constraints.constrain(Size(_painter.width, _painter.height));
    // Report after layout is complete
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => _onOverflowDetermined(didOverflow));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    _painter.paint(context.canvas, offset);
  }
}

// Expandable photo shows a camera icon row expands to full image on tap

class _ExpandablePhoto extends StatefulWidget {
  const _ExpandablePhoto({required this.photoPath});
  final String photoPath;

  @override
  State<_ExpandablePhoto> createState() => _ExpandablePhotoState();
}

class _ExpandablePhotoState extends State<_ExpandablePhoto> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tap row 
        GestureDetector(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Row(
            children: [
              Icon(Icons.camera_alt_outlined,
                  size: 15, color: colorScheme.primary),
              const SizedBox(width: 6),
              Text(
                _expanded ? 'Hide photo' : 'View photo',
                style: AppTextStyles.caption.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                _expanded
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: colorScheme.primary,
              ),
            ],
          ),
        ),

        //  Expandable image 
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: _expanded
              ? Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: ClipRRect(
                    borderRadius:
                        BorderRadius.circular(AppDimensions.radiusSmall),
                    child: Image.file(
                      File(widget.photoPath),
                      width: double.infinity,
                      height: 200,
                      fit: BoxFit.cover,
                      errorBuilder: (context, _, __) => Container(
                        height: 60,
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(
                              AppDimensions.radiusSmall),
                        ),
                        child: Center(
                          child: Icon(Icons.broken_image_outlined,
                              color: colorScheme.onSurfaceVariant),
                        ),
                      ),
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}
