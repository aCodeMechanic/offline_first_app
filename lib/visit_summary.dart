import 'package:flutter/material.dart';

class VisitSummary extends StatelessWidget {
  const VisitSummary({
    super.key,
    required this.day,
    required this.total,
    required this.synced,
  });
  final DateTime day;
  final int total, synced;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final large =
        MediaQuery.textScalerOf(context).scale(16) > 19 ||
        MediaQuery.sizeOf(context).width < 360;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff074b47), Color(0xff087267)],
        ),
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            MaterialLocalizations.of(context).formatFullDate(day),
            style: text.labelLarge?.copyWith(color: const Color(0xffb9f3df)),
          ),
          const SizedBox(height: 4),
          Text(
            "Today's visits",
            style: text.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 20),
          Flex(
            direction: large ? Axis.vertical : Axis.horizontal,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (count, label, icon) in [
                (total, 'Total', Icons.storefront_outlined),
                (synced, 'Synced', Icons.cloud_done_outlined),
                (total - synced, 'Waiting', Icons.schedule_rounded),
              ])
                Wrap(
                  direction: large ? Axis.horizontal : Axis.vertical,
                  crossAxisAlignment: large
                      ? WrapCrossAlignment.center
                      : WrapCrossAlignment.start,
                  children: [
                    Text(
                      '$count',
                      style: text.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (large) const SizedBox(width: 12),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Icon(icon, size: 16, color: const Color(0xffb9f3df)),
                        const SizedBox(width: 5),
                        Text(
                          label,
                          style: text.labelLarge?.copyWith(color: Colors.white),
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 18),
          LinearProgressIndicator(
            value: total == 0 ? 0 : synced / total,
            semanticsLabel: 'Visits synced',
            minHeight: 6,
            borderRadius: BorderRadius.circular(6),
            backgroundColor: Colors.white24,
            color: const Color(0xff98efd4),
          ),
        ],
      ),
    );
  }
}
