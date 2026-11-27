import 'package:dart_eval/dart_eval.dart';
import 'package:dart_eval/dart_eval_bridge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_eval/flutter_eval.dart';
import 'package:flutter_test/flutter_test.dart';

/// `Expanded` and `Spacer` used to crash with "type 'Null' is not a subtype of
/// type 'int'" when `flex` was not given, because the omitted argument was
/// passed to Flutter as null instead of the default 1.
Widget eval(String row) {
  final source =
      '''
import 'package:flutter/material.dart';
class Probe extends StatelessWidget {
  const Probe({super.key});
  @override
  Widget build(BuildContext context) => $row;
}
''';
  final compiler = Compiler()..addPlugin(flutterEvalPlugin);
  final program = compiler.compile({
    'user': {'main.dart': source},
  });
  final runtime = Runtime.ofProgram(program)..addPlugin(flutterEvalPlugin);
  return (runtime.executeLib('package:user/main.dart', 'Probe.', [null]) as $Value).$value as Widget;
}

Future<void> pump(WidgetTester tester, String row) => tester.pumpWidget(
  MaterialApp(home: Scaffold(body: SizedBox(width: 300, height: 50, child: eval(row)))),
);

void main() {
  testWidgets('Expanded without flex defaults to 1', (tester) async {
    await pump(tester, "Row(children: [Expanded(child: Text('a')), Expanded(child: Text('b'))])");
    expect(tester.takeException(), isNull);
    final flexes = tester.widgetList<Expanded>(find.byType(Expanded)).map((e) => e.flex);
    expect(flexes, [1, 1]);
    expect(tester.getSize(find.byType(Expanded).first).width, 150);
  });

  testWidgets('Expanded with an explicit flex keeps it', (tester) async {
    await pump(tester, "Row(children: [Expanded(flex: 2, child: Text('a')), Expanded(child: Text('b'))])");
    expect(tester.takeException(), isNull);
    expect(tester.widgetList<Expanded>(find.byType(Expanded)).map((e) => e.flex), [2, 1]);
    expect(tester.getSize(find.byType(Expanded).first).width, 200);
  });

  testWidgets('Spacer without flex defaults to 1, and with flex keeps it', (tester) async {
    await pump(tester, "Row(children: [Text('a'), Spacer(), Text('b'), Spacer(flex: 3)])");
    expect(tester.takeException(), isNull);
    expect(tester.widgetList<Spacer>(find.byType(Spacer)).map((e) => e.flex), [1, 3]);
  });
}
