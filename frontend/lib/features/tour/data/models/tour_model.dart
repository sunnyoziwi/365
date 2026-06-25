// Di chuyển từ lib/model/tour_model.dart
class TourItineraryDay {
  final String day;
  final String content;
  const TourItineraryDay({required this.day, required this.content});
  factory TourItineraryDay.fromJson(Map<String, dynamic> j) => TourItineraryDay(
        day:     j['day']     as String? ?? '',
        content: j['content'] as String? ?? '',
      );
}

class TourModel {
  final String tourId, title, duration, location, link, price, imageUrl;
  final List<TourItineraryDay> itinerary;
  final List<String> included, excluded;

  const TourModel({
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

  factory TourModel.fromJson(Map<String, dynamic> j) => TourModel(
        tourId:    j['tour_id']  as String? ?? '',
        title:     j['title']    as String? ?? '',
        duration:  j['duration'] as String? ?? '',
        location:  j['location'] as String? ?? '',
        link:      j['link']     as String? ?? '',
        price:     j['price']    as String? ?? 'Liên hệ',
        imageUrl:  j['image_url'] as String? ?? '',
        itinerary: (j['itinerary'] as List? ?? [])
            .map((d) => TourItineraryDay.fromJson(d as Map<String, dynamic>))
            .toList(),
        included:  List<String>.from(j['included'] as List? ?? []),
        excluded:  List<String>.from(j['excluded'] as List? ?? []),
      );

  int get numDays {
    final m = RegExp(r'(\d+)').firstMatch(duration);
    return m != null ? int.parse(m.group(1)!) : itinerary.length;
  }

  String get mainLocation {
    final parts = location.split(' - ');
    return parts.isNotEmpty ? parts.first.trim() : location;
  }
}