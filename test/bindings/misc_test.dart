import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

/// Evaluates [expression] in interpreted code and reads the resulting `Text`.
Future<String> evalText(WidgetTester t, String expression,
    {String extra = ''}) async {
  await pumpExpr(t, 'Text($expression.toString())', extra: extra);
  return t.widget<Text>(find.byType(Text).last).data!;
}

void main() {
  group('Curves', () {
    final curves = <String, Curve>{
      'Curves.linear': Curves.linear,
      'Curves.ease': Curves.ease,
      'Curves.easeIn': Curves.easeIn,
      'Curves.easeOut': Curves.easeOut,
      'Curves.easeInOut': Curves.easeInOut,
      'Curves.fastOutSlowIn': Curves.fastOutSlowIn,
      'Curves.decelerate': Curves.decelerate,
      'Cubic(0.1, 0.2, 0.3, 0.4)': const Cubic(0.1, 0.2, 0.3, 0.4),
      'Interval(0.2, 0.8)': const Interval(0.2, 0.8),
      'Threshold(0.5)': const Threshold(0.5),
      'SawTooth(3)': const SawTooth(3),
      'ElasticInCurve(0.4)': const ElasticInCurve(0.4),
      'ElasticOutCurve(0.4)': const ElasticOutCurve(0.4),
      'ElasticInOutCurve(0.4)': const ElasticInOutCurve(0.4),
    };
    for (final c in curves.entries) {
      for (final x in [0.0, 0.25, 0.5, 0.75, 1.0]) {
        testWidgets('${c.key}.transform($x)', (t) async {
          final got = double.parse(
            await evalText(t, '${c.key}.transform($x)'),
          );
          expect(got, closeTo(c.value.transform(x), 1e-9));
        });
      }
    }
  });

  group('Curve arguments', () {
    knownBug(
      'Interval(begin, end, curve: ...) applies the inner curve',
      (t) async {
        final got = double.parse(
          await evalText(
            t,
            'Interval(0.0, 0.5, curve: Curves.easeIn).transform(0.25)',
          ),
        );
        expect(
          got,
          closeTo(
            const Interval(0.0, 0.5, curve: Curves.easeIn).transform(0.25),
            1e-9,
          ),
        );
      },
      reason: 'the curve argument is ignored (result is the linear 0.5)',
    );
  });

  group('geometry values', () {
    testWidgets('Offset.dx/dy/distance', (t) async {
      expect(await evalText(t, 'Offset(3.0, 4.0).dx'), '3.0');
      expect(await evalText(t, 'Offset(3.0, 4.0).dy'), '4.0');
      expect(await evalText(t, 'Offset(3.0, 4.0).distance'), '5.0');
    });
    testWidgets('Offset with zero, negative and huge values', (t) async {
      expect(await evalText(t, 'Offset(0.0, 0.0).distance'), '0.0');
      expect(await evalText(t, 'Offset(-3.0, -4.0).distance'), '5.0');
      expect(await evalText(t, 'Offset(1e300, 0.0).dx'), '1e+300');
    });
    testWidgets('Rect constructors', (t) async {
      expect(
          await evalText(t, 'Rect.fromLTRB(1.0, 2.0, 3.0, 5.0).height'), '3.0');
      expect(
          await evalText(t, 'Rect.fromLTWH(1.0, 2.0, 3.0, 5.0).right'), '4.0');
      expect(
        await evalText(
          t,
          'Rect.fromPoints(Offset(1.0, 1.0), Offset(3.0, 5.0)).height',
        ),
        '4.0',
      );
      expect(await evalText(t, 'Rect.fromLTRB(1.0, 2.0, 3.0, 4.0).center.dx'),
          '2.0');
    });
    testWidgets('Size.toString and Velocity.pixelsPerSecond', (t) async {
      expect(await evalText(t, 'Size(3.0, 4.0)'), 'Size(3.0, 4.0)');
      expect(
        await evalText(
          t,
          'Velocity(pixelsPerSecond: Offset(3.0, 4.0)).pixelsPerSecond.distance',
        ),
        '5.0',
      );
    });
    testWidgets('Radius.circular / elliptical feed a BorderRadius', (t) async {
      await pumpExpr(
        t,
        "ClipRRect(borderRadius: BorderRadius.all(Radius.elliptical(3.0, 5.0)), "
        "child: Text('r'))",
      );
      expect(above<ClipRRect>('r').borderRadius,
          const BorderRadius.all(Radius.elliptical(3, 5)));
    });

    knownBug(
      'Rect.fromCenter(center:, width:, height:)',
      (t) async {
        await pumpExpr(
          t,
          'Text(Rect.fromCenter(center: Offset(5.0, 5.0), width: 4.0, '
          'height: 2.0).left.toString())',
        );
        expect(find.text('3.0'), findsOneWidget);
      },
      reason: 'parameters declared positional, Flutter uses named',
      failsWith: 'Not enough positional arguments',
    );

    knownBug(
      'Offset + Offset',
      (t) async {
        await pumpExpr(
          t,
          'Text((Offset(3.0, 4.0) + Offset(1.0, 1.0)).dx.toString())',
        );
        expect(find.text('4.0'), findsOneWidget);
      },
      reason: 'Offset operators are not bound',
      failsWith: 'Unknown method Offset.+',
    );
  });

  group('controllers and nodes', () {
    testWidgets('TextEditingController text get/set and listeners', (t) async {
      await pumpSource(t, '''
class W extends StatefulWidget {
  W();
  @override
  State<W> createState() { return WState(); }
}
class WState extends State<W> {
  final c = TextEditingController(text: 'abc');
  int heard = 0;
  @override
  void initState() {
    super.initState();
    c.addListener(() { heard += 1; });
  }
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () { setState(() { c.text = 'änder'; }); },
      child: Text(c.text + ':' + heard.toString()),
    );
  }
}
''');
      expect(find.text('abc:0'), findsOneWidget);
      await t.tap(find.byType(TextButton));
      await t.pump();
      expect(find.text('änder:1'), findsOneWidget);
    });

    testWidgets('TextEditingController() with no text is empty', (t) async {
      expect(await evalText(t, "TextEditingController().text.length"), '0');
    });

    testWidgets('FocusNode can be created and queried', (t) async {
      expect(await evalText(t, 'FocusNode().hasFocus'), 'false');
    });

    knownBug(
      'TextEditingController.selection / .value read-back',
      (t) async {
        expect(
          await evalText(t, "TextEditingController(text: 'abc').value.text"),
          'abc',
        );
      },
      reason: 'value and selection getters are not bound',
      failsWith: 'UnimplementedError',
    );

    knownBug(
      'Curve.flipped',
      (t) async {
        expect(await evalText(t, 'Curves.easeOut.flipped.transform(0.5)'),
            Curves.easeOut.flipped.transform(0.5).toString());
      },
      reason: 'Curve.flipped is not bound',
      failsWith: 'UnimplementedError',
    );

    knownBug(
      'Curves.bounceIn',
      (t) async {
        expect(
          double.parse(await evalText(t, 'Curves.bounceIn.transform(0.5)')),
          closeTo(Curves.bounceIn.transform(0.5), 1e-9),
        );
      },
      reason: 'only a subset of Curves constants is bound',
      failsWith: 'Cannot resolve type of "Curves.bounceIn"',
    );
  });

  group('library coverage', () {
    for (final lib in [
      'material',
      'widgets',
      'painting',
      'rendering',
      'gestures',
      'animation',
      'foundation',
      'services',
      'scheduler'
    ]) {
      test("import 'package:flutter/$lib.dart' compiles", () {
        expect(
          () => evalWidget(
            "import 'package:flutter/$lib.dart';\n"
            "import 'package:flutter/widgets.dart';\n"
            'class W extends StatelessWidget {\n'
            '  W();\n'
            '  @override\n'
            "  Widget build(BuildContext context) { return Text('x'); }\n"
            '}\n',
          ),
          returnsNormally,
        );
      });
    }

    knownBug(
      "import 'package:flutter/cupertino.dart' compiles",
      (t) async {
        final w = evalWidget(
          "import 'package:flutter/cupertino.dart';\n"
          'class W extends StatelessWidget {\n'
          '  W();\n'
          '  @override\n'
          "  Widget build(BuildContext context) { return Text('x'); }\n"
          '}\n',
        );
        expect(w, isA<StatelessWidget>());
      },
      reason:
          'cupertinoSource exists but is never registered with the compiler',
      failsWith: "Cannot find import 'package:flutter/cupertino.dart'",
    );

    testWidgets('MethodChannel is reachable through the services import',
        (t) async {
      await pumpSource(t, '''
import 'package:flutter/services.dart';
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) {
    return Text(MethodChannel('my.channel').name);
  }
}
''');
      expect(find.text('my.channel'), findsOneWidget);
    });
  });
}
