import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  group('material library', () {
    testWidgets('MaterialApp with home, title, theme and routes', (t) async {
      final widget = evalWidget(withHeader('''
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'App title',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.green),
      home: Scaffold(body: Text('home page')),
      routes: {'/second': (context) => Text('second page')},
    );
  }
}
'''));
      await t.pumpWidget(widget);
      expect(find.text('home page'), findsOneWidget);
      final app = t.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.title, 'App title');
      expect(app.debugShowCheckedModeBanner, isFalse);
      expect(app.routes!.keys, contains('/second'));
      expect(t.takeException(), isNull);
    });

    testWidgets('Scaffold with appBar, body and floatingActionButton',
        (t) async {
      final widget = evalWidget(withHeader('''
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: Text('Title'),
          backgroundColor: Colors.red,
          elevation: 1.0,
          shadowColor: Colors.black,
          automaticallyImplyLeading: false,
          actions: [IconButton(onPressed: () {}, icon: Icon(Icons.add))],
        ),
        body: Text('body'),
        floatingActionButton: FloatingActionButton(
          onPressed: () {},
          tooltip: 'fab tip',
          backgroundColor: Colors.blue,
          mini: true,
          child: Icon(Icons.add),
        ),
      ),
    );
  }
}
'''));
      await t.pumpWidget(widget);
      expect(find.text('Title'), findsOneWidget);
      expect(find.text('body'), findsOneWidget);
      final bar = t.widget<AppBar>(find.byType(AppBar));
      expect(bar.backgroundColor, Colors.red);
      expect(bar.elevation, 1.0);
      expect(bar.automaticallyImplyLeading, isFalse);
      expect(bar.actions!.length, 1);
      final fab = t.widget<FloatingActionButton>(
        find.byType(FloatingActionButton),
      );
      expect(fab.tooltip, 'fab tip');
      expect(fab.backgroundColor, Colors.blue);
      expect(fab.mini, isTrue);
      expect(t.takeException(), isNull);
    });

    testWidgets('AppBar leading widget', (t) async {
      final widget = evalWidget(withHeader('''
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) {
    return MaterialApp(home: Scaffold(appBar: AppBar(leading: Icon(Icons.menu), title: Text('T'))));
  }
}
'''));
      await t.pumpWidget(widget);
      expect(find.byIcon(Icons.menu), findsOneWidget);
    });

    testWidgets('Card', (t) async {
      await pumpExpr(
        t,
        "Card(color: Colors.white, elevation: 3.0, margin: EdgeInsets.all(4), "
        "shadowColor: Colors.black, child: Text('card'))",
      );
      final card = t.widget<Card>(find.byType(Card));
      expect(card.color, Colors.white);
      expect(card.elevation, 3.0);
      expect(card.margin, const EdgeInsets.all(4));
      expect(card.shadowColor, Colors.black);
      expect(find.text('card'), findsOneWidget);
    });

    testWidgets('ListTile with all declared arguments', (t) async {
      await pumpSource(t, '''
class W extends StatefulWidget {
  W();
  @override
  State<W> createState() { return WState(); }
}
class WState extends State<W> {
  String log = '';
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      ListTile(
        leading: Icon(Icons.home),
        title: Text('tile title'),
        subtitle: Text('tile sub'),
        trailing: Icon(Icons.add),
        onTap: () { setState(() { log = 'tapped'; }); },
        onLongPress: () { setState(() { log = 'long'; }); },
        dense: true,
        isThreeLine: false,
        enabled: true,
        selected: true,
        contentPadding: EdgeInsets.all(2),
      ),
      Text('log:' + log),
    ]);
  }
}
''');
      final tile = t.widget<ListTile>(find.byType(ListTile));
      expect(tile.dense, isTrue);
      expect(tile.selected, isTrue);
      expect(tile.enabled, isTrue);
      expect(tile.isThreeLine, isFalse);
      expect(tile.contentPadding, const EdgeInsets.all(2));
      expect(find.byIcon(Icons.home), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
      await t.tap(find.text('tile title'));
      await t.pump();
      expect(find.text('log:tapped'), findsOneWidget);
      await t.longPress(find.text('tile title'));
      await t.pump();
      expect(find.text('log:long'), findsOneWidget);
    });

    testWidgets('SwitchListTile toggles through onChanged(bool)', (t) async {
      await pumpSource(t, '''
class W extends StatefulWidget {
  W();
  @override
  State<W> createState() { return WState(); }
}
class WState extends State<W> {
  bool on = false;
  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      value: on,
      onChanged: (bool v) { setState(() { on = v; }); },
      title: Text('sw ' + on.toString()),
      subtitle: Text('sub'),
      activeColor: Colors.red,
    );
  }
}
''');
      expect(find.text('sw false'), findsOneWidget);
      await t.tap(find.byType(Switch));
      await t.pump();
      expect(find.text('sw true'), findsOneWidget);
      final tile = t.widget<SwitchListTile>(find.byType(SwitchListTile));
      expect(tile.value, isTrue);
      expect(tile.activeColor, Colors.red);
      await t.tap(find.byType(Switch));
      await t.pump();
      expect(find.text('sw false'), findsOneWidget);
    });

    testWidgets('ElevatedButton / TextButton / IconButton callbacks',
        (t) async {
      await pumpSource(t, '''
class W extends StatefulWidget {
  W();
  @override
  State<W> createState() { return WState(); }
}
class WState extends State<W> {
  int taps = 0;
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      ElevatedButton(onPressed: () { setState(() { taps += 1; }); }, child: Text('elevated')),
      TextButton(onPressed: () { setState(() { taps += 10; }); }, child: Text('text')),
      IconButton(onPressed: () { setState(() { taps += 100; }); }, icon: Icon(Icons.add), iconSize: 20.0, color: Colors.red, tooltip: 'icon tip'),
      Text('taps=' + taps.toString()),
    ]);
  }
}
''');
      expect(find.text('taps=0'), findsOneWidget);
      await t.tap(find.text('elevated'));
      await t.pump();
      expect(find.text('taps=1'), findsOneWidget);
      await t.tap(find.text('text'));
      await t.pump();
      expect(find.text('taps=11'), findsOneWidget);
      await t.tap(find.byType(IconButton));
      await t.pump();
      expect(find.text('taps=111'), findsOneWidget);
      final ib = t.widget<IconButton>(find.byType(IconButton));
      expect(ib.iconSize, 20.0);
      expect(ib.color, Colors.red);
      expect(ib.tooltip, 'icon tip');
    });

    knownBug(
      'buttons with onPressed: null are disabled',
      (t) async {
        await pumpExpr(
          t,
          "Column(children: [ElevatedButton(onPressed: null, "
          "child: Text('e')), TextButton(onPressed: null, child: Text('t'))])",
        );
        expect(t.widget<ElevatedButton>(find.byType(ElevatedButton)).enabled,
            isFalse);
      },
      reason: 'onPressed declared as non-nullable Function',
      failsWith: 'Cannot assign argument of type Null',
    );

    testWidgets('FloatingActionButton onPressed', (t) async {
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
    return Column(children: [
      FloatingActionButton(onPressed: () { setState(() { n += 1; }); }, child: Icon(Icons.add)),
      Text('n=' + n.toString()),
    ]);
  }
}
''');
      await t.tap(find.byType(FloatingActionButton));
      await t.pump();
      expect(find.text('n=1'), findsOneWidget);
    });

    knownBug(
      'Drawer opens from the Scaffold',
      (t) async {
        final widget = evalWidget(withHeader('''
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) {
    return MaterialApp(home: Scaffold(
      appBar: AppBar(title: Text('t')),
      drawer: Drawer(child: Text('drawer content')),
      body: Text('b'),
    ));
  }
}
'''));
        await t.pumpWidget(widget);
        await t.tap(find.byIcon(Icons.menu));
        await t.pumpAndSettle();
        expect(find.text('drawer content'), findsOneWidget);
      },
      reason: 'Scaffold(drawer:) is not a declared parameter and Drawer throws',
    );

    testWidgets('TextField with controller, onChanged, onSubmitted', (t) async {
      await pumpSource(t, '''
class W extends StatefulWidget {
  W();
  @override
  State<W> createState() { return WState(); }
}
class WState extends State<W> {
  final controller = TextEditingController(text: 'start');
  String changed = '';
  String submitted = '';
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      TextField(
        controller: controller,
        enabled: true,
        style: TextStyle(fontSize: 18),
        onChanged: (String s) { setState(() { changed = s; }); },
        onSubmitted: (String s) { setState(() { submitted = s; }); },
      ),
      Text('changed:' + changed),
      Text('submitted:' + submitted),
      Text('len:' + controller.text.length.toString()),
    ]);
  }
}
''');
      final field = t.widget<TextField>(find.byType(TextField));
      expect(field.enabled, isTrue);
      expect(field.style!.fontSize, 18);
      expect(find.text('start'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'typed text');
      await t.pump();
      expect(find.text('changed:typed text'), findsOneWidget);
      expect(find.text('len:10'), findsOneWidget);
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pump();
      expect(find.text('submitted:typed text'), findsOneWidget);
    });

    testWidgets('disabled TextField', (t) async {
      await pumpExpr(t, 'TextField(enabled: false)');
      expect(t.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    });

    testWidgets('Theme and ThemeData', (t) async {
      await pumpSource(t, '''
class Probe extends StatelessWidget {
  Probe();
  @override
  Widget build(BuildContext context) {
    return Text('m3:' + Theme.of(context).useMaterial3.toString());
  }
}
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) {
    return Theme(data: ThemeData(primarySwatch: Colors.green, useMaterial3: false), child: Probe());
  }
}
''');
      expect(find.text('m3:false'), findsOneWidget);
    });

    testWidgets('Theme.of(context).textTheme feeds a Text style', (t) async {
      await pumpExpr(
        t,
        "Text('styled', style: Theme.of(context).textTheme.bodyMedium)",
      );
      final style = t.widget<Text>(find.text('styled')).style!;
      expect(style.fontSize, isNotNull);
    });

    testWidgets('TextTheme and ThemeData scaffold colours', (t) async {
      final widget = evalWidget(withHeader('''
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(
        useMaterial3: false,
        scaffoldBackgroundColor: Colors.amber,
        cardColor: Colors.teal,
        textTheme: TextTheme(bodyMedium: TextStyle(fontSize: 33)),
      ),
      home: Scaffold(body: Text('themed')),
    );
  }
}
'''));
      await t.pumpWidget(widget);
      final theme = Theme.of(t.element(find.text('themed')));
      expect(theme.scaffoldBackgroundColor, Colors.amber);
      expect(theme.cardColor, Colors.teal);
      expect(theme.textTheme.bodyMedium!.fontSize, 33);
    });

    knownBug(
      'SnackBar via ScaffoldMessenger.of(context).showSnackBar',
      (t) async {
        await pumpSource(t, '''
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('snack message'), backgroundColor: Colors.red));
      },
      child: Text('show'),
    );
  }
}
''');
        await t.tap(find.text('show'));
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
        expect(find.text('snack message'), findsOneWidget);
      },
      reason: 'showSnackBar call from interpreted onPressed hits a null check',
      failsWith: 'Null check operator',
    );

    testWidgets('MaterialButton renders its declared arguments', (t) async {
      await pumpExpr(
        t,
        "MaterialButton(onPressed: () {}, color: Colors.red, minWidth: 120.0, "
        "height: 44.0, child: Text('mb'))",
      );
      final b = t.widget<MaterialButton>(find.byType(MaterialButton));
      expect(b.color, Colors.red);
      expect(b.minWidth, 120.0);
      expect(b.height, 44.0);
      expect(find.text('mb'), findsOneWidget);
    });

    knownBug(
      'MaterialButton onPressed fires when tapped',
      (t) async {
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
    return Column(children: [
      MaterialButton(onPressed: () { setState(() { n += 1; }); }, child: Text('mb')),
      Text('n=' + n.toString()),
    ]);
  }
}
''');
        await t.tap(find.text('mb'));
        await t.pump();
        expect(find.text('n=1'), findsOneWidget);
      },
      reason: 'wrapper onHighlightChanged closure null-checks a null callback',
    );

    testWidgets('Autocomplete with an async optionsBuilder', (t) async {
      await pumpSource(t, '''
import 'package:flutter/services.dart';
class W extends StatefulWidget {
  W();
  @override
  State<W> createState() { return WState(); }
}
class WState extends State<W> {
  String chosen = 'none';
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Autocomplete<String>(
        optionsBuilder: (TextEditingValue v) async {
          return ['apple', 'avocado', 'banana'].where((String o) => o.contains(v.text));
        },
        displayStringForOption: (String o) => o.toUpperCase(),
        onSelected: (String o) { setState(() { chosen = o; }); },
      ),
      Text('chosen:' + chosen),
    ]);
  }
}
''');
      await t.enterText(find.byType(TextField), 'av');
      await t.pumpAndSettle();
      expect(find.text('AVOCADO'), findsOneWidget);
      expect(find.text('BANANA'), findsNothing);
      await t.tap(find.text('AVOCADO'));
      await t.pumpAndSettle();
      expect(find.text('chosen:avocado'), findsOneWidget);
    });

    knownBug(
      'Autocomplete with a synchronous optionsBuilder',
      (t) async {
        await pumpSource(t, '''
import 'package:flutter/services.dart';
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) {
    return Autocomplete<String>(optionsBuilder: (TextEditingValue v) {
      return ['apple', 'avocado', 'banana'].where((String o) => o.contains(v.text));
    });
  }
}
''');
        await t.enterText(find.byType(TextField), 'av');
        await t.pumpAndSettle();
        expect(find.text('avocado'), findsOneWidget);
      },
      reason:
          'FutureOr<Iterable> accepted by Flutter, but a sync result yields no options',
    );

    knownBug(
      'InkWell constructor',
      (t) async {
        await pumpExpr(t, "InkWell(onTap: () {}, child: Text('ink'))");
        expect(find.byType(InkWell), findsOneWidget);
      },
      reason:
          'class is declared for compile but no runtime constructor is registered',
      failsWith: 'nonexistent external function',
    );

    testWidgets('Icons from the material icon set', (t) async {
      await pumpExpr(
        t,
        'Row(children: [Icon(Icons.home), Icon(Icons.add), Icon(Icons.menu), '
        'Icon(Icons.settings), Icon(Icons.search)])',
      );
      for (final i in [
        Icons.home,
        Icons.add,
        Icons.menu,
        Icons.settings,
        Icons.search,
      ]) {
        expect(find.byIcon(i), findsOneWidget);
      }
    });
  });
}
