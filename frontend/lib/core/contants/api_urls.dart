const String kBaseUrl = 'http://localhost:8000';

// Conversations
const String kConversations              = '/api/conversations';
String       kConversation(String id)    => '/api/conversations/$id';
String       kTripChats(String tripId)   => '/api/trips/$tripId/chats';

// Chat
const String kChatStream = '/api/chat/stream';

// Trips
const String kTrips                                    = '/api/trips';
String       kTrip(String id)                          => '/api/trips/$id';
String       kTripDayPlaces(String id, int day)        => '/api/trips/$id/days/$day/places';

// Tours
const String kTours         = '/api/tours';
String       kTour(String id) => '/api/tours/$id';

// Places
const String kPlacesSearch           = '/api/places/search';
const String kPlacesAutocomplete     = '/api/places/autocomplete';
String       kPlacePhoto(String id)  => '/api/places/photo/$id';
String       kDestinationPhoto(String q) =>
    '/api/places/destination-photo?q=${Uri.encodeComponent(q)}';

// Saved
const String kSaved              = '/api/saved';
String       kSavedItem(String id) => '/api/saved/$id';

// Image proxy
String kImageProxy(String url) => '/api/image-proxy?url=${Uri.encodeComponent(url)}';