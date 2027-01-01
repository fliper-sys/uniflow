import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../l10n/language.dart';
import '../../theme/anim.dart';
import '../../theme/widgets.dart';

/// Polytechnic (NBTE) and university grade points.
const gradeScales = <int, Map<String, double>>{
  4: {
    'A': 4, 'AB': 3.5, 'B': 3.25, 'BC': 3, 'C': 2.75, //
    'CD': 2.5, 'D': 2.25, 'E': 2, 'F': 0,
  },
  5: {'A': 5, 'B': 4, 'C': 3, 'D': 2, 'E': 1, 'F': 0},
};

/// Grade points weighted by course units.
double gradePointAverage(List<(int, double)> courses) {
  final units = courses.fold(0, (sum, course) => sum + course.$1);
  if (units == 0) return 0;
  return courses.fold(0.0, (sum, course) => sum + course.$1 * course.$2) /
      units;
}

class GpaScreen extends StatefulWidget {
  const GpaScreen({super.key});

  @override
  State<GpaScreen> createState() => _GpaScreenState();
}

class _GpaScreenState extends State<GpaScreen> {
  int _scale = 4;

  /// Units and grade letter for each course.
  final _courses = <(int, String)>[(2, 'A'), (2, 'A'), (2, 'A')];

  @override
  Widget build(BuildContext context) {
    final points = gradeScales[_scale]!;
    final gpa = gradePointAverage([
      for (final (units, grade) in _courses) (units, points[grade]!),
    ]);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('GPA calculator'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SoftCard(
                child: Row(
                  children: [
                    ProgressRing(
                      value: gpa / _scale,
                      label: gpa.toStringAsFixed(2),
                      size: 100,
                    ),
                    const Spacer(),
                    ExcludeSemantics(
                      child: SvgPicture.asset(Pictures.rocket, height: 100),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: 4,
                    label: Text('${context.tr('Polytechnic')} 4.0'),
                  ),
                  ButtonSegment(
                    value: 5,
                    label: Text('${context.tr('University')} 5.0'),
                  ),
                ],
                selected: {_scale},
                onSelectionChanged: (value) => setState(() {
                  _scale = value.first;
                  for (var i = 0; i < _courses.length; i++) {
                    if (!gradeScales[_scale]!.containsKey(_courses[i].$2)) {
                      _courses[i] = (_courses[i].$1, 'B');
                    }
                  }
                }),
              ),
              const SizedBox(height: 12),
              for (final (index, (units, grade)) in _courses.indexed)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('${context.tr('Course')} ${index + 1}'),
                        ),
                        DropdownButton<int>(
                          value: units,
                          underline: const SizedBox.shrink(),
                          items: [
                            for (var i = 1; i <= 6; i++)
                              DropdownMenuItem(
                                value: i,
                                child: Text('$i ${context.tr('units')}'),
                              ),
                          ],
                          onChanged: (value) => setState(
                            () => _courses[index] = (value!, grade),
                          ),
                        ),
                        const SizedBox(width: 14),
                        DropdownButton<String>(
                          value: grade,
                          underline: const SizedBox.shrink(),
                          items: [
                            for (final letter in points.keys)
                              DropdownMenuItem(
                                value: letter,
                                child: Text(letter),
                              ),
                          ],
                          onChanged: (value) => setState(
                            () => _courses[index] = (units, value!),
                          ),
                        ),
                        IconButton(
                          tooltip: context.tr('Delete'),
                          onPressed: _courses.length == 1
                              ? null
                              : () => setState(() => _courses.removeAt(index)),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: () => setState(() => _courses.add((2, 'A'))),
                icon: const Icon(Icons.add_rounded),
                label: Text(context.tr('Add course')),
              ),
              const SizedBox(height: 12),
              Text(
                context.tr('Check your school\'s grading scale. This is a guide, not an official result.'),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
