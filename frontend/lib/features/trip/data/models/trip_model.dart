import 'package:frontend/features/place/data/models/place_model.dart';

// Di chuyển từ lib/model/trip_model.dart
class Trip {
  final String tripId;
  String       title;
  final String destination;
  final String dates;
  final int    numDays;
  final String companions;
  final String budget;
  final String currency;
  final String imageUrl;
  final String? destinationPlaceId;

  Trip({
    required this.tripId,
    required this.title,
    this.destination       = '',
    this.dates             = '',
    this.numDays           = 1,
    this.companions        = 'Solo',
    this.budget            = 'Medium',
    this.currency          = 'VND',
    this.imageUrl          = '',
    this.destinationPlaceId,
  });

  factory Trip.fromJson(Map<String, dynamic> j) => Trip(
        tripId:              j['trip_id']              as String? ?? '',
        title:               j['title']               as String? ?? 'New Trip',
        destination:         j['destination']          as String? ?? '',
        dates:               j['dates']               as String? ?? '',
        numDays:             j['num_days']             as int? ?? 1,
        companions:          j['companions']           as String? ?? 'Solo',
        budget:              j['budget']              as String? ?? 'Medium',
        currency:            j['currency']            as String? ?? 'VND',
        imageUrl:            j['image_url']           as String? ?? '',
        destinationPlaceId:  j['destination_place_id'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'title':       title,       'destination': destination,
        'dates':       dates,       'num_days':    numDays,
        'companions':  companions,  'budget':      budget,
        'currency':    currency,    'image_url':   imageUrl,
        if (destinationPlaceId != null)
          'destination_place_id': destinationPlaceId,
      };
}

class TripDay {
  final int day;
  List<PlaceModel> places;

  TripDay({required this.day, required this.places});

  factory TripDay.fromJson(Map<String, dynamic> j) => TripDay(
        day: j['day'] as int? ?? 1,
        places: (j['places'] as List? ?? [])
            .map((p) => PlaceModel.fromJson(p as Map<String, dynamic>))
            .toList(),
      );
}

class TripDetail {
  final String tripId, title, destination, dates, imageUrl;
  final int    numDays;
  List<TripDay> days;

  TripDetail({
    required this.tripId,
    required this.title,
    this.destination = '',
    this.dates       = '',
    this.numDays     = 1,
    this.imageUrl    = '',
    required this.days,
  });

  factory TripDetail.fromJson(Map<String, dynamic> j) => TripDetail(
        tripId:      j['trip_id']     as String? ?? '',
        title:       j['title']       as String? ?? '',
        destination: j['destination'] as String? ?? '',
        dates:       j['dates']       as String? ?? '',
        numDays:     j['num_days']    as int? ?? 1,
        imageUrl:    j['image_url']   as String? ?? '',
        days: (j['days'] as List? ?? [])
            .map((d) => TripDay.fromJson(d as Map<String, dynamic>))
            .toList(),
      );
}