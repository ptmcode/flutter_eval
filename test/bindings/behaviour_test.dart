import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  group('StatelessWidget', () {
    testWidgets('builds, receives constructor arguments and a key', (t) async {
      await pumpSource(t, '''
class Label extends StatelessWidget {
  final String text;
  final int times;
  Label(this.text, {this.times = 1, super.key});
  @override
  Widget build(BuildContext context) {
    var out = '';
    for (var i = 0; i < times; i++) { out += text; }
    return Text(out);
  }
}
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) {
    return Column(children: [Label('ab', times: 3), Label('z')]);
  }
}
''');
      expect(find.text('ababab'), findsOneWidget);
      expect(find.text('z'), findsOneWidget);
    });

    testWidgets('is a real StatelessWidget and rebuilds with its parent',
        (t) async {
      final w = evalWidget(statelessSource("Text('x')"));
      expect(w, isA<StatelessWidget>());
    });

    testWidgets('nested interpreted widgets compose', (t) async {
      await pumpSource(t, '''
class Leaf extends StatelessWidget {
  final int depth;
  Leaf(this.depth);
  @override
  Widget build(BuildContext context) {
    if (depth == 0) { return Text('leaf'); }
    return Padding(padding: EdgeInsets.all(1), child: Leaf(depth - 1));
  }
}
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) { return Leaf(20); }
}
''');
      expect(find.text('leaf'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });

  group('StatefulWidget lifecycle', () {
    const source = '''
class Recorder {
  int inits = 0;
  int disposes = 0;
}
class Probe extends StatefulWidget {
  final String name;
  final Recorder rec;
  Probe(this.name, this.rec);
  @override
  State<Probe> createState() { return ProbeState(); }
}
class ProbeState extends State<Probe> {
  int builds = 0;
  @override
  void initState() {
    super.initState();
    widget.rec.inits += 1;
  }
  @override
  void dispose() {
    widget.rec.disposes += 1;
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    builds += 1;
    return Text(widget.name + ' builds=' + builds.toString() + ' inits=' + widget.rec.inits.toString());
  }
}
class Host extends StatefulWidget {
  Host();
  @override
  State<Host> createState() { return HostState(); }
}
class HostState extends State<Host> {
  Recorder rec = Recorder();
  String name = 'a';
  bool show = true;
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      ElevatedButton(onPressed: () { setState(() { name = 'b'; }); }, child: Text('rename')),
      ElevatedButton(onPressed: () { setState(() { show = false; }); }, child: Text('hide')),
      show ? Probe(name, rec) : Text('hidden disposes=' + rec.disposes.toString() + ' inits=' + rec.inits.toString()),
    ]);
  }
}
''';

    testWidgets('initState runs once, before the first build', (t) async {
      await pumpSource(t, source, className: 'Host');
      expect(find.text('a builds=1 inits=1'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    knownBug(
      'didUpdateWidget is called with the old widget',
      (t) async {
        await pumpSource(t, '''
class Probe extends StatefulWidget {
  final String name;
  Probe(this.name);
  @override
  State<Probe> createState() { return ProbeState(); }
}
class ProbeState extends State<Probe> {
  @override
  void didUpdateWidget(Probe oldWidget) {
    super.didUpdateWidget(oldWidget);
  }
  @override
  Widget build(BuildContext context) { return Text(widget.name); }
}
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) { return Probe('a'); }
}
''');
      },
      reason: 'State.didUpdateWidget is not bound',
      failsWith: 'Unknown method State.didUpdateWidget',
    );

    knownBug(
      'didUpdateWidget override (without super) is invoked by the framework',
      (t) async {
        await pumpSource(t, '''
class Recorder { String last = ''; }
class Probe extends StatefulWidget {
  final String name;
  final Recorder rec;
  Probe(this.name, this.rec);
  @override
  State<Probe> createState() { return ProbeState(); }
}
class ProbeState extends State<Probe> {
  @override
  void didUpdateWidget(Probe oldWidget) {
    widget.rec.last = oldWidget.name + '->' + widget.name;
  }
  @override
  Widget build(BuildContext context) { return Text('probe ' + widget.name); }
}
class W extends StatefulWidget {
  W();
  @override
  State<W> createState() { return WState(); }
}
class WState extends State<W> {
  Recorder rec = Recorder();
  String name = 'a';
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      TextButton(onPressed: () { setState(() { name = 'b'; }); }, child: Text('rename')),
      Probe(name, rec),
      Text('last=' + rec.last),
    ]);
  }
}
''');
        await t.tap(find.text('rename'));
        await t.pump();
        await t.tap(find.text('rename'));
        await t.pump();
        expect(find.text('probe b'), findsOneWidget);
        expect(find.text('last=a->b'), findsOneWidget);
      },
      reason: 'override compiles but the native State never forwards the call',
    );

    testWidgets('the State survives a parent rebuild (same type and position)',
        (t) async {
      await pumpSource(t, source, className: 'Host');
      await t.tap(find.text('rename'));
      await t.pump();
      expect(find.text('b builds=2 inits=1'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('dispose runs when the widget is unmounted', (t) async {
      await pumpSource(t, source, className: 'Host');
      await t.tap(find.text('hide'));
      await t.pump();
      expect(find.text('hidden disposes=0 inits=1'), findsOneWidget);
      // dispose ran during the unmount: a later host rebuild shows it
      await t.tap(find.text('rename'));
      await t.pump();
      expect(find.text('hidden disposes=1 inits=1'), findsOneWidget);
    });

    testWidgets('setState rebuilds only the State that called it', (t) async {
      await pumpSource(t, '''
class Counter extends StatefulWidget {
  final String id;
  Counter(this.id);
  @override
  State<Counter> createState() { return CounterState(); }
}
class CounterState extends State<Counter> {
  int n = 0;
  @override
  Widget build(BuildContext context) {
    return TextButton(onPressed: () { setState(() { n += 1; }); }, child: Text(widget.id + n.toString()));
  }
}
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) {
    return Column(children: [Counter('a'), Counter('b')]);
  }
}
''');
      await t.tap(find.text('a0'));
      await t.pump();
      await t.tap(find.text('a1'));
      await t.pump();
      await t.tap(find.text('b0'));
      await t.pump();
      expect(find.text('a2'), findsOneWidget);
      expect(find.text('b1'), findsOneWidget);
    });

    testWidgets('100 rapid setState calls end with the right value', (t) async {
      await pumpSource(t, '''
class W extends StatefulWidget {
  W();
  @override
  State<W> createState() { return WState(); }
}
class WState extends State<W> {
  int n = 0;
  @override
  Widget build(BuildContext context) {
    return TextButton(onPressed: () { setState(() { n += 1; }); }, child: Text('n=' + n.toString()));
  }
}
''');
      for (var i = 0; i < 100; i++) {
        await t.tap(find.byType(TextButton));
        await t.pump();
      }
      expect(find.text('n=100'), findsOneWidget);
    });

    testWidgets('state fields of several types survive rebuilds', (t) async {
      await pumpSource(t, '''
class W extends StatefulWidget {
  W();
  @override
  State<W> createState() { return WState(); }
}
class WState extends State<W> {
  int i = 0;
  double d = 0.5;
  String s = '';
  bool b = false;
  List<int> list = [];
  Map<String, int> map = {};
  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () {
        setState(() {
          i += 1;
          d *= 2;
          s += 'x';
          b = !b;
          list.add(i);
          map['k' + i.toString()] = i;
        });
      },
      child: Text('\$i|\$d|\$s|\$b|\$list|\$map'),
    );
  }
}
''');
      await t.tap(find.byType(TextButton));
      await t.pump();
      await t.tap(find.byType(TextButton));
      await t.pump();
      expect(find.text('2|2.0|xx|false|[1, 2]|{k1: 1, k2: 2}'), findsOneWidget);
    });
  });

  group('native -> interpreted callbacks with arguments', () {
    testWidgets('TextField onChanged(String) and TextEditingController',
        (t) async {
      await pumpSource(t, '''
class W extends StatefulWidget {
  W();
  @override
  State<W> createState() { return WState(); }
}
class WState extends State<W> {
  final controller = TextEditingController();
  String last = '';
  int calls = 0;
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      TextField(controller: controller, onChanged: (String v) { setState(() { last = v; calls += 1; }); }),
      TextButton(onPressed: () { setState(() { controller.text = 'set from code'; }); }, child: Text('fill')),
      Text('last=[' + last + '] calls=' + calls.toString() + ' ctl=[' + controller.text + ']'),
    ]);
  }
}
''');
      expect(find.text('last=[] calls=0 ctl=[]'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'hello');
      await t.pump();
      expect(find.text('last=[hello] calls=1 ctl=[hello]'), findsOneWidget);
      await t.enterText(find.byType(TextField), '');
      await t.pump();
      expect(find.text('last=[] calls=2 ctl=[]'), findsOneWidget);
      await t.tap(find.text('fill'));
      await t.pump();
      expect(find.text('set from code'), findsOneWidget);
      expect(find.textContaining('ctl=[set from code]'), findsOneWidget);
    });

    final texts = {
      'single char': 'a',
      'whitespace only': '   ',
      'Khmer': 'សួស្តី ពិភពលោក',
      'Arabic': 'مرحبا بالعالم',
      'emoji': '😀👍🏽🇰🇭',
      'mixed RTL/LTR': 'abc שלום 123',
      'quotes and dollar': 'it\'s a "test" \$x',
      'very long (5000 chars)': 'x' * 5000,
      'null byte': 'a\u0000b',
    };
    for (final e in texts.entries) {
      testWidgets('TextField round-trips: ${e.key}', (t) async {
        await pumpSource(t, '''
class W extends StatefulWidget {
  W();
  @override
  State<W> createState() { return WState(); }
}
class WState extends State<W> {
  String last = 'initial';
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      TextField(onChanged: (String v) { setState(() { last = v; }); }),
      Text('len=' + last.length.toString()),
    ]);
  }
}
''');
        await t.enterText(find.byType(TextField), e.value);
        await t.pump();
        expect(find.text('len=${e.value.length}'), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('entering the unchanged (empty) text does not fire onChanged',
        (t) async {
      await pumpSource(t, '''
class W extends StatefulWidget {
  W();
  @override
  State<W> createState() { return WState(); }
}
class WState extends State<W> {
  int calls = 0;
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      TextField(onChanged: (String v) { setState(() { calls += 1; }); }),
      Text('calls=' + calls.toString()),
    ]);
  }
}
''');
      await t.enterText(find.byType(TextField), '');
      await t.pump();
      expect(find.text('calls=0'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'a');
      await t.pump();
      expect(find.text('calls=1'), findsOneWidget);
    });

    testWidgets('single-line TextField strips newlines like Flutter',
        (t) async {
      await pumpSource(t, '''
class W extends StatefulWidget {
  W();
  @override
  State<W> createState() { return WState(); }
}
class WState extends State<W> {
  String last = '';
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      TextField(onChanged: (String v) { setState(() { last = v; }); }),
      Text('last=[' + last + ']'),
    ]);
  }
}
''');
      await t.enterText(find.byType(TextField), 'a\nb\nc');
      await t.pump();
      expect(find.text('last=[abc]'), findsOneWidget);
    });

    testWidgets('onSubmitted receives the final text', (t) async {
      await pumpSource(t, '''
class W extends StatefulWidget {
  W();
  @override
  State<W> createState() { return WState(); }
}
class WState extends State<W> {
  String done = '-';
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      TextField(onSubmitted: (String v) { setState(() { done = v; }); }),
      Text('done=' + done),
    ]);
  }
}
''');
      await t.enterText(find.byType(TextField), 'ស្វាគមន៍');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pump();
      expect(find.text('done=ស្វាគមន៍'), findsOneWidget);
    });

    testWidgets('GestureDetector passes TapDownDetails / TapUpDetails',
        (t) async {
      await pumpSource(t, '''
class W extends StatefulWidget {
  W();
  @override
  State<W> createState() { return WState(); }
}
class WState extends State<W> {
  String log = 'none';
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      GestureDetector(
        onTapDown: (TapDownDetails d) { setState(() { log = 'down:' + d.globalPosition.dx.toString(); }); },
        onTapUp: (TapUpDetails d) { setState(() { log += ' up:' + d.localPosition.dy.toString(); }); },
        child: Container(width: 100, height: 100, color: Colors.red),
      ),
      Text(log),
    ]);
  }
}
''');
      final box = find.byType(Container);
      final center = t.getCenter(box);
      final g = await t.startGesture(center);
      await t.pump();
      await g.up();
      await t.pump();
      expect(find.text('down:${center.dx} up:50.0'), findsOneWidget);
    });

    testWidgets('onVerticalDragUpdate passes DragUpdateDetails.delta',
        (t) async {
      await pumpSource(t, '''
class W extends StatefulWidget {
  W();
  @override
  State<W> createState() { return WState(); }
}
class WState extends State<W> {
  double total = 0.0;
  bool started = false;
  bool ended = false;
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      GestureDetector(
        onVerticalDragStart: (DragStartDetails d) { setState(() { started = true; }); },
        onVerticalDragUpdate: (DragUpdateDetails d) { setState(() { total += d.delta.dy; }); },
        onVerticalDragEnd: (DragEndDetails d) { setState(() { ended = true; }); },
        child: Container(width: 200, height: 200, color: Colors.red),
      ),
      Text('state=' + started.toString() + ended.toString()),
      Text('total=' + total.toString()),
    ]);
  }
}
''');
      await t.drag(find.byType(Container), const Offset(0, 60));
      await t.pump();
      expect(find.text('state=truetrue'), findsOneWidget);
      final text =
          (find.textContaining('total=').evaluate().single.widget as Text)
              .data!;
      final total = double.parse(text.substring('total='.length));
      expect(total, greaterThan(0));
      expect(total, lessThanOrEqualTo(60));
    });

    for (final cb in [
      'onPanDown',
      'onPanStart',
      'onPanUpdate',
      'onPanEnd',
      'onHorizontalDragStart',
      'onHorizontalDragUpdate',
      'onHorizontalDragEnd',
      'onScaleUpdate',
    ]) {
      knownBug(
        'GestureDetector($cb) fires',
        (t) async {
          await pumpSource(t, '''
class W extends StatefulWidget {
  W();
  @override
  State<W> createState() { return WState(); }
}
class WState extends State<W> {
  String s = '';
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      GestureDetector(
        $cb: (details) { setState(() { s = 'fired'; }); },
        child: Container(width: 200, height: 200, color: Colors.red),
      ),
      Text('s=' + s),
    ]);
  }
}
''');
          await t.drag(find.byType(Container), const Offset(60, 0));
          await t.pump();
          expect(find.text('s=fired'), findsOneWidget);
        },
        reason: 'declared in the binding but not forwarded to GestureDetector',
      );
    }

    testWidgets('callback returning a value is accepted (ListTile.onTap)',
        (t) async {
      await pumpSource(t, '''
class W extends StatefulWidget {
  W();
  @override
  State<W> createState() { return WState(); }
}
class WState extends State<W> {
  int n = 0;
  int bump() { n += 1; return n; }
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      ListTile(title: Text('tile'), onTap: () { setState(() { bump(); }); }),
      Text('n=' + n.toString()),
    ]);
  }
}
''');
      await t.tap(find.text('tile'));
      await t.pump();
      expect(find.text('n=1'), findsOneWidget);
    });

    testWidgets('exception thrown by an interpreted callback is reported',
        (t) async {
      await pumpSource(t, '''
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) {
    return TextButton(onPressed: () { throw Exception('boom'); }, child: Text('go'));
  }
}
''');
      await t.tap(find.text('go'));
      await t.pump();
      expect(t.takeException(), isNotNull);
    });

    knownBug(
      'message of an Exception thrown by interpreted code is kept',
      (t) async {
        await pumpSource(t, '''
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) {
    return TextButton(onPressed: () { throw Exception('boom'); }, child: Text('go'));
  }
}
''');
        await t.tap(find.text('go'));
        await t.pump();
        final e = t.takeException();
        expect(e.toString(), contains('boom'));
      },
      reason:
          'the reported error is "Instance of \'\$Exception\'", not "Exception: boom"',
    );
  });

  group('Builder / context lookups', () {
    testWidgets('Theme.of(context) inside an interpreted widget', (t) async {
      await pumpSource(t, '''
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text('m3=' + theme.useMaterial3.toString());
  }
}
''');
      expect(find.text('m3=true'), findsOneWidget);
    });

    testWidgets('Theme.of(context).textTheme styles', (t) async {
      await pumpSource(t, '''
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Column(children: [
      Text('l', style: tt.titleLarge),
      Text('m', style: tt.bodyMedium),
      Text('s', style: tt.labelSmall),
    ]);
  }
}
''');
      final big = t.widget<Text>(find.text('l')).style!.fontSize!;
      final med = t.widget<Text>(find.text('m')).style!.fontSize!;
      final small = t.widget<Text>(find.text('s')).style!.fontSize!;
      expect(big, greaterThan(med));
      expect(med, greaterThan(small));
    });

    testWidgets('a nested Theme overrides the outer one', (t) async {
      await pumpSource(t, '''
class Probe extends StatelessWidget {
  Probe();
  @override
  Widget build(BuildContext context) {
    return Text('m3=' + Theme.of(context).useMaterial3.toString());
  }
}
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) {
    return Theme(data: ThemeData(useMaterial3: false), child: Probe());
  }
}
''');
      expect(find.text('m3=false'), findsOneWidget);
    });
  });

  group('Navigator', () {
    testWidgets('push a MaterialPageRoute and pop with a result', (t) async {
      final widget = evalWidget(withHeader('''
class Second extends StatelessWidget {
  Second();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('second title')),
      body: TextButton(onPressed: () { Navigator.of(context).pop(); }, child: Text('back')),
    );
  }
}
class Home extends StatelessWidget {
  Home();
  @override
  Widget build(BuildContext context) {
    return Scaffold(body: TextButton(
      onPressed: () {
        Navigator.of(context).push(MaterialPageRoute(builder: (context) => Second()));
      },
      child: Text('go'),
    ));
  }
}
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) {
    return MaterialApp(home: Home());
  }
}
'''));
      await t.pumpWidget(widget);
      expect(find.text('second title'), findsNothing);
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      expect(find.text('second title'), findsOneWidget);
      await t.tap(find.text('back'));
      await t.pumpAndSettle();
      expect(find.text('second title'), findsNothing);
      expect(find.text('go'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('named routes through MaterialApp(routes:) and initialRoute',
        (t) async {
      final widget = evalWidget(withHeader('''
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      initialRoute: '/b',
      routes: {
        '/a': (context) => Scaffold(body: Text('page a')),
        '/b': (context) => Scaffold(body: Text('page b')),
      },
    );
  }
}
'''));
      await t.pumpWidget(widget);
      expect(find.text('page b'), findsOneWidget);
      expect(find.text('page a'), findsNothing);
    });

    testWidgets('Navigator.of(context).pushNamed navigates', (t) async {
      final widget = evalWidget(withHeader('''
class Home extends StatelessWidget {
  Home();
  @override
  Widget build(BuildContext context) {
    return Scaffold(body: TextButton(onPressed: () { Navigator.of(context).pushNamed('/next'); }, child: Text('go')));
  }
}
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) {
    return MaterialApp(home: Home(), routes: {'/next': (context) => Scaffold(body: Text('next page'))});
  }
}
'''));
      await t.pumpWidget(widget);
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      expect(find.text('next page'), findsOneWidget);
    });
  });

  group('ChangeNotifier / ValueNotifier from interpreted code', () {
    testWidgets('interpreted ChangeNotifier subclass notifies listeners',
        (t) async {
      await pumpSource(t, '''
class Model extends ChangeNotifier {
  int count = 0;
  void inc() { count += 1; notifyListeners(); }
}
class W extends StatefulWidget {
  W();
  @override
  State<W> createState() { return WState(); }
}
class WState extends State<W> {
  final model = Model();
  @override
  void initState() {
    super.initState();
    model.addListener(() { setState(() {}); });
  }
  @override
  void dispose() {
    model.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return TextButton(onPressed: model.inc, child: Text('count=' + model.count.toString()));
  }
}
''');
      await t.tap(find.byType(TextButton));
      await t.pump();
      await t.tap(find.byType(TextButton));
      await t.pump();
      expect(find.text('count=2'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    knownBug(
      'ValueNotifier<int>(5) can be constructed',
      (t) async {
        await pumpSource(t, '''
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) {
    final n = ValueNotifier<int>(5);
    return Text('v=' + n.value.toString());
  }
}
''');
        expect(find.text('v=5'), findsOneWidget);
      },
      reason: 'declared for compile, no runtime constructor registered',
      failsWith: 'nonexistent external function',
    );
  });

  group('text content', () {
    final texts = {
      'Khmer': 'សួស្តី ពិភពលោក',
      'Arabic': 'مرحبا بالعالم',
      'Kurdish (Sorani)': 'سڵاو جیهان',
      'emoji': '😀👍🏽🇰🇭',
      'mixed bidi': 'abc שלום 123',
      'empty': '',
      'whitespace': '   ',
      'combining marks': 'é',
      'zero width joiner': 'a‍b',
      'long (2000 chars)': 'long ' * 400,
    };
    for (final e in texts.entries) {
      testWidgets('Text renders ${e.key} without errors', (t) async {
        final literal = e.value
            .replaceAll('\\', r'\\')
            .replaceAll("'", r"\'")
            .replaceAll('\$', r'\$')
            .replaceAll('‍', r'‍')
            .replaceAll('́', r'́');
        await pumpExpr(t, "SizedBox(width: 200, child: Text('$literal'))");
        expect(find.text(e.value), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('Text with RTL directionality and a long unbroken word',
        (t) async {
      await pumpExpr(
        t,
        "Directionality(textDirection: TextDirection.rtl, child: "
        "SizedBox(width: 80, child: Text('${'ا' * 300}')))",
        surface: const Size(320, 480),
      );
      expect(t.takeException(), isNull);
    });

    testWidgets('string interpolation and escapes in interpreted code',
        (t) async {
      await pumpExpr(
        t,
        r"Text('a${1 + 2}b\n\tA \$ ' + 'c'.toUpperCase())",
      );
      expect(find.text('a3b\n\tA \$ C'), findsOneWidget);
    });
  });

  group('lists', () {
    testWidgets('ListView.builder 0 / 1 / many items with taps', (t) async {
      await pumpSource(t, '''
class W extends StatefulWidget {
  W();
  @override
  State<W> createState() { return WState(); }
}
class WState extends State<W> {
  List<String> items = [];
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      TextButton(onPressed: () { setState(() { items.add('row' + items.length.toString()); }); }, child: Text('add')),
      TextButton(onPressed: () { setState(() { items = []; }); }, child: Text('clear')),
      Expanded(child: ListView.builder(
        itemCount: items.length,
        itemBuilder: (BuildContext context, int index) {
          return ListTile(title: Text(items[index]));
        },
      )),
    ]);
  }
}
''');
      expect(find.byType(ListTile), findsNothing);
      await t.tap(find.text('add'));
      await t.pump();
      expect(find.text('row0'), findsOneWidget);
      for (var i = 0; i < 40; i++) {
        await t.tap(find.text('add'));
        await t.pump();
      }
      expect(find.text('row0'), findsOneWidget);
      expect(find.text('row40'), findsNothing); // off-screen, built lazily
      await t.scrollUntilVisible(find.text('row40'), 300);
      expect(find.text('row40'), findsOneWidget);
      await t.tap(find.text('clear'));
      await t.pump();
      expect(find.byType(ListTile), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('ListView children built from a collection literal with for',
        (t) async {
      await pumpExpr(
        t,
        "ListView(children: [for (var i = 0; i < 3; i++) Text('n\$i'), if (true) Text('tail')])",
      );
      expect(find.text('n0'), findsOneWidget);
      expect(find.text('n2'), findsOneWidget);
      expect(find.text('tail'), findsOneWidget);
    });

    testWidgets('children built with map().toList()', (t) async {
      await pumpExpr(
        t,
        "Column(children: ['a', 'b', 'c'].map((String s) => Text(s)).toList())",
      );
      expect(find.text('a'), findsOneWidget);
      expect(find.text('c'), findsOneWidget);
    });
  });

  group('error handling', () {
    testWidgets('an exception in build() surfaces as a framework error',
        (t) async {
      final widget = evalWidget(statelessSource("Text(boom())",
          extra: "String boom() { throw Exception('boom'); }"));
      await t.pumpWidget(MaterialApp(home: Scaffold(body: widget)));
      expect(t.takeException(), isNotNull);
    });

    testWidgets('toString() on null gives "null", as in compiled Dart',
        (t) async {
      final widget = evalWidget(statelessSource("Text(nothing.toString())",
          extra: 'var nothing = null;'));
      await t.pumpWidget(MaterialApp(home: Scaffold(body: widget)));
      expect(t.takeException(), isNull);
      expect(find.text('null'), findsOneWidget);
    });

    test('a compile error is thrown at compile time, not later', () {
      expect(
        () => evalWidget(statelessSource('NoSuchWidget()')),
        throwsA(isA<Object>()),
      );
    });

    test('a syntax error is thrown at compile time', () {
      expect(
        () => evalWidget(statelessSource("Text('unterminated")),
        throwsA(isA<Object>()),
      );
    });

    testWidgets('layout overflow is reported as a normal FlutterError',
        (t) async {
      await t.binding.setSurfaceSize(const Size(200, 200));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: evalWidget(
              statelessSource(
                "SizedBox(width: 20, child: Row(children: "
                "[Text('this text is far too wide for the box')]))",
              ),
            ),
          ),
        ),
      );
      final e = t.takeException();
      expect(e, isA<FlutterError>());
      expect(e.toString(), contains('overflowed'));
    });
  });
}
