import 'package:dart_eval/dart_eval.dart';
import 'package:dart_eval/dart_eval_bridge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_eval/flutter_eval.dart';
import 'package:flutter_test/flutter_test.dart';

/// Parameters added to the bindings for the Flutify editor, and the rule that
/// an unbound parameter is a compile error instead of being ignored.
Widget eval(String body) {
  final source =
      '''
import 'package:flutter/material.dart';
class Probe extends StatelessWidget {
  const Probe({super.key});
  @override
  Widget build(BuildContext context) => $body;
}
''';
  final compiler = Compiler()..addPlugin(flutterEvalPlugin);
  final program = compiler.compile({
    'user': {'main.dart': source},
  });
  final runtime = Runtime.ofProgram(program)..addPlugin(flutterEvalPlugin);
  return (runtime.executeLib('package:user/main.dart', 'Probe.', [null]) as $Value).$value as Widget;
}

void main() {
  group('Text', () {
    for (final align in TextAlign.values) {
      testWidgets('textAlign: ${align.name}', (tester) async {
        await tester.pumpWidget(MaterialApp(home: eval("Text('hello', textAlign: TextAlign.${align.name})")));
        expect(tester.widget<Text>(find.text('hello')).textAlign, align);
      });
    }

    testWidgets('maxLines and softWrap', (tester) async {
      await tester.pumpWidget(MaterialApp(home: eval("Text('hello', maxLines: 3, softWrap: false)")));
      final text = tester.widget<Text>(find.text('hello'));
      expect((text.maxLines, text.softWrap), (3, false));
    });

    testWidgets('omitted parameters stay null', (tester) async {
      await tester.pumpWidget(MaterialApp(home: eval("Text('hello')")));
      final text = tester.widget<Text>(find.text('hello'));
      expect((text.textAlign, text.maxLines, text.softWrap, text.style), (null, null, null, null));
    });

    testWidgets('style still works next to the new parameters', (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: eval("Text('hello', style: TextStyle(fontSize: 30), textAlign: TextAlign.center)")),
      );
      final text = tester.widget<Text>(find.text('hello'));
      expect((text.style?.fontSize, text.textAlign), (30, TextAlign.center));
    });
  });

  testWidgets('Scaffold backgroundColor', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: eval("Scaffold(backgroundColor: Color(0xFF112233), body: Text('x'))")),
    );
    expect(tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor, const Color(0xFF112233));
    await tester.pumpWidget(MaterialApp(home: eval("Scaffold(body: Text('x'))")));
    expect(tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor, isNull);
  });

  testWidgets('AppBar centerTitle', (tester) async {
    for (final (source, expected) in [('centerTitle: true, ', true), ('centerTitle: false, ', false), ('', null)]) {
      await tester.pumpWidget(
        MaterialApp(home: eval("Scaffold(appBar: AppBar(${source}title: Text('t')))")),
      );
      expect(tester.widget<AppBar>(find.byType(AppBar)).centerTitle, expected, reason: source);
    }
  });

  testWidgets('TextField obscureText and maxLines', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: eval('TextField(obscureText: true)'))));
    var field = tester.widget<TextField>(find.byType(TextField));
    expect((field.obscureText, field.maxLines), (true, 1));

    await tester.pumpWidget(MaterialApp(home: Scaffold(body: eval('TextField(maxLines: 4)'))));
    field = tester.widget<TextField>(find.byType(TextField));
    expect((field.obscureText, field.maxLines), (false, 4));

    await tester.pumpWidget(MaterialApp(home: Scaffold(body: eval('TextField()'))));
    field = tester.widget<TextField>(find.byType(TextField));
    expect((field.obscureText, field.maxLines), (false, 1));
    expect(tester.takeException(), isNull);
  });

  group('a parameter a binding does not declare is a compile error', () {
    for (final (name, body) in [
      ('overflow', "Text('a', overflow: TextOverflow.ellipsis)"),
      ('resizeToAvoidBottomInset', "Scaffold(resizeToAvoidBottomInset: false, body: Text('a'))"),
      ('decoration', 'TextField(decoration: null)'),
      ('nope', "Text('a', nope: 1)"),
    ]) {
      test(name, () {
        expect(
          () => eval(body),
          throwsA(predicate((e) => '$e'.contains('No named parameter "$name"'), 'names "$name"')),
        );
      });
    }
  });
}
