import 'package:frontend/core/data/models/place_model.dart';
import 'package:frontend/features/trip/domain/entities/trip.dart';

// Di chuyển từ lib/model/trip_model.dart
class TripModel extends Trip {
  TripModel({
    required super.tripId,
    required super.title,
    super.destination,
    super.dates,
    super.numDays,
    super.companions,
    super.budget,
    super.currency,
    super.imageUrl,
    super.destinationPlaceId,
  });

  factory TripModel.fromJson(Map<String, dynamic> j) => TripModel(
        tripId:              j['trip_id']              as String? ?? '',
        title:               j['title']               as String? ?? 'New Trip',
        destination:         j['destination']          as String? ?? '',
        dates:               j['dates']               as String? ?? '',
        numDays:             j['num_days']             as int? ?? 1,
        companions:          j['companions']           as String? ?? 'Solo',
        budget:              j['budget']              as String? ?? 'Medium',
        currency:            j['currency']            as String? ?? 'VND',
        imageUrl:            j['image_url']           as String? ?? '',
        destinationPlaceId:  j['destination_place_id'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'title':       title,       'destination': destination,
        'dates':       dates,       'num_days':    numDays,
        'companions':  companions,  'budget':      budget,
        'currency':    currency,    'image_url':   imageUrl,
        'destination_place_id': destinationPlaceId,
      };
}

class TripDayModel extends TripDay {
  TripDayModel({required super.day, required super.places});

  factory TripDayModel.fromJson(Map<String, dynamic> j) => TripDayModel(
        day: j['day'] as int? ?? 1,
        places: (j['places'] as List? ?? [])
            .map((p) => PlaceModel.fromJson(p as Map<String, dynamic>))
            .toList(),
      );
}

class TripDetailModel extends TripDetail {
  TripDetailModel({
    required super.tripId,
    required super.title,
    super.destination,
    super.dates,
    super.numDays,
    super.imageUrl,
    required super.days,
  });

  factory TripDetailModel.fromJson(Map<String, dynamic> j) => TripDetailModel(
        tripId:      j['trip_id']     as String? ?? '',
        title:       j['title']       as String? ?? '',
        destination: j['destination'] as String? ?? '',
        dates:       j['dates']       as String? ?? '',
        numDays:     j['num_days']    as int? ?? 1,
        imageUrl:    j['image_url']   as String? ?? '',
        days: (j['days'] as List? ?? [])
            .map((d) => TripDayModel.fromJson(d as Map<String, dynamic>))
            .toList(),
      );
}
