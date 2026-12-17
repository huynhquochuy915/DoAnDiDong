import 'package:flutter/material.dart';
import '../core/theme.dart';

class Segmented<T> extends StatelessWidget {
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;
  const Segmented(
      {super.key,
      required this.value,
      required this.options,
      required this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: pop(C.paper),
        child: Row(
          children: [
            for (final e in options.entries)
              Expanded(
                child: GestureDetector(
                  onTap: () => onChanged(e.key),
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: value == e.key ? C.ink : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(e.value,
                        style: ts(14,
                            w: FontWeight.w800,
                            c: value == e.key ? C.cream : C.soft)),
                  ),
                ),
              ),
          ],
        ),
      );
}
