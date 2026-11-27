import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

/// Container decoration/padding/etc. built by interpreted code, read back as
/// the real Flutter objects.
Container _container(WidgetTester t) =>
    t.widget<Container>(find.byType(Container));

void main() {
  group('EdgeInsets', () {
    final cases = <String, EdgeInsets>{
      'EdgeInsets.all(8)': const EdgeInsets.all(8),
      'EdgeInsets.all(0)': EdgeInsets.zero,
      'EdgeInsets.all(0.5)': const EdgeInsets.all(0.5),
      'EdgeInsets.all(1000000)': const EdgeInsets.all(1000000),
      'EdgeInsets.symmetric(horizontal: 3, vertical: 5)':
          const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
      'EdgeInsets.symmetric(horizontal: 3)':
          const EdgeInsets.symmetric(horizontal: 3),
      'EdgeInsets.symmetric(vertical: 5)':
          const EdgeInsets.symmetric(vertical: 5),
      'EdgeInsets.only(left: 1, top: 2, right: 3, bottom: 4)':
          const EdgeInsets.only(left: 1, top: 2, right: 3, bottom: 4),
      'EdgeInsets.only(top: 2)': const EdgeInsets.only(top: 2),
      'EdgeInsets.only()': EdgeInsets.zero,
      'EdgeInsets.fromLTRB(1, 2, 3, 4)': const EdgeInsets.fromLTRB(1, 2, 3, 4),
      'EdgeInsets.fromLTRB(1.5, 2.5, 3.5, 4.5)':
          const EdgeInsets.fromLTRB(1.5, 2.5, 3.5, 4.5),
    };
    for (final c in cases.entries) {
      testWidgets(c.key, (t) async {
        await pumpExpr(t, "Padding(padding: ${c.key}, child: Text('p'))");
        expect(above<Padding>('p').padding, c.value);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('same value through Container.padding and margin', (t) async {
      await pumpExpr(
        t,
        'Container(padding: EdgeInsets.all(2), margin: EdgeInsets.all(3))',
      );
      expect(_container(t).padding, const EdgeInsets.all(2));
      expect(_container(t).margin, const EdgeInsets.all(3));
    });
  });

  group('Color', () {
    final cases = <String, Color>{
      'Color(0xFF112233)': const Color(0xFF112233),
      'Color(0x00000000)': const Color(0x00000000),
      'Color(0xFFFFFFFF)': const Color(0xFFFFFFFF),
      'Color(0x80FF0000)': const Color(0x80FF0000),
      'Colors.red': Colors.red,
      'Colors.green': Colors.green,
      'Colors.blue': Colors.blue,
      'Colors.amber': Colors.amber,
      'Colors.grey': Colors.grey,
      'Colors.white': Colors.white,
      'Colors.black': Colors.black,
      'Colors.transparent': Colors.transparent,
      'Colors.orange': Colors.orange,
      'Colors.purple': Colors.purple,
      'Colors.teal': Colors.teal,
      'Colors.yellow': Colors.yellow,
      'Colors.pink': Colors.pink,
    };
    for (final c in cases.entries) {
      testWidgets(c.key, (t) async {
        await pumpExpr(t, 'Container(color: ${c.key})');
        expect(_container(t).color, c.value);
      });
    }

    testWidgets('ColoredBox via Colors.redAccent-free swatches', (t) async {
      await pumpExpr(t, "ColoredBox(color: Colors.indigo, child: Text('x'))");
      expect(above<ColoredBox>('x').color, Colors.indigo);
    });

    testWidgets(
        'Color.withAlpha-free: Color.fromARGB-free ColorSwatch is '
        'still a Color', (t) async {
      await pumpExpr(t, "ColoredBox(color: Colors.red, child: Text('x'))");
      expect(above<ColoredBox>('x').color, isA<Color>());
      expect(above<ColoredBox>('x').color.toARGB32(), Colors.red.toARGB32());
    });

    testWidgets('Colors.red.computeLuminance() is callable', (t) async {
      await pumpExpr(
        t,
        'Text(Colors.red.computeLuminance() > 0.0 ? "lum" : "dark")',
      );
      expect(find.text('lum'), findsOneWidget);
    });

    knownBug(
      'Color.fromARGB',
      (t) async {
        await pumpExpr(t, 'Container(color: Color.fromARGB(255, 1, 2, 3))');
        expect(_container(t).color, const Color.fromARGB(255, 1, 2, 3));
      },
      reason: 'declared for compile, no runtime constructor registered',
      failsWith: 'nonexistent external function',
    );

    knownBug(
      'Color.fromRGBO with a fractional opacity',
      (t) async {
        await pumpExpr(t, 'Container(color: Color.fromRGBO(1, 2, 3, 0.5))');
        expect(_container(t).color, const Color.fromRGBO(1, 2, 3, 0.5));
      },
      reason: 'opacity parameter declared as int instead of double',
      failsWith: 'Cannot assign argument of type double',
    );

    knownBug(
      'Colors.red.withAlpha(100)',
      (t) async {
        await pumpExpr(t, 'Container(color: Colors.red.withAlpha(100))');
        expect(_container(t).color, Colors.red.withAlpha(100));
      },
      reason: 'MaterialColor.withAlpha result mis-typed (double vs int)',
      failsWith: "type 'double' is not a subtype of type 'int'",
    );

    knownBug(
      'Colors.red.shade500',
      (t) async {
        await pumpExpr(t, 'Container(color: Colors.red.shade500)');
        expect(_container(t).color, Colors.red.shade500);
      },
      reason: 'shade getters are not bound (RangeError in the interpreter)',
      failsWith: 'RangeError',
    );

    knownBug(
      'Colors.red[500]',
      (t) async {
        await pumpExpr(t, 'Container(color: Colors.red[500])');
        expect(_container(t).color, Colors.red[500]);
      },
      reason: 'MaterialColor operator [] is not bound',
      failsWith: 'Unknown method MaterialColor.[]',
    );

    knownBug(
      'Colors.blueAccent (MaterialAccentColor)',
      (t) async {
        await pumpExpr(t, 'Container(color: Colors.blueAccent)');
        expect(_container(t).color, Colors.blueAccent);
      },
      reason: 'accent swatch map arrives as Map<dynamic,dynamic>',
      failsWith: "type '_Map<dynamic, dynamic>'",
    );

    knownBug(
      'Colors.blue.withOpacity(0.5)',
      (t) async {
        await pumpExpr(t, 'Container(color: Colors.blue.withOpacity(0.5))');
        expect(_container(t).color, Colors.blue.withValues(alpha: 0.5));
      },
      reason: 'Color.withOpacity is not bound',
      failsWith: 'Unknown method MaterialColor.withOpacity',
    );

    knownBug(
      'Color.value read-back (Color(0xFF112233).value)',
      (t) async {
        await pumpExpr(t, 'Text(Color(0xFF112233).value.toString())');
        expect(find.text('${0xFF112233}'), findsOneWidget);
      },
      reason: 'Color getters are not bound',
      failsWith: 'UnimplementedError',
    );
  });

  group('BorderRadius / Radius', () {
    final cases = <String, BorderRadius>{
      'BorderRadius.circular(8)': BorderRadius.circular(8),
      'BorderRadius.circular(0)': BorderRadius.zero,
      'BorderRadius.all(Radius.circular(4))':
          const BorderRadius.all(Radius.circular(4)),
      'BorderRadius.all(Radius.elliptical(4, 6))':
          const BorderRadius.all(Radius.elliptical(4, 6)),
    };
    for (final c in cases.entries) {
      testWidgets(c.key, (t) async {
        await pumpExpr(
          t,
          "ClipRRect(borderRadius: ${c.key}, child: Text('r'))",
        );
        expect(above<ClipRRect>('r').borderRadius, c.value);
      });
    }

    knownBug(
      'BoxDecoration(borderRadius:) reaches the real decoration',
      (t) async {
        await pumpExpr(
          t,
          'Container(decoration: BoxDecoration(borderRadius: '
          'BorderRadius.circular(12)))',
        );
        expect((_container(t).decoration as BoxDecoration).borderRadius,
            BorderRadius.circular(12));
      },
      reason: 'declared parameter is not forwarded by BoxDecoration.\$new',
    );

    knownBug(
      'BorderRadius.vertical(top:, bottom:)',
      (t) async {
        await pumpExpr(
          t,
          "ClipRRect(borderRadius: BorderRadius.vertical(top: Radius.circular(3), "
          "bottom: Radius.circular(5)), child: Text('r'))",
        );
        expect(
          above<ClipRRect>('r').borderRadius,
          const BorderRadius.vertical(
            top: Radius.circular(3),
            bottom: Radius.circular(5),
          ),
        );
      },
      reason: 'top/bottom declared positional, Flutter uses named',
      failsWith: 'Not enough positional arguments',
    );

    knownBug(
      'BorderRadius.horizontal(left:, right:)',
      (t) async {
        await pumpExpr(
          t,
          "ClipRRect(borderRadius: BorderRadius.horizontal(left: Radius.circular(3), "
          "right: Radius.circular(5)), child: Text('r'))",
        );
        expect(
          above<ClipRRect>('r').borderRadius,
          const BorderRadius.horizontal(
            left: Radius.circular(3),
            right: Radius.circular(5),
          ),
        );
      },
      reason: 'left/right declared positional, Flutter uses named',
      failsWith: 'Not enough positional arguments',
    );

    knownBug(
      'BorderRadius.only with a subset of the corners',
      (t) async {
        await pumpExpr(
          t,
          "ClipRRect(borderRadius: BorderRadius.only(topLeft: Radius.circular(1)), "
          "child: Text('r'))",
        );
        expect(above<ClipRRect>('r').borderRadius,
            const BorderRadius.only(topLeft: Radius.circular(1)));
      },
      reason:
          'all four corners are null-checked, Flutter defaults them to zero',
      failsWith: 'Null check operator',
    );

    testWidgets('BorderRadius.only with all four corners', (t) async {
      await pumpExpr(
        t,
        "ClipRRect(borderRadius: BorderRadius.only(topLeft: Radius.circular(1), "
        "topRight: Radius.circular(2), bottomLeft: Radius.circular(3), "
        "bottomRight: Radius.circular(4)), child: Text('r'))",
      );
      expect(
        above<ClipRRect>('r').borderRadius,
        const BorderRadius.only(
          topLeft: Radius.circular(1),
          topRight: Radius.circular(2),
          bottomLeft: Radius.circular(3),
          bottomRight: Radius.circular(4),
        ),
      );
    });

    knownBug(
      'ClipRRect without borderRadius',
      (t) async {
        await pumpExpr(t, "ClipRRect(child: Text('r'))");
        expect(above<ClipRRect>('r').borderRadius, BorderRadius.zero);
      },
      reason: 'null passed where Flutter applies the BorderRadius.zero default',
      failsWith: "'BorderRadiusGeometry'",
    );
  });

  group('Border / BorderSide / BoxDecoration', () {
    testWidgets('Border.all with colour and width', (t) async {
      await pumpExpr(
        t,
        'Container(decoration: BoxDecoration(border: Border.all('
        'color: Colors.red, width: 3.0)))',
      );
      final b = (_container(t).decoration as BoxDecoration).border! as Border;
      expect(b, Border.all(color: Colors.red, width: 3.0));
      expect(b.isUniform, isTrue);
    });

    knownBug(
      'Border.all(style: BorderStyle.solid)',
      (t) async {
        await pumpExpr(
          t,
          'Container(decoration: BoxDecoration(border: '
          'Border.all(style: BorderStyle.solid)))',
        );
      },
      reason: 'BorderStyle enum values are not registered at runtime',
      failsWith: "'BorderStyle'",
    );

    testWidgets('Border.all defaults', (t) async {
      await pumpExpr(
        t,
        'Container(decoration: BoxDecoration(border: Border.all()))',
      );
      expect((_container(t).decoration as BoxDecoration).border, Border.all());
    });

    testWidgets('Border.symmetric', (t) async {
      await pumpExpr(
        t,
        'Container(decoration: BoxDecoration(border: Border.symmetric('
        'vertical: BorderSide(color: Colors.red, width: 2.0), '
        'horizontal: BorderSide(color: Colors.blue, width: 1.0))))',
      );
      final b = (_container(t).decoration as BoxDecoration).border! as Border;
      expect(b.left, const BorderSide(color: Colors.red, width: 2.0));
      expect(b.right, const BorderSide(color: Colors.red, width: 2.0));
      expect(b.top, const BorderSide(color: Colors.blue, width: 1.0));
      expect(b.bottom, const BorderSide(color: Colors.blue, width: 1.0));
    });

    knownBug(
      'Border.fromBorderSide(side) positional argument',
      (t) async {
        await pumpExpr(
          t,
          'Container(decoration: BoxDecoration(border: '
          'Border.fromBorderSide(BorderSide(color: Colors.green, width: 4.0))))',
        );
        expect(
          (_container(t).decoration as BoxDecoration).border,
          Border.fromBorderSide(
            const BorderSide(color: Colors.green, width: 4.0),
          ),
        );
      },
      reason:
          'side declared as a named parameter, Flutter takes it positionally',
    );

    knownBug(
      'Border(top:, right:, bottom:, left:) constructor',
      (t) async {
        await pumpExpr(
          t,
          'Container(decoration: BoxDecoration(border: Border('
          'top: BorderSide(width: 1.0), right: BorderSide(width: 2.0), '
          'bottom: BorderSide(width: 3.0), left: BorderSide(width: 4.0))))',
        );
      },
      reason: 'Border is not declared as a subtype of BoxBorder',
      failsWith: 'Cannot assign argument of type Border',
    );

    testWidgets('BoxDecoration colour + border together', (t) async {
      await pumpExpr(
        t,
        'Container(width: 40, height: 40, decoration: BoxDecoration('
        'color: Colors.green, border: Border.all(width: 2.0)))',
      );
      final d = _container(t).decoration as BoxDecoration;
      expect(d.color, Colors.green);
      expect((d.border! as Border).top.width, 2.0);
      expect(t.takeException(), isNull);
    });

    testWidgets('BoxDecoration with no arguments', (t) async {
      await pumpExpr(t, 'Container(decoration: BoxDecoration())');
      final d = _container(t).decoration as BoxDecoration;
      expect(d.color, isNull);
      expect(d.border, isNull);
    });

    testWidgets('foregroundDecoration', (t) async {
      await pumpExpr(
        t,
        'Container(foregroundDecoration: BoxDecoration(color: Colors.red))',
      );
      expect((_container(t).foregroundDecoration as BoxDecoration).color,
          Colors.red);
    });

    for (final v in ['solid', 'none']) {
      knownBug(
        'BorderStyle.$v',
        (t) async {
          await pumpExpr(
            t,
            'Container(decoration: BoxDecoration(border: '
            'Border.all(style: BorderStyle.$v)))',
          );
          final b =
              (_container(t).decoration as BoxDecoration).border! as Border;
          expect(b.top.style, BorderStyle.values.byName(v));
        },
        reason: 'BorderStyle enum values are not registered at runtime',
        failsWith: "'BorderStyle'",
      );
    }
  });

  group('Alignment', () {
    final cases = <String, Alignment>{
      'Alignment.topLeft': Alignment.topLeft,
      'Alignment.topCenter': Alignment.topCenter,
      'Alignment.topRight': Alignment.topRight,
      'Alignment.centerLeft': Alignment.centerLeft,
      'Alignment.center': Alignment.center,
      'Alignment.centerRight': Alignment.centerRight,
      'Alignment.bottomLeft': Alignment.bottomLeft,
      'Alignment.bottomCenter': Alignment.bottomCenter,
      'Alignment.bottomRight': Alignment.bottomRight,
    };
    for (final c in cases.entries) {
      testWidgets(c.key, (t) async {
        await pumpExpr(t, "Align(alignment: ${c.key}, child: Text('a'))");
        expect(above<Align>('a').alignment, c.value);
      });
    }
    knownBug(
      'Alignment(x, y) constructor',
      (t) async {
        await pumpExpr(
            t, "Align(alignment: Alignment(0.5, -0.25), child: Text('a'))");
        expect(above<Align>('a').alignment, const Alignment(0.5, -0.25));
      },
      reason:
          'x and y declared as named parameters, Flutter takes them positionally',
      failsWith: 'Null check operator',
    );

    testWidgets('Container.alignment and transformAlignment', (t) async {
      await pumpExpr(
        t,
        'Container(alignment: Alignment.bottomRight, '
        'transformAlignment: Alignment.topLeft)',
      );
      expect(_container(t).alignment, Alignment.bottomRight);
      expect(_container(t).transformAlignment, Alignment.topLeft);
    });
  });

  group('BoxConstraints', () {
    final cases = <String, BoxConstraints>{
      'BoxConstraints(minWidth: 1, maxWidth: 2, minHeight: 3, maxHeight: 4)':
          const BoxConstraints(
        minWidth: 1,
        maxWidth: 2,
        minHeight: 3,
        maxHeight: 4,
      ),
      'BoxConstraints()': const BoxConstraints(),
      'BoxConstraints(maxWidth: 100)': const BoxConstraints(maxWidth: 100),
      'BoxConstraints.tightFor(width: 10, height: 20)':
          const BoxConstraints.tightFor(width: 10, height: 20),
      'BoxConstraints.tightFor(width: 10)':
          const BoxConstraints.tightFor(width: 10),
      'BoxConstraints.tightForFinite(width: 10, height: 20)':
          const BoxConstraints.tightForFinite(width: 10, height: 20),
      'BoxConstraints.expand(width: 5, height: 6)':
          const BoxConstraints.expand(width: 5, height: 6),
      'BoxConstraints.expand()': const BoxConstraints.expand(),
    };
    for (final c in cases.entries) {
      testWidgets(c.key, (t) async {
        await pumpExpr(t, 'Container(constraints: ${c.key})');
        expect(_container(t).constraints, c.value);
      });
    }
  });

  group('TextStyle / FontWeight / FontStyle', () {
    for (final w in [
      'w100',
      'w200',
      'w300',
      'w400',
      'w500',
      'w600',
      'w700',
      'w800',
      'w900',
      'normal',
      'bold',
    ]) {
      testWidgets('FontWeight.$w', (t) async {
        await pumpExpr(
            t, "Text('x', style: TextStyle(fontWeight: FontWeight.$w))");
        final expected = {
          'w100': FontWeight.w100,
          'w200': FontWeight.w200,
          'w300': FontWeight.w300,
          'w400': FontWeight.w400,
          'w500': FontWeight.w500,
          'w600': FontWeight.w600,
          'w700': FontWeight.w700,
          'w800': FontWeight.w800,
          'w900': FontWeight.w900,
          'normal': FontWeight.normal,
          'bold': FontWeight.bold,
        }[w];
        expect(t.widget<Text>(find.text('x')).style!.fontWeight, expected);
      });
    }
    for (final s in ['normal', 'italic']) {
      testWidgets('FontStyle.$s', (t) async {
        await pumpExpr(
            t, "Text('x', style: TextStyle(fontStyle: FontStyle.$s))");
        expect(t.widget<Text>(find.text('x')).style!.fontStyle,
            FontStyle.values.byName(s));
      });
    }
    final sizes = {
      '0': 0.0,
      '1': 1.0,
      '12': 12.0,
      '12.5': 12.5,
      '96': 96.0,
      '1000': 1000.0,
    };
    for (final e in sizes.entries) {
      testWidgets('fontSize ${e.key}', (t) async {
        await pumpExpr(t, "Text('x', style: TextStyle(fontSize: ${e.key}))");
        expect(t.widget<Text>(find.text('x')).style!.fontSize, e.value);
      });
    }
    testWidgets('empty TextStyle()', (t) async {
      await pumpExpr(t, "Text('x', style: TextStyle())");
      final st = t.widget<Text>(find.text('x')).style!;
      expect(st.fontSize, isNull);
      expect(st.color, isNull);
    });
    testWidgets('negative letterSpacing and fractional height', (t) async {
      await pumpExpr(
        t,
        "Text('x', style: TextStyle(letterSpacing: -1.5, height: 0.8))",
      );
      final st = t.widget<Text>(find.text('x')).style!;
      expect(st.letterSpacing, -1.5);
      expect(st.height, 0.8);
    });
    testWidgets('TextSpan with style, semanticsLabel and nested children',
        (t) async {
      await pumpExpr(
        t,
        "Text.rich(TextSpan(text: 'a', style: TextStyle(fontSize: 11), "
        "semanticsLabel: 'label', children: [TextSpan(text: 'b', "
        "style: TextStyle(color: Colors.red)), TextSpan(text: 'c')]))",
      );
      final span =
          t.widget<Text>(find.byType(Text).first).textSpan! as TextSpan;
      expect(span.text, 'a');
      expect(span.style!.fontSize, 11);
      expect(span.semanticsLabel, 'label');
      expect(span.children!.length, 2);
      expect((span.children![0] as TextSpan).style!.color, Colors.red);
    });
  });

  group('enums', () {
    for (final v in [
      'start',
      'end',
      'center',
      'spaceBetween',
      'spaceAround',
      'spaceEvenly'
    ]) {
      testWidgets('MainAxisAlignment.$v', (t) async {
        await pumpExpr(
          t,
          "Column(mainAxisAlignment: MainAxisAlignment.$v, children: [Text('x')])",
        );
        expect(above<Column>('x').mainAxisAlignment,
            MainAxisAlignment.values.byName(v));
      });
    }
    for (final v in ['start', 'end', 'center', 'stretch', 'baseline']) {
      testWidgets('CrossAxisAlignment.$v', (t) async {
        final tb =
            v == 'baseline' ? ', textBaseline: TextBaseline.alphabetic' : '';
        await pumpExpr(
          t,
          "Column(crossAxisAlignment: CrossAxisAlignment.$v$tb, children: [Text('x')])",
        );
        expect(above<Column>('x').crossAxisAlignment,
            CrossAxisAlignment.values.byName(v));
      });
    }
    for (final v in ['min', 'max']) {
      testWidgets('MainAxisSize.$v', (t) async {
        await pumpExpr(
            t, "Row(mainAxisSize: MainAxisSize.$v, children: [Text('x')])");
        expect(above<Row>('x').mainAxisSize, MainAxisSize.values.byName(v));
      });
    }
    for (final v in ['up', 'down']) {
      testWidgets('VerticalDirection.$v', (t) async {
        await pumpExpr(
          t,
          "Column(verticalDirection: VerticalDirection.$v, children: [Text('x')])",
        );
        expect(above<Column>('x').verticalDirection,
            VerticalDirection.values.byName(v));
      });
    }
    for (final v in ['ltr', 'rtl']) {
      testWidgets('TextDirection.$v', (t) async {
        await pumpExpr(
          t,
          "Directionality(textDirection: TextDirection.$v, child: Text('x'))",
        );
        expect(above<Directionality>('x').textDirection,
            TextDirection.values.byName(v));
      });
    }
    for (final v in ['horizontal', 'vertical']) {
      testWidgets('Axis.$v', (t) async {
        await pumpExpr(
            t, "ListView(scrollDirection: Axis.$v, children: [Text('x')])");
        expect(t.widget<ListView>(find.byType(ListView)).scrollDirection,
            Axis.values.byName(v));
      });
    }
    for (final v in [
      'none',
      'hardEdge',
      'antiAlias',
      'antiAliasWithSaveLayer'
    ]) {
      testWidgets('Clip.$v', (t) async {
        await pumpExpr(
          t,
          "ClipRRect(borderRadius: BorderRadius.circular(2), clipBehavior: Clip.$v, child: Text('x'))",
        );
        expect(above<ClipRRect>('x').clipBehavior, Clip.values.byName(v));
      });
    }
    for (final v in [
      'fill',
      'contain',
      'cover',
      'fitWidth',
      'fitHeight',
      'none',
      'scaleDown'
    ]) {
      testWidgets('BoxFit.$v', (t) async {
        await pumpExpr(t, "FittedBox(fit: BoxFit.$v, child: Text('x'))");
        expect(above<FittedBox>('x').fit, BoxFit.values.byName(v));
      });
    }
    for (final v in ['deferToChild', 'opaque', 'translucent']) {
      knownBug(
        'GestureDetector(behavior: HitTestBehavior.$v)',
        (t) async {
          await pumpExpr(
            t,
            "GestureDetector(behavior: HitTestBehavior.$v, child: Text('x'))",
          );
          expect(above<GestureDetector>('x').behavior,
              HitTestBehavior.values.byName(v));
        },
        reason: 'declared parameter is not forwarded by GestureDetector.\$new',
      );
    }
    for (final v in ['none', 'low', 'medium', 'high']) {
      testWidgets('FilterQuality.$v', (t) async {
        await pumpExpr(
          t,
          "Image(image: MemoryImage(Uint8List.fromList(_png)), filterQuality: FilterQuality.$v)",
          extra: _png,
        );
        expect(t.widget<Image>(find.byType(Image)).filterQuality,
            FilterQuality.values.byName(v));
      });
    }
    for (final v in ['alphabetic', 'ideographic']) {
      testWidgets('TextBaseline.$v', (t) async {
        await pumpExpr(
          t,
          "Baseline(baseline: 5.0, baselineType: TextBaseline.$v, child: Text('x'))",
        );
        expect(
            above<Baseline>('x').baselineType, TextBaseline.values.byName(v));
      });
    }
  });

  group('IconData / Icons', () {
    final icons = <String, IconData>{
      'Icons.home': Icons.home,
      'Icons.add': Icons.add,
      'Icons.close': Icons.close,
      'Icons.delete': Icons.delete,
      'Icons.edit': Icons.edit,
      'Icons.favorite': Icons.favorite,
      'Icons.settings': Icons.settings,
      'Icons.search': Icons.search,
      'Icons.arrow_back': Icons.arrow_back,
      'Icons.check': Icons.check,
    };
    for (final c in icons.entries) {
      testWidgets(c.key, (t) async {
        await pumpExpr(t, 'Icon(${c.key})');
        expect(t.widget<Icon>(find.byType(Icon)).icon, c.value);
      });
    }
    testWidgets('IconData with code point, family, package', (t) async {
      await pumpExpr(
        t,
        "Icon(IconData(0xe318, fontFamily: 'CustomFont', fontPackage: 'pkg', "
        'matchTextDirection: true))',
      );
      final i = t.widget<Icon>(find.byType(Icon)).icon!;
      expect(i.codePoint, 0xe318);
      expect(i.fontFamily, 'CustomFont');
      expect(i.fontPackage, 'pkg');
      expect(i.matchTextDirection, isTrue);
    });
    testWidgets('Icon semanticLabel and textDirection', (t) async {
      await pumpExpr(
        t,
        "Icon(Icons.home, semanticLabel: 'Home', textDirection: TextDirection.rtl)",
      );
      final i = t.widget<Icon>(find.byType(Icon));
      expect(i.semanticLabel, 'Home');
      expect(i.textDirection, TextDirection.rtl);
    });
  });

  group('value read-back inside interpreted code (limited bindings)', () {
    for (final c in {
      'Size(3.0, 4.0).width': 'Size',
      'Radius.circular(3.0).x': 'Radius',
      'EdgeInsets.fromLTRB(1.0, 2.0, 3.0, 4.0).left': 'EdgeInsets',
      'Border.all(width: 2.0).top.width': 'Border',
      'BorderSide(width: 3.0).width': 'BorderSide',
      'Axis.horizontal.toString()': 'Axis enum',
      'BoxFit.cover.toString()': 'BoxFit enum',
    }.entries) {
      knownBug(
        '${c.key} (${c.value} getter)',
        (t) async {
          await pumpExpr(t, 'Text((${c.key}).toString())');
          expect(find.textContaining('Instance of'), findsNothing);
          expect(find.byType(Text), findsOneWidget);
        },
        reason: 'getter is not bound on the wrapper',
        failsWith: 'UnimplementedError',
      );
    }

    testWidgets('Offset.dx / Rect.height / Duration work', (t) async {
      await pumpExpr(
        t,
        'Column(children: [Text(Offset(3.0, 4.0).dx.toString()), '
        'Text(Rect.fromLTWH(1.0, 2.0, 3.0, 4.0).height.toString()), '
        'Text(Duration(seconds: 2).inMilliseconds.toString())])',
      );
      expect(find.text('3.0'), findsOneWidget);
      expect(find.text('4.0'), findsOneWidget);
      expect(find.text('2000'), findsOneWidget);
    });
  });
}

const _png = """
import 'dart:typed_data';
final List<int> _png = [137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 1, 0, 0, 0, 1, 8, 6, 0, 0, 0, 31, 21, 196, 137, 0, 0, 0, 13, 73, 68, 65, 84, 120, 156, 99, 248, 15, 4, 0, 9, 251, 3, 253, 227, 85, 242, 156, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130];
""";
