import 'package:flutter/material.dart';

import '../../controller/paper_pdf_controller.dart';
import '../../core/pdf_types.dart';

/// Built-in live customization sheet letting users switch page animation,
/// spread layout, reading direction, fit mode, and visual reading filter.
class PaperPdfSettingsSheet extends StatelessWidget {
  /// Creates a [PaperPdfSettingsSheet].
  const PaperPdfSettingsSheet({super.key, required this.controller});

  /// Controller updated live by sheet selections.
  final PaperPdfController controller;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final theme = Theme.of(context);
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.dividerColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Reading Experience', style: theme.textTheme.titleLarge),
                const SizedBox(height: 18),
                Text('Page Animation', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: PaperPdfAnimationMode.values
                      .map((mode) {
                        return ChoiceChip(
                          label: Text(_animationLabel(mode)),
                          selected: controller.animationMode == mode,
                          onSelected: (_) => controller.setAnimationMode(mode),
                        );
                      })
                      .toList(growable: false),
                ),
                const SizedBox(height: 18),
                Text('Page Layout', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                SegmentedButton<PaperPdfLayoutMode>(
                  segments: const [
                    ButtonSegment(
                      value: PaperPdfLayoutMode.single,
                      label: Text('Single'),
                      icon: Icon(Icons.crop_portrait_rounded),
                    ),
                    ButtonSegment(
                      value: PaperPdfLayoutMode.auto,
                      label: Text('Auto'),
                      icon: Icon(Icons.devices_rounded),
                    ),
                    ButtonSegment(
                      value: PaperPdfLayoutMode.doubleSpread,
                      label: Text('Spread'),
                      icon: Icon(Icons.menu_book_rounded),
                    ),
                  ],
                  selected: {controller.layoutMode},
                  onSelectionChanged: (sel) =>
                      controller.setLayoutMode(sel.first),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Keep cover page solo'),
                  subtitle: const Text('Display page 1 alone in spread mode'),
                  value: controller.coverPageSingle,
                  onChanged: controller.setCoverPageSingle,
                ),
                const SizedBox(height: 10),
                Text('Reading Direction', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                SegmentedButton<PaperPdfReadingDirection>(
                  segments: const [
                    ButtonSegment(
                      value: PaperPdfReadingDirection.ltr,
                      label: Text('Left to Right'),
                      icon: Icon(Icons.format_textdirection_l_to_r_rounded),
                    ),
                    ButtonSegment(
                      value: PaperPdfReadingDirection.rtl,
                      label: Text('Right to Left'),
                      icon: Icon(Icons.format_textdirection_r_to_l_rounded),
                    ),
                  ],
                  selected: {controller.readingDirection},
                  onSelectionChanged: (sel) =>
                      controller.setReadingDirection(sel.first),
                ),
                if (controller.animationMode ==
                        PaperPdfAnimationMode.continuousScroll ||
                    controller.animationMode ==
                        PaperPdfAnimationMode.slide) ...[
                  const SizedBox(height: 16),
                  Text('Scroll Axis', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  SegmentedButton<PaperPdfScrollAxis>(
                    segments: const [
                      ButtonSegment(
                        value: PaperPdfScrollAxis.vertical,
                        label: Text('Vertical'),
                        icon: Icon(Icons.swap_vert_rounded),
                      ),
                      ButtonSegment(
                        value: PaperPdfScrollAxis.horizontal,
                        label: Text('Horizontal'),
                        icon: Icon(Icons.swap_horiz_rounded),
                      ),
                    ],
                    selected: {controller.scrollAxis},
                    onSelectionChanged: (sel) =>
                        controller.setScrollAxis(sel.first),
                  ),
                ],
                const SizedBox(height: 18),
                Text('Color Theme Filter', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: PaperPdfColorFilterPreset.values
                      .map((preset) {
                        return ChoiceChip(
                          label: Text(_filterLabel(preset)),
                          selected: controller.colorFilterPreset == preset,
                          onSelected: (_) =>
                              controller.setColorFilterPreset(preset),
                        );
                      })
                      .toList(growable: false),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  static String _animationLabel(PaperPdfAnimationMode mode) => switch (mode) {
    PaperPdfAnimationMode.pageCurl => 'Page Curl',
    PaperPdfAnimationMode.bookFlip3D => '3D Flip',
    PaperPdfAnimationMode.slide => 'Slide',
    PaperPdfAnimationMode.fade => 'Fade',
    PaperPdfAnimationMode.continuousScroll => 'Scroll',
    PaperPdfAnimationMode.none => 'Instant',
  };

  static String _filterLabel(PaperPdfColorFilterPreset preset) =>
      switch (preset) {
        PaperPdfColorFilterPreset.normal => 'Normal',
        PaperPdfColorFilterPreset.sepia => 'Sepia',
        PaperPdfColorFilterPreset.warmNight => 'Warm Night',
        PaperPdfColorFilterPreset.darkInvert => 'Dark Invert',
        PaperPdfColorFilterPreset.grayscale => 'Grayscale',
        PaperPdfColorFilterPreset.highContrast => 'High Contrast',
      };
}
