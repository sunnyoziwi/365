 // Giữ nguyên PlaceModel (biết JSON) — di chuyển từ lib/model/place_model.dart
class PlaceModel {
  final String placeId;
  final String name;
  final String address;
  final String city;
  final double lat;
  final double lng;
  final double rating;
  final int    reviewCount;
  final String category;
  final List<String> photoUrls;
  final String price;
  final String priceUnit;
  final int    mentionCount;
  final String description;
  final String website;
  final String phone;
  final String hours;
  final String googleMapsUri;

  const PlaceModel({
    required this.placeId,
    required this.name,
    this.address = '',       this.city = '',
    this.lat = 0.0,          this.lng = 0.0,
    this.rating = 0.0,       this.reviewCount = 0,
    this.category = '',      this.photoUrls = const [],
    this.price = '0',        this.priceUnit = 'night',
    this.mentionCount = 0,   this.description = '',
    this.website = '',       this.phone = '',
    this.hours = '',         this.googleMapsUri = '',
  });

  factory PlaceModel.fromJson(Map<String, dynamic> j) => PlaceModel(
        placeId:      j['place_id']      as String? ?? '',
        name:         j['name']          as String? ?? '',
        address:      j['address']       as String? ?? '',
        city:         j['city']          as String? ?? '',
        lat:          (j['lat']          as num?)?.toDouble() ?? 0.0,
        lng:          (j['lng']          as num?)?.toDouble() ?? 0.0,
        rating:       (j['rating']       as num?)?.toDouble() ?? 0.0,
        reviewCount:  j['review_count']  as int? ?? 0,
        category:     j['category']      as String? ?? '',
        photoUrls:    List<String>.from(j['photo_urls'] as List? ?? []),
        price:        j['price']?.toString() ?? '0',
        priceUnit:    j['price_unit']    as String? ?? 'night',
        mentionCount: j['mention_count'] as int? ?? 0,
        description:  j['description']  as String? ?? '',
        website:      j['websiteUri']   as String? ?? '',
        phone:        j['phone']        as String? ?? '',
        hours:        j['hours']        as String? ?? '',
        googleMapsUri: j['googleMapsUri'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'place_id':      placeId,       'name':          name,
        'address':       address,       'city':          city,
        'lat':           lat,           'lng':           lng,
        'rating':        rating,        'review_count':  reviewCount,
        'category':      category,      'photo_urls':    photoUrls,
        'price':         price,         'price_unit':    priceUnit,
        'mention_count': mentionCount,  'description':   description,
        'websiteUri':    website,       'phone':         phone,
        'hours':         hours,         'googleMapsUri': googleMapsUri,
      };

  String get imageUrl  => photoUrls.isNotEmpty ? photoUrls[0] : '';
  String get reviewStr => reviewCount >= 1000
      ? '(${(reviewCount / 1000).toStringAsFixed(1)}k)'
      : '($reviewCount)';

  PlaceModel copyWith({
    String? placeId, String? name, String? address, String? city,
    double? lat, double? lng, double? rating, int? reviewCount,
    String? category, List<String>? photoUrls, String? price,
    String? priceUnit, int? mentionCount, String? description,
    String? website, String? phone, String? hours, String? googleMapsUri,
  }) => PlaceModel(
        placeId:      placeId      ?? this.placeId,
        name:         name         ?? this.name,
        address:      address      ?? this.address,
        city:         city         ?? this.city,
        lat:          lat          ?? this.lat,
        lng:          lng          ?? this.lng,
        rating:       rating       ?? this.rating,
        reviewCount:  reviewCount  ?? this.reviewCount,
        category:     category     ?? this.category,
        photoUrls:    photoUrls    ?? this.photoUrls,
        price:        price        ?? this.price,
        priceUnit:    priceUnit    ?? this.priceUnit,
        mentionCount: mentionCount ?? this.mentionCount,
        description:  description  ?? this.description,
        website:      website      ?? this.website,
        phone:        phone        ?? this.phone,
        hours:        hours        ?? this.hours,
        googleMapsUri: googleMapsUri ?? this.googleMapsUri,
      );
}

// Autocomplete suggestion
class PlaceSuggestion {
  final String placeId, name, description, photoUrl;
  const PlaceSuggestion({
    required this.placeId, required this.name,
    required this.description, required this.photoUrl,
  });
  factory PlaceSuggestion.fromJson(Map<String, dynamic> j) => PlaceSuggestion(
        placeId:     j['place_id']    as String? ?? '',
        name:        j['name']        as String? ?? '',
        description: j['description'] as String? ?? '',
        photoUrl:    j['photo_url']   as String? ?? '',
      );
}