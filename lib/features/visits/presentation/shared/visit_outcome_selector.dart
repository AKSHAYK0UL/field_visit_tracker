import 'package:flutter/material.dart';

import '../../domain/entities/visit.dart';

class VisitOutcomeSelector extends StatelessWidget {
  const VisitOutcomeSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.validator,
  });

  final VisitOutcome? value;
  final ValueChanged<VisitOutcome?> onChanged;
  final String? Function(VisitOutcome?)? validator;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<VisitOutcome>(
      value: value,
      isExpanded: true,
      decoration: const InputDecoration(hintText: 'Select visit outcome'),
      items: VisitOutcome.values
          .map(
            (outcome) => DropdownMenuItem(
              value: outcome,
              child: Text(outcome.label),
            ),
          )
          .toList(growable: false),
      onChanged: onChanged,
      validator: validator,
    );
  }
}
