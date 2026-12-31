import 'package:flutter_test/flutter_test.dart';

import 'package:uniflow/presentation/shop/shop_screen.dart';

void main() {
  test('converts local numbers for WhatsApp', () {
    expect(whatsappNumber('0801 234 5678'), '2348012345678');
    expect(whatsappNumber('+234 801 234 5678'), '2348012345678');
    expect(whatsappNumber('123'), isNull);
  });
}
