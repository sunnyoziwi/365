class TourItineraryDay {
  final String day;
  final String content;
  const TourItineraryDay({required this.day, required this.content});
}

class Tour {
  final String tourId, title, duration, location, link, price, imageUrl;
  final List<TourItineraryDay> itinerary;
  final List<String> included, excluded;

  const Tour({
    required this.tourId,
    required this.title,
    this.duration  = '',
    this.location  = '',
    this.link      = '',
    this.price     = 'Liên hệ',
    this.imageUrl  = '',
    this.itinerary = const [],
    this.included  = const [],
    this.excluded  = const [],
  });

  int get numDays {
    final m = RegExp(r'(\d+)').firstMatch(duration);
    return m != null ? int.parse(m.group(1)!) : itinerary.length;
  }

  String get mainLocation {
    final parts = location.split(' - ');
    return parts.isNotEmpty ? parts.first.trim() : location;
  }
}
