// Di chuyển từ lib/model/tour_model.dart
import 'package:frontend/features/tour/domain/entities/tour.dart';

class TourItineraryDayModel extends TourItineraryDay {
  const TourItineraryDayModel({required super.day, required super.content});

  factory TourItineraryDayModel.fromJson(Map<String, dynamic> j) => TourItineraryDayModel(
        day:     j['day']     as String? ?? '',
        content: j['content'] as String? ?? '',
      );
}

class TourModel extends Tour {
  const TourModel({
    required super.tourId,
    required super.title,
    super.duration,
    super.location,
    super.link,
    super.price,
    super.imageUrl,
    super.itinerary,
    super.included,
    super.excluded,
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
            .map((d) => TourItineraryDayModel.fromJson(d as Map<String, dynamic>))
            .toList(),
        included:  List<String>.from(j['included'] as List? ?? []),
        excluded:  List<String>.from(j['excluded'] as List? ?? []),
      );
}