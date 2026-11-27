import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  group('widgets library', () {
    testWidgets('Text with every declared style argument', (t) async {
      await pumpExpr(
        t,
        "Text('hi', style: TextStyle(fontSize: 20, color: Colors.red, "
        'fontWeight: FontWeight.bold, fontStyle: FontStyle.italic, '
        'letterSpacing: 2.0, wordSpacing: 3.0, height: 1.5, '
        'backgroundColor: Colors.yellow, inherit: false))',
      );
      final style = t.widget<Text>(find.text('hi')).style!;
      expect(style.fontSize, 20);
      expect(style.color, Colors.red);
      expect(style.fontWeight, FontWeight.bold);
      expect(style.fontStyle, FontStyle.italic);
      expect(style.letterSpacing, 2.0);
      expect(style.wordSpacing, 3.0);
      expect(style.height, 1.5);
      expect(style.backgroundColor, Colors.yellow);
      expect(style.inherit, isFalse);
      expect(t.takeException(), isNull);
    });

    knownBug(
      'TextStyle(textBaseline:) reaches the real style',
      (t) async {
        await pumpExpr(
          t,
          "Text('hi', style: TextStyle(textBaseline: TextBaseline.ideographic))",
        );
        expect(t.widget<Text>(find.text('hi')).style!.textBaseline,
            TextBaseline.ideographic);
      },
      reason: 'declared parameter is not forwarded by TextStyle.\$new',
    );

    testWidgets('Text.rich with nested TextSpan', (t) async {
      await pumpExpr(
        t,
        "Text.rich(TextSpan(text: 'a', style: TextStyle(color: Colors.blue), "
        "children: [TextSpan(text: 'b')]))",
      );
      final rich = t.widget<Text>(find.byType(Text).first);
      final span = rich.textSpan as TextSpan;
      expect(span.text, 'a');
      expect(span.style!.color, Colors.blue);
      expect((span.children!.single as TextSpan).text, 'b');
      expect(find.text('ab', findRichText: true), findsOneWidget);
    });

    testWidgets('Container with all bound arguments', (t) async {
      await pumpExpr(
        t,
        "Container(width: 100, height: 50, padding: EdgeInsets.all(4), "
        "margin: EdgeInsets.only(left: 2), alignment: Alignment.center, "
        "constraints: BoxConstraints(maxWidth: 200), "
        "decoration: BoxDecoration(color: Colors.green), child: Text('c'))",
      );
      final c = t.widget<Container>(find.byType(Container));
      expect(c.padding, const EdgeInsets.all(4));
      expect(c.margin, const EdgeInsets.only(left: 2));
      expect(c.alignment, Alignment.center);
      expect((c.decoration as BoxDecoration).color, Colors.green);
      // the 2px left margin is part of the Container's own size
      expect(t.getSize(find.byType(Container)), const Size(102, 50));
    });

    testWidgets('Container color shorthand', (t) async {
      await pumpExpr(t, "Container(color: Colors.red, child: Text('x'))");
      expect(t.widget<Container>(find.byType(Container)).color, Colors.red);
    });

    testWidgets('Padding', (t) async {
      await pumpExpr(
        t,
        "Padding(padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4), "
        "child: Text('p'))",
      );
      expect(above<Padding>('p').padding,
          const EdgeInsets.symmetric(horizontal: 8, vertical: 4));
    });

    testWidgets('Center', (t) async {
      await pumpExpr(t, "Center(child: Text('c'))");
      expect(above<Center>('c'), isA<Center>());
      expect(t.getCenter(find.text('c')), t.getCenter(find.byType(Scaffold)));
    });

    testWidgets('Align with factors', (t) async {
      await pumpExpr(
        t,
        "Align(alignment: Alignment.bottomRight, widthFactor: 2.0, "
        "heightFactor: 3.0, child: Text('a'))",
      );
      final a = above<Align>('a');
      expect(a.alignment, Alignment.bottomRight);
      expect(a.widthFactor, 2.0);
      expect(a.heightFactor, 3.0);
    });

    testWidgets('AspectRatio', (t) async {
      await pumpExpr(
        t,
        "Center(child: AspectRatio(aspectRatio: 2.0, "
        "child: Container(color: Colors.red, child: Text('ar'))))",
      );
      expect(above<AspectRatio>('ar').aspectRatio, 2.0);
      final size = t.getSize(find.byType(AspectRatio));
      expect(size.width / size.height, closeTo(2.0, 0.001));
    });

    testWidgets('Baseline', (t) async {
      await pumpExpr(
        t,
        "Baseline(baseline: 10.0, baselineType: TextBaseline.alphabetic, "
        "child: Text('b'))",
      );
      final b = above<Baseline>('b');
      expect(b.baseline, 10.0);
      expect(b.baselineType, TextBaseline.alphabetic);
    });

    testWidgets('ClipRRect', (t) async {
      await pumpExpr(
        t,
        "ClipRRect(borderRadius: BorderRadius.circular(4), "
        "clipBehavior: Clip.antiAlias, child: Text('clip'))",
      );
      final c = above<ClipRRect>('clip');
      expect(c.borderRadius, BorderRadius.circular(4));
      expect(c.clipBehavior, Clip.antiAlias);
    });

    testWidgets('ColoredBox', (t) async {
      await pumpExpr(t, "ColoredBox(color: Colors.amber, child: Text('cb'))");
      expect(above<ColoredBox>('cb').color, Colors.amber);
    });

    testWidgets('Directionality', (t) async {
      await pumpExpr(
        t,
        "Directionality(textDirection: TextDirection.rtl, child: Text('d'))",
      );
      expect(above<Directionality>('d').textDirection, TextDirection.rtl);
    });

    testWidgets('Row with every declared argument and children', (t) async {
      await pumpExpr(
        t,
        "Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, "
        "crossAxisAlignment: CrossAxisAlignment.center, "
        "mainAxisSize: MainAxisSize.max, textDirection: TextDirection.ltr, "
        "verticalDirection: VerticalDirection.down, "
        "children: [Text('r1'), Expanded(flex: 2, child: Text('r2')), "
        "Spacer(flex: 1), Text('r3')])",
      );
      final row = above<Row>('r1');
      expect(row.mainAxisAlignment, MainAxisAlignment.spaceBetween);
      expect(row.crossAxisAlignment, CrossAxisAlignment.center);
      expect(row.mainAxisSize, MainAxisSize.max);
      expect(row.textDirection, TextDirection.ltr);
      expect(row.verticalDirection, VerticalDirection.down);
      expect(row.children.length, 4);
      expect(above<Expanded>('r2').flex, 2);
      expect(find.byType(Spacer), findsOneWidget);
    });

    testWidgets('Expanded without an explicit flex defaults to 1', (t) async {
      await pumpExpr(
        t,
        "Row(children: [Text('a'), Expanded(child: Text('b'))])",
      );
      expect(above<Expanded>('b').flex, 1);
      expect(t.takeException(), isNull);
    });

    testWidgets('Spacer without an explicit flex defaults to 1', (t) async {
      await pumpExpr(t, "Row(children: [Text('a'), Spacer(), Text('b')])");
      expect(t.widget<Spacer>(find.byType(Spacer)).flex, 1);
      expect(t.takeException(), isNull);
    });

    testWidgets('Column with every bound argument', (t) async {
      await pumpExpr(
        t,
        "Column(mainAxisAlignment: MainAxisAlignment.center, "
        "crossAxisAlignment: CrossAxisAlignment.start, "
        "mainAxisSize: MainAxisSize.min, "
        "children: [Text('c1'), Text('c2')])",
      );
      final col = above<Column>('c1');
      expect(col.mainAxisAlignment, MainAxisAlignment.center);
      expect(col.crossAxisAlignment, CrossAxisAlignment.start);
      expect(col.mainAxisSize, MainAxisSize.min);
      expect(col.children.length, 2);
      expect(t.getTopLeft(find.text('c1')).dy,
          lessThan(t.getTopLeft(find.text('c2')).dy));
    });

    testWidgets('Spacer with flex pushes children apart', (t) async {
      await pumpExpr(
        t,
        "Column(children: [Text('a'), Spacer(flex: 3), Text('b')])",
      );
      expect(t.widget<Spacer>(find.byType(Spacer)).flex, 3);
      expect(t.getTopLeft(find.text('b')).dy,
          greaterThan(t.getTopLeft(find.text('a')).dy + 100));
    });

    testWidgets('FittedBox', (t) async {
      await pumpExpr(
        t,
        "FittedBox(fit: BoxFit.contain, alignment: Alignment.center, "
        "child: Text('fit'))",
      );
      final f = above<FittedBox>('fit');
      expect(f.fit, BoxFit.contain);
      expect(f.alignment, Alignment.center);
    });

    testWidgets('FractionallySizedBox', (t) async {
      await pumpExpr(
        t,
        "FractionallySizedBox(widthFactor: 0.5, heightFactor: 0.25, "
        "alignment: Alignment.center, child: Container(color: Colors.red, "
        "child: Text('fr')))",
      );
      final f = above<FractionallySizedBox>('fr');
      expect(f.widthFactor, 0.5);
      expect(f.heightFactor, 0.25);
      expect(f.alignment, Alignment.center);
    });

    testWidgets('SizedBox default / shrink', (t) async {
      await pumpExpr(
        t,
        "Column(children: [SizedBox(width: 10, height: 20, child: Text('s1')), "
        "SizedBox.shrink(child: Text('s2'))])",
      );
      final s = above<SizedBox>('s1');
      expect(s.width, 10);
      expect(s.height, 20);
      final shrink = above<SizedBox>('s2');
      expect(shrink.width, 0.0);
      expect(shrink.height, 0.0);
    });

    testWidgets('SizedBox.expand fills its parent', (t) async {
      await pumpExpr(t, "SizedBox.expand(child: Text('s3'))");
      final expand = above<SizedBox>('s3');
      expect(expand.width, double.infinity);
      expect(expand.height, double.infinity);
      expect(
          t.getSize(find.byWidget(expand)), t.getSize(find.byType(Scaffold)));
    });

    testWidgets('Stack with Positioned', (t) async {
      await pumpExpr(
        t,
        "Stack(alignment: Alignment.topLeft, textDirection: TextDirection.ltr, "
        "children: [Container(width: 50, height: 50, color: Colors.red), "
        "Positioned(left: 1.0, top: 2.0, child: Text('pos')), "
        "Positioned(right: 3.0, bottom: 4.0, width: 20.0, height: 21.0, "
        "child: Text('pos2'))])",
      );
      final stack = above<Stack>('pos');
      expect(stack.alignment, Alignment.topLeft);
      expect(stack.textDirection, TextDirection.ltr);
      final p = above<Positioned>('pos');
      expect(p.left, 1.0);
      expect(p.top, 2.0);
      final p2 = above<Positioned>('pos2');
      expect(p2.right, 3.0);
      expect(p2.bottom, 4.0);
      expect(p2.width, 20.0);
      expect(p2.height, 21.0);
    });

    for (final fit in ['loose', 'expand', 'passthrough']) {
      knownBug(
        'Stack(fit: StackFit.$fit)',
        (t) async {
          await pumpExpr(
            t,
            "Stack(fit: StackFit.$fit, children: [Text('a')])",
          );
          expect(above<Stack>('a').fit, StackFit.values.byName(fit));
        },
        reason: 'StackFit enum values are not registered at runtime',
        failsWith: "'StackFit'",
      );
    }

    knownBug(
      'Builder(builder: ...)',
      (t) async {
        await pumpExpr(
          t,
          "Builder(builder: (BuildContext context) { return Text('built'); })",
        );
        expect(find.text('built'), findsOneWidget);
      },
      reason: 'Builder wrapper throws UnimplementedError while building',
      failsWith: 'UnimplementedError',
    );

    testWidgets('Icon', (t) async {
      await pumpExpr(t, 'Icon(Icons.home, size: 30, color: Colors.blue)');
      final i = t.widget<Icon>(find.byType(Icon));
      expect(i.icon, Icons.home);
      expect(i.size, 30);
      expect(i.color, Colors.blue);
    });

    testWidgets('IconData construction', (t) async {
      await pumpExpr(t, "Icon(IconData(0xe318, fontFamily: 'MaterialIcons'))");
      final i = t.widget<Icon>(find.byType(Icon));
      expect(i.icon!.codePoint, 0xe318);
      expect(i.icon!.fontFamily, 'MaterialIcons');
    });

    testWidgets('ListView children', (t) async {
      await pumpExpr(
        t,
        "ListView(scrollDirection: Axis.vertical, padding: EdgeInsets.all(8), "
        "children: [Text('l1'), Text('l2')])",
      );
      expect(find.text('l1'), findsOneWidget);
      expect(find.text('l2'), findsOneWidget);
      final lv = t.widget<ListView>(find.byType(ListView));
      expect(lv.scrollDirection, Axis.vertical);
      expect(lv.padding, const EdgeInsets.all(8));
    });

    testWidgets('ListView horizontal', (t) async {
      await pumpExpr(
        t,
        "ListView(scrollDirection: Axis.horizontal, "
        "children: [Text('h1'), Text('h2')])",
      );
      expect(t.widget<ListView>(find.byType(ListView)).scrollDirection,
          Axis.horizontal);
      expect(find.text('h2'), findsOneWidget);
    });

    for (final n in [0, 1, 3, 50]) {
      testWidgets('ListView.builder with $n items', (t) async {
        await pumpExpr(
          t,
          'ListView.builder(itemCount: $n, itemBuilder: (context, index) { '
          "return SizedBox(height: 40, child: Text('item \$index')); })",
        );
        if (n == 0) {
          expect(find.textContaining('item'), findsNothing);
        } else {
          expect(find.text('item 0'), findsOneWidget);
        }
        if (n == 50) {
          // lazily built: not every item is on screen
          expect(find.text('item 49'), findsNothing);
          await t.scrollUntilVisible(find.text('item 49'), 200);
          expect(find.text('item 49'), findsOneWidget);
        }
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('GestureDetector fires tap callbacks', (t) async {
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
        behavior: HitTestBehavior.opaque,
        onTap: () { setState(() { log = 'tap'; }); },
        onDoubleTap: () { setState(() { log = 'double'; }); },
        onLongPress: () { setState(() { log = 'long'; }); },
        child: Container(width: 100, height: 100, color: Colors.red, child: Text('target')),
      ),
      Text('log:' + log),
    ]);
  }
}
''');
      expect(find.text('log:none'), findsOneWidget);
      await t.tap(find.text('target'));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('log:tap'), findsOneWidget);
      await t.longPress(find.text('target'));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('log:long'), findsOneWidget);
      await t.tap(find.text('target'));
      await t.pump(const Duration(milliseconds: 50));
      await t.tap(find.text('target'));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('log:double'), findsOneWidget);
    });

    testWidgets('SafeArea', (t) async {
      await pumpExpr(t, "SafeArea(child: Text('safe'))");
      expect(find.text('safe'), findsOneWidget);
      expect(above<SafeArea>('safe'), isA<SafeArea>());
    });

    testWidgets('Image.memory renders an Image widget', (t) async {
      await pumpExpr(
        t,
        'Image.memory(Uint8List.fromList(_png), width: 10.0, height: 12.0, '
        'fit: BoxFit.cover, alignment: Alignment.topLeft, '
        'filterQuality: FilterQuality.low)',
        extra: _pngSource,
      );
      final img = t.widget<Image>(find.byType(Image));
      expect(img.width, 10.0);
      expect(img.height, 12.0);
      expect(img.fit, BoxFit.cover);
      expect(img.alignment, Alignment.topLeft);
      expect(img.filterQuality, FilterQuality.low);
      expect(img.image, isA<MemoryImage>());
      expect(t.takeException(), isNull);
    });

    testWidgets('Image(image: MemoryImage(...)) with colour and scale',
        (t) async {
      await pumpExpr(
        t,
        'Image(image: MemoryImage(Uint8List.fromList(_png), scale: 2.0), '
        'width: 6.0, color: Colors.red)',
        extra: _pngSource,
      );
      final img = t.widget<Image>(find.byType(Image));
      expect((img.image as MemoryImage).scale, 2.0);
      expect(img.color, Colors.red);
      expect(img.width, 6.0);
    });

    testWidgets('Image.memory with invalid bytes reports an image error',
        (t) async {
      Object? error;
      try {
        await pumpExpr(
          t,
          'Image.memory(Uint8List.fromList([0, 1, 2]))',
          extra: "import 'dart:typed_data';",
        );
      } catch (e) {
        error = e;
      }
      // the codec fails asynchronously; give it real time and another frame
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)));
      await t.pump();
      error ??= t.takeException();
      expect(error, isNotNull);
      expect(error.toString(), contains('Invalid image data'));
    });

    for (final c in {
      'Image.network': "Image.network('http://localhost/x.png', width: 10.0)",
      'Image(image: NetworkImage)':
          "Image(image: NetworkImage('http://localhost/x.png'))",
      'Image.asset': "Image.asset('assets/none.png', width: 10.0)",
    }.entries) {
      testWidgets('${c.key} is blocked by the default security policy',
          (t) async {
        Object? thrown;
        try {
          await pumpExpr(t, c.value);
        } catch (e) {
          thrown = e;
        }
        thrown ??= t.takeException();
        expect(thrown, isNotNull);
        expect(safeError(thrown!), contains('denied'));
      });
    }

    knownBug(
      'Image(image: ResizeImage(provider, width: 4))',
      (t) async {
        await pumpExpr(
          t,
          "Image(image: ResizeImage(MemoryImage(Uint8List.fromList(_png)), "
          "width: 4))",
          extra: _pngSource,
        );
        expect(find.byType(Image), findsOneWidget);
      },
      reason: 'ResizeImage declares allowUpscaling but not width/height',
      failsWith: 'No named parameter "width"',
    );

    knownBug(
      'WidgetsApp(builder:) renders the returned widget',
      (t) async {
        final widget = evalWidget(withHeader('''
class W extends StatelessWidget {
  W();
  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      color: Colors.blue,
      title: 'widgets app',
      builder: (BuildContext context, Widget? child) {
        return Directionality(textDirection: TextDirection.ltr, child: Text('widgets home'));
      },
    );
  }
}
'''));
        await t.pumpWidget(widget);
        expect(find.text('widgets home'), findsOneWidget);
      },
      reason: 'builder result is cast to Widget without unwrapping the wrapper',
      failsWith: "'\$Directionality' is not a subtype of type 'Widget'",
    );

    testWidgets('ScaffoldMessenger wrapper widget', (t) async {
      await pumpExpr(t, "ScaffoldMessenger(child: Text('inside'))");
      expect(find.text('inside'), findsOneWidget);
      expect(find.byType(ScaffoldMessenger), findsWidgets);
    });

    testWidgets('Navigator.of(context) is reachable', (t) async {
      await pumpExpr(t, 'Text(Navigator.of(context).canPop().toString())');
      expect(find.text('false'), findsOneWidget);
    });

    knownBug(
      'Navigator.canPop(context) static helper',
      (t) async {
        await pumpExpr(t, 'Text(Navigator.canPop(context).toString())');
        expect(find.text('false'), findsOneWidget);
      },
      reason: 'static Navigator.canPop is not bound',
      failsWith: 'Cannot find static method Navigator.canPop',
    );

    knownBug(
      'Key can be constructed: Text(key: Key("k"))',
      (t) async {
        await pumpExpr(t, "Text('a', key: Key('k'))");
        expect(t.widget<Text>(find.text('a')).key, const Key('k'));
      },
      reason: 'Key has no registered constructor (factory Key(String))',
      failsWith: 'does not have a default constructor',
    );

    knownBug(
      'ValueKey can be constructed',
      (t) async {
        await pumpExpr(t, "Text('a', key: ValueKey('k'))");
        expect(t.widget<Text>(find.text('a')).key, const ValueKey('k'));
      },
      reason: 'ValueKey is not bound',
      failsWith: 'Could not find declaration "ValueKey"',
    );

    for (final name in [
      'MediaQuery',
      'Material',
      'CircularProgressIndicator',
      'Divider',
      'Opacity',
      'Wrap',
      'SingleChildScrollView',
      'Flexible',
      'ConstrainedBox',
    ]) {
      // Documents the unbound surface so adding a binding is noticed.
      test('$name is not bound (update this list when it is)', () {
        expect(
          () => evalWidget(statelessSource('$name()')),
          throwsA(
            predicate(
              (e) => e.toString().contains('Could not find declaration'),
            ),
          ),
        );
      });
    }
  });
}

const _pngSource = """
import 'dart:typed_data';
final List<int> _png = [137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 1, 0, 0, 0, 1, 8, 6, 0, 0, 0, 31, 21, 196, 137, 0, 0, 0, 13, 73, 68, 65, 84, 120, 156, 99, 248, 15, 4, 0, 9, 251, 3, 253, 227, 85, 242, 156, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130];
""";
