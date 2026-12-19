import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_app/utils/voice_parser.dart';

void main() {
  test('amount after for wins over quantity', () {
    final r = VoiceParser.parse('2 burgers for 50');
    expect(r['amount'], 50.0);
    expect(r['category'], 'Food');
  });

  test('word boundaries stop false categories', () {
    expect(VoiceParser.parse('paid 30 during lunch')['category'], 'Food');
    expect(VoiceParser.parse('bought apple for 10')['category'],
        isNot('Subscriptions'));
    expect(
        VoiceParser.parse('card payment 200')['category'], isNot('Transport'));
  });

  test('currency amount is preferred', () {
    expect(VoiceParser.parse('spent 75 dirhams on taxi')['amount'], 75.0);
    expect(
        VoiceParser.parse('spent 75 dirhams on taxi')['category'], 'Transport');
  });
}
