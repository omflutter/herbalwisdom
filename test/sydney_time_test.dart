import 'package:flutter_test/flutter_test.dart';
import 'package:herbalwisdom/common/utils/sydney_time.dart';
import 'package:herbalwisdom/features/vouchers/models/vouchers.dart';

Voucher _v(String expiry, {String start = '2026-11-01'}) =>
    Voucher.fromJson({'id': 1, 'name': '10% off Monthly November', 'start_date': start, 'expiry_date': expiry});

void at(String utcIso) => SydneyTime.clock = () => DateTime.parse(utcIso);

void main() {
  tearDown(() => SydneyTime.clock = DateTime.now);

  group('Sydney offset (AEST/AEDT)', () {
    test('summer is +11', () => expect(SydneyTime.offsetAt(DateTime.utc(2026, 12, 1)), const Duration(hours: 11)));
    test('winter is +10', () => expect(SydneyTime.offsetAt(DateTime.utc(2026, 7, 1)), const Duration(hours: 10)));
    // 2026: DST starts Sun 4 Oct 02:00 AEST (Sat 3 Oct 16:00 UTC), ends Sun 5 Apr 03:00 AEDT (Sat 4 Apr 16:00 UTC)
    test('DST start boundary', () {
      expect(SydneyTime.offsetAt(DateTime.utc(2026, 10, 3, 15, 59)), const Duration(hours: 10));
      expect(SydneyTime.offsetAt(DateTime.utc(2026, 10, 3, 16, 0)), const Duration(hours: 11));
    });
    test('DST end boundary', () {
      expect(SydneyTime.offsetAt(DateTime.utc(2026, 4, 4, 15, 59)), const Duration(hours: 11));
      expect(SydneyTime.offsetAt(DateTime.utc(2026, 4, 4, 16, 0)), const Duration(hours: 10));
    });
  });

  group('Voucher expiring 30/11 (client report)', () {
    test('valid at 00:01 on 30 Nov Sydney', () {
      at('2026-11-29T13:01:00Z'); // 30 Nov 00:01 AEDT
      expect(_v('2026-11-30').expired, isFalse);
    });
    test('valid at 1:30pm on 30 Nov Sydney (screenshot time)', () {
      at('2026-11-30T02:30:00Z');
      expect(_v('2026-11-30').expired, isFalse);
      expect(_v('2026-11-30').active, isTrue);
    });
    test('valid at 23:59 on 30 Nov Sydney', () {
      at('2026-11-30T12:59:00Z');
      expect(_v('2026-11-30').expired, isFalse);
    });
    test('expired from 00:00 on 1 Dec Sydney', () {
      at('2026-11-30T13:00:00Z');
      expect(_v('2026-11-30').expired, isTrue);
    });
    test('same answer whatever the phone timezone (UTC instant decides)', () {
      at('2026-11-30T13:30:00Z'); // 1 Dec 00:30 Sydney, still 30 Nov in London/LA
      expect(_v('2026-11-30').expired, isTrue);
    });
    test('date with a time part is treated as the whole day', () {
      at('2026-11-30T10:00:00Z');
      expect(_v('2026-11-30 00:00:00').expired, isFalse);
    });
    test('display date unchanged', () {
      final v = _v('2026-11-30');
      expect([v.expiryDate.year, v.expiryDate.month, v.expiryDate.day], [2026, 11, 30]);
    });
  });

  group('start date', () {
    test('not started the day before (Sydney)', () {
      at('2026-11-30T12:00:00Z'); // 30 Nov 23:00 Sydney
      expect(_v('2026-12-31', start: '2026-12-01').started, isFalse);
    });
    test('started at 00:00 on start day (Sydney)', () {
      at('2026-11-30T13:00:00Z'); // 1 Dec 00:00 Sydney
      expect(_v('2026-12-31', start: '2026-12-01').started, isTrue);
    });
  });
}
