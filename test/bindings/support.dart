import 'dart:async';

import 'package:dart_eval/dart_eval.dart';
import 'package:dart_eval/dart_eval_bridge.dart';
// ignore: implementation_imports
import 'package:dart_eval/src/eval/runtime/runtime.dart' show RuntimeException;
import 'package:flutter/material.dart';
import 'package:flutter_eval/flutter_eval.dart';
import 'package:flutter_test/flutter_test.dart';

const _header = "import 'package:flutter/material.dart';\n";

/// Compiles [source] and constructs `<className>()` as a widget.
Widget evalWidget(String source, {String className = 'W'}) {
  final compiler = Compiler()..addPlugin(flutterEvalPlugin);
  final program = compiler.compile({
    'user': {'main.dart': source},
  });
  final runtime = Runtime.ofProgram(program)..addPlugin(flutterEvalPlugin);
  final result = runtime.executeLib('package:user/main.dart', '$className.');
  return (result as $Value).$value as Widget;
}

/// Source of a stateless widget `W` whose build returns [expression].
String statelessSource(String expression, {String extra = ''}) => '''
$_header
$extra
class W extends StatelessWidget {
  W();

  @override
  Widget build(BuildContext context) {
    return $expression;
  }
}
''';

/// Source with a user [header] prepended (imports are added automatically).
String withHeader(String body) => '$_header\n$body';

/// Pumps [expression] (Dart source of a widget) inside
/// `MaterialApp(home: Scaffold(body: ...))`.
Future<void> pumpExpr(
  WidgetTester tester,
  String expression, {
  String extra = '',
  Size? surface,
}) async {
  if (surface != null) {
    await tester.binding.setSurfaceSize(surface);
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }
  final widget = evalWidget(statelessSource(expression, extra: extra));
  await _pump(tester, MaterialApp(home: Scaffold(body: widget)));
  _failOnFrameworkError(tester);
}

/// A framework error raised while pumping, with a printable message.
class PumpError implements Exception {
  PumpError(this.message);
  final String message;
  @override
  String toString() => message;
}

void _failOnFrameworkError(WidgetTester tester) {
  final e = tester.takeException();
  if (e == null) return;
  final causes = _pumpErrors.isEmpty
      ? safeError(e)
      : _pumpErrors.map(safeError).join(' | ');
  _pumpErrors.clear();
  throw PumpError(causes);
}

final List<Object> _pumpErrors = [];

/// Pumps [widget] while recording every individual framework error, because
/// `takeException` only reports "Multiple exceptions" for more than one.
Future<void> _pump(WidgetTester tester, Widget widget) async {
  final previous = FlutterError.onError;
  _pumpErrors.clear();
  FlutterError.onError = (details) {
    _pumpErrors.add(details.exception);
    previous?.call(details);
  };
  try {
    await tester.pumpWidget(widget);
  } finally {
    FlutterError.onError = previous;
  }
}

/// Pumps a full interpreted [source] declaring widget class [className].
Future<void> pumpSource(
  WidgetTester tester,
  String source, {
  String className = 'W',
}) async {
  final widget = evalWidget(withHeader(source), className: className);
  await _pump(tester, MaterialApp(home: Scaffold(body: widget)));
  _failOnFrameworkError(tester);
}

/// Registers a case documenting a binding that is currently broken.
///
/// The body states what SHOULD work. While the bug exists the body must fail;
/// when [failsWith] is given, the failure text must contain it (so a different
/// failure is noticed too). When the body starts passing the test fails with
/// `FIXED: <name>` so the case can be promoted to a normal test.
void knownBug(
  String name,
  Future<void> Function(WidgetTester tester) body, {
  required String reason,
  String? failsWith,
}) {
  testWidgets('KNOWN BUG: $name ($reason)', (tester) async {
    Object? failure;
    // Errors thrown by detached async work (e.g. an `async` callback invoked
    // by the framework) never reach the test, so catch them in a zone.
    await runZonedGuarded(() async {
      try {
        await body(tester);
      } catch (e) {
        failure = e;
      }
    }, (e, _) => failure ??= e);
    // Unmount so errors raised by disposal surface here, then drain framework
    // errors raised during pumps (also when the body threw).
    await runZonedGuarded(() async {
      try {
        await tester.pumpWidget(const SizedBox());
      } catch (_) {}
    }, (e, _) {});
    final pending = tester.takeException();
    // A framework error is the root cause; a failed expect() is its symptom.
    failure = pending ?? failure;
    if (failure == null) {
      fail('FIXED: $name');
    }
    if (failsWith != null) {
      final f = failure!;
      final text = f is TestFailure ? _safe(() => f.toString()) : safeError(f);
      expect(
        text,
        contains(failsWith),
        reason: 'KNOWN BUG "$name" now fails differently',
      );
    }
  });
}

/// Nearest real widget of type [T] above the widget showing [text].
T above<T extends Widget>(String text) => find
    .ancestor(of: find.text(text), matching: find.byType(T))
    .first
    .evaluate()
    .first
    .widget as T;

/// The single [T] below the `Scaffold` body (skips framework internals).
T only<T extends Widget>(WidgetTester tester) =>
    tester.widget<T>(find.byType(T).first);

/// `toString` of dart_eval's `RuntimeException` can itself throw (it prints
/// interpreter stack slots, including uninitialised bridge objects), so read
/// the underlying cause instead.
String safeError(Object e) {
  if (e is RuntimeException) {
    return 'RuntimeException(${e.caughtException.runtimeType}: '
        '${_safe(() => e.caughtException.toString().split('\n').first)})';
  }
  return _safe(() => e.toString().split('\n').first);
}

String _safe(String Function() f) {
  try {
    return f();
  } catch (e) {
    return '<unprintable ${e.runtimeType}>';
  }
}
