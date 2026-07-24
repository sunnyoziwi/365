import 'package:frontend/core/data/models/place_model.dart';

class Trip {
  final String tripId;
  String title;
  final String destination;
  final String dates;
  final int numDays;
  final String companions;
  final String budget;
  final String currency;
  final String imageUrl;
  final String destinationPlaceId;

  Trip({
    required this.tripId,
    required this.title,
    this.destination = '',
    this.dates = '',
    this.numDays = 1,
    this.companions = 'Solo',
    this.budget = 'Medium',
    this.currency = 'VND',
    this.imageUrl = '',
    this.destinationPlaceId = '',
  });
}

class TripDay {
  final int day;
  List<PlaceModel> places;

  TripDay({required this.day, required this.places});
}

class TripDetail {
  final String tripId;
  final String title;
  final String destination;
  final String dates;
  final String imageUrl;
  final int numDays;
  List<TripDay> days;

  TripDetail({
    required this.tripId,
    required this.title,
    this.destination = '',
    this.dates = '',
    this.numDays = 1,
    this.imageUrl = '',
    required this.days,
  });

  /// Số ngày hiệu lực để render timeline: ưu tiên [numDays] từ backend,
  /// fallback sang ngày lớn nhất trong [days] nếu numDays chưa đáng tin.
  int get effectiveDayCount => numDays > 0
      ? numDays
      : (days.isEmpty ? 1 : days.map((d) => d.day).reduce((a, b) => a > b ? a : b));
}
