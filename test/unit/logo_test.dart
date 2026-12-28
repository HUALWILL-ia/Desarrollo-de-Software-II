import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:llankay/core/widgets/llankay_logo.dart';

void main() {
  testWidgets('el logo vectorial se dibuja a cualquier tamaño', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Row(children: [LlankayLogo(size: 24), LlankayLogo(size: 320)]),
      ),
    );
    expect(find.bySemanticsLabel('Logo de Llank’ay'), findsNWidgets(2));
    expect(tester.getSize(find.byType(LlankayLogo).last), const Size(320, 320));
  });
}
