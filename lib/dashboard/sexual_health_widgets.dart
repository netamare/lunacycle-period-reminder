import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'sexual_health_models.dart';

/// Shared style and small widgets for the sexual health screens.
const shRose = Color(0xFFCE789D);
const shPlum = Color(0xFF755B88);
const shInk = Color(0xFF49364F);
const shMuted = Color(0xFF8C7C90);
const shCardGradient = [Color(0xFFF3EFFA), Color(0xFFFFFCFD)];
const shPinkGradient = [Color(0xFFFFF0F4), Color(0xFFFFFCFD)];

class ShCard extends StatelessWidget {
  const ShCard({
    super.key,
    required this.child,
    this.gradient = shCardGradient,
    this.padding = const EdgeInsets.all(14),
  });
  final Widget child;
  final List<Color> gradient;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: gradient,
      ),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white),
      boxShadow: [
        BoxShadow(
          color: shPlum.withValues(alpha: .05),
          blurRadius: 14,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: child,
  );
}

/// A collapsible form section. Each section can be skipped by leaving it empty.
class ShSection extends StatelessWidget {
  const ShSection({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.initiallyExpanded = false,
  });
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: shPlum.withValues(alpha: .10)),
      boxShadow: [
        BoxShadow(
          color: shPlum.withValues(alpha: .04),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        tilePadding: const EdgeInsets.symmetric(horizontal: 14),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        iconColor: shPlum,
        collapsedIconColor: shMuted,
        title: Text(
          title,
          style: const TextStyle(
            color: shInk,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          subtitle ?? 'Optional · tap to open',
          style: const TextStyle(color: shMuted, fontSize: 10),
        ),
        children: children,
      ),
    ),
  );
}

class ShLabel extends StatelessWidget {
  const ShLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 5),
    child: Text(
      text,
      style: const TextStyle(
        color: shMuted,
        fontSize: 10,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// Yes / No / Prefer not to say. Tapping the selected choice clears it.
class ShTriChoice extends StatelessWidget {
  const ShTriChoice({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.skipLabel = 'Not saying',
  });
  final String label;
  final bool? value;
  final ValueChanged<bool?> onChanged;
  final String skipLabel;

  @override
  Widget build(BuildContext context) {
    final selected = value == null ? <String>{} : {value! ? 'yes' : 'no'};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ShLabel(label),
        SegmentedButton<String>(
          emptySelectionAllowed: true,
          showSelectedIcon: false,
          segments: [
            const ButtonSegment(value: 'yes', label: Text('Yes')),
            const ButtonSegment(value: 'no', label: Text('No')),
            ButtonSegment(value: 'skip', label: Text(skipLabel)),
          ],
          selected: selected,
          onSelectionChanged: (choice) {
            if (choice.isEmpty) {
              onChanged(null);
              return;
            }
            switch (choice.first) {
              case 'yes':
                onChanged(true);
              case 'no':
                onChanged(false);
              default:
                onChanged(null);
            }
          },
          style: const ButtonStyle(
            visualDensity: VisualDensity.compact,
            textStyle: WidgetStatePropertyAll(
              TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}

/// A 1 to 10 slider that stays unset until the user taps Set.
class ShRating extends StatelessWidget {
  const ShRating({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: shMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (value == null)
              TextButton(
                onPressed: () => onChanged(5),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('Set', style: TextStyle(fontSize: 11)),
              )
            else ...[
              Text(
                '$value / 10',
                style: const TextStyle(
                  color: shInk,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              TextButton(
                onPressed: () => onChanged(null),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('Clear', style: TextStyle(fontSize: 11)),
              ),
            ],
          ],
        ),
        if (value != null)
          Slider(
            value: value!.toDouble(),
            min: 1,
            max: 10,
            divisions: 9,
            label: '$value',
            activeColor: shPlum,
            onChanged: (v) => onChanged(v.round()),
          ),
      ],
    );
  }
}

class ShChipSelect extends StatelessWidget {
  const ShChipSelect({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });
  final Map<String, String> options;
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final entry in options.entries)
        FilterChip(
          label: Text(entry.value, style: const TextStyle(fontSize: 10)),
          selected: selected.contains(entry.key),
          visualDensity: VisualDensity.compact,
          onSelected: (isSelected) {
            final next = Set<String>.from(selected);
            if (isSelected) {
              next.add(entry.key);
            } else {
              next.remove(entry.key);
            }
            onChanged(next);
          },
        ),
    ],
  );
}

class ShDateField extends StatelessWidget {
  const ShDateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.allowClear = true,
  });
  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final bool allowClear;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: shMuted, fontSize: 10),
          ),
        ),
        Text(
          value == null ? 'Not set' : DateFormat.yMMMd().format(value!),
          style: const TextStyle(
            color: shInk,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: 'Choose date',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.event_outlined, size: 18, color: shPlum),
          onPressed: () async {
            final now = DateTime.now();
            final picked = await showDatePicker(
              context: context,
              initialDate: value ?? now,
              firstDate: DateTime(now.year - 5),
              lastDate: DateTime(now.year + 2),
            );
            if (picked != null) onChanged(picked);
          },
        ),
        if (allowClear && value != null)
          IconButton(
            tooltip: 'Clear date',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close_rounded, size: 18, color: shMuted),
            onPressed: () => onChanged(null),
          ),
      ],
    ),
  );
}

class ShRow extends StatelessWidget {
  const ShRow(this.label, this.value, {super.key});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: const TextStyle(color: shMuted, fontSize: 10),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: shInk,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

class ShBarRow extends StatelessWidget {
  const ShBarRow({
    super.key,
    required this.label,
    required this.value,
    required this.max,
    this.color = shRose,
  });
  final String label;
  final int value;
  final int max;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: shInk, fontSize: 10),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: max <= 0 ? 0 : value / max,
              minHeight: 7,
              backgroundColor: const Color(0xFFF2ECF4),
              color: color,
            ),
          ),
        ),
        const SizedBox(width: 7),
        SizedBox(
          width: 24,
          child: Text(
            '$value',
            textAlign: TextAlign.end,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

class ShEmpty extends StatelessWidget {
  const ShEmpty(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
    decoration: BoxDecoration(
      color: const Color(0xFFF8F4F9),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(color: shMuted, fontSize: 10, height: 1.45),
    ),
  );
}

class ShNote extends StatelessWidget {
  const ShNote(this.text, {super.key, this.icon = Icons.lock_outline_rounded});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFF8F4F9),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: shPlum),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: shMuted, fontSize: 10, height: 1.45),
          ),
        ),
      ],
    ),
  );
}

/// Urgent-care or support message shown above the check-in form.
class ShAlert extends StatelessWidget {
  const ShAlert({
    super.key,
    required this.text,
    this.urgent = true,
    this.icon = Icons.health_and_safety_outlined,
  });
  final String text;
  final bool urgent;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: urgent ? const Color(0xFFFFF1F3) : const Color(0xFFF3EFFA),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: (urgent ? shRose : shPlum).withValues(alpha: .25),
      ),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: urgent ? shRose : shPlum),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: shInk, fontSize: 11, height: 1.45),
          ),
        ),
      ],
    ),
  );
}

class ShError extends StatelessWidget {
  const ShError(this.message, {super.key, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => ShCard(
    gradient: shPinkGradient,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          message,
          style: const TextStyle(color: shInk, fontSize: 11, height: 1.4),
        ),
        if (onRetry != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
          ),
      ],
    ),
  );
}

String shListText(Iterable<String> values, Map<String, String> labels) {
  if (values.isEmpty) return 'Not set';
  return values.map((v) => shLabel(labels, v)).join(', ');
}
