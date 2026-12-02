import '../../../common/utils/sydney_time.dart';

class Voucher {
  final String id;
  final String title;
  final String description;

  /// API: start_date
  final DateTime startDate;

  /// API: expiry_date
  final DateTime expiryDate;

  /// Whether this voucher has been used.
  /// Comes from API (used_date_time / list type) and can be updated locally.
  bool used;

  /// API: special_coupon ("1"/"0")
  final bool specialCoupon;

  /// API: available_to_all ("1"/"0")
  final bool availableToAll;

  /// API: used_date_time (only present for USED list)
  final DateTime? usedAt;

  /// API: position (integer sorting index set by admin)
  final int position;

  Voucher({
    required this.id,
    required this.title,
    required this.description,
    required this.startDate,
    required this.expiryDate,
    this.used = false,
    this.specialCoupon = false,
    this.availableToAll = false,
    this.usedAt,
    this.position = 999999,
  });

  /// Derived flags — Sydney calendar days, expiry day inclusive.
  /// "Expires 30/11" = usable until 11:59pm on 30 Nov Sydney time, on any device timezone.
  bool get expired => SydneyTime.isPastDay(expiryDate);
  bool get started => SydneyTime.hasStarted(startDate);
  bool get active => started && !expired && !used;

  // ---------- JSON helper ----------

  factory Voucher.fromJson(
    Map<String, dynamic> json, {
    String? listType, // "ACTIVE" or "USED" (optional hint from API call)
  }) {
    // start_date / expiry_date are Sydney calendar days ("yyyy-MM-dd", sometimes with a time).
    // Keep only the day, so the phone's timezone can't shift it.
    DateTime _parseDate(dynamic v) {
      final day = SydneyTime.parseDay(v) ?? SydneyTime.today();
      return DateTime(day.year, day.month, day.day);
    }

    final usedStr = (json['used_date_time'] ?? '').toString().trim();
    final usedAt = usedStr.isNotEmpty ? DateTime.tryParse(usedStr) : null;

    final typeUpper = listType?.toUpperCase();
    final isUsedFromType = typeUpper == 'USED';

    final posVal = int.tryParse(json['position']?.toString() ?? '');

    return Voucher(
      id: json['id'].toString(),
      title: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      startDate: _parseDate(json['start_date']),
      expiryDate: _parseDate(json['expiry_date']),
      used: (json['used'] == true || json['used'].toString().toLowerCase() == 'true') || usedAt != null || isUsedFromType,
      specialCoupon: json['special_coupon']?.toString() == '1',
      availableToAll: json['available_to_all']?.toString() == '1',
      usedAt: usedAt,
      position: (posVal != null && posVal > 0) ? posVal : 999999,
    );
  }
}
