import 'package:flutter/material.dart';
import '../utils/formatters.dart';

/// Keep endpoint labels outside fl_chart's fixed-height title boxes.
class ChartDateRange extends StatelessWidget {
  const ChartDateRange(this.first, this.last, {super.key});
  final DateTime first;
  final DateTime last;

  @override
  Widget build(BuildContext context) {
    final sameDay = DateUtils.isSameDay(first, last);
    final style = Theme.of(context).textTheme.labelMedium!.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    String label(DateTime date) => first.year != last.year
        ? Formatters.date(date)
        : Formatters.dayMonth(date);
    final middle = first.add(last.difference(first) ~/ 2);
    final firstTime = Formatters.time(first);
    final lastTime = Formatters.time(last);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide =
              constraints.maxWidth >=
              MediaQuery.textScalerOf(context).scale(12) * 36;
          return Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            children: [
              Text(label(first), style: style),
              if (sameDay && firstTime != lastTime)
                Text('$firstTime–$lastTime', style: style),
              if (wide &&
                  !DateUtils.isSameDay(first, middle) &&
                  !DateUtils.isSameDay(middle, last))
                Text(label(middle), style: style),
              if (!sameDay) Text(label(last), style: style),
            ],
          );
        },
      ),
    );
  }
}
