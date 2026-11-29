import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_rfid_web/main.dart';

void main() {
  testWidgets('mostra os indicadores da conferência de exemplo', (
    tester,
  ) async {
    await tester.pumpWidget(const PainelApp());

    expect(find.text('Encontrados'), findsOneWidget);
    expect(find.text('Faltando'), findsOneWidget);
    expect(find.text('Sobrando'), findsOneWidget);
    expect(find.text('EPC-002'), findsOneWidget);
    expect(find.text('EPC-999'), findsOneWidget);
  });
}
