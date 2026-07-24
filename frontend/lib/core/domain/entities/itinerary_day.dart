class ItineraryDayData {
  final int dayNumber;
  final String label;
  final String content;
  final List<String> places;

  const ItineraryDayData({
    required this.dayNumber,
    this.label = '',
    this.content = '',
    this.places = const [],
  });
}

class ItineraryPlace {
  final String id;
  final String name;
  final String category;
  final double lat;
  final double lng;

  const ItineraryPlace({
    required this.id,
    required this.name,
    required this.category,
    required this.lat,
    required this.lng,
  });
}

class ItineraryDayRoute {
  final int dayNumber;
  final List<ItineraryPlace> places;

  const ItineraryDayRoute({
    required this.dayNumber,
    required this.places,
  });
}
